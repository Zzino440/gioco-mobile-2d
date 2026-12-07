class_name SchermataMappa
extends Control
## Mappa del mondo a tutto schermo: la pergamena illustrata (assets/ui/mappa_mondo.png, tools/genera_mappa_mondo.py)
## con un segnaposto per zona, colorato per rischio (verde, arancione, rossa; grigio con la chiave se chiusa).
## Toccando una zona a destra si apre la sua scheda: rischio, descrizione, equipaggiamento consigliato, materiali,
## segreti trovati e il pulsante per viaggiare (pochi secondi di viaggio, poi la scena della zona).
##
## Legge solo l'autoload `Mondo` (zone(), scheda(id), giocabile(id), segnale zona_sbloccata): contratto in
## docs/spedizione.md. Sta nel gruppo "ui_mondo" con `apri_mappa()`; la apre Interfaccia.apri_mappa()
## (tocco sulla minimappa o "Mappa del mondo" nel menu di pausa). Il gioco resta in pausa mentre è aperta,
## e il 3D dietro si spegne (la pergamena copre tutto).

signal chiusa

const GRUPPO: StringName = &"ui_mondo"
const PERGAMENA: Texture2D = preload("res://assets/ui/mappa_mondo.png")
## Segni delle zone a rombo, come le caselle dell'equipaggiamento (stile Frostborn).
const DISCO: Texture2D = preload("res://assets/ui/cornici/rombo.png")
const FILO: Texture2D = preload("res://assets/ui/cornici/rombo_filo.png")
const ICONA_CHIAVE: Texture2D = preload("res://assets/ui/icone/chiave.svg")
const ICONA_SEGRETI: Texture2D = preload("res://assets/ui/icone/stella.svg")
const ICONA_QUI: Texture2D = preload("res://assets/ui/icone/elmo.svg")
const COLORI: Dictionary = {
	"verde": Color(0.42, 0.8, 0.42),
	"arancione": Color(0.98, 0.62, 0.22),
	"rossa": Color(0.92, 0.28, 0.24),
}
const COLORE_CHIUSA: Color = Color(0.78, 0.8, 0.84)
const NOMI_RISCHIO: Dictionary = {
	"verde": "Zona sicura",
	"arancione": "Rischio medio",
	"rossa": "Zona pericolosa",
}
const LATO_SEGNO: float = 68.0
const LARGHEZZA_SCHEDA: float = 420.0
## Durata del viaggio: abbastanza per leggere dove si va, poi si carica la zona.
const SECONDI_VIAGGIO: float = 1.6

## Zona scelta (la scheda a destra mostra lei).
var scelta: StringName = &""
## Zone aperte mentre la mappa era chiusa: alla prossima apertura il loro segno pulsa con "Nuova!".
var nuove: Array[StringName] = []

var _pergamena: TextureRect
var _segni: Control
var _bottoni: Dictionary = {}
var _scheda: PanelContainer
var _s_nome: Label
var _s_rischio: Label
var _s_protetta: Label
var _s_testo: Label
var _s_consigliato: Label
var _s_materiali: HBoxContainer
var _s_segreti: Label
var _s_azione: Button
var _s_sblocco: Label
var _viaggio: Control
var _viaggio_testo: Label
var _viaggio_barra: ProgressBar
var _stile_pillola: StyleBoxEmpty
var _tempo: float = 0.0
var _in_viaggio: bool = false


func _ready() -> void:
	add_to_group(GRUPPO)
	theme = preload("res://assets/ui/tema_invernale.tres")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_costruisci()
	get_viewport().size_changed.connect(_disponi)
	var mondo: Node = get_node_or_null(^"/root/Mondo")
	if mondo != null:
		mondo.connect(&"zona_sbloccata", func(id: StringName) -> void:
			if not nuove.has(id):
				nuove.append(id))
	visibility_changed.connect(func() -> void:
		if not visible:
			get_viewport().disable_3d = false)
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	_tempo += delta
	# I segni delle zone nuove e di quella dove si è pulsano piano.
	for id: StringName in _bottoni:
		var segno: Control = _bottoni[id]
		var anello: Control = segno.get_node(^"Anello")
		var pulsa: bool = nuove.has(id) or id == zona_attuale()
		anello.visible = pulsa
		if pulsa:
			var t: float = fmod(_tempo, 1.4) / 1.4
			anello.scale = Vector2.ONE * (1.0 + t * 0.7)
			anello.modulate.a = 0.8 * (1.0 - t)


