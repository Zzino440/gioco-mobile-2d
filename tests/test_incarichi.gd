extends Node
## Test automatici degli incarichi e della reputazione, senza grafica.
## Uso: godot --headless --path . res://tests/test_incarichi.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const TEST_SLOT: int = 2
const ZONA: StringName = &"valle_innevata"

var _failures: int = 0
var _checks: int = 0
var _segnali: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	Incarichi.incarico_pronto.connect(func(id: StringName) -> void: _segnali.append("pronto:%s" % id))
	Incarichi.incarico_completato.connect(func(id: StringName, _r: Dictionary) -> void: _segnali.append("fatto:%s" % id))
	Incarichi.livello_raggiunto.connect(func(a: StringName, l: int, _s: Array) -> void: _segnali.append("livello:%s:%d" % [a, l]))
	_test_dati_validi()
	_test_consegna()
	_test_obiettivi_di_spedizione()
	_test_limite_e_abbandono()
	_test_reputazione()
	_test_dialoghi()
	await _test_seguito()
	_test_salvataggio()
	SaveManager.delete_save(TEST_SLOT)
	GameState.new_game()
	print("\n%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


## Segna come fatti gli incarichi della catena che vengono prima di `id`.
func _catena_fino_a(id: StringName) -> void:
	for altro: StringName in Incarichi.tutti():
		if altro == id:
			return
		if Incarichi.principale(altro) and not Incarichi.completati.has(String(altro)):
			Incarichi.completati.append(String(altro))


func _ogg(id: StringName) -> ItemData:
	return ItemDatabase.get_item(id)


func _test_dati_validi() -> void:
	print("Dati di incarichi e abitanti")
	check(Incarichi.abitanti().size() >= 2 and Incarichi.tutti().size() >= 4, "almeno 2 abitanti e 4 incarichi")
	for abitante: StringName in Incarichi.abitanti():
		var dati: Dictionary = Incarichi.dati_abitante(abitante)
		var soglie: Array = dati.get("soglie", [])
		var crescenti: bool = soglie.size() == 5 and int(soglie[0]) == 0
		for i: int in range(1, soglie.size()):
			crescenti = crescenti and int(soglie[i]) > int(soglie[i - 1])
		check(dati.has("nome") and crescenti, "%s: nome e 5 soglie di fiducia crescenti" % abitante)
	for id: StringName in Incarichi.tutti():
		var incarico: Dictionary = Incarichi.dati(id)
		var valido: bool = Incarichi.abitanti().has(StringName(str(incarico.get("abitante", "")))) and incarico.has("titolo") and incarico.has("descrizione")
		var obiettivi: Array = incarico.get("obiettivi", [])
		valido = valido and not obiettivi.is_empty()
		for obiettivo: Dictionary in obiettivi:
			var quanti: int = int(obiettivo.get("quantita", 1))
			# Niente grind: un incarico si chiude in una o due spedizioni.
			match str(obiettivo.get("tipo", "")):
				"consegna":
					valido = valido and ItemDatabase.has_item(StringName(str(obiettivo.get("oggetto", "")))) and quanti >= 1 and quanti <= 10
				"indossa":
					var pezzo: ItemData = ItemDatabase.get_item(StringName(str(obiettivo.get("oggetto", ""))))
					valido = valido and pezzo != null and pezzo.equip_slot != &"" and quanti == 1
				"apri":
					valido = valido and TabelleBottino.esiste(StringName(str(obiettivo.get("contenitore", "")))) and quanti >= 1 and quanti <= 3
				"rientra":
					valido = valido and quanti >= 1 and quanti <= 3 and (not obiettivo.has("zona") or Spedizione.esiste_zona(StringName(str(obiettivo["zona"]))))
				_:
					valido = false
		for altro: Variant in (incarico.get("richiede", {}) as Dictionary).get("incarichi", []):
			valido = valido and Incarichi.tutti().has(StringName(str(altro)))
		var premi: Dictionary = incarico.get("ricompense", {})
		valido = valido and int(premi.get("reputazione", 0)) > 0
		for voce: Array in premi.get("oggetti", []):
			valido = valido and ItemDatabase.has_item(StringName(str(voce[0]))) and int(voce[1]) > 0
		check(valido, "incarico %s valido (abitante, obiettivi brevi, ricompense esistenti)" % id)


func _test_consegna() -> void:
	print("Incarico di consegna")
	GameState.new_game()
	_segnali.clear()
	var id: StringName = &"legna_e_ferro"
	check(Incarichi.stato(id) == Incarichi.Stato.DISPONIBILE, "disponibile dall'inizio")
	check(Incarichi.stato(&"cosa_dorme_nel_sarcofago") == Incarichi.Stato.BLOCCATO, "il seguito è bloccato finché non si finisce il primo")
	check(Incarichi.consegna(id).is_empty(), "non si consegna ciò che non si è preso")
	check(Incarichi.accetta(id) and Incarichi.stato(id) == Incarichi.Stato.ATTIVO, "accettato")
	check(GameState.get_flag("incarico:legna_e_ferro") == "attivo", "flag per i dialoghi: attivo")
	check(not Incarichi.accetta(id), "non si accetta due volte")
	GameState.inventory.add_item_by_id(&"legno", 4)
	Spedizione.magazzino.add_item(_ogg(&"legno"), 3)
	var avanzamento: Array = Incarichi.avanzamento(id)
	check(avanzamento.size() == 2 and avanzamento[0]["fatti"] == 6 and avanzamento[0]["richiesti"] == 6 and avanzamento[1]["fatti"] == 0, "avanzamento: legno 6/6 (zaino + magazzino), ferro 0/4")
	check(String(avanzamento[0]["testo"]) == "Porta: Legno", "testo dell'obiettivo")
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 5)
	check(Incarichi.stato(id) == Incarichi.Stato.PRONTO and _segnali == ["pronto:legna_e_ferro"], "con il ferro è pronto, e avvisa una volta sola")
	check(GameState.get_flag("incarico:legna_e_ferro") == "pronto", "flag per i dialoghi: pronto")
	Spedizione.parti(ZONA)
	check(Incarichi.consegna(id).is_empty(), "si consegna solo all'accampamento")
	Spedizione.rientra_a_piedi()
	var ricompense: Dictionary = Incarichi.consegna(id)
	check(ricompense.get("reputazione") == 2 and ricompense.get("abitante") == "hjalda", "consegnato: 2 punti con Hjalda")
	check(Spedizione.possiede(&"legno") == 1 and Spedizione.possiede(&"ferro_grezzo") == 1, "gli oggetti richiesti sono stati ceduti (prima dallo zaino)")
	check(GameState.inventory.count(&"scudo_di_legno") == 1, "la ricompensa è nello zaino")
	check(Incarichi.stato(id) == Incarichi.Stato.FATTO and GameState.get_flag("incarico:legna_e_ferro") == "fatto", "fatto")
	check(Incarichi.livello(&"hjalda") == 2 and _segnali.has("livello:hjalda:2"), "Hjalda sale al livello 2")
	check(GameState.has_flag("ricetta:ascia_d_osso"), "il livello 2 sblocca la ricetta")
	check(not Incarichi.accetta(id), "un incarico fatto non si riprende")
	check(Incarichi.stato(&"pelli_per_l_inverno") == Incarichi.Stato.DISPONIBILE and Incarichi.prossimo_principale() == &"pelli_per_l_inverno", "ora il seguito della catena è disponibile")
	check(Incarichi.disponibili(&"hjalda").has(&"il_forziere_dello_jarl"), "e con il livello 2 anche il forziere dello jarl")


