extends Node
## Test automatici del ciclo della spedizione, senza grafica: partenza, corno, ritorno con deposito,
## caduta con posti sicuri e sacco da recuperare, equipaggiamento, corredo base, tabelle di bottino,
## contenitori, smontaggio e salvataggio.
## Uso: godot --headless --path . res://tests/test_spedizione.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const TEST_SLOT: int = 2
const ZONA_SICURA: StringName = &"valle_innevata"
const ZONA_VERA: StringName = &"gola_di_frassino"

var _failures: int = 0
var _checks: int = 0
var _segnali: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame # gli autoload sono pronti
	Spedizione.partita.connect(func(_z: StringName) -> void: _segnali.append("partita"))
	Spedizione.corno_suonato.connect(func(_z: StringName) -> void: _segnali.append("corno"))
	Spedizione.rientrata.connect(func(_r: Dictionary) -> void: _segnali.append("rientrata"))
	Spedizione.caduta.connect(func(_e: Dictionary) -> void: _segnali.append("caduta"))
	_test_zone_valide()
	_test_mondo()
	_test_partenza_e_ritorno()
	_test_magazzino()
	_test_equipaggiamento()
	_test_usura_equipaggiamento()
	_test_posti_sicuri()
	_test_caduta_e_sacco()
	_test_caduta_protetta()
	_test_tabelle_bottino()
	_test_contenitori()
	_test_smontaggio()
	_test_salvataggio()
	_test_ricette_nuove()
	_test_generatore_zone()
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


func _ogg(id: StringName) -> ItemData:
	return ItemDatabase.get_item(id)


func _test_mondo() -> void:
	print("Mappa del mondo: zone, schede e sblocchi")
	GameState.new_game()
	var zone: Array[StringName] = Mondo.zone()
	check(zone.size() >= 2 and zone[0] == ZONA_SICURA and zone.has(ZONA_VERA), "la mappa elenca le zone, la valle per prima")
	var posti: Dictionary = {}
	for id: StringName in zone:
		var scheda: Dictionary = Mondo.scheda(id)
		var dati: Dictionary = Spedizione.dati_zona(id)
		check(Spedizione.esiste_zona(id) and not str(scheda["descrizione"]).is_empty() and not str(scheda["consigliato"]).is_empty(), "zona %s: esiste, ha descrizione ed equipaggiamento consigliato" % id)
		check((scheda["materiali"] as Array).size() == (dati.get("materiali", []) as Array).size() and not (scheda["materiali"] as Array).is_empty(), "zona %s: i materiali indicati sono oggetti veri" % id)
		var punto: Vector2 = scheda["mappa"]
		check(punto.x > 0.05 and punto.x < 0.95 and punto.y > 0.05 and punto.y < 0.95 and not posti.has(punto), "zona %s: ha un posto suo sulla mappa" % id)
		posti[punto] = true
		check(scheda["colore"] == Mondo.COLORI[int(dati["rischio"])] and scheda["protetta"] == Spedizione.morte_protetta(id), "zona %s: colore e protezione seguono i dati" % id)
		var sblocco: Dictionary = dati.get("sblocco", {})
		check(not sblocco.has("incarico") or not Incarichi.dati(StringName(str(sblocco["incarico"]))).is_empty(), "zona %s: l'incarico che la apre esiste" % id)
		check(sblocco.is_empty() or not str(dati.get("come_sbloccare", "")).is_empty(), "zona %s: se è chiusa dice come aprirla" % id)
		check(str(dati.get("scena", "")).is_empty() or ResourceLoader.exists(str(dati["scena"])), "zona %s: la scena indicata esiste" % id)
	check(Mondo.scheda(&"zona_inventata").is_empty() and not Mondo.sbloccata(&"zona_inventata"), "una zona che non esiste non ha scheda e non è aperta")
	var valle: Dictionary = Mondo.scheda(ZONA_SICURA)
	check(valle["sbloccata"] and valle["giocabile"] and valle["colore"] == "verde" and str(valle["come_sbloccare"]).is_empty(), "la valle è verde, aperta e giocabile dall'inizio")
	check(valle["segreti_totali"] == 2 and valle["segreti_trovati"] == 0, "la valle ha due segreti, nessuno trovato")
	GameState.set_flag("segreto:valle_scorta_del_pescatore", Segreto.TROVATO)
	check(Mondo.segreti(ZONA_SICURA) == Vector2i(1, 2), "un segreto trovato si conta anche dalla mappa")
	var gola: Dictionary = Mondo.scheda(ZONA_VERA)
	check(not gola["sbloccata"] and not gola["giocabile"] and gola["colore"] == "arancione" and not str(gola["come_sbloccare"]).is_empty(), "la gola è arancione, chiusa, e dice come aprirla")
	var aperte: Array[StringName] = []
	var ascolto: Callable = func(id: StringName) -> void: aperte.append(id)
	Mondo.zona_sbloccata.connect(ascolto)
	check(Mondo.controlla_sblocchi().is_empty() and aperte.is_empty(), "senza requisiti non si apre niente")
	var incarico: String = str((Spedizione.dati_zona(ZONA_VERA)["sblocco"] as Dictionary)["incarico"])
	Incarichi.completati.append(incarico)
	Incarichi.incarico_completato.emit(StringName(incarico), {})
	check(aperte == [ZONA_VERA] and Mondo.sbloccata(ZONA_VERA) and GameState.has_flag("zona_aperta:%s" % ZONA_VERA), "finito l'incarico la gola si apre e lo si segnala una volta")
	check(Mondo.controlla_sblocchi().is_empty() and aperte.size() == 1, "non lo si annuncia due volte")
	check(Mondo.scheda(ZONA_VERA)["sbloccata"] and Mondo.scheda(ZONA_VERA)["giocabile"], "aperta e giocabile: la gola ha la sua scena")
	Mondo.zona_sbloccata.disconnect(ascolto)
	Incarichi.completati.erase(incarico)
	GameState.new_game()


