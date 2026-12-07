class_name NodoRaccolta
extends Node3D
## Albero, roccia, vena di minerale o cespuglio da raccogliere. Cosa dà e cosa serve lo decide il `tipo`
## (una chiave di data/raccolta/nodi.json); la scena mette solo questo nodo dove serve.
##
## Si colpisce con l'attacco del giocatore (player.gd chiama `ricevi_colpo()` sul nodo davanti a sé)
## oppure con il pulsante "interagisci" dell'Hud (gruppo "interagibili"), che fa partire lo stesso attacco.
## Dopo ogni colpo si accende il punto debole: colpendo mentre brilla il colpo è critico.
## Abbattuto, i materiali restano a terra in un MucchioBottino da prendere con "interagisci";
## il nodo ricresce alla spedizione successiva.
##
## Il modello è il primo dei `modelli` del tipo che esiste nel progetto; se non ce n'è nessuno
## si costruisce una forma semplice (albero, roccia, vena, cespuglio, ramo, sasso) così il nodo si vede sempre.

const GRUPPO: StringName = &"nodi_raccolta"
const MODELLI: String = "res://assets/models/"
const SUONI: String = "res://assets/audio/raccolta/"
const COLORE_ORO: Color = Color(1.0, 0.8, 0.3)
const COLORE_BLOCCATO: Color = Color(0.8, 0.82, 0.9)
## Secondi tra l'abbattimento e il mucchio di materiali a terra.
const PAUSA_MUCCHIO: float = 0.3

## Tipo di nodo: chiave di data/raccolta/nodi.json.
@export var tipo: StringName = &"pino"
## Rotazione del modello in gradi (varietà tra nodi uguali).
@export var giro: float = 0.0
## Vena sempre luminosa (es. premio di un posto segreto), invece che a caso a ogni spedizione.
@export var sempre_luminosa: bool = false

## Per l'Hud (gruppo "interagibili").
var raggio_interazione: float = 2.4
var testo_interazione: String = "Raccogli"

var _dati: Dictionary = {}
var _chiave: String = ""
var _vita: int = 1
var _critico_fatto: bool = false
var _dall_ultimo_colpo: float = 99.0
var _colpito: bool = false
var _luminosa: bool = false
var _modello: Node3D
var _punto_debole: MeshInstance3D
var _scintille: CPUParticles3D
var _ostacolo: StaticBody3D
var _audio: AudioStreamPlayer3D
var _materiale_vena: StandardMaterial3D
var _cristalli: MeshInstance3D

## Mesh e materiali costruiti una volta e condivisi tra tutti i nodi uguali.
static var _mesh_unite: Dictionary = {}
var _tempo: float = 0.0


func _enter_tree() -> void:
	add_to_group(GRUPPO)
	# La valle non ci mette sopra alberi e rocce sparsi (vedi valle.gd, _spargi_natura).
	add_to_group(&"punti_liberi")


func _ready() -> void:
	_dati = Raccolta.dati_tipo(tipo)
	if _dati.is_empty():
		push_error("NodoRaccolta: tipo '%s' non esiste in data/raccolta/nodi.json" % tipo)
		return
	_chiave = str(get_path())
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null and terreno.has_method(&"altezza_in"):
		global_position.y = terreno.altezza_in(global_position)
	_crea_modello()
	_crea_punto_debole()
	_crea_ostacolo()
	_audio = AudioStreamPlayer3D.new()
	_audio.unit_size = 6.0
	_audio.bus = &"Master"
	add_child(_audio)
	Raccolta.ricresciuti.connect(_rimetti)
	Raccolta.attrezzi_cambiati.connect(_aggiorna_testo)
	_rimetti()


func _process(delta: float) -> void:
	_tempo += delta
	_dall_ultimo_colpo += delta
	if _punto_debole != null:
		var accendi: bool = _colpito and _in_finestra_visibile()
		_punto_debole.visible = accendi
		if accendi:
			_punto_debole.scale = Vector3.ONE * (1.0 + 0.25 * sin(_tempo * 18.0))
			_punto_debole.global_position = _posizione_punto_debole()
	if _luminosa and _materiale_vena != null:
		_materiale_vena.emission_energy_multiplier = 1.1 + 0.5 * sin(_tempo * 3.0)
	# Leggero sul telefono: il nodo lavora a ogni fotogramma solo subito dopo un colpo o se brilla.
	if not _luminosa and _dall_ultimo_colpo > Raccolta.finestra_critico().y + 0.1:
		_punto_debole.visible = false
		set_process(false)


