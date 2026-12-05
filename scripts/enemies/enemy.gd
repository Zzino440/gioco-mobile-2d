class_name Enemy
extends CharacterBody2D
## Nemico base: vaga, insegue il giocatore quando è vicino, subisce colpi
## con contraccolpo e ricompare dopo qualche secondo quando viene sconfitto.
## I nemici specifici possono estendere questo script e cambiarne i parametri.

@export var move_speed: float = 70.0
@export var chase_speed: float = 105.0
## Entro questa distanza il nemico si accorge del giocatore.
@export var chase_radius: float = 300.0
## Distanza a cui si ferma vicino al giocatore.
@export var stop_distance: float = 40.0
@export var knockback_strength: float = 380.0
@export var respawn_time: float = 4.0

const HEALTH_BAR_SIZE := Vector2(36, 5)

var _spawn_position: Vector2
var _wander_dir: Vector2 = Vector2.ZERO
var _wander_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _flash_tween: Tween

@onready var sprite: Sprite2D = $Sprite2D
@onready var health: Health = $Health
@onready var collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("enemies")
	_spawn_position = global_position
	health.changed.connect(func(_c: int, _m: int) -> void: queue_redraw())
	health.died.connect(_on_died)


func is_alive() -> bool:
	return not health.is_dead()


func take_damage(amount: int, from_position: Vector2) -> void:
	if not is_alive():
		return
	print("[gioco] %s colpito, vita %d/%d" % [name, maxi(health.current - amount, 0), health.max_health])
	health.damage(amount)
	_knockback = from_position.direction_to(global_position) * knockback_strength
	_flash()


func _physics_process(delta: float) -> void:
	if not is_alive():
		return
	var desired := _think(delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_strength * 4.0 * delta)
	velocity = desired + _knockback
	if absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0.0
	move_and_slide()


## Decide in che direzione muoversi. Si può ridefinire nei nemici specifici.
func _think(delta: float) -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		var dist := global_position.distance_to(player.global_position)
		if dist < chase_radius:
			if dist <= stop_distance:
				return Vector2.ZERO
			return global_position.direction_to(player.global_position) * chase_speed
	# Vagabonda: a tratti cammina in una direzione casuale, a tratti sta fermo.
	_wander_left -= delta
	if _wander_left <= 0.0:
		_wander_left = randf_range(1.0, 2.5)
		_wander_dir = Vector2.RIGHT.rotated(randf() * TAU) if randf() < 0.6 else Vector2.ZERO
		# Non allontanarsi troppo dal punto di partenza.
		if global_position.distance_to(_spawn_position) > 160.0:
			_wander_dir = global_position.direction_to(_spawn_position)
	return _wander_dir * move_speed


func _flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	sprite.modulate = Color(1.0, 0.35, 0.35)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.25)


func _on_died() -> void:
	print("[gioco] %s sconfitto" % name)
	collision.set_deferred("disabled", true)
	velocity = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_interval(respawn_time)
	tween.tween_callback(_respawn)


func _respawn() -> void:
	global_position = _spawn_position
	_knockback = Vector2.ZERO
	health.reset()
	collision.set_deferred("disabled", false)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


func _draw() -> void:
	# Barra della vita sopra la testa, solo dopo il primo colpo.
	if health == null or health.current >= health.max_health or not is_alive():
		return
	var top_left := Vector2(-HEALTH_BAR_SIZE.x / 2.0, -66)
	draw_rect(Rect2(top_left - Vector2.ONE, HEALTH_BAR_SIZE + Vector2.ONE * 2.0), Color(0.05, 0.07, 0.1, 0.8))
	var ratio := float(health.current) / health.max_health
	draw_rect(Rect2(top_left, Vector2(HEALTH_BAR_SIZE.x * ratio, HEALTH_BAR_SIZE.y)), Color("d9483b"))
