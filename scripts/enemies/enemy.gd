class_name Enemy
extends Personaggio
## Nemico base: vaga, insegue il giocatore quando è vicino, gli si ferma davanti e mena un colpo,
## subisce colpi con contraccolpo e ricompare dopo qualche secondo quando viene sconfitto.
## I nemici specifici sono scene che cambiano modello, armi e parametri (o estendono questo script).

enum Stato { VAGA, INSEGUE, ATTACCA, COLPITO, MORTO, RINASCE }

@export var chase_speed: float = 4.0
## Entro questa distanza il nemico si accorge del giocatore.
@export var chase_radius: float = 11.0
## Distanza a cui si ferma davanti al giocatore.
@export var stop_distance: float = 1.7
@export var respawn_time: float = 5.0
@export_group("Attacco")
## Danno del colpo. A 0 il nemico fa solo il gesto: i danni al giocatore arrivano con il combattimento.
@export var attack_damage: int = 0
@export var attack_cooldown: float = 1.8
@export var attack_reach: float = 2.4
@export_group("Aspetto")
## Oggetti da mettere in mano (scene .gltf).
@export var arma_destra: PackedScene
@export var arma_sinistra: PackedScene
@export var animazione_attesa: StringName = &"Idle"
@export var animazione_cammino: StringName = &"Walking_A"
@export var animazione_corsa: StringName = &"Running_A"
@export var animazione_attacco: StringName = &"1H_Melee_Attack_Chop"
@export var animazione_morte: StringName = &"Death_A"
## Se c'è, viene riprodotta quando il nemico ricompare.
@export var animazione_rinascita: StringName = &""

const MOMENTO_COLPO: float = 0.45
const DURATA_ATTACCO: float = 1.0
const DURATA_STORDIMENTO: float = 0.35

var stato: Stato = Stato.VAGA

var _spawn_position: Vector3
var _wander_dir: Vector3 = Vector3.ZERO
var _wander_left: float = 0.0
var _tempo_stato: float = 0.0
var _pausa_attacco: float = 0.0
var _colpo_fatto: bool = false

@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"enemies")
	super()
	_spawn_position = global_position
	modello.attacca("handslot.r", arma_destra)
	modello.attacca("handslot.l", arma_sinistra)
	# Ognuno parte girato in modo diverso.
	direzione = Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
	modello.rotation.y = atan2(direzione.x, direzione.z)


func _physics_process(delta: float) -> void:
	_tempo_stato += delta
	_pausa_attacco = maxf(_pausa_attacco - delta, 0.0)
	match stato:
		Stato.MORTO, Stato.RINASCE:
			return
		Stato.COLPITO:
			_muovi(Vector3.ZERO, delta)
			if _tempo_stato >= DURATA_STORDIMENTO:
				_cambia_stato(Stato.INSEGUE)
		Stato.ATTACCA:
			_muovi(Vector3.ZERO, delta)
			if not _colpo_fatto and _tempo_stato >= MOMENTO_COLPO:
				_colpo_fatto = true
				_colpisci_giocatore()
			if _tempo_stato >= DURATA_ATTACCO:
				_cambia_stato(Stato.INSEGUE)
		_:
			_muovi(_pensa(delta), delta)
	_gira(delta)


func _cambia_stato(nuovo: Stato) -> void:
	stato = nuovo
	_tempo_stato = 0.0


## Decide dove andare e ritorna la velocità. Si può ridefinire nei nemici specifici.
func _pensa(delta: float) -> Vector3:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore != null and (not giocatore.has_method(&"is_alive") or giocatore.is_alive()):
		var distanza: float = global_position.distance_to(giocatore.global_position)
		if distanza < chase_radius:
			stato = Stato.INSEGUE
			_guarda_verso(giocatore.global_position)
			if distanza <= stop_distance:
				if _pausa_attacco == 0.0:
					_inizia_attacco()
				else:
					modello.riproduci(animazione_attesa, 0.2)
				return Vector3.ZERO
			modello.riproduci(animazione_corsa, 0.15)
			return direzione * chase_speed
	# Vagabonda: a tratti cammina in una direzione casuale, a tratti sta fermo.
	stato = Stato.VAGA
	_wander_left -= delta
	if _wander_left <= 0.0:
		_wander_left = randf_range(1.5, 3.5)
		_wander_dir = Vector3.BACK.rotated(Vector3.UP, randf() * TAU) if randf() < 0.6 else Vector3.ZERO
		# Non allontanarsi troppo dal punto di partenza.
		if global_position.distance_to(_spawn_position) > 6.0:
			_wander_dir = global_position.direction_to(_spawn_position)
			_wander_dir.y = 0.0
	if _wander_dir.length() > 0.1:
		direzione = _wander_dir.normalized()
		modello.riproduci(animazione_cammino, 0.2)
	else:
		modello.riproduci(animazione_attesa, 0.2)
	return _wander_dir * move_speed


func _inizia_attacco() -> void:
	_pausa_attacco = attack_cooldown
	_colpo_fatto = false
	_cambia_stato(Stato.ATTACCA)
	modello.riproduci(animazione_attacco, 0.1, 1.0, true)


func _colpisci_giocatore() -> void:
	if attack_damage <= 0:
		return
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore != null and giocatore.has_method(&"take_damage") and global_position.distance_to(giocatore.global_position) <= attack_reach:
		giocatore.take_damage(attack_damage, global_position)


func take_damage(amount: int, from_position: Vector3) -> void:
	if not is_alive():
		return
	print("[gioco] %s colpito, vita %d/%d" % [name, maxi(health.current - amount, 0), health.max_health])
	Effetti.sbuffo(get_parent(), centro(), Color(0.85, 0.95, 1.0), 10, 4.0)
	super(amount, from_position)


func _dopo_il_colpo(_amount: int, _from_position: Vector3) -> void:
	_cambia_stato(Stato.COLPITO)
	modello.riproduci(&"Hit_A", 0.05, 1.4, true)


func _alla_sconfitta() -> void:
	print("[gioco] %s sconfitto" % name)
	_cambia_stato(Stato.MORTO)
	collision.set_deferred(&"disabled", true)
	velocity = Vector3.ZERO
	modello.riproduci(animazione_morte, 0.1, 1.0, true)
	# Resta a terra un momento, sprofonda nella neve e più tardi ricompare.
	var tween: Tween = create_tween()
	tween.tween_interval(maxf(modello.durata(animazione_morte), 0.8) + 0.8)
	tween.tween_property(modello, "position:y", -2.2, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(modello.hide)
	tween.tween_interval(respawn_time)
	tween.tween_callback(_respawn)


func _respawn() -> void:
	global_position = _spawn_position
	_spinta = Vector3.ZERO
	_appoggia()
	health.reset()
	collision.set_deferred(&"disabled", false)
	modello.show()
	_cambia_stato(Stato.RINASCE)
	var attesa: float = 0.5
	if modello.ha_animazione(animazione_rinascita):
		modello.position.y = 0.0
		modello.riproduci(animazione_rinascita, 0.0, 1.0, true)
		attesa = modello.durata(animazione_rinascita)
	else:
		modello.riproduci(animazione_attesa, 0.0)
		create_tween().tween_property(modello, "position:y", 0.0, attesa)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.2, Color(1, 1, 1, 0.9), 14, 3.0)
	get_tree().create_timer(attesa, false).timeout.connect(func() -> void:
		if stato == Stato.RINASCE:
			_cambia_stato(Stato.VAGA))
