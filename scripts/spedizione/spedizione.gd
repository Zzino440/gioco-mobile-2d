extends Node
## Autoload "Spedizione": il ciclo accampamento -> spedizione -> ritorno (vedi docs/spedizione.md).
##
## Tiene lo stato che non appartiene a una scena:
## - fase (all'accampamento, in spedizione, corno suonato) e zona corrente;
## - zaino della spedizione (è `GameState.inventory`, a posti limitati) e magazzino dell'accampamento;
## - equipaggiamento indossato, sacca sicura e pezzi indossati protetti;
## - il sacco lasciato dove si è caduti, da recuperare tornando sul posto.
##
## Regole e zone sono dati (data/spedizione/regole.json, data/zone/*.json), non codice.
## Ogni modifica passa da un comando di questo script (parti, suona_corno, cadi, equipaggia...) che
## controlla le regole e ritorna l'esito; lo stato è solo JSON (get_save_data). Scene e interfaccia
## leggono lo stato e ascoltano i segnali: così un domani gli stessi comandi può validarli un server.

signal fase_cambiata(fase: Fase)
signal partita(zona: StringName)
signal corno_suonato(zona: StringName)
## L'estrazione è stata interrotta (ci si è allontanati dal punto di uscita).
signal corno_interrotto(zona: StringName)
## Durante l'estrazione, a ogni fotogramma: secondi che mancano, durata totale, e se si è abbastanza vicini all'uscita.
signal estrazione_in_corso(rimasti: float, totale: float, vicino: bool)
## Ritorno riuscito (col corno o a piedi). riepilogo = { zona, bottino: [[id, quantità]...], valore, durata, col_corno, depositati, ricette_nuove: [id...] }
signal rientrata(riepilogo: Dictionary)
## Il giocatore è caduto. esito = { protetta, perso: [[id, q]...], salvato: [[id, q]...], sacco: bool }
signal caduta(esito: Dictionary)
## Il sacco a terra è nato, cambiato o sparito (leggere `sacco`).
signal sacco_cambiato
signal equipaggiamento_cambiato(slot: StringName)
## Un pezzo indossato si è consumato del tutto. `rimpiazzato` = ce n'era un altro uguale nello zaino.
signal equip_rotto(slot: StringName, oggetto: ItemData, rimpiazzato: bool)
## Sono cambiati i posti sicuri (numero, contenuto della sacca o pezzi protetti).
signal posti_sicuri_cambiati
## Un contenitore è stato aperto. contenuto = [[id, quantità]...], raro = c'è almeno un oggetto raro.
signal contenitore_aperto(tipo: StringName, contenuto: Array, raro: bool)
## Un oggetto è stato smontato. materiali = [[id, quantità]...]
signal smontato(oggetto: ItemData, quantita: int, materiali: Array)

enum Fase { ACCAMPAMENTO, IN_SPEDIZIONE, ESTRAZIONE }

const SLOT_EQUIP: Array[StringName] = [&"arma", &"scudo", &"elmo", &"corazza", &"stivali", &"amuleto", &"sacca"]
## La sacca indossata non si perde mai: è lei a proteggere il resto.
const SLOT_SACCA: StringName = &"sacca"
## Pezzi che si consumano a ogni colpo subito.
const SLOT_DIFESA: Array[StringName] = [&"scudo", &"elmo", &"corazza"]
const CARTELLA_ZONE: String = "res://data/zone"
const FILE_REGOLE: String = "res://data/spedizione/regole.json"

var fase: Fase = Fase.ACCAMPAMENTO
## Zona in cui ci si trova (o l'ultima visitata, quando si è all'accampamento).
var zona: StringName = &""
## Magazzino dell'accampamento: non ha limite di posti.
var magazzino: Inventory
## Oggetti nello zaino protetti dalla caduta. I posti liberi sono `sacca_sicura.max_slots`.
var sacca_sicura: Inventory
## Pezzi indossati: slot -> ItemData. Leggere; per cambiare usare equipaggia() / togli_equip().
var equip: Dictionary = {}
## Slot indossati protetti dalla caduta: ognuno occupa un posto sicuro.
var equip_protetti: Array[StringName] = []
## Sacco lasciato dove si è caduti: {} oppure
## { "zona": String, "pos": [x, y, z], "oggetti": [[id, q]...], "equip": { slot: id } }.
var sacco: Dictionary = {}
## Ricette già possibili alla partenza: al ritorno si annunciano solo quelle nuove.
var _ricette_alla_partenza: Array[StringName] = []
var _ricette_segnate: bool = false
## Oggetti raccolti nella spedizione in corso: id -> quantità (per il riepilogo al ritorno).
var bottino_spedizione: Dictionary = {}
## Secondi passati nella spedizione in corso.
var durata_spedizione: float = 0.0
## Contatori per incarichi e statistiche: { "partenze", "rientri", "cadute" }.
var conteggi: Dictionary = {}

## Contenitori già aperti nella spedizione in corso (chiave scelta da chi li apre): si riempiono a ogni partenza.
var contenitori_aperti: Dictionary = {}
## Nemici a terra, chiave (scena del livello + nome) -> momento della sconfitta (GameState.play_time): chi
## ricarica la scena (porta di un sotto-dungeon, viaggio) non li ritrova in piedi prima del loro tempo.
## Vive solo in memoria: dopo un caricamento i nemici ci sono tutti.
var nemici_a_terra: Dictionary = {}
## Aperture di fila senza niente di raro, per tipo di contenitore: alza la probabilità alla prossima.
var sfortuna: Dictionary = {}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _regole: Dictionary = {}
var _zone: Dictionary = {}
var _aggiornamento_posti: bool = false

