"""Portreler Köşkü, Opera Şatosu, Korsan Kalesi ve Buz Şatosu: düzenekler ve süsler."""
import random
from math import cos, pi, sin

from castle_kit import HALF, HIGH, disc, grip, kaykit_part
from props import _v
from shapes import Euler, Matrix, Part, Vector, ball, box, cylinder, lathe, ring, slab, tube


# --- 4. şato: Portreler Köşkü ---

EYE = 1.75  # tablonun göz hizası: PORTRAIT_EYE_MIN ile PORTRAIT_EYE_MAX'ın ortası


def portrait_watcher():
    """Gözleri oynayan tablo. Arkası duvara dayanır, başlangıç noktası duvarın dibinde yerdedir."""
    p = Part("portrait_watcher")
    w, low, high = 1.20, 0.95, 2.45
    middle = (low + high) / 2
    p.add(box((w, 0.05, high - low), (0, -0.03, middle), 0), "green_dark")
    for s in (1, -1):
        p.add(box((0.14, 0.13, high - low + 0.26), (s * (w / 2 + 0.03), -0.065, middle), 0.03), "gold", "metal")
        p.add(box((w + 0.24, 0.11, 0.14), (0, -0.065, middle + s * ((high - low) / 2 + 0.03)), 0.03), "gold", "metal")
        for t in (1, -1):
            p.add(ball((0.12, 0.07, 0.12), (s * (w / 2 + 0.03), -0.09, middle + t * ((high - low) / 2 + 0.03)), 8, 5), "gold_dark", "metal")
    p.add(slab([(-0.12, 0), (0.12, 0), (0.18, 0.12), (0.07, 0.10), (0, 0.22), (-0.07, 0.10), (-0.18, 0.12)], 0.08, (0, -0.07, high + 0.08)), "gold", "metal")
    # Kabartma gövde: kırmızı kaftan, kürk yaka, somurtkan yüz
    p.add(slab([(-0.56, low + 0.03), (0.56, low + 0.03), (0.50, low + 0.30), (0.28, low + 0.44), (-0.28, low + 0.44), (-0.50, low + 0.30)], 0.12, (0, -0.07, 0)), "red_dark")
    p.add(slab([(-0.30, low + 0.45), (0.30, low + 0.45), (0.14, low + 0.20), (0, low + 0.03), (-0.14, low + 0.20)], 0.15, (0, -0.075, 0)), "white")
    p.add(ball((0.045, 0.03, 0.045), (0, -0.155, low + 0.28), 8, 5), "blue", "gem")
    p.add(box((0.24, 0.10, 0.20), (0, -0.09, 1.42), 0.03), "skin_dark")
    p.add(box((0.52, 0.16, 0.62), (0, -0.11, 1.71), 0.10), "skin")
    for s in (1, -1):
        p.add(ball((0.055, 0.05, 0.09), (s * 0.27, -0.09, 1.70), 8, 5), "skin")
        p.add(ball((0.095, 0.03, 0.075), (s * 0.12, -0.185, EYE), 10, 6), "white", flat=True)
        p.add(box((0.21, 0.035, 0.045), (s * 0.125, -0.205, EYE + 0.115), 0.012, (0, s * -0.30, 0)), "charcoal")
        p.add(tube([(s * 0.01, -0.215, 1.575), (s * 0.12, -0.215, 1.555), (s * 0.23, -0.20, 1.60), (s * 0.29, -0.18, 1.68)], [0.035, 0.036, 0.024, 0.006], 7), "charcoal")
        p.add(box((0.10, 0.12, 0.34), (s * 0.27, -0.08, 1.86), 0.04), "charcoal")
    p.add(ball((0.055, 0.075, 0.075), (0, -0.21, 1.655), 9, 6), "skin_dark")
    p.add(box((0.60, 0.15, 0.12), (0, -0.10, 2.03), 0.04), "gold", "metal")
    for k in (-1, 0, 1):
        p.add(lathe([(0.075, 0), (0, 0.18 if k == 0 else 0.14)], 4, (k * 0.21, -0.09, 2.08), (0, 0, 0), (1, 0.7)), "gold", "metal")
        p.add(ball((0.032, 0.02, 0.032), (k * 0.21, -0.18, 2.03), 7, 5), "red", "gem")
    p.add(ball((0.085, 0.03, 0.035), (0, -0.182, 1.495), 9, 5), "black", flat=True)
    parts = [p]
    for s, side in ((1, "left"), (-1, "right")):
        e = Part(f"eye_{side}", (s * 0.12, -0.212, EYE))
        e.add(ball((0.033, 0.014, 0.045), (s * 0.12, -0.212, EYE), 9, 6), "black", flat=True)
        parts.append(e)
    mouth = Part("mouth", (0, -0.17, 1.51))
    mouth.add(box((0.24, 0.07, 0.085), (0, -0.185, 1.462), 0.028), "skin_dark")
    return [*parts, mouth]


def portrait_drape():
    """Örtülmüş tablonun üstündeki bez; portrait_watcher ile aynı yere konur."""
    p = Part("portrait_drape", smooth=60)
    n = 17
    rows = ((2.66, -0.02, 0.0), (2.64, -0.20, 0.3), (2.0, -0.26, 1.0), (1.2, -0.27, 1.5), (0.72, -0.27, 2.0))
    verts, faces = [], []
    for back in (0.0, 0.025):
        for row, (z, y, wave) in enumerate(rows):
            for i in range(n):
                x = -0.80 + 1.6 * i / (n - 1)
                drop = 0.10 * abs(sin(i * 0.95)) if row == len(rows) - 1 else 0
                verts.append((x * (1 + 0.02 * row), y - cos(i * 1.25) * 0.028 * wave + back, z - drop))
    verts = [_v(*v) for v in verts]
    m = len(rows) * n
    for r in range(len(rows) - 1):
        for i in range(n - 1):
            a, b = r * n + i, (r + 1) * n + i
            faces += [[a, b, b + 1, a + 1], [m + a, m + a + 1, m + b + 1, m + b]]
    for i in range(n - 1):
        a, b = i, (len(rows) - 1) * n + i
        faces += [[a, a + 1, m + a + 1, m + a], [b, m + b, m + b + 1, b + 1]]
    for r in range(len(rows) - 1):
        for a, turn in ((r * n, 1), (r * n + n - 1, -1)):
            quad = [a, m + a, m + a + n, a + n]
            faces.append(quad[::turn])
    p.add((verts, faces), "purple", shade=(0.3, 2.9))
    return [p]


def cloth_folded():
    p = Part("cloth_folded")
    for i in range(3):
        p.add(box((0.42 - 0.015 * i, 0.32 - 0.01 * i, 0.045), (0.004 * i, 0, 0.0235 + 0.044 * i), 0.018), "purple")
    p.add(box((0.05, 0.335, 0.142), (0.09, 0, 0.071), 0.004), "gold")
    return [p]


