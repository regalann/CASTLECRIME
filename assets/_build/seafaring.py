"""Korsan Kalesi'nin takımı: top, gülleler, sandal, çapa, dümen. Ön yüz -Y'dedir."""
from math import cos, pi, sin

from clockworks import FACE, circle, plate
from gilding import HALF, Piece, Vector, band, box, finish, joined, orb, placed, ring, slab, tube, turned, wire
from joinery import Wood


def rope(p, points, r=0.022, steps=2, color="cream", lift=-0.10):
    """Halat; bükümü açıklı koyulu halkalardan okunur."""
    p.add(wire(points, r, 6, steps), color, "matte", tones=lambda v, t, way: 0.44 + lift + 0.16 * sin(70 * (v.x + v.z) + 50 * v.y + 3 * way.x))


# --- Top ---

def cannon():
    """Tekerlekli gemi topu; tunç namlusunun ağzı aslan yelesi gibi yapraklıdır, fitili hazırdır."""
    p = Wood("cannon", smooth=42)
    base, tilt = (0, 0.520, 0.560), (HALF - 0.12, 0, 0)
    put = lambda shape: placed(shape, base, tilt)
    tube_ = [(0.0, -0.105), (0.036, -0.100), (0.052, -0.076), (0.036, -0.050), (0.040, -0.030), (0.130, -0.010), (0.182, 0.010), (0.200, 0.030), (0.200, 0.070), (0.190, 0.080), (0.178, 0.440), (0.150, 0.960), (0.136, 1.230), (0.144, 1.270), (0.176, 1.330), (0.178, 1.390), (0.160, 1.405), (0.096, 1.405), (0.088, 1.390), (0.088, 1.120), (0, 1.110)]
    p.add(put(turned(tube_, 24)), "gold_dark", "gilt", lift=0.0)
    p.add(put(turned([(0.0868, 1.100), (0.0868, 1.330), (0, 1.330)], 18)), "black", "matte", lift=0.0)
    for d, r in ((0.150, 0.190), (0.460, 0.180), (0.800, 0.163), (1.190, 0.142)):
        p.add(put(turned([(r - 0.006, d - 0.030), (r + 0.010, d - 0.026), (r + 0.016, d), (r + 0.010, d + 0.026), (r - 0.006, d + 0.030)], 24)), "gold", "gilt", lift=0.06)
    for k in range(12):  # ağız yaprakları
        a = 2 * pi * k / 12
        p.add(put(placed(plate([(-0.030, 0), (0.030, 0), (0.024, 0.050), (0, 0.082), (-0.024, 0.050)], 0.018, 0.006), (cos(a) * 0.150, sin(a) * 0.150, 1.262), (-0.36, 0, a + HALF))), "gold", "gilt", lift=0.02)
    skull = [(cos(a) * 0.050, 0.012 + sin(a) * 0.046) for a in (-0.60 + (pi + 1.20) * k / 10 for k in range(11))] + [(-0.026, -0.030), (-0.026, -0.052), (0.026, -0.052), (0.026, -0.030)]
    top = lambda shape, d, r: put(placed(placed(shape, (0, 0, 0), (0, 0, pi)), (0, r, d), (0.075, 0, 0)))  # namlunun üstünde, yukarı bakar
    p.add(top(plate(skull, 0.016, 0.005), 0.640, 0.164), "cream", "matte", lift=0.10)
    for s in (1, -1):
        p.add(top(plate(circle(0.012, 8, (s * 0.018, 0.014)), 0.020, 0.002), 0.640, 0.164), "black", "matte", lift=0.0)
        p.add(top(placed(box((0.150, 0.014, 0.018), (0, -0.006, 0), 0.005), (0, 0, -0.064), (0, s * 0.42, 0)), 0.640, 0.166), "cream", "matte", lift=0.04)
        p.add(tube([(s * 0.150, 0.030, 0.600), (s * 0.312, 0.030, 0.600)], 0.048, 10), "gold_dark", "gilt", lift=0.04)  # muylu
    p.add(put(tube([(0, 0.190, 0.105), (0, 0.232, 0.090), (0.024, 0.262, 0.070), (0.012, 0.292, 0.060)], 0.0085, 6)), "cream", "matte", lift=0.0)
    # Kundak: basamaklı iki yanak
    side = [(-0.550, 0.160), (0.620, 0.160), (0.620, 0.330), (0.560, 0.350), (0.320, 0.350), (0.300, 0.450), (0.040, 0.470), (0.000, 0.560), (-0.130, 0.560), (-0.160, 0.640), (-0.420, 0.640), (-0.550, 0.470)]
    for s in (1, -1):
        turn = lambda shape, x: placed(shape, (x, 0, 0), (0, 0, HALF))
        p.add(turn(plate(side, 0.090, 0.010, (0, 0.045, 0), centre=(-0.02, 0.38)), s * 0.250) if s < 0 else placed(plate([(-x, z) for x, z in side][::-1], 0.090, 0.010, (0, 0.045, 0), centre=(0.02, 0.38)), (0.250, 0, 0), (0, 0, -HALF)), "wood", "matte", lift=0.02)
        for y0, y1, z in ((-0.540, 0.610, 0.205), (-0.400, -0.180, 0.625)):
            p.add(box((0.104, y1 - y0, 0.036), (s * 0.250, (y0 + y1) / 2, z), 0.008), "iron", "gilt", lift=0.04)
        p.add(joined([orb((0.010, 0.013, 0.013), (s * 0.303, y, 0.205), 6, 4) for y in (-0.470, -0.200, 0.040, 0.250, 0.540)]), "gold", "gilt", lift=0.06)
        for y in (-0.360, 0.420):  # tekerlek
            at, way = (s * 0.300, y, 0.160), (0, s * HALF, 0)
            p.add(turned([(0.140, 0.0), (0.155, 0.008), (0.155, 0.078), (0.140, 0.086), (0.118, 0.086), (0.112, 0.070), (0.056, 0.070)], 20, at, way), "wood_dark", "matte", lift=0.06)
            p.add(turned([(0.156, 0.022), (0.160, 0.026), (0.160, 0.060), (0.156, 0.064)], 20, at, way), "iron", "gilt", lift=0.04)
            p.add(turned([(0.058, 0.066), (0.056, 0.092), (0.040, 0.102), (0, 0.105)], 12, at, way), "gold_dark", "gilt", lift=0.04)
            for k in range(4):
                p.add(placed(box((0.200, 0.016, 0.008), (0, 0, 0.071), 0, (0, 0, pi * k / 4)), at, way), "wood", "matte", lift=-0.14)
        p.add(ring(0.036, 0.0095, (s * 0.318, 0.180, 0.400), 11, (HALF, 0, HALF), 5), "iron", "gilt", lift=0.10)
    for y in (-0.360, 0.420):
        p.add(tube([(-0.330, y, 0.160), (0.330, y, 0.160)], 0.032, 8), "iron", "gilt", lift=0.0)
    p.add(box((0.420, 0.170, 0.100), (0, 0.440, 0.300), 0.014), "wood_dark", "matte", lift=0.06)
    p.add(box((0.410, 0.900, 0.050), (0, 0.020, 0.190), 0.010), "wood_dark", "matte", lift=0.0)
    p.add(box((0.150, 0.260, 0.090), (0, 0.400, 0.385), 0.010, (0.16, 0, 0)), "wood_light", "matte", lift=0.04)
    # Yandaki kovadan sarkan halat
    rope(p, [(0.318, 0.180, 0.365), (0.350, 0.270, 0.270), (0.345, 0.380, 0.330), (0.318, 0.470, 0.390)], 0.014)
    return finish([p], (0.810, 0.886, 1.510), floor=False, reach=0.14)