## Il generatore del paesaggio (valle.gd) con i numeri di un'altra zona: più stretta, senza lago né accampamento.
func _test_generatore_zone() -> void:
	print("Generatore delle zone con altri numeri")
	var predefinita: Valle = Valle.new()
	check(predefinita.meta_valle == Valle.META_VALLE and predefinita.laghi.size() == Valle.LAGHI.size() and predefinita.seme == Valle.SEME and predefinita.con_accampamento, "senza toccare niente il generatore fa la Valle innevata")
	predefinita.free()
	var gola: Valle = Valle.new()
	gola.meta_valle = Vector2(16.0, 30.0)
	gola.laghi = PackedVector3Array()
	gola.seme = 21
	gola.raggio_campo = 4.0
	gola.con_accampamento = false
	var tratti: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 0), Vector2(2, -12), Vector2(-3, -24)])]
	gola.sentieri = tratti
	add_child(gola)
	check(gola.distanza_dal_bordo(15.0, 0.0) < 0.0 and gola.distanza_dal_bordo(20.0, 0.0) > 0.0 and gola.distanza_dal_bordo(0.0, 29.0) < 0.0, "la zona ha la forma chiesta (16 x 30)")
	check(gola.get_node_or_null("Lago") == null and gola._profondita_lago(12.0, -10.5) == 0.0, "senza laghi non c'è acqua")
	check(gola._luce_fuoco == null and gola._piazzole.is_empty(), "senza accampamento non ci sono case né fuoco")
	check(absf(gola.altezza_in(Vector3.ZERO)) < 0.05 and gola._sentieri().size() == 1, "il punto d'arrivo è piano e i sentieri sono quelli indicati")
	check(gola.limita(Vector3(40.0, 0.0, 0.0)).x < 17.0, "chi esce viene riportato dentro")
	gola.free()


func _test_zone_valide() -> void:
	print("Dati delle zone e regole")
	var zone: PackedStringArray = ResourceLoader.list_directory(Spedizione.CARTELLA_ZONE)
	check(zone.size() >= 2, "ci sono almeno due zone in data/zone")
	for file: String in zone:
		var id: StringName = StringName(file.get_basename())
		var dati: Dictionary = Spedizione.dati_zona(id)
		check(dati.has("nome") and int(dati.get("rischio", 0)) in [1, 2, 3], "zona %s: nome e rischio 1-3" % id)
	check(Spedizione.morte_protetta(ZONA_SICURA), "la prima zona è protetta dalla perdita")
	check(not Spedizione.morte_protetta(ZONA_VERA), "la seconda zona no")
	check(not Spedizione.esiste_zona(&"zona_inventata"), "una zona senza file non esiste")
	var regole: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Spedizione.FILE_REGOLE))
	for slot: String in regole.get("corredo_base", {}):
		var pezzo: ItemData = _ogg(StringName(regole["corredo_base"][slot]))
		check(pezzo != null and pezzo.equip_slot == StringName(slot), "corredo base: %s si indossa in '%s'" % [regole["corredo_base"][slot], slot])
		check(pezzo != null and pezzo.value == 0, "corredo base: %s non vale niente (non si può sfruttare)" % regole["corredo_base"][slot])
	for id: StringName in ItemDatabase.all_ids():
		var oggetto: ItemData = _ogg(id)
		check(oggetto.equip_slot == &"" or Spedizione.SLOT_EQUIP.has(oggetto.equip_slot), "%s: slot valido" % id)
		check(oggetto.equip_slot == &"" or oggetto.max_stack == 1, "%s: i pezzi da indossare non si impilano" % id)


