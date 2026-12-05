class_name RiscaldamentoShader
extends Node3D
## Contro gli scatti "al primo incontro": con OpenGL (telefono e browser) ogni materiale viene preparato
## (shader compilato) la prima volta che si disegna, e quel fotogramma si blocca per un attimo. Succedeva
## girando per la mappa (un albero o un forziere mai visti), al primo colpo e dopo un cambio di grafica.
## All'avvio della zona, e dopo ogni cambio di preset, disegna per qualche fotogramma, sotto il terreno e
## in piccolo (quindi invisibile), una copia di ogni mesh della scena con i suoi materiali, il bottino che
## cadrà più avanti e gli effetti di combattimento. Poi si elimina da solo.
## All'entrata nella zona e dopo un cambio di grafica copre lo schermo con "Preparo la grafica…" finché
## i fotogrammi non tornano regolari.

const FOTOGRAMMI: int = 4
const ATTESA_INIZIALE: int = 5
const PROFONDITA: float = 2.5
## Le copie sono minuscole (meno di un pixel): il materiale si prepara lo stesso, ma non si vede niente,
## nemmeno i materiali che si disegnano sopra a tutto (fasci di luce del bottino).
const SCALA_COPIE: float = 0.001
## Oltre questa misura (metri) è terreno, lago o cielo: sono già sempre in vista, non si copiano.
const LATO_MASSIMO: float = 40.0
## Scene che compaiono solo più avanti (bottino, sacchi, forzieri): se ne copiano le mesh senza istanziarle in scena.
const SCENE_FUTURE: PackedStringArray = [
	"res://scenes/combattimento/bottino.tscn",
	"res://scenes/spedizione/mucchio_bottino.tscn",
	"res://scenes/spedizione/sacco_caduto.tscn",
	"res://scenes/spedizione/contenitore_bottino.tscn",
]

## Con la copertura, dopo il riscaldamento si aspetta che il gioco giri regolare: ASSESTATI fotogrammi di
## fila entro TOLLERANZA volte il tempo previsto, al massimo ATTESA_MASSIMA secondi.
const ASSESTATI: int = 12
const TOLLERANZA: float = 1.6
const ATTESA_MASSIMA: float = 3.0

## true: copre lo schermo durante il riscaldamento (cambio di grafica in gioco).
var con_copertura: bool = false
var _copertura: CanvasLayer


## Da chiamare nel _ready del livello o dopo un cambio di grafica: parte al fotogramma dopo,
## quando telecamera e terreno ci sono.
static func avvia(livello: Node, coprire: bool = false) -> void:
	var vecchio: Node = livello.get_node_or_null(^"RiscaldamentoShader")
	if vecchio != null:
		vecchio.name = "RiscaldamentoShaderVecchio"
		vecchio.queue_free()
	var riscaldamento: RiscaldamentoShader = RiscaldamentoShader.new()
	riscaldamento.name = "RiscaldamentoShader"
	riscaldamento.con_copertura = coprire
	livello.add_child.call_deferred(riscaldamento)


func _ready() -> void:
	if con_copertura:
		_mostra_copertura()
	# Qualche fotogramma: raccolta, spedizione e nemici si aggiungono alla zona subito dopo il livello.
	for i: int in ATTESA_INIZIALE:
		await get_tree().process_frame
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		_fine()
		return
	# Punto del suolo al centro dell'inquadratura, poi sotto terra.
	var avanti: Vector3 = -camera.global_basis.z
	var t: float = -camera.global_position.y / avanti.y if avanti.y < -0.05 else 20.0
	global_position = camera.global_position + avanti * t + Vector3.DOWN * PROFONDITA
	# Ombre fisse (Bassa e Media): si calcolano adesso, dietro la copertura, con tutta la zona già in scena.
	var qualita: Node = get_tree().root.get_node_or_null(^"Impostazioni/QualitaGrafica")
	if qualita != null and qualita.has_method(&"aggiorna_ombre_statiche"):
		qualita.call(&"aggiorna_ombre_statiche")
	_copia_scena()
	_copia_scene_future()
	_effetti()
	print("[gioco] preparo la grafica: %d copie di mesh e materiali" % get_child_count())
	var personaggi: Array[ModelloPersonaggio] = _modelli_personaggi()
	for modello: ModelloPersonaggio in personaggi:
		modello.mostra_velo_invisibile(true)
	for i: int in FOTOGRAMMI:
		await get_tree().process_frame
	for modello: ModelloPersonaggio in personaggi:
		if is_instance_valid(modello):
			modello.mostra_velo_invisibile(false)
	if _copertura != null:
		# Le copie non servono più: via subito, mentre la copertura aspetta che il gioco giri regolare.
		for figlio: Node in get_children():
			figlio.queue_free()
		await _aspetta_regolare()
	_fine()


