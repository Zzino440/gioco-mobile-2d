class_name QualitaGrafica
extends Node
## Applica il preset di qualità grafica (bassa, media, alta) a tutto il gioco.
## Vive come figlio dell'autoload Impostazioni e lavora sui nodi man mano che entrano in scena,
## così i livelli non devono sapere niente dei preset:
## - DirectionalLight3D: ombre accese/spente e distanza delle ombre;
## - nodi con visibility_range_end (alberi, rocce): distanza di disegno;
## - Environment (WorldEnvironment): foschia allineata alla distanza di disegno, bagliore;
## - MultiMeshInstance3D senza ombre (erba, sassi): densità, cioè quante copie disegnare;
## - particelle numerose (nevicata): quantità;
## - finestra principale: scala della scena 3D e antialiasing.
## I valori originali dei nodi restano nei metadati "qualita_*", così si può cambiare preset in gioco.

enum Livello { BASSA, MEDIA, ALTA }

const NOMI: PackedStringArray = ["Bassa", "Media", "Alta"]

## Per ogni livello:
## ombre: ombre del sole; ombre_atlante: lato in pixel della mappa delle ombre; ombre_morbide: filtro
## dei bordi (0 = netti); ombre_distanza: moltiplica la distanza fino a cui si disegnano le ombre;
## distanza: moltiplica distanza di disegno e foschia; densita: frazione di erba e sassi disegnati;
## particelle: frazione delle particelle; altezza_3d: oltre questa altezza in pixel la scena 3D
## viene disegnata più piccola e ingrandita; msaa: antialiasing; bagliore: glow dell'ambiente.
const PRESET: Array[Dictionary] = [
	{"ombre": false, "ombre_atlante": 1024, "ombre_morbide": 0, "ombre_distanza": 0.6, "distanza": 0.65, "densita": 0.3,
		"particelle": 0.5, "altezza_3d": 540.0, "msaa": Viewport.MSAA_DISABLED, "bagliore": false},
	{"ombre": true, "ombre_atlante": 1024, "ombre_morbide": 0, "ombre_distanza": 0.6, "distanza": 0.85, "densita": 0.6,
		"particelle": 0.75, "altezza_3d": 720.0, "msaa": Viewport.MSAA_DISABLED, "bagliore": false},
	{"ombre": true, "ombre_atlante": 2048, "ombre_morbide": 1, "ombre_distanza": 1.0, "distanza": 1.0, "densita": 1.0,
		"particelle": 1.0, "altezza_3d": 900.0, "msaa": Viewport.MSAA_2X, "bagliore": true},
]

## Sotto questa quantità le particelle (fiamme, scintille) non vengono ridotte: sono già poche.
const PARTICELLE_MINIME: int = 60

var livello: int = Livello.MEDIA


func _ready() -> void:
	get_tree().node_added.connect(_su_nodo_aggiunto)
	get_tree().root.size_changed.connect(_applica_finestra)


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
		# Solo le copie che non fanno ombra sono minuzie (erba, sassi) senza ostacoli: si possono diradare.
		if multi != null and nodo.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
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
	# Ombre più vicine = più nitide e meno oggetti da disegnare nella mappa delle ombre.
	sole.directional_shadow_max_distance = _originale(sole, &"directional_shadow_max_distance") * float(p["ombre_distanza"])


func _applica_ambiente(ambiente: Environment) -> void:
	if ambiente == null:
		return
	var p: Dictionary = preset()
	ambiente.glow_enabled = bool(_originale(ambiente, &"glow_enabled")) and bool(p["bagliore"])
	if ambiente.fog_enabled and ambiente.fog_mode == Environment.FOG_MODE_DEPTH:
		# La foschia si chiude un po' prima della distanza di disegno: niente alberi che spuntano dal nulla.
		ambiente.fog_depth_begin = _originale(ambiente, &"fog_depth_begin") * float(p["distanza"])
		ambiente.fog_depth_end = _originale(ambiente, &"fog_depth_end") * float(p["distanza"])


## Valore della proprietà prima di qualsiasi preset (salvato la prima volta che lo si legge).
func _originale(oggetto: Object, proprieta: StringName) -> Variant:
	var chiave: StringName = StringName("qualita_" + proprieta)
	if not oggetto.has_meta(chiave):
		oggetto.set_meta(chiave, oggetto.get(proprieta))
	return oggetto.get_meta(chiave)
