# Prova: rocce da piccone generate con Forma

Cartella di prova, **non usata dal gioco**: il file `.gdignore` la nasconde a Godot (niente import, niente export)
e `tools/*` è già escluso dalle build. Per provare una roccia nel gioco bisogna copiarla in `assets/models/natura/`.

Forma (https://github.com/wrong-nebula/forma) è usato solo come strumento esterno, con la CLI `npx -y forma-3d`
(versione 0.4.6): non è una dipendenza del gioco.

## Le tre rocce

| Roccia | File | Misure (L × P × A) | Triangoli | Vertici (glb, flat) | Vertici (topologia) | Budget | Peso |
|---|---|---|---|---|---|---|---|
| Piccola | `roccia_piccola.glb` | 1,22 × 0,99 × 0,80 m | **92** | 144 | 48 | ≤ 150 | 5,0 KB |
| Media | `roccia_media.glb` | 2,24 × 1,93 × 1,55 m | **106** | 164 | 55 | ≤ 300 | 5,6 KB |
| Grande | `roccia_grande.glb` | 3,32 × 2,57 × 2,38 m | **176** | 270 | 90 | ≤ 500 | 8,6 KB |

- Una mesh e un materiale per file (`Roccia`, colore 0,56 / 0,58 / 0,63, ruvidità 0,95), niente texture né UV.
- 1 unità = 1 m, Y in alto, origine al centro della base (base a y = 0).
- Normali piatte (facce ben leggibili), tutte rivolte all'esterno: controllate faccia per faccia; mesh chiuse
  (watertight), senza spigoli non-manifold.
- Scala: la roccia attuale del gioco (`Rock_Medium_1`) viene portata a 2,2 m di lato da `data/raccolta/nodi.json`;
  la media ha già quella misura, la piccola e la grande stanno sotto e sopra (come i massi di ~3,3 m).

"Vertici (glb)" è quello che arriva alla scheda grafica: con le normali piatte ogni faccia ha i suoi vertici.

## Anteprime

- `anteprime/roccia_*_forma.png`: render di Forma, 4 viste (fronte, lato, sopra, isometrica).
- `anteprime/roccia_*_godot.png`: Godot 4.7.2, renderer Compatibility, con una copia dello shader della neve del
  gioco (fronte, lato, dietro dall'alto, inquadratura del gioco).
- `anteprime/confronto_con_roccia_attuale.png`: le tre rocce accanto alla roccia attuale (a destra, a 2,2 m).

## Come sono fatte (e come fare varianti)

Ogni `.forma` è autonomo. In cima c'è `def blocco(sx, sy, sz, a, k, ks, kt)`: un box tagliato da 11 piani
(`bisect`), 4 sugli spigoli alti, 6 sui fianchi e 1 sulla cima, con direzioni che dipendono dal seme `a`.
Ogni roccia unisce 1-3 blocchi (`add`, unione booleana), taglia via quello che finisce sotto terra e morde uno
spigolo con un box ruotato (`cut`). La cima resta larga e poco inclinata, così lo shader ci posa la neve.

```
npx -y forma-3d eval --out roccia_media.glb --render roccia_media_forma.png roccia_media.forma
```

Per una variante basta cambiare i semi `a=` (o le misure) dei blocchi. `genera_blocco.py` riscrive la riga
`def blocco(...)` se si vogliono cambiare i piani di taglio.

Per rifare le anteprime Godot: progetto vuoto con renderer `gl_compatibility`, i `.glb` in `m/`, i due file di
`anteprima_godot/`, poi `xvfb-run -a godot --rendering-method gl_compatibility -s foto.gd -- <cartella_uscita>`.

## Problemi incontrati con Forma

1. **`bevel` inutilizzabile sulle rocce sfaccettate**: la larghezza viene ridotta per tutta la mesh allo spigolo
   più corto (0,03 m diventa 0,006 m, invisibile) oppure fallisce ("folds faces through each other"), e intanto
   raddoppia i triangoli (106 → 244). Le smussature sono fatte con piani di taglio sugli spigoli (`bisect`).
2. **`loft` ricampiona i profili**: un loft di 3 sezioni da 6 punti diventava 360 triangoli per la roccia piccola.
   Abbandonato a favore di box + piani di taglio.
3. **`decimate` non è sicuro qui**: toglie bene i vertici in più che `bisect` lascia sulle facce, ma con `ratio=0.5`
   ha anche deformato le rocce (facce non più piane, la scheggia della grande sparita). Nelle versioni finali non
   serve: i conteggi sono già bassi.
4. **Le funzioni (`def`) non possono essere passi di una pipeline** (`| taglio(...)` dà errore): il blocco è una
   sola riga lunga, scritta da `genera_blocco.py`.
5. **`cut` con box piccoli** lascia buchi quadrati o fessure dritte che sembrano cubi scavati: usato solo per il
   gradino sullo spigolo alto.
6. `mat()` va messo dopo una mesh (da solo dà errore); i colori sono letti come sRGB (corretto per Godot).
7. Il render di Forma è scuro, senza ombre né neve: buono per controllare la forma, non l'aspetto nel gioco.

## Da sapere per metterle nel gioco (nessun file del gioco è stato toccato)

- Nella valle lo shader `neve_sopra` usa solo la **texture** del materiale moltiplicata per `tinta`: con un
  materiale a colore pieno, senza texture, la roccia uscirebbe del solo colore `tinta` di `nodi.json` (più
  chiara delle anteprime). Serve una di queste: passare `albedo_color` allo shader in `valle.gd` (`_materiale_neve`),
  oppure dare alle rocce una texture 4×4 col loro colore. Le anteprime Godot usano già il colore del materiale.
- La roccia attuale affonda di 0,27 m sotto terra; queste hanno la base a 0: sui pendii conviene interrarle di 5-10 cm.
