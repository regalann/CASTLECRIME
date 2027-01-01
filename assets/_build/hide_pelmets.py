"""Saklanılan perdenin kornişi: her şatonunki kendinindir (visuals/rooms/hiding_looks.gd). Perdenin kırmızısı her şatoda
aynı kalır, uzaktan o tanıtır; değişen yalnız çubuğun önündeki tahtadır.

Ölçüler perdenin kendi yerindedir (hideaways.hide_curtain): önü -Y, çubuk z = 3,20'de, halkaları 3,24'te, kıvrımları
y = -0,08'e kadar gelir, duvar y = 0,31'dedir. Kirişlerin altı 3,57'dir.
"""
import random
from math import cos, pi, sin, tau

from clockworks import circle, plate
from doorcases import Open, dome, lid
from gilding import HALF, Piece, Vector, box, curve, finish, leaf, melted, orb, placed, ring, slab, tube, turned, wire
from hide_chests import GOOSE, WHITE, _skull
from hide_crowns import _mask, _mirrored, _plait, _smooth
from railings import tone
from room_doors import moved, paw, star
from talking_doors import Skin
from wells import _cog, _put

HALF_W = 1.345       # m, tahtanın yarısı: çubuğun uçlarını da örter
FACE = -0.128        # tahtanın önü
BACK = -0.104
WALL = 0.300
LOW, HIGH = 3.085, 3.330


def _start(name):
    return Piece(f"pelmet_{name}", smooth=46)


def _box(p, low, high, color="wood", lift=0.0, cap="wood_dark", kind="matte"):
    """Kutu korniş: önü verilen çizgilerle kesilmiş tahta, iki yanı ve üstü düz. low, high: x'e göre (x, z) noktaları."""
    outline = low + high[::-1]
    n = len(outline)
    verts = [Vector((x, FACE, z)) for x, z in outline] + [Vector((x, BACK, z)) for x, z in outline]
    faces = [[i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)]
    k = len(low)
    m = len(high)
    # Ön ve arka yüz dikey dilimlerle örülür: alt ve üst çizgide eşit sayıda nokta vardır
    assert k == m, (k, m)
    for i in range(k - 1):
        quad = [i, i + 1, n - 2 - i, n - 1 - i]
        faces += [quad, [n + q for q in quad[::-1]]]
    p.add((verts, faces), color, kind, lift=lift)
    for s in (1, -1):
        p.add(box((0.024, WALL - BACK, 0.190), (s * (HALF_W - 0.014), (WALL + BACK) / 2, 3.215), 0.005), color, kind, lift=lift - 0.06)
    p.add(box((2 * HALF_W + 0.030, WALL - FACE + 0.016, 0.026), (0, (WALL + FACE) / 2 - 0.008, HIGH + 0.008), 0.008), cap, kind, lift=0.04)


def _edge(make, count=48):
    return [(x, make(x)) for x in (-HALF_W + 2 * HALF_W * k / count for k in range(count + 1))]


def _scallop(x, count, deep, sharp=0.75):
    """Yarım daire dilimler: birleştikleri yerde yukarıda, ortalarında aşağıda."""
    t = (x + HALF_W) / (2 * HALF_W) * count % 1.0
    return -deep * sin(pi * t) ** sharp


def _straight(count=48):
    return _edge(lambda x: HIGH, count)


def _sign(p, outline, x, z, color, kind="matte", deep=0.012, edge=0.005, **more):
    _put(p, Open(placed(tuple(lid(outline, deep, edge)), (x, FACE, z))), color, kind, **more)


def _done(p):
    return finish([p], floor=False, reach=0.16)


