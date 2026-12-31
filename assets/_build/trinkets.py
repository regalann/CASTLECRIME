"""Her şatonun kendi iki duvar süsü: kedi rafı, uçan tahta kazlar, guguklu saat, palet, can simidi, uçurtma...

Meşalelerin iki yanına ve boş duvarlara asılır (`visuals/ambience/wall_trinkets.gd`); eni en çok 1 metredir. Başlangıç duvarın
dibinin ortasıdır; duvarın yüzü y = 0, odaya doğrusu -Y'dir. Kırmızı şatonun kumaş rengine, mor ip rengine boyanır
(`visuals/materials/dyed.gdshader`). Çalınacak eşyaya benzemesinler diye altın, gümüş ve çerçeveli resim yoktur.
"""
import random
from math import atan2, cos, pi, sin

from clockworks import circle, gear_shape, plate
from gilding import HALF, Piece, Vector, band, box, finish, joined, orb, placed, ring, tube, turned, wire
from hideaways import cloth
from joinery import board, heart
from music_room import domed, smooth_outline
from pegs import BRICK, CLOTH, THREAD, _touch

MID = 2.05
FACE = (HALF, 0, 0)     # tornanın tepesi odaya bakar, y'si yukarı döner


def _nail(p, x, z, out=0.045):
    p.add(tube([(x, BRICK, z), (x, -out, z)], 0.0085, 6), "iron", "matte", lift=0.04)
    p.add(orb((0.017, 0.009, 0.017), (x, -out - 0.002, z), 8, 4), "iron", "matte", lift=0.14)


def _block(p, x, z, w=0.09, h=0.09):
    """Taşların çıkıntısını dolduran takoz."""
    p.add(box((w, BRICK + 0.010, h), (x, BRICK / 2 - 0.004, z), 0), "wood_dark", "matte")


def _bow(p, at, size=1.0, color=CLOTH, tails=0.12):
    """Fiyonk: iki ilmek, düğüm, iki uç."""
    x, y, z = at
    for s in (-1, 1):
        p.add(placed(orb((0.050 * size, 0.016 * size, 0.028 * size), (s * 0.050 * size, 0, 0), 10, 6), at, (0, s * -0.35, 0)), color, "matte", lift=0.04)
        p.add(cloth([[(x + s * (0.008 + 0.36 * tails * v) * size + u * 0.015 * size * (1 + 0.5 * v), y - 0.004 - 0.006 * sin(v * 5), z - (0.010 + tails * v) * size) for u in (-1, 1)] for v in (0, 0.35, 0.7, 1)], (0, 0.007, 0)), color, "matte")
    p.add(orb((0.017 * size, 0.018 * size, 0.020 * size), (x, y - 0.006, z), 8, 5), color, "matte", lift=0.12)


# --- 1. Kedi şatosu ---

def cat_perch():
    """Kedinin tırmandığı minderli raf; arkasında pati, altında ponponlu oyuncak."""
    p, top = Piece("trinket_cat_perch", smooth=50), 1.80
    half = [(0.30 * cos(a), -0.235 * sin(a)) for a in (pi * k / 14 for k in range(15))]
    shelf = [Vector((x, y, z)) for z in (top - 0.036, top) for x, y in half + [(-0.30, BRICK), (0.30, BRICK)]]
    n = len(half) + 2
    p.add((shelf, [list(range(n)), list(range(n, 2 * n))[::-1]] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]), "wood", "matte")
    p.add(tube([(x * 1.01, y * 1.01 - 0.002, top - 0.018) for x, y in half], 0.0185, 7), "wood", "matte", lift=0.08)
    p.add(placed(turned([(0, 0), (0.250, 0.0), (0.284, 0.022), (0.286, 0.044), (0.262, 0.066), (0.150, 0.056), (0, 0.044)], 22, squash=(1, 0.80)), (0, -0.018, top)), CLOTH, "matte", lift=0.02)
    p.add(placed(ring(0.284, 0.0085, (0, 0, 0), 22, tube_sides=5, squash=(1, 0.80)), (0, -0.018, top + 0.034)), THREAD, "matte", lift=0.08)
    for x in (-0.17, 0.17):
        p.add(wire([(x, 0.0, top - 0.235), (x, -0.035, top - 0.185), (x, -0.095, top - 0.115), (x, -0.165, top - 0.038)], [0.020, 0.016, 0.014, 0.018], 7, 3), "wood_dark", "matte", lift=0.06)
        _block(p, x, top - 0.14, 0.05, 0.21)
    # Pati biçimli arkalık
    z = top + 0.40
    _block(p, 0, z - 0.02, 0.22, 0.16)
    pad = smooth_outline([(0, 0.075), (0.080, 0.040), (0.140, -0.050), (0.112, -0.112), (0.045, -0.098), (0, -0.088), (-0.045, -0.098), (-0.112, -0.112), (-0.140, -0.050), (-0.080, 0.040)], 3)
    p.add(domed([(x, z - 0.045 + y) for x, y in pad], 0.020, 0.018, (0, z - 0.065)), "wood_light", "matte", lift=0.02)
    for x, y, r, lean in ((-0.165, 0.055, 0.052, 0.45), (-0.062, 0.128, 0.058, 0.14), (0.062, 0.128, 0.058, -0.14), (0.165, 0.055, 0.052, -0.45)):
        p.add(placed(domed(circle(r, 14, squash=1.28), 0.020, 0.016, (0, 0)), (x, 0, z + y), (0, -lean, 0)), "wood_light", "matte", lift=0.04)
    p.add(tube([(-0.20, 0.010, z + 0.02), (0.20, 0.010, z + 0.02)], 0.020, 6), "wood_dark", "matte")
    # Raftan sarkan oyuncak
    p.add(wire([(0.215, -0.175, top - 0.03), (0.220, -0.180, top - 0.12), (0.212, -0.178, top - 0.215)], 0.0042, 4, 3), "cream", "matte")
    dice = random.Random(4)
    p.add(orb(0.040, (0.212, -0.178, top - 0.250), 9, 6), THREAD, "matte", lift=-0.04)
    p.add(joined([orb(0.017, (0.212 + 0.032 * cos(k * 2.4) * (1 - ((k - 7) / 8) ** 2) ** 0.5, -0.178 + 0.032 * sin(k * 2.4) * (1 - ((k - 7) / 8) ** 2) ** 0.5, top - 0.250 + 0.0046 * (k - 7) + dice.uniform(-0.003, 0.003)), 5, 3) for k in range(15)]), THREAD, "matte", lift=0.10)
    return finish([p], floor=False, reach=0.12)


def cat_scratcher():
    """Tırmalama tahtası: sarılı ip, üç pençe izi, ipinden sallanan bez fare."""
    p = Piece("trinket_cat_scratcher", smooth=45)
    low, high, half = 1.62, 2.52, 0.205
    p.add(plate(smooth_outline([(-half - 0.05, low - 0.05), (0, low - 0.075), (half + 0.05, low - 0.05), (half + 0.055, (low + high) / 2), (half + 0.05, high + 0.03), (0, high + 0.11), (-half - 0.05, high + 0.03), (-half - 0.055, (low + high) / 2)], 3), 0.030, 0.010, (0, 0.012, 0), centre=(0, MID)), "wood", "matte")
    _block(p, 0, high - 0.05, 0.30, 0.10)
    _block(p, 0, low + 0.08, 0.30, 0.10)
    rows, dice = 17, random.Random(3)
    step = (high - low - 0.02) / rows
    for k in range(rows):
        z = low + 0.02 + step * (k + 0.5)
        p.add(tube([(-half, -0.020, z), (-half * 0.4, -0.036, z), (half * 0.4, -0.036, z), (half, -0.020, z)], step * 0.56, 6), "wood_light", "matte", lift=dice.uniform(-0.06, 0.06))
    for k in range(3):  # pençe izi
        x = -0.075 + 0.075 * k
        p.add(wire([(x + 0.050, -0.056, 2.300 - 0.02 * k), (x + 0.018, -0.068, 2.18), (x - 0.012, -0.068, 2.06), (x - 0.052, -0.060, 1.93 - 0.03 * k)], [0.003, 0.0115, 0.0105, 0.003], 5, 3), "wood_dark", "matte", lift=-0.12)
        for i in range(4):  # kalkmış ipler
            z = 2.23 - 0.085 * i - 0.02 * k
            side = 1 if (i + k) % 2 else -1
            foot = x + 0.030 - 0.022 * i
            p.add(wire([(foot, -0.055, z), (foot + side * 0.020, -0.082, z + 0.010), (foot + side * 0.034, -0.092, z - 0.014)], [0.0065, 0.0035], 4, 2), "wood_light", "matte", lift=0.14)
    # Bez fare
    x, z, y = 0.140, 1.700, -0.105
    p.add(wire([(0.0, -0.030, high + 0.045), (0.09, -0.075, high - 0.02), (0.135, -0.098, 2.25), (x, y, z + 0.085)], 0.0042, 4, 5), "cream", "matte")
    p.add(orb((0.018, 0.012, 0.018), (0, -0.026, high + 0.045), 7, 4), "iron", "matte", lift=0.14)
    p.add(turned([(0, 0.090), (0.024, 0.078), (0.042, 0.040), (0.044, 0.0), (0.030, -0.045), (0.010, -0.072), (0, -0.076)], 11, (x, y, z)), CLOTH, "matte", lift=0.02)
    p.add(orb(0.0085, (x, y, z - 0.076), 6, 4), "pink", "matte", lift=0.12)
    for s in (-1, 1):
        p.add(placed(orb((0.021, 0.007, 0.021), (0, 0, 0), 9, 4), (x + s * 0.034, y - 0.010, z - 0.028), (0.2, 0, s * 0.5)), THREAD, "matte", lift=0.06)
        p.add(orb(0.0052, (x + s * 0.014, y - 0.026, z - 0.044), 5, 3), "black", "glaze", lift=0.1)
    return finish([p], floor=False, reach=0.10)


# --- 2. Kaz çiftliği ---

