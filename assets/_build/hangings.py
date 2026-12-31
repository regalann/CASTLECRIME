"""Tavan kirişlerinden sarkanlar: kurutulan balık, sarımsak, saat ağırlığı, paçavralar, yıldızlar, kafes, saksı.

Başlangıç kirişin altıdır; hepsi Z boyunca aşağı iner (en uzunu 1 m), kiriş Y boyunca uzanır. Esinti ve başı değen dev
`visuals/ambience/hanging.gdshader` ile sallar: derindeki köşe daha çok oynar.
"""
import random
from math import cos, pi, sin

from clockworks import plate
from gilding import HALF, Piece, Vector, band, facets, finish, joined, orb, placed, ring, sparkle, tube, turned
from hideaways import cloth
from joinery import heart
from music_room import domed, smooth_outline
from pegs import _leaf, _leafy


def _hook(p, at=(0, 0), r=0.024):
    """Kirişin altına çakılmış demir pul: ip havada başlamaz."""
    p.add(turned([(0, 0.004), (r, 0.004), (r, -0.005), (r * 0.5, -0.012), (0, -0.012)], 8, (at[0], at[1], 0)), "iron", "matte", lift=0.10)


def _rope(p, long, at=(0, 0), r=0.0085, color="wood_light", lift=0.02):
    """Kirişten inen ip ve ucundaki düğüm."""
    x, y = at
    _hook(p, at, r * 2 + 0.008)
    p.add(tube([(x, y, 0.010), (x + 0.002, y, -long * 0.5), (x, y, -long)], r, 5), color, "matte", lift)
    p.add(orb((r * 1.9, r * 1.9, r * 1.5), (x, y, -long + r), 6, 4), color, "matte", lift + 0.08)


def _chain(p, long, link=0.066):
    """Dövme zincir: baklalar birbirine dik geçer."""
    count = round(long / (link * 0.80))
    _hook(p, r=0.034)
    for k in range(count):
        z = -link * 0.40 - k * long / count
        p.add(placed(ring(link * 0.36, 0.0068, (0, 0, 0), 8, (HALF, 0, 0), 5, (0.80, 1.45)), (0, 0, z), (0, 0, HALF * (k % 2) + 0.2)), "iron", "matte", lift=0.10)


def _way(k, turn=2.39996):
    return Vector((cos(k * turn), sin(k * turn), 0))


# --- Mutfak ve kiler ---

def fish():
    p = Piece("hang_fish", smooth=55)
    _rope(p, 0.44)
    p.add(joined([ring(0.026, 0.0085, (0, 0, -0.452 - 0.014 * k), 9, (0.1 * k, 0, 0), 5) for k in range(2)]), "wood_light", "matte", lift=0.10)
    for i, (color, belly) in enumerate((("blue", "white"), ("pink", "cream"), ("teal", "white"))):
        turn, drop = i * 2 * pi / 3 + 0.4, -0.430 - 0.040 * i
        spot = (cos(turn) * 0.062, sin(turn) * 0.062, drop)
        put = lambda shape: placed(shape, spot, (0, 0, turn + HALF), 1.22)
        body = tube([(0, 0, -0.085), (0, -0.004, -0.125), (0, -0.010, -0.190), (0, -0.012, -0.255), (0, -0.008, -0.315), (0, -0.004, -0.352), (0, 0, -0.362)],
                    [0.012, 0.026, 0.047, 0.055, 0.044, 0.022, 0.008], 12)
        flat = lambda shape, k=0.52: ([Vector((v[0], v[1] * k, v[2])) for v in shape[0]], *shape[1:])
        p.add(put(flat(body)), color, "glaze", tones=lambda v, t, w: 0.30 + 0.46 * t)
        p.add(put(plate(smooth_outline([(0.0, -0.100), (-0.012, -0.075), (-0.060, -0.018), (-0.050, -0.004), (0.0, -0.034), (0.050, -0.004), (0.060, -0.018), (0.012, -0.075)], 1), 0.012, 0.005, (0, 0.006, 0), centre=(0, -0.05))), color, "glaze", lift=-0.10)
        p.add(put(plate(smooth_outline([(-0.030, -0.165), (-0.076, -0.205), (-0.072, -0.240), (-0.040, -0.262)][::-1], 2), 0.012, 0.005, (0, 0.002, 0), centre=(-0.05, -0.21))), color, "glaze", lift=-0.10)
        for s in (-1, 1):
            p.add(put(orb((0.013, 0.008, 0.013), (-0.004, s * 0.021 - 0.003, -0.312), 8, 5)), "white", "glaze", lift=0.10)
            p.add(put(orb((0.0065, 0.004, 0.0065), (-0.004, s * 0.0285 - 0.003, -0.313), 6, 4)), "black", "glaze")
        p.add(put(ring(0.0105, 0.0045, (0, -0.002, -0.364), 8, (0, 0, 0), 4, (1.0, 0.8))), belly, "glaze", lift=0.04)
    return finish([p], floor=False, reach=0.08)


