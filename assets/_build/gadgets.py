"""Üssün geliştirmeleri (keçe taban, alet sepeti, taşıma kayışı) ve masa radyosu. Tabanları z = 0'dadır, önleri -Y'ye bakar.

Tezgâhtaki yerleri 0,46 x 0,45 x 0,34 m'dir (en, boy, derinlik).
"""
from math import cos, pi, sin

from clockworks import FACE, circle, plate
from gilding import HALF, Piece, Vector, ball, box, curve, joined, leaf, orb, placed, ring, tube, turned, wire
from hideaways import cloth
from joinery import round_rect, stacked
from keepsakes import TAU, _blown, _done, _label
from music_room import domed, smooth_outline
from shapes import loft


def _belt(path, wide, thick, across=(0, 1, 0)):
    """Yol boyunca kenarları yuvarlak yassı kayış; eni `across` yönündedir."""
    path = [Vector(q) for q in path]
    side, rows = Vector(across), []
    for i, here in enumerate(path):
        way = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        up = side.cross(way).normalized()
        w = wide[i] if isinstance(wide, list) else wide
        rows.append([here + side * (x * w / 2) + up * (y * thick / 2) for x, y in ((-1, 0), (-0.93, 1), (0, 1.15), (0.93, 1), (1, 0), (0.93, -1), (0, -1), (-0.93, -1))])
    return loft(rows)


def _dashes(path, off, step, r=0.0013, long=0.0036):
    """Yol boyunca dikiş: her `step` noktada bir ilmek; off: yoldan uzaklık."""
    path = [Vector(q) for q in path]
    out = []
    for i in range(1, len(path) - 1, step):
        way = (path[i + 1] - path[i - 1]).normalized() * long
        out.append(tube([path[i] - way + Vector(off(i)), path[i] + way + Vector(off(i))], r, 4))
    return joined(out)


# --- Keçe taban ---

SOLE = smooth_outline([(0.0, -0.137), (0.034, -0.124), (0.051, -0.082), (0.047, -0.026), (0.037, 0.034), (0.041, 0.086), (0.032, 0.120), (0.0, 0.133), (-0.032, 0.120), (-0.041, 0.086), (-0.036, 0.034), (-0.044, -0.026), (-0.047, -0.082), (-0.030, -0.124)], 3)
UPPER = [(-0.131, 0.014, 0.058), (-0.120, 0.034, 0.076), (-0.095, 0.047, 0.088), (-0.055, 0.050, 0.100), (-0.012, 0.046, 0.121), (0.028, 0.041, 0.137), (0.070, 0.0405, 0.142), (0.104, 0.036, 0.142), (0.123, 0.025, 0.130), (0.131, 0.011, 0.110)]


