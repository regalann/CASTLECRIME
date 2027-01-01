"""Saklanma yerleri: dolap, sandık, cibinlikli yatak, perde.

Hepsi ahşap, pirinç ve kumaştandır, üstlerinde taş yoktur: uzaktan ganimet sanılmasınlar. İç ölçüler core/tuning'deki
en büyük boylara göredir. İlk parça gövdedir; sonrakiler menteşesi kendi başlangıç noktasında olan hareketli parçalardır.
"""
from math import cos, exp, pi, sin

from gilding import (HALF, Piece, Vector, ball, box, curve, cylinder, finish, joined, leaf, moulding, orb, placed, ring, slab, spiral,
                     tube, turned, wire)
from hoard import hoop, staves

# (en, boy, derinlik) m
SIZE = {"hide_wardrobe": (1.260, 2.460, 0.883), "hide_chest": (1.428, 1.022, 0.916), "hide_bed": (2.137, 2.375, 2.520),
        "hide_curtain": (2.651, 3.120, 0.392)}


# --- Kumaş ---

def cloth(rows, back=(0, 0.012, 0)):
    """Kumaş: rows üstten alta, her biri soldan sağa köşe sıralarıdır. Arka yüzü `back` kadar ötededir, kenarları kapalıdır."""
    m, n = len(rows), len(rows[0])
    front = [Vector(v) for row in rows for v in row]
    verts, k = front + [v + Vector(back) for v in front], m * n
    faces = []
    for r in range(m - 1):
        for i in range(n - 1):
            a, b = r * n + i, (r + 1) * n + i
            faces += [[a, b, b + 1, a + 1], [k + a, k + a + 1, k + b + 1, k + b]]
    edge = list(range(n)) + [r * n + n - 1 for r in range(1, m)] + list(range(m * n - 2, (m - 1) * n - 1, -1)) + [r * n for r in range(m - 2, 0, -1)]
    faces += [[a, b, k + b, k + a] for a, b in zip(edge, edge[1:] + edge[:1])]
    return verts, faces


def quilted(place, across, along, back, per=3):
    """Baklava dikişli kabarık yüzey: place(u, v, kabarıklık) -> köşe; u ve v 0-1. across, along: iki yöndeki baklava sayısı."""
    m, n = along * per + 1, across * per + 1
    verts = []
    for r in range(m):
        for i in range(n):
            a, b = i / per * pi / 2, r / per * pi / 2
            verts.append(Vector(place(i / (n - 1), r / (m - 1), abs(sin(a + b) * sin(a - b)) ** 0.55)))
    edge = list(range(n)) + [r * n + n - 1 for r in range(1, m)] + list(range(m * n - 2, (m - 1) * n - 1, -1)) + [r * n for r in range(m - 2, 0, -1)]
    base = len(verts)
    verts += [verts[i] + Vector(back) for i in edge]
    faces = []
    for r in range(m - 1):
        for i in range(n - 1):
            q = [r * n + i, (r + 1) * n + i, (r + 1) * n + i + 1, r * n + i + 1]
            j, k = i % (2 * per), r % (2 * per)
            faces += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if (j < per) == (k < per) else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]  # dikiş kareyi bu köşegenden böler
    faces += [[a, b, base + (j + 1) % len(edge), base + j] for j, (a, b) in enumerate(zip(edge, edge[1:] + edge[:1]))]
    return verts, faces + [list(range(base, len(verts)))]


def pillow(w, l, tall, grid=8):
    """Köşeleri sivri, kenarları içe çekik yastık; ortası başlangıç noktasındadır. (şekil, kenarın yolu) döndürür."""
    def at(i, k, side):
        u, v = 2 * i / grid - 1, 2 * k / grid - 1
        z = tall / 2 * ((1 - abs(u) ** 2.6) * (1 - abs(v) ** 2.6)) ** 0.62
        return Vector((u * w / 2 * (1 - 0.09 * (1 - v * v)), v * l / 2 * (1 - 0.12 * (1 - u * u)), side * z))

    edge = [(i, 0) for i in range(grid)] + [(grid, k) for k in range(grid)] + [(i, grid) for i in range(grid, 0, -1)] + [(0, k) for k in range(grid, 0, -1)]
    index, verts, faces = {}, [], []
    for side in (1, -1):
        for k in range(grid + 1):
            for i in range(grid + 1):
                key = (i, k, 0 if (i, k) in edge else side)
                if key not in index:
                    index[key] = len(verts)
                    verts.append(at(i, k, side))
        pick = lambda i, k: index[(i, k, 0 if (i, k) in edge else side)]
        faces += [[pick(i, k), pick(i + 1, k), pick(i + 1, k + 1), pick(i, k + 1)] for k in range(grid) for i in range(grid)]
    return (verts, faces), [at(i, k, 0) for i, k in edge]


def tassel(p, at, long=0.09, color="gold", r=0.016):
    """Püskül; `at` asıldığı yerdir."""
    x, y, z = at
    p.add(orb(r * 0.95, (x, y, z - r * 0.8), 6, 4), color, lift=0.10)
    p.add(turned([(r * 0.5, z - r * 1.4), (r * 1.15, z - long * 0.65), (r * 1.4, z - long), (0, z - long)], 7, (x, y, 0)), color, "matte", lift=0.05)


def rivets(p, points, r=0.013, way="y"):
    size = {"y": (r, r * 0.6, r), "x": (r * 0.6, r, r)}[way]
    p.add(joined([orb(size, q, 6, 4) for q in points]), "iron", lift=0.22)


# --- Dolap ---

