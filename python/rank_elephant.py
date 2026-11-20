"""Elephant (xiang): wide armoured brute, tusked horned helm, trunk guard, great war hammer."""
import math
import fighters as F
from fighters import Canvas, Pose as _P


def pose(**kw):
    d = dict(hx=10, ty=5, lean=0, dy=0, head_dy=0, stride=0, hand=(1, 1), angle=-62, blade=8,
             hurt=False, flash=0.0, hammer=True, dust=(), trail=(), sag=0)
    d.update(kw)
    return _P(**d)


def draw(p):
    cv = Canvas()
    hx = p.hx + p.lean
    hy = p.ty + p.dy + p.head_dy
    sh = p.ty + p.dy + 6
    hip = sh + 10
    foot = 29

    # legs: thick stumps with wide boots
    for lx, boot in ((hx - 5, 0), (hx + 1 + p.stride, 1)):
        cv.rect(lx, hip + 1, lx + 4, foot - 2, "side")
        cv.rect(lx - 1, foot - 2, lx + 5 + boot, foot, "leather")
    # torso: huge breastplate, belt, skirt of tassets
    cv.rect(hx - 7, sh + 1, hx + 6, sh + 7, "side")
    cv.rect(hx - 7, sh + 8, hx + 6, sh + 8, "gold")
    cv.rect(hx - 6, sh + 9, hx + 6, hip, "side")
    cv.rect(hx - 1, sh + 2, hx + 2, sh + 5, "gold")                  # elephant medallion
    cv.rect(hx, sh + 3, hx + 1, sh + 4, "gold.l")
    cv.set(hx + 1, sh + 8, "gold.l")
    for x in (hx - 5, hx - 2, hx + 1, hx + 4):                        # tasset studs
        cv.set(x, sh + 9, "gold.m")
    # pauldrons (steel) with spikes
    cv.rect(hx - 9, sh - 1, hx - 5, sh + 3, "steel")
    cv.rect(hx + 4, sh - 1, hx + 8, sh + 3, "steel")
    cv.rect(hx - 4, sh, hx + 3, sh, "gold")                          # gorget
    for x in (hx - 8, hx - 6, hx + 5, hx + 7):
        cv.set(x, sh - 2, "gold.l")
    cv.set(hx - 9, sh + 3, "gold.m")
    cv.set(hx + 8, sh + 3, "gold.m")

    # head: horned helm, brow band, face, beard, trunk-guard with tusk
    cv.rect(hx - 3, hy, hx + 3, hy + 1, "steel")
    cv.rect(hx - 4, hy + 1, hx + 4, hy + 2, "steel")
    cv.rect(hx - 4, hy + 2, hx + 4, hy + 2, "gold")
    cv.rect(hx - 1, hy - 1, hx + 2, hy - 1, "cloth")                 # crest
    cv.rect(hx, hy - 2, hx + 1, hy - 2, "cloth")
    for (dx, dy) in ((-5, 0), (-6, -1), (-6, -2), (-5, -3), (5, 0), (6, -1), (6, -2), (5, -3)):
        cv.set(hx + dx, hy + dy, "steel.l")
    for dx in (-5, 5):
        cv.set(hx + dx, hy - 4, "gold.l")                            # horn tips
    cv.rect(hx - 2, hy + 3, hx + 3, hy + 5, "skin")
    cv.rect(hx - 4, hy + 3, hx - 3, hy + 5, "steel")                 # cheek guard
    cv.rect(hx - 2, hy + 6, hx + 3, hy + 7, "hair")                  # heavy beard
    cv.set(hx + 2, hy + 3, "hair.d")
    cv.set(hx + 3, hy + 3, "hair.d")
    cv.set(hx + 2, hy + 4, "hair.d" if p.hurt else "eye")
    cv.set(hx + 3, hy + 5, "skin.d")
    cv.set(hx + 4, hy + 4, "skin")
    cv.rect(hx + 4, hy + 5, hx + 4, hy + 9, "steel.m")               # trunk guard
    cv.set(hx + 5, hy + 9, "steel.l")
    cv.set(hx + 6, hy + 8, "steel.l")
    cv.set(hx + 6, hy + 7, "gold.l")                                  # tusk tip

    # arm + hammer
    sx, sy = hx + 6, sh + 2
    hxp, hyp = sx + p.hand[0], sy + p.hand[1]
    cv.line(sx, sy, hxp, hyp, "side")
    cv.line(sx, sy + 1, hxp, hyp + 1, "side")
    cv.line(sx, sy + 2, hxp, hyp + 2, "side")
    if p.hammer:
        a = math.radians(p.angle)
        ca, sa = math.cos(a), math.sin(a)
        tx, ty_ = hxp + ca * p.blade, hyp + sa * p.blade
        vert = abs(sa) > abs(ca)
        n = int(round(p.blade))
        for i in range(n + 1):
            bx, by = round(hxp + (tx - hxp) * i / n), round(hyp + (ty_ - hyp) * i / n)
            cv.set(bx, by, "leather.l")
            cv.set(bx + (1 if vert else 0), by + (0 if vert else 1), "leather.d")
        cx, cy = round(tx), round(ty_)
        w, h = (6, 4) if vert else (4, 6)
        x0, y0 = cx - w // 2, cy - h // 2
        cv.rect(x0, y0, x0 + w - 1, y0 + h - 1, "steel")
        if vert:
            cv.rect(x0, y0, x0, y0 + h - 1, "gold.m")
            cv.rect(x0 + w - 1, y0, x0 + w - 1, y0 + h - 1, "gold.m")
        else:
            cv.rect(x0, y0, x0 + w - 1, y0, "gold.m")
            cv.rect(x0, y0 + h - 1, x0 + w - 1, y0 + h - 1, "gold.m")
        cv.set(x0 + 2, y0 + 1, "steel.l")
    cv.rect(hxp, hyp, hxp + 1, hyp + 2, "gold")                      # gauntlet
    cv.set(hxp + 1, hyp + 1, "skin")
    for (x, y, r) in list(p.trail) + list(p.dust):
        cv.set(x, y, r)
    return cv


