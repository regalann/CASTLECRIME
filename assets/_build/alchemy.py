"""Simyacının takımı: kaynayan kazan, imbik, iksirler; ejderha salonunun taş kemeri ve altın yığınları. Ön yüz -Y'dedir."""
import random
from math import atan2, cos, pi, sin

from clockworks import FACE, circle, plate
from gilding import HALF, Piece, Vector, box, brilliant, cabochon, finish, joined, orb, placed, ring, tube, turned, wire
from hoard import sparkle
from joinery import Wood, heart, round_rect, stacked


def flame(p, at, high, r, seed=0):
    """Kıvrık uçlu, iki katlı alev."""
    x, y, z = at
    bend = 0.35 * sin(seed * 2.1)
    p.add(wire([(x, y, z), (x + r * 0.2 * bend, y, z + high * 0.30), (x - r * bend, y, z + high * 0.66), (x + r * 1.4 * bend, y, z + high)], [r * 0.55, r, r * 0.52, r * 0.04], 8, 2), "orange", "flame", tones=lambda v, t, way: 0.30 + 0.45 * min(max((v.z - z) / high, 0), 1))
    p.add(wire([(x, y - r * 0.55, z), (x, y - r * 0.60, z + high * 0.22), (x - r * bend * 0.6, y - r * 0.45, z + high * 0.52)], [r * 0.30, r * 0.52, r * 0.04], 7, 2), "yellow", "flame", tones=lambda v, t, way: 0.80)


# --- Kazan ---

