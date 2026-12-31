"""Eski değirmenin içi: dik mil, dişliler, taşlar ve un çuvalları.

Kanat mili t radyan dönünce dişler şu açılarla birbirine geçer (Godot eksenleri):
wind_shaft.rotation.z = t, main_shaft.rotation.y = 2 t, lay_shaft.rotation.x = -6 t, runner_stone.rotation.y = 3 t.
Taşlar dişlilerin STONES kadar doğusundadır (+X); başka uzaklıkta yatay milin dişi taşınkine denk gelmez.
"""
import random
from math import cos, pi, sin

from castle_kit import HALF, hoop
from gilding import Fitted, fitted
from shapes import Vector, ball, box, cylinder, lathe, moved, ring, tube

WIND = 10.0                     # kanat milinin yüksekliği
WALL = 6.1                      # dişlilerin ortasından avlu duvarının iç yüzü
STONES = 4.60                   # dişlilerin ortasından taşların ortası
LAY = 3.10                      # yatay milin yüksekliği
PEG = 0.16                      # diş boyu
# (diş sayısı, dişlerin ortasının yarıçapı): kanat mili / dik mil 2:1, dik mil / yatay mil 3:1, yatay mil / taş 2:1
BRAKE, WALLOWER = (36, 1.44), (18, 0.72)
CROWN, PINION = (24, 0.90), (8, 0.30)
STONE_GEAR, STONE_PINION = (14, 0.44), (7, 0.22)


def _hoop(inner, outer, low, high, sides):
    """Dört köşe kesitli çember."""
    return hoop([(inner, low), (outer, low), (outer, high), (inner, high)], sides)


def _peg_wheel(p, gear, at, rot, thick=0.13, wide=0.20, peg=0.07):
    """Alın dişlisi: ekseni ve dişleri +Z yönünde yapılır, rot ile çevrilir. at: dişlerin ortasının düzlemi.
    İlk diş +X yönündedir."""
    count, radius = gear
    put = lambda shape: moved(shape, at, rot)
    back, front = -PEG / 2 - thick, -PEG / 2
    outer, inner = radius + wide * 0.45, radius - wide * 0.55
    sides = max(16, count)
    p.add(put(_hoop(inner, outer, back, front, sides)), "wood", shade=None)
    p.add(put(_hoop(inner + 0.025, outer - 0.025, back - 0.025, back + 0.01, sides)), "wood_dark")
    for k in range(count):
        a = 2 * pi * k / count
        p.add(put(moved(box((peg, peg * 0.85, PEG + 0.03), (0, 0, -0.015), 0.012), (cos(a) * radius, sin(a) * radius, 0), (0, 0, a))), "wood_light")
    return put, back, front, inner


def _clasp(put, p, inner, back, front, shaft):
    """Mili kıskaca alan dört kol: çarkın gerçek göbeği."""
    z, high = (back + front) / 2, (front - back)
    for s in (1, -1):
        off = s * (shaft + 0.045)
        reach = (inner ** 2 - off ** 2) ** 0.5 + 0.03
        p.add(put(box((2 * reach, 0.09, high * 0.62), (0, off, z + high * 0.12), 0.012)), "wood_dark")
        p.add(put(box((0.09, 2 * reach, high * 0.62), (off, 0, z - high * 0.12), 0.012)), "wood_dark")


def _lantern(p, gear, at, rot, long, stave=0.032):
    """Fener dişlisi: iki tabla arasında çubuklar. Ekseni Z'de yapılır; boşluk +X yönüne gelir."""
    count, radius = gear
    put = lambda shape: moved(shape, at, rot)
    for s in (1, -1):
        p.add(put(cylinder(radius + stave * 1.35, 0.05, (0, 0, s * long / 2 - 0.025), max(12, count), bevel=0.008)), "wood", shade=None)
        p.add(put(cylinder(radius * 0.55, 0.012, (0, 0, s * (long / 2 + 0.029) - 0.006), 12)), "iron", "metal")
    for k in range(count):
        a = 2 * pi * (k + 0.5) / count
        p.add(put(cylinder(stave, long - 0.02, (cos(a) * radius, sin(a) * radius, -long / 2 + 0.01), 7)), "wood_light")


