class_name SchermataZaino
extends Control
## Schermata a tutto schermo con tre schede:
## - Zaino: equipaggiamento indossato a sinistra, oggetti al centro, dettagli e azioni a destra.
## - Banco da lavoro: categorie, ricette (data/recipes/) e ingredienti con quello che manca in rosso.
##   All'accampamento conta anche il magazzino (Crafting.scorta_campo()).
## - Magazzino (solo all'accampamento): zaino a sinistra, magazzino a destra; toccando un oggetto si sposta.
## La apre e chiude l'autoload Interfaccia (il gioco resta in pausa mentre è aperta).
## La struttura è costruita da codice perché quasi tutto dipende dai dati (oggetti, ricette).

signal chiusa

enum Scheda { ZAINO, BANCO, MAGAZZINO }

const LATO_SLOT: float = 84.0
## Equipaggiamento a rombi (stile Frostborn): diagonale del rombo, lato del quadrato che si tocca dentro,
## e posto di ogni pezzo in mezze diagonali (colonna, riga). Al centro elmo, corazza e stivali; a sinistra
## amuleto e arma; a destra sacca e scudo.
const DIAGONALE_ROMBO: float = 112.0
const LATO_TOCCO_ROMBO: float = 74.0
## Passo tra un rombo e il vicino (mezza diagonale più un filo di spazio).
const PASSO_ROMBI: float = 60.0
const POSTI_ROMBI: Dictionary = {
	&"elmo": Vector2i(1, 0), &"amuleto": Vector2i(0, 1), &"sacca": Vector2i(2, 1), &"corazza": Vector2i(1, 2),
	&"arma": Vector2i(0, 3), &"scudo": Vector2i(2, 3), &"stivali": Vector2i(1, 4),
}
## Schede delle ricette al banco: colonne e misura.
const COLONNE_RICETTE: int = 3
const SCHEDA_RICETTA := Vector2(168, 172)
const ROMBO: Texture2D = preload("res://assets/ui/cornici/rombo.png")
const ROMBO_SCELTO: Texture2D = preload("res://assets/ui/cornici/rombo_scelto.png")
const ROMBO_FILO: Texture2D = preload("res://assets/ui/cornici/rombo_filo.png")
const SPAZIO_SLOT: int = 6
const NOMI_CATEGORIE: Dictionary = {
	ItemData.Category.CONSUMABILE: "Consumabile",
	ItemData.Category.MATERIALE: "Materiale",
	ItemData.Category.EQUIPAGGIAMENTO: "Equipaggiamento",
	ItemData.Category.MISSIONE: "Oggetto di missione",
}
const ICONE_SLOT: Dictionary = {
	&"arma": preload("res://assets/ui/icone/spada.svg"),
	&"scudo": preload("res://assets/ui/icone/scudo.svg"),
	&"elmo": preload("res://assets/ui/icone/elmo.svg"),
	&"corazza": preload("res://assets/ui/icone/armatura.svg"),
	&"stivali": preload("res://assets/ui/icone/stivali.svg"),
	&"amuleto": preload("res://assets/ui/icone/amuleto.svg"),
	&"sacca": preload("res://assets/ui/icone/sacca.svg"),
}
const ICONE_CATEGORIE: Dictionary = {
	"Pozioni": preload("res://assets/ui/icone/pozione.svg"),
	"Armi": preload("res://assets/ui/icone/ascia.svg"),
	"Attrezzi": preload("res://assets/ui/icone/piccone.svg"),
	"Armature": preload("res://assets/ui/icone/armatura.svg"),
	"Rune": preload("res://assets/ui/icone/runa.svg"),
	"Materiali": preload("res://assets/ui/icone/lingotto.svg"),
}
const NOMI_SLOT: Dictionary = {
	&"arma": "Arma", &"scudo": "Scudo", &"elmo": "Elmo", &"corazza": "Corazza",
	&"stivali": "Stivali", &"amuleto": "Amuleto", &"sacca": "Sacca",
}
const COLORE_OK: Color = Color(0.62, 0.86, 0.5)
const COLORE_MANCA: Color = Color(0.95, 0.42, 0.36)
const COLORE_ORO: Color = Color(0.94, 0.8, 0.52)
## Ricetta ancora da imparare e indicazione "dove si trova": grigio chiaro, si legge ma non chiama l'occhio.
const COLORE_CHIUSA: Color = Color(0.6, 0.62, 0.66)

var scheda: Scheda = Scheda.ZAINO
## Selezione nello zaino: indice dello slot (>= 0) oppure slot dell'equipaggiamento.
var _indice_scelto: int = -1
var _equip_scelto: StringName = &""
var _categoria: String = "Pozioni"
var _foto_valle: TextureRect
var _3d_fermo: bool = false
var _ricetta_scelta: RecipeData

var _margini: MarginContainer
var _schede: Dictionary = {}
var _pagina_zaino: Control
var _pagina_banco: Control
var _griglia: GridContainer
var _scorrimento_borsa: ScrollContainer
var _titolo_borsa: Label
var _barra_borsa: ProgressBar
var _ordina: Button
## Una cornice colorata per rarità, condivisa da tutte le caselle (così il motore le raggruppa).
var _stili_rarita: Dictionary = {}
var _slot_equip: Dictionary = {}
var _statistiche: Label
var _det_icona: TextureRect
var _det_nome: Label
var _det_tipo: Label
var _det_testo: Label
var _det_extra: Label
var _det_confronto: RichTextLabel
var _det_azione: Button
var _det_vuoto: Label
var _det_contenuto: Control
var _lista_ricette: GridContainer
var _pulsanti_categorie: Dictionary = {}
var _ric_icona: TextureRect
var _ric_nome: Label
var _ric_testo: Label
var _ric_ingredienti: VBoxContainer
var _ric_crea: Button
var _ric_messaggio: Label
## Ricette ancora da imparare della categoria mostrata: ricetta -> titolo dell'incarico che la insegna.
var _ricette_chiuse: Dictionary = {}
var _pagina_magazzino: Control
var _griglia_mag_zaino: GridContainer
var _griglia_mag: GridContainer
var _titolo_mag_zaino: Label
var _titolo_mag: Label
var _mag_messaggio: Label
var _mag_deposita: Button


func _ready() -> void:
	theme = preload("res://assets/ui/tema_invernale.tres")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_costruisci()
	GameState.inventory.changed.connect(_aggiorna)
	Spedizione.magazzino.changed.connect(_aggiorna)
	Spedizione.fase_cambiata.connect(func(_f: Variant) -> void: _aggiorna_schede())
	Spedizione.equipaggiamento_cambiato.connect(func(_slot: StringName) -> void: _aggiorna())
	GameState.durabilita_cambiata.connect(func(_id: StringName, _r: int, _m: int) -> void:
		if is_visible_in_tree():
			_aggiorna())
	get_viewport().size_changed.connect(_adatta)
	# Qualunque modo di nasconderlo (chiudi, Interfaccia.riprendi, cambio scena) riaccende il 3D.
	visibility_changed.connect(func() -> void:
		if not visible:
			_riprendi_3d())
	hide()


