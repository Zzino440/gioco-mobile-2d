class_name Inventory
extends Resource
## Uno zaino a slot: ogni slot contiene un oggetto e una quantità (fino a max_stack).
## Usato per il giocatore (GameState.inventory), ma va bene anche per forzieri e mercanti.
## Quando il contenuto cambia emette il segnale "changed" (di Resource): la UI ci si collega.

signal item_added(item: ItemData, amount: int)
signal item_removed(item: ItemData, amount: int)
signal item_used(item: ItemData, user: Object)

## Numero massimo di slot. 0 = illimitati.
@export var max_slots: int = 0

## Ogni slot è { "item": ItemData, "quantity": int }. Leggere, non modificare da fuori.
var slots: Array[Dictionary] = []


## Aggiunge oggetti riempiendo prima gli slot già iniziati.
## Ritorna quante copie NON ci sono state (0 = tutte aggiunte).
func add_item(item: ItemData, amount: int = 1) -> int:
	if item == null or amount <= 0:
		return amount
	var left: int = amount
	for slot: Dictionary in slots:
		if left == 0:
			break
		if slot["item"] == item and slot["quantity"] < item.max_stack:
			var moved: int = mini(left, item.max_stack - slot["quantity"])
			slot["quantity"] += moved
			left -= moved
	while left > 0 and (max_slots == 0 or slots.size() < max_slots):
		var moved: int = mini(left, item.max_stack)
		slots.append({"item": item, "quantity": moved})
		left -= moved
	var added: int = amount - left
	if added > 0:
		item_added.emit(item, added)
		emit_changed()
	return left


func add_item_by_id(id: StringName, amount: int = 1) -> int:
	var item: ItemData = ItemDatabase.get_item(id)
	return add_item(item, amount) if item else amount


## Toglie copie di un oggetto (dagli ultimi slot). Ritorna false, senza togliere nulla, se non bastano.
func remove_item(item: ItemData, amount: int = 1) -> bool:
	if item == null or amount <= 0 or count(item.id) < amount:
		return false
	var left: int = amount
	for i in range(slots.size() - 1, -1, -1):
		if slots[i]["item"] != item:
			continue
		var taken: int = mini(left, slots[i]["quantity"])
		slots[i]["quantity"] -= taken
		left -= taken
		if slots[i]["quantity"] == 0:
			slots.remove_at(i)
		if left == 0:
			break
	item_removed.emit(item, amount)
	emit_changed()
	return true


func remove_item_by_id(id: StringName, amount: int = 1) -> bool:
	var item: ItemData = _find_item(id)
	return remove_item(item, amount) if item else false


func count(id: StringName) -> int:
	var total: int = 0
	for slot: Dictionary in slots:
		if slot["item"].id == id:
			total += slot["quantity"]
	return total


func has_item(id: StringName, amount: int = 1) -> bool:
	return count(id) >= amount


## Usa l'oggetto nello slot indicato. user riceve l'effetto (vedi ItemData.use).
func use_slot(index: int, user: Object = null) -> bool:
	if index < 0 or index >= slots.size():
		return false
	var item: ItemData = slots[index]["item"]
	if not item.use(user):
		return false
	item_used.emit(item, user)
	if item.consumed_on_use:
		slots[index]["quantity"] -= 1
		if slots[index]["quantity"] <= 0:
			slots.remove_at(index)
		item_removed.emit(item, 1)
		emit_changed()
	return true


## Usa la prima copia di un oggetto per id.
func use_item(id: StringName, user: Object = null) -> bool:
	for i in slots.size():
		if slots[i]["item"].id == id:
			return use_slot(i, user)
	return false


func clear() -> void:
	slots.clear()
	emit_changed()


## Riordina gli slot: prima l'equipaggiamento, poi consumabili, materiali e oggetti di missione;
## a parità i più rari prima, poi per nome. Non cambia le quantità.
func ordina() -> void:
	const ORDINE: Array[int] = [ItemData.Category.EQUIPAGGIAMENTO, ItemData.Category.CONSUMABILE, ItemData.Category.MATERIALE, ItemData.Category.MISSIONE]
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia: ItemData = a["item"]
		var ib: ItemData = b["item"]
		var ca: int = ORDINE.find(ia.category)
		var cb: int = ORDINE.find(ib.category)
		if ca != cb:
			return ca < cb
		if ia.rarita != ib.rarita:
			return ia.rarita > ib.rarita
		if ia.display_name != ib.display_name:
			return ia.display_name < ib.display_name
		return int(a["quantity"]) > int(b["quantity"]))
	emit_changed()


func is_full() -> bool:
	return max_slots > 0 and slots.size() >= max_slots


## Dati per il salvataggio: [["pozione_cura", 3], ["ferro", 12], ...]
func to_save_data() -> Array:
	var data: Array = []
	for slot: Dictionary in slots:
		data.append([String(slot["item"].id), slot["quantity"]])
	return data


func load_save_data(data: Array) -> void:
	slots.clear()
	for entry: Variant in data:
		if not entry is Array or entry.size() != 2:
			continue
		var item: ItemData = ItemDatabase.get_item(StringName(entry[0]))
		if item == null:
			continue # oggetto rimosso dal gioco: lo si salta invece di rompere il salvataggio
		slots.append({"item": item, "quantity": clampi(int(entry[1]), 1, item.max_stack)})
	emit_changed()


func _find_item(id: StringName) -> ItemData:
	for slot: Dictionary in slots:
		if slot["item"].id == id:
			return slot["item"]
	return null
