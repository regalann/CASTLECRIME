"""Duvar diplerine dökülmüş küçük şeyler: kılçık, tüy, yırtık sayfa, denizyıldızı, kömür, çorap, yumurta kabuğu...

Yere yatar, başlangıç ortasıdır, zemin z = 0. Üstüne basılır; eşya sanılmasın diye küçük ve mattır, altın yoktur. Cüceye
dönen oyuncu onları dev gibi görür. Küp ile boya lekesinin rengini oyun verir (`FloorLitter.TINTED`), onlar beyaz çizilir.
"""
import random
from math import cos, pi, sin

from castle_kit import gear_shape
from clockworks import circle, plate
from gilding import HALF, Piece, Vector, box, curve, facets, finish, orb, placed, ring, sparkle, tube, turned, wire
from hideaways import cloth
from joinery import heart
from music_room import domed, smooth_outline

FLAT = (-HALF, 0, 0)  # önü -Y'ye bakan levhayı yere yatırır: (x, z) -> (x, y)


def _lie(outline, depth, edge, z=0.0, centre=(0, 0)):
    return plate(outline, depth, edge, (0, 0, z), FLAT, centre)


def _puff(outline, depth, rise, centre=(0, 0), z=0.0, loops=(1.0, 0.86, 0.50)):
    return placed(domed(outline, depth, rise, centre, loops), (0, 0, z), FLAT)


def _turned2(points, a, at=(0, 0)):
    return [(at[0] + x * cos(a) - y * sin(a), at[1] + x * sin(a) + y * cos(a)) for x, y in points]


def _soft(v, tone, way):
    """Kuytusu hafif koyulan, kenarı parlamayan yüzey."""
    return 0.34 + 0.32 * tone


def fish_bone():
    """Gülümseyen kılçık."""
    p = Piece("litter_fish_bone", smooth=60)
    p.add(wire([(0.085, 0, 0.016), (0.02, 0, 0.026), (-0.06, 0, 0.022), (-0.135, 0, 0.010)], [0.0080, 0.0072, 0.0060, 0.0050], 5, 2), "cream", "matte")
    for i in range(6):
        x, long = 0.050 - i * 0.031, 0.060 - 0.0065 * i
        for s in (-1, 1):
            p.add(tube([(x, 0, 0.024), (x - 0.010, s * long * 0.62, 0.023), (x - 0.028, s * long, 0.004)], [0.0054, 0.0048, 0.0030], 4), "cream", "matte", lift=0.05)
    p.add(_puff(smooth_outline([(0.080, -0.047), (0.132, -0.040), (0.186, -0.010), (0.186, 0.008), (0.132, 0.042), (0.080, 0.049), (0.094, 0.0)], 2), 0.010, 0.018, (0.128, 0.0)), "cream", "matte", lift=0.10, tones=_soft)
    p.add(orb((0.0135, 0.0135, 0.0075), (0.124, 0.012, 0.0262), 9, 5), "black", "matte", tones=lambda v, t, w: 0.22)
    p.add(orb((0.0045, 0.0045, 0.0030), (0.128, 0.0165, 0.0325), 6, 3), "white", "matte", tones=lambda v, t, w: 0.90)
    p.add(tube([(0.152 + 0.017 * sin(a), -0.004 - 0.013 * cos(a), 0.0245 - 0.0035 * sin(a) - 0.0030 * cos(a)) for a in (-1.2, -0.6, 0, 0.6, 1.2)], 0.0026, 4), "black", "matte", tones=lambda v, t, w: 0.22)
    p.add(_puff(smooth_outline([(-0.122, 0.0), (-0.186, -0.056), (-0.176, -0.016), (-0.170, 0.0), (-0.176, 0.016), (-0.186, 0.056)], 2), 0.006, 0.008, (-0.158, 0.0)), "cream", "matte", lift=0.04, tones=_soft)
    return finish([p], reach=0.05)


