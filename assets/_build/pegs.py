"""Duvara asılı gündelik şeyler: mutfak askısı, kurutulan otlar, şapkalar, pano, aletler, geyik başı, harita, raflar.

Başlangıç duvarın dibinin ortasıdır; duvarın yüzü y = 0, odaya doğrusu -Y'dir. Duvarın taşları 8 cm çıktığı için takozlar
o boşluğu doldurur (BRICK). Kırmızı şatonun kumaş rengine, mor ip rengine boyanır: `visuals/materials/dyed.gdshader`.
Çalınacak eşyaya benzemesinler diye altın ve parlak metal yoktur.
"""
import random
from math import atan2, cos, pi, sin

from mathutils import Euler
from mathutils.bvhtree import BVHTree

from clockworks import circle, plate
from gilding import HALF, Piece, Vector, band, box, facets, finish, joined, moulding, orb, placed, ring, sparkle, tube, turned, wire
from hideaways import cloth
from joinery import heart
from music_room import domed, smooth_outline

RAIL = 2.12
PEGS = (-0.50, -0.25, 0.0, 0.25, 0.50)
OUT = 0.075     # m, kancaya asılanın duvardan uzaklığı
BRICK = 0.08
CLOTH, THREAD = "red", "purple"


def _hang(p, i, tilt=0.0, at=(0, 0, 0)):
    """Kancadan sarkan parçayı yerine koyan işlev: şeklin başlangıcı kancadır."""
    spot = (PEGS[i] + at[0], -OUT + at[1], RAIL - 0.014 + at[2])
    return lambda shape, color, kind="matte", lift=0.0, tones=None: p.add(placed(shape, spot, (0, tilt, 0)), color, kind, lift, tones)


def _rail(p):
    """Kenarı pahlı çıta, iki takoz ve kıvrık demir kancalar."""
    half, tall = 0.640, 0.056
    p.add(plate([(-half, -tall * 0.4), (-half + 0.026, -tall), (half - 0.026, -tall), (half, -tall * 0.4), (half, tall * 0.4), (half - 0.026, tall), (-half + 0.026, tall), (-half, tall * 0.4)], 0.028, 0.009, (0, 0, RAIL)), "wood", "matte")
    p.add(joined([box((0.10, BRICK + 0.010, 0.080), (x, BRICK / 2 - 0.004, RAIL), 0) for x in (-0.52, 0.52)]), "wood_dark", "matte")
    for x in PEGS:
        p.add(plate(circle(0.024, 8), 0.007, 0.003, (x, -0.026, RAIL)), "iron", "matte", lift=0.06)
        p.add(wire([(x, -0.030, RAIL), (x, -0.066, RAIL - 0.024), (x, -0.098, RAIL - 0.016), (x, -0.104, RAIL + 0.014)], [0.008, 0.0075, 0.007], 5, 2), "iron", "matte", lift=0.08)
        p.add(orb(0.0115, (x, -0.104, RAIL + 0.018), 6, 4), "iron", "matte", lift=0.16)


def _shelf(p, y, half, deep, tall=0.150):
    """Ön kenarı yuvarlak raf, altında kıvrık iki payanda."""
    p.add(box((half * 2, deep + BRICK, 0.034), (0, (BRICK - deep) / 2, y - 0.017), 0.008), "wood", "matte")
    p.add(tube([(-half + 0.004, -deep, y - 0.017), (half - 0.004, -deep, y - 0.017)], 0.0175, 8), "wood", "matte", lift=0.06)
    for x in (-half + 0.14, half - 0.14):
        side = smooth_outline([(0.0, 0.0), (deep * 0.72, 0.0), (deep * 0.66, -0.030), (deep * 0.30, -0.060), (deep * 0.20, -tall * 0.88), (0.0, -tall)], 2)
        p.add(placed(plate([(-q, z) for q, z in side][::-1], 0.034, 0.006, centre=(-deep * 0.3, -tall * 0.4)), (x - 0.017, 0, y - 0.035), (0, 0, HALF)), "wood_dark", "matte", lift=0.04)
        p.add(box((0.028, BRICK + 0.01, 0.10), (x, BRICK / 2 - 0.004, y - 0.09), 0), "wood_dark", "matte")


def _leaf(root, tip, wide, thick=0.26, plain=False):
    """Ortası kabarık, ucu sivri yaprak; plain: yarısı kadar yüz."""
    root, tip = Vector(root), Vector(tip)
    way = tip - root
    side = way.cross(Vector((0, 1, 0)))
    side = (side if side.length > way.length * 0.1 else way.cross(Vector((1, 0, 0)))).normalized() * wide / 2
    up = side.cross(way).normalized() * wide * thick / 2
    rings = [[root.lerp(tip, t) + side * k, root.lerp(tip, t) + up * k, root.lerp(tip, t) - side * k, root.lerp(tip, t) - up * k] for t, k in (((0.45, 1.0),) if plain else ((0.24, 0.86), (0.60, 0.92)))]
    verts = [root, *(v for ring_ in rings for v in ring_), tip]
    if plain:
        return verts, [q for i in range(4) for q in ([0, 1 + i, 1 + (i + 1) % 4], [5, 1 + (i + 1) % 4, 1 + i])]
    return verts, [[0, 1 + i, 1 + (i + 1) % 4] for i in range(4)] + [[1 + i, 5 + i, 5 + (i + 1) % 4, 1 + (i + 1) % 4] for i in range(4)] + [[9, 5 + (i + 1) % 4, 5 + i] for i in range(4)]


def _leafy(v, t, w):
    """Yaprağın tonu: kenarı parlamaz, yalnızca kuytusu koyulur."""
    return 0.30 + 0.36 * t


def _touch(shape):
    """Şeklin önündeki yüzeyin y'sini veren işlev: üstüne çizilenler gömülmesin."""
    tree = BVHTree.FromPolygons([tuple(v) for v in shape[0]], shape[1])
    return lambda x, z: tree.ray_cast(Vector((x, -2, z)), Vector((0, 1, 0)))[0].y


# --- Mutfak ---

def ladles():
    p = Piece("peg_ladles", smooth=45)
    _rail(p)
    eye = lambda add, color: add(ring(0.015, 0.0048, (0, 0, -0.010), 10, (HALF, 0, 0), 5), color, "matte", 0.06)
    # Kepçe
    add = _hang(p, 0, 0.05)
    eye(add, "iron")
    add(tube([(0, 0, -0.024), (0, 0.004, -0.18), (0, 0.002, -0.36), (0, -0.012, -0.425)], [0.0065, 0.0075, 0.0085, 0.010], 6, 0.7), "iron", "matte", 0.06)
    add(turned([(0, -0.056), (0.034, -0.050), (0.062, -0.026), (0.074, 0.010), (0.077, 0.016), (0.070, 0.016), (0.056, -0.018), (0.030, -0.040), (0, -0.045)], 14, (0, -0.030, -0.445), (0.35, 0, 0)), "iron", "matte", 0.10)
    # Ağzı yenmiş tahta kaşık
    add = _hang(p, 1, -0.04)
    eye(add, "wood_light")
    add(tube([(0, 0, -0.022), (0, 0, -0.16), (0, 0, -0.310)], [0.009, 0.0085, 0.012], 7), "wood_light", "matte")
    add(turned([(0, -0.010), (0.034, -0.008), (0.050, 0.006), (0.051, 0.012), (0.044, 0.012), (0.026, 0.001), (0, -0.002)], 12, (0, 0.006, -0.372), (HALF, 0, 0), squash=(1.0, 1.42)), "wood_light", "matte")
    # Tava: içi odaya bakar
    add = _hang(p, 2)
    eye(add, "wood_dark")
    add(plate(smooth_outline([(-0.013, -0.022), (-0.017, -0.10), (-0.013, -0.17), (-0.018, -0.215), (0.018, -0.215), (0.013, -0.17), (0.017, -0.10), (0.013, -0.022)], 2), 0.020, 0.006, (0, 0.010, 0), centre=(0, -0.12)), "wood_dark", "matte", 0.10)
    add(box((0.044, 0.016, 0.060), (0, 0.001, -0.238), 0.005), "iron", "matte", 0.06)
    add(turned([(0, -0.016), (0.128, -0.016), (0.160, 0.018), (0.170, 0.022), (0.168, 0.030), (0.158, 0.028), (0.127, -0.004)], 22, (0, 0, -0.418), (HALF, 0, 0)), "iron", "matte", 0.08)
    add(turned([(0.129, -0.002), (0.118, -0.0065), (0, -0.0065)], 22, (0, 0, -0.418), (HALF, 0, 0)), "black", "matte", 0.06)
    for x, z in ((-0.034, 0.028), (0.034, 0.028)):  # isin içinde gülen iki göz
        add(orb((0.010, 0.0035, 0.014), (x, 0.0050, -0.418 + z), 7, 4), "iron", "matte", 0.18)
    add(tube([(0.046 * sin(a), 0.0050, -0.418 - 0.046 * cos(a) + 0.012) for a in (-0.9, -0.45, 0, 0.45, 0.9)], 0.0042, 5), "iron", "matte", 0.18)
    # Delikli spatula
    add = _hang(p, 3, 0.06)
    eye(add, "wood_light")
    add(tube([(0, 0, -0.022), (0, 0, -0.10), (0, 0, -0.190)], [0.010, 0.012, 0.010], 7), "wood_light", "matte")
    add(tube([(0, 0, -0.185), (0, 0.004, -0.24), (0, 0, -0.285)], [0.006, 0.006, 0.009], 6), "iron", "matte", 0.08)
    add(plate([(-0.038, -0.282), (-0.054, -0.305), (-0.058, -0.440), (-0.050, -0.452), (0.050, -0.452), (0.058, -0.440), (0.054, -0.305), (0.038, -0.282)], 0.008, 0.003, (0, 0.004, 0), centre=(0, -0.37)), "iron", "matte", 0.14)
    for x in (-0.028, 0.0, 0.028):
        add(plate([(x - 0.007, -0.425), (x + 0.007, -0.425), (x + 0.007, -0.318), (x - 0.007, -0.318)], 0.002, 0.0008, (0, -0.0042, 0), centre=(x, -0.37)), "black", "matte")
    # Oklava
    add = _hang(p, 4, -0.05)
    add(ring(0.018, 0.0036, (0, 0, -0.012), 10, (HALF, 0, 0), 4), "cream", "matte", -0.15)
    add(turned([(0, -0.028), (0.013, -0.031), (0.018, -0.046), (0.013, -0.076), (0.014, -0.092), (0, -0.092)], 10), "wood", "matte", 0.06)
    add(turned([(0, -0.090), (0.036, -0.090), (0.044, -0.098), (0.046, -0.24), (0.044, -0.392), (0.036, -0.400), (0, -0.400)], 12), "wood_light", "matte")
    add(turned([(0, -0.398), (0.014, -0.398), (0.013, -0.414), (0.018, -0.444), (0.013, -0.460), (0, -0.463)], 10), "wood", "matte", 0.06)
    return finish([p], floor=False, reach=0.10)


# --- Kiler ---

