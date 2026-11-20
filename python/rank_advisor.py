"""Advisor (shi): slim robed strategist with a tall scholar's hat, long sleeves, feather fan."""
import math
import fighters as F
from fighters import Canvas, Pose as _P


def pose(**kw):
    d = dict(hx=9, ty=5, lean=0, dy=0, head_dy=0, sway=0, hand=(5, 5), angle=-70, hurt=False,
             flash=0.0, trail=(), burst=(), fan=True, fanlen=5, tilt=0)
    d.update(kw)
    return _P(**d)


def draw(p):
    cv = Canvas()
    hx = p.hx + p.lean
    hy = p.ty + p.dy + p.head_dy
    sh = p.ty + p.dy + 6
    foot = 29

    # robe: slim shoulders widening to the hem, sway shifts the hem back/forward
    for y in range(sh, foot - 1):
        t = (y - sh) / (foot - 2 - sh)
        left = hx - 3 - round(t * 2) + round(p.sway * t)
        right = hx + 2 + round(t * 2) + round(p.sway * t * 0.5)
        cv.rect(left, y, right, y, "side")
    cv.rect(hx - 6 + round(p.sway), foot - 2, hx + 4, foot - 2, "gold")       # hem trim
    cv.rect(hx - 1, sh, hx + 2, sh + 5, "cloth")                              # inner robe / chest panel
    cv.line(hx - 2, sh, hx + 1, sh + 6, "gold")                               # crossed collar
    cv.line(hx + 3, sh, hx, sh + 6, "gold")
    cv.rect(hx - 3, sh + 7, hx + 3, sh + 7, "gold")                           # sash
    cv.set(hx + 1, sh + 8, "gold.l")
    cv.set(hx, sh + 9, "gold.m")
    # shoes
    cv.rect(hx - 2, foot - 1, hx + 1, foot, "leather")
    cv.rect(hx + 2, foot - 1, hx + 4, foot, "leather")
    # neck
    cv.rect(hx - 1, sh - 1, hx + 1, sh - 1, "skin")

    # head: face, hair, white beard
    cv.rect(hx - 1, hy + 2, hx + 3, hy + 5, "skin")
    cv.set(hx + 4, hy + 4, "skin")
    cv.rect(hx - 3, hy + 1, hx - 2, hy + 7, "hair")                           # long hair behind
    cv.rect(hx - 2, hy + 6, hx - 1, hy + 8, "hair")
    cv.rect(hx + 1, hy + 5, hx + 3, hy + 5, "steel.l")                         # moustache
    cv.rect(hx + 1, hy + 6, hx + 2, hy + 7, "steel.l")                         # beard
    cv.set(hx + 1, hy + 8, "steel.m")
    cv.set(hx + 2, hy + 3, "hair.d")                                          # brow
    cv.set(hx + 3, hy + 3, "hair.d")
    cv.set(hx + 2, hy + 4, "hair.d" if p.hurt else "eye")
    cv.set(hx + 1, hy + 4, "skin.l")
    # tall scholar hat with gold band and winged back flaps
    cv.rect(hx - 2, hy - 4, hx + 2, hy, "cloth")
    cv.rect(hx - 3, hy - 4, hx - 3, hy, "side")
    cv.rect(hx - 2, hy - 5, hx + 1, hy - 5, "side")
    cv.rect(hx - 3, hy + 1, hx + 3, hy + 1, "gold")                            # brim band
    cv.rect(hx - 2, hy - 2, hx + 2, hy - 2, "gold")                            # upper band
    cv.set(hx, hy - 6, "gold.l")                                               # finial
    for k in range(4):                                                         # wing-flap
        cv.set(hx - 4 - k, hy - 1 + (k // 2), "gold" if k % 2 == 0 else "side")

    # arm: long wide sleeve to hand holding a feather fan
    sx, sy = hx + 2, sh + 2
    hxp, hyp = sx + p.hand[0], sy + p.hand[1]
    cv.line(sx, sy, hxp, hyp, "cloth")
    cv.line(sx, sy + 1, hxp, hyp + 1, "cloth")
    cv.line(sx - 1, sy + 2, hxp - 1, hyp + 2, "cloth")
    cv.rect(hxp - 1, hyp - 1, hxp, hyp + 2, "gold")                            # cuff
    cv.rect(hxp, hyp, hxp + 1, hyp + 1, "skin")
    if p.fan:
        a = math.radians(p.angle)
        ca, sa = math.cos(a), math.sin(a)
        n = p.fanlen
        ex, ey = hxp + ca * n, hyp + sa * n
        cv.line(hxp, hyp, round(ex), round(ey), "gold.m")                      # handle
        # fan leaf: ring of feathers around tip
        cx, cy = ex + ca * 2, ey + sa * 2
        for ox in range(-3, 4):
            for oy in range(-3, 4):
                d = ox * ox + oy * oy
                if d <= 9 and not (abs(ox) == 3 and abs(oy) == 3):
                    cv.set(round(cx + ox), round(cy + oy),
                           "steel.m" if (ox + oy >= 3 or d > 8) else "steel.l")
        cv.line(round(cx - ca * 2), round(cy - sa * 2), round(cx + ca * 2), round(cy + sa * 2), "side.m")  # spine
        cv.set(round(cx), round(cy), "gold.l")
    for (x, y, r) in p.trail:
        cv.set(x, y, r)
    for (x, y, r) in p.burst:
        cv.set(x, y, r)
    return cv


def lying():
    cv = Canvas()
    g = 29
    cv.rect(3, g - 1, 15, g, "side")           # robe spread
    cv.rect(5, g - 3, 14, g - 2, "side")
    cv.rect(6, g - 3, 11, g - 3, "cloth")
    cv.rect(12, g - 3, 12, g - 1, "gold")
    cv.rect(15, g - 2, 18, g, "side")
    cv.rect(18, g - 1, 20, g, "leather")       # shoes
    cv.rect(1, g - 4, 5, g - 1, "skin")        # face up at left
    cv.rect(1, g - 5, 5, g - 5, "gold")        # hat band, hat fallen beside
    cv.set(3, g - 3, "hair.d")
    cv.rect(2, g - 2, 4, g - 1, "steel.l")     # beard
    cv.rect(0, g - 6, 2, g - 6, "cloth")
    cv.rect(7, g - 5, 9, g - 4, "cloth")       # sleeve across chest
    cv.rect(9, g - 5, 10, g - 5, "skin")
    cv.line(14, g - 6, 21, g - 6, "gold.m")    # dropped fan handle
    cv.rect(19, g - 9, 23, g - 6, "steel.l")
    cv.rect(20, g - 8, 22, g - 7, "steel.m")
    cv.set(21, g - 8, "gold.l")
    cv.rect(14, g - 12, 15, g - 10, "cloth")   # hat toppled
    cv.rect(13, g - 9, 16, g - 9, "gold")
    return cv


def clips():
    P = pose
    idle = [
        P(hand=(5, 4), angle=-72),
        P(hand=(5, 4), angle=-70, sway=-1),
        P(dy=1, hand=(5, 4), angle=-68, sway=-1),
        P(dy=1, hand=(5, 4), angle=-70),
    ]
    attack = [
        P(lean=-1, hand=(2, -2), angle=-140, sway=-1, fanlen=4),
        P(lean=-2, hand=(1, -3), angle=-165, sway=-2, fanlen=4),
        P(lean=1, dy=1, hand=(6, 0), angle=-50, sway=1,
          trail=[(14, 8, "steel.l"), (15, 7, "steel.l"), (16, 7, "steel.l")]),
        P(lean=3, dy=1, hand=(8, 3), angle=0, sway=2, fanlen=5,
          trail=[(17, 8, "steel.l"), (18, 6, "steel.l"), (19, 5, "gold.l")],
          burst=[(21, 13, "gold.l"), (20, 15, "gold.l"), (22, 15, "steel.l"), (21, 17, "gold.l"),
                 (23, 14, "gold.l"), (19, 12, "steel.l"), (22, 18, "steel.l")]),
        P(lean=3, dy=1, hand=(8, 4), angle=10, sway=2, burst=[(22, 14, "gold.l"), (21, 16, "steel.l")]),
        P(lean=1, hand=(6, 3), angle=-40, sway=0),
    ]
    hurt = [
        P(lean=-2, dy=1, head_dy=-1, hurt=True, flash=0.45, hand=(5, 6), angle=-50, sway=2),
        P(lean=-3, dy=2, hurt=True, hand=(5, 7), angle=-30, sway=3),
    ]
    death = [
        P(lean=-3, dy=2, head_dy=-1, hurt=True, flash=0.45, hand=(4, 6), angle=-20, sway=3),
        P(lean=-1, dy=4, head_dy=1, hurt=True, hand=(3, 6), angle=-100, sway=3),
        "fall", "lying",
    ]
    return {"idle": idle, "attack": attack, "hurt": hurt, "death": death}


def build(spec, side):
    flash = 0.0
    if spec == "lying":
        px = F.shade(lying())
    elif spec == "fall":
        base = pose(lean=2, dy=6, head_dy=2, hurt=True, fan=False, sway=3)
        px = F.shear_back(F.shade(draw(base)))
    else:
        px = F.shade(draw(spec))
        flash = spec.flash
    return F.render(F.outline(px), F.palette(side), flash)


def make_frames(clip, side):
    return [build(s, side) for s in clips()[clip]]
