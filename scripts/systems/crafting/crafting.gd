class_name Crafting
extends RefCounted
## Ricette e creazione degli oggetti. Le ricette sono i file .tres in res://data/recipes/.
##
##     Crafting.all_recipes()                       # tutte, in ordine
##     Crafting.can_craft(ricetta, GameState.inventory)
##     Crafting.craft(ricetta, GameState.inventory)  # toglie gli ingredienti e aggiunge il risultato

const RECIPES_DIR: String = "res://data/recipes"
const CATEGORIES: Array[String] = ["Pozioni", "Armi", "Attrezzi", "Armature", "Materiali"]

static var _recipes: Array[RecipeData] = []
static var _scanned: bool = false


static func all_recipes() -> Array[RecipeData]:
	if not _scanned:
		_scan()
	return _recipes


## Ricette visibili al giocatore (quelle con required_flag solo se il flag è vero).
## Degli attrezzi di raccolta si vede solo il prossimo livello (autoload Raccolta).
static func available_recipes(category: String = "") -> Array[RecipeData]:
	var list: Array[RecipeData] = []
	var raccolta: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Raccolta")
	for recipe: RecipeData in all_recipes():
		if not category.is_empty() and recipe.category != category:
			continue
		if not recipe.required_flag.is_empty() and not GameState.has_flag(recipe.required_flag):
			continue
		if raccolta != null and not raccolta.call(&"ricetta_utile", recipe.result):
			continue
		list.append(recipe)
	return list


static func get_recipe(id: StringName) -> RecipeData:
	for recipe: RecipeData in all_recipes():
		if recipe.id == id:
			return recipe
	return null


## Quante volte si può creare con quello che c'è nello zaino.
static func max_crafts(recipe: RecipeData, inventory: Inventory) -> int:
	var best: int = 999
	for id: Variant in recipe.ingredients:
		var need: int = int(recipe.ingredients[id])
		if need > 0:
			best = mini(best, inventory.count(StringName(str(id))) / need)
	return 0 if recipe.ingredients.is_empty() else best


static func can_craft(recipe: RecipeData, inventory: Inventory) -> bool:
	return recipe != null and max_crafts(recipe, inventory) > 0 and recipe.result_item() != null


## Crea l'oggetto. Ritorna false, senza toccare lo zaino, se mancano ingredienti o non c'è posto.
static func craft(recipe: RecipeData, inventory: Inventory) -> bool:
	if not can_craft(recipe, inventory):
		return false
	var item: ItemData = recipe.result_item()
	# Prova su una copia: se il risultato non entra non si consuma niente.
	var test: Inventory = Inventory.new()
	test.max_slots = inventory.max_slots
	test.load_save_data(inventory.to_save_data())
	for id: Variant in recipe.ingredients:
		test.remove_item_by_id(StringName(str(id)), int(recipe.ingredients[id]))
	if test.add_item(item, recipe.result_amount) > 0:
		return false
	for id: Variant in recipe.ingredients:
		inventory.remove_item_by_id(StringName(str(id)), int(recipe.ingredients[id]))
	inventory.add_item(item, recipe.result_amount)
	return true


static func _scan() -> void:
	_scanned = true
	_recipes.clear()
	for file_name: String in ResourceLoader.list_directory(RECIPES_DIR):
		if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
			continue
		var recipe: RecipeData = load("%s/%s" % [RECIPES_DIR, file_name]) as RecipeData
		if recipe == null:
			continue
		if recipe.id == &"":
			recipe.id = StringName(file_name.get_basename())
		_recipes.append(recipe)
	_recipes.sort_custom(func(a: RecipeData, b: RecipeData) -> bool:
		var ca: int = CATEGORIES.find(a.category)
		var cb: int = CATEGORIES.find(b.category)
		return ca < cb if ca != cb else (a.order < b.order if a.order != b.order else String(a.id) < String(b.id)))
