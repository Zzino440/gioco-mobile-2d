class_name Minimappa
extends Control
## Minimappa rotonda in alto a destra: il giocatore è la freccia al centro (il nord è in alto,
## come la telecamera), i nemici sono punti rossi, le cose con cui interagire punti d'oro.
## Chi è fuori dal cerchio resta sul bordo, così si vede da che parte arriva.
## Per far comparire altro sulla mappa: aggiungere il nodo 3D al gruppo "punti_mappa".

## Metri di mondo mostrati dal centro al bordo.
@export var raggio_metri: float = 24.0

const ANELLO: Texture2D = preload("res://assets/ui/cornici/mappa.png")
const COLORE_FONDO: Color = Color(0.11, 0.16, 0.21, 0.82)
const COLORE_NEMICO: Color = Color(0.92, 0.3, 0.26)
const COLORE_PUNTO: Color = Color(0.96, 0.8, 0.45)

var _giocatore: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if not is_instance_valid(_giocatore):
		_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
	queue_redraw()


func _draw() -> void:
	var centro: Vector2 = size / 2.0
	var raggio: float = minf(size.x, size.y) / 2.0 * 0.86
	draw_circle(centro, raggio, COLORE_FONDO)
	# Reticolo leggero, come una carta incisa.
	for k: int in [1, 2]:
		draw_arc(centro, raggio * k / 3.0, 0.0, TAU, 48, Color(0.75, 0.85, 0.95, 0.12), 2.0, true)
	draw_line(centro - Vector2(raggio, 0), centro + Vector2(raggio, 0), Color(0.75, 0.85, 0.95, 0.1), 2.0)
	draw_line(centro - Vector2(0, raggio), centro + Vector2(0, raggio), Color(0.75, 0.85, 0.95, 0.1), 2.0)
	if is_instance_valid(_giocatore):
		var scala: float = raggio / raggio_metri
		for nodo: Node in get_tree().get_nodes_in_group(&"enemies"):
			var nemico: Node3D = nodo as Node3D
			if nemico == null or (nemico.has_method(&"is_alive") and not nemico.is_alive()):
				continue
			_punto(centro, raggio, scala, nemico.global_position, COLORE_NEMICO, 7.0)
		for gruppo: StringName in [&"interagibili", &"punti_mappa"]:
			for nodo: Node in get_tree().get_nodes_in_group(gruppo):
				if nodo is Node3D and (nodo as Node3D).is_visible_in_tree():
					_punto(centro, raggio, scala, (nodo as Node3D).global_position, COLORE_PUNTO, 6.0)
		_freccia(centro)
	var lato: float = minf(size.x, size.y)
	draw_texture_rect(ANELLO, Rect2(centro - Vector2(lato, lato) / 2.0, Vector2(lato, lato)), false)
	# Nord
	var font: Font = get_theme_default_font()
	var dimensione: int = roundi(lato * 0.13)
	var pos_n: Vector2 = centro + Vector2(-dimensione * 0.32, -lato / 2.0 + dimensione * 0.95)
	draw_string_outline(font, pos_n, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione, 6, Color(0.05, 0.04, 0.02))
	draw_string(font, pos_n, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione, Color(0.98, 0.84, 0.52))


func _punto(centro: Vector2, raggio: float, scala: float, posizione: Vector3, colore: Color, r: float) -> void:
	var d: Vector3 = posizione - _giocatore.global_position
	var p: Vector2 = Vector2(d.x, d.z) * scala
	var fuori: bool = p.length() > raggio - r
	if fuori:
		p = p.normalized() * (raggio - r)
	draw_circle(centro + p, r + 2.0, Color(0.02, 0.03, 0.05, 0.9))
	draw_circle(centro + p, r, Color(colore, 0.6 if fuori else 1.0))


func _freccia(centro: Vector2) -> void:
	var verso: Vector3 = Vector3(0, 0, 1)
	if "direzione" in _giocatore:
		verso = _giocatore.get(&"direzione")
	var angolo: float = atan2(verso.x, -verso.z) if Vector2(verso.x, verso.z).length() > 0.01 else PI
	var punti: PackedVector2Array = PackedVector2Array([Vector2(0, -13), Vector2(10, 10), Vector2(0, 5), Vector2(-10, 10)])
	var ruotati: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in punti:
		ruotati.append(centro + p.rotated(angolo))
	var contorno: PackedVector2Array = ruotati.duplicate()
	contorno.append(ruotati[0])
	draw_polyline(contorno, Color(0.02, 0.03, 0.05), 5.0, true)
	draw_colored_polygon(ruotati, Color(0.93, 0.97, 1.0))