def _bunch(add, dice, green, tip, long=0.36, stems=8):
    """Baş aşağı kurutulan demet: bağı, sapları, yaprakları, ucunda çiçekleri."""
    add(tube([(0, 0, 0.004), (0.003, 0, -0.045)], 0.0055, 5), "wood_light", "matte", 0.05)
    add(turned([(0.010, -0.020), (0.019, -0.026), (0.016, -0.066), (0.022, -0.088), (0, -0.090)], 8), "green", "matte", -0.12)
    add(joined([ring(0.0185, 0.0052, (0, 0, z), 8, tube_sides=4) for z in (-0.060, -0.070)]), "cream", "matte", -0.10)
    for i in range(stems):
        lean, deep = (i - (stems - 1) / 2) * 0.115, dice.uniform(-0.16, 0.10)
        far = long * (1 - 0.45 * abs(lean)) * dice.uniform(0.90, 1.04)
        way = Vector((sin(lean), deep, -cos(lean)))
        at = lambda t: Vector((0, 0, -0.075)) + way * far * t + Vector((lean * 0.10 * t * t, 0, 0))
        add(tube([at(0), at(0.5), at(0.96)], [0.0042, 0.0034, 0.0022], 4), green, "matte", -0.16)
        for k in range(5):
            t, side = 0.34 + 0.115 * k, 1 if (k + i) % 2 else -1
            tip_at = at(t) + Vector((side * dice.uniform(0.030, 0.044), dice.uniform(-0.024, 0.010), -0.030))
            add(_leaf(at(t), tip_at, 0.026), green, "matte", dice.uniform(-0.06, 0.12), _leafy)
        if tip:
            for k in range(3):
                add(orb(0.0135 - 0.0022 * k, tuple(at(0.93 + 0.045 * k)), 5, 3), tip, "matte", 0.02 + 0.08 * k)
        else:
            add(_leaf(at(0.92), at(1.08), 0.030), green, "matte", 0.10, _leafy)


def herbs():
    p, dice = Piece("peg_herbs", smooth=50), random.Random(4)
    _rail(p)
    _bunch(_hang(p, 0, 0.03), dice, "green", "amethyst")
    _bunch(_hang(p, 2, -0.04), dice, "green", None, 0.34)
    # Soğan örgüsü
    add = _hang(p, 1)
    add(ring(0.016, 0.0055, (0, 0, -0.010), 9, (HALF, 0, 0), 5), "yellow", "matte", -0.14)
    for s in (0, 1):
        add(tube([(0.010 * sin(k * 1.25 + s * pi), 0.009 * cos(k * 1.25 + s * pi), -0.024 - 0.024 * k) for k in range(20)], 0.0085, 4), "yellow", "matte", -0.20 + 0.06 * s)
    for i in range(8):
        side = -1 if i % 2 else 1
        r, at = 0.045 + 0.005 * (i % 3), (side * 0.038, -0.014 - 0.012 * (i % 3), -0.112 - i * 0.057)
        color = "orange" if i % 3 else "pink"
        add(turned([(0, r * 1.42), (r * 0.13, r * 1.20), (r * 0.20, r * 0.92), (r * 0.62, r * 0.68, 0.05), (r, r * 0.05, 0.07), (r * 0.82, -r * 0.50, 0.06), (r * 0.32, -r * 0.84), (0, -r * 0.88)], 8, at, (0.25, side * 0.55, 0), lobes=4), color, "glaze", 0.02 * (i % 4))
        add(tube([Vector(at) + Vector((side * 0.02 * k + (k - 1) * 0.004, -0.010, -r * 0.84 - 0.010 * k)) for k in range(1, 3)], [0.004, 0.001], 4), "cream", "matte")
    # Sucuk dizisi iki kanca arasında sarkar.
    path = [Vector((PEGS[3] + (PEGS[4] - PEGS[3]) * t, -OUT, RAIL - 0.016 - sin(t * pi) * 0.42)) for t in (i / 7 for i in range(8))]
    for i, (a, b) in enumerate(zip(path, path[1:])):
        out = Vector((0, -0.010, 0)) + (a + b - path[0] - path[-1]).normalized() * 0.010
        p.add(wire([a, a.lerp(b, 0.12), a.lerp(b, 0.5) + out, a.lerp(b, 0.88), b], [0.005, 0.021, 0.031, 0.021, 0.005], 7, 2), "red_dark", "glaze", lift=0.06 + 0.05 * (i % 2))
        p.add(orb(0.0085, tuple(b), 5, 3), "cream", "matte", lift=-0.05)
    return finish([p], floor=False, reach=0.10)


# --- Girişler ve yatak odaları ---

def _hung_cloth(add, rows, color, back=0.010, lift=0.0):
    add(cloth(rows, (0, back, 0)), color, "matte", lift, lambda v, t, w: 0.20 + 0.62 * t + 0.10 * sin(v.x * 60))


def _scarf(add, x, foot, long, wide, front, stripes=(0.70, 0.80, 0.88, 0.96)):
    """Kancadan sarkan atkı ucu: ip renginde iki şerit ve saçak."""
    at = lambda q, t: (x + (foot - x) * t + q * wide / 2 * (1 + 0.10 * t), -front - 0.010 * sin(t * 5 + q) - 0.006 * cos(q * 4), 0.006 - long * t)
    cuts = [0.0] + list(stripes) + [1.0]
    for k, (a, b) in enumerate(zip(cuts, cuts[1:])):
        n = 5 if k == 0 else 1
        _hung_cloth(add, [[at(q, a + (b - a) * r / n) for q in (-1, -0.4, 0.4, 1)] for r in range(n + 1)], THREAD if k in (1, 3) else CLOTH)
    for k in range(6):
        q = -0.86 + 1.72 * k / 5
        top = Vector(at(q, 1.0)) + Vector((0, 0.005, 0.004))
        add(tube([top, top + Vector((0.002 * (k % 3 - 1), 0, -0.022)), top + Vector((0.006 * (k % 3 - 1), 0, -0.048))], [0.0052, 0.0048, 0.0062], 4), THREAD, "matte", 0.06)


def hats():
    p = Piece("peg_hats", smooth=50)
    _rail(p)
    add = _hang(p, 0)
    _scarf(add, -0.024, -0.052, 0.62, 0.090, 0.012)
    _scarf(add, 0.030, 0.052, 0.45, 0.086, 0.034)
    add(turned([(0.030, -0.046), (0.052, -0.040), (0.058, -0.010), (0.050, 0.020), (0.026, 0.026), (0, 0.026)], 10, (0, -0.012, 0), squash=(1.05, 0.72)), CLOTH, "matte", 0.04)
    # Hasır şapka, tepesi odaya bakar.
    put = lambda shape: placed(shape, (PEGS[1] + 0.05, -OUT - 0.018, RAIL - 0.075), (HALF - 0.26, 0, 0.10))
    brim = lambda a, q, z, k: (q * (1 + 0.035 * sin(a * 3 + 1)), z - 0.012 * (1 + sin(a * 2 + 0.6)) * (q > 0.12))
    p.add(put(turned([(0, 0.128), (0.040, 0.124), (0.072, 0.108), (0.088, 0.070), (0.094, 0.018), (0.140, 0.004), (0.190, 0.002), (0.196, -0.004), (0.188, -0.008), (0.130, -0.004), (0, -0.004)], 20, wave=brim)), "yellow", "matte", -0.10)
    for r, z in ((0.128, 0.0060), (0.160, 0.0035)):  # örgünün sıraları
        p.add(put(turned([(r, z - 0.004), (r + 0.007, z + 0.0035), (r + 0.015, z - 0.004)], 20, wave=brim)), "yellow", "matte", -0.24)
    p.add(put(band([(0.0915, 0.024), (0.0975, 0.024), (0.0945, 0.054), (0.0890, 0.054)], 20)), CLOTH, "matte", 0.02)
    for s in (-1, 1):  # fiyongu
        p.add(put(placed(orb((0.022, 0.010, 0.012), (s * 0.024, 0, 0), 7, 4), (0, -0.100, 0.040), (0, s * 0.35, 0))), CLOTH, "matte", 0.10)
    # Kapalı şemsiye, sapı kancada.
    add = _hang(p, 3, -0.03)
    add(wire([(0.010, 0, -0.105), (0.006, 0, -0.045), (0.020, 0, 0.006), (-0.004, 0, 0.022), (-0.022, 0, 0.002), (-0.021, 0, -0.026)], [0.0085, 0.0085, 0.009], 7, 3), "wood", "matte", 0.06)
    add(orb(0.0115, (-0.021, 0, -0.028), 6, 4), "wood", "matte", 0.12)
    fold = lambda a, q, z, k: (q * (1 + 0.16 * abs(cos(a * 4 + z * 5)) - 0.08), z)
    add(turned([(0.008, -0.098), (0.020, -0.104), (0.036, -0.122, 0.0), (0.050, -0.18), (0.046, -0.26), (0.036, -0.42), (0.018, -0.62), (0.008, -0.665), (0, -0.668)], 16, (0.010, 0, 0), wave=fold), CLOTH, "matte", 0.02)
    add(band([(0.050, -0.255), (0.058, -0.252), (0.057, -0.226), (0.050, -0.224)], 14, (0.010, 0, 0)), THREAD, "matte", 0.06)
    add(orb(0.0085, (0.010, -0.060, -0.239), 6, 4), "wood", "matte", 0.20)
    add(turned([(0.0065, -0.655), (0.0060, -0.700), (0.0035, -0.722), (0, -0.724)], 7, (0.010, 0, 0)), "iron", "matte", 0.10)
    # Ponponlu uyku külahı
    add = _hang(p, 4, 0.05)
    cone = [(0.004, -0.004, 0.012), (0.000, -0.006, -0.060), (0.004, -0.008, -0.130), (0.004, -0.010, -0.215)]
    radii = (0.016, 0.040, 0.062, 0.080)
    for k in range(3):  # iki renk şerit
        add(tube([cone[k], tuple(a + (b - a) * 0.5 for a, b in zip(cone[k], cone[k + 1])), cone[k + 1]], [radii[k], (radii[k] + radii[k + 1]) / 2 + 0.002, radii[k + 1]], 12, 0.62), "white" if k % 2 else CLOTH, "matte", 0.0)
    add(turned([(0.074, -0.018), (0.092, -0.014), (0.098, 0.004), (0.092, 0.024), (0.076, 0.026), (0, 0.020)], 14, (0.004, -0.010, -0.232), squash=(1, 0.66)), "white", "matte", 0.05)
    add(wire([(0.004, -0.004, 0.008), (0.030, -0.030, 0.010), (0.056, -0.044, -0.024), (0.066, -0.048, -0.070)], [0.015, 0.012, 0.007], 6, 2), CLOTH, "matte", 0.04)
    add(orb(0.030, (0.067, -0.048, -0.092), 8, 5), "white", "matte", 0.10)
    add(joined([orb(0.011, (0.067 + 0.027 * cos(k * 2.4) * (1 - abs(k - 6) / 9), -0.048 + 0.027 * sin(k * 2.4) * (1 - abs(k - 6) / 9), -0.092 + 0.0044 * (k - 6)), 5, 3) for k in range(13)]), "white", "matte", 0.14)
    return finish([p], floor=False, reach=0.10)


# --- Pano ---

