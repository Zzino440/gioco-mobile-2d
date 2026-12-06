# Pacchetto di modelli dell'ambientazione

Modelli 3D originali per le zone (alberi, rocce, vene, piante, ghiaccio, contenitori, accampamento, rovine),
in `assets/models/ambiente/`. Li scrive `tools/genera_ambiente.py`: niente file fatti a mano, niente pacchetti
di terzi, quindi niente licenze da citare. Per cambiarne uno si cambia lo script e lo si rilancia.

**Stato: i modelli sono nella repo ma nessuna scena li usa ancora.** Il gioco è identico a prima; usarli è una
scelta da fare modello per modello (vedi "Come usarli").

## Come sono fatti

- **Formato**: `.glb`, Y in alto, misure in metri, origine al centro della base, base a y = 0.
- **Una mesh, un materiale, nessuna texture**: i colori stanno nei vertici e tutti i modelli condividono
  `colori_vertice.tres`. Ogni modello costa una chiamata di disegno e il pacchetto intero pesa circa 1 MB.
- **Leggeri**: da 56 a 750 triangoli (limite del progetto per gli oggetti: 3.000).
- **Neve**: non è nel modello. Nella valle la mette `Valle.mesh_innevata()` come per gli altri modelli: per i
  materiali che si chiamano `ColoriVertice` usa `neve_sopra_colori.gdshader`, che è `neve_sopra.gdshader` con il
  colore preso dai vertici invece che dalla texture (stesso buco quando il modello copre il giocatore).
  La variante "con neve" e quella "pulita" sono quindi lo stesso file con `quantita` diversa.
- **Rispetto alla richiesta del coordinatore**: chiedeva una texture 1024 (colore + normali) per modello e le
  due varianti come file separati. Con ~80 modelli sarebbero state decine di MB di texture contro un limite di
  25 MB per tutto il gioco; i colori nei vertici danno un aspetto più semplice, a facce piatte, ma non pesano.
  Chi vuole un modello dipinto a mano può sostituire il singolo `.glb` tenendo nome e misure.

## Come usarli

- **Nodo da raccogliere**: in `data/raccolta/nodi.json` mettere il percorso in `modelli`, per esempio
  `"modelli": ["ambiente/vena_rame_1.glb"]`. Il codice porta il lato più lungo alla misura `altezza`; le rocce da
  scavo sono larghe circa 2 m, quindi `raggio` va portato verso 1.1 perché il personaggio non ci entri.
  I cristalli colorati delle vene li aggiunge già `nodo_raccolta.gd`: per questo nel modello ci sono solo venature.
- **Stadi di scavo**: `roccia_scavo`, `vena_rame`, `vena_ferro`, `vena_argento` e `cristallo_brina` hanno tre
  file (`_1` intatta, `_2` scavata, `_3` quasi esaurita). Oggi il nodo non cambia modello mentre lo si colpisce:
  servirebbe una piccola aggiunta in `nodo_raccolta.gd` (scegliere il file dalla vita rimasta).
- **Sparsi nella valle**: come gli altri, con `_mesh_innevata("ambiente/<nome>.glb", quantita, tinta)` e
  `_crea_gruppo()` (MultiMesh). Passare `Color.WHITE` come tinta: il colore è già nel modello.
- **Fuori dalla valle** (scene di prova, interni): istanziare la scena del `.glb`; si vede con i suoi colori, senza neve.
- Cambiare modelli visibili in gioco vuol dire rifare misure di triangoli e chiamate di disegno, prove nel
  browser e, per i nodi di raccolta, il bot (regole in `AGENTS.md`). Con la grafica Alta i triangoli sono già
  vicini alla soglia di avviso: le rocce da scavo hanno più triangoli di quelle di oggi (260-440 contro 244-522
  a seconda del modello), quindi misurare prima di sostituirle tutte.

## Aggiungere o cambiare un modello

1. Modificare `tools/genera_ambiente.py` (elenco in fondo, funzione `elenco()`), poi
   `python3 tools/genera_ambiente.py --anteprima /tmp/anteprime` e guardare le immagini.
2. Per un modello nuovo: `godot --headless --import`, rilanciare lo script (collega il materiale condiviso nel
   file `.import`), importare di nuovo.
3. `godot --headless res://tests/test_ambiente.tscn`: controlla ogni modello (una mesh, materiale condiviso,
   triangoli, base a terra) e che nella valle prenda lo shader giusto.

## Elenco

