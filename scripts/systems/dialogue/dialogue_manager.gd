extends Node
## Autoload "DialogueManager": esegue i dialoghi scritti in JSON in res://data/dialogues/.
## Il formato è spiegato in docs/sistemi.md. In breve:
## {
##   "start": "saluto",
##   "nodes": {
##     "saluto": { "speaker": "Hjalda", "text": "Ciao!", "next": "domanda" },
##     "domanda": { "speaker": "Hjalda", "text": "Ti serve qualcosa?", "choices": [
##         { "text": "Una pozione", "next": "pozione", "if": { "not_flag": "pozione_avuta" } },
##         { "text": "Niente", "next": null } ] },
##     "pozione": { "text": "Tieni.", "actions": [ { "give_item": "pozione_cura" }, { "set_flag": "pozione_avuta" } ] }
##   }
## }
## La UI (scenes/systems/dialogue_box.tscn) ascolta i segnali e chiama advance() / choose().

signal dialogue_started(dialogue_id: String)
## line = { "speaker": String, "text": String, "choices": Array[String] (vuoto se non ci sono scelte) }
signal line_shown(line: Dictionary)
signal dialogue_ended(dialogue_id: String)
## Emesso dall'azione { "event": "nome", "data": ... }: per aprire un negozio, avviare una missione, ecc.
signal dialogue_event(event_name: String, data: Variant)

const DIALOGUES_DIR: String = "res://data/dialogues"
## Limite di salti consecutivi senza testo, per non bloccare il gioco con un ciclo nel JSON.
const MAX_JUMPS: int = 64

var _cache: Dictionary = {}
var _dialogue_id: String = ""
var _data: Dictionary = {}
var _node: Dictionary = {}
## Scelte visibili del nodo corrente (già filtrate dalle condizioni).
var _choices: Array[Dictionary] = []


func is_active() -> bool:
	return not _dialogue_id.is_empty()


func get_current_dialogue() -> String:
	return _dialogue_id


## Avvia un dialogo per id (nome del file senza .json). Ritorna false se non esiste.
## Se un altro dialogo è in corso viene chiuso.
func start(dialogue_id: String, from_node: String = "") -> bool:
	var data: Dictionary = load_dialogue(dialogue_id)
	if data.is_empty():
		return false
	if is_active():
		end()
	_dialogue_id = dialogue_id
	_data = data
	dialogue_started.emit(dialogue_id)
	_go_to(from_node if not from_node.is_empty() else _resolve_next(data.get("start")))
	return true


## Passa alla battuta successiva. Non fa nulla se il giocatore deve scegliere.
func advance() -> void:
	if not is_active() or not _choices.is_empty():
		return
	_go_to(_resolve_next(_node.get("next")))


## Sceglie una delle scelte mostrate (indice nell'array "choices" di line_shown).
func choose(index: int) -> void:
	if not is_active() or index < 0 or index >= _choices.size():
		return
	var choice: Dictionary = _choices[index]
	_run_actions(choice.get("actions", []))
	_go_to(_resolve_next(choice.get("next")))


func end() -> void:
	if not is_active():
		return
	var finished: String = _dialogue_id
	_dialogue_id = ""
	_data = {}
	_node = {}
	_choices.clear()
	dialogue_ended.emit(finished)


