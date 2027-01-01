"""Her şatonun kendi şöminesi: ateş kedinin, köpekbalığının, ejderhanın ağzında; kazların, buz kulübesinin, bakır kazanın içinde yanar.
visuals/pieces/piece_looks.gd planın şöminesinin (furnishings.fireplace) gövdesi yerine takar; alevleri (`fire`) onunki kalır.

Ölçüler onunkidir: ağzı 1,20 m geniş, rafı 1,67 m'de düz ve boştur, bacası 4 m'ye daralır; çarpışma da onunkidir. Önü -Y'dedir.
"""
import random
from math import atan2, cos, pi, sin, tau

from clockworks import circle, plate
from furnishings import _block
from gilding import HALF, Piece, Vector, band, box, curve, cylinder, finish, joined, leaf, melted, orb, placed, ring, slab, spiral, tube, turned, wire
from hide_crowns import _mirrored, _plait, _smooth, _toes
from railings import tone
from stoves import GILT, GLAZE, MATTE, _plume
from talking_doors import Skin
from wall_shelves import UNDER, _sleeper

LEG = -0.303        # ayakların önü
LINTEL = -0.310     # ağzın üstündeki taşın önü
MANTEL = 1.670
LOW, HIGH = 1.670, 3.930


def _deep(z):
    """Bacanın önü, z yüksekliğinde."""
    return -(0.590 - 0.165 * (z - LOW) / (HIGH - LOW)) / 2


def _wide(z):
    return (1.460 - 0.420 * (z - LOW) / (HIGH - LOW)) / 2


def _build(name, paint, base, beam, stack=None, seam=("stone", -0.50), iron="iron", legs=True, rows=8, smooth=40):
    """Ağzının üstü boş şömine: isli ocak, ayaklar, raf, baca, kütükler. paint(k, j): k. sıranın j. taşının (renk, tür, ton)u."""
    p, dice = Piece(name, smooth=smooth), random.Random(len(name) * 5 + 1)
    stack = stack or paint
    block = lambda at, size, look: p.add(box((size[0] - 0.006, size[1] + dice.uniform(-0.008, 0.008), size[2] - 0.006), at, 0.020, tuple(dice.uniform(-0.006, 0.006) for _ in range(3))), look[0], look[1], lift=look[2] + dice.uniform(-0.05, 0.05))
    p.add(box((1.300, 0.060, 1.510), (0, 0.262, 0.775), 0), "black", MATTE, lift=-0.10)
    for k in range(4):
        p.add(box((0.288, 0.560, 0.052), (-0.4365 + 0.291 * k, 0.010, 0.030), 0.008), "stone", MATTE, lift=-0.22 + 0.05 * (k % 2))
    for s in (1, -1):
        x = s * 0.800
        p.add(box((0.380, 0.540, 1.460), (x, 0.010, 0.820), 0), seam[0], MATTE, lift=seam[1])
        if legs:
            for k in range(4):
                z = 0.245 + 0.262 * k
                if k % 2:
                    block((x, 0, z), (0.408, 0.606, 0.262), paint(k, 0))
                else:
                    block((x - 0.102, 0, z), (0.204, 0.606, 0.262), paint(k, 1))
                    block((x + 0.102, 0, z), (0.204, 0.606, 0.262), paint(k, 2))
        p.add(box((0.470, 0.650, 0.106), (x, 0, 0.059), 0.018), *base, lift=-0.06)
    # Raf
    p.add(box((2.200, 0.690, 0.034), (0, 0, 1.584), 0.012), beam[0], beam[1], lift=beam[2] - 0.10)
    p.add(box((2.350, 0.780, 0.070), (0, 0, 1.635), 0.018), beam[0], beam[1], lift=beam[2])
    # Baca
    for k in range(rows):
        z0, z1 = LOW + (HIGH - LOW) * k / rows, LOW + (HIGH - LOW) * (k + 1) / rows
        z = (z0 + z1) / 2
        w, d = _wide(z) * 2, -_deep(z) * 2
        p.add(box((w - 0.030, d - 0.030, z1 - z0 + 0.002), (0, 0, z), 0), seam[0], MATTE, lift=seam[1])
        cuts = [0.0, 0.36, 0.70, 1.0] if k % 2 else [0.0, 0.20, 0.52, 0.82, 1.0]
        for j, (a, b) in enumerate(zip(cuts, cuts[1:])):
            block((-w / 2 + w * (a + b) / 2, 0, z), (w * (b - a), d, z1 - z0), stack(k, j))
    p.add(box((_wide(HIGH) * 2 + 0.090, -_deep(HIGH) * 2 + 0.080, 0.065), (0, 0, 3.9625), 0.018), *base, lift=-0.06)
    _logs(p, dice, iron)
    return p


