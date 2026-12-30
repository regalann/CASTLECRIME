"""Kendi saati olan engeller: 3. şatonun büyük çanı, 6. şatonun su cetveli, 7. şatonun rüzgârını üfleyen bulut.

Hareketi visuals/ verir: `bell` ve `clapper` x ekseninde sallanır, `marker` suyla yükselir, `cheeks` şişer, `mouth` açılır.
"""
from math import cos, pi, sin

from gilding import (HALF, Piece, Vector, band, box, curve, finish, joined, leaf, melted, orb, placed, ring, slab, spiral, tube, turned, wire)
from height_gate import _bump, _star
from talking_doors import Skin

AXLE = 2.86      # m, çanın sallandığı mil
LIP = 1.28       # m, çanın ağzı


def _beam(a, b, wide, deep, bevel=0.02):
    """İki nokta arasında pahlı kereste; `wide` x'te, `deep` y'dedir."""
    a, b = Vector(a), Vector(b)
    way = b - a
    lean, slip = way.x / way.z, way.y / way.z
    verts, faces = box((wide, deep, way.z), (0, 0, 0), bevel)
    return [Vector(((a.x + b.x) / 2 + v.x + lean * v.z, (a.y + b.y) / 2 + v.y + slip * v.z, (a.z + b.z) / 2 + v.z)) for v in verts], faces


# --- 3. şato: büyük çan ---

def _pigeon(p, at, turn, tone):
    """Kirişte kafasını omzuna gömmüş uyuyan güvercin."""
    body = melted([orb((0.052, 0.080, 0.052), (0, 0.004, 0.052), 12, 8), orb((0.036, 0.036, 0.034), (0, -0.046, 0.102), 10, 7), orb((0.030, 0.050, 0.018), (0, 0.086, 0.056), 8, 6)], 0.008, 260)
    put = lambda shape: placed(shape, at, (0, 0, turn))
    p.add(put(body), "stone", "matte", lift=tone)
    for s in (1, -1):
        p.add(put(placed(leaf(0.115, 0.066, 0.014, bend=0.006), (s * 0.046, -0.034, 0.066), (-HALF - 0.12, s * 0.10, s * 0.16), (1, 1, 1))), "steel", "matte", lift=tone - 0.08)
        p.add(put(wire([(s * 0.027, -0.070, 0.104), (s * 0.032, -0.062, 0.099), (s * 0.034, -0.052, 0.104)], 0.0026, 4, 2)), "black", "matte")
    p.add(put(placed(turned([(0.010, 0), (0.007, 0.012), (0, 0.022)], 7), (0, -0.078, 0.096), (HALF + 0.35, 0, 0))), "orange", "glaze", lift=0.10)


