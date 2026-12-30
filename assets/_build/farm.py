"""Çiftlik eşyası: ipli saman balyası, budaklı çit, şato sahibine benzeyen korkuluk, içinde elma yüzen yalak."""
import random
from math import cos, pi, sin

from gilding import HALF, Piece, Vector, box, curve, finish, leaf, orb, placed, ring, slab, tube, turned, wire
from hideaways import cloth
from shelf_friends import apple

STRAW = ("yellow", "gold", "yellow", "gold", "cream")


def _straw(p, dice, at, way, long, thick=0.0085, bend=0.25):
    """Fırlamış saman sapı."""
    at, way = Vector(at), Vector(way).normalized()
    side = way.orthogonal().normalized() * dice.uniform(-bend, bend) * long
    p.add(tube([at, at + way * long * 0.5 + side * 0.4, at + way * long + side], [thick, thick * 0.9, thick * 0.5], 4), dice.choice(STRAW), "matte", lift=dice.uniform(-0.08, 0.14))


def _strand(p, a, b, out, across, wide, high, lift, color="yellow"):
    """Yüzeye yatık saman tutamı: ortası kabarık şerit."""
    a, b, out, across = Vector(a), Vector(b), Vector(out), Vector(across)
    verts, ways = [], []
    for t in (0.0, 0.22, 0.78, 1.0):
        q, g = a.lerp(b, t), 0.35 if t in (0.0, 1.0) else 1.0
        for u, h in ((-0.5, -0.004), (0.0, high * g), (0.5, -0.004)):
            verts.append(q + across * wide * u + out * h)
            ways.append((out + across * u * 1.7).normalized())
    flip = (b - a).cross(across).dot(out) < 0
    faces = [[k * 3 + j, k * 3 + j + 1, k * 3 + j + 4, k * 3 + j + 3] for k in range(3) for j in range(2)]
    p.add((verts, faces if flip else [f[::-1] for f in faces], ways), color, "matte", lift=lift)