def _logs(p, dice, iron):
    for s in (1, -1):
        p.add(tube([(s * 0.330, -0.235, 0.060), (s * 0.330, -0.235, 0.340)], 0.0155, 8), iron, GILT, lift=0.10)
        p.add(orb(0.034, (s * 0.330, -0.235, 0.366), 12, 8), iron, GILT, lift=0.14)
        p.add(tube([(s * 0.400, -0.250, 0.066), (s * 0.365, -0.240, 0.110), (s * 0.330, -0.235, 0.125), (s * 0.295, -0.240, 0.110), (s * 0.260, -0.250, 0.066)], 0.0125, 7), iron, GILT, lift=0.10)
        p.add(tube([(s * 0.330, -0.235, 0.125), (s * 0.330, 0.180, 0.125)], 0.0125, 7), iron, GILT, lift=0.04)
    for x, y, z, a, r, long in ((0.0, -0.120, 0.190, 0.05, 0.062, 0.780), (0.02, 0.060, 0.192, -0.06, 0.066, 0.760), (-0.02, -0.030, 0.300, 0.22, 0.060, 0.660)):
        bark = turned([(r * 0.86, 0), (r, 0.012), (r * 0.96, long * 0.5), (r, long - 0.012), (r * 0.86, long)], 12, wave=lambda b, rr, h, k: (rr * (1 + 0.05 * sin(5 * b + 2 * k)), h))
        spot = (x - cos(a) * long / 2, y - sin(a) * long / 2, z)
        p.add(placed(bark, spot, (0, HALF, a)), "wood_dark", MATTE, lift=-0.04)
        for h in (-0.0015, long + 0.0015):
            for rr, t in ((0.80, 0.62), (0.46, 0.44)):
                p.add(placed(turned([(r * rr, 0), (0, 0)], 12), Vector(spot) + Vector((cos(a), sin(a), 0)) * (h + (0.0008 if h > 0 else -0.0008) * (1 - rr) * 4), (0, HALF, a)), "wood_light", MATTE, tones=tone(t, 0.0))
    embers = [orb((dice.uniform(0.018, 0.034),) * 2 + (0.016,), (dice.uniform(-0.34, 0.34), dice.uniform(-0.17, 0.15), 0.064 + 0.010 * dice.random()), 7, 4) for _ in range(24)]
    p.add(joined(embers[::2]), "flame", "flame", tones=lambda v, t, way: 0.10 + 0.9 * max(v.z - 0.060, 0) * 8)
    p.add(joined(embers[1::2]), "black", MATTE, lift=0.04)


def _brow(p, low, color, kind=MATTE, lift=0.0, deep=0.540, edge=0.014, half=1.004, rim=None, thick=0.022):
    """Ağzın üstündeki tek parça alın. low: ağzın üst kenarı, soldan sağa (x, z); uçları ayakların üstüne oturur."""
    outline = [(-half, 1.566), (-half, 1.166), (low[0][0], 1.166)] + list(low) + [(low[-1][0], 1.166), (half, 1.166), (half, 1.566)]
    p.add(plate(outline[::-1], deep, edge, (0, LINTEL + deep, 0), centre=(0, 1.44)), color, kind, lift=lift)
    if rim:
        p.add(tube([(x, LINTEL - 0.002, z) for x, z in low], thick, 8), *rim, lift=-0.06)


def _arch(half, foot, top, n=16, power=2.0):
    """Ağzın üst kenarı: uçları `foot`ta, ortası `top`ta."""
    return [(-half + 2 * half * k / n, foot + (top - foot) * (1 - abs(2 * k / n - 1) ** power)) for k in range(n + 1)]


def _fang(p, x, z, r, high, y=LINTEL - 0.006, up=False, lean=0.0, color="white"):
    p.add(placed(turned([(r, 0.0), (r * 0.86, high * 0.34), (r * 0.50, high * 0.70), (0.0, high)], 11, squash=(1, 0.72)), (x, y, z), (0 if up else pi, lean, 0)), color, GLAZE, lift=0.04)


def _eye(p, c, r, iris, pupil, lid, squint=0.0, kind="flame", shut=0.42, lid_kind=MATTE, lift=-0.14):
    """Alna oturan yarı kapalı göz. squint: kapağın eğimi, pupil: gözbebeğinin yarıçapları."""
    c = Vector(c)
    p.add(orb((r, r * 0.44, r), c, 20, 13), iris, kind, tones=tone(0.50, 0.06))
    p.add(orb((pupil[0], 0.010, pupil[1]), c + Vector((pupil[2], -r * 0.415, -r * 0.16)), 11, 8), "black", GLAZE, tones=tone(0.08, 0.0))
    p.add(orb((r * 0.13, 0.006, r * 0.13), c + Vector((pupil[2] - r * 0.22, -r * 0.45, r * 0.14)), 8, 5), "white", GLAZE, tones=tone(0.9, 0.0))
    half = [(cos(pi * k / 16) * r * 1.10, max(sin(pi * k / 16) * r * 1.10, 0.0)) for k in range(17)]
    p.add(placed(slab(half, r * 1.02), c + Vector((0, 0, r * (1 - 2 * shut))), (0, squint, 0)), lid, lid_kind, lift=lift)


def _horn(p, s, foot, path, r, color="gold", kind=GILT):
    way = [(s * (foot[0] + x), foot[1] + y, foot[2] + z) for x, y, z in path]
    p.add(wire(way, [r * (1 - 0.94 * k / (len(way) - 1)) for k in range(len(way))], 12, 4), color, kind, lift=0.0)


def _wings(p, high, web, bone, lift=0.0):
    """Bacanın iki yanına açılan yarasa kanadı: kökü bacada, ucu dışarıda."""
    for s in (1, -1):
        hand = (0.66, high + 0.52)
        tips = [(1.16, high + 0.44), (1.13, high + 0.02), (0.90, high - 0.22)]
        edge = [(0.50, high + 0.06), hand] + _smooth([hand, (0.92, high + 0.56), tips[0]], 3, False)[1:] + _smooth([tips[0], (1.05, high + 0.20), tips[1]], 3, False)[1:] + _smooth([tips[1], (0.95, high - 0.02), tips[2]], 3, False)[1:] + _smooth([tips[2], (0.74, high - 0.10), (0.50, high - 0.30)], 3, False)[1:]
        edge = [(s * x, z) for x, z in edge]
        p.add(plate(edge if s < 0 else edge[::-1], 0.034, 0.008, (0, -0.110, 0), centre=(s * 0.80, high + 0.16)), web, MATTE, lift=lift)
        for tip in tips:
            p.add(wire([(s * hand[0], -0.132, hand[1]), (s * (hand[0] + tip[0]) / 2, -0.142, (hand[1] + tip[1]) / 2 + 0.030), (s * tip[0], -0.130, tip[1])], [0.030, 0.024, 0.010], 8, 3), bone, MATTE, lift=0.0)
        p.add(wire([(s * 0.50, -0.132, high - 0.02), (s * 0.56, -0.146, high + 0.26), (s * hand[0], -0.132, hand[1])], [0.040, 0.036, 0.030], 9, 3), bone, MATTE, lift=-0.04)
        p.add(placed(turned([(0.026, 0.0), (0.018, 0.050), (0, 0.110)], 8), (s * (hand[0] - 0.008), -0.132, hand[1] + 0.012), (0, -s * 0.24, 0)), "gold", GILT, lift=0.1)


