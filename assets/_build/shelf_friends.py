"""Kitaplıkta, tezgâhta ve zırhın dibinde duran küçük şeyler: okuyan fare, hayalet, baykuş, kar küresi, oyuncak ayı.

Hepsi verilen Piece'e eklenir; `at` ayaklarının bastığı yerdir ve yüzleri öne (−Y) bakar.
"""
from math import cos, pi, sin

from gilding import HALF, Vector, ball, band, box, curve, cylinder, joined, leaf, orb, placed, ring, slab, tube, turned, wire
from hideaways import cloth


def mouse_head(p, at, turn=0.0, tilt=0.0):
    """Farenin başı; `at` başın ortasıdır."""
    put = lambda shape: placed(shape, at, (tilt, 0, turn))
    p.add(put(orb((0.032, 0.034, 0.029), (0, 0, 0), 14, 9)), "stone", "matte", lift=-0.14)
    p.add(put(orb((0.019, 0.024, 0.016), (0, -0.026, -0.007), 11, 7)), "stone", "matte", lift=-0.02)
    p.add(put(orb((0.0068, 0.0056, 0.0056), (0, -0.050, -0.004), 8, 5)), "pink", "glaze", lift=0.02)
    for s in (1, -1):
        p.add(put(orb((0.0235, 0.0070, 0.0245), (s * 0.028, 0.006, 0.030), 12, 7)), "stone", "matte", lift=-0.18)
        p.add(put(orb((0.0165, 0.0040, 0.0175), (s * 0.028, -0.0010, 0.030), 11, 6)), "pink", "matte", lift=0.08)
        p.add(put(orb((0.0055, 0.0042, 0.0066), (s * 0.0135, -0.0310, 0.0085), 8, 5)), "black", "glaze", lift=-0.2)
        for k in (-1, 0, 1):
            p.add(put(wire([(s * 0.010, -0.044, -0.007), (s * 0.030, -0.045, -0.008 + 0.006 * k), (s * 0.048, -0.040, -0.010 + 0.012 * k)], [0.0010, 0.0009, 0.0006], 4, 2)), "white", "matte", lift=0.1)


def reading_mouse(p, at, turn=0.0):
    """Makaraya oturmuş, kitap okuyan fare."""
    put = lambda shape: placed(shape, at, (0, 0, turn))
    p.add(put(turned([(0.030, 0), (0.032, 0.006), (0.020, 0.010), (0.020, 0.040), (0.032, 0.044), (0.030, 0.050)], 14)), "wood_light", "matte", lift=0.02)
    p.add(put(turned([(0.024, 0.011), (0.0255, 0.025), (0.024, 0.039)], 14)), "red", "matte", lift=0.02)
    p.add(put(orb((0.036, 0.034, 0.043), (0, 0.002, 0.084), 14, 9)), "stone", "matte", lift=-0.14)
    p.add(put(orb((0.025, 0.018, 0.032), (0, -0.019, 0.082), 11, 7)), "cream", "matte", lift=0.0)
    p.add(put(wire([(0.012, 0.030, 0.064), (0.040, 0.050, 0.030), (0.066, 0.034, 0.008), (0.090, 0.000, 0.006), (0.098, -0.030, 0.012)], [0.0055, 0.0048, 0.0040, 0.0032, 0.0020], 6, 3)), "pink", "matte", lift=0.0)
    for s in (1, -1):
        p.add(put(wire([(s * 0.018, -0.014, 0.062), (s * 0.022, -0.036, 0.056), (s * 0.022, -0.044, 0.034)], [0.0105, 0.0090, 0.0070], 7, 2)), "stone", "matte", lift=-0.10)
        p.add(put(orb((0.0085, 0.0165, 0.0060), (s * 0.022, -0.053, 0.026), 9, 5)), "pink", "matte", lift=0.04)
        p.add(put(wire([(s * 0.030, -0.008, 0.106), (s * 0.040, -0.030, 0.094), (s * 0.028, -0.052, 0.094)], [0.0085, 0.0075, 0.0065], 7, 2)), "stone", "matte", lift=-0.08)
        # Açık kitabın iki yanı
        p.add(put(placed(box((0.036, 0.004, 0.048), (s * 0.018, 0, 0), 0.001), (0, -0.058, 0.104), (-0.45, 0, s * 0.28))), "blue_dark", "matte", lift=0.06)
        p.add(put(placed(box((0.032, 0.005, 0.043), (s * 0.017, 0.0035, 0), 0.001), (0, -0.058, 0.104), (-0.45, 0, s * 0.28))), "cream", "matte", lift=0.10)
    spot = Vector(at) + Vector((-sin(turn) * -0.010, cos(turn) * -0.010, 0.148))
    mouse_head(p, spot, turn, 0.24)


