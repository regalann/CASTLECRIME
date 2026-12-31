"""Duvar dibine yığılanlar: kömür, tahıl, saman, talaş, kum, kar.

Başlangıç yığının ortası, zemin z = 0; duvar +Y'dedir. Alçak ve gevşektirler, basanın ayağı içine batar: yığının kendisi
24 cm'yi, saplanmış bir iki şey 42 cm'yi geçmez. Kapladıkları yer `RoomHeapMesh.BOX` ile aynıdır.
"""
import random
from math import atan2, cos, exp, pi, sin

from gilding import Piece, Vector, box, finish, orb, placed, tube, turned
from hideaways import cloth
from litter import _coal_tones, _lump, _ribbon, _soot
from pegs import _leaf, _leafy

WIDE, DEEP, BACK, HIGH = 0.76, 0.57, 0.30, 0.225


def _reach(a):
    """Yığının `a` yönünde bittiği yer (m)."""
    x, y = cos(a) / WIDE, sin(a) / (BACK if sin(a) > 0 else DEEP)
    return (0.955 + 0.045 * sin(a * 3 + 1.0) + 0.025 * sin(a * 5)) / (x * x + y * y) ** 0.5


def _top(rough=lambda x, y: 0.0, high=HIGH):
    def at(x, y):
        far = min((x * x + y * y) ** 0.5 / _reach(atan2(y, x)), 1.0)
        return high * (1 - far * far) ** 1.12 * (1 + rough(x, y))
    return at


def _mound(p, top, color, tones, rows=8, sides=28):
    verts = [Vector((0, 0, top(0, 0)))]
    for j in range(1, rows + 1):
        for k in range(sides):
            t = 2 * pi * (k + 0.5 * (j % 2)) / sides
            a = atan2(sin(t) * (BACK if sin(t) > 0 else DEEP), cos(t) * WIDE)
            r = _reach(a) * (j / rows) ** 0.92
            x, y = cos(a) * r, sin(a) * r
            verts.append(Vector((x, y, top(x, y) if j < rows else -0.003)))
    faces = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)]
    for j in range(rows - 1):  # sıralar yarım adım kayık: üçgenler eşit dağılır
        a, b, s = 1 + j * sides, 1 + (j + 1) * sides, (j + 1) % 2
        for k in range(sides):
            m = (k + 1) % sides
            faces += ([[a + k, b + k, a + m], [a + m, b + k, b + m]] if s == 0 else [[a + k, b + k, b + m], [a + k, b + m, a + m]])
    p.add((verts, faces), color, "matte", tones=tones)


def _spot(i, count, top, spread=1.0):
    """Yığının yüzünde i. yer; `spread` 1'i geçerse kimisi eteğe dökülür."""
    a, far = i * 2.39996, min(((i + 0.5) / count) ** 0.5 * spread, 0.985)
    r = _reach(a) * far
    x, y = cos(a) * r, sin(a) * r
    return Vector((x, y, top(x, y)))


def coal():
    p, dice = Piece("heap_coal", smooth=25), random.Random(8)
    top = _top(lambda x, y: 0.05 * sin(x * 21) * sin(y * 19))
    _mound(p, top, "black", lambda v, t, w: 0.26 + 0.16 * sin(v.x * 37) * sin(v.y * 41), 6, 20)
    for i in range(64):
        at, size = _spot(i, 64, top, 1.02), dice.uniform(0.040, 0.088)
        if -0.20 < at.x < 0.20 and at.y < -0.28:
            continue
        lump = placed(_lump(size, i + 20), tuple(at + Vector((0, 0, max(size * 0.12, size * 0.80 - at.z)))), (dice.uniform(-0.6, 0.6), dice.uniform(-0.6, 0.6), i * 1.7))
        p.add(lump, "black", "matte", tones=_coal_tones(lump, i))
    _soot(p, (-0.085, -0.375, top(-0.085, -0.375) + 0.030), 0.058, 0.22, 3)
    _soot(p, (0.075, -0.405, top(0.075, -0.405) + 0.016), 0.040, -0.35, 9)
    # Saplanmış kürek
    foot, end = Vector((0.20, -0.06, 0.170)), Vector((0.600, 0.120, 0.392))
    p.add(tube([tuple(foot), tuple(foot.lerp(end, 0.5) + Vector((0, 0, 0.008))), tuple(end)], [0.0145, 0.0135, 0.0135], 8), "wood", "matte")
    way = (end - foot).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    p.add(tube([tuple(end - side * 0.052), tuple(end + side * 0.052)], 0.0140, 8), "wood_dark", "matte", lift=0.08)
    up = side.cross(way)
    rows = [[tuple(foot - way * q + side * w * u + up * (0.026 * u * u - 0.004)) for u in (-1, -0.5, 0, 0.5, 1)] for q, w in ((-0.045, 0.050), (-0.010, 0.086), (0.075, 0.090), (0.155, 0.062))]
    p.add(cloth(rows, tuple(up * -0.007)), "iron", "matte", lift=0.06)
    p.add(tube([tuple(foot + way * 0.060), tuple(foot - way * 0.010)], [0.0190, 0.0210], 8), "iron", "matte", lift=0.10)
    return finish([p], reach=0.08)


