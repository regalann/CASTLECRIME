"""Duvar dibine yığılanlar: kömür, tahıl, saman, talaş, kum, kar, sebze, un, çiçek tarhı, kitap.

Başlangıç yığının ortası, zemin z = 0; duvar +Y'dedir. Alçak ve gevşektirler, basanın ayağı içine batar: yığının kendisi
24 cm'yi, saplanmış bir iki şey 42 cm'yi geçmez. Kapladıkları yer `RoomHeapMesh.BOX` ile aynıdır.
"""
import random
from math import atan2, cos, exp, pi, sin

from gilding import HALF, Piece, Vector, box, finish, joined, orb, placed, ring, tube, turned, wire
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


def _sack(p, at, turn, color, r=0.150, long=0.40):
    """Yan yatmış çuval: ağzı +X'e açık, `turn` kadar dönük."""
    fold = lambda a, r_, z, k: (r_ * (1 + (0.0, 0.02, 0.03, 0.03, 0.06, 0.09, 0.09, 0.09, 0)[k] * sin(7 * a + 0.9 * k)), z)
    line = [(0, 0), (r * 0.72, 0.006), (r, 0.075), (r * 1.02, long * 0.52), (r * 0.92, long * 0.76), (r * 0.78, long * 0.90), (r * 0.88, long), (r * 0.72, long * 0.985), (0, long * 0.62)]
    skin = turned(line, 20, squash=(0.74, 1.0), wave=fold)
    p.add(placed(placed(skin, (0, 0, r * 0.74), (0, HALF, 0)), at, (0, 0, turn)), color, "matte", tones=lambda v, t, w: 0.30 + 0.34 * t + 0.10 * w.z)
    p.add(placed(placed(ring(r * 0.80, 0.0095, (0, 0, long * 0.90), 16, squash=(0.74, 1.0)), (0, 0, r * 0.74), (0, HALF, 0)), at, (0, 0, turn)), "wood_light", "matte", lift=0.04)


def _carrot(p, at, turn, long=0.17, r=0.026):
    put = lambda shape: placed(placed(shape, (0, 0, 0), (0, HALF, 0)), at, (0, 0, turn))
    p.add(put(turned([(0, -0.004), (r * 0.62, 0), (r, 0.016), (r * 0.90, long * 0.30), (r * 0.58, long * 0.68), (r * 0.20, long * 0.94), (0, long)], 9)), "orange", "matte", tones=lambda v, t, w: 0.42 + 0.30 * t)
    p.add(put(joined([ring(r * k, 0.0022, (0, 0, long * z), 9, tube_sides=3) for k, z in ((0.93, 0.22), (0.80, 0.42), (0.60, 0.62))])), "red_dark", "matte", lift=0.10)
    for k in range(5):
        a = (k - 2) * 0.34
        p.add(put(_leaf((0, 0, 0), (0.020 * (k % 2), sin(a) * 0.090, -cos(a) * 0.105 - 0.012 * (k % 3)), 0.030, 0.30, True)), "green", "matte", 0.04, _leafy)


def _onion(p, at, r, lean, color):
    p.add(turned([(0, r * 1.42), (r * 0.13, r * 1.20), (r * 0.20, r * 0.92), (r * 0.62, r * 0.68, 0.05), (r, r * 0.05, 0.07), (r * 0.82, -r * 0.50, 0.06), (r * 0.32, -r * 0.84), (0, -r * 0.88)], 10, at, lean, lobes=5), color, "glaze")