## Lo zaino della spedizione (stesso oggetto di GameState.inventory).
var zaino: Inventory:
	get:
		return GameState.inventory


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_regole = _leggi_json(FILE_REGOLE)
	magazzino = Inventory.new()
	sacca_sicura = Inventory.new()
	sacca_sicura.changed.connect(func() -> void: posti_sicuri_cambiati.emit())
	GameState.inventory.item_added.connect(_su_oggetto_raccolto)
	GameState.new_game_started.connect(nuova_partita)
	SaveManager.register_provider("spedizione", get_save_data, load_save_data)
	nuova_partita()


func _process(delta: float) -> void:
	if fase != Fase.ACCAMPAMENTO:
		durata_spedizione += delta


## Stato iniziale: all'accampamento, magazzino vuoto, corredo base indossato.
func nuova_partita() -> void:
	fase = Fase.ACCAMPAMENTO
	zona = &""
	magazzino.clear()
	equip.clear()
	equip_protetti.clear()
	sacco = {}
	bottino_spedizione.clear()
	durata_spedizione = 0.0
	conteggi = {"partenze": 0, "rientri": 0, "cadute": 0}
	contenitori_aperti.clear()
	nemici_a_terra.clear()
	sfortuna.clear()
	sacca_sicura.clear()
	_aggiorna_posti_sicuri()
	assicura_corredo_base()
	fase_cambiata.emit(fase)
	sacco_cambiato.emit()
	equipaggiamento_cambiato.emit(&"")


# ---------------------------------------------------------------- zone e regole

## Dati di una zona (data/zone/<id>.json), {} se non esiste.
func dati_zona(id: StringName) -> Dictionary:
	if not _zone.has(id):
		var percorso: String = "%s/%s.json" % [CARTELLA_ZONE, id]
		_zone[id] = _leggi_json(percorso) if FileAccess.file_exists(percorso) else {}
	return _zone[id]


## Una regola di data/spedizione/regole.json (es. "incarichi_attivi_massimi").
func regola(nome: String, predefinito: Variant = null) -> Variant:
	return _regole.get(nome, predefinito)


func esiste_zona(id: StringName) -> bool:
	return not dati_zona(id).is_empty()


## Rischio (1 = tranquilla, 3 = pericolosa) della zona indicata o di quella corrente: sceglie il bottino.
func rischio_zona(id: StringName = &"") -> int:
	return int(dati_zona(id if id != &"" else zona).get("rischio", 1))


## true se nella zona la caduta non fa perdere niente (tutorial, prime zone).
func morte_protetta(id: StringName = &"") -> bool:
	return bool(dati_zona(id if id != &"" else zona).get("morte_protetta", false))


func in_spedizione() -> bool:
	return fase != Fase.ACCAMPAMENTO


# ---------------------------------------------------------------- "ora puoi creare"

## Ricette che si possono creare adesso con zaino e magazzino insieme (id delle ricette).
func ricette_possibili() -> Array[StringName]:
	var possibili: Array[StringName] = []
	for ricetta: RecipeData in Crafting.available_recipes():
		if Crafting.can_craft(ricetta, zaino, magazzino):
			possibili.append(ricetta.id)
	return possibili


## Le ricette diventate possibili con il bottino di questa spedizione. Vuoto se la partenza non è
## stata vista (partita caricata a metà spedizione): meglio tacere che annunciare tutto il banco.
func _ricette_nuove() -> Array:
	if not _ricette_segnate:
		return []
	_ricette_segnate = false
	var nuove: Array = []
	for id: StringName in ricette_possibili():
		if not _ricette_alla_partenza.has(id):
			nuove.append(String(id))
	return nuove


## Banner "Ora puoi creare" dopo quello del bottino: il ritorno deve far venire voglia di andare al banco.
func _annuncia_ricette(nuove: Array) -> void:
	if nuove.is_empty():
		return
	var nomi: PackedStringArray = PackedStringArray()
	for id: String in nuove.slice(0, 3):
		var ricetta: RecipeData = Crafting.get_recipe(StringName(id))
		var oggetto: ItemData = ricetta.result_item() if ricetta != null else null
		nomi.append(oggetto.display_name if oggetto != null else id)
	var elenco: String = ", ".join(nomi)
	if nuove.size() > 3:
		elenco += " e altre %d" % (nuove.size() - 3)
	print("[gioco] ora puoi creare: %s" % ", ".join(nuove))
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia != null and interfaccia.has_method(&"avviso"):
		interfaccia.call(&"avviso", "Ora puoi creare", 6.0, "%s · vai al banco da lavoro" % elenco)


# ---------------------------------------------------------------- partenza, corno, ritorno

