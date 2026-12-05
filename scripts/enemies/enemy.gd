class_name Enemy
extends Personaggio
## Nemico base: vaga, insegue il giocatore quando è vicino, gli si ferma davanti e mena un colpo
## annunciato da una zona rossa a terra (c'è il tempo di rotolare via), subisce colpi con contraccolpo,
## lascia cadere del bottino e ricompare dopo qualche secondo quando viene sconfitto.
## I nemici specifici sono scene che cambiano modello, armi e parametri (o estendono questo script).

enum Stato { VAGA, INSEGUE, CARICA, ATTACCA, COLPITO, MORTO, RINASCE }

@export var chase_speed: float = 4.0
## Entro questa distanza il nemico si accorge del giocatore.
@export var chase_radius: float = 11.0
## Distanza a cui si ferma davanti al giocatore.
@export var stop_distance: float = 1.7
@export var respawn_time: float = 5.0
@export_group("Attacco")
## Danno del colpo. A 0 il nemico fa solo il gesto.
@export var attack_damage: int = 1
@export var attack_cooldown: float = 1.8
## Secondi di preavviso tra l'inizio del gesto e il colpo: la zona rossa a terra si riempie in questo tempo.
@export var preavviso: float = 0.7
## Il colpo arriva in un cerchio di raggio `raggio_colpo` davanti al nemico, a distanza `distanza_colpo`.
@export var distanza_colpo: float = 1.3
@export var raggio_colpo: float = 1.35
## Secondi dall'inizio dell'animazione d'attacco (a velocità normale) al momento in cui l'arma cala:
## l'animazione viene rallentata in modo che quel momento coincida con la fine del preavviso.
@export var momento_impatto_animazione: float = 0.45
## Dopo essere stato stordito da un colpo, per questi secondi il nemico incassa senza fermarsi:
## così non si può bloccarlo all'infinito e prima o poi attacca.
@export var resistenza_dopo_stordimento: float = 1.4
@export_group("Bottino")
## Tabella di data/bottino/nemici.json. Vuoto = quella col nome della scena (draugr.tscn -> "draugr").
@export var tabella_bottino: StringName
## Se false il nemico non lascia niente (es. i nemici richiamati dal corno).
@export var lascia_bottino: bool = true
## Usati solo se non esiste una tabella per questo nemico: oggetti che può lasciare cadere
## (id dei file in data/items) e probabilità di ciascuno (0..1).
@export var bottino: PackedStringArray = PackedStringArray(["ferro_grezzo", "pozione_cura"])
@export var probabilita_bottino: PackedFloat32Array = PackedFloat32Array([0.7, 0.3])
@export_group("Aspetto")
## Oggetti da mettere in mano (scene .gltf).
@export var arma_destra: PackedScene
@export var arma_sinistra: PackedScene
@export var animazione_attesa: StringName = &"Idle"
@export var animazione_cammino: StringName = &"Walking_A"
@export var animazione_corsa: StringName = &"Running_A"
@export var animazione_attacco: StringName = &"1H_Melee_Attack_Chop"
@export var animazione_colpito: StringName = &"Hit_A"
@export var animazione_morte: StringName = &"Death_A"
## Se c'è, viene riprodotta quando il nemico ricompare.
@export var animazione_rinascita: StringName = &""

## Secondi dopo il colpo prima di tornare a muoversi.
const DURATA_RECUPERO: float = 0.55
const DURATA_STORDIMENTO: float = 0.35
const SCENA_BOTTINO: PackedScene = preload("res://scenes/combattimento/bottino.tscn")

var stato: Stato = Stato.VAGA

var _spawn_position: Vector3
var _wander_dir: Vector3 = Vector3.ZERO
var _wander_left: float = 0.0
var _tempo_stato: float = 0.0
var _pausa_attacco: float = 0.0
var _resistenza: float = 0.0
var _calma: float = 0.0
var _indicatore: MeshInstance3D

@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"enemies")
	super()
	_spawn_position = global_position
	modello.attacca("handslot.r", arma_destra)
	modello.attacca("handslot.l", arma_sinistra)
	# Ognuno parte girato in modo diverso.
	direzione = Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
	modello.rotation.y = atan2(direzione.x, direzione.z)


