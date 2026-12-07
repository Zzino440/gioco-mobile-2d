extends Node3D
## Bot che gioca da solo la prima zona e misura come va: serve a capire se il gioco è bilanciato
## senza dover provare ogni modifica a mano. Usa gli stessi comandi del giocatore (azioni di input),
## quindi quello che riesce a fare lui lo può fare chiunque sul telefono.
##
## Uso (dalla cartella del progetto, dopo `godot --headless --import`):
##   godot --headless --fixed-fps 60 res://tools/bot_playtest/bot_playtest.tscn -- \
##       --stili=attacco,schiva,raccoglitore,esploratore --secondi=120 --report=build/bot --severo
##       --zona=gola_di_frassino (un'altra zona della mappa del mondo, col corredo e le soglie di soglie.json "zone")
##
## Stili:
## - attacco: va dal nemico più vicino e preme attacco a raffica, senza mai schivare (il giocatore distratto);
## - schiva: come sopra, ma rotola via dalle zone rosse e beve una pozione sotto il 40% di vita;
## - raccoglitore: abbatte alberi, rocce, vene ed erbe; combatte solo chi gli arriva addosso;
## - esploratore: attraversa tutta la zona, apre quello che trova e combatte solo chi gli arriva addosso.
##
## Scrive `bot_playtest.json` e `bot_playtest.md` nella cartella di --report e confronta le misure con
## `soglie.json`. Con --severo esce con codice 1 se una soglia non è rispettata.

const SCENA_GIOCO: String = "res://scenes/main.tscn"
const FILE_SOGLIE: String = "res://tools/bot_playtest/soglie.json"
const CARTELLA_RICETTE: String = "res://data/recipes"
## Secondi dopo cui l'esplorazione salta una tappa che non riesce a raggiungere.
const TEMPO_MASSIMO_TAPPA: float = 8.0
const STILI: PackedStringArray = ["attacco", "schiva", "raccoglitore", "esploratore"]
const AZIONI_MOVIMENTO: PackedStringArray = ["move_left", "move_right", "move_up", "move_down"]
## Lato delle celle con cui si misura quanta zona è stata vista.
const CELLA_ESPLORAZIONE: float = 6.0
## Distanza entro cui raccoglitore ed esploratore smettono di fare altro e combattono.
const DISTANZA_DIFESA: float = 5.5
## Distanza da cui il bot comincia a colpire un nemico.
const DISTANZA_ATTACCO: float = 2.3

var _stili: PackedStringArray = STILI
var _secondi: float = 120.0
var _cartella_report: String = ""
var _severo: bool = false
var _seme: int = 20261205

var _stile: String = ""
var _attivo: bool = false
var _t: float = 0.0
var _gioco: Node
var _g: Node3D
var _terreno: Node
var _m: Dictionary = {}
var _primo_colpo: Dictionary = {}
var _tempi_uccisione: Array[float] = []
var _celle_viste: Dictionary = {}
var _tappa_corrente: Vector3 = Vector3.INF
var _tappa_da: float = 0.0
var _celle_totali: int = 0
var _tappe: Array[Vector3] = []
var _ignorati: Dictionary = {}
var _morto_da: float = -1.0
## Zona da giocare (--zona=<id>): vuota = la scena di gioco con l'accampamento e la valle.
var _zona: StringName = &""
## Voce di soglie.json "zone" da usare: di solito è la zona stessa, per un sotto-dungeon è il suo nome
## (la voce dice "zona" e "scena": si gioca quella scena dentro la spedizione di quella zona).
var _luogo: StringName = &""
var _zona_lontana: bool = false
## Attrezzi rotti per l'uso e rifatti con i materiali nello zaino, nella partita in corso.
var _attrezzi_rotti: int = 0
var _attrezzi_rifatti: int = 0
## Armi e armature rotte per l'uso nella partita in corso.
var _pezzi_rotti: int = 0
var _riparti: bool = false
var _ultima_pos: Vector3
var _ultimo_controllo: float = 0.0
var _fermo: int = 0
var _scarto_fino_a: float = 0.0
var _scarto: Vector3 = Vector3.ZERO
var _prossimo_attacco: float = 0.0
var _prossima_interazione: float = 0.0
var _prossimo_secondo: float = 0.0
var _ricette: Array[Dictionary] = []
var _aggiunti: Dictionary = {}
var _obiettivo_precedente: Node3D
var _ultimo_interagito: Node3D
var _tentativi_mucchio: int = 0
var _bacheca: Node3D


func _ready() -> void:
	# Il bot continua a pensare anche quando una schermata mette il gioco in pausa (zaino, banco), per poterla chiudere.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_leggi_argomenti()
	_leggi_ricette()
	var risultati: Array[Dictionary] = []
	for stile: String in _stili:
		risultati.append(await _gioca(stile))
	var fuori_soglia: int = _scrivi_report(risultati)
	get_tree().quit(1 if _severo and fuori_soglia > 0 else 0)


func _leggi_argomenti() -> void:
	for argomento: String in OS.get_cmdline_user_args():
		var parti: PackedStringArray = argomento.trim_prefix("--").split("=", true, 1)
		var valore: String = parti[1] if parti.size() > 1 else ""
		match parti[0]:
			"stili":
				_stili = PackedStringArray()
				for nome: String in valore.split(",", false):
					if STILI.has(nome):
						_stili.append(nome)
					else:
						push_error("bot: stile sconosciuto '%s' (validi: %s)" % [nome, ", ".join(STILI)])
			"secondi":
				_secondi = maxf(float(valore), 10.0)
			"report":
				_cartella_report = valore
			"seme":
				_seme = int(valore)
			"zona":
				_zona = StringName(valore)
				_luogo = _zona
			"severo":
				_severo = true