def feather():
    """Ucu kalkık, tüyleri yer yer ayrılmış kaz tüyü."""
    p = Piece("litter_feather", smooth=50)
    bend = lambda t: Vector((-0.098 + 0.232 * t, 0.018 * sin(t * 2.6), 0.007 + 0.030 * t * t))
    rows, n = [], 14
    for k in range(n + 1):
        t = k / n
        wide = 0.041 * sin(pi * min(0.10 + t * 0.92, 1.0)) ** 0.6 * (0.80 if k in (4, 9) else 1.0)
        c = bend(t)
        slant = Vector((0.016, 0, 0))
        rows.append([tuple(c + Vector((0, -wide, 0.004)) + slant), tuple(c + Vector((0, -wide * 0.5, 0.006)) + slant * 0.5), tuple(c),
                     tuple(c + Vector((0, wide * 0.42, 0.006)) + slant * 0.5), tuple(c + Vector((0, wide * 0.84, 0.004)) + slant)])
    p.add(cloth(rows, (0, 0, -0.0035)), "white", "matte", lift=0.05, tones=lambda v, t, w: 0.48 + 0.26 * ((v.x * 60) % 1.0) * 0.5 + 0.10 * t)
    p.add(tube([(-0.172, -0.010, 0.0045), (-0.13, -0.004, 0.0060)] + [tuple(bend(t) + Vector((0, 0, 0.0016))) for t in (0.0, 0.3, 0.6, 0.92)], [0.0034, 0.0044, 0.0044, 0.0036, 0.0028, 0.0014], 5), "wood_light", "matte", lift=0.18)
    return finish([p], reach=0.04)


def cog():
    """Tahta dişli, sıçramış yay ve somun."""
    p = Piece("litter_cog", smooth=40)
    p.add(_lie(gear_shape(9, 0.070, 0.017), 0.019, 0.004), "wood", "matte")
    p.add(placed(turned([(0, 0.0), (0.030, 0.0), (0.030, 0.0045), (0.023, 0.0085), (0.012, 0.0085), (0.012, 0.002), (0, 0.002)], 14), (0, 0, 0.018)), "wood_dark", "matte", lift=0.05)
    for k in range(5):
        a = 2 * pi * k / 5 + 0.3
        p.add(orb((0.0065, 0.0065, 0.0040), (cos(a) * 0.050, sin(a) * 0.050, 0.0190), 6, 3), "iron", "matte", lift=0.14)
    coil = [(0.088 + 0.0062 * k * 0.55, 0.062 + 0.017 * cos(k * 1.05), 0.0195 + 0.017 * sin(k * 1.05)) for k in range(30)]
    p.add(tube([placed(([q], []), (0.02, 0.0, 0), (0, 0, -0.35))[0][0] for q in coil], 0.0026, 4), "iron", "matte", lift=0.12)
    p.add(placed(_lie(circle(0.017, 6), 0.011, 0.002), (-0.082, 0.082, 0), (0, 0, 0.3)), "iron", "matte", lift=0.05)
    p.add(placed(_lie(circle(0.0085, 8), 0.0016, 0.0005, 0.0106), (-0.082, 0.082, 0)), "black", "matte")
    return finish([p], reach=0.05)


def page():
    """Defterden yırtılmış sayfa: köşesi kıvrık, üstünde bir karalama; yanında buruşturulup atılmış bir başkası."""
    p, dice = Piece("litter_page", smooth=42), random.Random(3)

    def lay(x, y):
        rise = 0.007 + 0.016 * (x / 0.10) ** 2 * (0.6 + 0.4 * sin(y * 14)) + 0.010 * max(0.0, y / 0.13) ** 2
        curl = max(0.0, (x + y * 0.8 - 0.140) / 0.07)
        return Vector((x - 0.052 * curl ** 1.5, y - 0.040 * curl ** 1.5, rise + 0.040 * min(curl, 1.0) ** 0.8))
    xs = [-0.100 + 0.025 * i for i in range(9)]
    rows = [[tuple(lay(x, y + (0.004 * sin(i * 2.6 + 1) if j == 0 else 0))) for i, x in enumerate(xs)] for j, y in enumerate([-0.132 + 0.033 * k for k in range(9)])]
    p.add(cloth(rows, (0, 0, -0.0026)), "cream", "matte", lift=0.14, tones=lambda v, t, w: 0.56 + 0.22 * w.z)
    ink = lambda pts, r=0.0019, color="blue_dark": p.add(tube([tuple(lay(x, y) + Vector((0, 0, 0.0012))) for x, y in pts], r, 3), color, "matte", lift=-0.04)
    for k in range(5):
        y = -0.106 + 0.021 * k
        ink([(-0.078 + (0.05 if k == 0 else 0.0) + i * 0.031, y + 0.0022 * sin(i * 2.4 + k)) for i in range(4 if k == 0 else 6)])
    ink([(x - 0.018, y + 0.052) for x, y in heart(0.034, n=12)] + [(heart(0.034, n=12)[0][0] - 0.018, heart(0.034, n=12)[0][1] + 0.052)], 0.0026, "red")
    ball = turned([(0, -0.030), (0.022, -0.022), (0.031, 0.0), (0.022, 0.022), (0, 0.030)], 7)
    verts = [v * dice.uniform(0.80, 1.18) for v in ball[0]]
    low = min(v.z for v in verts)
    p.add((([v + Vector((0.142, -0.085, -low)) for v in verts]), ball[1]), "cream", "matte", lift=0.10, tones=[0.40 + 0.34 * dice.random() for _ in ball[1]])
    return finish([p], reach=0.04)


