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
## Flag che apre una ricetta del banco: "ricetta:<id>" (RecipeData.required_flag).
const PREFISSO_RICETTA: String = "ricetta:"
const FLAG_TUTORIAL: String = "tutorial_fatto"

## Incarichi presi: id -> lista con l'avanzamento di ogni obiettivo (per "apri" e "rientra").
var attivi: Dictionary = {}
## Incarichi già consegnati.
var completati: Array[String] = []
## Punti di reputazione: abitante -> punti.
var reputazione: Dictionary = {}

var _incarichi: Dictionary = {}
var _abitanti: Dictionary = {}
var _pronti: Dictionary = {}
## Testo dell'incarico seguito già mandato all'interfaccia.
var _testo_a_schermo: String = ""
var _seguito_in_attesa: bool = false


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
	# L'incarico seguito si rilegge a ogni cambiamento che può toccarne il testo.
	for segnale: Signal in [incarico_accettato, incarico_abbandonato, incarico_aggiornato, incarico_pronto]:
		segnale.connect(_chiedi_seguito.unbind(1))
	incarico_completato.connect(_chiedi_seguito.unbind(2))
	Spedizione.equipaggiamento_cambiato.connect(func(_slot: StringName) -> void: _controlla_pronti())
	Spedizione.equipaggiamento_cambiato.connect(_chiedi_seguito.unbind(1))
	Spedizione.magazzino.changed.connect(_chiedi_seguito)
	GameState.inventory.changed.connect(_chiedi_seguito)
	GameState.flag_changed.connect(_su_flag)


func nuova_partita() -> void:
	attivi.clear()
	completati.clear()
	reputazione.clear()
	_pronti.clear()
	_testo_a_schermo = ""
	_chiedi_seguito()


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
		elenco.append({"testo": _testo_obiettivo(obiettivo), "fatti": mini(_fatti(nome, i, obiettivo), richiesti), "richiesti": richiesti, "dove": _dove(obiettivo)})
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


# ---------------------------------------------------------------- incarico seguito

## L'incarico mostrato a schermo: il primo pronto da consegnare, altrimenti il primo in corso
## (nell'ordine del file, che è l'ordine della catena). &"" se non ce ne sono.
func seguito() -> StringName:
	var scelto: StringName = &""
	var voto: int = 0
	for id: String in _incarichi:
		if not attivi.has(id):
			continue
		# Pronto batte in corso, a parità la catena principale batte i secondari, poi l'ordine del file.
		var punti_voto: int = (2 if _obiettivi_a_posto(id) else 0) + (1 if principale(StringName(id)) else 0) + 1
		if punti_voto > voto:
			voto = punti_voto
			scelto = StringName(id)
	return scelto


## true per gli incarichi della catena principale ("principale": true nel file): si prendono da soli,
## uno alla volta, e non contano nel limite degli incarichi attivi.
func principale(id: StringName) -> bool:
	return bool(dati(id).get("principale", false))


## Il prossimo incarico della catena che si può prendere, &"" se uno è già in corso o la catena è finita.
func prossimo_principale() -> StringName:
	for id: String in _incarichi:
		if not principale(StringName(id)):
			continue
		if attivi.has(id):
			return &""
		if stato(StringName(id)) == Stato.DISPONIBILE:
			return StringName(id)
	return &""


func _secondari_attivi() -> int:
	var quanti: int = 0
	for id: String in attivi:
		if not principale(StringName(id)):
			quanti += 1
	return quanti


