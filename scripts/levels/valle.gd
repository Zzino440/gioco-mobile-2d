class_name Valle
extends Node3D
## Valle innevata in 3D. Tutto il paesaggio nasce da qui, sempre uguale (stesso seme):
## terreno a facce piatte, lago ghiacciato, alberi, rocce, montagne, accampamento e nevicata.
##
## I personaggi non usano la gravità: chiedono al nodo del gruppo "terreno"
## l'altezza del suolo con `altezza_in()` e restano dentro la valle con `limita()`.
## Giocatore e nemici si mettono nella scena `snowy_valley.tscn` come nodi normali.

const GRUPPO_TERRENO: StringName = &"terreno"

## Lato di un riquadro del terreno, in metri, e numero di riquadri per lato.
const CELLA: float = 1.5
const CELLE: int = 84
## Mezza larghezza e mezza profondità della zona in cui si cammina, con gli angoli arrotondati.
const META_VALLE: Vector2 = Vector2(34.0, 23.0)
const ARROTONDAMENTO: float = 14.0
const LIVELLO_ACQUA: float = -0.45
## Specchi d'acqua che formano il lago: x, z e raggio.
const LAGHI: Array[Vector3] = [Vector3(12.0, -10.5, 7.5), Vector3(19.5, -14.0, 6.0), Vector3(7.0, -15.5, 4.5)]
## Zona piatta e sgombra attorno al punto di partenza (l'accampamento).
const RAGGIO_CAMPO: float = 8.0
const SEME: int = 7
## Dove sta il falò dell'accampamento (x, z).
const FUOCO: Vector2 = Vector2(3.2, -2.6)
## Oltre questa altezza in pixel la scena 3D viene disegnata più piccola e ingrandita: sui telefoni
## con schermo molto definito si risparmia tanta batteria senza differenze visibili.
const ALTEZZA_3D_MASSIMA: float = 900.0

const MODELLI: String = "res://assets/models/"
const SHADER_NEVE: Shader = preload("res://assets/shaders/neve_sopra.gdshader")
const SHADER_LAGO: Shader = preload("res://assets/shaders/lago_ghiacciato.gdshader")

var _altezze: PackedFloat32Array = PackedFloat32Array()
var _rumore: FastNoiseLite
var _rumore_fine: FastNoiseLite
var _casuale: RandomNumberGenerator = RandomNumberGenerator.new()
var _ostacoli: StaticBody3D
var _nevicata: CPUParticles3D
var _luce_fuoco: OmniLight3D
var _tempo: float = 0.0
var _fps_segnalati: bool = false
var _materiali_neve: Dictionary = {}


func _enter_tree() -> void:
	# Prima dei figli: così giocatore e nemici trovano subito il terreno su cui appoggiarsi.
	add_to_group(GRUPPO_TERRENO)
	if _altezze.is_empty():
		_calcola_altezze()


func _ready() -> void:
	_casuale.seed = SEME
	_ostacoli = StaticBody3D.new()
	_ostacoli.name = "Ostacoli"
	add_child(_ostacoli)
	_crea_terreno()
	_crea_lago()
	_crea_accampamento()
	_spargi_natura()
	_nevicata = Effetti.nevicata(Vector3(40.0, 1.0, 30.0), 300)
	add_child(_nevicata)
	get_viewport().size_changed.connect(_adatta_risoluzione)
	_adatta_risoluzione()


func _process(delta: float) -> void:
	_tempo += delta
	if not _fps_segnalati and _tempo > 4.0:
		# Una riga nel registro, utile per capire come gira su un telefono o nella prova automatica.
		_fps_segnalati = true
		print("[gioco] valle pronta: %d fotogrammi al secondo, 3D al %d%%" % [Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100.0)])
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		# La neve cade sempre attorno al punto guardato dalla telecamera.
		var avanti: Vector3 = -camera.global_basis.z
		var centro: Vector3 = camera.global_position + avanti * 20.0
		_nevicata.global_position = Vector3(centro.x - 3.0, altezza_in(centro) + 12.0, centro.z - 2.0)
	if _luce_fuoco != null:
		_luce_fuoco.light_energy = 2.2 + 0.5 * sin(_tempo * 11.0) * sin(_tempo * 7.3)