def _column(p, x, y, low, high, r):
    """Yivli köşe sütunu."""
    p.add(turned([(r, low), (r, low + 0.05), (r * 0.70, low + 0.065), (r * 0.98, low + 0.09), (r * 0.72, low + 0.12)], 14, (x, y, 0)), "wood_dark", "matte", lift=0.06)
    p.add(turned([(r * 0.70, low + 0.12, 0.10), (r * 0.94, low + 0.16, 0.26), (r * 0.94, high - 0.16, 0.26), (r * 0.70, high - 0.12, 0.10)], 28, (x, y, 0), lobes=7), "wood", "matte", lift=0.06)
    p.add(turned([(r * 0.72, high - 0.12), (r * 0.98, high - 0.09), (r * 0.70, high - 0.065), (r, high - 0.05), (r, high)], 14, (x, y, 0)), "wood_dark", "matte", lift=0.06)
    p.add(ring(r * 0.80, 0.007, (x, y, low + 0.125), 12, tube_sides=5), "gold")
    p.add(ring(r * 0.80, 0.007, (x, y, high - 0.125), 12, tube_sides=5), "gold")


def _inset(p, size, at, way, deep=0.014, color="wood", lift=0.05):
    """Kabartma pano: çıtadan çerçeve, ortasında pahlı tahta. way: baktığı yönün dönüşü (Z)."""
    w, h = size
    put = lambda shape: placed(shape, at, (0, 0, way))
    for s in (1, -1):
        p.add(put(box((0.022, deep * 1.5, h), (s * (w / 2 - 0.011), 0, 0), 0.005)), "wood_dark", "matte", lift=0.12)
        p.add(put(box((w - 0.044, deep * 1.4, 0.022), (0, 0, s * (h / 2 - 0.011)), 0.005)), "wood_dark", "matte", lift=0.12)
    x, z = w / 2 - 0.034, h / 2 - 0.034
    outer, inner = [(-x, -z), (x, -z), (x, z), (-x, z)], [(-x + 0.030, -z + 0.030), (x - 0.030, -z + 0.030), (x - 0.030, z - 0.030), (-x + 0.030, z - 0.030)]
    verts = [Vector((a, y, b)) for loop, y in ((outer, deep * 0.5), (outer, -deep * 0.15), (inner, -deep * 0.72)) for a, b in loop]
    faces = [[0, 1, 2, 3], [8, 9, 10, 11]] + [[4 * r + i, 4 * r + (i + 1) % 4, 4 * r + 4 + (i + 1) % 4, 4 * r + 4 + i] for r in range(2) for i in range(4)]
    p.add(put((verts, faces)), color, "matte", lift=lift)