# ---------------------------------------------------------------- interazione

func interagisci(giocatore: Node3D) -> void:
	# Lo stesso colpo del pulsante d'attacco: un tocco, un colpo.
	if giocatore != null and giocatore.has_method(&"attack"):
		var evento: InputEventAction = InputEventAction.new()
		evento.action = &"attack"
		evento.pressed = true
		Input.parse_input_event(evento)


## Colpo dal giocatore. Ritorna l'esito (lo stesso del segnale Raccolta.colpo).
func ricevi_colpo(giocatore: Node3D) -> Dictionary:
	var esito: Dictionary = {"tipo": tipo, "danno": 0, "critico": false, "bloccato": false, "abbattuto": false}
	if not attivo():
		return esito
	var sopra: Vector3 = global_position + Vector3.UP * _altezza_colpo()
	if not Raccolta.puo_raccogliere(tipo):
		esito.bloccato = true
		_traballa(0.4)
		_suona("bloccato", 1.0)
		Effetti.sbuffo(get_parent(), sopra, Color(COLORE_BLOCCATO, 0.9), 6, 2.0)
		Combattimento.scritta(get_parent(), sopra + Vector3.UP * 1.0, "Serve: %s" % Raccolta.attrezzo_mancante(tipo), COLORE_BLOCCATO)
		Impostazioni.vibra(10)
		Raccolta.colpo.emit(esito)
		return esito
	var critico: bool = _colpito and _in_finestra_critico()
	var danno: int = Raccolta.danno_colpo(tipo, critico)
	_vita -= danno
	Raccolta.consuma_attrezzo(tipo)
	_colpito = true
	_dall_ultimo_colpo = 0.0
	set_process(true)
	_critico_fatto = _critico_fatto or critico
	esito.danno = danno
	esito.critico = critico
	var colore: Color = _colore(&"colore_scaglie", Color(0.6, 0.6, 0.6))
	Effetti.sbuffo(get_parent(), sopra, Color(colore, 0.95), 18 if critico else 10, 4.5 if critico else 3.2)
	# Schegge verso chi colpisce; sulla pietra l'attrezzo fa anche scintille.
	var verso: Vector3 = (giocatore.global_position - global_position) if giocatore != null else Vector3.BACK
	verso.y = 0.0
	var faccia: Vector3 = sopra + verso.normalized() * _raggio() * 0.8
	Effetti.schegge(get_parent(), faccia, colore, verso, 14 if critico else 8)
	if str(_dati.get("suono", "legno")) == "pietra":
		Effetti.scintille(get_parent(), faccia, critico)
	if critico:
		Effetti.sbuffo(get_parent(), sopra, Color(COLORE_ORO, 0.95), 10, 3.5)
		Combattimento.scritta(get_parent(), sopra + Vector3.UP * 0.8, "Critico!", Combattimento.COLORE_CRITICO)
	_suona("colpo", 1.25 if critico else randf_range(0.92, 1.08))
	if critico:
		_suona_extra("critico")
	var camera: Variant = giocatore.get(&"camera") if giocatore != null else null
	if camera != null and camera.has_method(&"scossa"):
		camera.scossa(0.22 if critico else 0.1)
	Impostazioni.vibra(35 if critico else 18)
	if _vita <= 0:
		esito.abbattuto = true
		_abbatti(giocatore)
	else:
		_traballa(1.0 if critico else 0.7)
	print("[gioco] raccolta colpo: %s danno %d%s" % [tipo, danno, " critico" if critico else ""])
	Raccolta.colpo.emit(esito)
	return esito


func attivo() -> bool:
	return not _dati.is_empty() and not Raccolta.e_esaurito(_chiave)


func luminosa() -> bool:
	return _luminosa


func vita() -> int:
	return _vita