## Per il gruppo "ui_mondo".
func apri_mappa() -> void:
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia != null and interfaccia.has_method(&"apri_mappa") and not visible:
		interfaccia.call(&"apri_mappa")
	else:
		apri()


func apri() -> void:
	_in_viaggio = false
	_viaggio.hide()
	_aggiorna_segni()
	if scelta == &"" or not _bottoni.has(scelta):
		scelta = zona_attuale() if _bottoni.has(zona_attuale()) else (Mondo.zone()[0] if not Mondo.zone().is_empty() else &"")
	if not nuove.is_empty():
		scelta = nuove[-1]
	show()
	get_viewport().disable_3d = true
	_disponi()
	_mostra_scheda(scelta)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	var albero: SceneTree = get_tree()
	await albero.process_frame
	if visible:
		_segnala_posizioni()


func chiudi() -> void:
	if not visible or _in_viaggio:
		return
	nuove.clear()
	hide()
	chiusa.emit()


## La zona della scena in cui si è adesso (la sua "scena" in data/zone/), o la zona della spedizione.
func zona_attuale() -> StringName:
	if Spedizione.in_spedizione():
		return Spedizione.zona
	var scena: Node = get_tree().current_scene if is_inside_tree() else null
	var percorso: String = scena.scene_file_path if scena != null else ""
	for id: StringName in Mondo.zone():
		if str(Spedizione.dati_zona(id).get("scena", "")) == percorso and percorso != "":
			return id
	return &""


## Posizione (in pixel del gioco) di un elemento, per le prove automatiche e i test.
func posizione_di(nome: String) -> Vector2:
	var nodo: Control = null
	match nome:
		"mappa_chiudi": nodo = find_child("Chiudi", true, false) as Control
		"mappa_azione": nodo = _s_azione
		_:
			if nome.begins_with("mappa_zona_"):
				nodo = _bottoni.get(StringName(nome.trim_prefix("mappa_zona_"))) as Control
	return nodo.get_global_rect().get_center() if nodo != null and nodo.is_visible_in_tree() else Vector2(-1, -1)


func _segnala_posizioni() -> void:
	if not OS.has_feature("web"):
		return
	var nomi: Array[String] = ["mappa_chiudi", "mappa_azione"]
	for id: StringName in _bottoni:
		nomi.append("mappa_zona_%s" % id)
	for nome: String in nomi:
		var p: Vector2 = posizione_di(nome)
		if p.x >= 0.0:
			print("[ui] pos %s %d %d %d" % [nome, roundi(p.x), roundi(p.y), roundi(get_viewport_rect().size.x)])


# ---------------------------------------------------------------- costruzione

func _costruisci() -> void:
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0.03, 0.05, 0.07)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo) # blocca i tocchi verso il gioco
	_pergamena = TextureRect.new()
	_pergamena.texture = PERGAMENA
	_pergamena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pergamena.stretch_mode = TextureRect.STRETCH_SCALE
	_pergamena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pergamena)
	_segni = Control.new()
	_segni.set_anchors_preset(Control.PRESET_FULL_RECT)
	_segni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_segni)

	# Nome delle zone: solo testo col contorno, senza fondo.
	_stile_pillola = StyleBoxEmpty.new()
	_stile_pillola.content_margin_left = 12
	_stile_pillola.content_margin_right = 12
	_stile_pillola.content_margin_top = 2
	_stile_pillola.content_margin_bottom = 4

	# Titolo in alto a sinistra, chiudi in alto a destra.
	# Bordo scuro a destra, dietro la scheda: la pergamena finisce lì.
	var lato_scuro: ColorRect = ColorRect.new()
	lato_scuro.name = "LatoScuro"
	lato_scuro.color = Color(0.03, 0.05, 0.07, 0.96)
	lato_scuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lato_scuro)
	var titolo: Label = _etichetta("Mappa del mondo", &"Titolo", 34)
	titolo.name = "Titolo"
	titolo.position = Vector2(28, 18)
	titolo.add_theme_color_override(&"font_outline_color", Color(0.02, 0.03, 0.05))
	titolo.add_theme_constant_override(&"outline_size", 8)
	add_child(titolo)
	var chiudi_pulsante: PulsanteIcona = PulsanteIcona.new()
	chiudi_pulsante.name = "Chiudi"
	chiudi_pulsante.icona = preload("res://assets/ui/icone/chiudi.svg")
	chiudi_pulsante.scala_icona = 0.42
	chiudi_pulsante.size = Vector2(80, 80)
	chiudi_pulsante.pressed.connect(chiudi)
	add_child(chiudi_pulsante)

	_costruisci_scheda()
	_costruisci_viaggio()