## Le ricette del banco, se ci sono: servono a misurare dopo quanto tempo si può creare la prima cosa.
func _leggi_ricette() -> void:
	var cartella: DirAccess = DirAccess.open(CARTELLA_RICETTE)
	if cartella == null:
		return
	for file: String in cartella.get_files():
		var nome: String = file.trim_suffix(".remap")
		if not nome.ends_with(".tres"):
			continue
		var ricetta: Resource = load(CARTELLA_RICETTE.path_join(nome))
		if ricetta == null or not ("ingredients" in ricetta):
			continue
		var ingredienti: Dictionary = ricetta.get("ingredients")
		if not ingredienti.is_empty():
			_ricette.append({"id": nome.trim_suffix(".tres"), "ingredienti": ingredienti})


# ---------------------------------------------------------------- una partita

func _gioca(stile: String) -> Dictionary:
	_stile = stile
	seed(_seme)
	GameState.new_game()
	_crea_primi_attrezzi()
	_attrezzi_rotti = 0
	_attrezzi_rifatti = 0
	_pezzi_rotti = 0
	if not Spedizione.equip_rotto.is_connected(_su_pezzo_rotto):
		Spedizione.equip_rotto.connect(_su_pezzo_rotto)
	if not Raccolta.attrezzo_rotto.is_connected(_su_attrezzo_rotto):
		Raccolta.attrezzo_rotto.connect(_su_attrezzo_rotto)
	# Il bot gioca come chi ha finito il tutorial: la catena di incarichi parte da sola.
	GameState.set_flag("tutorial_fatto")
	var scena: String = SCENA_GIOCO
	_zona_lontana = false
	# Il bot non passa dalle porte: cambierebbero la scena sotto i suoi piedi. Un sotto-dungeon si gioca a parte.
	Porta.chiuse = true
	if _luogo != &"":
		var del_luogo: Dictionary = _voce_del_luogo()
		_zona = StringName(str(del_luogo.get("zona", _luogo)))
		var scena_zona: String = str(del_luogo.get("scena", Spedizione.dati_zona(_zona).get("scena", "")))
		if scena_zona.is_empty():
			push_error("bot: la zona '%s' non ha una scena" % _zona)
			return {"stile": stile, "errore": "zona senza scena"}
		scena = scena_zona
		_zona_lontana = Mondo.lontana(_zona)
		if _zona_lontana:
			_prepara_viaggio()
	_gioco = (load(scena) as PackedScene).instantiate()
	add_child(_gioco)
	await get_tree().create_timer(0.5).timeout
	if _zona_lontana:
		_resta_nella_zona()
	_g = get_tree().get_first_node_in_group(&"player") as Node3D
	_terreno = get_tree().get_first_node_in_group(&"terreno")
	if _g == null:
		push_error("bot: nella scena di gioco non c'è il giocatore")
		return {"stile": stile, "errore": "giocatore non trovato"}
	_azzera()
	_collega()
	_attivo = true
	print("[bot] stile '%s': %d nemici, %d nodi di raccolta, %d secondi" % [stile, get_tree().get_nodes_in_group(&"enemies").size(), get_tree().get_nodes_in_group(&"nodi_raccolta").size(), int(_secondi)])
	while _t < _secondi:
		await get_tree().physics_frame
	_attivo = false
	_rilascia_movimento()
	var risultato: Dictionary = _riassunto()
	_scollega()
	_gioco.queue_free()
	await get_tree().create_timer(0.3).timeout
	return risultato


## Come i primi passi del tutorial: con rami e sassi presi attorno al campo il bot crea al banco l'accetta e il
## piccone di pietra (si parte senza attrezzi). Solo quelli: le pozioni di partenza cambierebbero lo stile "schiva".
func _su_attrezzo_rotto(_oggetto: ItemData) -> void:
	_attrezzi_rotti += 1


func _su_pezzo_rotto(_slot: StringName, _oggetto: ItemData, _rimpiazzato: bool) -> void:
	_pezzi_rotti += 1


func _crea_primi_attrezzi() -> void:
	for id: StringName in [&"accetta_di_pietra", &"piccone_di_pietra"]:
		var ricetta: RecipeData = Crafting.get_recipe(id)
		if ricetta == null:
			push_error("bot: manca la ricetta '%s'" % id)
			continue
		for ingrediente: StringName in ricetta.ingredients:
			GameState.inventory.add_item_by_id(ingrediente, int(ricetta.ingredients[ingrediente]))
		Crafting.craft(ricetta, GameState.inventory)


## Chi parte per una zona lontana ci arriva con quello che la scheda della zona consiglia: il corredo che si
## costruisce nella zona prima (soglie.json, "corredo" della zona). Così il bot misura la zona come la gioca
## chi ci arriva preparato, non con l'ascia del viandante.
func _voce_del_luogo() -> Dictionary:
	var soglie: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE_SOGLIE))
	if soglie is Dictionary:
		return ((soglie as Dictionary).get("zone", {}) as Dictionary).get(String(_luogo), {})
	return {}


func _prepara_viaggio() -> void:
	var soglie: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE_SOGLIE))
	var corredo: Dictionary = {}
	if soglie is Dictionary:
		var della_zona: Dictionary = ((soglie as Dictionary).get("zone", {}) as Dictionary).get(String(_luogo), {})
		corredo = della_zona.get("corredo", {})
		# Quello che chi arriva qui ha già fatto nelle zone prima (es. segreti trovati, che sbloccano un'abilità).
		var flag: Dictionary = della_zona.get("flag", {})
		for nome: String in flag:
			GameState.set_flag(nome, flag[nome])
	for id: String in corredo:
		var oggetto: ItemData = ItemDatabase.get_item(StringName(id))
		if oggetto == null:
			push_error("bot: oggetto del corredo sconosciuto '%s'" % id)
			continue
		GameState.inventory.add_item(oggetto, int(corredo[id]))
		if oggetto.equip_slot != &"":
			Spedizione.equipaggia(oggetto)
	# Chi è arrivato fin qui ha finito l'incarico che apre la zona (e con lui quello che l'incarico sblocca).
	var incarico: String = str((Spedizione.dati_zona(_zona).get("sblocco", {}) as Dictionary).get("incarico", ""))
	if not incarico.is_empty() and not Incarichi.completati.has(incarico):
		Incarichi.completati.append(incarico)
		Incarichi.incarico_completato.emit(StringName(incarico), {})
	Spedizione.parti(_zona)