def _band(p, radius, at, rot=(0, 0, 0), high=0.07, sides=8):
    """Milin üstündeki demir çember."""
    p.add(moved(lathe([(radius, -high / 2), (radius + 0.014, -high / 2 + 0.008), (radius + 0.014, high / 2 - 0.008), (radius, high / 2)], sides), at, rot), "iron", "metal")


def _brace(p, a, b, thick=0.10):
    """İki nokta arasında eğik kiriş."""
    a, b = Vector(a), Vector(b)
    way = b - a
    turn = Vector((0, 0, 1)).rotation_difference(way.normalized()).to_euler()
    p.add(moved(box((thick, thick, way.length), (0, 0, 0), 0.010), (a + b) / 2, turn), "wood")


POST = 0.90  # kule direklerinin ortadan uzaklığı


def mill_gears():
    """Dört direkli kule. Parçaları: main_shaft, wind_shaft (avlu duvarına kadar), lay_shaft (taşlara kadar)."""
    p = Fitted("mill_gears")
    top = 8.30
    for s in (1, -1):
        for t in (1, -1):
            p.add(box((0.16, 0.16, top - 0.10), (s * POST, t * POST, (top + 0.10) / 2), 0.014), "wood_dark", shade=(-1.0, 9.0))
            p.add(box((0.24, 0.24, 0.16), (s * POST, t * POST, 0.08), 0.02), "stone_dark")
            p.add(box((0.185, 0.185, 0.05), (s * POST, t * POST, 0.42), 0.004), "iron", "metal")
    for z in (2.30, 4.40, 6.40):
        for s in (1, -1):
            p.add(box((2 * POST - 0.16, 0.12, 0.16), (0, s * POST, z), 0.010), "wood_dark")
            p.add(box((0.12, 2 * POST - 0.16, 0.16), (s * POST, 0, z), 0.010), "wood_dark")
    for s in (1, -1):  # çaprazlar: ön ve arkada, sonra yanlarda
        for low, high, flip in ((4.48, 6.32, 1), (6.48, 8.10, -1)):
            _brace(p, (-flip * s * (POST - 0.09), s * POST, low + 0.05), (flip * s * (POST - 0.09), s * POST, high - 0.05), 0.085)
            _brace(p, (s * POST, -flip * s * (POST - 0.09), low + 0.05), (s * POST, flip * s * (POST - 0.09), high - 0.05), 0.085)
        for t in (1, -1):
            _brace(p, (s * (POST - 0.08), t * POST, 1.62), (s * (POST - 0.52), t * POST, 2.24), 0.075)
    # Tepe çerçevesi: yan kirişler kanat milinin sehpalarını taşımak için öne ve arkaya taşar
    for s in (1, -1):
        p.add(box((0.17, 2.44, 0.18), (s * POST, 0.0, top - 0.02), 0.012), "wood_dark")
        p.add(box((2 * POST - 0.17, 0.15, 0.15), (0, s * POST, top - 0.05), 0.010), "wood_dark")
        p.add(box((0.13, 0.13, 0.50), (s * POST, 0.0, top + 0.31), 0.010), "wood")
    p.add(box((2 * POST + 0.16, 0.16, 0.13), (0, 0, top + 0.62), 0.012), "wood_dark")  # dik milin üst yatağı
    p.add(cylinder(0.12, 0.17, (0, 0, top + 0.54), 12, bevel=0.01), "iron", "metal")
    for y in (-1.10, 1.10):  # sehpalar ve yataklar
        p.add(box((2.02, 0.13, 0.13), (0, y, top + 0.13), 0.010), "wood")
        for s in (1, -1):
            _brace(p, (s * 0.80, y, top + 0.18), (s * 0.17, y, WIND - 0.30), 0.12)
        p.add(box((0.80, 0.11, 0.11), (0, y, top + 0.86), 0.010), "wood")
        p.add(box((0.56, 0.17, 0.24), (0, y, WIND - 0.27), 0.015), "wood_dark")
        p.add(moved(_hoop(0.172, 0.215, -0.06, 0.06, 14), (0, y, WIND), (HALF, 0, 0)), "iron", "metal")
    # Duvardaki yatak: milin girdiği yer
    p.add(box((0.78, 0.09, 0.78), (0, -WALL + 0.045, WIND), 0.02), "wood_dark")
    p.add(box((0.60, 0.05, 0.60), (0, -WALL + 0.105, WIND), 0.02), "wood")
    p.add(moved(_hoop(0.172, 0.235, -0.05, 0.05, 14), (0, -WALL + 0.15, WIND), (HALF, 0, 0)), "iron", "metal")
    for s in (1, -1):
        for t in (1, -1):
            p.add(ball(0.03, (s * 0.24, -WALL + 0.132, WIND + t * 0.24), 7, 5), "iron", "metal")
    # Dik milin oturduğu taş
    p.add(cylinder(0.52, 0.20, (0, 0, 0), 10, bevel=0.03), "stone_dark")
    p.add(cylinder(0.40, 0.17, (0, 0, 0.195), 10, bevel=0.025), "stone")
    p.add(cylinder(0.15, 0.07, (0, 0, 0.36), 12, bevel=0.012), "gold_dark", "metal")
    # Yatay milin kuleye bağlı yatağı
    for s in (1, -1):
        p.add(box((0.44, 0.10, 0.12), (POST + 0.28, s * (POST - 0.13), LAY - 0.24), 0.010), "wood_dark")
        _brace(p, (POST + 0.42, s * (POST - 0.13), LAY - 0.28), (POST + 0.07, s * (POST - 0.13), LAY - 0.68), 0.07)
    p.add(box((0.13, 2 * POST - 0.12, 0.12), (POST + 0.42, 0, LAY - 0.13), 0.010), "wood")
    p.add(box((0.12, 0.26, 0.10), (POST + 0.42, 0, LAY - 0.03), 0.010), "wood_dark")
    p.add(moved(_hoop(0.074, 0.115, -0.05, 0.05, 12), (POST + 0.42, 0, LAY), (0, HALF, 0)), "iron", "metal")

    m = Fitted("main_shaft", (0, 0, 0))
    m.add(cylinder(0.055, 0.12, (0, 0, 0.36), 9), "steel", "metal")
    m.add(lathe([(0.10, 0.46), (0.17, 0.54), (0.17, 8.72), (0.10, 8.80)], 8), "wood_light", shade=(-1.0, 9.0))
    m.add(cylinder(0.055, 0.26, (0, 0, 8.79), 9), "steel", "metal")
    for z in (0.62, 1.60, 2.70, 4.0, 5.3, 6.6, 8.05):
        _band(m, 0.17, (0, 0, z))
    contact = LAY + PINION[1]
    put, back, front, inner = _peg_wheel(m, CROWN, (0, 0, contact), (pi, 0, 0))
    _clasp(put, m, inner, back, front, 0.155)
    _lantern(m, WALLOWER, (0, 0, WIND - BRAKE[1]), (0, 0, -HALF), 0.36)
    for a in range(4):  # dişlinin göbeğini mile bağlayan takozlar
        m.add(box((0.05, 0.10, 0.10), (cos(HALF * a) * 0.19, sin(HALF * a) * 0.19, WIND - BRAKE[1] - 0.23), 0.008, (0, 0, HALF * a)), "wood_dark")

    w = Fitted("wind_shaft", (0, 0, WIND))
    w.add(moved(lathe([(0.16, -1.24), (0.16, WALL - 0.004)], 10), (0, 0, WIND), (HALF, 0, 0)), "wood_light")
    for y in (1.0, 0.45, -1.02, -2.0, -3.3, -4.6, -5.7):
        _band(w, 0.16, (0, y, WIND), (HALF, 0, 0), 0.08, 10)
    # Fren çarkı dik milin önündedir, dişleri ona (Godot'da -Z'ye) bakar
    put, back, front, inner = _peg_wheel(w, BRAKE, (0, -WALLOWER[1], WIND), (0, HALF, HALF), 0.13, 0.22)
    _clasp(put, w, inner, back, front, 0.155)

    lay = Fitted("lay_shaft", (0, 0, LAY))
    far = STONES - STONE_GEAR[1]
    lay.add(moved(lathe([(0.05, 0.60), (0.07, 0.62), (0.07, far + 0.24), (0.05, far + 0.26)], 8), (0, 0, LAY), (0, HALF, 0)), "iron", "metal")
    _lantern(lay, PINION, (CROWN[1], 0, LAY), (0, -HALF, 0), 0.32)
    _lantern(lay, STONE_PINION, (far, 0, LAY), (0, HALF, 0), 0.26, 0.024)
    for x in (1.75, 2.6, 3.4):
        lay.add(moved(cylinder(0.10, 0.06, (0, 0, -0.03), 10, bevel=0.008), (x, 0, LAY), (0, HALF, 0)), "gold_dark", "metal")
    return [p, m, w, lay]


