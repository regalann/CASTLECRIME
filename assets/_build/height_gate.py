"""Boy kapısı: matruşkalı iki kanat, üstünde bekçi baykuşun durduğu ölçü çubuğu ve lunapark girişi gibi ampullü çerçeve.

`height_bar`ın başlangıcı yerdedir; y'si istenen boya ayarlanır, çubuğun altı tam o boydadır (interact/height_gate.gd).
Kanatların başlangıcı ortadan 0,79 m'dedir. Çerçeveyi (`gate_frame`, `gate_stars`, `bulbs_*`) visuals/ yerine koyar;
`bar_pole` ile baykuşun parçalarını da o oynatır.
"""
from math import atan2, cos, hypot, pi, sin

from castle_kit import kaykit_part
from gilding import (HALF, Piece, Vector, band, box, finish, joined, leaf, melted, orb, placed, ring, slab, tube, turned, wire)
from mirrors import inset, spread, swept
from talking_doors import ARCH, Skin, _bow, _braid, _front, _lid, _spot

HINGE = 0.79                 # interact/height_gate.gd
POLE = (1.270, -0.440)       # direklerin yeri (x, y); çubuğun halkaları bunlara geçer
THICK = 0.040                # m, kanadın tahtalarının yarı kalınlığı
BOARD = 0.350                # m, cetvelin yüzü duvarın ortasından bu kadar önde: duvarın çıkık taşları arkasında kalır
FAN = 1.560                  # m, yelpazenin ortası
RAINBOW = ("red", "orange", "yellow", "green", "teal", "blue", "purple")
# Kanadın matruşkaları: yeri, boyu, mantosu, başörtüsü, önlüğü, arkasında ne olduğu
DOLLS = {
    -1: ((-0.750, 0.360, "yellow", "red", "white", "bow"), (-0.525, 0.500, "purple", "yellow", "cream", "key"), (-0.243, 0.660, "teal", "orange", "white", "braid")),
    1: ((0.270, 0.840, "red", "blue", "cream", "braids"), (0.678, 1.020, "blue", "red", "white", "bow mouse")),
}


# --- Şekiller ---

def _cut(path, nx, nz, d):
    """Dışbükey çevrenin nx*x + nz*z >= d yanında kalan bölümü."""
    out = []
    for (x0, z0), (x1, z1) in zip(path, path[1:] + path[:1]):
        a, b = nx * x0 + nz * z0 - d, nx * x1 + nz * z1 - d
        if a >= 0:
            out.append((x0, z0))
        if a * b < 0:
            t = a / (a - b)
            out.append((x0 + (x1 - x0) * t, z0 + (z1 - z0) * t))
    return [q for i, q in enumerate(out) if hypot(q[0] - out[i - 1][0], q[1] - out[i - 1][1]) > 0.012]


def _pillow(path, y, out, bevel):
    """Kenarı pahlı kabartma levha: y'den öne `out` kadar çıkar; arkası açıktır, görünmez."""
    n = len(path)
    top = inset(path, bevel)
    verts = [Vector((x, y, z)) for x, z in path] + [Vector((x, y - out + bevel * 0.6, z)) for x, z in path] + [Vector((x, y - out, z)) for x, z in top]
    faces = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(2) for i in range(n)]
    return verts, faces + [[2 * n + i for i in range(n)]]


