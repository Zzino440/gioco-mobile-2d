extends Node
## Autoload "Incarichi": gli incarichi degli abitanti dell'accampamento e la reputazione con ciascuno.
##
## Tutto è nei dati: data/incarichi/incarichi.json (cosa chiedono e cosa danno) e
## data/incarichi/abitanti.json (soglie di reputazione e cosa si sblocca a ogni livello).
## Gli incarichi sono brevi e legati a un luogo: se ne tengono pochi attivi insieme (regole.json).
##
## Obiettivi possibili:
## - { "tipo": "consegna", "oggetto": id, "quantita": n }: averne n tra zaino e magazzino; si cedono alla consegna;
## - { "tipo": "apri", "contenitore": tipo, "quantita": n }: aprire n contenitori di quel tipo;
## - { "tipo": "rientra", "quantita": n, "zona": id, "col_corno": true }: tornare da una spedizione
##   ("zona" e "col_corno" sono facoltativi).
##
## Per i dialoghi: lo stato di ogni incarico è anche nel flag "incarico:<id>" di GameState
## ("attivo", "pronto", "fatto"), e le azioni { "event": "incarico_accetta" | "incarico_consegna", "data": id }
## accettano e consegnano. Come `Spedizione`, lo stato è solo JSON e cambia solo con i comandi.

signal incarico_accettato(id: StringName)
signal incarico_abbandonato(id: StringName)
## Un obiettivo è avanzato (non emesso per le consegne: per quelle basta guardare gli inventari).
signal incarico_aggiornato(id: StringName)
## Tutti gli obiettivi sono a posto: si può consegnare all'accampamento.
signal incarico_pronto(id: StringName)
## Consegnato. ricompense = { reputazione, oggetti: [[id, q]...], abitante }
signal incarico_completato(id: StringName, ricompense: Dictionary)
signal reputazione_cambiata(abitante: StringName, punti: int, livello: int)
## Si è saliti di livello con un abitante. sblocchi = le voci di abitanti.json per quel livello.
signal livello_raggiunto(abitante: StringName, livello: int, sblocchi: Array)

enum Stato { BLOCCATO, DISPONIBILE, ATTIVO, PRONTO, FATTO }

const FILE_INCARICHI: String = "res://data/incarichi/incarichi.json"
const FILE_ABITANTI: String = "res://data/incarichi/abitanti.json"
const PREFISSO_FLAG: String = "incarico:"

## Incarichi presi: id -> lista con l'avanzamento di ogni obiettivo (per "apri" e "rientra").
var attivi: Dictionary = {}
## Incarichi già consegnati.
var completati: Array[String] = []
## Punti di reputazione: abitante -> punti.
var reputazione: Dictionary = {}

var _incarichi: Dictionary = {}
var _abitanti: Dictionary = {}
var _pronti: Dictionary = {}


func _ready() -> void:
	_incarichi = _leggi_json(FILE_INCARICHI)
	_abitanti = _leggi_json(FILE_ABITANTI)
	Spedizione.contenitore_aperto.connect(_su_contenitore_aperto)
	Spedizione.rientrata.connect(_su_rientro)
	Spedizione.magazzino.changed.connect(_controlla_pronti)
	GameState.inventory.changed.connect(_controlla_pronti)
	GameState.new_game_started.connect(nuova_partita)
	DialogueManager.dialogue_event.connect(_su_evento_dialogo)
	SaveManager.register_provider("incarichi", get_save_data, load_save_data)


func nuova_partita() -> void:
	attivi.clear()
	completati.clear()
	reputazione.clear()
	_pronti.clear()


# ---------------------------------------------------------------- lettura

func tutti() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: String in _incarichi:
		ids.append(StringName(id))
	return ids


func dati(id: StringName) -> Dictionary:
	return _incarichi.get(String(id), {})


func abitanti() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: String in _abitanti:
		ids.append(StringName(id))
	return ids


func dati_abitante(abitante: StringName) -> Dictionary:
	return _abitanti.get(String(abitante), {})


func stato(id: StringName) -> Stato:
	var nome: String = String(id)
	if completati.has(nome):
		return Stato.FATTO
	if attivi.has(nome):
		return Stato.PRONTO if _obiettivi_a_posto(nome) else Stato.ATTIVO
	return Stato.DISPONIBILE if _requisiti_a_posto(nome) else Stato.BLOCCATO


