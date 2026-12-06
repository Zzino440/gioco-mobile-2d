class_name RecipeData
extends Resource
## Una ricetta di creazione: quali oggetti servono e cosa si ottiene.
## Ogni ricetta è un file .tres in res://data/recipes/ con id uguale al nome del file.
## In Godot: tasto destro su data/recipes -> Nuova risorsa -> RecipeData.

## Identificativo stabile (nome del file).
@export var id: StringName
## Id dell'oggetto creato (un file in data/items/).
@export var result: StringName
@export_range(1, 99) var result_amount: int = 1
## Ingredienti: id oggetto -> quantità, es. { &"ferro_grezzo": 2, &"legno": 1 }.
@export var ingredients: Dictionary = {}
## Scheda in cui compare: "Pozioni", "Armi", "Attrezzi", "Armature", "Rune", "Materiali".
@export var category: String = "Materiali"
## Ordine nella lista (più basso = prima).
@export var order: int = 0
## Se impostato, la ricetta compare solo quando questo flag di GameState è vero
## (es. "ricetta_ascia_imparata" dato da un dialogo). Vuoto = sempre disponibile.
@export var required_flag: String = ""


func result_item() -> ItemData:
	return ItemDatabase.get_item(result)
