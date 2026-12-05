class_name QualitaGrafica
extends Node
## Applica il preset di qualità grafica (bassa, media, alta) a tutto il gioco.
## Vive come figlio dell'autoload Impostazioni e lavora sui nodi man mano che entrano in scena,
## così i livelli non devono sapere niente dei preset:
## - DirectionalLight3D: ombre accese/spente, una o due fasce di ombre;
## - nodi con visibility_range_end (alberi, rocce): distanza di disegno;
## - Environment (WorldEnvironment): bagliore (la foschia resta com'è: copre già gli oggetti lontani);
## - MultiMeshInstance3D senza ombre (erba, sassi): densità, cioè quante copie disegnare;
## - particelle numerose (nevicata): quantità;
## - finestra principale: scala della scena 3D e antialiasing.
## I valori originali dei nodi restano nei metadati "qualita_*", così si può cambiare preset in gioco.

enum Livello { BASSA, MEDIA, ALTA }

const NOMI: PackedStringArray = ["Bassa", "Media", "Alta"]

## Per ogni livello:
## ombre: ombre del sole; ombre_atlante: lato in pixel della mappa delle ombre; ombre_morbide: filtro
## dei bordi (0 = netti); ombre_divise: false =
## una sola mappa delle ombre invece di 2 fasce (metà degli oggetti da ridisegnare per le ombre);
## ombre_raggio: se > 0, i gruppi di alberi e rocce fanno ombra solo entro questi metri dal punto inquadrato
## (le ombre lontane costano quanto tutto il resto della scena e si vedono appena);
## distanza: moltiplica distanza di disegno e foschia; densita: frazione di erba e sassi disegnati;
## particelle: frazione delle particelle; altezza_3d: oltre questa altezza in pixel la scena 3D
## viene disegnata più piccola e ingrandita; lod: soglia dei livelli di dettaglio delle mesh (più alta =
## modelli semplificati prima); msaa: antialiasing; bagliore: glow dell'ambiente.
const PRESET: Array[Dictionary] = [
	{"ombre": false, "ombre_atlante": 1024, "ombre_morbide": 0, "ombre_divise": false, "ombre_raggio": 0.0, "distanza": 0.65, "densita": 0.3,
		"particelle": 0.5, "altezza_3d": 540.0, "lod": 4.0, "msaa": Viewport.MSAA_DISABLED, "bagliore": false},
	{"ombre": true, "ombre_atlante": 1024, "ombre_morbide": 0, "ombre_divise": false, "ombre_raggio": 38.0, "distanza": 0.85, "densita": 0.6,
		"particelle": 0.75, "altezza_3d": 720.0, "lod": 2.0, "msaa": Viewport.MSAA_DISABLED, "bagliore": false},
	{"ombre": true, "ombre_atlante": 2048, "ombre_morbide": 1, "ombre_divise": true, "ombre_raggio": 0.0, "distanza": 1.0, "densita": 1.0,
		"particelle": 1.0, "altezza_3d": 900.0, "lod": 1.0, "msaa": Viewport.MSAA_2X, "bagliore": true},
]

## Sotto questa quantità le particelle (fiamme, scintille) non vengono ridotte: sono già poche.
const PARTICELLE_MINIME: int = 60

var livello: int = Livello.MEDIA
## Gruppi di oggetti (MultiMesh) che fanno ombra: per ombre_raggio.
var _con_ombra: Array[MultiMeshInstance3D] = []
var _attesa_ombre: float = 0.0
const OGNI_OMBRE: float = 0.3


func _ready() -> void:
	get_tree().node_added.connect(_su_nodo_aggiunto)
	get_tree().root.size_changed.connect(_applica_finestra)


func _process(delta: float) -> void:
	_attesa_ombre -= delta
	if _attesa_ombre > 0.0 or _con_ombra.is_empty():
		return
	_attesa_ombre = OGNI_OMBRE
	var raggio: float = float(preset()["ombre_raggio"])
	var camera: Camera3D = get_viewport().get_camera_3d()
	var centro: Vector3 = Vector3.ZERO
	if camera != null:
		# Punto del suolo (circa y = 0) al centro dell'inquadratura.
		var avanti: Vector3 = -camera.global_basis.z
		var t: float = -camera.global_position.y / avanti.y if avanti.y < -0.05 else 20.0
		centro = camera.global_position + avanti * t
	for i: int in range(_con_ombra.size() - 1, -1, -1):
		var gruppo: MultiMeshInstance3D = _con_ombra[i]
		if not is_instance_valid(gruppo):
			_con_ombra.remove_at(i)
			continue
		var vicino: bool = raggio <= 0.0 or camera == null
		if not vicino:
			var dx: float = gruppo.global_position.x - centro.x
			var dz: float = gruppo.global_position.z - centro.z
			vicino = dx * dx + dz * dz < raggio * raggio
		var voluto: int = int(_originale(gruppo, &"cast_shadow")) if vicino else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gruppo.cast_shadow != voluto:
			gruppo.cast_shadow = voluto as GeometryInstance3D.ShadowCastingSetting


