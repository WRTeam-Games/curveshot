"""Builds the branding images from the emblem (assets/branding/logo.png):

- assets/branding/logo_foreground.png: the emblem cut out of its black
  background (used on the title screen and for adaptive icons)
- assets/branding/logo_background.png: the plain night background
- web/og-image.png: the 1200x630 picture shown in link previews
- web/favicon.png and web/icons/apple-touch-icon.png

The emblem never contains text. The link-preview card sets the game's
name beside it as separate text, the same way the title screen does.

Run from the repo root:  python3 tool/branding/make_share_image.py
Needs Pillow and NumPy. Uses only the game's own emblem and the bundled
Orbitron font.
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LOGO = ROOT / "assets/branding/logo.png"
FONT = ROOT / "assets/fonts/Orbitron-Variable.ttf"
OUT = ROOT / "web/og-image.png"

W, H = 1200, 630
NIGHT = (3, 2, 12)
ICE = (0, 229, 255)
PINK = (255, 46, 166)
GOLD = (255, 210, 63)
WHITE = (244, 246, 255)
MUTED = (150, 160, 215)


def font(size, weight):
    f = ImageFont.truetype(str(FONT), size)
    try:
        f.set_variation_by_axes([weight])
    except OSError:
        pass
    return f


def cut_out(rgb):
    """Turns a neon-on-black image into RGBA: brightness becomes alpha."""
    a = np.asarray(rgb).astype(np.float32) / 255
    alpha = np.clip((a.max(axis=2) - 0.06) / 0.94, 0, 1)
    safe = np.maximum(alpha[..., None], 1e-4)
    colour = np.clip(np.where(alpha[..., None] > 1e-4, a / safe, 0), 0, 1)
    rgba = np.dstack([colour, alpha]) * 255
    return Image.fromarray(rgba.astype(np.uint8))


def add_glow(base, layer, radius):
    """Adds a blurred copy of an RGBA layer onto base (screen-like)."""
    blur = np.asarray(layer.filter(ImageFilter.GaussianBlur(radius)))
    b = np.asarray(base).astype(np.int32)
    g = blur[..., :3].astype(np.int32) * blur[..., 3:4] // 255
    b[..., :3] = np.clip(b[..., :3] + g, 0, 255)
    return Image.fromarray(b.astype(np.uint8))


def glow_text(img, xy, text, fnt, colour):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text(xy, text, font=fnt, fill=colour + (255,))
    img = add_glow(img, layer, 16)
    img = add_glow(img, layer, 5)
    core = tuple(round(c + (255 - c) * 0.45) for c in colour)
    ImageDraw.Draw(img).text(xy, text, font=fnt, fill=core + (255,))
    return img


def main():
    emblem = Image.open(LOGO).convert("RGB")
    fg = cut_out(emblem)
    fg.save(ROOT / "assets/branding/logo_foreground.png", optimize=True)
    Image.new("RGB", emblem.size, NIGHT).save(
        ROOT / "assets/branding/logo_background.png"
    )

    img = Image.new("RGBA", (W, H), NIGHT + (255,))
    draw = ImageDraw.Draw(img)
    horizon = 440
    # Synthwave grid floor, lines bunching toward the horizon.
    for i in range(1, 12):
        k = i / 11
        y = round(horizon + (H - horizon) * k * k)
        draw.line([(0, y), (W, y)], fill=(110, 18, 84, 255), width=2)
    for i in range(-12, 13):
        draw.line(
            [(W / 2 + i * 8, horizon), (W / 2 + i * 110, H)],
            fill=(110, 18, 84, 255),
            width=2,
        )
    band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(band).rectangle([0, horizon - 5, W, horizon + 5], fill=PINK + (255,))
    img = add_glow(img, band, 18)

    mark = fg.resize((470, 470), Image.LANCZOS)
    img.alpha_composite(mark, (30, 40))

    x = 520
    title = font(96, 900)
    img = glow_text(img, (x, 150), "Curve", title, ICE)
    cw = ImageDraw.Draw(img).textlength("Curve", font=title)
    img = glow_text(img, (x + cw, 150), "Shot", title, PINK)
    draw = ImageDraw.Draw(img)
    draw.text((x + 6, 290), "TAP TO FLIP GRAVITY", font=font(32, 800), fill=ICE)
    draw.text(
        (x + 6, 345),
        "A one-button neon arcade runner.",
        font=font(24, 500),
        fill=MUTED,
    )

    img.convert("RGB").save(OUT, optimize=True)
    print(f"wrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")

    for path, size in (
        (ROOT / "web/favicon.png", 64),
        (ROOT / "web/icons/apple-touch-icon.png", 180),
    ):
        emblem.resize((size, size), Image.LANCZOS).save(path, optimize=True)
        print(f"wrote {path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
