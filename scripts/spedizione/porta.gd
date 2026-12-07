class_name Porta
extends Interagibile
## Collegamento tra due scene della stessa zona: l'ingresso di un sotto-dungeon (cripta, grotta, miniera) e la
## sua uscita. Interagendo si carica `scena` e si compare accanto alla porta di nome `arrivo` di quella scena.
## La spedizione non si interrompe: il sotto-dungeon usa una `SpedizioneZona` con la stessa `zona` di fuori,
## quindi zaino, bottino, contenitori aperti e rischio restano quelli. Vedi docs/spedizione.md ("Porte").

const GRUPPO_PORTE: StringName = &"porte"

## true = le porte non portano da nessuna parte (prove e bot che tengono la scena come figlia).
static var chiuse: bool = false

## Scena di destinazione (res://scenes/zone/...).
@export_file("*.tscn") var scena: String = ""
## Nome del nodo Porta accanto a cui si arriva nella scena di destinazione.
@export var arrivo: StringName = &""
## Dove compare chi arriva da questa porta, rispetto alla porta.
@export var scarto_arrivo: Vector3 = Vector3(0, 0, 1.8)
@export var colore: Color = Color(0.5, 0.85, 1.0)


func _ready() -> void:
	add_to_group(GRUPPO_PORTE)
	super()
	_crea_modello()
	if Mondo.porta_arrivo == StringName(name):
		Mondo.porta_arrivo = &""
		_accogli.call_deferred()


func interagisci(_giocatore: Node3D) -> void:
	if chiuse or scena.is_empty() or not ResourceLoader.exists(scena):
		return
	# Durante il corno non si scappa da una porta: prima si finisce o si interrompe l'estrazione.
	if Spedizione.fase == Spedizione.Fase.ESTRAZIONE:
		return
	print("[gioco] porta: %s -> %s" % [name, scena])
	Impostazioni.vibra(30)
	Mondo.passa_porta(scena, arrivo)


func _accogli() -> void:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore == null:
		return
	var punto: Vector3 = global_position + global_transform.basis * scarto_arrivo
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	if terreno != null and terreno.has_method(&"altezza_in"):
		punto.y = terreno.altezza_in(punto)
	giocatore.global_position = punto
	var camera: Variant = giocatore.get(&"camera")
	if camera != null and (camera as Object).has_method(&"riallinea"):
		(camera as Object).call(&"riallinea")
	print("[gioco] arrivo dalla porta: %s" % name)


## Due stipiti di pietra, un architrave e il vano scuro con un filo di luce: una mesh sola.
func _crea_modello() -> void:
	var pietra: StandardMaterial3D = StandardMaterial3D.new()
	pietra.albedo_color = Color(0.4, 0.41, 0.46)
	pietra.roughness = 0.95
	var buio: StandardMaterial3D = StandardMaterial3D.new()
	buio.albedo_color = Color(0.03, 0.03, 0.05)
	buio.emission_enabled = true
	buio.emission = colore
	buio.emission_energy_multiplier = 0.25
	for dati: Array in [
			[Vector3(0.5, 2.4, 0.6), Vector3(-0.95, 1.2, 0), pietra], [Vector3(0.5, 2.4, 0.6), Vector3(0.95, 1.2, 0), pietra],
			[Vector3(2.8, 0.5, 0.7), Vector3(0, 2.6, 0), pietra], [Vector3(1.4, 2.3, 0.3), Vector3(0, 1.15, -0.1), buio]]:
		var scatola: BoxMesh = BoxMesh.new()
		scatola.size = dati[0]
		scatola.material = dati[2]
		var pezzo: MeshInstance3D = MeshInstance3D.new()
		pezzo.mesh = scatola
		pezzo.position = dati[1]
		pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pezzo)
