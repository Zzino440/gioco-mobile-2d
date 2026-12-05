class_name NavigazioneNemici
extends Node
## Mappa dei passaggi per i nemici: dove si può camminare nella valle e come aggirare gli ostacoli.
##
## La valle è un terreno con ostacoli tondi (alberi, rocce, oggetti, lago): visto dall'alto è una figura piana.
## Per questo la mappa è in 2D (x, z) e si costruisce in pochi millisecondi all'avvio, senza file da cuocere
## e senza leggere il terreno 3D: contorno della valle (`distanza_dal_bordo()` del nodo "terreno") meno
## le forme di collisione dei corpi statici del layer "mondo".
## Sopra la mappa NavigationServer2D calcola i percorsi e fa lo scansarsi tra nemici (avoidance).
## Se nella scena non c'è questo nodo i nemici vanno dritti verso la meta come prima.
##
## Porta anche le regole dei nemici della zona (data/zone/<zona>.json):
## "nemici": { "ricomparsa_secondi", "distanza_minima" } e "zona_sicura": { "centro": [x, z], "raggio" }.
## La zona sicura (l'accampamento) è esclusa dalla mappa: i nemici non ci entrano e non ci inseguono.

signal pronta

const GRUPPO: StringName = &"navigazione_nemici"
## Raggio dei nemici: la mappa viene ristretta di tanto attorno agli ostacoli e al bordo.
const RAGGIO_AGENTE: float = 0.5
const CELLA: float = 0.1
## Lati dei poligoni che approssimano le forme tonde (di più = più preciso, più lento da costruire).
const LATI_CERCHIO: int = 10
const PASSI_CONTORNO: int = 72

## Id della zona (nome del file in data/zone) di cui questa scena fa parte.
@export var zona: StringName = &""

var _mappa: RID
var _regione: RID
var _pronta: bool = false


func _ready() -> void:
	add_to_group(GRUPPO)
	_leggi_zona()
	_mappa = NavigationServer2D.map_create()
	NavigationServer2D.map_set_cell_size(_mappa, CELLA)
	NavigationServer2D.map_set_active(_mappa, true)
	_regione = NavigationServer2D.region_create()
	NavigationServer2D.region_set_map(_regione, _mappa)
	# Gli ostacoli della valle nascono nei _ready degli altri nodi: si aspetta che ci siano tutti.
	await get_tree().process_frame
	await get_tree().process_frame
	ricostruisci()


func _exit_tree() -> void:
	if _regione.is_valid():
		NavigationServer2D.free_rid(_regione)
	if _mappa.is_valid():
		NavigationServer2D.free_rid(_mappa)


## Regole dei nemici della zona ("nemici" nel file della zona), o {} se mancano.
var regole_nemici: Dictionary = {}
## Zona sicura sul piano (x, z) e raggio; raggio 0 = nessuna.
var centro_sicuro: Vector2 = Vector2.ZERO
var raggio_sicuro: float = 0.0


func _leggi_zona() -> void:
	var dati: Dictionary = {}
	var spedizione: Node = get_node_or_null(^"/root/Spedizione")
	if spedizione != null and spedizione.has_method(&"dati_zona") and zona != &"":
		dati = spedizione.call(&"dati_zona", zona)
	var nemici: Variant = dati.get("nemici")
	if nemici is Dictionary:
		regole_nemici = nemici
	var sicura: Variant = dati.get("zona_sicura")
	if sicura is Dictionary:
		var c: Variant = (sicura as Dictionary).get("centro", [0, 0])
		if c is Array and (c as Array).size() >= 2:
			centro_sicuro = Vector2(float(c[0]), float(c[1]))
		raggio_sicuro = float((sicura as Dictionary).get("raggio", 0.0))


## Vero se `punto` è dentro la zona sicura (con un margine in più).
func in_zona_sicura(punto: Vector3, margine: float = 0.0) -> bool:
	return raggio_sicuro > 0.0 and Vector2(punto.x, punto.z).distance_to(centro_sicuro) < raggio_sicuro + margine


func is_pronta() -> bool:
	return _pronta


func mappa() -> RID:
	return _mappa


## Ricostruisce la mappa dagli ostacoli attuali (per esempio dopo che un albero è stato abbattuto).
func ricostruisci() -> void:
	var inizio: int = Time.get_ticks_usec()
	var sorgente: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	sorgente.add_traversable_outline(_contorno_valle())
	if raggio_sicuro > 0.0:
		var cerchio: PackedVector2Array = PackedVector2Array()
		for i: int in 24:
			cerchio.append(centro_sicuro + Vector2.from_angle(TAU * i / 24.0) * raggio_sicuro)
		sorgente.add_obstruction_outline(cerchio)
	var ostacoli: int = 0
	for corpo: Node in get_tree().root.find_children("*", "StaticBody3D", true, false):
		var statico: StaticBody3D = corpo as StaticBody3D
		if statico.collision_layer & 1 == 0 or not statico.is_inside_tree():
			continue
		for figlio: Node in statico.get_children():
			var forma: CollisionShape3D = figlio as CollisionShape3D
			if forma == null or forma.disabled or forma.shape == null:
				continue
			var sagoma: PackedVector2Array = _sagoma(forma)
			if not sagoma.is_empty():
				sorgente.add_obstruction_outline(sagoma)
				ostacoli += 1
	var poligono: NavigationPolygon = NavigationPolygon.new()
	poligono.cell_size = CELLA
	poligono.agent_radius = RAGGIO_AGENTE
	NavigationServer2D.bake_from_source_geometry_data(poligono, sorgente)
	NavigationServer2D.region_set_navigation_polygon(_regione, poligono)
	NavigationServer2D.map_force_update(_mappa)
	_pronta = poligono.get_polygon_count() > 0
	print("[gioco] mappa dei nemici: %d ostacoli, %d poligoni, %.1f ms" % [ostacoli, poligono.get_polygon_count(), (Time.get_ticks_usec() - inizio) / 1000.0])
	pronta.emit()