def vegetables():
    """Sebze: devrilen çuvaldan dökülen patatesler, havuç demeti, lahana, soğan, şalgam."""
    p, dice = Piece("heap_vegetables", smooth=60), random.Random(12)
    _sack(p, (-0.660, 0.030, 0.0), -0.10, "wood_light")
    # Patatesler çuvalın ağzından yayılır, dipte iki kat durur.
    for i in range(34):
        far = (i / 34) ** 0.75
        layer = 1 if i % 3 == 0 and far < 0.62 else 0
        size = dice.uniform(0.032, 0.044)
        x = -0.270 + 0.42 * far * (0.72 if layer else 1.0)
        y = 0.005 + dice.uniform(-1, 1) * (0.075 + 0.150 * far) - 0.09 * far
        p.add(placed(orb((size * 1.30, size, size * 0.88), (0, 0, 0), 8, 5), (x, y, size * 0.80 + layer * 0.056), (dice.uniform(-0.4, 0.4), dice.uniform(-0.4, 0.4), i * 1.9)), "wood_light", "matte", lift=-0.10 + 0.06 * (i % 4), tones=lambda v, t, w: 0.34 + 0.34 * t)
    for x, y, z, a in ((0.300, -0.300, 0.026, 0.30), (0.310, -0.235, 0.026, 0.05), (0.335, -0.270, 0.066, -0.20), (0.290, -0.370, 0.026, 0.62)):
        _carrot(p, (x, y, z), a, dice.uniform(0.15, 0.19))
    # Lahana
    x, y, r = 0.420, 0.030, 0.105
    p.add(orb((r * 0.92, r * 0.92, r * 0.86), (x, y, r * 0.90), 14, 9), "green", "matte", 0.16, _leafy)
    for ring_, (count, high, reach, big) in enumerate(((5, 1.05, 0.80, 0.130), (6, 0.66, 1.12, 0.150))):
        for k in range(count):
            a = 2 * pi * k / count + ring_ * 0.5
            way = Vector((cos(a), sin(a), 0))
            root = Vector((x, y, 0.018)) + way * r * 0.55
            p.add(_leaf(root, Vector((x, y, r * high * 1.35)) + way * r * reach, big, 0.16), "green", "matte", 0.02 + 0.07 * (k % 2) - 0.04 * ring_, _leafy)
    _onion(p, (0.215, 0.120, 0.050), 0.054, (0.10, 0.25, 0), "orange")
    _onion(p, (0.590, -0.170, 0.046), 0.050, (-0.9, 0.5, 0), "pink")
    # Şalgam: üstü mor, altı beyaz
    for x, y, a in ((0.110, -0.420, 0.6), (-0.180, -0.330, 2.6)):
        put = lambda shape: placed(shape, (x, y, 0.046), (1.25, 0, a))
        p.add(put(turned([(0, -0.092), (0.006, -0.066), (0.034, -0.036), (0.049, 0.004)], 12)), "white", "matte")
        p.add(put(turned([(0.049, 0.004), (0.040, 0.034), (0.016, 0.046), (0, 0.044)], 12)), "amethyst", "matte", lift=0.04)
        for k in range(3):
            p.add(put(_leaf((0, 0, 0.040), (0.045 * (k - 1), 0.012, 0.130 - 0.016 * abs(k - 1)), 0.032, 0.3, True)), "green", "matte", 0.04, _leafy)
    return finish([p], reach=0.08)


def flour():
    """Un: devrilen çuval, içinde kedi patisi izi kalmış un, oklava, iki yumurta."""
    p = Piece("heap_flour", smooth=60)
    _sack(p, (-0.690, 0.040, 0.0), -0.06, "cream", 0.142, 0.38)
    for z in (0.110, 0.150):  # çuvalın mavi çizgileri
        p.add(placed(ring(0.1450, 0.0065, (0, 0, z), 20, squash=(0.74, 1.0)), (-0.690, 0.040, 0.105), (0, HALF, -0.06)), "blue", "matte", lift=0.06)
    # Un çuvalın ağzından alçalarak yayılır.
    def top(x, y):
        fall = max(1 - ((x + 0.20) / 0.62) ** 2 - ((y + 0.06) / 0.37) ** 2, 0.0)
        return 0.105 * fall ** 0.85 * (1 + 0.05 * sin(x * 19) * sin(y * 23)) + 0.055 * exp(-((x + 0.26) ** 2 + (y - 0.02) ** 2) * 55)
    rows, sides = 9, 32
    verts = [Vector((-0.20, -0.06, top(-0.20, -0.06)))]
    for j in range(1, rows + 1):
        for k in range(sides):
            a = 2 * pi * (k + 0.5 * (j % 2)) / sides
            r = (j / rows) * (1.0 + 0.05 * sin(a * 5) + 0.04 * sin(a * 9 + 1))
            x, y = -0.20 + 0.60 * r * cos(a), -0.06 + 0.35 * r * sin(a)
            verts.append(Vector((x, y, max(top(x, y), 0.0) + (0.004 if j < rows else -0.002))))
    faces = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)]
    for j in range(rows - 1):
        a, b, s = 1 + j * sides, 1 + (j + 1) * sides, (j + 1) % 2
        for k in range(sides):
            m = (k + 1) % sides
            faces += ([[a + k, b + k, a + m], [a + m, b + k, b + m]] if s == 0 else [[a + k, b + k, b + m], [a + k, b + m, a + m]])
    p.add((verts, faces), "white", "matte", tones=lambda v, t, w: 0.52 + 0.24 * w.z + 0.05 * sin(v.x * 40 + v.y * 23))
    for x, y, a in ((0.020, -0.185, 0.35), (0.115, -0.085, 0.45), (0.205, -0.165, 0.30), (0.290, -0.060, 0.40)):  # pati izleri
        ahead, side = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
        for u, v, r in ((0, 0, 0.0165), (0.026, -0.021, 0.0080), (0.034, -0.007, 0.0085), (0.034, 0.008, 0.0085), (0.026, 0.021, 0.0080)):
            q = Vector((x, y, 0)) + ahead * u + side * v
            p.add(orb((r, r, 0.0020), (q.x, q.y, top(q.x, q.y) + 0.0048), 8, 4), "wood_light", "matte", lift=-0.06)
    # Oklava
    put = lambda shape: placed(shape, (0.430, -0.255, 0.041), (0, HALF, 0.55))
    p.add(put(turned([(0, -0.150), (0.034, -0.150), (0.040, -0.140), (0.040, 0.140), (0.034, 0.150), (0, 0.150)], 14)), "wood", "matte", lift=0.06)
    for s in (-1, 1):
        p.add(put(turned([(0, s * 0.146), (0.012, s * 0.150), (0.012, s * 0.172), (0.019, s * 0.196), (0.016, s * 0.236), (0, s * 0.244)][::s], 10)), "wood_dark", "matte", lift=0.10)
    for x, y, a in ((0.500, 0.050, 0.4), (0.565, -0.020, 1.7)):
        p.add(placed(turned([(0, -0.036), (0.020, -0.028), (0.030, -0.006), (0.027, 0.018), (0.014, 0.038), (0, 0.043)], 12), (x, y, 0.029), (HALF * 0.92, 0, a)), "cream", "glaze", lift=0.08)
    return finish([p], reach=0.08)