# --- 1: kedi kafası, patiler, uçlarında yumak ---
def pelmet_cat():
    p = _start("cat")
    _box(p, _edge(lambda x: LOW + 0.050 + _scallop(x, 9, 0.056)), _straight())
    p.add(tube([(x, FACE - 0.004, z) for x, z in _edge(lambda x: LOW + 0.052 + _scallop(x, 9, 0.056), 54)], 0.009, 5), "cream", "matte", lift=0.04)
    for k in range(9):
        x = (k - 4) * 2 * HALF_W / 9
        if k != 4:
            for outline in paw(0, 0, 0.056):
                _sign(p, outline, x, 3.176, "cream", deep=0.009, edge=0.003, tones=tone(0.58, 0.08))
    head = _mirrored(_smooth([(0, 0.100), (0.080, 0.094), (0.110, 0.096)], 2, False)[:-1] + _smooth([(0.110, 0.096), (0.150, 0.176), (0.186, 0.212)], 2, False)[:-1]
                     + _smooth([(0.186, 0.212), (0.206, 0.120), (0.206, 0.000), (0.160, -0.090), (0.080, -0.124), (0, -0.130)], 2, False))
    p.add(plate(head, 0.040, 0.012, (0, FACE + 0.004, 3.236), centre=(0, 0)), "orange", "matte", lift=-0.10)
    y = FACE - 0.038
    at = lambda x, z, out=0.0: (x, y - out, 3.236 + z)
    for s in (1, -1):
        _put(p, Open(placed(tuple(lid(_smooth([(s * 0.126, 0.094), (s * 0.152, 0.146), (s * 0.178, 0.172), (s * 0.190, 0.090)], 2), 0.006, 0.003)), (0, y, 3.236))), "pink", "matte", lift=0.0)
        p.add(wire([at(s * 0.046, 0.022, 0.003), at(s * 0.072, 0.006, 0.003), at(s * 0.104, 0.008, 0.003), at(s * 0.128, 0.026, 0.003)], [0.004, 0.009, 0.009, 0.004], 7, 3), "black", "glaze", lift=-0.06)
        for z, drop in ((-0.020, 0.012), (-0.042, 0.0), (-0.062, -0.014)):
            p.add(wire([at(s * 0.110, z, 0.002), at(s * 0.190, z + drop * 0.6, 0.018), at(s * 0.270, z + drop * 1.6, 0.012)], [0.0065, 0.0055, 0.0025], 6, 2), "white", "matte", lift=0.04)
        p.add(orb((0.044, 0.024, 0.030), at(s * 0.033, -0.052, 0.0), 11, 7), "cream", "matte", lift=0.0)
    p.add(orb((0.022, 0.016, 0.015), at(0, -0.030, 0.020), 10, 6), "pink", "glaze", lift=0.0)
    for x in (-0.040, 0, 0.040):
        p.add(wire([at(x, 0.092 - abs(x) * 0.1, 0.001), at(x * 0.8, 0.050, 0.001)], [0.009, 0.003], 6, 1), "wood_dark", "matte", lift=0.0)
    for s in (1, -1):   # uçlarındaki yumaklar
        c = Vector((s * (HALF_W - 0.060), FACE + 0.060, HIGH + 0.088))
        p.add(orb(0.072, c, 14, 9), "red", "matte", lift=-0.10)
        for k, tilt in enumerate((0.3, 1.2, 2.1, 2.8)):
            p.add(ring(0.0715, 0.0065, c, 18, (tilt, 0.5 * k, 0), 5), "red", "matte", lift=0.04)
        p.add(wire([c + Vector((s * -0.040, -0.062, -0.020)), (c.x - s * 0.080, FACE - 0.012, HIGH - 0.010), (c.x - s * 0.040, FACE - 0.012, HIGH - 0.090), (c.x - s * 0.090, FACE - 0.014, LOW + 0.010)], [0.0065, 0.006, 0.006, 0.004], 5, 4), "red", "matte", lift=0.0)
    return _done(p)


# --- 2: arka arkaya yürüyen kazlar, buğdaydan kordon ---
def pelmet_goose():
    p = _start("goose")
    _box(p, _edge(lambda x: LOW + 0.020 + 0.022 * cos(x * pi / HALF_W)), _straight())
    for k in range(6):
        x = (k - 2.5) * 0.420
        size = 0.80 if k != 5 else 0.96
        face = lambda points: [(a * size, b * size) for a, b in points]
        z = 3.176 + 0.012 * (k % 2)
        _sign(p, _smooth(face(GOOSE), 2), x, z, "white", deep=0.018, edge=0.007, tones=lambda v, t, way: 0.52 + 0.20 * way.z + 0.10 * t)
        _sign(p, face([(0.114, 0.178), (0.158, 0.158), (0.112, 0.148)]), x, z, "orange", deep=0.014, edge=0.003, tones=tone(0.50, 0.10))
        _sign(p, face([(0.040, 0.104), (0.102, 0.096), (0.104, 0.122), (0.044, 0.130)]), x, z, "blue", deep=0.024, edge=0.004, tones=tone(0.48, 0.16))
        _sign(p, face([(0.046, 0.112), (0.030, 0.050), (0.006, 0.060), (0.030, 0.122)]), x, z, "blue", deep=0.023, edge=0.004, tones=tone(0.42, 0.16))
        _sign(p, _smooth(face([(-0.100, 0.030), (-0.020, 0.036), (0.040, 0.014), (0.006, -0.022), (-0.050, -0.016)]), 2), x, z, "white", deep=0.024, edge=0.006, tones=tone(0.64, 0.10))
        for e in (-0.030, 0.030):
            _sign(p, face([(e - 0.006, -0.056), (e - 0.004, -0.080), (e - 0.012, -0.096), (e + 0.034, -0.096), (e + 0.008, -0.078), (e + 0.008, -0.056)]), x, z, "orange", deep=0.010, edge=0.002, tones=tone(0.46, 0.10))
        p.add(orb((0.0065, 0.004, 0.0075), (x + 0.088 * size, FACE - 0.018, z + 0.172 * size), 8, 5), "black", "glaze", tones=tone(0.16, 0.0))
    for s in (1, -1):   # ortadan iki yana yatan başaklar
        for k in range(13):
            x = s * (0.055 + 0.098 * k)
            for e in (1, -1):
                p.add(placed(orb((0.016, 0.014, 0.044), (0, 0, 0), 7, 5), (x, FACE - 0.008, HIGH + 0.040 + e * 0.016), (0, s * (HALF - e * 0.42), 0)), "yellow", "matte", lift=-0.02 + 0.06 * (k % 2))
        p.add(tube([(s * 0.02, FACE - 0.006, HIGH + 0.040), (s * 1.28, FACE - 0.006, HIGH + 0.040)], 0.0075, 5), "yellow", "matte", lift=-0.10)
        p.add(placed(leaf(0.150, 0.080, 0.018, ribs=3), (s * 0.016, FACE - 0.030, HIGH + 0.040), (0, s * 1.20, 0)), "blue", "matte", lift=0.08)
        p.add(placed(leaf(0.150, 0.052, 0.014, ribs=3), (s * 0.012, FACE - 0.028, HIGH + 0.034), (0, pi - s * 0.42, 0)), "blue", "matte", lift=-0.02)
    p.add(orb(0.024, (0, FACE - 0.040, HIGH + 0.040), 9, 6), "blue", "matte", lift=0.12)
    return _done(p)


