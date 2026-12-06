class_name Minimappa
extends Control
## Minimappa rotonda in alto a destra: il giocatore è la freccia al centro (il nord è in alto,
## come la telecamera), i nemici sono punti rossi, le cose con cui interagire punti d'oro.
## Chi è fuori dal cerchio resta sul bordo, così si vede da che parte arriva.
## Per far comparire altro sulla mappa: aggiungere il nodo 3D al gruppo "punti_mappa".
## I posti importanti (banco, magazzino) hanno una variabile `icona_mappa: Texture2D`: al posto del punto
## si disegna l'icona su un disco scuro, così si riconoscono a colpo d'occhio.

## Metri di mondo mostrati dal centro al bordo.
@export var raggio_metri: float = 24.0

const ANELLO: Texture2D = preload("res://assets/ui/cornici/mappa.png")
const FONDO: Texture2D = preload("res://assets/ui/cornici/mappa_fondo.png")
const PUNTO: Texture2D = preload("res://assets/ui/cornici/mappa_punto.png")
const FRECCIA: Texture2D = preload("res://assets/ui/cornici/mappa_freccia.png")
const COLORE_NEMICO: Color = Color(0.92, 0.3, 0.26)
const COLORE_PUNTO: Color = Color(0.96, 0.8, 0.45)
const COLORE_DISCO: Color = Color(0.08, 0.07, 0.06, 0.92)
const LATO_ICONA: float = 30.0
## Ogni quanto si ridisegna: la mappa non serve a 60 fotogrammi e ogni disegno costa.
const INTERVALLO: float = 0.2

var _giocatore: Node3D
var _attesa: float = 0.0
var _nord: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Solo immagini, una sopra l'altra: il motore le raggruppa in pochissime draw call.
	_nord = Label.new()
	_nord.text = "N"
	_nord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nord.add_theme_color_override(&"font_color", Color(0.98, 0.84, 0.52))
	_nord.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.02))
	_nord.add_theme_constant_override(&"outline_size", 6)
	add_child(_nord)
	resized.connect(_posiziona_nord)
	_posiziona_nord()


func _posiziona_nord() -> void:
	var lato: float = minf(size.x, size.y)
	var dimensione: int = maxi(roundi(lato * 0.13), 8)
	_nord.add_theme_font_size_override(&"font_size", dimensione)
	_nord.size = Vector2(lato * 0.3, dimensione * 1.4)
	_nord.position = Vector2(size.x / 2.0 - _nord.size.x / 2.0, size.y / 2.0 - lato / 2.0 - dimensione * 0.05)


func _process(delta: float) -> void:
	if not is_instance_valid(_giocatore):
		_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
	_attesa -= delta
	if _attesa <= 0.0:
		_attesa = INTERVALLO
		queue_redraw()


func _draw() -> void:
	var centro: Vector2 = size / 2.0
	var lato: float = minf(size.x, size.y)
	var quadrato: Rect2 = Rect2(centro - Vector2(lato, lato) / 2.0, Vector2(lato, lato))
	var raggio: float = lato / 2.0 * 0.86
	draw_texture_rect(FONDO, quadrato, false)
	if is_instance_valid(_giocatore):
		var scala: float = raggio / raggio_metri
		for nodo: Node in get_tree().get_nodes_in_group(&"enemies"):
			var nemico: Node3D = nodo as Node3D
			if nemico == null or (nemico.has_method(&"is_alive") and not nemico.is_alive()):
				continue
			_punto(centro, raggio, scala, nemico.global_position, COLORE_NEMICO, 9.0)
		var con_icona: Array[Node3D] = []
		for gruppo: StringName in [&"interagibili", &"punti_mappa"]:
			for nodo: Node in get_tree().get_nodes_in_group(gruppo):
				if nodo is Node3D and (nodo as Node3D).is_visible_in_tree():
					if nodo.get(&"icona_mappa") is Texture2D:
						if not con_icona.has(nodo):
							con_icona.append(nodo)
					else:
						_punto(centro, raggio, scala, (nodo as Node3D).global_position, COLORE_PUNTO, 6.0)
		# Prima tutti i dischi (stessa texture dei punti: si raggruppano), poi le icone.
		for nodo: Node3D in con_icona:
			draw_texture_rect(PUNTO, _rettangolo_icona(centro, raggio, scala, nodo.global_position, 1.0), false, COLORE_DISCO)
		for nodo: Node3D in con_icona:
			draw_texture_rect(nodo.get(&"icona_mappa"), _rettangolo_icona(centro, raggio, scala, nodo.global_position, 0.8), false)
		_freccia(centro)
	draw_texture_rect(ANELLO, quadrato, false)


func _punto(centro: Vector2, raggio: float, scala: float, posizione: Vector3, colore: Color, r: float) -> void:
	var d: Vector3 = posizione - _giocatore.global_position
	var p: Vector2 = Vector2(d.x, d.z) * scala
	var fuori: bool = p.length() > raggio - r
	if fuori:
		p = p.normalized() * (raggio - r)
	draw_texture_rect(PUNTO, Rect2(centro + p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(colore, 0.6 if fuori else 1.0))


func _rettangolo_icona(centro: Vector2, raggio: float, scala: float, posizione: Vector3, parte: float) -> Rect2:
	var r: float = LATO_ICONA / 2.0
	var d: Vector3 = posizione - _giocatore.global_position
	var p: Vector2 = Vector2(d.x, d.z) * scala
	if p.length() > raggio - r:
		p = p.normalized() * (raggio - r)
	return Rect2(centro + p - Vector2(r, r) * parte, Vector2(r, r) * 2.0 * parte)


func _freccia(centro: Vector2) -> void:
	var verso: Vector3 = Vector3(0, 0, 1)
	if "direzione" in _giocatore:
		verso = _giocatore.get(&"direzione")
	var angolo: float = atan2(verso.x, -verso.z) if Vector2(verso.x, verso.z).length() > 0.01 else PI
	draw_set_transform(centro, angolo)
	draw_texture_rect(FRECCIA, Rect2(Vector2(-20, -20), Vector2(40, 40)), false)
	draw_set_transform(Vector2.ZERO)
