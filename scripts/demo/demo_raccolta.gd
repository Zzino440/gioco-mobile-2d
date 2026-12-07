extends Node
## Demo della raccolta (?scena=demo_raccolta nella build web): la valle senza nemici, con un albero,
## una roccia, una vena di rame luminosa, una vena di ferro (serve il piccone temprato) ed erbe
## attorno al punto di partenza. La usa tools/demo_raccolta_test.mjs.
## Scrive in console dove si trova il pulsante "interagisci" dell'Hud ("[demo] pos interagisci x y larghezza").

var _visibile: bool = false


func _ready() -> void:
	# Via anche il manichino del campo: la mira automatica deve trovare solo i nodi di raccolta.
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"bersagli"):
		nemico.queue_free()
	# Si parte con accetta e piccone di ferro, come dopo il passo "attrezzi" del tutorial.
	Raccolta.migliora_attrezzo(&"ascia", 1)
	Raccolta.migliora_attrezzo(&"piccone", 1)
	print("[demo] demo raccolta pronta")
	print("[gioco] demo raccolta pronta")


func _process(_delta: float) -> void:
	var centro: Vector2 = _centro_pulsante()
	var visibile: bool = centro != Vector2.INF
	if visibile and not _visibile:
		print("[demo] pos interagisci %d %d %d" % [centro.x, centro.y, get_viewport().get_visible_rect().size.x])
	_visibile = visibile


## Centro del pulsante "interagisci" dell'Hud se è visibile, altrimenti Vector2.INF.
func _centro_pulsante() -> Vector2:
	for nodo: Node in get_tree().root.find_children("*", "TouchScreenButton", true, false):
		var pulsante: TouchScreenButton = nodo as TouchScreenButton
		if pulsante.action != &"interagisci" or not pulsante.is_visible_in_tree():
			continue
		var meta: Vector2 = pulsante.texture_normal.get_size() * 0.5 if pulsante.texture_normal != null else Vector2.ZERO
		return pulsante.global_position + meta * pulsante.global_scale
	return Vector2.INF