# --- 3: birbirini çeviren dişliler, bakır boru ---
def pelmet_gears():
    p = _start("gears")
    _box(p, _edge(lambda x: LOW), _straight(), "copper", -0.08, "gold_dark", "gilt")
    for k in range(15):
        p.add(orb((0.012, 0.008, 0.012), ((k - 7) * 0.184, FACE - 0.002, LOW + 0.026), 7, 4), "gold", "gilt", lift=0.08)
    x = -1.180
    for k, (teeth, r, color) in enumerate(((9, 0.082, "gold_dark"), (14, 0.126, "copper"), (8, 0.072, "steel"), (12, 0.108, "gold_dark"), (16, 0.140, "gold"), (10, 0.090, "copper"), (8, 0.072, "gold_dark"), (13, 0.118, "steel"), (9, 0.082, "copper"), (14, 0.126, "gold_dark"), (8, 0.072, "steel"), (11, 0.096, "copper"))):
        x += r if k else 0.0
        _cog(p, teeth, r, r * 0.20, 0.030, (x, FACE - 0.022 - 0.006 * (k % 2), 3.226 + (0.014 if k % 2 else -0.006)), color, (k % 2) * pi / teeth, 5 if r > 0.1 else 4, rot=(0, 0, 0))
        x += r * 1.13
    pipe = [(-HALF_W + 0.030, 0.240, HIGH + 0.060), (-HALF_W + 0.030, FACE + 0.030, HIGH + 0.060), (-HALF_W + 0.110, FACE + 0.010, HIGH + 0.060), (0, FACE + 0.010, HIGH + 0.060), (HALF_W - 0.110, FACE + 0.010, HIGH + 0.060), (HALF_W - 0.030, FACE + 0.030, HIGH + 0.060), (HALF_W - 0.030, 0.240, HIGH + 0.060)]
    p.add(wire(pipe, 0.028, 10, 4), "copper", "gilt", lift=0.04)
    for x in (-1.0, -0.5, 0.0, 0.5, 1.0):
        p.add(placed(turned([(0.028, -0.018), (0.040, -0.014), (0.040, 0.014), (0.028, 0.018)], 12), (x, FACE + 0.010, HIGH + 0.060), (0, HALF, 0)), "gold", "gilt", lift=0.02)
        p.add(box((0.022, 0.050, 0.040), (x, FACE + 0.014, HIGH + 0.030), 0.004), "iron", "gilt", lift=0.0)
    return _done(p)


