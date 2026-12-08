# Ciclo della spedizione

Il ciclo descritto in [`design.md`](design.md) (accampamento → spedizione → ritorno) vive nell'autoload
**`Spedizione`** (`scripts/spedizione/spedizione.gd`). Non conosce scene né interfaccia: tiene lo stato, applica
le regole ed emette segnali. Scene e schermate chiamano i suoi comandi e ascoltano i segnali.

| Cosa | Dove |
|---|---|
| Autoload `Spedizione` | `scripts/spedizione/spedizione.gd` |
| Zone (rischio, protezione dalla perdita) | `data/zone/<id>.json` |
| Regole (posti sicuri di partenza, corredo base, cosa va in magazzino da solo) | `data/spedizione/regole.json` |
| Tabelle di bottino dei contenitori | `data/bottino/contenitori.json`, `scripts/spedizione/tabelle_bottino.gd` |
| Scene del mondo: contenitore, pietra del corno, sacco a terra | `scenes/spedizione/` |
| Collegamento tra una zona e il ciclo (`SpedizioneZona`) | `scripts/spedizione/spedizione_zona.gd`, `scenes/spedizione/spedizione_valle.tscn` |
| Comandi e messaggi provvisori | `scenes/spedizione/comandi_spedizione.tscn` |
| Demo (`?scena=demo_spedizione` nella build web) | `scenes/demo/demo_spedizione.tscn` |
| Autoload `Incarichi`, incarichi e abitanti | `scripts/spedizione/incarichi.gd`, `data/incarichi/` |
| Test | `tests/test_spedizione.tscn`, `tests/test_spedizione_valle.tscn`, `tests/test_incarichi.tscn`, `tools/demo_spedizione_test.mjs` |

## Stato

