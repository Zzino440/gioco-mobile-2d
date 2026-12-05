class_name Interagibile
extends Node3D
## Base degli oggetti del mondo con cui il giocatore interagisce da vicino: contenitori, corno, sacco a terra.
##
## Accordo con l'interfaccia: finché `attivo` è true il nodo sta nel gruppo "interagibili". L'Hud mostra
## il pulsante "interagisci" vicino al più vicino entro `raggio_interazione`, con `testo_interazione`,
## e chiama `interagisci(giocatore)`. Chi estende ridefinisce `interagisci()`.

const GRUPPO: StringName = &"interagibili"

## Distanza in metri entro cui compare il pulsante.
@export var raggio_interazione: float = 2.5
## Scritta del pulsante: "Apri", "Suona il corno"...
@export var testo_interazione: String = "Usa"

## Se false il nodo esce dal gruppo: niente pulsante e niente segno sulla minimappa.
var attivo: bool = true:
	set(valore):
		attivo = valore
		if valore:
			add_to_group(GRUPPO)
		else:
			remove_from_group(GRUPPO)


func _ready() -> void:
	attivo = attivo
	appoggia()


## Mette il nodo all'altezza del suolo (nodo del gruppo "terreno"), se c'è.
func appoggia() -> void:
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null and terreno.has_method(&"altezza_in"):
		global_position.y = terreno.altezza_in(global_position)


func interagisci(_giocatore: Node3D) -> void:
	pass


## L'interagibile attivo più vicino a `punto` ed entro il proprio raggio, o null.
static func piu_vicino(albero: SceneTree, punto: Vector3) -> Interagibile:
	var migliore: Interagibile = null
	var distanza_migliore: float = INF
	for nodo: Node in albero.get_nodes_in_group(GRUPPO):
		var candidato: Interagibile = nodo as Interagibile
		if candidato == null:
			continue
		var d: float = Vector2(candidato.global_position.x - punto.x, candidato.global_position.z - punto.z).length()
		if d <= candidato.raggio_interazione and d < distanza_migliore:
			distanza_migliore = d
			migliore = candidato
	return migliore