def cauldron():
    """Köpüren kazan. `brew` sıvının yüzeyidir; rengini ve kabarcığını living_pieces.gd oynatır."""
    p, dice = Wood("cauldron", smooth=44), random.Random(5)
    p.stands = False
    pot = [(0.0, 0.170), (0.200, 0.185), (0.400, 0.245), (0.545, 0.360), (0.625, 0.510), (0.650, 0.680), (0.610, 0.830), (0.560, 0.925), (0.580, 0.965), (0.640, 0.995), (0.647, 1.022), (0.620, 1.045), (0.570, 1.035), (0.530, 0.980), (0.520, 0.860)]
    p.add(turned(pot, 28), "iron", "gilt", lift=0.05)
    for z, r in ((0.440, 0.592), (0.775, 0.632)):  # dövme çemberler
        p.add(turned([(r - 0.010, z - 0.030), (r + 0.012, z - 0.024), (r + 0.012, z + 0.024), (r - 0.010, z + 0.030)], 28), "iron", "gilt", lift=-0.10)
        p.add(joined([orb((0.017, 0.017, 0.017), (cos(a) * (r + 0.012), sin(a) * (r + 0.012), z), 6, 4) for a in (2 * pi * (k + 0.5) / 14 for k in range(14))]), "steel", "gilt", lift=0.06)
    # Ayın ve yıldızların kabartması
    for k, a in enumerate((-HALF, -HALF - 0.62, -HALF + 0.62, HALF, HALF + 0.70, HALF - 0.70, 0.35, pi - 0.35)):
        if k in (0, 3):
            shape = [(cos(t) * 0.090, sin(t) * 0.090) for t in (0.60 + (2 * pi - 1.2) * j / 12 for j in range(13))] + [(0.036 + cos(t) * 0.064, sin(t) * 0.064) for t in (5.55 - (5.55 - 0.74) * j / 7 for j in range(1, 7))]
        else:
            shape = [(sin(pi * j / 5) * (0.050 if j % 2 == 0 else 0.022), cos(pi * j / 5) * (0.050 if j % 2 == 0 else 0.022)) for j in range(10)]
        out = 0.640 if k in (0, 3) else 0.6385
        p.add(placed(plate(shape, 0.022, 0.006, centre=(-0.050, 0) if k in (0, 3) else (0, 0)), (cos(a) * out, sin(a) * out, 0.610), (0.10, 0, a + HALF)), "gold", "gilt", lift=0.0)
    for i in range(3):  # aslan pençeli ayaklar
        a = 2 * pi * i / 3 + HALF
        p.add(wire([(cos(a) * r, sin(a) * r, z) for r, z in ((0.420, 0.330), (0.560, 0.260), (0.560, 0.130), (0.520, 0.050))], [0.090, 0.070, 0.046, 0.050], 9, 2), "iron", "gilt", lift=0.0)
        for t in (-0.10, 0.0, 0.10):
            p.add(orb((0.040, 0.040, 0.036), (cos(a + t) * 0.560, sin(a + t) * 0.560, 0.026), 8, 5), "iron", "gilt", lift=0.10)
    # Ocak: taş halka, odun, köz, alev
    for i in range(13):
        a = 2 * pi * i / 13 + 0.12
        if min(abs((a - HALF - 2 * pi * j / 3 + pi) % (2 * pi) - pi) for j in range(3)) < 0.20:
            continue
        r = dice.uniform(0.530, 0.560)
        p.add(box((dice.uniform(0.150, 0.190), 0.110, dice.uniform(0.080, 0.110)), (cos(a) * r, sin(a) * r, 0.050), 0.026, (dice.uniform(-0.1, 0.1), dice.uniform(-0.1, 0.1), a + HALF)), "stone", "matte", lift=dice.uniform(-0.12, 0.06))
    for i in range(5):
        a = 2 * pi * i / 5 + 0.5
        p.add(tube([(cos(a) * 0.460, sin(a) * 0.460, 0.045), (cos(a) * 0.060, sin(a) * 0.060, 0.120)], 0.046, 8), "wood", "matte", lift=-0.04)
        p.add(placed(turned([(0.0465, 0.0), (0.030, 0.004), (0, 0.004)], 8), (cos(a) * 0.4600, sin(a) * 0.4600, 0.045), (0, HALF, a)), "wood_light", "matte", lift=0.14)
    p.add(orb((0.240, 0.240, 0.050), (0, 0, 0.016), 12, 5), "red", "flame", tones=lambda v, t, way: 0.35)
    for i in range(6):
        a = 2 * pi * i / 6 + 0.2
        flame(p, (cos(a) * 0.250, sin(a) * 0.250, 0.070), 0.250 + 0.050 * (i % 3), 0.066, i)
    flame(p, (0, 0, 0.070), 0.200, 0.080, 2)
    for s in (1, -1):  # aslan ağzındaki halkalar
        p.add(orb((0.050, 0.066, 0.066), (s * 0.640, 0, 0.850), 10, 6), "gold_dark", "gilt", lift=0.04)
        p.add(ring(0.094, 0.0190, (s * 0.700, 0, 0.770), 14, (HALF, 0, 0), 6), "gold", "gilt", lift=0.0)
    # Tahta kepçe
    p.add(tube([(0.140, 0.080, 0.820), (0.470, 0.290, 1.430)], [0.024, 0.030], 8), "wood_light", "matte", lift=-0.04)
    p.add(orb((0.036, 0.036, 0.036), (0.476, 0.294, 1.440), 9, 6), "wood", "matte", lift=0.0)
    p.add(tube([(0.395, 0.242, 1.290), (0.425, 0.262, 1.346)], 0.036, 8), "red", "matte", lift=0.04)
    brew = Piece("brew", (0, 0, 0.94), smooth=50)
    rows, sides = [], 24
    for r in (0.535, 0.420, 0.300, 0.170):  # dönen, dalgalı yüzey
        rows += [Vector((cos(2 * pi * k / sides) * r, sin(2 * pi * k / sides) * r, 0.935 + 0.012 * sin(3 * 2 * pi * k / sides + r * 14) * (r < 0.5))) for k in range(sides)]
    faces = [[j * sides + k, j * sides + (k + 1) % sides, (j + 1) * sides + (k + 1) % sides, (j + 1) * sides + k] for j in range(3) for k in range(sides)]
    faces += [[3 * sides + k, 3 * sides + (k + 1) % sides, 4 * sides] for k in range(sides)]
    rows += [Vector((0, 0, 0.928))] + [v + Vector((0, 0, -0.030)) for v in rows[:sides]]  # altı kapalı: açık yüzeyin yönü ters dönebiliyor
    under = 4 * sides + 1
    faces += [[under + k, under + (k + 1) % sides, (k + 1) % sides, k] for k in range(sides)] + [[under + k for k in range(sides)][::-1]]
    brew.add((rows, faces), "green", "flame", tones=lambda v, t, way: 0.6)
    for k, r, size in ((0, 0.10, 0.085), (1.3, 0.34, 0.070), (2.2, 0.22, 0.050), (3.1, 0.38, 0.090), (4.0, 0.18, 0.060), (4.7, 0.40, 0.055), (5.4, 0.30, 0.080)):
        brew.add(orb((size, size, size * 0.80), (cos(k) * r, sin(k) * r, 0.940), 10, 6), "green", "flame", tones=lambda v, t, way: 0.7)
    for k in range(9):  # kenarda biriken köpük
        a = 2 * pi * k / 9 + 0.3 * sin(k * 5)
        brew.add(orb(0.034 + 0.012 * (k % 3), (cos(a) * 0.480, sin(a) * 0.480, 0.938), 7, 4), "green", "flame", tones=lambda v, t, way: 0.75)
    return finish([p, brew], (1.618, 1.479, 1.325), floor=False, reach=0.16)


# --- İmbik ---

