class_name RiscaldamentoShader
extends Node3D
## Contro gli scatti "al primo colpo": nel browser (WebGL2) e sui telefoni ogni materiale nuovo viene
## compilato la prima volta che si disegna, e quel fotogramma può durare decine di millisecondi.
## All'avvio della valle disegna per qualche fotogramma, sotto il terreno (quindi invisibili),
## gli effetti che altrimenti comparirebbero solo in combattimento: sbuffi di particelle normali e
## additive, l'indicatore d'attacco dei nemici e il velo colorato dei personaggi colpiti.
## Poi si elimina da solo.

const FOTOGRAMMI: int = 4
const PROFONDITA: float = 2.5


## Da chiamare nel _ready del livello: parte al fotogramma dopo, quando telecamera e terreno ci sono.
static func avvia(livello: Node3D) -> void:
	var riscaldamento: RiscaldamentoShader = RiscaldamentoShader.new()
	riscaldamento.name = "RiscaldamentoShader"
	livello.add_child.call_deferred(riscaldamento)


func _ready() -> void:
	await get_tree().process_frame
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		queue_free()
		return
	# Punto del suolo al centro dell'inquadratura, poi sotto terra.
	var avanti: Vector3 = -camera.global_basis.z
	var t: float = -camera.global_position.y / avanti.y if avanti.y < -0.05 else 20.0
	global_position = camera.global_position + avanti * t + Vector3.DOWN * PROFONDITA
	# Particelle come quelle dei colpi (normali e additive), quasi ferme: la gravità le tiene sotto terra.
	Effetti.sbuffo(self, global_position, Color.WHITE, 4, 0.01)
	var additive: CPUParticles3D = CPUParticles3D.new()
	additive.mesh = Effetti._quadrato(0.2, Color.WHITE, true)
	additive.amount = 4
	additive.gravity = Vector3(0, -9.0, 0)
	additive.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(additive)
	var indicatore: MeshInstance3D = Combattimento.crea_indicatore(1.0)
	add_child(indicatore)
	Combattimento.avanza_indicatore(indicatore, 0.5)
	# Velo dei colpi sui personaggi (mesh con scheletro): trasparente, quindi non si vede.
	var personaggi: Array[ModelloPersonaggio] = []
	for gruppo: StringName in [&"player", &"enemies"]:
		var primo: Node = get_tree().get_first_node_in_group(gruppo)
		if primo == null:
			continue
		for nodo: Node in primo.find_children("*", "Node3D", true, false):
			if nodo is ModelloPersonaggio:
				personaggi.append(nodo as ModelloPersonaggio)
				break
	for modello: ModelloPersonaggio in personaggi:
		modello.mostra_velo_invisibile(true)
	for i: int in FOTOGRAMMI:
		await get_tree().process_frame
	for modello: ModelloPersonaggio in personaggi:
		if is_instance_valid(modello):
			modello.mostra_velo_invisibile(false)
	queue_free()
