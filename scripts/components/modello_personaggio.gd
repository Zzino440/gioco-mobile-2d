class_name ModelloPersonaggio
extends Node3D
## Involucro di un modello 3D animato (le scene di `assets/models/personaggi/`, montate da
## `tools/crea_personaggi.gd`). Il modello vero è il figlio istanziato; da qui si comandano le animazioni
## per nome, si nascondono i pezzi che non servono e si attaccano oggetti alle ossa.

## Nomi dei pezzi del modello da nascondere (es. armi alternative comprese nel file).
@export var nascondi: PackedStringArray = PackedStringArray()
## Animazioni da far ripetere all'infinito, oltre a quelle che nel modello sono già cicliche (nomi che finiscono in "_Loop").
@export var cicliche: PackedStringArray = PackedStringArray()
## Traduce i nomi chiesti dal codice in quelli del modello, es. { "Idle": "Idle_Loop" }.
## Così gli script non cambiano quando si cambia modello: basta questa tabella nella scena.
@export var alias: Dictionary = {}
## Velocità propria di un'animazione del modello (nome vero -> moltiplicatore), per adattarne la durata ai tempi del gioco.
@export var ritmo: Dictionary = {}
## Aspetto dei non morti: il corpo diventa grigio azzurro con un alone luminoso sul contorno
## (assets/shaders/spettrale.gdshader), così da lontano non si confonde col giocatore.
@export var spettrale: bool = false
## Varianti dell'aspetto spettrale (es. il mini-boss): tinta dei vestiti, colore e forza dell'alone,
## pulsazione dell'alone (0 = fermo). Stesso shader: nessuna compilazione o chiamata di disegno in più.
@export var tinta_spettrale: Color = Color(0.62, 0.74, 0.86)
@export var alone_spettrale: Color = Color(0.35, 0.85, 1.0)
@export var forza_alone: float = 1.6
@export var pulsazione_alone: float = 0.0

const SHADER_SPETTRALE: Shader = preload("res://assets/shaders/spettrale.gdshader")
## Un materiale spettrale per texture, condiviso da tutti i personaggi che la usano.
static var _materiali_spettrali: Dictionary = {}

var _animazioni: AnimationPlayer
var _scheletro: Skeleton3D
var _parti: Array[MeshInstance3D] = []
var _velo: StandardMaterial3D
var _lampo: Tween
## Animazioni rade da lontano: oltre DISTANZA_RADA dalla telecamera lo scheletro si aggiorna solo un
## fotogramma ogni PASSI_RADI (le pose costano processore e da lontano non si nota).
const DISTANZA_RADA: float = 40.0
const PASSI_RADI: int = 3
const OGNI_CONTROLLO: float = 0.25
var _rado: bool = false
var _attesa_controllo: float = 0.0
var _tempo_accumulato: float = 0.0
var _passo: int = 0


func _ready() -> void:
	var trovati: Array[Node] = find_children("*", "AnimationPlayer", true, false)
	if not trovati.is_empty():
		_animazioni = trovati[0] as AnimationPlayer
		for nome: String in cicliche:
			if _animazioni.has_animation(nome):
				_animazioni.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	trovati = find_children("*", "Skeleton3D", true, false)
	if not trovati.is_empty():
		_scheletro = trovati[0] as Skeleton3D
	for nome: String in nascondi:
		var pezzo: Node3D = find_child(nome, true, false) as Node3D
		if pezzo != null:
			pezzo.visible = false
	for parte: Node in find_children("*", "MeshInstance3D", true, false):
		_parti.append(parte as MeshInstance3D)
	if spettrale:
		_rendi_spettrale()
	_velo = StandardMaterial3D.new()
	_velo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_velo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_velo.albedo_color = Color(1, 1, 1, 0)


func _process(delta: float) -> void:
	if _animazioni == null:
		return
	_attesa_controllo -= delta
	if _attesa_controllo <= 0.0:
		_attesa_controllo = OGNI_CONTROLLO
		var camera: Camera3D = get_viewport().get_camera_3d()
		var lontano: bool = camera != null and camera.global_position.distance_squared_to(global_position) > DISTANZA_RADA * DISTANZA_RADA
		if lontano != _rado:
			_rado = lontano
			_animazioni.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if _rado else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
			if _rado:
				_tempo_accumulato = 0.0
			else:
				_animazioni.advance(_tempo_accumulato)
	if not _rado:
		return
	_tempo_accumulato += delta
	_passo += 1
	if _passo >= PASSI_RADI:
		_passo = 0
		_animazioni.advance(_tempo_accumulato)
		_tempo_accumulato = 0.0


