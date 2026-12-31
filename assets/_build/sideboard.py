"""Masaların ve rafların üstündeki küçük eşyalar: mumlar, tabaklar, yemekler, şişeler, kitaplar, yastıklar.

Şatolarda birkaç yüz bin üçgenin arasında dururlar ama oyuncunun burnunun dibindedirler; her biri birkaç yüz üçgendir.
Dış ölçüleri eskisi gibidir. Kitaplar elde de taşınır: ortaları kitabın ortasıdır, altları -0,15 m'dedir.
"""
import random
from math import atan2, cos, pi, sin

from clockworks import plate
from gilding import HALF, Piece, Vector, band, box, finish, joined, orb, placed, placed as _placed, ring, tube, turned, wire
from joinery import heart


# --- Mumlar ---

def _candle(p, x, y, r, top, dice, dish=False):
    """Kenarından eriyip akmış mum; fitilin ucu `top` yüksekliğindedir."""
    wax = top - 0.040
    base = 0.014 if dish else 0.004
    dips = [dice.uniform(-0.010, 0.006) for _ in range(12)]
    p.add(turned([(0, base), (r * 1.04, base), (r * 1.10, base + 0.008), (r * 0.98, base + 0.024), (r * 0.94, wax - 0.040), (r * 1.02, wax - 0.012), (r * 0.98, wax), (r * 0.78, wax - 0.004), (r * 0.62, wax - 0.020), (0, wax - 0.022)], 12, (x, y, 0),
                 wave=lambda a, q, z, k: (q, z + dips[int(a / (2 * pi) * 12) % 12] if k in (5, 6) else z)), "cream", "glaze", tones=lambda v, t, w: 0.42 + 0.42 * t + 0.20 * (v.z - base) / wax)
    for _ in range(4):  # akan damlalar
        a, long = dice.uniform(0, 2 * pi), dice.uniform(0.06, 0.16) * wax / 0.39
        way = Vector((cos(a), sin(a), 0)) * r * 0.97
        path = [way + Vector((x, y, wax - 0.010 - long * t)) for t in (0.0, 0.5, 1.0)]
        p.add(tube(path, [r * 0.10, r * 0.12, r * 0.17], 5), "cream", "glaze", tones=lambda v, t, w: 0.55 + 0.35 * t)
        p.add(orb(r * 0.18, tuple(path[-1]), 5, 3), "cream", "glaze", lift=0.18)
    p.add(tube([(x, y, wax - 0.026), (x + 0.002, y, top - 0.018), (x + 0.007, y, top)], [0.0052, 0.0046, 0.0036], 5), "black", "matte")


def candle():
    p = Piece("candle", smooth=50)
    p.add(turned([(0, 0), (0.060, 0), (0.081, 0.012), (0.083, 0.017), (0.078, 0.018), (0.062, 0.010), (0, 0.009)], 14), "gold_dark", lift=0.02)
    _candle(p, 0, 0, 0.056, 0.436, random.Random(3), True)
    return finish([p], (0.167, 0.436, 0.165), reach=0.06)


def candle_triple():
    p, dice = Piece("candle_triple", smooth=50), random.Random(8)
    outline = [(-0.079 + 0, -0.020), (-0.050, -0.092), (0.040, -0.114), (0.120, -0.090), (0.165, -0.020), (0.150, 0.045), (0.080, 0.078), (-0.020, 0.080), (-0.072, 0.048)]
    p.add(placed(plate([(x, -y) for x, y in outline][::-1], 0.010, 0.006, centre=(0.04, 0)), (0, 0, 0), (-HALF, 0, 0)), "cream", "glaze", tones=lambda v, t, w: 0.42 + 0.3 * t)
    for x, y, r, top in ((-0.012, 0.012, 0.052, 0.330), (0.088, 0.010, 0.049, 0.436), (0.066, -0.066, 0.040, 0.236)):
        _candle(p, x, y, r, top, dice)
    return finish([p], reach=0.06)


# --- Tabaklar ---

