#!/usr/bin/env python3
"""Place scenes for Udaya's living wallpaper.

Every place theme gets its own landscape: silhouettes drawn on a 1440x900
canvas in three layers (back -> front, coloured by the theme's hill colours
so they follow the time of day), an optional lake/sea/river with sun
reflection, decor in theme colours (snow caps, prayer flags, sand) and
lights that switch on after sunset (windows, street lamps, diyas).

All shapes are emitted clockwise (screen coords, y down) and drawn with a
winding fill, so overlapping parts merge; counter-clockwise shapes cut holes
(arches, windows).
"""
import math
import random

# ---------------------------------------------------------------- helpers
def _f(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def _area(pts):
    return sum(x1 * y2 - x2 * y1 for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1])) / 2


def poly(pts, hole=False):
    pts = list(pts)
    if (_area(pts) < 0) != hole:
        pts.reverse()
    return "M" + " L".join(f"{_f(x)} {_f(y)}" for x, y in pts) + "Z"


def rect(x, y, w, h, hole=False):
    return poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], hole)


def dome(cx, y, r, h=None):
    """Half-ellipse dome sitting on y (clockwise: left, over the top, right)."""
    h = h or r
    return f"M{_f(cx - r)} {_f(y)} A{_f(r)} {_f(h)} 0 0 1 {_f(cx + r)} {_f(y)}Z"


def onion(cx, y, r, tip=None):
    """Onion dome with a pointed tip."""
    tip = tip or r * 1.9
    return (f"M{_f(cx - r)} {_f(y)} C{_f(cx - r * 1.25)} {_f(y - r * 0.9)}, {_f(cx - r * 0.2)} {_f(y - r * 1.2)}, "
            f"{_f(cx)} {_f(y - tip)} C{_f(cx + r * 0.2)} {_f(y - r * 1.2)}, {_f(cx + r * 1.25)} {_f(y - r * 0.9)}, "
            f"{_f(cx + r)} {_f(y)}Z")


def arch_hole(x, y, w, h):
    """Arched opening (counter-clockwise, cuts a hole): x,y = bottom-left."""
    r = w / 2
    return (f"M{_f(x)} {_f(y)} L{_f(x + w)} {_f(y)} L{_f(x + w)} {_f(y - h + r)} "
            f"A{_f(r)} {_f(r)} 0 0 0 {_f(x)} {_f(y - h + r)}Z")


def ground(y, top_pts=None):
    """Fill from a ridge line down to the bottom of the screen."""
    top = top_pts or [(0, y), (1440, y)]
    return poly(top + [(1440, 900), (0, 900)])


def ridge(seed, y, amp, step, rough=0.5, x0=-20, x1=1460):
    rnd = random.Random(seed)
    pts, x, cur = [], x0, y
    while x <= x1:
        cur = y + (cur - y) * rough + rnd.uniform(-amp, amp) * (1 - rough)
        pts.append((x, cur))
        x += step * rnd.uniform(0.6, 1.4)
    pts.append((x1, cur))
    return pts


def smooth_ridge(points):
    """Points -> smooth closed ground path (Catmull-Rom to cubic)."""
    p = [points[0]] + points + [points[-1]]
    d = f"M{_f(p[1][0])} {_f(p[1][1])}"
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f" C{_f(c1[0])} {_f(c1[1])}, {_f(c2[0])} {_f(c2[1])}, {_f(p2[0])} {_f(p2[1])}"
    return d + f" L{_f(points[-1][0])} 900 L{_f(points[0][0])} 900Z"


def peaks(spec):
    """Jagged mountains: spec = [(x, y), ...] along the top, filled down."""
    return poly(spec + [(spec[-1][0], 900), (spec[0][0], 900)])


def pine(cx, base, h, w=None):
    w = w or h * 0.42
    tiers, out = 4, []
    for i in range(tiers):
        top = base - h + i * h * 0.2
        bot = base - h * 0.15 - (tiers - 1 - i) * h * 0.2 + h * 0.15 * (i == tiers - 1)
        ww = w * (0.45 + 0.55 * (i + 1) / tiers)
        out.append(poly([(cx, top), (cx + ww / 2, bot), (cx - ww / 2, bot)]))
    out.append(rect(cx - w * 0.06, base - h * 0.18, w * 0.12, h * 0.18))
    return "".join(out)


