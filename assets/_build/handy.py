"""Elde taşınan yardımcı eşyalar ve alındıkları kaplar: süt, balık, mısır, bisküvi, anahtar, örtü, ıslak bez, peynir, kaseler.

Ganimet değildirler: altın yaldızları ve taşları yoktur, uzaktan parlamazlar. Boyları interact/item_grips.gd'deki tutuş yerlerine göredir.
"""
import random
from math import atan2, cos, exp, pi, sin

from gilding import HALF, Piece, Vector, band, box, curve, finish, joined, leaf, orb, placed, ring, slab, tube, turned, wire
from height_gate import _star
from talking_doors import Skin


def _sheet(rows, thick):
    """Kumaş: rows üstten alta, her biri soldan sağa köşelerdir. Kalınlığını kendi yüzüne dik alır, kıvrılıp katlanabilir."""
    m, n = len(rows), len(rows[0])
    at = lambda r, i: Vector(rows[min(max(r, 0), m - 1)][min(max(i, 0), n - 1)])
    front, back = [], []
    for r in range(m):
        for i in range(n):
            way = (at(r, i + 1) - at(r, i - 1)).cross(at(r - 1, i) - at(r + 1, i))
            way = way.normalized() * thick / 2 if way.length > 1e-9 else Vector()
            front.append(at(r, i) + way)
            back.append(at(r, i) - way)
    k, faces = m * n, []
    for r in range(m - 1):
        for i in range(n - 1):
            a, b = r * n + i, (r + 1) * n + i
            faces += [[a, b, b + 1, a + 1], [k + a, k + a + 1, k + b + 1, k + b]]
    edge = list(range(n)) + [r * n + n - 1 for r in range(1, m)] + list(range(m * n - 2, (m - 1) * n - 1, -1)) + [r * n for r in range(m - 2, 0, -1)]
    faces += [[a, b, k + b, k + a] for a, b in zip(edge, edge[1:] + edge[:1])]
    return front + back, faces


def _drop(at, r, tall):
    """Asılı su damlası; ucu yukarıda."""
    return turned([(0, -r), (r * 0.72, -r * 0.66), (r, 0), (r * 0.70, r * 0.75), (r * 0.26, tall * 0.62), (0, tall - r)], 9, at)


# --- Süt ---

def milk_bottle():
    """Kedi suratlı süt şişesi; ağzı kareli bezle bağlı."""
    p = Piece("milk_bottle", smooth=55)
    glass = [(0, 0), (0.044, 0), (0.054, 0.007), (0.0565, 0.020), (0.0565, 0.128), (0.054, 0.146), (0.046, 0.170), (0.036, 0.194), (0.0305, 0.214), (0.0295, 0.236), (0, 0.240)]
    body = turned(glass, 26)
    p.add(body, "white", "glaze", lift=0.10)
    for z in (0.012, 0.137):
        p.add(band([(0.0540, z - 0.004), (0.0590, z - 0.003), (0.0600, z), (0.0590, z + 0.003), (0.0540, z + 0.004)], 26), "white", "glaze", lift=0.22)
    # Mavi kuşak: kenarı dalgalı
    wave = lambda a, r, z, k: (r, z + (0.0035 * cos(9 * a) if k in (1, 2) else -0.0035 * cos(9 * a) if k in (3, 4) else 0))
    p.add(turned([(0.0550, 0.034), (0.0582, 0.034), (0.0584, 0.038), (0.0584, 0.114), (0.0582, 0.118), (0.0550, 0.118)], 54, wave=wave), "blue", "glaze", lift=0.02)
    # Uyuyan kedi yüzü
    on, z = Skin(turned([(0.0584, 0.03), (0.0584, 0.12)], 54)), 0.074
    p.add(on.patch(0, z, 0.0290, 0.0235, 0.0022, n=22), "white", "matte", lift=0.18)
    for s in (1, -1):
        ear = [on.at(s * x, h, -0.004) for x, h in ((0.0045, z + 0.016), (0.0265, z + 0.008))]
        tip = on.at(s * 0.0225, z + 0.0335, -0.001)
        out = [v + Vector((0, -0.0062, 0)) for v in ear] + [tip + Vector((0, -0.003, 0))]
        p.add((ear + [tip] + out, [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]]), "white", "matte", lift=0.14)
        p.add(on.line([(s * 0.0065, z + 0.0035), (s * 0.0110, z + 0.0005), (s * 0.0155, z + 0.0035)], 0.0013, 0.0026, 5, 2), "blue_dark", "matte", lift=-0.2)
        p.add(on.patch(s * 0.0185, z - 0.0055, 0.0048, 0.0032, 0.0032, n=10), "pink", "matte", lift=0.10)
        p.add(on.line([(0, z - 0.0070), (s * 0.0035, z - 0.0095), (s * 0.0068, z - 0.0070)], 0.0011, 0.0026, 5, 2), "blue_dark", "matte", lift=-0.2)
        for h in (-0.003, -0.009):
            p.add(on.line([(s * 0.0215, z + h), (s * 0.0345, z + h * 1.5)], 0.0008, 0.0014, 4, 2), "white", "matte", lift=0.2)
    p.add(placed(orb((0.0030, 0.0018, 0.0022), (0, 0, 0), 7, 4), on.at(0, z - 0.0045, 0.0026)), "pink", "matte", lift=0.0)
    # Bez kapak, ip ve fiyonk
    frill = lambda a, r, h, k: (r * (1 + 0.10 * cos(11 * a)) if k < 3 else r, h - (0.004 * cos(11 * a) if k == 1 else 0))
    p.add(turned([(0.031, 0.226), (0.0445, 0.214), (0.0465, 0.217), (0.0335, 0.238), (0.0345, 0.250), (0.0380, 0.268), (0.0330, 0.280), (0.0190, 0.285), (0, 0.286)], 44, wave=frill), "red", "matte",
          tones=lambda v, t, way: t + (0.16 if (int((atan2(v.y, v.x) + pi) / (2 * pi) * 22) + int(v.z / 0.0115)) % 2 else -0.10))
    p.add(ring(0.0345, 0.0026, (0, 0, 0.2415), 22, tube_sides=6), "cream", "matte", lift=0.06)
    for s in (1, -1):
        p.add(wire([(0, -0.0365, 0.2415), (s * 0.010, -0.0400, 0.2480), (s * 0.0185, -0.0400, 0.2440), (s * 0.012, -0.0395, 0.2385), (0, -0.0370, 0.2410)], 0.0018, 5, 4), "cream", "matte", lift=0.08)
        p.add(wire([(0, -0.0370, 0.2410), (s * 0.006, -0.0420, 0.2300), (s * 0.010, -0.0470, 0.2190)], 0.0018, 5, 3), "cream", "matte", lift=0.08)
    p.add(orb(0.0036, (0, -0.0385, 0.2412), 7, 5), "cream", "matte", lift=0.12)
    return finish([p], (0.115, 0.285, 0.122), reach=0.05)


# --- Balık ---

