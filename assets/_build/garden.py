"""Avluların yeşili ve kuyusu: yaprakları tek tek duran ağaçlar, budanmış çalı, taş kuyu.

Renkleri KayKit dokusundandır (kk_), şatonun teması onları boyar: kar şatosunda ağaçlar karlı, ejderhanınkinde kavruktur.
"""
import random
from math import cos, pi, sin, sqrt

from gilding import HALF, Piece, Vector, box, curve, cylinder, finish, joined, orb, placed, ring, slab, tube, turned, wire


def _frond(at, way, tip, size, lift=0.0):
    """Tek yaprak: `at`ten `tip` yönüne uzanır, sırtı `way`e bakar. Köşe yönleri `way`dir: öbek yumuşak görünür."""
    side = way.cross(tip).normalized() * size * 0.34
    up = way * size
    outline = [at - tip * size * 0.08, at + tip * size * 0.26 + side * 0.92 + up * lift * 0.7, at + tip * size * 0.62 + side * 0.86 + up * lift * 1.3, at + tip * size + up * (lift * 1.7 + 0.04),
               at + tip * size * 0.62 - side * 0.86 + up * lift * 1.3, at + tip * size * 0.26 - side * 0.92 + up * lift * 0.7]
    verts = outline + [at + tip * size * 0.42 + up * (0.15 + lift)]
    faces = [[k, (k + 1) % 6, 6] for k in range(6)] + [[0, 5, 4, 3, 2, 1]]
    return verts, faces, [(way * 0.8 + (v - at).normalized() * 0.2).normalized() for v in verts]


def _sheet(p, shape, color, lift):
    """Tek yüzlü yaprak: yönü kendindendir, yoksa içi çukur olanın hangi yüzü görünür belli olmaz."""
    first = len(p.faces)
    p.add(shape, color, "matte", lift=lift)
    p.sided |= set(range(first, len(p.faces)))


def _bush(p, dice, blobs, size, spread, thin=False):
    """Üst üste binen yaprak öbekleri. `blobs`: (orta, yarıçaplar); `spread` iki yaprağın arasıdır (m).
    `thin`: yukarı bakan yaprağın altı çizilmez; oraya yalnızca öbeğin içinden bakılır."""
    every = [(Vector(at), Vector(r)) for at, r in blobs]
    inside = lambda q, but: any(((q.x - c.x) / r.x) ** 2 + ((q.y - c.y) / r.y) ** 2 + ((q.z - c.z) / r.z) ** 2 < 0.94 for k, (c, r) in enumerate(every) if k != but)
    for k, (c, r) in enumerate(every):
        p.add(orb(tuple(r * 0.96), tuple(c), 14, 9), "kk_grass", "matte", lift=-0.12)
        count = int(4 * pi * ((r.x * r.y + r.x * r.z + r.y * r.z) / 3) / spread ** 2)
        for i in range(count):  # altın açıyla eşit dağılır
            z = 1 - 2 * (i + 0.5) / count
            a = 2.39996 * i + dice.uniform(-0.25, 0.25)
            flat = sqrt(1 - z * z)
            unit = Vector((cos(a) * flat, sin(a) * flat, z))
            spot = c + Vector((unit.x * r.x, unit.y * r.y, unit.z * r.z))
            if inside(spot, k):
                continue
            way = Vector((unit.x / r.x, unit.y / r.y, unit.z / r.z)).normalized()
            fall = Vector((dice.uniform(-0.45, 0.45), dice.uniform(-0.45, 0.45), -0.75)) + unit * 0.55 if z < 0.93 else Vector((cos(a), sin(a), 0))
            tip = (fall - way * fall.dot(way)).normalized()
            leaf, shade = _frond(spot, way, tip, size * dice.uniform(0.80, 1.20), dice.uniform(0.10, 0.30)), dice.uniform(-0.13, 0.09) + 0.09 * way.z
            if thin and way.z > 0.15:
                _sheet(p, (leaf[0], [f[::-1] for f in leaf[1][:-1]], leaf[2]), "kk_grass", shade)
            else:
                p.add(leaf, "kk_grass", "matte", lift=shade)


