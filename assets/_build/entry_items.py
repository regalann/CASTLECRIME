"""Bazı şatoların kapısını açan özel eşyalar (docs/us.md, bölüm 4). Adları core/hideout_catalog.gd içindekilerdir.

Hep en yüksekte dururlar ve aşağıdan tanınmaları gerekir: resimleri dik durur, kenarları kalın, renkleri parlaktır.
"""
from math import cos, pi, sin

from castle_kit import HALF, disc
from hideout import ribbon, smooth_path
from shapes import Part, Vector, ball, box, cylinder, lathe, loft, moved, ring, slab, tube


def _circle(x, z, rx, rz=None, n=16):
    return [(x + cos(2 * pi * k / n) * rx, z + sin(2 * pi * k / n) * (rz or rx)) for k in range(n)]


def invitation():
    """Portreler Köşkü'nün mühürlü davetiyesi: altın ayağın üstünde dik duran zarf."""
    p = Part("invitation")
    m = "metal"
    w, h, low, y = 0.225, 0.155, 0.115, 0.0  # zarfın yarı eni, yarı boyu, alt kenarı
    mid = low + h
    front = lambda shape, layer: moved(shape, (0, y - 0.016 - 0.0035 * layer, 0))
    # Ayak: üç bacak ve zarfı tutan iki pençe
    for s in (1, -1):
        p.add(tube([(s * 0.120, 0.012, low + 0.040), (s * 0.135, 0.0, low - 0.012), (s * 0.150, -0.055, 0.030), (s * 0.165, -0.085, 0.009)], [0.007, 0.009, 0.010, 0.009], 6), "gold", m)
        p.add(ball(0.014, (s * 0.166, -0.088, 0.014), 8, 5), "gold_dark", m)
        p.add(tube([(s * 0.128, 0.020, low - 0.010), (s * 0.128, -0.036, low - 0.011), (s * 0.128, -0.041, low + 0.022)], [0.009, 0.009, 0.006], 6), "gold", m)
    p.add(tube([(0, 0.022, mid), (0, 0.040, low), (0, 0.095, 0.009)], [0.007, 0.010, 0.009], 6), "gold", m)
    p.add(ball(0.014, (0, 0.098, 0.014), 8, 5), "gold_dark", m)
    p.add(tube([(-0.135, 0.004, low - 0.012), (0, 0.024, low - 0.018), (0.135, 0.004, low - 0.012)], 0.0085, 6), "gold", m)
    # Zarf: altın kenarlı, arkası dönük, kapağı mühürlü
    p.add(box((2 * w, 0.026, 2 * h), (0, y, mid), 0.004), "cream", shade=(0.0, 0.5))
    for s in (1, -1):
        p.add(box((0.012, 0.032, 2 * h + 0.008), (s * w, y, mid), 0.003), "gold", m)
        p.add(box((2 * w, 0.032, 0.012), (0, y, mid + s * h), 0.003), "gold", m)
    fold = [(-w + 0.010, low + 0.012), (0, mid + 0.020), (w - 0.010, low + 0.012)]
    p.add(front(ribbon(fold, 0.007, 0.006), 0), "gold_dark", flat=True)
    flap = [(-w + 0.004, low + 2 * h - 0.004), (w - 0.004, low + 2 * h - 0.004), (0.026, mid - 0.030), (-0.026, mid - 0.030)]
    p.add(front(slab(flap, 0.008), 1), "white", shade=(0.0, 0.46))
    p.add(front(ribbon([flap[0], flap[3], flap[2], flap[1]], 0.010, 0.006), 2.4), "gold", m)
    # Mühür: üstünde taç, altında kurdele
    x, z = 0.0, mid - 0.012
    for s in (1, -1):
        tail = [(0, 0), (s * 0.036, -0.010), (s * 0.080, -0.135), (s * 0.052, -0.124), (s * 0.034, -0.146)]
        p.add(front(slab([(x + a, z + b) for a, b in (tail if s > 0 else tail[::-1])], 0.007), 3.2 + (s > 0) * 1.2), "red_dark" if s > 0 else "red", shade=(0.05, 0.30))
    wax = [(x + cos(a) * r, z + sin(a) * r) for a, r in ((2 * pi * k / 18, 0.070 + 0.0055 * sin(2.6 * k)) for k in range(18))]
    p.add(front(slab(wax, 0.014), 6.5), "red", "gem", shade=(z - 0.12, z + 0.08))
    p.add(moved(ring(0.054, 0.006, (0, 0, 0), 20, tube_sides=5), (x, y - 0.0455, z), (HALF, 0, 0)), "red", "gem", shade=(z - 0.10, z + 0.06))
    crown = [(-0.034, -0.024), (0.034, -0.024), (0.040, 0.024), (0.020, 0.002), (0.0, 0.034), (-0.020, 0.002), (-0.040, 0.024)]
    p.add(front(slab([(x + a, z + b) for a, b in crown], 0.010), 8.6), "gold", m)
    for a, b in ((-0.040, 0.027), (0.0, 0.038), (0.040, 0.027)):
        p.add(ball(0.0075, (x + a, y - 0.047, z + b), 7, 5), "gold", m)
    return [p]