## Toglie la copertura solo quando i fotogrammi tornano regolari (ombre, risoluzione e caricamenti assestati).
func _aspetta_regolare() -> void:
	var obiettivo: float = 1.0 / (float(Engine.max_fps) if Engine.max_fps > 0 else 60.0)
	var inizio: int = Time.get_ticks_msec()
	var di_fila: int = 0
	var precedente: int = Time.get_ticks_usec()
	while di_fila < ASSESTATI and Time.get_ticks_msec() - inizio < int(ATTESA_MASSIMA * 1000.0):
		await get_tree().process_frame
		var adesso: int = Time.get_ticks_usec()
		var durata: float = float(adesso - precedente) / 1000000.0
		precedente = adesso
		di_fila = di_fila + 1 if durata <= obiettivo * TOLLERANZA else 0
	print("[gioco] grafica pronta dopo %d ms%s" % [Time.get_ticks_msec() - inizio, "" if di_fila >= ASSESTATI else " (non ancora regolare)"])


func _fine() -> void:
	if _copertura != null:
		_copertura.queue_free()
	queue_free()


## Una copia per ogni combinazione mesh + materiali presente nella scena.
func _copia_scena() -> void:
	var visti: Dictionary = {}
	# Tutta la scena, non solo il livello: raccolta e spedizione sono fratelli della valle.
	var radice: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	for nodo: Node in radice.find_children("*", "GeometryInstance3D", true, false):
		if nodo == self or is_ancestor_of(nodo):
			continue
		_copia(nodo as GeometryInstance3D, visti)


func _copia_scene_future() -> void:
	var visti: Dictionary = {}
	for percorso: String in SCENE_FUTURE:
		if not ResourceLoader.exists(percorso):
			continue
		var scena: PackedScene = load(percorso) as PackedScene
		if scena == null:
			continue
		# Istanza fuori dalla scena: niente _ready, niente gruppi; serve solo a leggerne mesh e materiali.
		var istanza: Node = scena.instantiate()
		for nodo: Node in istanza.find_children("*", "GeometryInstance3D", true, false):
			_copia(nodo as GeometryInstance3D, visti)
		if istanza is GeometryInstance3D:
			_copia(istanza as GeometryInstance3D, visti)
		istanza.free()


