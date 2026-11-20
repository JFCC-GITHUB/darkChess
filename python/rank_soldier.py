"""Soldier (兵/卒): a small scrappy spearman, ~70% of the General's height, feet on the same line.

Short spear, quick leaping stab. make_frames(clip, side) -> list of 24x32 RGBA frames facing right.
"""
import fighters as F
from fighters import Canvas, Pose, shade, outline, render, palette, W, H


def draw_soldier(p):
    cv = Canvas()
    bx = p.bx + p.lean
    oy = p.oy
    t = 13 + p.crouch + oy               # cap top
    foot = 29 + oy

    # bandana tail (behind head)
    for i, dx in enumerate((3, 4, 5)):
        cv.set(bx - dx, t + 2 + (p.tail if i == 2 else 0), "cloth")
    cv.set(bx - 3, t + 3, "cloth")
    # legs
    lt = t + 12
    bk = bx - 2 - (1 if p.stride > 0 else 0)
    fr = bx + 1 + p.stride
    for lx, bd in ((bk, 0), (fr, 1)):
        cv.rect(lx, lt, lx + 1, max(lt, foot - 2), "cloth")
        cv.rect(lx, foot - 1, lx + 1 + bd, foot, "leather")
    # torso: vest, belt, shoulder plate
    cv.rect(bx - 2, t + 7, bx + 2, t + 11, "side")
    cv.rect(bx - 2, t + 11, bx + 2, t + 11, "leather")
    cv.set(bx + 1, t + 11, "gold.l")
    cv.set(bx - 1, t + 8, "gold.m")
    cv.set(bx, t + 9, "gold.m")
    cv.rect(bx + 2, t + 7, bx + 3, t + 7, "steel")
    cv.rect(bx - 3, t + 8, bx - 3, t + 10, "side")
    # head: cap, bandana, face
    cv.set(bx, t - 1, "cloth")
    cv.set(bx + 1, t - 1, "side")
    cv.rect(bx - 1, t, bx + 1, t, "steel")
    cv.rect(bx - 2, t + 1, bx + 2, t + 1, "steel")
    cv.rect(bx - 3, t + 2, bx + 3, t + 2, "side")                # headband
    cv.rect(bx - 2, t + 3, bx + 3, t + 6, "skin")
    cv.set(bx + 4, t + 5, "skin")
    cv.set(bx + 2, t + 3, "hair.d")                              # fierce brow
    cv.set(bx + 3, t + 3, "hair.d")
    if p.hurt:
        cv.set(bx + 2, t + 4, "hair.d")
        cv.set(bx + 3, t + 5, "hair.d")
    else:
        cv.set(bx + 2, t + 4, "eye")
        cv.set(bx + 3, t + 5, "skin.d")
    cv.set(bx + 1, t + 5, "skin.l")
    cv.set(bx - 2, t + 6, "skin.d")
    # spear: tail->tip, plus arm to front hand
    (x0, y0), (x1, y1) = p.spear
    cv.line(x0, y0, x1, y1, "leather.l")
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    dx, dy = (x1 - x0) / n, (y1 - y0) / n
    for k in range(0, 4):                                          # steel head
        cv.set(round(x1 - dx * k), round(y1 - dy * k), "steel.l")
    cv.set(round(x1 - dx * 4), round(y1 - dy * 4), "side")         # tassel
    cv.set(round(x1 - dx * 4) - (0 if abs(dx) > abs(dy) else 1), round(y1 - dy * 4) + (1 if abs(dx) > abs(dy) else 0), "side")
    sx, sy = bx + 2, t + 8
    hx, hy = p.hand
    cv.line(sx, sy, hx, hy, "side")
    cv.line(sx, sy + 1, hx, hy + 1, "side")
    cv.set(hx, hy, "skin")
    cv.set(hx + 1, hy, "skin.d")
    for q in p.trail:
        cv.set(q[0], q[1], "steel.l")
    return cv