def _shield(p, z, color, kind=GLAZE, rim=("gold", GILT), r=0.250):
    """Bacanın önündeki yuvarlak levha; önünün y'sini döndürür."""
    y = _deep(z + r) - 0.030
    p.add(placed(turned([(r, -0.050), (r, 0.010), (r * 0.94, 0.022), (0, 0.022)], 30), (0, y, z), (HALF, 0, 0)), color, kind, lift=0.0)
    p.add(ring(r, 0.024, (0, y - 0.014, z), 32, (HALF, 0, 0), 8), *rim, lift=0.04)
    return y - 0.022


def _done(p):
    for v in p.verts:
        v.z = max(v.z, 0.0)
        v.y = min(v.y, 0.395)
    a, b = ([pick(v[k] for v in p.verts) for k in range(3)] for pick in (min, max))
    assert -1.230 <= a[0] and b[0] <= 1.230 and -0.560 <= a[1] and abs(b[2] - 3.995) < 0.004, (p.name, [round(x, 3) for x in a + b])
    return finish([p], reach=0.18)


# --- 1: Miskin Kedi Şatosu ---
def hearth_cat():
    """Kocaman tekir: ateş ağzında, kulakları rafın uçlarında, patileri yerde; bacasında balık kılçığı."""
    fur = lambda k, j: ("cream", MATTE, -0.16) if k == 0 and j < 3 else ("orange", MATTE, (-0.16, -0.06, -0.22)[(k + j) % 3])
    stack = lambda k, j: ("wood_dark", MATTE, 0.10) if k % 3 == 2 else ("orange", MATTE, (-0.16, -0.06, -0.22)[(k + j) % 3])
    p = _build("hearth_cat", fur, ("wood_dark", MATTE), ("wood_dark", MATTE, 0.06), stack, ("wood_dark", -0.30), "gold_dark")
    lip = _mirrored(_smooth([(0.0, 1.120), (0.110, 1.160), (0.280, 1.206), (0.460, 1.180), (0.560, 1.100), (0.610, 0.980)], 3, False))
    lip = sorted(set(lip), key=lambda q: q[0])
    _brow(p, lip, "orange", lift=-0.10, rim=("wood_dark", MATTE))
    for s in (1, -1):
        p.add(melted([orb((0.190, 0.070, 0.096), (s * 0.142, LINTEL - 0.010, 1.262), 18, 11)], 0.014, 420), "cream", MATTE, lift=0.02)
        for k, drop in enumerate((0.060, 0.0, -0.060)):
            p.add(wire([(s * 0.290, LINTEL - 0.050, 1.270 + drop * 0.5), (s * 0.560, LINTEL - 0.096, 1.285 + drop), (s * 0.860, LINTEL - 0.070, 1.262 + drop * 1.9)], [0.013, 0.011, 0.004], 7, 3), "white", MATTE, lift=0.10)
            p.add(orb((0.012, 0.006, 0.012), (s * (0.150 + 0.045 * (k % 2)), LINTEL - 0.077, 1.262 + drop * 0.55), 8, 5), "wood_dark", MATTE, lift=-0.1)
        _eye(p, (s * 0.520, LINTEL + 0.006, 1.430), 0.104, "yellow", (0.018, 0.064, -s * 0.014), "orange", s * 0.16, GLAZE)
        _paw(p, s, "cream", 1.9)
        # Kulak: rafın ön ucunda
        for size, y, color, lift in ((1.0, -0.352, "orange", -0.04), (0.58, -0.402, "pink", 0.02)):
            ear = [(s * (1.045 + (x - 0.02) * size), 1.672 + z * size) for x, z in _smooth([(-0.125, 0.0), (-0.030, 0.190), (0.036, 0.262), (0.082, 0.160), (0.120, 0.0)], 3, False)]
            p.add(plate(ear if s < 0 else ear[::-1], 0.056 if size == 1.0 else 0.012, 0.014 if size == 1.0 else 0.004, (0, y, 0), centre=(s * 1.045, 1.75)), color, MATTE, lift=lift)
    p.add(melted([orb((0.066, 0.040, 0.036), (0, LINTEL - 0.072, 1.338), 14, 9), orb((0.030, 0.030, 0.034), (0, LINTEL - 0.070, 1.308), 10, 7)], 0.011, 240), "pink", GLAZE, lift=0.0)
    for x, high in ((-0.120, 0.130), (0.0, 0.170), (0.120, 0.130)):
        p.add(placed(leaf(high, 0.056, 0.012, ribs=4), (x, LINTEL - 0.004, 1.560), (0, pi, 0)), "wood_dark", MATTE, lift=0.10)
    y = _shield(p, 2.420, "blue", GLAZE)
    p.add(tube([(-0.130, y - 0.010, 2.420), (0.120, y - 0.010, 2.420)], 0.011, 7), "white", MATTE, lift=0.10)
    for k in range(4):
        x, h = -0.060 + 0.044 * k, 0.084 - 0.014 * k
        p.add(wire([(x + 0.026, y - 0.008, 2.420 + h), (x, y - 0.012, 2.420), (x + 0.026, y - 0.008, 2.420 - h)], [0.005, 0.010, 0.005], 6, 3), "white", MATTE, lift=0.10)
    head = [(-0.110, 0.0), (-0.130, 0.058), (-0.190, 0.040), (-0.212, 0.0), (-0.190, -0.040), (-0.130, -0.058)]
    p.add(plate([(x, 2.420 + z) for x, z in head], 0.022, 0.006, (0, y - 0.008, 0), centre=(-0.16, 2.42)), "white", MATTE, lift=0.06)
    p.add(orb((0.012, 0.006, 0.012), (-0.172, y - 0.020, 2.432), 8, 5), "black", MATTE, tones=tone(0.14, 0.0))
    for s in (1, -1):
        p.add(placed(leaf(0.100, 0.046, 0.016, ribs=3), (0.110, y - 0.008, 2.420), (0, HALF - s * 0.66, 0)), "white", MATTE, lift=0.06)
    return _done(p)


