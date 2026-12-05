class_name PuntiProva
extends RefCounted
## Comunica alle prove automatiche (tools/smoke_test.mjs) dove si trovano i pulsanti,
## così le prove toccano lo schermo come un giocatore anche se l'interfaccia cambia.
## Scrive in console "[ui] pos <nome> <x> <y> <larghezza vista>" solo nella build web.


static func segnala(nome: String, nodo: CanvasItem) -> void:
	if not OS.has_feature("web") or nodo == null or not nodo.is_inside_tree():
		return
	var centro: Vector2
	if nodo is Control:
		centro = (nodo as Control).get_global_rect().get_center()
	elif nodo is TouchScreenButton:
		var b: TouchScreenButton = nodo as TouchScreenButton
		centro = b.get_global_transform_with_canvas() * (b.texture_normal.get_size() / 2.0)
	else:
		centro = (nodo as Node2D).get_global_transform_with_canvas().origin
	var larghezza: float = nodo.get_viewport().get_visible_rect().size.x
	print("[ui] pos %s %d %d %d" % [nome, roundi(centro.x), roundi(centro.y), roundi(larghezza)])


## Come segnala(), ma aspetta che i contenitori abbiano sistemato le posizioni.
static func segnala_dopo(nome: String, nodo: CanvasItem) -> void:
	if not OS.has_feature("web") or nodo == null or not nodo.is_inside_tree():
		return
	# L'albero si prende subito: nel frattempo il nodo può uscire di scena (cambio di scena, pausa).
	var albero: SceneTree = nodo.get_tree()
	await albero.process_frame
	await albero.process_frame
	if is_instance_valid(nodo) and nodo.is_inside_tree():
		segnala(nome, nodo)
