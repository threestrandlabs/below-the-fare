"""Graphic-novel bust portraits in ink-and-wash.

Each portrait is a 600x600 transparent texture drawn in a 220x220 design space
(the space the game's PortraitCanvas lays out in). The head is lit by a noir
key light from the upper-left: the right side of every face falls into a
hatched shadow, with an orange neon rim from the left.
"""

from __future__ import annotations

import math

import numpy as np
from PIL import Image

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, blur, catmull, hexcol, mix, smoothstep

SIZE = 600
K = SIZE / 220.0
CHARACTERS = ("ren", "debt_collector", "rival_rider", "suspicious_uncle")
EXPRESSIONS = ("neutral", "tense", "resolved")
SEEDS = {"ren": 11, "debt_collector": 12, "rival_rider": 13, "suspicious_uncle": 14}

SKIN = hexcol("#d2bfa8")
SKIN_SH = hexcol("#7d6656")


def closed_curve(pts, samples=8):
    return catmull(list(pts) + [pts[0], pts[1]], samples)[: -samples]


def mirror(pts, cx=110.0):
    return [(2 * cx - x, y) for x, y in pts]


class Face:
    """Proportions for one character's head (design units)."""

    def __init__(self, cx=110.0, top=52.0, chin=138.0, half_w=31.0, jaw=0.78, cheek=1.0, eye_y=96.0, skin=SKIN):
        self.cx, self.top, self.chin = cx, top, chin
        self.hw, self.jaw, self.cheek = half_w, jaw, cheek
        self.eye_y = eye_y
        self.skin = skin

    def outline(self):
        cx, t, c, hw = self.cx, self.top, self.chin, self.hw
        h = c - t
        right = [
            (cx + hw * 0.55, t + h * 0.02),
            (cx + hw * 0.92, t + h * 0.18),
            (cx + hw * 1.0, t + h * 0.4),
            (cx + hw * 0.98 * self.cheek, t + h * 0.56),
            (cx + hw * 0.9 * self.jaw + hw * 0.08, t + h * 0.76),
            (cx + hw * 0.62 * self.jaw, t + h * 0.92),
            (cx + hw * 0.2, t + h * 1.0),
        ]
        left = mirror(right[::-1], cx)
        return [(cx, t)] + right + [(cx, c + 0.5)] + left


def _shape(cv, pts, color, line=1.0, rough=0.3, gran=0.5, pool=0.5, curve=True, ink=True, opacity=1.0):
    path = closed_curve(pts) if curve else pts
    m = cv.poly_mask(path)
    if opacity >= 1.0:
        cv.paint(m, color)  # opaque underpainting so nothing shows through
    cv.wash(m, color, rough=rough, gran=gran, pool=pool, opacity=opacity, shift=0.2)
    if ink:
        cv.stroke(path + [path[0]], line, taper=(0.02, 0.02), wobble=0.25, pressure=0.35)
    return m, path


def _shift(cv, mask, dx, dy):
    sx = int(round(dx * K * cv.ss))
    sy = int(round(dy * K * cv.ss))
    return np.roll(np.roll(mask, sy, axis=0), sx, axis=1)


def _shadow_side(cv, region, depth, color, hatch=True, spacing=2.4, opacity=0.8, angle=-58, soft=1.2, dy=0.55):
    """Form shadow: the crescent of ``region`` turned away from the upper-left key light.

    ``depth`` (design units) is how far the shadow reaches into the form."""
    lit = _shift(cv, region, -depth, -depth * dy)
    lit = blur(lit, soft * K * cv.ss)
    n = cv.noise(4 * K, 3)
    side = region * smoothstep(0.35, 0.65, 1.0 - lit + (n - 0.5) * 0.35)
    cv.wash(side, color, opacity=opacity, rough=0.8, gran=0.7, pool=0.2, vary=0.3, shift=0)
    if hatch:
        cv.hatch(side, angle, spacing, 0.45, opacity=0.5)
    return side