def _sheet(p, x, z, w, h, tilt, draw, pin, seed=0):
    """Panoya iğnelenmiş, alt köşesi kıvrılmış kâğıt. draw(add) kâğıdın ortasına göre çizer."""
    put = lambda shape: placed(shape, (x, -0.020, z), (0, tilt, 0))
    curl = lambda u, v: -0.0035 - (0.030 * max(u + v - 1.0, 0) ** 1.4 if seed % 2 else 0.030 * max(v - u - 1.0, 0) ** 1.4)
    rows = [[(w * (u - 0.5), curl(2 * u - 1, 2 * v - 1), h * (0.5 - v)) for u in (0, 0.18, 0.40, 0.60, 0.82, 1.0)] for v in (0, 0.45, 0.70, 0.86, 1.0)]
    p.add(put(cloth(rows, (0, 0.003, 0))), "cream", "matte", lift=0.10, tones=lambda v, t, w_: 0.36 + 0.42 * t)
    draw(lambda shape, color, lift=0.0: p.add(put(shape), color, "matte", lift))
    p.add(put(placed(turned([(0.0, 0), (0.005, 0.0), (0.005, 0.010), (0.015, 0.013), (0.017, 0.020), (0.010, 0.026), (0, 0.027)], 9), (0, -0.002, h / 2 - 0.030), (HALF, 0, 0))), pin, "glaze", lift=0.06)


def _stroke(points, r=0.0052):
    return tube([(x, -0.0046, z) for x, z in points], r, 4, 0.45)


def _person(add, x, z, tall, color="black"):
    """Çöp adam; boyu ne kadar uzunsa o kadar gururlu."""
    hip, neck, r = z + tall * 0.36, z + tall * 0.70, max(tall * 0.020, 0.0042)
    add(joined([_stroke(q, r) for q in ([(x - tall * 0.13, z), (x, hip), (x, neck)], [(x + tall * 0.13, z), (x, hip)], [(x - tall * 0.17, neck - tall * 0.16), (x, neck - tall * 0.05), (x + tall * 0.17, neck + tall * 0.02)])]), color)
    add(placed(ring(tall * 0.115, r, (0, 0, 0), 10, (HALF, 0, 0), 4), (x, -0.0046, neck + tall * 0.135), (0, 0, 0), (1, 0.5, 1)), color)


def sheets():
    p = Piece("peg_sheets", smooth=45)
    p.add(box((1.32, BRICK + 0.016, 0.80), (0, (BRICK - 0.016) / 2, 2.14), 0), "wood_light", "matte", lift=0.02)
    p.add(moulding(1.40, 0.88, [(0.0, 0.006 - BRICK), (0.0, 0.024), (0.010, 0.036), (0.028, 0.038), (0.046, 0.030), (0.054, 0.014), (0.054, 0.006 - BRICK)], (0, 0, 1.70)), "wood", "matte", lift=0.02)
    for x, z in ((-0.67, 1.73), (0.67, 1.73), (-0.67, 2.55), (0.67, 2.55)):
        p.add(orb((0.012, 0.007, 0.012), (x, -0.0385, z), 7, 4), "iron", "matte", lift=0.16)

    def grown(add):  # ev sahibi kimin büyüdüğünü çizmeye çalışmış
        _person(add, -0.115, -0.19, 0.12)
        _person(add, 0.065, -0.19, 0.31)
        add(_stroke([(-0.115, 0.0), (-0.115, 0.115)], 0.0070), "orange")
        add(_stroke([(-0.150, 0.080), (-0.115, 0.122), (-0.080, 0.080)], 0.0070), "orange")

    def lines(count, wide):
        def draw(add):
            for i in range(count):
                z, long = (count - 1) * 0.024 - i * 0.048 - 0.016, wide * (0.60 if i == count - 1 else 1 - 0.07 * (i % 3))
                add(_stroke([(-wide / 2 + long * t, z + 0.0035 * sin(t * 19 + i * 2)) for t in (k / 6 for k in range(7))], 0.0044), "black", 0.10)
        return draw

    def bag(add):  # üstü çizili çuval
        add(plate(smooth_outline([(-0.022, 0.030), (-0.066, -0.022), (-0.070, -0.078), (-0.034, -0.104), (0.034, -0.104), (0.070, -0.078), (0.066, -0.022), (0.022, 0.030)], 2), 0.003, 0.001, (0, -0.0034, 0), centre=(0, -0.05)), "wood", 0.0)
        add(plate([(-0.040, 0.062), (-0.016, 0.026), (0.016, 0.026), (0.040, 0.062), (0.010, 0.052), (-0.010, 0.054)], 0.003, 0.001, (0, -0.0052, 0), centre=(0, 0.045)), "wood", 0.0)
        for s in (-1, 1):
            add(tube([(-0.105 * s, -0.0095, -0.13), (0.105 * s, -0.0095, 0.085)], 0.0085, 5, 0.5), "orange")

    def plan(add):  # tuzak planı: peynire giden ok
        add(plate([(0.026, -0.052), (0.092, -0.052), (0.092, -0.010), (0.026, -0.030)], 0.003, 0.001, (0, -0.0036, 0), centre=(0.06, -0.036)), "yellow")
        add(_stroke([(-0.092, 0.020), (-0.048, 0.030), (-0.022, 0.0), (0.008, -0.024)], 0.0058), "orange")
        add(_stroke([(-0.018, -0.030), (0.010, -0.026), (0.010, 0.002)], 0.0058), "orange")

    _sheet(p, -0.38, 2.155, 0.40, 0.53, 0.05, grown, CLOTH, 1)
    _sheet(p, 0.055, 2.275, 0.31, 0.38, -0.06, lines(6, 0.23), THREAD, 0)
    _sheet(p, 0.430, 2.115, 0.30, 0.38, 0.05, bag, "orange", 1)
    _sheet(p, 0.045, 1.905, 0.30, 0.22, 0.08, plan, CLOTH, 0)
    pins = [(-0.38 + 0.0125, 2.155 + 0.235), (0.055 - 0.0096, 2.275 + 0.160), (0.430 + 0.008, 2.115 + 0.160)]
    for a, b in zip(pins, pins[1:]):  # iğneden iğneye gerilmiş ip
        p.add(wire([(a[0], -0.036, a[1]), ((a[0] + b[0]) / 2, -0.036, (a[1] + b[1]) / 2 - 0.022), (b[0], -0.036, b[1])], 0.0032, 4, 4), THREAD, "matte", lift=0.05)
    return finish([p], floor=False, reach=0.10)


# --- Aletler ---

def tools():
    p = Piece("peg_tools", smooth=42)
    _rail(p)
    # İp kangalı
    add = _hang(p, 0)
    for k in range(4):
        r = 0.150 - 0.013 * (k % 2) - 0.004 * k
        add(ring(r, 0.0120, (0.004 * (k % 3 - 1), 0.014 - 0.018 * k, -r * 1.18 - 0.004), 18, (HALF, 0.10 * (k - 1.5), 0), 5, (1.0, 1.18)), "wood_light", "matte", 0.02 + 0.05 * (k % 2))
    add(joined([ring(0.038, 0.0095, (0.0, -0.012, -0.300 - 0.019 * k), 10, (0, 0.1, 0), 5, (0.55, 1.0)) for k in range(3)]), "wood_light", "matte", 0.10)
    # Anahtar
    add = _hang(p, 1, 0.05)
    add(ring(0.0170, 0.0060, (0, 0, -0.012), 10, (HALF, 0, 0), 5), "iron", "matte", 0.08)
    jaw = [(-0.012, -0.030), (-0.013, -0.225), (-0.034, -0.250), (-0.036, -0.290), (-0.018, -0.312), (-0.015, -0.272), (0.010, -0.268), (0.022, -0.306), (0.038, -0.282), (0.034, -0.246), (0.013, -0.225), (0.012, -0.030)]
    add(plate(jaw, 0.014, 0.004, (0, 0.007, 0), centre=(0, -0.20)), "iron", "matte", 0.10)
    # El testeresi: burnu aşağıda
    add = _hang(p, 2)
    teeth = [(0.056 - 0.028 * k / 12 + (0.013 if j else 0.0), -0.165 - 0.036 * (k + (0.62 if j else 0))) for k in range(12) for j in (0, 1)]
    add(plate(([(-0.056, -0.130), (-0.030, -0.612), (0.022, -0.612)] + teeth[::-1] + [(0.056, -0.130)]), 0.005, 0.0015, (0, 0.0025, 0), centre=(0, -0.33)), "steel", "matte", -0.06)
    add(wire([(-0.036, 0, -0.152), (-0.052, 0, -0.078), (-0.034, 0, -0.012), (0.012, 0, -0.006), (0.046, 0, -0.034), (0.034, 0, -0.082), (0.052, 0, -0.150), (0.010, 0, -0.166)], [0.0165, 0.0155, 0.0150, 0.0165, 0.0170, 0.0150, 0.0165, 0.0165], 8, 3, True), "wood", "matte", 0.04)
    for x, z in ((-0.036, -0.150), (0.040, -0.146)):
        add(orb((0.0075, 0.004, 0.0075), (x, -0.0165, z), 6, 4), "iron", "matte", 0.25)
    # Nal
    add = _hang(p, 3, 0.08, (0, 0, -0.052))
    arc = lambda r, k, squash: (r * sin(-2.45 + 4.9 * k / 12) * squash, r * cos(-2.45 + 4.9 * k / 12))
    shoe = [arc(0.100, k, 0.88) for k in range(13)] + [arc(0.060, k, 0.84) for k in range(12, -1, -1)]
    add(_strip(shoe, 13, 0.018, 0.004), "iron", "matte", 0.06)
    add(joined([orb((0.0055, 0.0030, 0.0080), (arc(0.081, k, 0.86)[0], -0.0195, arc(0.081, k, 0.86)[1]), 6, 3) for k in (1.5, 3.2, 4.9, 7.1, 8.8, 10.5)]), "black", "matte")
    # Çekiç, başı kancanın üstünde
    add = _hang(p, 4, -0.04)
    add(turned([(0, 0.010), (0.013, 0.008), (0.014, -0.10), (0.013, -0.24), (0.018, -0.34), (0.019, -0.43), (0.013, -0.452), (0, -0.454)], 9, squash=(1.05, 0.80)), "wood", "matte", 0.04)
    add(box((0.060, 0.042, 0.050), (0, 0, -0.024), 0.008), "iron", "matte", 0.10)
    add(turned([(0.017, 0.028), (0.016, 0.048), (0.026, 0.056), (0.027, 0.078), (0.021, 0.084), (0, 0.084)], 10, (0, 0, -0.024), (0, HALF, 0)), "iron", "matte", 0.12)
    for y in (-0.011, 0.011):  # çatal ucu
        add(wire([(-0.026, y * 0.8, -0.020), (-0.058, y, -0.022), (-0.088, y * 1.5, -0.048)], [0.012, 0.010, 0.005], 6, 2), "iron", "matte", 0.12)
    return finish([p], floor=False, reach=0.10)


def _strip(outline, n, thick, edge):
    """İki kenarı eşit sayıda köşeli açık şerit (nal, hilal): önü -Y'de, kenarı pahlı."""
    outer, inner = outline[:n], outline[n:][::-1]
    verts, faces = [], []
    for (ox, oz), (ix, iz) in zip(outer, inner):
        a, b = Vector((ox, 0, oz)), Vector((ix, 0, iz))
        slip, front = (b - a).normalized() * edge, Vector((0, -thick, 0))
        verts += [a, a + front * (1 - edge / thick), a + slip + front, b - slip + front, b + front * (1 - edge / thick), b]
    for k in range(n - 1):
        faces += [[6 * k + i, 6 * k + (i + 1) % 6, 6 * k + 6 + (i + 1) % 6, 6 * k + 6 + i] for i in range(6)]
    return verts, faces + [list(range(6))[::-1], list(range(6 * n - 6, 6 * n))]