def cannonballs():
    """Pirinç köşeli tahta tepside gülle piramidi; üsttekinin gözü açıktır."""
    p, r = Wood("cannonballs", smooth=50), 0.0935
    p.add(box((0.610, 0.610, 0.030), (0, 0, 0.018), 0.008), "wood", "matte", lift=0.0)
    for s in (1, -1):
        p.add(box((0.620, 0.036, 0.062), (0, s * 0.2915, 0.031), 0.010), "wood_dark", "matte", lift=0.08)
        p.add(box((0.036, 0.546, 0.060), (s * 0.2915, 0, 0.0305), 0.010), "wood_dark", "matte", lift=0.08)
        for t in (1, -1):
            p.add(box((0.062, 0.062, 0.040), (s * 0.2805, t * 0.2805, 0.034), 0.010), "gold_dark", "gilt", lift=0.06)
    spots = [(x * 2 * r, y * 2 * r, 0) for x in (-1, 0, 1) for y in (-1, 0, 1) if x or y] + [(x * r, y * r, 1.41) for x in (-1, 1) for y in (-1, 1)] + [(0, 0, 2.83)]
    for x, y, up in spots:
        p.add(orb((r, r, r), (x, y, 0.034 + r + up * r), 14, 9), "iron", "gilt", lift=0.02)
    z = 0.034 + r * 3.83
    for s in (1, -1):  # tepedeki güllenin boyalı yüzü
        p.add(orb((0.020, 0.012, 0.026), (s * 0.032, -r * 0.915, z + 0.016), 8, 5), "white", "matte", lift=0.10)
        p.add(orb((0.010, 0.008, 0.014), (s * 0.030, -r * 1.020, z + 0.014), 6, 4), "black", "matte", lift=0.0)
    p.add(tube([(sin(a) * 0.036, -r * 0.965, z - 0.018 - cos(a) * 0.016) for a in (-1.2, -0.6, 0, 0.6, 1.2)], [0.002, 0.005, 0.005, 0.005, 0.002], 4), "white", "matte", lift=0.10)
    return finish([p], (0.620, 0.509, 0.620), reach=0.10)


