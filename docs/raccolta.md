# Raccolta: alberi, rocce, vene ed erbe

Risorse dall'ambiente alla Frostborn, ma senza grind: pochi colpi, resa generosa, feedback forte,
e un piccolo gesto di abilità (il colpo a tempo) per chi vuole fare prima.

| Cosa | Dove |
|---|---|
| Autoload `Raccolta` (regole, livelli degli attrezzi, nodi abbattuti) | `scripts/raccolta/raccolta.gd` |
| Tipi di nodo, attrezzi e regole (dati) | `data/raccolta/nodi.json` |
| Nodo da raccogliere (`NodoRaccolta`) | `scenes/raccolta/nodo_raccolta.tscn`, `scripts/raccolta/nodo_raccolta.gd` |
| Nodi della valle | `scenes/raccolta/raccolta_valle.tscn` (in `scenes/main.tscn`, accanto alla valle) |
| Materiali e attrezzi | `data/items/` (`pietra`, `rame_grezzo`, `accetta_*`, `piccone_*`) |
| Suoni (sintetizzati, nessuna licenza, Ogg Vorbis) | `assets/audio/raccolta/`, rigenerabili con `python3 tools/genera_suoni.py` (serve ffmpeg) |
| Demo | `?scena=demo_raccolta` (`scenes/demo/demo_raccolta.tscn`, con la schermata di loot) |
| Test | `tests/test_raccolta.tscn`, `tools/demo_raccolta_test.mjs` |

## Come si gioca

- Ci si avvicina e si preme **attacco**: il personaggio si gira da solo verso il nodo più vicino (se non ci sono nemici)
  e lo colpisce. Con il nuovo Hud anche il pulsante **interagisci** ("Abbatti", "Spacca", "Raccogli") fa lo stesso colpo.
- **Si parte senza attrezzi**: a mani nude si raccolgono solo le erbe. Accetta e piccone di ferro si creano al banco
  con il ferro e il legno di partenza (passo "attrezzi" del tutorial); chi colpisce un albero o una roccia senza
  vede "Serve: Accetta di ferro" / "Serve: Piccone di ferro".
- **Rocce di pietra**: modello `natura/roccia_scavo.gltf` (originale, PR 72), basse e larghe come in Frostborn
  (lato lungo 2,5 m): si vedono intere dalla telecamera e non coprono il giocatore.
- **Pochi colpi**: un abete ne vuole 3, una roccia 3, le erbe 1. Un attrezzo di livello più alto del necessario
  fa +1 di danno per livello, quindi con gli attrezzi migliori tutto cade in 1-2 colpi.
- **Colpo a tempo**: dopo ogni colpo, sul lato del nodo verso il giocatore si accende un punto dorato.
  Colpendo mentre brilla il colpo è **critico**: vale doppio e alla fine il nodo dà un pezzo in più.
  Chi tocca a raffica non lo prende mai (i colpi arrivano ogni mezzo secondo, la finestra si apre dopo 0,7 s).
- **Vene luminose**: a ogni spedizione circa una vena su quattro brilla; rende il doppio e può dare un frammento runico.
  `sempre_luminosa` su un nodo la rende fissa (premio di un posto segreto).
- **Attrezzo insufficiente**: il colpo rimbalza e compare "Serve: Piccone temprato". Il nodo resta come obiettivo da
  ricordare: la vena di ferro della valle insegna che il piccone temprato vale la pena.
- **Ricrescita**: alla partenza o al ritorno della spedizione tornano i nodi abbattuti da almeno `regole.ricrescita_secondi`
  (240) secondi di gioco; con una nuova partita tornano tutti. Così entrare e uscire dall'accampamento non fa ricrescere
  gli alberi appena tagliati. Le vene luminose cambiano con la stessa cadenza.
