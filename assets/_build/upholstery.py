"""Kumaşlı mobilyalar: koltuk, kanepe, karyolalar, zindanın ve hizmetlilerin yer yatağı.

Mavi olan her yer kumaştır: şato onu kendi rengine boyar (visuals/materials/upholstery.gdshader). Başka hiçbir parçada mavi
kullanılmaz. Dış ölçüleri ve oturulan yüzeyleri eskisi gibidir.
"""
import random
from math import cos, pi, sin

from gilding import HALF, Vector, box, finish, orb, placed, ring, slab, tube, turned
from hideaways import cloth, pillow, quilted
from joinery import Wood, beam, heart, inlay, round_rect, stacked

FABRIC = "blue"


def _foot(p, x, y, high):
    """Pirinç yüksüklü torna ayak."""
    p.add(turned([(0.024, 0.0), (0.030, 0.010), (0.034, high * 0.45), (0.050, high * 0.80), (0.042, high)], 9, (x, y, 0)), "wood_dark", "matte", lift=0.12)
    p.add(turned([(0.0270, 0.004), (0.0335, 0.011), (0.0370, high * 0.40), (0.0300, high * 0.44)], 9, (x, y, 0)), "gold_dark", "gilt", lift=0.04)


def _cushion(p, w, d, z, tall, at, puff=0.030, r=0.070):
    """Kenarı biyeli, ortası kabarık minder."""
    line = lambda grow, rr=r: [(x + at[0], y + at[1]) for x, y in round_rect(w - 2 * grow, d - 2 * grow, max(rr - grow * 0.4, 0.02), 3)]
    p.add(stacked([(line(0.030), z), (line(0.004), z + 0.024), (line(0.0), z + tall * 0.5), (line(0.004), z + tall - puff - 0.020), (line(0.032), z + tall - puff * 0.55), (line(min(w, d) * 0.26), z + tall)]), FABRIC, "matte", lift=0.02)
    p.add(tube([(x, y, z + tall - puff - 0.014) for x, y in line(-0.001)], 0.0080, 5, closed=True), FABRIC, "matte", lift=0.24)