def _bulb(p, at, r, color, lean, lift=0.0):
    """Dilimli sarımsak başı."""
    p.add(turned([(0, r * 1.55), (r * 0.12, r * 1.50), (r * 0.17, r * 1.02), (r * 0.56, r * 0.62, 0.10), (r, 0.0, 0.16), (r * 0.86, -r * 0.55, 0.12), (r * 0.30, -r * 0.82), (0, -r * 0.80)], 14, at, lean, lobes=6), color, "matte", lift)


def garlic():
    p = Piece("hang_garlic", smooth=50)
    for s in (0, 1, 2):
        p.add(tube([(0.0105 * cos(k * 0.95 + s * 2.1), 0.0105 * sin(k * 0.95 + s * 2.1), 0.008 - 0.030 * k) for k in range(30)], 0.0095, 4), "yellow", "matte", lift=-0.20 + 0.05 * s)
    for i in range(10):
        way = _way(i)
        _bulb(p, tuple(way * 0.056 + Vector((0, 0, -0.330 - i * 0.058))), 0.052 + 0.005 * (i % 3), "white" if i % 3 else "pink", (way.y * -0.45, way.x * 0.45, 0), 0.02 * (i % 4) - 0.02)
    for i in range(5):  # tepede açılan kuru yapraklar
        way = _way(i, 1.2566)
        p.add(_leaf(tuple(way * 0.010 + Vector((0, 0, -0.262))), tuple(way * 0.085 + Vector((0, 0, -0.165))), 0.030), "green", "matte", 0.02, _leafy)
    p.add(joined([ring(0.0205, 0.0065, (0, 0, -0.262 - 0.012 * k), 9, tube_sides=5) for k in range(2)]), "orange", "matte", lift=-0.02)
    return finish([p], floor=False, reach=0.08)


def cheese():
    """Bağlanıp kurutulan iki peynir, arasında bir but."""
    p = Piece("hang_cheese", smooth=50)
    for y, drop, color in ((0.300, 0.34, "yellow"), (-0.300, 0.42, "orange")):
        _rope(p, drop, (0, y), 0.0070, "cream", -0.10)
        p.add(turned([(0, 0.010), (0.044, 0.006), (0.060, -0.018), (0.056, -0.052), (0.034, -0.082), (0.060, -0.115), (0.102, -0.175), (0.118, -0.245), (0.104, -0.310), (0.062, -0.352), (0, -0.362)], 16, (0, y, -drop)), color, "glaze", lift=0.0)
        for k in range(4):  # ağı
            a = k * pi / 4
            p.add(tube([(cos(a) * r * s, y + sin(a) * r * s, -drop + z) for s, row in ((1, ((0.036, -0.084), (0.106, -0.175), (0.1205, -0.245), (0.106, -0.313), (0.062, -0.356))), (-1, ((0.0, -0.366), (0.062, -0.356), (0.106, -0.313), (0.1205, -0.245), (0.106, -0.175), (0.036, -0.084)))) for r, z in row], 0.0036, 4), "cream", "matte", lift=-0.06)
        p.add(joined([ring(0.036, 0.0070, (0, y, -drop - 0.079 - 0.010 * k), 10, tube_sides=5) for k in range(2)]), "cream", "matte", lift=-0.08)
    _rope(p, 0.50, (0, 0), 0.0070, "cream", -0.10)
    p.add(orb((0.024, 0.020, 0.018), (-0.012, 0, -0.508), 8, 5), "white", "matte", lift=0.04)
    p.add(orb((0.024, 0.020, 0.018), (0.014, 0, -0.504), 8, 5), "white", "matte", lift=0.04)
    p.add(tube([(0, 0, -0.505), (0, 0, -0.600)], [0.017, 0.020], 9), "white", "matte", lift=-0.02)
    p.add(tube([(0, 0, -0.588), (0, 0, -0.625), (0.004, 0, -0.690), (0.010, 0, -0.770), (0.012, 0, -0.845), (0.010, 0, -0.900), (0.008, 0, -0.925), (0.008, 0, -0.932)], [0.030, 0.048, 0.076, 0.102, 0.104, 0.078, 0.040, 0.004], 14, 0.84), "copper", "glaze", lift=0.0)
    p.add(orb((0.062, 0.040, 0.075), (0.046, 0, -0.812), 11, 7), "pink", "glaze", lift=-0.04)
    p.add(joined([ring(0.030 + 0.006 * k, 0.0062, (0, 0, -0.592 - 0.012 * k), 10, tube_sides=5, squash=(1, 0.86)) for k in range(2)]), "cream", "matte", lift=-0.04)
    return finish([p], floor=False, reach=0.08)