func apri(quale: Scheda = Scheda.ZAINO) -> void:
	_indice_scelto = -1
	_equip_scelto = &""
	_ric_messaggio.text = ""
	_mag_messaggio.text = "Tocca un oggetto per spostarlo"
	_aggiorna_schede()
	if quale == Scheda.MAGAZZINO and not _al_campo():
		quale = Scheda.ZAINO
	# Senza accetta o piccone il banco si apre sugli attrezzi: sono la prima cosa da creare.
	if Raccolta.livello(&"ascia") == 0 or Raccolta.livello(&"piccone") == 0:
		_categoria = "Attrezzi"
	mostra_scheda(quale)
	_ferma_3d()
	show()
	await _adatta()
	_segnala_posizioni()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func chiudi() -> void:
	if not visible:
		return
	hide()
	chiusa.emit()


func mostra_scheda(quale: Scheda) -> void:
	scheda = quale
	_pagina_zaino.visible = quale == Scheda.ZAINO
	_pagina_banco.visible = quale == Scheda.BANCO
	_pagina_magazzino.visible = quale == Scheda.MAGAZZINO
	for k: Scheda in _schede:
		(_schede[k] as Button).set_pressed_no_signal(k == quale)
	_aggiorna()
	if visible:
		var albero: SceneTree = get_tree()
		await albero.process_frame
		if is_inside_tree():
			if scheda == Scheda.MAGAZZINO:
				_colonne_magazzino()
				_aggiorna_magazzino()
				await albero.process_frame
			_segnala_posizioni()


func _segnala_posizioni() -> void:
	for nome: String in ["chiudi", "scheda_banco", "scheda_zaino", "scheda_magazzino", "azione", "crea", "slot_0", "slot_1", "ricetta_0", "ricetta_1", "mag_zaino_0", "mag_0", "deposita"]:
		var p: Vector2 = posizione_di(nome)
		if p.x >= 0.0 and OS.has_feature("web"):
			print("[ui] pos %s %d %d %d" % [nome, roundi(p.x), roundi(p.y), roundi(get_viewport_rect().size.x)])


## Posizione (in pixel del gioco) di un elemento, per le prove automatiche.
func posizione_di(nome: String) -> Vector2:
	var nodo: Control = null
	match nome:
		"chiudi": nodo = find_child("Chiudi", true, false) as Control
		"scheda_banco": nodo = _schede[Scheda.BANCO]
		"scheda_zaino": nodo = _schede[Scheda.ZAINO]
		"scheda_magazzino": nodo = _schede[Scheda.MAGAZZINO] if (_schede[Scheda.MAGAZZINO] as Control).visible else null
		"deposita": nodo = _mag_deposita if _pagina_magazzino.visible else null
		"crea": nodo = _ric_crea
		"azione": nodo = _det_azione
		_:
			if nome.begins_with("slot_"):
				var i: int = int(nome.trim_prefix("slot_"))
				if i < _griglia.get_child_count():
					nodo = _griglia.get_child(i) as Control
			elif nome.begins_with("mag_zaino_") or nome.begins_with("mag_"):
				var griglia: GridContainer = _griglia_mag_zaino if nome.begins_with("mag_zaino_") else _griglia_mag
				var m: int = int(nome.get_slice("_", nome.get_slice_count("_") - 1))
				if _pagina_magazzino.visible and m < griglia.get_child_count():
					nodo = griglia.get_child(m) as Control
			elif nome.begins_with("ricetta_"):
				var r: int = int(nome.trim_prefix("ricetta_"))
				if r < _lista_ricette.get_child_count():
					nodo = _lista_ricette.get_child(r) as Control
	return nodo.get_global_rect().get_center() if nodo != null else Vector2(-1, -1)


# ---------------------------------------------------------------- equipaggiamento
# I pezzi indossati li tiene l'autoload Spedizione, con le sue regole (corredo base, posti sicuri...).

func _pezzo(slot: StringName) -> ItemData:
	return Spedizione.pezzo_in(slot)


func _equipaggia(indice: int) -> bool:
	return Spedizione.equipaggia(GameState.inventory.slots[indice]["item"])


func _togli(slot: StringName) -> bool:
	return Spedizione.togli_equip(slot)


func _bonus(stat: StringName) -> int:
	var totale: int = 0
	for slot: StringName in Spedizione.SLOT_EQUIP:
		var item: ItemData = _pezzo(slot)
		if item != null:
			totale += item.attack_bonus if stat == &"attacco" else item.defense_bonus
	return totale


# ---------------------------------------------------------------- costruzione

## Lo zaino copre tutto lo schermo: dietro si mostra una foto della valle e la scena 3D smette di
## essere disegnata (con lo zaino aperto si passava da circa 40 a oltre 400 draw call).
func _ferma_3d() -> void:
	var vista: Viewport = get_viewport()
	if _3d_fermo or vista.disable_3d:
		return
	_3d_fermo = true
	_foto_valle.texture = ImageTexture.create_from_image(vista.get_texture().get_image())
	_foto_valle.visible = true
	vista.disable_3d = true


func _riprendi_3d() -> void:
	if not _3d_fermo:
		return
	_3d_fermo = false
	get_viewport().disable_3d = false
	_foto_valle.visible = false
	_foto_valle.texture = null


func _costruisci() -> void:
	_foto_valle = TextureRect.new()
	_foto_valle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_foto_valle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto_valle.stretch_mode = TextureRect.STRETCH_SCALE
	_foto_valle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foto_valle.visible = false
	add_child(_foto_valle)
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0.01, 0.02, 0.04, 0.78)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo) # blocca i tocchi verso il gioco (mouse_filter STOP)

	_margini = MarginContainer.new()
	_margini.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margini)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 0)
	_margini.add_child(colonna)

	# Intestazione: schede a sinistra, chiudi a destra.
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override(&"separation", 8)
	colonna.add_child(testa)
	_schede[Scheda.ZAINO] = _scheda("Zaino", preload("res://assets/ui/icone/zaino.svg"), Scheda.ZAINO)
	_schede[Scheda.BANCO] = _scheda("Banco da lavoro", preload("res://assets/ui/icone/incudine.svg"), Scheda.BANCO)
	_schede[Scheda.MAGAZZINO] = _scheda("Magazzino", preload("res://assets/ui/icone/forziere.svg"), Scheda.MAGAZZINO)
	for k: Scheda in _schede:
		testa.add_child(_schede[k])
	var spazio: Control = Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(spazio)
	var chiudi_pulsante: PulsanteIcona = PulsanteIcona.new()
	chiudi_pulsante.name = "Chiudi"
	chiudi_pulsante.icona = preload("res://assets/ui/icone/chiudi.svg")
	chiudi_pulsante.scala_icona = 0.42
	chiudi_pulsante.custom_minimum_size = Vector2(80, 80)
	chiudi_pulsante.pressed.connect(chiudi)
	testa.add_child(chiudi_pulsante)

	var corpo: PanelContainer = PanelContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonna.add_child(corpo)
	var pagine: Control = Control.new()
	pagine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corpo.add_child(pagine)
	_pagina_zaino = _costruisci_zaino()
	_pagina_banco = _costruisci_banco()
	_pagina_magazzino = _costruisci_magazzino()
	for pagina: Control in [_pagina_zaino, _pagina_banco, _pagina_magazzino]:
		pagina.set_anchors_preset(Control.PRESET_FULL_RECT)
		pagine.add_child(pagina)


