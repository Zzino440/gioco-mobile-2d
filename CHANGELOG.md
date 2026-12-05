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

## [0.1.1] 2026-12-05 — Rilasci automatici

**Autore**: Lorenzo Belli con Claude Code

### Cosa è cambiato
- Build: dopo ogni build riuscita su `main`, GitHub crea da solo tag e Release dalla voce del CHANGELOG
  e cancella i branch già uniti. `AGENTS.md` aggiornato di conseguenza.

### Test eseguiti
- CI verde sul branch e su `main`; controllati la Release 0.1.0 recuperata, la nuova 0.1.1 e la pulizia dei branch.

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