# --- 4: kanat biçiminde kesilmiş etek, ortada yarasa, uçlarda sönmüş mumlar ---
def pelmet_bat():
    p = _start("bat")
    hem = lambda x: LOW + 0.076 - 0.090 * (1 - sin(pi * (((x + HALF_W) / (2 * HALF_W) * 7 + 0.5) % 1.0)) ** 0.7)
    _box(p, _edge(hem, 56), _straight(56))
    p.add(tube([(x, FACE - 0.003, z + 0.012) for x, z in _edge(hem, 56)], 0.0085, 5), "gold", "gilt", lift=0.04)
    for s in (1, -1):
        rim = [(0.030, 0.060), (0.120, 0.130), (0.250, 0.170), (0.370, 0.140), (0.470, 0.040), (0.500, -0.060)]
        low = []
        for a, b in ((0.500, 0.350), (0.350, 0.200), (0.200, 0.050)):
            low += [(a + (b - a) * t, -0.070 + 0.050 * sin(pi * t)) for t in (0.2, 0.4, 0.6, 0.8, 1.0)]
        wing = [(s * x, z) for x, z in _smooth(rim, 3, False) + low]
        p.add(plate(wing[::s], 0.030, 0.007, (0, FACE + 0.002, 3.240), centre=(s * 0.27, 0.04)), "amethyst", "matte", lift=-0.14)
        y = FACE - 0.030
        p.add(wire([(s * x, y, 3.240 + z) for x, z in rim], [0.016, 0.016, 0.015, 0.013, 0.010, 0.005], 7, 3), "blue_dark", "matte", lift=0.06)
        for x in (0.350, 0.200):
            p.add(wire([(s * 0.250, y, 3.406), (s * (0.250 + (x - 0.250) * 0.6), y - 0.004, 3.290), (s * x, y, 3.174)], [0.011, 0.009, 0.004], 6, 3), "blue_dark", "matte", lift=0.04)
    c = Vector((0, FACE - 0.040, 3.300))
    blobs = [orb((0.066, 0.050, 0.060), c, 12, 9), orb((0.060, 0.044, 0.080), c + Vector((0, 0.010, -0.090)), 12, 8), orb((0.030, 0.026, 0.020), c + Vector((0, -0.042, -0.018)), 9, 6)]
    for s in (1, -1):
        blobs.append(wire([c + Vector((s * 0.034, 0.008, 0.040)), c + Vector((s * 0.066, 0.008, 0.088)), c + Vector((s * 0.076, 0.006, 0.140))], [0.030, 0.025, 0.004], 9, 2, squash=0.6))
    skin = melted(blobs, 0.0100, 560)
    p.add(skin, "blue_dark", "matte", lift=0.02)
    face = Skin(skin)
    for s in (1, -1):
        p.add(orb((0.0155, 0.010, 0.018), face.at(s * 0.028, c.z + 0.012, -0.003), 10, 7), "amethyst", "flame", tones=tone(0.54, 0.0))
        p.add(orb((0.006, 0.005, 0.0105), face.at(s * 0.028, c.z + 0.012, 0.0075), 7, 5), "black", "glaze", tones=tone(0.14, 0.0))
        p.add(wire([face.at(s * 0.011, c.z - 0.028, 0.002), face.at(s * 0.011, c.z - 0.045, 0.008)], [0.006, 0.001], 6, 1), "white", "glaze", lift=0.2)
        for k, (x, high) in enumerate(((1.240, 0.130), (1.120, 0.070), (1.020, 0.100))):   # mum dipleri
            at = Vector((s * x, FACE + 0.060 + 0.020 * (k % 2), HIGH + 0.020))
            p.add(melted([turned([(0.030, 0.0), (0.028, high), (0.0, high + 0.004)], 10, at), orb((0.046, 0.044, 0.018), at + Vector((0, 0, 0.004)), 10, 6), orb((0.012, 0.012, 0.040), at + Vector((s * 0.022, -0.020, high - 0.030)), 7, 5)], 0.0100, 200), "cream", "matte", lift=0.02)
            p.add(tube([at + Vector((0, 0, high)), at + Vector((0.004, 0, high + 0.022))], 0.0035, 5), "black", "matte", lift=-0.1)
    p.add(orb((0.012, 0.008, 0.008), face.at(0, c.z - 0.008, 0.001), 8, 5), "pink", "glaze", lift=-0.04)
    return _done(p)