def palm(x, base, h, lean=0.25, fronds=7, size=1.0):
    """Coconut palm: curved trunk + drooping fronds."""
    tx, ty = x + h * lean, base - h
    t = 7 * size
    trunk = (f"M{_f(x - t)} {_f(base)} C{_f(x - t)} {_f(base - h * .5)}, {_f(tx - t * .5 - h * lean * .3)} {_f(ty + h * .3)}, "
             f"{_f(tx - t * .4)} {_f(ty)} L{_f(tx + t * .4)} {_f(ty)} C{_f(tx + t * .5 - h * lean * .3)} {_f(ty + h * .3)}, "
             f"{_f(x + t)} {_f(base - h * .5)}, {_f(x + t)} {_f(base)}Z")
    out = [trunk]
    L = 95 * size
    for i in range(fronds):
        a = -math.pi + i * math.pi / (fronds - 1)       # spread over the top
        ex, ey = tx + math.cos(a) * L, ty + math.sin(a) * L * 0.55 + L * 0.35
        mx, my = tx + math.cos(a) * L * 0.55, ty + math.sin(a) * L * 0.55 - 8 * size
        nx, ny = -math.sin(a) * 9 * size, math.cos(a) * 9 * size
        out.append(f"M{_f(tx)} {_f(ty)} Q{_f(mx + nx)} {_f(my + ny)}, {_f(ex)} {_f(ey)} Q{_f(mx - nx)} {_f(my - ny)}, {_f(tx)} {_f(ty)}Z")
    return "".join(out)


def windows(seed, boxes, density=0.35, size=(5, 7), gap=(12, 14)):
    """Lit windows inside building boxes [(x, y, w, h)]."""
    rnd = random.Random(seed)
    out = []
    for bx, by, bw, bh in boxes:
        y = by + 10
        while y < by + bh - 12:
            x = bx + 6
            while x < bx + bw - 8:
                if rnd.random() < density:
                    out.append([round(x, 1), round(y, 1), size[0], size[1]])
                x += gap[0]
            y += gap[1]
    return out


def boat(x, y, w, h=None, sail=False):
    h = h or w * 0.18
    hull = poly([(x, y), (x + w, y), (x + w * 0.85, y + h), (x + w * 0.12, y + h)])
    if sail:
        hull += poly([(x + w * .45, y - w * .7), (x + w * .45, y - 2), (x + w * .8, y - 2)])
        hull += rect(x + w * .43, y - w * .72, 2.5, w * .72)
    return hull


# ---------------------------------------------------------------- scenes
def tokyo():
    rnd = random.Random(7)
    back, mid, front, lights = [], [], [], []
    # far skyline + Skytree
    x = -10
    while x < 1450:
        w = rnd.uniform(30, 70); h = rnd.uniform(60, 170)
        back.append(rect(x, 600 - h, w, h + 300)); x += w - 4
    back.append(poly([(1180, 600), (1186, 300), (1190, 300), (1196, 600)]))
    back.append(rect(1180, 395, 16, 12) + rect(1182, 330, 12, 10))
    back.append(poly([(1187, 300), (1189, 300), (1188, 250)]))
    # mid buildings + Tokyo Tower (lattice tower silhouette)
    boxes, x = [], -10
    while x < 1450:
        w = rnd.uniform(45, 110); h = rnd.uniform(90, 250)
        if 300 < x < 470:
            x = 470; continue
        mid.append(rect(x, 690 - h, w, h + 300)); boxes.append((x, 690 - h, w, h)); x += w + rnd.uniform(-6, 8)
    cx = 385
    mid.append(poly([(cx - 70, 690), (cx - 9, 400), (cx - 4, 300), (cx + 4, 300), (cx + 9, 400), (cx + 70, 690)]))
    mid.append(poly([(cx - 48, 690), (cx, 560), (cx + 48, 690)], hole=True))
    mid.append(rect(cx - 30, 545, 60, 10) + rect(cx - 16, 430, 32, 8))
    mid.append(poly([(cx - 2, 300), (cx + 2, 300), (cx, 240)]))
    lights += windows(11, boxes, 0.33)
    lights += [[cx - 2, 300, 4, 4], [cx - 30, 545, 60, 3]]
    # front low-rise
    boxes2, x = [], -10
    while x < 1450:
        w = rnd.uniform(60, 130); h = rnd.uniform(40, 110)
        front.append(rect(x, 790 - h, w, h + 200)); boxes2.append((x, 790 - h, w, h)); x += w + rnd.uniform(-4, 4)
    lights += windows(12, boxes2, 0.28)
    return {"layers": ["".join(back), "".join(mid), "".join(front)], "lights": lights, "neon": True}


