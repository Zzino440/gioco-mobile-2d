class_name Impronte
extends MultiMeshInstance3D
## Impronte nella neve lasciate da giocatore e nemici: una sola MultiMesh per zona (una draw call), un anello
## di posti riusati dal più vecchio, che sbiadiscono e spariscono dopo `DURATA` secondi.
## Il materiale scurisce il colore del suolo (alfa premoltiplicato): l'impronta è un incavo più scuro e azzurrato che
## eredita luce, ombre fisse e color grading di quello che c'è sotto, senza texture.
## Quante impronte restano dipende dal preset ("densita" di QualitaGrafica riduce `visible_instance_count`).
## Chi cammina chiama `Impronte.passo()` (lo fa `Personaggio._muovi`).

const POSTI: int = 128
## Secondi di vita di un'impronta; nell'ultimo terzo sbiadisce.
const DURATA: float = 7.0
const LUNGHEZZA: float = 0.34
const LARGHEZZA: float = 0.18
## Distanza laterale del piede dalla linea di marcia.
const SCARTO_PIEDE: float = 0.11
## Oltre questa distanza dal giocatore un passo non lascia impronta (non si vedrebbe e ruberebbe un posto).
const DISTANZA_MASSIMA: float = 28.0
const SHADER: Shader = preload("res://assets/shaders/impronta.gdshader")

static var _attuale: Impronte = null

var _nascita: PackedFloat32Array = PackedFloat32Array()
var _prossimo: int = 0
var _tempo: float = 0.0
var _vive: int = 0
var _terreno: Node = null
var _giocatore: Node3D = null


## Le impronte della zona corrente, create la prima volta sotto il terreno (null fuori da una zona con terreno).
static func della_scena(albero: SceneTree) -> Impronte:
	if is_instance_valid(_attuale) and _attuale.is_inside_tree():
		return _attuale
	# Sotto il terreno della zona: se ne va con lei.
	var terreno: Node = albero.get_first_node_in_group(&"terreno")
	if terreno == null:
		return null
	_attuale = Impronte.new()
	_attuale.name = "Impronte"
	terreno.add_child(_attuale)
	return _attuale


## Un passo di `chi` in `punto` (sul suolo) mentre va verso `verso`; `sinistro` sceglie il piede.
static func passo(chi: Node3D, punto: Vector3, verso: Vector3, sinistro: bool) -> void:
	var impronte: Impronte = della_scena(chi.get_tree())
	if impronte != null:
		impronte._aggiungi(punto, verso, sinistro)


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le impronte stanno ovunque nella zona: niente scarto per distanza dal centro della MultiMesh.
	custom_aabb = AABB(Vector3(-300.0, -60.0, -300.0), Vector3(600.0, 120.0, 600.0))
	var quadrato := QuadMesh.new()
	quadrato.size = Vector2(LARGHEZZA, LUNGHEZZA)
	quadrato.orientation = PlaneMesh.FACE_Y
	var materiale := ShaderMaterial.new()
	materiale.shader = SHADER
	quadrato.material = materiale
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quadrato
	multimesh.instance_count = POSTI
	_nascita.resize(POSTI)
	var nascosta := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i: int in POSTI:
		_nascita[i] = -DURATA
		multimesh.set_instance_transform(i, nascosta)
		multimesh.set_instance_color(i, Color(1, 1, 1, 0))


func _aggiungi(punto: Vector3, verso: Vector3, sinistro: bool) -> void:
	if not is_instance_valid(_giocatore):
		_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
	if _giocatore != null and _giocatore.global_position.distance_squared_to(punto) > DISTANZA_MASSIMA * DISTANZA_MASSIMA:
		return
	if not is_instance_valid(_terreno):
		_terreno = get_tree().get_first_node_in_group(&"terreno")
	verso.y = 0.0
	if verso.length_squared() < 0.0001:
		return
	verso = verso.normalized()
	var lato: Vector3 = verso.cross(Vector3.UP) * (-1.0 if sinistro else 1.0)
	var piede: Vector3 = punto + lato * SCARTO_PIEDE
	# Inclinata come il pendio: normale dalle altezze attorno al piede.
	var normale: Vector3 = Vector3.UP
	if _terreno != null:
		piede.y = _terreno.altezza_in(piede)
		var dx: float = _terreno.altezza_in(piede + Vector3(0.25, 0, 0)) - _terreno.altezza_in(piede - Vector3(0.25, 0, 0))
		var dz: float = _terreno.altezza_in(piede + Vector3(0, 0, 0.25)) - _terreno.altezza_in(piede - Vector3(0, 0, 0.25))
		normale = Vector3(-dx, 0.5, -dz).normalized()
	var avanti: Vector3 = (verso - normale * verso.dot(normale)).normalized()
	# Il quad è disteso sul piano XZ con la lunghezza lungo Z (verso la marcia), X di lato.
	var base := Basis(normale.cross(avanti), normale, avanti)
	var capienza: int = multimesh.visible_instance_count if multimesh.visible_instance_count >= 0 else POSTI
	capienza = clampi(capienza, 1, POSTI)
	if _prossimo >= capienza:
		_prossimo = 0
	multimesh.set_instance_transform(_prossimo, Transform3D(base, piede + normale * 0.02 - global_position))
	multimesh.set_instance_color(_prossimo, Color(1, 1, 1, 1))
	_nascita[_prossimo] = _tempo
	_prossimo += 1
	_vive = POSTI


func _process(delta: float) -> void:
	_tempo += delta
	if _vive <= 0:
		return
	# Sbiadisce nell'ultimo terzo della vita; le scadute tornano invisibili e smettono di costare.
	var vive: int = 0
	var inizio_sbiadire: float = DURATA * 0.66
	for i: int in POSTI:
		var eta: float = _tempo - _nascita[i]
		if eta >= DURATA + 0.5:
			continue
		if eta >= DURATA:
			multimesh.set_instance_color(i, Color(1, 1, 1, 0))
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			_nascita[i] = -DURATA * 2.0
			continue
		vive += 1
		if eta > inizio_sbiadire:
			multimesh.set_instance_color(i, Color(1, 1, 1, 1.0 - (eta - inizio_sbiadire) / (DURATA - inizio_sbiadire)))
	_vive = vive