def book_house(p, at):
    """Farenin evi: dik duran kalın bir kitap; kapısı, ışıklı penceresi, bacası vardır."""
    x, y, z = at
    wide, tall, deep = 0.190, 0.330, 0.240
    front = y - deep / 2
    p.add(joined([box((0.012, deep, tall), (x + s * (wide / 2 - 0.006), y, z + tall / 2), 0.003) for s in (1, -1)] + [box((wide - 0.010, 0.014, tall), (x, front + 0.007, z + tall / 2), 0.004)]), "red_dark", "matte", lift=0.06)
    p.add(box((wide - 0.026, deep - 0.024, tall - 0.018), (x, y + 0.004, z + tall / 2), 0), "cream", "matte", lift=0.0)
    for h in (0.030, 0.300):
        p.add(box((wide - 0.012, 0.004, 0.008), (x, front - 0.0012, z + h), 0), "gold_dark", "matte", lift=0.14)
    arch = lambda w, h: [(-w, 0), (w, 0)] + [(cos(a) * w, h - w + sin(a) * w) for a in (pi * k / 10 for k in range(11))]
    p.add(slab(arch(0.044, 0.130), 0.010, (x - 0.028, front - 0.003, z + 0.004)), "wood_light", "matte", lift=0.10)
    p.add(slab(arch(0.034, 0.118), 0.008, (x - 0.028, front - 0.007, z + 0.006)), "wood", "matte", lift=0.0)
    for k in (-1, 0, 1):
        p.add(box((0.0022, 0.002, 0.092), (x - 0.028 + 0.017 * k, front - 0.0113, z + 0.054), 0), "wood_dark", "matte", lift=-0.12)
    p.add(orb(0.0050, (x - 0.004, front - 0.013, z + 0.055), 8, 5), "gold_dark", lift=0.12)
    p.add(box((0.100, 0.030, 0.010), (x - 0.028, front - 0.014, z + 0.005), 0.003), "stone", "matte", lift=0.02)
    # Yuvarlak pencere
    spot = (x + 0.030, front - 0.0015, z + 0.205)
    p.add(placed(turned([(0.032, 0), (0.032, 0.0035), (0, 0.0040)], 18), spot, (HALF, 0, 0)), "flame", "flame", tones=lambda v, t, way: 0.42)
    p.add(ring(0.0330, 0.0055, (spot[0], spot[1] - 0.003, spot[2]), 20, (HALF, 0, 0), 6), "wood_light", "matte", lift=0.10)
    for turn in (0, HALF):
        p.add(placed(box((0.062, 0.004, 0.005), (0, 0, 0), 0), (spot[0], spot[1] - 0.0055, spot[2]), (0, turn, 0)), "wood_light", "matte", lift=0.04)
    p.add(placed(leaf(0.050, 0.040, 0.006), (x - 0.062, front - 0.004, z + 0.150), (0, -0.5, 0)), "green", "matte", lift=0.05)
    p.add(placed(leaf(0.044, 0.034, 0.006), (x - 0.050, front - 0.005, z + 0.150), (0, 0.5, 0)), "green", "matte", lift=0.14)
    # Baca
    p.add(box((0.036, 0.036, 0.050), (x + 0.050, y - 0.020, z + tall + 0.014), 0.003), "orange", "matte", lift=-0.12)
    p.add(box((0.046, 0.046, 0.012), (x + 0.050, y - 0.020, z + tall + 0.042), 0.003), "orange", "matte", lift=0.0)


