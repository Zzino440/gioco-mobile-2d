class_name Player
extends Personaggio
## Giocatore: si muove con le azioni move_* (joystick virtuale o tastiera), attacca con "attack",
## schiva rotolando con "dodge" e beve una pozione con "use_potion".
##
## Funziona a stati (`Stato`): ogni stato ha il suo ramo in `_physics_process()`.
## I nomi delle animazioni sono campi esportati: cambiando modello basta impostarli nella scena.
## Quando la vita finisce il personaggio cade ed emette `sconfitto`; chi mostra la schermata
## di sconfitta chiama poi `rinasci()`, che lo riporta all'accampamento.

signal attacked
signal schivata
signal rinato
## È partita un'abilità attiva (vedi l'autoload Abilita).
signal abilita_usata(id: StringName)

enum Stato { LIBERO, ATTACCO, SCHIVATA, COLPITO, MORTO, CARICA }

@export_group("Attacco")
## Tempo minimo tra due attacchi, in secondi.
## I numeri di combattimento qui sotto sono solo valori di ripiego: quelli veri arrivano da
## data/bilanciamento/personaggi.json (vedi Bilanciamento) e il danno dipende dall'arma indossata.
@export var attack_cooldown: float = 0.45
## Il terzo colpo di fila è un fendente pesante: moltiplica il danno e interrompe il nemico che carica.
@export var moltiplicatore_colpo_pesante: float = 2.0
## Probabilità (0..1) che un colpo sia critico, e quanto moltiplica il danno.
@export_range(0.0, 1.0) var probabilita_critico: float = 0.12
@export var moltiplicatore_critico: float = 2.0
## Distanza entro cui il colpo si gira da solo verso il nemico più vicino.
@export var auto_aim_range: float = 4.5
## Il colpo arriva in un cerchio di raggio `attack_radius` davanti al personaggio, a distanza `attack_reach`.
@export var attack_reach: float = 1.3
@export var attack_radius: float = 1.7
@export_group("Difesa")
## Velocità e durata della rotolata.
@export var velocita_schivata: float = 12.5
@export var durata_schivata: float = 0.42
## Secondi di invulnerabilità all'inizio della rotolata.
@export var invulnerabilita_schivata: float = 0.34
## Tempo minimo tra due schivate.
@export var pausa_schivata: float = 0.5
## Secondi di invulnerabilità dopo un colpo subito (per non essere colpiti a raffica).
@export var invulnerabilita_dopo_colpo: float = 0.8
## Secondi di invulnerabilità quando si torna all'accampamento.
@export var invulnerabilita_rinascita: float = 3.0
@export_group("Animazioni")
@export var animazione_attesa: StringName = &"Idle"
@export var animazione_corsa: StringName = &"Running_A"
## Si alternano a ogni colpo; l'ultima è quella del colpo pesante.
@export var animazioni_attacco: Array[StringName] = [&"1H_Melee_Attack_Slice_Diagonal", &"1H_Melee_Attack_Slice_Horizontal", &"1H_Melee_Attack_Chop"]
@export var animazione_colpito: StringName = &"Hit_A"
@export var animazione_morte: StringName = &"Death_A"
@export var animazione_schivata: StringName = &"Dodge_Forward"
## Se c'è, viene riprodotta quando si torna all'accampamento.
@export var animazione_rinascita: StringName = &""

## Velocità di riproduzione delle animazioni d'attacco.
@export var velocita_attacco: float = 1.6
## Secondi dall'inizio dell'attacco al momento in cui l'arma colpisce, e durata totale del colpo.
@export var momento_colpo: float = 0.24
@export var durata_attacco: float = 0.5

