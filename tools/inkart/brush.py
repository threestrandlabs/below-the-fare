"""Procedural ink-and-wash brush engine.

Everything is drawn on a supersampled float canvas and downsampled at the end,
so edges are smooth instead of pixel-stepped. Primitives imitate real media:

* ``wash``   - watercolour/ink wash: granulated pigment, ragged edges, pooled
               (darker) rims and soft blooms.
* ``stroke`` - brush/nib line: tapered ends, pressure swell, hand wobble and
               dry-brush breaks.
* ``hatch``  - pen hatching clipped to a region, with uneven line lengths.
* ``splatter`` and ``grain`` - ink spatter and paper tooth.

All randomness is seeded, so regenerating art is deterministic.
"""

from __future__ import annotations

import contextlib
import math

import numpy as np
from PIL import Image, ImageDraw

SS = 4  # supersampling factor


def hexcol(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


INK = hexcol("#17141b")
INK_WARM = hexcol("#1d1715")
PAPER = hexcol("#e9e2d2")
ORANGE = hexcol("#e8792b")
ORANGE_HI = hexcol("#f7a35e")
ORANGE_DEEP = hexcol("#a9481a")


# --------------------------------------------------------------------------- noise


def _resize_f(arr: np.ndarray, w: int, h: int) -> np.ndarray:
    img = Image.fromarray(arr.astype(np.float32), mode="F")
    return np.asarray(img.resize((w, h), Image.BICUBIC), dtype=np.float32)


def value_noise(w: int, h: int, cell: float, rng: np.random.Generator) -> np.ndarray:
    gw = max(2, int(math.ceil(w / cell)) + 2)
    gh = max(2, int(math.ceil(h / cell)) + 2)
    grid = rng.random((gh, gw), dtype=np.float32)
    big = _resize_f(grid, int(gw * cell), int(gh * cell))
    ox = int(rng.integers(0, max(1, big.shape[1] - w)))
    oy = int(rng.integers(0, max(1, big.shape[0] - h)))
    return np.clip(big[oy : oy + h, ox : ox + w], 0.0, 1.0)


def fbm(w: int, h: int, cell: float, rng: np.random.Generator, octaves: int = 4) -> np.ndarray:
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for _ in range(octaves):
        out += amp * value_noise(w, h, max(1.0, cell), rng)
        total += amp
        amp *= 0.5
        cell *= 0.5
    return out / total


def white(w: int, h: int, rng: np.random.Generator) -> np.ndarray:
    return rng.random((h, w), dtype=np.float32)


# --------------------------------------------------------------------------- blur


def _box1d(a: np.ndarray, r: int, axis: int) -> np.ndarray:
    if r <= 0:
        return a
    pad = [(0, 0), (0, 0)]
    pad[axis] = (r + 1, r)
    p = np.pad(a, pad, mode="edge")
    c = np.cumsum(p, axis=axis, dtype=np.float64)
    if axis == 0:
        res = (c[2 * r + 1 :, :] - c[: -2 * r - 1, :]) / (2 * r + 1)
    else:
        res = (c[:, 2 * r + 1 :] - c[:, : -2 * r - 1]) / (2 * r + 1)
    return res.astype(np.float32)


def blur(a: np.ndarray, radius: float) -> np.ndarray:
    """Approximate gaussian blur via three box passes."""
    r = int(round(radius / 1.7))
    if r <= 0:
        return a
    for _ in range(3):
        a = _box1d(_box1d(a, r, 0), r, 1)
    return a


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# --------------------------------------------------------------------------- geometry


def catmull(points: list[tuple[float, float]], samples: int = 8) -> list[tuple[float, float]]:
    if len(points) < 3:
        return list(points)
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = (np.array(pts[j], np.float64) for j in (i - 1, i, i + 1, i + 2))
        for s in range(samples):
            t = s / samples
            t2, t3 = t * t, t * t * t
            q = 0.5 * (
                2 * p1
                + (-p0 + p2) * t
                + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                + (-p0 + 3 * p1 - 3 * p2 + p3) * t3
            )
            out.append((float(q[0]), float(q[1])))
    out.append(points[-1])
    return out


def resample(points: list[tuple[float, float]], step: float) -> np.ndarray:
    p = np.asarray(points, np.float64)
    if len(p) < 2:
        return p
    seg = np.linalg.norm(np.diff(p, axis=0), axis=1)
    L = np.concatenate([[0.0], np.cumsum(seg)])
    total = L[-1]
    if total <= 1e-6:
        return p[:1]
    n = max(2, int(total / step) + 1)
    d = np.linspace(0.0, total, n)
    x = np.interp(d, L, p[:, 0])
    y = np.interp(d, L, p[:, 1])
    return np.stack([x, y], axis=1)


# --------------------------------------------------------------------------- canvas


class Canvas:
    """Supersampled straight-alpha RGBA float canvas. Coordinates are in
    *output* pixels; the canvas multiplies by self.ss internally."""

    def __init__(
        self, w: int, h: int, seed: int = 1, bg: np.ndarray | None = None, bg_alpha: float = 0.0, ss: int = SS
    ):
        self.ss = ss
        self.w, self.h = w, h
        self.W, self.H = w * ss, h * ss
        self.rng = np.random.default_rng(seed)
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)
        if bg is not None:
            self.rgb[:] = bg
            self.a[:] = bg_alpha
        # Drawing transform (scale + offset) so figure code can be reused at any size.
        self.k, self.ox, self.oy = 1.0, 0.0, 0.0
        # Shared paper-tooth field: pigment settles into the same grain everywhere.
        self.tooth = fbm(self.W, self.H, 3.0 * self.ss, self.rng, 3) * 0.55 + white(self.W, self.H, self.rng) * 0.45

    # -- transform ----------------------------------------------------------

    @contextlib.contextmanager
    def xf(self, k: float, ox: float, oy: float):
        """Draw subsequent shapes scaled by ``k`` and offset by (ox, oy)."""
        old = (self.k, self.ox, self.oy)
        self.k, self.ox, self.oy = old[0] * k, old[1] + ox * old[0], old[2] + oy * old[0]
        try:
            yield self
        finally:
            self.k, self.ox, self.oy = old

    def T(self, pts):
        return [(self.ox + x * self.k, self.oy + y * self.k) for x, y in pts]

    # -- masks --------------------------------------------------------------

    def poly_mask(self, pts, closed: bool = True) -> np.ndarray:
        img = Image.new("L", (self.W, self.H), 0)
        d = ImageDraw.Draw(img)
        sp = [(x * self.ss, y * self.ss) for x, y in self.T(pts)]
        if len(sp) >= 3:
            d.polygon(sp, fill=255)
        return np.asarray(img, np.float32) / 255.0

    def ellipse_mask(self, cx, cy, rx, ry) -> np.ndarray:
        (cx, cy), = self.T([(cx, cy)])
        rx, ry = rx * self.k, ry * self.k
        img = Image.new("L", (self.W, self.H), 0)
        ImageDraw.Draw(img).ellipse(
            [(cx - rx) * self.ss, (cy - ry) * self.ss, (cx + rx) * self.ss, (cy + ry) * self.ss], fill=255
        )
        return np.asarray(img, np.float32) / 255.0

    def noise(self, cell: float, octaves: int = 4) -> np.ndarray:
        return fbm(self.W, self.H, cell * self.ss, self.rng, octaves)

    # -- compositing --------------------------------------------------------

    def _bbox(self, alpha: np.ndarray, margin: int = 0):
        rows = np.any(alpha > 1e-4, axis=1)
        cols = np.any(alpha > 1e-4, axis=0)
        if not rows.any():
            return None
        y0, y1 = np.argmax(rows), len(rows) - np.argmax(rows[::-1])
        x0, x1 = np.argmax(cols), len(cols) - np.argmax(cols[::-1])
        return (max(0, y0 - margin), min(self.H, y1 + margin), max(0, x0 - margin), min(self.W, x1 + margin))

    def paint(self, alpha: np.ndarray, color, region=None) -> None:
        """Composite ``color`` (rgb or field) over the canvas with ``alpha``.

        ``alpha`` is full-canvas unless ``region`` (y0, y1, x0, x1) is given, in
        which case ``alpha``/``color`` are already cropped to it."""
        if region is None:
            region = self._bbox(alpha)
            if region is None:
                return
            y0, y1, x0, x1 = region
            alpha = alpha[y0:y1, x0:x1]
            col = np.asarray(color, np.float32)
            if col.ndim == 3:
                col = col[y0:y1, x0:x1]
        else:
            y0, y1, x0, x1 = region
            col = np.asarray(color, np.float32)
        alpha = np.clip(alpha, 0.0, 1.0)
        a0 = self.a[y0:y1, x0:x1]
        rgb0 = self.rgb[y0:y1, x0:x1]
        out_a = alpha + a0 * (1.0 - alpha)
        safe = np.where(out_a > 1e-6, out_a, 1.0)
        al = alpha[..., None]
        self.rgb[y0:y1, x0:x1] = (col * al + rgb0 * (a0 * (1.0 - alpha))[..., None]) / safe[..., None]
        self.a[y0:y1, x0:x1] = out_a

    def multiply(self, alpha: np.ndarray, color, region=None) -> None:
        """Glaze: darken existing pigment like a transparent wash (keeps alpha)."""
        col = np.asarray(color, np.float32)
        if region is None:
            region = self._bbox(alpha)
            if region is None:
                return
            y0, y1, x0, x1 = region
            alpha = alpha[y0:y1, x0:x1]
            if col.ndim == 3:
                col = col[y0:y1, x0:x1]
        y0, y1, x0, x1 = region
        al = np.clip(alpha, 0.0, 1.0)[..., None]
        rgb0 = self.rgb[y0:y1, x0:x1]
        self.rgb[y0:y1, x0:x1] = rgb0 * (1.0 - al) + rgb0 * col * al

    def erase(self, alpha: np.ndarray) -> None:
        self.a = self.a * (1.0 - np.clip(alpha, 0, 1))

    # -- media --------------------------------------------------------------

    def wash(
        self,
        mask: np.ndarray,
        color,
        opacity: float = 1.0,
        rough: float = 0.9,
        gran: float = 0.35,
        pool: float = 0.35,
        bloom: float = 0.0,
        vary: float = 0.22,
        glaze: bool = False,
        grad: tuple | None = None,
        shift: float = 0.6,
    ) -> np.ndarray:
        """Ink/watercolour wash inside ``mask``. Returns the final coverage.

        ``grad`` = ((dx, dy), amount): darken along a direction (e.g. walls
        darker toward the ground). ``shift`` nudges the wash slightly out of
        register with the ink line, as a hand-laid wash would be."""
        col = np.asarray(color, np.float32)
        ss = self.ss
        margin = int((rough * 3.0 + 2.2 * 3.0 + abs(shift) * 4.0 + 3.0) * ss)
        reg = self._bbox(mask, margin)
        if reg is None:
            return np.zeros_like(mask)
        y0, y1, x0, x1 = reg
        h, w = y1 - y0, x1 - x0
        mask = mask[y0:y1, x0:x1]
        if shift > 0:
            sx = int(round(self.rng.normal(0, shift) * ss))
            sy = int(round(self.rng.normal(0, shift) * ss))
            mask = np.roll(np.roll(mask, sx, axis=1), sy, axis=0)
        # Ragged, slightly bled edge.
        soft = blur(mask, rough * ss)
        edge_n = fbm(w, h, 6.0 * ss, self.rng, 3)
        m = smoothstep(0.38, 0.62, soft + (edge_n - 0.5) * 0.35 * min(1.0, rough))
        m = np.minimum(m, smoothstep(0.0, 0.25, blur(mask, 0.6 * ss) + 0.02))
        # Pigment pools and darkens toward the rim of the wet area.
        inner = blur(m, 2.2 * ss)
        rim = np.clip(m - inner, 0.0, 1.0) * 3.2
        # Uneven density across the wash + granulation into the paper tooth.
        body = fbm(w, h, 18.0 * ss, self.rng, 4)
        g = self.tooth[y0:y1, x0:x1]
        density = 1.0 + (body - 0.5) * vary * 2.0 + (g - 0.5) * gran + rim * pool
        if bloom > 0:
            bl = smoothstep(0.55, 0.8, fbm(w, h, 10.0 * ss, self.rng, 3))
            density -= bl * bloom
        if grad is not None:
            (gx, gy), amt = grad
            ys, xs = np.nonzero(m > 0.05)
            if len(xs):
                yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
                proj = xx * gx + yy * gy
                pv = proj[ys, xs]
                lo, hi = float(pv.min()), float(pv.max())
                tt = np.clip((proj - lo) / max(1.0, hi - lo), 0.0, 1.0)
                density = density + tt * amt
        shade = np.clip(1.0 - (density - 1.0) * 0.6, 0.35, 1.3)[..., None]
        field = np.clip(col * shade, 0.0, 1.0)
        a = m * opacity * np.clip(0.88 + (g - 0.5) * gran * 0.5 + rim * 0.25, 0.0, 1.0)
        if glaze:
            self.multiply(a, field, reg)
        else:
            self.paint(a, field, reg)
        full = np.zeros((self.H, self.W), np.float32)
        full[y0:y1, x0:x1] = m
        return full

    def stroke(
        self,
        pts,
        width: float,
        color=INK,
        taper: tuple[float, float] = (0.25, 0.3),
        pressure: float = 0.25,
        wobble: float = 0.35,
        dry: float = 0.0,
        opacity: float = 1.0,
        smooth: bool = True,
        clip: np.ndarray | None = None,
    ) -> None:
        """Variable-width brush line through ``pts`` (output-pixel coords)."""
        if len(pts) < 2:
            return
        pts = self.T(pts)
        width *= self.k
        wobble *= self.k
        path = catmull(list(pts), 10) if smooth and len(pts) > 2 else list(pts)
        p = resample(path, 0.6)
        n = len(p)
        if n < 2:
            return
        t = np.linspace(0.0, 1.0, n)
        # Hand wobble perpendicular to the path.
        tang = np.gradient(p, axis=0)
        tl = np.linalg.norm(tang, axis=1, keepdims=True)
        tang = tang / np.maximum(tl, 1e-6)
        norm = np.stack([-tang[:, 1], tang[:, 0]], axis=1)
        k = max(2, n // 25)
        wob = np.interp(np.arange(n), np.linspace(0, n - 1, k), self.rng.normal(0, 1, k))
        p = p + norm * (wob * wobble)[:, None]
        # Width profile: taper in / out, pressure swell.
        a, b = taper
        prof = np.ones(n)
        if a > 0:
            prof *= np.clip(t / a, 0.0, 1.0) ** 0.6
        if b > 0:
            prof *= np.clip((1.0 - t) / b, 0.0, 1.0) ** 0.6
        kp = max(2, n // 40)
        press = np.interp(np.arange(n), np.linspace(0, n - 1, kp), self.rng.normal(0, 1, kp))
        r = (width * 0.5) * np.maximum(0.08, prof) * (1.0 + press * pressure)
        r = np.maximum(r, 0.18)
        left = (p + norm * r[:, None]) * self.ss
        right = (p - norm * r[:, None]) * self.ss
        poly = [tuple(q) for q in left] + [tuple(q) for q in right[::-1]]
        img = Image.new("L", (self.W, self.H), 0)
        d = ImageDraw.Draw(img)
        d.polygon(poly, fill=255)
        # Round-ish blunt caps where the stroke is still wide.
        for idx in (0, n - 1):
            rr = r[idx] * self.ss
            if rr > self.ss * 0.6:
                cx, cy = p[idx] * self.ss
                d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=255)
        allp = np.concatenate([left, right], axis=0)
        pad = int(np.max(r) * self.ss) + 4
        x0 = max(0, int(allp[:, 0].min()) - pad)
        x1 = min(self.W, int(allp[:, 0].max()) + pad)
        y0 = max(0, int(allp[:, 1].min()) - pad)
        y1 = min(self.H, int(allp[:, 1].max()) + pad)
        if x1 <= x0 or y1 <= y0:
            return
        m = np.asarray(img, np.float32)[y0:y1, x0:x1] / 255.0
        g = self.tooth[y0:y1, x0:x1]
        if dry > 0:
            # Dry brush: bristles skip across the paper tooth.
            streak = g * 0.6 + fbm(x1 - x0, y1 - y0, 1.2 * self.ss, self.rng, 2) * 0.4
            thr = 0.2 + dry * 0.3
            m *= smoothstep(thr - 0.06, thr + 0.06, streak)
        if clip is not None:
            m *= clip[y0:y1, x0:x1]
        self.paint(m * opacity * np.clip(0.9 + (g - 0.5) * 0.25, 0, 1), color, (y0, y1, x0, x1))

    def line(self, p0, p1, width: float, color=INK, **kw) -> None:
        """Straight inked line with slight overshoot, like comic inking."""
        p0 = np.asarray(p0, float)
        p1 = np.asarray(p1, float)
        d = p1 - p0
        L = float(np.linalg.norm(d))
        if L < 1e-3:
            return
        u = d / L
        over = kw.pop("overshoot", min(1.6, L * 0.06))
        a = p0 - u * over * self.rng.random()
        b = p1 + u * over * self.rng.random()
        mid = (a + b) / 2 + np.array([-u[1], u[0]]) * self.rng.normal(0, 0.25)
        kw.setdefault("taper", (0.12, 0.18))
        kw.setdefault("wobble", 0.18)
        self.stroke([tuple(a), tuple(mid), tuple(b)], width, color, **kw)

    def outline(self, pts, width: float, color=INK, closed: bool = True, heavy_side=None, **kw) -> None:
        """Ink each edge as its own stroke. ``heavy_side`` (vector) thickens
        edges whose outward normal faces it - weight on the shadow side."""
        pts = [tuple(map(float, q)) for q in pts]
        segs = list(zip(pts, pts[1:] + pts[:1])) if closed else list(zip(pts, pts[1:]))
        c = np.mean(np.asarray(pts), axis=0)
        for a, b in segs:
            w = width
            if heavy_side is not None:
                mid = (np.asarray(a) + np.asarray(b)) / 2
                out = mid - c
                nrm = np.linalg.norm(out)
                if nrm > 0:
                    f = float(np.dot(out / nrm, np.asarray(heavy_side, float)))
                    w = width * (1.0 + 0.6 * max(0.0, f))
            self.line(a, b, w, color, **kw)

    def hatch(
        self,
        region: np.ndarray,
        angle_deg: float,
        spacing: float,
        width: float = 0.7,
        color=INK,
        opacity: float = 0.85,
        jitter: float = 0.35,
        gaps: float = 0.15,
        density_field: np.ndarray | None = None,
    ) -> None:
        """Pen hatching across ``region`` (a coverage mask)."""
        spacing *= self.k
        width *= self.k
        ys, xs = np.nonzero(region > 0.05)
        if len(xs) == 0:
            return
        x0, x1 = xs.min() / self.ss, xs.max() / self.ss
        y0, y1 = ys.min() / self.ss, ys.max() / self.ss
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        R = math.hypot(x1 - x0, y1 - y0) / 2 + 4
        ang = math.radians(angle_deg)
        u = np.array([math.cos(ang), math.sin(ang)])
        v = np.array([-u[1], u[0]])
        img = Image.new("L", (self.W, self.H), 0)
        d = ImageDraw.Draw(img)
        off = -R
        while off <= R:
            o = off + self.rng.normal(0, spacing * jitter * 0.3)
            # Each hatch line starts/stops a little irregularly.
            s0 = -R + self.rng.random() * R * gaps * 2
            s1 = R - self.rng.random() * R * gaps * 2
            base = np.array([cx, cy]) + v * o
            a = base + u * s0
            b = base + u * s1
            n = 6
            ts = np.linspace(0, 1, n)
            line_pts = a[None, :] + (b - a)[None, :] * ts[:, None]
            line_pts += v[None, :] * self.rng.normal(0, 0.18, n)[:, None]
            ww = max(0.3, width * (0.75 + self.rng.random() * 0.5))
            d.line([(q[0] * self.ss, q[1] * self.ss) for q in line_pts], fill=255, width=max(1, int(round(ww * self.ss))))
            off += spacing * (0.85 + self.rng.random() * 0.3)
        reg = self._bbox(region, int(3 * self.ss))
        if reg is None:
            return
        ry0, ry1, rx0, rx1 = reg
        m = np.asarray(img, np.float32)[ry0:ry1, rx0:rx1] / 255.0
        m = blur(m, 0.35 * self.ss) * 1.15
        rc = region[ry0:ry1, rx0:rx1]
        nz = fbm(rx1 - rx0, ry1 - ry0, 5.0 * self.ss, self.rng, 2)
        edge = smoothstep(0.2, 0.7, blur(rc, 0.8 * self.ss) + (nz - 0.5) * 0.5)
        m *= edge
        if density_field is not None:
            m *= density_field[ry0:ry1, rx0:rx1]
        self.paint(np.clip(m, 0, 1) * opacity, color, reg)

    def crosshatch(self, region, angle, spacing, width=0.7, color=INK, opacity=0.8, layers=2, **kw):
        for i in range(layers):
            self.hatch(region, angle + i * 62.0, spacing * (1.0 + i * 0.15), width, color, opacity * (1.0 - i * 0.15), **kw)

    def splatter(self, cx, cy, spread, count, rmin=0.3, rmax=1.4, color=INK, opacity=0.9, region=None):
        (cx, cy), = self.T([(cx, cy)])
        spread, rmin, rmax = spread * self.k, rmin * self.k, rmax * self.k
        img = Image.new("L", (self.W, self.H), 0)
        d = ImageDraw.Draw(img)
        for _ in range(count):
            ang = self.rng.random() * math.tau
            dist = abs(self.rng.normal(0, spread))
            x = (cx + math.cos(ang) * dist) * self.ss
            y = (cy + math.sin(ang) * dist * 0.6) * self.ss
            r = (rmin + (rmax - rmin) * self.rng.random() ** 2.5) * self.ss
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        m = np.asarray(img, np.float32) / 255.0
        if region is not None:
            m *= region
        self.paint(m * opacity, color)

    def shadow(self, mask: np.ndarray, opacity: float = 0.5, soft: float = 2.5, color=INK) -> None:
        """Soft, slightly ragged contact shadow."""
        reg = self._bbox(mask, int(soft * 3.5 * self.ss) + 2)
        if reg is None:
            return
        y0, y1, x0, x1 = reg
        m = blur(mask[y0:y1, x0:x1], soft * self.ss)
        m = m * (0.85 + (fbm(x1 - x0, y1 - y0, 6.0 * self.ss, self.rng, 2) - 0.5) * 0.4)
        self.paint(np.clip(m, 0, 1) * opacity, color, reg)

    def grain(self, amount: float = 0.08) -> None:
        """Final paper tooth over painted areas."""
        g = (self.tooth - 0.5)[..., None]
        self.rgb = np.clip(self.rgb * (1.0 + g * amount * 2.0), 0.0, 1.0)

    # -- output -------------------------------------------------------------

    def image(self) -> Image.Image:
        """Downsample with premultiplied alpha (no dark fringes)."""
        a = np.clip(self.a, 0, 1)
        pm = np.concatenate([self.rgb * a[..., None], a[..., None]], axis=2)
        pm8 = (np.clip(pm, 0, 1) * 65535).astype(np.uint16)
        chans = []
        for c in range(4):
            ch = Image.fromarray(pm8[..., c].astype(np.float32) / 65535.0, mode="F")
            chans.append(np.asarray(ch.resize((self.w, self.h), Image.BOX), np.float32))
        pmo = np.stack(chans, axis=2)
        ao = np.clip(pmo[..., 3], 0, 1)
        rgb = np.where(ao[..., None] > 1e-4, pmo[..., :3] / np.maximum(ao[..., None], 1e-4), 0.0)
        out = np.concatenate([np.clip(rgb, 0, 1), ao[..., None]], axis=2)
        return Image.fromarray((out * 255 + 0.5).astype(np.uint8), mode="RGBA")


def mix(a, b, t):
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t
