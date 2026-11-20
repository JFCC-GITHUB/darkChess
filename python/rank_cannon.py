"""Cannon (包/炮): a gunner with goggles and a linstock beside a small wheeled cannon.

Stays in place; the muzzle points right at about mid-height (x=22, y=17) where the game
spawns its projectile. make_frames(clip, side) -> list of 24x32 RGBA frames facing right.
"""
import math
import fighters as F
from fighters import Canvas, Pose, shade, outline, render, palette, hexc, W, H

MUZZLE = (22, 17)
SMOKE = [hexc("#E4E4EC"), hexc("#B4B4C4"), hexc("#7E7E94")]      # light, mid, dark
FLASH = [hexc("#FFFFE6"), hexc("#FFE060"), hexc("#FF8A28")]       # core, mid, edge


def wheel(cv, cx, cy, spin):
    for y in range(cy - 4, min(cy + 4, 29)):
        for x in range(cx - 4, cx + 4):
            d = math.hypot(x - cx + 0.0, y - cy + 0.0)
            if 2.3 <= d <= 3.7:
                cv.set(x, y, "leather.l")
            elif d < 2.3:
                cv.set(x, y, "leather.d")
    if spin % 2 == 0:
        for (dx, dy) in ((0, -2), (0, 2), (-2, 0), (2, 0)):
            cv.set(cx + dx, cy + dy, "leather")
    else:
        for (dx, dy) in ((-1, -1), (1, 1), (-1, 1), (1, -1)):
            cv.set(cx + dx, cy + dy, "leather")
    cv.set(cx, cy, "gold.m")


def draw_cannon(p):
    cv = Canvas()
    hx = 4 + p.lean
    t = 9 + p.dy
    foot = 29
    r = p.rec

    # powder keg beside the gunner
    cv.rect(8, 26, 10, 29, "leather")
    cv.rect(8, 27, 10, 27, "gold.d")
    cv.rect(8, 29, 10, 29, "gold.d")
    cv.set(9, 26, "leather.l")

    # scarf tail (behind)
    for i, dx in enumerate((4, 5, 6)):
        cv.set(hx - dx, t + 6 + (p.sway if i else 0), "cloth")
    cv.set(hx - 4, t + 7, "cloth")
    # legs
    for lx in (hx - 2, hx + 1):
        cv.rect(lx, t + 14, lx + 1, foot - 2, "cloth")
        cv.rect(lx, foot - 1, lx + 2, foot, "leather")
    # coat, apron, belt
    cv.rect(hx - 3, t + 7, hx + 2, t + 13, "side")
    cv.rect(hx - 1, t + 9, hx + 2, t + 13, "leather")
    cv.rect(hx - 3, t + 11, hx + 2, t + 11, "gold.d")
    cv.set(hx + 1, t + 11, "gold.l")
    cv.set(hx - 2, t + 8, "gold.m")
    cv.set(hx - 2, t + 10, "gold.m")                       # powder flask strap
    # head: round leather cap, goggles, face, scarf
    cv.rect(hx - 2, t, hx + 2, t, "leather")
    cv.rect(hx - 3, t + 1, hx + 3, t + 1, "leather")
    cv.rect(hx - 3, t + 2, hx + 1, t + 2, "leather.d")
    cv.set(hx + 1, t + 2, "gold.m")
    cv.set(hx + 2, t + 2, "steel.l")
    cv.set(hx + 3, t + 2, "steel.l")
    cv.set(hx + 4, t + 2, "gold.m")
    cv.rect(hx - 1, t + 3, hx + 3, t + 5, "skin")
    cv.set(hx + 4, t + 4, "skin")
    cv.set(hx + 2, t + 5, "hair.d")                          # moustache
    cv.set(hx + 3, t + 5, "hair.d")
    cv.set(hx + 3, t + 3, "skin.d")
    if p.hurt:
        cv.set(hx + 2, t + 4, "hair.d")
        cv.set(hx + 3, t + 4, "hair.d")
    else:
        cv.set(hx + 2, t + 4, "eye")
    cv.rect(hx - 3, t + 6, hx + 3, t + 6, "side")             # scarf
    cv.set(hx + 3, t + 6, "side.l")

    # arm + linstock
    sx, sy = hx + 3, t + 8
    ax, ay = p.hand
    hand = (hx + ax, t + ay)
    foot_pt = (hand[0] + p.tail[0], hand[1] + p.tail[1])
    tip = (hand[0] + p.tip[0], hand[1] + p.tip[1])
    cv.line(foot_pt[0], foot_pt[1], tip[0], tip[1], "leather.l")
    cv.line(sx, sy, hand[0], hand[1], "side")
    cv.line(sx, sy + 1, hand[0], hand[1] + 1, "side")
    cv.set(hand[0], hand[1], "skin")
    cv.set(hand[0] + 1, hand[1], "skin.d")
    if p.lit:
        cv.set(tip[0], tip[1], "gold.l")
        cv.set(tip[0], tip[1] - 1, "gold.m")
        if p.lit > 1:
            cv.set(tip[0] + 1, tip[1] - 1, "gold.l")
            cv.set(tip[0] - 1, tip[1] - 2, "gold.m")

    # cannon (moves with recoil r)
    cv.rect(12 + r, 19, 19 + r, 21, "leather")
    cv.rect(12 + r, 21, 19 + r, 21, "leather.d")
    wheel(cv, 15 + r, 25, p.spin)
    cv.rect(11 + r, 15, 20 + r, 18, "steel.m")
    cv.rect(11 + r, 15, 20 + r, 15, "steel.l")
    cv.rect(11 + r, 18, 20 + r, 18, "steel.d")
    cv.rect(13 + r, 14, 14 + r, 14, "steel.d")               # touch-hole boss
    cv.rect(10 + r, 16, 10 + r, 17, "steel.d")               # breech
    cv.set(9 + r, 16, "steel.d")
    cv.rect(16 + r, 14, 16 + r, 19, "gold.d")                # reinforcing ring
    cv.rect(21 + r, 14, 22 + r, 19, "gold")                  # muzzle flare
    cv.rect(21 + r, 14, 22 + r, 14, "gold.l")
    cv.set(22 + r, 16, "eye")                                # dark bore
    cv.set(22 + r, 17, "eye")
    return cv