@export_group("Arma a due mani")
## Con un'arma a due mani (ItemData.due_mani) i colpi sono più lenti e più larghi, non c'è il terzo colpo
## pesante ma ogni colpo interrompe il nemico che carica.
@export var due_mani_pausa: float = 1.0
@export var due_mani_momento: float = 0.42
@export var due_mani_durata: float = 0.9
@export var due_mani_portata: float = 1.5
@export var due_mani_raggio: float = 2.2
@export var due_mani_animazione: StringName = &"Sword_Attack"
@export var due_mani_velocita: float = 1.9
@export var due_mani_modello: PackedScene = preload("res://assets/models/armi/ascia_due_mani.tscn")
## Pezzi del modello nascosti quando si impugna un'arma a due mani (spada e scudo di base).
@export var due_mani_nascondi: PackedStringArray = PackedStringArray(["Sword_Bronze", "Shield_Wooden"])

const DURATA_STORDIMENTO: float = 0.25
## Oltre questa pausa tra due attacchi la serie ricomincia dal primo colpo.
const PAUSA_SERIE: float = 0.9

## Chiave unica nel salvataggio (gruppo "salvabile" del SaveManager).
var save_key: String = "giocatore"
var stato: Stato = Stato.LIBERO

var _cooldown_left: float = 0.0
var _pausa_schivata_left: float = 0.0
var _tempo_stato: float = 0.0
var _dall_ultimo_attacco: float = 99.0
var _colpo_fatto: bool = false
var _attacco_richiesto: bool = false
var _schivata_richiesta: bool = false
var _prossimo_attacco: int = 0
var _attacco_pesante: bool = false
var _direzione_schivata: Vector3 = Vector3.BACK
var _schivata_annunciata: bool = false
var _abilita_richiesta: StringName = &""
## Carica con lo scudo in corso: i numeri dell'abilità e chi è già stato travolto.
var _carica: Dictionary = {}
var _travolti: Array[int] = []
var _partenza: Vector3
## Dove si torna dopo essere caduti: l'accampamento, cioè il punto in cui il giocatore sta nella scena.
var _punto_rinascita: Vector3
var _movimento_segnalato: bool = false
var _scia: CPUParticles3D
var _fendente: MeshInstance3D
var _a_due_mani: bool = false
var _arma_due_mani: Node3D
## Accetta e piccone in mano quando si colpisce un albero o una roccia (vedi AttrezzoInMano).
var _attrezzo: AttrezzoInMano
## Il colpo in corso è di raccolta: tempi del colpo normale anche con un'arma a due mani, niente fendente.
var _colpo_raccolta: bool = false

@onready var camera: TelecameraGioco = $Telecamera


func _ready() -> void:
	add_to_group(&"player")
	add_to_group(&"salvabile")
	super()
	Bilanciamento.applica(self, Bilanciamento.giocatore())
	_partenza = global_position
	_punto_rinascita = global_position
	_scia = Effetti.scia_di_neve()
	add_child(_scia)
	_crea_fendente()
	_attrezzo = AttrezzoInMano.new(modello)
	add_child(_attrezzo)
	Spedizione.equipaggiamento_cambiato.connect(func(_slot: StringName) -> void: _aggiorna_arma())
	Spedizione.equip_rotto.connect(_su_equip_rotto)
	_aggiorna_arma()
	# Se si arriva da "Continua", il SaveManager rimette posizione e vita salvate.
	var salvataggio: Node = get_node_or_null(^"/root/SaveManager")
	if salvataggio != null and salvataggio.has_method(&"restore"):
		salvataggio.call(&"restore", self)


func _process(_delta: float) -> void:
	# Serve agli shader dell'ambiente per non coprire il personaggio (vedi neve_sopra.gdshader).
	RenderingServer.global_shader_parameter_set(&"posizione_giocatore", centro())


func _input(event: InputEvent) -> void:
	# Anche un tocco brevissimo sul pulsante viene ricordato fino al prossimo passo di gioco.
	if event.is_action_pressed(&"attack"):
		_attacco_richiesto = true
	elif event.is_action_pressed(&"dodge"):
		_schivata_richiesta = true
	elif event.is_action_pressed(&"use_potion"):
		usa_pozione()
	else:
		for id: StringName in Abilita.elenco():
			if event.is_action_pressed(StringName(str(Abilita.dati(id).get("tasto", "")))):
				_abilita_richiesta = id