## In una zona lontana il corno e la caduta riportano alla scena dell'accampamento: qui il bot resta nella zona
## e riparte dal punto d'arrivo, come chi torna subito in viaggio (quello che ha perso cadendo resta perso).
func _resta_nella_zona() -> void:
	var giocatore: Node = get_tree().get_first_node_in_group(&"player")
	if giocatore != null and giocatore.is_connected(&"rinato", Mondo.torna_a_casa):
		giocatore.disconnect(&"rinato", Mondo.torna_a_casa)
	for collegamento: Dictionary in Spedizione.rientrata.get_connections():
		var chiamata: Callable = collegamento["callable"]
		if chiamata.get_object() is SpedizioneZona:
			Spedizione.rientrata.disconnect(chiamata)
	if not Spedizione.rientrata.is_connected(_su_rientro_lontano):
		Spedizione.rientrata.connect(_su_rientro_lontano)
	if giocatore != null and not giocatore.is_connected(&"rinato", _su_rinato_lontano):
		giocatore.connect(&"rinato", _su_rinato_lontano)


func _su_rientro_lontano(_riepilogo: Dictionary) -> void:
	_m.ritorni = int(_m.get("ritorni", 0)) + 1
	_riparti = true


func _su_rinato_lontano() -> void:
	_riparti = true


func _azzera() -> void:
	_t = 0.0
	_tappa_corrente = Vector3.INF
	_m = {"uccisioni": 0, "colpi_subiti": 0, "danni_subiti": 0, "morti": 0, "schivate": 0, "pozioni_usate": 0,
"abilita_usate": 0,
		"nodi_abbattuti": 0, "contenitori_aperti": 0, "distanza": 0.0, "vita_minima_pct": 100.0, "volte_bloccato": 0, "schermate_aperte": 0, "bottini_presi": 0, "bottini_lasciati": 0,
		"tempo_primo_crafting": null, "prima_ricetta": ""}
	_m["incarichi_alla_partenza"] = Incarichi.completati.size()
	_primo_colpo.clear()
	_tempi_uccisione.clear()
	_celle_viste.clear()
	_ignorati.clear()
	_aggiunti.clear()
	_morto_da = -1.0
	_riparti = false
	_ultima_pos = _g.global_position
	_ultimo_controllo = 0.0
	_fermo = 0
	_scarto_fino_a = 0.0
	_prossimo_attacco = 0.0
	_prossima_interazione = 0.0
	_prossimo_secondo = 0.0
	_obiettivo_precedente = null
	_prepara_tappe()


func _collega() -> void:
	if _g.has_signal(&"colpito"):
		_g.connect(&"colpito", _su_giocatore_colpito)
	if _g.has_signal(&"sconfitto"):
		_g.connect(&"sconfitto", _su_giocatore_caduto)
	if _g.has_signal(&"schivata"):
		_g.connect(&"schivata", _su_schivata)
	if _g.has_signal(&"abilita_usata"):
		_g.connect(&"abilita_usata", _su_abilita_usata)
	GameState.inventory.item_added.connect(_su_oggetto_aggiunto)
	GameState.inventory.item_used.connect(_su_oggetto_usato)
	if Raccolta.has_signal(&"nodo_raccolto"):
		Raccolta.connect(&"nodo_raccolto", _su_nodo_raccolto)
	if Spedizione.has_signal(&"contenitore_aperto"):
		Spedizione.connect(&"contenitore_aperto", _su_contenitore_aperto)
	get_tree().node_added.connect(_su_nodo_aggiunto)
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		_segui_nemico(nemico)


func _scollega() -> void:
	GameState.inventory.item_added.disconnect(_su_oggetto_aggiunto)
	GameState.inventory.item_used.disconnect(_su_oggetto_usato)
	if Raccolta.has_signal(&"nodo_raccolto"):
		Raccolta.disconnect(&"nodo_raccolto", _su_nodo_raccolto)
	if Spedizione.has_signal(&"contenitore_aperto"):
		Spedizione.disconnect(&"contenitore_aperto", _su_contenitore_aperto)
	get_tree().node_added.disconnect(_su_nodo_aggiunto)


## I nemici possono nascere anche dopo (ondata del corno, ricomparsa): si seguono tutti.
func _su_nodo_aggiunto(nodo: Node) -> void:
	if nodo is Personaggio and nodo != _g:
		_segui_nemico.call_deferred(nodo)


func _segui_nemico(nemico: Node) -> void:
	if not is_instance_valid(nemico) or not nemico.is_in_group(&"enemies") or not nemico.has_signal(&"sconfitto"):
		return
	if nemico.is_connected(&"sconfitto", _su_nemico_sconfitto):
		return
	nemico.connect(&"sconfitto", _su_nemico_sconfitto.bind(nemico))
	nemico.connect(&"colpito", _su_nemico_colpito.bind(nemico))


