#!/usr/bin/env python3
"""Regenerate all ink-and-wash art for Below the Fare.

Usage (from the repo root):
    python3 tools/inkart/build.py            # everything
    python3 tools/inkart/build.py district   # just one group: district|home|portraits|cards|splash

Requires Python 3.10+, numpy and Pillow. Output is deterministic (seeded).
After regenerating, run `godot --headless --path . --import` to refresh imports.
"""

from __future__ import annotations

import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)


def _out(rel: str) -> str:
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def build_district() -> None:
    import district_art as da
    import tokens

    da.build_floors_atlas().save(_out("assets/tiles/surface_floors.png"))
    da.build_props_atlas().save(_out("assets/tiles/surface_props.png"))
    tokens.build_ren().save(_out("assets/sprites/ren_token.png"))
    for kind in ("debt_collector", "rival_rider", "suspicious_uncle"):
        tokens.build_opponent(kind).save(_out(f"assets/sprites/token_{kind}.png"))
    write_tileset(len(da.FLOOR_BUILDERS), da.FLOOR_VARIANTS, len(da.PROP_BUILDERS))


def write_tileset(floor_cols: int, floor_rows: int, prop_cols: int) -> None:
    import district_art as da

    origin_y = da.BCY - da.PH // 2  # shift prop texture up so its base sits on the cell
    lines = [
        '[gd_resource type="TileSet" format=3]',
        "",
        '[ext_resource type="Texture2D" path="res://assets/tiles/surface_floors.png" id="1_floors"]',
        '[ext_resource type="Texture2D" path="res://assets/tiles/surface_props.png" id="2_props"]',
        "",
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_floors"]',
        'texture = ExtResource("1_floors")',
        f"texture_region_size = Vector2i({da.TW}, {da.TH})",
    ]
    for y in range(floor_rows):
        for x in range(floor_cols):
            lines.append(f"{x}:{y}/0 = 0")
    lines += [
        "",
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_props"]',
        'texture = ExtResource("2_props")',
        f"texture_region_size = Vector2i({da.PW}, {da.PH})",
    ]
    for x in range(prop_cols):
        lines.append(f"{x}:0/0 = 0")
        lines.append(f"{x}:0/0/texture_origin = Vector2i(0, {origin_y})")
    lines += [
        "",
        "[resource]",
        "tile_shape = 1",
        "tile_layout = 5",
        f"tile_size = Vector2i({da.TW}, {da.TH})",
        'sources/0 = SubResource("TileSetAtlasSource_floors")',
        'sources/1 = SubResource("TileSetAtlasSource_props")',
        "",
    ]
    with open(_out("assets/tiles/surface_tileset.tres"), "w") as f:
        f.write("\n".join(lines))


def build_home() -> None:
    import home_art

    for paid in (False, True):
        name = "home_room_paid.png" if paid else "home_room.png"
        home_art.build_room(paid).save(_out(f"assets/home/{name}"))


def build_portraits() -> None:
    import portraits

    for char in portraits.CHARACTERS:
        for expr in portraits.EXPRESSIONS:
            portraits.build_portrait(char, expr).save(_out(f"assets/portraits/{char}_{expr}.png"))
    portraits.build_backdrop().save(_out("assets/portraits/backdrop.png"))


def build_cards() -> None:
    import cards

    for kind in cards.TYPES:
        cards.build_frame(kind).save(_out(f"assets/cards/frame_{kind}.png"))
    import cards_more

    builders = {**cards.ART_BUILDERS, **cards_more.ART_BUILDERS}
    for card_id, builder in builders.items():
        builder().save(_out(f"assets/cards/art_{card_id}.png"))


def build_splash() -> None:
    import splash

    splash.build_splash().save(_out("assets/ui/splash.png"))
    splash.build_icon().save(_out("assets/ui/icon.png"))


GROUPS = {
    "district": build_district,
    "home": build_home,
    "portraits": build_portraits,
    "cards": build_cards,
    "splash": build_splash,
}


def main(argv: list[str]) -> int:
    wanted = argv[1:] or list(GROUPS)
    for name in wanted:
        if name not in GROUPS:
            print(f"unknown group {name!r}; choose from {', '.join(GROUPS)}")
            return 2
        t = time.time()
        GROUPS[name]()
        print(f"built {name} in {time.time() - t:.1f}s")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
