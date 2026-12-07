class_name Enemy
extends Personaggio
## Nemico base, a stati (`Stato`):
## - VAGA: gironzola attorno al suo posto (il punto in cui sta nella scena);
## - ALLERTA: ha visto il giocatore, si ferma un attimo con un "!" sopra la testa e avvisa i compagni vicini;
## - INSEGUE: va verso il giocatore aggirando gli ostacoli (mappa di `NavigazioneNemici`) e scansando
##   gli altri nemici; più nemici si dispongono attorno al giocatore invece di mettersi in fila;
## - CARICA / ATTACCA: colpo annunciato da una zona rossa a terra (c'è il tempo di rotolare via);
## - RITORNA: se il giocatore scappa o il nemico si allontana troppo dal suo posto, ci torna recuperando vita;
## - MORTO: lascia bottino e resta giù. Ricompare molto più tardi (dati della zona, "nemici"),
##   insieme al suo gruppo, solo con il giocatore lontano e fuori dall'inquadratura.
## I nemici specifici sono scene che cambiano modello, animazioni e parametri (o estendono questo script).

## Secondi tra un annuncio e l'altro dello stesso mini-boss (se lo si perde e lo si ritrova subito non si ripete).
const PAUSA_ANNUNCIO: float = 45.0

enum Stato { VAGA, ALLERTA, INSEGUE, CARICA, ATTACCA, COLPITO, RITORNA, MORTO, RINASCE }

@export var chase_speed: float = 4.0
## Entro questa distanza il nemico si accorge del giocatore.
@export var chase_radius: float = 9.0
## Oltre questa distanza dal giocatore smette di inseguirlo (dopo qualche secondo).
@export var raggio_perdita: float = 15.0
## Oltre questa distanza dal suo posto rinuncia e torna indietro.
@export var raggio_guinzaglio: float = 20.0
## Distanza a cui si ferma davanti al giocatore.
@export var stop_distance: float = 1.7
## Secondi prima di ricomparire dopo la sconfitta, se la zona non dice altro (data/zone/*.json, "nemici").
@export var respawn_time: float = 300.0
## Secondi da morto prima che una nuova partenza dall'accampamento lo possa far ricomparire.
@export var attesa_ripopolamento: float = 120.0
## Se false non ricompare mai (es. i nemici dell'ondata del corno) e non viene ripopolato a una nuova spedizione.
@export var ricompare: bool = true
## Solo per i mini-boss ("boss": true nei dati): riga sotto il nome nel banner quando si accorge del giocatore
## e quando cade. Vuoto = testo generico.
@export var annuncio: String = ""
@export var annuncio_sconfitta: String = ""
## Per ricomparire il giocatore deve essere almeno a questa distanza (e il punto fuori dall'inquadratura).
@export var distanza_minima_ricomparsa: float = 25.0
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
## Tiratore: più di 0 = si ferma a questa distanza e scaglia `proiettile` invece di colpire da vicino.
@export var gittata: float = 0.0
## La scena di quello che scaglia (una Freccia): parte dritta verso dove il giocatore è al momento del tiro.
@export var proiettile: PackedScene
@export var velocita_proiettile: float = 13.0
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
## Oggetti da mettere in mano (scene .gltf o le armi di `assets/models/armi/`), agganciati alle ossa hand_r / hand_l.
@export var arma_destra: PackedScene
@export var arma_sinistra: PackedScene
@export var animazione_attesa: StringName = &"Idle"
@export var animazione_cammino: StringName = &"Walking_A"
@export var animazione_corsa: StringName = &"Running_A"
@export var animazione_attacco: StringName = &"1H_Melee_Attack_Chop"
@export var animazione_colpito: StringName = &"Hit_A"
@export var animazione_morte: StringName = &"Death_A"
## Se c'è, viene riprodotta quando il nemico si accorge del giocatore.
@export var animazione_allerta: StringName = &""
## Se c'è, viene riprodotta quando il nemico ricompare.
@export var animazione_rinascita: StringName = &""
## Solo tiratori: animazione tenuta durante il preavviso (mira con l'arco); vuota = quella d'attacco rallentata.
@export var animazione_mira: StringName = &""