def _ear(p, root, way, size=1.0, color="yellow"):
    """Buğday başağı: sapı, iki sıra tanesi, kılçıkları."""
    root, way = Vector(root), Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    p.add(tube([tuple(root), tuple(root + way * 0.17 * size)], [0.0040, 0.0030], 4), color, "matte", lift=-0.10)
    for k in range(10):
        c = root + way * (0.115 + 0.0115 * k) * size + side * (0.0105 if k % 2 else -0.0105) * size
        grain = orb((0.0085 * size, 0.0075 * size, 0.0150 * size), (0, 0, 0), 6, 4)
        p.add(placed(grain, tuple(c), tuple((way + side * (0.35 if k % 2 else -0.35)).to_track_quat("Z", "Y").to_euler())), color, "matte", lift=0.05)


def grain():
    p, dice = Piece("heap_grain", smooth=60), random.Random(5)
    top = _top(lambda x, y: 0.035 * sin(x * 13 + y * 5) + 0.02 * sin(y * 27))
    _mound(p, top, "yellow", lambda v, t, w: 0.36 + 0.14 * sin(v.x * 90 + v.y * 40) * sin(v.y * 110) + 0.10 * w.z)
    for i in range(64):
        at = _spot(i, 64, top, 1.05)
        p.add(placed(orb((0.0165, 0.0085, 0.0075), (0, 0, 0), 6, 4), tuple(at + Vector((0, 0, 0.003))), (0, 0, dice.uniform(0, pi))), "yellow" if i % 4 else "wood_light", "matte", lift=0.10 * (i % 3) - 0.06)
    # Tahta kepçe
    put = lambda shape: placed(shape, (0.170, -0.130, top(0.17, -0.13) + 0.030), (0.95, 0.10, -0.75))
    p.add(put(turned([(0, -0.105), (0.050, -0.100), (0.070, -0.076), (0.075, 0.020), (0.066, 0.020), (0.060, -0.070), (0, -0.086)], 14)), "wood", "matte", lift=0.04)
    p.add(put(turned([(0, -0.104), (0.016, -0.108), (0.015, -0.165), (0.021, -0.205), (0.013, -0.226), (0, -0.228)], 9)), "wood", "matte", lift=0.08)
    for i, (x, y, a) in enumerate(((-0.36, -0.22, 0.5), (-0.27, -0.30, 0.15), (0.45, 0.02, 2.6))):
        _ear(p, (x, y, top(x, y) + 0.012), (cos(a), sin(a) * 0.6, 0.22), 1.15)
    return finish([p], reach=0.08)


def straw():
    p, dice = Piece("heap_straw", smooth=60), random.Random(6)
    top = _top(lambda x, y: 0.10 * sin(x * 11 + 1) * sin(y * 13))
    _mound(p, top, "yellow", lambda v, t, w: 0.28 + 0.12 * sin(v.x * 70 + v.y * 90), 6, 22)
    for i in range(120):
        at = _spot(i, 120, top, 1.02)
        turn = i * 2.39996 * 1.9 + dice.uniform(-0.4, 0.4)
        way = Vector((cos(turn), sin(turn), dice.uniform(-0.05, 0.42))).normalized() * dice.uniform(0.065, 0.120)
        a, b = at - way + Vector((0, 0, 0.012)), at + way + Vector((0, 0, 0.012))
        a, b = (Vector((min(max(q.x, 0.02 - WIDE), WIDE - 0.02), min(max(q.y, 0.02 - DEEP), BACK - 0.01), max(q.z, 0.005))) for q in (a, b))
        p.add(tube([tuple(a), tuple(b)], [0.0052, 0.0044], 4), "yellow" if i % 3 else "wood_light", "matte", lift=-0.08 + 0.05 * (i % 5))
    for i, (x, y, a) in enumerate(((-0.30, -0.24, 2.4), (0.30, -0.10, 0.6))):
        _ear(p, (x, y, top(x, y) + 0.020), (cos(a), sin(a) * 0.5, 0.35), 1.2)
    for x, y in ((0.10, -0.34), (-0.12, -0.18), (0.44, -0.22)):  # araya karışmış papatyalar
        c = Vector((x, y, top(x, y) + 0.030))
        p.add(orb((0.012, 0.012, 0.008), tuple(c + Vector((0, 0, 0.003))), 7, 4), "orange", "matte", lift=0.10)
        for k in range(7):
            a = 2 * pi * k / 7
            p.add(orb((0.0115, 0.0115, 0.0045), tuple(c + Vector((cos(a) * 0.019, sin(a) * 0.019, 0))), 6, 3), "white", "matte", lift=0.05)
    return finish([p], reach=0.08)


