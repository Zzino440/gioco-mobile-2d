# Gioco Mobile 2D — agent rules

Stylized 3D RPG for Android and iOS (top-down camera, Nordic fantasy), made with **Godot 4.7 + GDScript**.
(The repo name still says "2D": the game moved to 3D in 0.5.0.)
Landscape only, 1280×720 (sensor landscape on Android/iOS), stretch `canvas_items`/`expand`: the visible
area is wider on long phones, so lay out from `get_viewport_rect()`, never from fixed 1280 px.
The owner speaks Italian: game text, code comments, commit messages and CHANGELOG in Italian.

## Conventions

- Scenes in `scenes/`, scripts in `scripts/`, art and audio in `assets/` (3D models in `assets/models/`).
- Third-party assets: commercial-friendly licenses only (CC0 preferred); list source and license in `CREDITS.md` in the same commit.
- 3D: "Mobile" renderer on phones, but the web build runs on "Compatibility" (WebGL2): use only features both support
  (no volumetric fog, SDFGI, SSAO). Characters stay on the ground via the `terreno` group node (`altezza_in()`), not gravity.
- Files `snake_case` (`player.gd`, `main_menu.tscn`); nodes and classes `PascalCase`.
- GDScript with static types (`var speed: float`, `-> void`), tab indentation.
- Input: handle touch (`InputEventScreenTouch` / `InputEventScreenDrag`); mouse already emulates it.
  Full-screen `Control` nodes (backgrounds, panels) must not swallow touches: `mouse_filter = IGNORE`
  unless they are meant to.
- Editing `.tscn` by hand: format 3, `load_steps` = ext/sub resources + 1, unique `id`s, `uid` may be
  omitted. Never commit `.godot/`, signing keys (`*.keystore`, `*.jks`) or `export_credentials.cfg`.
- Characters, world and assets are original: inspiration from the genre, no copies of existing games.

## Performance and size budget (priority from day one)

Target: 60 FPS on a mid-range phone with "Media" graphics, small download. Limits live in
`tools/budget.json` and CI enforces them (warning above `avviso`, failure above `massimo`):
web build total and `index.pck`, Android APK (arm64), draw calls and triangles of the 3D scene of `scenes/main.tscn`
per quality preset, and draw calls of the UI (HUD + menus) (`tests/misura_prestazioni.tscn`). Raise a limit only with the owner's OK, and say why in the CHANGELOG.

- Repeated objects (trees, rocks, grass, props) go in `MultiMeshInstance3D` with `visibility_range_end`,
  never one `MeshInstance3D` each. Decorations without collision: `cast_shadow = OFF`, so the
  "densità" preset can thin them out. Particles: as few as possible, `CPUParticles3D` for the web.
- Graphics presets are applied by `QualitaGrafica` (child of `Impostazioni`) to nodes as they enter the
  tree: do not set `scaling_3d_scale`, shadow atlas, MSAA or glow from level scripts.
- Textures: VRAM compressed (ETC2/ASTC; the web export ships mobile formats only), mipmaps,
  max 1024 px (2048 only for a shared atlas), no Basis. Characters ≤ 25k triangles and ≤ 8 surfaces,
  props ≤ 3k triangles. Prefer one material/atlas per model: every surface is a draw call (twice with shadows).
  Keep mesh LODs on import (`generate_lods`): the presets raise `mesh_lod_threshold`.
- UI: every distinct texture, stylebox, font outline or shadow can break batching; reuse the theme and
  icon atlas, hide what is not on screen (`visible = false`, not alpha 0).
- No new lights with shadows besides the sun; omni lights without shadows, small range.
- Audio: Ogg Vorbis, music streamed, mono for effects.
- Before adding a heavy asset, check the size in the CI summary ("Budget") of your branch run.

## Test before saying "done"

`.github/workflows/build-web.yml` decides what runs where (a newer push on the same branch cancels the
older run, except on `main`; pushes that touch only `docs/` or `*.md` do not build):

| Job | Every push | `main` | Time |
|---|---|---|---|
| `template-web` (slim Godot, cached) | yes | yes | ~10 s, ~30 min when `tools/template/` changes |
| `web`: import, headless `tests/`, web export, size and draw-call budgets | yes | yes | ~5 min |
| `android`: APK and its size budget | yes | yes | ~1 min |
| `browser`: Playwright tests (`tools/smoke_test.mjs` one job per phone, `tools/demo_*_test.mjs`), parallel | on request | yes | ~12 min |
| `anteprime`: screenshots to the `anteprime` branch | with `browser` | yes | |
| `pubblica`: itch.io, web (`html5`) and APK (`android`) | | yes | |

