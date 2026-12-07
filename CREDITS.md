# Crediti e licenze degli asset

Tutti gli asset di terze parti usati nel gioco sono elencati qui, con fonte e licenza.
Regola del progetto: solo materiale con licenza che permette l'uso commerciale (meglio se CC0).
Quando si aggiunge un asset, aggiungere una riga a questa tabella nello stesso commit.

## Modelli 3D

| Cosa | File nel progetto | Pacchetto | Autore | Licenza | Fonte |
|---|---|---|---|---|---|
| Testa, occhi, capelli e barba dei personaggi | `assets/models/personaggi/` (montati in `guerriero.scn`, `draugr.scn`, `draugr_minore.scn`) | Universal Base Characters (Standard) | Quaternius | CC0 1.0 | <https://quaternius.com/packs/universalbasecharacters.html> |
| Vestiti dei personaggi (esploratore e popolano) | come sopra | Modular Character Outfits - Fantasy (Standard) | Quaternius | CC0 1.0 | <https://quaternius.com/packs/modularcharacteroutfitsfantasy.html> |
| Animazioni dei personaggi | `assets/models/personaggi/animazioni.res` | Universal Animation Library e Universal Animation Library 2 (Standard) | Quaternius | CC0 1.0 | <https://quaternius.com/packs/universalanimationlibrary.html>, <https://quaternius.com/packs/universalanimationlibrary2.html> |
| Spada, ascia, scudo e oggetti dell'accampamento | `assets/models/oggetti/` | Fantasy Props MegaKit (Standard) | Quaternius | CC0 1.0 | <https://quaternius.com/packs/fantasypropsmegakit.html> |
| Case dell'accampamento (muri, porte, finestre, tetti, comignoli), steccati, carro, casse | `assets/models/villaggio/` | Medieval Village MegaKit (Standard) | Quaternius | CC0 1.0 | <https://quaternius.itch.io/medieval-village-megakit> |
| Braciere di pietre del falò | `assets/models/oggetti/stone_fire_pit.*` | Stone Fire Pit | Poly Haven | CC0 1.0 | <https://polyhaven.com/a/stone_fire_pit> |

## Texture

| Cosa | File nel progetto | Nome | Autore | Licenza | Fonte |
|---|---|---|---|---|---|
| Neve compatta del terreno | `assets/textures/terreno/snow_02_diff_1k.jpg` | Snow 02 | Poly Haven | CC0 1.0 | <https://polyhaven.com/a/snow_02> |
| Neve rada con erba secca | `assets/textures/terreno/snow_field_aerial_col_1k.jpg` | Snow Field Aerial | Poly Haven | CC0 1.0 | <https://polyhaven.com/a/snow_field_aerial> |
| Roccia delle pareti | `assets/textures/terreno/rock_face_04_diff_1k.jpg` | Rock Face 04 | Poly Haven | CC0 1.0 | <https://polyhaven.com/a/rock_face_04> |

