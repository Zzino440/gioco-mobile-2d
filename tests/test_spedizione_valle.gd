extends Node
## Test automatici della spedizione nella valle vera, senza grafica: partenza lasciando l'accampamento,
## contenitori, corno con ondata e ritorno, ritorno a piedi, caduta con sacco da recuperare.
## Uso: godot --headless --path . res://tests/test_spedizione_valle.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	Spedizione.imposta_seme(11)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _attendi(0.3)
	var giocatore: Player = get_tree().get_first_node_in_group(&"player") as Player
	var zona: SpedizioneZona = main.get_node("SpedizioneValle") as SpedizioneZona
	check(giocatore != null and zona != null, "valle caricata con giocatore e nodo della spedizione")
	# Via i nemici della valle: qui si prova il ciclo, non il combattimento.
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		nemico.queue_free()
	await _attendi(0.1)

	await _test_partenza_e_contenitore(giocatore, zona)
	await _test_corno(giocatore, zona)
	await _test_ritorno_a_piedi(giocatore, zona)
	await _test_segreti_e_seconda_uscita(giocatore, zona)
	await _test_caduta_e_sacco(giocatore, zona)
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


## Preme "Prendi tutto" nella schermata di loot, se è aperta. Ritorna true se era aperta.
func _prendi_tutto() -> bool:
	var schermata: SchermataBottino = get_tree().get_first_node_in_group(MucchioBottino.GRUPPO_UI) as SchermataBottino
	if schermata == null or not schermata.aperta():
		return false
	schermata._su_prendi_tutto()
	return true


func _attendi(secondi: float) -> void:
	await get_tree().create_timer(secondi, true, false, true).timeout


func _vicino_a(g: Player, nodo: Node3D, scarto: Vector3 = Vector3(1.2, 0, 0.6)) -> void:
	g.global_position = nodo.global_position + scarto
	await _attendi(0.15)