func _test_obiettivi_di_spedizione() -> void:
	print("Obiettivi di spedizione (aprire, indossare, tornare col corno)")
	GameState.new_game()
	_segnali.clear()
	_catena_fino_a(&"la_prima_corazza")
	check(Incarichi.accetta(&"la_prima_corazza") and Incarichi.avanzamento(&"la_prima_corazza")[0]["fatti"] == 0, "la prima corazza: presa, non ancora indossata")
	GameState.inventory.add_item_by_id(&"corazza_di_pelle", 1)
	check(Incarichi.stato(&"la_prima_corazza") == Incarichi.Stato.ATTIVO, "averla nello zaino non basta")
	Spedizione.equipaggia(_ogg(&"corazza_di_pelle"))
	check(Incarichi.stato(&"la_prima_corazza") == Incarichi.Stato.PRONTO and _segnali.has("pronto:la_prima_corazza"), "indossata: pronto, e avvisa")
	check(not Incarichi.consegna(&"la_prima_corazza").is_empty() and Spedizione.pezzo_in(&"corazza") == _ogg(&"corazza_di_pelle"), "consegnando la corazza resta addosso")
	check(Incarichi.accetta(&"cosa_dorme_nel_sarcofago"), "il sarcofago viene dopo la corazza")
	Spedizione.parti(ZONA)
	Spedizione.apri_contenitore(&"sacco_del_viandante")
	check(Incarichi.avanzamento(&"cosa_dorme_nel_sarcofago")[0]["fatti"] == 0, "aprire un altro tipo di contenitore non conta")
	Spedizione.apri_contenitore(&"sarcofago")
	check(Incarichi.avanzamento(&"cosa_dorme_nel_sarcofago")[0]["fatti"] == 1, "aprire il sarcofago conta")
	GameState.inventory.add_item_by_id(&"osso_di_draugr", 3)
	check(Incarichi.stato(&"cosa_dorme_nel_sarcofago") == Incarichi.Stato.PRONTO, "con le ossa è pronto")
	Spedizione.rientra_a_piedi()
	check(Incarichi.stato(&"cosa_dorme_nel_sarcofago") == Incarichi.Stato.PRONTO, "le ossa depositate in magazzino valgono ancora")
	check(not Incarichi.consegna(&"cosa_dorme_nel_sarcofago").is_empty() and Spedizione.possiede(&"osso_di_draugr") == 0, "consegna prendendo dal magazzino")
	check(Incarichi.accetta(&"il_richiamo_del_corno"), "poi l'incarico del corno")
	Spedizione.parti(ZONA)
	Spedizione.rientra_a_piedi()
	check(Incarichi.stato(&"il_richiamo_del_corno") == Incarichi.Stato.ATTIVO, "tornare a piedi non vale per l'incarico del corno")
	Spedizione.parti(ZONA)
	Spedizione.suona_corno()
	Spedizione.completa_estrazione()
	check(Incarichi.stato(&"il_richiamo_del_corno") == Incarichi.Stato.PRONTO, "tornare col corno sì")
	Incarichi.consegna(&"il_richiamo_del_corno")
	check(GameState.inventory.count(&"sacca_di_pelle") == 1, "premio: la sacca di pelle, un posto sicuro in più")


