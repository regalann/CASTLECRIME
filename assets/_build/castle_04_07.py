"""Portreler Köşkü, Opera Şatosu, Korsan Kalesi ve Buz Şatosu: düzenekler ve süsler."""
import random
from math import cos, pi, sin

from castle_kit import HALF, disc
from props import _v
from shapes import Euler, Matrix, Part, Vector, ball, box, cylinder, lathe, ring, slab, tube


# --- 4. şato: Portreler Köşkü ---

def cloth_folded():
    p = Part("cloth_folded")
    for i in range(3):
        p.add(box((0.42 - 0.015 * i, 0.32 - 0.01 * i, 0.045), (0.004 * i, 0, 0.0235 + 0.044 * i), 0.018), "purple")
    p.add(box((0.05, 0.335, 0.142), (0.09, 0, 0.071), 0.004), "gold")
    return [p]


def candelabra_floor():
    """1,65 m'lik ayaklı şamdan. Alevler ayrı parçadır, gizlenirse söner."""
    p, f = Part("candelabra_floor"), Part("flames")
    p.add(lathe([(0.20, 0), (0.20, 0.03), (0.06, 0.09), (0.028, 0.18), (0.028, 0.70), (0.05, 0.74), (0.028, 0.78), (0.028, 1.30), (0.05, 1.34), (0, 1.36)], 10), "iron", "metal")
    for i in range(5):
        a = 2 * pi * i / 5
        x, y = cos(a) * 0.27, sin(a) * 0.27
        p.add(tube([(0, 0, 1.18), (x * 0.6, y * 0.6, 1.14), (x, y, 1.22), (x, y, 1.33)], 0.014, 5), "iron", "metal")
        p.add(lathe([(0.02, 0), (0.05, 0.02), (0.045, 0.03)], 8, (x, y, 1.32)), "iron", "metal")
        p.add(cylinder(0.024, 0.16, (x, y, 1.35), 8), "cream")
        f.add(lathe([(0, 0), (0.018, 0.024), (0, 0.08)], 6, (x, y, 1.515)), "yellow", "glow", flat=True)
    return [p, f]


def easel():
    """Üstünde yarım kalmış bir hırsız portresi olan şövale."""
    p = Part("easel")
    for s in (1, -1):
        p.add(tube([(s * 0.42, -0.22, 0), (s * 0.06, 0.02, 1.85)], 0.028, 4), "wood")
    p.add(tube([(0, 0.55, 0), (0, 0.04, 1.75)], 0.028, 4), "wood")
    p.add(box((0.86, 0.10, 0.05), (0, -0.15, 0.80), 0.01), "wood_dark")
    lean = (-0.13, 0, 0)
    p.add(box((0.76, 0.035, 0.92), (0, -0.11, 1.29), 0.006, lean), "white")
    p.add(ball((0.17, 0.02, 0.20), (0, -0.125, 1.37), 10, 6, lean), "skin", flat=True)
    p.add(box((0.36, 0.05, 0.08), (0, -0.125, 1.43), 0.01, lean), "black", flat=True)
    p.add(box((0.40, 0.035, 0.24), (0, -0.155, 1.05), 0.01, lean), "red", flat=True)
    for s in (1, -1):
        p.add(ball((0.03, 0.02, 0.03), (s * 0.07, -0.15, 1.43), 7, 5), "white", flat=True)
    p.add(box((0.26, 0.02, 0.05), (-0.18, -0.165, 1.62), 0.008, (-0.13, 0.25, 0)), "blue", flat=True)
    return [p]


# --- 5. şato: Opera Şatosu ---