func _costruisci_scheda() -> void:
	_scheda = PanelContainer.new()
	_scheda.theme_type_variation = &"PannelloSemplice"
	_scheda.custom_minimum_size.x = LARGHEZZA_SCHEDA
	add_child(_scheda)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 10)
	_scheda.add_child(colonna)
	_s_nome = _etichetta("", &"Titolo", 30)
	_s_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonna.add_child(_s_nome)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	colonna.add_child(riga)
	_s_rischio = _etichetta("", &"", 22)
	riga.add_child(_s_rischio)
	_s_protetta = _etichetta("", &"Sottotitolo", 20)
	_s_protetta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_s_protetta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riga.add_child(_s_protetta)
	_s_testo = _etichetta("", &"", 22)
	_s_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonna.add_child(_s_testo)
	colonna.add_child(HSeparator.new())
	_s_consigliato = _etichetta("", &"", 21)
	_s_consigliato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_s_consigliato.add_theme_color_override(&"font_color", Color(0.94, 0.8, 0.52))
	colonna.add_child(_s_consigliato)
	colonna.add_child(_etichetta("Materiali", &"Sottotitolo", 20))
	_s_materiali = HBoxContainer.new()
	_s_materiali.add_theme_constant_override(&"separation", 6)
	colonna.add_child(_s_materiali)
	_s_segreti = _etichetta("", &"", 22)
	colonna.add_child(_s_segreti)
	var spinta: Control = Control.new()
	spinta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonna.add_child(spinta)
	_s_sblocco = _etichetta("", &"", 21)
	_s_sblocco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_s_sblocco.add_theme_color_override(&"font_color", Color(0.85, 0.86, 0.9))
	colonna.add_child(_s_sblocco)
	_s_azione = Button.new()
	_s_azione.theme_type_variation = &"PulsanteOro"
	_s_azione.custom_minimum_size = Vector2(0, 80)
	_s_azione.pressed.connect(_viaggia)
	colonna.add_child(_s_azione)


func _costruisci_viaggio() -> void:
	_viaggio = ColorRect.new()
	(_viaggio as ColorRect).color = Color(0.01, 0.02, 0.04, 0.82)
	_viaggio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_viaggio)
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viaggio.add_child(centro)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 16)
	centro.add_child(colonna)
	_viaggio_testo = _etichetta("", &"Titolo", 34)
	_viaggio_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonna.add_child(_viaggio_testo)
	_viaggio_barra = ProgressBar.new()
	_viaggio_barra.custom_minimum_size = Vector2(520, 18)
	_viaggio_barra.show_percentage = false
	_viaggio_barra.max_value = 1.0
	colonna.add_child(_viaggio_barra)
	_viaggio.hide()


func _etichetta(testo: String, variante: StringName, dimensione: int) -> Label:
	var l: Label = Label.new()
	l.text = testo
	if variante != &"":
		l.theme_type_variation = variante
	l.add_theme_font_size_override(&"font_size", dimensione)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Un segno per zona: rombo scuro col filo del colore del rischio e un'icona (chiave se chiusa, elmo dove si è),
