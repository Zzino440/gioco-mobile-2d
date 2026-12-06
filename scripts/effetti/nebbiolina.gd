class_name Nebbiolina
extends MultiMeshInstance3D
## Nebbiolina a terra: pochi banchi bassi e sfilacciati nelle conche della zona e attorno ai laghi.
## Una MultiMesh (una draw call), quad orizzontali con `assets/shaders/nebbiolina.gdshader`.
## Solo con grafica Media e Alta: su Bassa resta spenta (costa riempimento di pixel, il limite dei telefoni).
## La crea la zona (`valle.gd`) dopo aver costruito il terreno; legge `altezza_in()`, `limita()` e `meta_valle`.

const LATO_BANCO: float = 10.0
## Quanto sta sollevato il banco sopra il fondo della conca.
const ALTEZZA: float = 0.55
const MASSIMO_CONCHE: int = 7
## Passo della griglia con cui si cercano le conche, e distanza minima tra due banchi.
const PASSO: float = 5.0
const DISTANZA_MINIMA: float = 11.0
## Di quanto il fondo deve stare sotto i dintorni (media a 7 m) per essere una conca.
const PROFONDITA_MINIMA: float = 0.25
const SHADER: Shader = preload("res://assets/shaders/nebbiolina.gdshader")

var _zona: Node3D
var _laghi: PackedVector3Array = PackedVector3Array()
var _livello_acqua: float = 0.0
var _attesa_qualita: float = 0.5


## `laghi` come in valle.gd: (x, z, raggio); `livello_acqua` è l'altezza del ghiaccio.
func _init(zona: Node3D = null, laghi: PackedVector3Array = PackedVector3Array(), livello_acqua: float = 0.0) -> void:
	_zona = zona
	_laghi = laghi
	_livello_acqua = livello_acqua
	name = "Nebbiolina"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	if _zona == null:
		_zona = get_parent() as Node3D
	var banchi: Array[Vector4] = _trova_banchi()
	var quadrato := QuadMesh.new()
	quadrato.size = Vector2(LATO_BANCO, LATO_BANCO)
	quadrato.orientation = PlaneMesh.FACE_Y
	var materiale := ShaderMaterial.new()
	materiale.shader = SHADER
	quadrato.material = materiale
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quadrato
	multimesh.instance_count = banchi.size()
	var casuale := RandomNumberGenerator.new()
	casuale.seed = 4242
	var minimo := Vector3(INF, INF, INF)
	var massimo := -minimo
	for i: int in banchi.size():
		var b: Vector4 = banchi[i]
		var base := Basis(Vector3.UP, casuale.randf() * TAU).scaled(Vector3.ONE * b.w)
		var posizione := Vector3(b.x, b.y, b.z) - global_position
		multimesh.set_instance_transform(i, Transform3D(base, posizione))
		multimesh.set_instance_color(i, Color(1, 1, 1, casuale.randf_range(0.75, 1.0)))
		minimo = minimo.min(posizione)
		massimo = massimo.max(posizione)
	if not banchi.is_empty():
		var mezzo: float = LATO_BANCO * 0.8
		custom_aabb = AABB(minimo - Vector3(mezzo, 1, mezzo), massimo - minimo + Vector3(mezzo * 2.0, 2, mezzo * 2.0))
	_aggiorna_qualita()


## Controlla il preset due volte al secondo invece di collegarsi al segnale di Impostazioni: nella build web
## il collegamento a un nodo della zona, liberato al cambio di scena, dava un errore del motore (object.h).
func _process(delta: float) -> void:
	_attesa_qualita -= delta
	if _attesa_qualita <= 0.0:
		_attesa_qualita = 0.5
		_aggiorna_qualita()


func _aggiorna_qualita() -> void:
	var impostazioni: Node = get_node_or_null(^"/root/Impostazioni")
	var accesa: bool = impostazioni == null or int(impostazioni.get(&"qualita")) >= QualitaGrafica.Livello.MEDIA
	if visible != accesa:
		visible = accesa


## Banchi come (x, y, z, scala): attorno ai laghi e nelle conche più profonde, mai troppo vicini.
func _trova_banchi() -> Array[Vector4]:
	var banchi: Array[Vector4] = []
	for lago: Vector3 in _laghi:
		# Uno sul ghiaccio e qualcuno sulla riva, sottovento.
		var centro := Vector3(lago.x, 0.0, lago.y)
		_aggiungi(banchi, centro, 1.2)
		for k: int in 3:
			var angolo: float = 0.6 + k * 2.1
			_aggiungi(banchi, centro + Vector3(cos(angolo), 0, sin(angolo)) * lago.z, 0.9)
	var conche: Array[Vector3] = []
	var meta_valle: Vector2 = _zona.get(&"meta_valle") if &"meta_valle" in _zona else Vector2(40, 40)
	var x: float = -meta_valle.x
	while x <= meta_valle.x:
		var z: float = -meta_valle.y
		while z <= meta_valle.y:
			var punto: Vector3 = _zona.limita(Vector3(x, 0, z))
			if punto.distance_to(Vector3(x, 0, z)) < 0.5:
				var fondo: float = _zona.altezza_in(punto)
				var attorno: float = 0.0
				var dentro: bool = true
				for k: int in 8:
					var angolo: float = k * TAU / 8.0
					var vicino: Vector3 = punto + Vector3(cos(angolo), 0, sin(angolo)) * 7.0
					# Lungo i bordi la valle sale verso i monti: non è una conca, è un pendio.
					dentro = dentro and _zona.limita(vicino).distance_to(vicino) < 0.5
					attorno += _zona.altezza_in(vicino)
				var profondita: float = attorno / 8.0 - fondo
				if dentro and profondita > PROFONDITA_MINIMA:
					conche.append(Vector3(punto.x, profondita, punto.z))
			z += PASSO
		x += PASSO
	conche.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	var prese: int = 0
	for c: Vector3 in conche:
		if prese >= MASSIMO_CONCHE:
			break
		if _aggiungi(banchi, Vector3(c.x, 0, c.z), 1.0):
			prese += 1
	return banchi


func _aggiungi(banchi: Array[Vector4], punto: Vector3, scala: float) -> bool:
	for b: Vector4 in banchi:
		if Vector2(b.x - punto.x, b.z - punto.z).length() < DISTANZA_MINIMA * minf(scala, b.w):
			return false
	# Sul lago conta il ghiaccio, non il fondo sotto.
	var suolo: float = _zona.altezza_in(punto)
	for lago: Vector3 in _laghi:
		if Vector2(punto.x - lago.x, punto.z - lago.y).length() < lago.z:
			suolo = maxf(suolo, _livello_acqua)
	banchi.append(Vector4(punto.x, suolo + ALTEZZA, punto.z, scala))
	return true
