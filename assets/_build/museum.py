"""Odanın ortasında tavana asılı büyük parçalar: balina iskeleti, oyuncak zeplin, gezegenler, ejderha iskeleti.

Başlangıç kirişin altıdır (z = 0), en çok 1 m aşağı inerler; boyları X boyuncadır, burunları -X'e bakar. Uçları eskisinden
taşmaz: `Centerpieces` odaya göre yer arar. Zeplinin kırmızısı şatonun kumaşına, moru ip rengine boyanır.
"""
import random
from math import cos, exp, pi, sin

from clockworks import plate
from gilding import HALF, Piece, Vector, curve, finish, joined, orb, placed, ring, tube, turned
from hangings import _hook
from hideaways import cloth
from joinery import heart
from music_room import domed, smooth_outline
from shapes import loft

DARK = lambda v, t, w: 0.22
PALE = lambda v, t, w: 0.92
BONY = lambda v, t, w: 0.34 + 0.34 * t


def _cord(p, x, long, y=0.0, r=0.0105):
    _hook(p, (x, y), 0.032)
    p.add(tube([(x, y, 0.004), (x, y, -long)], r, 5), "wood_light", "matte", lift=0.02)
    p.add(orb((r * 2.0, r * 2.0, r * 1.7), (x, y, -long * 0.92), 7, 4), "wood_light", "matte", lift=0.10)


def _along(sections, sides=14, power=1.0):
    """X boyunca kesitlerden gövde: (x, yarı en, yarı boy, ortasının yüksekliği) listesi."""
    out = []
    for x, wide, tall, z in sections:
        if wide < 1e-4:
            out.append([Vector((x, 0, z))])
            continue
        ring_ = []
        for k in range(sides):
            a = 2 * pi * (k + 0.5) / sides
            c, s = cos(a), sin(a)
            ring_.append(Vector((x, wide * abs(c) ** power * (1 if c > 0 else -1), z + tall * abs(s) ** power * (1 if s > 0 else -1))))
        out.append(ring_)
    return loft(out)


def _drum(p, at, size, long, way=(1, 0, 0), dark=False):
    """Omur: iki ucu genişleyen makara."""
    turn = tuple(Vector(way).to_track_quat("Z", "Y").to_euler())
    p.add(placed(turned([(0, -long), (size, -long * 0.86), (size * 0.72, 0), (size, long * 0.86), (0, long)], 8), tuple(at), turn), "cream", "matte", lift=-0.06 if dark else 0.04, tones=BONY if not dark else (lambda v, t, w: 0.26 + 0.30 * t))


def _socket(p, at, r, out, glint=True):
    """Göz çukuru ve içindeki pırıltı: iskelet korkutmasın, baksın."""
    out = Vector(out).normalized()
    turn = tuple(out.to_track_quat("Z", "Y").to_euler())
    p.add(placed(ring(r * 1.02, r * 0.17, (0, 0, 0), 14, tube_sides=5), tuple(at), turn), "cream", "matte", lift=0.12)
    p.add(placed(orb((r, r, r * 0.34), (0, 0, 0), 12, 5), tuple(at), turn), "black", "matte", tones=DARK)
    if glint:
        p.add(orb(r * 0.27, tuple(Vector(at) + out * r * 0.27 + Vector((-r * 0.34, 0, r * 0.34))), 7, 4), "white", "matte", tones=PALE)


# --- Balina ---

def _penguin(p, at, size, turn):
    """Kafatasının tepesinde oturan yavru penguen."""
    put = lambda shape: placed(shape, at, (0, 0, turn), size)
    p.add(put(orb((0.46, 0.42, 0.52), (0, 0, 0.50), 12, 8)), "blue_dark", "matte")
    p.add(put(orb((0.37, 0.20, 0.42), (0, -0.25, 0.46), 10, 7)), "white", "matte", lift=0.10)
    p.add(put(orb((0.35, 0.33, 0.31), (0, -0.02, 1.08), 12, 8)), "blue_dark", "matte")
    for s in (-1, 1):
        p.add(put(orb((0.15, 0.08, 0.17), (s * 0.13, -0.27, 1.06), 8, 6)), "white", "matte", lift=0.10)
        p.add(put(orb((0.045, 0.035, 0.055), (s * 0.12, -0.345, 1.08), 6, 4)), "black", "matte", tones=DARK)
        p.add(put(orb((0.09, 0.22, 0.32), (s * 0.45, -0.02, 0.56), 8, 5)), "blue_dark", "matte", lift=0.06)
        p.add(put(orb((0.15, 0.20, 0.07), (s * 0.19, -0.36, 0.07), 8, 4)), "orange", "matte", lift=0.06)
    p.add(put(turned([(0.085, 0), (0.05, 0.07), (0, 0.13)], 7, (0, -0.32, 0.98), (HALF, 0, 0))), "orange", "matte", lift=0.08)
    p.add(put(ring(0.27, 0.075, (0, 0, 0.84), 12, tube_sides=5)), "red", "matte", lift=0.08)
    p.add(put(tube([(0.14, -0.26, 0.82), (0.18, -0.40, 0.66), (0.17, -0.44, 0.48)], [0.07, 0.075, 0.085], 5, 0.5)), "red", "matte", lift=0.04)