def _dish(p, r=0.2425, z=0.0, tall=0.050, lean=(0, 0), at=(0, 0), color="cream", rim="blue"):
    """Kenarı çizgili sırlı tabak."""
    put = lambda shape: placed(shape, (at[0], at[1], z), (lean[0], lean[1], 0))
    p.add(put(turned([(0, 0.004), (r * 0.52, 0.004), (r * 0.56, 0), (r * 0.60, 0.004), (r * 0.84, tall * 0.62), (r * 0.985, tall * 0.90), (r * 0.985, tall), (r * 0.955, tall * 1.02), (r * 0.82, tall * 0.78), (r * 0.60, 0.016), (r * 0.55, 0.0125), (0, 0.012)], 18)), color, "glaze", tones=lambda v, t, w: 0.34 + 0.52 * t)
    p.add(put(band([(r * 0.900, tall * 0.900), (r * 0.948, tall * 0.990), (r * 0.944, tall * 1.050), (r * 0.900, tall * 0.965)], 18)), rim, "glaze", lift=0.10)


def plate_empty(name, r):
    p = Piece(name, smooth=45)
    _dish(p, r, tall=0.062)
    if r > 0.2:  # ortasında kâsedeki balık
        fish = [(-0.070, 0.0), (-0.030, -0.030), (0.020, -0.028), (0.048, -0.006), (0.078, -0.030), (0.072, 0.0), (0.078, 0.030), (0.048, 0.006), (0.020, 0.028), (-0.030, 0.030)]
        p.add(placed(plate(fish, 0.0016, 0.0004), (0, 0, 0.0118), (-HALF, 0, 0.5)), "blue", "glaze", lift=0.05)
    return finish([p], (2 * r, 0.065, 2 * r), reach=0.10)


def plate_stack():
    """Elle dizilmiş dört tabak; en üstteki kaymış, içinde bir kaşık."""
    p = Piece("plate_stack", smooth=45)
    for k, (z, r, lean, at) in enumerate(((0.0, 0.243, (0, 0), (0, 0)), (0.042, 0.238, (0.03, -0.02), (0.006, -0.004)), (0.088, 0.236, (-0.05, 0.05), (-0.006, 0.006)), (0.148, 0.232, (0.12, -0.13), (0.008, 0.002)))):
        _dish(p, r, z, 0.050, lean, at, ("cream", "white", "cream", "teal")[k], ("blue", "teal", "red", "cream")[k])
    p.add(wire([(-0.06, 0.03, 0.180), (0.05, -0.01, 0.196), (0.17, -0.05, 0.262)], [0.007, 0.006, 0.009], 5, 3, squash=0.6), "silver", lift=0.05)
    p.add(placed(orb((0.036, 0.024, 0.009), (0, 0, 0), 9, 4), (-0.085, 0.040, 0.178), (0, 0.10, -0.35)), "silver", lift=0.08)
    return finish([p], (0.499, 0.282, 0.501), reach=0.08)


def _puree(p, x, y, dice):
    p.add(turned([(0, 0.013), (0.096, 0.015), (0.102, 0.034), (0.076, 0.062), (0.040, 0.078), (0, 0.082)], 12, (x, y, 0), wave=lambda a, q, z, k: (q * (1 + 0.10 * sin(3 * a + k) + 0.05 * sin(7 * a)), z)), "cream", "glaze", lift=0.02)
    swirl = [(x + cos(a) * r, y + sin(a) * r, 0.030 + h) for a, r, h in ((0.0, 0.088, 0.020), (1.4, 0.078, 0.028), (2.8, 0.062, 0.038), (4.2, 0.046, 0.046), (5.6, 0.028, 0.052), (7.0, 0.010, 0.056))]
    p.add(wire(swirl, [0.007, 0.010, 0.008], 5, 2), "cream", "glaze", lift=0.14)
    p.add(box((0.030, 0.026, 0.014), (x - 0.004, y + 0.004, 0.092), 0.004, (0.1, 0.15, 0.6)), "yellow", "glaze", lift=0.08)


def _greens(p, spots, dice):
    for x, y in spots:
        p.add(joined([orb(0.0165, (x + cos(a) * 0.018, y + sin(a) * 0.018, 0.044 + 0.006 * (k % 2)), 6, 4) for k, a in enumerate((0.3, 2.4, 4.5))] + [orb(0.018, (x, y, 0.060), 6, 4)]), "green", "matte", tones=lambda v, t, w: 0.30 + 0.62 * t)
        p.add(turned([(0.009, 0.014), (0.007, 0.040)], 5, (x, y, 0)), "green", "matte", lift=0.18)