def _goose(p, at, size, tilt):
    """Kanadını kaldırmış, sağa uçan tahta kaz."""
    put = lambda shape: placed(shape, at, (0, tilt, 0), size)
    wing = smooth_outline([(0.10, 0.02), (0.08, 0.20), (-0.02, 0.38), (-0.17, 0.50), (-0.20, 0.40), (-0.27, 0.36), (-0.255, 0.27), (-0.32, 0.22), (-0.285, 0.14), (-0.33, 0.07), (-0.22, 0.01)], 2)
    p.add(put(placed(domed(wing, 0.012, 0.012, (-0.10, 0.18), (1.0, 0.86)), (0.14, 0.030, 0.02), (0, 0.24, 0))), "stone", "matte", lift=-0.04)
    p.add(put(wire([(-0.50, -0.035, 0.075), (-0.34, -0.040, 0.030), (-0.06, -0.046, -0.010), (0.15, -0.046, 0.020), (0.30, -0.044, 0.075), (0.41, -0.044, 0.105)], [0.014, 0.075, 0.112, 0.085, 0.038, 0.034], 10, 3)), "white", "matte", lift=0.0)
    p.add(put(placed(wire([(-0.45, -0.035, 0.066), (-0.56, -0.035, 0.105), (-0.60, -0.035, 0.118)], [0.030, 0.034, 0.014], 6, 2), (0, 0, 0))), "stone", "matte", lift=0.04)
    p.add(put(orb((0.056, 0.046, 0.047), (0.430, -0.044, 0.112), 10, 6)), "white", "matte", lift=0.04)
    p.add(put(wire([(0.465, -0.044, 0.106), (0.52, -0.044, 0.096), (0.565, -0.044, 0.090)], [0.028, 0.020, 0.008], 7, 2)), "orange", "matte", lift=0.04)
    p.add(put(orb(0.0105, (0.448, -0.087, 0.124), 6, 4)), "black", "glaze", lift=0.1)
    p.add(put(placed(band([(0.036, -0.016), (0.048, -0.014), (0.048, 0.014), (0.036, 0.016)], 12), (0.262, -0.044, 0.062), (0, HALF - 0.35, 0))), "blue", "matte", lift=0.06)
    near = [(x * 1.02, z) for x, z in wing]
    p.add(put(placed(domed(near, 0.022, 0.020, (-0.10, 0.18), (1.0, 0.90, 0.62)), (0.0, -0.106, 0.030), (0, -0.10, 0))), "white", "matte", lift=0.03)
    for k, (a, b) in enumerate((((-0.02, 0.30), (-0.15, 0.40)), ((-0.05, 0.21), (-0.21, 0.29)), ((-0.06, 0.12), (-0.25, 0.17)))):
        p.add(put(placed(wire([(a[0], -0.147, a[1]), ((a[0] + b[0]) / 2, -0.145, (a[1] + b[1]) / 2 - 0.012), (b[0], -0.134, b[1])], [0.005, 0.010, 0.004], 4, 2), (0, 0, 0.030), (0, -0.10, 0))), "stone", "matte", lift=0.0)


def flying_geese():
    p = Piece("trinket_flying_geese", smooth=55)
    for x, z, size, tilt in ((-0.205, 1.750, 0.43, -0.22), (0.100, 2.105, 0.36, -0.26), (0.290, 2.400, 0.29, -0.30)):
        _goose(p, (x, 0, z), size, tilt)
        p.add(tube([(x - 0.06 * size, BRICK, z), (x - 0.06 * size, -0.02, z)], 0.018, 6), "wood_dark", "matte")
    return finish([p], floor=False, reach=0.08)


def straw_wreath():
    """Saman çelenk: kurdele sarılı, papatyalı, başaklı."""
    p, z = Piece("trinket_straw_wreath", smooth=50), 2.02
    dice = random.Random(8)
    straw = lambda v, t, w: 0.30 + 0.34 * t + 0.10 * sin(atan2(v.z - z, v.x) * 40 + v.y * 90)
    p.add(placed(ring(0.250, 0.062, (0, 0, 0), 24, tube_sides=8), (0, -0.045, z), FACE), "yellow", "matte", lift=-0.10, tones=straw)
    for k in range(26):  # dışarı fırlamış saplar
        a = 2 * pi * k / 26 + dice.uniform(-0.1, 0.1)
        r, out = 0.290 + dice.uniform(-0.05, 0.015), dice.uniform(0.045, 0.085)
        slip = dice.choice((-1, 1)) * 0.22
        a0 = Vector((cos(a) * r, -0.060 - dice.uniform(0, 0.03), z + sin(a) * r))
        a1 = Vector((cos(a + slip) * (r + out), -0.060 - dice.uniform(0, 0.03), z + sin(a + slip) * (r + out)))
        p.add(tube([a0, a1], [0.0055, 0.0030], 4), "yellow", "matte", lift=dice.uniform(-0.16, 0.0))
    for k in range(5):  # kurdele sarımları
        a = HALF + 2 * pi * (k + 0.5) / 5 + 0.62
        at = (cos(a) * 0.250, -0.045, z + sin(a) * 0.250)
        p.add(placed(band([(0.061, -0.024), (0.069, -0.021), (0.069, 0.021), (0.061, 0.024)], 12), at, (0, -a, 0)), "blue", "matte", lift=0.04)
    p.add(wire([(-0.060, -0.05, z + 0.300), (-0.020, -0.045, z + 0.400), (0.020, -0.045, z + 0.400), (0.060, -0.05, z + 0.300)], 0.0090, 6, 3), "blue", "matte", lift=0.04)
    _nail(p, 0, z + 0.395, 0.060)
    _bow(p, (0.0, -0.118, z - 0.255), 1.55, "blue", 0.150)
    for k, (a, r) in enumerate(((3.55, 0.255), (3.98, 0.232), (4.10, 0.285), (5.40, 0.262), (5.78, 0.240), (0.62, 0.255))):  # papatyalar
        at, big = Vector((cos(a) * r, -0.112, z + sin(a) * r)), 0.052 - 0.006 * (k % 3)
        lean = (HALF + 0.10 * sin(k * 2.0), 0, 0.16 * cos(k * 3.0))
        petals = joined([placed(orb((big * 0.46, big * 0.20, 0.006), (big * 0.62, 0, 0), 5, 3), (0, 0, 0), (0, -0.16, 2 * pi * i / 8)) for i in range(8)])
        p.add(placed(petals, tuple(at), lean), "white", "matte", lift=0.08)
        p.add(placed(orb((big * 0.32, big * 0.32, 0.012), (0, 0, 0.005), 8, 4), tuple(at), lean), "yellow", "matte", lift=0.0)
    for s in (-1, 1):  # başaklar
        for k in range(2):
            root = Vector((s * 0.035, -0.095, z - 0.265))
            tip = root + Vector((s * (0.145 + 0.045 * k), -0.012, -0.105 + 0.075 * k))
            p.add(tube([root, tip], 0.0045, 4), "yellow", "matte", lift=-0.10)
            way = (tip - root).normalized()
            side = Vector((-way.z, 0, way.x))
            p.add(joined([placed(orb((0.0105, 0.0095, 0.020), (0, 0, 0), 5, 4), tuple(tip + way * (0.017 * i) + side * 0.0100 * q), (0, atan2(way.x, way.z) + q * 0.35, 0)) for i in range(4) for q in (-1, 1)] + [orb(0.011, tuple(tip + way * 0.078), 5, 4)]), "yellow", "matte", lift=0.02)
    return finish([p], floor=False, reach=0.10)


# --- 3. Saat Kulesi ---

def cuckoo():
    """Guguklu saat: kapısından kuş bakıyor, iki kozalağı ayrı boyda sarkıyor."""
    p = Piece("trinket_cuckoo", smooth=42)
    z0, half, front = 1.95, 0.170, -0.150
    house = [(-half, z0), (half, z0), (half, z0 + 0.235), (0, z0 + 0.430), (-half, z0 + 0.235)]
    p.add(plate(house, 0.150 + BRICK, 0.008, (0, BRICK, 0), centre=(0, z0 + 0.19)), "wood_dark", "matte", lift=0.03)
    for s in (-1, 1):  # dam: yanlardan taşan kalın tahta
        lean = atan2(0.195, half)
        p.add(placed(box((0.290, 0.205 + BRICK, 0.024), (0, 0, 0), 0.007), (s * 0.106, (BRICK - 0.205) / 2, z0 + 0.342), (0, s * lean, 0)), "wood", "matte", lift=-0.02)
        for k in range(3):  # kiremit sıraları
            q = 0.045 + 0.075 * k
            p.add(tube([(s * q, -0.198, z0 + 0.4655 - q * 1.147), (s * q, 0.03, z0 + 0.4655 - q * 1.147)], 0.0080, 5), "wood", "matte", lift=0.10)
        # oyma yapraklar
        for k in range(3):
            root = Vector((s * (0.030 + 0.070 * k), -0.208, z0 + 0.432 - 0.080 * k))
            leaf = smooth_outline([(0, 0), (0.030, 0.022), (0.056, 0.018), (0.090, 0.0), (0.056, -0.018), (0.030, -0.022)], 2)
            p.add(placed(domed([(s * x, y) for x, y in leaf][::s], 0.006, 0.008, (s * 0.045, 0), (1.0, 0.7)), tuple(root), (0, s * (0.35 + 0.22 * k), 0)), "green", "matte", lift=0.02)
    p.add(joined([orb((0.017, 0.013, 0.017), (x, -0.214, z0 + 0.452 + h), 7, 5) for x, h in ((-0.018, 0), (0.018, 0.002), (0, 0.026))]), "ruby", "matte", lift=0.10)
    # Kadran
    dial = z0 + 0.112
    p.add(placed(turned([(0, 0), (0.092, 0), (0.092, 0.012), (0.080, 0.018), (0, 0.018)], 22), (0, front, dial), FACE), "cream", "matte", lift=0.08)
    p.add(placed(ring(0.090, 0.0085, (0, 0, 0.012), 22, tube_sides=6), (0, front, dial), FACE), "wood", "matte", lift=0.10)
    for k in range(12):
        a = pi * k / 6
        p.add(placed(box((0.0065, 0.004, 0.017 if k % 3 == 0 else 0.009), (0, 0, 0.066), 0), (0, front - 0.019, dial), (0, a, 0)), "black", "matte")
    for long, a, w in ((0.046, 1.35, 0.0105), (0.064, -0.62, 0.0080)):
        p.add(placed(plate([(-w * 0.5, -0.010), (w * 0.5, -0.010), (w, long * 0.62), (0, long), (-w, long * 0.62)], 0.004, 0.001, centre=(0, long / 2)), (0, front - 0.021, dial), (0, a, 0)), "black", "matte", lift=0.05)
    p.add(orb((0.0085, 0.006, 0.0085), (0, front - 0.026, dial), 7, 4), "copper", "matte", lift=0.1)
    # Kuşun kapısı
    door = z0 + 0.292
    arch = [(-0.042, -0.040), (0.042, -0.040), (0.042, 0.016), (0.030, 0.040), (0, 0.052), (-0.030, 0.040), (-0.042, 0.016)]
    p.add(plate([(x, door + y) for x, y in arch], 0.006, 0.001, (0, front + 0.002, 0), centre=(0, door)), "black", "matte", lift=-0.15)
    for s in (-1, 1):
        leaf = [(0, -0.040), (0.040, -0.040), (0.040, 0.048), (0.012, 0.040), (0, 0.016)] if s > 0 else [(0, -0.040), (0, 0.016), (-0.012, 0.040), (-0.040, 0.048), (-0.040, -0.040)]
        p.add(placed(plate(leaf, 0.007, 0.002, centre=(s * 0.02, 0)), (s * 0.080, front - 0.034, door), (0, 0, s * 1.05)), "wood", "matte", lift=0.10)
    p.add(orb((0.026, 0.034, 0.024), (0, front - 0.034, door - 0.012), 9, 6), "blue", "matte", lift=0.06)
    p.add(orb(0.021, (0, front - 0.062, door + 0.012), 9, 6), "blue", "matte", lift=0.12)
    p.add(wire([(0, front - 0.078, door + 0.010), (0, front - 0.092, door + 0.006), (0, front - 0.106, door + 0.004)], [0.009, 0.006, 0.002], 6, 2), "orange", "matte", lift=0.1)
    for s in (-1, 1):
        p.add(orb(0.0042, (s * 0.0125, front - 0.078, door + 0.018), 5, 3), "black", "glaze", lift=0.1)
    # Kozalaklar ve sarkaç
    for x, low in ((-0.085, 0.300), (0.085, 0.190)):
        p.add(tube([(x, -0.075, z0 + 0.01), (x, -0.075, z0 - low + 0.055)], 0.0050, 4), "copper", "matte", lift=-0.05)
        cone = Vector((x, -0.075, z0 - low))
        p.add(orb((0.026, 0.026, 0.056), tuple(cone), 8, 6), "wood_dark", "matte")
        p.add(joined([placed(orb((0.0115, 0.006, 0.0125), (0, -0.025 * (1 - ((k - 9) / 10.5) ** 2) ** 0.5, 0), 5, 3), tuple(cone + Vector((0, 0, -0.0056 * (k - 9)))), (0.35, 0, k * 2.4)) for k in range(19)]), "wood_dark", "matte", lift=0.16)
    swing = lambda shape: placed(shape, (0.0, -0.090, z0), (0, 0.16, 0))
    p.add(swing(tube([(0, 0, 0.01), (0, 0, -0.165)], 0.0055, 5)), "wood", "matte")
    p.add(swing(placed(domed(smooth_outline([(0, 0.050), (0.040, 0.012), (0.034, -0.026), (0, -0.056), (-0.034, -0.026), (-0.040, 0.012)], 2), 0.010, 0.008, (0, 0), (1.0, 0.7)), (0, 0.004, -0.175))), "wood", "matte", lift=0.12)
    return finish([p], floor=False, reach=0.09)