def herbs():
    """Baş aşağı kurutulan lavanta ve papatya demeti."""
    p, dice = Piece("hang_herbs", smooth=50), random.Random(3)
    _rope(p, 0.27)
    p.add(turned([(0.012, -0.235), (0.034, -0.245), (0.027, -0.292), (0.038, -0.330), (0, -0.332)], 11), "green", "matte", lift=-0.12)
    p.add(joined([ring(0.0300, 0.0072, (0, 0, -0.278 - 0.013 * k), 10, tube_sides=5) for k in range(3)]), "cream", "matte", lift=-0.08)
    for i in range(15):
        way = _way(i)
        far, long = 0.030 + 0.105 * ((i + 0.5) / 15) ** 0.6, 0.46 - 0.10 * ((i * 7) % 5) / 4
        at = lambda t: way * (0.018 + far * t ** 1.25) + Vector((0, 0, -0.310 - long * t))
        p.add(tube([at(0), at(0.5), at(0.94)], [0.0048, 0.0038, 0.0026], 4), "green", "matte", lift=-0.16)
        for k in range(4):
            root = at(0.26 + 0.17 * k)
            out = (way * 0.6 + _way(i + k * 5, 1.9)).normalized()
            p.add(_leaf(root, root + out * 0.042 + Vector((0, 0, -0.040)), 0.034, 0.26, True), "green", "matte", dice.uniform(-0.10, 0.10), _leafy)
        tip = at(1.0)
        if i % 3 == 0:  # papatya
            p.add(orb((0.014, 0.014, 0.010), tuple(tip + Vector((0, 0, -0.004))), 7, 4), "yellow", "matte", lift=0.06)
            p.add(turned([(0.010, 0.006), (0.034, 0.002), (0.036, -0.003), (0.010, -0.002)], 14, tuple(tip), wave=lambda a, q, z, k: (q * (1.0 if int(a / (2 * pi) * 14) % 2 or q < 0.02 else 0.62), z)), "white", "matte", lift=0.06)
        else:
            for k in range(4):
                p.add(orb(0.0165 - 0.0024 * k, tuple(at(0.90 + 0.042 * k)), 6, 3), "amethyst", "matte", lift=0.06 * k)
    return finish([p], floor=False, reach=0.10)


def wheat():
    """Ters asılmış başak demeti: sapları yukarıda bağlı, başakları aşağıda açılır."""
    p, dice = Piece("hang_wheat", smooth=45), random.Random(5)
    _rope(p, 0.215)
    p.add(turned([(0, -0.190), (0.066, -0.192), (0.072, -0.200), (0.046, -0.290), (0.036, -0.345), (0.052, -0.410), (0, -0.412)], 14, wave=lambda a, q, z, k: (q * (1 + 0.07 * (int(a / (2 * pi) * 14) % 2)), z)), "yellow", "matte", lift=-0.16)
    p.add(turned([(0.036, -0.318), (0.047, -0.322), (0.050, -0.342), (0.047, -0.362), (0.036, -0.366)], 13), "orange", "matte", lift=0.0)
    for s in (-1, 1):  # kurdelesi
        p.add(placed(orb((0.040, 0.012, 0.022), (s * 0.040, 0, 0), 8, 5), (0, -0.054, -0.340), (0, s * 0.25, 0)), "orange", "matte", lift=0.06)
        p.add(cloth([[(s * (0.004 + 0.030 * v) + u * 0.011, -0.054 - 0.012 * v, -0.344 - 0.100 * v) for u in (-1, 1)] for v in (0, 0.5, 1)], (0, 0.006, 0)), "orange", "matte", lift=0.02)
    p.add(orb(0.014, (0, -0.062, -0.340), 7, 4), "orange", "matte", lift=0.12)
    for i in range(17):
        way = _way(i)
        far, low = 0.030 + 0.150 * (i / 17) ** 0.5, -0.600 - 0.100 * ((i * 5) % 7) / 6
        neck = way * far + Vector((0, 0, low))
        p.add(tube([way * 0.024 + Vector((0, 0, -0.360)), way * (0.030 + far * 0.35) + Vector((0, 0, (low - 0.360) / 2)), neck], [0.0050, 0.0042, 0.0036], 4), "yellow", "matte", lift=-0.14)
        fall = (way * 0.42 + Vector((0, 0, -1))).normalized()
        side = fall.cross(Vector((-way.y, way.x, 0))).normalized()
        for k in range(4):  # taneleri çifter çifter
            for s in (-1, 1):
                root = neck + fall * (0.030 * k)
                p.add(_leaf(tuple(root), tuple(root + fall * 0.044 + side * s * 0.020), 0.026, 0.8, True), "yellow", "matte", dice.uniform(-0.08, 0.06), _leafy)
        end = neck + fall * 0.118
        p.add(_leaf(tuple(end), tuple(end + fall * 0.052), 0.024, 0.8), "yellow", "matte", 0.04, _leafy)
    return finish([p], floor=False, reach=0.10)


# --- Saat kulesi ve sahne ---

