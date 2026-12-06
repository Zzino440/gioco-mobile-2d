class_name QualitaGrafica
extends Node
## Applica il preset di qualità grafica (bassa, media, alta) a tutto il gioco.
## Vive come figlio dell'autoload Impostazioni e lavora sui nodi man mano che entrano in scena,
## così i livelli non devono sapere niente dei preset:
## - DirectionalLight3D: ombre accese/spente, una o due fasce di ombre;
## - nodi con visibility_range_end (alberi, rocce): distanza di disegno;
## - Environment (WorldEnvironment): bagliore (la foschia resta com'è: copre già gli oggetti lontani);
## - MultiMeshInstance3D senza ombre (erba, sassi): densità, cioè quante copie disegnare;
## - particelle numerose (nevicata): quantità;
## - finestra principale: scala della scena 3D e antialiasing;
## - risoluzione dinamica: se gli FPS restano sotto il limite scelto, la scena 3D si disegna più piccola
##   (fino a SCALA_DINAMICA_MINIMA del preset, mai sotto SCALA_ASSOLUTA_MINIMA) e torna su quando c'è
##   margine. Cambia di rado: ogni cambio di risoluzione costa un piccolo scatto.
## I valori originali dei nodi restano nei metadati "qualita_*", così si può cambiare preset in gioco.

enum Livello { BASSA, MEDIA, ALTA }

const NOMI: PackedStringArray = ["Bassa", "Media", "Alta"]

## Per ogni livello:
## ombre: ombre del sole; ombre_atlante: lato in pixel della mappa delle ombre; ombre_morbide: filtro
## dei bordi (0 = netti); ombre_divise: false =
## una sola mappa delle ombre invece di 2 fasce (metà degli oggetti da ridisegnare per le ombre);
## ombre_raggio: se > 0, gli oggetti (alberi, rocce, personaggi) fanno ombra solo entro questi metri dal punto
## inquadrato (le ombre lontane costano quanto tutto il resto della scena e si vedono appena);
## ombre_minime: gli oggetti più piccoli di così (metri, lato più lungo) e le particelle non fanno ombra
## (armi, secchi, cespugli: ombre che si notano appena ma ognuna è un draw call in più);
## ombre_statiche: niente ombre in tempo reale; le ombre di ciò che non si muove (alberi, rocce, case) si
## calcolano una volta sola e il terreno le disegna come una texture (OmbreStatiche): con Media le ombre in
## tempo reale costavano quasi metà delle draw call. Con Bassa sono ombre in più quasi gratis;
## ombre_finte: i personaggi hanno una macchia scura a terra invece dell'ombra vera (5 draw call in meno
## ciascuno con le ombre accese; con Bassa, che non ha ombre, i personaggi restano comunque "appoggiati");
## distanza: moltiplica distanza di disegno e foschia; densita: frazione di erba e sassi disegnati;
## particelle: frazione delle particelle; altezza_3d: oltre questa altezza in pixel la scena 3D
## viene disegnata più piccola e ingrandita; lod: soglia dei livelli di dettaglio delle mesh (più alta =
## modelli semplificati prima); msaa: antialiasing (sulle GPU dei telefoni, che disegnano a riquadri, si
## risolve dentro il chip e costa poco; rende lisci i bordi anche con la scena 3D ridotta al 60%); bagliore: glow dell'ambiente.
const PRESET: Array[Dictionary] = [
	{"ombre": false, "ombre_atlante": 1024, "ombre_morbide": 0, "ombre_divise": false, "ombre_raggio": 0.0, "ombre_minime": 0.0, "ombre_finte": true, "ombre_statiche": true, "distanza": 0.65, "densita": 0.3,
		"particelle": 0.5, "altezza_3d": 540.0, "lod": 4.0, "msaa": Viewport.MSAA_DISABLED, "bagliore": false},
	{"ombre": false, "ombre_atlante": 1024, "ombre_morbide": 0, "ombre_divise": false, "ombre_raggio": 30.0, "ombre_minime": 1.1, "ombre_finte": true, "ombre_statiche": true, "distanza": 0.85, "densita": 0.6,
		"particelle": 0.75, "altezza_3d": 720.0, "lod": 2.0, "msaa": Viewport.MSAA_2X, "bagliore": false},
	{"ombre": true, "ombre_atlante": 2048, "ombre_morbide": 1, "ombre_divise": true, "ombre_raggio": 0.0, "ombre_minime": 0.0, "ombre_finte": false, "ombre_statiche": false, "distanza": 1.0, "densita": 1.0,
		"particelle": 1.0, "altezza_3d": 900.0, "lod": 1.0, "msaa": Viewport.MSAA_4X, "bagliore": true},
]