# ---------------------------------------------------------------- terreno

## Altezza del suolo sotto un punto (conta solo x e z).
func altezza_in(punto: Vector3) -> float:
	var meta: float = CELLE * CELLA * 0.5
	var gx: float = clampf((punto.x + meta) / CELLA, 0.0, CELLE - 0.001)
	var gz: float = clampf((punto.z + meta) / CELLA, 0.0, CELLE - 0.001)
	var i: int = int(gx)
	var j: int = int(gz)
	var fx: float = gx - i
	var fz: float = gz - j
	var lato: int = CELLE + 1
	var a: float = _altezze[j * lato + i]
	var b: float = _altezze[j * lato + i + 1]
	var c: float = _altezze[(j + 1) * lato + i]
	var d: float = _altezze[(j + 1) * lato + i + 1]
	# Stessa divisione in due triangoli della mesh, così i piedi toccano davvero il suolo.
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


## Distanza dal bordo della zona in cui si cammina: negativa dentro, positiva fuori.
func distanza_dal_bordo(x: float, z: float) -> float:
	var q: Vector2 = Vector2(absf(x), absf(z)) - (META_VALLE - Vector2(ARROTONDAMENTO, ARROTONDAMENTO))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - ARROTONDAMENTO


## Riporta un punto dentro la valle se ne è uscito.
func limita(punto: Vector3) -> Vector3:
	var fuori: float = distanza_dal_bordo(punto.x, punto.z)
	if fuori <= 0.0:
		return punto
	var passo: float = 0.1
	var pendenza: Vector2 = Vector2(
		distanza_dal_bordo(punto.x + passo, punto.z) - distanza_dal_bordo(punto.x - passo, punto.z),
		distanza_dal_bordo(punto.x, punto.z + passo) - distanza_dal_bordo(punto.x, punto.z - passo))
	if pendenza.length() < 0.0001:
		return punto
	pendenza = pendenza.normalized() * fuori
	return Vector3(punto.x - pendenza.x, punto.y, punto.z - pendenza.y)


func _profondita_lago(x: float, z: float) -> float:
	var k: float = 0.0
	for lago: Vector3 in LAGHI:
		var dist: float = Vector2(x - lago.x, z - lago.y).length()
		k = maxf(k, 1.0 - smoothstep(lago.z * 0.7, lago.z * 1.2, dist))
	return k


func _calcola_altezze() -> void:
	_rumore = FastNoiseLite.new()
	_rumore.seed = SEME
	_rumore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rumore.frequency = 0.035
	_rumore_fine = FastNoiseLite.new()
	_rumore_fine.seed = SEME + 1
	_rumore_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_rumore_fine.frequency = 0.16
	var lato: int = CELLE + 1
	var meta: float = CELLE * CELLA * 0.5
	_altezze.resize(lato * lato)
	for j: int in lato:
		for i: int in lato:
			var x: float = i * CELLA - meta
			var z: float = j * CELLA - meta
			_altezze[j * lato + i] = _altezza_teorica(x, z)


func _altezza_teorica(x: float, z: float) -> float:
	# Dossi dolci nella valle.
	var h: float = _rumore.get_noise_2d(x, z) * 1.1 + _rumore_fine.get_noise_2d(x, z) * 0.18
	# Il campo di partenza è piatto.
	h = lerpf(0.0, h, smoothstep(RAGGIO_CAMPO * 0.5, RAGGIO_CAMPO * 1.6, Vector2(x, z).length()))
	# Conca del lago.
	h = lerpf(h, -1.6, _profondita_lago(x, z))
	# Fuori dalla valle il terreno sale e diventa montagna.
	var fuori: float = smoothstep(-2.0, 26.0, distanza_dal_bordo(x, z))
	h += fuori * fuori * 16.0 + fuori * _rumore_fine.get_noise_2d(x * 0.4, z * 0.4) * 3.5
	return h


