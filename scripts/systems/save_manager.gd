extends Node
## Autoload "SaveManager": salva e carica la partita in file JSON dentro user://salvataggi/.
##
## Chi vuole essere salvato ha due modi per agganciarsi:
## 1. Sistemi globali (autoload): SaveManager.register_provider("chiave", get_data, load_data).
## 2. Nodi di scena (player, forzieri, NPC): entrano nel gruppo "salvabile", hanno
##    la proprietà o il metodo save_key (stringa unica) e i metodi
##    get_save_data() -> Dictionary e load_save_data(data: Dictionary) -> void.
##    Un nodo che nasce dopo il caricamento (es. il player dopo "Continua")
##    chiama SaveManager.restore(self) nel suo _ready().
##
## I dati devono essere tipi JSON (numeri, stringhe, bool, array, dizionari):
## per Vector2/Vector3 usare vec2_to_data() / data_to_vec2() e vec3_to_data() / data_to_vec3().
## Il gruppo "salvabile" accetta qualsiasi Node (2D, 3D o UI).

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_failed(slot: int, reason: String)

## Versione del formato del file. Se cambia in modo incompatibile, aggiungere
## una migrazione in _migrate() invece di rompere i salvataggi dei giocatori.
const FORMAT_VERSION: int = 3
const SAVE_DIR: String = "user://salvataggi"
const SAVE_GROUP: StringName = &"salvabile"
const MAX_SLOTS: int = 3

## Fornitori registrati: chiave -> { "get": Callable, "load": Callable }
var _providers: Dictionary = {}
## Dati dei nodi letti dall'ultimo caricamento, in attesa che il nodo nasca.
var _pending_nodes: Dictionary = {}
## Slot dell'ultima partita salvata o caricata (per "Continua").
var current_slot: int = 0


func register_provider(key: String, get_data: Callable, load_data: Callable) -> void:
	_providers[key] = {"get": get_data, "load": load_data}


func unregister_provider(key: String) -> void:
	_providers.erase(key)


func get_save_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(get_save_path(slot))


## Lo slot salvato più di recente, o -1 se non c'è nessun salvataggio.
## Il menu principale lo usa per mostrare o nascondere "Continua".
func get_latest_slot() -> int:
	var best: int = -1
	var best_time: float = -1.0
	for slot in MAX_SLOTS:
		var info: Dictionary = get_save_info(slot)
		if not info.is_empty() and float(info.get("salvato_il", 0.0)) > best_time:
			best_time = float(info.get("salvato_il", 0.0))
			best = slot
	return best


## Intestazione del salvataggio (data, scena, tempo di gioco) senza caricarlo.
func get_save_info(slot: int = 0) -> Dictionary:
	var data: Dictionary = _read_file(slot)
	if data.is_empty():
		return {}
	return data.get("info", {})


func save_game(slot: int = 0) -> bool:
	var scene: Node = get_tree().current_scene
	var info: Dictionary = {
		"salvato_il": Time.get_unix_time_from_system(),
		"scena": scene.scene_file_path if scene else "",
		"tempo_di_gioco": GameState.play_time if has_node("/root/GameState") else 0.0,
	}
	var systems: Dictionary = {}
	for key: String in _providers:
		systems[key] = _providers[key]["get"].call()
	# Si parte dai dati di nodi non presenti ora (es. altre scene) e si aggiornano con quelli vivi.
	var nodes: Dictionary = _pending_nodes.duplicate(true)
	for node: Node in get_tree().get_nodes_in_group(SAVE_GROUP):
		var key: String = _node_key(node)
		if key.is_empty() or not node.has_method("get_save_data"):
			push_warning("SaveManager: il nodo %s è nel gruppo '%s' ma manca save_key o get_save_data()" % [node.get_path(), SAVE_GROUP])
			continue
		nodes[key] = node.get_save_data()
	var data: Dictionary = {"versione_formato": FORMAT_VERSION, "info": info, "sistemi": systems, "nodi": nodes}

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	# Scrittura sicura: prima un file temporaneo, poi lo si rinomina.
	# Se il telefono si spegne a metà, il vecchio salvataggio resta intatto.
	var path: String = get_save_path(slot)
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		var reason: String = "impossibile scrivere %s (%s)" % [tmp_path, error_string(FileAccess.get_open_error())]
		push_error("SaveManager: " + reason)
		save_failed.emit(slot, reason)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var err: Error = DirAccess.rename_absolute(tmp_path, path)
	if err != OK:
		push_error("SaveManager: rinomina fallita (%s)" % error_string(err))
		save_failed.emit(slot, error_string(err))
		return false
	current_slot = slot
	game_saved.emit(slot)
	return true