func _physics_process(delta: float) -> void:
	_tempo_stato += delta
	_pausa_attacco = maxf(_pausa_attacco - delta, 0.0)
	_resistenza = maxf(_resistenza - delta, 0.0)
	_calma = maxf(_calma - delta, 0.0)
	match stato:
		Stato.MORTO, Stato.RINASCE:
			return
		Stato.COLPITO:
			_muovi(Vector3.ZERO, delta)
			if _tempo_stato >= DURATA_STORDIMENTO:
				_cambia_stato(Stato.INSEGUE)
		Stato.CARICA:
			# Fermo e girato dove colpirà: chi è dentro la zona rossa ha il tempo di uscirne.
			_muovi(Vector3.ZERO, delta)
			_aggiorna_indicatore(_tempo_stato / preavviso)
			if _tempo_stato >= preavviso:
				_colpisci_giocatore()
				_togli_indicatore()
				modello.riproduci(animazione_attacco, 0.0, 1.0)
				_cambia_stato(Stato.ATTACCA)
		Stato.ATTACCA:
			_muovi(Vector3.ZERO, delta)
			if _tempo_stato >= DURATA_RECUPERO:
				_cambia_stato(Stato.INSEGUE)
		_:
			_muovi(_pensa(delta), delta)
	_gira(delta)


func _cambia_stato(nuovo: Stato) -> void:
	stato = nuovo
	_tempo_stato = 0.0


## Decide dove andare e ritorna la velocità. Si può ridefinire nei nemici specifici.
func _pensa(delta: float) -> Vector3:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if _calma == 0.0 and giocatore != null and (not giocatore.has_method(&"is_alive") or giocatore.is_alive()):
		var distanza: float = global_position.distance_to(giocatore.global_position)
		if distanza < chase_radius:
			stato = Stato.INSEGUE
			_guarda_verso(giocatore.global_position)
			if distanza <= stop_distance:
				if _pausa_attacco == 0.0:
					_inizia_attacco()
				else:
					modello.riproduci(animazione_attesa, 0.2)
				return Vector3.ZERO
			modello.riproduci(animazione_corsa, 0.15)
			return direzione * chase_speed
	# Vagabonda: a tratti cammina in una direzione casuale, a tratti sta fermo.
	stato = Stato.VAGA
	_wander_left -= delta
	if _wander_left <= 0.0:
		_wander_left = randf_range(1.5, 3.5)
		_wander_dir = Vector3.BACK.rotated(Vector3.UP, randf() * TAU) if randf() < 0.6 else Vector3.ZERO
		# Non allontanarsi troppo dal punto di partenza (e tornarci subito se si è calmato).
		if global_position.distance_to(_spawn_position) > (2.0 if _calma > 0.0 else 6.0):
			_wander_dir = global_position.direction_to(_spawn_position)
			_wander_dir.y = 0.0
	if _wander_dir.length() > 0.1:
		direzione = _wander_dir.normalized()
		modello.riproduci(animazione_cammino, 0.2)
	else:
		modello.riproduci(animazione_attesa, 0.2)
	return _wander_dir * move_speed


## Inizia a caricare il colpo: animazione rallentata, lampo arancione e zona rossa a terra.
func _inizia_attacco() -> void:
	_pausa_attacco = attack_cooldown + preavviso
	_cambia_stato(Stato.CARICA)
	var velocita: float = clampf(momento_impatto_animazione / maxf(preavviso, 0.05), 0.2, 2.0)
	modello.riproduci(animazione_attacco, 0.1, velocita, true)
	modello.lampeggia(Color(1.0, 0.55, 0.1), preavviso * 0.6)
	_togli_indicatore()
	_indicatore = Combattimento.crea_indicatore(raggio_colpo)
	get_parent().add_child(_indicatore)
	_aggiorna_indicatore(0.0)


func _punto_colpo() -> Vector3:
	return global_position + direzione * distanza_colpo


func _aggiorna_indicatore(riempimento: float) -> void:
	if not is_instance_valid(_indicatore):
		return
	var punto: Vector3 = _punto_colpo()
	if is_instance_valid(_terreno):
		punto.y = _terreno.altezza_in(punto)
	_indicatore.global_position = punto + Vector3.UP * 0.06
	Combattimento.avanza_indicatore(_indicatore, riempimento)


func _togli_indicatore() -> void:
	if is_instance_valid(_indicatore):
		_indicatore.queue_free()
	_indicatore = null


func _colpisci_giocatore() -> void:
	if attack_damage <= 0:
		return
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore == null or not giocatore.has_method(&"take_damage"):
		return
	var distanza: Vector3 = giocatore.global_position - _punto_colpo()
	distanza.y = 0.0
	if distanza.length() <= raggio_colpo:
		giocatore.take_damage(attack_damage, global_position)