def flowers():
    """Çiçek tarhı: taşla çevrili toprak, laleler, papatyalar, yeni filizler; başında süzgeçli kova."""
    p, dice = Piece("heap_flowers", smooth=55), random.Random(14)
    top = _top(lambda x, y: 0.10 * sin(x * 15 + 2) * sin(y * 17), 0.135)
    _mound(p, top, "wood_light", lambda v, t, w: 0.07 + 0.09 * sin(v.x * 61 + v.y * 17) * sin(v.y * 53) + 0.07 * w.z, 7, 24)
    for i in range(18):  # kesekler
        at = _spot(i, 18, top, 0.92)
        p.add(placed(_lump(dice.uniform(0.014, 0.027), i + 3), tuple(at + Vector((0, 0, 0.004))), (0, 0, i * 1.1)), "wood_light", "matte", tones=lambda v, t, w: 0.05 + 0.14 * max(w.z, 0) + 0.03 * (int(v.x * 300) % 3))
    for k in range(19):  # çevresindeki taşlar
        a = pi * (1.0 + k / 18)
        r, size = _reach(a) * 0.965, dice.uniform(0.044, 0.056)
        x, y = max(min(cos(a) * r, WIDE - 0.055), 0.055 - WIDE), max(sin(a) * r, 0.055 - DEEP)
        p.add(placed(orb((size * 1.25, size * 0.92, size * 0.86), (0, 0, 0), 7, 5), (x, y, size * 0.52), (dice.uniform(-0.25, 0.25), dice.uniform(-0.25, 0.25), a + HALF)), "stone", "matte", lift=-0.10 + 0.07 * (k % 3))

    def stalk(x, y, tall, lean):
        root = Vector((x, y, top(x, y) - 0.010))
        tip = root + Vector((lean * tall * 0.35, -0.10 * tall, tall))
        p.add(tube([tuple(root), tuple(root.lerp(tip, 0.55) + Vector((-lean * tall * 0.05, 0.02 * tall, 0))), tuple(tip)], [0.0068, 0.0058, 0.0050], 4), "green", "matte", lift=-0.04)
        return root, tip

    def tulip(x, y, tall, lean, color):
        root, tip = stalk(x, y, tall, lean)
        for s in (-1, 1):
            p.add(_leaf(root, root + Vector((s * 0.070, -0.016, tall * 0.62)), 0.040, 0.22, True), "green", "matte", 0.03 * s, _leafy)
        p.add(turned([(0, -0.004), (0.020, 0.004), (0.032, 0.026), (0.029, 0.050), (0.019, 0.066), (0.010, 0.050), (0, 0.044)], 9, tuple(tip), (0.12, lean * 0.4, 0), lobes=0, wave=lambda a, r, z, k: (r, z + (0.012 * cos(3 * a) if k == 4 else 0.0))), color, "matte", tones=lambda v, t, w: 0.36 + 0.42 * t)

    def daisy(x, y, tall, lean):
        root, tip = stalk(x, y, tall, lean)
        p.add(_leaf(root, root + Vector((0.045 * (1 if lean > 0 else -1), -0.02, tall * 0.45)), 0.030, 0.25, True), "green", "matte", 0.02, _leafy)
        put = lambda shape: placed(shape, tuple(tip), (0.75, lean * 0.3, 0))
        p.add(put(orb((0.0135, 0.0135, 0.0090), (0, 0, 0.004), 7, 4)), "orange", "matte", lift=0.10)
        for k in range(8):
            a = 2 * pi * k / 8
            p.add(put(placed(orb((0.0170, 0.0078, 0.0040), (0.0270, 0, 0), 5, 3), (0, 0, 0), (0, 0, a))), "white", "matte", lift=0.04)

    for x, y, tall, lean, color in ((-0.42, 0.06, 0.225, -0.4, "red"), (-0.25, -0.05, 0.235, 0.2, "yellow"), (-0.07, 0.09, 0.235, -0.2, "pink"), (0.13, -0.02, 0.220, 0.4, "red"),
                                    (0.30, 0.09, 0.230, 0.1, "yellow"), (-0.33, -0.21, 0.170, -0.5, "pink"), (0.02, -0.16, 0.200, 0.1, "yellow"),
                                    (-0.54, 0.02, 0.190, -0.5, "yellow"), (-0.16, 0.16, 0.215, 0.0, "red"), (0.40, 0.00, 0.190, 0.4, "pink"), (0.22, 0.15, 0.200, 0.2, "pink")):
        tulip(x, y, tall, lean, color)
    for x, y, tall, lean in ((-0.16, -0.25, 0.120, -0.3), (0.21, -0.20, 0.140, 0.4), (-0.52, -0.09, 0.120, -0.6), (0.10, -0.34, 0.085, 0.3), (0.36, -0.08, 0.120, 0.5)):
        daisy(x, y, tall, lean)
    for x, y in ((-0.02, -0.30), (-0.40, -0.31), (0.30, -0.33), (0.44, 0.04)):  # filizler
        z = top(x, y)
        for s in (-1, 1):
            p.add(_leaf((x, y, z - 0.004), (x + s * 0.030, y - 0.006, z + 0.042), 0.022, 0.30, True), "green", "matte", 0.12, _leafy)
    # Süzgeçli kova
    x, y = 0.575, -0.130
    put = lambda shape: placed(shape, (x, y, 0.0), (0, 0, 2.5))
    p.add(put(turned([(0, 0.004), (0.074, 0.0), (0.082, 0.010), (0.076, 0.120), (0.080, 0.132), (0.070, 0.132), (0.066, 0.120), (0, 0.105)], 14)), "teal", "glaze", tones=lambda v, t, w: 0.30 + 0.44 * t)
    p.add(put(joined([ring(0.0800, 0.0045, (0, 0, z), 14, tube_sides=4) for z in (0.034, 0.098)])), "teal", "matte", lift=0.10)
    p.add(put(wire([(0.070, 0, 0.040), (0.115, 0, 0.075), (0.150, 0, 0.140), (0.165, 0, 0.175)], [0.017, 0.013, 0.010, 0.010], 6, 2)), "teal", "matte")
    p.add(put(placed(turned([(0, 0), (0.010, 0), (0.030, 0.022), (0.030, 0.029), (0, 0.032)], 12), (0.163, 0, 0.170), (0, 0.45, 0))), "orange", "matte", lift=0.06)
    p.add(put(wire([(0.040, 0, 0.128), (0.010, 0, 0.215), (-0.080, 0, 0.205), (-0.110, 0, 0.120), (-0.076, 0, 0.060)], 0.0080, 5, 3)), "orange", "matte", lift=0.04)
    return finish([p], reach=0.08)


