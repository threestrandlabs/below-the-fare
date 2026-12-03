"""Boot splash and app icon: Ren under a streetlamp in the rain, with the title
brushed in orange ink. Used by Godot's boot splash (desktop and the web loader).

The title is rasterised from a bold system sans (Inter, falling back to DejaVu)
and then inked with the brush engine, so it shares the cards' wash texture."""

from __future__ import annotations

import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from brush import INK, ORANGE, ORANGE_DEEP, ORANGE_HI, PAPER, Canvas, blur, hexcol

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BG = hexcol("#121117")  # matches application/boot_splash/bg_color
SIZE = 720
FONTS = (
    "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
)


def _font(px: int) -> ImageFont.FreeTypeFont:
    for path in FONTS:
        if os.path.exists(path):
            return ImageFont.truetype(path, px)
    return ImageFont.load_default()


def _text_mask(cv: Canvas, text: str, cx: float, cy: float, px: int, spacing: float = 0.0) -> np.ndarray:
    """Centred text as a canvas-resolution mask (letter spacing in output px)."""
    font = _font(px * cv.ss)
    img = Image.new("L", (cv.W, cv.H), 0)
    d = ImageDraw.Draw(img)
    widths = [d.textlength(ch, font=font) for ch in text]
    total = sum(widths) + spacing * cv.ss * (len(text) - 1)
    x = cx * cv.ss - total / 2
    for ch, w in zip(text, widths):
        d.text((x, cy * cv.ss), ch, font=font, fill=255, anchor="lm")
        x += w + spacing * cv.ss
    return np.asarray(img, np.float32) / 255.0


def build_splash() -> Image.Image:
    cv = Canvas(SIZE, SIZE, seed=901, bg=BG, bg_alpha=1.0, ss=2)
    full = cv.poly_mask([(0, 0), (SIZE, 0), (SIZE, SIZE), (0, SIZE)])
    cv.wash(full, hexcol("#232a3a"), opacity=0.55, rough=1.0, vary=0.6, bloom=0.5, grad=((0, -1), 0.5), shift=0)
    # Streetlamp glow behind Ren.
    cv.paint(blur(cv.ellipse_mask(SIZE / 2, 230, 230, 200), 60 * cv.ss) * 0.42, ORANGE)
    cv.paint(blur(cv.ellipse_mask(SIZE / 2, 150, 70, 60), 30 * cv.ss) * 0.4, ORANGE_HI)
    for _ in range(140):
        x = cv.rng.random() * (SIZE + 80) - 40
        y = cv.rng.random() * SIZE * 0.8
        ln = 14 + cv.rng.random() * 26
        cv.stroke([(x, y), (x - ln * 0.25, y + ln)], 1.1, hexcol("#c9d3e6"), opacity=0.2, wobble=0.05)
    # Wet road with lamp reflections.
    road = blur(cv.poly_mask([(0, 470), (SIZE, 470), (SIZE, SIZE), (0, SIZE)]), 30 * cv.ss)
    cv.wash(road, hexcol("#0e0d12"), opacity=0.8, rough=1.0, vary=0.4, shift=0)
    cv.paint(blur(cv.ellipse_mask(SIZE / 2, 492, 150, 10), 10 * cv.ss) * 0.35, ORANGE)

    # Title, inked: dark under-stroke, then orange wash.
    title = _text_mask(cv, "BELOW THE FARE", SIZE / 2, 560, 64, spacing=3)
    cv.wash(np.clip(blur(title, 3 * cv.ss) * 1.6, 0, 1), INK, opacity=0.9, rough=0.4, shift=0)
    cv.wash(title, ORANGE, opacity=1.0, rough=0.8, vary=0.35, gran=0.5, pool=0.6, shift=0)
    cv.wash(title, ORANGE_DEEP, opacity=0.35, rough=1.2, grad=((0, 1), 0.8), shift=0)
    sub = _text_mask(cv, "NIGHT SHIFT", SIZE / 2, 618, 22, spacing=8)
    cv.wash(sub, PAPER, opacity=0.85, rough=0.6, shift=0)
    for side in (-1, 1):
        x0 = SIZE / 2 + side * 110
        cv.stroke([(x0, 618), (x0 + side * 90, 619)], 1.6, ORANGE, opacity=0.7, taper=(0.1, 0.8))
    cv.grain(0.08)
    img = cv.image()

    # Ren's portrait, feathered into the lamp light.
    ren = Image.open(os.path.join(ROOT, "assets/portraits/ren_neutral.png")).convert("RGBA").resize((400, 400))
    feather = Image.new("L", ren.size, 0)
    ImageDraw.Draw(feather).ellipse([30, 10, 370, 470], fill=255)
    feather = feather.filter(ImageFilter.GaussianBlur(30))
    fade = np.clip((400 - np.arange(400, dtype=np.float32)) / 110.0, 0, 1)[:, None]
    feather = Image.fromarray((np.asarray(feather, np.float32) * fade).astype(np.uint8))
    ren.putalpha(Image.fromarray((np.asarray(ren.getchannel("A"), np.float32) * np.asarray(feather, np.float32)
                                  / 255.0).astype(np.uint8)))
    img.alpha_composite(ren, ((SIZE - 400) // 2, 70))
    return _vignette(img)


def _vignette(img: Image.Image) -> Image.Image:
    """Fade the edges into the splash background colour so letterboxing is seamless."""
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.maximum(np.abs(xx / w - 0.5), np.abs(yy / h - 0.5)) * 2.0
    t = np.clip((d - 0.82) / 0.18, 0, 1)[..., None]
    arr = np.asarray(img.convert("RGB"), np.float32) / 255.0
    arr = arr * (1 - t) + BG[None, None, :] * t
    return Image.fromarray((arr * 255 + 0.5).astype(np.uint8), "RGB")


def build_icon() -> Image.Image:
    ren = Image.open(os.path.join(ROOT, "assets/portraits/ren_neutral.png")).convert("RGBA")
    w, h = ren.size
    crop = ren.crop((int(w * 0.18), int(h * 0.04), int(w * 0.82), int(h * 0.68))).resize((256, 256))
    bg = Image.new("RGBA", (256, 256), tuple(int(c * 255) for c in BG) + (255,))
    bg.alpha_composite(crop)
    ring = Image.new("L", (256, 256), 0)
    ImageDraw.Draw(ring).rounded_rectangle([0, 0, 255, 255], radius=48, fill=255)
    bg.putalpha(ring)
    d = ImageDraw.Draw(bg)
    d.rounded_rectangle([3, 3, 252, 252], radius=46, outline=tuple(int(c * 255) for c in ORANGE), width=6)
    return bg
