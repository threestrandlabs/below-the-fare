"""2:1 isometric helpers built on the ink brush engine.

Light comes from the upper-left: top faces lightest, left faces mid, right
faces darkest and hatched. Outlines are heavier on the shadow side.
"""

from __future__ import annotations

import numpy as np

from brush import INK, Canvas, mix

HEAVY = (0.55, 0.85)  # outward direction that gets heavier ink (lower-right)


def diamond(cx, cy, hw, hh):
    return [(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)]


def box_faces(cx, cy, hw, hh, height):
    """Faces of an iso box whose *base* diamond is centred on (cx, cy)."""
    top = diamond(cx, cy - height, hw, hh)
    left = [(cx - hw, cy - height), (cx, cy + hh - height), (cx, cy + hh), (cx - hw, cy)]
    right = [(cx, cy + hh - height), (cx + hw, cy - height), (cx + hw, cy), (cx, cy + hh)]
    return top, left, right


def lerp_pt(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def face_point(face, u, v):
    """Bilinear point on a quad face: u along first edge (0->1), v down (0->3)."""
    p0, p1, p2, p3 = face
    top = lerp_pt(p0, p1, u)
    bot = lerp_pt(p3, p2, u)
    return lerp_pt(top, bot, v)


def ink_box(
    cv: Canvas,
    cx,
    cy,
    hw,
    hh,
    height,
    tone,
    line=2.0,
    hatch_right=True,
    hatch_left=False,
    shadow=True,
    top_tone=None,
    gran=0.6,
):
    """Draw a complete inked iso box. ``tone`` is the base wash colour."""
    tone = np.asarray(tone, np.float32)
    top, left, right = box_faces(cx, cy, hw, hh, height)
    if shadow:
        sh = cv.poly_mask(
            [
                (cx - hw * 0.9, cy + 2),
                (cx + hw * 0.15, cy + hh + 6),
                (cx + hw * 1.35, cy + hh * 0.45 + 3),
                (cx + hw * 0.6, cy - hh * 0.2),
            ]
        )
        cv.shadow(sh, 0.55, 3.0)
    t_col = top_tone if top_tone is not None else mix(tone, np.ones(3), 0.28)
    l_col = tone
    r_col = mix(tone, INK, 0.58)
    mt = cv.poly_mask(top)
    ml = cv.poly_mask(left)
    mr = cv.poly_mask(right)
    cv.wash(ml, l_col, rough=0.7, gran=gran, pool=0.55, grad=((0, 1), 0.35))
    cv.wash(mr, r_col, rough=0.7, gran=gran, pool=0.6, grad=((0, 1), 0.4))
    cv.wash(mt, t_col, rough=0.7, gran=gran * 0.8, pool=0.45, grad=((1, 1), 0.2))
    if hatch_right and height > 3:
        cv.hatch(mr, -63.0, 2.6, 0.55, opacity=0.55)
    if hatch_left and height > 3:
        cv.hatch(ml, 63.0, 3.6, 0.45, opacity=0.35)
    # Inked silhouette + interior edges.
    sil = [top[0], top[1], right[2], right[3], left[3], left[0]]
    cv.outline(sil, line, heavy_side=HEAVY)
    cv.line(top[2], right[3], line * 0.7)
    cv.line(top[3], top[2], line * 0.55)
    cv.line(top[2], top[1], line * 0.55)
    return top, left, right
