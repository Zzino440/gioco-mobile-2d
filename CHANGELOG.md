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