def starfish():
    """Yüzükoyun uyuyan denizyıldızı."""
    p = Piece("litter_starfish", smooth=70)
    arm = []
    for k in range(5):
        a = HALF + 2 * pi * k / 5
        arm += [(cos(a) * 0.118 + 0.006 * sin(k * 2.0), sin(a) * 0.118), (cos(a + pi / 5) * 0.048, sin(a + pi / 5) * 0.048)]
    p.add(_puff(smooth_outline(arm, 3), 0.006, 0.030, loops=(1.0, 0.88, 0.62, 0.34)), "orange", "matte", tones=lambda v, t, w: 0.30 + 0.30 * t + 0.10 * w.z)
    for k in range(5):
        a = HALF + 2 * pi * k / 5
        for q, r in ((0.060, 0.0068), (0.078, 0.0056), (0.093, 0.0044)):
            p.add(orb((r, r, r * 0.8), (cos(a) * q, sin(a) * q, 0.0355 - 0.23 * (q - 0.022) + 0.0035), 5, 3), "yellow", "matte", lift=0.10)
    for s in (-1, 1):
        p.add(tube([(s * 0.0165 + 0.0085 * sin(b), 0.006 - 0.0055 * cos(b), 0.0338) for b in (-1.2, 0, 1.2)], 0.0024, 4), "wood_dark", "matte", lift=-0.10)
        p.add(orb((0.0070, 0.0050, 0.0030), (s * 0.029, -0.005, 0.0300), 6, 3), "pink", "matte", lift=0.05)
    p.add(tube([(0.0065 * sin(b), -0.0065 - 0.0050 * cos(b), 0.0345) for b in (-1.2, 0, 1.2)], 0.0021, 4), "wood_dark", "matte", lift=-0.10)
    return finish([p], reach=0.05)


def shard():
    """Kırık buz: keskin, saydamsı üç dört parça."""
    p = Piece("litter_shard", smooth=20)
    for i, (x, y, wide, tall, lean, turn) in enumerate(((0.0, 0.0, 0.052, 0.086, 0.30, 0.2), (0.092, 0.030, 0.030, 0.050, -0.45, 1.3), (-0.052, 0.082, 0.026, 0.040, 0.55, 2.2), (0.028, -0.082, 0.020, 0.026, 0.2, 0.7), (-0.090, -0.028, 0.016, 0.020, 0.0, 2.9))):
        gem = facets(turned([(wide * 0.80, 0.0), (wide, tall * 0.28), (wide * 0.62, tall * 0.72), (wide * 0.12, tall)], 5 + i % 2, squash=(1.0, 0.72)))
        gem = placed(gem, (0, 0, 0), (lean, 0, turn))
        low = min(v.z for v in gem[0])
        p.add(placed(gem, (x, y, -low)), "diamond" if i % 2 == 0 else "blue", "jewel", tones=[min(t * (0.9 if i % 2 == 0 else 0.55) + (0.10 if i % 2 == 0 else 0.42), 0.96) for t in sparkle(gem, i + 2)])
    return finish([p], reach=0.05)


