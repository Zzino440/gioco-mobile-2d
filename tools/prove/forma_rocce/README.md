# Prova: rocce da piccone generate con Forma

Cartella di prova, **non usata dal gioco**: il file `.gdignore` la nasconde a Godot (niente import, niente export)
e `tools/*` è già escluso dalle build. Per provare una roccia nel gioco bisogna copiarla in `assets/models/natura/`.

Forma (https://github.com/wrong-nebula/forma) è usato solo come strumento esterno, con la CLI `npx -y forma-3d`
(versione 0.4.6): non è una dipendenza del gioco.

Seconda versione (richiesta di Lorenzo: "più realistiche e smussate", più simili a Frostborn): massi arrotondati
con sfaccettature irregolari, spigoli morbidi, cima larga che prende la neve, due toni di colore (base scura,
cima chiara) e tutto il budget di triangoli usato.

## Le tre rocce

| Roccia | File | Misure (L × P × A) | Triangoli | Vertici (glb) | Budget | Peso |
|---|---|---|---|---|---|---|
| Piccola | `roccia_piccola.glb` | 1,25 × 1,10 × 0,70 m | **140** | 229 | ≤ 150 | 9,9 KB |
| Media | `roccia_media.glb` | 2,51 × 2,02 × 1,29 m | **290** | 457 | ≤ 300 | 18,1 KB |
| Grande | `roccia_grande.glb` | 3,63 × 2,52 × 1,73 m | **480** | 810 | ≤ 500 | 30,5 KB |

- Una mesh e un materiale per file (`Roccia`, ruvidità 0,95) con una texture minuscola incorporata
  (sfumatura 4 × 64 px, 332 byte) e le UV che scelgono il tono per vertice.
- 1 unità = 1 m, Y in alto, origine al centro della base (base a y = 0).
- Normali morbide con spigoli vivi solo sopra i 22°; tutte verso l'esterno (controllate faccia per faccia);
  mesh chiuse e manifold.
- Scala: nei nodi da raccogliere il gioco porta il lato più lungo alla misura di `data/raccolta/nodi.json`
  (roccia 2,2 m), quindi le misure qui contano solo per le proporzioni.

## Anteprime

- `anteprime/roccia_*_godot.png`: Godot 4.7.2, renderer Compatibility, con una copia dello shader della neve
  del gioco e la stessa `tinta` della roccia di `nodi.json` (fronte, lato, dietro dall'alto, inquadratura del gioco).
- `anteprime/roccia_*_forma.png`: render di Forma, solo la forma (fronte, lato, sopra, isometrica), senza colore.
- `anteprime/confronto_con_roccia_attuale.png`: le tre rocce accanto alla roccia attuale (a destra, a 2,2 m).

## Come sono fatte (e come fare varianti)

1. `blocco(...)` (in cima a ogni `.forma`, scritto da `genera_blocco.py`): mezzo ellissoide deformato (cima più
   stretta e spostata, angoli alti a quote diverse) e tagliato da 18 piani (`bisect`) in anelli, per le facce piatte.
2. Ogni roccia unisce 2-4 blocchi (`add`): masso, lastre o schegge appoggiate, un sasso alla base.
3. `remesh` rifà la superficie (e smussa gli spigoli), `decimate(faces=N)` la porta al budget lasciando
   sfaccettature irregolari, `smooth(angle=22)` tiene vivi solo gli spigoli forti.
4. `colora_glb.py` aggiunge texture e UV: tono più scuro sotto e nelle facce verso il basso, più chiaro in cima,
   più una variazione fissa per vertice.

```
npx -y forma-3d eval --out roccia_media.glb --render roccia_media_forma.png roccia_media.forma
python3 colora_glb.py roccia_media.glb
```

Uscite deterministiche: rigenerati, i `.glb` sono identici byte per byte. Per una variante basta cambiare i semi
`a=` (o le misure) dei blocchi; i toni sono nella lista `TONI` di `colora_glb.py`.

Anteprime Godot: progetto vuoto con renderer `gl_compatibility`, i `.glb` in `m/`, i due file di
`anteprima_godot/`, poi `xvfb-run -a godot --rendering-method gl_compatibility -s foto.gd -- <cartella_uscita>`.

## Problemi incontrati con Forma

1. **Niente colori per faccia, UV o texture nell'export**: `mat`/`color` valgono per tutta la parte. I due toni
   richiedono un passo dopo Forma (`colora_glb.py`). `unwrap()` esiste ma serve solo a texture dipinte.
2. **`bevel` inutilizzabile sulle rocce sfaccettate**: la larghezza si riduce allo spigolo più corto
   (0,03 → 0,006 m) o fallisce, e raddoppia i triangoli. La smussatura vera arriva da `remesh` + `decimate`.
3. **`subsurf(levels=2)` fallisce** (superficie che si interseca); con 1 livello restano schegge sottili.
   `remesh` + `decimate` dà un risultato più pulito.
4. **`decimate` è "cieco"**: con `ratio` deforma forme già povere; usato solo dopo `remesh`, con `faces=` esatto.
5. **`loft` ricampiona i profili** (360 triangoli per una roccia piccola) e `deform("lattice")` suddivide molto
   (3.000 facce per un box): va bene solo perché poi arriva il `remesh`.
6. **Le funzioni (`def`) non possono essere passi di una pipeline**: `blocco` è una sola riga lunga, generata.
7. `mat()` va messo dopo una mesh; il render di Forma è scuro e senza ombre: utile per la forma, non per l'aspetto.

## Da sapere per metterle nel gioco (nessun file del gioco è stato toccato)

- Funzionano con lo shader `neve_sopra` così com'è: usa la texture × `tinta` di `nodi.json`, e qui la texture c'è.
- All'import la texture incorporata va messa in compressione VRAM come le altre (vedi i `.import` di `natura/`).
- La roccia attuale è interrata di 0,27 m, queste hanno la base a 0: sui pendii conviene interrarle di 5-10 cm.
- Con la neve del gioco (0,2) le cime arrotondate si imbiancano parecchio: se sembrano troppo bianche basta
  abbassare `neve.quantita` della roccia in `nodi.json`.