# --- Av hatırası ---

def antlers():
    """Tahtadan oyulmuş, atkılı, uyuyan geyik başı."""
    p = Piece("peg_antlers", smooth=55)
    shield = smooth_outline([(-0.19, 2.33), (0.0, 2.385), (0.19, 2.33), (0.215, 2.10), (0.12, 1.905), (0.0, 1.835), (-0.12, 1.905), (-0.215, 2.10)], 2)
    small = [(x * 0.84, 2.115 + (z - 2.115) * 0.84) for x, z in shield]
    p.add(plate(shield, BRICK + 0.030, 0.012, (0, BRICK, 0), centre=(0, 2.115)), "wood_dark", "matte", lift=0.04)
    p.add(plate(small, 0.016, 0.008, (0, -0.028, 0), centre=(0, 2.115)), "wood", "matte")
    # Boyun, baş ve burun
    p.add(tube([(0, -0.030, 2.030), (0, -0.090, 2.075), (0, -0.130, 2.150)], [0.100, 0.082, 0.066], 12, 1.10), "wood_light", "matte")
    p.add(orb((0.082, 0.088, 0.092), (0, -0.142, 2.185), 12, 8), "wood_light", "matte", lift=0.02)
    p.add(tube([(0, -0.150, 2.175), (0, -0.195, 2.140), (0, -0.232, 2.105)], [0.066, 0.054, 0.046], 12, 0.90), "wood_light", "matte")
    p.add(orb((0.050, 0.030, 0.042), (0, -0.236, 2.102), 10, 6), "cream", "matte", lift=-0.10)
    p.add(orb((0.027, 0.018, 0.019), (0, -0.258, 2.122), 9, 5), "black", "glaze", lift=0.06)
    p.add(tube([(0.024 * sin(a), -0.262 + 0.010 * abs(a), 2.092 - 0.010 * cos(a)) for a in (-1.4, -0.7, 0, 0.7, 1.4)], 0.0032, 4), "wood_dark", "matte")
    for s in (-1, 1):
        p.add(tube([(s * (0.052 + 0.022 * sin(a) * 0.9), -0.204 + 0.014 * abs(a - 0.2) - 0.004, 2.192 - 0.014 * cos(a)) for a in (-1.3, -0.65, 0, 0.65, 1.3)], 0.0042, 5), "wood_dark", "matte", lift=-0.10)
        p.add(orb((0.014, 0.006, 0.010), (s * 0.058, -0.206, 2.150), 7, 4), "pink", "matte", lift=0.02)
        ear = [(s * 0.060, -0.118, 2.232), (s * 0.100, -0.120, 2.262), (s * 0.142, -0.126, 2.258), (s * 0.176, -0.130, 2.232)]
        p.add(wire(ear, [0.012, 0.028, 0.026, 0.003], 7, 2, squash=0.5), "wood_light", "matte", lift=0.04)
        p.add(wire([(a, b - 0.012, c) for a, b, c in ear[1:]], [0.010, 0.014, 0.002], 6, 2, squash=0.4), "pink", "matte", lift=-0.04)
        # Boynuz: ana dal ve üç çatal
        main = [(s * 0.034, -0.118, 2.262), (s * 0.085, -0.098, 2.335), (s * 0.205, -0.080, 2.395), (s * 0.300, -0.085, 2.500), (s * 0.318, -0.100, 2.620), (s * 0.270, -0.112, 2.715)]
        p.add(wire(main, [0.021, 0.021, 0.019, 0.017, 0.013, 0.004], 7, 3), "cream", "matte", lift=-0.05)
        p.add(turned([(0.022, -0.008), (0.029, 0.0), (0.022, 0.009)], 8, (s * 0.036, -0.117, 2.268), (0, s * 0.45, 0)), "cream", "matte", lift=0.06)
        for root, tip in ((main[1], (s * 0.070, -0.112, 2.470)), (main[2], (s * 0.176, -0.104, 2.555)), (main[3], (s * 0.415, -0.110, 2.600))):
            mid = tuple((a + b) / 2 + (0.014 * s if k == 0 else 0.0) for k, (a, b) in enumerate(zip(root, tip)))
            p.add(wire([root, mid, tip], [0.015, 0.012, 0.003], 6, 2), "cream", "matte", lift=0.0)
    # Boynundaki atkı
    p.add(placed(turned([(0.086, -0.022), (0.106, -0.014), (0.110, 0.008), (0.100, 0.026), (0.080, 0.028)], 16, squash=(1.0, 0.86)), (0, -0.092, 2.062), (0.62, 0, 0)), CLOTH, "matte", lift=0.02)
    add = lambda shape, color, kind="matte", lift=0.0, tones=None: p.add(placed(shape, (0.050, -0.120, 2.030)), color, kind, lift, tones)
    _scarf(add, 0.0, 0.026, 0.235, 0.070, 0.022, (0.55, 0.70, 0.80, 0.94))
    p.add(orb((0.034, 0.026, 0.030), (0.050, -0.150, 2.030), 9, 5), CLOTH, "matte", lift=0.05)
    p.add(plate([(-0.052, 1.888), (0.052, 1.888), (0.052, 1.918), (-0.052, 1.918)], 0.006, 0.003, (0, -0.042, 0), centre=(0, 1.903)), "copper", "matte", lift=0.04)
    return finish([p], floor=False, reach=0.12)


def big_fish():
    """Levhaya çakılmış, kendine şaşan balık."""
    p = Piece("peg_big_fish", smooth=55)
    oval = [(x, 2.12 + z) for x, z in circle(0.56, 28, squash=0.46)]
    p.add(plate(oval, BRICK + 0.030, 0.012, (0, BRICK, 0), centre=(0, 2.12)), "wood_dark", "matte", lift=0.04)
    p.add(plate([(x * 0.90, 2.12 + (z - 2.12) * 0.86) for x, z in oval], 0.014, 0.007, (0, -0.028, 0), centre=(0, 2.12)), "wood", "matte")
    body = smooth_outline([(-0.430, 2.130), (-0.350, 2.215), (-0.170, 2.280), (0.060, 2.255), (0.240, 2.165), (0.320, 2.140), (0.320, 2.100), (0.240, 2.080), (0.060, 2.010), (-0.170, 1.975), (-0.350, 2.045)][::-1], 2)
    skin = placed(domed(body, 0.014, 0.090, (-0.10, 2.125)), (0, -0.040, 0))
    front = _touch(skin)
    p.add(skin, "teal", "glaze", tones=lambda v, t, w: 0.30 + 0.22 * t + 1.35 * max(2.105 - v.z, 0) ** 0.8 + 0.10 * sin(v.x * 34) * (v.z > 2.13))
    for row in range(3):  # pullar: üç sıra yarım ay
        for k in range(7 - row):
            x, z = -0.165 + 0.062 * k + 0.031 * (row % 2), 2.205 - 0.040 * row - 0.008 * k
            arc_ = [(x + 0.019 * cos(a), z + 0.019 * sin(a)) for a in (pi / 2, pi * 0.75, pi, pi * 1.25, pi * 1.5)][::-1]
            p.add(tube([(u, front(u, v) - 0.0012, v) for u, v in arc_], 0.0042, 4), "blue_dark", "matte", lift=0.12)
    p.add(plate(smooth_outline([(0.285, 2.120), (0.460, 2.275), (0.480, 2.255), (0.425, 2.125), (0.475, 1.985), (0.455, 1.965)][::-1], 2), 0.030, 0.012, (0, -0.036, 0), centre=(0.40, 2.12)), "blue", "glaze", lift=-0.04)
    p.add(plate(smooth_outline([(-0.200, 2.262), (-0.080, 2.375), (0.010, 2.350), (0.110, 2.232)][::-1], 2), 0.026, 0.010, (0, -0.040, 0), centre=(-0.04, 2.30)), "blue", "glaze", lift=-0.04)
    p.add(placed(plate(smooth_outline([(0.0, 0.016), (0.130, 0.040), (0.118, -0.012), (0.085, -0.055), (0.0, -0.020)][::-1], 2), 0.014, 0.006, centre=(0.07, 0)), (-0.085, -0.134, 2.090), (0, 0, -0.34)), "blue", "glaze", lift=0.02)
    p.add(orb((0.038, 0.026, 0.038), (-0.305, -0.108, 2.165), 11, 7), "white", "glaze", lift=0.08)
    p.add(orb((0.017, 0.010, 0.017), (-0.308, -0.131, 2.165), 9, 5), "black", "glaze")
    p.add(orb(0.006, (-0.302, -0.140, 2.173), 5, 3), "white", "glaze", lift=0.2)
    p.add(placed(ring(0.024, 0.0095, (0, 0, 0), 12, (HALF, 0, 0.50), 6), (-0.424, -0.075, 2.128)), "orange", "glaze", lift=0.04)  # açık kalmış ağzı
    p.add(orb((0.020, 0.010, 0.020), (-0.420, -0.070, 2.128), 8, 5), "black", "matte")
    p.add(plate([(-0.10, 1.905), (0.10, 1.905), (0.10, 1.945), (-0.10, 1.945)], 0.006, 0.003, (0, -0.041, 0), centre=(0, 1.925)), "copper", "matte", lift=0.06)
    return finish([p], floor=False, reach=0.12)


# --- Çocuk odası ---

def bunting():
    p = Piece("peg_bunting", smooth=45)
    path = lambda t: Vector((-1.06 + 2.12 * t, -0.030 - 0.010 * sin(t * pi), 2.665 - 0.33 * sin(t * pi) ** 0.9))
    p.add(tube([path(k / 16) for k in range(17)], 0.0075, 5), "cream", "matte", lift=-0.16)
    colors = (CLOTH, "cream", THREAD, "pink")
    for i in range(9):
        a, b = path((i + 0.62) / 9.6), path((i + 1.44) / 9.6)
        down = Vector((-(b - a).z, 0, (b - a).x)).normalized() * -0.215
        rows = [[a.lerp(b, u) * (1 - v) + (a.lerp(b, 0.5) + down) * v + Vector((0, -0.012 * sin(u * pi) * (1 - v) - 0.012 * v * sin(i * 1.7) - 0.010, 0)) if v < 1 else
                 a.lerp(b, 0.5 + (u - 0.5) * 0.06) + down + Vector((0, -0.012 * sin(i * 1.7) - 0.010, 0)) for u in (0, 0.33, 0.67, 1.0)] for v in (0, 0.45, 1.0)]
        p.add(cloth(rows, (0, 0.007, 0)), colors[i % 4], "matte", tones=lambda v, t, w: 0.26 + 0.50 * t + 0.06 * sin(v.x * 40))
        # Bayrağın ipe katlanan kenarı ve ucundaki boncuk
        p.add(tube([a + Vector((0, -0.006, 0)), a.lerp(b, 0.5) + Vector((0, -0.009, 0)), b + Vector((0, -0.006, 0))], 0.0125, 6), colors[i % 4], "matte", lift=0.08)
        p.add(orb(0.0115, tuple(rows[-1][1] + Vector((0, 0.003, -0.006))), 6, 4), colors[(i + 1) % 4], "matte", lift=0.10)
    for t, s in ((0.0, -1), (1.0, 1)):
        x, y, z = path(t)
        p.add(tube([(x, BRICK, z), (x, -0.036, z)], 0.010, 6), "iron", "matte", lift=0.05)
        p.add(orb((0.020, 0.010, 0.020), (x, -0.042, z), 8, 4), "iron", "matte", lift=0.14)
        for q in (-1, 1):  # fiyonk
            p.add(placed(orb((0.040, 0.012, 0.021), (q * 0.040, 0, 0), 8, 5), (x, -0.050, z - 0.012), (0, q * 0.38, 0)), CLOTH, "matte", lift=0.06)
            p.add(cloth([[(x + q * (0.006 + 0.034 * v) + u * 0.012 * (1 + v * 0.4), -0.050 - 0.004 * sin(v * 5), z - 0.018 - 0.115 * v) for u in (-1, 1)] for v in (0, 0.5, 1)], (0, 0.006, 0)), CLOTH, "matte", lift=0.0)
        p.add(orb(0.015, (x, -0.060, z - 0.012), 7, 4), CLOTH, "matte", lift=0.12)
    return finish([p], floor=False, reach=0.10)