## Incarichi che si possono prendere adesso, di un abitante o di tutti.
func disponibili(abitante: StringName = &"") -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: String in _incarichi:
		if (abitante == &"" or str(_incarichi[id].get("abitante", "")) == String(abitante)) and stato(StringName(id)) == Stato.DISPONIBILE:
			ids.append(StringName(id))
	return ids


## Incarichi presi (in corso o pronti da consegnare), di un abitante o di tutti.
func in_corso(abitante: StringName = &"") -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: String in attivi:
		if abitante == &"" or str(_incarichi[id].get("abitante", "")) == String(abitante):
			ids.append(StringName(id))
	return ids


func massimo_attivi() -> int:
	return int(Spedizione.regola("incarichi_attivi_massimi", 3))


## Avanzamento di ogni obiettivo: [{ "testo": String, "fatti": int, "richiesti": int }...]
func avanzamento(id: StringName) -> Array:
	var nome: String = String(id)
	var elenco: Array = []
	var obiettivi: Array = dati(id).get("obiettivi", [])
	for i: int in obiettivi.size():
		var obiettivo: Dictionary = obiettivi[i]
		var richiesti: int = int(obiettivo.get("quantita", 1))
		elenco.append({"testo": _testo_obiettivo(obiettivo), "fatti": mini(_fatti(nome, i, obiettivo), richiesti), "richiesti": richiesti})
	return elenco


func punti(abitante: StringName) -> int:
	return int(reputazione.get(String(abitante), 0))


## Livello di fiducia con un abitante, da 1 al numero di soglie in abitanti.json (5).
func livello(abitante: StringName) -> int:
	return _livello_per(abitante, punti(abitante))


## Punti che mancano al livello successivo (0 se si è al massimo).
func punti_al_prossimo_livello(abitante: StringName) -> int:
	for soglia: Variant in dati_abitante(abitante).get("soglie", [0]):
		if int(soglia) > punti(abitante):
			return int(soglia) - punti(abitante)
	return 0


# ---------------------------------------------------------------- comandi

## Prende un incarico. false se non è disponibile o se ce ne sono già troppi attivi.
func accetta(id: StringName) -> bool:
	if stato(id) != Stato.DISPONIBILE or attivi.size() >= massimo_attivi():
		return false
	var avanzamenti: Array = []
	avanzamenti.resize((dati(id).get("obiettivi", []) as Array).size())
	avanzamenti.fill(0)
	attivi[String(id)] = avanzamenti
	GameState.set_flag(PREFISSO_FLAG + String(id), "attivo")
	incarico_accettato.emit(id)
	_controlla_pronti()
	return true


## Lascia un incarico: si potrà riprendere, ma l'avanzamento si perde.
func abbandona(id: StringName) -> bool:
	if not attivi.has(String(id)):
		return false
	attivi.erase(String(id))
	_pronti.erase(String(id))
	GameState.set_flag(PREFISSO_FLAG + String(id), false)
	incarico_abbandonato.emit(id)
	return true


## Consegna un incarico pronto, all'accampamento: toglie gli oggetti richiesti (prima dallo zaino, poi dal
## magazzino) e dà le ricompense. Ritorna { reputazione, oggetti, abitante }, {} se non si può.
func consegna(id: StringName) -> Dictionary:
	var nome: String = String(id)
	if stato(id) != Stato.PRONTO or Spedizione.fase != Spedizione.Fase.ACCAMPAMENTO:
		return {}
	var incarico: Dictionary = dati(id)
	for obiettivo: Dictionary in incarico.get("obiettivi", []):
		if str(obiettivo.get("tipo", "")) != "consegna":
			continue
		var oggetto: ItemData = ItemDatabase.get_item(StringName(str(obiettivo["oggetto"])))
		var da_togliere: int = int(obiettivo.get("quantita", 1))
		var dallo_zaino: int = mini(da_togliere, Spedizione.zaino.count(oggetto.id))
		if dallo_zaino > 0:
			Spedizione.zaino.remove_item(oggetto, dallo_zaino)
		if da_togliere - dallo_zaino > 0:
			Spedizione.magazzino.remove_item(oggetto, da_togliere - dallo_zaino)
	attivi.erase(nome)
	_pronti.erase(nome)
	completati.append(nome)
	GameState.set_flag(PREFISSO_FLAG + nome, "fatto")
	var premi: Dictionary = incarico.get("ricompense", {})
	var abitante: StringName = StringName(str(incarico.get("abitante", "")))
	var ricompense: Dictionary = {"reputazione": int(premi.get("reputazione", 0)), "oggetti": premi.get("oggetti", []), "abitante": String(abitante)}
	for voce: Array in ricompense["oggetti"]:
		var premio: ItemData = ItemDatabase.get_item(StringName(str(voce[0])))
		if premio == null:
			continue
		var avanzati: int = Spedizione.zaino.add_item(premio, int(voce[1]))
		if avanzati > 0:
			Spedizione.magazzino.add_item(premio, avanzati)
	if premi.has("flag"):
		GameState.set_flag(str(premi["flag"]))
	incarico_completato.emit(id, ricompense)
	print("[gioco] incarico consegnato: %s" % nome)
	if ricompense["reputazione"] > 0 and abitante != &"":
		aggiungi_reputazione(abitante, ricompense["reputazione"])
	_controlla_pronti()
	return ricompense