def ghost(p, at):
    """Kitapların arasından el sallayan küçük hayalet."""
    x, y, z = at

    def hem(a, r, h, k):
        return (r * (1 + (0.10 if k < 2 else 0.0) * cos(6 * a)), h + (0.012 * cos(6 * a) if k < 2 else 0.0))

    p.add(turned([(0.060, 0.016), (0.078, 0.014), (0.076, 0.050), (0.070, 0.120), (0.068, 0.170), (0.060, 0.215), (0.036, 0.246), (0, 0.256)], 36, at, squash=(1, 0.86), wave=hem), "white", "matte", lift=0.12)
    for s in (1, -1):
        p.add(orb((0.0100, 0.0060, 0.0145), (x + s * 0.0235, y - 0.0530, z + 0.180), 10, 7), "black", "glaze", lift=-0.2)
        p.add(orb((0.0032, 0.0020, 0.0040), (x + s * 0.0235 - 0.003, y - 0.0585, z + 0.186), 6, 4), "white", "glaze", lift=0.14)
        p.add(orb((0.0110, 0.0040, 0.0065), (x + s * 0.0400, y - 0.0470, z + 0.160), 9, 5), "pink", "matte", lift=0.06)
    p.add(orb((0.0085, 0.0050, 0.0100), (x, y - 0.0580, z + 0.152), 9, 6), "red_dark", "matte", lift=-0.12)
    p.add(wire([(x + 0.058, y - 0.018, z + 0.120), (x + 0.088, y - 0.034, z + 0.136), (x + 0.104, y - 0.040, z + 0.178)], [0.020, 0.0185, 0.0135], 9, 3), "white", "matte", lift=0.14)
    p.add(orb(0.0138, (x + 0.104, y - 0.040, z + 0.179), 9, 6), "white", "matte", lift=0.14)
    p.add(wire([(x - 0.058, y - 0.020, z + 0.116), (x - 0.074, y - 0.040, z + 0.100), (x - 0.070, y - 0.060, z + 0.084)], [0.020, 0.0180, 0.0130], 9, 3), "white", "matte", lift=0.10)
    p.add(orb(0.0132, (x - 0.070, y - 0.060, z + 0.084), 9, 6), "white", "matte", lift=0.10)


def owl_bookend(p, at, side=1):
    """Kitapları tutan döküm baykuş; `side` yönüne bakan bir ayağı vardır."""
    x, y, z = at
    p.add(box((0.120, 0.150, 0.016), (x, y, z + 0.008), 0.004), "iron", "gilt", lift=0.04)
    p.add(turned([(0.040, 0.016), (0.054, 0.030), (0.062, 0.080), (0.058, 0.130), (0.050, 0.160), (0.054, 0.190), (0.044, 0.226), (0, 0.244)], 20, at, squash=(1, 0.84)), "iron", "gilt", lift=0.10)
    for s in (1, -1):
        p.add(placed(turned([(0.016, 0), (0.010, 0.022), (0, 0.040)], 8), (x + s * 0.036, y, z + 0.216), (0, s * 0.42, 0)), "iron", "gilt", lift=0.12)
        p.add(placed(leaf(0.120, 0.062, 0.014, bend=0.012), (x + s * 0.056, y - 0.002, z + 0.150), (pi + 0.10, 0, s * HALF)), "iron", "gilt", lift=0.0)
        spot = (x + s * 0.0215, y - 0.0410, z + 0.190)
        p.add(placed(turned([(0.0230, 0), (0.0235, 0.005), (0.0170, 0.008), (0, 0.008)], 16), spot, (HALF, 0, 0)), "gold_dark", lift=0.06)
        p.add(orb((0.0085, 0.0050, 0.0085), (spot[0], spot[1] - 0.0085, spot[2]), 10, 6), "black", "glaze", lift=-0.2)
        for k in (-1, 0, 1):
            p.add(orb((0.0075, 0.0130, 0.0065), (x + s * 0.024 + 0.012 * k, y - 0.052, z + 0.020), 7, 4), "gold_dark", lift=0.0)
    p.add(placed(turned([(0.0100, 0), (0.0060, 0.012), (0, 0.022)], 8), (x, y - 0.044, z + 0.176), (HALF + 0.6, 0, 0)), "gold_dark", lift=0.10)
    p.add(joined([placed(leaf(0.034, 0.024, 0.005), (x + (k - (row % 2) * 0.5 + 0.0) * 0.024, y - 0.0525 + 0.002 * abs(k), z + 0.146 - 0.022 * row), (pi - 0.10, 0, 0)) for row in range(4) for k in ((-1, 0, 1) if row % 2 == 0 else (-0.5 + 0.5, 1.0))]), "iron", "gilt", lift=0.24)


