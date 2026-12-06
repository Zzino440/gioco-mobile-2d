extends CanvasLayer
## Comandi e schermate del combattimento, separati dall'Hud:
## - pulsanti provvisori di schivata e pozione rapida accanto al pulsante d'attacco. Si nascondono da soli
##   se nella scena c'è già un altro TouchScreenButton con la stessa azione (il nuovo Hud li avrà suoi);
## - pulsanti delle abilità attive (carica con lo scudo, urlo di guerra), visibili solo quando l'abilità è
##   disponibile, con lo spicchio della ricarica. Anche loro lasciano il posto a un pulsante dell'Hud;
## - schermata "Sei caduto" con il ritorno all'accampamento quando la vita del giocatore finisce.

## Stessa distanza dai bordi del pulsante d'attacco (scripts/ui/hud.gd): i pulsanti gli stanno attorno.
const MARGINE_ATTACCO: Vector2 = Vector2(190, 170)
const POSIZIONE_SCHIVATA: Vector2 = Vector2(-178, 52)
const POSIZIONE_POZIONE: Vector2 = Vector2(-128, -150)
## A sinistra, a ventaglio tra pozione e schivata (sopra il pulsante d'attacco compare "Raccogli").
const POSIZIONE_ABILITA: Vector2 = Vector2(-262, -52)
const POSIZIONE_ABILITA_2: Vector2 = Vector2(-306, 64)
## Secondi tra la caduta e la comparsa della schermata (si vede il personaggio cadere).
const ATTESA_SCHERMATA: float = 1.3

var _giocatore: Player

@onready var schivata: PulsanteRotondo = $PulsanteSchivata
@onready var pozione: PulsanteRotondo = $PulsantePozione
@onready var abilita_1: PulsanteRotondo = $PulsanteAbilita1
@onready var abilita_2: PulsanteRotondo = $PulsanteAbilita2
@onready var schermata: Control = $SchermataCaduta
@onready var pulsante_ritorno: Button = $SchermataCaduta/Riquadro/Ritorno


func _ready() -> void:
	get_viewport().size_changed.connect(_disponi)
	_disponi()
	schermata.visible = false
	pulsante_ritorno.pressed.connect(_torna_al_campo)
	GameState.inventory.changed.connect(_aggiorna_pozioni)
	_aggiorna_pozioni()
	# Il pulsante dell'abilità compare appena la si sblocca o si indossa lo scudo, senza aspettare il controllo periodico.
	Abilita.abilita_sbloccata.connect(func(_id: StringName) -> void: _nascondi_doppioni())
	Spedizione.equipaggiamento_cambiato.connect(func(_slot: StringName) -> void: _nascondi_doppioni())
	# Il giocatore entra nella scena insieme a questo nodo: lo si cerca appena tutto è pronto.
	_collega_giocatore.call_deferred()
	var controllo: Timer = Timer.new()
	controllo.wait_time = 1.0
	controllo.autostart = true
	controllo.timeout.connect(_nascondi_doppioni)
	add_child(controllo)
	_nascondi_doppioni.call_deferred()


func _disponi() -> void:
	var area: Vector2 = get_viewport().get_visible_rect().size
	var attacco: Vector2 = area - MARGINE_ATTACCO
	schivata.position = attacco + POSIZIONE_SCHIVATA
	pozione.position = attacco + POSIZIONE_POZIONE
	abilita_1.position = attacco + POSIZIONE_ABILITA
	abilita_2.position = attacco + POSIZIONE_ABILITA_2


func _process(_delta: float) -> void:
	for pulsante: PulsanteRotondo in [abilita_1, abilita_2]:
		if pulsante.visible:
			pulsante.ricarica = Abilita.ricarica(Abilita.del_tasto(pulsante.action))


func _collega_giocatore() -> void:
	_giocatore = get_tree().get_first_node_in_group(&"player") as Player
	if _giocatore != null:
		_giocatore.sconfitto.connect(_alla_caduta)


func _aggiorna_pozioni() -> void:
	var quante: int = GameState.inventory.count(&"pozione_cura")
	pozione.contatore = quante
	pozione.spento = quante == 0


## Se un'altra parte dell'interfaccia ha già un pulsante per la stessa azione, il nostro sparisce.
func _nascondi_doppioni() -> void:
	for nostro: PulsanteRotondo in [schivata, pozione, abilita_1, abilita_2]:
		if schermata.visible:
			nostro.visible = false
			continue
		if (nostro == abilita_1 or nostro == abilita_2) and not Abilita.disponibile(Abilita.del_tasto(nostro.action)):
			nostro.visible = false
			continue
		var doppio: bool = false
		for nodo: Node in get_tree().root.find_children("*", "TouchScreenButton", true, false):
			if nodo != nostro and (nodo as TouchScreenButton).action == nostro.action and (nodo as TouchScreenButton).is_visible_in_tree():
				doppio = true
				break
		nostro.visible = not doppio


func _alla_caduta() -> void:
	await get_tree().create_timer(ATTESA_SCHERMATA, false).timeout
	if _giocatore == null or not _giocatore.is_morto():
		return
	schermata.visible = true
	schermata.modulate.a = 0.0
	schivata.visible = false
	pozione.visible = false
	abilita_1.visible = false
	abilita_2.visible = false
	create_tween().tween_property(schermata, "modulate:a", 1.0, 0.6)
	print("[gioco] schermata di sconfitta")


func _torna_al_campo() -> void:
	if _giocatore != null:
		_giocatore.rinasci()
	var tween: Tween = create_tween()
	tween.tween_property(schermata, "modulate:a", 0.0, 0.35)
	tween.tween_callback(schermata.hide)
	tween.tween_callback(_nascondi_doppioni)