def hide_wardrobe():
    """İçi 1,02 x 0,72 x 2,05 m."""
    p = Piece("hide_wardrobe", smooth=38)
    p.add(box((1.200, 0.840, 0.070), (0, 0, 0.035), 0.014), "wood_dark", "matte")
    p.add(box((1.160, 0.810, 0.040), (0, 0, 0.082), 0.014), "wood_dark", "matte", lift=0.10)
    for s in (1, -1):
        p.add(box((0.062, 0.780, 2.070), (s * 0.541, 0, 1.125), 0.010), "wood", "matte", lift=-0.06)
        for z, h in ((0.580, 0.860), (1.590, 1.040)):  # yan yüzdeki panolar
            for y in (-0.150, 0.195):
                _inset(p, (0.315, h), (s * 0.576, y, z), s * HALF)
        _column(p, s * 0.555, -0.375, 0.100, 2.160, 0.045)
    for k in range(6):  # arka tahtalar
        p.add(box((0.178, 0.040, 2.070), (-0.455 + 0.182 * k, 0.3625, 1.125), 0.007), "wood", "matte", lift=-0.16 + 0.05 * (k % 2))
    # Taç: basamaklı korniş, diş sırası, oymalı alınlık
    p.add(box((1.190, 0.830, 0.030), (0, 0, 2.173), 0.008), "wood_dark", "matte", lift=0.04)
    p.add(box((1.228, 0.856, 0.036), (0, 0, 2.204), 0.012), "wood", "matte", lift=0.06)
    p.add(box((1.260, 0.880, 0.040), (0, 0, 2.240), 0.014), "wood_dark", "matte", lift=0.08)
    p.add(joined([box((0.030, 0.016, 0.024), (-0.525 + 0.075 * k, -0.420, 2.173), 0.004) for k in range(15)]), "wood_light", "matte", lift=-0.02)
    # Alınlığı ayrı parçadır: şatoda yerine oranınki geçer (hide_crowns.py, visuals/rooms/hiding_looks.gd)
    top = Piece("wardrobe_crest", smooth=38)
    crest = curve([(-0.560, 0, 2.256), (-0.500, 0, 2.292), (-0.360, 0, 2.292), (-0.235, 0, 2.330), (-0.150, 0, 2.392), (-0.070, 0, 2.400), (0, 0, 2.446),
                   (0.070, 0, 2.400), (0.150, 0, 2.392), (0.235, 0, 2.330), (0.360, 0, 2.292), (0.500, 0, 2.292), (0.560, 0, 2.256)], 3)
    top.add(slab([(v.x, v.z) for v in crest], 0.050, (0, -0.372, 0)), "wood", "matte", lift=0.02)
    top.add(tube([(v.x, -0.390, v.z) for v in crest], 0.013, 6), "wood_dark", "matte", lift=0.16)
    for s in (1, -1):
        top.add(wire(spiral((s * 0.158, -0.398, 2.334), -HALF, -s, 0.044, 0.010, 1.1, 10), [0.011, 0.010, 0.007], 6, 1), "wood_dark", "matte", lift=0.16)
        top.add(placed(leaf(0.180, 0.034, 0.016), (s * 0.262, -0.401, 2.286), (0, s * HALF, 0)), "wood_dark", "matte", lift=0.18)
        top.add(orb((0.028, 0.018, 0.028), (s * 0.500, -0.392, 2.300), 9, 6), "wood_dark", "matte", lift=0.14)
    top.add(placed(turned([(0.056, 0), (0.060, 0.012), (0.048, 0.018), (0.046, 0.014)], 20), (0, -0.394, 2.366), (HALF, 0, 0)), "wood_dark", "matte", lift=0.10)
    moon = [(cos(a) * 0.034, sin(a) * 0.034) for a in (0.956 + (2 * pi - 1.912) * k / 14 for k in range(15))]  # hilal: gece dolabı
    moon += [(0.016 + cos(a) * 0.028, sin(a) * 0.028) for a in (2 * pi - 1.442 - (2 * pi - 2.884) * k / 10 for k in range(1, 10))]
    top.add(slab(moon, 0.010, (0.006, -0.4135, 2.366)), "gold", lift=0.08)
    top.add(orb(0.024, (0, -0.372, 2.436), 9, 6), "wood_dark", "matte", lift=0.14)
    # İçi: askılık, iki yanda boş askılar
    p.add(cylinder(0.014, 1.040, (-0.520, 0.050, 2.090), 8, (0, HALF, 0)), "iron")
    for x, lean in ((-0.455, 0.12), (-0.395, -0.10), (0.440, 0.08)):
        p.add(wire([(x, 0.052, 2.050), (x, 0.030, 2.074), (x, 0.048, 2.108), (x, 0.072, 2.092), (x, 0.060, 2.064), (x, 0.050, 2.030)], 0.0045, 5, 3), "iron")
        p.add(wire([(x - lean, -0.150, 1.950), (x - lean * 0.3, -0.060, 2.004), (x, 0.050, 2.028), (x + lean * 0.3, 0.160, 2.004), (x + lean, 0.250, 1.950)], [0.011, 0.013, 0.015, 0.013, 0.011], 6, 3), "wood_light", "matte")
    parts = [p, top]
    for s, side in ((1, "right"), (-1, "left")):  # bakana göre sağ kapak +X'tedir
        d = Piece(f"wardrobe_door_{side}", (s * 0.505, -0.385, 0.100), smooth=38)
        for x in (0.035, 0.473):
            d.add(box((0.060, 0.040, 2.030), (s * x, -0.385, 1.125), 0.008), "wood", "matte", lift=0.04)
        for z, h in ((0.190, 0.160), (1.120, 0.050), (2.080, 0.120)):
            d.add(box((0.400, 0.034, h), (s * 0.254, -0.385, z), 0.007), "wood", "matte", lift=0.02)
        # Panjur: içerideki aralıklardan dışarıyı görür. Aralıkların ortası HideSpot.GAP'tedir.
        for i in range(17):
            if i != 8:  # orta kayıt
                d.add(box((0.390, 0.052, 0.015), (s * 0.254, -0.385, 0.32 + 0.10 * i), 0.004, (0.5, 0, 0)), "wood_light", "matte", lift=0.02)
        for x in (0.069, 0.439):  # panjurun iki yanında ince çıta
            for z0, z1 in ((0.275, 1.090), (1.150, 2.015)):
                d.add(box((0.012, 0.014, z1 - z0), (s * x, -0.402, (z0 + z1) / 2), 0.004), "wood_dark", "matte", lift=0.12)
        _inset(d, (0.350, 0.120), (s * 0.254, -0.404, 0.190), 0, 0.012)
        for t in (1, -1):  # üst kayıtta yaprak
            d.add(placed(leaf(0.130, 0.040, 0.014), (s * 0.254 + t * 0.012, -0.404, 2.080), (0, t * HALF, 0)), "wood_dark", "matte", lift=0.14)
        d.add(orb((0.018, 0.012, 0.018), (s * 0.254, -0.406, 2.080), 9, 6), "gold", lift=0.05)
        for z in (0.330, 1.120, 1.900):  # menteşeler
            d.add(turned([(0.008, -0.045), (0.011, -0.040), (0.011, 0.040), (0.008, 0.045)], 8, (s * 0.505, -0.408, z)), "gold_dark", lift=0.05)
            d.add(box((0.040, 0.006, 0.060), (s * 0.478, -0.4075, z), 0.002), "gold_dark")
        # Kulp: aynası, sarkan halkası
        plate = [(-0.016, 0.075), (0, 0.095), (0.016, 0.075), (0.020, 0), (0.016, -0.075), (0, -0.095), (-0.016, -0.075), (-0.020, 0)]
        d.add(slab(plate, 0.008, (s * 0.035, -0.408, 1.120)), "gold_dark", lift=0.04)
        d.add(orb((0.013, 0.012, 0.013), (s * 0.035, -0.416, 1.150), 9, 6), "gold", lift=0.10)
        d.add(ring(0.026, 0.0052, (s * 0.035, -0.4195, 1.122), 14, (HALF - 0.12, 0, 0), 6, (0.85, 1)), "gold", lift=0.12)
        parts.append(d)
    return finish(parts, SIZE["hide_wardrobe"], reach=0.22)


# --- Sandık ---

CHEST = (1.36, 0.84, 0.74)  # en, derinlik, ağzın yüksekliği


