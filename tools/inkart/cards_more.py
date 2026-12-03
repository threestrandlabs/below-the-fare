"""Vignettes for the expanded card set: 12 earnable player cards and 12 opponent
cards (four per opponent). Same 244x168 ink-wash night scenes as cards.py."""

from __future__ import annotations

import math

import numpy as np

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, blur, hexcol, mix
from cards import AH, AW, CRIMSON, CRIMSON_HI, HELMET, SKIN, SSF, _figure, _ground, _helmet, _night, _rain, _rect

RED = hexcol("#c8382e")
GREEN_BIN = hexcol("#2f5e3a")
STEEL = hexcol("#9aa1ad")
WATER = hexcol("#9fb6d6")
COAT = hexcol("#2b2632")


# --------------------------------------------------------------------------- helpers


def _ring(cx, cy, rx, ry, n=16):
    return [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in np.linspace(0, math.tau, n + 1)[:-1]]


def _burst(cv: Canvas, cx, cy, r, col=ORANGE_HI, spikes=16) -> None:
    pts = []
    for i in range(spikes * 2):
        a = math.pi * i / spikes
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    cv.wash(cv.poly_mask(pts), col, opacity=0.9, rough=0.5, shift=0)
    cv.outline(pts, 1.5, INK)


def _speed(cv: Canvas, x0, x1, y0, n=5, gap=12, col=ORANGE_HI, opacity=0.45) -> None:
    for i in range(n):
        y = y0 + i * gap
        cv.stroke([(x0, y), (x1, y + 1)], 1.6, col, opacity=opacity, taper=(0.8, 0.05))


def _blob(cv: Canvas, pts, col, opacity=1.0, outline=1.6) -> None:
    m = cv.poly_mask(pts)
    cv.wash(m, col, opacity=opacity, rough=0.4, vary=0.2, shift=0)
    if outline:
        cv.outline(pts, outline, INK)


def _scooter(cv: Canvas, x, y, s=1.0, tilt=0.0, col=hexcol("#3a3442"), rider=True) -> None:
    """Side-view scooter facing right; (x, y) is the rear wheel's ground point."""
    def rot(px, py):
        dx, dy = px - x, py - y
        c, si = math.cos(tilt), math.sin(tilt)
        return (x + dx * c - dy * si, y + dx * si + dy * c)

    def P(pts):
        return [rot(x + px * s, y + py * s) for px, py in pts]

    for wx in (0, 74):
        c = rot(x + wx * s, y - 12 * s)
        cv.wash(cv.ellipse_mask(c[0], c[1], 13 * s, 13 * s), INK, opacity=1.0, rough=0.3, shift=0)
        cv.wash(cv.ellipse_mask(c[0], c[1], 5 * s, 5 * s), STEEL, opacity=0.9, rough=0.3, shift=0)
    body = P([(-8, -18), (20, -30), (48, -26), (58, -18), (66, -40), (74, -44), (80, -16), (60, -10), (-6, -10)])
    _blob(cv, body, col)
    cv.stroke(P([(66, -40), (62, -62), (54, -66)]), 3.2 * s, INK)
    cv.wash(cv.ellipse_mask(*rot(x + 80 * s, y - 30 * s), 4 * s, 3 * s), hexcol("#fff0c8"), opacity=1.0, rough=0.2, shift=0)
    if rider:
        hx, hy = rot(x + 34 * s, y - 72 * s)
        cv.stroke([rot(x + 30 * s, y - 60 * s), rot(x + 24 * s, y - 34 * s)], 15 * s, COAT, taper=(0.1, 0.2))
        cv.stroke([rot(x + 32 * s, y - 56 * s), rot(x + 52 * s, y - 60 * s)], 6 * s, COAT, taper=(0.1, 0.3))
        cv.stroke([rot(x + 24 * s, y - 34 * s), rot(x + 44 * s, y - 26 * s), rot(x + 46 * s, y - 14 * s)],
                  6.5 * s, COAT, taper=(0.1, 0.3))
        cv.wash(cv.ellipse_mask(hx, hy, 10 * s, 10 * s), hexcol("#4a4552"), opacity=1.0, rough=0.3, shift=0)
        cv.stroke([(hx - 2 * s, hy - 2 * s), (hx + 9 * s, hy)], 3 * s, CRIMSON_HI, opacity=0.9)