# --- Kulis: makyaj aynası ve peruklar ---

def mirror():
    """Çevresi ampullü ayna. Camın önündeki yansıma `MirrorGlass`tır; çerçeve onunla birlikte 0,16 radyan öne eğilir."""
    p = Piece("peg_mirror", smooth=50)
    lean = lambda shape: placed(placed(shape, (0, 0, -1.66)), (0, 0, 1.66), (0.16, 0, 0))
    p.add(joined([box((0.036, BRICK + 0.115, 0.036), (x, (BRICK - 0.115) / 2, 2.40), 0.006) for x in (-0.34, 0.34)]), "wood_dark", "matte")
    p.add(lean(box((0.98, 0.034, 0.90), (0, -0.007, 2.12), 0.006)), "wood_dark", "matte", lift=0.04)
    p.add(lean(moulding(1.02, 0.94, [(0.0, -0.012), (0.0, 0.030), (0.012, 0.042), (0.030, 0.040), (0.040, 0.026)], (0, 0, 1.65))), CLOTH, "matte", lift=0.0)
    p.add(lean(moulding(0.768, 0.748, [(0.0, 0.020), (0.0, 0.040), (0.008, 0.047), (0.020, 0.044), (0.024, 0.030)], (0, 0, 1.756))), "copper", "matte", lift=0.04)
    p.add(lean(plate([(-0.362, 1.778), (0.362, 1.778), (0.362, 2.482), (-0.362, 2.482)], 0.012, 0.002, (0, -0.022, 0), centre=(0, 2.13))), "blue", "glaze", lift=0.16)
    bulbs = [(s * 0.435, 1.84 + 0.195 * k) for s in (-1, 1) for k in range(4)] + [(x, 2.538) for x in (-0.21, 0.0, 0.21)]
    for x, z in bulbs:
        p.add(lean(turned([(0.030, 0.022), (0.030, 0.034), (0.020, 0.040), (0, 0.040)], 9, (x, 0, z), (HALF, 0, 0))), "copper", "matte", lift=0.0)
        p.add(lean(orb(0.034, (x, -0.062, z), 9, 6)), "yellow", "glaze", lift=0.24)
    _shelf(p, 1.62, 0.54, 0.17)
    # Pudra kutusu, kapağı yanında; ponponu üstünde
    p.add(turned([(0, 0), (0.056, 0), (0.062, 0.008), (0.062, 0.044), (0.056, 0.048), (0, 0.040)], 14, (-0.30, -0.100, 1.62)), "pink", "glaze", lift=0.04)
    p.add(orb((0.044, 0.044, 0.026), (-0.300, -0.100, 1.672), 10, 6), "white", "matte", lift=0.08)
    p.add(orb(0.0125, (-0.300, -0.100, 1.704), 7, 4), CLOTH, "matte", lift=0.10)
    p.add(turned([(0.060, 0), (0.066, 0.004), (0.066, 0.016), (0.054, 0.024), (0, 0.030)], 14, (-0.176, -0.118, 1.62)), "pink", "glaze", lift=0.04)
    p.add(plate(heart(0.022), 0.004, 0.002, (-0.176, -0.118, 1.655), (-HALF, 0, 0)), "white", "matte", lift=0.1)
    # Fırça bardağı
    p.add(turned([(0, 0), (0.032, 0), (0.034, 0.006), (0.041, 0.088), (0.043, 0.094), (0.037, 0.092), (0.031, 0.020), (0, 0.016)], 12, (0.10, -0.095, 1.62)), "teal", "glaze", lift=0.08)
    for k, (dx, dy) in enumerate(((-0.055, 0.012), (0.006, -0.010), (0.060, 0.010))):
        foot, top = Vector((0.10 + dx * 0.15, -0.095, 1.640)), Vector((0.10 + dx, -0.095 + dy, 1.790 + 0.016 * (k % 2)))
        p.add(tube([foot, top], 0.0055, 5), "wood", "matte")
        p.add(tube([top, top.lerp(foot, -0.10)], [0.0085, 0.0090], 7), "copper", "matte")
        p.add(wire([top.lerp(foot, -0.09), top.lerp(foot, -0.20), top.lerp(foot, -0.34)], [0.010, 0.019, 0.004], 8, 2), ("pink", "orange", "white")[k], "matte", lift=0.06)
    # Ruj
    p.add(turned([(0, 0), (0.024, 0), (0.025, 0.004), (0.025, 0.050), (0.019, 0.052), (0.019, 0.076), (0.016, 0.078)], 10, (0.34, -0.095, 1.62)), "black", "glaze", lift=0.12)
    p.add(turned([(0.0158, 0.074), (0.0158, 0.108), (0.0120, 0.124), (0, 0.130)], 10, (0.34, -0.095, 1.62)), "ruby", "glaze", lift=0.06)
    return finish([p], floor=False, reach=0.10)


def _head(p, x, shelf):
    """Peruğun oturduğu, uyuyan yüzlü tahta baş."""
    p.add(turned([(0, 0), (0.078, 0), (0.082, 0.010), (0.070, 0.020), (0.030, 0.030), (0.028, 0.094), (0, 0.094)], 12, (x, -0.13, shelf)), "wood_dark", "matte")
    p.add(turned([(0, 0.082), (0.036, 0.086), (0.062, 0.122), (0.086, 0.190), (0.094, 0.250), (0.080, 0.312), (0, 0.345)], 14, (x, -0.13, shelf), squash=(0.94, 1.0)), "wood_light", "matte")
    for s in (-1, 1):
        p.add(tube([(x + s * 0.034 + 0.016 * sin(a), -0.212 + 0.006 * abs(a) + 0.006, shelf + 0.226 - 0.009 * cos(a)) for a in (-1.2, -0.6, 0, 0.6, 1.2)], 0.0036, 4), "wood_dark", "matte", lift=-0.12)
        p.add(orb((0.012, 0.005, 0.008), (x + s * 0.048, -0.204, shelf + 0.196), 6, 4), "pink", "matte")
    p.add(orb((0.010, 0.012, 0.012), (x, -0.224, shelf + 0.202), 6, 4), "wood_light", "matte", lift=0.10)
    p.add(tube([(x + 0.012 * sin(a), -0.205, shelf + 0.172 - 0.006 * cos(a)) for a in (-1.2, 0, 1.2)], 0.0032, 4), "wood_dark", "matte", lift=-0.12)


def wigs():
    p, dice, shelf = Piece("peg_wigs", smooth=60), random.Random(6), 1.72
    _shelf(p, shelf, 0.66, 0.24)
    for x in (-0.42, 0.0, 0.42):
        _head(p, x, shelf)
    # Pudralı bukleler: yanlarda yatay rulolar, arkada kurdele
    x = -0.42
    p.add(orb((0.112, 0.104, 0.092), (x, -0.112, shelf + 0.318), 14, 8), "white", "matte", lift=0.0)
    for k in range(5):  # öne taranmış saç
        a = (k - 2) * 0.40
        p.add(wire([(x + 0.030 * sin(a), -0.120, shelf + 0.412), (x + 0.085 * sin(a), -0.200, shelf + 0.372), (x + 0.104 * sin(a), -0.205, shelf + 0.300)], [0.010, 0.022, 0.012], 7, 2), "white", "matte", lift=0.06)
    for s in (-1, 1):
        for k in range(3):
            z = shelf + 0.284 - 0.062 * k
            p.add(turned([(0.016, -0.046), (0.032, -0.044), (0.036, 0.0), (0.032, 0.044), (0.016, 0.046), (0.013, 0.030), (0, 0.030)], 8, (x + s * (0.108 - 0.004 * k), -0.118, z), (HALF, 0, 0)), "white", "matte", lift=0.04)
            p.add(turned([(0.020, 0.036), (0.012, 0.050), (0, 0.050)], 8, (x + s * (0.108 - 0.004 * k), -0.118, z), (HALF, 0, 0)), "white", "matte", lift=-0.14)
    for q in (-1, 1):
        p.add(placed(orb((0.034, 0.012, 0.020), (q * 0.034, 0, 0), 8, 5), (x, -0.158, shelf + 0.424), (0.5, q * 0.3, 0)), CLOTH, "matte", lift=0.05)
    p.add(orb(0.014, (x, -0.170, shelf + 0.424), 7, 4), CLOTH, "matte", lift=0.12)
    # Kızıl kıvırcık
    for k in range(26):
        z = 1 - 1.15 * (k + 0.5) / 26
        a, r = k * 2.39996, (1 - z * z) ** 0.5
        way = Vector((cos(a) * r, sin(a) * r, z))
        if way.y < -0.42 and way.z < 0.28:
            continue
        p.add(orb(0.045 + 0.008 * dice.random(), tuple(Vector((0, -0.112, shelf + 0.292)) + Vector((way.x * 0.108, way.y * 0.092, way.z * 0.104))), 6, 4), "orange", "matte", lift=dice.uniform(-0.12, 0.06))
    # Kule gibi topuz: içine bir kuş yuva yapmış
    x = 0.42
    tier = [(0.0, 0.250), (0.106, 0.252), (0.118, 0.285), (0.112, 0.330), (0.116, 0.360), (0.106, 0.420), (0.108, 0.452), (0.094, 0.520), (0.094, 0.548), (0.074, 0.610), (0.050, 0.640), (0, 0.640)]
    p.add(turned([(r, z, 0.10 if 0 < k < 10 else 0.0) for k, (r, z) in enumerate(tier)], 20, (x, -0.112, shelf), lobes=10, twist=3.0), "blue_dark", "matte", lift=0.06)
    for k, (r, z) in enumerate(((0.119, 0.345), (0.110, 0.438), (0.097, 0.534))):
        p.add(ring(r, 0.0085, (x, -0.112, shelf + z), 18, (0.06 * (k - 1), 0.10 * (k - 1), 0), 5), "blue_dark", "matte", lift=0.22)
    p.add(orb(0.012, (x + 0.076, -0.190, shelf + 0.440), 7, 4), THREAD, "matte", lift=0.12)
    p.add(orb(0.012, (x - 0.066, -0.190, shelf + 0.345), 7, 4), THREAD, "matte", lift=0.12)
    p.add(turned([(0, 0.0), (0.040, 0.004), (0.054, 0.022), (0.050, 0.032), (0.036, 0.018), (0, 0.012)], 11, (x, -0.112, shelf + 0.634)), "wood_light", "matte", lift=-0.05)
    p.add(orb((0.026, 0.032, 0.026), (x, -0.112, shelf + 0.668), 8, 6), "yellow", "matte", lift=0.02)
    p.add(orb(0.019, (x, -0.136, shelf + 0.698), 8, 6), "yellow", "matte", lift=0.08)
    p.add(turned([(0.007, 0), (0, 0.014)], 5, (x, -0.153, shelf + 0.697), (HALF, 0, 0)), "orange", "matte", lift=0.05)
    p.add(joined([orb(0.0034, (x + s * 0.010, -0.151, shelf + 0.704), 5, 3) for s in (-1, 1)]), "black", "glaze")
    return finish([p], floor=False, reach=0.12)


