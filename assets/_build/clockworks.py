"""Saat işi: kule saati, büyük sarkaç, tek tek dişliler, dişli dolu tezgâh.

Dişlilerin diş sayısı, yarıçapı ve dönme merkezi sabittir: `visuals/pieces/living_pieces.gd` onları birbirine geçirerek çevirir.
Ön yüz -Y'dedir.
"""
from math import cos, pi, sin

from castle_kit import gear_shape
from gilding import HALF, Piece, Vector, beads, box, finish, joined, orb, placed, ring, slab, tube, turned
from hideaways import rivets
from joinery import Wood, round_rect, stacked

FACE = (HALF, 0, 0)  # +Z'yi öne çevirir


def plate(outline, depth, edge, at=(0, 0, 0), rot=(0, 0, 0), centre=(0, 0)):
    """Ön kenarı pahlı levha: outline XZ düzlemindedir, arkası y = 0'da, önü y = -depth'tedir."""
    n = len(outline)
    far = sum(((x - centre[0]) ** 2 + (z - centre[1]) ** 2) ** 0.5 for x, z in outline) / n
    k = max(1 - edge / far, 0.2)
    rows = [[(x, 0.0, z) for x, z in outline], [(x, edge - depth, z) for x, z in outline],
            [(centre[0] + (x - centre[0]) * k, -depth, centre[1] + (z - centre[1]) * k) for x, z in outline]]
    verts = [Vector(v) for row in rows for v in row]
    faces = [[n * r + i, n * r + (i + 1) % n, n * r + n + (i + 1) % n, n * r + n + i] for r in (0, 1) for i in range(n)]
    return placed((verts, faces + [list(range(n))[::-1], list(range(2 * n, 3 * n))]), at, rot)


def circle(r, n=16, at=(0, 0), squash=1.0):
    return [(at[0] + cos(2 * pi * k / n) * r, at[1] + sin(2 * pi * k / n) * r * squash) for k in range(n)]


def wheel(p, teeth, radius, tooth, thick, color, spokes, dark="gold_dark"):
    """Pahlı dişli: dişler, oluklu çember, ortaya doğru kalınlaşan kollar, perçinli göbek. Ortası p'nin yerindedir."""
    outer = gear_shape(teeth, radius, tooth)
    n, inner = len(outer), radius * 0.79
    k = lambda x, z: inner / (x * x + z * z) ** 0.5
    chip = min(tooth * 0.22, thick * 0.2)
    rows = [[(x, thick / 2, z) for x, z in outer], [(x, chip - thick / 2, z) for x, z in outer],
            [(x * (1 - chip / radius), -thick / 2, z * (1 - chip / radius)) for x, z in outer],
            [(x * k(x, z), -thick / 2, z * k(x, z)) for x, z in outer], [(x * k(x, z), thick / 2, z * k(x, z)) for x, z in outer]]
    verts = [Vector(v) for row in rows for v in row]
    faces = [[n * r + i, n * r + (i + 1) % n, n * ((r + 1) % 5) + (i + 1) % n, n * ((r + 1) % 5) + i] for r in range(5) for i in range(n)]
    p.add((verts, faces), color, "gilt", lift=0.02)
    for i in range(spokes):
        a = 2 * pi * i / spokes
        wide, slim = radius * 0.11, radius * 0.055
        arm = [(-wide, radius * 0.16), (wide, radius * 0.16), (slim, radius * 0.48), (wide * 0.9, inner * 1.02), (-wide * 0.9, inner * 1.02), (-slim, radius * 0.48)]
        p.add(placed(slab(arm, thick * 0.62), (0, 0, 0), (0, a, 0)), color, "gilt", lift=-0.04)
    p.add(turned([(radius * 0.27, -thick * 0.56), (radius * 0.27, thick * 0.56), (radius * 0.23, thick * 0.66), (radius * 0.14, thick * 0.66), (radius * 0.11, thick * 0.84), (0, thick * 0.88)], 14, (0, 0, 0), FACE), dark, "gilt", lift=0.04)
    if radius > 0.5:
        p.add(placed(beads(radius * 0.20, radius * 0.022, 6, thick * 0.67), (0, 0, 0), FACE), "steel", "gilt", lift=0.10)


