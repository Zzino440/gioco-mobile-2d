class_name Pickup
extends Area2D
## Oggetto a terra da raccogliere. Si raccoglie:
## - quando ci entra un corpo del gruppo "player" (il personaggio del prototipo);
## - toccandolo, se tap_to_pick è attivo (comodo per forzieri e per la demo).
## Una volta raccolto non ricompare, nemmeno dopo aver caricato la partita:
## lo ricorda GameState con il flag "raccolto:<scena>:<nome nodo>".

signal picked(item: ItemData, amount: int)

@export var item: ItemData
@export_range(1, 999) var amount: int = 1
@export var tap_to_pick: bool = false
## Raggio (in pixel di gioco) entro cui un tocco raccoglie l'oggetto.
@export var tap_radius: float = 56.0
## Se vuoto viene ricavato da scena e percorso del nodo. Impostarlo se il nodo può essere rinominato.
@export var pickup_id: String = ""


const CATEGORY_COLORS: Array[Color] = [
	Color(0.85, 0.25, 0.25), # consumabile
	Color(0.6, 0.5, 0.35),   # materiale
	Color(0.55, 0.7, 0.85),  # equipaggiamento
	Color(0.95, 0.8, 0.3),   # missione
]


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if GameState.has_flag(_flag_name()):
		queue_free()
		return
	var sprite: Sprite2D = get_node_or_null(^"Icon") as Sprite2D
	if sprite and item and item.icon:
		sprite.texture = item.icon


## Segnaposto finché non ci sono le icone vere: un cerchio del colore della categoria.
func _draw() -> void:
	if item == null or item.icon != null:
		return
	var color: Color = CATEGORY_COLORS[item.category]
	draw_circle(Vector2.ZERO, 26.0, color.darkened(0.5))
	draw_circle(Vector2.ZERO, 20.0, color)
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 3.0)
	var label: String = item.display_name + ("" if amount == 1 else " x%d" % amount)
	draw_string(ThemeDB.fallback_font, Vector2(-78, 58), label, HORIZONTAL_ALIGNMENT_CENTER, 156, 16)


## Prova a mettere l'oggetto nello zaino. Se lo zaino è pieno ne raccoglie solo una parte.
func pick() -> void:
	if item == null or is_queued_for_deletion():
		return
	var left: int = GameState.inventory.add_item(item, amount)
	var taken: int = amount - left
	if taken <= 0:
		return
	amount = left
	queue_redraw()
	picked.emit(item, taken)
	if amount == 0:
		GameState.set_flag(_flag_name(), true)
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"player"):
		pick()


func _unhandled_input(event: InputEvent) -> void:
	if not tap_to_pick or not (event is InputEventScreenTouch and event.pressed):
		return
	# Coordinate dello schermo -> coordinate del mondo (tiene conto della telecamera).
	var world_pos: Vector2 = get_canvas_transform().affine_inverse() * event.position
	if world_pos.distance_to(global_position) <= tap_radius:
		get_viewport().set_input_as_handled()
		pick()


func _flag_name() -> String:
	if not pickup_id.is_empty():
		return "raccolto:" + pickup_id
	var scene_path: String = owner.scene_file_path if owner else ""
	var node_path: String = str(owner.get_path_to(self)) if owner else name
	return "raccolto:%s:%s" % [scene_path.get_file().get_basename(), node_path]
