#!/usr/bin/env python3
"""Generate random pixel-art character sprites as PNG files.

How it works:
  1. Lay out a small logical grid (default 16 x 24 "pixels") with a head,
     hair, torso, arms and legs. Only the left half is designed; it is
     mirrored, so every character is symmetric like classic sprites.
  2. Colour each body part from a random palette, add darker shading on the
     right side and bottom edges, and draw a 1-pixel dark outline.
  3. Scale the grid up with NEAREST resampling so the pixel edges stay hard.

Requires Pillow:  pip install pillow

Examples:
  python pixel_character.py                       # 4 characters into ./sprites
  python pixel_character.py --count 12 --seed 7   # reproducible batch
  python pixel_character.py --width 20 --height 28 --scale 16 --sheet
"""

import argparse
import colorsys
import os
import random

from PIL import Image

SKIN_TONES = [
    (255, 224, 189), (241, 194, 125), (224, 172, 105),
    (198, 134, 94), (141, 85, 36),
]
OUTLINE = (24, 20, 37)
EYE = (20, 20, 30)
EMPTY = ""


def random_color(rng, hue=None, sat=(0.4, 0.85), val=(0.45, 0.95)):
    """Random RGB colour from HSV ranges (hue=None picks a random hue)."""
    h = rng.random() if hue is None else hue
    r, g, b = colorsys.hsv_to_rgb(h, rng.uniform(*sat), rng.uniform(*val))
    return (int(r * 255), int(g * 255), int(b * 255))


def scale_color(c, factor):
    return tuple(max(0, min(255, int(v * factor))) for v in c)


def make_palette(rng):
    base_hue = rng.random()
    return {
        "skin": rng.choice(SKIN_TONES),
        "hair": random_color(rng, sat=(0.3, 0.9), val=(0.25, 0.75)),
        "shirt": random_color(rng, hue=base_hue, sat=(0.5, 0.9), val=(0.5, 0.95)),
        "pants": random_color(rng, hue=(base_hue + rng.uniform(0.3, 0.7)) % 1.0,
                              sat=(0.3, 0.7), val=(0.3, 0.7)),
        "eye": EYE,
        "outline": OUTLINE,
    }


