extends Node
## Test automatici delle due zone nuove delle risorse (Bosco dei Lupi e Pietraia del Tumulo), senza grafica:
## stanno sulla mappa del mondo, chiuse all'inizio, e la loro scena si carica, è verde e protetta, ha il terreno
## fatto col generatore della valle e due pietre del corno raggiungibili per tornare al campo.
## Uso: godot --headless --path . res://tests/test_zone_iniziali.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const ZONE: Array[StringName] = [&"bosco", &"pietraia"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	var zone: Array[StringName] = Mondo.zone()
	check(zone.find(&"bosco") == 1 and zone.find(&"pietraia") == 2 and zone.find(&"gola_di_frassino") == 3, "sulla mappa: valle, bosco, pietraia e poi la gola")
	for id: StringName in ZONE:
		await _prova(id)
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


func _prova(id: StringName) -> void:
	print("Zona %s" % id)
	GameState.new_game()
	var scheda: Dictionary = Mondo.scheda(id)
	check(not scheda["sbloccata"] and not Mondo.puo_viaggiare(id) and not str(scheda["come_sbloccare"]).is_empty(), "all'inizio è chiusa e dice perché")
	check(scheda["colore"] == "verde" and scheda["protetta"], "zona verde: cadendo non si perde niente")
	var sblocco: Dictionary = Spedizione.dati_zona(id)["sblocco"]
	if sblocco.has("flag"):
		GameState.set_flag(str(sblocco["flag"]), true)
	if sblocco.has("incarico"):
		check(not Incarichi.dati(StringName(str(sblocco["incarico"]))).is_empty(), "l'incarico che la apre esiste")
		Incarichi.completati.append(str(sblocco["incarico"]))
	check(Mondo.giocabile(id) and Mondo.puo_viaggiare(id) and Mondo.lontana(id), "aperta la strada ci si può viaggiare dal campo")
	var scena: Node = (load(str(Spedizione.dati_zona(id)["scena"])) as PackedScene).instantiate()
	add_child(scena)
	await _attendi(0.3)
	var giocatore: Player = get_tree().get_first_node_in_group(&"player") as Player
	var terreno: Valle = get_tree().get_first_node_in_group(&"terreno") as Valle
	var zona: SpedizioneZona = null
	for figlio: Node in scena.get_children():
		if figlio is SpedizioneZona:
			zona = figlio as SpedizioneZona
	check(giocatore != null and terreno != null and zona != null and not zona.ha_campo and zona.zona == id, "scena caricata con giocatore, terreno e nodo della spedizione")
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == id, "arrivando si è già in spedizione nella zona")
	check(not terreno.con_accampamento, "niente accampamento: il campo resta nella valle")
	check(terreno.distanza_dal_bordo(giocatore.global_position.x, giocatore.global_position.z) < -2.0, "il punto d'arrivo è dentro la zona")
	var sicura: Dictionary = Spedizione.dati_zona(id)["zona_sicura"]
	var centro: Vector3 = Vector3(float(sicura["centro"][0]), 0.0, float(sicura["centro"][1]))
	check(Vector2(centro.x - giocatore.global_position.x, centro.z - giocatore.global_position.z).length() < float(sicura["raggio"]), "si arriva dentro la zona sicura")
	var pietre: Array[PuntoEstrazione] = []
	for nodo: Node in zona.get_children():
		if nodo is PuntoEstrazione:
			pietre.append(nodo as PuntoEstrazione)
	check(pietre.size() == 2, "due pietre del corno")
	for pietra: PuntoEstrazione in pietre:
		var p: Vector3 = pietra.global_position
		check(terreno.distanza_dal_bordo(p.x, p.z) < -1.0 and absf(p.y - terreno.altezza_in(p)) < 0.6 and _asciutto(terreno, p), "%s è raggiungibile (dentro la zona, a terra, all'asciutto)" % pietra.name)
	if pietre.size() == 2:
		check(pietre[0].global_position.distance_to(pietre[1].global_position) > 20.0, "le due pietre sono lontane tra loro")
		check(pietre[0].global_position.distance_to(giocatore.global_position) < 6.0, "una pietra è accanto al punto d'arrivo")
	_test_punti(id, scena, zona, terreno)
	if id == &"bosco":
		_test_bosco(scena, giocatore)
	if id == &"pietraia":
		_test_pietraia(scena, giocatore)
	# Il ritorno vero cambia scena: qui basta che la spedizione finisca.
	Spedizione.rientrata.disconnect(zona._al_rientro)
	Spedizione.rientra_a_piedi()
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "tornati, la spedizione è finita")
	scena.queue_free()
	if sblocco.has("incarico"):
		Incarichi.completati.erase(str(sblocco["incarico"]))
	await _attendi(0.2)


func _asciutto(terreno: Valle, p: Vector3) -> bool:
	for lago: Vector3 in terreno.laghi:
		if Vector2(p.x - lago.x, p.z - lago.y).length() < lago.z + 1.0:
			return false
	return true


