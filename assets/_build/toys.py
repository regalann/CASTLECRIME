"""Oyuncaklar: sallanan at, tren, küpler, top, kurmalı askerin borusu, zürafalı boy cetveli. Ön yüz -Y'dedir."""
import random
from math import cos, pi, sin

from clockworks import FACE, circle, plate
from gilding import HALF, Piece, Vector, box, finish, orb, placed, ring, slab, tube, turned, wire
from hideaways import cloth
from joinery import Wood, heart, inlay, round_rect, stacked

# Rakamlar oyuncağa yakışsın diye 3 x 5 kareden yapılır
DIGITS = {"0": "75557", "1": "26227", "2": "71747", "5": "74717"}


def _smile(p, at, wide, y=0.006, thick=0.008, color="black"):
    """Boyalı gülüş."""
    x, front, z = at
    p.add(tube([(x + sin(a) * wide, front - y * cos(a), z - cos(a) * wide * 0.62) for a in (-1.1 + 2.2 * k / 6 for k in range(7))], [thick * 0.4] + [thick] * 5 + [thick * 0.4], 5), color, "matte", lift=0.0)


# --- Sallanan at ---

def rocking_horse():
    """Benekli, yün yeleli sallanan at; eyeri kırmızı, kızakları boyalı."""
    p, dice = Wood("rocking_horse", smooth=48), random.Random(6)
    arc = lambda s, r=0.950, off=0.0: [(s * (0.215 + off), sin(a) * r, 0.990 - cos(a) * r) for a in (-0.80 + 1.60 * k / 10 for k in range(11))]
    for s in (1, -1):
        p.add(tube(arc(s), [0.026] + [0.040] * 9 + [0.026], 6), "red", "glaze", lift=0.0)
        for end in (0, -1):  # kızağın kıvrık uçları
            x, y, z = arc(s)[end]
            p.add(orb((0.044, 0.044, 0.044), (x, y, z), 9, 6), "gold", "gilt", lift=0.0)
        p.add(tube([(x + s * 0.034, y, z) for x, y, z in arc(s)[1:-1]], 0.0075, 5), "gold", "gilt", lift=0.10)
        for y, t in ((-0.300, -0.430), (0.300, 0.450)):  # bacaklar
            p.add(wire([(s * 0.095, y, 0.760), (s * 0.135, y * 1.06, 0.560), (s * 0.170, (y + t) / 2, 0.360), (s * 0.205, t, 0.150)], [0.098, 0.074, 0.052, 0.046], 9, 2), "cream", "matte", lift=0.06)
            p.add(turned([(0.046, 0.0), (0.064, 0.010), (0.056, 0.070), (0.044, 0.078)], 10, (s * 0.207, t, 0.108)), "wood_dark", "matte", lift=0.0)
    for y in (-0.500, 0.500):
        p.add(tube([(-0.215, y, 0.152), (0.215, y, 0.152)], 0.0240, 8), "wood_dark", "matte", lift=0.12)
    p.add(box((0.330, 0.150, 0.024), (0, 0, 0.080), 0.006), "wood", "matte", lift=0.08)  # ayak basamağı
    # Gövde, boyun, baş
    p.add(wire([(0, 0.500, 0.800), (0, 0.420, 0.800), (0, 0.240, 0.785), (0, 0, 0.765), (0, -0.200, 0.790), (0, -0.340, 0.890), (0, -0.430, 1.050), (0, -0.515, 1.230), (0, -0.540, 1.330)],
               [0.070, 0.160, 0.186, 0.176, 0.190, 0.174, 0.128, 0.098, 0.090], 14, 2), "cream", "matte", lift=0.06)
    p.add(wire([(0, -0.440, 1.345), (0, -0.560, 1.330), (0, -0.700, 1.250), (0, -0.800, 1.185), (0, -0.850, 1.160)], [0.070, 0.112, 0.094, 0.080, 0.050], 11, 2), "cream", "matte", lift=0.06)
    p.add(orb((0.074, 0.056, 0.060), (0, -0.810, 1.172), 11, 7), "pink", "matte", lift=0.04)
    for s in (1, -1):
        p.add(orb((0.012, 0.010, 0.014), (s * 0.034, -0.858, 1.190), 6, 4), "red_dark", "matte", lift=0.0)
        p.add(orb((0.018, 0.034, 0.042), (s * 0.098, -0.600, 1.340), 9, 6), "black", "glaze", lift=0.0)
        p.add(orb((0.006, 0.010, 0.012), (s * 0.114, -0.612, 1.354), 5, 4), "white", "matte", lift=0.20)
        p.add(orb((0.010, 0.030, 0.022), (s * 0.090, -0.690, 1.232), 7, 4), "pink", "matte", lift=0.06)
        p.add(placed(turned([(0.036, 0.0), (0.040, 0.030), (0.026, 0.080), (0, 0.120)], 7, (0, 0, 0), (0, 0, 0), (1, 0.6)), (s * 0.062, -0.460, 1.400), (0.10, s * 0.22, 0)), "cream", "matte", lift=0.06)
        for k, (y, z) in enumerate(((0.290, 0.880), (0.360, 0.780), (0.220, 0.780), (-0.250, 0.900), (-0.330, 0.800), (0.120, 0.700))):  # benekler
            across = (0.186 ** 2 - (z - 0.785) ** 2) ** 0.5
            size = 0.036 - 0.004 * (k % 3)
            p.add(orb((0.008, size, size * 0.86), (s * (across - 0.002), y, z), 8, 4), "wood_light", "matte", lift=0.16)
    # Yün yele ve kuyruk
    for k in range(9):
        t = k / 8
        x, y, z = 0, -0.500 + 0.250 * (1 - t) ** 1.4 - 0.010 * t, 0.930 + 0.500 * t
        for s in (1, -1):
            drop = dice.uniform(0.110, 0.150)
            p.add(wire([(s * 0.010, y + 0.060, z + 0.030), (s * 0.075, y + 0.080, z), (s * 0.120, y + 0.070 + dice.uniform(-0.02, 0.02), z - drop)], [0.026, 0.032, 0.012], 6, 2), "copper" if k % 2 else "orange", "matte", lift=-0.12)
    for k in range(3):
        p.add(wire([((k - 1) * 0.020, -0.470, 1.440), ((k - 1) * 0.045, -0.560, 1.455), ((k - 1) * 0.050, -0.640, 1.395)], [0.028, 0.030, 0.010], 6, 2), "copper" if k % 2 else "orange", "matte", lift=-0.12)
    for k in range(5):
        x = (k - 2) * 0.026
        p.add(wire([(0, 0.490, 0.850), (x * 0.8, 0.600, 0.850), (x * 1.5, 0.680, 0.690), (x * 1.2, 0.660 - 0.02 * abs(k - 2), 0.480)], [0.030, 0.038, 0.034, 0.010], 6, 3), "copper" if k % 2 else "orange", "matte", lift=-0.12)
    # Eyer, kolan, üzengi, dizgin
    p.add(ring(0.1920, 0.0140, (0, 0.010, 0.768), 22, FACE, 5, (1, 1)), "red_dark", "matte", lift=0.10)
    saddle = []
    for y, wide, z in ((-0.150, 0.75, 0.985), (-0.110, 0.95, 0.958), (0.0, 1.05, 0.950), (0.110, 1.00, 0.965), (0.170, 0.80, 1.030)):
        saddle.append([Vector((sin(a) * 0.200, y, z - (1 - cos(a)) * 0.200)) for a in (wide * (k / 4 - 1) for k in range(9))])
    p.add(cloth(saddle, (0, 0, -0.030)), "red", "matte", lift=0.02)
    for row in (saddle[0], saddle[-1]):
        p.add(tube([tuple(v) for v in row], 0.0110, 5), "gold", "gilt", lift=0.04)
    for s in (1, -1):
        p.add(tube([(s * 0.180, 0.0, 0.860), (s * 0.205, -0.010, 0.660)], 0.0090, 5), "red_dark", "matte", lift=0.10)
        p.add(ring(0.034, 0.0080, (s * 0.207, -0.010, 0.625), 10, (HALF, 0, HALF), 5), "gold", "gilt", lift=0.04)
    p.add(ring(0.0960, 0.0085, (0, -0.735, 1.228), 14, (HALF - 0.55, 0, 0), 5), "red", "matte", lift=0.0)
    p.add(tube([(-0.190, -0.480, 1.180), (0.190, -0.480, 1.180)], 0.0190, 8), "wood_dark", "matte", lift=0.20)
    for s in (1, -1):
        p.add(orb(0.030, (s * 0.196, -0.480, 1.180), 9, 6), "gold", "gilt", lift=0.0)
        p.add(tube([(s * 0.095, -0.725, 1.225), (s * 0.110, -0.620, 1.200), (s * 0.150, -0.490, 1.180)], 0.0075, 5), "red", "matte", lift=0.0)
    return finish([p], (0.514, 1.500, 1.602), reach=0.14)