def candelabra_floor():
    """1,65 m'lik ayaklı şamdan. Alevler ayrı parçadır, gizlenirse söner."""
    p, f = Part("candelabra_floor"), Part("flames")
    p.add(lathe([(0.20, 0), (0.20, 0.03), (0.06, 0.09), (0.028, 0.18), (0.028, 0.70), (0.05, 0.74), (0.028, 0.78), (0.028, 1.30), (0.05, 1.34), (0, 1.36)], 10), "iron", "metal")
    for i in range(5):
        a = 2 * pi * i / 5
        x, y = cos(a) * 0.27, sin(a) * 0.27
        p.add(tube([(0, 0, 1.18), (x * 0.6, y * 0.6, 1.14), (x, y, 1.22), (x, y, 1.33)], 0.014, 5), "iron", "metal")
        p.add(lathe([(0.02, 0), (0.05, 0.02), (0.045, 0.03)], 8, (x, y, 1.32)), "iron", "metal")
        p.add(cylinder(0.024, 0.16, (x, y, 1.35), 8), "cream")
        f.add(lathe([(0, 0), (0.018, 0.024), (0, 0.08)], 6, (x, y, 1.515)), "yellow", "glow", flat=True)
    return [p, f]


def easel():
    """Üstünde yarım kalmış bir hırsız portresi olan şövale."""
    p = Part("easel")
    for s in (1, -1):
        p.add(tube([(s * 0.42, -0.22, 0), (s * 0.06, 0.02, 1.85)], 0.028, 4), "wood")
    p.add(tube([(0, 0.55, 0), (0, 0.04, 1.75)], 0.028, 4), "wood")
    p.add(box((0.86, 0.10, 0.05), (0, -0.15, 0.80), 0.01), "wood_dark")
    lean = (-0.13, 0, 0)
    p.add(box((0.76, 0.035, 0.92), (0, -0.11, 1.29), 0.006, lean), "white")
    p.add(ball((0.17, 0.02, 0.20), (0, -0.125, 1.37), 10, 6, lean), "skin", flat=True)
    p.add(box((0.36, 0.05, 0.08), (0, -0.125, 1.43), 0.01, lean), "black", flat=True)
    p.add(box((0.40, 0.035, 0.24), (0, -0.155, 1.05), 0.01, lean), "red", flat=True)
    for s in (1, -1):
        p.add(ball((0.03, 0.02, 0.03), (s * 0.07, -0.15, 1.43), 7, 5), "white", flat=True)
    p.add(box((0.26, 0.02, 0.05), (-0.18, -0.165, 1.62), 0.008, (-0.13, 0.25, 0)), "blue", flat=True)
    return [p]


# --- 5. şato: Opera Şatosu ---

def glass_case(name="glass_case", ice=False):
    """Kristal vitrin. Eşya y = 0,98 tablasına konur; glass gizlenip glass_broken konunca kırılmış görünür."""
    p = Part(name)
    stone, trim, kind = ("glass", "white", "gem") if ice else ("wood_dark", "gold", "metal")
    p.add(box((0.92, 0.92, 0.12), (0, 0, 0.06), 0.025), stone, "gem" if ice else "palette")
    p.add(box((0.74, 0.74, 0.76), (0, 0, 0.48), 0.03, taper=0.94), "blue" if ice else "red_dark", "gem" if ice else "palette")
    p.add(box((0.90, 0.90, 0.10), (0, 0, 0.91), 0.02), stone, "gem" if ice else "palette")
    p.add(box((0.74, 0.74, 0.03), (0, 0, 0.965), 0.008), "white" if ice else "purple")
    for s in (1, -1):
        for t in (1, -1):
            p.add(ball((0.045, 0.045, 0.045), (s * 0.41, t * 0.41, 0.985), 8, 5), trim, kind)
        p.add(box((0.84, 0.035, 0.03), (0, s * 0.395, 0.975), 0.005), trim, kind)
        p.add(box((0.035, 0.84, 0.03), (s * 0.395, 0, 0.975), 0.005), trim, kind)
    p.add(slab([(sin(pi * k / 4) * 0.10, cos(pi * k / 4) * 0.10) for k in range(8)], 0.04, (0, -0.36, 0.50)), trim, kind)
    g = Part("glass", (0, 0, 0.98))
    g.add(box((0.76, 0.76, 0.80), (0, 0, 1.385), 0.02), "glass", "clear", flat=True)
    e = Part("glass_edges", (0, 0, 0.98), parent="glass")
    for s in (1, -1):
        for t in (1, -1):
            e.add(box((0.022, 0.022, 0.80), (s * 0.38, t * 0.38, 1.385), 0.004), "white" if ice else "glass", "gem", flat=True)
        e.add(box((0.78, 0.022, 0.022), (0, s * 0.38, 1.785), 0.004), "white" if ice else "glass", "gem", flat=True)
        e.add(box((0.022, 0.78, 0.022), (s * 0.38, 0, 1.785), 0.004), "white" if ice else "glass", "gem", flat=True)
    return [p, g, e]


def glass_broken():
    """Kırılmış vitrinin kenarında kalan camlar ve yere saçılanlar; glass_case ile aynı yere konur."""
    p = Part("glass_broken")
    rng = random.Random(12)
    for side in range(4):
        x, points, tops = -0.37, [(-0.37, 0)], []
        while x < 0.37:
            x = min(x + rng.uniform(0.07, 0.15), 0.37)
            tops.append((x, rng.choice((0.04, 0.10, 0.16, 0.27)) + rng.uniform(0, 0.05)))
        points += [(0.37, 0)] + tops[::-1]
        a = HALF * side
        p.add(slab(points, 0.014, (sin(a) * 0.375, -cos(a) * 0.375, 0.985), (0, 0, a)), "glass", "gem", flat=True)
    for i in range(20):
        a, r = rng.uniform(0, 2 * pi), rng.uniform(0.55, 1.05)
        k = rng.uniform(0.035, 0.085)
        p.add(slab([(-k, -k * 0.6), (k * 0.9, -k * 0.3), (rng.uniform(-k, k), k)], 0.010, (cos(a) * r, sin(a) * r, 0.012), (HALF + rng.uniform(-0.15, 0.15), 0, a)), "glass", "gem", flat=True)
    return [p]


LEAF_HINGE = -0.8201  # wall_doorway kanadının menteşesiyle aynı


