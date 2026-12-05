extends CanvasLayer
## Riquadro dei dialoghi in basso sullo schermo. Basta metterne uno nella scena
## (o istanziare scenes/systems/dialogue_box.tscn): si mostra da solo quando
## DialogueManager avvia un dialogo.
## Tocco ovunque: se il testo sta ancora scorrendo lo completa, altrimenti passa avanti.
## Durante il dialogo i tocchi non arrivano al gioco (il personaggio non si muove).

## Caratteri al secondo dell'effetto macchina da scrivere. 0 = testo subito intero.
@export var chars_per_second: float = 45.0

var _typing: bool = false
var _visible_chars: float = 0.0

@onready var blocker: Control = $Blocker
@onready var panel: PanelContainer = $Blocker/Panel
@onready var speaker_label: Label = $Blocker/Panel/Margin/VBox/Speaker
@onready var text_label: RichTextLabel = $Blocker/Panel/Margin/VBox/Text
@onready var choices_box: VBoxContainer = $Blocker/Panel/Margin/VBox/Choices
@onready var continue_hint: Label = $Blocker/Panel/Margin/VBox/ContinueHint


func _ready() -> void:
	blocker.visible = false
	blocker.gui_input.connect(_on_blocker_input)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.line_shown.connect(_on_line_shown)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)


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
		button.custom_minimum_size = Vector2(0, 84)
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