def _hand(cv: Canvas, pts, sleeve=COAT, skin=SKIN, w=12) -> None:
    """Arm stroke ending in a round hand at the last point."""
    cv.stroke(pts, w, sleeve, taper=(0.0, 0.2))
    ex, ey = pts[-1]
    cv.wash(cv.ellipse_mask(ex, ey, w * 0.75, w * 0.7), skin, opacity=1.0, rough=0.3, shift=0)
    cv.outline(_ring(ex, ey, w * 0.75, w * 0.7, 12), 1.3)


def _enemy_night(cv: Canvas, glow=(0.5, 0.4)) -> None:
    _night(cv, glow=glow, glow_col=CRIMSON)


def _done(cv: Canvas):
    cv.grain(0.1)
    return cv.image()


# --------------------------------------------------------------------------- player cards


def art_shoulder_check():
    cv = Canvas(AW, AH, seed=311, ss=SSF)
    _night(cv, glow=(0.7, 0.4))
    _rain(cv)
    _ground(cv, 146)
    _speed(cv, 20, 90, 50, 6, 13)
    _figure(cv, 120, 46, "lean", 1.0)
    cv.stroke([(128, 64), (150, 60), (160, 70)], 16, INK, taper=(0.1, 0.3))
    _burst(cv, 176, 66, 30)
    cv.splatter(184, 66, 30, 60, 0.4, 2.0)
    return _done(cv)


def art_kickstand_kick():
    cv = Canvas(AW, AH, seed=312, ss=SSF)
    _night(cv, glow=(0.55, 0.45))
    _rain(cv)
    _ground(cv, 146)
    # Ren on the right, planted leg and a big side kick to the left.
    hx, hy = 176, 40
    hip = (170, 92)
    cv.stroke([(hx, hy + 12), (174, 66), hip], 17, INK, taper=(0.1, 0.2))
    cv.stroke([hip, (180, 120), (186, 146)], 8, INK, taper=(0.05, 0.4))
    cv.stroke([hip, (130, 90), (92, 86)], 9, INK, taper=(0.05, 0.1))
    _blob(cv, [(76, 78), (96, 80), (98, 94), (74, 94)], INK, outline=0)
    cv.stroke([(hx - 2, hy + 18), (196, 56), (210, 50)], 7, INK, taper=(0.05, 0.4))
    cv.stroke([(hx - 2, hy + 18), (150, 50), (140, 62)], 7, INK, taper=(0.05, 0.4))
    cv.wash(cv.ellipse_mask(hx, hy, 10, 10.5), INK, opacity=1.0, rough=0.3, shift=0)
    cv.stroke([(hx - 10, hy - 2), (hx, hy - 12), (hx + 10, hy - 2)], 3.2, ORANGE, opacity=0.85)
    for i in range(4):
        y = 70 + i * 8
        cv.stroke([(110, y), (160, y + 4)], 1.6, ORANGE_HI, opacity=0.45, taper=(0.05, 0.8))
    # Kickstand flipping out of a scooter's frame at the strike.
    cv.stroke([(0, 120), (40, 112), (64, 110)], 10, hexcol("#3a3442"))
    cv.stroke([(62, 112), (52, 140)], 4, STEEL)
    _burst(cv, 70, 88, 22)
    cv.splatter(60, 88, 26, 50, 0.4, 1.8)
    return _done(cv)


def art_chilli_packet():
    cv = Canvas(AW, AH, seed=313, ss=SSF)
    _night(cv, glow=(0.55, 0.4), glow_col=RED)
    _rain(cv, 0.15)
    pts = [(78, 60), (138, 44), (148, 84), (88, 100)]
    _blob(cv, pts, RED)
    cv.wash(cv.poly_mask([(90, 64), (128, 54), (132, 70), (94, 80)]), PAPER, opacity=0.9, rough=0.3, shift=0)
    cv.stroke([(98, 70), (124, 62)], 2.0, RED)
    cv.stroke([(138, 44), (150, 38), (148, 84)], 2.0, INK)
    # Sauce spraying out of the torn corner.
    for i in range(9):
        a = -0.5 + i * 0.12
        ln = 40 + (i % 3) * 18
        cv.stroke([(150, 62), (150 + ln * math.cos(a), 62 + ln * math.sin(a))], 3.5 - (i % 3), CRIMSON_HI,
                  opacity=0.8, taper=(0.1, 0.8))
    cv.splatter(206, 62, 28, 80, 0.5, 2.6, RED, 0.9)
    _speed(cv, 20, 70, 50, 4, 14, RED, 0.4)
    return _done(cv)


