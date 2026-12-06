@tool
class_name PulsanteIcona
extends TextureButton
## Pulsante rotondo con anello di ferro e un'icona al centro (menu, zaino, chiudi...).
## La texture si sceglie dalla cornice; l'icona va in `icona`. Si ingrandisce appena quando lo si tocca.

@export var icona: Texture2D:
	set(v):
		icona = v
		queue_redraw()
## Frazione del pulsante occupata dall'icona.
@export_range(0.2, 0.9) var scala_icona: float = 0.5:
	set(v):
		scala_icona = v
		queue_redraw()
## Numero in basso a destra (es. quante pozioni restano). -1 = nascosto.
var contatore: int = -1:
	set(v):
		contatore = v
		queue_redraw()
## Pallino rosso in alto a destra: c'è qualcosa di nuovo da vedere (es. oggetti appena presi nello zaino).
var novita: bool = false:
	set(v):
		if v != novita:
			novita = v
			queue_redraw()

const PALLINO: Texture2D = preload("res://assets/ui/cornici/mappa_punto.png")


func _ready() -> void:
	if texture_normal == null:
		texture_normal = preload("res://assets/ui/cornici/azione.png")
		texture_pressed = preload("res://assets/ui/cornici/azione_premuto.png")
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pivot_offset = size / 2.0
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	button_down.connect(func() -> void: scale = Vector2.ONE * 0.94)
	button_up.connect(func() -> void: scale = Vector2.ONE)


func _draw() -> void:
	if icona != null:
		_disegna_icona()
	if novita:
		var lato_p: float = size.x * 0.24
		draw_texture_rect(PALLINO, Rect2(Vector2(size.x * 0.74 - lato_p * 0.5, size.y * 0.1), Vector2(lato_p, lato_p)), false, Color(1.0, 0.32, 0.36))


func _disegna_icona() -> void:
	var lato: float = minf(size.x, size.y) * scala_icona
	var rettangolo: Rect2 = Rect2((size - Vector2(lato, lato)) / 2.0, Vector2(lato, lato))
	draw_texture_rect(icona, rettangolo, false, Color(1, 1, 1, 0.45) if disabled else Color.WHITE)
	if contatore >= 0:
		var font: Font = get_theme_default_font()
		var testo: String = str(contatore)
		var dimensione: int = roundi(size.y * 0.26)
		var pos: Vector2 = Vector2(size.x * 0.68, size.y * 0.92)
		draw_string_outline(font, pos, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione, 8, Color(0.02, 0.03, 0.05))
		draw_string(font, pos, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione, Color(1, 0.93, 0.78))