func _physics_process(delta: float) -> void:
	var leva: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var spinta: Vector3 = Vector3(leva.x, 0.0, leva.y)
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_pausa_schivata_left = maxf(_pausa_schivata_left - delta, 0.0)
	_dall_ultimo_attacco += delta
	_tempo_stato += delta
	var in_corsa: bool = false
	if _schivata_richiesta and _puo_schivare():
		_inizia_schivata(spinta)
	elif _abilita_richiesta != &"" and (stato == Stato.LIBERO or stato == Stato.ATTACCO) and Abilita.usa(_abilita_richiesta):
		_inizia_abilita(_abilita_richiesta)
	_abilita_richiesta = &""
	match stato:
		Stato.LIBERO:
			if spinta.length() > 0.1:
				direzione = spinta.normalized()
				in_corsa = true
				modello.riproduci(animazione_corsa, 0.12, clampf(spinta.length(), 0.6, 1.0) * 1.15)
			else:
				modello.riproduci(animazione_attesa, 0.2)
			_muovi(spinta * move_speed, delta)
			if _attacco_richiesto and _cooldown_left == 0.0:
				attack()
		Stato.ATTACCO:
			# Durante il colpo ci si muove appena.
			_muovi(spinta * move_speed * 0.2, delta)
			if not _colpo_fatto and _tempo_stato >= _momento_del_colpo():
				_colpo_fatto = true
				_colpisci()
			if _tempo_stato >= (due_mani_durata if _a_due_mani and not _colpo_raccolta else durata_attacco):
				_cambia_stato(Stato.LIBERO)
		Stato.SCHIVATA:
			# Parte veloce e rallenta verso la fine della rotolata.
			var avanzamento: float = clampf(_tempo_stato / durata_schivata, 0.0, 1.0)
			var velocita: float = velocita_schivata * lerpf(1.15, 0.35, avanzamento * avanzamento)
			_muovi(_direzione_schivata * velocita, delta)
			in_corsa = true
			if _tempo_stato >= durata_schivata:
				_cambia_stato(Stato.LIBERO)
		Stato.CARICA:
			var durata_carica: float = maxf(float(_carica.get("durata", 0.3)), 0.05)
			_muovi(direzione * float(_carica.get("distanza", 5.0)) / durata_carica, delta)
			in_corsa = true
			_travolgi()
			if _tempo_stato >= durata_carica:
				_cambia_stato(Stato.LIBERO)
		Stato.COLPITO:
			_muovi(Vector3.ZERO, delta)
			if _tempo_stato >= DURATA_STORDIMENTO:
				_cambia_stato(Stato.LIBERO)
		Stato.MORTO:
			_muovi(Vector3.ZERO, delta)
	if stato != Stato.ATTACCO:
		_attacco_richiesto = false
	_schivata_richiesta = false
	_scia.emitting = in_corsa
	if stato == Stato.SCHIVATA or stato == Stato.CARICA:
		modello.rotation.y = atan2(direzione.x, direzione.z)
	else:
		_gira(delta)
	if not _movimento_segnalato and global_position.distance_to(_partenza) > 2.5:
		_movimento_segnalato = true
		print("[gioco] il giocatore si è mosso")


func _cambia_stato(nuovo: Stato) -> void:
	stato = nuovo
	_tempo_stato = 0.0


