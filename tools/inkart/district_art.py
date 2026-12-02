"""District ("Lorong Kabus") floors, props and map tokens in ink-and-wash.

Tiles are 128x64 (2:1 iso). Props live in 128x160 cells whose base diamond is
centred at (64, 128). Tokens are 96x128 with feet at roughly (48, 114).
"""

from __future__ import annotations

import math

import numpy as np
from PIL import Image

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, hexcol, mix, smoothstep
from iso import HEAVY, box_faces, diamond, face_point, ink_box, lerp_pt

TW, TH = 128, 64
PW, PH = 128, 160
BCX, BCY = 64, 128  # prop base-diamond centre inside its cell
FLOOR_VARIANTS = 3


# =========================================================================== floors


def _floor_canvas(seed):
    return Canvas(TW, TH, seed=seed)


def _floor_base(cv, color, tex=0.6):
    """Seam-free diamond: hard-filled base + wash texture on top."""
    d = diamond(TW / 2, TH / 2, TW / 2 + 0.7, TH / 2 + 0.35)
    m = cv.poly_mask(d)
    cv.paint(m, color)
    inner = cv.poly_mask(diamond(TW / 2, TH / 2, TW / 2 - 1, TH / 2 - 0.5))
    cv.wash(inner, mix(color, INK, 0.15), opacity=tex, rough=0.0, gran=0.9, pool=0.0, vary=0.35, shift=0)
    return m


def _floor_edges(cv, opacity=0.45, width=0.9):
    """Faint broken joint lines on the two upper edges (neighbours supply the rest)."""
    t, r, b, l = diamond(TW / 2, TH / 2, TW / 2, TH / 2)
    for a, c in ((l, t), (t, r)):
        if cv.rng.random() < 0.85:
            s = cv.rng.uniform(0.0, 0.2)
            e = cv.rng.uniform(0.75, 1.0)
            cv.line(lerp_pt(a, c, s), lerp_pt(a, c, e), width, opacity=opacity, overshoot=0)


def _iso_pt(u, v):
    """Point inside the floor diamond: u along the top-left->top-right axis,
    v along top-left->bottom-left. u, v in 0..1."""
    t, r, b, l = diamond(TW / 2, TH / 2, TW / 2, TH / 2)
    # Diamond as quad: l -> t -> r -> b
    top = lerp_pt(l, t, u)
    bot = lerp_pt(b, r, u)
    return lerp_pt(top, bot, v)


def _crack(cv, start, steps, width=0.8, opacity=0.8):
    pts = [start]
    ang = cv.rng.uniform(0, math.tau)
    for _ in range(steps):
        ang += cv.rng.normal(0, 0.7)
        x, y = pts[-1]
        ln = cv.rng.uniform(4, 9)
        pts.append((x + math.cos(ang) * ln, y + math.sin(ang) * ln * 0.5))
    cv.stroke(pts, width, taper=(0.1, 0.6), wobble=0.2, opacity=opacity, smooth=False)
    if cv.rng.random() < 0.6 and len(pts) > 3:
        k = int(cv.rng.integers(1, len(pts) - 1))
        x, y = pts[k]
        a2 = ang + cv.rng.choice([-1, 1]) * 1.1
        cv.stroke([(x, y), (x + math.cos(a2) * 6, y + math.sin(a2) * 3)], width * 0.7, taper=(0.0, 0.8), opacity=opacity)


def _stipple(cv, region, n, color, rmax=0.7, opacity=0.6):
    ys, xs = np.nonzero(region > 0.5)
    if len(xs) == 0:
        return
    from PIL import ImageDraw

    from brush import SS

    img = Image.new("L", (cv.W, cv.H), 0)
    d = ImageDraw.Draw(img)
    idx = cv.rng.integers(0, len(xs), n)
    for i in idx:
        r = cv.rng.uniform(0.25, rmax) * SS
        x, y = xs[i], ys[i]
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    cv.paint(np.asarray(img, np.float32) / 255.0 * opacity, color)


def _wet_sheen(cv, region, n=4, color=hexcol("#9a9cb4"), opacity=0.22):
    """Rain sheen: pale dragged glaze strokes along the iso axis."""
    for _ in range(n):
        u = cv.rng.uniform(0.1, 0.8)
        v = cv.rng.uniform(0.1, 0.9)
        a = _iso_pt(u, v)
        b = _iso_pt(min(1, u + cv.rng.uniform(0.15, 0.35)), v + cv.rng.normal(0, 0.03))
        cv.stroke([a, b], cv.rng.uniform(1.2, 2.6), color, taper=(0.4, 0.5), dry=0.5, opacity=opacity, clip=region)


