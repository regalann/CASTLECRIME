"""Her şatonun kendi ağacı. Hepsi garden.py'deki ağacın yerine geçer: gövdesi aynı yerdedir, tacı onun kutusundan taşmaz ve
2,3 m'den aşağı inmez; seviye planı ve çarpışma değişmez (visuals/pieces/piece_looks.gd).

Yaprak, dal ve gövde KayKit dokusundandır (kk_), şatonun teması boyar; meyve, şeker, altın ve kar kendi rengindedir.
"""
import random
from math import atan2, cos, hypot, pi, sin, sqrt

from mathutils import Euler, geometry
from mathutils.bvhtree import BVHTree

from garden import CROWN, _bush, _frond, _hollow, _sheet, _trunk
from gilding import HALF, Piece, Vector, box, curve, cylinder, finish, joined, orb, placed, ring, slab, spiral, tube, turned, wire

LEAF, BARK = "kk_grass", "kk_earth"


def _spread(shape, apart, dice):
    """Kapalı şeklin yüzünde, birbirine `apart`tan yakın olmayan noktalar: (yer, yön). Yön köşelerde yuvarlaktır."""
    verts, faces = [Vector(v) for v in shape[0]], shape[1]
    ways = [Vector() for _ in verts]
    cells, areas = [], []
    for f in faces:
        for k in range(1, len(f) - 1):
            tri = (f[0], f[k], f[k + 1])
            a, b, c = (verts[i] for i in tri)
            n = (b - a).cross(c - a) / 2
            if n.length < 1e-9:
                continue
            for i in tri:
                ways[i] += n
            cells.append(tri)
            areas.append(n.length)
    out, near = [], {}
    for tri in dice.choices(cells, areas, k=int(sum(areas) / apart ** 2 * 14)):
        u, v = dice.random(), dice.random()
        u, v = (1 - u, 1 - v) if u + v > 1 else (u, v)
        mix = lambda row: row[tri[0]] * (1 - u - v) + row[tri[1]] * u + row[tri[2]] * v
        at = mix(verts)
        cell = tuple(int(q // apart) for q in at)
        if any((at - q).length < apart for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) for q in near.get((cell[0] + x, cell[1] + y, cell[2] + z), ())):
            continue
        near.setdefault(cell, []).append(at)
        out.append((at, mix(ways).normalized()))
    return out


def _outward(shape):
    """Kapalı şeklin yüzleri dışa bakmıyorsa (hacmi eksi çıkar) çevirir: yapraklar içeri bitmesin."""
    verts, faces = [Vector(v) for v in shape[0]], shape[1]
    volume = sum(verts[f[0]].dot(verts[a].cross(verts[b])) for f in faces for a, b in zip(f[1:], f[2:]))
    return (verts, faces) if volume > 0 else (verts, [list(f)[::-1] for f in faces])


def _snipped(at, way, tip, size, lift):
    """Kırpılmış çalının yatık yaprağı: `garden._frond`un dört üçgenlik hâli, yalnızca üstü vardır."""
    side, up = way.cross(tip).normalized() * size * 0.345, way * size
    verts = [at - tip * size * 0.08, at + tip * size * 0.44 + side + up * lift * 1.1, at + tip * size + up * (lift * 1.7 + 0.04), at + tip * size * 0.44 - side + up * lift * 1.1, at + tip * size * 0.42 + up * (0.15 + lift)]
    return verts, [[(k + 1) % 4, k, 4] for k in range(4)], [(way * 0.8 + (v - at).normalized() * 0.2).normalized() for v in verts]


def _clipped(p, dice, shapes, size, apart, clear=()):
    """Makasla kırpılmış çalı: kapalı şekillerin yüzüne sık ve yatık dizilen yapraklar; `size` yere göre de değişebilir. Başka şeklin içinde ya da `clear`deki
    (yer, yarıçap) kürelerde kalan yere yaprak konmaz."""
    shapes = [_outward(s) for s in shapes]
    trees = [BVHTree.FromPolygons([Vector(v) for v in s[0]], s[1]) for s in shapes]

    def inside(tree, at):
        spot, way, _, _ = tree.find_nearest(at)
        return (at - spot).dot(way) < -0.01

    for k, shape in enumerate(shapes):
        _sheet(p, shape, LEAF, -0.14)   # yönünü `_outward` buldu
        for at, way in _spread(shape, apart, dice):
            if any(inside(tree, at) for j, tree in enumerate(trees) if j != k) or any((at - Vector(c)).length < r for c, r in clear):
                continue
            a = dice.uniform(0, 2 * pi)
            fall = Vector((dice.uniform(-0.4, 0.4), dice.uniform(-0.4, 0.4), -1)) if way.z < 0.9 else Vector((cos(a), sin(a), 0))
            tip = (fall - way * fall.dot(way)).normalized()
            _sheet(p, _snipped(at - way * 0.010, way, tip, (size(at) if callable(size) else size) * dice.uniform(0.85, 1.15), dice.uniform(0.06, 0.20)), LEAF, dice.uniform(-0.10, 0.10) + 0.08 * way.z)


def _branches(p, every, sides=8):
    for path, r in every:
        n = len(path) - 1
        p.add(wire(path, [r * (1 - 0.5 * k / n) for k in range(n + 1)], sides, 3), BARK, "matte", lift=0.04)


def _rope(p, z0, z1, r, thick=0.026, color="wood_light"):
    """Gövdeye sarılı halat."""
    n = int((z1 - z0) / (thick * 1.75))
    for k in range(n + 1):
        t = k / n
        p.add(ring(r + 0.004 * sin(k * 2.4), thick, (0, 0, z0 + (z1 - z0) * t), 18, (0.035 * sin(k * 1.7), 0.035 * cos(k * 2.3), 0), 6), color, "matte", lift=-0.10 + 0.07 * (k % 2))


def _flower(p, at, way, size, color, heart="yellow"):
    """Beş yapraklı küçük çiçek."""
    up = way.to_track_quat("Z", "Y").to_euler()
    verts = [Vector((0, 0, size * 0.08))]
    for k in range(5):  # her yaprağın iki ucu ve dibi: yuvarlak görünür
        for turn, r, rise in ((-0.36, 0.94, 0.30), (0.36, 0.94, 0.30), (pi / 5, 0.44, 0.10)):
            a = 2 * pi * k / 5 + turn
            verts.append(Vector((cos(a) * size * r, sin(a) * size * r, size * rise)))
    _sheet(p, placed((verts, [[0, 1 + k, 1 + (k + 1) % 15] for k in range(15)]), at, up), color, 0.12)
    p.add(placed(turned([(size * 0.22, size * 0.08), (0, size * 0.30)], 5), at, up), heart, "matte", lift=0.10)


# --- 1: Miskin Kedi Şatosu ---
def tree_cat():
    """Kedi kafası biçiminde budanmış; gövdesine tırmalama halatı sarılmış. İki yüzünden de bakar."""
    p, dice = Piece("tree_cat", smooth=50), random.Random(3)
    _trunk(p, [(0, 0, -0.017), (0.02, 0, 0.35), (-0.03, 0.02, 1.25), (0.01, 0, 2.10), (0, 0, 2.90)], [0.215, 0.170, 0.155, 0.145, 0.120], 12)
    _branches(p, [([(0.0, 0, 1.75), (0.20, 0.03, 2.15), (0.55, 0.06, 2.60)], 0.075), ([(0.0, 0, 1.85), (-0.22, -0.03, 2.25), (-0.58, -0.05, 2.65)], 0.075)], 6)
    middle, r = Vector((0, 0, 3.100)), Vector((1.240, 0.960, 0.780))
    head = orb(tuple(r), tuple(middle), 14, 9)
    ears = []
    for s in (1, -1):
        cone = turned([(0.460, 0), (0.400, 0.200), (0.270, 0.480), (0.120, 0.720), (0, 0.800)], 14, squash=(1, 0.58))
        ears.append(placed(cone, (s * 0.700, 0, 3.560), (0, s * 0.33, 0)))
    face = lambda x, z, out=0.0: -(r.y * sqrt(max(1 - (x / r.x) ** 2 - ((z - middle.z) / r.z) ** 2, 0.0)) + out)
    _clipped(p, dice, [head] + ears, 0.248, 0.138)
    for turn in (1, -1):  # ön ve arka yüz
        seen = lambda at: (at[0] * turn, at[1] * turn, at[2])
        for s in (1, -1):
            arc = [(s * 0.480 + x, 3.240 - 0.150 * (1 - (x / 0.250) ** 2)) for x in (-0.250, -0.170, -0.060, 0.060, 0.170, 0.250)]  # uyuklayan göz
            p.add(wire([seen((x, face(x, z, 0.085), z)) for x, z in arc], [0.020, 0.046, 0.050, 0.046, 0.020], 7, 3), "black", "matte", lift=-0.10)
            for k, x in enumerate((-0.200, 0.0, 0.200)):  # kirpikler
                z = 3.240 - 0.150 * (1 - (x / 0.250) ** 2)
                p.add(tube([seen((s * 0.480 + x, face(s * 0.480 + x, z, 0.085), z)), seen((s * 0.480 + x * 1.35, face(s * 0.480 + x, z, 0.135), z - 0.105))], [0.022, 0.006], 5), "black", "matte", lift=-0.10)
            for dz, drop in ((0.10, 0.14), (0.0, 0.0), (-0.10, -0.15)):  # bıyıklar: ince dallar
                p.add(wire([seen((s * 0.300, face(0.300, 2.930, 0.02), 2.930 + dz * 0.6)), seen((s * 0.850, -0.980, 2.960 + dz * 1.5)), seen((s * 1.480, -0.900, 2.930 + dz * 1.5 + drop))], [0.020, 0.016, 0.006], 5, 4), "wood_light", "matte", lift=0.05)
            p.add(wire([seen((0, face(0, 2.900, 0.085), 2.900)), seen((s * 0.090, face(0.09, 2.800, 0.090), 2.790)), seen((s * 0.210, face(0.21, 2.830, 0.085), 2.840))], [0.026, 0.030, 0.012], 6, 4), "black", "matte", lift=-0.10)
            for x, h in ((-0.110, 0.19), (0.030, 0.20), (0.150, 0.22), (-0.050, 0.32), (0.080, 0.34), (0.010, 0.46)):  # kulağın içi çiçekli
                _flower(p, Vector(seen((s * (0.700 + h * 0.33 + x), -0.300 + h * 0.30, 3.560 + h))), Vector((0, -turn, 0.30)), 0.095, "pink", "cream")
        p.add(placed(orb((0.125, 0.070, 0.085), (0, 0, 0), 12, 7), seen((0, face(0, 2.960, 0.070), 2.960))), "pink", "matte", lift=0.08)
    _rope(p, 0.560, 1.180, 0.166)
    for k, a in enumerate((-1.9, -1.62, -1.34)):  # tırmık izi
        at = lambda z, slip: (cos(a + slip) * 0.158 - 0.03, sin(a + slip) * 0.158 + 0.02, z)
        p.add(tube([at(1.640 - 0.03 * k, 0), at(1.500 - 0.03 * k, 0.10), at(1.330 - 0.03 * k, 0.16)], [0.004, 0.014, 0.004], 5), "wood_light", "matte", lift=0.22)
    return finish([p], (3.000, 4.400, 2.300), reach=0.45)


def tree_fish():
    """Kedinin gözünün önünden gitmeyen balık: pullu gövde, yelpaze kuyruk, şaşkın göz."""
    p, dice = Piece("tree_fish", smooth=50), random.Random(12)
    _trunk(p, [(0, 0, -0.017), (-0.02, 0, 0.35), (0.03, 0.02, 1.25), (-0.02, 0, 2.10), (0, 0, 2.90)], [0.215, 0.170, 0.155, 0.145, 0.120])
    _branches(p, [([(0.0, 0, 1.70), (0.22, 0.03, 2.10), (0.56, 0.05, 2.62)], 0.070), ([(0.0, 0, 1.80), (-0.20, -0.03, 2.20), (-0.50, -0.05, 2.66)], 0.070)])
    half = [(-0.92, 0.10), (-0.70, 0.22), (-0.30, 0.50), (0.15, 0.68), (0.60, 0.66), (0.98, 0.46), (1.22, 0.16)]
    rings = [[(x, sin(2 * pi * k / 16) * r * 0.62, 3.240 + cos(2 * pi * k / 16) * r) for k in range(16)] for x, r in half]
    verts = [Vector(q) for row in rings for q in row]
    faces = [[i * 16 + k, i * 16 + (k + 1) % 16, (i + 1) * 16 + (k + 1) % 16, (i + 1) * 16 + k] for i in range(len(half) - 1) for k in range(16)] + [list(range(16))[::-1], list(range((len(half) - 1) * 16, len(half) * 16))]
    body = (verts, faces)
    fin = lambda outline, at, thick: placed(slab(outline, thick), at)
    tail = fin([(0.10, -0.10), (-0.30, -0.42), (-0.62, -0.62), (-0.70, -0.44), (-0.52, 0.0), (-0.70, 0.52), (-0.62, 0.70), (-0.30, 0.48), (0.10, 0.10)], (-0.900, 0, 3.240), 0.220)
    back = fin([(0.55, 0.0), (0.30, 0.30), (-0.10, 0.44), (-0.46, 0.40), (-0.30, 0.0)], (0.150, 0, 3.820), 0.170)
    _clipped(p, dice, [body, tail, back], 0.205, 0.122, clear=[((1.300, 0, 3.215), 0.210)])
    skin = lambda x, z, s: s * 0.62 * sqrt(max(_reach(half, x) ** 2 - (z - 3.240) ** 2, 0.0))
    for s in (1, -1):
        at = Vector((0.780, skin(0.780, 3.360, s) + s * 0.060, 3.360))
        p.add(placed(orb((0.155, 0.050, 0.155), (0, 0, 0), 16, 8), at, (0, 0, -s * 0.30)), "white", "matte", lift=0.10)
        p.add(placed(orb((0.072, 0.034, 0.078), (0, 0, 0), 12, 7), at + Vector((0.030, s * 0.036, 0.010)), (0, 0, -s * 0.30)), "black", "matte", lift=-0.10)
        p.add(orb(0.018, tuple(at + Vector((0.050, s * 0.070, 0.040))), 7, 5), "white", "matte", lift=0.30)
        side = [(0.34, -0.10), (0.05, -0.30), (-0.16, -0.26), (-0.08, -0.02)]  # yan yüzgeç
        _clipped(p, dice, [placed(slab(side, 0.090), (0.140, skin(0.10, 3.10, s) + s * 0.030, 3.180), (s * 0.34, 0, 0))], 0.140, 0.100)
        for x0 in (0.42, 0.16, -0.10):  # solungaç ve pullar: açık renk çiçekli yaylar
            for k in range(4):
                z = 3.240 + 0.30 * _reach(half, x0) * (k - 1.5) * 0.9
                x = x0 - 0.16 * (1 - ((k - 1.5) / 1.5) ** 2)
                _flower(p, Vector((x, skin(x, z, s) + s * 0.090, z)), Vector((0, s, 0.15)).normalized(), 0.078, "white" if x0 != 0.42 else "orange", "yellow")
    lip = [(1.260, 0.118 * cos(a), 3.215 + 0.108 * sin(a)) for a in (2 * pi * k / 14 for k in range(14))]
    p.add(tube(lip, 0.050, 8, closed=True), "pink", "matte", lift=0.06)  # şaşkın ağız
    return finish([p], (2.960, 4.320, 1.220), reach=0.45)


def _reach(half, x):
    """Gövdenin o boydaki yarıçapı."""
    for (a, r), (b, q) in zip(half, half[1:]):
        if a <= x <= b:
            return r + (q - r) * (x - a) / (b - a)
    return 0.0


# --- 2: Kaz Malikânesi ---
def tree_goose():
    """Kaz biçiminde budanmış, boynunda kurdele."""
    p, dice = Piece("tree_goose", smooth=50), random.Random(4)
    _trunk(p, [(0, 0, -0.017), (0.02, 0, 0.35), (0.04, 0.02, 1.25), (-0.02, 0, 2.10), (-0.05, 0, 2.80)], [0.215, 0.170, 0.155, 0.145, 0.120])
    _branches(p, [([(0.0, 0, 1.75), (0.20, 0.03, 2.10), (0.42, 0.05, 2.55)], 0.070), ([(0.0, 0, 1.85), (-0.24, -0.03, 2.20), (-0.62, -0.05, 2.60)], 0.070)])
    body = orb((1.060, 0.680, 0.580), (-0.240, 0, 2.900), 20, 12)
    tail = placed(turned([(0.420, 0), (0.340, 0.240), (0.200, 0.560), (0.070, 0.800), (0, 0.840)], 12, squash=(0.62, 1)), (-0.900, 0, 2.980), (0, -0.98, 0))
    path = curve([(0.300, 0, 2.980), (0.760, 0, 3.300), (0.800, 0, 3.680), (0.800, 0, 4.020)], 4)
    neck = tube(path, [0.400 - 0.200 * min(k / 7, 1) for k in range(len(path))], 14)
    head = orb((0.320, 0.250, 0.250), (0.900, 0, 4.120), 16, 10)
    wings = [placed(orb((0.700, 0.170, 0.360), (0, 0, 0), 16, 9), (-0.300, s * 0.600, 2.980), (s * 0.14, 0.14, 0)) for s in (1, -1)]
    _clipped(p, dice, [body, tail, neck, head] + wings, 0.225, 0.126)
    bill = turned([(0.120, 0), (0.118, 0.100), (0.092, 0.260), (0.066, 0.360), (0, 0.400)], 14, squash=(0.56, 1))
    p.add(placed(bill, (1.150, 0, 4.090), (0, HALF + 0.10, 0)), "orange", "matte", lift=0.05)
    for s in (1, -1):
        p.add(tube([(1.190, s * 0.108, 4.070), (1.360, s * 0.100, 4.056), (1.500, s * 0.072, 4.040)], [0.006, 0.011, 0.005], 5), "red_dark", "matte", lift=0.0)
        p.add(orb((0.030, 0.014, 0.042), (1.020, s * 0.262, 4.190), 10, 6), "black", "matte", lift=-0.20)
        p.add(orb((0.009, 0.005, 0.012), (1.030, s * 0.276, 4.206), 6, 4), "white", "matte", lift=0.30)
    # Kurdele: kuşak, düğüm, iki halka, iki uç
    p.add(band_(0.270, 0.070, (0.806, 0, 3.560)), "blue", "matte", lift=0.0)
    for s in (1, -1):
        loop = [(0.806 + 0.270, 0, 3.560), (1.150, s * 0.120, 3.650), (1.160, s * 0.300, 3.640), (1.140, s * 0.290, 3.520), (1.110, s * 0.110, 3.530)]
        p.add(wire(loop, 0.036, 8, 4, closed=True), "blue", "matte", lift=0.06)
        p.add(wire([(1.100, s * 0.020, 3.540), (1.130, s * 0.090, 3.420), (1.120, s * 0.170, 3.290)], [0.030, 0.050, 0.040], 8, 4), "blue", "matte", lift=0.0)
    p.add(orb((0.060, 0.075, 0.066), (1.115, 0, 3.575), 10, 7), "blue", "matte", lift=0.14)
    return finish([p], (3.200, 4.390, 1.620), reach=0.45)


def band_(r, half, at, sides=18):
    """Boynu saran yassı kuşak."""
    return turned([(r - 0.03, -half), (r, -half * 0.9), (r + 0.012, 0), (r, half * 0.9), (r - 0.03, half)], sides, at)


def tree_apple():
    """Elma ağacı: dalları meyve dolu, dibine birkaç elma düşmüş."""
    p, dice = Piece("tree_apple", smooth=50), random.Random(23)
    _trunk(p, [(0, 0, -0.017), (-0.02, 0, 0.35), (0.05, 0.02, 1.20), (-0.03, 0, 2.05), (-0.02, 0, 2.90)], [0.235, 0.190, 0.165, 0.145, 0.100])
    _branches(p, [([(0.02, 0, 1.45), (0.26, -0.05, 1.95), (0.68, -0.12, 2.45), (0.92, -0.16, 2.80)], 0.085), ([(0.01, 0, 1.65), (-0.26, 0.08, 2.10), (-0.64, 0.20, 2.50), (-0.90, 0.24, 2.90)], 0.085), ([(0.0, 0.02, 1.90), (0.02, 0.30, 2.30), (0.10, 0.64, 2.75)], 0.062), ([(0.0, -0.02, 2.00), (-0.06, -0.30, 2.40), (-0.08, -0.68, 2.80)], 0.062)])
    blobs = [((-x, -y, z), r) for (x, y, z), r in CROWN]
    _bush(p, dice, blobs, 0.290, 0.196, thin=True)
    every = [(Vector(c), Vector(r)) for c, r in blobs]
    hung = []
    while len(hung) < 30:
        c, r = dice.choice(every)
        z, a = dice.uniform(-0.85, 0.72), dice.uniform(0, 2 * pi)
        unit = Vector((cos(a) * sqrt(1 - z * z), sin(a) * sqrt(1 - z * z), z))
        at = c + Vector((unit.x * r.x, unit.y * r.y, unit.z * r.z)) * 1.02
        if at.z < 2.42 or any((at - q).length < 0.34 for q in hung) or any(sum(((at - o)[k] / s[k]) ** 2 for k in range(3)) < 0.98 for o, s in every if o != c):
            continue
        hung.append(at)
        _apple(p, at, 0.078, dice)
    for a, d in ((0.5, 0.34), (2.3, 0.37), (4.4, 0.33)):
        _apple(p, Vector((cos(a) * d, sin(a) * d, 0.050)), 0.066, dice)
    return finish([p], (3.240, 4.400, 2.860), reach=0.45)


def _apple(p, at, r, dice):
    body = turned([(0, 0.20 * r), (0.34 * r, -0.02 * r), (0.72 * r, 0.16 * r), (1.00 * r, 0.80 * r), (0.96 * r, 1.30 * r), (0.62 * r, 1.78 * r), (0.26 * r, 1.76 * r), (0, 1.56 * r)], 12)
    tilt = (dice.uniform(-0.3, 0.3), dice.uniform(-0.3, 0.3), dice.uniform(0, 6))
    p.add(placed(body, at - Vector((0, 0, r)), tilt), dice.choice(("red", "red", "ruby")), "glaze", lift=0.04)
    p.add(placed(tube([(0, 0, 1.50 * r), (0.10 * r, 0, 1.90 * r), (0.26 * r, 0, 2.20 * r)], [0.07 * r, 0.06 * r, 0.09 * r], 5), at - Vector((0, 0, r)), tilt), "wood_dark", "matte", lift=0.10)


# --- 3: Saat Kulesi ---
def tree_hourglass():
    """Kum saati biçiminde budanmış: üstü ve altı pirinç dişli, kumu sarı çiçek; altından cep saatleri sarkar."""
    p, dice = Piece("tree_hourglass", smooth=50), random.Random(6)
    _trunk(p, [(0, 0, -0.017), (0.02, 0, 0.35), (-0.04, 0.02, 1.25), (0.03, 0, 2.00), (0, 0, 2.60)], [0.225, 0.180, 0.158, 0.140, 0.130])
    _branches(p, [([(0.0, 0, 1.55), (cos(a) * 0.24, sin(a) * 0.24, 1.95), (cos(a) * 0.66, sin(a) * 0.66, 2.36)], 0.062) for a in (0.4, 1.95, 3.5, 5.1)])
    bulb = turned([(0, 2.460), (0.400, 2.460), (0.650, 2.580), (0.720, 2.780), (0.600, 2.990), (0.330, 3.160), (0.110, 3.300), (0.085, 3.380), (0.110, 3.460), (0.330, 3.600), (0.600, 3.770), (0.720, 3.980), (0.650, 4.180), (0.400, 4.290), (0, 4.290)], 22)
    _clipped(p, dice, [bulb], lambda at: 0.085 + 0.120 * min(abs(at.z - 3.380) / 0.45, 1.0), 0.108)
    teeth = 14
    for z, turn in ((2.420, 0.0), (4.310, 0.5)):  # dişli tablalar
        outline = []
        for k in range(teeth):
            for da, r in ((-0.30, 0.880), (-0.20, 1.000), (0.20, 1.000), (0.30, 0.880)):
                angle = 2 * pi * (k + da + turn) / teeth
                outline.append((cos(angle) * r, sin(angle) * r))
        p.add(placed(slab(outline, 0.070), (0, 0, z), (HALF, 0, 0)), "copper", "gilt", lift=0.0)
        p.add(ring(0.800, 0.040, (0, 0, z), 28, tube_sides=6), "gold", "gilt", lift=0.05)
    for k in range(4):  # direkler
        angle = 2 * pi * (k + 0.5) / 4
        spindle = turned([(0.026, 2.440), (0.044, 2.500), (0.026, 2.570), (0.030, 3.200), (0.052, 3.300), (0.036, 3.335), (0.060, 3.380), (0.036, 3.425), (0.052, 3.460), (0.030, 3.560), (0.026, 4.190), (0.044, 4.250), (0.026, 4.290)], 10)
        p.add(placed(spindle, (cos(angle) * 0.810, sin(angle) * 0.810, 0)), "wood_dark", "matte", lift=0.05)
    p.add(turned([(0.120, 4.340), (0.130, 4.360), (0.050, 4.385), (0.040, 4.405), (0, 4.418)], 14), "gold", "gilt", lift=0.05)
    for k in range(40):  # akan kum: belinde incecik, altta yığın
        z = 3.440 - 0.030 * k if k < 8 else 3.190 - 0.300 * ((k - 7.5) / 32.5) ** 0.7
        angle = 2.4 * k
        r = 0.135 if k < 8 else 0.245 + (3.160 - z) * 1.60
        _flower(p, Vector((cos(angle) * r, sin(angle) * r, z)), Vector((cos(angle), sin(angle), 0.2 if k < 8 else 1.3)).normalized(), 0.055 if k < 8 else 0.095, "yellow", "orange")
    for angle, r in ((0.9, 0.840), (3.0, 0.840), (5.0, 0.840)):
        _watch(p, cos(angle) * r, sin(angle) * r, 2.380, angle)
    return finish([p], (2.160, 4.418, 2.160), reach=0.45)


def _watch(p, x, y, top, a):
    """Zincirinden sarkan, iki yüzü de görünen cep saati."""
    z = top - 0.245
    p.add(tube([(x, y, top), (x, y, top - 0.110)], 0.008, 5), "gold", "gilt")
    p.add(placed(turned([(0, -0.022), (0.100, -0.022), (0.116, 0), (0.100, 0.022), (0, 0.022)], 18), (x, y, z), (HALF, 0, a)), "gold", "gilt", lift=0.04)
    p.add(ring(0.030, 0.008, (x, y, z + 0.130), 12, (HALF, 0, a), 5), "gold", "gilt")
    for s in (1, -1):
        p.add(placed(turned([(0.088, 0), (0, 0.001)], 18), (x + sin(a) * 0.0235 * s, y - cos(a) * 0.0235 * s, z), (HALF * s, 0, a)), "cream", "matte", tones=lambda v, t, way: 0.82)
        for turn, long in ((0.5, 0.050), (2.4, 0.070)):
            p.add(placed(placed(box((0.010, 0.004, long), (0, 0, long / 2), 0), rot=(0, turn, 0)), (x + sin(a) * 0.027 * s, y - cos(a) * 0.027 * s, z), (0, 0, a)), "black", "matte")


def tree_clock():
    """Çalar saat biçiminde budanmış: iki yüzünde çiçekli kadran, tepesinde iki zil. Gece yarısına beş var."""
    p, dice = Piece("tree_clock", smooth=50), random.Random(15)
    _trunk(p, [(0, 0, -0.017), (-0.02, 0, 0.35), (0.04, 0.02, 1.25), (-0.02, 0, 2.00), (0, 0, 2.60)], [0.225, 0.180, 0.158, 0.142, 0.130])
    _branches(p, [([(0.0, 0, 1.60), (s * 0.24, 0.02 * s, 2.00), (s * 0.58, 0.03 * s, 2.52)], 0.072) for s in (1, -1)])
    z0, r, half = 3.270, 0.900, 0.330
    case = placed(turned([(0, -half), (0.720, -half), (0.860, -0.240), (r, 0), (0.860, 0.240), (0.720, half), (0, half)], 26), (0, 0, z0), (HALF, 0, 0))
    bells = [Vector((sin(s * 0.62) * (r + 0.050), 0, z0 + cos(0.62) * (r + 0.050))) for s in (1, -1)]
    _clipped(p, dice, [case], 0.175, 0.108, clear=[((0, s * (half + 0.24), z0 - 0.02), 0.800) for s in (1, -1)] + [(at, 0.230) for at in bells])
    p.add(ring(0.965, 0.034, (0, 0, z0), 36, (HALF, 0, 0), 7), "copper", "gilt", lift=0.04)
    for turn in (1, -1):  # ön ve arka kadran
        seen = lambda x, y, z: Vector((x * turn, -(half + y) * turn, z0 + z))
        flat = (HALF * turn, 0, 0)
        p.add(placed(turned([(0.690, -0.02), (0.690, 0.028), (0.660, 0.034), (0, 0.034)], 30), seen(0, 0, 0), flat), "cream", "matte", tones=lambda v, t, way: 0.80)
        p.add(ring(0.690, 0.036, tuple(seen(0, 0.030, 0)), 32, (HALF, 0, 0), 7), "gold", "gilt", lift=0.05)
        for k in range(12):  # saatler çiçekten
            a, big = 2 * pi * k / 12, k % 3 == 0
            _flower(p, seen(sin(a) * 0.545, 0.036, cos(a) * 0.545), Vector((0, -turn, 0)), 0.100 if big else 0.058, "red" if big else "orange", "yellow")
        for a, long, wide in ((-0.262 * 0.17, 0.300, 0.046), (-0.524, 0.455, 0.034)):  # akrep ve yelkovan
            blade = [(-wide * 0.5, -0.060), (wide * 0.5, -0.060), (wide * 0.55, long * 0.55), (wide * 1.35, long * 0.70), (0, long), (-wide * 1.35, long * 0.70), (-wide * 0.55, long * 0.55)]
            spun = [(x * cos(a) + z * sin(a), z * cos(a) - x * sin(a)) for x, z in blade]
            p.add(slab([(x * turn, z) for x, z in spun][::turn], 0.016, tuple(seen(0, 0.060 if long < 0.4 else 0.082, 0))), "black", "matte", lift=-0.10)
        p.add(placed(turned([(0.046, 0), (0.046, 0.066), (0.030, 0.084), (0, 0.090)], 12), seen(0, 0.030, 0), flat), "gold", "gilt", lift=0.05)
    for at, s in zip(bells, (1, -1)):  # ziller
        lean = s * 0.62
        p.add(placed(turned([(0.034, -0.16), (0.034, 0.060), (0.240, 0.050), (0.262, 0.056), (0.256, 0.086), (0.220, 0.165), (0.140, 0.226), (0.040, 0.248), (0.040, 0.270), (0.026, 0.292), (0, 0.298)], 20), at, (0, lean, 0)), "gold", "gilt", lift=0.05)
    p.add(tube([(0, 0, z0 + r - 0.05), (0, 0, 4.300)], [0.020, 0.015], 7), "copper", "gilt")
    p.add(orb((0.110, 0.040, 0.040), (0, 0, 4.316), 10, 7), "copper", "gilt", lift=0.05)
    return finish([p], (2.060, 4.418, 0.940), reach=0.45)


# --- 4: Portreler Köşkü ---
def tree_gnarled():
    """Eğri büğrü, ucu kıvrık dallı yaşlı ağaç: yaprağı az, dallarından portreler sarkar, kovuğunda uyuyan yüz."""
    p, dice = Piece("tree_gnarled", smooth=50), random.Random(13)
    path = [(0, 0, -0.017), (0.06, 0.02, 0.45), (-0.07, -0.03, 1.10), (0.08, 0.03, 1.75), (-0.05, 0.0, 2.35), (0.10, 0.02, 2.95)]
    _trunk(p, path, [0.245, 0.200, 0.190, 0.175, 0.160, 0.110])
    limbs = []
    for a, start, out, top, turn in ((0.1, 1.95, 1.08, 3.35, 1), (1.3, 2.20, 0.84, 3.80, -1), (2.5, 1.85, 1.00, 3.20, 1), (3.5, 2.10, 1.06, 3.55, -1), (4.5, 2.35, 0.82, 4.00, 1), (5.5, 2.00, 0.94, 3.05, -1)):
        d, e = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
        elbow = d * out * 0.52 + e * 0.16 * turn + Vector((0, 0, start + (top - start) * 0.30))
        wrist = d * out * 0.80 - e * 0.10 * turn + Vector((0, 0, start + (top - start) * 0.78))
        tip = d * out + Vector((0, 0, top))
        # Uç içe doğru kıvrılır.
        curl = [tip + d * (0.17 * (cos(q) * r - 1) + 0.0) + Vector((0, 0, 0.17 * sin(q) * r)) for q, r in ((0.0, 1.0), (1.2, 0.95), (2.4, 0.85), (3.6, 0.70), (4.8, 0.50), (5.8, 0.32))]
        p.add(wire([Vector((0, 0, start)), elbow, wrist] + curl, [0.095, 0.070, 0.052, 0.040, 0.033, 0.027, 0.022, 0.017, 0.010], 8, 3), BARK, "matte", lift=0.04)
        twig = elbow.lerp(wrist, 0.5)
        p.add(wire([twig, twig + d * 0.16 - e * 0.24 * turn + Vector((0, 0, 0.16)), twig + d * 0.20 - e * 0.46 * turn + Vector((0, 0, 0.46))], [0.034, 0.022, 0.006], 6, 3), BARK, "matte", lift=0.04)
        limbs.append((elbow, wrist, tip, d, e))
    p.add(wire([(0.10, 0.02, 2.90), (0.20, 0.06, 3.40), (-0.02, -0.04, 3.85), (0.10, 0, 4.20), (0.02, 0, 4.36)], [0.110, 0.070, 0.050, 0.030, 0.008], 8, 3), BARK, "matte", lift=0.04)
    tufts = [(limbs[0][2], 0.30), (limbs[1][2], 0.34), (limbs[2][1], 0.27), (limbs[3][2], 0.32), (limbs[4][1], 0.33), (limbs[5][2], 0.27), (Vector((0.06, 0, 4.02)), 0.34)]
    _bush(p, dice, [(tuple(at + Vector((0, 0, 0.03))), (r * 1.25, r * 1.15, r)) for at, r in tufts], 0.225, 0.150, thin=True)
    for k, art, size in ((0, "portrait", (0.190, 0.265)), (2, "cat", (0.190, 0.190)), (3, "landscape", (0.235, 0.155)), (5, "peacock", (0.200, 0.172))):
        elbow, wrist, tip, d, e = limbs[k]
        hook = elbow.lerp(wrist, 0.45) if k != 3 else elbow.lerp(wrist, 0.30)
        _picture(p, hook, max(hook.z - 0.16 - size[1] - 0.05, 2.30 + size[1]), art, size, dice.uniform(0, pi))
    _hollow(p, (0.010, -0.165, 1.42))
    return finish([p], (2.980, 4.400, 2.560), reach=0.45)


def _picture(p, hook, z, art, size, turn):
    """Dala iple asılmış, arkası tahta, çerçevesi yaldızlı resim."""
    w, h = size
    at = Vector((hook.x, hook.y, z))
    here = lambda q: at + Vector((q[0] * cos(turn) - q[1] * sin(turn), q[0] * sin(turn) + q[1] * cos(turn), q[2]))
    frame = [here((sx * (w + 0.022), 0, sz * (h + 0.022))) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for a, b in zip(frame, frame[1:] + frame[:1]):
        p.add(tube([a, b], 0.030, 7), "gold", "gilt", lift=0.04)
    for q in frame:
        p.add(orb(0.042, tuple(q), 8, 6), "gold", "gilt", lift=0.10)
    corners = ((-w, -h), (w, -h), (w, h), (-w, h))
    sheets = [here((x, -0.010 * s, z_)) for s in (1, -1) for x, z_ in corners], [[0, 1, 2, 3], [7, 6, 5, 4]]
    across = lambda v: (v - at).x * cos(turn) + (v - at).y * sin(turn)
    p.draw(sheets, art, lambda v, f: ((across(v) * (1 if f[0] < 4 else -1) / w * 0.96 + 1) / 2, ((v.z - z) / h * 0.96 + 1) / 2))
    for s in (1, -1):
        p.add(tube([here((s * w * 0.7, 0, h + 0.030)), Vector((hook.x, hook.y, hook.z))], 0.008, 5), "leather", "matte", lift=0.10)


# --- 5: Opera Şatosu ---
def tree_blossom():
    """Pembe çiçeğe durmuş kiraz: bulut bulut taç, aralarında açık renk çiçekler, dallarda küçük fenerler."""
    p, dice = Piece("tree_blossom", smooth=50), random.Random(31)
    _trunk(p, [(0, 0, -0.017), (0.03, 0, 0.35), (-0.08, 0.03, 1.10), (0.06, 0, 1.90), (0.02, 0, 2.60)], [0.225, 0.180, 0.155, 0.140, 0.100])
    _branches(p, [([(0.0, 0, 1.45), (0.30, 0.08, 1.95), (0.72, 0.14, 2.40), (1.02, 0.18, 2.78)], 0.085), ([(-0.02, 0, 1.55), (-0.32, -0.06, 2.00), (-0.74, -0.16, 2.48), (-1.00, -0.22, 2.84)], 0.085), ([(0.02, -0.02, 1.80), (0.08, -0.30, 2.20), (0.16, -0.66, 2.66)], 0.065), ([(0.02, 0.02, 1.90), (-0.06, 0.34, 2.30), (-0.14, 0.72, 2.76)], 0.065), ([(0.03, 0, 2.3), (0.06, 0.02, 2.9), (0.02, 0, 3.5)], 0.075)])
    blobs = [((0.04, 0.02, 3.72), (0.78, 0.74, 0.62)), ((1.00, 0.20, 3.00), (0.60, 0.60, 0.48)), ((-1.02, -0.20, 3.08), (0.58, 0.58, 0.48)), ((0.22, -0.78, 2.94), (0.60, 0.56, 0.46)), ((-0.20, 0.80, 3.02), (0.60, 0.56, 0.48)),
             ((0.62, -0.28, 3.44), (0.58, 0.54, 0.46)), ((-0.58, 0.28, 3.50), (0.58, 0.54, 0.46)), ((-0.62, -0.62, 3.16), (0.48, 0.46, 0.40)), ((0.64, 0.66, 3.12), (0.48, 0.46, 0.40))]
    _bush(p, dice, blobs, 0.215, 0.184, thin=True)
    every = [(Vector(c), Vector(r)) for c, r in blobs]
    for c, r in every:
        for k in range(13):
            z, a = 1 - 1.75 * (k + 0.5) / 13, 2.39996 * k + dice.uniform(-0.3, 0.3)
            unit = Vector((cos(a) * sqrt(1 - z * z), sin(a) * sqrt(1 - z * z), z))
            at = c + Vector((unit.x * r.x, unit.y * r.y, unit.z * r.z)) * 1.05
            if any(sum(((at - o)[k] / q[k]) ** 2 for k in range(3)) < 1.0 for o, q in every if o != c):
                continue
            _flower(p, at, Vector((unit.x / r.x, unit.y / r.y, unit.z / r.z)).normalized(), dice.uniform(0.115, 0.155), dice.choice(("white", "pink", "cream")), "yellow")
    for a, r, z in ((0.5, 0.80, 2.48), (2.7, 0.86, 2.50), (4.4, 0.72, 2.46)):  # kâğıt fenerler
        x, y = cos(a) * r, sin(a) * r
        p.add(tube([(x, y, z + 0.34), (x, y, z + 0.10)], 0.006, 4), "red_dark", "matte")
        p.add(turned([(0.050, -0.110), (0.098, -0.070), (0.118, 0), (0.098, 0.070), (0.050, 0.110)], 12, (x, y, z)), "flame", "flame", tones=lambda v, t, way: 0.34)
        for h in (-0.112, 0.112):
            p.add(turned([(0, -0.012), (0.054, -0.012), (0.054, 0.012), (0, 0.012)], 12, (x, y, z + h)), "red_dark", "matte", lift=0.10)
    return finish([p], (3.240, 4.400, 2.860), reach=0.45)


# --- 6: Korsan Kalesi ---
def tree_palm():
    """Boğumlu gövdeli, sarkık yapraklı, hindistan cevizli palmiye."""
    p, dice = Piece("tree_palm", smooth=50), random.Random(17)
    spine = curve([(0, 0, -0.017), (0.03, 0, 0.50), (-0.05, 0, 1.40), (-0.02, 0, 2.30), (0.10, 0, 3.10), (0.30, 0, 3.66)], 5)
    path, radii = [], []
    for k, (a, b) in enumerate(zip(spine, spine[1:])):  # her boğum yukarı doğru genişler
        t = k / (len(spine) - 1)
        r = 0.172 - 0.066 * t + 0.20 * max(0.12 - t, 0) / 0.12
        path += [a, a.lerp(b, 0.92)]
        radii += [r * 0.92, r * 1.12]
    path.append(spine[-1])
    radii.append(0.10)
    p.add(tube(path, radii, 14), "kk_wood_light", "matte", lift=-0.06)
    heart = spine[-1]
    for layer, (count, long, rise, drop) in enumerate(((7, 1.34, 0.34, 1.30), (7, 1.26, 0.66, 0.86), (4, 0.74, 0.72, 0.26))):
        for k in range(count):
            a = 2 * pi * (k + 0.5 * layer) / count + dice.uniform(-0.10, 0.10)
            d, e = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
            reach = min(long, (1.60 - heart.x * cos(a)))
            rib = [heart + d * (reach * sin(1.45 * i / 8) / sin(1.45)) + Vector((0, 0, 0.06 + rise * sin(pi * min(i / 8 * 1.15, 1.0)) - drop * (i / 8) ** 2.4)) for i in range(9)]
            p.add(tube(rib, [0.028 - 0.021 * i / 8 for i in range(9)], 5), LEAF, "matte", lift=0.16)
            for i in range(1, 19):
                t = i / 19
                j = min(int(t * 8), 7)
                at = rib[j].lerp(rib[j + 1], t * 8 - j)
                along = (rib[j + 1] - rib[j]).normalized()
                wide = 0.36 * sin(pi * min(0.22 + t * 0.74, 1.0)) ** 0.6 * (1.0 if layer < 2 else 0.7)
                for s in (1, -1):
                    tip = at + (e * s * 0.84 + along * 0.56).normalized() * wide + Vector((0, 0, -wide * (0.26 + 0.34 * t)))
                    half = along * 0.050
                    mid = at.lerp(tip, 0.50) + Vector((0, 0, 0.022))
                    way = (Vector((0, 0, 1)) + d * 0.2 + e * s * 0.35).normalized()
                    top = [at - half * 0.5, at + half * 0.5, mid + half, tip, mid - half]
                    face = [0, 1, 2, 3, 4] if s < 0 else [4, 3, 2, 1, 0]
                    low = [q - Vector((0, 0, 0.006)) for q in top]
                    p.add((top + low, [face, [5 + q for q in face[::-1]]], [way] * 5 + [-way] * 5), LEAF, "matte", lift=dice.uniform(-0.06, 0.10))
    for k in range(6):  # hindistan cevizleri
        a = 2 * pi * k / 6 + 0.3
        p.add(orb((0.100, 0.100, 0.115), (heart.x + cos(a) * 0.150, heart.y + sin(a) * 0.150, heart.z - 0.075 - 0.05 * (k % 2)), 12, 8), "wood_dark", "matte", lift=0.14)
    p.add(orb((0.140, 0.140, 0.190), (heart.x, heart.y, heart.z + 0.02), 12, 8), "kk_wood_light", "matte", lift=-0.06)
    _rope(p, 1.020, 1.180, 0.166, 0.024)
    return finish([p], None, reach=0.45)


# --- 7: Buz Şatosu ---
def tree_fir():
    """Dalları kar yüklü çam; eteklerinden buz sarkar."""
    p, dice = Piece("tree_fir", smooth=50), random.Random(19)
    _trunk(p, [(0, 0, -0.017), (0.01, 0, 0.35), (-0.02, 0.01, 1.25), (0.01, 0, 2.10), (0, 0, 3.90)], [0.215, 0.175, 0.155, 0.135, 0.050])
    tiers = ((2.700, 1.400, 13), (3.080, 1.130, 12), (3.440, 0.870, 11), (3.780, 0.620, 9), (4.080, 0.380, 7))
    for level, (z, r, count) in enumerate(tiers):
        sag = 0.36 if level else 0.27   # alt kat az sarkar: altında zıplayanın yüzüne değmez
        for k in range(count):
            a = 2 * pi * (k + 0.5 * (level % 2)) / count + dice.uniform(-0.06, 0.06)
            long = r * dice.uniform(0.92, 1.03)
            d, e = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
            spot = lambda t, side=0.0, up=0.0: d * (0.05 + long * t) + e * side + Vector((0, 0, z + 0.20 * r * (1 - t) - sag * r * t ** 1.8 + 0.03 * t ** 6 + up))
            wide = 2 * pi * long / count * 0.58
            # Dal: ortası sırtlı, kenarı iğne iğne
            n = 9
            spine, left, right, under = [], [], [], []
            for i in range(n + 1):
                t = i / n
                w = wide * sin(pi * min(0.12 + 0.86 * t, 1.0)) ** 0.75 * (1.14 if i % 2 else 0.76)
                spine.append(spot(t, 0, 0.055 * (1 - t)))
                left.append(spot(t + (0.05 if i % 2 else 0), w, -0.045 - 0.35 * w))
                right.append(spot(t + (0.05 if i % 2 else 0), -w, -0.045 - 0.35 * w))
            m = n + 1
            verts = spine + left + right
            faces = []
            for i in range(n):
                faces += [[i, i + 1, m + i + 1, m + i], [i + 1, i, 2 * m + i, 2 * m + i + 1]]
                faces += [[m + i, m + i + 1, 2 * m + i + 1, 2 * m + i]]
            p.add((verts, faces), LEAF, "matte", lift=dice.uniform(-0.08, 0.08))
            # Sırtındaki kar
            snow = []
            for i in range(7):
                t = 0.10 + 0.78 * i / 6
                w = wide * 0.62 * sin(pi * min(0.16 + 0.80 * i / 6, 1.0)) ** 0.7
                snow.append((t, w))
            rows, skin = [], []
            for t, w in snow:
                for u, up in ((-1.0, -0.30 * w - 0.028), (-0.62, 0.030), (0.0, 0.088), (0.62, 0.030), (1.0, -0.30 * w - 0.028)):
                    rows.append(spot(t, w * u, up + 0.045 * (1 - t) + dice.uniform(-0.008, 0.008)))
            for i in range(6):
                skin += [[i * 5 + j, i * 5 + j + 1, (i + 1) * 5 + j + 1, (i + 1) * 5 + j] for j in range(4)]
            skin += [[4, 3, 2, 1, 0], [30, 31, 32, 33, 34]]
            p.add((rows, skin), "white", "matte", lift=0.02)
            if level < 3 and dice.random() < 0.55:  # buz saçağı
                at, tall = spot(0.93, 0, -0.030), dice.uniform(0.10, 0.20)
                p.add(placed(turned([(0, -tall), (0.008, -tall * 0.7), (0.017, -tall * 0.3), (0.022, 0), (0, 0.010)], 7), at), "diamond", "glaze", lift=0.0)
    p.add(turned([(0.150, 4.120), (0.120, 4.200), (0.070, 4.310), (0.030, 4.390), (0, 4.418)], 10), "white", "matte", lift=0.04)
    for a, r in ((0.8, 0.30), (3.0, 0.32), (4.9, 0.30)):  # dibine yığılan kar
        p.add(orb((0.150, 0.130, 0.055), (cos(a) * r, sin(a) * r, 0.010), 10, 6), "white", "matte", lift=0.02)
    return finish([p], (2.860, 4.418, 2.860), reach=0.40)


# --- 8: Oyuncak Şatosu ---
def _candy(p, at, r, thick, turn, colors, arms=3, twist=1.9, rings=14):
    """İki yüzü de burgulu, tombul lolipop şekeri. Köşe sıraları burguyla döner ki renklerin sınırı pürüzsüz olsun."""
    sides = len(colors) * arms * 2
    verts, faces, paint = [], [], []
    for i in range(1, rings):
        phi = pi * i / rings
        wide = sin(phi) ** 0.8
        for j in range(sides):
            a = 2 * pi * j / sides + twist * wide
            verts.append(Vector((cos(a) * wide * r, -cos(phi) * thick, sin(a) * wide * r)))
    tips = [len(verts), len(verts) + 1]
    verts += [Vector((0, -thick, 0)), Vector((0, thick, 0))]
    shade = lambda j: colors[j // 2 % len(colors)]
    for i in range(rings - 2):
        for j in range(sides):
            faces.append([i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j])
            paint.append(shade(j))
    for j in range(sides):
        faces += [[tips[0], (j + 1) % sides, j], [tips[1], (rings - 2) * sides + j, (rings - 2) * sides + (j + 1) % sides]]
        paint += [shade(j), shade(j)]
    p.add(placed((verts, [f[::-1] for f in faces]), at, (0, 0, turn)), paint, "glaze", lift=0.06)


def _cane(p, path, radii, colors, sides=12, pitch=0.62, steps=5):
    """Çizgileri dolanan şeker çubuk; köşe sıraları çizgiyle döner. pitch: bir tam dönüşün boyu, m."""
    line = curve(path, steps)
    n = len(line)
    verts, faces, paint, ways = [], [], [], []
    side, done = Vector((0, 1, 0)), 0.0
    for k, q in enumerate(line):
        along = (line[min(k + 1, n - 1)] - line[max(k - 1, 0)]).normalized()
        side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        t = k / (n - 1) * (len(radii) - 1)
        i = min(int(t), len(radii) - 2)
        r = radii[i] + (radii[i + 1] - radii[i]) * (t - i)
        for j in range(sides):
            a = 2 * pi * (j / sides + done / pitch)
            way = side * cos(a) + other * sin(a)
            verts.append(q + way * r)
            ways.append(way)
        done += (line[min(k + 1, n - 1)] - q).length
    for k in range(n - 1):
        for j in range(sides):
            faces.append([k * sides + j, k * sides + (j + 1) % sides, (k + 1) * sides + (j + 1) % sides, (k + 1) * sides + j])
            paint.append(colors[j * len(colors) // sides])
    p.add((verts, faces, ways), paint, "glaze", lift=0.06)


def tree_candy():
    """Lolipop ağacı: çizgili şeker gövde, üç burgulu şeker, dibinde oyuncak ayak."""
    p, dice = Piece("tree_candy", smooth=50), random.Random(8)
    stripes = ("white", "red", "white", "red")
    _cane(p, [(0, 0, 0.060), (0, 0, 0.70), (0.01, 0, 1.40), (-0.01, 0, 2.10), (0, 0, 2.70)], [0.180, 0.170, 0.160, 0.150, 0.120], stripes, 16, 0.90, 9)
    _cane(p, [(0.02, 0, 1.60), (0.34, 0.03, 1.95), (0.72, 0.06, 2.22), (0.98, 0.08, 2.62)], [0.085, 0.078, 0.070, 0.060], ("white", "teal"), 10, 0.42, 7)
    _cane(p, [(-0.02, 0, 1.75), (-0.34, -0.03, 2.10), (-0.76, -0.08, 2.40), (-1.02, -0.10, 2.80)], [0.085, 0.078, 0.070, 0.060], ("white", "yellow"), 10, 0.42, 7)
    _candy(p, (0, 0, 3.480), 0.930, 0.300, 0.10, ("red", "white", "pink", "white"))
    _candy(p, (1.030, 0.085, 2.920), 0.560, 0.200, -0.55, ("teal", "white", "blue", "white"), 2)
    _candy(p, (-1.070, -0.110, 3.080), 0.540, 0.200, 0.75, ("yellow", "white", "orange", "white"), 2)
    for at, r, turn in (((0, 0, 2.560), 0.150, 0.10), ((0.995, 0.08, 2.400), 0.085, -0.55), ((-1.035, -0.10, 2.580), 0.085, 0.75)):  # kurdeleler
        for s in (1, -1):
            for f in (1, -1):
                here = lambda q: Vector(at) + Vector((q[0] * cos(turn) - q[1] * sin(turn), q[0] * sin(turn) + q[1] * cos(turn), q[2])) * (r / 0.15)
                p.add(wire([here((0, -0.155 * f, 0)), here((s * 0.110, -0.200 * f, 0.075)), here((s * 0.250, -0.190 * f, 0.070)), here((s * 0.240, -0.190 * f, -0.040)), here((s * 0.100, -0.195 * f, -0.030))], 0.030 * r / 0.15, 6, 3, closed=True), "green", "matte", lift=0.06)
        p.add(turned([(r * 0.96, -r * 0.30), (r * 1.10, -r * 0.26), (r * 1.14, 0), (r * 1.10, r * 0.26), (r * 0.96, r * 0.30)], 14, at), "green", "matte", lift=0.10)
    for k in range(9):  # dalların dibinde yapraklar
        a = 2 * pi * k / 9 + 0.2
        way = Vector((cos(a), sin(a), 0.55)).normalized()
        p.add(_frond(Vector((cos(a) * 0.13, sin(a) * 0.13, 1.90 + 0.05 * (k % 3))), way, Vector((cos(a) * 0.9, sin(a) * 0.9, -0.35)).normalized(), 0.30, 0.20), LEAF, "matte", lift=0.05)
    p.add(turned([(0, 0), (0.370, 0), (0.390, 0.030), (0.390, 0.100), (0.350, 0.130), (0.200, 0.150), (0.180, 0.200), (0, 0.200)], 20), "blue", "matte", lift=0.06)
    for k in range(8):
        a = 2 * pi * k / 8
        p.add(orb((0.034, 0.034, 0.026), (cos(a) * 0.300, sin(a) * 0.300, 0.138), 8, 5), "yellow", "glaze", lift=0.10)
    return finish([p], (3.000, 4.410, 1.020), reach=0.45)


def _balloon(p, at, r, color, knot, lean=(0, 0, 0)):
    """Düğümünden ipe bağlı parlak balon; `at` ortasıdır."""
    ball = [(0.012, -1.28), (0.110, -1.26), (0.050, -1.17), (0.075, -1.13), (0.300, -0.98), (0.620, -0.72), (0.880, -0.34), (1.000, 0.10), (0.930, 0.50), (0.700, 0.82), (0.360, 1.00), (0, 1.05)]
    p.add(placed(turned([(x * r, z * r) for x, z in ball], 18), at, lean), color, "glaze", lift=0.06)
    low = Vector(at) + Euler(lean).to_matrix() @ Vector((0, 0, -1.25 * r))
    p.add(wire([low, low.lerp(Vector(knot), 0.45) + Vector((0, 0, 0.05)), knot], [0.008, 0.008, 0.008], 4, 3), "cream", "matte", lift=0.05)


def tree_balloon():
    """Balon ağacı: gövdesi üst üste geçmiş oyuncak halkalar, tacı bir demet balon; tepedeki tavşan."""
    p = Piece("tree_balloon", smooth=50)
    p.add(tube([(0, 0, -0.017), (0, 0, 2.20)], [0.100, 0.070], 12), "wood_light", "matte", lift=0.05)
    p.add(turned([(0, 0), (0.370, 0), (0.390, 0.030), (0.390, 0.090), (0.350, 0.120), (0, 0.120)], 22), "wood_light", "matte", lift=0.0)
    z = 0.120
    for k, color in enumerate(("red", "orange", "yellow", "green", "teal", "blue", "purple", "pink", "red", "orange", "yellow")):
        r, tall = 0.320 - 0.0125 * k, 0.212 - 0.006 * k
        p.add(turned([(0.070, 0), (r - 0.060, 0.004), (r - 0.018, tall * 0.18), (r, tall * 0.50), (r - 0.018, tall * 0.82), (r - 0.060, tall - 0.004), (0.070, tall)], 20, (0, 0, z)), color, "glaze", lift=0.06)
        z += tall - 0.006
    p.add(orb((0.105, 0.105, 0.095), (0, 0, z + 0.070), 14, 9), "white", "glaze", lift=0.05)
    knot = Vector((0, 0, z + 0.150))
    for a, out, high, r, color in ((0.52, 0.86, 3.10, 0.370, "yellow"), (1.57, 0.84, 2.98, 0.355, "teal"), (2.62, 0.86, 3.08, 0.365, "pink"), (3.67, 0.86, 3.10, 0.370, "blue"), (4.71, 0.84, 2.98, 0.355, "orange"), (5.76, 0.86, 3.08, 0.360, "green"),
                                   (0.12, 0.74, 3.74, 0.350, "red"), (3.26, 0.74, 3.74, 0.350, "purple")):
        d = Vector((cos(a), sin(a), 0))
        lean = d.lerp(Vector((0, 0, 1)), 0.72).normalized().to_track_quat("Z", "Y").to_euler()
        _balloon(p, d * out + Vector((0, 0, high)), r, color, knot + d * 0.03, tuple(lean))
    _balloon(p, (0, 0, 3.720), 0.400, "white", knot)  # tavşan balon: iki yüzünden de bakar
    for s in (1, -1):
        p.add(placed(turned([(0.040, 0), (0.088, 0.060), (0.104, 0.170), (0.086, 0.300), (0.040, 0.385), (0, 0.400)], 12, squash=(1, 0.75)), (s * 0.150, 0, 4.000), (0, s * 0.18, 0)), "white", "glaze", lift=0.06)
        for turn in (1, -1):
            on = lambda x, z_, out: (x, -turn * (0.400 * sqrt(max(1 - (x / 0.400) ** 2 - ((z_ - 3.760) / 0.400) ** 2, 0)) + out), z_)
            p.add(placed(orb((0.042, 0.016, 0.055), (0, 0, 0), 10, 7), on(s * 0.140, 3.840, 0.004)), "black", "glaze", lift=-0.10)
            p.add(placed(orb((0.055, 0.012, 0.034), (0, 0, 0), 10, 6), on(s * 0.235, 3.745, 0.002)), "pink", "matte", lift=0.10)
    for turn in (1, -1):
        p.add(orb((0.040, 0.026, 0.030), (0, -turn * 0.404, 3.770), 10, 7), "pink", "glaze", lift=0.0)
    return finish([p], (2.250, 4.410, 2.420), reach=0.45)


# --- 9: Simyacı Şatosu ---
def _cap(p, at, r, tall, tilt, color, spot, dice, spots):
    """Mantar şapkası: kubbe, altında lameller, üstünde parlayan benekler."""
    sides = 34 if r > 0.8 else 24
    dome = [(0, tall), (r * 0.30, tall * 0.965), (r * 0.58, tall * 0.82), (r * 0.82, tall * 0.55), (r * 0.965, tall * 0.22), (r, 0.0), (r * 0.965, -tall * 0.09), (r * 0.86, -tall * 0.06)]
    lump = lambda a, rr, zz, k: (rr * (1 + 0.025 * sin(3 * a + 1.0) + 0.015 * sin(5 * a)), zz)
    p.add(placed(turned(dome, sides, wave=lump), at, tilt), color, "matte", lift=0.06)
    p.add(placed(turned([(r * 0.87, -tall * 0.055), (r * 0.50, tall * 0.02), (r * 0.16, -tall * 0.10), (0, -tall * 0.10)], sides), at, tilt), "cream", "matte", lift=-0.22)
    gills = []
    count = 30 if r > 0.8 else 18
    for k in range(count):
        a = 2 * pi * k / count
        d, e = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0)) * 0.010
        q = [d * r * 0.16 + Vector((0, 0, -tall * 0.10)), d * r * 0.50 + Vector((0, 0, -tall * 0.13)), d * r * 0.86 + Vector((0, 0, -tall * 0.075)), d * r * 0.50 + Vector((0, 0, tall * 0.04))]
        gills.append(([v + e for v in q] + [v - e for v in q], [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2]]))
    p.add(placed(joined(gills), at, tilt), "cream", "matte", lift=-0.06)
    for k in range(spots):
        t = (k + 0.5) / spots
        a, lean = 2.39996 * k + 0.4, 0.16 + 1.02 * t ** 0.6
        size = r * dice.uniform(0.085, 0.165)
        way = Vector((cos(a) * sin(lean) / r, sin(a) * sin(lean) / r, cos(lean) / tall)).normalized()
        here = Vector((cos(a) * sin(lean) * r * 0.985, sin(a) * sin(lean) * r * 0.985, cos(lean) * tall * 0.985))
        disc = placed(turned([(size, -0.01), (size * 0.92, size * 0.16), (size * 0.55, size * 0.27), (0, size * 0.30)], 12), here, way.to_track_quat("Z", "Y").to_euler())
        p.add(placed(disc, at, tilt), spot[k % len(spot)], "jewel", lift=0.10)


def tree_shroom():
    """Dev mantar ağacı: üç şapka, parlayan benekler, sapında tırtıl."""
    p, dice = Piece("tree_shroom", smooth=50), random.Random(21)
    stalk = curve([(0, 0, -0.017), (0.02, 0, 0.45), (-0.04, 0.01, 1.30), (0.03, 0, 2.20), (0.0, 0, 3.15)], 5)
    p.add(tube(stalk, [0.235 * (1 + 0.70 * max(1 - q.z / 0.60, 0) ** 2) * (1 - 0.14 * q.z / 3.2) for q in stalk], 18), "cream", "matte", lift=-0.12)
    p.add(turned([(0.200, 2.640), (0.430, 2.520), (0.460, 2.480), (0.400, 2.490), (0.190, 2.580)], 20, wave=lambda a, r, z, k: (r, z + 0.035 * sin(6 * a) * (k in (1, 2, 3)))), "cream", "matte", lift=0.10)  # etek
    p.add(wire([(0.02, 0.02, 1.70), (0.40, 0.10, 1.95), (0.76, 0.18, 2.20), (0.90, 0.22, 2.62)], [0.100, 0.088, 0.078, 0.070], 12, 4), "cream", "matte", lift=0.0)
    p.add(wire([(-0.02, -0.02, 1.95), (-0.34, -0.14, 2.14), (-0.66, -0.26, 2.32), (-0.76, -0.30, 2.60)], [0.082, 0.072, 0.064, 0.058], 12, 4), "cream", "matte", lift=0.0)
    _cap(p, (0, 0, 3.080), 1.340, 1.280, (0.03, -0.05, 0), "purple", ("emerald", "emerald", "yellow"), dice, 26)
    _cap(p, (0.920, 0.220, 2.600), 0.560, 0.430, (0.05, 0.16, 0), "teal", ("yellow", "emerald"), dice, 11)
    _cap(p, (-0.780, -0.310, 2.580), 0.460, 0.380, (-0.06, -0.14, 0), "pink", ("yellow", "emerald"), dice, 9)
    # Sapına tırmanan tırtıl
    back = [(-1.20 + 0.22 * k, 1.02 + 0.075 * k) for k in range(6)]
    for k, (a, z) in enumerate(back):
        r = 0.262 - 0.01 * z
        p.add(orb((0.050, 0.050, 0.052), (cos(a) * r - 0.03, sin(a) * r, z + 0.012 * (k % 2)), 10, 7), ("green", "yellow")[k % 2] if k < 5 else "green", "matte", lift=0.12)
    a, z = back[-1]
    head = Vector((cos(a) * 0.300 - 0.03, sin(a) * 0.300, z + 0.035))
    for s in (1, -1):
        side = Vector((-sin(a), cos(a), 0)) * s
        p.add(orb(0.013, tuple(head + side * 0.018 + Vector((cos(a), sin(a), 0)) * 0.008), 7, 5), "black", "glaze", lift=-0.10)
        p.add(tube([head + Vector((0, 0, 0.03)), head + side * 0.030 + Vector((0, 0, 0.085))], [0.004, 0.003], 4), "black", "matte")
        p.add(orb(0.009, tuple(head + side * 0.030 + Vector((0, 0, 0.088))), 6, 4), "orange", "matte", lift=0.1)
    return finish([p], (2.900, 4.390, 2.760), reach=0.45)


def _flask(p, hook, drop, kind, color, r):
    """Dala iple asılı, mantar tıpalı iksir şişesi; `drop` ipin boyudur."""
    forms = {"round": [(0, -2.00), (0.45, -1.96), (0.82, -1.66), (1.00, -1.20), (0.86, -0.78), (0.52, -0.46), (0.30, -0.34), (0.28, -0.04), (0.38, 0.0), (0.38, 0.08), (0.26, 0.10)],
             "cone": [(0, -2.10), (0.94, -2.10), (1.04, -2.02), (0.98, -1.84), (0.34, -0.60), (0.28, -0.50), (0.28, -0.04), (0.38, 0.0), (0.38, 0.08), (0.26, 0.10)],
             "vial": [(0, -2.50), (0.28, -2.44), (0.46, -2.24), (0.50, -2.00), (0.50, -0.42), (0.34, -0.24), (0.30, -0.06), (0.42, 0.0), (0.42, 0.08), (0.28, 0.10)]}
    x, y, z = hook.x, hook.y, hook.z - drop
    p.add(tube([tuple(hook), (x, y, z + 0.10 * r)], 0.007, 4), "cream", "matte")
    p.add(turned([(a * r, b * r) for a, b in forms[kind]], 14, (x, y, z)), color, "jewel", lift=0.16)
    p.add(turned([(0.24 * r, 0.02 * r), (0.27 * r, 0.30 * r), (0.20 * r, 0.36 * r), (0, 0.36 * r)], 9, (x, y, z)), "wood_light", "matte", lift=0.10)
    p.add(ring(0.33 * r, 0.06 * r, (x, y, z - 0.18 * r), 10, tube_sides=5), "gold", "gilt", lift=0.05)


def tree_potion():
    """İksir ağacı: birbirine dolanmış iki gövde, şemsiye taç, dallarında renk renk şişeler, gövdesinde parlayan küçük mantarlar."""
    p, dice = Piece("tree_potion", smooth=50), random.Random(33)
    twine = lambda phase, out: [(cos(phase + 2.3 * z) * out * (1 - 0.15 * z / 2.6), sin(phase + 2.3 * z) * out * (1 - 0.15 * z / 2.6), z) for z in (-0.017, 0.40, 0.80, 1.20, 1.60, 2.00, 2.40, 2.75)]
    for phase in (0.0, pi):
        line = curve(twine(phase, 0.088), 3)
        p.add(tube(line, [0.112 * (1 + 0.75 * max(1 - q.z / 0.50, 0) ** 2) * (1 - 0.16 * q.z / 2.7) for q in line], 11), BARK, "matte", lift=0.08)
    limbs = []
    for k in range(6):
        a = 2 * pi * k / 6 + 0.3
        d = Vector((cos(a), sin(a), 0))
        start, knee, end = Vector((0, 0, 2.20 + 0.08 * (k % 2))), d * 0.56 + Vector((0, 0, 2.66)), d * 0.90 + Vector((0, 0, 2.98 + 0.10 * (k % 3)))
        p.add(wire([start, knee, end], [0.074, 0.056, 0.030], 8, 4), BARK, "matte", lift=0.04)
        limbs.append((knee, end))
    p.add(wire([(0, 0, 2.55), (0.05, 0.02, 3.10), (0, 0, 3.60)], [0.090, 0.070, 0.040], 9, 3), BARK, "matte", lift=0.04)
    _bush(p, dice, [((0, 0, 3.70), (0.84, 0.82, 0.56))] + [(tuple(end + Vector((0, 0, 0.26))), (0.50, 0.48, 0.34)) for _, end in limbs], 0.240, 0.188, thin=True)
    for k, (kind, color, r, drop) in enumerate((("round", "emerald", 0.150, 0.16), ("cone", "purple", 0.150, 0.14), ("vial", "orange", 0.135, 0.13), ("round", "pink", 0.135, 0.18), ("cone", "teal", 0.150, 0.15), ("vial", "yellow", 0.130, 0.14))):
        knee, end = limbs[k]
        _flask(p, knee.lerp(end, 0.72) + Vector((0, 0, -0.03)), drop, kind, color, r)
    for k, (a, z, color) in enumerate(((0.9, 0.95, "teal"), (3.3, 1.35, "purple"), (5.0, 0.60, "emerald"), (2.1, 1.75, "pink"))):  # gövdede parlayan küçük mantarlar
        d = Vector((cos(a), sin(a), 0))
        for j, (dz, size) in enumerate(((0, 0.085), (0.105, 0.062), (-0.085, 0.050))):
            p.add(placed(turned([(size, 0), (size * 0.92, size * 0.30), (size * 0.5, size * 0.55), (0, size * 0.62)], 12, squash=(1, 1)), d * (0.165 + 0.02 * (j == 0)) + Vector((-d.y * 0.05 * (j - 1), d.x * 0.05 * (j - 1), z + dz)), (0, 0, 0)), color, "jewel", lift=0.12)
    return finish([p], (2.960, 4.410, 2.870), reach=0.45)


# --- 10: Ejderha Şatosu ---
def _embers(p, dice, path, count, low=0.25, high=1.15):
    """Kavruk gövdenin yukarı tırmanan kor çatlakları."""
    spine = curve(path, 6)
    for k in range(count):
        a, z = 2 * pi * k / count + dice.uniform(-0.2, 0.2), dice.uniform(low, high)
        crack = []
        for _ in range(6):
            q = min(spine, key=lambda v: abs(v.z - z))
            r = (0.245 - 0.032 * z) * (1 + 0.42 * max(1 - z / 0.55, 0) ** 2) * 0.965
            crack.append(Vector((q.x + cos(a) * r, q.y + sin(a) * r, z)))
            a, z = a + dice.uniform(-0.28, 0.28), z + dice.uniform(0.09, 0.17)
        p.add(tube(crack, [0.008, 0.026, 0.034, 0.030, 0.022, 0.004], 5), "flame", "flame", tones=lambda v, t, way: 0.10)


def tree_ember():
    """Kavruk ağaç: gövdesinin çatlaklarında kor, boynuz gibi dallar, uçlarında közlenen yapraklar."""
    p, dice = Piece("tree_ember", smooth=50), random.Random(27)
    path = [(0, 0, -0.017), (0.04, 0.02, 0.45), (-0.05, -0.02, 1.10), (0.06, 0.02, 1.80), (-0.02, 0, 2.50), (0.02, 0, 3.05)]
    _trunk(p, path, [0.245, 0.200, 0.185, 0.165, 0.140, 0.100], color="black")
    ends = []
    for a, start, out, top in ((0.3, 1.80, 1.25, 3.30), (1.45, 2.15, 0.95, 3.75), (2.6, 1.95, 1.20, 3.45), (3.9, 2.05, 1.10, 3.20), (5.1, 2.25, 1.00, 3.80)):
        d = Vector((cos(a), sin(a), 0))
        root, knee, shin = Vector((0, 0, start)), d * out * 0.62 + Vector((0, 0, start + 0.30)), d * out + Vector((0, 0, start + (top - start) * 0.62))
        tip = d * out * 0.86 + Vector((0, 0, top))
        p.add(wire([root, knee, shin, tip], [0.100, 0.080, 0.050, 0.008], 9, 5), "black", "matte", lift=0.02)
        for t, long in ((0.35, 0.28), (0.75, 0.22)):  # dikenler
            at = knee.lerp(shin, t)
            p.add(tube([at, at + d * long * 0.55 + Vector((0, 0, long * 0.15)), at + d * long * 0.80 + Vector((0, 0, long))], [0.034, 0.022, 0.003], 7), "black", "matte", lift=0.02)
        ends.append((shin.lerp(tip, 0.35), knee.lerp(shin, 0.4)))
    p.add(wire([(0.02, 0, 3.00), (0.12, 0.04, 3.45), (-0.04, 0, 3.95), (0.06, 0, 4.418)], [0.100, 0.070, 0.045, 0.006], 9, 4), "black", "matte", lift=0.02)
    ends.append((Vector((0.02, 0, 3.72)), None))
    _bush(p, dice, [(tuple(at), (r * 1.15, r * 1.1, r)) for (at, _), r in zip(ends, (0.30, 0.32, 0.29, 0.30, 0.32, 0.34))], 0.215, 0.150, thin=True)
    _embers(p, dice, path, 9)
    for at, _ in ends[:5]:  # uçuşan közler gibi asılı kalan parlak yapraklar
        for _ in range(5):
            way = Vector((dice.uniform(-1, 1), dice.uniform(-1, 1), dice.uniform(0.1, 1))).normalized()
            verts, faces, ways = _frond(at + Vector((way.x * 0.36, way.y * 0.35, way.z * 0.32)), way, way.cross(Vector((0.3, 0.9, 0.2))).normalized(), 0.13, 0.20)
            p.add((verts, faces, ways), "flame", "flame", tones=lambda v, t, w: 0.10 + 0.16 * abs(w.z))
    return finish([p], (2.980, 4.418, 2.640), reach=0.45)


def _egg(p, at, tilt, r, color, spot, cracked=False):
    """Benekli ejderha yumurtası; çatlağından iki göz bakar."""
    form = lambda t: (r * sin(pi * t ** 0.82) ** 0.72 if 0 < t < 1 else 0.0, 2.6 * r * t)
    sides, split = 18, 0.58
    jag = lambda row: lambda a, rr, zz, k: (rr, zz + (0.085 * r * (1 if sin(sides / 2 * a) > 0 else -1) if k == row else 0.0))
    whole = lambda shape, rise=0.0, lean=0.0: placed(placed(shape, (0, 0, rise), (lean, 0, 0)), at, tilt)
    if not cracked:
        p.add(whole(turned([form(k / 9) for k in range(10)], sides)), color, "glaze", lift=0.06)
    else:
        p.add(whole(turned([form(split * k / 6) for k in range(7)], sides, wave=jag(6))), color, "glaze", lift=0.06)
        p.add(whole(turned([form(split + (1 - split) * k / 5) for k in range(6)], sides, wave=jag(0)), 0.50 * r, -0.10), color, "glaze", lift=0.06)
        p.add(whole(orb((0.86 * r, 0.86 * r, 0.95 * r), (0, 0, 1.50 * r), 14, 9)), "black", "matte", lift=-0.25)
        for s in (1, -1):
            p.add(whole(orb((0.215 * r, 0.130 * r, 0.235 * r), (s * 0.330 * r, -0.780 * r, 1.800 * r), 12, 8)), "yellow", "flame", tones=lambda v, t, way: 0.52)
            p.add(whole(orb((0.055 * r, 0.050 * r, 0.165 * r), (s * 0.310 * r, -0.895 * r, 1.790 * r), 8, 6)), "black", "glaze", lift=-0.10)
    for k in range(11):
        t, a = (0.30, 0.46, 0.72, 0.84)[k % 4], 2.39996 * k + 0.6
        (q, h), size = form(t), r * (0.15 + 0.06 * (k % 3))
        up = 0.50 * r if cracked and t > split else 0.0
        if cracked and up == 0.0 and abs((a + pi / 2 + pi) % (2 * pi) - pi) < 0.75 and t > 0.4:
            continue
        (q0, h0), (q1, h1) = form(t - 0.04), form(t + 0.04)
        way = Vector((cos(a) * (h1 - h0), sin(a) * (h1 - h0), q0 - q1)).normalized()
        disc = placed(turned([(size, -0.006), (size * 0.85, size * 0.10), (0, size * 0.16)], 9), Vector((cos(a) * q, sin(a) * q, h)), way.to_track_quat("Z", "Y").to_euler())
        p.add(whole(disc, up, -0.10 if up else 0.0), spot, "glaze", lift=0.04)


def tree_nest():
    """Pençe gibi açılan kavruk dalların tuttuğu yuva: üç ejderha yumurtası, biri çatlamış, içinden iki göz bakıyor."""
    p, dice = Piece("tree_nest", smooth=50), random.Random(41)
    path = [(0, 0, -0.017), (-0.04, 0.02, 0.45), (0.05, -0.02, 1.10), (-0.05, 0.02, 1.80), (0, 0, 2.45)]
    _trunk(p, path, [0.245, 0.200, 0.185, 0.170, 0.150], color="black")
    _embers(p, dice, path, 8)
    nails = []
    for k in range(5):  # pençe: dirsek dışarıda, ucu yuvanın üstüne kıvrılır
        a = 2 * pi * k / 5 + 0.95
        d = Vector((cos(a), sin(a), 0))
        line = [Vector((0, 0, 2.30)), d * 0.62 + Vector((0, 0, 2.52)), d * 1.16 + Vector((0, 0, 2.98)), d * 1.24 + Vector((0, 0, 3.52)), d * 0.98 + Vector((0, 0, 4.02 + 0.10 * (k % 2)))]
        p.add(wire(line, [0.120, 0.110, 0.098, 0.066, 0.006], 9, 4), "black", "matte", lift=0.02)
        for t, long in ((0.3, 0.26), (0.9, 0.20)):
            at = line[2].lerp(line[3], t)
            p.add(tube([at, at + d * long * 0.6 + Vector((0, 0, long * 0.25)), at + d * long * 0.8 + Vector((0, 0, long))], [0.034, 0.020, 0.003], 7), "black", "matte", lift=0.02)
        nails.append(line[2] * 0.92 + Vector((0, 0, -0.02)))
    _bush(p, dice, [(tuple(at), (0.34, 0.33, 0.27)) for at in nails], 0.215, 0.150, thin=True)
    z0 = 3.080
    p.add(turned([(0, -0.300), (0.460, -0.280), (0.800, -0.110), (0.960, 0.100), (0.920, 0.190), (0.760, 0.110), (0.460, -0.040), (0, -0.080)], 18, (0, 0, z0)), "wood_dark", "matte", lift=-0.16)
    for k in range(52):  # yuvanın çalı çırpısı
        a, lift = 2 * pi * k / 52 + dice.uniform(-0.1, 0.1), dice.uniform(-0.10, 0.22)
        r = 0.930 + 0.10 * min(lift + 0.1, 0.2) / 0.2 + dice.uniform(-0.05, 0.03)
        d, e = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
        half = dice.uniform(0.22, 0.40)
        way = (e + d * dice.uniform(-0.30, 0.30) + Vector((0, 0, dice.uniform(-0.32, 0.32)))).normalized()
        at = d * r + Vector((0, 0, z0 + lift))
        p.add(tube([at - way * half, at - d * 0.02, at + way * half], [0.010, 0.026, 0.008], 5), ("wood_dark", "wood_light", "leather")[k % 3], "matte", lift=dice.uniform(-0.10, 0.06))
    _egg(p, (0.060, -0.330, z0 - 0.040), (0.10, 0.04, 0.0), 0.330, "red", "orange", True)
    _egg(p, (-0.380, 0.260, z0 - 0.050), (-0.14, -0.30, 0.4), 0.290, "teal", "yellow")
    _egg(p, (0.400, 0.280, z0 - 0.050), (-0.16, 0.32, 1.3), 0.275, "purple", "pink")
    return finish([p], (2.840, 4.200, 2.800), reach=0.45)


# --- Duvarların dışındaki orman: yüzlercesi dizilir, hepsi 800 üçgenin altındadır ---
def tree_far_palm():
    """Uzaktan görünen palmiye: korsan adasının yamacında durur."""
    p, dice = Piece("tree_far_palm", smooth=60), random.Random(6)
    spine = curve([(0, 0, -0.017), (0.05, 0, 0.60), (-0.06, 0, 1.70), (0.06, 0, 2.80), (0.30, 0, 3.66)], 2)
    p.add(tube(spine, [0.260, 0.175, 0.160, 0.150, 0.140, 0.135, 0.130, 0.125, 0.115], 7), "kk_wood_light", "matte", lift=-0.06)
    heart = spine[-1]
    for k in range(9):
        a, high = 2 * pi * k / 9 + dice.uniform(-0.12, 0.12), k % 2
        d, e = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
        long, n = 1.28 if high else 1.38, 8
        spot = lambda t: heart + d * long * sin(1.4 * t) + Vector((0, 0, 0.05 + (0.70 if high else 0.36) * sin(pi * min(t * 1.15, 1)) - (0.95 if high else 1.30) * t ** 2.3))
        top, rim = [spot(i / n) for i in range(n + 1)], []
        for s in (1, -1):
            rim += [spot(i / n) + e * s * 0.30 * sin(pi * min(0.16 + 0.80 * i / n, 1.0)) ** 0.7 * (1.15 if i % 2 else 0.52) + Vector((0, 0, -0.13 if i % 2 else -0.06)) for i in range(n + 1)]
        m = n + 1
        over = [q for i in range(n) for q in ([i, i + 1, m + i + 1, m + i], [i + 1, i, 2 * m + i, 2 * m + i + 1])]
        verts, ways = top + rim, [(Vector((0, 0, 1)) + d * 0.3).normalized()] * m + [(Vector((0, 0, 0.8)) + e * s * 0.5 + d * 0.2).normalized() for s in (1, -1) for _ in range(m)]
        up = [f if (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]]).z > 0 else f[::-1] for f in over]
        _sheet(p, (verts + [v - Vector((0, 0, 0.012)) for v in verts], up + [[3 * m + i for i in f[::-1]] for f in up], ways + [-w for w in ways]), LEAF, dice.uniform(-0.04, 0.12))
    for a in (0.4, 2.5, 4.6):
        p.add(orb((0.115, 0.115, 0.130), (heart.x + cos(a) * 0.150, heart.y + sin(a) * 0.150, heart.z - 0.090), 7, 5), "wood_dark", "matte", lift=0.14)
    return finish([p], None, reach=0.45)


