extends Node
## Test automatici del combattimento nella valle vera, senza grafica: danni, invulnerabilità,
## schivata, attacco nemico annunciato, IA dei nemici (aggirare ostacoli, rinunciare, ricomparire),
## caduta e ritorno all'accampamento, bottino e pozione.
## Uso: godot --headless --path . res://tests/test_combattimento.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _attendi(0.3)
	# La valle di casa ha solo draugr minori: il draugr comune delle prove lo si aggiunge qui.
	var draugr_di_prova: Node3D = (load("res://scenes/enemies/draugr.tscn") as PackedScene).instantiate() as Node3D
	draugr_di_prova.position = Vector3(-20, 0, 15)
	main.get_node("SnowyValley").add_child(draugr_di_prova)
	await _attendi(0.1)
	var giocatore: Player = get_tree().get_first_node_in_group(&"player") as Player
	var nemici: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	check(giocatore != null and nemici.size() > 1, "valle caricata con giocatore e nemici")
	# Resta un solo nemico, lontano, per avere prove ripetibili.
	# Un draugr comune (non il mini-boss, che ha numeri suoi).
	var nemico: Enemy = null
	for candidato: Node in nemici:
		if nemico == null and (candidato as Enemy).tipo() == &"draugr":
			nemico = candidato as Enemy
		else:
			candidato.queue_free()
	nemico.global_position = Vector3(-20, 0, 15)
	nemico.calma(1.0)
	await _attendi(0.1)

	await _test_danni(giocatore)
	await _test_schivata(giocatore)
	await _test_attacco_nemico(giocatore, nemico)
	await _test_ia(giocatore, nemico)
	await _test_bottino(giocatore, nemico)
	await _test_ricomparsa(giocatore, nemico)
	await _test_pozione(giocatore)
	await _test_due_mani(giocatore, nemico)
	await _test_annuncio_boss(giocatore, nemico, main)
	await _test_caduta(giocatore, main)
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


func _test_danni(g: Player) -> void:
	print("Danni e invulnerabilità")
	var vita: int = g.health.current
	g.take_damage(1, g.global_position + Vector3.FORWARD)
	check(g.health.current == vita - 1, "un colpo toglie 1 punto vita")
	check(g.is_invulnerabile(), "dopo un colpo il giocatore è invulnerabile per un attimo")
	g.take_damage(1, g.global_position + Vector3.FORWARD)
	check(g.health.current == vita - 1, "un secondo colpo subito dopo non ha effetto")
	await _attendi(g.invulnerabilita_dopo_colpo + 0.15)
	check(not g.is_invulnerabile(), "l'invulnerabilità finisce")
	g.health.reset()


func _test_schivata(g: Player) -> void:
	print("Schivata")
	var partenza: Vector3 = g.global_position
	Input.action_press(&"dodge")
	await _attendi(0.05)
	Input.action_release(&"dodge")
	g._schivata_richiesta = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(g.stato == Player.Stato.SCHIVATA, "il comando dodge fa rotolare")
	var vita: int = g.health.current
	g.take_damage(1, g.global_position + Vector3.FORWARD)
	check(g.health.current == vita, "durante la rotolata i colpi non fanno danno")
	await _attendi(g.durata_schivata + 0.1)
	check(g.global_position.distance_to(partenza) > 2.0, "la rotolata sposta il personaggio di qualche metro")
	check(g.stato == Player.Stato.LIBERO, "finita la rotolata si torna liberi")
	await _attendi(0.5)