## Aggiunge punti di fiducia con un abitante e applica gli sblocchi dei livelli raggiunti.
func aggiungi_reputazione(abitante: StringName, quanti: int) -> void:
	if quanti <= 0 or not _abitanti.has(String(abitante)):
		return
	var prima: int = livello(abitante)
	reputazione[String(abitante)] = punti(abitante) + quanti
	var dopo: int = livello(abitante)
	reputazione_cambiata.emit(abitante, punti(abitante), dopo)
	for nuovo: int in range(prima + 1, dopo + 1):
		var sblocchi: Array = (dati_abitante(abitante).get("sblocchi", {}) as Dictionary).get(str(nuovo), [])
		for sblocco: Dictionary in sblocchi:
			if sblocco.has("flag"):
				GameState.set_flag(str(sblocco["flag"]))
			if sblocco.has("oggetto"):
				var dono: ItemData = ItemDatabase.get_item(StringName(str(sblocco["oggetto"])))
				if dono != null and Spedizione.zaino.add_item(dono, int(sblocco.get("quantita", 1))) > 0:
					Spedizione.magazzino.add_item(dono, int(sblocco.get("quantita", 1)))
		livello_raggiunto.emit(abitante, nuovo, sblocchi)
		print("[gioco] fiducia di %s: livello %d" % [abitante, nuovo])


# ---------------------------------------------------------------- salvataggio

func get_save_data() -> Dictionary:
	return {"attivi": attivi.duplicate(true), "completati": completati.duplicate(), "reputazione": reputazione.duplicate()}


func load_save_data(data: Dictionary) -> void:
	nuova_partita()
	var salvati: Dictionary = data.get("attivi", {})
	for id: String in salvati:
		if not _incarichi.has(id):
			continue # incarico tolto dal gioco
		var avanzamenti: Array = []
		for valore: Variant in salvati[id]:
			avanzamenti.append(int(valore))
		avanzamenti.resize((_incarichi[id].get("obiettivi", []) as Array).size())
		for i: int in avanzamenti.size():
			if avanzamenti[i] == null:
				avanzamenti[i] = 0
		attivi[id] = avanzamenti
	for id: Variant in data.get("completati", []):
		if _incarichi.has(str(id)):
			completati.append(str(id))
	var punti_salvati: Dictionary = data.get("reputazione", {})
	for abitante: String in punti_salvati:
		reputazione[abitante] = int(punti_salvati[abitante])
	_controlla_pronti(false)


# ---------------------------------------------------------------- interni

func _requisiti_a_posto(nome: String) -> bool:
	if not _incarichi.has(nome):
		return false
	var incarico: Dictionary = _incarichi[nome]
	var richiede: Dictionary = incarico.get("richiede", {})
	if livello(StringName(str(incarico.get("abitante", "")))) < int(richiede.get("reputazione", 1)):
		return false
	for altro: Variant in richiede.get("incarichi", []):
		if not completati.has(str(altro)):
			return false
	if richiede.has("flag") and not GameState.has_flag(str(richiede["flag"])):
		return false
	return true