<!-- elenco:inizio -->
| Categoria | Modello | Triangoli | Misure (m) | Peso |
|---|---|---|---|---|
| Alberi | `pino_alto_1.glb` | 116 | 2.3 × 8.0 × 2.3 | 11 kB |
| Alberi | `pino_medio_1.glb` | 100 | 2.4 × 4.9 × 2.5 | 10 kB |
| Alberi | `pino_giovane_1.glb` | 84 | 1.0 × 1.8 × 1.0 | 8 kB |
| Alberi | `pino_secco_1.glb` | 160 | 1.0 × 6.5 × 1.9 | 13 kB |
| Alberi | `tronco_caduto_1.glb` | 64 | 2.8 × 0.7 × 0.7 | 6 kB |
| Alberi | `ceppo_1.glb` | 96 | 1.0 × 0.5 × 1.0 | 6 kB |
| Alberi | `betulla_1.glb` | 336 | 1.6 × 5.8 × 1.1 | 29 kB |
| Alberi | `pino_alto_2.glb` | 116 | 3.1 × 8.6 × 3.2 | 11 kB |
| Alberi | `pino_medio_2.glb` | 100 | 2.5 × 4.9 × 2.5 | 10 kB |
| Alberi | `pino_giovane_2.glb` | 84 | 0.9 × 2.3 × 0.9 | 8 kB |
| Alberi | `pino_secco_2.glb` | 160 | 1.8 × 6.1 × 0.9 | 13 kB |
| Alberi | `tronco_caduto_2.glb` | 64 | 2.8 × 0.6 × 0.9 | 6 kB |
| Alberi | `ceppo_2.glb` | 112 | 1.3 × 0.6 × 1.0 | 7 kB |
| Alberi | `betulla_2.glb` | 336 | 1.4 × 5.9 × 1.5 | 29 kB |
| Alberi | `pino_alto_3.glb` | 116 | 2.7 × 8.1 × 2.6 | 11 kB |
| Alberi | `pino_medio_3.glb` | 100 | 2.4 × 5.5 × 2.5 | 10 kB |
| Alberi | `pino_giovane_3.glb` | 84 | 0.9 × 1.7 × 0.9 | 8 kB |
| Alberi | `pino_secco_3.glb` | 160 | 1.1 × 5.7 × 0.7 | 13 kB |
| Alberi | `tronco_caduto_3.glb` | 64 | 2.8 × 0.7 × 0.7 | 6 kB |
| Alberi | `ceppo_3.glb` | 96 | 0.7 × 0.6 × 0.9 | 6 kB |
| Alberi | `betulla_3.glb` | 336 | 1.3 × 6.3 × 1.5 | 29 kB |
| Rocce | `sassi_1.glb` | 216 | 1.3 × 0.3 × 1.1 | 8 kB |
| Rocce | `masso_1.glb` | 320 | 1.6 × 1.2 × 1.2 | 9 kB |
| Rocce | `masso_rupe_1.glb` | 520 | 2.9 × 2.9 × 2.0 | 18 kB |
| Rocce | `pietra_piatta_1.glb` | 120 | 0.9 × 0.2 × 1.0 | 5 kB |
| Rocce | `sassi_2.glb` | 252 | 1.0 × 0.3 × 0.8 | 9 kB |
| Rocce | `masso_2.glb` | 320 | 1.4 × 1.1 × 1.1 | 11 kB |
| Rocce | `masso_rupe_2.glb` | 520 | 3.1 × 3.1 × 1.7 | 17 kB |
| Rocce | `pietra_piatta_2.glb` | 120 | 0.6 × 0.2 × 0.8 | 5 kB |
| Rocce | `sassi_3.glb` | 252 | 0.8 × 0.3 × 1.2 | 9 kB |
| Rocce | `masso_3.glb` | 320 | 1.7 × 1.0 × 1.1 | 11 kB |
| Rocce | `masso_rupe_3.glb` | 520 | 2.9 × 3.5 × 1.7 | 21 kB |
| Rocce | `pietra_piatta_3.glb` | 120 | 1.0 × 0.2 × 0.9 | 5 kB |
| Vene | `roccia_scavo_1.glb` | 436 | 1.6 × 1.1 × 1.4 | 15 kB |
| Vene | `vena_rame_1.glb` | 438 | 1.6 × 1.1 × 1.5 | 14 kB |
| Vene | `vena_ferro_1.glb` | 438 | 1.7 × 1.2 × 1.6 | 14 kB |
| Vene | `vena_argento_1.glb` | 438 | 1.9 × 1.1 × 1.6 | 15 kB |
| Vene | `cristallo_brina_1.glb` | 440 | 1.8 × 1.2 × 1.6 | 16 kB |
| Vene | `roccia_scavo_2.glb` | 382 | 2.0 × 1.1 × 1.2 | 13 kB |
| Vene | `vena_rame_2.glb` | 372 | 1.8 × 1.1 × 1.4 | 14 kB |
| Vene | `vena_ferro_2.glb` | 380 | 1.8 × 1.0 × 1.7 | 12 kB |
| Vene | `vena_argento_2.glb` | 378 | 1.8 × 1.1 × 1.4 | 14 kB |
| Vene | `cristallo_brina_2.glb` | 378 | 1.7 × 1.1 × 1.6 | 14 kB |
| Vene | `roccia_scavo_3.glb` | 320 | 1.8 × 0.7 × 2.1 | 11 kB |
| Vene | `vena_rame_3.glb` | 310 | 2.1 × 0.7 × 1.4 | 11 kB |
| Vene | `vena_ferro_3.glb` | 320 | 1.8 × 0.7 × 1.6 | 12 kB |
| Vene | `vena_argento_3.glb` | 314 | 1.9 × 0.7 × 1.9 | 13 kB |
| Vene | `cristallo_brina_3.glb` | 318 | 2.1 × 0.7 × 1.4 | 12 kB |
| Piante | `cespuglio_innevato.glb` | 118 | 0.8 × 0.6 × 0.8 | 12 kB |
| Piante | `ginepro.glb` | 128 | 0.6 × 0.8 × 0.6 | 13 kB |
| Piante | `cespuglio_bacche.glb` | 264 | 1.0 × 0.6 × 1.1 | 26 kB |
| Piante | `ciuffo_erba_secca.glb` | 56 | 0.5 × 0.6 × 0.6 | 6 kB |
| Piante | `felce_gelata.glb` | 168 | 0.9 × 0.3 × 0.9 | 17 kB |
| Piante | `foglia_di_brina.glb` | 104 | 0.4 × 0.1 × 0.5 | 11 kB |
| Piante | `aconito.glb` | 174 | 0.5 × 0.7 × 0.5 | 17 kB |
| Ghiaccio | `schegge_ghiaccio.glb` | 108 | 1.6 × 0.4 × 1.9 | 11 kB |
| Ghiaccio | `ghiaccioli.glb` | 64 | 0.6 × 1.0 × 0.6 | 7 kB |
| Ghiaccio | `roccia_ghiacciata.glb` | 340 | 1.7 × 1.0 × 1.1 | 15 kB |
| Contenitori | `cassa.glb` | 156 | 0.9 × 0.9 × 0.9 | 16 kB |
| Contenitori | `cassa_rotta.glb` | 144 | 1.7 × 0.9 × 1.7 | 15 kB |
| Contenitori | `forziere_ferrato.glb` | 120 | 1.0 × 0.7 × 0.6 | 9 kB |
| Contenitori | `forziere_runico.glb` | 240 | 1.2 × 0.8 × 0.7 | 19 kB |
| Contenitori | `barile.glb` | 220 | 0.7 × 0.9 × 0.7 | 9 kB |
| Contenitori | `sacco.glb` | 148 | 0.8 × 0.8 × 0.7 | 8 kB |
| Accampamento | `cerchio_falo.glb` | 408 | 1.5 × 0.4 × 1.5 | 20 kB |
| Accampamento | `steccato.glb` | 72 | 2.0 × 1.2 × 0.2 | 8 kB |
| Accampamento | `palo_stendardo.glb` | 98 | 1.0 × 3.5 × 0.2 | 9 kB |
| Accampamento | `rastrelliera_armi.glb` | 214 | 1.9 × 2.2 × 0.8 | 14 kB |
| Accampamento | `banco_lavoro.glb` | 124 | 1.6 × 1.0 × 0.7 | 12 kB |
| Accampamento | `incudine.glb` | 100 | 0.8 × 0.8 × 0.6 | 7 kB |
| Accampamento | `carro.glb` | 224 | 3.0 × 0.9 × 1.3 | 14 kB |
| Accampamento | `catasta_legna.glb` | 272 | 0.9 × 0.8 × 1.3 | 18 kB |
| Accampamento | `palo_torcia.glb` | 134 | 0.3 × 2.0 × 0.3 | 13 kB |
| Rovine | `pietra_runica_1.glb` | 388 | 1.1 × 2.6 × 0.3 | 24 kB |
| Rovine | `colonna_spezzata_1.glb` | 168 | 1.8 × 1.3 × 1.0 | 10 kB |
| Rovine | `ometto_pietre_1.glb` | 220 | 0.7 × 0.9 × 0.7 | 8 kB |
| Rovine | `pietra_runica_2.glb` | 388 | 0.7 × 2.6 × 0.2 | 24 kB |
| Rovine | `colonna_spezzata_2.glb` | 216 | 1.8 × 1.7 × 1.2 | 12 kB |
| Rovine | `ometto_pietre_2.glb` | 308 | 0.7 × 1.0 × 0.7 | 10 kB |
| Rovine | `muro_rotto_1.glb` | 748 | 3.4 × 1.3 × 2.4 | 33 kB |
| Rovine | `muro_rotto_2.glb` | 578 | 3.3 × 1.0 × 2.5 | 26 kB |
| Rovine | `muro_rotto_3.glb` | 714 | 3.1 × 1.6 × 2.0 | 32 kB |
| Rovine | `ingresso_tumulo.glb` | 582 | 5.8 × 2.0 × 5.9 | 19 kB |
<!-- elenco:fine -->
