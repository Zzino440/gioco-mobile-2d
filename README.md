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
project.godot              configurazione (risoluzione, orientamento, comandi, layer di collisione)
scenes/main.tscn           scena di avvio: livello + comandi a schermo
scenes/levels/             livelli (mappa a tile + giocatore + nemici)
scenes/player/             giocatore
scenes/enemies/            nemici
scenes/ui/                 interfaccia (joystick, pulsante d'attacco)
scripts/                   script GDScript, divisi come le scene
scripts/components/        pezzi riutilizzabili (es. health.gd per i punti vita)
assets/tiles/              grafica della mappa e TileSet
assets/sprites/            personaggi e pulsanti
tools/                     prova automatica e generatore della grafica segnaposto
```

Impostazioni: solo orizzontale (landscape, il telefono si può girare da entrambi i lati), 1280×720 con adattamento
a schermi diversi, renderer "Mobile".

### Prototipo attuale
- **Movimento**: joystick virtuale "flottante" nella metà sinistra dello schermo (su PC anche WASD o frecce).
- **Attacco**: pulsante con la spada in basso a destra (su PC Spazio o J). Il colpo si gira da solo verso il nemico vicino.
- **Mappa**: valle innevata 36×30 tile da 64 px; abeti, rocce e acqua bloccano il passaggio, i cespugli no.
- **Nemici**: predoni del gelo che vagano, inseguono il giocatore e ricompaiono 4 secondi dopo essere stati sconfitti.

### Grafica segnaposto
Tutta la grafica attuale è generata da `tools/genera_segnaposto.gd`, così è coerente e facile da sostituire.
La mappa si disegna come testo nello stesso file (legenda in cima). Per rigenerare:
```bash
godot --headless --script res://tools/genera_segnaposto.gd -- immagini
godot --headless --import
godot --headless --script res://tools/genera_segnaposto.gd -- risorse
```
Quando arriveranno gli asset definitivi basterà sostituire i PNG e ridisegnare la mappa nell'editor
(il generatore sovrascrive `scenes/levels/snowy_valley.tscn`, quindi da quel momento non va più usato).

Comandi (`move_left`, `move_right`, `move_up`, `move_down`, `attack`) e layer di collisione
(`mondo`, `giocatore`, `nemici`) sono definiti in `project.godot`.

### Interfaccia (`scenes/ui/`, `scripts/ui/`, `assets/ui/`)

- `schermata_iniziale.tscn` è la scena di avvio: Nuova partita, Continua, Opzioni. "Nuova partita" apre `scenes/main.tscn`.
- Autoload `Impostazioni`: volume di musica ed effetti (bus audio `Musica` ed `Effetti` in `default_bus_layout.tres`)
  e vibrazione, salvati in `user://impostazioni.cfg`. Per far vibrare: `Impostazioni.vibra(40)`.
- Autoload `Interfaccia`: barra della vita e pulsante di pausa in alto, menu di pausa
  (i comandi touch restano nell'`Hud` di `scenes/main.tscn`).
  Compare da solo in ogni scena di gioco e si nasconde nelle scene del gruppo `schermata_menu`.
  La barra si collega da sola al componente `Health` del nodo nel gruppo `player`;
  in alternativa si può chiamare `Interfaccia.imposta_salute(vita_attuale, vita_massima)`.
- "Continua" si attiva se esiste un autoload `Salvataggio` con `esiste_salvataggio() -> bool`;
  se ha anche `nuova_partita()` e `carica_partita()`, la schermata iniziale li chiama prima di entrare in gioco.
- Tasto Indietro di Android ed Esc su PC: chiudono le opzioni, mettono o tolgono la pausa. Uscendo dall'app il gioco va in pausa.
- Tema invernale segnaposto in `assets/ui/tema_invernale.tres`, da sostituire con la grafica definitiva.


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
(uno allungato e uno 16:9, tenuti in orizzontale): schermata iniziale, opzioni, poi in partita muove il joystick,
preme il pulsante d'attacco vicino a un nemico e apre la pausa. Fa uno screenshot per passo e fallisce se ci sono errori
nella console o se nessun nemico viene colpito. Se cambi la posizione dei pulsanti in `scenes/ui/`, aggiorna anche le coordinate nel test.
Gli screenshot dell'ultima build finiscono nel branch [`anteprime`](../../tree/anteprime).

## Anteprima veloce

- **Sul PC**: in Godot premi F5, il gioco parte in un secondo.
- **Sul telefono Android dal PC**: con i template installati e il telefono collegato (USB o Wi-Fi in debug),
  l'icona Android in alto a destra nell'editor installa e avvia il gioco con un clic.
- **Senza PC**: ogni push su `main` aggiorna la pagina itch.io in circa 3 minuti.