func _obiettivi_a_posto(nome: String) -> bool:
	var obiettivi: Array = _incarichi[nome].get("obiettivi", [])
	for i: int in obiettivi.size():
		if _fatti(nome, i, obiettivi[i]) < int((obiettivi[i] as Dictionary).get("quantita", 1)):
			return false
	return true


func _fatti(nome: String, indice: int, obiettivo: Dictionary) -> int:
	if str(obiettivo.get("tipo", "")) == "consegna":
		var id: StringName = StringName(str(obiettivo.get("oggetto", "")))
		return Spedizione.zaino.count(id) + Spedizione.magazzino.count(id)
	var avanzamenti: Array = attivi.get(nome, [])
	return int(avanzamenti[indice]) if indice < avanzamenti.size() else 0


func _testo_obiettivo(obiettivo: Dictionary) -> String:
	match str(obiettivo.get("tipo", "")):
		"consegna":
			var oggetto: ItemData = ItemDatabase.get_item(StringName(str(obiettivo.get("oggetto", ""))))
			return "Porta: %s" % (oggetto.display_name if oggetto != null else str(obiettivo.get("oggetto")))
		"apri":
			return "Apri: %s" % TabelleBottino.nome(StringName(str(obiettivo.get("contenitore", ""))))
		"rientra":
			var zona: String = str(obiettivo.get("zona", ""))
			var dove: String = " da %s" % Spedizione.dati_zona(StringName(zona)).get("nome", zona) if zona != "" else ""
			return ("Torna%s suonando il corno" if bool(obiettivo.get("col_corno", false)) else "Torna%s all'accampamento") % dove
	return str(obiettivo.get("tipo", ""))


## Fa avanzare gli obiettivi di un certo tipo che superano il filtro.
func _avanza(tipo: String, filtro: Callable) -> void:
	for nome: String in attivi:
		var obiettivi: Array = _incarichi[nome].get("obiettivi", [])
		var cambiato: bool = false
		for i: int in obiettivi.size():
			var obiettivo: Dictionary = obiettivi[i]
			if str(obiettivo.get("tipo", "")) != tipo or not filtro.call(obiettivo):
				continue
			if int(attivi[nome][i]) < int(obiettivo.get("quantita", 1)):
				attivi[nome][i] = int(attivi[nome][i]) + 1
				cambiato = true
		if cambiato:
			incarico_aggiornato.emit(StringName(nome))
	_controlla_pronti()


func _su_contenitore_aperto(tipo: StringName, _contenuto: Array, _raro: bool) -> void:
	_avanza("apri", func(obiettivo: Dictionary) -> bool: return str(obiettivo.get("contenitore", "")) == String(tipo))


func _su_rientro(riepilogo: Dictionary) -> void:
	_avanza("rientra", func(obiettivo: Dictionary) -> bool:
		if obiettivo.has("zona") and str(obiettivo["zona"]) != str(riepilogo.get("zona", "")):
			return false
		return not bool(obiettivo.get("col_corno", false)) or bool(riepilogo.get("col_corno", false)))


## Aggiorna i flag "pronto"/"attivo" e avvisa quando un incarico diventa consegnabile.
func _controlla_pronti(avvisa: bool = true) -> void:
	for nome: String in attivi:
		var pronto: bool = _obiettivi_a_posto(nome)
		GameState.set_flag(PREFISSO_FLAG + nome, "pronto" if pronto else "attivo")
		if pronto and not _pronti.has(nome):
			_pronti[nome] = true
			if avvisa:
				incarico_pronto.emit(StringName(nome))
		elif not pronto:
			_pronti.erase(nome)


func _su_evento_dialogo(evento: String, dati_evento: Variant) -> void:
	match evento:
		"incarico_accetta":
			accetta(StringName(str(dati_evento)))
		"incarico_consegna":
			consegna(StringName(str(dati_evento)))


func _livello_per(abitante: StringName, quanti: int) -> int:
	var raggiunto: int = 0
	for soglia: Variant in dati_abitante(abitante).get("soglie", [0]):
		if quanti >= int(soglia):
			raggiunto += 1
	return maxi(raggiunto, 1)


func _leggi_json(percorso: String) -> Dictionary:
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if not letto is Dictionary:
		push_error("Incarichi: %s manca o non è un JSON valido" % percorso)
		return {}
	return letto