def _puddle(cv, region, glow=True):
    """Shallow rain puddle: reflects the night sky, so it reads lighter, not darker."""
    c = _iso_pt(cv.rng.uniform(0.35, 0.6), cv.rng.uniform(0.35, 0.6))
    rx, ry = cv.rng.uniform(16, 24), cv.rng.uniform(6, 9)
    pm = cv.ellipse_mask(c[0], c[1], rx, ry)
    n = cv.noise(5, 3)
    pm = smoothstep(0.45, 0.6, pm * (0.55 + n * 0.9)) * region
    cv.wash(pm, hexcol("#6c7088"), opacity=0.45, rough=1.5, gran=0.1, pool=0.05, vary=0.3, shift=0)
    cv.stroke([(c[0] - rx * 0.6, c[1] - 1), (c[0] + rx * 0.4, c[1] - 2)], 1.2, hexcol("#aeb3c8"), opacity=0.45, dry=0.4, clip=pm)
    if glow:
        cv.stroke([(c[0] + 3, c[1] - ry * 0.7), (c[0] + 2, c[1] + ry * 0.7)], 2.6, ORANGE_HI, taper=(0.5, 0.5), dry=0.5, opacity=0.4, clip=pm)


def floor_street(variant):
    cv = _floor_canvas(100 + variant)
    m = _floor_base(cv, hexcol("#4b4953"), tex=0.75)
    _stipple(cv, m, 260, hexcol("#2a2830"), 0.6, 0.55)
    _stipple(cv, m, 120, hexcol("#7c7a86"), 0.45, 0.35)
    _wet_sheen(cv, m, 5)
    if variant == 1:
        # Faint oil stain bloom
        c = _iso_pt(0.55, 0.5)
        sm = cv.ellipse_mask(c[0], c[1], 18, 7) * m
        cv.wash(sm, hexcol("#2c2a33"), opacity=0.35, rough=4.0, gran=0.6, pool=0.1, bloom=0.5, vary=0.4)
        _crack(cv, _iso_pt(0.2, 0.8), 5, 0.7, 0.5)
    elif variant == 2:
        _puddle(cv, m)
    else:
        _crack(cv, _iso_pt(0.6, 0.25), 6, 0.8, 0.7)
    _floor_edges(cv, 0.35)
    cv.grain(0.12)
    return cv.image()


def floor_void_deck(variant):
    cv = _floor_canvas(200 + variant)
    m = _floor_base(cv, hexcol("#8f8b84"), tex=0.55)
    # Expansion joint through the middle of the slab
    cv.line(_iso_pt(0.5, 0.02), _iso_pt(0.5, 0.98), 0.8, opacity=0.5, overshoot=0)
    # Water stains: blooming darker washes
    for _ in range(2 + variant):
        c = _iso_pt(cv.rng.uniform(0.15, 0.85), cv.rng.uniform(0.15, 0.85))
        sm = cv.ellipse_mask(c[0], c[1], cv.rng.uniform(8, 20), cv.rng.uniform(3, 8)) * m
        cv.wash(sm, hexcol("#6d6962"), opacity=0.4, rough=4.0, gran=0.8, pool=0.15, bloom=0.4, vary=0.35)
    _stipple(cv, m, 120, hexcol("#5d5a55"), 0.5, 0.45)
    if variant == 2:
        _crack(cv, _iso_pt(0.25, 0.3), 7, 0.7, 0.7)
    _wet_sheen(cv, m, 2, opacity=0.15)
    _floor_edges(cv, 0.5)
    cv.grain(0.1)
    return cv.image()


def floor_hawker(variant):
    cv = _floor_canvas(300 + variant)
    m = _floor_base(cv, hexcol("#aaa397"), tex=0.4)
    n = 4
    tones = [hexcol("#aea79b"), hexcol("#928b80")]
    for i in range(n):
        for j in range(n):
            q = [_iso_pt(i / n, j / n), _iso_pt((i + 1) / n, j / n), _iso_pt((i + 1) / n, (j + 1) / n), _iso_pt(i / n, (j + 1) / n)]
            qm = cv.poly_mask(q) * m
            t = tones[(i + j) % 2]
            t = mix(t, INK, cv.rng.uniform(0.0, 0.12))
            cv.wash(qm, t, opacity=0.85, rough=0.3, gran=0.5, pool=0.5, shift=0.3)
    # Grout lines
    for i in range(1, n):
        cv.line(_iso_pt(i / n, 0), _iso_pt(i / n, 1), 0.6, opacity=0.55, overshoot=0)
        cv.line(_iso_pt(0, i / n), _iso_pt(1, i / n), 0.6, opacity=0.55, overshoot=0)
    # Grease & grime
    for _ in range(2):
        c = _iso_pt(cv.rng.uniform(0.2, 0.8), cv.rng.uniform(0.2, 0.8))
        sm = cv.ellipse_mask(c[0], c[1], cv.rng.uniform(6, 14), cv.rng.uniform(3, 6)) * m
        cv.wash(sm, hexcol("#6e665a"), opacity=0.3, rough=4.0, gran=0.8, pool=0.15, vary=0.35)
    if variant == 1:
        # Dropped paper napkin
        c = _iso_pt(0.6, 0.4)
        nap = [(c[0] - 4, c[1]), (c[0] + 1, c[1] - 3), (c[0] + 6, c[1] - 1), (c[0] + 1, c[1] + 2.5)]
        cv.wash(cv.poly_mask(nap), PAPER, rough=0.2, gran=0.2, shift=0)
        cv.outline(nap, 0.6)
    _floor_edges(cv, 0.55)
    cv.grain(0.1)
    return cv.image()


