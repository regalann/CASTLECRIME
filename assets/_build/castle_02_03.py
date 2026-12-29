"""Kaz Malikânesi ve Saat Kulesi: düzenekler ve süsler."""
import random
from math import cos, pi, sin

from castle_kit import HALF, HIGH, disc, gear_shape, grip
from props import _v
from shapes import Part, ball, box, cylinder, lathe, ring, slab, tube


# --- 2. şato: Kaz Malikânesi ---

def goose_coop():
    """3,2 x 2,4 m kümes. Kapak yukarıdayken kazlar girer; HIGH'taki sürgü çekilince kapak iner."""
    p = Part("goose_coop")
    w, d, h = 1.6, 1.2, 2.2
    hole_w, hole_h = 0.60, 1.05
    p.add(box((2 * w + 0.1, 2 * d + 0.1, 0.10), (0, 0, 0.02), 0.01), "wood_dark")
    for s in (1, -1):  # yan ve arka duvar tahtaları
        for i in range(6):
            p.add(box((0.07, 0.385, h - 0.06), (s * w, -d + 0.2 + 0.4 * i, h / 2), 0.012), ("red", "red_dark")[i % 2], shade=(-0.6, 2.4))
        for t in (1, -1):
            p.add(box((0.14, 0.14, h + 0.05), (s * w, t * d, h / 2), 0.015), "white", shade=(-1.0, 2.2))
        n = 3
        for i in range(n):  # ön yüz, girişin iki yanı
            x = hole_w + (w - hole_w) * (i + 0.5) / n
            p.add(box(((w - hole_w) / n - 0.015, 0.07, h - 0.06), (s * x, -d, h / 2), 0.012), ("red", "red_dark")[(i + (s > 0)) % 2], shade=(-0.6, 2.4))
        p.add(box((0.10, 0.12, h), (s * (hole_w + 0.02), -d - 0.06, h / 2), 0.012), "white", shade=(-1.0, 2.2))
    for i in range(8):
        p.add(box((0.385, 0.07, h - 0.06), (-w + 0.2 + 0.4 * i, d, h / 2), 0.012), ("red_dark", "red")[i % 2], shade=(-0.6, 2.4))
    for i in range(3):
        p.add(box((0.385, 0.07, h - hole_h - 0.04), (-0.4 + 0.4 * i, -d + 0.01, (h + hole_h + 0.04) / 2), 0.012), ("red", "red_dark")[i % 2], shade=(-0.6, 2.4))
    gable = [(-w, 0), (w, 0), (0, 0.95)]
    for y in (-d, d):
        p.add(slab(gable, 0.07, (0, y, h)), "red", shade=(1.2, 3.4))
        p.add(box((2 * w + 0.12, 0.10, 0.12), (0, y, h), 0.012), "white")
    p.add(disc(0.24, 0.04, (0, -d - 0.03, h + 0.36), 16), "white")
    p.add(disc(0.18, 0.05, (0, -d - 0.04, h + 0.36), 16), "black")
    # Çatı: iki eğik yüz, üstünde padavralar. Açık olanlar 12 mm alçak ve kısa, binen kenarlar aynı düzleme düşmez
    angle = 0.536
    for s in (1, -1):
        for i in range(4):
            r, low = 0.26 + 0.47 * i, 0.012 * (i % 2)
            p.add(box((0.54, 2 * d + 0.44 - 2 * low, 0.07), (s * (r * cos(angle) - low * sin(angle)), 0, h + 1.06 - r * sin(angle) - low * cos(angle)), 0.012, (0, s * angle, 0)),
                  ("wood_dark", "wood")[i % 2])
    p.add(box((0.20, 2 * d + 0.50, 0.12), (0, 0, h + 1.09), 0.02), "wood_dark")
    p.add(cylinder(0.02, 0.42, (0, -d + 0.1, h + 1.12), 6), "iron", "metal")  # rüzgâr gülü
    p.add(slab([(-0.24, 0.02), (0.10, 0.0), (0.16, 0.10), (0.15, 0.24), (0.27, 0.24), (0.17, 0.32), (0.09, 0.30), (0.08, 0.14), (-0.10, 0.16), (-0.24, 0.22)],
               0.025, (0, -d + 0.1, h + 1.50)), "gold", "metal")
    for s in (1, -1):  # kapağın rayları ve saman
        p.add(box((0.05, 0.07, 2.1), (s * 0.555, -d - 0.115, 1.05), 0.008), "iron", "metal")
    p.add(ball((1.25, 0.85, 0.16), (0, 0.15, 0.06), 12, 4), "yellow", shade=(-0.4, 0.3))
    p.add(box((1.05, 0.55, 0.04), (0, -d - 0.32, 0.05), 0.01, (0.10, 0, 0)), "wood")  # rampa
    for i in range(3):
        p.add(box((1.0, 0.04, 0.03), (0, -d - 0.17 - 0.16 * i, 0.09 - 0.016 * i), 0.005), "wood_dark")
    p.add(box((0.26, 0.10, 0.44), (0.88, -d - 0.08, HIGH - 0.02), 0.015), "wood_dark")
    door = Part("coop_door", (0, -d - 0.10, 0.06))
    for i in range(5):
        door.add(box((0.205, 0.05, hole_h - 0.02), (-0.42 + 0.21 * i, -d - 0.10, 0.06 + hole_h / 2), 0.01), ("wood", "wood_light")[i % 2])
    for z in (0.22, 0.90):
        door.add(box((1.04, 0.04, 0.09), (0, -d - 0.14, z), 0.01), "wood_dark")
    door.add(ring(0.07, 0.016, (0, -d - 0.17, 0.90), 10, (HALF, 0, 0)), "iron", "metal")
    latch = Part("coop_latch", (0.88, -d - 0.15, HIGH))
    latch.add(cylinder(0.05, 0.06, (0.88, -d - 0.12, HIGH), 10, (HALF, 0, 0)), "iron", "metal")
    latch.add(box((0.52, 0.045, 0.06), (0.66, -d - 0.17, HIGH), 0.01), "iron", "metal")
    grip(latch, (0.40, -d - 0.19, HIGH))
    return [p, door, latch]


