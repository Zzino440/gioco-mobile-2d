class_name AttrezzoInMano
extends Node
## Accetta e piccone in mano mentre si raccoglie, come in Frostborn: colpendo un albero il personaggio mette via
## le armi, prende l'accetta che ha nello zaino (di pietra, di ferro, temprata, runica) e dà un colpo d'accetta; con rocce e vene
## prende il piccone. Le librerie non hanno un colpo di piccone: il taglio orizzontale va bene per tutti e due. Dopo un po' che non raccoglie, o appena attacca un nemico, rimette le armi.
##
## I modelli sono in `assets/models/armi/<oggetto del banco>.tscn` (es. `accetta_temprata.tscn`), creati da
## `tools/crea_armi.gd`. Il player lo crea come figlio e lo chiama in `attack()`.

## Secondi senza colpi di raccolta dopo i quali l'attrezzo torna alla cintura e le armi in mano.
const RIPONI_DOPO: float = 1.8
## Animazione di ogni attrezzo e istante (in secondi, a velocità 1) in cui colpisce: la velocità si adatta
## al momento del colpo del giocatore, così il colpo si vede quando il nodo lo riceve (e la finestra del critico torna).
const COLPI: Dictionary = {
	&"ascia": [&"TreeChopping_Loop", 0.2],
	&"piccone": [&"TreeChopping_Loop", 0.2],
}
const CARTELLA: String = "res://assets/models/armi/"
const OSSO: String = "hand_r"

var _modello: ModelloPersonaggio
## Attrezzi già attaccati alla mano, per scena: si nascondono e mostrano senza ricrearli.
var _attaccati: Dictionary = {}
var _in_mano: Node3D
## Armi nascoste mentre si tiene l'attrezzo, con la visibilità che avevano.
var _nascoste: Dictionary = {}
var _attesa: float = 0.0


func _init(modello: ModelloPersonaggio) -> void:
	name = "AttrezzoInMano"
	_modello = modello
	# L'attrezzo che si rompe sparisce dalla mano; il colpo dopo prende quello di scorta, se c'è.
	Raccolta.attrezzo_rotto.connect(func(_oggetto: ItemData) -> void: riponi())


func _process(delta: float) -> void:
	if _in_mano == null:
		return
	_attesa -= delta
	if _attesa <= 0.0:
		riponi()


## Se `nodo` si raccoglie con accetta o piccone e il giocatore ne ha uno, lo mette in mano e ritorna
## { "animazione", "velocita" } per un colpo che arriva dopo `momento` secondi; altrimenti {} (colpo normale).
func colpo(nodo: NodoRaccolta, momento: float) -> Dictionary:
	if nodo == null or _modello == null:
		return {}
	var attrezzo: StringName = StringName(Raccolta.dati_tipo(nodo.tipo).get("attrezzo", "mano"))
	if not COLPI.has(attrezzo):
		return {}
	var scena: PackedScene = _scena(attrezzo)
	if scena == null:
		return {}
	_prendi(scena)
	_attesa = RIPONI_DOPO
	var dati: Array = COLPI[attrezzo]
	return {"animazione": dati[0], "velocita": float(dati[1]) / maxf(momento, 0.05)}


## Rimette le armi in mano e l'attrezzo via.
func riponi() -> void:
	if _in_mano != null:
		_in_mano.visible = false
		_in_mano = null
	for arma: Variant in _nascoste:
		if is_instance_valid(arma):
			(arma as Node3D).visible = bool(_nascoste[arma])
	_nascoste.clear()


func in_mano() -> bool:
	return _in_mano != null


## Scena dell'attrezzo che si sta usando: l'oggetto dello zaino che si consuma (Raccolta.oggetto_in_uso).
func _scena(attrezzo: StringName) -> PackedScene:
	var id: StringName = Raccolta.oggetto_in_uso(attrezzo)
	if id == &"":
		return null
	var percorso: String = CARTELLA + String(id) + ".tscn"
	return load(percorso) as PackedScene if ResourceLoader.exists(percorso) else null


func _prendi(scena: PackedScene) -> void:
	var attrezzo: Node3D = _attaccati.get(scena) as Node3D
	if attrezzo == null or not is_instance_valid(attrezzo):
		attrezzo = _modello.attacca(OSSO, scena)
		if attrezzo == null:
			return
		attrezzo.set_meta(&"attrezzo", true)
		_attaccati[scena] = attrezzo
	if _in_mano != null and _in_mano != attrezzo:
		_in_mano.visible = false
	_in_mano = attrezzo
	_in_mano.visible = true
	# Via tutto il resto che sta nelle mani (spada, scudo, arma a due mani).
	for aggancio: Node in _modello.find_children("*", "BoneAttachment3D", true, false):
		if not String((aggancio as BoneAttachment3D).bone_name) in ["hand_r", "hand_l"]:
			continue
		for figlio: Node in aggancio.get_children():
			var arma: Node3D = figlio as Node3D
			if arma == null or arma.has_meta(&"attrezzo") or _nascoste.has(arma):
				continue
			_nascoste[arma] = arma.visible
			arma.visible = false