def floor_alley(variant):
    cv = _floor_canvas(400 + variant)
    m = _floor_base(cv, hexcol("#3f3d46"), tex=0.85)
    _stipple(cv, m, 220, hexcol("#1f1d24"), 0.7, 0.6)
    if variant == 0:
        # Storm drain grate set into the kerb
        gt = [_iso_pt(0.3, 0.3), _iso_pt(0.7, 0.3), _iso_pt(0.7, 0.7), _iso_pt(0.3, 0.7)]
        gm = cv.poly_mask(gt)
        cv.wash(gm, hexcol("#121016"), rough=0.2, gran=0.3, pool=0.0, shift=0)
        for k in range(1, 6):
            u = 0.3 + 0.4 * k / 6
            a, b = _iso_pt(u, 0.31), _iso_pt(u, 0.69)
            cv.line(a, b, 1.6, hexcol("#7a7884"), overshoot=0, wobble=0.05)
            cv.line((a[0] + 0.6, a[1] - 0.4), (b[0] + 0.6, b[1] - 0.4), 0.5, hexcol("#b0aebb"), overshoot=0, opacity=0.6)
        cv.outline(gt, 1.2)
    elif variant == 1:
        # Scattered litter: crushed cup + flyer
        c = _iso_pt(0.35, 0.6)
        fl = [(c[0] - 6, c[1]), (c[0], c[1] - 3), (c[0] + 7, c[1] - 0.5), (c[0] + 1, c[1] + 3)]
        cv.wash(cv.poly_mask(fl), hexcol("#c9c2b2"), rough=0.2, gran=0.3, shift=0)
        cv.outline(fl, 0.6)
        cv.line((c[0] - 3, c[1]), (c[0] + 3, c[1] - 1), 0.5, opacity=0.5)
        c2 = _iso_pt(0.7, 0.35)
        cup = cv.ellipse_mask(c2[0], c2[1], 3.0, 1.8)
        cv.wash(cup, ORANGE, rough=0.2, gran=0.4, shift=0)
        _crack(cv, _iso_pt(0.15, 0.2), 4, 0.7, 0.6)
    else:
        _puddle(cv, m, glow=False)
    _wet_sheen(cv, m, 4, opacity=0.18)
    _floor_edges(cv, 0.4)
    cv.grain(0.12)
    return cv.image()


def floor_rest(variant):
    cv = _floor_canvas(500 + variant)
    m = _floor_base(cv, hexcol("#9e9486"), tex=0.5)
    # Warm lantern glow pooled on the ground
    c = (TW / 2, TH / 2)
    glow = cv.ellipse_mask(c[0], c[1], 44, 20)
    from brush import blur, SS

    cv.paint(blur(glow, 8 * SS) * m * 0.35, ORANGE_HI)
    # Woven orange mat
    mat = [_iso_pt(0.25, 0.25), _iso_pt(0.75, 0.25), _iso_pt(0.75, 0.75), _iso_pt(0.25, 0.75)]
    mm = cv.poly_mask(mat)
    cv.wash(mm, ORANGE, rough=0.4, gran=0.6, pool=0.6)
    cv.hatch(mm, 26.5, 2.2, 0.45, ORANGE_DEEP, opacity=0.6, gaps=0.0)
    cv.hatch(mm, -26.5, 2.2, 0.45, ORANGE_DEEP, opacity=0.4, gaps=0.0)
    cv.outline(mat, 1.0)
    _stipple(cv, m, 80, hexcol("#6f665a"), 0.5, 0.45)
    _floor_edges(cv, 0.45)
    cv.grain(0.1)
    return cv.image()


def floor_exit(variant):
    cv = _floor_canvas(600 + variant)
    m = _floor_base(cv, hexcol("#6c6b75"), tex=0.5)
    # Diamond tread plate
    for i in range(1, 8):
        for j in range(1, 8):
            p = _iso_pt(i / 8, j / 8)
            off = 1.4 if (i + j) % 2 else -1.4
            cv.line((p[0] - 1.6, p[1] + off * 0.5), (p[0] + 1.6, p[1] - off * 0.5), 0.7, hexcol("#a4a3ae"), overshoot=0, wobble=0, opacity=0.7)
    # Rivets
    for u, v in ((0.08, 0.08), (0.92, 0.08), (0.92, 0.92), (0.08, 0.92)):
        p = _iso_pt(u, v)
        cv.paint(cv.ellipse_mask(p[0], p[1], 1.2, 0.8), INK)
    # Painted orange arrow pointing deeper
    a = [_iso_pt(0.35, 0.3), _iso_pt(0.65, 0.3), _iso_pt(0.65, 0.55), _iso_pt(0.78, 0.55), _iso_pt(0.5, 0.82), _iso_pt(0.22, 0.55), _iso_pt(0.35, 0.55)]
    am = cv.poly_mask(a)
    cv.wash(am, ORANGE, rough=0.3, gran=0.7, pool=0.5)
    # Worn paint: dry-brush scuffs knock back the arrow
    cv.erase(am * smoothstep(0.72, 0.8, cv.tooth) * 0.6)
    cv.outline(a, 0.8, opacity=0.8)
    cv.outline(diamond(TW / 2, TH / 2, TW / 2 - 3, TH / 2 - 1.5), 0.8, opacity=0.6)
    _wet_sheen(cv, m, 2, opacity=0.18)
    cv.grain(0.1)
    return cv.image()