def build_layout(w, h, rng):
    """Return grid[y][x] holding part names ('skin', 'hair', ...) or EMPTY."""
    grid = [[EMPTY] * w for _ in range(h)]
    half = (w + 1) // 2          # columns 0..half-1 are designed by hand
    cx = (w - 1) / 2

    def put(x, y, part):
        if 0 <= x < half and 0 <= y < h:
            grid[y][x] = part

    # Head: an ellipse in the upper part of the sprite.
    head_cy = h * rng.uniform(0.24, 0.30)
    head_ry = h * rng.uniform(0.16, 0.20)
    head_rx = w * rng.uniform(0.26, 0.32)
    for y in range(h):
        for x in range(half):
            dx = (x - cx) / head_rx
            dy = (y - head_cy) / head_ry
            if dx * dx + dy * dy <= 1.0:
                put(x, y, "skin")

    # Hair: the top of the head above a random hairline, plus a little volume.
    head_top = int(head_cy - head_ry)
    head_bottom = int(head_cy + head_ry)
    hairline = head_cy - head_ry * rng.uniform(0.0, 0.5)
    for y in range(h):
        for x in range(half):
            if grid[y][x] == "skin" and y < hairline:
                grid[y][x] = "hair"
    for y in range(max(0, head_top - 2), head_top + 1):
        for x in range(half):
            dx = (x - cx) / (head_rx * 0.95)
            dy = (y - head_cy) / (head_ry * 1.2)
            if grid[y][x] == EMPTY and dx * dx + dy * dy <= 1.0:
                put(x, y, "hair")

    # Torso (shirt), legs (pants) and arms.
    torso_top = head_bottom + 1
    torso_bottom = min(h - 2, torso_top + int(h * rng.uniform(0.22, 0.30)))
    tw = rng.randint(max(4, w // 5), max(4, w // 3))   # torso half-width
    for y in range(torso_top, torso_bottom + 1):
        for x in range(half - tw, half):
            put(x, y, "shirt")

    if rng.random() < 0.85:                              # arm on the outer edge
        ax = half - tw - 1
        for y in range(torso_top, torso_bottom + 1):
            put(ax, y, "skin" if y == torso_bottom else "shirt")

    for y in range(torso_bottom + 1, h):                 # legs, centre gap
        for x in range(half - tw, half - 1):
            put(x, y, "pants")

    # Mirror the left half onto the right half.
    for row in grid:
        for x in range(half):
            row[w - 1 - x] = row[x]

    # Eyes: one dark pixel per side, on the row just under the head centre.
    eye_y = int(head_cy + head_ry * 0.2)
    eye_x = int(round(cx - head_rx * 0.45))
    if 0 <= eye_y < h and 0 <= eye_x < half and grid[eye_y][eye_x] == "skin":
        grid[eye_y][eye_x] = "eye"
        grid[eye_y][w - 1 - eye_x] = "eye"
    return grid


def neighbours(x, y):
    return [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]


def render(grid, pal):
    """Turn the part grid into an RGBA image with shading and outline."""
    h, w = len(grid), len(grid[0])
    cx = (w - 1) / 2
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            part = grid[y][x]
            if part == EMPTY:
                touches = any(
                    0 <= nx < w and 0 <= ny < h and grid[ny][nx] != EMPTY
                    for nx, ny in neighbours(x, y)
                )
                if not touches:
                    continue
                color = pal["outline"]
            else:
                color = pal[part]
                if part in ("skin", "hair", "shirt", "pants"):
                    if x > cx:                           # light from the left
                        color = scale_color(color, 0.8)
                    below_empty = y + 1 >= h or grid[y + 1][x] == EMPTY
                    if below_empty:                      # bottom edge shadow
                        color = scale_color(color, 0.85)
            img.putpixel((x, y), color + (255,))
    return img


def generate(seed, w, h):
    rng = random.Random(seed)
    grid = build_layout(w, h, rng)
    pal = make_palette(rng)
    return render(grid, pal)


def make_sheet(sprites, pad=8, bg=(30, 30, 40, 255)):
    cell_w, cell_h = sprites[0].size
    sheet = Image.new("RGBA", (len(sprites) * (cell_w + pad) + pad,
                               cell_h + 2 * pad), bg)
    for i, spr in enumerate(sprites):
        sheet.paste(spr, (pad + i * (cell_w + pad), pad), spr)
    return sheet


def main():
    p = argparse.ArgumentParser(description="Generate pixel-art character sprites.")
    p.add_argument("--count", type=int, default=4, help="number of characters")
    p.add_argument("--width", type=int, default=16, help="logical pixel width (>= 12)")
    p.add_argument("--height", type=int, default=24, help="logical pixel height (>= 16)")
    p.add_argument("--scale", type=int, default=12, help="output pixels per logical pixel")
    p.add_argument("--seed", type=int, default=None, help="base seed for reproducible output")
    p.add_argument("--out", default="sprites", help="output directory")
    p.add_argument("--sheet", action="store_true", help="also save a contact sheet")
    args = p.parse_args()

    if args.width < 12 or args.height < 16:
        p.error("--width must be >= 12 and --height must be >= 16")

    base = args.seed if args.seed is not None else random.randrange(1_000_000)
    os.makedirs(args.out, exist_ok=True)

    sprites = []
    for i in range(args.count):
        seed = base + i
        small = generate(seed, args.width, args.height)
        big = small.resize((args.width * args.scale, args.height * args.scale),
                           Image.NEAREST)
        path = os.path.join(args.out, f"char_{seed}.png")
        big.save(path)
        sprites.append(big)
        print(path)

    if args.sheet and sprites:
        path = os.path.join(args.out, "sheet.png")
        make_sheet(sprites).save(path)
        print(path)


if __name__ == "__main__":
    main()
