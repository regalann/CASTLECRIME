"""Konuşan kapılar: fraklı bey (kalın ses ister), operanın divası (ince ses ister) ve korsan.

Kanat `voice_door_leaf`tir, yüzü -Y'ye bakar; arka yüzü tam y = 0,125'tedir, oraya tahtaları visuals/ dizer. `mouth` çenedir,
0,15 m aşağı inince ağız açılır. `eye_*` gözbebeği, `lid_*` göz kapağıdır; başlangıçları göz yuvarlağının ortasında olduğundan
yerlerinde döndürülünce bakar ve kırpışırlar.
"""
from math import cos, pi, sin

from mathutils.bvhtree import BVHTree

from castle_kit import kaykit_part
from gilding import (HALF, Piece, Vector, band, box, cabochon, curve, finish, joined, leaf, loft, melted, orb, placed, ring, slab, tube, turned,
                     wire)
from mirrors import inset, pearls, spread, swept

# Kemerli geçidi dolduran kanadın çevresi (x, z)
ARCH = [(-0.985, 0.020), (0.985, 0.020), (0.985, 2.835), (0.935, 2.935), (0.800, 3.022), (0.585, 3.082), (0.335, 3.104),
        (-0.335, 3.104), (-0.585, 3.082), (-0.800, 3.022), (-0.935, 2.935), (-0.985, 2.835)]
HINGE = -0.8201  # wall_doorway kanadının menteşesiyle aynı
FRONT = 0.085   # m, tahtaların yüzü bu kadar önde
JAW = 1.080     # m, çenenin başlangıcının yüksekliği (interact/voice_door.gd)
EYE = 0.168     # m, göz yuvarlağı


def _top(path, x):
    """Çevrenin x'teki tavanı."""
    for (x0, z0), (x1, z1) in zip(path[2:], path[3:]):
        if x1 <= x <= x0:
            return z1 + (z0 - z1) * (x - x1) / (x0 - x1)
    return path[2][1]


def _door(p, wood, trim, planks=6, tones=(0.0, -0.06, 0.05, -0.03, 0.04, -0.07)):
    """Kanadın kendisi: arka levha, aralıklı dikey tahtalar, kemeri dolaşan çerçeve."""
    p.add(slab(inset(ARCH, 0.018), 0.060, (0, 0.095, 0)), wood, "matte", lift=-0.10)
    p.add(slab(inset(ARCH, 0.003), 0.125, (0, 0.0055, 0)), wood, "matte", tones=lambda v, t, way: 0.10 if abs(way.y) > 0.6 else 0.30)
    hole = inset(ARCH, 0.075)
    wide = (hole[1][0] - hole[0][0]) / planks
    for k in range(planks):
        x0, x1 = hole[0][0] + wide * k + 0.005, hole[0][0] + wide * (k + 1) - 0.005
        crown = [(x, z) for x, z in hole[2:] if x0 < x < x1]
        q = [(x0, hole[0][1]), (x1, hole[0][1]), (x1, _top(hole, x1))] + crown + [(x0, _top(hole, x0))]
        p.add(slab(q, FRONT - 0.050, (0, -(FRONT + 0.050) / 2, 0)), wood, "matte", lift=tones[k % len(tones)])
    p.add(swept(ARCH, [(0.0, -0.060), (0.0, 0.098), (0.010, 0.110), (0.030, 0.114), (0.044, 0.104), (0.056, 0.108), (0.072, 0.120), (0.088, 0.112), (0.096, 0.096), (0.096, 0.060)]), trim, lift=0.02)


def _lid(center, r, low, high, half=1.35, thick=0.012, n=10, m=6):
    """Göz yuvarlağını saran kapak: açılar gözün önünden yukarı doğrudur, half yanlara uzandığı açı."""
    verts = []
    for rr in (r + thick, r):
        for i in range(m + 1):
            b = low + (high - low) * i / m
            for j in range(n + 1):
                a = -half + 2 * half * j / n
                verts.append(Vector(center) + Vector((sin(a) * rr, -cos(a) * cos(b) * rr, cos(a) * sin(b) * rr)))
    at, half_ = lambda s, i, j: s * (m + 1) * (n + 1) + i * (n + 1) + j, (m + 1) * (n + 1)
    faces = []
    for i in range(m):
        for j in range(n):
            q = [at(0, i, j), at(0, i, j + 1), at(0, i + 1, j + 1), at(0, i + 1, j)]
            faces += [q, [k + half_ for k in q[::-1]]]
    rim = [at(0, 0, j) for j in range(n + 1)] + [at(0, i, n) for i in range(1, m + 1)] + [at(0, m, j) for j in range(n - 1, -1, -1)] + [at(0, i, 0) for i in range(m - 1, 0, -1)]
    faces += [[rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + half_, rim[k] + half_] for k in range(len(rim))]
    return verts, faces


def _spot(center, r, yaw, pitch, wide, tall, bulge, n):
    """Göz yuvarlağına yatan leke: kapak üstünden geçerken içinden çıkmaz. Açılar radyan, yaw sağa, pitch yukarı."""
    def at(k, a):
        u, v = yaw + cos(a) * wide * k, pitch + sin(a) * tall * k
        return Vector(center) + Vector((sin(u) * cos(v), -cos(u) * cos(v), sin(v))) * (r + bulge * (1 - k * k))
    steps = (0.40, 0.75, 1.0)
    verts = [at(0, 0)] + [at(k, 2 * pi * i / n) for k in steps for i in range(n)]
    faces = [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)]
    faces += [[1 + q * n + i, 1 + (q + 1) * n + i, 1 + (q + 1) * n + (i + 1) % n, 1 + q * n + (i + 1) % n] for q in range(2) for i in range(n)]
    return verts, faces