func _crea_terreno() -> void:
	var lato: int = CELLE + 1
	var meta: float = CELLE * CELLA * 0.5
	var vertici: PackedVector3Array = PackedVector3Array()
	var normali: PackedVector3Array = PackedVector3Array()
	var colori: PackedColorArray = PackedColorArray()
	vertici.resize(CELLE * CELLE * 6)
	normali.resize(vertici.size())
	colori.resize(vertici.size())
	var n: int = 0
	for j: int in CELLE:
		for i: int in CELLE:
			var x: float = i * CELLA - meta
			var z: float = j * CELLA - meta
			var a: Vector3 = Vector3(x, _altezze[j * lato + i], z)
			var b: Vector3 = Vector3(x + CELLA, _altezze[j * lato + i + 1], z)
			var c: Vector3 = Vector3(x, _altezze[(j + 1) * lato + i], z + CELLA)
			var d: Vector3 = Vector3(x + CELLA, _altezze[(j + 1) * lato + i + 1], z + CELLA)
			for tri: Array in [[a, b, c], [b, d, c]]:
				var normale: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
				var colore: Color = _colore_suolo((tri[0] + tri[1] + tri[2]) / 3.0, normale)
				for k: int in 3:
					vertici[n] = tri[k]
					normali[n] = normale
					colori[n] = colore
					n += 1
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vertici
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_COLOR] = colori
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.vertex_color_use_as_albedo = true
	materiale.vertex_color_is_srgb = true
	materiale.roughness = 0.92
	materiale.metallic_specular = 0.25
	mesh.surface_set_material(0, materiale)
	var suolo: MeshInstance3D = MeshInstance3D.new()
	suolo.name = "Suolo"
	suolo.mesh = mesh
	# Il suolo riceve le ombre ma non serve che ne faccia: così il sole costa meno.
	suolo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(suolo)


func _colore_suolo(centro: Vector3, normale: Vector3) -> Color:
	var macchia: float = _rumore_fine.get_noise_2d(centro.x * 0.5 + 40.0, centro.z * 0.5) * 0.5 + 0.5
	var colore: Color = Color(0.66, 0.73, 0.86).lerp(Color(0.80, 0.84, 0.92), macchia)
	# Roccia sulle pareti ripide.
	colore = colore.lerp(Color(0.40, 0.44, 0.52), smoothstep(0.86, 0.66, normale.y))
	# Riva bagnata e fondale.
	colore = colore.lerp(Color(0.60, 0.74, 0.85), smoothstep(LIVELLO_ACQUA + 0.7, LIVELLO_ACQUA + 0.1, centro.y))
	colore = colore.lerp(Color(0.20, 0.36, 0.46), smoothstep(LIVELLO_ACQUA, LIVELLO_ACQUA - 0.6, centro.y))
	var variazione: float = _casuale.randf_range(-0.012, 0.012)
	return Color(colore.r + variazione, colore.g + variazione, colore.b + variazione)


# ---------------------------------------------------------------- lago

func _crea_lago() -> void:
	var area: Rect2 = Rect2(LAGHI[0].x, LAGHI[0].y, 0.0, 0.0)
	for lago: Vector3 in LAGHI:
		area = area.expand(Vector2(lago.x - lago.z * 1.3, lago.y - lago.z * 1.3))
		area = area.expand(Vector2(lago.x + lago.z * 1.3, lago.y + lago.z * 1.3))
		# Muro invisibile: non si cammina nell'acqua.
		_aggiungi_ostacolo(Vector3(lago.x, LIVELLO_ACQUA, lago.y), lago.z * 0.96)
	var piano: PlaneMesh = PlaneMesh.new()
	piano.size = area.size
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = SHADER_LAGO
	piano.material = materiale
	var acqua: MeshInstance3D = MeshInstance3D.new()
	acqua.name = "Lago"
	acqua.mesh = piano
	acqua.position = Vector3(area.get_center().x, LIVELLO_ACQUA, area.get_center().y)
	acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(acqua)