func _scheda(testo: String, icona: Texture2D, quale: Scheda) -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = &"Scheda"
	b.text = testo
	b.icon = icona
	b.expand_icon = false # con expand_icon il testo si prende tutto lo spazio e l'icona sparisce
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_constant_override(&"icon_max_width", 40)
	b.pressed.connect(func() -> void:
		Impostazioni.vibra(10)
		mostra_scheda(quale))
	return b


func _costruisci_zaino() -> Control:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 20)

	# Equipaggiamento
	var equip: VBoxContainer = VBoxContainer.new()
	equip.custom_minimum_size.x = 2.0 * PASSO_ROMBI + DIAGONALE_ROMBO
	equip.add_theme_constant_override(&"separation", 14)
	riga.add_child(equip)
	equip.add_child(_etichetta("Indossati", &"Titolo", 26))
	var rombi: Control = Control.new()
	var mezza: float = DIAGONALE_ROMBO * 0.5
	rombi.custom_minimum_size = Vector2(2.0 * PASSO_ROMBI + DIAGONALE_ROMBO, 4.0 * PASSO_ROMBI + DIAGONALE_ROMBO)
	rombi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	equip.add_child(rombi)
	var stile_rombo: StyleBoxTexture = _stile_rombo(ROMBO)
	var stile_scelto: StyleBoxTexture = _stile_rombo(ROMBO_SCELTO)
	for slot: StringName in POSTI_ROMBI:
		var b: Button = _nuovo_slot()
		b.custom_minimum_size = Vector2(LATO_TOCCO_ROMBO, LATO_TOCCO_ROMBO)
		b.size = b.custom_minimum_size
		for stato: StringName in [&"normal", &"hover", &"disabled", &"focus"]:
			b.add_theme_stylebox_override(stato, stile_rombo)
		for stato: StringName in [&"pressed", &"hover_pressed"]:
			b.add_theme_stylebox_override(stato, stile_scelto)
		b.set_meta(&"rombo", true)
		var posto: Vector2i = POSTI_ROMBI[slot]
		var centro: Vector2 = Vector2(posto.x * PASSO_ROMBI + mezza, posto.y * PASSO_ROMBI + mezza)
		b.position = centro - b.size * 0.5
		b.pressed.connect(_scegli_equip.bind(slot))
		_slot_equip[slot] = b
		rombi.add_child(b)
	_statistiche = _etichetta("", &"", 24)
	equip.add_child(_statistiche)

	# Borsa
	var borsa: VBoxContainer = VBoxContainer.new()
	borsa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	borsa.add_theme_constant_override(&"separation", 10)
	riga.add_child(borsa)
	var testa_borsa: HBoxContainer = HBoxContainer.new()
	testa_borsa.add_theme_constant_override(&"separation", 12)
	borsa.add_child(testa_borsa)
	_titolo_borsa = _etichetta("Zaino", &"Titolo", 26)
	_titolo_borsa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa_borsa.add_child(_titolo_borsa)
	_ordina = Button.new()
	_ordina.text = "Ordina"
	_ordina.custom_minimum_size = Vector2(150, 56)
	_ordina.add_theme_font_size_override(&"font_size", 22)
	_ordina.pressed.connect(func() -> void:
		Impostazioni.vibra(15)
		_indice_scelto = -1
		GameState.inventory.ordina())
	testa_borsa.add_child(_ordina)
	# Quanto è pieno lo zaino: oro, rossa quando restano 2 posti o meno.
	_barra_borsa = ProgressBar.new()
	_barra_borsa.custom_minimum_size = Vector2(0, 8)
	_barra_borsa.show_percentage = false
	_barra_borsa.max_value = 1.0
	borsa.add_child(_barra_borsa)
	_scorrimento_borsa = ScrollContainer.new()
	_scorrimento_borsa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorrimento_borsa.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	borsa.add_child(_scorrimento_borsa)
	_griglia = GridContainer.new()
	_griglia.columns = 6
	_griglia.add_theme_constant_override(&"h_separation", SPAZIO_SLOT)
	_griglia.add_theme_constant_override(&"v_separation", SPAZIO_SLOT)
	_scorrimento_borsa.add_child(_griglia)

	# Dettaglio
	var dettaglio: PanelContainer = PanelContainer.new()
	dettaglio.theme_type_variation = &"PannelloSemplice"
	dettaglio.custom_minimum_size.x = 330
	riga.add_child(dettaglio)
	var pila: Control = Control.new()
	dettaglio.add_child(pila)
	_det_vuoto = _etichetta("Tocca un oggetto per vederne i dettagli.", &"Sottotitolo", 24)
	_det_vuoto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_vuoto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_det_vuoto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_det_vuoto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pila.add_child(_det_vuoto)
	var contenuto: VBoxContainer = VBoxContainer.new()
	contenuto.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenuto.add_theme_constant_override(&"separation", 10)
	pila.add_child(contenuto)
	_det_contenuto = contenuto
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override(&"separation", 14)
	contenuto.add_child(testa)
	_det_icona = _icona_grande()
	testa.add_child(_det_icona)
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.alignment = BoxContainer.ALIGNMENT_CENTER
	testa.add_child(nomi)
	_det_nome = _etichetta("", &"Titolo", 25)
	_det_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nomi.add_child(_det_nome)
	_det_tipo = _etichetta("", &"Sottotitolo", 22)
	nomi.add_child(_det_tipo)
	contenuto.add_child(HSeparator.new())
	_det_testo = _etichetta("", &"", 24)
	_det_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenuto.add_child(_det_testo)
	_det_extra = _etichetta("", &"", 24)
	_det_extra.add_theme_color_override(&"font_color", COLORE_ORO)
	contenuto.add_child(_det_extra)
	# Confronto con quello che si indossa nello stesso posto: verde se migliora, rosso se peggiora.
	_det_confronto = RichTextLabel.new()
	_det_confronto.bbcode_enabled = true
	_det_confronto.fit_content = true
	_det_confronto.scroll_active = false
	_det_confronto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_det_confronto.add_theme_font_size_override(&"normal_font_size", 22)
	contenuto.add_child(_det_confronto)
	var spinta: Control = Control.new()
	spinta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenuto.add_child(spinta)
	_det_azione = Button.new()
	_det_azione.theme_type_variation = &"PulsanteOro"
	_det_azione.custom_minimum_size = Vector2(0, 80)
	_det_azione.pressed.connect(_azione_oggetto)
	contenuto.add_child(_det_azione)
	return riga