def whale():
    p = Piece("big_whale", smooth=58)
    spine = lambda x: -0.40 + 0.10 * sin((x + 0.6) * 1.1)
    for x, long in ((-1.40, 0.24), (0.30, 0.33), (1.75, 0.30)):
        _cord(p, x, long)
    # Omurga ve dikenleri
    for i in range(24):
        x = -0.92 + i * 0.137
        size = 0.074 * (1 - i * 0.027)
        slope = Vector((1, 0, 0.11 * cos((x + 0.6) * 1.1)))
        _drum(p, (x, 0, spine(x)), size, 0.050, slope, i % 2 == 1)
        p.add(tube([(x, 0, spine(x) + size * 0.7), (x + 0.020, 0, spine(x) + size * 1.5), (x + 0.050, 0, spine(x) + size * 2.35)], [size * 0.34, size * 0.27, size * 0.12], 5), "cream", "matte", lift=0.06)
    # Kaburgalar
    for i in range(9):
        x = -0.83 + i * 0.198
        long = 0.30 + 0.24 * sin((i + 1) / 10 * pi)
        for s in (-1, 1):
            path = [(x - 0.10 * t, s * (0.05 + sin(t * pi * 0.80) * long * 0.92), spine(x) - long * (1 - cos(t * pi * 0.62)) * 0.86) for t in (0, 0.2, 0.42, 0.64, 0.84, 1.0)]
            p.add(tube(path, [0.034, 0.030, 0.027, 0.024, 0.022, 0.014], 6), "cream", "matte", lift=0.05 if i % 2 else -0.02)
    # Kafatası
    p.add(_along([(-0.92, 0.075, 0.075, -0.40), (-0.97, 0.150, 0.130, -0.375), (-1.08, 0.208, 0.178, -0.345), (-1.24, 0.222, 0.182, -0.340), (-1.42, 0.196, 0.142, -0.372), (-1.68, 0.140, 0.094, -0.425), (-2.00, 0.092, 0.062, -0.482), (-2.26, 0.060, 0.042, -0.522), (-2.36, 0.034, 0.026, -0.536), (-2.392, 0, 0, -0.540)], 16), "cream", "matte", lift=0.06, tones=BONY)
    for s in (-1, 1):
        _socket(p, (-1.235, s * 0.212, -0.350), 0.078, (0, s, 0.02))
        p.add(orb((0.034, 0.013, 0.011), (-1.60, s * 0.118, -0.352), 8, 4), "black", "matte", tones=DARK)  # burun deliği
        # Gülümseyen çene
        jaw = curve([(-0.985, s * 0.175, -0.475), (-1.10, s * 0.225, -0.580), (-1.45, s * 0.245, -0.695), (-1.85, s * 0.190, -0.705), (-2.18, s * 0.085, -0.640), (-2.335, s * 0.0, -0.600)], 3)
        p.add(tube([tuple(q) for q in jaw], [0.030, 0.036, 0.041, 0.045, 0.047, 0.047, 0.046, 0.044, 0.042, 0.040, 0.038, 0.035, 0.032, 0.030, 0.028, 0.027], 8), "cream", "matte", lift=0.0)
        p.add(orb((0.050, 0.030, 0.042), (-1.00, s * 0.180, -0.460), 8, 5), "cream", "matte", lift=0.05)
        # Kürek kemiği, kol, dört parmak
        shoulder, elbow = Vector((-0.78, s * 0.225, -0.470)), Vector((-0.545, s * 0.415, -0.665))
        blade = placed(domed(smooth_outline([(-0.10, 0.02), (-0.02, -0.075), (0.10, -0.02), (0.13, 0.085), (0.02, 0.105)], 2), 0.010, 0.012, (0.02, 0.02), (1.0, 0.7)), (-0.76, s * 0.200, -0.420), (0, 0, 0 if s < 0 else pi))
        p.add(blade, "cream", "matte", lift=0.06)
        p.add(tube([tuple(shoulder), tuple(shoulder.lerp(elbow, 0.5)), tuple(elbow)], [0.044, 0.030, 0.040], 7), "cream", "matte", lift=0.02)
        for f in range(4):
            tip = elbow + Vector((0.335 - f * 0.050, s * (0.040 + f * 0.062), -0.085 - f * 0.050))
            path = [tuple(elbow.lerp(tip, t) + Vector((0, 0, -0.025 * sin(t * pi)))) for t in (0.06, 0.22, 0.36, 0.52, 0.66, 0.82, 1.0)]
            p.add(tube(path, [0.021, 0.014, 0.020, 0.012, 0.0165, 0.010, 0.006], 6), "cream", "matte", lift=0.06)
        # Kuyruk yüzgeci
        tail = Vector((2.20, 0, spine(2.20)))
        rows = [[tuple(tail + Vector((x0 + (x1 - x0) * q, s * y, 0.018 * sin(q * pi) - 0.10 * y * y))) for q in (0, 0.33, 0.66, 1)] for x0, x1, y in ((-0.10, 0.16, 0.0), (-0.04, 0.215, 0.12), (0.055, 0.265, 0.26), (0.175, 0.325, 0.40), (0.315, 0.378, 0.52))]
        p.add(cloth(rows, (0, 0, -0.030)), "cream", "matte", lift=0.04)
    _penguin(p, (-1.17, 0, -0.176), 0.120, -0.55)
    return finish([p], floor=False, reach=0.14)


