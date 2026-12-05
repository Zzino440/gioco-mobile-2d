class_name MucchioBottino
extends Interagibile
## Bottino a terra da saccheggiare: i resti di un nemico, il contenuto di un forziere aperto, la legna
## di un albero abbattuto. Niente finisce nello zaino da solo: il giocatore si avvicina e preme
## "interagisci".
##
## Accordo con l'interfaccia: se esiste un nodo nel gruppo "ui_bottino" con il metodo
## `apri_bottino(mucchio)`, interagire apre quella schermata (che usa `contenuto`, `prendi()`,
## `prendi_tutto()` e i segnali `cambiato` / `svuotato`). Se non c'è, interagire prende tutto subito.
##
## Il figlio `Modello` è un segnaposto; `Bagliore` prende colore e altezza dall'oggetto più raro.

signal cambiato
signal svuotato

const GRUPPO_UI: StringName = &"ui_bottino"
const GRUPPO_MUCCHI: StringName = &"mucchi_bottino"
const PERCORSO_SCENA: String = "res://scenes/spedizione/mucchio_bottino.tscn"
## Un nuovo mucchio creato entro questa distanza da uno esistente finisce in quello.
const DISTANZA_UNIONE: float = 1.5
const ALTEZZA_LUCE: Array[float] = [1.4, 2.4, 3.4, 4.6]
const PAUSA_TRA_SCRITTE: float = 0.22

## Nome mostrato sul pulsante e nella schermata: "Resti di Draugr", "Forziere dello jarl"...
@export var nome: String = "Bottino"
## Secondi dopo i quali un mucchio dimenticato sparisce. 0 = resta finché non lo si svuota.
@export var durata: float = 240.0

## [[id, quantità]...] ancora da prendere.
var contenuto: Array = []

var _tempo: float = 0.0

@onready var bagliore: MeshInstance3D = get_node_or_null(^"Bagliore") as MeshInstance3D


## Crea un mucchio in `posizione` (o aggiunge a uno vicino, se `unisci`). contenuto = [[id, quantità]...].
## Ritorna null se non c'è niente da lasciare.
static func crea(genitore: Node, posizione: Vector3, oggetti: Array, nome_mucchio: String = "Bottino", unisci: bool = true) -> MucchioBottino:
	if genitore == null or not genitore.is_inside_tree() or oggetti.is_empty():
		return null
	if unisci:
		for nodo: Node in genitore.get_tree().get_nodes_in_group(GRUPPO_MUCCHI):
			var vicino: MucchioBottino = nodo as MucchioBottino
			if vicino != null and not vicino.is_queued_for_deletion() and vicino.global_position.distance_to(posizione) <= DISTANZA_UNIONE + 1.0 \
					and Vector2(vicino.global_position.x - posizione.x, vicino.global_position.z - posizione.z).length() <= DISTANZA_UNIONE:
				vicino.aggiungi(oggetti)
				return vicino
	var mucchio: MucchioBottino = (load(PERCORSO_SCENA) as PackedScene).instantiate() as MucchioBottino
	mucchio.nome = nome_mucchio
	mucchio.contenuto = oggetti.duplicate(true)
	genitore.add_child(mucchio)
	mucchio.global_position = posizione
	mucchio.appoggia()
	mucchio._aggiorna(true)
	return mucchio


func _ready() -> void:
	add_to_group(GRUPPO_MUCCHI)
	testo_interazione = "Saccheggia"
	super()
	_aggiorna(false)


func _process(delta: float) -> void:
	if durata <= 0.0:
		return
	_tempo += delta
	if _tempo > durata:
		queue_free()


## Aggiunge oggetti al mucchio (stesso id = stessa riga).
func aggiungi(oggetti: Array) -> void:
	for voce: Array in oggetti:
		var trovato: bool = false
		for riga: Array in contenuto:
			if str(riga[0]) == str(voce[0]):
				riga[1] = int(riga[1]) + int(voce[1])
				trovato = true
				break
		if not trovato:
			contenuto.append([str(voce[0]), int(voce[1])])
	_tempo = 0.0
	_aggiorna(true)


## Rarità più alta tra gli oggetti rimasti (ItemData.Rarita).
func rarita_massima() -> int:
	var massima: int = 0
	for riga: Array in contenuto:
		var oggetto: ItemData = ItemDatabase.get_item(StringName(str(riga[0])))
		if oggetto != null:
			massima = maxi(massima, oggetto.rarita)
	return massima


