class_name ContenitoreBottino
extends Interagibile
## Contenitore di bottino: aprendolo gli oggetti schizzano fuori e si raccolgono passandoci vicino.
## Il contenuto lo decide la tabella del suo `tipo` (data/bottino/contenitori.json) con il rischio della zona.
## Si riempie di nuovo a ogni spedizione. Il figlio `Modello` è un segnaposto: si può sostituire
## con un modello vero, basta che abbia un figlio `Coperchio` (facoltativo) da far ruotare.

const SCENA_BOTTINO: PackedScene = preload("res://scenes/combattimento/bottino.tscn")
const COLORE_BAGLIORE: Color = Color(1.0, 0.82, 0.4)
## Secondi tra un oggetto e l'altro quando escono dal contenitore.
const PAUSA_TRA_OGGETTI: float = 0.3

## Tipo di contenitore: una chiave di data/bottino/contenitori.json.
@export var tipo: StringName = &"sacco_del_viandante"
## Rischio del luogo (1-3). 0 = quello della zona. Un luogo pericoloso può valere più della zona attorno.
@export_range(0, 3) var rischio: int = 0

var _chiave: String = ""

@onready var coperchio: Node3D = get_node_or_null(^"Modello/Coperchio")
@onready var bagliore: Node3D = get_node_or_null(^"Bagliore")


func _ready() -> void:
	testo_interazione = "Apri"
	_chiave = str(get_path())
	super()
	Spedizione.fase_cambiata.connect(func(_f: Spedizione.Fase) -> void: _aggiorna())
	Spedizione.partita.connect(func(_z: StringName) -> void: _aggiorna())
	_aggiorna()


func interagisci(giocatore: Node3D) -> void:
	var contenuto: Array = Spedizione.apri_contenitore(tipo, _chiave, rischio)
	if contenuto.is_empty():
		return
	_aggiorna(true)
	var verso_giocatore: Vector3 = (giocatore.global_position - global_position) if giocatore != null else Vector3.BACK
	verso_giocatore.y = 0.0
	var base: float = atan2(verso_giocatore.x, verso_giocatore.z)
	for i: int in contenuto.size():
		var oggetto: ItemData = ItemDatabase.get_item(StringName(contenuto[i][0]))
		if oggetto == null:
			continue
		# A ventaglio verso il giocatore e uno dopo l'altro, così si vedono (e si leggono) tutti.
		var angolo: float = base + lerpf(-0.9, 0.9, (i + 0.5) / contenuto.size())
		var verso: Vector3 = Vector3(sin(angolo), 0.0, cos(angolo))
		if i == 0:
			_lancia(oggetto, int(contenuto[i][1]), verso)
		else:
			get_tree().create_timer(PAUSA_TRA_OGGETTI * i, false).timeout.connect(_lancia.bind(oggetto, int(contenuto[i][1]), verso))
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.8, Color(COLORE_BAGLIORE, 0.9), 16, 3.0)
	Combattimento.scritta(get_parent(), global_position + Vector3.UP * 2.0, TabelleBottino.nome(tipo), Combattimento.COLORE_BOTTINO)
	Impostazioni.vibra(30)


func _lancia(oggetto: ItemData, quantita: int, verso: Vector3) -> void:
	var bottino: Bottino = SCENA_BOTTINO.instantiate() as Bottino
	bottino.item = oggetto
	bottino.amount = quantita
	get_parent().add_child(bottino)
	bottino.lancia(global_position + Vector3.UP * 0.9, verso)


func _aggiorna(animato: bool = false) -> void:
	var aperto: bool = Spedizione.contenitore_gia_aperto(_chiave)
	attivo = not aperto and Spedizione.in_spedizione()
	if bagliore != null:
		bagliore.visible = not aperto
	if coperchio != null:
		var angolo: float = -1.9 if aperto else 0.0
		if animato:
			create_tween().tween_property(coperchio, "rotation:x", angolo, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			coperchio.rotation.x = angolo