def millstones():
    """Dönen üst taş ve onu çeviren mil runner_stone'dur; un öndeki çuvala akar."""
    p = Fitted("millstones")
    w, top = 0.80, LAY - 0.10
    for s in (1, -1):
        for t in (1, -1):
            p.add(box((0.13, 0.13, top - 0.14), (s * w, t * w, (top - 0.06) / 2), 0.012), "wood_dark", shade=(-0.6, 3.4))
            p.add(box((0.18, 0.18, 0.10), (s * w, t * w, 0.05), 0.015), "stone_dark")
            _brace(p, (s * w, t * (w - 0.07), top - 0.62), (s * w, t * (w - 0.46), top - 0.16), 0.065)
        p.add(box((0.14, 2 * w + 0.16, 0.13), (s * w, 0, top - 0.065), 0.012), "wood")
        p.add(box((2 * w - 0.13, 0.11, 0.11), (0, s * w, top - 0.075), 0.010), "wood")
        p.add(box((0.10, 2 * w - 0.13, 0.12), (s * w, 0, 2.32), 0.010), "wood_dark")
    # Yatay milin ucundaki yatak ve taş milinin üst yatağı
    p.add(box((0.15, 0.26, 0.10), (-w, 0, LAY - 0.05), 0.010), "wood_dark")
    p.add(moved(_hoop(0.074, 0.115, -0.05, 0.05, 12), (-w, 0, LAY), (0, HALF, 0)), "iron", "metal")
    p.add(box((2 * w - 0.10, 0.13, 0.12), (0, 0, 2.32), 0.012), "wood")
    p.add(cylinder(0.085, 0.15, (0, 0, 2.245), 12, bevel=0.010), "iron", "metal")
    # Fıçı gibi ayak
    for k in range(18):
        a = 2 * pi * (k + 0.5) / 18
        p.add(box((0.05, 0.213, 0.62), (cos(a) * 0.60, sin(a) * 0.60, 0.31), 0.010, (0, 0, a)), ("wood", "wood_light")[k % 2], shade=(-0.2, 0.9))
    for z in (0.10, 0.50):
        p.add(_hoop(0.622, 0.640, z - 0.028, z + 0.028, 18), "iron", "metal")
    p.add(cylinder(0.600, 0.10, (0, 0, 0.52), 18), "wood_dark")
    p.add(_hoop(0.575, 0.715, 0.622, 0.655, 24), "wood")  # unun toplandığı oluk
    p.add(_hoop(0.695, 0.722, 0.640, 0.735, 24), "wood_dark")
    p.add(_hoop(0.585, 0.700, 0.650, 0.672, 24), "white", flat=True)
    p.add(cylinder(0.585, 0.17, (0, 0, 0.62), 24, bevel=0.018), "stone_dark")  # alt taş
    # Unun aktığı oluk ve ağzı açık çuval
    p.add(box((0.22, 0.30, 0.018), (0, -0.735, 0.560), 0.004, (0.62, 0, 0)), "wood_light")
    p.add(box((0.16, 0.29, 0.012), (0, -0.735, 0.573), 0.003, (0.62, 0, 0)), "white", flat=True)
    for s in (1, -1):
        p.add(box((0.018, 0.30, 0.075), (s * 0.112, -0.735, 0.585), 0.004, (0.62, 0, 0)), "wood_dark")
    p.add(moved(lathe([(0.115, 0.0), (0.150, 0.03), (0.160, 0.16), (0.135, 0.30), (0.125, 0.355), (0.150, 0.385), (0.135, 0.39), (0.108, 0.345), (0, 0.33)], 12, squash=(1.15, 0.90)), (0, -0.865, 0)), "cream", shade=(-0.1, 0.5))
    p.add(moved(lathe([(0.122, 0.340), (0.07, 0.385), (0, 0.405)], 12, squash=(1.15, 0.90)), (0, -0.865, 0)), "white")
    p.add(moved(lathe([(0.24, 0.004), (0.12, 0.012), (0, 0.014)], 12, squash=(1.15, 0.65)), (0.06, -0.78, 0)), "white", flat=True)
    # Huni: arkadaki iki kirişin üstünde, pabucu taşın gözüne uzanır
    for t in (0.16, 0.66):
        p.add(box((2 * w - 0.13, 0.07, 0.07), (0, t, 1.66), 0.008), "wood_dark")
    for s in (1, -1):
        p.add(box((0.07, 0.07, 0.10), (s * (w - 0.05), 0.16, 1.60), 0.006), "wood_dark")
    p.add(_funnel(0.30, 0.095, 1.60, 2.12, 0.020, (0, 0.43)), "wood_light", shade=(1.3, 2.3))
    for s in (1, -1):
        p.add(box((0.66, 0.035, 0.045), (0, 0.43 + s * 0.30, 2.105), 0.006), "wood_dark")
        p.add(box((0.035, 0.57, 0.045), (s * 0.312, 0.43, 2.105), 0.006), "wood_dark")
    p.add(ball((0.27, 0.27, 0.07), (0, 0.43, 2.03), 12, 5), "gold")  # buğday
    p.add(box((0.17, 0.44, 0.018), (0, 0.26, 1.445), 0.004, (0.36, 0, 0)), "wood")
    p.add(box((0.11, 0.42, 0.014), (0, 0.255, 1.459), 0.003, (0.36, 0, 0)), "gold", flat=True)
    for s in (1, -1):
        p.add(box((0.016, 0.44, 0.060), (s * 0.085, 0.26, 1.465), 0.004, (0.36, 0, 0)), "wood_dark")
        p.add(tube([(s * 0.085, 0.10, 1.41), (s * 0.12, 0.14, 1.64)], 0.006, 5), "leather")

    r = Fitted("runner_stone", (0, 0, 0.80))
    r.add(hoop([(0.115, 0.812), (0.560, 0.812), (0.575, 0.830), (0.575, 1.030), (0.550, 1.055), (0.130, 1.075), (0.115, 1.060)], 24), "stone", shade=(0.6, 1.1))
    r.add(_hoop(0.571, 0.590, 0.895, 0.955, 24), "iron", "metal")
    for k in range(10):  # taşın yüzündeki yivler
        a = 2 * pi * k / 10
        r.add(box((0.30, 0.022, 0.012), (cos(a) * 0.36, sin(a) * 0.36, 1.0645), 0.003, (0, 0.045, a + 0.35)), "stone_dark", flat=True)
    r.add(box((0.28, 0.07, 0.030), (0, 0, 1.074), 0.006), "iron", "metal")
    r.add(lathe([(0.060, 1.05), (0.045, 1.12), (0.045, 2.62), (0.030, 2.64)], 8), "iron", "metal")
    contact = LAY - STONE_PINION[1]
    put, back, front, inner = _peg_wheel(r, STONE_GEAR, (0, 0, contact), (0, 0, pi), 0.10, 0.14, 0.055)
    _clasp(put, r, inner, back, front, 0.02)
    return [p, r]