func _costruisci_banco() -> Control:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 20)

	var categorie: VBoxContainer = VBoxContainer.new()
	categorie.custom_minimum_size.x = 200
	categorie.add_theme_constant_override(&"separation", 10)
	riga.add_child(categorie)
	var gruppo: ButtonGroup = ButtonGroup.new()
	for nome: String in Crafting.CATEGORIES:
		var b: Button = Button.new()
		b.text = nome
		b.icon = ICONE_CATEGORIE.get(nome)
		b.expand_icon = true
		b.add_theme_constant_override(&"icon_max_width", 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_group = gruppo
		b.custom_minimum_size = Vector2(0, 76)
		b.add_theme_font_size_override(&"font_size", 26)
		b.pressed.connect(_scegli_categoria.bind(nome))
		_pulsanti_categorie[nome] = b
		categorie.add_child(b)

	var scorrimento: ScrollContainer = ScrollContainer.new()
	scorrimento.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorrimento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga.add_child(scorrimento)
	# Ricette a griglia di schede (icona grande e nome sotto), come i progetti di Frostborn.
	_lista_ricette = GridContainer.new()
	_lista_ricette.columns = COLONNE_RICETTE
	_lista_ricette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_ricette.add_theme_constant_override(&"h_separation", 8)
	_lista_ricette.add_theme_constant_override(&"v_separation", 8)
	scorrimento.add_child(_lista_ricette)

	var dettaglio: PanelContainer = PanelContainer.new()
	dettaglio.theme_type_variation = &"PannelloSemplice"
	dettaglio.custom_minimum_size.x = 360
	riga.add_child(dettaglio)
	var contenuto: VBoxContainer = VBoxContainer.new()
	contenuto.add_theme_constant_override(&"separation", 8)
	dettaglio.add_child(contenuto)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override(&"separation", 14)
	contenuto.add_child(testa)
	_ric_icona = _icona_grande()
	testa.add_child(_ric_icona)
	_ric_nome = _etichetta("", &"Titolo", 25)
	_ric_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ric_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testa.add_child(_ric_nome)
	_ric_testo = _etichetta("", &"Sottotitolo", 22)
	_ric_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenuto.add_child(_ric_testo)
	contenuto.add_child(HSeparator.new())
	_ric_ingredienti = VBoxContainer.new()
	_ric_ingredienti.add_theme_constant_override(&"separation", 2)
	contenuto.add_child(_ric_ingredienti)
	var spinta: Control = Control.new()
	spinta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenuto.add_child(spinta)
	_ric_messaggio = _etichetta("", &"", 22)
	_ric_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ric_messaggio.add_theme_color_override(&"font_color", COLORE_OK)
	contenuto.add_child(_ric_messaggio)
	_ric_crea = Button.new()
	_ric_crea.theme_type_variation = &"PulsanteOro"
	_ric_crea.text = "Crea"
	_ric_crea.icon = preload("res://assets/ui/icone/incudine.svg")
	_ric_crea.expand_icon = true
	_ric_crea.add_theme_constant_override(&"icon_max_width", 40)
	_ric_crea.custom_minimum_size = Vector2(0, 80)
	_ric_crea.pressed.connect(_crea)
	contenuto.add_child(_ric_crea)
	return riga


## Due griglie affiancate: zaino a sinistra, magazzino a destra. In mezzo, il pulsante per depositare
## in un colpo tutti i materiali. Toccando un oggetto si sposta tutta la pila dall'altra parte.
func _costruisci_magazzino() -> Control:
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 10)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override(&"separation", 20)
	colonna.add_child(riga)
	var parti: Array = []
	for lato: int in 2:
		var pannello: VBoxContainer = VBoxContainer.new()
		pannello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pannello.add_theme_constant_override(&"separation", 10)
		riga.add_child(pannello)
		var titolo: Label = _etichetta("", &"Titolo", 26)
		pannello.add_child(titolo)
		var scorrimento: ScrollContainer = ScrollContainer.new()
		scorrimento.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scorrimento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		pannello.add_child(scorrimento)
		var griglia: GridContainer = GridContainer.new()
		griglia.columns = 5
		griglia.add_theme_constant_override(&"h_separation", SPAZIO_SLOT)
		griglia.add_theme_constant_override(&"v_separation", SPAZIO_SLOT)
		scorrimento.add_child(griglia)
		parti.append([titolo, griglia])
		if lato == 0:
			riga.add_child(VSeparator.new())
	_titolo_mag_zaino = parti[0][0]
	_griglia_mag_zaino = parti[0][1]
	_titolo_mag = parti[1][0]
	_griglia_mag = parti[1][1]
	var piede: HBoxContainer = HBoxContainer.new()
	piede.add_theme_constant_override(&"separation", 16)
	colonna.add_child(piede)
	_mag_messaggio = _etichetta("", &"Sottotitolo", 22)
	_mag_messaggio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mag_messaggio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	piede.add_child(_mag_messaggio)
	_mag_deposita = Button.new()
	_mag_deposita.theme_type_variation = &"PulsanteOro"
	_mag_deposita.text = "Deposita i materiali"
	_mag_deposita.icon = preload("res://assets/ui/icone/forziere.svg")
	_mag_deposita.expand_icon = false
	_mag_deposita.add_theme_constant_override(&"icon_max_width", 40)
	_mag_deposita.custom_minimum_size = Vector2(320, 72)
	_mag_deposita.pressed.connect(_deposita_materiali)
	piede.add_child(_mag_deposita)
	return colonna


func _etichetta(testo: String, variante: StringName, dimensione: int) -> Label:
	var l: Label = Label.new()
	l.text = testo
	if variante != &"":
		l.theme_type_variation = variante
	l.add_theme_font_size_override(&"font_size", dimensione)
	return l


## Cornice e velo del colore della rarità sopra la casella (niente per gli oggetti comuni).
func _segna_rarita(casella: Button, item: ItemData) -> void:
	var visibile: bool = item != null and item.rarita > ItemData.Rarita.COMUNE
	if casella.has_meta(&"rombo"):
		_segna_rarita_rombo(casella, item, visibile)
		return
	var segno: Panel = casella.get_node_or_null(^"Rarita") as Panel
	if segno == null:
		if not visibile:
			return
		segno = Panel.new()
		segno.name = "Rarita"
		segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segno.set_anchors_preset(Control.PRESET_FULL_RECT)
		segno.offset_left = 4
		segno.offset_top = 4
		segno.offset_right = -4
		segno.offset_bottom = -4
		casella.add_child(segno)
	segno.visible = visibile
	if not visibile:
		return
	if not _stili_rarita.has(item.rarita):
		var stile: StyleBoxFlat = StyleBoxFlat.new()
		var colore: Color = item.colore_rarita()
		stile.bg_color = Color(colore, 0.14)
		stile.border_color = Color(colore, 0.85)
		stile.set_border_width_all(2)
		stile.set_corner_radius_all(12)
		_stili_rarita[item.rarita] = stile
	segno.add_theme_stylebox_override(&"panel", _stili_rarita[item.rarita])


## Colpi che restano alla copia nella casella `i` dello zaino: la prima casella con quell'oggetto è la copia in
## uso (GameState tiene l'usura per tipo), le altre sono nuove. -1 se l'oggetto non si consuma.
func _durata_slot(inv: Inventory, i: int) -> int:
	if i < 0 or i >= inv.slots.size():
		return -1
	var item: ItemData = inv.slots[i]["item"]
	if item == null or item.durabilita <= 0:
		return -1
	for j: int in i:
		if (inv.slots[j]["item"] as ItemData) == item:
			return item.durabilita
	return GameState.durabilita_rimasta(item.id)