## Mette nello zaino la riga `indice`. Ritorna quante copie sono entrate (0 se lo zaino è pieno).
func prendi(indice: int) -> int:
	if indice < 0 or indice >= contenuto.size():
		return 0
	var presi: int = _prendi_riga(indice)
	_dopo_la_presa()
	return presi


## Mette nello zaino tutto quello che entra. Ritorna [[id, quantità]...] di ciò che è stato preso.
func prendi_tutto() -> Array:
	var presi: Array = []
	for indice: int in range(contenuto.size() - 1, -1, -1):
		var id: String = str(contenuto[indice][0])
		var quanti: int = _prendi_riga(indice)
		if quanti > 0:
			presi.push_front([id, quanti])
	_dopo_la_presa()
	return presi


func interagisci(giocatore: Node3D) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(GRUPPO_UI):
		if nodo.has_method(&"apri_bottino"):
			nodo.apri_bottino(self)
			return
	# Nessuna schermata di bottino: si prende tutto, con una scritta per oggetto.
	var dove: Node = get_parent()
	var punto: Vector3 = (giocatore.global_position if is_instance_valid(giocatore) else global_position) + Vector3.UP * 2.6
	var presi: Array = prendi_tutto()
	var raro: bool = false
	for i: int in presi.size():
		var oggetto: ItemData = ItemDatabase.get_item(StringName(str(presi[i][0])))
		raro = raro or oggetto.rarita > ItemData.Rarita.COMUNE
		var testo: String = "+%d %s" % [int(presi[i][1]), oggetto.display_name]
		if i == 0:
			Combattimento.scritta(dove, punto, testo, oggetto.colore_rarita().lightened(0.15), oggetto.rarita > ItemData.Rarita.COMUNE)
		else:
			dove.get_tree().create_timer(PAUSA_TRA_SCRITTE * i, false).timeout.connect(
				Combattimento.scritta.bind(dove, punto, testo, oggetto.colore_rarita().lightened(0.15), oggetto.rarita > ItemData.Rarita.COMUNE))
	if presi.is_empty() or not contenuto.is_empty():
		Combattimento.scritta(dove, punto + Vector3.UP * 0.5, "Zaino pieno", Color(0.85, 0.85, 0.9))
	if not presi.is_empty():
		Effetti.sbuffo(dove, global_position + Vector3.UP * 0.4, Color(1.0, 0.85, 0.5, 0.9), 18 if raro else 10, 2.5)
		Impostazioni.vibra(50 if raro else 20)


func _prendi_riga(indice: int) -> int:
	var riga: Array = contenuto[indice]
	var oggetto: ItemData = ItemDatabase.get_item(StringName(str(riga[0])))
	if oggetto == null:
		contenuto.remove_at(indice)
		return 0
	var avanzati: int = GameState.inventory.add_item(oggetto, int(riga[1]))
	var presi: int = int(riga[1]) - avanzati
	if presi > 0:
		print("[gioco] bottino raccolto: %d %s" % [presi, oggetto.display_name])
	if avanzati == 0:
		contenuto.remove_at(indice)
	else:
		riga[1] = avanzati
	return presi


func _dopo_la_presa() -> void:
	cambiato.emit()
	if contenuto.is_empty():
		svuotato.emit()
		attivo = false
		queue_free()
	else:
		_aggiorna(false)


## Colore e altezza della luce secondo l'oggetto più raro; scintille se compare qualcosa di raro.
func _aggiorna(nuovo: bool) -> void:
	if not is_inside_tree():
		return
	var livello: int = clampi(rarita_massima(), 0, ALTEZZA_LUCE.size() - 1)
	var colore: Color = ItemData.COLORI_RARITA[livello]
	if bagliore != null and bagliore.mesh != null:
		var materiale: StandardMaterial3D = bagliore.material_override as StandardMaterial3D
		if materiale == null:
			materiale = (bagliore.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			bagliore.material_override = materiale
		materiale.albedo_color = Color(colore, 0.4 + 0.08 * livello)
		# La luce della scena è alta 2 m.
		bagliore.scale = Vector3(1.0 + 0.25 * livello, ALTEZZA_LUCE[livello] / 2.0, 1.0 + 0.25 * livello)
		bagliore.position.y = 0.3 + ALTEZZA_LUCE[livello] * 0.5
	if nuovo and livello > 0:
		Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.4, Color(colore, 0.9), 8 + 5 * livello, 2.5)
		Impostazioni.vibra(20 + 15 * livello)
