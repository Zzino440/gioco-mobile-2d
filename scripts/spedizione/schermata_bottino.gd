class_name SchermataBottino
extends CanvasLayer
## Schermata di loot: si apre saccheggiando un `MucchioBottino` (resti di un nemico, forziere, legna...).
## Mostra gli oggetti con il colore della rarità; toccandone uno lo si prende, "Prendi tutto" svuota
## il mucchio. Il gioco resta in pausa mentre è aperta. Quello che non entra nello zaino resta nel mucchio.
##
## Sta nel gruppo "ui_bottino": `MucchioBottino.interagisci()` chiama `apri_bottino(mucchio)`.
## Stile dell'interfaccia (assets/ui/tema_invernale.tres: PannelloSemplice, Titolo, Slot, PulsanteOro).

const LATO_SLOT: float = 92.0
const COLONNE: int = 4

var _mucchio: MucchioBottino
var _in_pausa_da_me: bool = false
var _radice: Control
var _titolo: Label
var _griglia: GridContainer
var _avviso: Label
var _spazio: Label
var _prendi_tutto: Button


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(MucchioBottino.GRUPPO_UI)
	_costruisci()
	_radice.hide()


func aperta() -> bool:
	return _radice.visible


## Chiamata da MucchioBottino.interagisci().
func apri_bottino(mucchio: MucchioBottino) -> void:
	if mucchio == null or mucchio.contenuto.is_empty() or aperta():
		return
	_mucchio = mucchio
	_mucchio.cambiato.connect(_aggiorna)
	_titolo.text = mucchio.nome
	_avviso.text = ""
	_in_pausa_da_me = not get_tree().paused
	if _in_pausa_da_me:
		get_tree().paused = true
	_aggiorna()
	_radice.show()
	_radice.modulate.a = 0.0
	create_tween().tween_property(_radice, "modulate:a", 1.0, 0.12)
	if mucchio.rarita_massima() > ItemData.Rarita.COMUNE:
		Impostazioni.vibra(40)
	PuntiProva.segnala_dopo("bottino_prendi_tutto", _prendi_tutto)
	print("[gioco] bottino aperto: %s (%d tipi di oggetti)" % [mucchio.nome, mucchio.contenuto.size()])


func chiudi() -> void:
	if not aperta():
		return
	_radice.hide()
	if is_instance_valid(_mucchio) and _mucchio.cambiato.is_connected(_aggiorna):
		_mucchio.cambiato.disconnect(_aggiorna)
	_mucchio = null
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
	fondo.color = Color(0.01, 0.02, 0.04, 0.74)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.add_child(fondo) # blocca i tocchi verso il gioco
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(centro)
	var pannello: PanelContainer = PanelContainer.new()
	pannello.theme_type_variation = &"PannelloSemplice"
	centro.add_child(pannello)
	var margini: MarginContainer = MarginContainer.new()
	for lato: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margini.add_theme_constant_override(lato, 22)
	pannello.add_child(margini)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 14)
	margini.add_child(colonna)
	_titolo = Label.new()
	_titolo.theme_type_variation = &"Titolo"
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonna.add_child(_titolo)
	# Quanto posto resta nello zaino: si capisce prima di toccare se entra tutto.
	_spazio = Label.new()
	_spazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spazio.add_theme_font_size_override(&"font_size", 20)
	_spazio.add_theme_color_override(&"font_color", Color(0.72, 0.75, 0.8))
	colonna.add_child(_spazio)
	_griglia = GridContainer.new()
	_griglia.columns = COLONNE
	_griglia.add_theme_constant_override(&"h_separation", 10)
	_griglia.add_theme_constant_override(&"v_separation", 10)
	_griglia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	colonna.add_child(_griglia)
	_avviso = Label.new()
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avviso.add_theme_color_override(&"font_color", Color(0.95, 0.5, 0.4))
	colonna.add_child(_avviso)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	riga.add_theme_constant_override(&"separation", 16)
	colonna.add_child(riga)
	var chiudi_pulsante: Button = Button.new()
	chiudi_pulsante.name = "Chiudi"
	chiudi_pulsante.text = "Lascia"
	chiudi_pulsante.custom_minimum_size = Vector2(150, 64)
	chiudi_pulsante.pressed.connect(chiudi)
	riga.add_child(chiudi_pulsante)
	_prendi_tutto = Button.new()
	_prendi_tutto.name = "PrendiTutto"
	_prendi_tutto.theme_type_variation = &"PulsanteOro"
	_prendi_tutto.text = "Prendi tutto"
	_prendi_tutto.custom_minimum_size = Vector2(230, 64)
	_prendi_tutto.pressed.connect(_su_prendi_tutto)
	riga.add_child(_prendi_tutto)