def _eye(p, side, x, z, y, skin, kind, lashes=False, open_=0.52, lid=None):
    """Göz yuvarlağı ile alt kapağı kanattadır; gözbebeği ve üst kapak ayrı parçadır."""
    c = Vector((x, y, z))
    s = 1 if x > 0 else -1
    p.add(orb(EYE, c, 16, 10), "white", "glaze", tones=lambda v, t, way: 0.80 - 0.34 * max(0.0, (v.z - z) / EYE) ** 2 - 0.22 * max(0.0, (v.y - y) / EYE + 0.35))
    p.add(_lid(c, EYE + 0.002, -1.55, -0.60), skin, kind, lift=0.02)
    pupil = Piece(f"eye_{side}", c, smooth=70, parent="voice_door_leaf")
    pupil.add(_spot(c, EYE + 0.0030, -s * 0.085, -0.02, 0.465, 0.535, 0.0045, 20), "black", "glaze", tones=lambda v, t, way: 0.18)
    pupil.add(_spot(c, EYE + 0.0078, -s * 0.085 - 0.16, 0.20, 0.125, 0.150, 0.0020, 12), "white", "glaze", tones=lambda v, t, way: 0.95)
    pupil.add(_spot(c, EYE + 0.0078, -s * 0.085 + 0.15, -0.21, 0.062, 0.075, 0.0015, 9), "white", "glaze", tones=lambda v, t, way: 0.90)
    upper = Piece(f"lid_{side}", c, smooth=60, parent="voice_door_leaf")
    upper.add(_lid(c, EYE + 0.004, open_, 2.40, thick=0.016), lid or skin, kind, lift=0.06)
    if lashes:
        for k in range(5):
            a = s * (-0.35 + 0.36 * k)
            r = EYE + 0.014
            root = c + Vector((sin(a) * r, -cos(a) * cos(open_) * r, cos(a) * sin(open_) * r))
            out = Vector((sin(a) * 1.0, -0.75 * cos(a), 0.25))
            upper.add(wire([root, root + out * 0.040 + Vector((0, 0, 0.004)), root + out * 0.072 + Vector((s * 0.012, 0, 0.034))], [0.0125, 0.0095, 0.002], 6, 3), "black", "matte", lift=0.05)
    return [pupil, upper]


def _throat(p, on, wide=0.400, tall=0.215, z=1.160):
    """Ağzın içi: yüzün eğrisine yatan karanlık."""
    p.add(on.patch(0, z, wide, tall, 0.014, n=20), "black", "matte", tones=lambda v, t, way: 0.04)


def _egg(rows, back, n=20):
    """Yumurta yüz: her satır (yükseklik, yarı en, öne çıkıntı)."""
    return loft([[Vector((sin(a) * wide, back - cos(a) * deep, z)) for a in (-HALF + pi * k / n for k in range(n + 1))] for z, wide, deep in rows])


def _teeth(p, y, z, count=6, wide=0.105, tall=0.090, gold=None, gone=None, arc=0.030):
    for k in range(count):
        if k == gone:
            continue
        u = k - (count - 1) / 2
        q = u / (count / 2)
        size = wide * (1.0 - 0.18 * q * q)
        p.add(box((size, 0.050, tall * (1.0 - 0.16 * q * q)), (u * wide * 0.97, y + arc * q * q * 1.6, z - tall / 2 * (1.0 - 0.16 * q * q) - arc * q * q), 0.014),
              "gold" if k == gold else "white", "gilt" if k == gold else "glaze", lift=0.10)


def _hair(p, path, radii, color, strands=3, kind="matte", lift=0.0, squash=0.8, steps=4):
    """Tutam: kalın gövde ile sırtında açık renk teller."""
    p.add(wire(path, radii, 9, steps, squash=squash), color, kind, lift=lift)
    for k in range(strands):
        u = (k - (strands - 1) / 2) / max(strands, 1) * 1.5
        shift = [Vector(q) + Vector((0, -radii[i] * 0.62 * squash * (1 - 0.35 * abs(u)), radii[i] * 0.80 * u)) for i, q in enumerate(path)]
        p.add(wire(shift[len(shift) > 4:], [r * 0.24 for r in radii[len(shift) > 4:]], 4, 3), color, kind, lift=lift + 0.16)


def _front(shape, y=-0.050):
    """Şeklin tahtaların ardında kalan yüzlerini atar; görünmezler."""
    verts, faces = shape[:2]
    kept = [f for f in faces if min(verts[i][1] for i in f) < y]
    used = sorted({i for f in kept for i in f})
    at = {i: k for k, i in enumerate(used)}
    out = [Vector(verts[i]) for i in used], [[at[i] for i in f] for f in kept]
    return out if len(shape) < 3 else (*out, [shape[2][i] for i in used])


