extends Node
## Giocatore finto della demo: ha solo la salute.
## Mostra come un nodo di scena si aggancia a salvataggio e oggetti:
## stesso schema che userà il player vero del prototipo.

signal health_changed(value: int)

@export var max_health: int = 100
@export var health: int = 60

## Chiave unica nel salvataggio (gruppo "salvabile").
var save_key: String = "giocatore"


func _ready() -> void:
	add_to_group(SaveManager.SAVE_GROUP)
	# Se si arriva qui da "Carica"/"Continua", riprende la salute salvata.
	SaveManager.restore(self)


## Chiamato da ItemData.use(). Ritorna false per rifiutare l'oggetto (salute già piena).
func apply_item_effect(effect: StringName, value: float, _item: ItemData) -> bool:
	match effect:
		&"cura":
			if health >= max_health:
				return false
			health = mini(health + int(value), max_health)
			health_changed.emit(health)
			return true
	return false


func get_save_data() -> Dictionary:
	return {"salute": health}


func load_save_data(data: Dictionary) -> void:
	health = int(data.get("salute", health))
	health_changed.emit(health)
