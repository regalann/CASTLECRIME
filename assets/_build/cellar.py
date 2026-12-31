"""Kiler ve depo eşyası: fıçılar, musluklu fıçı, kasalar, sandık yığını, yol sandıkları.

Kasaların üstündeki damgalar yazısızdır: ok, kadeh, balık. Hepsi her dilde aynı okunur. Dış ölçüleri eskisi gibidir.
"""
import random
from math import cos, pi, sin

from gilding import HALF, Piece, Vector, box, finish, orb, placed, ring, slab, tube, turned, wire
from hideaways import rivets
from joinery import Wood, heart


# --- Fıçılar ---

def _cask(p, r, high, staves=14, belly=0.115, hoops=4, seed=1, place=None, lid=True):
    """Tek tek tahtadan fıçı: gövde aşağıdan yukarı şişer, çemberleri demirdir. place: bütün parçayı yerine koyan işlev."""
    place = place or (lambda shape: shape)
    dice = random.Random(seed)
    levels = (0.0, 0.10, 0.30, 0.50, 0.70, 0.90, 1.0)
    wide = lambda t: r * (1 - belly * (2 * t - 1) ** 2)
    gap = 0.035
    for k in range(staves):
        a0, a1 = 2 * pi * (k + gap) / staves, 2 * pi * (k + 1 - gap) / staves
        verts, faces = [], []
        for t in levels:
            q, n = wide(t), len(verts)
            verts += [Vector((cos(a0) * q, sin(a0) * q, high * t)), Vector((cos((a0 + a1) / 2) * q * 1.004, sin((a0 + a1) / 2) * q * 1.004, high * t)), Vector((cos(a1) * q, sin(a1) * q, high * t)),
                      Vector((cos(a1) * (q - 0.035), sin(a1) * (q - 0.035), high * t)), Vector((cos(a0) * (q - 0.035), sin(a0) * (q - 0.035), high * t))]
            if n:
                faces += [[n - 5 + i, n - 5 + (i + 1) % 5, n + (i + 1) % 5, n + i] for i in (0, 1, 2, 4)]
        top = len(verts) - 5
        faces += [[4, 3, 2, 1, 0], [top + i for i in range(5)]]
        p.add(place((verts, faces)), "wood", "matte", lift=dice.choice((-0.05, 0.0, 0.03, 0.07)))
    p.add(place(turned([(0, 0.022), (wide(0.0) - 0.020, 0.022), (wide(0.5) - 0.030, high * 0.5), (wide(1.0) - 0.020, high - 0.040), (0, high - 0.040)], staves)), "wood_dark", "matte", lift=-0.06)  # derzlerin arkası
    for t in ((0.075, 0.300, 0.700, 0.925) if hoops == 4 else (0.110, 0.890)):
        q, tall = wide(t), 0.050 if r > 0.5 else 0.034
        slope = -4 * belly * (2 * t - 1) * r / high * tall / 2
        p.add(place(turned([(q - 0.004 - slope, high * t - tall / 2), (q + 0.011 - slope, high * t - tall / 2 + 0.004), (q + 0.011 + slope, high * t + tall / 2 - 0.004), (q - 0.004 + slope, high * t + tall / 2)], staves * 2 if r > 0.5 else 22)), "iron", "gilt", lift=0.06)
        for e in (0.35, 0.47):  # çemberin perçinli eki
            a = e + t * 5
            p.add(place(orb((0.013, 0.013, 0.013), (cos(a) * (q + 0.010), sin(a) * (q + 0.010), high * t), 6, 4)), "steel", "gilt", lift=0.0)


def _lid(p, r, z, dice, planks=5, place=None):
    """Fıçının kapağı: yan yana tahtalar."""
    place = place or (lambda shape: shape)
    for k in range(planks):
        x0, x1 = -r + 2 * r * k / planks + 0.004, -r + 2 * r * (k + 1) / planks - 0.004
        half = lambda x: max(r * r - x * x, 0.0) ** 0.5
        xs = [x0 + (x1 - x0) * i / 4 for i in range(5)]
        line = [(x, -half(x)) for x in xs] + [(x, half(x)) for x in reversed(xs)]
        line = [q for i, q in enumerate(line) if (Vector((*q, 0)) - Vector((*line[i - 1], 0))).length > 1e-4]
        n = len(line)
        verts = [Vector((x, y, h)) for h in (z - 0.030, z) for x, y in line]
        p.add(place((verts, [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)])), "wood", "matte", lift=dice.choice((0.02, 0.07, 0.11)))


