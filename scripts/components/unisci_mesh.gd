class_name UnisciMesh
extends RefCounted
## Unisce i pezzi di un personaggio animato (corpo, vestiti, capelli...) in una sola mesh con una
## superficie per materiale. Ogni superficie è una draw call (due con le ombre): un personaggio Quaternius
## ha 13-15 pezzi, dopo l'unione 4-5. Le ossa restano le stesse, quindi le animazioni non cambiano.
## Di solito l'unione è già fatta nelle scene dei personaggi da tools/ottimizza_personaggi.gd (con i livelli
## di dettaglio, LOD); a runtime `personaggio()` unisce solo ciò che è rimasto separato.
## Il risultato si tiene in memoria per tipo di personaggio: tutti i draugr uguali usano la stessa mesh.

static var _cache: Dictionary = {}


## Unisce i MeshInstance3D visibili e animati sotto `radice` che usano lo scheletro `scheletro`.
## `chiave` identifica il tipo di personaggio (stesso modello e stessi pezzi nascosti = stessa mesh).
## Restituisce il nuovo MeshInstance3D, o null se non c'era niente da unire.
static func personaggio(radice: Node, scheletro: Skeleton3D, chiave: String) -> MeshInstance3D:
	var pezzi: Array[MeshInstance3D] = []
	for nodo: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var pezzo: MeshInstance3D = nodo as MeshInstance3D
		if pezzo.mesh == null or pezzo.skin == null or not pezzo.is_visible_in_tree():
			continue
		if pezzo.get_node_or_null(pezzo.skeleton) != scheletro:
			continue
		if not pezzi.is_empty() and not pezzo.transform.is_equal_approx(pezzi[0].transform):
			continue
		pezzi.append(pezzo)
	if pezzi.size() < 2:
		return null
	var dati: Array = _cache.get(chiave, [])
	if dati.is_empty():
		dati = _costruisci(pezzi)
		_cache[chiave] = dati
	var unito: MeshInstance3D = MeshInstance3D.new()
	unito.name = "PersonaggioUnito"
	unito.mesh = dati[0]
	unito.skin = dati[1]
	unito.transform = pezzi[0].transform
	unito.cast_shadow = pezzi[0].cast_shadow
	pezzi[0].get_parent().add_child(unito)
	unito.skeleton = unito.get_path_to(scheletro)
	for pezzo: MeshInstance3D in pezzi:
		pezzo.queue_free()
	return unito


## Aggiunge i livelli di dettaglio (LOD) a una mesh: da lontano si disegnano versioni semplificate.
## Funziona solo nell'editor o nella versione di Godot da riga di comando (serve il modulo meshoptimizer).
static func con_lod(mesh: ArrayMesh, angolo_normali: float = 60.0) -> ArrayMesh:
	var importatore: ImporterMesh = ImporterMesh.new()
	for s: int in mesh.get_surface_count():
		importatore.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s), [], {}, mesh.surface_get_material(s), "superficie_%d" % s, mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	importatore.generate_lods(angolo_normali, 0.0, [])
	return importatore.get_mesh()


## Versione per gli strumenti: unisce i pezzi animati di `scheletro` (figli diretti) in un solo
## MeshInstance3D con LOD, salva la mesh in `percorso_mesh` e toglie i pezzi. Restituisce i triangoli.
static func unisci_in_scena(scheletro: Skeleton3D, percorso_mesh: String) -> int:
	var pezzi: Array[MeshInstance3D] = []
	for figlio: Node in scheletro.get_children():
		if figlio is MeshInstance3D and (figlio as MeshInstance3D).skin != null:
			pezzi.append(figlio as MeshInstance3D)
	if pezzi.is_empty():
		return 0
	var dati: Array = _costruisci(pezzi)
	var mesh: ArrayMesh = con_lod(dati[0])
	ResourceSaver.save(mesh, percorso_mesh, ResourceSaver.FLAG_COMPRESS)
	var unito: MeshInstance3D = MeshInstance3D.new()
	unito.name = "Corpo"
	unito.mesh = load(percorso_mesh) as ArrayMesh
	unito.skin = dati[1]
	unito.transform = pezzi[0].transform
	scheletro.add_child(unito)
	unito.owner = pezzi[0].owner
	unito.skeleton = NodePath("..")
	var triangoli: int = 0
	for s: int in mesh.get_surface_count():
		triangoli += mesh.surface_get_array_index_len(s) / 3
	for pezzo: MeshInstance3D in pezzi:
		scheletro.remove_child(pezzo)
		pezzo.free()
	return triangoli