def _fish(p, put=lambda shape: shape):
    """Şaşkın balık: kafası -Y'de, kuyruk sapı 0,107 m ötede (elin kavradığı yer)."""
    z = 0.045
    path = [(0, -0.176, z - 0.004), (0, -0.160, z - 0.002), (0, -0.125, z), (0, -0.070, z), (0, -0.010, z), (0, 0.050, z), (0, 0.092, z), (0, 0.125, z)]
    girth = [0.014, 0.030, 0.044, 0.050, 0.046, 0.032, 0.0185, 0.0165]
    body = tube(curve(path, 3), [q.x for q in curve([(r, 0, 0) for r in girth], 3)], 18)
    body = ([Vector((v.x * 0.78, v.y, v.z)) for v in body[0]], body[1])
    p.add(put(body), "teal", "glaze")
    belly = ([Vector((v.x * 0.99, v.y * 0.985 - 0.001, z + (v.z - z) * 0.93 - 0.0052)) for v in body[0]], body[1])
    p.add(put(belly), "cream", "glaze", lift=0.12)
    on = Skin([[Vector((-v.y, v.x, v.z)) for v in body[0]], body[1]])  # yandan bakış: x boydan, -y dışa
    side = lambda shape, s: ([Vector((-s * v.y, -v.x, v.z)) if s > 0 else Vector((v.y, -v.x, v.z)) for v in shape[0]], shape[1])
    for s in (1, -1):
        marks = []
        for k, (x, h) in enumerate(((0.066, 0.014), (0.066, -0.008), (0.040, 0.024), (0.040, 0.004), (0.014, 0.016), (0.014, -0.006), (-0.012, 0.020), (-0.012, 0.002), (-0.036, 0.010))):
            marks.append(on.line([(x + 0.008, z + h + 0.0095), (x - 0.003, z + h), (x + 0.008, z + h - 0.0095)], [0.0010, 0.0022, 0.0010], 0.0002, 5, 2)[:2])
        p.add(put(side(joined(marks), s)), "teal", "glaze", lift=-0.16)
        p.add(put(side(on.line([(0.090, z + 0.036), (0.079, z + 0.012), (0.082, z - 0.016)], [0.0012, 0.0030, 0.0012], 0.0004, 6, 3)[:2], s)), "teal", "glaze", lift=-0.12)  # solungaç
        p.add(put(side(on.patch(0.104, z - 0.013, 0.0100, 0.0070, 0.0016, n=12), s)), "pink", "matte", lift=0.12)
        eye = Vector((s * 0.0305, -0.131, z + 0.017))
        p.add(put(orb((0.0125, 0.0155, 0.0165), eye, 12, 8)), "white", "glaze", lift=0.20)
        p.add(put(orb((0.0050, 0.0095, 0.0105), eye + Vector((s * 0.0092, -0.0020, 0.0005)), 10, 6)), "black", "glaze", lift=-0.05)
        p.add(put(orb((0.0022, 0.0032, 0.0036), eye + Vector((s * 0.0130, -0.0045, 0.0045)), 6, 4)), "white", "glaze", lift=0.36)
        # Yan yüzgeç
        fin = placed(leaf(0.052, 0.030, 0.006, bend=-0.006), (s * 0.034, -0.060, z - 0.012), (-HALF - 0.45, 0, s * 0.75))
        p.add(put(fin), "blue", "glaze", lift=0.10)
    p.add(put(ring(0.0105, 0.0050, (0, -0.1765, z - 0.004), 12, (HALF, 0, 0), 7, (1.0, 0.86))), "pink", "glaze", lift=0.06)
    p.add(put(orb((0.0085, 0.0040, 0.0072), (0, -0.1760, z - 0.004), 8, 5)), "black", "matte")
    # Sırt yüzgeci ve kuyruk
    back = [(-0.092, 0.036), (-0.078, 0.058), (-0.056, 0.076), (-0.046, 0.066), (-0.028, 0.074), (-0.020, 0.062), (0.000, 0.064), (0.004, 0.052), (0.024, 0.048), (0.040, 0.030)]
    p.add(put(placed(slab([(y, z + h) for y, h in back], 0.0075), rot=(0, 0, HALF))), "blue", "glaze", lift=0.04)
    for y, h in ((-0.062, 0.060), (-0.034, 0.060), (-0.008, 0.052)):
        p.add(put(tube([(0, y - 0.004, z + 0.040), (0, y, z + h)], [0.0050, 0.0044], 6)), "blue", "glaze", lift=-0.12)
    tail = [(0.112, 0.012), (0.132, 0.034), (0.160, 0.060), (0.176, 0.062), (0.172, 0.036), (0.160, 0.014), (0.156, 0.0), (0.160, -0.014), (0.172, -0.034), (0.174, -0.044), (0.158, -0.043), (0.132, -0.028), (0.112, -0.012)]
    p.add(put(placed(slab([(y, z + h) for y, h in tail], 0.0085), rot=(0, 0, HALF))), "blue", "glaze", lift=0.06)
    for a in (0.55, 0.22, -0.22, -0.52):
        p.add(put(tube([(0, 0.120, z + 0.012 * a), (0, 0.120 + 0.036 * cos(a), z + 0.050 * sin(a))], [0.0060, 0.0048], 6)), "blue", "glaze", lift=-0.10)


def fish():
    p = Piece("fish", smooth=60)
    _fish(p)
    return finish([p], (0.101, 0.128, 0.355), floor=False, reach=0.05)


# --- Mısır ---

def _cob(p, put=lambda shape: shape, husk=True):
    rows, side = 11, 12
    girth = lambda k: 0.0305 * min(1.0, 0.84 + 0.07 * k) * (1 - 0.66 * max(0.0, (k - 5) / 6) ** 1.9)
    p.add(put(turned([(0, 0.008), (0.020, 0.010)] + [(girth(k) * 0.90, 0.022 + 0.0142 * k) for k in range(rows)] + [(0, 0.022 + 0.0142 * rows)], 16)), "yellow", "matte", lift=-0.16)
    lots = ([], [], [])
    for k in range(2 if husk else 0, rows):  # taneler, her sırada yarım tane kayık
        r = girth(k)
        for i in range(side):
            a = 2 * pi * (i + 0.5 * (k % 2)) / side
            grain = orb((r * 0.285, 0.0070, 0.0082), (0, 0, 0), 6, 4)
            deep = 0.82 if husk and k < 5 else 0.95  # yaprakların altındakiler dışarı çıkmaz
            lots[(i * 5 + k * 3) % 3].append(placed(grain, (sin(a) * r * deep, -cos(a) * r * deep, 0.022 + 0.0142 * k), (0, 0, a)))
    for k, shapes in enumerate(lots):
        p.add(put(joined(shapes)), "yellow", "glaze", lift=(0.02, 0.10, -0.06)[k])
    if husk:
        for k in range(5):
            a = 2 * pi * k / 5 + 0.35
            long = (0.128, 0.104, 0.120, 0.098, 0.112)[k]
            blade = placed(leaf(long, 0.046, 0.0065, bend=0.002, curl=0.009, ribs=8), (0, -0.0295, -0.002), (0.05, 0, 0))
            p.add(put(placed(blade, rot=(0, 0, a))), "green", "matte", lift=(0.06, -0.06, 0.12, 0.0, 0.08)[k])
        p.add(put(turned([(0, -0.002), (0.012, -0.002), (0.026, 0.006), (0.0315, 0.022), (0.030, 0.034)], 15)), "green", "matte", lift=-0.10)
        p.add(put(turned([(0, -0.010), (0.0090, -0.010), (0.0100, 0.004), (0, 0.006)], 9)), "green", "matte", lift=0.16)
        for k in range(5):  # püskülü
            a = 2 * pi * k / 5
            p.add(put(wire([(0, 0, 0.172), (cos(a) * 0.006, sin(a) * 0.006, 0.182), (cos(a) * 0.015, sin(a) * 0.015, 0.180)], [0.0022, 0.0016], 4, 2)), "orange", "matte", lift=0.04)


def corn():
    p = Piece("corn", smooth=60)
    _cob(p)
    return finish([p], (0.09, 0.192, 0.086), reach=0.04)


def _kernel(at, rot, r=0.0135):
    """Dibi sivri, tepesi dolgun mısır tanesi."""
    return placed(turned([(0, -r * 0.9), (r * 0.96, r * 0.02), (r * 0.80, r * 0.52), (0, r * 0.68)], 6, squash=(1.0, 0.68)), at, rot)