def alembic():
    """Damıtma düzeneği: mor kaynatma şişesi, bakır başlık, sarmal boru, damlayan karaf."""
    p = Wood("alembic", smooth=46)
    line = lambda k=0.0: round_rect(0.700 - k, 0.300 - k, 0.030, 3)
    p.add(stacked([(line(0.010), 0.0), (line(), 0.006), (line(), 0.024), (line(0.016), 0.032)]), "wood_dark", "matte", lift=0.06)
    x = -0.180
    # Üç ayaklı ocak ve alevi
    p.add(turned([(0.052, 0.032), (0.056, 0.040), (0.046, 0.066), (0.020, 0.080), (0.016, 0.092), (0, 0.092)], 14, (x, 0, 0)), "copper", "gilt", lift=0.04)
    p.add(orb((0.014, 0.014, 0.022), (x, 0, 0.112), 8, 5), "orange", "flame", tones=lambda v, t, way: 0.55)
    p.add(orb((0.007, 0.007, 0.012), (x, -0.008, 0.108), 6, 4), "yellow", "flame", tones=lambda v, t, way: 0.85)
    for i in range(3):
        a = 2 * pi * i / 3 + HALF
        p.add(tube([(x + cos(a) * 0.112, sin(a) * 0.112, 0.032), (x + cos(a) * 0.080, sin(a) * 0.080, 0.166)], 0.0075, 6), "iron", "gilt", lift=0.10)
    p.add(ring(0.080, 0.0085, (x, 0, 0.166), 16, tube_sides=5), "iron", "gilt", lift=0.10)
    # Şişe: içindeki sıvı, üstü saydam görünsün diye açık mor
    p.add(turned([(0.030, 0.134), (0.074, 0.146), (0.100, 0.180), (0.106, 0.222)], 20, (x, 0, 0)), "purple", "jewel", lift=-0.04)
    p.add(turned([(0.106, 0.222), (0.100, 0.262), (0.074, 0.300), (0.042, 0.324), (0.034, 0.346)], 20, (x, 0, 0)), "amethyst", "jewel", lift=0.22)
    p.add(turned([(0.036, 0.338), (0.044, 0.344), (0.044, 0.362), (0.034, 0.368)], 16, (x, 0, 0)), "gold_dark", "gilt", lift=0.04)
    p.add(turned([(0.032, 0.360), (0.036, 0.384), (0.058, 0.408), (0.064, 0.432), (0.052, 0.462), (0.026, 0.478), (0.010, 0.482), (0.013, 0.492), (0, 0.500)], 18, (x, 0, 0)), "copper", "gilt", lift=0.06)
    for k, (dx, z, r) in enumerate(((-0.036, 0.196, 0.010), (0.030, 0.206, 0.013), (0.004, 0.176, 0.008), (-0.054, 0.214, 0.007))):  # kabarcıklar
        p.add(orb((r, 0.004, r), (x + dx, -(0.105 ** 2 - dx ** 2 - (0.222 - z) ** 2) ** 0.5 * 0.985, z), 7, 4), "pink", "matte", lift=0.10)
    # Boru, sarmal ve karaf
    p.add(wire([(x + 0.050, 0, 0.440), (-0.060, 0, 0.446), (0.030, 0, 0.410), (0.080, 0, 0.350)], [0.024, 0.017, 0.013, 0.011], 9, 3), "copper", "gilt", lift=0.06)
    coil = [(0.095 + cos(t) * 0.042, sin(t) * 0.042, 0.352 - 0.0165 * t / 2) for t in (pi + 2 * pi * 3.5 * k / 34 for k in range(35))]
    coil = [(a, b, 0.352 - (0.352 - 0.226) * k / 34) for k, (a, b, _) in enumerate(coil)]
    p.add(tube([(0.080, 0, 0.352)] + coil[1:] + [(0.178, 0, 0.226), (0.192, 0, 0.214), (0.194, 0, 0.200)], 0.0085, 7), "copper", "gilt", lift=0.06)
    p.add(tube([(0.095, 0.075, 0.030), (0.095, 0.075, 0.390)], 0.0085, 7), "iron", "gilt", lift=0.10)
    p.add(orb(0.014, (0.095, 0.075, 0.394), 8, 5), "gold", "gilt", lift=0.04)
    p.add(tube([(0.095, 0.075, 0.290), (0.095, 0.040, 0.290)], 0.0070, 6), "gold_dark", "gilt", lift=0.04)
    p.add(turned([(0.060, 0.032), (0.088, 0.040), (0.092, 0.052), (0.066, 0.094)], 18, (0.198, 0, 0)), "teal", "jewel", lift=0.0)
    p.add(turned([(0.066, 0.094), (0.036, 0.142), (0.028, 0.160), (0.028, 0.176), (0.038, 0.184), (0.034, 0.186), (0.022, 0.176)], 18, (0.198, 0, 0)), "diamond", "jewel", lift=0.10)
    p.add(orb((0.0055, 0.0055, 0.0090), (0.194, 0, 0.188), 6, 4), "teal", "jewel", lift=0.10)
    # Yan süsler: küçük kitap ve kök
    p.add(box((0.100, 0.070, 0.022), (0.015, -0.095, 0.0435), 0.003, (0, 0, 0.3)), "red_dark", "matte", lift=0.10)
    p.add(box((0.094, 0.066, 0.014), (0.0175, -0.0980, 0.0440), 0, (0, 0, 0.3)), "cream", "matte", lift=0.0)
    p.add(placed(plate(circle(0.016, 10), 0.003, 0.001), (0.015, -0.095, 0.0535), (-HALF, 0, 0.3)), "gold", "gilt", lift=0.0)
    return finish([p], (0.700, 0.500, 0.300), reach=0.05)