## Ogni contenitore, pietra, segreto e nodo di raccolta è dentro la zona, a terra, all'asciutto e non addosso ad altro.
func _test_punti(id: StringName, scena: Node, zona: SpedizioneZona, terreno: Valle) -> void:
	var punti: Array[Node3D] = []
	for gruppo: Node in scena.get_children():
		if gruppo is SpedizioneZona or gruppo.get_script() == load("res://scripts/raccolta/raccolta_zona.gd"):
			for nodo: Node in gruppo.get_children():
				if nodo is Node3D:
					punti.append(nodo as Node3D)
	var guasti: Array[String] = []
	for punto: Node3D in punti:
		var p: Vector3 = punto.global_position
		var bene: bool = terreno.distanza_dal_bordo(p.x, p.z) < -1.0 and absf(p.y - terreno.altezza_in(p)) < 0.6 and _asciutto(terreno, p)
		for altro: Node3D in punti:
			if altro != punto and altro.global_position.distance_to(p) < 2.5:
				bene = false
		if not bene:
			guasti.append(String(punto.name))
	check(guasti.is_empty(), "i %d punti della zona sono raggiungibili e non si pestano i piedi %s" % [punti.size(), str(guasti)])
	var elencati: Array = (Spedizione.dati_zona(id).get("segreti", []) as Array).duplicate()
	var in_scena: Array = []
	for nodo: Node in get_tree().get_nodes_in_group(Segreto.GRUPPO):
		if zona.is_ancestor_of(nodo):
			in_scena.append(String((nodo as Segreto).id))
	elencati.sort()
	in_scena.sort()
	check(elencati == in_scena, "i segreti della scena sono quelli elencati nei dati")


func _test_bosco(scena: Node, g: Player) -> void:
	print("Il bosco: legna, erbe e lupi")
	var quanti: Dictionary = {}
	for nodo: Node in scena.get_node("RaccoltaBosco").get_children():
		var tipo: StringName = (nodo as NodoRaccolta).tipo
		quanti[tipo] = int(quanti.get(tipo, 0)) + 1
	check(int(quanti.get(&"pino", 0)) >= 10 and int(quanti.get(&"pino_antico", 0)) >= 1 and int(quanti.get(&"cespuglio_di_erbe", 0)) >= 4, "tanta legna e erbe: %s" % str(quanti))
	check(not quanti.has(&"roccia") and not quanti.has(&"vena_di_rame") and not quanti.has(&"vena_di_ferro"), "niente pietra né metalli: quelli stanno nella pietraia")
	var lupi: int = 0
	var vicino: float = INF
	for nodo: Node in get_tree().get_nodes_in_group(&"enemies"):
		var nemico: Enemy = nodo as Enemy
		if not scena.is_ancestor_of(nemico):
			continue
		vicino = minf(vicino, nemico.global_position.distance_to(g.global_position))
		if nemico.tipo() == &"lupo":
			lupi += 1
		else:
			lupi = -99
	check(lupi >= 6, "nel bosco ci sono solo lupi, almeno sei")
	check(vicino > 9.0, "nessun lupo addosso al punto d'arrivo (il più vicino è a %.1f m)" % vicino)
	var base: Dictionary = Bilanciamento.nemico(&"lupo")
	var lupo: Enemy = get_tree().get_first_node_in_group(&"enemies") as Enemy
	check(lupo.health.max_health == int(base["vita"]), "zona verde: i lupi hanno la vita di base")


func _test_pietraia(scena: Node, g: Player) -> void:
	print("La pietraia: pietra, rame, ferro e draugr")
	var quanti: Dictionary = {}
	for nodo: Node in scena.get_node("RaccoltaPietraia").get_children():
		var tipo: StringName = (nodo as NodoRaccolta).tipo
		quanti[tipo] = int(quanti.get(tipo, 0)) + 1
	check(int(quanti.get(&"roccia", 0)) >= 6 and int(quanti.get(&"vena_di_rame", 0)) >= 4 and int(quanti.get(&"vena_di_ferro", 0)) >= 2, "tanta pietra, rame e un po' di ferro: %s" % str(quanti))
	check(not quanti.has(&"pino") and not quanti.has(&"pino_antico"), "niente legna: quella sta nel bosco")
	var tipi: Dictionary = {}
	var vicino: float = INF
	for nodo: Node in get_tree().get_nodes_in_group(&"enemies"):
		var nemico: Enemy = nodo as Enemy
		if not scena.is_ancestor_of(nemico):
			continue
		vicino = minf(vicino, nemico.global_position.distance_to(g.global_position))
		tipi[nemico.tipo()] = int(tipi.get(nemico.tipo(), 0)) + 1
	check(int(tipi.get(&"draugr_minore", 0)) >= 2 and int(tipi.get(&"draugr", 0)) >= 2 and int(tipi.get(&"draugr_arciere", 0)) == 1 and not tipi.has(&"lupo"), "draugr e un solo arciere, niente lupi: %s" % str(tipi))
	check(vicino > 9.0, "nessun nemico addosso al punto d'arrivo (il più vicino è a %.1f m)" % vicino)
	# Il tumulo che dà il nome alla zona si vede, e non copre scrigni e segreti.
	var terreno: Valle = scena.get_tree().get_first_node_in_group(&"terreno") as Valle
	check(terreno.tumulo != Vector3.ZERO and terreno.pietre_erette.size() >= 3 and terreno.get_node_or_null("Megaliti") is MeshInstance3D, "tumulo e pietre erette sono in scena")
	var coperti: Array[String] = []
	for punto: Node in scena.get_tree().get_nodes_in_group(&"punti_liberi"):
		var p: Vector3 = (punto as Node3D).global_position
		if Vector2(p.x - terreno.tumulo.x, p.z - terreno.tumulo.y).length() < Accampamento.RAGGIO_TUMULO + 0.3:
			coperti.append(str(punto.name))
	check(coperti.is_empty(), "nessuno scrigno o segreto finisce sotto il tumulo %s" % str(coperti))
