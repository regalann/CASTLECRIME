"""Buz Şatosu'nun süsleri: sarkıtlar, kardan adam, kar yığını. Ön yüz -Y'dedir."""
import random
from math import cos, pi, sin

from gilding import HALF, Piece, Vector, finish, orb, placed, ring, tube, turned, wire
from hideaways import cloth


def _snow(v, tone, way):
    """Karın tonu: üstü parlak, altı mavimsi gölge."""
    return 0.62 + 0.26 * way.z


def icicles():
    """Tavana ya da kirişe asılan 2 m'lik buz sarkıtı dizisi; başlangıç noktası üsttedir."""
    p, dice = Piece("icicles", smooth=36), random.Random(4)
    cap = []
    n, sides = 21, 8
    for k in range(n):  # karlı üst şerit, altı dalgalı
        x = -0.985 + 1.970 * k / (n - 1)
        end = min(1.0, 0.30 + 3.4 * min(k, n - 1 - k) / (n - 1))
        wide, tall = 0.108 * end, (0.048 + 0.016 * sin(k * 1.7)) * end
        cap += [Vector((x, cos(2 * pi * i / sides) * wide, -0.044 + sin(2 * pi * i / sides) * tall)) for i in range(sides)]
    faces = [[k * sides + i, (k + 1) * sides + i, (k + 1) * sides + (i + 1) % sides, k * sides + (i + 1) % sides] for k in range(n - 1) for i in range(sides)]
    faces += [[i for i in range(sides)], [(n - 1) * sides + i for i in range(sides)][::-1]]
    p.add((cap, faces), "white", "matte", tones=_snow)
    for i in range(15):
        x = -0.920 + 1.840 * i / 14
        long = (0.30, 0.62, 0.42, 0.84, 0.24, 0.55, 0.34)[i % 7]
        r, y = 0.040 + 0.050 * long, dice.uniform(-0.045, 0.045)
        a, b = dice.uniform(-0.012, 0.012), dice.uniform(-0.012, 0.012)
        shape = turned([(r * 1.25, 0.0), (r, long * 0.12), (r * 1.02, long * 0.20), (r * 0.72, long * 0.42), (r * 0.76, long * 0.48), (r * 0.42, long * 0.74), (0, long)], 7, (x, y, -0.060), (pi + a, b, 0))
        p.add(shape, "diamond", "jewel", tones=lambda v, t, way: 0.60 + 0.42 * min(max(v.z + 0.55, -0.5), 0.5) + 0.16 * way.x)
    for x, y, r in ((-0.55, -0.070, 0.050), (0.20, -0.075, 0.060), (0.74, -0.066, 0.045)):
        p.add(orb((r * 1.5, r * 0.8, r * 0.8), (x, y, -0.060), 9, 6), "white", "matte", tones=_snow)
    return finish([p], (2.000, 0.930, 0.246), floor=False, reach=0.10)