def clock_weight():
    """Guguklu saatin zincirinde kozalak biçimli ağırlık, zincirine takılmış dişli."""
    p = Piece("hang_clock_weight", smooth=45)
    _chain(p, 0.640)
    n, outline = 10, []
    for k in range(n):
        for r, a in ((0.108, -0.30), (0.140, -0.17), (0.140, 0.17), (0.108, 0.30)):
            q = 2 * pi * (k + a) / n
            outline.append((sin(q) * r, cos(q) * r))
    p.add(placed(plate(outline[::-1], 0.030, 0.008, (0, 0.015, 0)), (0, 0, -0.335), (0, 0, 0.75)), "copper", "matte", lift=0.0)
    for s in (-1, 1):
        p.add(placed(ring(0.078, 0.0070, (0, s * 0.0155, 0), 14, (HALF, 0, 0), 5), (0, 0, -0.335), (0, 0, 0.75)), "copper", "matte", lift=0.14)
        p.add(placed(turned([(0.036, 0), (0.034, 0.010), (0.018, 0.016), (0, 0.017)], 10, (0, s * 0.0145, 0), (-HALF * s, 0, 0)), (0, 0, -0.335), (0, 0, 0.75)), "iron", "matte", lift=0.12)
    p.add(turned([(0, -0.630), (0.022, -0.634), (0.030, -0.650), (0.048, -0.664), (0.054, -0.680), (0, -0.684)], 12), "copper", "matte", lift=0.08)
    p.add(turned([(0, -0.676), (0.046, -0.682), (0.060, -0.740), (0.058, -0.830), (0.040, -0.910), (0.016, -0.955), (0, -0.962)], 12), "wood_dark", "matte", lift=0.02)
    for row in range(6):  # kozalağın pulları
        z, r = -0.690 - 0.043 * row, (0.050, 0.060, 0.063, 0.060, 0.050, 0.034)[row]
        for k in range(8):
            a = 2 * pi * (k + 0.5 * (row % 2)) / 8
            way = Vector((cos(a), sin(a), 0))
            p.add(_leaf(tuple(way * r * 0.72 + Vector((0, 0, z + 0.012))), tuple(way * (r + 0.020) + Vector((0, 0, z - 0.046))), 0.050, 0.5), "wood", "matte", 0.04 - 0.02 * (k % 2), _leafy)
    return finish([p], floor=False, reach=0.08)


def sandbag():
    """Sahnenin karşı ağırlığı: yamalı, dikişli kum torbası."""
    p = Piece("hang_sandbag", smooth=55)
    _rope(p, 0.520, r=0.0115)
    p.add(ring(0.024, 0.0070, (0, 0, -0.500), 11, (HALF, 0, 0.4), 5), "iron", "matte", lift=0.12)
    sag = lambda a, q, z, k: (q * (1 + 0.035 * sin(a * 3 + z * 9) + (0.10 * abs(sin(a * 5)) if k in (2, 3) else 0)), z)
    p.add(turned([(0, -0.505), (0.040, -0.500), (0.062, -0.508), (0.040, -0.552), (0.048, -0.578), (0.100, -0.640), (0.138, -0.730), (0.150, -0.815), (0.134, -0.890), (0.088, -0.932), (0, -0.944)], 20, wave=sag), "wood_light", "matte", lift=-0.05)
    p.add(joined([ring(0.0445, 0.0085, (0, 0, -0.546 - 0.014 * k), 13, (0.05 * k, 0, 0), 5) for k in range(3)]), "orange", "matte", lift=0.0)
    # Yaması ve dikişleri
    for turn, z, w, h, color in ((-0.35, -0.765, 0.054, 0.050, "red_dark"), (2.5, -0.720, 0.044, 0.056, "blue_dark")):
        spot = lambda u, v, out: Vector((sin(turn + u / 0.150) * (0.1420 + out), -cos(turn + u / 0.150) * (0.1420 + out), z + v)) * 1.0
        r_at = lambda v: -0.004 - 0.35 * max(v + 0.012, 0) ** 1.35
        grid = [[tuple(spot(u * w, v * h, 0.004 + r_at(v * h))) for u in (-1, -0.33, 0.33, 1)] for v in (1, 0.33, -0.33, -1)]
        away = Vector((sin(turn), -cos(turn), 0)) * -0.018
        p.add(cloth(grid, tuple(away)), color, "matte", lift=0.10)
        for u, v in ((-1, 0.6), (-1, -0.2), (1, 0.4), (1, -0.5), (-0.5, 1), (0.4, 1), (-0.4, -1), (0.5, -1)):
            a, b = (0.80, 1.22)
            ends = [spot(u * w * (q if abs(u) == 1 else 1), v * h * (q if abs(v) == 1 else 1), 0.007 + r_at(v * h * (q if abs(v) == 1 else 1))) for q in (a, b)]
            p.add(tube(ends, 0.0036, 4), "cream", "matte", lift=0.10)
    return finish([p], floor=False, reach=0.10)


