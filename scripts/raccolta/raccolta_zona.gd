extends Node3D
## Contenitore dei nodi di raccolta di una zona (es. scenes/raccolta/raccolta_valle.tscn).
## I figli sono `NodoRaccolta` messi a mano: la scena della zona resta com'è e questa si aggiunge accanto.
## Mostra sopra il giocatore quando un attrezzo sale di livello.


func _ready() -> void:
	Raccolta.attrezzo_migliorato.connect(_su_attrezzo_migliorato)


func _su_attrezzo_migliorato(attrezzo: StringName, livello: int) -> void:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore == null:
		return
	Combattimento.scritta(giocatore.get_parent(), giocatore.global_position + Vector3.UP * 2.8,
		Raccolta.nome_attrezzo(attrezzo, livello) + "!", Combattimento.COLORE_CRITICO, true)