def voice_door(kind):
    """Yüzlü kapı: duvarı wall_doorway ile aynıdır. mouth aşağı iner, eye_* gözbebekleri kayar."""
    name = f"voice_door_{kind}"
    p = kaykit_part("wall_doorway", "wall_doorway", name)
    main, trim, lips = {"low": ("bronze", "gold_dark", "red_dark"), "high": ("gold", "pink", "red"), "pirate": ("wood_dark", "iron", "red_dark")}[kind]
    metal = "palette" if kind == "pirate" else "metal"
    leaf = Part("voice_door_leaf", (LEAF_HINGE, 0, 0))
    arch = [(-0.97, 0.03), (0.97, 0.03), (0.97, 2.55), (0.86, 2.82), (0.60, 3.01), (0.25, 3.08), (-0.25, 3.08), (-0.60, 3.01), (-0.86, 2.82), (-0.97, 2.55)]
    leaf.add(slab(arch, 0.16), main, metal)
    inner = [(x * 0.90, 1.55 + (z - 1.55) * 0.94) for x, z in arch]
    for y in (-0.09, 0.09):
        for a, b in zip(arch, arch[1:] + arch[:1]):
            a, b = [(x * 0.94, 1.55 + (z - 1.55) * 0.965) for x, z in (a, b)]
            leaf.add(tube([(a[0], y, a[1]), (b[0], y, b[1])], 0.035, 5), trim, "metal", shade=(-0.4, 3.4))
    leaf.add(slab(inner, 0.02, (0, 0.085, 0)), trim, "metal")
    # Yüz: kaşlar, göz akları, burun, yanaklar
    front = -0.08
    for s, side in ((1, "left"), (-1, "right")):
        patched = kind == "pirate" and s < 0
        if patched:
            leaf.add(disc(0.23, 0.07, (s * 0.38, front, 2.16), 12, 0.02), "black")
            leaf.add(tube([(s * 0.95, front - 0.02, 1.95), (s * 0.38, front - 0.05, 2.20), (0.0, front - 0.03, 2.55), (0.35, front - 0.02, 2.93)], 0.028, 5), "black")
        else:
            leaf.add(ball((0.21, 0.09, 0.19 if kind != "high" else 0.24), (s * 0.38, front - 0.01, 2.16), 12, 7), "white", flat=True)
        brow = {"low": -0.32, "high": 0.25, "pirate": -0.15}[kind]
        leaf.add(box((0.50, 0.10, 0.10 if kind != "high" else 0.06), (s * 0.40, front - 0.06, 2.47), 0.03, (0, s * brow, 0)), "charcoal" if kind != "high" else "leather")
        leaf.add(ball((0.18, 0.07, 0.13), (s * 0.62, front - 0.01, 1.62), 10, 6), "red" if kind == "high" else main, "palette" if kind == "high" else metal)
        if kind == "high":  # kirpik ve küpe
            for k in range(4):
                leaf.add(box((0.025, 0.05, 0.13), (s * (0.24 + 0.10 * k), front - 0.06, 2.415 - 0.018 * (k - 1) ** 2), 0.005, (0, s * (-0.25 + 0.28 * k), 0)), "black")
            leaf.add(lathe([(0, 0), (0.07, 0.06), (0.03, 0.18), (0, 0.19)], 8, (s * 0.83, front - 0.06, 1.62)), "teal", "gem")
        else:
            curl = [(s * 0.03, front - 0.12, 1.52), (s * 0.22, front - 0.13, 1.47), (s * 0.45, front - 0.10, 1.50), (s * 0.66, front - 0.08, 1.62), (s * 0.72, front - 0.07, 1.76), (s * 0.62, front - 0.07, 1.80)]
            leaf.add(tube(curl, [0.075, 0.095, 0.08, 0.055, 0.035, 0.015], 8, 0.8), "charcoal" if kind == "low" else "orange_dark")
    leaf.add(tube([(0, front - 0.03, 2.22), (0, front - 0.12, 1.95), (0, front - 0.20, 1.76), (0, front - 0.08, 1.66)], [0.07, 0.10, 0.145, 0.08], 9), main, metal)
    hole = [(sin(2 * pi * i / 14) * 0.44, cos(2 * pi * i / 14) * 0.30) for i in range(14)]
    leaf.add(slab(hole, 0.03, (0, front - 0.01, 1.08)), "black", flat=True)
    leaf.add(ball((0.24, 0.04, 0.13), (0, front - 0.02, 0.92), 10, 5), "pink")
    for k in range(5):
        leaf.add(box((0.105, 0.05, 0.10), ((k - 2) * 0.112, front - 0.045, 1.30 - 0.012 * (k - 2) ** 2), 0.015), "gold" if kind == "pirate" and k == 3 else "white", "metal" if kind == "pirate" and k == 3 else "palette")
    upper = [(-0.50, front - 0.05, 1.12), (-0.34, front - 0.09, 1.33), (-0.12, front - 0.11, 1.41), (0, front - 0.11, 1.385), (0.12, front - 0.11, 1.41), (0.34, front - 0.09, 1.33), (0.50, front - 0.05, 1.12)]
    leaf.add(tube(upper, [0.02, 0.055, 0.065, 0.055, 0.065, 0.055, 0.02], 7), lips)
    if kind == "low":
        leaf.add(slab([(-0.28, 0), (0.28, 0), (0.20, 0.14), (0, 0.24), (-0.20, 0.14)], 0.10, (0, front - 0.04, 2.70)), "gold", "metal")
        for s in (1, -1):  # papyon
            leaf.add(slab([(0, -0.05), (s * 0.32, -0.15), (s * 0.32, 0.15), (0, 0.05)][::s], 0.10, (0, front - 0.03, 0.33)), "black")
        leaf.add(ball((0.08, 0.08, 0.08), (0, front - 0.06, 0.33), 8, 6), "charcoal")
    elif kind == "high":
        for k in range(-2, 3):
            leaf.add(tube([(k * 0.05, front - 0.02, 2.62), (k * 0.13, front - 0.06, 2.80), (k * 0.20, front - 0.05, 2.93)], [0.03, 0.055, 0.012], 6), ("teal", "purple")[k % 2])
        leaf.add(ball((0.09, 0.05, 0.09), (0, front - 0.05, 2.62), 9, 6), "red", "gem")
        for k in range(9):  # inci kolye
            a = pi * (k + 0.5) / 9
            leaf.add(ball(0.055, (cos(a) * 0.55, front - 0.04, 0.60 - sin(a) * 0.28), 7, 5), "white", "gem")
    else:
        leaf.add(slab([(-0.75, 2.62), (0.75, 2.62), (0.62, 2.76), (0.25, 3.02), (-0.25, 3.02), (-0.62, 2.76)], 0.14, (0, front - 0.03, 0)), "black")
        leaf.add(ball((0.10, 0.04, 0.10), (0, front - 0.10, 2.84), 9, 6), "white", flat=True)
        for t in (0.5, -0.5):
            leaf.add(box((0.34, 0.03, 0.045), (0, front - 0.095, 2.745), 0.01, (0, t, 0)), "white", flat=True)
    mouth = Part("mouth", (0, front, 1.08), parent="voice_door_leaf")
    lower = [(-0.49, front - 0.05, 1.12), (-0.38, front - 0.09, 0.93), (-0.15, front - 0.11, 0.83), (0.15, front - 0.11, 0.83), (0.38, front - 0.09, 0.93), (0.49, front - 0.05, 1.12)]
    lift = 0.17  # kapalı ağız: alt dudak yukarıdadır
    jaw = [(x, y, z + lift * (1 - abs(x) / 0.5)) for x, y, z in lower]
    mouth.add(tube(jaw, [0.02, 0.06, 0.08, 0.08, 0.06, 0.02], 7), lips)
    chin = [(-0.44, 1.10), (-0.30, 1.02), (0, 0.99), (0.30, 1.02), (0.44, 1.10), (0.36, 0.80), (0.16, 0.70), (-0.16, 0.70), (-0.36, 0.80)]
    mouth.add(slab(chin[::-1], 0.07, (0, front - 0.03, 0)), main, metal)
    parts = [p, leaf, mouth]
    for s, side in ((1, "left"), (-1, "right")):
        if kind == "pirate" and s < 0:
            continue
        e = Part(f"eye_{side}", (s * 0.38, front - 0.095, 2.15), parent="voice_door_leaf")
        e.add(ball((0.075, 0.025, 0.095), (s * 0.38, front - 0.095, 2.15), 10, 6), "black", flat=True)
        e.add(ball((0.022, 0.01, 0.028), (s * 0.38 - 0.028, front - 0.118, 2.19), 6, 4), "white", flat=True)
        parts.append(e)
    return parts