def _trunk(p, path, radii, sides=16, color="kk_earth"):
    """Köklü, damarlı gövde."""
    path = curve(path, 3)
    n = len(path)
    size = [radii[0] + 0.0] * n
    for k in range(n):
        t = k / (n - 1) * (len(radii) - 1)
        i = min(int(t), len(radii) - 2)
        size[k] = radii[i] + (radii[i + 1] - radii[i]) * (t - i)
    verts, faces = [], []
    for k, q in enumerate(path):
        root = max(1 - q.z / 0.55, 0) ** 2
        for j in range(sides):
            a = 2 * pi * j / sides
            r = size[k] * (1 + 0.95 * root * max(cos(2.5 * a + 0.4), 0) ** 2 + 0.055 * (1 if j % 2 else -1) * (1 - 0.4 * root))
            verts.append(Vector((q.x + cos(a) * r, q.y + sin(a) * r, q.z)))
    for k in range(n - 1):
        faces += [[k * sides + j, k * sides + (j + 1) % sides, (k + 1) * sides + (j + 1) % sides, (k + 1) * sides + j] for j in range(sides)]
    faces += [list(range(sides))[::-1], list(range((n - 1) * sides, n * sides))]
    p.add((verts, faces), color, "matte", lift=0.10)


CROWN = (((0.02, 0.05, 3.36), (1.02, 0.94, 0.90)), ((0.86, 0.22, 2.84), (0.66, 0.62, 0.54)), ((-0.84, -0.26, 2.92), (0.68, 0.64, 0.58)), ((0.12, -0.72, 2.86), (0.64, 0.58, 0.52)), ((-0.12, 0.74, 2.96), (0.68, 0.58, 0.56)), ((0.48, -0.40, 3.62), (0.58, 0.54, 0.50)))


def tree(name="tree", seed=5, house=False):
    """4,4 m'lik ağaç. `house`: kovuğu yerine kuş evi vardır."""
    p, dice = Piece(name, smooth=50), random.Random(seed)
    _trunk(p, [(0, 0, -0.017), (0.02, 0, 0.35), (-0.05, 0.02, 1.25), (0.03, 0, 2.10), (0.02, 0, 2.90)], [0.225, 0.185, 0.160, 0.140, 0.100])
    for path, r in (([(0.0, 0, 1.45), (0.24, 0.05, 1.95), (0.66, 0.16, 2.45), (0.88, 0.20, 2.80)], 0.080), ([(-0.03, 0, 1.70), (-0.26, -0.08, 2.15), (-0.62, -0.22, 2.55), (-0.86, -0.26, 2.90)], 0.080), ([(0.0, -0.02, 1.85), (0.04, -0.28, 2.25), (0.10, -0.62, 2.70)], 0.062), ([(0.0, 0.02, 1.95), (-0.04, 0.32, 2.35), (-0.10, 0.70, 2.80)], 0.062)):
        n = len(path) - 1
        p.add(wire(path, [r * (1 - 0.45 * k / n) for k in range(n + 1)], 8, 3), "kk_earth", "matte", lift=0.04)
    blobs = [((x + dice.uniform(-0.06, 0.06), y + dice.uniform(-0.06, 0.06), z + dice.uniform(-0.05, 0.05)), r) for (x, y, z), r in CROWN]
    _bush(p, dice, blobs, 0.285, 0.182)
    if house:
        _bird_house(p, (-0.035, -0.190, 1.62))
    else:
        _hollow(p, (-0.040, -0.150, 1.20))
    for a, h in ((0.9, 0.020), (3.6, 0.028), (5.2, 0.016)):  # dibinde mantarlar
        spot = Vector((cos(a) * 0.36, sin(a) * 0.36, -0.010))
        p.add(turned([(0.018, 0), (0.014, h * 2), (0.013, h * 3.2)], 8, spot), "kk_cream", "matte", lift=0.10)
        p.add(turned([(0.012, h * 2.8), (0.046, h * 2.9), (0.040, h * 3.9), (0.020, h * 4.7), (0, h * 4.9)], 10, spot), "kk_cream", "matte", lift=-0.16)
    return finish([p], (3.260, 4.418, 2.882), reach=0.45)