# ---------------------------------------------------------------- oggetti

func _aggiungi_ostacolo(posizione: Vector3, raggio: float) -> void:
	var forma: CylinderShape3D = CylinderShape3D.new()
	forma.radius = raggio
	forma.height = 8.0
	var collisione: CollisionShape3D = CollisionShape3D.new()
	collisione.shape = forma
	collisione.position = posizione
	_ostacoli.add_child(collisione)


func _mesh_di(percorso: String) -> Mesh:
	var scena: Node = (load(MODELLI + percorso) as PackedScene).instantiate()
	var parti: Array[Node] = scena.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (parti[0] as MeshInstance3D).mesh if not parti.is_empty() else null
	scena.free()
	return mesh


## Materiale "con la neve sopra" che riusa la texture del pacchetto.
func _materiale_neve(mesh: Mesh, quantita: float, tinta: Color = Color.WHITE, brina: float = 0.0) -> ShaderMaterial:
	var chiave: String = "%s|%.2f|%s|%.2f" % [mesh.surface_get_material(0).get_rid(), quantita, tinta, brina]
	if _materiali_neve.has(chiave):
		return _materiali_neve[chiave]
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = SHADER_NEVE
	var originale: BaseMaterial3D = mesh.surface_get_material(0) as BaseMaterial3D
	if originale != null:
		materiale.set_shader_parameter(&"atlante", originale.albedo_texture)
	materiale.set_shader_parameter(&"quantita_neve", quantita)
	materiale.set_shader_parameter(&"tinta", tinta)
	materiale.set_shader_parameter(&"brina", brina)
	_materiali_neve[chiave] = materiale
	return materiale


## Disegna tante copie dello stesso modello in un colpo solo (leggero per il telefono).
func _crea_gruppo(nome: String, mesh: Mesh, posizioni: Array[Transform3D], materiale: Material, ombre: bool = true) -> void:
	if posizioni.is_empty() or mesh == null:
		return
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = posizioni.size()
	for i: int in posizioni.size():
		multi.set_instance_transform(i, posizioni[i])
	var nodo: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodo.name = nome
	nodo.multimesh = multi
	nodo.material_override = materiale
	if not ombre:
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)


func _posa(x: float, z: float, scala: Vector3, giro: float, affonda: float = 0.0) -> Transform3D:
	var base: Basis = Basis(Vector3.UP, giro).scaled(scala)
	return Transform3D(base, Vector3(x, altezza_in(Vector3(x, 0.0, z)) - affonda, z))


func _troppo_vicino(punto: Vector2, altri: Array[Vector2], distanza: float) -> bool:
	for altro: Vector2 in altri:
		if punto.distance_squared_to(altro) < distanza * distanza:
			return true
	return false


