extends Node
## Autoload "Raccolta": risorse dell'ambiente (alberi, rocce, vene di minerale, erbe) e attrezzi.
##
## Tutto quello che cambia da un nodo all'altro è nei dati (data/raccolta/nodi.json): attrezzo che serve,
## livello minimo, colpi, resa, vena luminosa, scaglie, suono. Le scene mettono solo `NodoRaccolta` con un `tipo`.
##
## Si parte senza attrezzi (livello 0): accetta e piccone si costruiscono al banco (di ferro, poi temprati,
## poi runici). Solo le erbe si raccolgono a mani nude.
##
## Regole (vedi docs/raccolta.md):
## - pochi colpi: il danno di un colpo è 1, +1 per ogni livello dell'attrezzo sopra quello richiesto;
## - colpo a tempo: colpendo dentro la finestra del punto debole il colpo vale `danno_critico`
##   e alla fine il nodo dà `bonus_critico` pezzi in più (una volta sola);
## - vene luminose: a ogni spedizione alcune vene brillano e rendono di più;
## - i nodi abbattuti ricrescono alla partenza o al ritorno successivo, ma solo dopo `ricrescita_secondi`
##   di gioco: entrare e uscire dall'accampamento non fa ricrescere subito gli alberi appena tagliati.
## I livelli degli attrezzi sono flag di GameState ("livello_ascia", "livello_piccone"): finiscono nel
## salvataggio e i dialoghi li possono leggere. Un attrezzo creato al banco (un oggetto in
## `attrezzi.<nome>.oggetti`) appena entra nello zaino diventa un livello permanente: non occupa posto
## e non si perde cadendo.

## Un colpo è arrivato su un nodo. esito = { tipo, danno, critico, bloccato, abbattuto }
signal colpo(esito: Dictionary)
## Un nodo è stato abbattuto. resa = [[id, quantità]...]
signal nodo_raccolto(tipo: StringName, resa: Array)
## Un attrezzo è salito di livello.
signal attrezzo_migliorato(attrezzo: StringName, livello: int)
## I nodi sono ricresciuti (nuova spedizione): le scene si rimettono a posto.
signal ricresciuti

const FILE_NODI: String = "res://data/raccolta/nodi.json"

## Nodi abbattuti: chiave -> GameState.play_time del momento in cui sono caduti.
var esauriti: Dictionary = {}
## Seme delle vene luminose: cambia a ogni ricrescita.
var seme_spedizione: int = 0

var _dati: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ultima_ricrescita: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_dati = _leggi_json(FILE_NODI)
	_rng.randomize()
	seme_spedizione = _rng.randi()
	GameState.inventory.item_added.connect(_su_oggetto_aggiunto)
	GameState.new_game_started.connect(ricresci)
	var spedizione: Node = get_node_or_null(^"/root/Spedizione")
	if spedizione != null:
		spedizione.connect(&"partita", func(_z: StringName) -> void: ricresci_maturi())
		spedizione.connect(&"rientrata", func(_r: Dictionary) -> void: ricresci_maturi())


# ---------------------------------------------------------------- dati

func tipi() -> Array:
	return (_dati.get("nodi", {}) as Dictionary).keys()


## Dati di un tipo di nodo (data/raccolta/nodi.json), {} se non esiste.
func dati_tipo(tipo: StringName) -> Dictionary:
	return (_dati.get("nodi", {}) as Dictionary).get(String(tipo), {})


func esiste_tipo(tipo: StringName) -> bool:
	return not dati_tipo(tipo).is_empty()


func regola(nome: String, predefinito: Variant = null) -> Variant:
	return (_dati.get("regole", {}) as Dictionary).get(nome, predefinito)


func dati_attrezzo(attrezzo: StringName) -> Dictionary:
	return (_dati.get("attrezzi", {}) as Dictionary).get(String(attrezzo), {})


## Nome dell'attrezzo a un livello: "Piccone di ferro".
func nome_attrezzo(attrezzo: StringName, livello: int) -> String:
	var livelli: Array = dati_attrezzo(attrezzo).get("livelli", [])
	if livello >= 0 and livello < livelli.size() and str(livelli[livello]) != "":
		return str(livelli[livello])
	return str(dati_attrezzo(attrezzo).get("nome", attrezzo))


