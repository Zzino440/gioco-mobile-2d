extends CanvasLayer
## Comandi a schermo: joystick a sinistra, pulsante d'attacco a destra.
## Le posizioni si ricalcolano dall'area visibile reale (i telefoni allungati sono più larghi di 1280).

## Distanza dei comandi dai bordi dello schermo.
const MARGIN := Vector2(190, 170)

@onready var joystick: TouchJoystick = $TouchJoystick
@onready var attack_button: TouchScreenButton = $AttackButton
@onready var hint: Label = $Hint


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	# Il suggerimento iniziale sparisce dopo qualche secondo.
	var tween := create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(hint, "modulate:a", 0.0, 1.0)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	joystick.rest_position = Vector2(MARGIN.x, size.y - MARGIN.y)
	joystick.touch_zone = Rect2(0, size.y * 0.2, size.x * 0.5, size.y * 0.8)
	var button_size := attack_button.texture_normal.get_size()
	attack_button.position = Vector2(size.x - MARGIN.x, size.y - MARGIN.y) - button_size / 2.0
	hint.size.x = size.x - hint.position.x * 2.0
