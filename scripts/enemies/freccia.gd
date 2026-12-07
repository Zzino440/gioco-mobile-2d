class_name Freccia
extends Node3D
## Proiettile di un nemico tiratore (draugr arciere): vola dritto, colpisce il giocatore se gli passa
## vicino e sparisce a fine corsa. Niente corpi fisici: basta la distanza dal giocatore.
##
##     freccia.scocca(direzione, velocita, danno, corsa_massima, da_dove)

## Quanto vicino al giocatore deve passare per colpirlo (metri, sul piano).
const RAGGIO: float = 0.55

var _direzione: Vector3 = Vector3.FORWARD
var _velocita: float = 13.0
var _danno: int = 0
var _corsa: float = 16.0
var _origine: Vector3
var _percorsi: float = 0.0
var _volo: bool = false


func scocca(direzione: Vector3, velocita: float, danno: int, corsa_massima: float, da_dove: Vector3) -> void:
	_direzione = direzione.normalized()
	_velocita = velocita
	_danno = danno
	_corsa = corsa_massima
	_origine = da_dove
	_volo = true
	# Il modello della freccia punta verso -Z.
	look_at(global_position + _direzione, Vector3.UP)


func _physics_process(delta: float) -> void:
	if not _volo:
		return
	var passo: float = _velocita * delta
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore != null:
		# Distanza dal tratto percorso in questo fotogramma, così una freccia veloce non salta il bersaglio.
		var verso: Vector3 = giocatore.global_position - global_position
		verso.y = 0.0
		var lungo: float = clampf(verso.dot(_direzione), 0.0, passo)
		if (verso - _direzione * lungo).length() <= RAGGIO:
			if giocatore.has_method(&"take_damage"):
				giocatore.call(&"take_damage", _danno, _origine)
			queue_free()
			return
	global_position += _direzione * passo
	_percorsi += passo
	if _percorsi >= _corsa:
		queue_free()