# --- Harita odası ---

def maps():
    p = Piece("peg_map", smooth=45)
    wave = lambda x, z: -0.012 - 0.0045 * sin(x * 5.2 + 1.0) * (1 - abs(z - 2.07) / 0.6)
    for z in (1.600, 2.545):
        p.add(turned([(0, -0.775), (0.016, -0.772), (0.024, -0.752), (0.013, -0.735), (0.018, -0.722), (0.019, 0.722), (0.013, 0.735), (0.024, 0.752), (0.016, 0.772), (0, 0.775)], 9, (0, -0.018, z), (0, HALF, 0)), "wood_dark", "matte", lift=0.06)
        p.add(joined([box((0.034, BRICK + 0.006, 0.030), (x, BRICK / 2 - 0.006, z), 0) for x in (-0.60, 0.60)]), "wood_dark", "matte")
    xs, zs = [-0.72 + 1.44 * k / 12 for k in range(13)], [2.530, 2.30, 2.07, 1.84, 1.615]
    p.add(cloth([[(x, wave(x, z), z) for x in xs] for z in zs], (0, 0.004, 0)), "cream", "matte", lift=-0.04)
    inner = [-0.672 + 1.344 * k / 12 for k in range(13)]
    p.add(cloth([[(x, wave(x, z) - 0.003, z) for x in inner] for z in (2.478, 2.30, 2.07, 1.84, 1.667)], (0, 0.002, 0)), "teal", "matte", tones=lambda v, t, w: 0.74 + 0.10 * sin(v.x * 9 + v.z * 14))

    def lay(outline, color, up, lift=0.0, thick=0.003):
        centre = [sum(q[k] for q in outline) / len(outline) for k in (0, 1)]
        verts, faces = plate(outline, thick, thick * 0.4, centre=centre)
        p.add(([Vector((v.x, v.y + wave(v.x, v.z) - up, v.z)) for v in verts], faces), color, "matte", lift)

    def line(points, r, color, up, lift=0.0):
        p.add(tube([(x, wave(x, z) - up, z) for x, z in points], r, 4, 0.5), color, "matte", lift)

    lands = [[(-0.62, 2.40), (-0.34, 2.43), (-0.14, 2.32), (-0.21, 2.16), (-0.08, 2.02), (-0.23, 1.88), (-0.45, 1.93), (-0.60, 2.10)],
             [(0.10, 2.38), (0.42, 2.43), (0.61, 2.28), (0.52, 2.07), (0.30, 2.12), (0.14, 2.25)],
             [(0.17, 1.92), (0.36, 1.96), (0.48, 1.83), (0.31, 1.73), (0.13, 1.79)]]
    for k, land in enumerate(lands):
        shore = smooth_outline(land[::-1], 2)
        mid = [sum(q[j] for q in shore) / len(shore) for j in (0, 1)]
        lay([(mid[0] + (x - mid[0]) * 1.07, mid[1] + (z - mid[1]) * 1.09) for x, z in shore], "cream", 0.0030, 0.12, 0.002)
        lay(shore, ("yellow", "green", "yellow")[k], 0.0052, -0.10)
    for x, z in ((-0.50, 2.32), (-0.43, 2.345), (-0.36, 2.31), (0.42, 2.18)):  # dağlar
        p.add(facets((turned([(0.030, 0), (0.012, 0.046), (0, 0.064)], 6, (x, wave(x, z) - 0.010, z - 0.02), squash=(1, 0.35)))), "stone", "matte", lift=0.04)
        p.add(turned([(0.013, 0.044), (0, 0.067)], 6, (x, wave(x, z) - 0.011, z - 0.02), squash=(1, 0.5)), "white", "matte", lift=0.1)
    for x, z in ((0.22, 2.33), (0.28, 2.36), (0.34, 2.33), (0.27, 2.30)):  # orman
        p.add(orb((0.020, 0.010, 0.022), (x, wave(x, z) - 0.012, z), 7, 4), "green", "matte", lift=-0.10)
    road = [(-0.46, 2.20), (-0.33, 2.10), (-0.18, 1.96), (-0.04, 1.86), (0.06, 1.94), (0.14, 2.08), (0.24, 2.19), (0.33, 2.25)]
    for a, b in zip(road, road[1:]):
        for t in (0.0, 0.5):
            line([(a[0] + (b[0] - a[0]) * (t + q), a[1] + (b[1] - a[1]) * (t + q)) for q in (0.05, 0.34)], 0.0080, "black", 0.0090, 0.12)
    for s in (-1, 1):
        line([(0.375 - 0.042 * s, 2.268 - 0.042), (0.375 + 0.042 * s, 2.268 + 0.042)], 0.0140, "orange", 0.0095 + 0.001 * s)
    # Pusula gülü
    for i in range(8):
        a, long = i * pi / 4, 0.088 if i % 2 == 0 else 0.052
        tip = [(-0.53 + sin(q) * r, 1.795 + cos(q) * r) for q, r in ((a, long), (a + 0.55, 0.022), (a - 0.55, 0.022))]
        lay(tip[::-1] + [], "black" if i % 2 else "orange", 0.0040 + 0.0012 * (i % 2), 0.05)
    # Denizdeki ejderhanın sırtı
    for k, (x, r) in enumerate(((-0.02, 0.030), (0.060, 0.026), (0.125, 0.018))):
        line([(x + r * cos(a), 1.715 + r * 0.95 * sin(a)) for a in (pi * j / 6 for j in range(7))], 0.0080 - 0.0012 * k, "blue_dark", 0.0070, 0.10)
    p.add(orb((0.019, 0.010, 0.015), (-0.070, wave(-0.07, 1.75) - 0.008, 1.752), 7, 4), "blue_dark", "matte", lift=0.12)
    line([(-0.052, 1.716), (-0.060, 1.735), (-0.066, 1.750)], 0.0080, "blue_dark", 0.0070, 0.10)
    # Toplu iğneli bayraklar
    for x, z in ((-0.46, 2.20), (0.30, 1.86), (0.50, 2.20)):
        y = wave(x, z)
        p.add(tube([(x, y - 0.006, z), (x + 0.004, y - 0.024, z + 0.100)], 0.0036, 4), "wood_dark", "matte")
        p.add(cloth([[(x + 0.004 + 0.074 * u, y - 0.024 - 0.005 * sin(u * 5), z + 0.098 - 0.022 * u - v * (0.050 - 0.044 * u)) for u in (0, 0.5, 1)] for v in (0, 1)], (0, 0.004, 0)), CLOTH, "matte", lift=0.06)
        p.add(orb(0.0075, (x + 0.004, y - 0.024, z + 0.103), 6, 4), THREAD, "matte", lift=0.12)
    return finish([p], floor=False, reach=0.08)


# --- Peynir mahzeni ---

def _wheel(p, at, r, tall, color, dice, cut=False):
    """Peynir tekeri; kesilmişse dilimi eksik, delikli içi görünür."""
    x, y, z = at
    if not cut:
        p.add(turned([(0, 0), (r * 0.90, 0), (r, tall * 0.16), (r * 1.03, tall * 0.5), (r, tall * 0.84), (r * 0.90, tall), (0, tall)], 16, at), color, "matte", lift=dice.uniform(-0.04, 0.04))
        return
    n, start, sweep = 14, pi * 1.5 + 0.42, 2 * pi - 0.84
    around = [start + sweep * k / n for k in range(n + 1)]
    verts, faces = [], []
    for a in around:
        verts += [Vector((x + cos(a) * r * k, y + sin(a) * r * k, z + tall * h)) for k, h in ((0.90, 0.0), (1.0, 0.16), (1.03, 0.5), (1.0, 0.84), (0.90, 1.0))]
    m = len(verts)
    verts += [Vector((x, y, z)), Vector((x, y, z + tall))]
    for k in range(n):
        faces += [[5 * k + i, 5 * k + 5 + i, 5 * k + 6 + i, 5 * k + 1 + i] for i in range(4)] + [[m, 5 * k + 5, 5 * k], [m + 1, 5 * k + 4, 5 * k + 9]]
    p.add((verts, faces), color, "matte")
    for k in (0, n):  # kesik yüzler
        ring_ = [verts[5 * k + i] for i in range(5)]
        flat = [verts[m]] + ring_ + [verts[m + 1]]
        p.add(([v.copy() for v in flat], [list(range(7)) if k else list(range(7))[::-1]]), "yellow", "matte", lift=0.16)
        way = Vector((cos(around[k]), sin(around[k]), 0))
        out = Vector((-way.y, way.x, 0)) * (-1 if k == 0 else 1)
        for u, h, q in ((0.34, 0.62, 0.015), (0.62, 0.34, 0.019), (0.76, 0.72, 0.012)):
            spot = Vector((x, y, z)) + way * r * u + Vector((0, 0, tall * h)) + out * 0.0008
            p.add(placed(turned([(q, 0), (q * 0.55, 0.0020), (0, 0.0024)], 8), tuple(spot), (HALF, 0, around[k] + (pi if k else 0))), "gold_dark", "matte", lift=-0.10)


def cheeses():
    p, dice = Piece("peg_cheeses", smooth=48), random.Random(12)
    for row in range(2):
        y = 1.62 + row * 0.44
        _shelf(p, y, 0.62, 0.24)
        for i in range(3):
            x, r, color = (i - 1) * 0.38 + 0.03 * row, 0.108 + 0.010 * ((i + row) % 3), ("yellow", "orange", "cream")[(i + row * 2) % 3]
            if (i + row) % 3 == 1:
                _wheel(p, (x, -0.125, y), r, 0.115, color, dice, cut=True)
            else:
                _wheel(p, (x, -0.125, y), r, 0.100, color, dice)
                _wheel(p, (x + 0.006, -0.121, y + 0.099), r * 0.70, 0.084, ("cream", "yellow", "orange")[(i + row) % 3], dice)
                p.add(band([(r * 1.01, 0.034), (r * 1.050, 0.036), (r * 1.050, 0.064), (r * 1.01, 0.066)], 16, (x, -0.125, y)), "cream", "matte", lift=0.10)
    # Rafın önünden bakan fare; peynirin arkasında yakalanmış
    x, y, z = 0.215, -0.150, 1.62
    p.add(orb((0.036, 0.044, 0.038), (x, y + 0.016, z + 0.036), 10, 6), "stone", "matte", lift=0.10)
    p.add(orb((0.026, 0.030, 0.025), (x, y - 0.022, z + 0.066), 9, 6), "stone", "matte", lift=0.16)
    p.add(orb(0.0070, (x, y - 0.053, z + 0.063), 6, 4), "pink", "glaze", lift=0.05)
    for s in (-1, 1):
        p.add(orb((0.018, 0.007, 0.018), (x + s * 0.022, y - 0.012, z + 0.094), 9, 5), "stone", "matte", lift=0.10)
        p.add(orb((0.011, 0.005, 0.011), (x + s * 0.022, y - 0.018, z + 0.094), 7, 4), "pink", "matte", lift=0.05)
        p.add(orb(0.0048, (x + s * 0.012, y - 0.046, z + 0.073), 6, 4), "black", "glaze")
    p.add(wire([(x + 0.02, y + 0.044, z + 0.014), (x + 0.070, y + 0.020, z + 0.008), (x + 0.095, y - 0.050, z + 0.008), (x + 0.082, y - 0.096, z - 0.010), (x + 0.086, y - 0.104, z - 0.050)], [0.007, 0.005, 0.003], 5, 3), "pink", "matte", lift=0.02)
    return finish([p], floor=False, reach=0.12)