func _test_attacco_nemico(g: Player, n: Enemy) -> void:
	print("Attacco nemico annunciato")
	g.global_position = Vector3(-8, 0, 8)
	g._appoggia()
	n.global_position = g.global_position + Vector3(0, 0, -1.5)
	n._appoggia()
	n._calma = 0.0
	n._pausa_attacco = 0.0
	n._resistenza = 0.0
	n._guarda_verso(g.global_position)
	n._inizia_attacco()
	check(n.stato == Enemy.Stato.CARICA, "il nemico carica il colpo prima di colpire")
	check(is_instance_valid(n._indicatore), "compare la zona rossa a terra")
	var vita: int = g.health.current
	await _attendi(n.preavviso * 0.5)
	check(g.health.current == vita, "durante il preavviso il giocatore non perde vita")
	await _attendi(n.preavviso * 0.5 + 0.15)
	check(g.health.current == vita - n.attack_damage, "se resta nella zona rossa perde il danno del nemico")
	check(not is_instance_valid(n._indicatore), "la zona rossa sparisce dopo il colpo")
	# Secondo colpo: il giocatore esce dalla zona prima dell'impatto.
	await _attendi(g.invulnerabilita_dopo_colpo + 0.1)
	g.health.reset()
	n._pausa_attacco = 0.0
	n._guarda_verso(g.global_position)
	n._inizia_attacco()
	g.global_position += Vector3(4, 0, 0)
	g._appoggia()
	await _attendi(n.preavviso + 0.15)
	check(g.health.current == g.health.max_health, "uscendo dalla zona rossa il colpo va a vuoto")
	# Un colpo del giocatore interrompe la carica, ma subito dopo il nemico incassa senza fermarsi.
	await _attendi(0.6)
	n._pausa_attacco = 0.0
	n._resistenza = 0.0
	n._inizia_attacco()
	n.take_damage(1, g.global_position)
	check(n.stato == Enemy.Stato.CARICA and is_instance_valid(n._indicatore), "un colpo normale non interrompe la carica")
	n.take_damage(1, g.global_position, true)
	check(n.stato == Enemy.Stato.COLPITO and not is_instance_valid(n._indicatore), "un colpo pesante o critico interrompe la carica")
	check(n._resistenza > 0.0, "dopo uno stordimento il nemico resiste per un po'")
	n.health.reset()


func _test_bottino(g: Player, n: Enemy) -> void:
	print("Bottino")
	# Senza tabella in data/bottino/nemici.json valgono gli elenchi del nemico (qui: un ferro sicuro).
	n.tabella_bottino = &"nessuna_tabella"
	n.probabilita_bottino = PackedFloat32Array([1.0, 0.0])
	var prima: int = GameState.inventory.count(&"ferro_grezzo")
	g.global_position = Vector3(-8, 0, 8)
	g._appoggia()
	n.global_position = g.global_position + Vector3(0, 0, -2.0)
	n._appoggia()
	n.health.reset()
	n.take_damage(99, g.global_position)
	check(not n.is_alive(), "il nemico è sconfitto")
	await get_tree().process_frame
	var mucchi: Array[Node] = get_tree().get_nodes_in_group(MucchioBottino.GRUPPO_MUCCHI)
	check(mucchi.size() == 1, "il nemico lascia a terra i suoi resti")
	# Il giocatore ci passa accanto: niente finisce nello zaino da solo.
	g.global_position = n.global_position + Vector3(0.8, 0, 0)
	g._appoggia()
	await _attendi(1.0)
	check(GameState.inventory.count(&"ferro_grezzo") == prima, "passandoci vicino il bottino NON entra da solo nello zaino")
	if mucchi.size() == 1:
		var resti: MucchioBottino = mucchi[0] as MucchioBottino
		check(Interagibile.piu_vicino(get_tree(), g.global_position) == resti and resti.testo_interazione == "Saccheggia", "vicino ai resti compare 'Saccheggia'")
		resti.interagisci(g)
		check(_prendi_tutto(), "si apre la schermata di loot e si preme 'Prendi tutto'")
	await get_tree().process_frame
	check(GameState.inventory.count(&"ferro_grezzo") == prima + 1, "saccheggiando, l'oggetto finisce nello zaino")
	await get_tree().process_frame
	check(get_tree().get_nodes_in_group(MucchioBottino.GRUPPO_MUCCHI).is_empty(), "svuotati, i resti spariscono")