def pirate_map():
    """İki rulosunun üstünde dik duran korsan haritası."""
    p = Part("pirate_map")
    y, half = 0.010, 0.175
    paper = lambda outline, color, layer: p.add(slab(outline, 0.006, (0, y - 0.0035 * layer, 0)), color, flat=True)
    for s in (1, -1):  # rulolar
        x = s * 0.198
        p.add(cylinder(0.034, 0.342, (x, y, 0.040), 12), "cream", shade=(-0.10, 0.45))
        for z, up in ((0.036, 0), (0.386, pi)):
            p.add(cylinder(0.041, 0.018, (x, y, z), 12, (up, 0, 0), bevel=0.004), "wood_dark")
            p.add(moved(lathe([(0.016, 0.0), (0.016, 0.012), (0.026, 0.020), (0.018, 0.034), (0, 0.036)], 10), (x, y, z), (pi - up, 0, 0)), "gold", "metal")
    edge = [(-half, 0.060), (-half, 0.362)] + [(-half + 0.35 * t, 0.362 + d) for t, d in ((0.12, -0.006), (0.27, 0.004), (0.30, -0.020), (0.35, -0.002), (0.55, 0.006), (0.70, -0.004), (0.86, 0.003))]
    edge += [(half, 0.362), (half, 0.060)] + [(half - 0.35 * t, 0.060 + d) for t, d in ((0.15, 0.005), (0.30, -0.004), (0.48, 0.004), (0.52, 0.024), (0.58, 0.002), (0.80, -0.005))]
    paper(edge, "leather", 0)
    inner = [(x * 0.985, 0.211 + (z - 0.211) * 0.955) for x, z in edge]
    paper(inner, "cream", 1)
    # Ada: çerçevesi koyu, içi yeşil, kıyısı sarı
    coast = [(-0.128, 0.128), (-0.070, 0.098), (0.004, 0.102), (0.070, 0.088), (0.128, 0.118), (0.140, 0.168), (0.108, 0.212), (0.050, 0.222), (0.020, 0.252), (-0.040, 0.262), (-0.092, 0.232), (-0.118, 0.186)]
    round_ = smooth_path(coast + coast[:1], 4)[:-1]
    grow = lambda k: [(0.006 + (x - 0.006) * k, 0.172 + (z - 0.172) * k) for x, z in round_]
    paper(grow(1.0), "wood_dark", 2)
    paper(grow(0.955), "yellow", 3)
    paper(grow(0.86), "green", 4)
    # Kesik kırmızı yol ve çarpı
    route = smooth_path([(-0.092, 0.142), (-0.052, 0.128), (-0.018, 0.158), (-0.030, 0.204), (0.012, 0.214), (0.040, 0.180), (0.070, 0.160)], 10)
    for k in range(1, len(route) - 5, 7):
        p.add(moved(ribbon(route[k:k + 5], 0.011, 0.006), (0, y - 0.0035 * 5, 0)), "red", flat=True)
    for turn, layer in ((0.78, 5.4), (-0.78, 6.4)):
        p.add(moved(slab([(-0.036, -0.0085), (0.036, -0.0085), (0.036, 0.0085), (-0.036, 0.0085)], 0.007), (0.092, y - 0.0035 * layer, 0.146), (0, turn, 0)), "red", flat=True)
    # Palmiye
    p.add(moved(ribbon([(-0.076, 0.176), (-0.072, 0.198), (-0.060, 0.220)], 0.009, 0.006), (0, y - 0.0035 * 5, 0)), "wood", flat=True)
    for k, a in enumerate((0.15, 0.95, 1.75, 2.6, 3.4)):
        leaf = [(0, 0), (cos(a) * 0.020 - sin(a) * 0.006, sin(a) * 0.020 + cos(a) * 0.006), (cos(a) * 0.036, sin(a) * 0.036 - 0.007), (cos(a) * 0.018 + sin(a) * 0.005, sin(a) * 0.018 - cos(a) * 0.005)]
        paper([(-0.060 + a_, 0.221 + b_) for a_, b_ in leaf], "green_dark", 5.2 + 0.9 * (k % 2))
    # Kurukafa ve çapraz kemikler
    x, z = -0.108, 0.310
    for turn in (0.62, -0.62):
        p.add(moved(slab([(-0.050, -0.0060), (0.050, -0.0060), (0.050, 0.0060), (-0.050, 0.0060)], 0.006), (x, y - 0.0035 * (2.2 if turn > 0 else 3.2), z - 0.006), (0, turn, 0)), "black", flat=True)
        for s in (1, -1):
            for t in (1, -1):
                px, pz = s * 0.050, t * 0.0065
                p.add(disc(0.0085, 0.006, (x + px * cos(turn) + pz * sin(turn), y - 0.0035 * (2.2 if turn > 0 else 3.2) + 0.003, z - 0.006 - px * sin(turn) + pz * cos(turn)), 7), "black", flat=True)
    skull = [(-0.014, -0.032), (0.014, -0.032), (0.016, -0.014), (0.028, -0.002), (0.029, 0.018), (0.016, 0.033), (-0.016, 0.033), (-0.029, 0.018), (-0.028, -0.002), (-0.016, -0.014)]
    paper([(x + a, z + b) for a, b in skull], "black", 4.2)
    for s in (1, -1):
        paper(_circle(x + s * 0.012, z + 0.008, 0.0085, n=9), "white", 5.2)
    paper([(x - 0.004, z - 0.010), (x + 0.004, z - 0.010), (x, z - 0.001)], "white", 5.2)
    # Pusula gülü
    x, z = 0.118, 0.300
    paper(_circle(x, z, 0.034, n=18), "wood_dark", 2)
    paper(_circle(x, z, 0.027, n=18), "cream", 3)
    for k in range(4):
        a, long = HALF * k, 0.042
        c, s = cos(a), sin(a)
        paper([(x + s * 0.010, z - c * 0.010), (x + c * long, z + s * long), (x - s * 0.010, z + c * 0.010)], "red" if k == 1 else "blue_dark", 4 + 0.9 * (k % 2))
    # Dalgalar
    for x, z in ((0.020, 0.316), (-0.128, 0.084), (0.120, 0.078), (0.044, 0.284)):
        wave = [(x - 0.022, z), (x - 0.011, z + 0.007), (x, z), (x + 0.011, z + 0.007), (x + 0.022, z)]
        p.add(moved(ribbon(wave, 0.0055, 0.006), (0, y - 0.0035 * 2, 0)), "blue", flat=True)
    # Sol ruloda kırmızı kurdele
    p.add(ring(0.036, 0.007, (-0.198, y, 0.215), 12, tube_sides=5), "red")
    p.add(ball((0.012, 0.010, 0.012), (-0.198, y - 0.040, 0.215), 8, 5), "red_dark")
    for s in (1, -1):
        p.add(slab([(-0.198, 0.214), (-0.198 + s * 0.012, 0.150), (-0.198 + s * 0.003, 0.156), (-0.198 - s * 0.004, 0.150)][::s], 0.006, (0, y - 0.041 - 0.004 * (s > 0), 0)), "red")
    return [p]