## Secondi dopo il colpo prima di tornare a muoversi.
const DURATA_RECUPERO: float = 0.55
const DURATA_STORDIMENTO: float = 0.35
const DURATA_ALLERTA: float = 0.55
## Secondi senza vedere il giocatore (oltre `raggio_perdita`) prima di rinunciare.
const PAZIENZA: float = 3.0
## Nemici che partono entro questa distanza l'uno dall'altro sono un gruppo: si avvisano e ricompaiono insieme.
const RAGGIO_GRUPPO: float = 8.0
## Oltre questa distanza dal giocatore un nemico tranquillo "dorme": niente animazioni, pensa di rado.
const DISTANZA_SONNO: float = 38.0
## Ogni quanto si ricalcola il percorso mentre si insegue.
const OGNI_PERCORSO: float = 0.4

var stato: Stato = Stato.VAGA

var _spawn_position: Vector3
var _meta_vaga: Vector3
var _attesa_vaga: float = 0.0
var _tempo_stato: float = 0.0
var _pausa_attacco: float = 0.0
var _resistenza: float = 0.0
## Quanto dura lo stato COLPITO in corso (un colpo forte: DURATA_STORDIMENTO; un urlo: di più).
var _durata_colpito: float = DURATA_STORDIMENTO
var _calma: float = 0.0
var _senza_bersaglio: float = 0.0
var _indicatore: MeshInstance3D
var _ultimo_colpo_forte: bool = false
var _navigazione: NavigazioneNemici
var _agente: RID
var _percorso: PackedVector2Array = PackedVector2Array()
var _passo_percorso: int = 0
var _meta_percorso: Vector3 = Vector3.INF
var _tra_percorsi: float = 0.0
var _velocita_sicura: Vector3 = Vector3.ZERO
var _velocita_voluta: Vector3 = Vector3.ZERO
var _morto_da: float = 0.0
var _ultimo_annuncio: float = -1.0
var _controllo_ricomparsa: float = 0.0
var _addormentato: bool = false
var _tra_risvegli: float = 0.0
## Angolo attorno al giocatore a cui questo nemico cerca di stare (per non mettersi in fila).
var _angolo_accerchiamento: float = 0.0

@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"enemies")
	super()
	_applica_bilanciamento()
	_spawn_position = global_position
	_meta_vaga = global_position
	_angolo_accerchiamento = randf_range(-PI, PI)
	_tra_percorsi = randf() * OGNI_PERCORSO
	modello.attacca("hand_r", arma_destra)
	modello.attacca("hand_l", arma_sinistra)
	# Ognuno parte girato in modo diverso.
	direzione = Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
	modello.rotation.y = atan2(direzione.x, direzione.z)
	var spedizione: Node = get_node_or_null(^"/root/Spedizione")
	if spedizione != null and spedizione.has_signal(&"partita"):
		spedizione.connect(&"partita", func(_zona: StringName) -> void: ripopola())
	_collega_navigazione.call_deferred()
	# Sconfitto da poco e la scena è stata ricaricata (porta di un sotto-dungeon, viaggio): non c'è.
	if ricompare and Spedizione.nemico_a_terra(_chiave_a_terra(), attesa_ripopolamento):
		queue_free()


## Tipo del nemico nei file dati (bilanciamento e bottino): `tabella_bottino` se impostata, altrimenti il nome della scena.
func tipo() -> StringName:
	return tabella_bottino if tabella_bottino != &"" else StringName(scene_file_path.get_file().get_basename())


## Vita, danno e tempi arrivano da data/bilanciamento/personaggi.json e crescono con il rischio della zona.
func _applica_bilanciamento() -> void:
	var valori: Dictionary = Bilanciamento.nemico(tipo())
	if valori.is_empty():
		return
	var spedizione: Node = get_node_or_null(^"/root/Spedizione")
	var rischio: int = int(spedizione.call(&"rischio_zona")) if spedizione != null and spedizione.has_method(&"rischio_zona") else 1
	Bilanciamento.applica(self, valori, rischio)


