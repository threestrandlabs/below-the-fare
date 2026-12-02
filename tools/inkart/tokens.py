"""Map tokens: small inked full-figure characters, 96x128, feet near (48, 112)."""

from __future__ import annotations

import math

from PIL import Image

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, hexcol, mix
from iso import ink_box

W, H = 96, 128
CX = 48
SKIN = hexcol("#cdbba5")
SKIN_SH = hexcol("#9b836d")


def _shape(cv, pts, color, line=1.2, shade=None, hatch=False, smooth=False, gran=0.5):
    """Wash a body part, shade its right side, and ink its outline."""
    m = cv.poly_mask(pts)
    cv.wash(m, color, rough=0.25, gran=gran, pool=0.5, shift=0.25)
    if shade is not None:
        xs = [p[0] for p in pts]
        mid = (min(xs) + max(xs)) / 2 + (max(xs) - min(xs)) * shade
        side = cv.poly_mask([(mid, 0), (W, 0), (W, H), (mid, H)]) * m
        cv.wash(side, mix(color, INK, 0.45), opacity=0.7, rough=1.2, gran=gran, pool=0.2, shift=0)
        if hatch:
            cv.hatch(side, -60, 1.8, 0.4, opacity=0.5)
    if smooth:
        cv.stroke(list(pts) + [pts[0]], line, taper=(0.02, 0.02), wobble=0.12)
    else:
        cv.outline(pts, line, heavy_side=(0.7, 0.7))
    return m


def _ellipse_pts(cx, cy, rx, ry, n=18, a0=0.0, a1=math.tau):
    return [(cx + math.cos(a0 + (a1 - a0) * i / n) * rx, cy + math.sin(a0 + (a1 - a0) * i / n) * ry) for i in range(n + 1)]


HK = 0.74  # head scale relative to the original chibi proportions
NECK = (49.0, 43.0)


def hd(pts):
    """Scale head-space points around the neck for more natural proportions."""
    return [(NECK[0] + (x - NECK[0]) * HK, NECK[1] + (y - NECK[1]) * HK) for x, y in pts]


def hp(x, y):
    return hd([(x, y)])[0]


def _base(cv):
    cv.shadow(cv.ellipse_mask(CX + 3, 112, 21, 6.5), 0.6, 2.0)


def _legs(cv, trouser, boot, stance=0.0):
    # Back (right) leg first, then front leg.
    _shape(cv, [(49, 78), (58, 78), (60 + stance, 106), (51 + stance, 107)], mix(trouser, INK, 0.3), 1.0)
    _shape(cv, [(37, 78), (48, 78), (46, 108), (36, 108)], trouser, 1.0, shade=0.2)
    _shape(cv, [(50 + stance, 104), (60 + stance, 103), (64 + stance, 109), (50 + stance, 110)], boot, 1.0)
    _shape(cv, [(35, 105), (46, 105), (47, 112), (31, 112)], boot, 1.1)
    cv.stroke([(32, 111.6), (46.5, 111.6)], 0.8, hexcol("#bdb7aa"), opacity=0.8, taper=(0.1, 0.1))
    # Trouser folds
    cv.stroke([(41, 86), (43, 92), (41, 98)], 0.6, opacity=0.7)
    cv.stroke([(54, 90), (55, 96)], 0.5, opacity=0.6)


def _arm(cv, pts, color, hand_at, glove=None):
    _shape(cv, pts, color, 1.0, shade=0.1)
    hx, hy = hand_at
    hand = _ellipse_pts(hx, hy, 3.4, 3.8, 10)
    _shape(cv, hand, glove if glove is not None else SKIN, 0.9, smooth=True)


def _face(cv, cx, cy, look=1.0, brow=0.0, glasses=False, stubble=False):
    # Eyes as short brush marks, nose & mouth (drawn in head space).
    cx, cy = hp(cx, cy)
    k = HK
    _face_raw(cv, cx, cy, k, look, brow, glasses, stubble)