def _shoe(p, put):
    grow = lambda k, z: ([(x * k, y * k) for x, y in SOLE], z)
    p.add(put(stacked([grow(1.03, 0.0), grow(1.08, 0.004), grow(1.09, 0.012), grow(1.08, 0.021), grow(1.02, 0.024)])), "green", "matte", lift=0.0)
    p.add(put(stacked([grow(1.02, 0.022), grow(1.05, 0.025), grow(1.05, 0.042), grow(1.00, 0.047)])), "white", "matte", lift=0.04)
    p.add(put(tube([(x * 1.054, y * 1.054, 0.0335) for x, y in SOLE], 0.0016, 4, closed=True)), "red", "matte")
    ways = [(Vector((x, y, 0)), Vector((SOLE[(i + 1) % len(SOLE)][0] - SOLE[i - 1][0], SOLE[(i + 1) % len(SOLE)][1] - SOLE[i - 1][1], 0)).normalized()) for i, (x, y) in enumerate(SOLE)]
    p.add(put(joined([tube([v * 1.092 - w * 0.0036 + Vector((0, 0, 0.012)), v * 1.092 + w * 0.0036 + Vector((0, 0, 0.012))], 0.0014, 4) for v, w in ways[::2]])), "cream", "matte", lift=0.05)

    # Sayanın kesitleri: (y, yarı en, tepe) yumuşatılır
    smooth_ = list(zip(curve([(w, y, 0) for y, w, h in UPPER], 3), curve([(h, y, 0) for y, w, h in UPPER], 3)))

    def section(a_, b_, k):
        return [Vector((cos(a) * max(abs(cos(a)), 1e-6) ** -0.28 * a_.x * k, a_.y * k, 0.040 + sin(a) * (b_.x - 0.040) * k)) for a in (pi * i / 16 for i in range(17))]
    cap = [i for i, (a_, _) in enumerate(smooth_) if a_.y < -0.088][-1]
    p.add(put(loft([section(a_, b_, 1.0) for a_, b_ in smooth_])), "red", "matte", lift=0.06)
    p.add(put(loft([section(a_, b_, 1.035) for a_, b_ in smooth_[:cap + 1]])), "white", "matte", lift=0.06)
    p.add(put(tube(section(*smooth_[cap], 1.036), 0.0024, 5)), "red_dark", "matte")
    p.add(put(placed(turned([(0.028, -0.030), (0.0385, -0.006), (0.0415, 0.010), (0.0405, 0.020), (0.0350, 0.023), (0.0310, 0.016), (0.0290, -0.012), (0, -0.014)], 22, squash=(0.94, 1.26)), (0, 0.068, 0.143), (0.06, 0, 0))), "red", "matte", lift=0.0)
    p.add(put(placed(ring(0.0385, 0.0042, (0, 0, 0.0205), 22, tube_sides=6, squash=(0.94, 1.26)), (0, 0.068, 0.143), (0.06, 0, 0))), "white", "matte", lift=0.04)
    tongue = smooth_outline([(-0.017, 0.0), (0.017, 0.0), (0.021, 0.040), (0.016, 0.060), (0.0, 0.066), (-0.016, 0.060), (-0.021, 0.040)], 3)
    p.add(put(placed(domed(tongue, 0.008, 0.004, (0, 0.035)), (0, 0.026, 0.124), (0.30, 0, 0))), "red_dark", "matte", lift=0.10)
    for k in range(4):  # bağcıklar ve kuşgözleri
        y, h = -0.052 + 0.022 * k, 0.1035 + 0.0098 * k
        for s in (1, -1):
            a, b = Vector((s * 0.0225, y, h - 0.0050)), Vector((-s * 0.0225, y + 0.018, h + 0.0035))
            p.add(put(tube([a, (a + b) / 2 + Vector((0, 0, 0.0085 + 0.0015 * s)), b], 0.0030, 6)), "white", "matte", lift=0.08)
            p.add(put(ring(0.0042, 0.0014, (s * 0.0245, y, h - 0.0050), 9, (0, s * 0.62, 0), 4)), "gold")
    knot = Vector((0, 0.014, 0.1450))
    for s in (1, -1):
        p.add(put(wire([knot, knot + Vector((s * 0.020, -0.010, 0.012)), knot + Vector((s * 0.036, -0.008, 0.002)), knot + Vector((s * 0.020, 0.000, -0.003)), knot], 0.0028, 6, 4)), "white", "matte", lift=0.08)
        p.add(put(wire([knot, knot + Vector((s * 0.012, -0.018, 0.001)), knot + Vector((s * 0.022, -0.034, -0.012))], [0.0028, 0.0026, 0.0032], 6, 3)), "white", "matte", lift=0.05)
    p.add(put(orb((0.0055, 0.005, 0.005), knot + Vector((0, 0, 0.002)), 8, 5)), "white", "matte", lift=0.10)