def block():
    """Harf yerine yıldız ve kalp kabartmalı oyuncak küp, yanında bir pastel boya. Rengi oyundan gelir."""
    p = Piece("litter_block", smooth=30)
    half, tall = 0.042, 0.082
    put = lambda shape: placed(shape, (-0.012, -0.010, 0), (0, 0, 0.32))
    p.add(put(box((half * 2, half * 2, tall), (0, 0, tall / 2), 0.007)), "white", "matte", lift=-0.10)
    star = [(cos(HALF + pi * k / 5) * (0.027 if k % 2 == 0 else 0.0125), sin(HALF + pi * k / 5) * (0.027 if k % 2 == 0 else 0.0125)) for k in range(10)]
    p.add(put(placed(plate(star, 0.004, 0.0015), (0, 0, tall), FLAT)), "white", "matte", lift=0.16)
    for k in range(4):
        shape = heart(0.0215, n=12) if k % 2 == 0 else circle(0.021, 12)
        side = placed(plate(shape, 0.004, 0.0015), (0, -half, tall / 2))
        p.add(put(placed(side, (0, 0, 0), (0, 0, HALF * k))), "white", "matte", lift=0.16)
    crayon = turned([(0, 0.0), (0.0110, 0.0), (0.0110, 0.018), (0.0122, 0.020), (0.0122, 0.104), (0.0110, 0.106), (0.0110, 0.116), (0.0045, 0.140), (0, 0.141)], 9)
    p.add(placed(crayon, (0.056, -0.066, 0.0122), (-HALF, 0, -0.42)), "white", "matte", lift=0.02)
    p.add(tube([(0.128, 0.086, 0.0016), (0.142, 0.098, 0.0016), (0.136, 0.112, 0.0016), (0.152, 0.120, 0.0016), (0.148, 0.134, 0.0016)], 0.0024, 4), "white", "matte", lift=0.0)
    return finish([p], reach=0.05)


def splat():
    """Fırçadan damlamış boya: kabarık leke ve serpintisi. Rengi oyundan gelir."""
    p = Piece("litter_splat", smooth=70)
    drops = [(0, 0, 0.066)] + [(cos(way) * far, sin(way) * far, r) for way, far, r in (  # birbirine kaynayan damlalar
        (0.42, 0.112, 0.021), (1.40, 0.086, 0.018), (2.45, 0.104, 0.019), (3.40, 0.082, 0.024), (4.42, 0.116, 0.020), (5.45, 0.088, 0.022))]
    edge = []
    for k in range(44):
        a, q = 2 * pi * k / 44, 0.03
        while sum(r * r / ((cos(a) * q - x) ** 2 + (sin(a) * q - y) ** 2 + 1e-9) for x, y, r in drops) > 1.0:
            q += 0.001
        edge.append((cos(a) * q, sin(a) * q))
    p.add(_puff(edge, 0.003, 0.008, loops=(1.0, 0.90, 0.60)), "white", "glaze", lift=0.0, tones=lambda v, t, w: 0.36 + 0.24 * w.z)
    for x, y, r in ((0.158, 0.052, 0.026), (0.196, 0.076, 0.012), (-0.074, -0.150, 0.019), (-0.104, -0.182, 0.009), (-0.145, 0.060, 0.013), (0.060, 0.148, 0.010)):
        p.add(orb((r, r * 0.92, 0.0065), (x, y, 0.0015), 10, 4), "white", "glaze", tones=lambda v, t, w: 0.36 + 0.24 * w.z)
    return finish([p], reach=0.05)


def bone():
    """Ucu diş izli kocaman kemik."""
    p = Piece("litter_bone", smooth=70)
    p.add(wire([(-0.086, 0, 0.0185), (0, 0.002, 0.0185), (0.086, 0, 0.0185)], [0.0195, 0.0140, 0.0195], 9, 3), "cream", "matte", lift=0.08, tones=_soft)
    for s in (-1, 1):
        for q in (-1, 1):
            p.add(orb((0.0275, 0.0250, 0.0225), (s * 0.101, q * 0.0205, 0.0205), 10, 6), "cream", "matte", lift=0.08, tones=_soft)
    for k in range(3):  # diş izleri
        p.add(tube([(-0.020 + k * 0.022, -0.009, 0.0292), (-0.017 + k * 0.022, 0.0, 0.0332), (-0.020 + k * 0.022, 0.011, 0.0292)], 0.0020, 4), "wood", "matte", lift=-0.05)
    return finish([p], reach=0.05)


def _lump(size, seed):
    """Köşeli kömür parçası."""
    dice = random.Random(seed)
    shape = turned([(0, -0.90), (0.72, -0.55), (1.0, 0.05), (0.66, 0.66), (0, 0.88)], 6)
    verts = [Vector((v.x * dice.uniform(0.86, 1.12), v.y * dice.uniform(0.80, 1.05), v.z * dice.uniform(0.85, 1.05))) * size for v in shape[0]]
    return facets((verts, shape[1]))