def _book(p, at, turn, size, color, lift=0.0, lean=0.0):
    """Yatan kitap: kapağı, sırtı, sayfaları. size: en, boy, kalınlık."""
    w, h, t = size
    put = lambda shape: placed(placed(shape, (0, 0, 0), (0, lean, 0)), at, (0, 0, turn))
    for z in (0.005, t - 0.005):
        p.add(put(box((w, h, 0.010), (0, 0, z), 0.003)), color, "matte", lift=lift)
    p.add(put(tube([(-w / 2 + 0.004, -h / 2, t / 2), (-w / 2 + 0.004, h / 2, t / 2)], t / 2, 8, 0.45)), color, "matte", lift=lift - 0.04)
    p.add(put(box((w - 0.022, h - 0.018, t - 0.018), (0.003, 0, t / 2), 0.002)), "cream", "matte", tones=lambda v, t_, w_: 0.48 + 0.14 * sin(v.z * 900))
    for y in (-h * 0.30, h * 0.30):
        p.add(put(box((w * 0.94, 0.012, 0.0024), (0.002, y, t + 0.0006), 0)), "yellow", "matte", lift=-0.10)


def books():
    """Kitaplar: yan yatmış yığın, devrilenler, açık kalmış bir kitap, iki parşömen."""
    p, dice = Piece("heap_books", smooth=35), random.Random(16)
    colors = ("red_dark", "blue_dark", "green", "teal", "leather", "purple")
    z = 0.0
    for i in range(5):
        size = (0.215 - 0.016 * i + 0.012 * (i % 2), 0.290 - 0.020 * i, dice.uniform(0.036, 0.052))
        _book(p, (-0.470 + dice.uniform(-0.018, 0.018), 0.060, z), dice.uniform(-0.35, 0.35) + (pi if i % 2 else 0), size, colors[i], -0.22 if colors[i] == "green" else 0.0)
        z += size[2] + 0.002
    for i, (x, y, a, w, h, t, color) in enumerate(((-0.170, 0.100, 1.30, 0.190, 0.260, 0.046, "teal"), (-0.200, -0.250, 2.30, 0.180, 0.240, 0.038, "red_dark"), (0.420, 0.090, 0.40, 0.205, 0.270, 0.050, "blue_dark"), (0.560, -0.230, 2.00, 0.170, 0.230, 0.040, "green"))):
        _book(p, (x, y, 0.0), a, (w, h, t), color, -0.22 if color == "green" else 0.0)
    _book(p, (0.395, 0.060, 0.052), 1.05, (0.180, 0.235, 0.036), "leather", 0.08)
    _book(p, (-0.105, -0.105, 0.030), 0.20, (0.170, 0.230, 0.034), "purple", 0.04, -0.20)
    # Açık kitap: iki yana kavisli sayfalar
    put = lambda shape: placed(shape, (0.170, -0.300, 0.0), (0, 0, -0.28))
    p.add(put(box((0.360, 0.250, 0.010), (0, 0, 0.005), 0.003)), "red_dark", "matte", lift=0.04)
    for s in (-1, 1):
        curve = [(0.004, 0.014), (0.030, 0.034), (0.075, 0.040), (0.125, 0.032), (0.166, 0.020)]
        rows = [[(s * x, y, high) for x, high in (curve if s > 0 else curve[::-1])] for y in (0.112, -0.112)]
        p.add(put(cloth(rows, (0, 0, -0.012))), "cream", "matte", tones=lambda v, t, w: 0.62 + 0.16 * w.z)
        for k in range(6):
            y = 0.080 - 0.030 * k
            line = [(s * x, y, high + 0.0012) for x, high in (curve[1:4] if k % 3 != 2 else curve[1:3])]
            p.add(put(tube(line, 0.0022, 3)), "wood_dark", "matte", lift=0.06)
    p.add(put(cloth([[(0.004, -0.108, 0.018), (0.012, -0.108, 0.018)], [(0.006, -0.150, 0.004), (0.016, -0.150, 0.004)], [(0.012, -0.185, 0.003), (0.022, -0.185, 0.003)]], (0, 0, -0.0016))), "red", "matte", lift=0.10)
    for x, y, a, long in ((-0.360, -0.290, 0.5, 0.250), (0.330, -0.120, -0.35, 0.210)):  # parşömenler
        put = lambda shape: placed(shape, (x, y, 0.026), (0, HALF, a))
        p.add(put(turned([(0.008, -long / 2), (0.025, -long / 2), (0.026, 0), (0.025, long / 2), (0.008, long / 2), (0.010, long / 2 - 0.02)], 12)), "cream", "matte", lift=0.04)
        p.add(put(turned([(0.0262, -0.014), (0.0285, -0.010), (0.0285, 0.010), (0.0262, 0.014)], 12)), "red", "matte", lift=0.04)
    return finish([p], reach=0.08)


CATALOG = {"decor": {"heap_vegetables": vegetables, "heap_flour": flour, "heap_flowers": flowers, "heap_books": books, "heap_coal": coal, "heap_grain": grain, "heap_straw": straw, "heap_shavings": shavings, "heap_sand": sand, "heap_snow": snow}}