def upgrade_felt_soles():
    """Hırsızın ayakkabılarına yeşil keçe taban; biri yan yatmış, altındaki kedi patisi görünür. Yanında rulo keçe ve makara."""
    p = Piece("upgrade_felt_soles", smooth=50)
    _shoe(p, lambda shape: placed(shape, (-0.128, -0.006, 0.0), (0, 0, 0.16)))
    lying = lambda shape: placed(shape, (0.040, 0.020, 0.0535), (0, -1.36, -0.22))
    _shoe(p, lying)
    under = lambda shape: lying(placed(shape, (0, 0, 0.001), (HALF, 0, pi)))
    p.add(under(domed(smooth_outline([(0, 0.004), (0.018, -0.012), (0.012, -0.026), (0, -0.022), (-0.012, -0.026), (-0.018, -0.012)], 3), 0.003, 0.002, (0, -0.010))), "teal", "matte", lift=-0.06)
    for x, z in ((-0.024, 0.008), (-0.009, 0.022), (0.009, 0.022), (0.024, 0.008)):
        p.add(under(orb((0.0072, 0.0035, 0.0090), (x, -0.001, z), 9, 5)), "teal", "matte", lift=-0.06)
    # Rulo keçe
    y0, z0 = 0.112, 0.0335
    roll = [(0, y0 + cos(a) * r, z0 + sin(a) * r) for a, r in ((-HALF + 0.42 * k, 0.0310 - 0.00062 * k) for k in range(40))]
    p.add(placed(_belt([(0, y0 - 0.085, 0.0026), (0, y0 - 0.045, 0.0026)] + roll, 0.150, 0.0044, (1, 0, 0)), (0.145, 0, 0)), "green", "matte", lift=0.02)
    # Makara ve iğne
    at = (-0.030, -0.112, 0.0)
    p.add(turned([(0, 0), (0.0165, 0), (0.0175, 0.003), (0.0165, 0.007), (0.0095, 0.010), (0.0095, 0.034), (0.0165, 0.037), (0.0175, 0.041), (0.0165, 0.044), (0.004, 0.044), (0, 0.040)], 18, at), "wood_light", "matte", lift=0.05)
    p.add(turned([(0.0095, 0.0095), (0.0145, 0.0115)] + [(0.0150 if k % 2 else 0.0140, 0.0125 + 0.0018 * k) for k in range(12)] + [(0.0095, 0.0345)], 18, at), "green", "matte", lift=0.06)
    p.add(wire([(-0.0155, -0.112, 0.020), (-0.006, -0.118, 0.004), (0.020, -0.128, 0.0020), (0.046, -0.114, 0.0020), (0.060, -0.122, 0.0025)], 0.0011, 4, 5), "green", "matte", lift=0.05)
    p.add(tube([(0.056, -0.121, 0.0024), (0.096, -0.131, 0.0024), (0.108, -0.134, 0.0020)], [0.0020, 0.0015, 0.0003], 5), "steel", lift=0.10)
    return _done(p, reach=0.05)


# --- Alet sepeti ---

def _fish(p, put):
    """Ağzı açık, şaşkın taze balık; başı yukarıdadır."""
    body = [(0, 0.100), (0.011, 0.097), (0.022, 0.082), (0.031, 0.056), (0.035, 0.022), (0.032, -0.018), (0.021, -0.058), (0.010, -0.086), (0.007, -0.096), (0, -0.098)]
    body = body[:1] + [(q.x, q.z) for q in curve([(r, 0, z) for r, z in body[1:-1]], 3)] + body[-1:]
    p.add(put(turned(body, 20, squash=(1, 0.62))), "teal", "glaze", lift=0.04)
    p.add(put(loft([[Vector((r * (0.42 + 0.62 * cos(a)), r * 0.63 * sin(a), z)) for a in (TAU * k / 20 for k in range(20))] for r, z in body[1:-1]])), "white", "glaze", lift=0.05)
    p.add(put(ring(0.0095, 0.0030, (0, 0, 0.0985), 14, tube_sides=6, squash=(1, 0.75))), "pink", "glaze", lift=0.05)
    p.add(put(ball((0.0080, 0.0062, 0.0030), (0, 0, 0.0990), 10, 5)), "black", "matte", lift=-0.1)
    for s in (1, -1):
        p.add(put(ball((0.0115, 0.0070, 0.0115), (-0.006, s * 0.0170, 0.064), 14, 8)), "white", "glaze", lift=0.12)
        p.add(put(ball((0.0060, 0.0040, 0.0060), (-0.0065, s * 0.0222, 0.066), 10, 6)), "black", "glaze", lift=-0.1)
        p.add(put(orb((0.0020, 0.0015, 0.0020), (-0.0085, s * 0.0258, 0.069), 6, 3)), "white", "glaze", lift=0.2)
        p.add(put(tube([(0.004 + 0.016 * sin(a) * 0.4, s * (0.0205 - 0.004 * abs(cos(a))), 0.040 + 0.017 * cos(a)) for a in (0.2 + 2.7 * k / 6 for k in range(7))], [0.0008, 0.0018, 0.0020, 0.0022, 0.0020, 0.0018, 0.0008], 5)), "blue", "glaze")
        for r in range(4):  # pullar
            for k in range(2):
                z, x = 0.018 - 0.020 * r, -0.020 + 0.0135 * k + 0.005 * (r % 2)
                wide = next(a + (b - a) * (z - q) / (w - q) for (a, q), (b, w) in zip(body, body[1:]) if w <= z <= q)
                if abs(x) < wide * 0.86:
                    y = s * wide * 0.62 * (1 - (x / wide) ** 2) ** 0.5
                    p.add(put(tube([(x - 0.0055, y * 0.985, z + 0.004), (x, y + s * 0.0012, z - 0.003), (x + 0.0055, y * 0.985, z + 0.004)], [0.0005, 0.0012, 0.0005], 4)), "blue", "glaze", lift=0.05)
        fin = [[(0.006 - 0.004 * u, s * (0.0185 + 0.014 * v), 0.020 + 0.012 * u - 0.026 * v) for u in (0, 0.5, 1)] for v in (0, 0.5, 1)]
        p.add(put(cloth(fin, (0.0025, 0, 0))), "blue", "glaze", lift=0.08)
    fan = smooth_outline([(-0.024, 0.052), (-0.050, 0.026), (-0.046, -0.010), (-0.030, -0.034), (-0.024, -0.010)], 2)
    p.add(put(plate(fan, 0.005, 0.0015, (0, 0.0025, 0), centre=(-0.036, 0.010))), "blue", "glaze", lift=0.08)


