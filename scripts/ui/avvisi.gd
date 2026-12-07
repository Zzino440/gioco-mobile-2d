class_name Avvisi
extends Control
## Avvisi e notifiche di gioco, sempre leggibili anche sulla neve (fondo scuro e filo d'oro):
## - banner in alto al centro: `Interfaccia.avviso("Testo", secondi, "riga piccola")`. Se ne arriva uno mentre
##   un altro è a schermo, aspetta il suo turno (al massimo MAX_CODA);
## - notifiche "+3 Legno" a sinistra, nel colore della rarità, ogni volta che qualcosa entra nello zaino;
## - "Ora puoi creare: …" quando una ricetta diventa possibile;
## - conto alla rovescia della barca con una barra, durante l'estrazione;
## - i messaggi della spedizione (partenza, ritorno col bottino, caduta).
## Sta nel gruppo "ui_spedizione", così i messaggi provvisori di comandi_spedizione.gd spariscono.
## Mentre il gioco è in pausa (zaino, bottino, menu) resta nascosto: quello che arriva intanto si vede dopo.

const GRUPPO_UI_SPEDIZIONE: StringName = &"ui_spedizione"
## Distanza dall'alto del banner: sotto la riga di vita, zaino e minimappa.
const ALTO_BANNER: float = 112.0
## Le notifiche degli oggetti partono da qui (sotto l'obiettivo del tutorial) e scendono.
const ALTO_NOTIFICHE: float = 240.0
## Spazio lasciato a destra per minimappa, zaino e menu quando il banner si sposta accanto all'obiettivo.
const MARGINE_MINIMAPPA: float = 330.0
const LARGHEZZA_MINIMA_BANNER: float = 380.0
const MAX_NOTIFICHE: int = 3
const MAX_CODA: int = 3
const DURATA_NOTIFICA: float = 2.6
## Appena si entra in gioco (nuova partita, caricamento) gli oggetti iniziali non fanno notifica.
const SILENZIO_INIZIALE: float = 1.0
const COLORE_TESTO: Color = Color(0.93, 0.96, 0.97)
const COLORE_ACCENTO: Color = Color(0.37, 0.84, 0.9)
## Cornici in stile "ghiaccio" generate da tools/genera_ui.py.
const TEXTURE_BANNER: Texture2D = preload("res://assets/ui/cornici/banner.png")
const TEXTURE_STRISCIA: Texture2D = preload("res://assets/ui/cornici/striscia.png")
const COLORE_ORO: Color = Color(0.98, 0.84, 0.52)
const COLORE_PERICOLO: Color = Color(1.0, 0.55, 0.45)