def art_horn_blast():
    cv = Canvas(AW, AH, seed=314, ss=SSF)
    _night(cv, glow=(0.4, 0.5))
    _rain(cv)
    # Handlebar with a round horn and a thumb on the button.
    cv.stroke([(0, 120), (60, 104), (110, 100)], 10, INK)
    cv.wash(cv.ellipse_mask(118, 98, 18, 18), STEEL, opacity=1.0, rough=0.3, shift=0)
    cv.wash(cv.ellipse_mask(118, 98, 9, 9), INK, opacity=0.8, rough=0.3, shift=0)
    cv.outline(_ring(118, 98, 18, 18), 2.0)
    _hand(cv, [(20, AH), (60, 140), (92, 118)], w=13)
    for i in range(4):
        r = 34 + i * 22
        arc = [(118 + r * math.cos(a), 98 + r * math.sin(a)) for a in np.linspace(-0.8, 0.8, 10)]
        cv.stroke(arc, 4.0 - i * 0.6, ORANGE_HI, opacity=0.8 - i * 0.15, taper=(0.3, 0.3))
    return _done(cv)


def art_small_talk():
    cv = Canvas(AW, AH, seed=315, ss=SSF)
    _night(cv, glow=(0.5, 0.15), glow_col=hexcol("#7fb6de"))
    _rain(cv, 0.3)
    _ground(cv, 146)
    awning = [(10, 26), (AW - 10, 26), (AW - 20, 46), (20, 46)]
    _blob(cv, awning, hexcol("#2f4a66"))
    for x in range(24, AW - 20, 22):
        cv.stroke([(x, 46), (x + 11, 52), (x + 22, 46)], 2.0, hexcol("#7fb6de"), opacity=0.8)
    _figure(cv, 70, 70, "throw", 0.75, helmet=True)
    _figure(cv, 170, 72, "throw", 0.75, hexcol("#2a2632"), helmet=False)
    bubble = _ring(120, 82, 30, 18, 18)
    _blob(cv, bubble, PAPER)
    cv.wash(cv.poly_mask([(106, 96), (98, 110), (114, 98)]), PAPER, opacity=1.0, rough=0.2, shift=0)
    for dx in (-12, 0, 12):
        cv.wash(cv.ellipse_mask(120 + dx, 84, 3, 4.5), hexcol("#7fb6de"), opacity=1.0, rough=0.2, shift=0)
    return _done(cv)


def art_show_docket():
    cv = Canvas(AW, AH, seed=316, ss=SSF)
    _night(cv, glow=(0.5, 0.45), glow_col=hexcol("#7fb6de"))
    _rain(cv, 0.15)
    phone = [(86, 24), (158, 24), (158, 148), (86, 148)]
    cv.paint(blur(cv.poly_mask(_rect(70, 10, 174, 162)), 10 * cv.ss) * 0.5, hexcol("#bfe0ff"))
    _blob(cv, phone, INK, outline=2.0)
    screen = _rect(92, 34, 152, 138)
    cv.wash(cv.poly_mask(screen), hexcol("#e8f2ff"), opacity=1.0, rough=0.2, shift=0)
    cv.wash(cv.poly_mask(_rect(92, 34, 152, 50)), ORANGE, opacity=1.0, rough=0.2, shift=0)
    for i in range(4):
        cv.stroke([(98, 60 + i * 9), (146 - (i % 2) * 18, 60 + i * 9)], 1.4, INK, opacity=0.7)
    for i in range(14):
        x = 98 + i * 3.6
        cv.line((x, 104), (x, 128), 1.2 + (i % 3) * 0.6, INK)
    _hand(cv, [(AW, AH), (190, 150), (158, 128)], w=14)
    return _done(cv)