def _coal_tones(shape, seed):
    dice = random.Random(seed)
    return [0.20 + 0.42 * dice.random() for _ in shape[1]]


def _soot(p, at, size, turn, seed=5):
    """Kömürün arasından bakan is topağı."""
    lump = placed(_lump(size, seed), at, (0, 0, turn))
    p.add(lump, "black", "matte", tones=_coal_tones(lump, seed))
    way, side = Vector((sin(turn), -cos(turn), 0)), Vector((cos(turn), sin(turn), 0))
    for s in (-1, 1):
        eye = Vector(at) + way * size * 0.86 + side * s * size * 0.36 + Vector((0, 0, size * 0.24))
        p.add(orb((size * 0.27, size * 0.27, size * 0.31), tuple(eye), 8, 5), "white", "matte", lift=0.22, tones=lambda v, t, w: 0.80)
        p.add(orb((size * 0.13, size * 0.13, size * 0.16), tuple(eye + way * size * 0.185 + side * -s * size * 0.05), 6, 4), "black", "matte", tones=lambda v, t, w: 0.10)


def coal():
    p = Piece("litter_coal", smooth=25)
    smudge = smooth_outline([(cos(a) * q + 0.01, sin(a) * q + 0.03) for a, q in ((2 * pi * k / 9, 0.145 + 0.020 * sin(k * 2.3)) for k in range(9))], 2)
    p.add(_lie(smudge, 0.0020, 0.0008, centre=(0.01, 0.03)), "black", "matte", tones=lambda v, t, w: 0.62)
    _soot(p, (0.0, 0.0, 0.040), 0.047, 0.35)
    for i, (x, y, size) in enumerate(((0.098, 0.058, 0.033), (-0.072, 0.092, 0.026), (0.046, 0.112, 0.018), (-0.098, 0.010, 0.014), (0.090, -0.036, 0.012))):
        lump = placed(_lump(size, i + 11), (x, y, size * 0.80), (0.3 * i, 0.2, i * 1.3))
        p.add(lump, "black", "matte", tones=_coal_tones(lump, i))
    return finish([p], reach=0.05)


def straw():
    """Bir tutam saman, içinde bir başak."""
    p, dice = Piece("litter_straw", smooth=60), random.Random(9)
    for i in range(13):
        a, far = i * 2.4 * 1.7, 0.075 * ((i * 0.61) % 1.0)
        c, turn, half = Vector((cos(a) * far, sin(a) * far, 0.005 + 0.0022 * i)), i * 2.4, 0.066 + 0.052 * ((i * 0.38) % 1.0)
        way = Vector((cos(turn), sin(turn), 0))
        bend = Vector((-way.y, way.x, 0)) * dice.uniform(-0.014, 0.014)
        p.add(tube([tuple(c - way * half - Vector((0, 0, 0.001 * i))), tuple(c + bend + Vector((0, 0, 0.004))), tuple(c + way * half - Vector((0, 0, 0.0012 * i)))], [0.0038, 0.0044, 0.0036], 4), "yellow" if i % 3 else "wood_light", "matte", lift=-0.10 + 0.04 * (i % 4))
    stem = curve([(-0.110, -0.050, 0.010), (0.0, -0.036, 0.040), (0.082, 0.010, 0.036)], 3)
    p.add(tube([tuple(q) for q in stem], 0.0032, 4), "yellow", "matte", lift=-0.08)
    for k in range(9):
        t = k / 9
        c = Vector((0.076, 0.006, 0.037)) + Vector((0.068, 0.042, -0.010)) * t
        s = (-1) ** k
        p.add(orb((0.0125, 0.0070, 0.0070), (c.x - 0.010 * s * 0.52, c.y + 0.010 * s * 0.85, c.z + 0.003), 6, 4), "yellow", "matte", lift=0.02)
    return finish([p], reach=0.04)


def _curl(at, radius, wide, loops, turn, lean=0.0, steps=11, tight=0.52):
    """Rendeden çıkmış, sarmal kıvrık ince şerit; eni `wide`."""
    rows = []
    for k in range(steps + 1):
        t = k / steps
        a, r = -HALF + 2 * pi * loops * t, radius * (1 - tight * t)
        x, z = cos(a) * r, sin(a) * r + radius
        slide = lean * t
        rows.append([(x, slide - wide / 2, z), (x * 1.03, slide, z + 0.0012), (x, slide + wide / 2, z)])
    return placed(cloth(rows, (0, 0, 0)), at, (0, 0, turn))