func _exit_tree() -> void:
	if _agente.is_valid():
		NavigationServer2D.free_rid(_agente)
		_agente = RID()


func _collega_navigazione() -> void:
	_navigazione = get_tree().get_first_node_in_group(NavigazioneNemici.GRUPPO) as NavigazioneNemici
	_leggi_regole_zona()
	if _navigazione != null:
		_agente = _navigazione.crea_agente(0.55, chase_speed, _su_velocita_sicura)
		NavigationServer2D.agent_set_position(_agente, Vector2(global_position.x, global_position.z))


## Valori della zona (data/zone/<zona>.json, chiave "nemici"), dal nodo NavigazioneNemici della scena.
func _leggi_regole_zona() -> void:
	if _navigazione == null:
		return
	var nemici: Dictionary = _navigazione.regole_nemici
	respawn_time = float(nemici.get("ricomparsa_secondi", respawn_time))
	distanza_minima_ricomparsa = float(nemici.get("distanza_minima", distanza_minima_ricomparsa))


## Il giocatore al sicuro nell'accampamento non si insegue. Non vale per i nemici che non ricompaiono
## (le ondate del corno), che seguono le loro regole.
func _al_sicuro(punto: Vector3, margine: float = 0.0) -> bool:
	return ricompare and _navigazione != null and _navigazione.in_zona_sicura(punto, margine)


func _physics_process(delta: float) -> void:
	_tempo_stato += delta
	_pausa_attacco = maxf(_pausa_attacco - delta, 0.0)
	_resistenza = maxf(_resistenza - delta, 0.0)
	_calma = maxf(_calma - delta, 0.0)
	_velocita_voluta = Vector3.ZERO
	match stato:
		Stato.MORTO:
			_aspetta_ricomparsa(delta)
			return
		Stato.RINASCE:
			return
		Stato.VAGA:
			if _dorme(delta):
				return
			_vaga(delta)
		Stato.ALLERTA:
			_muovi(Vector3.ZERO, delta)
			var bersaglio: Node3D = _giocatore_vivo()
			if bersaglio != null:
				_guarda_verso(bersaglio.global_position)
			if _tempo_stato >= DURATA_ALLERTA:
				_cambia_stato(Stato.INSEGUE)
		Stato.INSEGUE:
			_insegui(delta)
		Stato.RITORNA:
			_ritorna(delta)
		Stato.COLPITO:
			_muovi(Vector3.ZERO, delta)
			if _tempo_stato >= _durata_colpito:
				_cambia_stato(Stato.INSEGUE)
		Stato.CARICA:
			# Fermo e girato dove colpirà: chi è dentro la zona rossa ha il tempo di uscirne.
			_muovi(Vector3.ZERO, delta)
			if gittata > 0.0 and _giocatore_vivo() != null:
				_guarda_verso(_giocatore_vivo().global_position) # chi tira segue il bersaglio fino allo scocco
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
	if _agente.is_valid():
		NavigationServer2D.agent_set_position(_agente, Vector2(global_position.x, global_position.z))
		NavigationServer2D.agent_set_velocity(_agente, Vector2(_velocita_voluta.x, _velocita_voluta.z))
	_gira(delta)


func _cambia_stato(nuovo: Stato) -> void:
	stato = nuovo
	_tempo_stato = 0.0
	_percorso = PackedVector2Array()
	_meta_percorso = Vector3.INF


func _giocatore_vivo() -> Node3D:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore == null or (giocatore.has_method(&"is_alive") and not giocatore.is_alive()):
		return null
	return giocatore


# ---------------------------------------------------------------- comportamento

