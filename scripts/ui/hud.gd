extends CanvasLayer
## Comandi a schermo: joystick a sinistra, gruppo di pulsanti d'azione a destra.
## Attacco (grande), schivata, abilità e "interagisci", che compare solo
## quando il giocatore è vicino a qualcosa del gruppo "interagibili".
## In basso al centro la barra rapida dei consumabili (pozione, bende, idromele) come in Frostborn.
## Le posizioni si ricalcolano dall'area visibile reale (i telefoni allungati sono più larghi di 1280).
##
## Per rendere interagibile un nodo 3D (NPC, forziere, banco da lavoro):
##     add_to_group(&"interagibili")
##     var raggio_interazione: float = 2.5          # facoltativo, metri
##     var testo_interazione: String = "Parla"      # facoltativo, scritta sul pulsante
##     func interagisci(giocatore: Node3D) -> void: ...

## Distanza del centro del pulsante d'attacco dai bordi (la usano anche le prove automatiche).
## Stile Frostborn (dal 0.43): gruppo compatto nell'angolo, attacco più piccolo con l'arma indossata.
const MARGIN := Vector2(158, 146)
## Il pulsante d'attacco è disegnato a 200 px: lo si mostra a 160.
const SCALA_ATTACCO: float = 0.8
## I pulsanti piccoli (128 px) a 104.
const SCALA_PICCOLI: float = 0.82
## Posizione degli altri pulsanti rispetto al centro del pulsante d'attacco.
const OFFSET_SCHIVATA := Vector2(-150, 42)
## Barra rapida in basso al centro: oggetti nell'ordine, la pozione sempre (grigia se finita), gli altri se ci sono.
const BARRA_RAPIDA: Array[StringName] = [&"pozione_cura", &"bende", &"idromele"]
## Distanza tra i centri delle caselle della barra rapida e del centro dal bordo in basso.
const PASSO_RAPIDA: float = 104.0
const ALTO_RAPIDA: float = 66.0
const OFFSET_INTERAGISCI := Vector2(-60, -262)
## Tasti delle abilità (autoload Abilita): azione di input, nodo, posizione. La prima a ventaglio tra schivata e
## pozione, la seconda più a sinistra, accanto alla schivata.
const TASTI_ABILITA: Array = [
	[&"abilita_1", ^"AbilitaButton", Vector2(-138, -98)],
	[&"abilita_2", ^"Abilita2Button", Vector2(-30, -160)],
]
const RAGGIO_INTERAZIONE_PREDEFINITO: float = 2.5
## Altezza del segno sopra l'oggetto con cui si può interagire, in metri.
const ALTEZZA_SEGNO: float = 2.3
const SEGNO_DISCO: Texture2D = preload("res://assets/ui/cornici/azione.png")
const SEGNO_ICONA: Texture2D = preload("res://assets/ui/icone/mano.svg")
const ICONA_SPADA: Texture2D = preload("res://assets/ui/icone/spada.svg")

@onready var joystick: TouchJoystick = $TouchJoystick
@onready var attack_button: TouchScreenButton = $AttackButton
@onready var dodge_button: TouchScreenButton = $DodgeButton
@onready var potion_button: TouchScreenButton = $PotionButton
@onready var interact_button: TouchScreenButton = $InteractButton
@onready var potion_count: Label = $PotionButton/Quantita
@onready var interact_label: Label = $InteractButton/Testo
@onready var hint: Label = $Hint