def rags():
    """Hayaletli şatonun kirişindeki paçavralar; biri düpedüz bir hayalet."""
    p = Piece("hang_rags", smooth=60)
    for i, (y, long, wide) in enumerate(((0.420, 0.52, 0.060), (0.275, 0.92, 0.066), (-0.055, 0.98, 0.060), (-0.215, 0.46, 0.066), (-0.390, 0.78, 0.070))):
        sway = lambda t: Vector((0.030 * sin(t * 4.2 + i * 1.7) * t, 0.022 * sin(t * 3.1 + i) * t, 0))
        rows = []
        for t in (0.0, 0.10, 0.28, 0.46, 0.64, 0.82):
            half = wide * (1 - 0.35 * t) * (1 + 0.10 * sin(t * 11 + i))
            rows.append([Vector((0.012 * sin(u * 4 + t * 6 + i), y + u * half, 0.006 - long * t)) + sway(t) for u in (-1, -0.5, 0, 0.5, 1)])
        rows.append([Vector((0.012 * sin(u * 4 + 6 + i), y + u * wide * 0.62, 0.006 - long * (1.0 if k % 2 == i % 2 else 0.88))) + sway(1.0) for k, u in enumerate((-1, -0.5, 0, 0.5, 1))])
        p.add(cloth([[tuple(q) for q in row] for row in rows], (0.007, 0, 0)), ("purple", "blue_dark", "purple", "blue_dark", "purple")[i], "matte", lift=0.12 + 0.05 * (i % 2), tones=lambda v, t, w: 0.26 + 0.50 * t)
        if i in (1, 4):  # yaması
            # Kumaşın kendi yüzünde yürür: aynı köşelerin arasından geçer.
            at = lambda k, q: rows[2][k].lerp(rows[3][k], q) + Vector((-0.004, 0, 0))
            p.add(cloth([[tuple(at(k, q)) for k in (1, 2, 3)] for q in (0.25, 0.85)], (0.015, 0, 0)), "orange" if i == 1 else "pink", "matte", lift=-0.02)
    # Küçük hayalet: ipiyle asılmış çarşaf
    y = 0.115
    p.add(tube([(0, y, 0.008), (0.002, y, -0.36)], 0.0055, 4), "cream", "matte", lift=-0.15)
    hem = lambda a, q, z, k: (q * (1 + 0.10 * cos(a * 5) * max(0, k - 4) / 3), z + (0.026 * cos(a * 5) if k == 7 else 0))
    p.add(turned([(0, -0.350), (0.034, -0.356), (0.058, -0.384), (0.066, -0.424), (0.066, -0.480), (0.070, -0.540), (0.080, -0.600), (0.092, -0.655), (0.070, -0.640), (0, -0.560)], 20, (0, y, 0), wave=hem), "white", "matte", lift=0.0, tones=lambda v, t, w: 0.36 + 0.46 * t)
    for s in (-1, 1):  # iki yüzünde de aynı şaşkın ifade
        for q in (-1, 1):
            p.add(orb((0.007, 0.011, 0.017), (s * 0.0630, y + q * 0.024, -0.425), 7, 4), "black", "glaze")
            p.add(orb((0.005, 0.010, 0.006), (s * 0.0595, y + q * 0.040, -0.455), 6, 4), "pink", "matte")
        p.add(orb((0.006, 0.009, 0.011), (s * 0.0655, y, -0.462), 7, 4), "black", "glaze")
    return finish([p], floor=False, reach=0.10)


# --- Liman, kış, oyuncak, zindan, sera, kristal ---

def floats():
    """İp ağlı cam şamandıralar."""
    p = Piece("hang_floats", smooth=60)
    for i, (y, drop, color, r) in enumerate(((0.310, 0.41, "teal", 0.124), (0.0, 0.70, "blue", 0.120), (-0.310, 0.55, "orange", 0.124))):
        _rope(p, drop, (0, y), 0.0070)
        c = Vector((0, y, -drop - 0.012 - r))
        p.add(orb(r, tuple(c), 14, 8), color, "glaze", tones=lambda v, t, w: 0.34 + 0.34 * (0.5 + 0.5 * w.z) + 0.12 * t)
        p.add(turned([(0.018, r * 0.96), (0.030, r * 1.00), (0.026, r * 1.10), (0.012, r * 1.14), (0, r * 1.14)], 10, tuple(c)), color, "glaze", lift=0.12)
        g = r + 0.0035
        for k in range(6):  # ağın çapraz ipleri
            for s in (-1, 1):
                path = []
                for j in range(7):
                    b = -1.18 + 2.36 * j / 6
                    a = k * pi / 3 + s * j / 6 * pi / 3
                    path.append(c + Vector((cos(a) * cos(b), sin(a) * cos(b), sin(b))) * g)
                p.add(tube(path, 0.0050, 3), "wood_light", "matte", lift=0.10)
        p.add(ring(g * cos(1.18), 0.0062, tuple(c + Vector((0, 0, sin(1.18) * g))), 11, tube_sides=5), "wood_light", "matte", lift=0.12)
        p.add(ring(g * cos(1.18), 0.0062, tuple(c - Vector((0, 0, sin(1.18) * g))), 11, tube_sides=5), "wood_light", "matte", lift=0.04)
        p.add(orb((0.013, 0.013, 0.011), tuple(c - Vector((0, 0, g + 0.004))), 6, 4), "wood_light", "matte", lift=0.10)
    return finish([p], floor=False, reach=0.10)


