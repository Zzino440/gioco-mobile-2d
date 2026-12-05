# Gioco Mobile 2D

Gioco 2D per Android e iOS, sviluppato con **Godot 4.7** e **GDScript**.
Il nome è provvisorio: si cambia in `project.godot` (`config/name`) quando avremo quello definitivo.

## Perché Godot

- **Tutto è testo**: scene (`.tscn`), risorse (`.tres`), script (`.gd`) e configurazione (`project.godot`) sono file di testo leggibili. Si possono modificare con Claude direttamente nella repo e le differenze si vedono bene su GitHub.
- **Esporta nativamente su Android e iOS** (oltre a PC e web), con un renderer pensato per i telefoni.
- **Gratuito e open source** (licenza MIT): nessun costo, nessuna royalty sulle vendite.
- **Leggero**: l'editor pesa circa 100 MB e gira su Windows, macOS e Linux.

## Iniziare sul PC

1. Scarica **Godot 4.7 (versione Standard, non .NET)** da <https://godotengine.org/download>.
2. Clona la repo:
   ```bash
   git clone https://github.com/Zzino440/gioco-mobile-2d.git
   ```
3. Apri Godot, scegli **Importa** e seleziona il file `project.godot`.
4. Premi **F5** per avviare. Su PC il clic del mouse simula il tocco.

## Struttura

```
project.godot      configurazione del progetto (risoluzione, orientamento, renderer)
icon.svg           icona provvisoria
scenes/            scene (.tscn): schermate, livelli, personaggi
scripts/           script GDScript (.gd)
assets/sprites/    immagini e sprite
assets/audio/      musica ed effetti
assets/fonts/      caratteri
```

Impostazioni attuali: verticale (portrait), 720×1280 con adattamento a schermi diversi, renderer "Mobile".

## Provare sul telefono

**Android** (da Windows, macOS o Linux)
1. In Godot: *Editor → Gestisci modelli di esportazione* e scarica i template.
2. Installa Android Studio (per l'SDK) e imposta il percorso in *Editor → Impostazioni editor → Export → Android*.
3. *Progetto → Esporta → Aggiungi → Android*. Con il telefono collegato in debug USB si può anche avviare direttamente dall'editor con l'icona Android in alto.

**iOS**
- Serve un **Mac con Xcode**. Godot esporta un progetto Xcode, da cui si compila e si installa.
- Per pubblicare serve l'Apple Developer Program (99 $/anno).

## Pubblicare

- **Google Play**: account sviluppatore (25 $ una tantum), esportazione in formato `.aab` firmata con la propria chiave.
- **App Store**: Apple Developer Program, build da Xcode e invio tramite App Store Connect.

Le chiavi di firma (`*.keystore`, `*.jks`) e `export_credentials.cfg` sono escluse dalla repo nel `.gitignore`: non vanno mai caricate su GitHub.

Guida ufficiale all'esportazione: <https://docs.godotengine.org/en/stable/tutorials/export/index.html>

## Sistemi del mondo

Dialoghi in JSON, zaino con oggetti come risorse e salvataggio su file: come usarli e come agganciarci
player e menu è spiegato in [docs/sistemi.md](docs/sistemi.md). Demo: `scenes/demo/demo_sistemi.tscn`
(F6 in Godot, oppure `?scena=demo_sistemi` in fondo all'indirizzo della build web).

## Anteprima sul telefono

A ogni push su `main`, GitHub Actions esporta la versione web e la carica su
<https://zzino440.itch.io/gioco-mobile-2d> (pagina in bozza, visibile solo quando sei loggato su itch.io).
Serve il secret `BUTLER_API_KEY` nelle impostazioni della repo.

## Verifica automatica

Dopo l'esportazione, `tools/smoke_test.mjs` apre il gioco con Playwright su due telefoni simulati
(uno allungato e uno 16:9), fa gli screenshot prima e dopo un tocco e controlla che non ci siano errori.
Gli screenshot dell'ultima build finiscono nel branch [`anteprime`](../../tree/anteprime).

## Anteprima veloce

- **Sul PC**: in Godot premi F5, il gioco parte in un secondo.
- **Sul telefono Android dal PC**: con i template installati e il telefono collegato (USB o Wi-Fi in debug),
  l'icona Android in alto a destra nell'editor installa e avvia il gioco con un clic.
- **Senza PC**: ogni push su `main` aggiorna la pagina itch.io in circa 3 minuti.