func _test_partenza_e_ritorno() -> void:
	print("Partenza, corno e ritorno")
	GameState.new_game()
	_segnali.clear()
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "si comincia all'accampamento")
	check(Spedizione.pezzo_in(&"arma") == _ogg(&"ascia_del_viandante"), "corredo base indossato dall'inizio")
	check(not Spedizione.suona_corno(), "all'accampamento il corno non serve")
	check(not Spedizione.parti(&"zona_inventata"), "non si parte per una zona che non esiste")
	GameState.inventory.add_item_by_id(&"pozione_cura", 2)
	check(Spedizione.parti(ZONA_VERA) and Spedizione.in_spedizione(), "partenza")
	check(not Spedizione.parti(ZONA_VERA), "non si parte due volte")
	check(Spedizione.rischio_zona() == 2, "rischio della zona corrente")
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 5)
	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 2)
	GameState.inventory.add_item_by_id(&"scudo_di_legno", 1)
	check(Spedizione.bottino_spedizione.get("ferro_grezzo") == 5, "il bottino raccolto fuori viene contato")
	check(not Spedizione.bottino_spedizione.has("pozione_cura"), "ciò che si è portato da casa non è bottino")
	check(Spedizione.valore_a_rischio() > 0, "fuori dalle zone protette c'è un valore a rischio")
	check(Spedizione.deposita(_ogg(&"ferro_grezzo"), 1) == 0, "in spedizione non si deposita")
	check(Spedizione.completa_estrazione().is_empty(), "senza corno non si torna")
	check(Spedizione.suona_corno() and Spedizione.fase == Spedizione.Fase.ESTRAZIONE, "corno suonato")
	check(Spedizione.interrompi_estrazione() and Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE, "estrazione interrotta: si resta in spedizione")
	Spedizione.suona_corno()
	var riepilogo: Dictionary = Spedizione.completa_estrazione()
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "ritorno all'accampamento")
	check((riepilogo.get("bottino", []) as Array).size() == 3, "riepilogo con i 3 tipi di oggetti trovati")
	check(riepilogo.get("valore", 0) == 5 * _ogg(&"ferro_grezzo").value + 2 * _ogg(&"pelle_di_lupo").value + _ogg(&"scudo_di_legno").value, "valore del bottino")
	check(Spedizione.magazzino.count(&"ferro_grezzo") == 5 and Spedizione.magazzino.count(&"pelle_di_lupo") == 2, "i materiali vanno in magazzino")
	check(GameState.inventory.count(&"ferro_grezzo") == 0, "e lasciano lo zaino")
	check(GameState.inventory.count(&"pozione_cura") == 2 and GameState.inventory.count(&"scudo_di_legno") == 1, "pozioni e pezzi restano nello zaino")
	check(_segnali == ["partita", "corno", "corno", "rientrata"], "segnali nell'ordine giusto (%s)" % [_segnali])
	check(Spedizione.conteggi["partenze"] == 1 and Spedizione.conteggi["rientri"] == 1, "conteggi aggiornati")


func _test_magazzino() -> void:
	print("Magazzino")
	GameState.new_game()
	var ferro: ItemData = _ogg(&"ferro_grezzo")
	GameState.inventory.add_item(ferro, 8)
	check(Spedizione.deposita(ferro, 5) == 5 and Spedizione.magazzino.count(&"ferro_grezzo") == 5, "depositare 5 su 8")
	check(Spedizione.deposita(ferro, 10) == 3, "non si deposita più di quello che si ha")
	check(Spedizione.preleva(ferro, 2) == 2 and GameState.inventory.count(&"ferro_grezzo") == 2, "prelevare 2")
	check(Spedizione.possiede(&"ferro_grezzo") == 8, "possiede() conta zaino e magazzino")
	GameState.inventory.max_slots = 1
	check(Spedizione.preleva(_ogg(&"scudo_di_legno"), 1) == 0, "non si preleva ciò che non c'è")
	Spedizione.magazzino.add_item(_ogg(&"scudo_di_legno"), 1)
	check(Spedizione.preleva(_ogg(&"scudo_di_legno"), 1) == 0 and Spedizione.magazzino.count(&"scudo_di_legno") == 1, "zaino pieno: l'oggetto resta in magazzino")
	GameState.inventory.max_slots = GameState.STARTING_SLOTS


func _test_equipaggiamento() -> void:
	print("Equipaggiamento")
	GameState.new_game()
	var runica: ItemData = _ogg(&"ascia_runica")
	var scudo: ItemData = _ogg(&"scudo_di_legno")
	check(not Spedizione.equipaggia(runica), "non si indossa ciò che non si ha")
	check(not Spedizione.equipaggia(_ogg(&"ferro_grezzo")), "un materiale non si indossa")
	GameState.inventory.add_item(runica, 1)
	GameState.inventory.add_item(scudo, 1)
	check(Spedizione.equipaggia(runica) and Spedizione.pezzo_in(&"arma") == runica, "indossare l'ascia runica")
	check(Spedizione.possiede(&"ascia_del_viandante") == 0, "l'ascia del corredo base sparisce quando non serve")
	check(Spedizione.equipaggia(scudo) and GameState.inventory.slots.is_empty(), "indossare lo scudo svuota lo zaino")
	check(Spedizione.togli_equip(&"arma") and GameState.inventory.count(&"ascia_runica") == 1, "togliere l'arma la rimette nello zaino")
	check(Spedizione.pezzo_in(&"arma") == null, "chi possiede un'arma non riceve il corredo base")
	Spedizione.magazzino.add_item(scudo, 1)
	check(Spedizione.equipaggia(scudo, Spedizione.magazzino) and Spedizione.magazzino.count(&"scudo_di_legno") == 1, "cambio dal magazzino: il vecchio pezzo ci torna")
	Spedizione.parti(ZONA_VERA)
	check(not Spedizione.equipaggia(scudo, Spedizione.magazzino), "in spedizione il magazzino è lontano")