## Si lascia l'accampamento verso una zona. false se si è già fuori o la zona non esiste.
func parti(id_zona: StringName) -> bool:
	if fase != Fase.ACCAMPAMENTO or not esiste_zona(id_zona):
		return false
	zona = id_zona
	_riempi_contenitori_maturi()
	bottino_spedizione.clear()
	_ricette_alla_partenza = ricette_possibili()
	_ricette_segnate = true
	durata_spedizione = 0.0
	conteggi["partenze"] = int(conteggi.get("partenze", 0)) + 1
	_cambia_fase(Fase.IN_SPEDIZIONE)
	partita.emit(zona)
	print("[gioco] spedizione partita: %s" % zona)
	return true


## Il corno chiama la barca: da qui bisogna resistere finché chi gestisce l'uscita chiama completa_estrazione().
func suona_corno() -> bool:
	if fase != Fase.IN_SPEDIZIONE:
		return false
	_cambia_fase(Fase.ESTRAZIONE)
	corno_suonato.emit(zona)
	print("[gioco] corno suonato")
	return true


## Ci si è allontanati dall'uscita: si torna in spedizione, il corno si può suonare di nuovo.
func interrompi_estrazione() -> bool:
	if fase != Fase.ESTRAZIONE:
		return false
	_cambia_fase(Fase.IN_SPEDIZIONE)
	corno_interrotto.emit(zona)
	return true


## La barca è arrivata: si torna all'accampamento e i materiali vanno in magazzino.
## Ritorna il riepilogo (lo stesso del segnale `rientrata`), {} se il corno non era stato suonato.
func completa_estrazione() -> Dictionary:
	if fase != Fase.ESTRAZIONE:
		return {}
	return _rientra(true)


## Si è tornati all'accampamento camminando, senza corno: stesso deposito e stesso riepilogo.
func rientra_a_piedi() -> Dictionary:
	if fase != Fase.IN_SPEDIZIONE:
		return {}
	return _rientra(false)


## Chi gestisce l'uscita racconta a che punto è l'estrazione: l'interfaccia ascolta `estrazione_in_corso`.
func segnala_estrazione(rimasti: float, totale: float, vicino: bool = true) -> void:
	if fase == Fase.ESTRAZIONE:
		estrazione_in_corso.emit(rimasti, totale, vicino)


func _rientra(col_corno: bool) -> Dictionary:
	var riepilogo: Dictionary = {
		"zona": String(zona),
		"bottino": _elenco_ordinato(bottino_spedizione),
		"valore": _valore_elenco(bottino_spedizione),
		"durata": durata_spedizione,
		"col_corno": col_corno,
		"depositati": [],
	}
	# Il deposito è permesso solo all'accampamento: prima si cambia fase, poi si svuota lo zaino.
	fase = Fase.ACCAMPAMENTO
	riepilogo["depositati"] = deposita_bottino()
	riepilogo["ricette_nuove"] = _ricette_nuove()
	conteggi["rientri"] = int(conteggi.get("rientri", 0)) + 1
	bottino_spedizione.clear()
	fase_cambiata.emit(fase)
	rientrata.emit(riepilogo)
	_annuncia_ricette(riepilogo["ricette_nuove"])
	print("[gioco] ritorno all'accampamento con %d tipi di oggetti" % (riepilogo["bottino"] as Array).size())
	return riepilogo


## Quanto vale ciò che si perderebbe cadendo adesso (zaino e pezzi indossati non protetti).
## L'interfaccia lo mostra prima di decidere se spingersi oltre o suonare il corno.
func valore_a_rischio() -> int:
	if morte_protetta():
		return 0
	var totale: int = 0
	for slot: Dictionary in zaino.slots:
		totale += (slot["item"] as ItemData).value * int(slot["quantity"])
	for nome: StringName in equip:
		if nome != SLOT_SACCA and not equip_protetti.has(nome):
			totale += (equip[nome] as ItemData).value # il corredo base vale 0
	return totale


# ---------------------------------------------------------------- contenitori e smontaggio

## Apre un contenitore del tipo indicato (data/bottino/contenitori.json) e ritorna il contenuto
## [[id, quantità]...]. Non mette niente nello zaino: chi lo apre fa uscire gli oggetti nel mondo.
## `chiave` distingue i contenitori della zona: lo stesso non si apre due volte nella stessa spedizione.
## Il rischio è quello della zona, a meno di indicarne uno (un luogo più pericoloso della zona attorno).
func apri_contenitore(tipo: StringName, chiave: String = "", rischio: int = 0) -> Array:
	if not TabelleBottino.esiste(tipo) or (chiave != "" and contenitori_aperti.has(chiave)) or chiave_mancante(tipo) != null:
		return []
	if rischio <= 0:
		rischio = rischio_zona()
	var nome_tipo: String = String(tipo)
	var esito: Dictionary = TabelleBottino.estrai(tipo, rischio, _rng, int(sfortuna.get(nome_tipo, 0)))
	if TabelleBottino.ha_rari(tipo, rischio):
		sfortuna[nome_tipo] = 0 if esito["raro"] else int(sfortuna.get(nome_tipo, 0)) + 1
	if chiave != "":
		contenitori_aperti[chiave] = GameState.play_time
	conteggi["contenitori"] = int(conteggi.get("contenitori", 0)) + 1
	contenitore_aperto.emit(tipo, esito["oggetti"], esito["raro"])
	print("[gioco] contenitore aperto: %s (%d tipi di oggetti)" % [tipo, (esito["oggetti"] as Array).size()])
	return esito["oggetti"]