FLOOR_BUILDERS = [floor_street, floor_void_deck, floor_hawker, floor_alley, floor_rest, floor_exit]


def build_floors_atlas() -> Image.Image:
    atlas = Image.new("RGBA", (TW * len(FLOOR_BUILDERS), TH * FLOOR_VARIANTS), (0, 0, 0, 0))
    for col, fn in enumerate(FLOOR_BUILDERS):
        for v in range(FLOOR_VARIANTS):
            atlas.paste(fn(v), (col * TW, v * TH))
    return atlas


# =========================================================================== props


def _prop_canvas(seed):
    return Canvas(PW, PH, seed=seed)


def _glow(cv, cx, cy, rx, ry, opacity=0.35, color=ORANGE_HI):
    from brush import SS, blur

    g = blur(cv.ellipse_mask(cx, cy, rx, ry), max(rx, ry) * 0.6 * SS)
    cv.paint(np.clip(g * 1.6, 0, 1) * opacity, color)


def _neon(cv, pts, width=1.6):
    _glow(cv, np.mean([p[0] for p in pts]), np.mean([p[1] for p in pts]), 14, 10, 0.35)
    cv.stroke(pts, width + 1.6, ORANGE, taper=(0.1, 0.1), wobble=0.1, opacity=0.8)
    cv.stroke(pts, width * 0.6, hexcol("#ffe2bd"), taper=(0.1, 0.1), wobble=0.1)


def _face_quad(face, u0, v0, u1, v1):
    return [face_point(face, u0, v0), face_point(face, u1, v0), face_point(face, u1, v1), face_point(face, u0, v1)]


def prop_shophouse():
    cv = _prop_canvas(1001)
    tone = hexcol("#a9a49b")
    top, left, right = ink_box(cv, BCX, BCY, 64, 32, 88, tone, line=2.2, hatch_left=False)
    # Weathering: rain streaks down from the cornice
    for face in (left, right):
        fm = cv.poly_mask(face)
        for _ in range(7):
            u = cv.rng.uniform(0.05, 0.95)
            a = face_point(face, u, 0.08)
            b = face_point(face, u, cv.rng.uniform(0.35, 0.9))
            cv.stroke([a, b], cv.rng.uniform(1.0, 2.6), hexcol("#4d4a47"), taper=(0.0, 0.9), dry=0.55, opacity=0.35, clip=fm)
    # Cornice band
    lm = cv.poly_mask(_face_quad(left, 0, 0.02, 1, 0.1))
    cv.wash(lm, hexcol("#7f5444"), rough=0.3, gran=0.6, pool=0.5)
    rm = cv.poly_mask(_face_quad(right, 0, 0.02, 1, 0.1))
    cv.wash(rm, hexcol("#5a3a30"), rough=0.3, gran=0.6, pool=0.5)
    # Upper louvred windows (left face)
    for u0 in (0.12, 0.56):
        w = _face_quad(left, u0, 0.17, u0 + 0.3, 0.45)
        wm = cv.poly_mask(w)
        cv.wash(wm, hexcol("#2a2731"), rough=0.2, gran=0.4)
        for k in range(1, 6):
            vv = 0.17 + 0.28 * k / 6
            cv.line(face_point(left, u0 + 0.02, vv), face_point(left, u0 + 0.28, vv), 0.6, hexcol("#6e6a76"), overshoot=0, opacity=0.8)
        # Warm light leaking through one shutter
        if u0 > 0.5:
            cv.wash(cv.poly_mask(_face_quad(left, u0 + 0.05, 0.26, u0 + 0.16, 0.42)), hexcol("#c98a4f"), opacity=0.7, rough=0.3)
        cv.outline(w, 1.0)
    # Five-foot-way awning ledge
    aw = _face_quad(left, -0.02, 0.5, 1.0, 0.58)
    cv.wash(cv.poly_mask(aw), hexcol("#8d553c"), rough=0.3, gran=0.6, pool=0.5)
    cv.outline(aw, 1.2, heavy_side=HEAVY)
    cv.shadow(cv.poly_mask(_face_quad(left, 0, 0.58, 1, 0.68)), 0.55, 1.2)
    # Roll-up shutter (ground floor)
    sh = _face_quad(left, 0.1, 0.66, 0.9, 0.98)
    shm = cv.poly_mask(sh)
    cv.wash(shm, hexcol("#3d3b46"), rough=0.2, gran=0.5)
    for k in range(1, 9):
        vv = 0.66 + 0.32 * k / 9
        cv.line(face_point(left, 0.11, vv), face_point(left, 0.89, vv), 0.55, hexcol("#18161d"), overshoot=0, opacity=0.8)
    cv.outline(sh, 1.0)
    # Graffiti tag scrawl on shutter (illegible scribble)
    p0 = face_point(left, 0.3, 0.82)
    cv.stroke([p0, (p0[0] + 4, p0[1] - 4), (p0[0] + 7, p0[1] + 1), (p0[0] + 11, p0[1] - 3), (p0[0] + 15, p0[1] + 3)], 0.9, hexcol("#c9c4ba"), opacity=0.55)
    # Projecting neon signboard
    sb = _face_quad(left, 0.2, 0.34, 0.5, 0.48)
    _glow(cv, *face_point(left, 0.35, 0.41), 22, 16, 0.4)
    cv.wash(cv.poly_mask(sb), hexcol("#2b1d17"), rough=0.2, gran=0.3)
    _neon(cv, [face_point(left, 0.24, 0.43), face_point(left, 0.3, 0.38), face_point(left, 0.36, 0.44), face_point(left, 0.44, 0.39)], 1.2)
    cv.outline(sb, 1.1)
    # Right face: shutters + side window
    for u0 in (0.15, 0.6):
        w = _face_quad(right, u0, 0.2, u0 + 0.25, 0.42)
        cv.wash(cv.poly_mask(w), hexcol("#1e1c23"), rough=0.2)
        cv.outline(w, 0.9)
    door = _face_quad(right, 0.3, 0.62, 0.7, 0.98)
    cv.wash(cv.poly_mask(door), hexcol("#1b1920"), rough=0.2)
    cv.outline(door, 1.0)
    # Air-con unit on the corner
    ac = _face_quad(right, 0.06, 0.48, 0.22, 0.58)
    cv.wash(cv.poly_mask(ac), hexcol("#bcb8b0"), rough=0.2)
    cv.outline(ac, 0.8)
    cv.stroke([face_point(right, 0.14, 0.58), face_point(right, 0.12, 0.9)], 0.7, hexcol("#2b2a30"), opacity=0.8)
    cv.splatter(BCX + 20, BCY - 10, 10, 30, 0.2, 0.7, opacity=0.6)
    cv.grain(0.12)
    return cv.image()


