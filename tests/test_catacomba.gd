extends Node
## Test automatici delle porte tra scene e della Catacomba del Tumulo (sotto-dungeon della Pietraia), senza grafica:
## le porte puntano a scene e arrivi che esistono, passando la spedizione continua nella stessa zona, si compare
## accanto alla porta d'arrivo, il pavimento e i muri tengono dentro giocatore e oggetti.
## Uso: godot --headless --path . res://tests/test_catacomba.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.

const ZONA: StringName = &"pietraia"
const SCENA_FUORI: String = "res://scenes/zone/pietraia.tscn"
const SCENA_DENTRO: String = "res://scenes/zone/catacomba_del_tumulo.tscn"

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	GameState.set_flag("tutorial_fatto", true)
	Spedizione.imposta_seme(5)
	# Nei test la scena è una figlia: le porte non devono cambiare la scena corrente.
	Porta.chiuse = true
	await _test_porte_collegate()
	await _test_dentro()
	Porta.chiuse = false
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


func _porte(scena: Node) -> Array[Porta]:
	var trovate: Array[Porta] = []
	for nodo: Node in scena.find_children("*", "Node3D", true, false):
		if nodo is Porta:
			trovate.append(nodo as Porta)
	return trovate


## Ogni porta porta a una scena che esiste, e là c'è la porta d'arrivo che riporta indietro.
func _test_porte_collegate() -> void:
	print("Porte collegate")
	var fuori: Node = (load(SCENA_FUORI) as PackedScene).instantiate()
	add_child(fuori)
	await _attendi(0.3)
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == ZONA, "nella Pietraia si è in spedizione")
	var porte_fuori: Array[Porta] = _porte(fuori)
	check(porte_fuori.size() == 1 and porte_fuori[0].name == &"PortaDelTumulo", "nella Pietraia c'è la porta del tumulo")
	var porta: Porta = porte_fuori[0]
	check(porta.is_in_group(Interagibile.GRUPPO) and porta.testo_interazione == "Scendi nel tumulo", "è un interagibile con la sua scritta")
	check(porta.scena == SCENA_DENTRO and ResourceLoader.exists(porta.scena), "porta alla scena della catacomba")
	var guardiano: Node3D = null
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		if (nemico as Enemy).tipo() == &"guardiano_del_tumulo":
			guardiano = nemico as Node3D
	check(guardiano != null and guardiano.global_position.distance_to(porta.global_position) < 8.0, "il Guardiano fa la guardia alla porta")
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var prima: Vector3 = giocatore.global_position
	porta.interagisci(giocatore)
	await _attendi(0.1)
	check(is_instance_valid(fuori) and giocatore.global_position.distance_to(prima) < 0.5 and Mondo.porta_arrivo == &"", "con le porte chiuse (prove, bot) non succede niente")
	var arrivo_dentro: StringName = porta.arrivo
	fuori.queue_free()
	await _attendi(0.2)
	var dentro: Node = (load(SCENA_DENTRO) as PackedScene).instantiate()
	var porte_dentro: Array[Porta] = _porte(dentro)
	var uscita: Porta = porte_dentro[0] if porte_dentro.size() == 1 else null
	check(uscita != null and uscita.name == arrivo_dentro, "nella catacomba c'è la porta d'arrivo con quel nome")
	check(uscita != null and uscita.scena == SCENA_FUORI and uscita.arrivo == &"PortaDelTumulo", "e riporta alla porta del tumulo")
	dentro.free()


