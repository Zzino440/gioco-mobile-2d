class_name SchermataIncarichi
extends CanvasLayer
## Schermata degli incarichi (la apre `BachecaIncarichi` all'accampamento): per ogni abitante la fiducia
## raggiunta e i suoi incarichi, con obiettivi, ricompense e un pulsante per accettare, consegnare o lasciare.
## Il gioco resta in pausa mentre è aperta. Stile dell'interfaccia (assets/ui/tema_invernale.tres).

const COLORE_OK: Color = Color(0.62, 0.86, 0.5)
const COLORE_ORO: Color = Color(0.94, 0.8, 0.52)
const COLORE_SPENTO: Color = Color(0.7, 0.74, 0.8)
const COLORE_AVVISO: Color = Color(0.95, 0.5, 0.4)

var _in_pausa_da_me: bool = false
var _radice: Control
var _pannello: PanelContainer
var _elenco: VBoxContainer
var _avviso: Label
var _primo_pulsante: Button


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(BachecaIncarichi.GRUPPO_UI)
	_costruisci()
	_radice.hide()
	get_viewport().size_changed.connect(_adatta)


func aperta() -> bool:
	return _radice.visible


func apri_incarichi() -> void:
	if aperta():
		return
	_in_pausa_da_me = not get_tree().paused
	if _in_pausa_da_me:
		get_tree().paused = true
	_avviso.text = ""
	_adatta()
	_aggiorna()
	_radice.show()
	_radice.modulate.a = 0.0
	create_tween().tween_property(_radice, "modulate:a", 1.0, 0.12)
	PuntiProva.segnala_dopo("incarichi_primo", _primo_pulsante)
	PuntiProva.segnala_dopo("incarichi_chiudi", _radice.find_child("Chiudi", true, false) as Control)
	print("[gioco] incarichi aperti")


func chiudi() -> void:
	if not aperta():
		return
	_radice.hide()
	if _in_pausa_da_me:
		get_tree().paused = false
	_in_pausa_da_me = false


func _unhandled_input(event: InputEvent) -> void:
	if aperta() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()


func _costruisci() -> void:
	_radice = Control.new()
	_radice.theme = preload("res://assets/ui/tema_invernale.tres")
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_radice)
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0.01, 0.02, 0.04, 0.7)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.add_child(fondo) # blocca i tocchi verso il gioco
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(centro)
	_pannello = PanelContainer.new()
	_pannello.theme_type_variation = &"PannelloSemplice"
	centro.add_child(_pannello)
	var margini: MarginContainer = MarginContainer.new()
	for lato: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margini.add_theme_constant_override(lato, 20)
	_pannello.add_child(margini)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 10)
	margini.add_child(colonna)
	var titolo: Label = Label.new()
	titolo.theme_type_variation = &"Titolo"
	titolo.text = "Incarichi"
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonna.add_child(titolo)
	var scorrimento: ScrollContainer = ScrollContainer.new()
	scorrimento.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorrimento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonna.add_child(scorrimento)
	_elenco = VBoxContainer.new()
	_elenco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_elenco.add_theme_constant_override(&"separation", 12)
	scorrimento.add_child(_elenco)
	var piede: HBoxContainer = HBoxContainer.new()
	piede.add_theme_constant_override(&"separation", 16)
	colonna.add_child(piede)
	_avviso = Label.new()
	_avviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_avviso.add_theme_color_override(&"font_color", COLORE_ORO)
	piede.add_child(_avviso)
	var chiudi_pulsante: Button = Button.new()
	chiudi_pulsante.name = "Chiudi"
	chiudi_pulsante.text = "Chiudi"
	chiudi_pulsante.custom_minimum_size = Vector2(160, 60)
	chiudi_pulsante.pressed.connect(chiudi)
	piede.add_child(chiudi_pulsante)


## Il pannello occupa quasi tutto lo schermo, anche sui telefoni lunghi.
func _adatta() -> void:
	var area: Vector2 = get_viewport().get_visible_rect().size
	_pannello.custom_minimum_size = Vector2(minf(area.x - 120.0, 1000.0), area.y - 60.0)


func _aggiorna() -> void:
	for figlio: Node in _elenco.get_children():
		_elenco.remove_child(figlio)
		figlio.queue_free()
	_primo_pulsante = null
	for abitante: StringName in Incarichi.abitanti():
		_elenco.add_child(_riga_abitante(abitante))
		var qualcuno: bool = false
		for id: StringName in Incarichi.tutti():
			if StringName(str(Incarichi.dati(id).get("abitante", ""))) != abitante:
				continue
			var stato: Incarichi.Stato = Incarichi.stato(id)
			if stato == Incarichi.Stato.BLOCCATO or stato == Incarichi.Stato.FATTO:
				continue
			qualcuno = true
			_elenco.add_child(_scheda(id, stato))
		if not qualcuno:
			var niente: Label = Label.new()
			niente.text = "Per ora non ha altro da chiederti."
			niente.add_theme_color_override(&"font_color", COLORE_SPENTO)
			_elenco.add_child(niente)


func _riga_abitante(abitante: StringName) -> Control:
	var dati: Dictionary = Incarichi.dati_abitante(abitante)
	var riga: HBoxContainer = HBoxContainer.new()
	var nome: Label = Label.new()
	nome.text = "%s, %s" % [str(dati.get("nome", abitante)), str(dati.get("ruolo", "")).to_lower()]
	nome.add_theme_font_size_override(&"font_size", 26)
	nome.add_theme_color_override(&"font_color", COLORE_ORO)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var fiducia: Label = Label.new()
	var mancano: int = Incarichi.punti_al_prossimo_livello(abitante)
	fiducia.text = "Fiducia %d" % Incarichi.livello(abitante) + (" (al prossimo livello: %d)" % mancano if mancano > 0 else " (massima)")
	fiducia.add_theme_color_override(&"font_color", COLORE_SPENTO)
	riga.add_child(fiducia)
	return riga