def fence():
    """2 m'lik çiftlik çiti."""
    p = Part("fence")
    for x in (-0.93, 0.0):
        p.add(box((0.12, 0.12, 1.02), (x, 0.0, 0.51), 0.02), "wood")
        p.add(lathe([(0.085, 0), (0, 0.09)], 4, (x, 0, 1.01), turn=0.5), "wood_dark")
    for z, tilt in ((0.38, 0.012), (0.76, -0.015)):
        p.add(box((2.0, 0.05, 0.13), (0, -0.07, z), 0.012, (0, tilt, 0)), "wood_light")
    return [p]


def hay_bale():
    p = Part("hay_bale")
    p.add(box((1.1, 0.62, 0.55), (0, 0, 0.275), 0.025), "yellow", shade=(-0.35, 0.7))
    for x in (-0.30, 0.30):
        p.add(box((0.045, 0.645, 0.575), (x, 0, 0.275), 0.02), "leather")
    rng = random.Random(3)
    for _ in range(16):
        x, y = rng.uniform(-0.5, 0.5), rng.choice((-0.32, 0.32))
        p.add(box((0.012, 0.012, rng.uniform(0.12, 0.2)), (x, y, rng.uniform(0.08, 0.5)), 0, (rng.uniform(-0.6, 0.6), rng.uniform(-1.4, 1.4), 0)), "gold", flat=True)
    return [p]