def gear(name, teeth, radius, tooth, thick, color, spokes):
    p = Piece(name, smooth=30)
    wheel(p, teeth, radius, tooth, thick, color, spokes, "iron" if color != "steel" else "gold_dark")
    return finish([p], floor=False, reach=radius * 0.3)


# --- Kule saati ---

NUMERALS = ("XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI")  # dilden bağımsızdır


def _numeral(p, text, at, turn, high, color):
    wide = {"I": 0.075, "V": 0.150, "X": 0.150}
    x = -sum(wide[c] for c in text) / 2
    put = lambda shape: placed(shape, at, (0, turn, 0))
    for c in text:
        mid = x + wide[c] / 2
        for lean, off, fat in {"I": ((0, 0, 0.042),), "V": ((-0.25, -0.032, 0.046), (0.25, 0.032, 0.026)), "X": ((-0.40, 0, 0.026), (0.40, 0, 0.046))}[c]:
            p.add(put(box((fat, 0.030 + 0.005 * (lean > 0), high), (mid + off, 0, 0), 0, (0, lean, 0))), color, "matte", lift=0.10)
        x += wide[c]
    for s in (1, -1):
        p.add(put(box((sum(wide[c] for c in text) - 0.010, 0.041, 0.020), (0, 0, s * high / 2), 0)), color, "matte", lift=0.10)


def _sleeping_sun(p, r, y):
    """Uyuklayan güneş; burnu akrebin göbeğidir."""
    for k in range(16):
        a = 2 * pi * k / 16
        long = r * (0.95 if k % 2 == 0 else 0.62)
        ray = [(-r * 0.17, 0), (0, -r * 0.05), (r * 0.17, 0), (r * (0.10 if k % 2 else 0.02), long * 0.5), (0, long), (-r * (0.10 if k % 2 == 0 else 0.15), long * 0.5)]
        p.add(placed(plate(ray, 0.020, 0.008, (0, 0, r * 0.90)), (0, y, 0), (0, a, 0)), "gold" if k % 2 == 0 else "copper", "gilt", lift=0.0)
    p.add(placed(turned([(r, 0), (r, 0.020), (r * 0.90, 0.034), (r * 0.60, 0.044), (0, 0.050)], 26), (0, y, 0), FACE), "gold", "gilt", lift=0.06)
    for s in (1, -1):
        p.add(tube([(s * r * (0.42 + 0.24 * cos(a)), y - 0.046, r * (0.24 + 0.15 * sin(a))) for a in (pi + pi * k / 6 for k in range(7))], [0.006, 0.013, 0.015, 0.016, 0.015, 0.013, 0.006], 5), "wood_dark", "matte", lift=0.0)
        p.add(orb((r * 0.15, 0.016, r * 0.11), (s * r * 0.60, y - 0.036, -r * 0.16), 9, 5), "red", "matte", lift=0.16)
    p.add(tube([(r * 0.34 * sin(a), y - 0.046, -r * (0.30 + 0.20 * cos(a))) for a in (-1.2 + 2.4 * k / 6 for k in range(7))], [0.007, 0.014, 0.016, 0.017, 0.016, 0.014, 0.007], 5), "wood_dark", "matte", lift=0.0)


