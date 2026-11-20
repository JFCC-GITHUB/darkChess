#!/usr/bin/env python3
"""Deterministic pixel-art fighter generator for the Banqi fight stage.

Extends the ideas of pixel_character.py (named colour roles, 3-tone shading,
1px outline, NEAREST scaling, contact sheet) with fixed per-rank recipes, pose
frames, a baked red/black palette swap and strip export.

Sprites face RIGHT; the game mirrors them for the other side. Frames are
24x32 logical pixels at 1x (the game scales by whole numbers).

Output (contract: game/assets/fighters/clips.json):
    game/assets/fighters/{rank}_{side}_{clip}.png   horizontal strips

Usage (needs Pillow):
    python3 python/fighters.py                 # finished ranks -> game/assets/fighters
    python3 python/fighters.py --sheet         # also python/out/general_sheet.png
    python3 python/fighters.py --sheet-only    # only the contact sheet

Only `general` is finished; other ranks are TODO and rejected by the CLI.
"""

import argparse
import json
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FIGHTERS_DIR = ROOT / "game" / "assets" / "fighters"
OUT_DIR = Path(__file__).resolve().parent / "out"
W, H = 24, 32
# `general` lives in this file. Every other rank is a module `rank_<name>.py` next to this
# file that defines `make_frames(clip, side) -> list[PIL.Image]` (24x32 RGBA frames, facing
# right) and may `import fighters as F` for Canvas, Pose, shade, outline, render, palette.
_ALL_RANKS = ["general", "advisor", "elephant", "chariot", "horse", "cannon", "soldier"]
FINISHED_RANKS = [r for r in _ALL_RANKS
                  if r == "general" or (Path(__file__).resolve().parent / f"rank_{r}.py").exists()]


def hexc(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


# ---------------------------------------------------------------- palettes
# Each material is a (light, mid, dark) ramp. Neutral materials are shared.
NEUTRAL = {
    "skin":    ("#F6C79C", "#DE9D6E", "#A4644A"),
    "steel":   ("#D2DAEA", "#8892AE", "#465270"),
    "gold":    ("#FFEE9A", "#F0B830", "#A06A1A"),
    "leather": ("#8A5C3C", "#5E3A28", "#3A2220"),
    "hair":    ("#6A4A38", "#40281E", "#26160F"),
}
SIDES = {
    "red": {
        "side":  ("#F0585C", "#C4232A", "#74101A"),
        "cloth": ("#E03C44", "#A8181F", "#5E0C14"),
        "outline": "#1A0F18",
    },
    "black": {
        # lighter rim-light tone and a cool light outline keep it readable
        "side":  ("#7C7C90", "#2A2A2E", "#121214"),
        "cloth": ("#5A5A6C", "#1C1C1C", "#0C0C0E"),
        "outline": "#B8BCD0",
    },
}
EYE = hexc("#1A1420")


def palette(side):
    pal = {}
    ramps = list(NEUTRAL.items()) + [(k, v) for k, v in SIDES[side].items() if k != "outline"]
    for name, ramp in ramps:
        for tone, c in zip("lmd", ramp):
            pal[f"{name}.{tone}"] = hexc(c)
    pal["eye"] = EYE
    pal["outline"] = hexc(SIDES[side]["outline"])
    return pal


# ---------------------------------------------------------------- canvas
class Canvas:
    """Sparse role map. Role is 'material' (auto-shaded) or 'material.l/m/d' (fixed)."""

    def __init__(self):
        self.px = {}

    def set(self, x, y, role):
        if 0 <= x < W and 0 <= y < H:
            self.px[(x, y)] = role

    def rect(self, x0, y0, x1, y1, role):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, role)

    def line(self, x0, y0, x1, y1, role):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            self.set(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), role)