func _test_pozione(g: Player) -> void:
	print("Pozione rapida")
	await _attendi(g.invulnerabilita_dopo_colpo)
	g._invulnerabile = 0.0
	g.health.reset()
	GameState.inventory.add_item_by_id(&"pozione_cura", 2)
	g.usa_pozione()
	check(GameState.inventory.count(&"pozione_cura") == 2, "con la vita piena la pozione non si consuma")
	g.take_damage(2, g.global_position + Vector3.FORWARD)
	g.usa_pozione()
	check(g.health.current == g.health.max_health and GameState.inventory.count(&"pozione_cura") == 1, "la pozione rapida cura e se ne consuma una")
	# Barra rapida in basso al centro: la pozione sempre, le bende solo quando ce ne sono.
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	var bende: TouchScreenButton = hud.find_child("Rapida1", false, false) as TouchScreenButton if hud != null else null
	check(bende != null and not bende.visible, "senza bende la loro casella nella barra rapida non c'è")
	GameState.inventory.add_item_by_id(&"bende", 2)
	await get_tree().process_frame
	check(bende != null and bende.visible, "con le bende nello zaino compare la loro casella")
	var pozione: TouchScreenButton = hud.get_node(^"PotionButton") as TouchScreenButton
	var area: Vector2 = hud.get_viewport().get_visible_rect().size
	var centro_pozione: Vector2 = pozione.position + pozione.texture_normal.get_size() * pozione.scale / 2.0
	check(absf(centro_pozione.y - (area.y - 66.0)) < 2.0 and centro_pozione.x < area.x * 0.5, "la barra rapida sta in basso al centro (pozione a sinistra delle bende)")
	g._invulnerabile = 0.0
	g.take_damage(2, g.global_position + Vector3.FORWARD)
	hud.call(&"_usa_consumabile", &"bende")
	check(GameState.inventory.count(&"bende") == 1 and g.health.current == g.health.max_health, "toccare le bende nella barra rapida cura e ne consuma una")


func _test_caduta(g: Player, main: Node) -> void:
	print("Caduta e ritorno all'accampamento")
	g.global_position = Vector3(10, 0, 10)
	g._appoggia()
	var zaino: int = GameState.inventory.count(&"ferro_grezzo")
	while g.is_alive():
		g._invulnerabile = 0.0
		g.take_damage(25, g.global_position + Vector3.FORWARD)
	check(g.is_morto(), "a vita zero il giocatore cade")
	var comandi: Node = main.get_node(^"ComandiCombattimento")
	var schermata: Control = comandi.get_node(^"SchermataCaduta") as Control
	await _attendi(1.6)
	check(schermata.visible, "compare la schermata 'Sei caduto'")
	(comandi.get_node(^"SchermataCaduta/Riquadro/Ritorno") as Button).pressed.emit()
	await get_tree().physics_frame
	check(g.is_alive() and g.health.current == g.health.max_health, "si torna in vita con la vita piena")
	check(Vector2(g.global_position.x, g.global_position.z).length() < 1.0, "si torna all'accampamento")
	check(g.is_invulnerabile(), "appena tornati si è protetti per qualche secondo")
	check(GameState.inventory.count(&"ferro_grezzo") == zaino, "lo zaino resta intatto")
	await _attendi(0.5)
	check(not schermata.visible, "la schermata si chiude")


## Un ostacolo tondo abbastanza grande lontano dal campo, per provare l'aggiramento.
func _ostacolo_grande() -> CollisionShape3D:
	var migliore: CollisionShape3D = null
	for corpo: Node in get_tree().root.find_children("Ostacoli", "StaticBody3D", true, false):
		for figlio: Node in corpo.get_children():
			var forma: CollisionShape3D = figlio as CollisionShape3D
			if forma == null or not forma.shape is CylinderShape3D:
				continue
			var r: float = (forma.shape as CylinderShape3D).radius
			var p: Vector3 = forma.global_position
			if r < 1.0 or r > 3.0 or Vector2(p.x, p.z).distance_to(Vector2(1.5, -1.5)) < 14.0 + r + 4.0 or absf(p.x) > 26.0 or absf(p.z) > 16.0:
				continue
			if migliore == null or r > (migliore.shape as CylinderShape3D).radius:
				migliore = forma
	return migliore


## Titoli dei banner a schermo o in coda.
func _banner() -> Array[String]:
	var titoli: Array[String] = []
	if not Interfaccia.avvisi.testo_banner().is_empty():
		titoli.append(Interfaccia.avvisi.testo_banner())
	for voce: Dictionary in Interfaccia.avvisi._coda:
		titoli.append(str(voce["testo"]))
	return titoli


