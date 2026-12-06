extends Node
## Demo della spedizione nella valle vera, per la prova automatica e per provarla sul telefono:
## aggiungi ?scena=demo_spedizione all'indirizzo della build web.
## Il giocatore parte allo stendardo degli incarichi; accettato un incarico e chiusa la schermata viene
## portato accanto a un sacco del viandante; aperto quello, a un segreto e poi alla pietra del corno a ovest.
## Senza i nemici della valle e con un'estrazione più corta, così la prova è sempre uguale.
## Scrive in console dove si trova il pulsante "interagisci" ("[demo] pos interagisci x y larghezza").

var _giocatore: Player
var _zona: Node
var _provvisorio: TouchScreenButton
var _visibile: bool = false


func _ready() -> void:
	GameState.new_game()
	Spedizione.imposta_seme(5)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		nemico.queue_free()
	_giocatore = get_tree().get_first_node_in_group(&"player") as Player
	_zona = main.get_node("SpedizioneValle")
	_provvisorio = main.get_node("ComandiSpedizione/PulsanteInteragisci") as TouchScreenButton
	var pietra: PuntoEstrazione = _zona.get_node("PietraDelCornoOvest") as PuntoEstrazione
	pietra.durata_resistenza = 6.0
	Spedizione.contenitore_aperto.connect(_dopo_il_contenitore)
	Incarichi.incarico_accettato.connect(_dopo_l_incarico, CONNECT_ONE_SHOT)
	_porta_vicino(main.get_node("BachecaIncarichi") as Node3D)


## Accettato un incarico, si aspetta che la schermata venga chiusa e si va al sacco.
func _dopo_l_incarico(id: StringName) -> void:
	print("[demo] incarico accettato: %s" % id)
	var schermata: SchermataIncarichi = get_tree().get_first_node_in_group(BachecaIncarichi.GRUPPO_UI) as SchermataIncarichi
	while schermata != null and schermata.aperta():
		await get_tree().process_frame
	_porta_vicino(_zona.get_node("SaccoEst") as Node3D)
	print("[demo] al sacco")
	# La posizione del pulsante va riscritta dopo questo messaggio: la prova aspetta quella nuova.
	_visibile = false


func _process(_delta: float) -> void:
	if _provvisorio == null:
		return
	var centro: Vector2 = _centro_pulsante()
	var visibile: bool = centro != Vector2.INF
	if visibile and not _visibile:
		print("[demo] pos interagisci %d %d %d" % [centro.x, centro.y, get_viewport().get_visible_rect().size.x])
	_visibile = visibile


## Centro del pulsante "interagisci" visibile: quello dell'Hud se c'è, altrimenti quello provvisorio.
func _centro_pulsante() -> Vector2:
	for nodo: Node in get_tree().root.find_children("*", "TouchScreenButton", true, false):
		var pulsante: TouchScreenButton = nodo as TouchScreenButton
		if pulsante == _provvisorio or pulsante.action != &"interagisci" or not pulsante.is_visible_in_tree():
			continue
		var meta: Vector2 = pulsante.texture_normal.get_size() * 0.5 if pulsante.texture_normal != null else Vector2.ZERO
		return pulsante.global_position + meta * pulsante.global_scale
	return _provvisorio.position if _provvisorio.visible else Vector2.INF


func _porta_vicino(nodo: Node3D) -> void:
	_giocatore.global_position = nodo.global_position + Vector3(1.5, 0.0, 1.1)
	_giocatore.camera.riallinea()
	_visibile = false


func _dopo_il_contenitore(_tipo: StringName, _contenuto: Array, _raro: bool) -> void:
	# Il tempo di vedere il bottino volare nello zaino, poi alla pietra del corno.
	await get_tree().create_timer(3.5).timeout
	_giocatore.rendi_invulnerabile(60.0)
	# Di passaggio da un segreto: basta arrivarci vicino per scoprirlo.
	_porta_vicino(_zona.get_node("SegretoDelLago") as Node3D)
	print("[demo] al segreto")
	await get_tree().create_timer(4.0).timeout
	_porta_vicino(_zona.get_node("PietraDelCornoOvest") as Node3D)
	print("[demo] alla pietra del corno")