## Sotto questa quantità le particelle (fiamme, scintille) non vengono ridotte: sono già poche.
const PARTICELLE_MINIME: int = 60

## Risoluzione dinamica: la scala 3D del preset si moltiplica per scala_dinamica, tra questo minimo e 1.
const SCALA_DINAMICA_MINIMA: float = 0.8
const PASSO_SCALA: float = 0.1
## La scala finale della scena 3D (preset × dinamica) non scende mai sotto questa: più in basso è troppo sfocata.
const SCALA_ASSOLUTA_MINIMA: float = 0.6
## Ogni quanti secondi si contano gli FPS per decidere.
const FINESTRA_FPS: float = 3.0
## Sotto questa frazione del limite FPS si scende; sopra quest'altra si prova a risalire.
const SOGLIA_DISCESA: float = 0.8
const SOGLIA_SALITA: float = 0.97
const OGNI_OMBRE: float = 0.3
## Sparito un oggetto fermo che faceva ombra (albero abbattuto), le ombre fisse si rifanno dopo questi secondi.
const ATTESA_OMBRE_STATICHE: float = 0.6
## Oggetti più piccoli di così (metri) che spariscono non fanno rifare le ombre fisse (bottino, secchi).
const LATO_OMBRE_STATICHE: float = 1.1
## Macchia d'ombra sotto i personaggi: lato in metri, opacità al centro, altezza da terra.
const OMBRA_FINTA_LATO: float = 1.5
const OMBRA_FINTA_OPACITA: float = 0.65
const OMBRA_FINTA_ALTEZZA: float = 0.06

static var _mesh_ombra_finta: PlaneMesh

var livello: int = Livello.MEDIA
var scala_dinamica: float = 1.0
## Ultima scala dinamica trovata per ogni preset: tornando a un preset si riparte da lì, non dal 100%
## (ripartire dal 100% voleva dire una decina di secondi lenti, un passo ogni 3 s).
var _scala_per_livello: Dictionary = {}
## Oggetti che fanno ombra (gruppi di alberi, rocce, personaggi, armi): per ombre_raggio e ombre_minime.
var _con_ombra: Array[GeometryInstance3D] = []
var _attesa_ombre: float = 0.0
## > 0: tra quanti secondi rifare le ombre fisse.
var _rifai_statiche: float = 0.0
var _calcolo_in_corso: bool = false
## Foto delle ombre fisse in uso (SubViewport figlia di questo nodo, vedi OmbreStatiche).
var _foto_ombre: SubViewport
var _scena_ombre: Node
var _tempo_fps: float = 0.0
var _fotogrammi_fps: int = 0
## Secondi da aspettare prima di misurare (caricamento di una scena, cambio di preset).
var _attesa_scala: float = 3.0
## Pausa minima tra una salita e l'altra: raddoppia se dopo una salita si è dovuti riscendere,
## così non si oscilla tra due valori (ogni cambio di risoluzione costa un piccolo scatto).
var _pausa_salita: float = 20.0
var _da_ultima_salita: float = 999.0


func _ready() -> void:
	get_tree().node_added.connect(_su_nodo_aggiunto)
	get_tree().root.size_changed.connect(_applica_finestra)
	get_tree().scene_changed.connect(_aspetta_assestamento)


func _process(delta: float) -> void:
	_regola_scala(delta)
	if _rifai_statiche > 0.0:
		_rifai_statiche -= delta
		if _rifai_statiche <= 0.0:
			aggiorna_ombre_statiche()
	_attesa_ombre -= delta
	if _attesa_ombre > 0.0 or _con_ombra.is_empty():
		return
	_attesa_ombre = OGNI_OMBRE
	_aggiorna_ombre()