- Abbattuto, il nodo cade (l'albero dalla parte opposta al giocatore) e i materiali restano a terra in un
  **mucchio** (`MucchioBottino.crea()`, docs/spedizione.md "Bottino a terra"): niente entra nello zaino da solo.
  Si prende con "interagisci" → schermata di loot → "Prendi tutto" (o un oggetto alla volta).
- **Leggerezza**: alberi e rocce usano la mesh in cache della valle; i cristalli delle vene e le forme di riserva sono
  una mesh sola condivisa per tipo (materiali condivisi); `_process` gira solo subito dopo un colpo o sulle vene luminose;
  i nodi abbattuti sono nascosti finché non ricrescono.

## Attrezzi

Ogni attrezzo ha un livello (flag di `GameState`: `livello_ascia`, `livello_piccone`), che parte da 0 (nessun attrezzo).
Un attrezzo creato al banco è un oggetto normale (`accetta_di_ferro`, `piccone_temprato`...): appena entra nello zaino
`Raccolta` lo toglie e alza il livello. Così non occupa posto, non si perde cadendo e non si può duplicare.

| Livello | Accetta | Piccone | Ricetta (ciascuno) |
|---|---|---|---|
| 0 | nessuna (solo erbe) | nessuno | |
| 1 | di ferro: abeti | di ferro: rocce di pietra, rame | 2 ferro grezzo, 2 legno (i materiali di partenza) |
| 2 | temprata: abete antico | temprato: ferro | 6 rame grezzo, 1 lingotto di ferro, 3 legno |
| 3 | runica | runico: vena stellare (zone rosse) | 3 lingotti, 6 pietra, 1 frammento runico, 4 legno |

Le ricette sono in `data/recipes/` (categoria **Attrezzi** del banco). Il primo salto arriva dopo una spedizione,
il terzo a fine valle (il frammento runico lo lega alle rune e alla Gola).
Il banco mostra solo il **prossimo** livello di ogni attrezzo (`Raccolta.ricetta_utile()`, chiamata da `Crafting.available_recipes()`).

## Aggiungere un tipo di nodo

Una voce in `nodi.json` → `nodi`:

```json
"vena_di_rame": {
	"nome": "Vena di rame", "testo": "Spacca", "altezza": 2.0,
	"attrezzo": "piccone", "livello": 1, "colpi": 3,
	"resa": [["rame_grezzo", 2, 3], ["pietra", 1, 1]],
	"luminosa": { "probabilita": 0.25, "moltiplica": 2, "extra": [["frammento_runico", 1, 1, 0.35]] },
	"suono": "pietra", "colore_scaglie": [0.95, 0.55, 0.3], "colore_vena": [0.85, 0.45, 0.2],
	"forma": "vena", "neve": { "quantita": 0.2, "tinta": [0.5, 0.53, 0.6] }, "modelli": ["natura/Rock_Medium_2.gltf"], "scala": 0.9, "raggio": 1.0
}
```

- `resa`: `[id, minimo, massimo]`; `extra` delle vene luminose ha anche la probabilità.
- `modelli`: si usa il primo che esiste in `assets/models/`; nella valle la mesh arriva da `Valle.mesh_innevata()` con la neve
  descritta in `neve` (stessi parametri degli alberi sparsi: stessa mesh in cache). Il modello è portato a `altezza` metri (alberi, cespugli) o con il lato
  più lungo di `altezza` metri (rocce, vene). Se non ne esiste nessuno si costruisce una forma semplice per `forma`
  (`albero`, `roccia`, `vena` con cristalli colorati, `cespuglio`): il nodo si vede sempre.
- `suono`: `legno`, `pietra` o `foglie` (file `<suono>_colpo.wav` e `crollo_<suono>.wav`).

Poi si mette `scenes/raccolta/nodo_raccolta.tscn` in una scena con `tipo` (e `giro` per variare). I nodi sono nel
gruppo `punti_liberi`, quindi la valle non ci mette sopra alberi e rocce sparsi. I test controllano che ogni tipo usato
nelle scene esista e che ogni oggetto della resa esista in `data/items/`.
I nodi sono in `scenes/raccolta/raccolta_valle.tscn`: la valle li evita grazie al gruppo `punti_liberi`.

**Zone**: le zone più difficili usano gli stessi tipi con livello più alto (vena stellare nelle rosse); una scena di
raccolta per zona, come `raccolta_valle.tscn`, accanto alla scena della zona.