def _stamp(p, points, at, turn, color="wood_dark", lift=-0.26, deep=0.006):
    """Öne ya da yana bakan yüzeye basılmış damga; points (x, z)."""
    p.add(placed(slab(points, deep), at, (0, 0, turn)), color, "matte", lift=lift)


GOBLET = [(-0.075, 0.110), (-0.070, 0.040), (-0.040, 0.000), (-0.012, -0.016), (-0.012, -0.080), (-0.050, -0.100), (-0.050, -0.115), (0.050, -0.115), (0.050, -0.100), (0.012, -0.080), (0.012, -0.016), (0.040, 0.000), (0.070, 0.040), (0.075, 0.110)]
ARROW = [(0, 0.120), (-0.080, 0.030), (-0.032, 0.030), (-0.032, -0.120), (0.032, -0.120), (0.032, 0.030), (0.080, 0.030)]
FISH = [(-0.130, 0.0), (-0.090, 0.046), (-0.020, 0.058), (0.050, 0.026), (0.075, 0.012), (0.130, 0.060), (0.112, 0.0), (0.130, -0.060), (0.075, -0.012), (0.050, -0.026), (-0.020, -0.058), (-0.090, -0.046)]


def barrel_large():
    """Büyük fıçı: önünde kadeh damgası, üstünde mantar tıpa ve ağaç tokmak."""
    p, dice = Wood("barrel_large", smooth=40), random.Random(3)
    _cask(p, 0.712, 1.550, 16, 0.150, 4, 3)
    _lid(p, 0.590, 1.532, dice, 6)
    p.add(turned([(0.045, 1.520), (0.058, 1.530), (0.052, 1.578), (0.030, 1.584), (0, 1.584)], 9, (0.180, -0.240, 0)), "wood_light", "matte", lift=0.0)
    # Unutulmuş tokmak
    p.add(placed(turned([(0.050, -0.090), (0.066, -0.078), (0.066, 0.078), (0.050, 0.090), (0, 0.090)], 10), (-0.210, 0.110, 1.5930), (HALF, 0, 0.6)), "wood_light", "matte", lift=-0.10)
    p.add(tube([(-0.210, 0.110, 1.590), (0.020, 0.268, 1.560)], 0.0180, 7), "wood_dark", "matte", lift=0.16)
    _stamp(p, [(x * 1.35, z * 1.35) for x, z in GOBLET], (0, -0.716, 0.775), 0)
    return finish([p], (1.440, 1.600, 1.440), reach=0.18)


def barrel_small():
    p, dice = Wood("barrel_small", smooth=40), random.Random(6)
    _cask(p, 0.396, 0.800, 11, 0.130, 2, 6)
    _lid(p, 0.336, 0.792, dice, 4)
    p.add(turned([(0.030, 0.780), (0.038, 0.788), (0.034, 0.810), (0.022, 0.814), (0, 0.814)], 8, (0.120, -0.150, 0)), "wood_light", "matte", lift=0.0)
    _stamp(p, heart(0.088), (0, -0.399, 0.400), 0, "red", -0.10)
    return finish([p], (0.802, 0.814, 0.802), reach=0.14)


def barrel_small_stack():
    """İki fıçının üstünde yatan üçüncü fıçı; yuvarlanmasın diye takozlanmıştır."""
    p, dice = Wood("barrel_small_stack", smooth=40), random.Random(9)
    for k, x in enumerate((-0.374, 0.374)):
        put = lambda shape, x=x, a=0.4 + 1.3 * k: placed(shape, (x, 0, 0), (0, 0, a))
        _cask(p, 0.355, 0.790, 10, 0.130, 2, 9 + k, put)
        _lid(p, 0.300, 0.782, dice, 4, put)
    lay = lambda shape: placed(shape, (0, 0.390, 1.098), (HALF, 0, 0))
    _cask(p, 0.307, 0.780, 10, 0.130, 2, 14, lay)
    _lid(p, 0.258, 0.768, dice, 4, lay)
    p.add(placed(turned([(0, 0), (0.258, 0)], 12), (0, 0.376, 1.098), (-HALF, 0, 0)), "wood", "matte", lift=0.0)
    for s in (1, -1):
        for y in (0.170, -0.170):  # takozlar
            wedge = [(s * 0.150, 0.783), (s * 0.330, 0.783), (s * 0.330, 0.860), (s * 0.300, 0.880)]
            p.add(slab(wedge if s > 0 else wedge[::-1], 0.070, (0, y, 0)), "wood_light", "matte", lift=-0.16)
    _stamp(p, [(x * 0.95, z * 0.95) for x, z in GOBLET], (0, -0.3790, 1.098), 0)
    return finish([p], (1.480, 1.416, 0.800), reach=0.18)