# --- Tren ---

def _wheels(p, y, count, r=0.115, gap=0.300):
    for s in (1, -1):
        for i in range(count):
            at = (s * 0.222, y + (i - (count - 1) / 2) * gap, r)
            way = (0, s * HALF, 0)
            p.add(turned([(r * 0.92, 0.0), (r, 0.008), (r, 0.044), (r * 0.92, 0.052), (r * 0.74, 0.052), (r * 0.70, 0.036), (r * 0.30, 0.036), (r * 0.26, 0.062), (0, 0.070)], 14, at, way), "yellow", "glaze", lift=0.0)
            p.add(turned([(r * 0.20, 0.060), (r * 0.18, 0.076), (0, 0.080)], 8, at, way), "red", "glaze", lift=0.04)
            for k in range(4):
                a = pi * k / 4
                p.add(placed(box((r * 1.30, 0.018, 0.010), (0, 0, 0.040), 0, (0, 0, a)), at, way), "yellow", "glaze", lift=0.10)


def toy_train():
    """Raysız oyuncak tren: 1 lokomotif, 2 vagon. Yüzü gülen lokomotifin bacasında pamuktan duman vardır."""
    p = Piece("toy_train", smooth=42)
    line = lambda w, d, y, r=0.030: [(a, b + y) for a, b in round_rect(w, d, r, 2)]
    # Lokomotif
    p.add(stacked([(line(0.396, 0.960, -0.930), 0.150), (line(0.424, 0.990, -0.930), 0.165), (line(0.424, 0.990, -0.930), 0.235), (line(0.404, 0.970, -0.930), 0.250)]), "blue_dark", "glaze", lift=0.06)
    p.add(turned([(0.180, 0.0), (0.190, 0.012), (0.190, 0.520), (0.172, 0.545), (0.150, 0.552)], 20, (0, -0.780, 0.440), FACE), "red", "glaze", lift=0.0)
    for y in (-0.880, -1.080, -1.290):
        p.add(ring(0.1890, 0.0100, (0, y, 0.440), 20, FACE, 5), "gold", "gilt", lift=0.04)
    p.add(turned([(0.158, 0.548), (0.158, 0.566), (0.146, 0.574), (0, 0.582)], 20, (0, -0.780, 0.440), FACE), "cream", "glaze", lift=0.10)
    for s in (1, -1):
        p.add(orb((0.024, 0.012, 0.036), (s * 0.052, -1.361, 0.478), 9, 6), "black", "glaze", lift=0.0)
        p.add(orb((0.008, 0.006, 0.011), (s * 0.052 - 0.007, -1.372, 0.492), 5, 4), "white", "matte", lift=0.2)
        p.add(orb((0.028, 0.008, 0.018), (s * 0.095, -1.357, 0.420), 8, 4), "pink", "matte", lift=0.0)
    _smile(p, (0, -1.361, 0.428), 0.056)
    p.add(turned([(0.050, 0.600), (0.044, 0.640), (0.048, 0.700), (0.082, 0.780), (0.086, 0.800), (0.070, 0.804), (0.050, 0.790), (0, 0.790)], 14, (0, -1.180, 0)), "yellow", "glaze", lift=0.0)
    p.add(ring(0.084, 0.0090, (0, -1.180, 0.796), 14, tube_sides=5), "red", "glaze", lift=0.0)
    for x, y, z, r in ((0, -1.180, 0.806, 0.052), (0.034, -1.158, 0.830, 0.040), (-0.030, -1.170, 0.834, 0.036)):  # pamuk
        p.add(orb(r, (x, y, z), 8, 5), "white", "matte", lift=0.14)
    p.add(turned([(0.070, 0.600), (0.072, 0.640), (0.050, 0.690), (0.018, 0.706), (0.022, 0.722), (0, 0.732)], 14, (0, -0.950, 0)), "gold", "gilt", lift=0.04)
    p.add(turned([(0.030, 0.0), (0.056, 0.040), (0.062, 0.050), (0, 0.040)], 12, (0, -1.330, 0.650), FACE), "gold", "gilt", lift=0.04)  # far
    p.add(orb((0.040, 0.016, 0.040), (0, -1.372, 0.650), 10, 5), "yellow", "glaze", lift=0.20)
    p.add(tube([(0, -1.330, 0.590), (0, -1.330, 0.650)], 0.016, 7), "gold_dark", "gilt", lift=0.0)
    # Makinist yeri: alt duvar, dikmeler, kemerli çatı
    p.add(box((0.420, 0.360, 0.270), (0, -0.610, 0.380), 0.016), "blue", "glaze", lift=0.0)
    p.add(box((0.380, 0.030, 0.240), (0, -0.774, 0.630), 0.008), "blue", "glaze", lift=-0.04)
    for sx in (1, -1):
        for y in (-0.766, -0.454):
            p.add(box((0.044, 0.048, 0.260), (sx * 0.188, y, 0.630), 0.008), "blue", "glaze", lift=0.04)
        p.add(plate(circle(0.056, 14), 0.010, 0.003, (sx * 0.2110, -0.610, 0.390), (0, 0, sx * HALF)), "yellow", "glaze", lift=0.04)
        p.add(plate(heart(0.034), 0.010, 0.003, (sx * 0.2190, -0.610, 0.390), (0, 0, sx * HALF)), "red", "glaze", lift=0.0)
        p.add(tube([(sx * 0.290, -0.560, 0.160), (sx * 0.290, -1.300, 0.160)], 0.0110, 6), "steel", "gilt", lift=0.04)
    roof = [(sin(a) * 0.330, 0.480 + cos(a) * 0.330) for a in (0.86 - 1.72 * k / 10 for k in range(11))]
    p.add(slab([(x, z + 0.030) for x, z in roof] + [(x * 0.96, z) for x, z in reversed(roof)], 0.460, (0, -0.610, 0)), "yellow", "glaze", lift=0.02)
    for k in range(3):  # ön ızgara
        for s in (1, -1):
            p.add(tube([(s * (0.030 + 0.070 * k), -1.420 + 0.030 * k, 0.050), (s * (0.030 + 0.062 * k), -1.410 + 0.010 * k, 0.190)], 0.0130, 6), "red", "glaze", lift=0.0)
    p.add(tube([(-0.180, -1.360, 0.046), (0, -1.425, 0.046), (0.180, -1.360, 0.046)], 0.0150, 6), "red", "glaze", lift=0.0)
    _wheels(p, -0.930, 3)
    # Vagonlar
    for y, c, mark in ((0.030, "green", circle(0.046, 12)), (0.930, "purple", [(sin(pi * k / 5) * (0.060 if k % 2 == 0 else 0.026), cos(pi * k / 5) * (0.060 if k % 2 == 0 else 0.026)) for k in range(10)])):
        p.add(stacked([(line(0.410, 0.740, y), 0.150), (line(0.430, 0.760, y), 0.164), (line(0.430, 0.760, y), 0.236), (line(0.410, 0.740, y), 0.246)]), "blue_dark", "glaze", lift=0.06)
        for s in (1, -1):
            p.add(box((0.034, 0.740, 0.240), (s * 0.206, y, 0.360), 0.010), c, "glaze", lift=0.0)
            p.add(box((0.370, 0.034, 0.240), (0, y + s * 0.352, 0.360), 0.010), c, "glaze", lift=-0.04)
            p.add(box((0.050, 0.770, 0.024), (s * 0.206, y, 0.484), 0.008), "yellow", "glaze", lift=0.0)
            p.add(box((0.380, 0.050, 0.024), (0, y + s * 0.360, 0.4835), 0.008), "yellow", "glaze", lift=0.0)
            p.add(plate(mark, 0.010, 0.003, (s * 0.2210, y, 0.350), (0, 0, s * HALF)), "yellow", "glaze", lift=0.06)
            for z in (0.290, 0.410):
                p.add(box((0.010, 0.640, 0.010), (s * 0.2220, y, z), 0), c, "glaze", lift=-0.22)
        p.add(tube([(0, y - 0.370, 0.195), (0, y - 0.480, 0.195)], 0.0180, 7), "steel", "gilt", lift=0.0)
        p.add(ring(0.030, 0.0100, (0, y - 0.425, 0.200), 10, tube_sides=5), "steel", "gilt", lift=0.06)
        _wheels(p, y, 2)
    p.add(tube([(0, 1.300, 0.200), (0.06, 1.310, 0.120), (0.02, 1.316, 0.030), (0.10, 1.318, 0.014)], 0.0080, 5), "red", "matte", lift=0.0)
    return finish([p], (0.580, 0.876, 2.745), reach=0.16)