def corn_scattered():
    """Yere serpilmiş mısır, kazların toplanacağı yer."""
    p = Piece("corn_scattered", smooth=60)
    dice = random.Random(9)
    bumps = lambda a, r, z, k: (r * (1 + 0.07 * cos(5 * a + k) + 0.05 * cos(9 * a)), z)
    p.add(turned([(0.300, 0.0), (0.270, 0.012), (0.205, 0.028), (0.110, 0.042), (0, 0.048)], 26, squash=(1, 0.8), wave=bumps), "yellow", "matte", lift=-0.16)
    lots = {0: [], 1: [], 2: []}
    for k in range(215):
        heap = k < 130  # önce yığının üstü, sonra çevreye saçılanlar
        a, r = (2.39996 * k, 0.285 * ((k + 0.5) / 130) ** 0.5) if heap else (dice.uniform(0, 2 * pi), 0.27 + 0.33 * dice.random() ** 1.4)
        high = 0.046 * max(0.0, 1 - (r / 0.30) ** 2) ** 0.8 if heap else 0.0
        size = dice.uniform(0.019, 0.024) if heap else dice.uniform(0.014, 0.019)
        lots[k % 3].append(_kernel((cos(a) * r, sin(a) * r * (0.82 if heap else 0.96), high + size * 0.66), (dice.uniform(-1.2, 1.2), dice.uniform(-1.2, 1.2), dice.uniform(0, 2 * pi)), size))
    for k, shapes in lots.items():
        p.add(joined(shapes), "yellow", "glaze", lift=(0.02, 0.12, -0.08)[k])
    return finish([p], reach=0.05)


def corn_sack():
    """Ağzı kıvrık çuval: tepeleme mısır, iki koçan, önünde koçan resmi."""
    p = Piece("corn_sack", smooth=55)
    slack = lambda a, r, z, k: (r * (1 + (0.030 * sin(5 * a + 1.3 * k) + 0.018 * sin(9 * a + 2 * k)) * (1 if 0 < k < 9 else 0.4)), z + (0.006 * sin(3 * a + 1) if k > 7 else 0))
    p.add(turned([(0, 0), (0.120, 0.0), (0.172, 0.016), (0.193, 0.060), (0.196, 0.130), (0.186, 0.205), (0.168, 0.270), (0.152, 0.312), (0.158, 0.336), (0.166, 0.344), (0.140, 0.346), (0.134, 0.300)], 34, wave=slack), "wood_light", "matte", lift=0.14)
    # Dışa kıvrılmış ağzı
    path = [Vector((cos(a) * (0.163 + 0.007 * sin(4 * a)), sin(a) * (0.163 + 0.007 * sin(4 * a)), 0.342 + 0.010 * sin(3 * a + 1))) for a in (2 * pi * k / 26 for k in range(26))]
    p.add(tube(path, 0.0265, 9, closed=True), "wood_light", "matte", lift=0.20)
    p.add(tube([v + Vector((v.x * 0.10, v.y * 0.10, -0.026)) for v in path], 0.0085, 6, closed=True), "wood_light", "matte", lift=0.02)
    # Taneler
    p.add(turned([(0.150, 0.330), (0.128, 0.362), (0.080, 0.386), (0, 0.396)], 22), "yellow", "matte", lift=-0.16)
    dice = random.Random(4)
    lots = {0: [], 1: [], 2: []}
    for k in range(96):
        a, r = 2.39996 * k, 0.144 * (k / 96) ** 0.5
        lots[k % 3].append(_kernel((cos(a) * r, sin(a) * r, 0.401 - 0.052 * (r / 0.144) ** 2.2), (dice.uniform(-0.9, 0.9), dice.uniform(-0.9, 0.9), dice.uniform(0, 6)), 0.0175))
    for k, shapes in lots.items():
        p.add(joined(shapes), "yellow", "glaze", lift=(0.02, 0.12, -0.08)[k])
    for at, rot, size in (((-0.045, 0.035, 0.330), (-0.35, -0.50, 0.4), 0.95), ((0.050, 0.050, 0.335), (-0.45, 0.45, 2.0), 0.86)):
        _cob(p, lambda shape, at=at, rot=rot, size=size: placed(shape[:2], at, rot, size))
    # Önünde yama, üstünde koçan
    on = Skin(turned([(0.193, 0.060), (0.196, 0.130), (0.186, 0.205), (0.168, 0.270)], 34, wave=lambda a, r, z, k: slack(a, r, z, k + 3)))
    p.add(on.patch(0, 0.158, 0.074, 0.086, 0.0040, n=30), "cream", "matte", lift=0.10)
    p.add(joined([on.line([(cos(a) * 0.066, 0.158 + sin(a) * 0.077), (cos(a + 0.13) * 0.066, 0.158 + sin(a + 0.13) * 0.077)], 0.0021, 0.0040, 4, 2)[:2] for a in (2 * pi * k / 24 for k in range(24))]), "red", "matte", lift=0.04)
    p.add(on.patch(0, 0.166, 0.0230, 0.0530, 0.0095, n=18), "yellow", "matte", lift=0.08)
    p.add(joined([on.line([(x - 0.007, h), (x + 0.007, h)], 0.0016, 0.0098, 4, 2)[:2] for h in (0.134, 0.150, 0.166, 0.182, 0.198) for x in (-0.009, 0.009)]), "gold_dark", "matte", lift=0.0)
    for s in (1, -1):
        p.add(on.line([(0, 0.108), (s * 0.026, 0.122), (s * 0.037, 0.152), (s * 0.034, 0.178)], [0.0100, 0.0125, 0.0090, 0.0020], 0.0085, 7, 4), "green", "matte", lift=0.10)
    return finish([p], (0.39, 0.43, 0.423), reach=0.09)


# --- Bisküvi ---

def _biscuit(p, put=lambda shape: shape, seed=3, chips=8):
    dice = random.Random(seed)
    rough = lambda a, r, z, k: (r * (1 + 0.012 * sin(5 * a + seed) + 0.008 * sin(8 * a + 2 * seed)), z)
    p.add(put(turned([(0, 0), (0.050, 0.0), (0.0585, 0.0050), (0.0590, 0.0110), (0.0530, 0.0170), (0.0360, 0.0205), (0, 0.0215)], 44, wave=rough)[:2]), "wood_light", "matte",
          tones=lambda v, t, way: 0.42 + 0.34 * max(way.z, 0.0) ** 2 + 0.10 * (t - 0.5))
    for k in range(chips):  # çikolata parçaları
        a, r = 2.39996 * k + 0.4 + seed, 0.0445 * ((k + 0.4) / chips) ** 0.55
        size = dice.uniform(0.0062, 0.0088)
        p.add(put(placed(turned([(size, -0.004), (size, 0.0016), (size * 0.60, 0.0052), (0, 0.0060)], 7), (cos(a) * r, sin(a) * r, 0.0212 - 0.0060 * (r / 0.0445) ** 2), (dice.uniform(-0.3, 0.3), dice.uniform(-0.3, 0.3), a))[:2]), "wood_dark", "glaze", lift=-0.06)
    for k in range(4):  # çatlaklar
        a, r = 1.7 * k + 0.9 + seed, 0.034
        q = [(cos(a) * r, sin(a) * r), (cos(a + 0.22) * (r + 0.009), sin(a + 0.22) * (r + 0.009)), (cos(a + 0.18) * (r + 0.018), sin(a + 0.18) * (r + 0.018))]
        p.add(put(wire([(x, y, 0.0213 - 0.0063 * ((x * x + y * y) ** 0.5 / 0.0445) ** 2.4) for x, y in q], [0.0006, 0.0013, 0.0006], 4, 2)[:2]), "wood", "matte", lift=-0.10)


def biscuit():
    p = Piece("biscuit", smooth=60)
    _biscuit(p)
    return finish([p], (0.12, 0.026, 0.12), reach=0.03)