def wooden_gears():
    """Birbirine geçmiş üç tahta dişli ve kolu; ortancasını fare durdurmuş."""
    p = Piece("trinket_wooden_gears", smooth=35)
    for x, z, r, teeth, color, turn, holes in ((-0.150, 1.900, 0.255, 16, "wood", 0.0, 5), (0.224, 2.180, 0.172, 11, "wood_light", 0.0, 4), (0.012, 2.426, 0.112, 7, "wood_dark", 0.0, 3)):
        tooth = 0.040
        put = lambda shape: placed(shape, (x, 0, z), (0, turn, 0))
        _block(p, x, z, 0.08, 0.08)
        p.add(put(plate(gear_shape(teeth, r, tooth), 0.040, 0.008, (0, 0.0, 0))), color, "matte", lift=0.0)
        p.add(placed(band([(r * 0.70, 0.036), (r * 0.84, 0.036), (r * 0.82, 0.050), (r * 0.72, 0.050)], 24), (x, 0, z), FACE), color, "matte", lift=0.08)
        for k in range(holes):  # oyuklar koyudur
            a = 2 * pi * (k + 0.5) / holes
            c = (sin(a) * r * 0.44, cos(a) * r * 0.44)
            p.add(put(plate(circle(r * (0.185 if holes > 3 else 0.17), 12, c), 0.0035, 0.001, (0, -0.0385, 0), centre=c)), "black", "matte", lift=-0.08)
        p.add(placed(turned([(r * 0.20, 0.036), (r * 0.18, 0.058), (0.024, 0.062), (0.022, 0.072), (0, 0.074)], 12), (x, 0, z), FACE), "copper" if holes == 4 else "wood_dark", "matte", lift=0.08)
    # Kol
    p.add(wire([(-0.150, -0.070, 1.900), (-0.150, -0.100, 1.900), (-0.205, -0.104, 1.822), (-0.262, -0.104, 1.742)], [0.012, 0.012, 0.011], 7, 3), "iron", "matte", lift=0.06)
    p.add(placed(turned([(0, 0), (0.013, 0.0), (0.018, 0.014), (0.022, 0.050), (0.018, 0.080), (0, 0.088)], 10), (-0.262, -0.098, 1.742), FACE), "wood_light", "matte", lift=0.06)
    # Dişlinin üstünde oturan fare
    x, y, z = 0.244, -0.030, 2.407
    p.add(orb((0.042, 0.034, 0.046), (x, y, z), 10, 7), "stone", "matte", lift=0.0)
    p.add(orb((0.031, 0.030, 0.028), (x - 0.010, y - 0.012, z + 0.058), 10, 6), "stone", "matte", lift=0.08)
    p.add(wire([(x - 0.012, y - 0.034, z + 0.056), (x - 0.016, y - 0.052, z + 0.050)], [0.014, 0.006], 6, 1), "stone", "matte", lift=0.10)
    p.add(orb(0.0065, (x - 0.017, y - 0.056, z + 0.050), 5, 3), "pink", "matte", lift=0.12)
    for s in (-1, 1):
        p.add(placed(orb((0.021, 0.006, 0.021), (0, 0, 0), 9, 4), (x - 0.010 + s * 0.030, y - 0.002, z + 0.084), (0, 0, s * 0.35)), "pink", "matte", lift=0.0)
        p.add(orb(0.0046, (x - 0.012 + s * 0.014, y - 0.037, z + 0.066), 5, 3), "black", "glaze", lift=0.1)
        p.add(orb((0.012, 0.020, 0.008), (x + s * 0.022, y - 0.028, z - 0.040), 6, 4), "pink", "matte", lift=0.06)
    p.add(wire([(x + 0.030, y + 0.010, z - 0.028), (x + 0.085, y, z - 0.040), (x + 0.110, y - 0.004, z - 0.100), (x + 0.090, y - 0.006, z - 0.150)], [0.0075, 0.006, 0.0035], 5, 3), "pink", "matte", lift=0.0)
    return finish([p], floor=False, reach=0.09)


# --- 4. Tablolar evi ---

def palette():
    """Ressamın paleti, arkasında çaprazlanmış iki koca fırça."""
    p, z = Piece("trinket_palette", smooth=50), 2.03
    paints = ("ruby", "orange", "yellow", "green", "teal", "blue", "purple")
    for s, paint in ((-1, "teal"), (1, "ruby")):
        way = Vector((s * 0.60, 0, 0.80))
        c = Vector((0.0, -0.018 - 0.012 * (s > 0), z + 0.015))
        a, b = c - way * 0.46, c + way * 0.34
        p.add(wire([a, a.lerp(b, 0.22), a.lerp(b, 0.75), b], [0.008, 0.016, 0.015, 0.011], 8, 2), "wood", "matte", lift=0.06)
        p.add(tube([b - way * 0.012, b + way * 0.062], [0.018, 0.022], 10), "copper", "matte", lift=0.0)
        tip = [b + way * q for q in (0.055, 0.100, 0.145, 0.190)]
        p.add(wire(tip[:3], [0.021, 0.027, 0.024], 9, 2), "leather", "matte", lift=0.02)
        p.add(wire(tip[1:], [0.028, 0.026, 0.004], 9, 3), paint, "matte", lift=0.06)
    _block(p, 0, z, 0.16, 0.16)
    shape = smooth_outline([(-0.300, 0.030), (-0.262, 0.160), (-0.120, 0.232), (0.060, 0.236), (0.220, 0.165), (0.292, 0.030), (0.262, -0.115), (0.140, -0.200), (0.030, -0.188), (-0.020, -0.120), (-0.092, -0.092), (-0.205, -0.118), (-0.280, -0.070)], 3)
    p.add(plate([(x, z + y) for x, y in shape], 0.020, 0.006, (0, -0.036, 0), centre=(0, z + 0.05)), "wood_light", "matte", lift=0.0)
    hole = circle(0.034, 14, (0.150, z - 0.105), 1.15)
    p.add(plate(hole, 0.003, 0.001, (0, -0.0550, 0), centre=(0.150, z - 0.105)), "black", "matte", lift=-0.10)
    p.add(placed(ring(0.036, 0.0055, (0, 0, 0), 16, tube_sides=5, squash=(1, 1.15)), (0.150, -0.0565, z - 0.105), FACE), "wood", "matte", lift=0.10)
    dice = random.Random(12)
    for k, color in enumerate(paints):  # boya öbekleri
        a = 2.95 - 0.44 * k
        c = (cos(a) * 0.218, z + 0.050 + sin(a) * 0.128)
        r = 0.036 + 0.006 * (k % 2)
        blob = [(c[0] + cos(b) * r * (1 + 0.16 * sin(b * 3 + k)), c[1] + sin(b) * r * (1 + 0.16 * sin(b * 3 + k))) for b in (2 * pi * i / 12 for i in range(12))]
        p.add(placed(domed(blob, 0.006, 0.016, c, (0.96, 0.70, 0.35)), (0, -0.0545, 0)), color, "glaze", lift=0.04)
    for x, y, color, w, turn in ((-0.050, 0.030, "purple", 0.075, 0.3), (0.040, 0.010, "orange", 0.060, -0.5), (-0.020, -0.035, "teal", 0.050, 0.9)):  # karıştırılmış yerler
        smear = smooth_outline([(-w, 0), (-w * 0.3, 0.018), (w, 0.010), (w * 0.8, -0.014), (-w * 0.2, -0.020)], 2)
        p.add(placed(plate(smear, 0.003, 0.001), (x, -0.0560, z + y), (0, turn, 0)), color, "glaze", lift=0.02 + dice.uniform(-0.05, 0.05))
    _nail(p, 0.150, z - 0.085, 0.080)
    return finish([p], floor=False, reach=0.09)


