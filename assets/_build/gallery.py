"""Şatoların gösterişli düzenekleri: kristal ve buz vitrin, orkestranın gongu, gözleri oynayan tablo ile örtüsü."""
from math import cos, pi, sin

from gilding import (HALF, Piece, Vector, ball, box, curve, cylinder, finish, joined, leaf, moulding, orb, placed, ring, slab,
                     spiral, tube, turned, wire)
from hideaways import cloth, quilted, tassel
from shapes import Part

EYE = 1.75  # tablonun göz hizası: PORTRAIT_EYE_MIN ile PORTRAIT_EYE_MAX'ın ortası


# --- Vitrin ---

def _flat_frame(w, z, profile):
    """Yatay kare çerçeve: (dıştan içe uzaklık, yükseklik) kesiti."""
    return placed(moulding(w, w, profile), (0, -w / 2, z), (-HALF, 0, 0))


def _tucked(u, v, puff):
    """Kapitone kumaşın kabarıklığı; kenarda çerçevenin altına yatar."""
    return puff * min(1.0, 7 * min(u, 1 - u), 7 * min(v, 1 - v))


def _note(p):
    """Altın nota: vitrini tiz ses kırar."""
    put = lambda shape: placed(shape, (0, -0.392, 0.532), scale=(0.80, 1.0, 0.80))
    for x, z in ((-0.056, -0.072), (0.046, -0.054)):
        p.add(put(placed(orb((0.034, 0.013, 0.025), (0, 0, 0), 12, 7), (x, 0, z), (0, -0.35, 0))), "gold", lift=0.08)
        p.add(put(box((0.012, 0.014, 0.135), (x + 0.027, 0, z + 0.070), 0.003)), "gold", lift=0.08)
    p.add(put(slab([(-0.035, 0.054), (0.079, 0.074), (0.079, 0.100), (-0.035, 0.080)], 0.016)), "gold", lift=0.08)


def _flake(p):
    y = -0.392
    for k in range(6):
        put = lambda shape: placed(shape, (0, y, 0.530), (0, k * pi / 3, 0))
        p.add(put(box((0.012, 0.014, 0.088), (0, 0, 0.046), 0.003)), "silver", "glaze", lift=0.16)
        for s in (1, -1):
            p.add(put(box((0.009, 0.012, 0.036), (s * 0.012, 0, 0.066), 0.002, (0, s * 0.95, 0))), "silver", "glaze", lift=0.16)