def shade(cv):
    """Resolve auto-shaded materials to fixed tones (light from top-left)."""
    out = {}
    for (x, y), role in cv.px.items():
        if "." in role or role == "eye":
            out[(x, y)] = role
            continue

        def same(dx, dy):
            return cv.px.get((x + dx, y + dy)) == role

        lit = (not same(0, -1) and same(0, 1)) or (not same(-1, 0) and same(1, 0))
        dim = (not same(0, 1) and same(0, -1)) or (not same(1, 0) and same(-1, 0))
        tone = "l" if lit and not dim else "d" if dim and not lit else "m"
        out[(x, y)] = f"{role}.{tone}"
    return out


def outline(px):
    out = dict(px)
    for (x, y) in px:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (x + dx, y + dy)
            if p not in px and 0 <= p[0] < W and 0 <= p[1] < H:
                out[p] = "outline"
    return out


def render(px, pal, flash=0.0):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for (x, y), role in px.items():
        c = pal[role]
        if flash and role != "outline":
            c = tuple(int(v + (255 - v) * flash) for v in c)
        img.putpixel((x, y), c + (255,))
    return img


# ---------------------------------------------------------------- general
class Pose:
    def __init__(self, **kw):
        self.hx = 9          # head x (body centre line)
        self.ty = 4          # head top y
        self.lean = 0        # upper body shift in x (negative = back)
        self.dy = 0          # upper body shift down (legs stretch to fit)
        self.head_dy = 0
        self.stride = 0      # front foot forward
        self.cape = 0        # cape tail sway (+ forward)
        self.plume = 0       # plume tail drop
        self.hand = (6, 5)   # sword hand relative to shoulder
        self.angle = -80     # blade angle (0 = forward, -90 = up)
        self.blade = 11
        self.hurt = False    # grimace
        self.flash = 0.0
        self.trail = []      # swing-trail pixels
        self.sword = True
        self.planted = False  # sword stabbed point-down
        self.__dict__.update(kw)