def _dome(t, grow=0.0):
    """Kapağın kesiti: t 0 arkada, 1 önde."""
    a = pi * t
    return cos(a) * (CHEST[1] / 2 + grow), CHEST[2] + 0.006 + sin(a) * (0.255 + grow)


def hide_chest():
    """Çömelmiş 1,30 m'lik oyuncu sığar: içi 1,24 x 0,72 x 0,72 m. Taklit sandık da bundan yapılır (creatures.mimic)."""
    p = Piece("hide_chest", smooth=36)
    w, d, h = CHEST
    p.add(box((w - 0.03, d - 0.03, 0.055), (0, 0, 0.034), 0.008), "wood_dark", "matte", lift=-0.08)
    tall = (h - 0.004) / 4
    for k in range(4):  # yatay tahtalar
        z, lift = 0.002 + tall * (k + 0.5), (-0.05, 0.03, -0.02, 0.05)[k]
        for s in (1, -1):
            p.add(box((w - 0.020, 0.058, tall - 0.003), (0, s * (d / 2 - 0.030), z), 0.009), "wood", "matte", lift=lift)
            p.add(box((0.058, d - 0.124, tall - 0.003), (s * (w / 2 - 0.030), 0, z), 0.009), "wood", "matte", lift=lift - 0.03)
    for s in (1, -1):
        for t in (1, -1):
            x, y = s * (w / 2 - 0.035), t * (d / 2 - 0.035)
            p.add(box((0.098, 0.098, h - 0.014), (x, y, h / 2), 0.014), "wood_dark", "matte", lift=0.04)
            for low, high in ((-0.005, 0.150), (h - 0.150, h + 0.005)):  # demir köşebentler
                p.add(box((0.110, 0.110, high - low), (x, y, (low + high) / 2), 0.012), "iron")
                z = (low + high) / 2
                rivets(p, [(x + e * 0.030, y + t * 0.055, z + e * 0.045) for e in (1, -1)])
                rivets(p, [(x + s * 0.055, y + e * 0.030, z + e * 0.045) for e in (1, -1)], way="x")
        for t in (1, -1):  # kuşaklar
            p.add(box((0.096, 0.016, h - 0.030), (s * 0.430, t * (d / 2 + 0.002), h / 2), 0.005), "iron")
            for e in (1, -1):
                p.add(box((0.012, 0.022, h - 0.032), (s * 0.430 + e * 0.045, t * (d / 2 + 0.002), h / 2), 0.004), "iron", lift=0.16)
            rivets(p, [(s * 0.430, t * (d / 2 + 0.010), z) for z in (0.100, 0.280, 0.460, 0.640)], 0.016)
        # Yan kulp: demir aynada sarkan halka
        plate = [(-0.070, 0.030), (-0.040, 0.066), (0.040, 0.066), (0.070, 0.030), (0.040, -0.018), (-0.040, -0.018)]
        p.add(placed(slab(plate, 0.012), (s * (w / 2 + 0.004), 0, 0.480), (0, 0, HALF)), "iron")
        rivets(p, [(s * (w / 2 + 0.011), t * 0.052, 0.508) for t in (1, -1)], 0.010, "x")
        p.add(placed(turned([(0.017, -0.034), (0.021, -0.028), (0.021, 0.028), (0.017, 0.034)], 10), (s * (w / 2 + 0.012), 0, 0.502), (HALF, 0, 0)), "iron", lift=0.10)
        p.add(ring(0.086, 0.014, (s * (w / 2 + 0.0205), 0, 0.414), 18, (0, HALF, 0), 7), "iron", lift=0.06)
    # Kilit: pirinç ayna
    plate = curve([(-0.088, 0, 0.690), (0, 0, 0.704), (0.088, 0, 0.690), (0.100, 0, 0.600), (0.066, 0, 0.510), (0, 0, 0.456), (-0.066, 0, 0.510), (-0.100, 0, 0.600)], 3, True)
    front = -d / 2
    p.add(slab([(v.x, v.z) for v in plate], 0.030, (0, front - 0.002, 0)), "gold_dark", lift=0.05)
    p.add(tube([(v.x * 0.92, front - 0.018, 0.585 + (v.z - 0.585) * 0.92) for v in plate], 0.006, 5, closed=True), "gold", lift=0.10)
    p.add(placed(turned([(0.036, 0), (0.040, 0.006), (0.028, 0.013)], 16), (0, front - 0.015, 0.572), (HALF, 0, 0)), "gold", lift=0.02)
    p.add(placed(turned([(0.016, 0), (0.016, 0.004), (0, 0.005)], 12), (0, front - 0.0265, 0.578), (HALF, 0, 0)), "black", "matte", lift=-0.2)
    p.add(slab([(-0.007, 0.576), (0.007, 0.576), (0.012, 0.540), (-0.012, 0.540)], 0.008, (0, front - 0.0275, 0)), "black", "matte", lift=-0.2)
    # Kapak
    lid = Piece("chest_lid", (0, d / 2 - 0.01, h), smooth=36)
    for k, board in enumerate(staves(8, w / 2 - 0.016, _dome)):
        lid.add(board, "wood", "matte", lift=-0.02 + 0.06 * (k % 2))
    for s in (1, -1):
        side = [(y, max(z, h + 0.008)) for y, z in (_dome(k / 14, -0.008) for k in range(15))]
        lid.add(placed(slab(side, 0.050), (s * (w / 2 - 0.044), 0, 0), (0, 0, HALF)), "wood_dark", "matte", lift=0.02)
        for a in (0.55, 1.06, HALF, pi - 1.06, pi - 0.55):  # yanda yelpaze oluklar
            lid.add(tube([(s * (w / 2 - 0.018), cos(a) * r, h + 0.030 + sin(a) * r * 0.62) for r in (0.100, 0.330)], [0.007, 0.012], 6), "wood", "matte", lift=0.12)
        lid.add(placed(turned([(0.070, 0), (0.074, 0.010), (0.050, 0.018), (0, 0.020)], 18), (s * (w / 2 - 0.020), 0, h + 0.044), (0, s * HALF, 0)), "wood", "matte", lift=0.12)
        lid.add(hoop(s * (w / 2 - 0.024), 0.046, 0.000, 0.014, arch=_dome), "iron")
        lid.add(hoop(s * 0.430, 0.096, 0.000, 0.012, arch=_dome), "iron")
        for e in (1, -1):
            lid.add(hoop(s * 0.430 + e * 0.045, 0.012, 0.010, 0.007, arch=_dome), "iron", lift=0.16)
        dots = [_dome(k / 7, 0.013) for k in range(1, 7)]
        lid.add(joined([orb((0.015, 0.012, 0.012), (s * 0.430, y, z), 6, 4) for y, z in dots]), "iron", lift=0.22)
        lid.add(box((0.050, d + 0.020, 0.030), (s * (w / 2 - 0.022), 0, h + 0.022), 0.006), "iron")
    lid.add(box((w - 0.094, 0.024, 0.040), (0, front + 0.004, h + 0.026), 0.007), "wood_dark", "matte", lift=0.10)
    lid.add(box((w - 0.094, 0.024, 0.040), (0, -front - 0.004, h + 0.026), 0.007), "wood_dark", "matte", lift=0.10)
    lid.add(hoop(0, 0.090, 0.000, 0.012, arch=_dome), "gold_dark")
    lid.add(slab([(-0.052, h + 0.062), (0.052, h + 0.062), (0.050, h - 0.060), (0.026, h - 0.094), (-0.026, h - 0.094), (-0.050, h - 0.060)], 0.022, (0, front - 0.029, 0)), "gold", lift=0.02)
    lid.add(placed(ring(0.024, 0.007, sides=14, tube_sides=6), (0, front - 0.041, h - 0.052), (HALF, 0, 0)), "gold", lift=0.14)
    lid.add(orb((0.012, 0.007, 0.012), (0, front - 0.044, h + 0.026), 9, 6), "gold", lift=0.14)
    return finish([p, lid], SIZE["hide_chest"], reach=0.16)