def prop_pillar():
    cv = _prop_canvas(1002)
    ink_box(cv, BCX, BCY - 2, 38, 19, 14, hexcol("#7b7872"), line=1.6)
    top, left, right = ink_box(cv, BCX, BCY - 16, 26, 13, 86, hexcol("#a19d95"), line=1.9, shadow=False)
    # Dark dado band at kick height
    for face, c in ((left, hexcol("#4a4845")), (right, hexcol("#363432"))):
        cv.wash(cv.poly_mask(_face_quad(face, 0, 0.78, 1, 1.0)), c, rough=0.2, gran=0.6, pool=0.4)
        cv.line(face_point(face, 0, 0.78), face_point(face, 1, 0.78), 0.8, overshoot=0)
    # Block number placard
    pl = _face_quad(left, 0.25, 0.22, 0.75, 0.36)
    cv.wash(cv.poly_mask(pl), ORANGE, rough=0.2, gran=0.5)
    cv.outline(pl, 0.9)
    a, b = face_point(left, 0.38, 0.29), face_point(left, 0.62, 0.29)
    cv.line(a, b, 1.4, hexcol("#2a1a10"), overshoot=0)
    # Scuffs, rain streaks and peeling posters
    lm = cv.poly_mask(left)
    for _ in range(5):
        u = cv.rng.uniform(0.1, 0.9)
        cv.stroke([face_point(left, u, 0.05), face_point(left, u, cv.rng.uniform(0.3, 0.7))], 1.4, hexcol("#5e5b56"), taper=(0, 0.9), dry=0.55, opacity=0.3, clip=lm)
    po = _face_quad(left, 0.15, 0.48, 0.5, 0.66)
    cv.wash(cv.poly_mask(po), hexcol("#d8d1c2"), rough=0.3, gran=0.4)
    cv.outline(po, 0.6, opacity=0.8)
    for k in range(3):
        vv = 0.52 + k * 0.04
        cv.line(face_point(left, 0.19, vv), face_point(left, 0.44, vv), 0.4, opacity=0.6, overshoot=0)
    cv.grain(0.12)
    return cv.image()


def _stall(cv, canopy_tone, canopy_side, counter_tone):
    # Counter
    top, left, right = ink_box(cv, BCX, BCY, 58, 29, 36, counter_tone, line=1.9)
    # Steel counter-top edge highlight
    cv.line(top[3], top[2], 0.8, hexcol("#e4e0d8"), opacity=0.8, overshoot=0)
    # Poles
    for x0, y0 in ((BCX - 54, BCY - 30), (BCX + 54, BCY - 30)):
        cv.stroke([(x0, y0 + 4), (x0, y0 - 52)], 2.2, INK, taper=(0.02, 0.02), wobble=0.1)
    # Canopy slab
    ct, cl, cr = box_faces(BCX, BCY - 82, 62, 31, 10)
    cv.shadow(cv.poly_mask(diamond(BCX + 6, BCY - 40, 58, 26)), 0.25, 4)
    cv.wash(cv.poly_mask(ct), canopy_tone, rough=0.3, gran=0.6, pool=0.5)
    cv.wash(cv.poly_mask(cl), canopy_side, rough=0.3, gran=0.6, pool=0.6)
    cv.wash(cv.poly_mask(cr), mix(canopy_side, INK, 0.4), rough=0.3, gran=0.6, pool=0.6)
    # Corrugation lines on canopy top
    for k in range(1, 8):
        a = face_point([ct[3], ct[0], ct[1], ct[2]], k / 8, 0.0)
        b = face_point([ct[3], ct[0], ct[1], ct[2]], k / 8, 1.0)
        cv.line(a, b, 0.5, opacity=0.45, overshoot=0)
    cv.outline([ct[0], ct[1], cr[2], cr[3], cl[3], cl[0]], 1.6, heavy_side=HEAVY)
    cv.line(ct[2], cr[3], 1.0)
    cv.line(ct[3], ct[2], 0.8)
    cv.line(ct[2], ct[1], 0.8)
    return top, left, right


