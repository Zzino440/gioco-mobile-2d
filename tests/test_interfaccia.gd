extends Node
## Test automatici degli avvisi dell'interfaccia (banner, notifiche "+3 Legno", ricetta pronta, barca), senza grafica.
## Uso: godot --headless --path . res://tests/test_interfaccia.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	GameState.new_game()
	# L'Interfaccia entra in gioco da sola (questa scena non è un menu): si aspetta il silenzio iniziale.
	await _aspetta(Avvisi.SILENZIO_INIZIALE + 0.3)
	var avvisi: Avvisi = Interfaccia.avvisi
	check(avvisi != null and avvisi.is_in_group(&"ui_spedizione"), "gli avvisi sostituiscono i messaggi provvisori della spedizione")
	await _test_notifiche(avvisi)
	await _test_banner(avvisi)
	await _test_ricetta_pronta(avvisi)
	await _test_barca(avvisi)
	_test_confronto()
	await _test_hud()
	await _test_banner_e_obiettivo()
	await _test_magazzino()
	await _test_mappa()
	await _test_banco_da_imparare()
	await _test_due_mani()
	await _test_durata()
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


func _aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi, true).timeout


func _test_notifiche(avvisi: Avvisi) -> void:
	GameState.inventory.add_item_by_id(&"legno", 2)
	await get_tree().process_frame
	await get_tree().process_frame
	check(avvisi.notifiche_visibili() == 1, "prendere legno mostra una notifica")
	GameState.inventory.add_item_by_id(&"legno", 1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(avvisi.notifiche_visibili() == 1, "lo stesso oggetto aggiorna la notifica invece di aggiungerne una")
	for id: StringName in [&"ferro_grezzo", &"pelle_di_lupo", &"erbe", &"pozione_cura"]:
		GameState.inventory.add_item_by_id(id, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(avvisi.notifiche_visibili() <= Avvisi.MAX_NOTIFICHE, "al massimo %d notifiche insieme" % Avvisi.MAX_NOTIFICHE)
	# In pausa (zaino, bottino) le notifiche aspettano.
	get_tree().paused = true
	await _aspetta(Avvisi.DURATA_NOTIFICA + 0.6)
	check(avvisi.notifiche_visibili() > 0 and not avvisi.visible, "in pausa gli avvisi sono nascosti e non scadono")
	get_tree().paused = false
	await _aspetta(Avvisi.DURATA_NOTIFICA + 0.6)
	check(avvisi.notifiche_visibili() == 0, "le notifiche spariscono da sole")
	GameState.new_game()
	await _aspetta(Avvisi.SILENZIO_INIZIALE + 0.3)


func _test_banner(avvisi: Avvisi) -> void:
	Interfaccia.avviso("Primo", 0.5)
	Interfaccia.avviso("Secondo", 0.5, "riga piccola")
	await get_tree().process_frame
	check(avvisi.testo_banner() == "Primo", "il banner mostra il primo avviso")
	await _aspetta(0.7)
	check(avvisi.testo_banner() == "Secondo", "il secondo avviso aspetta il suo turno")
	await _aspetta(1.0)
	check(avvisi.testo_banner() == "", "il banner sparisce da solo")


func _test_ricetta_pronta(avvisi: Avvisi) -> void:
	var ricetta: RecipeData = Crafting.get_recipe(&"pozione_cura")
	check(ricetta != null and not Crafting.can_craft(ricetta, GameState.inventory), "all'inizio la pozione non si può creare")
	GameState.inventory.add_item_by_id(&"erbe", int(ricetta.ingredients[&"erbe"]))
	await get_tree().process_frame
	await get_tree().process_frame
	check(avvisi.testo_banner().begins_with("Ora puoi creare"), "con le erbe giuste compare \"Ora puoi creare\" (%s)" % avvisi.testo_banner())
	GameState.new_game()
	await _aspetta(Avvisi.SILENZIO_INIZIALE + 0.3)


func _test_barca(avvisi: Avvisi) -> void:
	# Senza fase di estrazione Spedizione non emette il segnale: lo si simula.
	Spedizione.estrazione_in_corso.emit(4.2, 10.0, true)
	await get_tree().process_frame
	var barca: PanelContainer = avvisi.get(&"_barca")
	var testo: Label = avvisi.get(&"_barca_testo")
	check(barca.visible and testo.text.contains("5 s"), "durante l'estrazione si vede il conto alla rovescia (%s)" % testo.text)
	await _aspetta(1.3)
	check(not barca.visible, "il conto alla rovescia sparisce se l'estrazione finisce")


func _test_confronto() -> void:
	var zaino: SchermataZaino = Interfaccia.zaino
	var runica: ItemData = ItemDatabase.get_item(&"ascia_runica")
	var indossata: ItemData = Spedizione.pezzo_in(runica.equip_slot)
	var testo: String = zaino._testo_confronto(runica)
	if indossata == null:
		check(testo.contains("Posto libero"), "confronto con un posto vuoto: %s" % testo)
	else:
		var diff: int = runica.attack_bonus - indossata.attack_bonus
		check(testo.contains(indossata.display_name) and testo.contains("%+d" % diff), "confronto con %s: %s" % [indossata.display_name, testo])
	var elmo: ItemData = ItemDatabase.get_item(&"elmo_di_ferro")
	if Spedizione.pezzo_in(elmo.equip_slot) == null:
		check(zaino._testo_confronto(elmo).contains("Posto libero"), "un elmo senza elmo indossato dice \"Posto libero\"")


func _test_hud() -> void:
	var barra: BarraStato = Interfaccia.hud
	var zaino: PulsanteIcona = barra.get_node(^"%Zaino")
	zaino.novita = false
	GameState.inventory.add_item_by_id(&"legno", 1)
	check(zaino.novita, "un oggetto preso giocando accende il pallino sullo zaino")
	Interfaccia.apri_zaino()
	await get_tree().process_frame
	check(not zaino.novita, "aprendo lo zaino il pallino si spegne")
	Interfaccia.riprendi()
	barra.imposta_obiettivo("Prova")
	var obiettivo: Label = barra.get_node(^"%Obiettivo")
	check(obiettivo.visible and obiettivo.size.x < BarraStato.LARGHEZZA_OBIETTIVO, "il riquadro dell'obiettivo si stringe sul testo corto (%d px)" % obiettivo.size.x)
	barra.imposta_obiettivo("")
	check(not obiettivo.visible, "obiettivo vuoto: riquadro nascosto")
	Interfaccia.imposta_salute(20, 100)
	check(barra.get(&"_vignetta").visible, "con poca vita i bordi diventano rossi")
	Interfaccia.imposta_salute(100, 100)
	check(not barra.get(&"_vignetta").visible, "con la vita piena il bordo rosso sparisce")


func _test_magazzino() -> void:
	GameState.new_game()
	var zaino: SchermataZaino = Interfaccia.zaino
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "si parte dall'accampamento")
	GameState.inventory.add_item_by_id(&"legno", 5)
	GameState.inventory.add_item_by_id(&"erbe", 2)
	GameState.inventory.add_item_by_id(&"pozione_cura", 1)
	Interfaccia.apri_magazzino()
	await get_tree().process_frame
	await get_tree().process_frame
	check(zaino.visible and zaino.scheda == SchermataZaino.Scheda.MAGAZZINO, "il forziere apre la scheda Magazzino")
	var indice: int = -1
	for i: int in GameState.inventory.slots.size():
		if (GameState.inventory.slots[i]["item"] as ItemData).id == &"legno":
			indice = i
	zaino._sposta_dallo_zaino(indice)
	check(GameState.inventory.count(&"legno") == 0 and Spedizione.magazzino.count(&"legno") == 5, "toccando il legno nello zaino va tutto nel magazzino")
	zaino._sposta_dal_magazzino(0)
	check(GameState.inventory.count(&"legno") == 5 and Spedizione.magazzino.count(&"legno") == 0, "toccandolo nel magazzino torna nello zaino")
	zaino._deposita_materiali()
	check(GameState.inventory.count(&"legno") == 0 and Spedizione.magazzino.count(&"erbe") == 2, "\"Deposita i materiali\" svuota lo zaino dei materiali")
	check(GameState.inventory.count(&"pozione_cura") > 0, "le pozioni restano nello zaino")
	# Il banco conta anche il magazzino: con le erbe tutte in magazzino la pozione si può creare.
	Spedizione.magazzino.add_item_by_id(&"erbe", 4)
	var pozione: RecipeData = Crafting.get_recipe(&"pozione_cura")
	check(Crafting.can_craft(pozione, GameState.inventory, Crafting.scorta_campo()), "al campo il banco vede le erbe del magazzino")
	Interfaccia.riprendi()
	Spedizione.parti(&"valle_innevata")
	check(Crafting.scorta_campo() == null, "in spedizione il magazzino non si usa")
	Interfaccia.apri_magazzino()
	await get_tree().process_frame
	check(not zaino.visible or zaino.scheda != SchermataZaino.Scheda.MAGAZZINO, "in spedizione la scheda Magazzino non si apre")
	Interfaccia.riprendi()


func _test_banco_da_imparare() -> void:
	GameState.new_game()
	var zaino: SchermataZaino = Interfaccia.zaino
	Interfaccia.apri_banco()
	await get_tree().process_frame
	zaino._scegli_categoria("Armi")
	await get_tree().process_frame
	var chiusa: Button = null
	for b: Node in zaino._lista_ricette.get_children():
		if b is Button and str(b.get_meta(&"si_impara_con", "")) == "Il guardiano del tumulo":
			chiusa = b
	check(chiusa != null, "al banco l'ascia da guerra si vede in grigio con \"si impara con\" e l'incarico")
	if chiusa != null:
		chiusa.pressed.emit()
		await get_tree().process_frame
		check(not zaino._ric_crea.visible and zaino._ric_testo.text.contains("Il guardiano del tumulo"), "scelta, dice con quale incarico si impara e non si può creare")
	# Ingrediente che manca: sotto c'è dove lo si trova.
	zaino._scegli_categoria("Pozioni")
	zaino._scegli_ricetta(Crafting.get_recipe(&"pozione_cura"))
	await get_tree().process_frame
	var dove: String = DoveSiTrova.testo(&"erbe")
	var trovata: bool = false
	for figlio: Node in zaino._ric_ingredienti.get_children():
		var l: Label = figlio.get_child(0) as Label if figlio is MarginContainer else null
		if l != null and l.text == dove:
			trovata = true
	check(dove != "" and trovata, "per l'ingrediente che manca il banco dice dove si trova (%s)" % dove)
	Interfaccia.riprendi()


func _test_due_mani() -> void:
	GameState.new_game()
	var zaino: SchermataZaino = Interfaccia.zaino
	var scudo: ItemData = ItemDatabase.get_item(&"scudo_di_betulla")
	var ascia: ItemData = ItemDatabase.get_item(&"ascia_da_guerra")
	GameState.inventory.add_item(scudo, 1)
	Spedizione.equipaggia(scudo)
	GameState.inventory.add_item(ascia, 1)
	check(zaino._testo_confronto(ascia).contains("A due mani: toglie lo scudo"), "il confronto di un'arma a due mani avvisa che toglie lo scudo")
	check(not zaino._testo_confronto(ItemDatabase.get_item(&"ascia_di_ferro")).contains("due mani"), "un'arma a una mano non lo dice")
	GameState.new_game()


func _test_durata() -> void:
	GameState.new_game()
	var zaino: SchermataZaino = Interfaccia.zaino
	var accetta: ItemData = ItemDatabase.get_item(&"accetta_di_ferro")
	check(accetta != null and accetta.durabilita > 0, "l'accetta di ferro si consuma (durabilità %d)" % (accetta.durabilita if accetta else 0))
	if accetta == null:
		return
	GameState.inventory.add_item(accetta, 1)
	GameState.inventory.add_item(accetta, 1)
	GameState.consuma_durabilita(&"accetta_di_ferro", accetta.durabilita / 2 + 1)
	Interfaccia.apri_zaino()
	await get_tree().process_frame
	var prima: int = -1
	for i: int in GameState.inventory.slots.size():
		if GameState.inventory.slots[i]["item"] == accetta:
			prima = i
			break
	var casella: Button = zaino._griglia.get_child(prima) as Button
	var barra: Control = casella.get_node_or_null(^"Durata") as Control
	check(barra != null and barra.visible, "la casella dell'accetta ha la barretta della durabilità")
	var pieno: ColorRect = barra.get_node(^"Pieno") as ColorRect if barra != null else null
	check(pieno != null and pieno.anchor_right < 0.5 and pieno.color.r > 0.9, "consumata più di metà, la barretta è sotto la metà e gialla (%s)" % [pieno.anchor_right if pieno else -1.0])
	var seconda: Button = zaino._griglia.get_child(prima + 1) as Button
	var piena: ColorRect = seconda.get_node_or_null(^"Durata/Pieno") as ColorRect
	check(piena != null and is_equal_approx(piena.anchor_right, 1.0), "la seconda accetta è nuova: barretta piena")
	zaino._scegli_slot(prima)
	await get_tree().process_frame
	check(zaino._det_extra.text.contains("Durata %d / %d" % [GameState.durabilita_rimasta(&"accetta_di_ferro"), accetta.durabilita]), "la scheda dell'oggetto dice la durata (%s)" % zaino._det_extra.text)
	var legno: Button = null
	GameState.inventory.add_item_by_id(&"legno", 2)
	await get_tree().process_frame
	for i: int in GameState.inventory.slots.size():
		if (GameState.inventory.slots[i]["item"] as ItemData).id == &"legno":
			legno = zaino._griglia.get_child(i) as Button
	var barra_legno: Control = legno.get_node_or_null(^"Durata") as Control if legno != null else null
	check(barra_legno == null or not barra_legno.visible, "il legno non ha la barretta")
	zaino.chiudi()
	GameState.new_game()


func _test_banner_e_obiettivo() -> void:
	var avvisi: Avvisi = Interfaccia.avvisi
	Interfaccia.mostra_obiettivo("1/6  Muoviti con il joystick a sinistra, poi colpisci il manichino")
	await get_tree().process_frame
	await get_tree().process_frame
	avvisi.avviso("Valle innevata", 2.0, "Zona protetta: cadendo non perdi niente")
	await _aspetta(0.4)
	var banner: Control = avvisi.get(&"_banner")
	var obiettivo: Control = Interfaccia.hud.get_node(^"%Obiettivo")
	check(not banner.get_global_rect().intersects(obiettivo.get_global_rect()), "il banner della zona non copre l'obiettivo del tutorial (%s / %s)" % [banner.get_global_rect(), obiettivo.get_global_rect()])
	Interfaccia.nascondi_obiettivo()
	await _aspetta(2.5)


func _test_mappa() -> void:
	GameState.new_game()
	var mappa: SchermataMappa = Interfaccia.mappa
	check(mappa.is_in_group(&"ui_mondo") and mappa.has_method(&"apri_mappa"), "la mappa del mondo sta nel gruppo ui_mondo con apri_mappa()")
	get_tree().call_group(&"ui_mondo", &"apri_mappa")
	await get_tree().process_frame
	await get_tree().process_frame
	check(mappa.visible and get_tree().paused, "apri_mappa apre la mappa e mette in pausa")
	for id: StringName in Mondo.zone():
		check(mappa.posizione_di("mappa_zona_%s" % id).x >= 0.0, "la zona %s ha il suo segno sulla mappa" % id)
	var lato: float = get_viewport().get_visible_rect().size.x - SchermataMappa.LARGHEZZA_SCHEDA - 36.0
	for id: StringName in Mondo.zone():
		check(mappa.posizione_di("mappa_zona_%s" % id).x < lato, "il segno di %s non finisce sotto la scheda" % id)
	mappa._mostra_scheda(&"gola_di_frassino")
	var azione: Button = mappa.get(&"_s_azione")
	if not Mondo.sbloccata(&"gola_di_frassino"):
		check(azione.disabled and azione.text == "Chiusa", "una zona chiusa non si può raggiungere")
	mappa.chiudi()
	await get_tree().process_frame
	check(not mappa.visible and not get_tree().paused, "chiudendo la mappa si torna a giocare")
