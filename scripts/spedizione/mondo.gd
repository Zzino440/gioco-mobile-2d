extends Node
## Autoload `Mondo`: le zone della mappa del mondo, quali sono aperte e cosa mostrare di ognuna.
## È solo logica e dati (data/spedizione/mondo.json e data/zone/<id>.json): la schermata della mappa legge
## `scheda()` e ascolta `zona_sbloccata`; il viaggio vero arriva con le scene delle zone nuove.
##
## Sblocco di una zona (campo "sblocco" nel suo file, vuoto = aperta dall'inizio; tutte le condizioni insieme):
## - "incarico": id di un incarico da portare a termine;
## - "flag": nome di un flag di GameState;
## - "oggetto": id di un oggetto da possedere (zaino, magazzino o indossato).

## Una zona si è appena aperta (non parte per quelle aperte dall'inizio, né al caricamento di una partita).
signal zona_sbloccata(id: StringName)

const FILE_MONDO: String = "res://data/spedizione/mondo.json"
const COLORI: Array[String] = ["", "verde", "arancione", "rossa"]

var _zone: Array[StringName] = []
## Porta accanto a cui compare il giocatore nella prossima scena (vedi Porta); &"" = punto di partenza della scena.
var porta_arrivo: StringName = &""


func _ready() -> void:
	var testo: String = FileAccess.get_file_as_string(FILE_MONDO)
	var dati: Variant = JSON.parse_string(testo) if not testo.is_empty() else null
	if dati is Dictionary:
		for id: Variant in (dati as Dictionary).get("zone", []):
			_zone.append(StringName(str(id)))
	Incarichi.incarico_completato.connect(func(_id: StringName, _ricompense: Dictionary) -> void: controlla_sblocchi())
	GameState.flag_changed.connect(_su_flag)


## Le zone della mappa, nell'ordine di data/spedizione/mondo.json.
func zone() -> Array[StringName]:
	return _zone.duplicate()


## true se il giocatore può andarci (requisiti di "sblocco" soddisfatti).
func sbloccata(id: StringName) -> bool:
	if not Spedizione.esiste_zona(id):
		return false
	# Una zona già aperta resta aperta, anche se una versione nuova del gioco ne cambia il requisito.
	if GameState.has_flag("zona_aperta:%s" % id):
		return true
	var sblocco: Dictionary = Spedizione.dati_zona(id).get("sblocco", {})
	if sblocco.has("incarico") and Incarichi.stato(StringName(str(sblocco["incarico"]))) != Incarichi.Stato.FATTO:
		return false
	if sblocco.has("flag") and not GameState.has_flag(str(sblocco["flag"])):
		return false
	if sblocco.has("oggetto") and Spedizione.possiede(StringName(str(sblocco["oggetto"]))) <= 0:
		return false
	return true


## true se la zona è aperta e la sua scena esiste già nel gioco.
func giocabile(id: StringName) -> bool:
	var scena: String = str(Spedizione.dati_zona(id).get("scena", ""))
	return sbloccata(id) and not scena.is_empty() and ResourceLoader.exists(scena)


## Segreti della zona già trovati e in tutto: (trovati, totale). Vale anche da un'altra zona, perché legge i flag.
func segreti(id: StringName) -> Vector2i:
	var trovati: int = 0
	var elenco: Array = Spedizione.dati_zona(id).get("segreti", [])
	for segreto: Variant in elenco:
		if int(GameState.get_flag("segreto:%s" % str(segreto), 0)) >= Segreto.TROVATO:
			trovati += 1
	return Vector2i(trovati, elenco.size())