# ---------------------------------------------------------------- attrezzi

func livello(attrezzo: StringName) -> int:
	if attrezzo == &"mano":
		return 1
	return int(GameState.get_flag("livello_%s" % attrezzo, int(regola("livello_iniziale", 0))))


## Alza il livello di un attrezzo (mai lo abbassa). Ritorna true se è salito.
func migliora_attrezzo(attrezzo: StringName, nuovo_livello: int) -> bool:
	if nuovo_livello <= livello(attrezzo):
		return false
	GameState.set_flag("livello_%s" % attrezzo, nuovo_livello)
	attrezzo_migliorato.emit(attrezzo, nuovo_livello)
	print("[gioco] attrezzo migliorato: %s" % nome_attrezzo(attrezzo, nuovo_livello))
	return true


## Livello che dà un oggetto attrezzo (es. piccone_temprato -> [piccone, 2]), [] se non è un attrezzo.
func attrezzo_di(id_oggetto: StringName) -> Array:
	for attrezzo: String in (_dati.get("attrezzi", {}) as Dictionary):
		var oggetti: Dictionary = dati_attrezzo(StringName(attrezzo)).get("oggetti", {})
		if oggetti.has(String(id_oggetto)):
			return [StringName(attrezzo), int(oggetti[String(id_oggetto)])]
	return []


## Per il banco: la ricetta di un attrezzo si mostra solo se è il prossimo livello (niente doppioni,
## un passo alla volta). Le ricette che non fanno attrezzi sono sempre utili.
func ricetta_utile(id_risultato: StringName) -> bool:
	var attrezzo: Array = attrezzo_di(id_risultato)
	return attrezzo.is_empty() or int(attrezzo[1]) == livello(attrezzo[0]) + 1


func puo_raccogliere(tipo: StringName) -> bool:
	var dati: Dictionary = dati_tipo(tipo)
	return not dati.is_empty() and livello(StringName(dati.get("attrezzo", "mano"))) >= int(dati.get("livello", 1))


## Cosa serve per un nodo che non si può ancora raccogliere: "Piccone di ferro". Vuoto se si può.
func attrezzo_mancante(tipo: StringName) -> String:
	if puo_raccogliere(tipo):
		return ""
	var dati: Dictionary = dati_tipo(tipo)
	return nome_attrezzo(StringName(dati.get("attrezzo", "mano")), int(dati.get("livello", 1)))


## Danno di un colpo: 1, più 1 per ogni livello dell'attrezzo sopra quello richiesto, per 2 se critico.
func danno_colpo(tipo: StringName, critico: bool) -> int:
	var dati: Dictionary = dati_tipo(tipo)
	if not puo_raccogliere(tipo):
		return 0
	var in_piu: int = livello(StringName(dati.get("attrezzo", "mano"))) - int(dati.get("livello", 1))
	var danno: int = 1 + in_piu * int(regola("bonus_per_livello_in_piu", 1))
	if critico:
		danno *= int(regola("danno_critico", 2))
	return danno


## Secondi dopo un colpo in cui il punto debole brilla: [inizio, fine].
func finestra_critico() -> Vector2:
	var f: Array = regola("finestra_critico", [0.7, 1.15])
	return Vector2(float(f[0]), float(f[1]))


# ---------------------------------------------------------------- stato dei nodi

func e_esaurito(chiave: String) -> bool:
	return esauriti.has(chiave)


## Le vene "luminose" cambiano a ogni spedizione ma restano le stesse finché non ricrescono.
func e_luminosa(tipo: StringName, chiave: String) -> bool:
	var luminosa: Dictionary = dati_tipo(tipo).get("luminosa", {})
	if luminosa.is_empty():
		return false
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("%s|%d" % [chiave, seme_spedizione])
	return rng.randf() < float(luminosa.get("probabilita", 0.0))


## Il nodo `chiave` è stato abbattuto: calcola la resa, lo segna esaurito e avvisa.
## critico = c'è stato almeno un colpo a tempo; luminosa = la vena brillava. Ritorna [[id, quantità]...].
func raccogli(tipo: StringName, chiave: String, critico: bool, luminosa: bool = false) -> Array:
	if e_esaurito(chiave) or not esiste_tipo(tipo):
		return []
	esauriti[chiave] = GameState.play_time
	var resa: Array = calcola_resa(tipo, critico, luminosa)
	nodo_raccolto.emit(tipo, resa)
	print("[gioco] raccolta: %s -> %s" % [tipo, resa])
	return resa