def cello():
    p = Part("cello")
    body = [(-0.14, 0.12), (0.14, 0.12), (0.225, 0.22), (0.215, 0.38), (0.135, 0.48), (0.15, 0.58), (0.175, 0.68), (0.12, 0.80), (0.04, 0.84), (-0.04, 0.84), (-0.12, 0.80), (-0.175, 0.68), (-0.15, 0.58), (-0.135, 0.48), (-0.215, 0.38), (-0.225, 0.22)]
    p.add(slab(body, 0.15), "orange_dark")
    p.add(slab([(x * 0.86, 0.48 + (z - 0.48) * 0.88) for x, z in body], 0.17), "orange")
    p.add(box((0.05, 0.05, 0.62), (0, -0.095, 1.02), 0.01), "black")
    p.add(ball((0.045, 0.055, 0.045), (0, -0.09, 1.36), 8, 6), "wood_dark")
    for s in (1, -1):
        p.add(slab([(s * 0.07, 0.36), (s * 0.095, 0.38), (s * 0.075, 0.54), (s * 0.055, 0.52)][::s], 0.176), "black", flat=True)
        for z in (1.28, 1.33):
            p.add(cylinder(0.012, 0.09, (s * 0.02 - (0.09 if s < 0 else 0), -0.09, z), 5, (0, HALF, 0)), "black")
    p.add(box((0.16, 0.06, 0.05), (0, -0.10, 0.42), 0.01), "wood_light")
    for k in (-1.5, -0.5, 0.5, 1.5):
        p.add(box((0.004, 0.004, 1.02), (k * 0.011, -0.131, 0.82), 0), "white", flat=True)
    p.add(cylinder(0.012, 0.13, (0, 0, 0), 6), "steel", "metal")
    return [p]


def music_stand():
    p = Part("music_stand")
    for i in range(3):
        a = 2 * pi * i / 3 + HALF
        p.add(tube([(cos(a) * 0.28, sin(a) * 0.28, 0.012), (0, 0, 0.22)], 0.013, 5), "iron", "metal")
    p.add(cylinder(0.016, 0.98, (0, 0, 0.15), 6), "iron", "metal")
    p.add(box((0.52, 0.02, 0.36), (0, 0.02, 1.22), 0.006, (-0.35, 0, 0)), "iron", "metal")
    p.add(box((0.52, 0.07, 0.02), (0, -0.075, 1.05), 0.004), "iron", "metal")
    for s in (1, -1):
        p.add(box((0.21, 0.012, 0.28), (s * 0.108, -0.004, 1.215), 0.003, (-0.35, 0, s * 0.05)), "white", flat=True)
        for k in range(4):
            p.add(box((0.16, 0.006, 0.010), (s * 0.108, -0.012 + (k - 1.5) * 0.02, 1.215 + (k - 1.5) * 0.055), 0, (-0.35, 0, s * 0.05)), "black", flat=True)
    return [p]


def timpani():
    p = Part("timpani")
    p.add(lathe([(0.10, 0.18), (0.30, 0.28), (0.40, 0.50), (0.42, 0.74)], 16), "bronze", "metal")
    p.add(lathe([(0.445, 0.72), (0.445, 0.79), (0.42, 0.80)], 16), "steel", "metal")
    p.add(cylinder(0.415, 0.012, (0, 0, 0.79), 16), "cream", flat=True)
    for i in range(4):
        a = HALF * i + pi / 4
        p.add(tube([(cos(a) * 0.44, sin(a) * 0.44, 0.74), (cos(a) * 0.40, sin(a) * 0.40, 0.30), (cos(a) * 0.42, sin(a) * 0.42, 0)], 0.02, 5), "iron", "metal")
    for s in (1, -1):
        p.add(tube([(s * 0.05, -0.18, 0.83), (s * 0.22, 0.20, 0.825)], 0.011, 5), "wood_light")
        p.add(ball(0.038, (s * 0.22, 0.20, 0.838), 7, 5), "red")
    return [p]


# --- 6. şato: Korsan Kalesi ---

def biscuit():
    p = Part("biscuit")
    p.add(lathe([(0.058, 0), (0.062, 0.006), (0.058, 0.018), (0, 0.022)], 12), "wood_light")
    for i in range(6):
        a, r = i * 2.4, 0.012 + 0.006 * i
        p.add(ball((0.009, 0.009, 0.006), (cos(a) * r, sin(a) * r, 0.020), 5, 4), "wood_dark")
    return [p]


def biscuit_tin():
    p = Part("biscuit_tin")
    p.add(lathe([(0.13, 0), (0.135, 0.01), (0.135, 0.13), (0.125, 0.13), (0.12, 0.09), (0, 0.09)], 14), "red", "metal")
    p.add(ring(0.133, 0.008, (0, 0, 0.125), 14), "gold", "metal")
    for i in range(6):
        a = 2 * pi * i / 6
        p.add(lathe([(0.055, 0), (0.058, 0.008), (0, 0.016)], 9, (cos(a) * 0.055, sin(a) * 0.055, 0.098 + 0.012 * (i % 3)), (0.35 * sin(a), -0.35 * cos(a), 0)), "wood_light")
    p.add(cylinder(0.14, 0.03, (0.20, -0.06, 0.10), 14, (0, 0.95, 0), 0.006), "red", "metal")
    return [p]


