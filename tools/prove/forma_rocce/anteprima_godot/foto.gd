extends SceneTree
# Uso: godot -s foto.gd -- <uscita_dir>
var uscita: String
var colore_materiale := true
var modelli := ["res://m/roccia_piccola.glb", "res://m/roccia_media.glb", "res://m/roccia_grande.glb", "res://m/Rock_Medium_1.gltf"]

func _materiale(orig: Material) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://neve.gdshader")
	var tex: Texture2D = null
	if orig is BaseMaterial3D: tex = (orig as BaseMaterial3D).albedo_texture
	if tex: m.set_shader_parameter("atlante", tex)
	elif orig is BaseMaterial3D and colore_materiale: m.set_shader_parameter("colore_materiale", (orig as BaseMaterial3D).albedo_color)
	m.set_shader_parameter("tinta", Color(0.5, 0.53, 0.6))
	m.set_shader_parameter("quantita_neve", 0.2)
	return m

func _carica(p: String, neve: bool) -> Node3D:
	var n: Node3D = (load(p) as PackedScene).instantiate()
	if neve:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				(mi as MeshInstance3D).set_surface_override_material(s, _materiale(mesh.surface_get_material(s)))
	return n

func _initialize() -> void:
	uscita = OS.get_cmdline_user_args()[0]
	colore_materiale = OS.get_cmdline_user_args().size() < 2
	var w := root
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.62, 0.68, 0.76)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.62, 0.75); e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e; w.add_child(env)
	var sole := DirectionalLight3D.new(); sole.rotation_degrees = Vector3(-50, -35, 0); sole.light_energy = 0.8
	sole.light_color = Color(1.0, 0.95, 0.88); sole.shadow_enabled = true; w.add_child(sole)
	var suolo := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); suolo.mesh = pm
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.60, 0.64, 0.72); sm.roughness = 1.0; suolo.material_override = sm
	w.add_child(suolo)
	var cam := Camera3D.new(); w.add_child(cam)
	await process_frame
	# 1) Le tre rocce in fila con la roccia attuale del gioco (Rock_Medium_1 a 2,2 m come nella valle), vista dall'alto come nel gioco
	var xs := [-4.2, -1.6, 2.0, 6.6]
	var nodi: Array[Node3D] = []
	for i in 4:
		var n := _carica(modelli[i], true)
		if i == 3:
			# come nodo_raccolta: lato più lungo portato a 2,2 m
			var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
			var a := mi.mesh.get_aabb(); n.scale = Vector3.ONE * (2.2 / max(a.size.x, a.size.z))
		n.position = Vector3(xs[i], 0, 0); n.rotation_degrees.y = 20
		w.add_child(n); nodi.append(n)
	cam.fov = 40
	cam.position = Vector3(1.2, 11, 11); cam.look_at(Vector3(1.2, 0.6, 0))
	await _salva("confronto_in_gioco.png", Vector2i(1600, 720))
	for n in nodi: n.queue_free()
	await process_frame
	# 2) Ogni roccia da 4 angolazioni, con la neve del gioco
	var nomi := ["piccola", "media", "grande"]
	for i in 3:
		var n := _carica(modelli[i], true); w.add_child(n)
		var r: float = [1.0, 1.8, 2.6][i]
		var c := Vector3(0, [0.35, 0.7, 1.0][i], 0)
		var viste := [["fronte", Vector3(0, 0.45, 1)], ["lato", Vector3(1, 0.45, 0)], ["retro_alto", Vector3(-0.7, 1.4, -0.7)], ["gioco", Vector3(0.15, 1.6, 1.0)]]
		for v in viste:
			cam.fov = 35
			cam.position = c + (v[1] as Vector3).normalized() * r * 3.2
			cam.look_at(c)
			await _salva("roccia_%s_%s.png" % [nomi[i], v[0]], Vector2i(640, 480))
		n.queue_free(); await process_frame
	quit()

func _salva(nome: String, dim: Vector2i) -> void:
	root.size = dim
	for k in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(uscita + "/" + nome)
