"""Hatıra duvarı ve geçilen on şatodan birer parça. Adları core/castles.gd kimlikleriyle biter."""
import random
from math import cos, pi, sin

from castle_kit import HALF, disc, gear_shape, hoop
from game_corner import write
from glyphs import suit
from hideout import mask, ribbon, slot
from gilding import Fitted, fitted
from shapes import Vector, ball, box, cylinder, lathe, loft, moved, ring, slab, tube

NICHE = 0.60              # gözlerin arası
ROWS = (1.16, 0.42)       # üst ve alt sıranın tabanı


def trophy_wall():
    """On gözlü hatıra duvarı: slot_1..5 üst sıra, 6..10 alt sıra. Arkası duvara dayanır."""
    p = Fitted("trophy_wall")
    w, d = 1.60, 0.27
    p.add(box((2 * w - 0.07, 0.03, 1.52), (0, -0.015, 1.13), 0.0), "wood_dark")
    p.add(box((2 * w, d + 0.02, 0.10), (0, -(d + 0.02) / 2, 0.05), 0.012), "wood_dark")
    p.add(box((2 * w - 0.06, d - 0.02, 0.28), (0, -(d - 0.02) / 2 - 0.004, 0.23), 0.0), "wood")
    for i in range(5):  # alttaki kapaklar
        x = (i - 2) * NICHE
        p.add(box((NICHE - 0.09, 0.022, 0.20), (x, -d + 0.008, 0.235), 0.008), "wood_light")
        p.add(ring(0.022, 0.006, (x, -d - 0.008, 0.245), 11, (HALF, 0, 0), 5), "gold_dark", "metal")
    for z in (*ROWS, 1.90):
        p.add(box((2 * w - 0.05, d - 0.005, 0.045), (0, -d / 2 - 0.004, z - 0.0225), 0.006), "wood_light" if z < 1.5 else "wood_dark")
        p.add(box((2 * w - 0.01, 0.030, 0.062), (0, -d + 0.004, z - 0.028), 0.008), "wood_dark")
    for k in range(6):
        x = (k - 2.5) * NICHE
        edge = k in (0, 5)
        p.add(box((0.10 if edge else 0.05, d - 0.02, 1.50), (x + (0.05 * (1 if k else -1) if edge else 0), -d / 2, 1.11), 0.008), "wood", shade=(-0.2, 2.2))
        if edge:
            p.add(box((0.115, 0.030, 1.42), (x + (0.05 if k else -0.05), -d + 0.002, 1.12), 0.010), "wood_dark")
    cloth = ("red_dark", "blue_dark", "green_dark", "purple", "red_dark", "blue_dark", "green_dark", "purple", "red_dark", "blue_dark")
    parts = [p]
    for i in range(10):
        x, z = (i % 5 - 2) * NICHE, ROWS[i // 5]
        p.add(box((NICHE - 0.05, 0.016, 0.67), (x, -0.036, z + 0.335), 0.0), cloth[i], shade=(z - 0.3, z + 0.9))
        for s in (1, -1):  # gözün üst köşelerindeki kemer
            arch = [(s * 0.275, 0.695)] + [(s * (0.275 - 0.17 * (1 - cos(a))), 0.695 - 0.17 * (1 - sin(a))) for a in (HALF * k / 5 for k in range(6))]
            p.add(slab([(x + px, z + pz) for px, pz in arch], 0.022, (0, -d + 0.020, 0)), "wood")
        p.add(box((0.15, 0.010, 0.050), (x, -d - 0.014, z - 0.031), 0.004), "gold", "metal")
        write(p, str(i + 1), (x, -d - 0.0195, z - 0.031), 0.034, "black", bold=0.20, thick=0.004)
        parts.append(slot(f"slot_{i + 1}", (x, -0.170, z)))
    # Alınlık: maskeli arma, iki yanda çapraz levye ve kurdele
    crest = [(-1.42, 1.90), (1.42, 1.90), (1.36, 2.00), (0.95, 2.03), (0.66, 2.16), (0.40, 2.32), (0.0, 2.37), (-0.40, 2.32), (-0.66, 2.16), (-0.95, 2.03), (-1.36, 2.00)]
    p.add(slab(crest, 0.060, (0, -d + 0.075, 0)), "wood", shade=(1.7, 2.5))
    p.add(slab([(x * 0.94, 1.925 + (z - 1.90) * 0.87) for x, z in crest], 0.020, (0, -d + 0.042, 0)), "wood_dark", shade=(1.7, 2.7))
    for s in (1, -1):
        p.add(tube([(s * -0.24, -d + 0.018, 1.975), (s * 0.23, -d + 0.018, 2.255), (s * 0.275, -d + 0.018, 2.262), (s * 0.30, -d + 0.018, 2.225)], [0.013, 0.015, 0.015, 0.009], 7), "steel", "metal")
    p.add(disc(0.135, 0.026, (0, -d + 0.022, 2.120), 20), "gold", "metal")
    p.add(disc(0.114, 0.026, (0, -d + 0.015, 2.120), 20), "red", flat=True)
    mask(p, (0, -d - 0.012, 2.125), 0.185, 0.010)
    for s in (1, -1):
        leaf = [(0.0, 0.0), (0.035, 0.022), (0.085, 0.012), (0.035, -0.014)]
        for k in range(5):
            a = -0.7 + 0.42 * k
            p.add(moved(slab(leaf, 0.010), (s * (0.17 + 0.012 * k), -d + 0.022, 2.03 + 0.045 * k), (0, -a if s > 0 else pi + a, 0)), "gold", "metal")
        band = [(s * 0.42, 1.985), (s * 0.62, 1.955), (s * 0.80, 1.975), (s * 0.98, 1.945)]
        p.add(slab([(x, z + 0.026) for x, z in band] + [(x, z - 0.026) for x, z in band[::-1]], 0.012, (0, -d + 0.028, 0)), "red")
    return parts


def _stand(p, wide=0.24, deep=0.16, high=0.035, color="wood_dark"):
    """Hatıranın altındaki küçük kaide ve boş pirinç levhası."""
    p.add(box((wide, deep, high), (0, 0, high / 2), 0.007), color)
    p.add(box((wide * 0.40, 0.006, high * 0.55), (0, -deep / 2 - 0.0015, high / 2), 0.002), "gold", "metal")
    return high


def _panel(p, at, tall):
    """Kitap gibi geriye yatık duran çerçeve: parçaları yerine koyan işlev, arkasında destek ayağı."""
    put = lambda shape: moved(shape, at, (-0.16, 0, 0))
    top = put(([Vector((0, 0.015, tall * 0.66))], []))[0][0]
    p.add(tube([top, (0, 0.110, 0.010)], 0.009, 6), "wood_dark")
    return put


def trophy_cat_castle():
    """Kedinin çanlı tasması, kırmızı minderde."""
    p = Fitted("trophy_cat_castle")
    p.add(ball((0.155, 0.115, 0.048), (0, 0, 0.048), 16, 7), "red", shade=(-0.02, 0.12))
    for s in (1, -1):
        for t in (1, -1):
            x, y = s * 0.128, t * 0.088
            p.add(ball(0.013, (x, y, 0.040), 7, 5), "gold")
            p.add(lathe([(0.004, 0.0), (0.012, -0.030), (0.010, -0.034)], 7, (x * 1.06, y * 1.06, 0.036)), "gold")
    lean = (1.12, 0, 0)  # tasma geriye yatık durur, çanı önde minderin üstünde
    at = (0, 0.020, 0.230)
    p.add(moved(hoop([(0.086, -0.019), (0.098, -0.019), (0.098, 0.019), (0.086, 0.019)], 20), at, lean), "blue")
    for k in range(10):
        a = 2 * pi * (k + 0.5) / 10
        if abs(a - 1.5 * pi) > 0.4:
            p.add(moved(ball(0.0075, (cos(a) * 0.098, sin(a) * 0.098, 0), 6, 4), at, lean), "gold", "metal")
    low = moved(([Vector((0, -0.118, 0))], []), at, lean)[0][0]
    p.add(ball(0.040, low, 14, 9), "gold", "metal")  # çan
    p.add(ring(0.0405, 0.0035, low, 14, tube_sides=5), "gold_dark", "metal")
    p.add(cylinder(0.010, 0.012, (low.x, low.y - 0.040, low.z - 0.012), 8, (HALF, 0, 0)), "black", flat=True)
    p.add(box((0.005, 0.012, 0.030), (low.x, low.y - 0.033, low.z - 0.025), 0.0, (0.5, 0, 0)), "black", flat=True)
    tag = moved(([Vector((0.078, -0.062, 0.0))], []), at, lean)[0][0]  # pati künyesi
    p.add(moved(disc(0.022, 0.005, (0, 0, 0), 12), (tag.x + 0.012, tag.y - 0.012, tag.z - 0.026), (0, 0.15, 0)), "silver", "metal")
    p.add(ring(0.007, 0.0022, (tag.x + 0.009, tag.y - 0.013, tag.z - 0.002), 9, (HALF, 0, 0), 4), "gold_dark", "metal")
    for dx, dz, r in ((0, -0.005, 0.0075), (-0.010, 0.006, 0.0038), (0, 0.010, 0.0038), (0.010, 0.006, 0.0038)):
        p.add(disc(r, 0.003, (tag.x + 0.012 + dx, tag.y - 0.0165, tag.z - 0.026 + dz), 8), "black", flat=True)
    return [p]


def trophy_goose_manor():
    """Kazın ısırıp kopardığı kalpli don, çerçevede."""
    p = Fitted("trophy_goose_manor")
    w, h = 0.17, 0.30
    put = _panel(p, (0, 0.020, 0.004), h)
    p.add(put(box((2 * w, 0.018, h), (0, 0, h / 2 + 0.012), 0.0)), "blue_dark")
    for s in (1, -1):
        p.add(put(box((0.030, 0.034, h + 0.030), (s * w, -0.006, h / 2 + 0.012), 0.007)), "gold", "metal")
        p.add(put(box((2 * w - 0.030, 0.031, 0.030), (0, -0.0055, h / 2 + 0.012 + s * h / 2), 0.007)), "gold", "metal")
    bite = [(0.118 - 0.034 * sin(a) - (0.010 if k % 2 else 0), 0.095 + 0.040 * cos(a)) for k, a in enumerate(pi * i / 7 for i in range(8))]
    boxers = [(-0.120, 0.235), (0.120, 0.235), (0.126, 0.150)] + bite + [(0.132, 0.050), (0.020, 0.050), (0.0, 0.125), (-0.020, 0.050), (-0.132, 0.050)]
    p.add(put(slab(boxers, 0.010, (0, -0.013, 0))), "white", flat=True)
    p.add(put(slab([(-0.121, 0.236), (0.121, 0.236), (0.123, 0.212), (-0.123, 0.212)], 0.010, (0, -0.017, 0))), "red", flat=True)
    heart = suit("heart", 12)[0]
    for x, z, k, turn in ((-0.080, 0.180, 0.017, 0.2), (0.0, 0.178, 0.020, -0.1), (0.074, 0.172, 0.015, 0.3), (-0.092, 0.115, 0.018, -0.2),
                          (-0.050, 0.145, 0.012, 0.0), (-0.078, 0.068, 0.012, 0.3), (0.046, 0.128, 0.015, 0.2), (0.050, 0.070, 0.013, -0.2)):
        p.add(put(moved(slab([(px * k, pz * k) for px, pz in heart], 0.006), (x, -0.0185, z), (0, turn, 0))), "red", flat=True)
    # Suçlunun tüyü
    feather = [(0.128, 0.115), (0.160, 0.150), (0.172, 0.220), (0.166, 0.285), (0.150, 0.330), (0.128, 0.280), (0.110, 0.215), (0.112, 0.155)]
    p.add(put(slab(feather, 0.007, (0, -0.0275, 0))), "white", shade=(0.05, 0.36))
    p.add(put(moved(ribbon([(0.122, 0.060), (0.136, 0.150), (0.140, 0.230), (0.150, 0.320)], 0.005, 0.011), (0, -0.0275, 0))), "gold", flat=True)
    return [p]


def trophy_clock_tower():
    """Kule saatinin akrebiyle yelkovanı, bir dişliye çakılmış."""
    p = Fitted("trophy_clock_tower")
    base = _stand(p, 0.24, 0.15)
    z = 0.205
    p.add(slab([(x, z + y) for x, y in gear_shape(14, 0.125, 0.022)], 0.034, (0, 0.010, 0)), "bronze", "metal")
    p.add(disc(0.098, 0.010, (0, -0.0065, z), 24), "cream", flat=True)
    p.add(ring(0.099, 0.006, (0, -0.0120, z), 24, (HALF, 0, 0), 5), "gold", "metal")
    for k in range(12):
        a = 2 * pi * k / 12
        p.add(moved(box((0.006 if k % 3 else 0.010, 0.004, 0.016 if k % 3 else 0.022), (0, 0, 0.080), 0.0), (0, -0.0175, z), (0, a, 0)), "black", flat=True)
    p.add(box((0.055, 0.050, 0.045), (0, 0.008, base + 0.018), 0.008), "wood_dark")
    for turn, long, wide, y in ((-0.95, 0.150, 0.017, -0.024), (0.55, 0.205, 0.013, -0.031)):  # süslü ibreler
        half = [(0.35, 0.50), (1.35, 0.64), (0.45, 0.76)]
        hand = [(-wide * 0.35, -0.045), (wide * 0.35, -0.045)] + [(wide * a, long * b) for a, b in half] + [(0, long)] + [(-wide * a, long * b) for a, b in half[::-1]]
        p.add(moved(slab(hand, 0.006), (0, y, z), (0, turn, 0)), "blue_dark" if turn < 0 else "red", "metal")
    p.add(ball((0.015, 0.012, 0.015), (0, -0.036, z), 10, 6), "gold", "metal")
    return [p]


def trophy_portrait_house():
    """Şato sahibinin portresi; birisi kalemle bıyık ve gözlük çizmiş."""
    p = Fitted("trophy_portrait_house")
    draw = lambda outline, color, layer: p.add(put(slab(outline, 0.006, (0, -0.010 - 0.0035 * layer, 0))), color, flat=True)
    w, h = 0.125, 0.325
    put = _panel(p, (0, 0.018, 0.022), h)
    p.add(put(box((2 * w, 0.016, h), (0, 0, h / 2), 0.0)), "green_dark", flat=True)
    for s in (1, -1):
        p.add(put(box((0.036, 0.036, h + 0.034), (s * w, -0.004, h / 2), 0.010)), "gold", "metal")
        p.add(put(box((2 * w - 0.036, 0.033, 0.036), (0, -0.0035, h / 2 + s * h / 2), 0.010)), "gold", "metal")
        for t in (1, -1):
            p.add(put(ball(0.023, (s * w, -0.014, h / 2 + t * h / 2), 8, 5)), "gold_dark", "metal")
    circle = lambda x, z, rx, rz, n=14: [(x + cos(2 * pi * k / n) * rx, z + sin(2 * pi * k / n) * rz) for k in range(n)]
    draw([(-0.105, 0.020), (0.105, 0.020), (0.085, 0.085), (0.040, 0.110), (-0.040, 0.110), (-0.085, 0.085)], "red_dark", 0)
    draw([(-0.030, 0.108), (0.030, 0.108), (0.0, 0.050)], "white", 1)
    draw(circle(0, 0.175, 0.062, 0.070), "skin", 1)
    draw([(-0.066, 0.205), (0.066, 0.205), (0.050, 0.262), (0.085, 0.250), (0.040, 0.292), (-0.030, 0.285)], "blue", 2)
    draw([(-0.072, 0.196), (0.072, 0.196), (0.072, 0.214), (-0.072, 0.214)], "white", 3)
    draw(circle(0.0, 0.165, 0.014, 0.016, 10), "pink", 3)
    for s in (1, -1):
        draw(circle(s * 0.024, 0.186, 0.010, 0.009, 10), "white", 2)
        draw(circle(s * 0.024, 0.185, 0.004, 0.005, 8), "black", 3)
        p.add(put(moved(ribbon(circle(s * 0.026, 0.185, 0.020, 0.018, 12), 0.0045, 0.004, True), (0, -0.024, 0))), "black", flat=True)
        p.add(put(moved(ribbon([(0, 0.146), (s * 0.024, 0.138), (s * 0.048, 0.146), (s * 0.062, 0.168), (s * 0.050, 0.174)], 0.0065, 0.004), (0, -0.024, 0))), "black", flat=True)
        p.add(put(moved(ribbon([(s * 0.046, 0.188), (s * 0.062, 0.194)], 0.0045, 0.004), (0, -0.024, 0))), "black", flat=True)
    p.add(put(moved(ribbon([(-0.006, 0.187), (0.006, 0.187)], 0.0045, 0.004), (0, -0.024, 0))), "black", flat=True)
    p.add(put(moved(ribbon([(-0.014, 0.112), (0.0, 0.092), (0.014, 0.112)], 0.0065, 0.004), (0, -0.024, 0))), "black", flat=True)
    return [p]


def trophy_opera_castle():
    """Altın nota: operanın ödülü."""
    p = Fitted("trophy_opera_castle")
    p.add(cylinder(0.100, 0.030, (0, 0, 0), 18, bevel=0.006), "black", "gem")
    p.add(cylinder(0.078, 0.045, (0, 0, 0.029), 18, bevel=0.008), "charcoal", "gem")
    p.add(box((0.075, 0.006, 0.024), (0, -0.0765, 0.050), 0.002), "gold", "metal")
    m = "metal"
    for x, z in ((-0.066, 0.122), (0.080, 0.146)):
        p.add(ball((0.042, 0.026, 0.031), (x, 0, z), 13, 8, (0, -0.42, 0)), "gold", m)
    for x, low, high in ((-0.030, 0.128, 0.305), (0.116, 0.152, 0.350)):
        p.add(cylinder(0.0095, high - low, (x, 0, low), 8), "gold", m)
    for k, drop in enumerate((0.0, 0.040)):  # iki kirişi bağlayan çizgiler
        p.add(slab([(-0.0395, 0.322 - drop), (0.1255, 0.372 - drop), (0.1255, 0.346 - drop), (-0.0395, 0.296 - drop)], 0.019), "gold" if k == 0 else "gold_dark", m)
    p.add(tube([(-0.066, 0, 0.098), (-0.066, 0, 0.070)], [0.012, 0.018], 8), "gold", m)
    for s, a in ((1, 0.5), (-1, -0.4)):  # ipek kurdele
        p.add(moved(slab([(0, 0), (s * 0.050, 0.020), (s * 0.055, -0.016), (0, -0.006)], 0.007), (-0.030, -0.014, 0.190), (0, a * 0.4, 0)), "red")
        p.add(moved(slab([(-0.004, 0), (0.008, 0), (s * 0.030 + 0.008, -0.062), (s * 0.030 - 0.006, -0.054)], 0.006), (-0.032, -0.013, 0.190)), "red_dark")
    p.add(ball(0.010, (-0.030, -0.018, 0.188), 8, 5), "red")
    return [p]


def trophy_pirate_fort():
    """Şişedeki gemi."""
    p = Fitted("trophy_pirate_fort")
    for s in (1, -1):  # beşik
        p.add(slab([(-0.075, 0.0), (0.075, 0.0), (0.070, 0.050), (0.045, 0.038), (0.0, 0.026), (-0.045, 0.038), (-0.070, 0.050)], 0.018, (s * 0.085 - 0.015, 0, 0), (0, 0, HALF)), "wood_dark")
    for t in (1, -1):
        p.add(box((0.190, 0.016, 0.016), (-0.015, t * 0.056, 0.012), 0.003), "wood_dark")
    side = (0, HALF, 0)
    z = 0.108
    p.add(moved(lathe([(0, -0.170), (0.070, -0.165), (0.084, -0.140), (0.084, 0.055), (0.070, 0.095), (0.034, 0.125), (0.030, 0.165), (0.036, 0.170), (0.036, 0.182), (0.026, 0.182)], 18), (-0.005, 0, z), side), "glass", "clear")
    p.add(moved(cylinder(0.026, 0.040, (0, 0, 0.158), 10, top=0.029), (-0.005, 0, z), side), "bronze")
    sea = [(-0.160 + 0.022 * k, z - 0.028 + 0.006 * (k % 2)) for k in range(11)]
    p.add(slab(sea + [(0.052, z - 0.062), (0.0, z - 0.075), (-0.120, z - 0.075), (-0.155, z - 0.060)], 0.090), "blue", shade=(0.02, 0.10))
    hull = [[Vector((x, -w, h0)), Vector((x, w, h0)), Vector((x, w * 1.3, h1)), Vector((x, -w * 1.3, h1))]
            for x, w, h0, h1 in ((-0.115, 0.016, z - 0.010, z + 0.024), (-0.080, 0.021, z - 0.026, z + 0.012), (-0.020, 0.021, z - 0.028, z + 0.008), (0.020, 0.012, z - 0.020, z + 0.014), (0.040, 0.002, z - 0.002, z + 0.022))]
    p.add(loft(hull), "wood_dark", shade=(0.05, 0.16))
    p.add(box((0.040, 0.040, 0.010), (-0.098, 0, z + 0.026), 0.002), "wood_light")
    for x, high, wide in ((-0.066, 0.064, 0.030), (-0.014, 0.068, 0.033)):
        p.add(cylinder(0.0025, high, (x, 0, z + 0.002), 5), "wood_light")
        for k in range(2):
            top = z + high - 0.004 - 0.029 * k
            a, b = wide * (0.72 + 0.28 * k), wide * (0.80 + 0.28 * k)
            p.add(moved(slab([(-a, 0), (a, 0), (b, -0.024), (0, -0.020), (-b, -0.024)], 0.003), (x + 0.005, 0, top), (0, 0, HALF)), "white")
    p.add(slab([(0, 0), (0.024, -0.005), (0, -0.012)], 0.002, (-0.066, 0, z + 0.071)), "black")
    return [p]


def trophy_ice_castle():
    """Kar küresi: içinde buz şatosu ve kardan adam."""
    p = Fitted("trophy_ice_castle")
    p.add(lathe([(0.118, 0), (0.120, 0.020), (0.104, 0.036), (0.108, 0.058), (0.098, 0.074), (0, 0.074)], 20), "blue_dark")
    p.add(ring(0.106, 0.007, (0, 0, 0.034), 20, tube_sides=5), "silver", "metal")
    p.add(box((0.085, 0.007, 0.026), (0, -0.1105, 0.047), 0.002), "silver", "metal")
    z = 0.180
    p.add(ball(0.125, (0, 0, z), 20, 12), "glass", "clear")
    p.add(lathe([(0.0, 0.080), (0.080, 0.082), (0.098, 0.115), (0.070, 0.126), (0, 0.133)], 16), "white")
    for x, y, r, high, roof in ((0.028, 0.030, 0.026, 0.080, 0.045), (-0.012, 0.045, 0.018, 0.105, 0.040), (0.062, 0.018, 0.015, 0.050, 0.030)):
        p.add(cylinder(r, high, (x, y, 0.122), 10, top=r * 0.90), "glass", "gem")
        p.add(lathe([(r * 1.25, 0), (0, roof)], 10, (x, y, 0.120 + high)), "blue", "gem")
    p.add(box((0.016, 0.006, 0.026), (0.028, 0.005, 0.141), 0.002), "blue_dark", flat=True)
    x, y = -0.048, -0.034
    p.add(ball(0.023, (x, y, 0.140), 11, 7), "white")
    p.add(ball(0.016, (x, y, 0.169), 10, 6), "white")
    p.add(lathe([(0.0035, 0), (0, 0.016)], 5, (x, y - 0.014, 0.169), (HALF, 0, 0)), "orange")
    p.add(cylinder(0.018, 0.003, (x, y, 0.181), 10), "black")
    p.add(cylinder(0.011, 0.014, (x, y, 0.183), 9), "black")
    p.add(ring(0.0165, 0.004, (x, y, 0.156), 10, tube_sides=5), "red")
    for s in (1, -1):
        p.add(ball(0.0024, (x + s * 0.006, y - 0.0150, 0.173), 5, 4), "black", flat=True)
    rng = random.Random(9)
    for _ in range(22):
        a, b, r = rng.uniform(0, 2 * pi), rng.uniform(-0.25, 1.3), rng.uniform(0.070, 0.112)
        p.add(ball(0.0034, (cos(a) * cos(b) * r, sin(a) * cos(b) * r, z + sin(b) * r), 5, 3), "white", flat=True)
    return [p]


def trophy_toy_castle():
    """Askerlerin kurma anahtarı, oyuncak davulun üstünde."""
    p = Fitted("trophy_toy_castle")
    for z in (0.0, 0.083):
        p.add(cylinder(0.098, 0.017, (0, 0, z), 20, bevel=0.004), "red")
    p.add(cylinder(0.090, 0.075, (0, 0, 0.013), 20), "white")
    for k in range(10):  # davulun ipleri
        a, b = 2 * pi * k / 10, 2 * pi * (k + 0.5) / 10
        for c, e in ((a, b), (b, a + 2 * pi / 10)):
            low, high = (0.018, 0.083) if c == a else (0.083, 0.018)
            p.add(tube([(cos(c) * 0.0925, sin(c) * 0.0925, low), (cos(e) * 0.0925, sin(e) * 0.0925, high)], 0.0028, 4), "gold")
    m = "metal"
    p.add(cylinder(0.030, 0.022, (0, 0, 0.099), 12, bevel=0.005), "gold_dark", m)
    p.add(cylinder(0.0155, 0.110, (0, 0, 0.115), 10), "gold", m)
    p.add(ring(0.018, 0.006, (0, 0, 0.198), 11, tube_sides=6), "gold_dark", m)
    p.add(ball((0.032, 0.017, 0.030), (0, 0, 0.226), 11, 7), "gold", m)
    for s in (1, -1):  # kelebek kanatlar
        p.add(moved(ring(0.050, 0.0135, (0, 0, 0), 18, (HALF, 0, 0), 7, (1.0, 1.18)), (s * 0.072, 0, 0.255), (0, s * 0.42, 0)), "gold", m)
    return [p]


def trophy_alchemist_castle():
    """Kaynayan iksir balonu, üç ayaklı demirin üstünde."""
    p = Fitted("trophy_alchemist_castle")
    m = "metal"
    for k in range(3):
        a = 2 * pi * (k + 0.25) / 3
        p.add(tube([(cos(a) * 0.070, sin(a) * 0.070, 0.092), (cos(a) * 0.092, sin(a) * 0.092, 0.050), (cos(a) * 0.098, sin(a) * 0.098, 0.012), (cos(a) * 0.122, sin(a) * 0.122, 0.008)], 0.0075, 6), "iron", m)
    p.add(ring(0.074, 0.0085, (0, 0, 0.092), 18, tube_sides=6), "iron", m)
    p.add(cylinder(0.034, 0.012, (0, 0, 0.0), 12, bevel=0.003), "gold_dark", m)  # ispirto ocağı
    p.add(cylinder(0.026, 0.020, (0, 0, 0.011), 12), "gold", m)
    p.add(lathe([(0, 0.028), (0.011, 0.040), (0, 0.068)], 8), "orange", "glow", flat=True)
    z = 0.168
    p.add(lathe([(0, z - 0.084), (0.050, z - 0.068), (0.080, z - 0.026), (0.0835, z + 0.004), (0, z + 0.004)], 18), "green", "glow", shade=(z - 0.10, z + 0.06))
    bulb = [(0, -0.090), (0.053, -0.073), (0.086, -0.028), (0.088, 0.016), (0.062, 0.064), (0.026, 0.086), (0.024, 0.140), (0.031, 0.146), (0.031, 0.154), (0.022, 0.154)]
    p.add(lathe(bulb, 18, (0, 0, z)), "glass", "clear")
    p.add(cylinder(0.021, 0.034, (0, 0, z + 0.140), 10, top=0.026), "bronze")
    rng = random.Random(5)
    for _ in range(11):  # kabarcıklar
        a, r, up = rng.uniform(0, 2 * pi), rng.uniform(0.0, 0.055), rng.uniform(0.006, 0.050)
        size = rng.uniform(0.005, 0.011)
        p.add(ball(size, (cos(a) * r, sin(a) * r, z + up), 7, 5), "yellow" if size > 0.008 else "green", "glow", flat=True)
    # Boynundaki kurukafalı künye
    p.add(ring(0.0265, 0.003, (0, 0, z + 0.098), 12, tube_sides=4), "leather")
    p.add(moved(slab([(-0.024, -0.020), (0.024, -0.020), (0.024, 0.016), (0.010, 0.026), (-0.010, 0.026), (-0.024, 0.016)], 0.004), (0.004, -0.070, z + 0.052), (-0.85, 0.10, 0)), "cream", flat=True)
    on_tag = lambda shape, color: p.add(moved(shape, (0.004, -0.070, z + 0.052), (-0.85, 0.10, 0)), color, flat=True)
    skull = [(-0.0075, -0.0160), (0.0075, -0.0160), (0.0080, -0.0070), (0.0145, -0.0010), (0.0150, 0.0090), (0.0085, 0.0170), (-0.0085, 0.0170), (-0.0150, 0.0090), (-0.0145, -0.0010), (-0.0080, -0.0070)]
    on_tag(slab(skull, 0.004, (0, -0.0030, 0)), "black")
    for s in (1, -1):
        on_tag(disc(0.0042, 0.004, (s * 0.0062, -0.0062, 0.0050), 8), "cream")
        on_tag(box((0.0014, 0.004, 0.0060), (s * 0.0026, -0.0062, -0.0130), 0.0), "cream")
    on_tag(slab([(-0.0020, -0.0050), (0.0020, -0.0050), (0, -0.0010)], 0.004, (0, -0.0062, 0)), "cream")
    return [p]


def trophy_dragon_castle():
    """Çatlamış ejderha yumurtası; içeriden biri bakıyor."""
    p = Fitted("trophy_dragon_castle")
    rng = random.Random(2)
    p.add(lathe([(0.150, 0), (0.138, 0.022), (0.085, 0.046), (0, 0.052)], 16, squash=(1, 0.78)), "gold", "metal")
    for _ in range(26):  # altın yuva
        a, r = rng.uniform(0, 2 * pi), rng.uniform(0.085, 0.140)
        at, tilt = (cos(a) * r, sin(a) * r * 0.78, 0.045 - 0.26 * max(0, r - 0.085)), (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0)
        p.add(moved(cylinder(0.020, 0.005, (0, 0, 0), 9), at, tilt), "gold" if rng.random() < 0.6 else "gold_dark", "metal")
    base, tall, wide, n = 0.035, 0.275, 0.106, 18
    lid = ((0, 0.012, base + 0.046), (0.24, 0, 0))  # yukarı itilmiş kapak, önü daha açık

    def radius(t):
        return wide * sin(pi * t ** 0.82) ** 0.72 if 0 < t < 1 else 0.0

    # Alt kabuk ve kapak: kenarları zikzak
    for (at, tilt), low, high in ((((0, 0, base), (0, 0, 0)), 0.0, None), (lid, None, 1.0)):
        rows = [[] for _ in range(8)]
        for k in range(n):
            a, edge = 2 * pi * k / n, 0.60 + (0.045 if k % 2 else -0.045)
            first, last = edge if low is None else low, edge if high is None else high
            for i, row in enumerate(rows):
                t = first + (last - first) * i / 7
                row.append(Vector((cos(a) * radius(t), sin(a) * radius(t), t * tall)))
        p.add(moved(_shell(rows, 0.92), at, tilt), "red", "gem", shade=(-0.05, 0.36))
    for row, (t, count) in enumerate(((0.16, 11), (0.30, 11), (0.44, 11), (0.78, 9), (0.91, 5))):  # pullar
        at, tilt = ((0, 0, base), (0, 0, 0)) if t < 0.6 else lid
        wider = 1.15 if t < 0.6 else 0.8
        lean = (radius(t + 0.03) - radius(t - 0.03)) / (0.06 * tall) * 0.9
        scale = [(-0.020, 0.006), (0, 0.020), (0.020, 0.006), (0.012, -0.018), (0, -0.026), (-0.012, -0.018)]
        for k in range(count):
            one = moved(slab([(x * wider, z) for x, z in scale], 0.008), (0, -radius(t) - 0.001, t * tall), (lean, 0, 0))
            one = moved(one, (0, 0, 0), (0, 0, 2 * pi * (k + 0.5 * (row % 2)) / count))
            p.add(moved(one, at, tilt), "red_dark" if (row + k) % 2 else "orange_dark")
    p.add(ball((0.084, 0.084, 0.066), (0, 0.0, base + 0.180), 14, 8), "black", flat=True)
    for s in (1, -1):  # içeriden bakan gözler
        p.add(ball((0.019, 0.012, 0.022), (s * 0.030, -0.076, base + 0.192), 11, 7), "yellow", "glow", flat=True)
        p.add(ball((0.0048, 0.005, 0.016), (s * 0.027, -0.0870, base + 0.192), 7, 5), "black", flat=True)
    return [p]


def _shell(rows, thin):
    """Kesit sıralarından kalınlığı olan açık kabuk; thin: iç yüzün dışa oranı."""
    n, m = len(rows[0]), len(rows)
    inner = [[Vector((v.x * thin, v.y * thin, v.z)) for v in line] for line in rows]
    verts = [v for line in rows for v in line] + [v for line in inner for v in line]
    at = lambda side, i, k: side * n * m + i * n + k % n
    faces = []
    for i in range(m - 1):
        for k in range(n):
            faces.append([at(0, i, k), at(0, i, k + 1), at(0, i + 1, k + 1), at(0, i + 1, k)])
            faces.append([at(1, i, k), at(1, i + 1, k), at(1, i + 1, k + 1), at(1, i, k + 1)])
    for i in (0, m - 1):
        for k in range(n):
            faces.append([at(0, i, k), at(1, i, k), at(1, i, k + 1), at(0, i, k + 1)])
    return verts, faces


CATALOG = {"hideout": {name: fitted(make) for name, make in {
    "trophy_wall": trophy_wall, **{make.__name__: make for make in (
        trophy_cat_castle, trophy_goose_manor, trophy_clock_tower, trophy_portrait_house, trophy_opera_castle,
        trophy_pirate_fort, trophy_ice_castle, trophy_toy_castle, trophy_alchemist_castle, trophy_dragon_castle)},
}.items()}}