# --- Zeplin ---

def _bear(p, at, size, turn):
    """Pilot ayıcık: deri başlık, gözlük, uçuşan atkı."""
    put = lambda shape: placed(shape, at, (0, 0, turn), size)
    p.add(put(orb((0.50, 0.44, 0.52), (0, 0, 0.30), 12, 8)), "leather", "matte", lift=0.10)
    p.add(put(orb((0.52, 0.47, 0.46), (0, 0, 1.05), 14, 9)), "leather", "matte", lift=0.14)
    p.add(put(orb((0.555, 0.500, 0.40), (0, 0.050, 1.185), 14, 8)), "wood_dark", "matte", lift=0.04)
    p.add(put(orb((0.25, 0.20, 0.18), (0, -0.40, 0.95), 10, 6)), "cream", "matte", lift=0.08)
    p.add(put(orb((0.085, 0.06, 0.06), (0, -0.575, 1.02), 7, 4)), "black", "matte", tones=DARK)
    p.add(put(tube([(0.09 * sin(b), -0.585 + 0.03 * abs(b), 0.905 - 0.05 * cos(b)) for b in (-1.2, 0, 1.2)], 0.018, 4)), "black", "matte", tones=DARK)
    for s in (-1, 1):
        p.add(put(orb((0.17, 0.09, 0.17), (s * 0.42, 0.02, 1.52), 9, 6)), "leather", "matte", lift=0.10)
        p.add(put(orb((0.10, 0.04, 0.10), (s * 0.42, -0.07, 1.52), 7, 4)), "pink", "matte", lift=0.05)
        p.add(put(orb((0.052, 0.034, 0.066), (s * 0.18, -0.445, 1.10), 7, 5)), "black", "matte", tones=DARK)
        p.add(put(ring(0.150, 0.036, (s * 0.175, -0.420, 1.345), 12, (HALF - 0.35, 0, 0), 5)), "iron", "matte", lift=0.18)
        p.add(put(orb((0.140, 0.034, 0.140), (s * 0.175, -0.415, 1.345), 10, 4)), "blue", "glaze", lift=0.20)
        p.add(put(orb((0.13, 0.15, 0.30), (s * 0.50, -0.22, 0.36), 8, 5)), "leather", "matte", lift=0.14)
    p.add(put(ring(0.36, 0.105, (0, 0, 0.68), 14, tube_sides=6)), "purple", "matte", lift=0.08)
    rows = [[tuple(Vector((0.34 + 1.05 * t, 0.16 + u * 0.13, 0.66 + 0.10 * sin(t * 7) - 0.05 * t)) ) for u in (-1, 0, 1)] for t in (0, 0.25, 0.5, 0.75, 1.0)]
    p.add(put(cloth(rows, (0, 0, -0.045))), "purple", "matte", lift=0.10)