## Carica i dati nei sistemi e nei nodi presenti. Non cambia scena:
## chi chiama (es. il menu "Continua") può usare get_save_info(slot)["scena"].
func load_game(slot: int = 0) -> bool:
	var data: Dictionary = _read_file(slot)
	if data.is_empty():
		return false
	data = _migrate(data)
	var systems: Dictionary = data.get("sistemi", {})
	for key: String in _providers:
		if systems.has(key):
			_providers[key]["load"].call(systems[key])
	_pending_nodes = data.get("nodi", {})
	for node: Node in get_tree().get_nodes_in_group(SAVE_GROUP):
		restore(node)
	current_slot = slot
	game_loaded.emit(slot)
	return true


## Applica a un nodo i dati dell'ultimo caricamento, se ce ne sono. Ritorna true se li ha applicati.
func restore(node: Node) -> bool:
	var key: String = _node_key(node)
	if key.is_empty() or not _pending_nodes.has(key) or not node.has_method("load_save_data"):
		return false
	node.load_save_data(_pending_nodes[key])
	return true


func delete_save(slot: int = 0) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(get_save_path(slot))


# --- Agganci per la schermata iniziale (pulsanti "Continua" e "Nuova partita") ---

## true se c'è almeno un salvataggio: il menu abilita "Continua".
func esiste_salvataggio() -> bool:
	return get_latest_slot() >= 0


## Azzera lo stato per una nuova partita (non cancella i file di salvataggio).
func nuova_partita() -> void:
	GameState.new_game()


## Carica il salvataggio più recente. Il menu poi apre la scena:
## quella salvata è in get_save_info(current_slot)["scena"].
func carica_partita() -> bool:
	var slot: int = get_latest_slot()
	return slot >= 0 and load_game(slot)


## Dimentica i dati in attesa (da chiamare quando si inizia una nuova partita).
func clear_pending() -> void:
	_pending_nodes.clear()


static func vec2_to_data(v: Vector2) -> Array:
	return [v.x, v.y]


static func data_to_vec2(data: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if data is Array and data.size() == 2:
		return Vector2(float(data[0]), float(data[1]))
	return fallback


static func vec3_to_data(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func data_to_vec3(data: Variant, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if data is Array and data.size() == 3:
		return Vector3(float(data[0]), float(data[1]), float(data[2]))
	return fallback


func _node_key(node: Node) -> String:
	if node.has_method("get_save_key"):
		return str(node.get_save_key())
	var key: Variant = node.get("save_key")
	return str(key) if key != null else ""


func _read_file(slot: int) -> Dictionary:
	var path: String = get_save_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("SaveManager: salvataggio %s illeggibile" % path)
		return {}
	return parsed


func _migrate(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("versione_formato", 1))
	if version > FORMAT_VERSION:
		push_warning("SaveManager: salvataggio creato da una versione più nuova del gioco (%d)" % version)
	if version < 2:
		# 0.7.0: nasce il sistema "spedizione" (magazzino, equipaggiamento, sacca sicura).
		# I salvataggi più vecchi partono con lo stato iniziale invece di tenere quello della sessione.
		var sistemi: Dictionary = data.get("sistemi", {})
		if not sistemi.has("spedizione"):
			sistemi["spedizione"] = {}
		data["sistemi"] = sistemi
		version = 2
	if version < 3:
		# Nasce il sistema "incarichi" (incarichi degli abitanti e reputazione).
		var sistemi: Dictionary = data.get("sistemi", {})
		if not sistemi.has("incarichi"):
			sistemi["incarichi"] = {}
		data["sistemi"] = sistemi
		version = 3
	data["versione_formato"] = maxi(version, int(data.get("versione_formato", 1)))
	return data