def _funnel(wide, narrow, low, high, thick, at):
    """Dört köşe huni; üstü geniş, içi boş."""
    corners = ((1, 1), (-1, 1), (-1, -1), (1, -1))
    rings = [[Vector((at[0] + a * r, at[1] + b * r, z)) for a, b in corners]
             for r, z in ((narrow, low), (wide, high), (wide - thick * 1.3, high), (narrow - thick, low + 0.02))]
    verts, faces = [v for one in rings for v in one], []
    for k in range(4):
        a, b = 4 * k, 4 * ((k + 1) % 4)
        faces += [[a + i, a + (i + 1) % 4, b + (i + 1) % 4, b + i] for i in range(4)]
    return verts, faces


def _wheat(p, at, rot, size=1.0):
    """Çuvalın önündeki başak damgası; yüzü -Y'ye bakar."""
    put = lambda shape: moved(shape, at, rot)
    p.add(put(box((0.008 * size, 0.012, 0.15 * size), (0, 0, 0), 0.0)), "gold_dark", flat=True)
    for k in range(4):
        for s in (1, -1):
            p.add(put(ball((0.013 * size, 0.008, 0.026 * size), (s * 0.020 * size, 0, (0.005 + 0.024 * k) * size), 6, 4, (0, s * 0.5, 0))), "gold_dark", flat=True)
    p.add(put(ball((0.012 * size, 0.008, 0.026 * size), (0, 0, 0.095 * size), 6, 4)), "gold_dark", flat=True)


