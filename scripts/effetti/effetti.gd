class_name Effetti
extends Object
## Piccoli effetti visivi creati al volo (sbuffi di neve, schegge, fiamme).
## Usano CPUParticles3D: pochi elementi, funzionano uguali su telefono e nel browser.

static var _texture_pallino: GradientTexture2D


## Materiale semplice per particelle: non illuminato, sempre rivolto alla telecamera.
static func materiale_particella(colore: Color, additivo: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = colore
	mat.albedo_texture = _pallino()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additivo:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.disable_receive_shadows = true
	return mat


## Texture rotonda e sfumata, condivisa da tutte le particelle.
static func _pallino() -> GradientTexture2D:
	if _texture_pallino == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.set_offset(0, 0.35)
		_texture_pallino = GradientTexture2D.new()
		_texture_pallino.gradient = g
		_texture_pallino.fill = GradientTexture2D.FILL_RADIAL
		_texture_pallino.fill_from = Vector2(0.5, 0.5)
		_texture_pallino.fill_to = Vector2(1.0, 0.5)
		_texture_pallino.width = 32
		_texture_pallino.height = 32
	return _texture_pallino


static func _quadrato(lato: float, colore: Color, additivo: bool = false) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(lato, lato)
	mesh.material = materiale_particella(colore, additivo)
	return mesh


static func _sfumatura(da: Color, a: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, da)
	g.set_color(1, a)
	return g


## Sbuffo che parte una volta sola nel punto dato e poi si elimina da solo.
static func sbuffo(genitore: Node, posizione: Vector3, colore: Color, quantita: int = 10, forza: float = 3.0) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(0.16, Color.WHITE)
	p.amount = quantita
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = forza * 0.5
	p.initial_velocity_max = forza
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.color_ramp = _sfumatura(colore, Color(colore, 0.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	genitore.add_child(p)
	p.global_position = posizione
	p.emitting = true
	p.finished.connect(p.queue_free)


## Neve sollevata dai piedi: si accende e spegne con `emitting`.
static func scia_di_neve() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(0.14, Color.WHITE)
	p.amount = 12
	p.lifetime = 0.45
	p.emitting = false
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, -3.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color_ramp = _sfumatura(Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Fiocchi di neve che cadono in un volume attorno al giocatore.
static func nevicata(dimensioni: Vector3, quantita: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(0.08, Color(1, 1, 1, 0.8))
	p.amount = quantita
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = dimensioni * 0.5
	p.direction = Vector3(0.35, -1.0, 0.15)
	p.spread = 12.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 3.4
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Refoli di neve: sbuffi bassi e trasparenti che corrono radenti sul terreno nel verso del vento
## (lo stesso dei pini e dell'erba, vedi neve_sopra.gdshaderinc). Una sola chiamata di disegno.
static func refoli(dimensioni: Vector3, quantita: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quadrato := _quadrato(1.1, Color.WHITE)
	quadrato.size = Vector2(2.0, 0.6)
	p.mesh = quadrato
	p.amount = quantita
	p.lifetime = 3.2
	p.preprocess = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = dimensioni * 0.5
	p.direction = Vector3(0.8, 0.05, 0.6)
	p.spread = 8.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(0.92, 0.95, 1.0, 0.0), Color(0.92, 0.95, 1.0, 0.4), Color(0.92, 0.95, 1.0, 0.3), Color(0.92, 0.95, 1.0, 0.0)])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Fiamme di un falò.
## Filo di fumo che sale lento da un comignolo e piega col vento: poche particelle grandi e trasparenti.
static func fumo() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(2.4, Color.WHITE)
	p.amount = 10
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0.35, 0.15, -0.1)
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.4))
	curva.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.6, 0.6, 0.0))
	g.set_color(1, Color(0.8, 0.8, 0.84, 0.0))
	g.add_point(0.15, Color(0.36, 0.35, 0.36, 0.75))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func fiamme() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(0.75, Color.WHITE)
	p.amount = 18
	p.lifetime = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.7
	p.gravity = Vector3(0, 0.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.6))
	curva.add_point(Vector2(0.25, 1.0))
	curva.add_point(Vector2(1.0, 0.1))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.8, 0.3, 1.0))
	g.set_color(1, Color(0.8, 0.1, 0.0, 0.0))
	g.add_point(0.45, Color(1.0, 0.4, 0.05, 0.85))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
