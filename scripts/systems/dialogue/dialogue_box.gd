extends CanvasLayer
## Riquadro dei dialoghi in basso sullo schermo. Basta metterne uno nella scena
## (o istanziare scenes/systems/dialogue_box.tscn): si mostra da solo quando
## DialogueManager avvia un dialogo.
## Tocco ovunque: se il testo sta ancora scorrendo lo completa, altrimenti passa avanti.
## Durante il dialogo i tocchi non arrivano al gioco (il personaggio non si muove).

## Caratteri al secondo dell'effetto macchina da scrivere. 0 = testo subito intero.
@export var chars_per_second: float = 45.0
## Larghezza massima del riquadro: sugli schermi orizzontali resta centrato e non va da bordo a bordo.
@export var max_width: float = 1000.0

var _typing: bool = false
var _visible_chars: float = 0.0

@onready var blocker: Control = $Blocker
@onready var panel: PanelContainer = $Blocker/Panel
@onready var speaker_label: Label = $Blocker/Panel/Margin/VBox/Speaker
@onready var text_label: RichTextLabel = $Blocker/Panel/Margin/VBox/Text
@onready var choices_box: GridContainer = $Blocker/Panel/Margin/VBox/Choices
@onready var continue_hint: Label = $Blocker/Panel/Margin/VBox/ContinueHint


func _ready() -> void:
	blocker.visible = false
	blocker.gui_input.connect(_on_blocker_input)
	get_viewport().size_changed.connect(_layout)
	_layout()
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.line_shown.connect(_on_line_shown)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)


## Verticale: riquadro largo quanto lo schermo, scelte una sotto l'altra.
## Orizzontale (schermo basso): riquadro centrato, testo più compatto, scelte su due colonne.
func _layout() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var landscape: bool = view.x > view.y
	var width: float = minf(view.x - 48.0, max_width)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -width / 2.0
	panel.offset_right = width / 2.0
	panel.offset_bottom = -24.0 if landscape else -40.0
	panel.offset_top = panel.offset_bottom - (200.0 if landscape else 280.0)
	text_label.custom_minimum_size.y = 70.0 if landscape else 150.0
	choices_box.columns = 2 if landscape else 1
	for button: Node in choices_box.get_children():
		if button is Button:
			button.custom_minimum_size.y = _choice_height()


func _choice_height() -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	return 68.0 if view.x > view.y else 84.0


func _process(delta: float) -> void:
	if not _typing:
		return
	_visible_chars += chars_per_second * delta
	text_label.visible_characters = int(_visible_chars)
	if text_label.visible_characters >= text_label.get_total_character_count():
		_finish_typing()


func _on_dialogue_started(_dialogue_id: String) -> void:
	blocker.visible = true


func _on_dialogue_ended(_dialogue_id: String) -> void:
	blocker.visible = false
	_typing = false


func _on_line_shown(line: Dictionary) -> void:
	speaker_label.text = line["speaker"]
	speaker_label.visible = not str(line["speaker"]).is_empty()
	text_label.text = line["text"]
	for child in choices_box.get_children():
		child.queue_free()
	choices_box.visible = false
	continue_hint.visible = false
	var choices: Array = line["choices"]
	for i in choices.size():
		var button: Button = Button.new()
		button.text = choices[i]
		button.custom_minimum_size = Vector2(0, _choice_height())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override(&"font_size", 28)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(DialogueManager.choose.bind(i))
		choices_box.add_child(button)
	if chars_per_second <= 0.0:
		_finish_typing()
	else:
		_visible_chars = 0.0
		text_label.visible_characters = 0
		_typing = true


func _finish_typing() -> void:
	_typing = false
	text_label.visible_characters = -1
	var has_choices: bool = choices_box.get_child_count() > 0
	choices_box.visible = has_choices
	continue_hint.visible = not has_choices


func _on_blocker_input(event: InputEvent) -> void:
	# Solo il mouse: sul telefono il tocco genera anche un clic emulato (emulate_mouse_from_touch),
	# così un tocco non conta due volte.
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	blocker.accept_event()
	if _typing:
		_finish_typing()
	elif not choices_box.visible:
		DialogueManager.advance()
