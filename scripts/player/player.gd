class_name Player
extends CharacterBody2D
## Giocatore: si muove con le azioni move_* (joystick virtuale o tastiera)
## e attacca con l'azione "attack" (pulsante sullo schermo, Spazio o J).

signal attacked

@export var move_speed: float = 220.0
## Tempo minimo tra due attacchi, in secondi.
@export var attack_cooldown: float = 0.35
@export var attack_damage: int = 1
## Distanza entro cui il colpo si gira da solo verso il nemico più vicino.
@export var auto_aim_range: float = 110.0

const SLASH_TIME := 0.2
const ATTACK_REACH := 38.0
## Raggio del colpo attorno al punto davanti al personaggio.
const ATTACK_RADIUS := 44.0
## Il centro del corpo sta un po' sopra i piedi (l'origine del nodo).
const BODY_OFFSET := Vector2(0, -18)

var facing: Vector2 = Vector2.DOWN
var _cooldown_left: float = 0.0
var _slash_left: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input * move_speed
	if input.length() > 0.1:
		facing = input.normalized()
		if absf(input.x) > 0.1:
			sprite.flip_h = input.x < 0.0
	move_and_slide()

	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _slash_left > 0.0:
		_slash_left = maxf(_slash_left - delta, 0.0)
		queue_redraw()
	if Input.is_action_just_pressed("attack") and _cooldown_left == 0.0:
		attack()


func attack() -> void:
	_cooldown_left = attack_cooldown
	_slash_left = SLASH_TIME
	_aim_at_nearest_enemy()
	attacked.emit()
	# Colpisce i nemici il cui corpo è vicino al punto davanti al personaggio.
	var center := global_position + BODY_OFFSET + facing * ATTACK_REACH
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var body := enemy as Node2D
		if body.has_method("take_damage") and center.distance_to(body.global_position + BODY_OFFSET) <= ATTACK_RADIUS:
			body.take_damage(attack_damage, global_position)
	queue_redraw()


func _aim_at_nearest_enemy() -> void:
	var best: Node2D = null
	var best_dist := auto_aim_range
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var body := enemy as Node2D
		if body.has_method("is_alive") and not body.is_alive():
			continue
		var d := global_position.distance_to(body.global_position)
		if d < best_dist:
			best_dist = d
			best = body
	if best:
		facing = global_position.direction_to(best.global_position)
		if absf(facing.x) > 0.1:
			sprite.flip_h = facing.x < 0.0


func set_camera_limits(area: Rect2i) -> void:
	camera.limit_left = area.position.x
	camera.limit_top = area.position.y
	camera.limit_right = area.end.x
	camera.limit_bottom = area.end.y
	camera.reset_smoothing()


func _draw() -> void:
	# Fendente segnaposto: un arco bianco che svanisce davanti al personaggio.
	if _slash_left <= 0.0:
		return
	var t := _slash_left / SLASH_TIME
	var angle := facing.angle()
	var color := Color(1, 1, 1, 0.85 * t)
	draw_arc(BODY_OFFSET, ATTACK_REACH + 6.0, angle - 1.1, angle + 1.1, 16, color, 7.0 * t + 2.0, true)
	draw_arc(BODY_OFFSET, ATTACK_REACH - 6.0, angle - 0.8, angle + 0.8, 12, Color(0.75, 0.9, 1.0, 0.6 * t), 3.0, true)