def gong_stand():
    """Sahnedeki orkestranın gongu; gong x ekseninde sallanır."""
    p = Part("gong_stand")
    for s in (1, -1):
        p.add(box((0.12, 0.70, 0.10), (s * 0.95, 0, 0.05), 0.02), "wood_dark")
        p.add(cylinder(0.055, 2.15, (s * 0.95, 0, 0.08), 8), "red")
        p.add(ball(0.09, (s * 0.95, 0, 2.27), 9, 6), "gold", "metal")
    p.add(cylinder(0.05, 2.2, (-1.1, 0, 2.12), 8, (0, HALF, 0)), "red")
    p.add(cylinder(0.035, 1.9, (-0.95, 0, 0.35), 8, (0, HALF, 0)), "red_dark")
    g = Part("gong", (0, 0, 2.12))
    for s in (1, -1):
        g.add(cylinder(0.014, 0.38, (s * 0.35, 0, 1.76), 5), "cream")
    g.add(cylinder(0.72, 0.09, (0, 0.045, 1.22), 24, (HALF, 0, 0), 0.03), "gold", "metal")
    g.add(cylinder(0.50, 0.12, (0, 0.06, 1.22), 20, (HALF, 0, 0), 0.02), "gold_dark", "metal")
    g.add(ball((0.18, 0.12, 0.18), (0, -0.03, 1.22), 14, 7), "gold", "metal")
    return [p, g]


def cello():
    p = Part("cello")
    body = [(-0.14, 0.12), (0.14, 0.12), (0.225, 0.22), (0.215, 0.38), (0.135, 0.48), (0.15, 0.58), (0.175, 0.68), (0.12, 0.80), (0.04, 0.84), (-0.04, 0.84), (-0.12, 0.80), (-0.175, 0.68), (-0.15, 0.58), (-0.135, 0.48), (-0.215, 0.38), (-0.225, 0.22)]
    p.add(slab(body, 0.15), "orange_dark")
    p.add(slab([(x * 0.86, 0.48 + (z - 0.48) * 0.88) for x, z in body], 0.17), "orange")
    p.add(box((0.05, 0.05, 0.62), (0, -0.095, 1.02), 0.01), "black")
    p.add(ball((0.045, 0.055, 0.045), (0, -0.09, 1.36), 8, 6), "wood_dark")
    for s in (1, -1):
        p.add(slab([(s * 0.07, 0.36), (s * 0.095, 0.38), (s * 0.075, 0.54), (s * 0.055, 0.52)][::s], 0.176), "black", flat=True)
        for z in (1.28, 1.33):
            p.add(cylinder(0.012, 0.09, (s * 0.02 - (0.09 if s < 0 else 0), -0.09, z), 5, (0, HALF, 0)), "black")
    p.add(box((0.16, 0.06, 0.05), (0, -0.10, 0.42), 0.01), "wood_light")
    for k in (-1.5, -0.5, 0.5, 1.5):
        p.add(box((0.004, 0.004, 1.02), (k * 0.011, -0.131, 0.82), 0), "white", flat=True)
    p.add(cylinder(0.012, 0.13, (0, 0, 0), 6), "steel", "metal")
    return [p]


def music_stand():
    p = Part("music_stand")
    for i in range(3):
        a = 2 * pi * i / 3 + HALF
        p.add(tube([(cos(a) * 0.28, sin(a) * 0.28, 0.012), (0, 0, 0.22)], 0.013, 5), "iron", "metal")
    p.add(cylinder(0.016, 0.98, (0, 0, 0.15), 6), "iron", "metal")
    p.add(box((0.52, 0.02, 0.36), (0, 0.02, 1.22), 0.006, (-0.35, 0, 0)), "iron", "metal")
    p.add(box((0.52, 0.07, 0.02), (0, -0.075, 1.05), 0.004), "iron", "metal")
    for s in (1, -1):
        p.add(box((0.21, 0.012, 0.28), (s * 0.108, -0.004, 1.215), 0.003, (-0.35, 0, s * 0.05)), "white", flat=True)
        for k in range(4):
            p.add(box((0.16, 0.006, 0.010), (s * 0.108, -0.012 + (k - 1.5) * 0.02, 1.215 + (k - 1.5) * 0.055), 0, (-0.35, 0, s * 0.05)), "black", flat=True)
    return [p]


def timpani():
    p = Part("timpani")
    p.add(lathe([(0.10, 0.18), (0.30, 0.28), (0.40, 0.50), (0.42, 0.74)], 16), "bronze", "metal")
    p.add(lathe([(0.445, 0.72), (0.445, 0.79), (0.42, 0.80)], 16), "steel", "metal")
    p.add(cylinder(0.415, 0.012, (0, 0, 0.79), 16), "cream", flat=True)
    for i in range(4):
        a = HALF * i + pi / 4
        p.add(tube([(cos(a) * 0.44, sin(a) * 0.44, 0.74), (cos(a) * 0.40, sin(a) * 0.40, 0.30), (cos(a) * 0.42, sin(a) * 0.42, 0)], 0.02, 5), "iron", "metal")
    for s in (1, -1):
        p.add(tube([(s * 0.05, -0.18, 0.83), (s * 0.22, 0.20, 0.825)], 0.011, 5), "wood_light")
        p.add(ball(0.038, (s * 0.22, 0.20, 0.838), 7, 5), "red")
    return [p]