def _rim_light(cv, region, width=2.2, opacity=0.6):
    """Orange neon catching the left-facing contour."""
    inner = _shift(cv, region, width, 0)
    band = region * (1.0 - inner)
    cv.paint(blur(band, 0.8 * K * cv.ss) * region * opacity, ORANGE_HI)


def _eye(cv, x, y, expr, side, lid=1.0, iris=INK, glasses=False):
    """One eye. ``side`` is -1 (lit, viewer's left) or +1 (shadow side)."""
    w = 7.2
    squint = {"neutral": 0.0, "tense": 1.2, "resolved": 1.0}[expr]
    # Socket shadow
    sock = cv.ellipse_mask(x + side * 0.5, y - 1.5, w + 3, 5.5)
    cv.wash(sock, SKIN_SH, opacity=0.35 + (0.2 if side > 0 else 0), rough=2.0, gran=0.5, pool=0.1, shift=0)
    # Eye white + iris
    top = y - 2.4 + squint * 0.8
    bot = y + 2.0 - squint * 0.3
    white = [(x - w, y), (x - w * 0.4, top), (x + w * 0.5, top + 0.2), (x + w, y - 0.2), (x + w * 0.3, bot), (x - w * 0.5, bot)]
    wm = cv.poly_mask(closed_curve(white, 6))
    cv.wash(wm, hexcol("#e7e0d2") if side < 0 else hexcol("#a69b8f"), rough=0.1, gran=0.2, pool=0.2, shift=0)
    look = 0.8 if expr != "tense" else 1.6
    ir = cv.ellipse_mask(x + look, y - 0.6, 2.7, 2.7) * wm
    cv.paint(ir, iris)
    cv.paint(cv.ellipse_mask(x + look, y - 0.6, 1.2, 1.2) * wm, INK)
    if side < 0:
        cv.paint(cv.ellipse_mask(x + look - 1.1, y - 1.3, 0.7, 0.7), hexcol("#f5efe4"))
    # Upper lid: the strongest mark on the face
    cv.stroke([(x - w - 1, y + 0.6), (x - w * 0.4, top - 0.4), (x + w * 0.5, top - 0.2), (x + w + 1.5, y + 0.6)], 1.9 * lid, taper=(0.3, 0.15))
    # Lid crease and lower lid
    cv.stroke([(x - w * 0.6, top - 2.4), (x + w * 0.3, top - 3.0), (x + w * 0.9, top - 1.6)], 0.6, taper=(0.4, 0.4), opacity=0.7)
    cv.stroke([(x - w * 0.6, bot + 0.4), (x + w * 0.2, bot + 0.8), (x + w * 0.8, bot - 0.2)], 0.55, taper=(0.4, 0.5), opacity=0.6)
    if expr == "resolved":
        # Lower lid lifts: a faint smile in the eyes
        cv.stroke([(x - w * 0.5, bot + 2.2), (x + w * 0.5, bot + 1.8)], 0.5, taper=(0.5, 0.5), opacity=0.45)


def _brow(cv, x, y, expr, side, thick=2.6, color=INK):
    inner = (x - side * 7.5, y)
    outer = (x + side * 9.5, y + 1.0)
    mid = (x + side * 1.0, y - 2.6)
    if expr == "tense":
        inner = (inner[0] + side * 1.5, inner[1] + 3.2)
        mid = (mid[0], mid[1] + 0.6)
    elif expr == "resolved":
        inner = (inner[0], inner[1] - 1.2)
        mid = (mid[0], mid[1] - 0.6)
    cv.stroke([inner, mid, outer], thick, color, taper=(0.15, 0.7) if side < 0 else (0.15, 0.7), pressure=0.3)
    if expr == "tense":
        # Furrow between the brows
        cv.stroke([(110 - 1.5, y + 1), (110 - 0.5, y + 6)], 0.6, opacity=0.6, taper=(0.3, 0.5))
        cv.stroke([(110 + 2, y + 0.5), (110 + 2.5, y + 5)], 0.5, opacity=0.5, taper=(0.3, 0.5))