func _test_annuncio_boss(g: Player, comune: Enemy, main: Node) -> void:
	print("Annuncio del mini-boss")
	Interfaccia.avvisi.entra_in_gioco()
	g.global_position = Vector3(-20, 0, 12)
	comune.stato = Enemy.Stato.VAGA
	comune._calma = 0.0
	comune.allerta()
	check(_banner().is_empty(), "un nemico comune che si accorge del giocatore non fa annunci")
	var boss: Enemy = (load("res://scenes/enemies/guardiano_del_tumulo.tscn") as PackedScene).instantiate() as Enemy
	boss.position = Vector3(-26, 0, 16)
	main.get_node("SnowyValley").add_child(boss)
	await _attendi(0.1)
	boss.stato = Enemy.Stato.VAGA
	boss._calma = 0.0
	boss._ultimo_annuncio = -1.0
	Interfaccia.avvisi.entra_in_gioco()
	boss.allerta()
	check(_banner() == ["Guardiano del tumulo"] and not Interfaccia.avvisi._banner_sotto.text.is_empty(), "il Guardiano si annuncia con nome e consiglio quando si accorge del giocatore")
	Interfaccia.avvisi.entra_in_gioco()
	boss.stato = Enemy.Stato.VAGA
	boss._calma = 0.0
	boss.allerta()
	check(_banner().is_empty(), "perso e ritrovato subito non si annuncia di nuovo")
	g.rendi_invulnerabile(3.0)
	boss.take_damage(99999, g.global_position, true)
	await _attendi(0.1)
	check(_banner().has("Guardiano del tumulo sconfitto"), "alla sconfitta un banner lo dice")
	boss.queue_free()
	for mucchio: Node in get_tree().get_nodes_in_group(MucchioBottino.GRUPPO_MUCCHI):
		mucchio.queue_free()
	await _attendi(0.1)


func _test_ia(g: Player, n: Enemy) -> void:
	print("IA dei nemici")
	var nav: NavigazioneNemici = get_tree().get_first_node_in_group(NavigazioneNemici.GRUPPO) as NavigazioneNemici
	check(nav != null and nav.is_pronta(), "la mappa dei passaggi è pronta")
	var ostacolo: CollisionShape3D = _ostacolo_grande()
	check(ostacolo != null, "nella valle c'è un ostacolo tondo su cui provare")
	if nav != null and ostacolo != null:
		var c: Vector3 = ostacolo.global_position
		var r: float = (ostacolo.shape as CylinderShape3D).radius
		var da: Vector3 = nav.punto_valido(c + Vector3(-(r + 1.5), 0, 0))
		var a: Vector3 = nav.punto_valido(c + Vector3(r + 1.5, 0, 0))
		var strada: PackedVector2Array = nav.percorso(da, a)
		var dentro: bool = false
		for i: int in strada.size() - 1:
			for k: int in 10:
				if strada[i].lerp(strada[i + 1], k / 10.0).distance_to(Vector2(c.x, c.z)) < r * 0.95:
					dentro = true
		check(strada.size() > 2 and not dentro, "il percorso gira attorno all'ostacolo invece di attraversarlo")
		# Il nemico deve raggiungere il giocatore dall'altra parte dell'ostacolo.
		n._calma = 0.0
		n.health.reset()
		n._spawn_position = da
		n.global_position = da
		n._appoggia()
		n._cambia_stato(Enemy.Stato.VAGA)
		g.global_position = a
		g._appoggia()
		g.health.reset()
		g.rendi_invulnerabile(20.0)
		var vicino: bool = false
		for passo: int in 60:
			await _attendi(0.1)
			if n.global_position.distance_to(g.global_position) < n.stop_distance + 0.6:
				vicino = true
				break
		check(vicino, "il nemico aggira l'ostacolo e raggiunge il giocatore")
	# Rinuncia: il giocatore scappa lontano e il nemico torna al suo posto.
	n._calma = 0.0
	n._cambia_stato(Enemy.Stato.INSEGUE)
	g.global_position = n._spawn_position + Vector3(0, 0, 0)
	g.global_position = nav.punto_valido(n.global_position + (Vector3(30, 0, 0) if n.global_position.x < 0 else Vector3(-30, 0, 0))) if nav != null else n.global_position + Vector3(30, 0, 0)
	g._appoggia()
	await _attendi(Enemy.PAZIENZA + 0.4)
	check(n.stato == Enemy.Stato.RITORNA or n.stato == Enemy.Stato.VAGA, "se il giocatore scappa lontano il nemico rinuncia e torna indietro")
	# Allerta del gruppo: colpito da lontano, avvisa i compagni vicini.
	g._invulnerabile = 0.0
	g.health.reset()
	n.health.reset()
	n._cambia_stato(Enemy.Stato.VAGA)
	n.allerta(true)
	check(n.stato == Enemy.Stato.ALLERTA, "quando si accorge del giocatore il nemico si ferma un attimo in allerta")
	n.calma(0.5)
	await _attendi(0.6)
	await _test_zona_sicura(g, n, nav)


