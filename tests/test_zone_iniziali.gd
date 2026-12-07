extends Node
## Test automatici delle due zone nuove delle risorse (Bosco dei Lupi e Pietraia del Tumulo), senza grafica:
## stanno sulla mappa del mondo ancora chiuse, e la loro scena si carica, è verde e protetta, ha il terreno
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
	GameState.set_flag(str(sblocco["flag"]), true)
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
		check(terreno.distanza_dal_bordo(p.x, p.z) < -1.0 and absf(p.y - terreno.altezza_in(p)) < 0.6 and terreno.altezza_in(p) > Valle.LIVELLO_ACQUA + 0.3, "%s è raggiungibile (dentro la zona, a terra, all'asciutto)" % pietra.name)
	if pietre.size() == 2:
		check(pietre[0].global_position.distance_to(pietre[1].global_position) > 20.0, "le due pietre sono lontane tra loro")
		check(pietre[0].global_position.distance_to(giocatore.global_position) < 6.0, "una pietra è accanto al punto d'arrivo")
	# Il ritorno vero cambia scena: qui basta che la spedizione finisca.
	Spedizione.rientrata.disconnect(zona._al_rientro)
	Spedizione.rientra_a_piedi()
	check(Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO, "tornati, la spedizione è finita")
	scena.queue_free()
	await _attendi(0.2)
