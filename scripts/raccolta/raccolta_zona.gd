extends Node3D
## Contenitore dei nodi di raccolta di una zona (es. scenes/raccolta/raccolta_valle.tscn).
## I figli sono `NodoRaccolta` messi a mano: la scena della zona resta com'è e questa si aggiunge accanto.
## Mostra sopra il giocatore quando un attrezzo sale di livello, sta per rompersi o si rompe.

const COLORE_ROTTO: Color = Color(1.0, 0.55, 0.4)
## A quanti colpi dalla rottura si avvisa.
const QUASI_ROTTO: int = 5


func _ready() -> void:
	Raccolta.attrezzo_migliorato.connect(_su_attrezzo_migliorato)
	Raccolta.attrezzo_rotto.connect(_su_attrezzo_rotto)
	GameState.durabilita_cambiata.connect(_su_durabilita)


func _su_attrezzo_migliorato(attrezzo: StringName, livello: int) -> void:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore == null:
		return
	Combattimento.scritta(giocatore.get_parent(), giocatore.global_position + Vector3.UP * 2.8,
		Raccolta.nome_attrezzo(attrezzo, livello) + "!", Combattimento.COLORE_CRITICO, true)


## L'attrezzo si è rotto: lo si dice sopra il giocatore e con un banner (va ricostruito al banco).
func _su_attrezzo_rotto(oggetto: ItemData) -> void:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore != null:
		Combattimento.scritta(giocatore.get_parent(), giocatore.global_position + Vector3.UP * 2.8, "%s: rotto!" % oggetto.display_name, COLORE_ROTTO, true)
	Impostazioni.vibra(60)
	if Raccolta.oggetto_in_uso(Raccolta.attrezzo_di(oggetto.id)[0]) == &"":
		Interfaccia.avviso("%s si è rotto" % oggetto.display_name, 4.0, "Rifallo al banco da lavoro")


## Ultimi colpi: un avviso solo, a QUASI_ROTTO colpi dalla fine.
func _su_durabilita(id: StringName, rimasta: int, _massima: int) -> void:
	if rimasta != QUASI_ROTTO or Raccolta.attrezzo_di(id).is_empty():
		return
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var oggetto: ItemData = ItemDatabase.get_item(id)
	if giocatore != null and oggetto != null:
		Combattimento.scritta(giocatore.get_parent(), giocatore.global_position + Vector3.UP * 2.8, "%s: quasi rotto" % oggetto.display_name, COLORE_ROTTO)
