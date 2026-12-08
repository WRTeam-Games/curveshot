"""Cuts a character sprite out of its pure black background.

Only black that is connected to the image edges becomes transparent, so
dark shading inside the character stays solid. The result is cropped to
the character, given a small margin and scaled to a fixed height.

Run from the repo root:
  python3 tool/branding/cut_sprite.py <source.png> <out.png> [height]
Needs Pillow and NumPy.
"""

import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

THRESHOLD = 22  # max channel below this counts as background black
MARGIN = 6


def main():
    src, out = sys.argv[1], sys.argv[2]
    height = int(sys.argv[3]) if len(sys.argv) > 3 else 320
    img = Image.open(src).convert("RGB")
    a = np.asarray(img)
    dark = (a.max(axis=2) < THRESHOLD).astype(np.uint8) * 255
    mask = Image.fromarray(dark).convert("L").copy()
    w, h = mask.size
    # Flood the edge-connected dark area with 128.
    for x in range(0, w, 8):
        for y in (0, h - 1):
            if mask.getpixel((x, y)) == 255:
                ImageDraw.floodfill(mask, (x, y), 128)
    for y in range(0, h, 8):
        for x in (0, w - 1):
            if mask.getpixel((x, y)) == 255:
                ImageDraw.floodfill(mask, (x, y), 128)
    # Large enclosed pockets of pure black (inside a halo, between an arm
    # and the body) are background too. Thin dark outlines are kept.
    pure = a.max(axis=2) < 10
    work = mask.copy()
    arr = np.asarray(work)
    ys, xs = np.nonzero((arr == 255) & pure)
    for y, x in zip(ys[::25], xs[::25]):
        if work.getpixel((int(x), int(y))) != 255:
            continue
        before = np.asarray(work).copy()
        ImageDraw.floodfill(work, (int(x), int(y)), 77)
        region = (np.asarray(work) == 77) & (before == 255)
        fill = 128 if region.sum() > 900 else 200
        ImageDraw.floodfill(work, (int(x), int(y)), fill)
    mask = work
    m = np.asarray(mask)
    alpha = np.where(m == 128, 0, 255).astype(np.uint8)
    # Soften the cut edge by a pixel so it doesn't shimmer when scaled.
    alpha_img = Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(0.8))
    rgba = img.convert("RGBA")
    rgba.putalpha(alpha_img)
    box = Image.fromarray(alpha).getbbox()
    rgba = rgba.crop(
        (
            max(0, box[0] - MARGIN),
            max(0, box[1] - MARGIN),
            min(w, box[2] + MARGIN),
            min(h, box[3] + MARGIN),
        )
    )
    scale = height / rgba.height
    rgba = rgba.resize(
        (round(rgba.width * scale), height), Image.LANCZOS
    )
    rgba.save(out, optimize=True)
    print(f"{out}: {rgba.width}x{rgba.height}")


if __name__ == "__main__":
    main()