def _nose(cv, f: Face, length=20.0, width=1.0):
    cx, y0 = f.cx, f.eye_y + 2
    y1 = y0 + length
    # Shadow plane on the right of the nose
    sh = [(cx + 1, y0), (cx + 5 * width, y1 - 2), (cx + 7 * width, y1 + 2), (cx + 1, y1 + 3)]
    cv.wash(cv.poly_mask(sh), SKIN_SH, opacity=0.4, rough=1.5, gran=0.5, pool=0.2, shift=0)
    cv.stroke([(cx + 3.2 * width, y1 - 9), (cx + 4.6 * width, y1 - 4), (cx + 5.5 * width, y1 - 1)], 0.8, taper=(0.6, 0.2), opacity=0.85)
    # Nostrils and tip
    cv.stroke([(cx - 6 * width, y1 - 0.5), (cx - 3.5 * width, y1 + 1.6), (cx - 1, y1 + 1)], 0.9, taper=(0.3, 0.4))
    cv.stroke([(cx + 1, y1 + 1.2), (cx + 4 * width, y1 + 1.8), (cx + 6.5 * width, y1)], 1.1, taper=(0.3, 0.4))
    # Cast shadow under the nose
    cv.wash(cv.ellipse_mask(cx + 3, y1 + 4.5, 7 * width, 2.2), SKIN_SH, opacity=0.5, rough=1.2, gran=0.5, shift=0)


def _mouth(cv, f: Face, expr, width=12.0, lips=1.0, y=None):
    cx = f.cx
    y = y if y is not None else f.eye_y + 31
    if expr == "tense":
        pts = [(cx - width, y + 1.6), (cx - width * 0.3, y - 0.6), (cx + width * 0.4, y - 0.4), (cx + width, y + 2.0)]
    elif expr == "resolved":
        pts = [(cx - width, y - 1.0), (cx - width * 0.3, y + 0.9), (cx + width * 0.4, y + 1.0), (cx + width * 1.05, y - 1.6)]
    else:
        pts = [(cx - width, y + 0.2), (cx - width * 0.3, y + 0.5), (cx + width * 0.4, y + 0.4), (cx + width, y + 0.3)]
    # Lower lip shade and the shadow beneath it
    ll = [(cx - width * 0.7, y + 1.5), (cx + width * 0.7, y + 1.5), (cx + width * 0.5, y + 4.5 * lips), (cx - width * 0.5, y + 4.5 * lips)]
    cv.wash(cv.poly_mask(closed_curve(ll, 6)), mix(f.skin, hexcol("#8a5a4e"), 0.45), opacity=0.6, rough=1.0, shift=0)
    cv.wash(cv.ellipse_mask(cx + 2, y + 7.0 * lips, width * 0.4, 1.4), SKIN_SH, opacity=0.25, rough=1.5, shift=0)
    cv.stroke(pts, 1.3, taper=(0.35, 0.35), pressure=0.4)
    if expr == "resolved":
        cv.stroke([(cx + width * 1.05, y - 1.6), (cx + width * 1.2, y - 3.2)], 0.6, taper=(0.2, 0.7), opacity=0.6)


def _ear(cv, x, y, side, h=16.0):
    pts = [(x, y - h * 0.5), (x + side * 5, y - h * 0.4), (x + side * 6, y), (x + side * 4, y + h * 0.45), (x, y + h * 0.4)]
    m, path = _shape(cv, pts, SKIN if side < 0 else mix(SKIN, SKIN_SH, 0.5), 0.9)
    cv.stroke([(x + side * 1.5, y - h * 0.25), (x + side * 3.5, y - h * 0.1), (x + side * 3, y + h * 0.2)], 0.6, opacity=0.8)
    return m