def art_share_kopi():
    cv = Canvas(AW, AH, seed=317, ss=SSF)
    _night(cv, glow=(0.5, 0.45))
    _rain(cv, 0.15)
    # Classic plastic kopi bag on a string loop, steam rising.
    bag = [(98, 64), (146, 64), (152, 128), (140, 140), (104, 140), (92, 128)]
    cv.shadow(cv.poly_mask(bag), 0.5, 4)
    cv.wash(cv.poly_mask(bag), hexcol("#7a4a26"), opacity=0.95, rough=0.5, vary=0.3, shift=0)
    cv.wash(cv.poly_mask(_rect(96, 64, 150, 84)), PAPER, opacity=0.35, rough=0.6, shift=0)
    cv.outline(bag, 1.8)
    cv.stroke([(108, 64), (114, 40), (130, 40), (136, 64)], 2.0, hexcol("#c9b48a"))
    for i in range(3):
        x = 108 + i * 14
        cv.stroke([(x, 58), (x - 6, 44), (x + 4, 30), (x - 2, 14)], 2.2, PAPER, opacity=0.5, taper=(0.2, 0.9))
    _hand(cv, [(0, AH), (50, 120), (96, 104)], w=12)
    _hand(cv, [(AW, AH), (196, 124), (150, 108)], sleeve=hexcol("#3a3442"), w=12)
    return _done(cv)


def art_raincoat_hood():
    cv = Canvas(AW, AH, seed=318, ss=SSF)
    _night(cv, glow=(0.5, 0.3), glow_col=hexcol("#e0b45e"))
    _rain(cv, 0.45)
    _ground(cv, 148)
    poncho = [(122, 30), (150, 46), (178, 140), (66, 140), (94, 46)]
    _blob(cv, poncho, hexcol("#b8862e"), outline=2.2)
    cv.wash(cv.poly_mask(poncho), INK, opacity=0.4, rough=1.0, grad=((1, 0.4), 0.8), shift=0)
    cv.wash(cv.ellipse_mask(122, 50, 13, 12), INK, opacity=1.0, rough=0.3, shift=0)
    cv.stroke([(112, 50), (130, 46)], 3.0, ORANGE, opacity=0.9)
    for x in (92, 152):
        cv.stroke([(x, 80), (x + (8 if x < 120 else -8), 110)], 2.0, INK, opacity=0.6)
    # Rain bouncing off in little arcs.
    for i in range(12):
        x = 70 + i * 9
        y = 36 + abs(i - 6) * 14
        cv.stroke([(x, y - 6), (x - 4 + (i - 6), y - 12)], 1.4, WATER, opacity=0.8)
    return _done(cv)


def art_duck_behind_bin():
    cv = Canvas(AW, AH, seed=319, ss=SSF)
    _night(cv, glow=(0.3, 0.3))
    _rain(cv)
    _ground(cv, 146)
    _helmet(cv, 150, 70, 20)
    binbody = [(80, 74), (190, 70), (184, 150), (86, 152)]
    _blob(cv, binbody, GREEN_BIN, outline=2.2)
    cv.hatch(cv.poly_mask(binbody), 90, 9, 0.8, opacity=0.35)
    lid = [(72, 64), (198, 58), (196, 74), (74, 80)]
    _blob(cv, lid, mix(GREEN_BIN, INK, 0.3))
    for wx in (98, 172):
        cv.wash(cv.ellipse_mask(wx, 152, 9, 9), INK, opacity=1.0, rough=0.3, shift=0)
    # A thrown bottle glancing off the lid.
    cv.stroke([(AW, 18), (210, 40)], 2.0, ORANGE_HI, opacity=0.6, taper=(0.9, 0.1))
    _burst(cv, 204, 50, 12, PAPER, 10)
    return _done(cv)


