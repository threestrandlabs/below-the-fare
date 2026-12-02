# Below the Fare

A turn-based isometric exploration roguelite built with Godot 4.7 (GDScript).

## Play online

Every push to `main` builds the web export and deploys it to GitHub Pages
(`.github/workflows/pages.yml`): https://threestrandlabs.github.io/below-the-fare/

## Requirements

- Godot 4.7.2+ (`godot` on `PATH`)
- `gdlint` / `gdformat` (gdtoolkit) for GDScript linting
- `gitleaks` for the git pre-commit hook

## Running

Import resources once on a fresh checkout, then launch:

```bash
godot --headless --path . --import
godot --path .
```

To run under Xvfb and capture a screenshot from `Main`:

```bash
DISPLAY=:77 godot --path . --rendering-driver opengl3 -- --shot=/workspace/below-the-fare-notes/shots/A_district.png --scene=district --frames=30
```

Supported user args after `--`:

- `--shot=<png_path>`: capture viewport PNG after `--frames` frames and quit
- `--scene=<menu|home|district|encounter>`: choose initial scene
- `--open=<jobs|bag|notebook|info>`: open a Home mode/popup (`notebook` also works on `district` and `encounter`)
- `--frames=<N>`: frames to wait before screenshot capture (default `10`)
- `--seed=<N>`: override run RNG seed

## Testing

Unit tests use GUT 9.6.1 in `tests/unit/`:

```bash
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
```

## Linting

```bash
gdlint scripts tests
```

## Hooks

Install the local pre-commit secret scan hook:

```bash
git config core.hooksPath tools/hooks
```

## Art

All art is generated procedurally by an ink-and-wash brush engine in
`tools/inkart/` (Python 3.10+, numpy, Pillow). It paints on a supersampled
canvas with tapered brush strokes, granulated washes with pooled edges, pen
hatching, dry brush and paper grain, then writes the PNGs (and
`assets/tiles/surface_tileset.tres`) into `assets/`. Output is seeded, so
rebuilding is deterministic.

```bash
python3 tools/inkart/build.py                # district, home and portraits
python3 tools/inkart/build.py portraits      # or one group: district | home | portraits
godot --headless --path . --import
```

- `district_art.py`: 128x64 floor tiles (3 variants per type) and props
- `tokens.py`: map tokens for Ren and the opponents
- `home_art.py`: Ren's flat (rent due / paid)
- `portraits.py`: bust portraits, 3 expressions per character

## Exporting

Export presets write builds outside the repository to `/workspace/below-the-fare-exports/`:

```bash
mkdir -p /workspace/below-the-fare-exports/linux /workspace/below-the-fare-exports/web
godot --headless --export-release "Linux" /workspace/below-the-fare-exports/linux/below-the-fare.x86_64
godot --headless --export-release "Web" /workspace/below-the-fare-exports/web/index.html
```