# --- İksirler ---

def potion(name, shape, color, stone, mark):
    """Mantar tıpalı iksir; etiketindeki resim ne işe yaradığını söyler, yazı yoktur."""
    p = Piece(name, smooth=46)
    body, neck, label = {
        "round": ([(0.040, 0), (0.060, 0.006), (0.084, 0.034), (0.092, 0.082), (0.084, 0.120), (0.062, 0.150), (0.034, 0.170)], 0.232, (0.085, 0.092)),
        "tall": ([(0.052, 0), (0.060, 0.010), (0.062, 0.030), (0.062, 0.150), (0.056, 0.190), (0.030, 0.232)], 0.302, (0.100, 0.062)),
        "cone": ([(0.088, 0), (0.101, 0.010), (0.098, 0.028), (0.074, 0.080), (0.050, 0.128), (0.032, 0.168)], 0.222, (0.070, 0.079)),
    }[shape]
    fill = next(k for k, (r, z) in enumerate(body) if z >= (0.140 if shape == "tall" else 0.080))
    p.add(turned(body[:fill + 1], 18), color, "jewel", lift=0.0)
    p.add(turned(body[fill:], 18), stone, "jewel", lift=0.24)
    top = body[-1][1]
    p.add(turned([body[-1], (0.026, top + 0.010), (0.026, neck - 0.024), (0.036, neck - 0.016), (0.038, neck - 0.006), (0.032, neck), (0.022, neck)], 14), stone, "jewel", lift=0.16)
    p.add(turned([(0.022, neck - 0.004), (0.026, neck + 0.014), (0.028, neck + 0.034), (0.024, neck + 0.042), (0, neck + 0.043)], 11), "wood_light", "matte", lift=0.0)
    p.add(ring(0.0275, 0.0050, (0, 0, top + 0.012), 12, tube_sides=5), "gold", "gilt", lift=0.04)
    # Etiket gövdeyi sarar
    z, r = label
    lean = {"round": 0.06, "tall": 0.0, "cone": -0.46}[shape]
    high, wide = 0.056, 0.62
    at = lambda a, v, out: Vector((sin(a) * (r + out + lean * v), -cos(a) * (r + out + lean * v), z + v))
    rows = [[at(wide * (2 * k / 6 - 1) * 1.1, v, 0.0030) for k in range(7)] for v in (high / 2, -high / 2)]
    p.add(([v for row in rows for v in row], [[k + 1, k, 7 + k, 8 + k] for k in range(6)]), "cream", "matte", lift=0.14)
    for v in (high / 2, -high / 2):
        p.add(tube([tuple(at(wide * (2 * k / 6 - 1) * 1.1, v, 0.0025)) for k in range(7)], 0.0026, 4), "gold", "gilt", lift=0.04)
    p.add(placed(plate(mark, 0.004, 0.0015), tuple(at(0, 0, 0.0025)), (lean, 0, 0)), color, "matte", lift=0.06)
    return finish([p], {"round": (0.184, 0.275, 0.190), "tall": (0.124, 0.345, 0.137), "cone": (0.203, 0.265, 0.207)}[shape], reach=0.04)


LEAF = [(0, 0.022), (-0.012, 0.010), (-0.014, -0.004), (-0.004, -0.014), (-0.003, -0.023), (0.003, -0.023), (0.004, -0.014), (0.014, -0.004), (0.012, 0.010)]
MOON = [(cos(t) * 0.019, sin(t) * 0.019) for t in (0.60 + (2 * pi - 1.2) * j / 10 for j in range(11))] + [(0.008 + cos(t) * 0.0135, sin(t) * 0.0135) for t in (5.55 - (5.55 - 0.74) * j / 6 for j in range(1, 6))]


# --- Ejderha kemeri ---