var _stile: StyleBoxTexture
var _stile_striscia: StyleBoxTexture
var _banner: PanelContainer
var _banner_testo: Label
var _banner_sotto: Label
var _banner_tempo: float = 0.0
var _uscita_banner: Tween
var _coda: Array[Dictionary] = []
var _barca: PanelContainer
var _barca_testo: Label
var _barca_barra: ProgressBar
var _barca_tempo: float = 0.0
var _colonna: VBoxContainer
## Notifiche degli oggetti in attesa che il gioco riprenda: [ItemData, quantità].
var _da_mostrare: Array = []
var _silenzio: float = SILENZIO_INIZIALE
var _ricette_pronte: Dictionary = {}
var _ricette_da_controllare: bool = false
var _in_gioco: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(GRUPPO_UI_SPEDIZIONE)
	# Banner e barra di estrazione: fascia scura che sfuma ai lati, due righe azzurre sopra e sotto.
	_stile = StyleBoxTexture.new()
	_stile.texture = TEXTURE_BANNER
	_stile.texture_margin_left = 120
	_stile.texture_margin_right = 120
	_stile.texture_margin_top = 8
	_stile.texture_margin_bottom = 8
	_stile.content_margin_left = 40
	_stile.content_margin_right = 40
	_stile.content_margin_top = 12
	_stile.content_margin_bottom = 14
	# Notifiche degli oggetti: striscia scura con la barretta azzurra a sinistra, che sfuma a destra.
	_stile_striscia = StyleBoxTexture.new()
	_stile_striscia.texture = TEXTURE_STRISCIA
	_stile_striscia.texture_margin_left = 8
	_stile_striscia.texture_margin_right = 96
	_stile_striscia.content_margin_left = 16
	_stile_striscia.content_margin_right = 56
	_stile_striscia.content_margin_top = 6
	_stile_striscia.content_margin_bottom = 6
	_costruisci_banner()
	_costruisci_barca()
	_colonna = VBoxContainer.new()
	_colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_colonna.add_theme_constant_override(&"separation", 8)
	add_child(_colonna)
	get_viewport().size_changed.connect(_disponi)
	_disponi()
	GameState.inventory.item_added.connect(_su_oggetto_aggiunto)
	GameState.inventory.changed.connect(func() -> void: _ricette_da_controllare = true)
	Spedizione.magazzino.changed.connect(func() -> void: _ricette_da_controllare = true)
	Spedizione.partita.connect(_su_partita)
	Spedizione.corno_interrotto.connect(func(_z: StringName) -> void: avviso("Ti sei allontanato", 3.5, "Il corno va suonato di nuovo"))
	Spedizione.estrazione_in_corso.connect(_su_estrazione)
	Spedizione.rientrata.connect(_su_rientro)
	Spedizione.caduta.connect(_su_caduta)


## Mostra un banner in alto al centro. `sotto` è una seconda riga più piccola (facoltativa).
func avviso(testo: String, secondi: float = 3.0, sotto: String = "", colore: Color = COLORE_TESTO) -> void:
	var voce: Dictionary = {"testo": testo, "secondi": secondi, "sotto": sotto, "colore": colore}
	if _banner_tempo <= 0.0:
		_mostra_banner(voce)
	elif _banner_testo.text == testo:
		_banner_tempo = maxf(_banner_tempo, secondi)
	elif _coda.size() < MAX_CODA:
		_coda.append(voce)


## Testo del banner a schermo ("" se non c'è): per le prove.
func testo_banner() -> String:
	return _banner_testo.text if _banner.visible else ""


## Quante notifiche di oggetti sono a schermo: per le prove.
func notifiche_visibili() -> int:
	return _colonna.get_child_count()


## Entrando in gioco (lo chiama l'Interfaccia): niente notifiche per gli oggetti iniziali.
func entra_in_gioco() -> void:
	_in_gioco = true
	_silenzio = SILENZIO_INIZIALE
	_da_mostrare.clear()
	_coda.clear()
	_banner_tempo = 0.0
	_banner.hide()
	_barca.hide()
	for figlio: Node in _colonna.get_children():
		figlio.queue_free()
	_ricette_pronte = _calcola_ricette_pronte()
	_ricette_da_controllare = false


func esci_dal_gioco() -> void:
	_in_gioco = false


func _process(delta: float) -> void:
	var fermo: bool = get_tree().paused
	visible = not fermo
	if _silenzio > 0.0:
		_silenzio -= delta
		if _silenzio <= 0.0:
			_ricette_pronte = _calcola_ricette_pronte()
			_ricette_da_controllare = false
	if fermo:
		return
	if _ricette_da_controllare and _silenzio <= 0.0:
		_ricette_da_controllare = false
		_controlla_ricette()
	if not _da_mostrare.is_empty():
		for voce: Array in _da_mostrare:
			_notifica(voce[0], voce[1])
		_da_mostrare.clear()
	_scadenze(delta)
	if _banner_tempo > 0.0:
		_banner_tempo -= delta
		if _banner_tempo <= 0.0:
			if _coda.is_empty():
				_uscita_banner = create_tween()
				_uscita_banner.tween_property(_banner, "modulate:a", 0.0, 0.3)
				_uscita_banner.tween_callback(_banner.hide)
			else:
				_mostra_banner(_coda.pop_front())
	if _barca.visible:
		_barca_tempo -= delta
		if _barca_tempo <= 0.0:
			_barca.hide()
			_disponi()