## La chiave che serve per quel tipo di contenitore e che non si ha con sé (zaino o sacca sicura), o null.
## Le chiavi non si consumano.
func chiave_mancante(tipo: StringName) -> ItemData:
	var id: StringName = TabelleBottino.chiave(tipo)
	if id == &"" or zaino.has_item(id) or sacca_sicura.has_item(id):
		return null
	return _oggetto(id)


## Bottino lasciato da un nemico sconfitto, dalla tabella col suo nome in data/bottino/nemici.json.
## Ritorna [[id, quantità]...] (anche vuoto: non tutti i nemici lasciano qualcosa).
func bottino_nemico(tabella: StringName) -> Array:
	if not TabelleBottino.esiste(tabella):
		return []
	var rischio: int = rischio_zona() if zona != &"" else 1
	var nome_tabella: String = String(tabella)
	var esito: Dictionary = TabelleBottino.estrai(tabella, rischio, _rng, int(sfortuna.get(nome_tabella, 0)))
	if TabelleBottino.ha_rari(tabella, rischio):
		sfortuna[nome_tabella] = 0 if esito["raro"] else int(sfortuna.get(nome_tabella, 0)) + 1
	return esito["oggetti"]


## Un nemico che ricompare è stato sconfitto: se la scena viene ricaricata resta a terra per `attesa` secondi.
func segna_nemico_a_terra(chiave: String) -> void:
	if not chiave.is_empty():
		nemici_a_terra[chiave] = GameState.play_time


func nemico_a_terra(chiave: String, attesa: float) -> bool:
	if not nemici_a_terra.has(chiave):
		return false
	if GameState.play_time - float(nemici_a_terra[chiave]) >= attesa:
		nemici_a_terra.erase(chiave)
		return false
	return true


func contenitore_gia_aperto(chiave: String) -> bool:
	return contenitori_aperti.has(chiave)


## Alla partenza tornano pieni solo i contenitori aperti da almeno `contenitori_secondi` di gioco (regole.json):
## uscire e rientrare dall'accampamento non riempie subito i forzieri appena svuotati.
func _riempi_contenitori_maturi() -> void:
	var attesa: float = float(regola("contenitori_secondi", 300.0))
	for chiave: String in contenitori_aperti.keys():
		if GameState.play_time - float(contenitori_aperti[chiave]) >= attesa:
			contenitori_aperti.erase(chiave)


## Rende ripetibili le estrazioni (test, o un domani il seme deciso dal server).
func imposta_seme(seme: int) -> void:
	_rng.seed = seme


## Smonta copie di un oggetto preso da `da` (lo zaino, se non indicato) nei suoi materiali (ItemData.smontaggio).
## I materiali vanno nello stesso inventario; all'accampamento ciò che non entra va in magazzino.
## In spedizione, se i materiali non entrano nello zaino non si smonta. Ritorna [[id, quantità]...], [] se non si può.
func smonta(oggetto: ItemData, quantita: int = 1, da: Inventory = null) -> Array:
	if da == null:
		da = zaino
	if oggetto == null or quantita <= 0 or oggetto.smontaggio.is_empty() or not da.has_item(oggetto.id, quantita):
		return []
	if da == magazzino and fase != Fase.ACCAMPAMENTO:
		return []
	var prima: Array = da.to_save_data()
	var bottino_prima: Dictionary = bottino_spedizione.duplicate()
	# Smontare qualcosa trovato in questa spedizione: nel riepilogo compaiono i materiali al suo posto.
	var era_bottino: bool = da == zaino and int(bottino_spedizione.get(String(oggetto.id), 0)) >= quantita
	da.remove_item(oggetto, quantita)
	var materiali: Dictionary = {}
	for id: String in oggetto.smontaggio:
		var materiale: ItemData = _oggetto(id)
		if materiale == null:
			continue
		var quanti: int = int(oggetto.smontaggio[id]) * quantita
		var avanzati: int = da.add_item(materiale, quanti)
		if avanzati > 0:
			if fase != Fase.ACCAMPAMENTO:
				# Niente posto per i materiali: si rimette tutto com'era.
				da.load_save_data(prima)
				bottino_spedizione = bottino_prima
				return []
			magazzino.add_item(materiale, avanzati)
		materiali[id] = quanti
		if not era_bottino:
			# I materiali di un oggetto portato da casa non sono bottino nuovo.
			_togli_dal_bottino(id, quanti - avanzati)
	if era_bottino:
		_togli_dal_bottino(String(oggetto.id), quantita)
	var elenco: Array = _elenco_ordinato(materiali)
	smontato.emit(oggetto, quantita, elenco)
	return elenco


# ---------------------------------------------------------------- caduta e sacco