def dragon_arch():
    """Ejderha salonunun girişi: taş ejderin başı kemerin üstünde, pençeleri iki direkte. Geçit 2,2 m geniş, 3,1 m yüksektir."""
    p = Piece("dragon_arch", smooth=40)
    for s in (1, -1):
        p.add(box((0.600, 0.740, 0.200), (s * 1.385, 0, 0.110), 0.040), "stone", "matte", lift=-0.06)
        for i in range(5):  # örme direk
            z = 0.210 + 0.582 * i
            p.add(box((0.545 - 0.030 * (i % 2), 0.680 - 0.030 * (i % 2), 0.572), (s * 1.380, 0, z + 0.291), 0.034), "stone", "matte", lift=(-0.02, -0.16)[i % 2])
        p.add(box((0.600, 0.740, 0.130), (s * 1.385, 0, 3.080), 0.030), "stone", "matte", lift=0.04)
        # Direğe tırmanan pullu kol ve pençe
        arm = [(s * 1.300, -0.330, 3.120), (s * 1.330, -0.400, 2.820), (s * 1.400, -0.400, 2.480), (s * 1.360, -0.375, 2.180)]
        p.add(wire(arm, [0.190, 0.170, 0.130, 0.105], 11, 3), "stone", "matte", lift=0.10)
        for k in range(6):  # kolun pulları
            t = k / 5
            z, r = 3.000 - 0.700 * t, 0.182 - 0.070 * t
            for j in (-0.5, 0.5) if k % 2 else (-1, 0, 1):
                at = (s * (1.325 + 0.060 * sin(t * pi)) + j * r * 0.80, -0.385 - (r * r - (j * r * 0.80) ** 2) ** 0.5 + 0.020, z)
                p.add(placed(plate([(-0.060, 0.050), (0.060, 0.050), (0.046, -0.030), (0, -0.075), (-0.046, -0.030)], 0.036, 0.012), at, (0.16, 0, j * 0.7)), "stone", "matte", lift=-0.10)
        for j in (-1, 0, 1):  # pençe
            root, tip = (s * 1.360 + j * 0.080, -0.390, 2.200), (s * 1.360 + j * 0.150, -0.350, 1.930 - 0.040 * (j == 0))
            p.add(wire([root, (root[0] + j * 0.050, -0.450, 2.090), tip], [0.060, 0.058, 0.040], 8, 2), "stone", "matte", lift=0.10)
            p.add(wire([(tip[0], -0.352, tip[2] + 0.020), (tip[0] + j * 0.012, -0.390, tip[2] - 0.060), (tip[0] + j * 0.004, -0.350, tip[2] - 0.130)], [0.036, 0.028, 0.004], 7, 2), "cream", "matte", lift=0.06)
        # Meşale gibi yanan taş yuvası: direğin önündeki kızıl mücevher
        cabochon(p, "ruby", 0.085, (s * 1.380, -0.335, 1.080), FACE)
        for a in range(8):
            t = 2 * pi * a / 8
            p.add(placed(plate([(-0.026, 0), (0, 0.060), (0.026, 0)], 0.022, 0.006), (s * 1.380 + sin(t) * 0.135, -0.325, 1.080 + cos(t) * 0.135), (0, t, 0)), "gold", "gilt", lift=0.0)
        # Arka yüz: aynı güneş, kirişte pul sırası
        cabochon(p, "ruby", 0.085, (s * 1.380, 0.335, 1.080), (-HALF, 0, 0))
        for a in range(8):
            t = 2 * pi * a / 8
            p.add(placed(placed(plate([(-0.026, 0), (0, 0.060), (0.026, 0)], 0.022, 0.006), (sin(t) * 0.135, 0, cos(t) * 0.135), (0, t, 0)), (s * 1.380, 0.325, 1.080), (0, 0, pi)), "gold", "gilt", lift=0.0)
        for k in range(4):
            p.add(placed(plate([(-0.180, 0.200), (-0.180, 0.0), (-0.110, -0.140), (0, -0.220), (0.110, -0.140), (0.180, 0.0), (0.180, 0.200)], 0.050, 0.018), (s * (0.195 + 0.390 * k), 0.340, 3.480), (0, 0, pi)), "stone", "matte", lift=0.06 if k % 2 else -0.04)
    # Üst kiriş ve kafa
    p.add(box((3.300, 0.660, 0.640), (0, 0.020, 3.460), 0.060), "stone", "matte", lift=-0.06)
    p.add(box((3.360, 0.720, 0.110), (0, 0.010, 3.190), 0.030), "stone", "matte", lift=0.04)
    skull = [(0.250, 0.300, 3.600, 0.160), (0.150, 0.700, 3.590, 0.370), (-0.180, 0.760, 3.560, 0.420), (0.0, 0.900, 3.580, 0.470), (-0.250 - 0.0, 0.800, 3.550, 0.430), (-0.420, 0.560, 3.470, 0.320), (-0.560, 0.440, 3.420, 0.250), (-0.680, 0.360, 3.400, 0.200), (-0.726, 0.200, 3.390, 0.120)]
    skull = sorted(skull, key=lambda q: -q[0])
    rows, sides = [], 16
    for y, w, z, h in skull:  # enine kesitler: üstü yuvarlak, altı düz
        rows += [Vector((cos(2 * pi * k / sides) * w, y, z + (sin(2 * pi * k / sides) * h if sin(2 * pi * k / sides) > 0 else sin(2 * pi * k / sides) * h * 0.55))) for k in range(sides)]
    n = len(skull)
    faces = [[j * sides + (k + 1) % sides, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + (k + 1) % sides][::-1] for j in range(n - 1) for k in range(sides)]
    faces += [[(n - 1) * sides + k for k in range(sides)], [k for k in range(sides)][::-1]]
    p.add((rows, [f[::-1] for f in faces[:-2]] + faces[-2:]), "stone", "matte", lift=0.08)
    for s in (1, -1):
        p.add(wire([(s * 0.560, 0.0, 3.860), (s * 0.980, 0.060, 4.100), (s * 1.420, 0.060, 4.080), (s * 1.720, 0.020, 4.200), (s * 1.915, 0.0, 4.425)], [0.200, 0.165, 0.120, 0.075, 0.008], 11, 3), "stone", "matte", lift=-0.14)
        for k in range(5):  # boynuz halkaları
            t = 0.16 + 0.12 * k
            q = Vector((0.560 + 1.355 * t, 0.045, 3.860 + 0.300 * min(t * 1.9, 0.80)))
            p.add(placed(ring(0.185 - 0.130 * t, 0.024, (0, 0, 0), 11, tube_sides=5), (s * q.x, q.y, q.z), (0, s * (HALF - 0.42 * (1 - t * 1.6)), 0)), "stone", "matte", lift=-0.02)
        p.add(orb((0.215, 0.100, 0.130), (s * 0.440, -0.370, 3.690), 13, 8), "red", "flame", tones=lambda v, t, way: 0.62 - 0.30 * abs(way.x) ** 3)  # göz
        p.add(orb((0.040, 0.034, 0.112), (s * 0.420, -0.448, 3.690), 8, 6), "black", "glaze", lift=0.0)
        p.add(wire([(s * 0.160, -0.480, 3.730), (s * 0.400, -0.480, 3.840), (s * 0.660, -0.360, 3.930), (s * 0.860, -0.180, 3.980)], [0.050, 0.078, 0.080, 0.020], 9, 2), "stone", "matte", lift=0.0)
        p.add(ring(0.062, 0.030, (s * 0.170, -0.690, 3.500), 11, (HALF - 0.35, 0, s * 0.35), 6), "stone", "matte", lift=0.14)
        p.add(orb((0.050, 0.030, 0.046), (s * 0.170, -0.695, 3.500), 8, 5), "black", "matte", lift=0.0)
        p.add(placed(plate([(0, -0.130), (0.300, -0.050), (0.420, 0.130), (0.220, 0.070), (0.150, 0.180), (0, 0.120)], 0.060, 0.018, centre=(0.18, 0.02)) if s > 0 else plate([(0, 0.120), (-0.150, 0.180), (-0.220, 0.070), (-0.420, 0.130), (-0.300, -0.050), (0, -0.130)], 0.060, 0.018, centre=(-0.18, 0.02)), (s * 0.800, -0.170, 3.600), (0, 0, s * 0.45)), "stone", "matte", lift=0.12)
        for x, y, long, r in ((0.330, -0.560, 0.420, 0.070), (0.150, -0.670, 0.200, 0.045), (0.520, -0.400, 0.300, 0.062), (0.680, -0.240, 0.230, 0.055)):  # dişler
            p.add(wire([(s * x, y, 3.300), (s * x, y - 0.020, 3.300 - long * 0.5), (s * x * 0.97, y + 0.010, 3.300 - long)], [r, r * 0.80, r * 0.08], 8, 2), "cream", "matte", lift=0.10)
    for k in range(5):  # alından geriye dikenler
        z, y = 3.720 + 0.090 * k - 0.004 * k * k, -0.480 + 0.150 * k
        p.add(placed(turned([(0.075 + 0.010 * k, 0.0), (0.056 + 0.008 * k, 0.090 + 0.020 * k), (0, 0.200 + 0.030 * k)], 7, (0, 0, 0), (0, 0, 0), (0.7, 1.2)), (0, y, z), (-0.45, 0, 0)), "stone", "matte", lift=-0.12)
    return finish([p], (3.860, 4.420, 1.090), floor=False, reach=0.24)