## Barretta della durabilità in fondo alla casella (come in Frostborn): verde, poi gialla, rossa quando è quasi
## rotta. Due ColorRect, niente texture nuove.
func _segna_durata(casella: Button, item: ItemData, rimasta: int) -> void:
	var barra: Control = casella.get_node_or_null(^"Durata") as Control
	var visibile: bool = item != null and item.durabilita > 0 and rimasta >= 0
	if barra == null:
		if not visibile:
			return
		barra = ColorRect.new()
		barra.name = "Durata"
		(barra as ColorRect).color = Color(0.02, 0.03, 0.05, 0.8)
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dentro: bool = casella.has_meta(&"rombo")
		barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		barra.offset_left = 20 if dentro else 8
		barra.offset_right = -20 if dentro else -8
		barra.offset_top = -10 if not dentro else 2
		barra.offset_bottom = -5 if not dentro else 7
		var pieno: ColorRect = ColorRect.new()
		pieno.name = "Pieno"
		pieno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pieno.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		barra.add_child(pieno)
		casella.add_child(barra)
	barra.visible = visibile
	if not visibile:
		return
	var parte: float = clampf(float(rimasta) / float(item.durabilita), 0.0, 1.0)
	var pieno_rect: ColorRect = barra.get_node(^"Pieno") as ColorRect
	pieno_rect.anchor_right = parte
	pieno_rect.offset_right = 0
	pieno_rect.color = Color(0.42, 0.85, 0.42) if parte > 0.5 else (Color(0.98, 0.8, 0.3) if parte > 0.2 else Color(0.95, 0.35, 0.3))


## Sui rombi la rarità è un rombo col filo bianco tinto del colore della rarità.
func _segna_rarita_rombo(casella: Button, item: ItemData, visibile: bool) -> void:
	var segno: TextureRect = casella.get_node_or_null(^"Rarita") as TextureRect
	if segno == null:
		if not visibile:
			return
		segno = TextureRect.new()
		segno.name = "Rarita"
		segno.texture = ROMBO_FILO
		segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segno.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var bordo: float = (DIAGONALE_ROMBO - LATO_TOCCO_ROMBO) * 0.5 - 4.0
		segno.position = Vector2(-bordo, -bordo)
		segno.size = casella.custom_minimum_size + Vector2(bordo, bordo) * 2.0
		casella.add_child(segno)
	segno.visible = visibile
	if visibile:
		segno.self_modulate = Color(item.colore_rarita(), 0.9)


## Cornice a rombo: si disegna più grande del quadrato che si tocca (margini allargati), l'icona resta dritta.
func _stile_rombo(texture: Texture2D) -> StyleBoxTexture:
	var stile: StyleBoxTexture = StyleBoxTexture.new()
	stile.texture = texture
	var fuori: float = (DIAGONALE_ROMBO - LATO_TOCCO_ROMBO) * 0.5
	stile.expand_margin_left = fuori
	stile.expand_margin_right = fuori
	stile.expand_margin_top = fuori
	stile.expand_margin_bottom = fuori
	stile.set_content_margin_all(4.0)
	return stile


func _icona_grande() -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.custom_minimum_size = Vector2(88, 88)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.pivot_offset = Vector2(44, 44)
	return t


func _nuovo_slot() -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = &"Slot"
	b.custom_minimum_size = Vector2(LATO_SLOT, LATO_SLOT)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.toggle_mode = true
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	var quantita: Label = Label.new()
	quantita.name = "Quantita"
	quantita.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	quantita.offset_left = -50
	quantita.offset_top = -34
	quantita.offset_right = -10
	quantita.offset_bottom = -6
	quantita.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quantita.add_theme_font_size_override(&"font_size", 22)
	quantita.add_theme_constant_override(&"outline_size", 6)
	quantita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(quantita)
	return b


# ---------------------------------------------------------------- aggiornamento

func _adatta() -> void:
	if not is_inside_tree():
		return
	var margine: float = 20.0
	var sinistra: float = margine
	var destra: float = margine
	if OS.has_feature("mobile"):
		var finestra: Vector2i = DisplayServer.window_get_size()
		if finestra.x > 0:
			var area: Rect2i = DisplayServer.get_display_safe_area()
			var scala: float = get_viewport_rect().size.x / float(finestra.x)
			sinistra += area.position.x * scala
			destra += (finestra.x - area.end.x) * scala
	_margini.add_theme_constant_override(&"margin_left", roundi(sinistra))
	_margini.add_theme_constant_override(&"margin_right", roundi(destra))
	_margini.add_theme_constant_override(&"margin_top", 14)
	_margini.add_theme_constant_override(&"margin_bottom", 18)
	# Sui telefoni allungati entrano più colonne di oggetti.
	var albero: SceneTree = get_tree()
	await albero.process_frame
	if not is_inside_tree():
		return
	var larghezza: float = _scorrimento_borsa.size.x - 14.0
	_griglia.columns = maxi(4, floori((larghezza + SPAZIO_SLOT) / (LATO_SLOT + SPAZIO_SLOT)))
	_colonne_magazzino()
	if scheda == Scheda.MAGAZZINO:
		_aggiorna_magazzino()


func _aggiorna() -> void:
	match scheda:
		Scheda.ZAINO: _aggiorna_zaino()
		Scheda.BANCO: _aggiorna_banco()
		Scheda.MAGAZZINO: _aggiorna_magazzino()


func _colonne_magazzino() -> void:
	for griglia: GridContainer in [_griglia_mag_zaino, _griglia_mag]:
		var spazio: float = (griglia.get_parent() as Control).size.x - 14.0
		if spazio > 0.0:
			griglia.columns = maxi(3, floori((spazio + SPAZIO_SLOT) / (LATO_SLOT + SPAZIO_SLOT)))


func _al_campo() -> bool:
	return Spedizione.fase == Spedizione.Fase.ACCAMPAMENTO


## La scheda Magazzino c'è solo all'accampamento; se si parte mentre è aperta si torna allo zaino.
func _aggiorna_schede() -> void:
	var campo: bool = _al_campo()
	(_schede[Scheda.MAGAZZINO] as Control).visible = campo
	if not campo and scheda == Scheda.MAGAZZINO and visible:
		mostra_scheda(Scheda.ZAINO)


func _aggiorna_magazzino() -> void:
	var zaino: Inventory = GameState.inventory
	var posti: int = zaino.max_slots if zaino.max_slots > 0 else maxi(zaino.slots.size(), 24)
	_titolo_mag_zaino.text = "Zaino  %d / %d" % [zaino.slots.size(), posti]
	_riempi_griglia(_griglia_mag_zaino, zaino, posti, _sposta_dallo_zaino)
	var magazzino: Inventory = Spedizione.magazzino
	var colonne: int = maxi(_griglia_mag.columns, 1)
	var righe: int = maxi(ceili(float(magazzino.slots.size() + 1) / colonne), 4)
	var tipi: int = magazzino.slots.size()
	_titolo_mag.text = "Magazzino  ·  vuoto" if tipi == 0 else ("Magazzino  ·  %d %s" % [tipi, "oggetto" if tipi == 1 else "oggetti"])
	_riempi_griglia(_griglia_mag, magazzino, righe * colonne, _sposta_dal_magazzino)
	var materiali: bool = false
	for voce: Dictionary in zaino.slots:
		materiali = materiali or (voce["item"] as ItemData).category == ItemData.Category.MATERIALE
	_mag_deposita.disabled = not materiali