## Il giocatore è caduto in `posizione`. Fuori dalle zone protette perde zaino e pezzi indossati,
## tranne sacca sicura e pezzi protetti: tutto finisce in un sacco recuperabile sul posto
## (un sacco precedente sparisce). In ogni caso si torna all'accampamento.
func cadi(posizione: Vector3) -> Dictionary:
	var esito: Dictionary = {"protetta": true, "perso": [], "salvato": [], "sacco": false}
	if fase == Fase.ACCAMPAMENTO:
		caduta.emit(esito)
		return esito
	conteggi["cadute"] = int(conteggi.get("cadute", 0)) + 1
	if not morte_protetta():
		esito["protetta"] = false
		var persi: Dictionary = {}
		var oggetti: Array = zaino.to_save_data()
		for voce: Array in oggetti:
			persi[voce[0]] = int(persi.get(voce[0], 0)) + int(voce[1])
		var equip_perso: Dictionary = {}
		for nome: StringName in equip.keys():
			var pezzo: ItemData = equip[nome]
			# La sacca e il corredo base non si perdono mai.
			if nome == SLOT_SACCA or equip_protetti.has(nome) or _e_corredo_base(pezzo):
				continue
			equip_perso[String(nome)] = String(pezzo.id)
			persi[String(pezzo.id)] = int(persi.get(String(pezzo.id), 0)) + 1
			equip.erase(nome)
		var salvati: Dictionary = {}
		for slot: Dictionary in sacca_sicura.slots:
			var id: String = String((slot["item"] as ItemData).id)
			salvati[id] = int(salvati.get(id, 0)) + int(slot["quantity"])
		for nome: StringName in equip_protetti:
			if equip.has(nome):
				var id: String = String((equip[nome] as ItemData).id)
				salvati[id] = int(salvati.get(id, 0)) + 1
		zaino.clear()
		esito["perso"] = _elenco_ordinato(persi)
		esito["salvato"] = _elenco_ordinato(salvati)
		if not persi.is_empty():
			sacco = {
				"zona": String(zona),
				"pos": SaveManager.vec3_to_data(posizione),
				"oggetti": oggetti,
				"equip": equip_perso,
			}
			esito["sacco"] = true
			sacco_cambiato.emit()
	bottino_spedizione.clear()
	_cambia_fase(Fase.ACCAMPAMENTO)
	assicura_corredo_base()
	equipaggiamento_cambiato.emit(&"")
	caduta.emit(esito)
	print("[gioco] caduta: persi %d tipi di oggetti, salvati %d" % [(esito["perso"] as Array).size(), (esito["salvato"] as Array).size()])
	return esito


## true se c'è un sacco da recuperare nella zona indicata (o in quella corrente).
func ha_sacco(id_zona: StringName = &"") -> bool:
	return not sacco.is_empty() and String(sacco.get("zona", "")) == String(id_zona if id_zona != &"" else zona)


func posizione_sacco() -> Vector3:
	return SaveManager.data_to_vec3(sacco.get("pos"))


## Si riprende il contenuto del sacco: i pezzi tornano addosso se lo slot è libero, il resto nello zaino.
## Ciò che non entra resta nel sacco. Ritorna { recuperati: [[id, q]...], rimasti: int }.
func recupera_sacco() -> Dictionary:
	var esito: Dictionary = {"recuperati": [], "rimasti": 0}
	if fase == Fase.ACCAMPAMENTO or not ha_sacco():
		return esito
	var recuperati: Dictionary = {}
	var da_mettere: Array = (sacco.get("oggetti", []) as Array).duplicate(true)
	var equip_sacco: Dictionary = sacco.get("equip", {})
	for nome: String in equip_sacco:
		var pezzo: ItemData = _oggetto(equip_sacco[nome])
		if pezzo == null:
			continue
		var slot: StringName = StringName(nome)
		# Il corredo base ricevuto dopo la caduta lascia il posto al pezzo ritrovato.
		if equip.has(slot) and _e_corredo_base(equip[slot]):
			equip.erase(slot)
		if not equip.has(slot):
			equip[slot] = pezzo
			recuperati[String(pezzo.id)] = int(recuperati.get(String(pezzo.id), 0)) + 1
		else:
			da_mettere.append([String(pezzo.id), 1])
	var rimasti: Array = []
	for voce: Array in da_mettere:
		var oggetto: ItemData = _oggetto(voce[0])
		if oggetto == null:
			continue
		var avanzati: int = zaino.add_item(oggetto, int(voce[1]))
		var presi: int = int(voce[1]) - avanzati
		if presi > 0:
			recuperati[voce[0]] = int(recuperati.get(voce[0], 0)) + presi
			# Non è bottino nuovo: non deve comparire nel riepilogo del ritorno.
			_togli_dal_bottino(voce[0], presi)
		if avanzati > 0:
			rimasti.append([voce[0], avanzati])
	if rimasti.is_empty():
		sacco = {}
	else:
		sacco["oggetti"] = rimasti
		sacco["equip"] = {}
	esito["recuperati"] = _elenco_ordinato(recuperati)
	esito["rimasti"] = rimasti.size()
	sacco_cambiato.emit()
	equipaggiamento_cambiato.emit(&"")
	print("[gioco] sacco recuperato: %d tipi di oggetti" % recuperati.size())
	return esito


# ---------------------------------------------------------------- magazzino

## Sposta oggetti dallo zaino al magazzino (solo all'accampamento). Ritorna quanti ne ha spostati.
func deposita(oggetto: ItemData, quantita: int = 1) -> int:
	if fase != Fase.ACCAMPAMENTO:
		return 0
	return _sposta(oggetto, quantita, zaino, magazzino)


## Sposta oggetti dal magazzino allo zaino (solo all'accampamento). Ritorna quanti ne ha spostati.
func preleva(oggetto: ItemData, quantita: int = 1) -> int:
	if fase != Fase.ACCAMPAMENTO:
		return 0
	return _sposta(oggetto, quantita, magazzino, zaino)