func _scheda(id: StringName, stato: Incarichi.Stato) -> Control:
	var dati: Dictionary = Incarichi.dati(id)
	var scheda: PanelContainer = PanelContainer.new()
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 16)
	scheda.add_child(riga)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override(&"separation", 2)
	riga.add_child(testi)
	var titolo: Label = Label.new()
	titolo.text = str(dati.get("titolo", id))
	titolo.add_theme_font_size_override(&"font_size", 23)
	testi.add_child(titolo)
	var descrizione: Label = Label.new()
	descrizione.text = str(dati.get("descrizione", ""))
	descrizione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descrizione.add_theme_font_size_override(&"font_size", 18)
	descrizione.add_theme_color_override(&"font_color", COLORE_SPENTO)
	testi.add_child(descrizione)
	for obiettivo: Dictionary in Incarichi.avanzamento(id):
		var voce: Label = Label.new()
		var fatto: bool = int(obiettivo["fatti"]) >= int(obiettivo["richiesti"])
		if stato == Incarichi.Stato.DISPONIBILE:
			voce.text = "• %s" % str(obiettivo["testo"])
		else:
			voce.text = "• %s  %d/%d" % [str(obiettivo["testo"]), int(obiettivo["fatti"]), int(obiettivo["richiesti"])]
			voce.add_theme_color_override(&"font_color", COLORE_OK if fatto else Color.WHITE)
		voce.add_theme_font_size_override(&"font_size", 19)
		testi.add_child(voce)
		if not fatto and not str(obiettivo.get("dove", "")).is_empty():
			var dove: Label = Label.new()
			dove.text = "   %s" % str(obiettivo["dove"])
			dove.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dove.add_theme_font_size_override(&"font_size", 17)
			dove.add_theme_color_override(&"font_color", COLORE_SPENTO)
			testi.add_child(dove)
	var premio: Label = Label.new()
	premio.text = "Ricompensa: %s" % _testo_ricompense(dati.get("ricompense", {}))
	premio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	premio.add_theme_font_size_override(&"font_size", 18)
	premio.add_theme_color_override(&"font_color", COLORE_ORO)
	testi.add_child(premio)
	var pulsante: Button = Button.new()
	pulsante.custom_minimum_size = Vector2(170, 60)
	pulsante.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	match stato:
		Incarichi.Stato.DISPONIBILE:
			pulsante.text = "Accetta"
			pulsante.pressed.connect(_su_accetta.bind(id))
		Incarichi.Stato.PRONTO:
			pulsante.text = "Consegna"
			pulsante.theme_type_variation = &"PulsanteOro"
			pulsante.pressed.connect(_su_consegna.bind(id))
		_:
			if Incarichi.principale(id):
				# La catena principale non si lascia: si riprenderebbe da sola.
				pulsante.text = "In corso"
				pulsante.disabled = true
			else:
				pulsante.text = "Lascia"
				pulsante.pressed.connect(_su_lascia.bind(id))
	riga.add_child(pulsante)
	if _primo_pulsante == null:
		_primo_pulsante = pulsante
	return scheda


func _testo_ricompense(premi: Dictionary) -> String:
	var parti: PackedStringArray = PackedStringArray()
	for voce: Array in premi.get("oggetti", []):
		var oggetto: ItemData = ItemDatabase.get_item(StringName(str(voce[0])))
		if oggetto != null:
			parti.append("%d %s" % [int(voce[1]), oggetto.display_name] if int(voce[1]) > 1 else oggetto.display_name)
	for id: Variant in premi.get("ricette", []):
		var creato: ItemData = ItemDatabase.get_item(StringName(str(id)))
		parti.append("ricetta: %s" % (creato.display_name if creato != null else str(id)))
	if int(premi.get("reputazione", 0)) > 0:
		parti.append("+%d fiducia" % int(premi["reputazione"]))
	return ", ".join(parti) if not parti.is_empty() else "la sua gratitudine"


func _su_accetta(id: StringName) -> void:
	if Incarichi.accetta(id):
		_dici("Incarico accettato: %s" % str(Incarichi.dati(id).get("titolo", id)), COLORE_ORO)
		Impostazioni.vibra(20)
	else:
		_dici("Hai già %d incarichi in corso: finiscine o lasciane uno." % Incarichi.massimo_attivi(), COLORE_AVVISO)
	_aggiorna()


func _su_consegna(id: StringName) -> void:
	var titolo: String = str(Incarichi.dati(id).get("titolo", id))
	var esito: Dictionary = Incarichi.consegna(id)
	if esito.is_empty():
		_dici("Si consegna solo all'accampamento, con tutto il necessario.", COLORE_AVVISO)
	else:
		_dici("Fatto: %s. Ricevi: %s" % [titolo, _testo_ricompense(esito)], COLORE_OK)
		Impostazioni.vibra(45)
	_aggiorna()


func _su_lascia(id: StringName) -> void:
	if Incarichi.abbandona(id):
		_dici("Incarico lasciato: potrai riprenderlo.", COLORE_SPENTO)
	_aggiorna()


func _dici(testo: String, colore: Color) -> void:
	_avviso.text = testo
	_avviso.add_theme_color_override(&"font_color", colore)
