extends Node
## Controlla che i numeri di data/bilanciamento/personaggi.json rispettino la curva di docs/bilanciamento.md.
## Uso: godot --headless --path . res://tests/test_bilanciamento.tscn
## Esce con codice 0 se tutto va bene, 1 se qualche controllo fallisce.
## Se un controllo fallisce dopo aver cambiato un numero: o il numero è sbagliato, o va cambiata la curva
## (qui e in docs/bilanciamento.md, nello stesso commit, spiegando perché).

## Arma che ci si aspetta di avere in mano per rischio della zona (1 verde, 2 arancione, 3 rossa).
const ARMA_PER_RISCHIO: Dictionary = {1: &"ascia_del_viandante", 2: &"ascia_di_ferro", 3: &"ascia_runica"}
## Colpi per abbattere un nemico comune con l'arma giusta: abbastanza da doversi muovere, non una spugna.
const COLPI_MIN: int = 3
const COLPI_MAX: int = 5
## Errori (colpi presi senza difesa) prima di cadere, per rischio.
const ERRORI: Dictionary = {1: [6, 10], 2: [4, 7], 3: [3, 5]}
## Nella valle il nemico più forte deve stendere in 6-7 colpi (deciso da Lorenzo il 05/12/2026).
const ERRORI_VALLE_PEGGIORE: Array[int] = [6, 7]
const CARTELLA_NEMICI: String = "res://scenes/enemies"
## Materiali che per ora non hanno ricette: serviranno nelle zone successive (rune, acciaio stellare).
const MATERIALI_PER_DOPO: Array[StringName] = [&"acciaio_stellare"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	_test_dati()
	_test_colpi_per_uccidere()
	_test_errori_prima_di_cadere()
	_test_boss()
	_test_equipaggiamento()
	_test_scene()
	_test_cure()
	_test_fonti_e_usi()
	print("\n%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


## Nemici comuni (senza "boss": true).
func _tipi() -> Array:
	return _nemici(false)


## Mini-boss e boss.
func _boss() -> Array:
	return _nemici(true)


func _nemici(boss: bool) -> Array:
	var tutti: Dictionary = Bilanciamento.dati().get("nemici", {})
	return tutti.keys().filter(func(tipo: String) -> bool: return bool(tutti[tipo].get("boss", false)) == boss)


func _danno_arma(id: StringName) -> int:
	var arma: ItemData = ItemDatabase.get_item(id)
	return int(Bilanciamento.giocatore()["danno_senza_arma"]) + (arma.attack_bonus if arma != null else 0)


## Colpi della combo (il terzo è pesante) per togliere `vita`, senza critici.
func _colpi(vita: int, danno: int) -> int:
	var pesante: float = float(Bilanciamento.giocatore()["moltiplicatore_colpo_pesante"])
	var colpi: int = 0
	while vita > 0 and colpi < 100:
		colpi += 1
		vita -= roundi(danno * pesante) if colpi % 3 == 0 else danno
	return colpi


func _vita_nemico(tipo: String, rischio: int) -> int:
	return roundi(float(Bilanciamento.nemico(StringName(tipo))["vita"]) * Bilanciamento.moltiplicatore(rischio, "vita"))


func _danno_nemico(tipo: String, rischio: int) -> int:
	return roundi(float(Bilanciamento.nemico(StringName(tipo))["attack_damage"]) * Bilanciamento.moltiplicatore(rischio, "danno"))


func _test_dati() -> void:
	print("Dati")
	var g: Dictionary = Bilanciamento.giocatore()
	check(int(g.get("vita", 0)) == 100, "il giocatore ha 100 di vita (le percentuali si leggono a occhio)")
	check(_tipi().size() >= 2, "almeno due tipi di nemico")
	var giocatore: Node = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	for chiave: String in g:
		check(chiave in ["vita", "danno_senza_arma"] or chiave in giocatore, "giocatore: '%s' è un campo di player.gd" % chiave)
	giocatore.free()
	for rischio: int in [1, 2, 3]:
		check(Bilanciamento.moltiplicatore(rischio, "vita") >= 1.0 and Bilanciamento.moltiplicatore(rischio, "danno") >= 1.0, "rischio %d: moltiplicatori da 1 in su" % rischio)
	check(Bilanciamento.moltiplicatore(3, "vita") > Bilanciamento.moltiplicatore(2, "vita") and Bilanciamento.moltiplicatore(2, "vita") > 1.0, "più rischio, più vita")
	check(Bilanciamento.moltiplicatore(3, "danno") > Bilanciamento.moltiplicatore(2, "danno") and Bilanciamento.moltiplicatore(2, "danno") > 1.0, "più rischio, più danno")


func _test_colpi_per_uccidere() -> void:
	print("Colpi per abbattere un nemico")
	for rischio: int in ARMA_PER_RISCHIO:
		var danno: int = _danno_arma(ARMA_PER_RISCHIO[rischio])
		for tipo: String in _tipi():
			var colpi: int = _colpi(_vita_nemico(tipo, rischio), danno)
			check(colpi >= COLPI_MIN and colpi <= COLPI_MAX, "rischio %d, %s con %s: %d colpi (attesi %d-%d)" % [rischio, tipo, ARMA_PER_RISCHIO[rischio], colpi, COLPI_MIN, COLPI_MAX])
	# A mani nude si può, ma è chiaramente peggio: mai più del doppio dei colpi massimi.
	var nudo: int = int(Bilanciamento.giocatore()["danno_senza_arma"])
	for tipo: String in _tipi():
		var colpi: int = _colpi(_vita_nemico(tipo, 1), nudo)
		check(colpi > COLPI_MAX and colpi <= COLPI_MAX * 2, "valle, %s a mani nude: %d colpi (più di %d, al massimo %d)" % [tipo, colpi, COLPI_MAX, COLPI_MAX * 2])
	# L'arma migliore non rende banale la zona precedente: almeno 2 colpi.
	for tipo: String in _tipi():
		check(_colpi(_vita_nemico(tipo, 2), _danno_arma(ARMA_PER_RISCHIO[3])) >= 2, "zona arancione, %s con l'arma migliore: non cade in un colpo" % tipo)
	# Un'arma di livello più alto fa sempre più danno.
	check(_danno_arma(ARMA_PER_RISCHIO[1]) < _danno_arma(ARMA_PER_RISCHIO[2]) and _danno_arma(ARMA_PER_RISCHIO[2]) < _danno_arma(ARMA_PER_RISCHIO[3]), "le armi crescono di livello in livello")


func _test_errori_prima_di_cadere() -> void:
	print("Errori prima di cadere")
	var vita: int = int(Bilanciamento.giocatore()["vita"])
	var peggiore_valle: int = 0
	for tipo: String in _tipi():
		peggiore_valle = maxi(peggiore_valle, _danno_nemico(tipo, 1))
		for rischio: int in ERRORI:
			var errori: int = ceili(float(vita) / _danno_nemico(tipo, rischio))
			var atteso: Array = ERRORI[rischio]
			check(errori >= int(atteso[0]) and errori <= int(atteso[1]), "rischio %d, %s: si cade dopo %d colpi presi (attesi %d-%d)" % [rischio, tipo, errori, atteso[0], atteso[1]])
		var n: Dictionary = Bilanciamento.nemico(StringName(tipo))
		check(float(n["preavviso"]) >= 0.5, "%s: almeno mezzo secondo di preavviso per schivare" % tipo)
		check(float(n["preavviso"]) > float(Bilanciamento.giocatore()["durata_schivata"]), "%s: il preavviso dura più di una schivata" % tipo)
		check(float(n["chase_speed"]) < float(Bilanciamento.giocatore()["move_speed"]), "%s: si può sempre scappare a piedi" % tipo)
		check(float(n["raggio_guinzaglio"]) > float(n["chase_radius"]), "%s: il guinzaglio è più lungo del raggio di vista" % tipo)
	var errori_valle: int = ceili(float(vita) / peggiore_valle)
	check(errori_valle >= ERRORI_VALLE_PEGGIORE[0] and errori_valle <= ERRORI_VALLE_PEGGIORE[1], "valle, nemico più forte: %d errori (attesi %d-%d)" % [errori_valle, ERRORI_VALLE_PEGGIORE[0], ERRORI_VALLE_PEGGIORE[1]])


## Un mini-boss è uno scontro lungo ma non una spugna: 10-16 colpi con l'arma della zona, almeno 8 con quella
## della zona successiva, e stende in 3-5 errori. Preavviso più lungo: colpisce forte ma si legge bene.
func _test_boss() -> void:
	print("Mini-boss")
	var vita: int = int(Bilanciamento.giocatore()["vita"])
	for tipo: String in _boss():
		var colpi: int = _colpi(_vita_nemico(tipo, 1), _danno_arma(ARMA_PER_RISCHIO[1]))
		check(colpi >= 10 and colpi <= 16, "%s con %s: %d colpi (attesi 10-16)" % [tipo, ARMA_PER_RISCHIO[1], colpi])
		var colpi_meglio: int = _colpi(_vita_nemico(tipo, 1), _danno_arma(ARMA_PER_RISCHIO[2]))
		check(colpi_meglio >= 8 and colpi_meglio < colpi, "%s con %s: %d colpi (almeno 8, meno di prima)" % [tipo, ARMA_PER_RISCHIO[2], colpi_meglio])
		var errori: int = ceili(float(vita) / _danno_nemico(tipo, 1))
		check(errori >= 3 and errori <= 5, "%s: stende in %d errori (attesi 3-5)" % [tipo, errori])
		var n: Dictionary = Bilanciamento.nemico(StringName(tipo))
		check(float(n["preavviso"]) >= 0.8, "%s: preavviso di almeno 0,8 s" % tipo)
		check(float(n["chase_speed"]) < float(Bilanciamento.giocatore()["move_speed"]), "%s: si può sempre scappare a piedi" % tipo)
		var tabella: Dictionary = TabelleBottino.tabella(StringName(tipo))
		check(not (tabella.get("garantiti", []) as Array).is_empty(), "%s: ha un bottino garantito" % tipo)


func _test_equipaggiamento() -> void:
	print("Equipaggiamento")
	check(Bilanciamento.danno_ridotto(20, 0) == 20, "senza difesa il danno resta intero")
	check(Bilanciamento.danno_ridotto(20, 100) == 10, "100 di difesa dimezzano il danno")
	check(Bilanciamento.danno_ridotto(1, 10000) == 1, "un colpo toglie sempre almeno 1")
	var difesa_totale: int = 0
	var migliore_per_slot: Dictionary = {}
	for id: StringName in ItemDatabase.all_ids():
		var oggetto: ItemData = ItemDatabase.get_item(id)
		if oggetto == null or not oggetto.is_equippable():
			continue
		var slot: StringName = oggetto.equip_slot
		if slot == &"arma":
			check(oggetto.attack_bonus > 0, "%s: un'arma ha un bonus d'attacco" % id)
		elif slot in [&"scudo", &"elmo", &"corazza", &"stivali"]:
			check(oggetto.defense_bonus > 0, "%s: un pezzo d'armatura ha un bonus di difesa" % id)
		migliore_per_slot[slot] = maxi(int(migliore_per_slot.get(slot, 0)), oggetto.defense_bonus)
	for slot: StringName in migliore_per_slot:
		difesa_totale += int(migliore_per_slot[slot])
	# Rune e amuleti (slot amuleto): ognuno dà qualcosa, ma poco: una runa è una scelta di stile, non un'arma in più.
	var arma_base: int = ItemDatabase.get_item(&"ascia_del_viandante").attack_bonus
	for id: StringName in ItemDatabase.all_ids():
		var runa: ItemData = ItemDatabase.get_item(id)
		if runa == null or runa.equip_slot != &"amuleto":
			continue
		check(runa.attack_bonus > 0 or runa.defense_bonus > 0 or runa.critico_bonus > 0.0, "%s: quello che si porta al collo dà un bonus" % id)
		check(runa.attack_bonus <= arma_base and runa.defense_bonus <= 10 and runa.critico_bonus <= 0.15, "%s: bonus piccolo (attacco fino a %d, difesa fino a 10, critico fino al 15%%)" % [id, arma_base])
	check(Bilanciamento.critico_equip() == 0.0, "senza rune addosso il critico non cambia")
	var corvo: ItemData = ItemDatabase.get_item(&"runa_del_corvo")
	GameState.inventory.add_item(corvo, 1)
	Spedizione.equipaggia(corvo)
	check(is_equal_approx(Bilanciamento.critico_equip(), corvo.critico_bonus), "la runa del corvo indossata alza il critico del %d%%" % roundi(corvo.critico_bonus * 100.0))
	var attacco_prima: int = Bilanciamento.attacco_giocatore()
	var ferro: ItemData = ItemDatabase.get_item(&"runa_del_ferro")
	GameState.inventory.add_item(ferro, 1)
	Spedizione.equipaggia(ferro)
	check(Bilanciamento.attacco_giocatore() == attacco_prima + ferro.attack_bonus and Bilanciamento.critico_equip() == 0.0 and GameState.inventory.count(&"runa_del_corvo") == 1, "una runa alla volta: la runa del ferro prende il posto di quella del corvo, che torna nello zaino")
	Spedizione.togli_equip(&"amuleto")
	GameState.inventory.remove_item_by_id(&"runa_del_ferro", 1)
	GameState.inventory.remove_item_by_id(&"runa_del_corvo", 1)
	# L'armatura aiuta ma non rende immuni: con tutti i pezzi migliori si toglie al massimo metà del danno.
	check(difesa_totale > 0 and difesa_totale <= 100, "difesa massima ottenibile %d: tra 1 e 100 (mai più di metà danno)" % difesa_totale)
	# Con l'armatura migliore la valle perdona di più, ma una zona rossa resta pericolosa.
	var vita: int = int(Bilanciamento.giocatore()["vita"])
	for tipo: String in _tipi():
		var errori: int = ceili(float(vita) / Bilanciamento.danno_ridotto(_danno_nemico(tipo, 3), difesa_totale))
		check(errori <= 8, "zona rossa, %s, armatura migliore: si cade comunque dopo %d colpi (al massimo 8)" % [tipo, errori])


func _test_scene() -> void:
	print("Scene dei nemici")
	for file: String in DirAccess.get_files_at(CARTELLA_NEMICI):
		if not file.ends_with(".tscn"):
			continue
		var nemico: Node = (load(CARTELLA_NEMICI.path_join(file)) as PackedScene).instantiate()
		if not (nemico is Enemy):
			nemico.free()
			continue
		var tipo: StringName = (nemico as Enemy).tipo()
		check(Bilanciamento.esiste_nemico(tipo), "%s: il tipo '%s' ha i suoi numeri in personaggi.json" % [file, tipo])
		for chiave: String in Bilanciamento.nemico(tipo):
			check(chiave in ["vita", "boss"] or chiave in nemico, "%s: '%s' è un campo di enemy.gd" % [tipo, chiave])
		add_child(nemico)
		var vita: Health = nemico.get_node(^"Health") as Health
		check(vita.max_health == _vita_nemico(String(tipo), Spedizione.rischio_zona()), "%s: in scena ha la vita del file (%d)" % [tipo, vita.max_health])
		nemico.queue_free()
	var giocatore: Node = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child(giocatore)
	check((giocatore.get_node(^"Health") as Health).max_health == int(Bilanciamento.giocatore()["vita"]), "il giocatore in scena ha la vita del file")
	giocatore.queue_free()


func _test_cure() -> void:
	print("Cure")
	var vita: int = int(Bilanciamento.giocatore()["vita"])
	for id: StringName in ItemDatabase.all_ids():
		var oggetto: ItemData = ItemDatabase.get_item(id)
		if oggetto == null or oggetto.effect != &"cura":
			continue
		var pct: float = oggetto.effect_value * 100.0 / vita
		check(pct >= 5.0 and pct <= 50.0, "%s cura il %d%% della vita (tra 5 e 50: utile ma non un pieno)" % [id, int(pct)])


## Ogni materiale ha almeno una fonte e un uso; ogni ingrediente di una ricetta si può trovare o creare.
func _test_fonti_e_usi() -> void:
	print("Fonti e usi dei materiali")
	var fonti: Dictionary = {}
	var nodi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/raccolta/nodi.json")).get("nodi", {})
	for tipo: String in nodi:
		for resa: Array in nodi[tipo].get("resa", []):
			fonti[StringName(str(resa[0]))] = true
	for file: String in ["res://data/bottino/contenitori.json", "res://data/bottino/nemici.json"]:
		var tabelle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
		for tipo: String in tabelle:
			if not (tabelle[tipo] is Dictionary):
				continue
			for voce: Dictionary in tabelle[tipo].get("voci", []) + tabelle[tipo].get("garantiti", []):
				if str(voce.get("oggetto", "")) != "":
					fonti[StringName(str(voce["oggetto"]))] = true
	var usi: Dictionary = {}
	var ricette: Array[Resource] = []
	for file: String in DirAccess.get_files_at("res://data/recipes"):
		if file.ends_with(".tres"):
			ricette.append(load("res://data/recipes".path_join(file)))
	check(ricette.size() >= 8, "almeno 8 ricette")
	for ricetta: Resource in ricette:
		fonti[StringName(str(ricetta.get(&"result")))] = true
		for id: StringName in (ricetta.get(&"ingredients") as Dictionary):
			usi[id] = true
	for ricetta: Resource in ricette:
		check(ItemDatabase.has_item(ricetta.get(&"result")), "ricetta %s: l'oggetto esiste" % ricetta.get(&"result"))
		for id: StringName in (ricetta.get(&"ingredients") as Dictionary):
			check(ItemDatabase.has_item(id) and fonti.has(id), "ricetta %s: '%s' esiste e si può trovare o creare" % [ricetta.get(&"result"), id])
	for id: StringName in ItemDatabase.all_ids():
		var oggetto: ItemData = ItemDatabase.get_item(id)
		if oggetto == null or oggetto.category != ItemData.Category.MATERIALE:
			continue
		check(fonti.has(id), "materiale %s: ha almeno una fonte" % id)
		check(usi.has(id) or MATERIALI_PER_DOPO.has(id), "materiale %s: serve in almeno una ricetta" % id)
