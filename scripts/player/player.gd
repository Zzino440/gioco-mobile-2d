class_name Player
extends Personaggio
## Giocatore: si muove con le azioni move_* (joystick virtuale o tastiera)
## e attacca con l'azione "attack" (pulsante sullo schermo, Spazio o J).
##
## Funziona a stati: per aggiungere schivata, parata o altro basta un nuovo valore di `Stato`
## e il suo ramo in `_physics_process()`. Le animazioni pronte nel modello sono tante
## (Dodge_Forward, Block, Death_A...): vedi CREDITS.md.

signal attacked

enum Stato { LIBERO, ATTACCO, COLPITO, MORTO }

## Tempo minimo tra due attacchi, in secondi.
@export var attack_cooldown: float = 0.45
@export var attack_damage: int = 1
## Distanza entro cui il colpo si gira da solo verso il nemico più vicino.
@export var auto_aim_range: float = 4.5
## Il colpo arriva in un cerchio di raggio `attack_radius` davanti al personaggio, a distanza `attack_reach`.
@export var attack_reach: float = 1.3
@export var attack_radius: float = 1.7

const ANIMAZIONI_ATTACCO: Array[StringName] = [&"1H_Melee_Attack_Slice_Diagonal", &"1H_Melee_Attack_Slice_Horizontal", &"1H_Melee_Attack_Chop"]
const VELOCITA_ATTACCO: float = 1.6
## Secondi dall'inizio dell'attacco al momento in cui l'ascia colpisce, e durata totale.
const MOMENTO_COLPO: float = 0.24
const DURATA_ATTACCO: float = 0.5
const DURATA_STORDIMENTO: float = 0.3

## Chiave unica nel salvataggio (gruppo "salvabile" del SaveManager).
var save_key: String = "giocatore"
var stato: Stato = Stato.LIBERO

var _cooldown_left: float = 0.0
var _tempo_stato: float = 0.0
var _colpo_fatto: bool = false
var _attacco_richiesto: bool = false
var _prossimo_attacco: int = 0
var _partenza: Vector3
var _movimento_segnalato: bool = false
var _scia: CPUParticles3D
var _fendente: MeshInstance3D

@onready var camera: TelecameraGioco = $Telecamera


func _ready() -> void:
	add_to_group(&"player")
	add_to_group(&"salvabile")
	super()
	_partenza = global_position
	_scia = Effetti.scia_di_neve()
	add_child(_scia)
	_crea_fendente()
	# Se si arriva da "Continua", il SaveManager rimette posizione e vita salvate.
	var salvataggio: Node = get_node_or_null(^"/root/SaveManager")
	if salvataggio != null and salvataggio.has_method(&"restore"):
		salvataggio.call(&"restore", self)


func _process(_delta: float) -> void:
	# Serve agli shader dell'ambiente per non coprire il personaggio (vedi neve_sopra.gdshader).
	RenderingServer.global_shader_parameter_set(&"posizione_giocatore", centro())


func _input(event: InputEvent) -> void:
	# Anche un tocco brevissimo sul pulsante viene ricordato fino al prossimo passo di gioco.
	if event.is_action_pressed(&"attack"):
		_attacco_richiesto = true


func _physics_process(delta: float) -> void:
	var leva: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var spinta: Vector3 = Vector3(leva.x, 0.0, leva.y)
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_tempo_stato += delta
	var in_corsa: bool = false
	match stato:
		Stato.LIBERO:
			if spinta.length() > 0.1:
				direzione = spinta.normalized()
				in_corsa = true
				modello.riproduci(&"Running_A", 0.12, clampf(spinta.length(), 0.6, 1.0) * 1.15)
			else:
				modello.riproduci(&"Idle", 0.2)
			_muovi(spinta * move_speed, delta)
			if _attacco_richiesto and _cooldown_left == 0.0:
				attack()
		Stato.ATTACCO:
			# Durante il colpo ci si muove appena.
			_muovi(spinta * move_speed * 0.2, delta)
			if not _colpo_fatto and _tempo_stato >= MOMENTO_COLPO:
				_colpo_fatto = true
				_colpisci()
			if _tempo_stato >= DURATA_ATTACCO:
				_cambia_stato(Stato.LIBERO)
		Stato.COLPITO:
			_muovi(Vector3.ZERO, delta)
			if _tempo_stato >= DURATA_STORDIMENTO:
				_cambia_stato(Stato.LIBERO)
		Stato.MORTO:
			_muovi(Vector3.ZERO, delta)
	if stato != Stato.ATTACCO:
		_attacco_richiesto = false
	_scia.emitting = in_corsa
	_gira(delta)
	if not _movimento_segnalato and global_position.distance_to(_partenza) > 2.5:
		_movimento_segnalato = true
		print("[gioco] il giocatore si è mosso")


func _cambia_stato(nuovo: Stato) -> void:
	stato = nuovo
	_tempo_stato = 0.0


func attack() -> void:
	_attacco_richiesto = false
	_cooldown_left = attack_cooldown
	_colpo_fatto = false
	_cambia_stato(Stato.ATTACCO)
	_mira_al_nemico_vicino()
	modello.riproduci(ANIMAZIONI_ATTACCO[_prossimo_attacco], 0.08, VELOCITA_ATTACCO, true)
	_prossimo_attacco = (_prossimo_attacco + 1) % ANIMAZIONI_ATTACCO.size()
	_mostra_fendente()
	attacked.emit()