def art_fake_call():
    cv = Canvas(AW, AH, seed=320, ss=SSF)
    _night(cv, glow=(0.4, 0.35), glow_col=hexcol("#9b7ad0"))
    _rain(cv)
    _ground(cv, 146)
    _figure(cv, 96, 50, "throw", 0.95)
    phone = [(126, 26), (140, 22), (146, 46), (132, 50)]
    cv.paint(blur(cv.ellipse_mask(136, 36, 20, 22), 8 * cv.ss) * 0.6, hexcol("#d8c8ff"))
    _blob(cv, phone, hexcol("#e8e0ff"))
    for i in range(3):
        r = 18 + i * 12
        arc = [(136 + r * math.cos(a), 36 + r * math.sin(a)) for a in np.linspace(-1.0, 0.6, 8)]
        cv.stroke(arc, 2.4, hexcol("#c9b8f0"), opacity=0.8 - i * 0.2)
    bubble = [(170, 70), (232, 70), (232, 100), (186, 100), (176, 110), (178, 100), (170, 100)]
    _blob(cv, bubble, PAPER)
    cv.stroke([(180, 80), (220, 80)], 1.5, INK, opacity=0.7)
    cv.stroke([(180, 90), (210, 90)], 1.5, INK, opacity=0.7)
    return _done(cv)


def art_deep_breath():
    cv = Canvas(AW, AH, seed=321, ss=SSF)
    _night(cv, glow=(0.5, 0.5), glow_col=hexcol("#7fd8d2"))
    _rain(cv, 0.3)
    _helmet(cv, 104, 92, 62)
    # Breath mist curling out of the visor.
    for i in range(3):
        y = 96 + i * 10
        pts = [(160, y), (184, y - 10 - i * 4), (204, y + 2), (226, y - 12)]
        cv.stroke(pts, 5 - i, hexcol("#d8f2ee"), opacity=0.55 - i * 0.1, taper=(0.2, 0.9), dry=0.3)
    for dx, dy in ((132, 70), (146, 84), (126, 96), (154, 64)):
        cv.wash(cv.ellipse_mask(dx, dy, 2.6, 3.4), WATER, opacity=0.9, rough=0.2, shift=0)
    return _done(cv)


def art_vault_railing():
    cv = Canvas(AW, AH, seed=322, ss=SSF)
    _night(cv, glow=(0.7, 0.6), glow_col=hexcol("#4f8a66"))
    _rain(cv, 0.2)
    # Corridor railing across the frame, drop below.
    cv.line((0, 104), (AW, 96), 4.0, STEEL)
    cv.line((0, 150), (AW, 144), 3.0, INK)
    for x in range(8, AW, 18):
        cv.line((x, 104 - x * 0.033), (x, 150 - x * 0.025), 1.6, mix(STEEL, INK, 0.4))
    _figure(cv, 128, 36, "run", 0.85)
    arc = [(70, 120), (100, 50), (150, 30), (200, 70)]
    cv.stroke(arc, 1.6, hexcol("#9be0b0"), opacity=0.5, dry=0.4)
    for i in range(5):
        cv.stroke([(24 + i * 44, 160), (40 + i * 44, 166)], 1.2, ORANGE, opacity=0.4)
    return _done(cv)


# --------------------------------------------------------------------------- Keng, Ledger Collector


def art_keng_red_ink():
    cv = Canvas(AW, AH, seed=331, ss=SSF)
    _enemy_night(cv)
    _rain(cv, 0.15)
    notice = [(66, 18), (178, 24), (172, 154), (60, 148)]
    cv.shadow(cv.poly_mask(notice), 0.6, 5)
    _blob(cv, notice, PAPER, outline=2.0)
    for i in range(6):
        cv.stroke([(76, 40 + i * 12), (160 - (i % 3) * 14, 42 + i * 12)], 1.3, INK, opacity=0.6)
    stamp = [(84, 104), (162, 92), (166, 126), (88, 138)]
    cv.wash(cv.poly_mask(stamp), CRIMSON, opacity=0.85, rough=0.9, vary=0.5, gran=0.6, shift=0)
    cv.outline(stamp, 2.4, CRIMSON_HI)
    cv.splatter(170, 110, 26, 40, 0.4, 2.0, CRIMSON, 0.8)
    _hand(cv, [(AW, 10), (210, 50), (176, 66)], sleeve=hexcol("#3d3a40"), w=13)
    return _done(cv)