class Skin:
    """Yüzün yüzeyi: üstüne konan ben, yara, kırışık ve allık ondan havada durmaz."""

    def __init__(self, shape):
        self.tree = BVHTree.FromPolygons([Vector(v) for v in shape[0]], shape[1])

    def at(self, x, z, out=0.0):
        hit = self.tree.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))[0]
        return Vector((x, (hit.y if hit else -FRONT) - out, z))

    def line(self, path, radii, out=0.0, sides=6, steps=4, squash=1.0):
        return wire([self.at(q.x, q.z, out) for q in curve([(x, 0, z) for x, z in path], 3)], radii, sides, max(steps // 2, 1), squash=squash)

    def patch(self, x, z, wide, tall, out=0.006, turn=0.0, n=24):
        """Yüzeye yatan yuvarlak leke."""
        verts = [self.at(x, z, out)]
        for k in (0.4, 0.75, 1.0):
            for i in range(n):
                u, v = cos(2 * pi * i / n) * wide * k, sin(2 * pi * i / n) * tall * k
                verts.append(self.at(x + u * cos(turn) - v * sin(turn), z + u * sin(turn) + v * cos(turn), out if k < 1 else 0.002))
        at = lambda r, i: 1 + r * n + i % n
        faces = [[0, at(0, i + 1), at(0, i)] for i in range(n)] + [[at(r, i), at(r, i + 1), at(r + 1, i + 1), at(r + 1, i)] for r in range(2) for i in range(n)]
        return verts, faces


def _braid(p, path, r, color, slim=0.35, lift=0.0):
    """Saç örgüsü: yol boyunca bir sağa bir sola yatan iri tutamlar."""
    way = curve(path, 8)
    legs = [(b - a).length for a, b in zip(way, way[1:])]
    count = round(sum(legs) / (r * 0.66))
    for k in range(count):
        t = k / (count - 1)
        left = sum(legs) * t
        for a, b, long in zip(way, way[1:], legs):
            if left <= long or b is way[-1]:
                at = a.lerp(b, min(left / long, 1.0))
                break
            left -= long
        s, size = 1 if k % 2 else -1, r * (1 - slim * t)
        p.add(placed(orb((size * 0.60, size * 0.62, size * 0.98), (0, 0, 0), 7, 5), at + Vector((s * size * 0.34, 0, 0)), (0, s * 0.80, 0)), color, "matte", lift=lift + 0.05 * (k % 3) - 0.05)


def _bow(p, at, size, color):
    """Kurdele fiyongu."""
    at = Vector(at)
    for s in (1, -1):
        p.add(melted([orb((0.95 * size, 0.42 * size, 0.62 * size), at + Vector((s * 1.05 * size, 0, 0.10 * size)), 10, 7), orb((0.45 * size, 0.36 * size, 0.80 * size), at + Vector((s * 1.65 * size, 0, 0.14 * size)), 9, 7)], size * 0.20, 160), color, "matte", lift=0.06)
        p.add(placed(leaf(2.1 * size, 0.85 * size, 0.16 * size, bend=0.15 * size), at + Vector((s * 0.15 * size, 0.05 * size, -0.1 * size)), (0, pi - s * 0.42, 0)), color, "matte", lift=0.0)
    p.add(orb((0.42 * size, 0.42 * size, 0.46 * size), at + Vector((0, -0.18 * size, 0)), 10, 7), color, "matte", lift=0.14)


def _shield(low, high, front, thick, columns=18, rows=3, wide=None):
    """Bükülmüş levha: her x'te alt ve üst kenarı, her noktasında öne çıkıntısı verilir. Miğfer siperi, şapka kenarı."""
    grid = []
    for k in range(columns + 1):
        x = -wide + 2 * wide * k / columns
        for j in range(rows + 1):
            t = j / rows
            grid.append(Vector((x, front(x, t), low(x) + (high(x) - low(x)) * t)))
    n, m = len(grid), rows + 1
    verts = grid + [v + Vector((0, thick, 0)) for v in grid]
    faces = []
    for k in range(columns):
        for j in range(rows):
            q = [k * m + j, (k + 1) * m + j, (k + 1) * m + j + 1, k * m + j + 1]
            faces += [q, [i + n for i in q[::-1]]]
    rim = [k * m for k in range(columns + 1)] + [columns * m + j for j in range(1, rows + 1)] + [k * m + rows for k in range(columns - 1, -1, -1)] + [j for j in range(rows - 1, 0, -1)]
    faces += [[a, a + n, b + n, b] for a, b in zip(rim, rim[1:] + rim[:1])]
    return verts, faces


def _rope(path, r, pitch, strands=3, gap=0.092, sides=5):
    """Kapalı yol boyunca burulmuş halat."""
    way = [Vector((x, 0, z)) for x, z, _ in spread(path, gap)]
    n = len(way)
    turns = round(n * gap / pitch)
    out = []
    for s in range(strands):
        line = []
        for i, q in enumerate(way):
            ahead = (way[(i + 1) % n] - way[i - 1]).normalized()
            side = Vector((-ahead.z, 0, ahead.x))
            a = 2 * pi * (turns * i / n + s / strands)
            line.append(q + side * cos(a) * r * 0.56 + Vector((0, sin(a) * r * 0.56, 0)))
        out.append(tube(line, r * 0.60, sides, closed=True))
    return joined(out)


def _finish(kind, parts):
    root = kaykit_part("wall_doorway", "wall_doorway", f"voice_door_{kind}")
    return [root] + finish(parts, floor=False, reach=0.20)


def voice_door_low():
    """Fraklı bey: tunç yüz, burma bıyık, tek gözlük, papyon. Kalın sesle konuşulunca açılır."""
    p = Piece("voice_door_leaf", (HINGE, 0, 0), smooth=44)
    _door(p, "wood_dark", "gold")
    p.add(pearls(inset(ARCH, 0.040), 0.205, 0.0175, 0.112), "gold", lift=0.16)
    skin = "gold_dark"
    face = [orb((0.62, 0.150, 0.58), (0, -0.060, 2.060), 22, 14), orb((0.46, 0.150, 0.24), (0, -0.090, 2.500), 18, 10),
            wire([(0, -0.170, 2.280), (0, -0.270, 2.060), (0, -0.345, 1.880)], [0.075, 0.090, 0.110], 12, 5), orb((0.150, 0.130, 0.120), (0, -0.350, 1.835), 16, 10), orb((0.530, 0.110, 0.470), (0, -0.050, 1.190), 20, 12)]
    for s in (1, -1):
        face += [orb((0.082, 0.080, 0.070), (s * 0.128, -0.290, 1.810), 12, 8), orb((0.215, 0.135, 0.165), (s * 0.440, -0.135, 1.770), 14, 9),
                 orb((0.190, 0.115, 0.360), (s * 0.410, -0.060, 1.330), 14, 10), orb((0.230, 0.120, 0.130), (s * 0.170, -0.150, 1.490), 14, 8),
                 ring(0.186, 0.040, (s * 0.268, -0.185, 2.110), 18, (HALF, 0, s * 0.10), 7),
                 wire([(s * 0.090, -0.235, 2.300), (s * 0.270, -0.265, 2.360), (s * 0.480, -0.190, 2.310)], [0.050, 0.062, 0.045], 9, 3)]
    face = _front(melted(face, 0.024, 3000))
    p.add(face, skin, lift=0.08)
    on = Skin(face)
    for s in (1, -1):  # kulaklar, alın kırışıkları
        p.add(_front(melted([orb((0.095, 0.070, 0.165), (s * 0.660, -0.080, 2.040), 12, 8), orb((0.055, 0.060, 0.070), (s * 0.640, -0.090, 1.890), 10, 7)], 0.018, 260)), skin, lift=0.02)
        p.add(wire([(s * 0.625, -0.150, 2.140), (s * 0.700, -0.158, 2.150), (s * 0.715, -0.158, 2.040), (s * 0.670, -0.155, 1.940)], [0.012, 0.020, 0.020, 0.010], 6, 4), skin, lift=0.10)
        p.add(on.line([(s * 0.050, 2.500), (s * 0.180, 2.520), (s * 0.310, 2.500)], [0.005, 0.013, 0.005]), skin, lift=-0.16)
        p.add(on.line([(s * 0.060, 2.580), (s * 0.160, 2.595), (s * 0.260, 2.580)], [0.004, 0.011, 0.004]), skin, lift=-0.16)
    eyes = []
    for side, x in (("left", 0.268), ("right", -0.268)):
        eyes += _eye(p, side, x, 2.110, -0.165, skin, "gilt")
    # Kaşlar, saç, favori ve burma bıyık
    for s in (1, -1):
        _hair(p, [(s * 0.060, -0.292, 2.295), (s * 0.110, -0.312, 2.340), (s * 0.240, -0.345, 2.418), (s * 0.400, -0.300, 2.455), (s * 0.555, -0.200, 2.395)], [0.010, 0.046, 0.062, 0.050, 0.010], "black", 3)
        _hair(p, [(s * 0.560, -0.110, 2.600), (s * 0.590, -0.135, 2.420), (s * 0.590, -0.150, 2.200), (s * 0.560, -0.165, 1.990), (s * 0.525, -0.190, 1.900)], [0.030, 0.062, 0.060, 0.052, 0.008], "black", 2)
        _hair(p, [(s * 0.012, -0.340, 1.672), (s * 0.060, -0.362, 1.635), (s * 0.180, -0.375, 1.578), (s * 0.360, -0.320, 1.555), (s * 0.550, -0.225, 1.650), (s * 0.640, -0.180, 1.810), (s * 0.565, -0.175, 1.905), (s * 0.480, -0.180, 1.850), (s * 0.505, -0.182, 1.775)],
              [0.020, 0.084, 0.114, 0.104, 0.075, 0.052, 0.040, 0.030, 0.012], "black", 3)
    p.add(_front(melted([orb((0.590, 0.130, 0.240), (0, -0.060, 2.610), 18, 10), orb((0.430, 0.135, 0.170), (-0.050, -0.070, 2.780), 16, 9)], 0.030, 500)), "black", "matte", lift=-0.04)
    for k in range(5):  # yandan ayrılmış, briyantinli saç
        z = 2.655 + 0.060 * k
        _hair(p, [(0.178 - 0.004 * k, -0.150 + 0.010 * k, z + 0.012), (0.090, -0.200 + 0.014 * k, z + 0.040), (-0.250 + 0.010 * k, -0.205 + 0.018 * k, z + 0.022), (-0.610 + 0.028 * k, -0.110, 2.480 + 0.062 * k)], [0.008, 0.046, 0.064, 0.012], "black", 2, lift=0.02)
    for k in range(4):
        z = 2.655 + 0.064 * k
        _hair(p, [(0.192, -0.150 + 0.010 * k, z + 0.010), (0.265, -0.195 + 0.014 * k, z + 0.034), (0.420 - 0.012 * k, -0.180 + 0.016 * k, z - 0.004), (0.610 - 0.036 * k, -0.110, 2.480 + 0.062 * k)], [0.008, 0.046, 0.058, 0.012], "black", 2, lift=0.02)
    # Ağız: karanlık boşluk, üst dudak, dişler
    _throat(p, on)
    p.add(wire([(-0.405, -0.150, 1.185), (-0.250, -0.215, 1.300), (-0.085, -0.245, 1.350), (0, -0.238, 1.330), (0.085, -0.245, 1.350), (0.250, -0.215, 1.300), (0.405, -0.150, 1.185)], [0.022, 0.046, 0.052, 0.046, 0.052, 0.046, 0.022], 9, 4), "red_dark", "glaze", lift=0.10)
    _teeth(p, -0.182, 1.325, 6)
    # Frak: beyaz gömlek, yakalar, papyon, düğmeler
    y = -FRONT
    p.add(slab([(-0.300, 0.100), (0.300, 0.100), (0.400, 0.640), (-0.400, 0.640)], 0.040, (0, y - 0.004, 0)), "white", "matte", lift=0.08)
    for s in (1, -1):
        p.add(slab([(s * 0.070, 0.095), (s * 0.880, 0.095), (s * 0.880, 0.440), (s * 0.420, 0.700), (s * 0.330, 0.640)][::s], 0.050, (0, y - 0.012, 0)), "black", "matte", lift=-0.02)
        p.add(slab([(s * 0.075, 0.100), (s * 0.270, 0.350), (s * 0.440, 0.350), (s * 0.385, 0.430), (s * 0.530, 0.500), (s * 0.410, 0.690), (s * 0.320, 0.630)][::s], 0.034, (0, y - 0.046, 0)), "black", "glaze", lift=0.12)
        p.add(slab([(s * 0.020, 0.560), (s * 0.170, 0.470), (s * 0.330, 0.640), (s * 0.100, 0.660)][::s], 0.030, (0, y - 0.052, 0)), "white", "matte", lift=0.14)
        bow = [orb((0.120, 0.050, 0.088), (s * 0.215, y - 0.105, 0.515), 12, 8), orb((0.080, 0.045, 0.060), (s * 0.095, y - 0.110, 0.515), 10, 7), orb((0.060, 0.045, 0.110), (s * 0.275, y - 0.100, 0.515), 10, 7)]
        p.add(melted(bow, 0.016, 360), "red", "matte", lift=0.06)
        p.add(wire([(s * 0.060, y - 0.160, 0.515), (s * 0.150, y - 0.160, 0.530), (s * 0.240, y - 0.146, 0.560)], [0.010, 0.012, 0.003], 5, 3), "red", "matte", lift=-0.14)
        p.add(wire([(s * 0.060, y - 0.158, 0.505), (s * 0.150, y - 0.158, 0.492), (s * 0.240, y - 0.144, 0.462)], [0.010, 0.012, 0.003], 5, 3), "red", "matte", lift=-0.14)
    p.add(orb((0.050, 0.046, 0.058), (0, y - 0.125, 0.515), 12, 8), "red", "matte", lift=0.14)
    for z in (0.345, 0.215):
        p.add(placed(turned([(0.026, 0), (0.028, 0.008), (0.018, 0.016), (0, 0.018)], 14, rot=(HALF, 0, 0)), (0, y - 0.022, z)), "gold", lift=0.12)
    p.add(melted([orb((0.045, 0.030, 0.050), (0.600 + dx, y - 0.060, 0.330 + dz), 9, 6) for dx, dz in ((0, 0), (0.040, 0.020), (-0.035, 0.028), (0.005, 0.050), (0.030, -0.030), (-0.028, -0.026))], 0.012, 300), "red", "matte", lift=0.12)  # yakasındaki karanfil
    p.add(placed(leaf(0.110, 0.050, 0.014, bend=0.01), (0.600, y - 0.050, 0.300), (0, 2.7, 0)), "green", "matte", lift=0.06)
    # Tek gözlük ve zinciri
    p.add(ring(0.212, 0.0170, (0.268, -0.296, 2.104), 28, (HALF, 0, 0.06), 7), "gold", lift=0.12)
    drop = curve([(0.472, -0.272, 2.050), (0.600, -0.250, 1.990), (0.745, -0.235, 1.800), (0.800, -0.150, 1.400), (0.785, -0.120, 0.950), (0.650, -0.150, 0.520)], 5)
    p.add(tube(drop, 0.0065, 5), "gold", lift=0.06)
    p.add(joined([orb(0.0135, q, 6, 4) for q in drop[::2]]), "gold", lift=0.16)

    jaw = Piece("mouth", (0, -FRONT, JAW), smooth=44, parent="voice_door_leaf")
    chin = [orb((0.400, 0.150, 0.175), (0, -0.115, 0.985), 18, 10), orb((0.190, 0.130, 0.120), (0, -0.200, 0.930), 14, 9)]
    for s in (1, -1):
        chin += [orb((0.130, 0.095, 0.170), (s * 0.360, -0.105, 1.080), 12, 8), orb((0.066, 0.050, 0.060), (s * 0.046, -0.305, 0.930), 9, 6)]
    jaw.add(_front(melted(chin, 0.022, 900)), skin, lift=0.08)
    jaw.add(wire([(-0.390, -0.160, 1.200), (-0.240, -0.222, 1.140), (0, -0.250, 1.118), (0.240, -0.222, 1.140), (0.390, -0.160, 1.200)], [0.020, 0.048, 0.058, 0.048, 0.020], 9, 5), "red_dark", "glaze", lift=0.12)
    jaw.add(orb((0.210, 0.070, 0.045), (0, -0.165, 1.150), 14, 8), "pink", "glaze", lift=0.04)
    return _finish("low", [p, jaw] + eyes)


def voice_door_high():
    """Operanın divası: boynuzlu miğferi, sarı örgüleri ve takma kirpikleriyle. İnce sesle konuşulunca açılır."""
    p = Piece("voice_door_leaf", (HINGE, 0, 0), smooth=44)
    _door(p, "teal", "gold")
    p.add(pearls(inset(ARCH, 0.040), 0.205, 0.0190, 0.112), "white", "glaze", lift=0.12)
    skin = "skin"
    face = [_egg([(0.900, 0.200, 0.070), (0.960, 0.310, 0.110), (1.100, 0.400, 0.135), (1.300, 0.462, 0.150), (1.500, 0.512, 0.156), (1.700, 0.552, 0.162), (1.900, 0.570, 0.166), (2.100, 0.566, 0.166), (2.300, 0.536, 0.160), (2.500, 0.470, 0.145), (2.600, 0.360, 0.100)], -0.030),
            wire([(0, -0.170, 2.220), (0, -0.225, 2.040), (0, -0.275, 1.900)], [0.040, 0.048, 0.056], 10, 5), orb((0.086, 0.078, 0.074), (0, -0.300, 1.862), 14, 9)]
    for s in (1, -1):
        face += [orb((0.050, 0.048, 0.042), (s * 0.074, -0.268, 1.846), 10, 7), orb((0.200, 0.092, 0.165), (s * 0.315, -0.160, 1.700), 16, 10),
                 ring(0.184, 0.030, (s * 0.255, -0.180, 2.100), 18, (HALF, 0, s * 0.10), 7)]
    face = _front(melted(face, 0.024, 2800))
    p.add(face, skin, "glaze", lift=0.10)
    on = Skin(face)
    eyes = []
    for side, x in (("left", 0.255), ("right", -0.255)):
        eyes += _eye(p, side, x, 2.100, -0.165, skin, "glaze", lashes=True, open_=0.70, lid="purple")
    for s in (1, -1):
        p.add(on.patch(s * 0.355, 1.722, 0.122, 0.096, turn=s * 0.20), "pink", "glaze", lift=0.04)
        p.add(on.line([(s * 0.095, 2.350), (s * 0.200, 2.392), (s * 0.340, 2.378), (s * 0.460, 2.285)], [0.010, 0.025, 0.021, 0.005], 0.012, 8), "wood", "matte", lift=-0.12)
    p.add(placed(orb((0.019, 0.012, 0.019), (0, 0, 0), 10, 6), on.at(0.300, 1.440)), "black", "glaze")
    # Ağız: küçük ve dolgun
    _throat(p, on, 0.262, 0.215, 1.175)
    p.add(wire([(-0.292, -0.166, 1.225), (-0.200, -0.222, 1.312), (-0.075, -0.250, 1.392), (0, -0.244, 1.352), (0.075, -0.250, 1.392), (0.200, -0.222, 1.312), (0.292, -0.166, 1.225)], [0.020, 0.050, 0.066, 0.054, 0.066, 0.050, 0.020], 9, 4), "red", "glaze", lift=0.12)
    _teeth(p, -0.182, 1.345, 4, 0.098, 0.078)
    # Miğfer
    rows = [(1.0, 2.500), (1.0, 2.560), (0.965, 2.660), (0.870, 2.780), (0.700, 2.880), (0.440, 2.950), (0.0, 2.975)]
    on_dome = lambda a, k, out=0.0: Vector((sin(a) * (rows[k][0] * 0.640 + out), -0.085 - cos(a) * (rows[k][0] * 0.190 + out), rows[k][1]))
    p.add(_front(turned(rows, 32, (0, -0.085, 0), squash=(0.640, 0.190))), "silver", lift=0.04)
    p.add(tube([on_dome(a, 0, 0.012) for a in (-1.75 + 3.5 * k / 26 for k in range(27))], [0.012] + [0.050] * 25 + [0.012], 9, squash=0.62), "gold", lift=0.06)
    for a in (-0.92, 0, 0.92):  # alnından ve şakaklarından tepeye çıkan kuşaklar
        p.add(wire([on_dome(a, k, 0.004) for k in range(1, 6)] + [Vector((0, -0.110, 2.978))], [0.040, 0.038, 0.036, 0.032, 0.026, 0.020] if not a else [0.026, 0.026, 0.025, 0.022, 0.018, 0.010], 8, 3), "gold", lift=0.06)
        p.add(joined([orb((0.015, 0.014, 0.015), on_dome(a, k, 0.026 if a else 0.040), 8, 4) for k in range(1, 5)]), "gold", lift=0.24)
    p.add(joined([orb((0.019, 0.016, 0.019), on_dome(a, 0, 0.044), 8, 4) for a in (-1.25, -1.0, -0.75, -0.5, 0.5, 0.75, 1.0, 1.25)]), "gold", lift=0.24)
    cabochon(p, "ruby", 0.062, (0, -0.318, 2.500), (HALF, 0, 0))
    for s in (1, -1):
        horn = [(s * 0.520, -0.130, 2.690), (s * 0.680, -0.180, 2.660), (s * 0.810, -0.200, 2.710), (s * 0.850, -0.205, 2.820), (s * 0.800, -0.200, 2.925)]
        p.add(wire(horn, [0.088, 0.086, 0.066, 0.042, 0.006], 11, 4), "cream", "glaze", lift=0.06)
        for t, r in ((0.40, 0.092), (0.62, 0.091)):
            p.add(ring(r, 0.016, Vector(horn[0]).lerp(Vector(horn[1]), t), 14, (0, HALF + s * 0.18, s * -0.30), 6), "gold", lift=0.10)
    # Perçem, örgüler, kurdeleler
    for s in (1, -1):
        for k, (x, z, out, low) in enumerate(((0.560, 2.330, 0.625, 1.980), (0.440, 2.390, 0.600, 2.130), (0.300, 2.430, 0.545, 2.270))):  # ortadan ayrılmış saç
            _hair(p, [(s * 0.015, -0.268 - 0.008 * k, 2.490), (s * (x - 0.170), -0.262 - 0.006 * k, 2.470 - 0.010 * (2 - k)), (s * x, -0.205 - 0.010 * k, z), (s * out, -0.150 - 0.010 * k, low)], [0.030, 0.050, 0.060, 0.008], "yellow", 2, lift=0.03 * k)
        _braid(p, [(s * 0.620, -0.120, 2.330), (s * 0.705, -0.155, 1.980), (s * 0.750, -0.165, 1.500), (s * 0.725, -0.175, 1.050), (s * 0.640, -0.190, 0.660)], 0.118, "yellow")
        _hair(p, [(s * 0.632, -0.190, 0.590), (s * 0.612, -0.200, 0.480), (s * 0.640, -0.195, 0.340)], [0.040, 0.070, 0.008], "yellow", 3)
        _bow(p, (s * 0.632, -0.262, 0.610), 0.062, "red")
    # Kürk yakalı pelerin, iki sıra inci, yakut broş
    y = -FRONT
    p.add(slab([(-0.880, 0.095), (0.880, 0.095), (0.880, 0.420), (0.620, 0.600), (0.330, 0.680), (-0.330, 0.680), (-0.620, 0.600), (-0.880, 0.420)], 0.056, (0, y - 0.010, 0)), "purple", "matte", lift=-0.02)
    for s in (1, -1):
        for k in range(4):
            p.add(wire([(s * (0.270 + 0.160 * k), y - 0.040, 0.500 - 0.020 * k), (s * (0.300 + 0.165 * k), y - 0.058, 0.300), (s * (0.310 + 0.170 * k), y - 0.046, 0.100)], [0.006, 0.026, 0.030], 7, 3), "purple", "matte", lift=0.06)
    fur = [(-0.830, 0.440), (-0.640, 0.565), (-0.450, 0.580), (-0.270, 0.485), (-0.110, 0.375), (0, 0.330), (0.110, 0.375), (0.270, 0.485), (0.450, 0.580), (0.640, 0.565), (0.830, 0.440)]
    tufts = curve([(x, y - 0.075, z) for x, z in fur], 2)
    p.add(_front(melted([orb((0.082 + 0.012 * (k % 2), 0.070, 0.088 - 0.010 * (k % 3)), q + Vector((0, 0, 0.012 * (k % 2))), 9, 6) for k, q in enumerate(tufts)], 0.022, 1100)), "white", "matte", lift=0.06)
    p.add(_front(joined([orb((0.018, 0.012, 0.030), (q.x + 0.012 * (k % 2), q.y - 0.066, q.z - 0.010), 7, 5) for k, q in enumerate(tufts) if k % 3 == 1])), "black", "matte")
    for drop, wide in ((0.150, 0.300), (0.245, 0.345)):
        line = curve([(sin(a) * wide, -0.125 - 0.075 * cos(a), 0.790 - drop * cos(a)) for a in (-1.45, -0.95, -0.45, 0, 0.45, 0.95, 1.45)], 3)
        p.add(joined([orb(0.026, q, 7, 4) for q in line]), "white", "glaze", lift=0.14)
    cabochon(p, "ruby", 0.050, (0, y - 0.132, 0.325), (HALF, 0, 0))
    p.add(joined([orb((0.018, 0.012, 0.018), (cos(a) * 0.088, y - 0.140, 0.325 + sin(a) * 0.088), 7, 4) for a in (2 * pi * k / 10 for k in range(10))]), "gold", lift=0.12)

    jaw = Piece("mouth", (0, -FRONT, JAW), smooth=44, parent="voice_door_leaf")
    jaw.add(_front(melted([orb((0.345, 0.150, 0.190), (0, -0.090, 1.010), 20, 12), orb((0.130, 0.100, 0.095), (0, -0.190, 0.975), 12, 8)] + [orb((0.120, 0.095, 0.130), (s * 0.245, -0.110, 1.085), 12, 8) for s in (1, -1)], 0.022, 800)), skin, "glaze", lift=0.10)
    jaw.add(wire([(-0.284, -0.168, 1.236), (-0.170, -0.228, 1.135), (0, -0.262, 1.090), (0.170, -0.228, 1.135), (0.284, -0.168, 1.236)], [0.020, 0.056, 0.080, 0.056, 0.020], 9, 5), "red", "glaze", lift=0.14)
    jaw.add(orb((0.165, 0.068, 0.045), (0, -0.165, 1.140), 14, 8), "pink", "glaze", lift=0.04)
    return _finish("high", [p, jaw] + eyes)


def voice_door_pirate():
    """Korsan kaptan: gemi aslanı gibi oyulmuş, halat çerçeveli. Kalın sesle konuşulunca açılır."""
    p = Piece("voice_door_leaf", (HINGE, 0, 0), smooth=44)
    _door(p, "wood", "wood_dark")
    p.add(placed(_rope(inset(ARCH, 0.044), 0.050, 0.300), (0, -0.118, 0)), "cream", "matte", lift=0.0)
    for x, z in ((-0.900, 0.105), (0.900, 0.105), (-0.900, 2.790), (0.900, 2.790)):  # halatı tutan demir kelepçeler
        p.add(placed(band([(0.064, -0.050), (0.080, -0.044), (0.080, 0.044), (0.064, 0.050)], 14), (x if z < 1 else x * 1.044, -0.112, 0.420 if z < 1 else 2.560)), "iron", lift=0.06)
    skin = "wood_light"
    face = [orb((0.600, 0.150, 0.560), (0, -0.060, 2.030), 22, 14), orb((0.530, 0.110, 0.470), (0, -0.050, 1.190), 20, 12), orb((0.170, 0.110, 0.360), (0.420, -0.060, 1.330), 12, 9), orb((0.170, 0.110, 0.360), (-0.420, -0.060, 1.330), 12, 9),
            wire([(0, -0.170, 2.280), (0, -0.265, 2.060), (0, -0.340, 1.900)], [0.080, 0.095, 0.120], 12, 5), orb((0.170, 0.145, 0.140), (0, -0.360, 1.840), 16, 10), ring(0.186, 0.040, (0.268, -0.185, 2.080), 18, (HALF, 0, 0.10), 7)]
    for s in (1, -1):
        face += [orb((0.090, 0.085, 0.078), (s * 0.145, -0.300, 1.815), 12, 8), orb((0.215, 0.140, 0.165), (s * 0.440, -0.135, 1.750), 14, 9), wire([(s * 0.080, -0.230, 2.290), (s * 0.270, -0.262, 2.345), (s * 0.480, -0.190, 2.290)], [0.050, 0.062, 0.045], 9, 3)]
    face = _front(melted(face, 0.024, 3000))
    p.add(face, skin, "glaze", lift=0.02)
    on = Skin(face)
    p.add(placed(orb((0.120, 0.050, 0.090), (0, 0, 0), 14, 8), (0, -0.462, 1.850)), "red", "glaze", lift=0.10)
    for s in (1, -1):
        p.add(_front(melted([orb((0.095, 0.070, 0.165), (s * 0.660, -0.080, 2.020), 12, 8), orb((0.058, 0.060, 0.075), (s * 0.640, -0.090, 1.870), 10, 7)], 0.018, 260)), skin, "glaze", lift=-0.02)
        p.add(wire([(s * 0.625, -0.150, 2.120), (s * 0.700, -0.158, 2.130), (s * 0.715, -0.158, 2.020), (s * 0.670, -0.155, 1.920)], [0.012, 0.020, 0.020, 0.010], 6, 4), skin, "glaze", lift=0.06)
    p.add(ring(0.088, 0.0170, (0.672, -0.178, 1.735), 18, (HALF, 0, 0.35), 7), "gold", lift=0.12)
    eyes = _eye(p, "left", 0.268, 2.080, -0.165, skin, "glaze")
    # Göz bandı: kabarık deri, dikişleri ve başı dolanan kayışı
    c = Vector((-0.268, -0.205, 2.070))
    p.add(placed(orb((0.215, 0.075, 0.190), (0, 0, 0), 20, 10), c, (0, 0, -0.10)), "black", "matte", lift=0.06)
    p.add(joined([placed(orb((0.020, 0.008, 0.008), (0, 0, 0), 6, 4), c + Vector((cos(a) * 0.168, -0.050, sin(a) * 0.146)), (0, -a + 0.5, 0)) for a in (2 * pi * k / 14 for k in range(14))]), "cream", "matte", lift=0.05)
    for strap in ([(-0.605, 1.950), (-0.520, 1.975), (-0.400, 2.010)], [(-0.150, 2.170), (-0.040, 2.255), (0.110, 2.345), (0.280, 2.430)]):
        p.add(on.line(strap, 0.026, 0.004, 8, 4, squash=0.45), "black", "matte", lift=0.10)
    # Yanağında dikişli yara
    p.add(on.line([(0.385, 1.845), (0.450, 1.765), (0.525, 1.690)], [0.004, 0.013, 0.004], 0.002), "red_dark", "matte", lift=0.05)
    for x, z in ((0.412, 1.812), (0.456, 1.758), (0.500, 1.713)):
        p.add(on.line([(x - 0.030, z - 0.022), (x, z), (x + 0.030, z + 0.022)], [0.005, 0.008, 0.005], 0.010, 5, 2), "black", "matte", lift=0.10)
    # Kaş, bıyık, şakaklardan inen sakal
    red = "orange"
    _hair(p, [(0.055, -0.300, 2.250), (0.130, -0.330, 2.320), (0.290, -0.345, 2.390), (0.440, -0.290, 2.390), (0.580, -0.190, 2.290)], [0.012, 0.056, 0.070, 0.056, 0.010], red, 3, lift=-0.10)
    _hair(p, [(-0.055, -0.300, 2.250), (-0.130, -0.325, 2.310), (-0.290, -0.330, 2.350), (-0.440, -0.275, 2.330), (-0.580, -0.185, 2.220)], [0.012, 0.050, 0.062, 0.050, 0.010], red, 3, lift=-0.10)
    for s in (1, -1):
        _hair(p, [(s * 0.012, -0.340, 1.672), (s * 0.070, -0.372, 1.630), (s * 0.210, -0.380, 1.560), (s * 0.400, -0.320, 1.480), (s * 0.560, -0.235, 1.420), (s * 0.680, -0.190, 1.500), (s * 0.670, -0.185, 1.590)], [0.024, 0.094, 0.128, 0.110, 0.072, 0.040, 0.008], red, 4, lift=-0.10)
        for k, (x, z0, z1, r) in enumerate(((0.610, 1.900, 1.240, 0.072), (0.545, 1.560, 1.020, 0.080), (0.650, 1.640, 1.080, 0.060))):
            _hair(p, [(s * x, -0.110, z0), (s * (x + 0.030), -0.160, (z0 + z1) / 2 + 0.04), (s * (x - 0.010), -0.160, z1)], [0.030, r, 0.010], red, 2, lift=-0.12 + 0.03 * k)
    # Ağız
    _throat(p, on)
    p.add(wire([(-0.405, -0.150, 1.185), (-0.250, -0.215, 1.300), (0, -0.240, 1.345), (0.250, -0.215, 1.300), (0.405, -0.150, 1.185)], [0.020, 0.040, 0.044, 0.040, 0.020], 9, 5), "red_dark", "glaze", lift=0.10)
    _teeth(p, -0.182, 1.325, 6, gold=4, gone=2)
    # Başörtüsü ve üç köşeli şapka
    p.add(_front(melted([orb((0.640, 0.165, 0.230), (0, -0.075, 2.560), 20, 10), orb((0.600, 0.140, 0.260), (0, -0.060, 2.620), 18, 10)], 0.028, 420)), "red", "matte", lift=0.02)
    p.add(wire([(-0.625, -0.150, 2.470), (-0.420, -0.215, 2.425), (0, -0.255, 2.405), (0.420, -0.215, 2.425), (0.625, -0.150, 2.470)], [0.030, 0.034, 0.036, 0.034, 0.030], 8, 4), "red", "matte", lift=0.10)
    for x, z in ((-0.500, 2.505), (-0.330, 2.475), (-0.155, 2.492), (0.020, 2.470), (0.190, 2.492), (0.360, 2.475), (0.520, 2.505)):
        p.add(placed(orb((0.026, 0.010, 0.026), (0, 0, 0), 9, 4), (x, -0.075 - 0.170 * (1 - (x / 0.655) ** 2) ** 0.5 - 0.004, z), (0, 0, x * 0.8)), "white", "matte", lift=0.10)
    for k, (dx, dz) in enumerate(((-0.150, -0.230), (-0.060, -0.290))):  # başörtüsünün uçları
        p.add(placed(leaf(0.300, 0.130, 0.030, bend=0.030), (-0.660, -0.150, 2.470), (0, pi + 0.45 - 0.42 * k, 0)), "red", "matte", lift=0.06 - 0.08 * k)
    p.add(orb((0.055, 0.050, 0.055), (-0.655, -0.165, 2.470), 10, 7), "red", "matte", lift=0.12)
    arc = lambda x: 1 - (x / 0.900) ** 2
    low, high = lambda x: 2.565 + 0.240 * (abs(x) / 0.86) ** 2.6, lambda x: 2.800 + 0.170 * max(1 - abs(x) / 0.62, 0) ** 1.2 + 0.045 * (abs(x) / 0.86) ** 3
    front = lambda x, t: -0.110 - 0.200 * max(arc(x), 0) ** 0.7 - 0.050 * t * (1 - abs(x))
    p.add(_front(melted([orb((0.500, 0.150, 0.230), (0, -0.075, 2.765), 18, 10)], 0.030, 260)), "black", "matte", lift=-0.10)
    p.add(_shield(low, high, front, 0.055, 22, 3, 0.860), "black", "matte", lift=0.02)
    edge = [(x, front(x, 1.0) + 0.012, high(x) + 0.004) for x in (-0.855 + 1.71 * k / 24 for k in range(25))]
    p.add(tube(edge, 0.021, 7), "gold", lift=0.06)
    # Kuru kafa ve çapraz kemikler
    for s in (1, -1):
        a, b = Vector((s * -0.165, -0.372, 2.655)), Vector((s * 0.165, -0.372, 2.800))
        bone = [wire([a, b], 0.017, 7, 2)] + [orb((0.027, 0.020, 0.027), q + Vector((dx, 0, dz)), 8, 5) for q, dx, dz in ((a, 0.010 * s, -0.022), (a, -0.022 * s, 0.012), (b, -0.010 * s, 0.022), (b, 0.022 * s, -0.012))]
        p.add(joined(bone), "white", "glaze", lift=0.02)
    skull = melted([orb((0.092, 0.050, 0.082), (0, -0.395, 2.785), 14, 9), orb((0.052, 0.040, 0.045), (0, -0.400, 2.705), 10, 7)], 0.010, 420)
    p.add(skull, "white", "glaze", lift=0.12)
    p.add(joined([orb((0.024, 0.014, 0.027), (s * 0.038, -0.438, 2.778), 9, 6) for s in (1, -1)] + [orb((0.010, 0.010, 0.014), (0, -0.444, 2.738), 6, 4)]), "black", "matte")
    p.add(joined([box((0.004, 0.010, 0.030), (x, -0.438, 2.690), 0) for x in (-0.018, 0, 0.018)]), "black", "matte")
    # Çizgili gömlek, lacivert ceket, sırmalı düğmeler
    y = -FRONT
    for k in range(6):
        p.add(slab([(-0.470, 0.098 + 0.085 * k), (0.470, 0.098 + 0.085 * k), (0.470, 0.183 + 0.085 * k), (-0.470, 0.183 + 0.085 * k)], 0.040, (0, y - 0.004, 0)), "blue_dark" if k % 2 else "white", "matte", lift=0.06)
    for s in (1, -1):
        p.add(slab([(s * 0.300, 0.095), (s * 0.880, 0.095), (s * 0.880, 0.480), (s * 0.620, 0.660), (s * 0.420, 0.640)][::s], 0.060, (0, y - 0.016, 0)), "blue_dark", "matte", lift=0.0)
        p.add(slab([(s * 0.304, 0.099), (s * 0.440, 0.099), (s * 0.560, 0.480), (s * 0.424, 0.640)][::s], 0.026, (0, y - 0.054, 0)), "red", "matte", lift=0.0)
        p.add(tube([(s * 0.446, y - 0.066, 0.100), (s * 0.566, y - 0.066, 0.480), (s * 0.424, y - 0.066, 0.645)], 0.012, 6), "gold", lift=0.08)
        for z in (0.170, 0.290, 0.410):
            p.add(orb((0.030, 0.018, 0.030), (s * (0.590 + (z - 0.17) * 0.32), y - 0.052, z), 10, 6), "gold", lift=0.14)
        p.add(placed(orb((0.150, 0.050, 0.046), (0, 0, 0), 14, 8), (s * 0.765, y - 0.062, 0.560), (0, s * 0.42, 0)), "gold", lift=0.10)
        for k in range(7):  # apoletin püskülleri
            q = Vector((s * (0.655 + 0.036 * k), y - 0.074, 0.590 - 0.016 * k))
            p.add(wire([q, q + Vector((s * 0.004, -0.012, -0.060)), q + Vector((0, -0.004, -0.125))], [0.017, 0.018, 0.013], 6, 2), "gold", lift=0.02 + 0.05 * (k % 2))

    jaw = Piece("mouth", (0, -FRONT, JAW), smooth=44, parent="voice_door_leaf")
    jaw.add(_front(melted([orb((0.400, 0.150, 0.175), (0, -0.115, 0.985), 18, 10), orb((0.130, 0.095, 0.170), (0.360, -0.105, 1.080), 12, 8), orb((0.130, 0.095, 0.170), (-0.360, -0.105, 1.080), 12, 8)], 0.026, 420)), skin, "glaze", lift=0.02)
    jaw.add(wire([(-0.390, -0.160, 1.200), (-0.240, -0.222, 1.140), (0, -0.250, 1.118), (0.240, -0.222, 1.140), (0.390, -0.160, 1.200)], [0.020, 0.044, 0.052, 0.044, 0.020], 9, 5), "red_dark", "glaze", lift=0.12)
    jaw.add(orb((0.210, 0.070, 0.045), (0, -0.165, 1.150), 14, 8), "pink", "glaze", lift=0.04)
    for row, (z0, long, out, r, count) in enumerate(((0.960, 0.640, 0.215, 0.090, 7), (1.060, 0.440, 0.270, 0.086, 6))):  # gür sakal
        for k in range(count):
            u = (k - (count - 1) / 2) / ((count - 1) / 2)
            x = u * (0.420 if row == 0 else 0.330)
            z1 = z0 - long * (1 - 0.42 * u * u)
            sway = 0.050 * (1 if k % 2 else -1)
            _hair(jaw, [(x, -out + 0.075 * u * u + 0.050, z0 + 0.040 * u * u + 0.020), (x, -out + 0.075 * u * u - 0.010, z0 + 0.040 * u * u - 0.030), (x * 1.08 + sway * 0.5, -out - 0.055 + 0.060 * u * u, z0 - (z0 - z1) * 0.40), (x * 0.96 - sway * 0.4, -out - 0.030 + 0.050 * u * u, z0 - (z0 - z1) * 0.74), (x * 0.82 + sway, -out + 0.010, z1)], [0.006, r * 0.80, r, r * 0.72, 0.008], red, 2, lift=-0.12 + 0.03 * (k % 3) + 0.03 * row, steps=3)
    for s in (1, -1):  # iki ince örgü, uçlarında boncuk
        _braid(jaw, [(s * 0.200, -0.350, 0.860), (s * 0.235, -0.345, 0.640), (s * 0.215, -0.315, 0.420)], 0.046, red, 0.30, lift=0.02)
        jaw.add(placed(band([(0.022, -0.026), (0.040, -0.024), (0.044, 0), (0.040, 0.024), (0.022, 0.026)], 12), (s * 0.214, -0.314, 0.375)), "gold", lift=0.10)
        _hair(jaw, [(s * 0.214, -0.314, 0.370), (s * 0.222, -0.318, 0.320), (s * 0.210, -0.312, 0.265)], [0.018, 0.028, 0.004], red, 2, lift=0.0)
    return _finish("pirate", [p, jaw] + eyes)


CATALOG = {"obstacles": {"voice_door_low": voice_door_low, "voice_door_high": voice_door_high, "voice_door_pirate": voice_door_pirate}}
