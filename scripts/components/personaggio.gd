class_name Personaggio
extends CharacterBody3D
## Base comune a giocatore e nemici: vita, modello animato, movimento appoggiato al terreno,
## contraccolpo e colpi subiti. Il combattimento (danni, schivata, morte) si costruisce qui sopra:
## chi colpisce chiama `take_damage()`, chi estende ridefinisce `_dopo_il_colpo()` e `_alla_sconfitta()`.

signal colpito(quantita: int, da_dove: Vector3)
signal sconfitto

@export var move_speed: float = 5.5
## Velocità con cui il modello si gira verso la direzione di marcia.
@export var velocita_rotazione: float = 14.0
## Spinta all'indietro quando si viene colpiti.
@export var knockback_strength: float = 7.0

## Direzione in cui guarda il personaggio (sul piano, lunghezza 1).
var direzione: Vector3 = Vector3.BACK
var _spinta: Vector3 = Vector3.ZERO
var _terreno: Node = null

@onready var health: Health = $Health
@onready var modello: ModelloPersonaggio = $Modello


func _ready() -> void:
	health.died.connect(_on_died)
	_appoggia()


func is_alive() -> bool:
	return not health.is_dead()


## Punto all'altezza del petto, comodo per effetti e mira.
func centro() -> Vector3:
	return global_position + Vector3.UP * 1.1


func take_damage(amount: int, from_position: Vector3) -> void:
	if not is_alive() or amount <= 0:
		return
	var via: Vector3 = global_position - from_position
	via.y = 0.0
	_spinta = via.normalized() * knockback_strength
	modello.lampeggia()
	health.damage(amount)
	colpito.emit(amount, from_position)
	if is_alive():
		_dopo_il_colpo(amount, from_position)


## Da ridefinire: reazione a un colpo che non uccide.
func _dopo_il_colpo(_amount: int, _from_position: Vector3) -> void:
	pass


## Da ridefinire: cosa succede quando la vita arriva a zero.
func _alla_sconfitta() -> void:
	pass


func _on_died() -> void:
	sconfitto.emit()
	_alla_sconfitta()


## Sposta il personaggio alla velocità data (sul piano), più l'eventuale contraccolpo.
func _muovi(velocita_piana: Vector3, delta: float) -> void:
	_spinta = _spinta.move_toward(Vector3.ZERO, knockback_strength * 4.0 * delta)
	velocity = Vector3(velocita_piana.x + _spinta.x, 0.0, velocita_piana.z + _spinta.z)
	move_and_slide()
	_appoggia()


## Gira dolcemente il modello verso `direzione`.
func _gira(delta: float) -> void:
	var angolo: float = atan2(direzione.x, direzione.z)
	modello.rotation.y = lerp_angle(modello.rotation.y, angolo, 1.0 - exp(-velocita_rotazione * delta))


func _guarda_verso(punto: Vector3) -> void:
	var verso: Vector3 = punto - global_position
	verso.y = 0.0
	if verso.length() > 0.05:
		direzione = verso.normalized()


## Tiene i piedi sul suolo e il personaggio dentro la valle.
func _appoggia() -> void:
	if not is_instance_valid(_terreno):
		_terreno = get_tree().get_first_node_in_group(&"terreno")
	if _terreno == null:
		return
	var punto: Vector3 = _terreno.limita(global_position)
	punto.y = _terreno.altezza_in(punto)
	global_position = punto
