extends Node
## Test automatici dei sistemi (zaino, salvataggio, dialoghi), senza grafica.
## Uso: godot --headless --path . res://tests/test_sistemi.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const TEST_SLOT: int = 2

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame # gli autoload sono pronti
	_test_inventario()
	_test_salvataggio()
	_test_raccolta_3d()
	_test_dialoghi_validi()
	_test_dialogo_hjalda()
	_test_equipaggiamento()
	_test_ricette()
	SaveManager.delete_save(TEST_SLOT)
	GameState.new_game()
	print("\n%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


func _test_inventario() -> void:
	print("Zaino")
	var pozione: ItemData = ItemDatabase.get_item(&"pozione_cura")
	var ascia: ItemData = ItemDatabase.get_item(&"ascia_runica")
	check(pozione != null and ascia != null, "gli oggetti si trovano per id")
	check(ItemDatabase.all_ids().size() >= 6, "il database vede tutti i file in data/items")
	var inv: Inventory = Inventory.new()
	inv.max_slots = 3
	check(inv.add_item(pozione, 15) == 0, "15 pozioni entrano (stack da 10)")
	check(inv.slots.size() == 2 and inv.count(&"pozione_cura") == 15, "occupano 2 slot")
	check(inv.add_item(ascia, 2) == 1, "un'ascia non entra: zaino pieno")
	check(inv.is_full(), "zaino pieno")
	check(not inv.remove_item(pozione, 16), "non si tolgono più copie di quelle che ci sono")
	check(inv.remove_item(pozione, 6) and inv.count(&"pozione_cura") == 9, "togliere 6 pozioni")
	check(inv.slots.size() == 2, "lo slot svuotato sparisce")
	var user: _FakeUser = _FakeUser.new()
	check(inv.use_item(&"pozione_cura", user) and user.healed == 30, "usare una pozione cura di 30")
	check(inv.count(&"pozione_cura") == 8, "e ne consuma una")
	check(not inv.use_item(&"ascia_runica", user), "l'ascia non si usa")
	user.full = true
	check(not inv.use_item(&"pozione_cura", user) and inv.count(&"pozione_cura") == 8, "con salute piena la pozione non si consuma")
	var copy: Inventory = Inventory.new()
	copy.load_save_data(inv.to_save_data())
	check(copy.to_save_data() == inv.to_save_data(), "lo zaino si salva e si ricarica uguale")
	copy.load_save_data([["oggetto_che_non_esiste", 3], ["ascia_runica", 1]])
	check(copy.count(&"ascia_runica") == 1 and copy.slots.size() == 1, "gli oggetti sconosciuti nel salvataggio vengono saltati")


func _test_salvataggio() -> void:
	print("Salvataggio")
	GameState.new_game()
	GameState.set_flag("lupi_uccisi", 4)
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 12)
	var node: _FakeSaveNode = _FakeSaveNode.new()
	node.position = Vector2(123.5, -40)
	add_child(node)
	SaveManager.delete_save(TEST_SLOT)
	check(not SaveManager.has_save(TEST_SLOT), "nessun salvataggio all'inizio")
	check(SaveManager.save_game(TEST_SLOT), "salvare")
	check(SaveManager.has_save(TEST_SLOT), "il file esiste")
	check(not FileAccess.file_exists(SaveManager.get_save_path(TEST_SLOT) + ".tmp"), "niente file temporanei rimasti")
	check(SaveManager.get_save_info(TEST_SLOT).has("salvato_il"), "l'intestazione ha la data")

	GameState.new_game()
	node.position = Vector2.ZERO
	check(GameState.inventory.count(&"ferro_grezzo") == 0, "nuova partita: zaino vuoto")
	check(SaveManager.load_game(TEST_SLOT), "caricare")
	check(int(GameState.get_flag("lupi_uccisi", 0)) == 4, "i flag tornano")
	check(GameState.inventory.count(&"ferro_grezzo") == 12, "lo zaino torna")
	check(node.position == Vector2(123.5, -40), "il nodo nel gruppo 'salvabile' torna dov'era")

	# Un nodo che nasce dopo il caricamento (come il player dopo "Continua") recupera i suoi dati.
	node.queue_free()
	var late: _FakeSaveNode = _FakeSaveNode.new()
	add_child(late)
	check(SaveManager.restore(late) and late.position == Vector2(123.5, -40), "un nodo creato dopo recupera i dati con restore()")
	late.queue_free()
	check(SaveManager.get_latest_slot() >= 0, "get_latest_slot trova un salvataggio")
	check(not SaveManager.load_game(1) or SaveManager.has_save(1), "caricare uno slot vuoto fallisce")