def draw_general(p):
    cv = Canvas()
    hx = p.hx + p.lean
    ty = p.ty + p.dy
    foot = 29
    sh_y = ty + 8                        # shoulder line
    hip = ty + 19                        # bottom of skirt

    # cape (behind everything)
    for y in range(sh_y, foot + 1):
        t = (y - sh_y) / (foot - sh_y)
        left = round(hx - 4 - t * 4 + p.cape * t)
        right = hx - 2 + (0 if t < 0.5 else -1) + round(p.cape * t * 0.3)
        cv.rect(left, y, max(left, right), y, "cloth")

    # legs: back leg then front leg
    leg_top = hip + 1
    back_x, front_x = hx - 3 - (1 if p.stride > 0 else 0), hx + p.stride
    for lx0, boot_dx in ((back_x, 0), (front_x, 1)):
        cv.rect(lx0, leg_top, lx0 + 2, foot - 2, "side")
        cv.rect(lx0, foot - 2, lx0 + 2 + boot_dx, foot, "leather")
        cv.set(lx0 + 1, foot - 3, "gold.m")  # knee guard

    # torso: breastplate, belt, skirt
    cv.rect(hx - 4, sh_y + 1, hx + 3, sh_y + 7, "side")
    cv.rect(hx - 3, sh_y + 8, hx + 3, sh_y + 8, "gold")          # belt
    cv.rect(hx - 3, sh_y + 9, hx + 4, hip, "side")                 # tassets
    cv.set(hx + 1, sh_y + 8, "gold.l")                              # buckle
    cv.rect(hx, sh_y + 2, hx + 1, sh_y + 3, "gold")                 # chest crest
    # broad pauldrons (steel caps either side of the red breastplate) and neck
    cv.rect(hx - 6, sh_y, hx - 3, sh_y + 2, "steel")
    cv.rect(hx + 3, sh_y, hx + 5, sh_y + 3, "steel")
    cv.set(hx - 5, sh_y, "gold.m")
    cv.rect(hx - 3, sh_y, hx + 2, sh_y, "gold")                     # gorget trim
    cv.rect(hx - 1, sh_y - 1, hx + 1, sh_y - 1, "skin")

    # head: helmet, face
    hy = ty + p.head_dy
    cv.rect(hx - 2, hy, hx + 2, hy, "steel")
    cv.rect(hx - 3, hy + 1, hx + 3, hy + 2, "steel")
    cv.rect(hx - 4, hy + 3, hx - 1, hy + 5, "steel")               # back guard
    cv.rect(hx - 4, hy + 3, hx + 3, hy + 3, "gold")                 # brow band
    cv.rect(hx - 1, hy + 4, hx + 3, hy + 7, "skin")                     # face
    cv.set(hx + 4, hy + 5, "skin")                                  # nose
    cv.set(hx + 2, hy + 7, "skin.d")                                # jaw shadow
    cv.set(hx + 3, hy + 7, "skin.d")
    cv.set(hx + 2, hy + 4, "hair.d")                                # brow
    cv.set(hx + 3, hy + 4, "hair.d")
    if p.hurt:
        cv.set(hx + 2, hy + 5, "hair.d")                            # shut eye
        cv.set(hx + 3, hy + 6, "hair.d")                            # grimace
    else:
        cv.set(hx + 2, hy + 5, "eye")
        cv.set(hx + 3, hy + 6, "skin.d")
    cv.set(hx + 1, hy + 6, "skin.l")                                # cheek light
    cv.set(hx, hy - 1, "gold")                                      # crest base
    cv.set(hx - 1, hy - 1, "gold")
    # plume sweeping back
    for (dx, dy) in ((0, -2), (-1, -3), (-2, -3), (-3, -2), (-4, -1), (-5, 0), (-6, 1),
                     (-1, -2), (-2, -2), (-3, -1), (-4, 0), (-5, 1), (-7, 3), (-6, 2)):
        cv.set(hx + dx, hy + dy + (p.plume if dx < -3 else 0), "cloth" if dy != -3 else "side")
    cv.set(hx - 2, hy - 4, "side")

    # sword arm
    sx, sy = hx + 4, sh_y + 3
    hand_x, hand_y = sx + p.hand[0], sy + p.hand[1]
    if p.sword:
        a = math.radians(p.angle)
        tx = hand_x + p.blade * math.cos(a)
        ty_ = hand_y + p.blade * math.sin(a)
        if p.planted:
            tx, ty_ = hand_x, 30
        vertical = abs(math.sin(a)) > abs(math.cos(a)) or p.planted
        n = max(abs(tx - hand_x), abs(ty_ - hand_y), 1)
        for i in range(int(round(n)) + 1):
            bx = round(hand_x + (tx - hand_x) * i / n)
            by = round(hand_y + (ty_ - hand_y) * i / n)
            cv.set(bx, by, "steel.l")
            cv.set(bx + (1 if vertical else 0), by + (0 if vertical else 1), "steel.d")
        perp = (1, 0) if vertical else (0, 1)
        for k in (-2, -1, 0, 1):                                    # cross-guard
            cv.set(hand_x + perp[0] * k, hand_y + perp[1] * k, "gold.m")
        cv.set(hand_x - round(math.cos(a)), hand_y - round(math.sin(a)), "gold.l")  # pommel
    cv.line(sx, sy, hand_x, hand_y, "side")                         # arm
    cv.line(sx, sy + 1, hand_x, hand_y + 1, "side")
    cv.set(hand_x, hand_y, "skin")
    cv.set(hand_x + 1, hand_y, "skin.d")
    for q in p.trail:
        cv.set(q[0], q[1], "steel.l")
    return cv