def smock():
    """Çiviye asılı ressam önlüğü ve beresi."""
    p, top = Piece("trinket_smock", smooth=55), 2.44
    _nail(p, 0, top + 0.02, 0.075)
    fold = lambda u, v: 0.026 * sin(u * 9 + 0.6) * (0.35 + v) + 0.012 * sin(u * 17 + v * 3)
    rows = []
    for v, half, z in ((0.0, 0.050, top), (0.06, 0.115, top - 0.035), (0.14, 0.170, top - 0.085), (0.40, 0.185, top - 0.30), (0.70, 0.225, top - 0.55), (1.0, 0.262, top - 0.79)):
        rows.append([(half * u, -0.040 - 0.050 * (1 - u * u) * (0.4 + 0.6 * v) - fold(u, v), z - 0.016 * (1 - u * u) * (v == 0) + 0.012 * sin(u * 11) * (v == 1)) for u in (-1, -0.75, -0.5, -0.25, 0, 0.25, 0.5, 0.75, 1)])
    linen = lambda v, t, w: 0.16 + 0.72 * t
    p.add(cloth(rows, (0, 0.030, 0)), "cream", "matte", lift=0.04, tones=linen)
    front = _touch(cloth(rows, (0, 0.030, 0)))
    for s in (-1, 1):  # kollar
        p.add(wire([(s * 0.140, -0.050, top - 0.075), (s * 0.215, -0.058, top - 0.18), (s * 0.252, -0.062, top - 0.36), (s * 0.262, -0.070, top - 0.53)], [0.050, 0.058, 0.052, 0.058], 10, 3, squash=0.72), "cream", "matte", lift=0.0)
        p.add(placed(band([(0.052, -0.018), (0.062, -0.018), (0.062, 0.018), (0.052, 0.018)], 12), (s * 0.262, -0.069, top - 0.520), (0.05, 0, 0), (1, 0.76, 1)), CLOTH, "matte", lift=0.04)
    # Yaka ve fular
    for s in (-1, 1):
        p.add(placed(orb((0.062, 0.018, 0.026), (s * 0.045, 0, 0), 9, 5), (0, -0.098, top - 0.050), (0, s * 0.55, 0)), CLOTH, "matte", lift=0.04)
    _bow(p, (0, -0.122, top - 0.095), 1.15, CLOTH, 0.11)
    # Cep, içinde fırça
    x, z = 0.095, top - 0.50
    y = front(x, z) - 0.004
    p.add(cloth([[(x - 0.062, y, z + 0.045), (x, y - 0.012, z + 0.040), (x + 0.062, y, z + 0.045)], [(x - 0.060, y - 0.004, z - 0.030), (x, y - 0.016, z - 0.032), (x + 0.060, y - 0.004, z - 0.030)], [(x - 0.040, y, z - 0.070), (x, y - 0.010, z - 0.078), (x + 0.040, y, z - 0.070)]], (0, 0.014, 0)), "cream", "matte", lift=-0.08)
    p.add(tube([(x - 0.012, y + 0.002, z - 0.01), (x - 0.028, y - 0.012, z + 0.120)], [0.007, 0.008], 6), "wood", "matte", lift=0.04)
    p.add(wire([(x - 0.028, y - 0.012, z + 0.118), (x - 0.031, y - 0.015, z + 0.145), (x - 0.034, y - 0.017, z + 0.175)], [0.010, 0.015, 0.003], 7, 2), "teal", "matte", lift=0.06)
    dice = random.Random(21)
    for k in range(13):  # boya lekeleri
        x, z = dice.uniform(-0.15, 0.17), dice.uniform(top - 0.72, top - 0.20)
        if abs(x - 0.09) < 0.08 and abs(z - top + 0.48) < 0.13:
            continue
        r = dice.uniform(0.015, 0.034)
        color = ("ruby", "orange", "yellow", "teal", "blue", "purple")[k % 6]
        p.add(orb((r, 0.0045, r * dice.uniform(0.8, 1.2)), (x, front(x, z) - 0.0010, z), 8, 4), color, "matte", lift=0.06)
        if r > 0.018:
            p.add(orb((r * 0.32, 0.004, r * 0.9), (x + r * 0.2, front(x, z - r) - 0.0010, z - r * 1.05), 6, 4), color, "matte", lift=0.06)
    # Bere
    hat = lambda shape: placed(shape, (0.018, -0.082, top + 0.055), (0.62, 0.16, 0))
    p.add(hat(turned([(0, -0.012), (0.085, -0.012), (0.098, 0.004), (0.150, 0.018), (0.158, 0.036), (0.120, 0.060), (0.040, 0.070), (0, 0.068)], 18)), CLOTH, "matte", lift=0.02)
    p.add(hat(tube([(0, 0, 0.064), (0.004, 0, 0.082), (0.012, 0, 0.096)], [0.009, 0.007, 0.006], 6)), CLOTH, "matte", lift=0.14)
    return finish([p], floor=False, reach=0.11)


# --- 5. Opera ---

def _slipper(p, put):
    """Burnu aşağıda asılı bale pabucu; başlangıç topuğun üstüdür."""
    p.add(put(wire([(0, 0.004, 0.018), (0, 0.002, -0.050), (0, -0.004, -0.130), (0, -0.008, -0.205), (0, -0.006, -0.262)], [0.034, 0.040, 0.043, 0.039, 0.021], 12, 3, squash=0.80)), "pink", "glaze", lift=-0.02)
    p.add(put(placed(orb((0.027, 0.012, 0.062), (0, 0, 0), 12, 6), (0, -0.030, -0.040), (0.06, 0, 0))), "ruby", "matte", lift=-0.20)
    p.add(put(placed(ring(0.031, 0.0058, (0, 0, 0), 16, tube_sides=5, squash=(1, 2.10)), (0, -0.034, -0.042), (HALF + 0.06, 0, 0))), "pink", "matte", lift=0.12)
    p.add(put(orb((0.026, 0.021, 0.018), (0, -0.007, -0.262), 9, 5)), "cream", "matte", lift=0.04)
    for s in (-1, 1):
        p.add(put(placed(orb((0.014, 0.005, 0.008), (s * 0.013, 0, 0), 7, 4), (0, -0.042, -0.112), (0, s * -0.4, 0))), "pink", "matte", lift=0.16)


def slippers():
    """Kurdelelerinden asılı bir çift bale pabucu."""
    p, top = Piece("trinket_slippers", smooth=55), 2.50
    _nail(p, 0, top, 0.075)
    for s, low, lean, out in ((-1, 0.36, 0.10, -0.050), (1, 0.45, -0.13, -0.062)):
        heel = Vector((s * 0.105, out, top - low))
        put = lambda shape: placed(shape, tuple(heel), (0, lean, -s * 0.35))
        _slipper(p, put)
        for q in (-1, 1):  # kurdele
            a, b = Vector((s * 0.010 + q * 0.008, -0.060, top + 0.004)), heel + Vector((q * 0.028, 0.0, 0.018))
            mid = a.lerp(b, 0.5) + Vector((q * 0.026, -0.018, 0))
            wide = 0.013
            rows = [[tuple(c + Vector((u * wide, 0.004 * u * q, 0))) for u in (-1, 1)] for c in (a, a.lerp(mid, 0.55) + Vector((q * 0.006, 0, 0)), mid, mid.lerp(b, 0.55) + Vector((q * 0.004, 0, 0)), b)]
            p.add(cloth(rows, (0, 0.005, 0)), "pink", "glaze", lift=0.02)
    _bow(p, (0, -0.086, top - 0.006), 1.75, "pink", 0.135)
    return finish([p], floor=False, reach=0.09)


def fan():
    """Açık yelpaze: kıvrımlı kumaşı, ip renginde kenarı, sapında püskülü."""
    p, foot, n = Piece("trinket_fan", smooth=40), 1.84, 15
    open_ = 1.18
    ray = lambda k, r, y: (sin(-open_ + 2 * open_ * k / n) * r, y, foot + cos(-open_ + 2 * open_ * k / n) * r)
    ridge = lambda k, r: -0.030 - (0.020 * r / 0.48 if k % 2 else 0.0)
    rings = ((0.215, 0.250, THREAD), (0.250, 0.425, CLOTH), (0.425, 0.455, THREAD), (0.455, 0.480, CLOTH))
    for low, high, color in rings:
        rows = [[ray(k, r * (1.0 if r < 0.47 else 1.0 + 0.012 * (k % 2)), ridge(k, r)) for k in range(n + 1)] for r in (high, low)]
        p.add(cloth(rows, (0, 0.006, 0)), color, "matte", tones=lambda v, t, w: 0.24 + 0.62 * t + 0.10 * (v.y < -0.04))
    for k in range(0, n + 1):  # çubuklar
        wide = 0.0105 if k in (0, n) else 0.0065
        p.add(tube([ray(k, 0.0, -0.030), ray(k, 0.222, ridge(k, 0.22) - 0.002)], [wide * 0.8, wide], 5, 0.5), "wood_dark", "matte", lift=0.08)
    for s in (0, n):  # dıştaki kalın çubuklar
        p.add(tube([ray(s, 0.0, -0.030), ray(s, 0.484, ridge(s, 0.48) - 0.004)], [0.010, 0.013], 6, 0.6), "wood", "matte", lift=0.06)
    for k in range(7):  # kumaşa işlenmiş çiçekler
        a, r = -open_ + 2 * open_ * (k + 0.5) / 7, 0.325 + 0.028 * (-1) ** k
        at = (sin(a) * r, -0.053, foot + cos(a) * r)
        p.add(joined([orb((0.0115, 0.0045, 0.0115), (at[0] + cos(b) * 0.0165, at[1], at[2] + sin(b) * 0.0165), 7, 4) for b in (HALF + 2 * pi * i / 5 for i in range(5))]), "cream", "matte", lift=0.10)
        p.add(orb((0.0085, 0.006, 0.0085), (at[0], at[1] - 0.001, at[2]), 6, 4), THREAD, "matte", lift=0.10)
    p.add(tube([(0, BRICK, foot), (0, -0.052, foot)], 0.012, 7), "iron", "matte")
    p.add(orb((0.022, 0.011, 0.022), (0, -0.054, foot), 9, 5), "copper", "matte", lift=0.10)
    p.add(wire([(0, -0.055, foot - 0.010), (0.012, -0.052, foot - 0.055), (-0.004, -0.050, foot - 0.100)], 0.0055, 5, 3), THREAD, "matte", lift=0.02)
    p.add(orb(0.0165, (-0.004, -0.050, foot - 0.112), 8, 5), THREAD, "matte", lift=0.10)
    p.add(turned([(0.012, -0.120), (0.020, -0.150), (0.026, -0.235), (0, -0.240)], 9, (-0.004, -0.050, foot), wave=lambda a, r, z, k: (r * (1 + 0.10 * cos(a * 4)), z)), THREAD, "matte", lift=0.0)
    _block(p, 0, foot + 0.30, 0.10, 0.10)
    return finish([p], floor=False, reach=0.09)