def biscuit_tin():
    """Kapağı yanına yaslanmış teneke kutu; içinde üç çeşit bisküvi."""
    p = Piece("biscuit_tin", smooth=50)
    p.add(turned([(0, 0), (0.128, 0), (0.1335, 0.004), (0.1335, 0.128), (0.1290, 0.132), (0.1250, 0.128), (0.1250, 0.060), (0, 0.060)], 34), "red", "glaze", lift=0.02)
    for z in (0.008, 0.126):
        p.add(ring(0.1335, 0.0052, (0, 0, z), 34, tube_sides=6), "gold_dark", lift=0.14)
    for k in range(9):  # çevresinde kalpler, aralarında noktalar
        a = 2 * pi * k / 9
        heart = [(sin(b) ** 3 * 0.0185, (0.0145 * cos(b) - 0.0056 * cos(2 * b) - 0.0024 * cos(3 * b) - 0.0010 * cos(4 * b))) for b in (2 * pi * i / 16 for i in range(16))]
        p.add(placed(slab(heart[::-1], 0.006), (sin(a) * 0.1335, -cos(a) * 0.1335, 0.068), (0, 0, a)), "cream", "matte", lift=0.12)
        a += pi / 9
        p.add(orb((0.0052, 0.0052, 0.0052), (sin(a) * 0.1330, -cos(a) * 0.1330, 0.068), 7, 4), "gold_dark", lift=0.20)
    # Kâğıt dantel ve bisküviler
    frill = lambda a, r, z, k: (r, z + (0.0075 * abs(cos(9 * a)) if k in (1, 2) else 0))
    p.add(turned([(0.1235, 0.090), (0.1225, 0.132), (0.1195, 0.132), (0.1190, 0.090)], 72, wave=frill), "white", "matte", lift=0.16)
    p.add(turned([(0.1200, 0.092), (0, 0.092)], 24), "white", "matte", lift=0.0)
    spots = [(0.060 * cos(2 * pi * k / 6), 0.060 * sin(2 * pi * k / 6), 0.098 + 0.013 * (k % 2), (0.34 * sin(2 * pi * k / 6), -0.34 * cos(2 * pi * k / 6), k)) for k in range(6)] + [(0.004, 0.002, 0.127, (0.10, 0.12, 0.3))]
    for k, (x, y, z, rot) in enumerate(spots):
        put = lambda shape, at=(x, y, z), rot=rot: placed(shape[:2], at, rot, 0.92)
        if k in (1, 4):  # reçelli çiçek
            petals = lambda a, r, z, i: (r * (1 + 0.09 * cos(8 * a)), z)
            p.add(put(turned([(0, 0), (0.050, 0), (0.055, 0.006), (0.050, 0.013), (0.024, 0.014), (0.021, 0.010), (0, 0.010)], 40, wave=petals)), "wood_light", "matte", lift=0.24)
            p.add(put(turned([(0.0215, 0.009), (0.0200, 0.0138), (0, 0.0165)], 16)), "red", "glaze", lift=0.12)
        elif k in (2, 5):  # pudra şekerli halka
            p.add(put(ring(0.033, 0.0145, (0, 0, 0.0145), 20, tube_sides=9)), "wood_light", "matte", lift=0.06)
            p.add(put(turned([(0.0185, 0.0235), (0.025, 0.0288), (0.034, 0.0300), (0.043, 0.0285), (0.0475, 0.0215), (0.034, 0.0250)], 26, wave=lambda a, r, z, i: (r + (0.003 * sin(6 * a) if i == 4 else 0), z))), "white", "matte", lift=0.20)
        else:
            _biscuit(p, put, seed=k + 1, chips=7)
    # Kapak: kedi başlı
    lid = lambda shape: placed(shape[:2], (0.209, -0.065, 0.122), (0, 0.95, 0))
    p.add(lid(turned([(0, -0.012), (0.132, -0.012), (0.1385, -0.008), (0.1385, 0.010), (0.1320, 0.016), (0.100, 0.018), (0, 0.021)], 34)), "red", "glaze", lift=0.04)
    p.add(lid(ring(0.1385, 0.0050, (0, 0, -0.006), 34, tube_sides=6)), "gold_dark", lift=0.12)
    p.add(lid(ring(0.098, 0.0030, (0, 0, 0.0185), 30, tube_sides=5)), "gold_dark", lift=0.16)
    head = [(cos(b) * 0.050, sin(b) * 0.042) for b in (2 * pi * i / 24 for i in range(24))]
    turn = lambda shape: lid(placed(shape[:2], (0, 0, 0.0), (0, 0, HALF)))
    p.add(turn(placed(slab(head, 0.007), (0, 0, 0.0225), (-HALF, 0, 0))), "cream", "matte", lift=0.14)
    for s in (1, -1):
        p.add(turn(placed(slab([(s * 0.012, 0.034), (s * 0.044, 0.016), (s * 0.041, 0.062)][::s], 0.0066), (0, 0, 0.0222), (-HALF, 0, 0))), "cream", "matte", lift=0.10)
        p.add(turn(wire([(s * 0.012, 0.006, 0.0268), (s * 0.021, 0.000, 0.0268), (s * 0.030, 0.006, 0.0268)], 0.0022, 5, 3)), "red_dark", "matte")
        p.add(turn(wire([(0, -0.012, 0.0268), (s * 0.007, -0.017, 0.0268), (s * 0.013, -0.012, 0.0268)], 0.0018, 5, 3)), "red_dark", "matte")
    p.add(turn(orb((0.0055, 0.0042, 0.0030), (0, -0.0075, 0.0268), 8, 4)), "pink", "matte", lift=0.04)
    return finish([p], floor=True, reach=0.08)


# --- Anahtarlar ---

def _key(p, put, color, bow, bit, lift=0.0):
    """Sapı +X'e uzanan eski anahtar; başı başlangıç noktasındadır, dişi -Z'ye bakar."""
    add = lambda shape, tone=0.0: p.add(put(shape), color, lift=lift + tone)
    if bow == "clover":
        for x, z in ((-0.0455, 0.0), (0.0140, 0.0480), (0.0140, -0.0480)):
            add(ring(0.0365, 0.0125, (x, 0, z), 18, (HALF, 0, 0), 8))
        add(orb((0.0230, 0.0200, 0.0230), (0.002, 0, 0), 12, 8), 0.06)
    elif bow == "heart":
        way = [(0.052, 0), (0.030, 0.040), (-0.008, 0.074), (-0.054, 0.076), (-0.076, 0.044), (-0.058, 0.012), (-0.036, 0.0)]
        way = way + [(x, -z) for x, z in way[-2:0:-1]]
        add(wire([(x, 0, z) for x, z in way], 0.0130, 8, 3, closed=True))
    elif bow == "cat":
        add(ring(0.0600, 0.0135, (0, 0, 0), 22, (HALF, 0, 0), 8))
        for s in (1, -1):
            add(wire([(-0.026, 0, s * 0.056), (-0.088, 0, s * 0.066), (-0.054, 0, s * 0.022)], [0.0125, 0.0100, 0.0125], 7, 1), 0.02)
    else:  # ay
        add(ring(0.0660, 0.0125, (0, 0, 0), 24, (HALF, 0, 0), 8))
        add(placed(slab(_star(0.036), 0.018), rot=(0, 0, 0)), 0.10)
        for s in (1, -1):
            add(tube([(0, 0, s * 0.028), (0, 0, s * 0.062)], 0.0070, 6))
    rod = [(0.0300, 0.054), (0.0345, 0.060), (0.0300, 0.068), (0.0230, 0.074), (0.0215, 0.082), (0.0215, 0.118), (0.0245, 0.124), (0.0215, 0.130), (0.0200, 0.140), (0.0195, 0.232), (0.0240, 0.238), (0.0240, 0.248),
           (0.0195, 0.254), (0.0195, 0.326), (0.0250, 0.332), (0.0250, 0.342), (0.0160, 0.351), (0, 0.351)]
    add(placed(turned(rod, 16), rot=(0, HALF, 0)), 0.02)
    cuts = {0: [(0.262, 0.0), (0.262, -0.090), (0.282, -0.090), (0.282, -0.062), (0.292, -0.062), (0.292, -0.090), (0.318, -0.090), (0.318, 0.0)],
            1: [(0.262, 0.0), (0.262, -0.070), (0.276, -0.084), (0.290, -0.070), (0.290, -0.046), (0.300, -0.046), (0.300, -0.084), (0.318, -0.084), (0.318, 0.0)],
            2: [(0.262, 0.0), (0.262, -0.054), (0.274, -0.054), (0.274, -0.086), (0.306, -0.086), (0.306, -0.054), (0.318, -0.054), (0.318, 0.0)]}[bit]
    add(slab(cuts, 0.020), 0.04)