# --- Sandal ---

def rowboat():
    """Bindirme tahtalı sandal: iki oturak, içinde kürekler, kova ve halat. Burnu öne bakar."""
    p = Wood("rowboat", smooth=38)
    p.stands = False
    steps = [-1.540, -1.380, -1.120, -0.760, -0.340, 0.100, 0.560, 1.000, 1.400]

    def half(y):  # güverte hattının yarı eni
        t = (y + 1.55) / 2.95
        return 0.010 + 0.610 * min(sin(min(t * 1.35 + 0.02, 1.0) * HALF) ** 0.85, 1) * (1 - 0.30 * max(t - 0.62, 0) / 0.38)

    top = lambda y: 0.550 + 0.225 * max(-(y + 0.55), 0) ** 1.6 + 0.060 * max(y, 0) ** 1.5
    low = lambda y: 0.050 + 0.330 * max(-(y + 1.05) / 0.5, 0) ** 1.7
    LINES = ((0.05, 0.0), (0.42, 0.0), (0.70, 0.18), (0.86, 0.40), (0.95, 0.66), (1.0, 1.0))  # (en, yükseklik) oranı

    def point(y, j, sink=0.0):
        w, h = LINES[j]
        hw = max(half(y) * w - sink, 0.004)
        return hw, low(y) + (top(y) - low(y)) * h + (sink if j < 2 else 0)

    colors = (("wood", 0.0), ("wood", -0.06), ("wood", 0.08), ("blue", 0.0), ("cream", 0.04))
    for s in (1, -1):
        for j in range(5):  # her kaplama tahtası bir alttakinin üstüne biner
            outer, inner = [], []
            for y in steps:
                a, b = point(y, j), point(y, j + 1)
                lap = 0.012
                outer.append([Vector((s * (a[0] + lap), y, a[1] - 0.006)), Vector((s * (b[0] + 0.002), y, b[1]))])
                inner.append([Vector((s * max(a[0] - 0.030, 0.0), y, a[1] + (0.030 if j < 2 else 0.0))), Vector((s * max(b[0] - 0.030, 0.0), y, b[1] + (0.030 if j + 1 < 2 else 0.0)))])
            m = len(steps)
            verts = [v for row in outer for v in row] + [v for row in inner for v in row]
            faces = []
            for k in range(m - 1):
                a, b, c, d = 2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2
                q = 2 * m
                faces += [[a, b, c, d], [q + d, q + c, q + b, q + a], [a, d, q + d, q + a], [b, q + b, q + c, c]]
            faces += [[0, 2 * m, 2 * m + 1, 1], [2 * m - 2, 2 * m - 1, 4 * m - 1, 4 * m - 2]]
            p.add((verts, faces if s < 0 else [f[::-1] for f in faces]), colors[j][0], "matte", lift=colors[j][1])
        edge = [(s * half(y), y, top(y) + 0.012) for y in steps]
        p.add(tube(edge, 0.030, 7), "red", "glaze", lift=0.0)
        for y in (-0.10, 0.16):  # ıskarmoz çatalı
            p.add(tube([(s * half(y), y, top(y)), (s * half(y), y, top(y) + 0.115)], 0.013, 6), "gold_dark", "gilt", lift=0.04)
    # Kıç aynası ve baş direği
    y, stern = 1.400, []
    for j in range(5, -1, -1):
        stern.append((-point(y, j)[0], point(y, j)[1]))
    stern += [(-x, z) for x, z in stern[::-1]]
    p.add(slab([(-x, z) for x, z in stern[::-1]], 0.044, (0, 1.412, 0)), "wood_dark", "matte", lift=0.06)
    star = [(sin(pi * k / 5) * (0.100 if k % 2 == 0 else 0.044), cos(pi * k / 5) * (0.100 if k % 2 == 0 else 0.044)) for k in range(10)]
    p.add(placed(plate(star, 0.016, 0.005), (0, 1.432, 0.370), (0, 0, pi)), "gold", "gilt", lift=0.04)
    p.add(wire([(0, -1.300, 0.090), (0, -1.480, 0.250), (0, -1.550, 0.520), (0, -1.545, 0.815)], [0.040, 0.046, 0.046, 0.038], 8, 3), "wood_dark", "matte", lift=0.08)
    p.add(box((0.050, 2.700, 0.050), (0, 0.040, 0.0660), 0.010), "wood_dark", "matte", lift=0.0)
    for y in (-0.900, -0.200, 0.500, 1.080):  # kaburgalar
        rib = [(s * max(point(y, j)[0] - 0.034, 0.010), y, point(y, j)[1] + (0.040 if j < 2 else 0.0)) for s, js in ((-1, range(5, -1, -1)), (1, range(0, 6))) for j in js]
        p.add(tube(rib, 0.0170, 5), "wood_light", "matte", lift=-0.06)
    for y in (-0.550, 0.350):  # oturaklar
        w = half(y) * 2 - 0.080
        for k in (-1, 1):
            p.add(box((w, 0.120, 0.040), (0, y + k * 0.063, 0.420), 0.008), "wood_light", "matte", lift=0.03 * k)
        p.add(box((w - 0.05, 0.036, 0.050), (0, y, 0.376), 0.006), "wood", "matte", lift=0.0)
    for s in (1, -1):  # kürekler
        p.add(tube([(s * 0.250, -0.980, 0.470), (s * 0.330, 1.000, 0.478)], 0.0200, 8), "wood_light", "matte", lift=0.0)
        p.add(tube([(s * 0.250, -0.990, 0.470), (s * 0.244, -1.110, 0.470)], 0.0250, 8), "red", "matte", lift=0.10)
        blade_ = [(-0.030, 0), (0.030, 0), (0.074, 0.150), (0.080, 0.370), (0.050, 0.440), (-0.050, 0.440), (-0.080, 0.370), (-0.074, 0.150)]
        p.add(placed(plate(blade_, 0.022, 0.006, centre=(0, 0.22)), (s * 0.330, 0.960, 0.466), (-HALF, 0, -s * 0.04)), "wood_light", "matte", lift=0.0)
        p.add(placed(box((0.156, 0.026, 0.060), (0, -0.011, 0.330), 0.004), (s * 0.330, 0.960, 0.466), (-HALF, 0, -s * 0.04)), "red", "matte", lift=0.04)
    # Burunda sarılı halat, ortada kova
    for k in range(3):
        p.add(ring(0.140 - 0.016 * k, 0.024, (0, -0.960, 0.150 + 0.036 * k), 18, tube_sides=6), "cream", "matte", tones=lambda v, t, way: 0.36 + 0.10 * sin(90 * v.x + 70 * v.y))
    p.add(turned([(0.085, 0.100), (0.115, 0.290), (0.118, 0.296), (0.104, 0.290), (0.094, 0.180), (0, 0.180)], 14, (0.120, -0.120, 0)), "steel", "gilt", lift=0.0)
    p.add(ring(0.1150, 0.0080, (0.120, -0.120, 0.292), 14, tube_sides=5), "steel", "gilt", lift=0.14)
    p.add(tube([(0.120 + cos(a) * 0.116, -0.120 - 0.020 * sin(a), 0.292 + sin(a) * 0.090) for a in (pi * k / 8 for k in range(9))], 0.0060, 5), "iron", "gilt", lift=0.10)
    return finish([p], (1.304, 0.782, 3.021), floor=False, reach=0.16)