def plate_food_a():
    """Kocaman kızarmış but, patates püresi, brokoli."""
    p, dice = Piece("plate_food_a", smooth=55), random.Random(2)
    _dish(p, tall=0.050)
    _puree(p, 0.030, -0.088, dice)
    _greens(p, ((0.150, -0.060), (0.140, 0.010), (0.172, -0.015)), dice)
    body = [(0, -0.150), (0.052, -0.140), (0.104, -0.100), (0.128, -0.040), (0.122, 0.030), (0.092, 0.090), (0.056, 0.134), (0.034, 0.160), (0, 0.164)]
    meat = turned([(r, z) for r, z in body], 14, wave=lambda a, q, z, k: (q * (1 + 0.035 * sin(2 * a + z * 14) + 0.02 * cos(5 * a)), z))
    way = (0.10, 1.16, 0.12)
    at = (-0.072, 0.052, 0.158)
    placed = lambda shape, at, way: _placed(shape, at, way, 1.10)
    p.add(placed(meat, at, way), "orange", "glaze", tones=lambda v, t, w: 0.20 + 0.46 * t + 0.22 * sin(v.x * 34 + v.z * 21) * 0.4)
    p.add(placed(turned([(0.020, 0.140), (0.017, 0.200), (0.018, 0.252)], 8), at, way), "white", "matte", lift=0.02)
    p.add(placed(joined([orb(0.026, (0.016, 0, 0.262), 7, 4), orb(0.026, (-0.016, 0, 0.262), 7, 4)]), at, way), "white", "matte", lift=0.08)
    p.add(placed(turned([(0.030, 0.146), (0.040, 0.158), (0.036, 0.176), (0.044, 0.196), (0.024, 0.190), (0.022, 0.150)], 9, lobes=0), at, way), "red", "matte", lift=0.04)
    return finish([p], reach=0.10)


def plate_food_b():
    """Yarısı yenmiş tabak: kemik, püre, iki dal yeşillik, çatal."""
    p, dice = Piece("plate_food_b", smooth=55), random.Random(6)
    _dish(p, tall=0.050)
    _puree(p, -0.050, -0.040, dice)
    _greens(p, ((0.110, -0.060), (0.095, 0.010)), dice)
    bone = [(-0.085, 0.108, 0.046), (0.0, 0.112, 0.050), (0.080, 0.092, 0.054)]
    p.add(wire(bone, [0.017, 0.013, 0.016], 7, 2), "white", "matte", lift=0.02)
    for x, y, z in (bone[0], bone[-1]):
        s = -1 if x < 0 else 1
        p.add(joined([orb(0.0215, (x + s * 0.008, y + d, z), 7, 4) for d in (-0.013, 0.015)]), "white", "matte", lift=0.08)
    p.add(wire([(0.045, -0.095, 0.022), (0.125, -0.135, 0.046), (0.215, -0.180, 0.064)], [0.006, 0.005, 0.008], 5, 2, squash=0.6), "silver", lift=0.05)
    return finish([p], reach=0.10)


# --- Şişeler ---

BOTTLES = {  # gövdenin (yarıçap, yükseklik) çizgisi ve etiketin yeri
    "a": ([(0.074, 0.0), (0.086, 0.008), (0.090, 0.026), (0.091, 0.150), (0.084, 0.196), (0.058, 0.254), (0.034, 0.300), (0.029, 0.350)], (0.050, 0.140, 0.0918)),
    "b": ([(0.086, 0.0), (0.108, 0.012), (0.130, 0.060), (0.137, 0.112), (0.128, 0.162), (0.094, 0.214), (0.050, 0.268), (0.033, 0.310), (0.029, 0.352)], None),
    "c": ([(0.108, 0.0), (0.142, 0.014), (0.174, 0.056), (0.183, 0.100), (0.170, 0.146), (0.120, 0.194), (0.058, 0.240), (0.036, 0.286), (0.030, 0.352)], None),
}
TALL = {"a": 0.443, "b": 0.443, "c": 0.453}