# --- Ejderha anahtarı: PITCH arayla yan yana konunca tek anahtar olur ---

PITCH = 0.36                     # iki parçanın ortasının arası
AXIS, SHAFT = 0.140, 0.032       # sapın yerden yüksekliği ve yarıçapı
JAG = (0.9, -0.5, 0.6, -1.0, 0.4, -0.3, 1.0, -0.8, 0.2, -0.6)
BITE = 0.018                     # kırığın dişleri
EDGE = PITCH / 2 + BITE + 0.0035  # her parça ortasından iki yana bu kadar uzanır


def _shaft(p, x0, x1, r0=SHAFT, r1=SHAFT, color="gold"):
    """Yatay sap. x0 ya da x1 parçanın kenarıysa (±PITCH/2) orası kırıktır; kırıklar birbirine tam oturur."""
    n = len(JAG)

    def end(x, r, push=0.0):
        broken = abs(abs(x) - PITCH / 2) < 1e-6
        return [Vector((x + push + (JAG[k] * BITE if broken else 0), cos(2 * pi * k / n) * r, AXIS + sin(2 * pi * k / n) * r)) for k in range(n)]

    p.add(loft([end(x0, r0), end(x1, r1)]), color, "metal", shade=(AXIS - 0.06, AXIS + 0.04))
    for x, r, s in ((x0, r0, -1), (x1, r1, 1)):
        if abs(abs(x) - PITCH / 2) < 1e-6:  # kırığın içi hâlâ sıcak
            p.add(loft([end(x, r * 0.78, -s * 0.012), end(x, r * 0.78, s * 0.0035)]), "orange", "glow", flat=True)


