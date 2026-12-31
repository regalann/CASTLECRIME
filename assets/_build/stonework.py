"""Taş ustasının işleri: sütun, bayraklı sütun, balkon korkuluğu, korkuluğun babası, merdiven korkuluğu.

Hepsi KayKit dokusunun taşından boyanır; şatonun teması onları duvarlarla aynı renge çevirir. Çarpışma kutularının dışına
taşmazlar: sütunun kaidesi 0,50 m'ye kadar ±0,75, gövdesi ±0,55, başlığı 3,35 m'den yukarıda yine ±0,75.
"""
import random
from math import cos, pi

from clockworks import circle, plate
from gilding import HALF, Piece, Vector, box, finish, orb, placed, turned
from heraldry import arms
from hideaways import cloth, tassel

FLAT = 1 / cos(pi / 8)   # sekizgenin köşesi yüzünden bu kat uzaktadır
STONE, DARK = "kk_stone", "kk_stone_dark"


def _octagon(p, profile, color, light=0.0):
    p.add(turned([(half * FLAT, z) for half, z in profile], 8), color, tones=lambda v, t, w: 0.12 + 0.62 * t + light)


def _brick(p, x, z, wide, tall, way, out, light=0.0):
    """Gövdenin yüzünden taşan yuvarlak köşeli taş; duvardakilerle aynı biçimdedir."""
    c = min(wide, tall) * 0.22
    w, h = wide / 2, tall / 2
    outline = [(-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c)]
    p.add(placed(plate([(x + a, z + b) for a, b in outline], 0.038, 0.020, (0, -out, 0), centre=(x, z)), (0, 0, 0), (0, 0, way)), STONE, tones=lambda v, t, w: 0.20 + 0.60 * t + light)


def _pillar(p, seed=5):
    dice = random.Random(seed)
    # Kaide: iki basamak ve yuvarlak silme.
    _octagon(p, [(0, 0), (0.735, 0), (0.750, 0.018), (0.750, 0.235), (0.728, 0.262), (0.690, 0.270), (0.690, 0.330), (0.662, 0.366), (0.600, 0.392), (0.606, 0.470), (0.586, 0.500), (0.480, 0.500)], DARK)
    # Gövde: araları derzli beş sıra taş, her sıra kendi tonunda ve bir parmak farklı kalınlıkta.
    z = 0.490
    rows = [0.62, 0.52, 0.60, 0.50, 0.56]
    for k, tall in enumerate(rows):
        half = 0.504 + 0.006 * (k * 2 % 3)
        _octagon(p, [(half - 0.030, z), (half - 0.030, z + 0.016), (half, z + 0.040), (half - 0.004, z + tall - 0.024), (half - 0.030, z + tall)], STONE, (0.02, -0.06, 0.05, -0.02, 0.03)[k])
        for j in range(2):
            side = (3 * k + 5 * j + seed) % 8
            _brick(p, dice.uniform(-0.05, 0.05), z + tall * dice.uniform(0.40, 0.62), dice.uniform(0.24, 0.31), dice.uniform(0.15, 0.20), side * pi / 4, half - 0.006, dice.uniform(0.04, 0.14))
        z += tall
    # Başlık: bilezik, açılan boyun, diş dizisi, kalın tabla.
    _octagon(p, [(0.480, 3.270), (0.545, 3.276), (0.550, 3.300), (0.545, 3.328), (0.520, 3.340), (0.530, 3.372), (0.580, 3.440), (0.640, 3.486), (0.640, 3.560), (0.690, 3.600), (0.735, 3.606), (0.750, 3.628), (0.750, 3.978), (0.735, 4.0), (0, 4.0)], DARK)
    for k in range(16):
        way = k // 2 * pi / 4
        x = (-0.125, 0.125)[k % 2]
        p.add(placed(box((0.150, 0.075, 0.066), (x, -0.660, 3.558), 0), (0, 0, 0), (0, 0, way)), DARK, tones=lambda v, t, w: 0.24 + 0.62 * t)


def pillar():
    p = Piece("pillar", smooth=28)
    _pillar(p)
    return finish([p], (1.500, 4.000, 1.500), reach=0.35)