## Percorso sul piano da `da` ad `a` (y = 0: l'altezza la mette chi cammina, dal terreno).
func percorso(da: Vector3, a: Vector3) -> PackedVector2Array:
	if not _pronta:
		return PackedVector2Array([Vector2(a.x, a.z)])
	return NavigationServer2D.map_get_path(_mappa, Vector2(da.x, da.z), Vector2(a.x, a.z), true)


## Il punto camminabile più vicino a `punto`.
func punto_valido(punto: Vector3) -> Vector3:
	if not _pronta:
		return punto
	var p: Vector2 = NavigationServer2D.map_get_closest_point(_mappa, Vector2(punto.x, punto.z))
	return Vector3(p.x, punto.y, p.y)


## Crea un agente per lo scansarsi tra nemici. `su_velocita` riceve la velocità sicura (Vector2).
func crea_agente(raggio: float, velocita_massima: float, su_velocita: Callable) -> RID:
	var agente: RID = NavigationServer2D.agent_create()
	NavigationServer2D.agent_set_map(agente, _mappa)
	NavigationServer2D.agent_set_radius(agente, raggio)
	NavigationServer2D.agent_set_max_speed(agente, velocita_massima)
	NavigationServer2D.agent_set_neighbor_distance(agente, 4.0)
	NavigationServer2D.agent_set_max_neighbors(agente, 6)
	NavigationServer2D.agent_set_time_horizon_agents(agente, 0.8)
	NavigationServer2D.agent_set_avoidance_enabled(agente, true)
	NavigationServer2D.agent_set_avoidance_callback(agente, su_velocita)
	return agente


func _contorno_valle() -> PackedVector2Array:
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	var contorno: PackedVector2Array = PackedVector2Array()
	if terreno == null or not terreno.has_method(&"distanza_dal_bordo"):
		# Senza terreno: un quadrato grande.
		return PackedVector2Array([Vector2(-60, -60), Vector2(60, -60), Vector2(60, 60), Vector2(-60, 60)])
	# Per ogni direzione si cerca il bordo con una ricerca binaria lungo il raggio.
	for i: int in PASSI_CONTORNO:
		var verso: Vector2 = Vector2.from_angle(TAU * i / PASSI_CONTORNO)
		var dentro: float = 0.0
		var fuori: float = 200.0
		for passo: int in 18:
			var meta: float = (dentro + fuori) * 0.5
			var p: Vector2 = verso * meta
			if float(terreno.call(&"distanza_dal_bordo", p.x, p.y)) < 0.0:
				dentro = meta
			else:
				fuori = meta
		contorno.append(verso * dentro)
	return contorno


## Ingombro di una forma di collisione visto dall'alto, come poligono.
func _sagoma(forma: CollisionShape3D) -> PackedVector2Array:
	var t: Transform3D = forma.global_transform
	var centro: Vector2 = Vector2(t.origin.x, t.origin.z)
	var scala: float = maxf(t.basis.get_scale().x, t.basis.get_scale().z)
	var raggio: float = 0.0
	if forma.shape is CylinderShape3D:
		raggio = (forma.shape as CylinderShape3D).radius * scala
	elif forma.shape is SphereShape3D:
		raggio = (forma.shape as SphereShape3D).radius * scala
	elif forma.shape is CapsuleShape3D:
		raggio = (forma.shape as CapsuleShape3D).radius * scala
	elif forma.shape is BoxShape3D:
		var meta: Vector3 = (forma.shape as BoxShape3D).size * 0.5
		var angoli: PackedVector2Array = PackedVector2Array()
		for punto: Vector3 in [Vector3(-meta.x, 0, -meta.z), Vector3(meta.x, 0, -meta.z), Vector3(meta.x, 0, meta.z), Vector3(-meta.x, 0, meta.z)]:
			var g: Vector3 = t * punto
			angoli.append(Vector2(g.x, g.z))
		return angoli
	if raggio <= 0.05:
		return PackedVector2Array()
	var cerchio: PackedVector2Array = PackedVector2Array()
	for i: int in LATI_CERCHIO:
		cerchio.append(centro + Vector2.from_angle(TAU * i / LATI_CERCHIO) * raggio)
	return cerchio