def bottle(kind, color, label=None):
    """Kalın camlı şişe: dibi koyu, omzu parlak; ağzında halka, mantarı mühürlü."""
    name = f"bottle_{kind}_{'labeled_' if label else ''}{color}"
    p = Piece(name, smooth=60)
    glass = "green" if color == "green" else "copper"
    body, _ = BOTTLES[kind]
    fat = max(r for r, _ in body)
    p.add(turned([(0, 0.006), (body[0][0] * 0.86, 0.006)] + body, 16), glass, "jewel", tones=lambda v, t, w: 0.06 + 0.28 * t + 0.22 * min(v.z / 0.30, 1.0) + 0.16 * max(w.x * 0.5 - w.y * 0.6, 0.0))
    p.add(turned([(0.029, 0.342), (0.041, 0.346), (0.044, 0.358), (0.041, 0.370), (0.036, 0.374), (0.036, 0.388), (0.026, 0.390)], 14), glass, "jewel", lift=-0.06)
    p.add(turned([(0.024, 0.380), (0.027, 0.390), (0.033, TALL[kind] - 0.012), (0.030, TALL[kind]), (0, TALL[kind])], 11), "wood_light", "matte", lift=0.04)
    if label or kind == "a":
        # Etiket gövdeyi önden sarar: krem kâğıt, ince altın kenar, ortada resim.
        low, high, r = BOTTLES["a"][1]
        rows = [[(sin(a) * q, -cos(a) * q, z) for a in (-0.95 + 1.9 * k / 8 for k in range(9))] for q, z in ((r, high), (r, low))]
        verts = [Vector(v) for row in rows for v in row] + [Vector((v[0] * 0.975, v[1] * 0.975, v[2])) for row in rows for v in row]
        faces = [[i, i + 9, i + 10, i + 1] for i in range(8)] + [[18 + i + 1, 18 + i + 10, 18 + i + 9, 18 + i] for i in range(8)]
        edge = list(range(9)) + list(range(17, 8, -1))
        faces += [[edge[i], edge[(i + 1) % 18], edge[(i + 1) % 18] + 18, edge[i] + 18] for i in range(18)]
        p.add((verts, faces), "cream", "matte", tones=lambda v, t, w: 0.62)
        for z in (low + 0.007, high - 0.007):
            p.add(tube([(sin(a) * r, -cos(a) * r, z) for a in (-0.90 + 1.8 * k / 8 for k in range(9))], 0.0022, 4), "gold", lift=0.02)
        if label:
            p.add(joined([orb((0.0105, 0.004, 0.0105), (x, -(r * r - x * x) ** 0.5 - 0.0005, z), 6, 3) for x, z in ((-0.018, 0.104), (0.0, 0.106), (0.018, 0.104), (-0.009, 0.089), (0.009, 0.089), (0.0, 0.074))]), "purple", "glaze", lift=0.08)
            p.add(plate([(-0.016, 0.0), (0.0, -0.006), (0.016, 0.0), (0.0, 0.012)], 0.004, 0.001, (0.004, 0.001 - r, 0.119)), "green", "matte", lift=0.10)
        else:
            p.add(plate(heart(0.021, (0, 0.096), 14)[::-1], 0.0034, 0.0010, (0, 0.0012 - r, 0)), "red" if color == "brown" else "gold_dark", "glaze", lift=0.08)
    elif kind == "b":
        # Boynuna ip bağlı, ipin ucunda tahta künye.
        p.add(ring(0.0385, 0.0058, (0, 0, 0.304), 12, tube_sides=5), "wood_light", "matte", lift=0.06)
        p.add(wire([(0.012, -0.040, 0.300), (0.030, -0.086, 0.252), (0.036, -0.112, 0.220)], 0.0038, 4, 2), "wood_light", "matte", lift=0.06)
        p.add(plate([(-0.018, -0.030), (0.018, -0.030), (0.022, 0.014), (0.0, 0.032), (-0.022, 0.014)], 0.007, 0.002, (0.038, -0.119, 0.190), (-0.50, 0.10, 0.28)), "wood", "matte", lift=0.10)
    else:
        # Karnı örme sepetli.
        for k in range(5):
            z = 0.014 + 0.026 * k
            r = next(a + (b - a) * (z - y) / (h - y) for (a, y), (b, h) in zip(body, body[1:]) if y <= z <= h)
            p.add(ring(r + 0.001, 0.0125, (0, 0, z), 18, tube_sides=5), "wood_light", "matte", tones=lambda v, t, w, s=k % 2: 0.34 + 0.40 * t + (0.08 if int(9 * (pi + atan2(v.y, v.x)) / pi) % 2 == s else -0.06))
    size = 2 * fat
    return finish([p], (size + (0.002 if kind != "c" else 0.003), TALL[kind], size + (0.002 if kind != "c" else 0.003)), reach=0.10)