def airship():
    p = Piece("big_airship", smooth=62)
    axis, long, wide = -0.395, 1.50, 0.300
    for x in (-0.72, 0.72):
        _cord(p, x, 0.150)
    shape = lambda t: wide * max(sin(pi * t), 0.0) ** (0.44 + 0.24 * t) * (1 - 0.10 * (t - 0.36))
    gores, rows = 12, 13
    levels = [0.5 - 0.5 * cos(pi * k / rows) for k in range(rows + 1)]
    for color in ("red", "cream"):
        verts, faces = [], []
        for g in range(gores):
            if (g % 2 == 0) != (color == "red"):
                continue
            base = len(verts)
            for t in levels:
                for u, bulge in ((0, 0.962), (0.5, 1.0), (1, 0.962)):
                    a = 2 * pi * (g + u) / gores
                    r = max(shape(t), 0.012) * bulge
                    verts.append(Vector((-long + 2 * long * t, cos(a) * r, axis + sin(a) * r)))
            faces += [[base + 3 * k + i, base + 3 * k + 3 + i, base + 3 * k + 4 + i, base + 3 * k + 1 + i] for k in range(rows) for i in (0, 1)]
        p.add((verts, faces), color, "matte", lift=0.06, tones=lambda v, t, w: 0.40 + 0.24 * t + 0.10 * w.z)
    nose = placed(turned([(0.074, 0.0), (0.071, 0.026), (0.044, 0.052), (0, 0.062)], 14), (-1.478, 0, axis), (0, -HALF, 0))
    p.add(nose, "purple", "matte", lift=0.05)
    p.add(orb((0.026, 0.030, 0.030), (-1.532, 0, axis), 8, 5), "wood_light", "matte", lift=0.10)
    for t in (0.255, 0.735):
        x, r = -long + 2 * long * t, shape(t)
        p.add(placed(ring(r * 0.992, 0.0145, (0, 0, 0), 24, tube_sides=5), (x, 0, axis), (0, HALF, 0)), "purple", "matte", lift=0.06)
    # Gülen yüzü iki yanında da burnuna yakın
    for s in (-1, 1):
        on = lambda x, z, out=0.004: (x, s * ((max(shape((x + long) / (2 * long)) ** 2 - z * z, 0)) ** 0.5 + out), axis + z)
        p.add(orb((0.030, 0.016, 0.040), on(-1.10, 0.045, -0.002), 9, 6), "black", "matte", tones=DARK)
        p.add(orb((0.0105, 0.008, 0.0125), on(-1.109, 0.060, 0.012), 6, 4), "white", "matte", tones=PALE)
        p.add(orb((0.026, 0.008, 0.017), on(-1.010, -0.010, 0.002), 8, 4), "pink", "matte", lift=0.05)
        p.add(tube([on(-1.165 + 0.052 * sin(b), -0.036 - 0.030 * cos(b), 0.004) for b in (-1.1, -0.55, 0, 0.55, 1.1)], 0.0072, 5), "black", "matte", tones=DARK)
    # Kabarık kuyruk kanatları
    fin = smooth_outline([(1.02, 0.115), (1.24, 0.100), (1.46, 0.050), (1.640, 0.085), (1.655, 0.265), (1.560, 0.300), (1.340, 0.262)], 2)
    for k in range(4):
        half = domed([(x, z) for x, z in fin], 0.004, 0.020, (1.40, 0.16), (1.0, 0.72))
        both = joined([half, placed(half, scale=(1, -1, 1))])
        p.add(placed(both, (0, 0, axis), (HALF * k, 0, 0)), "red", "matte", lift=0.02)
        p.add(placed(tube([(x, 0, z) for x, z in fin], 0.0095, 4, closed=True), (0, 0, axis), (HALF * k, 0, 0)), "purple", "matte", lift=0.08)
    # Hasır sepet
    low, high, bx = -0.985, -0.835, -0.10
    sides = 22
    oval = lambda a, r: (bx + cos(a) * 0.265 * r, sin(a) * 0.118 * r)
    for row in range(5):  # örgü sıraları
        z = low + 0.020 + row * 0.0285
        path = [(*oval(2 * pi * k / sides, 0.95 + 0.012 * row + (0.030 if (k + row) % 2 else -0.012)), z) for k in range(sides)]
        p.add(tube(path, 0.0165, 4, closed=True), "wood_light" if row % 2 else "wood", "matte", lift=0.05)
    p.add(loft([[Vector((*oval(2 * pi * k / 16, 0.93), z)) for k in range(16)] for z in (low, high - 0.05)]), "wood_dark", "matte")
    p.add(tube([(*oval(2 * pi * k / sides, 1.05), high) for k in range(sides)], 0.0190, 6, closed=True), "wood_dark", "matte", lift=0.10)
    for x in (-0.23, 0.23):
        for s in (-1, 1):
            p.add(tube([(bx + x, s * 0.088, high), (bx + x * 1.12, s * 0.128, -0.655)], 0.0070, 5), "wood_light", "matte", lift=0.06)
    _bear(p, (bx - 0.065, 0.0, -0.900), 0.128, -HALF)
    for x, s in ((-0.17, -1), (0.09, -1), (-0.05, 1), (0.16, 1)):  # kum torbaları
        at = (bx + x, s * 0.150, -0.905)
        p.add(tube([(at[0], s * 0.135, high), (at[0], s * 0.150, -0.875)], 0.0040, 4), "wood_light", "matte")
        p.add(turned([(0, -0.072), (0.030, -0.066), (0.037, -0.032), (0.024, 0.004), (0.010, 0.014), (0.018, 0.030), (0, 0.030)], 10, at), "cream", "matte", lift=-0.10)
    # Pervane ve motoru
    p.add(placed(turned([(0, 0), (0.034, 0.002), (0.046, 0.030), (0.040, 0.088), (0, 0.090)], 12), (0.160, 0, -0.905), (0, HALF, 0)), "iron", "matte", lift=0.10)
    p.add(orb((0.026, 0.021, 0.021), (0.262, 0, -0.905), 9, 6), "purple", "matte", lift=0.10)
    for k in range(3):
        blade = placed(domed(smooth_outline([(0.010, -0.010), (0.070, -0.030), (0.130, -0.024), (0.138, 0.004), (0.080, 0.022), (0.010, 0.012)], 2), 0.004, 0.005, (0.08, 0), (1.0, 0.6)), (0, 0, 0), (0.42, 0, 0))
        p.add(placed(placed(blade, rot=(0, -(2 * pi * k / 3 + 0.4), 0)), (0.264, 0, -0.905), (0, 0, HALF)), "wood_light", "matte", lift=0.06)
    # Bayraklı ip
    for i in range(7):
        t = i / 6
        c = Vector((0.30 + 0.72 * t, 0, -0.850 + 0.24 * t - 0.10 * sin(t * pi)))
        if i < 6:
            n = Vector((0.30 + 0.72 * (t + 1 / 6), 0, -0.850 + 0.24 * (t + 1 / 6) - 0.10 * sin((t + 1 / 6) * pi)))
            p.add(tube([tuple(c), tuple(n)], 0.0042, 4), "wood_light", "matte")
            m = c.lerp(n, 0.5)
            p.add(plate([(-0.032, 0.0), (0.0, -0.062), (0.032, 0.0)], 0.0100, 0.002, (m.x, 0.0050, m.z), centre=(0, -0.02)), ("red", "cream", "purple")[i % 3], "matte", lift=0.05)
    p.add(tube([(0.13, 0, high), (0.30, 0, -0.850)], 0.0042, 4), "wood_light", "matte")
    return finish([p], floor=False, reach=0.12)