def scarecrow():
    """Şato sahibine benzeyen korkuluk: uzaktan bakınca yürek hoplatır."""
    p = Part("scarecrow")
    p.add(cylinder(0.04, 1.55, (0, 0, 0), 7), "wood_dark")
    p.add(cylinder(0.03, 1.5, (-0.75, 0, 1.34), 7, (0, HALF, 0)), "wood_dark")
    p.add(lathe([(0.36, 0.55), (0.30, 0.80), (0.24, 1.10), (0.22, 1.32), (0.10, 1.44)], 10, squash=(1, 0.7)), "white", shade=(-0.2, 1.4))
    p.add(ring(0.355, 0.02, (0, 0, 0.56), 10, squash=(1, 0.7)), "blue")
    for s in (1, -1):
        p.add(tube([(s * 0.15, 0, 1.34), (s * 0.62, 0, 1.34)], [0.095, 0.12], 8), "white", shade=(1.1, 1.45))
        for k in range(4):
            p.add(box((0.17, 0.014, 0.014), (s * 0.70, (k - 1.5) * 0.03, 1.34 + (k % 2) * 0.03), 0, (0, s * 0.15 * (k - 1.5), s * 0.2 * (k - 1.5))), "yellow", flat=True)
        p.add(box((0.055, 0.02, 0.055), (s * 0.085, -0.205, 1.69), 0.01, (0, 0.78, 0)), "black", flat=True)
        p.add(tube([(0, -0.225, 1.56), (s * 0.09, -0.225, 1.55), (s * 0.17, -0.19, 1.60)], [0.03, 0.03, 0.008], 6), "yellow")
    p.add(ball((0.20, 0.20, 0.22), (0, 0, 1.64), 10, 6), "cream")
    p.add(ring(0.12, 0.022, (0, 0, 1.45), 8), "leather")
    p.add(lathe([(0.03, 0), (0, 0.16)], 7, (0, -0.19, 1.62), (HALF, 0, 0)), "orange")
    p.add(tube([(0, 0, 1.76), (0, 0.01, 1.90), (0.06, 0.03, 2.0), (0.18, 0.05, 1.98), (0.25, 0.06, 1.86)], [0.20, 0.16, 0.11, 0.06, 0.025], 9), "blue")
    p.add(ball(0.05, (0.26, 0.06, 1.82), 8, 5), "white")
    p.add(box((0.13, 0.02, 0.13), (0.14, -0.175, 0.92), 0.008, (0.15, 0.2, 0)), "red")  # yama
    return [p]


def trough():
    p = Part("trough")
    w = 0.75
    for s in (1, -1):
        p.add(box((2 * w, 0.06, 0.36), (0, s * 0.23, 0.30), 0.012, (s * -0.22, 0, 0)), "wood")
        p.add(box((0.07, 0.54, 0.42), (s * w, 0, 0.27), 0.015), "wood_dark")
    p.add(box((2 * w, 0.34, 0.06), (0, 0, 0.13), 0.01), "wood_dark")
    p.add(box((2 * w - 0.08, 0.44, 0.01), (0, 0, 0.38), 0), "blue", "gem", flat=True)
    return [p]


def floor_creaky():
    """2 x 2 m gıcırdayan zemin. Dört gevşek tahta, bir ucundan kalkıp iner."""
    p = Part("floor_creaky")
    p.add(box((2.0, 2.0, 0.05), (0, 0, -0.045), 0), "black", flat=True)
    loose = {1: 1, 3: -1, 4: 1, 6: -1}
    parts = [p]
    for i in range(8):
        x = -0.875 + 0.25 * i
        end = loose.get(i)
        if end is None:
            p.add(box((0.236, 1.99, 0.05), (x, 0, 0.0), 0.006), "wood_light" if i % 2 else "wood", shade=(-0.05, 0.06))
            continue
        q = Part(f"plank_{len(parts)}", (x, end * 0.995, 0.0))  # menteşe tahtanın sağlam ucunda
        q.add(box((0.22, 1.98, 0.045), (x, 0, 0.012), 0.006, (end * 0.022, 0, 0.012 * end)), "wood_light", shade=(-0.09, 0.09))
        for y in (0.86, -0.86):
            for k in (-0.055, 0.055):
                q.add(cylinder(0.012, 0.03, (x + k, y, 0.022 + end * 0.022 * y), 5), "iron", "metal")
        q.add(slab([(-0.008, -0.34), (0.010, -0.08), (-0.004, 0.10), (0.012, 0.30), (-0.018, 0.09), (-0.014, -0.10)], 0.012,
                   (x + 0.03, -end * 0.35, 0.034 - 0.022 * 0.35), (-HALF, 0, 0)), "black", flat=True)
        parts.append(q)
    return parts