## Armi e armature si consumano: l'arma a ogni colpo a segno, le difese a ogni colpo subito.
func _test_usura_equipaggiamento() -> void:
	print("usura dell'equipaggiamento")
	GameState.new_game()
	Spedizione.nuova_partita()
	var base: ItemData = Spedizione.equip.get(&"arma")
	check(base != null and base.durabilita == 0 and not Spedizione.consuma_equip(&"arma", 999), "l'arma del corredo base non si consuma mai")
	var ferro: ItemData = _ogg(&"ascia_di_ferro")
	check(ferro.durabilita > 0, "l'ascia di ferro ha una durabilità")
	GameState.inventory.add_item(ferro, 2)
	Spedizione.equipaggia(ferro)
	check(not Spedizione.consuma_equip(&"arma") and GameState.durabilita_rimasta(ferro.id) == ferro.durabilita - 1, "un colpo consuma un punto")
	var rotti: Array = []
	var su_rotto: Callable = func(slot: StringName, oggetto: ItemData, rimpiazzato: bool) -> void: rotti.append([slot, oggetto.id, rimpiazzato])
	Spedizione.equip_rotto.connect(su_rotto)
	check(Spedizione.consuma_equip(&"arma", ferro.durabilita), "all'ultimo colpo l'arma si rompe")
	check(Spedizione.equip.get(&"arma") == ferro and GameState.inventory.count(ferro.id) == 0, "si passa alla copia di scorta nello zaino")
	check(GameState.durabilita_rimasta(ferro.id) == ferro.durabilita, "la copia di scorta è nuova")
	check(rotti.size() == 1 and rotti[0] == [&"arma", ferro.id, true], "segnale equip_rotto con rimpiazzo")
	Spedizione.consuma_equip(&"arma", ferro.durabilita)
	check(Spedizione.equip.get(&"arma") == base, "senza scorta torna in mano l'arma del corredo base")
	check(rotti.size() == 2 and rotti[1][2] == false, "segnale equip_rotto senza rimpiazzo")
	var elmo: ItemData = _ogg(&"elmo_di_ferro")
	var corazza: ItemData = _ogg(&"corazza_di_pelle")
	GameState.inventory.add_item(elmo, 1)
	GameState.inventory.add_item(corazza, 1)
	Spedizione.equipaggia(elmo)
	Spedizione.equipaggia(corazza)
	Spedizione.consuma_difese()
	check(GameState.durabilita_rimasta(elmo.id) == elmo.durabilita - 1 and GameState.durabilita_rimasta(corazza.id) == corazza.durabilita - 1, "un colpo subito consuma elmo e corazza")
	for i: int in corazza.durabilita:
		Spedizione.consuma_difese()
	check(not Spedizione.equip.has(&"corazza") and Spedizione.equip.get(&"elmo") == elmo, "la corazza rotta lascia lo slot vuoto, l'elmo più robusto resta")
	check(Bilanciamento.difesa_giocatore() == elmo.defense_bonus, "la difesa cala quando un pezzo si rompe")
	for id: StringName in [&"amuleto_del_corvo", &"runa_del_ferro", &"sacca_di_pelle", &"ascia_del_viandante"]:
		check(_ogg(id).durabilita == 0, "%s non si consuma" % id)
	Spedizione.equip_rotto.disconnect(su_rotto)
	GameState.new_game()
	Spedizione.nuova_partita()


func _test_posti_sicuri() -> void:
	print("Posti sicuri")
	GameState.new_game()
	var ferro: ItemData = _ogg(&"ferro_grezzo")
	var pelle: ItemData = _ogg(&"pelle_di_lupo")
	check(Spedizione.posti_sicuri() == 1 and Spedizione.posti_sicuri_liberi() == 1, "un posto sicuro dall'inizio")
	GameState.inventory.add_item(ferro, 4)
	GameState.inventory.add_item(pelle, 3)
	check(Spedizione.metti_al_sicuro(ferro, 4) == 4 and Spedizione.posti_sicuri_liberi() == 0, "il ferro occupa il posto sicuro")
	check(Spedizione.metti_al_sicuro(pelle, 3) == 0 and GameState.inventory.count(&"pelle_di_lupo") == 3, "non c'è un secondo posto")
	check(not Spedizione.proteggi_equip(&"arma"), "né per proteggere l'arma")
	check(Spedizione.togli_dal_sicuro(ferro, 4) == 4, "togliere dalla sacca")
	check(Spedizione.proteggi_equip(&"arma") and Spedizione.posti_sicuri_liberi() == 0, "proteggere l'arma indossata occupa il posto")
	check(Spedizione.metti_al_sicuro(ferro, 1) == 0, "posto occupato dall'arma: niente in sacca")
	GameState.inventory.add_item_by_id(&"sacca_di_pelle", 1)
	check(Spedizione.equipaggia(_ogg(&"sacca_di_pelle")) and Spedizione.posti_sicuri() == 2, "la sacca di pelle aggiunge un posto")
	check(Spedizione.metti_al_sicuro(pelle, 3) == 3, "ora le pelli sono al sicuro")
	check(not Spedizione.proteggi_equip(&"sacca"), "la sacca non ha bisogno di protezione")
	check(Spedizione.togli_equip(&"sacca"), "togliere la sacca")
	check(Spedizione.posti_sicuri() == 1 and Spedizione.equip_protetti == [&"arma"], "resta il posto di partenza, con l'arma")
	check(Spedizione.sacca_sicura.slots.is_empty() and GameState.inventory.count(&"pelle_di_lupo") == 3, "le pelli tornano nello zaino")


