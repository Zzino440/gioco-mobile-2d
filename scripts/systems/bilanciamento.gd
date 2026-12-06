class_name Bilanciamento
extends RefCounted
## Numeri di combattimento in un posto solo: data/bilanciamento/personaggi.json.
## Giocatore e nemici li leggono in _ready(); nelle scene restano solo modelli e animazioni.
## La curva (quanti colpi, quanti errori, quanto cresce con il rischio) è spiegata in docs/bilanciamento.md
## e controllata da tests/test_bilanciamento.tscn.

const FILE: String = "res://data/bilanciamento/personaggi.json"
## Slot i cui pezzi contano per attacco e difesa (la sacca no).
const SLOT_COMBATTIMENTO: Array[StringName] = [&"arma", &"scudo", &"elmo", &"corazza", &"stivali", &"amuleto"]

static var _dati: Dictionary = {}
static var _letti: bool = false


static func dati() -> Dictionary:
	if not _letti:
		_letti = true
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if letto is Dictionary:
			_dati = letto
		else:
			push_error("Bilanciamento: %s manca o non è un JSON valido" % FILE)
	return _dati


static func giocatore() -> Dictionary:
	return dati().get("giocatore", {})


static func nemico(tipo: StringName) -> Dictionary:
	return dati().get("nemici", {}).get(String(tipo), {})


static func esiste_nemico(tipo: StringName) -> bool:
	return dati().get("nemici", {}).has(String(tipo))


## Moltiplicatore di `cosa` ("vita" o "danno") dei nemici per il rischio della zona (1 verde, 2 arancione, 3 rossa).
static func moltiplicatore(rischio: int, cosa: String) -> float:
	var tabella: Dictionary = dati().get("rischio", {})
	return float(tabella.get(str(clampi(rischio, 1, 3)), {}).get(cosa, 1.0))


## Copia sul personaggio i valori di `valori`: "vita" va nel componente Health, il resto nei campi con lo stesso nome.
## Con `rischio` la vita e il danno dei nemici crescono come dice la tabella "rischio".
static func applica(personaggio: Node, valori: Dictionary, rischio: int = 1) -> void:
	for chiave: String in valori:
		var valore: Variant = valori[chiave]
		if chiave == "vita":
			var vita: Health = personaggio.get_node_or_null(^"Health") as Health
			if vita != null:
				vita.max_health = maxi(roundi(float(valore) * moltiplicatore(rischio, "vita")), 1)
				vita.reset()
		elif chiave == "attack_damage":
			personaggio.set(chiave, maxi(roundi(float(valore) * moltiplicatore(rischio, "danno")), 0))
		elif chiave in personaggio:
			# I numeri del JSON sono float: i campi interi li convertono da soli.
			personaggio.set(chiave, valore)


## Danno di un colpo normale del giocatore: a mani nude più i bonus d'attacco dei pezzi indossati.
static func attacco_giocatore() -> int:
	return int(giocatore().get("danno_senza_arma", 1)) + _somma_equip(&"attack_bonus")


## Difesa del giocatore: somma dei bonus di difesa dei pezzi indossati.
static func difesa_giocatore() -> int:
	return _somma_equip(&"defense_bonus")


## Probabilità di critico in più data dai pezzi indossati (rune, amuleti), mai oltre CRITICO_EQUIP_MASSIMO.
const CRITICO_EQUIP_MASSIMO: float = 0.3


static func critico_equip() -> float:
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	var spedizione: Node = albero.root.get_node_or_null(^"Spedizione") if albero != null else null
	if spedizione == null or not spedizione.has_method(&"pezzo_in"):
		return 0.0
	var totale: float = 0.0
	for slot: StringName in SLOT_COMBATTIMENTO:
		var pezzo: ItemData = spedizione.call(&"pezzo_in", slot) as ItemData
		if pezzo != null:
			totale += pezzo.critico_bonus
	return clampf(totale, 0.0, CRITICO_EQUIP_MASSIMO)


## Danno che resta dopo la difesa: danno x costante / (costante + difesa). Non scende mai sotto 1.
static func danno_ridotto(danno: int, difesa: int) -> int:
	if danno <= 0:
		return 0
	var costante: float = float(dati().get("difesa", {}).get("costante", 100.0))
	return maxi(roundi(danno * costante / (costante + maxf(float(difesa), 0.0))), 1)


static func _somma_equip(campo: StringName) -> int:
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	var spedizione: Node = albero.root.get_node_or_null(^"Spedizione") if albero != null else null
	if spedizione == null or not spedizione.has_method(&"pezzo_in"):
		return 0
	var totale: int = 0
	for slot: StringName in SLOT_COMBATTIMENTO:
		var pezzo: ItemData = spedizione.call(&"pezzo_in", slot) as ItemData
		if pezzo != null:
			totale += int(pezzo.get(campo))
	return totale