def snow_globe(p, at):
    """İçinde minik bir şato duran kar küresi."""
    x, y, z = at
    p.add(turned([(0.088, 0), (0.092, 0.010), (0.082, 0.020), (0.078, 0.048), (0.086, 0.056), (0.080, 0.066), (0, 0.066)], 24, at), "wood_dark", "matte", lift=0.10)
    p.add(band([(0.0800, 0.026), (0.0850, 0.028), (0.0850, 0.040), (0.0800, 0.042)], 24, at), "gold_dark", lift=0.10)
    p.add(orb((0.070, 0.070, 0.020), (x, y, z + 0.066), 18, 6), "white", "matte", lift=0.12)
    for dx, dy, r, h in ((0.0, 0.010, 0.020, 0.084), (-0.030, 0.000, 0.013, 0.056), (0.031, -0.002, 0.013, 0.048)):
        spot = (x + dx, y + dy, z + 0.072)
        p.add(turned([(r, 0), (r * 0.92, h * 0.80), (r * 1.20, h * 0.84), (r * 1.20, h), (0, h)], 10, spot), "stone", "matte", lift=0.0)
        p.add(turned([(r * 1.36, h), (0, h + r * 2.4)], 10, spot), "red", "matte", lift=0.0)
        p.add(turned([(r * 0.70, h + r * 1.30), (0, h + r * 2.5)], 10, spot), "white", "matte", lift=0.12)
        p.add(box((r * 0.36, 0.004, h * 0.18), (spot[0], spot[1] - r * 0.96, spot[2] + h * 0.52), 0), "flame", "flame", tones=lambda v, t, way: 0.42)
    for k in range(18):  # havada kar
        a, up = 2.4 * k, 0.082 + 0.104 * ((k * 7) % 18) / 18
        r = 0.066 * min(1.0, (0.215 - up) / 0.09)
        p.add(ball(0.0030, (x + cos(a) * r, y + sin(a) * r, z + 0.012 + up), 5, 3), "white", "glaze", lift=0.14)
    # Camı: yalnızca kenarındaki parlak iki çizgi; saydam yüzey çizilmez
    for a0, a1, r, w in ((0.35, 1.30, 0.0935, 0.0042), (2.10, 2.40, 0.0930, 0.0036)):
        path = [(x + cos(a) * r, y - 0.030, z + 0.142 + sin(a) * r) for a in (a0 + (a1 - a0) * k / 9 for k in range(10))]
        p.add(tube(path, [0.0012] + [w] * 8 + [0.0012], 6), "white", "glaze", lift=0.12)
    p.add(ring(0.0940, 0.0022, (x, y, z + 0.142), 36, (HALF, 0, 0), 4), "sapphire", "glaze", lift=0.28)
    p.add(ring(0.0940, 0.0022, (x, y, z + 0.142), 36, (0, HALF, 0), 4), "sapphire", "glaze", lift=0.28)


def fern(p, dice, at):
    """Saksısından rafın önüne sarkan sarmaşık."""
    x, y, z = at
    p.add(turned([(0.054, 0), (0.060, 0.004), (0.074, 0.080), (0.082, 0.082), (0.083, 0.102), (0.072, 0.103), (0.068, 0.092), (0, 0.092)], 18, at), "blue", "glaze", lift=0.0)
    p.add(band([(0.0655, 0.034), (0.0675, 0.035), (0.0695, 0.050), (0.0675, 0.050)], 18, at), "white", "glaze", lift=0.12)
    for k in range(11):  # yukarı açılan yapraklar
        a = 2 * pi * k / 11 + dice.uniform(-0.15, 0.15)
        up, out = dice.uniform(0.045, 0.110), dice.uniform(0.050, 0.095)
        path = [(x + cos(a) * 0.020, y + sin(a) * 0.016, z + 0.090), (x + cos(a) * out * 0.7, y + sin(a) * out * 0.5, z + 0.110 + up), (x + cos(a) * out * 1.25, y + sin(a) * out * 0.85, z + 0.095 + up * 0.8)]
        p.add(wire(path, [0.0030, 0.0028, 0.0018], 3, 2), "green", "matte", lift=-0.12)
        p.add(placed(leaf(0.062, 0.042, 0.008, bend=0.008), path[-1], (1.1, 0, a - HALF)), "green", "matte", lift=dice.uniform(-0.06, 0.12))
    for side, long in ((-0.052, 0.150), (0.010, 0.200), (0.060, 0.105)):  # sarkan dallar
        path = curve([(x + side * 0.6, y - 0.050, z + 0.096), (x + side, y - 0.105, z + 0.118), (x + side * 1.2, y - 0.166, z + 0.060), (x + side * 1.3, y - 0.186, z - long * 0.45), (x + side * 1.1, y - 0.184, z - long)], 4)
        p.add(tube(path, 0.0030, 5), "green", "matte", lift=-0.14)
        for j, q in enumerate(path[3::2]):
            s = 1 if j % 2 else -1
            p.add(placed(leaf(0.046, 0.034, 0.007, bend=0.006), q, (pi - 0.25, 0, s * 0.95)), "green", "matte", lift=dice.uniform(-0.04, 0.14))