# --- Kitaplar ---

def _book(p, x, wide, color, dice, mark, lean=0.0):
    """Ayakta duran kitap: sırtı öne (-Y) bakar, sayfaları arkada, üstünde kurdelesi."""
    tall, deep, y0, y1 = 0.300, 0.219, -0.113, 0.106
    put = lambda shape: placed(shape, (x, 0, 0), (0, lean, 0))
    w = wide / 2
    for side in (-1, 1):
        p.add(put(box((0.010, deep - 0.020, tall), (side * (w - 0.005), 0.0065, 0), 0.0035)), color, "matte", tones=lambda v, t, q: 0.10 + 0.50 * t)
    spine = [(cos(a) * w, -sin(a) * 0.024) for a in (pi * k / 6 for k in range(7))]
    ring_ = [(a, b + y0 + 0.024) for a, b in spine] + [(-w + 0.010, y0 + 0.030), (w - 0.010, y0 + 0.030)]
    n = len(ring_)
    verts = [Vector((a, b, z)) for z in (-tall / 2, tall / 2) for a, b in ring_]
    p.add(put((verts, [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)])), color, "matte", tones=lambda v, t, q: 0.12 + 0.50 * t)
    for z in (-0.112, -0.080, 0.080, 0.112):
        line = [(cos(a) * (w + 0.0024), y0 + 0.024 - sin(a) * 0.0264, z) for a in (pi * k / 6 for k in range(7))]
        p.add(put(tube(line, 0.0036, 4)), "gold", lift=0.0)
    p.add(put(box((wide - 0.022, deep - 0.034, tall - 0.016), (0, 0.004, 0), 0)), "cream", "matte", tones=lambda v, t, q: 0.52 + 0.10 * ((round(v.x * 700) + round(v.z * 9)) % 2))
    for k in range(3):  # sayfa araları
        z = (k - 1) * (wide - 0.040) / 3
        p.add(put(box((0.0016, 0.0024, tall - 0.020), (z, deep / 2 - 0.0130, 0), 0)), "cream", "matte", tones=lambda v, t, q: 0.24)
    shape = {"heart": heart(w * 0.52, (0, 0), 12)[::-1], "star": [(cos(HALF + pi * k / 5) * r, sin(HALF + pi * k / 5) * r) for k in range(10) for r in ((w * 0.58) if k % 2 == 0 else w * 0.26,)],
             "moon": [(cos(a) * w * 0.52, sin(a) * w * 0.52) for a in (0.9 + 4.5 * k / 9 for k in range(10))] + [(cos(a) * w * 0.40 + w * 0.17, sin(a) * w * 0.40) for a in (5.1 - 3.9 * k / 7 for k in range(8))]}[mark]
    p.add(put(plate(shape, 0.0050, 0.0012, (0, y0 + 0.0032, 0.0))), "gold", lift=0.06)
    p.add(put(wire([(w * 0.25, y1 - 0.030, tall / 2 - 0.012), (w * 0.28, y1 - 0.014, tall / 2 - 0.020), (w * 0.34, y1 - 0.004, tall / 2 - 0.075), (w * 0.22, y1 - 0.002, tall / 2 - 0.110)], 0.0042, 4, 2, squash=0.4)), "red" if color != "red" else "gold", "matte", lift=0.04)


def book_single():
    p = Piece("book_single", smooth=40)
    _book(p, 0, 0.156, "red", random.Random(1), "star")
    return finish([p], (0.156, 0.300, 0.219), floor=False, reach=0.05)