## Applica il danno ai nemici davanti al personaggio.
func _colpisci() -> void:
	var punto: Vector3 = global_position + direzione * attack_reach
	var a_segno: bool = false
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		var corpo: Node3D = nemico as Node3D
		if corpo == null or not corpo.has_method(&"take_damage"):
			continue
		if corpo.has_method(&"is_alive") and not corpo.is_alive():
			continue
		var distanza: Vector3 = corpo.global_position - punto
		distanza.y = 0.0
		if distanza.length() <= attack_radius:
			corpo.take_damage(attack_damage, global_position)
			a_segno = true
	if a_segno:
		camera.scossa(0.16)
		Impostazioni.vibra(25)


func _mira_al_nemico_vicino() -> void:
	var migliore: Node3D = null
	var distanza_migliore: float = auto_aim_range
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		var corpo: Node3D = nemico as Node3D
		if corpo == null or (corpo.has_method(&"is_alive") and not corpo.is_alive()):
			continue
		var d: float = global_position.distance_to(corpo.global_position)
		if d < distanza_migliore:
			distanza_migliore = d
			migliore = corpo
	if migliore != null:
		_guarda_verso(migliore.global_position)


func _dopo_il_colpo(_amount: int, _from_position: Vector3) -> void:
	_cambia_stato(Stato.COLPITO)
	modello.riproduci(&"Hit_A", 0.05, 1.3, true)
	camera.scossa(0.25)
	Impostazioni.vibra(40)


func _alla_sconfitta() -> void:
	# Per ora il personaggio cade e basta: ritorno in vita e schermata arrivano con il combattimento.
	_cambia_stato(Stato.MORTO)
	modello.riproduci(&"Death_A", 0.1, 1.0, true)
	print("[gioco] il giocatore è caduto")


# ---------------------------------------------------------------- oggetti e salvataggio

## Chiamato dallo zaino quando si usa un oggetto. Ritorna false per rifiutarlo (vita già piena).
func apply_item_effect(effect: StringName, value: float, _item: Resource = null) -> bool:
	if effect == &"cura" and is_alive() and health.current < health.max_health:
		health.heal(int(value))
		modello.lampeggia(Color(0.4, 1.0, 0.5), 0.5)
		return true
	return false


func get_save_data() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"direzione": [direzione.x, direzione.z],
		"salute": health.current,
	}


func load_save_data(data: Dictionary) -> void:
	var pos: Variant = data.get("pos")
	if pos is Array and (pos as Array).size() >= 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	var verso: Variant = data.get("direzione")
	if verso is Array and (verso as Array).size() >= 2:
		var d: Vector3 = Vector3(float(verso[0]), 0.0, float(verso[1]))
		if d.length() > 0.1:
			direzione = d.normalized()
			modello.rotation.y = atan2(direzione.x, direzione.z)
	var salute: int = clampi(int(data.get("salute", health.current)), 1, health.max_health)
	if salute != health.current:
		health.current = salute
		health.changed.emit(health.current, health.max_health)
	_partenza = global_position
	_appoggia()
	camera.riallinea()


# ---------------------------------------------------------------- effetto del fendente

func _crea_fendente() -> void:
	# Un arco luminoso piatto davanti al personaggio, che compare a ogni colpo.
	var vertici: PackedVector3Array = PackedVector3Array()
	var colori: PackedColorArray = PackedColorArray()
	var passi: int = 14
	for i: int in passi:
		var a0: float = lerpf(-1.15, 1.15, float(i) / passi)
		var a1: float = lerpf(-1.15, 1.15, float(i + 1) / passi)
		var c0: Color = Color(1, 1, 1, sin(PI * float(i) / passi))
		var c1: Color = Color(1, 1, 1, sin(PI * float(i + 1) / passi))
		var dentro0: Vector3 = Vector3(sin(a0), 0.0, cos(a0)) * 1.35
		var fuori0: Vector3 = Vector3(sin(a0), 0.0, cos(a0)) * 2.25
		var dentro1: Vector3 = Vector3(sin(a1), 0.0, cos(a1)) * 1.35
		var fuori1: Vector3 = Vector3(sin(a1), 0.0, cos(a1)) * 2.25
		vertici.append_array([dentro0, fuori0, fuori1, dentro0, fuori1, dentro1])
		colori.append_array([Color(c0, 0.0), c0, c1, Color(c0, 0.0), c1, Color(c1, 0.0)])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vertici
	dati[Mesh.ARRAY_COLOR] = colori
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.vertex_color_use_as_albedo = true
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiale.cull_mode = BaseMaterial3D.CULL_DISABLED
	materiale.albedo_color = Color(0.8, 0.93, 1.0, 0.0)
	mesh.surface_set_material(0, materiale)
	_fendente = MeshInstance3D.new()
	_fendente.name = "Fendente"
	_fendente.mesh = mesh
	_fendente.position = Vector3(0.0, 1.0, 0.0)
	_fendente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fendente.visible = false
	add_child(_fendente)


func _mostra_fendente() -> void:
	var materiale: StandardMaterial3D = _fendente.mesh.surface_get_material(0) as StandardMaterial3D
	var angolo: float = atan2(direzione.x, direzione.z)
	_fendente.visible = true
	_fendente.rotation.y = angolo + 0.9
	materiale.albedo_color.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_interval(MOMENTO_COLPO - 0.1)
	tween.tween_property(materiale, "albedo_color:a", 0.9, 0.05)
	tween.parallel().tween_property(_fendente, "rotation:y", angolo - 0.5, 0.22)
	tween.tween_property(materiale, "albedo_color:a", 0.0, 0.16)
	tween.tween_callback(_fendente.hide)