# --- Sauna ---

def whisks():
    p, dice = Piece("peg_whisks", smooth=48), random.Random(2)
    _rail(p)
    for i, tilt in ((0, 0.05), (4, -0.05)):  # huş dalı demetleri
        add = _hang(p, i, tilt)
        add(ring(0.015, 0.0045, (0, 0, -0.006), 9, (HALF, 0, 0), 5), "cream", "matte", -0.16)
        add(turned([(0, -0.012), (0.018, -0.014), (0.022, -0.040), (0.020, -0.120), (0.026, -0.190), (0, -0.192)], 9), "white", "matte", -0.06)
        add(joined([orb((0.010, 0.004, 0.0035), (0.019 * sin(a), -0.019 * cos(a), z), 5, 3) for a, z in ((0.2, -0.050), (-0.7, -0.080), (0.8, -0.098), (-0.1, -0.115))]), "black", "matte", 0.10)
        add(joined([ring(0.0235, 0.0055, (0, 0, z), 9, tube_sides=4) for z in (-0.140, -0.151, -0.162)]), "wood_light", "matte", 0.02)
        for k in range(34):
            t = (k + 0.5) / 34
            a, r = k * 2.39996, 0.030 + 0.070 * sin(min(t * 1.25, 1.0) * pi * 0.80)
            root = Vector((cos(a) * r * 0.75, sin(a) * r * 0.34 - 0.008, -0.185 - 0.300 * t))
            tip = root + Vector((cos(a) * 0.052, sin(a) * 0.024 - 0.008, -0.058))
            add(_leaf(root, tip, 0.046), "green", "matte", dice.uniform(-0.10, 0.12), _leafy)
    # Tahta kova
    add = _hang(p, 1)
    add(wire([(-0.098, -0.035, -0.180), (-0.075, -0.030, -0.075), (0, -0.010, -0.002), (0.075, -0.030, -0.075), (0.098, -0.035, -0.180)], 0.0050, 5, 3), "iron", "matte", 0.08)
    stave = lambda a, q, z, k: (q * (1.0 - 0.022 * (int(a / (2 * pi) * 20) % 2)), z)
    add(turned([(0, -0.372), (0.080, -0.372), (0.088, -0.366), (0.104, -0.186), (0.102, -0.180), (0.090, -0.182), (0.080, -0.290), (0, -0.290)], 20, (0, -0.040, 0), wave=stave), "wood_light", "matte", 0.0)
    for z, r in ((-0.225, 0.1015), (-0.335, 0.0925)):
        add(band([(r - 0.002, z - 0.011), (r + 0.005, z - 0.010), (r + 0.006, z + 0.010), (r - 0.001, z + 0.011)], 20, (0, -0.040, 0)), "iron", "matte", 0.10)
    add(joined([orb((0.012, 0.012, 0.014), (s * 0.103, -0.038, -0.190), 7, 4) for s in (-1, 1)]), "iron", "matte", 0.14)
    # Havlu: kancaya ilikli
    add = _hang(p, 3, 0.02)
    add(ring(0.013, 0.0042, (0, 0, -0.006), 8, (HALF, 0, 0), 4), CLOTH, "matte")
    fold = lambda u, t: (u * (0.020 + 0.080 * min(t * 3.2, 1.0) ** 0.7), -0.010 - 0.012 * cos(u * 6.5) * min(t * 2, 1) - 0.004 * sin(t * 6), -0.014 - 0.460 * t)
    cuts = (0.0, 0.70, 0.76, 0.81, 0.87, 1.0)
    for k, (a, b) in enumerate(zip(cuts, cuts[1:])):
        n = 6 if k == 0 else 1
        _hung_cloth(add, [[fold(u, a + (b - a) * r / n) for u in (-1, -0.6, -0.2, 0.2, 0.6, 1)] for r in range(n + 1)], CLOTH if k in (1, 3) else "white", 0.014)
    return finish([p], floor=False, reach=0.10)


# --- Oyuncak kışla ---

def busbies():
    """Kurşun askerlerin uzun tüylü şapkaları."""
    p, dice = Piece("peg_busbies", smooth=60), random.Random(9)
    _rail(p)
    for i in range(3):
        add = _hang(p, i * 2, 0.04 * (i - 1), (0, -0.055, -0.020))
        rows = [(0, 0.058), (0.040, 0.052), (0.076, 0.026), (0.098, -0.030), (0.104, -0.110), (0.102, -0.190), (0.090, -0.262), (0, -0.258)]
        add(turned(rows, 14), "black", "matte", 0.10)
        for k in range(42):  # kürkün perçemleri
            t, a = (k + 0.5) / 42, k * 2.39996
            z = 0.044 - 0.270 * t
            r = next((q0 + (q1 - q0) * (z0 - z) / (z0 - z1)) for (q0, z0), (q1, z1) in zip(rows[1:], rows[2:]) if z1 <= z <= z0) if z < 0.052 else 0.04
            way = Vector((cos(a), sin(a), 0))
            root = way * r * 0.94 + Vector((0, 0, z + 0.014))
            tip = way * (r + 0.014) + Vector((-way.y, way.x, 0)) * dice.uniform(-0.02, 0.02) + Vector((0, 0, z - 0.050))
            add(_leaf(root, tip, 0.040, 0.60, True), "black", "matte", 0.10 + dice.uniform(-0.05, 0.07), _leafy)
        add(band([(0.084, -0.284), (0.096, -0.284), (0.099, -0.268), (0.096, -0.250), (0.086, -0.250)], 16), THREAD, "matte", 0.04)
        # Arması ve çene zinciri
        add(plate([(0, -0.044), (0.034, -0.018), (0.034, 0.026), (0, 0.038), (-0.034, 0.026), (-0.034, -0.018)], 0.010, 0.004, (0, -0.108, -0.120)), CLOTH, "matte", 0.08)
        add(plate(heart(0.017), 0.004, 0.002, (0, -0.1185, -0.120)), "cream", "matte", 0.12)
        add(joined([orb(0.0095, (0.100 * sin(a), -0.100 * cos(a) - 0.012, -0.262 - 0.052 * cos(a)), 4, 3) for a in (-1.35 + 2.7 * k / 10 for k in range(11))]), "copper", "matte", 0.08)
        # Yanındaki sorguç
        add(turned([(0.014, -0.012), (0.017, 0.0), (0.013, 0.012)], 8, (0.098, -0.012, -0.050), (0, 0.14, 0)), "copper", "matte", 0.06)
        for k in range(12):
            t, a = k / 11, k * 2.39996
            root = Vector((0.100 + 0.012 * t, -0.012, -0.040 + 0.120 * t))
            add(_leaf(root, root + Vector((cos(a) * 0.024 * (1.2 - t), sin(a) * 0.024 * (1.2 - t), 0.056)), 0.026, 0.7, True), "orange", "matte", 0.02 + 0.14 * t, _leafy)
    return finish([p], floor=False, reach=0.10)


# --- Kristal mağarası ---

def crystals():
    p = Piece("peg_crystals", smooth=30)
    rock = [(x * (1 + 0.13 * sin(4 * a + 0.8) + 0.05 * sin(7 * a)), z * (1 + 0.13 * sin(4 * a + 0.8) + 0.05 * sin(7 * a))) for a in (2 * pi * k / 20 for k in range(20)) for x, z in ((0.55 * cos(a), 0.55 * sin(a)),)]
    shape = domed(rock, 0.020 + BRICK, 0.055, (0, 0), (1.0, 0.90, 0.60, 0.28))
    shape = ([Vector((v.x, v.y - 0.020 * sin(v.x * 23 + v.z * 17) * (v.y < -0.09) * (abs(v.x) + abs(v.z) > 0.01), v.z)) for v in shape[0]], shape[1])
    p.add(placed(shape, (0, BRICK, 2.0)), "stone", "matte", lift=-0.10)
    tones = ("diamond", "amethyst", "sapphire")
    for i in range(24):
        a, far = i * 2.4, 0.47 * (i / 24) ** 0.5
        long, wide = 0.37 * (1 - far * 1.15) + 0.05 * (i % 3), 0.036 + 0.014 * (i % 3)
        way = Vector((cos(a) * far * 1.9, -0.66, sin(a) * far * 1.9 + 0.10)).normalized()
        turn = way.to_track_quat("Z", "Y").to_euler()
        gem = facets(turned([(wide * 0.78, 0), (wide, long * 0.68), (wide * 0.62, long * 0.84), (0, long)], 6))
        p.add(placed(gem, (cos(a) * far, -0.010, 2.0 + sin(a) * far), tuple(turn)), tones[i % 3], "jewel", tones=[min(t + 0.08, 0.95) for t in sparkle(gem, i + 1)])
    for i in range(14):  # dipteki ufak taşlar
        a, far = i * 2.4 + 0.7, 0.24 + 0.26 * (i / 14)
        gem = facets(turned([(0.018, 0), (0.021, 0.034), (0, 0.062)], 5))
        way = Vector((cos(a) * 0.8, -0.8, sin(a) * 0.8)).to_track_quat("Z", "Y").to_euler()
        p.add(placed(gem, (cos(a) * far, -0.030, 2.0 + sin(a) * far), tuple(way)), tones[(i + 1) % 3], "jewel", tones=sparkle(gem, i + 40))
    return finish([p], floor=False, reach=0.12)


# --- Çay odası ---

def _mug(p, x, z, colors, tilt):
    put = lambda shape: placed(shape, (x, -0.117, z), (0, tilt, 0))
    p.add(put(turned([(0, -0.054), (0.026, -0.054), (0.030, -0.048), (0.050, -0.020), (0.056, 0.020), (0.060, 0.046), (0.054, 0.047), (0.048, 0.010), (0.030, -0.034), (0, -0.040)], 14)), colors[0], "glaze", tones=lambda v, t, w: 0.36 + 0.46 * t)
    p.add(put(band([(0.0540, -0.002), (0.0580, 0.000), (0.0600, 0.022), (0.0565, 0.024)], 14)), colors[1], "glaze", lift=0.04)
    p.add(put(ring(0.032, 0.0075, (0, 0, 0.078), 12, (HALF, 0, 0), 6, (0.85, 1.15))), colors[0], "glaze", lift=0.04)