## Mette in magazzino il bottino dello zaino (le categorie in regole.json "deposito_automatico").
## Consumabili, chiavi e pezzi da indossare restano nello zaino. Ritorna [[id, quantità]...].
func deposita_bottino() -> Array:
	var categorie: Array = _regole.get("deposito_automatico", ["MATERIALE"])
	var spostati: Dictionary = {}
	for voce: Array in zaino.to_save_data():
		var oggetto: ItemData = _oggetto(voce[0])
		if oggetto == null or not categorie.has(ItemData.Category.keys()[oggetto.category]):
			continue
		var quanti: int = _sposta(oggetto, int(voce[1]), zaino, magazzino)
		if quanti > 0:
			spostati[voce[0]] = int(spostati.get(voce[0], 0)) + quanti
	return _elenco_ordinato(spostati)


## Quante copie di un oggetto si possiedono in tutto (zaino, sacca sicura, magazzino, addosso).
func possiede(id: StringName) -> int:
	var totale: int = zaino.count(id) + sacca_sicura.count(id) + magazzino.count(id)
	for nome: StringName in equip:
		if (equip[nome] as ItemData).id == id:
			totale += 1
	return totale


# ---------------------------------------------------------------- equipaggiamento

func pezzo_in(slot: StringName) -> ItemData:
	return equip.get(slot)


## Indossa un oggetto preso da `da` (lo zaino, se non indicato). Il pezzo che c'era torna in `da`.
func equipaggia(oggetto: ItemData, da: Inventory = null) -> bool:
	if da == null:
		da = zaino
	if oggetto == null or not SLOT_EQUIP.has(oggetto.equip_slot) or not da.has_item(oggetto.id):
		return false
	if da == magazzino and fase != Fase.ACCAMPAMENTO:
		return false
	var slot: StringName = oggetto.equip_slot
	var vecchio: ItemData = equip.get(slot)
	# Un'arma a due mani e uno scudo non stanno insieme: chi arriva manda via l'altro (se c'è posto dove metterlo).
	var incompatibile: StringName = _slot_incompatibile(oggetto)
	if incompatibile != &"" and not togli_equip(incompatibile, da):
		return false
	da.remove_item(oggetto, 1)
	if vecchio != null and not _e_corredo_base(vecchio) and da.add_item(vecchio, 1) > 0:
		# Non c'è posto per il pezzo che si toglie: si lascia tutto com'era.
		da.add_item(oggetto, 1)
		return false
	equip[slot] = oggetto
	if slot == SLOT_SACCA:
		_aggiorna_posti_sicuri()
	equipaggiamento_cambiato.emit(slot)
	return true


## Lo slot da liberare prima di indossare `oggetto`: lo scudo per un'arma a due mani, l'arma a due mani per uno scudo.
func _slot_incompatibile(oggetto: ItemData) -> StringName:
	if oggetto.equip_slot == &"arma" and oggetto.due_mani and equip.get(&"scudo") != null:
		return &"scudo"
	var arma: ItemData = equip.get(&"arma")
	if oggetto.equip_slot == &"scudo" and arma != null and arma.due_mani:
		return &"arma"
	return &""


## Toglie il pezzo indossato e lo mette in `verso` (lo zaino, se non indicato). false se non c'è posto.
func togli_equip(slot: StringName, verso: Inventory = null) -> bool:
	if verso == null:
		verso = zaino
	var pezzo: ItemData = equip.get(slot)
	if pezzo == null or (verso == magazzino and fase != Fase.ACCAMPAMENTO):
		return false
	if verso.add_item(pezzo, 1) > 0:
		return false
	equip.erase(slot)
	equip_protetti.erase(slot)
	_aggiorna_posti_sicuri()
	equipaggiamento_cambiato.emit(slot)
	assicura_corredo_base()
	return true


## Consuma di un colpo il pezzo indossato in uno slot (l'arma a ogni colpo andato a segno, scudo, elmo e
## corazza a ogni colpo subito). Il corredo base e i pezzi senza durabilità non si consumano mai.
## Ritorna true se il pezzo si è rotto: si passa a una copia uguale dello zaino, se c'è; se no lo slot resta
## vuoto, e per l'arma torna subito in mano quella del corredo base (non si resta mai a mani nude).
func consuma_equip(slot: StringName, quanto: int = 1) -> bool:
	var pezzo: ItemData = equip.get(slot)
	if pezzo == null or pezzo.durabilita <= 0 or _e_corredo_base(pezzo):
		return false
	if not GameState.consuma_durabilita(pezzo.id, quanto):
		return false
	equip.erase(slot)
	equip_protetti.erase(slot)
	var rimpiazzato: bool = zaino.has_item(pezzo.id) and zaino.remove_item(pezzo, 1)
	if rimpiazzato:
		equip[slot] = pezzo
	else:
		var base: ItemData = _oggetto((_regole.get("corredo_base", {}) as Dictionary).get(String(slot), ""))
		if base != null:
			equip[slot] = base
	_aggiorna_posti_sicuri()
	print("[gioco] equipaggiamento rotto: %s" % pezzo.display_name)
	equip_rotto.emit(slot, pezzo, rimpiazzato)
	equipaggiamento_cambiato.emit(slot)
	return true


## Un colpo subito consuma scudo, elmo e corazza indossati.
func consuma_difese() -> void:
	for slot: StringName in SLOT_DIFESA:
		consuma_equip(slot)


