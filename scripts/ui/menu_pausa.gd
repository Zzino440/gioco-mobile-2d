class_name MenuPausa
extends Control
## Menu di pausa: Riprendi, Opzioni, Torna al menu.
## La pausa vera e propria (get_tree().paused) la gestisce l'autoload Interfaccia.

signal riprendi_richiesto
signal menu_richiesto

@onready var opzioni: PannelloOpzioni = $PannelloOpzioni


func _ready() -> void:
	%Riprendi.pressed.connect(riprendi_richiesto.emit)
	%Opzioni.pressed.connect(opzioni.apri)
	%TornaAlMenu.pressed.connect(menu_richiesto.emit)


func apri() -> void:
	opzioni.hide()
	show()


func opzioni_aperte() -> bool:
	return visible and opzioni.visible
