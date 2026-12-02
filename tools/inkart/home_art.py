"""Ren's cramped flat (Flat 04-12) at night: a cut-away iso room in ink-and-wash.

The room is 1000x804. ``WINDOW_GLASS`` is exported so the game can animate rain
drops inside the window (see scripts/ui/home_room_canvas.gd).
"""

from __future__ import annotations

import math

import numpy as np
from PIL import Image

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, blur, hexcol, mix, smoothstep
from iso import face_point, lerp_pt
import tokens

RW, RH = 1000, 804
TOP = (500.0, 330.0)  # back corner of the floor
HW, HH = 418.0, 209.0
WALL_H = 287.0

FLOOR = [TOP, (TOP[0] + HW, TOP[1] + HH), (TOP[0], TOP[1] + 2 * HH), (TOP[0] - HW, TOP[1] + HH)]
LEFT_WALL = [(TOP[0] - HW, TOP[1] + HH - WALL_H), (TOP[0], TOP[1] - WALL_H), TOP, (TOP[0] - HW, TOP[1] + HH)]
RIGHT_WALL = [(TOP[0], TOP[1] - WALL_H), (TOP[0] + HW, TOP[1] + HH - WALL_H), (TOP[0] + HW, TOP[1] + HH), TOP]

# Window glass quad on the left wall (room pixels), used by the game for rain.
WINDOW_UV = (0.16, 0.2, 0.5, 0.62)


def floor_pt(u, v):
    """u: along back-left edge (0 at left corner -> 1 at back corner); v: toward the front-right."""
    l, t, r, b = FLOOR[3], FLOOR[0], FLOOR[1], FLOOR[2]
    a = lerp_pt(l, t, u)
    c = lerp_pt(b, r, u)
    return lerp_pt(a, c, v)


def quad(face, u0, v0, u1, v1):
    return [face_point(face, u0, v0), face_point(face, u1, v0), face_point(face, u1, v1), face_point(face, u0, v1)]


def window_glass():
    u0, v0, u1, v1 = WINDOW_UV
    return quad(LEFT_WALL, u0 + 0.015, v0 + 0.03, u1 - 0.015, v1 - 0.03)


def _box(cv, base, hw, height, tone, line=3.0, top_tone=None, hatch=True, shadow=True):
    """Iso box with its *base* diamond centred at ``base``."""
    from iso import box_faces, HEAVY

    cx, cy = base
    hh = hw / 2
    top, left, right = box_faces(cx, cy, hw, hh, height)
    if shadow:
        sh = cv.poly_mask([(cx - hw, cy + 4), (cx + hw * 0.3, cy + hh + 18), (cx + hw * 1.5, cy + hh * 0.3), (cx + hw * 0.3, cy - hh * 0.3)])
        cv.shadow(sh, 0.6, 10)
    t_col = top_tone if top_tone is not None else mix(tone, np.ones(3), 0.25)
    cv.wash(cv.poly_mask(left), tone, rough=1.5, gran=0.6, pool=0.5, grad=((0, 1), 0.35))
    rm = cv.poly_mask(right)
    cv.wash(rm, mix(tone, INK, 0.55), rough=1.5, gran=0.6, pool=0.5, grad=((0, 1), 0.35))
    cv.wash(cv.poly_mask(top), t_col, rough=1.5, gran=0.5, pool=0.4)
    if hatch and height > 10:
        cv.hatch(rm, -63, 6.0, 1.1, opacity=0.5)
    sil = [top[0], top[1], right[2], right[3], left[3], left[0]]
    cv.outline(sil, line, heavy_side=HEAVY)
    cv.line(top[2], right[3], line * 0.7)
    cv.line(top[3], top[2], line * 0.55)
    cv.line(top[2], top[1], line * 0.55)
    return top, left, right


def _glow(cv, cx, cy, rx, ry, opacity, color=ORANGE_HI):
    g = blur(cv.ellipse_mask(cx, cy, rx, ry), max(rx, ry) * 0.5 * cv.ss)
    cv.paint(np.clip(g * 1.4, 0, 1) * opacity, color)