def _collar(p, x, r, wide=0.020, color="gold_dark"):
    p.add(moved(lathe([(r * 0.86, 0), (r, wide * 0.25), (r, wide * 0.75), (r * 0.86, wide)], 14), (x - wide / 2, 0, AXIS), (0, HALF, 0)), color, "metal", shade=(AXIS - 0.08, AXIS + 0.06))


def dragon_key_1():
    """Anahtarın halkası: sırtı dikenli ejderha, başı yukarıda."""
    p = Part("dragon_key_1")
    m = "metal"
    cx, big, thick = 0.170 - EDGE, 0.108, 0.032
    p.add(ring(big, thick, (cx, 0, AXIS), 24, (HALF, 0, 0), 9), "gold", m, shade=(-0.05, 0.28))
    for k in range(13):  # halkanın pulları
        a = pi * (0.10 + 0.15 * k)
        if 0.55 < a / pi < 0.95:
            continue
        for s in (1, -1):
            p.add(moved(slab([(-0.014, 0), (0, 0.016), (0.014, 0), (0, -0.020)], 0.007), (cx + cos(a) * big, s * (thick - 0.002), AXIS + sin(a) * big), (0, -a, 0)), "red" if k % 2 else "red_dark", "gem")
    for k in range(7):  # dışa bakan dikenler
        a = pi * (0.98 + 0.075 * k)
        size = 0.034 - 0.0026 * k
        base = big + thick - 0.004
        if AXIS + sin(a) * (base + size) > 0.004:
            _thorn(p, cx, a, base, size)
    _shaft(p, 0.090, PITCH / 2)
    _collar(p, 0.114, 0.050, 0.026)
    _collar(p, 0.138, 0.042, 0.016, "red")
    # Baş: sola bakar, ağzı açık
    hx, hz = -0.056, 0.312
    p.add(tube([(cx + 0.082, 0, AXIS + 0.082), (cx + 0.052, 0, AXIS + 0.135), (hx + 0.008, 0, hz + 0.004)], [0.030, 0.036, 0.034], 9), "gold", m, shade=(0.10, 0.36))
    wide = lambda x, w, low, high, soft=0.55: [Vector((x, w * a, hz + (low + high) / 2 + (high - low) / 2 * b)) for a, b in ((-1, -soft), (-soft, -1), (soft, -1), (1, -soft), (1, soft), (soft, 1), (-soft, 1), (-1, soft))]
    skull = ((0.044, 0.026, -0.022, 0.030), (0.010, 0.040, -0.028, 0.044), (-0.030, 0.034, -0.010, 0.036),
             (-0.074, 0.025, -0.002, 0.022), (-0.112, 0.021, 0.000, 0.020), (-0.122, 0.014, 0.003, 0.013))
    jaw = ((0.012, 0.030, -0.040, -0.014), (-0.040, 0.026, -0.047, -0.030), (-0.084, 0.018, -0.058, -0.044), (-0.098, 0.010, -0.058, -0.049))
    p.add(loft([wide(hx + x, *rest) for x, *rest in skull]), "gold", m, shade=(0.24, 0.37))
    p.add(loft([wide(hx + x, *rest) for x, *rest in jaw]), "gold_dark", m, shade=(0.22, 0.36))
    p.add(loft([wide(hx + 0.004, 0.022, -0.030, 0.0), wide(hx - 0.050, 0.018, -0.034, -0.004)]), "red_dark", flat=True)
    p.add(tube([(hx - 0.030, 0, hz - 0.024), (hx - 0.080, 0, hz - 0.034), (hx - 0.112, 0, hz - 0.024)], [0.010, 0.008, 0.002], 6), "red")  # dil
    for s in (1, -1):
        for x, top, size in ((-0.106, 0.004, 0.020), (-0.078, 0.002, 0.014), (-0.052, -0.004, 0.012)):
            p.add(lathe([(0.0055, 0), (0, size)], 5, (hx + x, s * 0.017, hz + top), (pi, 0, 0)), "white")
        for x, low, size in ((-0.086, -0.050, 0.016), (-0.060, -0.040, 0.012)):
            p.add(lathe([(0.005, 0), (0, size)], 5, (hx + x, s * 0.014, hz + low)), "white")
        p.add(ball((0.016, 0.008, 0.014), (hx - 0.020, s * 0.034, hz + 0.020), 10, 6), "yellow", "glow", flat=True)
        p.add(ball((0.0045, 0.004, 0.012), (hx - 0.022, s * 0.0405, hz + 0.020), 7, 5), "black", flat=True)
        p.add(tube([(hx + 0.006, s * 0.034, hz + 0.040), (hx - 0.022, s * 0.038, hz + 0.038), (hx - 0.046, s * 0.030, hz + 0.028)], [0.007, 0.010, 0.005], 6), "red", "gem")  # kaş
        p.add(ball((0.007, 0.006, 0.006), (hx - 0.106, s * 0.013, hz + 0.021), 7, 4), "gold_dark", m)
        p.add(tube([(hx + 0.016, s * 0.022, hz + 0.036), (hx + 0.052, s * 0.030, hz + 0.066), (hx + 0.090, s * 0.036, hz + 0.090), (hx + 0.120, s * 0.036, hz + 0.128)], [0.014, 0.012, 0.009, 0.002], 7), "white")  # boynuz
        fin = [(0, 0), (0.030, 0.030), (0.056, 0.026), (0.044, 0.006), (0.058, -0.014), (0.034, -0.016), (0.026, -0.036), (0.006, -0.020)]
        p.add(moved(slab(fin, 0.006), (hx + 0.022, s * 0.040, hz + 0.004), (0, 0, s * 0.45)), "red", "gem")
    return [p]