## Il nodo attivo più vicino a `punto` che un colpo di raggio `raggio` raggiunge, o null.
static func colpito_da(albero: SceneTree, punto: Vector3, raggio: float) -> NodoRaccolta:
	var migliore: NodoRaccolta = null
	var distanza_migliore: float = INF
	for nodo: Node in albero.get_nodes_in_group(GRUPPO):
		var candidato: NodoRaccolta = nodo as NodoRaccolta
		if candidato == null or not candidato.attivo():
			continue
		var d: float = Vector2(candidato.global_position.x - punto.x, candidato.global_position.z - punto.z).length()
		if d <= raggio + candidato._raggio() * 0.5 and d < distanza_migliore:
			distanza_migliore = d
			migliore = candidato
	return migliore


## Il nodo attivo più vicino a `punto` entro `distanza`, o null (per girarsi verso di lui).
static func piu_vicino(albero: SceneTree, punto: Vector3, distanza: float) -> NodoRaccolta:
	return colpito_da(albero, punto, distanza)


# ---------------------------------------------------------------- stati

func _rimetti() -> void:
	if _dati.is_empty():
		return
	_vita = int(_dati.get("colpi", 1))
	_critico_fatto = false
	_colpito = false
	_dall_ultimo_colpo = 99.0
	var vivo: bool = attivo()
	visible = vivo
	if _ostacolo != null:
		_ostacolo.process_mode = Node.PROCESS_MODE_INHERIT if vivo else Node.PROCESS_MODE_DISABLED
	if _modello != null:
		_modello.scale = Vector3.ONE * float(_dati.get("scala", 1.0))
		_modello.rotation = Vector3(0.0, deg_to_rad(giro), 0.0)
		_modello.position = Vector3.ZERO
	_luminosa = vivo and _cristalli != null and (sempre_luminosa or Raccolta.e_luminosa(tipo, _chiave))
	set_process(_luminosa)
	_aggiorna_luce()
	_aggiorna_testo()


func _aggiorna_testo() -> void:
	if _dati.is_empty():
		return
	var mancante: String = Raccolta.attrezzo_mancante(tipo)
	testo_interazione = str(_dati.get("testo", "Raccogli")) if mancante.is_empty() else "Serve: %s" % mancante
	if attivo():
		add_to_group(&"interagibili")
	else:
		remove_from_group(&"interagibili")


func _abbatti(giocatore: Node3D) -> void:
	var resa: Array = Raccolta.raccogli(tipo, _chiave, _critico_fatto, _luminosa)
	remove_from_group(&"interagibili")
	if _ostacolo != null:
		_ostacolo.process_mode = Node.PROCESS_MODE_DISABLED
	if _punto_debole != null:
		_punto_debole.visible = false
	_suona_extra("crollo_%s" % str(_dati.get("suono", "legno")))
	var colore: Color = _colore(&"colore_scaglie", Color(0.6, 0.6, 0.6))
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.6, Color(colore, 0.9), 24, 4.0)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.3, Color(0.92, 0.95, 1.0, 0.85), 14, 2.5)
	Combattimento.fermo_immagine(get_tree(), 0.06)
	Impostazioni.vibra(60)
	# I materiali restano a terra in un mucchio tra il nodo e il giocatore: si prendono con "interagisci"
	# (regola di Lorenzo: niente entra nello zaino da solo). Vedi docs/spedizione.md, "Bottino a terra".
	var verso_giocatore: Vector3 = (giocatore.global_position - global_position) if giocatore != null else Vector3.BACK
	verso_giocatore.y = 0.0
	var base: float = atan2(verso_giocatore.x, verso_giocatore.z)
	var punto_mucchio: Vector3 = global_position + Vector3(sin(base), 0.0, cos(base)) * (_raggio() * 0.5 + 0.3)
	get_tree().create_timer(PAUSA_MUCCHIO, false).timeout.connect(_lascia_mucchio.bind(resa, punto_mucchio))
	# Animazione di caduta secondo la forma.
	var tween: Tween = create_tween()
	match str(_dati.get("forma", "")):
		"albero":
			var asse: Vector3 = Vector3(cos(base), 0.0, -sin(base))
			# Cade dalla parte opposta al giocatore, accelerando come un tronco vero.
			var scala_albero: Vector3 = _modello.scale
			tween.tween_method(func(t: float) -> void: _modello.basis = (Basis(asse, -t * t * 1.45) * Basis(Vector3.UP, deg_to_rad(giro))).scaled(scala_albero), 0.0, 1.0, 0.7)
			tween.tween_property(_modello, "position:y", -2.5, 0.6).set_delay(0.3)
		"cespuglio", "ramo", "sasso":
			tween.tween_property(_modello, "scale", Vector3(1.3, 0.05, 1.3) * float(_dati.get("scala", 1.0)), 0.25)
		_:
			tween.tween_property(_modello, "scale", Vector3(1.25, 0.15, 1.25) * float(_dati.get("scala", 1.0)), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: visible = false)