Scaricati il 5 dicembre 2026 dalle pagine ufficiali degli autori (Quaternius tramite <https://quaternius.itch.io>, versioni gratuite "Standard").

**CC0 1.0** (<https://creativecommons.org/publicdomain/zero/1.0/>): pubblico dominio, uso libero anche commerciale,
senza obbligo di citazione. Li nominiamo comunque nei crediti del gioco.

I file non sono usati così come sono: `tools/prepara_asset.py` copia i modelli scelti e ne rimpicciolisce le texture,
`tools/crea_personaggi.gd` monta i personaggi (vestiti + testa + capelli + armi) e sceglie le animazioni.
Per rifarlo o aggiungere altro dai pacchetti, le istruzioni sono in cima ai due file.
Neve, tinte e brina sono applicate dal gioco (`assets/shaders/neve_sopra.gdshaderinc`).

## Caratteri

| Cosa | File nel progetto | Autore | Licenza | Fonte |
|---|---|---|---|---|
| Oswald (titoli dell'interfaccia) | `assets/fonts/Oswald.ttf` | The Oswald Project Authors (Vernon Adams) | SIL Open Font License 1.1 (`assets/fonts/OFL_Oswald.txt`) | <https://github.com/google/fonts/tree/main/ofl/oswald> |
| Barlow Condensed SemiBold (testi, pulsanti, numeri) | `assets/fonts/BarlowCondensed-SemiBold.ttf` | The Barlow Project Authors (Jeremy Tribby) | SIL Open Font License 1.1 (`assets/fonts/OFL_BarlowCondensed.txt`) | <https://github.com/google/fonts/tree/main/ofl/barlowcondensed> |

Scaricati il 5 dicembre 2026 dalla repository di Google Fonts. **OFL 1.1**: uso libero anche commerciale e dentro
un gioco venduto; il font non si può vendere da solo e il file della licenza resta accanto al font (già fatto).

## Fatto in casa

Terreno, lago, nevicata, falò, effetti dei colpi, interfaccia e icone sono generati dal codice del progetto
o disegnati per il progetto: non hanno licenze di terzi.

- Cornici, pannelli, pulsanti, slot e anelli dell'interfaccia (`assets/ui/cornici/`): disegnati da `tools/genera_ui.py`.
- Icone di comandi e oggetti (`assets/ui/icone/*.svg`): disegnate da `tools/genera_icone.py`.
- Natura della valle (`assets/models/natura/`): alberi spogli, massi, sassi, cespugli e ciuffi d'erba secca, con le loro
  texture, sono costruiti da `tools/natura/genera_natura.py` (Blender come modulo Python, numpy e Pillow); gli abeti da
  `tools/abete/varianti_abete.py`; la roccia da scavo è della PR 72. Nessun file dello Stylized Nature MegaKit resta nel gioco.
- Arco, freccia, ascia a due mani, accette e picconi (`assets/models/armi/`): geometria scritta in `tools/crea_armi.gd`.
  `assets/models/armi/scudo.tscn` è solo lo scudo di legno del Fantasy Props MegaKit (vedi sopra) girato in un altro modo.

## Animazioni pronte da usare

Tutti i personaggi hanno lo stesso scheletro e le stesse 40 animazioni (i nomi sono quelli da passare a `modello.riproduci()`;
si possono vedere su <https://quaternius.com/animviewer.html>):

- attesa e movimento: `Idle_Loop`, `Sword_Idle`, `Idle_Shield_Loop`, `Idle_FoldArms_Loop`, `Idle_Talking_Loop`, `Sitting_Idle_Loop`, `Walk_Loop`, `Jog_Fwd_Loop`, `Sprint_Loop`;
- attacchi: `Sword_Regular_A`, `Sword_Regular_B`, `Sword_Regular_C`, `Sword_Regular_Combo`, `Sword_Heavy_Combo`, `Sword_Attack`, `Sword_Dash`, `Shield_OneShot`, `Shield_Dash`, `Melee_Hook`, `Punch_Cross`, `OverhandThrow`;
- difesa e schivata: `Sword_Block`, `Idle_Shield_Break`, `Roll`;
- colpo subito e morte: `Hit_Chest`, `Hit_Head`, `Hit_Knockback`, `Death01`, `LayToIdle` (rialzarsi da terra);
- oggetti: `Interact`, `PickUp_Table`, `Consume`, `Chest_Open`;
- non morti: `Zombie_Idle_Loop`, `Zombie_Walk_Fwd_Loop`, `Zombie_Scratch`;
- arco (le librerie non hanno animazioni d'arco: si usano mira e tiro della pistola, con `arco.tscn` nella mano sinistra): `Pistol_Aim_Neutral`, `Pistol_Shoot`, `Spell_Simple_Shoot`;
- ascia a due mani: `TreeChopping_Loop` (oltre agli attacchi di spada pesanti).

Le due librerie ne contengono altre (nuoto, salto, incantesimi, lavori nei campi...): per aggiungerne una basta metterne il nome
in `ANIMAZIONI` dentro `tools/crea_personaggi.gd` e rilanciarlo (con `--solo-animazioni` rifà solo la libreria).
