extends Node
## Test del tutorial della prima zona, senza grafica: ogni passo si chiude con il suo evento,
## l'avanzamento finisce nel salvataggio, si può saltare.
## Uso: godot --headless --path . res://tests/test_tutorial.tscn

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	var scena: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(scena)
	for i: int in 5:
		await get_tree().process_frame
	var tutorial: Tutorial = get_tree().get_first_node_in_group(Tutorial.GRUPPO) as Tutorial
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var manichino: Node3D = get_tree().get_first_node_in_group(&"bersagli") as Node3D
	check(tutorial != null and giocatore != null and manichino != null, "in scena ci sono tutorial, giocatore e manichino")
	if tutorial == null or giocatore == null or manichino == null:
		_fine()
		return

	print("Dati")
	check(tutorial.passi.size() == 8, "otto passi")
	var eventi_noti: Array = ["cammina", "vicino_a", "colpi_a_bersaglio", "schivata", "attrezzo_creato", "nodo_raccolto", "bottino_preso", "rientro"]
	for p: Dictionary in tutorial.passi:
		check(eventi_noti.has(str(p.get("evento", ""))) and str(p.get("testo", "")).length() > 8 and str(p.get("testo", "")).length() <= 70, "passo '%s': evento noto e testo breve" % p.get("id", "?"))

	print("Passi")
	check(tutorial.attivo() and tutorial.indice == 0, "alla prima partita parte dal primo passo")
	check(Interfaccia.obiettivo.contains(str(tutorial.passi[0]["testo"])), "l'obiettivo è a schermo: %s" % Interfaccia.obiettivo)
	for i: int in 3:
		await get_tree().process_frame
	check(tutorial.indice == 0, "stando fermi non si avanza")
	for i: int in 12:
		giocatore.global_position += Vector3(0.5, 0.0, 0.0)
		await get_tree().process_frame
	check(tutorial.indice == 1, "camminando qualche metro si passa ai colpi")
	manichino.call(&"take_damage", 10, giocatore.global_position)
	manichino.call(&"take_damage", 10, giocatore.global_position)
	check(tutorial.indice == 1 and Interfaccia.obiettivo.contains("(2/3)"), "due colpi: conta 2/3")
	manichino.call(&"take_damage", 20, giocatore.global_position)
	check(tutorial.indice == 2, "tre colpi: si passa alla schivata")
	check(int(GameState.get_flag(Tutorial.FLAG_PASSO, -1)) == 2, "il passo è nei flag del salvataggio")
	Raccolta.nodo_raccolto.emit(&"pino", [])
	check(tutorial.indice == 2, "un evento di un altro passo non fa avanzare")
	giocatore.emit_signal(&"schivata")
	check(tutorial.indice == 3, "schivata: si passa ai materiali da prendere a mani nude")
	Raccolta.nodo_raccolto.emit(&"pino", [])
	check(tutorial.indice == 3 and not Interfaccia.obiettivo.contains("(1/6)"), "un albero non conta: servono rami e sassi")
	for i: int in 3:
		Raccolta.nodo_raccolto.emit(&"rami_secchi", [])
	check(tutorial.indice == 3 and Interfaccia.obiettivo.contains("(3/6)"), "tre mucchi di rami: conta 3/6")
	for i: int in 3:
		Raccolta.nodo_raccolto.emit(&"sassi", [])
	check(tutorial.indice == 4, "rami e sassi presi: si passa agli attrezzi")
	Raccolta.attrezzo_migliorato.emit(&"ascia", 1)
	check(tutorial.indice == 4 and Interfaccia.obiettivo.contains("(1/2)"), "l'accetta creata: conta 1/2")
	Raccolta.attrezzo_migliorato.emit(&"piccone", 1)
	check(tutorial.indice == 5, "accetta e piccone creati: si passa alla raccolta")
	Raccolta.nodo_raccolto.emit(&"rami_secchi", [])
	check(tutorial.indice == 5, "altri rami non bastano: ora serve un albero o una roccia")
	Raccolta.nodo_raccolto.emit(&"pino", [])
	check(tutorial.indice == 6, "albero abbattuto: si passa al bottino")
	GameState.inventory.add_item_by_id(&"legno", 3)
	check(tutorial.indice == 7, "legno nello zaino: si passa al rientro")
	Spedizione.rientrata.emit({})
	check(not tutorial.attivo() and bool(GameState.get_flag(Tutorial.FLAG_FATTO, false)), "rientro: tutorial finito e segnato nei flag")
	check(Interfaccia.obiettivo.is_empty(), "la riga dell'obiettivo si libera")
	# Il saluto è un banner: se c'è già quello del ritorno all'accampamento aspetta il suo turno in coda.
	var in_arrivo: Array = [[Interfaccia.avvisi.testo_banner(), Interfaccia.avvisi._banner_sotto.text]]
	for voce: Dictionary in Interfaccia.avvisi._coda:
		in_arrivo.append([voce["testo"], voce["sotto"]])
	check(in_arrivo.has([str(tutorial._dati["titolo_fine"]), str(tutorial._dati["fine"])]), "il saluto finale arriva come banner")

	print("Ripresa e salto")
	GameState.new_game()
	await get_tree().process_frame
	await get_tree().process_frame
	check(tutorial.attivo() and tutorial.indice <= 1, "nuova partita: il tutorial riparte")
	var saltato: Array = []
	tutorial.finito.connect(func(s: bool) -> void: saltato.append(s))
	Interfaccia.obiettivo_saltato.emit()
	check(not tutorial.attivo() and saltato == [true] and Interfaccia.obiettivo.is_empty(), "salta dal menu di pausa: finito e obiettivo nascosto")
	check(bool(GameState.get_flag(Tutorial.FLAG_FATTO, false)), "saltato: non torna alla prossima partita caricata")
	scena.queue_free()
	await get_tree().process_frame
	GameState.set_flag(Tutorial.FLAG_FATTO, true)
	scena = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(scena)
	for i: int in 5:
		await get_tree().process_frame
	tutorial = get_tree().get_first_node_in_group(Tutorial.GRUPPO) as Tutorial
	check(not tutorial.attivo() and Interfaccia.obiettivo.is_empty(), "con il flag 'fatto' non parte e non mostra niente")
	_fine()


func _fine() -> void:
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