var _interagibile: Node3D
## Segno sopra l'oggetto vicino (dove si interagisce) e ombra della ricarica sulla schivata.
var _segno: TextureRect
var _ricarica: Node2D
var _ricarica_valore: float = 0.0
## Per ogni tasto abilità: pulsante, nodo che disegna lo spicchio e ultimo valore di ricarica disegnato.
var _abilita_pulsanti: Array[TouchScreenButton] = []
var _abilita_spicchi: Array[Node2D] = []
var _abilita_valori: PackedFloat32Array = PackedFloat32Array()
var _controllo_abilita: float = 0.0
var _tempo: float = 0.0
## Secondi che mancano, scritti al centro dei tasti abilità mentre si ricaricano.
var _abilita_secondi: Array[Label] = []
var _icona_attacco: Sprite2D
## Caselle della barra rapida, una per voce di BARRA_RAPIDA (la prima è PotionButton della scena).
var _rapida: Array[TouchScreenButton] = []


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
	_crea_barra_rapida()
	attack_button.scale = Vector2.ONE * SCALA_ATTACCO
	for p: TouchScreenButton in [dodge_button, abilita_pulsante(0), abilita_pulsante(1)] + _rapida:
		if p != null:
			p.scale = Vector2.ONE * SCALA_PICCOLI
	for p: TouchScreenButton in [attack_button, dodge_button, interact_button, abilita_pulsante(0), abilita_pulsante(1)] + _rapida:
		if p != null:
			_collega_tocco(p)
	_icona_attacco = attack_button.get_node(^"Icona") as Sprite2D
	Spedizione.equipaggiamento_cambiato.connect(func(_slot: StringName) -> void: _aggiorna_arma())
	_aggiorna_arma()
	_layout()
	_crea_segno()
	_ricarica = Node2D.new()
	_ricarica.position = dodge_button.texture_normal.get_size() / 2.0
	_ricarica.draw.connect(_disegna_ricarica)
	dodge_button.add_child(_ricarica)
	for i: int in TASTI_ABILITA.size():
		var pulsante: TouchScreenButton = get_node(TASTI_ABILITA[i][1])
		var spicchio: Node2D = Node2D.new()
		spicchio.position = pulsante.texture_normal.get_size() / 2.0
		spicchio.draw.connect(func() -> void: _disegna_spicchio(spicchio, pulsante, _abilita_valori[i]))
		pulsante.add_child(spicchio)
		var secondi: Label = Label.new()
		secondi.label_settings = potion_count.label_settings
		secondi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		secondi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		secondi.size = pulsante.texture_normal.get_size()
		secondi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		secondi.visible = false
		pulsante.add_child(secondi)
		_abilita_secondi.append(secondi)
		pulsante.visible = false
		_abilita_pulsanti.append(pulsante)
		_abilita_spicchi.append(spicchio)
		_abilita_valori.append(0.0)
	# Appena si sblocca un'abilità o si cambia equipaggiamento i tasti si aggiornano subito: l'Hud viene prima di
	# ComandiCombattimento nella scena, così i pulsanti provvisori trovano già i nostri e non compare.
	var abilita: Node = get_node_or_null(^"/root/Abilita")
	if abilita != null:
		abilita.connect(&"abilita_sbloccata", func(_id: StringName) -> void: _aggiorna_abilita_subito())
	Spedizione.equipaggiamento_cambiato.connect(func(_slot: StringName) -> void: _aggiorna_abilita_subito())
	GameState.inventory.changed.connect(_aggiorna_pozioni)
	_aggiorna_pozioni()
	# Con il tutorial in scena l'obiettivo in alto dice già cosa fare; chi l'ha finito (o arriva in un'altra zona)
	# sa già come si gioca.
	if get_tree().get_first_node_in_group(&"tutorial") != null or GameState.has_flag("tutorial_fatto"):
		hint.hide()
		return
	# Il suggerimento iniziale sparisce dopo qualche secondo.
	var tween := create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(hint, "modulate:a", 0.0, 1.0)


func _process(delta: float) -> void:
	_tempo += delta
	_cerca_interagibile()
	_aggiorna_segno()
	_aggiorna_ricarica()
	_aggiorna_abilita(delta)


func _crea_segno() -> void:
	_segno = TextureRect.new()
	_segno.texture = SEGNO_DISCO
	_segno.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_segno.size = Vector2(56, 56)
	_segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_segno.visible = false
	var icona: TextureRect = TextureRect.new()
	icona.texture = SEGNO_ICONA
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.position = Vector2(14, 13)
	icona.size = Vector2(28, 28)
	icona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_segno.add_child(icona)
	add_child(_segno)
	move_child(_segno, 0)