## All'accampamento, chi non possiede più niente da indossare in uno slot del corredo base (regole.json)
## riceve gratis il pezzo base: non si resta mai senza poter uscire. Il pezzo base non vale niente,
## non si perde cadendo e sparisce quando lo si sostituisce, quindi non si può accumulare.
func assicura_corredo_base() -> void:
	if fase != Fase.ACCAMPAMENTO:
		return
	var corredo: Dictionary = _regole.get("corredo_base", {})
	for nome: String in corredo:
		var slot: StringName = StringName(nome)
		var pezzo: ItemData = _oggetto(corredo[nome])
		if pezzo == null or equip.has(slot) or _possiede_per_slot(slot):
			continue
		equip[slot] = pezzo
		equipaggiamento_cambiato.emit(slot)


func _possiede_per_slot(slot: StringName) -> bool:
	for inventario: Inventory in [zaino, sacca_sicura, magazzino]:
		for voce: Dictionary in inventario.slots:
			if (voce["item"] as ItemData).equip_slot == slot:
				return true
	return false


# ---------------------------------------------------------------- posti sicuri

## Posti sicuri in tutto: quello di partenza più quelli della sacca indossata.
func posti_sicuri() -> int:
	var totale: int = int(_regole.get("posti_sicuri_base", 1))
	var sacca: ItemData = equip.get(SLOT_SACCA)
	if sacca != null:
		totale += sacca.posti_sicuri
	return totale


## Posti sicuri ancora liberi (ogni slot della sacca e ogni pezzo protetto ne occupa uno).
func posti_sicuri_liberi() -> int:
	return posti_sicuri() - equip_protetti.size() - sacca_sicura.slots.size()


## Protegge (o smette di proteggere) il pezzo indossato in uno slot. false se non ci sono posti liberi.
func proteggi_equip(slot: StringName, attivo: bool = true) -> bool:
	if not attivo:
		if not equip_protetti.has(slot):
			return false
		equip_protetti.erase(slot)
		_aggiorna_posti_sicuri()
		return true
	if not equip.has(slot) or slot == SLOT_SACCA or equip_protetti.has(slot) or posti_sicuri_liberi() <= 0:
		return false
	equip_protetti.append(slot)
	_aggiorna_posti_sicuri()
	return true


## Sposta oggetti dallo zaino alla sacca sicura. Ritorna quanti ne ha spostati.
func metti_al_sicuro(oggetto: ItemData, quantita: int = 1) -> int:
	return _sposta(oggetto, quantita, zaino, sacca_sicura)


## Sposta oggetti dalla sacca sicura allo zaino. Ritorna quanti ne ha spostati.
func togli_dal_sicuro(oggetto: ItemData, quantita: int = 1) -> int:
	return _sposta(oggetto, quantita, sacca_sicura, zaino)


# ---------------------------------------------------------------- salvataggio

func get_save_data() -> Dictionary:
	var indossati: Dictionary = {}
	for nome: StringName in equip:
		indossati[String(nome)] = String((equip[nome] as ItemData).id)
	var protetti: Array = []
	for nome: StringName in equip_protetti:
		protetti.append(String(nome))
	return {
		"fase": Fase.keys()[fase],
		"zona": String(zona),
		"magazzino": magazzino.to_save_data(),
		"sacca_sicura": sacca_sicura.to_save_data(),
		"equip": indossati,
		"equip_protetti": protetti,
		"sacco": sacco.duplicate(true),
		"bottino_spedizione": bottino_spedizione.duplicate(),
		"durata_spedizione": durata_spedizione,
		"conteggi": conteggi.duplicate(),
		"contenitori_aperti": contenitori_aperti.duplicate(),
		"sfortuna": sfortuna.duplicate(),
	}


func load_save_data(data: Dictionary) -> void:
	var nome_fase: String = str(data.get("fase", "ACCAMPAMENTO"))
	# L'ondata del corno non si salva: caricando si riparte in spedizione, col corno ancora da suonare.
	fase = Fase.IN_SPEDIZIONE if nome_fase != "ACCAMPAMENTO" else Fase.ACCAMPAMENTO
	zona = StringName(str(data.get("zona", "")))
	if fase != Fase.ACCAMPAMENTO and not esiste_zona(zona):
		fase = Fase.ACCAMPAMENTO
	magazzino.load_save_data(data.get("magazzino", []))
	equip.clear()
	var indossati: Dictionary = data.get("equip", {})
	for nome: String in indossati:
		var pezzo: ItemData = _oggetto(indossati[nome])
		if pezzo != null and SLOT_EQUIP.has(StringName(nome)):
			equip[StringName(nome)] = pezzo
	equip_protetti.clear()
	for nome: Variant in data.get("equip_protetti", []):
		if equip.has(StringName(str(nome))) and not equip_protetti.has(StringName(str(nome))):
			equip_protetti.append(StringName(str(nome)))
	sacca_sicura.max_slots = 0
	sacca_sicura.load_save_data(data.get("sacca_sicura", []))
	var salvato: Variant = data.get("sacco", {})
	sacco = (salvato as Dictionary).duplicate(true) if salvato is Dictionary else {}
	bottino_spedizione.clear()
	var raccolti: Dictionary = data.get("bottino_spedizione", {})
	for id: String in raccolti:
		bottino_spedizione[id] = int(raccolti[id])
	durata_spedizione = float(data.get("durata_spedizione", 0.0))
	conteggi = {"partenze": 0, "rientri": 0, "cadute": 0}
	var contati: Dictionary = data.get("conteggi", {})
	for chiave: String in contati:
		conteggi[chiave] = int(contati[chiave])
	contenitori_aperti.clear()
	nemici_a_terra.clear()
	# Fino alla 0.14 era un elenco di chiavi; ora è chiave -> momento dell'apertura (GameState.play_time).
	var aperti: Variant = data.get("contenitori_aperti", {})
	if aperti is Dictionary:
		for chiave: Variant in aperti:
			contenitori_aperti[str(chiave)] = float(aperti[chiave])
	elif aperti is Array:
		for chiave: Variant in aperti:
			contenitori_aperti[str(chiave)] = GameState.play_time
	sfortuna.clear()
	var sfortune: Dictionary = data.get("sfortuna", {})
	for tipo: String in sfortune:
		sfortuna[tipo] = int(sfortune[tipo])
	_aggiorna_posti_sicuri()
	assicura_corredo_base()
	fase_cambiata.emit(fase)
	sacco_cambiato.emit()
	equipaggiamento_cambiato.emit(&"")