def clock_face_large():
    """3 m çapında kule saati; arkası duvara dayanır, başlangıç noktası ortasıdır."""
    p = Piece("clock_face_large", smooth=40)
    p.add(turned([(1.440, 0.0), (1.493, 0.020), (1.493, 0.070), (1.460, 0.095), (1.440, 0.150), (1.400, 0.168), (1.350, 0.160), (1.325, 0.110), (1.300, 0.100)], 44, (0, 0, 0), FACE), "gold_dark", "gilt", lift=0.02)
    p.add(turned([(1.320, 0.112), (0, 0.112)], 44, (0, 0, 0), FACE), "cream", "glaze", tones=lambda v, t, way: 0.70 - 0.16 * (v.x * v.x + v.z * v.z))
    p.add(placed(beads(1.420, 0.026, 36, 0.164), (0, 0, 0), FACE), "gold", "gilt", lift=0.10)
    for r, fat in ((1.268, 0.010), (0.830, 0.014), (0.795, 0.005)):
        p.add(turned([(r - fat, 0.108), (r - fat, 0.118), (r + fat, 0.118), (r + fat, 0.108)], 44, (0, 0, 0), FACE), "blue_dark", "matte", lift=0.12)
    for i in range(60):  # dakika noktaları
        a = 2 * pi * i / 60
        if i % 5:
            p.add(box((0.012, 0.012, 0.040), (sin(a) * 1.228, -0.115, cos(a) * 1.228), 0, (0, a, 0)), "blue_dark", "matte", lift=0.12)
        else:
            p.add(placed(plate([(0, 0.034), (-0.022, 0), (0, -0.034), (0.022, 0)], 0.012, 0.004), (sin(a) * 1.226, -0.110, cos(a) * 1.226), (0, a, 0)), "gold", "gilt", lift=0.0)
    for i, text in enumerate(NUMERALS):
        a = pi * i / 6
        _numeral(p, text, (sin(a) * 1.030, -0.120, cos(a) * 1.030), a, 0.270, "blue_dark")
    _sleeping_sun(p, 0.370, -0.112)
    hour = Piece("hour_hand", (0, -0.240, 0), smooth=40)
    hour.add(placed(plate([(-0.030, -0.180), (0.030, -0.180), (0.045, 0.0), (0.030, 0.420), (0.130, 0.500), (0.120, 0.600), (0.045, 0.640), (0, 0.800), (-0.045, 0.640), (-0.120, 0.600), (-0.130, 0.500), (-0.030, 0.420), (-0.045, 0.0)], 0.036, 0.008, centre=(0, 0.30)), (0, -0.222, 0)), "blue_dark", "glaze", lift=0.04)
    hour.add(ring(0.046, 0.012, (0, -0.262, 0.560), 10, FACE, 5), "gold", "gilt", lift=0.06)
    minute = Piece("minute_hand", (0, -0.290, 0), smooth=40)
    minute.add(placed(plate([(-0.055, -0.280), (0, -0.310), (0.055, -0.280), (0.022, -0.200), (0.034, 0.0), (0.020, 0.860), (0.075, 0.940), (0.030, 1.010), (0, 1.200), (-0.030, 1.010), (-0.075, 0.940), (-0.020, 0.860), (-0.034, 0.0), (-0.022, -0.200)], 0.030, 0.007, centre=(0, 0.4)), (0, -0.275, 0)), "blue_dark", "glaze", lift=0.04)
    minute.add(turned([(0.100, 0.270), (0.105, 0.310), (0.085, 0.340), (0.045, 0.362), (0, 0.370)], 16, (0, 0, 0), FACE), "gold", "gilt", lift=0.06)
    return finish([p, hour, minute], floor=False, reach=0.12)