def glass_case(name="glass_case", ice=False):
    """Kristal vitrin. Eşya y = 0,98 tablasına konur; glass gizlenip glass_broken konunca kırılmış görünür."""
    p = Piece(name, smooth=45)
    stone, body, trim, kind, cushion = ("diamond", "blue", "silver", "glaze", "white") if ice else ("wood_dark", "red_dark", "gold", "gilt", "purple")
    base, cool = ("glaze", -0.20) if ice else ("matte", 0.0)  # buz camgöbeği kalsın diye koyulur
    p.add(box((0.920, 0.920, 0.062), (0, 0, 0.031), 0.012), stone, base, lift=cool - 0.02)
    p.add(box((0.860, 0.860, 0.036), (0, 0, 0.078), 0.014), stone, base, lift=cool + 0.08)
    p.add(box((0.800, 0.800, 0.030), (0, 0, 0.108), 0.010), stone, base, lift=cool)
    p.add(_flat_frame(0.812, 0.0935, [(0, 0), (0.014, 0.010), (0.028, 0)]), trim, kind, lift=0.08)
    # Gövde: dört yüzü kapitone kadife, köşelerinde yivli sütun
    p.add(box((0.660, 0.660, 0.740), (0, 0, 0.490), 0.004), stone, base, lift=cool - 0.05)
    for k in range(4):
        way = k * HALF
        put = lambda shape: placed(shape, (0, 0, 0), (0, 0, way))
        p.add(put(quilted(lambda u, v, puff: ((2 * u - 1) * 0.262, -0.334 - 0.026 * _tucked(u, v, puff), 0.190 + 0.600 * v), 6, 8, (0, 0.008, 0), 2)), body, "matte", lift=0.04)
        p.add(put(moulding(0.560, 0.636, [(0, 0), (0.004, 0.024), (0.016, 0.030), (0.026, 0.018), (0.026, 0)], (0, -0.330, 0.172))), trim, kind, lift=0.06)
        x = 0.334
        p.add(turned([(0.050, 0.122), (0.050, 0.150), (0.036, 0.160), (0.048, 0.176), (0.034, 0.192)], 14, (*_corner(k, x), 0)), trim, kind, lift=0.02)
        p.add(turned([(0.034, 0.192, 0.10), (0.041, 0.220, 0.24), (0.041, 0.752, 0.24), (0.034, 0.780, 0.10)], 24, (*_corner(k, x), 0), lobes=8), stone, base, lift=cool + 0.10)
        p.add(turned([(0.034, 0.780), (0.048, 0.796), (0.036, 0.812), (0.050, 0.824), (0.050, 0.862)], 14, (*_corner(k, x), 0)), trim, kind, lift=0.02)
    # Ortada madalyon
    p.add(placed(turned([(0.128, 0), (0.134, 0.012), (0.120, 0.024), (0.108, 0.016), (0, 0.018)], 26), (0, -0.362, 0.530), (HALF, 0, 0)), trim, kind)
    p.add(placed(joined([orb(0.0085, (cos(a) * 0.1205, sin(a) * 0.1205, 0.024), 5, 3) for a in (2 * pi * i / 18 for i in range(18))]), (0, -0.362, 0.530), (HALF, 0, 0)), trim, kind, lift=0.16)
    p.add(placed(turned([(0.106, 0.0175), (0.104, 0.0215), (0, 0.0225)], 26), (0, -0.362, 0.530), (HALF, 0, 0)), "blue_dark" if ice else "red", "matte", lift=0.05)
    (_flake if ice else _note)(p)
    # Tabla ve minder
    p.add(box((0.800, 0.800, 0.026), (0, 0, 0.873), 0.008), stone, base, lift=cool)
    p.add(box((0.864, 0.864, 0.024), (0, 0, 0.896), 0.010), stone, base, lift=cool + 0.06)
    p.add(box((0.920, 0.920, 0.048), (0, 0, 0.932), 0.014), stone, base, lift=cool + 0.10)
    p.add(_flat_frame(0.846, 0.950, [(0, 0), (0.004, 0.026), (0.018, 0.036), (0.032, 0.034), (0.040, 0.020), (0.040, 0)]), trim, kind, lift=0.06)
    p.add(quilted(lambda u, v, puff: ((2 * u - 1) * 0.386, (2 * v - 1) * 0.386, 0.968 + 0.012 * _tucked(u, v, puff)), 10, 10, (0, 0, -0.012), 2), cushion, "matte", lift=0.05)
    for k in range(4):
        x, y = _corner(k, 0.414)
        p.add(turned([(0.030, 0.954), (0.032, 0.964), (0.018, 0.974), (0.026, 0.988), (0.022, 1.004), (0.008, 1.018), (0, 1.022)], 14, (x, y, 0)), trim, kind, lift=0.06)
        if ice:  # tabladan sarkan buz saçakları
            put = lambda shape: placed(shape, (0, 0, 0), (0, 0, k * HALF))
            for i, long in enumerate((0.075, 0.045, 0.100, 0.055, 0.070, 0.040, 0.090, 0.050)):
                p.add(put(turned([(0.017, 0.914), (0.012, 0.914 - long * 0.5), (0, 0.914 - long)], 7, (-0.392 + 0.112 * i, -0.442, 0))), "diamond", "glaze", lift=-0.05)
        else:
            tassel(p, (*_corner(k, 0.4395), 0.916), 0.090, r=0.014)
    g = Part("glass", (0, 0, 0.98))
    g.add(box((0.76, 0.76, 0.80), (0, 0, 1.385), 0.02), "glass", "clear", flat=True)
    e = Piece("glass_edges", (0, 0, 0.98), parent="glass", smooth=45)
    for s in (1, -1):
        for t in (1, -1):
            e.add(tube([(s * 0.380, t * 0.380, 0.985), (s * 0.380, t * 0.380, 1.780)], 0.0125, 8), trim, kind, lift=0.08)
            e.add(orb(0.024, (s * 0.380, t * 0.380, 1.772), 10, 6), trim, kind, lift=0.12)
            e.add(ring(0.015, 0.006, (s * 0.380, t * 0.380, 1.735), 10, tube_sides=5), trim, kind, lift=0.14)
        e.add(tube([(-0.380, s * 0.380, 1.782), (0.380, s * 0.380, 1.782)], 0.0125, 8), trim, kind, lift=0.08)
        e.add(tube([(s * 0.380, -0.380, 1.782), (s * 0.380, 0.380, 1.782)], 0.0125, 8), trim, kind, lift=0.08)
    finish([p, e], reach=0.14)
    return [p, g, e]


