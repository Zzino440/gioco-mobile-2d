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
