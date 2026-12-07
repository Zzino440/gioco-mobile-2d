extends Node
## Demo delle porte tra scene, per la prova automatica e per provarle sul telefono:
## aggiungi ?scena=demo_catacomba all'indirizzo della build web.
## Apre la Pietraia del Tumulo in spedizione, porta il giocatore davanti alla porta del tumulo e la attraversa
## ("[demo] catacomba pronta"); con `ritorno_automatico` dopo ATTESA_USCITA secondi esce dalla porta di dentro
## e si deve ritrovare nella Pietraia, sempre in spedizione ("[demo] di nuovo fuori").

const ATTESA_USCITA: float = 8.0
const ZONA: StringName = &"pietraia"
const SCENA_DENTRO: String = "res://scenes/zone/catacomba_del_tumulo.tscn"

@export var ritorno_automatico: bool = true


func _ready() -> void:
	GameState.new_game()
	GameState.set_flag("tutorial_fatto", true)
	Mondo.controlla_sblocchi()
	Spedizione.parti(ZONA)
	_prosegui.call_deferred()


func _prosegui() -> void:
	var albero: SceneTree = get_tree()
	get_parent().remove_child(self)
	albero.root.add_child(self)
	var fuori: String = str(Spedizione.dati_zona(ZONA)["scena"])
	get_tree().change_scene_to_file(fuori)
	await _attendi_scena(fuori)
	if not await _passa(&"PortaDelTumulo"):
		return
	await _attendi_scena(SCENA_DENTRO)
	print("[demo] catacomba pronta: %d nemici, in spedizione: %s" % [
			get_tree().get_nodes_in_group(&"enemies").size(), Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == ZONA])
	if not ritorno_automatico:
		queue_free()
		return
	await get_tree().create_timer(ATTESA_USCITA, false).timeout
	if not await _passa(&"PortaUscita"):
		return
	await _attendi_scena(fuori)
	print("[demo] di nuovo fuori, in spedizione: %s" % (Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == ZONA))
	queue_free()


## Porta il giocatore davanti alla porta e la apre come farebbe il tasto "interagisci".
func _passa(nome: StringName) -> bool:
	var porta: Porta = get_tree().current_scene.find_child(String(nome), true, false) as Porta
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if porta == null or giocatore == null:
		print("[demo] ERRORE: manca la porta %s" % nome)
		queue_free()
		return false
	giocatore.global_position = porta.global_position + porta.global_transform.basis * porta.scarto_arrivo * 0.8
	await get_tree().create_timer(1.0, false).timeout
	porta.interagisci(giocatore)
	return true


func _attendi_scena(percorso: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != percorso or get_tree().get_first_node_in_group(&"player") == null:
		await get_tree().process_frame
	await get_tree().create_timer(0.5, false).timeout