# --- 5: kat kat kadife, püsküller, ortada iki maske ---
def pelmet_lyre():
    p = _start("lyre")
    _box(p, _edge(lambda x: LOW + 0.100), _straight(), "wood", 0.0, "gold_dark")
    p.add(tube([(x, FACE - 0.004, HIGH - 0.016) for x in (-HALF_W, 0, HALF_W)], 0.012, 6), "gold", "gilt", lift=0.06)
    spots = [-1.300, -0.800, -0.290, 0.290, 0.800, 1.300]
    for a, b in zip(spots, spots[1:]):
        for k in range(4):   # sarkan kıvrımlar
            drop = 0.050 + 0.040 * k
            path = [(a + (b - a) * t, FACE - 0.014 - 0.012 * (3 - k) - 0.014 * sin(pi * t), 3.290 - 0.018 * k - drop * sin(pi * t) ** 0.8) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)]
            p.add(wire(path, [0.014, 0.026, 0.031, 0.031, 0.026, 0.014], 8, 2), "red", "matte", lift=0.04 - 0.06 * (k % 2))
        p.add(wire([(a + (b - a) * t, FACE - 0.020 - 0.012 * sin(pi * t), 3.262 - 0.198 * sin(pi * t) ** 0.8) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)], 0.009, 6, 3), "gold", "gilt", lift=0.06)
    for x in spots:
        if abs(x) > 0.3:
            p.add(orb((0.034, 0.030, 0.034), (x, FACE - 0.040, 3.290), 10, 7), "gold", "gilt", lift=0.08)
            p.add(turned([(0.0, 0.0), (0.019, -0.008), (0.015, -0.030), (0.032, -0.120), (0.0, -0.122)], 10, (x, FACE - 0.046, 3.262)), "gold", "gilt", lift=0.0)
    for k in range(9):
        a = (k - 4) * 0.335
        long = 0.250 - 0.014 * abs(k - 4)
        rib = [(-0.012, 0), (-0.042, long * 0.76), (-0.032, long * 0.94), (0, long), (0.032, long * 0.94), (0.042, long * 0.76), (0.012, 0)]
        p.add(placed(plate(rib, 0.022 + 0.007 * (k % 2), 0.008, centre=(0, long * 0.6)), (0, FACE - 0.014 - 0.0012 * k, 3.244), (0, a, 0)), "gold" if k % 2 == 0 else "gold_dark", "gilt", lift=0.0)
    _mask(p, (-0.108, FACE - 0.040, 3.236), -0.20, True, "cream")
    _mask(p, (0.116, FACE - 0.024, 3.226), 0.24, False, "gold_dark")
    return _done(p)


# --- 6: yarım dümen, halat ve mantar şamandıralar ---
def pelmet_helm():
    p = _start("helm")
    dice = random.Random(66)
    for k, (z0, z1, lift) in enumerate(((LOW, 3.162, -0.06), (3.168, 3.246, 0.04), (3.252, HIGH, -0.02))):   # üst üste üç güverte tahtası
        a, b = HALF_W - dice.uniform(0.0, 0.040), HALF_W - dice.uniform(0.0, 0.040)
        p.add(box((a + b, 0.024, z1 - z0), ((b - a) / 2, (FACE + BACK) / 2, (z0 + z1) / 2), 0.006), "wood", "matte", lift=lift)
        for s in (1, -1):
            p.add(orb((0.011, 0.007, 0.011), (s * 1.18, FACE - 0.001, (z0 + z1) / 2), 7, 4), "iron", "gilt", lift=0.10)
    for s in (1, -1):
        p.add(box((0.024, WALL - BACK, 0.190), (s * (HALF_W - 0.060), (WALL + BACK) / 2, 3.215), 0.005), "wood", "matte", lift=-0.06)
    p.add(box((2 * HALF_W + 0.010, WALL - FACE + 0.016, 0.026), (0, (WALL + FACE) / 2 - 0.008, HIGH + 0.008), 0.008), "wood_dark", "matte", lift=0.04)
    c = Vector((0, FACE - 0.030, 3.270))
    p.add(placed(ring(0.150, 0.022, (0, 0, 0), 26, (HALF, 0, 0), 8), c), "wood_light", "matte", lift=0.0)
    p.add(placed(ring(0.150, 0.007, (0, 0, 0.018), 26, (HALF, 0, 0), 5), c + Vector((0, -0.004, 0))), "gold", "gilt", lift=0.06)
    for k in range(8):
        a = tau * (k + 0.5) / 8
        way = Vector((sin(a), 0, cos(a)))
        p.add(wire([c + way * 0.030, c + way * 0.090, c + way * 0.150, c + way * 0.176, c + way * 0.204, c + way * 0.228], [0.012, 0.017, 0.012, 0.011, 0.018, 0.010], 8, 2), "wood_light", "matte", lift=-0.06)
    p.add(placed(turned([(0.0, 0.0), (0.046, 0.0), (0.046, 0.024), (0.030, 0.036), (0.0, 0.040)], 16), c + Vector((0, 0.008, 0)), (HALF, 0, 0)), "gold", "gilt", lift=0.04)
    for s in (1, -1):
        for a, b in ((0.235, 0.720), (0.720, 1.240)):
            _plait(p, [(s * (a + (b - a) * t), FACE - 0.022, 3.250 - 0.110 * sin(pi * t) ** 0.9) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)], 0.019, "cream", turns=7.0)
        for x in (0.720, 1.240):
            p.add(melted([orb((0.040, 0.028, 0.034), (s * x, FACE - 0.020, 3.250), 10, 7), orb((0.026, 0.026, 0.044), (s * x + 0.012, FACE - 0.024, 3.240), 9, 6)], 0.0115, 130), "cream", "matte", lift=0.04)
        for x, z, color in ((0.478, 3.140, "ruby"), (0.980, 3.140, "teal")):   # halata geçmiş şamandıra
            p.add(placed(turned([(0.0, -0.060), (0.026, -0.056), (0.046, -0.024), (0.046, 0.024), (0.026, 0.056), (0.0, 0.060)], 14), (s * x, FACE - 0.026, z), (0, HALF, 0)), color, "glaze", lift=-0.12)
            p.add(placed(turned([(0.0475, -0.012), (0.0475, 0.012)], 14), (s * x, FACE - 0.026, z), (0, HALF, 0)), "white", "glaze", lift=0.06)
    return _done(p)


