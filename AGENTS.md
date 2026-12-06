# Gioco Mobile 2D — agent rules

Stylized 3D RPG for Android and iOS (top-down camera, Nordic fantasy), made with **Godot 4.7 + GDScript**.
(The repo name still says "2D": the game moved to 3D in 0.5.0.)
Landscape only, 1280×720 (sensor landscape on Android/iOS), stretch `canvas_items`/`expand`: the visible
area is wider on long phones, so lay out from `get_viewport_rect()`, never from fixed 1280 px.
The owner speaks Italian: game text, code comments, commit messages and CHANGELOG in Italian.

## Conventions

- Scenes in `scenes/`, scripts in `scripts/`, art and audio in `assets/` (3D models in `assets/models/`).
- Third-party assets: commercial-friendly licenses only (CC0 preferred); list source and license in `CREDITS.md` in the same commit.
- 3D: phones (Android, since 0.15.1) and the web build both run the "Compatibility" renderer (OpenGL ES 3 / WebGL2):
  on the owner's phone it was much faster than Vulkan ("Mobile", still the desktop/editor default). Use only features
  Compatibility supports (no volumetric fog, SDFGI, SSAO). Characters stay on the ground via the `terreno` group node (`altezza_in()`), not gravity.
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
- "Bassa" and "Media" have no real-time shadows: the shadows of everything that does not move are computed once
  per zone (`OmbreStatiche`) and the ground shader darkens itself with the global `ombre_statiche` texture
  (area in `ombre_statiche_area`, all zero = off). A new ground shader must sample it the same way
  (`assets/shaders/terreno_neve.gdshader`). Characters use the blob shadow. Static objects that disappear or are
  hidden (felled tree) trigger a recompute; do not hide and show big static objects every frame.
- Audio: Ogg Vorbis, music streamed, mono for effects.
- Before adding a heavy asset, check the size in the CI summary ("Budget") of your branch run.

## Test before saying "done"

**Actions minutes are limited: the CI does not run on every push.** `.github/workflows/build-web.yml` runs only
on pull requests that are not drafts, on `main` and by hand. Open your PR as a **draft** while you work (pushes
to a draft run nothing), test locally in the container (headless tests, export, browser tests when needed),
group your changes into few pushes, and mark the PR ready for review when it is done: that run is the one that
counts. A newer push to the same PR cancels the older run (never on `main`); changes to only `docs/` or `*.md`
do not build.

| Job | Ready PR | `main` | Time |
|---|---|---|---|
| `template-web`: slim Godot, downloaded from the pre-release `template-web-<versions>-<hash>` | yes | yes | ~10 s; ~30 min once when `tools/template/` changes (then saved to a new pre-release) |
| `web`: import, headless `tests/`, web export, size budget | yes | yes | ~1.5 min |
| `misure`: draw-call and triangle budgets (`tests/misura_prestazioni.tscn`), parallel to `web` | yes | yes | ~1.5 min |
| `template-android`: slim Godot for Android (arm64, OpenGL only), from the pre-release `template-android-<versions>-<hash>` | yes | yes | ~10 s; ~40 min once when `tools/template_android/` changes |
| `android`: APK (built on the slim template) and its size budget; with `[prova-telefono]` also to itch channel `prova-android` | yes | yes | ~1 min |
| `browser`: Playwright tests, one job per test and per phone, parallel | on request | yes, not blocking | ~5 min |
| `anteprime`: screenshots to the `anteprime` branch | with `browser` | yes | |
| `riuso` + `pubblica-veloce`: if the merge has the same tree as the branch head, publish that branch run's build | | yes | ~1 min after merge |
| `pubblica`: otherwise publish main's own build (web `html5`, APK `android`) after `web`, `misure` and `android` | | yes | |

So **merge a branch that is up to date with `main`** (merge `main` into it first, wait for green): then
`main` publishes the already tested build within a minute. Required before merging: green `web`, `misure` and `android`
(headless tests, size and draw-call budgets). The browser tests on `main` run after publishing; if they fail,
fix it with a new PR right away.

To let the owner try a branch on their phone before merging, put `[prova-telefono]` in the commit message (or
start the workflow by hand with `prova_telefono`): the APK goes to the itch channel `prova-android` (one
shared channel, the last one wins; its version names the branch). Tell the owner which branch and version to install.
The web build has no preview channel (itch embeds only one HTML5 build per page).

The browser tests are slow (the CI browser draws 3D at 1-3 FPS) so on branches they run only on request:
put `[prova-browser]` in the commit message, or start the workflow by hand
(`gh api -X POST repos/zzino440/gioco-mobile-2d/actions/workflows/build-web.yml/dispatches -f ref=<branch> -F inputs[prova_browser]=true`,
or Actions > Anteprima web > Run workflow). Prefer running them locally: the container costs no Actions minutes. The bot playtest (`bot-playtest.yml`) runs on its own.

A change is done only when the run of the ready PR is green. If it touches anything visible or interactive
(scenes, UI, player, enemies, levels, effects, graphics presets), run the browser tests before merging,
either in CI as above or locally (Godot and Playwright work in the container: export the web build, then
`node tools/smoke_test.mjs build/web screenshots`; `TELEFONI=telefono-16-9` tests one phone only), and look
at the screenshots (`git clone --depth 1 -b anteprime <repo>`, check that its README names your commit):
they must show what the change should do. When a change adds something visible or interactive, extend
the smoke test to cover it. Pure logic, data or CI changes can rely on the headless tests and `main`.

Published builds go to https://zzino440.itch.io/gioco-mobile-2d (secret `BUTLER_API_KEY`). The APKs are signed
with a preview key kept in the Actions cache of `main` (branches read it), so a new one installs over the old
one; they have the `anteprima` feature tag, which turns the FPS counter on by default (remove the tag, and
use a real key, for store builds).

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
(exit code 1 when a threshold is broken), `--zona=gola_di_frassino` (plays another zone of the world map: the bot
arrives with the gear listed for that zone in `soglie.json` under `zone`, and that zone's own thresholds apply).
A change to a zone other than the first must run the bot with that zone too.

- Any change to combat, enemies, loot, gathering, recipes, the zone layout or the numbers in `data/` must run it
  before and after, and put the two tables in the pull request and the "tests run" of the CHANGELOG entry.
- Thresholds live in `tools/bot_playtest/soglie.json` and follow the curve in `docs/bilanciamento.md`. A value out
  of range is a balance bug: fix the game, or change the threshold in the same commit and explain why.
- A style that gets stuck often (column "Incastrato") or sees little of the zone points to a layout or obstacle problem.
- New mechanics the player must use (a new button, a new kind of interactable) need the bot to use them too.
- CI: `.github/workflows/bot-playtest.yml` runs on ready (non-draft) pull requests and on `main` when `scripts/`,
  `scenes/` or `data/` change (~1.5 min), and writes the table in the run summary; it can also be started by hand
  (Actions > Bot playtest > Run workflow). While you work, run it locally: it costs no Actions minutes.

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