## Il segno galleggia sopra l'oggetto vicino: si capisce subito con cosa si interagisce.
func _aggiorna_segno() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var mostra: bool = is_instance_valid(_interagibile) and camera != null
	if mostra:
		var punto: Vector3 = _interagibile.global_position + Vector3.UP * ALTEZZA_SEGNO
		mostra = not camera.is_position_behind(punto)
		if mostra:
			var schermo: Vector2 = camera.unproject_position(punto)
			_segno.position = schermo - _segno.size * 0.5 + Vector2(0, sin(_tempo * 4.0) * 4.0)
	if _segno.visible != mostra:
		_segno.visible = mostra


## Mentre la schivata si ricarica, uno spicchio scuro sul pulsante si richiude.
func _aggiorna_ricarica() -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(&"player")
	var valore: float = float(giocatore.call(&"ricarica_schivata")) if giocatore != null and giocatore.has_method(&"ricarica_schivata") else 0.0
	if absf(valore - _ricarica_valore) > 0.005 or (valore == 0.0 and _ricarica_valore != 0.0):
		_ricarica_valore = valore
		_ricarica.queue_redraw()


func _disegna_ricarica() -> void:
	_disegna_spicchio(_ricarica, dodge_button, _ricarica_valore)


## Spicchio scuro che si richiude in senso orario: `valore` da 1 (appena usato) a 0 (pronto).
func _disegna_spicchio(nodo: Node2D, pulsante: TouchScreenButton, valore: float) -> void:
	if valore <= 0.0:
		return
	var raggio: float = pulsante.texture_normal.get_size().x * 0.5 - 6.0
	var punti: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var passi: int = maxi(3, ceili(32 * valore))
	for i: int in passi + 1:
		var a: float = -PI / 2.0 + TAU * valore * float(i) / float(passi)
		punti.append(Vector2(cos(a), sin(a)) * raggio)
	nodo.draw_colored_polygon(punti, Color(0.02, 0.03, 0.05, 0.62))


## Il tasto dell'abilità si vede solo se è sbloccata e si indossa il pezzo giusto (Abilita.disponibile);
## mentre si ricarica ha lo spicchio scuro, e quando torna pronta fa un piccolo balzo.
func _aggiorna_abilita(delta: float) -> void:
	var abilita: Node = get_node_or_null(^"/root/Abilita")
	if abilita == null:
		return
	_controllo_abilita -= delta
	var controlla: bool = _controllo_abilita <= 0.0
	if controlla:
		_controllo_abilita = 0.25
	for i: int in _abilita_pulsanti.size():
		var azione: StringName = TASTI_ABILITA[i][0]
		var pulsante: TouchScreenButton = _abilita_pulsanti[i]
		if not InputMap.has_action(azione):
			continue
		var id: StringName = abilita.call(&"del_tasto", azione)
		if controlla:
			var disponibile: bool = id != &"" and bool(abilita.call(&"disponibile", id))
			if disponibile != pulsante.visible:
				pulsante.visible = disponibile
				if disponibile:
					PuntiProva.segnala("abilita" if i == 0 else "abilita_%d" % (i + 1), pulsante)
		if not pulsante.visible:
			continue
		var valore: float = float(abilita.call(&"ricarica", id))
		var prima: float = _abilita_valori[i]
		if absf(valore - prima) > 0.005 or (valore == 0.0 and prima != 0.0):
			if valore == 0.0 and prima > 0.0:
				_balzo(pulsante)
			_abilita_valori[i] = valore
			_abilita_spicchi[i].queue_redraw()
		var resta: int = ceili(valore * float((abilita.call(&"dati", id) as Dictionary).get("ricarica", 0.0)))
		var testo: String = str(resta) if valore > 0.0 and resta > 0 else ""
		if _abilita_secondi[i].text != testo:
			_abilita_secondi[i].text = testo
			_abilita_secondi[i].visible = testo != ""