def map_basket(p, dice, at):
    """Hasır sepette dik duran rulo haritalar."""
    x, y, z = at
    for k in range(7):
        r = 0.112 + 0.0035 * k
        p.add(ring(r, 0.0125, (x, y, z + 0.013 + 0.0225 * k), 18, tube_sides=4, squash=(1.15, 1)), "wood_light", "matte", lift=-0.16 + 0.10 * (k % 2))
    p.add(joined([wire([(x + cos(a) * 0.140, y + sin(a) * 0.122, z + 0.004), (x + cos(a) * 0.162, y + sin(a) * 0.142, z + 0.150)], 0.0060, 5, 1) for a in (2 * pi * (k + 0.5) / 14 for k in range(14))]), "wood", "matte", lift=0.0)
    p.add(ring(0.140, 0.0130, (x, y, z + 0.168), 28, tube_sides=6, squash=(1.15, 1)), "wood", "matte", lift=0.10)
    p.add(cylinder(0.120, 0.010, (x, y, z + 0.100), 18), "black", "matte", lift=0.0)
    for dx, dy, h, r, lean, turn, color, tie in ((-0.062, 0.022, 0.385, 0.026, -0.14, 0.0, "cream", "red"), (0.010, 0.040, 0.420, 0.029, 0.04, 0.0, "yellow", "blue"), (0.070, 0.010, 0.350, 0.027, 0.16, 0.0, "cream", "green"), (-0.010, -0.040, 0.300, 0.025, 0.02, -0.12, "cream", "purple")):
        put = lambda shape: placed(shape, (x + dx, y + dy, z + 0.080), (turn, lean, 0))
        p.add(put(turned([(r, 0), (r, h - 0.080), (r * 0.66, h - 0.080), (r * 0.60, h - 0.100), (0, h - 0.102)], 14)), color, "matte", lift=0.06)
        p.add(put(ring(r + 0.0006, 0.0042, (0, 0, (h - 0.080) * 0.62), 14, tube_sides=5)), tie, "matte", lift=0.06)