def kanagawa():
    fuji = poly([(380, 690), (560, 470), (600, 452), (640, 470), (820, 690)])
    snow = poly([(512, 528), (560, 470), (600, 452), (640, 470), (688, 528), (660, 520), (640, 538), (612, 520), (588, 540), (560, 520), (536, 535)])
    back = ground(0, [(0, 690), (1440, 690)]) + fuji
    # swell of distant waves
    mid = smooth_ridge([(-20, 720), (200, 705), (420, 730), (700, 700), (980, 728), (1200, 704), (1460, 725)])
    # the great wave: a big curling crest on the right with foam claws
    wave = ("M760 900 C820 780, 900 660, 1040 560 C1150 480, 1300 470, 1380 520 "
            "C1300 515, 1250 545, 1240 590 C1290 560, 1330 570, 1340 600 "
            "C1300 590, 1270 610, 1265 640 C1200 650, 1130 700, 1110 790 L1460 790 L1460 900Z")
    claws = "".join(poly([(1380 - i * 34, 520 + i * 6), (1395 - i * 34, 500 + i * 5), (1372 - i * 34, 532 + i * 6)]) for i in range(5))
    front = wave + claws + boat(860, 800, 190, 26) + boat(420, 812, 160, 22)
    foam = "".join(dome(1040 + i * 46, 566 - i * 10, 14, 10) for i in range(7))
    return {"layers": [back, mid, front], "water": {"top": 690},
            "decor": [{"path": snow, "layer": 0, "color": "#f4f1ea", "alpha": 0.9},
                      {"path": foam + claws, "layer": 2, "color": "#f4f1ea", "alpha": 0.85}],
            "lights": [[900, 790, 5, 5], [470, 802, 5, 5]]}


def fjord():
    back = peaks([(-20, 520), (90, 430), (150, 470), (260, 380), (340, 450), (420, 410), (520, 500), (900, 520), (980, 420),
                  (1060, 460), (1150, 360), (1240, 440), (1320, 400), (1460, 470)])
    snow = "".join(poly(p) for p in ([(225, 405), (260, 380), (300, 408), (275, 402), (255, 415)],
                                      [(1118, 388), (1150, 360), (1190, 392), (1165, 385), (1145, 398)],
                                      [(58, 455), (90, 430), (118, 452), (95, 448)]))
    mid = peaks([(-20, 520), (120, 540), (260, 600), (420, 690), (440, 900)]) + \
        peaks([(1000, 900), (1030, 690), (1150, 600), (1300, 540), (1460, 520)])
    shore = smooth_ridge([(-20, 800), (300, 790), (600, 812), (900, 800), (1200, 810), (1460, 795)])
    cabins, lights = [], []
    for cx in (330, 470, 610):
        cabins.append(rect(cx, 770, 46, 34) + poly([(cx - 6, 772), (cx + 23, 748), (cx + 52, 772)]))
        lights.append([cx + 10, 780, 9, 9])
    pines = "".join(pine(x, 805, h) for x, h in ((60, 120), (120, 95), (180, 140), (1220, 130), (1290, 100), (1360, 150), (1410, 110)))
    return {"layers": [back, mid, shore + "".join(cabins) + pines], "water": {"top": 690},
            "decor": [{"path": snow, "layer": 0, "color": "#eef3f8", "alpha": 0.85}], "lights": lights}