def _paw(p, s, color, size, claw=None, lift=0.0):
    """Ayağın dibinden öne uzanan iri pati."""
    _toes(p, s, lambda x, y, z: (s * 0.800 + s * x, -0.250 + y, z * 1.9), color, claw, size=size, spread=0.070, lift=lift)
    p.add(orb((0.150, 0.110, 0.090), (s * 0.800, -0.250, 0.080), 14, 8), color, MATTE, lift=lift)


# --- 2: Kaz Malikânesi ---
def hearth_goose():
    """İki beyaz kaz ateşin başında bekler, boyunları ayaklara dayanır; bacasında başaktan çelenk."""
    stone = lambda k, j: ("white", MATTE, (-0.20, -0.10, -0.28)[(k * 2 + j) % 3])
    stack = lambda k, j: ("blue", MATTE, -0.06) if (k + j) % 4 == 3 else ("white", MATTE, (-0.20, -0.10, -0.28)[(k * 2 + j) % 3])
    p = _build("hearth_goose", stone, ("blue", MATTE), ("wood_light", MATTE, -0.04), stack, ("blue_dark", -0.10))
    _brow(p, _arch(0.610, 0.960, 1.300), "white", lift=-0.18, rim=("blue", GLAZE))
    for k in range(-3, 4):   # alnında papatyalar
        x, z = k * 0.255, 1.440 + 0.030 * (k % 2)
        for j in range(8):
            p.add(placed(placed(orb((0.016, 0.008, 0.034), (0, 0, 0.040), 7, 4), (0, 0, 0), (0, tau * j / 8, 0)), (x, LINTEL - 0.006, z)), "yellow" if k % 2 else "white", MATTE, lift=0.04)
        p.add(orb((0.024, 0.016, 0.024), (x, LINTEL - 0.008, z), 10, 6), "orange" if k % 2 else "yellow", MATTE, lift=0.0)
    for s in (1, -1):
        body = melted([orb((0.190, 0.120, 0.210), (s * 0.810, -0.290, 0.360), 18, 12), orb((0.110, 0.100, 0.130), (s * 0.770, -0.330, 0.480), 14, 10), orb((0.090, 0.090, 0.090), (s * 0.960, -0.270, 0.300), 12, 8),
                       wire([(s * 0.770, -0.330, 0.480), (s * 0.740, -0.350, 0.700), (s * 0.800, -0.345, 0.900), (s * 0.810, -0.350, 1.080), (s * 0.740, -0.372, 1.190)], [0.110, 0.072, 0.056, 0.056, 0.070], 12, 4),
                       orb((0.098, 0.078, 0.086), (s * 0.724, -0.374, 1.196), 14, 10)], 0.0185, 1400)
        p.add(body, "white", MATTE, lift=0.02)
        p.add(wire([(s * 0.660, -0.384, 1.190), (s * 0.600, -0.392, 1.176), (s * 0.530, -0.394, 1.168)], [0.046, 0.036, 0.014], 11, 3, squash=0.70), "orange", GLAZE, lift=0.02)
        p.add(orb((0.015, 0.010, 0.019), (s * 0.700, -0.446, 1.222), 9, 6), "black", GLAZE, tones=tone(0.10, 0.0))
        p.add(orb((0.005, 0.004, 0.006), (s * 0.700 - 0.005, -0.455, 1.229), 6, 4), "white", GLAZE, tones=tone(0.9, 0.0))
        for k in range(5):   # kanadı dışa bakar
            t = k / 4
            p.add(placed(placed(_plume(0.250 - 0.080 * t, 0.090), (0, 0, 0), (0, s * (1.30 + 0.80 * t), 0)), (s * 0.790, -0.402 - 0.004 * (4 - k), 0.400), (0.0, 0, s * 0.30)), "white", MATTE, lift=-0.10 + 0.08 * (k % 2))
        p.add(band([(0.060, -0.022), (0.074, -0.018), (0.078, 0.0), (0.074, 0.018), (0.060, 0.022)], 18, (s * 0.806, -0.346, 0.960), (0.02, s * 0.06, 0)), "blue", MATTE, lift=0.04)
        for e in (1, -1):
            p.add(placed(orb((0.056, 0.022, 0.034), (e * 0.054, 0, 0), 11, 7), (s * 0.806, -0.426, 0.960), (0, -e * 0.30, 0)), "blue", MATTE, lift=0.06)
            p.add(wire([(s * 0.800 + e * 0.050, -0.360, 0.140), (s * 0.800 + e * 0.056, -0.380, 0.040)], [0.026, 0.022], 8, 1), "orange", MATTE, lift=0.0)
            for j in (-1, 0, 1):
                p.add(wire([(s * 0.800 + e * 0.056, -0.380, 0.030), (s * 0.800 + e * 0.056 + j * 0.044, -0.450 - 0.014 * (j == 0), 0.014)], [0.020, 0.012], 7, 1), "orange", MATTE, lift=0.0)
        p.add(orb((0.020, 0.018, 0.020), (s * 0.806, -0.432, 0.960), 9, 6), "blue", MATTE, lift=0.14)
    y = _shield(p, 2.420, "blue", GLAZE, ("gold", GILT), 0.230)
    for k in range(18):   # başaktan çelenk
        a = tau * k / 18
        p.add(placed(orb((0.022, 0.017, 0.044), (0, 0, 0), 8, 6), (sin(a) * (0.150 + 0.020 * (k % 2)), y - 0.012, 2.420 + cos(a) * (0.150 + 0.020 * (k % 2))), (0, a + HALF + (0.34 if k % 2 else -0.34), 0)), "yellow", MATTE, lift=0.06 * (k % 2))
    for j in (-1, 0, 1):   # ortasında kaz ayağı
        p.add(wire([(0, y - 0.006, 2.470), (j * 0.052, y - 0.008, 2.366 - 0.012 * (j == 0))], [0.014, 0.011], 7, 1), "orange", MATTE, lift=0.04)
    return _done(p)


