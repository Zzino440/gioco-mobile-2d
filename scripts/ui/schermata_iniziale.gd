extends Control
## Schermata iniziale: Nuova partita, Continua, Opzioni.
##
## "Continua" si attiva solo se esiste l'autoload `SaveManager` e `esiste_salvataggio()` è vero.
## Prima di entrare in gioco si chiama `nuova_partita()` o `carica_partita()`;
## dopo il caricamento si apre la scena salvata nello slot (se manca, SCENA_GIOCO).
## Se SaveManager non c'è, il menu funziona lo stesso con "Continua" spento.

## Scena in cui inizia la partita.
const SCENA_GIOCO: String = "res://scenes/main.tscn"

@onready var continua: Button = %Continua
@onready var opzioni: PannelloOpzioni = $PannelloOpzioni


func _ready() -> void:
	%NuovaPartita.pressed.connect(_on_nuova_partita)
	continua.pressed.connect(_on_continua)
	%Opzioni.pressed.connect(opzioni.apri)
	%Titolo.text = str(ProjectSettings.get_setting("application/config/name", "")).to_upper()
	var versione: String = str(ProjectSettings.get_setting("application/config/version", ""))
	%Versione.text = "Anteprima · v%s" % (versione if not versione.is_empty() else "0.1.0")
	continua.disabled = not bool(_chiama_salvataggio(&"esiste_salvataggio", false))
	_animazione_ingresso()
	# Mentre il giocatore guarda il menu, la zona si carica in sottofondo: entrando non si aspetta.
	# Nel browser non ci sono thread (si caricherebbe tutto adesso, bloccando il menu): lì niente.
	if not OS.has_feature("web"):
		ResourceLoader.load_threaded_request(SCENA_GIOCO)
	PuntiProva.segnala_dopo("nuova_partita", %NuovaPartita)
	PuntiProva.segnala_dopo("continua", continua)
	PuntiProva.segnala_dopo("opzioni", %Opzioni)


func _on_nuova_partita() -> void:
	Impostazioni.vibra(30)
	_chiama_salvataggio(&"nuova_partita")
	GameState.give_starting_items()
	_entra(SCENA_GIOCO)


func _on_continua() -> void:
	Impostazioni.vibra(30)
	var scena: String = SCENA_GIOCO
	if _chiama_salvataggio(&"carica_partita", false):
		scena = _scena_salvata()
	_entra(scena)


## Apre la scena di gioco, usando quella già caricata in sottofondo se è lei.
func _entra(scena: String) -> void:
	if scena == SCENA_GIOCO and not OS.has_feature("web"):
		var pronta: PackedScene = ResourceLoader.load_threaded_get(SCENA_GIOCO) as PackedScene
		if pronta != null:
			get_tree().change_scene_to_packed(pronta)
			return
	get_tree().change_scene_to_file(scena)


func _scena_salvata() -> String:
	var salvataggio: Node = get_node_or_null(^"/root/SaveManager")
	if salvataggio == null or not salvataggio.has_method(&"get_save_info"):
		return SCENA_GIOCO
	var info: Variant = salvataggio.call(&"get_save_info", salvataggio.get(&"current_slot"))
	if info is Dictionary:
		var scena: String = str(info.get("scena", ""))
		if not scena.is_empty() and ResourceLoader.exists(scena):
			return scena
	return SCENA_GIOCO


func _chiama_salvataggio(metodo: StringName, predefinito: Variant = null) -> Variant:
	var salvataggio: Node = get_node_or_null(^"/root/SaveManager")
	if salvataggio == null or not salvataggio.has_method(metodo):
		return predefinito
	return salvataggio.call(metodo)


func _animazione_ingresso() -> void:
	var contenuto: Control = $Contenuto
	contenuto.modulate.a = 0.0
	create_tween().tween_property(contenuto, "modulate:a", 1.0, 0.8)


## Indietro su Android o Esc su PC: chiude le opzioni; dalla schermata iniziale esce dal gioco.
func _indietro() -> void:
	if opzioni.visible:
		opzioni.chiudi()
	elif not OS.has_feature("web"):
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and opzioni.visible:
		get_viewport().set_input_as_handled()
		opzioni.chiudi()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_indietro()
