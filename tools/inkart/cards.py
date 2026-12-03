"""Encounter card art: per-type card frames and one ink-wash vignette per card.

Frames are 300x420 with a transparent art window; Godot draws the vignette
behind the frame and adds cost, name, type and rules text on top, so the
text stays crisp at any size. Layout constants are mirrored in
scripts/ui/ink_card.gd (FRAME_* / ART_RECT)."""

from __future__ import annotations

import math

import numpy as np

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, blur, hexcol, mix, smoothstep

FW, FH = 300, 420
ART = (28, 66, 272, 234)  # x0, y0, x1, y1 art window inside the frame
AW, AH = ART[2] - ART[0], ART[3] - ART[1]
SSF = 2

TYPES = {
    # effect_type: (tint, light accent)
    "fight": (hexcol("#7c2f22"), hexcol("#d9654a")),
    "talk": (hexcol("#2f4a66"), hexcol("#7fb6de")),
    "block": (hexcol("#6e5422"), hexcol("#e0b45e")),
    "distract": (hexcol("#4b3d68"), hexcol("#b49be8")),
    "sneak": (hexcol("#2f5a42"), hexcol("#86cfa2")),
    "focus": (hexcol("#245a5e"), hexcol("#7fd8d2")),
    # Opponent cards: darker bodies and a crimson medallion.
    "attack": (hexcol("#5a1a1f"), hexcol("#e0504a")),
    "guard": (hexcol("#3d3a40"), hexcol("#b8b2bf")),
    "haggle_back": (hexcol("#4a3020"), hexcol("#d9925a")),
}
ENEMY_KINDS = ("attack", "guard", "haggle_back")
CRIMSON = hexcol("#a3242b")
CRIMSON_HI = hexcol("#d8524a")
CRIMSON_DEEP = hexcol("#5e1116")

CARD_ART = ("swing_helmet", "dodge", "haggle", "apologise", "distract", "slip_away")

NIGHT = hexcol("#15131a")
NIGHT_BLUE = hexcol("#232a3a")
SKIN = hexcol("#d8c3a5")
HELMET = hexcol("#e7e1d3")


# --------------------------------------------------------------------------- frames


def _rect(x0, y0, x1, y1, cut=0.0):
    if cut <= 0:
        return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    return [
        (x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1 - cut),
        (x1 - cut, y1), (x0 + cut, y1), (x0, y1 - cut), (x0, y0 + cut),
    ]