# --- 7: kar yığını, sarkan buzlar, kar taneleri ---
def pelmet_frost():
    p, dice = _start("frost"), random.Random(71)
    _box(p, _edge(lambda x: LOW + 0.040), _straight())
    arm = [(0.040, 0.100), (0.040, 0.420), (0.200, 0.560), (0.200, 0.700), (0.040, 0.580), (0.040, 0.900)]
    for x, r in ((-1.02, 0.072), (-0.68, 0.056), (-0.34, 0.072), (0.0, 0.088), (0.34, 0.072), (0.68, 0.056), (1.02, 0.072)):
        out = []
        for k in range(6):
            a = tau * k / 6
            out += [((u * cos(a) + w * sin(a)) * r, (w * cos(a) - u * sin(a)) * r) for u, w in [(-u, w) for u, w in arm] + [(0, 1.0)] + arm[::-1]]
        _sign(p, out, x, 3.214, "white", deep=0.012, edge=0.0025, tones=tone(0.58, 0.14))
    for k in range(25):
        x = -1.270 + 0.1058 * k + dice.uniform(-0.016, 0.016)
        long = dice.uniform(0.050, 0.150)
        p.add(wire([(x, FACE + 0.010, LOW + 0.056), (x, FACE + 0.006, LOW + 0.040 - long)], [0.019, 0.0015], 6, 1), "diamond", "glaze", lift=-0.04)
    heap = []
    for k in range(13):
        x = -1.260 + 0.210 * k
        heap.append(orb((0.160, 0.170, dice.uniform(0.040, 0.062)), (x, 0.060, HIGH + 0.020), 12, 7))
        heap.append(orb((dice.uniform(0.080, 0.120), 0.060, 0.036), (x + dice.uniform(-0.04, 0.04), FACE - 0.004, HIGH + 0.012 - 0.016 * (k % 2)), 10, 6))
    for x, r in ((-0.620, 0.100), (0.540, 0.120), (1.060, 0.080)):
        heap.append(orb((r * 1.7, 0.110, r * 0.84), (x, 0.030, HIGH + 0.030), 12, 8))
    p.add(melted(heap, 0.0240, 1500), "white", "matte", tones=WHITE)
    return _done(p)


