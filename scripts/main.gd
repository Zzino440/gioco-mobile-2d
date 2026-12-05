extends Node2D
## Scena di partenza: il personaggio si muove verso il punto toccato.
## È solo un segnaposto per verificare che il progetto giri su PC e telefono.

@export var speed: float = 600.0
## Distanza minima dal bordo dello schermo, così il personaggio resta tutto visibile.
@export var margin: float = 64.0

var _target: Vector2

@onready var player: Sprite2D = $Player
@onready var hint: Label = $Hint


func _ready() -> void:
	# Con stretch "expand" l'area visibile cambia in base allo schermo:
	# su telefoni più allungati è più alta di 1280. Ci adattiamo a quella reale.
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	player.position = get_viewport_rect().size / 2.0
	_target = player.position


func _on_viewport_resized() -> void:
	var size: Vector2 = get_viewport_rect().size
	hint.size.x = size.x - hint.position.x * 2.0
	_target = _clamp_to_screen(_target)


func _clamp_to_screen(point: Vector2) -> Vector2:
	var area: Rect2 = get_viewport_rect().grow(-margin)
	return point.clamp(area.position, area.end)


func _unhandled_input(event: InputEvent) -> void:
	# Con "emulate_touch_from_mouse" attivo, il clic del mouse su PC
	# arriva come InputEventScreenTouch, quindi basta gestire il tocco.
	if event is InputEventScreenTouch and event.pressed:
		_target = _clamp_to_screen(event.position)
	elif event is InputEventScreenDrag:
		_target = _clamp_to_screen(event.position)


func _process(delta: float) -> void:
	player.position = player.position.move_toward(_target, speed * delta)
