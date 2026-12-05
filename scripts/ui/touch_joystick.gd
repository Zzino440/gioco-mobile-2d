class_name TouchJoystick
extends Node2D
## Joystick virtuale "flottante": appare dove il dito tocca la metà sinistra
## dello schermo e trasforma lo spostamento in azioni move_*.
## Così il giocatore funziona allo stesso modo con joystick e tastiera.

## Raggio entro cui si muove la levetta.
@export var radius: float = 90.0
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
	var active := _touch_index != -1
	var a: float = 1.0 if active else 0.6
	draw_circle(Vector2.ZERO, radius + 16.0, Color(0.04, 0.06, 0.09, 0.45 * a))
	draw_arc(Vector2.ZERO, radius + 16.0, 0.0, TAU, 64, Color(0.08, 0.09, 0.11, 0.9 * a), 9.0, true)
	draw_arc(Vector2.ZERO, radius + 16.0, 0.0, TAU, 64, Color(0.36, 0.4, 0.46, 0.9 * a), 5.0, true)
	draw_arc(Vector2.ZERO, radius + 10.0, 0.0, TAU, 64, Color(0.78, 0.63, 0.38, 0.8 * a), 2.0, true)
	for i: int in 4:
		var p: Vector2 = Vector2.from_angle(i * TAU / 4.0 - PI / 2.0) * (radius + 16.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(7, 0), p + Vector2(0, 7), p + Vector2(-7, 0)]), Color(0.86, 0.7, 0.42, a))
	draw_circle(_knob + Vector2(0, 4), 40.0, Color(0, 0, 0, 0.35 * a))
	draw_circle(_knob, 40.0, Color(0.08, 0.09, 0.11, 0.95 * a))
	draw_circle(_knob, 36.0, Color(0.42, 0.47, 0.54, 0.95 * a))
	draw_circle(_knob + Vector2(-6, -8), 22.0, Color(0.62, 0.68, 0.75, 0.6 * a))
	draw_arc(_knob, 30.0, 0.0, TAU, 40, Color(0.78, 0.63, 0.38, 0.9 * a), 2.0, true)