## Cosa fare adesso, in una riga: l'obiettivo dell'incarico seguito con il conteggio, "consegna alla bacheca"
## quando è pronto, oppure l'invito ad andare alla bacheca a prenderne uno. "" se non c'è niente da proporre.
func testo_seguito() -> String:
	var id: StringName = seguito()
	if id == &"":
		for libero: String in _incarichi:
			if stato(StringName(libero)) == Stato.DISPONIBILE:
				return "Vai alla bacheca del campo: %s ha un incarico per te" % _nome_abitante(str(_incarichi[libero].get("abitante", "")))
		return ""
	var titolo: String = str(dati(id).get("titolo", String(id)))
	if stato(id) == Stato.PRONTO:
		return "%s: consegna alla bacheca del campo" % titolo
	for voce: Dictionary in avanzamento(id):
		if int(voce["fatti"]) < int(voce["richiesti"]):
			var riga: String = "%s: %s %d/%d" % [titolo, str(voce["testo"]).replace(": ", " "), int(voce["fatti"]), int(voce["richiesti"])]
			return riga if str(voce["dove"]).is_empty() else "%s\n%s" % [riga, voce["dove"]]
	return titolo


## "Dove si trova" di un obiettivo: da dove arriva l'oggetto da portare, o cosa serve al banco per crearlo.
func _dove(obiettivo: Dictionary) -> String:
	if not (str(obiettivo.get("tipo", "")) in ["consegna", "indossa"]):
		return ""
	var dove: String = DoveSiTrova.testo(StringName(str(obiettivo.get("oggetto", ""))))
	if dove.is_empty() or dove.begins_with("Banco"):
		return dove
	return "Dove: %s" % dove


func _annuncia_consegna(incarico: Dictionary, ricompense: Dictionary) -> void:
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia == null or not interfaccia.has_method(&"avviso"):
		return
	var premi: PackedStringArray = PackedStringArray()
	for voce: Array in ricompense.get("oggetti", []):
		var premio: ItemData = ItemDatabase.get_item(StringName(str(voce[0])))
		if premio != null:
			premi.append(("%d %s" % [int(voce[1]), premio.display_name]) if int(voce[1]) > 1 else premio.display_name)
	interfaccia.call(&"avviso", "Incarico completato", 5.0, "%s%s" % [str(incarico.get("titolo", "")), (" · premio: %s" % ", ".join(premi)) if not premi.is_empty() else ""])
	var ricette: PackedStringArray = PackedStringArray()
	for id: Variant in ricompense.get("ricette", []):
		var creato: ItemData = ItemDatabase.get_item(StringName(str(id)))
		ricette.append(creato.display_name if creato != null else str(id))
	if not ricette.is_empty():
		interfaccia.call(&"avviso", "Nuova ricetta al banco" if ricette.size() == 1 else "Nuove ricette al banco", 5.0, ", ".join(ricette))


## Le ricette che l'incarico insegna ("ricette" tra le ricompense): alza il flag che la ricetta chiede
## (RecipeData.required_flag = "ricetta:<id>") e torna gli id aperti adesso.
func _apri_ricette(incarico: Dictionary) -> Array:
	var aperte: Array = []
	for id: Variant in (incarico.get("ricompense", {}) as Dictionary).get("ricette", []):
		var flag: String = PREFISSO_RICETTA + str(id)
		if not GameState.has_flag(flag):
			GameState.set_flag(flag)
			aperte.append(str(id))
	return aperte


## L'incarico che insegna la ricetta (&"" se è aperta dall'inizio): per dire al banco "si impara con …".
func insegna(ricetta: StringName) -> StringName:
	for id: String in _incarichi:
		if ((_incarichi[id].get("ricompense", {}) as Dictionary).get("ricette", []) as Array).has(String(ricetta)):
			return StringName(id)
	return &""


## Le ricette ancora chiuse, nell'ordine della catena: [{"ricetta": id, "incarico": id, "titolo": "…"}].
func ricette_da_imparare() -> Array[Dictionary]:
	var chiuse: Array[Dictionary] = []
	for id: String in _incarichi:
		if completati.has(id):
			continue
		for ricetta: Variant in (_incarichi[id].get("ricompense", {}) as Dictionary).get("ricette", []):
			chiuse.append({"ricetta": str(ricetta), "incarico": id, "titolo": str(_incarichi[id].get("titolo", id))})
	return chiuse