def keg():
    """Ayaklığa yatırılmış musluklu fıçı; altında damlayı tutan kova vardır."""
    p, dice = Wood("keg", smooth=40), random.Random(5)
    lay = lambda shape: placed(shape, (0, 0.800, 0.960), (HALF, 0, 0))
    _cask(p, 0.655, 1.480, 16, 0.140, 4, 5, lay)
    for y, s in ((-0.650, 1), (0.770, -1)):
        r = 0.548
        for k in range(5):
            x0, x1 = -r + 2 * r * k / 5 + 0.004, -r + 2 * r * (k + 1) / 5 - 0.004
            half = lambda x: max(r * r - x * x, 0.0) ** 0.5
            xs = [x0 + (x1 - x0) * i / 4 for i in range(5)]
            line = [(x, -half(x)) for x in xs] + [(x, half(x)) for x in reversed(xs)]
            line = [q for i, q in enumerate(line) if abs(q[0] - line[i - 1][0]) + abs(q[1] - line[i - 1][1]) > 1e-4]
            p.add(slab(line, 0.030, (0, y, 0.960)), "wood", "matte", lift=dice.choice((0.02, 0.07, 0.11)))
    # Ayaklık: iki çapraz beşik, iki uzun kiriş
    for y in (-0.440, 0.520):
        cradle = [(-0.640, 0.100), (0.640, 0.100), (0.640, 0.560)] + [(cos(a) * 0.665, 0.960 + sin(a) * 0.665) for a in (-pi / 2 + 0.93 - 1.86 * k / 8 for k in range(9))] + [(-0.640, 0.560)]
        p.add(slab(cradle, 0.110, (0, y, 0)), "wood_dark", "matte", lift=0.08)
        for s in (1, -1):
            p.add(box((0.150, 0.170, 0.110), (s * 0.560, y, 0.055), 0.012), "wood_dark", "matte", lift=0.0)
            rivets(p, [(s * 0.560, y - 0.058, 0.200), (s * 0.560, y - 0.058, 0.440)], 0.016)
    for s in (1, -1):
        p.add(box((0.070, 0.900, 0.110), (s * 0.480, 0.040, 0.200), 0.010), "wood_dark", "matte", lift=0.14)
    # Musluk
    p.add(tube([(0, -0.640, 0.560), (0, -0.745, 0.560)], 0.0360, 9), "gold_dark", "gilt", lift=0.04)
    p.add(turned([(0.060, 0), (0.066, 0.010), (0.052, 0.022), (0, 0.022)], 12, (0, -0.662, 0.560), (HALF, 0, 0)), "gold_dark", "gilt", lift=0.10)
    p.add(tube([(0, -0.730, 0.575), (0, -0.742, 0.550), (0, -0.746, 0.470)], [0.036, 0.034, 0.026], 9), "gold_dark", "gilt", lift=0.04)
    p.add(tube([(0, -0.735, 0.580), (0, -0.735, 0.650)], 0.0140, 7), "gold_dark", "gilt", lift=0.0)
    p.add(tube([(-0.062, -0.735, 0.655), (0.062, -0.735, 0.655)], 0.0190, 8), "red", "matte", lift=0.0)
    p.add(orb((0.011, 0.011, 0.018), (0, -0.746, 0.450), 7, 5), "red_dark", "jewel", lift=0.10)
    # Kova
    p.add(turned([(0.118, 0.0), (0.128, 0.006), (0.158, 0.250), (0.146, 0.250), (0.128, 0.150), (0, 0.150)], 12, (0, -0.660, 0)), "wood", "matte", lift=0.10)
    p.add(turned([(0, 0.176), (0.1330, 0.176)], 12, (0, -0.660, 0)), "red", "matte", lift=-0.10)
    for z in (0.050, 0.200):
        q = 0.128 + 0.030 * z / 0.25
        p.add(turned([(q - 0.004, z - 0.014), (q + 0.008, z - 0.012), (q + 0.010, z + 0.012), (q - 0.002, z + 0.014)], 16, (0, -0.660, 0)), "iron", "gilt", lift=0.06)
    # Üstte tıpa; önünde kadeh damgası
    p.add(turned([(0.050, 0.0), (0.062, 0.010), (0.056, 0.040), (0.030, 0.046), (0, 0.046)], 9, (0, 0.060, 1.600)), "wood_light", "matte", lift=0.0)
    _stamp(p, [(x * 1.7, z * 1.7) for x, z in GOBLET], (0, -0.6670, 1.090), 0)
    return finish([p], (1.440, 1.641, 1.600), reach=0.20)


