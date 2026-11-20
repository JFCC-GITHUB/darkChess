"""Horse (马/傌): mounted cavalry officer on a brown warhorse with a curved sabre."""
import math
import fighters as F

Canvas, Pose = F.Canvas, F.Pose


def draw(p):
    cv = Canvas()
    x0 = 1 + p.dx
    by = p.by                       # body bob (down)
    rear = p.rear                   # front end raised
    # tail (behind)
    for i, (dx, dy) in enumerate(((0, 0), (-1, 1), (-2, 2), (-2, 3), (-3, 4), (-3, 5))):
        cv.set(x0 + dx, 18 + by + dy + (p.tail if i > 2 else 0), "hair")
        cv.set(x0 + dx + 1, 18 + by + dy + (p.tail if i > 2 else 0), "hair")
    # legs: rear pair, front pair (foot lift per leg)
    legs = ((x0 + 2, p.l[0]), (x0 + 4, p.l[1]), (x0 + 11 + p.fx, p.l[2]), (x0 + 13 + p.fx, p.l[3]))
    for i, (lx, lift) in enumerate(legs):
        top = 23 + by
        bot = 29 - lift
        if i >= 2:
            top -= 0
            bot = 29 - lift - rear
        cv.rect(lx, top, lx + 1, bot - 2, "leather")
        cv.rect(lx, bot - 1, lx + 1, bot, "hair.d")
        cv.set(lx, bot - 2, "steel.m")                    # greave
    # body
    cv.rect(x0 + 1, 17 + by, x0 + 14, 23 + by, "leather")
    cv.rect(x0, 18 + by, x0 + 1, 22 + by, "leather")      # rump
    cv.rect(x0 + 12, 16 + by, x0 + 15, 22 + by, "leather")  # chest
    # blanket and saddle
    cv.rect(x0 + 4, 17 + by, x0 + 10, 21 + by, "side")
    cv.rect(x0 + 4, 21 + by, x0 + 10, 21 + by, "gold.m")
    cv.rect(x0 + 12, 19 + by, x0 + 14, 20 + by, "steel")   # chest plate
    # neck + head
    nx, ny = x0 + 13 + rear // 2, 11 + by - rear // 2
    for y in range(ny, 18 + by):
        cv.rect(nx - (y - ny) // 3 - 1 + 1, y, nx + 2 + p.neck, y, "leather")
    cv.rect(nx + 1, ny - 1, nx + 6, ny + 2, "leather")
    cv.rect(nx + 5, ny + 2, nx + 7, ny + 4, "leather")
    cv.set(nx + 7, ny + 4, "skin.d")                       # muzzle
    cv.rect(nx + 5, ny - 1, nx + 6, ny + 1, "steel")      # chamfron
    cv.set(nx + 3, ny - 2, "leather"); cv.set(nx + 2, ny - 2, "leather")  # ears
    cv.set(nx + 3, ny + 1, "eye" if not p.hurt else "hair.d")
    cv.line(nx + 4, ny + 2, nx + 7, ny + 2, "gold.m")      # bridle
    for i in range(0, 7):                                  # mane
        cv.set(nx - 1 - i // 3 + 1, ny - 1 + i + (p.tail if i > 4 else 0), "hair")
    # rider
    hx = x0 + 7 + p.lean
    ty = 2 + by + p.rdy
    hy = ty
    sh = ty + 8
    cv.rect(hx - 1, 16 + by, hx + 3, 20 + by, "cloth")          # thigh
    cv.rect(hx + 1, 20 + by, hx + 3, 23 + by, "leather")        # boot
    cv.rect(hx + 1, 24 + by, hx + 3, 24 + by, "steel.m")        # stirrup
    cv.rect(hx - 3, sh + 1, hx + 3, sh + 6, "side")
    cv.rect(hx - 3, sh + 6, hx + 3, sh + 6, "gold")
    cv.rect(hx + 1, sh, hx + 4, sh + 2, "steel")
    cv.rect(hx - 4, sh, hx - 2, sh + 1, "steel")
    cv.rect(hx - 1, sh - 1, hx + 1, sh, "skin")
    # helmet: steel dome, gold ring, brim, neck flap
    cv.rect(hx - 2, hy, hx + 2, hy, "steel")
    cv.rect(hx - 3, hy + 1, hx + 3, hy + 2, "steel")
    cv.rect(hx - 4, hy + 3, hx - 1, hy + 5, "steel")
    cv.rect(hx - 4, hy + 2, hx + 4, hy + 2, "gold")
    cv.set(hx, hy - 1, "gold"); cv.set(hx, hy - 2, "gold.l")
    cv.rect(hx - 1, hy + 3, hx + 3, hy + 6, "skin")
    cv.set(hx + 4, hy + 4, "skin")
    cv.set(hx + 2, hy + 3, "hair.d"); cv.set(hx + 3, hy + 3, "hair.d")
    cv.set(hx + 2, hy + 4, "hair.d" if p.hurt else "eye")
    cv.set(hx + 2, hy + 6, "skin.d"); cv.set(hx + 3, hy + 6, "skin.d")
    # streaming scarf
    for i in range(1, 7):
        cv.set(hx - 3 - i, hy + 5 + (i * p.scarf) // 4 + (i % 2), "side.l")
        cv.set(hx - 3 - i, hy + 6 + (i * p.scarf) // 4 + (i % 2), "side.m")
    # sabre arm
    sx, sy = hx + 3, sh + 2
    hxx, hyy = sx + p.hand[0], sy + p.hand[1]
    a = p.angle
    for t in range(0, p.blade + 1):
        ang = math.radians(a + p.curve * t)
        a_x = hxx + sum(math.cos(math.radians(a + p.curve * k)) for k in range(t))
        a_y = hyy + sum(math.sin(math.radians(a + p.curve * k)) for k in range(t))
        cv.set(round(a_x), round(a_y), "steel.l")
        cv.set(round(a_x) + 1, round(a_y) + 1, "steel.d")
    cv.rect(hxx - 1, hyy - 1, hxx + 1, hyy + 1, "gold.m")
    cv.line(sx, sy, hxx, hyy, "side"); cv.line(sx, sy + 1, hxx, hyy + 1, "side")
    cv.set(hxx, hyy, "skin")
    for q in p.trail:
        cv.set(q[0], q[1], "steel.l")
    return cv


def lying():
    cv = Canvas()
    g = 29
    cv.rect(4, g - 5, 14, g - 1, "leather")                # horse on its side, head left
    cv.rect(5, g - 6, 13, g - 6, "leather")
    cv.rect(6, g - 4, 11, g - 3, "side")                   # blanket
    cv.rect(6, g - 2, 11, g - 2, "gold.m")
    for lx in (6, 8, 11, 13):                              # stiff legs up
        cv.rect(lx, g - 10, lx, g - 7, "leather.m")
        cv.set(lx, g - 11, "hair.d")
    cv.rect(0, g - 3, 4, g - 1, "leather")                 # head
    cv.rect(0, g - 2, 1, g - 1, "steel")
    cv.set(2, g - 3, "eye")
    cv.rect(14, g - 2, 16, g - 1, "hair")                  # tail
    cv.rect(17, g - 2, 20, g - 1, "cloth")                 # rider legs
    cv.rect(20, g - 3, 22, g - 1, "side")                  # rider torso
    cv.rect(19, g - 3, 19, g - 1, "gold.m")
    cv.rect(22, g - 4, 23, g - 1, "steel")                 # helmet
    cv.set(23, g - 5, "gold.m")
    cv.rect(22, g - 2, 23, g - 1, "skin")
    cv.line(15, g - 5, 23, g - 6, "steel.l")               # dropped sabre
    cv.line(15, g - 4, 22, g - 5, "steel.d")
    return cv


def shear(px, k, foot=29):
    out = {}
    for (x, y), r in px.items():
        nx = x - round((foot - y) * k)
        if 0 <= nx < F.W:
            out[(nx, y)] = r
    return out


def clips():
    D = dict(dx=0, by=0, rear=0, l=(0, 0, 0, 0), fx=0, tail=0, neck=0, lean=0, rdy=0, scarf=0,
             hand=(3, -1), angle=-85, curve=7, blade=10, hurt=False, flash=0.0, trail=[])
    L = lambda **k: Pose(**{**D, **k})
    idle = [L(l=(0, 0, 0, 0), scarf=0), L(by=1, l=(0, 0, 0, 1), scarf=1, tail=1),
            L(by=0, l=(0, 0, 0, 0), scarf=2, tail=1), L(by=1, l=(0, 1, 0, 0), scarf=1)]
    attack = [
        L(lean=-1, rear=1, by=1, hand=(2, -4), angle=-150, curve=-10, scarf=1, l=(0, 0, 0, 0)),
        L(lean=-2, rear=3, by=1, hand=(1, -5), angle=-165, curve=-10, scarf=2, tail=1),
        L(dx=1, rear=1, lean=1, hand=(4, -3), angle=-60, curve=10, scarf=3, l=(1, 0, 0, 0), fx=1,
          trail=[(15, 3), (16, 3), (17, 4)]),
        L(dx=3, lean=3, by=1, hand=(6, 1), angle=5, curve=14, blade=9, scarf=4, l=(0, 2, 1, 0), fx=1,
          trail=[(19, 5), (21, 7), (22, 10)]),
        L(dx=3, lean=3, by=1, hand=(6, 4), angle=50, curve=12, blade=8, scarf=4, l=(2, 0, 0, 1), fx=1),
        L(dx=1, lean=1, hand=(5, 0), angle=-80, curve=12, scarf=2),
    ]
    hurt = [L(dx=-1, lean=-2, by=1, hurt=True, flash=0.45, hand=(4, 3), angle=-50, scarf=-1, tail=1, rear=1),
            L(dx=-2, lean=-3, by=1, rdy=1, hurt=True, hand=(4, 5), angle=-30, scarf=-2, tail=2, rear=2)]
    death = [L(dx=-1, lean=-3, by=1, hurt=True, flash=0.45, rear=3, hand=(3, 4), angle=-40, scarf=-2),
             L(dx=-2, lean=-4, by=2, rdy=1, hurt=True, rear=5, hand=(2, 6), angle=-20, scarf=-2, tail=2),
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
            px = shear(F.shade(draw(Pose(**{**clips()["hurt"][1].__dict__, "by": 3, "rear": 6, "rdy": 3,
                                            "lean": -5, "angle": -10}))), 0.35)
        else:
            px = F.shade(draw(s)); flash = s.flash
        out.append(F.render(F.outline(px), pal, flash))
    return out
