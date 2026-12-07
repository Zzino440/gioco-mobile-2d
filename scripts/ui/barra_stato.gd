class_name BarraStato
extends Control
## HUD in alto: nome con vita e vigore a sinistra; zaino, menu e minimappa a destra (stile Frostborn, senza riquadri).
## Non va usata direttamente: la gestisce l'autoload Interfaccia.

signal pausa_richiesta
signal zaino_richiesto
## Toccata la minimappa: si apre la mappa del mondo.
signal mappa_richiesta

## Margine dai bordi dello schermo, in pixel del gioco.
const MARGINE: int = 20
## Sotto questa frazione di vita i bordi dello schermo pulsano di rosso.
const VITA_BASSA: float = 0.3
const LARGHEZZA_OBIETTIVO: float = 480.0

var _vignetta: TextureRect
var _zona: Label

@onready var margini: MarginContainer = $Margini
@onready var barra_vita: BarraRisorsa = %BarraVita
@onready var barra_vigore: BarraRisorsa = %BarraVigore


func _ready() -> void:
	%Pausa.pressed.connect(pausa_richiesta.emit)
	%Zaino.pressed.connect(zaino_richiesto.emit)
	var minimappa: Control = $Margini/BarraSuperiore/Minimappa
	minimappa.mouse_filter = Control.MOUSE_FILTER_STOP
	minimappa.gui_input.connect(func(evento: InputEvent) -> void:
		if (evento is InputEventScreenTouch and not (evento as InputEventScreenTouch).pressed) \
				or (evento is InputEventMouseButton and not (evento as InputEventMouseButton).pressed and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
			Impostazioni.vibra(10)
			mappa_richiesta.emit())
	barra_vigore.visible = false
	get_viewport().size_changed.connect(_applica_area_sicura)
	_applica_area_sicura()
	visibility_changed.connect(segnala_pulsanti)
	_crea_vignetta()
	_crea_zona()
	GameState.inventory.item_added.connect(func(_o: ItemData, _q: int) -> void:
		# Solo quello che arriva giocando (non gli oggetti iniziali né quello creato con lo zaino aperto).
		if is_visible_in_tree():
			%Zaino.novita = true)
	%Zaino.pressed.connect(zaino_visto)


## Toglie il pallino "novità" dallo zaino (lo chiama anche l'Interfaccia quando apre zaino o banco).
func zaino_visto() -> void:
	%Zaino.novita = false


func _crea_vignetta() -> void:
	var sfumatura: Gradient = Gradient.new()
	sfumatura.set_color(0, Color(0.6, 0.02, 0.04, 0.0))
	sfumatura.set_color(1, Color(0.62, 0.02, 0.04, 0.75))
	sfumatura.set_offset(0, 0.45)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = sfumatura
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	texture.width = 128
	texture.height = 72
	_vignetta = TextureRect.new()
	_vignetta.texture = texture
	_vignetta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignetta.stretch_mode = TextureRect.STRETCH_SCALE
	_vignetta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignetta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignetta.visible = false
	add_child(_vignetta)
	move_child(_vignetta, 0)


## Nome della zona sotto la minimappa ("Accampamento" o la zona della spedizione).
func _crea_zona() -> void:
	var mappa: Control = $Margini/BarraSuperiore/Minimappa
	# Solo testo con il contorno, senza fondo (stile Frostborn: niente riquadri sopra il gioco).
	var stile: StyleBoxEmpty = StyleBoxEmpty.new()
	stile.content_margin_left = 12
	stile.content_margin_right = 12
	stile.content_margin_top = 2
	stile.content_margin_bottom = 4
	_zona = Label.new()
	_zona.theme_type_variation = &"Titolo"
	_zona.add_theme_font_size_override(&"font_size", 17)
	_zona.add_theme_constant_override(&"outline_size", 5)
	_zona.add_theme_color_override(&"font_outline_color", Color(0.02, 0.04, 0.06, 0.85))
	_zona.add_theme_stylebox_override(&"normal", stile)
	_zona.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mappa.add_child(_zona)
	_zona.resized.connect(func() -> void: _zona.position = Vector2((mappa.size.x - _zona.size.x) * 0.5, mappa.size.y + 2.0))
	Spedizione.fase_cambiata.connect(func(_f: int) -> void: _aggiorna_zona())
	Spedizione.partita.connect(func(_z: StringName) -> void: _aggiorna_zona())
	_aggiorna_zona()


func _aggiorna_zona() -> void:
	var testo: String = "Accampamento"
	if Spedizione.fase != Spedizione.Fase.ACCAMPAMENTO and Spedizione.zona != &"":
		testo = str(Spedizione.dati_zona(Spedizione.zona).get("nome", String(Spedizione.zona)))
	_zona.text = testo
	_zona.reset_size()


func _process(_delta: float) -> void:
	if _vignetta.visible:
		_vignetta.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.006)


## Per le prove automatiche: comunica dove sono i pulsanti (vedi PuntiProva).
func segnala_pulsanti() -> void:
	if is_visible_in_tree():
		PuntiProva.segnala_dopo("zaino", %Zaino)
		PuntiProva.segnala_dopo("pausa", %Pausa)


func imposta_salute(attuale: float, massima: float, animata: bool = true) -> void:
	barra_vita.imposta(attuale, massima, animata)
	_vignetta.visible = attuale > 0.0 and attuale < massima * VITA_BASSA


## Il vigore (stamina) compare solo se il giocatore ce l'ha.
func imposta_vigore(attuale: float, massimo: float, animata: bool = true) -> void:
	barra_vigore.visible = true
	barra_vigore.imposta(attuale, massimo, animata)


## Obiettivo corrente sotto le barre (tutorial, incarichi): una riga o due, vuoto per nasconderlo.
func imposta_obiettivo(testo: String) -> void:
	var etichetta: Label = %Obiettivo
	etichetta.text = testo
	etichetta.visible = not testo.is_empty()
	# Il riquadro si adatta al testo: largo quanto serve (al massimo LARGHEZZA_OBIETTIVO), alto quanto le righe.
	var stile: StyleBox = etichetta.get_theme_stylebox(&"normal")
	var font: Font = etichetta.get_theme_font(&"font")
	var larghezza: float = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, etichetta.get_theme_font_size(&"font_size")).x
	etichetta.custom_minimum_size.x = minf(larghezza + stile.get_minimum_size().x + 4.0, LARGHEZZA_OBIETTIVO)
	etichetta.reset_size()


func nascondi_vigore() -> void:
	barra_vigore.visible = false


## Sui telefoni con notch o fori nello schermo sposta l'HUD dentro l'area sicura.
func _applica_area_sicura() -> void:
	var sopra: float = 0.0
	var sinistra: float = 0.0
	var destra: float = 0.0
	if OS.has_feature("mobile"):
		var finestra: Vector2i = DisplayServer.window_get_size()
		if finestra.x > 0:
			var area: Rect2i = DisplayServer.get_display_safe_area()
			var scala: float = get_viewport_rect().size.x / float(finestra.x)
			sopra = area.position.y * scala
			sinistra = area.position.x * scala
			destra = (finestra.x - area.end.x) * scala
	margini.add_theme_constant_override("margin_top", MARGINE + roundi(sopra))
	margini.add_theme_constant_override("margin_left", MARGINE + roundi(sinistra))
	margini.add_theme_constant_override("margin_right", MARGINE + roundi(destra))
	%Obiettivo.position = Vector2(MARGINE + 4 + roundi(sinistra), 146 + roundi(sopra))