## [mesh, skin]: una superficie per materiale, ossa riportate su uno skin comune.
static func _costruisci(pezzi: Array[MeshInstance3D]) -> Array:
	var skin: Skin = Skin.new()
	var legami: Dictionary = {} # "osso|posa" -> indice nello skin comune
	var gruppi: Dictionary = {} # chiave del materiale -> Array di [arrays, mappa ossa]
	var materiali: Dictionary = {} # chiave del materiale -> materiale usato per la superficie unita
	var ordine: Array[String] = []
	for pezzo: MeshInstance3D in pezzi:
		var mappa: PackedInt32Array = PackedInt32Array()
		for i: int in pezzo.skin.get_bind_count():
			var osso: int = pezzo.skin.get_bind_bone(i)
			var nome: StringName = pezzo.skin.get_bind_name(i)
			var posa: Transform3D = pezzo.skin.get_bind_pose(i)
			var k: String = "%d|%s|%s" % [osso, nome, posa]
			if not legami.has(k):
				legami[k] = skin.get_bind_count()
				skin.add_bind(osso, posa)
				if nome != &"":
					skin.set_bind_name(skin.get_bind_count() - 1, nome)
			mappa.append(legami[k])
		for s: int in pezzo.mesh.get_surface_count():
			var materiale: Material = pezzo.get_active_material(s)
			var chiave: String = _chiave_materiale(materiale)
			if not gruppi.has(chiave):
				gruppi[chiave] = []
				materiali[chiave] = materiale
				ordine.append(chiave)
			(gruppi[chiave] as Array).append([pezzo.mesh.surface_get_arrays(s), mappa])
	var mesh: ArrayMesh = ArrayMesh.new()
	for chiave: String in ordine:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _concatena(gruppi[chiave]))
		mesh.surface_set_material(mesh.get_surface_count() - 1, materiali[chiave])
	return [mesh, skin]


## Due pezzi con materiali distinti ma uguali (stessa texture e stesse regole di disegno) finiscono
## nella stessa superficie: i modelli importati hanno spesso un materiale per pezzo, tutti identici.
static func _chiave_materiale(materiale: Material) -> String:
	if materiale is BaseMaterial3D:
		var m: BaseMaterial3D = materiale as BaseMaterial3D
		return "%s|%s|%s|%d|%d|%s|%.3f|%.3f|%d" % [m.get_class(), m.albedo_texture.get_rid() if m.albedo_texture else RID(),
			m.normal_texture.get_rid() if m.normal_enabled and m.normal_texture else RID(), m.transparency, m.cull_mode,
			m.albedo_color, m.roughness, m.metallic, m.shading_mode]
	return str(materiale.get_instance_id()) if materiale != null else "nessuno"


static func _concatena(parti: Array) -> Array:
	var vertici: PackedVector3Array = PackedVector3Array()
	var normali: PackedVector3Array = PackedVector3Array()
	var tangenti: PackedFloat32Array = PackedFloat32Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var colori: PackedColorArray = PackedColorArray()
	var ossa: PackedInt32Array = PackedInt32Array()
	var pesi: PackedFloat32Array = PackedFloat32Array()
	var indici: PackedInt32Array = PackedInt32Array()
	var con_tangenti: bool = false
	var con_colori: bool = false
	for parte: Array in parti:
		var a: Array = parte[0]
		con_tangenti = con_tangenti or a[Mesh.ARRAY_TANGENT] != null
		con_colori = con_colori or a[Mesh.ARRAY_COLOR] != null
	for parte: Array in parti:
		var a: Array = parte[0]
		var mappa: PackedInt32Array = parte[1]
		var base: int = vertici.size()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: int = v.size()
		vertici.append_array(v)
		normali.append_array(a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else _riempi_v3(n, Vector3.UP))
		if con_tangenti:
			if a[Mesh.ARRAY_TANGENT] != null:
				tangenti.append_array(a[Mesh.ARRAY_TANGENT])
			else:
				for i: int in n:
					tangenti.append_array([1.0, 0.0, 0.0, 1.0])
		if a[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(a[Mesh.ARRAY_TEX_UV])
		else:
			var vuoti: PackedVector2Array = PackedVector2Array()
			vuoti.resize(n)
			uv.append_array(vuoti)
		if con_colori:
			if a[Mesh.ARRAY_COLOR] != null:
				colori.append_array(a[Mesh.ARRAY_COLOR])
			else:
				for i: int in n:
					colori.append(Color.WHITE)
		# 4 ossa per vertice: gli indici puntano allo skin del pezzo, si riportano a quello comune.
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var p: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per_vertice: int = b.size() / maxi(n, 1)
		for i: int in n:
			for j: int in 4:
				var k: int = i * per_vertice + j
				var peso: float = p[k] if j < per_vertice else 0.0
				var osso: int = b[k] if j < per_vertice else 0
				ossa.append(mappa[osso] if osso < mappa.size() and peso > 0.0 else 0)
				pesi.append(peso)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n))
		for i: int in idx:
			indici.append(base + i)
	var risultato: Array = []
	risultato.resize(Mesh.ARRAY_MAX)
	risultato[Mesh.ARRAY_VERTEX] = vertici
	risultato[Mesh.ARRAY_NORMAL] = normali
	if con_tangenti:
		risultato[Mesh.ARRAY_TANGENT] = tangenti
	risultato[Mesh.ARRAY_TEX_UV] = uv
	if con_colori:
		risultato[Mesh.ARRAY_COLOR] = colori
	risultato[Mesh.ARRAY_BONES] = ossa
	risultato[Mesh.ARRAY_WEIGHTS] = pesi
	risultato[Mesh.ARRAY_INDEX] = indici
	return risultato


static func _riempi_v3(n: int, valore: Vector3) -> PackedVector3Array:
	var a: PackedVector3Array = PackedVector3Array()
	a.resize(n)
	a.fill(valore)
	return a