# --- 4: Yarasa Köşkü ---
def hearth_bat():
    """Sivri kemerli yarasa: gözleri mahmur, iki uzun dişi ateşin üstünde; kanatları bacanın iki yanında."""
    stone = lambda k, j: ("purple", MATTE, (-0.34, -0.26, -0.40)[(k * 2 + j) % 3])
    p = _build("hearth_bat", stone, ("black", MATTE), ("black", MATTE, 0.14), None, ("black", -0.10), "gold_dark")
    arch = _mirrored(_smooth([(0.0, 1.330), (0.090, 1.246), (0.270, 1.180), (0.460, 1.120), (0.560, 1.010), (0.610, 0.840)], 3, False))
    arch = sorted(set(arch), key=lambda q: q[0])
    _brow(p, arch, "purple", lift=-0.22, rim=("black", GLAZE), thick=0.026)
    for s in (1, -1):
        _eye(p, (s * 0.400, LINTEL + 0.004, 1.400), 0.108, "yellow", (0.022, 0.056, -s * 0.016), "purple", -s * 0.22, GLAZE, lift=-0.06)
        _fang(p, s * 0.200, 1.206, 0.040, 0.190)
        for x, high in ((0.330, 0.080), (0.440, 0.064)):
            _fang(p, s * x, 1.158 if x < 0.4 else 1.120, 0.026, high)
        p.add(orb((0.070, 0.010, 0.040), (s * 0.620, LINTEL - 0.002, 1.300), 14, 6), "pink", MATTE, tones=tone(0.36, 0.05))
        for size, y, color, lift in ((1.0, -0.352, "purple", -0.10), (0.56, -0.402, "pink", -0.10)):
            ear = [(s * (1.040 + (x - 0.02) * size), 1.672 + z * size) for x, z in _smooth([(-0.120, 0.0), (-0.040, 0.220), (0.030, 0.330), (0.090, 0.190), (0.120, 0.0)], 3, False)]
            p.add(plate(ear if s < 0 else ear[::-1], 0.056 if size == 1.0 else 0.012, 0.014 if size == 1.0 else 0.004, (0, y, 0), centre=(s * 1.040, 1.76)), color, MATTE, lift=lift)
        n = len(p.verts)
        _sleeper(p, s * 0.930, -0.352, 1.5, s > 0)
        for v in p.verts[n:]:
            v.z += 1.572 - UNDER
        _paw(p, s, "purple", 1.7, ("gold", GILT), -0.14)
    p.add(melted([orb((0.056, 0.036, 0.036), (0, LINTEL - 0.014, 1.386), 12, 8)] + [orb((0.034, 0.034, 0.042), (s * 0.036, LINTEL - 0.012, 1.412), 10, 7) for s in (1, -1)], 0.011, 280), "pink", GLAZE, lift=-0.12)
    _wings(p, 2.300, "black", "purple", 0.08)
    y = _shield(p, 2.480, "blue_dark", GLAZE, ("gold", GILT), 0.220)
    a0 = [(cos(0.9 + (tau - 1.8) * k / 14) * 0.150 + 0.030, sin(0.9 + (tau - 1.8) * k / 14) * 0.150) for k in range(15)]
    a1 = [(cos(1.28 + (tau - 2.56) * k / 12) * 0.116 + 0.086, sin(1.28 + (tau - 2.56) * k / 12) * 0.128) for k in range(13)][::-1]
    p.add(slab([(x, 2.480 + z) for x, z in a0 + a1], 0.020, (0, y - 0.006, 0)), "yellow", "flame", tones=tone(0.52, 0.0))   # hilal
    return _done(p)