func _spargi_natura() -> void:
	# Punti da lasciare liberi: dove partono i nemici.
	var liberi: Array[Vector2] = []
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		if nemico is Node3D:
			liberi.append(Vector2((nemico as Node3D).global_position.x, (nemico as Node3D).global_position.z))
	var limite: float = CELLE * CELLA * 0.5 - 4.0

	# --- Alberi: boschetti nella valle, bosco fitto sui pendii attorno.
	var mesh_alberi: Array[Mesh] = [_mesh_di("natura/tree_single_A.gltf"), _mesh_di("natura/tree_single_B.gltf")]
	var pose_alberi: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var occupati: Array[Vector2] = []
	for tentativo: int in 5200:
		var x: float = _casuale.randf_range(-limite, limite)
		var z: float = _casuale.randf_range(-limite, limite)
		var bordo: float = distanza_dal_bordo(x, z)
		var punto: Vector2 = Vector2(x, z)
		if bordo > 30.0 or punto.length() < RAGGIO_CAMPO + 1.0:
			continue
		if altezza_in(Vector3(x, 0.0, z)) < LIVELLO_ACQUA + 0.5:
			continue
		var dentro: bool = bordo < -2.0
		var boschetto: float = _rumore.get_noise_2d(x * 1.6 + 200.0, z * 1.6)
		var probabilita: float = clampf(boschetto * 1.3 - 0.12, 0.0, 0.6) if dentro else 0.9
		if _casuale.randf() > probabilita:
			continue
		if _troppo_vicino(punto, occupati, 2.6 if dentro else 2.1) or _troppo_vicino(punto, liberi, 4.0):
			continue
		occupati.append(punto)
		var scala: float = _casuale.randf_range(4.6, 6.8) * (1.0 if dentro else _casuale.randf_range(1.0, 1.35))
		var tipo: int = _casuale.randi() % 2
		(pose_alberi[tipo] as Array[Transform3D]).append(_posa(x, z, Vector3(scala, scala * _casuale.randf_range(0.95, 1.2), scala), _casuale.randf() * TAU))
		if bordo < 3.0:
			_aggiungi_ostacolo(Vector3(x, altezza_in(Vector3(x, 0.0, z)), z), scala * 0.085)
	for tipo: int in 2:
		_crea_gruppo("Alberi%d" % tipo, mesh_alberi[tipo], pose_alberi[tipo], _materiale_neve(mesh_alberi[tipo], 0.45, Color(0.42, 0.62, 0.6), 0.32))

	# --- Rocce.
	var nomi_rocce: Array[String] = ["rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D", "rock_single_E"]
	for nome: String in nomi_rocce:
		var mesh: Mesh = _mesh_di("natura/%s.gltf" % nome)
		var pose: Array[Transform3D] = []
		for tentativo: int in 60:
			var x: float = _casuale.randf_range(-limite, limite)
			var z: float = _casuale.randf_range(-limite, limite)
			var bordo: float = distanza_dal_bordo(x, z)
			var punto: Vector2 = Vector2(x, z)
			if bordo > 24.0 or punto.length() < RAGGIO_CAMPO + 2.0 or _casuale.randf() > (0.3 if bordo < -3.0 else 0.8):
				continue
			if _troppo_vicino(punto, occupati, 3.0) or _troppo_vicino(punto, liberi, 4.0):
				continue
			var scala: float = _casuale.randf_range(4.0, 9.0)
			occupati.append(punto)
			pose.append(_posa(x, z, Vector3(scala, scala * _casuale.randf_range(1.2, 1.8), scala), _casuale.randf() * TAU, 0.1))
			if bordo < 3.0 and altezza_in(Vector3(x, 0.0, z)) > LIVELLO_ACQUA:
				_aggiungi_ostacolo(Vector3(x, altezza_in(Vector3(x, 0.0, z)), z), scala * 0.115)
		_crea_gruppo(nome.to_pascal_case(), mesh, pose, _materiale_neve(mesh, 0.22, Color(0.62, 0.66, 0.74)))

	# --- Montagne tutto attorno, lontane: chiudono l'orizzonte.
	var cime: Array[Vector2] = []
	for nome: String in ["mountain_A", "mountain_B", "mountain_C"]:
		var mesh: Mesh = _mesh_di("natura/%s.gltf" % nome)
		var pose: Array[Transform3D] = []
		for tentativo: int in 400:
			var x: float = _casuale.randf_range(-limite, limite)
			var z: float = _casuale.randf_range(-limite, limite)
			var bordo: float = distanza_dal_bordo(x, z)
			if bordo < 15.0 or bordo > 32.0 or _troppo_vicino(Vector2(x, z), cime, 15.0):
				continue
			cime.append(Vector2(x, z))
			var scala: float = _casuale.randf_range(13.0, 19.0)
			pose.append(_posa(x, z, Vector3(scala, scala * _casuale.randf_range(1.0, 1.4), scala), _casuale.randf() * TAU, 2.0))
		_crea_gruppo(nome.to_pascal_case(), mesh, pose, _materiale_neve(mesh, 0.55), false)


