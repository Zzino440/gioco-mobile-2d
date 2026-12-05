extends CanvasLayer
## Comandi e messaggi provvisori della spedizione, in attesa della nuova interfaccia:
## - pulsante "interagisci" accanto a quello d'attacco, che compare vicino a un `Interagibile`.
##   Sparisce da solo se nella scena c'è già un TouchScreenButton con l'azione "interagisci" (il nuovo Hud);
## - conto alla rovescia dell'estrazione e messaggi brevi (partenza, ritorno con il bottino, caduta).
##   Spariscono se esiste un nodo nel gruppo "ui_spedizione" (una schermata vera che ascolta `Spedizione`).

const GRUPPO_UI: StringName = &"ui_spedizione"
const AZIONE: StringName = &"interagisci"
## Stessa distanza dai bordi del pulsante d'attacco (scripts/ui/hud.gd): il pulsante gli sta sopra.
const MARGINE_ATTACCO: Vector2 = Vector2(190, 170)
const POSIZIONE_PULSANTE: Vector2 = Vector2(10, -200)
const RAGGIO_PULSANTE: float = 56.0

var _pulsante: TouchScreenButton
var _scritta_pulsante: Label
var _messaggio: Label
var _giocatore: Node3D
var _vicino: Interagibile
var _hud_ha_pulsante: bool = false
var _tempo_messaggio: float = 0.0
var _controllo: float = 0.0


func _ready() -> void:
	_pulsante = TouchScreenButton.new()
	_pulsante.name = "PulsanteInteragisci"
	var cerchio: CircleShape2D = CircleShape2D.new()
	cerchio.radius = RAGGIO_PULSANTE
	_pulsante.shape = cerchio
	_pulsante.shape_centered = false
	_pulsante.visible = false
	_pulsante.draw.connect(_disegna_pulsante)
	_pulsante.pressed.connect(_premuto)
	add_child(_pulsante)
	_scritta_pulsante = _crea_scritta(24)
	_scritta_pulsante.visible = false
	_messaggio = _crea_scritta(26)
	_messaggio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_messaggio.modulate.a = 0.0
	get_viewport().size_changed.connect(_disponi)
	_disponi()
	Spedizione.partita.connect(_su_partita)
	Spedizione.corno_interrotto.connect(func(_z: StringName) -> void: _mostra("Ti sei allontanato: il corno va suonato di nuovo.", 4.0))
	Spedizione.estrazione_in_corso.connect(_su_estrazione)
	Spedizione.rientrata.connect(_su_rientro)
	Spedizione.caduta.connect(_su_caduta)


func _crea_scritta(dimensione: int) -> Label:
	var scritta: Label = Label.new()
	scritta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scritta.add_theme_font_size_override(&"font_size", dimensione)
	scritta.add_theme_color_override(&"font_color", Color(1.0, 0.94, 0.8))
	scritta.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.08))
	scritta.add_theme_constant_override(&"outline_size", 8)
	add_child(scritta)
	return scritta


func _disponi() -> void:
	var area: Vector2 = get_viewport().get_visible_rect().size
	_pulsante.position = area - MARGINE_ATTACCO + POSIZIONE_PULSANTE
	_scritta_pulsante.size = Vector2(320, 34)
	_scritta_pulsante.position = _pulsante.position + Vector2(-160, -RAGGIO_PULSANTE - 40)
	# Sotto la barra in alto dell'interfaccia (vita, zaino, menu, minimappa), al centro.
	_messaggio.size = Vector2(minf(area.x - 520.0, 760.0), 90)
	_messaggio.position = Vector2((area.x - _messaggio.size.x) * 0.5, 118)