func _test_limite_e_abbandono() -> void:
	print("Limite di incarichi attivi e abbandono")
	GameState.new_game()
	_catena_fino_a(&"cosa_dorme_nel_sarcofago")
	Incarichi.reputazione["hjalda"] = 2
	check(Incarichi.massimo_attivi() == 3, "al massimo 3 incarichi secondari insieme")
	var regole: Dictionary = Spedizione.get(&"_regole")
	regole["incarichi_attivi_massimi"] = 0
	check(Incarichi.stato(&"il_forziere_dello_jarl") == Incarichi.Stato.DISPONIBILE and not Incarichi.accetta(&"il_forziere_dello_jarl"), "oltre il limite un secondario non si prende")
	check(Incarichi.accetta(&"cosa_dorme_nel_sarcofago"), "la catena principale non conta nel limite")
	regole["incarichi_attivi_massimi"] = 3
	check(Incarichi.accetta(&"il_forziere_dello_jarl") and Incarichi.in_corso().size() == 2, "con posto libero il secondario si prende")
	Spedizione.parti(ZONA)
	Spedizione.apri_contenitore(&"sarcofago")
	check(Incarichi.abbandona(&"cosa_dorme_nel_sarcofago") and Incarichi.in_corso().size() == 1, "abbandonarne uno")
	check(not GameState.has_flag("incarico:cosa_dorme_nel_sarcofago"), "il flag torna spento")
	check(Incarichi.accetta(&"cosa_dorme_nel_sarcofago") and Incarichi.avanzamento(&"cosa_dorme_nel_sarcofago")[0]["fatti"] == 0, "ripreso, riparte da zero")


