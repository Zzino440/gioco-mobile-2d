extends Node2D
## Scena di partenza: il personaggio si muove verso il punto toccato.
## È solo un segnaposto per verificare che il progetto giri su PC e telefono.

@export var speed: float = 600.0

var _target: Vector2

@onready var player: Sprite2D = $Player


func _ready() -> void:
	_target = player.position


func _unhandled_input(event: InputEvent) -> void:
	# Con "emulate_touch_from_mouse" attivo, il clic del mouse su PC
	# arriva come InputEventScreenTouch, quindi basta gestire il tocco.
	if event is InputEventScreenTouch and event.pressed:
		_target = event.position
	elif event is InputEventScreenDrag:
		_target = event.position


func _process(delta: float) -> void:
	player.position = player.position.move_toward(_target, speed * delta)
