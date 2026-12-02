# Build brief for the coding agent (Below the Fare, pass 1)

Read docs/design-plan.md (James's design doc) first. Target: build-plan phases 1-3.

## Engine & tools (already installed on this machine)
- Godot 4.7.2 stable: `godot` (= /home/box/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64). Export templates for linux + web are installed.
- Renderer: use **gl_compatibility** (needed for web export and for Xvfb screenshots).
- GUT 9.6.1 is already copied to addons/gut. Tests live in tests/unit (rules only, no visuals). Run headless:
  `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`
  (run `godot --headless --path . --import` once first so classes register).
- gdtoolkit: `gdlint` and `gdformat` on PATH. Keep `gdlint` clean on scripts/ (exclude addons/). Add a gdlintrc if a rule is silly.
- MCP server `godot` (godot-mcp-runtime) is configured for you: run_project, take_screenshot, simulate_input, get_ui_elements, run_script. DISPLAY=:77 is an Xvfb display you may use for screenshots.
- Screenshot fallback without MCP: `DISPLAY=:77 godot --path . --rendering-driver opengl3 --resolution 1600x900 <scene or args> --quit-after N` together with a small debug screenshot hook (e.g. a `--screenshot=<path> --shot-scene=<name>` user arg handled in Main via OS.get_cmdline_user_args() that waits a few frames then saves get_viewport().get_texture().get_image()). Save shots to /workspace/below-the-fare-notes/shots/.

## Skills you MUST read and follow (James requires the game skills to be used)
Skill library: /workspace/tools/awesome-gamedev-agent-skills/<name>/SKILL.md (open references/ only when needed). Read these:
- godot-gdscript, godot-nodes-scenes, godot-tilemap, godot-resources, godot-ui-control, godot-signals-groups
- godot-gdscript-headless-testing (GUT setup), godot-export (presets + CLI)
- roguelike (run structure, turn order), card-game (cards as Resources, hand UI), save-systems, game-ui-ux, game-feel, create-game-assets
Isometric art guide: /home/box/agent-data/workflows/iso-pixel-builder-guide/guide.md (Part 1 camera/2:1 iso, 1.3 three tones per face, Part 4 colour/hue-shifted ramps + per-object outline colours, 7.8 quality checks, 7.9 originality, 8.1-8.3 room/prop rules). Adapt it to the ink comic-noir style:
- strict 2:1 isometric diamonds (e.g. tile 64x32 px), never perspective;
- one light from upper-left: top face lightest, left mid, right darkest;
- bold dark outlines (ink black #141414-ish, slightly warm), grey wash fills, heavy shadow, and ONE accent colour for the Surface layer: orange (#E8792B-ish) for neon signs, Ren's delivery bag, interactable highlights;
- props read as what they are at 1x (silhouette test), grounded with contact shadows;
- character ~1 tile footprint; Ren is a simple map token (rider with helmet + orange bag) that slides tile to tile.

## Hard rules
- ALL art original, drawn procedurally (GDScript _draw / generated textures / shaders) or as your own simple PNGs. No downloaded assets, no copying or tracing, no trademarked or real brand names anywhere (code, files, commits, text). The city is fictional but Singapore-inspired (hawker stalls, void decks, HDB-like blocks, kopitiam, shophouses) with invented names.
- Never print or commit secrets. Do not touch /workspace/three-strand-labs/secrets/.
- Do NOT create a GitHub repo, add remotes or push. Local git only.
- Never commit build output (.godot/, exports, *.pck, *.zip, builds/). Exports go to /workspace/below-the-fare-exports only.
- Keep game rules separate from visuals: pure-logic classes (RefCounted / Resource) in scripts/rules/ that tests can drive without scenes.

## Project structure (from the doc)
- Scenes: Main, Home, District, Encounter, DialogueBox, HUD (scenes/*.tscn, scripts mirrored).
- Map: TileMapLayer for floors and walls (isometric TileSet, tile_shape = isometric), AStarGrid2D for pathfinding.
- Content as custom Resource files (.tres) in data/cards, data/opponents, data/items, data/jobs, with Resource classes (CardData, OpponentData, ItemData, JobData). New content needs no new code.
- Autoloads: GameState, SaveManager, AudioManager (AudioManager can be stubbed with simple generated tones / silence handling; no copied audio).

## Design pillars to enforce (from the doc)
No timers (world moves only when the player does). Show consequences first (intents, costs, previews). Free undo within a turn until something new is revealed. Leaving is always allowed. Rent is story, not a countdown. 2-4 options per decision.

## HUD layout (match it)
```
+--------------------------------------------------+
| Composure 8/10      $42       Night 3            |
+--------------------------------------+-----------+
|                                      | Notebook  |
|        isometric district map        | Bag (3)   |
|        with fog around Ren           | Go home   |
|                                      |           |
+--------------------------------------+-----------+
| [Haggle 1] [Dodge 1] [Distract 2]    | End turn  |
+--------------------------------------------------+
```
Text short and large, one speaker at a time. Design for 1600x900 base, stretch mode canvas_items, aspect expand, so desktop and browser both work. Nothing clipped.

## Commits
Small conventional commits per system. Version 0.1.0-alpha.1 at the end with CHANGELOG.md (Keep a Changelog format).