func _process(delta: float) -> void:
	if _tempo_messaggio > 0.0:
		_tempo_messaggio -= delta
		if _tempo_messaggio <= 0.0:
			create_tween().tween_property(_messaggio, "modulate:a", 0.0, 0.5)
	_controllo -= delta
	if _controllo <= 0.0:
		# Ogni tanto: c'è già un pulsante dell'Hud per la stessa azione? c'è una schermata vera?
		_controllo = 1.0
		_hud_ha_pulsante = false
		for nodo: Node in get_tree().root.find_children("*", "TouchScreenButton", true, false):
			if nodo != _pulsante and (nodo as TouchScreenButton).action == AZIONE:
				_hud_ha_pulsante = true
				break
		_messaggio.visible = get_tree().get_first_node_in_group(GRUPPO_UI) == null
		if not is_instance_valid(_giocatore):
			_giocatore = get_tree().get_first_node_in_group(&"player") as Node3D
	_vicino = null
	if not _hud_ha_pulsante and is_instance_valid(_giocatore) and (not _giocatore.has_method(&"is_alive") or _giocatore.is_alive()):
		_vicino = Interagibile.piu_vicino(get_tree(), _giocatore.global_position)
	var serve: bool = _vicino != null
	if serve != _pulsante.visible:
		_pulsante.visible = serve
		_scritta_pulsante.visible = serve
	if serve and _scritta_pulsante.text != _vicino.testo_interazione:
		_scritta_pulsante.text = _vicino.testo_interazione


func _premuto() -> void:
	_pulsante.queue_redraw()
	if is_instance_valid(_vicino) and is_instance_valid(_giocatore):
		_vicino.interagisci(_giocatore)


func _disegna_pulsante() -> void:
	var r: float = RAGGIO_PULSANTE
	_pulsante.draw_circle(Vector2.ZERO, r, Color(0.08, 0.1, 0.14, 0.35))
	_pulsante.draw_circle(Vector2.ZERO, r * 0.94, Color(0.62, 0.5, 0.26, 0.8))
	_pulsante.draw_arc(Vector2.ZERO, r * 0.94, 0.0, TAU, 48, Color(1.0, 0.9, 0.6, 0.9), 4.0, true)
	# Una mano stilizzata: palmo e quattro dita.
	var colore: Color = Color(1.0, 0.97, 0.9, 0.9)
	_pulsante.draw_rect(Rect2(-r * 0.28, -r * 0.05, r * 0.56, r * 0.42), colore)
	for i: int in 4:
		_pulsante.draw_rect(Rect2(-r * 0.28 + i * r * 0.15, -r * 0.42 + absf(i - 1.5) * r * 0.06, r * 0.11, r * 0.4), colore)


func _mostra(testo: String, secondi: float) -> void:
	_messaggio.text = testo
	_messaggio.modulate.a = 1.0
	_tempo_messaggio = secondi


func _su_partita(zona: StringName) -> void:
	var testo: String = "Spedizione: %s" % Spedizione.dati_zona(zona).get("nome", String(zona))
	if Spedizione.morte_protetta(zona):
		testo += "\nZona protetta: cadendo non perdi niente."
	_mostra(testo, 4.0)


func _su_estrazione(rimasti: float, _totale: float, vicino: bool) -> void:
	if vicino:
		_mostra("Resisti! La barca arriva tra %d" % ceili(rimasti), 1.0)
	else:
		_mostra("Torna vicino alla pietra o la barca non ti aspetta!", 1.0)


func _su_rientro(riepilogo: Dictionary) -> void:
	var parti: PackedStringArray = PackedStringArray()
	var bottino: Array = riepilogo.get("bottino", [])
	for voce: Array in bottino.slice(0, 4):
		var oggetto: ItemData = ItemDatabase.get_item(StringName(voce[0]))
		parti.append("+%d %s" % [int(voce[1]), oggetto.display_name if oggetto != null else str(voce[0])])
	if bottino.size() > 4:
		parti.append("e altro")
	var testo: String = "Sei tornato all'accampamento."
	if not parti.is_empty():
		testo = "Bottino portato a casa: %s\nI materiali sono in magazzino." % ", ".join(parti)
	_mostra(testo, 6.0)


func _su_caduta(esito: Dictionary) -> void:
	if bool(esito.get("protetta", true)):
		return
	if bool(esito.get("sacco", false)):
		_mostra("Hai perso zaino ed equipaggiamento.\nIl sacco ti aspetta dove sei caduto.", 7.0)