def shavings():
    p, dice = Piece("heap_shavings", smooth=60), random.Random(2)
    top = _top(lambda x, y: 0.08 * sin(x * 17) * sin(y * 15 + 1))
    _mound(p, top, "wood_light", lambda v, t, w: 0.34 + 0.12 * sin(v.x * 60 + v.y * 25) * sin(v.y * 70), 6, 22)
    for i in range(38):
        at = _spot(i, 38, top, 1.0)
        r = dice.uniform(0.034, 0.062)
        x, y = max(min(at.x, WIDE - 0.09), 0.09 - WIDE), max(min(at.y, BACK - 0.08), 0.09 - DEEP)
        p.add(_ribbon((x, y, top(x, y) - 0.008), r, r * dice.uniform(0.65, 0.95), dice.uniform(1.1, 1.5), i * 1.3, dice.uniform(0.0, 0.03), 6), "wood_light", "matte", lift=0.06 * (i % 4) - 0.04, tones=lambda v, t, w: 0.42 + 0.34 * t)
    for x, y, a, long in ((0.36, -0.20, 0.5, 0.17), (-0.42, -0.08, 2.0, 0.13), (-0.05, -0.36, -0.3, 0.11)):  # kesik tahta parçaları
        p.add(box((long, 0.052, 0.022), (x, y, top(x, y) + 0.014), 0.003, (0.22, 0.12, a)), "wood", "matte", lift=0.08)
    pencil = turned([(0, 0.0), (0.0085, 0.0), (0.0085, 0.110), (0.0025, 0.132), (0, 0.133)], 6)
    p.add(placed(pencil, (0.120, -0.260, top(0.12, -0.26) + 0.022), (1.75, 0, 0.9)), "teal", "matte")
    return finish([p], reach=0.08)