func _su_nemico_colpito(_quantita: int, _da_dove: Vector3, nemico: Node) -> void:
	# Il colpo che uccide arriva qui dopo `sconfitto`: non deve aprire il conto della vita successiva.
	if not _attivo or (nemico.has_method(&"is_alive") and not nemico.is_alive()):
		return
	var id: int = nemico.get_instance_id()
	if not _primo_colpo.has(id):
		_primo_colpo[id] = _t


func _su_nemico_sconfitto(nemico: Node) -> void:
	if not _attivo:
		return
	var id: int = nemico.get_instance_id()
	_m.uccisioni += 1
	# I nemici richiamati dal corno (non ricompaiono) sono un'ondata a parte, tutta di draugr minori: con due
	# pietre del corno nella valle sposterebbero la mediana a seconda di dove passa il bot.
	if nemico.get(&"ricompare") != false:
		_tempi_uccisione.append(_t - float(_primo_colpo.get(id, _t)))
	_primo_colpo.erase(id)


func _su_giocatore_colpito(quantita: int, _da_dove: Vector3) -> void:
	_m.colpi_subiti += 1
	_m.danni_subiti += quantita
	_m.vita_minima_pct = minf(_m.vita_minima_pct, _vita_pct())


func _su_giocatore_caduto() -> void:
	_m.morti += 1
	_m.vita_minima_pct = 0.0
	_morto_da = _t
	print("[bot] caduto a %.0f s" % _t)


func _su_schivata() -> void:
	_m.schivate += 1


func _su_oggetto_aggiunto(oggetto: ItemData, quantita: int) -> void:
	if _attivo and oggetto != null:
		_aggiunti[String(oggetto.id)] = int(_aggiunti.get(String(oggetto.id), 0)) + quantita


func _su_oggetto_usato(oggetto: ItemData, _chi: Object) -> void:
	if _attivo and oggetto != null and oggetto.effect == &"cura":
		_m.pozioni_usate += 1


func _su_nodo_raccolto(_tipo: StringName, _resa: Array) -> void:
	if _attivo:
		_m.nodi_abbattuti += 1


func _su_contenitore_aperto(_tipo: StringName, _contenuto: Array, _raro: bool) -> void:
	if _attivo:
		_m.contenitori_aperti += 1


# ---------------------------------------------------------------- il cervello

var _incarichi_rifiutati: bool = false


func _physics_process(delta: float) -> void:
	if not _attivo or not is_instance_valid(_g):
		return
	if get_tree().paused:
		_chiudi_schermata()
		return
	_t += delta
	_rilascia_movimento()
	_misura(delta)
	if _riparti and _morto_da < 0.0:
		_riparti = false
		if not Spedizione.in_spedizione():
			Spedizione.parti(_zona)
		_g.global_position = _g.get(&"_punto_rinascita")
		_ultima_pos = _g.global_position
	if _morto_da >= 0.0:
		# Come il giocatore vero: guarda la schermata un paio di secondi e poi torna all'accampamento.
		if _t - _morto_da > 2.5 and _g.has_method(&"rinasci"):
			_g.call(&"rinasci")
			_morto_da = -1.0
		return
	var nemico: Node3D = _nemico_vicino()
	var distanza_nemico: float = _distanza(nemico) if nemico != null else INF
	if _stile != "attacco":
		_bevi_se_serve()
		if _schiva_se_serve():
			return
	if distanza_nemico >= DISTANZA_DIFESA and _consegna_incarichi():
		return
	match _stile:
		"attacco", "schiva":
			# Prima finisce chi ha addosso, poi fruga il bottino, poi cerca il prossimo nemico.
			if distanza_nemico < DISTANZA_DIFESA:
				_combatti(nemico, distanza_nemico)
			elif _saccheggia():
				pass
			elif nemico != null:
				_combatti(nemico, distanza_nemico)
			else:
				_esplora()
		"raccoglitore":
			if distanza_nemico < DISTANZA_DIFESA:
				_combatti(nemico, distanza_nemico)
			elif not _saccheggia() and not _raccogli():
				_esplora()
		"esploratore":
			if distanza_nemico < DISTANZA_DIFESA:
				_combatti(nemico, distanza_nemico)
			elif not _saccheggia():
				_interagisci_se_vicino()
				_esplora()


func _combatti(nemico: Node3D, distanza: float) -> void:
	# Chi ha un'abilità pronta la usa appena il nemico è a portata di scatto, come fa chi ha un tasto in più.
	if distanza <= 4.0 and _usa_abilita():
		return
	# I corpi si fermano l'uno contro l'altro a circa 2 metri: da lì il colpo arriva già (portata 1,3 + raggio 1,7).
	if distanza > DISTANZA_ATTACCO:
		_vai_verso(nemico.global_position, nemico)
	else:
		_premi(&"attack")


## Gli attrezzi si rompono: chi resta senza accetta o senza piccone e ha rami e sassi nello zaino se ne rifà
## uno di pietra (come chi torna al banco con i materiali, o ne porta uno di scorta).
func _rifai_attrezzi() -> void:
	for coppia: Array in [[&"ascia", &"accetta_di_pietra"], [&"piccone", &"piccone_di_pietra"]]:
		if Raccolta.livello(coppia[0]) > 0:
			continue
		var ricetta: RecipeData = Crafting.get_recipe(coppia[1])
		if ricetta != null and Crafting.can_craft(ricetta, GameState.inventory) and Crafting.craft(ricetta, GameState.inventory):
			_attrezzi_rifatti += 1