# --- Yatak ---

W, L = 1.9, 2.3  # direklerin arası


def _post(p, x, y):
    p.add(turned([(0.050, 0), (0.074, 0.012), (0.080, 0.045), (0.060, 0.078), (0.052, 0.092), (0.066, 0.110), (0.070, 0.150), (0.062, 0.480), (0.074, 0.520), (0.062, 0.545),
                  (0.084, 0.580), (0.088, 0.640), (0.088, 0.840), (0.082, 0.868), (0.050, 0.885), (0.066, 0.905), (0.050, 0.925)], 14, (x, y, 0)), "wood_dark", "matte", lift=0.02)
    p.add(turned([(0.036, 0.925, 0.10), (0.056, 1.000, 0.26), (0.063, 1.070, 0.28), (0.052, 1.170, 0.28), (0.034, 1.262, 0.12)], 24, (x, y, 0), lobes=8), "wood", "matte", lift=0.04)
    p.add(turned([(0.034, 1.262), (0.047, 1.276), (0.047, 1.296), (0.034, 1.312)], 14, (x, y, 0)), "wood_dark", "matte", lift=0.06)
    p.add(turned([(0.034, 1.312, 0.10), (0.042, 1.350, 0.24), (0.034, 2.130, 0.24), (0.030, 2.172, 0.10)], 24, (x, y, 0), lobes=6), "wood", "matte", lift=0.06)
    p.add(turned([(0.030, 2.172), (0.050, 2.190), (0.040, 2.210), (0.054, 2.240), (0.054, 2.290)], 14, (x, y, 0)), "wood_dark", "matte", lift=0.06)
    for z, r in ((0.918, 0.056), (1.286, 0.049)):
        p.add(ring(r, 0.007, (x, y, z), 14, tube_sides=5), "gold")


def _valance(p, x, y, counts, z=2.292):
    """Cibinliğin farbelası: dört yanı tek parça dolaşır; dilimli etek, altında altın kordon, dilim aralarında püskül."""
    per, path = 6, []  # (yer, dışa yön, dilimin içindeki konum)
    corners = [Vector((-x, -y, 0)), Vector((x, -y, 0)), Vector((x, y, 0)), Vector((-x, y, 0))]
    for k, count in enumerate(counts):
        a, b = corners[k], corners[(k + 1) % 4]
        way = (b - a).normalized()
        out = Vector((way.y, -way.x, 0))
        for i in range(count * per):
            path.append((a.lerp(b, i / (count * per)), out if i else Vector((a.x / x, a.y / y, 0)), i % per / per))
    path.append(path[0])
    rows = []
    for f in (0.0, 0.5, 1.0):
        rows.append([at + out * ((0.004 + 0.012 * f) * cos(2 * pi * i / 3)) + Vector((0, 0, z - (0.095 + 0.085 * sin(pi * t) ** 0.75) * f)) for i, (at, out, t) in enumerate(path)])
    for row in rows:
        row[-1] = row[0]
    back = [[v - path[i][1] * 0.010 for i, v in enumerate(row)] for row in rows]
    n = len(path) - 1
    verts = [v for side in (rows, back) for row in side for v in row[:-1]]
    faces = []
    for r in range(2):
        for i in range(n):
            a, b, c, d = r * n + i, (r + 1) * n + i, (r + 1) * n + (i + 1) % n, r * n + (i + 1) % n
            faces += [[a, b, c, d], [3 * n + a, 3 * n + d, 3 * n + c, 3 * n + b]]
    faces += [[r * n + i, r * n + (i + 1) % n, (r + 3) * n + (i + 1) % n, (r + 3) * n + i][::o] for r, o in ((0, 1), (2, -1)) for i in range(n)]
    p.add((verts, faces), "red", "matte", lift=0.02)
    p.add(tube([v + q[1] * 0.002 for v, q in zip(rows[-1][:-1], path)], 0.0085, 4, closed=True), "gold", lift=0.05)
    for v, (_, out, t) in zip(rows[-1][:-1], path):
        if t == 0:
            tassel(p, v + out * 0.004 - Vector((0, 0, 0.004)), 0.070, r=0.012)


