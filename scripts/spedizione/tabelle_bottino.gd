class_name TabelleBottino
extends RefCounted
## Tabelle di bottino, lette da data/bottino/: contenitori.json (contenitori) e nemici.json (nemici sconfitti).
##
## Ogni tipo di contenitore dice cosa c'è dentro:
## - "garantiti": oggetti che escono sempre (nessuna apertura è a mani vuote);
## - "tiri": [minimo, massimo] estrazioni a caso tra le "voci", in base al "peso";
## - una voce "raro" pesa di più nelle zone rischiose e dopo aperture sfortunate;
##   "rischio_min" la tiene fuori dalle zone troppo tranquille; una voce con "oggetto" vuoto non dà niente;
## - "raro_garantito_dopo": dopo tante aperture senza niente di raro, il raro è sicuro.
##
## estrai() è una funzione pura: stessa tabella, stesso rischio, stesso generatore e stessa sfortuna
## danno lo stesso risultato. Così il risultato si può provare nei test e, un domani, calcolare su un server.

const FILE: String = "res://data/bottino/contenitori.json"
const FILE_NEMICI: String = "res://data/bottino/nemici.json"
## Quanto pesa in più una voce rara per ogni livello di rischio oltre il primo, e per ogni apertura sfortunata.
const BONUS_RARO_PER_RISCHIO: float = 0.6
const BONUS_RARO_PER_SFORTUNA: float = 0.35

static var _tabelle: Dictionary = {}
static var _lette: bool = false


static func tutte() -> Dictionary:
	if not _lette:
		_lette = true
		_tabelle = {}
		for file: String in [FILE, FILE_NEMICI]:
			var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
			if letto is Dictionary:
				_tabelle.merge(letto)
			else:
				push_error("TabelleBottino: %s manca o non è un JSON valido" % file)
	return _tabelle


static func esiste(tipo: StringName) -> bool:
	return tutte().has(String(tipo))


static func tabella(tipo: StringName) -> Dictionary:
	return tutte().get(String(tipo), {})


## Aspetto del contenitore (dimensioni e colori), per riconoscerlo a colpo d'occhio. {} se non indicato.
static func aspetto(tipo: StringName) -> Dictionary:
	return tabella(tipo).get("aspetto", {})


## Oggetto che serve per aprire il contenitore (non si consuma), o &"" se è aperto a tutti.
static func chiave(tipo: StringName) -> StringName:
	return StringName(str(tabella(tipo).get("chiave", "")))


static func nome(tipo: StringName) -> String:
	return str(tabella(tipo).get("nome", String(tipo)))


## Estrae il contenuto di un contenitore.
## Ritorna { "oggetti": [[id, quantità]...], "raro": bool } (raro = è uscita almeno una voce rara).
static func estrai(tipo: StringName, rischio: int, rng: RandomNumberGenerator, sfortuna: int = 0) -> Dictionary:
	var dati: Dictionary = tabella(tipo)
	var quantita: Dictionary = {}
	var ordine: Array[String] = []
	var uscito_raro: bool = false
	for voce: Dictionary in dati.get("garantiti", []):
		_aggiungi(quantita, ordine, voce, rng)
	var ammesse: Array[Dictionary] = []
	var rare: Array[Dictionary] = []
	for voce: Dictionary in dati.get("voci", []):
		if int(voce.get("rischio_min", 1)) > rischio:
			continue
		ammesse.append(voce)
		if bool(voce.get("raro", false)):
			rare.append(voce)
	var tiri_possibili: Array = dati.get("tiri", [1, 1])
	var tiri: int = rng.randi_range(int(tiri_possibili[0]), int(tiri_possibili[1])) if not ammesse.is_empty() else 0
	var moltiplicatore_raro: float = 1.0 + BONUS_RARO_PER_RISCHIO * maxi(rischio - 1, 0) + BONUS_RARO_PER_SFORTUNA * maxi(sfortuna, 0)
	for i: int in tiri:
		var scelta: Dictionary
		# Protezione dalla sfortuna: troppe aperture senza raro, il primo tiro è raro di sicuro.
		if i == 0 and not rare.is_empty() and sfortuna >= int(dati.get("raro_garantito_dopo", 999)):
			scelta = _pesca(rare, rng, 1.0)
		else:
			scelta = _pesca(ammesse, rng, moltiplicatore_raro)
		uscito_raro = uscito_raro or bool(scelta.get("raro", false))
		_aggiungi(quantita, ordine, scelta, rng)
	var oggetti: Array = []
	for id: String in ordine:
		oggetti.append([id, int(quantita[id])])
	return {"oggetti": oggetti, "raro": uscito_raro}


## true se la tabella può dare qualcosa di raro a quel rischio (serve per contare la sfortuna).
static func ha_rari(tipo: StringName, rischio: int) -> bool:
	for voce: Dictionary in tabella(tipo).get("voci", []):
		if bool(voce.get("raro", false)) and int(voce.get("rischio_min", 1)) <= rischio:
			return true
	return false


static func _pesca(voci: Array[Dictionary], rng: RandomNumberGenerator, moltiplicatore_raro: float) -> Dictionary:
	var totale: float = 0.0
	for voce: Dictionary in voci:
		totale += _peso(voce, moltiplicatore_raro)
	var punto: float = rng.randf() * totale
	for voce: Dictionary in voci:
		punto -= _peso(voce, moltiplicatore_raro)
		if punto <= 0.0:
			return voce
	return voci[voci.size() - 1]


static func _peso(voce: Dictionary, moltiplicatore_raro: float) -> float:
	return float(voce.get("peso", 1.0)) * (moltiplicatore_raro if bool(voce.get("raro", false)) else 1.0)


static func _aggiungi(quantita: Dictionary, ordine: Array[String], voce: Dictionary, rng: RandomNumberGenerator) -> void:
	var id: String = str(voce.get("oggetto", ""))
	if id == "":
		return # voce "niente"
	var quanti: Array = voce.get("quantita", [1, 1])
	if not quantita.has(id):
		ordine.append(id)
	quantita[id] = int(quantita.get(id, 0)) + rng.randi_range(int(quanti[0]), int(quanti[1]))