func _test_partenza_e_contenitore(g: Player, zona: SpedizioneZona) -> void:
	print("Partenza e contenitori")
	var sacco: ContenitoreBottino = zona.get_node("SaccoOvest") as ContenitoreBottino
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "si comincia all'accampamento")
	check(not sacco.is_in_group(Interagibile.GRUPPO), "dall'accampamento i contenitori non sono attivi")
	check(Interagibile.piu_vicino(get_tree(), g.global_position) == null, "al centro dell'accampamento non c'è niente con cui interagire")
	# Ogni punto della spedizione si deve poter raggiungere: non nel lago e non fuori dalla valle.
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	for nodo: Node in zona.get_children():
		var punto: Node3D = nodo as Node3D
		if punto == null:
			continue
		var asciutto: bool = terreno._profondita_lago(punto.global_position.x, punto.global_position.z) < 0.05
		var dentro: bool = terreno.distanza_dal_bordo(punto.global_position.x, punto.global_position.z) < -1.0
		var libero: bool = true
		for altro: Node in get_tree().get_nodes_in_group(Interagibile.GRUPPO) + get_tree().get_nodes_in_group(&"raccolta"):
			if altro is Node3D and altro != punto and not zona.is_ancestor_of(altro) and (altro as Node3D).global_position.distance_to(punto.global_position) < 2.5:
				libero = false
		check(asciutto and dentro and libero, "%s è raggiungibile (non nel lago, dentro la valle, non addosso ad altro)" % punto.name)
	# Bacheca degli incarichi: si prendono e si consegnano all'accampamento.
	var bacheca: BachecaIncarichi = get_tree().root.find_child("BachecaIncarichi", true, false) as BachecaIncarichi
	var schermata: SchermataIncarichi = get_tree().get_first_node_in_group(BachecaIncarichi.GRUPPO_UI) as SchermataIncarichi
	check(bacheca != null and schermata != null and bacheca.testo_interazione == "Incarichi", "all'accampamento c'è la bacheca degli incarichi")
	if bacheca != null and schermata != null:
		check(bacheca._segno.visible, "la bacheca segnala che ci sono incarichi nuovi")
		bacheca.interagisci(g)
		check(schermata.aperta() and get_tree().paused and schermata._primo_pulsante != null, "la bacheca apre la schermata degli incarichi (gioco in pausa)")
		schermata._primo_pulsante.pressed.emit()
		check(Incarichi.in_corso().size() == 1, "dal primo pulsante si accetta un incarico")
		var preso: StringName = Incarichi.in_corso()[0]
		for obiettivo: Dictionary in Incarichi.dati(preso).get("obiettivi", []):
			if str(obiettivo.get("tipo", "")) == "consegna":
				GameState.inventory.add_item(ItemDatabase.get_item(StringName(str(obiettivo["oggetto"]))), int(obiettivo.get("quantita", 1)))
		schermata._aggiorna()
		if Incarichi.stato(preso) == Incarichi.Stato.PRONTO:
			schermata._primo_pulsante.pressed.emit()
			check(Incarichi.stato(preso) == Incarichi.Stato.FATTO, "con gli oggetti nello zaino lo si consegna dalla schermata")
		else:
			check(Incarichi.abbandona(preso), "un incarico che chiede altro si può lasciare")
		schermata.chiudi()
		check(not schermata.aperta() and not get_tree().paused, "chiusa la schermata il gioco riprende")
		for id: StringName in Incarichi.in_corso():
			Incarichi.abbandona(id)
		for oggetto: StringName in [&"legno", &"ferro_grezzo", &"scudo_di_legno"]:
			GameState.inventory.remove_item_by_id(oggetto, GameState.inventory.count(oggetto))
	await _vicino_a(g, sacco)
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == &"valle_innevata", "lasciare l'accampamento fa partire la spedizione")
	check(absf(sacco.global_position.y - get_tree().get_first_node_in_group(&"terreno").altezza_in(sacco.global_position)) < 0.01, "il contenitore poggia sul terreno")
	var vicino: Interagibile = Interagibile.piu_vicino(get_tree(), g.global_position)
	check(vicino == sacco and vicino.testo_interazione == "Apri", "vicino al sacco si può interagire: 'Apri'")
	vicino.interagisci(g)
	await _attendi(0.1)
	check(get_tree().get_nodes_in_group(Interagibile.GRUPPO).find(sacco) == -1, "aperto, il sacco non è più interagibile")
	check(GameState.inventory.count(&"legno") == 0, "mentre si fruga non si ha ancora niente")
	await _attendi(0.7) # il tempo di frugare
	check(GameState.inventory.count(&"legno") == 0 and get_tree().paused, "si apre la schermata di loot (gioco in pausa), niente entra da solo")
	check(_prendi_tutto() and not get_tree().paused, "'Prendi tutto' svuota il sacco e chiude la schermata")
	check(GameState.inventory.count(&"legno") >= 2, "finito di frugare il contenuto è nello zaino (legno garantito)")
	check(int(Spedizione.bottino_spedizione.get("legno", 0)) >= 2, "e contano come bottino della spedizione")
	sacco.interagisci(g)
	await _attendi(0.1)
	check(get_tree().get_nodes_in_group(MucchioBottino.GRUPPO_MUCCHI).is_empty(), "un contenitore aperto non dà altro")
	# Contenitori diversi si riconoscono, e lo scrigno runico vuole la chiave.
	# Scrigno e sarcofago stanno nella Pietraia: qui se ne mettono due di prova.
	var scena_contenitore: PackedScene = load("res://scenes/spedizione/contenitore_bottino.tscn") as PackedScene
	for dati: Array in [["ScrignoRunico", &"scrigno_runico", Vector3(-25.5, 0, -9)], ["Sarcofago", &"sarcofago", Vector3(-22, 0, -12)]]:
		var prova: ContenitoreBottino = scena_contenitore.instantiate() as ContenitoreBottino
		prova.name = dati[0]
		prova.tipo = dati[1]
		prova.rischio = 2
		prova.position = dati[2]
		zona.add_child(prova)
	await _attendi(0.1)
	var scrigno: ContenitoreBottino = zona.get_node("ScrignoRunico") as ContenitoreBottino
	var cassa: ContenitoreBottino = zona.get_node("CassaNord") as ContenitoreBottino
	var corpo_scrigno: BoxMesh = (scrigno.get_node("Modello/Corpo") as MeshInstance3D).mesh as BoxMesh
	var corpo_sarcofago: BoxMesh = (zona.get_node("Sarcofago/Modello/Corpo") as MeshInstance3D).mesh as BoxMesh
	check(corpo_scrigno.size != corpo_sarcofago.size and (corpo_scrigno.material as StandardMaterial3D).albedo_color != (corpo_sarcofago.material as StandardMaterial3D).albedo_color, "sarcofago e scrigno hanno forma e colore diversi")
	check(cassa.get_node_or_null("Modello/Corpo") == null and cassa.get_node("Modello").get_child_count() == 1, "la cassa di legno usa il modello vero")
	check((scrigno.get_node("Bagliore") as Node3D).scale.y > (cassa.get_node("Bagliore") as Node3D).scale.y, "lo scrigno ha una luce più alta della cassa")
	GameState.inventory.remove_item_by_id(&"chiave_della_cripta", GameState.inventory.count(&"chiave_della_cripta"))
	check(scrigno.testo_interazione.begins_with("Serve:"), "senza chiave lo scrigno dice cosa serve")
	scrigno.interagisci(g)
	check(not Spedizione.contenitore_gia_aperto(str(scrigno.get_path())), "senza chiave lo scrigno resta chiuso")
	GameState.inventory.add_item(ItemDatabase.get_item(&"chiave_della_cripta"), 1)
	check(scrigno.testo_interazione == "Apri", "con la chiave nello zaino si può aprire")
	scrigno.interagisci(g)
	check(Spedizione.contenitore_gia_aperto(str(scrigno.get_path())) and GameState.inventory.count(&"chiave_della_cripta") == 1, "lo scrigno si apre e la chiave non si consuma")
	await _attendi(1.2)
	_prendi_tutto()
	# Mucchio a terra: zaino pieno, unione di mucchi vicini.
	var mucchio: MucchioBottino = MucchioBottino.crea(zona, g.global_position + Vector3(1, 0, 0), [["legno", 2], ["ascia_runica", 1]], "Prova")
	var stesso: MucchioBottino = MucchioBottino.crea(zona, g.global_position + Vector3(1.5, 0, 0), [["legno", 3]], "Prova")
	check(mucchio != null and stesso == mucchio and int(mucchio.contenuto[0][1]) == 5, "due mucchi vicini diventano uno solo")
	check(mucchio.rarita_massima() == ItemData.Rarita.RARO, "il mucchio prende la rarità dell'oggetto più raro")
	var legno_prima: int = GameState.inventory.count(&"legno")
	check(mucchio.prendi(0) == 5 and GameState.inventory.count(&"legno") == legno_prima + 5 and mucchio.contenuto.size() == 1, "si può prendere una riga sola")
	check(MucchioBottino.crea(zona, g.global_position, [], "Vuoto") == null, "senza oggetti non nasce nessun mucchio")
	mucchio.prendi_tutto()
	await get_tree().process_frame
	check(not is_instance_valid(mucchio) or mucchio.is_queued_for_deletion(), "svuotato, il mucchio sparisce")