## Risoluzione dinamica: conta gli FPS e abbassa o rialza la scala della scena 3D a piccoli passi.
func _regola_scala(delta: float) -> void:
	if delta > 0.5:
		return # Scheda in secondo piano o caricamento: non è un fotogramma di gioco.
	_da_ultima_salita += delta
	if _attesa_scala > 0.0:
		_attesa_scala -= delta
		return
	if get_viewport().get_camera_3d() == null:
		return # Menu senza 3D: non c'è niente da regolare.
	_tempo_fps += delta
	_fotogrammi_fps += 1
	if _tempo_fps < FINESTRA_FPS:
		return
	var fps: float = _fotogrammi_fps / _tempo_fps
	_tempo_fps = 0.0
	_fotogrammi_fps = 0
	var obiettivo: float = float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
	var nuova: float = scala_dinamica
	var scala_attuale: float = get_tree().root.scaling_3d_scale
	if fps < obiettivo * SOGLIA_DISCESA and scala_dinamica > SCALA_DINAMICA_MINIMA + 0.001 and scala_attuale > SCALA_ASSOLUTA_MINIMA + 0.001:
		nuova = maxf(SCALA_DINAMICA_MINIMA, scala_dinamica - PASSO_SCALA)
		if _da_ultima_salita < _pausa_salita:
			_pausa_salita = minf(_pausa_salita * 2.0, 120.0)
	elif fps >= obiettivo * SOGLIA_SALITA and scala_dinamica < 1.0 and _da_ultima_salita >= _pausa_salita:
		nuova = minf(1.0, scala_dinamica + PASSO_SCALA)
		_da_ultima_salita = 0.0
	if not is_equal_approx(nuova, scala_dinamica):
		scala_dinamica = nuova
		_applica_finestra()
		print("[gioco] risoluzione 3D al %d%% (%d FPS)" % [roundi(get_tree().root.scaling_3d_scale * 100.0), roundi(fps)])


func _aspetta_assestamento() -> void:
	# Scena nuova: le ombre fisse della vecchia non valgono più; le nuove le calcola il riscaldamento della
	# zona (non l'uscita dei nodi della vecchia).
	_rifai_statiche = 0.0
	if _foto_ombre != null and _scena_ombre != get_tree().current_scene:
		_togli_ombre_statiche()
	_attesa_scala = 3.0
	_tempo_fps = 0.0
	_fotogrammi_fps = 0


func _aggiorna_ombre() -> void:
	var p: Dictionary = preset()
	var raggio: float = float(p["ombre_raggio"])
	var minime: float = float(p["ombre_minime"])
	var finte: bool = bool(p["ombre_finte"])
	var camera: Camera3D = get_viewport().get_camera_3d()
	var centro: Vector3 = Vector3.ZERO
	if camera != null:
		# Punto del suolo (circa y = 0) al centro dell'inquadratura.
		var avanti: Vector3 = -camera.global_basis.z
		var t: float = -camera.global_position.y / avanti.y if avanti.y < -0.05 else 20.0
		centro = camera.global_position + avanti * t
	for i: int in range(_con_ombra.size() - 1, -1, -1):
		var gruppo: GeometryInstance3D = _con_ombra[i]
		if not is_instance_valid(gruppo) or not gruppo.is_inside_tree():
			_con_ombra.remove_at(i)
			continue
		var vicino: bool = raggio <= 0.0 or camera == null
		if finte and bool(gruppo.get_meta(&"qualita_personaggio", false)):
			vicino = false # Ha già la macchia d'ombra finta.
		elif minime > 0.0 and _lato(gruppo) < minime:
			vicino = false
		elif not vicino:
			var dx: float = gruppo.global_position.x - centro.x
			var dz: float = gruppo.global_position.z - centro.z
			vicino = dx * dx + dz * dz < raggio * raggio
		var voluto: int = int(_originale(gruppo, &"cast_shadow")) if vicino else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gruppo.cast_shadow != voluto:
			gruppo.cast_shadow = voluto as GeometryInstance3D.ShadowCastingSetting