def key():
    """Kapı anahtarı: yonca başlı eski pirinç, sapında kırmızı kurdele."""
    p = Piece("key", smooth=50)
    _key(p, lambda shape: shape, "copper", "clover", 0, 0.06)
    for s in (1, -1):  # kurdele
        p.add(wire([(0.098, 0, 0.018), (0.112, s * 0.022, 0.040), (0.098, s * 0.034, 0.058), (0.086, s * 0.020, 0.040), (0.096, 0, 0.020)], 0.0062, 6, 4, squash=0.45), "red", "matte", lift=0.10)
    p.add(placed(band([(0.0200, -0.010), (0.0262, -0.009), (0.0262, 0.009), (0.0200, 0.010)], 16), (0.099, 0, 0), (0, HALF, 0)), "red", "matte", lift=0.04)
    p.add(orb((0.0100, 0.0100, 0.0085), (0.098, 0, 0.0265), 8, 6), "red", "matte", lift=0.14)
    return finish([p], (0.448, 0.201, 0.071), floor=False, reach=0.07)


def keyring():
    """Yere bırakılmış anahtar halkası."""
    p = Piece("keyring", smooth=50)
    p.add(ring(0.170, 0.0135, (0, 0, 0.0145), 30, tube_sides=8), "steel", lift=-0.04)
    p.add(turned([(0, -0.024), (0.014, -0.024), (0.020, -0.014), (0.020, 0.014), (0.014, 0.024), (0, 0.024)], 10, (0, 0.170, 0.0150), (0, HALF, 0)), "steel", lift=0.10)
    for k, (a, color, bow, bit, tip) in enumerate(((-0.42, "copper", "clover", 1, 0.0), (-1.05, "iron", "cat", 0, 0.30), (-1.62, "gold_dark", "heart", 2, 0.05), (-2.30, "steel", "moon", 1, 0.26))):
        at = Vector((cos(a) * 0.182, sin(a) * 0.182, 0.0))
        size = (0.66, 0.60, 0.64, 0.62)[k]
        put = lambda shape, at=at, a=a, size=size, tip=tip: placed(placed(shape[:2], (0, 0, 0), (HALF - 0.10, 0, 0), size), (at.x, at.y, 0.021 + 0.040 * tip), (0, -0.05 - 0.32 * tip, a + 0.25 * (-1) ** k))
        _key(p, put, color, bow, bit, 0.04)
    # Deri künye: üstünde yıldız
    tag = [(-0.032, -0.062), (0.032, -0.062), (0.036, -0.050), (0.036, 0.032), (0.018, 0.056), (-0.018, 0.056), (-0.036, 0.032), (-0.036, -0.050)]
    lay = lambda shape: placed(shape, (-0.030, 0.232, 0.016), (-HALF + 0.05, 0, 0.35))
    p.add(lay(slab(tag, 0.010)), "leather", "matte", lift=0.08)
    p.add(lay(placed(slab(_star(0.024), 0.006), (0, 0.0072, -0.012))), "cream", "matte", lift=0.10)
    return finish([p], (0.548, 0.064, 0.542), floor=True, reach=0.08)


def keyring_hanging():
    """Duvardaki çivide asılı anahtarlar; başlangıç noktası asıldığı yerdir."""
    p = Piece("keyring_hanging", smooth=50)
    p.add(ring(0.250, 0.0170, (0, 0, -0.262), 34, (HALF, 0, 0), 8), "iron", lift=0.06)
    for k, (a, color, bow, bit, y) in enumerate(((-0.52, "copper", "heart", 2, 0.030), (-0.18, "steel", "moon", 1, -0.040), (0.17, "gold_dark", "cat", 0, 0.026), (0.50, "copper", "clover", 1, -0.030))):
        x, z = sin(a) * 0.250, -0.262 - cos(a) * 0.250
        size = (1.02, 1.18, 1.10, 0.98)[k]
        put = lambda shape, x=x, z=z, y=y, size=size, a=a: placed(placed(shape[:2], (0.052 * size, 0, 0), (0, 0, 0), size), (x, y, z), (0.35 * (-1) ** k, HALF - a * 0.12, HALF * 0.55 * (-1) ** k), 1.0)
        _key(p, put, color, bow, bit, 0.04)
    return finish([p], floor=False, reach=0.12)


# --- Örtü ve bezler ---

def cloth_folded():
    """Katlanmış yıldızlı kadife: papağanın örtüsüyle aynı kumaş, kordonla bağlı."""
    p = Piece("cloth_folded", smooth=65)
    wide, half, n = 0.405, 0.142, 22
    path = [(-half + 0.004, 0.110)] + [(-half + 2 * half * k / 7, 0.112) for k in range(1, 7)]
    path += [(half + 0.021 * sin(b), 0.090 + 0.022 * cos(b)) for b in (0.2, 0.8, HALF, 2.34, 2.94)]
    path += [(half - 2 * half * k / 7, 0.068) for k in range(1, 7)]
    path += [(-half - 0.021 * sin(b), 0.046 + 0.022 * cos(b)) for b in (0.2, 0.8, HALF, 2.34, 2.94)]
    path += [(-half + 2 * half * k / 7, 0.024) for k in range(1, 7)] + [(half + 0.004, 0.026)]
    rows = []
    for k, (y, z) in enumerate(path):
        row = []
        for i in range(n):
            x = wide * (i / (n - 1) - 0.5)
            limp = 1 - abs(2 * i / (n - 1) - 1) ** 5
            pinch = exp(-((x - 0.075) / 0.030) ** 2)
            up = (0.0035 * sin(23 * x + 0.8 * k) + 0.006 * limp) * (1.0 if k < 9 else 0.35)
            row.append((x + 0.004 * sin(0.45 * k), y * (1 - 0.055 * pinch), z + up - 0.010 * pinch * (z - 0.060) / 0.05))
        rows.append(row)
    p.add(_sheet(rows, 0.0400), "blue_dark", "matte", tones=lambda v, t, way: t - 0.02 + 0.10 * max(way.z, 0.0))
    on = Skin([[Vector((v.x, -v.z, v.y)) for v in _sheet(rows, 0.0400)[0]], _sheet(rows, 0.0400)[1]])  # üstten bakış
    flat = lambda shape: ([Vector((v.x, v.z, -v.y)) for v in shape[0]], shape[1])
    # Kenarının sırması ve püskülleri
    hem = [Vector(rows[0][i]) + Vector((0, -0.007, 0.004)) for i in range(0, n, 1)]
    p.add(tube(hem, 0.0085, 6), "gold", "matte", lift=0.06)
    # Yıldızlar ve ay
    for x, y, r in ((-0.145, 0.082, 0.022), (-0.020, 0.090, 0.016), (-0.155, -0.065, 0.017), (0.155, 0.070, 0.020), (0.150, -0.075, 0.015), (-0.012, -0.088, 0.018)):
        star = [on.at(x + a, y + b, 0.0) for a, b in _star(r)]
        p.add(flat(([on.at(x, y, 0.0065)] + star + [v + Vector((0, 0.010, 0)) for v in star], [[0, 1 + i, 1 + (i + 1) % len(star)] for i in range(len(star))] + [[1 + i, 1 + len(star) + i, 1 + len(star) + (i + 1) % len(star), 1 + (i + 1) % len(star)] for i in range(len(star))])), "yellow", "matte", lift=0.10)
    arc = [(-0.082 + 0.037 * cos(b), 0.006 + 0.037 * sin(b)) for b in (0.95 + (2 * pi - 1.9) * i / 14 for i in range(15))]
    p.add(flat(on.line(arc, [0.0010, 0.0075, 0.0110, 0.0115, 0.0110, 0.0075, 0.0010], 0.0005, 7, 3, squash=0.5)[:2]), "yellow", "matte", lift=0.12)
    # Kordon ve fiyonk
    x = 0.075
    loop = [(x, -0.156, 0.060), (x, -0.154, 0.018), (x, -0.120, 0.004), (x, 0.120, 0.004), (x, 0.154, 0.018), (x, 0.156, 0.090), (x, 0.130, 0.132), (x, 0.060, 0.139), (x, -0.060, 0.139), (x, -0.130, 0.132), (x, -0.154, 0.104)]
    p.add(wire(loop, 0.0088, 7, 3, closed=True), "gold", "matte", lift=0.08)
    top = 0.146
    for s in (1, -1):
        p.add(wire([(x, 0, top), (x + s * 0.034, -0.030, top + 0.012), (x + s * 0.060, -0.012, top + 0.006), (x + s * 0.036, 0.012, top + 0.006), (x, 0, top)], 0.0062, 6, 4), "gold", "matte", lift=0.10)
        end = Vector((x + s * 0.034, -0.096, top - 0.004))
        p.add(wire([(x, 0, top), (x + s * 0.016, -0.040, top + 0.004), end], 0.0058, 6, 4), "gold", "matte", lift=0.10)
        p.add(placed(turned([(0, 0.010), (0.010, 0.004), (0.010, -0.006), (0.0065, -0.010), (0.0125, -0.040), (0, -0.042)], 9), end, (-HALF + 0.12, 0, s * 0.35)), "gold", "matte", lift=0.14)
    p.add(orb((0.0135, 0.0125, 0.0105), (x, 0, top + 0.002), 9, 6), "gold", "matte", lift=0.16)
    return finish([p], (0.42, 0.142, 0.335), reach=0.08)