func _test_corno(g: Player, zona: SpedizioneZona) -> void:
	print("Corno, ondata e ritorno")
	var pietra: PuntoEstrazione = zona.get_node("PietraDelCorno") as PuntoEstrazione
	pietra.durata_resistenza = 1.0
	pietra.tolleranza_fuori = 0.4
	await _vicino_a(g, pietra)
	var vicino: Interagibile = Interagibile.piu_vicino(get_tree(), g.global_position)
	check(vicino == pietra and vicino.testo_interazione == "Suona il corno", "alla pietra si può suonare il corno")
	var legno: int = GameState.inventory.count(&"legno")
	pietra.interagisci(g)
	await _attendi(0.2)
	check(Spedizione.fase == Spedizione.Fase.ESTRAZIONE, "corno suonato: estrazione in corso")
	check(get_tree().get_nodes_in_group(&"enemies").size() == pietra.nemici_ondata, "arriva l'ondata (%d nemici)" % pietra.nemici_ondata)
	check(not pietra.is_in_group(Interagibile.GRUPPO), "durante l'estrazione il corno non si risuona")
	# Allontanarsi troppo interrompe l'estrazione e manda via l'ondata.
	g.global_position = pietra.global_position + Vector3(pietra.raggio_resistenza + 4.0, 0, 0)
	await _attendi(0.8)
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE, "allontanandosi l'estrazione si interrompe")
	check(get_tree().get_nodes_in_group(&"enemies").is_empty(), "e l'ondata se ne va")
	await _vicino_a(g, pietra)
	g.rendi_invulnerabile(5.0)
	pietra.interagisci(g)
	await _attendi(1.6)
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "resistito: si torna all'accampamento")
	check(g.global_position.length() < zona.raggio_campo, "il giocatore è di nuovo al campo")
	check(get_tree().get_nodes_in_group(&"enemies").is_empty(), "l'ondata è sparita")
	check(Spedizione.magazzino.count(&"legno") == legno and GameState.inventory.count(&"legno") == 0, "il legno è passato in magazzino")
	await _attendi(0.3)
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "e non si riparte da soli")