def tide_gauge():
    """Mahzen duvarındaki su cetveli: 1,80 m su sınırı, 2,05 m yürüyebilme çizgisi. marker suyla yükselir."""
    p = Part("tide_gauge")
    p.add(box((0.44, 0.07, 2.70), (0, -0.035, 1.35), 0.015), "wood_dark")
    for i in range(13):
        z = 0.20 * (i + 1)
        long = 0.26 if (i + 1) % 5 == 0 else 0.14
        p.add(box((long, 0.03, 0.022), (0.20 - long / 2, -0.075, z), 0.004), "white", flat=True)
    p.add(box((0.46, 0.03, 0.05), (0, -0.080, 1.80), 0.008), "blue", flat=True)
    p.add(box((0.46, 0.03, 0.05), (0, -0.080, 2.05), 0.008), "red", flat=True)
    for k in range(3):  # dalga
        p.add(tube([(-0.17 + 0.0, -0.09, 1.62 - 0.12 * k), (-0.12, -0.09, 1.66 - 0.12 * k), (-0.07, -0.09, 1.62 - 0.12 * k), (-0.02, -0.09, 1.66 - 0.12 * k)], 0.012, 5), "blue", flat=True)
    p.add(ball((0.07, 0.03, 0.08), (0, -0.09, 2.45), 9, 6), "white", flat=True)
    for s in (1, -1):
        p.add(ball((0.020, 0.02, 0.026), (s * 0.028, -0.115, 2.46), 6, 5), "black", flat=True)
        p.add(box((0.30, 0.02, 0.035), (0, -0.075, 2.33), 0.008, (0, s * 0.45, 0)), "white", flat=True)
    m = Part("marker", (-0.30, -0.08, 0.0))
    m.add(ball((0.10, 0.08, 0.10), (-0.30, -0.08, 0.0), 10, 7), "red")
    m.add(ring(0.095, 0.022, (-0.30, -0.08, 0.0), 12), "white")
    m.add(cylinder(0.012, 0.16, (-0.30, -0.08, 0.08), 5), "iron", "metal")
    return [p, m]


def rowboat():
    p = Part("rowboat", smooth=35)
    stations = [(-1.55, 0.06, 0.78), (-1.05, 0.44, 0.62), (0.0, 0.62, 0.55), (0.95, 0.52, 0.57), (1.40, 0.40, 0.60)]
    verts, faces = [], []
    for y, half, top in stations:
        for shrink in (0.0, 0.05):
            h = max(half - shrink, 0.02)
            floor = 0.04 + shrink + (0.18 if y < -1.5 else 0)
            verts += [_v(-h, y, top), _v(-h * 0.62, y, floor), _v(h * 0.62, y, floor), _v(h, y, top)]
    for i in range(len(stations) - 1):
        a, b = i * 8, (i + 1) * 8
        for k in range(3):
            faces += [[a + k, a + k + 1, b + k + 1, b + k], [a + 4 + k, b + 4 + k, b + 5 + k, a + 5 + k]]
        faces += [[a, b, b + 4, a + 4], [a + 3, a + 7, b + 7, b + 3]]
    for a, turn in ((0, 1), ((len(stations) - 1) * 8, -1)):
        for k in range(3):
            faces.append([a + k, a + 4 + k, a + 5 + k, a + k + 1][::turn])
    p.add((verts, faces), "wood")
    last = (len(stations) - 1) * 8
    p.add(([verts[last + k] for k in range(4)] + [verts[last + k] + _v(0, 0.05, 0) for k in range(4)],
           [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]), "wood_dark")
    for y, w in ((-0.55, 1.04), (0.35, 1.14)):
        p.add(box((w, 0.24, 0.05), (0, y, 0.42), 0.01), "wood_light")
    for s in (1, -1):
        p.add(tube([(s * h, y, z + 0.01) for y, h, z in stations], 0.035, 5), "red")
        p.add(tube([(s * 0.30, -0.95, 0.52), (s * 0.34, 1.0, 0.52)], 0.022, 6), "wood_light")
        p.add(box((0.15, 0.42, 0.025), (s * 0.345, 1.18, 0.52), 0.01), "wood_light")
    return [p]


