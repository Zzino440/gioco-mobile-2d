extends Node
## Test automatici del nemico che tira da lontano (draugr arciere), nella valle vera senza grafica:
## si ferma a distanza, avvisa, scaglia una freccia che colpisce chi resta fermo e manca chi si sposta.
## Uso: godot --headless --path . res://tests/test_arciere.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const ARCIERE: PackedScene = preload("res://scenes/enemies/draugr_arciere.tscn")

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _attendi(0.3)
	var g: Player = get_tree().get_first_node_in_group(&"player") as Player
	for altro: Node in get_tree().get_nodes_in_group(&"enemies"):
		altro.queue_free()
	await _attendi(0.1)
	var livello: Node = g.get_parent()
	var n: Enemy = ARCIERE.instantiate() as Enemy
	livello.add_child(n)
	g.global_position = Vector3(-20, 0, 15)
	g._appoggia()
	n.global_position = g.global_position + Vector3(0, 0, -7.0)
	n._appoggia()
	n._spawn_position = n.global_position
	await _attendi(0.1)

	print("Draugr arciere")
	check(n.gittata > n.stop_distance * 3.0 and n.proiettile != null, "tira da lontano (gittata %.1f m) e ha la sua freccia" % n.gittata)
	check(n.tipo() == &"draugr_arciere" and Bilanciamento.esiste_nemico(&"draugr_arciere") and TabelleBottino.esiste(&"draugr_arciere"), "ha numeri e bottino suoi")
	check(n.modello.ha_animazione(&"Pistol_Aim_Neutral") and n.modello.ha_animazione(&"Pistol_Shoot"), "il modello ha le animazioni di mira e di tiro")
	n.allerta()
	await _attendi(Enemy.DURATA_ALLERTA + 0.4)
	var distanza: float = n.global_position.distance_to(g.global_position)
	check(n.stato == Enemy.Stato.CARICA and distanza > 5.0, "a tiro si ferma e prende la mira senza avvicinarsi (stato %d, %.1f m)" % [n.stato, distanza])
	check(not is_instance_valid(n._indicatore), "niente zona rossa a terra: l'avviso è il lampo")
	var vita: int = g.health.current
	await _attendi(maxf(n.preavviso - n._tempo_stato, 0.0) + 0.1)
	var frecce: Array[Node] = _frecce(livello)
	check(frecce.size() == 1 and g.health.current == vita, "finito il preavviso parte una freccia, non un colpo immediato")
	await _attendi(distanza / n.velocita_proiettile + 0.3)
	var atteso: int = Bilanciamento.danno_ridotto(n.attack_damage, Bilanciamento.difesa_giocatore())
	check(g.health.current == vita - atteso, "chi resta fermo prende la freccia (%d di danno, vita %d → %d)" % [atteso, vita, g.health.current])
	check(_frecce(livello).is_empty(), "la freccia che colpisce sparisce")

	# Seconda freccia: il giocatore si sposta di lato appena parte.
	await _attendi(g.invulnerabilita_dopo_colpo + 0.1)
	g.health.reset()
	vita = g.health.current
	n._pausa_attacco = 0.0
	n._cambia_stato(Enemy.Stato.INSEGUE)
	await _attendi(0.1)
	check(n.stato == Enemy.Stato.CARICA, "passata la pausa tira di nuovo")
	await _attendi(maxf(n.preavviso - n._tempo_stato, 0.0) + 0.05)
	check(_frecce(livello).size() == 1, "seconda freccia in volo")
	g.global_position += Vector3(2.5, 0, 0)
	g._appoggia()
	n._pausa_attacco = 99.0
	await _attendi(n.gittata * 1.8 / n.velocita_proiettile + 0.3)
	check(g.health.current == vita, "chi si sposta di lato non viene colpito")
	check(_frecce(livello).is_empty(), "la freccia mancata sparisce a fine corsa")

	# Da vicino resta un tiratore: non ha colpi in mischia, ma cade in pochi colpi.
	var colpi: int = ceili(float(n.health.max_health) / float(Bilanciamento.attacco_giocatore()))
	check(colpi >= 3 and colpi <= 5, "cade in %d colpi con l'arma di partenza" % colpi)
	n.take_damage(n.health.max_health, g.global_position)
	await _attendi(0.2)
	check(n.stato == Enemy.Stato.MORTO, "sconfitto come gli altri")
	GameState.new_game()
	print("\n%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _frecce(livello: Node) -> Array[Node]:
	var trovate: Array[Node] = []
	for figlio: Node in livello.get_children():
		if figlio is Freccia and not figlio.is_queued_for_deletion():
			trovate.append(figlio)
	return trovate


func check(condition: bool, what: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


func _attendi(secondi: float) -> void:
	await get_tree().create_timer(secondi, true, false, true).timeout