func _metti_oggetto(percorso: String, posizione: Vector2, scala: float, giro_gradi: float, raggio_ostacolo: float = 0.0, neve: float = 0.25) -> Node3D:
	var oggetto: Node3D = (load(MODELLI + percorso) as PackedScene).instantiate() as Node3D
	oggetto.transform = _posa(posizione.x, posizione.y, Vector3.ONE * scala, deg_to_rad(giro_gradi))
	for parte: Node in oggetto.find_children("*", "MeshInstance3D", true, false):
		var mesh_parte: MeshInstance3D = parte as MeshInstance3D
		mesh_parte.material_override = _materiale_neve(mesh_parte.mesh, neve)
	add_child(oggetto)
	if raggio_ostacolo > 0.0:
		_aggiungi_ostacolo(oggetto.position, raggio_ostacolo)
	return oggetto


func _crea_accampamento() -> void:
	_metti_oggetto("oggetti/tent.gltf", Vector2(-4.2, -4.6), 6.0, 35.0, 1.5, 0.0)
	_metti_oggetto("oggetti/weaponrack.gltf", Vector2(-0.6, -5.6), 4.5, 8.0, 0.7)
	_metti_oggetto("oggetti/barrel.gltf", Vector2(-5.6, -1.6), 4.5, 0.0, 0.5)
	_metti_oggetto("oggetti/crate_A_big.gltf", Vector2(-5.2, -0.4), 4.5, 20.0, 0.6)
	_metti_oggetto("oggetti/crate_B_small.gltf", Vector2(-6.0, 0.4), 4.5, -15.0, 0.4)
	_metti_oggetto("oggetti/sack.gltf", Vector2(-4.6, 0.5), 4.5, 60.0)
	_metti_oggetto("oggetti/flag_blue.gltf", Vector2(-1.9, -6.4), 5.5, -20.0, 0.25, 0.0)
	# Falò: legna, fiamme e una luce calda che trema.
	var fuoco: Vector2 = FUOCO
	_metti_oggetto("oggetti/resource_lumber.gltf", fuoco, 2.6, 30.0, 0.6, 0.0)
	var suolo: float = altezza_in(Vector3(fuoco.x, 0.0, fuoco.y))
	# Cerchio di terra bruciata sotto la legna.
	var cenere: CylinderMesh = CylinderMesh.new()
	cenere.top_radius = 1.25
	cenere.bottom_radius = 1.45
	cenere.height = 0.12
	cenere.radial_segments = 9
	cenere.rings = 1
	var terra: StandardMaterial3D = StandardMaterial3D.new()
	terra.albedo_color = Color(0.2, 0.17, 0.16)
	terra.roughness = 1.0
	cenere.material = terra
	var macchia: MeshInstance3D = MeshInstance3D.new()
	macchia.mesh = cenere
	macchia.position = Vector3(fuoco.x, suolo + 0.03, fuoco.y)
	macchia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(macchia)
	var fiamme: CPUParticles3D = Effetti.fiamme()
	fiamme.position = Vector3(fuoco.x, suolo + 0.55, fuoco.y)
	add_child(fiamme)
	_luce_fuoco = OmniLight3D.new()
	_luce_fuoco.light_color = Color(1.0, 0.56, 0.22)
	_luce_fuoco.omni_range = 9.0
	_luce_fuoco.omni_attenuation = 1.4
	_luce_fuoco.position = Vector3(fuoco.x, suolo + 1.3, fuoco.y)
	add_child(_luce_fuoco)


# ---------------------------------------------------------------- prestazioni

func _adatta_risoluzione() -> void:
	var altezza: float = float(DisplayServer.window_get_size().y)
	if altezza > 0.0:
		get_viewport().scaling_3d_scale = clampf(ALTEZZA_3D_MASSIMA / altezza, 0.5, 1.0)
