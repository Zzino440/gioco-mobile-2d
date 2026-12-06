class_name Personaggio
extends CharacterBody3D
## Base comune a giocatore e nemici: vita, modello animato, movimento appoggiato al terreno,
## contraccolpo, colpi subiti e invulnerabilità temporanea.
## Chi colpisce chiama `take_damage()`, chi estende ridefinisce `_dopo_il_colpo()` e `_alla_sconfitta()`.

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
## Secondi in cui i colpi non hanno effetto (schivata, appena colpito, appena tornato in vita).
var _invulnerabile: float = 0.0
var _terreno: Node = null
## Strada fatta dall'ultima impronta e piede della prossima (vedi Impronte).
var _strada_passo: float = 0.0
var _piede_sinistro: bool = false
## Metri tra un'impronta e l'altra (alternando i piedi).
const PASSO_IMPRONTE: float = 0.62

@onready var health: Health = $Health
@onready var modello: ModelloPersonaggio = $Modello


func _ready() -> void:
	health.died.connect(_on_died)
	_appoggia()
	# Le impronte della zona esistono da subito: lo shader si prepara insieme al resto, non al primo passo.
	(func() -> void: Impronte.della_scena(get_tree())).call_deferred()


func is_alive() -> bool:
	return not health.is_dead()


## Punto all'altezza del petto, comodo per effetti e mira.
func centro() -> Vector3:
	return global_position + Vector3.UP * 1.1


func is_invulnerabile() -> bool:
	return _invulnerabile > 0.0


## Per `secondi` i colpi non hanno effetto. Non accorcia un'invulnerabilità già più lunga.
func rendi_invulnerabile(secondi: float) -> void:
	_invulnerabile = maxf(_invulnerabile, secondi)


## Toglie vita, spinge indietro, fa lampeggiare e mostra il numero del danno.
## `critico` raddoppia la spinta e mostra il numero più grande.
func take_damage(amount: int, from_position: Vector3, critico: bool = false) -> void:
	if not is_alive() or amount <= 0 or is_invulnerabile():
		return
	var via: Vector3 = global_position - from_position
	via.y = 0.0
	_spinta = via.normalized() * knockback_strength * (1.8 if critico else 1.0)
	modello.lampeggia(_colore_lampo())
	Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.1, str(amount) + ("!" if critico else ""), _colore_numero(critico), critico)
	health.damage(amount)
	colpito.emit(amount, from_position)
	if is_alive():
		_dopo_il_colpo(amount, from_position)


## Da ridefinire: colore del numero di danno e del lampo sul modello.
func _colore_numero(critico: bool) -> Color:
	return Combattimento.COLORE_CRITICO if critico else Combattimento.COLORE_DANNO_NEMICO


func _colore_lampo() -> Color:
	return Color(1.0, 0.25, 0.2)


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
	_invulnerabile = maxf(_invulnerabile - delta, 0.0)
	_spinta = _spinta.move_toward(Vector3.ZERO, knockback_strength * 4.0 * delta)
	velocity = Vector3(velocita_piana.x + _spinta.x, 0.0, velocita_piana.z + _spinta.z)
	var prima: Vector3 = global_position
	move_and_slide()
	_appoggia()
	_lascia_impronte(prima)


## Un'impronta ogni PASSO_IMPRONTE metri percorsi, alternando i piedi.
func _lascia_impronte(prima: Vector3) -> void:
	var spostamento: Vector3 = global_position - prima
	spostamento.y = 0.0
	var fatto: float = spostamento.length()
	if fatto < 0.0005 or not is_alive():
		return
	_strada_passo += fatto
	if _strada_passo >= PASSO_IMPRONTE:
		_strada_passo = fmod(_strada_passo, PASSO_IMPRONTE)
		_piede_sinistro = not _piede_sinistro
		Impronte.passo(self, global_position, spostamento, _piede_sinistro)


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