## Cambia preset e lo riapplica a tutto quello che è già in scena.
func imposta(nuovo: int) -> void:
	livello = clampi(nuovo, Livello.BASSA, Livello.ALTA)
	_applica_globali()
	_applica_finestra()
	_applica_ricorsivo(get_tree().root)


func preset() -> Dictionary:
	return PRESET[livello]


func _applica_globali() -> void:
	var p: Dictionary = preset()
	RenderingServer.directional_shadow_atlas_set_size(int(p["ombre_atlante"]), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(int(p["ombre_morbide"]) as RenderingServer.ShadowQuality)


func _applica_finestra() -> void:
	var finestra: Window = get_tree().root
	var p: Dictionary = preset()
	var altezza: float = float(finestra.size.y)
	if altezza > 0.0:
		finestra.scaling_3d_scale = clampf(float(p["altezza_3d"]) / altezza, 0.5, 1.0)
	finestra.msaa_3d = int(p["msaa"]) as Viewport.MSAA
	finestra.mesh_lod_threshold = float(p["lod"])


func _applica_ricorsivo(nodo: Node) -> void:
	_applica_nodo(nodo)
	for figlio: Node in nodo.get_children():
		_applica_ricorsivo(figlio)


func _su_nodo_aggiunto(nodo: Node) -> void:
	_applica_nodo(nodo)


func _applica_nodo(nodo: Node) -> void:
	if nodo is GeometryInstance3D:
		_applica_geometria(nodo as GeometryInstance3D)
	if nodo is DirectionalLight3D:
		_applica_sole(nodo as DirectionalLight3D)
	elif nodo is WorldEnvironment:
		_applica_ambiente((nodo as WorldEnvironment).environment)
	elif nodo is Camera3D and (nodo as Camera3D).environment != null:
		_applica_ambiente((nodo as Camera3D).environment)


func _applica_geometria(nodo: GeometryInstance3D) -> void:
	var p: Dictionary = preset()
	var fine: float = _originale(nodo, &"visibility_range_end")
	if fine > 0.0:
		nodo.visibility_range_end = fine * float(p["distanza"])
	if nodo is MultiMeshInstance3D:
		var multi: MultiMesh = (nodo as MultiMeshInstance3D).multimesh
		if int(_originale(nodo, &"cast_shadow")) != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			if not _con_ombra.has(nodo):
				_con_ombra.append(nodo as MultiMeshInstance3D)
			_attesa_ombre = 0.0
		# Solo le copie che non fanno ombra sono minuzie (erba, sassi) senza ostacoli: si possono diradare.
		if multi != null and int(_originale(nodo, &"cast_shadow")) == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			multi.visible_instance_count = -1 if float(p["densita"]) >= 1.0 else ceili(multi.instance_count * float(p["densita"]))
	elif nodo is CPUParticles3D:
		var particelle: CPUParticles3D = nodo as CPUParticles3D
		var quante: int = int(_originale(nodo, &"amount"))
		if quante >= PARTICELLE_MINIME:
			var nuove: int = maxi(1, roundi(quante * float(p["particelle"])))
			if particelle.amount != nuove:
				particelle.amount = nuove
	elif nodo is GPUParticles3D:
		var gpu: GPUParticles3D = nodo as GPUParticles3D
		var quante_gpu: int = int(_originale(nodo, &"amount"))
		if quante_gpu >= PARTICELLE_MINIME:
			var nuove_gpu: int = maxi(1, roundi(quante_gpu * float(p["particelle"])))
			if gpu.amount != nuove_gpu:
				gpu.amount = nuove_gpu


func _applica_sole(sole: DirectionalLight3D) -> void:
	var p: Dictionary = preset()
	var con_ombre: bool = bool(_originale(sole, &"shadow_enabled"))
	sole.shadow_enabled = con_ombre and bool(p["ombre"])
	# La distanza delle ombre non si accorcia: si misura dalla telecamera, che è alta, e sparirebbe l'ombra del giocatore.
	var modo: int = int(_originale(sole, &"directional_shadow_mode"))
	sole.directional_shadow_mode = (modo if bool(p["ombre_divise"]) else DirectionalLight3D.SHADOW_ORTHOGONAL) as DirectionalLight3D.ShadowMode


func _applica_ambiente(ambiente: Environment) -> void:
	if ambiente == null:
		return
	var p: Dictionary = preset()
	ambiente.glow_enabled = bool(_originale(ambiente, &"glow_enabled")) and bool(p["bagliore"])


## Valore della proprietà prima di qualsiasi preset (salvato la prima volta che lo si legge).
func _originale(oggetto: Object, proprieta: StringName) -> Variant:
	var chiave: StringName = StringName("qualita_" + proprieta)
	if not oggetto.has_meta(chiave):
		oggetto.set_meta(chiave, oggetto.get(proprieta))
	return oggetto.get_meta(chiave)
