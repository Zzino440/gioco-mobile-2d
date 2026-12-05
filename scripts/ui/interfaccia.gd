extends CanvasLayer
## Interfaccia di gioco sempre presente (autoload `Interfaccia`): barra della vita,
## pulsante e menu di pausa. I comandi touch (joystick, attacco) restano nell'Hud della scena di gioco.
## Si mostra da sola durante il gioco e si nasconde quando la scena corrente
## è un menu, cioè un nodo nel gruppo "schermata_menu".
##
## La barra della vita si collega da sola al componente Health (segnale `changed`)
## del nodo nel gruppo "player". In alternativa si può chiamare a mano:
##     Interfaccia.imposta_salute(vita_attuale, vita_massima)
## Il giocatore e il resto del mondo devono avere process_mode "Inherit" (predefinito),
## così si fermano quando il gioco è in pausa.

signal pausa_cambiata(in_pausa: bool)

const GRUPPO_MENU: StringName = &"schermata_menu"
const SCENA_MENU: String = "res://scenes/ui/schermata_iniziale.tscn"
const GRUPPO_GIOCATORE: StringName = &"player"

var _in_gioco: bool = false
var _salute_collegata: Node = null

@onready var hud: BarraStato = $BarraStato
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
	if _in_gioco and not is_instance_valid(_salute_collegata):
		_collega_salute_giocatore()


func imposta_salute(attuale: Variant, massima: Variant) -> void:
	hud.imposta_salute(float(attuale), float(massima))


## Cerca il componente Health del giocatore e ne segue il segnale `changed(attuale, massima)`.
func _collega_salute_giocatore() -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(GRUPPO_GIOCATORE)
	if giocatore == null:
		return
	for figlio: Node in giocatore.get_children():
		if figlio.has_signal(&"changed") and &"max_health" in figlio:
			_salute_collegata = figlio
			figlio.connect(&"changed", imposta_salute)
			var attuale: Variant = figlio.get(&"current")
			var massima: float = float(figlio.get(&"max_health"))
			hud.imposta_salute(float(attuale) if attuale != null else massima, massima, false)
			return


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


## Torna alla schermata iniziale, salvando prima la partita se c'è il SaveManager.
func torna_al_menu() -> void:
	var salvataggio: Node = get_node_or_null(^"/root/SaveManager")
	if salvataggio != null and salvataggio.has_method(&"save_game"):
		salvataggio.call(&"save_game", salvataggio.get(&"current_slot"))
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