def bell_great():
    """Uyuyan yüzlü büyük çan, kalın ahşap ayaklığında. bell mili, clapper kendi askısı çevresinde sallanır."""
    p = Piece("bell_great", smooth=40)
    foot, head = (1.42, 0.80), (1.12, 0.12)
    at = lambda s, t, k: (s * (foot[0] + (head[0] - foot[0]) * k), t * (foot[1] + (head[1] - foot[1]) * k), 0.10 + 2.88 * k)
    for s in (1, -1):
        for t in (1, -1):
            p.add(_beam(at(s, t, 0.0), at(s, t, 1.0), 0.170, 0.170, 0.024), "wood", "matte", lift=0.04 * t)
            q = at(s, t, 0.0)
            p.add(box((0.330, 0.330, 0.060), (q[0], q[1], 0.030), 0.014), "wood_dark", "matte", lift=0.05)
            p.add(box((0.236, 0.236, 0.110), (q[0] - s * 0.005, q[1] - t * 0.012, 0.115), 0.020), "iron", lift=0.10)
            p.add(joined([orb((0.017, 0.017, 0.017), (q[0] + a * 0.080, q[1] + b * 0.128 if c else q[1] + b * 0.080, 0.118), 6, 4) if c else orb((0.017, 0.017, 0.017), (q[0] + b * 0.128, q[1] + a * 0.080, 0.118), 6, 4)
                          for a in (1, -1) for b in (1, -1) for c in (1, 0)]), "steel", lift=0.16)
            for k in (0.36, 0.74):  # demir bilezikler
                q = at(s, t, k)
                p.add(box((0.186, 0.186, 0.040), q, 0.006), "iron", lift=0.12)
        # Yan kuşak, çaprazları ve yan altlık
        p.add(box((0.110, 1.300, 0.150), (s * 1.335, 0, 0.750), 0.020), "wood_dark", "matte", lift=0.06)
        for t in (1, -1):
            a, b = Vector((s * 1.330, t * 0.090, 0.800)), Vector((s * 1.215, t * 0.330, 1.780))
            p.add(_beam(a, b, 0.070, 0.090, 0.012), "wood_light", "matte", lift=0.0)
            p.add(placed(turned([(0.030, 0), (0.026, 0.012), (0, 0.018)], 9), (s * 1.392, t * 0.560, 0.750), (0, s * HALF, 0)), "steel", lift=0.10)
        # Milin yatağı
        p.add(box((0.250, 0.420, 0.110), (s * 1.120, 0, AXLE - 0.100), 0.024), "iron", lift=0.08)
        p.add(placed(turned([(0.112, -0.090), (0.124, -0.080), (0.124, 0.080), (0.112, 0.090)], 18), (s * 1.120, 0, AXLE), (0, HALF, 0)), "iron", lift=0.12)
        p.add(placed(turned([(0.074, 0), (0.078, 0.014), (0.050, 0.030), (0.030, 0.060), (0, 0.066)], 14), (s * 1.208, 0, AXLE), (0, s * HALF, 0)), "gold", lift=0.10)
        # Üst kirişe giden kavisli destek
        p.add(wire([(s * 1.080, 0, 2.520), (s * 0.990, 0, 2.780), (s * 0.800, 0, 2.960), (s * 0.620, 0, 3.030)], [0.050, 0.056, 0.056, 0.044], 8, 4), "wood_light", "matte", lift=0.02)
    # Üst kiriş, uçları oymalı; tepesinde ay ve yıldızlı alınlık
    end = [(1.120, 3.010), (1.380, 3.010), (1.420, 3.050), (1.400, 3.100), (1.450, 3.130), (1.440, 3.190), (1.120, 3.200)]
    outline = end + [(-x, z) for x, z in end[::-1]]
    p.add(slab(outline, 0.220), "wood_dark", "matte", lift=0.08)
    p.add(box((2.520, 0.260, 0.036), (0, 0, 3.214), 0.010), "wood", "matte", lift=0.10)
    for s in (1, -1):
        for x in (1.120, 0.520):
            p.add(box((0.070, 0.246, 0.214), (s * x, 0, 3.106), 0.008), "iron", lift=0.12)
            p.add(joined([orb((0.018, 0.014, 0.018), (s * x, t * 0.125, 3.106 + z), 6, 4) for t in (1, -1) for z in (0.060, -0.060)]), "steel", lift=0.16)
    crest = [(-0.420, 3.228), (0.420, 3.228), (0.330, 3.262), (0.250, 3.268), (0.215, 3.330), (0.120, 3.392), (0, 3.412), (-0.120, 3.392), (-0.215, 3.330), (-0.250, 3.268), (-0.330, 3.262)]
    p.add(slab(crest, 0.110), "wood_light", "matte", lift=0.04)
    for t in (1, -1):
        turn = (0, 0, 0 if t > 0 else pi)
        p.add(placed(_bump([(x, z + 3.322) for x, z in _star(0.062)], -0.055, 0.020, (0, 3.322)), rot=turn), "gold", lift=0.12)
    _pigeon(p, (0.720, 0, 3.230), 0.35, 0.06)
    _pigeon(p, (0.845, 0.010, 3.230), -0.25, 0.16)

    # Çan: ahşap başlık, tacı, gövdesi
    bell = Piece("bell", (0, 0, AXLE), smooth=48)
    bell.add(tube([(-1.200, 0, AXLE), (1.200, 0, AXLE)], 0.046, 10), "steel", lift=0.02)
    yoke = [(-0.500, AXLE - 0.060), (-0.440, AXLE - 0.110), (0.440, AXLE - 0.110), (0.500, AXLE - 0.060), (0.500, AXLE + 0.050), (0.260, AXLE + 0.105), (-0.260, AXLE + 0.105), (-0.500, AXLE + 0.050)]
    bell.add(slab(yoke, 0.230), "wood_dark", "matte", lift=0.06)
    for x in (-0.400, -0.150, 0.150, 0.400):
        bell.add(box((0.056, 0.256, 0.236), (x, 0, AXLE - 0.004), 0.008), "iron", lift=0.12)
    top = LIP + 1.250
    for k in range(6):  # taç kulpları
        a = 2 * pi * (k + 0.5) / 6
        q = lambda r, z: (cos(a) * r, sin(a) * r, z)
        bell.add(wire([q(0.080, AXLE - 0.120), q(0.150, AXLE - 0.170), q(0.180, top + 0.090), q(0.150, top + 0.010), q(0.120, top - 0.020)], [0.030, 0.034, 0.036, 0.034, 0.034], 8, 3), "gold", lift=0.02)
    bell.add(turned([(0.060, top - 0.02), (0.060, AXLE - 0.10)], 12), "iron", lift=0.04)
    outer = [(0.778, 0.0), (0.822, 0.012), (0.835, 0.045), (0.820, 0.085), (0.775, 0.150), (0.705, 0.250), (0.640, 0.370), (0.592, 0.520), (0.562, 0.700), (0.543, 0.880), (0.512, 1.010), (0.450, 1.120), (0.340, 1.200), (0.200, 1.238), (0, 1.250)]
    inner = [(0, 1.140), (0.330, 1.080), (0.430, 0.980), (0.470, 0.760), (0.510, 0.540), (0.590, 0.330), (0.690, 0.140), (0.752, 0.0)]
    shell = turned([(r, z + LIP) for r, z in inner + outer], 40)
    bell.add(shell, "gold_dark", lift=0.10)
    on = Skin(turned([(r, z + LIP) for r, z in outer], 40))
    belt = lambda z, r, thick: band([(r - 0.010, z - thick), (r + 0.012, z - thick * 0.7), (r + 0.016, z), (r + 0.012, z + thick * 0.7), (r - 0.010, z + thick)], 40)
    for z, r, thick in ((0.180, 0.752, 0.018), (0.235, 0.716, 0.010), (0.900, 0.538, 0.012), (0.965, 0.525, 0.018)):
        bell.add(belt(LIP + z, r, thick), "gold", lift=0.12)
    # Omuzda yıldız ve ay dizisi
    for k in range(14):
        a = 2 * pi * k / 14
        r, z = 0.470, LIP + 1.075
        shape = _star(0.046) if k % 2 == 0 else [(cos(b) * 0.040, sin(b) * 0.040) for b in (0.9 + (2 * pi - 1.8) * i / 9 for i in range(10))] + [(0.012 + cos(b) * 0.028, sin(b) * 0.028) for b in (2 * pi - 1.15 - (2 * pi - 2.3) * i / 7 for i in range(8))]
        bell.add(placed(placed(slab(shape, 0.020), rot=(-0.62, 0, 0)), (sin(a) * (r + 0.012), -cos(a) * (r + 0.012), z), (0, 0, a)), "gold", lift=0.20)
    # Uyuyan yüz: iki yanda birer tane, hangi yandan gelinse görünür
    m = LIP + 0.560
    parts = []
    for s in (1, -1):
        eye = [(s * (0.165 + 0.088 * cos(b)), m + 0.090 + 0.050 * sin(b)) for b in (-pi + pi * k / 6 for k in range(7))]
        parts.append((on.line(eye, [0.006, 0.012, 0.014, 0.015, 0.014, 0.012, 0.006], 0.004, 6, 4), "wood_dark", "matte", 0.02))
        for b in (-0.45, -0.95, -HALF - 0.62):
            x, z = s * (0.165 + 0.088 * cos(b)), m + 0.090 + 0.050 * sin(b)
            parts.append((on.line([(x, z), (x + s * 0.018 * (1 if b > -HALF else -0.4), z - 0.030)], [0.009, 0.003], 0.006, 5, 2), "wood_dark", "matte", 0.02))
        parts.append((on.line([(s * 0.090, m + 0.215), (s * 0.165, m + 0.243), (s * 0.245, m + 0.225)], [0.007, 0.017, 0.006], 0.004, 7, 4), "gold", "gilt", 0.16))
        parts.append((on.patch(s * 0.262, m - 0.055, 0.062, 0.048, 0.010, n=14), "copper", "glaze", 0.20))
    parts.append((placed(orb((0.044, 0.040, 0.036), (0, 0, 0), 12, 8), on.at(0, m + 0.012, 0.010)), "gold", "gilt", 0.20))
    parts.append((on.line([(-0.105, m - 0.085), (-0.055, m - 0.118), (0, m - 0.128), (0.055, m - 0.118), (0.105, m - 0.085)], [0.006, 0.012, 0.014, 0.012, 0.006], 0.004, 6, 4), "wood_dark", "matte", 0.02))
    for turn in (0, pi):
        for shape, color, kind, lift in parts:
            bell.add(placed(shape, rot=(0, 0, turn)), color, kind, lift=lift)

    # Dil: topuzlu, ucunda püsküllü çekme ipi
    hang = LIP + 1.120
    c = Piece("clapper", (0, 0, hang), smooth=45, parent="bell")
    c.add(ring(0.040, 0.014, (0, 0, hang), 12, (0, HALF, 0), 6), "iron", lift=0.08)
    c.add(turned([(0.018, hang - 0.035), (0.030, hang - 0.300), (0.036, LIP + 0.200), (0.050, LIP + 0.150)], 10), "iron", lift=0.06)
    c.add(turned([(0.048, LIP + 0.160), (0.120, LIP + 0.110), (0.150, LIP + 0.020), (0.130, LIP - 0.070), (0.060, LIP - 0.115), (0.034, LIP - 0.140), (0.040, LIP - 0.170), (0, LIP - 0.180)], 16), "iron", lift=0.10)
    c.add(wire([(0, 0, LIP - 0.165), (0.008, 0, LIP - 0.320), (-0.004, 0, LIP - 0.470)], 0.015, 6, 3), "red", "matte", lift=0.08)
    c.add(turned([(0, LIP - 0.448), (0.030, LIP - 0.460), (0.030, LIP - 0.490), (0.022, LIP - 0.500), (0.044, LIP - 0.600), (0.048, LIP - 0.640), (0, LIP - 0.640)], 10), "red", "matte", lift=0.12)
    c.add(ring(0.026, 0.008, (0, 0, LIP - 0.496), 10, tube_sides=5), "gold", lift=0.10)
    return finish([p, bell, c], reach=0.30)