func _nome_abitante(abitante: String) -> String:
	return str(_abitanti.get(abitante, {}).get("nome", "qualcuno")) if abitante != "" else "qualcuno"


func _su_flag(nome: String, _valore: Variant) -> void:
	if nome == FLAG_TUTORIAL:
		_chiedi_seguito()


## Più cambiamenti nello stesso fotogramma (zaino, magazzino, segnali) diventano un solo aggiornamento,
## fatto dopo che chi ha causato il cambiamento ha finito (il tutorial chiude il suo riquadro per ultimo).
func _chiedi_seguito() -> void:
	if _seguito_in_attesa:
		return
	_seguito_in_attesa = true
	_mostra_seguito.call_deferred()


func _mostra_seguito() -> void:
	_seguito_in_attesa = false
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia == null or not interfaccia.has_method(&"mostra_obiettivo"):
		return
	# Finché c'è il tutorial il riquadro è suo.
	if not bool(GameState.get_flag(FLAG_TUTORIAL, false)):
		_testo_a_schermo = ""
		return
	# La catena principale si prende da sola: finito un incarico, il prossimo è già l'obiettivo.
	var prossimo: StringName = prossimo_principale()
	if prossimo != &"" and accetta(prossimo):
		print("[gioco] nuovo incarico principale: %s" % prossimo)
		if interfaccia.has_method(&"avviso"):
			interfaccia.call(&"avviso", "Nuovo incarico", 5.0, "%s · %s" % [str(dati(prossimo).get("titolo", "")), _nome_abitante(str(dati(prossimo).get("abitante", "")))])
	var testo: String = testo_seguito()
	if testo == _testo_a_schermo and str(interfaccia.get(&"obiettivo")) == testo:
		return
	_testo_a_schermo = testo
	interfaccia.call(&"mostra_obiettivo", testo, false)


# ---------------------------------------------------------------- comandi

## Prende un incarico. false se non è disponibile o se ce ne sono già troppi attivi.
func accetta(id: StringName) -> bool:
	if stato(id) != Stato.DISPONIBILE or (not principale(id) and _secondari_attivi() >= massimo_attivi()):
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
	GameState.clear_flag(PREFISSO_FLAG + String(id))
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
	ricompense["ricette"] = _apri_ricette(incarico)
	incarico_completato.emit(id, ricompense)
	print("[gioco] incarico consegnato: %s" % nome)
	_annuncia_consegna(incarico, ricompense)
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
	# Le ricette degli incarichi già consegnati restano aperte anche in un salvataggio di prima delle ricette a sblocco.
	for id: String in completati:
		_apri_ricette(_incarichi.get(id, {}))
	_controlla_pronti(false)
	_chiedi_seguito()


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
	if str(obiettivo.get("tipo", "")) == "indossa":
		for slot: StringName in Spedizione.equip:
			var pezzo: ItemData = Spedizione.equip[slot]
			if pezzo != null and String(pezzo.id) == str(obiettivo.get("oggetto", "")):
				return 1
		return 0
	var avanzamenti: Array = attivi.get(nome, [])
	return int(avanzamenti[indice]) if indice < avanzamenti.size() else 0


func _testo_obiettivo(obiettivo: Dictionary) -> String:
	match str(obiettivo.get("tipo", "")):
		"consegna":
			var oggetto: ItemData = ItemDatabase.get_item(StringName(str(obiettivo.get("oggetto", ""))))
			return "Porta: %s" % (oggetto.display_name if oggetto != null else str(obiettivo.get("oggetto")))
		"indossa":
			var pezzo: ItemData = ItemDatabase.get_item(StringName(str(obiettivo.get("oggetto", ""))))
			return "Crea e indossa: %s" % (pezzo.display_name if pezzo != null else str(obiettivo.get("oggetto")))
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