# --- Gezegenler ---

def _nap(p, c, r, size, turn=0.0, happy=False):
    """Uyuyan (ya da gülen) yüz: kürenin -Y yüzünde, `turn` kadar dönük."""
    c = Vector(c)

    def on(u, v, out=1.0):
        way = Vector((sin(u), -cos(u), 0)) * cos(v) + Vector((0, 0, sin(v)))
        way = Vector((way.x * cos(turn) - way.y * sin(turn), way.x * sin(turn) + way.y * cos(turn), way.z))
        return tuple(c + way * r * out)
    up = -1 if happy else 1
    for s in (-1, 1):
        p.add(tube([on(s * 0.40 * size + 0.17 * size * sin(b), 0.10 * size - up * 0.11 * size * cos(b), 1.004) for b in (-1.2, -0.6, 0, 0.6, 1.2)], r * 0.030 * size, 4), "wood_dark", "matte", tones=DARK)
        p.add(orb(r * 0.085 * size, on(s * 0.62 * size, -0.16 * size, 0.955), 7, 4), "pink", "matte", lift=0.05)
    p.add(tube([on(0.16 * size * sin(b), -0.20 * size - 0.09 * size * cos(b), 1.004) for b in (-1.2, -0.6, 0, 0.6, 1.2)], r * 0.027 * size, 4), "wood_dark", "matte", tones=DARK)