func attack() -> void:
	_attacco_richiesto = false
	_cooldown_left = due_mani_pausa if _a_due_mani else attack_cooldown
	_colpo_fatto = false
	if _dall_ultimo_attacco > PAUSA_SERIE:
		_prossimo_attacco = 0
	_dall_ultimo_attacco = 0.0
	_attacco_pesante = _prossimo_attacco == animazioni_attacco.size() - 1 and animazioni_attacco.size() > 1
	_cambia_stato(Stato.ATTACCO)
	var bersaglio: Node3D = _mira_al_nemico_vicino()
	# Contro un albero o una roccia si prende l'attrezzo e si dà il suo colpo (se l'attrezzo c'è).
	var colpo_attrezzo: Dictionary = _attrezzo.colpo(bersaglio as NodoRaccolta, momento_colpo) if bersaglio is NodoRaccolta else {}
	_colpo_raccolta = not colpo_attrezzo.is_empty()
	if _colpo_raccolta:
		_cooldown_left = attack_cooldown
		_attacco_pesante = false
		modello.riproduci(colpo_attrezzo["animazione"], 0.08, colpo_attrezzo["velocita"], true)
		attacked.emit()
		return
	_attrezzo.riponi()
	if _a_due_mani:
		# Un solo fendente largo: niente serie, ma ogni colpo vale come pesante per interrompere.
		_attacco_pesante = false
		modello.riproduci(due_mani_animazione, 0.08, due_mani_velocita, true)
	elif not animazioni_attacco.is_empty():
		modello.riproduci(animazioni_attacco[_prossimo_attacco], 0.08, velocita_attacco, true)
		_prossimo_attacco = (_prossimo_attacco + 1) % animazioni_attacco.size()
	_mostra_fendente()
	attacked.emit()


## Applica il danno ai nemici davanti al personaggio.
func _colpisci() -> void:
	var portata: float = due_mani_portata if _a_due_mani else attack_reach
	var raggio: float = due_mani_raggio if _a_due_mani else attack_radius
	var punto: Vector3 = global_position + direzione * portata
	var a_segno: bool = false
	var critico_fatto: bool = false
	# Il danno viene dall'arma indossata (vedi Bilanciamento): cambiare arma cambia davvero i colpi.
	var danno_base: int = Bilanciamento.attacco_giocatore()
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"bersagli"):
		var corpo: Node3D = nemico as Node3D
		if corpo == null or not corpo.has_method(&"take_damage"):
			continue
		if corpo.has_method(&"is_alive") and not corpo.is_alive():
			continue
		var distanza: Vector3 = corpo.global_position - punto
		distanza.y = 0.0
		if distanza.length() <= raggio:
			var danno: float = float(danno_base)
			if _attacco_pesante:
				danno *= moltiplicatore_colpo_pesante
			# Rune e amuleti indossati alzano la probabilità di critico.
			var critico: bool = randf() < probabilita_critico + Bilanciamento.critico_equip()
			if critico:
				danno *= moltiplicatore_critico
			corpo.take_damage(maxi(roundi(danno), 1), global_position, critico or _attacco_pesante or _a_due_mani)
			a_segno = true
			critico_fatto = critico_fatto or critico
	# Se non c'era un nemico, il colpo può cadere su un albero, una roccia o una vena (vedi NodoRaccolta).
	if not a_segno:
		var nodo: NodoRaccolta = NodoRaccolta.colpito_da(get_tree(), punto, raggio)
		if nodo != null:
			nodo.ricevi_colpo(self)
	if a_segno:
		# Ogni colpo andato a segno consuma l'arma (uno solo anche se ha preso più nemici).
		Spedizione.consuma_equip(&"arma")
		var forte: bool = _attacco_pesante or critico_fatto or _a_due_mani
		camera.scossa(0.32 if forte else 0.16)
		Combattimento.fermo_immagine(get_tree(), 0.075 if forte else 0.04)
		Impostazioni.vibra(45 if forte else 25)


## L'arma indossata cambia come si colpisce e cosa si vede in mano.
func _aggiorna_arma() -> void:
	var arma: ItemData = Spedizione.equip.get(&"arma")
	var due_mani: bool = arma != null and arma.due_mani
	if due_mani == _a_due_mani and (not due_mani or is_instance_valid(_arma_due_mani)):
		return
	_a_due_mani = due_mani
	_prossimo_attacco = 0
	if due_mani and not is_instance_valid(_arma_due_mani):
		_arma_due_mani = modello.attacca("hand_r", due_mani_modello)
	if is_instance_valid(_arma_due_mani):
		_arma_due_mani.visible = due_mani
	for nome: String in due_mani_nascondi:
		var pezzo: Node3D = modello.find_child(nome, true, false) as Node3D
		if pezzo != null:
			pezzo.visible = not due_mani