## Va al nodo più vicino che si può raccogliere e lo colpisce cercando il colpo a tempo.
func _raccogli() -> bool:
	_rifai_attrezzi()
	var migliore: Node3D = null
	var distanza_migliore: float = INF
	for nodo: Node in get_tree().get_nodes_in_group(&"nodi_raccolta"):
		var n: Node3D = nodo as Node3D
		if n == null or _ignorato(n) or not n.has_method(&"attivo") or not n.attivo():
			continue
		if "tipo" in n and not Raccolta.puo_raccogliere(n.get(&"tipo")):
			continue
		var d: float = _distanza(n)
		if d < distanza_migliore:
			distanza_migliore = d
			migliore = n
	if migliore == null:
		return false
	if distanza_migliore > 2.3:
		_vai_verso(migliore.global_position, migliore)
	elif _t >= _prossimo_attacco:
		# Un colpo ogni 0,85 s cade dentro la finestra del punto dorato (0,7-1,15 s dopo il colpo prima).
		_prossimo_attacco = _t + 0.85
		_premi(&"attack")
	return true


## Preme "interagisci" vicino a contenitori, pietre del corno e simili (se il gioco ha quell'azione).
func _interagisci_se_vicino() -> void:
	if _t < _prossima_interazione or not InputMap.has_action(&"interagisci"):
		return
	for nodo: Node in get_tree().get_nodes_in_group(&"interagibili"):
		var n: Node3D = nodo as Node3D
		if n == null or n.is_in_group(&"nodi_raccolta") or n.is_in_group(&"mucchi_bottino") or _ignorato(n):
			continue
		var raggio: float = float(n.get(&"raggio_interazione")) if "raggio_interazione" in n else 2.5
		if _distanza(n) <= raggio:
			_prossima_interazione = _t + 0.6
			_ultimo_interagito = n
			_premi(&"interagisci")
			return


## Segue la catena: quando un incarico è pronto torna alla bacheca del campo e la tocca (la schermata la usa
## _usa_la_schermata_incarichi). Così le ricette che si imparano con gli incarichi si aprono anche per il bot.
func _consegna_incarichi() -> bool:
	if _zona_lontana or not InputMap.has_action(&"interagisci"):
		return false
	var pronto: bool = false
	for id: StringName in Incarichi.in_corso():
		if Incarichi.stato(id) == Incarichi.Stato.PRONTO:
			pronto = true
			break
	if not pronto:
		return false
	if not is_instance_valid(_bacheca):
		_bacheca = null
		for nodo: Node in get_tree().get_nodes_in_group(&"interagibili"):
			if nodo is BachecaIncarichi:
				_bacheca = nodo as Node3D
				break
		if _bacheca == null:
			return false
	_ignorati.erase(_bacheca.get_instance_id())
	var raggio: float = float(_bacheca.get(&"raggio_interazione")) if "raggio_interazione" in _bacheca else 2.5
	if _distanza(_bacheca) > raggio * 0.7:
		_vai_verso(_bacheca.global_position, _bacheca)
	elif _t >= _prossima_interazione:
		_prossima_interazione = _t + 0.6
		_ultimo_interagito = _bacheca
		_premi(&"interagisci")
	return true


## Una schermata ha fermato il gioco (es. il banco aperto toccando l'incudine): il bot la guarda e la chiude,
## poi per un po' non tocca più quell'oggetto.
func _chiudi_schermata() -> void:
	if _prendi_tutto_dalla_schermata():
		return
	if _usa_la_schermata_incarichi():
		return
	_m.schermate_aperte += 1
	if is_instance_valid(_ultimo_interagito):
		_ignorati[_ultimo_interagito.get_instance_id()] = _t + 60.0
	var interfaccia: Node = get_node_or_null(^"/root/Interfaccia")
	if interfaccia != null and interfaccia.has_method(&"riprendi"):
		interfaccia.call(&"riprendi")
	if get_tree().paused:
		get_tree().paused = false


## Se è aperta la schermata degli incarichi (stendardo dell'accampamento): consegna quello che è pronto,
## accetta quello che c'è e chiude, come farebbe il giocatore. Poi per un po' non torna allo stendardo.
func _usa_la_schermata_incarichi() -> bool:
	for schermata: Node in get_tree().get_nodes_in_group(&"ui_incarichi"):
		if not schermata.has_method(&"aperta") or not schermata.call(&"aperta"):
			continue
		# A ogni tocco la schermata si ricostruisce: un pulsante alla volta, qualche giro al massimo.
		for giro: int in 8:
			var premuto: bool = false
			for nodo: Node in schermata.find_children("*", "Button", true, false):
				var pulsante: Button = nodo as Button
				if pulsante.is_queued_for_deletion() or not pulsante.is_visible_in_tree():
					continue
				if pulsante.text == "Consegna" or (pulsante.text == "Accetta" and not _incarichi_rifiutati):
					var prima: int = Incarichi.in_corso().size()
					var era_accetta: bool = pulsante.text == "Accetta"
					pulsante.pressed.emit()
					# "Accetta" che non cambia niente: sono già troppi, non insistere.
					if era_accetta and Incarichi.in_corso().size() == prima:
						_incarichi_rifiutati = true
					premuto = true
					break
			if not premuto:
				break
		_incarichi_rifiutati = false
		_m.schermate_aperte += 1
		if is_instance_valid(_ultimo_interagito):
			_ignorati[_ultimo_interagito.get_instance_id()] = _t + 90.0
		schermata.call(&"chiudi")
		return true
	return false


## Se è aperta la schermata del bottino, tocca "Prendi tutto" come farebbe il giocatore.
func _prendi_tutto_dalla_schermata() -> bool:
	for schermata: Node in get_tree().get_nodes_in_group(&"ui_bottino"):
		if not schermata.has_method(&"aperta") or not schermata.call(&"aperta"):
			continue
		for nodo: Node in schermata.find_children("*", "BaseButton", true, false):
			var pulsante: BaseButton = nodo as BaseButton
			if pulsante.is_visible_in_tree() and not pulsante.disabled and str(pulsante.get(&"text")).to_lower().begins_with("prendi tutto"):
				pulsante.pressed.emit()
				_m.bottini_presi += 1
				break
		# Zaino pieno o pulsante non trovato: si chiude e si lascia lì il mucchio.
		if schermata.call(&"aperta"):
			if is_instance_valid(_ultimo_interagito):
				_ignorati[_ultimo_interagito.get_instance_id()] = _t + 60.0
			if schermata.has_method(&"chiudi"):
				schermata.call(&"chiudi")
		return true
	return false