def tree_far_fir():
    """Uzaktan görünen karlı çam."""
    p = Piece("tree_far_fir", smooth=60)
    p.add(tube([(0, 0, -0.017), (0.01, 0, 0.60), (0, 0, 2.20)], [0.270, 0.165, 0.130], 7), BARK, "matte", lift=0.08)
    for level, (z, r, tall) in enumerate(((1.960, 1.430, 1.160), (2.560, 1.120, 1.000), (3.120, 0.800, 0.860), (3.620, 0.480, 0.760))):
        points = 11 - level
        skirt = [Vector((cos(pi * (k + 0.5 * level) / points) * r * (1.0 if k % 2 else 0.74), sin(pi * (k + 0.5 * level) / points) * r * (1.0 if k % 2 else 0.74), z - (0.10 if k % 2 else -0.10) * r)) for k in range(points * 2)]
        n = len(skirt)
        p.add((skirt + [Vector((0, 0, z + tall)), Vector((0, 0, z + 0.22))], [[k, (k + 1) % n, n] for k in range(n)] + [[(k + 1) % n, k, n + 1] for k in range(n)]), LEAF, "matte", lift=0.04)
        snow = [Vector((v.x * 0.70, v.y * 0.70, z + 0.050 + (tall - 0.050) * 0.30 + (0.070 if k % 2 else -0.050) * -r)) for k, v in enumerate(skirt)]
        p.add((snow + [Vector((0, 0, z + tall + 0.038)), Vector((0, 0, z + tall * 0.30))], [[k, (k + 1) % n, n] for k in range(n)] + [[(k + 1) % n, k, n + 1] for k in range(n)]), "white", "matte", lift=0.0)
    return finish([p], (2.860, 4.418, 2.860), reach=0.45)