def _sack(p, at, rot=(0, 0, 0), size=1.0, color="cream", tie="leather"):
    """Ağzı bağlı dolu çuval; at tabanının ortasıdır."""
    put = lambda shape: moved(shape, at, rot)
    k = size
    p.add(put(lathe([(0.13 * k, 0), (0.205 * k, 0.035 * k), (0.235 * k, 0.16 * k), (0.222 * k, 0.32 * k), (0.165 * k, 0.45 * k), (0.060 * k, 0.515 * k)], 13, squash=(1, 0.76))), color, shade=None)
    p.add(put(lathe([(0.056 * k, 0.505 * k), (0.062 * k, 0.545 * k), (0.115 * k, 0.610 * k), (0.100 * k, 0.615 * k), (0.040 * k, 0.560 * k), (0, 0.555 * k)], 9, squash=(1, 0.8))), color)
    p.add(put(ring(0.058 * k, 0.012 * k, (0, 0, 0.525 * k), 10, squash=(1, 0.85))), tie)
    for s in (1, -1):  # dipteki kulaklar
        p.add(put(ball((0.050 * k, 0.030 * k, 0.032 * k), (s * 0.185 * k, 0, 0.040 * k), 7, 5, (0, s * 0.5, 0))), color)
    _wheat(p, tuple(put(([Vector((0, -0.176 * k, 0.20 * k))], []))[0][0]), (rot[0] - 0.06, rot[1], rot[2]), 1.25 * k)