def _dots(p, on, spots, put=lambda shape: shape, r=0.0125):
    for x, z in spots:
        p.add(put(on.patch(x, z, r, r, 0.0022, n=12)), "white", "matte", lift=0.16)


def cloth_wet():
    """Elde tutulan ıslak bandana: ortasından toplanmış, benekli etekleri su damlatarak sarkar."""
    p = Piece("cloth_wet", smooth=70)
    n = 48
    corner = lambda a: (0.5 + 0.5 * cos(4 * a - pi)) ** 1.6   # dört köşesi, biri önde değil çaprazda
    fold = lambda a: 0.62 * cos(8 * a + 0.4) + 0.38 * cos(13 * a + 1.1)
    rows = []
    for k in range(11):  # sıkılan boyundan aşağı etek
        t, row = k / 10, []
        for i in range(n + 1):
            a = 2 * pi * i / n
            low = 0.066 - 0.044 * corner(a)
            swell = t ** 0.72
            rr = 0.0195 + (0.056 + 0.010 * corner(a)) * swell + 0.0125 * fold(a) * min(1.0, 2.2 * t) * (0.55 + 0.45 * t) - 0.008 * t ** 4
            row.append((sin(a) * rr, -cos(a) * rr * 0.92, 0.222 + (low - 0.222) * t))
        rows.append(row)
    skirt = _sheet(rows, 0.0060)
    p.add(skirt, "blue", "matte", lift=-0.02)
    p.add(tube([Vector(q) for q in rows[-1]], 0.0046, 5), "blue_dark", "matte", lift=0.14)
    # Yumruğun içindeki boyun ve üstünde açılan tepe
    p.add(turned([(0, 0.214), (0.0205, 0.214), (0.0180, 0.236), (0.0195, 0.290), (0, 0.290)], 36, wave=lambda a, rr, z, k: (rr * (1 + 0.075 * cos(9 * a)), z)), "blue", "matte", lift=-0.06)
    tuft = []
    for k in range(5):
        t = k / 4
        tuft.append([(sin(a) * rr, -cos(a) * rr * 0.92, 0.286 + (0.046 + 0.026 * corner(a)) * t) for a in (2 * pi * i / n for i in range(n + 1)) for rr in (0.0165 + 0.031 * t ** 1.25 + 0.0078 * fold(a) * t,)])
    p.add(_sheet(tuft[::-1], 0.0056), "blue", "matte", lift=0.04)
    p.add(tube([Vector(q) for q in tuft[-1]], 0.0042, 5), "blue_dark", "matte", lift=0.14)
    p.add(orb((0.015, 0.014, 0.012), (0, 0, 0.292), 10, 6), "blue_dark", "matte", lift=0.0)
    for turn in range(8):  # benekler her yanında
        way = 2 * pi * turn / 8
        on = Skin(placed(skirt, rot=(0, 0, -way)))
        for x, z, rr in ((0, 0.176, 0.0072), (0.016 if turn % 2 else -0.016, 0.134, 0.0086), (-0.012 if turn % 2 else 0.012, 0.094, 0.0092)):
            p.add(placed(on.patch(x, z, rr, rr, 0.0018, n=9), rot=(0, 0, way)), "white", "matte", lift=0.16)
    for k, (a, rr, tall, down) in enumerate(((pi / 4, 0.0090, 0.030, 0.003), (3 * pi / 4, 0.0075, 0.026, 0.001), (-pi / 4, 0.0075, 0.026, 0.002), (-3 * pi / 4, 0.0095, 0.032, 0.0))):  # köşelerde damla
        x, y, z = rows[-1][round(a / (2 * pi) * n) % n]
        p.add(_drop((x, y, rr + down), rr, tall), "blue", "glaze", lift=0.34)
    return finish([p], reach=0.06)


def cloth_mask():
    """Siste yüze takılmış ıslak bandana: ağzı örter, ensede düğümlüdür. Başlangıç noktası Head kemiğidir (visuals/zones/fog_masks.gd)."""
    p = Piece("cloth_mask", smooth=65)
    m, n, half = 9, 45, pi
    rows = []
    for k in range(m):
        t, row = k / (m - 1), []
        for i in range(n):
            a = -half + 2 * half * i / (n - 1)
            top = 0.030 + 0.034 * exp(-(a / 0.55) ** 2) - 0.004 * abs(a)
            low = -0.034 - 0.196 * exp(-(abs(a) / 0.72) ** 1.7)
            z = top + (low - top) * t
            r = 0.207 + 0.014 * exp(-(a / 0.34) ** 2) * (1 - t) - 0.012 * t * exp(-(a / 0.9) ** 2)
            r += 0.0065 * sin(9.0 * t + 1.6 * abs(a)) * exp(-(abs(a) - 1.0) ** 2 / 0.35) + 0.0040 * sin(7 * a) * t
            row.append((sin(a) * r, -cos(a) * r * 0.96, z))
        rows.append(row)
    shape = _sheet(rows, 0.0090)
    p.add(shape, "blue", "matte", lift=-0.02)
    on = Skin(shape)
    edge = [Vector(q) for q in rows[-1][2:-2]]
    p.add(tube([v + Vector((0, 0, 0.002)) for v in edge], 0.0062, 6), "blue_dark", "matte", lift=0.12)
    p.add(tube([Vector(q) for q in rows[0]], 0.0070, 6), "blue", "matte", lift=0.10)
    _dots(p, on, [(x, z) for z, xs in ((0.022, (-0.100, -0.036, 0.036, 0.100)), (-0.022, (-0.135, -0.070, 0.0, 0.070, 0.135)), (-0.068, (-0.092, -0.034, 0.034, 0.092)), (-0.114, (-0.055, 0.0, 0.055)), (-0.156, (-0.026, 0.026))) for x in xs])
    # Ensede düğüm ve iki ucu
    back = Vector((0, 0.207, -0.009))
    p.add(orb((0.030, 0.021, 0.031), back, 12, 8), "blue", "matte", lift=0.08)
    for s, long, open_ in ((1, 0.120, 0.46), (-1, 0.098, 0.62)):
        p.add(placed(leaf(long, 0.058, 0.009, bend=0.016), back + Vector((s * 0.008, 0.006, -0.012)), (pi - 0.16, s * open_, 0)), "blue", "matte", lift=0.02)
    for x, z, r in ((-0.018, -0.236, 0.0125), (0.040, -0.212, 0.0095), (0.004, -0.290, 0.0140)):  # damlalar
        y = on.at(x, max(z, -0.190)).y
        p.add(_drop((x, y, z), r, r * 3.2), "blue", "glaze", lift=0.34)
    return finish([p], floor=False, reach=0.09)