# --- 6. şato: Korsan Kalesi ---

CAGE_TOP = 2.45


def parrot_cage():
    """Ayaklı kafes. Papağan y = 1,52'deki tüneğe konur; örtünün ucu HIGH'taki halkaya asılır."""
    p = Part("parrot_cage")
    p.add(lathe([(0.34, 0), (0.34, 0.04), (0.08, 0.12), (0.045, 0.25), (0.045, 1.14), (0.12, 1.20), (0.44, 1.24), (0.46, 1.30), (0.42, 1.30)], 14), "gold_dark", "metal")
    p.add(ring(0.44, 0.022, (0, 0, 1.31), 16), "gold", "metal")
    p.add(ring(0.44, 0.016, (0, 0, 1.75), 16), "gold", "metal")
    n = 14
    for i in range(n):
        a = 2 * pi * (i + 0.5) / n
        if i in (9, 10, 11):  # önü açık kapı
            bars = [(0.44, 1.95), (0.42, 2.12), (0.27, 2.34), (0.04, 2.43)]
        else:
            bars = [(0.44, 1.30), (0.44, 1.95), (0.42, 2.12), (0.27, 2.34), (0.04, 2.43)]
        p.add(tube([(cos(a) * r, sin(a) * r, z) for r, z in bars], 0.010, 4), "gold", "metal")
    p.add(ring(0.44, 0.018, (0, 0, 1.95), 16), "gold", "metal")
    p.add(ball((0.07, 0.07, 0.05), (0, 0, CAGE_TOP), 9, 5), "gold", "metal")
    p.add(ring(0.055, 0.014, (0, 0, HIGH - 0.02), 10, (HALF, 0, 0)), "red")
    p.add(cylinder(0.018, 0.80, (-0.40, 0, 1.502), 7, (0, HALF, 0)), "wood")
    for s in (1, -1):
        p.add(cylinder(0.008, 0.72, (s * 0.30, 0, 1.52), 4), "iron", "metal")
    p.add(lathe([(0.05, 0), (0.06, 0.05), (0.05, 0.05), (0.04, 0.01)], 9, (0.27, -0.12, 1.31)), "blue")
    p.add(ball((0.045, 0.045, 0.02), (0.27, -0.12, 1.35), 7, 4), "yellow")
    return [p]


def parrot_cover():
    """Kafesin üstüne atılmış örtü; parrot_cage ile aynı yere konur."""
    p = Part("parrot_cover", smooth=60)
    sides, verts, faces = 28, [], []
    rows = [(0.02, 2.52, 0), (0.30, 2.42, 0.2), (0.47, 2.18, 0.6), (0.51, 1.80, 0.9), (0.53, 1.45, 1.3), (0.55, 1.18, 1.7)]
    for r, z, wave in rows:
        for i in range(sides):
            a = 2 * pi * i / sides
            k = r + 0.022 * wave * (1 if i % 2 else -1)
            verts.append((cos(a) * k, sin(a) * k, z - (0.06 if i % 4 < 2 and z < 1.3 else 0)))
    m = len(rows)
    for r in range(m - 1):
        for i in range(sides):
            j = (i + 1) % sides
            faces.append([r * sides + i, (r + 1) * sides + i, (r + 1) * sides + j, r * sides + j])
    faces.append(list(range(sides)))
    faces.append([(m - 1) * sides + i for i in range(sides)][::-1])
    p.add(([_v(*v) for v in verts], faces), "blue_dark", shade=(0.9, 2.6))
    for i in range(9):
        a = 2 * pi * i / 9
        star = [(sin(pi * k / 5) * (0.055 if k % 2 == 0 else 0.023), cos(pi * k / 5) * (0.055 if k % 2 == 0 else 0.023)) for k in range(10)]
        p.add(slab(star, 0.02, (sin(a) * 0.545, -cos(a) * 0.545, 1.60 + 0.26 * (i % 2)), (0, 0, a)), "yellow", flat=True)
    return [p]


def biscuit():
    p = Part("biscuit")
    p.add(lathe([(0.058, 0), (0.062, 0.006), (0.058, 0.018), (0, 0.022)], 12), "wood_light")
    for i in range(6):
        a, r = i * 2.4, 0.012 + 0.006 * i
        p.add(ball((0.009, 0.009, 0.006), (cos(a) * r, sin(a) * r, 0.020), 5, 4), "wood_dark")
    return [p]


def biscuit_tin():
    p = Part("biscuit_tin")
    p.add(lathe([(0.13, 0), (0.135, 0.01), (0.135, 0.13), (0.125, 0.13), (0.12, 0.09), (0, 0.09)], 14), "red", "metal")
    p.add(ring(0.133, 0.008, (0, 0, 0.125), 14), "gold", "metal")
    for i in range(6):
        a = 2 * pi * i / 6
        p.add(lathe([(0.055, 0), (0.058, 0.008), (0, 0.016)], 9, (cos(a) * 0.055, sin(a) * 0.055, 0.098 + 0.012 * (i % 3)), (0.35 * sin(a), -0.35 * cos(a), 0)), "wood_light")
    p.add(cylinder(0.14, 0.03, (0.20, -0.06, 0.10), 14, (0, 0.95, 0), 0.006), "red", "metal")
    return [p]


def tide_gauge():
    """Mahzen duvarındaki su cetveli: 1,80 m su sınırı, 2,05 m yürüyebilme çizgisi. marker suyla yükselir."""
    p = Part("tide_gauge")
    p.add(box((0.44, 0.07, 2.70), (0, -0.035, 1.35), 0.015), "wood_dark")
    for i in range(13):
        z = 0.20 * (i + 1)
        long = 0.26 if (i + 1) % 5 == 0 else 0.14
        p.add(box((long, 0.03, 0.022), (0.20 - long / 2, -0.075, z), 0.004), "white", flat=True)
    p.add(box((0.46, 0.03, 0.05), (0, -0.080, 1.80), 0.008), "blue", flat=True)
    p.add(box((0.46, 0.03, 0.05), (0, -0.080, 2.05), 0.008), "red", flat=True)
    for k in range(3):  # dalga
        p.add(tube([(-0.17 + 0.0, -0.09, 1.62 - 0.12 * k), (-0.12, -0.09, 1.66 - 0.12 * k), (-0.07, -0.09, 1.62 - 0.12 * k), (-0.02, -0.09, 1.66 - 0.12 * k)], 0.012, 5), "blue", flat=True)
    p.add(ball((0.07, 0.03, 0.08), (0, -0.09, 2.45), 9, 6), "white", flat=True)
    for s in (1, -1):
        p.add(ball((0.020, 0.02, 0.026), (s * 0.028, -0.115, 2.46), 6, 5), "black", flat=True)
        p.add(box((0.30, 0.02, 0.035), (0, -0.075, 2.33), 0.008, (0, s * 0.45, 0)), "white", flat=True)
    m = Part("marker", (-0.30, -0.08, 0.0))
    m.add(ball((0.10, 0.08, 0.10), (-0.30, -0.08, 0.0), 10, 7), "red")
    m.add(ring(0.095, 0.022, (-0.30, -0.08, 0.0), 12), "white")
    m.add(cylinder(0.012, 0.16, (-0.30, -0.08, 0.08), 5), "iron", "metal")
    return [p, m]


