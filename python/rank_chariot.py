"""Chariot (车/俥): bare-headed charioteer, long spear with banner, war-wheel on the back."""
import math
import fighters as F

Canvas, Pose = F.Canvas, F.Pose


def _wheel(cv, cx, cy, spin, r=4):
    for y in range(cy - r - 1, cy + r + 2):
        for x in range(cx - r - 1, cx + r + 2):
            d = math.hypot(x - cx, y - cy)
            if r - 0.9 <= d <= r + 0.5:
                cv.set(x, y, "leather.l" if (x + y) % 3 else "leather.m")
    for k in range(4):                                  # spokes
        a = spin + k * math.pi / 4
        for t in range(1, r):
            for s in (1, -1):
                cv.set(round(cx + s * t * math.cos(a)), round(cy + s * t * math.sin(a)), "gold.d")
    cv.rect(cx, cy, cx + 1, cy + 1, "gold.l")           # hub


def draw(p):
    cv = Canvas()
    hx, ty = p.hx + p.lean, p.ty + p.dy
    foot, sh = 29, ty + 8
    hip = ty + 17
    _wheel(cv, hx - 5, sh + 6, p.spin)
    # legs
    back_x, front_x = hx - 3 - (1 if p.stride > 0 else 0), hx + p.stride
    for lx, bdx in ((back_x, 0), (front_x, 1)):
        cv.rect(lx, hip + 1, lx + 2, foot - 2, "cloth")
        cv.rect(lx, foot - 2, lx + 2 + bdx, foot, "leather")
        cv.set(lx + 1, foot - 3, "steel.m")
    # torso: tunic, leather cross-strap, belt, short tassets
    cv.rect(hx - 3, sh + 1, hx + 3, sh + 6, "side")
    cv.rect(hx - 3, sh + 7, hx + 3, sh + 7, "leather.m")
    cv.rect(hx - 3, sh + 8, hx + 4, hip, "side")
    cv.line(hx - 3, sh + 1, hx + 2, sh + 6, "leather.d")
    cv.set(hx + 1, sh + 7, "gold.l")
    cv.rect(hx + 2, sh, hx + 5, sh + 2, "steel")         # one big shoulder guard
    cv.set(hx + 3, sh + 1, "gold.m")
    cv.rect(hx - 4, sh, hx - 2, sh + 1, "steel")
    cv.rect(hx - 1, sh - 1, hx + 1, sh, "skin")
    # head: topknot, headband, face
    hy = ty + p.head_dy
    cv.rect(hx - 3, hy + 1, hx + 3, hy + 2, "hair")
    cv.rect(hx - 2, hy, hx + 2, hy, "hair")
    cv.rect(hx - 1, hy - 2, hx + 1, hy - 1, "hair")
    cv.set(hx, hy - 3, "hair")
    cv.rect(hx - 3, hy + 3, hx - 1, hy + 6, "hair")
    cv.rect(hx, hy + 3, hx + 3, hy + 6, "skin")
    cv.set(hx + 4, hy + 4, "skin")
    cv.rect(hx - 4, hy + 2, hx + 3, hy + 3, "side.l")      # bold headband
    for i in range(1, 5):                                 # tails
        cv.set(hx - 4 - i, hy + 2 + (i * p.tail) // 3 + (1 if i > 2 else 0), "side.l")
        cv.set(hx - 4 - i, hy + 3 + (i * p.tail) // 3 + (1 if i > 2 else 0), "side.m")
    cv.set(hx + 2, hy + 4, "hair.d" if p.hurt else "eye")
    if p.hurt:
        cv.set(hx + 2, hy + 5, "hair.d")
    cv.set(hx + 2, hy + 6, "skin.d"); cv.set(hx + 3, hy + 6, "skin.d")
    cv.set(hx + 1, hy + 5, "skin.l")
    # spear
    gx, gy = hx + 4 + p.grip[0], sh + 3 + p.grip[1]
    a = math.radians(p.angle)
    ux, uy = math.cos(a), math.sin(a)
    n = p.length
    pts = [(round(gx + ux * t), round(gy + uy * t)) for t in range(-p.butt, n + 1)]
    vert = abs(uy) > abs(ux)
    perp = (1, 0) if vert else (0, 1)
    for i, (x, y) in enumerate(pts):
        cv.set(x, y, "leather.l" if i % 4 else "leather.m")
    tipx, tipy = pts[-1]
    for k in range(1, 5):                                 # head: long steel blade
        x, y = round(gx + ux * (n - k + 1)), round(gy + uy * (n - k + 1))
        cv.set(x, y, "steel.l")
        if k >= 2:
            cv.set(x + perp[0], y + perp[1], "steel.d")
        if 2 <= k <= 3:
            cv.set(x - perp[0], y - perp[1], "steel.m")
    for k in range(1, 4):                                 # banner tassel under head
        x, y = round(gx + ux * (n - 4)), round(gy + uy * (n - 4))
        cv.set(x - round(ux * 0) + (0 if vert else 0), y + k, "side")
        if k < 3:
            cv.set(x - 1 + (0 if vert else -k + 1), y + k + (0 if vert else -k + 1) * 0, "side")
    cv.set(*pts[-5 if len(pts) > 5 else 0], "gold.l")
    # arms (front hand on grip, rear hand back along shaft)
    rx, ry = round(gx - ux * 4), round(gy - uy * 4)
    cv.line(hx + 3, sh + 2, gx, gy, "side")
    cv.line(hx + 3, sh + 3, gx, gy + 1, "side")
    cv.line(hx - 1, sh + 3, rx, ry, "side")
    cv.set(rx, ry, "skin"); cv.set(gx, gy, "skin"); cv.set(gx + 1, gy, "skin.d")
    for q in p.trail:
        cv.set(q[0], q[1], "steel.l")
    return cv


def lying():
    cv = Canvas()
    g = 29
    cv.rect(17, g - 5, 22, g - 1, "leather")             # fallen war wheel
    cv.rect(18, g - 4, 21, g - 2, "gold.d"); cv.rect(19, g - 3, 20, g - 3, "gold.l")
    cv.rect(14, g - 4, 17, g - 1, "cloth")               # legs
    cv.rect(17, g - 3, 19, g - 1, "leather")
    cv.rect(7, g - 5, 14, g - 1, "side")                  # torso
    cv.rect(10, g - 6, 14, g - 6, "side")
    cv.line(8, g - 5, 12, g - 1, "leather.d")
    cv.rect(13, g - 4, 13, g - 2, "leather.m")
    cv.rect(6, g - 6, 8, g - 2, "steel")
    cv.rect(2, g - 5, 6, g - 1, "hair")                  # head
    cv.rect(4, g - 4, 6, g - 2, "skin")
    cv.set(5, g - 4, "hair.d")
    cv.rect(1, g - 4, 2, g - 3, "side")                  # headband tails
    cv.set(0, g - 2, "side")
    cv.line(3, g - 8, 23, g - 8, "leather.l")            # dropped spear
    cv.line(19, g - 7, 23, g - 8, "steel.l"); cv.line(19, g - 9, 22, g - 8, "steel.d")
    cv.rect(10, g - 8, 11, g - 8, "side")
    return cv


def shear(px, k, foot=29):
    out = {}
    for (x, y), r in px.items():
        nx = x - round((foot - y) * k)
        if 0 <= nx < F.W:
            out[(nx, y)] = r
    return out


def clips():
    L = lambda **k: Pose(**{**dict(hx=10, spin=0.0, tail=0, grip=(0, 0), angle=-72, length=16, butt=6), **k})
    idle = [L(grip=(0, 1), tail=0), L(grip=(0, 1), spin=0.4, tail=1),
            L(dy=1, grip=(0, 2), spin=0.8, tail=2), L(dy=1, grip=(0, 2), spin=1.2, tail=1)]
    attack = [
        L(lean=-1, dy=1, grip=(-1, 3), angle=-30, length=14, butt=8, tail=-1, spin=0.3),
        L(lean=-2, dy=1, grip=(-2, 4), angle=-8, length=13, butt=9, tail=-2, spin=0.6),
        L(lean=1, dy=1, grip=(2, 3), angle=-4, length=17, butt=7, stride=2, tail=-3, spin=0.9,
          trail=[(8, 15), (9, 16)]),
        L(lean=3, dy=2, grip=(4, 4), angle=0, length=20, butt=4, stride=3, tail=-4, spin=1.2,
          trail=[(2, 17), (3, 18), (4, 17)]),
        L(lean=3, dy=2, grip=(3, 4), angle=0, length=19, butt=5, stride=3, tail=-3, spin=1.5),
        L(lean=1, dy=1, grip=(1, 2), angle=-30, length=16, butt=6, stride=1, tail=-1, spin=1.8),
    ]
    hurt = [L(lean=-2, dy=1, head_dy=-1, hurt=True, flash=0.45, grip=(0, 3), angle=-55, tail=2),
            L(lean=-3, dy=2, hurt=True, grip=(-1, 5), angle=-40, tail=3, stride=-1)]
    death = [L(lean=-3, dy=2, head_dy=-1, hurt=True, flash=0.45, grip=(-1, 5), angle=-35, tail=3),
             L(lean=-1, dy=4, head_dy=1, hurt=True, grip=(-2, 6), angle=-20, length=14, tail=3),
             "fall", "lying"]
    return {"idle": idle, "attack": attack, "hurt": hurt, "death": death}


def make_frames(clip, side):
    pal = F.palette(side)
    out = []
    for s in clips()[clip]:
        flash = 0.0
        if s == "lying":
            px = F.shade(lying())
        elif s == "fall":
            base = Pose(hx=10, spin=1.0, tail=3, grip=(-3, 7), angle=-10, length=12, butt=6,
                        lean=2, dy=6, head_dy=2, hurt=True, stride=-1)
            px = shear(F.shade(draw(base)), 0.45)
        else:
            px = F.shade(draw(s)); flash = s.flash
        out.append(F.render(F.outline(px), pal, flash))
    return out