func _test_reputazione() -> void:
	print("Reputazione")
	GameState.new_game()
	_segnali.clear()
	check(Incarichi.livello(&"sigrun") == 1 and Incarichi.punti_al_prossimo_livello(&"sigrun") == 2, "si parte dal livello 1, a 2 punti dal secondo")
	Incarichi.aggiungi_reputazione(&"sigrun", 6)
	check(Incarichi.livello(&"sigrun") == 3 and _segnali == ["livello:sigrun:2", "livello:sigrun:3"], "6 punti: due livelli in un colpo, uno alla volta")
	Incarichi.aggiungi_reputazione(&"sigrun", 100)
	check(Incarichi.livello(&"sigrun") == 5 and Incarichi.punti_al_prossimo_livello(&"sigrun") == 0, "il livello massimo è 5")
	Incarichi.aggiungi_reputazione(&"nessuno", 3)
	check(Incarichi.punti(&"nessuno") == 0, "un abitante sconosciuto non ha reputazione")


func _test_dialoghi() -> void:
	print("Aggancio ai dialoghi")
	GameState.new_game()
	_catena_fino_a(&"il_richiamo_del_corno")
	Incarichi.completati.erase("pelli_per_l_inverno")
	check(DialogueManager.check_condition({"not_flag": "incarico:pelli_per_l_inverno"}), "incarico non preso: il dialogo può offrirlo")
	DialogueManager.dialogue_event.emit("incarico_accetta", "pelli_per_l_inverno")
	check(Incarichi.stato(&"pelli_per_l_inverno") == Incarichi.Stato.ATTIVO, "l'azione 'incarico_accetta' di un dialogo prende l'incarico")
	check(not DialogueManager.check_condition({"flag": "incarico:pelli_per_l_inverno", "equals": "pronto"}), "non ancora pronto: niente scelta di consegna")
	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 4)
	check(DialogueManager.check_condition({"flag": "incarico:pelli_per_l_inverno", "equals": "pronto"}), "con le pelli compare la scelta di consegna")
	DialogueManager.dialogue_event.emit("incarico_consegna", "pelli_per_l_inverno")
	check(Incarichi.stato(&"pelli_per_l_inverno") == Incarichi.Stato.FATTO and GameState.inventory.count(&"bende") == 2, "'incarico_consegna' lo chiude e dà il premio")
	Incarichi.accetta(&"il_richiamo_del_corno")
	Incarichi.abbandona(&"il_richiamo_del_corno")
	check(DialogueManager.check_condition({"not_flag": "incarico:il_richiamo_del_corno"}) and not DialogueManager.check_condition({"flag": "incarico:il_richiamo_del_corno", "equals": "pronto"}), "abbandonato: il dialogo può offrirlo di nuovo")