# --- 8: yan yana kalemler ---
def pelmet_abacus():
    p = _start("abacus")
    colors = ("ruby", "orange", "yellow", "green", "sapphire", "amethyst")
    n = 21
    wide = 2 * HALF_W / n
    for k in range(n):
        x = -HALF_W + wide * (k + 0.5)
        color = colors[k % 6]
        tall = 0.030 * sin(pi * (k + 0.5) / n) + (0.016 if k % 2 else 0.0)
        top, low = HIGH - 0.050 + tall, LOW + 0.018 - 0.016 * (k % 2)
        r = wide / 2 * 0.985
        p.add(turned([(r, low), (r, top)], 6, (x, FACE + 0.022, 0), squash=(1.15, 1)), color, "matte", tones=lambda v, t, way: 0.40 - 0.16 * way.y)
        p.add(turned([(r, top), (r * 0.34, top + 0.084), (0.0, top + 0.084)], 6, (x, FACE + 0.022, 0), squash=(1.15, 1)), "leather", "matte", tones=lambda v, t, way: 0.72 - 0.10 * way.y)
        p.add(turned([(r * 0.36, top + 0.080), (0.0, top + 0.116)], 6, (x, FACE + 0.022, 0), squash=(1.15, 1)), color, "matte", tones=tone(0.34, 0.0))
        p.add(turned([(0.0, low - 0.040), (r * 0.90, low - 0.034), (r * 0.94, low)], 6, (x, FACE + 0.022, 0), squash=(1.15, 1)), "pink", "matte", tones=tone(0.50, 0.10))
        p.add(turned([(r * 1.03, low), (r * 1.03, low + 0.026)], 6, (x, FACE + 0.022, 0), squash=(1.15, 1)), "gold", "gilt", lift=0.0)
    for s in (1, -1):
        p.add(box((0.024, WALL - BACK, 0.190), (s * (HALF_W - 0.014), (WALL + BACK) / 2 + 0.030, 3.200), 0.005), "wood", "matte", lift=-0.06)
    # Ortada ayıcığın yüzü
    c = Vector((0, FACE - 0.050, 3.236))
    skin = melted([orb((0.146, 0.060, 0.128), c, 16, 11), orb((0.064, 0.044, 0.050), c + Vector((0, -0.048, -0.034)), 11, 8)] + [orb((0.054, 0.032, 0.054), c + Vector((s * 0.112, 0.010, 0.100)), 11, 8) for s in (1, -1)], 0.0150, 620)
    p.add(skin, "leather", "matte", lift=0.10)
    face = Skin(skin)
    for s in (1, -1):
        p.add(orb((0.017, 0.011, 0.020), face.at(s * 0.054, c.z + 0.024, -0.002), 10, 7), "black", "glaze", tones=tone(0.16, 0.0))
        p.add(orb(0.0055, face.at(s * 0.054 - 0.005, c.z + 0.032, 0.008), 6, 4), "white", "glaze", lift=0.3)
        p.add(orb((0.034, 0.012, 0.034), c + Vector((s * 0.112, -0.020, 0.100)), 11, 6), "pink", "matte", lift=0.0)
        p.add(face.patch(s * 0.094, c.z - 0.020, 0.022, 0.017, 0.003, n=12), "pink", "matte", tones=tone(0.60, 0.0))
    p.add(orb((0.026, 0.016, 0.018), face.at(0, c.z - 0.008, 0.001), 10, 6), "black", "glaze", tones=tone(0.16, 0.0))
    p.add(wire([face.at(-0.030, c.z - 0.050, 0.001), face.at(0, c.z - 0.064, 0.001), face.at(0.030, c.z - 0.050, 0.001)], [0.003, 0.006, 0.003], 6, 3), "black", "matte", lift=-0.1)
    return _done(p)


# --- 9: ayın evreleri, uçlarda ışıyan şişeler, sarmaşık ---
def pelmet_flasks():
    p = _start("flasks")
    _box(p, _edge(lambda x: LOW + 0.030 + _scallop(x, 5, 0.040, 1.0)), _straight())
    p.add(tube([(x, FACE - 0.003, z + 0.006) for x, z in _edge(lambda x: LOW + 0.030 + _scallop(x, 5, 0.040, 1.0))], 0.0080, 5), "gold", "gilt", lift=0.04)
    for k in range(7):   # yeni aydan dolunaya, sonra geri
        x = (k - 3) * 0.300
        r = 0.082 if k == 3 else 0.062
        _sign(p, circle(r + 0.014, 22), x, 3.212, "amethyst", deep=0.010, edge=0.004, tones=tone(0.20, 0.06))
        side = 1 if k < 3 else -1
        if k == 3:
            outline = circle(r, 22)
        else:
            bulge = (0.72, 0.10, -0.55)[min(k, 6 - k)]   # içteki yayın x'i
            arc = [(cos(a) * r, sin(a) * r) for a in (-HALF + pi * i / 10 for i in range(11))]
            outline = [(side * u, w) for u, w in arc + [(u * bulge, w) for u, w in arc[-2:0:-1]]]
        p.add(placed(slab(outline, 0.008), (x, FACE - 0.013, 3.212)), "silver" if k != 3 else "gold", "gilt", lift=-0.08)
    sleepy = (0, FACE - 0.018, 3.212)
    for s in (1, -1):
        p.add(wire([(s * 0.016, sleepy[1], 3.226), (s * 0.030, sleepy[1], 3.218), (s * 0.044, sleepy[1], 3.226)], [0.002, 0.004, 0.002], 5, 3), "gold_dark", "matte", lift=-0.2)
    p.add(wire([(-0.018, sleepy[1], 3.188), (0, sleepy[1], 3.180), (0.018, sleepy[1], 3.188)], [0.002, 0.004, 0.002], 5, 3), "gold_dark", "matte", lift=-0.2)
    for s in (1, -1):
        for k, (x, rows, neck, color, fill, glow) in enumerate(((1.230, [(0.036, 0.0), (0.064, 0.022), (0.072, 0.050), (0.058, 0.080), (0.032, 0.102), (0.019, 0.114)], 0.019, "emerald" if s > 0 else "amethyst", 0.062, 0.44),
                                                               (1.090, [(0.052, 0.0), (0.056, 0.010), (0.036, 0.066), (0.019, 0.110)], 0.018, "sapphire" if s > 0 else "flame", 0.046, 0.46))):
            at = (s * x, FACE + 0.090, HIGH + 0.006)
            level = next(a[0] + (b[0] - a[0]) * (fill - a[1]) / (b[1] - a[1]) for a, b in zip(rows, rows[1:]) if b[1] >= fill)
            p.add(turned([(0.0, 0.0)] + [(r, z) for r, z in rows if z < fill] + [(level, fill)], 14, at), color, "flame", tones=tone(glow, 0.10))
            p.add(turned([(level * 1.05, fill - 0.004), (level * 1.05, fill + 0.006)] + [(r, z) for r, z in rows if z > fill + 0.010] + [(neck, rows[-1][1] + 0.034), (neck * 1.35, rows[-1][1] + 0.040), (neck * 1.35, rows[-1][1] + 0.050), (0.0, rows[-1][1] + 0.050)], 14, at), "diamond", "glaze", lift=-0.10)
            p.add(turned([(neck * 0.95, 0.0), (neck * 1.15, 0.026), (0.0, 0.030)], 9, (at[0], at[1], at[2] + rows[-1][1] + 0.048)), "leather", "matte", lift=0.10)
    return _done(p)