def planets():
    p = Piece("big_planets", smooth=62)
    _hook(p, r=0.060)
    p.add(tube([(0, 0, 0.004), (0, 0, -0.43)], 0.0145, 8), "iron", "matte", lift=0.08)
    for z, r in ((-0.10, 0.030), (-0.345, 0.034), (-0.415, 0.036)):
        p.add(orb((r, r, r * 0.8), (0, 0, z), 10, 6), "iron", "matte", lift=0.14)
    sun = Vector((0, 0, -0.62))
    p.add(orb(0.205, tuple(sun), 20, 13), "orange", "matte", tones=lambda v, t, w: 0.58 + 0.10 * w.z)
    for i in range(12):  # ışınları yüzünün çevresinde: bir uzun bir kısa; tepedekinin yeri çubuğundur
        if i == 3:
            continue
        a, long = 2 * pi * i / 12, 0.100 if i % 2 == 0 else 0.070
        way = Vector((cos(a), 0, sin(a)))
        ray = turned([(0.044, 0.0), (0.030, long * 0.55), (0.012, long * 0.92), (0, long)], 7, squash=(1.0, 0.55))
        p.add(placed(ray, tuple(sun + way * 0.188), (0, HALF - a, 0)), "yellow" if i % 2 == 0 else "orange", "matte", lift=0.06)
    for turn in (0.0, pi):
        _nap(p, sun, 0.205, 1.0, turn, True)
    worlds = ((0.56, 0.4, 0.075, "copper", 0.12), (0.86, 2.3, 0.100, "blue", 0.22), (1.18, 4.1, 0.082, "red", 0.10), (1.50, 5.6, 0.145, "wood_light", 0.24))
    for i, (far, a, r, color, drop) in enumerate(worlds):
        way = Vector((cos(a), sin(a), 0))
        arm = -0.36 - far * 0.03
        end = way * far + Vector((0, 0, arm))
        p.add(tube([(0, 0, arm), tuple(way * far * 0.5 + Vector((0, 0, arm + 0.018))), tuple(end)], [0.0135, 0.0120, 0.0105], 7), "iron", "matte", lift=0.08)
        p.add(tube([(0, 0, arm), tuple(way * -0.150 + Vector((0, 0, arm)))], 0.0110, 6), "iron", "matte", lift=0.08)
        p.add(orb(0.0265 + 0.004 * i, tuple(way * -0.165 + Vector((0, 0, arm))), 9, 6), "iron", "matte", lift=0.12)  # karşı ağırlık
        p.add(orb(0.0185, tuple(end), 8, 5), "iron", "matte", lift=0.16)
        p.add(tube([tuple(end), tuple(end - Vector((0, 0, drop)))], 0.0062, 5), "wood_light", "matte")
        c = end - Vector((0, 0, drop + r * 0.94))
        p.add(orb(r, tuple(c), 16, 10), color, "matte", tones=lambda v, t, w: 0.48 + 0.14 * w.z)
        dice = random.Random(i)
        if i == 0:  # kraterler
            for k in range(9):
                u, v = k * 2.4, 0.9 * sin(k * 1.9)
                w = Vector((cos(u) * cos(v), sin(u) * cos(v), sin(v)))
                q = r * dice.uniform(0.16, 0.30)
                p.add(placed(ring(q, q * 0.24, (0, 0, 0), 9, tube_sides=4), tuple(c + w * r * 0.965), tuple(w.to_track_quat("Z", "Y").to_euler())), color, "matte", lift=0.10)
        elif i == 1:  # karalar, bulutlar
            for k in range(8):
                u, v = k * 2.4 + 0.5, 0.75 * sin(k * 2.7)
                w = Vector((cos(u) * cos(v), sin(u) * cos(v), sin(v)))
                turn = tuple(w.to_track_quat("Z", "Y").to_euler())
                q = r * dice.uniform(0.30, 0.52)
                p.add(placed(orb((q, q * 0.66, r * 0.10), (0, 0, 0), 9, 4), tuple(c + w * r * 0.955), turn), "green" if k % 3 else "white", "matte", lift=0.05)
        elif i == 2:  # buzlu kutupları, kuşakları
            for s in (-1, 1):
                p.add(orb((r * 0.46, r * 0.46, r * 0.16), tuple(c + Vector((0, 0, s * r * 0.895))), 10, 4), "white", "matte")
            for z in (-0.25, 0.22):
                p.add(ring(r * (1 - z * z) ** 0.5, r * 0.055, tuple(c + Vector((0, 0, r * z))), 16, tube_sides=4), "red_dark", "matte", lift=0.10)
        else:  # halkalı, uykucu
            for z in (0.46, -0.44):
                p.add(ring(r * (1 - z * z) ** 0.5, r * 0.050, tuple(c + Vector((0, 0, r * z))), 18, tube_sides=4), "wood", "matte", lift=0.18)
            for q0, q1, tint in ((0.182, 0.212, "wood"), (0.217, 0.246, "cream")):
                hoop = [[(q0, -0.004), (q1, -0.004), (q1, 0.004), (q0, 0.004)]]
                n = 28
                verts = [Vector((cos(2 * pi * k / n) * q, sin(2 * pi * k / n) * q, z)) for k in range(n) for q, z in hoop[0]]
                faces = [[4 * k + j, 4 * ((k + 1) % n) + j, 4 * ((k + 1) % n) + (j + 1) % 4, 4 * k + (j + 1) % 4] for k in range(n) for j in range(4)]
                p.add(placed((verts, faces), tuple(c), (0.35, 0.12, 0)), tint, "matte", lift=0.06)
            for turn in (a + HALF, a - HALF):
                _nap(p, c, r, 0.95, turn)
        if i == 1:  # uydusu
            m = c + Vector((0.145, -0.040, -0.030))
            p.add(tube([tuple(end - Vector((0, 0, 0.10))), tuple(end + Vector((0.145, -0.040, -0.115))), tuple(m)], 0.0036, 4), "iron", "matte", lift=0.10)
            p.add(orb(0.031, tuple(m), 10, 7), "white", "matte", lift=-0.05)
            for k in range(4):
                w = Vector((cos(k * 2.4), sin(k * 2.4), 0.5 * sin(k * 2.0))).normalized()
                p.add(placed(orb((0.0095, 0.0095, 0.0040), (0, 0, 0), 6, 3), tuple(m + w * 0.0295), tuple(w.to_track_quat("Z", "Y").to_euler())), "stone", "matte", lift=0.05)
    return finish([p], floor=False, reach=0.10)


# --- Ejderha ---