def icicles():
    p = Piece("hang_icicles", smooth=50)
    for k in range(13):  # kirişe tutunmuş kar
        p.add(orb((0.044, 0.062, 0.030), (0.010 * sin(k * 2.2), -0.50 + k * 0.0835, 0.000), 8, 5), "white", "matte", lift=0.06)
    for i in range(9):
        y, long, r = -0.500 + i * 0.125, 0.20 + 0.52 * abs(sin(i * 2.3 + 0.6)), 0.034 + 0.014 * abs(sin(i * 2.3 + 0.6))
        lumps = [(r * (1 - t) ** 0.72 * (1 + 0.12 * sin(t * 17 + i * 2)), -long * t) for t in (0.0, 0.10, 0.22, 0.36, 0.50, 0.64, 0.78, 0.90)]
        p.add(turned([(0, 0.0)] + lumps + [(0, -long)], 9, (0.016 * sin(i * 3.1), y, 0.0), (0.03 * sin(i * 1.7), 0.03 * cos(i * 2.9), 0)), "diamond", "jewel", tones=lambda v, t, w: 0.16 + 0.16 * (v.z + 0.72) / 0.72 + 0.34 * t)
        if i % 3 == 1:
            p.add(orb((0.008, 0.008, 0.011), (0.016 * sin(i * 3.1), y, -long - 0.030), 6, 4), "diamond", "jewel", lift=0.10)
    return finish([p], floor=False, reach=0.10)


def stars():
    """Çocuk odasının uyuyan ayı ve yıldızları."""
    p = Piece("hang_stars", smooth=50)

    def star(r, soft):
        return smooth_outline([(sin(k * pi / 5) * r * (1.0 if k % 2 == 0 else soft), cos(k * pi / 5) * r * (1.0 if k % 2 == 0 else soft)) for k in range(10)][::-1], 2)

    def face(put, y, x=0.0, wide=1.0, z=0.0):
        for s in (-1, 1):
            p.add(put(tube([(x + s * 0.030 * wide + 0.012 * sin(a), y + 0.001, z - 0.008 * cos(a)) for a in (-1.2, -0.6, 0, 0.6, 1.2)], 0.0040, 4)), "wood_dark", "matte", lift=-0.10)
            p.add(put(orb((0.010, 0.004, 0.007), (x + s * 0.046 * wide, y + 0.002, z - 0.022), 6, 4)), "pink", "matte", lift=0.0)
        p.add(put(tube([(x + 0.012 * sin(a), y + 0.001, z - 0.024 - 0.008 * cos(a)) for a in (-1.2, 0, 1.2)], 0.0036, 4)), "wood_dark", "matte", lift=-0.10)

    for y, drop, r, color, turn in ((0.300, 0.450, 0.128, "yellow", 1.25), (-0.300, 0.600, 0.104, "pink", 1.95)):
        p.add(tube([(0, y, 0.008), (0, y, -drop)], 0.0048, 4), "cream", "matte", lift=0.0)
        for k, (z, c) in enumerate(((0.40, "blue"), (0.62, "orange"), (0.84, "pink" if color == "yellow" else "yellow"))):
            p.add(orb(0.013 + 0.002 * (k % 2), (0, y, -drop * z), 8, 5), c, "glaze", lift=0.06)
        for back in (0, pi):
            put = lambda shape: placed(shape, (0, y, -drop - r + 0.012), (0, 0, turn + back))
            p.add(put(domed(star(r, 0.62), 0.010, 0.026, (0, 0), (1.0, 0.90, 0.55))), color, "matte", lift=0.02)
            face(put, -0.036, 0, r / 0.128, 0.004)
    # Ay: hilal, uyku külahlı
    drop, turn = 0.720, 1.55
    _hook(p, r=0.020)
    p.add(tube([(0, 0, 0.008), (0, 0, -drop)], 0.0048, 4), "cream", "matte", lift=0.0)
    for z, c in ((0.46, "yellow"), (0.68, "teal")):
        p.add(orb(0.013, (0, 0, -drop * z), 8, 5), c, "glaze", lift=0.06)
    around = [-2.15 + 4.30 * k / 14 for k in range(15)]
    for back in (0, pi):
        side = 1 if back == 0 else -1
        put = lambda shape: placed(shape, (0, 0, -drop - 0.118), (0, 0, turn + back))
        verts, faces = [], []
        for a in around:
            fat = 0.060 * max(cos(a / 2.15 * HALF), 0.02) ** 0.8
            for u, h in ((1, 0.0), (0.96, 0.012), (0.55, 0.026), (0.0, 0.032), (-0.55, 0.026), (-0.96, 0.012), (-1, 0.0)):
                q = 0.088 + fat * u
                verts.append(Vector((side * (cos(a) * q - 0.020), -h, sin(a) * q)))
        for k in range(14):
            faces += [[7 * k + j, 7 * k + 7 + j, 7 * k + 8 + j, 7 * k + 1 + j] for j in range(6)] + [[7 * k + 6, 7 * k + 13, 7 * k + 7, 7 * k]]
        p.add(put((verts, faces)), "blue", "matte", lift=0.22)
        x = side * 0.072
        p.add(put(tube([(x + 0.013 * sin(a), -0.0325 + 0.002 * abs(a), 0.010 - 0.009 * cos(a)) for a in (-1.2, -0.6, 0, 0.6, 1.2)], 0.0040, 4)), "blue_dark", "matte", lift=-0.05)
        p.add(put(orb((0.012, 0.004, 0.008), (x - side * 0.010, -0.030, -0.018), 6, 4)), "pink", "matte")
        p.add(put(tube([(x - side * 0.034 + 0.010 * sin(a), -0.026 + 0.002 * abs(a), -0.030 - 0.007 * cos(a)) for a in (-1.2, 0, 1.2)], 0.0036, 4)), "blue_dark", "matte", lift=-0.05)
    return finish([p], floor=False, reach=0.10)