# --- Kasalar ---

def _crate(p, dice, half, high, at=(0, 0, 0), turn=0.0, mark=None, lid=True, boards=4, edge=0.0, stretch=(1.0, 1.0)):
    """Çıtalı kasa: yan tahtalar, köşe dikmeleri, demir köşebentler; önünde boya damgası, yanlarında çapraz çıta vardır.
    edge: tahtaların pahı. stretch: kare olmayan kasanın enine ve derinliğine çarpanı."""
    put = lambda shape: placed(([Vector((v.x * stretch[0], v.y * stretch[1], v.z)) for v in shape[0]], *shape[1:2]), at, (0, 0, turn))
    inner = half - 0.026
    core = high - (0.040 if lid else 0.110)  # açık kasanın içine saman girecek kadar yer kalır
    p.add(put(box((2 * inner - 0.012, 2 * inner - 0.012, core), (0, 0, 0.016 + core / 2))), "wood_dark", "matte", lift=-0.10)
    tall = (high - 0.030) / boards
    for side in range(4):
        face = lambda shape, side=side: put(placed(shape, (0, 0, 0), (0, 0, side * HALF)))
        for k in range(boards):
            p.add(face(box((2 * half - 0.110, 0.024, tall - 0.010), (0, -inner, 0.012 + tall * (k + 0.5)), edge)), "wood", "matte", lift=dice.choice((0.08, 0.12, 0.17, 0.21)))
        if side % 2:
            a, b = Vector((-half + 0.095, 0, 0.080)), Vector((half - 0.095, 0, high - 0.090))
            way = (b - a).normalized()
            n = Vector((-way.z, 0, way.x)) * 0.036
            p.add(face(slab([(q.x, q.z) for q in (a - n, b - n, b + n, a + n)], 0.022, (0, -half + 0.014, 0))), "wood_light", "matte", lift=-0.12)
        x, y = half * (1 if side in (0, 1) else -1), half * (1 if side in (1, 2) else -1)
        p.add(put(box((0.086, 0.086, high - 0.014), (x - 0.043 * (1 if x > 0 else -1), y - 0.043 * (1 if y > 0 else -1), high / 2 - 0.007), 0.007)), "wood_light", "matte", lift=-0.08)
        for z in (0.034, high - 0.046):  # demir köşeler
            p.add(put(box((0.100, 0.100, 0.052), (x - 0.0460 * (1 if x > 0 else -1), y - 0.0460 * (1 if y > 0 else -1), z), edge)), "iron", "gilt", lift=0.08)
            for s in (1, -1) if side == 0 or edge else ():
                p.add(face(orb((0.011, 0.007, 0.011), (s * (half - 0.050), -half - 0.0045, z), 6, 3)), "steel", "gilt", lift=0.0)
        if mark and side == 0:
            p.add(face(slab(mark, 0.006, (0, -half + 0.0125, high * 0.52))), "cream", "matte", lift=-0.06)
    if lid:
        n = boards + 1
        for k in range(n):
            wide = (2 * half - 0.012) / n
            p.add(put(box((2 * half - 0.020, wide - 0.008, 0.026), (0, -half + 0.006 + wide * (k + 0.5), high - 0.013), edge)), "wood", "matte", lift=dice.choice((0.04, 0.08, 0.13)))


