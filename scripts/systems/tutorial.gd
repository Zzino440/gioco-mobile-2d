class_name Tutorial
extends Node
## Tutorial della prima zona: un obiettivo alla volta in alto a schermo, che si chiude facendo la cosa.
## I passi stanno in data/tutorial/*.json. Parte da solo alla prima partita, riprende dal passo salvato
## (flag di GameState, quindi nel salvataggio) e si salta dal menu di pausa ("Salta il tutorial").
## Non blocca niente: chi sa già giocare può ignorarlo.

signal passo_cambiato(indice: int)
signal finito(saltato: bool)

const GRUPPO: StringName = &"tutorial"
const FLAG_PASSO: String = "tutorial_passo"
const FLAG_FATTO: String = "tutorial_fatto"

@export_file("*.json") var file: String = "res://data/tutorial/prima_zona.json"

var passi: Array = []
var indice: int = -1
var _fatti: int = 0
var _dati: Dictionary = {}
var _giocatore: Node3D
var _camminati: float = 0.0
var _ultima_posizione: Vector3 = Vector3.ZERO


func _enter_tree() -> void:
	add_to_group(GRUPPO)


func _ready() -> void:
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not (letto is Dictionary):
		push_error("Tutorial: %s manca o non è un JSON valido" % file)
		set_process(false)
		return
	_dati = letto
	passi = _dati.get("passi", [])
	set_process(false)
	GameState.new_game_started.connect(_avvia.call_deferred)
	_avvia.call_deferred()


## Vero finché c'è un passo da fare.
func attivo() -> bool:
	return indice >= 0 and indice < passi.size()


func passo() -> Dictionary:
	return passi[indice] if attivo() else {}


func salta() -> void:
	if attivo():
		_chiudi(true)


func _exit_tree() -> void:
	# Tornando al menu l'obiettivo non deve restare appeso all'interfaccia.
	var interfaccia: Node = _nodo(^"/root/Interfaccia")
	if interfaccia != null and interfaccia.has_method(&"nascondi_obiettivo"):
		interfaccia.call(&"nascondi_obiettivo")


func _avvia() -> void:
	if bool(GameState.get_flag(FLAG_FATTO, false)) or passi.is_empty():
		indice = -1
		set_process(false)
		return
	_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
	if _giocatore != null:
		_collega(_giocatore, &"schivata", _su_schivata)
	for bersaglio: Node in get_tree().get_nodes_in_group(&"bersagli"):
		_collega(bersaglio, &"colpito", _su_bersaglio_colpito)
	_collega(_nodo(^"/root/Raccolta"), &"nodo_raccolto", _su_nodo_raccolto)
	_collega(_nodo(^"/root/Raccolta"), &"attrezzo_migliorato", _su_attrezzo_migliorato)
	_collega(_nodo(^"/root/Spedizione"), &"rientrata", _su_rientro)
	_collega(GameState.inventory, &"item_added", _su_oggetto_aggiunto)
	_collega(_nodo(^"/root/Interfaccia"), &"obiettivo_saltato", salta)
	_vai_a(clampi(int(GameState.get_flag(FLAG_PASSO, 0)), 0, passi.size() - 1))


func _nodo(percorso: NodePath) -> Node:
	return get_node_or_null(percorso)


func _collega(sorgente: Object, segnale: StringName, cosa: Callable) -> void:
	if sorgente != null and sorgente.has_signal(segnale) and not sorgente.is_connected(segnale, cosa):
		sorgente.connect(segnale, cosa)


func _vai_a(nuovo: int) -> void:
	indice = nuovo
	_fatti = 0
	GameState.set_flag(FLAG_PASSO, indice)
	_camminati = 0.0
	_ultima_posizione = _giocatore.global_position if is_instance_valid(_giocatore) else Vector3.ZERO
	set_process(str(passo().get("evento", "")) in ["vicino_a", "cammina"])
	_mostra()
	print("[gioco] tutorial passo %d %s" % [indice + 1, str(passo().get("id", ""))])
	passo_cambiato.emit(indice)