# --- Çapa ve dümen ---

def anchor():
    """1,7 m'lik çapa: tahta çiposu demir çemberli, gövdesine halat dolanmış."""
    p = Piece("anchor", smooth=44)
    p.add(turned([(0.074, 0.130), (0.066, 0.300), (0.056, 0.700), (0.052, 1.200), (0.062, 1.225), (0.062, 1.330), (0.050, 1.350), (0.046, 1.430), (0.060, 1.470), (0.040, 1.500), (0, 1.505)], 12, (0, 0, 0), (0, 0, 0), (1, 0.86)), "iron", "gilt", lift=0.04)
    p.add(ring(0.118, 0.0280, (0, 0, 1.580), 18, (HALF, 0, 0), 7), "iron", "gilt", lift=0.10)
    p.add(turned([(0.030, -0.430), (0.046, -0.420), (0.066, -0.080), (0.066, 0.080), (0.046, 0.420), (0.030, 0.430)], 10, (0, 0, 1.278), (0, HALF, 0), (1, 0.90)), "wood", "matte", lift=0.0)
    for s in (1, -1):
        for x, r in ((0.100, 0.066), (0.290, 0.058)):
            p.add(turned([(r - 0.004, s * x - 0.022), (r + 0.007, s * x - 0.018), (r + 0.007, s * x + 0.018), (r - 0.004, s * x + 0.022)], 12, (0, 0, 1.278), (0, HALF, 0), (1, 0.92)), "iron", "gilt", lift=0.10)
        p.add(orb((0.050, 0.050, 0.050), (s * 0.440, 0, 1.278), 10, 6), "gold_dark", "gilt", lift=0.04)
    arc = [(sin(a) * 0.580, 0, 0.660 - cos(a) * 0.580) for a in (-1.25 + 2.5 * k / 14 for k in range(15))]
    p.add(tube(arc, [0.030, 0.040, 0.046, 0.050, 0.054, 0.060, 0.066, 0.072, 0.066, 0.060, 0.054, 0.050, 0.046, 0.040, 0.030], 9), "iron", "gilt", lift=0.04)
    p.add(orb((0.090, 0.066, 0.080), (0, 0, 0.090), 11, 7), "iron", "gilt", lift=0.0)
    for s in (1, -1):  # tırnaklar
        fluke = [(0, 0.270), (-0.060, 0.160), (-0.180, -0.050), (-0.060, -0.060), (0.020, -0.100), (0.130, -0.110), (0.075, 0.120)]
        p.add(plate(fluke if s > 0 else [(-x, z) for x, z in fluke][::-1], 0.066, 0.016, (s * 0.565, 0.033, 0.560), centre=(-s * 0.02, 0.02)), "iron", "gilt", lift=0.08)
    p.add(plate(circle(0.034, 12), 0.018, 0.005, (0, -0.050, 1.278)), "gold", "gilt", lift=0.04)
    rope(p, [(0.060, -0.010, 1.500), (0.080, -0.060, 1.400), (-0.030, -0.078, 1.130), (-0.076, -0.010, 1.060), (-0.010, 0.050, 1.000), (0.074, 0.010, 0.930), (0.020, -0.074, 0.850), (-0.076, -0.020, 0.760),
             (-0.050, -0.080, 0.560), (0.120, -0.092, 0.360), (0.180, -0.096, 0.180), (0.330, -0.110, 0.050), (0.470, -0.090, 0.030), (0.600, -0.106, 0.032)], 0.0230, 2)
    p.add(tube([(0.590, -0.104, 0.032), (0.660, -0.112, 0.032)], [0.026, 0.034], 7), "cream", "matte", lift=-0.20)
    return finish([p], (1.390, 1.719, 0.216), floor=False, reach=0.12)


