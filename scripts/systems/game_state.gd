extends Node
## Autoload "GameState": lo stato della partita che non appartiene a una scena.
## - flags: fatti del mondo ("fabbro_conosciuto", "missione_lupi" = 2...), usati da dialoghi e missioni.
## - inventory: lo zaino del giocatore.
## - play_time: secondi di gioco, mostrati nel menu "Continua".
## Si salva da solo tramite SaveManager con la chiave "game_state".

signal flag_changed(flag_name: String, value: Variant)
## La copia in uso di un oggetto si è consumata un po' (rimasta = colpi che regge ancora).
signal durabilita_cambiata(id: StringName, rimasta: int, massima: int)
## La copia in uso si è rotta. Chi la tiene (zaino, equipaggiamento) la toglie.
signal oggetto_rotto(oggetto: ItemData)
## Emesso da new_game(): gli altri sistemi (es. Spedizione) azzerano il proprio stato.
signal new_game_started

const STARTING_SLOTS: int = 24
## Oggetti con cui inizia una nuova partita dal menu (id -> quantità).
## Pozioni, più il ferro e il legno della prima accetta e del primo piccone: gli attrezzi si
## costruiscono al banco (primo passo del tutorial), il resto si trova nel mondo.
const STARTING_ITEMS: Dictionary = {
	&"pozione_cura": 2,
}

var flags: Dictionary = {}
## Usura degli oggetti che si consumano: id -> colpi già dati con la copia in uso (le altre copie sono nuove).
var usura: Dictionary = {}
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
	usura.clear()
	play_time = 0.0
	# Lo stesso zaino viene svuotato, non sostituito: chi è collegato al segnale changed resta collegato.
	if inventory == null:
		inventory = Inventory.new()
	inventory.max_slots = STARTING_SLOTS
	inventory.clear()
	SaveManager.clear_pending()
	new_game_started.emit()


## Riempie lo zaino con STARTING_ITEMS (le pozioni: i materiali dei primi attrezzi si raccolgono a mani nude). La chiama il menu iniziale dopo "Nuova partita".
func give_starting_items() -> void:
	for id: StringName in STARTING_ITEMS:
		inventory.add_item_by_id(id, int(STARTING_ITEMS[id]))


## Colpi che la copia in uso di un oggetto regge ancora; -1 se l'oggetto non si consuma (o non esiste).
func durabilita_rimasta(id: StringName) -> int:
	var oggetto: ItemData = ItemDatabase.get_item(id)
	if oggetto == null or oggetto.durabilita <= 0:
		return -1
	return maxi(oggetto.durabilita - int(usura.get(String(id), 0)), 0)


## Consuma la copia in uso di un oggetto. Ritorna true se si è rotta: l'usura riparte da zero per la copia
## successiva, parte `oggetto_rotto` e chi la possiede (zaino, equipaggiamento) toglie la copia.
func consuma_durabilita(id: StringName, quanto: int = 1) -> bool:
	var oggetto: ItemData = ItemDatabase.get_item(id)
	if oggetto == null or oggetto.durabilita <= 0 or quanto <= 0:
		return false
	var usata: int = int(usura.get(String(id), 0)) + quanto
	if usata < oggetto.durabilita:
		usura[String(id)] = usata
		durabilita_cambiata.emit(id, oggetto.durabilita - usata, oggetto.durabilita)
		return false
	usura.erase(String(id))
	durabilita_cambiata.emit(id, 0, oggetto.durabilita)
	oggetto_rotto.emit(oggetto)
	return true


## Dimentica l'usura di un oggetto (l'ultima copia è andata persa o venduta: la prossima sarà nuova).
func azzera_usura(id: StringName) -> void:
	usura.erase(String(id))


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
		"usura": usura.duplicate(),
		"inventario": inventory.to_save_data(),
		"tempo_di_gioco": play_time,
	}


func load_save_data(data: Dictionary) -> void:
	flags = data.get("flags", {}).duplicate(true)
	usura.clear()
	var salvata: Dictionary = data.get("usura", {})
	for id: String in salvata:
		usura[id] = int(salvata[id])
	play_time = float(data.get("tempo_di_gioco", 0.0))
	inventory.load_save_data(data.get("inventario", []))