## Va al mucchio di bottino più vicino e lo apre: i materiali non entrano nello zaino da soli.
func _saccheggia() -> bool:
	if not InputMap.has_action(&"interagisci"):
		return false
	var migliore: Node3D = null
	var distanza_migliore: float = 18.0
	for nodo: Node in get_tree().get_nodes_in_group(&"mucchi_bottino"):
		var n: Node3D = nodo as Node3D
		if n == null or _ignorato(n) or not n.is_in_group(&"interagibili"):
			continue
		var d: float = _distanza(n)
		if d < distanza_migliore:
			distanza_migliore = d
			migliore = n
	if migliore == null:
		return false
	var raggio: float = float(migliore.get(&"raggio_interazione")) if "raggio_interazione" in migliore else 2.5
	if distanza_migliore > raggio * 0.7:
		_vai_verso(migliore.global_position, migliore)
	elif _t >= _prossima_interazione:
		_prossima_interazione = _t + 0.5
		# Tre tentativi a vuoto (zaino pieno, un altro oggetto più vicino prende il tocco): lo lascia lì.
		_tentativi_mucchio = _tentativi_mucchio + 1 if migliore == _ultimo_interagito else 1
		_ultimo_interagito = migliore
		if _tentativi_mucchio > 3:
			_ignorati[migliore.get_instance_id()] = _t + 60.0
			_m.bottini_lasciati += 1
			return false
		_premi(&"interagisci")
	return true


## Attraversa la zona una tappa alla volta; finite le tappe ricomincia.
func _esplora() -> void:
	if _tappe.is_empty():
		_prepara_tappe()
		if _tappe.is_empty():
			return
	var tappa: Vector3 = _tappe[0]
	if tappa != _tappa_corrente:
		_tappa_corrente = tappa
		_tappa_da = _t
	# Una tappa dietro un ostacolo (tende, bancarelle dell'accampamento) si salta dopo un po':
	# lo scarto laterale in _vai_verso fa sembrare il bot in movimento e non basta a sbloccarlo.
	if _piano(tappa - _g.global_position).length() < 2.0 or _t - _tappa_da > TEMPO_MASSIMO_TAPPA:
		_tappe.pop_front()
		return
	_vai_verso(tappa, null)


func _prepara_tappe() -> void:
	_tappe.clear()
	_celle_totali = 0
	if _terreno == null or not _terreno.has_method(&"distanza_dal_bordo"):
		return
	# A serpentina, da un capo all'altro della zona.
	var riga: int = 0
	var z: float = -60.0
	while z <= 60.0:
		var fila: Array[Vector3] = []
		var x: float = -60.0
		while x <= 60.0:
			if float(_terreno.distanza_dal_bordo(x, z)) < -1.5:
				fila.append(Vector3(x, 0.0, z))
			x += CELLA_ESPLORAZIONE
		if riga % 2 == 1:
			fila.reverse()
		if not fila.is_empty():
			riga += 1
		_tappe.append_array(fila)
		_celle_totali += fila.size()
		z += CELLA_ESPLORAZIONE
	# Si parte dalla tappa più vicina.
	var vicina: int = 0
	for i: int in _tappe.size():
		if _tappe[i].distance_to(_g.global_position) < _tappe[vicina].distance_to(_g.global_position):
			vicina = i
	_tappe = _tappe.slice(vicina) + _tappe.slice(0, vicina)


func _schiva_se_serve() -> bool:
	for nodo: Node in get_tree().get_nodes_in_group(&"enemies"):
		var n: Enemy = nodo as Enemy
		if n == null or n.stato != Enemy.Stato.CARICA:
			continue
		var centro_colpo: Vector3 = n.global_position + n.direzione * n.distanza_colpo
		if _piano(_g.global_position - centro_colpo).length() > n.raggio_colpo + 0.5:
			continue
		# Rotola di lato rispetto al nemico: esce dalla zona rossa e resta a portata per rispondere.
		var via: Vector3 = _piano(_g.global_position - n.global_position).normalized()
		var lato: Vector3 = (via + Vector3(-via.z, 0.0, via.x) * 1.2).normalized()
		_muovi(lato)
		_premi(&"dodge")
		return true
	return false


func _bevi_se_serve() -> void:
	if _vita_pct() <= 40.0 and GameState.inventory.count(&"pozione_cura") > 0 and _t >= _prossima_interazione:
		_prossima_interazione = _t + 1.0
		_premi(&"use_potion")


# ---------------------------------------------------------------- comandi

## Preme il tasto della prima abilità pronta (se il gioco ha le abilità). Ritorna true se l'ha premuto.
func _usa_abilita() -> bool:
	var abilita: Node = get_node_or_null(^"/root/Abilita")
	if abilita == null:
		return false
	for id: StringName in abilita.call(&"elenco"):
		if abilita.call(&"pronta", id):
			_premi(StringName(str((abilita.call(&"dati", id) as Dictionary).get("tasto", ""))))
			return true
	return false


func _su_abilita_usata(_id: StringName) -> void:
	if _attivo:
		_m.abilita_usate += 1


func _premi(azione: StringName) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = azione
	evento.pressed = true
	Input.parse_input_event(evento)
	var rilascio: InputEventAction = InputEventAction.new()
	rilascio.action = azione
	rilascio.pressed = false
	Input.parse_input_event(rilascio)


