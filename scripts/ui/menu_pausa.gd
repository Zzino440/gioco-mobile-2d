class_name MenuPausa
extends Control
## Menu di pausa: Riprendi, Opzioni, Torna al menu.
## La pausa vera e propria (get_tree().paused) la gestisce l'autoload Interfaccia.

signal riprendi_richiesto
signal menu_richiesto
signal salta_richiesto

@onready var opzioni: PannelloOpzioni = $PannelloOpzioni


func _ready() -> void:
	%Riprendi.pressed.connect(riprendi_richiesto.emit)
	%Opzioni.pressed.connect(opzioni.apri)
	%TornaAlMenu.pressed.connect(menu_richiesto.emit)
	%SaltaTutorial.pressed.connect(salta_richiesto.emit)
	if get_node_or_null(^"/root/SaveManager") != null:
		%Avviso.text = "La partita viene salvata quando torni al menu"


## Mostra o nasconde "Salta il tutorial" (lo decide Interfaccia quando c'è un obiettivo saltabile).
func imposta_salta(visibile: bool) -> void:
	%SaltaTutorial.visible = visibile


func apri() -> void:
	opzioni.hide()
	show()
	if %SaltaTutorial.visible:
		PuntiProva.segnala_dopo("salta_tutorial", %SaltaTutorial)
	PuntiProva.segnala_dopo("riprendi", %Riprendi)
	PuntiProva.segnala_dopo("torna_al_menu", %TornaAlMenu)


func opzioni_aperte() -> bool:
	return visible and opzioni.visible