func _lascia_mucchio(resa: Array, punto: Vector3) -> void:
	if resa.is_empty() or not is_inside_tree():
		return
	Effetti.sbuffo(get_parent(), punto + Vector3.UP * 0.3, Color(_colore(&"colore_scaglie", Color(0.6, 0.6, 0.6)), 0.9), 10, 2.5)
	MucchioBottino.crea(get_parent(), punto, resa, str(_dati.get("nome", "Raccolta")))


func _traballa(forza: float) -> void:
	if _modello == null:
		return
	var tween: Tween = create_tween()
	var scala: float = float(_dati.get("scala", 1.0))
	_modello.scale = Vector3(scala * (1.0 + 0.12 * forza), scala * (1.0 - 0.1 * forza), scala * (1.0 + 0.12 * forza))
	tween.tween_property(_modello, "scale", Vector3.ONE * scala, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var giro_base: float = deg_to_rad(giro)
	tween.parallel().tween_method(func(t: float) -> void: _modello.rotation.z = sin(t * TAU * 2.0) * (1.0 - t) * 0.06 * forza, 0.0, 1.0, 0.3)
	_modello.rotation.y = giro_base


# ---------------------------------------------------------------- finestra del colpo critico

func _in_finestra_critico() -> bool:
	var f: Vector2 = Raccolta.finestra_critico()
	return _dall_ultimo_colpo >= f.x and _dall_ultimo_colpo <= f.y


## Il punto debole si accende un po' prima: tra il tocco e l'arrivo del colpo passa `momento_colpo`.
func _in_finestra_visibile() -> bool:
	var f: Vector2 = Raccolta.finestra_critico()
	var anticipo: float = 0.24
	var giocatore: Node = get_tree().get_first_node_in_group(&"player")
	if giocatore != null and &"momento_colpo" in giocatore:
		anticipo = float(giocatore.get(&"momento_colpo"))
	return _dall_ultimo_colpo >= f.x - anticipo and _dall_ultimo_colpo <= f.y - anticipo * 0.5


func _posizione_punto_debole() -> Vector3:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var verso: Vector3 = Vector3.BACK
	if giocatore != null:
		verso = giocatore.global_position - global_position
		verso.y = 0.0
		verso = verso.normalized() if verso.length() > 0.01 else Vector3.BACK
	return global_position + verso * _raggio() * 0.75 + Vector3.UP * _altezza_colpo()


# ---------------------------------------------------------------- costruzione

func _crea_modello() -> void:
	_modello = Node3D.new()
	_modello.name = "Modello"
	add_child(_modello)
	var forma: String = str(_dati.get("forma", ""))
	var modello: Node3D = _modello_dai_dati()
	if modello != null:
		_modello.add_child(modello)
		# I pacchetti hanno scale diverse: il modello si porta alla misura scritta nei dati
		# (altezza per alberi e cespugli, lato più lungo per rocce e vene, che sono più larghe che alte).
		var ingombro: AABB = _ingombro(modello, Transform3D.IDENTITY)
		var misura: float = ingombro.size.y if forma == "albero" or forma == "cespuglio" else maxf(ingombro.size.y, maxf(ingombro.size.x, ingombro.size.z))
		if misura > 0.01:
			modello.scale = Vector3.ONE * float(_dati.get("altezza", misura)) / misura
	else:
		_forma_semplice(forma)
	if forma == "vena":
		_crea_cristalli()


## Il primo dei `modelli` che esiste. Nella valle la mesh arriva da Valle.mesh_innevata() con la neve sopra
## (stessa cache degli alberi sparsi: una mesh sola, materiali condivisi); altrove si istanzia la scena del modello.
func _modello_dai_dati() -> Node3D:
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	var neve: Dictionary = _dati.get("neve", {})
	for percorso: String in _dati.get("modelli", []):
		if not ResourceLoader.exists(MODELLI + percorso):
			continue
		if terreno != null and terreno.has_method(&"mesh_innevata") and not neve.is_empty():
			var mesh: Mesh = terreno.call(&"mesh_innevata", percorso, float(neve.get("quantita", 0.3)), _colore_da(neve.get("tinta", []), Color.WHITE),
				float(neve.get("brina", 0.0)), _colore_da(neve.get("tinta_foglie", []), Color.WHITE)) as Mesh
			if mesh != null:
				var istanza: MeshInstance3D = MeshInstance3D.new()
				istanza.mesh = mesh
				return istanza
		var scena: PackedScene = load(MODELLI + percorso) as PackedScene
		if scena != null:
			return scena.instantiate() as Node3D
	return null


## Ingombro di tutte le mesh sotto `nodo`, nello spazio di chi chiama.
func _ingombro(nodo: Node3D, trasformazione: Transform3D) -> AABB:
	var risultato: AABB = AABB()
	var vuoto: bool = true
	var mia: Transform3D = trasformazione * nodo.transform
	if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null:
		risultato = mia * (nodo as MeshInstance3D).mesh.get_aabb()
		vuoto = false
	for figlio: Node in nodo.get_children():
		if figlio is Node3D:
			var parte: AABB = _ingombro(figlio as Node3D, mia)
			if parte.size != Vector3.ZERO:
				risultato = parte if vuoto else risultato.merge(parte)
				vuoto = false
	return risultato


## Forme di riserva fatte di primitive: si vedono sempre, anche senza modelli.
## Ogni forma è UNA mesh con i colori nei vertici e un materiale condiviso: una sola chiamata di disegno.
func _forma_semplice(forma: String) -> void:
	var chiave: String = "forma|" + forma
	if not _mesh_unite.has(chiave):
		var parti: Array = []
		match forma:
			"albero":
				parti.append([_cilindro(0.18, 0.28, 1.6), Transform3D(Basis(), Vector3(0, 0.8, 0)), Color(0.36, 0.26, 0.2)])
				for i: int in 3:
					parti.append([_cilindro(0.0, 1.3 - i * 0.3, 1.5), Transform3D(Basis(), Vector3(0, 1.8 + i * 0.85, 0)), Color(0.22, 0.33, 0.3).lerp(Color(0.85, 0.9, 0.95), i * 0.15)])
			"cespuglio":
				var rng: RandomNumberGenerator = RandomNumberGenerator.new()
				rng.seed = 7
				for i: int in 5:
					var foglia: SphereMesh = SphereMesh.new()
					foglia.radius = rng.randf_range(0.22, 0.32)
					foglia.height = foglia.radius * 1.6
					foglia.radial_segments = 8
					foglia.rings = 4
					var a: float = TAU * i / 5.0
					parti.append([foglia, Transform3D(Basis(), Vector3(cos(a) * 0.25, 0.25, sin(a) * 0.25)), Color(0.36, 0.5, 0.36)])
				for i: int in 6:
					var fiore: SphereMesh = SphereMesh.new()
					fiore.radius = 0.07
					fiore.height = 0.14
					fiore.radial_segments = 6
					fiore.rings = 3
					var a: float = TAU * i / 6.0 + 0.4
					parti.append([fiore, Transform3D(Basis(), Vector3(cos(a) * 0.32, 0.5, sin(a) * 0.32)), Color(0.8, 0.92, 1.0)])
			"ramo":
				# Tre rami secchi incrociati a terra.
				for i: int in 3:
					var giro_ramo: Basis = Basis(Vector3.UP, i * 1.1 + 0.3) * Basis(Vector3.FORWARD, PI / 2.0 - 0.12 * i)
					parti.append([_cilindro(0.035, 0.06, 1.1 - i * 0.2), Transform3D(giro_ramo, Vector3(0.1 * i - 0.1, 0.07 + 0.05 * i, 0.08 * i)), Color(0.42, 0.3, 0.2).lerp(Color(0.6, 0.5, 0.4), i * 0.25)])
			"sasso":
				# Un mucchietto di sassi grandi quanto un pugno.
				var posti: Array[Vector3] = [Vector3(0, 0.1, 0), Vector3(0.24, 0.08, 0.1), Vector3(-0.16, 0.07, 0.2), Vector3(0.05, 0.22, 0.08)]
				for i: int in posti.size():
					var ciottolo: SphereMesh = SphereMesh.new()
					ciottolo.radius = 0.17 - i * 0.02
					ciottolo.height = ciottolo.radius * 1.4
					ciottolo.radial_segments = 6
					ciottolo.rings = 3
					parti.append([ciottolo, Transform3D(Basis(Vector3.UP, i * 0.9), posti[i]), Color(0.52, 0.53, 0.58).lerp(Color(0.72, 0.73, 0.78), i * 0.2)])
			_:
				var sasso: SphereMesh = SphereMesh.new()
				sasso.radius = 0.9
				sasso.height = 1.2
				sasso.radial_segments = 7
				sasso.rings = 4
				parti.append([sasso, Transform3D(Basis(), Vector3(0, 0.35, 0)), Color(0.5, 0.52, 0.58)])
		var materiale: StandardMaterial3D = StandardMaterial3D.new()
		materiale.vertex_color_use_as_albedo = true
		materiale.roughness = 0.9
		_mesh_unite[chiave] = _unisci(parti, materiale)
	var istanza: MeshInstance3D = MeshInstance3D.new()
	istanza.mesh = _mesh_unite[chiave]
	if _bassa():
		# Alto mezzo metro: senza ombra. La varietà la dà la rotazione di _rimetti().
		istanza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_modello.add_child(istanza)


## Unisce più mesh (con posizione e colore) in una sola, con il colore nei vertici.
static func _unisci(parti: Array, materiale: Material) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for parte: Array in parti:
		var arrays: Array = (parte[0] as Mesh).surface_get_arrays(0)
		var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var colori: PackedColorArray = PackedColorArray()
		colori.resize(n)
		colori.fill(parte[2])
		arrays[Mesh.ARRAY_COLOR] = colori
		var tmp: ArrayMesh = ArrayMesh.new()
		tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		st.append_from(tmp, 0, parte[1])
	st.set_material(materiale)
	return st.commit()


## Cristalli colorati che spuntano dalla roccia: dicono a colpo d'occhio che minerale c'è dentro.
## Una mesh sola per tipo di vena, con due materiali condivisi (spenta e luminosa): due chiamate di disegno in tutto
## per tutte le vene uguali, invece di cinque per vena.
func _crea_cristalli() -> void:
	var chiave: String = "cristalli|" + String(tipo)
	if not _mesh_unite.has(chiave):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash(String(tipo))
		var parti: Array = []
		var misura: float = float(_dati.get("altezza", 1.2)) / 1.2
		for i: int in 5:
			var cristallo: CylinderMesh = _cilindro(0.0, rng.randf_range(0.13, 0.2), rng.randf_range(0.6, 0.95))
			cristallo.radial_segments = 5
			var a: float = TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
			var giro_cristallo: Vector3 = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)) + Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
			parti.append([cristallo, Transform3D(Basis.from_euler(giro_cristallo), Vector3(cos(a) * 0.5, rng.randf_range(0.55, 0.9), sin(a) * 0.5) * misura), Color.WHITE])
		_mesh_unite[chiave] = _unisci(parti, null)
		var colore: Color = _colore(&"colore_vena", Color(0.8, 0.5, 0.3))
		for luce: bool in [false, true]:
			var materiale: StandardMaterial3D = StandardMaterial3D.new()
			materiale.albedo_color = colore
			materiale.roughness = 0.35
			materiale.emission_enabled = true
			materiale.emission = colore
			materiale.emission_energy_multiplier = 1.3 if luce else 0.25
			_mesh_unite[chiave + ("|luce" if luce else "|spenta")] = materiale
	_cristalli = MeshInstance3D.new()
	_cristalli.mesh = _mesh_unite[chiave]
	_cristalli.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_modello.add_child(_cristalli)
	_scintille = CPUParticles3D.new()
	_scintille.amount = 10
	_scintille.lifetime = 1.4
	_scintille.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_scintille.emission_sphere_radius = 0.8
	_scintille.direction = Vector3.UP
	_scintille.spread = 30.0
	_scintille.gravity = Vector3(0, 0.6, 0)
	_scintille.initial_velocity_min = 0.2
	_scintille.initial_velocity_max = 0.5
	_scintille.scale_amount_min = 0.5
	_scintille.scale_amount_max = 1.0
	var punto: QuadMesh = QuadMesh.new()
	punto.size = Vector2(0.09, 0.09)
	punto.material = Effetti.materiale_particella(Color(1.0, 0.95, 0.75), true)
	_scintille.mesh = punto
	_scintille.position = Vector3.UP * 0.8
	_scintille.emitting = false
	add_child(_scintille)