func _test_ritorno_a_piedi(g: Player, zona: SpedizioneZona) -> void:
	print("Ritorno a piedi")
	var sacco: ContenitoreBottino = zona.get_node("SaccoOvest") as ContenitoreBottino
	# I contenitori si riempiono col tempo, non a ogni partenza.
	GameState.play_time += float(Spedizione.regola("contenitori_secondi", 300.0)) + 1.0
	await _vicino_a(g, sacco)
	check(Spedizione.in_spedizione() and sacco.is_in_group(Interagibile.GRUPPO), "nuova spedizione: il sacco è di nuovo pieno")
	var in_magazzino: int = Spedizione.magazzino.count(&"ferro_grezzo")
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 2)
	g.global_position = zona.centro_campo + Vector3(2, 0, 2)
	await _attendi(0.2)
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "rientrare nell'accampamento conclude la spedizione")
	check(Spedizione.magazzino.count(&"ferro_grezzo") == in_magazzino + 2, "e deposita i materiali")


func _test_segreti_e_seconda_uscita(g: Player, zona: SpedizioneZona) -> void:
	print("Segreti e seconda uscita")
	var segreti: Array[Node] = get_tree().get_nodes_in_group(Segreto.GRUPPO)
	check(segreti.size() == 1 and Segreto.conta(get_tree()) == Vector2i(0, 1), "nella valle c'è un segreto, non ancora trovato")
	var chiavi: Dictionary = {}
	for nodo: Node in segreti:
		var s: Segreto = nodo as Segreto
		chiavi[s.chiave()] = true
		var lontano: bool = Vector2(s.global_position.x - zona.centro_campo.x, s.global_position.z - zona.centro_campo.z).length() > 20.0
		var esistono: bool = not s.oggetti.is_empty()
		for voce: Array in s.oggetti:
			esistono = esistono and ItemDatabase.get_item(StringName(str(voce[0]))) != null and int(voce[1]) > 0
		check(s.id != &"" and lontano and esistono, "%s: ha un nome unico, è lontano dal campo e il bottino esiste" % s.name)
	check(chiavi.size() == segreti.size(), "ogni segreto ha il suo flag")
	var elencati: Array = Spedizione.dati_zona(zona.zona).get("segreti", [])
	var in_scena: Array = []
	for nodo: Node in segreti:
		in_scena.append(String((nodo as Segreto).id))
	elencati.sort()
	in_scena.sort()
	check(elencati == in_scena and Mondo.segreti(zona.zona) == Vector2i(0, 1), "i segreti della scena sono quelli elencati nei dati della zona (per la mappa del mondo)")
	var segreto: Segreto = zona.get_node("SegretoDelLago") as Segreto
	var mucchi_prima: int = get_tree().get_nodes_in_group(MucchioBottino.GRUPPO_MUCCHI).size()
	g.global_position = segreto.global_position + Vector3(segreto.raggio + 3.0, 0, 0)
	await _attendi(0.2)
	check(Spedizione.in_spedizione() and segreto.stato() == 0 and get_tree().get_nodes_in_group(MucchioBottino.GRUPPO_MUCCHI).size() == mucchi_prima, "da qualche metro il segreto non si scopre")
	var pelli: int = GameState.inventory.count(&"pelle_di_lupo")
	await _vicino_a(g, segreto, Vector3(-1.5, 0, 0))
	check(segreto.stato() == Segreto.TROVATO and Segreto.conta(get_tree()) == Vector2i(1, 1), "arrivandoci vicino lo si scopre (1 di 1)")
	check(is_instance_valid(segreto._mucchio) and segreto._mucchio.nome == segreto.nome and GameState.inventory.count(&"pelle_di_lupo") == pelli, "compare un mucchio da saccheggiare, niente entra nello zaino da solo")
	# Bottino lasciato a terra e partita ricaricata: il mucchio torna, senza contare due volte.
	segreto._mucchio.free()
	await _attendi(0.2)
	check(is_instance_valid(segreto._mucchio) and Segreto.conta(get_tree()) == Vector2i(1, 1), "se il bottino non è stato preso lo si ritrova")
	segreto._mucchio.prendi_tutto()
	await _attendi(0.2)
	check(segreto.stato() == Segreto.PRESO and GameState.inventory.count(&"pelle_di_lupo") == pelli + 2, "preso il bottino il segreto è chiuso")
	g.global_position = segreto.global_position + Vector3(8, 0, 0)
	await _attendi(0.1)
	await _vicino_a(g, segreto, Vector3(-1.5, 0, 0))
	check(not is_instance_valid(segreto._mucchio) or segreto._mucchio.is_queued_for_deletion(), "tornandoci non dà altro")
	# Seconda pietra del corno, a ovest: funziona come la prima.
	var pietra: PuntoEstrazione = zona.get_node("PietraDelCornoOvest") as PuntoEstrazione
	var prima: PuntoEstrazione = zona.get_node("PietraDelCorno") as PuntoEstrazione
	check(pietra.global_position.x < -15.0 and prima.global_position.x > 15.0, "le due uscite sono ai lati opposti della valle")
	pietra.durata_resistenza = 1.0
	await _vicino_a(g, pietra)
	check(Interagibile.piu_vicino(get_tree(), g.global_position) == pietra, "alla pietra a ovest si può suonare il corno")
	g.rendi_invulnerabile(5.0)
	pietra.interagisci(g)
	await _attendi(1.6)
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO and g.global_position.length() < zona.raggio_campo, "anche da ovest si torna all'accampamento")
	check(get_tree().get_nodes_in_group(&"enemies").is_empty(), "e l'ondata se ne va")
	GameState.inventory.remove_item_by_id(&"pelle_di_lupo", GameState.inventory.count(&"pelle_di_lupo"))
	await _attendi(0.3)


