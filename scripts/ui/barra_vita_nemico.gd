class_name BarraVitaNemico
extends Node2D
## Barra della vita che resta sopra la testa di un personaggio 3D.
## Si disegna in 2D sullo schermo, quindi è sempre nitida; compare solo dopo il primo colpo.

const DIMENSIONI: Vector2 = Vector2(58, 7)

## Altezza sopra i piedi del personaggio, in metri.
@export var altezza: float = 2.7

var _vita: Health
var _corpo: Node3D


func _ready() -> void:
	_corpo = get_parent() as Node3D
	_vita = _corpo.get_node_or_null(^"Health") as Health
	if _vita != null:
		_vita.changed.connect(func(_c: int, _m: int) -> void: queue_redraw())
	visible = false


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var punto: Vector3 = _corpo.global_position + Vector3.UP * altezza
	var da_mostrare: bool = _vita != null and camera != null and not _vita.is_dead() \
			and _vita.current < _vita.max_health and not camera.is_position_behind(punto)
	visible = da_mostrare
	if da_mostrare:
		position = camera.unproject_position(punto)


func _draw() -> void:
	if _vita == null:
		return
	var angolo: Vector2 = Vector2(-DIMENSIONI.x / 2.0, -DIMENSIONI.y)
	draw_rect(Rect2(angolo - Vector2.ONE * 2.0, DIMENSIONI + Vector2.ONE * 4.0), Color(0.05, 0.07, 0.1, 0.8))
	var parte: float = float(_vita.current) / maxf(_vita.max_health, 1)
	draw_rect(Rect2(angolo, Vector2(DIMENSIONI.x * parte, DIMENSIONI.y)), Color("d9483b"))
