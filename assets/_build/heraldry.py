"""Duvardaki kumaş ve armalar: altın çubukta asılı sancaklar, çapraz kılıçlı kalkan.

Sancakların kırmızısını şatonun rengine `visuals/materials/cloth.gdshader` boyar; armayı da o basar. Bu yüzden kumaşın
ortası (1,90 m) boş bırakılır, altın ve püskül kendi renginde kalır.
"""
from math import cos, sin

from clockworks import plate
from gilding import HALF, Piece, box, finish, joined, orb, placed, turned
from hideaways import cloth, tassel

TOP = 2.905                   # m, çubuğun ortası
BACK, OUT = -0.302, -0.420    # duvara değen yer ve kumaşın önü


def arms(p, y, z):
    """Çapraz kılıçların önünde haçlı kalkan; ortası (0, y, z), önü -Y'ye bakar."""
    for side in (-1, 1):
        at, turn = (0, y - 0.020 * side + 0.010, z), side * 0.80
        put = lambda shape: placed(shape, at, (0, turn, 0))
        p.add(put(plate([(0.0, -0.900), (0.036, -0.800), (0.036, 0.560), (-0.036, 0.560), (-0.036, -0.800)], 0.018, 0.008, centre=(0, -0.1))), "steel", lift=0.06)
        p.add(put(turned([(0, -0.150), (0.026, -0.140), (0.030, -0.110), (0.020, 0.0), (0.030, 0.110), (0.026, 0.140), (0, 0.150)], 6, (0, -0.008, 0.575), (0, HALF, 0))), "gold", lift=0.02)
        p.add(put(turned([(0.023, 0.580), (0.027, 0.680), (0.022, 0.780)], 7, (0, -0.008, 0))), "leather", "matte")
        p.add(put(orb(0.038, (0, -0.008, 0.800), 7, 4)), "gold", lift=0.04)
    z += 0.020
    shape = lambda k: [(x * k, h * k) for x, h in ((0.0, -0.500), (0.150, -0.400), (0.290, -0.200), (0.340, 0.050), (0.340, 0.330), (0.170, 0.300), (0.0, 0.370), (-0.170, 0.300), (-0.340, 0.330), (-0.340, 0.050), (-0.290, -0.200), (-0.150, -0.400))]
    p.add(plate(shape(1.0), 0.070, 0.024, (0, y - 0.040, z)), "steel", lift=0.02)
    p.add(plate(shape(0.84), 0.024, 0.010, (0, y - 0.100, z)), "blue", lift=0.02)
    p.add(plate([(-0.040, -0.385), (0.040, -0.385), (0.040, 0.292), (-0.040, 0.292)], 0.014, 0.006, (0, y - 0.1235, z)), "gold", lift=0.0)
    p.add(plate([(-0.272, -0.020), (0.272, -0.020), (0.272, 0.060), (-0.272, 0.060)], 0.014, 0.006, (0, y - 0.1225, z)), "gold", lift=0.0)
    p.add(placed(turned([(0.095, 0), (0.088, 0.020), (0.052, 0.040), (0, 0.050)], 12), (0, y - 0.128, z + 0.020), (HALF, 0, 0)), "gold", lift=0.04)
    p.add(joined([orb(0.018, (x, y - 0.111, z + h), 6, 3) for x, h in ((0.306, 0.270), (-0.306, 0.270), (0.306, 0.040), (-0.306, 0.040), (0.0, -0.450), (0.0, 0.338))]), "steel", lift=0.22)