def _hollow(p, at):
    """Kovuk: kabuk halkası, içi karanlık; ağzında uyuyan bir sincap kuyruğu gibi kıvrılmış yaprak."""
    x, y, z = at
    p.add(placed(orb((0.070, 0.030, 0.098), (0, 0, 0), 14, 8), (x, y - 0.004, z)), "kk_black", "matte", lift=-0.40)
    p.add(tube([(x + cos(a) * 0.082, y - 0.018 - 0.004 * sin(a), z + sin(a) * 0.112) for a in (2 * pi * k / 16 for k in range(16))], 0.0220, 7, closed=True), "kk_earth", "matte", lift=0.20)
    for s in (1, -1):  # içeriden bakan iki göz
        p.add(orb((0.0145, 0.0060, 0.0165), (x + s * 0.0240, y - 0.0330, z - 0.018), 10, 6), "kk_cream", "matte", tones=lambda v, t, way: 0.95)
        p.add(orb((0.0068, 0.0035, 0.0085), (x + s * 0.0225, y - 0.0385, z - 0.020), 8, 5), "kk_black", "matte", tones=lambda v, t, way: 0.05)


def _bird_house(p, at):
    """Gövdeye çakılmış kuş evi."""
    x, y, z = at
    p.add(box((0.170, 0.150, 0.190), (x, y - 0.065, z), 0.006), "kk_wood_light", "matte", lift=0.10)
    gable = [(-0.085, 0.0), (0.085, 0.0), (0.0, 0.085)]
    p.add(slab(gable, 0.150, (x, y - 0.065, z + 0.094)), "kk_wood_light", "matte", lift=0.10)
    for s in (1, -1):
        p.add(box((0.150, 0.200, 0.018), (x + s * 0.052, y - 0.070, z + 0.148), 0.004, (0, s * 0.79, 0)), "kk_wood", "matte", lift=0.02)
    p.add(placed(turned([(0.034, 0), (0.034, 0.003), (0, 0.003)], 16), (x, y - 0.139, z + 0.022), (HALF, 0, 0)), "kk_black", "matte", lift=-0.40)
    p.add(ring(0.0350, 0.0060, (x, y - 0.142, z + 0.022), 16, (HALF, 0, 0), 6), "kk_wood", "matte", lift=0.10)
    p.add(cylinder(0.0070, 0.050, (x, y - 0.135, z - 0.036), 7, (HALF, 0, 0)), "kk_wood", "matte", lift=0.10)
    p.add(box((0.050, 0.030, 0.300), (x, y + 0.016, z - 0.010), 0.006), "kk_wood", "matte", lift=-0.06)
    # Kapısındaki kuş
    p.add(orb((0.022, 0.024, 0.021), (x, y - 0.142, z + 0.020), 10, 7), "kk_water", "matte", lift=0.10)
    p.add(orb((0.012, 0.010, 0.012), (x, y - 0.158, z + 0.010), 8, 5), "kk_cream", "matte", lift=0.10)
    p.add(placed(turned([(0.0052, 0), (0, 0.012)], 6), (x, y - 0.164, z + 0.022), (HALF, 0, 0)), "kk_wood_light", "matte", lift=0.10)
    for s in (1, -1):
        p.add(orb(0.0036, (x + s * 0.0095, y - 0.1615, z + 0.0275), 6, 4), "kk_black", "matte", lift=-0.40)


def tree_far():
    """Ağacın uzaktan görüneni: ormana ve yol kenarına yüzlercesi dizilir. Biçimi aynı, yaprakları azdır."""
    p, dice = Piece("tree_far", smooth=60), random.Random(5)
    path = [(0, 0, -0.017), (0.02, 0, 0.35), (-0.05, 0.02, 1.25), (0.02, 0, 2.70)]
    p.add(tube(path, [0.30, 0.20, 0.165, 0.11], 7), "kk_earth", "matte", lift=0.08)
    for tip in ((0.88, 0.20, 2.80), (-0.86, -0.26, 2.90)):
        p.add(tube([(0, 0, 1.55), tip], [0.085, 0.05], 5), "kk_earth", "matte", lift=0.0)
    for k, (c, r) in enumerate(CROWN):
        verts, faces, ways = orb(r, c, 9 if k == 0 else 7, 6 if k == 0 else 5)
        push = [dice.uniform(0.93, 1.09) for _ in verts]
        verts = [Vector(c) + (v - Vector(c)) * q for v, q in zip(verts, push)]
        p.add((verts, faces, ways), "kk_grass", "matte", lift=0.07 * dice.uniform(-1, 1), tones=lambda v, t, way: t * 0.8 + 0.02 + 0.10 * way.z)
        for i in range(22):  # kenarından taşan birkaç yaprak
            z = 0.95 - 1.7 * (i + 0.5) / 22
            a, flat = 2.39996 * i, sqrt(1 - z * z)
            way = Vector((cos(a) * flat, sin(a) * flat, z))
            spot = Vector(c) + Vector((way.x * r[0], way.y * r[1], way.z * r[2])) * 0.97
            side = way.cross(Vector((0.2, 0.1, -1))).normalized()
            tip = side.cross(way).normalized() * -1
            tip = tip if tip.z < 0 else -tip
            q = [spot - tip * 0.06, spot + tip * 0.16 + side * 0.15 + way * 0.06, spot + tip * 0.40 + way * 0.15, spot + tip * 0.16 - side * 0.15 + way * 0.06]
            p.add((q, [[0, 1, 2, 3], [3, 2, 1, 0]], [way] * 4), "kk_grass", "matte", lift=dice.uniform(-0.05, 0.15))
    return finish([p], (3.260, 4.418, 2.882), reach=0.45)