def puff(fx, cx, cy, rad):
    for y in range(cy - rad, cy + rad + 1):
        for x in range(cx - rad, cx + rad + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= rad + 0.3:
                k = math.hypot(x - cx + rad * 0.5, y - cy + rad * 0.5) / (rad * 1.6)
                fx[(x, y)] = SMOKE[0] if k < 0.5 else SMOKE[1] if k < 0.85 else SMOKE[2]


def flash(fx, size, mx):
    if size <= 0:
        return
    for dy in range(-size, size + 1):
        for dx in range(-size - 1, 3):
            d = abs(dy) + max(0, -dx) * 0.8 + max(0, dx) * 1.2
            x, y = mx + dx, 17 + dy
            if d <= size + 0.2:
                fx[(x, y)] = FLASH[0] if d <= size * 0.4 else FLASH[1] if d <= size * 0.75 else FLASH[2]
    for dx, dy in ((2, -size - 1), (2, size + 1), (3, 0), (-size, -size - 1), (-size, size + 1)):
        fx[(mx + dx, 17 + dy)] = FLASH[2]


def P(**kw):
    p = Pose(lean=0, dy=0, rec=0, sway=0, hand=(5, 9), tail=(-1, 8), tip=(1, -8),
             lit=1, spin=0, hurt=False, flash=0.0, fx=lambda d: None, smoke_wisp=0)
    p.__dict__.update(kw)
    return p


def clips():
    idle = [
        P(fx=lambda d: puff(d, 22, 12, 1)),
        P(dy=1, sway=1, spin=0, lit=2, fx=lambda d: puff(d, 22, 10, 1)),
        P(dy=1, sway=1, fx=lambda d: (puff(d, 23, 8, 1), d.__setitem__((22, 12), SMOKE[1]))),
        P(sway=0, lit=2),
    ]
    aim = dict(hand=(6, 5), tail=(-3, 14), tip=(4, -8))
    attack = [
        P(dy=1, lean=0, hand=(6, 5), tail=(-3, 14), tip=(4, -8), lit=2),
        P(dy=1, lean=-1, hand=(6, 5), tail=(-3, 14), tip=(6, -5), lit=2, sway=1,
          fx=lambda d: d.update({(13, 13): FLASH[1], (14, 12): FLASH[2], (12, 12): FLASH[0]})),
        P(dy=1, lean=-1, rec=-2, sway=2, spin=1, hurt=True, lit=0, hand=(5, 8), tail=(-1, 8), tip=(1, -8),
          fx=lambda d: (flash(d, 5, 22 - 2), puff(d, 20, 12, 2))),
        P(dy=1, lean=-2, rec=-3, sway=2, spin=0, hurt=True, lit=0, hand=(4, 8), tail=(-1, 8), tip=(0, -8),
          fx=lambda d: (flash(d, 2, 19), puff(d, 21, 15, 3), puff(d, 21, 11, 2), puff(d, 17, 11, 2))),
        P(dy=1, lean=-1, rec=-2, sway=1, spin=1, lit=0, hand=(5, 8), tail=(-1, 8), tip=(1, -8),
          fx=lambda d: (puff(d, 22, 14, 2), puff(d, 21, 9, 3), puff(d, 17, 8, 2))),
        P(rec=-1, sway=0, spin=0, lit=0, fx=lambda d: (puff(d, 22, 8, 2), puff(d, 18, 7, 1),
                                                     d.__setitem__((23, 4), SMOKE[2]))),
    ]
    hurt = [
        P(lean=-2, dy=1, hurt=True, flash=0.5, rec=-1, sway=2, lit=0, hand=(4, 9), tail=(-1, 8), tip=(0, -8)),
        P(lean=-3, dy=2, hurt=True, rec=-1, sway=2, lit=0, hand=(3, 10), tail=(-1, 8), tip=(0, -8)),
    ]
    death = [
        P(lean=-2, dy=1, hurt=True, flash=0.5, rec=-1, sway=2, lit=0, hand=(4, 9), tail=(-1, 8), tip=(0, -8)),
        P(lean=-3, dy=3, hurt=True, rec=-1, sway=3, lit=0, hand=(2, 11), tail=(-2, 6), tip=(-3, -4)),
        "fall",
        "lying",
    ]
    return {"idle": idle, "attack": attack, "hurt": hurt, "death": death}


def draw_lying():
    cv = Canvas()
    g = 29
    cv.rect(8, g - 2, 12, g, "cloth")            # legs
    cv.rect(12, g - 2, 14, g, "leather")         # boots
    cv.rect(4, g - 3, 9, g, "side")              # coat
    cv.rect(6, g - 2, 9, g, "leather")           # apron
    cv.set(5, g - 1, "gold.m")
    cv.rect(1, g - 4, 4, g - 1, "leather")       # cap
    cv.set(0, g - 3, "leather")
    cv.set(0, g - 2, "leather")
    cv.rect(3, g - 3, 4, g - 3, "leather.d")
    cv.set(4, g - 3, "steel.l")
    cv.rect(2, g, 4, g, "skin")
    cv.rect(1, g - 1, 3, g - 1, "skin")
    cv.set(3, g - 2, "skin.d")
    cv.rect(4, g - 4, 8, g - 4, "cloth")          # scarf tail
    cv.line(2, g - 5, 1, g - 5, "cloth")
    return cv


def build(spec, side):
    pal = palette(side)
    fx = {}
    flashv = 0.0
    if spec == "lying":
        px = shade(draw_lying())
        c = Canvas()
        c.px = draw_cannon(P(lit=0, rec=0)).px
        # cannon intact behind the fallen gunner; keg and carriage stay
        base = shade(c)
        # drop gunner pixels (x<8 region) from the standing canvas, keep cannon + keg
        base = {k: v for k, v in base.items() if k[0] >= 8}
        base.update(px)
        px = base
        fx_d = {}
        puff(fx_d, 20, 12, 2)
        puff(fx_d, 18, 8, 1)
        fx = fx_d
    elif spec == "fall":
        p = P(lean=2, dy=7, hurt=True, sway=3, lit=0, hand=(1, 12), tail=(-1, 2), tip=(-2, -3), rec=-1)
        full = draw_cannon(p)
        gun = Canvas()
        cannon = Canvas()
        for k, v in full.px.items():
            (gun if k[0] < 8 else cannon).px[k] = v
        px = shade(cannon)
        px.update(F.shear_back(shade(gun), 0.35))
        fx_d = {}
        puff(fx_d, 21, 14, 2)
        fx = fx_d
    else:
        px = shade(draw_cannon(spec))
        flashv = spec.flash
        spec.fx(fx)
    img = render(outline(px), pal, flashv)
    for (x, y), c in fx.items():
        if 0 <= x < W and 0 <= y < H:
            img.putpixel((x, y), c + (255,))
    return img


def make_frames(clip, side):
    return [build(s, side) for s in clips()[clip]]