def draw_general_lying():
    """Fallen General on his back, head left, face up. Final death frame."""
    cv = Canvas()
    g = 29
    cv.rect(2, g, 12, g, "cloth")              # cape spread on the ground
    cv.rect(3, g - 1, 7, g, "cloth")
    cv.rect(15, g - 4, 17, g - 4, "side")      # legs
    cv.rect(15, g - 3, 19, g - 1, "side")
    cv.rect(19, g - 3, 21, g - 1, "leather")
    cv.rect(8, g - 5, 14, g - 1, "side")       # torso
    cv.rect(11, g - 6, 14, g - 6, "side")
    cv.rect(13, g - 4, 13, g - 2, "gold")      # belt
    cv.rect(10, g - 4, 11, g - 3, "gold")      # crest
    cv.rect(7, g - 6, 9, g - 2, "steel")       # pauldron
    cv.rect(3, g - 5, 6, g - 1, "steel")       # helmet
    cv.rect(2, g - 4, 2, g - 2, "steel")
    cv.rect(3, g - 6, 5, g - 6, "steel")
    cv.rect(3, g - 3, 6, g - 3, "gold")
    cv.rect(3, g - 7, 4, g - 7, "cloth")       # plume
    cv.set(1, g - 6, "cloth")
    cv.set(0, g - 5, "cloth")
    cv.rect(5, g - 4, 6, g - 2, "skin")        # face
    cv.set(6, g - 3, "skin.d")
    cv.set(5, g - 4, "hair.d")
    cv.line(13, g - 8, 22, g - 8, "steel.l")   # dropped sword
    cv.line(13, g - 7, 22, g - 7, "steel.d")
    cv.rect(12, g - 10, 12, g - 6, "gold.m")
    cv.set(11, g - 8, "gold.l")
    return cv


# ---------------------------------------------------------------- clips
def general_clips():
    L = Pose
    idle = [
        L(hand=(4, 1), angle=-78),
        L(cape=1, hand=(4, 1), angle=-76),
        L(dy=1, cape=1, plume=1, hand=(4, 1), angle=-74),
        L(dy=1, plume=1, hand=(4, 1), angle=-76),
    ]
    attack = [
        # wind-up: lean back, blade raised behind the head
        L(lean=-1, dy=1, hand=(1, -4), angle=-125, cape=-1, plume=1),
        L(lean=-2, dy=1, hand=(0, -5), angle=-150, cape=-2, plume=2),
        # strike: step in, big overhead arc
        L(lean=1, dy=1, hand=(5, -3), angle=-55, blade=10, cape=-2, stride=2,
          trail=[(14, 4), (15, 4), (16, 5), (17, 6)]),
        L(lean=3, dy=2, hand=(7, 2), angle=15, blade=8, cape=-4, stride=3, plume=2,
          trail=[(18, 4), (19, 5), (20, 7), (21, 10), (22, 13)]),
        # recover
        L(lean=3, dy=2, hand=(6, 5), angle=40, blade=8, cape=-2, stride=3),
        L(lean=1, dy=1, hand=(5, 2), angle=-65, cape=0, stride=1),
    ]
    hurt = [
        L(lean=-2, dy=1, head_dy=-1, hurt=True, flash=0.45, hand=(5, 5), angle=-60, cape=2, plume=-1),
        L(lean=-3, dy=2, hurt=True, hand=(5, 7), angle=-40, cape=3, plume=-1, stride=-1),
    ]
    death = [
        L(lean=-3, dy=2, head_dy=-1, hurt=True, flash=0.45, hand=(4, 6), angle=-30, cape=3),
        L(lean=-1, dy=4, head_dy=1, hurt=True, hand=(3, 6), angle=-80, planted=True, cape=2),
        "fall",
        "lying",
    ]
    return {"idle": idle, "attack": attack, "hurt": hurt, "death": death}


def shear_back(px, k=0.45, foot=29):
    """Tilt a role map backward about the feet (falling)."""
    out = {}
    for (x, y), r in px.items():
        nx = x - round((foot - y) * k)
        if 0 <= nx < W:
            out[(nx, y)] = r
    return out