def pillar_decorated():
    """Sütuna asılı kırmızı sancak; üstünde çapraz kılıçlı kalkan."""
    p = Piece("pillar_decorated", smooth=32)
    _pillar(p, 9)
    front = -0.585
    # Askı çubuğu iki demir kancada durur.
    p.add(turned([(0, -0.520), (0.030, -0.515), (0.034, -0.480), (0.019, -0.468), (0.019, 0.468), (0.034, 0.480), (0.030, 0.515), (0, 0.520)], 8, (0, front - 0.045, 3.120), (0, HALF, 0)), "gold", lift=-0.04)
    for x in (-0.23, 0.23):
        p.add(box((0.040, 0.110, 0.040), (x, front, 3.120), 0.008), "iron", lift=0.10)
    rows = []
    for k in range(9):
        t = k / 8
        z = 3.115 - 1.93 * t
        rows.append([(x, front - 0.050 - 0.016 * cos(x * 15 + t * 3) * (0.3 + t), z - (0.0 if k < 8 else 0.20 - abs(x) * 0.45)) for x in (-0.44, -0.33, -0.22, -0.11, 0.0, 0.11, 0.22, 0.33, 0.44)])
    p.add(cloth(rows, (0, 0.014, 0)), "red", "matte", lift=0.02)
    for x in (-0.405, 0.405):
        strip = [[(x - 0.022, front - 0.0545 - 0.016 * cos(x * 15 + k / 8 * 3) * (0.3 + k / 8), 3.095 - 1.90 * k / 8), (x + 0.022, front - 0.0545 - 0.016 * cos(x * 15 + k / 8 * 3) * (0.3 + k / 8), 3.095 - 1.90 * k / 8)] for k in range(9)]
        p.add(cloth(strip, (0, 0.012, 0)), "gold", "matte", lift=0.02)
        tassel(p, (x, front - 0.052, 1.165), 0.16, r=0.024)
    arms(p, front - 0.115, 2.130)
    return finish([p], reach=0.30)


def _baluster(p, x):
    p.add(turned([(0.098, 0.205), (0.104, 0.235), (0.062, 0.262), (0.078, 0.330), (0.122, 0.430), (0.112, 0.530), (0.058, 0.700), (0.054, 0.770), (0.086, 0.800), (0.086, 0.830), (0.064, 0.850), (0.098, 0.915)], 8, (x, 0, 0)), STONE, tones=lambda v, t, w: 0.16 + 0.60 * t)


def _rail(p, x0, x1):
    """Kaide ve küpeşte. Kesitleri boydan boyadır, yan yana gelen parçalar tek korkuluk görünür."""
    for color, rows in ((DARK, [(0.250, 0.0), (0.250, 0.110), (0.222, 0.140), (0.190, 0.146), (0.168, 0.210)]),
                        (STONE, [(0.150, 0.905), (0.176, 0.930), (0.232, 0.948), (0.250, 0.972), (0.250, 1.040), (0.216, 1.086), (0.150, 1.100)])):
        outline = [(y, z) for y, z in rows] + [(-y, z) for y, z in rows[::-1]]
        n = len(outline)
        verts = [Vector((x, y, z)) for x in (x0, x1) for y, z in outline]
        faces = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n))[::-1], list(range(n, 2 * n))]
        p.add((verts, faces), color, tones=lambda v, t, w: 0.16 + 0.62 * t)


def _diamond(p, x, z, half, r, tall, way=0.0):
    p.add(placed(plate([(x + a, z + b * tall / r) for a, b in circle(r, 4)], 0.022, 0.016, (0, -half, 0), centre=(x, z)), (0, 0, 0), (0, 0, way)), STONE, tones=lambda v, t, w: 0.24 + 0.62 * t)


def barrier():
    p = Piece("barrier", smooth=34)
    _rail(p, -2.0, 2.0)
    for x in (-1.714, -1.143, -0.571, 0.571, 1.143, 1.714):
        _baluster(p, x)
    p.add(box((0.330, 0.330, 0.730), (0, 0, 0.565), 0.020), STONE, tones=lambda v, t, w: 0.14 + 0.60 * t)
    for way in (0.0, pi):
        _diamond(p, 0.0, 0.560, 0.1645, 0.090, 0.200, way)
    return finish([p], (4.000, 1.100, 0.500), reach=0.20)


def barrier_half():
    p = Piece("barrier_half", smooth=34)
    _rail(p, 0.0, 2.0)
    for x in (0.333, 1.0, 1.667):
        _baluster(p, x)
    return finish([p], (2.000, 1.100, 0.500), reach=0.20)