## Mostra `inventario` in `griglia` con `posti` caselle; toccando una casella piena si chiama `azione(indice)`.
func _riempi_griglia(griglia: GridContainer, inventario: Inventory, posti: int, azione: Callable) -> void:
	while griglia.get_child_count() < posti:
		var nuovo: Button = _nuovo_slot()
		nuovo.toggle_mode = false
		nuovo.pressed.connect(func() -> void: azione.call(nuovo.get_index()))
		griglia.add_child(nuovo)
	while griglia.get_child_count() > posti:
		var ultimo: Node = griglia.get_child(griglia.get_child_count() - 1)
		griglia.remove_child(ultimo)
		ultimo.queue_free()
	for i: int in posti:
		var b: Button = griglia.get_child(i) as Button
		var q: Label = b.get_node(^"Quantita") as Label
		if i < inventario.slots.size():
			var quante: int = inventario.slots[i]["quantity"]
			b.icon = (inventario.slots[i]["item"] as ItemData).icon
			b.disabled = false
			q.text = str(quante) if quante > 1 else ""
			_segna_rarita(b, inventario.slots[i]["item"])
		else:
			b.icon = null
			b.disabled = true
			q.text = ""
			_segna_rarita(b, null)


func _sposta_dallo_zaino(indice: int) -> void:
	if indice >= GameState.inventory.slots.size():
		return
	var voce: Dictionary = GameState.inventory.slots[indice]
	var oggetto: ItemData = voce["item"]
	var spostati: int = Spedizione.deposita(oggetto, int(voce["quantity"]))
	_esito_spostamento(oggetto, spostati, "Messo nel magazzino", "Non si può depositare qui")


func _sposta_dal_magazzino(indice: int) -> void:
	if indice >= Spedizione.magazzino.slots.size():
		return
	var voce: Dictionary = Spedizione.magazzino.slots[indice]
	var oggetto: ItemData = voce["item"]
	var spostati: int = Spedizione.preleva(oggetto, int(voce["quantity"]))
	_esito_spostamento(oggetto, spostati, "Preso", "Zaino pieno")


func _esito_spostamento(oggetto: ItemData, spostati: int, fatto: String, fallito: String) -> void:
	if spostati > 0:
		print("[gioco] magazzino: %s %d %s" % [fatto.to_lower(), spostati, oggetto.id])
		Impostazioni.vibra(15)
		_mag_messaggio.add_theme_color_override(&"font_color", COLORE_OK)
		_mag_messaggio.text = "%s: %s%s" % [fatto, oggetto.display_name, " ×%d" % spostati if spostati > 1 else ""]
	else:
		_mag_messaggio.add_theme_color_override(&"font_color", COLORE_MANCA)
		_mag_messaggio.text = fallito
	_aggiorna_magazzino()


func _deposita_materiali() -> void:
	var spostati: Array = Spedizione.deposita_bottino()
	var totale: int = 0
	for voce: Array in spostati:
		totale += int(voce[1])
	print("[gioco] magazzino: depositati %d materiali" % totale)
	Impostazioni.vibra(25)
	_mag_messaggio.add_theme_color_override(&"font_color", COLORE_OK if totale > 0 else COLORE_MANCA)
	_mag_messaggio.text = "Depositati %d materiali" % totale if totale > 0 else "Nessun materiale da depositare"
	_aggiorna_magazzino()


func _aggiorna_zaino() -> void:
	var inv: Inventory = GameState.inventory
	var totale: int = inv.max_slots if inv.max_slots > 0 else maxi(inv.slots.size(), 24)
	_titolo_borsa.text = "Zaino  %d / %d" % [inv.slots.size(), totale]
	_barra_borsa.value = float(inv.slots.size()) / float(maxi(totale, 1))
	_barra_borsa.modulate = Color(1.0, 0.55, 0.5) if totale - inv.slots.size() <= 2 else Color.WHITE
	_ordina.disabled = inv.slots.size() < 2
	if _indice_scelto >= inv.slots.size():
		_indice_scelto = -1
	while _griglia.get_child_count() < totale:
		var b: Button = _nuovo_slot()
		b.pressed.connect(_scegli_slot.bind(_griglia.get_child_count()))
		_griglia.add_child(b)
	while _griglia.get_child_count() > totale:
		var ultimo: Node = _griglia.get_child(_griglia.get_child_count() - 1)
		_griglia.remove_child(ultimo)
		ultimo.queue_free()
	for i: int in totale:
		var b: Button = _griglia.get_child(i) as Button
		var q: Label = b.get_node(^"Quantita") as Label
		if i < inv.slots.size():
			var item: ItemData = inv.slots[i]["item"]
			var quante: int = inv.slots[i]["quantity"]
			b.icon = item.icon
			b.disabled = false
			q.text = str(quante) if quante > 1 else ""
			_segna_rarita(b, item)
			_segna_durata(b, item, _durata_slot(inv, i))
		else:
			b.icon = null
			b.disabled = true
			q.text = ""
			_segna_rarita(b, null)
			_segna_durata(b, null, -1)
		b.set_pressed_no_signal(i == _indice_scelto)
	for slot: StringName in _slot_equip:
		var b: Button = _slot_equip[slot]
		var item: ItemData = _pezzo(slot)
		_segna_rarita(b, item)
		_segna_durata(b, item, GameState.durabilita_rimasta(item.id) if item != null else -1)
		b.icon = item.icon if item != null and item.icon != null else ICONE_SLOT[slot]
		b.modulate = Color.WHITE
		b.self_modulate = Color.WHITE if item != null else Color(1, 1, 1, 1)
		b.add_theme_color_override(&"icon_normal_color", Color.WHITE if item != null else Color(1, 1, 1, 0.22))
		b.add_theme_color_override(&"icon_pressed_color", Color.WHITE if item != null else Color(1, 1, 1, 0.35))
		b.add_theme_color_override(&"icon_hover_color", Color.WHITE if item != null else Color(1, 1, 1, 0.3))
		b.set_pressed_no_signal(slot == _equip_scelto)
	var attacco: int = _bonus(&"attacco")
	var difesa: int = _bonus(&"difesa")
	_statistiche.text = "Attacco  +%d\nDifesa  +%d" % [attacco, difesa]
	_aggiorna_dettaglio()