def _thorn(p, cx, a, base, size):
    """Halkadan dışarı bakan diken."""
    c, s = cos(a), sin(a)
    root = [Vector((cx + c * base - s * w, y, AXIS + s * base + c * w)) for w, y in ((-0.013, -0.010), (0.013, -0.010), (0.013, 0.010), (-0.013, 0.010))]
    p.add(loft([root, [Vector((cx + c * (base + size) + s * 0.010, 0, AXIS + s * (base + size) - c * 0.010))]]), "red", "gem")


def dragon_key_2():
    """Anahtarın sapı: kanatları açık, dört pençesinin üstünde duran gövde."""
    p = Part("dragon_key_2")
    m = "metal"
    _shaft(p, -PITCH / 2, PITCH / 2)
    body = [(0.034, -0.110), (0.050, -0.070), (0.056, -0.015), (0.050, 0.045), (0.034, 0.100)]
    p.add(moved(lathe(body, 12), (0, 0, AXIS), (0, HALF, 0)), "gold", m, shade=(AXIS - 0.08, AXIS + 0.06))
    for x in (-0.125, 0.115):
        _collar(p, x, 0.046, 0.022)
        _collar(p, x + (0.019 if x < 0 else -0.019), 0.040, 0.014, "red")
    for k in range(5):
        x, z, high = -0.080 + 0.040 * k, AXIS + 0.046 - 0.0025 * (k - 1.5) ** 2, 0.036 - 0.003 * abs(k - 1.5)
        root = [Vector((x + a, y, z)) for a, y in ((-0.015, -0.010), (0.015, -0.010), (0.015, 0.010), (-0.015, 0.010))]
        p.add(loft([root, [Vector((x + 0.019, 0, z + high))]]), "red", "gem")
    for s in (1, -1):
        for row, z in enumerate((0.012, -0.016)):  # yan pullar
            for k in range(4):
                x = -0.066 + 0.036 * k + 0.018 * row
                r = 0.052 - 0.10 * abs(x + 0.01) ** 1.5
                y = (r ** 2 - z ** 2) ** 0.5
                p.add(moved(slab([(-0.015, 0.004), (0, 0.016), (0.015, 0.004), (0, -0.018)], 0.007), (x, s * y, AXIS + z), (-s * z / r * 1.0, 0, 0)), "red" if (k + row) % 2 else "red_dark", "gem")
        # Kanat: kemikleri altın, zarı kırmızı
        root, wrist = (-0.055, 0.0), (-0.092, 0.150)
        tips = [(-0.040, 0.272), (0.066, 0.252), (0.142, 0.186), (0.150, 0.092)]
        skin = [root, wrist, tips[0], (0.004, 0.214), tips[1], (0.074, 0.168), tips[2], (0.104, 0.112), tips[3], (0.066, 0.034), (0.048, 0.0)]
        wing = lambda shape: moved(shape, (0.004, s * 0.034, AXIS + 0.030), (-s * 0.32, 0, 0))
        p.add(wing(slab(skin, 0.007)), "red", shade=(0.10, 0.46))
        flat3 = lambda q: (q[0], 0, q[1])
        p.add(wing(tube([flat3(root), flat3(((root[0] + wrist[0]) / 2 - 0.008, 0.078)), flat3(wrist)], [0.015, 0.012, 0.011], 7)), "gold", m)
        p.add(wing(ball(0.014, flat3(wrist), 8, 5)), "gold", m)
        p.add(wing(lathe([(0.008, 0), (0, 0.034)], 6, flat3(wrist), (0, -0.75, 0))), "white")
        for k, tip in enumerate(tips):
            bend = ((wrist[0] + tip[0]) / 2, 0, (wrist[1] + tip[1]) / 2 + 0.014)
            p.add(wing(tube([flat3(wrist), bend, flat3(tip)], [0.0095, 0.0080, 0.0035], 6)), "gold", m)
        # Bacaklar
        for x in (-0.064, 0.060):
            p.add(ball((0.030, 0.020, 0.036), (x + 0.004, s * 0.038, AXIS - 0.026), 9, 6), "gold", m)
            p.add(tube([(x + 0.012, s * 0.044, AXIS - 0.040), (x + 0.022, s * 0.050, 0.058), (x + 0.004, s * 0.052, 0.018)], [0.019, 0.013, 0.012], 7), "gold", m)
            p.add(ball((0.024, 0.018, 0.012), (x - 0.006, s * 0.052, 0.012), 8, 5), "gold", m)
            for k in (-1, 0, 1):
                p.add(tube([(x - 0.018, s * 0.052 + k * 0.011, 0.012), (x - 0.034, s * 0.052 + k * 0.015, 0.012), (x - 0.046, s * 0.052 + k * 0.017, 0.003)], [0.007, 0.006, 0.0015], 5), "white")
    return [p]