func _muovi(direzione: Vector3) -> void:
	if direzione.x > 0.05:
		Input.action_press(&"move_right", minf(direzione.x, 1.0))
	elif direzione.x < -0.05:
		Input.action_press(&"move_left", minf(-direzione.x, 1.0))
	if direzione.z > 0.05:
		Input.action_press(&"move_down", minf(direzione.z, 1.0))
	elif direzione.z < -0.05:
		Input.action_press(&"move_up", minf(-direzione.z, 1.0))


func _rilascia_movimento() -> void:
	for azione: String in AZIONI_MOVIMENTO:
		Input.action_release(azione)


## Cammina verso il punto. Se resta incastrato contro un ostacolo scarta di lato; se non ne esce, lascia perdere l'obiettivo.
func _vai_verso(punto: Vector3, obiettivo: Node3D) -> void:
	if obiettivo != _obiettivo_precedente:
		_obiettivo_precedente = obiettivo
		_fermo = 0
	var verso: Vector3 = _piano(punto - _g.global_position).normalized()
	if _t - _ultimo_controllo >= 1.0:
		if _piano(_g.global_position - _ultima_pos).length() < 0.5:
			_fermo += 1
			_m.volte_bloccato += 1
			var segno: float = 1.0 if _fermo % 2 == 1 else -1.0
			_scarto = (Vector3(-verso.z, 0.0, verso.x) * segno + verso * 0.2).normalized()
			_scarto_fino_a = _t + 0.9
			if _fermo >= 4:
				_fermo = 0
				if obiettivo != null:
					_ignorati[obiettivo.get_instance_id()] = _t + 25.0
				elif not _tappe.is_empty():
					_tappe.pop_front()
		else:
			_fermo = 0
		_ultima_pos = _g.global_position
		_ultimo_controllo = _t
	_muovi(_scarto if _t < _scarto_fino_a else verso)


# ---------------------------------------------------------------- misure

func _misura(delta: float) -> void:
	var velocita: Variant = _g.get(&"velocity")
	if velocita is Vector3:
		_m.distanza += _piano(velocita).length() * delta
	var p: Vector3 = _g.global_position
	_celle_viste[Vector2i(roundi(p.x / CELLA_ESPLORAZIONE), roundi(p.z / CELLA_ESPLORAZIONE))] = true
	if _t >= _prossimo_secondo:
		_prossimo_secondo = _t + 1.0
		_controlla_ricette()
		if OS.has_environment("BOT_DEBUG") and int(_t) % 10 == 0:
			var n: Node3D = _nemico_vicino()
			print("[bot-debug] t=%d pos=%s nemico=%s d=%.1f stato=%s vita=%d" % [int(_t), str(_g.global_position.snapped(Vector3.ONE)), n.name if n != null else "-", _distanza(n) if n != null else -1.0, str(n.get(&"stato")) if n != null else "-", int(_vita_pct())])


func _controlla_ricette() -> void:
	if _m.tempo_primo_crafting != null:
		return
	for ricetta: Dictionary in _ricette:
		# Una ricetta che si impara con un incarico conta solo dopo la consegna, come al banco.
		var dati_ricetta: RecipeData = Crafting.get_recipe(StringName(str(ricetta.id)))
		if dati_ricetta != null and not dati_ricetta.required_flag.is_empty() and not GameState.has_flag(dati_ricetta.required_flag):
			continue
		var basta: bool = true
		for id: Variant in ricetta.ingredienti:
			if GameState.inventory.count(StringName(str(id))) < int(ricetta.ingredienti[id]):
				basta = false
				break
		if basta:
			_m.tempo_primo_crafting = snappedf(_t, 0.1)
			_m.prima_ricetta = ricetta.id
			print("[bot] a %.0f s ha i materiali per: %s" % [_t, ricetta.id])
			return


func _riassunto() -> Dictionary:
	var minuti: float = _t / 60.0
	var vita_massima: float = _vita_massima()
	var risorse: int = 0
	var valore: int = 0
	for id: String in _aggiunti:
		risorse += int(_aggiunti[id])
		if ItemDatabase.has_item(StringName(id)):
			valore += int(_aggiunti[id]) * ItemDatabase.get_item(StringName(id)).value
	var media: Variant = null
	if not _tempi_uccisione.is_empty():
		# Mediana, non media: un solo nemico che scappa e torna dopo mezzo minuto non deve falsare la misura.
		var ordinati: Array[float] = _tempi_uccisione.duplicate()
		ordinati.sort()
		var meta: int = ordinati.size() / 2
		media = snappedf(ordinati[meta] if ordinati.size() % 2 == 1 else (ordinati[meta - 1] + ordinati[meta]) / 2.0, 0.01)
	var r: Dictionary = {
		"stile": _stile,
		"durata": snappedf(_t, 0.1),
		"uccisioni": _m.uccisioni,
		"tempo_per_uccisione": media,
		"colpi_subiti": _m.colpi_subiti,
		"danni_subiti": _m.danni_subiti,
		"danni_subiti_pct_al_minuto": snappedf(float(_m.danni_subiti) / vita_massima * 100.0 / minuti, 0.1),
		"vita_minima_pct": snappedf(_m.vita_minima_pct, 1.0),
		"morti": _m.morti,
		"schivate": _m.schivate,
		"abilita_usate": _m.abilita_usate,
		"pozioni_usate": _m.pozioni_usate,
		"risorse_al_minuto": snappedf(risorse / minuti, 0.1),
		"valore_al_minuto": snappedf(valore / minuti, 0.1),
		"raccolti": _aggiunti.duplicate(),
		"nodi_abbattuti": _m.nodi_abbattuti,
		"contenitori_aperti": _m.contenitori_aperti,
		"tempo_primo_crafting": _m.tempo_primo_crafting,
		"prima_ricetta": _m.prima_ricetta,
		"incarichi_consegnati": Incarichi.completati.size() - int(_m.get("incarichi_alla_partenza", 0)),
		"attrezzi_rotti": _attrezzi_rotti,
		"attrezzi_rifatti": _attrezzi_rifatti,
		"pezzi_rotti": _pezzi_rotti,
		"esplorazione_pct": minf(snappedf(100.0 * _celle_viste.size() / maxi(_celle_totali, 1), 1.0), 100.0) if _celle_totali > 0 else null,
		"distanza": snappedf(_m.distanza, 1.0),
		"volte_bloccato": _m.volte_bloccato,
		"schermate_aperte": _m.schermate_aperte,
		"bottini_presi": _m.bottini_presi,
		"bottini_lasciati": _m.bottini_lasciati,
	}
	print("[bot] ", JSON.stringify(r))
	return r