def tree_far_candy():
    """Uzaktan görünen lolipop ağacı."""
    p = Piece("tree_far_candy", smooth=60)
    _cane(p, [(0, 0, -0.017), (0.01, 0, 1.40), (0, 0, 2.70)], [0.200, 0.170, 0.130], ("white", "red", "white", "red"), 8, 1.10, 6)
    for s, a, b in ((1, (0.34, 0.03, 1.95), (0.98, 0.08, 2.62)), (-1, (-0.34, -0.03, 2.10), (-1.02, -0.10, 2.80))):
        p.add(tube([(0, 0, 1.65), a, b], [0.085, 0.075, 0.060], 6), "white", "glaze", lift=0.0)
    _candy(p, (0, 0, 3.480), 0.930, 0.300, 0.10, ("red", "white", "pink", "white"), 2, 1.5, 7)
    _candy(p, (1.030, 0.085, 2.920), 0.560, 0.200, -0.55, ("teal", "white", "blue", "white"), 1, 1.3, 7)
    _candy(p, (-1.070, -0.110, 3.080), 0.540, 0.200, 0.75, ("yellow", "white", "orange", "white"), 1, 1.3, 7)
    return finish([p], (3.000, 4.410, 1.020), reach=0.45)


def tree_far_shroom():
    """Uzaktan görünen dev mantar."""
    p, dice = Piece("tree_far_shroom", smooth=60), random.Random(4)
    p.add(tube([(0, 0, -0.017), (0.02, 0, 0.50), (-0.04, 0, 1.40), (0, 0, 3.15)], [0.380, 0.230, 0.205, 0.185], 9), "cream", "matte", lift=-0.12)
    p.add(tube([(0, 0, 1.70), (0.55, 0.12, 2.05), (0.90, 0.22, 2.62)], [0.100, 0.085, 0.070], 6), "cream", "matte", lift=0.0)
    p.add(tube([(0, 0, 1.95), (-0.50, -0.20, 2.20), (-0.76, -0.30, 2.60)], [0.082, 0.070, 0.058], 6), "cream", "matte", lift=0.0)
    for at, r, tall, color, sides, spots in (((0, 0, 3.080), 1.340, 1.300, "purple", 15, 9), ((0.920, 0.220, 2.600), 0.560, 0.430, "teal", 9, 2), ((-0.780, -0.310, 2.580), 0.460, 0.380, "pink", 9, 2)):
        p.add(turned([(0, tall), (r * 0.50, tall * 0.88), (r * 0.84, tall * 0.52), (r, 0.0), (r * 0.90, -tall * 0.08)], sides, at), color, "matte", lift=0.06)
        p.add(turned([(r * 0.88, -tall * 0.08 - 0.020), (0, -tall * 0.08 - 0.060)], sides, at), "cream", "matte", lift=-0.16)
        for k in range(spots):
            a, lean = 2.39996 * k + 0.4, 0.30 + 0.95 * ((k + 0.5) / spots) ** 0.6
            way = Vector((cos(a) * sin(lean) / r, sin(a) * sin(lean) / r, cos(lean) / tall)).normalized()
            here = Vector(at) + Vector((cos(a) * sin(lean) * r, sin(a) * sin(lean) * r, cos(lean) * tall)) * 0.97
            size = r * dice.uniform(0.12, 0.19)
            p.add(placed(turned([(size, -0.03), (size * 0.75, size * 0.18), (0, size * 0.26)], 6), here, way.to_track_quat("Z", "Y").to_euler()), ("emerald", "emerald", "yellow")[k % 3], "jewel", lift=0.10)
    return finish([p], (2.900, 4.390, 2.760), reach=0.45)