# ---------------------------------------------------------------- costruzione

func _costruisci_banner() -> void:
	_banner = PanelContainer.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override(&"panel", _stile)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonna.add_theme_constant_override(&"separation", 0)
	_banner.add_child(colonna)
	_banner_testo = _etichetta(28)
	colonna.add_child(_banner_testo)
	_banner_sotto = _etichetta(21)
	_banner_sotto.add_theme_color_override(&"font_color", Color(0.78, 0.8, 0.84))
	colonna.add_child(_banner_sotto)
	_banner.hide()
	add_child(_banner)


func _costruisci_barca() -> void:
	_barca = PanelContainer.new()
	_barca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barca.add_theme_stylebox_override(&"panel", _stile)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonna.add_theme_constant_override(&"separation", 6)
	_barca.add_child(colonna)
	_barca_testo = _etichetta(26)
	colonna.add_child(_barca_testo)
	_barca_barra = ProgressBar.new()
	_barca_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barca_barra.show_percentage = false
	_barca_barra.custom_minimum_size = Vector2(0, 14)
	_barca_barra.max_value = 1.0
	colonna.add_child(_barca_barra)
	_barca.hide()
	add_child(_barca)


func _etichetta(dimensione: int) -> Label:
	var l: Label = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", dimensione)
	l.add_theme_color_override(&"font_color", COLORE_TESTO)
	return l


## Rimette a posto banner e notifiche (es. quando compare o sparisce l'obiettivo del tutorial).
func ridisponi() -> void:
	_disponi()


func _disponi() -> void:
	var area: Vector2 = get_viewport_rect().size
	var larghezza: float = clampf(area.x - 600.0, 420.0, 700.0)
	var x: float = (area.x - larghezza) * 0.5
	var alto: float = ALTO_BANNER
	# L'obiettivo del tutorial sta a sinistra alla stessa altezza: il banner si sposta alla sua destra
	# (più stretto) o, se non c'è posto, sotto di lui.
	var obiettivo: Rect2 = _rettangolo_obiettivo()
	if obiettivo.size.x > 0.0 and x < obiettivo.end.x + 16.0:
		var destra: float = area.x - MARGINE_MINIMAPPA
		var libera: float = destra - (obiettivo.end.x + 16.0)
		if libera >= LARGHEZZA_MINIMA_BANNER:
			x = obiettivo.end.x + 16.0
			larghezza = minf(larghezza, libera)
		else:
			alto = obiettivo.end.y + 10.0
	# Le scritte che vanno a capo hanno bisogno di una larghezza fissa, altrimenti il riquadro cresce in altezza.
	var interno: float = larghezza - _stile.content_margin_left - _stile.content_margin_right
	for l: Label in [_barca_testo, _banner_testo, _banner_sotto]:
		l.custom_minimum_size.x = interno
	_barca.reset_size()
	_banner.reset_size()
	_barca.position = Vector2(x, alto)
	_banner.position = Vector2(x, alto + (_barca.size.y + 10.0 if _barca.visible else 0.0))
	_colonna.position = Vector2(20.0 + _margine_sinistro(), ALTO_NOTIFICHE)


## Il riquadro dell'obiettivo del tutorial (BarraStato, %Obiettivo) se è visibile, altrimenti vuoto.
func _rettangolo_obiettivo() -> Rect2:
	var barra: Node = get_parent().get(&"hud") if get_parent() != null else null
	var etichetta: Control = barra.get_node_or_null(^"%Obiettivo") as Control if barra != null else null
	if etichetta == null or not etichetta.is_visible_in_tree():
		return Rect2()
	return etichetta.get_global_rect()