# --- 6. Korsan kalesi ---

def lifebuoy():
    """Can simidi: dört turuncu kuşak, çevresinde boğum boğum halat, kenarına yapışmış denizyıldızı."""
    p, z = Piece("trinket_lifebuoy", smooth=55), 2.06
    for k in range(4):
        a = pi / 4 + HALF * k
        arc = lambda b0, b1, n: [(cos(b0 + (b1 - b0) * i / n) * 0.290, -0.058, z + sin(b0 + (b1 - b0) * i / n) * 0.290) for i in range(n + 1)]
        p.add(tube(arc(a + 0.27, a + HALF - 0.27, 5), 0.0880, 10, 0.72), "white", "matte", lift=0.02)
        p.add(tube(arc(a - 0.27, a + 0.27, 3), 0.0905, 10, 0.72), "orange", "matte", lift=-0.04)
        for s in (-1, 1):  # kuşağın kenarındaki sicim
            b = a + s * 0.27
            p.add(placed(band([(0.0880, -0.010), (0.0965, -0.006), (0.0965, 0.006), (0.0880, 0.010)], 12), (cos(b) * 0.290, -0.058, z + sin(b) * 0.290), (0, -b, 0), (1.0, 0.74, 1.0)), "wood_light", "matte", lift=0.06)
        # kuşaktan kuşağa sarkan halat
        sag = [(cos(b) * r, -0.075 - 0.012 * (r > 0.40), z + sin(b) * r) for b, r in ((a + 0.02, 0.384), (a + 0.32, 0.405), (a + HALF / 2, 0.432), (a + HALF - 0.32, 0.405), (a + HALF - 0.02, 0.384))]
        p.add(wire(sag, 0.0115, 6, 3), "wood_light", "matte", lift=0.04)
        p.add(orb((0.022, 0.018, 0.022), (cos(a) * 0.388, -0.080, z + sin(a) * 0.388), 8, 5), "wood_light", "matte", lift=0.0)
    _nail(p, 0, z + 0.352, 0.135)
    # Denizyıldızı
    at = (0.205, -0.128, z - 0.205)
    for k in range(5):
        a = HALF + 2 * pi * k / 5 + 0.25
        p.add(wire([(at[0], at[1], at[2]), (at[0] + cos(a) * 0.040, at[1] - 0.004, at[2] + sin(a) * 0.040), (at[0] + cos(a + 0.12) * 0.082, at[1] + 0.012, at[2] + sin(a + 0.12) * 0.082)], [0.027, 0.020, 0.007], 7, 2), "ruby", "matte", lift=0.04)
        p.add(joined([orb(0.0048, (at[0] + cos(a) * q, at[1] - 0.021 + 0.10 * q, at[2] + sin(a) * q), 5, 3) for q in (0.018, 0.038, 0.056)]), "cream", "matte", lift=0.1)
    return finish([p], floor=False, reach=0.10)


def oars():
    """Halatla bağlanmış çapraz iki kürek; aralarında balık ağı ve mantar şamandıralar."""
    p, z = Piece("trinket_oars", smooth=48), 2.06
    for s in (-1, 1):
        way = Vector((s * 0.52, 0, 0.854))
        c = Vector((0, -0.026 - 0.020 * (s + 1), z))
        a, b = c - way * 0.50, c + way * 0.18
        p.add(tube([a, a.lerp(b, 0.5), b], [0.018, 0.0195, 0.021], 8), "wood", "matte", lift=0.04)
        p.add(tube([a + way * 0.005, a - way * 0.050], [0.026, 0.024], 8), "wood_dark", "matte", lift=0.04)
        turn = (0, atan2(way.x, way.z), 0)
        blade = smooth_outline([(-0.020, 0.0), (-0.055, 0.075), (-0.066, 0.20), (-0.060, 0.315), (0, 0.345), (0.060, 0.315), (0.066, 0.20), (0.055, 0.075), (0.020, 0.0)], 2)
        p.add(placed(domed(blade, 0.012, 0.012, (0, 0.17), (1.0, 0.92, 0.55)), tuple(b + Vector((0, 0.012, 0)) - way * 0.015), turn), "wood_light", "matte", lift=0.0)
        for low, high, color in ((0.115, 0.165, CLOTH), (0.205, 0.255, "white"), (0.290, 0.332, CLOTH)):  # boyalı şeritler
            w = lambda q: 0.068 - 0.030 * max((q - 0.29) / 0.05, 0) - 0.004 * (q < 0.18)
            p.add(placed(plate([(-w(low), low), (w(low), low), (w(high), high), (-w(high), high)], 0.0285, 0.007, centre=(0, 0.17)), tuple(b + Vector((0, 0.013, 0)) - way * 0.015), turn), color, "matte", lift=0.04)
        _block(p, s * 0.13, z + 0.21, 0.05, 0.05)
        _block(p, -s * 0.18, z - 0.29, 0.05, 0.05)
    # Bağ
    for k in range(4):
        p.add(placed(ring(0.050, 0.0105, (0, 0, 0.012 * (k - 1.5)), 14, tube_sides=5, squash=(1, 0.92)), (0, -0.046, z), (0.30 * (-1) ** k, 0.55 * (-1) ** k, 0)), "cream", "matte", lift=0.04)
    p.add(wire([(0.030, -0.095, z - 0.020), (0.060, -0.092, z - 0.090), (0.045, -0.088, z - 0.170)], [0.0105, 0.0100, 0.0095], 6, 3), "cream", "matte", lift=0.0)
    p.add(joined([tube([(0.045, -0.088, z - 0.165), (0.045 + 0.018 * q, -0.088, z - 0.215)], [0.0055, 0.0065], 4) for q in (-1, 0, 1)]), "cream", "matte", lift=0.06)
    # Ağ: iki küreğin sapları arasında
    left, right, low = Vector((-0.235, -0.020, z - 0.36)), Vector((0.235, -0.030, z - 0.36)), Vector((0, -0.055, z - 0.10))
    edge = lambda t, u: left.lerp(low, u).lerp(right.lerp(low, u), t) + Vector((0, -0.030 * sin(t * pi) * (1 - u), -0.115 * sin(t * pi) * (1 - u)))
    for i in range(6):
        p.add(tube([edge(t, u) for t, u in ((i / 6, 0.0), (min((i + 1.2) / 6 * 1.05, 1), 0.33), (min((i + 2.6) / 6 * 1.05, 1), 0.72))], 0.0040, 4), "teal", "matte", lift=0.0)
        p.add(tube([edge(t, u) for t, u in ((1 - i / 6, 0.0), (max(1 - (i + 1.2) / 6 * 1.05, 0), 0.33), (max(1 - (i + 2.6) / 6 * 1.05, 0), 0.72))], 0.0040, 4), "teal", "matte", lift=0.0)
    p.add(wire([edge(t / 6, 0.0) for t in range(7)], 0.0075, 6, 2), "cream", "matte", lift=0.0)
    for t in (0.18, 0.5, 0.82):
        p.add(orb((0.034, 0.026, 0.026), tuple(edge(t, 0.0) + Vector((0, -0.010, 0))), 9, 6), "orange", "matte", lift=0.0)
    return finish([p], floor=False, reach=0.09)


# --- 7. Buz şatosu ---

def skis():
    """Çapraz bir çift tahta kayak, batonları ve ponponlu bere."""
    p, z = Piece("trinket_skis", smooth=48), 2.05
    for s in (-1, 1):  # batonlar geride
        way = Vector((s * 0.66, 0, 0.751))
        c = Vector((0, -0.002, z + 0.02))
        a, b = c - way * 0.44, c + way * 0.47
        p.add(tube([a, b], 0.0085, 6), "wood_dark", "matte", lift=0.10)
        p.add(tube([b - way * 0.10, b], [0.0125, 0.0145], 7), "leather", "matte", lift=0.02)
        p.add(orb(0.0155, tuple(b), 7, 5), "leather", "matte", lift=0.10)
        side = Vector((way.z, 0, -way.x))
        foot = a + way * 0.075
        p.add(placed(ring(0.045, 0.0055, (0, 0, 0), 12, tube_sides=5), tuple(foot), (0.35, atan2(way.x, way.z), 0)), "leather", "matte", lift=0.06)
        p.add(joined([tube([foot, foot + side * 0.043 * q], 0.0035, 4) for q in (-1, 1)]), "leather", "matte")
    for s in (-1, 1):
        lean = s * 0.36
        depth = -0.020 - 0.024 * (s + 1) / 2
        put = lambda shape: placed(shape, (0, depth, z), (0, lean, 0))
        half = 0.043
        path = [(-0.50, 0.000), (-0.28, 0.0), (0.0, 0.0), (0.30, 0.0), (0.47, -0.004), (0.545, -0.026), (0.585, -0.060)]
        wide = [0.90, 1.0, 1.0, 1.0, 1.0, 0.72, 0.16]
        rows = [[(u * half * w, y - (0.006 if abs(u) < 0.5 else 0.0), h) for u in (-1, -0.86, 0.0, 0.86, 1)] for (h, y), w in reversed(list(zip(path, wide)))]
        p.add(put(cloth(rows, (0, 0.017, 0))), CLOTH, "matte", lift=0.04)
        for low, high in ((-0.41, -0.35), (0.33, 0.39)):
            p.add(put(plate([(-half * 1.02, low), (half * 1.02, low), (half * 1.02, high), (-half * 1.02, high)], 0.0125, 0.003, (0, 0.003, 0), centre=(0, (low + high) / 2))), THREAD, "matte", lift=0.06)
        # Bağlama: deri kayış ve topukluk
        p.add(put(box((0.074, 0.010, 0.170), (0, -0.010, -0.110), 0.004)), "wood_light", "matte", lift=0.04)
        p.add(put(wire([(-0.048, 0.006, -0.085), (-0.040, -0.040, -0.075), (0, -0.054, -0.070), (0.040, -0.040, -0.075), (0.048, 0.006, -0.085)], 0.0125, 6, 3, squash=0.6)), "leather", "matte", lift=0.06)
        p.add(put(orb((0.012, 0.007, 0.012), (0.012, -0.060, -0.072), 7, 4)), "iron", "matte", lift=0.18)
    p.add(tube([(0, BRICK, z + 0.02), (0, -0.075, z + 0.02)], 0.014, 7), "wood_dark", "matte")
    p.add(orb((0.024, 0.014, 0.024), (0, -0.076, z + 0.02), 9, 5), "wood_dark", "matte", lift=0.14)
    # Bir kayağın ucuna geçirilmiş bere
    tip = Vector((sin(0.36) * 0.50, -0.052, z + cos(0.36) * 0.50))
    hat = lambda shape: placed(shape, tuple(tip), (0.10, 0.42, 0))
    rib = lambda a, r, h, k: (r * (1 + 0.05 * cos(a * 9)), h)
    p.add(hat(turned([(0.082, -0.075), (0.093, -0.066), (0.095, -0.030), (0.086, -0.022)], 18, wave=rib)), "white", "matte", lift=0.06)
    p.add(hat(turned([(0.085, -0.028), (0.086, 0.010), (0.070, 0.058), (0.040, 0.088), (0, 0.098)], 16)), THREAD, "matte", lift=-0.10)
    p.add(hat(band([(0.0845, 0.004), (0.0885, 0.008), (0.0850, 0.026), (0.0800, 0.026)], 16)), CLOTH, "matte", lift=0.10)
    p.add(hat(joined([orb(0.017, (0.022 * cos(k * 2.4) * (1 - ((k - 6) / 7) ** 2) ** 0.5, 0.022 * sin(k * 2.4) * (1 - ((k - 6) / 7) ** 2) ** 0.5, 0.110 + 0.0045 * (k - 6)), 5, 3) for k in range(13)])), CLOTH, "matte", lift=0.16)
    return finish([p], floor=False, reach=0.09)


