# Note per Claude

Progetto Godot 4.7 con GDScript, target Android e iOS (verticale, 720×1280, renderer Mobile).
Il proprietario parla italiano: commenti, testi di gioco e messaggi in italiano.

## Convenzioni
- Scene in `scenes/`, script in `scripts/`, risorse grafiche e audio in `assets/`.
- Nomi file in `snake_case` (`player.gd`, `main_menu.tscn`); nodi e classi in `PascalCase`.
- GDScript con tipi statici (`var speed: float`, `-> void`), indentazione con tab.
- Input: gestire il tocco (`InputEventScreenTouch` / `InputEventScreenDrag`); su PC il mouse lo emula già.

## Modificare i file .tscn a mano
- Formato 3 (Godot 4). Aggiornare `load_steps` quando si aggiungono risorse (= numero di ext/sub resource + 1).
- Gli `id` delle ext_resource devono essere unici nel file. Gli `uid` si possono omettere: li aggiunge l'editor.
- Non creare né committare la cartella `.godot/` (cache dell'editor).

## Cosa non si può fare qui
L'editor e l'esportazione verso i telefoni vanno fatti sul PC con Godot installato.
Non committare mai chiavi di firma o `export_credentials.cfg`.