def hedge():
    """2 x 1,2 x 0,6 m budanmış çit; uçları düz, yan yana dizilir."""
    p, dice = Piece("hedge", smooth=50), random.Random(7)
    half, tall = 0.225, 1.110
    section = [(-half, 0.0), (-half - 0.010, 0.40), (-half, 0.86), (-half * 0.90, 0.99), (-half * 0.58, 1.080), (0, tall), (half * 0.58, 1.080), (half * 0.90, 0.99), (half, 0.86), (half + 0.010, 0.40), (half, 0.0)]
    n, columns = len(section), 9
    verts = [Vector((-0.965 + 1.93 * i / (columns - 1), y * (1 + (0.05 * sin(2.1 * i + y * 9) if 0 < i < columns - 1 else 0)), z)) for i in range(columns) for y, z in section]
    faces = [[i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1] for i in range(columns - 1) for k in range(n - 1)] + [list(range(n))[::-1], list(range((columns - 1) * n, columns * n))]
    p.add((verts, [f[::-1] for f in faces]), "kk_grass", "matte", lift=-0.24)
    walk, at = [], 0.0  # kesitin çevresi boyunca yaprak sıraları
    for (a, b), (c, d) in zip(section, section[1:]):
        step = sqrt((c - a) ** 2 + (d - b) ** 2)
        while at < step:
            t = at / step
            out = Vector((0, -(d - b), c - a)).normalized()
            walk.append((Vector((0, a + (c - a) * t, b + (d - b) * t)), out))
            at += 0.100
        at -= step
    for row, (spot, out) in enumerate(walk):
        if spot.z < 0.13:
            continue
        for k in range(18):
            x = -1 + 2 * (k + 0.5 * (row % 2) + 0.25) / 18 + dice.uniform(-0.025, 0.025)
            if abs(x) > 0.965:
                continue
            fall = Vector((dice.uniform(-0.5, 0.5), 0, -1)) if abs(out.z) < 0.9 else Vector((dice.uniform(-1, 1), dice.uniform(-1, 1), 0))
            way = (out + Vector((dice.uniform(-0.35, 0.35), 0, 0.12))).normalized()
            tip = (fall - way * fall.dot(way)).normalized()
            p.add(_frond(Vector((x, spot.y, spot.z)) - out * 0.012, way, tip, dice.uniform(0.145, 0.190), dice.uniform(0.10, 0.34)), "kk_grass", "matte", lift=dice.uniform(-0.10, 0.18) + 0.08 * way.z)
    for s in (1, -1):  # uçları
        for row in range(9):
            for k in range(4):
                z, y = 0.150 + 0.108 * row, (k + 0.5 * (row % 2) - 1.75) * 0.110 + dice.uniform(-0.02, 0.02)
                way = Vector((s, dice.uniform(-0.3, 0.3), 0.12)).normalized()
                fall = Vector((0, dice.uniform(-0.5, 0.5), -1))
                p.add(_frond(Vector((s * 0.955, y, min(z, 1.03 - 0.5 * abs(y)))), way, (fall - way * fall.dot(way)).normalized(), dice.uniform(0.135, 0.175), dice.uniform(0.08, 0.24)), "kk_grass", "matte", lift=dice.uniform(-0.12, 0.12))
    for _ in range(16):  # beyaz çiçekler
        spot, out = dice.choice([w for w in walk if w[0].z > 0.25])
        c = Vector((dice.uniform(-0.9, 0.9), spot.y, spot.z)) + out * 0.050
        up = out.to_track_quat("Z", "Y").to_euler()
        for j in range(5):
            a = 2 * pi * j / 5
            p.add(placed(orb((0.0150, 0.0105, 0.0055), (0.0150, 0, 0), 6, 3), c, tuple(up)) if j == 0 else placed(placed(orb((0.0150, 0.0105, 0.0055), (0.0150, 0, 0), 6, 3), rot=(0, 0, a)), c, tuple(up)), "kk_cream", "matte", lift=0.20)
        p.add(orb(0.0085, tuple(c + out * 0.004), 6, 4), "kk_wood_light", "matte", lift=0.30)
    return finish([p], (2.0, 1.197, 0.591), reach=0.16)