def _head(cv, f: Face, expr, ears=True, nose=20.0, mouth_w=12.0, lit_rim=True):
    """Neck, ears, face, shading and features. Returns the face mask."""
    # Neck in deep shadow under the jaw
    nb = 147.0
    neck = [(f.cx - 14, f.chin - 18), (f.cx + 14, f.chin - 18), (f.cx + 16, nb - 4), (f.cx + 19, nb), (f.cx - 19, nb), (f.cx - 16, nb - 4)]
    nm = cv.poly_mask(neck)
    cv.paint(nm, mix(f.skin, SKIN_SH, 0.35))
    cv.wash(nm, mix(f.skin, SKIN_SH, 0.35), rough=0.3, gran=0.5, pool=0.3, shift=0)
    cv.stroke([(f.cx - 14, f.chin - 12), (f.cx - 15.5, nb - 6), (f.cx - 19, nb)], 1.1, taper=(0.3, 0.2))
    cv.stroke([(f.cx + 14, f.chin - 12), (f.cx + 15.5, nb - 6), (f.cx + 19, nb)], 1.3, taper=(0.3, 0.2))
    # Sternocleidomastoid hint
    cv.stroke([(f.cx - 8, f.chin + 2), (f.cx - 3, nb - 1)], 0.5, opacity=0.4, taper=(0.4, 0.4))
    cv.wash(cv.poly_mask([(f.cx - 18, f.chin - 6), (f.cx + 18, f.chin - 6), (f.cx + 18, f.chin + 8), (f.cx - 18, f.chin + 14)]) * nm, SKIN_SH, opacity=0.75, rough=2.0, shift=0)
    _shadow_side(cv, nm, 9, SKIN_SH, spacing=2.2)
    if ears:
        _ear(cv, f.cx - f.hw - 1, f.eye_y + 4, -1)
        _ear(cv, f.cx + f.hw + 1, f.eye_y + 4, +1)
    fm, fpath = _shape(cv, f.outline(), f.skin, 1.6, gran=0.45)
    # Form shading: the terminator runs down the right cheek
    _shadow_side(cv, fm, f.hw * 0.5, SKIN_SH, spacing=2.6, opacity=0.6, soft=3.0)
    # Cheekbone and temple planes
    cv.wash(cv.ellipse_mask(f.cx - f.hw * 0.62, f.eye_y + 12, 7, 4) * fm, mix(f.skin, ORANGE, 0.12), opacity=0.25, rough=2.0, shift=0)
    cv.wash(cv.ellipse_mask(f.cx + f.hw * 0.7, f.eye_y + 16, 6, 9) * fm, SKIN_SH, opacity=0.35, rough=2.0, shift=0)
    if lit_rim:
        _rim_light(cv, fm)
    # Features
    _eye(cv, f.cx - 13, f.eye_y, expr, -1)
    _eye(cv, f.cx + 13, f.eye_y, expr, +1)
    _brow(cv, f.cx - 13, f.eye_y - 9, expr, -1)
    _brow(cv, f.cx + 13, f.eye_y - 9, expr, +1)
    _nose(cv, f, nose)
    _mouth(cv, f, expr, mouth_w)
    # Chin & jaw form lines
    cv.stroke([(f.cx - 5, f.chin - 6), (f.cx, f.chin - 4.5), (f.cx + 6, f.chin - 6.5)], 0.6, opacity=0.5, taper=(0.4, 0.4))
    # Re-ink the face contour so it stays crisp over shading
    cv.stroke(fpath + [fpath[0]], 1.4, taper=(0.02, 0.02), wobble=0.2, pressure=0.4)
    return fm


