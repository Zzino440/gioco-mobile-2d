extends SceneTree
## Fotografa le animazioni fatte da noi, fotogramma per fotogramma, per farne GIF da guardare prima di
## metterle nel gioco (tools/animazioni_nostre/gif.py le monta).
##
## Uso:  xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 480x480 \
##         -s tools/animazioni_nostre/anteprima.gd -- <cartella di uscita> [cartella dei modelli] [nomi...]
## Due viste per animazione: `vicino` (tre quarti) e `gioco` (dall'alto, come la telecamera del gioco).

const Pose: GDScript = preload("res://tools/animazioni_nostre/pose.gd")
const FOTOGRAMMI_AL_SECONDO: float = 15.0
const CENTRO_PRESA: Vector3 = Vector3(0.0, 0.09, 0.03)
const VISTE: Dictionary = {
	"vicino": [Vector3(-2.3, 1.7, 3.0), Vector3(0, 0.95, 0.25), 36.0],
	"lato": [Vector3(-4.0, 1.2, 0.3), Vector3(0, 0.95, 0.3), 36.0],
	"gioco": [Vector3(0, 4.9, 3.7), Vector3(0, 0.8, 0.3), 30.0],
}


func _initialize() -> void:
	_gira.call_deferred()


func _gira() -> void:
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	var uscita: String = argomenti[0]
	var modelli: String = argomenti[1] if argomenti.size() > 1 else "res://assets/models/armi/"
	var scelte: PackedStringArray = argomenti.slice(2)
	DirAccess.make_dir_recursive_absolute(uscita)
	var ambiente: WorldEnvironment = WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color(0.56, 0.62, 0.7)
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	ambiente.environment.ambient_light_energy = 0.75
	root.add_child(ambiente)
	var sole: DirectionalLight3D = DirectionalLight3D.new()
	sole.transform = Transform3D.IDENTITY.looking_at(Vector3(0.6, -1.0, -0.8), Vector3.UP)
	sole.light_energy = 1.1
	sole.shadow_enabled = true
	root.add_child(sole)
	var terra: MeshInstance3D = MeshInstance3D.new()
	var piano: PlaneMesh = PlaneMesh.new()
	piano.size = Vector2(30, 30)
	terra.mesh = piano
	var neve: StandardMaterial3D = StandardMaterial3D.new()
	neve.albedo_color = Color(0.8, 0.83, 0.88)
	terra.material_override = neve
	root.add_child(terra)
	var camera: Camera3D = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var personaggio: Node3D = (load("res://assets/models/personaggi/guerriero.scn") as PackedScene).instantiate() as Node3D
	root.add_child(personaggio)
	var scheletro: Skeleton3D = personaggio.get_node("Scheletro") as Skeleton3D
	var lettore: AnimationPlayer = personaggio.get_node("Animazioni") as AnimationPlayer
	lettore.add_animation_library(&"nostre", load("res://assets/models/personaggi/animazioni_nostre.res") as AnimationLibrary)
	for nome: String in ["ManoDestra/Sword_Bronze", "ManoSinistra/Shield_Wooden"]:
		(scheletro.get_node(nome) as Node3D).visible = false
	await process_frame
	var descrizioni: Dictionary = Pose.tutte()
	for nome: String in descrizioni:
		if not scelte.is_empty() and not scelte.has(nome):
			continue
		var descrizione: Dictionary = descrizioni[nome]
		var aggiunti: Array[Node] = []
		for attrezzo: Dictionary in descrizione.get("attrezzi", []):
			var aggancio: BoneAttachment3D = BoneAttachment3D.new()
			aggancio.bone_name = String(attrezzo["osso"])
			scheletro.add_child(aggancio)
			var pezzo: MeshInstance3D = MeshInstance3D.new()
			var quale: String = String(attrezzo["modello"])
			if quale.begins_with("#"):
				# Oggetti di scena finti (cibo, fiasca): nel gioco ci saranno i modelli veri.
				var colore: StandardMaterial3D = StandardMaterial3D.new()
				if quale == "#fiasca":
					var cilindro: CylinderMesh = CylinderMesh.new()
					cilindro.top_radius = 0.022
					cilindro.bottom_radius = 0.04
					cilindro.height = 0.2
					pezzo.mesh = cilindro
					colore.albedo_color = Color(0.5, 0.12, 0.1)
				else:
					var boccone: SphereMesh = SphereMesh.new()
					boccone.radius = 0.04
					boccone.height = 0.07
					pezzo.mesh = boccone
					colore.albedo_color = Color(0.72, 0.5, 0.25)
				pezzo.material_override = colore
			else:
				pezzo.mesh = load(modelli.path_join(quale + ".res")) as Mesh
				if FileAccess.file_exists(modelli.path_join("armi_materiale.tres")):
					pezzo.material_override = load(modelli.path_join("armi_materiale.tres")) as Material
			pezzo.transform = Transform3D((attrezzo["presa"] as Basis).scaled(Vector3.ONE * float(attrezzo.get("scala", 1.0))), attrezzo.get("centro", CENTRO_PRESA))
			aggancio.add_child(pezzo)
			aggiunti.append(aggancio)
		if String(descrizione.get("scena", "")) == "roccia":
			var roccia: MeshInstance3D = MeshInstance3D.new()
			var palla: SphereMesh = SphereMesh.new()
			palla.radius = 0.55
			palla.height = 0.9
			roccia.mesh = palla
			roccia.position = Vector3(0, 0.2, 1.27)
			var grigio: StandardMaterial3D = StandardMaterial3D.new()
			grigio.albedo_color = Color(0.45, 0.45, 0.48)
			roccia.material_override = grigio
			root.add_child(roccia)
			aggiunti.append(roccia)
		if String(descrizione.get("scena", "")) == "tronco":
			var tronco: MeshInstance3D = MeshInstance3D.new()
			var fusto: CylinderMesh = CylinderMesh.new()
			fusto.top_radius = 0.17
			fusto.bottom_radius = 0.22
			fusto.height = 1.7
			tronco.mesh = fusto
			tronco.position = Vector3(0.3, 0.85, 0.98)
			var bruno: StandardMaterial3D = StandardMaterial3D.new()
			bruno.albedo_color = Color(0.36, 0.26, 0.18)
			tronco.material_override = bruno
			root.add_child(tronco)
			aggiunti.append(tronco)
		var vera: String = "nostre/" + nome
		var durata: float = lettore.get_animation(vera).length
		var passi: int = int(ceil(durata * FOTOGRAMMI_AL_SECONDO))
		for vista: String in VISTE:
			var dati: Array = VISTE[vista]
			camera.fov = float(dati[2])
			camera.global_transform = Transform3D(Basis.IDENTITY, dati[0] as Vector3).looking_at(dati[1] as Vector3, Vector3.UP)
			lettore.play(vera)
			lettore.pause()
			for passo: int in passi:
				lettore.seek(minf(float(passo) / FOTOGRAMMI_AL_SECONDO, durata), true)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%s_%03d.png" % [uscita, nome, vista, passo])
		for nodo: Node in aggiunti:
			nodo.queue_free()
		await process_frame
		print("Fotografata: ", nome)
	quit()