# --- 6. şato: su cetveli ---

def tide_gauge():
    """Mahzen duvarındaki su cetveli: mavi çizgi 1,80 m, kırmızı 2,05 m. marker (korsan ördek) suyla çubuğunda yükselir."""
    p = Piece("tide_gauge", smooth=42)
    # Üç tahta, demir kuşaklar, halat çerçeve
    for i, x in enumerate((-0.139, 0, 0.139)):
        p.add(box((0.134, 0.046, 2.640 - 0.030 * abs(i - 1)), (x, -0.024, 1.340), 0.010), "wood", "matte", lift=(0.02, -0.06, 0.05)[i])
    p.add(box((0.400, 0.020, 2.500), (0, -0.012, 1.340), 0), "wood_dark", "matte", lift=-0.15)
    # Suyun rengi: 1,80'e kadar koyudan açığa mavi, üstü tehlike
    p.add(box((0.318, 0.012, 1.740), (0, -0.0500, 0.930), 0), "blue", "matte", tones=lambda v, t, way: 0.06 + 0.40 * v.z)
    p.add(box((0.318, 0.012, 0.236), (0, -0.0506, 1.924), 0), "cream", "matte", lift=0.0)
    p.add(box((0.318, 0.012, 0.500), (0, -0.0500, 2.302), 0), "red", "matte", lift=-0.06)
    for i in range(13):
        z, long = 0.200 * (i + 1), 0.150 if (i + 1) % 5 == 0 else 0.090
        if z < 2.10:
            p.add(box((long, 0.010, 0.020), (0.152 - long / 2, -0.0600, z), 0.003), "white", "matte", lift=0.14)
    # 1,80'de dalga dalga su çizgisi, 2,05'te can simidi rengi kırmızı çizgi
    wave = [(-0.186 + 0.372 * k / 18, 1.800 + 0.013 * sin(k * 2 * pi / 4.5)) for k in range(19)]
    p.add(tube([(x, -0.062, z) for x, z in wave], 0.0150, 6), "blue", "glaze", lift=0.14)
    p.add(tube([(x, -0.062, z - 0.050) for x, z in wave[2:17]], 0.0075, 5), "white", "matte", lift=0.10)
    p.add(tube([(-0.190, -0.062, 2.050), (0.190, -0.062, 2.050)], 0.0150, 7), "red", "glaze", lift=0.10)
    for s in (1, -1):
        for z in (1.800, 2.050):
            p.add(orb((0.024, 0.022, 0.024), (s * 0.188, -0.060, z), 9, 6), "gold", lift=0.12)
    # Kuru kafa, çapraz kemikler
    z = 2.330
    for s in (1, -1):
        a, b = Vector((-s * 0.105, -0.064, z - 0.145)), Vector((s * 0.105, -0.064, z - 0.035))
        bone = [tube([a, b], 0.0125, 7)] + [orb((0.020, 0.014, 0.020), q + Vector((dx, 0, dz)), 8, 5) for q, dx, dz in ((a, 0.006 * s, -0.016), (a, -0.016 * s, 0.008), (b, -0.006 * s, 0.016), (b, 0.016 * s, -0.008))]
        p.add(joined(bone), "white", "matte", lift=0.06)
    p.add(melted([orb((0.074, 0.034, 0.066), (0, -0.074, z + 0.030), 14, 9), orb((0.044, 0.030, 0.034), (0, -0.076, z - 0.034), 10, 7)], 0.008, 380), "white", "glaze", lift=0.14)
    p.add(joined([orb((0.020, 0.012, 0.024), (s * 0.030, -0.103, z + 0.026), 9, 6) for s in (1, -1)] + [orb((0.007, 0.008, 0.011), (0, -0.106, z - 0.004), 6, 4)] + [box((0.004, 0.008, 0.026), (x, -0.102, z - 0.046), 0) for x in (-0.014, 0, 0.014)]), "black", "matte")
    # Halat: çevresini dolanır, tepede düğüm
    loop = [(-0.206, 0.040), (0.206, 0.040), (0.206, 2.560), (0.120, 2.672), (-0.120, 2.672), (-0.206, 2.560)]
    way = []
    for (x0, z0), (x1, z1) in zip(loop, loop[1:] + loop[:1]):
        n = max(int(((x1 - x0) ** 2 + (z1 - z0) ** 2) ** 0.5 / 0.034), 2)
        way += [Vector((x0 + (x1 - x0) * k / n, -0.034, z0 + (z1 - z0) * k / n)) for k in range(n)]
    for _ in range(2):  # köşeler yumuşar
        way = [(way[i - 1] + v * 2 + way[(i + 1) % len(way)]) / 4 for i, v in enumerate(way)]
    for q in range(2):
        line = []
        for i, v in enumerate(way):
            ahead = (way[(i + 1) % len(way)] - way[i - 1]).normalized()
            side, b = Vector((-ahead.z, 0, ahead.x)), 2 * pi * (round(len(way) / 6) * i / len(way) + q / 2)
            line.append(v + side * cos(b) * 0.011 + Vector((0, sin(b) * 0.011, 0)))
        p.add(tube(line, 0.0135, 5, closed=True), "cream", "matte", lift=-0.02 - 0.08 * q)
    # Ahtapot kolu altından sarılıp çıkar; dibinde midyeler, denizyıldızı
    arm = [(0.330, -0.030, 0.020), (0.300, -0.050, 0.180), (0.215, -0.082, 0.330), (0.060, -0.094, 0.420), (-0.075, -0.092, 0.520), (-0.100, -0.092, 0.640), (-0.020, -0.090, 0.720), (0.060, -0.088, 0.690), (0.066, -0.086, 0.620), (0.020, -0.086, 0.604)]
    size = [0.050, 0.048, 0.043, 0.038, 0.033, 0.028, 0.023, 0.018, 0.013, 0.007]
    p.add(wire(arm, size, 10, 4), "purple", "glaze", lift=0.06)
    path = curve(arm, 4)
    cups = [orb((0.012, 0.009, 0.012), path[i] + Vector((0.6 * size[min(i // 4, 9)] * (1 if i < 12 else -0.4), -size[min(i // 4, 9)] * 0.86, 0)), 7, 4) for i in range(5, 34, 3)]
    p.add(joined(cups), "pink", "matte", lift=0.12)
    star = [(sin(pi * k / 5) * (0.066 if k % 2 == 0 else 0.030) - 0.120, cos(pi * k / 5) * (0.066 if k % 2 == 0 else 0.030) + 1.110) for k in range(10)]
    p.add(_bump(star, -0.056, 0.026, (-0.120, 1.110)), "orange", "matte", lift=0.12)
    for x, z, r in ((-0.150, 0.150, 0.026), (-0.108, 0.120, 0.020), (-0.160, 0.215, 0.018), (0.150, 0.560, 0.018)):
        p.add(placed(turned([(r, 0), (r * 0.80, r * 0.7), (r * 0.42, r * 1.05), (r * 0.30, r * 0.80), (0, r * 0.70)], 9, lobes=0), (x, -0.054, z), (HALF, 0, 0)), "stone", "matte", lift=0.12)
    # Ördeğin pirinç çubuğu
    x, y = -0.300, -0.080
    p.add(tube([(x, y, 0.030), (x, y, 2.560)], 0.0105, 8), "gold", lift=0.08)
    for z in (0.030, 2.560):
        p.add(tube([(x, y, z), (x + 0.050, y + 0.030, z), (-0.200, -0.030, z)], 0.0110, 7), "gold", lift=0.02)
        p.add(orb(0.021, (x, y, z), 10, 7), "gold", lift=0.14)

    # Şamandıra: can simidinde korsan ördek
    m = Piece("marker", (x, y, 0.0), smooth=50)
    for k in range(8):
        a0 = 2 * pi * k / 8
        m.add(tube([(x + cos(a) * 0.088, y - 0.004 + sin(a) * 0.070, 0.0) for a in (a0 + pi / 4 * i / 4 for i in range(5))], 0.0300, 8), "red" if k % 2 else "white", "glaze", lift=0.08)
    duck = melted([orb((0.074, 0.062, 0.050), (x, y - 0.006, 0.042), 14, 9), orb((0.050, 0.048, 0.048), (x + 0.018, y - 0.016, 0.122), 12, 8), orb((0.026, 0.030, 0.024), (x - 0.070, y - 0.002, 0.072), 8, 6)], 0.008, 520)
    m.add(duck, "yellow", "glaze", lift=0.10)
    beak = [(x + 0.026, y - 0.058, 0.118), (x + 0.032, y - 0.086, 0.114), (x + 0.036, y - 0.104, 0.116)]
    m.add(wire(beak, [0.020, 0.019, 0.008], 8, 3, squash=0.6), "orange", "glaze", lift=0.12)
    m.add(orb((0.0085, 0.006, 0.0110), (x + 0.044, y - 0.054, 0.138), 7, 5), "black", "glaze", lift=-0.05)
    m.add(orb((0.0140, 0.006, 0.0150), (x + 0.000, y - 0.060, 0.138), 9, 5), "black", "matte", lift=0.02)  # göz bandı
    m.add(tube([(x - 0.036, y - 0.030, 0.132), (x + 0.000, y - 0.062, 0.141), (x + 0.040, y - 0.052, 0.160), (x + 0.066, y - 0.014, 0.162)], 0.0035, 4), "black", "matte")
    m.add(turned([(0.054, 0.150), (0.056, 0.158), (0.050, 0.176), (0.034, 0.192), (0, 0.198)], 14, (x + 0.018, y - 0.014, 0)), "red", "matte", lift=0.10)
    for a, long in ((0.5, 0.046), (1.0, 0.040)):
        m.add(placed(leaf(long, 0.022, 0.007, bend=0.006), (x - 0.034, y - 0.004, 0.158), (0, -HALF - a, 0)), "red", "matte", lift=0.02)
    return finish([p], floor=False, reach=0.14) + finish([m], floor=False, reach=0.08)


# --- 7. şato: rüzgârı üfleyen bulut ---

def wind_face():
    """Yanaklarını şişirip üfleyen bulut: rüzgârın geldiği yer. Boşlukta süzülür, başlangıç noktası ortasıdır, yüzü -Y'ye bakar."""
    p = Piece("wind_face", smooth=70)
    puffs = [orb((0.560, 0.420, 0.500), (0, 0, 0.020), 22, 14), orb((0.420, 0.330, 0.380), (0.460, 0.050, -0.060), 18, 12), orb((0.420, 0.330, 0.380), (-0.460, 0.050, -0.060), 18, 12),
             orb((0.340, 0.300, 0.320), (0.240, 0.040, 0.360), 16, 11), orb((0.300, 0.280, 0.290), (-0.190, 0.040, 0.420), 16, 11), orb((0.240, 0.220, 0.220), (0.800, 0.090, -0.140), 14, 10),
             orb((0.220, 0.210, 0.200), (-0.800, 0.090, -0.120), 14, 10), orb((0.260, 0.240, 0.200), (0.250, 0.060, -0.370), 14, 10), orb((0.260, 0.240, 0.200), (-0.230, 0.060, -0.370), 14, 10), orb((0.200, 0.180, 0.160), (0.030, 0.060, -0.440), 12, 9)]
    body = melted(puffs, 0.030, 2600)
    p.add(body, "white", "matte", tones=lambda v, t, way: max(0.30, min(0.98, 0.70 + 0.30 * way.z + 0.12 * v.z)))
    on = Skin(body)
    # Kıvrımlar: yandan süzülen rüzgâr kuyrukları
    for s in (1, -1):
        p.add(wire([on.at(s * 0.560, 0.080, -0.01)] + spiral((s * 0.690, on.at(s * 0.690, 0.060).y - 0.010, 0.060), pi if s > 0 else 0, -s, 0.130, 0.034, 1.25, 12), [0.012] + [0.026] * 6 + [0.022, 0.014], 7, 2), "blue", "matte", lift=0.26)
        p.add(wire([(s * 0.900, 0.110, -0.230), (s * 1.050, 0.120, -0.300), (s * 1.190, 0.120, -0.250), (s * 1.230, 0.115, -0.150), (s * 1.160, 0.110, -0.110), (s * 1.120, 0.110, -0.160)], [0.070, 0.056, 0.044, 0.032, 0.022, 0.012], 9, 4), "white", "matte", lift=0.16)
    for x, z, r in ((0.250, 0.420, 0.110), (-0.250, 0.490, 0.090)):
        y = on.at(x, z).y
        p.add(wire(spiral((x, y - 0.006, z), 0.4, 1, r, 0.024, 1.0, 10), [0.010, 0.018, 0.018, 0.010], 6, 1), "blue", "matte", lift=0.30)
    # Gözler: iri, parlak; kaşlar muzip
    for s in (1, -1):
        eye = on.at(s * 0.205, 0.130, -0.030)
        p.add(placed(orb((0.092, 0.050, 0.118), (0, 0, 0), 16, 10), eye, (0, 0, s * 0.16)), "black", "glaze", tones=lambda v, t, way: 0.14 + 0.20 * max(0.0, -v.z + eye.z) / 0.118)
        p.add(placed(orb((0.032, 0.020, 0.038), (0, 0, 0), 10, 7), eye + Vector((-0.028, -0.044, 0.046))), "white", "glaze", lift=0.40)
        p.add(placed(orb((0.015, 0.012, 0.018), (0, 0, 0), 8, 5), eye + Vector((0.030, -0.045, -0.040))), "white", "glaze", lift=0.36)
        p.add(on.line([(s * 0.090, 0.292), (s * 0.200, 0.345), (s * 0.325, 0.322)], [0.012, 0.030, 0.010], 0.004, 8, 4), "blue", "matte", lift=0.02)
    p.add(placed(orb((0.058, 0.052, 0.046), (0, 0, 0), 12, 8), on.at(0, 0.030, 0.016)), "blue", "glaze", lift=0.24)
    # Yanaklar: içine hava alınca şişer
    cheeks = Piece("cheeks", (0, -0.280, -0.130), smooth=70, parent="wind_face")
    for s in (1, -1):
        c = Vector((s * 0.300, -0.300, -0.120))
        cheeks.add(orb((0.205, 0.170, 0.185), c, 18, 12), "white", "matte", tones=lambda v, t, way: max(0.4, min(0.98, 0.76 + 0.24 * way.z)))
        cheeks.add(Skin(orb((0.205, 0.170, 0.185), c, 24, 16)).patch(c.x + s * 0.020, c.z + 0.012, 0.100, 0.082, 0.006, n=18), "pink", "matte", lift=0.12)
    # Büzülmüş ağız: üflerken açılır
    lips = on.at(0, -0.175)
    mouth = Piece("mouth", lips, smooth=60, parent="wind_face")
    mouth.add(placed(turned([(0.030, 0.030), (0.052, 0.074), (0.082, 0.070), (0.096, 0.036), (0.084, 0.0), (0.060, -0.030)], 20), lips, (HALF, 0, 0)), "pink", "glaze", lift=0.02)
    mouth.add(placed(turned([(0.050, 0.036), (0, 0.030)], 18), lips, (HALF, 0, 0)), "black", "matte", tones=lambda v, t, way: 0.08)
    return finish([p, cheeks, mouth], floor=False, reach=0.30)


CATALOG = {"obstacles": {"bell_great": bell_great, "tide_gauge": tide_gauge, "wind_face": wind_face}}