def corn():
    p = Part("corn")
    p.add(lathe([(0, 0), (0.026, 0.015), (0.032, 0.06), (0.026, 0.14), (0.012, 0.185), (0, 0.19)], 9), "yellow")
    for i in range(3):
        a = 2 * pi * i / 3
        p.add(slab([(-0.024, 0), (0.024, 0), (0.031, 0.05), (0, 0.13), (-0.031, 0.05)], 0.006, (sin(a) * 0.026, -cos(a) * 0.026, -0.002), (0.10, 0, a)), "green")
    return [p]


def corn_sack():
    p = Part("corn_sack")
    p.add(lathe([(0.13, 0), (0.19, 0.04), (0.205, 0.17), (0.18, 0.31), (0.165, 0.36), (0.19, 0.40), (0.165, 0.40), (0.15, 0.34)], 10), "cream")
    p.add(ball((0.15, 0.15, 0.07), (0, 0, 0.36), 10, 5), "yellow")
    p.add(slab([(-0.03, -0.07), (0.03, -0.07), (0.045, 0.0), (0, 0.10), (-0.045, 0.0)], 0.02, (0, -0.203, 0.18)), "gold")
    for s in (1, -1):
        p.add(slab([(0, -0.08), (s * 0.055, -0.03), (s * 0.05, 0.04), (s * 0.012, -0.02)][::s], 0.026, (0, -0.205, 0.18)), "green")
    return [p]


def corn_scattered():
    """Yere serpilmiş mısır, kazların toplanacağı yer."""
    p = Part("corn_scattered")
    rng = random.Random(9)
    p.add(lathe([(0.30, 0.0), (0.18, 0.035), (0, 0.055)], 11, squash=(1, 0.8)), "gold", shade=(-0.03, 0.05))
    for _ in range(46):
        a, r = rng.uniform(0, 2 * pi), 0.62 * rng.random() ** 0.6
        z = max(0.0, 0.05 - r * 0.17)
        p.add(box((0.032, 0.026, 0.022), (cos(a) * r, sin(a) * r, z + 0.012), 0.006, (0, 0, rng.uniform(0, pi))), "yellow")
    return [p]


def egg_golden():
    p = Part("egg_golden")
    p.add(lathe([(0.12, 0), (0.17, 0.03), (0.16, 0.09), (0.12, 0.09), (0.09, 0.05), (0, 0.04)], 11), "leather")
    rng = random.Random(5)
    for _ in range(18):
        a = rng.uniform(0, 2 * pi)
        p.add(box((0.15, 0.012, 0.012), (cos(a) * 0.145, sin(a) * 0.145, rng.uniform(0.03, 0.09)), 0, (0, rng.uniform(-0.3, 0.3), a + HALF + rng.uniform(-0.4, 0.4))), "wood_light", flat=True)
    p.add(lathe([(0, 0.045), (0.055, 0.06), (0.082, 0.11), (0.078, 0.16), (0.05, 0.22), (0, 0.245)], 12), "gold", "metal")
    return [p]


# --- 3. şato: Saat Kulesi ---

