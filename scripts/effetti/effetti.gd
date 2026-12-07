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


## Mette una particella usa e getta nel punto dato, la accende e la elimina quando ha finito.
## La posizione va data PRIMA di entrare nell'albero: le CPUParticles3D emettono il primo fiotto
## con la trasformazione che hanno entrando, e impostarla dopo le faceva partire dall'origine.
static func _accendi(p: CPUParticles3D, genitore: Node, posizione: Vector3) -> void:
	if genitore is Node3D and (genitore as Node3D).is_inside_tree():
		p.position = (genitore as Node3D).global_transform.affine_inverse() * posizione
	else:
		p.position = posizione
	genitore.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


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
	_accendi(p, genitore, posizione)


## Schegge di un colpo d'attrezzo (legno o pietra): pezzetti pieni che schizzano verso chi colpisce (`verso`)
## e ricadono. Colore pieno, non additivo, un po' più scuro della scaglia per staccare sulla neve.
static func schegge(genitore: Node, posizione: Vector3, colore: Color, verso: Vector3, quantita: int = 8) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(0.11, Color.WHITE)
	p.amount = quantita
	p.lifetime = 0.65
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = (verso.normalized() + Vector3.UP * 0.7).normalized()
	p.spread = 38.0
	p.initial_velocity_min = 2.6
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -14.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var scuro: Color = colore.darkened(0.25)
	var g := Gradient.new()
	g.set_color(0, scuro)
	g.set_color(1, Color(scuro, 0.0))
	g.add_point(0.75, scuro)
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_accendi(p, genitore, posizione)


## Scintille di un colpo andato a segno: un lampo che si allarga e schegge luminose che schizzano
## via. Colori caldi, non additivi: sulla neve chiara una luce sommata non si vedrebbe.
## Più grandi e numerose per i colpi forti. Si eliminano da sole.
static func scintille(genitore: Node, posizione: Vector3, forte: bool = false) -> void:
	var colore: Color = Color(1.0, 0.42, 0.12) if forte else Color(1.0, 0.68, 0.22)
	var lampo := CPUParticles3D.new()
	lampo.mesh = _quadrato(1.3 if forte else 0.9, Color.WHITE)
	lampo.amount = 1
	lampo.lifetime = 0.12
	lampo.one_shot = true
	lampo.explosiveness = 1.0
	lampo.gravity = Vector3.ZERO
	lampo.initial_velocity_min = 0.0
	lampo.initial_velocity_max = 0.0
	var crescita := Curve.new()
	crescita.add_point(Vector2(0.0, 0.5))
	crescita.add_point(Vector2(1.0, 1.4))
	lampo.scale_amount_curve = crescita
	lampo.color_ramp = _sfumatura(Color(colore, 0.8), Color(colore, 0.0))
	var schegge := CPUParticles3D.new()
	schegge.mesh = _quadrato(0.18, Color.WHITE)
	schegge.amount = 14 if forte else 8
	schegge.lifetime = 0.3
	schegge.one_shot = true
	schegge.explosiveness = 1.0
	schegge.direction = Vector3.UP
	schegge.spread = 90.0
	schegge.initial_velocity_min = 4.0
	schegge.initial_velocity_max = 8.0 if forte else 6.0
	schegge.gravity = Vector3(0, -12.0, 0)
	schegge.color_ramp = _sfumatura(colore, Color(colore, 0.0))
	for p: CPUParticles3D in [lampo, schegge]:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_accendi(p, genitore, posizione)


## L'anima di un non morto che se ne va: un fiotto del colore del suo alone che sale e si disperde
## (non additivo, per restare visibile sulla neve).
static func anima_spettrale(genitore: Node, posizione: Vector3, colore: Color) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _quadrato(0.5, Color.WHITE)
	p.amount = 18
	p.lifetime = 1.4
	p.one_shot = true
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0.3, 0.8, 0.2)
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(1.0, 0.3))
	p.scale_amount_curve = curva
	p.color_ramp = _sfumatura(Color(colore, 0.85), Color(colore, 0.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_accendi(p, genitore, posizione)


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