func _test_zona_sicura(g: Player, n: Enemy, nav: NavigazioneNemici) -> void:
	print("Accampamento sicuro")
	check(nav != null and nav.raggio_sicuro > 0.0, "la valle ha una zona sicura attorno all'accampamento (dati della zona)")
	if nav == null:
		return
	var nemici_dentro: int = 0
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		if nav.in_zona_sicura((e as Enemy)._spawn_position, 4.0):
			nemici_dentro += 1
	check(nemici_dentro == 0, "nessun nemico nasce dentro o vicino all'accampamento")
	var c: Vector3 = Vector3(nav.centro_sicuro.x, 0, nav.centro_sicuro.y)
	var fuori: Vector3 = c + Vector3(nav.raggio_sicuro + 2.0, 0, 0)
	var strada: PackedVector2Array = nav.percorso(fuori, c)
	check(strada.is_empty() or Vector2(strada[strada.size() - 1]).distance_to(nav.centro_sicuro) > nav.raggio_sicuro - 0.5, "i percorsi dei nemici non entrano nell'accampamento")
	# Il giocatore appena dentro il limite: il nemico appena fuori non lo attacca e se ne va.
	g.global_position = c + Vector3(nav.raggio_sicuro - 1.0, 0, 0)
	g._appoggia()
	g.health.reset()
	g._invulnerabile = 0.0
	n.health.reset()
	n._calma = 0.0
	n._spawn_position = c + Vector3(nav.raggio_sicuro + 6.0, 0, 0)
	n.global_position = c + Vector3(nav.raggio_sicuro + 2.0, 0, 0)
	n._appoggia()
	n._cambia_stato(Enemy.Stato.VAGA)
	await _attendi(0.6)
	check(n.stato == Enemy.Stato.VAGA, "con il giocatore nell'accampamento il nemico non si accorge di lui")
	n._cambia_stato(Enemy.Stato.INSEGUE)
	await _attendi(0.3)
	check(n.stato == Enemy.Stato.RITORNA, "chi insegue rinuncia appena il giocatore entra nell'accampamento")
	await _attendi(1.5)
	check(g.health.current == g.health.max_health, "nell'accampamento il giocatore non viene colpito")
	# Il manichino d'allenamento si può colpire.
	var manichino: Node3D = get_tree().get_first_node_in_group(&"bersagli") as Node3D
	check(manichino != null and nav.in_zona_sicura(manichino.global_position), "nell'accampamento c'è un manichino d'allenamento")
	if manichino != null:
		g.global_position = manichino.global_position + Vector3(-1.5, 0, 0)
		g._appoggia()
		g._cooldown_left = 0.0
		g.attack()
		await _attendi(g.durata_attacco + 0.1)
		check(g.direzione.dot(Vector3.RIGHT) > 0.9, "l'attacco si gira da solo verso il manichino")


func _test_ricomparsa(g: Player, n: Enemy) -> void:
	print("Ricomparsa dei nemici")
	check(n.respawn_time >= 120.0, "un nemico sconfitto ricompare solo dopo minuti (%d s)" % int(n.respawn_time))
	await _attendi(1.0)
	check(n.stato == Enemy.Stato.MORTO, "non ricompare subito")
	# Tempo scaduto ma giocatore vicino: aspetta.
	n.respawn_time = 0.5
	g.global_position = n._spawn_position + Vector3(2, 0, 0)
	g._appoggia()
	g.camera.riallinea()
	await _attendi(1.5)
	check(n.stato == Enemy.Stato.MORTO, "con il giocatore vicino non ricompare")
	# Giocatore lontano e punto fuori dall'inquadratura: ricompare.
	var nav: NavigazioneNemici = get_tree().get_first_node_in_group(NavigazioneNemici.GRUPPO) as NavigazioneNemici
	var lontano: Vector3 = n._spawn_position + (Vector3(40, 0, 0) if n._spawn_position.x < 0 else Vector3(-40, 0, 0))
	g.global_position = nav.punto_valido(lontano) if nav != null else lontano
	g._appoggia()
	g.camera.riallinea()
	await _attendi(1.5)
	check(n.stato != Enemy.Stato.MORTO and n.is_alive(), "con il giocatore lontano e fuori vista ricompare al suo posto")
	n.respawn_time = 300.0