# --- 10: alev dilimli tahta, iki ucunda boynuz, pençeler ---
def pelmet_flames():
    p = _start("flames")
    _box(p, _edge(lambda x: LOW + 0.030 + _scallop(x, 7, 0.036, 1.0)), _straight())
    for k in range(13):   # üstten yükselen alev dilleri
        x = (k - 6) * 0.196
        lean, tall = (1 if k > 6 else -1 if k < 6 else 0), 0.140 + 0.050 * (k % 2) + 0.030 * (k == 6)
        for size, color, kind, out, shade in ((1.0, "ruby", "matte", 0.000, tone(0.30, 0.16)), (0.66, "orange", "matte", 0.010, tone(0.44, 0.14)), (0.36, "flame", "flame", 0.019, tone(0.42, 0.0))):
            w, h = 0.100 * size, tall * (0.34 + 0.66 * size)
            tongue = _smooth([(-w, 0.0), (-w * 0.90, h * 0.36), (-w * 0.30 + lean * 0.010, h * 0.62), (lean * 0.044 * size, h), (w * 0.52 + lean * 0.016, h * 0.56), (w, h * 0.24), (w * 0.94, 0.0)], 2, False)
            _put(p, Open(placed(tuple(lid(tongue, 0.012, 0.004)), (x, FACE - 0.006 - 0.002 * (k % 2) - out, HIGH - 0.030 + 0.2 * out))), color, kind, tones=shade)
    for k in range(7):   # altta pullar, arasında yaldız çivi
        x = (k - 3) * 2 * HALF_W / 7
        for row, (count, z) in enumerate(((3, 3.214), (2, 3.160))):
            for i in range(count):
                u = x + (i - (count - 1) / 2) * 0.100
                scale = [(-0.046, 0.034), (-0.046, 0.0), (-0.028, -0.032), (0.0, -0.050), (0.028, -0.032), (0.046, 0.0), (0.046, 0.034)]
                _sign(p, scale, u, z, "iron" if (i + k + row) % 3 else "gold_dark", "gilt", deep=0.012 - 0.004 * row, edge=0.006, tones=tone(0.34, 0.34))
    for s in (1, -1):
        path = curve([(s * (HALF_W - 0.100), FACE + 0.060, HIGH + 0.010), (s * (HALF_W - 0.040), FACE + 0.050, HIGH + 0.070), (s * (HALF_W + 0.030), FACE + 0.030, HIGH + 0.100), (s * (HALF_W + 0.060), FACE + 0.010, HIGH + 0.160)], 5)
        radii = [0.048 * (1 - (k / (len(path) - 1)) ** 1.5) + 0.003 for k in range(len(path))]
        p.add(tube(path, [r * (1.10 if k % 3 == 0 else 0.94) for k, r in enumerate(radii)], 10), "gold_dark", "gilt", tones=lambda v, t, way: 0.34 + 0.40 * min(max((v.z - HIGH) / 0.16, 0.0), 1.0))
        for k in range(3):   # kenarı kavrayan pençe
            x = s * (1.150 + 0.050 * k)
            p.add(wire([(x, FACE + 0.030, HIGH + 0.034), (x, FACE - 0.020, HIGH + 0.030), (x, FACE - 0.034, HIGH - 0.016), (x, FACE - 0.016, HIGH - 0.070)], [0.024, 0.024, 0.018, 0.002], 8, 2), "black", "glaze", lift=0.08)
    return _done(p)


CATALOG = {"decor": {f.__name__: f for f in (pelmet_cat, pelmet_goose, pelmet_gears, pelmet_bat, pelmet_lyre, pelmet_helm, pelmet_frost, pelmet_abacus, pelmet_flasks, pelmet_flames)}}
