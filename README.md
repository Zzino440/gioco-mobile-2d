# Gioco Mobile 2D

Gioco di ruolo nordico in 3D con vista dall'alto per Android e iOS, sviluppato con **Godot 4.7** e **GDScript**.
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
project.godot              configurazione (risoluzione, orientamento, comandi, layer di collisione, qualità grafica)
scenes/main.tscn           scena di gioco: livello + comandi a schermo
scenes/levels/             livelli (snowy_valley.tscn: luce, atmosfera, giocatore e nemici)
scenes/player/             giocatore (modello, collisione, vita, telecamera)
scenes/enemies/            nemici (draugr, draugr minore)
scenes/ui/                 interfaccia (joystick, pulsante d'attacco, menu)
scripts/                   script GDScript, divisi come le scene
scripts/components/        pezzi riutilizzabili: health.gd (punti vita), personaggio.gd (base di giocatore e nemici),
                           modello_personaggio.gd (animazioni del modello 3D)
scripts/levels/valle.gd    costruisce la valle: terreno, lago, alberi, rocce, accampamento, nevicata
scripts/effetti/           sbuffi di neve, fiamme, nevicata
assets/models/             modelli 3D (fonti e licenze in CREDITS.md): personaggi/, natura/, oggetti/, villaggio/ (case, braciere e rovine)
assets/textures/terreno/   foto di neve e roccia per il suolo
assets/shaders/            neve sugli oggetti, terreno, lago ghiacciato
tools/                     prove automatiche della build web; preparazione dei modelli scaricati
```

Impostazioni: solo orizzontale (landscape, il telefono si può girare da entrambi i lati), 1280×720 con adattamento
a schermi diversi, renderer "Mobile" (nel browser Godot usa da solo il renderer "Compatibility").

### Prototipo attuale
- **Mondo**: valle innevata in 3D con telecamera dall'alto che segue il personaggio; sole basso con ombre lunghe,
  nevicata, foschia in lontananza, lago in parte ghiacciato, accampamento con falò.
- **Movimento**: joystick virtuale "flottante" nella metà sinistra dello schermo (su PC anche WASD o frecce).
- **Attacco**: pulsante in basso a destra (su PC Spazio o J). Il colpo si gira da solo verso il nemico vicino
  e arriva a metà del gesto; tre fendenti si alternano e il terzo di fila è un colpo pesante (doppio danno, spinta più forte).
  Ogni tanto un colpo è critico (numero giallo con "!").
- **Schivata**: pulsante con le frecce a sinistra dell'attacco (su PC Shift o K). Rotolata nella direzione del joystick,
  con un attimo di invulnerabilità: un colpo evitato così mostra "Schivato!". Si può usare anche per interrompere un attacco.
- **Pozione rapida**: pulsante con la fiaschetta (su PC Q), con il numero di pozioni nello zaino.
- **Ostacoli**: alberi, rocce, oggetti dell'accampamento e lago bloccano il passaggio; i bordi della valle sono chiusi dai pendii.
  Se un albero copre il personaggio, diventa trasparente in quel punto.
- **Personaggi**: guerriero nordico con spada e scudo e draugr dagli occhi accesi, con proporzioni realistiche.
- **Nemici**: draugr che vagano, inseguono il giocatore e attaccano. Prima del colpo si fermano, lampeggiano di arancione
  e a terra compare una zona rossa che si riempie: chi ne esce (o rotola) non viene colpito. Colpiti mentre caricano
  si interrompono, ma per un po' dopo incassano senza fermarsi. Sconfitti lasciano cadere bottino
  (ferro grezzo, a volte una pozione) che vola nello zaino passandoci vicino, e si rialzano dalla neve dopo qualche secondo.
- **Feedback**: numeri di danno, lampo sul modello, breve fermo immagine e scossa della telecamera sui colpi, vibrazione.
- **Caduta**: a vita zero compare "Sei caduto" e si torna al falò dell'accampamento con la vita piena e 3 secondi
  di protezione; i nemici per qualche secondo tornano al loro posto. Per ora non si perde niente.

### Come è fatta la valle
Il paesaggio non è disegnato a mano: `scripts/levels/valle.gd` lo costruisce all'avvio, sempre uguale (stesso seme).
In cima al file ci sono le misure da cambiare: grandezza della valle (`META_VALLE`), posizione del lago (`LAGHI`),
del falò (`FUOCO`), seme (`SEME`). Giocatore e nemici invece sono nodi normali in `scenes/levels/snowy_valley.tscn`:
si spostano e si aggiungono dall'editor (conta solo la posizione x/z, l'altezza la prende dal terreno).
Luce del sole, colore del cielo e foschia sono nei nodi `Sole` e `Atmosfera` della stessa scena.

Per le prestazioni: alberi e rocce sono disegnati a gruppi (`MultiMesh`) divisi in riquadri, così quelli fuori
dall'inquadratura non costano niente; il terreno non proietta ombre, e sugli schermi molto definiti il 3D viene
calcolato a risoluzione più bassa (`ALTEZZA_3D_MASSIMA`).

### Personaggi e modelli
I personaggi sono scene già montate in `assets/models/personaggi/` (`guerriero.scn`, `draugr.scn`, `draugr_minore.scn`):
vestiti, testa, capelli e armi su un unico scheletro, più il lettore `Animazioni` con la libreria comune `animazioni.res`.
Si agganciano in `scenes/player/player.tscn` e `scenes/enemies/*.tscn` sotto il nodo `Modello` (script `ModelloPersonaggio`).
Lì ci sono due tabelle: `alias` traduce i nomi di animazione chiesti dal codice in quelli del modello, `ritmo` ne cambia la velocità.
Per cambiare aspetto (colori, capelli, vestito, arma) o aggiungere un personaggio si modifica `PERSONAGGI` in
`tools/crea_personaggi.gd` e lo si rilancia; i pacchetti di partenza vanno riscaricati (link in `CREDITS.md`),
perché nella repo ci sono solo i pezzi usati, alleggeriti da `tools/prepara_asset.py`.
Dopo `crea_personaggi.gd` va lanciato `tools/atlante_personaggi.gd` (due passi, istruzioni in testa al file): unisce
vestito, mani, testa e occhi in una superficie con una texture sola (`texture/atlante_*.png`, tinte nei colori dei
vertici), così ogni personaggio costa 2-3 chiamate di disegno invece di 5. Le texture originali dei pezzi uniti
non restano nella repo: le ricopia `prepara_asset.py`.

Armi nostre in `assets/models/armi/` (fatte da `tools/crea_armi.gd`, una superficie ciascuna con la texture `T_Trim_Props` dei Quaternius e le tinte nei vertici):
`arco.tscn`, `freccia.tscn` (punta verso -Z, per i proiettili), `ascia_due_mani.tscn` e `scudo.tscn` (lo scudo di legno
girato per le pose con lo scudo). Si mettono in mano con `ModelloPersonaggio.attacca("hand_l"/"hand_r", scena)` o con
`arma_sinistra`/`arma_destra` dei nemici, nascondendo con `nascondi` l'arma già montata nel modello.
Pose utili: arco `Pistol_Aim_Neutral` (mira) e `Pistol_Shoot` (tiro); scudo `Idle_Shield_Loop`, `Shield_OneShot`,
`Shield_Dash`; ascia a due mani `Sword_Heavy_Combo`, `TreeChopping_Loop`. Solo le animazioni rifatte:
`godot --headless -s tools/crea_personaggi.gd -- <pacchetti> --solo-animazioni`.
Accetta e piccone (`accetta_di_pietra.tscn` … `piccone_runico.tscn`, un file per livello col nome dell'oggetto del banco)
li mette in mano `scripts/raccolta/attrezzo_in_mano.gd` quando il giocatore colpisce un nodo di raccolta.

### Combattimento
- `scripts/components/personaggio.gd` è la base comune: chi colpisce chiama `take_damage(danno, da_dove, critico)`,
  che toglie vita (componente `Health`), spinge indietro, fa lampeggiare e mostra il numero; non fa niente durante
  l'invulnerabilità (`rendi_invulnerabile(secondi)`).
- Giocatore (`scripts/player/player.gd`) e nemici (`scripts/enemies/enemy.gd`) funzionano a stati (`Stato`).
  Tutti i valori (danni, tempi, preavviso, raggio del colpo, schivata, bottino) e i **nomi delle animazioni**
  sono campi esportati: per un modello nuovo si impostano nella sua scena, senza toccare gli script.
- Morte e ritorno passano da un punto unico: il segnale `sconfitto` del giocatore e `Player.rinasci()`
  (segnale `rinato`). Lì si agganceranno perdita degli oggetti e tumulo (vedi `docs/design.md`, "Morte e oggetti sicuri").
- Effetti riutilizzabili in `scripts/combattimento/combattimento.gd` (scritte che salgono, fermo immagine,
  zona rossa a terra con `assets/shaders/indicatore_attacco.gdshader`); bottino in `scenes/combattimento/bottino.tscn`.
- `scenes/combattimento/comandi_combattimento.tscn` (istanziata in `scenes/main.tscn`): pulsanti di schivata e pozione
  disegnati da codice, che si nascondono da soli se l'Hud ha già un pulsante con la stessa azione, e la schermata "Sei caduto".
- **IA dei nemici** (`scripts/enemies/enemy.gd`): vagano attorno al loro posto, si accorgono del giocatore ("!"
  e avvisano i compagni vicini), lo inseguono aggirando gli ostacoli e disponendosi attorno a lui, rinunciano e
  tornano a casa recuperando vita se il giocatore scappa (`raggio_perdita`) o se si allontanano troppo (`raggio_guinzaglio`).
  Lontani dal giocatore "dormono" (niente animazioni né IA).
- **Mappa dei passaggi** (`scripts/enemies/navigazione_nemici.gd`, nodo `NavigazioneNemici` nella scena della zona):
  mappa 2D costruita all'avvio dal contorno della valle e dalle collisioni dei corpi statici del layer `mondo`;
  percorsi e scansarsi tra nemici con NavigationServer2D. Porta le regole della zona (`zona` esportata):
  `"nemici": { "ricomparsa_secondi", "distanza_minima" }` e `"zona_sicura": { "centro": [x, z], "raggio" }` in `data/zone/*.json`.
- **Ricomparsa**: un nemico sconfitto ricompare dopo `ricomparsa_secondi` (300 nella valle) insieme al suo gruppo
  (nemici che partono entro 8 m), solo con il giocatore lontano e il punto fuori dall'inquadratura; a ogni nuova
  spedizione (`Spedizione.partita`) tornano subito solo i nemici caduti da almeno `attesa_ripopolamento` secondi (120),
  così uscire e rientrare dal campo non ripopola la zona. `ricompare = false` per i nemici che non devono tornare.
- **Accampamento sicuro**: dentro la `zona_sicura` i nemici non entrano e non inseguono; c'è un manichino d'allenamento
  (`scenes/combattimento/manichino.tscn`, gruppo `bersagli`, colpito dal giocatore come i nemici).
- **Numeri**: vita, danni, tempi e velocità di giocatore e nemici stanno in `data/bilanciamento/personaggi.json` e si
  applicano in `_ready()` (`Bilanciamento.applica`); nelle scene non vanno più scritti. Curva e regole in `docs/bilanciamento.md`.
- Test senza grafica: `godot --headless res://tests/test_combattimento.tscn` (gira anche nella CI).

Comandi (`move_left`, `move_right`, `move_up`, `move_down`, `attack`, `dodge`, `use_potion`) e layer di collisione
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
- "Continua" si attiva se esiste un autoload `SaveManager` con `esiste_salvataggio() -> bool`;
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