func _aggiorna_dettaglio() -> void:
	var item: ItemData = null
	var quante: int = 0
	var indossato: bool = false
	if _indice_scelto >= 0:
		item = GameState.inventory.slots[_indice_scelto]["item"]
		quante = GameState.inventory.count(item.id)
	elif _equip_scelto != &"":
		item = _pezzo(_equip_scelto)
		indossato = true
		if item == null:
			_det_contenuto.visible = false
			_det_vuoto.visible = true
			_det_vuoto.text = "%s: niente.\nIndossa un oggetto dallo zaino." % NOMI_SLOT[_equip_scelto]
			return
	_det_contenuto.visible = item != null
	_det_vuoto.visible = item == null
	_det_vuoto.text = "Tocca un oggetto per vederne i dettagli."
	if item == null:
		return
	_det_icona.texture = item.icon
	_det_nome.text = item.display_name
	var tipo: String = NOMI_CATEGORIE.get(item.category, "")
	if item.is_equippable():
		tipo = NOMI_SLOT.get(item.equip_slot, tipo)
	if item.rarita > ItemData.Rarita.COMUNE:
		tipo += "  ·  " + item.nome_rarita()
	_det_nome.add_theme_color_override(&"font_color", item.colore_rarita() if item.rarita > ItemData.Rarita.COMUNE else Color(0.95, 0.97, 0.98))
	_det_tipo.text = tipo + ("  ·  indossato" if indossato else ("  ·  x%d" % quante if quante > 1 else ""))
	_det_testo.text = item.description
	var righe: PackedStringArray = PackedStringArray()
	if item.attack_bonus != 0:
		righe.append("Attacco +%d" % item.attack_bonus)
	if item.defense_bonus != 0:
		righe.append("Difesa +%d" % item.defense_bonus)
	if item.critico_bonus != 0.0:
		righe.append("Critico +%d%%" % roundi(item.critico_bonus * 100.0))
	var durata: int = GameState.durabilita_rimasta(item.id) if indossato else _durata_slot(GameState.inventory, _indice_scelto)
	if durata >= 0 and item.durabilita > 0:
		righe.append("Durata %d / %d" % [durata, item.durabilita])
	if item.value > 0:
		righe.append("Valore %d monete" % item.value)
	_det_extra.text = "   ".join(righe)
	_det_confronto.text = _testo_confronto(item) if not indossato and item.is_equippable() else ""
	_det_confronto.visible = _det_confronto.text != ""
	_det_azione.visible = true
	_det_azione.disabled = false
	if indossato:
		_det_azione.text = "Togli"
	elif item.is_equippable():
		_det_azione.text = "Indossa"
	elif item.usable:
		_det_azione.text = "Usa"
	else:
		_det_azione.visible = false


## "Rispetto a Ascia del viandante: Attacco +4" in verde o "-2" in rosso; "Posto libero" se non si indossa niente lì.
func _testo_confronto(item: ItemData) -> String:
	var attuale: ItemData = _pezzo(item.equip_slot)
	if attuale == null:
		return "[color=#%s]Posto libero: indossalo subito[/color]%s" % [COLORE_OK.to_html(false), _avviso_due_mani(item)]
	var parti: PackedStringArray = PackedStringArray()
	for voce: Array in [["Attacco", item.attack_bonus - attuale.attack_bonus], ["Difesa", item.defense_bonus - attuale.defense_bonus]]:
		var diff: int = voce[1]
		if diff > 0:
			parti.append("%s [color=#%s]+%d[/color]" % [voce[0], COLORE_OK.to_html(false), diff])
		elif diff < 0:
			parti.append("%s [color=#%s]%d[/color]" % [voce[0], COLORE_MANCA.to_html(false), diff])
	var esito: String = "   ".join(parti) if not parti.is_empty() else "uguale"
	return "[color=#b8bec8]Rispetto a %s:[/color] %s%s" % [attuale.display_name, esito, _avviso_due_mani(item)]


## "A due mani: toglie lo scudo" se indossare l'arma manda via lo scudo (Spedizione libera da sola l'altro slot).
func _avviso_due_mani(item: ItemData) -> String:
	if item.equip_slot == &"arma" and item.get(&"due_mani") == true and _pezzo(&"scudo") != null:
		return "\n[color=#%s]A due mani: toglie lo scudo[/color]" % COLORE_ORO.to_html(false)
	var arma: ItemData = _pezzo(&"arma")
	if item.equip_slot == &"scudo" and arma != null and arma.get(&"due_mani") == true:
		return "\n[color=#%s]Toglie l'arma a due mani[/color]" % COLORE_ORO.to_html(false)
	return ""


func _aggiorna_banco() -> void:
	# La categoria scelta diventa d'oro, le altre restano di ferro.
	for nome: String in _pulsanti_categorie:
		var b: Button = _pulsanti_categorie[nome]
		b.set_pressed_no_signal(nome == _categoria)
		b.theme_type_variation = &"PulsanteOro" if nome == _categoria else &""
	for figlio: Node in _lista_ricette.get_children():
		_lista_ricette.remove_child(figlio)
		figlio.queue_free()
	var ricette: Array[RecipeData] = Crafting.available_recipes(_categoria)
	var scorta: Inventory = Crafting.scorta_campo()
	_ricette_chiuse = _da_imparare(ricette)
	if _ricetta_scelta == null or not (ricette.has(_ricetta_scelta) or _ricette_chiuse.has(_ricetta_scelta)):
		_ricetta_scelta = ricette[0] if not ricette.is_empty() else (_ricette_chiuse.keys()[0] if not _ricette_chiuse.is_empty() else null)
	for ricetta: RecipeData in ricette:
		var item: ItemData = ricetta.result_item()
		if item == null:
			continue
		var possibili: int = Crafting.max_crafts(ricetta, GameState.inventory, scorta)
		var quanti: String = " ×%d" % ricetta.result_amount if ricetta.result_amount > 1 else ""
		var b: Button = _scheda_ricetta(ricetta, item.display_name + quanti, possibili > 0)
		if possibili > 0:
			var segno: Label = _etichetta("Pronto" if possibili == 1 else "Pronto ×%d" % possibili, &"", 18)
			segno.add_theme_color_override(&"font_color", COLORE_OK)
			_in_fondo(segno)
			segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(segno)
		_lista_ricette.add_child(b)
	for ricetta: RecipeData in _ricette_chiuse:
		_lista_ricette.add_child(_riga_chiusa(ricetta, str(_ricette_chiuse[ricetta])))
	_aggiorna_ricetta()


## Le ricette della categoria che un incarico non ancora finito insegnerà (Incarichi.ricette_da_imparare),
## nell'ordine della catena: si vedono in grigio, così si sa cosa c'è da conquistare.
func _da_imparare(aperte: Array[RecipeData]) -> Dictionary:
	var chiuse: Dictionary = {}
	var incarichi: Node = get_node_or_null(^"/root/Incarichi")
	if incarichi == null or not incarichi.has_method(&"ricette_da_imparare"):
		return chiuse
	for voce: Dictionary in incarichi.call(&"ricette_da_imparare"):
		var ricetta: RecipeData = Crafting.get_recipe(StringName(str(voce.get("ricetta", ""))))
		if ricetta == null or ricetta.category != _categoria or aperte.has(ricetta) or chiuse.has(ricetta) or ricetta.result_item() == null:
			continue
		chiuse[ricetta] = str(voce.get("titolo", ""))
	return chiuse


func _riga_chiusa(ricetta: RecipeData, titolo: String) -> Button:
	var item: ItemData = ricetta.result_item()
	var b: Button = _scheda_ricetta(ricetta, item.display_name, false)
	b.set_meta(&"si_impara_con", titolo)
	b.add_theme_color_override(&"icon_normal_color", Color(1, 1, 1, 0.35))
	b.add_theme_color_override(&"icon_pressed_color", Color(1, 1, 1, 0.35))
	b.add_theme_color_override(&"icon_hover_color", Color(1, 1, 1, 0.35))
	var segno: Label = _etichetta("Da imparare", &"", 18)
	segno.add_theme_color_override(&"font_color", COLORE_CHIUSA)
	_in_fondo(segno)
	b.add_child(segno)
	return b