def _seat(name, w, seats):
    """Kapitone sırtlı, kolları kıvrık koltuk. w: yarı eni."""
    p = Wood(name, smooth=46)
    inner = w - 0.240
    for sx in (1, -1):
        for y in (-0.520, 0.500):
            _foot(p, sx * (w - 0.110), y, 0.100)
    p.add(box((2 * w - 0.050, 1.120, 0.142), (0, 0.015, 0.169), 0.020), FABRIC, "matte", lift=-0.06)
    p.add(box((2 * w - 0.030, 1.140, 0.030), (0, 0.015, 0.105), 0.010), "wood_dark", "matte", lift=0.10)
    # Kollar: düz gövde, üstünde boydan boya kıvrım; önünde büzgülü rozet
    for s in (1, -1):
        x = s * (w - 0.130)
        p.add(box((0.190, 1.090, 0.500), (x, 0.015, 0.420), 0.030), FABRIC, "matte", lift=-0.02)
        p.add(turned([(0.060, 0.0), (0.112, 0.008), (0.130, 0.030), (0.130, 1.080), (0.110, 1.110), (0, 1.110)], 14, (x, -0.560, 0.670), (-HALF, 0, 0)), FABRIC, "matte", lift=0.04)
        p.add(ring(0.1140, 0.0085, (x, -0.5560, 0.670), 16, (HALF, 0, 0), 5), FABRIC, "matte", lift=0.24)
        fan = [(cos(2 * pi * k / 20) * (0.098 if k % 2 else 0.086), sin(2 * pi * k / 20) * (0.098 if k % 2 else 0.086)) for k in range(20)]
        verts = [Vector((x + a, -0.5640 if k % 2 else -0.5520, 0.670 + b)) for k, (a, b) in enumerate(fan)] + [Vector((x, -0.5560, 0.670))]
        p.add((verts, [[k, (k + 1) % 20, 20] for k in range(20)]), FABRIC, "matte", lift=0.0)
        p.add(orb((0.022, 0.012, 0.022), (x, -0.5620, 0.670), 9, 5), "gold_dark", "gilt", lift=0.06)
        for z in (0.170, 0.260, 0.350, 0.440, 0.530):  # döşeme çivileri
            for e in (1, -1):
                p.add(orb((0.0090, 0.0060, 0.0090), (x + e * 0.080, -0.5310, z), 6, 3), "gold_dark", "gilt", lift=0.06)
    # Sırt: baklava kapitone, tepesinde kıvrım
    face = lambda u, v, puff: ((u - 0.5) * 2 * (inner + 0.010), 0.345 + (1 - v) * 0.135 - 0.052 * puff, 0.360 + (1 - v) * 0.530)
    across = max(round(inner / 0.140), 3)
    p.add(quilted(face, across, 3, (0, 0.060, 0), 2), FABRIC, "matte", lift=0.04)
    for r in range(2, 6):
        for i in range(1 if r % 2 else 2, 2 * across, 2):
            x, y, z = face(i / 2 / across, r / 6, 0)
            p.add(orb((0.0130, 0.0070, 0.0130), (x, y - 0.0030, z), 6, 3), FABRIC, "matte", lift=0.26)
    p.add(box((2 * inner + 0.060, 0.160, 0.720), (0, 0.515, 0.540), 0.030), FABRIC, "matte", lift=-0.04)
    p.add(turned([(0.050, 0.0), (0.078, 0.012), (0.084, 0.040), (0.084, 2 * inner + 0.040), (0.078, 2 * inner + 0.068), (0.050, 2 * inner + 0.080)], 12, (-inner - 0.040, 0.512, 0.895), (0, HALF, 0)), FABRIC, "matte", lift=0.06)
    each = 2 * inner / seats
    for k in range(seats):
        _cushion(p, each - 0.006, 1.010, 0.238, 0.170, (-inner + each * (k + 0.5), -0.167))
    if seats > 1:  # kedinin tırmaladığı kol: çiziklerden pamuk çıkmış
        for k in range(4):
            a, b = (w - 0.082 - 0.030 * k, -0.5315, 0.590 - 0.012 * k), (w - 0.110 - 0.030 * k, -0.5315, 0.455 + 0.010 * k)
            mid = [(a[i] + b[i]) / 2 for i in range(3)]
            p.add(slab([(a[0], a[2]), (mid[0] + 0.0065, mid[2]), (b[0], b[2]), (mid[0] - 0.0065, mid[2])], 0.006, (0, -0.5315, 0)), "cream", "matte", lift=0.20)
        _throw(p, (-inner + 0.250, 0.170, 0.560), (1.18, 0.10, 0.42), "yellow")
    else:  # yamalı minder
        patch = [(-0.060, -0.042), (0.052, -0.050), (0.062, 0.040), (-0.052, 0.050)]
        p.add(slab([(x + 0.170, z + 0.318) for x, z in patch], 0.008, (0, -0.6725, 0)), "red", "matte", lift=0.04)
        for (x0, z0), (x1, z1) in zip(patch, patch[1:] + patch[:1]):
            for t in (0.2, 0.5, 0.8):
                x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
                p.add(orb((0.004 if abs(z1 - z0) < 0.05 else 0.011, 0.0030, 0.011 if abs(z1 - z0) < 0.05 else 0.004), (x + 0.170, -0.6770, z + 0.318), 5, 3), "cream", "matte", lift=0.20)
    return finish([p], (2 * w, 0.979, 1.280), reach=0.16)


def _throw(p, at, rot, color):
    """Kırlent: köşeleri sivri, biyeli, ortası düğmeli."""
    shape, edge = pillow(0.400, 0.400, 0.170, 6)
    p.add(placed(shape, at, rot), color, "matte", lift=-0.06)
    p.add(placed(tube(edge, 0.0070, 5, closed=True), at, rot), "red", "matte", lift=0.04)
    p.add(placed(orb((0.018, 0.018, 0.008), (0, 0, 0.0840), 8, 4), at, rot), "red", "matte", lift=0.10)


# --- Yataklar ---

def _post(p, x, y, high, ball=True):
    """Yatağın köşe direği; tepesinde topuz vardır."""
    top = high - 0.110
    p.add(turned([(0.050, 0.0), (0.070, 0.016), (0.074, 0.060), (0.056, 0.092), (0.066, 0.120), (0.066, top * 0.72), (0.052, top * 0.78), (0.068, top * 0.90), (0.068, top), (0.040, top + 0.012), (0.056, top + 0.050), (0.044, top + 0.090), (0, high)], 11, (x, y, 0)), "wood", "matte", lift=0.04)