def _sheet(p, x, half, bottom, color, drop=0.13):
    """Çubuktan sarkan kumaş: iki kenarında altın şerit, sivri eteğinde püsküller. x: ortası, half: yarı eni."""
    span = TOP + 0.014 - bottom
    wave = lambda q, t: OUT - 0.018 * (0.25 + t) * cos(q * 11 + t * 2.6 + x * 5)
    edge = lambda q: drop * max(1 - abs(q - x) / half, 0)          # etek ortaya doğru sivrilir
    point = lambda q, t, out=0.0: (q, wave(q, t) - out, TOP + 0.014 - span * t - edge(q) * t ** 3)
    wide = 0.040 if half < 0.4 else 0.052
    side = [half, half - 0.024, half - 0.024 - wide, half * 0.46]     # şerit kumaşın kendi köşelerine oturur
    across = [x - q for q in side] + [x] + [x + q for q in side[::-1]]
    rows = [[(q, OUT + 0.052, TOP - 0.020) for q in across], [(q, OUT + 0.030, TOP + 0.034) for q in across]]
    p.add(cloth(rows + [[point(q, r / 8) for q in across] for r in range(9)], (0, 0.012, 0)), color, "matte", tones=lambda v, t, w: 0.30 + 0.46 * t + 0.16 * sin(v.x * 11 + 0.4))
    for a, b in ((across[1], across[2]), (across[6], across[7])):
        p.add(cloth([[point(a, r / 8, 0.005), point(b, r / 8, 0.005)] for r in range(9)], (0, 0.010, 0)), "gold", "matte", lift=0.02)
    # Eteğin kenarını izleyen saçak.
    hem = [x + (half + 0.004) * k / 6 for k in range(-6, 7)]
    p.add(cloth([[(q, wave(q, 1) - 0.019, bottom - edge(q) + 0.034) for q in hem], [(q, wave(q, 1) - 0.019, bottom - edge(q) - (0.040 if k % 2 else 0.016)) for k, q in enumerate(hem)]], (0, 0.036, 0)), "gold", "matte", lift=0.0)
    for q, long in ((x, 0.115), (x - half + 0.012, 0.115), (x + half - 0.012, 0.115)):
        tassel(p, (q, wave(q, 1) + 0.002, bottom - edge(q) - 0.012), long, r=0.020)


def _rod(p, x, half):
    p.add(turned([(0, -half - 0.055), (0.026, -half - 0.050), (0.034, -half - 0.030), (0.017, -half - 0.012), (0.017, half + 0.012), (0.034, half + 0.030), (0.026, half + 0.050), (0, half + 0.055)], 7, (x, OUT + 0.028, TOP), (0, HALF, 0)), "gold", lift=-0.02)
    for side in (-1, 1):
        q = x + side * half * 0.62
        p.add(box((0.034, abs(BACK - OUT) + 0.020, 0.034), (q, (BACK + OUT) / 2 + 0.018, TOP), 0.007), "iron", lift=0.10)


def hang(p, at, half, bottom):
    """Başka bir parçaya asılan sancak. `at`: duvardaki sancağa göre kaydığı yer, m. Kumaşın ortası boştur: armayı oyun basar."""
    class Moved:
        add = staticmethod(lambda shape, *how, **more: p.add(placed(shape, at), *how, **more))
    _rod(Moved, 0.0, half + 0.015)
    _sheet(Moved, 0.0, half, bottom, "red")


def banner(name, color):
    p = Piece(name, smooth=50)
    _rod(p, 0.0, 0.545)
    _sheet(p, 0.0, 0.530, 0.690, color)
    return finish([p], reach=0.25)


def banner_triple(name, color):
    """Ortadaki uzun ve armalı, iki yanındaki dar ve kısa."""
    p = Piece(name, smooth=50)
    for x, half, bottom, drop in ((0.0, 0.530, 0.690, 0.13), (-1.070, 0.310, 1.180, 0.09), (1.070, 0.310, 1.180, 0.09)):
        _rod(p, x, half + 0.015)
        _sheet(p, x, half, bottom, color, drop)
    return finish([p], reach=0.25)


def banner_shield(name, color):
    p = Piece(name, smooth=40)
    _rod(p, 0.0, 0.545)
    _sheet(p, 0.0, 0.530, 0.690, color)
    arms(p, OUT - 0.056, 1.900)
    return finish([p], reach=0.25)


def sword_shield():
    p = Piece("sword_shield", smooth=40)
    arms(p, 0.030, 0.0)
    return finish([p], floor=False, reach=0.20)


CATALOG = {"props": {
    "banner_red": lambda: banner("banner_red", "red"), "banner_blue": lambda: banner("banner_blue", "blue"),
    "banner_triple_red": lambda: banner_triple("banner_triple_red", "red"),
    "banner_shield_red": lambda: banner_shield("banner_shield_red", "red"),
    "sword_shield": sword_shield,
}}