def ship(p, at):
    """Rafta duran küçük yelkenli."""
    x, y, z = at
    for s in (1, -1):  # kızak
        p.add(box((0.014, 0.090, 0.030), (x + s * 0.060, y, z + 0.015), 0.003), "wood_dark", "matte", lift=0.04)
    p.add(box((0.150, 0.016, 0.012), (x, y, z + 0.008), 0.003), "wood_dark", "matte", lift=0.0)
    rows = []
    for t in range(9):
        u = -1 + 2 * t / 8
        half, sheer = 0.036 * (1 - abs(u) ** 2.6) ** 0.7 + 0.004, 0.018 * u * u + (0.012 if u < -0.7 else 0)
        rows.append([(x + u * 0.130, y + half * a, z + 0.028 + b * (0.052 + sheer) + 0.012 * u * u * (1 - b)) for a, b in ((-1.0, 1.0), (-0.86, 0.45), (-0.36, 0.06), (0.36, 0.06), (0.86, 0.45), (1.0, 1.0))])
    n, m = len(rows), 6
    verts = [Vector(q) for row in rows for q in row]
    faces = [[i * m + j, (i + 1) * m + j, (i + 1) * m + (j + 1) % m, i * m + (j + 1) % m] for i in range(n - 1) for j in range(m)] + [list(range(m)), list(range((n - 1) * m, n * m))[::-1]]
    p.add((verts, faces), "wood", "matte", lift=0.04)
    for j in (0, 5):
        p.add(tube([Vector(row[j]) for row in rows], 0.0045, 5), "red", "matte", lift=0.04)
    p.add(cylinder(0.0050, 0.250, (x, y, z + 0.070), 7), "wood_dark", "matte", lift=0.08)
    p.add(tube([(x + 0.122, y, z + 0.098), (x + 0.165, y, z + 0.122)], 0.0036, 6), "wood_dark", "matte", lift=0.08)
    for w, low, high in ((0.150, 0.118, 0.208), (0.106, 0.222, 0.288)):  # şişmiş yelkenler
        sail = [[(x + 0.004 + 0.034 * sin(pi * t) * (1 - 0.4 * u * u), y + u * w * 0.36, z + low + (high - low) * t) for u in (k / 3 - 1 for k in range(7))] for t in (0, 0.25, 0.5, 0.75, 1.0)]
        sail = [[(x + (b - y) * 1.0, y - 0.006 - (a - x), c) for a, b, c in row] for row in sail]
        p.add(cloth(sail, (0, 0.003, 0)), "white", "matte", lift=0.10)
        for h in (low, high):
            p.add(cylinder(0.0032, w * 0.78, (x - w * 0.39, y - 0.006, z + h), 6, (0, HALF, 0)), "wood_dark", "matte", lift=0.08)
    p.add(cloth([[(x + 0.004 + 0.050 * u, y + 0.004 * sin(5 * u), z + 0.318 - v * 0.022 * (1 - 0.8 * u)) for u in (0, 0.33, 0.66, 1.0)] for v in (0, 1)], (0, 0.002, 0)), "red", "matte", lift=0.10)


def hourglass(p, at):
    x, y, z = at
    for h in (0.0, 0.186):
        p.add(turned([(0.052, h), (0.056, h + 0.004), (0.056, h + 0.014), (0.050, h + 0.018), (0, h + 0.018)], 18, at), "wood_dark", "matte", lift=0.12)
    for k in range(3):
        a = 2 * pi * k / 3 + 0.5
        p.add(turned([(0.0045, 0.016), (0.0075, 0.050), (0.0045, 0.102), (0.0075, 0.154), (0.0045, 0.188)], 7, (x + cos(a) * 0.044, y + sin(a) * 0.044, z)), "wood_light", "matte", lift=0.02)
    p.add(turned([(0.030, 0.018), (0.036, 0.040), (0.034, 0.066), (0.008, 0.100), (0.008, 0.104), (0.034, 0.138), (0.036, 0.164), (0.030, 0.186)], 16, at), "sapphire", "glaze", lift=0.34)
    p.add(band([(0.0362, 0.036), (0.0374, 0.040), (0.0366, 0.054), (0.0340, 0.058)], 16, at), "yellow", "matte", lift=0.04)
    p.add(turned([(0.0345, 0.0185), (0.0375, 0.040), (0.0340, 0.058), (0.0, 0.058)], 16, at), "yellow", "matte", lift=0.04)
    p.add(turned([(0.0100, 0.1065), (0.0290, 0.1320), (0.0350, 0.1390), (0.0, 0.1390)], 16, at), "yellow", "matte", lift=0.10)


def apple(p, at):
    x, y, z = at
    p.add(turned([(0, 0.004), (0.014, 0), (0.032, 0.014), (0.038, 0.036), (0.030, 0.058), (0.012, 0.062), (0, 0.054)], 16, at), "red", "glaze", lift=0.02)
    p.add(wire([(x, y, z + 0.054), (x + 0.004, y, z + 0.070), (x + 0.012, y, z + 0.080)], [0.0024, 0.0020, 0.0026], 5, 2), "wood_dark", "matte")
    p.add(placed(leaf(0.034, 0.020, 0.005, bend=0.004), (x + 0.005, y, z + 0.070), (0.3, 1.0, 0)), "green", "matte", lift=0.08)