def upgrade_tool_rack():
    """Kulplu alet sepeti: şişe süt, mısır, bez, taze balık, anahtar ve tornavida."""
    p = Piece("upgrade_tool_rack", smooth=45)
    w, d = 0.205, 0.105
    p.add(stacked([(round_rect(2 * w, 2 * d, 0.010, 2), 0.0), (round_rect(2 * w + 0.006, 2 * d + 0.006, 0.012, 2), 0.005), (round_rect(2 * w + 0.006, 2 * d + 0.006, 0.012, 2), 0.016), (round_rect(2 * w, 2 * d, 0.010, 2), 0.020)]), "wood_dark", "matte", lift=0.04)
    for s in (1, -1):
        for k in range(2):  # yan tahtalar
            p.add(box((2 * w - 0.018, 0.013, 0.042), (0, s * (d - 0.0065), 0.041 + 0.044 * k), 0.004), "wood" if k else "wood_light", "matte", lift=0.04)
        side = smooth_outline([(-d, 0.0), (-d * 0.5, 0.0), (d * 0.5, 0.0), (d, 0.0), (d + 0.002, 0.05), (d * 0.94, 0.098), (0.052, 0.135), (0.036, 0.205), (0.026, 0.242), (0.0, 0.254), (-0.026, 0.242), (-0.036, 0.205), (-0.052, 0.135), (-d * 0.94, 0.098), (-d - 0.002, 0.05)], 2)
        p.add(placed(plate(side, 0.018, 0.004, (0, 0.009, 0), centre=(0, 0.09)), (s * w, 0, 0.018), (0, 0, s * HALF)), "wood_light", "matte", lift=0.05)
        for y, z in ((-0.080, 0.045), (0.080, 0.045), (-0.080, 0.090), (0.080, 0.090)):
            p.add(orb((0.004, 0.0062, 0.0062), (s * (w + 0.009), y, z), 8, 4), "gold_dark", lift=0.10)
        p.add(turned([(0.017, 0), (0.019, 0.004), (0.014, 0.012), (0, 0.015)], 14, (s * (w + 0.008), 0, 0.242), (0, s * HALF, 0)), "gold", lift=0.05)
    p.add(tube([(x, 0, 0.242) for x in (-w, -0.10, 0.0, 0.10, w)], [0.0115, 0.0135, 0.0145, 0.0135, 0.0115], 12), "wood_dark", "matte", lift=0.06)
    p.add(tube([(x, 0, 0.242) for x in (-0.060 + 0.0060 * k for k in range(21))], [0.0165 if k % 2 else 0.0152 for k in range(21)], 12), "leather", "matte", lift=0.06)
    _label(p, (0, -d, 0.072), 0.082, 0.026)
    # Şişe süt
    x, y = -0.142, 0.022
    p.add(turned([(0, 0.024), (0.030, 0.025), (0.0355, 0.034), (0.0355, 0.108), (0.029, 0.130), (0.0185, 0.150), (0.0170, 0.158), (0, 0.159)], 22, (x, y, 0)), "white", "glaze", lift=0.10, tones=lambda v, t, way: 0.62 + 0.18 * t)
    milk = placed(_blown([(0, 0.020), (0.034, 0.021), (0.040, 0.032), (0.040, 0.108), (0.033, 0.134), (0.022, 0.156), (0.0205, 0.176), (0.0245, 0.180), (0.0245, 0.188), (0.018, 0.189)], 26), (x, y, 0))
    p.add(turned([(0.026, 0.181), (0.0275, 0.186), (0.0262, 0.194), (0.020, 0.198), (0, 0.199)], 22, (x, y, 0), wave=lambda a, r, h, k: (r * (1 + (0.05 * cos(a * 11) if k == 0 else 0)), h)), "blue", "gilt", lift=0.10)
    p.add(placed(domed(circle(0.021, 20), 0.0022, 0.0010, (0, 0)), (x + 0.004, y - 0.0385, 0.078), (0, 0, 0.10)), "cream", "matte", lift=0.10)
    for q, z, r in ((-0.006, 0.004, 0.0068), (0.007, -0.004, 0.0056), (0.003, 0.010, 0.0036)):  # etiketteki inek beneği
        p.add(placed(orb((r, 0.0012, r * 0.85), (q, -0.0034, z), 9, 4), (x + 0.004, y - 0.0385, 0.078), (0, 0, 0.10)), "black", "matte")
    # Mısır
    lean = lambda shape: placed(shape, (-0.052, -0.022, 0.028), (0.10, 0.22, 0.0))
    p.add(lean(turned([(0, 0), (0.022, 0.010), (0.0265, 0.050), (0.0255, 0.105), (0.017, 0.150), (0.007, 0.170), (0, 0.172)], 14)), "yellow", "glaze", lift=-0.10)
    grains = []
    for row in range(14):
        z = 0.052 + 0.0085 * row
        r = 0.0262 if z < 0.105 else 0.0262 - 0.0095 * ((z - 0.105) / 0.045) ** 1.2 if z < 0.150 else 0.0165 - 0.009 * (z - 0.150) / 0.018
        grains += [orb((0.0052 * r / 0.026 + 0.0006, 0.0052, 0.0046), (cos(a) * r, sin(a) * r, z), 5, 3) for a in (TAU * k / 13 for k in range(13))]
    p.add(lean(joined(grains)), "yellow", "glaze", lift=0.06)
    for k, a in enumerate((0.3, 1.8, 3.4, 5.0)):
        p.add(lean(placed(leaf(0.150 - 0.016 * (k % 2), 0.044, 0.006, bend=0.030, ribs=6), (cos(a) * 0.020, sin(a) * 0.020, 0.004), (0, 0, a + HALF))), "green", "matte", lift=0.02 + 0.05 * (k % 2))
    # Bez
    for k in range(3):
        x0 = 0.024 + 0.0235 * k
        path = [(x0 - 0.010, 0, 0.022), (x0 - 0.010, 0, 0.128 + 0.008 * k), (x0 - 0.005, 0, 0.143 + 0.008 * k), (x0 + 0.002, 0, 0.143 + 0.008 * k), (x0 + 0.006, 0, 0.128 + 0.008 * k), (x0 + 0.006, 0, 0.022)]
        p.add(placed(_belt(curve(path, 3), 0.105, 0.0075), (0, 0.030, 0), (0, 0.05, 0)), "blue" if k != 1 else "white", "matte", lift=0.04)
    for z in (0.100, 0.112):
        p.add(placed(box((0.0012, 0.105, 0.0050), (0.0092, 0, z), 0), (0, 0.030, 0), (0, 0.05, 0)), "white", "matte", lift=0.05)
    _fish(p, lambda shape: placed(shape, (0.140, -0.012, 0.132), (0.06, 0.18, 0.0)))
    # Anahtar ve tornavida, bezin önünde
    spanner = smooth_outline([(-0.006, 0.0), (0.006, 0.0), (0.0055, 0.085), (0.015, 0.098), (0.016, 0.116), (0.0065, 0.124), (0.0060, 0.110), (-0.0060, 0.110), (-0.0065, 0.124), (-0.016, 0.116), (-0.015, 0.098), (-0.0055, 0.085)], 2)
    p.add(placed(plate(spanner, 0.006, 0.0015, centre=(0, 0.06)), (0.045, -0.052, 0.030), (0.06, 0.14, 0)), "steel", lift=0.06)
    driver = lambda shape: placed(shape, (0.080, -0.060, 0.030), (0.05, -0.10, 0))
    p.add(driver(turned([(0.0035, 0.0), (0.0035, 0.070), (0.0060, 0.072), (0.0068, 0.080), (0.0115, 0.088), (0.0125, 0.112, 0.10), (0.0120, 0.128, 0.10), (0.0070, 0.137), (0, 0.139)], 18, lobes=6)), "red", "glaze", lift=0.05)
    return _done(p, milk, reach=0.06)


