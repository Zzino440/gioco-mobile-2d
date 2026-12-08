# CHANGELOG — Gioco Mobile 2D

> Registro delle modifiche, in ordine cronologico inverso.
> Aggiungere una entry in cima a ogni rilascio, insieme all'incremento di `config/version` in
> `project.godot`. Regole di versionamento in `AGENTS.md` ("Branches, versions and changelog").

## Formato entry

```markdown
## [X.Y.Z] YYYY-MM-DD — titolo breve

**Autore**: [nome]

### Cosa è cambiato
- Descrizione sintetica, per area (gameplay, grafica, audio, build, …)

### Test eseguiti
- Cosa è stato verificato ed esito
```

---

## Storia

## [0.51.0] 2026-12-08 — Ferro per la Gola: l'ultimo incarico apre la zona arancione

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Progressione (piano approvato "catena e ricette a sblocco"): nuovo incarico principale di Hjalda, **"Ferro per la Gola"**, dopo "Il guardiano del tumulo". Chiede di forgiare e impugnare un'ascia di ferro (i tre lingotti sono il premio dello scrigno runico) e dà due pozioni.
- **La Gola di Frassino si apre consegnando questo incarico**, non più appena aperto lo scrigno: nella prima zona a rischio, dove chi cade lascia il sacco, si arriva con l'arma giusta. Il ciclo è quello chiesto da Lorenzo: campo, Bosco e Pietraia per gli attrezzi, poi il ferro, poi la Gola.
- La mappa del mondo dice come aprirla ("forgia e impugna un'ascia di ferro"). Chi ha un salvataggio con la Gola già aperta la tiene aperta.
- Demo della Gola: arriva con tutta la catena fatta.