## nome sotto col contorno.
func _nuovo_segno(id: StringName) -> Control:
	var segno: Button = Button.new()
	segno.name = String(id)
	segno.flat = true
	segno.focus_mode = Control.FOCUS_NONE
	segno.size = Vector2(LATO_SEGNO, LATO_SEGNO)
	segno.pressed.connect(func() -> void:
		Impostazioni.vibra(10)
		_mostra_scheda(id))
	var anello: TextureRect = _disco(LATO_SEGNO, Color.WHITE, FILO)
	anello.name = "Anello"
	anello.pivot_offset = Vector2(LATO_SEGNO, LATO_SEGNO) / 2.0
	segno.add_child(anello)
	var bordo: TextureRect = _disco(LATO_SEGNO, Color.WHITE)
	segno.add_child(bordo)
	var pieno: TextureRect = _disco(LATO_SEGNO, Color.WHITE, FILO)
	pieno.name = "Pieno"
	segno.add_child(pieno)
	var icona: TextureRect = TextureRect.new()
	icona.name = "Icona"
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icona.size = Vector2(LATO_SEGNO, LATO_SEGNO) * 0.56
	icona.position = Vector2(LATO_SEGNO, LATO_SEGNO) * 0.22
	icona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	segno.add_child(icona)
	var nome: Label = _etichetta("", &"Titolo", 22)
	nome.name = "Nome"
	nome.add_theme_constant_override(&"outline_size", 7)
	nome.add_theme_color_override(&"font_outline_color", Color(0.02, 0.04, 0.06, 0.92))
	nome.add_theme_stylebox_override(&"normal", _stile_pillola)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	segno.add_child(nome)
	return segno


func _disco(lato: float, colore: Color, texture: Texture2D = DISCO) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = Vector2(lato, lato)
	t.self_modulate = colore
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# ---------------------------------------------------------------- aggiornamento

## La pergamena copre tutto lo schermo senza deformarsi (sui telefoni lunghi si taglia un po' sopra e sotto);
## la scheda sta a destra, i segni sulla pergamena.
func _disponi() -> void:
	if not is_inside_tree():
		return
	var area: Vector2 = get_viewport_rect().size
	var lato_tex: Vector2 = PERGAMENA.get_size()
	# La pergamena riempie la parte a sinistra della scheda: così nessuna zona finisce sotto la scheda.
	var sinistra: Vector2 = Vector2(area.x - LARGHEZZA_SCHEDA - 36.0, area.y)
	var scala: float = maxf(sinistra.x / lato_tex.x, sinistra.y / lato_tex.y)
	_pergamena.size = lato_tex * scala
	_pergamena.position = (sinistra - _pergamena.size) / 2.0
	var chiudi_pulsante: Control = find_child("Chiudi", true, false) as Control
	chiudi_pulsante.position = Vector2(area.x - 100.0, 14.0)
	var lato_scuro: ColorRect = get_node(^"LatoScuro")
	lato_scuro.position = Vector2(sinistra.x, 0)
	lato_scuro.size = Vector2(area.x - sinistra.x, area.y)
	_scheda.position = Vector2(area.x - LARGHEZZA_SCHEDA - 24.0, 108.0)
	_scheda.size = Vector2(LARGHEZZA_SCHEDA, area.y - 108.0 - 24.0)
	for id: StringName in _bottoni:
		var segno: Control = _bottoni[id]
		var dati: Dictionary = Mondo.scheda(id)
		var su_mappa: Vector2 = dati.get("mappa", Vector2(0.5, 0.5))
		var punto: Vector2 = _pergamena.position + su_mappa * _pergamena.size
		segno.position = punto - segno.size / 2.0


func _aggiorna_segni() -> void:
	for id: StringName in Mondo.zone():
		if not _bottoni.has(id):
			var nuovo: Control = _nuovo_segno(id)
			_segni.add_child(nuovo)
			_bottoni[id] = nuovo
	var qui: StringName = zona_attuale()
	for id: StringName in _bottoni:
		var segno: Control = _bottoni[id]
		var dati: Dictionary = Mondo.scheda(id)
		var aperta: bool = bool(dati.get("sbloccata", false))
		var colore: Color = COLORI.get(str(dati.get("colore", "verde")), Color.WHITE) if aperta else COLORE_CHIUSA
		(segno.get_node(^"Pieno") as TextureRect).self_modulate = colore
		(segno.get_node(^"Anello") as TextureRect).self_modulate = colore
		var icona: TextureRect = segno.get_node(^"Icona")
		icona.texture = ICONA_QUI if id == qui else (ICONA_CHIAVE if not aperta else null)
		icona.visible = icona.texture != null
		var nome: Label = segno.get_node(^"Nome")
		nome.text = str(dati.get("nome", id)) + ("  ·  Nuova!" if nuove.has(id) else "")
		nome.add_theme_color_override(&"font_color", Color(0.97, 0.94, 0.86) if aperta else Color(0.72, 0.74, 0.78))
		nome.reset_size()
		nome.position = Vector2((LATO_SEGNO - nome.size.x) / 2.0, LATO_SEGNO + 2.0)