def _corner(k, x):
    return ((-x, -x), (x, -x), (x, x), (-x, x))[k]


# --- Gong ---

def gong_stand():
    """Sahnedeki orkestranın gongu; gong x ekseninde sallanır."""
    p = Piece("gong_stand", smooth=45)
    for s in (1, -1):
        x = s * 0.95
        foot = curve([(-0.350, 0, 0.000), (-0.346, 0, 0.066), (-0.290, 0, 0.082), (-0.200, 0, 0.074), (-0.090, 0, 0.140), (0.090, 0, 0.140), (0.200, 0, 0.074), (0.290, 0, 0.082),
                      (0.346, 0, 0.066), (0.350, 0, 0.000)], 3) + [Vector((0.200, 0, 0)), Vector((0.150, 0, 0.026)), Vector((-0.150, 0, 0.026)), Vector((-0.200, 0, 0))]
        p.add(placed(slab([(v.x, v.z) for v in foot], 0.110), (x, 0, 0), (0, 0, HALF)), "wood_dark", "matte", lift=0.06)
        for t in (1, -1):
            p.add(wire([(x, t * q.x, q.z) for q in spiral((0.286, 0, 0.046), 0.6, 1, 0.040, 0.010, 1.0, 8)], [0.010, 0.008, 0.006], 5, 1), "gold")
        p.add(turned([(0.072, 0.120), (0.080, 0.136), (0.066, 0.156), (0.074, 0.176), (0.056, 0.200)], 16, (x, 0, 0)), "gold")
        p.add(turned([(0.055, 0.190), (0.055, 2.060)], 16, (x, 0, 0)), "red", "glaze", lift=0.02)
        for z in (0.560, 1.220, 1.880):
            p.add(turned([(0.056, z - 0.040), (0.063, z - 0.034), (0.060, z - 0.012), (0.066, z), (0.060, z + 0.012), (0.063, z + 0.034), (0.056, z + 0.040)], 16, (x, 0, 0)), "gold")
        p.add(turned([(0.056, 2.030), (0.076, 2.044), (0.076, 2.060), (0.062, 2.070)], 16, (x, 0, 0)), "gold")
        # Tepede nilüfer tomurcuğu
        p.add(turned([(0.060, 2.170), (0.074, 2.182), (0.044, 2.200), (0.040, 2.212)], 16, (x, 0, 0)), "gold")
        p.add(turned([(0.040, 2.206), (0.074, 2.246, 0.16), (0.070, 2.290, 0.18), (0.030, 2.338, 0.10), (0, 2.360)], 20, (x, 0, 0), lobes=5), "gold", lift=0.06)
        p.add(wire([(s * 0.95, 0, 2.115), (s * 1.010, 0, 2.115), (s * 1.056, 0, 2.140), (s * 1.066, 0, 2.186), (s * 1.036, 0, 2.206), (s * 1.016, 0, 2.184)], [0.050, 0.048, 0.040, 0.030, 0.022, 0.014], 10, 3), "red", "glaze", lift=0.02)
        for t, z in ((1, 1.960), (-1, 0.420)):  # köşelerde bulut destekler
            p.add(wire([(s * 0.905, 0, z - t * 0.160), (s * 0.860, 0, z - t * 0.060), (s * 0.780, 0, z), (s * 0.700, 0, z + t * 0.020), (s * 0.690, 0, z + t * 0.060)], [0.024, 0.026, 0.024, 0.018, 0.012], 7, 3), "gold", lift=0.04)
        tassel(p, (s * 1.054, 0, 2.080), 0.220, "red", 0.026)
        p.add(tube([(s * 1.054, 0, 2.140), (s * 1.054, 0, 2.076)], 0.006, 5), "gold")
    p.add(tube([(-0.950, 0, 2.120), (0.950, 0, 2.120)], 0.050, 14), "red", "glaze", lift=0.02)
    p.add(tube([(-0.950, 0, 0.350), (0.950, 0, 0.350)], 0.030, 12), "red", "glaze", lift=-0.04)
    for x in (-0.350, 0.350, -0.620, 0.620):
        p.add(placed(turned([(0.050, -0.024), (0.058, -0.018), (0.058, 0.018), (0.050, 0.024)], 16), (x, 0, 2.120), (0, HALF, 0)), "gold", lift=0.04)
    p.add(placed(turned([(0.032, -0.060), (0.042, -0.050), (0.036, -0.030), (0.052, 0), (0.036, 0.030), (0.042, 0.050), (0.032, 0.060)], 14), (0, 0, 0.350), (0, HALF, 0)), "gold")
    g = Piece("gong", (0, 0, 2.12), smooth=35)
    face = [(0.700, -0.046), (0.720, -0.030), (0.720, 0.030), (0.694, 0.046), (0.640, 0.046), (0.622, 0.030), (0.560, 0.036), (0.548, 0.046), (0.532, 0.036), (0.470, 0.040), (0.458, 0.050), (0.442, 0.040), (0.250, 0.050)]
    turn = lambda shape: placed(shape, (0, 0, 1.220), (HALF, 0, 0))
    g.add(turn(turned(face, 40)), "gold", lift=0.0)
    g.add(turn(turned([(0.250, 0.050), (0.238, 0.062), (0.220, 0.056), (0.186, 0.060), (0.170, 0.110), (0.110, 0.142), (0, 0.150)], 28)), "gold", lift=0.05)
    g.add(turn(turned([(0.690, -0.045), (0.560, -0.030), (0, -0.030)], 40)), "gold_dark", lift=-0.05)
    marks = [placed(leaf(0.120, 0.052, 0.012), rot=(-HALF, 0, 0)) for _ in range(1)][0]  # yüzde ışın gibi kabartma
    g.add(turn(joined([placed(marks, (cos(a) * 0.290, sin(a) * 0.290, 0.046), (0, 0, a - HALF)) for a in (2 * pi * i / 12 for i in range(12))])), "gold_dark", lift=0.16)
    g.add(turn(joined([orb((0.013, 0.013, 0.010), (cos(a) * 0.592, sin(a) * 0.592, 0.033), 6, 4) for a in (2 * pi * i / 28 for i in range(28))])), "gold", lift=0.18)
    for s in (1, -1):  # kırmızı ip
        x = s * 0.350
        g.add(tube([(x, 0, 2.075), (x, 0, 1.840)], 0.014, 7), "red", "matte", lift=0.10)
        g.add(ring(0.060, 0.013, (x, 0, 2.120), 14, (0, HALF, 0), 6), "red", "matte", lift=0.10)
        g.add(orb(0.026, (x, 0, 2.052), 9, 6), "red", "matte", lift=0.16)
        g.add(ring(0.030, 0.011, (x, 0, 1.822), 12, (0, HALF, 0), 6), "red", "matte", lift=0.10)
    return finish([p, g], (2.200, 2.360, 0.700), reach=0.18)