func _test_raccolta_3d() -> void:
	print("Raccolta 3D e dati 3D")
	GameState.new_game()
	var pickup: Pickup3D = (load("res://scenes/systems/pickup_3d.tscn") as PackedScene).instantiate()
	pickup.item = ItemDatabase.get_item(&"ferro_grezzo")
	pickup.amount = 4
	pickup.pickup_id = "test_ferro"
	add_child(pickup)
	pickup.pick()
	check(GameState.inventory.count(&"ferro_grezzo") == 4, "Pickup3D mette l'oggetto nello zaino")
	check(GameState.has_flag("raccolto:test_ferro"), "e ricorda di essere stato raccolto")
	var v: Vector3 = Vector3(1.5, -2, 3.25)
	check(SaveManager.data_to_vec3(JSON.parse_string(JSON.stringify(SaveManager.vec3_to_data(v)))) == v, "Vector3 passa dal JSON intatto")


func _test_dialoghi_validi() -> void:
	print("Dialoghi: validità dei file")
	var dir: String = DialogueManager.DIALOGUES_DIR
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	check(not files.is_empty(), "ci sono dialoghi in data/dialogues")
	for file_name in files:
		if not file_name.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [dir, file_name]))
		check(parsed is Dictionary, "%s è JSON valido" % file_name)
		if parsed is Dictionary:
			var problems: PackedStringArray = DialogueManager.validate(parsed)
			check(problems.is_empty(), "%s non ha errori %s" % [file_name, problems])
	var broken: Dictionary = {"start": "a", "nodes": {"a": {"text": "x", "next": "manca"}}}
	check(DialogueManager.validate(broken).size() == 1, "un rimando a un nodo inesistente viene segnalato")


func _test_dialogo_hjalda() -> void:
	print("Dialoghi: percorso con scelte")
	GameState.new_game()
	var lines: Array[Dictionary] = []
	var collect: Callable = func(line: Dictionary) -> void: lines.append(line)
	DialogueManager.line_shown.connect(collect)

	check(DialogueManager.start("hjalda_fabbra"), "avviare il dialogo")
	check(lines[-1]["text"].begins_with("Un viso nuovo"), "primo incontro")
	check(GameState.has_flag("hjalda_conosciuta"), "l'azione set_flag è eseguita")
	DialogueManager.advance()
	DialogueManager.advance()
	check(lines[-1]["choices"].size() == 3, "senza pelli: 3 scelte (lo scambio è nascosto)")
	DialogueManager.advance()
	check(lines[-1]["text"] == "Che ti serve?", "advance non salta le scelte")
	DialogueManager.choose(0)
	check(GameState.inventory.count(&"pozione_cura") == 1, "la scelta pozione dà una pozione")
	DialogueManager.advance()
	check(lines[-1]["choices"].size() == 2, "la pozione non si può chiedere due volte")
	DialogueManager.choose(0) # cripta
	check(lines[-1]["text"].begins_with("È chiusa"), "senza chiave: ramo 'cripta_niente'")
	DialogueManager.advance()
	DialogueManager.choose(1) # niente
	DialogueManager.advance()
	check(not DialogueManager.is_active(), "il dialogo finisce")

	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 3)
	GameState.inventory.add_item_by_id(&"chiave_della_cripta")
	DialogueManager.start("hjalda_fabbra")
	check(lines[-1]["text"].begins_with("Di nuovo tu"), "seconda volta: saluto diverso")
	DialogueManager.advance()
	check(lines[-1]["choices"].size() == 3, "con 3 pelli compare lo scambio")
	DialogueManager.choose(0)
	check(GameState.inventory.count(&"pelle_di_lupo") == 0 and GameState.inventory.count(&"ascia_runica") == 1, "scambio: pelli via, ascia nello zaino")
	DialogueManager.advance()
	DialogueManager.choose(0) # cripta
	check(lines[-1]["text"].begins_with("Quella chiave"), "con la chiave: ramo 'cripta_chiave'")
	DialogueManager.end()
	DialogueManager.line_shown.disconnect(collect)


class _FakeUser:
	var healed: int = 0
	var full: bool = false

	func apply_item_effect(effect: StringName, value: float, _item: ItemData) -> bool:
		if full or effect != &"cura":
			return false
		healed += int(value)
		return true


class _FakeSaveNode extends Node2D:
	var save_key: String = "nodo_di_prova"

	func _init() -> void:
		add_to_group(SaveManager.SAVE_GROUP)

	func get_save_data() -> Dictionary:
		return {"pos": SaveManager.vec2_to_data(position)}

	func load_save_data(data: Dictionary) -> void:
		position = SaveManager.data_to_vec2(data.get("pos"))