def P(**kw):
    p = Pose(bx=8, lean=0, oy=0, crouch=0, stride=0, tail=0, hurt=False, flash=0.0,
             trail=[], spear=((12, 27), (12, 11)), hand=(12, 21))
    p.__dict__.update(kw)
    return p


def clips():
    idle = [
        P(), P(tail=1, spear=((12, 27), (12, 10))),
        P(crouch=1, tail=1, hand=(12, 22), spear=((12, 28), (12, 11))),
        P(crouch=1, hand=(12, 22), spear=((12, 28), (12, 12))),
    ]
    attack = [
        # coil: crouch, spear drawn back low
        P(crouch=2, lean=-1, tail=1, hand=(8, 24), spear=((3, 27), (14, 22))),
        P(crouch=2, lean=-2, tail=2, stride=-1, hand=(7, 24), spear=((2, 27), (13, 23))),
        # leap: spring forward and up, spear levelled
        P(lean=3, oy=-3, crouch=0, tail=2, stride=2, hand=(13, 19), spear=((7, 20), (21, 18)),
          trail=[(5, 17), (6, 16)]),
        # full-extension stab
        P(lean=5, oy=-2, tail=3, stride=3, hand=(15, 18), spear=((9, 19), (23, 17)),
          trail=[(3, 17), (4, 16), (5, 15), (22, 16)]),
        # land, hold the thrust
        P(lean=5, oy=0, crouch=1, tail=2, stride=3, hand=(15, 21), spear=((9, 22), (23, 20))),
        P(lean=2, oy=0, tail=1, stride=1, hand=(12, 22), spear=((10, 26), (13, 13))),
    ]
    hurt = [
        P(lean=-2, crouch=1, hurt=True, flash=0.5, tail=2, hand=(10, 23), spear=((8, 28), (13, 16))),
        P(lean=-3, crouch=2, hurt=True, tail=2, stride=-1, hand=(9, 24), spear=((6, 28), (11, 18))),
    ]
    death = [
        P(lean=-2, crouch=1, hurt=True, flash=0.5, tail=2, hand=(10, 23), spear=((8, 28), (13, 16))),
        P(lean=-3, crouch=2, hurt=True, tail=3, hand=(8, 25), spear=((6, 28), (11, 21))),
        "fall", "lying",
    ]
    return {"idle": idle, "attack": attack, "hurt": hurt, "death": death}


def draw_lying():
    cv = Canvas()
    g = 29
    cv.rect(10, g - 1, 13, g, "cloth")             # legs
    cv.rect(13, g - 1, 15, g, "leather")           # boots
    cv.rect(6, g - 2, 10, g, "side")               # vest
    cv.rect(6, g, 10, g, "leather")
    cv.set(8, g - 1, "gold.m")
    cv.rect(2, g - 3, 5, g - 3, "steel")           # cap
    cv.rect(1, g - 2, 5, g - 2, "side")            # headband
    cv.rect(2, g - 1, 5, g, "skin")
    cv.set(1, g - 1, "skin")
    cv.set(4, g - 1, "hair.d")
    cv.rect(0, g - 3, 0, g - 2, "cloth")           # bandana tail
    cv.line(7, g - 4, 19, g - 4, "leather.l")      # dropped spear
    cv.rect(19, g - 4, 22, g - 4, "steel.l")
    cv.set(18, g - 3, "side")
    return cv


def build(spec, side):
    if spec == "lying":
        px = shade(draw_lying())
        flash = 0.0
    elif spec == "fall":
        px = F.shear_back(shade(draw_soldier(P(lean=3, crouch=3, hurt=True, tail=3, stride=-1,
                                               hand=(8, 26), spear=((8, 25), (16, 21))))), 0.4)
        flash = 0.0
    else:
        px = shade(draw_soldier(spec))
        flash = spec.flash
    return render(outline(px), palette(side), flash)


def make_frames(clip, side):
    return [build(s, side) for s in clips()[clip]]