def forest():
    back = smooth_ridge([(-20, 560), (300, 500), (620, 545), (900, 480), (1200, 540), (1460, 505)])
    rnd = random.Random(3)
    mid = ground(0, [(0, 700), (1440, 700)]) + "".join(pine(x, 705, rnd.uniform(110, 190)) for x in range(-10, 1460, 38))
    front = ground(0, [(0, 820), (1440, 820)]) + "".join(
        pine(x, 830, rnd.uniform(230, 360)) for x in (-20, 90, 170, 1180, 1280, 1370, 1450))
    flies = [[rnd.uniform(250, 1150), rnd.uniform(700, 840), 3, 3] for _ in range(26)]
    return {"layers": [back, mid, front], "lights": flies, "lightColor": "#d8ff7a"}


def hyderabad():
    # Golconda: rocky hills with fort walls on the left
    rocks = smooth_ridge([(-20, 600), (80, 545), (160, 520), (240, 560), (330, 590), (480, 600), (700, 610), (1460, 612)])
    fort = rect(120, 500, 90, 30) + "".join(rect(120 + i * 12, 492, 7, 10) for i in range(8)) + rect(150, 470, 26, 34)
    back = rocks + fort
    # Charminar
    cx, base = 1010, 720
    mid = [rect(cx - 110, 560, 220, 200)]
    mid.append(arch_hole(cx - 45, base, 90, 130))
    mid += [arch_hole(cx - 98, base, 40, 80), arch_hole(cx + 58, base, 40, 80)]
    mid.append(rect(cx - 116, 548, 232, 14))  # balcony
    mid += [arch_hole(cx - 80 + i * 32, 590, 16, 26) for i in range(6)]
    for mx in (cx - 112, cx + 112):
        mid.append(rect(mx - 13, 360, 26, 400))
        for ry in (430, 500):
            mid.append(rect(mx - 19, ry, 38, 9))
        mid.append(onion(mx, 362, 17, 40))
        mid.append(rect(mx - 1.5, 312, 3, 14))
    mid.append(dome(cx, 548, 34, 26))
    # old city skyline around it
    rnd = random.Random(21)
    boxes = []
    for x in list(range(-20, cx - 150, 55)) + list(range(cx + 150, 1460, 55)):
        w, h = rnd.uniform(40, 70), rnd.uniform(40, 120)
        mid.append(rect(x, base - h, w, h + 200)); boxes.append((x, base - h, w, h))
    mid.append(rect(0, base - 10, 1440, 200))
    lights = windows(22, boxes, 0.3) + [[cx - 112 - 3, 440, 6, 6], [cx + 112 - 3, 440, 6, 6], [cx - 20, 580, 40, 4]]
    # Hussain Sagar bank in front
    bank = smooth_ridge([(-20, 830), (360, 818), (720, 835), (1080, 822), (1460, 832)])
    lamps = []
    for x in range(40, 1440, 110):
        bank += rect(x, 770, 3, 60)
        lamps.append([x - 3, 765, 9, 6])
    return {"layers": [back, "".join(mid), bank], "water": {"top": 740, "after": 1}, "lights": lights + lamps}


def kerala():
    back = smooth_ridge([(-20, 560), (260, 520), (520, 548), (820, 505), (1100, 540), (1460, 515)])
    far = ground(0, [(0, 600), (1440, 600)])
    rnd = random.Random(5)
    bank = ground(0, [(0, 612), (1440, 612)]) + "".join(
        palm(x, 615, rnd.uniform(70, 120), rnd.uniform(-.2, .25), 6, 0.55) for x in range(10, 1440, 65))
    for x in (230, 700, 1110):
        bank += rect(x, 590, 40, 25) + poly([(x - 6, 592), (x + 20, 575), (x + 46, 592)])
    houseboat = ("M520 735 C560 760, 820 760, 880 732 L870 728 C820 740, 570 742, 530 728Z"
                 "M560 730 C600 690, 790 688, 840 728Z")
    front = (smooth_ridge([(-20, 840), (200, 830), (360, 860), (500, 900)]) +
             palm(120, 860, 330, 0.42, 8, 1.15) + palm(1330, 880, 280, -0.3, 8, 1.0) +
             smooth_ridge([(1100, 900), (1260, 850), (1460, 835)]) + houseboat)
    lights = [[580, 718, 6, 5], [620, 714, 6, 5], [660, 712, 6, 5], [700, 712, 6, 5], [740, 714, 6, 5], [780, 718, 6, 5],
              [248, 600, 6, 5], [718, 600, 6, 5], [1128, 600, 6, 5]]
    return {"layers": [back + far, bank, front], "water": {"top": 615, "after": 1}, "lights": lights}