## Sui telefoni con il foro della fotocamera a sinistra le notifiche si spostano dentro l'area sicura.
func _margine_sinistro() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var finestra: Vector2i = DisplayServer.window_get_size()
	if finestra.x <= 0:
		return 0.0
	return DisplayServer.get_display_safe_area().position.x * get_viewport_rect().size.x / float(finestra.x)


func _mostra_banner(voce: Dictionary) -> void:
	if _uscita_banner != null and _uscita_banner.is_valid():
		_uscita_banner.kill()
	_banner_testo.text = voce["testo"]
	_banner_testo.add_theme_color_override(&"font_color", voce["colore"])
	_banner_sotto.text = voce["sotto"]
	_banner_sotto.visible = voce["sotto"] != ""
	_banner_tempo = voce["secondi"]
	_banner.show()
	_disponi()
	_banner.modulate.a = 0.0
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(0.92, 0.92)
	var t: Tween = create_tween().set_parallel()
	t.tween_property(_banner, "modulate:a", 1.0, 0.18)
	t.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- notifiche degli oggetti

func _su_oggetto_aggiunto(oggetto: ItemData, quantita: int) -> void:
	if not _in_gioco or _silenzio > 0.0 or oggetto == null or quantita <= 0:
		return
	for voce: Array in _da_mostrare:
		if voce[0] == oggetto:
			voce[1] += quantita
			return
	_da_mostrare.append([oggetto, quantita])