def cannon():
    p = Part("cannon")
    tilt = (HALF - 0.12, 0, 0)
    p.add(lathe([(0.0, -0.10), (0.05, -0.07), (0.06, -0.02), (0.19, 0.02), (0.20, 0.10), (0.17, 0.45), (0.15, 0.95), (0.13, 1.25), (0.165, 1.32), (0.165, 1.40), (0.09, 1.40), (0.085, 1.05), (0, 1.05)], 14, (0, 0.52, 0.56), tilt), "charcoal", "metal")
    for d in (0.16, 0.62, 1.10):
        p.add(ring(0.185 - 0.035 * d, 0.020, (0, 0.52 - d * cos(0.12), 0.56 + d * sin(0.12)), 14, tilt), "gold_dark", "metal")
    for s in (1, -1):
        p.add(slab([(-0.55, 0.16), (0.62, 0.16), (0.62, 0.34), (0.30, 0.34), (0.30, 0.46), (0.0, 0.46), (0.0, 0.62), (-0.42, 0.62), (-0.55, 0.45)], 0.09, (s * 0.25, 0, 0), (0, 0, HALF)), "wood")
        for y in (-0.36, 0.42):
            p.add(cylinder(0.155, 0.08, (s * 0.35 - 0.04, y, 0.155), 12, (0, HALF, 0), 0.015), "wood_dark")
            p.add(cylinder(0.04, 0.11, (s * 0.35 - 0.055, y, 0.155), 8, (0, HALF, 0)), "iron", "metal")
    for y in (-0.36, 0.42):
        p.add(cylinder(0.03, 0.62, (-0.31, y, 0.155), 6, (0, HALF, 0)), "iron", "metal")
    return [p]


def cannonballs():
    p = Part("cannonballs")
    p.add(box((0.62, 0.62, 0.05), (0, 0, 0.025), 0.01), "wood_dark")
    r = 0.095
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            p.add(ball(r, (x * 2 * r, y * 2 * r, 0.05 + r), 10, 6), "charcoal", "metal")
    for x in (-1, 1):
        for y in (-1, 1):
            p.add(ball(r, (x * r, y * r, 0.05 + r * 2.41), 10, 6), "charcoal", "metal")
    p.add(ball(r, (0, 0, 0.05 + r * 3.83), 10, 6), "charcoal", "metal")
    return [p]


def anchor():
    """Duvara ya da yere yaslanan 1,7 m'lik çapa."""
    p = Part("anchor")
    p.add(cylinder(0.055, 1.30, (0, 0, 0.16), 8), "iron", "metal")
    p.add(ring(0.12, 0.030, (0, 0, 1.58), 12, (HALF, 0, 0)), "iron", "metal")
    p.add(cylinder(0.04, 0.86, (-0.43, 0, 1.28), 7, (0, HALF, 0)), "wood_dark")
    arc = [(sin(a) * 0.58, 0, 0.66 - cos(a) * 0.58) for a in (-1.25, -0.8, -0.4, 0, 0.4, 0.8, 1.25)]
    p.add(tube(arc, [0.035, 0.05, 0.06, 0.07, 0.06, 0.05, 0.035], 7), "iron", "metal")
    for s in (1, -1):
        p.add(ball(0.055, (s * 0.44, 0, 1.28), 8, 5), "iron", "metal")
        p.add(slab([(0, 0.24), (s * -0.17, -0.06), (s * 0.13, -0.10)][::-s], 0.06, (s * 0.565, 0, 0.56)), "iron", "metal")
    p.add(tube([(0.05, -0.05, 1.46), (0.13, -0.09, 1.0), (-0.10, -0.10, 0.65), (0.14, -0.09, 0.30), (0.35, -0.12, 0.03), (0.62, -0.10, 0.03)], 0.026, 6), "cream")
    return [p]