# --- 6: Korsan Köşkü ---
def hearth_helm():
    """Köpekbalığı: ateş iki sıra dişin arasında; rafı gemi kalası, bacasında dümen."""
    skin = lambda k, j: ("blue", MATTE, (-0.34, -0.26, -0.40)[(k * 2 + j) % 3])
    stack = lambda k, j: ("stone", MATTE, (-0.30, -0.20, -0.36)[(k * 2 + j) % 3])
    p = _build("hearth_helm", skin, ("blue_dark", MATTE), ("wood", MATTE, 0.0), stack, ("blue_dark", -0.10))
    _brow(p, _arch(0.610, 0.900, 1.270, power=2.4), "blue", lift=-0.26, rim=("pink", GLAZE), thick=0.030)
    low = _arch(0.560, 0.960, 1.262, power=2.4)
    for k in range(1, len(low) - 1):
        x, z = low[k]
        _fang(p, x, z + 0.004, 0.038, 0.110 if k % 2 else 0.084, LINTEL - 0.010, lean=0.34 * x)
    for s in (1, -1):
        _eye(p, (s * 0.560, LINTEL + 0.004, 1.420), 0.092, "white", (0.040, 0.046, -s * 0.020), "blue", s * 0.34, GLAZE, 0.44, lift=-0.36)
        p.add(orb((0.018, 0.010, 0.012), (s * 0.110, LINTEL - 0.006, 1.440), 9, 6), "black", MATTE, tones=tone(0.14, 0.0))
        for k in range(4):   # alt çenenin dişleri: ayakların iç kenarında
            _tooth(p, s, 0.260 + 0.165 * k)
        for k in range(3):   # solungaç
            x = 0.760 + 0.072 * k
            p.add(wire([(s * (x + 0.020), LEG - 0.006, 1.020), (s * (x - 0.020), LEG - 0.010, 0.880), (s * (x + 0.020), LEG - 0.006, 0.740)], [0.007, 0.016, 0.007], 7, 4), "blue_dark", MATTE, lift=0.0)
        fin = _smooth([(0.960, 0.720), (1.080, 0.620), (1.200, 0.420), (1.190, 0.360), (1.060, 0.400), (0.960, 0.440)], 3)
        fin = [(s * x, z) for x, z in fin]
        p.add(plate(fin if s < 0 else fin[::-1], 0.070, 0.022, (0, -0.120, 0), centre=(s * 1.06, 0.52)), "blue", MATTE, lift=-0.20)
        p.add(box((0.060, 0.796, 0.082), (s * 1.060, 0, 1.6335), 0.010), "copper", GILT, lift=0.0)
    _plait(p, [(-1.140 + 0.190 * k, -0.400, 1.600 - 0.050 * abs(sin(pi * k / 4))) for k in range(13)], 0.024, "cream", lift=-0.04, turns=15)
    for x in (-1.140, -0.380, 0.380, 1.140):
        p.add(orb((0.030, 0.026, 0.030), (x, -0.400, 1.600), 10, 7), "cream", MATTE, lift=-0.10)
    # Dümen
    y = _deep(2.750) - 0.040
    p.add(ring(0.230, 0.028, (0, y, 2.440), 32, (HALF, 0, 0), 9), "wood_light", MATTE, lift=-0.04)
    p.add(ring(0.230, 0.012, (0, y - 0.026, 2.440), 32, (HALF, 0, 0), 6), "gold", GILT, lift=0.04)
    for k in range(8):
        a = tau * k / 8
        d = Vector((sin(a), 0, cos(a)))
        c = Vector((0, y, 2.440))
        p.add(tube([c, c + d * 0.220, c + d * 0.262, c + d * 0.300, c + d * 0.346, c + d * 0.360], [0.016, 0.016, 0.015, 0.024, 0.019, 0.006], 9), "wood_light", MATTE, lift=-0.04)
    p.add(placed(turned([(0.062, -0.080), (0.062, 0.016), (0.040, 0.034), (0.020, 0.046), (0, 0.048)], 18), (0, y, 2.440), (HALF, 0, 0)), "gold", GILT, lift=0.06)
    return _done(p)


def _tooth(p, s, z):
    p.add(placed(turned([(0.036, 0.0), (0.030, 0.030), (0.016, 0.066), (0.0, 0.092)], 11, squash=(1, 0.72)), (s * 0.606, LEG + 0.020, z), (0, -s * HALF, 0)), "white", GLAZE, lift=0.04)


