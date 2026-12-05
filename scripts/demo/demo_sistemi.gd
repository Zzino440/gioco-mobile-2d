extends Node2D
## Scena demo per provare dialoghi, zaino e salvataggio senza il prototipo.
## Si apre dalla build web con ?scena=demo_sistemi, oppure in Godot con F6 su questa scena.
## Scrive in console righe "[demo] ..." che il test automatico (tools/smoke_test.mjs) legge.

const SAVE_SLOT: int = 0
## Posizione dei pulsanti: [colonna, riga].
const BUTTON_GRID: Dictionary = {
	"parla": [0, 0], "usa": [1, 0], "salva": [0, 1], "carica": [1, 1], "nuova": [0, 2], "cancella": [1, 2],
}

var _buttons: Dictionary = {}
var _status: Label
var _inventory_label: RichTextLabel
var _log: Label

@onready var player: Node = $DemoPlayer
@onready var pickups: Node2D = $Pickups


func _ready() -> void:
	_build_ui()
	get_viewport().size_changed.connect(_layout)
	_layout()
	player.health_changed.connect(func(_v: int) -> void: _refresh())
	GameState.inventory.changed.connect(_refresh)
	DialogueManager.line_shown.connect(_on_line_shown)
	DialogueManager.dialogue_ended.connect(func(_id: String) -> void: _refresh())
	DialogueManager.dialogue_event.connect(_on_dialogue_event)
	for pickup: Pickup in pickups.get_children():
		pickup.picked.connect(_on_picked)
	_refresh()


func _exit_tree() -> void:
	# GameState vive più a lungo della scena: scolleghiamo ciò che abbiamo collegato.
	if GameState.inventory.changed.is_connected(_refresh):
		GameState.inventory.changed.disconnect(_refresh)


func _build_ui() -> void:
	var ui: CanvasLayer = $Ui
	var title: Label = _label("Demo sistemi del mondo", 40, 40)
	title.add_theme_color_override(&"font_color", Color(0.95, 0.78, 0.42))
	ui.add_child(title)
	_status = _label("", 26, 100)
	ui.add_child(_status)
	var hint: Label = _label("Tocca gli oggetti a terra per raccoglierli", 22, 340)
	hint.modulate = Color(1, 1, 1, 0.6)
	ui.add_child(hint)

	var labels: Dictionary = {
		"parla": "Parla con Hjalda", "usa": "Usa una cura", "salva": "Salva",
		"carica": "Carica", "nuova": "Nuova partita", "cancella": "Cancella salvataggio",
	}
	for key: String in BUTTON_GRID:
		var button: Button = Button.new()
		button.text = labels[key]
		button.add_theme_font_size_override(&"font_size", 26)
		button.pressed.connect(_on_button.bind(key))
		ui.add_child(button)
		_buttons[key] = button

	_log = _label("", 24, 0)
	_log.add_theme_color_override(&"font_color", Color(0.62, 0.85, 0.7))
	ui.add_child(_log)
	_inventory_label = RichTextLabel.new()
	_inventory_label.bbcode_enabled = true
	_inventory_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inventory_label.add_theme_font_size_override(&"normal_font_size", 26)
	_inventory_label.add_theme_font_size_override(&"bold_font_size", 28)
	ui.add_child(_inventory_label)


## Verticale: tutto in colonna. Orizzontale: oggetti e zaino a sinistra, pulsanti a destra.
func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size
	var landscape: bool = view.x > view.y
	var button_size: Vector2 = Vector2(270, 80) if landscape else Vector2(310, 90)
	var origin: Vector2 = Vector2(680, 140) if landscape else Vector2(40, 400)
	for key: String in _buttons:
		var cell: Array = BUTTON_GRID[key]
		_buttons[key].size = button_size
		_buttons[key].position = origin + Vector2(cell[0] * (button_size.x + 20), cell[1] * (button_size.y + 15))
	_log.position = Vector2(680, 450) if landscape else Vector2(40, 715)
	_log.size.x = 560 if landscape else 640
	_inventory_label.position = Vector2(40, 390) if landscape else Vector2(40, 770)
	_inventory_label.size = Vector2(600, maxf(view.y - 410, 200)) if landscape else Vector2(640, maxf(view.y - 790, 200))
	_report_positions.call_deferred()