def art_keng_clipboard():
    cv = Canvas(AW, AH, seed=332, ss=SSF)
    _enemy_night(cv, glow=(0.45, 0.45))
    _rain(cv)
    board = [(76, 22), (168, 22), (168, 156), (76, 156)]
    _blob(cv, board, STEEL, outline=2.4)
    cv.wash(cv.poly_mask(board), INK, opacity=0.35, rough=1.0, grad=((1, 1), 0.8), shift=0)
    cv.wash(cv.poly_mask(_rect(84, 40, 160, 150)), PAPER, opacity=0.9, rough=0.3, shift=0)
    _blob(cv, [(104, 14), (140, 14), (144, 34), (100, 34)], mix(STEEL, INK, 0.5))
    for i in range(7):
        cv.stroke([(92, 56 + i * 12), (150, 56 + i * 12)], 1.2, INK, opacity=0.5)
    # Rain sparks bouncing off the metal.
    for x, y in ((70, 30), (176, 60), (174, 110), (68, 120)):
        _burst(cv, x, y, 8, PAPER, 6)
    return _done(cv)


def art_keng_late_fee():
    cv = Canvas(AW, AH, seed=333, ss=SSF)
    _enemy_night(cv, glow=(0.6, 0.4))
    _rain(cv, 0.15)
    # Clock face with coins piling up beneath it.
    cv.wash(cv.ellipse_mask(150, 64, 44, 44), PAPER, opacity=1.0, rough=0.3, shift=0)
    cv.outline(_ring(150, 64, 44, 44, 24), 2.6)
    for i in range(12):
        a = math.tau * i / 12
        cv.line((150 + 36 * math.cos(a), 64 + 36 * math.sin(a)), (150 + 41 * math.cos(a), 64 + 41 * math.sin(a)), 1.4)
    cv.line((150, 64), (150, 32), 3.0)
    cv.line((150, 64), (176, 76), 2.4, CRIMSON)
    for sx, n in ((60, 6), (92, 4), (40, 3)):
        for i in range(n):
            y = 150 - i * 7
            em = cv.ellipse_mask(sx, y, 15, 5.5)
            cv.wash(em, mix(ORANGE_HI, PAPER, 0.25), opacity=1.0, rough=0.3, shift=0)
            cv.wash(em, ORANGE_DEEP, opacity=0.45, rough=0.6, grad=((0, 1), 0.7), shift=0)
            cv.outline(_ring(sx, y, 15, 5.5, 14), 1.2)
    cv.splatter(150, 64, 50, 30, 0.4, 1.6, CRIMSON_HI, 0.6)
    return _done(cv)


def art_keng_fine_print():
    cv = Canvas(AW, AH, seed=334, ss=SSF)
    _enemy_night(cv, glow=(0.5, 0.5))
    _rain(cv, 0.15)
    doc = [(40, 20), (200, 16), (204, 160), (44, 164)]
    _blob(cv, doc, PAPER, outline=2.0)
    for i in range(16):
        cv.stroke([(52, 28 + i * 8.4), (192 - (i % 4) * 8, 26 + i * 8.4)], 0.8, INK, opacity=0.55)
    # Magnifier enlarging one clause.
    cv.wash(cv.ellipse_mask(118, 76, 36, 36), hexcol("#f6efe0"), opacity=1.0, rough=0.2, shift=0)
    for i in range(3):
        cv.stroke([(92, 66 + i * 12), (146, 66 + i * 12)], 2.6, INK, opacity=0.85)
    cv.wash(cv.poly_mask([(96, 92), (140, 90), (140, 98), (96, 100)]), CRIMSON, opacity=0.5, rough=0.6, shift=0)
    cv.outline(_ring(118, 76, 36, 36, 24), 4.0)
    cv.stroke([(144, 102), (186, 146)], 9, hexcol("#3d3a40"), taper=(0.0, 0.0))
    return _done(cv)


# --------------------------------------------------------------------------- Zul, Night Rider


def art_zul_cut_off():
    cv = Canvas(AW, AH, seed=341, ss=SSF)
    _enemy_night(cv, glow=(0.6, 0.5))
    _rain(cv)
    _ground(cv, 140)
    for i in range(3):
        cv.stroke([(10, 158 - i * 4), (80, 150 - i * 6), (130, 146 - i * 3)], 3, INK, opacity=0.7, dry=0.5)
    _scooter(cv, 96, 140, 0.95, tilt=-0.12)
    _speed(cv, 0, 80, 64, 5, 12, CRIMSON_HI, 0.5)
    cv.splatter(70, 150, 30, 50, 0.4, 1.8, WATER, 0.6)
    return _done(cv)