## Scritta piccola in fondo alla scheda ("Pronto", "Da imparare"), sotto il nome.
func _in_fondo(segno: Label) -> void:
	segno.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	segno.offset_top = -30
	segno.offset_bottom = -6
	segno.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	segno.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Scheda di una ricetta: icona grande in alto, nome sotto (grigio se non la puoi ancora creare).
func _scheda_ricetta(ricetta: RecipeData, testo: String, pronta: bool) -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = &"Slot"
	b.toggle_mode = true
	b.custom_minimum_size = SCHEDA_RICETTA
	b.icon = ricetta.result_item().icon
	b.expand_icon = false
	b.add_theme_constant_override(&"icon_max_width", 72)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override(&"font_size", 21)
	b.add_theme_constant_override(&"h_separation", 4)
	b.text = testo
	var colore: Color = Color(0.93, 0.96, 0.97) if pronta else Color(0.6, 0.62, 0.66)
	for chiave: StringName in [&"font_color", &"font_pressed_color", &"font_hover_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(chiave, colore)
	b.set_pressed_no_signal(ricetta == _ricetta_scelta)
	b.pressed.connect(_scegli_ricetta.bind(ricetta))
	return b


func _aggiorna_ricetta() -> void:
	for figlio: Node in _ric_ingredienti.get_children():
		_ric_ingredienti.remove_child(figlio)
		figlio.queue_free()
	var ricetta: RecipeData = _ricetta_scelta
	var item: ItemData = ricetta.result_item() if ricetta != null else null
	_ric_crea.visible = item != null
	if item == null:
		_ric_icona.texture = null
		_ric_nome.text = "Nessuna ricetta"
		_ric_testo.text = "Le ricette di questa categoria si imparano viaggiando."
		return
	_ric_icona.texture = item.icon
	_ric_nome.text = item.display_name + (" ×%d" % ricetta.result_amount if ricetta.result_amount > 1 else "")
	var chiusa: bool = _ricette_chiuse.has(ricetta)
	_ric_testo.text = ("Si impara con l'incarico \"%s\"." % str(_ricette_chiuse[ricetta])) if chiusa else item.description
	_ric_crea.visible = not chiusa
	var scorta: Inventory = Crafting.scorta_campo()
	_ric_ingredienti.add_child(_etichetta("Servono (zaino + magazzino)" if scorta != null else "Servono (nello zaino)", &"Sottotitolo", 22))
	for id: Variant in ricetta.ingredients:
		var ingrediente: ItemData = ItemDatabase.get_item(StringName(str(id)))
		var serve: int = int(ricetta.ingredients[id])
		var ho: int = Crafting.conta(StringName(str(id)), GameState.inventory, scorta)
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override(&"separation", 10)
		var t: TextureRect = TextureRect.new()
		t.custom_minimum_size = Vector2(40, 40)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture = ingrediente.icon if ingrediente != null else null
		r.add_child(t)
		var nome: Label = _etichetta(ingrediente.display_name if ingrediente != null else String(str(id)), &"", 22)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(nome)
		var conto: Label = _etichetta("%d / %d" % [ho, serve], &"", 22)
		conto.add_theme_color_override(&"font_color", COLORE_OK if ho >= serve else COLORE_MANCA)
		r.add_child(conto)
		_ric_ingredienti.add_child(r)
		# Per quello che manca: dove lo si trova (dai file dati), sotto il nome.
		if ho < serve:
			var dove: String = DoveSiTrova.testo(StringName(str(id)))
			if dove != "":
				var riga: Label = _etichetta(dove, &"", 18)
				riga.add_theme_color_override(&"font_color", COLORE_CHIUSA)
				riga.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				riga.custom_minimum_size.x = 0
				var margine: MarginContainer = MarginContainer.new()
				margine.add_theme_constant_override(&"margin_left", 50)
				margine.add_child(riga)
				_ric_ingredienti.add_child(margine)
	_ric_crea.disabled = chiusa or not Crafting.can_craft(ricetta, GameState.inventory, scorta)


# ---------------------------------------------------------------- azioni

func _scegli_slot(indice: int) -> void:
	_equip_scelto = &""
	_indice_scelto = indice if indice != _indice_scelto else -1
	Impostazioni.vibra(10)
	_aggiorna_zaino()


func _scegli_equip(slot: StringName) -> void:
	_indice_scelto = -1
	_equip_scelto = slot if slot != _equip_scelto else &""
	Impostazioni.vibra(10)
	_aggiorna_zaino()


func _azione_oggetto() -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(&"player")
	if _equip_scelto != &"":
		if _togli(_equip_scelto):
			print("[gioco] tolto dall'equipaggiamento: ", _equip_scelto)
		_equip_scelto = &""
	elif _indice_scelto >= 0:
		var item: ItemData = GameState.inventory.slots[_indice_scelto]["item"]
		if item.is_equippable():
			if _equipaggia(_indice_scelto):
				print("[gioco] indossato: ", item.id)
				_equip_scelto = item.equip_slot
				_indice_scelto = -1
		elif item.usable:
			if GameState.inventory.use_slot(_indice_scelto, giocatore):
				print("[gioco] usato: ", item.id)
			else:
				_det_tipo.text = "Non serve adesso"
	Impostazioni.vibra(20)
	_aggiorna_zaino()


func _scegli_categoria(nome: String) -> void:
	_categoria = nome
	_ricetta_scelta = null
	_ric_messaggio.text = ""
	Impostazioni.vibra(10)
	_aggiorna_banco()


func _scegli_ricetta(ricetta: RecipeData) -> void:
	_ricetta_scelta = ricetta
	_ric_messaggio.text = ""
	Impostazioni.vibra(10)
	_aggiorna_banco()


func _crea() -> void:
	var ricetta: RecipeData = _ricetta_scelta
	if ricetta == null or _ricette_chiuse.has(ricetta):
		return
	var scorta: Inventory = Crafting.scorta_campo()
	var zaino_prima: int = GameState.inventory.count(ricetta.result)
	if Crafting.craft(ricetta, GameState.inventory, scorta):
		print("[gioco] creato: ", ricetta.result)
		var nel_magazzino: bool = GameState.inventory.count(ricetta.result) - zaino_prima < ricetta.result_amount
		Impostazioni.vibra(40)
		_aggiorna_banco()
		_ric_messaggio.add_theme_color_override(&"font_color", COLORE_OK)
		_ric_messaggio.text = "Creato: %s%s" % [ricetta.result_item().display_name, " (nel magazzino)" if nel_magazzino else ""]
		_ric_icona.scale = Vector2.ONE * 1.3
		create_tween().tween_property(_ric_icona, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	else:
		_ric_messaggio.add_theme_color_override(&"font_color", COLORE_MANCA)
		_ric_messaggio.text = "Mancano ingredienti" if not Crafting.can_craft(ricetta, GameState.inventory, scorta) else "Zaino pieno"