def snowshoes():
    """Bir çift örme kar ayakkabısı, aralarında ipiyle asılı eldivenler."""
    p, top = Piece("trinket_snowshoes", smooth=50), 2.44
    p.add(box((0.64, 0.030, 0.050), (0, -0.010, top), 0.008), "wood", "matte")
    for x in (-0.22, 0.22):
        _block(p, x, top, 0.07, 0.036)
    for s in (-1, 1):
        x = s * 0.215
        lean = -s * 0.06
        put = lambda shape: placed(shape, (x, -0.048, top - 0.400), (0, lean, 0))
        frame = smooth_outline([(0, 0.330), (0.085, 0.290), (0.118, 0.170), (0.104, 0.020), (0.060, -0.150), (0.018, -0.300), (0, -0.400), (-0.018, -0.300), (-0.060, -0.150), (-0.104, 0.020), (-0.118, 0.170), (-0.085, 0.290)], 2)
        p.add(put(tube([(q, 0, h) for q, h in frame], 0.0135, 7, closed=True)), "wood_light", "matte", lift=0.02)
        width = lambda h: 0.112 if h > 0.1 else 0.112 * max((h + 0.38) / 0.48, 0) ** 0.8
        for h in (0.215, 0.030):  # ara çıtalar
            p.add(put(tube([(-width(h), -0.004, h), (width(h), -0.004, h)], 0.0115, 6)), "wood", "matte", lift=0.04)
        for k in range(9):  # örgü
            h = 0.265 - 0.062 * k
            a, b = width(h), width(h - 0.10)
            if h < -0.20:
                break
            p.add(put(tube([(-a * 0.96, -0.002, h), (b * 0.96, -0.002, h - 0.105)], 0.0038, 4)), "leather", "matte", lift=0.14)
            p.add(put(tube([(a * 0.96, 0.002, h), (-b * 0.96, 0.002, h - 0.105)], 0.0038, 4)), "leather", "matte", lift=0.14)
        p.add(put(wire([(-0.050, -0.004, 0.110), (-0.034, -0.040, 0.118), (0.034, -0.040, 0.118), (0.050, -0.004, 0.110)], 0.0125, 6, 3, squash=0.6)), CLOTH, "matte", lift=0.06)
        p.add(put(placed(ring(0.018, 0.0060, (0, 0, 0), 10, tube_sides=5), (0, -0.0, 0.348), FACE)), "leather", "matte", lift=0.06)
        _nail(p, x + 0.348 * sin(lean), top - 0.035, 0.070)
    # Eldivenler
    _nail(p, 0, top + 0.004, 0.060)
    for s, low in ((-1, 0.30), (1, 0.38)):
        at = Vector((s * 0.047, -0.060, top - low))
        p.add(wire([(0, -0.056, top + 0.010), (s * 0.018, -0.060, top - 0.12), tuple(at + Vector((0, 0, 0.040)))], 0.0050, 5, 3), THREAD, "matte", lift=0.0)
        hand = lambda shape: placed(shape, tuple(at), (0, s * 0.10, 0))
        p.add(hand(turned([(0, 0.030), (0.030, 0.030), (0.036, 0.022), (0.036, -0.012), (0.030, -0.020)], 12, squash=(1, 0.66))), "white", "matte", lift=0.08)
        p.add(hand(turned([(0.030, -0.014), (0.042, -0.040), (0.046, -0.080), (0.038, -0.118), (0.018, -0.134), (0, -0.136)], 12, squash=(1, 0.60))), CLOTH, "matte", lift=0.02)
        p.add(hand(wire([(s * 0.030, 0, -0.045), (s * 0.056, 0, -0.062), (s * 0.062, 0, -0.092)], [0.017, 0.018, 0.010], 8, 2)), CLOTH, "matte", lift=0.02)
        p.add(hand(plate(heart(0.017, (0, -0.074)), 0.004, 0.0015, (0, -0.0265, 0), centre=(0, -0.074))), THREAD, "matte", lift=0.08)
    return finish([p], floor=False, reach=0.09)


# --- 8. Oyuncak şatosu ---

def kite():
    """Gülümseyen uçurtma; kuyruğundaki fiyonklar duvar boyunca kıvrılır."""
    p = Piece("trinket_kite", smooth=45)
    c = Vector((0.040, -0.030, 2.255))
    lean = 0.32
    put = lambda shape: placed(shape, tuple(c), (0, lean, 0))
    top, side, foot = 0.250, 0.215, -0.400
    corner = ((0, top), (side, 0), (0, foot), (-side, 0))
    for k, color in enumerate((CLOTH, "blue", "green", "orange")):
        a, b = corner[k], corner[(k + 1) % 4]
        rows = []
        for v in (0, 0.34, 0.67, 1.0):
            row = []
            for u in (0, 0.34, 0.67, 1.0):
                q = Vector((a[0], 0, a[1])).lerp(Vector((b[0], 0, b[1])), u) * v
                row.append((q.x, -0.012 - 0.022 * (1 - v) - 0.016 * sin(u * pi) * v * (1 - v) * 3, q.z))
            rows.append(row)
        p.add(put(cloth(rows, (0, 0.005, 0))), color, "matte", lift=0.0, tones=lambda v, t, w: 0.36 + 0.36 * t)
    for a, b in ((corner[0], corner[2]), (corner[3], corner[1])):  # çıtalar
        p.add(put(wire([(a[0], -0.012, a[1]), (0, -0.039, 0), (b[0], -0.012, b[1])], 0.0075, 6, 3)), "wood_light", "matte", lift=0.06)
    p.add(put(tube([(x, -0.013, z) for x, z in corner], 0.0085, 5, closed=True)), THREAD, "matte", lift=0.06)
    for s in (-1, 1):  # yüz
        p.add(put(orb((0.0165, 0.008, 0.024), (s * 0.052, -0.043, 0.055), 8, 5)), "black", "glaze", lift=0.06)
        p.add(put(orb((0.005, 0.004, 0.007), (s * 0.052 + 0.005, -0.050, 0.064), 5, 3)), "white", "glaze", lift=0.1)
        p.add(put(orb((0.020, 0.005, 0.013), (s * 0.092, -0.034, 0.010), 8, 4)), "pink", "matte", lift=0.06)
    p.add(put(wire([(-0.052, -0.042, 0.006), (-0.026, -0.046, -0.022), (0.0, -0.047, -0.030), (0.026, -0.046, -0.022), (0.052, -0.042, 0.006)], [0.004, 0.0075, 0.004], 6, 3)), "black", "matte", lift=0.0)
    # Kuyruk
    end = c + Vector((sin(lean) * foot, 0.012, cos(lean) * foot))
    tail = [end, end + Vector((-0.090, -0.004, -0.085)), end + Vector((0.030, -0.010, -0.170)), end + Vector((0.170, -0.006, -0.130)), end + Vector((0.300, -0.010, -0.200))]
    p.add(wire(tail, 0.0055, 5, 5), "cream", "matte", lift=0.0)
    for at, turn, color in ((tail[1], 0.9, THREAD), (tail[2], -0.2, "blue"), (tail[3], 0.3, "orange"), (tail[4], 0.7, CLOTH)):
        for s in (-1, 1):
            wing = [[(s * 0.004, 0, 0.008), (s * 0.004, 0, -0.008)], [(s * 0.030, -0.012, 0.024), (s * 0.030, -0.012, -0.024)], [(s * 0.056, -0.004, 0.030), (s * 0.056, -0.004, -0.030)]]
            p.add(placed(cloth(wing, (0, 0.006, 0)), tuple(at + Vector((0, -0.006, 0))), (0, turn, 0)), color, "matte", lift=0.06)
        p.add(orb(0.0125, tuple(at + Vector((0, -0.010, 0))), 7, 4), color, "matte", lift=0.10)
    p.add(tube([(c.x, BRICK, c.z), (c.x, -0.040, c.z)], 0.016, 6), "wood_dark", "matte")
    return finish([p], floor=False, reach=0.09)


def _pinwheel(p, at, size, colors, turn):
    x, y, z = at
    for k in range(4):
        a = turn + HALF * k
        ux, uz = cos(a), sin(a)
        vx, vz = -uz, ux
        spot = lambda u, v, out: (x + (ux * u + vx * v) * size, y - out * size, z + (uz * u + vz * v) * size)
        # Kâğıdın yarısı göbeğe kıvrılır.
        rows = [[spot(0.0, 0.0, 0.02), spot(0.02, 0.02, 0.05), spot(0.0, 0.03, 0.26)], [spot(0.45, 0.0, 0.0), spot(0.50, 0.34, 0.05), spot(0.26, 0.36, 0.30)], [spot(1.0, 0.0, 0.0), spot(0.98, 0.55, 0.04), spot(0.62, 0.66, 0.22)]]
        p.add(cloth(rows, (0, 0.004, 0)), colors[k % 2], "matte", lift=0.02, tones=lambda v, t, w: 0.34 + 0.42 * t)
    p.add(orb((0.13 * size, 0.09 * size, 0.13 * size), (x, y - 0.27 * size, z), 9, 5), "yellow", "matte", lift=0.10)