def book_set():
    p, dice = Piece("book_set", smooth=40), random.Random(1)
    for x, color, mark in ((-0.156, "purple", "moon"), (0.0, "teal", "star"), (0.156, "red", "heart")):
        _book(p, x, 0.1545, color, dice, mark)
    return finish([p], (0.468, 0.300, 0.219), floor=False, reach=0.05)


# --- Yastıklar ---

def pillow(name, color, cord):
    """Dört köşesi püsküllü, ortası düğmeli kabarık yastık."""
    p = Piece(name, smooth=70)
    n, w, d, h = 10, 0.246, 0.186, 0.078
    def at(i, j, s):
        x, y = 2 * i / (n - 1) - 1, 2 * j / (n - 1) - 1
        puff = max((1 - abs(x) ** 3.2) * (1 - abs(y) ** 3.2), 0.0) ** 0.42
        dent = 0.55 * max(1 - (x * x + y * y) ** 0.5 * 3.0, 0.0)
        pinch = 1 - 0.075 * (1 - abs(x) ** 2) * abs(y) ** 4, 1 - 0.075 * (1 - abs(y) ** 2) * abs(x) ** 4
        fold = 0.05 * sin(6 * (x + y)) * (1 - puff)
        return Vector((x * w * pinch[1], y * d * pinch[0], s * h * max(puff - dent + fold * puff, 0.0)))
    # İki yüz kenarda aynı köşeleri paylaşır; ayrı kalırlarsa açık yüzeyin yönü ters çıkabilir.
    index = {}
    for s in (1, -1):
        for j in range(n):
            for i in range(n):
                index.setdefault((i, j, 0 if i in (0, n - 1) or j in (0, n - 1) else s), len(index))
    verts = [at(i, j, s) for i, j, s in index]
    corner = lambda i, j, s: index.get((i, j, 0), index.get((i, j, s)))
    faces = [[corner(i + a, j + b, s) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))][::s] for s in (1, -1) for j in range(n - 1) for i in range(n - 1)]
    p.add((verts, faces), color, "matte", tones=lambda v, t, q: 0.34 + 0.50 * t + 0.10 * q.z)
    edge = [at(i, 0, 0) for i in range(n)] + [at(n - 1, j, 0) for j in range(1, n)] + [at(i, n - 1, 0) for i in range(n - 2, -1, -1)] + [at(0, j, 0) for j in range(n - 2, 0, -1)]
    p.add(tube(edge, 0.0062, 5, closed=True), cord, "matte", lift=0.10)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = Vector((sx * w, sy * d, 0))
            way = Vector((sx, sy, 0)).normalized()
            p.add(orb(0.0115, tuple(c), 6, 4), cord, "matte", lift=0.12)
            p.add(tube([c + way * 0.004, c + way * 0.018, c + way * 0.030], [0.006, 0.0085, 0.0105], 6), cord, "matte", lift=0.06)
    for s in (1, -1):
        p.add(orb((0.017, 0.017, 0.008), (0, 0, s * h * 0.47), 8, 4), cord, "matte", lift=0.12)
    return finish([p], (0.520, 0.160, 0.400), floor=False, reach=0.08)


CATALOG = {"props": {
    "candle": candle, "candle_triple": candle_triple,
    "plate": lambda: plate_empty("plate", 0.2425), "plate_small": lambda: plate_empty("plate_small", 0.1215), "plate_stack": plate_stack,
    "plate_food_a": plate_food_a, "plate_food_b": plate_food_b,
    "bottle_a_brown": lambda: bottle("a", "brown"), "bottle_a_green": lambda: bottle("a", "green"), "bottle_a_labeled_green": lambda: bottle("a", "green", True),
    "bottle_b_brown": lambda: bottle("b", "brown"), "bottle_b_green": lambda: bottle("b", "green"),
    "bottle_c_brown": lambda: bottle("c", "brown"), "bottle_c_green": lambda: bottle("c", "green"),
    "book_single": book_single, "book_set": book_set,
    "pillow_a": lambda: pillow("pillow_a", "yellow", "red"), "pillow_b": lambda: pillow("pillow_b", "blue", "gold"),
}}
