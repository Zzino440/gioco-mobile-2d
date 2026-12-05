# Crediti e licenze degli asset

Tutti gli asset di terze parti usati nel gioco sono elencati qui, con fonte e licenza.
Regola del progetto: solo materiale con licenza che permette l'uso commerciale (meglio se CC0).
Quando si aggiunge un asset, aggiungere una riga a questa tabella nello stesso commit.

## Modelli 3D

| Cosa | File nel progetto | Pacchetto | Autore | Licenza | Fonte |
|---|---|---|---|---|---|
| Protagonista (guerriero con ascia e scudo) e le sue 76 animazioni | `assets/models/personaggi/barbarian.glb` | KayKit Character Pack: Adventurers 1.0 | Kay Lousberg | CC0 1.0 | <https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0> |
| Nemici (draugr e draugr minore) e le loro 95 animazioni | `assets/models/personaggi/skeleton_warrior.glb`, `skeleton_minion.glb` | KayKit Character Pack: Skeletons 1.0 | Kay Lousberg | CC0 1.0 | <https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0> |
| Armi e scudo dei nemici | `assets/models/armi/` | KayKit Character Pack: Skeletons 1.0 | Kay Lousberg | CC0 1.0 | come sopra |
| Alberi, rocce, montagne | `assets/models/natura/` | KayKit Medieval Hexagon Pack 1.0 | Kay Lousberg | CC0 1.0 | <https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0> |
| Tenda, casse, barile, rastrelliera, legna, bandiera | `assets/models/oggetti/` | KayKit Medieval Hexagon Pack 1.0 | Kay Lousberg | CC0 1.0 | come sopra |

Scaricati il 5 dicembre 2026 dalle repository ufficiali dell'autore (<https://kaylousberg.com>, <https://kaylousberg.itch.io>).

**CC0 1.0** (<https://creativecommons.org/publicdomain/zero/1.0/>): pubblico dominio, uso libero anche commerciale,
senza obbligo di citazione. L'autore gradisce comunque essere nominato: lo mettiamo nei crediti del gioco.

I file sono usati così come sono; neve, tinte e ingrandimenti sono applicati dal gioco (`assets/shaders/neve_sopra.gdshader`).

## Fatto in casa

Terreno, lago, nevicata, falò, effetti dei colpi, interfaccia e icone sono generati dal codice del progetto
o disegnati per il progetto: non hanno licenze di terzi.

## Animazioni pronte da usare

I modelli dei personaggi hanno già le animazioni per i prossimi passi (i nomi sono quelli da passare a `modello.riproduci()`):
schivata (`Dodge_Forward`, `Dodge_Backward`, `Dodge_Left`, `Dodge_Right`), parata (`Block`, `Blocking`, `Block_Hit`, `Block_Attack`),
colpo subito (`Hit_A`, `Hit_B`), morte (`Death_A`, `Death_B`), raccolta e uso oggetti (`PickUp`, `Use_Item`, `Interact`),
altri attacchi (`2H_Melee_Attack_Spin`, `Unarmed_Melee_Attack_Kick`, `Throw`), riposo (`Sit_Floor_Idle`, `Lie_Idle`), esultanza (`Cheer`).
Gli scheletri hanno in più `Taunt`, `Spawn_Ground_Skeletons`, `Skeletons_Awaken_Floor` e `Death_C_Skeletons`.