def build_frame(kind: str) -> "Image":
    tint, accent = TYPES[kind]
    cv = Canvas(FW, FH, seed=sum(map(ord, kind)) * 7 + 11, ss=SSF)
    body = _rect(5, 5, FW - 5, FH - 5, 14)
    m = cv.poly_mask(body)
    cv.wash(m, mix(NIGHT, tint, 0.35), opacity=1.0, rough=0.4, vary=0.3, shift=0)
    cv.wash(m, tint, opacity=0.75, rough=0.8, vary=0.45, bloom=0.35, gran=0.5,
            grad=((0.2, 1.0), 0.5), shift=0)
    if kind in ENEMY_KINDS:
        # Opponent cards are inked heavier, with crimson spatter on the border.
        cv.wash(m, INK, opacity=0.35, rough=1.2, vary=0.6, bloom=0.5, grad=((0, -1), 0.7), shift=0)
        for sx, sy in ((FW - 30, 30), (24, FH - 40), (FW - 40, FH - 60)):
            cv.splatter(sx, sy, 22, 26, 0.4, 1.8, CRIMSON_HI, 0.6)
    # Dry-brush texture streaks along the border.
    for i in range(7):
        y = 20 + i * 58 + cv.rng.normal(0, 6)
        cv.stroke([(12, y), (FW * 0.5, y + cv.rng.normal(0, 4)), (FW - 12, y + cv.rng.normal(0, 4))],
                  3.0, mix(tint, INK, 0.5), dry=0.7, opacity=0.35, wobble=0.6)
    inner = _rect(14, 14, FW - 14, FH - 14, 9)
    cv.outline(inner, 1.4, accent, opacity=0.55)
    cv.outline(body, 4.2, INK, heavy_side=(0.4, 1.0))

    # Rules-text panel: warm paper.
    panel = _rect(30, 262, FW - 30, FH - 22, 6)
    pm = cv.poly_mask(panel)
    cv.wash(pm, PAPER, opacity=1.0, rough=0.5, vary=0.12, gran=0.25, pool=0.5, shift=0)
    cv.wash(pm, mix(PAPER, tint, 0.18), opacity=0.35, rough=1.2, vary=0.5, bloom=0.6, shift=0)
    cv.outline(panel, 2.2, INK)

    # Art window: ink rim, then cut it out so the vignette shows through.
    x0, y0, x1, y1 = ART
    win = _rect(x0, y0, x1, y1)
    cv.wash(cv.poly_mask(_rect(x0 - 6, y0 - 6, x1 + 6, y1 + 6)), mix(INK, tint, 0.25), opacity=1.0, rough=0.5, shift=0)
    cv.erase(cv.poly_mask(win))
    cv.outline(win, 3.0, INK)
    cv.outline(_rect(x0 - 5, y0 - 5, x1 + 5, y1 + 5), 1.2, accent, opacity=0.6)

    # Name banner with folded ribbon tails.
    for side in (-1, 1):
        cx = FW / 2 + side * 118
        tail = [(cx - side * 10, 22), (cx + side * 22, 26), (cx + side * 12, 40),
                (cx + side * 22, 54), (cx - side * 10, 56)]
        tm = cv.poly_mask(tail)
        cv.wash(tm, mix(PAPER, tint, 0.55), opacity=1.0, rough=0.4, shift=0)
        cv.outline(tail, 2.0, INK)
    banner = [(46, 18), (FW - 40, 18), (FW - 30, 38), (FW - 40, 60), (46, 60), (56, 38)]
    bm = cv.poly_mask(banner)
    cv.wash(bm, mix(PAPER, tint, 0.12), opacity=1.0, rough=0.4, vary=0.15, shift=0)
    cv.wash(bm, tint, opacity=0.18, rough=1.0, bloom=0.5, grad=((0, 1), 0.6), shift=0)
    cv.outline(banner, 2.6, INK)

    # Type ribbon under the art.
    rib = [(98, 226), (FW - 98, 226), (FW - 88, 240), (FW - 98, 254), (98, 254), (88, 240)]
    rm = cv.poly_mask(rib)
    cv.wash(rm, mix(tint, INK, 0.2), opacity=1.0, rough=0.4, shift=0)
    cv.wash(rm, accent, opacity=0.25, rough=1.0, bloom=0.5, shift=0)
    cv.outline(rib, 2.2, INK)

    # Cost medallion: orange ink coin with a dark rim.
    enemy = kind in ENEMY_KINDS
    coin, coin_hi, coin_deep = (CRIMSON, CRIMSON_HI, CRIMSON_DEEP) if enemy else (ORANGE, ORANGE_HI, ORANGE_DEEP)
    cm = cv.ellipse_mask(38, 40, 30, 30)
    cv.wash(cm, INK, opacity=1.0, rough=0.3, shift=0)
    om = cv.ellipse_mask(38, 40, 25, 25)
    cv.wash(om, coin, opacity=1.0, rough=0.4, vary=0.25, shift=0)
    cv.wash(cv.ellipse_mask(32, 33, 14, 11), coin_hi, opacity=0.55, rough=1.2, shift=0)
    cv.wash(cv.ellipse_mask(44, 50, 16, 10), coin_deep, opacity=0.5, rough=1.2, shift=0)
    cv.outline([(38 + 25 * math.cos(a), 40 + 25 * math.sin(a)) for a in np.linspace(0, math.tau, 18)[:-1]],
               1.6, INK)
    cv.grain(0.1)
    return cv.image()


# --------------------------------------------------------------------------- vignettes


def _night(cv: Canvas, glow=(0.7, 0.35), glow_col=ORANGE) -> None:
    full = cv.poly_mask(_rect(0, 0, AW, AH))
    cv.wash(full, NIGHT, opacity=1.0, rough=0.2, shift=0)
    cv.wash(full, NIGHT_BLUE, opacity=0.8, rough=1.0, vary=0.6, bloom=0.5, grad=((0, -1), 0.4), shift=0)
    gx, gy = glow
    g = cv.ellipse_mask(AW * gx, AH * gy, AW * 0.38, AH * 0.42)
    cv.paint(blur(g, 18 * cv.ss) * 0.55, glow_col)
    cv.paint(blur(cv.ellipse_mask(AW * gx, AH * gy, AW * 0.12, AH * 0.14), 10 * cv.ss) * 0.5, ORANGE_HI)


