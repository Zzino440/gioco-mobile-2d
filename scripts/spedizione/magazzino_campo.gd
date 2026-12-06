class_name MagazzinoCampo
extends Interagibile
## Il forziere del magazzino nell'accampamento. Avvicinandosi compare il pulsante "Magazzino", che apre
## lo zaino sulla scheda Magazzino (Interfaccia.apri_magazzino): lì si depositano e si prelevano gli oggetti.
## Al ritorno da una spedizione i materiali finiscono qui da soli (Spedizione.deposita_bottino).
## Sopra fluttua un segno d'oro e sulla minimappa ha la sua icona (`icona_mappa`), così si trova subito.

const ICONA: Texture2D = preload("res://assets/ui/icone/forziere.svg")

## Letta dalla minimappa: al posto del punto d'oro disegna questa icona.
var icona_mappa: Texture2D = ICONA

var _segno: MeshInstance3D
var _tempo: float = 0.0


func _ready() -> void:
	testo_interazione = "Magazzino"
	raggio_interazione = 2.4
	super()
	_costruisci_forziere()
	_segno = MeshInstance3D.new()
	var forma: PrismMesh = PrismMesh.new()
	forma.size = Vector3(0.35, 0.5, 0.12)
	_segno.mesh = forma
	var oro: StandardMaterial3D = StandardMaterial3D.new()
	oro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	oro.albedo_color = Color(1.0, 0.82, 0.45)
	_segno.material_override = oro
	_segno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_segno.rotation_degrees.z = 180.0
	add_child(_segno)


func _process(delta: float) -> void:
	_tempo += delta
	_segno.position.y = 2.1 + sin(_tempo * 2.0) * 0.12
	_segno.rotation.y = _tempo * 1.4


func interagisci(_giocatore: Node3D) -> void:
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia == null:
		return
	if Spedizione.fase != Spedizione.Fase.ACCAMPAMENTO:
		interfaccia.call(&"avviso", "Il magazzino si usa all'accampamento", 3.0)
		return
	interfaccia.call(&"apri_magazzino")


## Un forziere grande fatto di scatole: corpo di legno, coperchio, fasce e serratura di ferro.
## Tutto in una mesh con due superfici (legno e ferro): due draw call.
func _costruisci_forziere() -> void:
	var legno: StandardMaterial3D = StandardMaterial3D.new()
	legno.albedo_color = Color(0.42, 0.27, 0.15)
	legno.roughness = 0.9
	var ferro: StandardMaterial3D = StandardMaterial3D.new()
	ferro.albedo_color = Color(0.36, 0.37, 0.4)
	ferro.roughness = 0.55
	var strati: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	for strato: SurfaceTool in strati:
		strato.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pezzi: Array[Array] = [
		# [dimensioni, posizione, strato (0 legno, 1 ferro)]
		[Vector3(1.5, 0.7, 0.9), Vector3(0, 0.35, 0), 0],
		[Vector3(1.56, 0.26, 0.96), Vector3(0, 0.83, 0), 0],
		[Vector3(0.12, 1.0, 1.0), Vector3(-0.5, 0.5, 0), 1],
		[Vector3(0.12, 1.0, 1.0), Vector3(0.5, 0.5, 0), 1],
		[Vector3(1.6, 0.08, 1.0), Vector3(0, 0.7, 0), 1],
		[Vector3(0.24, 0.28, 0.06), Vector3(0, 0.62, 0.48), 1],
	]
	for pezzo: Array in pezzi:
		var scatola: BoxMesh = BoxMesh.new()
		scatola.size = pezzo[0]
		strati[int(pezzo[2])].append_from(scatola, 0, Transform3D(Basis.IDENTITY, pezzo[1]))
	var mesh: ArrayMesh = ArrayMesh.new()
	strati[0].commit(mesh)
	strati[1].commit(mesh)
	mesh.surface_set_material(0, legno)
	mesh.surface_set_material(1, ferro)
	var modello: MeshInstance3D = MeshInstance3D.new()
	modello.name = "Modello"
	modello.mesh = mesh
	modello.rotation_degrees.y = 20.0
	add_child(modello)