func _test_dentro() -> void:
	print("Dentro la catacomba")
	var partenze_prima: int = Spedizione.conteggi.get("partenze", 0)
	GameState.inventory.add_item_by_id(&"legno", 3)
	Mondo.porta_arrivo = &"PortaUscita"
	var dentro: Node = (load(SCENA_DENTRO) as PackedScene).instantiate()
	add_child(dentro)
	await _attendi(0.3)
	var giocatore: Player = get_tree().get_first_node_in_group(&"player") as Player
	var terreno: Catacomba = get_tree().get_first_node_in_group(&"terreno") as Catacomba
	var zona: SpedizioneZona = dentro.get_node("SpedizioneCatacomba") as SpedizioneZona
	var uscita: Porta = zona.get_node("PortaUscita") as Porta
	check(giocatore != null and terreno != null and zona != null and not zona.ha_campo and zona.zona == ZONA, "catacomba caricata: giocatore, terreno al chiuso, stessa zona di fuori")
	check(Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == ZONA and int(Spedizione.conteggi.get("partenze", 0)) == partenze_prima, "la spedizione continua: nessuna nuova partenza")
	check(GameState.inventory.count(&"legno") == 3, "lo zaino è quello di prima")
	check(Mondo.porta_arrivo == &"" and giocatore.global_position.distance_to(uscita.global_position) < 3.0, "si compare accanto alla porta d'uscita")
	check(terreno.distanza_dal_bordo(giocatore.global_position.x, giocatore.global_position.z) < 0.0, "dentro il perimetro")
	check(is_equal_approx(terreno.altezza_in(Vector3(3, 5, -2)), 0.0), "il pavimento è piano")
	var fuori_dal_muro: Vector3 = terreno.limita(Vector3(40, 0, -30))
	check(terreno.distanza_dal_bordo(fuori_dal_muro.x, fuori_dal_muro.z) <= 0.0, "limita() riporta dentro chi esce")
	check(terreno.get_node("Ostacoli").get_child_count() == terreno.muri.size() and terreno.muri.size() >= 4, "ogni muro interno è un ostacolo vero")
	var muratura: MeshInstance3D = terreno.get_node("Muratura") as MeshInstance3D
	check(muratura.mesh.get_surface_count() == 2, "pavimento e muri in una mesh sola con due superfici")
	var luci: int = 0
	for figlio: Node in terreno.get_children():
		if figlio is OmniLight3D:
			luci += 1
			check(not (figlio as OmniLight3D).shadow_enabled, "torcia senza ombre")
	check(luci >= 3 and luci <= 6, "poche torce (%d)" % luci)
	var nemici: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	check(nemici.size() >= 6, "ci sono almeno sei nemici (%d)" % nemici.size())
	var guasti: Array[String] = []
	var punti: Array[Node] = nemici.duplicate()
	punti.append_array(zona.get_children())
	for nodo: Node in punti:
		var n: Node3D = nodo as Node3D
		if n == null:
			continue
		var p: Vector3 = n.global_position
		if n is Porta:
			continue
		if terreno.distanza_dal_bordo(p.x, p.z) > -0.8 or terreno.dentro_un_muro(p.x, p.z, 0.8):
			guasti.append(String(n.name))
	check(guasti.is_empty(), "nemici e contenitori stanno nelle stanze, non nei muri %s" % str(guasti))
	var tipi: Array[StringName] = []
	for nodo: Node in zona.get_children():
		if nodo is ContenitoreBottino:
			tipi.append((nodo as ContenitoreBottino).tipo)
	check(tipi.has(&"sarcofago") and tipi.has(&"scrigno_runico"), "in fondo ci sono il sarcofago e lo scrigno runico")
	# Caduta dentro: il sacco resta fuori, davanti all'ingresso (qui la zona è protetta, quindi non c'è sacco:
	# si controlla il punto che verrebbe usato).
	check(zona.sotto_dungeon and zona.ingresso_fuori.distance_to(Vector3(-21.5, 0, -14)) < 4.0, "chi cade dentro lascia il sacco davanti alla porta, fuori")
	# Un nemico sconfitto non torna in piedi solo perché si è usciti e rientrati dalla porta.
	var quanti: int = nemici.size()
	var vittima: Enemy = nemici[0] as Enemy
	var nome_vittima: StringName = vittima.name
	var attesa: float = vittima.attesa_ripopolamento
	vittima.take_damage(9999, giocatore.global_position)
	await _attendi(0.1)
	check(not vittima.is_alive() and Spedizione.nemici_a_terra.size() == 1, "il nemico sconfitto è segnato a terra")
	dentro.queue_free()
	await _attendi(0.2)
	dentro = (load(SCENA_DENTRO) as PackedScene).instantiate()
	add_child(dentro)
	await _attendi(0.3)
	check(get_tree().get_nodes_in_group(&"enemies").size() == quanti - 1 and dentro.find_child(String(nome_vittima), true, false) == null, "rientrando subito dalla porta il nemico sconfitto non c'è")
	dentro.queue_free()
	await _attendi(0.2)
	GameState.play_time += attesa + 1.0
	dentro = (load(SCENA_DENTRO) as PackedScene).instantiate()
	add_child(dentro)
	await _attendi(0.3)
	check(get_tree().get_nodes_in_group(&"enemies").size() == quanti and Spedizione.nemici_a_terra.is_empty(), "passato il suo tempo ricompare")
	dentro.queue_free()
	await _attendi(0.2)