def art_zul_rev():
    cv = Canvas(AW, AH, seed=342, ss=SSF)
    _enemy_night(cv, glow=(0.7, 0.45))
    _rain(cv, 0.15)
    _ground(cv, 146)
    _scooter(cv, 120, 146, 0.95)
    # Blue-grey exhaust clouds billowing left.
    for i, (cx, cy, r) in enumerate(((100, 128, 14), (76, 116, 20), (46, 100, 26), (20, 80, 30))):
        m = cv.ellipse_mask(cx, cy, r, r * 0.8)
        cv.wash(m, hexcol("#6f7a90"), opacity=0.55 - i * 0.08, rough=1.2, bloom=0.6, shift=0)
    for i in range(3):
        r = 16 + i * 12
        arc = [(200 + r * math.cos(a), 110 + r * math.sin(a)) for a in np.linspace(-0.9, 0.9, 8)]
        cv.stroke(arc, 2.4, CRIMSON_HI, opacity=0.7 - i * 0.18)
    return _done(cv)


def art_zul_splash():
    cv = Canvas(AW, AH, seed=343, ss=SSF)
    _enemy_night(cv, glow=(0.4, 0.4))
    _rain(cv, 0.3)
    _ground(cv, 140)
    _scooter(cv, 30, 140, 0.85)
    # A sheet of drain water arcing up and over.
    for i in range(7):
        pts = [(120, 140), (150 + i * 6, 70 - i * 6), (200 + i * 6, 40 + i * 4), (AW, 60 + i * 10)]
        cv.stroke(pts, 4.0 - i * 0.3, WATER, opacity=0.7 - i * 0.06, taper=(0.3, 0.6), dry=0.3)
    cv.splatter(200, 60, 40, 120, 0.4, 2.2, WATER, 0.8)
    return _done(cv)


def art_zul_wheelie():
    cv = Canvas(AW, AH, seed=344, ss=SSF)
    _enemy_night(cv, glow=(0.5, 0.35))
    _rain(cv)
    _ground(cv, 146)
    _scooter(cv, 70, 146, 0.95, tilt=-0.45)
    for i in range(3):
        cv.stroke([(40 - i * 10, 150), (66 - i * 6, 146)], 2.0, ORANGE_HI, opacity=0.5)
    bubble = [(160, 22), (232, 22), (232, 54), (180, 54), (170, 66), (172, 54), (160, 54)]
    _blob(cv, bubble, PAPER)
    for i, x in enumerate((172, 190, 208)):
        cv.wash(cv.ellipse_mask(x, 38, 4, 4), CRIMSON, opacity=1.0, rough=0.2, shift=0)
    return _done(cv)


# --------------------------------------------------------------------------- Uncle Lim, Stallkeeper


def art_lim_wag():
    cv = Canvas(AW, AH, seed=351, ss=SSF)
    _enemy_night(cv, glow=(0.5, 0.35))
    _rain(cv, 0.15)
    # A big wagging finger with motion arcs.
    sleeve = hexcol("#e9e2d2")
    cv.stroke([(AW, AH), (170, 130), (132, 110)], 26, sleeve, taper=(0.0, 0.1))
    cv.outline([(AW, AH - 14), (170, 118), (132, 98)], 1.2, closed=False)
    cv.wash(cv.ellipse_mask(124, 106, 18, 15), SKIN, opacity=1.0, rough=0.3, shift=0)
    cv.stroke([(122, 96), (120, 50)], 9, SKIN, taper=(0.0, 0.3))
    cv.outline(_ring(124, 106, 18, 15, 14), 1.4)
    for side in (-1, 1):
        arc = [(120 + side * (20 + t * 4), 40 + t * 3) for t in range(6)]
        cv.stroke(arc, 2.0, CRIMSON_HI, opacity=0.7, taper=(0.1, 0.6))
    _speed(cv, 30, 80, 40, 4, 12, PAPER, 0.3)
    return _done(cv)