The browser tests are slow (the CI browser draws 3D at 1-3 FPS) so on branches they run only on request:
put `[prova-browser]` in the commit message, or start the workflow by hand
(`gh api -X POST repos/zzino440/gioco-mobile-2d/actions/workflows/build-web.yml/dispatches -f ref=<branch>`,
or Actions > Anteprima web > Run workflow). The bot playtest (`bot-playtest.yml`) runs on its own.

A change is done only when the branch run is green. If it touches anything visible or interactive
(scenes, UI, player, enemies, levels, effects, graphics presets), run the browser tests before merging,
either in CI as above or locally (Godot and Playwright work in the container: export the web build, then
`node tools/smoke_test.mjs build/web screenshots`; `TELEFONI=telefono-16-9` tests one phone only), and look
at the screenshots (`git clone --depth 1 -b anteprime <repo>`, check that its README names your commit):
they must show what the change should do. When a change adds something visible or interactive, extend
the smoke test to cover it. Pure logic, data or CI changes can rely on the headless tests and `main`.

On `main` the run publishes to https://zzino440.itch.io/gioco-mobile-2d (secret `BUTLER_API_KEY`) only if
the browser tests and the APK pass. The APK (channel `android`) is signed with a preview key kept in the
Actions cache, so a new one installs over the old one; it has the `anteprima` feature tag, which turns the
FPS counter on by default (remove the tag, and use a real key, for store builds).

## Bot playtest: run it when you touch gameplay or balance

`tools/bot_playtest/` is a bot that plays the first zone by itself through the same input actions as the
player, in four styles (`attacco` button masher, `schiva` dodges and drinks potions, `raccoglitore` gathers,
`esploratore` crosses the whole zone), and reports time per kill, damage taken, deaths, resources per minute,
time to the first craftable recipe, share of the zone seen and how often it got stuck.

```
godot --headless --import
godot --headless --fixed-fps 60 res://tools/bot_playtest/bot_playtest.tscn -- --secondi=180 --report=build/bot
```

It simulates 12 minutes of play in about 30 seconds. Options: `--stili=attacco,schiva`, `--seme=N`, `--severo`
(exit code 1 when a threshold is broken).

- Any change to combat, enemies, loot, gathering, recipes, the zone layout or the numbers in `data/` must run it
  before and after, and put the two tables in the pull request and the "tests run" of the CHANGELOG entry.
- Thresholds live in `tools/bot_playtest/soglie.json` and follow the curve in `docs/bilanciamento.md`. A value out
  of range is a balance bug: fix the game, or change the threshold in the same commit and explain why.
- A style that gets stuck often (column "Incastrato") or sees little of the zone points to a layout or obstacle problem.
- New mechanics the player must use (a new button, a new kind of interactable) need the bot to use them too.
- CI: `.github/workflows/bot-playtest.yml` runs on every push that touches `scripts/`, `scenes/` or `data/` and
  writes the table in the run summary; it can also be started by hand (Actions > Bot playtest > Run workflow).

## Branches, versions and changelog

Work on a `feat/` (or `fix/`) branch; merging into `main` is a release, because `main` publishes to itch.io.
The owner allows the agent to merge into `main` by itself, without asking, once the branch run is green and
the screenshots are checked (rules below satisfied). Prefer a fast-forward merge.

Semver, same rules as the owner's other projects. The only source is `config/version` in `project.godot`
(Godot uses it for the Android/iOS version name).

- `PATCH`: fixes and text corrections. `MINOR`: new features (a mechanic, a screen, an area, music).
  `MAJOR`: breaking changes (e.g. old save files no longer load).
- While `MAJOR` is `0`, a breaking change bumps `MINOR`. `1.0.0` only on an explicit decision of the
  owner (first store release). When in doubt pick the lower level and say why in the changelog.
- Before merging into `main`: bump `config/version` and add an entry at the top of `CHANGELOG.md`
  (Italian, format in the file, with the tests run). A released version is never reused.
- Do not tag or create releases by hand: after a green run on `main`, the `rilascio` job creates tag and
  GitHub Release `X.Y.Z` from the CHANGELOG entry and deletes the `feat/`, `fix/`, `ci/`, `claude/` branches already merged.