def bell_great():
    """Büyük çan. bell x ekseninde sallanır; clapper onun içinde ayrıca sallanır."""
    p = Part("bell_great")
    top = 3.05
    for s in (1, -1):
        for t in (1, -1):
            p.add(tube([(s * 1.42, t * 0.80, 0.0), (s * 1.12, t * 0.12, top)], [0.115, 0.10], 4), "wood", shade=(-1.0, 3.2))
            p.add(box((0.34, 0.34, 0.14), (s * 1.42, t * 0.80, 0.07), 0.02), "iron", "metal")
        p.add(box((0.14, 1.32, 0.16), (s * 1.33, 0, 0.75), 0.02), "wood_dark")
        p.add(box((0.30, 0.46, 0.20), (s * 1.12, 0, top), 0.03), "iron", "metal")
    p.add(box((2.7, 0.20, 0.20), (0, 0, top + 0.18), 0.03), "wood_dark")
    p.add(box((2.5, 0.12, 0.14), (0, 0.72, 0.42), 0.015), "wood_dark")
    p.add(slab([(-0.32, 0), (0.32, 0), (0.22, 0.20), (0, 0.32), (-0.22, 0.20)], 0.14, (0, 0, top + 0.27)), "wood")
    bell = Part("bell", (0, 0, top))
    bell.add(cylinder(0.055, 2.2, (-1.1, 0, top), 8, (0, HALF, 0)), "iron", "metal")
    bell.add(box((0.86, 0.24, 0.22), (0, 0, top - 0.10), 0.03), "wood_dark")
    for x in (-0.22, 0.22):
        bell.add(box((0.07, 0.27, 0.46), (x, 0, top - 0.16), 0.01), "iron", "metal")
    outer = [(0.80, 0), (0.83, 0.05), (0.78, 0.14), (0.62, 0.38), (0.53, 0.72), (0.49, 1.05), (0.40, 1.25), (0.18, 1.34), (0, 1.36)]
    inner = [(0, 1.24), (0.33, 1.16), (0.42, 0.95), (0.46, 0.68), (0.55, 0.36), (0.71, 0.10), (0.74, 0)]
    low = top - 1.66
    bell.add(lathe([(r, z + low) for r, z in inner + outer], 20), "gold_dark", "metal", shade=(low - 0.2, low + 1.3))
    for z, r in ((0.17, 0.765), (0.27, 0.70), (1.02, 0.502)):
        bell.add(ring(r, 0.022, (0, 0, low + z), 20), "gold", "metal")
    for i in range(8):  # çanın yıldızları
        a = 2 * pi * (i + 0.5) / 8
        star = [(sin(pi * k / 5) * (0.075 if k % 2 == 0 else 0.032), cos(pi * k / 5) * (0.075 if k % 2 == 0 else 0.032)) for k in range(10)]
        bell.add(slab(star, 0.03, (sin(a) * 0.548, -cos(a) * 0.548, low + 0.62), (-0.1, 0, a)), "gold", "metal")
    clapper = Part("clapper", (0, 0, low + 1.24), parent="bell")
    clapper.add(cylinder(0.035, 1.25, (0, 0, low - 0.01), 7), "iron", "metal")
    clapper.add(ball((0.15, 0.15, 0.17), (0, 0, low + 0.02), 10, 6), "iron", "metal")
    clapper.add(tube([(0, 0, low - 0.1), (0, 0, low - 0.42), (0.02, 0, low - 0.60)], [0.02, 0.02, 0.035], 6), "red")
    return [p, bell, clapper]