# --- Gözleri oynayan tablo ---

def portrait_watcher():
    """Gözleri oynayan tablo. Arkası duvara dayanır, başlangıç noktası duvarın dibinde yerdedir."""
    p = Piece("portrait_watcher", smooth=52)
    w, low, high = 1.20, 0.95, 2.45
    middle = (low + high) / 2
    # Tuval: ortası aydınlık koyu yeşil
    n, m = 6, 8
    grid = [Vector((-w / 2 - 0.01 + (w + 0.02) * i / n, -0.055 + (0.012 if 0 < i < n and 0 < k < m else 0), low - 0.01 + (high - low + 0.02) * k / m)) for k in range(m + 1) for i in range(n + 1)]
    back = [Vector((x, -0.004, z)) for x, z in ((-w / 2, low), (w / 2, low), (w / 2, high), (-w / 2, high))]
    faces = [[k * (n + 1) + i, k * (n + 1) + i + 1, (k + 1) * (n + 1) + i + 1, (k + 1) * (n + 1) + i] for k in range(m) for i in range(n)]
    a, b, c, d = 0, n, (m + 1) * (n + 1) - 1, m * (n + 1)
    q = len(grid)
    edge = [(list(range(a, b + 1)), q, q + 1), ([b + k * (n + 1) for k in range(m + 1)], q + 1, q + 2), (list(range(c, d - 1, -1)), q + 2, q + 3), ([d - k * (n + 1) for k in range(m + 1)], q + 3, q)]
    faces += [[*reversed(row), u, v] for row, u, v in edge] + [[q + 3, q + 2, q + 1, q]]
    p.add((grid + back, faces), "green", "matte", lift=-0.16)
    # Çerçeve: kalın silme, köşelerde yapraklı kabartma
    p.add(moulding(1.420, 1.740, [(0, 0), (0, 0.046), (0.018, 0.076), (0.044, 0.092), (0.070, 0.074), (0.094, 0.072), (0.114, 0.104), (0.134, 0.092), (0.154, 0.050), (0.154, 0)], (0, 0, 0.830)), "gold")
    for s in (1, -1):
        for k in range(15):  # silmenin oluğunda boncuklar
            p.add(orb((0.012, 0.012, 0.012), (s * 0.628, -0.076, 1.050 + 0.0929 * k), 5, 3), "gold", lift=0.18)
        for t in (1, -1):
            x, z = s * 0.630, middle + t * 0.790
            p.add(placed(turned([(0.094, 0), (0.104, 0.014), (0.082, 0.036), (0.060, 0.030), (0.042, 0.050), (0, 0.062)], 18), (x, -0.066, z), (HALF, 0, 0)), "gold", lift=0.02)
            p.add(placed(leaf(0.270, 0.090, 0.030), (x - s * 0.070, -0.092, z + t * 0.006), (0, -s * HALF, 0)), "gold", lift=0.08)
            p.add(placed(leaf(0.270, 0.090, 0.030), (x + s * 0.006, -0.092, z - t * 0.070), (0, pi if t > 0 else 0, 0)), "gold", lift=0.08)
        p.add(placed(leaf(0.200, 0.070, 0.026), (s * 0.052, -0.094, 0.905), (0, s * HALF, 0)), "gold", lift=0.08)
        p.add(wire(spiral((s * 0.216, -0.088, 2.590), 0 if s > 0 else pi, s, 0.050, 0.012, 1.1, 10), [0.020, 0.016, 0.010], 7, 1), "gold", lift=0.06)
    p.add(orb((0.050, 0.034, 0.050), (0, -0.094, 0.905), 12, 7), "gold", lift=0.05)
    # Tepede taç
    p.add(slab([(-0.130, 2.525), (0.130, 2.525), (0.176, 2.650), (0.074, 2.618), (0, 2.735), (-0.074, 2.618), (-0.176, 2.650)], 0.070, (0, -0.066, 0)), "gold", lift=0.05)
    p.add(box((0.270, 0.090, 0.036), (0, -0.068, 2.545), 0.010), "gold", lift=0.12)
    for x, z in ((-0.176, 2.656), (0, 2.734), (0.176, 2.656)):
        p.add(orb(0.016, (x, -0.070, z), 8, 5), "gold", lift=0.16)
    for x in (-0.080, 0, 0.080):
        p.add(orb((0.017, 0.010, 0.013), (x, -0.114, 2.545), 9, 6), "red" if x == 0 else "blue", "glaze", lift=0.10)
    # Kabartma gövde: kırmızı kaftan, benekli kürk yaka, zincir, somurtkan yüz
    p.add(slab([(-0.560, low + 0.030), (0.560, low + 0.030), (0.548, low + 0.180), (0.480, low + 0.330), (0.280, low + 0.440), (-0.280, low + 0.440), (-0.480, low + 0.330), (-0.548, low + 0.180)], 0.115, (0, -0.070, 0)), "red_dark", "matte", lift=0.06)
    p.add(slab([(-0.240, low + 0.450), (0.240, low + 0.450), (0.080, low + 0.140), (0, low + 0.032), (-0.080, low + 0.140)], 0.148, (0, -0.070, 0)), "white", "matte", lift=-0.10)
    for s in (1, -1):
        for x0, x1 in ((0.330, 0.400), (0.430, 0.500)):  # kaftanın kıvrımları
            p.add(tube([(s * x0, -0.128, low + 0.330), (s * x1, -0.128, low + 0.045)], [0.008, 0.013], 5), "red_dark", "matte", lift=0.16)
        fur = curve([(s * 0.300, -0.090, low + 0.460), (s * 0.270, -0.150, low + 0.390), (s * 0.170, -0.160, low + 0.230), (s * 0.060, -0.156, low + 0.080), (s * 0.040, -0.140, low + 0.042)], 3)
        p.add(tube(fur, [0.050, 0.060, 0.064, 0.066, 0.068, 0.068, 0.067, 0.066, 0.064, 0.060, 0.054, 0.046, 0.034], 9), "white", "matte", lift=0.06)
        for k, side in ((2, 1), (4, -1), (6, 1), (8, -1), (10, 1)):
            at = fur[k] + Vector((s * side * 0.018, -0.058, 0.012))
            p.add(slab([(at.x, at.z + 0.020), (at.x + 0.009, at.z - 0.008), (at.x, at.z - 0.018), (at.x - 0.009, at.z - 0.008)], 0.010, (0, at.y, 0)), "black", "matte")
    for k in range(6):  # fırfırlı boyunbağı
        p.add(orb((0.070 - 0.007 * k, 0.030, 0.034), (0, -0.140, low + 0.395 - 0.040 * k), 10, 6), "white", "matte", lift=0.06)
    p.add(orb((0.036, 0.022, 0.042), (0, -0.172, low + 0.225), 14, 8), "blue", "glaze", lift=0.05)
    p.add(placed(ring(0.044, 0.009, sides=16, tube_sides=6, squash=(0.86, 1)), (0, -0.166, low + 0.225), (HALF, 0, 0)), "gold", lift=0.08)
    p.add(box((0.240, 0.100, 0.200), (0, -0.090, 1.420), 0.030), "skin", "matte", lift=-0.20)
    p.add(box((0.520, 0.160, 0.620), (0, -0.110, 1.710), 0.100), "skin", "matte")
    for s in (1, -1):
        p.add(orb((0.055, 0.050, 0.090), (s * 0.270, -0.090, 1.700), 9, 6), "skin", "matte", lift=-0.04)
        p.add(orb((0.050, 0.016, 0.034), (s * 0.170, -0.186, 1.622), 10, 6), "pink", "matte", lift=-0.12)  # al yanak
        p.add(orb((0.095, 0.030, 0.075), (s * 0.120, -0.185, EYE), 14, 8), "white", "matte", lift=0.10)
        p.add(tube([(s * (0.120 + 0.098 * cos(a)), -0.186 - 0.012 * sin(a), EYE + 0.006 + 0.074 * sin(a)) for a in (pi * k / 8 for k in range(9))], 0.014, 6), "skin", "matte", lift=-0.16)  # göz kapağı
        p.add(wire([(s * 0.018, -0.214, EYE + 0.080), (s * 0.110, -0.220, EYE + 0.118), (s * 0.200, -0.208, EYE + 0.148), (s * 0.240, -0.190, EYE + 0.140)], [0.022, 0.030, 0.026, 0.010], 7, 3), "black", "matte", lift=0.10)
        p.add(wire([(s * 0.006, -0.215, 1.580), (s * 0.090, -0.224, 1.552), (s * 0.180, -0.212, 1.566), (s * 0.250, -0.196, 1.620), (s * 0.290, -0.180, 1.684), (s * 0.268, -0.180, 1.704)], [0.030, 0.038, 0.034, 0.024, 0.014, 0.006], 8, 3), "black", "matte", lift=0.10)
        p.add(box((0.100, 0.120, 0.340), (s * 0.270, -0.080, 1.860), 0.040), "black", "matte", lift=0.06)
        for z in (1.750, 1.830, 1.910):  # favorinin bukleleri
            p.add(orb((0.056, 0.060, 0.050), (s * 0.292, -0.100, z), 9, 6), "black", "matte", lift=0.08)
    p.add(orb((0.055, 0.075, 0.075), (0, -0.205, 1.655), 12, 8), "skin", "matte", lift=-0.12)
    # Kralın tacı
    p.add(box((0.600, 0.150, 0.110), (0, -0.100, 2.030), 0.030), "gold")
    for z in (1.980, 2.080):
        p.add(box((0.616, 0.166, 0.022), (0, -0.100, z), 0.008), "gold", lift=0.12)
    for k in (-1, 0, 1):
        tall = 0.180 if k == 0 else 0.140
        x = k * 0.210
        p.add(slab([(x - 0.092, 2.084), (x + 0.092, 2.084), (x + 0.040, 2.084 + tall * 0.45), (x, 2.080 + tall), (x - 0.040, 2.084 + tall * 0.45)], 0.050, (0, -0.110, 0)), "gold", lift=0.05)
        p.add(orb(0.020, (x, -0.110, 2.086 + tall), 9, 6), "gold", lift=0.14)
        p.add(orb((0.032, 0.020, 0.032), (x, -0.178, 2.030), 12, 7), "red" if k == 0 else "green", "glaze", lift=0.08)
    p.add(orb((0.085, 0.030, 0.035), (0, -0.182, 1.495), 12, 6), "black", "matte", lift=-0.3)
    parts = [p]
    for s, side in ((1, "left"), (-1, "right")):
        e = Piece(f"eye_{side}", (s * 0.12, -0.212, EYE))
        e.add(orb((0.033, 0.014, 0.045), (s * 0.12, -0.212, EYE), 12, 7), "black", "matte", lift=-0.1)
        e.add(orb((0.010, 0.006, 0.012), (s * 0.12 - 0.010, -0.2235, EYE + 0.018), 7, 5), "white", "matte", lift=0.3)
        parts.append(e)
    mouth = Piece("mouth", (0, -0.17, 1.51), smooth=52)
    mouth.add(box((0.240, 0.070, 0.085), (0, -0.185, 1.462), 0.028), "skin", "matte", lift=-0.10)
    return finish([*parts, mouth], (1.471, 1.950, 0.284), floor=False, reach=0.10)