def flour_sack():
    p = Fitted("flour_sack")
    _sack(p, (0, 0, 0))
    p.add(box((0.10, 0.012, 0.09), (0.11, -0.152, 0.10), 0.004, (0.10, 0, 0.36)), "blue")  # yama
    return [p]


def flour_sack_pile():
    """Altı çuval, biri açık; yerde saçılmış un ve kürek."""
    p = Fitted("flour_sack_pile")
    _sack(p, (-0.46, 0.12, 0.0), (0, 0, 0.15))
    _sack(p, (0.02, 0.16, 0.0), (0, 0, -0.08), 1.04, "white", "red")
    _sack(p, (0.50, 0.10, 0.0), (0, 0, -0.25), 0.98)
    _sack(p, (-0.52, 0.12, 0.60), (0, HALF + 0.10, 0.10), 0.96)
    _sack(p, (0.62, 0.18, 0.60), (0, -HALF - 0.08, -0.05), 0.92, "white", "red")
    # Ağzı açık çuval
    x, y = -0.16, -0.36
    p.add(moved(lathe([(0.12, 0), (0.185, 0.03), (0.205, 0.14), (0.185, 0.27), (0.170, 0.31), (0.200, 0.345), (0.180, 0.35), (0.150, 0.31), (0, 0.29)], 13, squash=(1, 0.88)), (x, y, 0)), "cream", shade=(-0.1, 0.5))
    p.add(moved(lathe([(0.160, 0.305), (0.10, 0.365), (0, 0.39)], 13, squash=(1, 0.88)), (x, y, 0)), "white")
    p.add(tube([(x + 0.02, y, 0.36), (x + 0.11, y - 0.03, 0.47), (x + 0.17, y - 0.05, 0.55)], [0.014, 0.012, 0.015], 7), "wood_dark")
    p.add(ball((0.055, 0.045, 0.020), (x + 0.0, y + 0.005, 0.375), 9, 5, (0, -0.7, 0)), "steel", "metal")
    p.add(lathe([(0.30, 0.003), (0.15, 0.012), (0, 0.016)], 14, (0.13, -0.44, 0), squash=(1.15, 0.62)), "white", flat=True)
    rng = random.Random(4)
    for _ in range(4):
        a, r = rng.uniform(-1.2, 0.6), rng.uniform(0.38, 0.50)
        p.add(lathe([(0.045, 0.003), (0, 0.010)], 8, (0.13 + cos(a) * r, -0.42 + sin(a) * r * 0.40, 0)), "white", flat=True)
    return [p]


CATALOG = {"hideout": {name: fitted(make) for name, make in {"mill_gears": mill_gears, "millstones": millstones, "flour_sack": flour_sack, "flour_sack_pile": flour_sack_pile}.items()}}
