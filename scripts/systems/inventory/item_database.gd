class_name ItemDatabase
extends RefCounted
## Trova le definizioni degli oggetti per id, leggendo i .tres in res://data/items/.
## Esempio: ItemDatabase.get_item(&"pozione_cura")

const ITEMS_DIR: String = "res://data/items"

static var _cache: Dictionary = {}
static var _scanned: bool = false


static func get_item(id: StringName) -> ItemData:
	if not _scanned:
		_scan()
	var item: ItemData = _cache.get(id)
	if item == null:
		push_error("ItemDatabase: oggetto '%s' non trovato in %s" % [id, ITEMS_DIR])
	return item


static func has_item(id: StringName) -> bool:
	if not _scanned:
		_scan()
	return _cache.has(id)


static func all_ids() -> Array[StringName]:
	if not _scanned:
		_scan()
	var ids: Array[StringName] = []
	ids.assign(_cache.keys())
	ids.sort()
	return ids


static func _scan() -> void:
	_scanned = true
	_cache.clear()
	# list_directory funziona anche nella build esportata (dove i file possono essere rimappati).
	for file_name: String in ResourceLoader.list_directory(ITEMS_DIR):
		if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
			continue
		var item: ItemData = load("%s/%s" % [ITEMS_DIR, file_name]) as ItemData
		if item == null:
			continue
		var expected: StringName = StringName(file_name.get_basename())
		if item.id == &"":
			item.id = expected
		elif item.id != expected:
			push_warning("ItemDatabase: %s ha id '%s', diverso dal nome del file" % [file_name, item.id])
		_cache[item.id] = item
