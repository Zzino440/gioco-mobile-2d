extends Node
## Test del pacchetto di modelli dell'ambientazione (assets/models/ambiente/, vedi docs/ambiente.md), senza grafica:
## ogni modello è una mesh sola con il materiale condiviso, sta nei limiti di triangoli e poggia a terra;
## nella valle prende lo shader della neve per i colori nei vertici, e i modelli di prima restano com'erano.
## Uso: godot --headless --path . res://tests/test_ambiente.tscn

const CARTELLA: String = "res://assets/models/ambiente/"
## Limite degli oggetti in AGENTS.md ("props ≤ 3k triangles"); il pacchetto sta molto sotto.
const TRIANGOLI_MASSIMI: int = 3000

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	print("Modelli")
	var materiale_comune: Material = load(CARTELLA + "colori_vertice.tres") as Material
	check(materiale_comune is BaseMaterial3D and (materiale_comune as BaseMaterial3D).vertex_color_use_as_albedo, "il materiale condiviso usa i colori dei vertici")
	var nomi: Array[String] = []
	for file: String in ResourceLoader.list_directory(CARTELLA):
		if file.ends_with(".glb"):
			nomi.append(file)
	check(nomi.size() >= 80, "il pacchetto ha almeno 80 modelli (trovati %d)" % nomi.size())
	var triangoli_totali: int = 0
	for file: String in nomi:
		var scena: PackedScene = load(CARTELLA + file) as PackedScene
		if scena == null:
			check(false, "%s si carica" % file)
			continue
		var nodo: Node = scena.instantiate()
		var mesh_trovate: Array[Node] = nodo.find_children("*", "MeshInstance3D", true, false)
		var problema: String = ""
		if mesh_trovate.size() != 1 or (mesh_trovate[0] as MeshInstance3D).mesh == null:
			problema = "non è una mesh sola"
		else:
			var mesh: Mesh = (mesh_trovate[0] as MeshInstance3D).mesh
			var triangoli: int = mesh.get_faces().size() / 3
			triangoli_totali += triangoli
			var ingombro: AABB = mesh.get_aabb()
			if mesh.get_surface_count() != 1:
				problema = "ha %d superfici (una sola: una chiamata di disegno)" % mesh.get_surface_count()
			elif mesh.surface_get_material(0) != materiale_comune:
				problema = "non usa colori_vertice.tres (rilancia tools/genera_ambiente.py dopo l'import)"
			elif triangoli > TRIANGOLI_MASSIMI:
				problema = "%d triangoli, oltre %d" % [triangoli, TRIANGOLI_MASSIMI]
			elif absf(ingombro.position.y) > 0.01:
				problema = "la base non è a terra (y = %.2f)" % ingombro.position.y
			elif (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) == 0:
				problema = "non ha i colori nei vertici"
		nodo.free()
		check(problema.is_empty(), "%s%s" % [file, "" if problema.is_empty() else ": " + problema])
	print("  triangoli di tutto il pacchetto: %d" % triangoli_totali)

	print("Nella valle")
	GameState.new_game()
	var gioco: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(gioco)
	for i: int in 5:
		await get_tree().process_frame
	var valle: Node = get_tree().get_first_node_in_group(&"terreno")
	check(valle != null and valle.has_method(&"mesh_innevata"), "la valle sa mettere la neve sui modelli")
	if valle != null and valle.has_method(&"mesh_innevata"):
		var nuovo: Mesh = valle.call(&"mesh_innevata", "ambiente/masso_1.glb", 0.2) as Mesh
		var shader_nuovo: ShaderMaterial = nuovo.surface_get_material(0) as ShaderMaterial if nuovo != null else null
		check(shader_nuovo != null and shader_nuovo.shader.resource_path.ends_with("neve_sopra_colori.gdshader"), "un modello del pacchetto prende lo shader della neve con i colori nei vertici")
		var vecchio: Mesh = valle.call(&"mesh_innevata", "natura/Rock_Medium_1.gltf", 0.2) as Mesh
		var shader_vecchio: ShaderMaterial = vecchio.surface_get_material(0) as ShaderMaterial if vecchio != null else null
		check(shader_vecchio != null and shader_vecchio.shader.resource_path.ends_with("neve_sopra.gdshader"), "le rocce di prima tengono il loro shader con la texture")
		check(shader_vecchio != null and shader_vecchio.get_shader_parameter(&"atlante") != null, "e la loro texture")
	_fine()


func check(condizione: bool, descrizione: String) -> void:
	_checks += 1
	if condizione:
		print("  ok  ", descrizione)
	else:
		_failures += 1
		print("  FALLITO  ", descrizione)


func _fine() -> void:
	print("\n%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