def _lantern(cv, x, y, r=6):
    _glow(cv, x, y + 6, 26, 20, 0.5)
    cv.stroke([(x, y - 14), (x, y - r)], 0.8)
    lm = cv.ellipse_mask(x, y, r * 0.8, r)
    cv.wash(lm, ORANGE_HI, rough=0.2, gran=0.3, pool=0.6)
    cv.paint(cv.ellipse_mask(x - 1, y - 1, r * 0.35, r * 0.5) * 0.8, hexcol("#fff1d2"))
    cv.outline([(x - r * 0.8, y), (x, y - r), (x + r * 0.8, y), (x, y + r)], 0.9)
    cv.stroke([(x, y + r), (x, y + r + 5)], 1.0, ORANGE_DEEP)


def prop_hawker():
    cv = _prop_canvas(1003)
    top, left, right = _stall(cv, hexcol("#cfcac0"), ORANGE, hexcol("#8f8a82"))
    # Stacked bowls & bottles on the counter
    for i in range(3):
        bx, by = top[3][0] + 22 + i * 10, top[3][1] - 2 + i * 3
        cv.wash(cv.ellipse_mask(bx, by, 4, 2.2), PAPER, rough=0.2)
        cv.outline([(bx - 4, by), (bx, by - 2), (bx + 4, by), (bx, by + 2)], 0.6)
    # Menu board on left face
    mb = _face_quad(left, 0.15, 0.15, 0.85, 0.6)
    cv.wash(cv.poly_mask(mb), hexcol("#e1d9c8"), rough=0.2, gran=0.4)
    cv.outline(mb, 0.9)
    for k in range(4):
        vv = 0.22 + k * 0.09
        cv.line(face_point(left, 0.22, vv), face_point(left, 0.22 + cv.rng.uniform(0.3, 0.55), vv), 0.6, opacity=0.75, overshoot=0)
    _lantern(cv, BCX - 18, BCY - 54)
    cv.grain(0.12)
    return cv.image()


def prop_noodle():
    cv = _prop_canvas(1004)
    top, left, right = _stall(cv, ORANGE_HI, ORANGE, hexcol("#8f867b"))
    # Steaming stock pot
    px, py = BCX + 6, top[0][1] + 26
    pot = cv.ellipse_mask(px, py, 10, 5)
    body = cv.poly_mask([(px - 10, py), (px + 10, py), (px + 9, py + 10), (px - 9, py + 10)])
    cv.wash(body, hexcol("#8c8a90"), rough=0.2, gran=0.5, pool=0.5)
    cv.wash(pot, hexcol("#3a3740"), rough=0.2)
    cv.outline([(px - 10, py), (px - 9, py + 10), (px + 9, py + 10), (px + 10, py)], 1.0, closed=False)
    cv.stroke([(px - 10, py), (px, py - 5), (px + 10, py), (px, py + 5), (px - 10, py)], 0.9, smooth=True)
    # Steam wisps
    for k in range(3):
        x0 = px - 5 + k * 5
        pts = [(x0, py - 4)]
        for s in range(5):
            pts.append((x0 + math.sin(s * 1.3 + k) * 3, py - 8 - s * 6))
        cv.stroke(pts, 1.6, hexcol("#d9d6de"), taper=(0.2, 0.8), dry=0.6, opacity=0.5)
    _lantern(cv, BCX + 22, BCY - 60, 7)
    # Plastic stools in front
    for sx, sy, tn in ((BCX - 22, BCY + 12, hexcol("#c46a2c")), (BCX + 18, BCY + 14, hexcol("#7f766c"))):
        ink_box(cv, sx, sy, 7, 3.5, 10, tn, line=1.0, hatch_right=False)
    cv.grain(0.12)
    return cv.image()