func _test_caduta_e_sacco() -> void:
	print("Caduta e sacco")
	GameState.new_game()
	var runica: ItemData = _ogg(&"ascia_runica")
	var scudo: ItemData = _ogg(&"scudo_di_legno")
	GameState.inventory.add_item(runica, 1)
	GameState.inventory.add_item(scudo, 1)
	GameState.inventory.add_item_by_id(&"sacca_di_pelle", 1)
	Spedizione.equipaggia(runica)
	Spedizione.equipaggia(scudo)
	Spedizione.equipaggia(_ogg(&"sacca_di_pelle"))
	Spedizione.proteggi_equip(&"arma")
	GameState.inventory.add_item_by_id(&"chiave_della_cripta", 1)
	Spedizione.metti_al_sicuro(_ogg(&"chiave_della_cripta"), 1)
	Spedizione.parti(ZONA_VERA)
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 6)
	GameState.inventory.add_item_by_id(&"pozione_cura", 1)
	_segnali.clear()
	var esito: Dictionary = Spedizione.cadi(Vector3(4, 0, -7))
	check(not esito["protetta"] and esito["sacco"], "caduta vera: nasce un sacco")
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO and _segnali == ["caduta"], "si torna all'accampamento")
	check(GameState.inventory.slots.is_empty(), "lo zaino è perso")
	check(Spedizione.pezzo_in(&"scudo") == null, "lo scudo indossato è perso")
	check(Spedizione.pezzo_in(&"arma") == runica, "l'arma protetta resta")
	check(Spedizione.pezzo_in(&"sacca") != null, "la sacca resta")
	check(Spedizione.sacca_sicura.count(&"chiave_della_cripta") == 1, "il contenuto della sacca sicura resta")
	check((esito["perso"] as Array).size() == 3 and (esito["salvato"] as Array).size() == 2, "esito: 3 tipi persi, 2 salvati")
	check(Spedizione.ha_sacco(ZONA_VERA) and not Spedizione.ha_sacco(ZONA_SICURA), "il sacco è nella zona della caduta")
	check(Spedizione.posizione_sacco() == Vector3(4, 0, -7), "nel punto della caduta")
	check(Spedizione.recupera_sacco()["recuperati"].is_empty(), "dall'accampamento non si recupera")
	# Seconda spedizione: si torna sul posto.
	Spedizione.parti(ZONA_VERA)
	var recupero: Dictionary = Spedizione.recupera_sacco()
	check(GameState.inventory.count(&"ferro_grezzo") == 6 and GameState.inventory.count(&"pozione_cura") == 1, "il contenuto torna nello zaino")
	check(Spedizione.pezzo_in(&"scudo") == scudo, "lo scudo torna addosso")
	check((recupero["recuperati"] as Array).size() == 3 and recupero["rimasti"] == 0, "recuperato tutto")
	check(Spedizione.sacco.is_empty(), "il sacco sparisce")
	check(Spedizione.bottino_spedizione.is_empty(), "ciò che si recupera non conta come bottino nuovo")
	# Cadere di nuovo senza posti sicuri: corredo base, e il sacco vecchio viene sostituito.
	Spedizione.proteggi_equip(&"arma", false)
	Spedizione.cadi(Vector3(1, 0, 1))
	check(Spedizione.pezzo_in(&"arma") == _ogg(&"ascia_del_viandante"), "persa l'arma, la fucina dà il corredo base")
	Spedizione.parti(ZONA_VERA)
	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 1)
	Spedizione.cadi(Vector3(9, 0, 9))
	check(Spedizione.posizione_sacco() == Vector3(9, 0, 9), "una nuova caduta sostituisce il sacco vecchio")
	check(Spedizione.pezzo_in(&"arma") == _ogg(&"ascia_del_viandante"), "il corredo base non si perde cadendo")
	check((Spedizione.sacco["oggetti"] as Array).size() == 1 and not (Spedizione.sacco["equip"] as Dictionary).has("arma"), "nel sacco nuovo solo la pelle: il corredo base non si perde né si accumula")
	check(Spedizione.possiede(&"ascia_runica") == 0, "l'ascia runica del primo sacco è persa per sempre")
	# Zaino pieno al recupero: il resto aspetta nel sacco.
	Spedizione.parti(ZONA_VERA)
	GameState.inventory.max_slots = 1
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 1)
	check(Spedizione.recupera_sacco()["rimasti"] == 1 and Spedizione.ha_sacco(), "zaino pieno: la pelle resta nel sacco")
	GameState.inventory.max_slots = GameState.STARTING_SLOTS
	check(Spedizione.recupera_sacco()["rimasti"] == 0 and GameState.inventory.count(&"pelle_di_lupo") == 1, "fatto spazio, si riprende")


func _test_caduta_protetta() -> void:
	print("Caduta in zona protetta")
	GameState.new_game()
	Spedizione.parti(ZONA_SICURA)
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 3)
	check(Spedizione.valore_a_rischio() == 0, "nessun valore a rischio")
	var esito: Dictionary = Spedizione.cadi(Vector3.ZERO)
	check(esito["protetta"] and not esito["sacco"] and Spedizione.sacco.is_empty(), "nessun sacco")
	check(GameState.inventory.count(&"ferro_grezzo") == 3, "lo zaino resta")
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "si torna comunque all'accampamento")