def _rain(cv: Canvas, opacity=0.22) -> None:
    for _ in range(46):
        x = cv.rng.random() * (AW + 40) - 20
        y = cv.rng.random() * AH
        ln = 10 + cv.rng.random() * 16
        cv.stroke([(x, y), (x - ln * 0.25, y + ln)], 0.9, hexcol("#c9d3e6"), opacity=opacity, wobble=0.05)


def _ground(cv: Canvas, y: float) -> None:
    gm = cv.poly_mask(_rect(0, y, AW, AH))
    cv.wash(gm, hexcol("#100e13"), opacity=0.9, rough=1.0, vary=0.4, shift=0)
    for i in range(3):
        yy = y + 8 + i * 12
        cv.stroke([(10 + i * 30, yy), (AW - 20 - i * 20, yy + 2)], 1.0, ORANGE, opacity=0.18, dry=0.4)


def _figure(cv: Canvas, hx, hy, pose: str, scale=1.0, color=INK, opacity=1.0, helmet=True) -> None:
    """Brush-stroke rider silhouette. (hx, hy) is the head centre."""
    s = scale
    if pose == "lean":       # side-stepping lunge
        hip = (hx + 10 * s, hy + 48 * s)
        neck = (hx + 4 * s, hy + 14 * s)
        limbs = [
            [neck, (hx - 16 * s, hy + 30 * s), (hx - 30 * s, hy + 26 * s)],
            [neck, (hx + 24 * s, hy + 28 * s), (hx + 36 * s, hy + 40 * s)],
            [hip, (hx - 8 * s, hy + 70 * s), (hx - 26 * s, hy + 92 * s)],
            [hip, (hx + 28 * s, hy + 70 * s), (hx + 44 * s, hy + 92 * s)],
        ]
    elif pose == "bow":      # bowing apology, hands together
        hip = (hx + 26 * s, hy + 34 * s)
        neck = (hx + 8 * s, hy + 8 * s)
        limbs = [
            [neck, (hx + 6 * s, hy + 26 * s), (hx + 14 * s, hy + 38 * s)],
            [neck, (hx + 14 * s, hy + 24 * s), (hx + 16 * s, hy + 38 * s)],
            [hip, (hx + 22 * s, hy + 66 * s), (hx + 20 * s, hy + 96 * s)],
            [hip, (hx + 32 * s, hy + 66 * s), (hx + 34 * s, hy + 96 * s)],
        ]
    elif pose == "run":      # slipping away
        hip = (hx - 6 * s, hy + 46 * s)
        neck = (hx + 2 * s, hy + 14 * s)
        limbs = [
            [neck, (hx + 20 * s, hy + 28 * s), (hx + 32 * s, hy + 22 * s)],
            [neck, (hx - 18 * s, hy + 30 * s), (hx - 26 * s, hy + 44 * s)],
            [hip, (hx + 16 * s, hy + 64 * s), (hx + 10 * s, hy + 88 * s)],
            [hip, (hx - 22 * s, hy + 66 * s), (hx - 40 * s, hy + 78 * s)],
        ]
    else:                    # standing, arm thrown (distract)
        hip = (hx, hy + 48 * s)
        neck = (hx, hy + 14 * s)
        limbs = [
            [neck, (hx + 22 * s, hy + 6 * s), (hx + 36 * s, hy - 12 * s)],
            [neck, (hx - 14 * s, hy + 32 * s), (hx - 16 * s, hy + 48 * s)],
            [hip, (hx - 8 * s, hy + 70 * s), (hx - 12 * s, hy + 94 * s)],
            [hip, (hx + 10 * s, hy + 70 * s), (hx + 14 * s, hy + 94 * s)],
        ]
    cv.stroke([neck, ((neck[0] + hip[0]) / 2 + 2 * s, (neck[1] + hip[1]) / 2), hip],
              17 * s, color, taper=(0.1, 0.2), opacity=opacity, wobble=0.4)
    for limb in limbs:
        cv.stroke(limb, 7.5 * s, color, taper=(0.05, 0.45), opacity=opacity, wobble=0.3)
    cv.wash(cv.ellipse_mask(hx, hy, 10 * s, 10.5 * s), color, opacity=opacity, rough=0.3, shift=0)
    if helmet:
        cv.stroke([(hx - 10 * s, hy - 2 * s), (hx, hy - 12 * s), (hx + 10 * s, hy - 2 * s)],
                  3.2 * s, ORANGE, opacity=0.85 * opacity, taper=(0.2, 0.2))