def snowman():
    """Kardan adam: ekose atkısı, ponponlu beresi, dal kolları; elinde küçük fener."""
    p, dice = Piece("snowman", smooth=52), random.Random(2)

    def ball_(r, z, flat, seed):  # elle yuvarlanmış gibi hafif yamuk
        shape = orb((r, r, r * flat), (0, 0, z), 18, 11)
        verts = [v + (v - Vector((0, 0, z))) * 0.018 * sin(5 * v.x / r + seed) * sin(4 * v.y / r + 2 * seed) for v in shape[0]]
        return (verts, *shape[1:])
    for r, z, flat, seed in ((0.450, 0.380, 0.93, 1.0), (0.338, 0.945, 0.92, 2.0), (0.254, 1.370, 0.95, 3.0)):
        p.add(ball_(r, z, flat, seed), "white", "matte", tones=_snow)
    p.add(orb((0.448, 0.446, 0.090), (0, 0, 0.010), 18, 6), "white", "matte", tones=_snow)
    carrot = [(0.040, 0.0), (0.042, 0.020), (0.032, 0.080), (0.022, 0.160), (0, 0.235)]
    p.add(turned(carrot, 10, (0, -0.232, 1.375), (HALF + 0.10, 0, 0)), "orange", "matte", lift=0.0)
    for d, r in ((0.050, 0.0375), (0.105, 0.0290)):
        p.add(placed(ring(r, 0.0030, (0, 0, d), 10, tube_sides=4), (0, -0.232, 1.375), (HALF + 0.10, 0, 0)), "red_dark", "matte", lift=0.10)
    for s in (1, -1):
        p.add(orb((0.030, 0.020, 0.038), (s * 0.088, -0.232, 1.448), 10, 6), "black", "glaze", lift=0.0)
        p.add(orb((0.009, 0.007, 0.012), (s * 0.088 - 0.010, -0.250, 1.462), 6, 4), "white", "matte", lift=0.2)
        p.add(orb((0.034, 0.012, 0.022), (s * 0.148, -0.198, 1.350), 8, 5), "pink", "matte", lift=0.06)
        p.add(tube([(s * 0.050, -0.226, 1.512), (s * 0.090, -0.222, 1.526), (s * 0.128, -0.206, 1.516)], [0.004, 0.008, 0.004], 5), "wood_dark", "matte", lift=0.0)
    p.add(tube([(sin(a) * 0.112, -0.2380 + 0.026 * abs(sin(a)) ** 2, 1.318 - cos(a) * 0.050) for a in (-1.15 + 2.3 * k / 8 for k in range(9))], [0.004, 0.009, 0.010, 0.010, 0.010, 0.010, 0.010, 0.009, 0.004], 6), "black", "matte", lift=0.0)
    for z, y in ((1.070, -0.312), (0.930, -0.342), (0.780, -0.300)):  # düğmeler
        p.add(orb((0.030, 0.018, 0.030), (0, y, z), 9, 6), "black", "glaze", lift=0.06)
    # Dal kollar; sağ elde fener
    for s, up in ((1, 0.0), (-1, -0.110)):
        p.add(wire([(s * 0.270, 0, 1.020), (s * 0.420, -0.030, 1.100), (s * 0.560, -0.050, 1.210 + up), (s * 0.690, -0.060, 1.400 + up * 1.6)], [0.026, 0.022, 0.018, 0.010], 7, 2), "wood_dark", "matte", lift=0.10)
        for t in ((0.570, 1.225, 0.738, 1.265), (0.625, 1.300, 0.600, 1.420)):
            p.add(tube([(s * t[0], -0.052, t[1] + up * 1.2), (s * t[2], -0.058, t[3] + up * 1.4)], [0.012, 0.005], 6), "wood_dark", "matte", lift=0.10)
    x, z = -0.600, 0.830
    p.add(tube([(x, -0.052, 1.110), (x, -0.052, z + 0.190)], 0.0050, 5), "iron", "gilt", lift=0.10)
    p.add(turned([(0.060, z - 0.010), (0.066, z), (0.060, z + 0.014), (0.046, z + 0.020)], 10, (x, -0.052, 0)), "iron", "gilt", lift=0.06)
    p.add(turned([(0.046, z + 0.018), (0.050, z + 0.070), (0.044, z + 0.122)], 10, (x, -0.052, 0)), "yellow", "flame", tones=lambda v, t, way: 0.72)
    p.add(turned([(0.056, z + 0.118), (0.062, z + 0.126), (0.030, z + 0.166), (0.012, z + 0.176), (0.010, z + 0.196), (0, z + 0.198)], 10, (x, -0.052, 0)), "iron", "gilt", lift=0.06)
    for k in range(4):
        a = HALF * k + pi / 4
        p.add(tube([(x + cos(a) * 0.053, -0.052 + sin(a) * 0.053, z + 0.010), (x + cos(a) * 0.053, -0.052 + sin(a) * 0.053, z + 0.126)], 0.0045, 5), "iron", "gilt", lift=0.10)
    # Atkı
    p.add(ring(0.222, 0.056, (0, 0.004, 1.182), 24, (0.06, 0, 0), 8, (1.0, 0.98)), "red", "matte", lift=0.0)
    rows = [[Vector((0.115 + 0.055 * (2 * k / 3 - 1) + 0.050 * t, -0.255 - 0.100 * sin(t * 1.9) - 0.012 * sin(2.2 * k), 1.200 - 0.360 * t)) for k in range(4)] for t in (0, 0.25, 0.5, 0.75, 1.0)]
    p.add(cloth(rows, (0, 0.022, 0)), "red", "matte", lift=0.0)
    for t in (0.62, 0.80):  # atkının çizgileri
        band_ = [[Vector((0.115 + 0.057 * (2 * k / 3 - 1) + 0.050 * q, -0.2585 - 0.100 * sin(q * 1.9) - 0.012 * sin(2.2 * k), 1.200 - 0.360 * q)) for k in range(4)] for q in (t, t + 0.09)]
        p.add(cloth(band_, (0, 0.004, 0)), "cream", "matte", lift=0.04)
    for a in (0.9, 2.2, 3.5, 4.8, 6.0):
        p.add(ring(0.0585, 0.0115, (cos(a) * 0.222, 0.004 + sin(a) * 0.2175, 1.182 + 0.0133 * sin(a)), 12, (HALF, 0, a), 5), "cream", "matte", lift=0.04)
    for k in range(4):
        x0 = rows[-1][k]
        p.add(tube([tuple(x0 + Vector((0, 0.010, 0.010))), tuple(x0 + Vector((0.004, 0.008, -0.050)))], [0.012, 0.006], 5), "cream", "matte", lift=0.0)
    # Bere
    p.add(turned([(0.222, 1.500), (0.236, 1.520), (0.236, 1.556), (0.222, 1.576), (0.205, 1.570)], 22, (0, 0.024, 0)), "white", "matte", lift=0.0)
    p.add(wire([(0, 0.026, 1.540), (0, 0.030, 1.640), (0.040, 0.040, 1.730), (0.130, 0.055, 1.760), (0.215, 0.066, 1.690), (0.245, 0.074, 1.610)], [0.214, 0.180, 0.124, 0.076, 0.044, 0.026], 14, 2), "blue", "matte", lift=0.04)
    p.add(orb((0.056, 0.056, 0.056), (0.248, 0.076, 1.575), 10, 7), "white", "matte", lift=0.10)
    for k in range(5):  # dibindeki kar topları
        a = 0.5 + 1.15 * k
        r = dice.uniform(0.050, 0.085)
        p.add(orb((r, r, r * 0.8), (cos(a) * 0.450, sin(a) * (0.360 if sin(a) > 0 else 0.440), r * 0.45), 9, 6), "white", "matte", tones=_snow)
    return finish([p], (1.481, 1.886, 0.947), floor=False, reach=0.16)