# --- Taşıma kayışı ---

def upgrade_carry_strap():
    """Rulo yapılmış deri kayış: kırmızı kapitone omuzluk, pirinç toka, yaylı kancalar."""
    p = Piece("upgrade_carry_strap", smooth=50)
    cx, cz = -0.080, 0.112
    coil = [(cx + cos(a) * r, 0, cz + sin(a) * r) for a, r in ((-HALF - 0.21 * k, 0.1075 - 0.00100 * k) for k in range(78))]
    tail = curve([(0.196, 0, 0.032), (0.160, 0, 0.012), (0.105, 0, 0.0050), (0.020, 0, 0.0045), (cx, 0, 0.0045)], 5)
    path = tail[:-1] + coil
    p.add(_belt(path, 0.070, 0.0085), "leather", "matte", lift=0.03)
    for s in (1, -1):
        p.add(_dashes(path[:48], lambda i, s=s: (0, s * 0.0295, 0) if i < 14 else (Vector((path[i][0] - cx, s * 0.0295 * 1.0, path[i][2] - cz)).normalized() * 0.0 + Vector(((path[i][0] - cx) * 0.045, s * 0.0295, (path[i][2] - cz) * 0.045))), 1), "cream", "matte", lift=0.05)
    turn = []  # omuzluk kayışın dış katına oturur
    for k in range(25):
        q = 7.2 + 13.0 * k / 24
        a, r = -HALF - 0.21 * q, 0.1075 - 0.00100 * q + 0.0132
        turn.append((cx + cos(a) * r, 0, cz + sin(a) * r))
    wide = [0.098 - 0.034 * (abs(k - 12) / 12) ** 4 for k in range(25)]
    p.add(_belt(turn, wide, 0.018), "red", "matte", lift=0.05)
    for s in (1, -1):
        p.add(tube([Vector(q) + Vector((0, s * w * 0.5, 0)) for q, w in zip(turn, wide)], 0.0042, 6), "red_dark", "matte", lift=0.10)
    for k in range(3, 23, 3):  # kapitone dikişi
        x, _, z = turn[k]
        out = Vector((x - cx, 0, z - cz)).normalized() * 0.0098
        far = wide[k] / 2 - 0.004
        p.add(tube([Vector((x, y * far, z)) + out * (1 - 0.18 * abs(y)) for y in (-1, -0.5, 0, 0.5, 1)], 0.0019, 5), "red_dark", "matte", lift=0.0)
        for y in (-far / 2, far / 2):
            p.add(orb(0.0034, Vector((x, y, z)) + out * 1.0, 7, 4), "gold", lift=0.08)
    # Toka: tel çerçeve, dil ve kayış geçidi
    buckle = lambda shape: placed(shape, (0.205, 0, 0.036), (0, -0.62, 0))
    p.add(buckle(tube([(x, y, 0) for x, y in round_rect(0.062, 0.098, 0.014, 3)], 0.0052, 8, closed=True)), "gold", lift=0.05)
    p.add(buckle(tube([(-0.006, -0.046, 0), (-0.006, 0.046, 0)], 0.0044, 8)), "gold", lift=0.0)
    p.add(buckle(wire([(-0.006, 0, 0.002), (0.004, 0, 0.0075), (0.034, 0, 0.0062)], [0.0048, 0.0038, 0.0030], 7, 3)), "gold", lift=0.10)
    p.add(_belt([(0.150, 0, 0.0195), (0.158, 0, 0.0215)], 0.082, 0.0060), "leather", "matte", lift=0.14)
    for x in (0.068, 0.092, 0.116):  # delikler
        p.add(ring(0.0046, 0.0013, (x, 0, 0.0098 + max(x - 0.105, 0) * 0.20), 10, tube_sides=4), "gold")
    # Yaylı kancalar
    for at, turn_ in (((0.060, -0.096, 0.0085), 0.35), ((-0.030, -0.104, 0.0085), 2.9)):
        put = lambda shape: placed(shape, at, (0, 0, turn_))
        p.add(put(wire([(0.030, 0.009, 0), (0.046, 0.014, 0), (0.060, 0.004, 0), (0.056, -0.013, 0), (0.038, -0.016, 0), (0.020, -0.008, 0), (0.010, 0, 0)], [0.0045, 0.0056, 0.0060, 0.0058, 0.0056, 0.0058, 0.0060], 8, 4)), "steel", lift=0.08)
        p.add(put(tube([(0.016, -0.004, 0), (0.032, 0.010, 0)], 0.0034, 6)), "gold", lift=0.05)
        p.add(put(turned([(0.0085, 0), (0.0085, 0.010), (0.0060, 0.014), (0, 0.015)], 12, (0.0, 0, 0), (0, HALF, 0))), "steel", lift=0.0)
        p.add(put(tube([(x, y, 0) for x, y in ((q[0] - 0.012, q[1]) for q in round_rect(0.022, 0.034, 0.006, 2))], 0.0032, 6, closed=True)), "gold", lift=0.04)
    return _done(p, reach=0.05)