def tree_far_ember():
    """Uzaktan görünen kavruk ağaç; gövdesinde birkaç kor çatlağı."""
    p, dice = Piece("tree_far_ember", smooth=60), random.Random(9)
    path = [(0, 0, -0.017), (0.04, 0, 0.45), (-0.05, 0, 1.20), (0.05, 0, 2.00), (0.02, 0, 3.05)]
    p.add(tube(path, [0.360, 0.205, 0.185, 0.160, 0.100], 8), "black", "matte", lift=0.10)
    tips = [Vector((0.02, 0, 3.72))]
    p.add(tube([(0.02, 0, 3.00), (0.10, 0, 3.60), (0.06, 0, 4.418)], [0.100, 0.060, 0.006], 5), "black", "matte", lift=0.02)
    for a, start, out, top in ((0.3, 1.80, 1.25, 3.30), (1.45, 2.15, 0.95, 3.75), (2.6, 1.95, 1.20, 3.45), (3.9, 2.05, 1.10, 3.20), (5.1, 2.25, 1.00, 3.80)):
        d = Vector((cos(a), sin(a), 0))
        shin, tip = d * out + Vector((0, 0, start + (top - start) * 0.62)), d * out * 0.86 + Vector((0, 0, top))
        p.add(tube([Vector((0, 0, start)), d * out * 0.62 + Vector((0, 0, start + 0.30)), shin, tip], [0.100, 0.080, 0.050, 0.008], 6), "black", "matte", lift=0.02)
        tips.append(shin.lerp(tip, 0.35))
    for c, r in zip(tips, (0.37, 0.34, 0.32, 0.33, 0.31, 0.34)):
        verts, faces, ways = orb((r * 1.15, r * 1.1, r * 0.94), tuple(c), 7, 4)
        p.add((verts, faces, ways), LEAF, "matte", lift=-0.10)
        for i in range(13):  # sarkan birkaç iri yaprak
            z, a = 0.92 - 1.7 * (i + 0.5) / 13, 2.39996 * i + dice.uniform(-0.2, 0.2)
            way = Vector((cos(a) * sqrt(1 - z * z), sin(a) * sqrt(1 - z * z), z))
            tip = (Vector((way.x * 0.5, way.y * 0.5, -1)) - way * (Vector((way.x * 0.5, way.y * 0.5, -1)).dot(way))).normalized()
            side, at = way.cross(tip).normalized(), c + way * r * 1.02
            q = [at - tip * 0.10, at + tip * 0.10 + side * 0.13, at + tip * 0.36 + way * 0.10, at + tip * 0.10 - side * 0.13]
            _sheet(p, (q, [[3, 2, 1, 0]], [way] * 4), LEAF, 0.10 + 0.08 * way.z)
    for a, z in ((0.6, 0.45), (2.6, 0.80), (4.4, 0.55)):
        r = lambda q: 0.262 - 0.040 * q
        p.add(tube([(cos(a + w) * r(z + h), sin(a + w) * r(z + h), z + h) for h, w in ((0, 0), (0.22, 0.24), (0.46, 0.02), (0.74, 0.26))], [0.010, 0.040, 0.036, 0.006], 4), "flame", "flame", tones=lambda v, t, way: 0.10)
    return finish([p], (2.980, 4.418, 2.640), reach=0.45)


CATALOG = {"structure": {make.__name__: make for make in (tree_cat, tree_fish, tree_goose, tree_apple, tree_hourglass, tree_clock, tree_gnarled, tree_blossom, tree_palm, tree_fir, tree_candy, tree_balloon, tree_shroom, tree_potion, tree_ember, tree_nest, tree_far_palm, tree_far_fir, tree_far_candy, tree_far_shroom, tree_far_ember)}}
