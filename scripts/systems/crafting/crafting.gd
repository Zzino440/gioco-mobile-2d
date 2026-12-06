class_name Crafting
extends RefCounted
## Ricette e creazione degli oggetti. Le ricette sono i file .tres in res://data/recipes/.
##
##     Crafting.all_recipes()                       # tutte, in ordine
##     Crafting.can_craft(ricetta, GameState.inventory)
##     Crafting.craft(ricetta, GameState.inventory)  # toglie gli ingredienti e aggiunge il risultato
##     Crafting.craft(ricetta, GameState.inventory, Crafting.scorta_campo())  # al campo usa anche il magazzino

const RECIPES_DIR: String = "res://data/recipes"
const CATEGORIES: Array[String] = ["Pozioni", "Armi", "Attrezzi", "Armature", "Rune", "Materiali"]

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


## Il magazzino dell'accampamento quando ci si è (gli ingredienti si prendono anche da lì), altrimenti null.
static func scorta_campo() -> Inventory:
	var spedizione: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Spedizione")
	if spedizione == null or spedizione.get(&"fase") != 0: # 0 = Spedizione.Fase.ACCAMPAMENTO
		return null
	return spedizione.get(&"magazzino") as Inventory


## Quanti ne ha lo zaino più l'eventuale scorta (magazzino).
static func conta(id: StringName, inventory: Inventory, scorta: Inventory = null) -> int:
	return inventory.count(id) + (scorta.count(id) if scorta != null else 0)


## Quante volte si può creare con quello che c'è nello zaino (e nella scorta, se c'è).
static func max_crafts(recipe: RecipeData, inventory: Inventory, scorta: Inventory = null) -> int:
	var best: int = 999
	for id: Variant in recipe.ingredients:
		var need: int = int(recipe.ingredients[id])
		if need > 0:
			best = mini(best, conta(StringName(str(id)), inventory, scorta) / need)
	return 0 if recipe.ingredients.is_empty() else best


static func can_craft(recipe: RecipeData, inventory: Inventory, scorta: Inventory = null) -> bool:
	return recipe != null and max_crafts(recipe, inventory, scorta) > 0 and recipe.result_item() != null


## Crea l'oggetto. Gli ingredienti si prendono prima dallo zaino, poi dalla scorta.
## Il risultato va nello zaino; se non entra va nella scorta, e senza scorta non si crea niente.
## Ritorna false, senza toccare niente, se mancano ingredienti o non c'è posto.
static func craft(recipe: RecipeData, inventory: Inventory, scorta: Inventory = null) -> bool:
	if not can_craft(recipe, inventory, scorta):
		return false
	var item: ItemData = recipe.result_item()
	# Prova su una copia dello zaino: se il risultato non entra (e non c'è scorta) non si consuma niente.
	var test: Inventory = Inventory.new()
	test.max_slots = inventory.max_slots
	test.load_save_data(inventory.to_save_data())
	for id: Variant in recipe.ingredients:
		var chiave: StringName = StringName(str(id))
		test.remove_item_by_id(chiave, mini(int(recipe.ingredients[id]), test.count(chiave)))
	if test.add_item(item, recipe.result_amount) > 0 and scorta == null:
		return false
	for id: Variant in recipe.ingredients:
		var chiave: StringName = StringName(str(id))
		var serve: int = int(recipe.ingredients[id])
		var dallo_zaino: int = mini(serve, inventory.count(chiave))
		if dallo_zaino > 0:
			inventory.remove_item_by_id(chiave, dallo_zaino)
		if serve > dallo_zaino:
			scorta.remove_item_by_id(chiave, serve - dallo_zaino)
	var avanzati: int = inventory.add_item(item, recipe.result_amount)
	if avanzati > 0:
		scorta.add_item(item, avanzati)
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
