class_name DoveSiTrova
extends RefCounted
## "Dove si trova": da dove arriva un oggetto, ricavato dai file dati (nodi di raccolta, bottino di nemici e
## contenitori, ricette). Niente testi scritti a mano: se cambia una tabella, cambia anche l'indicazione.
##
##     DoveSiTrova.fonti(&"pelle_di_lupo")   # [{ tipo, id, nome, peso, serve }...] dalla più sicura
##     DoveSiTrova.testo(&"pelle_di_lupo")   # "Lupo, Cassa di legno"
##     DoveSiTrova.testo(&"pietra")          # "Sassi" finché il piccone manca, poi "Roccia, Sassi"
##     DoveSiTrova.testo(&"rame_grezzo")     # "Vena di rame (serve Piccone di pietra)" finché il piccone manca
##     DoveSiTrova.testo(&"corazza_di_pelle") # "Banco da lavoro: 2 Pelle di lupo, 6 Osso di draugr"

const FILE_NEMICI: String = "res://data/bottino/nemici.json"
const FILE_CONTENITORI: String = "res://data/bottino/contenitori.json"
## Sotto questa parte del bottino una fonte è un colpo di fortuna, non un'indicazione (se ce ne sono di migliori).
const PARTE_MINIMA: float = 0.1

static var _cache: Dictionary = {}


## Le fonti di un oggetto, dalla più sicura. `peso` va da 0 a 100: 100 = esce sempre.
## `serve` è il nome dell'attrezzo che manca per raccoglierlo adesso ("" se si può già).
static func fonti(id: StringName) -> Array[Dictionary]:
	var trovate: Array[Dictionary] = []
	var raccolta: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Raccolta")
	if raccolta != null:
		for tipo: Variant in raccolta.call(&"tipi"):
			var dati: Dictionary = raccolta.call(&"dati_tipo", StringName(str(tipo)))
			for resa: Array in dati.get("resa", []):
				if str(resa[0]) != String(id):
					continue
				# Il pezzo di contorno (1 pietra da una vena) non è il posto dove cercarlo.
				var principale: bool = resa == (dati.get("resa", []) as Array)[0]
				var attrezzo: StringName = StringName(str(dati.get("attrezzo", "mano")))
				var livello: int = int(dati.get("livello", 1))
				var manca: bool = int(raccolta.call(&"livello", attrezzo)) < livello
				trovate.append({"tipo": "nodo", "id": str(tipo), "nome": str(dati.get("nome", tipo)),
					# Prima quello che si può prendere adesso; a parità, alberi e rocce prima di rami e sassi.
					"peso": (100.0 if principale else 9.0) - livello - (50.0 if manca else 0.0) - (3.0 if attrezzo == &"mano" else 0.0),
					"serve": str(raccolta.call(&"nome_attrezzo", attrezzo, livello)) if manca else ""})
	for voce: Dictionary in _da_tabelle(FILE_NEMICI, "nemico", id):
		trovate.append(voce)
	for voce: Dictionary in _da_tabelle(FILE_CONTENITORI, "contenitore", id):
		trovate.append(voce)
	trovate.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["peso"]) > float(b["peso"]))
	return trovate


## La ricetta che crea l'oggetto, se c'è (anche se non è ancora stata imparata).
static func ricetta(id: StringName) -> RecipeData:
	for candidata: RecipeData in Crafting.all_recipes():
		if candidata.result == id:
			return candidata
	return null


## Una riga breve per l'interfaccia: le `massimo` fonti migliori, o gli ingredienti se si crea al banco.
## Stringa vuota se l'oggetto non ha fonti note.
static func testo(id: StringName, massimo: int = 2) -> String:
	var da_creare: RecipeData = ricetta(id)
	if da_creare != null:
		var ingredienti: PackedStringArray = PackedStringArray()
		for ingrediente: StringName in da_creare.ingredients:
			var oggetto: ItemData = ItemDatabase.get_item(ingrediente)
			ingredienti.append("%d %s" % [int(da_creare.ingredients[ingrediente]), oggetto.display_name if oggetto != null else String(ingrediente)])
		return "Banco da lavoro: %s" % ", ".join(ingredienti)
	var nomi: PackedStringArray = PackedStringArray()
	var tutte: Array[Dictionary] = fonti(id)
	for fonte: Dictionary in tutte:
		if nomi.size() >= massimo or (not nomi.is_empty() and float(fonte["peso"]) < PARTE_MINIMA * 100.0):
			break
		# Dopo la prima, una fonte che vuole un attrezzo ancora da costruire è solo rumore.
		if not nomi.is_empty() and not str(fonte["serve"]).is_empty():
			continue
		nomi.append(str(fonte["nome"]) if str(fonte["serve"]).is_empty() else "%s (serve %s)" % [fonte["nome"], fonte["serve"]])
	return ", ".join(nomi)


static func _da_tabelle(file: String, tipo: String, id: StringName) -> Array[Dictionary]:
	if not _cache.has(file):
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		_cache[file] = letto if letto is Dictionary else {}
	var trovate: Array[Dictionary] = []
	var tabelle: Dictionary = _cache[file]
	for nome_tabella: String in tabelle:
		if not (tabelle[nome_tabella] is Dictionary):
			continue
		var tabella: Dictionary = tabelle[nome_tabella]
		var peso: float = 0.0
		for garantito: Dictionary in tabella.get("garantiti", []):
			if str(garantito.get("oggetto", "")) == String(id):
				peso = 100.0
		if peso == 0.0:
			var totale: float = 0.0
			var suo: float = 0.0
			for voce: Dictionary in tabella.get("voci", []):
				totale += float(voce.get("peso", 0))
				if str(voce.get("oggetto", "")) == String(id):
					suo += float(voce.get("peso", 0))
			if suo > 0.0 and totale > 0.0:
				peso = 100.0 * suo / totale
		if peso > 0.0:
			# A parità, un nemico si incontra più spesso di un contenitore; un boss si batte una volta, non è una fonte.
			var parte: float = 0.6
			if tipo == "nemico":
				parte = 0.9
				if bool(Bilanciamento.nemico(StringName(nome_tabella)).get("boss", false)):
					parte = 0.5 if peso == 100.0 else 0.05
			trovate.append({"tipo": tipo, "id": nome_tabella, "nome": str(tabella.get("nome", nome_tabella)),
				"peso": peso * parte, "serve": ""})
	return trovate