def snow_pile():
    """Rüzgârın sürüklediği kar; içine saplanmış kürek ve bir küçük köknar dalı."""
    p, dice = Piece("snow_pile", smooth=70), random.Random(7)
    mounds = ((0.0, 0.0, 0.930, 0.720, 0.390), (0.560, 0.250, 0.560, 0.470, 0.270), (-0.600, -0.150, 0.530, 0.480, 0.235), (0.330, -0.330, 0.420, 0.360, 0.170))

    def top(x, y):
        return max(max(h * max(1 - ((x - a) / w) ** 2 - ((y - b) / d) ** 2, 0) ** 0.75 for a, b, w, d, h in mounds) + 0.012 * sin(7 * x + 2) * sin(8 * y), 0)

    def reach(a):  # o yönde karın bittiği yer
        r = 1.30
        while r > 0.05 and top(cos(a) * r, sin(a) * r) < 0.012:
            r -= 0.02
        return r

    rows, sides = 9, 36
    verts = [Vector((0, 0, top(0, 0)))]
    for j in range(1, rows + 1):
        for k in range(sides):
            a = 2 * pi * k / sides
            r = reach(a) * (j / rows) ** 0.85
            x, y = cos(a) * r, sin(a) * r
            verts.append(Vector((x, y, top(x, y) if j < rows else 0.0)))
    faces = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)]
    faces += [[1 + j * sides + k, 1 + (j + 1) * sides + k, 1 + (j + 1) * sides + (k + 1) % sides, 1 + j * sides + (k + 1) % sides] for j in range(rows - 1) for k in range(sides)]
    faces.append([1 + (rows - 1) * sides + k for k in range(sides)][::-1])
    p.add((verts, faces), "white", "matte", tones=lambda v, t, way: 0.50 + 0.38 * max(way.z, 0) ** 2)
    for x, y, r in ((0.780, -0.420, 0.085), (0.900, -0.330, 0.055), (-0.930, 0.330, 0.075), (-0.420, -0.600, 0.060), (0.150, 0.640, 0.065)):
        p.add(orb((r, r, r * 0.85), (x, y, r * 0.55), 10, 7), "white", "matte", tones=_snow)
    for x, y, a in ((-0.30, -0.20, 0.3), (-0.12, -0.34, 0.5), (0.08, -0.30, 0.9), (0.26, -0.40, 1.1)):  # tilki izleri
        for dx, dy, r in ((0, 0, 0.026), (-0.022, 0.030, 0.012), (0.0, 0.038, 0.012), (0.022, 0.030, 0.012)):
            p.add(orb((r, r, 0.007), (x + cos(a) * dx - sin(a) * dy, y + sin(a) * dx + cos(a) * dy, top(x + cos(a) * dx - sin(a) * dy, y + sin(a) * dx + cos(a) * dy) + 0.001), 7, 4), "blue", "matte", lift=0.30)
    for k in range(5):  # kardan çıkan otlar
        a = dice.uniform(-0.5, 0.5)
        p.add(tube([(-0.640 + 0.024 * k, 0.110, 0.080), (-0.640 + 0.024 * k + 0.10 * a, 0.100, 0.260 + 0.030 * (k % 3))], [0.010, 0.002], 5), "wood_light", "matte", lift=-0.10)
    return finish([p], (2.261, 0.420, 1.457), reach=0.14)


CATALOG = {"decor": {"icicles": icicles, "snowman": snowman, "snow_pile": snow_pile}}
