extends Node
## Autoload "GameState": lo stato della partita che non appartiene a una scena.
## - flags: fatti del mondo ("fabbro_conosciuto", "missione_lupi" = 2...), usati da dialoghi e missioni.
## - inventory: lo zaino del giocatore.
## - play_time: secondi di gioco, mostrati nel menu "Continua".
## Si salva da solo tramite SaveManager con la chiave "game_state".

signal flag_changed(flag_name: String, value: Variant)
## Emesso da new_game(): gli altri sistemi (es. Spedizione) azzerano il proprio stato.
signal new_game_started

const STARTING_SLOTS: int = 24
## Oggetti con cui inizia una nuova partita dal menu (id -> quantità).
## Pozioni, più il ferro e il legno della prima accetta e del primo piccone: gli attrezzi si
## costruiscono al banco (primo passo del tutorial), il resto si trova nel mondo.
const STARTING_ITEMS: Dictionary = {
	&"pozione_cura": 2,
	&"ferro_grezzo": 4,
	&"legno": 4,
}

var flags: Dictionary = {}
var inventory: Inventory
var play_time: float = 0.0
## Se false il tempo di gioco non avanza (menu, pausa).
var counting_time: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	new_game()
	SaveManager.register_provider("game_state", get_save_data, load_save_data)


func _process(delta: float) -> void:
	if counting_time:
		play_time += delta


## Azzera tutto per una nuova partita.
func new_game() -> void:
	flags.clear()
	play_time = 0.0
	# Lo stesso zaino viene svuotato, non sostituito: chi è collegato al segnale changed resta collegato.
	if inventory == null:
		inventory = Inventory.new()
	inventory.max_slots = STARTING_SLOTS
	inventory.clear()
	SaveManager.clear_pending()
	new_game_started.emit()


## Riempie lo zaino con STARTING_ITEMS (pozioni e materiali dei primi attrezzi). La chiama il menu iniziale dopo "Nuova partita".
func give_starting_items() -> void:
	for id: StringName in STARTING_ITEMS:
		inventory.add_item_by_id(id, int(STARTING_ITEMS[id]))


func set_flag(flag_name: String, value: Variant = true) -> void:
	# Il confronto si fa solo tra valori dello stesso tipo: un testo e un bool non sono confrontabili.
	if flags.has(flag_name) and typeof(flags[flag_name]) == typeof(value) and flags[flag_name] == value:
		return
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)


## Toglie del tutto un flag (get_flag torna a dare il valore predefinito).
func clear_flag(flag_name: String) -> void:
	if flags.has(flag_name):
		flags.erase(flag_name)
		flag_changed.emit(flag_name, null)


func get_flag(flag_name: String, default: Variant = null) -> Variant:
	return flags.get(flag_name, default)


func has_flag(flag_name: String) -> bool:
	var valore: Variant = flags.get(flag_name)
	return valore != null and not (valore is bool and not valore)


func get_save_data() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"inventario": inventory.to_save_data(),
		"tempo_di_gioco": play_time,
	}


func load_save_data(data: Dictionary) -> void:
	flags = data.get("flags", {}).duplicate(true)
	play_time = float(data.get("tempo_di_gioco", 0.0))
	inventory.load_save_data(data.get("inventario", []))

