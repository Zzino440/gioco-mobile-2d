class_name Equipment
extends Resource
## Equipaggiamento indossato, versione di ripiego usata dallo zaino quando non c'è l'autoload Spedizione
## (che ha lo stesso elenco di slot e regole più complete). Un oggetto per slot.
## Gli oggetti si spostano dallo zaino allo slot e viceversa, così non si duplicano mai.
## Il giocatore è GameState.equipment; il segnale "changed" (di Resource) avvisa UI e combattimento.
##
##     GameState.equipment.equip_from(GameState.inventory, indice_slot_zaino)
##     GameState.equipment.unequip_to(GameState.inventory, &"arma")
##     GameState.equipment.bonus(&"attacco")   # somma degli attack_bonus indossati

const SLOTS: Array[StringName] = [&"arma", &"scudo", &"elmo", &"corazza", &"stivali", &"amuleto", &"sacca"]
## Nomi da mostrare nell'interfaccia.
const SLOT_NAMES: Dictionary = {
	&"arma": "Arma", &"scudo": "Scudo", &"elmo": "Elmo", &"corazza": "Corazza",
	&"stivali": "Stivali", &"amuleto": "Amuleto", &"sacca": "Sacca",
}

## slot -> ItemData (solo gli slot occupati). Leggere, non modificare da fuori.
var items: Dictionary = {}


func get_item(slot: StringName) -> ItemData:
	return items.get(slot)


## Indossa l'oggetto nello slot `index` dello zaino. Se lo slot era occupato,
## il vecchio oggetto torna nello zaino. Ritorna false se non si può (non indossabile, zaino pieno).
func equip_from(inventory: Inventory, index: int) -> bool:
	if index < 0 or index >= inventory.slots.size():
		return false
	var item: ItemData = inventory.slots[index]["item"]
	if not item.is_equippable() or not SLOTS.has(item.equip_slot):
		return false
	var old: ItemData = items.get(item.equip_slot)
	inventory.remove_item(item, 1)
	if old != null and inventory.add_item(old, 1) > 0:
		# Non c'è posto per il vecchio oggetto: si annulla tutto.
		inventory.add_item(item, 1)
		return false
	items[item.equip_slot] = item
	emit_changed()
	return true


## Toglie l'oggetto dallo slot e lo rimette nello zaino. False se lo zaino è pieno.
func unequip_to(inventory: Inventory, slot: StringName) -> bool:
	var item: ItemData = items.get(slot)
	if item == null or inventory.add_item(item, 1) > 0:
		return false
	items.erase(slot)
	emit_changed()
	return true


## Somma di un bonus su tutto l'equipaggiamento: &"attacco" o &"difesa".
func bonus(stat: StringName) -> int:
	var total: int = 0
	for item: ItemData in items.values():
		match stat:
			&"attacco":
				total += item.attack_bonus
			&"difesa":
				total += item.defense_bonus
	return total


func clear() -> void:
	items.clear()
	emit_changed()


## Dati per il salvataggio: { "arma": "ascia_runica", ... }
func to_save_data() -> Dictionary:
	var data: Dictionary = {}
	for slot: StringName in items:
		data[String(slot)] = String(items[slot].id)
	return data


func load_save_data(data: Variant) -> void:
	items.clear()
	if data is Dictionary:
		for slot: Variant in data:
			var key: StringName = StringName(str(slot))
			if not SLOTS.has(key) or not ItemDatabase.has_item(StringName(str(data[slot]))):
				continue # slot o oggetto rimosso dal gioco: si salta
			var item: ItemData = ItemDatabase.get_item(StringName(str(data[slot])))
			if item.equip_slot == key:
				items[key] = item
	emit_changed()