func _test_tabelle_bottino() -> void:
	print("Tabelle di bottino")
	var tabelle: Dictionary = TabelleBottino.tutte()
	check(tabelle.size() >= 4, "almeno 4 tipi di contenitore")
	for tipo: String in tabelle:
		var dati: Dictionary = tabelle[tipo]
		# I contenitori (hanno un "aspetto") non sono mai vuoti; un nemico può anche non lasciare niente.
		var contenitore: bool = dati.has("aspetto")
		var valida: bool = dati.has("nome") and (not contenitore or not (dati.get("garantiti", []) as Array).is_empty())
		valida = valida and (TabelleBottino.chiave(StringName(tipo)) == &"" or ItemDatabase.has_item(TabelleBottino.chiave(StringName(tipo))))
		var tiri: Array = dati.get("tiri", [])
		valida = valida and tiri.size() == 2 and int(tiri[0]) >= 0 and int(tiri[1]) >= int(tiri[0])
		for voce: Dictionary in (dati.get("garantiti", []) as Array) + (dati.get("voci", []) as Array):
			var quanti: Array = voce.get("quantita", [])
			if str(voce.get("oggetto", "")) == "" and not contenitore:
				continue
			if not ItemDatabase.has_item(StringName(str(voce.get("oggetto", "")))):
				valida = false
				printerr("    %s: oggetto sconosciuto '%s'" % [tipo, voce.get("oggetto")])
			elif quanti.size() != 2 or int(quanti[0]) < 1 or int(quanti[1]) < int(quanti[0]) or float(voce.get("peso", 1)) <= 0.0:
				valida = false
				printerr("    %s: quantità o peso sbagliati per '%s'" % [tipo, voce.get("oggetto")])
		check(valida, "tabella %s valida (garantiti, tiri, oggetti esistenti)" % tipo)
	var a: RandomNumberGenerator = RandomNumberGenerator.new()
	var b: RandomNumberGenerator = RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	var uguali: bool = true
	for i: int in 20:
		uguali = uguali and TabelleBottino.estrai(&"forziere_dello_jarl", 2, a) == TabelleBottino.estrai(&"forziere_dello_jarl", 2, b)
	check(uguali, "stesso seme, stesso bottino")
	# Mai a mani vuote, e più rischio vuol dire più oggetti rari.
	var rari: Array[int] = [0, 0, 0]
	var mai_vuoto: bool = true
	var stellare_in_zona_tranquilla: bool = false
	for rischio: int in [1, 2, 3]:
		for i: int in 600:
			var esito: Dictionary = TabelleBottino.estrai(&"forziere_dello_jarl", rischio, a)
			mai_vuoto = mai_vuoto and not (esito["oggetti"] as Array).is_empty()
			if esito["raro"]:
				rari[rischio - 1] += 1
			for voce: Array in esito["oggetti"]:
				if rischio == 1 and voce[0] == "acciaio_stellare":
					stellare_in_zona_tranquilla = true
	check(mai_vuoto, "nessun forziere è vuoto")
	check(rari[0] > 0 and rari[1] > rari[0] * 1.3 and rari[2] > rari[1] * 1.15, "più rischio, più rari (%s su 600)" % [rari])
	check(not stellare_in_zona_tranquilla, "l'acciaio stellare non esce nelle zone tranquille")
	var garantito: bool = true
	for i: int in 50:
		garantito = garantito and TabelleBottino.estrai(&"forziere_dello_jarl", 1, a, 4)["raro"]
	check(garantito, "dopo 4 aperture sfortunate il raro è garantito")