def ship_wheel():
    """Dümen; arkası duvara dayanır, wheel ortasından döner."""
    p = Part("ship_wheel")
    p.add(disc(0.16, 0.12, (0, 0, 0), 12, 0.02), "wood_dark")
    w = Part("wheel", (0, -0.15, 0))
    w.add(ring(0.42, 0.045, (0, -0.15, 0), 20, (HALF, 0, 0)), "wood")
    w.add(ring(0.42, 0.018, (0, -0.195, 0), 20, (HALF, 0, 0)), "gold", "metal")
    w.add(disc(0.12, 0.10, (0, -0.10, 0), 12, 0.02), "gold", "metal")
    for i in range(8):
        a = 2 * pi * i / 8
        w.add(tube([(sin(a) * r, -0.15, cos(a) * r) for r in (0.08, 0.42, 0.50, 0.62)], [0.024, 0.024, 0.030, 0.018], 6), "wood_light")
    return [p, w]


# --- 7. şato: Buz Şatosu ---

def wind_face():
    """Yanaklarını şişirip üfleyen buz yüz: rüzgârın geldiği yer. Arkası duvara dayanır, başlangıç noktası ortasıdır."""
    p = Part("wind_face")
    p.add(ball((0.85, 0.42, 0.88), (0, 0, 0), 16, 9), "glass", "gem", shade=(-1.3, 0.9))
    for i in range(11):  # buzdan yele
        a = pi * 2 * i / 11 + 0.12
        x, z = sin(a), cos(a)
        long = 0.42 + 0.14 * (i % 2)
        p.add(tube([(x * 0.70, 0.02, z * 0.72), (x * (0.85 + long * 0.5) + 0.08 * z, -0.02, z * (0.88 + long * 0.5) - 0.08 * x), (x * (0.85 + long), 0.0, z * (0.88 + long))], [0.20, 0.14, 0.02], 6, 0.7), "white")
    for s, side in ((1, "left"), (-1, "right")):
        p.add(ball((0.15, 0.07, 0.17), (s * 0.27, -0.38, 0.30), 10, 6), "white", flat=True)
        p.add(ball((0.055, 0.03, 0.07), (s * 0.24, -0.445, 0.27), 8, 5), "blue_dark", flat=True)
        p.add(box((0.34, 0.09, 0.09), (s * 0.29, -0.40, 0.54), 0.03, (0, s * -0.35, 0)), "white")
    p.add(ball((0.10, 0.12, 0.12), (0, -0.44, 0.06), 9, 6), "blue", "gem")
    p.add(ring(0.155, 0.065, (0, -0.44, -0.30), 14, (HALF, 0, 0)), "blue", "gem")
    p.add(disc(0.14, 0.02, (0, -0.42, -0.30), 14), "black", flat=True)
    cheeks = Part("cheeks", (0, -0.20, -0.16))
    for s in (1, -1):
        cheeks.add(ball((0.29, 0.24, 0.27), (s * 0.44, -0.27, -0.16), 12, 7), "glass", "gem", shade=(-0.7, 0.2))
        cheeks.add(ball((0.13, 0.05, 0.10), (s * 0.47, -0.49, -0.13), 9, 5), "pink", flat=True)
    return [p, cheeks]


def _ice(p, size, at, bevel=0.05, rot=(0, 0, 0), taper=1.0, color="glass"):
    p.add(box(size, at, bevel, rot, taper), color, "gem")


def ice_bridge():
    """4 m'lik köprü gözü, -Z yönünde uzar; üst yüzü y = 0. Uç uca dizilir."""
    p = Part("ice_bridge")
    rng = random.Random(2)
    for i in range(5):
        _ice(p, (2.38, 0.78, 0.26), (0, -1.6 + 0.8 * i, -0.13), 0.035)
    p.add(box((2.0, 4.0, 0.04), (0, 0, 0.0), 0), "white", shade=(-0.2, 0.05))
    for s in (1, -1):
        _ice(p, (0.16, 4.0, 0.16), (s * 1.12, 0, 0.08), 0.03, color="blue")
        for i in range(8):
            y, long = -1.8 + 0.5 * i + rng.uniform(-0.08, 0.08), rng.uniform(0.35, 0.95)
            p.add(lathe([(rng.uniform(0.06, 0.10), 0), (0, long)], 6, (s * rng.uniform(0.75, 1.12), y, -0.24), (pi, 0, 0)), "glass", "gem")
    return [p]


