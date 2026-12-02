# Below the Fare

A turn-based isometric exploration roguelite built with Godot 4.7 (GDScript).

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
- `--scene=<home|district|encounter>`: choose initial scene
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

## Exporting

Export presets write builds outside the repository to `/workspace/below-the-fare-exports/`:

```bash
mkdir -p /workspace/below-the-fare-exports/linux /workspace/below-the-fare-exports/web
godot --headless --export-release "Linux" /workspace/below-the-fare-exports/linux/below-the-fare.x86_64
godot --headless --export-release "Web" /workspace/below-the-fare-exports/web/index.html
```