def teddy(p, at, turn=0.0):
    """Zırhın dibinde oturan yamalı oyuncak ayı."""
    put = lambda shape: placed(shape, at, (0, 0, turn))
    p.add(put(orb((0.056, 0.050, 0.062), (0, 0, 0.060), 16, 10)), "wood_light", "matte", lift=-0.10)
    p.add(put(orb((0.038, 0.022, 0.044), (0, -0.034, 0.058), 13, 8)), "cream", "matte", lift=0.0)
    p.add(put(orb((0.050, 0.046, 0.045), (0, -0.006, 0.152), 16, 10)), "wood_light", "matte", lift=-0.06)
    p.add(put(orb((0.022, 0.018, 0.017), (0, -0.044, 0.142), 11, 7)), "cream", "matte", lift=0.04)
    p.add(put(orb((0.0085, 0.0055, 0.0065), (0, -0.061, 0.149), 8, 5)), "black", "glaze", lift=-0.1)
    p.add(put(wire([(-0.0080, -0.0600, 0.1370), (0, -0.0620, 0.1335), (0.0080, -0.0600, 0.1370)], 0.0014, 5, 2)), "black", "matte", lift=-0.1)
    p.add(put(orb((0.0062, 0.0040, 0.0068), (0.0185, -0.0455, 0.1640), 8, 5)), "black", "glaze", lift=-0.2)
    for a in (0.78, -0.78):  # öteki gözü çarpı dikişli
        p.add(put(placed(box((0.0160, 0.0030, 0.0034), (0, 0, 0), 0), (-0.0185, -0.0480, 0.1640), (0, a, 0))), "black", "matte", lift=-0.1)
    for s in (1, -1):
        p.add(put(orb((0.0195, 0.0100, 0.0195), (s * 0.0370, 0.000, 0.1900), 12, 7)), "wood_light", "matte", lift=-0.10)
        p.add(put(orb((0.0120, 0.0050, 0.0120), (s * 0.0370, -0.0070, 0.1890), 10, 6)), "pink", "matte", lift=0.02)
        p.add(put(wire([(s * 0.036, -0.010, 0.030), (s * 0.052, -0.050, 0.026), (s * 0.058, -0.082, 0.026)], [0.0270, 0.0250, 0.0230], 10, 2)), "wood_light", "matte", lift=-0.08)
        p.add(put(orb((0.0245, 0.0120, 0.0260), (s * 0.058, -0.0900, 0.0290), 12, 7)), "wood_light", "matte", lift=-0.02)
        p.add(put(orb((0.0140, 0.0050, 0.0155), (s * 0.058, -0.1010, 0.0280), 10, 6)), "cream", "matte", lift=0.04)
        p.add(put(wire([(s * 0.044, -0.004, 0.100), (s * 0.072, -0.020, 0.080), (s * 0.078, -0.036, 0.050)], [0.0190, 0.0185, 0.0165], 9, 2)), "wood_light", "matte", lift=-0.08)
        p.add(put(orb(0.0170, (s * 0.078, -0.038, 0.046), 9, 6)), "wood_light", "matte", lift=-0.02)
        p.add(put(placed(leaf(0.046, 0.034, 0.009), (0, -0.044, 0.108), (-0.15, s * (HALF + 0.18), 0))), "red", "matte", lift=0.08)
    p.add(put(orb((0.0090, 0.0070, 0.0090), (0, -0.0480, 0.108), 8, 5)), "red", "matte", lift=0.0)
    p.add(put(placed(box((0.026, 0.0040, 0.024), (0, 0, 0), 0), (0.016, -0.0545, 0.052), (0.04, 0.2, 0.30))), "blue", "matte", lift=0.10)


def nightcap(p, at, rot):
    """Miğferin tepesine geçirilmiş çizgili gece takkesi; ucu yana sarkar."""
    put = lambda shape: placed(shape, at, rot)
    spine = curve([(0, 0, 0.000), (0.002, 0.004, 0.060), (0.028, 0.012, 0.125), (0.096, 0.020, 0.150), (0.165, 0.022, 0.100), (0.200, 0.018, 0.020), (0.206, 0.014, -0.045)], 3)
    n = len(spine)
    radii = [0.132 * (1 - (i / (n - 1)) ** 1.15) + 0.017 for i in range(n)]
    for i in range(n - 1):  # her şerit kendi rengindedir
        p.add(put(tube([spine[i], spine[i + 1]], [radii[i], radii[i + 1]], 18)), "blue" if i % 2 else "white", "matte", lift=0.06 if i % 2 else 0.10)
    p.add(put(ring(0.146, 0.0230, (0, 0, 0.004), 26, tube_sides=8)), "white", "matte", lift=0.14)
    p.add(put(orb(0.036, tuple(Vector(spine[-1]) + Vector((0, 0, -0.024))), 14, 9)), "white", "matte", lift=0.14)