def _twisted(p, a, b, r, pitch=0.40, sides=8, lift=0.08):
    """Şeker gibi burulan kırmızı beyaz çubuk. Düz bir borudur; şeridin kenarı her yüzün köşegenidir."""
    a, b = Vector(a), Vector(b)
    turn = (b - a).to_track_quat("Z", "Y")
    long = (b - a).length
    rows = round(long / (pitch / sides))
    ways = [turn @ Vector((cos(2 * pi * i / sides), sin(2 * pi * i / sides), 0)) for _ in range(rows + 1) for i in range(sides)]
    verts = [a + turn @ Vector((0, 0, long * (k // sides) / rows)) + way * r for k, way in enumerate(ways)]
    faces, colors = [], []
    for k in range(rows):
        for i in range(sides):
            j = (i + 1) % sides
            faces += [[k * sides + i, k * sides + j, (k + 1) * sides + j], [k * sides + i, (k + 1) * sides + j, (k + 1) * sides + i]]
            colors += ["red" if (i - k + slip) % sides < sides / 2 else "white" for slip in (0, -1)]
    p.add((verts, faces, ways), "white", "glaze", lift=lift)
    p.tones[-len(faces):] = [(color, lift, None, "glaze") for color in colors]


def _cord(on, path, radii, out=0.0, sides=4):
    """Yüze yatan ince kordon; az üçgenlidir."""
    return tube([on.at(x, z, out) for x, z in path], radii, sides)


def _star(r, points=5, deep=0.48, turn=0.0):
    return [(sin(a) * q, cos(a) * q) for a, q in ((turn - pi * k / points, r if k % 2 == 0 else r * deep) for k in range(2 * points))]


def _bump(path, y, out, middle=(0.0, 0.0)):
    """Ortası yüksek kabartma yıldız: her kenarı ortaya yükselir."""
    n = len(path)
    verts = [Vector((x, y, z)) for x, z in path] + [Vector((x, y - out * 0.35, z)) for x, z in path] + [Vector((middle[0], y - out, middle[1]))]
    return verts, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n] for i in range(n)]


def _shifted(path, x, z):
    return [(a + x, b + z) for a, b in path]


def _numeral(p, text, side, near, z, tall, y, color, r=0.0095):
    """Elle boyanmış gibi yuvarlak rakamlar; `near` kapıya yakın kenarları, side hangi yanda oldukları."""
    shapes = {
        "1": [(-0.13, 0.78), (0.04, 0.98), (0.04, 0.50), (0.04, 0.02)],
        "2": [(-0.25, 0.74), (0.00, 0.98), (0.25, 0.72), (0.02, 0.36), (-0.27, 0.03), (0.02, 0.05), (0.28, 0.03)],
        "5": [(0.24, 0.96), (-0.17, 0.96), (-0.21, 0.56), (0.05, 0.62), (0.26, 0.34), (0.03, 0.03), (-0.25, 0.14)],
    }
    wide = {"1": 0.50, ".": 0.30}
    at = near if side > 0 else -near - sum(wide.get(c, 0.72) for c in text) * tall
    for c in text:
        w = wide.get(c, 0.72) * tall
        if c == ".":
            p.add(placed(orb((r * 1.25, r * 0.7, r * 1.25), (0, 0, 0), 7, 4), (at + w / 2, y, z - tall * 0.46)), color, "glaze", lift=0.04)
        else:
            line = [(at + w / 2 + u * tall, y, z + (v - 0.5) * tall) for u, v in shapes[c]]
            p.add(wire(line, r, 4, 1 if c == "1" else 2, squash=0.75), color, "glaze", lift=0.04)
        at += w


# --- Kanatlar ---

def _doll(p, x, foot, tall, coat, scarf, apron, y, wink=False):
    """Kapıya kabartma matruşka; y arkasındaki levha."""
    w, flat = tall * 0.222, 0.30
    big = tall > 0.60
    sides, soft = (22, (8, 4)) if big else (18, (7, 3))
    body = turned([(w * r, tall * z) for r, z in ((0.0, 0.0), (0.84, 0.0), (0.90, 0.025), (0.99, 0.15), (1.0, 0.27), (0.93, 0.40), (0.78, 0.51), (0.655, 0.575))], sides, (x, y, foot), squash=(1, flat))
    head = turned([(w * r, tall * z) for r, z in ((0.655, 0.575), (0.70, 0.64), (0.775, 0.74), (0.735, 0.85), (0.53, 0.945), (0.27, 0.99), (0.0, 1.0))], sides, (x, y, foot), squash=(1, flat * 1.12))
    whole = joined([body, head])
    on = Skin(whole)
    p.add(_front(body, y - 0.001), coat, "glaze", lift=0.06)
    p.add(_front(head, y - 0.001), scarf, "glaze", lift=0.06)
    line = tall * 0.0085
    # Yüz: ten, saç, gözler, yanaklar, gülüş
    z = foot + tall * 0.755
    p.add(on.patch(x, z, w * 0.545, w * 0.565, line * 0.5, n=16), "skin", "matte", lift=0.10)
    p.add(_cord(on, [(x + sin(a) * w * 0.565, z + cos(a) * w * 0.585) for a in (2 * pi * k / 16 for k in range(17))], line * 0.9), "gold", lift=0.10)
    for s in (1, -1):
        hair = [(x + s * w * 0.02, z + w * 0.50), (x + s * w * 0.15, z + w * 0.43), (x + s * w * 0.29, z + w * 0.30), (x + s * w * 0.39, z + w * 0.16), (x + s * w * 0.46, z + w * 0.02)]
        p.add(_cord(on, hair, [line * 0.9, line * 2.0, line * 2.7, line * 2.0, line * 0.8], line * 0.2, 6), "leather", "matte", lift=0.0)
        eye = on.at(x + s * w * 0.215, z + w * 0.02)
        if wink and s < 0:
            p.add(_cord(on, [(x + s * w * u, z + w * v) for u, v in ((0.32, 0.01), (0.275, 0.07), (0.215, 0.092), (0.155, 0.07), (0.11, 0.01))], line * 0.75, line * 0.6), "black", "matte", lift=0.05)
        else:
            p.add(placed(orb((w * 0.088, w * 0.045, w * 0.115), (0, 0, 0), 9, 4), eye), "black", "glaze", lift=-0.05)
            p.add(placed(orb((w * 0.030, w * 0.020, w * 0.036), (0, 0, 0), 5, 3), eye + Vector((-w * 0.028, -w * 0.040, w * 0.045))), "white", "glaze", lift=0.30)
        p.add(on.patch(x + s * w * 0.335, z - w * 0.205, w * 0.115, w * 0.090, line * 0.9, n=8), "pink", "matte", lift=0.0)
    p.add(_cord(on, [(x + w * u, z - w * v) for u, v in ((-0.13, 0.235), (-0.07, 0.295), (0, 0.315), (0.07, 0.295), (0.13, 0.235))], [line * 0.3, line * 0.7, line * 0.8, line * 0.7, line * 0.3], line * 0.8), "red", "glaze", lift=-0.05)
    # Çenenin altında düğüm, önlük, çiçek, etek
    for s in (1, -1):
        p.add(_cord(on, [(x, foot + tall * 0.555), (x + s * w * 0.15, foot + tall * 0.550), (x + s * w * 0.28, foot + tall * 0.530), (x + s * w * 0.38, foot + tall * 0.480)], [line * 1.4, line * 2.5, line * 2.7, line * 0.7], line * 0.8, 6), scarf, "glaze", lift=0.12)
    p.add(placed(orb((w * 0.11, w * 0.08, w * 0.10), (0, 0, 0), *soft), on.at(x, foot + tall * 0.552, w * 0.05)), scarf, "glaze", lift=0.16)
    p.add(on.patch(x, foot + tall * 0.262, w * 0.625, tall * 0.196, line * 0.5, n=16), apron, "matte", lift=0.10)
    middle = foot + tall * 0.285
    for k in range(5):
        a = 2 * pi * k / 5
        q = on.at(x + sin(a) * w * 0.245, middle + cos(a) * w * 0.245, line * 0.4)
        p.add(placed(orb((w * 0.150, w * 0.055, w * 0.150), (0, 0, 0), *soft), q), coat, "glaze", lift=0.10)
    p.add(placed(orb((w * 0.115, w * 0.075, w * 0.115), (0, 0, 0), *soft), on.at(x, middle, line)), "yellow", "glaze", lift=0.14)
    for s in (1, -1):
        p.add(_cord(on, [(x + s * w * 0.06, foot + tall * 0.150), (x + s * w * 0.16, foot + tall * 0.153), (x + s * w * 0.28, foot + tall * 0.172), (x + s * w * 0.40, foot + tall * 0.215)], [line * 0.6, line * 2.0, line * 2.3, line * 0.5], line * 0.4, 5), "green", "glaze", lift=0.06)
    p.add(_cord(on, [(x + w * u, foot + tall * 0.052) for u in (-0.94, -0.86, -0.68, -0.36, 0.0, 0.36, 0.68, 0.86, 0.94)], line * 1.3, 0.0, 5), "gold", lift=0.12)


class _Behind:
    """Öne bakar gibi çizileni kanadın arka yüzüne koyar."""

    def __init__(self, p):
        self.p = p

    def add(self, shape, *how, **more):
        self.p.add(placed(shape, rot=(0, 0, pi)), *how, **more)


def _doll_behind(p, x, foot, tall, coat, scarf, trim, y, secret):
    """Öndeki matruşkanın arkadan görünüşü: başörtüsünün sırta inen ucu ve önden görünmeyen sırrı."""
    w, flat = tall * 0.222, 0.30
    body = turned([(w * r, tall * z) for r, z in ((0.0, 0.0), (0.84, 0.0), (0.90, 0.025), (0.99, 0.15), (1.0, 0.27), (0.93, 0.40), (0.78, 0.51), (0.655, 0.575))], 16, (x, y, foot), squash=(1, flat))
    head = turned([(w * r, tall * z) for r, z in ((0.655, 0.575), (0.70, 0.64), (0.775, 0.74), (0.735, 0.85), (0.53, 0.945), (0.27, 0.99), (0.0, 1.0))], 16, (x, y, foot), squash=(1, flat * 1.12))
    on, line = Skin(joined([body, head])), tall * 0.0085
    p.add(_front(body, y - 0.001), coat, "glaze", lift=0.06)
    p.add(_front(head, y - 0.001), scarf, "glaze", lift=0.06)
    edge = lambda t: (w * 0.62 * (1 - t) ** 0.9, foot + tall * (0.650 - 0.245 * t))
    cloth = [on.at(x + edge(k / 5)[0] * i / 3, edge(k / 5)[1], line * (0.4 + k * 0.25)) for k in range(5) for i in range(-3, 4)] + [on.at(x, edge(1.0)[1], line * 1.6)]
    p.add((cloth, [[7 * k + i, 7 * k + 7 + i, 7 * k + 8 + i, 7 * k + 1 + i] for k in range(4) for i in range(6)] + [[28 + i, 35, 29 + i] for i in range(6)]), scarf, "glaze", lift=0.16)
    for side in (1, -1):
        p.add(_cord(on, [(x + side * edge(k / 5)[0], edge(k / 5)[1]) for k in range(6)], line * 1.1, line * 1.2), trim, "glaze", lift=0.10)
    for u, v in ((0.0, 0.600), (0.0, 0.505), (0.26, 0.625), (-0.26, 0.625), (0.0, 0.800), (0.42, 0.760), (-0.42, 0.760), (0.24, 0.890), (-0.24, 0.890)):
        p.add(placed(orb((w * 0.062, w * 0.030, w * 0.062), (0, 0, 0), 6, 3), on.at(x + u * w, foot + tall * v, line * 0.9)), trim, "glaze", lift=0.16)
    p.add(_cord(on, [(x + w * u, foot + tall * 0.052) for u in (-0.86, -0.64, -0.34, 0.0, 0.34, 0.64, 0.86)], line * 1.3, 0.0, 5), "gold", lift=0.12)
    at = lambda u, v, out=0.0: on.at(x + w * u, foot + tall * v, out)
    if "bow" in secret:         # önlüğün bağı
        p.add(_cord(on, [(x + w * u, foot + tall * 0.330) for u in (-0.90, -0.68, -0.35, 0.0, 0.35, 0.68, 0.90)], line * 1.6, line * 0.4, 5), trim, "glaze", lift=0.06)
        _bow(p, at(0.0, 0.330, w * 0.05), w * 0.175, trim)
    for side in (1, -1) if "braids" in secret else (0,) if "braid" in secret else ():
        path = [at(side * 0.36 + side * 0.10 * t, 0.470 - 0.290 * t, w * 0.05) for t in (0.0, 0.35, 0.7, 1.0)]
        _braid(p, path, w * 0.170, "wood_dark", slim=0.30)
        p.add(placed(orb((w * 0.13, w * 0.10, w * 0.055), (0, 0, 0), 8, 4), path[-1] + Vector((0, 0, w * 0.06))), trim, "glaze", lift=0.10)
    if "key" in secret:         # o aslında kurmalı
        root = at(0.0, 0.300)
        p.add(tube([root + Vector((0, 0.004, 0)), root + Vector((0, -0.040, 0))], 0.0075, 7), "gold", lift=0.06)
        p.add(placed(turned([(0.017, 0), (0.019, 0.004), (0.012, 0.010)], 10, rot=(HALF, 0, 0)), root), "gold_dark", lift=0.06)
        p.add(orb((0.0125, 0.0070, 0.0125), root + Vector((0, -0.040, 0)), 9, 5), "gold", lift=0.14)
        for side in (1, -1):
            p.add(ring(0.0215, 0.0068, root + Vector((side * 0.0265, -0.040, side * 0.0175)), 11, (HALF, 0, 0), 5), "gold", lift=0.10)
    if "mouse" in secret:       # sırtına tırmanan fare
        rump, nose = at(-0.34, 0.480, 0.012), at(-0.20, 0.575, 0.016)
        p.add(wire([rump + Vector((0, 0, -0.018)), rump, rump.lerp(nose, 0.5) + Vector((0, -0.006, 0)), nose, nose + Vector((0.008, -0.002, 0.020))], [0.008, 0.023, 0.021, 0.016, 0.004], 9, 3), "stone", "matte", lift=0.06)
        for side in (1, -1):
            p.add(placed(orb((0.0120, 0.0050, 0.0120), (0, 0, 0), 8, 4), nose + Vector((side * 0.0155, -0.006, 0.000))), "pink", "matte", lift=0.0)
            for foot_ in (rump + Vector((side * 0.022, 0.006, -0.006)), nose + Vector((side * 0.018, 0.010, -0.022))):
                p.add(placed(orb((0.0085, 0.0070, 0.0070), (0, 0, 0), 6, 3), foot_), "pink", "matte", lift=0.0)
        p.add(wire([rump + Vector((0, 0.004, -0.020)), rump + Vector((-0.022, 0.0, -0.050)), rump + Vector((0.006, 0.002, -0.082)), rump + Vector((-0.016, 0.0, -0.110))], [0.0045, 0.0038, 0.0030, 0.0016], 5, 3), "pink", "matte", lift=-0.04)


def _leaf_half(s):
    """Kanadın çevresi; s 1 sağda, -1 solda."""
    half = [(0.004, 0.020)] + [q for q in ARCH if q[0] > 0] + [(0.004, 3.104)]
    return half if s > 0 else [(-x, z) for x, z in half[::-1]]


def _gate_leaf(s, side):
    p = Piece(f"gate_{side}", (s * HINGE, 0, 0), smooth=44)
    path = _leaf_half(s)
    # Arkası: renkli tahtalar, beyaz kuşaklar
    wide = 0.981 / 4
    for i, color in enumerate(("red", "yellow", "green", "blue")):
        lane = _cut(_cut(inset(path, 0.003), s, 0, 0.004 + wide * i + (0.005 if i else 0.0)), -s, 0, -(0.004 + wide * (i + 1) - (0.005 if i < 3 else 0.0)))
        p.add(slab(lane, 2 * THICK - 0.012, (0, 0, 0)), color, "matte", lift=0.0)
    p.add(slab(inset(path, 0.006), 0.044, (0, -0.010, 0)), "wood_dark", "matte", lift=-0.18)  # tahtaların aralığından ışık sızmaz
    back = THICK - 0.006
    for z, tall in ((0.075, 0.100), (1.420, 0.120), (2.420, 0.120)):
        p.add(box((0.900, 0.026, tall), (s * 0.4945, back + 0.013, z), 0.007), "white", "matte", lift=0.06)
        for x in (0.120, 0.870):
            p.add(placed(turned([(0.024, 0), (0.021, 0.011), (0.0, 0.015)], 9, rot=(-HALF, 0, 0)), (s * x, back + 0.026, z)), "gold", lift=0.10)
    p.add(box((1.010, 0.022, 0.090), (s * 0.4945, back + 0.011, 1.920), 0.006, (0, s * atan2(0.880, 0.760), 0)), "white", "matte", lift=0.0)
    # Raf arkadan: matruşkalar odaya sırtını dönmüştür
    p.add(box((0.900, 0.078, 0.024), (s * 0.4945, back + 0.039, 0.138), 0.006), "wood_light", "matte", lift=0.04)
    behind = _Behind(p)
    for x, tall, coat, scarf, trim, secret in DOLLS[s]:
        _doll_behind(behind, -x, 0.150, tall, coat, scarf, trim, -back, secret)
    p.add(placed(turned([(0.040, 0), (0.044, 0.008), (0.030, 0.018), (0.018, 0.022), (0.018, 0.036), (0.034, 0.046), (0.036, 0.060), (0.020, 0.074), (0, 0.077)], 14, rot=(-HALF, 0, 0)), (s * 0.085, back, 1.170)), "gold", lift=0.08)

    # Önü: krem çerçeve, altta oyuncak rafı, üstte gökkuşağı yelpazesi
    y = -THICK + 0.006
    p.add(swept(path, [(0.0, -0.030), (0.0, 0.056), (0.008, 0.066), (0.050, 0.070), (0.072, 0.064), (0.080, 0.050), (0.080, 0.030)]), "cream", "glaze", lift=0.06)
    hole = inset(path, 0.080)
    rail = (1.330, 1.500)
    low, high = _cut(hole, 0, -1, -rail[0]), _cut(hole, 0, 1, rail[1])
    for q in (low, high):
        p.add(swept(q, [(-0.004, 0.030), (-0.004, 0.066), (0.006, 0.076), (0.018, 0.074), (0.024, 0.060), (0.024, 0.030)]), "gold", lift=0.08)
    mid = [(s * 0.084, rail[0]), (s * 0.905, rail[0]), (s * 0.905, rail[1]), (s * 0.084, rail[1])][::s]
    p.add(_pillow(inset(mid, 0.004), y, 0.034, 0.008), "cream", "glaze", lift=0.06)
    for k in range(5):
        x, r = s * (0.262 + 0.138 * k), 0.052
        gem = [(x, 1.415 - r * 1.15), (x + r, 1.415), (x, 1.415 + r * 1.15), (x - r, 1.415)]
        p.add(_bump(gem, y - 0.033, 0.024, (x, 1.415)), ("red", "blue", "orange", "purple", "green")[k], "glaze", lift=0.12)
    # Halkalı tokmak
    knob = Vector((s * 0.128, y - 0.030, 1.415))
    p.add(placed(turned([(0.052, 0), (0.056, 0.010), (0.044, 0.018), (0.024, 0.020), (0.022, 0.034), (0, 0.040)], 16, rot=(HALF, 0, 0)), knob), "gold", lift=0.06)
    p.add(ring(0.046, 0.0085, knob + Vector((0, -0.034, -0.040)), 18, (HALF + 0.12, 0, 0), 6), "gold", lift=0.12)

    # Raf: gece mavisi zemin, yıldızlar, tepeler, matruşkalar
    floor_ = inset(low, 0.012)
    p.add(_pillow(floor_, y + 0.006, 0.010, 0.002), "blue_dark", "matte", lift=0.05)
    face = y - 0.0045
    for x, z, r in ((0.17, 1.215, 0.026), (0.36, 1.235, 0.018), (0.29, 1.050, 0.015), (0.80, 1.215, 0.022), (0.83, 0.900, 0.016), (0.185, 0.930, 0.017)) if s < 0 else ((0.16, 1.215, 0.022), (0.33, 1.235, 0.016), (0.44, 1.16, 0.020), (0.86, 1.235, 0.018)):
        p.add(_bump(_shifted(_star(r, turn=x * 9), s * x, z), face + 0.002, 0.010, (s * x, z)), "yellow", "glaze", lift=0.18)
    if s < 0:  # uyuyan hilal
        middle = (-0.560, 1.010)
        moon = _shifted(_moon(0.118, 12), *middle)
        p.add(_pillow(moon, face + 0.002, 0.020, 0.008), "yellow", "glaze", lift=0.10)
        p.add(tube([(middle[0] + u, face - 0.019, middle[1] + v) for u, v in ((-0.092, 0.018), (-0.078, 0.008), (-0.060, 0.010), (-0.048, 0.020))], [0.0015, 0.0036, 0.0036, 0.0015], 4), "wood_dark", "matte", lift=0.0)
        p.add(tube([(middle[0] + u, face - 0.019, middle[1] + v) for u, v in ((-0.066, -0.040), (-0.054, -0.047), (-0.041, -0.044))], [0.0015, 0.0034, 0.0015], 4), "red", "matte", lift=0.0)
        p.add(orb((0.0125, 0.0050, 0.0095), (middle[0] - 0.070, face - 0.0165, middle[1] - 0.018), 8, 4), "pink", "matte", lift=0.0)
    left, right = min(x for x, _ in floor_), max(x for x, _ in floor_)
    n = 10
    hill = [(left + (right - left) * k / n, 0.212 + 0.030 * sin(pi * (k / n) * 1.6 + (0.6 if s > 0 else 2.2))) for k in range(n + 1)]
    p.add(_pillow([(left, 0.128), (right, 0.128)] + hill[::-1], face + 0.002, 0.016, 0.004), "green", "matte", lift=0.04)
    for x, tall, coat, scarf, apron, _ in DOLLS[s]:
        _doll(p, x, 0.150, tall, coat, scarf, apron, face - 0.010, tall < 0.40)

    # Yelpaze: yatayda kırmızı, tepede mor; aralarında yaldızlı çubuklar
    sky = inset(high, 0.020)
    p.add(_pillow(sky, y + 0.006, 0.010, 0.002), "gold_dark", lift=-0.10)
    n = len(RAINBOW)
    for k, color in enumerate(RAINBOW):
        a0, a1 = HALF * k / n, HALF * (k + 1) / n
        path_ = _cut(_cut(sky, -sin(a0) * s, cos(a0), cos(a0) * FAN - 0.0), sin(a1) * s, -cos(a1), -cos(a1) * FAN)
        path_ = _cut(path_, cos((a0 + a1) / 2) * s, sin((a0 + a1) / 2), sin((a0 + a1) / 2) * FAN + 0.150)
        p.add(_pillow(inset(path_, 0.005), y - 0.002, 0.030, 0.014), color, "glaze", lift=0.08)
    for k in range(1, n):
        a = HALF * k / n
        way = Vector((cos(a) * s, 0, sin(a)))
        near, far = _crossed(sky, (0.0, FAN), (way.x, way.z))
        far -= 0.024
        root = Vector((0, y - 0.032, FAN))
        p.add(tube([root + way * max(near + 0.004, 0.28), root + way * far], 0.0085, 6), "gold", lift=0.14)
        p.add(orb((0.020, 0.018, 0.020), root + way * far, 8, 4), "gold", lift=0.18)
    # Yelpazenin göbeği: iki kanada bölünmüş rozet
    arc = lambda r, m: [(0.0, FAN + r)] + [(s * sin(pi * i / m) * r, FAN + cos(pi * i / m) * r) for i in range(1, m)] + [(0.0, FAN - r)]
    keep = lambda q, less: _cut(_cut(q[::-1] if s > 0 else q, s, 0, 0.086 + less), 0, 1, 1.530 + less)
    for k, (r, out, color) in enumerate(((0.300, 0.036, "white"), (0.245, 0.044, "red"), (0.190, 0.052, "white"), (0.135, 0.060, "red"))):
        half = keep(arc(r, 18), 0.003 * k)
        if len(half) > 2:
            p.add(_pillow(half, y - 0.002, out, 0.008), color, "glaze", lift=0.08)
    return p


def _crossed(path, at, way):
    """Noktadan `way` yönünde giden ışının çevreye girdiği ve çıktığı uzaklıklar."""
    hits = []
    for (x0, z0), (x1, z1) in zip(path, path[1:] + path[:1]):
        dx, dz = x1 - x0, z1 - z0
        k = way[0] * dz - way[1] * dx
        if abs(k) > 1e-9:
            t = ((x0 - at[0]) * dz - (z0 - at[1]) * dx) / k
            u = ((x0 - at[0]) * way[1] - (z0 - at[1]) * way[0]) / k
            if t > 0 and -1e-6 <= u <= 1 + 1e-6:
                hits.append(t)
    return min(hits), max(hits)


# --- Çubuk ve bekçisi ---

def _owl(at):
    """Çubuğun üstündeki bekçi: boynunda mezura, gözünde gözlük, başında biletçi şapkası. Parçaları döndürür."""
    at = Vector(at)
    q = lambda x, y, z: at + Vector((x, y, z))
    body = Piece("keeper", at, smooth=58, parent="bar_pole")
    trunk = turned([(0.0, 0.012), (0.058, 0.014), (0.096, 0.040), (0.116, 0.090), (0.116, 0.140), (0.098, 0.188), (0.074, 0.222), (0.0, 0.236)], 20, at, squash=(1, 0.92))
    body.add(trunk, "wood", "matte", lift=0.04)
    on = Skin(trunk)
    body.add(on.patch(at.x, at.z + 0.108, 0.082, 0.092, 0.004, n=18), "cream", "matte", lift=0.10)
    scale = leaf(0.036, 0.040, 0.008, bend=0.006, ribs=2)
    for k, (z, n) in enumerate(((0.160, 2), (0.136, 3), (0.110, 4), (0.084, 5), (0.058, 4))):
        for i in range(n):
            u = (i - (n - 1) / 2) * 0.029
            body.add(placed(scale, on.at(at.x + u, at.z + z, 0.003), (0.10, pi, 0)), "wood_light" if (i + k) % 2 else "wood", "matte", lift=0.10)
    for s in (1, -1):  # ayaklar çubuğu kavrar
        for t in (-1, 0, 1):
            x = s * 0.046 + t * 0.021
            body.add(wire([q(x * 0.94, -0.052, 0.030), q(x, -0.066, 0.010), q(x + t * 0.003, -0.058, -0.020), q(x + t * 0.004, -0.040, -0.040)], [0.012, 0.0135, 0.0115, 0.004], 6, 2), "orange", "glaze", lift=0.08)
    for k in range(5):  # kuyruk
        u = (k - 2) / 2
        body.add(placed(leaf(0.135 - 0.018 * abs(u), 0.044, 0.010, bend=-0.012, ribs=3), q(u * 0.034, 0.088, 0.070), (-0.42, pi - u * 0.20, 0)), "wood_dark", "matte", lift=0.05 * (k % 2))
    # Mezura: boynunda dolanır, iki ucu önünde sarkar
    path = [q(cos(a) * 0.094, sin(a) * 0.088, 0.206 - 0.012 * sin(a)) for a in (2 * pi * k / 22 for k in range(22))]
    body.add(tube(path, 0.0125, 6, closed=True), "yellow", "glaze", lift=0.06)
    for s, long in ((1, 0.128), (-1, 0.098)):
        x = at.x + s * 0.046
        strip = [on.at(x + s * 0.005 * k, at.z + 0.196 - long * k / 4, 0.015 + 0.0025 * min(k, 2)) for k in range(5)]
        for a, b in zip(strip, strip[1:]):
            body.add(_plank(a, b, 0.034, 0.005), "yellow", "glaze", lift=0.12)
        for k in range(1, 8):
            t = k / 8 * 4
            i = min(int(t), 3)
            c = strip[i].lerp(strip[i + 1], t - i)
            w = 0.018 if k % 2 == 0 else 0.011
            body.add(box((w, 0.003, 0.0036), (c.x - s * (0.017 - w / 2) * 1, c.y - 0.0040, c.z), 0), "black", "matte")
        body.add(box((0.038, 0.009, 0.014), strip[-1] + Vector((0, 0, -0.005)), 0.003), "gold", lift=0.12)

    # Kanatlar: omuzda pullar, altında uzun tüyler
    wings = []
    for s, side in ((1, "right"), (-1, "left")):
        root = q(s * 0.094, 0.004, 0.186)
        w = Piece(f"wing_{side}", root, smooth=58, parent="keeper")
        for k in range(5):
            w.add(placed(leaf(0.150 - 0.012 * k, 0.050, 0.012, bend=-0.010, ribs=3), root + Vector((s * 0.022, 0.034 - 0.018 * k, -0.030)), (0.30 - 0.16 * k, pi - s * 0.06, s * HALF * 0.86)), "wood_dark", "matte", lift=0.04 + 0.05 * (k % 2))
        for k in range(4):
            w.add(placed(leaf(0.092 - 0.006 * k, 0.046, 0.012, bend=-0.008, ribs=3), root + Vector((s * 0.031, 0.030 - 0.020 * k, -0.012)), (0.26 - 0.17 * k, pi - s * 0.10, s * HALF * 0.86)), "wood", "matte", lift=0.10 + 0.05 * (k % 2))
        w.add(placed(orb((0.022, 0.052, 0.046), (0, 0, 0), 12, 7), root + Vector((s * 0.014, 0.002, -0.022)), (0.1, 0, 0)), "wood", "matte", lift=0.10)
        wings.append(w)

    # Baş: yüz tekerleri, gaga, kulak tüyleri, gözlük, şapka
    neck = q(0, 0, 0.214)
    head = Piece("keeper_head", neck, smooth=58, parent="keeper")
    h = lambda x, y, z: neck + Vector((x, y, z))
    skull = [orb((0.122, 0.104, 0.092), h(0, 0, 0.062), 18, 11)]
    for s in (1, -1):
        skull += [wire([h(s * 0.060, -0.010, 0.112), h(s * 0.098, -0.008, 0.150), h(s * 0.128, 0.000, 0.182)], [0.034, 0.022, 0.004], 9, 3), orb((0.064, 0.040, 0.062), h(s * 0.052, -0.066, 0.064), 12, 8)]
    skin = melted(skull, 0.0100, 900)
    head.add(skin, "wood", "matte", lift=0.05)
    face = Skin(skin)
    eyes = []
    r = 0.043
    for s, side in ((1, "left"), (-1, "right")):
        c = h(s * 0.053, -0.080, 0.070)
        head.add(face.patch(c.x, c.z, 0.060, 0.064, 0.0030, n=18), "cream", "matte", lift=0.10)
        rim = [(c.x + s * sin(a) * 0.0605, c.z + cos(a) * 0.0645) for a in (-0.25 + 3.3 * k / 9 for k in range(10))]
        head.add(_cord(face, rim, [0.0015] + [0.0050] * 8 + [0.0015], 0.0025, 5), "wood_dark", "matte", lift=0.08)
        head.add(orb(r, c, 14, 8), "yellow", "glaze", tones=lambda v, t, way, c=c: 0.62 - 0.30 * max(0.0, (v.z - c.z) / r) ** 2 - 0.20 * max(0.0, (v.y - c.y) / r + 0.35))
        head.add(ring(0.0530, 0.0052, c + Vector((0, -0.012, 0)), 22, (HALF, 0, s * 0.10), 6), "gold", lift=0.14)
        head.add(wire([c + Vector((s * 0.052, -0.010, 0.010)), c + Vector((s * 0.072, 0.040, 0.016)), c + Vector((s * 0.070, 0.085, 0.004))], 0.0036, 5, 3), "gold", lift=0.08)
        pupil = Piece(f"eye_{side}", c, smooth=70, parent="keeper_head")
        pupil.add(_spot(c, r + 0.0010, -s * 0.10, -0.02, 0.60, 0.68, 0.0014, 16), "black", "glaze", tones=lambda v, t, way: 0.18)
        pupil.add(_spot(c, r + 0.0026, -s * 0.10 - 0.22, 0.26, 0.20, 0.22, 0.0006, 9), "white", "glaze", tones=lambda v, t, way: 0.95)
        lid = Piece(f"lid_{side}", c, smooth=60, parent="keeper_head")
        lid.add(_lid(c, r + 0.0014, 0.62, 2.40, thick=0.0050, n=8, m=5), "wood_dark", "matte", lift=0.10)
        eyes += [pupil, lid]
    head.add(wire([h(-0.012, -0.126, 0.074), h(0, -0.132, 0.080), h(0.012, -0.126, 0.074)], 0.0042, 5, 2), "gold", lift=0.12)
    head.add(wire([h(0, -0.092, 0.062), h(0, -0.128, 0.050), h(0, -0.138, 0.028), h(0, -0.126, 0.010)], [0.015, 0.0165, 0.0115, 0.002], 9, 3), "orange", "glaze", lift=0.10)
    cap = h(0, 0.004, 0.146)
    head.add(turned([(0.072, -0.012), (0.074, 0.006), (0.071, 0.010), (0.069, 0.030), (0.084, 0.046), (0.080, 0.054), (0.030, 0.060), (0.0, 0.061)], 20, cap, squash=(1, 0.92)), "blue", "matte", lift=0.04)
    head.add(band([(0.0735, 0.004), (0.0765, 0.006), (0.0765, 0.018), (0.0735, 0.020)], 20, cap), "gold", lift=0.10)
    head.add(_peak(cap + Vector((0, 0, -0.004)), 0.074, 0.040), "black", "glaze", lift=0.12)
    head.add(_bump(_shifted(_star(0.0145), cap.x, cap.z + 0.030), cap.y - 0.064, 0.008, (cap.x, cap.z + 0.030)), "gold", lift=0.20)
    return [body] + wings + [head] + eyes


def _plank(a, b, wide, thick):
    """İki nokta arasında yassı şerit; yüzü öne bakar."""
    along = (b - a).normalized()
    side = Vector((1, 0, 0))
    out = along.cross(side).normalized()
    if out.y > 0:
        out = -out
    verts = [c + side * (wide / 2 * u) + out * (thick / 2 * v) for c in (a, b) for u, v in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    return verts, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [3, 2, 1, 0], [4, 5, 6, 7]]


def _peak(at, r, reach, n=10):
    """Şapkanın güneşliği: öne ve aşağı."""
    verts = []
    for thick in (0.0, -0.005):
        for k in range(n + 1):
            a = -1.15 + 2.30 * k / n
            verts += [at + Vector((sin(a) * r, -cos(a) * r * 0.92, 0.004 + thick)), at + Vector((sin(a) * (r + reach * 0.55 * cos(a)), -cos(a) * r * 0.92 - reach * cos(a), -0.008 * cos(a) + thick))]
    m = 2 * (n + 1)
    faces = []
    for k in range(n):
        f = [2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2]
        faces += [f, [i + m for i in f[::-1]], [2 * k + 1, 2 * k + 1 + m, 2 * k + 3 + m, 2 * k + 3]]
    return verts, faces


def _height_bar():
    x, y = POLE
    bar = Piece("height_bar", (0, y, 0), smooth=50)
    pole = Piece("bar_pole", (0, y, 0), smooth=50, parent="height_bar")
    for s in (1, -1):
        # Yerinde kalan bilezik ve cetveli gösteren ok: istenen boy kapı açıkken de okunur
        bar.add(band([(0.0385, -0.062), (0.050, -0.062), (0.056, -0.052), (0.056, -0.022), (0.050, -0.012), (0.0385, -0.012)], 18, (s * x, y, 0)), "gold", lift=0.06)
        bar.add(tube([(s * (x - 0.040), y + 0.024, -0.036), (s * 1.215, -0.392, -0.030), (s * 1.205, -BOARD - 0.014, -0.010)], [0.011, 0.010, 0.009], 7), "gold", lift=0.04)
        hand = [(s * 1.052, 0.0), (s * 1.118, 0.040), (s * 1.118, 0.017), (s * 1.232, 0.017), (s * 1.232, -0.017), (s * 1.118, -0.017), (s * 1.118, -0.040)]
        bar.add(_pillow(hand[::-1] if s > 0 else hand, -BOARD - 0.002, 0.020, 0.005), "red", "glaze", lift=0.12)
        # Direkte kayan halka ve uçtaki topuz
        pole.add(band([(0.0385, 0.002), (0.047, 0.002), (0.054, 0.012), (0.049, 0.034), (0.054, 0.056), (0.047, 0.066), (0.0385, 0.066)], 18, (s * x, y, 0)), "gold", lift=0.08)
        pole.add(placed(turned([(0.0335, 0.0), (0.041, 0.010), (0.041, 0.022), (0.034, 0.032)], 14, rot=(0, -s * HALF, 0)), (s * (x - 0.050), y, 0.0335)), "gold", lift=0.10)
        pole.add(orb(0.026, (s * (x + 0.060), y, 0.034), 12, 7), "red", "glaze", lift=0.12)
    _twisted(pole, (-x + 0.075, y, 0.0335), (x - 0.075, y, 0.0335), 0.0315, lift=0.10)
    return [bar, pole, _bar_tag(y)] + _owl((0, y, 0.064))


def _bar_tag(y):
    """Baykuşun yanında, çubuğa dikili küçük levha: boyu kod yazar. Çubukla birlikte kalkar."""
    x, z, out = -0.520, 0.172, -y
    tag = Piece("bar_tag", (x, y, z), smooth=46, parent="bar_pole")
    for s in (1, -1):
        tag.add(turned([(0.0085, 0.058), (0.0085, 0.100)], 9, (x + s * 0.130, y, 0)), "gold", lift=0.04)
        tag.add(band([(0.0335, -0.015), (0.0395, -0.013), (0.0395, 0.013), (0.0335, 0.015)], 16, (x + s * 0.130, y, 0.0335), (0, HALF, 0)), "gold", lift=0.08)
    plate = _round((x, z), 0.430, 0.172, 0.050)
    tag.add(slab(inset(plate, 0.004), 0.026, (0, y, 0)), "red", "glaze", lift=0.0)
    tag.add(swept(plate, [(0.0, out - 0.020), (0.0, out + 0.018), (0.006, out + 0.026), (0.014, out + 0.026), (0.020, out + 0.018), (0.020, out + 0.010)]), "gold", lift=0.12)
    tag.add(_pillow(inset(plate, 0.016), y - 0.012, 0.006, 0.002), "blue_dark", "glaze", tones=lambda v, t, way: 0.30)
    return tag


# --- Çerçeve ---

def _toy_block(p, at, size, turn, colors, mark):
    """Yüzlerinde boyalı çerçeve ve kabartma resim olan tahta küp; at tabanının ortası."""
    at = Vector(at)
    middle = at + Vector((0, 0, size / 2))
    p.add(box((size, size, size), middle, size * 0.055, (0, 0, turn)), "wood_light", "matte", lift=0.04)
    e = size * 0.80
    edge = size / 2 + 0.0005
    for k, color in enumerate(colors):
        a = turn + (0, HALF, -HALF)[k]
        square = [(-e / 2, -e / 2), (e / 2, -e / 2), (e / 2, e / 2), (-e / 2, e / 2)]
        face = lambda shape, a=a: placed(shape, middle, (0, 0, a))
        p.add(face(joined([swept_plate(square, edge, 0.010, size * 0.075)])), color, "glaze", lift=0.08)
        shape = {"star": _star(size * 0.27), "heart": _heart(size * 0.50), "moon": _moon(size * 0.26)}[mark[k]]
        p.add(face(_pillow(shape, -edge + 0.002, 0.014, 0.006)), color, "glaze", lift=0.12)


def swept_plate(path, y, out, wide):
    """Yüzden `out` kadar kabarık ince çerçeve."""
    shape = swept(path, [(0.0, 0.0), (0.0, out * 0.7), (wide * 0.2, out), (wide * 0.8, out), (wide, out * 0.7), (wide, 0.0)])
    return [v + Vector((0, -y, 0)) for v in shape[0]], shape[1]


def _heart(w, n=20):
    out = []
    for i in range(n):
        t = -2 * pi * (i + 0.5) / n
        out.append((16 * sin(t) ** 3 / 32 * w, (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t) + 2.5) / 32 * w))
    return out


def _moon(r, n=10):
    outer = [(cos(a) * r, sin(a) * r) for a in (0.9 + (2 * pi - 1.8) * k / n for k in range(n + 1))]
    inner = [(r * 0.42 + cos(a) * r * 0.80, sin(a) * r * 0.80) for a in (2 * pi - 1.35 - (2 * pi - 2.70) * k / n for k in range(1, n))]
    return outer + inner


def _bulb(sockets, lamps, x, y, z, r=0.0165):
    sockets.append(placed(turned([(r * 1.55, 0), (r * 1.10, 0.012)], 7, rot=(HALF, 0, 0)), (x, y, z)))
    lamps.append(orb((r, r * 1.15, r), (x, y - 0.012 - r * 0.7, z), 7, 3))


def _gate_frame():
    p = Piece("gate_frame", (0, 0, 0), smooth=46)
    stars = Piece("gate_stars", (0, 0, 0), smooth=40)
    x, y = POLE
    for s in (1, -1):
        # Ayaklar: iki oyuncak küp; direk üsttekinden çıkar
        _toy_block(p, (s * 1.205, -0.394, 0.0), 0.296, 0.0, ("red", "blue", "green") if s > 0 else ("teal", "purple", "orange"), ("star", "heart", "moon") if s > 0 else ("moon", "star", "heart"))
        _toy_block(p, (s * 1.228, -0.412, 0.296), 0.226, s * 0.16, ("yellow", "green", "purple") if s > 0 else ("orange", "yellow", "red"), ("heart", "moon", "star") if s > 0 else ("star", "heart", "moon"))
        p.add(turned([(0.060, 0), (0.063, 0.010), (0.050, 0.022), (0.044, 0.040), (0.039, 0.046)], 18, (s * x, y, 0.520)), "gold", lift=0.06)
        _twisted(p, (s * x, y, 0.545), (s * x, y, 3.110), 0.0365)
        # Cetvel
        cx, low, high = s * 1.187, 0.545, 3.050
        p.add(box((0.274, 0.090, high - low), (cx, -(BOARD - 0.045), (low + high) / 2), 0.006), "cream", "glaze", lift=0.12)
        rim = [(cx - 0.150, low - 0.010), (cx + 0.150, low - 0.010), (cx + 0.150, high + 0.010), (cx - 0.150, high + 0.010)]
        p.add(swept(rim, [(0.0, 0.250), (0.0, BOARD + 0.010), (0.005, BOARD + 0.015), (0.015, BOARD + 0.015), (0.020, BOARD + 0.010), (0.020, BOARD - 0.006)]), "blue", "glaze", lift=0.06)
        for i in range(6, 31):
            z, long = i * 0.10, 0.092 if i % 5 == 0 else 0.048
            p.add(box((long, 0.005, 0.013 if i % 5 == 0 else 0.008), (s * (1.060 + long / 2), -(BOARD + 0.0015), z), 0), "red" if i % 5 == 0 else "black", "matte", lift=0.05)
        for i, text in ((10, "1"), (15, "1.5"), (20, "2"), (25, "2.5")):
            _numeral(p, text, s, 1.118, i * 0.10 + 0.072, 0.092, -(BOARD + 0.002), "blue_dark")
    _marquee(p, stars)
    return p, stars


def _marquee(p, stars):
    """Işıklı tabela: ortasındaki lacivert levhaya boyu kod yazar. Ampulleri bulbs_a ve bulbs_b olur."""
    shoulder = [(0.655, 3.095), (0.655, 3.420), (0.632, 3.470), (0.580, 3.500)]
    middle = [(-shoulder[0][0], 3.095)] + shoulder + [(-a, b) for a, b in shoulder[:0:-1]]
    p.add(slab(inset(middle, 0.006), 0.290, (0, -0.395, 0)), "red_dark", "matte", lift=0.0)
    p.add(slab(inset(middle, 0.030), 0.030, (0, -0.538, 0)), "red", "glaze", lift=0.10)
    p.add(swept(middle, [(0.0, 0.500), (0.0, 0.570), (0.007, 0.582), (0.038, 0.582), (0.046, 0.572), (0.050, 0.548)]), "gold", lift=0.06)
    plate = _round((0, 3.338), 1.030, 0.230, 0.055)
    # Yazı 0,62 m önde durur: levha hemen arkasındadır ki alttan bakınca yazı çerçeveye kaymasın
    p.add(swept(plate, [(-0.008, 0.545), (-0.008, 0.600), (0.000, 0.610), (0.008, 0.606), (0.012, 0.594)]), "gold", lift=0.12)
    p.add(_pillow(inset(plate, 0.008), -0.552, 0.048, 0.003), "blue_dark", "glaze", lift=-0.06, tones=lambda v, t, way: 0.30)
    sockets, lamps = [], []
    for k, (x, z, _) in enumerate(spread(inset(middle, 0.0225), 0.108)):
        _bulb(sockets, lamps, x, -0.5815, z)
    for x in (-0.36, -0.18, 0.0, 0.18, 0.36):  # levhanın altında küçük kalpler
        p.add(_pillow(_shifted(_heart(0.040, 14), x, 3.176), -0.550, 0.012, 0.005), "yellow", "glaze", lift=0.12)
    for s in (1, -1):
        beam = _round((s * 1.004, 3.1625), 0.716, 0.135, 0.030)
        p.add(slab(inset(beam, 0.004), 0.270, (0, -0.385, 0)), "red_dark", "matte", lift=0.0)
        p.add(swept(beam, [(0.0, 0.460), (0.0, 0.548), (0.006, 0.558), (0.026, 0.558), (0.034, 0.546), (0.034, 0.520)]), "gold", lift=0.06)
        p.add(slab(inset(beam, 0.020), 0.030, (0, -0.522, 0)), "red", "glaze", lift=0.10)
        for k in range(6):
            _bulb(sockets, lamps, s * (0.728 + 0.110 * k), -0.5365, 3.1625)
        # Kirişin üstündeki süs: hazine kapısında yerini taç alır
        star = _star(0.128)
        foot = 3.226
        stars.add(turned([(0.056, 0), (0.060, 0.010), (0.034, 0.022), (0.020, 0.040), (0.016, 0.060)], 16, (s * 0.985, -0.535, foot)), "gold", lift=0.06)
        for turn, way in ((1, -1), (-1, 1)):
            path = _shifted(star, s * 0.985, foot + 0.148)
            shape = _bump(path[::way], 0.0, 0.030, (s * 0.985, foot + 0.148))
            stars.add(([Vector((v.x, -0.535 + (v.y if turn > 0 else -v.y), v.z)) for v in shape[0]], shape[1]), "gold", lift=0.14)
    p.add(joined(sockets), "gold", lift=0.02)
    p.lamps = lamps


def _round(at, wide, tall, r, steps=4):
    """Köşeleri yuvarlak dikdörtgen, saat yönünün tersine."""
    out = []
    for cx, cz, start in ((1, -1, -HALF), (1, 1, 0.0), (-1, 1, HALF), (-1, -1, pi)):
        mx, mz = at[0] + cx * (wide / 2 - r), at[1] + cz * (tall / 2 - r)
        out += [(mx + cos(start + HALF * k / steps) * r, mz + sin(start + HALF * k / steps) * r) for k in range(steps + 1)]
    return out


def height_gate():
    """Boy ölçer kapı: iki kanat, ölçü çubuğu ve bekçisi, ampullü çerçeve."""
    root = kaykit_part("wall_doorway", "wall_doorway", "height_gate")
    p, stars = _gate_frame()
    bulbs = []
    for k, name in enumerate(("bulbs_a", "bulbs_b")):
        lamp = Piece(name, (0, 0, 0), smooth=80)
        lamp.add(joined(p.lamps[k::2]), "flame", "flame", tones=lambda v, t, way: 0.62)
        bulbs.append(lamp)
    leaves = [_gate_leaf(1, "right"), _gate_leaf(-1, "left")]
    still = finish(leaves, floor=False, reach=0.20) + finish([p, stars] + bulbs, floor=False, reach=0.20)
    return [root] + still + finish(_height_bar(), floor=False, reach=0.10)


CATALOG = {"obstacles": {"height_gate": height_gate}}