# --- Küpler ve top ---

SYMBOLS = {
    "star": [(sin(pi * i / 5) * (0.165 if i % 2 == 0 else 0.076), cos(pi * i / 5) * (0.165 if i % 2 == 0 else 0.076) - 0.010) for i in range(10)],
    "crown": [(-0.130, -0.110), (0.130, -0.110), (0.160, 0.090), (0.074, 0.005), (0, 0.135), (-0.074, 0.005), (-0.160, 0.090)],
    "heart": heart(0.150, (0, -0.005), 20),
}


def toy_block(name, color, symbol):
    """60 cm'lik ahşap küp; oyuncular üstüne çıkabilir ve arkasına saklanabilir."""
    p, k = Wood(name, smooth=30), 0.600
    p.add(box((k, k, k), (0, 0, k / 2), 0.032), "wood_light", "matte", lift=0.10)
    for turn in range(4):
        put = lambda shape, a=HALF * turn: placed(placed(shape, (0, -k / 2, k / 2)), (0, 0, 0), (0, 0, a))
        for (x, z), (w, h) in (((0, 0.232), (0.520, 0.042)), ((0, -0.232), (0.520, 0.042)), ((0.2385, 0), (0.042, 0.424)), ((-0.2385, 0), (0.042, 0.424))):
            p.add(put(box((w, 0.030, h), (x, 0, z), 0.007)), color, "glaze", lift=0.02)
        p.add(put(box((0.436, 0.012, 0.424), (0, 0, 0), 0)), "cream", "matte", lift=0.10)
        p.add(put(plate(SYMBOLS[symbol], 0.022, 0.007, (0, 0, 0))), color, "glaze", lift=0.04)
    border = [(x, y) for x, y in round_rect(0.400, 0.400, 0.050, 3)]
    inlay(p, border, k - 0.0005 + 0.0010, color, 0.0)
    inlay(p, [(x * 0.88, y * 0.88) for x, y in border], k + 0.0015, "cream", 0.06)
    inlay(p, [(x * 0.85, z * 0.85) for x, z in SYMBOLS[symbol]], k + 0.0030, color, 0.04)
    return finish([p], (0.632, 0.604, 0.632), reach=0.10)


