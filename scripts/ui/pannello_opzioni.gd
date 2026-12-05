class_name PannelloOpzioni
extends Control
## Pannello delle opzioni (volume, vibrazione, grafica, limite e contatore FPS), usato sia dalla schermata
## iniziale sia dal menu di pausa. Le modifiche si sentono subito e si salvano alla chiusura.

signal chiuso

@onready var musica: HSlider = %Musica
@onready var effetti: HSlider = %Effetti
@onready var valore_musica: Label = %ValoreMusica
@onready var valore_effetti: Label = %ValoreEffetti
@onready var vibrazione: Button = %Vibrazione
@onready var grafica: Button = %Grafica
@onready var limite_fps: Button = %LimiteFps
@onready var mostra_fps: Button = %MostraFps


func _ready() -> void:
	musica.value_changed.connect(_on_musica_cambiata)
	effetti.value_changed.connect(_on_effetti_cambiati)
	vibrazione.toggled.connect(_on_vibrazione_cambiata)
	grafica.pressed.connect(_on_grafica_premuta)
	limite_fps.pressed.connect(_on_limite_fps_premuto)
	mostra_fps.toggled.connect(_on_mostra_fps_cambiato)
	%Indietro.pressed.connect(chiudi)


func apri() -> void:
	# Prima si leggono i valori salvati, poi si mostra il pannello.
	musica.set_value_no_signal(Impostazioni.volume_musica * 100.0)
	effetti.set_value_no_signal(Impostazioni.volume_effetti * 100.0)
	vibrazione.set_pressed_no_signal(Impostazioni.vibrazione)
	mostra_fps.set_pressed_no_signal(Impostazioni.mostra_fps)
	_aggiorna_etichette()
	show()
	PuntiProva.segnala_dopo("opzioni_indietro", %Indietro)
	PuntiProva.segnala_dopo("opzioni_grafica", grafica)
	PuntiProva.segnala_dopo("opzioni_mostra_fps", mostra_fps)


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