def _face_raw(cv, cx, cy, k, look, brow, glasses, stubble):
    class _K:
        def __init__(self, cv):
            self.cv = cv

        def stroke(self, pts, w, *a, **kw):
            pts = [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in pts]
            self.cv.stroke(pts, w * (0.6 + 0.4 * k), *a, **kw)

        def line(self, p0, p1, w, *a, **kw):
            p0 = (cx + (p0[0] - cx) * k, cy + (p0[1] - cy) * k)
            p1 = (cx + (p1[0] - cx) * k, cy + (p1[1] - cy) * k)
            self.cv.line(p0, p1, w, *a, **kw)

        def splatter(self, x, y, spread, n, *a, **kw):
            self.cv.splatter(cx + (x - cx) * k, cy + (y - cy) * k, spread * k, n, *a, **kw)

    real = cv
    cv = _K(real)
    cv.stroke([(cx - 6, cy - 1 + brow * 0.3), (cx - 2.5, cy - 1.4)], 1.1, taper=(0.2, 0.2), wobble=0.05)
    cv.stroke([(cx + 2.5, cy - 1.4), (cx + 6, cy - 1 + brow * 0.3)], 1.1, taper=(0.2, 0.2), wobble=0.05)
    cv.stroke([(cx - 6.5, cy - 4 - brow), (cx - 2, cy - 4.6 + brow)], 0.9, taper=(0.1, 0.4))
    cv.stroke([(cx + 2, cy - 4.6 + brow), (cx + 6.5, cy - 4 - brow)], 0.9, taper=(0.4, 0.1))
    cv.stroke([(cx + 0.5 * look, cy + 0.5), (cx + 1.5 * look, cy + 4), (cx, cy + 4.6)], 0.7, taper=(0.1, 0.3))
    cv.stroke([(cx - 3, cy + 7.6), (cx + 3.5, cy + 7.2)], 0.9, taper=(0.3, 0.3))
    if glasses:
        for gx in (cx - 4.3, cx + 4.3):
            cv.stroke(_ellipse_pts(gx, cy - 1.2, 3.4, 2.6, 12), 0.6, taper=(0, 0), wobble=0.05)
        cv.line((cx - 1, cy - 1.4), (cx + 1, cy - 1.4), 0.5, overshoot=0)
    if stubble:
        cv.splatter(cx, cy + 8, 3.0, 40, 0.15, 0.35, opacity=0.5)


def build_ren() -> Image.Image:
    cv = Canvas(W, H, seed=31)
    draw_ren(cv)
    cv.grain(0.1)
    return cv.image()