func _test_contenitori() -> void:
	print("Contenitori")
	GameState.new_game()
	Spedizione.imposta_seme(7)
	var aperti: Array = []
	Spedizione.contenitore_aperto.connect(func(tipo: StringName, _c: Array, _r: bool) -> void: aperti.append(tipo))
	check(Spedizione.apri_contenitore(&"tipo_inventato").is_empty(), "un tipo sconosciuto non dà niente")
	Spedizione.parti(ZONA_VERA)
	var contenuto: Array = Spedizione.apri_contenitore(&"sarcofago", "cripta/sarcofago1")
	check(not contenuto.is_empty() and contenuto[0][0] == "osso_di_draugr", "il sarcofago dà sempre ossa di draugr")
	check(GameState.inventory.slots.is_empty(), "aprire non riempie lo zaino: gli oggetti escono nel mondo")
	check(Spedizione.apri_contenitore(&"sarcofago", "cripta/sarcofago1").is_empty(), "lo stesso contenitore non si apre due volte")
	check(Spedizione.contenitore_gia_aperto("cripta/sarcofago1") and aperti == [&"sarcofago"], "segnale e stato")
	# Protezione dalla sfortuna: entro il limite della tabella esce per forza qualcosa di raro.
	var limite: int = int(TabelleBottino.tabella(&"sarcofago")["raro_garantito_dopo"])
	var raro_visto: bool = false
	for i: int in limite + 1:
		Spedizione.apri_contenitore(&"sarcofago")
		raro_visto = raro_visto or int(Spedizione.sfortuna.get("sarcofago", 0)) == 0
	check(raro_visto, "mai più di %d sarcofagi di fila senza un oggetto raro" % limite)
	Spedizione.suona_corno()
	Spedizione.completa_estrazione()
	Spedizione.parti(ZONA_VERA)
	check(Spedizione.contenitore_gia_aperto("cripta/sarcofago1"), "ripartire subito non riempie i contenitori (niente trucco dentro e fuori dal campo)")
	Spedizione.suona_corno()
	Spedizione.completa_estrazione()
	GameState.play_time += float(Spedizione.regola("contenitori_secondi", 300.0)) + 1.0
	Spedizione.parti(ZONA_VERA)
	check(not Spedizione.apri_contenitore(&"sarcofago", "cripta/sarcofago1").is_empty(), "passato il tempo, alla spedizione successiva è di nuovo pieno")
	# Chiavi e bottino dei nemici.
	GameState.new_game()
	Spedizione.parti(&"gola_di_frassino")
	check(TabelleBottino.chiave(&"scrigno_runico") == &"chiave_della_cripta" and TabelleBottino.chiave(&"cassa_di_legno") == &"", "solo lo scrigno runico vuole la chiave")
	check(Spedizione.chiave_mancante(&"scrigno_runico") != null and Spedizione.apri_contenitore(&"scrigno_runico", "cripta/scrigno").is_empty(), "senza chiave lo scrigno runico non si apre")
	GameState.inventory.add_item(_ogg(&"chiave_della_cripta"), 1)
	check(Spedizione.chiave_mancante(&"scrigno_runico") == null and not Spedizione.apri_contenitore(&"scrigno_runico", "cripta/scrigno").is_empty(), "con la chiave si apre")
	check(GameState.inventory.count(&"chiave_della_cripta") == 1, "la chiave non si consuma")
	for tipo: StringName in [&"cassa_di_legno", &"scrigno_runico", &"forziere_del_boss"]:
		var aspetto: Dictionary = TabelleBottino.aspetto(tipo)
		check((aspetto.get("dimensioni", []) as Array).size() == 3 and aspetto.has("colore_luce") and float(aspetto.get("altezza_luce", 0)) > 0.0, "%s ha un aspetto suo" % tipo)
	check(float(TabelleBottino.aspetto(&"forziere_del_boss")["altezza_luce"]) > float(TabelleBottino.aspetto(&"cassa_di_legno")["altezza_luce"]), "il forziere del boss brilla più della cassa")
	Spedizione.imposta_seme(11)
	var qualcosa: int = 0
	var niente: int = 0
	for i: int in 60:
		var lasciato: Array = Spedizione.bottino_nemico(&"draugr_minore")
		if lasciato.is_empty():
			niente += 1
		else:
			qualcosa += 1
			for voce: Array in lasciato:
				if not ItemDatabase.has_item(StringName(voce[0])) or int(voce[1]) < 1:
					qualcosa = -1000
	check(qualcosa > 30 and niente > 0, "un draugr minore lascia spesso qualcosa, non sempre (%d su 60)" % qualcosa)
	check(Spedizione.bottino_nemico(&"nemico_inventato").is_empty(), "un nemico senza tabella non lascia niente da qui")
	Spedizione.completa_estrazione()


func _test_smontaggio() -> void:
	print("Smontaggio")
	for id: StringName in ItemDatabase.all_ids():
		var oggetto: ItemData = _ogg(id)
		var valido: bool = true
		for materiale: String in oggetto.smontaggio:
			valido = valido and ItemDatabase.has_item(StringName(materiale)) and int(oggetto.smontaggio[materiale]) > 0 and StringName(materiale) != id
		check(valido, "%s: materiali dello smontaggio validi" % id)
	check(_ogg(&"ascia_del_viandante").smontaggio.is_empty(), "il corredo base non si smonta")
	GameState.new_game()
	var elmo: ItemData = _ogg(&"elmo_di_ferro")
	check(Spedizione.smonta(elmo).is_empty(), "non si smonta ciò che non si ha")
	GameState.inventory.add_item(elmo, 2)
	check(Spedizione.smonta(_ogg(&"ferro_grezzo")).is_empty(), "un materiale non si smonta")
	var materiali: Array = Spedizione.smonta(elmo, 2)
	check(materiali == [["ferro_grezzo", 6]], "2 elmi diventano 6 ferro grezzo")
	check(GameState.inventory.count(&"elmo_di_ferro") == 0 and GameState.inventory.count(&"ferro_grezzo") == 6, "nello zaino")
	# In spedizione con lo zaino pieno: se i materiali non entrano non si smonta.
	GameState.new_game()
	GameState.inventory.max_slots = 2
	GameState.inventory.add_item_by_id(&"scudo_di_legno", 1)
	GameState.inventory.add_item_by_id(&"pozione_cura", 1)
	Spedizione.parti(ZONA_VERA)
	check(Spedizione.smonta(_ogg(&"scudo_di_legno")).is_empty() and GameState.inventory.count(&"scudo_di_legno") == 1, "zaino pieno in spedizione: lo scudo resta intero")
	GameState.inventory.max_slots = GameState.STARTING_SLOTS
	check(Spedizione.smonta(_ogg(&"scudo_di_legno")).size() == 2, "con spazio lo scudo diventa legno e ferro")
	check(Spedizione.bottino_spedizione.is_empty(), "i materiali di un pezzo portato da casa non contano come bottino nuovo")
	GameState.inventory.add_item(elmo, 1)
	Spedizione.smonta(elmo)
	check(Spedizione.bottino_spedizione == {"ferro_grezzo": 3}, "smontare un pezzo trovato: nel riepilogo restano i suoi materiali")
	GameState.new_game()
	Spedizione.magazzino.add_item(elmo, 1)
	check(Spedizione.smonta(elmo, 1, Spedizione.magazzino).size() == 1 and Spedizione.magazzino.count(&"ferro_grezzo") == 3, "smontare dal magazzino")