def build_room(rent_paid: bool) -> Image.Image:
    cv = Canvas(RW, RH, seed=77, bg=hexcol("#111016"), bg_alpha=1.0, ss=2)
    rng = cv.rng

    # ---------------------------------------------------------------- walls
    lm = cv.poly_mask(LEFT_WALL)
    rm = cv.poly_mask(RIGHT_WALL)
    cv.wash(lm, hexcol("#4f4c5c"), rough=1.0, gran=0.7, pool=0.3, vary=0.35, grad=((0, 1), 0.3), shift=0)
    cv.wash(rm, hexcol("#3a3846"), rough=1.0, gran=0.7, pool=0.3, vary=0.35, grad=((0, 1), 0.3), shift=0)
    # Damp stains and rain streaks bleeding down from the ceiling line
    for face, m in ((LEFT_WALL, lm), (RIGHT_WALL, rm)):
        for _ in range(4):
            c = face_point(face, rng.uniform(0.1, 0.9), rng.uniform(0.05, 0.3))
            sm = cv.ellipse_mask(c[0], c[1], rng.uniform(30, 70), rng.uniform(20, 50)) * m
            cv.wash(sm, hexcol("#2e2c36"), opacity=0.35, rough=14, gran=0.8, pool=0.2, bloom=0.5)
        for _ in range(10):
            u = rng.uniform(0.03, 0.97)
            cv.stroke([face_point(face, u, 0.0), face_point(face, u, rng.uniform(0.15, 0.6))], rng.uniform(3, 7), hexcol("#28262f"), taper=(0.0, 0.9), dry=0.55, opacity=0.25, clip=m)
    # Skirting board
    for face, tone in ((LEFT_WALL, hexcol("#2a2730")), (RIGHT_WALL, hexcol("#1f1d25"))):
        sk = quad(face, 0, 0.92, 1, 1.0)
        cv.wash(cv.poly_mask(sk), tone, rough=0.6, gran=0.5, shift=0)
        cv.line(face_point(face, 0, 0.92), face_point(face, 1, 0.92), 2.0)
    # Light switch + cable
    sw = quad(RIGHT_WALL, 0.08, 0.38, 0.13, 0.48)
    cv.wash(cv.poly_mask(sw), hexcol("#bdb8ad"), rough=0.3, shift=0)
    cv.outline(sw, 1.6)
    cv.stroke([face_point(RIGHT_WALL, 0.105, 0.38), face_point(RIGHT_WALL, 0.1, 0.0)], 1.8, opacity=0.8)
    # Calendar on the right wall
    cal = quad(RIGHT_WALL, 0.56, 0.2, 0.7, 0.48)
    cv.wash(cv.poly_mask(cal), hexcol("#d9d1c0"), rough=0.6, gran=0.4)
    cv.wash(cv.poly_mask(quad(RIGHT_WALL, 0.56, 0.2, 0.7, 0.28)), ORANGE_DEEP, rough=0.4)
    for k in range(4):
        for j in range(4):
            p = face_point(RIGHT_WALL, 0.575 + k * 0.032, 0.32 + j * 0.04)
            cv.line(p, (p[0] + 6, p[1] + 3), 1.2, opacity=0.6, overshoot=0)
    # Crossed-off days in red pencil
    p = face_point(RIGHT_WALL, 0.575, 0.32)
    cv.stroke([p, (p[0] + 28, p[1] + 30)], 2.0, hexcol("#9c3a26"), opacity=0.8)
    cv.outline(cal, 2.0)
    cv.stroke([face_point(RIGHT_WALL, 0.63, 0.2), face_point(RIGHT_WALL, 0.63, 0.17)], 1.6)

    # --------------------------------------------------------------- window
    u0, v0, u1, v1 = WINDOW_UV
    frame = quad(LEFT_WALL, u0, v0, u1, v1)
    glass = window_glass()
    gm = cv.poly_mask(glass)
    # Night city outside: deep blue wash, distant tower silhouettes, an orange neon sign
    cv.wash(gm, hexcol("#18203a"), rough=0.3, gran=0.5, vary=0.4, grad=((0, 1), -0.4), shift=0)
    for k in range(5):
        bu = 0.02 + k * 0.2
        top_v = rng.uniform(0.25, 0.6)
        bq = [face_point(glass, bu, top_v), face_point(glass, bu + 0.16, top_v), face_point(glass, bu + 0.16, 1.0), face_point(glass, bu, 1.0)]
        cv.wash(cv.poly_mask(bq) * gm, hexcol("#0d0f1b"), rough=0.4, gran=0.3, shift=0)
        for w in range(6):
            if rng.random() < 0.45:
                wp = face_point(glass, bu + rng.uniform(0.03, 0.13), rng.uniform(top_v + 0.05, 0.95))
                cv.paint(cv.ellipse_mask(wp[0], wp[1], 2.5, 3.5) * gm * 0.85, hexcol("#d8b06a"))
    sign_c = face_point(glass, 0.72, 0.42)
    _glow(cv, sign_c[0], sign_c[1], 70, 60, 0.5)
    sign = quad(glass, 0.62, 0.3, 0.84, 0.56)
    cv.wash(cv.poly_mask(sign) * gm, ORANGE, rough=0.6, gran=0.6, pool=0.8)
    for k in range(3):
        vv = 0.36 + k * 0.07
        cv.stroke([face_point(glass, 0.65, vv), face_point(glass, 0.81, vv)], 2.4, hexcol("#ffe2bd"), dry=0.3, opacity=0.8, clip=gm)
    # Rain on the glass: streaks and beads
    for _ in range(70):
        a = face_point(glass, rng.uniform(0, 1), rng.uniform(0, 0.9))
        ln = rng.uniform(10, 34)
        cv.stroke([a, (a[0] - ln * 0.15, a[1] + ln)], rng.uniform(0.8, 1.8), hexcol("#93a3c4"), taper=(0.1, 0.6), opacity=rng.uniform(0.25, 0.6), clip=gm)
    for _ in range(40):
        a = face_point(glass, rng.uniform(0, 1), rng.uniform(0, 1))
        cv.paint(cv.ellipse_mask(a[0], a[1], 1.6, 2.0) * gm * 0.6, hexcol("#c4cfe4"))
    # Mullions and frame
    for uu in (0.5,):
        cv.line(face_point(glass, uu, 0), face_point(glass, uu, 1), 5.0, hexcol("#2a2834"), overshoot=0)
    cv.line(face_point(glass, 0, 0.45), face_point(glass, 1, 0.45), 4.0, hexcol("#2a2834"), overshoot=0)
    fm = cv.poly_mask(frame) * (1 - gm)
    cv.wash(fm, hexcol("#2a2834"), rough=0.3, gran=0.4, shift=0)
    cv.outline(frame, 3.2)
    cv.outline(glass, 2.0)
    # Sill with a wet stain under it
    sill = quad(LEFT_WALL, u0 - 0.02, v1, u1 + 0.02, v1 + 0.04)
    cv.wash(cv.poly_mask(sill), hexcol("#6c6878"), rough=0.4, gran=0.4)
    cv.outline(sill, 2.4)
    stain = quad(LEFT_WALL, u0 + 0.05, v1 + 0.04, u1 - 0.05, v1 + 0.22)
    cv.wash(cv.poly_mask(stain), hexcol("#3b3442"), opacity=0.5, rough=12, gran=0.8, bloom=0.4)
    # Neon spill across the wall and floor
    _glow(cv, *face_point(LEFT_WALL, 0.45, 0.75), 160, 90, 0.18)

    # ---------------------------------------------------------------- floor
    fl = cv.poly_mask(FLOOR)
    cv.wash(fl, hexcol("#332c33"), rough=0.6, gran=0.7, pool=0.2, vary=0.3, shift=0)
    n = 8
    for i in range(n):
        for j in range(n):
            if (i + j) % 2 == 0:
                q = [floor_pt(i / n, j / n), floor_pt((i + 1) / n, j / n), floor_pt((i + 1) / n, (j + 1) / n), floor_pt(i / n, (j + 1) / n)]
                cv.wash(cv.poly_mask(q), hexcol("#2a242a"), opacity=0.85, rough=0.6, gran=0.6, pool=0.4, shift=0.6)
    for i in range(1, n):
        cv.line(floor_pt(i / n, 0), floor_pt(i / n, 1), 1.1, opacity=0.5, overshoot=0)
        cv.line(floor_pt(0, i / n), floor_pt(1, i / n), 1.1, opacity=0.5, overshoot=0)
    # Scuffs, worn path from the door to the mattress
    worn = cv.poly_mask([floor_pt(0.3, 0.55), floor_pt(0.6, 0.45), floor_pt(0.75, 0.95), floor_pt(0.45, 1.0)])
    cv.wash(worn, hexcol("#4a3f44"), opacity=0.35, rough=20, gran=0.9, bloom=0.4, shift=0)
    # Woven rug under the table
    rug = [floor_pt(0.55, 0.45), floor_pt(0.8, 0.45), floor_pt(0.8, 0.8), floor_pt(0.55, 0.8)]
    rgm = cv.poly_mask(rug)
    cv.wash(rgm, hexcol("#5e4038"), rough=1.0, gran=0.8, pool=0.5)
    cv.hatch(rgm, 26.5, 7.0, 1.0, hexcol("#3d2924"), opacity=0.6, gaps=0.02)
    cv.wash(cv.poly_mask([floor_pt(0.58, 0.48), floor_pt(0.77, 0.48), floor_pt(0.77, 0.77), floor_pt(0.58, 0.77)]), hexcol("#7a4d38"), opacity=0.4, rough=1.0, shift=0)
    cv.outline(rug, 2.0)
    for k in range(9):
        p = lerp_pt(rug[3], rug[2], k / 8)
        cv.stroke([p, (p[0] - 3, p[1] + 9)], 1.2, hexcol("#7a5848"), taper=(0, 0.6))
    # Floor slab edge (diorama cut)
    for a, b, tone in ((FLOOR[3], FLOOR[2], hexcol("#201c24")), (FLOOR[2], FLOOR[1], hexcol("#15121a"))):
        edge = [a, b, (b[0], b[1] + 24), (a[0], a[1] + 24)]
        cv.wash(cv.poly_mask(edge), tone, rough=0.4, gran=0.5, shift=0)
        cv.outline(edge, 2.6)
    for a, b in ((LEFT_WALL[0], LEFT_WALL[3]), (RIGHT_WALL[1], RIGHT_WALL[2])):
        edge = [a, (a[0] + (10 if a[0] < 500 else -10), a[1]), (b[0] + (10 if b[0] < 500 else -10), b[1]), b]
    # Wall/floor and wall/wall ink lines
    cv.outline(LEFT_WALL, 3.4, closed=True)
    cv.outline(RIGHT_WALL, 3.4, closed=True)
    cv.line(TOP, (TOP[0], TOP[1] - WALL_H), 2.4)

    # ------------------------------------------------------------- mattress
    mb = floor_pt(0.32, 0.55)
    _box(cv, (mb[0], mb[1]), 96, 16, hexcol("#5a473a"), line=2.6, hatch=False)
    top, left, right = _box(cv, (mb[0], mb[1] - 16), 92, 26, hexcol("#c5bfb3"), line=2.6, shadow=False)
    # Rumpled blanket
    bl = [face_point([top[3], top[0], top[1], top[2]], 0.35, 0.0), face_point([top[3], top[0], top[1], top[2]], 1.0, 0.0),
          face_point([top[3], top[0], top[1], top[2]], 1.0, 1.0), face_point([top[3], top[0], top[1], top[2]], 0.35, 1.0)]
    blm = cv.poly_mask(bl)
    cv.wash(blm, hexcol("#414558"), rough=2.0, gran=0.6, pool=0.6)
    for k in range(5):
        a = lerp_pt(bl[0], bl[3], 0.15 + k * 0.17)
        b = lerp_pt(bl[1], bl[2], 0.1 + k * 0.18)
        mid = lerp_pt(a, b, 0.5)
        cv.stroke([a, (mid[0], mid[1] + rng.normal(0, 6)), b], 1.6, opacity=0.6, taper=(0.3, 0.4))
    cv.outline(bl, 2.2)
    # Pillow
    pq = [face_point([top[3], top[0], top[1], top[2]], 0.04, 0.2), face_point([top[3], top[0], top[1], top[2]], 0.3, 0.2),
          face_point([top[3], top[0], top[1], top[2]], 0.3, 0.8), face_point([top[3], top[0], top[1], top[2]], 0.04, 0.8)]
    cv.wash(cv.poly_mask(pq), hexcol("#e6e0d4"), rough=2.0, gran=0.4)
    cv.outline(pq, 2.0)
    cv.stroke([lerp_pt(pq[0], pq[1], 0.2), lerp_pt(pq[3], pq[2], 0.25)], 1.2, opacity=0.5)

    # --------------------------------------------------------------- fridge
    fb = floor_pt(0.95, 0.28)
    ftop, fleft, fright = _box(cv, fb, 62, 205, hexcol("#cfcbc2"), line=3.4)
    # Door seam + handle, rust and scuffs
    cv.line(face_point(fleft, 0, 0.3), face_point(fleft, 1, 0.3), 1.8, overshoot=0)
    cv.stroke([face_point(fleft, 0.85, 0.12), face_point(fleft, 0.85, 0.24)], 5.0, hexcol("#5a5c66"), taper=(0.05, 0.05))
    cv.stroke([face_point(fleft, 0.85, 0.36), face_point(fleft, 0.85, 0.55)], 5.0, hexcol("#5a5c66"), taper=(0.05, 0.05))
    flm = cv.poly_mask(fleft)
    for _ in range(4):
        u = rng.uniform(0.1, 0.9)
        cv.stroke([face_point(fleft, u, 0.85), face_point(fleft, u + 0.02, 1.0)], 4.0, hexcol("#7d5a43"), dry=0.6, opacity=0.4, taper=(0.5, 0), clip=flm)
    # Magnets
    for (u, v, c) in ((0.2, 0.08, ORANGE), (0.55, 0.15, hexcol("#3c6f8c")), (0.3, 0.6, hexcol("#5b8c4c"))):
        p = face_point(fleft, u, v)
        cv.paint(cv.ellipse_mask(p[0], p[1], 5, 6), c)
        cv.stroke([(p[0] - 5, p[1]), (p[0], p[1] - 6), (p[0] + 5, p[1]), (p[0], p[1] + 6), (p[0] - 5, p[1])], 1.2)
    # Rent notice
    note = quad(fleft, 0.22, 0.36, 0.62, 0.62)
    nm = cv.poly_mask(note)
    if rent_paid:
        cv.wash(nm, hexcol("#bdb7ab"), rough=0.6, gran=0.4, pool=0.4)
    else:
        _glow(cv, *face_point(fleft, 0.42, 0.49), 46, 46, 0.35)
        cv.wash(nm, ORANGE, rough=0.6, gran=0.6, pool=0.6)
    cv.outline(note, 2.0)
    for k in range(4):
        vv = 0.44 + k * 0.035
        cv.line(face_point(fleft, 0.27, vv), face_point(fleft, 0.27 + rng.uniform(0.2, 0.3), vv), 1.3, opacity=0.75, overshoot=0)
    hp = face_point(fleft, 0.42, 0.39)
    cv.paint(cv.ellipse_mask(hp[0], hp[1], 3, 3), INK)
    if rent_paid:
        st = quad(fleft, 0.3, 0.52, 0.56, 0.6)
        cv.wash(cv.poly_mask(st), hexcol("#3a6e4c"), opacity=0.85, rough=0.8, gran=0.7)
        cv.outline(st, 1.6, color=hexcol("#24452f"))
    else:
        cv.stroke([face_point(fleft, 0.28, 0.57), face_point(fleft, 0.5, 0.56)], 3.0, hexcol("#6b1f10"), taper=(0.1, 0.3))

    # ---------------------------------------------------------------- table
    tb = floor_pt(0.68, 0.62)
    leg_h = 64
    for du, dv in ((-1, 0), (1, 0), (0, 1)):
        lx, ly = tb[0] + du * 54, tb[1] + dv * 26 - 4
        cv.stroke([(lx, ly - leg_h), (lx, ly)], 6, hexcol("#4d382b"), taper=(0.0, 0.05), wobble=0.3)
        cv.stroke([(lx + 2, ly - leg_h), (lx + 2, ly)], 1.6, opacity=0.9, taper=(0, 0))
    cv.shadow(cv.poly_mask([(tb[0] - 60, tb[1]), (tb[0], tb[1] - 28), (tb[0] + 70, tb[1] + 4), (tb[0] + 10, tb[1] + 34)]), 0.55, 12)
    ttop, tleft, tright = _box(cv, (tb[0], tb[1] - leg_h), 64, 12, hexcol("#8a6446"), line=2.6, shadow=False, top_tone=hexcol("#a67a55"))
    # Wood grain
    tq = [ttop[3], ttop[0], ttop[1], ttop[2]]
    tm = cv.poly_mask(ttop)
    for k in range(6):
        cv.stroke([face_point(tq, 0.0, 0.1 + k * 0.15), face_point(tq, 1.0, 0.12 + k * 0.15)], 1.0, hexcol("#5a3d27"), opacity=0.5, clip=tm)
    # Desk lamp: warm cone of light
    lp = face_point(tq, 0.2, 0.3)
    _glow(cv, lp[0] + 20, lp[1] + 14, 120, 70, 0.32)
    cv.stroke([(lp[0], lp[1]), (lp[0] + 4, lp[1] - 46), (lp[0] + 24, lp[1] - 60)], 3.0)
    shade = [(lp[0] + 14, lp[1] - 70), (lp[0] + 38, lp[1] - 62), (lp[0] + 34, lp[1] - 48), (lp[0] + 12, lp[1] - 54)]
    cv.wash(cv.poly_mask(shade), hexcol("#3a3946"), rough=0.4)
    cv.outline(shade, 2.0)
    cv.paint(cv.ellipse_mask(lp[0] + 24, lp[1] - 50, 7, 4), hexcol("#fff0cf"))
    cv.paint(cv.ellipse_mask(lp[0], lp[1], 10, 4), hexcol("#2a2834"))
    # Coins, notepad, kopi cup
    for k in range(4):
        cp = face_point(tq, 0.55 + k * 0.08, 0.6 + (k % 2) * 0.12)
        cv.paint(cv.ellipse_mask(cp[0], cp[1], 6, 3), ORANGE_HI)
        cv.stroke([(cp[0] - 6, cp[1]), (cp[0], cp[1] - 3), (cp[0] + 6, cp[1]), (cp[0], cp[1] + 3), (cp[0] - 6, cp[1])], 1.0)
    pad = [face_point(tq, 0.45, 0.15), face_point(tq, 0.75, 0.15), face_point(tq, 0.75, 0.45), face_point(tq, 0.45, 0.45)]
    cv.wash(cv.poly_mask(pad), PAPER, rough=0.4)
    cv.outline(pad, 1.6)
    for k in range(3):
        cv.line(lerp_pt(pad[0], pad[3], 0.3 + k * 0.2), lerp_pt(pad[1], pad[2], 0.3 + k * 0.2), 0.9, opacity=0.6, overshoot=0)
    cup = face_point(tq, 0.85, 0.35)
    cv.wash(cv.poly_mask([(cup[0] - 9, cup[1] - 18), (cup[0] + 9, cup[1] - 18), (cup[0] + 7, cup[1]), (cup[0] - 7, cup[1])]), hexcol("#e6dfd1"), rough=0.3)
    cv.paint(cv.ellipse_mask(cup[0], cup[1] - 18, 9, 3.5), hexcol("#4a2f1e"))
    cv.outline([(cup[0] - 9, cup[1] - 18), (cup[0] + 9, cup[1] - 18), (cup[0] + 7, cup[1]), (cup[0] - 7, cup[1])], 1.6)
    for k in range(2):
        cv.stroke([(cup[0] - 3 + k * 6, cup[1] - 24), (cup[0] + k * 6, cup[1] - 36), (cup[0] - 4 + k * 6, cup[1] - 48)], 2.0, hexcol("#cfcad6"), dry=0.6, opacity=0.45)

    # ------------------------------------------------------------------ Ren
    feet = floor_pt(0.47, 0.82)
    k = 1.75
    with cv.xf(k, feet[0] - 48 * k, feet[1] - 112 * k):
        tokens.draw_ren(cv)

    # ------------------------------------------------------------- finish
    # Night vignette: the room falls off into shadow toward the corners.
    yy, xx = np.mgrid[0 : cv.H, 0 : cv.W].astype(np.float32)
    dx = (xx / cv.W - 0.5) * 1.6
    dy = (yy / cv.H - 0.55) * 1.6
    vig = smoothstep(0.55, 1.2, np.sqrt(dx * dx + dy * dy))
    cv.multiply(vig * 0.75, hexcol("#0d0c12"))
    cv.grain(0.12)
    return cv.image()
