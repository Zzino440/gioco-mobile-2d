extends Control
## Schermata iniziale: Nuova partita, Continua, Opzioni.
##
## "Continua" si attiva solo se esiste un autoload `Salvataggio` con il metodo
## `esiste_salvataggio() -> bool`. Se ha anche `nuova_partita()` e `carica_partita()`,
## vengono chiamati prima di entrare in gioco. Così il sistema di salvataggio
## si aggancia senza modificare questo file.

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


func _on_nuova_partita() -> void:
	Impostazioni.vibra(30)
	_chiama_salvataggio(&"nuova_partita")
	get_tree().change_scene_to_file(SCENA_GIOCO)


func _on_continua() -> void:
	Impostazioni.vibra(30)
	_chiama_salvataggio(&"carica_partita")
	get_tree().change_scene_to_file(SCENA_GIOCO)


func _chiama_salvataggio(metodo: StringName, predefinito: Variant = null) -> Variant:
	var salvataggio: Node = get_node_or_null(^"/root/Salvataggio")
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