func _mostra() -> void:
	var interfaccia: Node = _nodo(^"/root/Interfaccia")
	if interfaccia == null or not interfaccia.has_method(&"mostra_obiettivo"):
		return
	var testo: String = str(passo().get("testo", ""))
	var quanti: int = int(passo().get("quanti", 1))
	if quanti > 1:
		testo += "  (%d/%d)" % [_fatti, quanti]
	interfaccia.call(&"mostra_obiettivo", "%d/%d  %s" % [indice + 1, passi.size(), testo], true)


func _avanza(evento: String) -> void:
	if not attivo() or str(passo().get("evento", "")) != evento:
		return
	_fatti += 1
	if _fatti < int(passo().get("quanti", 1)):
		_mostra()
		return
	Impostazioni.vibra(25)
	if indice + 1 < passi.size():
		_vai_a(indice + 1)
	else:
		_chiudi(false)


func _chiudi(saltato: bool) -> void:
	indice = -1
	set_process(false)
	GameState.set_flag(FLAG_FATTO, true)
	GameState.clear_flag(FLAG_PASSO)
	print("[gioco] tutorial %s" % ("saltato" if saltato else "finito"))
	var interfaccia: Node = _nodo(^"/root/Interfaccia")
	if interfaccia != null and interfaccia.has_method(&"nascondi_obiettivo"):
		interfaccia.call(&"nascondi_obiettivo")
		# Il saluto è un banner che se ne va da solo: la riga dell'obiettivo resta libera per altro.
		var saluto: String = str(_dati.get("fine", ""))
		if not saltato and not saluto.is_empty() and interfaccia.has_method(&"avviso"):
			interfaccia.call(&"avviso", str(_dati.get("titolo_fine", "Tutorial completato")), float(_dati.get("secondi_fine", 6.0)), saluto)
	finito.emit(saltato)


func _process(_delta: float) -> void:
	# Solo per i passi "cammina" e "vicino_a": una distanza per fotogramma, poi si spegne.
	if not is_instance_valid(_giocatore):
		return
	if str(passo().get("evento", "")) == "cammina":
		var qui: Vector3 = _giocatore.global_position
		# Un salto di posizione (rinascita, ritorno al campo) non conta come cammino.
		if qui.distance_to(_ultima_posizione) < 1.0:
			_camminati += qui.distance_to(_ultima_posizione)
		_ultima_posizione = qui
		if _camminati >= float(passo().get("metri", 4.0)):
			_avanza("cammina")
		return
	var metri: float = float(passo().get("metri", 3.0))
	for nodo: Node in get_tree().get_nodes_in_group(StringName(str(passo().get("gruppo", "")))):
		var cosa: Node3D = nodo as Node3D
		if cosa != null and cosa.global_position.distance_to(_giocatore.global_position) <= metri:
			_avanza("vicino_a")
			return


func _su_schivata() -> void:
	_avanza("schivata")


func _su_bersaglio_colpito() -> void:
	_avanza("colpi_a_bersaglio")


func _su_nodo_raccolto(tipo: StringName, _resa: Array) -> void:
	# "a_mano" nel passo: true = contano solo rami, sassi ed erbe; false = solo ciò che vuole un attrezzo.
	if passo().has("a_mano"):
		var raccolta: Node = _nodo(^"/root/Raccolta")
		var attrezzo: String = str((raccolta.call(&"dati_tipo", tipo) as Dictionary).get("attrezzo", "mano")) if raccolta != null else "mano"
		if (attrezzo == "mano") != bool(passo()["a_mano"]):
			return
	_avanza("nodo_raccolto")


func _su_attrezzo_migliorato(_attrezzo: StringName, _livello: int) -> void:
	_avanza("attrezzo_creato")


func _su_rientro(_riepilogo: Dictionary) -> void:
	_avanza("rientro")


func _su_oggetto_aggiunto(_oggetto: ItemData, _quanti: int) -> void:
	_avanza("bottino_preso")
