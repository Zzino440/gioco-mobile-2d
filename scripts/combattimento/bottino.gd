class_name Bottino
extends Node3D
## Oggetto lasciato da un nemico sconfitto: schizza fuori dal corpo, cade a terra con un fascio di luce
## e, quando il giocatore passa vicino, vola da lui e finisce nello zaino (GameState.inventory).
## A differenza di Pickup3D non viene ricordato nel salvataggio: è bottino di passaggio.

## Colore della luce per categoria (ItemData.Category): consumabili, materiali, equipaggiamento, missione.
const COLORI: Array[Color] = [Color(1.0, 0.4, 0.35), Color(1.0, 0.82, 0.4), Color(0.55, 0.8, 1.0), Color(0.9, 0.6, 1.0)]
## Distanza da cui l'oggetto viene attirato dal giocatore, e secondi prima che si possa raccogliere.
const RAGGIO_RICHIAMO: float = 3.5
const ATTESA_RACCOLTA: float = 0.55
## Dopo questi secondi a terra sparisce, per non riempire la valle.
const DURATA: float = 90.0

@export var item: ItemData
@export_range(1, 999) var amount: int = 1

var _tempo: float = 0.0
var _a_terra: bool = false
var _richiamato: bool = false
var _avviso_pieno: bool = false
var _velocita_volo: float = 0.0

@onready var gemma: MeshInstance3D = $Gemma
@onready var fascio: MeshInstance3D = $Fascio


func _ready() -> void:
	var colore: Color = COLORI[clampi(item.category if item != null else 1, 0, COLORI.size() - 1)]
	var mat_gemma: StandardMaterial3D = (gemma.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat_gemma.albedo_color = colore
	mat_gemma.emission = colore
	gemma.material_override = mat_gemma
	var mat_fascio: StandardMaterial3D = (fascio.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat_fascio.albedo_color = Color(colore, 0.0)
	fascio.material_override = mat_fascio
	create_tween().tween_property(mat_fascio, "albedo_color:a", 0.55, 0.4).set_delay(0.3)


## Fa partire l'oggetto da `da` con un piccolo arco verso `verso` (direzione sul piano).
func lancia(da: Vector3, verso: Vector3) -> void:
	global_position = da
	var arrivo: Vector3 = da + verso.normalized() * randf_range(1.0, 1.9)
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null:
		arrivo = terreno.limita(arrivo)
		arrivo.y = terreno.altezza_in(arrivo)
	else:
		arrivo.y = 0.0
	arrivo.y += 0.35
	var tween: Tween = create_tween()
	tween.tween_method(_volo.bind(da, arrivo), 0.0, 1.0, 0.45)
	tween.tween_callback(func() -> void: _a_terra = true)


func _volo(t: float, da: Vector3, arrivo: Vector3) -> void:
	var punto: Vector3 = da.lerp(arrivo, t)
	punto.y += sin(t * PI) * 1.4
	global_position = punto


func _process(delta: float) -> void:
	_tempo += delta
	gemma.rotate_y(delta * 2.5)
	if _a_terra and not _richiamato:
		gemma.position.y = sin(_tempo * 3.0) * 0.08
	if _tempo > DURATA:
		queue_free()
		return
	if _tempo < ATTESA_RACCOLTA:
		return
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore == null or (giocatore.has_method(&"is_alive") and not giocatore.is_alive()):
		return
	var bersaglio: Vector3 = giocatore.global_position + Vector3.UP * 1.0
	var distanza: float = global_position.distance_to(bersaglio)
	if not _richiamato and distanza < RAGGIO_RICHIAMO and _a_terra:
		_richiamato = true
	if _richiamato:
		# Vola verso il giocatore accelerando.
		_velocita_volo = minf(_velocita_volo + delta * 30.0, 18.0)
		global_position = global_position.move_toward(bersaglio, _velocita_volo * delta)
		if global_position.distance_to(bersaglio) < 0.5:
			_raccogli(giocatore)


func _raccogli(giocatore: Node3D) -> void:
	if item == null:
		queue_free()
		return
	var avanzati: int = GameState.inventory.add_item(item, amount)
	var presi: int = amount - avanzati
	if presi > 0:
		Combattimento.scritta(giocatore.get_parent(), giocatore.global_position + Vector3.UP * 2.6, "+%d %s" % [presi, item.display_name], Combattimento.COLORE_BOTTINO)
		Effetti.sbuffo(giocatore.get_parent(), global_position, Color(COLORI[clampi(item.category, 0, COLORI.size() - 1)], 0.9), 8, 2.0)
		Impostazioni.vibra(12)
		print("[gioco] bottino raccolto: %d %s" % [presi, item.display_name])
	amount = avanzati
	if amount == 0:
		queue_free()
		return
	# Zaino pieno: l'oggetto resta lì, si potrà riprendere dopo aver fatto spazio.
	_richiamato = false
	_velocita_volo = 0.0
	_tempo = 0.0
	if not _avviso_pieno:
		_avviso_pieno = true
		Combattimento.scritta(giocatore.get_parent(), giocatore.global_position + Vector3.UP * 2.6, "Zaino pieno", Color(0.85, 0.85, 0.9))