def _ribbon(at, radius, wide, loops, turn, lean=0.0, steps=11, tight=0.52, thick=0.0022):
    """_curl'ün kalınlığı olan hâli: içi ve dışı ayrı yüz."""
    outer, inner = (_curl((0, 0, 0), r, wide, loops, 0, lean, steps, tight)[0][:3 * (steps + 1)] for r in (radius, radius))
    inner = [v + (Vector((0, v.y, radius)) - v).normalized() * thick for v in inner]
    n = 3 * (steps + 1)
    faces = []
    for r in range(steps):
        for i in range(2):
            a, b = 3 * r + i, 3 * r + 3 + i
            faces += [[a, b, b + 1, a + 1], [n + a, n + a + 1, n + b + 1, n + b]]
    edge = [3 * r for r in range(steps + 1)] + [3 * steps + 1] + [3 * r + 2 for r in range(steps, -1, -1)] + [1]
    faces += [[a, n + a, n + b, b] for a, b in zip(edge, edge[1:] + edge[:1])]
    return placed((list(outer) + inner, faces), at, (0, 0, turn))


def shaving():
    """Rende talaşı: kıvrım kıvrım üç şerit ve kırıntılar."""
    p = Piece("litter_shaving", smooth=60)
    for i, (at, radius, wide, loops, turn, lean) in enumerate((((-0.045, 0.0, 0), 0.046, 0.034, 1.55, 0.4, 0.040), ((0.078, 0.046, 0), 0.032, 0.026, 1.35, 1.9, 0.022), ((0.034, -0.084, 0), 0.023, 0.022, 1.20, -0.7, 0.016))):
        p.add(_ribbon(at, radius, wide, loops, turn, lean), "wood_light", "matte", lift=0.05 * i, tones=lambda v, t, w: 0.42 + 0.34 * t)
    for i in range(6):
        a = i * 2.4
        p.add(box((0.020, 0.008, 0.003), (cos(a) * (0.075 + 0.014 * (i % 3)), sin(a) * 0.088, 0.0016), 0.0008, (0, 0, i * 1.1)), "wood_light", "matte", lift=0.05 * (i % 3))
    return finish([p], reach=0.04)


def sock():
    """Eşi kaybolmuş çizgili çorap; burnu delik."""
    p = Piece("litter_sock", smooth=65)
    path = curve([(0.0, -0.135, 0), (0.002, -0.060, 0), (-0.002, 0.020, 0), (0.018, 0.082, 0), (0.070, 0.106, 0), (0.118, 0.112, 0)], 3)
    wide = [0.040, 0.041, 0.040, 0.039, 0.039, 0.040, 0.041, 0.044, 0.050, 0.052, 0.049, 0.045, 0.043, 0.041, 0.036, 0.022]
    high = 0.40
    lay = lambda k: Vector((path[k].x, path[k].y, wide[k] * high * 0.94))
    spans = [(0, 2, "white"), (2, 3, "red"), (3, 4, "white"), (4, 5, "red"), (5, 6, "white"), (6, 7, "red"), (7, 13, "white"), (13, 15, "red")]
    for a, b, color in spans:
        p.add(tube([tuple(lay(k)) for k in range(a, b + 1)], [wide[k] * (1.03 if color == "red" else 1.0) for k in range(a, b + 1)], 10, high), color, "matte", lift=0.02, tones=lambda v, t, w: 0.36 + 0.26 * t + 0.05 * sin(v.x * 260 + v.y * 40))
    p.add(orb((0.040, 0.038, 0.0185), (0.004, 0.096, 0.0178), 10, 6), "red", "matte", lift=0.02, tones=lambda v, t, w: 0.36 + 0.26 * t)  # topuğu
    p.add(ring(0.0385, 0.0052, (0, -0.134, 0.0155), 14, (HALF, 0, 0), 5, (1.05, high)), "red", "matte", lift=0.05)
    p.add(ring(0.0345, 0.0020, (0, -0.1355, 0.0155), 12, (HALF, 0, 0), 4, (1.0, high)), "black", "matte")
    p.add(plate(circle(0.034, 12, squash=high), 0.0012, 0.0005, (0, -0.1352, 0.0155)), "black", "matte")
    p.add(orb((0.0125, 0.0115, 0.0060), (0.103, 0.118, 0.0245), 9, 4), "black", "matte", tones=lambda v, t, w: 0.20)  # delik
    p.add(ring(0.0125, 0.0024, (0.103, 0.118, 0.0268), 9, (0.10, 0.18, 0), 4), "red", "matte", lift=0.14)
    return finish([p], reach=0.05)


