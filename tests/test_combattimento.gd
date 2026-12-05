extends Node
## Test automatici del combattimento nella valle vera, senza grafica: danni, invulnerabilità,
## schivata, attacco nemico annunciato, caduta e ritorno all'accampamento, bottino e pozione.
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
	var giocatore: Player = get_tree().get_first_node_in_group(&"player") as Player
	var nemici: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	check(giocatore != null and nemici.size() > 1, "valle caricata con giocatore e nemici")
	# Resta un solo nemico, lontano, per avere prove ripetibili.
	var nemico: Enemy = nemici[0] as Enemy
	for altro: Node in nemici.slice(1):
		altro.queue_free()
	nemico.global_position = Vector3(-20, 0, 15)
	nemico.calma(1.0)
	await _attendi(0.1)

	await _test_danni(giocatore)
	await _test_schivata(giocatore)
	await _test_attacco_nemico(giocatore, nemico)
	await _test_bottino(giocatore, nemico)
	await _test_pozione(giocatore)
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
	check(g.health.current == vita - 1, "se resta nella zona rossa viene colpito")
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
	check(n.stato == Enemy.Stato.COLPITO and not is_instance_valid(n._indicatore), "colpire il nemico mentre carica lo interrompe")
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


func _test_caduta(g: Player, main: Node) -> void:
	print("Caduta e ritorno all'accampamento")
	g.global_position = Vector3(10, 0, 10)
	g._appoggia()
	var zaino: int = GameState.inventory.count(&"ferro_grezzo")
	while g.is_alive():
		g._invulnerabile = 0.0
		g.take_damage(1, g.global_position + Vector3.FORWARD)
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
