extends CanvasLayer
## Interfaccia di gioco sempre presente (autoload `Interfaccia`): vita, vigore e minimappa in alto,
## pulsanti e menu di pausa, schermata dello zaino con il banco da lavoro. I comandi touch (joystick, attacco) restano nell'Hud della scena di gioco.
## Si mostra da sola durante il gioco e si nasconde quando la scena corrente
## è un menu, cioè un nodo nel gruppo "schermata_menu".
##
## La barra della vita si collega da sola al componente Health (segnale `changed`)
## del nodo nel gruppo "player". In alternativa si può chiamare a mano:
##     Interfaccia.imposta_salute(vita_attuale, vita_massima)
## La barra del vigore compare se il giocatore ha un figlio con `max_stamina` e segnale
## `changed(attuale, massimo)`, oppure chiamando Interfaccia.imposta_vigore(attuale, massimo).
## Lo zaino si apre dal pulsante in alto o con Interfaccia.apri_zaino() / apri_banco().
## Il giocatore e il resto del mondo devono avere process_mode "Inherit" (predefinito),
## così si fermano quando il gioco è in pausa.

signal pausa_cambiata(in_pausa: bool)
## Il giocatore ha scelto "Salta il tutorial" dal menu di pausa.
signal obiettivo_saltato

## Testo dell'obiettivo a schermo, vuoto se non c'è.
var obiettivo: String = ""

const GRUPPO_MENU: StringName = &"schermata_menu"
const SCENA_MENU: String = "res://scenes/ui/schermata_iniziale.tscn"
const GRUPPO_GIOCATORE: StringName = &"player"

var _in_gioco: bool = false
var _salute_collegata: Node = null
var _vigore_collegato: Node = null

@onready var hud: BarraStato = $BarraStato
@onready var menu_pausa: MenuPausa = $MenuPausa
@onready var zaino: SchermataZaino = $SchermataZaino
@onready var avvisi: Avvisi = $Avvisi
@onready var mappa: SchermataMappa = $SchermataMappa


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud.pausa_richiesta.connect(metti_in_pausa)
	hud.zaino_richiesto.connect(apri_zaino)
	zaino.chiusa.connect(riprendi)
	mappa.chiusa.connect(riprendi)
	hud.mappa_richiesta.connect(apri_mappa)
	menu_pausa.mappa_richiesta.connect(func() -> void:
		menu_pausa.hide()
		mappa.apri())
	menu_pausa.riprendi_richiesto.connect(riprendi)
	menu_pausa.menu_richiesto.connect(torna_al_menu)
	menu_pausa.salta_richiesto.connect(_salta_obiettivo)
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
		if in_gioco:
			hud.segnala_pulsanti()
			avvisi.entra_in_gioco()
		else:
			avvisi.esci_dal_gioco()
		if not in_gioco and get_tree().paused:
			riprendi()
	if _in_gioco and not is_instance_valid(_salute_collegata):
		_collega_salute_giocatore()
	if _in_gioco and not is_instance_valid(_vigore_collegato):
		_collega_vigore_giocatore()


func imposta_salute(attuale: Variant, massima: Variant) -> void:
	hud.imposta_salute(float(attuale), float(massima))


## Banner in alto al centro, leggibile anche sulla neve (vedi Avvisi). `sotto` è una seconda riga più piccola.
func avviso(testo: String, secondi: float = 3.0, sotto: String = "") -> void:
	avvisi.avviso(testo, secondi, sotto)


func imposta_vigore(attuale: Variant, massimo: Variant) -> void:
	hud.imposta_vigore(float(attuale), float(massimo))


## Cerca un figlio del giocatore con `max_stamina` e segnale `changed`. Se non c'è, la barra resta nascosta.
func _collega_vigore_giocatore() -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(GRUPPO_GIOCATORE)
	if giocatore == null:
		return
	for figlio: Node in giocatore.get_children():
		if figlio.has_signal(&"changed") and &"max_stamina" in figlio:
			_vigore_collegato = figlio
			figlio.connect(&"changed", imposta_vigore)
			var attuale: Variant = figlio.get(&"current")
			var massimo: float = float(figlio.get(&"max_stamina"))
			hud.imposta_vigore(float(attuale) if attuale != null else massimo, massimo, false)
			return
	_vigore_collegato = giocatore # nessun vigore: non si ricontrolla a ogni frame
	hud.nascondi_vigore()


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


## Mostra un obiettivo sotto le barre in alto a sinistra (tutorial, incarico seguito).
## Con `saltabile` il menu di pausa offre "Salta il tutorial", che emette `obiettivo_saltato`.
func mostra_obiettivo(testo: String, saltabile: bool = false) -> void:
	obiettivo = testo
	hud.imposta_obiettivo(testo)
	menu_pausa.imposta_salta(saltabile and not testo.is_empty())
	avvisi.ridisponi.call_deferred() # il banner si sposta per non coprire l'obiettivo


func nascondi_obiettivo() -> void:
	mostra_obiettivo("")


func _salta_obiettivo() -> void:
	nascondi_obiettivo()
	riprendi()
	obiettivo_saltato.emit()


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


## Apre lo zaino (equipaggiamento e oggetti). Il gioco resta in pausa finché è aperto.
func apri_zaino() -> void:
	_apri_schermata_zaino(SchermataZaino.Scheda.ZAINO)


## Apre direttamente il banco da lavoro (es. toccando un'incudine nel mondo).
func apri_banco() -> void:
	_apri_schermata_zaino(SchermataZaino.Scheda.BANCO)


## Apre il magazzino dell'accampamento (il forziere MagazzinoCampo).
func apri_magazzino() -> void:
	_apri_schermata_zaino(SchermataZaino.Scheda.MAGAZZINO)


## Apre la mappa del mondo (tocco sulla minimappa, "Mappa del mondo" nel menu di pausa, gruppo "ui_mondo").
func apri_mappa() -> void:
	if not _in_gioco or get_tree().paused:
		return
	get_tree().paused = true
	hud.hide()
	mappa.apri()
	Impostazioni.vibra(15)
	pausa_cambiata.emit(true)


func _apri_schermata_zaino(scheda: SchermataZaino.Scheda) -> void:
	if not _in_gioco or get_tree().paused:
		return
	get_tree().paused = true
	hud.hide()
	hud.zaino_visto()
	zaino.apri(scheda)
	Impostazioni.vibra(15)
	pausa_cambiata.emit(true)


func riprendi() -> void:
	menu_pausa.hide()
	zaino.hide()
	mappa.hide()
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
	if zaino.visible:
		zaino.chiudi()
	elif menu_pausa.opzioni_aperte():
		menu_pausa.opzioni.chiudi()
	elif get_tree().paused:
		riprendi()
	else:
		metti_in_pausa()


func _unhandled_input(event: InputEvent) -> void:
	if _in_gioco and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_indietro()
	elif _in_gioco and InputMap.has_action(&"inventory") and event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		if zaino.visible:
			zaino.chiudi()
		elif not get_tree().paused:
			apri_zaino()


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