def well():
    """Taş kuyu: çakıllı bileziği, padavra çatısı, çıkrığında ipi ve kovası vardır."""
    p, dice = Piece("well", smooth=45), random.Random(9)
    p.add(turned([(0.700, 0.020), (0.740, 0.020), (0.740, 0.700), (0.640, 0.700), (0.620, 0.100), (0.700, 0.050)], 28), "kk_stone_dark", "matte", lift=-0.20)
    p.add(turned([(0.860, 0), (0.870, 0.030), (0.862, 0.090), (0.800, 0.110), (0.700, 0.110)], 28), "kk_stone", "matte", lift=-0.12)
    for row in range(4):  # gövdenin taşları
        z, n = 0.180 + 0.148 * row, 13
        for k in range(n):
            a = 2 * pi * (k + 0.5 * (row % 2)) / n
            wide = 2 * pi * 0.755 / n - 0.014 + dice.uniform(-0.02, 0.01)
            p.add(box((wide, 0.130, 0.138 + dice.uniform(-0.008, 0.004)), (cos(a) * 0.725, sin(a) * 0.725, z), 0.026, (dice.uniform(-0.03, 0.03), dice.uniform(-0.03, 0.03), a - HALF)), "kk_stone", "matte", lift=dice.uniform(-0.22, 0.10))
    for k in range(12):  # bilezik
        a = 2 * pi * (k + 0.5) / 12
        p.add(box((0.385 + dice.uniform(-0.015, 0.006), 0.280, 0.120), (cos(a) * 0.720, sin(a) * 0.720, 0.760 + dice.uniform(-0.006, 0.004)), 0.030, (0, 0, a - HALF)), "kk_stone", "matte", lift=dice.uniform(-0.04, 0.14))
    p.add(turned([(0.622, 0.640), (0, 0.640)], 24), "kk_water", "matte", tones=lambda v, t, way: 0.55)
    for r in (0.20, 0.36):
        p.add(ring(r, 0.0060, (0.05, -0.04, 0.6405), 24, tube_sides=4), "kk_water", "matte", tones=lambda v, t, way: 0.92)
    for s in (1, -1):  # direkler, payandalar
        p.add(box((0.130, 0.150, 1.900), (s * 0.810, 0, 1.190), 0.018, (0, 0, 0)), "kk_wood", "matte", lift=0.0)
        p.add(box((0.170, 0.190, 0.080), (s * 0.810, 0, 0.850), 0.014), "kk_stone_dark", "matte", lift=0.10)
        for t in (1, -1):
            p.add(tube([(s * 0.810, t * 0.040, 1.860), (s * 0.810, t * 0.440, 2.290)], 0.040, 4), "kk_wood", "matte", lift=0.10)
        p.add(tube([(s * 0.790, 0, 1.930), (s * 0.480, 0, 2.300)], 0.036, 4), "kk_wood", "matte", lift=0.10)
        p.add(placed(turned([(0.075, 0), (0.078, 0.010), (0.060, 0.030), (0, 0.034)], 12), (s * 0.874, 0, 1.620), (0, s * HALF, 0)), "kk_stone_dark", "matte", lift=0.16)
    # Çıkrık: dolanmış ip, kol
    p.add(cylinder(0.0420, 1.640, (-0.820, 0, 1.620), 12, (0, HALF, 0)), "kk_wood_light", "matte", lift=0.0)
    for k in range(9):
        p.add(ring(0.0560, 0.0160, (-0.128 + 0.0315 * k, 0, 1.620), 14, (0, HALF, 0), 6), "kk_cream", "matte", lift=-0.30 + 0.08 * (k % 2))
    p.add(tube([(0.800, 0, 1.620), (0.985, 0, 1.620), (1.000, 0, 1.605), (1.000, 0, 1.415), (1.015, 0, 1.400), (1.060, 0, 1.400)], 0.0190, 8), "kk_stone_dark", "matte", lift=0.10)
    p.add(turned([(0.022, 0), (0.030, 0.012), (0.026, 0.060), (0.030, 0.105), (0.020, 0.118), (0, 0.120)], 12, (1.045, 0, 1.400), (0, HALF, 0)), "kk_wood_light", "matte", lift=0.10)
    p.add(tube([(0.060, -0.058, 1.620), (0.030, -0.062, 1.480), (0.004, -0.030, 1.330)], 0.0135, 6), "kk_cream", "matte", lift=-0.24)
    # Kova
    drop = Vector((0, -0.020, 0.930))
    p.add(turned([(0, 0.010), (0.106, 0), (0.112, 0.010), (0.146, 0.270), (0.134, 0.272), (0.104, 0.030), (0, 0.030)], 18, drop), "kk_wood_light", "matte", lift=0.0)
    p.add(joined([placed(box((0.006, 0.010, 0.262), (0, 0, 0), 0), tuple(drop + Vector((cos(a) * 0.1290, sin(a) * 0.1290, 0.136))), (0, 0.128, a)) for a in (2 * pi * k / 12 for k in range(12))]), "kk_wood", "matte", lift=-0.16)
    for h, r in ((0.055, 0.1200), (0.215, 0.1405)):
        p.add(turned([(r - 0.008, h - 0.014), (r + 0.004, h - 0.014), (r + 0.007, h + 0.014), (r - 0.004, h + 0.014)], 18, drop), "kk_stone_dark", "matte", lift=0.10)
    p.add(wire([tuple(drop + Vector((-0.144, 0, 0.245))), tuple(drop + Vector((-0.100, 0, 0.370))), tuple(drop + Vector((0, -0.005, 0.412))), tuple(drop + Vector((0.100, 0, 0.370))), tuple(drop + Vector((0.144, 0, 0.245)))], 0.0100, 6, 3), "kk_stone_dark", "matte", lift=0.16)
    p.add(turned([(0.126, 0.235), (0, 0.238)], 16, drop), "kk_water", "matte", tones=lambda v, t, way: 0.80)
    # Çatı: mertekler, üst üste binen padavralar, sırt
    slope = 0.66
    for s in (1, -1):
        for x in (-0.980, 0.980):
            p.add(tube([(x, 0, 2.725), (x, s * 0.800, 2.105)], 0.034, 4), "kk_wood", "matte", lift=-0.10)
        for row in range(4):
            y, z = 0.735 - 0.190 * row, 2.205 + 0.1475 * row
            shift, x = 0.10 * (row % 2), -1.140
            while x < 1.139:
                w = min(dice.uniform(0.185, 0.255) - (shift if x == -1.140 else 0), 1.140 - x)
                if 1.140 - x - w < 0.09:
                    w = 1.140 - x
                p.add(box((w - 0.010, 0.300 + dice.uniform(-0.012, 0.030), 0.030), (x + w / 2, s * y, z + dice.uniform(-0.003, 0.003)), 0.007, (-s * (slope - 0.075), 0, dice.uniform(-0.012, 0.012))), ("kk_wood", "kk_wood_light")[dice.random() < 0.32], "matte", lift=dice.uniform(-0.16, 0.12))
                x += w
    for k in range(5):
        p.add(box((0.460, 0.150, 0.042), (-0.944 + 0.472 * k, 0, 2.7560 + 0.006 * (k % 2)), 0.012, (0, dice.uniform(-0.015, 0.015), 0)), "kk_wood", "matte", lift=0.10)
    # Taşların arasında yosun, bileziğin üstünde yaprak
    for _ in range(30):
        a, z = dice.uniform(0, 2 * pi), dice.choice((0.020, 0.020, 0.110, 0.255, 0.400))
        r = 0.875 if z < 0.05 else 0.800
        way = Vector((cos(a), sin(a), 0.3)).normalized()
        p.add(_frond(Vector((cos(a) * (r - 0.02), sin(a) * (r - 0.02), z)), way, (Vector((-sin(a) * dice.uniform(-0.7, 0.7), cos(a) * dice.uniform(-0.7, 0.7), 1))).normalized(), dice.uniform(0.09, 0.16), 0.15), "kk_grass", "matte", lift=dice.uniform(-0.05, 0.15))
    return finish([p], (2.360, 2.790, 1.800), reach=0.24)


CATALOG = {"structure": {"tree": tree, "tree_b": lambda: tree("tree_b", 11, True), "tree_far": tree_far, "hedge": hedge, "well": well}}