def pendulum_great():
    """3,4 m'lik kule sarkacı; başlangıç noktası tavandaki aksıdır."""
    p = Wood("pendulum_great", smooth=40)
    p.stands = False
    p.add(turned([(0.060, 0.200), (0.070, 0.180), (0.070, -0.180), (0.060, -0.200), (0, -0.200)], 12, (0, 0, 0), FACE), "iron", "gilt", lift=0.0)
    p.add(turned([(0.110, 0.060), (0.120, 0.040), (0.120, -0.040), (0.110, -0.060)], 14, (0, 0, 0), FACE), "gold_dark", "gilt", lift=0.04)
    p.add(box((0.090, 0.046, 2.420), (0, 0, -1.260), 0.012), "wood_dark", "matte", lift=0.06)
    p.add(box((0.022, 0.056, 2.240), (0, 0, -1.260), 0.004), "gold", "gilt", lift=0.0)
    for z in (-0.300, -0.900, -1.500, -2.100):
        p.add(turned([(0.064, -0.034), (0.078, -0.022), (0.066, 0.0), (0.078, 0.022), (0.064, 0.034)], 12, (0, 0, z), (0, 0, 0), (1, 0.72)), "gold", "gilt", lift=0.04)
    for s in (1, -1):  # sarkacın üstündeki yapraklar
        curl = [(0, -2.420), (s * 0.090, -2.330), (s * 0.200, -2.300), (s * 0.170, -2.390), (s * 0.110, -2.450)]
        p.add(plate(curl if s < 0 else curl[::-1], 0.050, 0.014, (0, 0.025, 0), centre=(s * 0.110, -2.380)), "gold_dark", "gilt", lift=0.06)
    lens = [(0.0, -0.090), (0.440, -0.080), (0.500, -0.040), (0.516, 0.0), (0.500, 0.040), (0.440, 0.080), (0.400, 0.074), (0.372, 0.080), (0.300, 0.094), (0, 0.106)]
    p.add(turned(lens[1:7], 34, (0, 0, -2.880), FACE), "gold", "gilt", lift=0.02)
    p.add(turned([lens[0], lens[1]], 34, (0, 0, -2.880), FACE), "gold_dark", "gilt", lift=-0.06)
    p.add(turned(lens[6:], 34, (0, 0, -2.880), FACE), "copper", "gilt", lift=0.06)
    p.add(placed(beads(0.470, 0.016, 26, 0.070), (0, 0, -2.880), FACE), "gold", "gilt", lift=0.12)
    for s in (1, -1):  # ayın gülen yüzü
        p.add(orb((0.034, 0.018, 0.052), (s * 0.120, -0.103, -2.800), 10, 6), "black", "glaze", lift=0.0)
        p.add(orb((0.011, 0.008, 0.015), (s * 0.120 - 0.010, -0.119, -2.780), 6, 4), "white", "matte", lift=0.2)
        p.add(orb((0.055, 0.016, 0.038), (s * 0.225, -0.092, -2.920), 9, 5), "red", "matte", lift=0.10)
    p.add(tube([(sin(a) * 0.150, -0.100 - 0.006 * cos(a), -2.880 - cos(a) * 0.140) for a in (-1.1 + 2.2 * k / 8 for k in range(9))], [0.007, 0.014, 0.016, 0.018, 0.018, 0.018, 0.016, 0.014, 0.007], 6), "wood_dark", "matte", lift=0.0)
    p.add(turned([(0.030, 0.0), (0.044, 0.016), (0.030, 0.034), (0, 0.040)], 10, (0, 0, -3.400)), "gold_dark", "gilt", lift=0.0)
    return finish([p], (1.031, 3.466, 0.400), floor=False, reach=0.14)


# --- Dişli dolu tezgâh ---

