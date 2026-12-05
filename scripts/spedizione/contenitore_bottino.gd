class_name ContenitoreBottino
extends Interagibile
## Contenitore di bottino: aprendolo si fruga un attimo, poi il contenuto si prende (MucchioBottino).
## Il contenuto lo decide la tabella del suo `tipo` (data/bottino/contenitori.json) con il rischio della zona.
## Dalla stessa tabella arriva l'"aspetto" (dimensioni, colori, altezza e colore della luce, secondi per
## frugare): ogni tipo si riconosce da lontano e i più preziosi brillano di più. Alcuni tipi vogliono una
## chiave ("chiave" nella tabella), che non si consuma.
## Si riempie di nuovo a ogni spedizione. Il figlio `Modello` è un segnaposto: si può sostituire
## con un modello vero, basta che abbia un figlio `Coperchio` (facoltativo) da far ruotare; se non ha
## i figli `Corpo` e `Coperchio/Asse` dimensioni e colori dell'aspetto vengono ignorati (resta la luce).
## Con "modello" (e "scala_modello") nell'aspetto il segnaposto è sostituito da quel modello.

const COLORE_BAGLIORE: Color = Color(1.0, 0.82, 0.4)
const COLORE_CHIUSO: Color = Color(0.95, 0.5, 0.4)

## Tipo di contenitore: una chiave di data/bottino/contenitori.json.
@export var tipo: StringName = &"sacco_del_viandante"
## Rischio del luogo (1-3). 0 = quello della zona. Un luogo pericoloso può valere più della zona attorno.
@export_range(0, 3) var rischio: int = 0

var _chiave: String = ""
var _colore_luce: Color = COLORE_BAGLIORE
var _ricerca: float = 0.4
var _frugando: bool = false

@onready var coperchio: Node3D = get_node_or_null(^"Modello/Coperchio")
@onready var bagliore: Node3D = get_node_or_null(^"Bagliore")


func _ready() -> void:
	_chiave = str(get_path())
	_applica_aspetto()
	super()
	Spedizione.fase_cambiata.connect(func(_f: Spedizione.Fase) -> void: _aggiorna())
	Spedizione.partita.connect(func(_z: StringName) -> void: _aggiorna())
	GameState.inventory.item_added.connect(func(_o: ItemData, _q: int) -> void: _aggiorna_testo())
	GameState.inventory.item_removed.connect(func(_o: ItemData, _q: int) -> void: _aggiorna_testo())
	_aggiorna()


