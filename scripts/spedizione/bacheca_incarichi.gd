class_name BachecaIncarichi
extends Interagibile
## Lo stendardo dell'accampamento dove si prendono e si consegnano gli incarichi degli abitanti.
## Avvicinandosi compare il pulsante "Incarichi", che apre `SchermataIncarichi` (nodo del gruppo
## "ui_incarichi" con `apri_incarichi()`). Sopra fluttua un segno: oro se c'è qualcosa da consegnare,
## azzurro se c'è un incarico nuovo, nascosto se non c'è niente da fare.

const GRUPPO_UI: StringName = &"ui_incarichi"
const COLORE_PRONTO: Color = Color(1.0, 0.82, 0.45)
const COLORE_NUOVO: Color = Color(0.35, 0.75, 1.0)

var _segno: MeshInstance3D
var _materiale: StandardMaterial3D
var _tempo: float = 0.0


func _ready() -> void:
	testo_interazione = "Incarichi"
	raggio_interazione = 2.8
	super()
	_segno = MeshInstance3D.new()
	var forma: PrismMesh = PrismMesh.new()
	forma.size = Vector3(0.35, 0.5, 0.12)
	_segno.mesh = forma
	_materiale = StandardMaterial3D.new()
	_materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_segno.material_override = _materiale
	_segno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_segno.rotation_degrees.z = 180.0
	add_child(_segno)
	for segnale: Signal in [Incarichi.incarico_accettato, Incarichi.incarico_abbandonato, Incarichi.incarico_pronto]:
		segnale.connect(func(_id: StringName) -> void: _aggiorna())
	Incarichi.incarico_completato.connect(func(_id: StringName, _r: Dictionary) -> void: _aggiorna())
	Incarichi.incarico_aggiornato.connect(func(_id: StringName) -> void: _aggiorna())
	GameState.new_game_started.connect(_aggiorna)
	_aggiorna()


func _process(delta: float) -> void:
	if not _segno.visible:
		return
	_tempo += delta
	_segno.position.y = 3.4 + sin(_tempo * 2.0) * 0.12
	_segno.rotation.y = _tempo * 1.4


func interagisci(_giocatore: Node3D) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(GRUPPO_UI):
		if nodo.has_method(&"apri_incarichi"):
			nodo.apri_incarichi()
			return


func _aggiorna() -> void:
	var pronti: bool = false
	for id: StringName in Incarichi.in_corso():
		pronti = pronti or Incarichi.stato(id) == Incarichi.Stato.PRONTO
	var nuovi: bool = not Incarichi.disponibili().is_empty()
	_segno.visible = pronti or nuovi
	_materiale.albedo_color = COLORE_PRONTO if pronti else COLORE_NUOVO