def lying():
    cv = Canvas()
    g = 29
    cv.rect(13, g - 3, 17, g, "side")           # legs
    cv.rect(17, g - 4, 21, g, "side")
    cv.rect(20, g - 3, 23, g, "leather")        # boots
    cv.rect(5, g - 6, 14, g, "side")            # torso (big)
    cv.rect(6, g - 7, 12, g - 7, "side")
    cv.rect(13, g - 5, 13, g, "gold")           # belt
    cv.rect(8, g - 5, 10, g - 3, "gold")        # medallion
    cv.rect(4, g - 8, 8, g - 3, "steel")        # pauldron
    cv.rect(0, g - 6, 3, g - 1, "steel")        # helm
    cv.rect(0, g - 7, 2, g - 7, "steel")
    cv.rect(0, g - 5, 3, g - 5, "gold")
    cv.rect(1, g - 4, 3, g - 2, "skin")
    cv.set(1, g - 3, "hair.d")
    cv.set(0, g - 9, "steel.l")                 # horns
    cv.set(1, g - 8, "steel.l")
    cv.set(3, g - 8, "steel.l")
    cv.set(4, g - 9, "steel.l")
    cv.set(0, g - 10, "gold.l")
    cv.line(10, g - 9, 21, g - 9, "leather.l")  # dropped hammer on the ground behind
    cv.rect(18, g - 12, 23, g - 10, "steel")
    cv.rect(18, g - 12, 23, g - 12, "gold.m")
    cv.rect(18, g - 10, 23, g - 10, "gold.m")
    return cv


def clips():
    P = pose
    idle = [
        P(), P(),
        P(dy=1, hand=(1, 2), angle=-60),
        P(dy=1, hand=(1, 2)),
    ]
    attack = [
        P(lean=-1, hand=(0, -3), angle=-95, blade=9),
        P(lean=-2, dy=-1, hand=(-1, -6), angle=-120, blade=9),
        P(lean=1, dy=1, hand=(2, -5), angle=-55, blade=9,
          trail=[(21, 5, "steel.l"), (22, 7, "steel.l"), (22, 10, "steel.l")]),
        P(lean=1, dy=3, hand=(1, 4), angle=72, blade=8, stride=2,
          dust=[(13, 29, "steel.l"), (14, 28, "leather.l"), (23, 27, "steel.l"), (23, 29, "leather.l"),
                (22, 25, "steel.l"), (12, 29, "leather.l")]),
        P(lean=1, dy=3, hand=(1, 4), angle=74, blade=8, stride=2,
          dust=[(12, 28, "leather.l"), (23, 26, "steel.l"), (23, 24, "leather.l")]),
        P(lean=0, dy=1, hand=(1, 2), angle=-35, blade=8),
    ]
    hurt = [
        P(lean=-2, dy=1, head_dy=-1, hurt=True, flash=0.45, hand=(1, 4), angle=-50),
        P(lean=-3, dy=2, hurt=True, hand=(1, 5), angle=-30, stride=-1),
    ]
    death = [
        P(lean=-3, dy=2, head_dy=-1, hurt=True, flash=0.45, hand=(1, 5), angle=-20),
        P(lean=-2, dy=4, head_dy=1, hurt=True, hand=(0, 6), angle=80, blade=8),
        "fall", "lying",
    ]
    return {"idle": idle, "attack": attack, "hurt": hurt, "death": death}


def build(spec, side):
    flash = 0.0
    if spec == "lying":
        px = F.shade(lying())
    elif spec == "fall":
        px = F.shear_back(F.shade(draw(pose(lean=2, dy=6, head_dy=2, hurt=True, hammer=False))), k=0.4)
    else:
        px = F.shade(draw(spec))
        flash = spec.flash
    return F.render(F.outline(px), F.palette(side), flash)


def make_frames(clip, side):
    return [build(s, side) for s in clips()[clip]]