func a_due_mani() -> bool:
	return _a_due_mani


## Momento del colpo in corso: quello dell'arma a due mani solo per i suoi fendenti.
func _momento_del_colpo() -> float:
	return due_mani_momento if _a_due_mani and not _colpo_raccolta else momento_colpo


## Si gira verso il nemico più vicino o, se non ce ne sono, verso il nodo di raccolta più vicino; lo ritorna.
func _mira_al_nemico_vicino() -> Node3D:
	var migliore: Node3D = null
	var distanza_migliore: float = auto_aim_range
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"bersagli"):
		var corpo: Node3D = nemico as Node3D
		if corpo == null or (corpo.has_method(&"is_alive") and not corpo.is_alive()):
			continue
		var d: float = global_position.distance_to(corpo.global_position)
		if d < distanza_migliore:
			distanza_migliore = d
			migliore = corpo
	if migliore == null:
		migliore = NodoRaccolta.piu_vicino(get_tree(), global_position, auto_aim_range * 0.6)
	if migliore != null:
		_guarda_verso(migliore.global_position)
	return migliore


# ---------------------------------------------------------------- abilità

## Fa partire un'abilità attiva già "pagata" (Abilita.usa ha fatto partire la ricarica).
func _inizia_abilita(id: StringName) -> void:
	match id:
		&"carica_con_lo_scudo":
			_inizia_carica(Abilita.dati(id))
		&"urlo_di_guerra":
			_urla(Abilita.dati(id))
	abilita_usata.emit(id)
	print("[gioco] abilità: %s" % id)


## Carica con lo scudo: uno scatto verso il nemico più vicino (o dove si guarda) che colpisce forte chi incontra.
## Un colpo forte interrompe la carica dei nemici: è la risposta a un draugr che sta per colpire, senza rotolare via.
func _inizia_carica(numeri: Dictionary) -> void:
	_carica = numeri
	_travolti.clear()
	_attacco_richiesto = false
	_mira_al_nemico_vicino()
	_cambia_stato(Stato.CARICA)
	rendi_invulnerabile(float(numeri.get("invulnerabilita", 0.0)))
	modello.riproduci(animazione_corsa, 0.05, 2.2, true)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.2, Color(1.0, 0.9, 0.7, 0.9), 14, 3.0)
	Impostazioni.vibra(30)


## Urlo di guerra: nessun danno, ma chi è attorno resta stordito e perde la carica. Si usa anche mentre si colpisce:
## è il respiro in mezzo a un gruppo, quando rotolare via non basta.
func _urla(numeri: Dictionary) -> void:
	var raggio: float = float(numeri.get("raggio", 6.0))
	var storditi: int = 0
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		var corpo: Node3D = nemico as Node3D
		if corpo == null or not corpo.has_method(&"stordisci"):
			continue
		var distanza: Vector3 = corpo.global_position - global_position
		distanza.y = 0.0
		if distanza.length() <= raggio and corpo.stordisci(float(numeri.get("stordimento", 2.0)), float(numeri.get("stordimento_boss", -1.0))):
			storditi += 1
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.4, Color(1.0, 0.85, 0.5, 0.9), 26, 7.0)
	Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.3, "Urlo di guerra!", Color(1.0, 0.85, 0.45), true)
	camera.scossa(0.3)
	Impostazioni.vibra(60)
	print("[gioco] urlo di guerra: %d nemici storditi" % storditi)


func _travolgi() -> void:
	var danno: int = maxi(roundi(Bilanciamento.attacco_giocatore() * float(_carica.get("moltiplicatore_danno", 1.0))), 1)
	var raggio: float = float(_carica.get("raggio", 1.5))
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"bersagli"):
		var corpo: Node3D = nemico as Node3D
		if corpo == null or not corpo.has_method(&"take_damage") or _travolti.has(corpo.get_instance_id()):
			continue
		if corpo.has_method(&"is_alive") and not corpo.is_alive():
			continue
		var distanza: Vector3 = corpo.global_position - (global_position + direzione * 0.6)
		distanza.y = 0.0
		if distanza.length() > raggio:
			continue
		_travolti.append(corpo.get_instance_id())
		# Vale come colpo forte: ferma chi stava caricando.
		corpo.take_damage(danno, global_position, true)
		camera.scossa(0.32)
		Combattimento.fermo_immagine(get_tree(), 0.075)
		Impostazioni.vibra(45)