def ladakh():
    back = peaks([(-20, 470), (80, 380), (170, 420), (300, 300), (420, 400), (520, 350), (640, 440), (760, 330), (880, 420),
                  (1000, 360), (1120, 300), (1240, 390), (1340, 340), (1460, 420)])
    snow = "".join(poly(p) for p in (
        [(260, 340), (300, 300), (345, 345), (318, 336), (300, 352), (280, 338)],
        [(728, 362), (760, 330), (796, 368), (772, 360), (756, 372)],
        [(1082, 340), (1120, 300), (1165, 345), (1140, 338), (1120, 352), (1100, 336)],
        [(55, 405), (80, 380), (110, 410), (90, 402)],
        [(1310, 368), (1340, 340), (1372, 372), (1350, 365)]))
    mid = smooth_ridge([(-20, 560), (180, 500), (400, 560), (620, 540), (860, 575), (1100, 520), (1300, 560), (1460, 540)])
    shore = smooth_ridge([(-20, 820), (300, 806), (700, 826), (1100, 810), (1460, 822)])
    stones = "".join(dome(x, 812 + (x % 7), 22 + x % 13, 14 + x % 9) for x in range(60, 1440, 150))
    # chorten (stupa) + prayer flag string
    st = rect(1180, 760, 60, 40) + rect(1192, 735, 36, 26) + dome(1210, 735, 18, 22) + poly([(1206, 713), (1214, 713), (1210, 680)])
    pole = rect(1238, 560, 4, 250) + rect(160, 600, 4, 220)
    flags_line, flags = [], {}
    cols = ["#3d7bd9", "#f4f1ea", "#d9453d", "#3aa35b", "#f2c12e"]
    for i in range(22):
        t = i / 21
        x = 164 + (1238 - 164) * t
        y = 602 + (560 - 602) * t + math.sin(t * math.pi) * 70
        flags.setdefault(cols[i % 5], []).append(poly([(x, y), (x + 22, y), (x + 22, y + 28), (x, y + 28)]))
    decor = [{"path": snow, "layer": 0, "color": "#f4f6fb", "alpha": 0.95}]
    decor += [{"path": "".join(v), "layer": 2, "color": c, "alpha": 0.95} for c, v in flags.items()]
    return {"layers": [back, mid, shore + stones + st + pole], "water": {"top": 570, "after": 1, "tint": "#2fb4c8"},
            "decor": decor, "lights": [[1205, 770, 10, 8]]}


def goa():
    head = smooth_ridge([(-20, 560), (120, 520), (260, 540), (380, 590), (460, 600)])
    head2 = smooth_ridge([(1100, 600), (1250, 560), (1460, 540)])
    sand = smooth_ridge([(-20, 735), (300, 720), (700, 742), (1100, 725), (1460, 738)])
    sand_decor = sand
    rnd = random.Random(8)
    mid = sand + "".join(palm(x, 740, rnd.uniform(160, 230), rnd.uniform(-.35, .35), 7, 0.8) for x in (90, 240, 1180, 1300, 1410))
    front = (palm(40, 900, 420, 0.45, 9, 1.3) + smooth_ridge([(-20, 880), (500, 870), (1000, 885), (1460, 872)]) +
             boat(560, 820, 230, 34) + rect(660, 760, 4, 62) + poly([(664, 764), (664, 812), (740, 812)]))
    shack = rect(980, 690, 90, 40) + poly([(968, 694), (1025, 660), (1082, 694)])
    lights = [[1000, 700, 8, 6], [1030, 700, 8, 6], [1050, 700, 8, 6]]
    lights += [[x, 722 + rnd.uniform(-4, 4), 4, 4] for x in range(400, 900, 45)]   # beach lamps
    return {"layers": [head + head2, mid + shack, front], "water": {"top": 600, "after": 0},
            "decor": [{"path": sand_decor, "layer": 1, "color": "#e8c88f", "alpha": 0.6}], "lights": lights}