def draw_ren(cv: Canvas, shadow: bool = True) -> None:
    """Draw Ren in token space (96x128, feet near (48, 112)); use ``cv.xf`` to place."""
    if shadow:
        _base(cv)
    # Delivery box on the back, peeking out to the left.
    ink_box(cv, 31, 70, 13, 6.5, 26, ORANGE, line=1.2, shadow=False, top_tone=ORANGE_HI)
    cv.stroke([(22, 52), (34, 56)], 0.9, PAPER, opacity=0.8)
    _legs(cv, hexcol("#2a2c38"), hexcol("#18171d"), 1.5)
    jacket = hexcol("#3a3846")
    _arm(cv, [(56, 46), (63, 49), (68, 71), (63, 72)], mix(jacket, INK, 0.25), (66, 74), hexcol("#1b1a20"))
    _shape(cv, [(34, 50), (40, 45), (57, 45), (63, 50), (62, 81), (35, 81)], jacket, 1.4, shade=0.15, hatch=True)
    # Zip, pocket, reflective stripe
    cv.stroke([(48.5, 47), (49, 80)], 0.6, opacity=0.8)
    cv.stroke([(36, 70), (62, 70)], 1.4, hexcol("#a7a6b0"), dry=0.4, opacity=0.7, taper=(0.05, 0.05))
    # Cross-body strap
    _shape(cv, [(39, 45), (44, 45), (60, 78), (55, 80)], ORANGE, 0.9)
    _arm(cv, [(33, 49), (40, 46), (37, 73), (31, 72)], jacket, (33, 75), hexcol("#1b1a20"))
    # Collar & neck
    _shape(cv, [(42, 41), (55, 41), (56, 47), (41, 47)], hexcol("#26242e"), 1.0)
    # Open-face helmet
    shell = hd(_ellipse_pts(CX + 1, 27, 14, 15, 24))
    _shape(cv, shell, hexcol("#dcd6c9"), 1.5, shade=0.25, smooth=True)
    _shape(cv, hd([(46, 12.5), (52, 12.5), (52, 26), (46, 26)]), ORANGE, 0.8)
    # Face opening
    face = hd([(38, 26), (59, 26), (58, 37), (49, 42), (39, 37)])
    _shape(cv, face, SKIN, 1.0, shade=0.3)
    # Tinted visor flipped up on the brow
    visor = hd([(36, 21), (61, 21), (60, 27), (37, 27)])
    _shape(cv, visor, hexcol("#1f1e28"), 1.0)
    cv.stroke(hd([(40, 23), (48, 23)]), 0.9, hexcol("#7f8fb0"), opacity=0.8)
    _face(cv, 49, 31.5, 1.0, 0.4)


