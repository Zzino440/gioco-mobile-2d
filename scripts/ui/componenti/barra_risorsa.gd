@tool
class_name BarraRisorsa
extends Control
## Barra di vita o vigore, sottile e arrotondata, disegnata con uno StyleBoxFlat (nessuna texture).
## Quando il valore scende, la parte persa resta chiara per un attimo e poi si svuota,
## così il colpo si nota anche con la coda dell'occhio.

@export var colore_alto: Color = Color("e0534a"):
	set(v):
		colore_alto = v
		queue_redraw()
@export var colore_basso: Color = Color("8e1f1c"):
	set(v):
		colore_basso = v
		queue_redraw()
@export var colore_perdita: Color = Color(1.0, 0.9, 0.75, 0.9)
## Mostra "attuale / massimo" al centro della barra.
@export var mostra_numeri: bool = true:
	set(v):
		mostra_numeri = v
		if _numeri:
			_numeri.visible = v

var massimo: float = 100.0
var valore: float = 100.0
var _valore_ritardato: float = 100.0
var _tween: Tween
var _numeri: Label
var _stile: StyleBoxFlat = StyleBoxFlat.new()

const BORDO: float = 3.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_numeri = Label.new()
	_numeri.set_anchors_preset(Control.PRESET_FULL_RECT)
	_numeri.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_numeri.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_numeri.add_theme_font_size_override(&"font_size", clampi(roundi(size.y * 0.62), 14, 26))
	_numeri.add_theme_constant_override(&"outline_size", 6)
	_numeri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_numeri.visible = mostra_numeri
	add_child(_numeri, false, Node.INTERNAL_MODE_FRONT)
	_aggiorna_numeri()


func imposta(attuale: float, massimo_nuovo: float, animata: bool = true) -> void:
	massimo = maxf(massimo_nuovo, 1.0)
	attuale = clampf(attuale, 0.0, massimo)
	var scende: bool = attuale < valore
	valore = attuale
	_aggiorna_numeri()
	if _tween:
		_tween.kill()
	if not animata or not is_inside_tree():
		_valore_ritardato = attuale
	elif scende:
		_tween = create_tween()
		_tween.tween_interval(0.35)
		_tween.tween_method(_imposta_ritardato, _valore_ritardato, attuale, 0.45)
	else:
		_valore_ritardato = attuale
	queue_redraw()


func _imposta_ritardato(v: float) -> void:
	_valore_ritardato = v
	queue_redraw()


func _aggiorna_numeri() -> void:
	if _numeri:
		_numeri.text = "%d / %d" % [ceili(valore), ceili(massimo)]


func _draw() -> void:
	var interno: Rect2 = Rect2(Vector2(BORDO, BORDO), size - Vector2(BORDO, BORDO) * 2.0)
	if interno.size.x <= 0.0 or interno.size.y <= 0.0:
		return
	# Bordo: pillola scura con un filo chiaro appena visibile.
	_stile.set_corner_radius_all(floori(size.y * 0.5))
	_stile.bg_color = Color(0.03, 0.04, 0.06, 0.85)
	_stile.border_color = Color(1, 1, 1, 0.16)
	_stile.set_border_width_all(1)
	draw_style_box(_stile, Rect2(Vector2.ZERO, size))
	_stile.set_border_width_all(0)
	_stile.set_corner_radius_all(floori(interno.size.y * 0.5))
	var parte_ritardata: float = clampf(_valore_ritardato / massimo, 0.0, 1.0)
	var parte: float = clampf(valore / massimo, 0.0, 1.0)
	# Sotto una certa larghezza l'arrotondamento non ci sta: si allarga fino al diametro.
	var minimo: float = interno.size.y
	if parte_ritardata > parte:
		_stile.bg_color = colore_perdita
		draw_style_box(_stile, Rect2(interno.position, Vector2(maxf(minimo, interno.size.x * parte_ritardata), interno.size.y)))
	if parte <= 0.0:
		return
	var pieno: Rect2 = Rect2(interno.position, Vector2(maxf(minimo, interno.size.x * parte), interno.size.y))
	_stile.bg_color = colore_alto
	_stile.border_color = colore_basso
	_stile.border_width_bottom = maxi(2, roundi(interno.size.y * 0.22))
	draw_style_box(_stile, pieno)
	_stile.border_width_bottom = 0