func ha_animazione(nome: StringName) -> bool:
	return _animazioni != null and _animazioni.has_animation(_vero(nome))


## Nome dell'animazione nel modello.
func _vero(nome: StringName) -> StringName:
	return StringName(alias.get(String(nome), nome))


## Avvia un'animazione sfumando da quella in corso. Se è già in corso non la fa ripartire,
## a meno di `da_capo`.
func riproduci(nome: StringName, sfumatura: float = 0.15, velocita: float = 1.0, da_capo: bool = false) -> void:
	if not ha_animazione(nome):
		return
	nome = _vero(nome)
	velocita *= float(ritmo.get(String(nome), 1.0))
	if _animazioni.current_animation == nome and _animazioni.is_playing() and not da_capo:
		_animazioni.speed_scale = velocita
		return
	if da_capo and _animazioni.current_animation == nome:
		_animazioni.stop()
	_animazioni.speed_scale = velocita
	_animazioni.play(nome, sfumatura)


func durata(nome: StringName) -> float:
	if not ha_animazione(nome):
		return 0.0
	nome = _vero(nome)
	return _animazioni.get_animation(nome).length / float(ritmo.get(String(nome), 1.0))


## Attacca un oggetto a un osso, per esempio "hand_r" (le armi di base sono già nelle scene dei personaggi).
func attacca(osso: String, scena: PackedScene) -> Node3D:
	if _scheletro == null or scena == null or _scheletro.find_bone(osso) < 0:
		return null
	var aggancio: BoneAttachment3D = BoneAttachment3D.new()
	aggancio.bone_name = osso
	_scheletro.add_child(aggancio)
	var oggetto: Node3D = scena.instantiate() as Node3D
	aggancio.add_child(oggetto)
	for parte: Node in oggetto.find_children("*", "MeshInstance3D", true, false):
		_parti.append(parte as MeshInstance3D)
	return oggetto


## Lampo di colore su tutto il modello (colpo subito, cura...).
func lampeggia(colore: Color = Color(1.0, 0.25, 0.2), durata_lampo: float = 0.25) -> void:
	if _lampo != null:
		_lampo.kill()
	_velo.albedo_color = Color(colore, 0.75)
	for parte: MeshInstance3D in _parti:
		parte.material_overlay = _velo
	_lampo = create_tween()
	_lampo.tween_property(_velo, "albedo_color:a", 0.0, durata_lampo)
	_lampo.tween_callback(_togli_velo)


## Mette (o toglie) il velo dei colpi completamente trasparente: serve solo a far compilare il suo
## materiale all'avvio (RiscaldamentoShader), così il primo colpo non fa scattare il gioco.
func mostra_velo_invisibile(attivo: bool) -> void:
	if _lampo != null and _lampo.is_running():
		return
	_velo.albedo_color = Color(1, 1, 1, 0)
	for parte: MeshInstance3D in _parti:
		parte.material_overlay = _velo if attivo else null


func _togli_velo() -> void:
	for parte: MeshInstance3D in _parti:
		parte.material_overlay = null


func _rendi_spettrale() -> void:
	for parte: MeshInstance3D in _parti:
		if parte.mesh == null:
			continue
		for superficie: int in parte.mesh.get_surface_count():
			var originale: StandardMaterial3D = parte.mesh.surface_get_material(superficie) as StandardMaterial3D
			if originale == null or originale.resource_name != "corpo":
				continue
			parte.set_surface_override_material(superficie, _materiale_spettrale(originale))


## Materiale spettrale fatto dal materiale "corpo" dell'atlante (stesse texture), condiviso da chi ha
## la stessa texture e gli stessi parametri.
func _materiale_spettrale(originale: StandardMaterial3D) -> ShaderMaterial:
	var chiave: Array = [originale.albedo_texture.get_rid() if originale.albedo_texture else RID(),
		tinta_spettrale, alone_spettrale, forza_alone, pulsazione_alone]
	if _materiali_spettrali.has(chiave):
		return _materiali_spettrali[chiave]
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = SHADER_SPETTRALE
	materiale.set_shader_parameter(&"albedo_tex", originale.albedo_texture)
	materiale.set_shader_parameter(&"normale_tex", originale.normal_texture)
	materiale.set_shader_parameter(&"tinta_fredda", tinta_spettrale)
	materiale.set_shader_parameter(&"colore_alone", alone_spettrale)
	materiale.set_shader_parameter(&"forza_alone", forza_alone)
	materiale.set_shader_parameter(&"pulsazione", pulsazione_alone)
	_materiali_spettrali[chiave] = materiale
	return materiale