func _mostra_scheda(id: StringName) -> void:
	scelta = id
	var dati: Dictionary = Mondo.scheda(id)
	_scheda.visible = not dati.is_empty()
	if dati.is_empty():
		return
	for altro: StringName in _bottoni:
		(_bottoni[altro] as Control).scale = Vector2.ONE * (1.15 if altro == id else 1.0)
		(_bottoni[altro] as Control).pivot_offset = Vector2(LATO_SEGNO, LATO_SEGNO) / 2.0
	var aperta: bool = bool(dati.get("sbloccata", false))
	var colore_nome: String = str(dati.get("colore", "verde"))
	_s_nome.text = str(dati.get("nome", id))
	_s_rischio.text = NOMI_RISCHIO.get(colore_nome, "")
	_s_rischio.add_theme_color_override(&"font_color", COLORI.get(colore_nome, Color.WHITE))
	_s_protetta.text = "· cadendo non perdi niente" if bool(dati.get("protetta", false)) else "· se cadi perdi lo zaino"
	_s_testo.text = str(dati.get("descrizione", ""))
	var consigliato: String = str(dati.get("consigliato", ""))
	_s_consigliato.text = "Consigliato: %s" % consigliato if consigliato != "" else ""
	_s_consigliato.visible = consigliato != ""
	for figlio: Node in _s_materiali.get_children():
		_s_materiali.remove_child(figlio)
		figlio.queue_free()
	for oggetto: ItemData in dati.get("materiali", []):
		var t: TextureRect = TextureRect.new()
		t.texture = oggetto.icon
		t.custom_minimum_size = Vector2(46, 46)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.tooltip_text = oggetto.display_name
		_s_materiali.add_child(t)
	var totali: int = int(dati.get("segreti_totali", 0))
	_s_segreti.text = "Segreti trovati: %d / %d" % [int(dati.get("segreti_trovati", 0)), totali] if totali > 0 else "Nessun segreto conosciuto"
	_s_sblocco.text = "Per aprirla: %s" % str(dati.get("come_sbloccare", "")) if not aperta else ""
	_s_sblocco.visible = _s_sblocco.text != ""
	if id == zona_attuale():
		_s_azione.text = "Sei qui"
		_s_azione.disabled = true
	elif not aperta:
		_s_azione.text = "Chiusa"
		_s_azione.disabled = true
	elif not bool(dati.get("giocabile", false)):
		_s_azione.text = "In arrivo"
		_s_azione.disabled = true
	elif Spedizione.in_spedizione():
		# In spedizione si torna prima all'accampamento (a piedi o col corno): niente fuga dalla mappa.
		_s_azione.text = "Prima torna al campo"
		_s_azione.disabled = true
	else:
		_s_azione.text = "Viaggia"
		_s_azione.disabled = false
	_s_azione.icon = ICONA_CHIAVE if not aperta else null


## Viaggio verso la zona scelta: qualche secondo di attesa con la barra, poi la scena della zona.
func _viaggia() -> void:
	if _in_viaggio or not Mondo.puo_viaggiare(scelta) or scelta == zona_attuale():
		return
	_in_viaggio = true
	var dati: Dictionary = Mondo.scheda(scelta)
	var scena: String = str(Spedizione.dati_zona(scelta).get("scena", ""))
	print("[gioco] viaggio verso: %s" % scelta)
	Impostazioni.vibra(30)
	_viaggio_testo.text = "In viaggio verso\n%s" % str(dati.get("nome", scelta))
	_viaggio_barra.value = 0.0
	_viaggio.show()
	var t: Tween = create_tween()
	t.tween_property(_viaggio_barra, "value", 1.0, SECONDI_VIAGGIO)
	await t.finished
	_in_viaggio = false
	Spedizione.parti(scelta)
	hide()
	chiusa.emit()
	get_tree().change_scene_to_file(scena)