def prop_lift():
    cv = _prop_canvas(1005)
    top, left, right = ink_box(cv, BCX, BCY, 64, 32, 84, hexcol("#aaa9b1"), line=2.2)
    # Glazed tile cladding lines
    lm = cv.poly_mask(left)
    for k in range(1, 10):
        vv = k / 10
        cv.line(face_point(left, 0, vv), face_point(left, 1, vv), 0.4, opacity=0.25, overshoot=0)
    # Steel lift doors
    door = _face_quad(left, 0.18, 0.28, 0.72, 1.0)
    dm = cv.poly_mask(door)
    cv.wash(dm, hexcol("#6f707c"), rough=0.2, gran=0.4, pool=0.5)
    cv.hatch(dm, 90 - 26.5, 3.0, 0.4, hexcol("#3c3c46"), opacity=0.35)
    # Brushed-metal reflections
    for u in (0.27, 0.6):
        cv.stroke([face_point(left, u, 0.32), face_point(left, u - 0.02, 0.95)], 1.4, hexcol("#c9cad6"), dry=0.5, opacity=0.5, clip=dm)
    cv.line(face_point(left, 0.45, 0.28), face_point(left, 0.45, 1.0), 1.1, overshoot=0)
    cv.outline(door, 1.4)
    # Floor indicator + call button
    ind = _face_quad(left, 0.3, 0.16, 0.6, 0.24)
    _glow(cv, *face_point(left, 0.45, 0.2), 12, 6, 0.4)
    cv.wash(cv.poly_mask(ind), hexcol("#1a1418"), rough=0.1)
    cv.line(face_point(left, 0.36, 0.2), face_point(left, 0.54, 0.2), 1.2, ORANGE_HI, overshoot=0)
    btn = face_point(left, 0.82, 0.55)
    _glow(cv, btn[0], btn[1], 7, 7, 0.5)
    cv.paint(cv.ellipse_mask(btn[0], btn[1], 2.2, 2.6), ORANGE_HI)
    cv.outline([(btn[0] - 3, btn[1] - 4), (btn[0] + 3, btn[1] - 5), (btn[0] + 3, btn[1] + 4), (btn[0] - 3, btn[1] + 5)], 0.7)
    # Fluorescent tube glow on the ceiling edge
    cv.stroke([face_point(left, 0.1, 0.06), face_point(left, 0.9, 0.06)], 1.6, hexcol("#e9eef0"), opacity=0.8, taper=(0.05, 0.05))
    cv.grain(0.12)
    return cv.image()


def prop_fern():
    cv = _prop_canvas(1006)
    # Terracotta planter
    top, left, right = ink_box(cv, BCX, BCY - 6, 26, 13, 24, hexcol("#9b6448"), line=1.6, top_tone=hexcol("#3a2a22"))
    cv.line(top[3], top[0], 1.2, hexcol("#c48563"), opacity=0.7, overshoot=0)
    # Soil
    cv.wash(cv.poly_mask(diamond(top[0][0], top[0][1] + 13, 22, 10)), hexcol("#221a16"), rough=0.6)
    # Fronds: tapered brush strokes with leaflet ticks
    base = (BCX, BCY - 40)
    greens = [hexcol("#2e4a35"), hexcol("#456b4a"), hexcol("#6b9466")]
    for k in range(13):
        ang = math.pi + (k / 12) * math.pi + cv.rng.normal(0, 0.1)
        ln = cv.rng.uniform(34, 52)
        pts = []
        for s in range(8):
            t = s / 7
            x = base[0] + math.cos(ang) * ln * t
            y = base[1] + math.sin(ang) * ln * t * 0.95 + (t * t) * ln * 0.3
            pts.append((x, y))
        col = greens[k % 3]
        cv.stroke(pts, 2.2, col, taper=(0.1, 0.9), wobble=0.3)
        for s in range(1, 7):
            x, y = pts[s]
            nx, ny = pts[s + 1][0] - x, pts[s + 1][1] - y
            nl = math.hypot(nx, ny) or 1
            px_, py_ = -ny / nl, nx / nl
            sz = 5.5 * (1 - s / 8)
            for sg in (-1, 1):
                cv.stroke([(x, y), (x + px_ * sz * sg + nx * 0.3, y + py_ * sz * sg + ny * 0.3)], 1.5, col, taper=(0.0, 0.9), wobble=0.1)
        cv.stroke(pts, 0.6, INK, taper=(0.1, 0.9), opacity=0.7)
    cv.grain(0.12)
    return cv.image()