# --- Altın yığınları ---

def _goblet(p, at, rot, size=1.0):
    k = size
    p.add(placed(turned([(0.075 * k, 0), (0.078 * k, 0.010 * k), (0.030 * k, 0.034 * k), (0.018 * k, 0.080 * k), (0.030 * k, 0.096 * k), (0.018 * k, 0.112 * k), (0.066 * k, 0.140 * k), (0.092 * k, 0.190 * k), (0.096 * k, 0.260 * k), (0.090 * k, 0.262 * k), (0.082 * k, 0.200 * k), (0, 0.160 * k)], 13), at, rot), "silver", "gilt", lift=0.04)
    p.add(placed(ring(0.096 * k, 0.010 * k, (0, 0, 0.240 * k), 13, tube_sides=5), at, rot), "gold", "gilt", lift=0.10)


def _crown(p, at, rot, size=1.0):
    k = size
    p.add(placed(turned([(0.150 * k, 0), (0.162 * k, 0.012 * k), (0.162 * k, 0.052 * k), (0.150 * k, 0.064 * k), (0.136 * k, 0.052 * k), (0.136 * k, 0.012 * k)], 18), at, rot), "gold", "gilt", lift=0.10)
    for i in range(6):
        a = 2 * pi * i / 6
        put = lambda shape: placed(placed(shape, (cos(a) * 0.150 * k, sin(a) * 0.150 * k, 0.052 * k), (-0.16, 0, a + HALF)), at, rot)
        p.add(put(plate([(-0.066 * k, 0), (0.066 * k, 0), (0.022 * k, 0.062 * k), (0, 0.120 * k), (-0.022 * k, 0.062 * k)], 0.018 * k, 0.005 * k, (0, 0.009 * k, 0))), "gold", "gilt", lift=0.06)
        p.add(put(orb(0.020 * k, (0, 0, 0.126 * k), 7, 5)), "white" if i % 2 else "ruby", "glaze", lift=0.06)


