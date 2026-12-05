class_name BarraStato
extends Control
## HUD in alto: medaglione con vita e vigore a sinistra; minimappa, zaino e menu a destra.
## Non va usata direttamente: la gestisce l'autoload Interfaccia.

signal pausa_richiesta
signal zaino_richiesto

## Margine dai bordi dello schermo, in pixel del gioco.
const MARGINE: int = 20

@onready var margini: MarginContainer = $Margini
@onready var barra_vita: BarraRisorsa = %BarraVita
@onready var barra_vigore: BarraRisorsa = %BarraVigore


func _ready() -> void:
	%Pausa.pressed.connect(pausa_richiesta.emit)
	%Zaino.pressed.connect(zaino_richiesto.emit)
	barra_vigore.visible = false
	get_viewport().size_changed.connect(_applica_area_sicura)
	_applica_area_sicura()
	visibility_changed.connect(segnala_pulsanti)


## Per le prove automatiche: comunica dove sono i pulsanti (vedi PuntiProva).
func segnala_pulsanti() -> void:
	if is_visible_in_tree():
		PuntiProva.segnala_dopo("zaino", %Zaino)
		PuntiProva.segnala_dopo("pausa", %Pausa)


func imposta_salute(attuale: float, massima: float, animata: bool = true) -> void:
	barra_vita.imposta(attuale, massima, animata)


## Il vigore (stamina) compare solo se il giocatore ce l'ha.
func imposta_vigore(attuale: float, massimo: float, animata: bool = true) -> void:
	barra_vigore.visible = true
	barra_vigore.imposta(attuale, massimo, animata)


## Obiettivo corrente sotto le barre (tutorial, incarichi): una riga o due, vuoto per nasconderlo.
func imposta_obiettivo(testo: String) -> void:
	%Obiettivo.text = testo
	%Obiettivo.visible = not testo.is_empty()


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