def _helmet(cv: Canvas, cx, cy, r) -> None:
    """Rider helmet in three-quarter view, facing right."""
    shell = [(cx + r * math.cos(a), cy - r * 0.9 * math.sin(a)) for a in np.linspace(-0.55, math.pi + 0.35, 22)]
    shell += [(cx - r * 0.86, cy + r * 0.55), (cx + r * 0.7, cy + r * 0.62)]
    m = cv.poly_mask(shell)
    cv.shadow(m, 0.55, 5)
    cv.wash(m, HELMET, opacity=1.0, rough=0.5, vary=0.2, shift=0)
    cv.wash(m, hexcol("#8e95a3"), opacity=0.6, rough=1.0, grad=((-0.6, 0.8), 1.0), glaze=True, shift=0)
    back = cv.poly_mask([(cx - r * 1.2, cy - r), (cx - r * 0.2, cy - r), (cx - r * 0.5, cy + r), (cx - r * 1.2, cy + r)])
    cv.hatch(m * back, 65, 3.0, 0.7, opacity=0.55)
    stripe = cv.ellipse_mask(cx - r * 0.12, cy - r * 0.05, r * 0.2, r * 0.95)
    cv.wash(stripe * m * cv.poly_mask(_rect(cx - r, cy - r, cx + r, cy + r * 0.1)), ORANGE, opacity=1.0, rough=0.4, shift=0)
    visor = [(cx + r * 0.12, cy - r * 0.12), (cx + r * 0.95, cy - r * 0.3), (cx + r * 1.05, cy + r * 0.22),
             (cx + r * 0.55, cy + r * 0.42), (cx + r * 0.08, cy + r * 0.36)]
    cv.wash(cv.poly_mask(visor), INK, opacity=1.0, rough=0.3, shift=0)
    cv.stroke([(cx + r * 0.3, cy - r * 0.05), (cx + r * 0.85, cy - r * 0.18)], 2.2, hexcol("#9aa6bd"), opacity=0.9)
    cv.outline(visor, 1.6)
    rim = [(cx - r * 0.86, cy + r * 0.45), (cx + r * 0.1, cy + r * 0.4), (cx + r * 0.7, cy + r * 0.52),
           (cx + r * 0.7, cy + r * 0.64), (cx - r * 0.86, cy + r * 0.6)]
    cv.wash(cv.poly_mask(rim), hexcol("#2a2630"), opacity=1.0, rough=0.3, shift=0)
    cv.outline(shell, 2.6, INK, heavy_side=(0.2, 1))


def art_swing_helmet() -> "Image":
    cv = Canvas(AW, AH, seed=301, ss=SSF)
    _night(cv, glow=(0.62, 0.42))
    _rain(cv)
    hx, hy, r = 138, 74, 36
    # Speed lines trailing the swing.
    for i in range(4):
        y0 = hy - 18 + i * 14
        pts = [(hx - r - 6, y0), (hx - r - 40, y0 + 8 + i * 4), (hx - r - 86, y0 + 26 + i * 8)]
        cv.stroke(pts, 4.5 - i * 0.6, ORANGE_HI, opacity=0.55 - i * 0.08, taper=(0.05, 0.9), dry=0.4)
    # Ren's arm gripping the strap.
    cv.stroke([(18, AH), (60, 138), (96, 116)], 20, hexcol("#2b2632"), taper=(0.0, 0.15))
    cv.stroke([(26, 160), (62, 136)], 4, ORANGE, opacity=0.8, taper=(0.1, 0.1))
    cv.wash(cv.ellipse_mask(100, 114, 10, 9), SKIN, opacity=1.0, rough=0.3, shift=0)
    cv.stroke([(100, 114), (hx - r * 0.5, hy + r * 0.6)], 2.6, INK, taper=(0.05, 0.05))
    _helmet(cv, hx, hy, r)
    # Impact burst where it lands.
    pts = []
    for i in range(18):
        a = math.tau * i / 18
        rr = 28 if i % 2 == 0 else 12
        pts.append((206 + math.cos(a) * rr, 60 + math.sin(a) * rr))
    cv.wash(cv.poly_mask(pts), ORANGE_HI, opacity=0.9, rough=0.5, shift=0)
    cv.outline(pts, 1.6, INK)
    cv.splatter(210, 60, 26, 70, 0.4, 2.2)
    cv.grain(0.1)
    return cv.image()


