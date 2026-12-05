extends CanvasLayer
## Comandi a schermo: joystick a sinistra, gruppo di pulsanti d'azione a destra.
## Attacco (grande), schivata, pozione rapida e "interagisci", che compare solo
## quando il giocatore è vicino a qualcosa del gruppo "interagibili".
## Le posizioni si ricalcolano dall'area visibile reale (i telefoni allungati sono più larghi di 1280).
##
## Per rendere interagibile un nodo 3D (NPC, forziere, banco da lavoro):
##     add_to_group(&"interagibili")
##     var raggio_interazione: float = 2.5          # facoltativo, metri
##     var testo_interazione: String = "Parla"      # facoltativo, scritta sul pulsante
##     func interagisci(giocatore: Node3D) -> void: ...

## Distanza del centro del pulsante d'attacco dai bordi (la usano anche le prove automatiche).
const MARGIN := Vector2(190, 170)
## Posizione degli altri pulsanti rispetto al centro del pulsante d'attacco.
const OFFSET_SCHIVATA := Vector2(-180, 40)
const OFFSET_POZIONE := Vector2(-140, -130)
const OFFSET_INTERAGISCI := Vector2(0, -190)
const RAGGIO_INTERAZIONE_PREDEFINITO: float = 2.5

@onready var joystick: TouchJoystick = $TouchJoystick
@onready var attack_button: TouchScreenButton = $AttackButton
@onready var dodge_button: TouchScreenButton = $DodgeButton
@onready var potion_button: TouchScreenButton = $PotionButton
@onready var interact_button: TouchScreenButton = $InteractButton
@onready var potion_count: Label = $PotionButton/Quantita
@onready var interact_label: Label = $InteractButton/Testo
@onready var hint: Label = $Hint

var _interagibile: Node3D


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	# La schivata la gestisce il player: senza l'azione "dodge" il pulsante non serve.
	dodge_button.visible = InputMap.has_action(&"dodge")
	if InputMap.has_action(&"use_potion"):
		potion_button.action = &"use_potion"
	else:
		potion_button.pressed.connect(_usa_pozione)
	interact_button.visible = false
	GameState.inventory.changed.connect(_aggiorna_pozioni)
	_aggiorna_pozioni()
	# Con il tutorial in scena l'obiettivo in alto dice già cosa fare.
	if get_tree().get_first_node_in_group(&"tutorial") != null:
		hint.hide()
		return
	# Il suggerimento iniziale sparisce dopo qualche secondo.
	var tween := create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(hint, "modulate:a", 0.0, 1.0)


func _process(_delta: float) -> void:
	_cerca_interagibile()


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	joystick.rest_position = Vector2(MARGIN.x, size.y - MARGIN.y)
	joystick.touch_zone = Rect2(0, size.y * 0.2, size.x * 0.5, size.y * 0.8)
	var centro := Vector2(size.x - MARGIN.x, size.y - MARGIN.y)
	_centra(attack_button, centro)
	_centra(dodge_button, centro + OFFSET_SCHIVATA)
	_centra(potion_button, centro + OFFSET_POZIONE)
	_centra(interact_button, centro + OFFSET_INTERAGISCI)
	hint.size.x = size.x - hint.position.x * 2.0
	PuntiProva.segnala("attacco", attack_button)
	PuntiProva.segnala("schivata", dodge_button)
	PuntiProva.segnala("pozione", potion_button)
	PuntiProva.segnala("joystick", joystick)


func _centra(pulsante: TouchScreenButton, centro: Vector2) -> void:
	pulsante.position = centro - pulsante.texture_normal.get_size() * pulsante.scale / 2.0


func _aggiorna_pozioni() -> void:
	var n: int = GameState.inventory.count(&"pozione_cura")
	potion_count.text = str(n)
	potion_button.modulate = Color.WHITE if n > 0 else Color(0.6, 0.6, 0.65, 0.7)


func _usa_pozione() -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(&"player")
	if GameState.inventory.use_item(&"pozione_cura", giocatore):
		Impostazioni.vibra(20)


func _cerca_interagibile() -> void:
	var giocatore: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var migliore: Node3D = null
	if giocatore != null:
		var distanza_migliore: float = INF
		for nodo: Node in get_tree().get_nodes_in_group(&"interagibili"):
			var cosa: Node3D = nodo as Node3D
			if cosa == null or not cosa.is_visible_in_tree() or not cosa.has_method(&"interagisci"):
				continue
			var raggio: float = float(cosa.get(&"raggio_interazione")) if &"raggio_interazione" in cosa else RAGGIO_INTERAZIONE_PREDEFINITO
			var d: float = giocatore.global_position.distance_to(cosa.global_position)
			if d <= raggio and d < distanza_migliore:
				distanza_migliore = d
				migliore = cosa
	if migliore != _interagibile:
		_interagibile = migliore
		interact_button.visible = migliore != null
	# Il testo si rilegge sempre: può cambiare anche con lo stesso bersaglio (es. attrezzo migliorato).
	if migliore != null:
		var testo: String = str(migliore.get(&"testo_interazione")) if &"testo_interazione" in migliore else "Usa"
		if interact_label.text != testo:
			interact_label.text = testo


func _interagisci() -> void:
	if is_instance_valid(_interagibile):
		Impostazioni.vibra(15)
		_interagibile.call(&"interagisci", get_tree().get_first_node_in_group(&"player"))


func _unhandled_input(event: InputEvent) -> void:
	# Arriva sia dal tasto E sia dal pulsante a schermo (TouchScreenButton con action "interagisci").
	if InputMap.has_action(&"interagisci") and event.is_action_pressed(&"interagisci") and _interagibile != null:
		get_viewport().set_input_as_handled()
		_interagisci()