def _bed(name, w, foot):
    """Kemerli başlık, kabarık yorgan, iki yastık. w: yarı eni; foot: ayak ucunda parmaklık var."""
    p = Wood(name, smooth=46)
    x = w - 0.075
    for s in (1, -1):
        _post(p, s * x, 1.110, 0.800)
        _post(p, s * x, -1.110, 0.640 if foot else 0.540)
        p.add(box((0.050, 2.120, 0.170), (s * (x + 0.006), 0, 0.215), 0.012), "wood", "matte", lift=-0.02)
    # Başlık: kemerli tahta, çerçevesi ve kalbi
    top = lambda u: 0.560 + 0.190 * (1 - (2 * u - 1) ** 2) ** 0.7
    span = x - 0.040
    arch = [((2 * u - 1) * span, top(u)) for u in (k / 14 for k in range(14, -1, -1))]
    p.add(placed(slab([(-span, 0.150), (span, 0.150)] + arch, 0.050), (0, 1.110, 0)), "wood", "matte", lift=0.02)
    p.add(tube([(a, 1.110, z + 0.006) for a, z in arch], 0.0340, 7), "wood_dark", "matte", lift=0.12)
    for s in (1, -1):
        p.add(placed(slab(heart(0.062), 0.012), (0, 1.110 - s * 0.028, 0.660)), "red", "matte", lift=0.0)
    if foot:  # ayak ucu: üst çıta ve torna parmaklıklar
        p.add(tube([(-span - 0.02, -1.110, 0.500), (span + 0.02, -1.110, 0.500)], 0.0360, 8), "wood_dark", "matte", lift=0.12)
        count = max(round(span / 0.150), 3)
        for k in range(count):
            p.add(turned([(0.022, 0.0), (0.034, 0.055), (0.024, 0.120), (0.030, 0.170), (0.020, 0.200)], 8, (-span + 2 * span * (k + 0.5) / count, -1.110, 0.290)), "wood_light", "matte", lift=0.0)
        p.add(box((2 * span + 0.030, 0.054, 0.190), (0, -1.110, 0.215), 0.012), "wood", "matte", lift=0.0)
    else:  # alçak, kemerli ayak tahtası
        low = [((2 * u - 1) * span, 0.340 + 0.130 * (1 - (2 * u - 1) ** 2) ** 0.7) for u in (k / 12 for k in range(12, -1, -1))]
        p.add(placed(slab([(-span, 0.120), (span, 0.120)] + low, 0.046), (0, -1.110, 0)), "wood", "matte", lift=0.0)
        p.add(tube([(a, -1.110, z + 0.004) for a, z in low], 0.0290, 7), "wood_dark", "matte", lift=0.12)
    line = lambda grow, r=0.080: round_rect(2 * w - 0.170 - 2 * grow, 2.120 - 2 * grow, r, 3)
    p.add(stacked([(line(0.020), 0.200), (line(0.0), 0.225), (line(0.0), 0.350), (line(0.030), 0.392), (line(0.160), 0.418)]), "cream", "matte", lift=0.10)
    # Yorgan: iki yandan sarkar, baklava dikişli
    half, head, end = w - 0.012, 0.300, -1.048
    reach = [(half, 0.130), (half - 0.004, 0.340), (half - 0.050, 0.425), (0, 0.432)]
    lens = [0.0]
    for a, b in zip(reach, reach[1:]):
        lens.append(lens[-1] + ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5)

    def across(u):
        t = (1 - abs(2 * u - 1)) * lens[-1]
        k = next(i for i in range(len(reach) - 1) if t <= lens[i + 1] + 1e-6)
        f = (t - lens[k]) / (lens[k + 1] - lens[k])
        q = [reach[k][i] + (reach[k + 1][i] - reach[k][i]) * f for i in (0, 1)]
        return q[0] * (1 if u > 0.5 else -1), q[1], t

    seam = []

    def place(u, v, puff):
        a, z, t = across(u)
        side = max(1 - t / lens[2], 0.0)
        out = 0.030 * puff
        wave = 0.010 * sin(19 * v + (2 if u > 0.5 else 0)) * side
        y = head + (end - head) * v
        at = Vector((a + (out * side * 0.35 + wave - 0.008) * (1 if u > 0.5 else -1), y, z + out * (1 - side)))
        if puff < 0.05:
            seam.append(at)
        return at

    count = max(round(half * 2.6 / 0.300), 4)
    verts, faces = quilted(place, count, 5, (0, 0, -0.012), 2)
    for i in faces.pop():  # altı açık kalır; kıvrılan kenarı içe döner
        verts[i] = Vector((verts[i].x * 0.985, verts[i].y, verts[i].z))
    stitched = lambda v, t, way: t - 0.20 if min((v - q).length for q in seam) < 0.030 else t + 0.05  # dikiş çizgisi koyu kalır
    p.add((verts, faces), FABRIC, "matte", tones=stitched)
    # Katlanmış çarşaf ucu
    fold = [[Vector(place(u, v, 0)) + Vector(((0.006 if u > 0.5 else -0.006) * (abs(2 * u - 1) > 0.7), 0, up)) for u in (k / 16 for k in range(17))] for v, up in ((-0.045, 0.004), (-0.050, 0.030), (0.0, 0.040), (0.110, 0.040), (0.120, 0.020))]
    verts, faces = cloth(fold, (0, 0, -0.010))
    front = len(verts) // 2
    verts = verts[:front] + [Vector((v.x * 0.985, v.y, v.z)) for v in verts[front:]]
    p.add((verts, faces), "white", "matte", lift=0.06)
    # Yastıklar
    spots = [(-w * 0.46, 0.07), (w * 0.46, -0.05)] if w > 1 else [(0.0, 0.04)]
    for a, turn in spots:
        wide = 0.830 if w > 1 else 0.900
        shape, edge = pillow(min(wide, 2 * w - 0.300), 0.520, 0.230, 7)
        at, rot = (a, 0.770, 0.535), (0.20, 0, turn)
        p.add(placed(shape, at, rot), "white", "matte", lift=0.02)
        p.add(placed(tube(edge, 0.0080, 5, closed=True), at, rot), "red", "matte", lift=0.10)
    return finish([p], (2 * w, 0.800, 2.400), reach=0.20)


