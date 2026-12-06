extends Node
## Test automatici della seconda zona (Gola di Frassino) e del viaggio, senza grafica: si arriva già in spedizione,
## rischio arancione, punti raggiungibili, segreti, ritorno col corno e dopo una caduta alla scena dell'accampamento.
## Uso: godot --headless --path . res://tests/test_gola.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const ZONA: StringName = &"gola_di_frassino"

var _failures: int = 0
var _checks: int = 0
var _ritorni: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	Spedizione.imposta_seme(11)
	check(not Mondo.sbloccata(ZONA) and not Mondo.puo_viaggiare(ZONA), "all'inizio la gola è chiusa e non ci si può viaggiare")
	Incarichi.completati.append(str((Spedizione.dati_zona(ZONA)["sblocco"] as Dictionary)["incarico"]))
	check(Mondo.giocabile(ZONA) and Mondo.puo_viaggiare(ZONA) and Mondo.lontana(ZONA) and not Mondo.lontana(Mondo.casa()), "finito l'incarico è aperta, costruita e lontana dal campo")
	Spedizione.parti(Mondo.casa())
	check(not Mondo.puo_viaggiare(ZONA), "da una spedizione non si viaggia: prima si torna al campo")
	Spedizione.rientra_a_piedi()
	var scena: Node = (load(str(Spedizione.dati_zona(ZONA)["scena"])) as PackedScene).instantiate()
	add_child(scena)
	await _attendi(0.3)
	var giocatore: Player = get_tree().get_first_node_in_group(&"player") as Player
	var zona: SpedizioneZona = scena.get_node("SpedizioneGola") as SpedizioneZona
	var terreno: Valle = get_tree().get_first_node_in_group(&"terreno") as Valle
	check(giocatore != null and zona != null and terreno != null and not zona.ha_campo, "gola caricata con giocatore, terreno e nodo della spedizione")
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == ZONA, "arrivando si è già in spedizione nella gola")
	check(Spedizione.rischio_zona() == 2 and not Spedizione.morte_protetta(), "zona arancione: qui la caduta costa")
	check(not terreno.con_accampamento and terreno.get_node_or_null("Lago") == null, "niente accampamento né lago: è un'altra zona fatta con lo stesso generatore")
	_test_nemici(giocatore)
	_test_punti(scena, zona, terreno, giocatore)
	await _test_segreto(giocatore, zona)
	await _test_caduta(giocatore, zona)
	await _test_corno(giocatore, zona)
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


func _attendi(secondi: float) -> void:
	await get_tree().create_timer(secondi, true, false, true).timeout


func _test_nemici(g: Player) -> void:
	print("Nemici della gola")
	var nemici: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	check(nemici.size() >= 8, "ci sono almeno otto nemici")
	var vicino: float = INF
	var draugr: Enemy = null
	for nodo: Node in nemici:
		var nemico: Enemy = nodo as Enemy
		vicino = minf(vicino, nemico.global_position.distance_to(g.global_position))
		if nemico.tipo() == &"draugr":
			draugr = nemico
	check(vicino > 9.0, "nessun nemico addosso al punto d'arrivo (il più vicino è a %.1f m)" % vicino)
	var base: Dictionary = Bilanciamento.nemico(&"draugr")
	check(draugr != null and draugr.health.max_health == roundi(float(base["vita"]) * Bilanciamento.moltiplicatore(2, "vita")), "i draugr hanno la vita del rischio arancione")
	var colpi: float = ceilf(float(draugr.health.max_health) / 14.0)
	check(colpi >= 3.0 and colpi <= 6.0, "con l'arma di ferro un draugr cade in %d colpi" % int(colpi))


func _test_punti(scena: Node, zona: SpedizioneZona, terreno: Valle, g: Player) -> void:
	print("Punti della gola")
	var nomi: Dictionary = {}
	var uscite: int = 0
	for gruppo: Node in [zona, scena.get_node("RaccoltaGola")]:
		for nodo: Node in gruppo.get_children():
			var punto: Node3D = nodo as Node3D
			if punto == null:
				continue
			var dentro: bool = terreno.distanza_dal_bordo(punto.global_position.x, punto.global_position.z) < -1.0
			var libero: bool = true
			for altro: Node in zona.get_children() + scena.get_node("RaccoltaGola").get_children():
				if altro is Node3D and altro != punto and (altro as Node3D).global_position.distance_to(punto.global_position) < 2.5:
					libero = false
			var a_terra: bool = absf(punto.global_position.y - terreno.altezza_in(punto.global_position)) < 0.6
			check(dentro and libero and a_terra, "%s è raggiungibile (dentro la gola, a terra, non addosso ad altro)" % punto.name)
			nomi[punto.name] = true
			if punto is PuntoEstrazione:
				uscite += 1
	check(uscite == 2, "due pietre del corno")
	check(terreno.distanza_dal_bordo(g.global_position.x, g.global_position.z) < -2.0, "il punto d'arrivo è dentro la gola")
	var materiali: Dictionary = {}
	for nodo: Node in scena.get_node("RaccoltaGola").get_children():
		materiali[(nodo as NodoRaccolta).tipo] = true
	check(materiali.has(&"vena_di_ferro") and materiali.size() >= 4, "si raccoglie ferro e altri tre tipi di risorsa")
	var elencati: Array = Spedizione.dati_zona(ZONA).get("segreti", [])
	var in_scena: Array = []
	for nodo: Node in get_tree().get_nodes_in_group(Segreto.GRUPPO):
		in_scena.append(String((nodo as Segreto).id))
	elencati.sort()
	in_scena.sort()
	check(elencati == in_scena and in_scena.size() == 2 and Mondo.segreti(ZONA) == Vector2i(0, 2), "i due segreti della scena sono quelli elencati nei dati")