def rowboat():
    p = Part("rowboat", smooth=35)
    stations = [(-1.55, 0.06, 0.78), (-1.05, 0.44, 0.62), (0.0, 0.62, 0.55), (0.95, 0.52, 0.57), (1.40, 0.40, 0.60)]
    verts, faces = [], []
    for y, half, top in stations:
        for shrink in (0.0, 0.05):
            h = max(half - shrink, 0.02)
            floor = 0.04 + shrink + (0.18 if y < -1.5 else 0)
            verts += [_v(-h, y, top), _v(-h * 0.62, y, floor), _v(h * 0.62, y, floor), _v(h, y, top)]
    for i in range(len(stations) - 1):
        a, b = i * 8, (i + 1) * 8
        for k in range(3):
            faces += [[a + k, a + k + 1, b + k + 1, b + k], [a + 4 + k, b + 4 + k, b + 5 + k, a + 5 + k]]
        faces += [[a, b, b + 4, a + 4], [a + 3, a + 7, b + 7, b + 3]]
    for a, turn in ((0, 1), ((len(stations) - 1) * 8, -1)):
        for k in range(3):
            faces.append([a + k, a + 4 + k, a + 5 + k, a + k + 1][::turn])
    p.add((verts, faces), "wood")
    last = (len(stations) - 1) * 8
    p.add(([verts[last + k] for k in range(4)] + [verts[last + k] + _v(0, 0.05, 0) for k in range(4)],
           [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]), "wood_dark")
    for y, w in ((-0.55, 1.04), (0.35, 1.14)):
        p.add(box((w, 0.24, 0.05), (0, y, 0.42), 0.01), "wood_light")
    for s in (1, -1):
        p.add(tube([(s * h, y, z + 0.01) for y, h, z in stations], 0.035, 5), "red")
        p.add(tube([(s * 0.30, -0.95, 0.52), (s * 0.34, 1.0, 0.52)], 0.022, 6), "wood_light")
        p.add(box((0.15, 0.42, 0.025), (s * 0.345, 1.18, 0.52), 0.01), "wood_light")
    return [p]


def cannon():
    p = Part("cannon")
    tilt = (HALF - 0.12, 0, 0)
    p.add(lathe([(0.0, -0.10), (0.05, -0.07), (0.06, -0.02), (0.19, 0.02), (0.20, 0.10), (0.17, 0.45), (0.15, 0.95), (0.13, 1.25), (0.165, 1.32), (0.165, 1.40), (0.09, 1.40), (0.085, 1.05), (0, 1.05)], 14, (0, 0.52, 0.56), tilt), "charcoal", "metal")
    for d in (0.16, 0.62, 1.10):
        p.add(ring(0.185 - 0.035 * d, 0.020, (0, 0.52 - d * cos(0.12), 0.56 + d * sin(0.12)), 14, tilt), "gold_dark", "metal")
    for s in (1, -1):
        p.add(slab([(-0.55, 0.16), (0.62, 0.16), (0.62, 0.34), (0.30, 0.34), (0.30, 0.46), (0.0, 0.46), (0.0, 0.62), (-0.42, 0.62), (-0.55, 0.45)], 0.09, (s * 0.25, 0, 0), (0, 0, HALF)), "wood")
        for y in (-0.36, 0.42):
            p.add(cylinder(0.155, 0.08, (s * 0.35 - 0.04, y, 0.155), 12, (0, HALF, 0), 0.015), "wood_dark")
            p.add(cylinder(0.04, 0.11, (s * 0.35 - 0.055, y, 0.155), 8, (0, HALF, 0)), "iron", "metal")
    for y in (-0.36, 0.42):
        p.add(cylinder(0.03, 0.62, (-0.31, y, 0.155), 6, (0, HALF, 0)), "iron", "metal")
    return [p]


def cannonballs():
    p = Part("cannonballs")
    p.add(box((0.62, 0.62, 0.05), (0, 0, 0.025), 0.01), "wood_dark")
    r = 0.095
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            p.add(ball(r, (x * 2 * r, y * 2 * r, 0.05 + r), 10, 6), "charcoal", "metal")
    for x in (-1, 1):
        for y in (-1, 1):
            p.add(ball(r, (x * r, y * r, 0.05 + r * 2.41), 10, 6), "charcoal", "metal")
    p.add(ball(r, (0, 0, 0.05 + r * 3.83), 10, 6), "charcoal", "metal")
    return [p]


def anchor():
    """Duvara ya da yere yaslanan 1,7 m'lik çapa."""
    p = Part("anchor")
    p.add(cylinder(0.055, 1.30, (0, 0, 0.16), 8), "iron", "metal")
    p.add(ring(0.12, 0.030, (0, 0, 1.58), 12, (HALF, 0, 0)), "iron", "metal")
    p.add(cylinder(0.04, 0.86, (-0.43, 0, 1.28), 7, (0, HALF, 0)), "wood_dark")
    arc = [(sin(a) * 0.58, 0, 0.66 - cos(a) * 0.58) for a in (-1.25, -0.8, -0.4, 0, 0.4, 0.8, 1.25)]
    p.add(tube(arc, [0.035, 0.05, 0.06, 0.07, 0.06, 0.05, 0.035], 7), "iron", "metal")
    for s in (1, -1):
        p.add(ball(0.055, (s * 0.44, 0, 1.28), 8, 5), "iron", "metal")
        p.add(slab([(0, 0.24), (s * -0.17, -0.06), (s * 0.13, -0.10)][::-s], 0.06, (s * 0.565, 0, 0.56)), "iron", "metal")
    p.add(tube([(0.05, -0.05, 1.46), (0.13, -0.09, 1.0), (-0.10, -0.10, 0.65), (0.14, -0.09, 0.30), (0.35, -0.12, 0.03), (0.62, -0.10, 0.03)], 0.026, 6), "cream")
    return [p]