## Lontano dal giocatore il nemico tranquillo non anima e non pensa: si risveglia ogni mezzo secondo per controllare.
func _dorme(delta: float) -> bool:
	_tra_risvegli -= delta
	if _addormentato and _tra_risvegli > 0.0:
		return true
	_tra_risvegli = 0.5
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var lontano: bool = giocatore != null and global_position.distance_to(giocatore.global_position) > DISTANZA_SONNO
	if lontano != _addormentato:
		_addormentato = lontano
		modello.process_mode = Node.PROCESS_MODE_DISABLED if lontano else Node.PROCESS_MODE_INHERIT
	return _addormentato


func _vaga(delta: float) -> void:
	var giocatore: Node3D = _giocatore_vivo()
	if _calma == 0.0 and giocatore != null and global_position.distance_to(giocatore.global_position) < chase_radius and not _al_sicuro(giocatore.global_position, 1.0):
		allerta(true)
		_muovi(Vector3.ZERO, delta)
		return
	# A tratti cammina verso un punto vicino al suo posto, a tratti sta fermo a guardarsi intorno.
	var verso_meta: Vector3 = _meta_vaga - global_position
	verso_meta.y = 0.0
	if verso_meta.length() < 0.4:
		_attesa_vaga -= delta
		modello.riproduci(animazione_attesa, 0.2)
		_muovi(Vector3.ZERO, delta)
		if _attesa_vaga <= 0.0:
			_attesa_vaga = randf_range(2.0, 5.0)
			var vicino: Vector3 = _spawn_position + Vector3.BACK.rotated(Vector3.UP, randf() * TAU) * randf_range(1.5, 5.0)
			_meta_vaga = _navigazione.punto_valido(vicino) if _navigazione != null else vicino
		return
	modello.riproduci(animazione_cammino, 0.2)
	_cammina_verso(_meta_vaga, move_speed, delta)
	# Bloccato da qualcosa per troppo tempo: si sceglie un'altra meta.
	if _tempo_stato > 8.0:
		_meta_vaga = global_position
		_tempo_stato = 0.0


## Si accorge del giocatore. Con `avvisa` passa la voce ai compagni del suo gruppo.
func allerta(avvisa: bool = false) -> void:
	if stato != Stato.VAGA or _calma > 0.0:
		return
	_cambia_stato(Stato.ALLERTA)
	_annuncia_boss(false)
	_senza_bersaglio = 0.0
	modello.process_mode = Node.PROCESS_MODE_INHERIT
	_addormentato = false
	if modello.ha_animazione(animazione_allerta):
		modello.riproduci(animazione_allerta, 0.1, 1.0, true)
	else:
		modello.riproduci(animazione_attesa, 0.1)
	Combattimento.scritta(get_parent(), global_position + Vector3.UP * 2.4, "!", Color(1.0, 0.45, 0.2), true)
	if avvisa:
		for altro: Node in get_tree().get_nodes_in_group(&"enemies"):
			if altro != self and altro is Enemy and (altro as Enemy)._spawn_position.distance_to(_spawn_position) < RAGGIO_GRUPPO:
				(altro as Enemy).allerta(false)