## Confronta con le soglie, scrive i file e ritorna quante soglie non sono rispettate.
func _scrivi_report(risultati: Array[Dictionary]) -> int:
	var soglie: Dictionary = {}
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE_SOGLIE))
	if letto is Dictionary:
		soglie = letto
	var fuori: Array[String] = []
	for r: Dictionary in risultati:
		var limiti: Dictionary = soglie.get(str(r.get("stile", "")), {})
		if _luogo != &"":
			# Una zona diversa dalla prima ha le sue soglie (soglie.json, "zone").
			limiti = ((soglie.get("zone", {}) as Dictionary).get(String(_luogo), {}) as Dictionary).get(str(r.get("stile", "")), {})
		for misura: String in limiti:
			var valore: Variant = r.get(misura)
			if valore == null:
				continue
			var limite: Array = limiti[misura]
			if (limite[0] != null and float(valore) < float(limite[0])) or (limite[1] != null and float(valore) > float(limite[1])):
				fuori.append("%s: %s = %s, atteso %s" % [r.stile, misura, str(valore), _testo_limite(limite)])
	var versione: String = str(ProjectSettings.get_setting("application/config/version", "?"))
	var righe: PackedStringArray = PackedStringArray()
	righe.append("## Bot playtest, versione %s%s" % [versione, (", zona %s" % _luogo) if _luogo != &"" else ""])
	righe.append("")
	righe.append("| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |")
	righe.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in risultati:
		if r.has("errore"):
			righe.append("| %s | errore: %s | | | | | | | | | | | |" % [r.stile, r.errore])
			continue
		righe.append("| %s | %d | %s | %d | %s | %d | %s | %s | %d | %d (%d) | %d | %s | %d |" % [r.stile, r.uccisioni, _o(r.tempo_per_uccisione, " s"), r.colpi_subiti,
			str(r.danni_subiti_pct_al_minuto), r.morti, str(r.risorse_al_minuto),
			("%s s (%s)" % [str(r.tempo_primo_crafting), r.prima_ricetta]) if r.tempo_primo_crafting != null else "n/d", int(r.get("incarichi_consegnati", 0)),
			int(r.get("attrezzi_rotti", 0)), int(r.get("attrezzi_rifatti", 0)), int(r.get("pezzi_rotti", 0)),
			_o(r.esplorazione_pct, "%"), r.volte_bloccato])
	righe.append("")
	if fuori.is_empty():
		righe.append("Tutte le soglie di bilanciamento sono rispettate.")
	else:
		righe.append("**Fuori soglia (%d):**" % fuori.size())
		for riga: String in fuori:
			righe.append("- " + riga)
	var testo: String = "\n".join(righe) + "\n"
	print("\n" + testo)
	if _cartella_report != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_cartella_report))
		var json: FileAccess = FileAccess.open(_cartella_report.path_join("bot_playtest.json"), FileAccess.WRITE)
		if json != null:
			json.store_string(JSON.stringify({"versione": versione, "secondi": _secondi, "seme": _seme, "risultati": risultati, "fuori_soglia": fuori}, "\t"))
		var md: FileAccess = FileAccess.open(_cartella_report.path_join("bot_playtest.md"), FileAccess.WRITE)
		if md != null:
			md.store_string(testo)
	return fuori.size()


# ---------------------------------------------------------------- utilità

func _nemico_vicino() -> Node3D:
	var migliore: Node3D = null
	var distanza_migliore: float = INF
	for nodo: Node in get_tree().get_nodes_in_group(&"enemies"):
		var n: Node3D = nodo as Node3D
		if n == null or _ignorato(n) or (n.has_method(&"is_alive") and not n.is_alive()):
			continue
		var d: float = _distanza(n)
		if d < distanza_migliore:
			distanza_migliore = d
			migliore = n
	return migliore


func _ignorato(nodo: Node) -> bool:
	return float(_ignorati.get(nodo.get_instance_id(), 0.0)) > _t


func _distanza(nodo: Node3D) -> float:
	return _piano(nodo.global_position - _g.global_position).length()


func _piano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _vita_massima() -> float:
	var vita: Node = _g.get_node_or_null(^"Health")
	return maxf(float(vita.get(&"max_health")) if vita != null else 1.0, 1.0)


func _vita_pct() -> float:
	var vita: Node = _g.get_node_or_null(^"Health")
	return 100.0 * float(vita.get(&"current")) / _vita_massima() if vita != null else 100.0


func _o(valore: Variant, unita: String) -> String:
	return "n/d" if valore == null else str(valore) + unita


func _testo_limite(limite: Array) -> String:
	if limite[0] != null and limite[1] != null:
		return "tra %s e %s" % [str(limite[0]), str(limite[1])]
	return ("almeno %s" % str(limite[0])) if limite[0] != null else ("al massimo %s" % str(limite[1]))