def _shoulders(cv, color, collar=None, neck_open=14):
    """Trapezius slope into rounded shoulders; extends past the frame bottom."""
    sh = [(110, 144), (128, 145), (150, 152), (174, 162), (190, 178), (198, 204), (202, 245), (18, 245), (22, 204), (30, 178), (46, 162), (70, 152), (92, 145)]
    path = closed_curve(sh, 8)
    m = cv.poly_mask(path)
    cv.paint(m, color)
    cv.wash(m, color, rough=0.3, gran=0.6, pool=0.5, shift=0.2)
    _shadow_side(cv, m, 26, mix(color, INK, 0.6), spacing=2.4, opacity=0.85, soft=4.0, dy=0.0)
    _rim_light(cv, m, 2.6, 0.45)
    cv.stroke(path[: len(path) * 6 // 13], 1.8, taper=(0.02, 0.1), wobble=0.3, pressure=0.35)
    cv.stroke(path[len(path) * 7 // 13 :] + [path[0]], 1.8, taper=(0.1, 0.02), wobble=0.3, pressure=0.35)
    # Fabric folds at the armpits
    cv.stroke([(44, 196), (52, 214), (50, 224)], 0.9, opacity=0.7, taper=(0.4, 0.5))
    cv.stroke([(176, 196), (168, 214), (170, 224)], 0.9, opacity=0.8, taper=(0.4, 0.5))
    return m


def _sweat(cv, x, y):
    d = [(x, y), (x + 2.4, y + 6), (x, y + 8.5), (x - 2.4, y + 6)]
    cv.wash(cv.poly_mask(closed_curve(d, 6)), hexcol("#cfe0f0"), rough=0.2, shift=0)
    cv.stroke(closed_curve(d, 6) + [d[0]], 0.6, taper=(0, 0))


# --------------------------------------------------------------------------- characters


def _ren(cv, expr):
    f = Face(half_w=29, top=64, chin=136, eye_y=100, jaw=0.82)
    _shoulders(cv, hexcol("#3b3947"))
    # High jacket collar + orange cross-body strap
    _shape(cv, [(88, 146), (132, 146), (138, 168), (82, 168)], hexcol("#2c2a35"), 1.2, curve=False)
    _shape(cv, [(54, 158), (76, 152), (132, 222), (104, 222)], ORANGE, 1.3, curve=False)
    cv.hatch(cv.poly_mask([(54, 158), (76, 152), (132, 222), (104, 222)]), -40, 2.2, 0.4, ORANGE_DEEP, opacity=0.45)
    cv.stroke([(110, 168), (111, 222)], 0.9, opacity=0.8)  # zip
    _head(cv, f, expr, ears=False)
    # Open-face helmet shell around the head
    shell_out = [(110, 34), (145, 46), (155, 78), (150, 112), (140, 120), (137, 100), (131, 74), (110, 64), (89, 74), (83, 100), (80, 120), (70, 112), (65, 78), (75, 46)]
    sm, spath = _shape(cv, shell_out, hexcol("#dfd9cc"), 1.9, gran=0.4)
    _shadow_side(cv, sm, 12, hexcol("#7b766d"), spacing=2.4, opacity=0.75, soft=2.5)
    _rim_light(cv, sm)
    # Specular highlight on the dome
    cv.stroke([(84, 56), (96, 44), (110, 40)], 3.0, hexcol("#fbf8f1"), taper=(0.4, 0.6), dry=0.3, opacity=0.9)
    # Orange centre stripe
    _shape(cv, [(104, 36), (116, 36), (117, 60), (103, 60)], ORANGE, 1.0, curve=False)
    # Visor flipped up across the brow
    visor = [(78, 72), (142, 72), (139, 84), (81, 84)]
    vm, _ = _shape(cv, visor, hexcol("#1f1e28"), 1.4, curve=False)
    cv.stroke([(86, 76), (108, 75)], 2.0, hexcol("#8c9bb8"), dry=0.3, opacity=0.8)
    # Chin strap
    cv.stroke([(80, 118), (90, 134), (110, 140)], 1.8, hexcol("#2b2a33"), taper=(0, 0.5))
    if expr == "tense":
        _sweat(cv, 136, 92)


def _collector(cv, expr):
    f = Face(half_w=28, top=56, chin=140, eye_y=98, jaw=0.7, cheek=0.95)
    _shoulders(cv, hexcol("#2d2b37"))
    # Shirt collar V and orange tie
    _shape(cv, [(92, 146), (128, 146), (110, 196)], PAPER, 1.2, curve=False)
    _shape(cv, [(105, 152), (115, 152), (117, 206), (110, 214), (103, 206)], ORANGE, 1.1, curve=False)
    cv.stroke([(106, 152), (110, 162), (114, 152)], 0.8)
    # Lapels
    _shape(cv, [(80, 150), (92, 146), (108, 200), (96, 222), (70, 222)], hexcol("#25232e"), 1.3, curve=False)
    _shape(cv, [(140, 150), (128, 146), (112, 200), (124, 222), (150, 222)], hexcol("#1d1b24"), 1.3, curve=False)
    _head(cv, f, expr, nose=21, mouth_w=10.5)
    # Slicked, side-parted hair: mass + individual brush strokes
    hair = [(80, 90), (78, 64), (92, 46), (114, 40), (136, 46), (143, 66), (141, 88), (134, 72), (114, 66), (96, 70), (88, 80)]
    hm, _ = _shape(cv, hair, hexcol("#17151b"), 1.4, gran=0.3)
    for i in range(16):
        x0 = 86 + i * 3.4
        cv.stroke([(x0, 66 + abs(i - 6) * 0.6), (x0 + 8, 50 + abs(i - 8) * 0.4), (x0 + 16, 52)], 0.7, hexcol("#6f6c7c"), taper=(0.3, 0.7), opacity=0.55, clip=hm)
    # Rectangular wire glasses
    for gx in (97, 123):
        frame = [(gx - 11, f.eye_y - 6), (gx + 11, f.eye_y - 6), (gx + 10, f.eye_y + 6), (gx - 10, f.eye_y + 6)]
        cv.wash(cv.poly_mask(frame), hexcol("#c9d2dc"), opacity=0.18, rough=0.2, shift=0)
        cv.stroke(frame + [frame[0]], 1.1, taper=(0, 0), wobble=0.1, smooth=False)
        cv.stroke([(gx - 8, f.eye_y - 4), (gx - 3, f.eye_y - 5)], 1.0, hexcol("#f4f1ea"), opacity=0.7)
    cv.line((108, f.eye_y - 3), (112, f.eye_y - 3), 1.0, overshoot=0)
    cv.line((134, f.eye_y - 4), (140, f.eye_y - 2), 1.0, overshoot=0)
    # Nasolabial folds: older, harder face
    cv.stroke([(98, f.eye_y + 18), (94, f.eye_y + 28), (96, f.eye_y + 34)], 0.6, opacity=0.55, taper=(0.4, 0.6))
    cv.stroke([(122, f.eye_y + 18), (127, f.eye_y + 28), (125, f.eye_y + 34)], 0.6, opacity=0.6, taper=(0.4, 0.6))
    if expr == "tense":
        _sweat(cv, 84, 84)


def _rider(cv, expr):
    f = Face(half_w=28, top=66, chin=138, eye_y=102, jaw=0.75)
    _shoulders(cv, hexcol("#33313f"))
    cv.stroke([(150, 160), (176, 222)], 6.0, ORANGE, taper=(0.05, 0.05), opacity=0.9)
    _head(cv, f, expr, ears=False, nose=19, mouth_w=11)
    # Orange scarf wrapped high around the neck
    scarf = [(74, 134), (146, 134), (152, 156), (140, 166), (80, 166), (68, 156)]
    scm, _ = _shape(cv, scarf, ORANGE, 1.6, gran=0.6)
    for k in range(4):
        cv.stroke([(78 + k * 6, 140 + k * 6), (142 - k * 2, 138 + k * 7)], 0.9, ORANGE_DEEP, opacity=0.7, taper=(0.3, 0.3))
    _shadow_side(cv, scm, 10, ORANGE_DEEP, hatch=False, opacity=0.6)
    # Dark full helmet around the face opening
    shell = [(110, 30), (148, 42), (159, 80), (156, 122), (144, 134), (138, 106), (132, 80), (110, 72), (88, 80), (82, 106), (76, 134), (64, 122), (61, 80), (72, 42)]
    sm, _ = _shape(cv, shell, hexcol("#3f3d4c"), 2.0, gran=0.5)
    _shadow_side(cv, sm, 14, hexcol("#17161d"), spacing=2.2, opacity=0.9, soft=2.5)
    _rim_light(cv, sm, 2.6, 0.7)
    cv.stroke([(78, 58), (92, 44), (106, 40)], 3.2, hexcol("#a6a4b5"), taper=(0.4, 0.6), dry=0.35, opacity=0.8)
    # Goggles pushed up on the brow
    for gx in (94, 126):
        g = [(gx - 13, 68), (gx + 13, 68), (gx + 12, 84), (gx - 12, 84)]
        _shape(cv, g, ORANGE_HI, 1.4)
        cv.stroke([(gx - 7, 72), (gx + 2, 71)], 1.6, hexcol("#fff1d2"), opacity=0.9)
    cv.stroke([(80, 76), (140, 76)], 2.4, hexcol("#26242e"), taper=(0, 0))
    # Scar through the left brow
    cv.stroke([(93, 86), (99, 100)], 0.9, hexcol("#8a4b3c"), taper=(0.3, 0.3))
    if expr == "tense":
        _sweat(cv, 136, 96)


def _uncle(cv, expr):
    f = Face(half_w=33, top=56, chin=140, eye_y=100, jaw=0.95, cheek=1.05, skin=hexcol("#c9b49b"))
    # Bare shoulders under a white singlet
    _shoulders(cv, f.skin)
    singlet = [(76, 150), (88, 147), (96, 166), (110, 170), (124, 166), (132, 147), (144, 150), (150, 222), (70, 222)]
    stm, _ = _shape(cv, singlet, hexcol("#dcd5c7"), 1.3, curve=False)
    _shadow_side(cv, stm, 18, hexcol("#8c857a"), spacing=2.6, opacity=0.7, soft=3.0, dy=0.0)
    # Ribbed knit and a sweat stain
    for k in range(9):
        x = 84 + k * 7
        cv.stroke([(x, 176), (x + 1, 222)], 0.4, opacity=0.35, taper=(0.3, 0.1), clip=stm)
    cv.wash(cv.ellipse_mask(110, 200, 16, 12) * stm, hexcol("#bdb19c"), opacity=0.45, rough=6.0, pool=0.1, bloom=0.4)
    # Hawker towel over the left shoulder
    towel = [(40, 162), (70, 146), (86, 152), (80, 222), (52, 222)]
    tm, _ = _shape(cv, towel, ORANGE_HI, 1.4, curve=False)
    cv.hatch(tm, 0, 3.0, 0.5, ORANGE_DEEP, opacity=0.55, gaps=0.02)
    _head(cv, f, expr, nose=22, mouth_w=13)
    # Receding grey hair: close-cropped sides, a few fine strokes on the crown
    for side in (-1, 1):
        patch = [(110 + side * 22, 62), (110 + side * 33, 74), (110 + side * 34, 96), (110 + side * 30, 98), (110 + side * 27, 76), (110 + side * 18, 66)]
        pm = cv.poly_mask(closed_curve(patch, 6))
        cv.wash(pm, hexcol("#8d8a84"), opacity=0.85, rough=1.0, gran=0.9, pool=0.3, shift=0)
        cv.hatch(pm, 75 * side, 1.4, 0.35, hexcol("#3e3c39"), opacity=0.6)
    for i in range(7):
        x = 98 + i * 4
        cv.stroke([(x, 60), (x + 3, 56.5)], 0.5, hexcol("#6e6b66"), opacity=0.6, taper=(0.2, 0.7))
    # Forehead wrinkles, bags under the eyes, jowls
    for k in range(3):
        cv.stroke([(96 - k, 70 + k * 4), (110, 69 + k * 4), (124 + k, 70 + k * 4)], 0.55, opacity=0.5, taper=(0.4, 0.4))
    for ex in (97, 123):
        cv.stroke([(ex - 6, f.eye_y + 6), (ex, f.eye_y + 8), (ex + 6, f.eye_y + 6)], 0.5, opacity=0.55, taper=(0.4, 0.4))
    cv.stroke([(90, f.eye_y + 22), (88, f.eye_y + 34), (92, f.eye_y + 40)], 0.7, opacity=0.6, taper=(0.4, 0.6))
    cv.stroke([(130, f.eye_y + 22), (132, f.eye_y + 34), (128, f.eye_y + 40)], 0.7, opacity=0.6, taper=(0.4, 0.6))
    # Stubble stipple
    cv.splatter(110, f.eye_y + 36, 10, 260, 0.12, 0.28, opacity=0.5)
    # Toothpick
    cv.stroke([(118, f.eye_y + 31), (132, f.eye_y + 27)], 0.9, hexcol("#c9a979"), taper=(0, 0.3))
    if expr == "tense":
        _sweat(cv, 140, 86)


DRAW = {"ren": _ren, "debt_collector": _collector, "rival_rider": _rider, "suspicious_uncle": _uncle}


def build_portrait(char: str, expr: str) -> Image.Image:
    cv = Canvas(SIZE, SIZE, seed=SEEDS[char] * 10 + EXPRESSIONS.index(expr), ss=2)
    with cv.xf(K, 0, 0):
        # Spotlight halo behind the head
        halo = cv.ellipse_mask(110, 92, 74, 74)
        cv.paint(blur(halo, 26 * cv.ss * K) * 0.22, ORANGE)
        DRAW[char](cv, expr)
    cv.grain(0.1)
    return cv.image()


def build_backdrop() -> Image.Image:
    """Dark rain-streaked panel background (stretched to cover)."""
    w, h = 960, 540
    cv = Canvas(w, h, seed=5, bg=hexcol("#1d1b24"), bg_alpha=1.0, ss=2)
    full = cv.poly_mask([(0, 0), (w, 0), (w, h), (0, h)])
    cv.wash(full, hexcol("#26232e"), opacity=0.7, rough=0, gran=0.8, pool=0, vary=0.5, shift=0)
    # Blurred city lights behind the rain
    rng = cv.rng
    for _ in range(26):
        x, y = rng.uniform(0, w), rng.uniform(h * 0.2, h * 0.9)
        r = rng.uniform(10, 34)
        col = ORANGE if rng.random() < 0.35 else hexcol("#5a6488")
        cv.paint(blur(cv.ellipse_mask(x, y, r, r), r * cv.ss * 0.8) * rng.uniform(0.15, 0.35), col)
    # Diagonal rain in dry pen strokes
    for _ in range(220):
        x, y = rng.uniform(-60, w), rng.uniform(-40, h)
        ln = rng.uniform(30, 110)
        cv.stroke([(x, y), (x - ln * 0.3, y + ln)], rng.uniform(0.6, 1.6), hexcol("#8d93ad"), taper=(0.3, 0.5), dry=0.3, opacity=rng.uniform(0.15, 0.4))
    yy, xx = np.mgrid[0 : cv.H, 0 : cv.W].astype(np.float32)
    dx, dy = (xx / cv.W - 0.5) * 1.5, (yy / cv.H - 0.5) * 1.5
    cv.multiply(smoothstep(0.3, 1.1, np.sqrt(dx * dx + dy * dy)) * 0.8, hexcol("#09080c"))
    cv.grain(0.12)
    return cv.image()