def ship_wheel():
    """Dümen; arkası duvara dayanır, `wheel` ortasından döner."""
    p = Piece("ship_wheel", smooth=42)
    p.add(turned([(0.200, 0.0), (0.206, 0.010), (0.190, 0.030), (0.120, 0.042), (0.100, 0.060), (0.092, 0.110)], 20, (0, 0, 0), FACE), "wood_dark", "matte", lift=0.08)
    p.add(joined([orb((0.013, 0.009, 0.013), (cos(a) * 0.160, -0.036, sin(a) * 0.160), 6, 4) for a in (2 * pi * k / 8 for k in range(8))]), "gold", "gilt", lift=0.06)
    w = Piece("wheel", (0, -0.150, 0), smooth=42)
    at = (0, -0.150, 0)
    rim = [(0.372, -0.030), (0.384, -0.038), (0.456, -0.038), (0.468, -0.030), (0.468, 0.030), (0.456, 0.038), (0.384, 0.038), (0.372, 0.030), (0.372, -0.030)]
    w.add(band(rim, 32, at, FACE), "wood", "matte", lift=0.04)
    for r, fat in ((0.392, 0.008), (0.448, 0.008)):
        w.add(band([(r - fat, 0.036), (r - fat, 0.044), (r + fat, 0.044), (r + fat, 0.036)], 32, at, FACE), "gold", "gilt", lift=0.04)
    for i in range(8):
        a = 2 * pi * i / 8
        spin = lambda shape: placed(shape, at, (0, a, 0))
        w.add(spin(turned([(0.026, 0.080), (0.020, 0.130), (0.030, 0.200), (0.032, 0.240), (0.020, 0.320), (0.024, 0.376)], 9)), "wood_light", "matte", lift=0.0)
        w.add(spin(turned([(0.018, 0.462), (0.022, 0.476), (0.017, 0.492), (0.026, 0.540), (0.028, 0.570), (0.020, 0.608), (0, 0.620)], 9)), "wood_light", "matte", lift=0.04)
        w.add(spin(plate(circle(0.017, 9), 0.010, 0.003, (0, -0.036, 0.420))), "gold", "gilt", lift=0.06)
        w.add(spin(turned([(0.024, 0.176), (0.036, 0.184), (0.024, 0.192)], 9)), "gold", "gilt", lift=0.04)
    w.add(turned([(0.110, -0.036), (0.122, -0.026), (0.122, 0.026), (0.110, 0.036), (0.084, 0.040), (0.076, 0.052), (0.050, 0.060), (0, 0.063)], 22, at, FACE), "gold", "gilt", lift=0.02)
    rose = [(sin(pi * k / 8) * (0.076 if k % 4 == 0 else 0.052 if k % 2 == 0 else 0.022), cos(pi * k / 8) * (0.076 if k % 4 == 0 else 0.052 if k % 2 == 0 else 0.022)) for k in range(16)]  # rüzgâr gülü
    w.add(placed(plate(rose, 0.014, 0.004), (0, -0.2020, 0)), "blue_dark", "glaze", lift=0.06)
    return finish([p, w], (1.240, 1.240, 0.213), floor=False, reach=0.08)


CATALOG = {"decor": {"cannon": cannon, "cannonballs": cannonballs, "rowboat": rowboat, "anchor": anchor, "ship_wheel": ship_wheel}}
