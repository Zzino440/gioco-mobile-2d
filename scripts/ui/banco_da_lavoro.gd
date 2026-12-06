class_name BancoDaLavoro
extends Node3D
## Punto del mondo dove si crea: avvicinandosi compare il pulsante "Forgia",
## che apre lo zaino sulla scheda del banco da lavoro (ricette in data/recipes/).
## Sopra fluttua una piccola runa d'oro, così si nota anche da lontano.

var raggio_interazione: float = 2.8
var testo_interazione: String = "Forgia"
## Letta dalla minimappa: l'incudine al posto del punto d'oro.
var icona_mappa: Texture2D = preload("res://assets/ui/icone/incudine.svg")

var _runa: MeshInstance3D
var _tempo: float = 0.0


func _ready() -> void:
	add_to_group(&"interagibili")
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null and terreno.has_method(&"altezza_in"):
		global_position.y = float(terreno.call(&"altezza_in", global_position))
	_runa = MeshInstance3D.new()
	var forma: PrismMesh = PrismMesh.new()
	forma.size = Vector3(0.35, 0.5, 0.12)
	_runa.mesh = forma
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.albedo_color = Color(1.0, 0.82, 0.45)
	_runa.material_override = materiale
	_runa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_runa.rotation_degrees.z = 180.0
	add_child(_runa)


func _process(delta: float) -> void:
	_tempo += delta
	_runa.position.y = 2.4 + sin(_tempo * 2.0) * 0.12
	_runa.rotation.y = _tempo * 1.4


func interagisci(_giocatore: Node3D) -> void:
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia != null:
		interfaccia.call(&"apri_banco")
