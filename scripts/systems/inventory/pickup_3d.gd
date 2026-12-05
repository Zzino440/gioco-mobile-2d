class_name Pickup3D
extends Area3D
## Versione 3D di Pickup: oggetto a terra raccolto quando ci entra un corpo del gruppo "player".
## Come in 2D, una volta raccolto non ricompare nemmeno dopo il caricamento
## (flag "raccolto:<scena>:<percorso nodo>" in GameState).
## Il modello si mette come figlio (es. un MeshInstance3D al posto di "Segnaposto").

signal picked(item: ItemData, amount: int)

@export var item: ItemData
@export_range(1, 999) var amount: int = 1
## Se vuoto viene ricavato da scena e percorso del nodo. Impostarlo se il nodo può essere rinominato.
@export var pickup_id: String = ""
## Rotazione del segnaposto in gradi al secondo, per farlo notare. 0 = fermo.
@export var spin_speed: float = 90.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if GameState.has_flag(_flag_name()):
		queue_free()


func _process(delta: float) -> void:
	if spin_speed != 0.0:
		rotate_y(deg_to_rad(spin_speed) * delta)


## Prova a mettere l'oggetto nello zaino. Se lo zaino è pieno ne raccoglie solo una parte.
func pick() -> void:
	if item == null or is_queued_for_deletion():
		return
	var left: int = GameState.inventory.add_item(item, amount)
	var taken: int = amount - left
	if taken <= 0:
		return
	amount = left
	picked.emit(item, taken)
	if amount == 0:
		GameState.set_flag(_flag_name(), true)
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"player"):
		pick()


func _flag_name() -> String:
	if not pickup_id.is_empty():
		return "raccolto:" + pickup_id
	var scene_path: String = owner.scene_file_path if owner else ""
	var node_path: String = str(owner.get_path_to(self)) if owner else name
	return "raccolto:%s:%s" % [scene_path.get_file().get_basename(), node_path]