def art_lim_counter_offer():
    cv = Canvas(AW, AH, seed=352, ss=SSF)
    _enemy_night(cv, glow=(0.5, 0.4))
    _rain(cv, 0.15)
    # Abacus on the counter, price tag crossed out.
    counter = [(0, 120), (AW, 114), (AW, AH), (0, AH)]
    _blob(cv, counter, hexcol("#3b2a22"), outline=0)
    frame = _rect(40, 34, 190, 128)
    cv.outline(frame, 4.0, hexcol("#5a3a22"))
    for i in range(5):
        y = 48 + i * 17
        cv.line((44, y), (186, y), 1.2, STEEL)
        for j in range(7):
            x = 56 + j * 18 + (10 if (i + j) % 3 == 0 else 0)
            cv.wash(cv.ellipse_mask(x, y, 7, 6), hexcol("#8a2e22") if j % 2 else ORANGE_DEEP, opacity=1.0, rough=0.3, shift=0)
    tag = [(160, 8), (226, 18), (220, 50), (154, 40)]
    _blob(cv, tag, PAPER)
    cv.stroke([(168, 22), (212, 34)], 2.0, INK)
    cv.stroke([(162, 40), (220, 18)], 3.0, CRIMSON)
    return _done(cv)


def art_lim_crates():
    cv = Canvas(AW, AH, seed=353, ss=SSF)
    _enemy_night(cv, glow=(0.5, 0.3))
    _rain(cv)
    _ground(cv, 150)
    box_col = hexcol("#e4e0d6")
    for row in range(3):
        for col in range(3 - (row // 2)):
            x = 46 + col * 54 + row * 14
            y = 150 - (row + 1) * 40
            box = _rect(x, y, x + 52, y + 38)
            cv.wash(cv.poly_mask(box), box_col, opacity=1.0, rough=0.4, vary=0.15, shift=0)
            cv.wash(cv.poly_mask(box), STEEL, opacity=0.4, rough=1.0, grad=((1, 1), 0.7), shift=0)
            cv.outline(box, 1.6)
            cv.stroke([(x + 8, y + 19), (x + 44, y + 19)], 1.2, CRIMSON, opacity=0.6)
    return _done(cv)


def art_lim_ladle():
    cv = Canvas(AW, AH, seed=354, ss=SSF)
    _enemy_night(cv, glow=(0.6, 0.4))
    _rain(cv, 0.15)
    for i in range(4):
        y0 = 30 + i * 14
        cv.stroke([(40, y0), (80, y0 + 10), (120, y0 + 30)], 3.0 - i * 0.5, PAPER, opacity=0.4, taper=(0.1, 0.9))
    cv.stroke([(AW, AH), (200, 130), (150, 86)], 18, hexcol("#e9e2d2"), taper=(0.0, 0.2))
    cv.stroke([(150, 86), (96, 58)], 5, STEEL)
    bowl = _ring(84, 52, 22, 16, 16)
    _blob(cv, bowl, STEEL, outline=2.0)
    cv.wash(cv.ellipse_mask(84, 48, 16, 8), hexcol("#b5651d"), opacity=0.9, rough=0.4, shift=0)
    cv.splatter(70, 40, 30, 50, 0.5, 2.4, hexcol("#c98a4a"), 0.8)
    _burst(cv, 50, 86, 16, CRIMSON_HI, 10)
    return _done(cv)


ART_BUILDERS = {
    "shoulder_check": art_shoulder_check,
    "kickstand_kick": art_kickstand_kick,
    "chilli_packet": art_chilli_packet,
    "horn_blast": art_horn_blast,
    "small_talk": art_small_talk,
    "show_docket": art_show_docket,
    "share_kopi": art_share_kopi,
    "raincoat_hood": art_raincoat_hood,
    "duck_behind_bin": art_duck_behind_bin,
    "fake_call": art_fake_call,
    "deep_breath": art_deep_breath,
    "vault_railing": art_vault_railing,
    "keng_red_ink": art_keng_red_ink,
    "keng_clipboard": art_keng_clipboard,
    "keng_late_fee": art_keng_late_fee,
    "keng_fine_print": art_keng_fine_print,
    "zul_cut_off": art_zul_cut_off,
    "zul_rev": art_zul_rev,
    "zul_splash": art_zul_splash,
    "zul_wheelie": art_zul_wheelie,
    "lim_wag": art_lim_wag,
    "lim_counter_offer": art_lim_counter_offer,
    "lim_crates": art_lim_crates,
    "lim_ladle": art_lim_ladle,
}