def dragon():
    p = Piece("big_dragon", smooth=58)
    spine = lambda x: -0.52 + 0.13 * sin(x * 1.35 + 2.3)
    lean = lambda x: Vector((1, 0, 0.175 * cos(x * 1.35 + 2.3)))
    for x, long in ((-0.95, 0.40), (0.05, 0.46), (1.30, 0.62)):
        _cord(p, x, long)
    for i in range(31):
        x = -1.60 + i * 0.1345
        size = (0.030 + 0.042 * exp(-((x + 0.25) * 1.1) ** 2)) * (1 - 0.35 * max(0, (x - 1.4) / 1.1))
        _drum(p, (x, 0, spine(x)), size, 0.046, lean(x), i % 2 == 1)
        p.add(tube([(x - 0.016, 0, spine(x) + size * 0.7), (x + 0.012, 0, spine(x) + size * 1.75), (x + 0.050, 0, spine(x) + size * 2.65)], [size * 0.46, size * 0.30, size * 0.05], 5, 0.55), "cream", "matte", lift=0.10)
    for i in range(6):
        x = -0.70 + i * 0.17
        long = 0.20 + 0.14 * sin((i + 1) / 7 * pi)
        for s in (-1, 1):
            path = [(x + 0.05 * t, s * (0.04 + sin(t * pi * 0.80) * long * 0.85), spine(x) - long * (1 - cos(t * pi * 0.62)) * 0.80) for t in (0, 0.25, 0.5, 0.75, 1.0)]
            p.add(tube(path, [0.026, 0.022, 0.020, 0.017, 0.010], 6), "cream", "matte", lift=0.05 if i % 2 else -0.02)
    for s in (-1, 1):
        shoulder = Vector((-0.62, s * 0.08, spine(-0.62) + 0.02))
        elbow = shoulder + Vector((0.30, s * 0.55, 0.10))
        wrist = elbow + Vector((-0.42, s * 0.62, 0.05))
        p.add(tube([tuple(shoulder), tuple(shoulder.lerp(elbow, 0.5)), tuple(elbow)], [0.042, 0.027, 0.038], 7), "cream", "matte", lift=0.04)
        p.add(tube([tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist)], [0.034, 0.021, 0.031], 7), "cream", "matte", lift=0.04)
        for joint, r in ((elbow, 0.041), (wrist, 0.034), (shoulder, 0.046)):
            p.add(orb(r, tuple(joint), 9, 6), "cream", "matte", lift=0.10)
        p.add(tube([tuple(wrist), tuple(wrist + Vector((-0.10, s * -0.01, 0.040))), tuple(wrist + Vector((-0.185, s * -0.03, 0.010)))], [0.020, 0.014, 0.003], 6), "white", "matte")
        tips, knuckles = [], []
        for f in range(4):
            tip = wrist + Vector((0.10 + f * 0.33, s * (0.76 - f * 0.24), -0.10 - f * 0.03))
            knuckle = wrist.lerp(tip, 0.5) + Vector((0, 0, 0.06))
            tips.append(tip)
            knuckles.append(knuckle)
            p.add(tube([tuple(wrist), tuple(wrist.lerp(knuckle, 0.5) + Vector((0, 0, 0.010))), tuple(knuckle), tuple(knuckle.lerp(tip, 0.5) + Vector((0, 0, 0.012))), tuple(tip)], [0.018, 0.0125, 0.0165, 0.0100, 0.0040], 6), "cream", "matte", lift=0.06)
        # Kemiklerin arasındaki yırtık, yamalı zar
        ribs = [(wrist, k, t) for k, t in zip(knuckles, tips)] + [(elbow, elbow + Vector((0.42, s * -0.10, -0.05)), Vector((0.62, s * 0.16, spine(0.62) - 0.02)))]
        for f in range(4):
            a, b = ribs[f], ribs[f + 1]
            rows = []
            for t in (0.10, 0.34, 0.56, 0.78, 0.97):
                q = lambda rib: rib[0].lerp(rib[1], t * 2) if t < 0.5 else rib[1].lerp(rib[2], t * 2 - 1)
                one, two = q(a), q(b)
                pull = 0.22 * t ** 3
                row = []
                for u in (0, 0.25, 0.5, 0.75, 1.0):
                    c = one.lerp(two, u)
                    c = c.lerp((a[0] + b[0]) / 2, pull * sin(u * pi)) - Vector((0, 0, 0.004 + 0.030 * sin(u * pi) * t))
                    row.append(tuple(c))
                rows.append(row)
            p.add(cloth(rows, (0, 0, -0.005)), "leather", "matte", lift=0.10, tones=lambda v, t, w: 0.42 + 0.22 * t)
            if f in (0, 2):  # dikişli yama
                c = [Vector(rows[r][k]) for r, k in ((2, 1), (2, 3), (3, 3), (3, 1))]
                mid = sum(c, Vector()) / 4
                c = [mid.lerp(q, 0.78) for q in c]
                for z in (0.0035, -0.0095):
                    p.add(cloth([[tuple(c[0] + Vector((0, 0, z))), tuple(c[1] + Vector((0, 0, z)))], [tuple(c[3] + Vector((0, 0, z))), tuple(c[2] + Vector((0, 0, z)))]], (0, 0, 0.003)), "purple" if f == 0 else "teal", "matte", lift=0.06)
        hip = Vector((0.38, s * 0.08, spine(0.38) - 0.03))
        knee = hip + Vector((0.05, s * 0.10, -0.22))
        foot = knee + Vector((0.34, s * 0.02, -0.02))
        p.add(tube([tuple(hip), tuple(hip.lerp(knee, 0.5)), tuple(knee)], [0.036, 0.022, 0.031], 7), "cream", "matte", lift=0.02)
        p.add(tube([tuple(knee), tuple(knee.lerp(foot, 0.5)), tuple(foot)], [0.028, 0.017, 0.024], 7), "cream", "matte", lift=0.02)
        for claw in range(3):
            y = (claw - 1) * 0.052
            p.add(tube([tuple(foot), tuple(foot + Vector((0.075, y * 0.8, 0.008))), tuple(foot + Vector((0.135, y * 1.1, -0.030)))], [0.015, 0.012, 0.002], 6), "white", "matte")
    # Kafatası: kısa burunlu, iri gözlü; iki yanında dişleri
    skull = Vector((-1.62, 0, spine(-1.60)))
    put = lambda shape: placed(shape, tuple(skull), (0, 0.22, 0))
    p.add(put(_along([(0.085, 0.040, 0.045, 0.030), (0.045, 0.090, 0.085, 0.045), (-0.040, 0.122, 0.106, 0.052), (-0.140, 0.118, 0.098, 0.044), (-0.245, 0.084, 0.064, 0.018), (-0.380, 0.068, 0.046, 0.000), (-0.480, 0.072, 0.048, 0.006), (-0.540, 0.056, 0.040, 0.000), (-0.572, 0, 0, -0.004)], 14)), "cream", "matte", lift=0.06, tones=BONY)
    for s in (-1, 1):
        eye = placed(([Vector((-0.095, s * 0.112, 0.060))], []), tuple(skull), (0, 0.22, 0))[0][0]
        _socket(p, tuple(eye), 0.049, (-0.12, s, 0.12))
        p.add(put(orb((0.0150, 0.0085, 0.0125), (-0.500, s * 0.058, 0.030), 7, 4)), "black", "matte", tones=DARK)
        p.add(put(tube([(-0.020, s * 0.075, 0.120), (0.110, s * 0.120, 0.185), (0.260, s * 0.165, 0.200), (0.420, s * 0.190, 0.165)], [0.031, 0.026, 0.017, 0.003], 8)), "wood_light", "matte", lift=0.02)
        for k in range(3):  # boynuzun halkaları
            t = 0.12 + 0.13 * k
            p.add(put(ring(0.0305 - 0.0035 * k, 0.0060, (-0.02 + 0.13 * (0.25 + k * 0.42), s * (0.075 + 0.045 * (0.25 + k * 0.42)), 0.120 + 0.065 * (0.25 + k * 0.42)), 9, (0, 1.05, s * 0.30), 4)), "wood", "matte", lift=0.06)
        jaw = [(0.060, s * 0.080, -0.030), (-0.040, s * 0.094, -0.098), (-0.220, s * 0.078, -0.122), (-0.400, s * 0.062, -0.112), (-0.520, s * 0.020, -0.088)]
        p.add(put(tube(jaw, [0.022, 0.026, 0.024, 0.021, 0.018], 7)), "cream", "matte", lift=0.0)
        for k in range(5):
            x = -0.205 - k * 0.072
            tooth = turned([(0.0125, 0.0), (0.0095, -0.022), (0, -0.046)], 6)
            p.add(put(placed(tooth, (x, s * (0.070 - 0.004 * abs(k - 2)), -0.024), (s * 0.10, 0, 0))), "white", "matte", lift=0.10)
            if k < 4:
                p.add(put(placed(tooth, (x - 0.036, s * 0.064, -0.106), (pi, 0, 0), 0.72)), "white", "matte", lift=0.10)
    p.add(put(tube([(-0.050, 0, 0.150), (0.010, 0, 0.190), (0.075, 0, 0.180)], [0.020, 0.013, 0.003], 6, 0.6)), "wood_light", "matte", lift=0.04)
    # Kuyruğun ucu: kalp biçimli ok
    tail = placed(domed([(x, z) for x, z in heart(0.108, n=18)], 0.006, 0.016, (0, 0), (1.0, 0.7)), (0, 0, 0), (0, 0, 0))
    both = joined([tail, placed(tail, scale=(1, -1, 1))])
    p.add(placed(both, (2.600, 0, spine(2.46) + 0.004), (HALF, 0, HALF)), "cream", "matte", lift=0.08)
    return finish([p], floor=False, reach=0.14)


CATALOG = {"decor": {"big_whale": whale, "big_airship": airship, "big_planets": planets, "big_dragon": dragon}}