func _copia(originale: GeometryInstance3D, visti: Dictionary) -> void:
	if originale is MeshInstance3D:
		var mesh_originale: MeshInstance3D = originale as MeshInstance3D
		var mesh: Mesh = mesh_originale.mesh
		if mesh == null or _troppo_grande(mesh.get_aabb()):
			return
		var materiali: Array = [mesh_originale.material_override, mesh_originale.material_overlay]
		for i: int in mesh.get_surface_count():
			materiali.append(mesh_originale.get_surface_override_material(i))
		var chiave: Array = [mesh.get_rid(), materiali.map(func(m: Variant) -> Variant: return (m as Resource).get_rid() if m != null else null)]
		if visti.has(chiave):
			return
		visti[chiave] = true
		var copia: MeshInstance3D = MeshInstance3D.new()
		copia.mesh = mesh
		copia.material_override = mesh_originale.material_override
		copia.material_overlay = mesh_originale.material_overlay
		for i: int in mesh.get_surface_count():
			copia.set_surface_override_material(i, mesh_originale.get_surface_override_material(i))
		_aggiungi(copia, visti.size())
	elif originale is MultiMeshInstance3D:
		var gruppo: MultiMeshInstance3D = originale as MultiMeshInstance3D
		var multi: MultiMesh = gruppo.multimesh
		if multi == null or multi.mesh == null or _troppo_grande(multi.mesh.get_aabb()):
			return
		var chiave_multi: Array = [&"multi", multi.mesh.get_rid(), multi.use_colors, multi.use_custom_data,
			gruppo.material_override.get_rid() if gruppo.material_override != null else null]
		if visti.has(chiave_multi):
			return
		visti[chiave_multi] = true
		# Le copie (instancing) usano una variante dello shader diversa da una mesh singola.
		var nuova: MultiMesh = MultiMesh.new()
		nuova.transform_format = MultiMesh.TRANSFORM_3D
		nuova.use_colors = multi.use_colors
		nuova.use_custom_data = multi.use_custom_data
		nuova.mesh = multi.mesh
		nuova.instance_count = 1
		nuova.set_instance_transform(0, Transform3D.IDENTITY)
		var copia_multi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		copia_multi.multimesh = nuova
		copia_multi.material_override = gruppo.material_override
		_aggiungi(copia_multi, visti.size())


func _troppo_grande(ingombro: AABB) -> bool:
	return ingombro.size.length() > LATO_MASSIMO


func _aggiungi(copia: GeometryInstance3D, indice: int) -> void:
	# Fanno ombra: così si prepara anche la variante usata per la mappa delle ombre.
	copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	copia.scale = Vector3.ONE * SCALA_COPIE
	# Vicine, tutte nell'inquadratura e sotto il terreno.
	copia.position = Vector3(float(indice % 10) * 0.02, 0.0, float(indice / 10 % 10) * 0.02)
	add_child(copia)


## Effetti che compaiono solo in combattimento: particelle normali e additive, indicatore d'attacco.
func _effetti() -> void:
	# Quasi ferme: la gravità le tiene sotto terra.
	Effetti.sbuffo(self, global_position, Color.WHITE, 4, 0.01)
	var additive: CPUParticles3D = CPUParticles3D.new()
	additive.mesh = Effetti._quadrato(0.2, Color.WHITE, true)
	additive.amount = 4
	additive.gravity = Vector3(0, -9.0, 0)
	additive.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(additive)
	# Minuscolo: il suo shader si disegna sopra il terreno (deve vedersi anche sui pendii).
	var indicatore: MeshInstance3D = Combattimento.crea_indicatore(0.01)
	add_child(indicatore)
	Combattimento.avanza_indicatore(indicatore, 0.5)


## Velo dei colpi sui personaggi (mesh con scheletro): trasparente, quindi non si vede.
func _modelli_personaggi() -> Array[ModelloPersonaggio]:
	var personaggi: Array[ModelloPersonaggio] = []
	for gruppo: StringName in [&"player", &"enemies"]:
		var primo: Node = get_tree().get_first_node_in_group(gruppo)
		if primo == null:
			continue
		for nodo: Node in primo.find_children("*", "Node3D", true, false):
			if nodo is ModelloPersonaggio:
				personaggi.append(nodo as ModelloPersonaggio)
				break
	return personaggi


func _mostra_copertura() -> void:
	_copertura = CanvasLayer.new()
	_copertura.layer = 110
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0.03, 0.04, 0.07, 0.85)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_copertura.add_child(fondo)
	var testo: Label = Label.new()
	testo.text = "Preparo la grafica…"
	testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testo.set_anchors_preset(Control.PRESET_FULL_RECT)
	testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	testo.add_theme_font_size_override(&"font_size", 28)
	_copertura.add_child(testo)
	get_tree().root.add_child.call_deferred(_copertura)
