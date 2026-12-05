# Ciclo della spedizione

Il ciclo descritto in [`design.md`](design.md) (accampamento → spedizione → ritorno) vive nell'autoload
**`Spedizione`** (`scripts/spedizione/spedizione.gd`). Non conosce scene né interfaccia: tiene lo stato, applica
le regole ed emette segnali. Scene e schermate chiamano i suoi comandi e ascoltano i segnali.

| Cosa | Dove |
|---|---|
| Autoload `Spedizione` | `scripts/spedizione/spedizione.gd` |
| Zone (rischio, protezione dalla perdita) | `data/zone/<id>.json` |
| Regole (posti sicuri di partenza, corredo base, cosa va in magazzino da solo) | `data/spedizione/regole.json` |
| Test | `tests/test_spedizione.tscn` |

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
Spedizione.completa_estrazione()           # ritorno: materiali in magazzino, ritorna il riepilogo
Spedizione.cadi(posizione)                 # caduta: ritorna { protetta, perso, salvato, sacco }
Spedizione.recupera_sacco()                # sul posto: ritorna { recuperati, rimasti }
Spedizione.valore_a_rischio()              # quanto si perderebbe cadendo adesso

Spedizione.deposita(oggetto, 3)            # zaino → magazzino (solo all'accampamento)
Spedizione.preleva(oggetto, 3)             # magazzino → zaino (solo all'accampamento)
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

## Segnali

| Segnale | Quando |
|---|---|
| `fase_cambiata(fase)` | A ogni cambio di fase |
| `partita(zona)` | Si lascia l'accampamento |
| `corno_suonato(zona)` / `corno_interrotto(zona)` | Inizio e interruzione dell'estrazione |
| `rientrata(riepilogo)` | Ritorno riuscito: `{ zona, bottino: [[id, q]...], valore, durata, depositati }`, dal più prezioso |
| `caduta(esito)` | Il giocatore è caduto: `{ protetta, perso: [[id, q]...], salvato: [[id, q]...], sacco }` |
| `sacco_cambiato` | Il sacco a terra è nato, cambiato o sparito |
| `equipaggiamento_cambiato(slot)` | Un pezzo è stato messo, tolto o perso (`&""` = tutti) |
| `posti_sicuri_cambiati` | Numero di posti, contenuto della sacca o pezzi protetti |

## Regole della caduta

- Nelle zone con `"morte_protetta": true` (la valle innevata, prima zona) non si perde niente: si torna solo all'accampamento.
- Altrove si perdono lo zaino e i pezzi indossati. Restano: il contenuto della sacca sicura, i pezzi protetti,
  la sacca indossata e il corredo base.
- Ciò che si perde finisce nel sacco, nel punto della caduta. Tornando nella stessa zona si riprende tutto;
  una nuova caduta con perdita sostituisce il sacco vecchio, che sparisce per sempre.
- Corredo base: all'accampamento chi non ha più niente da mettere in uno slot del corredo (`regole.json`)
  riceve gratis il pezzo base. Non vale niente, non si perde e sparisce quando lo si sostituisce.

## Aggiungere una zona o un pezzo da indossare

- **Zona**: un file `data/zone/<id>.json` con `nome`, `rischio` (1-3, sceglie il bottino) e `morte_protetta`.
- **Pezzo da indossare**: nel `.tres` dell'oggetto impostare `equip_slot` e `max_stack = 1`.
  Per una sacca: `equip_slot = &"sacca"` e `posti_sicuri` (quanti ne aggiunge, fino a 3 in tutto con quello di partenza).

## Pronto per l'online

Per ora il gioco è per un giocatore, ma lo stato è fatto per poter stare su un server:
- è solo JSON (`get_save_data()` / `load_save_data()`), senza riferimenti a nodi o scene;
- cambia solo attraverso i comandi qui sopra, che validano e ritornano l'esito: un server può eseguire gli stessi
  comandi e il client limitarsi a mostrarne il risultato;
- le scene (contenitori, uscita, sacco a terra) leggono lo stato e chiamano i comandi, non lo modificano da sole.
