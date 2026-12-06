extends Node
## Abilità attive del giocatore (autoload `Abilita`): quali esistono, quali sono sbloccate e pronte, i tempi di
## ricarica. I dati sono in data/abilita/abilita.json; cosa fa ogni abilità lo esegue il giocatore (player.gd).
## La forza viene da equipaggiamento e abilità, non dai livelli (docs/design.md): un'abilità si sblocca con un
## incarico o un boss, e vale per lo stile d'arma che si indossa (`richiede_slot`).

## Un'abilità si è appena sbloccata (c'è già il banner).
signal abilita_sbloccata(id: StringName)
## Un'abilità è stata usata: parte la ricarica.
signal abilita_usata(id: StringName)

const FILE: String = "res://data/abilita/abilita.json"

var _dati: Dictionary = {}
## id -> secondi che mancano.
var _ricariche: Dictionary = {}


func _ready() -> void:
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if letto is Dictionary:
		for id: String in letto:
			if letto[id] is Dictionary:
				_dati[StringName(id)] = letto[id]
	else:
		push_error("Abilita: %s manca o non è un JSON valido" % FILE)
	GameState.new_game_started.connect(azzera_ricariche)
	Incarichi.incarico_completato.connect(func(_id: StringName, _premi: Dictionary) -> void: controlla_sblocchi())
	GameState.flag_changed.connect(_su_flag)


func _process(delta: float) -> void:
	for id: StringName in _ricariche.keys():
		_ricariche[id] = float(_ricariche[id]) - delta
		if float(_ricariche[id]) <= 0.0:
			_ricariche.erase(id)


func _su_flag(nome: String, _valore: Variant) -> void:
	# Un segreto trovato può sbloccare un'abilità; il controllo parte dopo che il segreto ha mostrato il suo avviso.
	if nome.begins_with("segreto:"):
		controlla_sblocchi.call_deferred()


func elenco() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_dati.keys())
	return ids


func dati(id: StringName) -> Dictionary:
	return _dati.get(id, {})


## L'abilità legata a un'azione di input ("abilita_1"), o &"" se non ce n'è.
func del_tasto(azione: StringName) -> StringName:
	for id: StringName in _dati:
		if StringName(str(_dati[id].get("tasto", ""))) == azione:
			return id
	return &""


## Requisiti soddisfatti (incarico finito, flag): resta sbloccata per sempre, perché gli incarichi non si disfano.
func sbloccata(id: StringName) -> bool:
	if not _dati.has(id):
		return false
	var sblocco: Dictionary = _dati[id].get("sblocco", {})
	if sblocco.has("incarico") and Incarichi.stato(StringName(str(sblocco["incarico"]))) != Incarichi.Stato.FATTO:
		return false
	if sblocco.has("flag") and not GameState.has_flag(str(sblocco["flag"])):
		return false
	if sblocco.has("segreti_zona"):
		# Tutti i segreti di una zona: l'esplorazione paga con un'abilità, non solo con il bottino.
		var segreti: Vector2i = Mondo.segreti(StringName(str(sblocco["segreti_zona"])))
		if segreti.y <= 0 or segreti.x < segreti.y:
			return false
	return true


## Sbloccata e con il pezzo giusto indossato (es. uno scudo): il tasto si vede solo così.
func disponibile(id: StringName) -> bool:
	if not sbloccata(id):
		return false
	var slot: String = str(_dati[id].get("richiede_slot", ""))
	return slot.is_empty() or Spedizione.equip.has(StringName(slot))


## Da 1 (appena usata) a 0 (pronta), per il tasto.
func ricarica(id: StringName) -> float:
	return clampf(float(_ricariche.get(id, 0.0)) / maxf(float(dati(id).get("ricarica", 1.0)), 0.01), 0.0, 1.0)


func pronta(id: StringName) -> bool:
	return disponibile(id) and not _ricariche.has(id)


## Fa partire la ricarica. Ritorna false se l'abilità non è pronta.
func usa(id: StringName) -> bool:
	if not pronta(id):
		return false
	_ricariche[id] = float(dati(id).get("ricarica", 1.0))
	abilita_usata.emit(id)
	return true


## Tutte pronte subito (nuova partita, risveglio all'accampamento).
func azzera_ricariche() -> void:
	_ricariche.clear()


## Guarda se un'abilità con requisiti si è appena sbloccata: la segna nei flag (`abilita:<id>`), avvisa il
## giocatore e manda `abilita_sbloccata`. Ritorna quelle sbloccate ora.
func controlla_sblocchi() -> Array[StringName]:
	var nuove: Array[StringName] = []
	for id: StringName in _dati:
		var chiave: String = "abilita:%s" % id
		if (_dati[id].get("sblocco", {}) as Dictionary).is_empty() or GameState.has_flag(chiave) or not sbloccata(id):
			continue
		GameState.set_flag(chiave, true)
		nuove.append(id)
		print("[gioco] abilità sbloccata: %s" % id)
		Interfaccia.avviso("Nuova abilità", 5.0, str(_dati[id].get("nome", String(id))))
		abilita_sbloccata.emit(id)
	return nuove
