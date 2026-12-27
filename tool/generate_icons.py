#!/usr/bin/env python3
"""Regenerate Eventify launcher icons (needed after a fresh git clone,
because icon PNG binaries do not travel with the GitHub snapshot push).

Usage:  python tool/generate_icons.py
Requires: Pillow  (pip install pillow)
"""
import os

from PIL import Image, ImageDraw

PRIMARY = (108, 60, 233)      # #6C3CE9
DARK = (76, 29, 149)
WHITE = (255, 255, 255)
PINK = (236, 72, 153)

SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}


def draw_icon(size):
    s = size * 4  # supersample
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Rounded purple background
    d.rounded_rectangle([0, 0, s, s], radius=int(s * 0.22), fill=PRIMARY)
    # Soft circle accent
    d.ellipse([s * 0.62, -s * 0.28, s * 1.25, s * 0.35],
              fill=(255, 255, 255, 40))
    # Calendar body
    x0, y0, x1, y1 = s * 0.20, s * 0.26, s * 0.80, s * 0.80
    d.rounded_rectangle([x0, y0, x1, y1], radius=int(s * 0.06), fill=WHITE)
    # Calendar header
    d.rounded_rectangle([x0, y0, x1, y0 + s * 0.16],
                        radius=int(s * 0.06), fill=PINK)
    d.rectangle([x0, y0 + s * 0.10, x1, y0 + s * 0.16], fill=PINK)
    # Binder rings
    for cx in (0.34, 0.66):
        d.rounded_rectangle(
            [s * cx - s * 0.025, s * 0.18, s * cx + s * 0.025, s * 0.34],
            radius=int(s * 0.02), fill=DARK)
    # Check mark (event done)
    d.line([(s * 0.36, s * 0.60), (s * 0.47, s * 0.70), (s * 0.66, s * 0.49)],
           fill=PRIMARY, width=int(s * 0.055), joint="curve")
    return img.resize((size, size), Image.LANCZOS)


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    res = os.path.join(root, "android", "app", "src", "main", "res")
    for folder, size in SIZES.items():
        path = os.path.join(res, folder)
        os.makedirs(path, exist_ok=True)
        out = os.path.join(path, "ic_launcher.png")
        draw_icon(size).save(out)
        print("wrote", out, size)


if __name__ == "__main__":
    main()