def _egg(p, at, r, lean, turn, seed):
    """Zikzak kırılmış yarım yumurta kabuğu."""
    teeth = 7
    zig = lambda a: 0.25 * r * (abs(((a + seed - pi / teeth / 2) * teeth / pi) % 2 - 1) * 2 - 1)
    out = [(0, 0.0), (0.42, 0.06), (0.76, 0.28), (0.95, 0.62), (1.0, 0.98)]
    wave = lambda a, q, z, k: (q, z + (zig(a) if k in (4, 5) else 0))
    shell = turned([(q * r, z * r) for q, z in out] + [(0.93 * r, 0.98 * r), (0.86 * r, 0.60 * r), (0.66 * r, 0.30 * r), (0, 0.10 * r)], teeth * 2, wave=wave)
    shell = placed(shell, (0, 0, 0), (lean, 0, turn))
    low = min(v.z for v in shell[0])
    p.add(placed(shell, (at[0], at[1], -low)), "white", "matte", lift=0.02, tones=lambda v, t, w: 0.26 + 0.44 * t)


def eggshell():
    p = Piece("litter_eggshell", smooth=50)
    _egg(p, (-0.042, 0.0), 0.054, 0.25, 0.4, 0.0)
    _egg(p, (0.074, 0.050), 0.044, -1.05, 1.0, 0.6)
    for x, y, a in ((0.028, -0.070, 0.3), (0.056, -0.046, 1.6), (-0.018, 0.084, 2.5)):
        chip = [(0.014 * cos(a + k * 2.1), 0.012 * sin(a + k * 2.1)) for k in range(3)]
        p.add(_lie([(x + q, y + w) for q, w in chip], 0.0032, 0.001, centre=(x, y)), "white", "matte")
    for x, y in ((0.006, 0.040), (0.030, 0.092), (0.066, -0.010)):  # civcivin izleri
        for b in (-0.65, 0, 0.65):
            p.add(tube([(x, y, 0.0012), (x + 0.014 * sin(b + 0.5), y + 0.014 * cos(b + 0.5), 0.0012)], 0.0019, 3), "orange", "matte")
    return finish([p], reach=0.05)


def _dry_leaf(p, at, turn, long, wide, color, seed, lobes=0):
    """Kenarı dalgalı, ortasından kıvrık kuru yaprak."""
    rows, n = [], 9
    place = lambda x, y, z: tuple(placed(([Vector((x, y, z))], []), (at[0], at[1], 0), (0, 0, turn))[0][0])
    lift = lambda t, u: 0.0045 + 0.022 * abs(u) ** 1.6 * (0.6 + 0.4 * sin(seed + t * 5)) + 0.020 * t * t * (0.5 + 0.5 * sin(seed))
    for k in range(n + 1):
        t = k / n
        half = wide * sin(pi * min(0.03 + t * 0.97, 1.0)) ** 0.75 * (1 + (0.22 * cos(k * pi) if lobes else 0.05 * cos(k * pi)))
        half = max(half, 0.0012)
        rows.append([place(-long / 2 + long * t + (0.10 * long * abs(u) if lobes else 0), half * u, lift(t, u)) for u in (-1.0, -0.5, 0.0, 0.5, 1.0)])
    p.add(cloth(rows, (0, 0, -0.0030)), color, "matte", tones=lambda v, t, w: 0.40 + 0.28 * t)
    p.add(tube([place(-long / 2 - 0.034, 0.006 * sin(seed), 0.0035)] + [place(-long / 2 + long * t, 0, lift(t, 0) + 0.0014) for t in (0.0, 0.35, 0.65, 0.94)], [0.0026, 0.0028, 0.0024, 0.0020, 0.0010], 4), "wood_light" if color != "green" else "green", "matte", lift=-0.06)