def varanasi():
    far = ground(0, [(0, 520), (1440, 520)])
    # ghats: stepped bank with temples and houses
    rnd = random.Random(13)
    mid, boxes = [], []
    x = -20
    while x < 1460:
        w, h = rnd.uniform(50, 100), rnd.uniform(60, 160)
        mid.append(rect(x, 560 - h, w, h + 40)); boxes.append((x, 560 - h, w, h))
        if rnd.random() < 0.35:   # temple spire (shikhara)
            sx = x + w / 2
            mid.append(f"M{_f(sx - 26)} {_f(560 - h)} C{_f(sx - 24)} {_f(560 - h - 60)}, {_f(sx - 8)} {_f(560 - h - 90)}, {_f(sx)} {_f(560 - h - 110)} "
                       f"C{_f(sx + 8)} {_f(560 - h - 90)}, {_f(sx + 24)} {_f(560 - h - 60)}, {_f(sx + 26)} {_f(560 - h)}Z")
            mid.append(rect(sx - 1.5, 560 - h - 130, 3, 22))
            mid.append(poly([(sx + 1.5, 560 - h - 130), (sx + 18, 560 - h - 124), (sx + 1.5, 560 - h - 118)]))
        x += w + rnd.uniform(-8, 4)
    for i in range(6):   # steps down to the water
        mid.append(rect(-20, 600 + i * 12, 1480, 12 + 300 * (i == 5)))
    lights = windows(14, boxes, 0.25)
    # river: boats and floating diyas
    front = (boat(180, 790, 240, 36) + boat(900, 760, 200, 30) + rect(330, 740, 4, 52) +
             smooth_ridge([(-20, 880), (700, 872), (1460, 884)]))
    diyas = [[rnd.uniform(80, 1360), rnd.uniform(700, 860), 5, 4] for _ in range(40)]
    return {"layers": [far, "".join(mid), front], "water": {"top": 660, "after": 1}, "lights": lights + diyas}


def mumbai():
    rnd = random.Random(31)
    back, boxes = [], []
    x = 700
    while x < 1460:
        w, h = rnd.uniform(30, 60), rnd.uniform(110, 300)
        back.append(rect(x, 600 - h, w, h + 300)); boxes.append((x, 600 - h, w, h)); x += w + rnd.uniform(2, 12)
    back.append(ground(0, [(640, 600), (1440, 600)]))
    back.append(smooth_ridge([(-20, 590), (200, 560), (420, 585), (640, 600)]))  # Malabar hill
    # Marine Drive curve
    curve = "M-20 640 C300 700, 700 735, 1000 700 S1350 640, 1460 615 L1460 650 C1350 670, 1300 690, 1000 735 S300 735, -20 680Z"
    lights = windows(32, boxes, 0.35, size=(4, 5), gap=(9, 11))
    for i in range(60):   # Queen's necklace
        t = i / 59
        x = -20 + 1480 * t
        y = 650 + 70 * math.sin(math.pi * t * 0.92) - 25 * t
        lights.append([round(x, 1), round(y, 1), 5, 5])
    front = ("M-20 860 L1460 860 L1460 900 L-20 900Z" +
             "".join(poly([(x, 862), (x + 18, 830), (x + 40, 862)]) for x in range(-10, 1460, 46)))
    return {"layers": ["".join(back), curve, front], "water": {"top": 700, "after": 1}, "lights": lights}