func calcola_resa(tipo: StringName, critico: bool, luminosa: bool) -> Array:
	var dati: Dictionary = dati_tipo(tipo)
	var quantita: Dictionary = {}
	var ordine: Array = []
	var extra_luce: Dictionary = dati.get("luminosa", {})
	var moltiplica: int = int(extra_luce.get("moltiplica", 1)) if luminosa else 1
	for voce: Array in dati.get("resa", []):
		var q: int = _rng.randi_range(int(voce[1]), int(voce[2])) * moltiplica
		_somma(quantita, ordine, str(voce[0]), q)
	# Il colpo a tempo dà un pezzo in più del materiale principale.
	if critico and not ordine.is_empty():
		_somma(quantita, ordine, ordine[0], int(regola("bonus_critico", 1)))
	if luminosa:
		for voce: Array in extra_luce.get("extra", []):
			if _rng.randf() < float(voce[3] if voce.size() > 3 else 1.0):
				_somma(quantita, ordine, str(voce[0]), _rng.randi_range(int(voce[1]), int(voce[2])))
	var resa: Array = []
	for id: String in ordine:
		resa.append([id, quantita[id]])
	return resa


## Fa ricrescere tutti i nodi e rimescola le vene luminose.
## Fa ricrescere tutti i nodi (nuova partita, test).
func ricresci() -> void:
	esauriti.clear()
	_ultima_ricrescita = GameState.play_time
	seme_spedizione = _rng.randi()
	ricresciuti.emit()


## Fa ricrescere solo i nodi abbattuti da almeno `ricrescita_secondi` di gioco (partenza e ritorno).
## Le vene luminose cambiano solo se è passato quel tempo dall'ultima volta.
func ricresci_maturi() -> void:
	var attesa: float = float(regola("ricrescita_secondi", 240.0))
	var adesso: float = GameState.play_time
	var maturi: Array = []
	for chiave: String in esauriti:
		if adesso - float(esauriti[chiave]) >= attesa:
			maturi.append(chiave)
	if adesso - _ultima_ricrescita >= attesa:
		_ultima_ricrescita = adesso
		seme_spedizione = _rng.randi()
	elif maturi.is_empty():
		return
	for chiave: String in maturi:
		esauriti.erase(chiave)
	ricresciuti.emit()


func imposta_seme(seme: int) -> void:
	_rng.seed = seme


# ---------------------------------------------------------------- interni

## Un attrezzo appena creato (o trovato) diventa un livello permanente e lascia lo zaino.
func _su_oggetto_aggiunto(oggetto: ItemData, _quantita: int) -> void:
	if oggetto == null:
		return
	var attrezzo: Array = attrezzo_di(oggetto.id)
	if not attrezzo.is_empty():
		# Dopo il segnale: chi sta aggiungendo (banco, bottino) finisce prima il suo lavoro.
		_converti.call_deferred(oggetto, attrezzo[0], attrezzo[1])


func _converti(oggetto: ItemData, attrezzo: StringName, nuovo_livello: int) -> void:
	# Prima il livello, poi via dallo zaino: chi ridisegna il banco su "zaino cambiato" vede già il livello nuovo.
	migliora_attrezzo(attrezzo, nuovo_livello)
	var quanti: int = GameState.inventory.count(oggetto.id)
	if quanti > 0:
		GameState.inventory.remove_item_by_id(oggetto.id, quanti)


func _somma(quantita: Dictionary, ordine: Array, id: String, q: int) -> void:
	if q <= 0:
		return
	if not quantita.has(id):
		quantita[id] = 0
		ordine.append(id)
	quantita[id] += q


func _leggi_json(percorso: String) -> Dictionary:
	var testo: String = FileAccess.get_file_as_string(percorso)
	var dati: Variant = JSON.parse_string(testo)
	if dati is Dictionary:
		return dati
	push_error("Raccolta: %s mancante o non valido" % percorso)
	return {}