# --- 7: Buz Şatosu ---
def hearth_frost():
    """Buz kulübesi: ateş kalıpların arasında yanar, buzlar erimez; rafında karlar, önünde kuruyan çoraplar."""
    from stoves import RAIL, _sock
    ice = lambda k, j: ("diamond", GLAZE, (-0.24, -0.12, -0.34)[(k * 2 + j) % 3])
    p = _build("hearth_frost", ice, ("white", MATTE), ("wood_dark", MATTE, 0.10), None, ("blue_dark", 0.0), "silver")
    arch = _arch(0.610, 0.860, 1.240, 20, 2.3)
    _brow(p, arch, "white", lift=-0.14)
    n = 9
    c = (0, 0.620)
    for k in range(n):   # kulübenin kama kalıpları
        a0, a1 = 0.36 + (pi - 0.72) * k / n + 0.014, 0.36 + (pi - 0.72) * (k + 1) / n - 0.014
        q = [(c[0] + cos(a) * r, c[1] + sin(a) * r * 0.94) for a, r in ((a0, 0.660), ((a0 + a1) / 2, 0.664), (a1, 0.660), (a1, 0.880), ((a0 + a1) / 2, 0.890), (a0, 0.880))]
        p.add(plate(q[::-1], 0.110, 0.022, (0, LINTEL - 0.020, 0), centre=(sum(x for x, _ in q) / 6, sum(z for _, z in q) / 6)), "diamond", GLAZE, lift=-0.06 - 0.16 * (k % 2))
    dice = random.Random(9)
    for k in range(13):   # raftan sarkan buz saçakları
        x = -1.080 + 0.180 * k
        if abs(x) < 0.80:   # kemerin üstündekilerin gölgesi ateşin ışığında çizgi çizgi düşerdi
            continue
        high = dice.uniform(0.070, 0.170) * (0.7 if abs(x) < 0.5 else 1.0)
        p.add(placed(turned([(0.030, 0.0), (0.021, high * 0.4), (0.010, high * 0.8), (0.0, high)], 9), (x, -0.330, 1.572), (pi, 0, 0)), "diamond", GLAZE, lift=0.10)
    snow = [orb((0.120 + 0.050 * dice.random(), 0.036, 0.030 + 0.012 * dice.random()), (-1.060 + 0.212 * k, -0.380, 1.640), 12, 7) for k in range(11)]
    p.add(melted(snow, 0.0165, 900), "white", MATTE, tones=lambda v, t, way: 0.54 + 0.26 * max(way.z, 0.0))
    for v in p.verts[-1200:]:
        v.z = min(v.z, MANTEL + 0.006) if v.y < -0.33 and v.z > 1.60 else v.z
    for x, color, size, swing in ((-0.900, "red", 1.5, 0.05), (-0.660, "green", 1.35, -0.06), (0.700, "blue", 1.4, 0.06), (0.930, "red", 1.5, -0.04)):
        m = len(p.verts)
        _sock(p, x, color, "white", 1 if x < 0.5 else -1, size, swing)
        for v in p.verts[m:]:
            v.y += -0.392 - RAIL[0]
            v.z += 1.580 - RAIL[1]
    y = _shield(p, 2.420, "blue", GLAZE, ("silver", GILT), 0.250)
    for k in range(6):   # kar tanesi
        a = tau * k / 6
        put = lambda shape: placed(placed(shape, (0, 0, 0), (0, a, 0)), (0, y - 0.006, 2.420))
        p.add(put(box((0.022, 0.014, 0.200), (0, 0, 0.100), 0.004)), "white", MATTE, lift=0.10)
        for e in (1, -1):
            p.add(put(placed(box((0.017, 0.013, 0.070), (0, 0, 0.035), 0.003), (0, 0, 0.116), (0, e * 0.90, 0))), "white", MATTE, lift=0.10)
    for s in (1, -1):   # ayakların dibinde kar
        p.add(melted([orb((0.200, 0.090, 0.090), (s * 0.820, -0.330, 0.030), 14, 8), orb((0.120, 0.070, 0.060), (s * 0.960, -0.350, 0.020), 12, 7)], 0.019, 300), "white", MATTE, tones=lambda v, t, way: 0.54 + 0.26 * max(way.z, 0.0))
    return _done(p)


# --- 9: Simya Laboratuvarı ---
def hearth_flasks():
    """Bakır kazan fırını: iki basınç saati gözleri, bacasında mor iksir kaynayan cam; borular yanından dolanır."""
    metal = lambda k, j: ("copper", GILT, (-0.18, -0.08, -0.26)[(k * 2 + j) % 3])
    stack = lambda k, j: ("green", MATTE, -0.30) if (k * 3 + j) % 5 == 0 else ("stone", MATTE, (-0.34, -0.24, -0.40)[(k * 2 + j) % 3])
    p = _build("hearth_flasks", metal, ("iron", GILT), ("wood_dark", MATTE, 0.06), stack, ("black", -0.10), "copper")
    _brow(p, _arch(0.610, 0.900, 1.240, 20, 2.2), "copper", GILT, lift=-0.20, rim=("gold", GILT), thick=0.030)
    rivet = lambda x, y, z: p.add(orb((0.019, 0.012, 0.019), (x, y, z), 9, 5), "gold", GILT, lift=0.10)
    for k in range(13):
        rivet(-0.930 + 0.155 * k, LINTEL - 0.001, 1.524)
    for s in (1, -1):
        for k in range(4):
            for x in (0.640, 0.960):
                rivet(s * x, LEG - 0.002, 0.180 + 0.262 * k)
        c = (s * 0.440, LINTEL, 1.380)
        p.add(band([(0.098, 0.0), (0.124, 0.0), (0.126, 0.020), (0.110, 0.042), (0.096, 0.032)], 28, c, (HALF, 0, 0)), "gold", GILT, lift=0.02)
        p.add(placed(turned([(0.100, 0.014), (0, 0.014)], 28), c, (HALF, 0, 0)), "cream", MATTE, tones=tone(0.66, 0.0))
        for k in range(9):
            a = (k - 4) * 0.56
            p.add(placed(placed(box((0.009, 0.004, 0.022), (0, 0, 0.076), 0), (0, 0, 0), (0, a, 0)), (c[0], c[1] - 0.0155, c[2])), "black" if k < 6 else "red", MATTE, tones=tone(0.16, 0.0) if k < 6 else None)
        p.add(placed(placed(leaf(0.082, 0.024, 0.007, ribs=3), (0, 0, 0), (0, s * 0.7 + 0.5, 0)), (c[0], c[1] - 0.019, c[2])), "green", GLAZE, lift=0.0)
        p.add(orb((0.020, 0.013, 0.020), (c[0], c[1] - 0.022, c[2]), 10, 6), "gold_dark", GILT, lift=0.06)
        # Yan boru: ayaktan çıkar, rafın altından bacaya girer
        pipe = [(s * 0.990, -0.200, 0.300), (s * 1.090, -0.200, 0.320), (s * 1.116, -0.200, 0.460), (s * 1.116, -0.200, 1.540)]
        p.add(wire(pipe, 0.044, 11, 4), "gold_dark", GILT, lift=0.0)
        for z in (0.520, 0.960, 1.440):
            p.add(turned([(0.045, z - 0.030), (0.060, z - 0.026), (0.060, z + 0.026), (0.045, z + 0.030)], 14, (s * 1.116, -0.200, 0)), "copper", GILT, lift=0.06)
        up = [(s * 1.116, -0.120, 1.672), (s * 1.116, -0.120, 1.900), (s * 1.050, -0.120, 2.020), (s * 0.800, -0.120, 2.060), (s * 0.560, -0.120, 2.060)]
        p.add(wire(up, 0.044, 11, 4), "gold_dark", GILT, lift=0.0)
        p.add(turned([(0.045, 1.671), (0.076, 1.672), (0.076, 1.700), (0.045, 1.712)], 14, (s * 1.116, -0.120, 0)), "copper", GILT, lift=0.06)
        p.add(turned([(0.045, 1.860), (0.060, 1.864), (0.060, 1.906), (0.045, 1.910)], 14, (s * 1.116, -0.120, 0)), "copper", GILT, lift=0.06)
    # Vana burun
    p.add(tube([(0, LINTEL + 0.010, 1.420), (0, LINTEL - 0.050, 1.420)], 0.018, 8), "gold_dark", GILT)
    p.add(ring(0.066, 0.012, (0, LINTEL - 0.052, 1.420), 18, (HALF, 0, 0), 7), "red", GLAZE, lift=0.06)
    for k in range(3):
        a = tau * k / 3 + HALF
        p.add(tube([(0, LINTEL - 0.052, 1.420), (cos(a) * 0.062, LINTEL - 0.052, 1.420 + sin(a) * 0.062)], 0.0080, 6), "red", GLAZE, lift=0.0)
    # Kaynayan cam
    y = _shield(p, 2.440, "purple", "jewel", ("copper", GILT), 0.250)
    for x, z, r in ((-0.090, 2.380, 0.040), (0.060, 2.340, 0.028), (0.090, 2.470, 0.046), (-0.030, 2.520, 0.030), (-0.120, 2.540, 0.020), (0.020, 2.430, 0.018)):
        p.add(orb((r, 0.012, r), (x, y - 0.002, z), 12, 6), "pink", "jewel", tones=tone(0.56, 0.20))
    for k in range(10):
        a = tau * k / 10
        rivet(cos(a) * 0.250, y - 0.018, 2.440 + sin(a) * 0.250)
    return _done(p)