def _draped(a, r, rim, wide, fall, into, seed):
    """Kova kenarından sarkan bezin satırları: içeriden kenarın üstüne, oradan dışarı."""
    out, line = [], [(r - 0.030, rim - into), (r - 0.026, rim - into * 0.5), (r - 0.018, rim + 0.004), (r, rim + 0.014), (r + 0.016, rim + 0.004), (r + 0.020, rim - fall * 0.35), (r + 0.017, rim - fall * 0.70), (r + 0.014, rim - fall)]
    for k, (rr, z) in enumerate(line):
        row = []
        for i in range(11):
            u = 2 * i / 10 - 1
            w = u * wide * (1 + 0.10 * max(k - 4, 0) / 3) / 2
            b = a + w / r
            wave = 0.0065 * sin(5.5 * u + seed) * max(k - 3, 0) / 4
            row.append((cos(b) * (rr + wave), sin(b) * (rr + wave), z - (0.016 * cos(3 * u + seed) if k == len(line) - 1 else 0) + (0.004 * sin(6 * u + seed) if k == 0 else 0)))
        out.append(row)
    return out


def cloth_bucket():
    """Islak bezlerin durduğu tahta kova: köpüklü su, kenarından sarkan bandanalar."""
    p = Piece("cloth_bucket", smooth=48)
    p.add(turned([(0, 0), (0.186, 0), (0.192, 0.004, 0.035), (0.236, 0.314, 0.030), (0.233, 0.320), (0.214, 0.320), (0.210, 0.312), (0.196, 0.150), (0, 0.150)], 96, lobes=16), "wood_light", "matte", lift=0.0)
    for z, r in ((0.058, 0.2010), (0.250, 0.2285)):
        p.add(band([(r - 0.008, z - 0.017), (r + 0.0045, z - 0.016), (r + 0.0070, z + 0.016), (r - 0.004, z + 0.017)], 40), "iron", lift=0.10)
        p.add(joined([orb((0.0062, 0.0062, 0.0062), (cos(a) * (r + 0.0062), sin(a) * (r + 0.0062), z), 6, 4) for a in (-1.75, -1.60)]), "steel", lift=0.18)
    # Su, halkaları ve köpük
    p.add(turned([(0.2085, 0.262), (0.200, 0.2660), (0.150, 0.2655), (0, 0.2660)], 34), "blue", "glaze", lift=0.12)
    for x, y, r in ((0.050, -0.055, 0.044), (0.050, -0.055, 0.072), (-0.075, 0.050, 0.030)):
        p.add(ring(r, 0.0030, (x, y, 0.2668), 24, tube_sides=4), "blue", "glaze", lift=0.36)
    dice = random.Random(8)
    foam = [orb(dice.uniform(0.012, 0.024), (cos(a) * (0.176 - 0.020 * dice.random()), sin(a) * (0.176 - 0.020 * dice.random()), 0.272 + 0.008 * dice.random()), 9, 6) for a in (0.70 + 0.095 * k for k in range(11))]
    foam += [orb(dice.uniform(0.010, 0.017), (-0.100 + 0.026 * dice.uniform(-1, 1), -0.080 + 0.026 * dice.uniform(-1, 1), 0.272), 8, 5) for _ in range(6)]
    p.add(joined(foam), "white", "glaze", lift=0.18)
    # Bezler
    for a, wide, fall, seed, color in ((-1.92, 0.150, 0.150, 0.4, "blue"), (-0.42, 0.135, 0.118, 2.0, "red"), (2.05, 0.150, 0.135, 3.4, "blue")):
        rows = _draped(a, 0.226, 0.320, wide, fall, 0.056, seed)
        cloth = _sheet(rows, 0.0085)
        p.add(cloth, color, "matte", lift=0.04)
        turn, back = -HALF - a, a + HALF  # öne çevir, benekle, geri çevir
        on = Skin([[v for v in placed(cloth, rot=(0, 0, turn))[0]], cloth[1]])
        spots = [(x, z) for z, xs in ((0.286, (-0.036, 0.036)), (0.252, (0.0,)), (0.222, (-0.038, 0.038))) for x in xs if z > 0.336 - fall]
        _dots(p, on, spots, lambda shape, back=back: placed(shape, rot=(0, 0, back)), 0.0105)
    # İp kulplar
    for s in (1, -1):
        a = 0.35 if s > 0 else 0.35 + pi
        way = [Vector((cos(a) * 0.236 - sin(a) * u, sin(a) * 0.236 + cos(a) * u, z)) for u, z in ((-0.052, 0.288), (-0.046, 0.306), (0.0, 0.318), (0.046, 0.306), (0.052, 0.288))]
        out = Vector((cos(a), sin(a), 0))
        p.add(wire([v + out * d for v, d in zip(way, (0.0, 0.014, 0.022, 0.014, 0.0))], 0.0085, 7, 4), "cream", "matte", lift=0.0)
        p.add(joined([orb((0.0125, 0.0125, 0.0125), way[k] + out * 0.004, 8, 5) for k in (0, 4)]), "cream", "matte", lift=0.10)
    return finish([p], reach=0.09)


def fish_bucket():
    """Emaye kova: buzların arasından bakan bir balık, iki kuyruk."""
    p = Piece("fish_bucket", smooth=50)
    p.add(turned([(0, 0.006), (0.118, 0.006), (0.122, 0.0), (0.130, 0.0), (0.134, 0.010), (0.170, 0.270), (0.164, 0.272), (0.158, 0.262), (0.150, 0.190), (0, 0.190)], 34), "white", "glaze", lift=0.06)
    p.add(ring(0.1690, 0.0085, (0, 0, 0.274), 34, tube_sides=8), "blue_dark", "glaze", lift=0.14)
    p.add(band([(0.128, 0.012), (0.1385, 0.013), (0.1415, 0.036), (0.133, 0.037)], 34), "blue_dark", "glaze", lift=0.10)
    # Önünde balık resmi
    on = Skin(turned([(0.134, 0.010), (0.170, 0.270)], 34))
    p.add(on.patch(-0.008, 0.150, 0.040, 0.022, 0.0032, n=22), "blue", "matte", lift=0.0)
    p.add(on.line([(0.028, 0.150), (0.046, 0.156), (0.060, 0.170)], [0.0050, 0.0085, 0.0040], 0.0010, 6, 3), "blue", "matte", lift=0.0)
    p.add(on.line([(0.028, 0.150), (0.046, 0.144), (0.060, 0.130)], [0.0050, 0.0085, 0.0040], 0.0010, 6, 3), "blue", "matte", lift=0.0)
    p.add(on.patch(-0.030, 0.155, 0.0050, 0.0055, 0.0052, n=10), "white", "matte", lift=0.2)
    # Buz parçaları
    dice = random.Random(12)
    p.add(turned([(0.1575, 0.246), (0.120, 0.262), (0, 0.268)], 24), "blue", "glaze", lift=0.34)
    for k in range(17):
        a, r = 2.39996 * k, 0.138 * ((k + 0.5) / 17) ** 0.5
        p.add(box((0.046, 0.042, 0.036), (cos(a) * r, sin(a) * r, 0.276 - 0.010 * (r / 0.138)), 0.0075, (dice.uniform(-0.6, 0.6), dice.uniform(-0.6, 0.6), dice.uniform(0, 3))), "diamond", "glaze", lift=(0.06, -0.04, 0.12)[k % 3])
    # Balıklar: biri dışarı bakar, ikisinin kuyruğu dışarıda
    _fish(p, lambda shape: placed(shape[:2], (0.030, -0.066, 0.292), (-HALF + 0.22, 0.10, HALF * 0.86), 1.0))
    for at, rot, size in (((-0.070, 0.040, 0.296), (HALF - 0.28, -0.20, 1.1), 0.92), ((0.066, 0.062, 0.290), (HALF - 0.36, 0.24, -0.9), 0.86)):
        _fish(p, lambda shape, at=at, rot=rot, size=size: placed(shape[:2], at, rot, size))
    # Kulp
    bail = [(sin(a) * 0.180, 0.050 * cos(a), 0.262 + cos(a) * 0.180) for a in (-1.57 + 3.14 * k / 12 for k in range(13))]
    p.add(tube(bail, 0.0060, 7), "iron", lift=0.10)
    p.add(tube([bail[k] for k in (5, 6, 7)], [0.0125, 0.0150, 0.0125], 10), "wood", "matte", lift=0.10)
    for s in (1, -1):
        p.add(placed(turned([(0, -0.004), (0.017, -0.004), (0.017, 0.006), (0.008, 0.013), (0, 0.014)], 10), (s * 0.166, 0, 0.250), (0, s * HALF, 0)), "iron", lift=0.14)
    return finish([p], reach=0.09)