func _test_equipaggiamento() -> void:
	print("Equipaggiamento")
	var inv: Inventory = Inventory.new()
	inv.max_slots = 2
	var eq: Equipment = Equipment.new()
	inv.add_item_by_id(&"ascia_di_ferro")
	inv.add_item_by_id(&"pozione_cura", 2)
	check(not eq.equip_from(inv, 1), "una pozione non si indossa")
	check(eq.equip_from(inv, 0) and eq.get_item(&"arma").id == &"ascia_di_ferro", "l'ascia va nello slot arma")
	check(inv.count(&"ascia_di_ferro") == 0, "e lascia lo zaino")
	check(eq.bonus(&"attacco") == 1, "bonus d'attacco dell'ascia")
	inv.add_item_by_id(&"ascia_runica")
	check(eq.equip_from(inv, 1) and eq.get_item(&"arma").id == &"ascia_runica", "l'ascia runica sostituisce quella di ferro")
	check(inv.count(&"ascia_di_ferro") == 1, "la vecchia arma torna nello zaino")
	inv.add_item_by_id(&"pozione_cura", 1)
	check(inv.is_full() and not eq.unequip_to(inv, &"arma"), "con lo zaino pieno non si toglie niente")
	var copia: Equipment = Equipment.new()
	copia.load_save_data(eq.to_save_data())
	check(copia.to_save_data() == eq.to_save_data(), "l'equipaggiamento si salva e si ricarica uguale")
	copia.load_save_data({"arma": "oggetto_inesistente", "elmo": "ascia_runica", "zampe": "elmo_di_ferro"})
	check(copia.items.is_empty(), "oggetti, slot o abbinamenti sbagliati nel salvataggio vengono saltati")
	for id: StringName in ItemDatabase.all_ids():
		var item: ItemData = ItemDatabase.get_item(id)
		if item.is_equippable():
			check(Equipment.SLOTS.has(item.equip_slot), "%s: slot '%s' valido" % [id, item.equip_slot])


func _test_ricette() -> void:
	print("Ricette")
	var ricette: Array[RecipeData] = Crafting.all_recipes()
	check(ricette.size() >= 5, "il banco vede le ricette in data/recipes")
	for r: RecipeData in ricette:
		check(ItemDatabase.has_item(r.result), "%s: il risultato '%s' esiste" % [r.id, r.result])
		check(Crafting.CATEGORIES.has(r.category), "%s: categoria '%s' valida" % [r.id, r.category])
		check(not r.ingredients.is_empty(), "%s: ha degli ingredienti" % r.id)
		for id: Variant in r.ingredients:
			check(ItemDatabase.has_item(StringName(str(id))) and int(r.ingredients[id]) > 0, "%s: ingrediente '%s' valido" % [r.id, id])
	for id: StringName in ItemDatabase.all_ids():
		check(ItemDatabase.get_item(id).icon != null, "%s ha un'icona" % id)
	var pozione: RecipeData = Crafting.get_recipe(&"pozione_cura")
	var inv: Inventory = Inventory.new()
	inv.max_slots = 3
	check(not Crafting.can_craft(pozione, inv), "senza ingredienti non si crea")
	inv.add_item_by_id(&"bacche_rosse", 4)
	inv.add_item_by_id(&"muschio_di_betulla", 1)
	check(Crafting.max_crafts(pozione, inv) == 1, "con 4 bacche e 1 muschio si crea una pozione")
	check(Crafting.craft(pozione, inv), "creare la pozione")
	check(inv.count(&"pozione_cura") == 1 and inv.count(&"bacche_rosse") == 2 and inv.count(&"muschio_di_betulla") == 0, "ingredienti consumati, pozione nello zaino")
	check(not Crafting.craft(pozione, inv), "finito il muschio non si crea più")
	var pieno: Inventory = Inventory.new()
	pieno.max_slots = 2
	pieno.add_item_by_id(&"pelle_di_lupo", 3)
	pieno.add_item_by_id(&"chiave_della_cripta", 1)
	var corazza: RecipeData = Crafting.get_recipe(&"corazza_di_pelle")
	check(Crafting.craft(corazza, pieno), "le pelli consumate liberano lo slot per la corazza")
	var stretto: Inventory = Inventory.new()
	stretto.max_slots = 2
	stretto.add_item_by_id(&"pelle_di_lupo", 4)
	stretto.add_item_by_id(&"chiave_della_cripta", 1)
	check(not Crafting.craft(corazza, stretto) and stretto.count(&"pelle_di_lupo") == 4, "zaino pieno: niente si consuma")