### Test eseguiti
- Test headless: verdi; in `test_incarichi` 9 controlli nuovi (ultimo della catena, Gola chiusa dopo il Guardiano, aperta alla consegna con l'ascia in pugno, zona già aperta che resta aperta).
- Demo `demo_gola` in locale: abilità e ritorno come prima.
- Bot playtest 180 s nelle quattro zone, seme 0: i numeri di combattimento non cambiano (l'incarico non tocca nemici né bottino). Nella Gola lo stile "attacco" oscilla molto da un giro all'altro anche su main (1,8-8,3 s per uccisione con lo stesso codice, soglia 8): un giro su cinque con due cadute ha dato 8,26; lo tengo d'occhio, niente soglia ritoccata per un solo giro.

#### valle

Prima (0.50.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 6 | 1.37 s | 4 | 13.3 | 0 | 4.0 | n/d | 0 | 0 (0) | 0 | 99.0% | 29 |
| schiva | 4 | 2.22 s | 0 | 0.0 | 0 | 4.3 | n/d | 0 | 0 (0) | 0 | 93.0% | 29 |
| raccoglitore | 3 | 2.24 s | 0 | 0.0 | 0 | 18.0 | 2.0 s (pozione_cura) | 1 | 0 (0) | 0 | 93.0% | 28 |
| esploratore | 6 | 2.34 s | 0 | 0.0 | 0 | 11.0 | 23.3 s (pozione_cura) | 0 | 0 (0) | 0 | 79.0% | 45 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 6 | 1.37 s | 4 | 13.3 | 0 | 3.3 | n/d | 0 | 0 (0) | 0 | 99.0% | 29 |
| schiva | 4 | 2.37 s | 0 | 0.0 | 0 | 3.7 | n/d | 0 | 0 (0) | 0 | 93.0% | 30 |
| raccoglitore | 3 | 2.24 s | 0 | 0.0 | 0 | 20.0 | 2.0 s (pozione_cura) | 1 | 0 (0) | 0 | 93.0% | 28 |
| esploratore | 7 | 2.69 s | 0 | 0.0 | 0 | 8.7 | 23.3 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 27 |

#### Gola di Frassino

Prima (0.50.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.32 s | 10 | 43.3 | 1 | 9.7 | 95.3 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 5 |
| schiva | 9 | 5.24 s | 5 | 18.3 | 0 | 8.0 | 90.2 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 4 |
| raccoglitore | 9 | 6.11 s | 8 | 29.3 | 0 | 24.3 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 5 |
| esploratore | 13 | 8.71 s | 5 | 18.3 | 0 | 13.7 | 85.0 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 2 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 8.26 s | 16 | 88.0 | 2 | 7.0 | 21.2 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 10 |
| schiva | 9 | 11.75 s | 7 | 27.7 | 0 | 5.3 | n/d | 0 | 0 (0) | 0 | 100.0% | 2 |
| raccoglitore | 9 | 5.93 s | 10 | 36.7 | 0 | 22.0 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 0 |
| esploratore | 13 | 9.44 s | 4 | 14.7 | 0 | 15.7 | 88.1 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 1 |

## [0.50.1] 2026-12-07 — Il tumulo della Pietraia e il manichino fatti da noi

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Pietraia del Tumulo: a nord-ovest, dove stanno il Guardiano, lo scrigno runico e l'offerta dimenticata, ora **il tumulo si vede**, con la porta rivolta a sud verso il punto (-21,5; -14) dove il gameplay mette l'ingresso della catacomba. È un cumulo basso coperto di neve con il cordolo di macigni e la porta di lastre (due stipiti, l'architrave e la lastra che la chiude), un pezzo unico da 821 triangoli (`natura/tumulo.gltf`); attorno cinque **pietre erette** (`natura/pietra_eretta_1..3`, circa 310 triangoli l'una). Stessa pietra e stessa tinta dei massi; tutto in una mesh sola (`Megaliti`), con gli ostacoli per giocatore e nemici.
- `valle.gd`: due proprietà nuove per le zone, `tumulo` (x, z, giro) e `pietre_erette`; le costruisce `Accampamento.costruisci_megaliti`. `tools/natura/genera_natura.py`: un pezzo di roccia può avere un numero di tagli suo (0 = resta tondo, come un cumulo).
- **Manichino d'allenamento** nostro (`oggetti/manichino.gltf`, 558 triangoli, stesso atlante degli oggetti del campo): palo su una croce di travi, busto e testa di sacco legati con la corda. Tolti `Dummy` del Fantasy Props MegaKit e l'atlante `T_Trim_Cloth` che usava solo lui. Dei pacchetti di terzi nell'ambiente non resta niente: restano spada, ascia, scudo e i personaggi.
- PATCH: nessuna meccanica nuova; nella Pietraia cambiano solo gli ostacoli attorno al tumulo.

### Test eseguiti
- 13 scene di test headless verdi; `test_zone_iniziali` ora controlla che tumulo e pietre erette siano in scena e che nessuno scrigno o segreto finisca sotto il tumulo.
- Budget (`tests/misura_prestazioni.tscn`): Alta 158 draw call / 170,7k triangoli, Media 64 / 68,3k, Bassa 56 / 53,7k, interfaccia 44; nessun budget superato.
- Bot playtest `--severo`, Pietraia prima e dopo (attacco, schiva, raccoglitore, esploratore): incastrato 7/3/3/3 prima e 8/3/2/7 dopo, zona vista 100% per tutti prima e dopo, morti 1/0/0/0 in entrambi; tutte le soglie rispettate. Valle: tutte le soglie rispettate.
- Foto prima/dopo nel gioco (tumulo dall'alto e dalla telecamera di gioco, manichino).

## [0.50.0] 2026-12-07 — Catacomba sotto il tumulo e porte tra scene

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Mondo, richiesta di Lorenzo ("piccoli dungeon, come le catacombe, anche nelle zone verdi"): sotto il tumulo della Pietraia c'è la **Catacomba del Tumulo**, tre stanze al chiuso con 3 draugr minori, 3 draugr e un arciere, un sacco, una cassa e in fondo il sarcofago e lo scrigno runico (che prima stavano fuori, accanto al Guardiano). Il Guardiano fa la guardia alla porta.
- **Porte tra scene** (`Porta`, `Mondo.passa_porta`): si entra e si esce con "interagisci" e la spedizione continua, con lo stesso zaino, bottino e contenitori aperti. Chi cade dentro torna al campo come nel resto della zona. Dentro non c'è il corno: per tornare si esce. Il sistema serve per le prossime cripte, grotte e miniere (guida in `docs/spedizione.md`, "Porte e sotto-dungeon").
- Livello al chiuso `Catacomba`: pavimento e muri in una mesh sola a due superfici, sei torce senza ombre, nessuna luce con ombre. L'aspetto è provvisorio (blocchi di pietra): i modelli veri di muri e porta spettano al thread degli asset.
- **I nemici sconfitti non tornano in piedi ricaricando la scena**: uscire e rientrare da una porta, o tornare in una zona lontana prima del loro tempo, non li fa ricomparire (`Spedizione.nemici_a_terra`). Senza, bastava entrare e uscire per ritrovare il Guardiano con la sua chiave.
- Testi degli incarichi "Cosa dorme nel sarcofago" e "Il guardiano del tumulo" e descrizione della Pietraia aggiornati: dicono di scendere dalla porta.
- Bot: gioca la catacomba come luogo a sé (`--zona=catacomba_del_tumulo`, col primo corredo fatto al banco) e non passa dalle porte. Soglia della valle, stile "attacco": danni minimi 5% al minuto (era 10), perché con 3 soli draugr minori lo stesso seme oscilla tra 6,7 e 13,3.
- Demo `?scena=demo_catacomba` e prova nel browser `tools/demo_catacomba_test.mjs` (entra, fotografa, esce).

### Test eseguiti
- Tutti i test headless di `tests/`: verdi, compreso il nuovo `test_catacomba` (31 controlli: porte, spedizione che continua, muri, nemici a terra dopo il rientro).
- Demo `demo_catacomba` in locale: entra dalla porta del tumulo, esce e torna nella Pietraia in spedizione.
- Bot playtest 180 s nelle quattro zone prima (main 0.49.0) e dopo, semi 0 e 1, e nella catacomba (semi 0 e 1): soglie rispettate. Nella valle il seme 1 dava 6,7% di danni al minuto con "attacco" (soglia ritoccata, vedi sopra). Nella catacomba "attacco" cade una volta su due semi: i nemici sono fitti e chi non schiva paga, la zona è protetta.

#### valle

Prima (main 0.49.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.26 s | 5 | 16.7 | 0 | 3.3 | n/d | 0 | 0 (0) | 0 | 90.0% | 34 |
| schiva | 4 | 2.22 s | 0 | 0.0 | 0 | 5.7 | 176.9 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 93.0% | 29 |
| raccoglitore | 3 | 2.24 s | 0 | 0.0 | 0 | 19.0 | 2.0 s (pozione_cura) | 1 | 0 (0) | 0 | 93.0% | 28 |
| esploratore | 7 | 2.71 s | 0 | 0.0 | 0 | 10.0 | 13.1 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 29 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 6 | 1.37 s | 4 | 13.3 | 0 | 4.0 | n/d | 0 | 0 (0) | 0 | 99.0% | 29 |
| schiva | 4 | 2.22 s | 0 | 0.0 | 0 | 4.3 | n/d | 0 | 0 (0) | 0 | 93.0% | 29 |
| raccoglitore | 3 | 2.24 s | 0 | 0.0 | 0 | 18.0 | 2.0 s (pozione_cura) | 1 | 0 (0) | 0 | 93.0% | 28 |
| esploratore | 6 | 2.34 s | 0 | 0.0 | 0 | 11.0 | 23.3 s (pozione_cura) | 0 | 0 (0) | 0 | 79.0% | 45 |

#### Bosco dei Lupi

Prima (main 0.49.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.49 s | 4 | 13.3 | 0 | 4.7 | 40.5 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 4 |
| schiva | 9 | 6.06 s | 1 | 3.3 | 0 | 4.7 | 63.8 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 3 |
| raccoglitore | 9 | 9.77 s | 1 | 3.3 | 0 | 31.0 | 11.1 s (pozione_cura) | 0 | 0 (0) | 0 | 95.0% | 2 |
| esploratore | 14 | 14.81 s | 1 | 3.3 | 0 | 10.0 | 112.5 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 2 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.71 s | 6 | 20.0 | 0 | 4.7 | 41.5 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 4 |
| schiva | 9 | 9.78 s | 0 | 0.0 | 0 | 6.7 | 26.3 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 3 |
| raccoglitore | 9 | 3.62 s | 0 | 0.0 | 0 | 31.7 | 5.0 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 5 |
| esploratore | 14 | 8.52 s | 0 | 0.0 | 0 | 8.3 | 36.4 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 1 |

#### Pietraia del Tumulo

Prima (main 0.49.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 1.83 s | 10 | 63.3 | 1 | 12.0 | n/d | 0 | 0 (0) | 0 | 100.0% | 3 |
| schiva | 8 | 3.43 s | 2 | 6.7 | 0 | 11.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 5 |
| raccoglitore | 8 | 3.49 s | 5 | 16.7 | 0 | 38.0 | 7.1 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 2 |
| esploratore | 10 | 4.54 s | 2 | 6.7 | 0 | 19.7 | 51.6 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 3 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 1.83 s | 10 | 63.3 | 1 | 9.3 | 49.4 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 4 |
| schiva | 8 | 3.43 s | 2 | 6.7 | 0 | 10.7 | 47.5 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 5 |
| raccoglitore | 8 | 3.06 s | 5 | 16.7 | 0 | 36.0 | 2.0 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 5 |
| esploratore | 12 | 5.44 s | 3 | 10.0 | 0 | 11.0 | 71.8 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 4 |

#### Gola di Frassino

Prima (main 0.49.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.44 s | 13 | 60.3 | 1 | 10.7 | 102.3 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 7 |
| schiva | 9 | 5.44 s | 7 | 25.7 | 0 | 6.3 | 89.1 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 0 |
| raccoglitore | 9 | 6.92 s | 4 | 14.7 | 0 | 27.0 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 3 |
| esploratore | 15 | 6.62 s | 4 | 14.7 | 0 | 12.7 | 84.0 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 2 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.32 s | 10 | 43.3 | 1 | 9.7 | 95.3 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 5 |
| schiva | 9 | 5.24 s | 5 | 18.3 | 0 | 8.0 | 90.2 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 4 |
| raccoglitore | 9 | 6.11 s | 8 | 29.3 | 0 | 24.3 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 5 |
| esploratore | 13 | 8.71 s | 5 | 18.3 | 0 | 13.7 | 85.0 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 2 |

#### Catacomba del Tumulo (nuova, `--zona=catacomba_del_tumulo`)

Seme 0:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 6 | 1.89 s | 20 | 54.7 | 1 | 2.3 | 10.1 s (pozione_cura) | 0 | 0 (0) | 0 | 47.0% | 52 |
| schiva | 7 | 2.84 s | 2 | 6.7 | 0 | 2.0 | n/d | 0 | 0 (0) | 0 | 100.0% | 35 |
| raccoglitore | 7 | 10.85 s | 5 | 14.7 | 0 | 2.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 35 |
| esploratore | 7 | 10.89 s | 5 | 14.7 | 0 | 5.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 34 |

Seme 1:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 2.21 s | 7 | 20.0 | 0 | 2.3 | n/d | 0 | 0 (0) | 0 | 93.0% | 35 |
| schiva | 7 | 3.33 s | 9 | 25.3 | 0 | 2.3 | n/d | 0 | 0 (0) | 0 | 100.0% | 33 |
| raccoglitore | 7 | 2.67 s | 3 | 8.0 | 0 | 6.0 | 14.1 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 35 |
| esploratore | 7 | 2.81 s | 2 | 5.3 | 0 | 5.3 | 45.5 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 36 |

## [0.49.1] 2026-12-07 — Case, falò e rovine fatti da noi

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica, mandato di Lorenzo (modelli nostri al posto di quelli di terzi, pezzi unici e coerenti): le **case dell'accampamento** non sono più montate con undici moduli del Medieval Village MegaKit. Ogni casa è un modello intero (`villaggio/casa_piccola.gltf` 534 triangoli, `casa_lunga.gltf` 790): zoccolo di pietra, muri a graticcio, porta con le bandelle, finestre con le imposte, tetto di scandole e comignolo di pietra. La gronda è più ripida del resto del tetto: lì la neve scivola e si vedono le scandole. I vetri illuminati restano un pezzo a parte (`vetro.gltf`, materiale `WindowGlass`).
- Il **cerchio di pietre del falò** (`villaggio/braciere.gltf`, 280 triangoli, con cenere e tizzoni al centro) sostituisce lo Stone Fire Pit di Poly Haven; le **rovine** della valle usano un muro crollato e una trave nostri (`muro_rudere`, `trave_rudere`).
- Tutto esce da `tools/case/genera_case.py` (Blender come modulo Python, numpy e Pillow) con un solo atlante da 512 px (`case_nostre.png`: intonaco, pietra, scandole, travi, porta) e un solo materiale. Tolti i 6 atlanti del pacchetto, gli 11 moduli e il braciere con la sua foto; `tools/prepara_asset.py` e `CREDITS.md` aggiornati: del Medieval Village MegaKit e di Poly Haven non resta nessun file.
- `accampamento.gd`: `_casa` appoggia un modello solo più i vetri; ingombri, muri invisibili, porta e fumo del comignolo restano dove erano.
- PATCH: nessuna meccanica nuova, cambia solo l'aspetto.

### Test eseguiti
- 13 scene di test headless verdi (227 controlli in `test_sistemi`).
- Budget (`tests/misura_prestazioni.tscn`): Alta 161 draw call / 175,2k triangoli, Media 66 / 69,9k, Bassa 58 / 54,5k, interfaccia 46; nessun budget superato.
- Bot playtest `--severo` nella valle: tutte le soglie rispettate (zona vista 90-100%).
- Foto prima/dopo nel gioco (case, falò, rovine) a grafica Media e Alta.

## [0.49.0] 2026-12-07 — La valle diventa casa: tumulo e risorse nella Pietraia

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Mondo, scelta di Lorenzo ("Dividi la valle in tre"): la **Valle innevata diventa casa**. Restano l'accampamento, 3 draugr minori, 4 abeti, 1 roccia, le erbe, rami secchi e sassi, 3 sacchi, 2 casse, il segreto del lago e le due pietre del corno. Via dalla valle i draugr comuni, i lupi, l'abete antico, le vene di rame e di ferro.
- Il **tumulo passa nella Pietraia**, a nord-ovest: Guardiano del tumulo, sarcofago, scrigno runico e l'offerta dimenticata (segreto). Il forziere dello jarl sta a est della Pietraia. La Pietraia ha 6 rocce e 3 mucchi di sassi (erano 7 e 6) per restare nel ritmo di raccolta previsto.
- **Bosco e Pietraia si aprono tutte e due alla fine del tutorial** (la Pietraia chiedeva l'incarico "La prima corazza"): il giro è campo, poi le due zone per rami, sassi, legna e pietra, poi il ferro. Scelta di Claude sulla base delle parole di Lorenzo; le ossa di draugr per la corazza ora vengono dalla Pietraia.
- La catena degli incarichi non cambia (gli obiettivi puntano al tipo di contenitore, non alla zona); cambiano solo i testi che dicevano "nella valle".
- L'Urlo di guerra si sblocca trovando i due segreti della Pietraia (prima: i due della valle, che ora ne ha uno).
- Bot: nella Pietraia arriva col corredo di inizio partita; soglia del raccoglitore nella valle di nuovo a 30 risorse al minuto (era 40, e su main il seme 0 la superava con 40,3).
- Test: `test_combattimento`, `test_abilita` e `test_spedizione_valle` si mettono da sé il draugr comune, lo scrigno e il sarcofago di prova che la valle non ha più.

### Test eseguiti
- Tutti i test headless di `tests/`: verdi.
- Foto in gioco del tumulo e del forziere nella Pietraia (renderer Compatibility).
- Bot playtest 180 s nelle quattro zone, prima (main 0.48.0) e dopo, semi 0 e 1 (valle e Pietraia anche seme 2): tutte le soglie rispettate. Nella Pietraia lo stile "attacco" cade 1-2 volte al Guardiano col corredo di partenza: è il mini-boss, la zona è protetta.

#### valle

Prima (main 0.48.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 2.45 s | 8 | 43.3 | 1 | 11.3 | n/d | 0 | 0 (0) | 0 | 92.0% | 29 |
| schiva | 11 | 4.23 s | 0 | 0.0 | 0 | 8.0 | 36.4 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 85.0% | 22 |
| raccoglitore | 11 | 14.89 s | 3 | 10.0 | 0 | 40.3 | 2.0 s (pozione_cura) | 2 | 0 (0) | 0 | 64.0% | 11 |
| esploratore | 15 | 7.84 s | 0 | 0.0 | 0 | 24.3 | 20.2 s (pozione_cura) | 0 | 0 (0) | 0 | 86.0% | 14 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 6 | 1.11 s | 4 | 13.3 | 0 | 3.7 | n/d | 0 | 0 (0) | 0 | 99.0% | 30 |
| schiva | 4 | 2.37 s | 0 | 0.0 | 0 | 5.0 | n/d | 0 | 0 (0) | 0 | 93.0% | 29 |
| raccoglitore | 3 | 2.24 s | 0 | 0.0 | 0 | 18.3 | 2.0 s (pozione_cura) | 1 | 0 (0) | 0 | 93.0% | 28 |
| esploratore | 5 | 2.36 s | 0 | 0.0 | 0 | 11.7 | 18.2 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 79.0% | 44 |

#### gola_di_frassino

Prima (main 0.48.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 4.03 s | 11 | 58.3 | 1 | 7.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 6 |
| schiva | 9 | 5.24 s | 7 | 25.7 | 0 | 5.0 | 89.1 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 3 |
| raccoglitore | 9 | 5.01 s | 7 | 25.7 | 0 | 23.3 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 5 |
| esploratore | 14 | 7.3 s | 0 | 0.0 | 0 | 11.7 | 70.9 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 2 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.39 s | 8 | 33.3 | 1 | 5.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 5 |
| schiva | 9 | 5.24 s | 6 | 22.0 | 0 | 5.7 | n/d | 0 | 0 (0) | 0 | 98.0% | 2 |
| raccoglitore | 9 | 7.71 s | 2 | 7.3 | 0 | 26.0 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 3 |
| esploratore | 15 | 5.51 s | 2 | 7.3 | 0 | 13.0 | 72.9 s (accetta_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 1 |

#### bosco

Prima (main 0.48.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.58 s | 6 | 20.0 | 0 | 5.0 | 40.5 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 4 |
| schiva | 9 | 8.75 s | 0 | 0.0 | 0 | 6.7 | 34.3 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 3 |
| raccoglitore | 9 | 2.28 s | 0 | 0.0 | 0 | 31.0 | 31.3 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 3 |
| esploratore | 14 | 2.87 s | 0 | 0.0 | 0 | 9.3 | 31.3 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 1 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.58 s | 4 | 13.3 | 0 | 4.3 | 42.5 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 7 |
| schiva | 9 | 8.05 s | 0 | 0.0 | 0 | 4.7 | 59.8 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 3 |
| raccoglitore | 9 | 8.14 s | 0 | 0.0 | 0 | 32.3 | 5.0 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 3 |
| esploratore | 18 | 7.06 s | 0 | 0.0 | 0 | 8.7 | 24.2 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 1 |

#### pietraia

Prima (main 0.48.0, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.73 s | 9 | 29.3 | 0 | 9.0 | n/d | 0 | 0 (0) | 0 | 100.0% | 12 |
| schiva | 7 | 3.09 s | 2 | 5.3 | 0 | 5.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 4 |
| raccoglitore | 7 | 2.08 s | 3 | 8.0 | 0 | 34.0 | 23.2 s (pozione_cura) | 0 | 1 (1) | 0 | 100.0% | 6 |
| esploratore | 14 | 6.16 s | 6 | 18.7 | 0 | 9.0 | 90.0 s (piccone_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 4 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 1.8 s | 14 | 96.7 | 2 | 10.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 8 |
| schiva | 8 | 3.42 s | 2 | 6.7 | 0 | 12.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 5 |
| raccoglitore | 8 | 3.13 s | 5 | 16.7 | 0 | 37.0 | 32.3 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 1 |
| esploratore | 11 | 4.05 s | 2 | 6.7 | 0 | 13.7 | 85.0 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 3 |


## [0.48.1] 2026-12-07 — Stendardi, bacheca, steccati, carro e bancarelle fatti in casa

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: altri sette modelli dell'accampamento escono da `tools/oggetti/genera_oggetti.py` e usano lo stesso atlante degli oggetti (`oggetti_nostri.png`, che guadagna un riquadro di stoffa rossa con l'orlo chiaro): stendardo, bacheca degli incarichi, steccato e prolunga, carro a due ruote, bancarella e carretto dell'ambulante. Da 36 a 764 triangoli l'uno (il carretto vecchio ne aveva 3.900).
- Stendardi e bacheca erano mensole da muro posate a terra, mezze sepolte nella neve: ora lo stendardo è un palo con il drappo rosso a coda di rondine e la bacheca è un tavolato su due pali con tettuccio e pergamene appese.
- Il carro accanto al lago ha l'ostacolo al centro del pianale (prima era a un'estremità): la posizione in `accampamento.gd` è spostata di 0,9 m lungo il carro, l'ingombro è lo stesso.
- Tolti dalla repo Banner_1, Banner_2, Stall_Empty, Stall_Cart_Empty, Prop_WoodenFence_Single, Prop_WoodenFence_Extension1, Prop_Wagon e il calderone, che nessuna scena usava. Dei pacchetti Quaternius nell'accampamento restano le case e il manichino.
- Build: i glTF generati portano l'impronta del loro `.bin`. Godot reimporta un modello solo se cambia il file `.gltf`: senza l'impronta la cache di import della CI teneva la mesh vecchia quando cambiavano solo le UV (il sacco usciva rosso perché l'atlante era cambiato sotto le sue UV vecchie).
- Nessun numero di gioco cambia.

### Test eseguiti
- Test headless (13 scene): tutti a 0 falliti.
- Budget (`tests/misura_prestazioni.tscn`): Alta 197 draw call e 206,4k triangoli (prima 205 e 217,8k), Media 70 e 77,1k (prima 75 e 80,8k), Bassa 63 e 57,1k (prima 67 e 62,8k), interfaccia 44.
- Schermate in gioco dell'accampamento, della bacheca, dello steccato e del campo saccheggiato, guardate.
- Bot playtest (180 s, `--severo`) prima e dopo: tutte le soglie rispettate in entrambi; zona vista 86/79/68/95% prima e 86/81/71/82% dopo, incastri 33/14/14/19 prima e 27/19/9/21 dopo.

## [0.48.0] 2026-12-07 — Armi e armature che si consumano

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay, decisione di Lorenzo (durabilità come in Frostborn, dopo gli attrezzi della 0.45.0): anche **armi e armature si consumano e si rompono**. L'arma perde un punto a ogni colpo andato a segno (uno solo anche se prende più nemici; i colpi a vuoto e quelli sugli alberi non contano). Scudo, elmo e corazza perdono un punto ciascuno a ogni colpo che toglie vita; un colpo schivato non consuma niente.
- Quando un pezzo si rompe compare "Ascia di ferro: rotto!" sopra il personaggio. Se nello zaino c'è una copia uguale la si indossa da sola; se no lo slot resta vuoto e parte il banner "Rifallo al banco da lavoro". Per l'arma torna subito in mano l'ascia del viandante: non si resta mai a mani nude.
- Durabilità: ascia di ferro 120 colpi (circa 30 nemici della valle), ascia da guerra 110, ascia runica 220; scudo di legno 35 colpi subiti, scudo di betulla 45, corazza di pelle 60, elmo di ferro 70. L'ascia del viandante, gli amuleti, le rune e la sacca non si consumano.
- Codice: `Spedizione.consuma_equip(slot)`, `consuma_difese()`, segnale `equip_rotto(slot, oggetto, rimpiazzato)`; chiamati da `Player._colpisci` e `Player.take_damage`. L'usura usa la stessa API degli attrezzi (`GameState.durabilita_rimasta`), quindi la barra della durabilità dello zaino vale anche per questi pezzi. Regole e tabella in `docs/bilanciamento.md` ("Usura di armi e armature").
- Bot: nuova colonna "Armi e armature rotte".

### Test eseguiti
- Tutti i test headless di `tests/`: verdi. Nuova sezione "usura dell'equipaggiamento" in `test_spedizione` (317 controlli): corredo base eterno, consumo, rottura con e senza copia di scorta, difesa che cala.
- Bot playtest 180 s nelle quattro zone, prima (main 0.47.1) e dopo, semi 0 e 1: tutte le soglie rispettate, nessun pezzo rotto in 3 minuti per stile (il bot fa circa 60 colpi a segno).

#### valle

Prima (main 0.47.1, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 14 | 1.34 s | 17 | 106.7 | 3 | 8.0 | n/d | 0 | 0 (0) | 71.0% | 23 |
| schiva | 11 | 3.97 s | 0 | 0.0 | 0 | 11.7 | 36.3 s (lingotto_di_ferro) | 0 | 0 (0) | 85.0% | 17 |
| raccoglitore | 11 | 10.6 s | 0 | 0.0 | 0 | 32.7 | 2.0 s (pozione_cura) | 1 | 0 (0) | 64.0% | 11 |
| esploratore | 15 | 8.77 s | 2 | 10.0 | 0 | 20.7 | 40.4 s (lingotto_di_ferro) | 0 | 0 (0) | 96.0% | 17 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 1.09 s | 14 | 95.0 | 2 | 11.3 | n/d | 0 | 0 (0) | 0 | 86.0% | 24 |
| schiva | 14 | 4.87 s | 0 | 0.0 | 0 | 10.0 | 35.3 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 60.0% | 13 |
| raccoglitore | 11 | 18.13 s | 1 | 3.3 | 0 | 30.7 | 9.1 s (piccone_di_pietra) | 2 | 0 (0) | 0 | 68.0% | 9 |
| esploratore | 16 | 3.22 s | 1 | 8.3 | 0 | 17.3 | 46.5 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 86.0% | 14 |

#### gola_di_frassino

Prima (main 0.47.1, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.29 s | 7 | 25.7 | 0 | 4.7 | n/d | 0 | 0 (0) | 100.0% | 4 |
| schiva | 9 | 5.35 s | 4 | 14.7 | 0 | 5.3 | n/d | 0 | 0 (0) | 100.0% | 1 |
| raccoglitore | 9 | 6.11 s | 6 | 22.0 | 0 | 28.0 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 100.0% | 3 |
| esploratore | 15 | 9.17 s | 6 | 22.0 | 0 | 16.3 | 90.1 s (accetta_di_ferro) | 0 | 0 (0) | 100.0% | 1 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.44 s | 17 | 88.3 | 2 | 11.7 | 66.7 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 98.0% | 10 |
| schiva | 9 | 6.87 s | 3 | 13.0 | 0 | 5.7 | n/d | 0 | 0 (0) | 0 | 100.0% | 2 |
| raccoglitore | 9 | 8.89 s | 5 | 18.3 | 0 | 25.7 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 3 |
| esploratore | 16 | 7.96 s | 2 | 7.3 | 0 | 11.7 | 72.8 s (pozione_cura) | 0 | 0 (0) | 0 | 100.0% | 1 |

#### bosco

Prima (main 0.47.1, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.49 s | 4 | 13.3 | 0 | 4.7 | 38.5 s (pozione_cura) | 0 | 0 (0) | 98.0% | 5 |
| schiva | 9 | 5.69 s | 0 | 0.0 | 0 | 4.7 | 60.8 s (pozione_cura) | 0 | 0 (0) | 98.0% | 5 |
| raccoglitore | 9 | 3.14 s | 0 | 0.0 | 0 | 31.7 | 5.0 s (pozione_cura) | 0 | 0 (0) | 98.0% | 5 |
| esploratore | 16 | 3.5 s | 0 | 0.0 | 0 | 7.7 | 28.3 s (pozione_cura) | 0 | 0 (0) | 100.0% | 4 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.8 s | 3 | 10.0 | 0 | 5.3 | 40.5 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 6 |
| schiva | 9 | 7.37 s | 1 | 3.3 | 0 | 4.7 | 63.8 s (pozione_cura) | 0 | 0 (0) | 0 | 98.0% | 2 |
| raccoglitore | 9 | 2.32 s | 1 | 3.3 | 0 | 32.3 | 5.0 s (pozione_cura) | 0 | 0 (0) | 0 | 93.0% | 4 |
| esploratore | 12 | 3.97 s | 1 | 3.3 | 0 | 7.7 | 82.1 s (lingotto_di_ferro) | 0 | 0 (0) | 0 | 100.0% | 1 |

#### pietraia

Prima (main 0.47.1, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.73 s | 7 | 21.3 | 0 | 5.3 | n/d | 0 | 0 (0) | 100.0% | 8 |
| schiva | 7 | 3.21 s | 2 | 5.3 | 0 | 7.3 | n/d | 0 | 0 (0) | 100.0% | 5 |
| raccoglitore | 7 | 6.24 s | 5 | 13.3 | 0 | 33.3 | 36.3 s (piccone_di_pietra) | 0 | 0 (0) | 100.0% | 5 |
| esploratore | 10 | 15.66 s | 0 | 0.0 | 0 | 7.3 | 53.6 s (accetta_di_pietra) | 0 | 0 (0) | 100.0% | 6 |

Dopo (seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Armi e armature rotte | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.84 s | 7 | 20.0 | 0 | 7.7 | 76.0 s (piccone_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 9 |
| schiva | 7 | 5.37 s | 5 | 13.3 | 0 | 7.0 | n/d | 0 | 0 (0) | 0 | 100.0% | 6 |
| raccoglitore | 7 | 7.74 s | 4 | 10.7 | 0 | 34.3 | 16.1 s (pozione_cura) | 0 | 1 (1) | 0 | 100.0% | 4 |
| esploratore | 12 | 35.94 s | 6 | 18.7 | 0 | 7.3 | 120.5 s (accetta_di_pietra) | 0 | 0 (0) | 0 | 100.0% | 4 |


## [0.47.1] 2026-12-07 — Oggetti dell'accampamento fatti in casa

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: undici oggetti dell'accampamento non vengono più dai pacchetti Quaternius ma da `tools/oggetti/genera_oggetti.py` (Blender come modulo Python, numpy e Pillow): cassa, barile, sacco, secchio, sgabello, panca, tavolo, incudine sul ceppo, torcia, banco da lavoro e rastrelliera. Legno più scuro e credibile, ferro battuto, tela grezza.
- Tutti usano un solo atlante di colore da 512 px (`assets/models/oggetti/oggetti_nostri.png`) e un solo materiale: nell'accampamento finiscono in meno chiamate di disegno. Pesano da 84 a 406 triangoli l'uno (prima fino a 3.800 per l'incudine).
- La torcia accanto alla porta era un'applique da muro posata a terra, mezza sepolta: ora è un palo da campo alto 1,45 m con la coppa di ferro (spenta: la fiamma sarebbe un effetto in più, da decidere).
- Collegati in `accampamento.gd` (stessi punti e stessi ostacoli), nei contenitori del bottino (`cassa`, `sacco`) e nel mucchio lasciato dai nemici. Tolti dalla repo Barrel, Crate_Wooden, Bag, Bucket_Wooden_1, Bench, Stool, Table_Large, Anvil_Log, Torch_Metal, Workbench, WeaponStand e Prop_Crate.
- Nessun numero di gioco cambia.

### Test eseguiti
- Test headless (13 scene): tutti a 0 falliti.
- Budget (`tests/misura_prestazioni.tscn`): Alta 206 draw call e 217,9k triangoli (prima 214 e 232,6k), Media 74 e 80,8k (prima 79 e 89,4k), Bassa 66 e 62,8k (prima 71 e 69,8k), interfaccia 44.
- Vetrina in gioco dei modelli nuovi accanto ai vecchi e schermate dell'accampamento prima e dopo, guardate.
- Bot playtest non rilanciato: posizioni e raggi degli ostacoli sono gli stessi, cambiano solo i modelli.

## [0.47.0] 2026-12-07 — Barretta della durabilità su zaino e scheda dell'oggetto

**Autore**: Claude (thread interfaccia)

### Cosa è cambiato
- Interfaccia, stile Frostborn: gli oggetti che si consumano (accette, picconi e, quando arriveranno, armi e
  armature) hanno una barretta in fondo alla casella dello zaino e sotto il rombo dell'equipaggiamento: verde,
  gialla sotto la metà, rossa quando sta per rompersi. La prima casella di un oggetto è la copia in uso, le altre
  sono nuove (piene), come tiene il conto `GameState`. La scheda dell'oggetto dice "Durata N / M".
- Si aggiorna subito a ogni colpo (`GameState.durabilita_cambiata`) se lo zaino è aperto.

### Test eseguiti
- `tests/test_interfaccia.tscn` 54/0 (6 controlli nuovi sulla durabilità).
- Screenshot con xvfb dello zaino con un'accetta consumata e un piccone.

## [0.46.1] 2026-12-07 — Terreno fatto in casa e cespuglio nuovo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: le tre texture del terreno non sono più foto di Poly Haven. `tools/terreno/genera_terreno.py` (numpy e Pillow, stesso seme = stessi file) disegna `neve_compatta.jpg` (cumuli morbidi, increspature del vento, grana fine), `neve_rada.jpg` (chiazze di terra gelata ed erba secca sotto la neve sottile) e `roccia_parete.jpg` (roccia spaccata a lastre, con fratture scure e spigoli consumati). 1024 px, ripetute senza giunte, stesse impostazioni di import (VRAM compressa, mipmap).
- La neve non ha più i segni scuri a ricciolo della foto di prima; sulle pareti la roccia si legge a lastre invece che a strisce.
- Lo shader del terreno e `valle.gd` cambiano solo nei tre nomi di file. Peso della cartella: da 896 KB a 560 KB.
- Due modelli nuovi per i nodi da raccogliere a mani nude (rami secchi e sassi, arrivati con la 0.45.0): `natura/rami_secchi.gltf` (219 triangoli) e `natura/mucchio_sassi.gltf` (193 triangoli, un pezzo unico), dallo stesso `tools/natura/genera_natura.py` e con le texture già presenti.
- Cespugli: al posto dei due cespugli a ciuffi c'è `cespuglio_3`, il cespuglio realistico fatto da Lorenzo in Blender (PR 90): un centinaio di rametti a ritaglio su quattro masse unite, 1.750 triangoli, una texture sua da 512 px. Nella valle è sparso in due taglie (1,0-1,7 m), stessi punti di prima, con la neve a chiazze e il vento delle fronde (materiale rinominato `Leaves_Cespuglio3`). Tolti `cespuglio_1`, `cespuglio_2` e la loro texture.
- Nessun numero di gioco cambia.

### Test eseguiti
- Test headless (13 scene): tutti a 0 falliti.
- Budget (`tests/misura_prestazioni.tscn`): Alta 214 draw call e 232,6k triangoli (prima 211 e 227,7k), Media 79 e 89,4k (prima 79 e 86,8k), Bassa 71 e 69,8k (uguale), interfaccia 44: l'aumento viene dal cespuglio nuovo, nessun avviso.
- Schermate in gioco prima e dopo in quattro punti della valle e sui pendii (telecamera libera), guardate in locale.
- Bot playtest non rilanciato: cambiano tre immagini e il modello dei cespugli, che non hanno collisione e restano negli stessi punti; niente ostacoli o numeri.

## [0.46.0] 2026-12-07 — Barra rapida, equipaggiamento a rombi, banco a schede e mappa più illustrata

**Autore**: Claude (thread interfaccia)

### Cosa è cambiato
- Interfaccia, stile Frostborn: i consumabili di cura escono dal gruppo dei comandi a destra e vanno in una barra
  rapida in basso al centro. La pozione c'è sempre (grigia se finita), bende e idromele compaiono solo quando ne
  hai nello zaino; ogni casella mostra quante ne restano e si usa con un tocco. Il gruppo a destra resta con
  attacco, schivata e abilità.
- Giocatore: `usa_consumabile(id)` usa un consumabile di cura qualsiasi (`usa_pozione()` lo chiama con la
  pozione, il tasto Q e il bot non cambiano).
- Zaino: i pezzi indossati stanno in caselle a rombo come in Frostborn (al centro elmo, corazza e stivali, a
  sinistra amuleto e arma, a destra sacca e scudo); la rarità è il filo colorato del rombo, l'icona resta dritta.
  Cornici `rombo*.png` da `tools/genera_ui.py`.
- Banco da lavoro: le ricette sono una griglia di schede (icona grande, nome sotto, "Pronto" o "Da imparare" in
  fondo) al posto dell'elenco.
- Mappa del mondo: ogni zona ha la sua regione con un velo del colore del rischio e il confine tratteggiato,
  sentieri tra le zone, toni più freddi e grana di carta, rosa dei venti azzurra. I segni delle zone sono rombi
  col filo del colore del rischio e il nome è testo col contorno, senza pillola. `tools/genera_mappa_mondo.py`
  ora legge posizioni e rischio da `data/zone/*.json` nell'ordine di `data/spedizione/mondo.json`: quando si
  aggiunge o si sposta una zona va rilanciato.

### Test eseguiti
- `tests/test_combattimento.tscn` 74/0 (4 controlli nuovi sulla barra rapida), `tests/test_interfaccia.tscn` 48/0,
  `tests/test_abilita.tscn` 48/0, `tests/test_tutorial.tscn` 29/0.
- `tests/misura_prestazioni.tscn`: interfaccia 46 draw call (budget 50), nessun budget superato.
- Bot playtest stile schiva, 180 s: 12 uccisioni, 0 morti, soglie rispettate (usa ancora la pozione col tasto).
- Screenshot con xvfb a 1280x720 e 1600x720 con pozione, bende e idromele nella barra; zaino con un'arma rara
  indossata; banco (attrezzi e armi da imparare); mappa del mondo (valle e gola).
- `tests/test_zone_iniziali.tscn` 43/0, `tests/test_gola.tscn` 48/0, `tests/test_incarichi.tscn` 136/0.

## [0.45.0] 2026-12-07 — Attrezzi che si consumano: prima di pietra, poi di ferro

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay, decisione di Lorenzo (durabilità come in Frostborn): accetta e piccone non sono più livelli permanenti ma **oggetti dello zaino che si consumano**. Ogni colpo andato a segno su un albero, una roccia o una vena toglie un punto; a zero l'attrezzo si rompe ("Accetta di pietra: rotto!", banner "Rifallo al banco da lavoro" se era l'ultimo) e va ricostruito. A 5 colpi dalla fine compare "quasi rotto". Conta l'attrezzo migliore che si ha nello zaino; una copia di scorta prende il posto di quella rotta.
- Si parte **senza attrezzi e senza materiali regalati** (restano le 2 pozioni): fuori dal campo, nel Bosco e nella Pietraia si raccolgono **a mani nude rami secchi e sassi** (un colpo, 2 pezzi), e con quelli si fanno al banco i primi attrezzi **di pietra** (accetta: 3 legno + 2 pietra; piccone: 2 legno + 3 pietra; 30 colpi). Senza accetta non si toccano gli alberi, senza piccone né rocce né vene.
- Scala nuova: 1 pietra (30 colpi: abeti, rocce, rame, ferro), 2 ferro (2 lingotti + 2 legno, 70 colpi: abete antico), 3 temprati (120), 4 runici (200: vena stellare). La vena di ferro si apre col piccone di pietra ma chiede 5 colpi.
- Tutorial a 8 passi: nuovo passo "Fuori dal campo raccogli a mano 3 rami secchi e 3 sassi" prima di "crea gli attrezzi di pietra".
- Mappe: rami secchi e sassi nella valle (4 + 3), nel Bosco (6 + 2) e nella Pietraia (2 + 6). I sassi usano il modello nostro `natura/sasso_3.gltf`; i modelli definitivi (`rami_secchi.gltf`, `mucchio_sassi.gltf`) sono già scritti in `nodi.json` e si vedranno appena arrivano con la PR degli asset.
- In mano si vede l'attrezzo che si sta davvero usando (`AttrezzoInMano` legge `Raccolta.oggetto_in_uso`), e sparisce quando si rompe.
- "Dove si trova": la pietra indica i Sassi finché non si ha un piccone.
- Vecchi salvataggi: i livelli permanenti diventano l'attrezzo corrispondente nello zaino.
- Codice: `ItemData.durabilita`; `GameState.usura`, `durabilita_rimasta(id)`, `consuma_durabilita(id)`, segnali `durabilita_cambiata` e `oggetto_rotto` (contratto per la barra della durabilità dell'interfaccia); `Raccolta.oggetto_in_uso()`, `consuma_attrezzo()`, segnali `attrezzi_cambiati` e `attrezzo_rotto`. Guida in `docs/raccolta.md`.
- Bot: si costruisce gli attrezzi di pietra all'inizio e li rifà quando si rompono (colonna "Attrezzi rotti (rifatti)"). Soglia del raccoglitore a 40 risorse al minuto (era 30) nella valle, nel Bosco e nella Pietraia: rami e sassi a mani nude alzano il ritmo a 32-37; nella valle torna a 30 quando verrà alleggerita.

### Test eseguiti
- Tutti i test headless di `tests/`: verdi (raccolta 208, tutorial 34, incarichi 138, spedizione 301, sistemi 227, bilanciamento 270, zone iniziali 43 e gli altri).
- Foto in gioco dei rami e dei sassi nella valle (renderer Compatibility).
- Bot playtest 180 s nelle quattro zone, prima (main 0.44.0) e dopo, semi 0, 1 e 2: tutte le soglie rispettate dopo il cambio della soglia del raccoglitore.

### valle
prima (main 0.44.0, seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 14 | 1.86 s | 19 | 111.7 | 3 | 8.3 | n/d | 0 | 70.0% | 20 |
| schiva | 12 | 6.37 s | 1 | 3.3 | 0 | 8.3 | n/d | 0 | 85.0% | 23 |
| raccoglitore | 10 | 5.28 s | 0 | 0.0 | 0 | 24.0 | 9.1 s (pozione_cura) | 1 | 82.0% | 18 |
| esploratore | 14 | 5.8 s | 1 | 3.3 | 0 | 11.3 | 39.5 s (accetta_di_ferro) | 0 | 77.0% | 27 |
dopo (seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 1.11 s | 14 | 98.3 | 2 | 11.3 | n/d | 0 | 0 (0) | 88.0% | 24 |
| schiva | 11 | 8.49 s | 0 | 0.0 | 0 | 9.7 | 6.1 s (lingotto_di_ferro) | 0 | 0 (0) | 88.0% | 20 |
| raccoglitore | 11 | 9.39 s | 2 | 6.7 | 0 | 32.3 | 2.0 s (pozione_cura) | 1 | 0 (0) | 68.0% | 15 |
| esploratore | 18 | 3.88 s | 0 | 0.0 | 0 | 15.0 | 33.4 s (pozione_cura) | 0 | 0 (0) | 85.0% | 14 |
### gola_di_frassino
prima (main 0.44.0, seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 5.39 s | 12 | 54.0 | 1 | 9.0 | 47.5 s (pozione_cura) | 0 | 98.0% | 5 |
| schiva | 9 | 6.46 s | 3 | 11.0 | 0 | 6.0 | n/d | 0 | 98.0% | 1 |
| raccoglitore | 9 | 15.67 s | 11 | 40.3 | 0 | 24.7 | 26.2 s (accetta_di_ferro) | 0 | 100.0% | 3 |
| esploratore | 18 | 8.25 s | 8 | 29.3 | 0 | 12.7 | 87.0 s (pozione_cura) | 0 | 100.0% | 1 |
dopo (seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 3.44 s | 18 | 94.7 | 2 | 11.0 | n/d | 0 | 0 (0) | 98.0% | 10 |
| schiva | 9 | 3.58 s | 3 | 11.0 | 0 | 5.3 | n/d | 0 | 0 (0) | 100.0% | 1 |
| raccoglitore | 9 | 7.93 s | 5 | 18.3 | 0 | 25.3 | 3.0 s (accetta_di_pietra) | 0 | 0 (0) | 100.0% | 4 |
| esploratore | 16 | 4.95 s | 4 | 14.7 | 0 | 15.0 | 50.5 s (accetta_di_pietra) | 0 | 0 (0) | 98.0% | 4 |
### bosco
prima (main 0.44.0, seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.36 s | 3 | 10.0 | 0 | 3.7 | 22.2 s (pozione_cura) | 0 | 98.0% | 6 |
| schiva | 9 | 2.04 s | 1 | 3.3 | 0 | 5.0 | 75.0 s (pozione_cura) | 0 | 98.0% | 2 |
| raccoglitore | 9 | 19.25 s | 1 | 3.3 | 0 | 27.3 | 34.3 s (pozione_cura) | 0 | 80.0% | 5 |
| esploratore | 11 | 21.79 s | 0 | 0.0 | 0 | 9.0 | 27.2 s (pozione_cura) | 0 | 100.0% | 1 |
dopo (seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.58 s | 5 | 16.7 | 0 | 4.7 | 39.5 s (pozione_cura) | 0 | 0 (0) | 98.0% | 6 |
| schiva | 9 | 4.49 s | 1 | 3.3 | 0 | 4.0 | 51.6 s (pozione_cura) | 0 | 0 (0) | 98.0% | 2 |
| raccoglitore | 9 | 3.76 s | 0 | 0.0 | 0 | 33.0 | 29.3 s (pozione_cura) | 0 | 0 (0) | 100.0% | 3 |
| esploratore | 16 | 13.2 s | 0 | 0.0 | 0 | 8.7 | 51.6 s (pozione_cura) | 0 | 0 (0) | 100.0% | 2 |
### pietraia
prima (main 0.44.0, seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.73 s | 9 | 29.3 | 0 | 8.7 | n/d | 0 | 100.0% | 11 |
| schiva | 7 | 2.36 s | 3 | 8.0 | 0 | 6.0 | n/d | 0 | 100.0% | 4 |
| raccoglitore | 7 | 2.51 s | 4 | 10.7 | 0 | 25.0 | 11.1 s (pozione_cura) | 0 | 100.0% | 3 |
| esploratore | 13 | 23.33 s | 2 | 5.3 | 0 | 8.0 | 75.8 s (pozione_cura) | 0 | 100.0% | 7 |
dopo (seme 0)
| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Attrezzi rotti (rifatti) | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.73 s | 8 | 25.3 | 0 | 7.3 | n/d | 0 | 0 (0) | 100.0% | 10 |
| schiva | 7 | 3.21 s | 2 | 5.3 | 0 | 5.3 | 93.2 s (accetta_di_pietra) | 0 | 0 (0) | 100.0% | 4 |
| raccoglitore | 7 | 6.24 s | 5 | 13.3 | 0 | 36.0 | 23.2 s (pozione_cura) | 0 | 1 (1) | 100.0% | 5 |
| esploratore | 10 | 7.41 s | 8 | 21.3 | 0 | 7.3 | 55.6 s (piccone_di_pietra) | 0 | 0 (0) | 100.0% | 9 |

## [0.44.0] 2026-12-07 — Accetta e piccone in mano quando si raccoglie

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay e grafica: colpendo un albero il personaggio mette via spada e scudo (o l'arma a due mani), prende **l'accetta** e dà un colpo d'accetta orizzontale; con rocce e vene prende **il piccone**. Si vede l'attrezzo del proprio livello: di pietra, di ferro, temprato (acciaio azzurrino, fascia rossa) o runico (filo azzurro). Dopo 1,8 s senza raccogliere, o appena si attacca un nemico, tornano le armi. Senza l'attrezzo giusto il colpo resta quello di sempre e il nodo dice "Serve: …" (come prima).
- Il colpo d'attrezzo arriva nello stesso istante del colpo normale: finestra del critico e resa non cambiano. Con un'arma a due mani addosso si raccoglie con i tempi del colpo normale, senza il fendente.
- Effetti: a ogni colpo di raccolta schegge piene che schizzano verso il giocatore (legno o pietra, colore della scaglia) e, sulla pietra, scintille calde (`Effetti.schegge`, `Effetti.scintille`). Restano i suoni di colpo e crollo che c'erano già.
- Modelli nostri (`tools/crea_armi.gd`, `assets/models/armi/<oggetto>.tscn`, nomi uguali agli oggetti del banco): accetta e piccone di pietra (per il primo gradino che sta preparando il gameplay), di ferro, temprati e runici, 440-530 triangoli, una superficie ciascuno col materiale condiviso delle armi. Le librerie non hanno un colpo di piccone: si usa `TreeChopping_Loop` per tutti e due.
- Grafica, regola di qualità di Lorenzo (pezzi unici, piacevoli, coerenti col resto): tutte le armi nostre (anche arco, freccia e ascia a due mani della 0.36.1) passano da facce piatte e tinte uniche a superfici lisce con la texture degli oggetti Quaternius (`T_Trim_Props`: venature del legno, metallo graffiato) e tinte nei vertici. Manici d'un pezzo con pomolo, leggera curva e presa fasciata raccordata, occhio della lama arrotondato; sempre una chiamata di disegno per arma.
- Codice: `scripts/raccolta/attrezzo_in_mano.gd` (figlio del giocatore); in `player.gd` `attack()` lo chiede quando il bersaglio è un nodo di raccolta.

### Test eseguiti
- Tutti i test headless di `tests/`: verdi.
- Foto in gioco (renderer Compatibility) di un abete e di una roccia: attrezzo in mano, colpo verso il nodo, scintille sulla pietra, armi di nuovo in mano dopo.
- Bot playtest 180 s, prima (main 0.40.1) e dopo, tutte le soglie rispettate:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Morti | Risorse al minuto | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|
| attacco (prima / dopo) | 12 / 15 | 2.42 / 1.9 s | 14 / 20 | 2 / 3 | 11.3 / 9.0 | 66 / 60% | 24 / 27 |
| schiva | 11 / 11 | 4.12 / 4.12 s | 2 / 1 | 0 / 0 | 7.7 / 10.3 | 90 / 86% | 22 / 17 |
| raccoglitore | 11 / 10 | 2.06 / 4.23 s | 0 / 2 | 0 / 0 | 25.7 / 21.3 | 79 / 84% | 18 / 16 |
| esploratore | 18 / 17 | 11.27 / 7.53 s | 2 / 0 | 0 / 0 | 16.0 / 21.3 | 82 / 92% | 15 / 12 |

  Il bot non è deterministico: raccoglitore con semi 1-3, risorse al minuto prima 23.3 / 27.3 / 23.0, dopo 23.7 / 26.0 / 26.3.
## [0.43.1] 2026-12-07 — Natura fatta in casa

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: alberi spogli (5), massi (3), sassi (4), cespugli (2) e ciuffi d'erba secca (3) non vengono più dallo Stylized Nature MegaKit di Quaternius: sono modelli nostri, costruiti da `tools/natura/genera_natura.py` con Blender usato come modulo Python (`pip install bpy`), comprese le quattro texture (corteccia, pietra, rametto con foglie e bacche, filo d'erba). Stesso seme, stessi file. I 16 modelli e le 5 texture del pacchetto sono stati tolti dalla repo.
- I massi sono pezzi unici: i blocchi che li compongono vengono fusi e semplificati da Blender, senza giunzioni. Le tre vene di minerale usano i massi nuovi alla stessa misura di prima (`data/raccolta/nodi.json`).
- Gli alberi spogli sono già alla misura del gioco (4,6 m) e pesano 680-1.270 triangoli l'uno invece di 5.600-6.600. I cespugli pesano 290-320 triangoli invece di 900.
- L'erba secca è color paglia invece che bianca: sulla neve si vede. I ciuffi non hanno livelli di dettaglio automatici (`generate_lods=false`): con fili così sottili Godot li riduceva a pochi segni.
- I cespugli ora sono due modelli: cambia la sequenza casuale che li sparge, quindi alcuni cespugli della valle e della Gola sono in posti diversi. Ostacoli, nodi di raccolta e nemici non si spostano.
- Nessun numero di gioco cambia. Peso dei modelli e delle texture della natura: da 5,2 MB a 2,8 MB nella repo.

### Test eseguiti
- Test headless (13 scene, dopo il riallineamento a main 0.43.0): tutti a 0 falliti.
- Budget (`tests/misura_prestazioni.tscn`, Compatibility 1280×720): Alta 211 draw call e 227,7k triangoli, Media 79 e 86,8k, Bassa 71 e 69,8k, interfaccia 45: nessun avviso.
- Bot playtest (180 s, valle), prima e dopo: tutte le soglie rispettate in entrambi i casi.

Prima:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|
| attacco | 16 | 2.08 s | 17 | 108.3 | 3 | 11.3 | 56.0% | 22 |
| schiva | 11 | 4.12 s | 2 | 8.3 | 0 | 12.3 | 88.0% | 19 |
| raccoglitore | 10 | 5.67 s | 0 | 0.0 | 0 | 23.3 | 81.0% | 19 |
| esploratore | 13 | 6.37 s | 0 | 0.0 | 0 | 16.3 | 81.0% | 22 |

Dopo:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 2.68 s | 8 | 41.7 | 1 | 11.0 | 93.0% | 32 |
| schiva | 11 | 4.12 s | 2 | 8.3 | 0 | 8.3 | 86.0% | 19 |
| raccoglitore | 11 | 11.32 s | 0 | 0.0 | 0 | 25.7 | 66.0% | 12 |
| esploratore | 17 | 5.24 s | 2 | 11.7 | 0 | 16.7 | 95.0% | 15 |

- Schermate in gioco (Media e Alta) guardate in locale in cinque punti della valle e in una vetrina con tutti i modelli nuovi accanto al giocatore.
- Bot nelle altre zone, dopo: Gola, Bosco dei Lupi e Pietraia del Tumulo con tutte le soglie rispettate, 98-100% di zona vista.
- Non provate in locale le prove nel browser: girano con la PR pronta.

## [0.43.0] 2026-12-07 — Interfaccia in stile Frostborn: caratteri, caselle, cornici e comandi in gioco

**Autore**: Claude (thread interfaccia)

### Cosa è cambiato
- Interfaccia: primo passo verso lo stile delle schermate di Frostborn (impostazione ispirata, grafica tutta
  nostra). Pannelli quasi neri con un filo sottile e squadre azzurre agli angoli, caselle quadrate (quella
  scelta si accende in azzurro ghiaccio), pulsanti a punte smussate (l'azione principale piena in azzurro),
  schede con una riga e una punta sotto quella attiva, separatori sottili. Le cornici escono da
  `tools/genera_ui.py` (funzioni `*_ghiaccio`, stessi nomi e margini di prima: le scene non cambiano).
- Caratteri: Barlow Condensed SemiBold per testi e pulsanti, Oswald per i titoli (entrambi SIL OFL 1.1, in
  CREDITS.md); tolti Cinzel e Alegreya Sans. I testi passano dal crema al bianco freddo.
- Banco: righe degli ingredienti un po' più strette, perché il nuovo carattere è più alto.
- Il nome degli oggetti comuni nella scheda dello zaino è bianco (l'oro resta per premi e "ora puoi creare").
- Comandi in gioco come in Frostborn: gruppo compatto nell'angolo in basso a destra, pulsante d'attacco più
  piccolo (160 px) con l'anello azzurro e l'icona dell'arma indossata (a mani nude la spada), schivata,
  pozione e abilità a ventaglio attorno (104 px), dischi scuri con un filo sottile. Durante la ricarica le
  abilità mostrano lo spicchio e i secondi che mancano. Al tocco ogni pulsante si stringe un attimo e torna.
  Joystick con l'anello interno azzurro, pulsante contestuale ("Saccheggia", "Forgia"...) scuro con il bordo
  azzurro.
- HUD più trasparente, come chiesto da Lorenzo: niente più ritratto né riquadri sopra il gioco. In alto a
  sinistra solo nome, vita (barra più sottile) e vigore; zaino e menu sono dischi di vetro con icone bianche
  a linea (`assets/ui/icone/linea_*.svg`); minimappa con l'anello azzurro sottile e i punti bianchi, nome
  della zona come testo semplice. I comandi in basso sono più trasparenti; i pannelli delle schermate un po'.
- Avvisi: le notifiche degli oggetti sono strisce scure che sfumano verso destra con una barretta azzurra;
  annunci, barca e "ora puoi creare" stanno su una fascia che sfuma ai lati con due righe azzurre; anche
  l'obiettivo del tutorial e l'incarico seguito usano la striscia (`striscia.png`, `banner.png` da
  `tools/genera_ui.py`).

### Test eseguiti
- `tests/test_interfaccia.tscn` 48/0, `tests/test_sistemi.tscn` 215/0, `tests/test_tutorial.tscn` 29/0.
- `tests/misura_prestazioni.tscn`: interfaccia 45 draw call (budget 50), nessun budget superato.
- `tests/test_abilita.tscn` 48/0.
- Screenshot con xvfb a 1280x720 di zaino, banco, menu di pausa, mappa del mondo, comandi in gioco con le
  due abilità in ricarica, HUD in alto, notifiche, annuncio della zona e barra della barca.

## [0.42.0] 2026-12-07 — Bosco dei Lupi e Pietraia del Tumulo giocabili

**Autore**: Claude (thread gameplay)

### Cosa è cambiato
- **Bosco dei Lupi** (zona verde): 12 abeti, 2 abeti antichi, 5 cespugli di erbe, 9 lupi in tre branchi e uno
  solitario, un sacco, una cassa, due pietre del corno e un segreto ("Tana abbandonata"). Niente pietra né
  metalli. Si apre finiti i primi passi nella valle (flag `tutorial_fatto`).
- **Pietraia del Tumulo** (zona verde): 7 rocce, 4 vene di rame, 2 vene di ferro (servono gli attrezzi
  temprati), 2 cespugli di erbe, 3 draugr minori, 3 draugr e un arciere, un sacco, una cassa, due pietre del
  corno e un segreto ("Scorta del cavatore"). Niente legna. Si apre con l'incarico "La prima corazza".
- Il Guardiano, il sarcofago e il forziere dello jarl restano per ora nella valle: passano nella pietraia quando
  la valle verrà alleggerita, così non ci sono mai due boss uguali.
- La valle e la Gola di Frassino non cambiano. L'aspetto delle due zone (mix di alberi, massi) lo cura il thread
  dei modelli: qui c'è il paesaggio di base del generatore.
- Bot: `--zona=bosco` e `--zona=pietraia`, con corredo e soglie in `tools/bot_playtest/soglie.json`, e un passo
  ciascuna in `bot-playtest.yml`. Nel bosco all'attacco bastano 5 punti percentuali di danni al minuto (nella
  valle 10): è la zona tranquilla delle risorse, con soli lupi.
- Demo per provarle subito dal telefono: `?scena=demo_bosco` e `?scena=demo_pietraia` (stesso script della demo
  della gola, ora con la zona come parametro).

### Test eseguiti
- `tests/test_zone_iniziali.tscn` (43 controlli): sblocchi, arrivo in spedizione, tutti i punti raggiungibili,
  all'asciutto e non addosso ad altro, segreti elencati nei dati, risorse e nemici giusti per zona.
- `test_gola` (48), `test_spedizione` (295), `test_interfaccia` (48), `test_tutorial` (29) verdi.
- Foto locali di branchi, stagno, rocce, vene e draugr nelle due zone.
- Bot, 3 semi per zona, tutte le soglie rispettate. Prima le zone erano vuote; dopo (seme 0):

Bosco dei Lupi

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 1.58 s | 4 | 13.3 | 0 | 5.7 | 25.2 s (pozione_cura) | 0 | 98.0% | 6 |
| schiva | 9 | 5.52 s | 0 | 0.0 | 0 | 7.0 | 26.2 s (pozione_cura) | 0 | 98.0% | 2 |
| raccoglitore | 9 | 7.02 s | 2 | 6.7 | 0 | 27.3 | 66.7 s (pozione_cura) | 0 | 98.0% | 5 |
| esploratore | 13 | 2.12 s | 1 | 3.3 | 0 | 8.0 | 43.5 s (pozione_cura) | 0 | 100.0% | 4 |

Pietraia del Tumulo

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 7 | 1.32 s | 9 | 26.7 | 0 | 5.3 | n/d | 0 | 100.0% | 9 |
| schiva | 7 | 2.91 s | 4 | 10.7 | 0 | 5.7 | n/d | 0 | 100.0% | 3 |
| raccoglitore | 7 | 4.99 s | 3 | 8.0 | 0 | 25.7 | 16.1 s (pozione_cura) | 0 | 100.0% | 3 |
| esploratore | 14 | 10.27 s | 3 | 8.0 | 0 | 7.3 | 39.4 s (pozione_cura) | 0 | 100.0% | 6 |

## [0.41.0] 2026-12-07 — Bosco dei Lupi e Pietraia del Tumulo sulla mappa del mondo

**Autore**: Claude (thread gameplay)

### Cosa è cambiato
- Primo passo delle tre zone iniziali scelte da Lorenzo (valle = casa, una zona di bosco e una rocciosa per le
  risorse principali). Sulla mappa del mondo compaiono due zone nuove, tutte e due verdi (cadendo non si perde
  niente): il **Bosco dei Lupi** (legna, erbe, pelli) e la **Pietraia del Tumulo** (pietra, rame, ferro, ossa).
  Per ora sono chiuse: si aprono quando avranno risorse e nemici (prossime versioni). I nomi sono provvisori.
- Ogni zona ha già la sua scena fatta col generatore della valle (`scenes/levels/bosco.tscn` con uno stagno
  gelato, `scenes/levels/pietraia.tscn`), i sentieri, il punto d'arrivo e due pietre del corno per tornare al
  campo (`scenes/zone/`, `scenes/spedizione/spedizione_<zona>.tscn`, `scenes/raccolta/raccolta_<zona>.tscn`
  ancora vuota). Dati in `data/zone/bosco.json` e `data/zone/pietraia.json`, ordine in `data/spedizione/mondo.json`.
- Niente cambia nella valle e nella Gola di Frassino.

### Test eseguiti
- Nuovo `tests/test_zone_iniziali.tscn` (29 controlli, in CI): le due zone stanno sulla mappa tra la valle e la
  gola, sono chiuse e dicono perché, sono verdi e protette; aperta la strada la scena si carica, si arriva in
  spedizione dentro la zona sicura, le due pietre del corno sono raggiungibili e lontane tra loro.
- `test_spedizione` (295), `test_interfaccia` (48), `test_gola` (48), `test_spedizione_valle` (83) verdi.
- Foto locali di arrivo e centro delle due zone e della mappa del mondo con i quattro segni.
- Bot non rilanciato: combattimento, bottino, raccolta e numeri non cambiano, e le zone nuove non hanno ancora
  niente da giocare.

## [0.40.1] 2026-12-07 — Banco: ricette da imparare e dove si trova; armi a due mani nello zaino

**Autore**: Claude (thread interfaccia)

### Cosa è cambiato
- Banco da lavoro: le ricette che un incarico non ancora finito insegnerà si vedono in grigio in fondo alla
  categoria, con "Si impara con: <incarico>" (`Incarichi.ricette_da_imparare()`). Scelta, la scheda dice
  con quale incarico si impara e non c'è il pulsante Crea.
- Banco da lavoro: sotto ogni ingrediente che manca c'è da dove arriva (`DoveSiTrova.testo`), per esempio
  "Abete (serve Accetta di ferro), Cassa di legno".
- Zaino: nel confronto di un'arma a due mani compare "A due mani: toglie lo scudo" se si indossa uno scudo
  (e "Toglie l'arma a due mani" sullo scudo, nel caso opposto).

### Test eseguiti
- `tests/test_interfaccia.tscn`: 44 controlli, 0 falliti (nuovi: ricetta chiusa con l'incarico, niente Crea,
  riga "dove si trova", avviso due mani solo per le armi a due mani).
- `tests/test_sistemi.tscn` 215/0.
- Screenshot con xvfb a 1280x720: banco Armi con le ricette chiuse, Pozioni con l'ingrediente che manca,
  zaino con il confronto dell'ascia da guerra.

## [0.40.0] 2026-12-07 — Ascia da guerra a due mani

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Combattimento vario, secondo passo: la prima **arma a due mani**, l'ascia da guerra. Un fendente lento e largo al secondo che interrompe sempre il nemico che sta caricando; in cambio niente scudo (quindi niente carica con lo scudo) e meno danno al secondo dell'ascia di ferro. Buona contro i gruppi, scomoda per chi vive di schivate.
- Indossarla rimette lo scudo nello zaino da sola, e indossare uno scudo rimette nello zaino l'ascia da guerra. In mano si vede l'ascia a due mani del thread grafica al posto di spada e scudo.
- Ricetta al banco (4 lingotti di ferro, 3 legno, 4 ossa di draugr), che si impara consegnando "Il guardiano del tumulo" insieme alle rune.
- Codice: `ItemData.due_mani`, `Spedizione._slot_incompatibile`, in `player.gd` il gruppo "Arma a due mani" (pausa 1,0 s, raggio 2,2 m, animazione `Sword_Attack`) e `Player.a_due_mani()`. Regole e numeri in `docs/bilanciamento.md`.
- Numeri scelti col bot: la prima versione (+24 di attacco, un colpo ogni 0,85 s) faceva ripulire la Gola a chi preme solo attacco in 1,2 s a nemico prendendo l'8% di vita al minuto, fuori soglia. Ora +18 e un colpo al secondo.

### Test eseguiti
- Test headless: combattimento 70 (14 nuovi: scudo e ascia si escludono, modello in mano, colpo più lento che arriva di lato e interrompe la carica, danno al secondo sotto l'ascia di ferro), bilanciamento 264, sistemi 215, spedizione 279, incarichi 136, abilita 48, interfaccia 39: tutti a 0 falliti.
- Schermata in gioco guardata in locale: ascia in mano, spada e scudo nascosti, fendente.
- Bot playtest standard (ascia di ferro e scudo), valle e Gola: tutte le soglie rispettate, come prima.

Valle:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 12 | 2.13 s | 15 | 98.3 | 2 | 11.7 | 98.1 s (accetta_di_ferro) | 0 | 68.0% | 27 |
| schiva | 11 | 2.98 s | 1 | 5.0 | 0 | 7.7 | n/d | 0 | 86.0% | 25 |
| raccoglitore | 11 | 10.11 s | 2 | 11.7 | 0 | 25.7 | 2.0 s (pozione_cura) | 2 | 64.0% | 15 |
| esploratore | 18 | 6.92 s | 2 | 11.7 | 0 | 24.0 | 51.6 s (accetta_di_ferro) | 0 | 88.0% | 18 |
Gola di Frassino:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 2.89 s | 12 | 62.7 | 1 | 7.0 | n/d | 0 | 98.0% | 4 |
| schiva | 9 | 7.6 s | 3 | 11.0 | 0 | 7.3 | n/d | 0 | 98.0% | 3 |
| raccoglitore | 9 | 3.11 s | 6 | 22.0 | 0 | 27.3 | 16.1 s (pozione_cura) | 0 | 100.0% | 2 |
| esploratore | 13 | 5.15 s | 5 | 18.3 | 0 | 14.7 | 93.1 s (pozione_cura) | 0 | 100.0% | 2 |
- Bot di prova nella Gola con l'ascia da guerra al posto di ascia di ferro e scudo (3 semi, solo stili attacco e schiva; il corredo del bot in `soglie.json` resta quello di prima): attacco 3,2-4,7 s per uccisione e 16-28% di vita al minuto, dentro le soglie; schiva 7-12 s e 52-62% di vita al minuto, con un seme su tre appena sopra il massimo di 60. È il prezzo voluto dell'arma lenta per chi schiva molto.

## [0.39.0] 2026-12-07 — Dove si trova

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Progressione guidata, passo 4 del piano: sotto l'obiettivo a schermo e nella bacheca ogni cosa da portare dice **dove si trova**. Esempi: "Dove: Lupo, Sacco del viandante" per le pelli, "Dove: Abete (serve Accetta di ferro), Cassa di legno" per la legna finché l'accetta manca, "Banco da lavoro: 2 Pelle di lupo, 6 Osso di draugr" per la corazza da indossare. Quando l'incarico è pronto l'indicazione sparisce e resta "consegna alla bacheca del campo".
- Le indicazioni non sono scritte a mano: `DoveSiTrova` (`scripts/systems/dove_si_trova.gd`) le ricava da nodi di raccolta, bottino di nemici e contenitori e ricette, quindi restano giuste quando cambiano le tabelle. Mostra al massimo due fonti, la più sicura per prima; un boss conta solo per quello che lascia sempre (la chiave della cripta).
- `Incarichi.avanzamento()` ha il campo `dove` per ogni obiettivo. `DoveSiTrova.testo(id)` è pronto anche per il banco (ingrediente mancante), che resta lavoro dell'interfaccia.
- Nessun numero di gioco cambia: solo testi.

### Test eseguiti
- Test headless: incarichi 132 (16 nuovi: fonti di pelli, ossa, chiave, pietra con e senza piccone, oggetti creati al banco, ogni oggetto chiesto da un incarico ha la sua indicazione, testo a schermo che segue l'obiettivo), interfaccia 39, tutorial 29, spedizione 276, sistemi 206: tutti a 0 falliti.
- Schermate in gioco guardate in locale: riquadro dell'obiettivo su due righe e bacheca con la riga "Dove" sotto ogni obiettivo.
- Bot playtest non rilanciato: non cambiano combattimento, bottino, raccolta, ricette né numeri.

## [0.38.0] 2026-12-07 — Draugr arciere nella Gola

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Combattimento vario, primo passo (tappa scelta da Lorenzo il 7 dicembre): nella Gola di Frassino due dei nove nemici sono **draugr arcieri**, uno alla strettoia accanto a un draugr e uno nel fortino in fondo. Si fermano a 9 metri, prendono la mira per 0,9 secondi con un lampo arancione e scagliano una freccia dritta verso dove sei: un passo di lato o una rotolata la evita, chi resta fermo la prende. Hanno poca vita (quattro colpi con l'ascia di ferro) e inseguono piano: conviene raggiungerli per primi.
- `enemy.gd`: un nemico diventa tiratore con `gittata` > 0 e un `proiettile` (campi nuovi anche `velocita_proiettile` e `animazione_mira`); niente zona rossa a terra per chi tira. `scripts/enemies/freccia.gd` (classe `Freccia`): vola dritta, colpisce per distanza dal giocatore senza corpi fisici, sparisce a fine corsa. Nessuna luce o particella in più.
- Scena `scenes/enemies/draugr_arciere.tscn` con l'arco e la freccia del thread grafica (PR 75) e le animazioni di mira e tiro; numeri in `data/bilanciamento/personaggi.json` (vita 30, danno 10, preavviso 0,9 s, pausa 2,2 s), bottino in `data/bottino/nemici.json` (ossa, legno, ogni tanto una pozione).
- Nella Gola gli arcieri prendono il posto di due draugr minori: i nemici restano nove.

### Test eseguiti
- Nuovo `tests/test_arciere.tscn` (14 controlli, in CI): si ferma a tiro senza avvicinarsi, niente danno durante il preavviso, la freccia colpisce chi resta fermo e manca chi si sposta di lato, sparisce in entrambi i casi.
- Test headless: bilanciamento 259 (l'arciere rispetta la regola dei 3-5 colpi in valle e in Gola), gola 48, combattimento 56, tutti a 0 falliti.
- Schermata in gioco guardata in locale: arco in mano, freccia in volo.
- Bot playtest nella Gola, 180 s per stile, 3 semi: tutte le soglie rispettate. Con gli arcieri anche gli stili prudenti prendono qualche freccia (schiva da 0 a 11-29% di vita al minuto): il bot non schiva ancora le frecce, un giocatore sì.

Prima (0.37.0, Gola, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 2.89 s | 5 | 24.3 | 0 | 5.0 | n/d | 0 | 100.0% | 6 |
| schiva | 9 | 5.08 s | 0 | 0.0 | 0 | 4.7 | n/d | 0 | 100.0% | 2 |
| raccoglitore | 9 | 6.32 s | 1 | 3.7 | 0 | 25.3 | 21.2 s (pozione_cura) | 0 | 100.0% | 2 |
| esploratore | 19 | 12.15 s | 0 | 0.0 | 0 | 12.0 | 89.0 s (pozione_cura) | 0 | 100.0% | 4 |

Dopo (Gola, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 5.39 s | 12 | 54.0 | 1 | 10.3 | 9.1 s (pozione_cura) | 0 | 98.0% | 6 |
| schiva | 9 | 4.01 s | 6 | 22.0 | 0 | 5.3 | n/d | 0 | 100.0% | 1 |
| raccoglitore | 9 | 4.37 s | 6 | 22.0 | 0 | 24.0 | 17.1 s (pozione_cura) | 0 | 100.0% | 1 |
| esploratore | 15 | 4.68 s | 5 | 20.3 | 0 | 17.3 | 37.4 s (accetta_di_ferro) | 0 | 100.0% | 5 |

## [0.37.0] 2026-12-07 — Ricette aperte dagli incarichi

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Progressione guidata, passo 3 del piano: **le ricette si imparano consegnando gli incarichi della catena**. All'inizio il banco ha solo attrezzi, lingotto di ferro e pozione di cura. Legna e pietra per la fucina apre lo scudo di betulla; Pelli per l'inverno apre bende e corazza di pelle; Cosa dorme nel sarcofago apre l'elmo di ferro; Il richiamo del corno apre l'ascia di ferro; Il guardiano del tumulo apre le tre rune. Così il banco cresce un pezzo alla volta e ogni consegna dà un motivo per tornarci.
- Alla consegna, dopo "Incarico completato", compare il banner "Nuova ricetta al banco" con i nomi. Nella bacheca la riga della ricompensa elenca anche le ricette ("ricetta: Scudo di betulla").
- Dati: `"ricette": [id]` tra le ricompense in `data/incarichi/incarichi.json` e `required_flag = "ricetta:<id>"` nelle ricette. `Incarichi.insegna(ricetta)` e `Incarichi.ricette_da_imparare()` servono all'interfaccia per mostrare al banco le ricette ancora chiuse (non fatto qui).
- Salvataggi di prima: le ricette degli incarichi già consegnati si riaprono da sole al caricamento. Chi era a metà catena ritrova chiuse le ricette degli incarichi non ancora consegnati (cambio di comportamento, per questo MINOR).
- Bot playtest: dopo il tutorial segue la catena (quando un incarico è pronto torna alla bacheca e consegna), il "primo crafting" conta solo le ricette già aperte e c'è la colonna "Incarichi" (quelli consegnati). Soglia `attacco.tempo_per_uccisione` della valle: minimo da 1,5 a 1,0 s. I lupi cadono in 3 colpi (regola dei 3-5 colpi) e la mediana dello stesso seme oscillava già tra 1,5 e 2,1 s prima di questa modifica (4 partite su main), fino a 1,1 s in una partita dopo: il minimo di 1,5 era sul bordo, non è un effetto delle ricette.

### Test eseguiti
- Test headless: incarichi 116 (40 nuovi sulle ricette: ogni ricetta chiusa ha un incarico principale, nessun incarico chiede di creare una ricetta ancora chiusa, consegna vera, caricamento di un salvataggio vecchio), spedizione 275, tutorial 29, raccolta 154, bilanciamento 231, spedizione_valle 83, sistemi 206, abilita 48, gola 48, combattimento 56: tutti a 0 falliti.
- Bot playtest, 180 s per stile, 3 semi nella valle e 3 nella Gola: tutte le soglie rispettate con il nuovo minimo. In 3 minuti solo il raccoglitore consegna incarichi (1-2): gli altri stili non tagliano legna.

Prima (0.36.0, valle):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 16 | 2.13 s | 19 | 116.7 | 3 | 10.0 | 100.1 s (accetta_di_ferro) | 56.0% | 21 |
| schiva | 11 | 2.22 s | 1 | 5.0 | 0 | 9.3 | 31.3 s (bende) | 82.0% | 22 |
| raccoglitore | 9 | 2.52 s | 0 | 0.0 | 0 | 29.3 | 9.1 s (pozione_cura) | 86.0% | 22 |
| esploratore | 17 | 10.48 s | 1 | 3.3 | 0 | 20.0 | 27.3 s (elmo_di_ferro) | 81.0% | 15 |

Dopo (valle, seme 1):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 2.66 s | 7 | 38.3 | 1 | 8.3 | n/d | 0 | 90.0% | 36 |
| schiva | 11 | 5.8 s | 0 | 0.0 | 0 | 9.3 | n/d | 0 | 90.0% | 23 |
| raccoglitore | 10 | 3.24 s | 0 | 0.0 | 0 | 25.3 | 2.0 s (pozione_cura) | 1 | 84.0% | 24 |
| esploratore | 13 | 2.47 s | 0 | 0.0 | 0 | 12.7 | 17.2 s (lingotto_di_ferro) | 0 | 88.0% | 25 |

Dopo (Gola di Frassino, seme 0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Incarichi | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 2.89 s | 5 | 24.3 | 0 | 5.0 | n/d | 0 | 100.0% | 6 |
| schiva | 9 | 5.08 s | 0 | 0.0 | 0 | 4.7 | n/d | 0 | 100.0% | 2 |
| raccoglitore | 9 | 6.32 s | 1 | 3.7 | 0 | 25.3 | 21.2 s (pozione_cura) | 0 | 100.0% | 2 |
| esploratore | 19 | 12.15 s | 0 | 0.0 | 0 | 12.0 | 89.0 s (pozione_cura) | 0 | 100.0% | 4 |

## [0.36.1] 2026-12-07 — Modelli per arcieri, scudi e ascia a due mani

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica (solo asset, per la tappa "Combattimento vario"): in `assets/models/armi/` arrivano **arco**, **freccia** e **ascia danese a due mani**, modelli nostri scritti in `tools/crea_armi.gd` (nei pacchetti consentiti non c'erano): 220, 32 e 196 triangoli, una superficie e un materiale condiviso a colori nei vertici, quindi una chiamata di disegno ciascuno. C'è anche `scudo.tscn`, lo scudo di legno girato per le pose di guardia (quello montato nei personaggi in `Idle_Shield_Loop` sta piatto come un vassoio).
- Animazioni: la libreria comune passa da 36 a 40. Le librerie Quaternius non hanno animazioni d'arco: l'arciere usa mira e tiro della pistola (`Pistol_Aim_Neutral`, `Pistol_Shoot`, più `Spell_Simple_Shoot`) con l'arco nella mano sinistra, che dall'alto si leggono come un tiro con l'arco; per l'ascia a due mani c'è anche `TreeChopping_Loop`. `tools/crea_personaggi.gd` ha l'opzione `--solo-animazioni` per rifare solo la libreria (le 36 di prima restano identiche).
- Correzione: `arma_destra` / `arma_sinistra` dei nemici si agganciavano a ossa che il nostro scheletro non ha (`handslot.r/l`) e non apparivano; ora vanno su `hand_r` / `hand_l`. Nessuna scena li usava ancora.
- Come usarli (README, "Personaggi e modelli"): draugr arciere = `draugr_minore.scn` con `nascondi` sulla spada e `arma_sinistra = arco.tscn`; draugr con scudo = `draugr.scn` con `nascondi` sullo scudo montato e `arma_sinistra = scudo.tscn`.

### Test eseguiti
- Tutti i test headless di `tests/`: verdi.
- Confronto della libreria di animazioni prima/dopo: 36 animazioni uguali (durata, tracce, ciclo), 4 nuove.
- Foto da quattro lati e dall'alto di arciere, draugr con scudo e ascia nelle pose di mira, tiro, cammino, guardia e attacco pesante (renderer Compatibility).
- Bot playtest non necessario: nessun nemico, numero o zona cambiati.

## [0.36.0] 2026-12-07 — Catena di incarichi sempre a schermo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Progressione guidata (piano approvato da Lorenzo il 7 dicembre: catena principale e ricette a sblocco, niente livelli). Finito il tutorial, il riquadro in alto a sinistra non sparisce più: mostra **cosa fare adesso**, cioè l'obiettivo dell'incarico in corso con il conteggio ("Pelli per l'inverno: Porta Pelle di lupo 2/4") oppure "consegna alla bacheca del campo" quando è pronto.
- **Catena principale**: sei incarichi in fila, uno alla volta, che si prendono da soli. Legna e pietra per la fucina (prima chiedeva 4 ferro grezzo, che con i primi attrezzi non si scava: ora 6 legno e 4 pietra), Pelli per l'inverno (i lupi), **La prima corazza** (nuovo: creare e indossare la corazza di pelle), Cosa dorme nel sarcofago, Il richiamo del corno, Il Guardiano del tumulo. Consegnato uno, un banner mostra il premio e il successivo è già l'obiettivo a schermo.
- Gli incarichi della catena non contano nel limite dei tre attivi e non si possono lasciare; "Il forziere dello jarl" resta secondario, da prendere alla bacheca.
- Premi rivisti: Pelli per l'inverno dà 2 bende (prima 2 pozioni), La prima corazza dà 2 pozioni di cura.
- Codice: `"principale": true` e obiettivo `"indossa"` in `data/incarichi/incarichi.json` (l'ordine del file è l'ordine della catena), `Incarichi.seguito()`, `testo_seguito()`, `principale()`, `prossimo_principale()`; usa `Interfaccia.mostra_obiettivo` e `Interfaccia.avviso`, nessun elemento grafico nuovo. `docs/spedizione.md` aggiornato.

### Test eseguiti
- 11 test headless verdi; `test_incarichi` (76 controlli) copre i testi a schermo, la catena che avanza da sola, l'obiettivo "indossa", il limite che vale solo per i secondari e il riquadro lasciato al tutorial.
- Riquadro e banner controllati in tre schermate in locale.
- Bot playtest 180 s nella valle (semi 0 e 1) e nella Gola (seme 0): soglie rispettate, numeri di combattimento e raccolta nel margine di prima. Il bot non segue ancora la catena (non consegna incarichi): lo farà con il prossimo passo, per misurare quanto dura ogni incarico.

## [0.35.0] 2026-12-07 — Rocce di pietra nuove e attrezzi da costruire

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: le rocce di pietra da minare (nodo "Roccia", valle e Gola) usano il nuovo modello originale `roccia_scavo` (PR 72, 1.399 triangoli, una superficie): un masso grigio con scheggiature, crepe e licheni. Misura in stile Frostborn, più basso del giocatore e visto intero dall'alto (lato lungo 2,5 m, alto circa 1,1 m); tinta e neve proprie perché la texture è più chiara di quelle Quaternius.
- Gameplay: **si parte senza attrezzi**. Prima accetta e piccone arrivavano gratis (livello 1 di base), quindi si abbatteva e si minava senza averli mai costruiti. Ora a mani nude si raccolgono solo le erbe; colpendo un albero o una roccia compare "Serve: Accetta di ferro" / "Serve: Piccone di ferro".
- Nuova scala degli attrezzi (scelta di Lorenzo): **di ferro** (2 ferro grezzo, 2 legno: abeti, rocce, rame), **temprati** (6 rame, 1 lingotto, 3 legno: vene di ferro, abete antico), **runici** (3 lingotti, 6 pietra, 1 frammento runico, 4 legno: vena stellare). Al posto di pietra/rame/ferro; gli oggetti di rame sono diventati i temprati e quelli di ferro i runici.
- Nuova partita: nello zaino anche 4 ferro grezzo e 4 legno, i materiali della prima accetta e del primo piccone. Il tutorial ha un passo in più, "Al banco da lavoro crea l'accetta e il piccone di ferro" (evento `attrezzo_creato`), prima della raccolta. Senza accetta o piccone il banco si apre sulla scheda Attrezzi.
- Salvataggi vecchi: chi non aveva ancora migliorato un attrezzo resta senza e deve costruirlo (ferro e legno si trovano in casse e draugr); chi aveva quelli di rame ha ora quelli temprati.
- Bot playtest: crea accetta e piccone di ferro all'inizio, come il tutorial; nella Gola arriva anche con gli attrezzi temprati.
- Versione MINOR: cambia una meccanica (attrezzi da costruire).

### Test eseguiti
- 12 test headless di `tests/` verdi (`test_raccolta` e `test_tutorial` aggiornati: niente attrezzi all'inizio, ricette di partenza, passo degli attrezzi).
- `tests/misura_prestazioni.tscn`: Alta 209 draw / 219,7k triangoli (prima 209 / 218,6k), Media 78 / 69,2k (79 / 69,2k), Bassa 72 / 64,5k (uguale). Budget superati: 0.
- Bot playtest 180 s, prima → dopo. Valle: attacco 12 → 11 uccisioni, 1 → 1 morti; schiva 0 → 0 morti; raccoglitore 21,0 → 20,7 risorse/min; esploratore 21,3 → 21,3 risorse/min. Gola: raccoglitore 13,7 → 27,3 risorse/min (ora spacca le vene di ferro col piccone temprato, soglia massima 30), morti 0 per tutti gli stili. Soglie tutte rispettate.
- Foto in gioco (Media e Alta): roccia prima/dopo, colpo senza e con piccone, banco sugli attrezzi.

## [0.34.1] 2026-12-07 — Abeti nostri al posto dei pini, alberi più piccoli

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: i cinque pini Quaternius sono sostituiti da **cinque varianti del nostro abete a fronde** (modello originale della PR 70): giovane 3,3 m, rado 4,4 m, piegato dal vento 4,6 m, medio 4,8 m, folto 5,4 m. Le crea `tools/abete/varianti_abete.py` dal modello sorgente (`tools/abete/sorgente/`, fuori dal gioco): fronde tolte o raddoppiate, rami secchi tolti, tronco piegato, proporzioni più tozze. Condividono le due texture dell'originale.
- Alberi più piccoli, come in Frostborn: prima i pini erano alti 7-10 m e gli alberi spogli fino a 11 m, e dalla telecamera dall'alto se ne vedeva solo un pezzo; ora 3,3-5,4 m e gli spogli riportati a 4,6 m, così si vedono interi e coprono meno il giocatore.
- Nodi di raccolta: "Pino" → "Abete" (abete medio, 4,8 m) e "Pino antico" → "Abete antico" (abete folto, 6,5 m). Chiavi, rese, colpi e raggio di interazione invariati, tranne il raggio dell'abete antico (1,1 × scala 1,2 invece di 1,45).
- Valle e Gola: stesse posizioni e ostacoli degli alberi di prima. Neve sulle fronde un po' più leggera (0,4) perché sugli alberi piccoli copriva tutto il verde.
- Tolti i file dei pini Quaternius (1,6 MB di sorgenti); CREDITS aggiornato.
- Versione PATCH: decorazione e modelli, nessuna meccanica nuova.

### Test eseguiti
- `tests/misura_prestazioni.tscn`: Alta 220 → 209 draw call, 286,4k → 218,6k triangoli; Media 79 → 79 / 72,8k → 69,2k; Bassa 72 → 71 / 65,8k → 64,5k. Budget superati: 0.
- Gli 11 test headless di `tests/` verdi.
- Bot playtest 180 s, valle e `--zona=gola_di_frassino`, prima e dopo: soglie tutte rispettate. "Zona vista" dell'esploratore oscilla (71-90% sul branch, 86-95% su main con ripetizioni): rumore del bot, posizioni e ostacoli sono identici.
- Foto prima/dopo in gioco con grafica Media e Alta (nodi di raccolta, abete antico, bosco a ovest, accampamento).

## [0.34.0] 2026-12-06 — "Ora puoi creare" al ritorno

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Ciclo di gioco: tornando all'accampamento, dopo il banner del bottino ne arriva un secondo, **"Ora puoi creare"**, con le ricette diventate possibili grazie a quello che si è portato a casa (al massimo tre nomi, poi "e altre N") e l'invito ad andare al banco da lavoro. Si annunciano solo le ricette che alla partenza non erano possibili, contando zaino e magazzino insieme.
- Codice: `Spedizione.ricette_possibili()`, campo `ricette_nuove` nel riepilogo del segnale `rientrata` (`docs/spedizione.md`). Se la partita viene caricata a metà spedizione non si annuncia niente. Nessun elemento grafico nuovo: usa il banner che c'era già.

### Test eseguiti
- 11 test headless verdi; `test_spedizione` (269 controlli) copre la ricetta nuova, quella già possibile alla partenza e la partita caricata a metà.
- Banner controllato in una schermata in locale ("Bende, Corazza di pelle · vai al banco da lavoro").
- Bot playtest 180 s, seme 0, valle e Gola: soglie rispettate. I numeri di gioco non cambiano (nessun dato toccato); nella valle il bot ha ricevuto l'annuncio 7 volte in 12 minuti simulati.

## [0.33.0] 2026-12-06 — Lupi

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Nemici: arrivano i **lupi**, il primo nemico veloce. Un branco di tre a sud-est della Valle innevata: poca vita (26, tre colpi con l'ascia del viandante), stesso danno del draugr minore (10), ma corrono quasi quanto il giocatore, avvisano per mezzo secondo e mordono ogni 1,3 s. Il modello è un segnaposto (il draugr minore rimpicciolito e scuro): quello vero arriva con la grafica.
- Bottino: i lupi lasciano la **pelle di lupo** (65%), che finora usciva solo da casse e segreti. Bende, corazza di pelle e l'incarico "Pelli per l'inverno" di Sigrun ora si fanno andando a caccia.
- Economia: lo scambio di Hjalda era un resto della prima demo (3 pelli per un'ascia runica, l'arma migliore, quante volte si voleva). Ora chiede 5 pelli e dà, una volta sola, un'**ascia di ferro**: l'arma giusta per la Gola di Frassino.
- Codice: `scenes/enemies/lupo.tscn`, voce `lupo` in `data/bilanciamento/personaggi.json` e `data/bottino/nemici.json`; `docs/bilanciamento.md` aggiornato.

### Test eseguiti
- 11 test headless verdi; `test_bilanciamento` (221 controlli) applica al lupo le regole della curva (colpi per ucciderlo, errori concessi, preavviso, fuga a piedi) e ha chiesto di alzare vita, danno e preavviso rispetto alla prima stesura. `test_sistemi` copre il nuovo scambio.
- Schermata del branco controllata in locale; la prova del browser dei sistemi usa il nuovo scambio.
- Bot playtest 180 s nella valle, semi 0-2, prima (0.32.0) e dopo, soglie rispettate in tutte le corse. La Gola non cambia.

| Stile | Prima: uccisioni / tempo per uccisione / danni al minuto / morti | Dopo |
|---|---|---|
| attacco | 8-14 / 2,33-2,51 s / 68-110% / 1-3 | 11 / 2,12-2,55 s / 43-55% / 1 |
| schiva | 8 / 3,31-4,81 s / 0% / 0 | 11 / 2,47-8,29 s / 0-8% / 0 |
| raccoglitore | 6-8 / 3,69-8,19 s / 0-8% / 0 | 9-10 / 3,05-6,58 s / 0% / 0 |
| esploratore | 8-11 / 3,83-8,76 s / 0% / 0 | 12-14 / 6,58-20,26 s / 0-8% / 0 |

Con le pelli la prima ricetta alla portata di chi combatte diventa spesso la corazza di pelle (dopo circa un minuto di gioco simulato). Chi attacca a raffica ha subito meno in queste tre corse: non ho isolato la causa, può essere il percorso diverso o il margine tra le corse.

## [0.32.1] 2026-12-06 — Tasto dell'Urlo di guerra nell'HUD

**Autore**: Claude (thread interfaccia)

### Cosa è cambiato
- Interfaccia: l'Urlo di guerra ha il suo tasto rotondo nell'HUD con l'icona del corno, a sinistra della
  schivata, nello stesso stile della Carica con lo scudo: compare quando l'abilità è disponibile, spicchio
  scuro durante la ricarica, piccolo balzo quando torna pronta. Il pulsante provvisorio PulsanteAbilita2 di
  ComandiCombattimento lascia il posto a questo.
- I tasti abilità dell'HUD sono ora una lista (`TASTI_ABILITA` in hud.gd: azione, nodo, posizione): una terza
  abilità chiede solo una riga e un nodo. `Hud.ricarica_mostrata(azione)` dice cosa mostra lo spicchio (test).
- Nella build web il gioco segnala la posizione del tasto ("[ui] pos abilita_2").

### Test eseguiti
- `tests/test_abilita.tscn`: 48 controlli, 0 falliti (nuovi: il tasto dell'urlo compare nell'HUD, il provvisorio
  sparisce, lo spicchio mostra la ricarica).
- `tests/test_interfaccia.tscn` 39/0, `tests/test_tutorial.tscn` 26/0.
- Screenshot con xvfb a 1280x720 e 1600x720 con le due abilità pronte e in ricarica.

## [0.32.0] 2026-12-06 — Urlo di guerra

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Combattimento: seconda abilità attiva, l'**Urlo di guerra**. Stordisce per 2 secondi i nemici entro 6 metri (1 secondo i boss), non fa danno, si ricarica in 18 secondi. È l'abilità per uscire da un accerchiamento: ferma anche chi sta preparando un colpo.
- Progressione: l'urlo è il premio dell'esplorazione. Si sblocca trovando **tutti i segreti della Valle innevata** e non chiede equipaggiamento (la carica con lo scudo resta legata all'incarico del Guardiano e allo scudo).
- Comandi: secondo tasto abilità (azione `abilita_2`, tasto U sulla tastiera), provvisorio accanto alla schivata finché l'Hud non ha il suo; mostra lo spicchio della ricarica.
- Nemici: lo stordimento ha una durata propria (`Enemy.stordisci(secondi, secondi_boss)`), poi vale la solita resistenza allo stordimento, così non si può tenere fermo un nemico a oltranza.
- Codice: sblocco `{"segreti_zona": "<zona>"}` in `data/abilita/abilita.json` (`Abilita.sbloccata` guarda `Mondo.segreti`), `docs/sistemi.md` e `docs/bilanciamento.md` aggiornati. Nessuna draw call in più: l'effetto usa lo sbuffo e il testo che c'erano già.

### Test eseguiti
- 11 test headless verdi; `test_abilita` (46 controlli) copre numeri, sblocco con i segreti, tasto in vista, stordimento senza danno, durata e nemici fuori raggio.
- Schermata con i due tasti abilità controllata in locale (nessuna sovrapposizione con l'Hud); la prova del browser della Gola aspetta anche il tasto dell'urlo.
- Bot playtest 180 s, semi 0-2, prima (0.31.0) e dopo, soglie rispettate in tutte le corse. Nella valle il bot non ha l'urlo (non trova tutti i segreti): le differenze sono il margine tra una corsa e l'altra. Nella Gola arriva con l'urlo e lo usa 13-14 volte in quattro stili (di solito su 1-2 nemici).

Gola di Frassino, stile attacco (tempo per uccisione / danni al minuto / morti):

| Seme | Prima | Dopo |
|---|---|---|
| 0 | 1,9 s / 18,7% / 0 | 3,2 s / 22,3% / 0 |
| 1 | 2,85 s / 24,3% / 0 | 2,05 s / 26,3% / 0 |
| 2 | 3,44 s / 95,0% / 2 | 2,82 s / 15,0% / 0 |

Gola, stile schiva: prima 4,07-4,16 s e 0-3,7%; dopo 4,47-5,05 s e 0%. Valle, stile attacco: prima 1,57-2,36 s, 90-105%, 2-3 morti; dopo 2,33-2,51 s, 68-110%, 1-3 morti. Valle, stile schiva: prima 3,92-4,8 s e 0-10%; dopo 3,31-4,81 s e 0%.

## [0.31.1] 2026-12-06 — Correzione: errore del motore nella prova "raccolta"

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Correzione: dalla 0.30.2 la prova nel browser "raccolta" falliva per un errore del motore (`Condition "slot >= slot_max" ... get_instance (object.h:912)`), solo nella build web. La nebbiolina non si collega più al segnale `cambiate` di Impostazioni: controlla il preset due volte al secondo. Non è più segnata `qualita_ignora`: QualitaGrafica la tratta come le altre MultiMesh senza ombre.
- Per prudenza anche le impronte: la creazione rinviata in `Personaggio._ready` usa la funzione statica `Impronte.della_scena` invece di una funzione anonima che teneva il personaggio.

### Test eseguiti
- 11 test headless verdi.
- Impronte e nebbiolina provate di nuovo in locale (foto).
- Prova nel browser "raccolta" in CI sul branch (`[prova-browser]`).

## [0.31.0] 2026-12-06 — Rune

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Progressione: le prime tre **rune**. Si creano al banco, nella nuova scheda "Rune", con i frammenti runici (che finora non servivano a niente) e si portano nello slot dell'amuleto, una alla volta: **Runa del ferro** (attacco +3), **Runa della quercia** (difesa +8), **Runa del corvo** (colpi critici +10%). Sono una scelta di stile, non un'arma in più.
- Bottino: l'**Amuleto del corvo**, che si trova nei forzieri, ora dà colpi critici +6% (prima non faceva niente).
- Economia: i frammenti escono soprattutto nella Gola di Frassino (2-5 a giro contro 0-3 nella valle): la prima runa è il premio del primo giro nella zona arancione. Chi cade lì perde anche la runa.
- Zaino: la scheda dell'oggetto mostra "Critico +N%".
- Codice: `ItemData.critico_bonus`, `Bilanciamento.critico_equip()` (al massimo +30% in tutto). Incastonare le rune nei singoli pezzi arriverà con una schermata dedicata; `docs/sistemi.md` e `docs/bilanciamento.md` aggiornati.

### Test eseguiti
- 11 test headless verdi; `test_bilanciamento` controlla che ogni runa dia un bonus piccolo, che se ne porti una alla volta e che il frammento runico abbia fonti e usi.
- Schermata del banco con la scheda "Rune" controllata in locale e nella prova del browser.
- Bot playtest 180 s, prima (0.30.0) e dopo. Il bot non crea né indossa rune, quindi i numeri del combattimento non cambiano: le differenze sono il margine tra una corsa e l'altra. Soglie rispettate in tutte e due le zone.

| Valle | Uccisioni | Tempo per uccisione | Colpi subiti | Morti |
|---|---|---|---|---|
| attacco | 8 → 8 | 2,17 → 3,89 s | 7 → 8 | 1 → 1 |
| schiva | 8 → 8 | 4,93 → 7,09 s | 0 → 0 | 0 → 0 |
| raccoglitore | 7 → 6 | 3,26 → 3,29 s | 0 → 0 | 0 → 0 |
| esploratore | 10 → 10 | 2,74 → 9,82 s | 0 → 0 | 0 → 0 |

| Gola | Uccisioni | Tempo per uccisione | Colpi subiti | Morti |
|---|---|---|---|---|
| attacco | 9 → 9 | 2,06 → 2,16 s | 3 → 5 | 0 → 0 |
| schiva | 9 → 9 | 5,03 → 8,33 s | 0 → 0 | 0 → 0 |
| raccoglitore | 9 → 9 | 6,6 → 17,18 s | 0 → 1 | 0 → 0 |
| esploratore | 12 → 10 | 7,7 → 5,13 s | 0 → 0 | 0 → 0 |

## [0.30.2] 2026-12-06 — Nebbiolina a terra

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: **nebbiolina a terra**, banchi bassi e sfilacciati che scorrono col vento sui laghi ghiacciati, lungo le loro rive e nelle conche più profonde della zona (`scripts/effetti/nebbiolina.gd`, `assets/shaders/nebbiolina.gdshader`). Le conche si trovano da sole dal terreno (fondo almeno 25 cm sotto i dintorni, lontano dai pendii dei bordi), quindi valgono anche nella Gola di Frassino.
- Solo con grafica **Media e Alta**: su Bassa resta spenta, e si accende o spegne al cambio di preset.
- Prestazioni: una MultiMesh per zona (una draw call), al massimo 11 quad. Il disegno del banco legge due volte la texture del rumore del terreno che è già in memoria: nessuna texture nuova, niente luce né ombre.
- `valle.gd`: una riga crea la nebbiolina dopo il terreno.

### Test eseguiti
- 10 test headless verdi.
- Misure (`tests/misura_prestazioni.tscn`): Alta 221, Media 81, Bassa 73 draw call 3D, interfaccia 47; budget superati 0.
- Foto su Media e Alta al lago, nelle conche e nella Gola di Frassino.

## [0.30.1] 2026-12-06 — Tasto dell'abilità nell'HUD

**Autore**: Claude (thread interfaccia)

### Cosa è cambiato
- Interfaccia: la "Carica con lo scudo" ha il suo tasto rotondo nell'HUD, nello stesso stile di attacco e
  schivata, con l'icona dello scudo, a ventaglio tra pozione e schivata. Compare solo quando l'abilità è
  sbloccata e si indossa uno scudo (`Abilita.disponibile`), mentre si ricarica ha lo spicchio scuro
  (`Abilita.ricarica`) e quando torna pronta fa un piccolo balzo.
- Il tasto si aggiorna subito allo sblocco e al cambio di equipaggiamento, così il pulsante provvisorio di
  ComandiCombattimento non compare più nemmeno per un attimo (lascia il posto a quello dell'HUD).
- Nella build web il gioco segnala la posizione del tasto ("[ui] pos abilita") per le prove nel browser.

### Test eseguiti
- `tests/test_abilita.tscn`: 28 controlli, 0 falliti (nuovi: il tasto dell'HUD compare, il provvisorio sparisce,
  lo spicchio mostra la ricarica, togliendo lo scudo sparisce).
- `tests/test_interfaccia.tscn` 39/0, `tests/test_sistemi.tscn` 166/0, `tests/test_tutorial.tscn` senza errori.
- Screenshot con xvfb (1280x720) con l'abilità sbloccata e lo scudo indossato, pronta e in ricarica.

## [0.30.0] 2026-12-06 — Prima abilità: Carica con lo scudo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Combattimento: la prima **abilità attiva**, la **Carica con lo scudo**. Uno scatto di 5 metri verso il nemico vicino: chi è sulla strada prende il danno dell'arma x1,5 e, se stava caricando un colpo, viene fermato. Ricarica 8 secondi. Non protegge: la schivata difende, la carica attacca.
- Progressione: l'abilità si sblocca finendo l'incarico "Il guardiano del tumulo" (banner "Nuova abilità") e serve uno scudo indossato: è l'abilità dello stile ascia e scudo. Niente livelli: la forza viene da equipaggiamento e abilità (`docs/design.md`).
- Comandi: tasto nuovo tra pozione e schivata, con lo spicchio della ricarica; compare solo quando l'abilità è sbloccata e lo scudo è indossato (tasto L sulla tastiera). È provvisorio come gli altri di `ComandiCombattimento`: lascia il posto a un tasto dell'Hud con l'azione `abilita_1`.
- Codice: autoload `Abilita` (`scripts/systems/abilita.gd`) e `data/abilita/abilita.json`; `docs/sistemi.md` spiega come aggiungerne un'altra.
- Bot playtest: usa ogni abilità pronta quando il nemico è a portata; nella Gola arriva con l'incarico fatto. Soglie della Gola: danni minimi di chi attacca a raffica 10% al minuto come nella valle (era 15%, scelto su quattro corse; con nove nemici in tre minuti il valore va dal 13 al 55%), tempo per uccisione di chi schiva fino a 18 s (era 14: i nemici hanno vita x1,6 e il conto comprende il tempo passato a rotolare).
- Prestazioni: nessuna draw call in più finché il tasto non è in vista, poi una.

### Test eseguiti
- 11 test headless verdi, con il nuovo `tests/test_abilita.tscn` (27 controlli: dati, sblocco, scudo richiesto, scatto, danno una volta sola, ricarica, carica nemica fermata, tasto).
- Prova nel browser `demo_gola_test.mjs`: nella Gola con incarico fatto e scudo il tasto si deve vedere.
- Bot playtest 180 s nella valle, prima e dopo (lì l'abilità non è ancora sbloccata: le differenze sono il margine tra una corsa e l'altra), soglie rispettate:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Morti |
|---|---|---|---|---|
| attacco | 8 → 8 | 2,16 → 2,17 s | 8 → 7 | 1 → 1 |
| schiva | 8 → 8 | 5,33 → 4,93 s | 0 → 0 | 0 → 0 |
| raccoglitore | 6 → 7 | 5,85 → 3,26 s | 0 → 0 | 0 → 0 |
| esploratore | 13 → 10 | 10,84 → 2,74 s | 0 → 0 | 0 → 0 |

- Bot playtest 180 s nella Gola, prima (0.29.2) e dopo, semi 0 / 3; dopo anche semi 1 e 2, tutti verdi con `--severo`:

| Stile | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti |
|---|---|---|---|---|
| attacco | 2,74 / 5,1 → 2,06 / 3,29 s | 6 / 10 → 3 / 7 | 26,0 / 48,7 → 13,0 / 29,7 | 0 / 1 → 0 / 0 |
| schiva | 9,8 / 11,11 → 5,03 / 7,29 s | 0 / 1 → 0 / 0 | 0,0 / 5,7 → 0,0 / 0,0 | 0 / 0 → 0 / 0 |
| raccoglitore | 12,41 / 13,51 → 6,6 / 8,08 s | 0 / 0 → 0 / 0 | 0,0 → 0,0 | 0 / 0 → 0 / 0 |
| esploratore | 19,02 / 12,6 → 7,7 / 5,28 s | 0 / 0 → 0 / 0 | 0,0 → 0,0 | 0 / 0 → 0 / 0 |

## [0.29.3] 2026-12-06 — Impronte nella neve

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: giocatore e nemici lasciano **impronte di stivale nella neve** (una ogni 0,62 m, alternando i piedi), inclinate come il pendio, che sbiadiscono e spariscono dopo 7 s (`scripts/effetti/impronte.gd`, `assets/shaders/impronta.gdshader`). Valgono in ogni zona con terreno (valle e Gola di Frassino).
- Una sola MultiMesh per zona (una draw call quando ce ne sono a schermo), con un anello di posti riusati dal più vecchio: 128 su Alta, meno su Media e Bassa (la "densità" del preset). I passi oltre 28 m dal giocatore non lasciano impronte.
- L'impronta scurisce il suolo con alfa premoltiplicato (forma calcolata dagli UV, senza texture), quindi eredita luce, ombre fisse e color grading. `blend_mul` sarebbe stato più semplice ma nel renderer Compatibility con il bagliore acceso (Alta) disegna rettangoli neri.
- La MultiMesh nasce con i personaggi: lo shader si prepara all'ingresso della zona, non al primo passo.

### Test eseguiti
- 10 test headless verdi.
- Misure (`tests/misura_prestazioni.tscn`): Alta 221, Media 79, Bassa 72 draw call 3D, interfaccia 46; budget superati 0.
- Bot playtest 180 s, prima (main 0.29.1) e dopo, soglie rispettate:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Morti | Risorse/min | Incastrato |
|---|---|---|---|---|---|---|
| attacco | 10 → 8 | 2,63 → 2,17 s | 19 → 6 | 3 → 0 | 6,7 → 11,0 | 28 → 35 |
| schiva | 8 → 8 | 4,27 → 4,84 s | 0 → 0 | 0 → 0 | 7,3 → 6,7 | 21 → 26 |
| raccoglitore | 6 → 6 | 5,8 → 2,97 s | 0 → 0 | 0 → 0 | 24,3 → 23,0 | 24 → 28 |
| esploratore | 9 → 12 | 2,91 → 2,96 s | 0 → 1 | 0 → 0 | 16,7 → 21,7 | 28 → 21 |

  Le impronte non toccano il gioco: le differenze sono la variabilità normale del bot.
- Foto su Media e Alta di un giro del giocatore: impronte nella direzione di marcia, nessun rettangolo nero.

## [0.29.2] 2026-12-06 — Il bot gioca anche la Gola di Frassino

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Bot playtest: con `--zona=gola_di_frassino` il bot gioca la seconda zona. Ci arriva col corredo di ferro della valle (`tools/bot_playtest/soglie.json`, `zone`: ascia di ferro, elmo, scudo di betulla, corazza di pelle, tre pozioni) e la zona ha le sue soglie. Corno e caduta, che nel gioco riportano alla scena dell'accampamento, per il bot ripartono dal punto d'arrivo. La CI lo fa girare dopo la valle.
- Bilanciamento: i numeri della Gola sono confermati dal bot e restano quelli della 0.29.0 (tabella sotto). `docs/bilanciamento.md` aggiornato.
- Interfaccia: il suggerimento "Muoviti con il joystick" non compare più a chi ha finito o saltato il tutorial (lo si vedeva arrivando nella Gola).
- Bot: la "zona vista" non supera più il 100%.

### Test eseguiti
- Test headless di interfaccia, tutorial e Gola verdi (gli altri non sono toccati).
- Bot playtest 180 s nella valle, soglie rispettate (nessun numero della valle cambia: prima e dopo coincidono con la 0.29.0).
- Bot playtest 180 s nella Gola, quattro semi (0, 1, 2, 3), soglie rispettate con `--severo`. Seme 0 e seme 3:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse/min | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|
| attacco | 9 / 9 | 2,74 / 5,1 s | 6 / 10 | 26,0 / 48,7 | 0 / 1 | 6,0 / 10,3 | 98% | 7 / 7 |
| schiva | 9 / 9 | 9,8 / 11,11 s | 0 / 1 | 0,0 / 5,7 | 0 / 0 | 4,3 / 5,7 | 100 / 98% | 2 / 3 |
| raccoglitore | 9 / 9 | 12,41 / 13,51 s | 0 / 0 | 0,0 / 0,0 | 0 / 0 | 13,0 / 13,7 | 100% | 3 / 1 |
| esploratore | 13 / 11 | 19,02 / 12,6 s | 0 / 0 | 0,0 / 0,0 | 0 / 0 | 11,0 / 11,0 | 100% | 1 / 3 |

## [0.29.1] 2026-12-06 — Color grading delle zone

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: **color grading** con una tabella colori 3D (`assets/textures/lut_valle.png`, 32x32x32, 14 KB) nell'`adjustment_color_correction` dell'Environment della valle e della Gola di Frassino. Ombre e toni bassi verso il blu-verde freddo; fuoco, legno, pelle, lanterne e oro più saturi e appena ambrati, così spiccano sulla neve, che resta bianco-azzurra. Il ciano degli aloni spettrali resta acceso (i draugr si riconoscono), il resto è un filo meno saturo per un'atmosfera più cupa.
- La tabella si rigenera con `python3 tools/genera_lut.py` (`--neutra` scrive quella identità per confrontare). Importata come Texture3D senza perdita (32 fette orizzontali).
- Prestazioni: nessuna draw call in più. La correzione avviene nel passaggio finale che c'era già (tonemap + regolazioni): una lettura di texture per pixel.

### Test eseguiti
- 9 test headless verdi.
- Misure (`tests/misura_prestazioni.tscn`): Alta 220, Media 79, Bassa 72 draw call 3D, interfaccia 46; budget superati 0.
- Foto prima/dopo con Media e Alta all'accampamento, nel bosco e vicino ai draugr; con la tabella neutra l'immagine resta uguale (orientamento della tabella corretto).

## [0.29.0] 2026-12-06 — Gola di Frassino: la seconda zona e il viaggio

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Mondo: la **Gola di Frassino** si può giocare. È la prima zona arancione: nemici più duri (vita x1,6, danno x1,5) e chi cade perde davvero lo zaino, tranne i posti sicuri. Una gola stretta tra le rocce con tre gruppi di draugr, cinque contenitori fino al forziere dello jarl nel fortino in fondo, quattro vene di ferro, due pietre del corno e due segreti. Si apre finendo l'incarico di Hjalda "Il guardiano del tumulo".
- Viaggio: dalla **mappa del mondo** all'accampamento si parte per la Gola; la zona è una scena a sé (`scenes/zone/gola_di_frassino.tscn`) e zaino, equipaggiamento, magazzino e incarichi seguono il giocatore. Si torna col corno a una delle due pietre, oppure, dopo una caduta, ci si risveglia all'accampamento. Si viaggia solo dal campo: in spedizione il pulsante della mappa dice "Prima torna al campo".
- Codice: `SpedizioneZona.ha_campo` (false per le zone lontane), `Mondo.casa()`, `lontana()`, `puo_viaggiare()`, `torna_a_casa()`; la Gola usa lo stesso generatore della valle con i suoi parametri. Come aggiungere una zona: `docs/spedizione.md`.
- Prova: `?scena=demo_gola` nella build web apre la Gola già sbloccata.
- Prestazioni: la Gola è più leggera della valle (Alta 154, Media 60, Bassa 54 draw call 3D; la valle 219, 79, 72). Nessuna luce o effetto nuovo.

### Test eseguiti
- 10 test headless verdi, con il nuovo `tests/test_gola.tscn` (48 controlli: arrivo in spedizione, rischio dei nemici, punti raggiungibili, segreti, ritorno col corno e dopo la caduta, regole del viaggio).
- Andata e ritorno provati in locale con `scenes/demo/demo_gola.tscn`; prova nel browser `tools/demo_gola_test.mjs` in CI.
- Misure (`tests/misura_prestazioni.tscn`) sulla scena della Gola: budget superati 0.
- Bot playtest 180 s, prima (main 0.27.2) e dopo, soglie rispettate. Il bot gioca solo la valle, che qui non cambia: le differenze sono il suo normale margine tra una corsa e l'altra.

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Morti | Risorse/min | Incastrato |
|---|---|---|---|---|---|---|
| attacco | 8 → 8 | 1,91 → 2,17 s | 14 → 7 | 2 → 1 | 9,0 → 9,7 | 28 → 32 |
| schiva | 8 → 10 | 4,71 → 2,63 s | 0 → 1 | 0 → 0 | 7,3 → 10,0 | 26 → 21 |
| raccoglitore | 7 → 8 | 5,04 → 5,55 s | 1 → 0 | 0 → 0 | 21,7 → 26,0 | 22 → 19 |
| esploratore | 11 → 9 | 11,24 → 2,31 s | 1 → 0 | 0 → 0 | 17,0 → 16,3 | 22 → 30 |

## [0.28.0] 2026-12-06 — Zaino e menu in stile moderno

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- UI: tutte le schermate (zaino, banco, magazzino, bottino, incarichi, pausa, opzioni) passano allo stile "nordico moderno" dell'HUD: vetro scuro con angoli tondi e un filo d'oro sottile, niente più telai di ferro, borchie e nodi agli angoli. Le schede in alto hanno una riga d'oro sotto quella attiva; i pulsanti d'oro sono pieni e lisci. Stesse dimensioni e margini delle cornici di prima (`tools/genera_ui.py`, funzioni `*_moderno`), quindi il tema non cambia.
- Zaino: le caselle degli oggetti rari, epici e leggendari hanno una cornice e un velo del colore della rarità (anche nel magazzino e negli indossati). Sotto il titolo una barra mostra quanto è pieno lo zaino (rossa quando restano 2 posti). Nuovo pulsante "Ordina": prima l'equipaggiamento, poi consumabili e materiali, i più rari prima (`Inventory.ordina()`).
- Menu di pausa più compatto: con la voce "Mappa del mondo" non usciva più dallo schermo.

### Test eseguiti
- Tutti i test headless verdi; nuovi controlli in `test_sistemi` per `Inventory.ordina()`.
- Prova nel browser locale (`smoke_test.mjs`, telefono allungato): nessun errore. Foto controllate.
- Misura: interfaccia 45 draw call (budget 50/100).

## [0.27.2] 2026-12-06 — Colpi che si sentono

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: ogni colpo a segno su un nemico fa partire dal lato colpito un lampo e una raffica di **scintille** calde (`Effetti.scintille`), più grandi e numerose per i colpi forti. Non sono additive: sulla neve chiara una luce sommata non si vedrebbe.
- Combattimento: il colpo che abbatte un nemico ha un attimo di **rallentamento** in più (0,12 s), così l'uccisione pesa.
- Grafica: quando un draugr sprofonda nella neve, la sua **anima** se ne va in un fiotto del colore del suo alone (azzurro, verde per il Guardiano del tumulo) (`Effetti.anima_spettrale`).
- Correzione: tutti gli sbuffi usa e getta (colpi, raccolta, forzieri, bottino, sacco, segreti) partivano dall'origine della mappa e non dal punto giusto, quindi di fatto non si vedevano. Le CPUParticles3D emettono il primo fiotto con la trasformazione che hanno entrando nell'albero: ora la posizione si dà prima (`Effetti._accendi`).
- Prestazioni: nessuna draw call fissa in più; le particelle durano 0,12-1,4 s e solo dopo un colpo.

### Test eseguiti
- 9 test headless verdi.
- Misure (`tests/misura_prestazioni.tscn`): Alta 219, Media 79, Bassa 72 draw call 3D, interfaccia 46; budget superati 0.
- Bot playtest 180 s, prima (main 0.27.0) e dopo, soglie rispettate:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Morti | Risorse/min | Incastrato |
|---|---|---|---|---|---|---|
| attacco | 9 → 8 | 2,62 → 2,17 s | 15 → 7 | 2 → 1 | 12,7 → 10,7 | 27 → 32 |
| schiva | 8 → 8 | 3,4 → 3,49 s | 0 → 1 | 0 → 0 | 9,0 → 11,0 | 34 → 24 |
| raccoglitore | 7 → 7 | 5,09 → 4,99 s | 0 → 0 | 0 → 0 | 22,3 → 23,3 | 24 → 21 |
| esploratore | 12 → 10 | 3,47 → 7,08 s | 0 → 0 | 0 → 0 | 18,0 → 16,3 | 35 → 23 |

  Le differenze stanno nella variabilità normale del bot (non deterministico).
- Foto a scatti fissi del colpo e della morte di un draugr: scintille e sbuffo sul lato colpito, anima azzurra che sale.

## [0.27.1] 2026-12-06 — Il generatore della valle accetta altre zone

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Codice: `scripts/levels/valle.gd` non ha più la forma della Valle innevata scritta nelle costanti: dimensioni (`meta_valle`), laghi (`laghi`), seme del paesaggio (`seme`), raggio del punto d'arrivo (`raggio_campo`), accampamento sì o no (`con_accampamento`) e sentieri (`sentieri`) sono campi della scena. I valori predefiniti sono quelli di oggi, quindi la Valle innevata è identica (stessi 362 alberi, stesse draw call). Serve alla Gola di Frassino: sarà una scena con lo stesso script e numeri diversi, così ogni abbellimento del paesaggio vale per tutte le zone. Accordato con il thread grafica.
- Versione: PATCH, nessun cambiamento visibile.

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_spedizione` 254 controlli (6 nuovi: il generatore con i numeri di una gola stretta senza lago né accampamento), `test_spedizione_valle` 83, `test_bilanciamento` 173, `test_combattimento` 56, `test_incarichi` 61, `test_interfaccia` 31, `test_raccolta` 133, `test_sistemi` 164, `test_tutorial` 26, tutti ok.
- Misura delle draw call in locale, prima e dopo: Alta 220, Media 78-79, Bassa 72, triangoli identici (287,6k / 74k / 66,4k).
- Bot playtest (180 s per stile), prima (0.26.0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 1.65 s | 10 | 65.0 | 1 | 8.7 | 62.6 s (elmo_di_ferro) | 93.0% | 29 |
| schiva | 8 | 5.11 s | 0 | 0.0 | 0 | 9.3 | n/d | 99.0% | 25 |
| raccoglitore | 6 | 4.07 s | 1 | 3.3 | 0 | 22.7 | 2.0 s (pozione_cura) | 90.0% | 26 |
| esploratore | 10 | 3.07 s | 0 | 0.0 | 0 | 18.0 | 14.1 s (bende) | 85.0% | 36 |

- Dopo:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.0 s | 4 | 23.3 | 0 | 10.0 | 30.3 s (lingotto_di_ferro) | 90.0% | 36 |
| schiva | 8 | 5.89 s | 0 | 0.0 | 0 | 7.3 | n/d | 86.0% | 23 |
| raccoglitore | 8 | 3.99 s | 0 | 0.0 | 0 | 25.7 | 2.0 s (pozione_cura) | 77.0% | 15 |
| esploratore | 12 | 4.15 s | 0 | 0.0 | 0 | 26.0 | 31.3 s (lingotto_di_ferro) | 93.0% | 25 |

  Tutte le soglie rispettate; le differenze sono quelle solite tra un giro e l'altro.

## [0.27.0] 2026-12-06 — Mappa del mondo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- UI: nuova **mappa del mondo** a tutto schermo (`scripts/ui/schermata_mappa.gd`, nodo `SchermataMappa` dell'autoload Interfaccia, gruppo `ui_mondo` con `apri_mappa()`). Si apre toccando la minimappa o con "Mappa del mondo" nel menu di pausa; il gioco resta in pausa e il 3D dietro si spegne.
- Sulla pergamena ogni zona ha un segno colorato per rischio (verde, arancione, rossa; grigio con la chiave se è chiusa; l'elmo dove ti trovi) con il nome sotto. Le zone appena aperte pulsano con "Nuova!".
- Toccando una zona, la scheda a destra mostra rischio, se cadendo si perde lo zaino, descrizione, equipaggiamento consigliato, materiali (icone), segreti trovati e come aprirla. Il pulsante dice "Sei qui", "Chiusa", "In arrivo" (zona aperta ma non ancora costruita) o "Viaggia": il viaggio dura 1,6 s con una barra, poi parte la spedizione e si carica la scena della zona.
- Legge solo l'autoload `Mondo` (contratto in `docs/spedizione.md`).
- Grafica: la pergamena (`assets/ui/mappa_mondo.png`, 1280x720, importata con compressione con perdita: 116 KB) è disegnata da `tools/genera_mappa_mondo.py`: isola innevata con boschi di pini, catene di monti, il lago gelato della valle, coste e rosa dei venti, tutto procedurale e rigenerabile.

### Test eseguiti
- Tutti i test headless verdi; nuovi controlli in `test_interfaccia` (gruppo `ui_mondo`, pausa, un segno per zona fuori dalla scheda, zona chiusa non raggiungibile, chiusura che fa riprendere il gioco).
- Prova nel browser locale (`smoke_test.mjs`, telefono allungato): nuovo passo che apre la mappa dal menu di pausa e la chiude; nessun errore. Foto controllate.

## [0.26.0] 2026-12-06 — Le zone del mondo: dati, sblocchi e schede per la mappa

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: primo passo della mappa del mondo. Il gioco ora sa quali zone esistono, quali sono aperte e perché: la Valle innevata (verde, aperta dall'inizio) e la Gola di Frassino (arancione, qui chi cade lascia a terra quello che porta), che si apre portando a termine l'incarico di Hjalda "Il guardiano del tumulo". Quando una zona si apre compare il banner "Nuova zona sulla mappa". La Gola non è ancora visitabile: la sua scena e la schermata della mappa arrivano con le prossime versioni.
- Codice: nuovo autoload `Mondo` (`scripts/spedizione/mondo.gd`): `zone()`, `sbloccata()`, `giocabile()`, `segreti()`, `scheda()` (nome, descrizione, colore del rischio, materiali, equipaggiamento consigliato, segreti trovati, come aprirla, posto sulla mappa) e segnale `zona_sbloccata`. Solo logica e dati: nessun nodo in scena, nessuna draw call.
- Dati: `data/spedizione/mondo.json` (elenco e ordine delle zone); i file in `data/zone/` hanno ora descrizione, materiali, segreti, scena, posto sulla mappa e requisiti di sblocco. Aggiungere una zona resta un file dati più una scena. Contratto in `docs/spedizione.md`.
- Versione: MINOR, sistema nuovo.

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_spedizione` 248 controlli (24 nuovi: schede complete per ogni zona, materiali e incarichi che esistono, valle aperta, gola chiusa che dice come aprirla, sblocco annunciato una volta sola, segreti contati dai flag), `test_spedizione_valle` 83 (i segreti della scena sono quelli elencati nei dati), `test_bilanciamento` 173, `test_combattimento` 56, `test_incarichi` 61, `test_interfaccia` 31, `test_raccolta` 133, `test_sistemi` 164, `test_tutorial` 26, tutti ok.
- Bot playtest (180 s per stile): la valle non cambia. Prima (0.25.2):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 3.68 s | 11 | 53.3 | 1 | 9.3 | 22.1 s (corazza_di_pelle) | 90.0% | 29 |
| schiva | 8 | 6.46 s | 0 | 0.0 | 0 | 9.0 | n/d | 90.0% | 16 |
| raccoglitore | 6 | 3.1 s | 0 | 0.0 | 0 | 23.0 | 9.1 s (pozione_cura) | 89.0% | 26 |
| esploratore | 12 | 5.82 s | 0 | 0.0 | 0 | 19.0 | 19.2 s (pozione_cura) | 92.0% | 29 |

- Dopo:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.21 s | 8 | 43.3 | 1 | 10.3 | 8.1 s (lingotto_di_ferro) | 90.0% | 31 |
| schiva | 8 | 6.76 s | 0 | 0.0 | 0 | 10.3 | 91.1 s (pozione_cura) | 90.0% | 23 |
| raccoglitore | 7 | 4.61 s | 2 | 6.7 | 0 | 23.0 | 9.1 s (pozione_cura) | 85.0% | 21 |
| esploratore | 11 | 5.16 s | 0 | 0.0 | 0 | 17.7 | 19.2 s (lingotto_di_ferro) | 95.0% | 20 |

  Tutte le soglie rispettate.

## [0.25.3] 2026-12-06 — Vento nella valle

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: i pini, i cespugli e l'erba secca ondeggiano piano al vento, di più in alto. Ogni pianta ha la sua fase e c'è una raffica più veloce sopra l'onda lenta. Il lavoro è tutto nel vertex shader (`neve_sopra.gdshaderinc`, il nuovo `neve_erba.gdshader` per i ciuffi d'erba): niente chiamate di disegno in più.
- Refoli di neve: sbuffi bassi e trasparenti corrono radenti sul terreno nel verso del vento (`Effetti.refoli()`, 26 particelle attorno alla telecamera, una chiamata di disegno; i preset ne riducono il numero).
- Le ombre fisse (Bassa e Media) restano ferme: si calcolano una volta sola.

### Test eseguiti
- Test headless: tutti i 9, 0 falliti. Smoke test nel browser in locale su due telefoni: nessun errore.
- Misure (1280x720), main 0.25.2 → questa versione: Media 78 → 79 draw call (refoli), Bassa 71 → 71, Alta 219 → 220, interfaccia invariata. Nessun budget superato.
- Animazione di controllo (`anteprime/abbellimento/vento.gif`) guardata a occhio.

## [0.25.2] 2026-12-06 — Il Guardiano si annuncia, il tutorial saluta con un banner

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: quando il Guardiano del tumulo si accorge del giocatore compare il banner in alto con il suo nome e un consiglio ("Si è destato: schiva i suoi colpi, non prenderli a raffica"), con una vibrazione; non si ripete se lo si perde e lo si ritrova entro 45 secondi. Quando cade, un banner ricorda che ha lasciato la chiave della cripta. Vale per ogni nemico con `"boss": true`; i testi sono i campi `annuncio` e `annuncio_sconfitta` in `data/bilanciamento/personaggi.json`.
- Tutorial: il saluto finale non occupa più la riga dell'obiettivo per 8 secondi: arriva come banner ("Tutorial completato", con il suggerimento sul banco da lavoro) dopo quello del ritorno all'accampamento, e la riga dell'obiettivo si libera subito.
- Bot playtest: soglia del tempo per uccisione di chi preme solo attacco da 6 a 8 s. Sullo stesso gioco la mediana va da 2,0 a 6,1 s secondo quali nemici incontra il bot (6,12 s è uscito due volte, prima e dopo questa modifica), e a 6 s la CI falliva a caso. Nessun numero del combattimento è cambiato.
- Versione: PATCH, solo messaggi a schermo: nessuna meccanica nuova.

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_combattimento` 56 controlli (4 nuovi: nessun annuncio per i nemici comuni, annuncio del Guardiano, niente ripetizione, banner alla sconfitta), `test_tutorial` 26 (saluto come banner, obiettivo libero), `test_bilanciamento` 173, `test_incarichi` 61, `test_interfaccia` 31, `test_raccolta` 133, `test_sistemi` 164, `test_spedizione` 224, `test_spedizione_valle` 82, tutti ok.
- Bot playtest (180 s per stile), prima (0.25.0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 3.53 s | 10 | 51.7 | 1 | 10.3 | 8.1 s (pozione_cura) | 90.0% | 31 |
| schiva | 11 | 5.01 s | 1 | 5.0 | 0 | 10.3 | 73.8 s (lingotto_di_ferro) | 45.0% | 29 |
| raccoglitore | 7 | 3.7 s | 0 | 0.0 | 0 | 21.0 | 2.0 s (pozione_cura) | 86.0% | 19 |
| esploratore | 10 | 4.51 s | 1 | 3.3 | 0 | 18.0 | 38.4 s (bende) | 88.0% | 21 |

- Dopo:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 9 | 4.37 s | 9 | 43.3 | 1 | 9.0 | 8.1 s (lingotto_di_ferro) | 92.0% | 32 |
| schiva | 8 | 3.19 s | 1 | 5.0 | 0 | 7.7 | 29.2 s (corazza_di_pelle) | 93.0% | 27 |
| raccoglitore | 7 | 3.16 s | 2 | 11.7 | 0 | 22.0 | 2.0 s (pozione_cura) | 89.0% | 14 |
| esploratore | 9 | 2.34 s | 1 | 3.3 | 0 | 17.0 | 19.2 s (lingotto_di_ferro) | 95.0% | 27 |

  Tutte le soglie rispettate.

## [0.25.1] 2026-12-06 — Luce più calda e neve più bianca

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica, luce: il sole è più forte e dorato (energia da 0,8 a 1,1) e la luce ambiente più debole e meno viola. La neve al sole è più bianca, quella in ombra resta azzurra, e il contrasto caldo/freddo è più marcato. Ho ritoccato anche i colori di neve al sole e in ombra in `terreno_neve.gdshader`.
- Atmosfera: una vignettatura leggera, blu notte, ai bordi dello schermo (`valle.gd`, un rettangolo con sfumatura sotto l'interfaccia, una chiamata di disegno). Porta lo sguardo sul personaggio.
- Natura: sassi ed erba secca si raggruppano anche ai piedi di alberi e massi, come in natura, invece di stare solo sparsi a puntini. Usano gli stessi MultiMesh, quindi nessuna chiamata di disegno 3D in più.

### Test eseguiti
- Test headless: tutti i 9 (spedizione valle 82 controlli), 0 falliti.
- Smoke test nel browser in locale su due telefoni: nessun errore.
- Misure (1280x720), main 0.25.0 → questa versione: Alta 221 → 219 draw call, Media 76 → 78 (72,6k → 74k triangoli: i gruppetti di sassi ed erba rendono visibili più gruppi MultiMesh), Bassa 69 → 71, interfaccia 44 → 45 (vignettatura). Nessun budget superato.
- Screenshot prima e dopo (campo, ovest, est) con grafica Media, controllati a occhio.

## [0.25.0] 2026-12-06 — Due segreti e una seconda uscita nella valle

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: la valle ha due segreti fatti a mano, segnati solo da un ometto di sassi fuori dai sentieri: uno dietro il tumulo del Guardiano (2 frammenti runici, 2 lingotti di ferro, una pozione) e uno sulla riva nord, dietro il lago (2 pelli di lupo, idromele, bende). Arrivandoci vicino in spedizione compare il bottino da saccheggiare e l'avviso "Segreto trovato · 1 di 2 in questa zona". Si trovano una volta sola per partita; il bottino lasciato a terra si ritrova.
- Gameplay: seconda pietra del corno a sud-ovest, vicino al tumulo: dopo il Guardiano si può tornare alla barca senza riattraversare la valle. Funziona come quella a sud-est (ondata, resistenza, ritorno).
- Codice: `scripts/spedizione/segreto.gd` (classe `Segreto`, gruppo `segreti`, flag `segreto:<id>`, `Segreto.conta()` per l'interfaccia), nodi in `scenes/spedizione/spedizione_valle.tscn`. Contratto in `docs/spedizione.md`, regola dei premi in `docs/bilanciamento.md`.
- Prestazioni: ogni segreto sono tre sassi senza ombra disegnati solo entro 26 metri; la pietra nuova è lontana dal campo. Misura locale: Media 76 draw call della scena 3D, Bassa 69, Alta 224, tutte sotto l'avviso.
- Bot playtest: i nemici dell'ondata del corno non contano più nel tempo per uccisione (con due pietre nella valle spostavano la mediana a seconda di dove passava il bot: da 1,1 a 6,1 s sullo stesso gioco). Soglia del tempo per uccisione di chi schiva portata da 10 a 14 s: la misura cambia molto da un giro all'altro anche su main senza modifiche (da 2,6 a 11,8 s su tre semi), e a 10 s la CI falliva a caso. I numeri del combattimento non sono cambiati.
- Prova nel browser della spedizione: passa da un segreto e usa la pietra a ovest.
- Versione: MINOR, meccanica nuova.

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_spedizione_valle` 82 controlli (17 nuovi: due segreti raggiungibili e con bottino valido, scoperta solo da vicino, niente nello zaino da solo, bottino ritrovato se lasciato, niente doppio premio, corno a ovest), `test_spedizione` 224, `test_bilanciamento` 171, `test_combattimento` 52, `test_incarichi` 61, `test_interfaccia` 31, `test_raccolta` 133, `test_sistemi` 164, `test_tutorial` 25, tutti ok.
- Misura delle draw call in locale (`tests/misura_prestazioni.tscn`): budget superati 0.
- Schermate in locale (OpenGL): ometto visibile da qualche metro, avviso e mucchio alla scoperta, pulsante "Suona il corno" alla pietra a ovest.
- Bot playtest (180 s per stile), prima (0.23.0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 3.82 s | 9 | 43.3 | 1 | 9.0 | 8.1 s (pozione_cura) | 90.0% | 34 |
| schiva | 8 | 4.19 s | 0 | 0.0 | 0 | 8.0 | 74.8 s (lingotto_di_ferro) | 93.0% | 20 |
| raccoglitore | 7 | 3.22 s | 0 | 0.0 | 0 | 23.7 | 8.1 s (accetta_di_rame) | 86.0% | 23 |
| esploratore | 7 | 5.9 s | 0 | 0.0 | 0 | 18.3 | 19.2 s (lingotto_di_ferro) | 89.0% | 35 |

- Dopo:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.92 s | 9 | 48.3 | 1 | 10.7 | 8.1 s (lingotto_di_ferro) | 93.0% | 40 |
| schiva | 8 | 6.59 s | 0 | 0.0 | 0 | 11.0 | 46.4 s (elmo_di_ferro) | 95.0% | 14 |
| raccoglitore | 7 | 3.69 s | 0 | 0.0 | 0 | 24.0 | 9.1 s (pozione_cura) | 89.0% | 19 |
| esploratore | 9 | 5.16 s | 0 | 0.0 | 0 | 15.0 | 32.3 s (lingotto_di_ferro) | 88.0% | 33 |

  Tutte le soglie rispettate. Chi preme solo attacco cade ancora una volta al Guardiano; chi schiva non subisce colpi.

## [0.24.2] 2026-12-06 — Aspetto da mini-boss per il Guardiano del tumulo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: il Guardiano del tumulo non sembra più un draugr ingrandito. Ha un corpo scuro color ardesia, un alone verde spettrale più forte che pulsa piano e un'ascia grande una volta e mezza. Non ha più lo scudo di legno, che era quello del giocatore.
- `ModelloPersonaggio` ha nuove opzioni per variare l'aspetto spettrale: `tinta_spettrale`, `alone_spettrale`, `forza_alone` e `pulsazione_alone`. `spettrale.gdshader` ha il nuovo uniform `pulsazione`. È lo stesso shader con altri parametri, quindi niente compilazioni e niente chiamate di disegno in più.

### Test eseguiti
- Test headless: tutti i 9 (bilanciamento 171, combattimento 52, incarichi 61, interfaccia 31, raccolta 133, sistemi 164, spedizione 224, spedizione valle 65, tutorial 25 controlli), 0 falliti.
- Smoke test nel browser in locale su due telefoni: nessun errore.
- Misure (1280x720), main 0.24.0 → questa versione: Alta 222 → 219 draw call (senza scudo), Media 75 → 76, Bassa 70 → 69 (±1 tra una misura e l'altra), interfaccia 44 → 45. Nessun budget superato.
- Screenshot del Guardiano accanto a un draugr e al giocatore, controllati a occhio.

## [0.24.1] 2026-12-06 — Bordi lisci e ombre senza scalini

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: antialiasing MSAA 2x con Media (prima spento) e 4x con Alta (prima 2x). Il renderer dei telefoni (Compatibility) non ha FXAA, SMAA, TAA né upscaling FSR: l'MSAA è l'unico antialiasing disponibile. Sulle GPU dei telefoni, che disegnano a riquadri, Godot lo risolve dentro il chip (EXT_multisampled_render_to_texture) e costa poco; se servisse, la risoluzione dinamica compensa. Rende lisci i contorni anche con la scena 3D ridotta al 60%.
- Ombre fisse (Bassa e Media): la foto delle ombre usa il filtro più morbido (PCF alta qualità) solo mentre si calcola, poi torna quello del preset. Le ombre a terra non hanno più i bordi a scalini, senza costi durante il gioco.

### Test eseguiti
- Prova con lavapipe a 2400x1080, scala 3D 60%: screenshot con MSAA spento/2x/4x e ombre fisse prima/dopo, controllati.
- Test headless `tests/` tutti ok; `tests/misura_prestazioni.tscn`: Alta 222, Media 75, Bassa 69 draw call 3D, interfaccia 45, budget superati 0.
- Export web e `tools/smoke_test.mjs` (telefono 16:9): nessun errore, screenshot controllati.
- Bot playtest non necessario: nessuna modifica a gameplay o numeri.

## [0.24.0] 2026-12-06 — Magazzino dell'accampamento

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay/UI: al ritorno da una spedizione i materiali andavano in magazzino, ma nel gioco non c'era modo di vederlo e il banco usava solo lo zaino, quindi sembravano spariti. Ora nell'accampamento, davanti alla casa lunga, c'è un forziere "Magazzino" (`scripts/spedizione/magazzino_campo.gd`, segno d'oro sopra): avvicinandosi compare il pulsante "Magazzino".
- Zaino: nuova scheda **Magazzino**, visibile solo all'accampamento (`Interfaccia.apri_magazzino()`). Mostra zaino a sinistra e magazzino a destra: toccando un oggetto si sposta tutta la pila dall'altra parte. Il pulsante "Deposita i materiali" mette via tutti i materiali in un colpo.
- Banco da lavoro: all'accampamento gli ingredienti si contano e si prendono anche dal magazzino (prima dallo zaino, poi dal magazzino). Se lo zaino è pieno, l'oggetto creato va in magazzino. `Crafting.max_crafts/can_craft/craft` accettano una scorta facoltativa (`Crafting.scorta_campo()`). Anche l'avviso "Ora puoi creare" conta il magazzino.
- Minimappa: banco e magazzino hanno la loro icona su un disco scuro (variabile `icona_mappa`), così si trovano a colpo d'occhio. Gli altri punti d'oro sono un po' più piccoli e affollano meno.
- HUD: il banner della zona ("Valle innevata · Zona protetta…") non copre più l'obiettivo del tutorial quando compaiono insieme: si sposta alla sua destra, o sotto se non c'è posto (`Avvisi.ridisponi()`, chiamato da `Interfaccia.mostra_obiettivo`).
- Nuova icona `forziere` (`tools/genera_icone.py`). Le icone delle schede dello zaino ora si vedono (prima sparivano dietro il testo).

### Test eseguiti
- Tutti i test headless verdi; nuovi controlli in `test_sistemi` (crafting con il magazzino: ordine di consumo, risultato in magazzino con zaino pieno) e `test_interfaccia` (banner che non copre l'obiettivo; scheda Magazzino: deposita, preleva, "Deposita i materiali", banco che vede il magazzino, niente magazzino in spedizione).
- Prova nel browser locale (`smoke_test.mjs`, telefono allungato): nuovo passo che apre la scheda Magazzino, deposita e riprende un oggetto; nessun errore. Foto controllate.
- Misura: interfaccia 44 draw call (budget 50/100); scena 3D media 75, bassa 70, alta 219.
- Bot playtest (180 s), prima e dopo: nessuna soglia superata. Prima: attacco 2,0 s/uccisione, raccoglitore 22,3 risorse/min, esploratore 78% zona. Dopo: attacco 2,0 s, raccoglitore 23,3 risorse/min, esploratore 85% (il bot non è del tutto deterministico).

## [0.23.0] 2026-12-06 — Mini-boss della valle: il Guardiano del tumulo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: al tumulo a nord-ovest della valle, accanto al sarcofago e allo scrigno runico, c'è ora un mini-boss, il Guardiano del tumulo (un draugr più grande, al posto di uno dei due draugr di guardia). Ha 180 punti vita, colpisce forte (25) e largo, ma con un preavviso lungo (0,9 s): va schivato, non preso a raffica. Torna dopo 10 minuti.
- Bottino: il Guardiano lascia sempre la chiave della cripta, che apre lo scrigno runico lì accanto (prima la chiave usciva solo per fortuna dai sarcofagi), più ossa e ferro; ogni tre uccisioni al massimo esce un pezzo raro (elmo di ferro o frammento runico). Così la valle ha una meta: tumulo, guardiano, scrigno.
- Incarichi: nuovo incarico di Hjalda, "Il guardiano del tumulo" (dopo quello del sarcofago): aprire lo scrigno runico, cioè battere il Guardiano per la chiave. Ricompensa: 3 lingotti di ferro e fiducia.
- Dati: numeri in `data/bilanciamento/personaggi.json` con `"boss": true`, bottino in `data/bottino/nemici.json`, scena `scenes/enemies/guardiano_del_tumulo.tscn`. Regole dei mini-boss in `docs/bilanciamento.md` e in `test_bilanciamento` (10-16 colpi, 3-5 errori, bottino garantito).
- Versione: MINOR, nemico nuovo.

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_bilanciamento` 171 controlli, `test_combattimento` 52 (ora sceglie un draugr comune), `test_sistemi` 159, `test_tutorial` 25, `test_spedizione` 224, `test_spedizione_valle` 65, `test_incarichi` 61, `test_raccolta` 133, tutti ok.
- Bot playtest (180 s per stile), prima:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.72 s | 4 | 16.7 | 0 | 4.3 | 8.1 s (lingotto_di_ferro) | 90.0% | 43 |
| schiva | 8 | 2.71 s | 0 | 0.0 | 0 | 3.0 | n/d | 81.0% | 20 |
| raccoglitore | 8 | 5.31 s | 0 | 0.0 | 0 | 22.0 | 2.0 s (pozione_cura) | 82.0% | 16 |
| esploratore | 10 | 3.57 s | 1 | 3.3 | 0 | 15.7 | 23.2 s (lingotto_di_ferro) | 92.0% | 27 |

  Dopo (tutte le soglie rispettate):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 11 | 1.84 s | 10 | 46.7 | 1 | 7.7 | 8.1 s (pozione_cura) | 90.0% | 32 |
| schiva | 8 | 7.61 s | 0 | 0.0 | 0 | 11.0 | 93.1 s (lingotto_di_ferro) | 92.0% | 13 |
| raccoglitore | 8 | 4.88 s | 1 | 5.0 | 0 | 24.7 | 9.1 s (pozione_cura) | 84.0% | 15 |
| esploratore | 6 | 10.96 s | 0 | 0.0 | 0 | 12.7 | 35.4 s (bende) | 88.0% | 36 |

  Chi preme solo attacco ora cade una volta contro il Guardiano e perde quasi metà vita al minuto; chi schiva lo batte senza farsi toccare.
- Screenshot in locale (xvfb) del tumulo con il Guardiano.

## [0.22.2] 2026-12-06 — Terreno più leggero per la scheda video

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Prestazioni (regressione della 0.21.1 sul telefono, 43 FPS a Media): il collo di bottiglia era la scheda video, non il processore (CPU 3,1 ms su un fotogramma da 23 ms). Il terreno calcolava per ogni pixel un rumore procedurale 9 volte (3 ottave, circa 108 seni per pixel) e i sentieri della 0.20.0 ne avevano aggiunti altri. Ora il rumore è precalcolato in una texture ripetibile 512x512 (`assets/shaders/rumore_terreno.png`, generata da `tools/genera_rumore.py`, global shader `rumore_terreno`): terreno e lago gelato la leggono invece di ricalcolarla. Stesso aspetto: le macchie di neve e i riflessi restano, solo il disegno delle crepe del ghiaccio è leggermente diverso.
- Neve, foglie innevate e terreno senza riflesso speculare (`specular_disabled`): materiali opachi, differenza non visibile, meno calcoli per pixel.
- Contatore FPS: su alcuni telefoni Android il tempo GPU arrivava assurdo (735220 ms); ora valori sopra 1 secondo si mostrano come "non disponibile".

### Test eseguiti
- Prova con lavapipe (stessa inquadratura del campo, Media): tempo GPU 72,6 → circa 61 ms; terreno senza shader 42 ms (era il costo maggiore). Su GPU di telefono il guadagno atteso è maggiore (i seni costano di più).
- Test headless `tests/` tutti ok; `tests/misura_prestazioni.tscn`: Alta 220, Media 73, Bassa 67 draw call 3D, interfaccia 43, budget superati 0.
- Export web e `tools/smoke_test.mjs` (telefono 16:9): nessun errore, screenshot controllati.
- Bot playtest non necessario: nessuna modifica a gameplay o numeri.

## [0.22.1] 2026-12-06 — Draugr riconoscibili a colpo d'occhio

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: i draugr non si confondono più col giocatore. Il corpo usa il nuovo shader `assets/shaders/spettrale.gdshader`: vestiti e pelle sbiaditi verso un grigio azzurro freddo e un alone azzurro luminoso sul contorno della sagoma (fresnel), che si vede anche da lontano e con grafica Bassa. Restano la postura curva da zombie e gli occhi che brillano.
- Il draugr grande non porta più lo scudo di legno, che era identico a quello del giocatore: ora tiene solo l'ascia.
- `ModelloPersonaggio.spettrale` (opzione nelle scene dei nemici) sostituisce il materiale "corpo" dell'atlante con quello spettrale, condiviso per texture. Non aggiunge chiamate di disegno, e il riscaldamento degli shader lo prepara già all'avvio.

### Test eseguiti
- Test headless: tutti i 9 (bilanciamento 148, combattimento 52, incarichi 60, interfaccia 21, raccolta 133, sistemi 159, spedizione 223, spedizione valle 65, tutorial 25 controlli), 0 falliti.
- Misure (1280x720), main 0.22.0 → questa versione: Alta 219 → 213 draw call (senza scudo), Media 73 → 73, Bassa 67 → 67, interfaccia 44 → 43. Nessun budget superato.
- Screenshot prima/dopo dalla telecamera di gioco (Media e Bassa) controllati a occhio.

## [0.22.0] 2026-12-05 — HUD nordico moderno

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- HUD rifatto nello stile "nordico moderno" scelto da Lorenzo sul mockup B: vetro scuro traslucido con un filo d'oro sottile al posto di ferro, borchie e rune. Le schermate (zaino, banco, menu) restano ornate. Texture rigenerate da `tools/genera_ui.py` (stessi nomi di file).
  - Pulsanti d'azione, medaglione, minimappa e joystick più leggeri e puliti; zaino e menu diventano riquadri arrotondati.
  - Barre di vita e vigore sottili e arrotondate, disegnate con uno StyleBoxFlat (via `barra.png`).
  - "Interagisci" diventa una pillola d'oro con l'icona e la scritta dentro ("Forgia", "Saccheggia"), sopra la pozione.
  - Un segno galleggia sopra l'oggetto con cui puoi interagire.
  - Sulla schivata uno spicchio scuro si richiude mentre si ricarica (`Player.ricarica_schivata()`).
  - Pallino rosso sullo zaino quando prendi qualcosa di nuovo; si spegne aprendolo.
  - Bordi dello schermo che pulsano di rosso sotto il 30% di vita.
  - Nome della zona sotto la minimappa ("Accampamento", "Valle innevata").
  - L'obiettivo del tutorial sta in un riquadro scuro che si adatta al testo (stesso contratto: `BarraStato.imposta_obiettivo`).
- Le notifiche degli oggetti partono un po' più in basso (y 240) per non toccare l'obiettivo.

### Test eseguiti
- Test headless (9 scene): verdi; `tests/test_interfaccia.tscn` controlla anche pallino dello zaino, riquadro dell'obiettivo e bordo rosso.
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0, interfaccia 43 draw call (prima 39; limite di avviso 50).
- Export web con il template leggero e `tools/smoke_test.mjs` (telefono allungato): verde, screenshot controllati.
- Screenshot locali (xvfb, OpenGL): pillola "Forgia" e segno sul banco, ricarica della schivata, vita al 22%.

## [0.21.1] 2026-12-05 — Ombre fisse per Bassa e Media

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Bassa e Media non hanno più ombre in tempo reale. Le ombre di ciò che non si muove (alberi, rocce, case, oggetti del campo) si calcolano una volta per zona: in un mondo 3D separato e invisibile una telecamera dall'alto fotografa il terreno con un sole uguale a quello della scena. La foto resta nella scheda video e il terreno e il lago gelato la usano per scurirsi (texture globale `ombre_statiche`, `scripts/effetti/ombre_statiche.gd`). Il calcolo avviene all'entrata nella zona e al cambio di grafica, dietro la schermata "Preparo la grafica…".
- Media: le ombre in tempo reale costavano quasi metà del lavoro di disegno. Sulla valle nuova si passa da 129 a 73 draw call e da 125k a 72k triangoli. Le ombre ora coprono tutta la zona, non solo i 30 m attorno al giocatore. Bassa, che non aveva ombre, ora le ha quasi gratis. I personaggi tengono la macchia d'ombra finta; con Alta restano le ombre vere.
- Quando un albero viene abbattuto o una roccia scavata (oggetto nascosto o tolto, più grande di 1,1 m), le ombre si rifanno da sole dopo 0,6 s.
- Superfici piatte e larghe (il lago) entrano nella foto alla loro altezza: il fondo del lago, più basso delle rive, sarebbe risultato tutto in ombra.
- AGENTS.md: regola per i nuovi shader del suolo, che devono leggere `ombre_statiche` come il terreno.

### Test eseguiti
- Test headless (tutte le scene di `tests/`): verdi.
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0. Media 73 draw call (main 129), Bassa 67, Alta 220, interfaccia 43.
- Foto Media e Alta a confronto (accampamento, bosco, lago): ombre fisse simili alle vere, anche per oggetti piccoli (sgabello, incudine).
- Prova di abbattimento: albero nascosto e albero tolto, ombre rifatte senza di lui (150 oggetti invece di 151).
- Export web e `tools/smoke_test.mjs` in locale (telefono 16:9): verde; ripetuto con la grafica Bassa, screenshot con le ombre fisse controllati.

## [0.21.0] 2026-12-05 — Avvisi e notifiche leggibili

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Interfaccia: nuovo componente `Avvisi` (`scripts/ui/avvisi.gd`, figlio dell'autoload `Interfaccia`). I messaggi hanno un riquadro scuro con il filo d'oro, quindi si leggono anche sulla neve.
  - Banner in alto al centro: `Interfaccia.avviso(testo, secondi, sotto)`. Se ne arriva un altro, aspetta il suo turno.
  - Notifiche "+3 Legno" a sinistra ogni volta che qualcosa entra nello zaino, con l'icona e nel colore della rarità. Lo stesso oggetto aggiorna il numero; al massimo 3 righe insieme. Gli oggetti iniziali di una nuova partita o di un caricamento non fanno notifica.
  - "Ora puoi creare: …" quando con quello che hai nello zaino una ricetta diventa possibile.
  - Conto alla rovescia della barca con una barra che si riempie; in rosso se ti allontani dalla pietra.
  - Partenza (nome della zona e se è protetta), ritorno con il bottino e caduta: sostituiscono i messaggi provvisori di `comandi_spedizione.gd` (gruppo `ui_spedizione`).
  - Mentre zaino, bottino o pausa sono aperti gli avvisi sono nascosti e non scadono: si vedono quando torni a giocare.
- Schermata del bottino più chiara: fondo più scuro (le scritte del mondo non si leggono più dietro), nomi più grandi (20 px), rarità scritta sotto il nome ("Raro", "Epico"…) oltre al colore, riga "Zaino 5 / 24 · tocca un oggetto per prenderlo". Nuovo `ItemData.nome_rarita()`.
- Zaino: scegliendo un'arma o un'armatura compare il confronto con quella indossata nello stesso posto ("Rispetto a Ascia del viandante: Attacco +10", verde se migliora, rosso se peggiora; "Posto libero" se lì non hai niente). Il nome degli oggetti rari prende il colore della rarità e la rarità è scritta accanto al tipo.
- Opzioni: vibrazione, grafica, limite e contatore FPS diventano interruttori a segmenti ("Bassa | Media | Alta", "Sì | No"): tutte le scelte sono visibili e quella attiva è d'oro. Prima un pulsante d'oro uguale per tutte non diceva se l'opzione era accesa.
- Nuovo test headless `tests/test_interfaccia.tscn`, anche in CI.

### Test eseguiti
- Test headless (8 scene, compresa la nuova): verdi.
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0, interfaccia 39 draw call come prima (gli avvisi non costano niente quando non ci sono).
- Screenshot locali della valle (xvfb, OpenGL): barca, ricetta pronta e tre notifiche; schermata del bottino con oggetti rari; zaino con il confronto dell'ascia runica; opzioni a segmenti.

## [0.20.1] 2026-12-05 — Economia della valle: l'osso di draugr serve, prezzi delle ricette sulla resa reale

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Bilanciamento: l'osso di draugr, che cade da quasi ogni nemico e non serviva a niente, ora entra nello scudo di betulla (4 legno, 1 lingotto, 2 ossa) e nella corazza di pelle (2 pelli di lupo e 6 ossa, prima 3 pelli introvabili). Combattere paga in difesa, raccogliere in armi e attrezzi.
- Bilanciamento: ascia di ferro a 3 lingotti e 2 legno (prima 2 e 1: arrivava troppo presto); piccone e accetta di ferro a 3 lingotti (prima 4), 4 legno e 6 pietra. Tutto l'equipaggiamento della valle chiede circa 24 ferro grezzo, cioè cinque o sei uscite.
- Bottino: la pelle di lupo può uscire anche dalle casse di legno della valle (prima solo dal sacco del viandante).
- Test: `test_bilanciamento` controlla che ogni materiale abbia una fonte e un uso e che ogni ingrediente si possa trovare o creare. Tabella dei prezzi in `docs/bilanciamento.md`.
- Versione: PATCH, solo numeri nei dati.

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_bilanciamento` 148 controlli, `test_sistemi` 159, `test_tutorial` 25, `test_combattimento` 52, `test_spedizione` 223, `test_spedizione_valle` 65, `test_incarichi` 60, `test_raccolta` 133, tutti ok.
- Bot playtest (180 s per stile, `--severo`), prima (main 0.18.0, stessi numeri di gioco):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.46 s | 5 | 21.7 | 0 | 3.3 | n/d | 84.0% | 28 |
| schiva | 8 | 3.06 s | 0 | 0.0 | 0 | 7.3 | 110.5 s (lingotto_di_ferro) | 90.0% | 24 |
| raccoglitore | 8 | 6.78 s | 0 | 0.0 | 0 | 20.7 | 2.0 s (pozione_cura) | 78.0% | 27 |
| esploratore | 9 | 7.76 s | 0 | 0.0 | 0 | 17.3 | 18.2 s (pozione_cura) | 92.0% | 26 |

  Dopo (tutte le soglie rispettate; i numeri di combattimento e raccolta non cambiano, cambia solo cosa si può creare):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.14 s | 4 | 16.7 | 0 | 4.3 | 8.1 s (pozione_cura) | 86.0% | 27 |
| schiva | 8 | 5.09 s | 0 | 0.0 | 0 | 3.0 | n/d | 90.0% | 28 |
| raccoglitore | 6 | 4.21 s | 1 | 3.3 | 0 | 21.3 | 9.1 s (pozione_cura) | 84.0% | 29 |
| esploratore | 9 | 4.73 s | 0 | 0.0 | 0 | 13.0 | 38.4 s (bende) | 90.0% | 27 |

## [0.20.0] 2026-12-05 — Valle più bella: accampamento con case, sentieri, lago gelato, rovine

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Accampamento (`scripts/levels/accampamento.gd`): una casa lunga a nord e una casetta a sud-ovest, fatte con i pezzi modulari del Medieval Village MegaKit (Quaternius, CC0): muri in pietra e intonaco, travi d'angolo, tetti innevati con il colmo da nord a sud (dall'alto si vedono le due falde), comignoli con un filo di fumo, finestre e porte con una luce calda finta (materiale non illuminato, nessuna luce vera). Attorno: banco da lavoro, torce, stendardi, carro, tavolo con scorte, uno steccato. Le case hanno muri veri per giocatore e nemici e il terreno sotto è piano.
- Tutto l'accampamento sta in 2 mesh unite (una superficie per materiale, con i LOD generati all'avvio): una fa ombra (case, carri, steccati), l'altra no (oggetti bassi). Prima ogni oggetto era una mesh a sé.
- Sentieri di neve battuta dal campo verso i forzieri e le zone dei nemici, e uno spiazzo calpestato attorno al falò, con la terra che affiora qua e là: una mappa 256x256 creata all'avvio e un solo campione in più nello shader del terreno.
- Lago gelato rifatto: ghiaccio compatto lungo la riva che segue la forma del lago, crepe sottili, neve portata dal vento, lastre alla deriva col bordo bianco, riflesso del cielo sull'acqua.
- Cespugli sempreverdi innevati (Stylized Nature MegaKit, foglie ritinte di verde da `tools/prepara_asset.py`), lontani dal campo.
- Tre piccoli luoghi abbandonati, ognuno una mesh sua: rovine di pietra tra il sarcofago e lo scrigno runico, un campo saccheggiato vicino al forziere dello jarl, uno steccato rotto vicino al sacco a sud.
- Spostati per fare spazio alle case: cespuglio di erbe "ErbeNord" da (-3, -11) a (-6, -13,5); tavolo e scorte dietro la casa lunga (davanti c'è la bacheca degli incarichi); rastrelliera, incudine e stendardo fuori dalla porta della casa lunga.
- `tools/prepara_asset.py <cartella> campo` copia solo i pezzi nuovi (Medieval Village, Fantasy Props, Stylized Nature).
- Misure (`tests/misura_prestazioni.gd`): se un livello dell'interfaccia temporaneo si chiude durante la misura non si blocca più (prima l'errore di script lasciava il job `misure` acceso per mezz'ora); il job ha ora un limite di 10 minuti.
- Peso: circa +2,3 MB di modelli e texture nei sorgenti (texture a 512 px, compresse in VRAM).

### Test eseguiti
- Test headless: sistemi 157, combattimento 52, spedizione 223, spedizione valle 65, incarichi 60, raccolta 133, bilanciamento 93, tutorial 25 controlli, 0 falliti.
- Misure (`tests/misura_prestazioni.tscn`, 1280x720), main 0.18.0 → questa versione: Alta 227 → 220 draw call (264k → 289k triangoli), Media 129 → 129 (102k → 125k), Bassa 66 → 66 (47k → 67k), interfaccia 43 → 42. Nessun budget superato.
- Bot playtest (180 s per stile), main 0.18.0:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.14 s | 4 | 16.7 | 0 | 4.0 | n/d | 86.0% | 27 |
| schiva | 8 | 3.5 s | 0 | 0.0 | 0 | 4.3 | n/d | 93.0% | 29 |
| raccoglitore | 6 | 4.24 s | 1 | 3.3 | 0 | 23.7 | 8.1 s (accetta_di_rame) | 85.0% | 33 |
| esploratore | 8 | 6.12 s | 1 | 3.3 | 0 | 14.7 | 18.2 s (pozione_cura) | 93.0% | 27 |

- Bot playtest, questa versione (tutte le soglie rispettate; una prima disposizione con le case sulla via dei nemici faceva incastrare i bot fino a 102 volte, corretta):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.0 s | 6 | 25.0 | 0 | 4.3 | n/d | 90.0% | 36 |
| schiva | 8 | 4.56 s | 0 | 0.0 | 0 | 2.0 | n/d | 101.0% | 26 |
| raccoglitore | 8 | 3.26 s | 0 | 0.0 | 0 | 23.7 | 8.1 s (accetta_di_rame) | 90.0% | 21 |
| esploratore | 9 | 3.06 s | 1 | 5.0 | 0 | 11.7 | 23.2 s (pozione_cura) | 85.0% | 28 |

- Screenshot prima/dopo dall'alto (accampamento, lago, ovest) controllati a occhio.

## [0.18.0] 2026-12-05 — Tutorial nella prima zona con obiettivo a schermo

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: alla prima partita un obiettivo in alto a sinistra guida in sei passi il ciclo di gioco: muoversi, colpire tre volte il manichino (il terzo colpo è il più forte), schivare, abbattere un albero o spaccare una roccia, frugare il bottino a terra, tornare all'accampamento. Ogni passo si chiude facendo la cosa; alla fine un saluto rimanda al banco da lavoro. Non blocca niente e si salta dal menu di pausa ("Salta il tutorial").
- Dati: i passi sono in `data/tutorial/prima_zona.json`, l'avanzamento nei flag del salvataggio (`tutorial_passo`, `tutorial_fatto`): chi esce a metà riprende dal suo passo.
- Interfaccia: `Interfaccia.mostra_obiettivo(testo)` e `nascondi_obiettivo()` per chiunque voglia mostrare un obiettivo (in futuro l'incarico seguito). Il vecchio suggerimento al centro dello schermo ("Muoviti con il joystick...") lascia il posto al primo passo.
- Versione: MINOR, funzione nuova; i salvataggi restano validi (chi ha già giocato vede il tutorial una volta e può saltarlo).

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: nuovo `test_tutorial` 25 controlli (ogni passo col suo evento, conteggio 2/3, flag nel salvataggio, salto, non riparte se fatto), `test_bilanciamento` 93, `test_sistemi` 157, `test_combattimento` 52, `test_spedizione` 223, `test_spedizione_valle` 49, `test_incarichi` 60, `test_raccolta` 133, tutti ok.
- Bot playtest (180 s per stile, `--severo`): tutte le soglie rispettate, numeri invariati (il tutorial non tocca il gioco).
- Screenshot in locale (xvfb, 1280x720): obiettivo sotto le barre, "Salta il tutorial" nel menu di pausa. La prova nel browser controlla che alla nuova partita il tutorial parta.

## [0.17.0] 2026-12-05 — Bacheca degli incarichi e modelli veri per sacchi e casse

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: all'accampamento c'è lo stendardo degli incarichi. Da lì si vedono gli incarichi di Hjalda e
  Sigrun con obiettivi, avanzamento e ricompense, e si accettano, consegnano o lasciano. Un segno sopra
  lo stendardo dice se c'è un incarico nuovo (azzurro) o qualcosa da consegnare (oro).
- Grafica: il sacco del viandante, la cassa di legno e i resti dei nemici usano i modelli veri al posto
  delle scatole segnaposto (`"modello"` nell'aspetto del contenitore).
- Correzione: una cassa di legno era finita dentro il lago e non si poteva raggiungere; ora è sulla riva
  a est. Un test nuovo controlla che ogni punto della spedizione sia raggiungibile.
- MINOR perché aggiunge una schermata.

### Test eseguiti
- `tests/test_spedizione_valle.tscn`: bacheca, schermata degli incarichi (accetta, consegna, chiudi),
  punti raggiungibili, modello della cassa; tutte le altre prove verdi in locale.
- Schermate guardate in locale: schermata degli incarichi, stendardo, cassa e resti nella valle.

## [0.16.4] 2026-12-05 — Personaggi con una texture sola, tempi di CPU e GPU nel contatore

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Personaggi: vestito, mani, testa e occhi diventano una superficie sola con una texture unica (atlante 2048x1024, uno per vestito, condiviso da guerriero e draugr minore). Restano a parte i capelli, che si disegnano sui due lati, e gli occhi luminosi dei draugr. Le tinte di pelle e vestiti passano nei colori dei vertici. Il guerriero scende da 5 a 2 superfici, i draugr da 5 a 3: meno chiamate di disegno per ogni personaggio, il doppio con le ombre vere di Alta. L'aspetto è identico (foto a confronto controllate da vicino); la testa è a 512 px invece di 1024 e le normali del vestito a 256, differenze che dall'alto non si vedono.
- Nuovo `tools/atlante_personaggi.gd`, da lanciare dopo `crea_personaggi.gd` (istruzioni nel file e nel README). Le texture originali dei pezzi uniti non sono più nella repo: le ricopia `prepara_asset.py` dai pacchetti.
- Contatore FPS: seconda riga "Disegno: CPU x ms · GPU y ms", cioè quanto lavorano processore e scheda video per disegnare un fotogramma, senza l'attesa del limite FPS. Se la GPU è vicina al tempo del fotogramma servono meno pixel o meno ombre; se nessuno dei due lo è, frena la logica del gioco. Dove il telefono o il browser non danno il tempo della GPU scrive "non disponibile". La misura si accende solo con il contatore visibile.
- Misure a 1280x720 (scena 3D): Media da 131 a 128 draw call, Alta da 242 a 228, Bassa da 71 a 68. Con più nemici in vista il risparmio cresce. Pacchetto web: +0,2 MB.

### Test eseguiti
- Test headless (7 scene): verdi.
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0, numeri sopra.
- Foto dei tre personaggi prima e dopo (OpenGL, xvfb): uguali; draw call della foto da 24 a 17.
- Export web e `tools/smoke_test.mjs` in locale (telefono 16:9): verde, screenshot controllati.

## [0.16.3] 2026-12-05 — Meno picchi entrando in gioco e cambiando grafica

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Cambio di grafica: la risoluzione dinamica non riparte più dal 100%. Prima scendeva di un 10% ogni 3 secondi, quindi per una decina di secondi il gioco andava lento. Ora riparte dall'ultimo valore trovato per quel preset; per un preset mai provato parte dal valore attuale se è più pesante, dal 100% se è più leggero (`QualitaGrafica.imposta`).
- La schermata "Preparo la grafica…" compare anche all'entrata nella zona, non solo al cambio di grafica. Resta finché il gioco non gira regolare: 12 fotogrammi di fila entro 1,6 volte il tempo previsto, al massimo 3 secondi (`RiscaldamentoShader`). Il gioco sotto continua e i tocchi passano.
- Su telefono e PC la zona si carica in sottofondo mentre si è nel menu, quindi "Nuova partita" entra subito. Nel browser no, perché lì non ci sono thread (`schermata_iniziale.gd`).
- Prova nel browser (`tools/smoke_test.mjs`): dopo "Nuova partita" aspetta che la copertura sparisca prima di attaccare e fare gli screenshot.

### Test eseguiti
- Test headless (7 scene): verdi.
- Valle in locale (xvfb, OpenGL): copertura tolta dopo 3 s (il rendering software gira a 10 FPS, quindi scatta il limite massimo).
- Export web e `tools/smoke_test.mjs` in locale (telefono 16:9): verde, screenshot controllati (attacco senza copertura).
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0 (Media 131 draw call, Bassa 71, Alta 242, interfaccia 39). Le copie del riscaldamento si tolgono subito dopo i 4 fotogrammi, non quando sparisce la copertura: prima la misura le contava.

## [0.16.2] 2026-12-05 — APK più leggero: Godot alleggerito anche per Android

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Build: l'APK Android usa un Godot compilato su misura, come la build web. È solo arm64 e solo OpenGL, perché dalla 0.15.1 Android usa il renderer Compatibility e Vulkan non serve più. Sono spenti gli stessi moduli inutili del web. Le opzioni sono in `tools/template_android/custom.py`, la compilazione in `tools/template_android/compila_android.sh`.
- CI: nuovo job `template-android`. Compila il motore una volta (circa 40 minuti) e lo salva nella pre-release `template-android-<versioni>-<hash>`; poi lo scaricano tutti i branch e main. Il job `android` esporta l'APK su quel motore.
- AGENTS.md: il job nuovo è nella tabella della CI.

### Test eseguiti
- Run della PR: template compilato, APK esportato e misurato dal budget di peso (numeri nel riepilogo della CI).

## [0.16.1] 2026-12-05 — Prestazioni: niente scatti al primo incontro, ombre finte, fisica al ritmo dei fotogrammi

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Ombre finte: con Bassa e Media i personaggi hanno una macchia d'ombra sfumata a terra invece dell'ombra in tempo reale, che costava 5 draw call ciascuno. Con Bassa, che non ha ombre, i personaggi ora restano comunque "appoggiati" al terreno. Con Alta resta l'ombra vera (`QualitaGrafica`, chiave `ombre_finte`).
- Fisica allo stesso ritmo del limite FPS: a 30 FPS fa un passo di fisica per fotogramma invece di due, quindi metà del lavoro di movimento, collisioni e IA. A 60 FPS resta a 60.
- Animazioni rade da lontano: i personaggi a più di 40 m dalla telecamera aggiornano lo scheletro un fotogramma su tre (`ModelloPersonaggio`).
- Niente più scatti al primo incontro: all'avvio della zona vengono preparati tutti i materiali della scena (circa 110 combinazioni di mesh e materiali), più il bottino, i sacchi e i forzieri che compaiono dopo. Si disegnano per 4 fotogrammi copie minuscole sotto il terreno, invisibili (`RiscaldamentoShader`). Con OpenGL ogni materiale nuovo si compilava la prima volta che entrava nell'inquadratura e bloccava quel fotogramma.
- Cambio di grafica: i materiali del nuovo preset vengono preparati subito, dietro una schermata "Preparo la grafica…" di pochi fotogrammi, invece di andare a pochissimi FPS per qualche secondo.
- Risoluzione dinamica più calma: la scena 3D non scende mai sotto il 60% (prima arrivava al 40% sui telefoni con schermo ad alta risoluzione). Scende solo sotto l'80% del limite FPS, misurato su 3 secondi, al massimo di due passi del 10%, e prova a risalire dopo almeno 20 secondi.
- Contatore FPS: mostra anche il "picco", cioè il fotogramma più lento degli ultimi 3 secondi, per vedere gli scatti che la media nasconde.
- Misura dell'interfaccia (`tests/misura_prestazioni.tscn`): conta il minimo sui tre preset invece del massimo, così un messaggio temporaneo visibile in un solo fotogramma non fa scattare il budget per sbaglio.
- Misure a 1280x720 (scena 3D): Media da 157 a 133 draw call e da 133k a 101k triangoli; Bassa da 79 a 73; Alta da 248 a 244.

### Test eseguiti
- Bot playtest (180 s per stile), dopo il merge del bilanciamento: tutte le soglie rispettate. attacco 8 uccisioni / 0 morti, schiva 8 / 0, raccoglitore 8 / 0 con 20,7 risorse al minuto, esploratore 10 / 0 con l'89% della zona vista. Lo stile "schiva" cambia molto da una run all'altra anche su main (6 e 18 uccisioni con lo stesso codice).
- Test headless (7 scene, compreso test_bilanciamento): verdi.
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0, numeri sopra.
- test_sistemi, test_raccolta, test_combattimento, test_spedizione, test_spedizione_valle, test_incarichi: verdi.
- Export web e `tools/smoke_test.mjs` in locale (telefono 16:9): verde, screenshot controllati (macchia d'ombra visibile con Bassa).

## [0.16.0] 2026-12-05 — Bilanciamento: numeri in un posto solo, equipaggiamento che conta, niente trucchi di ripopolamento

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Bilanciamento: vita, danni, tempi e velocità di giocatore e nemici stanno in `data/bilanciamento/personaggi.json` e si applicano all'avvio (`Bilanciamento`, `scripts/systems/bilanciamento.gd`); nelle scene restano solo modelli e animazioni. La curva e le sue regole sono in `docs/bilanciamento.md`.
- Gameplay: scala per dieci. Il giocatore ha 100 punti vita, il draugr minore 30 (danno 10), il draugr 50 (danno 15): un nemico comune cade in 3-5 colpi e nella valle si regge 6-7 errori, come deciso con Lorenzo. Pozioni e bende (30 e 15) ora curano una parte della vita e non tutta. I vecchi salvataggi riportano la vita in proporzione.
- Gameplay: l'equipaggiamento conta. Il danno del giocatore è 4 a mani nude più il bonus dell'arma (viandante +6, ferro +10, runica +16); scudi, elmo e corazza riducono il danno subito con `danno × 100 / (100 + difesa)`. Nelle zone arancioni e rosse i nemici hanno più vita e fanno più male (tabella `rischio`).
- Gameplay: chiuso un trucco trovato dal bot. Uscire e rientrare dall'accampamento non riempie più i contenitori (tornano pieni alla prima partenza dopo 5 minuti di gioco, `contenitori_secondi` in `data/spedizione/regole.json`) e non fa ricomparire i nemici appena sconfitti (solo quelli caduti da almeno 2 minuti, `attesa_ripopolamento`).
- Correzione: nell'APK mancavano i dati degli incarichi (`data/incarichi/*.json` non era tra i file esportati per Android).
- Test: nuovo `tests/test_bilanciamento.tscn` (in CI) che controlla le regole della curva su tutti i dati; un nemico nuovo senza numeri o un valore fuori curva blocca la build.
- Bot playtest: il tempo per uccisione è la mediana e non la media; il bot attacca da 2,3 m (i corpi si fermano a circa 2 m) e lascia perdere un mucchio che non riesce ad aprire. Le soglie ora bloccano la build (`SEVERO_PREDEFINITO` a true). Due soglie cambiate: chi preme solo attacco deve perdere almeno il 10% di vita al minuto (era 15: senza ripopolamento finto nella valle ci sono 8 nemici in tre minuti, quindi meno colpi presi a parità di pericolo); chi schiva può metterci fino a 10 s per nemico (era 6: da quando i colpi normali non interrompono la carica, giocare senza farsi toccare è più lento, ed è lo scambio voluto tra rischio e velocità).
- Versione: MINOR perché cambiano i numeri di gioco e il formato dei contenitori aperti nel salvataggio (i vecchi si caricano).

### Test eseguiti
- Godot 4.7.2 in locale, senza grafica: `test_bilanciamento` 93 controlli, `test_sistemi` 157, `test_combattimento` 52, `test_spedizione` 223 (nuovo: ripartire subito non riempie i contenitori), `test_spedizione_valle` 49, `test_incarichi` 60, `test_raccolta` 133, tutti ok.
- Bot playtest (180 s per stile, seme predefinito e semi 7, 42, 99 con `--severo`: tutte le soglie rispettate). Prima (main 0.15.0):

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 14 | 2.79 s | 9 | 60.0 | 1 | 4.3 | n/d | 29.0% | 3 |
| schiva | 22 | 3.36 s | 3 | 20.0 | 0 | 6.7 | n/d | 58.0% | 37 |
| raccoglitore | 12 | 4.84 s | 1 | 6.7 | 0 | 23.7 | 2.0 s (pozione_cura) | 84.0% | 22 |
| esploratore | 14 | 2.5 s | 0 | 0.0 | 0 | 12.7 | 37.4 s (bende) | 85.0% | 29 |

  Dopo:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista | Incastrato |
|---|---|---|---|---|---|---|---|---|---|
| attacco | 8 | 2.72 s | 5 | 21.7 | 0 | 2.3 | n/d | 86.0% | 36 |
| schiva | 8 | 3.1 s | 0 | 0.0 | 0 | 5.3 | n/d | 92.0% | 30 |
| raccoglitore | 6 | 4.45 s | 1 | 3.3 | 0 | 20.3 | 2.0 s (pozione_cura) | 84.0% | 28 |
| esploratore | 10 | 4.63 s | 1 | 3.3 | 0 | 16.7 | 18.2 s (lingotto_di_ferro) | 89.0% | 26 |

  Chi preme solo attacco non muore più ma perde vita a ogni scontro; i nemici uccisi sono meno perché non tornano più uscendo e rientrando dal campo, e per lo stesso motivo tutti gli stili vedono più zona.

## [0.15.1] 2026-12-05 — Android con OpenGL: più veloce sul telefono

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Android: l'APK usa il renderer Compatibility (OpenGL ES 3), come la build web, invece di Vulkan ("Mobile"). Lorenzo ha provato i due APK sul suo Oppo Reno: con OpenGL tiene 30 FPS stabili e con grafica Alta arriva a 45-50 FPS, con Vulkan scendeva sotto i 30 con Media (`project.godot`, `rendering_method.mobile`).
- AGENTS.md: la regola sul renderer dice che telefoni e web usano Compatibility.

### Test eseguiti
- APK di prova (branch `claude/prova-opengl-1796503727`, canale itch `prova-android`) confrontato da Lorenzo con quello Vulkan della 0.13.4.
- Import e test headless in locale: verdi.

## [0.15.0] 2026-12-05 — Raccolta: materiali a terra e attrezzi al banco

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay (regola di Lorenzo): alberi, rocce, vene ed erbe non mettono più i materiali nello zaino da soli. Abbattuti, lasciano un mucchio a terra (`MucchioBottino`, lo stesso di nemici e contenitori) da prendere con "interagisci" e "Prendi tutto".
- Gameplay: ricette degli attrezzi nel banco, nuova scheda "Attrezzi": accetta e piccone di rame (6 rame grezzo + 3 legno), poi di ferro (4 lingotti di ferro + 4 legno + 6 pietra; prezzi dal thread di bilanciamento). Si vede solo il prossimo livello di ogni attrezzo, quindi niente doppioni.
- Prestazioni: i cristalli delle vene (5 mesh per vena) e le forme di riserva (11 mesh per cespuglio) sono una mesh sola condivisa per tipo con materiali condivisi (il cespuglio scende da 2 a 1 draw call rispetto alla 0.13.4, sempre senza ombra); i nodi lavorano a ogni fotogramma solo subito dopo un colpo o se brillano.
- Interfaccia: `Crafting.CATEGORIES` ha "Attrezzi" (icona piccone); `Crafting.available_recipes()` chiede a `Raccolta.ricetta_utile()` quali ricette di attrezzi mostrare.
- Gameplay: i nodi abbattuti ricrescono alla partenza o al ritorno solo dopo 4 minuti di gioco (`ricrescita_secondi` in data/raccolta/nodi.json). Con l'accampamento sicuro della 0.14.0, entrare e uscire dal campo faceva ricrescere tutto subito: il bot raccoglitore abbatteva 62 nodi in 3 minuti (85 risorse al minuto).
- Scelta di versione: MINOR (cambia come si ottengono i materiali e c'è una scheda nuova nel banco); i salvataggi si caricano.

### Test eseguiti
- `tests/test_raccolta.tscn` (133 controlli, anche la ricrescita a tempo): in più il mucchio a terra dopo l'abbattimento (niente nello zaino finché non si prende), ricette visibili un livello alla volta, creazione del piccone di rame dal banco che diventa livello 2.
- `test_sistemi`, `test_combattimento`, `test_spedizione`: verdi.
- `tools/demo_raccolta_test.mjs`: abbatte il pino, controlla che il legno non entri da solo, tocca "interagisci" e "Prendi tutto" nella schermata di loot.
- Screenshot locali: banco con la scheda Attrezzi, mucchio di legna con il pulsante "Saccheggia".
- Bot playtest (180 s per stile): prima della correzione della ricrescita il raccoglitore faceva 84,7 risorse al minuto (fuori soglia 6-30); dopo 24,3, tutte le soglie rispettate.

## [0.14.0] 2026-12-05 — Nemici credibili: aggirano gli ostacoli, ricompaiono con calma, accampamento sicuro

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: i nemici non rinascono più dopo 5 secondi. I gruppi restano fissi per area e un nemico sconfitto ricompare dopo 5 minuti (dati della zona, `"nemici"` in `data/zone/*.json`), insieme al suo gruppo, solo con il giocatore lontano e il punto fuori dallo schermo; a ogni nuova spedizione la zona si ripopola. I nemici dell'ondata del corno non ricompaiono (`ricompare = false`).
- IA: mappa dei passaggi della valle costruita all'avvio (`NavigazioneNemici`, 2D, circa 6-15 ms) dal contorno della valle e dalle collisioni; i nemici aggirano alberi, rocce e lago e si scansano tra loro. Quando vedono il giocatore si fermano un attimo con un "!" e avvisano i compagni vicini, poi gli si dispongono attorno; se scappa o si allontanano troppo tornano al loro posto recuperando vita.
- Gameplay: accampamento sicuro (`"zona_sicura"` nei dati della zona, 14 m dal falò): i nemici non ci entrano e non ci inseguono. Primi gruppi deboli a circa 20 m, draugr più lontano. Manichino d'allenamento nel campo.
- Combattimento: mentre un nemico carica il colpo, solo un colpo pesante o critico lo interrompe (prima bastava premere attacco a raffica).
- Prestazioni: i nemici lontani "dormono" (niente animazioni né IA, un controllo ogni mezzo secondo).
- Versione: MINOR perché cambia il comportamento di gioco dei nemici; i salvataggi restano validi.

### Test eseguiti
- Godot 4.7.2 in locale: `tests/test_combattimento.tscn` (52 controlli ok, nuovi: aggiramento di un ostacolo, rinuncia, allerta, accampamento sicuro, manichino, carica interrotta solo dai colpi forti, ricomparsa), `test_sistemi` 135, `test_spedizione` 222, `test_raccolta` 109, tutti ok.
- `tests/misura_prestazioni.tscn`: nessun budget superato. Prove web su due telefoni (smoke, demo sistemi, demo raccolta) ok; screenshot controllati.
- Bot playtest (180 s per stile), prima (main 0.13.5) e dopo:
  attacco 53 uccisioni a 0,92 s, 3 colpi subiti → 34 a 4,53 s, 25 colpi subiti e 5 morti (premere a raffica non interrompe più la carica);
  schiva 38 a 1,54 s → 16 a 3,02 s; raccoglitore 47,3 → 88,7 risorse al minuto (nessun nemico lo raggiunge al campo);
  esploratore zona vista 63% → 86%. Fuori soglia: raccoglitore risorse al minuto (era già fuori su main); i numeri li sistema il bilanciamento.
- Bot playtest: l'esploratore salta una tappa dopo 8 s se non la raggiunge (restava incastrato tra le bancarelle del campo; su main lo "liberavano" i nemici che entravano nell'accampamento).


## [0.13.5] 2026-12-05 — Bot playtest: un bot gioca la valle e misura il bilanciamento

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
Strumenti (nessun file di gioco toccato, PATCH):
- `tools/bot_playtest/`: un bot gioca la prima zona con gli stessi comandi del giocatore, in quattro stili
  (`attacco` preme solo attacco, `schiva` rotola via dalle zone rosse e beve pozioni, `raccoglitore` abbatte i nodi,
  `esploratore` attraversa la zona e apre quello che trova). Fruga il bottino a terra con "Prendi tutto" e chiude le
  schermate che aprono una pausa. Simula 12 minuti di gioco in circa 40 secondi.
- Report in Markdown e JSON: uccisioni, tempo per uccisione, colpi e danni subiti, morti, risorse al minuto,
  tempo per avere i materiali della prima ricetta, parte di zona vista, volte in cui resta incastrato.
- Soglie di bilanciamento in `tools/bot_playtest/soglie.json`. Per ora sono avvisi: diventano bloccanti quando il
  bilanciamento centralizzato sarà su main.
- CI: workflow `Bot playtest` a ogni push che tocca `scripts/`, `scenes/` o `data/`, avviabile anche a mano.
- `AGENTS.md`: chi tocca gameplay o bilanciamento esegue il bot prima e dopo e riporta le due tabelle.

### Test eseguiti
- Bot sulla 0.13.0, 180 secondi per stile, stesso risultato in locale a ogni esecuzione con lo stesso seme:

| Stile | Uccisioni | Tempo per uccisione | Colpi subiti | Danni al minuto (% vita) | Morti | Risorse al minuto | Primo crafting | Zona vista |
|---|---|---|---|---|---|---|---|---|
| attacco | 55 | 0,79 s | 1 | 6,7 | 0 | 25,0 | 30 s | 34% |
| schiva | 32 | 2,0 s | 2 | 13,3 | 0 | 19,3 | 48 s | 25% |
| raccoglitore | 36 | 1,82 s | 1 | 6,7 | 0 | 52,7 | 10 s | 44% |
| esploratore | 32 | 1,64 s | 3 | 20,0 | 0 | 18,0 | 31 s | 67% |

- Fuori soglia, come atteso prima del bilanciamento: chi preme solo attacco uccide in meno di un secondo e non
  subisce quasi niente; il raccoglitore incassa troppe risorse al minuto.
- Test headless del gioco invariati e verdi in CI.
## [0.13.4] 2026-12-05 — Prestazioni: 30 FPS stabili sul telefono

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- FPS: sul telefono il limite parte da 30, perché 30 fissi sono più fluidi di un valore che balla tra 25 e 50. Si può rimettere 60 da Opzioni. La scelta si salva con una chiave nuova, quindi chi aveva 60 dalla 0.12 riparte da 30 una volta.
- Ritmo dei fotogrammi nel browser: il Godot alleggerito ora rispetta il limite FPS con 4 ms di margine e senza raffiche di recupero, così niente fotogrammi da 50 ms quando il limite è 30 (`tools/template/ritmo_fotogrammi.py`, applicato da `compila_web.sh`).
- Risoluzione dinamica: se per 1,5 s gli FPS restano sotto l'88% del limite, la scena 3D si disegna più piccola, a passi del 10% fino al 60% della scala del preset. Torna su quando c'è margine, con una pausa che raddoppia se oscilla. Il contatore FPS mostra la percentuale 3D.
- Ombre con grafica Media: fanno ombra solo gli oggetti entro 30 m dal punto inquadrato (prima valeva solo per i gruppi di alberi) e lunghi almeno 1,1 m. Armi, secchi, cespugli e particelle non fanno ombra.
- Cespugli di erbe: una mesh condivisa con 2 superfici e senza ombra, invece di 11 primitive con materiali propri (da 22 a 2 draw call ciascuno).
- Scatti al primo colpo: all'avvio della valle vengono disegnati per 4 fotogrammi, sotto il terreno, gli effetti di combattimento (particelle normali e additive, indicatore d'attacco, velo dei colpi), così i loro shader sono già compilati (`RiscaldamentoShader`).
- Misure a 1280x720, con l'interfaccia leggera della 0.13.1: Media da 381 a 194 draw call in tutto (scena 3D da 266 a 157, triangoli da 188k a 133k); Alta da 410 a 285; Bassa da 213 a 116.
- Budget più stretti in `tools/budget.json`, per non perdere il guadagno: draw call 3D con Media avviso 190 e massimo 260 (prima 220/320), con Bassa 100/150 (prima 120/200), massimo con Alta 350 (prima 400); interfaccia 50/100 (prima 80/160).

### Test eseguiti
- `tests/misura_prestazioni.tscn` (xvfb): budget superati 0, numeri sopra.
- test_sistemi, test_raccolta, test_combattimento, test_spedizione, test_spedizione_valle, test_incarichi: verdi.
- Export web e `tools/smoke_test.mjs` in locale: verde. Nei log compare la risoluzione dinamica, che scende al 60% perché il Chromium della prova fa 1-8 FPS.

## [0.13.3] 2026-12-05 — Pubblicazione subito dopo il merge e APK di prova dai branch

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
Build e prove (`.github/workflows/build-web.yml`):
- Main riusa la build del branch: se il merge ha lo stesso contenuto del branch già provato, il job `pubblica-veloce`
  carica su itch.io la sua build web e il suo APK circa un minuto dopo il merge, senza aspettare quella di main.
  Altrimenti main pubblica la sua build dopo test headless, budget e APK. Le prove nel browser su main girano
  dopo e non bloccano più la pubblicazione (scelta di Lorenzo).
- APK di prova dai branch: con `[prova-telefono]` nel messaggio del commit (o a mano) l'APK va su itch.io nel canale
  `prova-android`, firmato con la stessa chiave di anteprima, così si installa sopra quello pubblicato.
- Godot alleggerito per il web: dopo la prima compilazione va in una pre-release della repo
  (`template-web-<versioni>-<hash>`) e tutti i branch e main lo scaricano da lì invece di ricompilarlo.
- La prova della spedizione nel browser gira un telefono per job (era la più lunga: da 6 a circa 3 minuti).
- Per consumare meno minuti di Actions la CI non gira più a ogni push: solo sulle PR non in bozza, su main e a mano.
  La misura di draw call e triangoli ha un job suo, in parallelo all'export web, che non scarica più i modelli
  ufficiali di Godot (1 GB): il controllo di una PR dura circa 2 minuti.

AGENTS.md: tabella aggiornata, PR in bozza mentre si lavora e prove in locale, merge di branch allineati a main,
come chiedere l'APK di prova.

### Test eseguiti
- Run del branch con `[prova-browser]` e `[prova-telefono]`: tutti i job verdi in 8 minuti (19:45-19:53), spedizione
  divisa in due job da 3 minuti, APK pubblicato nel canale `prova-android`.
- Run della PR con i nuovi trigger: vedi la PR.

## [0.13.2] 2026-12-05 — CI più veloce e APK da installare sul telefono

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
Build e prove (`.github/workflows/build-web.yml`):
- Sui branch la CI fa solo import, test headless, export web, budget di peso e draw call e APK: circa 5 minuti invece di 26.
- Le prove nel browser (Playwright) girano in job paralleli, uno per prova e uno per telefono nello smoke test:
  su main sempre, sui branch a mano o con `[prova-browser]` nel messaggio del commit. Su main la run passa da circa 26 a circa 12 minuti.
- Un push nuovo sullo stesso branch cancella la run superata (non su main e mai a metà della compilazione del template).
  I push di sola documentazione non lanciano la build. Cache per l'import di Godot e per Playwright.
- Su main l'APK Android va su itch.io nel canale `android`, firmato con una chiave di anteprima sempre uguale
  (in cache), così si installa sopra la versione precedente senza perdere i salvataggi.
- `tools/smoke_test.mjs`: la variabile `TELEFONI` sceglie su quali telefoni provare.

Gioco:
- Nell'APK di anteprima il contatore FPS parte acceso (feature `anteprima` del preset Android); si spegne da Opzioni.

AGENTS.md: tabella di cosa gira dove, come lanciare a mano le prove nel browser e quando sono obbligatorie prima del merge.

### Test eseguiti
- Run completa sul branch con `[prova-browser]` (tutti i job tranne pubblicazione e rilascio): 8,5 minuti invece di 26
  (web 2,7 min, android 1 min, prove nel browser in parallelo 2,5-5 min). Screenshot controllati nel branch `anteprime`.
- La demo dei sistemi è fallita una volta sul telefono allungato ("scelta_1" non trovato in tempo: il dialogo compare in
  ritardo con il 3D a 1-3 FPS) e al secondo tentativo è passata: la prova ha attese fisse, da rendere più robusta.

## [0.13.1] 2026-12-05 — Interfaccia più leggera da disegnare

- Prestazioni: l'interfaccia di gioco passa da 115 a 37 draw call (con grafica Bassa ora pesava più della valle 3D). Minimappa e joystick non ricalcolano più decine di cerchi e archi a ogni fotogramma: fondo, anello, punti e freccia sono immagini disegnate una volta da `tools/genera_ui.py`, che il motore raggruppa. La minimappa si aggiorna 5 volte al secondo invece che a ogni fotogramma.
- Prestazioni: con lo zaino aperto la valle 3D smette di essere disegnata (da circa 310 a 61 draw call): dietro il pannello resta una foto della scena, e il 3D riparte appena lo zaino si chiude, in qualunque modo.
- Aspetto invariato: stessi colori e forme di prima.
- Versione: PATCH perché è un miglioramento delle prestazioni senza funzioni nuove.

### Test eseguiti
- `tests/misura_prestazioni.tscn` in locale (Compatibility, 1280×720): interfaccia 37 draw call (prima 115), valle Bassa 93. Misura a parte con lo zaino aperto: 61 draw call, 3D riacceso alla chiusura.
- `tests/test_sistemi.tscn`, `test_combattimento`, `test_spedizione`, `test_raccolta`, export web e `tools/smoke_test.mjs` in locale; schermate di minimappa, joystick e zaino guardate.

## [0.13.0] 2026-12-05 — La spedizione nella valle: forzieri, corno, bottino da saccheggiare e incarichi

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
Spedizione nella valle:
- Gameplay: il ciclo della spedizione si gioca nella valle. Uscendo dall'accampamento parte la spedizione; rientrando a piedi o col corno i materiali raccolti passano in magazzino e compare il riepilogo del bottino.
- Contenitori: tre sacchi del viandante lungo la strada, un sarcofago tra gli abeti a ovest e il forziere dello jarl in fondo a est (più rischiosi, bottino migliore). Vicino a un contenitore compare il pulsante "Apri": gli oggetti escono uno dopo l'altro e si raccolgono passandoci vicino. Si riempiono di nuovo a ogni spedizione.
- Corno: alla pietra runica a sud-est si suona il corno. Arrivano tre draugr e bisogna resistere 12 secondi dentro il cerchio di luci; poi la barca riporta all'accampamento. Allontanandosi troppo a lungo l'estrazione si interrompe.
- Caduta: il giocatore caduto avvisa il ciclo della spedizione. Nelle zone non protette resta un sacco a terra nel punto della caduta, da riprendere con "Riprendi il sacco". La valle è zona protetta: lì non si perde niente.
- Interfaccia provvisoria: pulsante per interagire sopra quello d'attacco, conto alla rovescia della barca e messaggi di partenza, ritorno e caduta. Si fanno da parte da soli quando l'Hud nuovo ha il suo pulsante "interagisci".
- Modelli: contenitori, pietra e sacco sono segnaposto semplici, da sostituire con i modelli veri.
- Demo: `?scena=demo_spedizione` nella build web porta subito a un sacco e poi alla pietra del corno.

Bottino e forzieri:
- Regola nuova: niente entra più nello zaino da solo. I nemici lasciano a terra i loro resti e i
  contenitori il loro contenuto (`MucchioBottino`): ci si avvicina e si preme "Saccheggia". Quello che
  non entra nello zaino resta lì. La luce del mucchio ha il colore dell'oggetto più raro.
- Interfaccia: schermata di loot nello stile del nuovo zaino, con gli oggetti nel colore della rarità,
  un tocco per prenderne uno, "Prendi tutto" e "Lascia". Il gioco resta in pausa mentre è aperta.
- Gameplay: i nemici sconfitti lasciano oggetti dalle loro tabelle (`data/bottino/nemici.json`, una per
  nemico, col rischio della zona e la protezione dalla sfortuna): non sempre, ma spesso, e ogni tanto
  qualcosa di raro. I nemici richiamati dal corno continuano a non lasciare niente.
- Gameplay: sette tipi di contenitore, ognuno con forma, colori e luce suoi (`aspetto` in
  `data/bottino/contenitori.json`): cassa di legno, sacco del viandante, forziere dello jarl, sarcofago,
  altare runico, scrigno runico (vuole la chiave della cripta, che non si consuma e si trova nei
  sarcofagi) e forziere del boss. Più il contenitore vale, più la luce è alta.
- Gameplay: aprendo un contenitore si fruga un attimo (il coperchio sobbalza, di più nei contenitori
  importanti), poi il contenuto si prende. Senza chiave il pulsante dice cosa serve.
- Grafica: colori della rarità (bianco, blu, viola, oro) per luce del mucchio e scritte alla raccolta,
  con scintille e vibrazione più forte per gli oggetti rari.
- Mondo: nella valle due casse di legno e uno scrigno runico accanto al sarcofago.

Incarichi e reputazione:
- Gameplay (sistemi, ancora senza schermata): nuovo autoload `Incarichi`. Gli abitanti dell'accampamento danno incarichi brevi legati a un luogo, al massimo 3 attivi insieme: portare oggetti, aprire un certo contenitore, tornare da una spedizione (anche "col corno").
- Reputazione: ogni abitante ha 5 livelli di fiducia che salgono consegnando i suoi incarichi; ogni livello può sbloccare ricette o servizi (per ora come flag).
- Primi contenuti: Hjalda la fabbra (legna e ferro, il sarcofago, il forziere dello jarl) e Sigrun la cacciatrice (pelli, il richiamo del corno, che premia con una sacca e quindi un posto sicuro in più).
- Dati: `data/incarichi/incarichi.json` e `data/incarichi/abitanti.json`. I test rifiutano incarichi lunghi (più di 10 oggetti o 3 ripetizioni): niente grind.
- Dialoghi: le azioni `incarico_accetta` e `incarico_consegna` e i flag `incarico:<id>` permettono di dare e chiudere incarichi parlando. Nuovo dialogo di Sigrun.
- Salvataggi: formato 3 con migrazione; i salvataggi precedenti si caricano.
- Correzione: `GameState.set_flag()` e `has_flag()` non danno più errore con flag di testo; nuovo `clear_flag()`.
- MINOR perché aggiunge meccaniche visibili; i salvataggi precedenti si caricano (formato 3 con migrazione).

### Test eseguiti
- `tests/test_spedizione.tscn` (222 controlli), `test_spedizione_valle.tscn` (49), `test_combattimento.tscn`
  (32), `test_incarichi.tscn` (60), `test_sistemi.tscn` (50): tutti verdi in locale.
- Immagine di prova con i sette contenitori e tre rarità di bottino affiancati, guardata a mano.
- `tests/test_incarichi.tscn` (in CI): dati validi, consegna, obiettivi di spedizione, limite di 3, abbandono, reputazione e livelli, aggancio ai dialoghi, salvataggio.
- `tests/test_sistemi.tscn` controlla anche il nuovo dialogo; gli altri test restano verdi.
- `tests/test_spedizione_valle.tscn` (36 controlli, in CI) nella valle vera: partenza, contenitore, corno con ondata e interruzione, ritorno a piedi, caduta in zona protetta e non, sacco da riprendere.
- `tools/demo_spedizione_test.mjs` (in CI) su due telefoni simulati: apre un sacco, suona il corno, resiste e torna; cinque screenshot per telefono.
- `tests/test_spedizione.tscn`, `test_sistemi` e `test_combattimento` verdi; prova nel browser della CI.

## [0.12.0] 2026-12-05 — Prestazioni: grafica regolabile, contatore FPS, gioco più leggero

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Opzioni: nuove voci Grafica (Bassa/Media/Alta), Limite FPS (30/60) e Mostra FPS, salvate. Al primo avvio su telefono (app o browser) la grafica parte da Bassa, sul computer da Media.
- Grafica: i preset (`scripts/systems/qualita_grafica.gd`, figlio di `Impostazioni`) regolano da soli ombre del sole (spente, una fascia, due fasce morbide), ombre degli alberi solo vicino al giocatore con Media, distanza di disegno, densità di erba e sassi, particelle, risoluzione della scena 3D, antialiasing, livelli di dettaglio e bagliore. La scala 3D non la decide più `valle.gd`.
- Contatore FPS in alto (FPS, millisecondi, draw call, triangoli e preset) per misurare sul telefono.
- Peso del web: Godot alleggerito, compilato in CI senza i moduli che il gioco non usa (`tools/template/`, job `template-web`, in cache): il motore passa da 39,5 a circa 30,5 MB. Le texture si esportano solo nei formati per telefono (ETC2/ASTC): il pacchetto dei dati scende di circa 8 MB.
- Build: nuovo job `android` che crea a ogni push un APK arm64 di prova (firmato con chiave usa e getta, scaricabile dagli artifact) e ne controlla il peso.
- Budget in CI (`tools/budget.json`): peso della build web, del pacchetto dati e dell'APK; draw call e triangoli della valle per ogni preset (`tests/misura_prestazioni.tscn`). Sopra la soglia di avviso compare un avviso, sopra il massimo la build fallisce. Regole per tutti in AGENTS.md.

### Test eseguiti
- Test di sistemi, combattimento, spedizione e raccolta: verdi in locale.
- `tests/misura_prestazioni.tscn` in locale (1280x720): alta 343 draw call / 295k triangoli, media 314 / 195k, bassa 147 / 60k.
- Prova automatica in locale con il Godot alleggerito: verde; ora accende il contatore e cambia la grafica dalle Opzioni. Screenshot controllati (testi, valle, personaggi).

## [0.11.0] 2026-12-05 — Interfaccia nordica: HUD, zaino con equipaggiamento e banco da lavoro
- Interfaccia: nuovo stile nordico invernale su tutte le schermate, con cornici di ferro e filo d'oro, borchie a rombo, pulsanti in rilievo e due caratteri con licenza OFL (Cinzel per i titoli, Alegreya Sans per i testi). Cornici e 38 icone sono disegnate dal progetto (`tools/genera_ui.py`, `tools/genera_icone.py`).
- HUD: medaglione con vita (e barra del vigore che compare quando il combattimento la aggiunge), minimappa rotonda con nord, nemici e punti d'interesse, pulsanti zaino e menu in alto a destra; in basso a destra attacco grande con schivata (se c'è l'azione `dodge`), pozione rapida con il numero di pozioni e "interagisci", che compare solo vicino a qualcosa con cui interagire. Joystick ridisegnato nello stesso stile.
- Zaino: nuova schermata con equipaggiamento indossato (arma, scudo, elmo, corazza, stivali, amuleto, sacca) e bonus di attacco e difesa, griglia degli oggetti con quantità, dettagli e pulsante Usa / Indossa / Togli. Si apre dal pulsante in alto, con I o Tab, e mette in pausa.
- Banco da lavoro: seconda scheda dello zaino, con ricette per categoria (Pozioni, Armi, Armature, Materiali), ingredienti con quello che manca in rosso e pulsante Crea. Le 7 ricette sono file in `data/recipes/`; all'accampamento c'è un punto "Forgia" che apre il banco.
- Oggetti: 5 oggetti nuovi (lingotto di ferro, bende, ascia di ferro, scudo di betulla, corazza di pelle) e un'icona per ogni oggetto, anche per quelli della spedizione. Le ricette usano i materiali del documento di design (erbe, legno, ferro grezzo, pelle di lupo). I materiali non vengono regalati: "Nuova partita" dà solo 2 pozioni, il resto si trova con il bottino e la raccolta. Icone anche per attrezzi e materiali della raccolta (pietra, rame grezzo, accette, picconi).
- Menu iniziale, pausa, opzioni e dialoghi rifatti con il nuovo tema (pulsante principale d'oro, titoli in Cinzel, ornamenti).
- Codice: lo zaino indossa e toglie i pezzi con l'autoload `Spedizione` (0.7.0); nuovi `RecipeData` e `Crafting`, campi `attack_bonus` e `defense_bonus` su `ItemData`; azioni `interagisci` (E) e `inventory` (I, Tab). Guida aggiornata in `docs/sistemi.md`.
- Versione: MINOR perché aggiunge schermate e una meccanica (creazione degli oggetti). I salvataggi della 0.10 si caricano. Il pulsante di schivata e la pozione rapida del combattimento ora sono quelli dell'Hud nuovo.

### Test eseguiti
- Godot 4.7.2 in locale: import, `tests/test_sistemi.tscn` (con i nuovi controlli sulle ricette), `tests/test_combattimento.tscn`, `tests/test_spedizione.tscn`, export web, schermate guardate con il renderer Compatibility a 1280×720 e 1520×720.
- `tools/smoke_test.mjs` esteso: oltre a opzioni, attacco, joystick e pausa apre lo zaino, sceglie un oggetto, va al banco e sceglie una ricetta, su telefono allungato e 16:9. I pulsanti ora li comunica il gioco (`PuntiProva`), così la prova non dipende dalle posizioni scritte a mano.

## [0.10.0] 2026-12-05 — Raccolta: alberi, rocce, vene di minerale ed erbe

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: nella valle ci sono 17 nodi da raccogliere (pini, un pino antico, rocce, vene di rame e di ferro, erbe di brina). Si colpiscono con il pulsante d'attacco: il personaggio si gira da solo verso il nodo vicino. Pochi colpi (3 per albero o roccia, 1 per le erbe), resa generosa, i materiali schizzano fuori e volano nello zaino.
- Gameplay: colpo a tempo. Dopo ogni colpo si accende un punto dorato sul nodo; colpendo mentre brilla il colpo è critico (doppio) e il nodo dà un pezzo in più.
- Gameplay: vene luminose (circa una su quattro a ogni spedizione) che rendono il doppio e possono dare un frammento runico. I nodi ricrescono a ogni partenza e ritorno.
- Gameplay: attrezzi a livelli (pietra, rame, ferro) per accetta e piccone. Servono per i nodi più duri (la vena di ferro vuole il piccone di rame, "Serve: ..." sul nodo) e fanno abbattere tutto con meno colpi. Un attrezzo creato diventa un livello permanente e non occupa lo zaino.
- Dati: `data/raccolta/nodi.json` (tipi di nodo, attrezzi, regole), nuovi oggetti `pietra`, `rame_grezzo`, `accetta_di_rame`, `accetta_di_ferro`, `piccone_di_rame`, `piccone_di_ferro`.
- Audio: primi suoni del gioco (colpi d'accetta e di piccone, erbe, crolli, critico), sintetizzati da `tools/genera_suoni.py` (nessuna licenza di terzi), Ogg Vorbis, 44 KB in tutto.
- Grafica: i nodi usano i modelli realistici della 0.9.0 (pini e rocce) con la stessa neve della valle (`Valle.mesh_innevata()`, nuova funzione pubblica) e cristalli colorati sulle vene.
- Documentazione: `docs/raccolta.md`. Demo `?scena=demo_raccolta`.
- Scelta di versione: MINOR perché è una meccanica nuova (0.9.0 è dei modelli realistici); i salvataggi vecchi si caricano (gli attrezzi partono dal livello 1).

### Test eseguiti
- `tests/test_raccolta.tscn` (nuovo, 109 controlli): dati validi, livelli e danno, attrezzi creati che diventano livelli, resa con critico e vene luminose, ricrescita alla partenza, nodo in scena (colpo a raffica senza critico, colpo a tempo critico, abbattimento, attrezzo insufficiente), scene delle zone: tutti verdi.
- `test_sistemi`, `test_combattimento`, `test_spedizione`: verdi.
- Screenshot locali della demo (xvfb, renderer Compatibility): pino colpito, critico, abbattuto, legno raccolto.
- CI: nuovo `tools/demo_raccolta_test.mjs` (abbatte il pino con il pulsante d'attacco su due telefoni simulati).

## [0.9.1] 2026-12-05 — Personaggi più leggeri da disegnare

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Prestazioni: ogni personaggio è ora una sola mesh con 5 superfici (vestiti, mani, testa, capelli, occhi) invece di 14-18 pezzi separati. Su telefono ogni pezzo era una chiamata di disegno, due con le ombre: con il giocatore e otto nemici le chiamate per i personaggi scendono a meno della metà.
- Versioni alleggerite automatiche (LOD) dei personaggi per quando sono piccoli sullo schermo.
- `tools/crea_personaggi.gd`: unisce i pezzi su un'unica pelle condivisa (`mesh/pelle.res`), riportando testa e capelli sulla posa di riposo dei vestiti. L'aspetto non cambia.
- PATCH perché non cambia niente nel gioco, solo quanto costa disegnarlo.

### Test eseguiti
- Godot 4.7.2 in locale: personaggi guardati in posa di attacco, corsa e da vicino con il renderer Compatibility: nessuna deformazione rispetto a prima.
- `tests/test_sistemi.tscn`, `tests/test_combattimento.tscn`, `tests/test_spedizione.tscn` verdi; prova nel browser della CI.
- Non verificato: il guadagno in fotogrammi al secondo su un telefono vero.

## [0.9.0] 2026-12-05 — Personaggi e ambiente realistici
- Grafica: via i modelli cartoon a testa grossa. Il protagonista è un guerriero nordico con proporzioni reali (cuoio, spallaccio, capelli lunghi e barba, spada e scudo); i nemici sono draugr dalla pelle livida e dagli occhi accesi, uno con ascia e scudo e uno incappucciato più svelto. Modelli Quaternius (CC0): Universal Base Characters + Modular Character Outfits - Fantasy.
- Animazioni: 36 animazioni condivise da tutti i personaggi (Universal Animation Library 1 e 2): corsa, tre fendenti, colpo subito, caduta, camminata da non morto, rialzarsi dalla neve, più schivata, parata e uso oggetti pronte per il combattimento.
- Ambiente: pini e alberi spogli a grandezza naturale con neve sulle fronde, massi, sassi e ciuffi d'erba secca (Stylized Nature MegaKit); accampamento rifatto con riparo, carro, botti, rastrelliera, stendardo, incudine, fantoccio e braciere di pietre (Fantasy Props MegaKit, Poly Haven).
- Terreno: neve e roccia con texture fotografiche di Poly Haven al posto dei colori calcolati.
- Telecamera più vicina, perché i personaggi ora sono alti come una persona vera.
- Codice: `ModelloPersonaggio` ha le tabelle `alias` e `ritmo`, così gli script di gioco non cambiano quando cambia il modello. Nuovi `tools/prepara_asset.py` e `tools/crea_personaggi.gd` per rifare i modelli dai pacchetti scaricati.
- Prestazioni: alberi e rocce divisi in riquadri (quelli fuori schermo non vengono disegnati), texture ridotte a 512-1024 px e compresse per la scheda grafica. Il download della build web passa da circa 45 a circa 63 MB (40 sono il motore).
- Con il combattimento della 0.6.0: i nomi delle nuove animazioni sono impostati nei campi esportati di giocatore e nemici (schivata `Roll`, rialzata `LayToIdle`), tempi dei colpi tarati sulle nuove animazioni.
- Versione: MINOR perché cambia tutto l'aspetto del gioco; regole e salvataggi sono gli stessi.

### Test eseguiti
- Godot 4.7.2 in locale: import, export web, scena guardata con il renderer Compatibility prima e dopo.
- `tools/smoke_test.mjs` su telefono allungato e 16:9: nessun errore, nemico colpito, personaggio che si sposta; screenshot controllati.
- Non verificato: i fotogrammi al secondo su un telefono vero (da provare sulla pagina itch.io).

## [0.8.1] 2026-12-05 — Design: struttura del mondo ibrida

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Documentazione: `docs/design.md` descrive la struttura del mondo decisa da Lorenzo. Fuori alla Frostborn: accampamento e mappa del mondo con zone verdi (sicure, risorse base, aperte dall'inizio), arancioni, rosse e speciali (dungeon). Dentro ogni zona alla Gray Zone Warfare: rischio che cresce dai bordi al centro, stanze a chiave, più estrazioni col corno, mappa da scoprire, avamposti in futuro. Mappa del mondo illustrata con viaggio istantaneo e senza energia, sotto-dungeon dentro le zone, architettura guidata dai dati. Mappe piccole caricate separatamente anche per l'ottimizzazione. Roadmap aggiornata.
- Versione: PATCH perché cambia solo la documentazione.

### Test eseguiti
- Build web e prova automatica su due telefoni in CI (nessuna modifica al gioco); screenshot controllati.

## [0.8.0] 2026-12-05 — Bottino dei contenitori e smontaggio

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay (sistemi, ancora senza scene): tabelle di bottino per tipo di contenitore in `data/bottino/contenitori.json`. Sacco del viandante (materiali comuni), forziere dello jarl (equipaggiamento), sarcofago (ossa e rune), altare runico (frammenti).
- Ogni contenitore ha oggetti garantiti più alcuni tiri a sorpresa: nessuna apertura è a mani vuote. Le voci rare escono più spesso nelle zone rischiose e alcune solo da un certo rischio in su.
- Protezione dalla sfortuna: ogni apertura senza niente di raro alza la probabilità della successiva, e dopo un certo numero il raro è garantito.
- `Spedizione.apri_contenitore()`: lo stesso contenitore non si apre due volte nella stessa spedizione e si riempie di nuovo alla partenza successiva.
- Smontaggio: `Spedizione.smonta()` trasforma un oggetto nei suoi materiali (campo `smontaggio` dell'oggetto). In spedizione serve posto nello zaino, all'accampamento il resto va in magazzino.
- Oggetti: nuovo campo `rarita` (comune, raro, epico, leggendario) con il suo colore. Nuovi materiali (legno, erbe, osso di draugr, frammento runico, acciaio stellare) e pezzi (elmo di ferro, amuleto del corvo).
- MINOR perché aggiunge meccaniche; i salvataggi restano validi.

### Test eseguiti
- `tests/test_spedizione.tscn` (174 controlli, in CI): tabelle valide, stesso seme stesso bottino, più rischio più rari, raro garantito dopo la sfortuna, contenitori, smontaggio, salvataggio.
- `tests/test_sistemi.tscn` e `tests/test_combattimento.tscn` verdi; prova nel browser della CI.

## [0.7.0] 2026-12-05 — Ciclo della spedizione: stato, magazzino, posti sicuri e caduta

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay (sistemi, ancora senza schermate): nuovo autoload `Spedizione` con il cuore del ciclo di gioco. Tiene la fase (accampamento, in spedizione, corno suonato), la zona, lo zaino della spedizione a posti limitati, il magazzino dell'accampamento, l'equipaggiamento indossato e i posti sicuri.
- Caduta: fuori dalle zone protette si perdono zaino e pezzi indossati, tranne la sacca sicura e i pezzi protetti. Tutto finisce in un sacco da recuperare tornando sul posto; una nuova caduta lo sostituisce. La valle innevata, prima zona, resta protetta.
- Posti sicuri: uno dall'inizio, altri con le sacche indossate (nuova "Sacca di pelle"). Un posto protegge uno slot della sacca oppure un pezzo indossato.
- Corredo base: chi resta senza arma riceve gratis l'"Ascia del viandante", che non vale niente e non si perde.
- Ritorno: completata l'estrazione i materiali passano da soli in magazzino e si ottiene il riepilogo del bottino della spedizione.
- Dati: zone in `data/zone/*.json` (rischio, protezione dalla perdita), regole in `data/spedizione/regole.json`. Gli oggetti hanno i nuovi campi `equip_slot` e `posti_sicuri`.
- Salvataggi: il nuovo stato si salva con il resto (formato 2); i salvataggi precedenti si caricano e partono dallo stato iniziale della spedizione.
- Documentazione: `docs/spedizione.md` con comandi e segnali per interfaccia e scene.
- MINOR perché aggiunge una meccanica; nessun salvataggio si rompe.

### Test eseguiti
- `tests/test_spedizione.tscn` (116 controlli, in CI): partenza, corno, ritorno con deposito, magazzino, equipaggiamento, posti sicuri, caduta e recupero del sacco, zona protetta, salvataggio e salvataggio vecchio.
- `tests/test_sistemi.tscn` e `tests/test_combattimento.tscn` ancora verdi; prova nel browser della CI.

## [0.6.0] 2026-12-05 — Combattimento vero: danni, schivata, caduta e bottino

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Gameplay: i nemici feriscono. Prima di colpire si fermano, lampeggiano e mostrano una zona rossa a terra che si riempie: uscendone o rotolando il colpo va a vuoto. Colpiti mentre caricano si interrompono, poi per un po' incassano senza fermarsi.
- Gameplay: schivata con rotolata (pulsante a sinistra dell'attacco, Shift/K su PC) e breve invulnerabilità; un colpo evitato mostra "Schivato!".
- Gameplay: il terzo fendente di fila è un colpo pesante (doppio danno); colpi critici casuali.
- Gameplay: dopo un colpo subito il giocatore è protetto per un attimo; a vita zero compare "Sei caduto" e si torna al falò con la vita piena, senza perdere niente, mentre i nemici tornano al loro posto per qualche secondo.
- Gameplay: i nemici sconfitti lasciano bottino (ferro grezzo, a volte una pozione) che vola nello zaino passandoci vicino; pulsante di pozione rapida (Q su PC) con il numero di pozioni.
- Feedback: numeri di danno, lampi colorati, breve fermo immagine e scossa della telecamera sui colpi, vibrazione.
- Codice: nomi delle animazioni e tempi del giocatore e dei nemici diventano campi esportati, così i modelli nuovi si configurano nelle scene; nuovi file in `scripts/combattimento/` e `scenes/combattimento/`; azioni `dodge` e `use_potion`.
- Versione: MINOR perché è una nuova meccanica di gioco; i salvataggi vecchi restano validi.

### Test eseguiti
- Godot 4.7.2 in locale: import, `tests/test_sistemi.tscn` (48 controlli ok) e nuovo `tests/test_combattimento.tscn` (31 controlli ok: danni, invulnerabilità, schivata, preavviso e colpo nemico, interruzione, bottino, pozione, caduta e ritorno).
- Export web e `tools/smoke_test.mjs` esteso con il pulsante di schivata, su telefono allungato e 16:9: nessun errore, nemico colpito e sconfitto, schivata partita, bottino raccolto; screenshot controllati, schermata "Sei caduto" guardata con il renderer Compatibility.

## [0.5.2] 2026-12-05 — Documento di design del ciclo di gioco

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Documentazione: nuovo `docs/design.md` con pilastri, ciclo di gioco di 5-15 minuti e meta-loop, ritmo delle ricompense, progressione senza livelli (equipaggiamento, abilità, rune), 8-10 materiali e crafting istantaneo, struttura delle zone (punti di interesse, segreti, eventi), meccaniche prese e scartate da Gray Zone Warfare (incarichi e reputazione, bottino per luogo, chiavi, smontaggio, uscita col corno, zaino recuperabile), cosa prendere da Frostborn e cosa evitare, monetizzazione senza pay-to-win, roadmap.
- Documentazione: decisioni di Lorenzo del 05/12 (niente livelli per ora, alla morte si perde l'equipaggiamento tranne le sacche sicure, singolo giocatore con possibile online, edifici fissi) e domande ancora aperte.
- Versione: PATCH perché cambia solo la documentazione, il gioco è identico.

### Test eseguiti
- Build web e prova automatica su due telefoni in CI (nessuna modifica al gioco); screenshot controllati.

## [0.5.1] 2026-12-05 — Atmosfera più cupa e neve morbida

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: il terreno non è più a facce piatte ma liscio, con neve a cumuli e grana fine, roccia venata sulle pareti ripide e riva bagnata (`assets/shaders/terreno_neve.gdshader`, senza texture da scaricare).
- Grafica: palette più fredda e meno satura, cielo e foschia più scuri e vicini, sole più basso e caldo, ombre più morbide, alone attorno al falò.
- Grafica: pini più alti e scuri, rocce e montagne più grigie, fiocchi di neve più piccoli; telecamera un po' più lontana e meno deformata.
- Versione: PATCH perché è solo un ritocco dell'aspetto, senza novità di gioco. I modelli dei personaggi sono ancora quelli stilizzati: la sostituzione con modelli realistici è il passo successivo.

### Test eseguiti
- Godot 4.7.2 in locale: import, export web, scena guardata con il renderer Compatibility prima e dopo.
- `tools/smoke_test.mjs` su telefono allungato e 16:9: nessun errore, nemico colpito, personaggio che si sposta; screenshot controllati.

## [0.5.0] 2026-12-05 — Il gioco diventa 3D: valle innevata con telecamera dall'alto

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Grafica: il prototipo 2D a riquadri è sostituito da una valle innevata in 3D stilizzato, con telecamera inclinata che segue il personaggio, sole basso con ombre, nevicata, foschia in lontananza, lago in parte ghiacciato, montagne tutto attorno e un accampamento con falò.
- Personaggi: protagonista con ascia e scudo animato (attesa, corsa, tre attacchi, colpo subito, caduta); nemici draugr e draugr minore che vagano, inseguono, menano un colpo, arretrano quando colpiti, crollano e si rialzano dalla neve.
- Gameplay: stessi comandi (joystick e pulsante d'attacco). Il colpo arriva a metà del gesto, fa tremare la telecamera e vibrare il telefono; alberi, rocce, oggetti e lago bloccano il passaggio; un albero davanti al personaggio diventa trasparente in quel punto.
- Codice: base comune `Personaggio` (vita, contraccolpo, `take_damage`) e stati per giocatore e nemici, pronti per danni, schivata, morte e ritorno in vita. Il giocatore è nel gruppo `salvabile` (posizione e vita) e accetta le pozioni dello zaino.
- Asset: modelli 3D CC0 di Kay Lousberg (KayKit); fonti e licenze in `CREDITS.md`. Rimossa la grafica segnaposto 2D e il suo generatore.
- Prestazioni: oggetti dell'ambiente disegnati a gruppi, 3D a risoluzione ridotta sugli schermi molto definiti, antialiasing 2x.
- Versione: MINOR e non MAJOR perché siamo ancora in 0.x; i salvataggi della 0.4 si caricano (la posizione del giocatore prima non veniva salvata).

### Test eseguiti
- Godot 4.7.2 in locale: import, `tests/test_sistemi.tscn`, export web; scena provata con il renderer Compatibility (quello del browser).
- `tools/smoke_test.mjs` su telefono allungato e 16:9: nessun errore, nemico colpito e sconfitto, il personaggio si sposta con il joystick (nuovo controllo); screenshot controllati.
- `tools/demo_sistemi_test.mjs`: demo dei sistemi ancora verde.

## [0.4.2] 2026-12-05 — Il job di rilascio non si blocca sulle versioni vecchie

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Build: se GitHub non permette alla CI di creare la Release di una versione vecchia (è il caso della 0.4.0, il cui commit ha un workflow diverso da quello attuale), il job `rilascio` lo segnala con un avviso e continua invece di fallire. La 0.4.0 resta descritta solo qui nel CHANGELOG; le nuove versioni ricevono la Release sul commit appena unito.

### Test eseguiti
- CI verde sul branch; dopo il merge, job `rilascio` verde su `main` con la Release 0.4.2 creata.

## [0.4.1] 2026-12-05 — Release automatica anche per le versioni unite con un merge

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Build: il job `rilascio` trovava il commit di una versione solo se il bump non arrivava con un merge, per cui la 0.4.0 era rimasta senza tag e Release. Ora cerca nella storia di `main` contando anche i merge: alla prossima build su `main` vengono create sia la 0.4.0 sia la 0.4.1.

### Test eseguiti
- In locale, il nuovo comando trova il commit giusto per tutte le versioni (0.1.0 → 0.4.0), anche quelle per cui il vecchio non trovava nulla.
- CI verde sul branch.

## [0.4.0] 2026-12-05 — Dialoghi, zaino e salvataggio

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Salvataggio: autoload `SaveManager` con 3 slot JSON in `user://salvataggi/`, scrittura sicura e versione del formato; "Continua" e "Torna al menu" ora salvano e caricano davvero. Autoload `GameState` per flag del mondo, zaino e tempo di gioco.
- Oggetti: definizioni come risorse in `data/items/` (6 di esempio), zaino a slot con stack e uso (la pozione cura), oggetti a terra da raccogliere (versione 2D e 3D) che non ricompaiono dopo il caricamento.
- Dialoghi: file JSON in `data/dialogues/` con scelte condizionate, azioni (flag, oggetti, eventi) e riquadro con testo a scorrimento, adatto a schermo verticale e orizzontale. Primo dialogo: Hjalda, la fabbra di Skarnvik.
- Demo: `scenes/demo/demo_sistemi.tscn`, apribile nella build web con `?scena=demo_sistemi`. Guida in `docs/sistemi.md`.
- Build: test dei sistemi senza grafica prima dell'esportazione e prova della demo su due telefoni simulati.

### Test eseguiti
- `tests/test_sistemi.tscn`: 48 controlli su zaino, raccolta 2D/3D, salvataggio e dialoghi, tutti superati.
- `tools/demo_sistemi_test.mjs` in locale e in CI, su telefono allungato e 16:9, in verticale e in orizzontale: raccolta, dialogo con scelte, salva, nuova partita, carica; lo stato caricato è identico a quello salvato. Screenshot controllati.
- `tools/smoke_test.mjs` del prototipo: nessun errore.

## [0.3.1] 2026-12-05 — Rilasci automatici

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Build: dopo ogni build riuscita su `main`, GitHub crea da solo tag e Release dalla voce del CHANGELOG
  (anche per le versioni precedenti rimaste senza) e cancella i branch già uniti.
- `AGENTS.md`: niente tag a mano; l'agente fa da solo il merge in `main` quando la build è verde e gli screenshot sono controllati.

### Test eseguiti
- CI verde sul branch e su `main`; controllate le Release create e la pulizia dei branch.

## [0.3.0] 2026-12-05 — Menu, opzioni, barra della vita e pausa

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Interfaccia: schermata iniziale invernale (Nuova partita, Continua, Opzioni) come scena di avvio.
- Interfaccia: opzioni con volume di musica ed effetti e vibrazione, salvate in `user://impostazioni.cfg` (autoload `Impostazioni`, bus audio `Musica` ed `Effetti`).
- Interfaccia: barra della vita e pulsante di pausa in partita (autoload `Interfaccia`), collegata da sola al componente `Health` del giocatore.
- Interfaccia: menu di pausa (Riprendi, Opzioni, Torna al menu); tasto Indietro di Android/Esc e pausa automatica uscendo dall'app.
- Salvataggio: "Continua" e il salvataggio su "Torna al menu" si agganciano all'autoload `SaveManager` quando c'è.
- Build: la prova automatica passa da schermata iniziale e opzioni prima del gioco e apre la pausa alla fine.

### Test eseguiti
- Godot 4.7.2 in locale: import, export web, interfaccia provata a 1280×720 e 1600×720.
- `tools/smoke_test.mjs` su telefono allungato e 16:9 in orizzontale: nessun errore, nemici colpiti; screenshot controllati.

## [0.2.0] 2026-12-05 — Prototipo giocabile: joystick, mappa innevata, attacco e nemici

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Impostazioni: il gioco passa in orizzontale, 1280×720 (landscape su entrambi i lati su Android/iOS).
- Gameplay: joystick virtuale flottante (su PC WASD/frecce), telecamera che segue il giocatore entro i bordi della mappa.
- Gameplay: pulsante d'attacco (su PC Spazio/J) con fendente e mira automatica sul nemico vicino.
- Nemici: predoni del gelo che vagano, inseguono, subiscono contraccolpo, mostrano la vita e ricompaiono dopo la sconfitta.
- Mondo: valle innevata a tile con abeti, rocce e acqua che bloccano il passaggio, ordinamento per profondità.
- Codice: giocatore, nemici, livello e interfaccia separati; componente Health riutilizzabile.
- Grafica segnaposto e mappa generate da `tools/genera_segnaposto.gd`.
- Build: la prova automatica ora muove il joystick e colpisce un nemico.

### Test eseguiti
- Godot 4.7.2 in locale: import, avvio senza errori, export web.
- `tools/smoke_test.mjs`: nessun errore, nemico colpito e sconfitto su telefono allungato e 16:9 in orizzontale; screenshot controllati.

## [0.1.0] 2026-12-05 — Base del progetto e anteprime sul telefono

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Progetto Godot 4.7 verticale con scena di prova: il personaggio segue il tocco e resta nello schermo.
- Build web automatica, pubblicata su itch.io a ogni merge in `main`.
- Prova automatica su due telefoni simulati con screenshot nel branch `anteprime`.
- `AGENTS.md` con le regole per gli agenti, semver e questo CHANGELOG.

### Test eseguiti
- CI verde: import, export web e prova su telefono allungato e 16:9 senza errori; screenshot controllati.
- Provato da Lorenzo sul telefono tramite itch.io.