func _aggiorna_luce() -> void:
	if _cristalli != null:
		_materiale_vena = _mesh_unite["cristalli|%s|%s" % [tipo, "luce" if _luminosa else "spenta"]]
		_cristalli.material_override = _materiale_vena
	if _scintille != null:
		_scintille.emitting = _luminosa


func _crea_punto_debole() -> void:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(0.8, 0.8)
	var materiale: StandardMaterial3D = Effetti.materiale_particella(COLORE_ORO, true)
	materiale.no_depth_test = true
	materiale.render_priority = 5
	mesh.material = materiale
	_punto_debole = MeshInstance3D.new()
	_punto_debole.name = "PuntoDebole"
	_punto_debole.mesh = mesh
	_punto_debole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_punto_debole.visible = false
	add_child(_punto_debole)


func _crea_ostacolo() -> void:
	if _bassa():
		return
	_ostacolo = StaticBody3D.new()
	var forma: CylinderShape3D = CylinderShape3D.new()
	forma.radius = _raggio() * 0.6
	forma.height = 4.0
	var collisione: CollisionShape3D = CollisionShape3D.new()
	collisione.shape = forma
	collisione.position = Vector3.UP * 2.0
	_ostacolo.add_child(collisione)
	add_child(_ostacolo)


func _cilindro(sopra: float, sotto: float, altezza: float) -> CylinderMesh:
	var cilindro: CylinderMesh = CylinderMesh.new()
	cilindro.top_radius = sopra
	cilindro.bottom_radius = sotto
	cilindro.height = altezza
	cilindro.radial_segments = 8
	cilindro.rings = 1
	return cilindro


