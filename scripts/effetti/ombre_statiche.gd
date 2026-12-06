class_name OmbreStatiche
extends Node
## Ombre fisse per i preset senza ombre in tempo reale (Bassa e Media).
##
## Le ombre del sole costano quasi quanto tutta la scena: ogni oggetto si disegna una seconda volta, a ogni
## fotogramma, per la mappa delle ombre (con Media 128 draw call invece di 72). Ma alberi, rocce e case non si
## muovono, e nemmeno il sole: le loro ombre si possono calcolare una volta sola.
##
## Come: in un mondo 3D separato e invisibile si mettono copie del terreno e di tutti gli oggetti fermi che
## fanno ombra (solo l'ombra, non si vedono), con un sole uguale a quello della scena. Una telecamera
## dall'alto fotografa il terreno con uno shader che scrive solo "quanta luce arriva" (bianco = sole,
## nero = ombra). La foto diventa una texture globale (`ombre_statiche`, area in `ombre_statiche_area`)
## che lo shader del terreno usa per scurirsi. I personaggi hanno già la macchia d'ombra finta.
## Si rifà da sola quando sparisce un oggetto che faceva ombra (albero abbattuto, roccia scavata).

## Pixel per metro della foto delle ombre (circa 8 cm per pixel), con un lato massimo.
const PIXEL_PER_METRO: float = 12.0
const LATO_MASSIMO: int = 1536
## Oggetti più grandi di così (metri) sono il terreno (o il lago): ricevono l'ombra.
const LATO_SUOLO: float = 40.0
## Più basse di PIATTO_ALTEZZA e più larghe di PIATTO_LATO (metri): superfici piatte come il lago.
const PIATTO_ALTEZZA: float = 0.3
const PIATTO_LATO: float = 8.0
const SHADER_FOTO: String = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
void fragment() { ALBEDO = vec3(1.0); }
void light() { DIFFUSE_LIGHT += vec3(ATTENUATION); }
"""

static var _shader_foto: Shader


## Calcola le ombre fisse di `scena` e le passa agli shader. `escludi(nodo) -> bool` scarta gli oggetti che
## si muovono (personaggi, particelle). La foto resta nella scheda video, dentro la SubViewport restituita,
## che va tenuta (figlia di `contenitore`) finché servono quelle ombre; null se mancano sole o terreno.
## (Leggerla nella memoria del processore fermerebbe la scheda video per qualche decina di millisecondi.)
static func calcola(scena: Node, escludi: Callable, contenitore: Node) -> SubViewport:
	var sole: DirectionalLight3D = null
	for nodo: Node in scena.find_children("*", "DirectionalLight3D", true, false):
		if (nodo as DirectionalLight3D).visible:
			sole = nodo as DirectionalLight3D
			break
	if sole == null:
		return null
	var suoli: Array[GeometryInstance3D] = []
	var oggetti: Array[GeometryInstance3D] = []
	var piatti: Array[GeometryInstance3D] = []
	var area: AABB = AABB()
	for nodo: Node in scena.find_children("*", "GeometryInstance3D", true, false):
		var geometria: GeometryInstance3D = nodo as GeometryInstance3D
		if not geometria.is_visible_in_tree() or escludi.call(geometria):
			continue
		var ingombro: AABB = geometria.global_transform * geometria.get_aabb()
		if geometria is MeshInstance3D and ingombro.size.x > LATO_SUOLO and ingombro.size.z > LATO_SUOLO:
			suoli.append(geometria)
			area = ingombro if area.size == Vector3.ZERO else area.merge(ingombro)
		elif geometria is MeshInstance3D and ingombro.size.y < PIATTO_ALTEZZA and maxf(ingombro.size.x, ingombro.size.z) > PIATTO_LATO:
			# Superfici piatte e larghe (lago): nella foto stanno sopra il terreno, quindi l'ombra si legge alla loro
			# altezza (il fondo del lago è più basso delle rive e risulterebbe tutto in ombra).
			piatti.append(geometria)
		elif geometria.get_meta(&"qualita_cast_shadow", geometria.cast_shadow) != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			oggetti.append(geometria)
	if suoli.is_empty():
		return null
	var inizio: int = Time.get_ticks_msec()
	var larghezza: float = area.size.x
	var profondita: float = area.size.z
	var scala: float = minf(PIXEL_PER_METRO, float(LATO_MASSIMO) / maxf(larghezza, profondita))
	var finestra: SubViewport = SubViewport.new()
	finestra.own_world_3d = true
	# QualitaGrafica non deve toccare né registrare le copie (sparendo farebbero rifare le ombre).
	finestra.set_meta(&"qualita_ignora", true)
	finestra.size = Vector2i(ceili(larghezza * scala), ceili(profondita * scala))
	finestra.render_target_update_mode = SubViewport.UPDATE_ONCE
	finestra.msaa_3d = Viewport.MSAA_DISABLED
	finestra.positional_shadow_atlas_size = 0
	var ambiente: Environment = Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color.WHITE
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color.BLACK
	ambiente.ambient_light_energy = 0.0
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var mondo: WorldEnvironment = WorldEnvironment.new()
	mondo.environment = ambiente
	finestra.add_child(mondo)
	var copia_sole: DirectionalLight3D = DirectionalLight3D.new()
	copia_sole.transform = sole.global_transform
	copia_sole.light_color = Color.WHITE
	copia_sole.light_energy = 1.0
	copia_sole.shadow_enabled = true
	copia_sole.shadow_opacity = 1.0
	copia_sole.shadow_bias = sole.shadow_bias
	copia_sole.shadow_normal_bias = sole.shadow_normal_bias
	copia_sole.shadow_blur = sole.shadow_blur
	copia_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var altezza_camera: float = area.end.y + 50.0
	copia_sole.directional_shadow_max_distance = altezza_camera - area.position.y + 20.0
	# Niente sfumatura con la distanza: il fondo della valle è più lontano dalla telecamera delle montagne.
	copia_sole.directional_shadow_fade_start = 1.0
	finestra.add_child(copia_sole)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = profondita
	camera.near = 1.0
	camera.far = altezza_camera - area.position.y + 5.0
	var centro: Vector3 = area.get_center()
	# Dall'alto, con il nord (-Z) in cima alla foto: x della foto = X del mondo, y della foto = Z.
	camera.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(centro.x, altezza_camera, centro.z))
	finestra.add_child(camera)
	if _shader_foto == null:
		_shader_foto = Shader.new()
		_shader_foto.code = SHADER_FOTO
	var materiale_foto: ShaderMaterial = ShaderMaterial.new()
	materiale_foto.shader = _shader_foto
	for suolo: GeometryInstance3D in suoli + piatti:
		var copia_suolo: MeshInstance3D = MeshInstance3D.new()
		copia_suolo.mesh = (suolo as MeshInstance3D).mesh
		copia_suolo.material_override = materiale_foto
		copia_suolo.transform = suolo.global_transform
		# Il terreno fa ombra anche su sé stesso (colline).
		copia_suolo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		finestra.add_child(copia_suolo)
	for oggetto: GeometryInstance3D in oggetti:
		var copia: GeometryInstance3D = _copia_ombra(oggetto)
		if copia != null:
			finestra.add_child(copia)
	# Mappa delle ombre più fitta solo per questa foto (con Bassa e Media il sole vero non la usa).
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	# Bordi morbidi solo per la foto: si calcola una volta, quindi il filtro più fine non costa niente in gioco.
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	contenitore.add_child(finestra)
	# UPDATE_ONCE: si disegna una volta sola, poi la foto resta lì senza costare niente.
	await RenderingServer.frame_post_draw
	if not is_instance_valid(finestra):
		return null
	RenderingServer.global_shader_parameter_set(&"ombre_statiche", finestra.get_texture())
	RenderingServer.global_shader_parameter_set(&"ombre_statiche_area",
		Vector4(area.position.x, area.position.z, 1.0 / larghezza, 1.0 / profondita))
	print("[gioco] ombre fisse: %d oggetti, foto %dx%d in %d ms" % [oggetti.size(), finestra.size.x, finestra.size.y, Time.get_ticks_msec() - inizio])
	return finestra


## Spegne le ombre fisse (preset con ombre vere): gli shader tornano a ignorarle.
static func spegni() -> void:
	RenderingServer.global_shader_parameter_set(&"ombre_statiche_area", Vector4.ZERO)


static func _copia_ombra(oggetto: GeometryInstance3D) -> GeometryInstance3D:
	var copia: GeometryInstance3D = null
	if oggetto is MeshInstance3D:
		var originale: MeshInstance3D = oggetto as MeshInstance3D
		if originale.mesh == null:
			return null
		var mesh_copia: MeshInstance3D = MeshInstance3D.new()
		mesh_copia.mesh = originale.mesh
		# I materiali servono per le foglie ritagliate (alpha scissor).
		for i: int in originale.mesh.get_surface_count():
			mesh_copia.set_surface_override_material(i, originale.get_active_material(i))
		copia = mesh_copia
	elif oggetto is MultiMeshInstance3D:
		var gruppo: MultiMeshInstance3D = oggetto as MultiMeshInstance3D
		if gruppo.multimesh == null:
			return null
		var gruppo_copia: MultiMeshInstance3D = MultiMeshInstance3D.new()
		gruppo_copia.multimesh = gruppo.multimesh
		gruppo_copia.material_override = gruppo.material_override
		copia = gruppo_copia
	else:
		return null
	copia.transform = oggetto.global_transform
	copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return copia