## Arma a due mani: toglie lo scudo, colpisce più lento e più largo, ogni colpo interrompe la carica.
func _test_due_mani(g: Player, n: Enemy) -> void:
	print("Ascia a due mani")
	var ascia: ItemData = ItemDatabase.get_item(&"ascia_da_guerra")
	var scudo: ItemData = ItemDatabase.get_item(&"scudo_di_betulla")
	check(ascia != null and ascia.due_mani and ascia.equip_slot == &"arma", "l'ascia da guerra è un'arma a due mani")
	GameState.inventory.add_item(scudo, 1)
	check(Spedizione.equipaggia(scudo) and not g.a_due_mani(), "con lo scudo al braccio si colpisce a una mano")
	var a_una_mano: int = Bilanciamento.attacco_giocatore()
	GameState.inventory.add_item(ascia, 1)
	check(Spedizione.equipaggia(ascia), "si può indossare l'ascia da guerra")
	check(Spedizione.pezzo_in(&"scudo") == null and GameState.inventory.count(&"scudo_di_betulla") == 1, "lo scudo torna nello zaino da solo")
	check(g.a_due_mani() and is_instance_valid(g._arma_due_mani) and g._arma_due_mani.visible, "il giocatore impugna l'ascia a due mani")
	var spada: Node3D = g.modello.find_child("Sword_Bronze", true, false) as Node3D
	check(spada != null and not spada.visible, "la spada di base sparisce dalla mano")
	check(Bilanciamento.attacco_giocatore() > a_una_mano, "fa più danno a colpo (%d contro %d)" % [Bilanciamento.attacco_giocatore(), a_una_mano])
	var colpi_gola: int = ceili(float(Bilanciamento.nemico(&"draugr")["vita"]) * Bilanciamento.moltiplicatore(2, "vita") / float(Bilanciamento.attacco_giocatore()))
	check(colpi_gola >= 2 and colpi_gola <= 4, "un draugr della Gola cade in %d colpi (2-4: forte ma non in un colpo)" % colpi_gola)
	# Danno al secondo: più lenta della serie a una mano (due colpi più il pesante). Col bot, a 24 di bonus e 0,85 s
	# di pausa chi preme solo attacco ripuliva la Gola senza farsi toccare: i numeri di adesso vengono da lì.
	var dps_due: float = float(Bilanciamento.attacco_giocatore()) / g.due_mani_pausa
	var ferro: int = int(Bilanciamento.giocatore()["danno_senza_arma"]) + ItemDatabase.get_item(&"ascia_di_ferro").attack_bonus
	var dps_una: float = float(ferro) * (2.0 + g.moltiplicatore_colpo_pesante) / (3.0 * maxf(g.attack_cooldown, g.durata_attacco))
	check(dps_due >= dps_una * 0.5 and dps_due < dps_una, "meno danno al secondo dell'ascia di ferro (%.1f contro %.1f): in cambio colpi larghi che interrompono sempre" % [dps_due, dps_una])
	# Un colpo vero: lento, largo, interrompe la carica.
	await _attendi(1.0)
	n.health.reset()
	n._respawn() if n.stato == Enemy.Stato.MORTO else null
	g.global_position = Vector3(-8, 0, 8)
	g._appoggia()
	g.direzione = Vector3(0, 0, -1)
	n.global_position = g.global_position + Vector3(1.6, 0, -2.4)
	n._appoggia()
	n._calma = 0.0
	n._pausa_attacco = 0.0
	n._resistenza = 0.0
	n._guarda_verso(g.global_position)
	n._inizia_attacco()
	var vita: int = n.health.current
	g.rendi_invulnerabile(3.0)
	g.attack()
	await _attendi(g.momento_colpo + 0.08)
	check(n.health.current == vita, "il colpo a due mani arriva più tardi di quello a una mano")
	await _attendi(g.due_mani_momento - g.momento_colpo + 0.1)
	check(n.health.current < vita, "arriva anche su un nemico di lato che la spada non prenderebbe (vita %d → %d)" % [vita, n.health.current])
	check(n.stato == Enemy.Stato.COLPITO, "ogni colpo a due mani interrompe il nemico che carica (stato %d)" % n.stato)
	await _attendi(g.due_mani_durata)
	# Lo scudo manda via l'ascia.
	check(Spedizione.equipaggia(scudo), "si può rimettere lo scudo")
	check(not g.a_due_mani() and GameState.inventory.count(&"ascia_da_guerra") == 1 and spada.visible and not g._arma_due_mani.visible, "con lo scudo l'ascia da guerra torna nello zaino e in mano torna la spada")
	Spedizione.togli_equip(&"scudo")
	n.health.reset()