def hay_bale():
    """1,1 m'lik balya; üstü 0,57 m'de düzdür, üst üste konur."""
    p, dice = Piece("hay_bale", smooth=40), random.Random(3)
    deep, low, high = 0.318, 0.012, 0.548
    p.add(box((1.050, 2 * deep - 0.024, high - low - 0.020), (0, 0, (low + high) / 2), 0.034), "gold", "matte", lift=-0.30)

    def lay(face, a, b, u, wide, lean, up, lift, color="yellow"):
        """Yüzde saman tutamı: u yüzün enindeki yer (0..1), lean iki ucunun farkı, up yüzden yüksekliği."""
        ends = []
        for x, v in ((a, u - lean), (b, u + lean)):
            v = min(0.985, max(0.015, v))
            bow = abs(2 * v - 1) ** 7 * 0.030
            if face in ("front", "back"):
                s = -1 if face == "front" else 1
                ends.append((x, s * (deep + up - bow), low + (high - low) * v))
            else:
                s = 1 if face == "top" else -1
                ends.append((x, -deep + 2 * deep * v, (high if s > 0 else low) + s * (up - bow * 0.7)))
        roll = (2 * u - 1) ** 5 * 0.7
        out, across = (Vector((0, s, roll)), Vector((0, -roll * s, 1))) if face in ("front", "back") else (Vector((0, roll, s)), Vector((0, 1, -roll * s)))
        _strand(p, *ends, out.normalized(), across.normalized(), wide, wide * 0.36 if face != "bottom" else 0.004, lift, color)

    for a, b in ((-0.540, -0.264), (-0.256, 0.256), (0.264, 0.540)):  # ipler arasında kabaran sıralar
        for face, count in (("front", 15), ("back", 15), ("top", 17), ("bottom", 4)):
            for k in range(count):
                u, cut = (k + 0.5 + dice.uniform(-0.22, 0.22)) / count, a + (b - a) * dice.uniform(0.3, 0.7)
                wide = 0.60 / count * dice.uniform(1.05, 1.65)
                for x, y in ((a, cut + 0.03), (cut - 0.03, b)):
                    lay(face, x, y, u + dice.uniform(-0.012, 0.012), wide, dice.uniform(-0.022, 0.022), dice.uniform(-0.004, 0.003), dice.uniform(-0.20, 0.06), dice.choice(("yellow", "gold")))
        for _ in range(int(105 * (b - a))):  # aralarından sıyrılan tek saplar
            long = min(dice.uniform(0.10, 0.30), (b - a) * 0.9)
            x, face = dice.uniform(a + long / 2, b - long / 2), dice.choice(("front", "front", "back", "back", "top"))
            lay(face, x - long / 2, x + long / 2, dice.uniform(0.08, 0.92), dice.uniform(0.010, 0.015), dice.uniform(-0.07, 0.07), 0.0075, dice.uniform(0.0, 0.22), dice.choice(("yellow", "yellow", "yellow", "yellow", "cream")))
    for s in (1, -1):  # kesik uçlar
        for k in range(104):
            u, v = (k % 13 + 0.5 * (k // 13 % 2) + dice.uniform(0.1, 0.4)) / 13, (k // 13 + dice.uniform(0.3, 0.7)) / 8
            y, z, r = 0.588 * (u - 0.5), 0.022 + 0.505 * v, dice.uniform(0.0215, 0.0290)
            y, z = y * (1 - 0.10 * abs(2 * v - 1) ** 5), z - 0.018 * max(2 * v - 1, 0) ** 3 * abs(2 * u - 1) ** 3
            p.add(placed(turned([(r, 0), (r * 0.94, 0.020 + dice.uniform(0, 0.016)), (0, 0.012)], 6), (s * 0.512, y, z), (dice.uniform(0, 1), s * HALF, 0)), dice.choice(("yellow", "gold")), "matte", lift=dice.uniform(-0.22, 0.10))
    for x in (-0.260, 0.260):  # gömülü iki ip, düğümü üstte
        edge = [(-0.324, 0.030), (-0.324, 0.515), (-0.296, 0.548), (0.296, 0.548), (0.324, 0.515), (0.324, 0.030), (0.296, 0.008), (-0.296, 0.008)]
        for off in (-0.0085, 0.0085):
            p.add(tube([(x + off, a, b) for a, b in edge], 0.0098, 6, closed=True), "leather", "matte", lift=0.04 if off > 0 else -0.08)
        p.add(orb((0.026, 0.021, 0.017), (x, -0.06, 0.552), 9, 6), "leather", "matte", lift=0.06)
        for s in (1, -1):
            p.add(wire([(x, -0.06, 0.553), (x + s * 0.040, -0.077, 0.564), (x + s * 0.074, -0.114, 0.561)], [0.0090, 0.0080, 0.0070], 5, 2), "leather", "matte", lift=0.10)
    for _ in range(26):
        side = dice.choice(((0, -1, 0.3), (0, 1, 0.3), (0, -1, -0.2), (0, 1, -0.2), (1, 0, 0), (-1, 0, 0)))
        at = (dice.uniform(-0.50, 0.50), side[1] * 0.318, dice.uniform(0.06, 0.44)) if side[0] == 0 else (side[0] * 0.515, dice.uniform(-0.26, 0.26), dice.uniform(0.06, 0.46))
        _straw(p, dice, at, (side[0] + dice.uniform(-0.9, 0.9), side[1] + dice.uniform(-0.6, 0.6), side[2] + dice.uniform(-0.5, 0.3)), dice.uniform(0.045, 0.075), 0.0065)
    return finish([p], (1.100, 0.570, 0.736), reach=0.10)


def _plank(p, a, b, tall, thick, color, dice, lift=0.0):
    """İki ucu hafif çentikli tahta."""
    a, b = Vector(a), Vector(b)
    n = 6
    rows = []
    for k in range(n + 1):
        t = k / n
        q = a.lerp(b, t) + Vector((0, 0, 0.006 * sin(5.1 * t + a.z * 9)))
        h = tall * (1 + 0.05 * sin(7.3 * t + a.z * 5)) / 2 * (0.94 if k in (0, n) else 1)
        w = thick / 2
        rows.append([q + Vector((0, -w, -h + 0.008)), q + Vector((0, -w, h - 0.008)), q + Vector((0, -w + 0.007, h)), q + Vector((0, w - 0.007, h)), q + Vector((0, w, h - 0.008)), q + Vector((0, w, -h + 0.008)), q + Vector((0, w - 0.007, -h)), q + Vector((0, -w + 0.007, -h))])
    verts = [v for row in rows for v in row]
    faces = [[i * 8 + j, i * 8 + (j + 1) % 8, (i + 1) * 8 + (j + 1) % 8, (i + 1) * 8 + j] for i in range(n) for j in range(8)] + [list(range(8))[::-1], list(range(n * 8, n * 8 + 8))]
    p.add((verts, faces), color, "matte", lift=lift)


def _snail(p, at):
    put = lambda shape: placed(shape, at)
    p.add(put(wire([(-0.052, -0.004, 0), (0, 0, 0.004), (0.044, 0.002, 0), (0.066, 0.004, 0.018)], [0.007, 0.0135, 0.0130, 0.0105], 8, 3)), "cream", "matte", lift=0.0)
    p.add(put(placed(turned([(0, -0.014), (0.016, -0.0125), (0.0285, 0), (0.016, 0.0125), (0, 0.014)], 14), (-0.006, 0, 0.030), (HALF, 0, 0))), "orange", "matte", lift=0.0)
    for s in (1, -1):
        p.add(put(ring(0.0150, 0.0032, (-0.006, s * 0.0125, 0.030), 12, (HALF, 0, 0), 5)), "wood_dark", "matte", lift=0.05)
        p.add(put(wire([(0.066, 0.004 + s * 0.004, 0.022), (0.074, 0.004 + s * 0.008, 0.040)], [0.0022, 0.0018], 4, 1)), "cream", "matte", lift=0.0)
        p.add(put(orb(0.0036, (0.074, 0.004 + s * 0.008, 0.042), 6, 4)), "black", "glaze", lift=-0.1)


def fence(name="fence", seed=6, mended=False, snail=False):
    """2 m'lik çiftlik çiti; yan yana dizilir. Eşlerinden birinin kırık tahtası iple sarılı, ötekinin direğinde salyangoz var."""
    p, dice = Piece(name, smooth=38), random.Random(seed)
    for x, top in ((-0.930, 1.040), (0.0, 1.060)):
        bark = turned([(0.066, 0.0), (0.071, 0.060), (0.063, 0.400), (0.066, 0.800), (0.061, top - 0.050), (0.050, top - 0.012), (0, top)], 12, (x, 0, 0), wave=lambda a, r, z, k: (r * (1 + 0.045 * sin(4 * a + 1.7 * k)), z))
        p.add(bark, "wood", "matte", lift=-0.04)
        p.add(ring(0.0640, 0.0062, (x, 0, 0.900), 14, tube_sides=5), "leather", "matte", lift=0.05)
        p.add(ring(0.0640, 0.0062, (x, 0, 0.913), 14, tube_sides=5), "leather", "matte", lift=-0.05)
        p.add(orb((0.0170, 0.0060, 0.0230), (x + 0.012, -0.0610, 0.555), 10, 6), "wood_dark", "matte", lift=-0.10)   # budak
        for k in range(5):
            a = dice.uniform(0, 2 * pi)
            p.add(placed(leaf(dice.uniform(0.10, 0.19), 0.030, 0.007, bend=0.03), (x + cos(a) * 0.070, sin(a) * 0.055, 0), (0.35, 0, a + HALF)), "green", "matte", lift=dice.uniform(-0.10, 0.10))
    for z, slope in ((0.380, 0.014), (0.760, -0.016)):
        _plank(p, (-1.000, -0.078, z - slope), (0.0, -0.078, z), 0.130, 0.036, "wood_light", dice, -0.06)
        if mended and z > 0.5:
            _plank(p, (0.0, -0.078, z), (0.560, -0.074, z - 0.052), 0.122, 0.034, "wood_light", dice, 0.04)
            _plank(p, (0.440, -0.082, z - 0.038), (1.000, -0.078, z - slope), 0.118, 0.034, "wood_light", dice, -0.12)
            for k in range(6):
                p.add(ring(0.074, 0.0088, (0.452 + 0.0165 * k, -0.078, z - 0.044), 16, (0, HALF + 0.05 * (-1) ** k, 0), 5, squash=(1.0, 0.44)), "leather", "matte", lift=(0.10, -0.06)[k % 2])
            p.add(wire([(0.500, -0.112, z - 0.050), (0.512, -0.120, z - 0.090), (0.494, -0.116, z - 0.140)], [0.0085, 0.0080, 0.0090], 5, 2), "leather", "matte", lift=0.10)
        else:
            _plank(p, (0.0, -0.078, z), (1.000, -0.078, z - slope), 0.122, 0.036, "wood_light", dice, 0.04)
        for x in (-0.952, -0.908, -0.024, 0.024):
            p.add(orb((0.0090, 0.0050, 0.0090), (x, -0.0970, z + dice.uniform(-0.03, 0.03)), 8, 4), "iron", lift=0.10)
    if snail:
        _snail(p, (0, 0, 1.066))
    return finish([p], (2.001, 1.118 if snail else 1.060, 0.165), reach=0.12)


def trough():
    """Yalak: çakma tahtadan, demir kuşaklı; suyunda bir elma ve yaprak yüzer."""
    p, dice = Piece("trough", smooth=40), random.Random(4)
    for s in (1, -1):  # çapraz ayaklar
        for t in (1, -1):
            p.add(tube([(s * 0.560, t * 0.245, 0.0), (s * 0.560, -t * 0.170, 0.300)], 0.034, 4), "wood_dark", "matte", lift=0.0)
        end = [(-0.150, 0.095), (0.150, 0.095), (0.275, 0.470), (0.215, 0.482), (-0.215, 0.482), (-0.275, 0.470)]
        p.add(placed(slab(end, 0.048), (s * 0.745, 0, 0), (0, 0, HALF)), "wood", "matte", lift=0.0)
        for h in (0.200, 0.330):
            wide = 0.168 + 0.32 * (h - 0.095)
            p.add(box((0.012, wide * 1.85, 0.026), (s * 0.774, 0, h), 0.004), "wood_dark", "matte", lift=0.0)
    p.add(box((1.470, 0.320, 0.040), (0, 0, 0.119), 0.006), "wood_dark", "matte", lift=0.0)
    for s in (1, -1):
        for k in range(3):
            h = 0.165 + 0.115 * k
            p.add(box((1.500, 0.040, 0.111), (0, s * (0.168 + 0.32 * (h - 0.095)), h), 0.009, (-s * 0.31, 0, dice.uniform(-0.004, 0.004))), ("wood_light", "wood")[k % 2], "matte", lift=dice.uniform(-0.08, 0.06))
        for x in (-0.420, 0.420):  # kuşak
            p.add(tube([(x, s * 0.030, 0.088), (x, s * 0.176, 0.092), (x, s * 0.293, 0.446), (x, s * 0.262, 0.458), (x, s * 0.236, 0.440)], [0.014, 0.016, 0.016, 0.014, 0.010], 4, 1.0), "iron", lift=0.06)
            for h in (0.160, 0.280, 0.400):
                p.add(orb((0.012, 0.009, 0.012), (x, s * (0.203 + 0.32 * (h - 0.095)), h), 8, 5), "iron", lift=0.18)
    p.add(box((1.450, 0.470, 0.008), (0, 0, 0.402), 0), "blue", "glaze", tones=lambda v, t, way: 0.62)
    for x, r in ((-0.300, 0.085), (0.330, 0.070), (0.330, 0.120)):
        p.add(ring(r, 0.0042, (x, 0.02 if x < 0 else -0.03, 0.4062), 22, tube_sides=4, squash=(1.2, 1)), "blue", "glaze", tones=lambda v, t, way: 0.90)
    apple(p, (-0.300, 0.020, 0.372))
    p.add(placed(leaf(0.090, 0.050, 0.008, bend=0.010), (0.300, -0.03, 0.412), (-HALF, 0, 0.6)), "green", "matte", lift=0.10)
    return finish([p], (1.570, 0.490, 0.592), reach=0.12)


def scarecrow():
    """Şato sahibine benzeyen korkuluk: takkesi, bıyığı, yamalı geceliği var. Kolunda bir karga oturur."""
    p, dice = Piece("scarecrow", smooth=46), random.Random(8)
    p.add(turned([(0.046, 0.030), (0.042, 0.300), (0.040, 1.500)], 10, wave=lambda a, r, z, k: (r * (1 + 0.06 * sin(3 * a + k)), z)), "wood_dark", "matte", lift=0.04)
    p.add(placed(turned([(0.030, 0), (0.036, 0.020), (0.032, 0.750), (0.036, 1.440), (0.030, 1.460)], 9), (-0.730, 0, 1.340), (0, HALF, 0)), "wood_dark", "matte", lift=0.04)
    for turn in (0.25, 0.25 + HALF):  # çakma ayak
        p.add(box((0.520, 0.075, 0.044 if turn < 1 else 0.040), (0, 0, 0.022 if turn < 1 else 0.064), 0.008, (0, 0, turn)), "wood", "matte", lift=(0.04, -0.06)[turn > 1])
        for s in (1, -1):
            way = Vector((cos(turn), sin(turn), 0)) * s
            p.add(tube([tuple(way * 0.200 + Vector((0, 0, 0.060))), tuple(way * 0.030 + Vector((0, 0, 0.300)))], 0.019, 4), "wood", "matte", lift=-0.02)
            p.add(orb((0.0085, 0.0085, 0.0050), tuple(way * 0.232 + Vector((0, 0, 0.0445 if turn < 1 else 0.0845))), 8, 4), "iron", lift=0.10)
    # Gecelik: çizgili, eteği dalgalı, saman taşar
    def folds(a, r, z, k):
        g = max(1 - (z - 0.560) / 0.6, 0)
        return (r * (1 + 0.075 * g * cos(7 * a)), z + 0.030 * g * cos(7 * a + 0.6) * (1 if z < 0.62 else 0))

    robe = [(0.300, 0.590), (0.352, 0.560), (0.345, 0.600), (0.318, 0.760), (0.282, 0.920), (0.256, 1.080), (0.242, 1.220), (0.225, 1.330), (0.170, 1.420), (0.096, 1.462), (0.070, 1.460)]
    p.add(turned(robe, 42, squash=(1, 0.72), wave=folds), "white", "matte", lift=0.04)
    for z, r in ((0.655, 0.3385), (0.700, 0.3295)):
        p.add(tube([tuple(Vector((cos(a) * folds(a, r, z, 3)[0], sin(a) * folds(a, r, z, 3)[0] * 0.72, z))) for a in (2 * pi * k / 42 for k in range(42))], 0.0080, 5, closed=True), "blue", "matte", lift=0.0)
    for k in range(24):
        a = 2 * pi * k / 24 + dice.uniform(-0.1, 0.1)
        _straw(p, dice, (cos(a) * 0.29, sin(a) * 0.20, 0.600), (cos(a) * 0.35, sin(a) * 0.30, -1), dice.uniform(0.09, 0.17), 0.010)
    for x, z in ((0.0, 1.300), (0.0, 1.200), (0.0, 1.100)):  # düğmeler
        y = -0.72 * (0.225 + (1.330 - z) * 0.155) - 0.004
        p.add(placed(turned([(0.0200, 0), (0.0205, 0.006), (0.0130, 0.009), (0, 0.008)], 12), (x, y, z), (HALF, 0, 0)), ("red", "wood_light", "blue")[int(z * 10) % 3], "matte", lift=0.06)
    patch = [[(0.110 + 0.110 * u, -0.72 * sqrt_(0.292, 0.110 + 0.110 * u) - 0.010, 0.850 + 0.120 * v) for u in (0, 0.33, 0.66, 1)] for v in (1, 0.5, 0)]
    p.add(cloth(patch, (0, 0.006, 0)), "red", "matte", lift=0.04)
    rim = [patch[0][0], patch[0][3], patch[2][3], patch[2][0]]
    for a, b in zip(rim, rim[1:] + rim[:1]):  # dikişler
        for t in (0.2, 0.5, 0.8):
            q = Vector(a).lerp(Vector(b), t) + Vector((0, -0.004, 0))
            side = (Vector(b) - Vector(a)).normalized().cross(Vector((0, 1, 0))) * 0.012
            p.add(tube([q - side, q + side], 0.0030, 4), "cream", "matte", lift=0.10)
    for s in (1, -1):  # kollar, saman eller
        p.add(turned([(0.070, 0), (0.098, 0.030), (0.094, 0.200), (0.106, 0.380), (0.124, 0.440), (0.116, 0.446), (0.060, 0.400)], 18, (s * 0.165, 0, 1.340), (0, s * HALF, 0), wave=lambda a, r, z, k: (r * (1 + (0.06 * cos(5 * a) if k > 2 else 0.03 * cos(3 * a + k))), z)), "white", "matte", lift=0.04)
        p.add(ring(0.1140, 0.0080, (s * 0.560, 0, 1.340), 18, (0, HALF, 0), 5), "blue", "matte", lift=0.0)
        for k in range(11):
            a = 2 * pi * k / 11
            r = 0.020 + 0.022 * (k % 3) / 2
            _straw(p, dice, (s * 0.570, cos(a) * r, 1.340 + sin(a) * r), (s, cos(a) * 0.42, sin(a) * 0.42 - 0.10), dice.uniform(0.13, 0.20), 0.0110, 0.12)
        for k in range(7):  # yakadan taşan saman
            a = pi * (0.5 + s * (k + 0.5) / 7)
            _straw(p, dice, (cos(a) * 0.07, sin(a) * 0.06, 1.455), (cos(a), sin(a) - 0.2, 0.15), dice.uniform(0.07, 0.12), 0.0090)
    # Çuvaldan baş: düğme gözler, dikiş ağız, saman bıyık, havuç burun
    p.add(turned([(0.060, -0.200), (0.120, -0.190), (0.092, -0.165), (0.150, -0.120), (0.196, -0.030), (0.200, 0.050), (0.166, 0.150), (0.090, 0.205), (0, 0.215)], 24, (0, 0, 1.640), squash=(1, 0.96), wave=lambda a, r, z, k: (r * (1 + (0.05 * cos(8 * a) if k < 3 else 0)), z)), "cream", "matte", lift=-0.10)
    p.add(ring(0.0960, 0.0145, (0, 0, 1.474), 18, tube_sides=6), "leather", "matte", lift=0.06)
    for s in (1, -1):
        spot = Vector((s * 0.076, -0.1800, 1.680))
        p.add(placed(turned([(0.0310, 0), (0.0320, 0.007), (0.0240, 0.011), (0, 0.009)], 14), tuple(spot), (HALF - 0.05, 0, s * 0.36)), "black" if s > 0 else "blue_dark", "glaze", lift=0.06)
        for a in (HALF / 2, -HALF / 2):
            p.add(placed(box((0.026, 0.004, 0.0045), (0, 0, 0), 0), tuple(spot + Vector((s * 0.004, -0.0125, 0))), (0, a, s * 0.36)), "cream", "matte", lift=0.12)
        p.add(tube([(s * 0.040, -0.1960, 1.735), (s * 0.085, -0.1840, 1.752), (s * 0.128, -0.1560, 1.738)], [0.008, 0.013, 0.005], 6), "yellow", "matte", lift=-0.10)
        for k in range(9):  # bıyık
            t = k / 8
            p.add(wire([(s * 0.006, -0.1960 - 0.0016 * (k * 4 % 9), 1.584 + 0.026 * t), (s * 0.075, -0.2080 - 0.0022 * (k * 4 % 9), 1.558 + 0.048 * t), (s * (0.150 + 0.020 * (k % 3)), -0.1700 - 0.012 * (k % 2), 1.580 + 0.058 * t)], [0.0100, 0.0095, 0.0040], 4, 2), dice.choice(("yellow", "yellow", "wood_light")), "matte", lift=dice.uniform(-0.08, 0.14))
        p.add(orb((0.024, 0.010, 0.017), (s * 0.118, -0.1590, 1.624), 9, 5), "pink", "matte", lift=0.06)
    p.add(placed(turned([(0.0300, 0), (0.0290, 0.030), (0.0190, 0.090), (0.0080, 0.150), (0, 0.166)], 12, wave=lambda a, r, z, k: (r * (1 + 0.05 * cos(k * 3)), z)), (0, -0.1880, 1.628), (HALF - 0.10, 0, 0)), "orange", "matte", lift=0.02)
    p.add(wire([(-0.055, -0.1830, 1.535), (0, -0.1880, 1.522), (0.055, -0.1830, 1.535)], 0.0050, 5, 3), "wood_dark", "matte", lift=-0.10)
    for x in (-0.040, 0.0, 0.040):
        p.add(tube([(x, -0.1880, 1.538 - 0.006 * (x == 0)), (x, -0.1880, 1.516 - 0.006 * (x == 0))], 0.0040, 4), "wood_dark", "matte", lift=-0.10)
    # Takke
    spine = curve([(0, 0, 1.765), (0.004, 0.004, 1.850), (0.040, 0.012, 1.945), (0.120, 0.020, 1.990), (0.205, 0.024, 1.930), (0.245, 0.024, 1.830)], 3)
    n = len(spine)
    radii = [0.186 * (1 - (i / (n - 1)) ** 1.05) + 0.016 for i in range(n)]
    p.add(tube(spine, radii, 18), "blue", "matte", lift=0.0)
    p.add(ring(0.1860, 0.0260, (0, 0, 1.772), 24, tube_sides=8, squash=(1, 0.97)), "white", "matte", lift=0.10)
    p.add(orb(0.042, (0.250, 0.024, 1.800), 12, 8), "white", "matte", lift=0.10)
    p.add(box((0.070, 0.006, 0.064), (0.030, -0.1140, 1.870), 0.002, (-0.55, 0.12, 0.10)), "yellow", "matte", lift=0.04)
    _crow(p, (-0.450, -0.010, 1.448), 0.35)
    return finish([p], (1.571, 2.101, 0.603), reach=0.18)


def sqrt_(r, x):
    """r yarıçaplı çemberin x'teki derinliği."""
    return max(r * r - x * x, 0.0) ** 0.5


def _crow(p, at, turn):
    put = lambda shape: placed(shape, at, (0, 0, turn))
    p.add(put(placed(orb((0.062, 0.098, 0.066), (0, 0, 0), 14, 9), (0, 0.010, 0.082), (0.42, 0, 0))), "black", "matte", lift=0.24)
    p.add(put(orb((0.048, 0.050, 0.047), (0, -0.056, 0.158), 13, 8)), "black", "matte", lift=0.28)
    p.add(put(placed(turned([(0.0205, 0), (0.0165, 0.026), (0.0080, 0.056), (0, 0.068)], 9), (0, -0.098, 0.152), (HALF + 0.12, 0, 0))), "orange", "matte", lift=0.0)
    p.add(put(placed(slab([(-0.030, 0), (0.030, 0), (0.042, 0.130), (0, 0.142), (-0.042, 0.130)], 0.014), (0, 0.086, 0.066), (-1.85, 0, 0))), "black", "matte", lift=0.14)
    for s in (1, -1):
        p.add(put(orb((0.0135, 0.0095, 0.0135), (s * 0.0260, -0.0930, 0.1700), 10, 6)), "white", "glaze", lift=0.10)
        p.add(put(orb((0.0058, 0.0040, 0.0064), (s * 0.0250, -0.1020, 0.1690), 7, 4)), "black", "glaze", lift=-0.2)
        p.add(put(placed(leaf(0.150, 0.080, 0.018, bend=0.014), (s * 0.058, -0.036, 0.112), (pi - 1.05, 0, s * (HALF - 0.12)))), "black", "matte", lift=0.16)
        p.add(put(wire([(s * 0.022, 0.004, 0.030), (s * 0.024, -0.010, -0.066)], 0.0058, 5, 1)), "orange", "matte", lift=-0.10)
        for k in (-1, 0, 1):
            p.add(put(tube([(s * 0.024, -0.010, -0.070), (s * 0.024 + 0.016 * k, -0.046, -0.070)], [0.0060, 0.0040], 4)), "orange", "matte", lift=-0.06)
    for k in (-1, 0, 1):
        p.add(put(tube([(0.004 * k, -0.050, 0.200), (0.014 * k, -0.034, 0.226 - 0.006 * abs(k))], [0.0060, 0.0025], 4)), "black", "matte", lift=0.24)


CATALOG = {"decor": {"fence": fence, "fence_b": lambda: fence("fence_b", 15, mended=True), "fence_c": lambda: fence("fence_c", 27, snail=True), "hay_bale": hay_bale, "scarecrow": scarecrow, "trough": trough}}