def toy_ball():
    """Altı dilimli deniz topu; dikiş yerleri içeri çekik, tepesinde sübabı vardır."""
    p, r = Piece("toy_ball", smooth=50), 0.350
    for i, c in enumerate(("red", "cream", "blue", "cream", "yellow", "cream")):
        rows, m, n = [], 10, 5
        for a in range(m + 1):
            v = 0.16 + (pi - 0.32) * a / m
            for b in range(n + 1):
                u = 2 * pi * (i + b / n) / 6
                puff = r * (1 - 0.030 * abs(2 * b / n - 1) ** 6)
                rows.append(Vector((cos(u) * sin(v) * puff, sin(u) * sin(v) * puff, 0.352 - cos(v) * puff)))
        faces = [[a * (n + 1) + b, a * (n + 1) + b + 1, (a + 1) * (n + 1) + b + 1, (a + 1) * (n + 1) + b] for a in range(m) for b in range(n)]
        p.add((rows, faces), c, "glaze", tones=lambda v, t, way: 0.46 + 0.22 * way.z)
    for z, s in ((0.352 + r * 0.985, 1), (0.352 - r * 0.985, -1)):
        p.add(turned([(0.074, -0.010), (0.070, 0.004), (0.030, 0.010), (0, 0.010)], 14, (0, 0, z), (0 if s > 0 else pi, 0, 0)), "red", "glaze", lift=0.06)
    p.add(turned([(0.018, 0.0), (0.016, 0.016), (0, 0.018)], 8, (0, 0, 0.352 + r * 0.985 + 0.008)), "cream", "matte", lift=0.0)
    return finish([p], (0.679, 0.704, 0.689), reach=0.20)