def leaf():
    p = Piece("litter_leaf", smooth=55)
    _dry_leaf(p, (-0.030, -0.012), 0.40, 0.160, 0.036, "green", 1.0)
    _dry_leaf(p, (0.082, 0.066), 2.30, 0.140, 0.042, "orange", 2.4, 1)
    _dry_leaf(p, (-0.066, 0.106), 4.00, 0.120, 0.030, "yellow", 4.2)
    return finish([p], reach=0.04)


def _wrap(p, at, r, turn, color, stripe):
    """Kâğıdına sarılı şeker: burulmuş iki ucu ve sarmal çizgisi."""
    put = lambda shape: placed(shape, (at[0], at[1], r), (0, 0, turn))
    p.add(put(orb((r * 1.12, r, r), (0, 0, 0), 11, 7)), color, "glaze")
    for k in range(3):
        a0 = 2 * pi * k / 3
        path = [Vector((sin(t) * r * 1.14, cos(t) * cos(a0 + t * 0.9) * r * 1.015, cos(t) * sin(a0 + t * 0.9) * r * 1.015)) for t in (-1.35, -0.8, -0.27, 0.27, 0.8, 1.35)]
        p.add(put(tube([tuple(q) for q in path], [r * 0.05, r * 0.13, r * 0.17, r * 0.17, r * 0.13, r * 0.05], 4)), stripe, "glaze", lift=0.06)
    for s in (-1, 1):
        fan = turned([(r * 0.26, 0.0), (r * 0.20, r * 0.12), (r * 0.60, r * 0.72, 0.20), (r * 0.98, r * 1.10, 0.28), (r * 0.90, r * 1.14, 0.28), (r * 0.50, r * 0.70, 0.20), (0, r * 0.22)], 12, lobes=6, squash=(1.0, 0.74))
        p.add(put(placed(fan, (s * r * 1.02, 0, 0), (0, s * HALF, 0))), stripe, "matte", lift=0.04, tones=lambda v, t, w: 0.36 + 0.36 * t)


def sweet():
    p = Piece("litter_sweet", smooth=60)
    _wrap(p, (0.0, 0.0), 0.034, 0.35, "pink", "white")
    _wrap(p, (0.092, 0.086), 0.024, 2.0, "teal", "cream")
    for k, (x, y) in enumerate(((-0.075, 0.072), (-0.050, -0.076), (0.076, -0.044))):  # şeker boncukları
        p.add(orb(0.0085, (x, y, 0.0080), 7, 5), ("yellow", "orange", "pink")[k], "glaze", lift=0.06)
    return finish([p], reach=0.05)


def yarn():
    """Yarısı çözülmüş yün yumağı."""
    p = Piece("litter_yarn", smooth=65)
    r, c = 0.058, Vector((0, 0, 0.062))
    p.add(orb(r, tuple(c), 12, 7), "pink", "matte", lift=-0.14)
    for i, (ax, az) in enumerate(((0.35, 0.2), (1.25, 0.9), (0.80, 2.3))):
        for k in (-1, 0, 1):
            lay = k * 0.0125
            q = (r ** 2 - lay ** 2) ** 0.5 + 0.0008 + 0.0011 * i
            p.add(placed(ring(q, 0.0058, (0, 0, lay), 15, tube_sides=3), tuple(c), (ax, 0, az)), "pink", "matte", lift=0.02 + 0.05 * (i % 2) + 0.03 * k)
    tail = curve([(0.030, 0.044, 0.030), (0.056, 0.052, 0.008), (0.100, 0.020, 0.0052), (0.150, 0.050, 0.0052), (0.190, 0.006, 0.0052), (0.236, 0.030, 0.0052), (0.262, 0.012, 0.0052)], 3)
    p.add(tube([tuple(q) for q in tail], 0.0052, 4), "pink", "matte", lift=0.06)
    return finish([p], reach=0.05)


CATALOG = {"decor": {
    "litter_fish_bone": fish_bone, "litter_feather": feather, "litter_cog": cog, "litter_page": page, "litter_starfish": starfish, "litter_shard": shard,
    "litter_block": block, "litter_splat": splat, "litter_bone": bone, "litter_coal": coal, "litter_straw": straw, "litter_shaving": shaving,
    "litter_sock": sock, "litter_eggshell": eggshell, "litter_leaf": leaf, "litter_sweet": sweet, "litter_yarn": yarn,
}}