func _raggio() -> float:
	return float(_dati.get("raggio", 0.8)) * float(_dati.get("scala", 1.0))


func _altezza_colpo() -> float:
	return 0.5 if _bassa() else 1.0


## Cose basse che si raccolgono a mani nude (cespugli, rami, sassi): non bloccano il passo e non fanno ombra.
func _bassa() -> bool:
	return str(_dati.get("forma", "")) in ["cespuglio", "ramo", "sasso"]


func _colore(chiave: StringName, predefinito: Color) -> Color:
	return _colore_da(_dati.get(String(chiave), []), predefinito)


func _colore_da(c: Variant, predefinito: Color) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2])) if c is Array and (c as Array).size() >= 3 else predefinito


# ---------------------------------------------------------------- suoni

func _suona(evento: String, tono: float) -> void:
	var flusso: AudioStream = _suono("%s_%s" % [str(_dati.get("suono", "legno")), evento] if evento == "colpo" else evento)
	if flusso == null or _audio == null:
		return
	_audio.stream = flusso
	_audio.pitch_scale = tono
	_audio.play()


## Un secondo suono sopra il primo (critico, crollo): un player usa e getta.
func _suona_extra(nome: String) -> void:
	var flusso: AudioStream = _suono(nome)
	if flusso == null:
		return
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = flusso
	player.unit_size = 6.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _suono(nome: String) -> AudioStream:
	for estensione: String in [".ogg", ".wav"]:
		var percorso: String = SUONI + nome + estensione
		if ResourceLoader.exists(percorso):
			return load(percorso) as AudioStream
	return null