# ---------------------------------------------------------------- schivata

func _puo_schivare() -> bool:
	if _pausa_schivata_left > 0.0:
		return false
	match stato:
		Stato.LIBERO, Stato.ATTACCO:
			return true
		Stato.COLPITO:
			# Si può rotolare via subito dopo un colpo, per uscire dai guai.
			return _tempo_stato >= 0.08
	return false


## Rotola nella direzione del joystick (o in avanti se è fermo) senza subire danni per un attimo.
## Per l'interfaccia: quanto manca prima di poter schivare di nuovo, da 1 (appena partita) a 0 (pronta).
func ricarica_schivata() -> float:
	return clampf(_pausa_schivata_left / maxf(pausa_schivata + durata_schivata, 0.01), 0.0, 1.0)


func _inizia_schivata(spinta: Vector3) -> void:
	_direzione_schivata = spinta.normalized() if spinta.length() > 0.2 else direzione
	direzione = _direzione_schivata
	_pausa_schivata_left = pausa_schivata + durata_schivata
	_attacco_richiesto = false
	_schivata_annunciata = false
	_cambia_stato(Stato.SCHIVATA)
	rendi_invulnerabile(invulnerabilita_schivata)
	var velocita_anim: float = 1.0
	if modello.ha_animazione(animazione_schivata):
		velocita_anim = clampf(modello.durata(animazione_schivata) / durata_schivata, 1.0, 2.6)
	modello.riproduci(animazione_schivata, 0.05, velocita_anim, true)
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.2, Color(1, 1, 1, 0.85), 12, 2.5)
	Impostazioni.vibra(15)
	schivata.emit()
	print("[gioco] schivata")


func take_damage(amount: int, from_position: Vector3, critico: bool = false) -> void:
	# Un colpo evitato rotolando merita una scritta: è la cosa più bella da riuscire a fare.
	if is_alive() and is_invulnerabile() and stato == Stato.SCHIVATA and not _schivata_annunciata:
		_schivata_annunciata = true
		Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.2, "Schivato!", Color(0.7, 0.92, 1.0), true)
		Combattimento.fermo_immagine(get_tree(), 0.06, 0.25)
		print("[gioco] colpo schivato")
		return
	# Scudo, elmo e corazza riducono il colpo (mai sotto 1), e ogni colpo preso li consuma.
	var vita_prima: int = health.current
	super(Bilanciamento.danno_ridotto(amount, Bilanciamento.difesa_giocatore()), from_position, critico)
	if health.current < vita_prima:
		Spedizione.consuma_difese()


## Un pezzo indossato si è rotto: scritta sopra il personaggio e, se non ce n'era un altro, un banner.
func _su_equip_rotto(_slot: StringName, oggetto: ItemData, rimpiazzato: bool) -> void:
	Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.4, "%s: rotto!" % oggetto.display_name, Color(1.0, 0.55, 0.3), true)
	Impostazioni.vibra(60)
	if not rimpiazzato:
		Interfaccia.avviso("%s: rotto" % oggetto.display_name, 4.0, "Rifallo al banco da lavoro")


# ---------------------------------------------------------------- colpi subiti, caduta, ritorno

func _colore_numero(_critico: bool) -> Color:
	return Combattimento.COLORE_DANNO_GIOCATORE


func _colore_lampo() -> Color:
	return Color(1.0, 0.1, 0.05)