func _insegui(delta: float) -> void:
	var giocatore: Node3D = _giocatore_vivo()
	if giocatore == null or _calma > 0.0:
		_cambia_stato(Stato.RITORNA)
		return
	var distanza: float = global_position.distance_to(giocatore.global_position)
	# Perde il giocatore se scappa lontano o se il nemico si è allontanato troppo da casa.
	# Nell'accampamento il giocatore è al sicuro: chi lo insegue si ferma al limite e dopo un attimo se ne va.
	var lontano: bool = distanza > raggio_perdita
	if _al_sicuro(giocatore.global_position, 0.5):
		_senza_bersaglio = PAZIENZA + 1.0
	else:
		_senza_bersaglio = _senza_bersaglio + delta if lontano else 0.0
	if _senza_bersaglio > PAZIENZA or _al_sicuro(global_position) or global_position.distance_to(_spawn_position) > raggio_guinzaglio:
		_cambia_stato(Stato.RITORNA)
		return
	if distanza <= (gittata if gittata > 0.0 else stop_distance + 0.25):
		_guarda_verso(giocatore.global_position)
		_muovi(Vector3.ZERO, delta)
		if _pausa_attacco == 0.0:
			_inizia_attacco()
		else:
			modello.riproduci(animazione_attesa, 0.2)
		return
	# Accerchiamento leggero: ognuno punta a un posto diverso attorno al giocatore.
	var posto: Vector3 = giocatore.global_position
	if distanza < 5.0:
		var da_giocatore: Vector3 = global_position - giocatore.global_position
		da_giocatore.y = 0.0
		var angolo: float = atan2(da_giocatore.x, da_giocatore.z)
		angolo = lerp_angle(angolo, _angolo_posto(giocatore), 0.5)
		posto = giocatore.global_position + Vector3(sin(angolo), 0.0, cos(angolo)) * stop_distance
	modello.riproduci(animazione_corsa, 0.15)
	_cammina_verso(posto, chase_speed, delta)


## Angolo attorno al giocatore assegnato a questo nemico: i nemici che inseguono si dividono il cerchio.
func _angolo_posto(giocatore: Node3D) -> float:
	var inseguitori: Array[Enemy] = []
	for altro: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = altro as Enemy
		if e != null and e.stato in [Stato.INSEGUE, Stato.CARICA, Stato.ATTACCA, Stato.COLPITO]:
			inseguitori.append(e)
	if inseguitori.size() <= 1:
		var da_giocatore: Vector3 = global_position - giocatore.global_position
		return atan2(da_giocatore.x, da_giocatore.z)
	inseguitori.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.get_instance_id() < b.get_instance_id())
	var indice: int = inseguitori.find(self)
	var base: float = inseguitori[0]._angolo_accerchiamento
	return base + TAU * indice / inseguitori.size()


func _ritorna(delta: float) -> void:
	# Tornando a casa recupera le forze: chi scappa non trova il nemico mezzo morto ad aspettarlo.
	if health.current < health.max_health and int(_tempo_stato * 2.0) != int((_tempo_stato - delta) * 2.0):
		health.heal(maxi(health.max_health / 10, 1))
	var verso_casa: Vector3 = _spawn_position - global_position
	verso_casa.y = 0.0
	if verso_casa.length() < 1.0 or _tempo_stato > 15.0:
		health.reset()
		_meta_vaga = global_position
		_attesa_vaga = randf_range(1.0, 3.0)
		_cambia_stato(Stato.VAGA)
		return
	# Mentre torna non si fa distrarre, a meno che il giocatore non gli arrivi addosso.
	var giocatore: Node3D = _giocatore_vivo()
	if _calma == 0.0 and _tempo_stato > 1.5 and giocatore != null and global_position.distance_to(giocatore.global_position) < stop_distance + 1.0 and not _al_sicuro(giocatore.global_position, 0.5):
		_cambia_stato(Stato.INSEGUE)
		return
	modello.riproduci(animazione_cammino if _calma > 0.0 else animazione_corsa, 0.2)
	_cammina_verso(_spawn_position, move_speed * 1.6 if _calma > 0.0 else chase_speed * 0.8, delta)