def column():
    """Korkuluğun başındaki baba: kakmalı gövde, tabla, üstünde top."""
    p = Piece("column", smooth=34)
    square = lambda rows, color: p.add(turned([(half * 2 ** 0.5, z) for half, z in rows], 4), color, tones=lambda v, t, w: 0.14 + 0.62 * t)
    square([(0, 0), (0.350, 0.0), (0.350, 0.170), (0.322, 0.200), (0.300, 0.206), (0.272, 0.250), (0.240, 0.250)], DARK)
    square([(0.252, 0.240), (0.252, 1.050)], STONE)
    square([(0.240, 1.040), (0.272, 1.046), (0.300, 1.080), (0.340, 1.090), (0.350, 1.110), (0.350, 1.215), (0.330, 1.240), (0.110, 1.282), (0, 1.282)], DARK)
    p.add(turned([(0.096, 1.270), (0.074, 1.284), (0.066, 1.296)], 10), DARK, tones=lambda v, t, w: 0.20 + 0.60 * t)
    p.add(orb(0.062, (0, 0, 1.338), 10, 6), STONE, tones=lambda v, t, w: 0.24 + 0.60 * t)
    for k in range(4):
        _diamond(p, 0.0, 0.645, 0.2515, 0.130, 0.260, k * HALF)
    return finish([p], (0.700, 1.400, 0.700), reach=0.20)


def _slope(p, outline, low, high, color, tone=0.14):
    """Merdiven boyunca eğik uzanan çıta: `outline` (en, yükseklik) kesiti, `low` ve `high` uçları (derinlik, yükseklik)."""
    n = len(outline)
    verts = [Vector((x, y, z + up)) for y, z in (low, high) for x, up in outline]
    faces = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n))[::-1], list(range(n, 2 * n))]
    p.add((verts, faces), color, tones=lambda v, t, w: tone + 0.60 * t)


def _both(half):
    """Sağ yarısı verilen kesitin bütünü."""
    return half + [(-x, z) for x, z in half[::-1]]


def stairs_rail(name, steps):
    """Merdivenin yan kenarına konan korkuluk: iki ucunda toplu baba, aralarında torna parmaklar, yuvarlak küpeşte.
    Başlangıç noktası merdiveninkiyle aynıdır; +Z'den -Z'ye çıkar. Çarpışma kutusu ±0,07 m, süsler ondan bir parmak taşar."""
    p = Piece(name, smooth=36)
    at = lambda i: (-steps * 0.15 + (i + 0.5) * 0.30, (i + 1) * 0.20)
    low, high = at(0), at(steps - 1)
    _slope(p, _both([(0.092, -0.170), (0.092, 0.120), (0.060, 0.165)]), low, high, DARK)
    _slope(p, _both([(0.034, 0.835), (0.044, 0.868), (0.082, 0.892), (0.092, 0.925), (0.086, 0.965), (0.050, 0.995)]), low, high, STONE, 0.22)
    for i in range(1, steps - 1):
        if i % 2 == 0 or steps - 1 - i == 1:
            continue
        y, z = at(i)
        p.add(turned([(0.052, 0.140), (0.036, 0.215), (0.044, 0.270), (0.064, 0.360), (0.054, 0.460), (0.029, 0.620), (0.029, 0.690), (0.048, 0.715), (0.030, 0.745), (0.044, 0.860)], 7, (0, y, z)), STONE, tones=lambda v, t, w: 0.16 + 0.60 * t)
    square = lambda rows, y, z, color: p.add(turned([(half * 2 ** 0.5, up) for half, up in rows], 4, (0, y, z)), color, tones=lambda v, t, w: 0.14 + 0.62 * t)
    for y, z in (low, high):
        square([(0, -0.04), (0.106, -0.04), (0.106, 0.080), (0.090, 0.105), (0.080, 0.105)], y, z, DARK)
        square([(0.082, 0.090), (0.082, 0.985)], y, z, STONE)
        square([(0.080, 0.980), (0.096, 0.990), (0.108, 1.012), (0.108, 1.055), (0.040, 1.085), (0, 1.085)], y, z, DARK)
        p.add(orb(0.062, (0, y, z + 1.128), 10, 6), STONE, tones=lambda v, t, w: 0.24 + 0.60 * t)
    return finish([p], reach=0.20)


CATALOG = {"structure": {"stairs_rail_2m": lambda: stairs_rail("stairs_rail_2m", 10), "stairs_rail_4m": lambda: stairs_rail("stairs_rail_4m", 20), "pillar": pillar, "pillar_decorated": pillar_decorated, "barrier": barrier, "barrier_half": barrier_half, "column": column}}