def cups():
    """Çay rafı: üstünde demlik ve kurabiye kavanozu, altındaki kancalarda fincanlar."""
    p, shelf = Piece("peg_cups", smooth=50), 2.04
    _shelf(p, shelf, 0.62, 0.21)
    for i in range(4):
        x = (i - 1.5) * 0.27
        p.add(wire([(x, -0.117, shelf - 0.030), (x, -0.117, shelf - 0.070), (x, -0.104, shelf - 0.088), (x, -0.092, shelf - 0.074)], 0.0048, 5, 2), "iron", "matte", lift=0.10)
        _mug(p, x, shelf - 0.198, ((CLOTH, "white"), ("white", CLOTH))[i % 2], 0.30 - 0.12 * (i % 3))
    # Demlik
    x, y = -0.30, -0.112
    p.add(turned([(0, 0), (0.050, 0), (0.054, 0.006), (0.080, 0.040), (0.090, 0.090), (0.080, 0.136), (0.056, 0.162), (0.050, 0.164), (0, 0.160)], 18, (x, y, shelf)), "white", "glaze", tones=lambda v, t, w: 0.36 + 0.46 * t)
    p.add(turned([(0.056, 0.160), (0.058, 0.166), (0.044, 0.184), (0.014, 0.194), (0.010, 0.200), (0.018, 0.212), (0.012, 0.224), (0, 0.226)], 16, (x, y, shelf)), CLOTH, "glaze", lift=0.04)
    p.add(band([(0.0880, 0.076), (0.0920, 0.080), (0.0915, 0.102), (0.0875, 0.106)], 18, (x, y, shelf)), CLOTH, "glaze", lift=0.04)
    p.add(wire([(x + 0.070, y, shelf + 0.070), (x + 0.110, y, shelf + 0.082), (x + 0.128, y, shelf + 0.124), (x + 0.158, y, shelf + 0.158)], [0.024, 0.018, 0.013, 0.012], 9, 3), "white", "glaze", lift=0.02)
    p.add(wire([(x - 0.068, y, shelf + 0.132), (x - 0.118, y, shelf + 0.140), (x - 0.134, y, shelf + 0.090), (x - 0.078, y, shelf + 0.046)], [0.010, 0.0095, 0.009], 7, 3), "white", "glaze", lift=0.02)
    # Kurabiye kavanozu, önünde kalp; kapağının altında kalmış kurabiye
    x = 0.075
    p.add(turned([(0, 0), (0.066, 0), (0.074, 0.010), (0.078, 0.060), (0.074, 0.116), (0.060, 0.134), (0, 0.134)], 18, (x, y, shelf)), "teal", "glaze", tones=lambda v, t, w: 0.36 + 0.44 * t)
    p.add(plate(heart(0.030), 0.012, 0.004, (x, y - 0.071, shelf + 0.066)), "white", "glaze", lift=0.06)
    p.add(placed(turned([(0, 0), (0.044, 0), (0.048, 0.006), (0.044, 0.013), (0, 0.015)], 12), (x + 0.030, y - 0.022, shelf + 0.134), (0, 0.10, 0)), "wood_light", "matte", lift=0.02)
    p.add(joined([orb(0.006, (x + 0.030 + 0.030 * cos(a), y - 0.022 + 0.030 * sin(a), shelf + 0.1475 - 0.003 * cos(a)), 5, 3) for a in (3.6, 4.6, 5.5)]), "wood_dark", "matte")
    p.add(placed(turned([(0, 0), (0.064, 0), (0.068, 0.006), (0.060, 0.018), (0.018, 0.026), (0.014, 0.034), (0.020, 0.044), (0.012, 0.056), (0, 0.058)], 16), (x - 0.004, y + 0.004, shelf + 0.146), (0.05, 0.10, 0)), "wood", "matte", lift=0.04)
    # Üst üste tabaklar
    for k in range(4):
        p.add(turned([(0, 0.004), (0.046, 0.0), (0.054, 0.004), (0.088, 0.018), (0.090, 0.022), (0.084, 0.022), (0.050, 0.010), (0, 0.009)], 16, (0.385 + 0.004 * (k % 2), y, shelf + 0.017 * k)), CLOTH if k % 2 else "white", "glaze", lift=0.02)
    return finish([p], floor=False, reach=0.12)


# --- Cephanelik ---

def _arrow(p, tip, tail, color):
    """Ok: gövdesi, gezi, üç tüyü; ucu saplandığı yerin içindedir."""
    tip, tail = Vector(tip), Vector(tail)
    way = (tail - tip).normalized()
    p.add(tube([tuple(tip), tuple(tail)], 0.0085, 6), "wood_light", "matte", lift=0.04)
    p.add(orb(0.0105, tuple(tail), 6, 4), "wood_dark", "matte")
    side = way.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(way)
    for k in range(3):
        out = side * cos(2 * pi * k / 3 + HALF) + up * sin(2 * pi * k / 3 + HALF)
        a, b = tail - way * 0.120, tail - way * 0.012
        p.add(cloth([[tuple(a + out * 0.006), tuple(b + out * 0.006)], [tuple(a + way * 0.030 + out * 0.036), tuple(b + way * 0.010 + out * 0.036)]], tuple(way.cross(out) * 0.0030)), color, "matte", lift=0.06)


def archery():
    """Okçuluk hedefi: hasır örgü, boyalı halkalar, saplanmış üç ok; biri hedefi ıskalayıp duvarı bulmuş. Yanında yay ile sadak."""
    p = Piece("peg_archery", smooth=45)
    z, front = 2.10, -0.105
    face = lambda shape: placed(shape, (0, 0, z), (HALF, 0, 0))
    straw = lambda v, t, w: 0.28 + 0.34 * t + 0.09 * sin(atan2(v.z - z, v.x) * 44)
    p.add(face(turned([(0, -0.005), (0.40, -0.005), (0.42, 0.030), (0.40, 0.095), (0, 0.095)], 28)), "wood_light", "matte", tones=straw)
    for r in (0.412, 0.350):
        p.add(face(ring(r, 0.034, (0, 0, 0.074), 28, tube_sides=7)), "yellow", "matte", tones=straw)
    for k in range(10):  # hasırın bağları
        a = 2 * pi * k / 10
        p.add(face(placed(tube([(0.368, 0, 0.100), (0.412, 0, 0.114), (0.450, 0, 0.076)], 0.0100, 5), (0, 0, 0), (0, 0, a))), "wood_dark", "matte", lift=0.08)
    p.add(face(turned([(0.330, 0.086), (0.326, 0.100), (0, 0.104)], 28)), "white", "matte", lift=0.02)
    for r, high, color in ((0.252, 0.1065, CLOTH), (0.172, 0.1090, "white"), (0.092, 0.1115, CLOTH), (0.034, 0.1140, "white")):
        p.add(face(turned([(r, high - 0.006), (r, high), (0, high)], 26)), color, "matte", lift=0.02)
    p.add(wire([(-0.020, -0.012, z + 0.470), (0, -0.030, z + 0.540), (0.020, -0.012, z + 0.470)], 0.0085, 6, 4), "wood_light", "matte", lift=-0.10)
    p.add(tube([(0, 0.0, z + 0.540), (0, -0.055, z + 0.550)], [0.012, 0.015], 7), "wood_dark", "matte")
    for tip, tail in (((-0.050, front, z + 0.048), (-0.215, front - 0.150, z + 0.155)), ((0.130, front, z - 0.105), (0.310, front - 0.150, z - 0.040)), ((-0.200, front, z - 0.190), (-0.355, front - 0.145, z - 0.095))):
        _arrow(p, tip, tail, "teal")
    _arrow(p, (0.560, 0.02, z + 0.330), (0.690, -0.235, z + 0.470), CLOTH)
    # Yay
    x = -0.735
    bow = [(x + 0.075, -0.045, z + 0.440), (x + 0.020, -0.045, z + 0.400), (x - 0.055, -0.045, z + 0.260), (x - 0.080, -0.045, z + 0.110), (x - 0.055, -0.045, z), (x - 0.080, -0.045, z - 0.110), (x - 0.055, -0.045, z - 0.260), (x + 0.020, -0.045, z - 0.400), (x + 0.075, -0.045, z - 0.440)]
    p.add(wire(bow, [0.008, 0.012, 0.015, 0.016, 0.017, 0.016, 0.015, 0.012, 0.008], 8, 3), "wood", "matte", lift=0.06)
    p.add(tube([(x - 0.058, -0.045, z - 0.062), (x - 0.055, -0.045, z), (x - 0.058, -0.045, z + 0.062)], 0.0215, 9), "leather", "matte", lift=-0.04)
    p.add(tube([(x + 0.045, -0.045, z + 0.420), (x + 0.045, -0.045, z - 0.420)], 0.0034, 4), "cream", "matte")
    p.add(tube([(x - 0.030, 0.0, z + 0.300), (x - 0.030, -0.075, z + 0.312)], [0.011, 0.014], 7), "wood_dark", "matte")
    # Sadak
    x, tilt = 0.735, 0.16
    put = lambda shape: placed(shape, (x, -0.080, z - 0.300), (0, tilt, 0))
    p.add(put(turned([(0, 0.0), (0.050, 0.004), (0.058, 0.020), (0.066, 0.330), (0.070, 0.345), (0.058, 0.345), (0.052, 0.300), (0, 0.290)], 14)), "leather", "matte", lift=0.02)
    for low, high in ((0.040, 0.070), (0.262, 0.300)):
        p.add(put(turned([(0.0600, low), (0.0665, low + 0.004), (0.0705, high - 0.004), (0.0650, high)], 14)), CLOTH, "matte", lift=0.04)
    for k, (dx, dy) in enumerate(((-0.028, -0.012), (0.006, 0.020), (0.030, -0.018), (0.002, -0.034))):
        a, b = Vector((dx * 0.6, dy * 0.6, 0.250)), Vector((dx * 1.5, dy * 1.5, 0.470 + 0.018 * (k % 2)))
        spin = Euler((0, tilt, 0)).to_matrix()
        root = Vector((x, -0.080, z - 0.300))
        _arrow(p, root + spin @ a, root + spin @ b, ("teal", CLOTH)[k % 2])
    p.add(wire([(x - 0.020, -0.050, z + 0.020), (x - 0.070, -0.040, z + 0.180), (x + 0.010, -0.030, z + 0.330), (x + 0.075, -0.040, z + 0.190), (x + 0.070, -0.050, z + 0.030)], 0.0085, 6, 4), "leather", "matte", lift=0.08)
    p.add(tube([(x + 0.008, 0.0, z + 0.320), (x + 0.008, -0.065, z + 0.330)], [0.011, 0.014], 7), "wood_dark", "matte")
    return finish([p], floor=False, reach=0.10)


CATALOG = {"decor": {
    "peg_archery": archery,
    "peg_ladles": ladles, "peg_herbs": herbs, "peg_hats": hats, "peg_sheets": sheets, "peg_tools": tools, "peg_antlers": antlers, "peg_big_fish": big_fish,
    "peg_bunting": bunting, "peg_mirror": mirror, "peg_wigs": wigs, "peg_map": maps, "peg_cheeses": cheeses, "peg_whisks": whisks, "peg_busbies": busbies,
    "peg_crystals": crystals, "peg_cups": cups,
}}