func _test_seguito() -> void:
	print("Incarico seguito: cosa fare adesso")
	GameState.new_game()
	Spedizione.nuova_partita()
	Incarichi.nuova_partita()
	check(Incarichi.seguito() == &"" and Incarichi.testo_seguito() == "Vai alla bacheca del campo: Hjalda ha un incarico per te", "senza incarichi presi il gioco manda da chi ne ha uno (%s)" % Incarichi.testo_seguito())
	Incarichi.accetta(&"legna_e_ferro")
	check(Incarichi.seguito() == &"legna_e_ferro" and Incarichi.testo_seguito() == "Legna e ferro per la fucina: Porta Legno 0/6", "incarico preso: primo obiettivo con il conteggio (%s)" % Incarichi.testo_seguito())
	GameState.inventory.add_item_by_id(&"legno", 6)
	check(Incarichi.testo_seguito() == "Legna e ferro per la fucina: Porta Ferro grezzo 0/4", "finito un obiettivo si passa al successivo (%s)" % Incarichi.testo_seguito())
	Incarichi.reputazione["hjalda"] = 2
	Incarichi.accetta(&"il_forziere_dello_jarl")
	check(Incarichi.seguito() == &"legna_e_ferro", "con un secondario preso si segue comunque la catena")
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 4)
	check(Incarichi.testo_seguito() == "Legna e ferro per la fucina: consegna alla bacheca del campo", "incarico pronto: dice dove consegnare (%s)" % Incarichi.testo_seguito())
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	await get_tree().process_frame
	check(interfaccia == null or str(interfaccia.get(&"obiettivo")) == "", "durante il tutorial il riquadro resta del tutorial")
	GameState.set_flag("tutorial_fatto", true)
	await get_tree().process_frame
	check(interfaccia == null or str(interfaccia.get(&"obiettivo")) == "Legna e ferro per la fucina: consegna alla bacheca del campo", "finito il tutorial l'incarico seguito va a schermo")
	check(not Incarichi.consegna(&"legna_e_ferro").is_empty(), "consegna")
	await get_tree().process_frame
	check(interfaccia == null or (str(interfaccia.get(&"obiettivo")).begins_with("Pelli per l'inverno") and Incarichi.stato(&"pelli_per_l_inverno") == Incarichi.Stato.ATTIVO), "consegnato uno, il prossimo della catena si prende da solo e va a schermo (%s)" % (str(interfaccia.get(&"obiettivo")) if interfaccia != null else ""))
	GameState.new_game()
	Spedizione.nuova_partita()
	Incarichi.nuova_partita()


func _test_salvataggio() -> void:
	print("Salvataggio")
	GameState.new_game()
	_catena_fino_a(&"cosa_dorme_nel_sarcofago")
	Incarichi.aggiungi_reputazione(&"hjalda", 2)
	Incarichi.accetta(&"cosa_dorme_nel_sarcofago")
	Incarichi.accetta(&"il_forziere_dello_jarl")
	Spedizione.parti(ZONA)
	Spedizione.apri_contenitore(&"sarcofago")
	Spedizione.rientra_a_piedi()
	check(SaveManager.save_game(TEST_SLOT), "salvare")
	GameState.new_game()
	check(Incarichi.in_corso().is_empty() and Incarichi.punti(&"hjalda") == 0, "nuova partita: tutto azzerato")
	check(SaveManager.load_game(TEST_SLOT), "caricare")
	check(Incarichi.in_corso().size() == 2 and Incarichi.avanzamento(&"cosa_dorme_nel_sarcofago")[0]["fatti"] == 1, "incarichi attivi e avanzamento")
	check(Incarichi.stato(&"legna_e_ferro") == Incarichi.Stato.FATTO and Incarichi.livello(&"hjalda") == 2, "incarichi fatti e reputazione")
	var percorso: String = SaveManager.get_save_path(TEST_SLOT)
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	dati["versione_formato"] = 2
	(dati["sistemi"] as Dictionary).erase("incarichi")
	var file: FileAccess = FileAccess.open(percorso, FileAccess.WRITE)
	file.store_string(JSON.stringify(dati))
	file.close()
	check(SaveManager.load_game(TEST_SLOT) and Incarichi.in_corso().is_empty() and Incarichi.punti(&"hjalda") == 0, "un salvataggio precedente si carica senza incarichi")