def pinwheels():
    """Duvardaki kalpli kaba dizilmiş üç rüzgârgülü."""
    p, low = Piece("trinket_pinwheels", smooth=45), 1.66
    for x, z, size, colors, turn, bend in ((-0.225, 2.290, 0.165, (CLOTH, "white"), 0.3, -0.03), (0.030, 2.520, 0.140, (THREAD, "blue"), 0.75, 0.0), (0.245, 2.215, 0.150, ("green", "white"), 0.05, 0.03)):
        p.add(wire([(x * 0.16, -0.060, low + 0.10), (x * 0.62 + bend, -0.070, (low + z) / 2 + 0.06), (x, -0.062, z)], 0.0085, 6, 4), "white", "matte", lift=0.04)
        _pinwheel(p, (x, -0.074, z), size, colors, turn)
    # Kap
    cup = [(0, 0.0), (0.060, 0.0), (0.070, 0.010), (0.092, 0.150), (0.100, 0.168), (0.106, 0.182), (0.096, 0.190), (0.086, 0.180), (0.078, 0.150), (0, 0.140)]
    p.add(turned(cup, 18, (0, -0.062, low), squash=(1.15, 0.80)), "blue", "glaze", lift=0.04)
    p.add(plate(heart(0.040, (0, low + 0.090)), 0.012, 0.004, (0, -0.124, 0), centre=(0, low + 0.090)), "white", "glaze", lift=0.06)
    _block(p, 0, low + 0.11, 0.12, 0.10)
    return finish([p], floor=False, reach=0.09)


# --- 9. Simyacı ---

def moons():
    """Dalın altına asılı ayın halleri ve yıldızlar."""
    p, top = Piece("trinket_moons", smooth=50), 2.46
    bough = [(-0.460, -0.020, top - 0.030), (-0.250, -0.032, top + 0.012), (0.0, -0.030, top - 0.006), (0.220, -0.036, top + 0.020), (0.455, -0.020, top - 0.004)]
    p.add(wire(bough, [0.013, 0.020, 0.018, 0.021, 0.012], 8, 4), "wood", "matte", lift=0.0)
    for x, z, a, b in ((-0.30, top + 0.004, -0.050, 0.075), (0.255, top + 0.022, 0.060, 0.070)):
        p.add(wire([(x, -0.034, z), (x + a * 0.6, -0.042, z + b * 0.6), (x + a, -0.040, z + b)], [0.011, 0.008, 0.004], 6, 2), "wood", "matte", lift=0.04)
        for s in (-1, 1):
            leaf = smooth_outline([(0, 0), (0.022, 0.014), (0.056, 0), (0.022, -0.014)], 2)
            p.add(placed(domed(leaf, 0.004, 0.005, (0.026, 0), (1.0, 0.6)), (x + a, -0.040, z + b), (0, -HALF + s * 0.75, 0)), "green", "matte", lift=0.04)
    for x in (-0.23, 0.23):
        _block(p, x, top + 0.004, 0.05, 0.05)
        p.add(ring(0.026, 0.0060, (x, -0.034, top + 0.008), 10, (0, HALF, 0), 5), "leather", "matte", lift=0.06)
    line = lambda t: top - 0.004 + 0.020 * sin(t * 6)
    for k, (x, long, r) in enumerate(((-0.385, 0.215, 0.068), (-0.205, 0.330, 0.082), (0.0, 0.400, 0.104), (0.205, 0.330, 0.082), (0.385, 0.215, 0.068))):
        z = top - long
        p.add(tube([(x, -0.034, line(x)), (x, -0.036, z + r * 0.94)], 0.0036, 4), THREAD, "matte", lift=0.0)
        shape = circle(r, 24, (x, z))
        p.add(plate(shape, 0.016, 0.005, (0, -0.028, 0), centre=(x, z)), "blue_dark" if k != 2 else "cream", "matte", lift=0.0)
        if k == 2:  # dolunay: uyuyan yüzü ve çukurları
            p.add(placed(domed(circle(r * 0.94, 22, (x, z)), 0.002, 0.012, (x, z), (1.0, 0.8, 0.45)), (0, -0.043, 0)), "yellow", "matte", lift=0.12)
            for s in (-1, 1):
                p.add(wire([(x + s * 0.052, -0.0555, z + 0.018), (x + s * 0.034, -0.0580, z + 0.006), (x + s * 0.016, -0.0590, z + 0.016)], 0.0045, 5, 3), "wood_dark", "matte")
                p.add(orb((0.0145, 0.004, 0.0095), (x + s * 0.058, -0.0530, z - 0.016), 7, 4), "pink", "matte", lift=0.04)
            p.add(wire([(x - 0.020, -0.0580, z - 0.030), (x, -0.0590, z - 0.040), (x + 0.020, -0.0580, z - 0.030)], 0.0042, 5, 3), "wood_dark", "matte")
        else:
            s = -1 if k < 2 else 1   # aydınlık yanı dolunaya bakmaz
            thin = 0.45 if k in (0, 4) else 0.0
            rim = [(x + s * cos(a) * r * 0.90, z + sin(a) * r * 0.90) for a in (-HALF + pi * i / 12 for i in range(13))]
            inner = [(x + s * cos(a) * r * 0.90 * thin * 1.35, z + sin(a) * r * 0.90) for a in (HALF - pi * i / 12 for i in range(1, 12))]
            lit = rim + inner
            if s < 0:
                lit = lit[::-1]
            p.add(plate(lit, 0.006, 0.002, (0, -0.0435, 0), centre=(x + s * r * (0.72 if thin else 0.4), z)), "yellow", "matte", lift=0.10)
        # Altında küçük yıldız
        low = z - r - 0.070 - 0.02 * (k % 2)
        p.add(tube([(x, -0.036, z - r * 0.96), (x, -0.036, low + 0.018)], 0.0030, 4), THREAD, "matte")
        star = [(x + sin(pi * i / 5) * (0.030 if i % 2 == 0 else 0.0135), low + cos(pi * i / 5) * (0.030 if i % 2 == 0 else 0.0135)) for i in range(10)]
        p.add(plate(star, 0.010, 0.003, (0, -0.031, 0), centre=(x, low)), CLOTH, "matte", lift=0.12)
    return finish([p], floor=False, reach=0.08)


def _front(shape):
    """Tornanın yalnız odaya bakan yarısı; arkası duvarın içinde kalırdı. Halkaların birbirine değen kapakları da çıkar."""
    verts, faces = shape[:2]
    keep = [f for f in faces if len(f) <= 4 and min(verts[i].y for i in f) < 0.0]
    used = sorted({i for f in keep for i in f})
    new = {i: n for n, i in enumerate(used)}
    return [verts[i] for i in used], [[new[i] for i in f] for f in keep]


def fungi():
    """Duvarın taşlarından biten renkli raf mantarları; aralarında bir salyangoz."""
    p = Piece("trinket_fungi", smooth=55)
    dice = random.Random(17)
    shelf = ((-0.150, 1.700, 0.180, "teal"), (0.130, 1.835, 0.155, "purple"), (-0.080, 1.985, 0.205, "teal"), (0.205, 2.110, 0.130, "orange"), (-0.215, 2.215, 0.120, "purple"), (0.045, 2.290, 0.165, "teal"), (0.180, 2.425, 0.090, "purple"), (-0.090, 2.475, 0.105, "orange"))
    for k, (x, z, r, color) in enumerate(shelf):
        # Yarısı duvarın içindedir; her tarafı ayrı tonda üç halka
        wavy = lambda a, q, h, j: (q * (1 + 0.05 * sin(a * 5 + k) * (q > r * 0.6)), h - 0.010 * (1 + sin(a * 3 + k * 2)) * (q > r * 0.6))
        half = lambda profile: _front(turned(profile, 16, squash=(1, 0.92), wave=wavy))
        put = lambda shape: placed(shape, (x, 0.030, z), (0.16, 0.10 * sin(k * 2.2), 0))
        color = {"purple": "amethyst"}.get(color, color)
        for low, high, h0, h1, tone in ((0.0, 0.42, 0.056, 0.050, -0.16), (0.42, 0.74, 0.050, 0.034, 0.02), (0.74, 1.0, 0.034, -0.004, 0.20)):
            p.add(put(half([(r * low, h0), (r * (low + high) / 2, (h0 + h1) / 2 + 0.004), (r * high, h1)])), color, "matte", lift=tone)
        p.add(put(half([(r, -0.004), (r * 1.012, -0.010), (r * 0.965, -0.019), (r * 0.55, -0.034), (0, -0.070)])), "cream", "matte", lift=0.04)
    for x, z, tall, r in ((0.262, 1.700, 0.105, 0.046), (0.315, 1.668, 0.065, 0.032), (-0.300, 2.030, 0.080, 0.038)):  # benekli küçükler
        root, tip = Vector((x, 0.020, z)), Vector((x + 0.018, -0.070, z + tall))
        p.add(wire([root, (x, -0.055, z + 0.010), tip], [0.015, 0.014, 0.011], 7, 3), "cream", "matte", lift=0.04)
        cap = lambda shape: placed(shape, tuple(tip), (0.22, 0.10, 0))
        p.add(cap(turned([(0, -0.006), (r * 0.8, -0.008), (r, -0.002), (r * 0.90, r * 0.36), (r * 0.50, r * 0.72), (0, r * 0.84)], 12)), "ruby", "matte", lift=0.02)
        for i in range(6):
            a, q = i * 2.4 + 0.8, (0.30 + 0.09 * i)
            h = r * (0.84 - 0.62 * q ** 1.8)
            p.add(cap(orb((r * 0.13, r * 0.13, r * 0.06), (cos(a) * r * q, sin(a) * r * q, h), 6, 3)), "white", "matte", lift=0.12)
    # Salyangoz
    at = Vector((-0.120, -0.095, 2.052))
    p.add(wire([at + Vector((0.050, 0, -0.008)), at + Vector((0.0, -0.004, -0.010)), at + Vector((-0.045, -0.006, -0.004)), at + Vector((-0.062, -0.006, 0.020))], [0.006, 0.014, 0.013, 0.012], 8, 3), "skin", "matte", lift=0.02)
    p.add(orb((0.034, 0.020, 0.034), tuple(at + Vector((0.004, 0, 0.030))), 11, 7), "orange", "matte", lift=-0.04)
    p.add(tube([at + Vector((0.004, -0.0195, 0.030)) + Vector((cos(b) * q, 0.0035 * (q / 0.012), sin(b) * q)) for b, q in ((0.9 * i, 0.003 + 0.0022 * i) for i in range(12))], 0.0030, 4), "wood_dark", "matte", lift=0.1)
    for s in (-1, 1):
        p.add(tube([at + Vector((-0.062, -0.006 + s * 0.006, 0.026)), at + Vector((-0.074, -0.006 + s * 0.013, 0.052))], 0.0028, 4), "skin", "matte")
        p.add(orb(0.0052, tuple(at + Vector((-0.075, -0.006 + s * 0.013, 0.055))), 6, 4), "black", "glaze", lift=0.1)
    return finish([p], floor=False, reach=0.09)