def ship_wheel():
    """Dümen; arkası duvara dayanır, wheel ortasından döner."""
    p = Part("ship_wheel")
    p.add(disc(0.16, 0.12, (0, 0, 0), 12, 0.02), "wood_dark")
    w = Part("wheel", (0, -0.15, 0))
    w.add(ring(0.42, 0.045, (0, -0.15, 0), 20, (HALF, 0, 0)), "wood")
    w.add(ring(0.42, 0.018, (0, -0.195, 0), 20, (HALF, 0, 0)), "gold", "metal")
    w.add(disc(0.12, 0.10, (0, -0.10, 0), 12, 0.02), "gold", "metal")
    for i in range(8):
        a = 2 * pi * i / 8
        w.add(tube([(sin(a) * r, -0.15, cos(a) * r) for r in (0.08, 0.42, 0.50, 0.62)], [0.024, 0.024, 0.030, 0.018], 6), "wood_light")
    return [p, w]


# --- 7. şato: Buz Şatosu ---

def wind_face():
    """Yanaklarını şişirip üfleyen buz yüz: rüzgârın geldiği yer. Arkası duvara dayanır, başlangıç noktası ortasıdır."""
    p = Part("wind_face")
    p.add(ball((0.85, 0.42, 0.88), (0, 0, 0), 16, 9), "glass", "gem", shade=(-1.3, 0.9))
    for i in range(11):  # buzdan yele
        a = pi * 2 * i / 11 + 0.12
        x, z = sin(a), cos(a)
        long = 0.42 + 0.14 * (i % 2)
        p.add(tube([(x * 0.70, 0.02, z * 0.72), (x * (0.85 + long * 0.5) + 0.08 * z, -0.02, z * (0.88 + long * 0.5) - 0.08 * x), (x * (0.85 + long), 0.0, z * (0.88 + long))], [0.20, 0.14, 0.02], 6, 0.7), "white")
    for s, side in ((1, "left"), (-1, "right")):
        p.add(ball((0.15, 0.07, 0.17), (s * 0.27, -0.38, 0.30), 10, 6), "white", flat=True)
        p.add(ball((0.055, 0.03, 0.07), (s * 0.24, -0.445, 0.27), 8, 5), "blue_dark", flat=True)
        p.add(box((0.34, 0.09, 0.09), (s * 0.29, -0.40, 0.54), 0.03, (0, s * -0.35, 0)), "white")
    p.add(ball((0.10, 0.12, 0.12), (0, -0.44, 0.06), 9, 6), "blue", "gem")
    p.add(ring(0.155, 0.065, (0, -0.44, -0.30), 14, (HALF, 0, 0)), "blue", "gem")
    p.add(disc(0.14, 0.02, (0, -0.42, -0.30), 14), "black", flat=True)
    cheeks = Part("cheeks", (0, -0.20, -0.16))
    for s in (1, -1):
        cheeks.add(ball((0.29, 0.24, 0.27), (s * 0.44, -0.27, -0.16), 12, 7), "glass", "gem", shade=(-0.7, 0.2))
        cheeks.add(ball((0.13, 0.05, 0.10), (s * 0.47, -0.49, -0.13), 9, 5), "pink", flat=True)
    return [p, cheeks]


def _ice(p, size, at, bevel=0.05, rot=(0, 0, 0), taper=1.0, color="glass"):
    p.add(box(size, at, bevel, rot, taper), color, "gem")


def ice_bridge():
    """4 m'lik köprü gözü, -Z yönünde uzar; üst yüzü y = 0. Uç uca dizilir."""
    p = Part("ice_bridge")
    rng = random.Random(2)
    for i in range(5):
        _ice(p, (2.38, 0.78, 0.26), (0, -1.6 + 0.8 * i, -0.13), 0.035)
    p.add(box((2.0, 4.0, 0.04), (0, 0, 0.0), 0), "white", shade=(-0.2, 0.05))
    for s in (1, -1):
        _ice(p, (0.16, 4.0, 0.16), (s * 1.12, 0, 0.08), 0.03, color="blue")
        for i in range(8):
            y, long = -1.8 + 0.5 * i + rng.uniform(-0.08, 0.08), rng.uniform(0.35, 0.95)
            p.add(lathe([(rng.uniform(0.06, 0.10), 0), (0, long)], 6, (s * rng.uniform(0.75, 1.12), y, -0.24), (pi, 0, 0)), "glass", "gem")
    return [p]


def ice_pillar():
    """Rüzgâr siperi olan buz sütun: 0,9 m geniş, 3,2 m yüksek."""
    p = Part("ice_pillar", smooth=20)
    p.add(lathe([(0.62, 0.01), (0.60, 0.22), (0.46, 0.34), (0.40, 1.6), (0.46, 2.72), (0.58, 2.86), (0.60, 3.05)], 7), "glass", "gem", shade=(-0.8, 3.2))
    p.add(lathe([(0.64, 3.02), (0.62, 3.12), (0.35, 3.22), (0, 3.26)], 9), "white")
    p.add(lathe([(0.86, 0), (0.70, 0.10), (0.46, 0.20)], 10), "white")
    for i in range(6):
        a = 2 * pi * i / 6 + 0.3
        p.add(lathe([(0.075, 0), (0, 0.32 + 0.16 * (i % 3))], 5, (cos(a) * 0.52, sin(a) * 0.52, 2.90), (pi, 0, 0)), "white", "gem")
    return [p]


def floor_ice_large():
    """4 x 4 m buz zemin; üst yüzü y = 0,02."""
    p = Part("floor_ice_large")
    p.add(box((4.0, 4.0, 0.12), (0, 0, -0.04), 0), "glass", "gem", shade=(-0.35, 0.05))
    rng = random.Random(8)
    for _ in range(9):
        x, y, a = rng.uniform(-1.4, 1.4), rng.uniform(-1.4, 1.4), rng.uniform(0, pi)
        points = [(x + cos(a) * t + rng.uniform(-0.07, 0.07), y + sin(a) * t + rng.uniform(-0.07, 0.07), 0.020) for t in (-0.45, -0.15, 0.12, 0.42)]
        p.add(tube(points, [0.003, 0.012, 0.012, 0.003], 4, 0.5), "white", flat=True)
    for x, y, r in ((-1.55, 1.45, 0.42), (1.5, -1.35, 0.5), (1.3, 1.6, 0.3)):
        p.add(ball((r, r * 0.75, 0.08), (x, y, 0.0), 10, 5), "white", shade=(-0.2, 0.08))
    return [p]


def icicles():
    """Tavana ya da kirişe asılan 2 m'lik buz sarkıtı dizisi; başlangıç noktası üsttedir."""
    p = Part("icicles")
    rng = random.Random(4)
    p.add(box((2.0, 0.22, 0.10), (0, 0, -0.04), 0.03), "white")
    for i in range(13):
        x = -0.92 + 1.84 * i / 12
        long = rng.choice((0.25, 0.4, 0.6, 0.85))
        p.add(lathe([(0.085, 0), (0.05, long * 0.45), (0, long)], 6, (x, rng.uniform(-0.05, 0.05), -0.07), (pi, 0, 0)), "glass", "gem")
    return [p]