def build_opponent(kind: str) -> Image.Image:
    cv = Canvas(W, H, seed={"debt_collector": 41, "rival_rider": 42, "suspicious_uncle": 43}[kind])
    _base(cv)
    if kind == "debt_collector":
        _legs(cv, hexcol("#22212a"), hexcol("#121116"), 0.0)
        coat = hexcol("#302e3a")
        _arm(cv, [(56, 45), (64, 49), (66, 74), (60, 75)], mix(coat, INK, 0.25), (62, 77))
        # Long trench coat
        _shape(cv, [(33, 49), (40, 44), (57, 44), (64, 49), (67, 96), (30, 96)], coat, 1.5, shade=0.15, hatch=True)
        cv.stroke([(48, 50), (47, 96)], 0.8, opacity=0.9)
        cv.stroke([(38, 72), (44, 72)], 0.7, opacity=0.8)
        # Shirt V + orange tie
        _shape(cv, [(43, 44), (54, 44), (48.5, 60)], PAPER, 0.8)
        _shape(cv, [(47.5, 46), (50, 46), (50.5, 58), (48.5, 61), (47, 58)], ORANGE, 0.7)
        # Clipboard held at the hip
        _shape(cv, [(24, 62), (36, 60), (38, 78), (26, 80)], hexcol("#8b7f70"), 1.0)
        _shape(cv, [(26, 64), (35, 62.5), (36.5, 76), (27.5, 77.5)], PAPER, 0.6)
        cv.stroke([(28, 67), (34, 66)], 0.5)
        cv.stroke([(28, 70), (33, 69)], 0.5)
        _arm(cv, [(33, 49), (40, 45), (36, 68), (30, 67)], coat, (31, 70))
        # Head: slicked hair, glasses
        _shape(cv, hd(_ellipse_pts(CX + 1, 29, 11, 13, 22)), SKIN, 1.3, shade=0.3, smooth=True)
        _shape(cv, hd([(37, 26), (38, 18), (46, 14), (57, 16), (61, 24), (57, 21), (45, 21)]), hexcol("#16141a"), 1.0)
        cv.stroke(hd([(44, 17), (55, 19)]), 0.6, hexcol("#6a6878"), opacity=0.7)
        _face(cv, 49, 30, 1.0, 0.8, glasses=True)
    elif kind == "rival_rider":
        _legs(cv, hexcol("#25262f"), hexcol("#121116"), 2.0)
        jacket = hexcol("#353341")
        _arm(cv, [(56, 45), (63, 49), (69, 66), (63, 69)], mix(jacket, INK, 0.25), (66, 70), hexcol("#18171d"))
        _shape(cv, [(34, 49), (40, 44), (57, 44), (63, 49), (63, 80), (34, 80)], jacket, 1.4, shade=0.15, hatch=True)
        # Racing stripe down the sleeve and chest
        cv.stroke([(57, 47), (65, 66)], 2.0, ORANGE, taper=(0.05, 0.05), opacity=0.9)
        # Arms crossed: left forearm across chest
        _shape(cv, [(31, 47), (39, 47), (58, 62), (55, 67), (32, 60)], jacket, 1.1, shade=0.1)
        # Orange scarf
        _shape(cv, [(38, 40), (59, 40), (60, 47), (37, 48)], ORANGE, 1.0, shade=0.3)
        cv.stroke([(41, 47), (39, 56)], 2.4, ORANGE_DEEP, taper=(0.1, 0.6))
        # Dark full helmet with goggles
        _shape(cv, hd(_ellipse_pts(CX + 1, 26, 14, 15, 24)), hexcol("#3e3c4b"), 1.6, shade=0.2, hatch=True, smooth=True)
        cv.stroke(hd([(41, 16), (47, 13)]), 1.4, hexcol("#9a98a8"), opacity=0.7)
        face = hd([(39, 27), (59, 27), (57, 37), (49, 41), (40, 37)])
        _shape(cv, face, mix(SKIN, INK, 0.1), 1.0, shade=0.3)
        gog = hd([(37, 20), (61, 20), (60, 26), (38, 26)])
        _shape(cv, gog, ORANGE_HI, 1.1)
        cv.stroke(hd([(41, 22), (47, 22)]), 1.0, hexcol("#fff1d2"), opacity=0.9)
        _face(cv, 49, 31, -1.0, -0.8)
    else:
        _legs(cv, hexcol("#5a5650"), hexcol("#2a2622"), 0.0)
        cv.stroke([(32, 111), (46, 111)], 1.2, ORANGE, opacity=0.9)  # slipper straps
        singlet = hexcol("#d7d1c4")
        _arm(cv, [(56, 47), (64, 48), (67, 72), (60, 73)], SKIN, (63, 76))
        # Belly + singlet
        _shape(cv, [(35, 46), (61, 46), (66, 66), (62, 82), (34, 82), (31, 66)], singlet, 1.4, shade=0.2)
        cv.stroke([(42, 47), (45, 53), (52, 53), (55, 47)], 0.8)
        # Apron
        _shape(cv, [(36, 64), (62, 64), (63, 90), (35, 90)], hexcol("#7c786f"), 1.1, shade=0.2)
        # Towel over the shoulder
        _shape(cv, [(32, 44), (41, 43), (40, 66), (33, 67)], ORANGE_HI, 1.0, shade=0.2)
        cv.hatch(cv.poly_mask([(32, 44), (41, 43), (40, 66), (33, 67)]), 0, 1.6, 0.4, ORANGE_DEEP, 0.6, gaps=0)
        _arm(cv, [(29, 50), (35, 50), (33, 72), (27, 71)], SKIN, (30, 74))
        # Round head, receding grey hair
        _shape(cv, hd(_ellipse_pts(CX + 1, 30, 12.5, 13, 22)), SKIN, 1.3, shade=0.3, smooth=True)
        _shape(cv, hd([(37, 27), (38, 20), (44, 18), (40, 26)]), hexcol("#9c9890"), 0.8)
        _shape(cv, hd([(60, 27), (59, 20), (54, 18), (58, 26)]), hexcol("#9c9890"), 0.8)
        _face(cv, 49, 31, 1.0, -0.4, stubble=True)
        # Toothpick
        cv.stroke(hd([(53, 38.5), (59, 37)]), 0.6, hexcol("#c9a979"))
    cv.grain(0.1)
    return cv.image()