func load_dialogue(dialogue_id: String) -> Dictionary:
	if _cache.has(dialogue_id):
		return _cache[dialogue_id]
	var path: String = "%s/%s.json" % [DIALOGUES_DIR, dialogue_id]
	if not FileAccess.file_exists(path):
		push_error("DialogueManager: dialogo '%s' non trovato (%s)" % [dialogue_id, path])
		return {}
	var json: JSON = JSON.new()
	var err: Error = json.parse(FileAccess.get_file_as_string(path))
	if err != OK or not json.data is Dictionary:
		push_error("DialogueManager: %s riga %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	var problems: PackedStringArray = validate(json.data)
	for problem in problems:
		push_error("DialogueManager: %s: %s" % [path, problem])
	if not problems.is_empty():
		return {}
	_cache[dialogue_id] = json.data
	return json.data


## Controlla un dialogo e ritorna l'elenco dei problemi (vuoto = tutto a posto).
## Usato dai test automatici su tutti i file in data/dialogues.
func validate(data: Dictionary) -> PackedStringArray:
	var problems: PackedStringArray = []
	var nodes: Variant = data.get("nodes")
	if not nodes is Dictionary or nodes.is_empty():
		return PackedStringArray(["manca 'nodes' o è vuoto"])
	_check_next(data.get("start"), nodes, "start", problems)
	for node_id: String in nodes:
		var node: Variant = nodes[node_id]
		if not node is Dictionary:
			problems.append("nodo '%s' non è un oggetto" % node_id)
			continue
		var has_text: bool = node.has("text")
		if not has_text and node.has("choices"):
			problems.append("nodo '%s' ha scelte ma non ha testo" % node_id)
		_check_next(node.get("next"), nodes, "nodo '%s'" % node_id, problems)
		_check_actions(node.get("actions", []), "nodo '%s'" % node_id, problems)
		for choice: Variant in node.get("choices", []):
			if not choice is Dictionary or not choice.has("text"):
				problems.append("nodo '%s': ogni scelta deve avere 'text'" % node_id)
				continue
			_check_next(choice.get("next"), nodes, "scelta '%s' del nodo '%s'" % [choice["text"], node_id], problems)
			_check_actions(choice.get("actions", []), "scelta '%s'" % choice["text"], problems)
	return problems


## Valuta una condizione. Formati:
## { "flag": "nome" } vero se il flag è impostato (e non false)
## { "flag": "nome", "equals": 2 }
## { "not_flag": "nome" }
## { "item": "pozione_cura", "qty": 2 } vero se nello zaino ce ne sono almeno 2
## { "all": [ ... ] }  { "any": [ ... ] }  { "not": { ... } }
func check_condition(condition: Variant) -> bool:
	if condition == null:
		return true
	if not condition is Dictionary:
		push_warning("DialogueManager: condizione non valida %s" % [condition])
		return false
	var c: Dictionary = condition
	if c.has("flag"):
		var ok: bool = GameState.get_flag(c["flag"]) == c["equals"] if c.has("equals") else GameState.has_flag(c["flag"])
		if not ok:
			return false
	if c.has("not_flag") and GameState.has_flag(c["not_flag"]):
		return false
	if c.has("item") and not GameState.inventory.has_item(StringName(c["item"]), int(c.get("qty", 1))):
		return false
	if c.has("all"):
		for sub: Variant in c["all"]:
			if not check_condition(sub):
				return false
	if c.has("any"):
		var any_ok: bool = false
		for sub: Variant in c["any"]:
			if check_condition(sub):
				any_ok = true
				break
		if not any_ok:
			return false
	if c.has("not") and check_condition(c["not"]):
		return false
	return true


func _go_to(node_id: String) -> void:
	var jumps: int = 0
	while true:
		if node_id.is_empty():
			end()
			return
		_node = _data["nodes"].get(node_id, {})
		_run_actions(_node.get("actions", []))
		if _node.has("text"):
			break
		# Nodo senza testo: serve solo a eseguire azioni o a scegliere un ramo.
		jumps += 1
		if jumps > MAX_JUMPS:
			push_error("DialogueManager: troppi salti senza testo in '%s' (ciclo?)" % _dialogue_id)
			end()
			return
		node_id = _resolve_next(_node.get("next"))
	_choices.clear()
	var labels: Array[String] = []
	for choice: Dictionary in _node.get("choices", []):
		if check_condition(choice.get("if")):
			_choices.append(choice)
			labels.append(str(choice["text"]))
	line_shown.emit({"speaker": str(_node.get("speaker", "")), "text": str(_node["text"]), "choices": labels})


## "next" può essere: null/assente (fine), "id_nodo", oppure una lista di rami
## [ { "if": {condizione}, "next": "id" }, { "next": "id_altrimenti" } ] dove vince il primo vero.
func _resolve_next(next: Variant) -> String:
	if next is String:
		return next
	if next is Array:
		for branch: Variant in next:
			if branch is Dictionary and check_condition(branch.get("if")):
				return _resolve_next(branch.get("next"))
	return ""


func _run_actions(actions: Variant) -> void:
	if not actions is Array:
		return
	for action: Variant in actions:
		if not action is Dictionary:
			continue
		var a: Dictionary = action
		if a.has("set_flag"):
			GameState.set_flag(a["set_flag"], a.get("value", true))
		if a.has("give_item"):
			GameState.inventory.add_item_by_id(StringName(a["give_item"]), int(a.get("qty", 1)))
		if a.has("take_item"):
			GameState.inventory.remove_item_by_id(StringName(a["take_item"]), int(a.get("qty", 1)))
		if a.has("event"):
			dialogue_event.emit(str(a["event"]), a.get("data"))


func _check_next(next: Variant, nodes: Dictionary, where: String, problems: PackedStringArray) -> void:
	if next == null:
		return
	if next is String:
		if not nodes.has(next):
			problems.append("%s: rimanda al nodo '%s' che non esiste" % [where, next])
	elif next is Array:
		for branch: Variant in next:
			if not branch is Dictionary:
				problems.append("%s: ogni ramo di 'next' deve essere un oggetto" % where)
			else:
				_check_next(branch.get("next"), nodes, where, problems)
	else:
		problems.append("%s: 'next' deve essere un testo, una lista o null" % where)


func _check_actions(actions: Variant, where: String, problems: PackedStringArray) -> void:
	if not actions is Array:
		problems.append("%s: 'actions' deve essere una lista" % where)
		return
	for action: Variant in actions:
		if not action is Dictionary:
			problems.append("%s: azione non valida" % where)
			continue
		for key in ["give_item", "take_item"]:
			if action.has(key) and not ItemDatabase.has_item(StringName(action[key])):
				problems.append("%s: l'oggetto '%s' non esiste in data/items" % [where, action[key]])