def sand():
    """Kum: rüzgâr çizgileri, tepesinde bayraklı kumdan kale, saplanmış oyuncak kürek."""
    p = Piece("heap_sand", smooth=60)
    top = _top(lambda x, y: 0.030 * sin(x * 24 + 5 * sin(y * 6)), 0.205)
    _mound(p, top, "wood_light", lambda v, t, w: 0.60 + 0.10 * sin(v.x * 24 + 5 * sin(v.y * 6) + 1.2) + 0.06 * w.z, 10, 34)
    warm = lambda v, t, w: 0.54 + 0.18 * t
    z = top(-0.06, -0.02) - 0.020
    for x, y, r, tall in ((-0.06, -0.02, 0.092, 0.125), (0.075, -0.075, 0.060, 0.080), (-0.185, -0.085, 0.056, 0.070)):
        low = min(top(x, y) - 0.030, z)
        p.add(turned([(r * 1.08, 0), (r, tall * 0.30), (r * 0.94, tall), (r * 0.70, tall), (r * 0.66, tall * 0.90), (0, tall * 0.90)], 14, (x, y, low + 0.018)), "wood_light", "matte", tones=warm)
        for k in range(6):
            a = 2 * pi * k / 6
            p.add(box((r * 0.30, r * 0.34, r * 0.34), (x + cos(a) * r * 0.80, y + sin(a) * r * 0.80, low + 0.018 + tall + r * 0.14), r * 0.05, (0, 0, a)), "wood_light", "matte", tones=warm)
    pole = Vector((-0.06, -0.02, z + 0.12))
    p.add(tube([tuple(pole), tuple(pole + Vector((0, 0, 0.105)))], 0.0038, 5), "wood_dark", "matte", lift=0.10)
    flag = [[tuple(pole + Vector((0.004 + 0.062 * u, 0.006 * sin(u * 5), 0.103 - v * 0.050 * (1 - 0.86 * u) - 0.024 * u))) for u in (0, 0.33, 0.66, 1.0)] for v in (0, 1)]
    p.add(cloth(flag, (0, 0.0024, 0)), "teal", "matte", lift=0.06)
    p.add(turned([(0, 0), (0.030, 0), (0.030, 0.052), (0.021, 0.058), (0, 0.058)], 10, (-0.060, -0.1085, z + 0.012), (0, 0, 0), squash=(1.0, 0.22)), "wood_dark", "matte", lift=-0.08)
    # Oyuncak kürek
    foot = Vector((0.335, -0.150, top(0.335, -0.15) - 0.030))
    end = foot + Vector((0.075, -0.040, 0.185))
    p.add(tube([tuple(foot), tuple(end)], 0.0090, 7), "orange", "matte", lift=0.05)
    p.add(orb((0.024, 0.012, 0.015), tuple(end), 8, 5), "orange", "matte", lift=0.08)
    for x, y, a in ((0.20, -0.36, 0.4), (-0.38, -0.24, 2.2)):  # tarak kabukları
        shell = turned([(0, 0.0), (0.030, 0.003, 0.10), (0.024, 0.012, 0.10), (0, 0.018)], 14, lobes=7, squash=(1.0, 0.86))
        p.add(placed(shell, (x, y, top(x, y) + 0.001), (0.12, 0, a)), "pink", "matte", lift=0.10)
    return finish([p], reach=0.08)


def snow():
    """Kar: kürünmüş yığın, üstünde yaprak kulaklı kar tavşanı, birkaç kartopu."""
    p = Piece("heap_snow", smooth=70)
    top = _top(lambda x, y: 0.09 * sin(x * 7 + 1) * sin(y * 8 + 2) + 0.10 * exp(-((x - 0.34) ** 2 + (y + 0.05) ** 2) * 30))
    chill = lambda v, t, w: 0.48 + 0.36 * max(w.z, 0) ** 2
    _mound(p, top, "white", chill, 8, 28)
    x, y = -0.14, -0.23
    c = Vector((x, y, top(x, y) + 0.040))
    put = lambda shape: placed(shape, tuple(c), (0, 0, 0.35))
    p.add(put(orb((0.066, 0.092, 0.062), (0, 0, 0), 14, 9)), "white", "matte", tones=chill)
    for s in (-1, 1):
        p.add(put(_leaf((s * 0.016, -0.040, 0.050), (s * 0.044, 0.050, 0.112), 0.034, 0.30)), "green", "matte", 0.04, _leafy)
        p.add(put(orb((0.0088, 0.0070, 0.0095), (s * 0.034, -0.076, 0.014), 7, 5)), "red", "glaze")
    p.add(put(orb((0.0060, 0.0050, 0.0045), (0, -0.0915, 0.000), 6, 4)), "pink", "matte")
    p.add(put(orb(0.022, (0, 0.092, 0.004), 8, 6)), "white", "matte", tones=chill)
    for bx, by, r in ((0.165, -0.300, 0.046), (0.245, -0.262, 0.040), (0.205, -0.352, 0.036), (0.54, -0.20, 0.034), (-0.52, -0.16, 0.030)):
        p.add(orb(r, (bx, by, top(bx, by) + r * 0.62), 10, 7), "white", "matte", tones=chill)
    p.add(orb(0.034, (0.205, -0.300, top(0.205, -0.30) + 0.090), 10, 7), "white", "matte", tones=chill)
    for k in range(4):  # serçe izleri
        fx, fy = -0.40 + 0.055 * k, -0.02 - 0.045 * k
        for b in (-0.6, 0, 0.6):
            q = (fx + 0.022 * sin(b + 2.4), fy + 0.022 * cos(b + 2.4))
            p.add(tube([(fx, fy, top(fx, fy) + 0.0010), (*q, top(*q) + 0.0010)], 0.0024, 3), "blue", "matte", lift=0.26)
    return finish([p], reach=0.08)


CATALOG = {"decor": {"heap_coal": coal, "heap_grain": grain, "heap_straw": straw, "heap_shavings": shavings, "heap_sand": sand, "heap_snow": snow}}