# Yığının yamacı (yarıçap oranı, yükseklik oranı); colliders.py'deki gold_pile ile aynıdır
SLOPE = ((1.0, 0.0), (0.80, 0.22), (0.52, 0.60), (0.12, 0.99), (0.0, 1.02))


def gold_pile(name, radius, height, coins, seed):
    """Ejderhanın yatağı: paraların arasından taç, kadeh, kılıç, inci, sandık ve taşlar çıkar."""
    p, dice = Piece(name, smooth=50), random.Random(seed)
    big = radius > 1

    def top(x, y):
        a, t = atan2(y, x), (x * x + y * y) ** 0.5 / (radius * (1 + 0.05 * sin(3 * atan2(y, x) + seed)))
        slope = next((b + (d - b) * (a_ - t) / (a_ - c) for (a_, b), (c, d) in zip(SLOPE, SLOPE[1:]) if t >= c), 0.0) if t < 1 else 0.0
        return height * (slope + 0.055 * sin(4 * a + 9 * t) * t * max(1 - t, 0) * 4) - 0.006

    rows, sides = (12, 36) if big else (7, 22)
    verts = [Vector((0, 0, top(0, 0)))]
    for j in range(1, rows + 1):
        for k in range(sides):
            a = 2 * pi * (k + 0.5 * (j % 2)) / sides
            r = radius * 0.985 * (j / rows) ** 0.9
            x, y = cos(a) * r, sin(a) * r
            verts.append(Vector((x, y, top(x, y) + (dice.uniform(-0.016, 0.018) if j < rows else -0.018))))
    faces = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)]
    for j in range(rows - 1):
        for k in range(sides):
            a, b, c, d = 1 + j * sides + k, 1 + (j + 1) * sides + k, 1 + (j + 1) * sides + (k + 1) % sides, 1 + j * sides + (k + 1) % sides
            faces += [[a, b, c], [a, c, d]] if j % 2 else [[a, b, d], [b, c, d]]
    p.add((verts, faces), "gold", "gilt", tones=[dice.choice((0.20, 0.27, 0.33, 0.40, 0.48)) for _ in faces])

    def lean(x, y, wild):
        d = 0.03
        way = Vector((top(x - d, y) - top(x + d, y), top(x, y - d) - top(x, y + d), 2 * d)).normalized() + Vector((dice.uniform(-wild, wild), dice.uniform(-wild, wild), 0))
        return tuple(way.to_track_quat("Z", "Y").to_euler())

    for k in range(coins):  # ayçiçeği dizilişi
        a, far = k * 2.39996 + seed, ((k + 0.6) / coins) ** 0.55
        r = radius * (0.985 * far) + dice.uniform(-0.03, 0.03)
        x, y = cos(a) * r, sin(a) * r
        size = dice.uniform(0.078, 0.098)
        shape = turned([(size, 0), (size * 0.97, 0.018), (size * 0.78, 0.012), (0, 0.020)], 8)
        p.add(placed((shape[0], shape[1]), (x, y, max(top(x, y), 0.0) + 0.004), lean(x, y, 0.40)), "gold" if k % 6 else "copper" if k % 12 else "silver", "gilt", lift=dice.uniform(0.0, 0.14))

    def spot(a, far):
        x, y = cos(a) * radius * far, sin(a) * radius * far
        return x, y, top(x, y)

    stones = (("ruby", 0.9, 0.62), ("sapphire", 2.1, 0.45), ("emerald", 3.3, 0.66), ("amethyst", 4.5, 0.52), ("diamond", 5.5, 0.70), ("ruby", 0.1, 0.36), ("emerald", 1.6, 0.78), ("sapphire", 3.9, 0.30), ("amethyst", 2.7, 0.82), ("ruby", 5.0, 0.84))
    for i, (color, a, far) in enumerate(stones[:10 if big else 4]):
        x, y, z = spot(a + seed, far)
        size = dice.uniform(0.085, 0.120) * (1 if big else 0.75)
        stone = brilliant(size, size * 1.10, (x, y, z - size * 0.30), 7, rot=(dice.uniform(-0.6, 0.6), dice.uniform(-0.6, 0.6), 0))
        p.add(stone, color, "jewel", tones=sparkle(stone, i + 3))
    for a, far in ((2.5, 0.50), (4.9, 0.66), (0.6, 0.76)) if big else ((3.4, 0.55),):
        x, y, z = spot(a, far)
        _goblet(p, (x, y, z + 0.020), (dice.uniform(0.9, 1.3), 0, a + HALF), 1.25 if big else 0.95)
    if big:
        x, y, z = spot(4.2, 0.10)
        _crown(p, (x, y, z - 0.010), (0.16, -0.12, 0), 1.0)
        for a, far, tilt in ((5.35, 0.56, 0.42), (1.9, 0.62, -0.50)):  # saplı kılıçlar
            x, y, z = spot(a, far)
            put = lambda shape: placed(shape, (x, y, z), (tilt, tilt * 0.5, a))
            p.add(put(tube([(0, 0, -0.10), (0, 0, 0.120)], 0.0300, 6)), "steel", "gilt", lift=0.10)
            p.add(put(box((0.320, 0.044, 0.044), (0, 0, 0.130), 0.014)), "gold", "gilt", lift=0.08)
            p.add(put(tube([(0, 0, 0.140), (0, 0, 0.300)], 0.0240, 8)), "red_dark", "matte", lift=0.10)
            p.add(put(orb(0.042, (0, 0, 0.330), 9, 6)), "ruby", "glaze", lift=0.06)
        # Yarısı gömülü sandık
        x, y, z = spot(3.5, 0.58)
        put = lambda shape: placed(shape, (x, y, z + 0.010), (0.30, 0.10, 2.0))
        p.add(put(box((0.560, 0.380, 0.300), (0, 0, 0.040), 0.024)), "wood", "matte", lift=0.0)
        for s in (-0.200, 0.0, 0.200):
            p.add(put(box((0.050, 0.390, 0.312), (s, 0, 0.041), 0.010)), "gold_dark", "gilt", lift=0.08)
        p.add(put(turned([(0.194, -0.292), (0.200, -0.284), (0.200, 0.284), (0.194, 0.292)], 16, (0, 0.010, 0.190), (0, HALF, 0), (0.62, 1))), "wood", "matte", lift=0.10)
        for s in (-0.200, 0.0, 0.200):
            p.add(put(turned([(0.200, s - 0.026), (0.212, s - 0.022), (0.212, s + 0.022), (0.200, s + 0.026)], 16, (0, 0.010, 0.190), (0, HALF, 0), (0.62, 1))), "gold_dark", "gilt", lift=0.10)
        p.add(put(box((0.100, 0.030, 0.110), (0, -0.205, 0.150), 0.012)), "gold", "gilt", lift=0.08)
    beads_, a0 = 26 if big else 15, 1.15  # inci dizisi
    path = [spot(a0 + 1.0 * k / beads_ + 0.0, (0.80 if big else 0.72) - 0.16 * sin(3.0 * k / beads_)) for k in range(beads_)]
    p.add(joined([orb(0.030 if big else 0.022, (x, y, z + 0.036), 7, 5) for x, y, z in path]), "white", "glaze", lift=0.08)
    return finish([p], floor=False, reach=0.16)


CATALOG = {
    "decor": {
        "cauldron": cauldron, "alembic": alembic, "dragon_arch": dragon_arch,
        "gold_pile_small": lambda: gold_pile("gold_pile_small", 0.75, 0.40, 46, 21),
        "gold_pile_large": lambda: gold_pile("gold_pile_large", 2.0, 1.15, 145, 22),
    },
    "props": {
        "potion_red": lambda: potion("potion_red", "round", "ruby", "red", heart(0.018)),
        "potion_green": lambda: potion("potion_green", "cone", "green", "emerald", LEAF),
        "potion_purple": lambda: potion("potion_purple", "tall", "purple", "amethyst", MOON),
    },
}