## Tutto quello che la mappa del mondo mostra di una zona. {} se la zona non esiste.
func scheda(id: StringName) -> Dictionary:
	var dati: Dictionary = Spedizione.dati_zona(id)
	if dati.is_empty():
		return {}
	var rischio: int = clampi(int(dati.get("rischio", 1)), 1, 3)
	var materiali: Array[ItemData] = []
	for materiale: Variant in dati.get("materiali", []):
		var oggetto: ItemData = ItemDatabase.get_item(StringName(str(materiale)))
		if oggetto != null:
			materiali.append(oggetto)
	var posizione: Array = dati.get("mappa", [0.5, 0.5])
	var aperta: bool = sbloccata(id)
	var quanti: Vector2i = segreti(id)
	return {
		"id": id,
		"nome": str(dati.get("nome", String(id))),
		"descrizione": str(dati.get("descrizione", "")),
		"rischio": rischio,
		"colore": COLORI[rischio],
		"protetta": bool(dati.get("morte_protetta", false)),
		"consigliato": str(dati.get("consigliato", "")),
		"materiali": materiali,
		"segreti_trovati": quanti.x,
		"segreti_totali": quanti.y,
		"sbloccata": aperta,
		"giocabile": giocabile(id),
		"come_sbloccare": "" if aperta else str(dati.get("come_sbloccare", "Non ancora raggiungibile")),
		"mappa": Vector2(float(posizione[0]), float(posizione[1])),
	}


## La zona dell'accampamento (la prima dell'elenco): lì si torna col corno o dopo una caduta.
func casa() -> StringName:
	return _zone[0] if not _zone.is_empty() else &""


## true se la zona si raggiunge in viaggio (scena diversa da quella dell'accampamento).
func lontana(id: StringName) -> bool:
	return id != casa() and str(Spedizione.dati_zona(id).get("scena", "")) != str(Spedizione.dati_zona(casa()).get("scena", ""))


## Si viaggia solo dall'accampamento, verso una zona aperta e costruita: da una spedizione si torna prima col corno.
func puo_viaggiare(id: StringName) -> bool:
	return giocabile(id) and not Spedizione.in_spedizione()


## Riporta alla scena dell'accampamento (dopo il corno o una caduta in una zona lontana).
func torna_a_casa() -> void:
	var scena: String = str(Spedizione.dati_zona(casa()).get("scena", ""))
	if scena.is_empty() or not is_inside_tree():
		return
	if not Spedizione.in_spedizione():
		# All'accampamento la zona corrente è quella di casa: i suoi nemici non devono ereditare il rischio dell'altra.
		Spedizione.zona = casa()
	print("[gioco] ritorno alla scena dell'accampamento")
	get_tree().change_scene_to_file.call_deferred(scena)


## Passa da una porta: carica la scena di destinazione e fa comparire il giocatore accanto alla porta `arrivo`.
## La spedizione continua (il sotto-dungeon ha la stessa zona di fuori).
func passa_porta(scena: String, arrivo: StringName) -> void:
	if scena.is_empty() or not is_inside_tree():
		return
	porta_arrivo = arrivo
	get_tree().change_scene_to_file.call_deferred(scena)


## Guarda se una zona con requisiti si è appena aperta: la segna nei flag (`zona_aperta:<id>`), avvisa il
## giocatore e manda `zona_sbloccata`. Ritorna le zone aperte ora.
func controlla_sblocchi() -> Array[StringName]:
	var nuove: Array[StringName] = []
	for id: StringName in _zone:
		var chiave: String = "zona_aperta:%s" % id
		if (Spedizione.dati_zona(id).get("sblocco", {}) as Dictionary).is_empty() or GameState.has_flag(chiave) or not sbloccata(id):
			continue
		GameState.set_flag(chiave, true)
		nuove.append(id)
		var nome: String = str(Spedizione.dati_zona(id).get("nome", String(id)))
		print("[gioco] zona sbloccata: %s" % id)
		Interfaccia.avviso("Nuova zona sulla mappa", 4.5, nome)
		zona_sbloccata.emit(id)
	return nuove


func _su_flag(nome: String, _valore: Variant) -> void:
	# I propri flag non contano; gli altri possono essere il requisito di una zona.
	if not nome.begins_with("zona_aperta:"):
		controlla_sblocchi()
