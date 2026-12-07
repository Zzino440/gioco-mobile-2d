extends Node3D
## Test automatici della raccolta, senza grafica: dati dei nodi, livelli degli attrezzi, danno e colpo
## critico, resa (critico e vene luminose), attrezzi creati che diventano livelli, ricrescita, nodo in scena.
## Uso: godot --headless --path . res://tests/test_raccolta.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const SCENA_NODO: PackedScene = preload("res://scenes/raccolta/nodo_raccolta.tscn")
const SCENE_ZONE: Array[String] = ["res://scenes/raccolta/raccolta_valle.tscn"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame # gli autoload sono pronti
	GameState.new_game()
	Raccolta.imposta_seme(42)
	_test_dati()
	_test_livelli_e_danno()
	await _test_attrezzi_creati()
	_test_resa()
	await _test_ricette()
	await _test_nodo_in_scena()
	_test_scene_zone()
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


func _test_dati() -> void:
	print("Dati dei nodi (data/raccolta/nodi.json)")
	check(Raccolta.tipi().size() >= 5, "ci sono i tipi di nodo")
	for tipo: Variant in Raccolta.tipi():
		var dati: Dictionary = Raccolta.dati_tipo(StringName(tipo))
		var attrezzo: String = str(dati.get("attrezzo", ""))
		check(not Raccolta.dati_attrezzo(StringName(attrezzo)).is_empty(), "%s: attrezzo '%s' esiste" % [tipo, attrezzo])
		check(int(dati.get("colpi", 0)) >= 1 and int(dati.get("colpi", 0)) <= 6, "%s: pochi colpi (1-6)" % tipo)
		check(int(dati.get("livello", 0)) >= 1, "%s: livello valido" % tipo)
		check(not (dati.get("resa", []) as Array).is_empty(), "%s: dà qualcosa" % tipo)
		for voce: Array in dati.get("resa", []) + (dati.get("luminosa", {}) as Dictionary).get("extra", []):
			check(ItemDatabase.get_item(StringName(voce[0])) != null, "%s: oggetto '%s' esiste in data/items" % [tipo, voce[0]])
			check(int(voce[1]) >= 1 and int(voce[2]) >= int(voce[1]), "%s: quantità di '%s' sensate" % [tipo, voce[0]])
	for attrezzo: String in ["ascia", "piccone"]:
		var oggetti: Dictionary = Raccolta.dati_attrezzo(StringName(attrezzo)).get("oggetti", {})
		for id: String in oggetti:
			check(ItemDatabase.get_item(StringName(id)) != null, "attrezzo %s: oggetto '%s' esiste" % [attrezzo, id])


func _test_livelli_e_danno() -> void:
	print("Livelli degli attrezzi e danno")
	check(Raccolta.livello(&"ascia") == 0 and Raccolta.livello(&"piccone") == 0, "si parte senza accetta e senza piccone")
	check(not Raccolta.puo_raccogliere(&"pino") and not Raccolta.puo_raccogliere(&"roccia"), "a mani nude niente alberi né rocce")
	check(Raccolta.puo_raccogliere(&"cespuglio_di_erbe") and Raccolta.puo_raccogliere(&"rami_secchi") and Raccolta.puo_raccogliere(&"sassi"), "erbe, rami secchi e sassi sì")
	check(Raccolta.attrezzo_mancante(&"roccia") == "Piccone di pietra", "la roccia chiede il piccone di pietra")
	check(Raccolta.attrezzo_mancante(&"pino") == "Accetta di pietra", "l'albero chiede l'accetta di pietra")
	check(Raccolta.danno_colpo(&"roccia", true) == 0, "senza piccone nessun danno")
	Raccolta.migliora_attrezzo(&"ascia", 1)
	Raccolta.migliora_attrezzo(&"piccone", 1)
	check(GameState.inventory.count(&"accetta_di_pietra") == 1 and GameState.inventory.count(&"piccone_di_pietra") == 1, "gli attrezzi sono oggetti veri nello zaino")
	check(Raccolta.oggetto_in_uso(&"ascia") == &"accetta_di_pietra" and Raccolta.oggetto_in_uso(&"mano") == &"", "si sa con quale oggetto si lavora")
	check(Raccolta.puo_raccogliere(&"pino") and Raccolta.puo_raccogliere(&"roccia") and Raccolta.puo_raccogliere(&"vena_di_rame") and Raccolta.puo_raccogliere(&"vena_di_ferro"), "con gli attrezzi di pietra: alberi, rocce, rame e ferro")
	check(not Raccolta.puo_raccogliere(&"pino_antico") and Raccolta.attrezzo_mancante(&"pino_antico") == "Accetta di ferro", "l'abete antico vuole l'accetta di ferro, e lo dice")
	check(not Raccolta.puo_raccogliere(&"vena_stellare") and Raccolta.attrezzo_mancante(&"vena_stellare") == "Piccone runico", "la vena stellare vuole il piccone runico")
	check(Raccolta.danno_colpo(&"pino", false) == 1 and Raccolta.danno_colpo(&"pino", true) == 2, "colpo normale 1, critico 2")
	check(Raccolta.danno_colpo(&"pino_antico", true) == 0, "senza attrezzo giusto nessun danno")
	check(Raccolta.calcola_resa(&"pino", false, false)[0][1] >= 3, "resa generosa (almeno 3 legni)")
	check(Raccolta.calcola_resa(&"rami_secchi", false, false) == [["legno", 2]] and Raccolta.calcola_resa(&"sassi", false, false) == [["pietra", 2]], "rami e sassi danno due pezzi")


func _test_attrezzi_creati() -> void:
	print("Attrezzi nello zaino: livello, usura, rottura")
	GameState.inventory.add_item_by_id(&"piccone_di_ferro")
	check(Raccolta.livello(&"piccone") == 2 and GameState.inventory.count(&"piccone_di_ferro") == 1, "il piccone di ferro alza il livello e resta nello zaino")
	check(Raccolta.oggetto_in_uso(&"piccone") == &"piccone_di_ferro", "si lavora col migliore che si ha")
	check(Raccolta.danno_colpo(&"roccia", false) == 2, "e le rocce cedono con meno colpi")
	var saliti: Array = []
	var ascolto: Callable = func(a: StringName, l: int) -> void: saliti.append([a, l])
	Raccolta.attrezzo_migliorato.connect(ascolto)
	GameState.inventory.add_item_by_id(&"piccone_di_pietra")
	check(Raccolta.livello(&"piccone") == 2 and saliti.is_empty(), "un piccone peggiore in più non cambia il livello")
	GameState.inventory.add_item_by_id(&"piccone_temprato")
	check(Raccolta.livello(&"piccone") == 3 and saliti == [[&"piccone", 3]], "uno migliore sì, e lo si annuncia una volta")
	Raccolta.attrezzo_migliorato.disconnect(ascolto)
	GameState.inventory.remove_item_by_id(&"piccone_temprato")
	GameState.inventory.remove_item_by_id(&"piccone_di_ferro")
	check(Raccolta.livello(&"piccone") == 1, "lasciati in magazzino i migliori, resta quello di pietra")
	# Usura: ogni colpo andato a segno consuma l'attrezzo in uso; a zero si rompe ed esce dallo zaino.
	var pietra: ItemData = ItemDatabase.get_item(&"piccone_di_pietra")
	check(pietra.durabilita > 0 and GameState.durabilita_rimasta(&"piccone_di_pietra") == pietra.durabilita, "il piccone di pietra nuovo ha tutta la durabilità (%d colpi)" % pietra.durabilita)
	check(GameState.durabilita_rimasta(&"legno") == -1, "i materiali non si consumano")
	check(not Raccolta.consuma_attrezzo(&"roccia") and GameState.durabilita_rimasta(&"piccone_di_pietra") == pietra.durabilita - 1, "un colpo su una roccia toglie un punto")
	check(not Raccolta.consuma_attrezzo(&"cespuglio_di_erbe") and GameState.durabilita_rimasta(&"piccone_di_pietra") == pietra.durabilita - 1, "raccogliere a mani nude non consuma niente")
	var dati: Dictionary = GameState.get_save_data()
	GameState.usura.clear()
	GameState.load_save_data(dati)
	check(GameState.durabilita_rimasta(&"piccone_di_pietra") == pietra.durabilita - 1, "l'usura va nel salvataggio")
	var rotti: Array = []
	var rotto: Callable = func(o: ItemData) -> void: rotti.append(o.id)
	Raccolta.attrezzo_rotto.connect(rotto)
	check(GameState.inventory.count(&"piccone_di_pietra") == 2, "nello zaino ci sono due picconi di pietra")
	var ruppe: bool = false
	for i: int in pietra.durabilita - 1:
		ruppe = Raccolta.consuma_attrezzo(&"roccia")
	check(ruppe and rotti == [&"piccone_di_pietra"] and GameState.inventory.count(&"piccone_di_pietra") == 1, "all'ultimo colpo si rompe ed esce dallo zaino; il secondo resta")
	check(Raccolta.livello(&"piccone") == 1 and GameState.durabilita_rimasta(&"piccone_di_pietra") == pietra.durabilita, "si continua con l'altro, che è nuovo")
	for i: int in pietra.durabilita:
		Raccolta.consuma_attrezzo(&"roccia")
	check(Raccolta.livello(&"piccone") == 0 and not Raccolta.puo_raccogliere(&"roccia") and rotti.size() == 2, "rotto anche quello si resta senza piccone")
	Raccolta.attrezzo_rotto.disconnect(rotto)
	for attrezzo: String in ["ascia", "piccone"]:
		var oggetti: Dictionary = Raccolta.dati_attrezzo(StringName(attrezzo)).get("oggetti", {})
		var prima: int = 0
		for quale: int in range(1, oggetti.size() + 1):
			var oggetto: ItemData = ItemDatabase.get_item(Raccolta.oggetto_del_livello(StringName(attrezzo), quale))
			check(oggetto != null and oggetto.durabilita > prima and oggetto.max_stack == 1, "%s livello %d: dura più del precedente e non si impila" % [attrezzo, quale])
			prima = oggetto.durabilita if oggetto != null else prima
	# Vecchi salvataggi con i livelli permanenti: diventano l'attrezzo nello zaino (un gradino più su: sotto c'è la pietra).
	GameState.new_game()
	GameState.set_flag("livello_ascia", 1)
	GameState.set_flag("livello_piccone", 2)
	Raccolta._migra_livelli_permanenti()
	check(GameState.inventory.count(&"accetta_di_ferro") == 1 and GameState.inventory.count(&"piccone_temprato") == 1 and not GameState.has_flag("livello_ascia"), "un vecchio salvataggio riceve gli attrezzi che aveva")
	GameState.new_game()
	check(Raccolta.livello(&"piccone") == 0 and Raccolta.livello(&"ascia") == 0, "nuova partita: niente attrezzi")
	GameState.give_starting_items()
	check(GameState.inventory.count(&"legno") == 0 and GameState.inventory.count(&"ferro_grezzo") == 0, "niente materiali regalati all'inizio")
	for id: StringName in [&"accetta_di_pietra", &"piccone_di_pietra"]:
		check(not Crafting.craft(Crafting.get_recipe(id), GameState.inventory), "%s: senza materiali non si crea" % id)
	# Tre mucchi di rami e tre di sassi bastano per tutti e due.
	GameState.inventory.add_item_by_id(&"legno", 6)
	GameState.inventory.add_item_by_id(&"pietra", 6)
	for id: StringName in [&"accetta_di_pietra", &"piccone_di_pietra"]:
		check(Crafting.craft(Crafting.get_recipe(id), GameState.inventory), "%s: si crea con rami e sassi" % id)
	check(Raccolta.livello(&"ascia") == 1 and Raccolta.livello(&"piccone") == 1, "creati valgono livello 1")
	GameState.new_game()


func _test_resa() -> void:
	print("Resa, critico, vene luminose, ricrescita")
	var normale: Array = Raccolta.calcola_resa(&"vena_di_rame", false, false)
	check(normale[0][0] == "rame_grezzo" and normale[0][1] >= 2 and normale[0][1] <= 3, "rame 2-3")
	var critica: Array = Raccolta.calcola_resa(&"vena_di_rame", true, false)
	check(critica[0][1] >= 3 and critica[0][1] <= 4, "il critico dà un pezzo in più")
	var luce: Array = Raccolta.calcola_resa(&"vena_di_rame", false, true)
	check(luce[0][1] >= 4, "la vena luminosa rende il doppio")
	var luminose: int = 0
	for i: int in 200:
		if Raccolta.e_luminosa(&"vena_di_rame", "prova_%d" % i):
			luminose += 1
	check(luminose > 20 and luminose < 90, "circa un quarto delle vene è luminosa (%d/200)" % luminose)
	check(Raccolta.e_luminosa(&"vena_di_rame", "x") == Raccolta.e_luminosa(&"vena_di_rame", "x"), "finché non ricresce resta uguale")
	check(not Raccolta.e_luminosa(&"pino", "prova_1"), "gli alberi non brillano")
	var resa: Array = Raccolta.raccogli(&"pino", "albero_test", false)
	check(not resa.is_empty() and Raccolta.e_esaurito("albero_test"), "raccolto e segnato")
	check(Raccolta.raccogli(&"pino", "albero_test", false).is_empty(), "non si raccoglie due volte")
	Spedizione.parti(&"valle_innevata")
	check(Raccolta.e_esaurito("albero_test"), "partendo subito dopo non ricresce (niente giri dentro e fuori dal campo)")
	Spedizione.rientra_a_piedi()
	GameState.play_time += float(Raccolta.regola("ricrescita_secondi", 240.0)) + 1.0
	Spedizione.parti(&"valle_innevata")
	check(not Raccolta.e_esaurito("albero_test"), "alla partenza dopo il tempo di ricrescita i nodi ricrescono")
	Spedizione.completa_estrazione()


func _test_ricette() -> void:
	print("Ricette degli attrezzi al banco")
	GameState.new_game()
	var attrezzi: Array[RecipeData] = Crafting.available_recipes("Attrezzi")
	var ids: Array = attrezzi.map(func(r: RecipeData) -> String: return String(r.result))
	check(ids.size() == 8 and ids[0] == "accetta_di_pietra" and ids[1] == "piccone_di_pietra", "tutti gli attrezzi sono sempre in elenco (si rompono e si rifanno), quelli di pietra per primi")
	var ricetta: RecipeData = Crafting.get_recipe(&"piccone_di_ferro")
	check(ricetta.ingredients.has(&"lingotto_di_ferro") and not ricetta.ingredients.has(&"ferro_grezzo"), "gli attrezzi di ferro vogliono i lingotti")
	GameState.inventory.add_item_by_id(&"lingotto_di_ferro", 2)
	GameState.inventory.add_item_by_id(&"legno", 2)
	check(Crafting.craft(ricetta, GameState.inventory), "il piccone di ferro si crea")
	check(Raccolta.livello(&"piccone") == 2 and GameState.inventory.count(&"piccone_di_ferro") == 1, "creato resta nello zaino e vale livello 2")
	for r: RecipeData in Crafting.all_recipes():
		if r.category == "Attrezzi":
			check(Raccolta.attrezzo_di(r.result).size() == 2, "%s: è un attrezzo di nodi.json" % r.id)
			for id: Variant in r.ingredients:
				check(ItemDatabase.get_item(StringName(str(id))) != null, "%s: ingrediente '%s' esiste" % [r.id, id])
	GameState.new_game()


func _test_nodo_in_scena() -> void:
	print("Nodo in scena")
	var nodo: NodoRaccolta = SCENA_NODO.instantiate() as NodoRaccolta
	nodo.tipo = &"pino"
	Raccolta.migliora_attrezzo(&"ascia", 1)
	add_child(nodo)
	await get_tree().process_frame
	check(nodo.is_in_group(&"interagibili") and nodo.testo_interazione == "Abbatti", "nell'Hud con 'Abbatti'")
	check(NodoRaccolta.colpito_da(get_tree(), Vector3(1.0, 0.0, 0.0), 1.7) == nodo, "il colpo davanti lo raggiunge")
	check(NodoRaccolta.colpito_da(get_tree(), Vector3(6.0, 0.0, 0.0), 1.7) == null, "lontano no")
	var raccolti: Array = []
	Raccolta.nodo_raccolto.connect(func(t: StringName, r: Array) -> void: raccolti.append([t, r]))
	var primo: Dictionary = nodo.ricevi_colpo(null)
	check(primo.danno == 1 and not primo.critico, "primo colpo: normale")
	nodo._dall_ultimo_colpo = 0.3
	var spam: Dictionary = nodo.ricevi_colpo(null)
	check(not spam.critico, "a raffica niente critico")
	nodo._dall_ultimo_colpo = 0.9
	var a_tempo: Dictionary = nodo.ricevi_colpo(null)
	check(a_tempo.critico and a_tempo.abbattuto, "a tempo: critico e abbattuto (3 colpi)")
	check(raccolti.size() == 1 and int(raccolti[0][1][0][1]) >= 4, "resa con il pezzo del critico")
	check(not nodo.attivo() and not nodo.is_in_group(&"interagibili"), "abbattuto esce dall'Hud")
	var legno_prima: int = GameState.inventory.count(&"legno")
	await get_tree().create_timer(0.6).timeout
	var mucchi: Array[Node] = find_children("*", "MucchioBottino", true, false)
	check(mucchi.size() == 1, "il legno resta a terra in un mucchio")
	check(GameState.inventory.count(&"legno") == legno_prima, "e non entra nello zaino da solo")
	if mucchi.size() == 1:
		(mucchi[0] as MucchioBottino).prendi_tutto()
		check(GameState.inventory.count(&"legno") >= legno_prima + 4, "preso il mucchio, il legno è nello zaino")
	Raccolta.ricresci_maturi()
	check(not nodo.attivo(), "partenza/ritorno subito dopo: non ricresce ancora")
	GameState.play_time += float(Raccolta.regola("ricrescita_secondi", 240.0)) + 1.0
	Raccolta.ricresci_maturi()
	check(nodo.attivo() and nodo.vita() == 3 and nodo.is_in_group(&"interagibili"), "dopo il tempo di ricrescita ricresce intero")
	var antico: NodoRaccolta = SCENA_NODO.instantiate() as NodoRaccolta
	antico.tipo = &"pino_antico"
	antico.position = Vector3(20, 0, 0)
	add_child(antico)
	await get_tree().process_frame
	check(antico.testo_interazione == "Serve: Accetta di ferro", "l'abete antico dice cosa serve")
	var usura_prima: int = GameState.durabilita_rimasta(&"accetta_di_pietra")
	var bloccato: Dictionary = antico.ricevi_colpo(null)
	check(bloccato.bloccato and antico.vita() == 4, "senza accetta di ferro non si scalfisce")
	check(GameState.durabilita_rimasta(&"accetta_di_pietra") == usura_prima, "e un colpo a vuoto non consuma l'attrezzo")
	GameState.inventory.add_item_by_id(&"accetta_di_ferro")
	check(antico.testo_interazione == "Abbatti", "con l'accetta di ferro nello zaino il testo cambia subito")
	var ferro_prima: int = GameState.durabilita_rimasta(&"accetta_di_ferro")
	antico.ricevi_colpo(null)
	check(GameState.durabilita_rimasta(&"accetta_di_ferro") == ferro_prima - 1 and GameState.durabilita_rimasta(&"accetta_di_pietra") == usura_prima, "il colpo consuma l'accetta migliore, non quella di pietra")
	var rami: NodoRaccolta = SCENA_NODO.instantiate() as NodoRaccolta
	rami.tipo = &"rami_secchi"
	rami.position = Vector3(26, 0, 0)
	add_child(rami)
	await get_tree().process_frame
	GameState.inventory.remove_item_by_id(&"accetta_di_ferro")
	GameState.inventory.remove_item_by_id(&"accetta_di_pietra")
	check(rami.testo_interazione == "Raccogli" and rami.is_in_group(&"interagibili"), "i rami secchi si raccolgono anche senza attrezzi")
	var preso: Dictionary = rami.ricevi_colpo(null)
	check(preso.abbattuto and not rami.attivo(), "basta un colpo a mani nude")
	nodo.queue_free()
	antico.queue_free()
	rami.queue_free()
	await get_tree().create_timer(1.0).timeout # i pezzi lanciati con il timer partono e il nodo è libero


func _test_scene_zone() -> void:
	print("Scene delle zone")
	for percorso: String in SCENE_ZONE:
		var scena: Node = (load(percorso) as PackedScene).instantiate()
		var quanti: int = 0
		for figlio: Node in scena.get_children():
			if figlio is NodoRaccolta:
				quanti += 1
				check(Raccolta.esiste_tipo((figlio as NodoRaccolta).tipo), "%s: tipo '%s' esiste" % [figlio.name, (figlio as NodoRaccolta).tipo])
		check(quanti >= 8, "%s: ci sono nodi da raccogliere (%d)" % [percorso.get_file(), quanti])
		scena.free()