## Cammina verso `meta` seguendo il percorso della mappa dei nemici e scansando gli altri.
func _cammina_verso(meta: Vector3, velocita: float, delta: float) -> void:
	var prossimo: Vector3 = meta
	if _navigazione != null and _navigazione.is_pronta():
		_tra_percorsi -= delta
		if _tra_percorsi <= 0.0 or _percorso.is_empty() or meta.distance_to(_meta_percorso) > 1.0:
			_tra_percorsi = OGNI_PERCORSO
			_meta_percorso = meta
			_percorso = _navigazione.percorso(global_position, meta)
			_passo_percorso = 0
		var qui: Vector2 = Vector2(global_position.x, global_position.z)
		while _passo_percorso < _percorso.size() - 1 and qui.distance_to(_percorso[_passo_percorso]) < 0.5:
			_passo_percorso += 1
		if _passo_percorso < _percorso.size():
			prossimo = Vector3(_percorso[_passo_percorso].x, 0.0, _percorso[_passo_percorso].y)
	var verso: Vector3 = prossimo - global_position
	verso.y = 0.0
	if verso.length() < 0.05:
		_muovi(Vector3.ZERO, delta)
		return
	direzione = verso.normalized()
	_velocita_voluta = direzione * velocita
	# La velocità "sicura" arriva dallo scansarsi tra nemici; senza mappa si usa quella voluta.
	var passo: Vector3 = _velocita_voluta
	if _agente.is_valid() and _velocita_sicura.length() > 0.01:
		passo = _velocita_sicura
	_muovi(passo, delta)


func _su_velocita_sicura(velocita: Vector2) -> void:
	_velocita_sicura = Vector3(velocita.x, 0.0, velocita.y)


## Inizia a caricare il colpo: animazione rallentata, lampo arancione e zona rossa a terra.
func _inizia_attacco() -> void:
	_pausa_attacco = attack_cooldown + preavviso
	_cambia_stato(Stato.CARICA)
	var velocita: float = clampf(momento_impatto_animazione / maxf(preavviso, 0.05), 0.2, 2.0)
	if modello.ha_animazione(animazione_mira):
		modello.riproduci(animazione_mira, 0.15)
	else:
		modello.riproduci(animazione_attacco, 0.1, velocita, true)
	modello.lampeggia(Color(1.0, 0.55, 0.1), preavviso * 0.6)
	_togli_indicatore()
	if gittata > 0.0:
		return # chi tira non segna il terreno: l'avviso è il lampo mentre tende l'arco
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
	if gittata > 0.0:
		_scaglia(giocatore)
		return
	var distanza: Vector3 = giocatore.global_position - _punto_colpo()
	distanza.y = 0.0
	if distanza.length() <= raggio_colpo:
		giocatore.take_damage(attack_damage, global_position)


## Il tiro parte dritto verso dove il giocatore è adesso: spostarsi di lato o rotolare lo evita.
func _scaglia(giocatore: Node3D) -> void:
	if proiettile == null:
		return
	var freccia: Node3D = proiettile.instantiate() as Node3D
	var verso: Vector3 = giocatore.global_position - global_position
	verso.y = 0.0
	if verso.length() < 0.01:
		verso = direzione
	get_parent().add_child(freccia)
	freccia.global_position = global_position + Vector3.UP * 1.2 + direzione * 0.5
	if freccia.has_method(&"scocca"):
		freccia.call(&"scocca", verso.normalized(), velocita_proiettile, attack_damage, gittata * 1.8, global_position)


## Per `secondi` ignora il giocatore e torna verso il suo posto (dopo che il giocatore è tornato in vita).
func calma(secondi: float) -> void:
	_calma = maxf(_calma, secondi)
	if stato in [Stato.ALLERTA, Stato.INSEGUE, Stato.CARICA, Stato.ATTACCA, Stato.COLPITO]:
		_togli_indicatore()
		_cambia_stato(Stato.RITORNA)


func take_damage(amount: int, from_position: Vector3, critico: bool = false) -> void:
	if not is_alive():
		return
	print("[gioco] %s colpito, vita %d/%d" % [name, maxi(health.current - amount, 0), health.max_health])
	Effetti.sbuffo(get_parent(), centro(), Color(0.85, 0.95, 1.0), 16 if critico else 10, 5.0 if critico else 4.0)
	# Le scintille partono dal lato colpito, un po' più in basso del numero del danno che le coprirebbe.
	var verso_colpo: Vector3 = (from_position - global_position) * Vector3(1, 0, 1)
	Effetti.scintille(get_parent(), centro() + verso_colpo.normalized() * 0.45 + Vector3.DOWN * 0.35, critico)
	_ultimo_colpo_forte = critico
	super(amount, from_position, critico)


