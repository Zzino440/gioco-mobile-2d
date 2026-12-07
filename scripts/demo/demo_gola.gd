extends Node
## Demo della seconda zona, per la prova automatica e per provarla sul telefono:
## aggiungi ?scena=demo_gola all'indirizzo della build web.
## Con ?scena=demo_bosco e ?scena=demo_pietraia apre allo stesso modo le due zone delle risorse (senza ritorno automatico).
## Apre la Gola di Frassino come dopo un viaggio dalla mappa (incarico del Guardiano già fatto, tutorial saltato).
## Con ?scena=demo_gola la prova automatica aspetta "[demo] gola pronta"; dopo ATTESA_RITORNO secondi la demo
## torna col corno, per provare anche il ritorno alla scena dell'accampamento ("[demo] tornato al campo").
## Sul telefono si gioca normalmente: il ritorno automatico parte solo se `ritorno_automatico` è true.

const ATTESA_RITORNO: float = 10.0

## Zona da aprire: le demo delle altre zone (demo_bosco, demo_pietraia) usano questo stesso script.
@export var zona: StringName = &"gola_di_frassino"
@export var ritorno_automatico: bool = true


func _ready() -> void:
	GameState.new_game()
	GameState.set_flag("tutorial_fatto", true)
	var incarico: String = str((Spedizione.dati_zona(zona).get("sblocco", {}) as Dictionary).get("incarico", ""))
	if not incarico.is_empty() and not Incarichi.completati.has(incarico):
		Incarichi.completati.append(incarico)
	# Chi arriva nella Gola ha fatto tutta la catena principale (è il suo ultimo incarico ad aprirla).
	if zona == &"gola_di_frassino":
		for id: StringName in Incarichi.tutti():
			if Incarichi.principale(id) and not Incarichi.completati.has(String(id)):
				Incarichi.completati.append(String(id))
	Mondo.controlla_sblocchi()
	# Con l'incarico fatto e uno scudo indossato c'è anche la prima abilità: il suo tasto si deve vedere.
	for id_zona: Variant in Mondo.zone():
		for segreto: Variant in Spedizione.dati_zona(StringName(str(id_zona))).get("segreti", []):
			GameState.set_flag("segreto:%s" % str(segreto), Segreto.PRESO)
	Abilita.controlla_sblocchi()
	var scudo: ItemData = ItemDatabase.get_item(&"scudo_di_betulla")
	GameState.inventory.add_item(scudo, 1)
	Spedizione.equipaggia(scudo)
	Spedizione.parti(zona)
	# Questo nodo sopravvive al cambio di scena: serve a far partire il ritorno.
	_prosegui.call_deferred()


func _prosegui() -> void:
	var albero: SceneTree = get_tree()
	get_parent().remove_child(self)
	albero.root.add_child(self)
	get_tree().change_scene_to_file(str(Spedizione.dati_zona(zona)["scena"]))
	await _attendi_scena(str(Spedizione.dati_zona(zona)["scena"]))
	print("[demo] %s pronta: %d nemici" % ["gola" if zona == &"gola_di_frassino" else String(zona), get_tree().get_nodes_in_group(&"enemies").size()])
	var tasto: Node = get_tree().current_scene.find_child("PulsanteAbilita1", true, false)
	print("[demo] abilità pronta: %s, tasto in vista: %s" % [Abilita.pronta(&"carica_con_lo_scudo"), tasto != null and (tasto as CanvasItem).is_visible_in_tree()])
	var tasto_urlo: Node = get_tree().current_scene.find_child("PulsanteAbilita2", true, false)
	print("[demo] urlo pronto: %s, tasto in vista: %s" % [Abilita.pronta(&"urlo_di_guerra"), tasto_urlo != null and (tasto_urlo as CanvasItem).is_visible_in_tree()])
	if not ritorno_automatico:
		queue_free()
		return
	await get_tree().create_timer(ATTESA_RITORNO, false).timeout
	if Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == zona:
		Spedizione.suona_corno()
		Spedizione.completa_estrazione()
	await _attendi_scena(str(Spedizione.dati_zona(Mondo.casa())["scena"]))
	print("[demo] tornato al campo")
	queue_free()


func _attendi_scena(percorso: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != percorso or get_tree().get_first_node_in_group(&"player") == null:
		await get_tree().process_frame
	await get_tree().create_timer(0.5, false).timeout
