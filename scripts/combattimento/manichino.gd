class_name Manichino
extends Node3D
## Manichino d'allenamento dell'accampamento: si può colpire per provare attacchi e colpo pesante
## senza rischi (la zona attorno al falò è sicura). Non muore mai: barcolla e mostra il danno.
## Sta nel gruppo "bersagli", che il giocatore colpisce come i nemici ma che l'IA dei nemici ignora.

## Emesso a ogni colpo ricevuto (lo ascolta il tutorial).
signal colpito

@onready var sagoma: Node3D = $Sagoma

var _barcollo: Tween


func _ready() -> void:
	add_to_group(&"bersagli")
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null:
		global_position.y = terreno.altezza_in(global_position)


func is_alive() -> bool:
	return true


func centro() -> Vector3:
	return global_position + Vector3.UP * 1.1


func take_damage(amount: int, from_position: Vector3, critico: bool = false) -> void:
	print("[gioco] %s colpito" % name)
	colpito.emit()
	Combattimento.scritta(get_parent(), centro() + Vector3.UP * 0.9, str(amount) + ("!" if critico else ""), Combattimento.COLORE_CRITICO if critico else Combattimento.COLORE_DANNO_NEMICO, critico)
	Effetti.sbuffo(get_parent(), centro(), Color(0.85, 0.75, 0.55), 10, 3.0)
	# Barcolla all'indietro, lontano da chi colpisce, e torna dritto.
	var via: Vector3 = global_position - from_position
	via.y = 0.0
	var asse: Vector3 = Vector3.UP.cross(via.normalized()) if via.length() > 0.01 else Vector3.RIGHT
	if _barcollo != null:
		_barcollo.kill()
	sagoma.transform.basis = Basis(asse, 0.35 if critico else 0.22) * Basis(Vector3.UP, sagoma.rotation.y)
	var dritto: Basis = Basis(Vector3.UP, sagoma.rotation.y)
	_barcollo = create_tween()
	_barcollo.tween_property(sagoma, "transform:basis", dritto, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