## Ricarica che il tasto dell'abilità mostra ora (da 1 a 0), per i test.
func ricarica_mostrata(azione: StringName) -> float:
	for i: int in TASTI_ABILITA.size():
		if TASTI_ABILITA[i][0] == azione:
			return _abilita_valori[i]
	return 0.0


func _aggiorna_abilita_subito() -> void:
	_controllo_abilita = 0.0
	_aggiorna_abilita(0.0)


func _balzo(pulsante: TouchScreenButton) -> void:
	_pulsa(pulsante, 1.15, 0.08)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	joystick.rest_position = Vector2(MARGIN.x, size.y - MARGIN.y)
	joystick.touch_zone = Rect2(0, size.y * 0.2, size.x * 0.5, size.y * 0.8)
	var centro := Vector2(size.x - MARGIN.x, size.y - MARGIN.y)
	_centra(attack_button, centro)
	_centra(dodge_button, centro + OFFSET_SCHIVATA)
	_disponi_rapida(size)
	for i: int in TASTI_ABILITA.size():
		_centra(get_node(TASTI_ABILITA[i][1]) as TouchScreenButton, centro + (TASTI_ABILITA[i][2] as Vector2))
	_centra(interact_button, centro + OFFSET_INTERAGISCI)
	hint.size.x = size.x - hint.position.x * 2.0
	PuntiProva.segnala("attacco", attack_button)
	PuntiProva.segnala("schivata", dodge_button)
	PuntiProva.segnala("pozione", potion_button)
	PuntiProva.segnala("joystick", joystick)


func abilita_pulsante(i: int) -> TouchScreenButton:
	return get_node_or_null(TASTI_ABILITA[i][1]) as TouchScreenButton if i < TASTI_ABILITA.size() else null


## Al tocco il pulsante si stringe un attimo e torna: si sente che ha preso il comando.
func _collega_tocco(pulsante: TouchScreenButton) -> void:
	pulsante.pressed.connect(func() -> void: _pulsa(pulsante, 0.9, 0.06))


func _scala_base(pulsante: TouchScreenButton) -> float:
	if pulsante == attack_button:
		return SCALA_ATTACCO
	return 1.0 if pulsante == interact_button else SCALA_PICCOLI


## Ingrandisce o rimpicciolisce il pulsante attorno al suo centro e lo riporta alla misura giusta.
func _pulsa(pulsante: TouchScreenButton, fattore: float, andata: float) -> void:
	# get_meta con predefinito null stampa un errore se la chiave manca: prima has_meta.
	var vecchio: Variant = pulsante.get_meta(&"tween_pulsa") if pulsante.has_meta(&"tween_pulsa") else null
	if vecchio is Tween and (vecchio as Tween).is_valid():
		(vecchio as Tween).kill()
	var lato: Vector2 = pulsante.texture_normal.get_size()
	var base: Vector2 = Vector2.ONE * _scala_base(pulsante)
	var centro: Vector2 = pulsante.position + lato * pulsante.scale / 2.0
	var t: Tween = create_tween()
	pulsante.set_meta(&"tween_pulsa", t)
	t.tween_method(func(k: float) -> void:
		pulsante.scale = base * k
		pulsante.position = centro - lato * base * k / 2.0, pulsante.scale.x / base.x, fattore, andata)
	t.tween_method(func(k: float) -> void:
		pulsante.scale = base * k
		pulsante.position = centro - lato * base * k / 2.0, fattore, 1.0, 0.16).set_trans(Tween.TRANS_BACK)


## Come in Frostborn il pulsante d'attacco mostra l'arma che si ha in mano (a mani nude, la spada di sempre).
func _aggiorna_arma() -> void:
	var arma: ItemData = Spedizione.pezzo_in(&"arma") if Spedizione.has_method(&"pezzo_in") else null
	var icona: Texture2D = arma.icon if arma != null and arma.icon != null else ICONA_SPADA
	if _icona_attacco != null and _icona_attacco.texture != icona:
		_icona_attacco.texture = icona
		_icona_attacco.scale = Vector2.ONE * (104.0 / maxf(icona.get_width(), 1.0))