def toy_trumpet():
    """Kurmalı askerin borusu; LeftHand ya da RightHand kemiğine bağlanır, ağızlığı +Z'dedir."""
    p = Piece("toy_trumpet", smooth=46)
    p.add(turned([(0.022, 0.0), (0.024, 0.006), (0.012, 0.024), (0.011, 0.060), (0.014, 0.280), (0.020, 0.360), (0.036, 0.420), (0.062, 0.470), (0.085, 0.500), (0.080, 0.504), (0.056, 0.474), (0.030, 0.424), (0, 0.380)], 16, (0, 0.200, 0), FACE), "gold", "gilt", lift=0.02)
    p.add(ring(0.083, 0.0050, (0, -0.300, 0), 16, FACE, 5), "gold_dark", "gilt", lift=0.10)
    p.add(wire([(0, 0.060, 0), (0, 0.075, -0.034), (0, 0.030, -0.058), (0, -0.070, -0.058), (0, -0.120, -0.034), (0, -0.108, 0)], 0.0105, 7, 2), "gold", "gilt", lift=0.0)
    for y in (0.120, -0.150):
        p.add(ring(0.0165, 0.0050, (0, y, 0), 10, FACE, 5), "gold_dark", "gilt", lift=0.08)
    rows = [[Vector((0.006 * sin(6 * y + 3 * z), 0.050 - 0.160 * k / 4, -0.064 - 0.108 * z)) for k in range(5) for y in (k / 4,)] for z in (0, 0.5, 1.0)]
    p.add(cloth(rows, (0.006, 0, 0)), "red", "matte", lift=0.02)
    p.add(tube([(0, 0.056, -0.062), (0, -0.116, -0.062)], 0.0050, 5), "gold_dark", "gilt", lift=0.0)
    for s in (1, -1):
        p.add(placed(plate([(sin(pi * i / 5) * (0.030 if i % 2 == 0 else 0.013), cos(pi * i / 5) * (0.030 if i % 2 == 0 else 0.013)) for i in range(10)], 0.004, 0.001), (s * 0.009 + 0.002, -0.030, -0.116), (0, 0, s * HALF)), "gold", "gilt", lift=0.04)
    return finish([p], (0.167, 0.264, 0.500), floor=False, reach=0.05)


