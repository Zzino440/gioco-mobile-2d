extends Node
## Test delle abilità attive, senza grafica: dati, sblocco con l'incarico, scudo richiesto, ricarica,
## carica con lo scudo (scatto, danno, interruzione della carica nemica), pulsante.
## Uso: godot --headless --path . res://tests/test_abilita.tscn

const CARICA: StringName = &"carica_con_lo_scudo"
const URLO: StringName = &"urlo_di_guerra"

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
	var g: Player = get_tree().get_first_node_in_group(&"player") as Player
	var nemico: Enemy = null
	for candidato: Node in get_tree().get_nodes_in_group(&"enemies"):
		if nemico == null and (candidato as Enemy).tipo() == &"draugr":
			nemico = candidato as Enemy
		else:
			candidato.queue_free()
	check(g != null and nemico != null, "valle caricata con giocatore e un draugr")
	await _attendi(0.1)

	print("Dati")
	check(Abilita.elenco().has(CARICA), "la carica con lo scudo esiste")
	for id: StringName in Abilita.elenco():
		var d: Dictionary = Abilita.dati(id)
		check(str(d.get("nome", "")).length() > 3 and str(d.get("descrizione", "")).length() > 10, "%s: nome e descrizione" % id)
		check(InputMap.has_action(StringName(str(d.get("tasto", "")))) and Abilita.del_tasto(StringName(str(d["tasto"]))) == id, "%s: il tasto è un'azione di input, una per abilità" % id)
		check(float(d.get("ricarica", 0.0)) >= 4.0 and float(d.get("ricarica", 0.0)) <= 30.0, "%s: ricarica tra 4 e 30 secondi" % id)
		var sblocco: Dictionary = d.get("sblocco", {})
		check(not sblocco.has("incarico") or not Incarichi.dati(StringName(str(sblocco["incarico"]))).is_empty(), "%s: l'incarico che la sblocca esiste" % id)
		check(sblocco.is_empty() or str(d.get("come_sbloccare", "")).length() > 10, "%s: dice come si sblocca" % id)
	var numeri: Dictionary = Abilita.dati(CARICA)
	# Curva: un colpo forte ma non risolutivo (meno del colpo pesante x2), uno scatto più corto di due rotolate.
	check(float(numeri["moltiplicatore_danno"]) > 1.0 and float(numeri["moltiplicatore_danno"]) <= float(Bilanciamento.giocatore()["moltiplicatore_colpo_pesante"]), "la carica colpisce più di un colpo normale e non più del colpo pesante")
	check(float(numeri["distanza"]) >= 3.0 and float(numeri["distanza"]) <= 7.0, "lo scatto è tra 3 e 7 metri")

	print("Sblocco")
	var pulsante: PulsanteRotondo = main.find_child("PulsanteAbilita1", true, false) as PulsanteRotondo
	check(pulsante != null and not pulsante.visible, "all'inizio il pulsante dell'abilità non si vede")
	check(not Abilita.sbloccata(CARICA) and not Abilita.pronta(CARICA) and not Abilita.usa(CARICA), "all'inizio non è sbloccata e non si può usare")
	var sbloccate: Array[StringName] = []
	var ascolto: Callable = func(id: StringName) -> void: sbloccate.append(id)
	Abilita.abilita_sbloccata.connect(ascolto)
	var incarico: StringName = StringName(str(numeri["sblocco"]["incarico"]))
	Incarichi.completati.append(String(incarico))
	Incarichi.incarico_completato.emit(incarico, {})
	check(sbloccate == [CARICA] and Abilita.sbloccata(CARICA) and GameState.has_flag("abilita:%s" % CARICA), "finito l'incarico l'abilità si sblocca e lo si segnala")
	check(Abilita.controlla_sblocchi().is_empty() and sbloccate.size() == 1, "non lo si annuncia due volte")
	Abilita.abilita_sbloccata.disconnect(ascolto)
	check(not Abilita.disponibile(CARICA) and not pulsante.visible, "senza scudo indossato non è disponibile")
	GameState.inventory.add_item(ItemDatabase.get_item(&"scudo_di_betulla"), 1)
	Spedizione.equipaggia(ItemDatabase.get_item(&"scudo_di_betulla"))
	await _attendi(0.1)
	check(Abilita.disponibile(CARICA) and Abilita.pronta(CARICA), "con lo scudo indossato è pronta")
	var tasto_hud: TouchScreenButton = main.find_child("AbilitaButton", true, false) as TouchScreenButton
	check(tasto_hud != null and tasto_hud.visible, "e il tasto dell'Hud compare")
	check(not pulsante.visible, "il pulsante provvisorio lascia il posto a quello dell'Hud")

	print("Carica con lo scudo")
	g.global_position = Vector3(-20, 0, 15)
	g._appoggia()
	nemico.global_position = g.global_position + Vector3(3.5, 0, 0)
	nemico.calma(5.0)
	await _attendi(0.1)
	var vita: int = nemico.health.current
	var partenza: Vector3 = g.global_position
	_premi(&"abilita_1")
	await _attendi(0.1)
	check(g.stato == Player.Stato.CARICA, "premuto il tasto parte la carica")
	check(g.is_invulnerabile() == (float(numeri.get("invulnerabilita", 0.0)) > 0.0), "la carica protegge solo se i dati lo dicono (oggi no: la schivata difende, la carica attacca)")
	check(g.direzione.dot(Vector3.RIGHT) > 0.9, "la carica punta da sola al nemico vicino")
	await _attendi(0.5)
	var atteso: int = roundi(Bilanciamento.attacco_giocatore() * float(numeri["moltiplicatore_danno"]))
	check(g.stato == Player.Stato.LIBERO and g.global_position.distance_to(partenza) > 1.5, "finita la carica il giocatore si è spostato ed è libero")
	check(vita - nemico.health.current == atteso, "il nemico travolto prende il danno dell'arma x%.1f una volta sola (%d)" % [float(numeri["moltiplicatore_danno"]), vita - nemico.health.current])
	check(Abilita.ricarica(CARICA) > 0.8 and not Abilita.pronta(CARICA), "parte la ricarica")
	await _attendi(0.1)
	check(float(main.find_child("Hud", true, false).call(&"ricarica_mostrata", &"abilita_1")) > 0.8, "il tasto dell'Hud mostra lo spicchio della ricarica")
	_premi(&"abilita_1")
	await _attendi(0.15)
	check(g.stato != Player.Stato.CARICA, "durante la ricarica il tasto non fa niente")
	Abilita.azzera_ricariche()

	print("Interrompe la carica del nemico")
	nemico.health.reset()
	nemico._resistenza = 0.0
	g.global_position = Vector3(-20, 0, 15)
	nemico.global_position = g.global_position + Vector3(2.5, 0, 0)
	nemico._cambia_stato(Enemy.Stato.CARICA)
	await _attendi(0.05)
	_premi(&"abilita_1")
	await _attendi(0.25)
	check(nemico.stato == Enemy.Stato.COLPITO or not nemico.is_alive(), "il nemico che stava caricando viene fermato")

	print("Senza scudo")
	Abilita.azzera_ricariche()
	Spedizione.togli_equip(&"scudo")
	await _attendi(0.1)
	check(not Abilita.disponibile(CARICA) and not pulsante.visible and not tasto_hud.visible, "tolto lo scudo l'abilità e il pulsante spariscono")
	_premi(&"abilita_1")
	await _attendi(0.1)
	check(g.stato != Player.Stato.CARICA, "e il tasto non fa niente")

	await _test_urlo(g, nemico, main)

	GameState.new_game()
	Incarichi.completati.erase(String(incarico))
	print("\n%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_urlo(g: Player, nemico: Enemy, main: Node) -> void:
	print("Urlo di guerra")
	var numeri: Dictionary = Abilita.dati(URLO)
	var pulsante: PulsanteRotondo = main.find_child("PulsanteAbilita2", true, false) as PulsanteRotondo
	check(float(numeri["stordimento"]) >= 1.0 and float(numeri["stordimento"]) <= 3.0 and float(numeri["stordimento_boss"]) < float(numeri["stordimento"]), "stordisce tra 1 e 3 secondi, i mini-boss di meno")
	check(float(numeri["ricarica"]) >= 4.0 * float(numeri["stordimento"]), "la ricarica è almeno quattro volte lo stordimento: non si tiene un nemico fermo per sempre")
	check(not Abilita.sbloccata(URLO) and pulsante != null and not pulsante.visible, "all'inizio non è sbloccato e il tasto non si vede")
	var segreti: Array = Spedizione.dati_zona(StringName(str(numeri["sblocco"]["segreti_zona"]))).get("segreti", [])
	check(segreti.size() >= 2, "la zona che lo sblocca ha almeno due segreti")
	GameState.set_flag("segreto:%s" % str(segreti[0]), Segreto.TROVATO)
	await _attendi(0.1)
	check(not Abilita.sbloccata(URLO), "con un segreto solo non basta")
	for i: int in range(1, segreti.size()):
		GameState.set_flag("segreto:%s" % str(segreti[i]), Segreto.TROVATO)
	await _attendi(0.1)
	check(Abilita.sbloccata(URLO) and GameState.has_flag("abilita:%s" % URLO), "trovati tutti i segreti della zona l'urlo si sblocca da solo")
	check(Abilita.disponibile(URLO), "non chiede uno scudo: è disponibile con qualunque equipaggiamento")
	await _attendi(0.3)
	var tasto_hud: TouchScreenButton = main.find_child("Abilita2Button", true, false) as TouchScreenButton
	check(tasto_hud != null and tasto_hud.visible, "e il suo tasto compare nell'Hud")
	check(not pulsante.visible, "il pulsante provvisorio lascia il posto a quello dell'Hud")

	nemico.health.reset()
	nemico._resistenza = 0.0
	g.global_position = Vector3(-20, 0, 15)
	g._appoggia()
	nemico.global_position = g.global_position + Vector3(3.0, 0, 0)
	nemico._cambia_stato(Enemy.Stato.CARICA)
	var vita: int = nemico.health.current
	await _attendi(0.05)
	_premi(&"abilita_2")
	await _attendi(0.15)
	check(nemico.stato == Enemy.Stato.COLPITO and nemico.health.current == vita, "il nemico vicino perde la carica e resta stordito, senza danni")
	check(g.stato != Player.Stato.CARICA and not Abilita.pronta(URLO) and Abilita.ricarica(URLO) > 0.9, "il giocatore resta libero e parte la ricarica")
	await _attendi(0.1)
	check(float(main.find_child("Hud", true, false).call(&"ricarica_mostrata", &"abilita_2")) > 0.8, "il tasto dell'Hud mostra lo spicchio della ricarica")
	await _attendi(float(numeri["stordimento"]) * 0.6)
	check(nemico.stato == Enemy.Stato.COLPITO, "a metà del tempo è ancora stordito")
	await _attendi(float(numeri["stordimento"]) * 0.6)
	check(nemico.stato != Enemy.Stato.COLPITO, "finito il tempo si riprende")
	Abilita.azzera_ricariche()
	nemico.global_position = g.global_position + Vector3(float(numeri["raggio"]) + 3.0, 0, 0)
	nemico.calma(0.0)
	nemico._cambia_stato(Enemy.Stato.INSEGUE)
	await _attendi(0.05)
	_premi(&"abilita_2")
	await _attendi(0.15)
	check(nemico.stato != Enemy.Stato.COLPITO, "chi è fuori dal raggio non viene stordito")
	Abilita.azzera_ricariche()


func check(condition: bool, what: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


func _premi(azione: StringName) -> void:
	var giu: InputEventAction = InputEventAction.new()
	giu.action = azione
	giu.pressed = true
	Input.parse_input_event(giu)
	var su: InputEventAction = InputEventAction.new()
	su.action = azione
	su.pressed = false
	Input.parse_input_event.call_deferred(su)


func _attendi(secondi: float) -> void:
	await get_tree().create_timer(secondi, false).timeout
