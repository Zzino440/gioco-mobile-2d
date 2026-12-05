class_name PuntoEstrazione
extends Interagibile
## Uscita della zona: qui si suona il corno per chiamare la barca. Il suono attira un'ultima ondata
## di nemici e bisogna resistere `durata_resistenza` secondi restando vicino. Poi si torna all'accampamento
## con tutto il bottino. Allontanandosi troppo a lungo l'estrazione si interrompe e il corno va risuonato.

@export var durata_resistenza: float = 12.0
## Distanza entro cui restare perché il tempo scorra.
@export var raggio_resistenza: float = 8.0
## Secondi che si possono passare fuori dal raggio prima che l'estrazione si interrompa.
@export var tolleranza_fuori: float = 3.0
@export_group("Ondata")
@export var scena_nemico: PackedScene
@export_range(0, 8) var nemici_ondata: int = 3
## Distanza a cui compaiono i nemici richiamati dal corno.
@export var distanza_ondata: float = 11.0

var _giocatore: Node3D
var _rimasti: float = 0.0
var _fuori: float = 0.0
var _ondata: Array[Node3D] = []
var _segnali: Array[MeshInstance3D] = []


func _ready() -> void:
	testo_interazione = "Suona il corno"
	super()
	_crea_cerchio()
	Spedizione.fase_cambiata.connect(_su_fase_cambiata)
	_su_fase_cambiata(Spedizione.fase)


func interagisci(giocatore: Node3D) -> void:
	if Spedizione.fase != Spedizione.Fase.IN_SPEDIZIONE:
		return
	_giocatore = giocatore
	Spedizione.suona_corno()
	_rimasti = durata_resistenza
	_fuori = 0.0
	_chiama_ondata()
	Combattimento.scritta(get_parent(), global_position + Vector3.UP * 3.0, "Il corno risuona nella valle!", Color(1.0, 0.9, 0.6), true)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 1.5, Color(1.0, 0.9, 0.6, 0.9), 24, 5.0)
	Impostazioni.vibra(120)


func _process(delta: float) -> void:
	if Spedizione.fase != Spedizione.Fase.ESTRAZIONE or not is_instance_valid(_giocatore):
		return
	var distanza: float = Vector2(_giocatore.global_position.x - global_position.x, _giocatore.global_position.z - global_position.z).length()
	var dentro: bool = distanza <= raggio_resistenza
	if dentro:
		_fuori = 0.0
		_rimasti -= delta
	else:
		_fuori += delta
		if _fuori > tolleranza_fuori:
			Spedizione.interrompi_estrazione()
			return
	Spedizione.segnala_estrazione(maxf(_rimasti, 0.0), durata_resistenza, dentro)
	if _rimasti <= 0.0:
		Spedizione.completa_estrazione()


func _su_fase_cambiata(fase: Spedizione.Fase) -> void:
	attivo = fase == Spedizione.Fase.IN_SPEDIZIONE
	var in_corso: bool = fase == Spedizione.Fase.ESTRAZIONE and is_instance_valid(_giocatore)
	for segnale: MeshInstance3D in _segnali:
		segnale.visible = in_corso
	if not in_corso:
		_giocatore = null
		_congeda_ondata()


## I nemici richiamati dal corno compaiono tutto attorno e puntano dritti al giocatore.
func _chiama_ondata() -> void:
	if scena_nemico == null:
		return
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	var partenza: float = randf() * TAU
	for i: int in nemici_ondata:
		var angolo: float = partenza + TAU * i / maxi(nemici_ondata, 1)
		var punto: Vector3 = global_position + Vector3(sin(angolo), 0.0, cos(angolo)) * distanza_ondata
		if terreno != null and terreno.has_method(&"limita"):
			punto = terreno.limita(punto)
		var nemico: Node3D = scena_nemico.instantiate() as Node3D
		# Inseguono da lontano, non ricompaiono e non lasciano bottino: il premio è tornare a casa.
		nemico.set(&"chase_radius", distanza_ondata * 4.0)
		nemico.set(&"respawn_time", 100000.0)
		nemico.set(&"lascia_bottino", false)
		# Campi dell'IA dei nemici (se ci sono): non ricompare e non rinuncia all'inseguimento.
		nemico.set(&"ricompare", false)
		nemico.set(&"raggio_perdita", distanza_ondata * 6.0)
		nemico.set(&"raggio_guinzaglio", distanza_ondata * 6.0)
		nemico.position = get_parent().to_local(punto) if get_parent() is Node3D else punto
		get_parent().add_child(nemico)
		_ondata.append(nemico)
		Effetti.sbuffo(get_parent(), punto + Vector3.UP * 0.4, Color(0.7, 0.85, 1.0, 0.9), 14, 3.0)
	print("[gioco] ondata del corno: %d nemici" % _ondata.size())


func _congeda_ondata() -> void:
	for nemico: Node3D in _ondata:
		if is_instance_valid(nemico):
			Effetti.sbuffo(get_parent(), nemico.global_position + Vector3.UP * 0.8, Color(0.7, 0.85, 1.0, 0.9), 12, 3.0)
			# La zona rossa del colpo che stava caricando è un nodo a parte: va tolta con lui.
			if nemico.has_method(&"_togli_indicatore"):
				nemico.call(&"_togli_indicatore")
			nemico.queue_free()
	_ondata.clear()


## Piccole luci a terra che mostrano fin dove ci si può allontanare durante l'estrazione.
func _crea_cerchio() -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.2
	mesh.height = 0.4
	mesh.radial_segments = 8
	mesh.rings = 4
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.albedo_color = Color(1.0, 0.85, 0.45)
	mesh.material = materiale
	var terreno: Node = get_tree().get_first_node_in_group(&"terreno")
	for i: int in 28:
		var angolo: float = TAU * i / 28.0
		var segnale: MeshInstance3D = MeshInstance3D.new()
		segnale.mesh = mesh
		segnale.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		segnale.visible = false
		add_child(segnale)
		var punto: Vector3 = global_position + Vector3(sin(angolo), 0.0, cos(angolo)) * raggio_resistenza
		if terreno != null and terreno.has_method(&"altezza_in"):
			punto.y = terreno.altezza_in(punto)
		segnale.global_position = punto + Vector3.UP * 0.2
		_segnali.append(segnale)