func _test_ricette_nuove() -> void:
	print("Ora puoi creare: ricette aperte dal bottino")
	GameState.new_game()
	Spedizione.nuova_partita()
	GameState.set_flag("ricetta:bende") # le bende si imparano con un incarico
	check(not Spedizione.ricette_possibili().has(&"bende"), "a mani vuote le bende non si possono creare")
	Spedizione.parti(ZONA_SICURA)
	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 1)
	GameState.inventory.add_item_by_id(&"erbe", 1)
	var riepilogo: Dictionary = Spedizione.rientra_a_piedi()
	check((riepilogo.get("ricette_nuove", []) as Array).has("bende"), "tornati con pelle ed erbe: il riepilogo dice che ora si creano le bende (%s)" % [riepilogo.get("ricette_nuove")])
	check(Spedizione.ricette_possibili().has(&"bende"), "contano zaino e magazzino insieme")
	Spedizione.parti(ZONA_SICURA)
	GameState.inventory.add_item_by_id(&"erbe", 1)
	riepilogo = Spedizione.rientra_a_piedi()
	check(not (riepilogo.get("ricette_nuove", []) as Array).has("bende"), "una ricetta già possibile alla partenza non si annuncia di nuovo")
	Spedizione.parti(ZONA_SICURA)
	Spedizione.set(&"_ricette_segnate", false)
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 20)
	riepilogo = Spedizione.rientra_a_piedi()
	check((riepilogo.get("ricette_nuove", []) as Array).is_empty(), "partita caricata a metà spedizione: nessun annuncio a caso")
	GameState.new_game()
	Spedizione.nuova_partita()


func _test_salvataggio() -> void:
	print("Salvataggio")
	GameState.new_game()
	GameState.inventory.add_item_by_id(&"ascia_runica", 1)
	GameState.inventory.add_item_by_id(&"sacca_di_pelle", 1)
	Spedizione.equipaggia(_ogg(&"ascia_runica"))
	Spedizione.equipaggia(_ogg(&"sacca_di_pelle"))
	Spedizione.proteggi_equip(&"arma")
	GameState.inventory.add_item_by_id(&"pozione_cura", 2)
	Spedizione.metti_al_sicuro(_ogg(&"pozione_cura"), 2)
	Spedizione.magazzino.add_item(_ogg(&"ferro_grezzo"), 40)
	Spedizione.parti(ZONA_VERA)
	GameState.inventory.add_item_by_id(&"pelle_di_lupo", 2)
	Spedizione.cadi(Vector3(2, 1, 3))
	Spedizione.parti(ZONA_VERA)
	GameState.inventory.add_item_by_id(&"ferro_grezzo", 3)
	Spedizione.apri_contenitore(&"sacco_del_viandante", "valle/sacco1")
	var sfortuna_salvata: Dictionary = Spedizione.sfortuna.duplicate()
	Spedizione.suona_corno()
	check(SaveManager.save_game(TEST_SLOT), "salvare a metà spedizione")
	GameState.new_game()
	check(Spedizione.magazzino.slots.is_empty() and Spedizione.sacco.is_empty(), "nuova partita: tutto azzerato")
	check(SaveManager.load_game(TEST_SLOT), "caricare")
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == ZONA_VERA, "si riprende in spedizione (il corno va risuonato)")
	check(Spedizione.magazzino.count(&"ferro_grezzo") == 40, "magazzino")
	check(Spedizione.pezzo_in(&"arma") == _ogg(&"ascia_runica") and Spedizione.equip_protetti == [&"arma"], "equipaggiamento e protezione")
	check(Spedizione.posti_sicuri() == 2 and Spedizione.sacca_sicura.count(&"pozione_cura") == 2, "sacca sicura")
	check(Spedizione.ha_sacco() and Spedizione.posizione_sacco() == Vector3(2, 1, 3), "sacco a terra")
	check(Spedizione.bottino_spedizione.get("ferro_grezzo") == 3, "bottino della spedizione in corso")
	check(Spedizione.conteggi["cadute"] == 1 and Spedizione.conteggi["partenze"] == 2, "conteggi")
	check(Spedizione.contenitore_gia_aperto("valle/sacco1") and Spedizione.sfortuna == sfortuna_salvata, "contenitori aperti e sfortuna")
	# Un salvataggio di una versione precedente (senza il sistema) parte dallo stato iniziale.
	var percorso: String = SaveManager.get_save_path(TEST_SLOT)
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	dati["versione_formato"] = 1
	(dati["sistemi"] as Dictionary).erase("spedizione")
	var file: FileAccess = FileAccess.open(percorso, FileAccess.WRITE)
	file.store_string(JSON.stringify(dati))
	file.close()
	check(SaveManager.load_game(TEST_SLOT), "caricare un salvataggio vecchio")
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO and Spedizione.magazzino.slots.is_empty(), "salvataggio vecchio: stato iniziale")
	check(Spedizione.pezzo_in(&"arma") == _ogg(&"ascia_del_viandante"), "salvataggio vecchio: corredo base")