| Proprietà | Significato |
|---|---|
| `fase` | `Fase.ACCAMPAMENTO`, `IN_SPEDIZIONE`, `ESTRAZIONE` (corno suonato, si resiste) |
| `zona` | Zona corrente (o l'ultima visitata) |
| `zaino` | Lo zaino della spedizione: è `GameState.inventory`, a posti limitati |
| `magazzino` | `Inventory` senza limite, all'accampamento |
| `equip` | Pezzi indossati, `slot → ItemData`. Slot: `arma`, `scudo`, `elmo`, `corazza`, `stivali`, `amuleto`, `sacca` |
| `sacca_sicura` | `Inventory` degli oggetti protetti; `max_slots` sono i posti che può ancora usare |
| `equip_protetti` | Slot indossati protetti (ognuno occupa un posto sicuro) |
| `sacco` | `{}` oppure `{ zona, pos, oggetti, equip }`: ciò che si è perso, a terra dove si è caduti |
| `bottino_spedizione` | `id → quantità` raccolti nella spedizione in corso |

Tutti gli inventari sono `Inventory`: per ridisegnarsi basta collegarsi al loro segnale `changed`.

## Comandi

Ogni comando controlla le regole e ritorna l'esito (`bool`, quantità spostata o dizionario): l'interfaccia non deve ripeterle.

```gdscript
Spedizione.parti(&"valle_innevata")        # dall'accampamento verso una zona
Spedizione.suona_corno()                   # in spedizione: comincia l'estrazione
Spedizione.interrompi_estrazione()         # ci si è allontanati dall'uscita
Spedizione.completa_estrazione()           # ritorno col corno: materiali in magazzino, ritorna il riepilogo
Spedizione.rientra_a_piedi()               # ritorno camminando fino all'accampamento: stesso riepilogo
Spedizione.cadi(posizione)                 # caduta: ritorna { protetta, perso, salvato, sacco }
Spedizione.recupera_sacco()                # sul posto: ritorna { recuperati, rimasti }
Spedizione.valore_a_rischio()              # quanto si perderebbe cadendo adesso

Spedizione.deposita(oggetto, 3)            # zaino → magazzino (solo all'accampamento)
Spedizione.preleva(oggetto, 3)             # magazzino → zaino (solo all'accampamento)
# Nel gioco: forziere MagazzinoCampo nell'accampamento → Interfaccia.apri_magazzino() (scheda Magazzino dello zaino).
# Al campo il banco usa anche il magazzino: Crafting.craft(ricetta, GameState.inventory, Crafting.scorta_campo())
Spedizione.possiede(&"ferro_grezzo")       # copie in zaino, sacca, magazzino e addosso

Spedizione.equipaggia(oggetto)             # dallo zaino; equipaggia(oggetto, Spedizione.magazzino) dal magazzino
Spedizione.togli_equip(&"scudo")           # torna nello zaino
Spedizione.pezzo_in(&"arma")               # ItemData o null

Spedizione.posti_sicuri()                  # totale: 1 di partenza + quelli della sacca indossata
Spedizione.posti_sicuri_liberi()
Spedizione.metti_al_sicuro(oggetto, 2)     # zaino → sacca sicura
Spedizione.togli_dal_sicuro(oggetto, 2)
Spedizione.proteggi_equip(&"arma")         # proteggi_equip(&"arma", false) per togliere la protezione
```

## Contenitori e bottino

Ogni tipo di contenitore è una voce di `data/bottino/contenitori.json`:

```json
"forziere_dello_jarl": {
	"nome": "Forziere dello jarl",
	"tiri": [2, 3],
	"garantiti": [ { "oggetto": "ferro_grezzo", "quantita": [3, 5] } ],
	"voci": [
		{ "oggetto": "pozione_cura", "peso": 8, "quantita": [1, 2] },
		{ "oggetto": "ascia_runica", "peso": 2, "quantita": [1, 1], "raro": true },
		{ "oggetto": "acciaio_stellare", "peso": 1, "quantita": [1, 1], "raro": true, "rischio_min": 2 }
	],
	"raro_garantito_dopo": 4
}
```

- `garantiti` escono sempre; poi si fanno da `tiri[0]` a `tiri[1]` estrazioni tra le `voci`, in base al `peso`.
- Una voce `raro` pesa di più a ogni livello di rischio oltre il primo e a ogni apertura andata male;
  `rischio_min` la esclude dalle zone più tranquille; dopo `raro_garantito_dopo` aperture senza raro, il raro è sicuro.
- Il rischio è quello della zona (`data/zone`), oppure quello del singolo contenitore se è in un luogo più pericoloso.

```gdscript
Spedizione.apri_contenitore(&"sarcofago", chiave, rischio)  # ritorna [[id, quantità]...]; chiave = nome unico del contenitore
Spedizione.contenitore_gia_aperto(chiave)                   # già aperto: si riempie alla prima partenza dopo `contenitori_secondi` (regole.json, 300 s di gioco)
Spedizione.smonta(oggetto, 1)                               # nei materiali di ItemData.smontaggio; ritorna [[id, quantità]...]
```

`apri_contenitore()` non mette niente nello zaino: chi lo chiama fa uscire gli oggetti nel mondo (scena `Bottino`).
`TabelleBottino.estrai(tipo, rischio, rng, sfortuna)` è una funzione pura: stesso seme, stesso bottino.

### Aspetto, chiavi e nemici

- Ogni tipo di contenitore ha un `"aspetto"`: `dimensioni` [x, y, z], `colore_corpo`, `colore_coperchio`,
  `colore_luce`, `altezza_luce` e `ricerca` (secondi in cui si fruga prima che esca il contenuto).
  `ContenitoreBottino` lo applica al modello segnaposto (figli `Modello/Corpo` e `Modello/Coperchio/Asse`);
  con `"modello"` (percorso di una scena) e `"scala_modello"` il segnaposto è sostituito da quel modello
  (sacco del viandante e cassa di legno lo usano già) e restano luce e tempi. `TabelleBottino.aspetto(tipo)` lo dà anche all'interfaccia.
- `"chiave": "<id oggetto>"` chiude il contenitore: `Spedizione.chiave_mancante(tipo)` ritorna l'oggetto
  che manca (zaino o sacca sicura) o null; la chiave non si consuma. Il pulsante mostra "Serve: <nome>".
- `data/bottino/nemici.json` ha una tabella per nemico, col nome del file della scena (`draugr.tscn` →
  `draugr`) o quello scritto in `Enemy.tabella_bottino`. Una voce con `"oggetto": ""` vuol dire "niente".
  `Spedizione.bottino_nemico(tabella)` fa l'estrazione; `Enemy.lascia_bottino = false` la spegne.

## Bottino a terra (`MucchioBottino`)

Regola di Lorenzo (05/12): **niente entra nello zaino da solo**. Nemici, contenitori e raccolta lasciano
un mucchio a terra e il giocatore lo prende con "interagisci". È il contratto comune per chiunque
faccia cadere oggetti: non creare altri sistemi di bottino.

```gdscript
# contenuto = [[id, quantità]...]; ritorna il mucchio (null se non c'è niente da lasciare)
MucchioBottino.crea(genitore, posizione, contenuto, "Resti di Draugr")
```

- Scena `scenes/spedizione/mucchio_bottino.tscn`, script `scripts/spedizione/mucchio_bottino.gd`; estende
  `Interagibile` (gruppo `interagibili`, testo "Saccheggia"), quindi il pulsante dell'Hud lo trova da solo.
- Un mucchio creato entro 1,5 m da un altro si aggiunge a quello (ultimo argomento `unisci = false` per
  tenerli separati). Sparisce da solo dopo `durata` secondi (240; 0 = mai) o quando è vuoto.
- `contenuto`, `nome`, `rarita_massima()`, `prendi(indice) -> int`, `prendi_tutto() -> Array`,
  segnali `cambiato` e `svuotato`. Ciò che non entra nello zaino resta nel mucchio.
- La luce prende colore e altezza dall'oggetto più raro (`ItemData.COLORI_RARITA`).
- Schermata di loot: `SchermataBottino` (`scenes/spedizione/schermata_bottino.tscn`, in `main.tscn`), nello
  stile dell'interfaccia: sta nel gruppo `ui_bottino` e riceve `apri_bottino(mucchio)` a ogni "interagisci".
  Mette il gioco in pausa, un tocco su una cella prende quell'oggetto, "Prendi tutto" svuota il mucchio,
  "Lascia" chiude. In una scena senza quella schermata interagire prende tutto subito.
  Per le prove nel browser scrive `[ui] pos bottino_prendi_tutto x y larghezza`.
- Chi lo usa: `Enemy._lascia_bottino()` (resti del nemico), `ContenitoreBottino` (il contenuto esce davanti
  al contenitore e si apre subito), la raccolta di legna e minerali.
- Il vecchio `Bottino` (gemma che vola nello zaino) non va più usato per oggetti nuovi.

## Segnali

| Segnale | Quando |
|---|---|
| `fase_cambiata(fase)` | A ogni cambio di fase |
| `partita(zona)` | Si lascia l'accampamento |
| `corno_suonato(zona)` / `corno_interrotto(zona)` | Inizio e interruzione dell'estrazione |
| `estrazione_in_corso(rimasti, totale, vicino)` | A ogni fotogramma dell'estrazione: secondi mancanti, durata, se si è vicini all'uscita |
| `rientrata(riepilogo)` | Ritorno riuscito: `{ zona, bottino: [[id, q]...], valore, durata, col_corno, depositati, ricette_nuove: [id...] }`, dal più prezioso |
| `caduta(esito)` | Il giocatore è caduto: `{ protetta, perso: [[id, q]...], salvato: [[id, q]...], sacco }` |
| `sacco_cambiato` | Il sacco a terra è nato, cambiato o sparito |
| `equipaggiamento_cambiato(slot)` | Un pezzo è stato messo, tolto o perso (`&""` = tutti) |
| `posti_sicuri_cambiati` | Numero di posti, contenuto della sacca o pezzi protetti |
| `contenitore_aperto(tipo, contenuto, raro)` | Un contenitore è stato aperto |
| `smontato(oggetto, quantita, materiali)` | Un oggetto è stato smontato |

## Nel mondo

Le scene stanno in `scenes/spedizione/` e non toccano la scena del paesaggio: `spedizione_valle.tscn`
(script `SpedizioneZona`) è un nodo accanto alla valle in `scenes/main.tscn` e contiene contenitori e uscita.

- **`SpedizioneZona`**: uscire dal raggio dell'accampamento fa partire la spedizione, rientrarci a piedi la conclude.
  Quando il giocatore cade chiama `Spedizione.cadi()` e fa comparire il sacco; dopo il corno riporta il giocatore al campo.
- **`contenitore_bottino.tscn`**: campi `tipo` (chiave di `contenitori.json`) e `rischio` (0 = quello della zona).
  Aperto, fa uscire il bottino (scena `Bottino` del combattimento) e resta vuoto fino alla spedizione successiva.
- **`punto_estrazione.tscn`**: la pietra del corno. Campi: `durata_resistenza`, `raggio_resistenza`, `tolleranza_fuori`,
  `scena_nemico`, `nemici_ondata`, `distanza_ondata`. I nemici dell'ondata non lasciano bottino e spariscono alla fine.
- **`sacco_caduto.tscn`**: compare dove si è caduti quando `Spedizione.ha_sacco(zona)`.
- **`Segreto`** (`scripts/spedizione/segreto.gd`, un `Node3D` con lo script, gruppi `segreti` e `punti_liberi`): un ometto
  di sassi fuori dai sentieri. Campi: `id` (unico in tutto il gioco), `nome`, `oggetti` (`[[id, quantità]...]`, bottino
  fisso), `raggio`. Chi ci arriva vicino in spedizione lo scopre una volta per partita: compare un `MucchioBottino` da
  saccheggiare e l'avviso "Segreto trovato · 1 di 2". Stato nel flag `segreto:<id>` (1 trovato, 2 preso);
  `Segreto.conta(albero)` ritorna (trovati, totale) per l'interfaccia. Non è un `Interagibile`: lo è il mucchio.

Una zona può avere più pietre del corno: nella valle sono due, `PietraDelCorno` a sud-est e `PietraDelCornoOvest` a
sud-ovest, vicino al tumulo, così dopo il Guardiano non serve riattraversare la valle.

Tutti estendono **`Interagibile`**: finché sono utilizzabili stanno nel gruppo `interagibili` e hanno
`interagisci(giocatore)`, `raggio_interazione` e `testo_interazione`. È l'accordo con l'Hud, che mostra il pulsante
vicino al più vicino. Finché l'Hud non ha quel pulsante lo mostra `comandi_spedizione.tscn`, che si fa da parte da solo:
il pulsante sparisce se esiste un `TouchScreenButton` con l'azione `interagisci`, i messaggi se esiste un nodo nel gruppo `ui_spedizione`.

Contenitori e pietra sono nel gruppo `punti_liberi`: la valle non ci fa crescere alberi e rocce sopra.
Il figlio `Modello` di ogni scena è un segnaposto da sostituire con un modello vero (per i contenitori, con un figlio `Coperchio` da far ruotare).


> **Dalla 0.49.0 il mondo è diviso in tre zone verdi.** La Valle innevata è casa: accampamento, 3 draugr minori,
> 4 abeti, 1 roccia, erbe, rami e sassi, 3 sacchi, 2 casse, un segreto e due pietre del corno. Bosco dei Lupi
> (legna, pelli) e Pietraia del Tumulo (pietra, rame, ferro) si aprono tutte e due alla fine del tutorial. Guardiano,
> sarcofago, scrigno runico, forziere dello jarl e l'offerta del tumulo stanno nella Pietraia. Gli incarichi puntano
> al tipo di contenitore, non alla zona, quindi la catena non è cambiata.

## Mappa del mondo (autoload `Mondo`)

`scripts/spedizione/mondo.gd` dice quali zone esistono, quali sono aperte e cosa mostrare di ognuna. È solo logica:
la schermata della mappa (thread interfaccia) legge le schede e fa partire il viaggio.

- Elenco e ordine: `data/spedizione/mondo.json` (`"zone": [...]`). Ogni zona è `data/zone/<id>.json` con, oltre a
  `nome`, `rischio`, `morte_protetta` e `nemici`: `descrizione`, `consigliato`, `materiali` (id di oggetti),
  `segreti` (gli `id` dei nodi `Segreto` della scena), `scena` (vuota finché la zona non è costruita), `mappa`
  (`[x, y]` da 0 a 1 sulla pergamena), `sblocco` e `come_sbloccare`.
- `sblocco`: vuoto = aperta dall'inizio; altrimenti `{ "incarico": id }`, `{ "flag": nome }`, `{ "oggetto": id }`
  (tutte le condizioni insieme).

```gdscript
Mondo.zone()                  # Array[StringName], nell'ordine della mappa
Mondo.sbloccata(id)           # requisiti soddisfatti
Mondo.giocabile(id)           # aperta e con la scena pronta
Mondo.segreti(id)             # Vector2i(trovati, totale), anche da un'altra zona
Mondo.scheda(id)              # { id, nome, descrizione, rischio, colore ("verde"/"arancione"/"rossa"), protetta,
                              #   consigliato, materiali: Array[ItemData], segreti_trovati, segreti_totali,
                              #   sbloccata, giocabile, come_sbloccare, mappa: Vector2 }
Mondo.zona_sbloccata          # segnale (id): una zona si è appena aperta; c'è già il banner "Nuova zona sulla mappa"
Mondo.casa()                  # la zona dell'accampamento (la prima dell'elenco)
Mondo.lontana(id)             # true se la zona ha una scena sua, diversa da quella dell'accampamento
Mondo.puo_viaggiare(id)       # giocabile e non si è in spedizione: si viaggia solo dall'accampamento
Mondo.torna_a_casa()          # riapre la scena dell'accampamento (lo chiama la zona lontana, non la UI)
```

### Zone lontane e viaggio

Una zona lontana è una scena a sé in `scenes/zone/<id>.tscn` (livello + `SpedizioneZona` + raccolta + HUD e comandi),
senza accampamento. Il suo `SpedizioneZona` ha `ha_campo = false`:

- **Andata**: dalla mappa del mondo, solo dall'accampamento (`Mondo.puo_viaggiare`): `Spedizione.parti(id)` e cambio
  di scena. Lo stato (zaino, equipaggiamento, magazzino, incarichi) vive negli autoload e segue il giocatore. Se la
  scena viene aperta senza passare dalla mappa, la spedizione parte da sola in `_enter_tree`, prima che nascano i nemici
  (che leggono il rischio della zona).
- **Ritorno**: col corno a una pietra, come nella valle; a estrazione finita `Mondo.torna_a_casa()` riapre la scena
  dell'accampamento. Non si rientra a piedi.
- **Caduta**: valgono le regole della zona (nella Gola la perdita è vera); chiusa la schermata "Sei caduto" ci si
  risveglia all'accampamento. Il sacco resta nella zona e si recupera tornandoci in spedizione.
- **Salvataggio**: "Torna al menu" salva la scena in cui si è; "Continua" riapre la zona lontana ancora in spedizione.
- Prova: `?scena=demo_gola` nella build web apre la Gola già sbloccata (`tools/demo_gola_test.mjs`), `tests/test_gola.tscn`.

Oggi: Valle innevata (verde, aperta, con l'accampamento) e Gola di Frassino (arancione, zona lontana, si apre con
l'incarico "Ferro per la Gola", l'ultimo della catena principale: dopo il Guardiano si forgia e si impugna
un'ascia di ferro, così nella prima zona a rischio si arriva con l'arma giusta).

### Porte e sotto-dungeon

Una `Porta` (`scripts/spedizione/porta.gd`, interagibile, gruppo `porte`) collega due scene della stessa zona:
l'ingresso di una cripta o di una grotta e la sua uscita. Ha la `scena` di destinazione, il nome della porta
d'`arrivo` in quella scena e lo `scarto_arrivo` (dove compare chi arriva, rispetto alla porta). Interagendo
chiama `Mondo.passa_porta(scena, arrivo)`: la scena cambia e la porta col nome giusto sposta il giocatore
accanto a sé. Durante il corno le porte non si aprono.

Il sotto-dungeon è una scena in `scenes/zone/` con una `SpedizioneZona` che ha **la stessa `zona` di fuori**,
`ha_campo = false` e `sotto_dungeon = true`: la spedizione continua (zaino, bottino, contenitori aperti,
rischio e durata sono gli stessi, nessuna nuova partenza). Chi cade dentro lascia il sacco fuori, in
`ingresso_fuori`. Dentro non c'è la pietra del corno: per tornare al campo si esce.

Il livello al chiuso è `Catacomba` (`scripts/levels/catacomba.gd`): un rettangolo `meta` col pavimento piano,
i `muri` interni come `Rect2` (mesh unica a due superfici, un ostacolo vero per muro) e poche `torce` senza
ombre. Fa da nodo `terreno` come la valle. La sala deve restare "a stella" rispetto all'origine, perché la
navigazione dei nemici cerca il contorno a raggi dal centro: le stanze si fanno con muri che lasciano varchi.

Ricaricare una scena non rimette in piedi i nemici: chi ricompare e viene sconfitto è segnato in
`Spedizione.nemici_a_terra` (scena del livello + nome → `play_time`) e, se la scena viene ricaricata prima
della sua `attesa_ripopolamento`, non c'è. Vale per le porte e per il viaggio verso le zone lontane.

Prima catacomba: `scenes/zone/catacomba_del_tumulo.tscn`, sotto il tumulo della Pietraia (`PortaDelTumulo`
fuori, `PortaUscita` dentro). Prova: `tests/test_catacomba.tscn`; nel browser `?scena=demo_catacomba`.
Il bot non passa dalle porte (`Porta.chiuse`): gioca il sotto-dungeon come un luogo a sé con
`--zona=catacomba_del_tumulo` (voce in `soglie.json` con `zona` e `scena`).

## Regole della caduta

- Nelle zone con `"morte_protetta": true` (la valle innevata, prima zona) non si perde niente: si torna solo all'accampamento.
- Altrove si perdono lo zaino e i pezzi indossati. Restano: il contenuto della sacca sicura, i pezzi protetti,
  la sacca indossata e il corredo base.
- Ciò che si perde finisce nel sacco, nel punto della caduta. Tornando nella stessa zona si riprende tutto;
  una nuova caduta con perdita sostituisce il sacco vecchio, che sparisce per sempre.
- Corredo base: all'accampamento chi non ha più niente da mettere in uno slot del corredo (`regole.json`)
  riceve gratis il pezzo base. Non vale niente, non si perde e sparisce quando lo si sostituisce.

## Aggiungere una zona, un pezzo da indossare o un contenitore

- **Zona**: un file `data/zone/<id>.json` con `nome`, `rischio` (1-3, sceglie il bottino) e `morte_protetta`.
  Per renderla giocabile: aggiungerla a `data/spedizione/mondo.json`, costruire `scenes/zone/<id>.tscn` come la Gola
  (livello con lo script `Valle` e i suoi parametri, `SpedizioneZona` con `ha_campo = false`, almeno una pietra del
  corno, `zona_sicura` attorno al punto d'arrivo) e mettere il percorso in `scena`. I test di `tests/test_gola.gd`
  sono il modello: punti raggiungibili, nemici lontani dall'arrivo, segreti dichiarati uguali a quelli in scena.
- **Pezzo da indossare**: nel `.tres` dell'oggetto impostare `equip_slot` e `max_stack = 1`.
  Per una sacca: `equip_slot = &"sacca"` e `posti_sicuri` (quanti ne aggiunge, fino a 3 in tutto con quello di partenza).

- **Tipo di contenitore**: una voce in `data/bottino/contenitori.json`. I test controllano che oggetti, pesi e quantità siano validi.
- **Smontaggio**: nel `.tres` dell'oggetto, `smontaggio = { "ferro_grezzo": 3 }`.

## Incarichi e reputazione

Autoload **`Incarichi`** (`scripts/spedizione/incarichi.gd`), dati in `data/incarichi/`.

```json
"cosa_dorme_nel_sarcofago": {
	"abitante": "hjalda",
	"titolo": "Cosa dorme nel sarcofago",
	"descrizione": "...",
	"richiede": { "incarichi": ["legna_e_ferro"], "reputazione": 1 },
	"obiettivi": [
		{ "tipo": "apri", "contenitore": "sarcofago", "quantita": 1 },
		{ "tipo": "consegna", "oggetto": "osso_di_draugr", "quantita": 3 }
	],
	"ricompense": { "reputazione": 3, "oggetti": [["elmo_di_ferro", 1]] }
}
```

- Obiettivi: `consegna` (oggetti tra zaino e magazzino, ceduti alla consegna), `apri` (un tipo di contenitore),
  `rientra` (tornare da una spedizione; facoltativi `zona` e `col_corno`), `indossa` (avere addosso un pezzo, che
  resta al giocatore). Gli incarichi devono restare brevi:
  i test rifiutano più di 10 oggetti o 3 ripetizioni.
- Al massimo `incarichi_attivi_massimi` (regole.json, 3) insieme. Si consegna solo all'accampamento.
- Abitanti (`abitanti.json`): 5 `soglie` di punti per i livelli di fiducia e `sblocchi` per livello (`flag` o `oggetto`).

```gdscript
Incarichi.disponibili(&"hjalda")     # incarichi che si possono prendere ora
Incarichi.in_corso()                 # presi, in corso o pronti
Incarichi.stato(id)                  # Stato.BLOCCATO, DISPONIBILE, ATTIVO, PRONTO, FATTO
Incarichi.avanzamento(id)            # [{ testo, fatti, richiesti, dove }...] ("dove": "Dove: Lupo, Cassa di legno" o "")
Incarichi.seguito()                  # l'incarico mostrato a schermo: pronto batte in corso, la catena batte i secondari
Incarichi.testo_seguito()            # "Titolo: Porta Legno 2/6", "Titolo: consegna alla bacheca del campo"
Incarichi.principale(id)             # fa parte della catena principale ("principale": true; l'ordine del file è l'ordine della catena)
Incarichi.prossimo_principale()      # il prossimo della catena da prendere; dopo il tutorial si prende da solo
Incarichi.accetta(id)                # false se non disponibile o se sono già 3
Incarichi.abbandona(id)
Incarichi.consegna(id)               # ritorna { reputazione, oggetti, abitante, ricette: [id aperti adesso] }
Incarichi.insegna(&"corazza_di_pelle") # l'incarico che insegna la ricetta (&"" = aperta dall'inizio)
Incarichi.ricette_da_imparare()      # [{ ricetta, incarico, titolo }...] ancora chiuse, nell'ordine della catena
Incarichi.livello(&"hjalda")         # 1-5
Incarichi.punti_al_prossimo_livello(&"hjalda")
```

Segnali: `incarico_accettato`, `incarico_abbandonato`, `incarico_aggiornato`, `incarico_pronto`,
`incarico_completato(id, ricompense)`, `reputazione_cambiata(abitante, punti, livello)`, `livello_raggiunto(abitante, livello, sblocchi)`.

**Ricette a sblocco.** Un incarico della catena può insegnare ricette: `"ricette": ["scudo_di_betulla"]` tra le
`ricompense`. Alla consegna si alza il flag `ricetta:<id>`, che è il `required_flag` della ricetta
(`data/recipes/<id>.tres`): finché manca, `Crafting.available_recipes()` non la mostra. Al caricamento i flag
degli incarichi già consegnati si rialzano da soli. Oggi: legna e pietra → scudo di betulla; pelli → bende e
corazza di pelle; sarcofago → elmo di ferro; corno → ascia di ferro; Guardiano → le tre rune. Aperte dall'inizio:
attrezzi, lingotto, pozione. `test_incarichi` controlla che ogni ricetta chiusa abbia un incarico principale che
la insegna e che un incarico non chieda mai di creare qualcosa di ancora chiuso. Per il banco (ricette in
grigio con "si impara con: …") ci sono `insegna()` e `ricette_da_imparare()`.

**Dove si trova.** `DoveSiTrova` (`scripts/systems/dove_si_trova.gd`) ricava dai file dati da dove arriva un
oggetto: nodi di raccolta (con l'attrezzo che manca, "Vena di rame (serve Piccone di pietra)"; prima le fonti che si possono già prendere, come "Sassi"), bottino di nemici e
contenitori (dal più probabile; un boss conta solo per quello che lascia sempre), oppure gli ingredienti se si
crea al banco. `DoveSiTrova.testo(id)` è la riga breve, `DoveSiTrova.fonti(id)` l'elenco completo. Gli obiettivi
"consegna" e "indossa" la portano in `avanzamento()[i].dove`: compare sotto l'obiettivo a schermo e nella
bacheca. Serve anche al banco per l'ingrediente che manca (interfaccia).

Nei dialoghi: lo stato è nel flag `incarico:<id>` (`"attivo"`, `"pronto"`, `"fatto"`; assente se non preso) e
le azioni `{ "event": "incarico_accetta", "data": "<id>" }` e `{ "event": "incarico_consegna", "data": "<id>" }`
accettano e consegnano. Esempio: `data/dialogues/sigrun_cacciatrice.json`.

### Bacheca degli incarichi

`BachecaIncarichi` (`scenes/spedizione/bacheca_incarichi.tscn`, in `main.tscn` all'accampamento) è un
`Interagibile` con testo "Incarichi": apre `SchermataIncarichi` (gruppo `ui_incarichi`, metodo
`apri_incarichi()`), che elenca per ogni abitante fiducia e incarichi con "Accetta", "Consegna" e "Lascia".
Il segno sopra lo stendardo è oro se c'è qualcosa da consegnare, azzurro se c'è un incarico nuovo.
Per le prove nel browser: `[ui] pos incarichi_primo` e `[ui] pos incarichi_chiudi`.

## Pronto per l'online

Per ora il gioco è per un giocatore, ma lo stato è fatto per poter stare su un server:
- è solo JSON (`get_save_data()` / `load_save_data()`), senza riferimenti a nodi o scene;
- cambia solo attraverso i comandi qui sopra, che validano e ritornano l'esito: un server può eseguire gli stessi
  comandi e il client limitarsi a mostrarne il risultato;
- le scene (contenitori, uscita, sacco a terra) leggono lo stato e chiamano i comandi, non lo modificano da sole.