func _dopo_il_colpo(_amount: int, _from_position: Vector3) -> void:
	# Chi viene colpito da lontano o alle spalle si accorge subito del giocatore (e avvisa i compagni).
	if stato == Stato.VAGA:
		_calma = 0.0
		allerta(true)
	# Mentre carica, solo un colpo pesante o critico lo interrompe: picchiare a raffica non basta,
	# bisogna schivare o colpire forte. Subito dopo uno stordimento incassa senza fermarsi.
	if (stato == Stato.CARICA and not _ultimo_colpo_forte) or _resistenza > 0.0:
		return
	_togli_indicatore()
	_resistenza = resistenza_dopo_stordimento
	_durata_colpito = DURATA_STORDIMENTO
	_cambia_stato(Stato.COLPITO)
	modello.riproduci(animazione_colpito, 0.05, 1.4, true)


## Stordisce senza fare danno (urlo di guerra): il nemico perde la carica e resta fermo per `secondi`
## (i mini-boss per `secondi_boss`), poi torna a inseguire. Ritorna false se non ha avuto effetto.
func stordisci(secondi: float, secondi_boss: float = -1.0) -> bool:
	if not is_alive() or stato == Stato.MORTO or stato == Stato.RINASCE:
		return false
	var durata: float = secondi
	if secondi_boss >= 0.0 and bool(Bilanciamento.nemico(tipo()).get("boss", false)):
		durata = secondi_boss
	if durata <= 0.0:
		return false
	_togli_indicatore()
	_calma = 0.0
	_resistenza = durata + resistenza_dopo_stordimento
	_durata_colpito = durata
	_cambia_stato(Stato.COLPITO)
	modello.riproduci(animazione_colpito, 0.05, 1.0, true)
	Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.2, "Stordito", Color(1.0, 0.85, 0.45))
	return true


## I mini-boss ("boss": true nei dati) si annunciano con un banner quando si accorgono del giocatore
## (non più di una volta ogni PAUSA_ANNUNCIO secondi) e quando cadono.
func _annuncia_boss(sconfitto: bool) -> void:
	var valori: Dictionary = Bilanciamento.nemico(tipo())
	if not bool(valori.get("boss", false)):
		return
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia == null or not interfaccia.has_method(&"avviso"):
		return
	var nome_boss: String = TabelleBottino.nome(tipo())
	if sconfitto:
		interfaccia.call(&"avviso", "%s sconfitto" % nome_boss, 3.5, annuncio_sconfitta if not annuncio_sconfitta.is_empty() else "Fruga i suoi resti")
		return
	var adesso: float = Time.get_ticks_msec() / 1000.0
	if _ultimo_annuncio >= 0.0 and adesso - _ultimo_annuncio < PAUSA_ANNUNCIO:
		return
	_ultimo_annuncio = adesso
	interfaccia.call(&"avviso", nome_boss, 3.0, annuncio if not annuncio.is_empty() else "Si è accorto di te")
	Impostazioni.vibra(80)
	print("[gioco] annuncio del boss: %s" % tipo())


## Chiave di questo nemico tra i `Spedizione.nemici_a_terra`: vuota se non fa parte di una scena salvata.
func _chiave_a_terra() -> String:
	if owner == null or owner.scene_file_path.is_empty():
		return ""
	return "%s:%s" % [owner.scene_file_path, owner.get_path_to(self)]