def art_dodge() -> "Image":
    cv = Canvas(AW, AH, seed=302, ss=SSF)
    _night(cv, glow=(0.3, 0.4))
    _rain(cv)
    _ground(cv, 138)
    # Afterimages, then the rider.
    _figure(cv, 82, 38, "lean", 1.0, hexcol("#3a3446"), 0.45)
    _figure(cv, 106, 38, "lean", 1.0, hexcol("#2a2632"), 0.65)
    _figure(cv, 132, 40, "lean", 1.0)
    for i in range(5):
        y = 50 + i * 16
        cv.stroke([(40, y), (100, y + 2)], 1.6, ORANGE_HI, opacity=0.35, taper=(0.7, 0.05))
    # A fist whiffs past where Ren stood.
    cv.stroke([(AW, 52), (190, 58), (168, 62)], 13, hexcol("#3a2b26"), taper=(0.0, 0.1))
    cv.wash(cv.ellipse_mask(166, 62, 10, 9), SKIN, opacity=1.0, rough=0.3, shift=0)
    cv.outline([(166 + 10 * math.cos(a), 62 + 9 * math.sin(a)) for a in np.linspace(0, math.tau, 12)[:-1]], 1.6)
    cv.splatter(150, 150, 30, 40, 0.3, 1.6, hexcol("#8aa0c4"), 0.5)
    cv.grain(0.1)
    return cv.image()


def art_haggle() -> "Image":
    cv = Canvas(AW, AH, seed=303, ss=SSF)
    _night(cv, glow=(0.5, 0.35))
    _rain(cv, 0.15)
    # Counter top.
    counter = [(0, 112), (AW, 104), (AW, AH), (0, AH)]
    cm = cv.poly_mask(counter)
    cv.wash(cm, hexcol("#3b2a22"), opacity=1.0, rough=0.6, vary=0.4, shift=0)
    cv.hatch(cm, 8, 5, 0.6, opacity=0.4)
    cv.line((0, 112), (AW, 104), 2.4)
    # Long receipt curling off the counter.
    rec = [(60, 22), (128, 18), (132, 120), (124, 126), (116, 120), (108, 126), (100, 120),
           (92, 126), (84, 120), (76, 126), (68, 120)]
    rm = cv.poly_mask(rec)
    cv.shadow(rm, 0.5, 4)
    cv.wash(rm, PAPER, opacity=1.0, rough=0.4, vary=0.15, shift=0)
    cv.wash(rm, hexcol("#b9ad96"), opacity=0.35, rough=1.0, grad=((1, 0), 0.6), shift=0)
    cv.outline(rec, 1.6)
    for i in range(7):
        y = 34 + i * 12
        w = 30 + cv.rng.random() * 24
        cv.stroke([(70, y), (70 + w * 0.5, y + cv.rng.normal(0, 0.6)), (70 + w, y)], 1.3, INK, opacity=0.75, wobble=0.5)
    cv.line((70, 116), (122, 114), 1.8, ORANGE_DEEP)
    # Coin stacks.
    for sx, n in ((168, 5), (200, 3), (150, 2)):
        for i in range(n):
            y = 124 - i * 7
            em = cv.ellipse_mask(sx, y, 15, 5.5)
            cv.wash(em, mix(ORANGE_HI, PAPER, 0.25), opacity=1.0, rough=0.3, shift=0)
            cv.wash(em, ORANGE_DEEP, opacity=0.45, rough=0.6, grad=((0, 1), 0.7), shift=0)
            cv.outline([(sx + 15 * math.cos(a), y + 5.5 * math.sin(a)) for a in np.linspace(0, math.tau, 14)[:-1]], 1.2)
    # A pointing hand tapping the total.
    cv.stroke([(AW, 150), (180, 138), (138, 118)], 12, hexcol("#2b2530"), taper=(0.0, 0.3))
    cv.stroke([(150, 124), (128, 116)], 5, SKIN, taper=(0.0, 0.4))
    cv.grain(0.1)
    return cv.image()