def prop_crates():
    cv = _prop_canvas(1007)
    # Two stacked delivery crates
    t1, l1, r1 = ink_box(cv, BCX - 14, BCY - 2, 26, 13, 26, hexcol("#b09f86"), line=1.6)
    t2, l2, r2 = ink_box(cv, BCX - 16, BCY - 28, 20, 10, 20, hexcol("#c0af96"), line=1.5, shadow=False)
    for face in (l1, l2):
        cv.wash(cv.poly_mask(_face_quad(face, 0.0, 0.35, 1.0, 0.5)), ORANGE, rough=0.2, gran=0.5)
    # Plank lines
    for face in (l1, r1):
        for k in (0.33, 0.66):
            cv.line(face_point(face, 0, k), face_point(face, 1, k), 0.5, opacity=0.55, overshoot=0)
    # Shipping label
    lb = _face_quad(r1, 0.3, 0.55, 0.7, 0.85)
    cv.wash(cv.poly_mask(lb), PAPER, rough=0.2)
    cv.outline(lb, 0.6)
    # Bollard with reflective orange band
    bx, by = BCX + 26, BCY + 2
    shaft = [(bx - 5, by - 40), (bx + 5, by - 40), (bx + 5, by), (bx - 5, by)]
    cv.shadow(cv.ellipse_mask(bx + 6, by + 2, 9, 4), 0.5, 1.5)
    sm = cv.poly_mask(shaft)
    cv.wash(sm, hexcol("#4d4d57"), rough=0.2, gran=0.5, grad=((1, 0), 0.6))
    cv.wash(cv.poly_mask([(bx - 5, by - 34), (bx + 5, by - 34), (bx + 5, by - 28), (bx - 5, by - 28)]), ORANGE_HI, rough=0.1, gran=0.4, grad=((1, 0), 0.5))
    cv.wash(cv.ellipse_mask(bx, by - 40, 5, 2.4), hexcol("#7a7a86"), rough=0.1)
    cv.outline(shaft, 1.2, heavy_side=(1, 0))
    cv.stroke([(bx - 5, by - 40), (bx, by - 42.4), (bx + 5, by - 40)], 1.0)
    cv.stroke([(bx - 2.5, by - 38), (bx - 2.5, by - 2)], 0.9, hexcol("#9b9ba8"), dry=0.4, opacity=0.6)
    cv.grain(0.12)
    return cv.image()


def prop_bicycle():
    cv = _prop_canvas(1008)
    # Kerb anchor
    ink_box(cv, BCX, BCY - 4, 44, 22, 6, hexcol("#87847d"), line=1.3)
    # Steel U-hoops
    for k in range(2):
        hx, hy = BCX - 26 + k * 30, BCY - 14 - k * 4
        cv.stroke([(hx, hy), (hx, hy - 30), (hx + 8, hy - 36), (hx + 16, hy - 30), (hx + 16, hy - 6)], 2.4, hexcol("#9a9da8"), taper=(0.0, 0.0), wobble=0.15)
        cv.stroke([(hx, hy), (hx, hy - 30), (hx + 8, hy - 36), (hx + 16, hy - 30), (hx + 16, hy - 6)], 0.8, INK, taper=(0.0, 0.0), wobble=0.15, opacity=0.9)
    # Bicycle leaning on the hoop
    w1 = (BCX - 26, BCY - 18)
    w2 = (BCX + 18, BCY - 34)
    for wx, wy in (w1, w2):
        ring = []
        for s in range(25):
            a = s / 24 * math.tau
            ring.append((wx + math.cos(a) * 11, wy + math.sin(a) * 12))
        cv.stroke(ring, 2.2, INK, taper=(0.05, 0.05), wobble=0.2)
        for s in range(6):
            a = s / 6 * math.pi
            cv.line((wx - math.cos(a) * 9, wy - math.sin(a) * 10), (wx + math.cos(a) * 9, wy + math.sin(a) * 10), 0.35, hexcol("#6c6f7a"), overshoot=0)
    hub = (BCX - 6, BCY - 30)
    frame = [w1, hub, (BCX + 6, BCY - 44), w2]
    cv.stroke(frame, 1.8, hexcol("#d6d1c6"), taper=(0, 0), smooth=False, wobble=0.1)
    cv.stroke([hub, (BCX - 10, BCY - 46), (BCX + 6, BCY - 44)], 1.8, hexcol("#d6d1c6"), taper=(0, 0), smooth=False, wobble=0.1)
    cv.stroke([w1, (BCX - 10, BCY - 46)], 1.6, hexcol("#bdb8ad"), taper=(0, 0), smooth=False)
    cv.stroke(frame, 0.6, INK, taper=(0, 0), smooth=False, opacity=0.9)
    # Seat and handlebar
    cv.stroke([(BCX - 15, BCY - 48), (BCX - 6, BCY - 50)], 2.6, INK, taper=(0.1, 0.2))
    cv.stroke([(BCX + 6, BCY - 44), (BCX + 10, BCY - 54), (BCX + 16, BCY - 55)], 1.6, INK, taper=(0.0, 0.3))
    # Orange delivery basket over the rear wheel
    bk = [(w1[0] - 10, w1[1] - 20), (w1[0] + 6, w1[1] - 24), (w1[0] + 8, w1[1] - 14), (w1[0] - 8, w1[1] - 10)]
    bm = cv.poly_mask(bk)
    cv.wash(bm, ORANGE, rough=0.2, gran=0.5, pool=0.5)
    cv.hatch(bm, 80, 2.2, 0.5, ORANGE_DEEP, opacity=0.6, gaps=0)
    cv.outline(bk, 1.0)
    cv.grain(0.12)
    return cv.image()


PROP_BUILDERS = [prop_shophouse, prop_pillar, prop_hawker, prop_noodle, prop_lift, prop_fern, prop_crates, prop_bicycle]


def build_props_atlas() -> Image.Image:
    atlas = Image.new("RGBA", (PW * len(PROP_BUILDERS), PH), (0, 0, 0, 0))
    for col, fn in enumerate(PROP_BUILDERS):
        atlas.paste(fn(), (col * PW, 0))
    return atlas