def box_small():
    p, dice = Wood("box_small", smooth=30), random.Random(2)
    _crate(p, dice, 0.394, 0.800, mark=[(x * 1.1, z * 1.1) for x, z in ARROW], edge=0.005)
    return finish([p], (0.800, 0.800, 0.800), reach=0.12)


def box_large():
    p, dice = Wood("box_large", smooth=30), random.Random(8)
    _crate(p, dice, 0.594, 1.200, mark=[(x * 1.7, z * 1.7) for x, z in FISH], boards=5, edge=0.006)
    return finish([p], (1.200, 1.200, 1.200), reach=0.16)


def crates_stacked():
    """Üst üste kasalar: soldaki üst kasa açık, içinden saman ve şişeler görünür; önde alçak bir kasa durur.

    Yerleşim çarpışmayla (colliders.py) aynıdır: arkadaki yığın x -0,87..0,47, y -0,20..0,86, tepesi 1,44 ve ortayı da örter
    (üstüne eşya konur); öndeki kasa x -0,08..0,80, y -0,87..0, tepesi 0,80."""
    p, dice = Wood("crates_stacked", smooth=34), random.Random(17)
    _crate(p, dice, 0.330, 0.720, (-0.535, 0.330, 0), 0.0, [(x, z) for x, z in FISH], boards=3, stretch=(1.0, 1.58))
    _crate(p, dice, 0.330, 0.720, (0.133, 0.330, 0), 0.0, None, boards=3, stretch=(1.0, 1.58))
    _crate(p, dice, 0.330, 0.720, (0.128, 0.330, 0.720), 0.02, heart(0.115), boards=3, stretch=(1.0, 1.56))
    _crate(p, dice, 0.330, 0.700, (-0.532, 0.332, 0.720), -0.02, [(x, z) for x, z in GOBLET], lid=False, boards=3, stretch=(0.985, 1.56))
    _crate(p, dice, 0.420, 0.800, (0.366, -0.536, 0), -0.02, [(x * 1.1, z * 1.1) for x, z in ARROW], boards=4, stretch=(1.0, 0.78))
    base = Vector((-0.532, 0.332, 0.720))
    # Saman yatağı: kabarık bir minder, üstünde incecik yatan saplar
    across, along = 9, 14
    bumps = lambda i, j: 0.664 + 0.022 * sin(i * 1.9 + j * 0.7) * cos(j * 1.3 - i * 0.6) + dice.uniform(-0.008, 0.012) - 0.030 * (i in (0, across) or j in (0, along))
    bed = [base + Vector((-0.290 + 0.580 * i / across, -0.478 + 0.956 * j / along, bumps(i, j))) for j in range(along + 1) for i in range(across + 1)]
    cells = [[j * (across + 1) + i, j * (across + 1) + i + 1, (j + 1) * (across + 1) + i + 1, (j + 1) * (across + 1) + i] for j in range(along) for i in range(across)]
    p.add((bed, cells), "yellow", "matte", lift=-0.20)
    for k in range(64):
        c = base + Vector((dice.uniform(-0.235, 0.235), dice.uniform(-0.420, 0.420), dice.uniform(0.682, 0.696)))
        t, long = dice.uniform(0, 2 * pi), dice.uniform(0.05, 0.11)
        way = Vector((cos(t), sin(t), 0))
        p.add(wire([c - way * long, c + Vector((0, 0, dice.uniform(0.004, 0.014))), c + way * long + Vector((-sin(t), cos(t), 0)) * dice.uniform(-0.02, 0.02) + Vector((0, 0, -0.006))], [0.0036, 0.0048, 0.0030], 3, 1), "yellow", "matte", lift=dice.uniform(-0.12, 0.02))
    for (x, y), tilt, color in (((-0.110, -0.150), 0.10, "green"), ((0.080, 0.050), -0.12, "red_dark"), ((0.120, -0.240), 0.16, "green"), ((-0.080, 0.260), -0.10, "red_dark")):
        put = lambda shape, x=x, y=y, tilt=tilt: placed(shape, base + Vector((x, y, 0.620)), (tilt, tilt * 0.7, 0))
        p.add(put(turned([(0.050, 0), (0.054, 0.010), (0.054, 0.200), (0.022, 0.265), (0.020, 0.330), (0.027, 0.334), (0.027, 0.350), (0, 0.350)], 10)), color, "glaze", lift=0.0)
        p.add(put(turned([(0.0165, 0.345), (0.0185, 0.366), (0, 0.368)], 7)), "wood_light", "matte", lift=0.0)
    # Yığının önüyle alçak kasanın yanındaki aralığa sıkıştırılmış, iple bağlı branda ruloları
    for x, y, r, high, color in ((0.575, -0.100, 0.092, 0.790, "cream"), (0.728, -0.110, 0.068, 0.700, "teal")):
        p.add(turned([(r * 0.94, 0.0), (r, 0.010), (r * 0.97, high * 0.5), (r, high - 0.010), (r * 0.90, high), (r * 0.62, high - 0.012), (r * 0.56, high - 0.002), (r * 0.26, high - 0.014), (0, high - 0.014)], 14, (x, y, 0)), color, "matte", lift=0.0)
        for z in (0.24, 0.76):
            p.add(ring(r * 1.02, 0.0110, (x, y, high * z), 14, tube_sides=5), "wood_light", "matte", lift=0.0)
    # Alçak kasanın üstünde sarılı halat
    for k, (r, z) in enumerate(((0.170, 0.8240), (0.128, 0.8260), (0.150, 0.8640))):
        p.add(ring(r, 0.0230, (0.390, -0.540, z), 16, (0.03 * (k == 2), 0, 0), 5), "cream", "matte", lift=-0.16 - 0.05 * (k % 2))
    p.add(tube([(0.540, -0.560, 0.826), (0.640, -0.640, 0.824), (0.668, -0.740, 0.824)], 0.0220, 6), "cream", "matte", lift=-0.18)
    return finish([p], (1.671, 1.714, 1.800), reach=0.20)


