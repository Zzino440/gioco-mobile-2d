# Sistemi del mondo: dialoghi, zaino, salvataggio

Tre sistemi indipendenti dalle scene, pensati perché player, NPC e menu ci si aggancino.

| Cosa | Dove |
|---|---|
| Autoload `SaveManager` (file su `user://salvataggi/`) | `scripts/systems/save_manager.gd` |
| Autoload `GameState` (flag del mondo, zaino, tempo di gioco) | `scripts/systems/game_state.gd` |
| Autoload `DialogueManager` | `scripts/systems/dialogue/dialogue_manager.gd` |
| Riquadro dei dialoghi | `scenes/systems/dialogue_box.tscn` |
| Oggetti: `ItemData`, `Inventory`, `ItemDatabase`, `Pickup` | `scripts/systems/inventory/` |
| Oggetto a terra da raccogliere (2D / 3D) | `scenes/systems/pickup.tscn`, `scenes/systems/pickup_3d.tscn` |
| Definizioni degli oggetti (`.tres`) | `data/items/` |
| Dialoghi (`.json`) | `data/dialogues/` |
| Demo | `scenes/demo/demo_sistemi.tscn` |
| Test | `tests/test_sistemi.tscn`, `tools/demo_sistemi_test.mjs` |
| Ciclo della spedizione (magazzino, equipaggiamento, caduta) | [`spedizione.md`](spedizione.md) |
| Raccolta: alberi, rocce, vene, erbe e attrezzi | [`raccolta.md`](raccolta.md) |

## Provare la demo

- **In Godot**: apri `scenes/demo/demo_sistemi.tscn` e premi **F6**.
- **Sul telefono**: aggiungi `?scena=demo_sistemi` all'indirizzo della build web.
  Funziona per ogni scena in `scenes/demo/` (autoload `UrlSceneLoader`, solo nella build web).
- **Test senza grafica**: `godot --headless res://tests/test_sistemi.tscn`.

## Oggetti e zaino

Un oggetto è un file `.tres` in `data/items/` con script `ItemData`. L'`id` è il nome del file
(`pozione_cura.tres` → `pozione_cura`) e non va più cambiato dopo l'uscita del gioco, perché è quello che finisce nei salvataggi.
In Godot: tasto destro su `data/items` → *Nuova risorsa* → `ItemData`.

Campi principali: `display_name`, `description`, `icon`, `category`, `max_stack` (1 = non si impila), `value`,
`usable`, `consumed_on_use`, `effect` (es. `cura`) ed `effect_value`.

```gdscript
GameState.inventory.add_item_by_id(&"pelle_di_lupo", 3)   # ritorna quante copie non ci stavano
GameState.inventory.has_item(&"chiave_della_cripta")
GameState.inventory.remove_item_by_id(&"pelle_di_lupo", 3)
GameState.inventory.use_item(&"pozione_cura", player)     # chiama player.apply_item_effect(...)
GameState.inventory.changed.connect(_aggiorna_ui)         # la UI si aggiorna da sola
```

Chi usa un oggetto implementa `apply_item_effect(effect: StringName, value: float, item: ItemData) -> bool`
e ritorna `false` per rifiutarlo (es. salute già piena: la pozione non si consuma).

**Oggetti a terra**: istanzia `scenes/systems/pickup.tscn` e imposta `item` e `amount`. Si raccoglie quando ci entra
un corpo del gruppo `player`, o toccandolo se `tap_to_pick` è attivo. Una volta raccolto non ricompare,
nemmeno dopo aver caricato (flag `raccolto:<scena>:<percorso nodo>`).
In 3D si usa `scenes/systems/pickup_3d.tscn` (`Pickup3D`, Area3D): stessa logica, si raccoglie entrandoci; il modello va al posto del figlio `Segnaposto`.

## Dialoghi

Un dialogo è un file JSON in `data/dialogues/`; si avvia con `DialogueManager.start("hjalda_fabbra")`.
Basta avere `dialogue_box.tscn` nella scena: si apre da solo, il tocco fa scorrere il testo e i tocchi non arrivano al gioco.

