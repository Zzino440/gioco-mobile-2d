class_name SpedizioneZona
extends Node3D
## Collega una zona giocabile al ciclo della spedizione (autoload `Spedizione`), senza toccare la scena
## del paesaggio: si mette accanto alla zona e contiene contenitori e punti di estrazione.
## - lasciare l'accampamento fa partire la spedizione; rientrarci a piedi la conclude;
## - quando il giocatore cade avvisa `Spedizione` (perdita, sacco) e fa comparire il sacco a terra;
## - dopo l'estrazione col corno riporta il giocatore all'accampamento.

const SCENA_SACCO: PackedScene = preload("res://scenes/spedizione/sacco_caduto.tscn")

## Zona di cui fa parte questa scena: un file in data/zone/.
@export var zona: StringName = &"valle_innevata"
@export var centro_campo: Vector3 = Vector3.ZERO
## Oltre questo raggio dal centro si è in spedizione.
@export var raggio_campo: float = 9.0
## false per le zone lontane, dove si arriva in viaggio: niente accampamento qui, si è sempre in spedizione,
## e col corno (o dopo una caduta) si torna alla scena dell'accampamento.
@export var ha_campo: bool = true
## true per un sotto-dungeon (cripta, grotta): la scena è un pezzo della stessa zona, raggiunto da una Porta.
## Chi cade qui dentro lascia il sacco fuori, davanti all'ingresso (`ingresso_fuori`, coordinate della scena
## di fuori), e il sacco non si disegna qui.
@export var sotto_dungeon: bool = false
@export var ingresso_fuori: Vector3 = Vector3.ZERO

var _giocatore: Node3D
var _sacco: Node3D


func _enter_tree() -> void:
	# Prima dei _ready della scena: i nemici leggono il rischio della zona corrente quando nascono.
	if ha_campo:
		return
	if Spedizione.in_spedizione() and Spedizione.zona != zona:
		# Arrivati qui da un'altra spedizione senza passare dal campo: vale come un ritorno a piedi.
		if Spedizione.fase == Spedizione.Fase.ESTRAZIONE:
			Spedizione.interrompi_estrazione()
		Spedizione.rientra_a_piedi()
	if not Spedizione.in_spedizione():
		Spedizione.parti(zona)


func _ready() -> void:
	Spedizione.sacco_cambiato.connect(_aggiorna_sacco)
	Spedizione.rientrata.connect(_al_rientro)
	# Il giocatore entra nella scena insieme a questo nodo: lo si cerca appena tutto è pronto.
	_collega_giocatore.call_deferred()


func _collega_giocatore() -> void:
	_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
	if _giocatore != null and _giocatore.has_signal(&"sconfitto"):
		_giocatore.connect(&"sconfitto", _alla_caduta)
	if not ha_campo and _giocatore != null and _giocatore.has_signal(&"rinato"):
		# Chiusa la schermata "Sei caduto" ci si risveglia all'accampamento, che è un'altra scena.
		_giocatore.connect(&"rinato", Mondo.torna_a_casa)
	_aggiorna_sacco()


func _process(_delta: float) -> void:
	if not ha_campo or not is_instance_valid(_giocatore) or (_giocatore.has_method(&"is_alive") and not _giocatore.is_alive()):
		return
	var distanza: float = _distanza_dal_campo()
	# Due soglie diverse: camminando sul bordo dell'accampamento non si parte e si rientra di continuo.
	if Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO and distanza > raggio_campo + 1.5:
		Spedizione.parti(zona)
	elif Spedizione.fase == Spedizione.Fase.IN_SPEDIZIONE and Spedizione.zona == zona and distanza < raggio_campo - 1.0:
		Spedizione.rientra_a_piedi()


func _distanza_dal_campo() -> float:
	return Vector2(_giocatore.global_position.x - centro_campo.x, _giocatore.global_position.z - centro_campo.z).length()


func _alla_caduta() -> void:
	Spedizione.cadi(ingresso_fuori if sotto_dungeon else _giocatore.global_position)


func _al_rientro(_riepilogo: Dictionary) -> void:
	if not ha_campo:
		# Ritorno col corno da una zona lontana: la barca riporta alla scena dell'accampamento.
		Mondo.torna_a_casa()
		return
	if not is_instance_valid(_giocatore) or _distanza_dal_campo() <= raggio_campo:
		return
	# Ritorno col corno: la barca riporta all'accampamento.
	Effetti.sbuffo(self, _giocatore.global_position + Vector3.UP * 0.8, Color(1.0, 0.9, 0.6, 0.9), 20, 4.0)
	if _giocatore.has_method(&"torna_all_accampamento"):
		_giocatore.torna_all_accampamento()
	else:
		_giocatore.global_position = centro_campo


func _aggiorna_sacco() -> void:
	var serve: bool = Spedizione.ha_sacco(zona) and not sotto_dungeon
	if not serve:
		if is_instance_valid(_sacco):
			_sacco.queue_free()
		_sacco = null
		return
	if not is_instance_valid(_sacco):
		_sacco = SCENA_SACCO.instantiate() as Node3D
		add_child(_sacco)
	_sacco.global_position = Spedizione.posizione_sacco()
	if _sacco.has_method(&"appoggia"):
		_sacco.appoggia()