# ---------------------------------------------------------------- interni

func _cambia_fase(nuova: Fase) -> void:
	if fase == nuova:
		return
	fase = nuova
	fase_cambiata.emit(fase)


## Tiene la sacca sicura grande quanto i posti rimasti; ciò che non ci sta più torna nello zaino
## (o in magazzino se lo zaino è pieno) e i pezzi protetti in eccesso smettono di esserlo.
func _aggiorna_posti_sicuri() -> void:
	if _aggiornamento_posti:
		return
	_aggiornamento_posti = true
	var totale: int = posti_sicuri()
	while equip_protetti.size() > totale:
		equip_protetti.pop_back()
	var per_la_sacca: int = totale - equip_protetti.size()
	while sacca_sicura.slots.size() > per_la_sacca:
		var ultimo: Dictionary = sacca_sicura.slots[sacca_sicura.slots.size() - 1]
		var oggetto: ItemData = ultimo["item"]
		var quanti: int = int(ultimo["quantity"])
		sacca_sicura.slots.remove_at(sacca_sicura.slots.size() - 1)
		var avanzati: int = zaino.add_item(oggetto, quanti)
		if avanzati > 0:
			magazzino.add_item(oggetto, avanzati)
	# max_slots 0 vorrebbe dire "senza limite": con zero posti la sacca resta vuota e bloccata a -1.
	sacca_sicura.max_slots = per_la_sacca if per_la_sacca > 0 else -1
	_aggiornamento_posti = false
	posti_sicuri_cambiati.emit()


func _sposta(oggetto: ItemData, quantita: int, da: Inventory, verso: Inventory) -> int:
	if oggetto == null or quantita <= 0:
		return 0
	var quanti: int = mini(quantita, da.count(oggetto.id))
	if quanti == 0:
		return 0
	da.remove_item(oggetto, quanti)
	var avanzati: int = verso.add_item(oggetto, quanti)
	if avanzati > 0:
		da.add_item(oggetto, avanzati)
	return quanti - avanzati


func _su_oggetto_raccolto(oggetto: ItemData, quantita: int) -> void:
	if fase == Fase.ACCAMPAMENTO or _aggiornamento_posti:
		return
	var id: String = String(oggetto.id)
	bottino_spedizione[id] = int(bottino_spedizione.get(id, 0)) + quantita


func _togli_dal_bottino(id: String, quantita: int) -> void:
	if not bottino_spedizione.has(id):
		return
	bottino_spedizione[id] = int(bottino_spedizione[id]) - quantita
	if int(bottino_spedizione[id]) <= 0:
		bottino_spedizione.erase(id)


func _e_corredo_base(oggetto: ItemData) -> bool:
	return oggetto != null and (_regole.get("corredo_base", {}) as Dictionary).values().has(String(oggetto.id))


func _oggetto(id: Variant) -> ItemData:
	var nome: StringName = StringName(str(id))
	return ItemDatabase.get_item(nome) if ItemDatabase.has_item(nome) else null


## Da { id: quantità } a [[id, quantità]...], dal più prezioso al meno prezioso.
func _elenco_ordinato(quantita: Dictionary) -> Array:
	var elenco: Array = []
	for id: String in quantita:
		elenco.append([id, int(quantita[id])])
	elenco.sort_custom(func(a: Array, b: Array) -> bool:
		var va: int = _valore(a[0]) * int(a[1])
		var vb: int = _valore(b[0]) * int(b[1])
		return va > vb if va != vb else String(a[0]) < String(b[0]))
	return elenco


func _valore(id: String) -> int:
	var oggetto: ItemData = _oggetto(id)
	return oggetto.value if oggetto != null else 0


func _valore_elenco(quantita: Dictionary) -> int:
	var totale: int = 0
	for id: String in quantita:
		totale += _valore(id) * int(quantita[id])
	return totale


func _leggi_json(percorso: String) -> Dictionary:
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if not letto is Dictionary:
		push_error("Spedizione: %s manca o non è un JSON valido" % percorso)
		return {}
	return letto