def portrait_drape():
    """Örtülmüş tablonun üstündeki bez; portrait_watcher ile aynı yere konur."""
    p = Piece("portrait_drape", smooth=70)
    n = 41

    def row(z, y, wave, wide, drop=0.0):
        out = []
        for i in range(n):
            t = i / (n - 1)
            a = 2 * pi * 5 * t + 0.6 + 0.5 * sin(3 * t + z)
            out.append(Vector(((2 * t - 1) * wide, y - 0.036 * wave * cos(a), z - drop * abs(sin(2 * pi * 2.5 * t + 0.3)) ** 0.8)))
        return out

    rows = [row(2.660, -0.012, 0.0, 0.790), row(2.664, -0.120, 0.1, 0.795), row(2.648, -0.200, 0.3, 0.800), row(2.560, -0.252, 0.6, 0.806), row(2.250, -0.274, 0.9, 0.814), row(1.700, -0.280, 1.0, 0.828), row(1.150, -0.282, 1.1, 0.842),
            row(0.800, -0.284, 1.2, 0.850, 0.080)]
    hem = row(0.760, -0.285, 1.2, 0.852, 0.080)
    p.add(cloth(rows, (0, 0.010, 0)), "purple", "matte", lift=0.04)
    p.add(cloth([rows[-1], hem], (0, 0.010, 0)), "gold_dark", "matte")
    fringe, faces = cloth([hem, [v - Vector((0, 0, 0.060)) for v in hem]], (0, 0.008, 0))
    p.add((fringe, faces), "gold", "matte", tones=[(0.62, 0.38)[k // 2 % 2] for k in range(len(faces))])
    for edge in (rows[-1], hem):
        p.add(tube([v - Vector((0, 0.004, 0)) for v in edge], 0.008, 5), "gold", lift=0.05)
    return finish([p], (1.728, 2.040, 0.331), floor=False, reach=0.12)


CATALOG = {"obstacles": {
    "glass_case": glass_case, "glass_case_ice": lambda: glass_case("glass_case_ice", True), "gong_stand": gong_stand,
    "portrait_watcher": portrait_watcher, "portrait_drape": portrait_drape,
}}