# --- Peynir ve kediye kase ---

def cheese():
    """Bir dilimi kesilmiş delikli peynir."""
    p = Piece("cheese", smooth=40)
    a0, a1, n = 0.42, 2 * pi - 0.52, 34
    loop = lambda r, z, gap=0.0: [Vector((gap * 1.6, 0, z))] + [Vector((cos(a) * r, sin(a) * r, z)) for a in (a0 + gap * 5 + (a1 - a0 - gap * 10) * k / n for k in range(n + 1))]
    rings = [loop(0.119, 0.0), loop(0.1265, 0.006), loop(0.1290, 0.020), loop(0.1290, 0.068), loop(0.1255, 0.083), loop(0.1170, 0.0895)]
    verts, m = [v for r in rings for v in r], n + 2
    faces = [[k * m + i, k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m, (k + 1) * m + i] for k in range(len(rings) - 1) for i in range(m)]
    faces += [[0, i + 1, i] for i in range(1, m - 1)] + [[(len(rings) - 1) * m, (len(rings) - 1) * m + i, (len(rings) - 1) * m + i + 1] for i in range(1, m - 1)]
    p.add((verts, faces), "yellow", "matte", lift=0.0)
    # Kesik yüzler açık renk, delikleri koyu
    for a, side in ((a0, 1), (a1, -1)):
        turn = lambda shape, a=a: placed(shape, rot=(0, 0, a))
        p.add(turn(slab([(0.004, 0.007), (0.120, 0.007), (0.1235, 0.020), (0.1235, 0.068), (0.120, 0.082), (0.004, 0.0850)], 0.0030, (0, -side * 0.0006, 0))), "cream", "matte", lift=0.08)
        for x, z, r in ((0.034, 0.055, 0.0105), (0.070, 0.028, 0.0135), (0.096, 0.060, 0.0085), (0.044, 0.020, 0.0060)):
            hole = turned([(r * 1.10, 0.0), (r, 0.0014), (r * 0.80, 0.0004), (0, 0.0002)], 14)
            p.add(turn(placed(hole, (x, -side * 0.0021, z), (side * HALF, 0, 0))), "yellow", "matte", tones=lambda v, t, way, z=z, r=r: 0.34 - 0.18 * (v.z - z) / r)
    for x, y, r in ((-0.062, 0.030, 0.0190), (-0.020, -0.066, 0.0140), (0.012, 0.078, 0.0110), (-0.084, -0.034, 0.0095), (-0.040, 0.082, 0.0075)):
        hole = turned([(r * 1.12, 0.0), (r, 0.0018), (r * 0.80, 0.0006), (0, 0.0003)], 16, (x, y, 0.0893))
        p.add(hole, "yellow", "matte", tones=lambda v, t, way, y=y, r=r: 0.34 - 0.18 * (v.y - y) / r)
    side = Skin(turned([(0.1290, 0.018), (0.1290, 0.070)], 34))
    for a, z, r in ((0.35, 0.050, 0.013), (-0.45, 0.034, 0.010), (-1.5, 0.052, 0.012), (2.2, 0.036, 0.009)):
        spot = side.patch(0, z, r, r, 0.0016, n=14)
        p.add(placed(spot, rot=(0, 0, a)), "yellow", "matte", tones=lambda v, t, way, z=z, r=r: 0.36 - 0.18 * (v.z - z) / r)
    return finish([p], floor=True, reach=0.05)


def cat_bowl(full):
    """Kedi suratlı seramik kase."""
    p = Piece("cat_bowl_milk" if full else "cat_bowl_empty", smooth=55)
    p.add(turned([(0, 0.004), (0.100, 0.004), (0.104, 0.0), (0.112, 0.0), (0.1170, 0.006), (0.1140, 0.026), (0.1040, 0.050), (0.0990, 0.0555), (0.0930, 0.0550), (0.0890, 0.0480), (0.0780, 0.0200), (0.0600, 0.0130), (0, 0.0120)], 40), "red", "glaze", lift=0.06)
    p.add(band([(0.1130, 0.0045), (0.1190, 0.0060), (0.1182, 0.0130), (0.1130, 0.0140)], 40), "cream", "glaze", lift=0.12)
    on = Skin(turned([(0.1170, 0.006), (0.1140, 0.026), (0.1040, 0.050)], 40))
    for s in (1, -1):
        # Kulaklar kenarda
        ear = [(s * 0.030, 0.0480), (s * 0.068, 0.0440), (s * 0.0555, 0.0790)]
        y = -0.0880
        p.add(slab(ear[::s], 0.0110, (0, y, 0), (0.10, 0, s * 0.45)), "red", "glaze", lift=0.12)
        inner = [(s * 0.0385, 0.0510), (s * 0.0610, 0.0485), (s * 0.0545, 0.0690)]
        p.add(slab(inner[::s], 0.0022, (s * 0.0025, y - 0.0066, 0), (0.10, 0, s * 0.45)), "pink", "matte", lift=0.10)
        p.add(on.line([(s * 0.018, 0.0345), (s * 0.028, 0.0290), (s * 0.038, 0.0345)], 0.0021, 0.0008, 6, 3), "cream", "glaze", lift=0.2)
        p.add(on.line([(0, 0.0200), (s * 0.006, 0.0160), (s * 0.012, 0.0200)], 0.0017, 0.0008, 5, 3), "cream", "glaze", lift=0.2)
        for z in (0.0270, 0.0195):
            p.add(on.line([(s * 0.047, z), (s * 0.071, z * 1.18 - 0.0040)], 0.0014, 0.0006, 5, 2), "cream", "glaze", lift=0.2)
    p.add(placed(orb((0.0052, 0.0034, 0.0036), (0, 0, 0), 9, 5), on.at(0, 0.0250, 0.0004)), "pink", "glaze", lift=0.16)
    for a in (1.15, 2.05, -1.15, -2.05, pi):  # yanlarında patiler
        paw = [on.patch(0, 0.0245, 0.0085, 0.0072, 0.0014, n=12)] + [on.patch(x, z, 0.0034, 0.0040, 0.0012, n=8) for x, z in ((-0.0100, 0.0345), (-0.0035, 0.0385), (0.0035, 0.0385), (0.0100, 0.0345))]
        p.add(placed(joined([q[:2] for q in paw]), rot=(0, 0, a)), "cream", "glaze", lift=0.12)
    if full:
        p.add(turned([(0.0895, 0.0440), (0.0860, 0.0462), (0.060, 0.0456), (0, 0.0456)], 32), "white", "glaze", lift=0.22)
        for r in (0.022, 0.040):
            p.add(ring(r, 0.0011, (0.022, -0.014, 0.0457), 22, tube_sides=4), "white", "glaze", lift=0.34)
        p.add(joined([orb((q, q, q * 0.6), (x, y, 0.0462), 8, 4) for x, y, q in ((-0.052, 0.034, 0.0052), (-0.044, 0.044, 0.0036), (-0.060, 0.024, 0.0030))]), "white", "glaze", lift=0.34)
    return finish([p], reach=0.05)


CATALOG = {"props": {
    "milk_bottle": milk_bottle, "fish": fish, "fish_bucket": fish_bucket, "corn": corn, "corn_sack": corn_sack, "corn_scattered": corn_scattered, "biscuit": biscuit, "biscuit_tin": biscuit_tin,
    "key": key, "keyring": keyring, "keyring_hanging": keyring_hanging, "cloth_folded": cloth_folded, "cloth_wet": cloth_wet, "cloth_mask": cloth_mask, "cloth_bucket": cloth_bucket,
    "cheese": cheese, "cat_bowl_empty": lambda: cat_bowl(False), "cat_bowl_milk": lambda: cat_bowl(True),
}}