# --- Radyo ---

def radio():
    """Kemerli ahşap radyo: güneş ışını oymalı hoparlör, yarım ay kadran, oluklu düğmeler, teleskop anten."""
    p = Piece("radio", smooth=45)
    w, d = 0.215, 0.100

    def arch(k, low=0.020, steps=20):
        """Gövdenin kemeri, k kadar içeride."""
        a, top = w - k, 0.172
        return [(-a, low + k)] + [(-cos(q) * a, top + sin(q) * (0.158 - k)) for q in (pi * i / steps for i in range(steps + 1))] + [(a, low + k)]
    shell = [([(x, z) for x, z in arch(k)], y) for k, y in ((0.010, d), (0.0, d - 0.010), (0.0, 0.010 - d), (0.010, -d), (0.026, -d), (0.030, 0.008 - d))]
    n = len(shell[0][0])
    verts = [Vector((x, y, z)) for line, y in shell for x, z in line]
    faces = [[n * r + i, n * r + (i + 1) % n, n * (r + 1) + (i + 1) % n, n * (r + 1) + i] for r in range(len(shell) - 1) for i in range(n)]
    p.add((verts, faces + [list(range(n)), list(range(len(verts) - n, len(verts)))]), "wood", "matte", lift=0.05)
    face, high = [], 14  # ön yüz: sık örgülü, gölgesi parçaların dibinde toplansın
    for k in range(high + 1):
        z = 0.050 + (0.298 - 0.050) * k / high
        half_wide = (w - 0.031) * (max(0.0, 1 - ((z - 0.172) / 0.127) ** 2) ** 0.5 if z > 0.172 else 1.0)
        face.append([Vector((half_wide * (q / 9 - 1), 0.0065 - d, z)) for q in range(19)])
    p.add(cloth(face, (0, 0.012, 0)), "wood_light", "matte", lift=0.05)
    p.add(tube([(x, -d - 0.001, z) for x, z in arch(0.018)][1:-1], 0.0032, 6), "gold", lift=0.04)
    p.add(stacked([(round_rect(0.452, 0.222, 0.014, 3), 0.006), (round_rect(0.460, 0.230, 0.016, 3), 0.011), (round_rect(0.460, 0.230, 0.016, 3), 0.022), (round_rect(0.440, 0.210, 0.012, 3), 0.028)]), "wood_dark", "matte", lift=0.05)
    for x in (-0.195, 0.195):
        for y in (-0.085, 0.085):
            p.add(turned([(0.013, 0), (0.016, 0.003), (0.013, 0.008)], 12, (x, y, 0)), "gold_dark", lift=0.05)
    # Hoparlör: dokuma bez ve güneş ışını çıtalar
    mid, r = (0, 0.176), 0.128
    half = [(cos(a) * r, mid[1] + sin(a) * r * 1.02) for a in (pi * k / 20 for k in range(21))]
    p.add(plate(half, 0.010, 0.001, (0, -d + 0.013, 0), centre=(0, 0.21)), "cream", "matte", lift=-0.14)
    for k in range(-13, 14):  # bezin dokusu
        for s in (1, -1):
            pts = [(k * 0.014 + s * t, mid[1] + t) for t in (0.004 * q for q in range(0, 33))]
            inside = [q for q in pts if (q[0] / r) ** 2 + ((q[1] - mid[1]) / (r * 1.02)) ** 2 < 0.93]
            if len(inside) > 3:
                p.add(tube([(x, -d + 0.0028, z) for x, z in (inside[0], inside[-1])], 0.0007, 3), "gold_dark", "matte", lift=-0.05)
    for k in range(7):
        a = pi * (k + 0.5) / 7
        out, far = Vector((cos(a), 0, sin(a) * 1.02)), 0.134
        p.add(tube([Vector((0, -d + 0.001, mid[1])) + out * q for q in (0.034, 0.080, far)], [0.0038, 0.0062, 0.0088], 6), "wood_dark", "matte", lift=0.12)
    p.add(tube([(x, -d + 0.001, z) for x, z in half], 0.0062, 7), "wood_dark", "matte", lift=0.06)
    sun = [(cos(a) * 0.036, sin(a) * 0.036) for a in (pi * k / 12 for k in range(13))]
    p.add(placed(domed(sun, 0.006, 0.006, (0, 0.014)), (0, -d + 0.004, mid[1])), "gold", lift=0.05)
    p.add(box((0.300, 0.012, 0.014), (0, -d + 0.000, mid[1] - 0.004), 0.004), "wood_dark", "matte", lift=0.10)
    # Işıklı kadran
    z = 0.128
    glass = round_rect(0.250, 0.052, 0.018, 4)
    p.add(plate([(x * 1.07, z + y * 1.30) for x, y in glass], 0.010, 0.004, (0, -d + 0.008, 0), centre=(0, z)), "gold", lift=0.0)
    p.add(plate([(x, z + y) for x, y in glass], 0.0035, 0.001, (0, -d - 0.0015, 0), centre=(0, z)), "yellow", "flame", tones=lambda v, t, way: 0.40 + 0.30 * max(0, 1 - ((v.x / 0.125) ** 2 + ((v.z - z) / 0.03) ** 2)))
    for k in range(17):
        x = (k - 8) * 0.0135
        p.add(box((0.0016, 0.0012, 0.014 if k % 4 == 0 else 0.007), (x, -d - 0.0056, z + (0.009 if k % 4 == 0 else 0.0125)), 0), "wood_dark", "matte", lift=-0.1)
    p.add(box((0.222, 0.0012, 0.0014), (0, -d - 0.0056, z - 0.004), 0), "wood_dark", "matte", lift=-0.1)
    for k in range(4):
        p.add(orb((0.0036, 0.0010, 0.0036), ((k - 1.5) * 0.054, -d - 0.0055, z - 0.0135), 7, 3), "red" if k % 2 else "wood_dark", "matte")
    p.add(box((0.0030, 0.0022, 0.040), (0.040, -d - 0.0068, z), 0.0006), "red", "matte", lift=0.05)
    p.add(ball((0.0040, 0.0030, 0.0040), (0.040, -d - 0.0072, z - 0.020), 8, 5), "red", "glaze", lift=0.10)
    # Düğmeler
    for x, r in ((-0.140, 0.027), (0.140, 0.027), (-0.047, 0.015), (0.047, 0.015)):
        at = (x, -d + 0.002, 0.066)
        p.add(turned([(r * 1.28, 0), (r * 1.28, 0.003), (r * 1.10, 0.005)], 24, at, FACE), "gold", lift=0.02)
        p.add(turned([(r, 0.003), (r, 0.006, 0.09), (r * 0.94, r * 0.80, 0.09), (r * 0.80, r * 0.94), (r * 0.52, r * 0.90), (0, r * 0.88)], 36, at, FACE, lobes=18), "wood_dark", "matte", lift=0.08)
        p.add(turned([(r * 0.50, r * 0.86), (r * 0.46, r * 0.98), (0, r * 1.00)], 18, at, FACE), "gold", lift=0.05)
        p.add(box((0.0024, 0.0020, r * 0.34), (x + r * 0.42 * (1 if x > 0 else -1), -d + 0.002 - r * 0.93, 0.066 + r * 0.42), 0, (0, (0.8 if x > 0 else -0.8), 0)), "cream", "matte", lift=0.1)
    # Anten
    root, tip = Vector((0.150, 0.050, 0.286)), Vector((0.224, 0.085, 0.566))
    p.add(ball(0.0140, root + Vector((0, 0, -0.004)), 14, 9), "steel", lift=0.05)
    along = lambda t: root + (tip - root) * t
    for a, b, r in ((0.0, 0.40, 0.0052), (0.38, 0.72, 0.0038), (0.70, 1.0, 0.0025)):
        p.add(tube([along(a), along(b)], r, 8), "steel", lift=0.06)
        p.add(tube([along(b - 0.012), along(b)], r * 1.35, 8), "gold", lift=0.05)
    p.add(ball(0.0090, tip, 12, 8), "red", "glaze", lift=0.08)
    # Şömine rafında bacanın yanındaki yer 0,46 m'dir: radyo 0,41 m'ye iner, yanına nefes kalır
    return _done(p, reach=0.05, fit=0.9)


CATALOG = {"hideout": {make.__name__: make for make in (upgrade_felt_soles, upgrade_tool_rack, upgrade_carry_strap, radio)}}
