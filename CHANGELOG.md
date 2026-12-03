# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed
- Portrait encounters show the hand as one row of illustrated playing cards (AP coin, ink type icon, name, effect) that always fits on screen: no scrolling. Tap a card to lift it (PLAY), tap again to play; locked cards dim and say why. Character portraits take the freed height.

### Changed
- Encounters on touch: tap a card to inspect it, tap again to play (no accidental plays); the hand is a two-column grid and each card shows its effect or why it is locked.
- When no card is playable, End turn pulses and the preview says what the opponent will do next, so a turn can never feel stuck.
- Paced turn sequence: cards lift and resolve with floating numbers, flashes and shakes; the opponent's move gets a banner, wind-up, lunge and hit before a fresh hand is dealt in. Bars animate.
- District tap-to-walk: tapping fog or a wall walks to the nearest reachable cell, the route stays visible while walking, and steps glide instead of stopping each tile.

## [0.1.0-alpha.4] - 2026-12-02

### Added
- **Mobile portrait layout**: new `Responsive` autoload switches the window content scale between portrait (450-unit-wide layout, so text is ~18 CSS px on a 412 px phone), desktop landscape (1600x900) and landscape phones (1280x720), and emits `layout_changed` for screens.
- Portrait layouts for every screen: main menu, Home flat (plan, job list, pack-bag list, loadout summary), Notebook popup, dialogue box, district map HUD and the encounter screen. Top HUD wraps into a stats row plus full-width buttons of at least 56 units, the picture sits on top and fills the width, choices stack below in a scroll area, and cards show their full effect text without needing hover.
- Home room art crops its dark margins in portrait so the flat fills the width; the district camera zooms in on Ren in portrait.
- `NoirTheme.create_theme(portrait)` with larger portrait fonts.
- Debug user arg `--open=jobs|bag|notebook|info` for screenshot checks, documented in the README.
- Unit tests for the responsive classifier, district layout and encounter layout.

## [0.1.0-alpha.3] - 2026-12-02

### Fixed
- Restored a valid Web export preset so GitHub Pages CI can export. Textures are imported uncompressed, which already works in phone browsers; turning on mobile VRAM compression without `import_etc2_astc` made the export fail validation.

## [0.1.0-alpha.2] - 2026-12-02

### Added
- GitHub Pages deploy of the single-threaded Web export on every push to `main` (`.github/workflows/pages.yml`). Play it at https://threestrandlabs.github.io/below-the-fare/

### Changed
- **Ink-and-wash art**: replaced the pixel-plotted GDScript art generator with a procedural brush engine (`tools/inkart/`, Python + numpy + Pillow) that paints supersampled tapered strokes, granulated washes with pooled edges, hatching, dry brush and paper grain.
  - District tiles are now 128x64 with three hand-varied variants per floor type; props and map tokens are redrawn as inked illustrations. The district camera and overlays were rescaled so the on-screen framing is unchanged.
  - Ren's flat is a pre-painted illustration (rent due / paid variants) with animated rain kept inside the window.
  - Encounter, dialogue and menu portraits are painted busts with a noir key light, hatched form shadows and orange rim light, in three expressions per character.
  - Textures now use linear filtering instead of nearest-neighbour.

## [0.1.0-alpha.1] - 2026-12-02

### Added
- **Home Flat & Main Menu**:
  - Procedural 2:1 isometric comic-noir flat (`HomeRoomCanvas`, `scenes/home.tscn`) with mattress, fridge with orange rent notice, table with coins, and rain/neon window.
  - Flat preparation options (2–4 per decision): Pick a job, Pack bag (enforces exactly 3 items), Pay rent (story flag, never ends the game), and Head out.
  - Main menu (`scenes/main_menu.tscn`) with Continue, New night, and Quit (hidden on web).
- **Jobs, Items & Run Loop**:
  - Three `JobData` `.tres` jobs (`late_delivery`, `hawker_bargain`, and Floor B4 teaser `wrong_floor`) and six `ItemData` `.tres` consumables (`kopi_flask`, `spare_poncho`, `umbrella`, `torch`, `bribe_snacks`, `old_phone`).
  - Pure-logic `RunRules` and deterministic `DistrictGenerator` for per-seed/per-depth layout, clue, and opponent placement with depth scaling.
  - District job target markers (revealed once fog clears), clue interactables logged into the persistent Notebook, and Exit choices ("Go deeper" or "Head home", plus HUD "Go home" always allowed).
  - Persistent vs run state split: notebook clues, unlocked cards, flat upgrades, and money persist across nights; temporary buffs and unused consumables clear on return, and a cash cut applies only when Composure reaches zero.
- **Save System & Audio**:
  - Versioned `SaveManager` writing atomically to `user://save.json` (`.tmp` + `.bak` fallback), with v1-to-v2 schema migration, custom migration hooks, and autosaves at district entry and return home.
  - Procedural `AudioManager` using `AudioStreamGenerator` with headless- and web-safe guards.
- **Tests**:
  - GUT unit tests (`test_run_loop.gd`, `test_save_manager.gd`, `test_data_resources.gd`, `test_grid_navigator.gd`) covering job payout, voluntary return keeping money, composure-zero cut, night increments, exact-3 bag validation, save/load round-trip, corrupt-save fallback, version migration hooks, and district tile blocking.
- **Verification, Polish & Exports**:
  - Debug-only `--autoplay=<name>` playthrough driver (`AutoplayDriver`) verifying full end-to-end run loop, card hover/preview, free undo, talk-down and fight wins, job payout, exit choices, Night 2 return, and Continue save/load.
  - Redrawn Ren delivery rider token (rounded helmet with visor, 3D orange delivery box, dark jacket, contact shadow) and Singapore-inspired district props (shophouse fronts, void-deck pillars, hawker stalls with orange lanterns, bicycle racks, storm drain grates) with expanded radius-5 visibility and ink-wash fog tuning.
  - Tightened Encounter comic-panel layout, crisp drawn intent icons (`IntentIcon`), full deck readout, and copy-count card tooltips.
  - Added Linux (`x86_64`) and single-threaded Web (`gl_compatibility`) export presets in `export_presets.cfg`.

### Fixed
- Hidden `District` `HUD` (`CanvasLayer`) and disabled its `Camera2D` when entering `Encounter`, preventing the district HUD and camera offset/zoom from overlapping the encounter screen.
- Made `ink_fog.gdshader` unexplored ink wash opaque with subtle paper/ink grain (keeping the soft painterly edge and readable grey explored wash), and added `FogGrid.is_entity_visible()` so opponent tokens, clue markers, and job markers stay hidden outside currently visible tiles.
- Stopped `Home` from re-assigning a starter job and bag on return; returning home now leaves the completed job cleared and bag empty (`0/3`), with `Head out` disabled and labelled with the missing requirement until a job is picked and 3 items are packed.
- Standardized Composure to start at max (`10/10`) on new runs and restore to max on returning home for a new night, synced from `GameState` across Home, District HUD, and Encounter.