def cuckoo_clock():
    """Guguklu saat. Arkası duvara dayanır, başlangıç noktası duvarın dibinde yerdedir.
    shutter üstten menteşelidir ve tutacağı HIGH'tadır; bird_spring z ölçeğiyle uzar:
    kuşun yeri y = 2,385, z = 0,06 + 0,30 * ölçek."""
    p = Part("cuckoo_clock")
    low, high, w, d = 1.50, 2.92, 0.62, 0.50
    hx, h0, h1 = 0.25, 2.34, 2.83  # kapağın boşluğu
    for x0, x1, z0, z1 in ((-w, -hx, low, high), (hx, w, low, high), (-hx, hx, low, h0), (-hx, hx, h1, high)):
        p.add(box((x1 - x0, d, z1 - z0), ((x0 + x1) / 2, -d / 2, (z0 + z1) / 2), 0.012), "wood", shade=(1.0, 3.2))
    p.add(box((2 * hx, 0.05, h1 - h0), (0, -0.03, (h0 + h1) / 2), 0), "black", flat=True)
    p.add(slab([(-w, high - 0.02), (w, high - 0.02), (0, high + 0.52)], d - 0.02, (0, -d / 2, 0)), "wood", shade=(2.0, 3.7))
    p.add(box((2 * w + 0.16, d + 0.12, 0.09), (0, -d / 2, low), 0.02), "wood_dark")
    angle = 0.70
    for s in (1, -1):
        p.add(box((1.06, d + 0.26, 0.08), (s * 0.40, -d / 2 - 0.02, high + 0.20), 0.015, (0, s * angle, 0)), "green_dark")
        for i in range(4):  # çatının karı andıran saçağı
            r = 0.10 + 0.24 * i
            p.add(ball((0.13, 0.05, 0.065), (s * (r + 0.02) * cos(angle) * 1.0, -d - 0.13, high + 0.545 - r * sin(angle)), 8, 5), "white")
        p.add(box((0.07, 0.06, high - low), (s * (w - 0.02), -d - 0.01, (low + high) / 2), 0.015), "wood_light", shade=(1.2, 3.0))
        for z, tilt in ((1.68, 0.5), (1.92, 0.9), (2.20, 0.3)):  # yaprak oymaları
            p.add(ball((0.10, 0.03, 0.05), (s * 0.50, -d - 0.02, z), 8, 5, (0, s * tilt, 0)), "green")
        p.add(ball((0.035, 0.03, 0.035), (s * 0.44, -d - 0.035, 2.08), 7, 5), "red")
        # zincir ve kozalak ağırlıklar
        drop = 0.98 if s > 0 else 0.72
        p.add(cylinder(0.010, drop, (s * 0.30, -d * 0.55, low - drop), 5), "gold_dark", "metal")
        p.add(lathe([(0, 0), (0.045, 0.03), (0.06, 0.09), (0.05, 0.17), (0.02, 0.22), (0, 0.22)], 8, (s * 0.30, -d * 0.55, low - drop - 0.20)), "wood_dark")
    dial = (0, -d, 1.93)
    p.add(disc(0.37, 0.05, (0, -d + 0.01, 1.93), 20, 0.012), "wood_dark")
    p.add(disc(0.31, 0.02, (0, -d - 0.035, 1.93), 20), "white", flat=True)
    for i in range(12):
        a = pi * i / 6
        long = 0.075 if i % 3 == 0 else 0.04
        p.add(box((0.022, 0.012, long), (sin(a) * 0.255, -d - 0.06, 1.93 + cos(a) * 0.255), 0, (0, a, 0)), "black")
    p.add(box((2 * hx + 0.14, 0.07, 0.05), (0, -d - 0.03, h0 - 0.025), 0.01), "wood_light")
    p.add(box((2 * hx + 0.14, 0.07, 0.05), (0, -d - 0.03, h1 + 0.03), 0.01), "wood_light")
    hour = Part("hour_hand", (0, dial[1] - 0.065, dial[2]))
    hour.add(slab([(-0.014, -0.03), (0.014, -0.03), (0.022, 0.10), (0, 0.17), (-0.022, 0.10)], 0.012, (0, dial[1] - 0.065, dial[2])), "black", flat=True)
    minute = Part("minute_hand", (0, dial[1] - 0.080, dial[2]))
    minute.add(slab([(-0.010, -0.05), (0.010, -0.05), (0.014, 0.17), (0, 0.25), (-0.014, 0.17)], 0.012, (0, dial[1] - 0.080, dial[2])), "black", flat=True)
    minute.add(disc(0.025, 0.02, (0, dial[1] - 0.075, dial[2]), 8), "gold", "metal")
    pendulum = Part("pendulum", (0, -d * 0.35, low))
    pendulum.add(cylinder(0.012, 0.75, (0, -d * 0.35, low - 0.75), 5), "gold_dark", "metal")
    pendulum.add(disc(0.13, 0.035, (0, -d * 0.35 + 0.018, low - 0.80), 14, 0.01), "gold", "metal")
    pendulum.add(ball((0.05, 0.02, 0.03), (0, -d * 0.35 - 0.02, low - 0.80), 8, 5), "red")
    spring = Part("bird_spring", (0, -0.06, h0 + 0.03))
    for i in range(6):
        a, b = -0.06 - 0.05 * i, -0.06 - 0.05 * (i + 1)
        for s in (1, -1):
            spring.add(tube([(-s * 0.09, a, h0 + 0.03), (s * 0.09, b, h0 + 0.03)], 0.012, 5), "steel", "metal")
    spring.add(box((0.22, 0.06, 0.03), (0, -0.36, h0 + 0.03), 0.008), "wood_dark")
    shutter = Part("shutter", (0, -d - 0.02, h1))
    for s in (1, -1):
        shutter.add(box((hx - 0.008, 0.035, h1 - h0 - 0.01), (s * hx / 2, -d - 0.02, (h0 + h1) / 2), 0.008), "green")
        shutter.add(box((hx - 0.09, 0.012, 0.29), (s * hx / 2, -d - 0.042, (h0 + h1) / 2), 0.005), "green_dark")
    shutter.add(box((0.05, 0.10, 0.05), (0, -d - 0.07, HIGH), 0.01), "iron", "metal")
    grip(shutter, (0, -d - 0.14, HIGH), 0.85)
    return [p, hour, minute, pendulum, spring, shutter]