func _alla_sconfitta() -> void:
	print("[gioco] %s sconfitto" % name)
	if ricompare:
		Spedizione.segna_nemico_a_terra(_chiave_a_terra())
	_togli_indicatore()
	_lascia_bottino()
	_annuncia_boss(true)
	_cambia_stato(Stato.MORTO)
	collision.set_deferred(&"disabled", true)
	velocity = Vector3.ZERO
	modello.riproduci(animazione_morte, 0.1, 1.0, true)
	_morto_da = 0.0
	# Il colpo che abbatte pesa di più: un attimo di rallentamento in più.
	Combattimento.fermo_immagine(get_tree(), 0.12, 0.12)
	if _agente.is_valid():
		NavigationServer2D.agent_set_avoidance_enabled(_agente, false)
	# Resta a terra un momento e sprofonda nella neve. Ricompare molto più tardi (vedi _aspetta_ricomparsa).
	var tween: Tween = create_tween()
	tween.tween_interval(maxf(modello.durata(animazione_morte), 0.8) + 0.8)
	if modello.spettrale:
		# Mentre sprofonda, l'anima del non morto se ne va in un fiotto di luce del suo alone.
		tween.tween_callback(func() -> void: Effetti.anima_spettrale(get_parent(), global_position + Vector3.UP * 0.6, modello.alone_spettrale))
	tween.tween_property(modello, "position:y", -2.2, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(modello.hide)


## Lascia a terra i resti da saccheggiare (MucchioBottino): niente finisce nello zaino da solo.
func _lascia_bottino() -> void:
	if not lascia_bottino:
		return
	# Se c'è una tabella per questo nemico (data/bottino/nemici.json) decide lei, con il rischio della zona.
	var tabella: StringName = tabella_bottino if tabella_bottino != &"" else StringName(scene_file_path.get_file().get_basename())
	var oggetti: Array = []
	var nome_resti: String = "Resti"
	if TabelleBottino.esiste(tabella):
		oggetti = Spedizione.bottino_nemico(tabella)
		nome_resti = "Resti di %s" % TabelleBottino.nome(tabella)
	else:
		for i: int in bottino.size():
			var probabilita: float = probabilita_bottino[i] if i < probabilita_bottino.size() else 0.5
			if randf() < probabilita and ItemDatabase.has_item(StringName(bottino[i])):
				oggetti.append([bottino[i], 1])
	MucchioBottino.crea(get_parent(), global_position, oggetti, nome_resti)


# ---------------------------------------------------------------- ricomparsa

## Da morto: dopo `respawn_time` secondi ricompare, ma solo quando tutto il gruppo è a terra
## da abbastanza tempo, il giocatore è lontano e il punto è fuori dall'inquadratura.
func _aspetta_ricomparsa(delta: float) -> void:
	_morto_da += delta
	_controllo_ricomparsa -= delta
	if not ricompare:
		return
	if _morto_da < respawn_time or _controllo_ricomparsa > 0.0:
		return
	_controllo_ricomparsa = 1.0
	for compagno: Enemy in _gruppo():
		if compagno.stato != Stato.MORTO or compagno._morto_da < respawn_time:
			return
	if _puo_ricomparire():
		_respawn()


## Nemici dello stesso gruppo (partono vicini), compreso questo.
func _gruppo() -> Array[Enemy]:
	var gruppo: Array[Enemy] = []
	for altro: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = altro as Enemy
		if e != null and e.ricompare and e._spawn_position.distance_to(_spawn_position) < RAGGIO_GRUPPO:
			gruppo.append(e)
	return gruppo


## Mai sotto gli occhi del giocatore: lontano e fuori dall'inquadratura.
func _puo_ricomparire() -> bool:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if giocatore != null and giocatore.global_position.distance_to(_spawn_position) < distanza_minima_ricomparsa:
		return false
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.is_position_in_frustum(_spawn_position + Vector3.UP):
		return false
	return true


## Nuova spedizione: chi è a terra da almeno `attesa_ripopolamento` ricompare (se non lo si vede).
## Uscire e rientrare dall'accampamento non riporta in vita i nemici appena sconfitti.
func ripopola() -> void:
	if ricompare and stato == Stato.MORTO and _morto_da >= attesa_ripopolamento and _puo_ricomparire():
		_respawn()


func _respawn() -> void:
	global_position = _spawn_position
	_meta_vaga = _spawn_position
	_morto_da = 0.0
	if _agente.is_valid():
		NavigationServer2D.agent_set_avoidance_enabled(_agente, true)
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
