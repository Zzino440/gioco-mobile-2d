class_name Health
extends Node
## Punti vita riutilizzabili da giocatore, nemici e oggetti distruttibili.

signal changed(current: int, maximum: int)
signal died

@export var max_health: int = 3

var current: int


func _ready() -> void:
	current = max_health


func is_dead() -> bool:
	return current <= 0


func damage(amount: int) -> void:
	if is_dead():
		return
	current = maxi(current - amount, 0)
	changed.emit(current, max_health)
	if current == 0:
		died.emit()


func heal(amount: int) -> void:
	if is_dead():
		return
	current = mini(current + amount, max_health)
	changed.emit(current, max_health)


func reset() -> void:
	current = max_health
	changed.emit(current, max_health)