func _dopo_il_colpo(_amount: int, _from_position: Vector3) -> void:
	_cambia_stato(Stato.COLPITO)
	rendi_invulnerabile(invulnerabilita_dopo_colpo)
	modello.riproduci(animazione_colpito, 0.05, 1.3, true)
	camera.scossa(0.35)
	Combattimento.fermo_immagine(get_tree(), 0.07)
	Impostazioni.vibra(60)
	print("[gioco] il giocatore è stato colpito, vita %d/%d" % [health.current, health.max_health])


func _alla_sconfitta() -> void:
	_cambia_stato(Stato.MORTO)
	_scia.emitting = false
	modello.riproduci(animazione_morte, 0.1, 1.0, true)
	camera.scossa(0.45)
	Impostazioni.vibra(200)
	print("[gioco] il giocatore è caduto")


func is_morto() -> bool:
	return stato == Stato.MORTO


## Torna all'accampamento con la vita piena e qualche secondo di protezione.
## Non si perde niente: zaino e oggetti restano come sono.
func rinasci() -> void:
	if stato != Stato.MORTO:
		return
	global_position = _punto_rinascita
	velocity = Vector3.ZERO
	_spinta = Vector3.ZERO
	_appoggia()
	health.reset()
	_cambia_stato(Stato.LIBERO)
	_cooldown_left = 0.0
	_pausa_schivata_left = 0.0
	rendi_invulnerabile(invulnerabilita_rinascita)
	if modello.ha_animazione(animazione_rinascita):
		modello.riproduci(animazione_rinascita, 0.0, 1.0, true)
	else:
		modello.riproduci(animazione_attesa, 0.0, 1.0, true)
	modello.lampeggia(Color(1.0, 0.85, 0.5), 0.8)
	camera.riallinea()
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.3, Color(1.0, 0.85, 0.55, 0.9), 18, 3.0)
	# I nemici lasciano respirare: per qualche secondo non inseguono e tornano al loro posto.
	get_tree().call_group(&"enemies", &"calma", invulnerabilita_rinascita)
	rinato.emit()
	print("[gioco] il giocatore è tornato all'accampamento")


## Riporta subito il giocatore all'accampamento (ritorno dalla spedizione), senza toccare la vita.
func torna_all_accampamento() -> void:
	if stato == Stato.MORTO:
		return
	global_position = _punto_rinascita
	velocity = Vector3.ZERO
	_spinta = Vector3.ZERO
	_appoggia()
	_cambia_stato(Stato.LIBERO)
	rendi_invulnerabile(invulnerabilita_rinascita)
	modello.lampeggia(Color(1.0, 0.85, 0.5), 0.8)
	camera.riallinea()
	Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.3, Color(1.0, 0.85, 0.55, 0.9), 18, 3.0)
	get_tree().call_group(&"enemies", &"calma", invulnerabilita_rinascita)
	print("[gioco] il giocatore è tornato all'accampamento")


## Beve una pozione di cura dallo zaino, se c'è e se serve.
func usa_pozione() -> void:
	usa_consumabile(&"pozione_cura")


## Usa un consumabile di cura dallo zaino (barra rapida): pozione, bende, idromele.
func usa_consumabile(id: StringName) -> void:
	if not is_alive():
		return
	if GameState.inventory.count(id) == 0:
		Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.1, "Nessuna pozione" if id == &"pozione_cura" else "Finito", Color(0.8, 0.82, 0.88))
		return
	if health.current >= health.max_health:
		Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.1, "Vita piena", Color(0.8, 0.82, 0.88))
		return
	if GameState.inventory.use_item(id, self):
		Impostazioni.vibra(20)
		print("[gioco] %s usato, vita %d/%d" % [id, health.current, health.max_health])


# ---------------------------------------------------------------- oggetti e salvataggio

## Chiamato dallo zaino quando si usa un oggetto. Ritorna false per rifiutarlo (vita già piena).
func apply_item_effect(effect: StringName, value: float, _item: Resource = null) -> bool:
	if effect == &"cura" and is_alive() and health.current < health.max_health:
		var prima: int = health.current
		health.heal(int(value))
		modello.lampeggia(Color(0.4, 1.0, 0.5), 0.5)
		Combattimento.scritta(get_parent(), centro() + Vector3.UP * 1.1, "+%d" % (health.current - prima), Combattimento.COLORE_CURA, true)
		Effetti.sbuffo(get_parent(), centro(), Color(0.5, 1.0, 0.6, 0.9), 12, 2.0)
		return true
	return false