# --- Yol sandıkları ---

def _trunk(name, w, d, high, arch, straps):
    """Deri kaplı, kubbe kapaklı yol sandığı. w, d: yarı ölçüler; arch: kapağın yüksekliği."""
    p = Wood(name, smooth=36)
    body = high - arch - 0.030
    p.add(box((2 * w - 0.050, 2 * d - 0.060, body - 0.030), (0, 0, 0.030 + (body - 0.030) / 2), 0.010), "leather", "matte", lift=-0.04)
    for sx in (1, -1):
        for sy in (1, -1):
            p.add(box((0.110, 0.110, 0.040), (sx * (w - 0.075), sy * (d - 0.080), 0.020), 0.006), "wood_dark", "matte", lift=-0.04)
    steps = 8
    dome = lambda grow: [(sin(a) * (d - 0.030 + grow), body + 0.012 + cos(a) * (arch - 0.004 + grow)) for a in (-HALF + pi * k / steps for k in range(steps + 1))]

    def lid(x0, x1, grow, color, kind, lift, bottom=0.0):
        line = [(-(d - 0.030 + grow), body + 0.012 - bottom)] * (1 if bottom else 0) + dome(grow) + [((d - 0.030 + grow), body + 0.012 - bottom)] * (1 if bottom else 0)
        m = len(line)
        verts = [Vector((x, -y, z)) for x in (x0, x1) for y, z in line]
        p.add((verts, [list(range(m))[::-1], list(range(m, 2 * m))] + [[i, (i + 1) % m, (i + 1) % m + m, i + m] for i in range(m)]), color, kind, lift=lift)

    lid(-w + 0.025, w - 0.025, 0.0, "leather", "matte", 0.03)
    for s in (1, -1):  # uçlardaki ahşap kuşaklar
        lid(s * (w - 0.034) - 0.034, s * (w - 0.034) + 0.034, 0.018, "wood_dark", "matte", 0.10, 0.010)
        p.add(box((0.068, 2 * d - 0.024, 0.058), (s * (w - 0.034), 0, 0.064), 0.008), "wood_dark", "matte", lift=0.10)
        for t in (1, -1):
            p.add(box((0.064, 0.046, body - 0.070), (s * (w - 0.036), t * (d - 0.037), 0.060 + (body - 0.040) / 2), 0.008), "wood_dark", "matte", lift=0.10)
            for z in (0.045, body - 0.040):  # pirinç köşeler
                p.add(box((0.082, 0.064, 0.060), (s * (w - 0.038), t * (d - 0.032), z + 0.010), 0.012), "gold_dark", "gilt", lift=0.04)
        p.add(tube([(s * (w - 0.004), -0.085, body * 0.62), (s * (w + 0.0), -0.070, body * 0.50), (s * (w + 0.0), 0.070, body * 0.50), (s * (w - 0.004), 0.085, body * 0.62)], 0.0120, 6), "leather", "matte", lift=0.20)
    for x in straps:  # kemerler ve tokaları
        lid(x - 0.036, x + 0.036, 0.008, "red_dark", "matte", 0.04, 0.0)
        p.add(box((0.072, 0.016, body - 0.045), (x, -d + 0.026, 0.040 + (body - 0.045) / 2), 0.004), "red_dark", "matte", lift=0.02)
        z = body * 0.66
        p.add(ring(0.040, 0.0085, (x, -d + 0.012, z), 4, (HALF, HALF / 2, 0), 5), "gold", "gilt", lift=0.04)
        p.add(tube([(x, -d + 0.010, z - 0.034), (x, -d + 0.008, z + 0.034)], 0.0060, 5), "gold", "gilt", lift=0.10)
    # Kilit
    p.add(slab([(-0.052, 0.060), (0.052, 0.060), (0.052, 0.0), (0.030, -0.050), (0, -0.072), (-0.030, -0.050), (-0.052, 0.0)], 0.020, (0, -d + 0.022, body - 0.030)), "gold", "gilt", lift=0.02)
    p.add(orb((0.011, 0.005, 0.011), (0, -d + 0.0115, body - 0.018), 8, 4), "black", "matte", lift=0.0)
    p.add(slab([(-0.005, 0.0), (0.005, 0.0), (0.008, -0.030), (-0.008, -0.030)], 0.006, (0, -d + 0.0120, body - 0.020)), "black", "matte", lift=0.0)
    p.add(box((0.050, 0.026, 0.056), (0, -d + 0.022, body + 0.052), 0.006), "gold", "gilt", lift=0.0)
    p.add(box((2 * w - 0.140, 0.012, 0.030), (0, -d + 0.028, body - 0.012), 0.004), "wood_dark", "matte", lift=0.06)
    return p