## Cambia preset e lo riapplica a tutto quello che è già in scena.
func imposta(nuovo: int) -> void:
	_scala_per_livello[livello] = scala_dinamica
	var vecchio: int = livello
	livello = clampi(nuovo, Livello.BASSA, Livello.ALTA)
	# Preset mai provato: se è più pesante si parte dalla scala attuale (al più si risale dopo), se è
	# più leggero dal 100% (il margine c'è).
	scala_dinamica = float(_scala_per_livello.get(livello, scala_dinamica if livello > vecchio else 1.0))
	_pausa_salita = 20.0
	_aspetta_assestamento()
	_applica_globali()
	_applica_finestra()
	_applica_ricorsivo(get_tree().root)
	# Le ombre fisse le rifà il riscaldamento che Impostazioni avvia dopo ogni cambio di preset.


## Ricalcola le ombre fisse della scena attuale (o le spegne se il preset ha le ombre vere).
## La chiamano RiscaldamentoShader all'avvio della zona, imposta() e la sparizione di un albero o una roccia.
func aggiorna_ombre_statiche() -> void:
	_rifai_statiche = 0.0
	if not bool(preset()["ombre_statiche"]):
		_togli_ombre_statiche()
		return
	var scena: Node = get_tree().current_scene
	if scena == null or get_viewport().get_camera_3d() == null or _calcolo_in_corso:
		return
	_calcolo_in_corso = true
	var foto: SubViewport = await OmbreStatiche.calcola(scena, _non_statico, self)
	_calcolo_in_corso = false
	# La foto usa una mappa delle ombre più fitta: si torna a quella del preset.
	_applica_globali()
	if foto == null:
		_togli_ombre_statiche()
		return
	if _foto_ombre != null:
		_foto_ombre.queue_free()
	_foto_ombre = foto
	_scena_ombre = scena


func _togli_ombre_statiche() -> void:
	OmbreStatiche.spegni()
	if _foto_ombre != null:
		_foto_ombre.queue_free()
		_foto_ombre = null


## Cosa resta fuori dalle ombre fisse: chi si muove (personaggi, particelle) e le copie del riscaldamento.
func _non_statico(nodo: GeometryInstance3D) -> bool:
	if nodo is CPUParticles3D or nodo is GPUParticles3D:
		return true
	return _dentro_personaggio(nodo) or _dentro_riscaldamento(nodo)


func _dentro_riscaldamento(nodo: Node) -> bool:
	var su: Node = nodo.get_parent()
	while su != null:
		if su is RiscaldamentoShader:
			return true
		su = su.get_parent()
	return false


func preset() -> Dictionary:
	return PRESET[livello]