def clock_face_large():
    """3 m çapında kule saati; arkası duvara dayanır, başlangıç noktası ortasıdır."""
    p = Part("clock_face_large")
    p.add(disc(1.50, 0.14, (0, 0, 0), 32, 0.03), "bronze", "metal")
    p.add(disc(1.32, 0.05, (0, -0.12, 0), 32), "cream", flat=True)
    p.add(ring(1.34, 0.055, (0, -0.16, 0), 32, (HALF, 0, 0)), "gold", "metal")
    p.add(ring(0.72, 0.025, (0, -0.17, 0), 24, (HALF, 0, 0)), "gold_dark", "metal")
    for i in range(12):
        a = pi * i / 6
        big = i % 3 == 0
        p.add(box((0.13 if big else 0.07, 0.05, 0.36 if big else 0.22), (sin(a) * 1.06, -0.185, cos(a) * 1.06), 0.01, (0, a, 0)), "black" if big else "charcoal")
    for i in range(6):
        a = pi * i / 3
        p.add(slab([(-0.04, 0.08), (0.04, 0.08), (0.12, 0.42), (0, 0.66), (-0.12, 0.42)], 0.03, (0, -0.175, 0), (0, a, 0)), "teal" if i % 2 else "blue_dark")
    hour = Part("hour_hand", (0, -0.24, 0))
    hour.add(slab([(-0.05, -0.20), (0.05, -0.20), (0.05, 0.44), (0.14, 0.50), (0, 0.80), (-0.14, 0.50), (-0.05, 0.44)], 0.04, (0, -0.24, 0)), "black", "metal")
    minute = Part("minute_hand", (0, -0.29, 0))
    minute.add(slab([(-0.035, -0.28), (0.035, -0.28), (0.035, 0.90), (0.09, 0.94), (0, 1.20), (-0.09, 0.94), (-0.035, 0.90)], 0.04, (0, -0.29, 0)), "black", "metal")
    minute.add(ball((0.10, 0.06, 0.10), (0, -0.32, 0), 10, 6), "gold", "metal")
    return [p, hour, minute]


def gear(name, teeth, radius, tooth, thick, color, spokes):
    """Yüzü -Y'ye bakar, ortasından döner. Aynı diş boyundaki dişliler birbirine geçer."""
    p = Part(name, smooth=30)
    outer = gear_shape(teeth, radius, tooth)
    n = len(outer)
    inner_r = radius * 0.74
    verts, faces = [], []
    for y in (-thick / 2, thick / 2):
        for x, z in outer:
            verts.append(_v(x, y, z))
        for x, z in outer:
            k = inner_r / (x * x + z * z) ** 0.5
            verts.append(_v(x * k, y, z * k))
    for i in range(n):
        j = (i + 1) % n
        faces += [[i, j, n + j, n + i], [2 * n + i, 3 * n + i, 3 * n + j, 2 * n + j], [i, 2 * n + i, 2 * n + j, j], [n + i, n + j, 3 * n + j, 3 * n + i]]
    p.add((verts, faces), color, "metal")
    for i in range(spokes):
        a = 2 * pi * i / spokes
        p.add(box((radius * 0.16, thick * 0.66, inner_r * 0.92), (sin(a) * inner_r * 0.52, 0, cos(a) * inner_r * 0.52), 0.01, (0, a, 0), 0.8), color, "metal")
    p.add(cylinder(radius * 0.24, thick * 1.35, (0, thick * 0.675, 0), 14, (HALF, 0, 0), 0.015), "iron", "metal")
    p.add(cylinder(radius * 0.10, thick * 1.7, (0, thick * 0.85, 0), 8, (HALF, 0, 0), 0.01), "gold", "metal")
    return [p]


