extends Node
## Demo della raccolta (?scena=demo_raccolta nella build web): la valle senza nemici, con un albero,
## una roccia, una vena di rame luminosa, una vena di ferro (serve il piccone di rame) ed erbe
## attorno al punto di partenza. La usa tools/demo_raccolta_test.mjs.


func _ready() -> void:
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		nemico.queue_free()
	print("[gioco] demo raccolta pronta")