func _applica_globali() -> void:
	var p: Dictionary = preset()
	RenderingServer.directional_shadow_atlas_set_size(int(p["ombre_atlante"]), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(int(p["ombre_morbide"]) as RenderingServer.ShadowQuality)


func _applica_finestra() -> void:
	var finestra: Window = get_tree().root
	var p: Dictionary = preset()
	var altezza: float = float(finestra.size.y)
	if altezza > 0.0:
		var base: float = clampf(float(p["altezza_3d"]) / altezza, SCALA_ASSOLUTA_MINIMA, 1.0)
		finestra.scaling_3d_scale = maxf(base * scala_dinamica, SCALA_ASSOLUTA_MINIMA)
	finestra.msaa_3d = int(p["msaa"]) as Viewport.MSAA
	finestra.mesh_lod_threshold = float(p["lod"])


func _applica_ricorsivo(nodo: Node) -> void:
	if nodo.has_meta(&"qualita_ignora"):
		return
	_applica_nodo(nodo)
	for figlio: Node in nodo.get_children():
		_applica_ricorsivo(figlio)


func _su_nodo_aggiunto(nodo: Node) -> void:
	if _ignorato(nodo):
		return
	_applica_nodo(nodo)


## Nodi da lasciare stare: le copie nel mondo separato delle ombre fisse (meta "qualita_ignora" sul padre).
func _ignorato(nodo: Node) -> bool:
	var su: Node = nodo
	while su != null:
		if su.has_meta(&"qualita_ignora"):
			return true
		su = su.get_parent()
	return false


func _applica_nodo(nodo: Node) -> void:
	if nodo is GeometryInstance3D:
		_applica_geometria(nodo as GeometryInstance3D)
	if nodo is Personaggio:
		_applica_personaggio(nodo as Personaggio)
	if nodo is DirectionalLight3D:
		_applica_sole(nodo as DirectionalLight3D)
	elif nodo is WorldEnvironment:
		_applica_ambiente((nodo as WorldEnvironment).environment)
	elif nodo is Camera3D and (nodo as Camera3D).environment != null:
		_applica_ambiente((nodo as Camera3D).environment)


func _applica_geometria(nodo: GeometryInstance3D) -> void:
	var p: Dictionary = preset()
	var fine: float = _originale(nodo, &"visibility_range_end")
	if fine > 0.0:
		nodo.visibility_range_end = fine * float(p["distanza"])
	if int(_originale(nodo, &"cast_shadow")) != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		if not nodo.has_meta(&"qualita_registrato"):
			nodo.set_meta(&"qualita_registrato", true)
			nodo.set_meta(&"qualita_personaggio", _dentro_personaggio(nodo))
			_con_ombra.append(nodo)
			nodo.tree_exited.connect(_su_uscito.bind(nodo), CONNECT_ONE_SHOT)
			# Albero abbattuto (nascosto finché non ricresce): le ombre fisse si rifanno senza di lui.
			if not bool(nodo.get_meta(&"qualita_personaggio")) and not nodo.visibility_changed.is_connected(_su_visibilita):
				nodo.visibility_changed.connect(_su_visibilita.bind(nodo))
		_attesa_ombre = 0.0
	if nodo is MultiMeshInstance3D:
		var multi: MultiMesh = (nodo as MultiMeshInstance3D).multimesh
		# Solo le copie che non fanno ombra sono minuzie (erba, sassi) senza ostacoli: si possono diradare.
		if multi != null and int(_originale(nodo, &"cast_shadow")) == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			multi.visible_instance_count = -1 if float(p["densita"]) >= 1.0 else ceili(multi.instance_count * float(p["densita"]))
	elif nodo is CPUParticles3D:
		var particelle: CPUParticles3D = nodo as CPUParticles3D
		var quante: int = int(_originale(nodo, &"amount"))
		if quante >= PARTICELLE_MINIME:
			var nuove: int = maxi(1, roundi(quante * float(p["particelle"])))
			if particelle.amount != nuove:
				particelle.amount = nuove
	elif nodo is GPUParticles3D:
		var gpu: GPUParticles3D = nodo as GPUParticles3D
		var quante_gpu: int = int(_originale(nodo, &"amount"))
		if quante_gpu >= PARTICELLE_MINIME:
			var nuove_gpu: int = maxi(1, roundi(quante_gpu * float(p["particelle"])))
			if gpu.amount != nuove_gpu:
				gpu.amount = nuove_gpu


## Macchia d'ombra finta sotto il personaggio, accesa o spenta secondo il preset.
func _applica_personaggio(personaggio: Personaggio) -> void:
	var macchia: MeshInstance3D = personaggio.get_node_or_null(^"OmbraFinta") as MeshInstance3D
	if macchia == null:
		macchia = MeshInstance3D.new()
		macchia.name = "OmbraFinta"
		macchia.mesh = _macchia()
		macchia.position = Vector3(0.0, OMBRA_FINTA_ALTEZZA, 0.0)
		macchia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		personaggio.add_child.call_deferred(macchia)
	macchia.visible = bool(preset()["ombre_finte"])


## Mesh condivisa da tutte le macchie: un quadrato a terra con una sfumatura rotonda scura.
static func _macchia() -> PlaneMesh:
	if _mesh_ombra_finta != null:
		return _mesh_ombra_finta
	var sfumatura: Gradient = Gradient.new()
	sfumatura.set_color(0, Color(0, 0, 0, OMBRA_FINTA_OPACITA))
	sfumatura.set_color(1, Color(0, 0, 0, 0))
	sfumatura.add_point(0.55, Color(0, 0, 0, OMBRA_FINTA_OPACITA * 0.6))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = sfumatura
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.albedo_texture = texture
	materiale.disable_receive_shadows = true
	_mesh_ombra_finta = PlaneMesh.new()
	_mesh_ombra_finta.size = Vector2(OMBRA_FINTA_LATO, OMBRA_FINTA_LATO)
	_mesh_ombra_finta.material = materiale
	return _mesh_ombra_finta


func _dentro_personaggio(nodo: Node) -> bool:
	var su: Node = nodo.get_parent()
	while su != null:
		if su is Personaggio:
			return true
		su = su.get_parent()
	return false


func _su_uscito(nodo: GeometryInstance3D) -> void:
	# Chi esce dalla scena (nemico sconfitto, scena cambiata) si toglie dall'elenco; se rientra si registra di nuovo.
	_con_ombra.erase(nodo)
	# Albero abbattuto o roccia scavata: la sua ombra fissa va tolta. Non quando cambia la scena intera
	# (lì le rifà la zona nuova) né per le cose piccole o che si muovono.
	if is_inside_tree() and bool(preset()["ombre_statiche"]) and not bool(nodo.get_meta(&"qualita_personaggio", false)) \
			and get_tree() != null and get_tree().current_scene != null and get_tree().current_scene.is_inside_tree() \
			and _lato_uscito(nodo) >= LATO_OMBRE_STATICHE and not _dentro_riscaldamento(nodo):
		_rifai_statiche = ATTESA_OMBRE_STATICHE
	nodo.remove_meta(&"qualita_registrato")
	nodo.remove_meta(&"qualita_personaggio")


func _su_visibilita(nodo: GeometryInstance3D) -> void:
	if nodo.is_inside_tree() and bool(preset()["ombre_statiche"]) and _lato(nodo) >= LATO_OMBRE_STATICHE \
			and not _dentro_riscaldamento(nodo):
		_rifai_statiche = ATTESA_OMBRE_STATICHE


## Come _lato(), per un nodo già fuori dalla scena (niente posizione globale).
func _lato_uscito(nodo: GeometryInstance3D) -> float:
	if nodo.has_meta(&"qualita_lato"):
		return float(nodo.get_meta(&"qualita_lato"))
	if nodo is CPUParticles3D or nodo is GPUParticles3D:
		return 0.0
	var dimensioni: Vector3 = nodo.get_aabb().size * nodo.basis.get_scale().abs()
	return maxf(dimensioni.x, maxf(dimensioni.y, dimensioni.z))


## Lato più lungo dell'oggetto in metri (0 per le particelle, che non devono mai fare ombra con ombre_minime).
func _lato(nodo: GeometryInstance3D) -> float:
	if nodo is CPUParticles3D or nodo is GPUParticles3D:
		return 0.0
	if not nodo.has_meta(&"qualita_lato"):
		var dimensioni: Vector3 = nodo.get_aabb().size * nodo.global_basis.get_scale().abs()
		nodo.set_meta(&"qualita_lato", maxf(dimensioni.x, maxf(dimensioni.y, dimensioni.z)))
	return float(nodo.get_meta(&"qualita_lato"))


func _applica_sole(sole: DirectionalLight3D) -> void:
	var p: Dictionary = preset()
	var con_ombre: bool = bool(_originale(sole, &"shadow_enabled"))
	sole.shadow_enabled = con_ombre and bool(p["ombre"])
	# La distanza delle ombre non si accorcia: si misura dalla telecamera, che è alta, e sparirebbe l'ombra del giocatore.
	var modo: int = int(_originale(sole, &"directional_shadow_mode"))
	sole.directional_shadow_mode = (modo if bool(p["ombre_divise"]) else DirectionalLight3D.SHADOW_ORTHOGONAL) as DirectionalLight3D.ShadowMode


func _applica_ambiente(ambiente: Environment) -> void:
	if ambiente == null:
		return
	var p: Dictionary = preset()
	ambiente.glow_enabled = bool(_originale(ambiente, &"glow_enabled")) and bool(p["bagliore"])


## Valore della proprietà prima di qualsiasi preset (salvato la prima volta che lo si legge).
func _originale(oggetto: Object, proprieta: StringName) -> Variant:
	var chiave: StringName = StringName("qualita_" + proprieta)
	if not oggetto.has_meta(chiave):
		oggetto.set_meta(chiave, oggetto.get(proprieta))
	return oggetto.get_meta(chiave)