def cage():
    """Kuş kafesi gibi asılı zindan kafesi; içindeki kafatası şekerleme yapıyor."""
    p = Piece("hang_cage", smooth=48)
    _chain(p, 0.370)
    p.add(ring(0.028, 0.0080, (0, 0, -0.385), 11, (HALF, 0, 0.3), 5), "iron", "matte", lift=0.14)
    p.add(turned([(0, -0.405), (0.030, -0.408), (0.050, -0.424), (0.030, -0.436), (0, -0.436)], 12), "iron", "matte", lift=0.10)
    for z, r in ((-0.560, 0.172), (-0.720, 0.176)):
        p.add(band([(r - 0.007, z - 0.012), (r + 0.007, z - 0.012), (r + 0.007, z + 0.012), (r - 0.007, z + 0.012)], 20), "iron", "matte", lift=0.08)
    for k in range(10):
        way = _way(k, 2 * pi / 10)
        p.add(tube([way * q + Vector((0, 0, z)) for q, z in ((0.030, -0.424), (0.110, -0.452), (0.162, -0.510), (0.172, -0.580), (0.172, -0.880))], 0.0084, 4), "iron", "matte", lift=0.04)
        p.add(orb(0.0110, tuple(way * 0.180 + Vector((0, 0, -0.560))), 5, 3), "iron", "matte", lift=0.18)
    p.add(turned([(0, -0.880), (0.176, -0.880), (0.190, -0.888), (0.190, -0.902), (0.170, -0.914), (0.080, -0.922), (0.030, -0.944), (0.014, -0.972), (0, -0.976)], 20), "iron", "matte", lift=0.06)
    # Kafatası, altında saman
    for k in range(16):
        way, r = _way(k), 0.05 + 0.10 * (k / 16) ** 0.5
        p.add(tube([way * r + Vector((0, 0, -0.874)), way * r + _way(k, 1.3) * 0.075 + Vector((0, 0, -0.866 + 0.004 * (k % 4)))], [0.0054, 0.0036], 3), "yellow", "matte", lift=-0.10 + 0.03 * (k % 4))
    put = lambda shape: placed(shape, (0.0, -0.010, -0.800), (0, 0.16, 0.35))
    p.add(put(orb((0.078, 0.084, 0.072), (0, 0.006, 0.0), 14, 9)), "white", "matte", lift=-0.02)
    p.add(put(orb((0.046, 0.040, 0.034), (0, -0.040, -0.048), 11, 6)), "white", "matte", lift=0.0)
    for s in (-1, 1):
        p.add(put(orb((0.022, 0.014, 0.022), (s * 0.031, -0.068, 0.002), 9, 6)), "black", "matte", lift=0.04)
        p.add(put(tube([(s * 0.031 + 0.013 * sin(a), -0.0835 + 0.003 * abs(a), -0.001 - 0.008 * cos(a)) for a in (-1.2, -0.6, 0, 0.6, 1.2)], 0.0036, 4)), "white", "matte", lift=0.10)
    p.add(put(plate(heart(0.011), 0.010, 0.002, (0, -0.066, -0.026), (0, pi, 0))), "black", "matte", lift=0.04)
    p.add(put(joined([tube([(x, -0.0815, -0.052), (x, -0.0780, -0.072)], 0.0026, 4) for x in (-0.018, -0.006, 0.006, 0.018)])), "wood_dark", "matte", lift=-0.10)
    return finish([p], floor=False, reach=0.10)