def clockwork_box():
    """Saatçinin makinesi: Saat Kulesi'nin köşe süsü ve saklanma siperi. Üstünde çıngırak, kol ve gösterge vardır."""
    p = Wood("clockwork_box", smooth=36)
    line = lambda w, d, r=0.030: round_rect(w, d, r, 2)
    p.add(stacked([(line(1.460, 0.760), 0.030), (line(1.500, 0.800), 0.042), (line(1.500, 0.800), 0.092), (line(1.440, 0.740), 0.120)]), "iron", "gilt", lift=0.04)
    for sx in (1, -1):
        for sy in (1, -1):
            p.add(turned([(0.050, 0.0), (0.068, 0.012), (0.060, 0.036)], 9, (sx * 0.660, sy * 0.310, 0)), "gold_dark", "gilt", lift=0.0)
            p.add(turned([(0.062, 0.112), (0.066, 0.160), (0.046, 0.185), (0.040, 0.240), (0.052, 0.560), (0.044, 0.900), (0.038, 1.180), (0.050, 1.215), (0.064, 1.250), (0.064, 1.300)], 10, (sx * 0.660, sy * 0.310, 0)), "wood", "matte", lift=0.04)
            for z in (0.196, 1.196):
                p.add(turned([(0.040, z - 0.020), (0.056, z - 0.012), (0.056, z + 0.012), (0.040, z + 0.020)], 10, (sx * 0.660, sy * 0.310, 0)), "gold", "gilt", lift=0.02)
    rivets(p, [(-0.640 + 0.256 * k, -0.4000, 0.067) for k in range(6)], 0.013)
    p.add(stacked([(line(1.500, 0.800), 1.292), (line(1.520, 0.820), 1.312), (line(1.550, 0.850, 0.050), 1.345), (line(1.550, 0.850, 0.050), 1.400), (line(1.510, 0.810, 0.040), 1.422)]), "wood_dark", "matte", lift=0.12)
    for sx in (1, -1):
        for sy in (1, -1):  # pirinç köşe başlıkları
            p.add(box((0.110, 0.110, 0.066), (sx * 0.7240, sy * 0.3740, 1.373), 0.018), "gold_dark", "gilt", lift=0.06)
    for k in range(6):  # arka duvar
        p.add(box((0.206, 0.034, 1.180), (-0.525 + 0.210 * k, 0.335, 0.705), 0.006), "wood", "matte", lift=(-0.08, 0.0, -0.04, 0.04, -0.06, 0.02)[k])
    for z in (0.260, 1.150):
        p.add(box((1.250, 0.030, 0.080), (0, 0.362, z), 0.008), "wood_dark", "matte", lift=0.04)
    moon = [(cos(a) * 0.110, sin(a) * 0.110) for a in (0.55 + (2 * pi - 1.1) * k / 14 for k in range(15))] + [(0.040 + cos(a) * 0.080, sin(a) * 0.080) for a in (5.6 - (5.6 - 0.70) * k / 8 for k in range(1, 8))]
    p.add(placed(slab(moon, 0.010), (-0.270, 0.3150, 0.300)), "gold", "gilt", lift=0.0)
    for x, z, r in ((-0.060, 0.340, 0.040), (0.060, 0.240, 0.026), (-0.480, 1.180, 0.030)):
        star = [(x + sin(pi * k / 5) * r * (1 if k % 2 == 0 else 0.45), z + cos(pi * k / 5) * r * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
        p.add(slab(star, 0.010, (0, 0.3150, 0)), "gold", "gilt", lift=0.0)
    # Üstü: çıngırak ve tokmağı, sürgülü kol, basınç göstergesi
    p.add(turned([(0.030, 1.420), (0.034, 1.440), (0.016, 1.450), (0.016, 1.520)], 9, (0.450, 0.020, 0)), "iron", "gilt", lift=0.04)
    p.add(turned([(0.150, 1.505), (0.158, 1.512), (0.140, 1.540), (0.120, 1.600), (0.080, 1.644), (0.030, 1.660), (0.026, 1.680), (0.032, 1.690), (0, 1.700)], 18, (0.450, 0.020, 0)), "gold", "gilt", lift=0.04)
    p.add(tube([(0.230, 0.020, 1.420), (0.230, 0.020, 1.500), (0.275, 0.020, 1.535)], 0.0100, 6), "iron", "gilt", lift=0.06)
    p.add(orb(0.028, (0.288, 0.020, 1.545), 9, 6), "red", "glaze", lift=0.0)
    p.add(box((0.260, 0.110, 0.022), (-0.500, 0, 1.431), 0.008), "gold_dark", "gilt", lift=0.04)
    p.add(box((0.200, 0.018, 0.006), (-0.500, 0, 1.4430), 0), "black", "matte", lift=0.0)
    p.add(tube([(-0.520, 0, 1.430), (-0.465, 0, 1.590)], 0.0130, 7), "steel", "gilt", lift=0.06)
    p.add(orb(0.040, (-0.455, 0, 1.620), 10, 7), "red", "glaze", lift=0.04)
    p.add(turned([(0.060, -0.030), (0.098, -0.026), (0.104, 0.0), (0.098, 0.026), (0.084, 0.030)], 18, (0, 0.010, 1.560), FACE), "gold", "gilt", lift=0.02)
    p.add(turned([(0.030, 1.420), (0.036, 1.432), (0.018, 1.444), (0.018, 1.470)], 9, (0, 0.010, 0)), "gold_dark", "gilt", lift=0.0)
    p.add(turned([(0.086, 0.034), (0, 0.034)], 18, (0, 0.010, 1.560), FACE), "cream", "matte", lift=0.10)
    p.add(tube([(0, -0.0280, 1.545), (0.040, -0.0280, 1.605)], [0.0070, 0.0025], 4), "red", "matte", lift=0.0)
    for k in range(5):
        a = -1.1 + 0.55 * k
        p.add(box((0.007, 0.006, 0.018), (sin(a) * 0.064, -0.0250, 1.560 + cos(a) * 0.064), 0, (0, a, 0)), "black", "matte", lift=0.0)
    # Yandaki kurma anahtarı
    p.add(tube([(0.640, -0.020, 0.700), (0.735, -0.020, 0.700)], 0.0180, 8), "gold_dark", "gilt", lift=0.04)
    p.add(placed(joined([ring(0.056, 0.016, (s * 0.068, 0, 0), 12, FACE, 6) for s in (1, -1)]), (0.752, -0.020, 0.700), (0, 0, HALF)), "gold", "gilt", lift=0.04)
    p.add(box((0.020, 0.060, 0.620), (0.665, -0.020, 0.700), 0.006), "iron", "gilt", lift=0.0)
    p.add(tube([(-0.640, -0.290, 0.250), (-0.640, 0.300, 1.160)], 0.0090, 5), "iron", "gilt", lift=0.06)
    p.add(tube([(-0.652, 0.300, 0.250), (-0.652, -0.290, 1.160)], 0.0090, 5), "iron", "gilt", lift=0.06)
    # Dişlilerin milleri arka duvara gider
    cogs = ((-0.280, 0.820, 16, 0.320, "gold", "gold_dark"), (0.253, 0.620, 10, 0.200, "copper", "gold_dark"), (0.330, 1.047, 11, 0.220, "steel", "iron"))
    parts = [p]
    for i, (x, z, teeth, r, color, dark) in enumerate(cogs, 1):
        p.add(tube([(x, 0.325, z), (x, -0.080, z)], 0.0200, 7), "iron", "gilt", lift=0.0)
        q = Piece(f"cog_{i}", (x, -0.120 - 0.004 * (i == 2), z), smooth=30)  # ortadaki 4 mm önde: dişleri ötekilerin üstüne biner
        made = Piece("yalın", smooth=30)
        wheel(made, teeth, r, 0.045, 0.100, color, 5, dark)
        q.verts, q.faces, q.uvs, q.tones, q.kinds, q.mats, q.weights, q.normals = made.verts, made.faces, made.uvs, made.tones, made.kinds, made.mats, made.weights, made.normals
        parts.append(q)
    return finish(parts, reach=0.16)


CATALOG = {"decor": {
    "clock_face_large": clock_face_large, "pendulum_great": pendulum_great, "clockwork_box": clockwork_box,
    "gear_large": lambda: gear("gear_large", 24, 1.0, 0.12, 0.18, "gold_dark", 6),
    "gear_medium": lambda: gear("gear_medium", 15, 0.60, 0.12, 0.18, "steel", 5),
    "gear_small": lambda: gear("gear_small", 9, 0.34, 0.12, 0.18, "copper", 4),
}}
