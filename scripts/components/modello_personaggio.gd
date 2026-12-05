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
## Unisce i pezzi del modello (corpo, vestiti, capelli) in una mesh per materiale: molte meno draw call.
## Va spento solo se un pezzo deve comparire o sparire durante il gioco (es. un elmo che si indossa).
@export var unisci_pezzi: bool = true
## Velocità propria di un'animazione del modello (nome vero -> moltiplicatore), per adattarne la durata ai tempi del gioco.
@export var ritmo: Dictionary = {}

var _animazioni: AnimationPlayer
var _scheletro: Skeleton3D
var _parti: Array[MeshInstance3D] = []
var _velo: StandardMaterial3D
var _lampo: Tween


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
	if unisci_pezzi and _scheletro != null:
		var modello: Node = get_child(0) if get_child_count() > 0 else self
		UnisciMesh.personaggio(self, _scheletro, "%s|%s" % [modello.scene_file_path, ",".join(nascondi)])
	for parte: Node in find_children("*", "MeshInstance3D", true, false):
		if not parte.is_queued_for_deletion():
			_parti.append(parte as MeshInstance3D)
	_velo = StandardMaterial3D.new()
	_velo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_velo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_velo.albedo_color = Color(1, 1, 1, 0)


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


func _togli_velo() -> void:
	for parte: MeshInstance3D in _parti:
		parte.material_overlay = null