func _centra(pulsante: TouchScreenButton, centro: Vector2) -> void:
	pulsante.position = centro - pulsante.texture_normal.get_size() * pulsante.scale / 2.0


## La barra rapida: PotionButton della scena più una copia per ogni altro consumabile di BARRA_RAPIDA.
func _crea_barra_rapida() -> void:
	potion_button.set_meta(&"oggetto", BARRA_RAPIDA[0])
	_rapida.append(potion_button)
	for i: int in range(1, BARRA_RAPIDA.size()):
		var copia: TouchScreenButton = potion_button.duplicate() as TouchScreenButton
		copia.name = "Rapida%d" % i
		copia.action = &""
		copia.set_meta(&"oggetto", BARRA_RAPIDA[i])
		var dati: ItemData = ItemDatabase.get_item(BARRA_RAPIDA[i])
		if dati != null and dati.icon != null:
			var icona: Sprite2D = copia.get_node(^"Icona") as Sprite2D
			icona.texture = dati.icon
			icona.scale = Vector2.ONE * (64.0 / maxf(dati.icon.get_width(), 1.0))
		add_child(copia)
		move_child(copia, potion_button.get_index() + i)
		var id: StringName = BARRA_RAPIDA[i]
		copia.pressed.connect(func() -> void: _usa_consumabile(id))
		_rapida.append(copia)


## Le caselle visibili stanno in fila, centrate in basso; la pozione c'è sempre, le altre solo se ne hai.
func _disponi_rapida(area: Vector2) -> void:
	var visibili: Array[TouchScreenButton] = []
	for p: TouchScreenButton in _rapida:
		if p.visible:
			visibili.append(p)
	var x: float = area.x * 0.5 - (visibili.size() - 1) * PASSO_RAPIDA * 0.5
	for p: TouchScreenButton in visibili:
		_centra(p, Vector2(x, area.y - ALTO_RAPIDA))
		x += PASSO_RAPIDA


func _aggiorna_pozioni() -> void:
	var cambiate: bool = false
	for i: int in _rapida.size():
		var p: TouchScreenButton = _rapida[i]
		var n: int = GameState.inventory.count(BARRA_RAPIDA[i])
		(p.get_node(^"Quantita") as Label).text = str(n)
		p.modulate = Color.WHITE if n > 0 else Color(0.6, 0.6, 0.65, 0.7)
		var mostra: bool = i == 0 or n > 0
		if p.visible != mostra:
			p.visible = mostra
			cambiate = true
	if cambiate:
		_disponi_rapida(get_viewport().get_visible_rect().size)


func _usa_pozione() -> void:
	_usa_consumabile(&"pozione_cura")


func _usa_consumabile(id: StringName) -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(&"player")
	if giocatore != null and giocatore.has_method(&"usa_consumabile"):
		giocatore.call(&"usa_consumabile", id)
	elif GameState.inventory.use_item(id, giocatore):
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
			_adatta_testo_interazione()


## Le scritte lunghe ("Serve: Accetta di ferro") si rimpiccioliscono per restare dentro la pillola.
func _adatta_testo_interazione() -> void:
	var font: Font = interact_label.get_theme_font(&"font")
	var dimensione: int = 28
	while dimensione > 18 and font.get_string_size(interact_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione).x > interact_label.size.x:
		dimensione -= 2
	interact_label.add_theme_font_size_override(&"font_size", dimensione)


func _interagisci() -> void:
	if is_instance_valid(_interagibile):
		Impostazioni.vibra(15)
		_interagibile.call(&"interagisci", get_tree().get_first_node_in_group(&"player"))


func _unhandled_input(event: InputEvent) -> void:
	# Arriva sia dal tasto E sia dal pulsante a schermo (TouchScreenButton con action "interagisci").
	if InputMap.has_action(&"interagisci") and event.is_action_pressed(&"interagisci") and _interagibile != null:
		get_viewport().set_input_as_handled()
		_interagisci()