# --- Boy cetveli ---

def _digits(p, text, at, high, color, y):
    """Boyalı rakamlar; her satır tek parçadır."""
    cell = high / 5
    x0 = at[0] - (len(text) * 4 - 1) * cell / 2
    for i, ch in enumerate(text):
        if ch == ".":
            p.add(box((cell, 0.012, cell), (x0 + (i * 4 + 1.5) * cell, y, at[1] - 4.5 * cell), 0), color, "matte", lift=0.0)
            continue
        for row, bits in enumerate(DIGITS[ch]):
            start = None
            for column in range(4):
                on = column < 3 and int(bits) & (4 >> column)
                if on and start is None:
                    start = column
                if not on and start is not None:
                    p.add(box(((column - start) * cell, 0.012, cell * 1.001), (x0 + (i * 4 + (start + column) / 2) * cell, y, at[1] - (row + 0.5) * cell), 0), color, "matte", lift=0.0)
                    start = None


def height_ruler():
    """Duvara asılan zürafalı boy cetveli; başlangıç noktası duvarın dibinde yerdedir."""
    p, dice = Piece("height_ruler", smooth=44), random.Random(3)
    p.add(box((0.340, 0.032, 2.696), (0, -0.018, 1.352), 0.010), "yellow", "matte", lift=0.0)
    for s in (1, -1):
        p.add(box((0.026, 0.048, 2.692), (s * 0.176, -0.0275, 1.352), 0.008), "wood_dark", "matte", lift=0.16)
    p.add(box((0.400, 0.060, 0.060), (0, -0.030, 0.030), 0.012), "wood_dark", "matte", lift=0.10)
    for i in range(1, 27):
        long = 0.068 if i % 5 == 0 else 0.046
        p.add(box((long, 0.014, 0.012 if i % 5 else 0.024), (0.162 - long / 2, -0.034, i * 0.10), 0), "wood_dark", "matte", lift=0.0)
    for i, text in ((10, "1.0"), (15, "1.5"), (20, "2.0"), (25, "2.5")):
        _digits(p, text, (-0.036, i * 0.10 + 0.0575), 0.115, "blue_dark", -0.036)
    for i in range(10):  # benekler
        z = 0.180 + 0.250 * i
        while min(abs(z - t) for t in (1.0, 1.5, 2.0, 2.5)) < 0.125:
            z += 0.05
        x, r = dice.uniform(-0.110, -0.050), dice.uniform(0.036, 0.050)
        blot = [(cos(a) * r * dice.uniform(0.85, 1.15), sin(a) * r * dice.uniform(0.85, 1.1)) for a in (2 * pi * k / 8 for k in range(8))]
        p.add(plate(blot, 0.010, 0.003, (x, -0.0310 - 0.0012 * (i % 2), z)), "orange", "matte", lift=-0.10)
    # Zürafa: boyun, baş, boynuz, kulak
    first = len(p.verts)
    p.add(wire([(0, -0.040, 2.640), (0, -0.070, 2.740), (0, -0.100, 2.820)], [0.120, 0.098, 0.092], 12, 2), "yellow", "matte", lift=0.0)
    p.add(wire([(0, -0.040, 2.850), (0, -0.090, 2.852), (0, -0.150, 2.815), (0, -0.200, 2.780), (0, -0.222, 2.772)], [0.070, 0.104, 0.086, 0.078, 0.050], 13, 2), "yellow", "matte", lift=0.04)
    p.add(orb((0.082, 0.052, 0.058), (0, -0.196, 2.768), 12, 7), "cream", "matte", lift=0.06)
    for s in (1, -1):
        p.add(orb((0.011, 0.008, 0.013), (s * 0.034, -0.240, 2.790), 6, 4), "wood_dark", "matte", lift=0.0)
        p.add(orb((0.024, 0.028, 0.036), (s * 0.080, -0.134, 2.872), 9, 6), "black", "glaze", lift=0.0)
        p.add(orb((0.009, 0.009, 0.012), (s * 0.090, -0.156, 2.884), 5, 4), "white", "matte", lift=0.2)
        p.add(tube([(s * 0.042, -0.085, 2.920), (s * 0.050, -0.080, 2.985)], [0.016, 0.013], 7), "yellow", "matte", lift=-0.10)
        p.add(orb((0.026, 0.026, 0.024), (s * 0.051, -0.080, 2.985), 9, 6), "wood_dark", "matte", lift=0.08)
        p.add(placed(turned([(0.020, 0.0), (0.040, 0.040), (0.026, 0.092), (0, 0.150)], 8, (0, 0, 0), (0, 0, 0), (1, 0.45)), (s * 0.090, -0.066, 2.868), (0, s * 1.25, 0)), "yellow", "matte", lift=0.0)
    _smile(p, (0, -0.238, 2.752), 0.036, 0.004, 0.005, "wood_dark")
    p.add(tube([(-0.110, -0.060, 2.708), (0, -0.172, 2.690), (0.110, -0.060, 2.708)], 0.0140, 6), "red", "matte", lift=0.0)  # papyon
    for s in (1, -1):
        p.add(placed(turned([(0.012, 0.0), (0.030, 0.050), (0, 0.054)], 7, (0, 0, 0), (0, 0, 0), (1, 0.6)), (0, -0.176, 2.690), (0, s * HALF, 0)), "red", "matte", lift=0.04)
    p.add(orb(0.018, (0, -0.186, 2.690), 7, 5), "red", "matte", lift=0.10)
    for v in p.verts[first:]:  # ensesi duvara girmesin
        v.y -= 0.062
    return finish([p], (0.467, 3.007, 0.290), floor=False, reach=0.10)


CATALOG = {
    "decor": {
        "rocking_horse": rocking_horse, "toy_train": toy_train, "toy_ball": toy_ball, "height_ruler": height_ruler,
        "toy_block_star": lambda: toy_block("toy_block_star", "red", "star"),
        "toy_block_crown": lambda: toy_block("toy_block_crown", "blue", "crown"),
        "toy_block_heart": lambda: toy_block("toy_block_heart", "green", "heart"),
    },
    "props": {"toy_trumpet": toy_trumpet},
}