def trunk_large_a():
    """Büyük yol sandığı: etiketleri gidilen yerleri anlatır; hepsi yazısızdır."""
    p = _trunk("trunk_large_a", 0.600, 0.520, 0.800, 0.230, (-0.280, 0.280))
    y = -0.4920
    p.add(slab([(-0.480 + cos(a) * 0.070, 0.300 + sin(a) * 0.070) for a in (2 * pi * k / 14 for k in range(14))], 0.006, (0, y, 0)), "cream", "matte", lift=0.10)
    p.add(slab([(-0.525, 0.275), (-0.500, 0.325), (-0.484, 0.300), (-0.462, 0.340), (-0.432, 0.275)], 0.006, (0, y - 0.004, 0)), "teal", "matte", lift=0.0)
    p.add(slab([(0.380, 0.230), (0.510, 0.250), (0.498, 0.335), (0.368, 0.315)], 0.006, (0, y, 0)), "yellow", "matte", lift=0.04)
    p.add(slab(heart(0.026, (0.439, 0.284)), 0.006, (0, y - 0.004, 0)), "red", "matte", lift=0.0)
    return finish([p], (1.200, 0.800, 1.040), reach=0.14)


def trunk_medium_a():
    p = _trunk("trunk_medium_a", 0.375, 0.348, 0.581, 0.170, (-0.180, 0.180))
    return finish([p], (0.762, 0.581, 0.700), reach=0.12)


# --- Ganimet çuvalı ---