func _notifica(oggetto: ItemData, quantita: int) -> void:
	# Lo stesso oggetto ancora a schermo: si aggiorna il numero invece di aggiungere una riga.
	for riga: Node in _colonna.get_children():
		if riga.get_meta(&"oggetto", null) == oggetto and not riga.get_meta(&"uscita", false):
			var totale: int = int(riga.get_meta(&"quantita")) + quantita
			riga.set_meta(&"quantita", totale)
			(riga.get_node(^"Riga/Testo") as Label).text = _testo_notifica(oggetto, totale)
			riga.set_meta(&"tempo", DURATA_NOTIFICA)
			_rimbalza(riga as Control)
			return
	while _colonna.get_child_count() >= MAX_NOTIFICHE:
		var vecchia: Node = _colonna.get_child(0)
		_colonna.remove_child(vecchia)
		vecchia.queue_free()
	var pannello: PanelContainer = PanelContainer.new()
	pannello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pannello.add_theme_stylebox_override(&"panel", _stile_striscia)
	pannello.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pannello.set_meta(&"oggetto", oggetto)
	pannello.set_meta(&"quantita", quantita)
	pannello.set_meta(&"tempo", DURATA_NOTIFICA)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.name = "Riga"
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_theme_constant_override(&"separation", 10)
	pannello.add_child(riga)
	var icona: TextureRect = TextureRect.new()
	icona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icona.custom_minimum_size = Vector2(38, 38)
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icona.texture = oggetto.icon
	riga.add_child(icona)
	var testo: Label = Label.new()
	testo.name = "Testo"
	testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testo.add_theme_font_size_override(&"font_size", 24)
	testo.add_theme_color_override(&"font_color", oggetto.colore_rarita())
	testo.text = _testo_notifica(oggetto, quantita)
	riga.add_child(testo)
	_colonna.add_child(pannello)
	pannello.modulate.a = 0.0
	pannello.position.x = -40.0
	var t: Tween = pannello.create_tween().set_parallel()
	t.tween_property(pannello, "modulate:a", 1.0, 0.15)
	t.tween_property(pannello, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _testo_notifica(oggetto: ItemData, quantita: int) -> String:
	return "+%d  %s" % [quantita, oggetto.display_name]


func _rimbalza(nodo: Control) -> void:
	nodo.pivot_offset = Vector2(0, nodo.size.y * 0.5)
	nodo.scale = Vector2(1.08, 1.08)
	nodo.create_tween().tween_property(nodo, "scale", Vector2.ONE, 0.18)


## Ogni notifica conta il suo tempo (si azzera se lo stesso oggetto arriva di nuovo), poi svanisce.
func _scadenze(delta: float) -> void:
	for pannello: Node in _colonna.get_children():
		if pannello.get_meta(&"uscita", false):
			continue
		var tempo: float = float(pannello.get_meta(&"tempo")) - delta
		pannello.set_meta(&"tempo", tempo)
		if tempo <= 0.0:
			pannello.set_meta(&"uscita", true)
			var t: Tween = pannello.create_tween()
			t.tween_property(pannello, "modulate:a", 0.0, 0.35)
			t.tween_callback(pannello.queue_free)


# ---------------------------------------------------------------- ricette

func _calcola_ricette_pronte() -> Dictionary:
	var pronte: Dictionary = {}
	var scorta: Inventory = Crafting.scorta_campo()
	for ricetta: RecipeData in Crafting.available_recipes():
		if Crafting.can_craft(ricetta, GameState.inventory, scorta):
			pronte[ricetta.id] = true
	return pronte


func _controlla_ricette() -> void:
	var pronte: Dictionary = _calcola_ricette_pronte()
	for id: Variant in pronte:
		if _ricette_pronte.has(id):
			continue
		var ricetta: RecipeData = Crafting.get_recipe(StringName(str(id)))
		var oggetto: ItemData = ricetta.result_item() if ricetta != null else null
		if oggetto != null:
			avviso("Ora puoi creare: %s" % oggetto.display_name, 3.5, "Zaino › Banco da lavoro", COLORE_ORO)
	_ricette_pronte = pronte


# ---------------------------------------------------------------- spedizione

func _su_partita(zona: StringName) -> void:
	var nome: String = str(Spedizione.dati_zona(zona).get("nome", String(zona)))
	var sotto: String = "Zona protetta: cadendo non perdi niente" if Spedizione.morte_protetta(zona) else "Se cadi perdi lo zaino: torna con la barca"
	avviso(nome, 4.0, sotto, COLORE_ORO)


func _su_estrazione(rimasti: float, totale: float, vicino: bool) -> void:
	var era_nascosta: bool = not _barca.visible
	_barca_tempo = 1.0
	if vicino:
		_barca_testo.text = "Resisti! La barca arriva tra %d s" % ceili(rimasti)
		_barca_testo.add_theme_color_override(&"font_color", COLORE_TESTO)
	else:
		_barca_testo.text = "Torna vicino alla pietra o la barca non ti aspetta!"
		_barca_testo.add_theme_color_override(&"font_color", COLORE_PERICOLO)
	_barca_barra.value = 1.0 - clampf(rimasti / maxf(totale, 0.01), 0.0, 1.0)
	if era_nascosta:
		_barca.show()
		_disponi()


func _su_rientro(riepilogo: Dictionary) -> void:
	_barca.hide()
	_disponi()
	var bottino: Array = riepilogo.get("bottino", [])
	if bottino.is_empty():
		avviso("Sei tornato all'accampamento", 3.0)
		return
	var parti: PackedStringArray = PackedStringArray()
	for voce: Array in bottino.slice(0, 3):
		var oggetto: ItemData = ItemDatabase.get_item(StringName(voce[0]))
		parti.append("%d %s" % [int(voce[1]), oggetto.display_name if oggetto != null else str(voce[0])])
	if bottino.size() > 3:
		parti.append("e altro")
	avviso("Bottino portato a casa!", 5.0, "%s · i materiali sono nel magazzino del campo" % ", ".join(parti), COLORE_ORO)


func _su_caduta(esito: Dictionary) -> void:
	if bool(esito.get("protetta", true)):
		return
	if bool(esito.get("sacco", false)):
		avviso("Hai perso zaino ed equipaggiamento", 6.0, "Il sacco ti aspetta dove sei caduto", COLORE_PERICOLO)