func _aggiorna() -> void:
	for figlio: Node in _griglia.get_children():
		_griglia.remove_child(figlio)
		figlio.queue_free()
	if not is_instance_valid(_mucchio) or _mucchio.contenuto.is_empty():
		chiudi()
		return
	_griglia.columns = clampi(_mucchio.contenuto.size(), 1, COLONNE)
	var inv: Inventory = GameState.inventory
	var totale: int = inv.max_slots if inv.max_slots > 0 else 0
	_spazio.text = "Zaino %d / %d · tocca un oggetto per prenderlo" % [inv.slots.size(), totale] if totale > 0 else "Tocca un oggetto per prenderlo"
	for indice: int in _mucchio.contenuto.size():
		var oggetto: ItemData = ItemDatabase.get_item(StringName(str(_mucchio.contenuto[indice][0])))
		if oggetto != null:
			_griglia.add_child(_crea_cella(oggetto, int(_mucchio.contenuto[indice][1]), indice))


## Cella: riquadro con icona e quantità, nome sotto nel colore della rarità.
func _crea_cella(oggetto: ItemData, quantita: int, indice: int) -> Control:
	var cella: VBoxContainer = VBoxContainer.new()
	cella.add_theme_constant_override(&"separation", 2)
	var b: Button = Button.new()
	b.theme_type_variation = &"Slot"
	b.custom_minimum_size = Vector2(LATO_SLOT, LATO_SLOT)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.icon = oggetto.icon
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(_su_cella.bind(indice))
	cella.add_child(b)
	var colore: Color = oggetto.colore_rarita()
	# Bordo del colore della rarità attorno al riquadro.
	var bordo: ReferenceRect = ReferenceRect.new()
	bordo.border_color = Color(colore, 0.9 if oggetto.rarita > ItemData.Rarita.COMUNE else 0.0)
	bordo.border_width = 3.0
	bordo.editor_only = false
	bordo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bordo.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(bordo)
	if quantita > 1:
		var numero: Label = Label.new()
		numero.text = str(quantita)
		numero.add_theme_font_size_override(&"font_size", 22)
		numero.add_theme_constant_override(&"outline_size", 8)
		numero.add_theme_color_override(&"font_outline_color", Color(0.02, 0.03, 0.05))
		numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		numero.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
		b.add_child(numero)
	var nome: Label = Label.new()
	nome.text = oggetto.display_name
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.custom_minimum_size = Vector2(LATO_SLOT + 36.0, 0)
	nome.add_theme_font_size_override(&"font_size", 20)
	nome.add_theme_color_override(&"font_color", colore.lightened(0.1))
	cella.add_child(nome)
	# La rarità scritta, non solo il colore: si legge anche con poca luce o se si distinguono male i colori.
	if oggetto.rarita > ItemData.Rarita.COMUNE:
		var rarita: Label = Label.new()
		rarita.text = oggetto.nome_rarita()
		rarita.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rarita.add_theme_font_size_override(&"font_size", 17)
		rarita.add_theme_color_override(&"font_color", colore)
		cella.add_child(rarita)
	return cella


func _su_cella(indice: int) -> void:
	if not is_instance_valid(_mucchio):
		chiudi()
		return
	var mucchio: MucchioBottino = _mucchio
	if mucchio.prendi(indice) == 0:
		_avviso.text = "Zaino pieno"
	else:
		_avviso.text = ""
		Impostazioni.vibra(15)


func _su_prendi_tutto() -> void:
	if not is_instance_valid(_mucchio):
		chiudi()
		return
	var mucchio: MucchioBottino = _mucchio
	var presi: Array = mucchio.prendi_tutto()
	if not presi.is_empty():
		Impostazioni.vibra(25)
	# Se resta qualcosa è perché lo zaino è pieno: la schermata resta aperta e lo dice.
	if aperta():
		_avviso.text = "Zaino pieno: il resto rimane qui"
