class_name TouchJoystick
extends Node2D
## Joystick virtuale "flottante": appare dove il dito tocca la metà sinistra
## dello schermo e trasforma lo spostamento in azioni move_*.
## Così il giocatore funziona allo stesso modo con joystick e tastiera.

## Raggio entro cui si muove la levetta.
@export var radius: float = 90.0

const ANELLO: Texture2D = preload("res://assets/ui/cornici/joystick_anello.png")
const LEVA: Texture2D = preload("res://assets/ui/cornici/joystick_leva.png")
## Sotto questa frazione del raggio il joystick non conta (zona morta).
@export_range(0.0, 0.5) var dead_zone: float = 0.15

## Posizione di riposo (dove si vede il joystick quando non è toccato).
var rest_position: Vector2 = Vector2.ZERO:
	set(value):
		rest_position = value
		if _touch_index == -1:
			position = value
## Area dello schermo in cui un tocco attiva il joystick.
var touch_zone: Rect2 = Rect2()
var output: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _knob: Vector2 = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and touch_zone.has_point(touch.position):
			_touch_index = touch.index
			position = touch.position
			_set_knob(Vector2.ZERO)
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _touch_index:
			_touch_index = -1
			position = rest_position
			_set_knob(Vector2.ZERO)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_set_knob(drag.position - position)
			get_viewport().set_input_as_handled()


func _set_knob(offset: Vector2) -> void:
	_knob = offset.limit_length(radius)
	output = _knob / radius
	if output.length() < dead_zone:
		output = Vector2.ZERO
	_apply_actions()
	queue_redraw()


func _apply_actions() -> void:
	_set_action("move_left", -output.x)
	_set_action("move_right", output.x)
	_set_action("move_up", -output.y)
	_set_action("move_down", output.y)


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _notification(what: int) -> void:
	# Se l'app va in background col dito sul joystick, il personaggio non deve continuare a camminare.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _touch_index != -1:
		_touch_index = -1
		position = rest_position
		_set_knob(Vector2.ZERO)


func _draw() -> void:
	# Anello di ferro con filo d'oro e levetta di metallo, come i pulsanti d'azione.
	# Due immagini già disegnate (tools/genera_ui.py): costano due draw call invece di una ventina.
	var a: float = 1.0 if _touch_index != -1 else 0.6
	var lato: float = 2.0 * (radius + 22.0)
	draw_texture_rect(ANELLO, Rect2(-Vector2(lato, lato) / 2.0, Vector2(lato, lato)), false, Color(1, 1, 1, a))
	draw_texture_rect(LEVA, Rect2(_knob - Vector2(48, 48), Vector2(96, 96)), false, Color(1, 1, 1, a))