def bed_floor():
    """Yer yatağı: tahta palet, içinden saman çıkan yamalı çuval, katlanmış battaniye."""
    p, dice = Wood("bed_floor", smooth=44), random.Random(12)
    for k in range(5):
        p.add(box((0.216, 2.400 - 0.030 * (k % 2), 0.034), (-0.480 + 0.240 * k, 0, 0.055), 0.007), "wood_dark", "matte", lift=0.10 + 0.06 * (k % 2))
    for y in (-0.980, 0.0, 0.980):
        p.add(box((1.160, 0.130, 0.038), (0, y, 0.019), 0.006), "wood_dark", "matte", lift=0.0)
    line = lambda grow: [(x * (1 + 0.012 * sin(5 * y)), y) for x, y in round_rect(1.120 - 2 * grow, 2.260 - 2 * grow, 0.120, 3)]
    p.add(stacked([(line(0.030), 0.072), (line(0.0), 0.095), (line(0.0), 0.140), (line(0.040), 0.176), (line(0.180), 0.190)]), "cream", "matte", lift=-0.16)
    p.add(tube([(x, y, 0.118) for x, y in line(-0.003)], 0.0080, 5, closed=True), "leather", "matte", lift=0.10)
    for x, y, a in ((0.330, -0.700, 0.2), (-0.360, 0.230, -0.3)):
        patch = [(x + cos(a + b) * r, y + sin(a + b) * r) for b, r in ((0.7, 0.125), (2.4, 0.120), (3.9, 0.130), (5.5, 0.118))]
        inlay(p, patch, 0.1895, "red" if x > 0 else "green", -0.04)
        for (x0, y0), (x1, y1) in zip(patch, patch[1:] + patch[:1]):
            for t in (0.2, 0.5, 0.8):
                q, way = Vector((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0.1915)), Vector((y1 - y0, x0 - x1, 0)).normalized() * 0.014
                p.add(beam(q - way, q + way, 0.0050), "white", "matte", lift=0.10)
    for k in range(26):  # dikişten fırlayan saman
        y, s = dice.uniform(-1.0, 1.0), dice.choice((1, -1))
        a = Vector((s * 0.545, y, 0.118))
        b = a + Vector((s * dice.uniform(0.035, 0.052), dice.uniform(-0.06, 0.06), dice.uniform(-0.02, 0.05)))
        p.add(beam(a, b, 0.0090, 0.0050), dice.choice(("yellow", "gold")), "matte", lift=dice.uniform(-0.1, 0.1))
    shape, edge = pillow(0.860, 0.560, 0.230, 7)
    at, rot = (0.030, 0.770, 0.290), (0.16, 0, 0.10)
    p.add(placed(shape, at, rot), "white", "matte", lift=-0.14)
    p.add(placed(tube(edge, 0.0080, 5, closed=True), at, rot), "white", "matte", lift=-0.30)
    for k, (w, d) in enumerate(((0.980, 0.760), (0.960, 0.740), (0.970, 0.750))):  # katlanmış battaniye
        ring_ = lambda grow, r=0.050: [(x - 0.020 + 0.012 * k, y - 0.420) for x, y in round_rect(w - 2 * grow, d - 2 * grow, r, 2)]
        z = 0.186 + 0.040 * k
        p.add(stacked([(ring_(0.016), z), (ring_(0.0), z + 0.012), (ring_(0.0), z + 0.028), (ring_(0.018), z + 0.039)]), "orange", "matte", lift=(-0.16, -0.06, -0.02)[k])
    for x in (-0.330, -0.290, 0.290, 0.330):
        inlay(p, [(x + 0.004 + a * 0.012, -0.420 + b * 0.345) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 0.305, "red_dark" if abs(x) > 0.3 else "cream", 0.04)
    return finish([p], (1.200, 0.450, 2.400), reach=0.16)


CATALOG = {"furniture": {
    "couch": lambda: _seat("couch", 1.200, 2), "armchair": lambda: _seat("armchair", 0.720, 1),
    "bed_double_a": lambda: _bed("bed_double_a", 1.240, False), "bed_double_b": lambda: _bed("bed_double_b", 1.240, True),
    "bed_single_a": lambda: _bed("bed_single_a", 0.640, False), "bed_floor": bed_floor,
}}
