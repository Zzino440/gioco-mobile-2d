class_name BarraStato
extends Control
## Barra di stato in gioco: barra della vita in alto a sinistra e pulsante di pausa in alto a destra.
## Non va usata direttamente: la gestisce l'autoload Interfaccia.

signal pausa_richiesta

## Margine dai bordi dello schermo, in pixel del gioco.
const MARGINE: int = 24

var _tween: Tween

@onready var margini: MarginContainer = $Margini
@onready var barra_vita: ProgressBar = %BarraVita
@onready var barra_danno: ProgressBar = %BarraDanno
@onready var valore: Label = %Valore


func _ready() -> void:
	%Pausa.pressed.connect(pausa_richiesta.emit)
	get_viewport().size_changed.connect(_applica_area_sicura)
	_applica_area_sicura()


## Aggiorna la barra. Quando la vita scende, la parte persa resta chiara
## per un attimo e poi si svuota, così il colpo si nota.
func imposta_salute(attuale: float, massima: float, animata: bool = true) -> void:
	massima = maxf(massima, 1.0)
	attuale = clampf(attuale, 0.0, massima)
	barra_vita.max_value = massima
	barra_danno.max_value = massima
	valore.text = "%d / %d" % [ceili(attuale), ceili(massima)]
	if _tween:
		_tween.kill()
	if not animata:
		barra_vita.value = attuale
		barra_danno.value = attuale
		return
	_tween = create_tween()
	if attuale < barra_vita.value:
		barra_vita.value = attuale
		_tween.tween_interval(0.35)
		_tween.tween_property(barra_danno, "value", attuale, 0.45)
	else:
		barra_danno.value = attuale
		_tween.tween_property(barra_vita, "value", attuale, 0.3)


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