func _test_caduta_e_sacco(g: Player, zona: SpedizioneZona) -> void:
	print("Caduta e sacco a terra")
	# Nella valle (protetta) non si perde niente.
	var contenitore: Node3D = zona.get_node("SaccoEst") as Node3D
	await _vicino_a(g, contenitore, Vector3(3, 0, 0))
	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 2)
	g.rendi_invulnerabile(0.0)
	await _attendi(3.2) # finisce la protezione del ritorno
	g.take_damage(9999, g.global_position + Vector3.FORWARD)
	await _attendi(0.2)
	check(g.is_morto() and Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "caduto: la spedizione finisce")
	check(GameState.inventory.count(&"pelle_di_lupo") == 2 and Spedizione.sacco.is_empty(), "zona protetta: niente perso, nessun sacco")
	g.rinasci()
	await _attendi(0.2)
	# Fuori dalle zone protette resta il sacco dove si è caduti.
	zona.zona = &"gola_di_frassino"
	await _vicino_a(g, contenitore, Vector3(3, 0, 0))
	check(Spedizione.zona == &"gola_di_frassino" and Spedizione.in_spedizione(), "spedizione in una zona non protetta")
	var punto_caduta: Vector3 = g.global_position
	await _attendi(3.2)
	g.take_damage(9999, g.global_position + Vector3.FORWARD)
	await _attendi(0.2)
	check(GameState.inventory.slots.is_empty() and Spedizione.ha_sacco(&"gola_di_frassino"), "zaino perso, sacco nato")
	var sacco: SaccoCaduto = null
	for nodo: Node in zona.get_children():
		if nodo is SaccoCaduto:
			sacco = nodo as SaccoCaduto
	check(sacco != null and sacco.global_position.distance_to(punto_caduta) < 1.5, "il sacco è a terra dove si è caduti")
	check(sacco != null and not sacco.is_in_group(Interagibile.GRUPPO), "dall'accampamento non si può prendere")
	g.rinasci()
	await _attendi(0.2)
	check(g.global_position.length() < zona.raggio_campo, "si riparte dall'accampamento")
	await _vicino_a(g, sacco, Vector3(0.8, 0, 0))
	var vicino: Interagibile = Interagibile.piu_vicino(get_tree(), g.global_position)
	check(vicino == sacco and vicino.testo_interazione == "Riprendi il sacco", "tornando sul posto si può riprendere il sacco")
	vicino.interagisci(g)
	await _attendi(0.2)
	check(GameState.inventory.count(&"pelle_di_lupo") == 2, "le pelli tornano nello zaino")
	check(not is_instance_valid(sacco) or sacco.is_queued_for_deletion(), "il sacco sparisce")