def ice_pillar():
    """Rüzgâr siperi olan buz sütun: 0,9 m geniş, 3,2 m yüksek."""
    p = Part("ice_pillar", smooth=20)
    p.add(lathe([(0.62, 0.01), (0.60, 0.22), (0.46, 0.34), (0.40, 1.6), (0.46, 2.72), (0.58, 2.86), (0.60, 3.05)], 7), "glass", "gem", shade=(-0.8, 3.2))
    p.add(lathe([(0.64, 3.02), (0.62, 3.12), (0.35, 3.22), (0, 3.26)], 9), "white")
    p.add(lathe([(0.86, 0), (0.70, 0.10), (0.46, 0.20)], 10), "white")
    for i in range(6):
        a = 2 * pi * i / 6 + 0.3
        p.add(lathe([(0.075, 0), (0, 0.32 + 0.16 * (i % 3))], 5, (cos(a) * 0.52, sin(a) * 0.52, 2.90), (pi, 0, 0)), "white", "gem")
    return [p]


def floor_ice_large():
    """4 x 4 m buz zemin; üst yüzü y = 0,02."""
    p = Part("floor_ice_large")
    p.add(box((4.0, 4.0, 0.12), (0, 0, -0.04), 0), "glass", "gem", shade=(-0.35, 0.05))
    rng = random.Random(8)
    for _ in range(9):
        x, y, a = rng.uniform(-1.4, 1.4), rng.uniform(-1.4, 1.4), rng.uniform(0, pi)
        points = [(x + cos(a) * t + rng.uniform(-0.07, 0.07), y + sin(a) * t + rng.uniform(-0.07, 0.07), 0.020) for t in (-0.45, -0.15, 0.12, 0.42)]
        p.add(tube(points, [0.003, 0.012, 0.012, 0.003], 4, 0.5), "white", flat=True)
    for x, y, r in ((-1.55, 1.45, 0.42), (1.5, -1.35, 0.5), (1.3, 1.6, 0.3)):
        p.add(ball((r, r * 0.75, 0.08), (x, y, 0.0), 10, 5), "white", shade=(-0.2, 0.08))
    return [p]


def icicles():
    """Tavana ya da kirişe asılan 2 m'lik buz sarkıtı dizisi; başlangıç noktası üsttedir."""
    p = Part("icicles")
    rng = random.Random(4)
    p.add(box((2.0, 0.22, 0.10), (0, 0, -0.04), 0.03), "white")
    for i in range(13):
        x = -0.92 + 1.84 * i / 12
        long = rng.choice((0.25, 0.4, 0.6, 0.85))
        p.add(lathe([(0.085, 0), (0.05, long * 0.45), (0, long)], 6, (x, rng.uniform(-0.05, 0.05), -0.07), (pi, 0, 0)), "glass", "gem")
    return [p]


def snowman():
    """Şapkasını şato sahibinden çalmış kardan adam, 1,75 m."""
    p = Part("snowman")
    for r, z in ((0.46, 0.38), (0.34, 0.95), (0.25, 1.38)):
        p.add(ball((r, r, r * 0.94), (0, 0, z), 13, 8), "white", shade=(z - r * 2, z + r))
    p.add(lathe([(0.035, 0), (0, 0.26)], 7, (0, -0.23, 1.38), (HALF, 0, 0)), "orange")
    for s in (1, -1):
        p.add(ball((0.03, 0.02, 0.035), (s * 0.085, -0.225, 1.46), 7, 5), "black", flat=True)
        p.add(tube([(s * 0.28, 0, 1.02), (s * 0.55, -0.05, 1.20), (s * 0.72, -0.05, 1.42)], [0.024, 0.02, 0.012], 5), "wood_dark")
        p.add(tube([(s * 0.60, -0.05, 1.27), (s * 0.74, -0.05, 1.26)], [0.013, 0.006], 5), "wood_dark")
    for z, y in ((1.06, -0.325), (0.92, -0.343), (0.60, -0.40)):
        p.add(ball((0.03, 0.02, 0.03), (0, y, z), 7, 5), "charcoal")
    for k in range(5):
        a = (k - 2) * 0.32
        p.add(ball(0.014, (sin(a) * 0.13, -0.232, 1.30 - cos(a) * 0.035 + 0.02), 5, 4), "black", flat=True)
    p.add(ring(0.21, 0.05, (0, 0, 1.19), 14), "red")
    p.add(box((0.12, 0.045, 0.32), (0.13, -0.325, 1.03), 0.015, (0.05, -0.12, 0)), "red")
    p.add(tube([(0, 0.02, 1.52), (0, 0.03, 1.64), (0.06, 0.05, 1.73), (0.17, 0.07, 1.70), (0.23, 0.08, 1.60)], [0.215, 0.17, 0.11, 0.06, 0.025], 10), "blue")
    p.add(ball(0.05, (0.24, 0.08, 1.56), 8, 5), "white")
    return [p]