def art_apologise() -> "Image":
    cv = Canvas(AW, AH, seed=304, ss=SSF)
    _night(cv, glow=(0.55, 0.2), glow_col=hexcol("#c98a4a"))
    _rain(cv)
    _ground(cv, 146)
    # Lamp cone falling on a bowed rider.
    cone = [(124, 0), (150, 0), (210, 150), (64, 150)]
    cv.paint(blur(cv.poly_mask(cone), 6 * cv.ss) * 0.22, ORANGE_HI)
    _figure(cv, 104, 56, "bow", 0.95)
    # Sweat / rain drops off the helmet.
    for dx, dy in ((92, 46), (86, 62), (98, 72)):
        cv.wash(cv.ellipse_mask(dx, dy, 2.2, 3.2), hexcol("#b8c8e0"), opacity=0.9, rough=0.2, shift=0)
    cv.splatter(120, 152, 40, 30, 0.3, 1.4, hexcol("#8aa0c4"), 0.4)
    cv.grain(0.1)
    return cv.image()


def art_distract() -> "Image":
    cv = Canvas(AW, AH, seed=305, ss=SSF)
    _night(cv, glow=(0.2, 0.3), glow_col=hexcol("#9b7ad0"))
    _rain(cv)
    _ground(cv, 146)
    # Headlamp beam sweeping across the alley.
    beam = [(66, 44), (AW, 4), (AW, 96)]
    cv.paint(blur(cv.poly_mask(beam), 5 * cv.ss) * 0.4, hexcol("#fff0c8"))
    _figure(cv, 52, 48, "throw", 0.95)
    cv.wash(cv.ellipse_mask(58, 47, 5, 3), hexcol("#fff0c8"), opacity=1.0, rough=0.2, shift=0)
    # Crumpled receipt tumbling through the air on a spiral.
    pts = [(96 + t * 9 + 10 * math.cos(t * 1.6), 34 - t * 1.5 + 10 * math.sin(t * 1.6)) for t in np.linspace(0, 10, 30)]
    cv.stroke(pts, 1.6, hexcol("#c9b8f0"), opacity=0.7, taper=(0.4, 0.05), dry=0.3)
    paper = [(188, 14), (204, 18), (210, 32), (198, 40), (184, 34), (180, 22)]
    cv.wash(cv.poly_mask(paper), PAPER, opacity=1.0, rough=0.3, shift=0)
    cv.outline(paper, 1.4)
    cv.line((186, 24), (202, 28), 1.0)
    cv.grain(0.1)
    return cv.image()


def art_slip_away() -> "Image":
    cv = Canvas(AW, AH, seed=306, ss=SSF)
    _night(cv, glow=(0.75, 0.4), glow_col=hexcol("#4f8a66"))
    # Wall and a half-open stairwell door spilling light.
    wall = cv.poly_mask(_rect(0, 0, AW, 140))
    cv.wash(wall, hexcol("#1d1c24"), opacity=0.85, rough=0.8, vary=0.5, shift=0)
    cv.hatch(wall, 95, 6, 0.6, opacity=0.25)
    door = [(150, 30), (206, 30), (206, 140), (150, 140)]
    cv.wash(cv.poly_mask(door), hexcol("#f2c67a"), opacity=1.0, rough=0.3, shift=0)
    cv.paint(blur(cv.poly_mask(door), 10 * cv.ss) * 0.5, ORANGE_HI)
    leaf = [(206, 30), (232, 22), (232, 150), (206, 140)]
    cv.wash(cv.poly_mask(leaf), hexcol("#2c3a33"), opacity=1.0, rough=0.4, shift=0)
    cv.outline(leaf, 1.8)
    cv.outline(door, 2.4)
    # Steps descending inside the light.
    for i in range(5):
        y = 96 + i * 9
        cv.line((156 + i * 4, y), (204, y), 1.4, hexcol("#7a5a2a"))
    # Light spilling across the floor.
    spill = [(150, 140), (206, 140), (240, AH), (90, AH)]
    cv.paint(blur(cv.poly_mask(spill), 4 * cv.ss) * 0.45, hexcol("#f2c67a"))
    _ground(cv, 140)
    _figure(cv, 160, 64, "run", 0.8)
    for i in range(4):
        y = 80 + i * 12
        cv.stroke([(96, y), (136, y)], 1.4, hexcol("#9be0b0"), opacity=0.4, taper=(0.8, 0.05))
    cv.grain(0.1)
    return cv.image()


ART_BUILDERS = {
    "swing_helmet": art_swing_helmet,
    "dodge": art_dodge,
    "haggle": art_haggle,
    "apologise": art_apologise,
    "distract": art_distract,
    "slip_away": art_slip_away,
}