def loot_sack():
    """Ağzı halatla bağlı, yamalı ganimet çuvalı; önünde elmas damgası, ağzından taşan parıltılar."""
    p = Piece("loot_sack", smooth=50)
    fold = lambda deep: (lambda a, r, z, k: (r * (1 + deep[k] * sin(9 * a + 0.6 * k)) * (1 + 0.035 * sin(2 * a + 1.0)), z))
    line = [(0.110, 0.0), (0.186, 0.014), (0.232, 0.070), (0.246, 0.150), (0.236, 0.235), (0.196, 0.315), (0.130, 0.380), (0.070, 0.420), (0.056, 0.440), (0.078, 0.470), (0.116, 0.515), (0.106, 0.520), (0.060, 0.470), (0, 0.452)]
    deep = [0.0, 0.012, 0.016, 0.016, 0.024, 0.050, 0.110, 0.130, 0.120, 0.130, 0.120, 0.120, 0.080, 0]
    p.add(turned(line, 26, wave=fold(deep)), "cream", "matte", tones=lambda v, t, way: 0.40 + 0.16 * way.z - 0.10 * abs(sin(4.5 * (v.x * 9 + v.y * 7))) * (v.z > 0.34))
    for k, z in enumerate((0.432, 0.446)):  # halat
        p.add(ring(0.066, 0.0125, (0, 0, z), 18, (0.05 - 0.10 * k, 0, 0), 6), "wood_light", "matte", tones=lambda v, t, way: 0.42 + 0.14 * sin(110 * (v.x + v.z) + 80 * v.y))
    for s in (1, -1):
        p.add(tube([(s * 0.010, -0.074, 0.440), (s * 0.052, -0.116, 0.452), (s * 0.058, -0.120, 0.424), (s * 0.014, -0.080, 0.434)], 0.0085, 5), "wood_light", "matte", lift=-0.06)
        p.add(tube([(s * 0.008, -0.078, 0.434), (s * 0.026, -0.128, 0.392), (s * 0.034, -0.158, 0.352)], [0.0085, 0.0085, 0.0110], 5), "wood_light", "matte", lift=-0.06)
    # Elmas damgası: karna sarılan boya
    on = lambda x, z: Vector((x, -(0.2475 ** 2 - x * x) ** 0.5 * (1 - 0.55 * max(abs(z - 0.150) - 0.02, 0) ** 1.4 * 4.0) - 0.004, z))
    for line_ in ([(-0.074, 0.190), (0.074, 0.190), (0.074, 0.190)], [(-0.074, 0.190), (-0.044, 0.232), (0.044, 0.232), (0.074, 0.190), (0.0, 0.088), (-0.074, 0.190)], [(-0.030, 0.190), (0.0, 0.232), (0.030, 0.190), (0.0, 0.088), (-0.030, 0.190)]):
        dots = []
        for (a, b), (c, d) in zip(line_, line_[1:]):
            dots += [on(a + (c - a) * t / 3, b + (d - b) * t / 3) for t in range(3)]
        p.add(tube([tuple(v) for v in dots + [on(*line_[-1])]], 0.0062, 5), "green", "matte", lift=-0.16)
    # Yama
    patch = lambda a, z: Vector((sin(a) * 0.2505, -cos(a) * 0.2505, z))
    rows = [[patch(1.05 + 0.36 * k / 4, z) * 1 for k in range(5)] for z in (0.205, 0.105)]
    p.add(([v for row in rows for v in row], [[k + 1, k, 5 + k, 6 + k] for k in range(4)]), "blue", "matte", lift=0.0)
    for k in range(5):
        for z in (0.205, 0.105):
            v = patch(1.05 + 0.36 * k / 4, z) * 1.004
            p.add(tube([(v.x, v.y, z - 0.012), (v.x, v.y, z + 0.012)], 0.0030, 4), "white", "matte", lift=0.0)
    for x, y, r in ((0.030, -0.020, 0.040), (-0.040, 0.016, 0.036)):  # ağızdan görünen paralar
        p.add(turned([(r, 0), (r, 0.008), (r * 0.78, 0.010), (0, 0.007)], 12, (x, y, 0.482), (0.9, 0.3, x * 20)), "gold", "gilt", lift=0.10)
    return finish([p], (0.476, 0.530, 0.503), reach=0.08)


CATALOG = {"furniture": {
    "barrel_large": barrel_large, "barrel_small": barrel_small, "barrel_small_stack": barrel_small_stack, "keg": keg,
    "box_small": box_small, "box_large": box_large, "crates_stacked": crates_stacked,
    "trunk_medium_a": trunk_medium_a, "trunk_large_a": trunk_large_a,
}, "props": {"loot_sack": loot_sack}}
