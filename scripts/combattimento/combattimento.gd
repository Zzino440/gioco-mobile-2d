class_name Combattimento
extends Object
## Effetti del combattimento creati al volo: numeri di danno, scritte che salgono,
## breve fermo immagine sui colpi (hit-stop) e indicatore a terra degli attacchi nemici.
## Tutto è indipendente dai modelli: si può usare con qualunque personaggio.

const COLORE_DANNO_NEMICO: Color = Color(1.0, 0.95, 0.85)
const COLORE_CRITICO: Color = Color(1.0, 0.78, 0.2)
const COLORE_DANNO_GIOCATORE: Color = Color(1.0, 0.32, 0.28)
const COLORE_CURA: Color = Color(0.45, 1.0, 0.55)
const COLORE_BOTTINO: Color = Color(1.0, 0.86, 0.45)

static var _fermo_attivo: bool = false


## Scritta 3D che sale e svanisce sopra un punto (numeri di danno, "+1 Ferro grezzo"...).
## Resta leggibile da qualunque distanza e non viene coperta dagli oggetti.
static func scritta(genitore: Node, posizione: Vector3, testo: String, colore: Color, grande: bool = false) -> void:
	if genitore == null or not genitore.is_inside_tree():
		return
	var etichetta: Label3D = Label3D.new()
	etichetta.text = testo
	etichetta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etichetta.no_depth_test = true
	etichetta.fixed_size = true
	etichetta.pixel_size = 0.0015 if grande else 0.0011
	etichetta.font_size = 48
	etichetta.outline_size = 14
	etichetta.modulate = colore
	etichetta.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
	etichetta.render_priority = 10
	etichetta.outline_render_priority = 9
	etichetta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	genitore.add_child(etichetta)
	# Un po' di casualità di lato, così i numeri di colpi ravvicinati non si sovrappongono.
	etichetta.global_position = posizione + Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.15, 0.15))
	etichetta.scale = Vector3.ONE * 0.4
	var tween: Tween = etichetta.create_tween()
	tween.tween_property(etichetta, "scale", Vector3.ONE * (1.25 if grande else 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etichetta, "global_position:y", etichetta.global_position.y + 1.3, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etichetta, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tween.parallel().tween_property(etichetta, "outline_modulate:a", 0.0, 0.3).set_delay(0.5)
	tween.tween_callback(etichetta.queue_free)


## Rallenta il gioco per un attimo: dà peso ai colpi. Le chiamate ravvicinate non si sommano.
static func fermo_immagine(albero: SceneTree, durata: float = 0.05, rallentamento: float = 0.08) -> void:
	if albero == null or _fermo_attivo:
		return
	_fermo_attivo = true
	Engine.time_scale = rallentamento
	# Il timer ignora il rallentamento: dura davvero `durata` secondi.
	albero.create_timer(durata, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		_fermo_attivo = false)


## Zona rossa a terra che si riempie mentre un nemico carica il colpo: dove arriverà l'attacco.
## Ritorna il nodo; `avanza_indicatore()` lo riempie (0..1), poi va liberato da chi l'ha creato.
static func crea_indicatore(raggio: float) -> MeshInstance3D:
	var disco: MeshInstance3D = MeshInstance3D.new()
	disco.name = "IndicatoreAttacco"
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(raggio * 2.0, raggio * 2.0)
	mesh.orientation = PlaneMesh.FACE_Y
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = preload("res://assets/shaders/indicatore_attacco.gdshader")
	materiale.set_shader_parameter(&"riempimento", 0.0)
	mesh.material = materiale
	disco.mesh = mesh
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disco


static func avanza_indicatore(disco: MeshInstance3D, riempimento: float) -> void:
	if disco == null:
		return
	var materiale: ShaderMaterial = (disco.mesh as QuadMesh).material as ShaderMaterial
	materiale.set_shader_parameter(&"riempimento", clampf(riempimento, 0.0, 1.0))
