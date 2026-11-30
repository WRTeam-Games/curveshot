"""Builds web/og-image.png (the 1200x630 picture shown in link previews),
web/favicon.png and web/icons/apple-touch-icon.png from the logo.

Run from the repo root:  python3 tool/branding/make_share_image.py
Needs Pillow. Uses only the game's own logo and the bundled Orbitron font.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LOGO = ROOT / "assets/branding/logo.png"
FONT = ROOT / "assets/fonts/Orbitron-Variable.ttf"
OUT = ROOT / "web/og-image.png"

W, H = 1200, 630
CYAN = (44, 235, 255)
MAGENTA = (255, 62, 200)
GOLD = (255, 216, 107)
WHITE = (244, 241, 255)
MUTED = (170, 160, 215)


def font(size, weight):
    f = ImageFont.truetype(str(FONT), size)
    try:
        f.set_variation_by_axes([weight])
    except OSError:
        pass
    return f


def glow_text(base, xy, text, fnt, fill, glow, radius=14):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text(xy, text, font=fnt, fill=glow + (255,))
    base.alpha_composite(layer.filter(ImageFilter.GaussianBlur(radius)))
    base.alpha_composite(layer.filter(ImageFilter.GaussianBlur(radius / 3)))
    ImageDraw.Draw(base).text(xy, text, font=fnt, fill=fill)


def main():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    # Vertical gradient matching the game's sky: night -> violet.
    top, bottom = (4, 2, 14), (26, 8, 58)
    draw = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        c = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        draw.line([(0, y), (W, y)], fill=c + (255,))
    # Faint grid, like the in-game backdrop.
    for x in range(0, W, 60):
        draw.line([(x, 0), (x, H)], fill=(40, 24, 90, 255))
    for y in range(0, H, 60):
        draw.line([(0, y), (W, y)], fill=(40, 24, 90, 255))

    # Logo on the left, its square edge softened into the background.
    logo = Image.open(LOGO).convert("RGBA").resize((560, 560), Image.LANCZOS)
    mask = Image.new("L", logo.size, 0)
    ImageDraw.Draw(mask).ellipse((40, 40, 520, 520), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(50))
    logo.putalpha(mask)
    img.alpha_composite(logo, (10, 35))

    # Floor and ceiling rim lines.
    draw = ImageDraw.Draw(img)
    draw.line([(0, 18), (W, 18)], fill=CYAN + (255,), width=3)
    draw.line([(0, H - 18), (W, H - 18)], fill=CYAN + (255,), width=3)

    x = 535
    glow_text(img, (x, 150), "CurveShot", font(92, 900), WHITE, MAGENTA)
    draw = ImageDraw.Draw(img)
    draw.text((x + 4, 282), "TAP TO FLIP GRAVITY", font=font(34, 800), fill=CYAN)
    draw.text(
        (x + 4, 350),
        "A one-button neon arcade runner.",
        font=font(24, 500),
        fill=MUTED,
    )
    draw.text(
        (x + 4, 390),
        "Shoot through the bad guys, dodge the rest.",
        font=font(24, 500),
        fill=MUTED,
    )
    # Call to action pill.
    pill = (x + 4, 460, x + 444, 530)
    draw.rounded_rectangle(pill, radius=35, outline=GOLD, width=3)
    label = "PLAY FREE IN BROWSER"
    f = font(26, 800)
    tw = draw.textlength(label, font=f)
    draw.text(((pill[0] + pill[2] - tw) / 2, 480), label, font=f, fill=GOLD)

    img.convert("RGB").save(OUT, optimize=True)
    print(f"wrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")

    # Small icons: the square logo, scaled down.
    crop = Image.open(LOGO).convert("RGB")
    for path, size in (
        (ROOT / "web/favicon.png", 64),
        (ROOT / "web/icons/apple-touch-icon.png", 180),
    ):
        crop.resize((size, size), Image.LANCZOS).save(path, optimize=True)
        print(f"wrote {path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