def jaipur():
    hills = smooth_ridge([(-20, 520), (200, 470), (420, 500), (640, 455), (900, 490), (1200, 460), (1460, 500)])
    wall = "".join(rect(260 + i * 16, 478 - 8 * math.sin(i / 6), 9, 12) for i in range(30))
    back = hills + rect(250, 486, 480, 14) + wall
    # Hawa Mahal-style stepped facade with jharokha windows
    cx, base = 760, 740
    mid = []
    tiers = [(420, 160), (360, 230), (300, 300), (230, 360), (150, 410)]
    for w, h in tiers:
        mid.append(rect(cx - w / 2, base - h, w, h))
    holes = []
    for row, (w, h) in enumerate(tiers):
        n = int(w / 34)
        for i in range(n):
            x = cx - w / 2 + 10 + i * (w - 20) / n
            holes.append(arch_hole(x + 4, base - h + 38, 14, 22))
    mid += holes
    for i, (w, h) in enumerate(tiers):  # chhatris on each tier
        for sx in (cx - w / 2 + 14, cx + w / 2 - 14):
            mid.append(dome(sx, base - h, 13, 15) + rect(sx - 1, base - h - 22, 2, 8))
    mid.append(onion(cx, base - 410, 26, 52))
    mid.append(rect(-20, base - 60, 1480, 260))
    rnd = random.Random(41)
    boxes = []
    for x in list(range(-20, 520, 70)) + list(range(1010, 1460, 70)):
        h = rnd.uniform(60, 150)
        mid.append(rect(x, base - h, 64, h + 100)); boxes.append((x, base - h, 64, h))
        mid.append(dome(x + 32, base - h, 18, 16))
    lights = windows(42, boxes, 0.3)
    for row, (w, h) in enumerate(tiers):
        n = int(w / 34)
        for i in range(n):
            if rnd.random() < 0.5:
                x = cx - w / 2 + 10 + i * (w - 20) / n
                lights.append([round(x + 6, 1), base - h + 22, 10, 12])
    street = smooth_ridge([(-20, 850), (720, 842), (1460, 852)]) + "".join(rect(x, 790, 3, 62) for x in range(60, 1440, 150))
    lights += [[x - 3, 784, 9, 6] for x in range(60, 1440, 150)]
    return {"layers": [back, "".join(mid), street], "lights": lights}


def thar():
    d0 = smooth_ridge([(-20, 600), (200, 560), (420, 600), (700, 545), (980, 595), (1250, 555), (1460, 590)])
    d1 = smooth_ridge([(-20, 700), (260, 650), (560, 705), (900, 640), (1200, 700), (1460, 660)])
    # camel caravan on the middle ridge
    def camel(x, y, s=1.0):
        return (f"M{_f(x)} {_f(y)} C{_f(x + 6*s)} {_f(y - 30*s)}, {_f(x + 22*s)} {_f(y - 40*s)}, {_f(x + 34*s)} {_f(y - 34*s)} "
                f"C{_f(x + 42*s)} {_f(y - 50*s)}, {_f(x + 60*s)} {_f(y - 48*s)}, {_f(x + 66*s)} {_f(y - 34*s)} "
                f"L{_f(x + 78*s)} {_f(y - 52*s)} L{_f(x + 88*s)} {_f(y - 50*s)} L{_f(x + 82*s)} {_f(y - 30*s)} "
                f"L{_f(x + 70*s)} {_f(y - 18*s)} L{_f(x + 68*s)} {_f(y + 12*s)} L{_f(x + 63*s)} {_f(y + 12*s)} L{_f(x + 60*s)} {_f(y - 14*s)} "
                f"L{_f(x + 20*s)} {_f(y - 14*s)} L{_f(x + 16*s)} {_f(y + 12*s)} L{_f(x + 11*s)} {_f(y + 12*s)}Z")
    caravan = "".join(camel(x, 652 + 8 * math.sin(x / 90), 0.9) for x in (760, 860, 960))
    tree = ("M1180 800 L1188 700 L1194 700 L1200 800Z" + dome(1191, 705, 70, 34) + dome(1150, 716, 38, 20) + dome(1232, 714, 40, 22))
    d2 = smooth_ridge([(-20, 810), (300, 770), (640, 820), (1000, 790), (1460, 815)]) + tree
    return {"layers": [d0, d1 + caravan, d2], "lights": [[300, 760, 10, 8]], "lightColor": "#ff9a3d"}


SCENES = {
    "tokyo-night": tokyo, "kanagawa": kanagawa, "nord": fjord, "everforest": forest,
    "hyderabad": hyderabad, "kerala": kerala, "ladakh": ladakh, "goa": goa,
    "varanasi": varanasi, "mumbai": mumbai, "jaipur": jaipur, "thar": thar,
}


def scene(tid):
    f = SCENES.get(tid)
    return f() if f else None