def snowman():
    """Şapkasını şato sahibinden çalmış kardan adam, 1,75 m."""
    p = Part("snowman")
    for r, z in ((0.46, 0.38), (0.34, 0.95), (0.25, 1.38)):
        p.add(ball((r, r, r * 0.94), (0, 0, z), 13, 8), "white", shade=(z - r * 2, z + r))
    p.add(lathe([(0.035, 0), (0, 0.26)], 7, (0, -0.23, 1.38), (HALF, 0, 0)), "orange")
    for s in (1, -1):
        p.add(ball((0.03, 0.02, 0.035), (s * 0.085, -0.225, 1.46), 7, 5), "black", flat=True)
        p.add(tube([(s * 0.28, 0, 1.02), (s * 0.55, -0.05, 1.20), (s * 0.72, -0.05, 1.42)], [0.024, 0.02, 0.012], 5), "wood_dark")
        p.add(tube([(s * 0.60, -0.05, 1.27), (s * 0.74, -0.05, 1.26)], [0.013, 0.006], 5), "wood_dark")
    for z, y in ((1.06, -0.325), (0.92, -0.343), (0.60, -0.40)):
        p.add(ball((0.03, 0.02, 0.03), (0, y, z), 7, 5), "charcoal")
    for k in range(5):
        a = (k - 2) * 0.32
        p.add(ball(0.014, (sin(a) * 0.13, -0.232, 1.30 - cos(a) * 0.035 + 0.02), 5, 4), "black", flat=True)
    p.add(ring(0.21, 0.05, (0, 0, 1.19), 14), "red")
    p.add(box((0.12, 0.045, 0.32), (0.13, -0.325, 1.03), 0.015, (0.05, -0.12, 0)), "red")
    p.add(tube([(0, 0.02, 1.52), (0, 0.03, 1.64), (0.06, 0.05, 1.73), (0.17, 0.07, 1.70), (0.23, 0.08, 1.60)], [0.215, 0.17, 0.11, 0.06, 0.025], 10), "blue")
    p.add(ball(0.05, (0.24, 0.08, 1.56), 8, 5), "white")
    return [p]


def snow_pile():
    p = Part("snow_pile", smooth=60)
    for at, size in (((0, 0, 0), (0.95, 0.75, 0.42)), ((0.55, 0.25, 0), (0.6, 0.5, 0.28)), ((-0.6, -0.15, 0), (0.55, 0.5, 0.24))):
        rings = [(size[0] * cos(HALF * k / 4), size[2] * sin(HALF * k / 4)) for k in range(5)]
        rings[-1] = (0, size[2])
        p.add(lathe(rings, 12, at, squash=(1, size[1] / size[0])), "white", shade=(-0.35, 0.42))
    return [p]


def fish():
    p = Part("fish")
    p.add(tube([(0, -0.17, 0.045), (0, -0.13, 0.045), (0, -0.05, 0.045), (0, 0.05, 0.045), (0, 0.12, 0.045)], [0.016, 0.036, 0.052, 0.036, 0.014], 9, 0.85), "steel", "metal")
    p.add(slab([(0, -0.012), (0.075, -0.05), (0.055, 0), (0.075, 0.05), (0, 0.012)], 0.014, (0, 0.11, 0.045), (0, 0, HALF)), "blue")
    p.add(slab([(-0.05, 0.0), (0.05, 0.0), (0.035, 0.035), (-0.01, 0.04)], 0.012, (0, -0.02, 0.083), (0, 0, HALF)), "blue")
    for s in (1, -1):
        p.add(ball((0.008, 0.014, 0.014), (s * 0.030, -0.125, 0.058), 7, 5), "white", flat=True)
        p.add(ball((0.005, 0.007, 0.007), (s * 0.037, -0.127, 0.058), 6, 4), "black", flat=True)
    return [p]


def fish_bucket():
    p = Part("fish_bucket")
    p.add(lathe([(0.13, 0), (0.175, 0.28), (0.165, 0.28), (0.15, 0.20), (0, 0.20)], 12), "steel", "metal")
    p.add(ring(0.172, 0.010, (0, 0, 0.28), 14), "iron", "metal")
    p.add(tube([(sin(a) * 0.18, 0, 0.27 + cos(a) * 0.17) for a in (-1.5, -0.9, -0.3, 0.3, 0.9, 1.5)], 0.009, 5), "iron", "metal")
    f = fish()[0]
    for i, (x, y, lean, turn) in enumerate(((0.05, -0.04, 0.35, 0.3), (-0.06, 0.02, -0.25, 1.9), (0.02, 0.07, 0.2, 3.6))):
        m = Matrix.Translation((x, y, 0.29)) @ Euler((HALF + 0.15, lean, turn)).to_matrix().to_4x4()
        base = len(p.verts)
        for kind in f.mats:
            if kind not in p.mats:
                p.mats.append(kind)
        p.verts += [m @ Vector(v) for v in f.verts]
        p.weights += [{} for _ in f.verts]
        p.faces += [[base + k for k in face] for face in f.faces]
        p.uvs += f.uvs
        p.kinds += [p.mats.index(f.mats[k]) for k in f.kinds]
    return [p]


CATALOG = {
    "obstacles": {
        "portrait_watcher": portrait_watcher, "portrait_drape": portrait_drape,
        "glass_case": glass_case, "glass_case_ice": lambda: glass_case("glass_case_ice", True), "glass_broken": glass_broken,
        "voice_door_low": lambda: voice_door("low"), "voice_door_high": lambda: voice_door("high"),
        "voice_door_pirate": lambda: voice_door("pirate"), "gong_stand": gong_stand,
        "parrot_cage": parrot_cage, "parrot_cover": parrot_cover, "tide_gauge": tide_gauge,
        "wind_face": wind_face, "ice_bridge": ice_bridge, "ice_pillar": ice_pillar,
    },
    "decor": {
        "candelabra_floor": candelabra_floor, "easel": easel, "cello": cello, "music_stand": music_stand, "timpani": timpani,
        "rowboat": rowboat, "cannon": cannon, "cannonballs": cannonballs, "anchor": anchor, "ship_wheel": ship_wheel,
        "floor_ice_large": floor_ice_large, "icicles": icicles, "snowman": snowman, "snow_pile": snow_pile,
    },
    "props": {"cloth_folded": cloth_folded, "biscuit": biscuit, "biscuit_tin": biscuit_tin, "fish": fish, "fish_bucket": fish_bucket},
}