def planter():
    """İplerle asılı saksı: kenarından yapraklı dallar ve çiçekler sarkar."""
    p, dice = Piece("hang_planter", smooth=48), random.Random(7)
    _hook(p, r=0.028)
    p.add(ring(0.018, 0.0055, (0, 0, -0.012), 9, (HALF, 0, 0), 5), "wood_light", "matte", lift=0.10)
    for k in range(3):
        way = _way(k, 2 * pi / 3)
        p.add(tube([way * 0.010 + Vector((0, 0, -0.024)), way * 0.090 + Vector((0, 0, -0.215)), way * 0.186 + Vector((0, 0, -0.415))], 0.0062, 5), "wood_light", "matte", lift=0.04)
        p.add(orb((0.0135, 0.0135, 0.016), tuple(way * 0.186 + Vector((0, 0, -0.420))), 7, 4), "wood_light", "matte", lift=0.12)
        p.add(tube([way * 0.186 + Vector((0, 0, -0.420)), way * 0.172 + Vector((0, 0, -0.500)), way * 0.112 + Vector((0, 0, -0.596))], 0.0062, 5), "wood_light", "matte", lift=0.04)
    p.add(turned([(0, -0.428), (0.150, -0.428), (0.158, -0.394), (0.176, -0.392), (0.182, -0.402), (0.180, -0.440), (0.164, -0.450), (0.152, -0.500), (0.126, -0.578), (0.112, -0.592), (0, -0.594)], 20), "orange", "matte", lift=-0.16)
    p.add(band([(0.1520, -0.512), (0.1590, -0.510), (0.1530, -0.536), (0.1460, -0.538)], 20), "cream", "matte", lift=0.04)
    p.add(turned([(0.150, -0.412), (0.06, -0.400), (0, -0.396)], 14), "wood_dark", "matte", lift=-0.05)
    for i in range(15):  # ortadaki gür yapraklar
        way = _way(i)
        r = 0.018 + 0.105 * (i / 15) ** 0.6
        root = way * r + Vector((0, 0, -0.404))
        p.add(_leaf(tuple(root), tuple(root + way * (0.050 + 0.055 * i / 15) + Vector((0, 0, 0.118 - 0.066 * i / 15))), 0.066), "green", "matte", dice.uniform(-0.06, 0.12), _leafy)
    for i in range(6):
        way = _way(i * 2 + 1)
        c = way * (0.055 + 0.018 * (i % 3)) + Vector((0, 0, -0.296 - 0.014 * (i % 3)))
        for k in range(5):
            a = 2 * pi * k / 5
            p.add(orb((0.0165, 0.0165, 0.010), tuple(c + Vector((cos(a) * 0.020, sin(a) * 0.020, 0))), 6, 4), ("pink", "white")[i % 2], "matte", lift=0.04)
        p.add(orb((0.012, 0.012, 0.011), tuple(c + Vector((0, 0, 0.008))), 6, 4), "yellow", "matte", lift=0.08)
    for i in range(7):  # kenardan sarkan dallar
        way = _way(i, 2 * pi / 7 + 0.05)
        long = 0.20 + 0.055 * ((i * 5) % 4)
        path = [way * 0.150 + Vector((0, 0, -0.398)), way * 0.198 + Vector((0, 0, -0.386))] + [way * (0.206 + 0.016 * sin(t * pi + i)) + Vector((-way.y, way.x, 0)) * 0.018 * sin(t * 5 + i) + Vector((0, 0, -0.400 - long * t)) for t in (0.25, 0.5, 0.75, 1.0)]
        p.add(tube(path, [0.0056, 0.0054, 0.0048, 0.0042, 0.0036, 0.0026], 3), "green", "matte", lift=-0.14)
        for k, spot in enumerate(path[1:]):
            for s in (-1, 1):
                side = Vector((-way.y, way.x, 0)) * s
                p.add(_leaf(tuple(spot), tuple(spot + side * 0.046 + way * 0.016 + Vector((0, 0, -0.022))), 0.040, 0.26, True), "green", "matte", dice.uniform(-0.04, 0.12), _leafy)
    return finish([p], floor=False, reach=0.10)


def crystal():
    """Kirişten aşağı büyümüş kristal öbeği."""
    p = Piece("hang_crystal", smooth=30)
    p.add(turned([(0, 0.012), (0.150, 0.010), (0.190, -0.014), (0.130, -0.046), (0.050, -0.066), (0, -0.070)], 12, wave=lambda a, q, z, k: (q * (1 + 0.14 * sin(a * 3 + 1) + 0.06 * sin(a * 7)), z)), "stone", "matte", lift=-0.10)
    tones = ("diamond", "amethyst", "sapphire")
    for i in range(17):
        way, far = _way(i), 0.185 * (i / 17) ** 0.5
        long, wide = 0.60 - far * 1.95 + 0.05 * (i % 3), 0.044 - far * 0.09 + 0.006 * (i % 2)
        gem = facets(turned([(wide * 0.76, 0), (wide, -long * 0.66), (wide * 0.62, -long * 0.84), (0, -long)], 6))
        turn = (Vector((0, 0, 1)) - way * far * 1.9).normalized().to_track_quat("Z", "Y").to_euler()
        p.add(placed(gem, tuple(way * far + Vector((0, 0, -0.016))), tuple(turn)), tones[i % 3], "jewel", tones=[min(t + 0.08, 0.95) for t in sparkle(gem, i + 3)])
    return finish([p], floor=False, reach=0.12)


CATALOG = {"decor": {
    "hang_fish": fish, "hang_garlic": garlic, "hang_clock_weight": clock_weight, "hang_rags": rags, "hang_sandbag": sandbag, "hang_floats": floats,
    "hang_icicles": icicles, "hang_stars": stars, "hang_herbs": herbs, "hang_cage": cage, "hang_cheese": cheese, "hang_wheat": wheat,
    "hang_planter": planter, "hang_crystal": crystal,
}}
