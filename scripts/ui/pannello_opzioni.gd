class_name PannelloOpzioni
extends Control
## Pannello delle opzioni (volume, vibrazione, grafica, limite e contatore FPS), usato sia dalla schermata
## iniziale sia dal menu di pausa. Le modifiche si sentono subito e si salvano alla chiusura.
## Vibrazione, grafica, limite e contatore FPS sono interruttori a segmenti: tutte le scelte sono visibili
## e quella attiva è d'oro (i vecchi pulsanti della scena restano nascosti, per chi li cerca per nome).

signal chiuso

@onready var musica: HSlider = %Musica
@onready var effetti: HSlider = %Effetti
@onready var valore_musica: Label = %ValoreMusica
@onready var valore_effetti: Label = %ValoreEffetti
@onready var vibrazione: Button = %Vibrazione
@onready var grafica: Button = %Grafica
@onready var limite_fps: Button = %LimiteFps
@onready var mostra_fps: Button = %MostraFps

## nome dell'interruttore -> Array[Button] dei segmenti.
var _segmenti: Dictionary = {}


func _ready() -> void:
	musica.value_changed.connect(_on_musica_cambiata)
	effetti.value_changed.connect(_on_effetti_cambiati)
	vibrazione.toggled.connect(_on_vibrazione_cambiata)
	grafica.pressed.connect(_on_grafica_premuta)
	limite_fps.pressed.connect(_on_limite_fps_premuto)
	mostra_fps.toggled.connect(_on_mostra_fps_cambiato)
	%Indietro.pressed.connect(chiudi)
	_crea_segmenti(vibrazione, &"vibrazione", ["Sì", "No"], func(i: int) -> void: vibrazione.button_pressed = i == 0)
	_crea_segmenti(grafica, &"grafica", Array(QualitaGrafica.NOMI), func(i: int) -> void:
		Impostazioni.imposta_qualita(i)
		_aggiorna_etichette())
	_crea_segmenti(limite_fps, &"limite_fps", ["30", "60"], func(i: int) -> void:
		Impostazioni.imposta_limite_fps(30 if i == 0 else 60)
		_aggiorna_etichette())
	_crea_segmenti(mostra_fps, &"mostra_fps", ["Sì", "No"], func(i: int) -> void: mostra_fps.button_pressed = i == 0)


## Mette accanto al vecchio pulsante (che si nasconde) una fila di segmenti, uno per scelta.
func _crea_segmenti(vecchio: Button, nome: StringName, scelte: Array, scegli: Callable) -> void:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 4)
	var pulsanti: Array[Button] = []
	for i: int in scelte.size():
		var b: Button = Button.new()
		b.text = str(scelte[i])
		b.custom_minimum_size = Vector2(96 if scelte.size() > 2 else 88, 60)
		b.add_theme_font_size_override(&"font_size", 26)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			scegli.call(i)
			_aggiorna_etichette())
		fila.add_child(b)
		pulsanti.append(b)
	vecchio.get_parent().add_child(fila)
	vecchio.get_parent().move_child(fila, vecchio.get_index())
	vecchio.visible = false
	_segmenti[nome] = pulsanti


func _segna(nome: StringName, scelto: int) -> void:
	var pulsanti: Array = _segmenti.get(nome, [])
	for i: int in pulsanti.size():
		(pulsanti[i] as Button).theme_type_variation = &"PulsanteOro" if i == scelto else &""


func apri() -> void:
	# Prima si leggono i valori salvati, poi si mostra il pannello.
	musica.set_value_no_signal(Impostazioni.volume_musica * 100.0)
	effetti.set_value_no_signal(Impostazioni.volume_effetti * 100.0)
	vibrazione.set_pressed_no_signal(Impostazioni.vibrazione)
	mostra_fps.set_pressed_no_signal(Impostazioni.mostra_fps)
	_aggiorna_etichette()
	show()
	PuntiProva.segnala_dopo("opzioni_indietro", %Indietro)
	# Per le prove: "grafica" è il preset successivo, "mostra_fps" la scelta opposta a quella attuale.
	var grafica_dopo: int = (Impostazioni.qualita + 1) % QualitaGrafica.NOMI.size()
	PuntiProva.segnala_dopo("opzioni_grafica", _segmenti[&"grafica"][grafica_dopo])
	PuntiProva.segnala_dopo("opzioni_mostra_fps", _segmenti[&"mostra_fps"][1 if Impostazioni.mostra_fps else 0])


func chiudi() -> void:
	if not visible:
		return
	Impostazioni.salva()
	hide()
	chiuso.emit()


func _on_musica_cambiata(valore: float) -> void:
	Impostazioni.imposta_volume_musica(valore / 100.0)
	_aggiorna_etichette()


func _on_effetti_cambiati(valore: float) -> void:
	Impostazioni.imposta_volume_effetti(valore / 100.0)
	_aggiorna_etichette()


func _on_vibrazione_cambiata(attiva: bool) -> void:
	Impostazioni.imposta_vibrazione(attiva)
	_aggiorna_etichette()
	Impostazioni.vibra(60) # Così il giocatore sente subito com'è.


## Bassa → Media → Alta → Bassa: si vede subito l'effetto sulla scena dietro al pannello.
func _on_grafica_premuta() -> void:
	Impostazioni.imposta_qualita((Impostazioni.qualita + 1) % QualitaGrafica.NOMI.size())
	_aggiorna_etichette()


func _on_limite_fps_premuto() -> void:
	Impostazioni.imposta_limite_fps(30 if Impostazioni.limite_fps == 60 else 60)
	_aggiorna_etichette()


func _on_mostra_fps_cambiato(attivo: bool) -> void:
	Impostazioni.imposta_mostra_fps(attivo)
	_aggiorna_etichette()


func _aggiorna_etichette() -> void:
	valore_musica.text = "%d%%" % roundi(musica.value)
	valore_effetti.text = "%d%%" % roundi(effetti.value)
	vibrazione.text = "Sì" if vibrazione.button_pressed else "No"
	grafica.text = Impostazioni.nome_qualita()
	limite_fps.text = str(Impostazioni.limite_fps)
	mostra_fps.text = "Sì" if mostra_fps.button_pressed else "No"
	_segna(&"vibrazione", 0 if vibrazione.button_pressed else 1)
	_segna(&"grafica", Impostazioni.qualita)
	_segna(&"limite_fps", 0 if Impostazioni.limite_fps == 30 else 1)
	_segna(&"mostra_fps", 0 if mostra_fps.button_pressed else 1)
