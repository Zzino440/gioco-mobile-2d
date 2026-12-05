extends CanvasLayer
## Interfaccia di gioco sempre presente (autoload `Interfaccia`): HUD e menu di pausa.
## Si mostra da sola durante il gioco e si nasconde quando la scena corrente
## è un menu, cioè un nodo nel gruppo "schermata_menu".
##
## Per collegare il giocatore basta chiamare, quando la vita cambia:
##     Interfaccia.imposta_salute(vita_attuale, vita_massima)
## Il giocatore e il resto del mondo devono avere process_mode "Inherit" (predefinito),
## così si fermano quando il gioco è in pausa.

signal pausa_cambiata(in_pausa: bool)

const GRUPPO_MENU: StringName = &"schermata_menu"
const SCENA_MENU: String = "res://scenes/ui/schermata_iniziale.tscn"

var _in_gioco: bool = false

@onready var hud: Hud = $Hud
@onready var menu_pausa: MenuPausa = $MenuPausa


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud.pausa_richiesta.connect(metti_in_pausa)
	menu_pausa.riprendi_richiesto.connect(riprendi)
	menu_pausa.menu_richiesto.connect(torna_al_menu)
	menu_pausa.hide()
	visible = false


func _process(_delta: float) -> void:
	# Controllo leggero a ogni frame: così funziona anche avviando
	# una scena di gioco direttamente dall'editor (F6).
	var scena: Node = get_tree().current_scene
	var in_gioco: bool = scena != null and not scena.is_in_group(GRUPPO_MENU)
	if in_gioco != _in_gioco:
		_in_gioco = in_gioco
		visible = in_gioco
		if not in_gioco and get_tree().paused:
			riprendi()


func imposta_salute(attuale: float, massima: float) -> void:
	hud.imposta_salute(attuale, massima)


func in_pausa() -> bool:
	return get_tree().paused


func metti_in_pausa() -> void:
	if not _in_gioco or get_tree().paused:
		return
	get_tree().paused = true
	menu_pausa.apri()
	hud.hide()
	Impostazioni.vibra(20)
	pausa_cambiata.emit(true)


func riprendi() -> void:
	menu_pausa.hide()
	hud.show()
	if get_tree().paused:
		get_tree().paused = false
		pausa_cambiata.emit(false)


func torna_al_menu() -> void:
	riprendi()
	get_tree().change_scene_to_file(SCENA_MENU)


## Tasto Indietro di Android o Esc su PC: chiude le opzioni, poi la pausa, oppure mette in pausa.
func _indietro() -> void:
	if menu_pausa.opzioni_aperte():
		menu_pausa.opzioni.chiudi()
	elif get_tree().paused:
		riprendi()
	else:
		metti_in_pausa()


func _unhandled_input(event: InputEvent) -> void:
	if _in_gioco and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_indietro()


func _notification(what: int) -> void:
	if not _in_gioco:
		return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_indietro()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			# Se il giocatore esce dall'app o riceve una chiamata, il gioco si ferma.
			if _su_telefono():
				metti_in_pausa()


func _su_telefono() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