func _label(text: String, font_size: int, y: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = Vector2(40, y)
	label.size = Vector2(640, font_size + 16)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


func _on_button(action: String) -> void:
	match action:
		"parla":
			DialogueManager.start("hjalda_fabbra")
		"usa":
			_use_first_cure()
		"salva":
			_say("Partita salvata." if SaveManager.save_game(SAVE_SLOT) else "Salvataggio non riuscito!")
		"carica":
			_continue_game()
		"nuova":
			GameState.new_game()
			get_tree().reload_current_scene()
		"cancella":
			SaveManager.delete_save(SAVE_SLOT)
			_say("Salvataggio cancellato.")
	_refresh()


func _use_first_cure() -> void:
	for slot: Dictionary in GameState.inventory.slots:
		var item: ItemData = slot["item"]
		if item.usable and item.effect == &"cura":
			if GameState.inventory.use_item(item.id, player):
				_say("Hai usato: %s" % item.display_name)
			else:
				_say("Sei già in piena salute.")
			return
	_say("Nessuna cura nello zaino.")


## Stesso schema del futuro pulsante "Continua" del menu:
## carica i dati e poi apre la scena in cui si era salvato.
func _continue_game() -> void:
	if not SaveManager.has_save(SAVE_SLOT):
		_say("Nessun salvataggio.")
		return
	var scene_path: String = SaveManager.get_save_info(SAVE_SLOT).get("scena", "")
	SaveManager.load_game(SAVE_SLOT)
	if scene_path.is_empty():
		scene_path = scene_file_path
	print("[demo] caricato")
	get_tree().change_scene_to_file(scene_path)


func _on_picked(item: ItemData, amount: int) -> void:
	_say("Raccolto: %s x%d" % [item.display_name, amount])
	_refresh()


func _on_dialogue_event(event_name: String, data: Variant) -> void:
	_say("Evento dal dialogo: %s (%s)" % [event_name, data])


func _say(text: String) -> void:
	_log.text = text
	print("[demo] ", text)


func _refresh() -> void:
	if _status == null:
		return
	var info: Dictionary = SaveManager.get_save_info(SAVE_SLOT)
	var saved: String = "nessuno"
	if not info.is_empty():
		saved = Time.get_datetime_string_from_unix_time(int(info["salvato_il"]), true)
	_status.text = "Salute: %d/%d    Salvataggio: %s" % [player.health, player.max_health, saved]
	var lines: PackedStringArray = ["[b]Zaino[/b] (%d/%d slot)" % [GameState.inventory.slots.size(), GameState.inventory.max_slots]]
	for slot: Dictionary in GameState.inventory.slots:
		var item: ItemData = slot["item"]
		lines.append("• %s  x%d" % [item.display_name, slot["quantity"]])
	if GameState.inventory.slots.is_empty():
		lines.append("[i]vuoto[/i]")
	_inventory_label.text = "\n".join(lines)
	print("[demo] stato: ", _state_string())


## Riassunto dello stato in una riga, confrontato dal test prima e dopo il caricamento.
func _state_string() -> String:
	var items: PackedStringArray = []
	for slot: Dictionary in GameState.inventory.slots:
		items.append("%s:%d" % [slot["item"].id, slot["quantity"]])
	var flag_names: Array = GameState.flags.keys()
	flag_names.sort()
	return "salute=%d zaino=%s flags=%s a_terra=%d" % [player.health, ",".join(items), ",".join(flag_names), _pickups_left()]


func _pickups_left() -> int:
	var n: int = 0
	for pickup: Node in pickups.get_children():
		if not pickup.is_queued_for_deletion():
			n += 1
	return n


func _on_line_shown(line: Dictionary) -> void:
	print("[demo] battuta: %s: %s %s" % [line["speaker"], line["text"], line["choices"]])
	if not line["choices"].is_empty():
		_report_choices.call_deferred()


## Coordinate dei pulsanti per il test automatico: "[demo] pos <nome> <x> <y> <larghezza_vista>".
func _report_positions() -> void:
	var view_width: float = get_viewport_rect().size.x
	for key: String in _buttons:
		var center: Vector2 = _buttons[key].get_global_rect().get_center()
		print("[demo] pos %s %d %d %d" % [key, center.x, center.y, view_width])
	for pickup: Node2D in pickups.get_children():
		print("[demo] pos %s %d %d %d" % [pickup.name, pickup.global_position.x, pickup.global_position.y, view_width])


func _report_choices() -> void:
	var box: Control = get_tree().root.find_child("Choices", true, false) as Control
	if box == null:
		return
	# Le scelte compaiono quando il testo ha finito di scorrere.
	while is_inside_tree() and DialogueManager.is_active() and not box.is_visible_in_tree():
		await get_tree().process_frame
	# Due frame di attesa perché i contenitori calcolino le dimensioni dei pulsanti.
	await get_tree().process_frame
	await get_tree().process_frame
	var view_width: float = get_viewport_rect().size.x
	var i: int = 0
	for button: Node in box.get_children():
		if button is Button and not button.is_queued_for_deletion():
			var center: Vector2 = button.get_global_rect().get_center()
			print("[demo] pos scelta_%d %d %d %d" % [i, center.x, center.y, view_width])
			i += 1