func get_save_data() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"direzione": [direzione.x, direzione.z],
		"salute": health.current,
		"salute_massima": health.max_health,
	}


func load_save_data(data: Dictionary) -> void:
	var pos: Variant = data.get("pos")
	if pos is Array and (pos as Array).size() >= 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	var verso: Variant = data.get("direzione")
	if verso is Array and (verso as Array).size() >= 2:
		var d: Vector3 = Vector3(float(verso[0]), 0.0, float(verso[1]))
		if d.length() > 0.1:
			direzione = d.normalized()
			modello.rotation.y = atan2(direzione.x, direzione.z)
	# I salvataggi di prima della 0.15 avevano la vita su 5 punti: si riporta in proporzione a quella di adesso.
	var massima_salvata: float = maxf(float(data.get("salute_massima", 5)), 1.0)
	var salute: int = clampi(roundi(float(data.get("salute", massima_salvata)) / massima_salvata * health.max_health), 1, health.max_health)
	if salute != health.current:
		health.current = salute
		health.changed.emit(health.current, health.max_health)
	_partenza = global_position
	_appoggia()
	camera.riallinea()


# ---------------------------------------------------------------- effetto del fendente

func _crea_fendente() -> void:
	# Un arco luminoso piatto davanti al personaggio, che compare a ogni colpo.
	var vertici: PackedVector3Array = PackedVector3Array()
	var colori: PackedColorArray = PackedColorArray()
	var passi: int = 14
	for i: int in passi:
		var a0: float = lerpf(-1.15, 1.15, float(i) / passi)
		var a1: float = lerpf(-1.15, 1.15, float(i + 1) / passi)
		var c0: Color = Color(1, 1, 1, sin(PI * float(i) / passi))
		var c1: Color = Color(1, 1, 1, sin(PI * float(i + 1) / passi))
		var dentro0: Vector3 = Vector3(sin(a0), 0.0, cos(a0)) * 1.35
		var fuori0: Vector3 = Vector3(sin(a0), 0.0, cos(a0)) * 2.25
		var dentro1: Vector3 = Vector3(sin(a1), 0.0, cos(a1)) * 1.35
		var fuori1: Vector3 = Vector3(sin(a1), 0.0, cos(a1)) * 2.25
		vertici.append_array([dentro0, fuori0, fuori1, dentro0, fuori1, dentro1])
		colori.append_array([Color(c0, 0.0), c0, c1, Color(c0, 0.0), c1, Color(c1, 0.0)])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vertici
	dati[Mesh.ARRAY_COLOR] = colori
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.vertex_color_use_as_albedo = true
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiale.cull_mode = BaseMaterial3D.CULL_DISABLED
	materiale.albedo_color = Color(0.8, 0.93, 1.0, 0.0)
	mesh.surface_set_material(0, materiale)
	_fendente = MeshInstance3D.new()
	_fendente.name = "Fendente"
	_fendente.mesh = mesh
	_fendente.position = Vector3(0.0, 1.0, 0.0)
	_fendente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fendente.visible = false
	add_child(_fendente)


func _mostra_fendente() -> void:
	var materiale: StandardMaterial3D = _fendente.mesh.surface_get_material(0) as StandardMaterial3D
	var angolo: float = atan2(direzione.x, direzione.z)
	_fendente.visible = true
	_fendente.rotation.y = angolo + 0.9
	materiale.albedo_color.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_interval((due_mani_momento if _a_due_mani else momento_colpo) - 0.1)
	tween.tween_property(materiale, "albedo_color:a", 0.9, 0.05)
	tween.parallel().tween_property(_fendente, "rotation:y", angolo - 0.5, 0.22)
	tween.tween_property(materiale, "albedo_color:a", 0.0, 0.16)
	tween.tween_callback(_fendente.hide)
