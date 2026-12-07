# Sistemi del mondo: dialoghi, zaino, equipaggiamento, banco da lavoro, salvataggio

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
| Ricette (`RecipeData`) e banco da lavoro (`Crafting`) | `scripts/systems/crafting/`, ricette in `data/recipes/` |
| Schermata zaino + banco da lavoro | `scenes/ui/schermata_zaino.tscn` (dentro l'autoload `Interfaccia`) |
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

## Equipaggiamento

Lo tiene l'autoload `Spedizione` (vedi `docs/spedizione.md`): `Spedizione.equipaggia(oggetto)`, `togli_equip(slot)`,
`pezzo_in(slot)`, segnale `equipaggiamento_cambiato`. Lo zaino usa questi comandi.
Un oggetto si indossa se ha `equip_slot` (uno di `arma`, `scudo`, `elmo`, `corazza`, `stivali`, `amuleto`, `sacca`)
e `max_stack = 1`; `attack_bonus` / `defense_bonus` sono i bonus mostrati nello zaino.

**Rune**: per ora una runa è un pezzo dello slot `amuleto` (una alla volta) con un bonus piccolo: `attack_bonus`,
`defense_bonus` o `critico_bonus` (probabilità di critico in più, `Bilanciamento.critico_equip()`, al massimo +30% in
tutto). Si creano al banco nella scheda "Rune" con i frammenti runici. Per una runa nuova bastano il `.tres`
dell'oggetto e quello della ricetta; incastonarle nei singoli pezzi arriverà con una schermata dedicata.

## Abilità attive (autoload `Abilita`)

`scripts/systems/abilita.gd` + `data/abilita/abilita.json`. La forza del personaggio viene da equipaggiamento e
abilità, non dai livelli: un'abilità si sblocca con un incarico (`sblocco`, come le zone) e vale finché si indossa
il pezzo del suo stile (`richiede_slot`, es. lo scudo). Cosa fa lo esegue `player.gd` (`_inizia_abilita`).

```gdscript
Abilita.elenco()              # Array[StringName]
Abilita.dati(id)              # nome, descrizione, tasto (azione di input), ricarica, come_sbloccare, numeri
Abilita.sbloccata(id)         # requisiti soddisfatti
Abilita.disponibile(id)       # sbloccata e con il pezzo giusto indossato: solo così il tasto si vede
Abilita.pronta(id)            # disponibile e non in ricarica
Abilita.ricarica(id)          # da 1 (appena usata) a 0 (pronta), per il tasto
Abilita.del_tasto(azione)     # l'abilità di un'azione ("abilita_1")
Abilita.abilita_sbloccata     # segnale (id); c'è già il banner "Nuova abilità"
Abilita.abilita_usata         # segnale (id)
```

Oggi c'è **Carica con lo scudo** (`abilita_1`, tasto L sulla tastiera): scatto di 5 m verso il nemico vicino, danno
dell'arma x1,5 a chi si incontra, vale come colpo forte (ferma chi sta caricando) ma non protegge, ricarica 8 s. Si sblocca con
l'incarico "Il guardiano del tumulo" e chiede uno scudo indossato.

**Urlo di guerra** (`abilita_2`, tasto U): stordisce per 2 s i nemici entro 6 m (1 s i boss), senza danno, ricarica
18 s. Non chiede equipaggiamento e si sblocca trovando tutti i segreti della Pietraia del Tumulo: lo sblocco
`{"segreti_zona": "<zona>"}` guarda `Mondo.segreti(zona)`. Lo stordimento passa da `Enemy.stordisci(secondi, secondi_boss)`,
che ferma anche un colpo in preparazione e poi dà al nemico la solita resistenza allo stordimento.

I tasti provvisori sono `PulsanteAbilita1` e `PulsanteAbilita2` in `scenes/combattimento/comandi_combattimento.tscn`: spariscono da soli se
l'Hud ha un `TouchScreenButton` con la stessa azione. Per un'abilità nuova: una voce nel JSON, un'azione di input
(`abilita_3`), un ramo in `Player._inizia_abilita`, e il bot la usa già (preme il tasto di ogni abilità pronta).

## Banco da lavoro (ricette)

Una ricetta è un file `.tres` in `data/recipes/` con script `RecipeData`
(in Godot: tasto destro su `data/recipes` → *Nuova risorsa* → `RecipeData`):

| Campo | Esempio |
|---|---|
| `result`, `result_amount` | `&"pozione_cura"`, `1` |
| `ingredients` | `{ &"lingotto_di_ferro": 2, &"legno": 1 }` |
| `category` | `Pozioni`, `Armi`, `Armature` o `Materiali` (le schede del banco) |
| `order` | posizione nella lista |
| `required_flag` | facoltativo: la ricetta compare solo quando quel flag di `GameState` è vero (es. dato da un dialogo) |

```gdscript
Crafting.available_recipes("Pozioni")
Crafting.max_crafts(ricetta, GameState.inventory)   # quante volte si può fare
Crafting.craft(ricetta, GameState.inventory)        # false senza ingredienti o senza posto: niente si consuma
Interfaccia.apri_banco()                             # apre la schermata sul banco (es. toccando un'incudine)
```

I test controllano che ogni ricetta usi oggetti esistenti, che ogni oggetto abbia un'icona e che gli slot siano validi.
"Nuova partita" dal menu dà gli oggetti di `GameState.STARTING_ITEMS`, per provare subito zaino e banco.

## Interfaccia (per chi aggiunge cose nel mondo)

- **Interagisci**: un nodo 3D nel gruppo `interagibili` con il metodo `interagisci(giocatore)` fa comparire il
  pulsante con la mano quando il giocatore è vicino (`raggio_interazione`, predefinito 2,5 m) e la scritta
  `testo_interazione` (es. "Parla", "Forgia"). Azione `interagisci`, su PC il tasto E: la gestisce solo l'Hud,
  gli oggetti non devono ascoltarla da soli.
- **Minimappa**: mostra nemici (gruppo `enemies`), interagibili e qualsiasi nodo 3D nel gruppo `punti_mappa`.
- **Vigore**: la barra gialla sotto la vita compare se il giocatore ha un figlio con `max_stamina`, `current`
  e segnale `changed(attuale, massimo)`.
- **Mappa del mondo**: `Interfaccia.apri_mappa()` (o `get_tree().call_group(&"ui_mondo", &"apri_mappa")`) apre `SchermataMappa`; si apre anche toccando la minimappa e dal menu di pausa. Legge `Mondo.scheda(id)`; la pergamena si rigenera con `python3 tools/genera_mappa_mondo.py` (le zone non sono disegnate lì: la posizione è il campo `mappa` di `data/zone/<id>.json`).
- **Avvisi**: `Interfaccia.avviso("Testo", secondi, "riga piccola")` mostra un banner in alto al centro (in coda se
  ce n'è già uno). Le notifiche "+N oggetto", "Ora puoi creare" e i messaggi della spedizione sono automatici
  (`scripts/ui/avvisi.gd`): non serve chiamarli.
- **Obiettivo a schermo**: `Interfaccia.mostra_obiettivo("testo")` scrive una riga sotto le barre in alto a
  sinistra, `Interfaccia.nascondi_obiettivo()` la toglie, `Interfaccia.obiettivo` è il testo corrente. Lo usa il
  tutorial; un incarico seguito può usarlo quando il tutorial è finito (flag `tutorial_fatto` di `GameState`).
- **Tutorial** (`scripts/systems/tutorial.gd`, nodo `Tutorial` in `scenes/main.tscn`, gruppo `tutorial`): i passi sono
  in `data/tutorial/prima_zona.json` (`evento`: `cammina`, `vicino_a`, `colpi_a_bersaglio`, `schivata`,
  `nodo_raccolto`, `bottino_preso`, `rientro`). L'avanzamento sta nei flag `tutorial_passo` e `tutorial_fatto`; si
  salta dal menu di pausa. Segnali `passo_cambiato(indice)` e `finito(saltato)`.
- **Zaino**: pulsante in alto a destra, tasto I o Tab su PC, oppure `Interfaccia.apri_zaino()`.
- Grafica: tema `assets/ui/tema_invernale.tres` con le varianti `Titolo`, `Sottotitolo`, `PulsanteOro`, `Slot`,
  `Scheda` e `PannelloSemplice`. Cornici e icone si rigenerano con `tools/genera_ui.py` e `tools/genera_icone.py`.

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