def build_frame(spec, side):
    flash = 0.0
    if spec == "lying":
        px = shade(draw_general_lying())
    elif spec == "fall":
        base = Pose(lean=2, dy=6, head_dy=2, hurt=True, sword=False, cape=3, stride=-1)
        px = shear_back(shade(draw_general(base)))
        sw = Canvas()
        sw.line(14, 24, 20, 29, "steel.l")
        sw.line(15, 24, 21, 29, "steel.d")
        sw.rect(13, 23, 14, 25, "gold.m")
        px.update(shade(sw))
    else:
        px = shade(draw_general(spec))
        flash = spec.flash
    return render(outline(px), palette(side), flash)


def make_strip(rank, clip, side):
    if rank == "general":
        frames = [build_frame(s, side) for s in general_clips()[clip]]
    else:
        import importlib
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        frames = importlib.import_module(f"rank_{rank}").make_frames(clip, side)
    strip = Image.new("RGBA", (W * len(frames), H), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.paste(f, (i * W, 0))
    return strip


# ---------------------------------------------------------------- output
def load_contract():
    return json.loads((FIGHTERS_DIR / "clips.json").read_text())


def write_strips(ranks, out_dir):
    c = load_contract()
    assert tuple(c["frame_size"]) == (W, H), "clips.json frame_size mismatch"
    out_dir.mkdir(parents=True, exist_ok=True)
    written = []
    for rank in ranks:
        for side in c["sides"]:
            for clip, meta in c["clips"].items():
                strip = make_strip(rank, clip, side)
                assert strip.size == (W * meta["frames"], H), (clip, strip.size)
                path = out_dir / c["file_pattern"].format(rank=rank, side=side, clip=clip)
                strip.save(path, optimize=False)
                written.append(path)
    return written


def contact_sheet(rank, path, scale=8):
    """All clips of both sides on board tan; black sides repeated on dark."""
    c = load_contract()
    pad = 6
    maxf = max(m["frames"] for m in c["clips"].values())
    rows = [(s, k, (222, 184, 135)) for s in c["sides"] for k in c["clips"]]
    rows += [("black", k, (38, 36, 44)) for k in c["clips"]]
    cw, ch = W * scale, H * scale
    sheet = Image.new("RGB", (pad + maxf * (cw + pad), pad + len(rows) * (ch + pad)), (90, 90, 100))
    for r, (side, clip, bgc) in enumerate(rows):
        strip = make_strip(rank, clip, side)
        for k in range(strip.width // W):
            bg = Image.new("RGBA", (W, H), bgc + (255,))
            bg.alpha_composite(strip.crop((k * W, 0, (k + 1) * W, H)))
            sheet.paste(bg.resize((cw, ch), Image.NEAREST).convert("RGB"),
                        (pad + k * (cw + pad), pad + r * (ch + pad)))
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    return path


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--ranks", nargs="+", default=FINISHED_RANKS)
    ap.add_argument("--out", type=Path, default=FIGHTERS_DIR, help="strip output directory")
    ap.add_argument("--sheet", nargs="?", const="", metavar="PNG",
                    help="also write an upscaled contact sheet (default python/out/{rank}_sheet.png)")
    ap.add_argument("--sheet-only", action="store_true", help="skip writing the strips")
    ap.add_argument("--scale", type=int, default=8, help="contact sheet upscale")
    a = ap.parse_args()
    c = load_contract()
    for r in a.ranks:
        if r not in c["ranks"]:
            ap.error(f"unknown rank {r!r}")
        if r not in FINISHED_RANKS:
            ap.error(f"rank {r!r} is not drawn yet (TODO); finished: {', '.join(FINISHED_RANKS)}")
    if not a.sheet_only:
        for p in write_strips(a.ranks, a.out):
            print("wrote", p)
    if a.sheet is not None or a.sheet_only:
        for r in a.ranks:
            target = Path(a.sheet) if a.sheet else OUT_DIR / f"{r}_sheet.png"
            print("sheet", contact_sheet(r, target, a.scale))


if __name__ == "__main__":
    sys.exit(main())