def hide_bed():
    """Altında 0,62 m boşluk olan cibinlikli yatak."""
    p = Piece("hide_bed", smooth=50)
    for s in (1, -1):
        for t in (1, -1):
            _post(p, s * W / 2, t * L / 2)
        p.add(box((0.070, L - 0.15, 0.190), (s * W / 2, 0, 0.745), 0.014), "wood", "matte")
        p.add(box((0.082, L - 0.16, 0.026), (s * W / 2, 0, 0.665), 0.008), "wood_dark", "matte", lift=0.12)
        p.add(box((0.082, L - 0.16, 0.026), (s * W / 2, 0, 0.830), 0.008), "wood_dark", "matte", lift=0.12)
    for t in (1, -1):
        p.add(box((W - 0.15, 0.070, 0.190), (0, t * L / 2, 0.745), 0.014), "wood", "matte")
        p.add(box((W - 0.16, 0.082, 0.026), (0, t * L / 2, 0.665), 0.008), "wood_dark", "matte", lift=0.12)
        p.add(box((W - 0.16, 0.082, 0.026), (0, t * L / 2, 0.830), 0.008), "wood_dark", "matte", lift=0.12)
    for x in (-0.560, 0, 0.560):  # ayak ucunda oyma
        p.add(placed(turned([(0.050, 0), (0.054, 0.008), (0.034, 0.016), (0.022, 0.024), (0, 0.026)], 16), (x, -L / 2 - 0.034, 0.748), (HALF, 0, 0)), "wood_dark", "matte", lift=0.14)
        for t in (1, -1):
            p.add(placed(leaf(0.170, 0.056, 0.016), (x + t * 0.052, -L / 2 - 0.036, 0.748), (0, t * HALF, 0)), "wood_light", "matte")
    # Altta görünen tahtalar, üstünde döşek
    for k in range(9):
        p.add(box((W - 0.075, 0.190, 0.034), (0, -L / 2 + 0.175 + 0.2440 * k, 0.657), 0.006), "wood", "matte", lift=-0.10 + 0.04 * (k % 2))
    p.add(box((W - 0.080, L - 0.080, 0.030), (0, 0, 0.692), 0.004), "black", "matte")
    p.add(box((W - 0.085, L - 0.085, 0.265), (0, 0, 0.838), 0.060), "white", "matte")
    # Yorgan: iki yandan sarkar, ayak ucunda içeri kıvrılır
    side, top, turn = 1.004, 0.990, 0.075
    path = [Vector((-side, 0, 0.700)), Vector((-side - 0.006, 0, 0.800)), Vector((-side, 0, 0.900))]
    path += [Vector((-side + turn - cos(a) * turn, 0, top - turn + sin(a) * turn)) for a in (0.35, 0.80, 1.25)] + [Vector((-0.900, 0, top + 0.002)), Vector((0, 0, top + 0.012))]
    path += [Vector((-v.x, 0, v.z)) for v in path[-2::-1]]
    steps = [(b - a).length for a, b in zip(path, path[1:])]

    def across(u):
        far = u * sum(steps)
        for a, b, step in zip(path, path[1:], steps):
            if far <= step + 1e-6:
                way = (b - a).normalized()
                return a.lerp(b, far / step), Vector((-way.z, 0, way.x))
            far -= step
        return path[-1], Vector((1, 0, 0))

    def over(u, y, high=0.0):
        """Yatağın üstünden aşırılan örtünün yüzü; high: yorgandan yüksekliği."""
        at, out = across(u)
        return Vector((at.x, y, at.z)) + out * high

    p.add(quilted(lambda u, v, puff: over(u, -1.040 + 1.350 * v, 0.026 * puff), 14, 8, (0, 0, -0.012)), "red", "matte", lift=0.03)
    p.add(tube([over(u / 32, -1.042, -0.002) for u in range(33)], 0.012, 6), "gold", lift=0.04)
    folds = [[over(i / 32, y, high + 0.006 * sin(i * 1.1 + y * 9) * (k in (1, 2))) for i in range(33)] for k, (y, high) in enumerate(((0.620, 0.006), (0.500, 0.024), (0.380, 0.036), (0.260, 0.038), (0.222, 0.016)))]
    p.add(cloth(folds, (0, 0, -0.012)), "cream", "matte", lift=0.06)  # başucunda kıvrılmış çarşaf
    p.add(tube([over(u / 32, 0.220, 0.018) for u in range(33)], 0.011, 6), "gold", lift=0.04)
    # Yastıklar
    for s in (1, -1):
        shape, edge = pillow(0.800, 0.520, 0.250)
        put = lambda q: placed(q, (s * 0.440, 0.850, 1.075), (0.42, 0, s * 0.05))
        p.add(put(shape), "cream", "matte", lift=0.08)
        p.add(put(tube(edge, 0.009, 5, closed=True)), "gold", lift=0.02)
    shape, edge = pillow(0.440, 0.340, 0.190)
    put = lambda q: placed(q, (0, 0.665, 1.150), (0.62, 0, 0.10))
    p.add(put(shape), "red", "matte", lift=0.20)
    p.add(put(tube(edge, 0.008, 5, closed=True)), "gold", lift=0.08)
    # Başlık: kavisli tahta, ortasında kapitone kumaş
    head = curve([(-W / 2 + 0.03, 0, 1.330), (-0.780, 0, 1.420), (-0.560, 0, 1.450), (-0.330, 0, 1.590), (0, 0, 1.690), (0.330, 0, 1.590), (0.560, 0, 1.450), (0.780, 0, 1.420), (W / 2 - 0.03, 0, 1.330)], 4)
    p.add(slab([(-W / 2 + 0.03, 0.750)] + [(v.x, v.z) for v in head][::1] + [(W / 2 - 0.03, 0.750)], 0.060, (0, L / 2, 0)), "wood", "matte")
    p.add(tube([(v.x, L / 2 - 0.004, v.z) for v in head], 0.036, 8), "wood_dark", "matte", lift=0.10)
    rise = lambda x: max(0.0, 1 - (x / 0.720) ** 2)
    p.add(quilted(lambda u, v, puff: ((2 * u - 1) * 0.740, L / 2 - 0.036 - 0.030 * puff, 0.900 + v * (0.480 + 0.150 * rise((2 * u - 1) * 0.740))), 8, 4, (0, 0.012, 0)), "red", "matte", lift=0.02)
    frame = [((2 * k / 20 - 1) * 0.752, 1.384 + 0.150 * rise((2 * k / 20 - 1) * 0.740)) for k in range(21)]
    p.add(tube([(0.752, L / 2 - 0.040, 0.900)] + [(x, L / 2 - 0.040, z) for x, z in frame[::-1]] + [(-0.752, L / 2 - 0.040, 0.900)], 0.011, 6), "gold")
    p.add(placed(turned([(0.074, 0), (0.080, 0.012), (0.056, 0.024), (0.040, 0.036), (0, 0.040)], 18), (0, L / 2 - 0.030, 1.690), (HALF, 0, 0)), "wood_dark", "matte", lift=0.12)
    for s in (1, -1):
        for a, long in ((1.15, 0.220), (0.45, 0.150)):
            p.add(placed(leaf(long, 0.070, 0.022), (s * 0.030, L / 2 - 0.044, 1.690), (0, s * a, 0)), "wood_light", "matte", lift=0.02)
    # Tavan: korniş, içinde ve üstünde güneş gibi kırmalı kumaş
    for w, l, z, h, color, lift in ((W + 0.170, L + 0.170, 2.285, 0.030, "wood_dark", 0.02), (W + 0.200, L + 0.200, 2.315, 0.024, "wood", 0.06), (W + 0.236, L + 0.236, 2.339, 0.036, "wood_dark", 0.10)):
        p.add(placed(moulding(w, l, [(0, 0.006), (0.008, 0), (0.130, 0), (0.130, h), (0.008, h), (0, h - 0.006)]), (0, -l / 2, z), (-HALF, 0, 0)), color, "matte", lift=lift)
    for low, high, color in ((2.316, 2.345, "red"), (2.352, 2.372, "red_dark")):
        up = 1 if color == "red_dark" else -1
        n = 72
        edge = []
        for i in range(n):
            a = 2 * pi * i / n
            k = 1 / max(abs(cos(a)) / (W / 2 - 0.030), abs(sin(a)) / (L / 2 - 0.030))
            edge.append(Vector((cos(a) * k, sin(a) * k, low + (0.009 if i % 2 else -0.009))))
        rows = edge + [Vector((v.x * 0.10, v.y * 0.10, high + (0.003 if i % 2 else -0.003))) for i, v in enumerate(edge)]
        thick = [v - Vector((0, 0, 0.006 * up)) for v in rows]
        ringed = lambda base, o: [[base + i, base + (i + 1) % n, base + n + (i + 1) % n, base + n + i][::o] for i in range(n)]
        p.add((rows + thick, ringed(0, 1) + ringed(2 * n, -1) + [[i, (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)] + [[n + i, 3 * n + i, 3 * n + (i + 1) % n, n + (i + 1) % n] for i in range(n)]), color, "matte", lift=0.04)
        p.add(placed(turned([(0.130, 0), (0.136, 0.008), (0.090, 0.016), (0.050, 0.026) if up < 0 else (0.050, 0.004), (0, 0.030) if up < 0 else (0, 0.003)], 20), (0, 0, high - 0.004 * up if up < 0 else high - 0.001), (pi if up < 0 else 0, 0, 0)), "wood_dark", "matte", lift=0.12)
    _valance(p, W / 2 + 0.070, L / 2 + 0.070, (7, 8, 7, 8))
    # Başucunda bağlanmış perdeler
    for s in (1, -1):
        at = (s * (W / 2 - 0.040), L / 2 - 0.150)
        p.add(turned([(0.030, 2.296), (0.120, 2.286, 0.30), (0.128, 2.150, 0.34), (0.108, 1.900, 0.36), (0.074, 1.560, 0.36), (0.046, 1.340, 0.30), (0.040, 1.300, 0.26), (0.052, 1.250, 0.30),
                      (0.086, 1.140, 0.36), (0.106, 1.040, 0.38), (0.112, 0.985, 0.38), (0.050, 0.990)], 28, (*at, 0), squash=(1, 0.72), lobes=7), "red", "matte", lift=0.04)
        p.add(ring(0.047, 0.010, (*at, 1.300), 14, (0.10, 0, 0), 6, (1, 0.76)), "gold", lift=0.06)
        tassel(p, (at[0] - s * 0.020, at[1] - 0.050, 1.300), 0.130, r=0.018)
    return finish([p], SIZE["hide_bed"], reach=0.26)


# --- Perde ---

def hide_curtain():
    """3,2 m kornişli perde. Alt kenarı yerden 14 cm yukarıda, ayaklar görünür."""
    rail = Piece("hide_curtain", smooth=50)
    rail.add(cylinder(0.024, 2.460, (-1.230, 0, 3.200), 12, (0, HALF, 0)), "gold", lift=0.02)
    for s in (1, -1):
        rail.add(placed(turned([(0.034, 0), (0.040, 0.010), (0.026, 0.022), (0.022, 0.034), (0.050, 0.052, 0.16), (0.060, 0.076, 0.20), (0.046, 0.102, 0.16), (0.018, 0.118), (0, 0.126)], 16, lobes=8), (s * 1.200, 0, 3.200), (0, s * HALF, 0)), "gold", lift=0.03)
        rail.add(ring(0.029, 0.007, (s * 1.160, 0, 3.200), 14, (0, HALF, 0), 5), "gold", lift=0.10)
        rail.add(wire([(s * 1.185, 0.308, 3.080), (s * 1.185, 0.230, 3.100), (s * 1.185, 0.120, 3.150), (s * 1.185, 0.020, 3.174)], [0.016, 0.014, 0.012, 0.010], 7, 4), "iron")
        rail.add(tube([(s * 1.185, 0.308, 3.200), (s * 1.185, 0.000, 3.200)], 0.011, 7), "iron")
        rail.add(placed(slab([(-0.034, -0.090), (0.034, -0.090), (0.040, 0), (0.034, 0.080), (0, 0.105), (-0.034, 0.080), (-0.040, 0)], 0.014), (s * 1.185, 0.312, 3.140)), "iron", lift=0.06)
    parts = [rail]
    folds, per = 6, 6
    n = folds * per + 1
    for s, side in ((1, "right"), (-1, "left")):
        c = Piece(f"curtain_{side}", (s * 1.17, 0, 3.2), smooth=70)

        def at(i, z, grow=0.0):
            t = i / (n - 1)
            top = exp(-((z - 3.045) / 0.10) ** 2)  # büzgü yeri
            deep = (0.040 + 0.022 * min(max((3.0 - z) / 2.4, 0.0), 1.0)) * (1 - 0.55 * top)
            a = 2 * pi * folds * t + 0.5 + 0.20 * sin(z * 1.9 + s * 1.3 + 2.5 * t) * (1 - top)
            y = -cos(a) * deep * (1 + 0.16 * sin(9.1 * t + s)) - 0.010 * cos(2 * a)
            return Vector((s * (0.010 + 1.160 * t + 0.012 * sin(2 * a) * (0.02 < t < 0.98)), y - grow, z))

        row = lambda z, grow=0.0: [at(i, z, grow) for i in range(n)]
        hem, braid = 0.300, 0.205
        c.add(cloth([row(z) for z in (3.140, 3.095, 3.045, 2.970, 2.700, 2.100, 1.400, 0.800, hem)]), "red_dark", "matte", lift=0.05)
        c.add(cloth([row(hem), row(braid)]), "gold_dark", "matte", lift=0.02)
        c.add(tube(row(hem, 0.003), 0.0085, 5), "gold", lift=0.05)
        c.add(tube(row(braid, 0.003), 0.0085, 5), "gold", lift=0.05)
        fringe, faces = cloth([row(braid), row(0.140)])
        c.add((fringe, faces), "gold", "matte", tones=[(0.62, 0.38)[(k // 2) % 2] for k in range(len(faces))])
        dots = [i for i in range(1, n - 1) if at(i, 0.42).y < min(-0.02, at(i - 1, 0.42).y, at(i + 1, 0.42).y)]
        for i in dots:  # kıvrımların sırtında işleme
            q = at(i, 0.400, 0.004)
            c.add(slab([(q.x, 0.348), (q.x + 0.018, 0.390), (q.x, 0.452), (q.x - 0.018, 0.390)], 0.010, (0, q.y, 0)), "gold", lift=0.04)
        tops = [i for i in range(1, n - 1) if at(i, 2.6).y < min(-0.02, at(i - 1, 2.6).y, at(i + 1, 2.6).y)]
        for i in tops:
            q = at(i, 3.045, 0.006)
            c.add(orb((0.013, 0.010, 0.013), q, 7, 5), "gold", lift=0.10)
            c.add(ring(0.040, 0.0075, (q.x, 0, 3.186), 12, (0, HALF, 0), 5), "gold", lift=0.04)
            c.add(tube([(q.x, -0.010, 3.148), (q.x, q.y * 0.5, 3.120)], 0.004, 4), "gold")
        parts.append(c)
    return finish(parts, SIZE["hide_curtain"], floor=False, reach=0.12)


CATALOG = {"hide_spots": {"hide_wardrobe": hide_wardrobe, "hide_chest": hide_chest, "hide_bed": hide_bed, "hide_curtain": hide_curtain}}