## Dimensioni, colori e luce del tipo di contenitore.
func _applica_aspetto() -> void:
	var aspetto: Dictionary = TabelleBottino.aspetto(tipo)
	if aspetto.is_empty():
		return
	_ricerca = float(aspetto.get("ricerca", _ricerca))
	_colore_luce = Color.from_string(str(aspetto.get("colore_luce", "")), COLORE_BAGLIORE)
	var percorso_modello: String = str(aspetto.get("modello", ""))
	if percorso_modello != "" and ResourceLoader.exists(percorso_modello):
		_metti_modello(percorso_modello, float(aspetto.get("scala_modello", 1.0)))
	var misure: Array = aspetto.get("dimensioni", [1.0, 0.6, 0.65])
	var dimensioni: Vector3 = Vector3(float(misure[0]), float(misure[1]), float(misure[2]))
	var corpo: MeshInstance3D = get_node_or_null(^"Modello/Corpo") as MeshInstance3D
	var asse: MeshInstance3D = get_node_or_null(^"Modello/Coperchio/Asse") as MeshInstance3D
	if corpo != null and corpo.mesh is BoxMesh and asse != null and asse.mesh is BoxMesh:
		corpo.mesh = _scatola(corpo.mesh as BoxMesh, dimensioni, Color.from_string(str(aspetto.get("colore_corpo", "")), Color(0.36, 0.24, 0.15)))
		corpo.position.y = dimensioni.y * 0.5
		var spessore: float = maxf(0.14, dimensioni.y * 0.2)
		asse.mesh = _scatola(asse.mesh as BoxMesh, Vector3(dimensioni.x + 0.06, spessore, dimensioni.z + 0.06), Color.from_string(str(aspetto.get("colore_coperchio", "")), Color(0.3, 0.31, 0.35)))
		asse.position = Vector3(0.0, spessore * 0.5, dimensioni.z * 0.5)
		coperchio.position = Vector3(0.0, dimensioni.y, -dimensioni.z * 0.5)
	var luce: MeshInstance3D = bagliore as MeshInstance3D
	if luce != null and luce.mesh != null:
		var materiale: StandardMaterial3D = (luce.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		materiale.albedo_color = Color(_colore_luce, 0.42)
		luce.material_override = materiale
		# La luce della scena è alta 3,2 m: la allungo o accorcio e la tengo appoggiata sul coperchio.
		var altezza: float = float(aspetto.get("altezza_luce", 3.2))
		luce.scale = Vector3(1.0 + altezza * 0.08, altezza / 3.2, 1.0 + altezza * 0.08)
		luce.position.y = dimensioni.y + altezza * 0.5


## Sostituisce il segnaposto con un modello vero (senza coperchio: quando si fruga sobbalza tutto il modello).
func _metti_modello(percorso: String, scala: float) -> void:
	var modello: Node3D = get_node_or_null(^"Modello") as Node3D
	var scena: PackedScene = load(percorso) as PackedScene
	if modello == null or scena == null:
		return
	for figlio: Node in modello.get_children():
		modello.remove_child(figlio)
		figlio.queue_free()
	var vero: Node3D = scena.instantiate() as Node3D
	vero.scale = Vector3.ONE * scala
	modello.add_child(vero)
	coperchio = null


func _scatola(modello: BoxMesh, dimensioni: Vector3, colore: Color) -> BoxMesh:
	var scatola: BoxMesh = modello.duplicate() as BoxMesh
	scatola.size = dimensioni
	var materiale: StandardMaterial3D = (modello.material as StandardMaterial3D).duplicate() as StandardMaterial3D
	materiale.albedo_color = colore
	scatola.material = materiale
	return scatola


func interagisci(giocatore: Node3D) -> void:
	if _frugando:
		return
	var manca: ItemData = Spedizione.chiave_mancante(tipo)
	if manca != null:
		# Chiuso a chiave: lo dice e il coperchio sobbalza, così si capisce che c'è qualcosa da trovare.
		Combattimento.scritta(get_parent(), global_position + Vector3.UP * 2.0, "Serve: %s" % manca.display_name, COLORE_CHIUSO)
		_scuoti(0.25)
		Impostazioni.vibra(15)
		return
	var contenuto: Array = Spedizione.apri_contenitore(tipo, _chiave, rischio)
	if contenuto.is_empty():
		return
	# Un attimo di attesa mentre si fruga (di più nei contenitori importanti), poi esce tutto.
	_frugando = true
	attivo = false
	_scuoti(_ricerca)
	Combattimento.scritta(get_parent(), global_position + Vector3.UP * 2.0, TabelleBottino.nome(tipo), _colore_luce.lightened(0.2))
	get_tree().create_timer(_ricerca, false).timeout.connect(_fai_uscire.bind(contenuto, giocatore))


func _scuoti(secondi: float) -> void:
	if coperchio == null:
		var modello: Node3D = get_node_or_null(^"Modello") as Node3D
		if modello != null:
			var sobbalzo: Tween = create_tween()
			var volte: int = maxi(2, int(secondi / 0.12))
			for i: int in volte:
				sobbalzo.tween_property(modello, "scale", Vector3(1.06, 0.92, 1.06) if i % 2 == 0 else Vector3.ONE, secondi / volte)
			sobbalzo.tween_property(modello, "scale", Vector3.ONE, 0.01)
		return
	var tween: Tween = create_tween()
	var colpi: int = maxi(2, int(secondi / 0.1))
	for i: int in colpi:
		tween.tween_property(coperchio, "rotation:x", -0.16 if i % 2 == 0 else 0.0, secondi / colpi)
	tween.tween_property(coperchio, "rotation:x", 0.0, 0.01)


func _fai_uscire(contenuto: Array, giocatore: Node3D) -> void:
	_frugando = false
	_aggiorna(true)
	var raro: bool = false
	for voce: Array in contenuto:
		var oggetto: ItemData = ItemDatabase.get_item(StringName(voce[0]))
		raro = raro or (oggetto != null and oggetto.rarita > ItemData.Rarita.COMUNE)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.8, Color(_colore_luce, 0.9), 28 if raro else 16, 4.0 if raro else 3.0)
	Impostazioni.vibra(60 if raro else 30)
	# Il contenuto resta davanti al contenitore, verso il giocatore, e si apre subito per prenderlo:
	# quello che non entra nello zaino resta lì.
	var verso: Vector3 = (giocatore.global_position - global_position) if is_instance_valid(giocatore) else Vector3.BACK
	verso.y = 0.0
	verso = verso.normalized() if verso.length() > 0.1 else Vector3.BACK
	var mucchio: MucchioBottino = MucchioBottino.crea(get_parent(), global_position + verso * 1.1, contenuto, TabelleBottino.nome(tipo), false)
	if mucchio != null:
		mucchio.durata = 0.0
		mucchio.interagisci(giocatore)


func _aggiorna(animato: bool = false) -> void:
	var aperto: bool = Spedizione.contenitore_gia_aperto(_chiave)
	attivo = not aperto and not _frugando and Spedizione.in_spedizione()
	_aggiorna_testo()
	if bagliore != null:
		bagliore.visible = not aperto
	if coperchio != null:
		var angolo: float = -1.9 if aperto else 0.0
		if animato:
			create_tween().tween_property(coperchio, "rotation:x", angolo, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			coperchio.rotation.x = angolo


## "Apri", oppure la chiave che manca (così il pulsante dice subito cosa serve).
func _aggiorna_testo() -> void:
	var manca: ItemData = Spedizione.chiave_mancante(tipo)
	testo_interazione = "Apri" if manca == null else "Serve: %s" % manca.display_name