func _test_segreto(g: Player, zona: SpedizioneZona) -> void:
	print("Segreto nella gola")
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		nemico.queue_free()
	await _attendi(0.1)
	var segreto: Segreto = zona.get_node("SegretoDellaNicchia") as Segreto
	g.global_position = segreto.global_position + Vector3(1.5, 0, 0)
	await _attendi(0.2)
	check(segreto.stato() == Segreto.TROVATO and Mondo.segreti(ZONA) == Vector2i(1, 2), "arrivandoci vicino lo si scopre, e la mappa lo conta")
	segreto._mucchio.prendi_tutto()
	check(GameState.inventory.count(&"lingotto_di_ferro") >= 3, "il bottino del segreto è nello zaino")


func _test_caduta(g: Player, zona: SpedizioneZona) -> void:
	print("Caduta nella gola")
	check(g.is_connected(&"rinato", Mondo.torna_a_casa), "dopo la schermata di sconfitta si torna alla scena dell'accampamento")
	g.disconnect(&"rinato", Mondo.torna_a_casa)
	g.rinato.connect(func() -> void: _ritorni += 1)
	var lingotti: int = GameState.inventory.count(&"lingotto_di_ferro")
	g.rendi_invulnerabile(0.0)
	g.take_damage(9999, g.global_position + Vector3.FORWARD)
	await _attendi(0.2)
	check(g.is_morto() and Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "caduto: la spedizione finisce")
	check(lingotti > 0 and GameState.inventory.count(&"lingotto_di_ferro") == 0 and Spedizione.ha_sacco(ZONA), "zona non protetta: lo zaino resta in un sacco dove si è caduti")
	g.rinasci()
	await _attendi(0.2)
	check(_ritorni == 1, "risvegliandosi parte il ritorno a casa")
	# Di nuovo in viaggio verso la gola: il sacco è ancora lì.
	Spedizione.parti(ZONA)
	await _attendi(0.2)
	var sacco: SaccoCaduto = null
	for nodo: Node in zona.get_children():
		if nodo is SaccoCaduto:
			sacco = nodo as SaccoCaduto
	check(sacco != null and sacco.is_in_group(Interagibile.GRUPPO), "tornando nella gola il sacco si può riprendere")
	if sacco != null:
		sacco.interagisci(g)
		await _attendi(0.2)
	check(GameState.inventory.count(&"lingotto_di_ferro") == lingotti, "ripreso il sacco i lingotti tornano nello zaino")


func _test_corno(g: Player, zona: SpedizioneZona) -> void:
	print("Ritorno col corno dalla gola")
	var pietra: PuntoEstrazione = zona.get_node("PietraDelCornoNord") as PuntoEstrazione
	pietra.durata_resistenza = 1.0
	# Il ritorno vero cambia scena: qui si conta la chiamata al posto del cambio.
	Spedizione.rientrata.disconnect(zona._al_rientro)
	Spedizione.rientrata.connect(func(_r: Dictionary) -> void: _ritorni += 10)
	g.global_position = pietra.global_position + Vector3(1.2, 0, 0.6)
	await _attendi(0.2)
	check(Interagibile.piu_vicino(get_tree(), g.global_position) == pietra, "alla pietra a nord si può suonare il corno")
	var lingotti: int = GameState.inventory.count(&"lingotto_di_ferro")
	g.rendi_invulnerabile(5.0)
	pietra.interagisci(g)
	await _attendi(1.6)
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO and _ritorni == 11, "resistito: la spedizione finisce e parte il ritorno a casa")
	check(Spedizione.magazzino.count(&"lingotto_di_ferro") >= lingotti and GameState.inventory.count(&"lingotto_di_ferro") == 0, "i materiali sono passati in magazzino")
	check(get_tree().get_nodes_in_group(&"enemies").is_empty(), "l'ondata è sparita")