def pendulum_great():
    """3,4 m'lik kule sarkacı; başlangıç noktası tavandaki aksıdır."""
    p = Part("pendulum_great")
    p.add(cylinder(0.07, 0.40, (0, 0.20, 0), 10, (HALF, 0, 0)), "iron", "metal")
    p.add(box((0.10, 0.05, 2.75), (0, 0, -1.40), 0.012), "wood_dark")
    for z in (-0.45, -1.2, -1.95):
        p.add(box((0.14, 0.07, 0.05), (0, 0, z), 0.01), "gold", "metal")
    p.add(cylinder(0.52, 0.16, (0, 0.08, -2.88), 24, (HALF, 0, 0), 0.05), "gold", "metal")
    p.add(cylinder(0.36, 0.20, (0, 0.10, -2.88), 20, (HALF, 0, 0), 0.02), "bronze", "metal")
    for s in (1, -1):  # ayın gülen yüzü
        p.add(ball((0.035, 0.02, 0.055), (s * 0.12, -0.105, -2.80), 8, 5), "black", flat=True)
        p.add(ball((0.05, 0.02, 0.035), (s * 0.21, -0.10, -2.92), 8, 5), "red", flat=True)
    p.add(tube([(-0.13, -0.108, -2.96), (-0.06, -0.112, -3.02), (0.06, -0.112, -3.02), (0.13, -0.108, -2.96)], [0.008, 0.018, 0.018, 0.008], 6), "black", flat=True)
    return [p]


def clockwork_box():
    """Dişli dolu tezgâh: Saat Kulesi'nin köşe süsü ve saklanma siperi."""
    p = Part("clockwork_box")
    p.add(box((1.5, 0.8, 0.12), (0, 0, 0.06), 0.02), "iron", "metal")
    for s in (1, -1):
        for t in (1, -1):
            p.add(box((0.10, 0.10, 1.25), (s * 0.68, t * 0.33, 0.72), 0.015), "bronze", "metal")
    p.add(box((1.6, 0.9, 0.10), (0, 0, 1.38), 0.02), "wood_dark")
    p.add(box((1.4, 0.04, 1.2), (0, 0.34, 0.72), 0.01), "wood_dark")
    p.add(lathe([(0.16, 1.43), (0.13, 1.47), (0.13, 1.62), (0, 1.70)], 12, (0.45, 0, 0)), "gold", "metal")
    p.add(cylinder(0.05, 0.22, (-0.4, 0.02, 1.43), 8), "red")
    parts = [p]
    for i, (x, z, teeth, r, color) in enumerate(((-0.28, 0.82, 16, 0.32, "gold"), (0.253, 0.62, 10, 0.20, "bronze"), (0.33, 1.047, 11, 0.22, "steel")), 1):
        g = gear(f"cog_{i}", teeth, r, 0.045, 0.10, color, 5)[0]
        q = Part(f"cog_{i}", (x, -0.12 - 0.004 * (i == 2), z), smooth=30)  # ortadaki 4 mm önde: dişleri ötekilerin üstüne biner
        q.verts, q.faces, q.uvs, q.kinds, q.weights, q.mats = g.verts, g.faces, g.uvs, g.kinds, g.weights, g.mats
        parts.append(q)
    return parts


CATALOG = {
    "obstacles": {
        "goose_coop": goose_coop, "floor_creaky": floor_creaky,
        "bell_great": bell_great, "cuckoo_clock": cuckoo_clock,
    },
    "decor": {
        "fence": fence, "hay_bale": hay_bale, "scarecrow": scarecrow, "trough": trough,
        "clock_face_large": clock_face_large, "pendulum_great": pendulum_great, "clockwork_box": clockwork_box,
        "gear_large": lambda: gear("gear_large", 24, 1.0, 0.12, 0.18, "gold_dark", 6),
        "gear_medium": lambda: gear("gear_medium", 15, 0.60, 0.12, 0.18, "steel", 5),
        "gear_small": lambda: gear("gear_small", 9, 0.34, 0.12, 0.18, "bronze", 4),
    },
    "props": {"corn": corn, "corn_sack": corn_sack, "corn_scattered": corn_scattered},
    "loot": {"egg_golden": egg_golden},
}
