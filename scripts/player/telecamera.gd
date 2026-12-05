class_name TelecameraGioco
extends Camera3D
## Telecamera dall'alto che segue il genitore (il giocatore) con un po' di morbidezza.
## L'angolo resta fisso, come nei giochi di ruolo con vista inclinata.

@export var distanza: float = 27.0
@export_range(20.0, 85.0) var inclinazione: float = 50.0
## Più è alto, più la telecamera sta incollata al personaggio.
@export var prontezza: float = 6.0
## Sposta lo sguardo un po' più in su del personaggio (verso il fondo della scena).
@export var anticipo: Vector3 = Vector3(0.0, 1.0, -1.2)

var _centro: Vector3
var _scossa: float = 0.0
var _bersaglio: Node3D


func _ready() -> void:
	_bersaglio = get_parent() as Node3D
	top_level = true
	rotation_degrees = Vector3(-inclinazione, 0.0, 0.0)
	riallinea()


## Salta subito sul bersaglio (dopo un teletrasporto o un caricamento).
func riallinea() -> void:
	if _bersaglio != null:
		_centro = _bersaglio.global_position + anticipo
	_aggiorna()


## Piccolo tremolio, per dare peso ai colpi.
func scossa(intensita: float = 0.2) -> void:
	_scossa = maxf(_scossa, intensita)


func _process(delta: float) -> void:
	if _bersaglio != null:
		_centro = _centro.lerp(_bersaglio.global_position + anticipo, 1.0 - exp(-prontezza * delta))
	_scossa = move_toward(_scossa, 0.0, delta * 1.2)
	_aggiorna()


func _aggiorna() -> void:
	var angolo: float = deg_to_rad(inclinazione)
	var tremolio: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _scossa
	global_position = _centro + Vector3(0.0, sin(angolo), cos(angolo)) * distanza + tremolio