# --- 10. Ejderha ---

def _flame(size, at=(0, 0)):
    """Alev biçimi."""
    line = [(0, -0.50), (0.26, -0.40), (0.36, -0.14), (0.26, 0.12), (0.20, 0.02), (0.12, 0.28), (0.02, 0.56), (-0.06, 0.24), (-0.18, 0.06), (-0.24, 0.20), (-0.34, -0.10), (-0.26, -0.40)]
    return [(at[0] + x * size, at[1] + y * size) for x, y in smooth_outline(line, 2)]


def fire_buckets():
    """Çıtaya asılı üç yangın kovası; birinin dibi isli, birinden su damlıyor."""
    p, rail = Piece("trinket_fire_buckets", smooth=50), 2.36
    p.add(box((0.98, 0.032, 0.080), (0, -0.012, rail), 0.010), "wood", "matte")
    p.add(plate([(-0.13, rail + 0.040), (0.13, rail + 0.040), (0.10, rail + 0.120), (0, rail + 0.150), (-0.10, rail + 0.120)], 0.026, 0.006, (0, 0.002, 0), centre=(0, rail + 0.09)), "wood", "matte", lift=0.04)
    p.add(plate(_flame(0.095, (0, rail + 0.088)), 0.005, 0.0015, (0, -0.023, 0), centre=(0, rail + 0.07)), "orange", "matte", lift=0.08)
    for x in (-0.32, 0.32):
        _block(p, x, rail, 0.09, 0.07)
    for k, (x, drop, lean) in enumerate(((-0.325, 0.300, 0.05), (0.0, 0.330, -0.03), (0.325, 0.290, -0.08))):
        p.add(wire([(x, -0.020, rail - 0.008), (x, -0.095, rail - 0.028), (x, -0.112, rail + 0.006)], [0.011, 0.010, 0.008], 6, 3), "iron", "matte", lift=0.08)
        at = (x, -0.102, rail - 0.012)
        put = lambda shape: placed(shape, at, (0, lean, 0))
        z = -drop
        p.add(put(turned([(0, z - 0.100), (0.082, z - 0.100), (0.086, z - 0.092), (0.114, z + 0.098), (0.108, z + 0.100), (0.102, z + 0.060), (0, z + 0.060)], 18)), "ruby", "matte", lift=-0.06 if k != 1 else -0.10, tones=(lambda v, t, w: t) if k != 1 else (lambda v, t, w: t * min(max((v.z - (rail - drop - 0.11)) / 0.11, 0.15), 1.0)))
        p.add(put(band([(0.1105, z + 0.088), (0.1190, z + 0.092), (0.1190, z + 0.106), (0.1080, z + 0.108)], 18)), "iron", "matte", lift=0.06)
        p.add(put(band([(0.0840, z - 0.104), (0.0905, z - 0.102), (0.0920, z - 0.086), (0.0850, z - 0.084)], 18)), "iron", "matte", lift=0.0)
        p.add(put(turned([(0, z + 0.066), (0.102, z + 0.066), (0.102, z + 0.060)], 16)), "blue", "glaze", lift=0.10)
        p.add(put(wire([(-0.113, 0, z + 0.092), (-0.100, 0, z + 0.200), (0, 0, -0.004), (0.100, 0, z + 0.200), (0.113, 0, z + 0.092)], 0.0060, 6, 4)), "iron", "matte", lift=0.10)
        for s in (-1, 1):
            p.add(put(orb((0.010, 0.014, 0.014), (s * 0.114, 0, z + 0.094), 6, 4)), "iron", "matte", lift=0.12)
        sign = placed(plate(_flame(0.105), 0.004, 0.0015, (0, -0.0035, 0), centre=(0, -0.02)), (0, -0.1015, z - 0.004), (-0.145, 0, 0))
        p.add(put(sign), "white", "matte", lift=0.08)
    for k, z in enumerate((1.925, 1.840)):
        p.add(turned([(0, 0.022), (0.005, 0.008), (0.0095, -0.004), (0.006, -0.013), (0, -0.015)], 8, (0.352, -0.125, z)), "blue", "glaze", lift=0.24)
    return finish([p], floor=False, reach=0.11)


def dragon_sign():
    """Uyarı levhası: ateş püsküren ejderha. Kenarı ısırılmış, köşesi yanmış; altında pençe izli tahta."""
    p, z = Piece("trinket_dragon_sign", smooth=42), 2.180
    three = lambda r: [(sin(a) * q * r, z + cos(a) * q * r) for a, q in ((2 * pi * (k + t) / 3, w) for k in range(3) for t, w in ((-0.055, 0.93), (0.0, 0.985), (0.055, 0.93)))]
    p.add(plate(three(0.420), 0.026, 0.008, (0, 0.004, 0), centre=(0, z)), "black", "matte", lift=0.10)
    p.add(plate(three(0.345), 0.005, 0.002, (0, -0.0215, 0), centre=(0, z)), "yellow", "matte", lift=0.0)
    for x, h in ((0, 0.10), (-0.17, -0.12), (0.17, -0.12)):
        _block(p, x, z + h, 0.10, 0.09)
    # Ejderhanın başı yandan: boynuz, açık ağız; önünde alev
    head = smooth_outline([(-0.150, -0.120), (-0.165, -0.020), (-0.130, 0.055), (-0.185, 0.118), (-0.105, 0.098), (-0.060, 0.092), (-0.020, 0.060), (0.045, 0.040), (0.062, 0.012), (0.040, -0.006), (-0.022, -0.012), (-0.036, -0.030), (0.018, -0.054), (0.022, -0.076), (-0.030, -0.086), (-0.070, -0.082), (-0.078, -0.120)], 2)
    p.add(plate([(x - 0.010, z + y - 0.012) for x, y in head], 0.006, 0.002, (0, -0.0260, 0), centre=(-0.08, z - 0.02)), "black", "matte", lift=0.0)
    p.add(orb((0.0115, 0.004, 0.0115), (-0.066, -0.0325, z + 0.036), 7, 4), "yellow", "matte", lift=0.12)
    for k in range(3):  # sırtındaki dikenler
        y = z + 0.020 - 0.045 * k
        x = -0.166 - 0.004 * k + 0.004 * (k == 0)
        p.add(plate([(x + 0.012, y - 0.018), (x + 0.012, y + 0.018), (x - 0.026, y + 0.012)], 0.006, 0.0015, (0, -0.0240, 0), centre=(x, y)), "black", "matte")
    fire = lambda size: [(0.106 + (y + 0.05) * size * 0.92, z - 0.040 + x * size * 0.66) for x, y in _flame(1.0)][::-1]
    p.add(plate(fire(0.175), 0.005, 0.0015, (0, -0.0262, 0), centre=(0.10, z - 0.040)), "ruby", "matte", lift=0.10)
    p.add(plate(fire(0.095), 0.004, 0.0015, (0, -0.0305, 0), centre=(0.10, z - 0.040)), "orange", "matte", lift=0.10)
    for x, y in ((0, 0.335), (-0.292, -0.170)):
        p.add(orb((0.013, 0.008, 0.013), (x, -0.030, z + y), 8, 4), "iron", "matte", lift=0.16)
    # Yanmış köşe: kömürleşmiş ucunda kor
    corner = Vector((sin(2 * pi / 3) * 0.395, -0.022, z + cos(2 * pi / 3) * 0.395))
    dice = random.Random(6)
    for k in range(9):
        q = Vector((-dice.uniform(0.0, 0.075), -0.004, dice.uniform(-0.012, 0.055)))
        p.add(orb((0.021, 0.011, 0.018), tuple(corner + q), 6, 4), "black", "matte", lift=-0.10)
        if k % 3 == 0:
            p.add(orb((0.009, 0.006, 0.007), tuple(corner + q + Vector((-0.012, -0.009, 0.008))), 5, 3), "orange", "flame", lift=0.0)
    # Alttaki tahta
    plank = board(0.62, 0.130, 0.026, dice, 4, 0.008)
    p.add(placed(plank, (0.0, -0.030, 1.800), (HALF, 0.055, 0)), "wood", "matte", lift=0.0)
    for x in (-0.24, 0.24):
        _block(p, x, 1.800 - x * 0.055, 0.07, 0.07)
        p.add(orb((0.012, 0.008, 0.012), (x * 1.08, -0.033, 1.800 - x * 0.060), 7, 4), "iron", "matte", lift=0.16)
        p.add(wire([(x * 0.9, -0.018, 1.86), (x * 0.80, -0.020, 1.93), (x * 0.74, -0.012, 1.985)], 0.0060, 5, 2), "wood_light", "matte", lift=0.0)
    for k in range(3):
        x = -0.060 + 0.060 * k
        p.add(wire([(x + 0.030, -0.031, 1.856), (x + 0.006, -0.0335, 1.812), (x - 0.028, -0.031, 1.748)], [0.0022, 0.0085, 0.0022], 5, 3), "black", "matte", lift=-0.10)
    return finish([p], floor=False, reach=0.09)


CATALOG = {"decor": {
    "trinket_cat_perch": cat_perch, "trinket_cat_scratcher": cat_scratcher, "trinket_flying_geese": flying_geese, "trinket_straw_wreath": straw_wreath,
    "trinket_cuckoo": cuckoo, "trinket_wooden_gears": wooden_gears, "trinket_palette": palette, "trinket_smock": smock, "trinket_slippers": slippers, "trinket_fan": fan,
    "trinket_lifebuoy": lifebuoy, "trinket_oars": oars, "trinket_skis": skis, "trinket_snowshoes": snowshoes, "trinket_kite": kite, "trinket_pinwheels": pinwheels,
    "trinket_moons": moons, "trinket_fungi": fungi, "trinket_fire_buckets": fire_buckets, "trinket_dragon_sign": dragon_sign,
}}