# --- 10: Ejderhanın İni ---
def hearth_flames():
    """Ejderhanın ağzı: dişleri ateşin çevresinde, burnu tüter; boynuzları rafın uçlarında, kanatları bacada açık."""
    rock = lambda k, j: ("red_dark", MATTE, (0.0, 0.07, -0.06)[(k * 2 + j) % 3])
    stack = lambda k, j: ("black", MATTE, (0.10, 0.18, 0.04)[(k * 2 + j) % 3])
    p = _build("hearth_flames", rock, ("black", MATTE), ("black", MATTE, 0.16), stack, ("black", -0.14), "gold_dark")
    arch = _arch(0.610, 0.840, 1.210, 20, 2.2)
    _brow(p, arch, "red_dark", lift=0.02, rim=("ruby", MATTE), thick=0.030)
    for k in (2, 4, 6, 8, 12, 14, 16, 18):
        x, z = arch[k]
        _fang(p, x * 0.97, z + 0.004, 0.040 if k % 4 else 0.032, 0.150 if k in (6, 14) else 0.100, LINTEL - 0.010, lean=0.30 * x)
    snout = melted([orb((0.300, 0.120, 0.090), (0, LINTEL - 0.020, 1.300), 20, 11)] + [orb((0.110, 0.110, 0.084), (s * 0.140, LINTEL - 0.050, 1.346), 14, 10) for s in (1, -1)], 0.0185, 900)
    p.add(snout, "ruby", MATTE, lift=0.0)
    face = Skin(snout)
    for s in (1, -1):
        p.add(face.patch(s * 0.144, 1.354, 0.040, 0.027, 0.002, s * 0.4, 16), "black", MATTE, tones=tone(0.12, 0.0))
        _eye(p, (s * 0.520, LINTEL + 0.002, 1.420), 0.106, "yellow", (0.018, 0.072, -s * 0.014), "ruby", -s * 0.30, lift=-0.30)
        _horn(p, s, (1.040, -0.250, 1.650), [(0, 0, 0), (0.060, 0.010, 0.120), (0.110, 0.060, 0.260), (0.070, 0.110, 0.420)], 0.086)
        for k in range(3):   # alnından rafın altına dizilen pullar
            p.add(placed(leaf(0.100, 0.072, 0.020, ribs=3), (s * (0.720 + 0.090 * k), LINTEL - 0.004, 1.545 - 0.010 * k), (0, pi, 0)), "gold", GILT, lift=-0.04)
        _paw(p, s, "ruby", 1.8, ("gold", GILT), -0.10)
    p.add(placed(plate([(-0.080, 0.090), (0, 0.110), (0.080, 0.090), (0.050, -0.040), (0, -0.090), (-0.050, -0.040)], 0.030, 0.010), (0, LINTEL - 0.008, 1.460)), "gold", GILT, lift=-0.04)
    _wings(p, 2.300, "gold_dark", "ruby", -0.06)
    for row in range(4):   # bacanın önünde boğaz pulları
        z = 3.050 - 0.290 * row
        w = 0.270 + 0.030 * row
        scale = [(-w, 0.140), (w, 0.140), (w * 0.86, -0.060), (w * 0.46, -0.160), (0, -0.196), (-w * 0.46, -0.160), (-w * 0.86, -0.060)]
        p.add(placed(plate(scale, 0.050, 0.014), (0, _deep(z + 0.10) - 0.010, z), (-0.050, 0, 0)), "ruby" if row % 2 else "gold_dark", MATTE, lift=-0.10)
    return _done(p)


HEARTHS = {"cat": hearth_cat, "goose": hearth_goose, "bat": hearth_bat, "helm": hearth_helm, "frost": hearth_frost, "flasks": hearth_flasks, "flames": hearth_flames}
CATALOG = {"furniture": {f"hearth_{name}": make for name, make in HEARTHS.items()}}