## Per `secondi` ignora il giocatore e torna verso il suo posto (dopo che il giocatore è tornato in vita).
func calma(secondi: float) -> void:
	_calma = maxf(_calma, secondi)
	if stato == Stato.CARICA:
		_togli_indicatore()
		_cambia_stato(Stato.VAGA)


func take_damage(amount: int, from_position: Vector3, critico: bool = false) -> void:
	if not is_alive():
		return
	print("[gioco] %s colpito, vita %d/%d" % [name, maxi(health.current - amount, 0), health.max_health])
	Effetti.sbuffo(get_parent(), centro(), Color(0.85, 0.95, 1.0), 16 if critico else 10, 5.0 if critico else 4.0)
	super(amount, from_position, critico)


func _dopo_il_colpo(_amount: int, _from_position: Vector3) -> void:
	# Subito dopo uno stordimento incassa senza fermarsi (e senza interrompere il colpo che carica).
	if _resistenza > 0.0:
		return
	_togli_indicatore()
	_resistenza = resistenza_dopo_stordimento
	_cambia_stato(Stato.COLPITO)
	modello.riproduci(animazione_colpito, 0.05, 1.4, true)


func _alla_sconfitta() -> void:
	print("[gioco] %s sconfitto" % name)
	_togli_indicatore()
	_lascia_bottino()
	_cambia_stato(Stato.MORTO)
	collision.set_deferred(&"disabled", true)
	velocity = Vector3.ZERO
	modello.riproduci(animazione_morte, 0.1, 1.0, true)
	# Resta a terra un momento, sprofonda nella neve e più tardi ricompare.
	var tween: Tween = create_tween()
	tween.tween_interval(maxf(modello.durata(animazione_morte), 0.8) + 0.8)
	tween.tween_property(modello, "position:y", -2.2, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(modello.hide)
	tween.tween_interval(respawn_time)
	tween.tween_callback(_respawn)


## Fa cadere a terra gli oggetti vinti: schizzano fuori dal corpo e si raccolgono passandoci vicino.
func _lascia_bottino() -> void:
	if not lascia_bottino:
		return
	# Se c'è una tabella per questo nemico (data/bottino/nemici.json) decide lei, con il rischio della zona.
	var tabella: StringName = tabella_bottino if tabella_bottino != &"" else StringName(scene_file_path.get_file().get_basename())
	if TabelleBottino.esiste(tabella):
		for voce: Array in Spedizione.bottino_nemico(tabella):
			_fai_cadere(ItemDatabase.get_item(StringName(voce[0])), int(voce[1]))
		return
	for i: int in bottino.size():
		var probabilita: float = probabilita_bottino[i] if i < probabilita_bottino.size() else 0.5
		if randf() >= probabilita or not ItemDatabase.has_item(StringName(bottino[i])):
			continue
		_fai_cadere(ItemDatabase.get_item(StringName(bottino[i])), 1)


func _fai_cadere(oggetto_dato: ItemData, quantita: int) -> void:
	if oggetto_dato == null:
		return
	var oggetto: Bottino = SCENA_BOTTINO.instantiate() as Bottino
	oggetto.item = oggetto_dato
	oggetto.amount = quantita
	get_parent().add_child(oggetto)
	oggetto.lancia(global_position + Vector3.UP * 0.8, Vector3.BACK.rotated(Vector3.UP, randf() * TAU))


func _respawn() -> void:
	global_position = _spawn_position
	_spinta = Vector3.ZERO
	_appoggia()
	health.reset()
	collision.set_deferred(&"disabled", false)
	modello.show()
	_cambia_stato(Stato.RINASCE)
	var attesa: float = 0.5
	if modello.ha_animazione(animazione_rinascita):
		modello.position.y = 0.0
		modello.riproduci(animazione_rinascita, 0.0, 1.0, true)
		attesa = modello.durata(animazione_rinascita)
	else:
		modello.riproduci(animazione_attesa, 0.0)
		create_tween().tween_property(modello, "position:y", 0.0, attesa)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.2, Color(1, 1, 1, 0.9), 14, 3.0)
	get_tree().create_timer(attesa, false).timeout.connect(func() -> void:
		if stato == Stato.RINASCE:
			_cambia_stato(Stato.VAGA))