def snow_pile():
    p = Part("snow_pile", smooth=60)
    for at, size in (((0, 0, 0), (0.95, 0.75, 0.42)), ((0.55, 0.25, 0), (0.6, 0.5, 0.28)), ((-0.6, -0.15, 0), (0.55, 0.5, 0.24))):
        rings = [(size[0] * cos(HALF * k / 4), size[2] * sin(HALF * k / 4)) for k in range(5)]
        rings[-1] = (0, size[2])
        p.add(lathe(rings, 12, at, squash=(1, size[1] / size[0])), "white", shade=(-0.35, 0.42))
    return [p]


def fish():
    p = Part("fish")
    p.add(tube([(0, -0.17, 0.045), (0, -0.13, 0.045), (0, -0.05, 0.045), (0, 0.05, 0.045), (0, 0.12, 0.045)], [0.016, 0.036, 0.052, 0.036, 0.014], 9, 0.85), "steel", "metal")
    p.add(slab([(0, -0.012), (0.075, -0.05), (0.055, 0), (0.075, 0.05), (0, 0.012)], 0.014, (0, 0.11, 0.045), (0, 0, HALF)), "blue")
    p.add(slab([(-0.05, 0.0), (0.05, 0.0), (0.035, 0.035), (-0.01, 0.04)], 0.012, (0, -0.02, 0.083), (0, 0, HALF)), "blue")
    for s in (1, -1):
        p.add(ball((0.008, 0.014, 0.014), (s * 0.030, -0.125, 0.058), 7, 5), "white", flat=True)
        p.add(ball((0.005, 0.007, 0.007), (s * 0.037, -0.127, 0.058), 6, 4), "black", flat=True)
    return [p]


def fish_bucket():
    p = Part("fish_bucket")
    p.add(lathe([(0.13, 0), (0.175, 0.28), (0.165, 0.28), (0.15, 0.20), (0, 0.20)], 12), "steel", "metal")
    p.add(ring(0.172, 0.010, (0, 0, 0.28), 14), "iron", "metal")
    p.add(tube([(sin(a) * 0.18, 0, 0.27 + cos(a) * 0.17) for a in (-1.5, -0.9, -0.3, 0.3, 0.9, 1.5)], 0.009, 5), "iron", "metal")
    f = fish()[0]
    for i, (x, y, lean, turn) in enumerate(((0.05, -0.04, 0.35, 0.3), (-0.06, 0.02, -0.25, 1.9), (0.02, 0.07, 0.2, 3.6))):
        m = Matrix.Translation((x, y, 0.29)) @ Euler((HALF + 0.15, lean, turn)).to_matrix().to_4x4()
        base = len(p.verts)
        for kind in f.mats:
            if kind not in p.mats:
                p.mats.append(kind)
        p.verts += [m @ Vector(v) for v in f.verts]
        p.weights += [{} for _ in f.verts]
        p.faces += [[base + k for k in face] for face in f.faces]
        p.uvs += f.uvs
        p.kinds += [p.mats.index(f.mats[k]) for k in f.kinds]
    return [p]


CATALOG = {
    "obstacles": {
        "tide_gauge": tide_gauge, "wind_face": wind_face, "ice_bridge": ice_bridge, "ice_pillar": ice_pillar,
    },
    "decor": {
        "candelabra_floor": candelabra_floor, "easel": easel, "cello": cello, "music_stand": music_stand, "timpani": timpani,
        "rowboat": rowboat, "cannon": cannon, "cannonballs": cannonballs, "anchor": anchor, "ship_wheel": ship_wheel,
        "floor_ice_large": floor_ice_large, "icicles": icicles, "snowman": snowman, "snow_pile": snow_pile,
    },
    "props": {"cloth_folded": cloth_folded, "biscuit": biscuit, "biscuit_tin": biscuit_tin, "fish": fish, "fish_bucket": fish_bucket},
}