def dragon_key_3():
    """Anahtarın dili: alevli dişler ve ejderhanın kuyruk ucu."""
    p = Part("dragon_key_3")
    m = "metal"
    _shaft(p, -PITCH / 2, 0.125, SHAFT, 0.020)
    _collar(p, -0.100, 0.046, 0.022)
    _collar(p, -0.081, 0.040, 0.014, "red")
    _collar(p, 0.112, 0.032, 0.016)
    # Diş yukarı da uzanır: rafın altından bakan onu görür
    bit = [(-0.058, 0), (-0.064, -0.080), (-0.054, -AXIS), (-0.020, -AXIS), (-0.020, -0.098), (-0.002, -0.098), (-0.002, -0.122), (0.030, -0.122),
           (0.030, -0.098), (0.050, -0.098), (0.050, -AXIS), (0.082, -AXIS), (0.092, -0.080), (0.084, 0), (0.096, 0.140), (0.086, 0.208), (0.052, 0.208),
           (0.052, 0.158), (0.034, 0.158), (0.034, 0.188), (0.004, 0.188), (0.004, 0.158), (-0.018, 0.158), (-0.018, 0.226), (-0.056, 0.226), (-0.066, 0.150)]
    p.add(slab([(x, AXIS + z) for x, z in bit], 0.040), "gold", m, shade=(-0.10, 0.42))
    p.add(box((0.126, 0.048, 0.014), (0.014, 0, AXIS - 0.064), 0.003), "red", "gem")
    eye = AXIS + 0.094
    for s in (1, -1):  # dişin ortasında ejderha gözü
        side = (HALF, 0, 0)
        p.add(ring(0.040, 0.007, (0.014, s * 0.021, eye), 16, side, 5), "gold_dark", m)
        p.add(ball((0.036, 0.013, 0.036), (0.014, s * 0.019, eye), 14, 7), "orange", "glow", flat=True)
        p.add(ball((0.0085, 0.006, 0.030), (0.014, s * 0.0285, eye), 8, 6), "black", flat=True)
        for x in (-0.034, 0.058):  # sapın iki yanındaki pullar
            p.add(moved(slab([(-0.014, 0), (0, 0.016), (0.014, 0), (0, -0.018)], 0.007), (x, s * 0.032, AXIS)), "red", "gem")
    p.add(tube([(0.120, 0, AXIS), (0.140, 0, AXIS + 0.006), (0.158, 0, AXIS + 0.014)], [0.020, 0.016, 0.014], 8), "gold", m, shade=(AXIS - 0.06, AXIS + 0.04))
    spade = [(0.146, 0.012), (0.138, 0.062), (0.164, 0.046), (EDGE, 0.030), (0.170, -0.004), (0.150, -0.034), (0.150, 0.0)]
    p.add(slab([(x, AXIS + z) for x, z in spade], 0.020), "red", "gem")
    return [p]


CATALOG = {"loot": {make.__name__: make for make in (invitation, pirate_map, dragon_key_1, dragon_key_2, dragon_key_3)}}
