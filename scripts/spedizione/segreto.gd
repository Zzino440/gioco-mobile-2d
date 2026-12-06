class_name Segreto
extends Node3D
## Un segreto della zona: un piccolo ometto di sassi fuori dai sentieri. Chi ci arriva vicino durante una
## spedizione lo scopre una volta sola per partita: compare un mucchio di bottino fisso da saccheggiare
## (niente entra nello zaino da solo) e un avviso dice quanti segreti della zona si sono trovati.
##
## Lo stato sta in un flag di GameState (`segreto:<id>`): TROVATO finché il bottino è ancora a terra
## (se si chiude il gioco lo si ritrova lì), PRESO dopo la prima presa.
##
## Costo grafico: tre sassi senza ombra, disegnati solo da vicino (`VISTA`).

const GRUPPO: StringName = &"segreti"
const SASSO: PackedScene = preload("res://assets/models/natura/Pebble_Round_1.gltf")
## Oltre questa distanza l'ometto non viene disegnato.
const VISTA: float = 26.0
const TROVATO: int = 1
const PRESO: int = 2
## Sassi dell'ometto: altezza, scala, rotazione.
const SASSI: Array[Vector3] = [Vector3(0.0, 2.6, 0.0), Vector3(0.3, 1.9, 1.9), Vector3(0.54, 1.3, 4.1)]

## Nome unico in tutto il gioco: finisce nel flag del salvataggio.
@export var id: StringName = &""
## Nome del bottino nella schermata di loot e nell'avviso.
@export var nome: String = "Scorta nascosta"
## Bottino fisso: [[id oggetto, quantità]...].
@export var oggetti: Array = []
## Distanza in metri a cui lo si scopre.
@export var raggio: float = 3.0

var _giocatore: Node3D
var _mucchio: MucchioBottino


func _ready() -> void:
	add_to_group(GRUPPO)
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null and terreno.has_method(&"altezza_in"):
		global_position.y = terreno.altezza_in(global_position)
	_crea_ometto()


func _process(_delta: float) -> void:
	if is_instance_valid(_mucchio) or stato() == PRESO or not Spedizione.in_spedizione():
		return
	if not is_instance_valid(_giocatore):
		_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
		if _giocatore == null:
			return
	var distanza: float = Vector2(_giocatore.global_position.x - global_position.x, _giocatore.global_position.z - global_position.z).length()
	if distanza <= raggio:
		scopri()


func chiave() -> String:
	return "segreto:%s" % id


func stato() -> int:
	return int(GameState.get_flag(chiave(), 0))


## Fa comparire il bottino. La prima volta avvisa il giocatore; se il bottino era rimasto a terra in una
## partita chiusa a metà, torna senza avviso.
func scopri() -> void:
	if stato() == PRESO or is_instance_valid(_mucchio) or oggetti.is_empty():
		return
	var prima_volta: bool = stato() != TROVATO
	GameState.set_flag(chiave(), TROVATO)
	_mucchio = MucchioBottino.crea(get_parent(), global_position + Vector3(0.9, 0.0, 0.5), oggetti, nome, false)
	if _mucchio == null:
		return
	_mucchio.durata = 0.0
	_mucchio.cambiato.connect(_su_presa)
	if not prima_volta:
		return
	var quanti: Vector2i = conta(get_tree())
	Interfaccia.avviso("Segreto trovato", 3.5, "%s · %d di %d in questa zona" % [nome, quanti.x, quanti.y])
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.8, Color(1.0, 0.9, 0.6, 0.9), 16, 3.0)
	Impostazioni.vibra(60)
	print("[gioco] segreto trovato: %s (%d di %d)" % [id, quanti.x, quanti.y])


## Segreti scoperti e segreti in tutto nella scena: (trovati, totale).
static func conta(albero: SceneTree) -> Vector2i:
	var trovati: int = 0
	var totale: int = 0
	for nodo: Node in albero.get_nodes_in_group(GRUPPO):
		var segreto: Segreto = nodo as Segreto
		if segreto == null:
			continue
		totale += 1
		if segreto.stato() >= TROVATO:
			trovati += 1
	return Vector2i(trovati, totale)


func _su_presa() -> void:
	GameState.set_flag(chiave(), PRESO)


func _crea_ometto() -> void:
	for dati: Vector3 in SASSI:
		var sasso: Node3D = SASSO.instantiate() as Node3D
		add_child(sasso)
		sasso.position = Vector3(0.0, dati.x, 0.0)
		sasso.scale = Vector3.ONE * dati.y
		sasso.rotation.y = dati.z
		for figlio: Node in sasso.find_children("*", "GeometryInstance3D", true, false):
			var geometria: GeometryInstance3D = figlio as GeometryInstance3D
			geometria.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			geometria.visibility_range_end = VISTA
			geometria.visibility_range_end_margin = 4.0
			geometria.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