```json
{
	"start": [
		{ "if": { "flag": "hjalda_conosciuta" }, "next": "bentornato" },
		{ "next": "primo_incontro" }
	],
	"nodes": {
		"primo_incontro": {
			"speaker": "Hjalda",
			"text": "Un viso nuovo a Skarnvik.",
			"actions": [ { "set_flag": "hjalda_conosciuta" } ],
			"next": "menu"
		},
		"menu": {
			"speaker": "Hjalda",
			"text": "Che ti serve?",
			"choices": [
				{ "text": "Ecco 3 pelli.", "next": "scambio", "if": { "item": "pelle_di_lupo", "qty": 3 } },
				{ "text": "Niente.", "next": null }
			]
		}
	}
}
```

- `next`: id del nodo, `null` (fine), oppure lista di rami `[{ "if": ..., "next": ... }, { "next": ... }]` (vince il primo vero).
- Un nodo **senza `text`** non si vede: serve solo per azioni o per scegliere un ramo.
- `choices`: ogni scelta ha `text`, `next`, e facoltativi `if` (se falsa la scelta è nascosta) e `actions`.
- **Condizioni**: `{ "flag": "x" }`, `{ "flag": "x", "equals": 2 }`, `{ "not_flag": "x" }`,
  `{ "item": "id", "qty": 2 }`, `{ "all": [...] }`, `{ "any": [...] }`, `{ "not": {...} }`.
- **Azioni** (eseguite quando si entra nel nodo o si sceglie): `{ "set_flag": "x", "value": 3 }`,
  `{ "give_item": "id", "qty": 1 }`, `{ "take_item": "id", "qty": 1 }`,
  `{ "event": "apri_negozio", "data": ... }` → segnale `DialogueManager.dialogue_event` per il codice di gioco.

I test controllano tutti i file in `data/dialogues/` (nodi inesistenti, oggetti inesistenti, JSON rotto),
quindi un errore di battitura blocca la build invece di arrivare sul telefono.

## Salvataggio

```gdscript
SaveManager.save_game(0)            # slot 0..2
SaveManager.has_save(0)
SaveManager.get_save_info(0)        # { salvato_il, scena, tempo_di_gioco } senza caricare
SaveManager.get_latest_slot()       # -1 se non c'è nessun salvataggio
SaveManager.load_game(0)
SaveManager.delete_save(0)
GameState.new_game()                # azzera flag, zaino e tempo
```

Il file è JSON leggibile (`user://salvataggi/slot_0.json`), scritto prima in un file temporaneo e poi rinominato:
se il telefono si spegne a metà il vecchio salvataggio resta intatto. Ha `versione_formato`: se il formato cambia,
si aggiunge una migrazione in `SaveManager._migrate()` invece di rompere i salvataggi dei giocatori.

### Agganciare il player (o un forziere, un NPC...)

```gdscript
var save_key: String = "giocatore"   # unica in tutto il gioco

func _ready() -> void:
	add_to_group(SaveManager.SAVE_GROUP)   # "salvabile"
	SaveManager.restore(self)              # se si arriva da "Continua", riprende i dati

func get_save_data() -> Dictionary:
	return {"pos": SaveManager.vec2_to_data(global_position), "salute": health.current}

func load_save_data(data: Dictionary) -> void:
	global_position = SaveManager.data_to_vec2(data.get("pos"), global_position)
	health.current = int(data.get("salute", health.current))
```

Funziona con qualsiasi nodo, 2D o 3D: per le posizioni 3D ci sono `SaveManager.vec3_to_data()` / `data_to_vec3()`.
Solo tipi JSON nei dati (numeri, testi, bool, liste, dizionari). I numeri tornano come `float`: usare `int(...)` dove serve.

### Pulsante "Continua" del menu

```gdscript
var slot: int = SaveManager.get_latest_slot()
continua_button.visible = slot >= 0

func _on_continua_pressed() -> void:
	var scena: String = SaveManager.get_save_info(slot).get("scena", "res://scenes/main.tscn")
	SaveManager.load_game(slot)
	get_tree().change_scene_to_file(scena)
```

"Nuova partita": `GameState.new_game()` e poi si apre la prima scena.
