"""Büyük taş salonların döşemesine kakılanlar: saat kulesinin yerdeki kadranı, heykelin altındaki mermer yıldız, kazanın
çevresindeki simya dairesi ve oyuncak şatonun yılanlı merdivenli dev oyun örtüsü.

Başlangıç parçanın ortası, zemin z = 0'dır. Ölçüler ve kalınlık kuralı `floor_works.py` ile aynıdır: bitince `FLAT` katına
bastırılırlar, üstlerine basılır ve eşya düşer. Kadranın, yıldızın ve dairenin ortasında eşya durur; orası sade kalır.
"""
import random
from math import atan2, cos, hypot, pi, sin

from castle_kit import gear_shape
from clockworks import NUMERALS, circle
from floor_works import STEP, _arc, _disc, _even, _flat, _paint, _pressed, _stroke
from gilding import HALF, Piece, Vector, finish, orb, placed, tube
from glyphs import writing
from joinery import round_rect
from litter import _puff
from music_room import smooth_outline

TAU = 2 * pi


def _line(p, r, z, half=0.030, color="gold", sides=96, foot=None):
    """Kakılmış pirinç çember."""
    foot = z - 0.011 if foot is None else foot
    p.add(_disc([r - half, r - half * 0.72, r + half * 0.72, r + half], sides, lambda q, a: z if abs(q - r) < half * 0.9 else foot, foot), color, tones=lambda v, t, w: 0.44 + 0.14 * w.z + 0.05 * sin(atan2(v.y, v.x) * 9))


def _wedge(r0, r1, a0, a1, gap, top, edge=0.012, steps=6):
    """Halkanın bir dilimi: kenarı pahlı düz levha. `gap` iki dilimin arasındaki derzin yarısıdır."""
    def loop(q):
        line = []
        for r, a, b in ((r0 + gap + q, a0, a1), (r1 - gap - q, a1, a0)):
            s = 1 if b > a else -1
            cut = s * (gap + q) / r
            line += [(cos(a + cut + (b - a - 2 * cut) * k / steps) * r, sin(a + cut + (b - a - 2 * cut) * k / steps) * r) for k in range(steps + 1)]
        return line
    rows = [(0.0, top - 0.016), (0.0, top - 0.005), (edge, top)]
    verts = [(x, y, z) for q, z in rows for x, y in loop(q)]
    n = 2 * (steps + 1)
    faces = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(2) for i in range(n)]
    faces += [[2 * n + i, 2 * n + i + 1, 2 * n + 2 * steps - i, 2 * n + 2 * steps + 1 - i] for i in range(steps)]
    return _flat(verts, faces)


def _turn(line, a, at=(0.0, 0.0)):
    return [(at[0] + x * cos(a) - y * sin(a), at[1] + x * sin(a) + y * cos(a)) for x, y in line]


def _grainy(base, dice, deep=0.09, low=None):
    """Her levhanın kendi tonu, üstünde hafif bulut."""
    tone = base + dice.uniform(-deep, deep)
    return lambda v, t, w: tone + 0.045 * sin(v.x * 7 + v.y * 3) * sin(v.y * 6 - v.x * 2) - (0.20 if low is not None and v.z < low else 0.0)


# --- 3. Saat kulesi: salonun yerindeki kadran ---

def _roman(p, text, r, a, high, z):
    """Başı dışa bakan Romen rakamı."""
    wide = {"I": 0.120, "V": 0.235, "X": 0.235}
    x = -sum(wide[c] for c in text) / 2
    spot = lambda line: _turn(line, a - HALF, (cos(a) * r, sin(a) * r))
    h = high / 2
    def bar(x0, x1, fat, lift=0.0):
        p.add(_paint(spot([(x0 - fat / 2, -h), (x0 + fat / 2, -h), (x1 + fat / 2, h), (x1 - fat / 2, h)]), z + lift, 0.008), "blue_dark", "glaze", tones=_even(0.34))
    for c in text:
        mid = x + wide[c] / 2
        if c == "I":
            bar(mid, mid, 0.060)
        elif c == "V":
            bar(mid + 0.010, mid - 0.072, 0.064)
            bar(mid + 0.010, mid + 0.078, 0.036, STEP)
        else:
            bar(mid - 0.072, mid + 0.072, 0.036, STEP)
            bar(mid + 0.072, mid - 0.072, 0.064)
        x += wide[c]
    half = sum(wide[c] for c in text) / 2 + 0.012
    for s in (1, -1):
        p.add(_paint(spot([(-half, s * h - 0.017), (half, s * h - 0.017), (half, s * h + 0.017), (-half, s * h + 0.017)]), z + STEP * 2, 0.008), "gold", tones=lambda v, t, w: 0.46 + 0.16 * w.z)


def dial():
    p, dice = Piece("floor_clock_dial", smooth=32), random.Random(33)
    # Altlık ve dişli kenar
    teeth, per = 48, 6
    sides, shape_of = teeth * per, [1.0, 1.0, 1.0, 0.0, 0.0, 0.0]
    rows, heights = [], [-0.006, 0.0140, 0.0190, 0.0190]
    for j, (r, grow) in enumerate(((3.850, 0.150), (3.846, 0.148), (3.826, 0.140), (3.700, 0.0))):
        rows += [(cos(TAU * (k + 0.5) / sides) * (r + grow * shape_of[k % per]), sin(TAU * (k + 0.5) / sides) * (r + grow * shape_of[k % per]), heights[j]) for k in range(sides)]
    faces = [[j * sides + k, j * sides + (k + 1) % sides, (j + 1) * sides + (k + 1) % sides, (j + 1) * sides + k] for j in range(3) for k in range(sides)]
    p.add(_flat(rows, faces), "copper", tones=lambda v, t, w: 0.42 + 0.05 * sin(v.x * 5) * sin(v.y * 4) + 0.16 * (abs(w.z) < 0.9 and w.z > 0.2) - 0.18 * (v.z < 0.0))
    for k in range(teeth // 2):
        a = TAU * (2 * k * per + 1.5) / sides
        p.add(orb((0.034, 0.034, 0.0075), (cos(a) * 3.900, sin(a) * 3.900, 0.0190), 9, 4), "gold", tones=lambda v, t, w: 0.42 + 0.20 * w.z)
    # Dakika halkası
    p.add(_disc([3.400, 3.560, 3.700], 120, lambda r, a: 0.0165, 0.0), "marble", "matte", tones=lambda v, t, w: 0.40 + 0.05 * sin(v.x * 4 + v.y * 2) * sin(v.y * 5))
    for k in range(60):
        a = TAU * k / 60
        if k % 5 == 0:
            p.add(_paint(_turn([(0.0, -0.070), (0.055, 0.0), (0.0, 0.085), (-0.055, 0.0)], a - HALF, (cos(a) * 3.555, sin(a) * 3.555)), 0.0240, 0.006), "gold", tones=lambda v, t, w: 0.44 + 0.16 * w.z)
        else:
            p.add(_stroke([(cos(a) * 3.490, sin(a) * 3.490), (cos(a) * 3.640, sin(a) * 3.640)], 0.026, 0.0190, 0.002), "black", "matte", tones=_even(0.42))
    _line(p, 3.690, 0.0255)
    _line(p, 3.415, 0.0255, 0.036)
    # Rakam levhaları
    p.add(_disc([2.440, 2.900, 3.400], 120, lambda r, a: 0.0080, 0.0), "black", "matte", tones=_even(0.30))
    for k in range(12):
        a = HALF - TAU * k / 12
        p.add(_wedge(2.470, 3.385, a - TAU / 24, a + TAU / 24, 0.007, 0.0195, steps=10), "marble" if k % 2 else "stone", "matte", tones=_grainy(0.34 if k % 2 else 0.60, dice, 0.05))
        _roman(p, NUMERALS[k], 2.925, a, 0.560, 0.0262)
    _line(p, 2.445, 0.0255, 0.036)
    # Birbirini çeviren on dört dişli
    p.add(_disc([1.380, 1.900, 2.440], 120, lambda r, a: 0.0115, 0.0), "red", "matte", tones=lambda v, t, w: 0.36 + 0.05 * sin(v.x * 6) * sin(v.y * 7))
    count, middle = 14, 1.925
    for k in range(count):
        a = TAU * (k + 0.5) / count
        big = k % 2 == 0
        r, n = (0.425, 16) if big else (0.385, 14)
        color, deep = ("gold", "gold_dark") if big else ("copper", "wood_dark")
        spin = a + (pi / n if big else 0.0)
        at = (cos(a) * middle, sin(a) * middle)
        p.add(_paint(_turn(gear_shape(n, r - 0.030, 0.052), spin, at), 0.0205 if big else 0.0188, 0.010), color, tones=lambda v, t, w: 0.44 + 0.14 * w.z)
        p.add(_paint(_turn(circle(r * 0.72, 26), 0, at), 0.0226 if big else 0.0209, 0.003), deep, tones=lambda v, t, w: 0.44 + 0.12 * w.z)
        for q in range(5):  # kollarının arası
            b = spin + TAU * q / 5
            gap = [(cos(b + s * 0.42) * r * f, sin(b + s * 0.42) * r * f) for f, s in ((0.28, -0.7), (0.60, -1), (0.64, 0), (0.60, 1), (0.28, 0.7))]
            p.add(_paint([(at[0] + x, at[1] + y) for x, y in gap], 0.0243 if big else 0.0226, 0.002), "black", "matte", tones=_even(0.28))
        p.add(orb((r * 0.17, r * 0.17, 0.0085), (at[0], at[1], 0.0226 if big else 0.0209), 12, 4), color, tones=lambda v, t, w: 0.42 + 0.24 * w.z)
    _line(p, 1.380, 0.0255, 0.036)
    # Ortada güneş; göbeğine sandıklar gelir
    p.add(_disc([0.0, 0.70, 1.380], 96, lambda r, a: 0.0115, 0.0), "blue_dark", "matte", tones=lambda v, t, w: 0.44 + 0.05 * sin(v.x * 5) * sin(v.y * 6))
    for k in range(24):
        a = TAU * k / 24
        long, wide = (1.290, 0.115) if k % 2 == 0 else (1.050, 0.085)
        mid = 0.80
        for s in (-1, 1):
            half = [(0.52, 0.0), (mid, s * wide / 2), (long, 0.0)]
            p.add(_paint(_turn(half, a), 0.0190 if k % 2 == 0 else 0.0172, 0.006), "gold" if k % 2 == 0 else "copper", tones=_even(0.62 if s > 0 else 0.36))
    for k in range(24):
        a = TAU * (k + 0.5) / 24
        p.add(orb((0.018, 0.018, 0.005), (cos(a) * 1.235, sin(a) * 1.235, 0.0115), 6, 3), "cream", "glaze", tones=_even(0.70))
    p.add(_puff(circle(0.560, 40), 0.0220, 0.006), "gold", tones=lambda v, t, w: 0.42 + 0.14 * w.z)
    # Akreple yelkovan: on bir buçuğu biraz geçiyor, soygun saati
    for a, long, wide, z in ((HALF + 0.42, 2.330, 0.090, 0.0302), (HALF - TAU * 0.555, 3.300, 0.066, 0.0282)):
        hand = [(0.50, -wide * 0.5), (long * 0.70, -wide * 0.42), (long * 0.72, -wide * 1.30), (long * 0.79, -wide * 1.55), (long * 0.86, -wide * 0.95), (long, 0.0)]
        line = hand + [(x, -y) for x, y in hand[-2::-1]]
        p.add(_paint(_turn(line, a), z, 0.006), "black", "matte", tones=_even(0.50))
        inner = [(0.62, -wide * 0.16), (long * 0.68, -wide * 0.14), (long * 0.68, wide * 0.14), (0.62, wide * 0.16)]
        p.add(_paint(_turn(inner, a), z + STEP, 0.002), "gold", tones=_even(0.58))
        p.add(_paint(_turn(circle(wide * 0.78, 14, (long * 0.785, 0.0)), a), z + STEP, 0.002), "gold", tones=_even(0.58))
    return finish([p], reach=0.05)


# --- 4. Tablo evi: heykelin altındaki mermer yıldız ---

def plinth_star():
    p, dice = Piece("floor_plinth_star", smooth=34), random.Random(44)
    p.add(_disc([1.985, 2.060, 2.085, 2.100], 96, lambda r, a: {1.985: 0.0180, 2.060: 0.0180, 2.085: 0.0150}.get(r, 0.0060)), "stone", "matte", tones=lambda v, t, w: 0.38 + 0.05 * sin(v.x * 9) * sin(v.y * 8) - 0.14 * (v.z < 0.010))
    _line(p, 1.975, 0.0240, 0.024)
    # Bir mermer bir renkli dilimler
    p.add(_disc([1.540, 1.750, 1.975], 96, lambda r, a: 0.0080, 0.0), "black", "matte", tones=_even(0.30))
    for k in range(32):
        a0, a1 = TAU * (k - 0.5) / 32, TAU * (k + 0.5) / 32
        if k % 2:
            p.add(_wedge(1.545, 1.960, a0, a1, 0.006, 0.0185, 0.008, 3), "red", "glaze", tones=_grainy(0.44, dice, 0.03))
            a = TAU * k / 32
            p.add(_paint(_turn([(0.0, -0.095), (0.052, 0.0), (0.0, 0.095), (-0.052, 0.0)], a - HALF, (cos(a) * 1.752, sin(a) * 1.752)), 0.0210, 0.003), "purple", "matte", tones=_even(0.50))
        else:
            p.add(_wedge(1.545, 1.960, a0, a1, 0.006, 0.0185, 0.008, 3), "marble", "matte", tones=_grainy(0.42, dice, 0.05))
    _line(p, 1.540, 0.0240, 0.026)
    # Yıldız: her ucu bir açık bir koyu iki yarım
    p.add(_disc([0.0, 0.70, 1.10, 1.540], 96, lambda r, a: 0.0115, 0.0), "marble", "matte", tones=lambda v, t, w: 0.36 + 0.05 * sin(v.x * 6 + 2 * sin(v.y * 3)) * sin(v.y * 5))
    for k in range(8):  # arkadaki küçük uçlar
        a = TAU * (k + 0.5) / 8
        for s in (-1, 1):
            p.add(_paint(_turn([(0.40, 0.0), (0.720, s * 0.150), (1.240, 0.0)], a), 0.0146, 0.004), "purple", "matte", tones=_even(0.60 if s > 0 else 0.34))
    for k in range(8):
        a = TAU * k / 8
        for s in (-1, 1):
            p.add(_paint(_turn([(0.30, 0.0), (0.640, s * 0.265), (1.490, 0.0)], a), 0.0172, 0.004), "red" if k % 2 == 0 else "stone", "glaze" if k % 2 == 0 else "matte", tones=_even((0.58 if s > 0 else 0.32) + (0.0 if k % 2 == 0 else 0.06)))
    for k in range(8):  # uçların arasında baklavayla iki nokta
        a = TAU * (k + 0.5) / 8
        p.add(_paint(_turn([(1.310, 0.0), (1.400, -0.046), (1.490, 0.0), (1.400, 0.046)], a), 0.0150, 0.004), "gold", tones=_even(0.52))
        for x, y, r in ((1.400, 0.105, 0.026), (1.400, -0.105, 0.026), (1.285, 0.0, 0.016)):
            p.add(_paint(_turn(circle(r, 12, (x, y)), a), 0.0150, 0.004), "gold", tones=_even(0.52))
    _line(p, 0.760, 0.0240, 0.030)
    p.add(_disc([0.0, 0.40, 0.750], 64, lambda r, a: 0.0200, 0.0110), "stone", "matte", tones=lambda v, t, w: 0.44 + 0.05 * sin(v.x * 9) * sin(v.y * 10))
    for k in range(16):
        a = TAU * (k + 0.5) / 16
        p.add(orb((0.030, 0.030, 0.007), (cos(a) * 0.655, sin(a) * 0.655, 0.0200), 9, 4), "gold", tones=lambda v, t, w: 0.42 + 0.22 * w.z)
    return finish([p], reach=0.05)


# --- 9. Simyacının evi: kazanın çevresindeki tebeşir daire ---

def _glyph(kind, r):
    """Simya işaretleri: (yol, kapalı mı) listesi, birim çembere sığar."""
    ring_ = lambda q, x=0.0, y=0.0, n=18: ([(x + cos(TAU * k / n) * q, y + sin(TAU * k / n) * q) for k in range(n)], True)
    up = ([(0.0, 0.80), (0.78, -0.52), (-0.78, -0.52)], True)
    down = ([(0.0, -0.80), (0.78, 0.52), (-0.78, 0.52)], True)
    shapes = {
        "fire": [up], "water": [down], "air": [up, ([(-0.60, 0.06), (0.60, 0.06)], False)], "earth": [down, ([(-0.60, -0.06), (0.60, -0.06)], False)],
        "sun": [ring_(0.72), ring_(0.13, n=8)],
        "moon": [([(cos(a) * 0.78, sin(a) * 0.78) for a in [0.9 + (TAU - 1.8) * k / 14 for k in range(15)]] + [(0.10 + cos(a) * 0.60, sin(a) * 0.60) for a in [TAU - 1.15 - (TAU - 2.3) * k / 12 for k in range(13)]], True)],
        "venus": [ring_(0.42, 0, 0.36), ([(0, -0.06), (0, -0.90)], False), ([(-0.34, -0.50), (0.34, -0.50)], False)],
        "mars": [ring_(0.46, -0.18, -0.24), ([(0.15, 0.09), (0.72, 0.72)], False), ([(0.28, 0.74), (0.74, 0.74), (0.74, 0.28)], False)],
        "mercury": [ring_(0.36, 0, 0.18), ([(0, -0.18), (0, -0.92)], False), ([(-0.30, -0.56), (0.30, -0.56)], False), ([(-0.36, 0.86), (-0.20, 0.62), (0.0, 0.54), (0.20, 0.62), (0.36, 0.86)], False)],
        "sulfur": [([(0.0, 0.84), (0.56, -0.02), (-0.56, -0.02)], True), ([(0, -0.02), (0, -0.90)], False), ([(-0.34, -0.46), (0.34, -0.46)], False)],
        "salt": [ring_(0.66), ([(-0.66, 0), (0.66, 0)], False)],
        "saturn": [([(-0.34, 0.60), (0.18, 0.60)], False), ([(-0.10, 0.88), (-0.10, -0.50)], False), ([(-0.10, 0.08), (0.16, 0.26), (0.40, 0.10), (0.34, -0.22), (0.12, -0.50), (0.22, -0.78), (0.46, -0.76)], False)],
    }
    return [([(x * r, y * r) for x, y in line], closed) for line, closed in shapes[kind]]


def alchemy_circle():
    p, dice = Piece("floor_alchemy_circle", smooth=34), random.Random(99)
    # Arduvaz levhalar: on iki dilimlik dış halka, ortada sekiz parça
    p.add(_disc([0.0, 1.20, 2.370, 2.392, 2.400], 96, lambda r, a: {2.392: 0.0070, 2.400: 0.0020}.get(r, 0.0090), -0.006), "black", "matte", tones=_even(0.22))
    slate = lambda: _grainy(0.47, dice, 0.045)
    for k in range(12):
        p.add(_wedge(1.800, 2.375, TAU * k / 12, TAU * (k + 1) / 12, 0.006, 0.0170, 0.010), "black", "matte", tones=slate())
    for k in range(8):
        p.add(_wedge(0.860, 1.800, TAU * (k + 0.22) / 8, TAU * (k + 1.22) / 8, 0.006, 0.0170, 0.010), "black", "matte", tones=slate())
    p.add(_disc([0.0, 0.50, 0.850], 48, lambda r, a: 0.0165, 0.0060), "black", "matte", tones=lambda v, t, w: 0.42 + 0.05 * sin(v.x * 8) * sin(v.y * 9))
    chalk = lambda v, t, w: 0.60 + 0.10 * sin(v.x * 37 + v.y * 13) * sin(v.y * 41)
    top = 0.0170 + STEP
    ink = lambda line, wide, color="cream", lift=0.0, closed=False: p.add(_stroke(line, wide, top + lift, closed=closed), color, "matte", tones=chalk)
    # Halkalar
    for r, wide in ((2.300, 0.030), (1.845, 0.026), (1.795, 0.014), (0.955, 0.024)):
        ink(_arc(r, 0, TAU, 96)[:-1], wide, closed=True)
    # İç içe iki üçgen ve uçlarındaki ayın halleri
    spikes = [(cos(HALF + TAU * k / 6) * 1.800, sin(HALF + TAU * k / 6) * 1.800) for k in range(6)]
    for s in (0, 1):
        tri = [spikes[s], spikes[s + 2], spikes[s + 4]]
        path = [(a[0] + (b[0] - a[0]) * t / 12, a[1] + (b[1] - a[1]) * t / 12) for a, b in zip(tri, tri[1:] + tri[:1]) for t in range(12)]
        ink(path, 0.034, "purple", STEP * (1 + s), True)
    for k, (x, y) in enumerate(spikes):
        x, y = x * 0.985, y * 0.985
        p.add(_paint([(x + a, y + b) for a, b in circle(0.265, 36)], top + STEP * 4, 0.006), "gold", tones=lambda v, t, w: 0.46 + 0.12 * w.z)
        p.add(_paint([(x + a, y + b) for a, b in circle(0.228, 32)], top + STEP * 5, 0.002), "blue_dark", "glaze", tones=_even(0.44))
        phase = (k - 3) / 3  # dolunay altta, hilaller yanda, yeni ay üstte
        half = [(cos(HALF + pi * i / 14) * 0.158, sin(HALF + pi * i / 14) * 0.158) for i in range(15)]
        if k == 0:
            p.add(_stroke([(x + cos(TAU * i / 26) * 0.150, y + sin(TAU * i / 26) * 0.150) for i in range(26)], 0.014, top + STEP * 6, closed=True), "yellow", "matte", tones=_even(0.56))
        else:
            side = -1 if phase < 0 else 1
            bulge = 1 - 2 * abs(phase)
            line = [(u * side, v) for u, v in half]
            line += [(u * side * -bulge if phase else -u, v) for u, v in half[-2:0:-1]]
            p.add(_paint([(x + a, y + b) for a, b in line], top + STEP * 6, 0.002), "yellow", "glaze", tones=_even(0.60))
        for i in range(3):
            a = 1.1 + 2.1 * i + k
            p.add(orb((0.0105, 0.0105, 0.004), (x + cos(a) * 0.192, y + sin(a) * 0.192, top + STEP * 5), 5, 3), "cream", "matte", tones=_even(0.80))
    # İşaret kuşağı
    for k, kind in enumerate(("fire", "sulfur", "sun", "air", "venus", "salt", "water", "mercury", "moon", "earth", "mars", "saturn")):
        a = HALF - TAU * (k + 0.5) / 12
        at = (cos(a) * 2.075, sin(a) * 2.075)
        for i, (line, closed) in enumerate(_glyph(kind, 0.172)):
            ink(_turn(line, a - HALF, at), 0.027, lift=STEP * (i % 2), closed=closed)
        b = HALF - TAU * k / 12
        if k % 2:
            p.add(_paint(_turn([(0.0, -0.085), (0.042, 0.0), (0.0, 0.085), (-0.042, 0.0)], b - HALF, (cos(b) * 2.075, sin(b) * 2.075)), top, 0.003), "green", "glaze", tones=_even(0.56))
    # Kazanın çevresinde ince çentikler ve harfe benzeyen işaretler
    for k in range(48):
        a = TAU * k / 48
        ink([(cos(a) * 0.985, sin(a) * 0.985), (cos(a) * (1.060 if k % 4 == 0 else 1.020), sin(a) * (1.060 if k % 4 == 0 else 1.020))], 0.011)
    for k in range(6):
        a = TAU * (k + 0.5) / 6 + HALF
        for line, closed in _glyph(("sun", "moon")[k % 2], 0.110):
            ink(_turn(line, a - HALF, (cos(a) * 1.235, sin(a) * 1.235)), 0.018, "green", 0.0, closed)
    # Kazandan sıçrayanlar ve unutulmuş tebeşir
    for x, y, size, color, seed in ((1.02, -1.18, 0.120, "green", 4), (-1.35, 0.42, 0.085, "purple", 9), (0.60, 1.42, 0.070, "green", 6)):
        rough = random.Random(seed)
        lobes = [(TAU * (k + rough.uniform(-0.3, 0.3)) / 7, rough.uniform(0.15, 0.50)) for k in range(7)]
        line = []
        for k in range(44):
            a = TAU * k / 44
            line.append((x + cos(a) * size * (0.62 + sum(tall * max(cos(a - w), 0) ** 30 for w, tall in lobes)), y + sin(a) * size * (0.62 + sum(tall * max(cos(a - w), 0) ** 30 for w, tall in lobes))))
        p.add(placed(_puff([(u - x, v - y) for u, v in line], 0.0030, 0.0030, loops=(1.0, 0.90, 0.60, 0.25)), (x, y, top + STEP * 3)), color, "glaze", tones=lambda v, t, w: 0.52 + 0.14 * (w.z - 0.9))
        for w, tall in lobes[::2]:
            far = size * (0.95 + tall * 1.3)
            p.add(orb((size * 0.10, size * 0.085, 0.004), (x + cos(w) * far, y + sin(w) * far, top + STEP * 3), 8, 3), color, "glaze", tones=_even(0.56))
    p.add(tube([(-0.62, -1.50, 0.0290), (-0.50, -1.535, 0.0290)], 0.0105, 7), "white", "matte", tones=lambda v, t, w: 0.56 + 0.12 * w.z)
    p.add(tube([(-0.44, -1.50, 0.0280), (-0.405, -1.47, 0.0280)], 0.0095, 7), "pink", "matte", tones=lambda v, t, w: 0.54 + 0.12 * w.z)
    return finish([p], reach=0.05)


# --- 8. Oyuncak şato: yılanlı merdivenli dev örtü ---

CELL, GRID = 0.890, 6


def _square(n):
    """1'den 36'ya karelerin ortası: alttan üste, bir sağa bir sola kıvrılarak."""
    row, col = divmod(n - 1, GRID)
    col = col if row % 2 == 0 else GRID - 1 - col
    return (col - (GRID - 1) / 2) * CELL, (row - (GRID - 1) / 2) * CELL


def _ladder(p, a, b):
    (x0, y0), (x1, y1) = a, b
    far = hypot(x1 - x0, y1 - y0)
    way = Vector(((x1 - x0) / far, (y1 - y0) / far, 0))
    side = Vector((-way.y, way.x, 0)) * 0.125
    base, tip = Vector((x0, y0, 0)) - way * 0.16, Vector((x1, y1, 0)) + way * 0.16
    z, count = 0.0300, int(far / 0.215)
    for k in range(count + 1):
        q = base + (tip - base) * (k + 0.6) / (count + 1.2)
        p.add(_stroke([tuple((q - side * 1.02)[:2]), tuple((q + side * 1.02)[:2])], 0.052, z, 0.005), "wood_light", "matte", tones=lambda v, t, w: 0.50 + 0.10 * w.z)
    for s in (-1, 1):
        p.add(_stroke([tuple((base + side * s)[:2]), tuple((tip + side * s)[:2])], 0.056, z + STEP * 1.5, 0.007), "wood", "matte", tones=lambda v, t, w: 0.48 + 0.10 * w.z)
        for k in range(count + 1):
            q = base + (tip - base) * (k + 0.6) / (count + 1.2) + side * s
            p.add(orb((0.0115, 0.0115, 0.0030), (q.x, q.y, z + STEP * 1.5), 6, 3), "gold", tones=_even(0.66))


def _snake(p, head, tail, color, band, waves, seed):
    """Başı yukarıdaki karede, kuyruğu aşağıda gülümseyen yılan."""
    (x0, y0), (x1, y1) = head, tail
    far = hypot(x1 - x0, y1 - y0)
    way = Vector(((x1 - x0) / far, (y1 - y0) / far, 0))
    side = Vector((-way.y, way.x, 0))
    n, sides = 78, 10
    path, radii = [], []
    for k in range(n + 1):
        t = k / n
        swing = 0.215 * sin(t * waves * pi + seed) * min(t * 5, 1.0) * (1 - 0.35 * t)
        q = Vector((x0, y0, 0)) + way * far * t + side * swing
        path.append((q.x, q.y, 0.0))
        radii.append(0.030 + 0.062 * min(t * 9 + 0.5, 1.0) * (1 - t) ** 0.55)
    verts, faces = tube(path, radii, sides)[:2]
    z = 0.0250
    verts = [Vector((v.x, v.y, z + v.z * 0.120)) for v in verts]
    dye = [band if (i // sides) % 7 in (2, 3) and i < n * sides else color for i in range(len(faces))]
    p.add((verts, faces), dye, "matte", tones=lambda v, t, w: 0.42 + 0.14 * w.z)
    lay = lambda shape: placed(shape, (x0, y0, 0), (0, 0, atan2(-way.y, -way.x) - HALF))
    skull = smooth_outline([(0.0, -0.100), (0.085, -0.050), (0.120, 0.045), (0.085, 0.135), (0.0, 0.170), (-0.085, 0.135), (-0.120, 0.045), (-0.085, -0.050)], 3)
    for s in (-1, 1):  # çatal dil
        p.add(lay(_stroke([(0.0, 0.150), (0.0, 0.235), (s * 0.030, 0.285)], 0.018, 0.0280 + 0.0016 * (s > 0), 0.004)), "red_dark", "matte", tones=_even(0.56))
    p.add(lay(_puff(skull, 0.0230, 0.0050, z=0.0080)), color, "matte", tones=lambda v, t, w: 0.44 + 0.14 * w.z)
    for s in (-1, 1):
        p.add(lay(orb((0.034, 0.040, 0.0042), (s * 0.052, 0.060, 0.0345), 12, 4)), "white", "glaze", tones=_even(0.66))
        p.add(lay(orb((0.018, 0.024, 0.0030), (s * 0.048, 0.072, 0.0375), 9, 4)), "black", "glaze", tones=_even(0.40))
        p.add(lay(orb((0.020, 0.014, 0.0030), (s * 0.082, 0.008, 0.0345), 8, 3)), "pink", "matte", tones=_even(0.56))


def snakes_and_ladders():
    p, dice = Piece("floor_snakes_ladders", smooth=40), random.Random(81)
    half = CELL * GRID / 2
    edge = 0.230
    # Kabarık kenar: iki renk bezden dört kol, köşelerinde düğme
    rows = [(0.0, 0.0140), (0.020, 0.0235), (edge * 0.5, 0.0275), (edge - 0.024, 0.0235), (edge, -0.004)]
    steps = 24
    for turn in range(4):
        spin = lambda shape: placed(shape, rot=(0, 0, HALF * turn))
        verts, faces = [], []
        for q, z in rows:
            for k in range(steps + 1):
                u = (2 * k / steps - 1) * (half + q)
                verts.append((u, -(half + q), z + 0.0016 * sin(u * 11 + turn) * (0.02 < q < edge - 0.03)))
        n = steps + 1
        faces = [[n * r + k, n * r + n + k, n * r + n + k + 1, n * r + k + 1] for r in range(len(rows) - 1) for k in range(steps)]
        p.add(spin(_flat(verts, faces)), "red", "matte", tones=lambda v, t, w: 0.44 + 0.05 * sin(v.x * 6) * sin(v.y * 7) - 0.12 * (v.z < 0.015))
        count = 34
        for k in range(count):  # kenar dikişi
            u = (k + 0.5) / count * 2 * half - half
            p.add(spin(_stroke([(u - 0.045, -(half + edge * 0.5)), (u + 0.045, -(half + edge * 0.5))], 0.020, 0.0315, 0.004)), "purple", "matte", tones=_even(0.54))
        x = half + edge * 0.5
        p.add(spin(placed(_puff(circle(0.100, 20), 0.0260, 0.0040, z=0.0080), (x, -x, 0))), "yellow", "glaze", tones=lambda v, t, w: 0.46 + 0.12 * w.z)
        for dx, dy in ((0.026, 0.026), (-0.026, 0.026), (0.026, -0.026), (-0.026, -0.026)):
            p.add(spin(orb((0.0120, 0.0120, 0.0030), (x + dx, dy - x, 0.0385), 6, 3)), "wood_dark", "matte", tones=_even(0.40))
    # Kareler: kapitone gibi kabarık, altı renk sırayla
    colors = ["pink", "yellow", "teal", "white", "orange", "blue"]
    outline = round_rect(CELL - 0.018, CELL - 0.018, 0.060, 2)
    for n in range(1, GRID * GRID + 1):
        x, y = _square(n)
        row = (n - 1) // GRID
        color = colors[(n - 1 + row) % 6]
        wool = dice.uniform(-0.03, 0.03)
        p.add(placed(_puff(outline, 0.0140, 0.0075, loops=(1.0, 0.94, 0.74, 0.40)), (x, y, 0)), color, "matte",
              tones=lambda v, t, w, wool=wool: 0.46 + wool + 7.0 * max(v.z - 0.0180, -0.008))
        if n in (1, 36):
            continue
        for path, closed in writing(str(n), 0.150):
            p.add(_stroke([(x - 0.245 + u, y + 0.265 + v) for u, v in path], 0.030, 0.0242, closed=closed), "black", "matte", tones=_even(0.44))
    p.add(_paint([(-half, -half), (half, -half), (half, half), (-half, half)], 0.0040, 0.002), "wood_dark", "matte", tones=_even(0.34))
    # Başlangıçta ok, bitişte taçlı yıldız
    x, y = _square(1)
    p.add(_paint([(x + u, y + v) for u, v in ((-0.28, -0.075), (0.02, -0.075), (0.02, -0.20), (0.30, 0.0), (0.02, 0.20), (0.02, 0.075), (-0.28, 0.075))], 0.0245, 0.004), "green", "matte", tones=_even(0.44))
    x, y = _square(36)
    star = smooth_outline([(cos(HALF + pi * k / 5) * (0.345 if k % 2 == 0 else 0.165), sin(HALF + pi * k / 5) * (0.345 if k % 2 == 0 else 0.165)) for k in range(10)], 2)
    p.add(placed(_puff(star, 0.0175, 0.0050, z=0.0080), (x, y - 0.01, 0)), "gold", tones=lambda v, t, w: 0.44 + 0.16 * w.z)
    crown = [(-0.105, -0.070), (0.105, -0.070), (0.125, 0.085), (0.058, 0.020), (0.0, 0.110), (-0.058, 0.020), (-0.125, 0.085)]
    p.add(_paint([(x + u, y - 0.01 + v) for u, v in crown], 0.0345, 0.004), "red_dark", "glaze", tones=_even(0.52))
    # Merdivenler yukarı, yılanlar aşağı
    for a, b in ((2, 13), (6, 17), (20, 33)):
        _ladder(p, _square(a), _square(b))
    for head, tail, color, band, waves, seed in ((35, 15, "green", "yellow", 3.8, 0.4), (16, 4, "blue", "white", 2.8, 2.2), (30, 18, "orange", "red_dark", 2.6, 1.0)):
        _snake(p, _square(head), _square(tail), color, band, waves, seed)
    return finish([p], reach=0.05)


# --- 8. Oyuncak müzesi: tren yolu halısı ---

RAILWAY = (3.05, 1.45, 1.30)     # m, tren yolunun yarı boyu, yarı eni, köşesinin yarıçapı


def _loop(grow, steps=11):
    """Tren yolunun ortasından `grow` kadar dışarıda dolanan çizgi."""
    half, deep, r = RAILWAY[0] + grow, RAILWAY[1] + grow, RAILWAY[2] + grow
    return [(x, y) for x, y in round_rect(2 * half, 2 * deep, r, steps)]


def _along(line, far):
    """Kapalı çizgide baştan `far` m ilerideki nokta ve yönü."""
    for a, b in zip(line, line[1:] + line[:1]):
        long = hypot(b[0] - a[0], b[1] - a[1])
        if far <= long:
            return (a[0] + (b[0] - a[0]) * far / long, a[1] + (b[1] - a[1]) * far / long), atan2(b[1] - a[1], b[0] - a[0])
        far -= long
    return line[0], 0.0


def railway():
    """Keçe çayır, çevresinde dönen tren yolu; ortasında göl, köprülü yol, ağaçlar ve istasyon."""
    p, dice = Piece("floor_railway", smooth=40), random.Random(88)
    cloudy = lambda base, deep=0.05: lambda v, t, w: base + deep * sin(v.x * 2.3 + 1.0) * sin(v.y * 2.9) + 0.02 * sin(v.x * 31) * sin(v.y * 29)
    p.add(_puff(_loop(0.62, 9), 0.0120, 0.0060, loops=(1.0, 0.990, 0.96, 0.60)), "green", "matte", tones=cloudy(0.44))
    p.add(_stroke(_loop(0.56, 9), 0.075, 0.0215, 0.006, closed=True), "red", "matte", tones=_even(0.46))
    edge = _loop(0.56, 9)
    around = sum(hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(edge, edge[1:] + edge[:1]))
    for k in range(72):     # kenar dikişi
        (x, y), a = _along(edge, around * (k + 0.5) / 72)
        p.add(_stroke([(x - cos(a) * 0.045, y - sin(a) * 0.045), (x + cos(a) * 0.045, y + sin(a) * 0.045)], 0.018, 0.0245, 0.004), "purple", "matte", tones=_even(0.56))
    # Tren yolu: çakıl, traversler, iki ray
    track = _loop(0.0)
    p.add(_stroke(track, 0.50, 0.0200, 0.005, closed=True), "cream", "matte", tones=cloudy(0.40, 0.03))
    long = sum(hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(track, track[1:] + track[:1]))
    for k in range(64):
        (x, y), a = _along(track, long * (k + 0.5) / 64)
        u, v = (cos(a), sin(a)), (-sin(a), cos(a))
        bar = [(x + u[0] * i * 0.042 + v[0] * j * 0.205, y + u[1] * i * 0.042 + v[1] * j * 0.205) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        tone = 0.44 + dice.uniform(-0.06, 0.06)
        p.add(_paint(bar, 0.0250, 0.006), "wood", "matte", tones=_even(tone))
    for s in (1, -1):
        p.add(_stroke(_loop(s * 0.125), 0.040, 0.0310, 0.008, closed=True), "steel", tones=_even(0.56))
    # Göl ve içinden geçen yol
    pond = smooth_outline([(0.25, 0.10), (0.75, -0.62), (1.55, -0.70), (2.05, -0.20), (1.75, 0.42), (0.95, 0.62)], 5)
    shore = smooth_outline([(0.14, 0.12), (0.69, -0.74), (1.58, -0.82), (2.18, -0.20), (1.83, 0.52), (0.94, 0.74)], 5)
    p.add(_paint(shore, 0.0200, 0.004), "yellow", "matte", tones=_even(0.44))
    p.add(_paint(pond, 0.0225, 0.004), "blue", "glaze", tones=_even(0.50))
    for x, y in ((0.80, -0.20), (1.42, 0.16), (1.62, -0.42)):
        p.add(_stroke([(x - 0.13, y), (x - 0.065, y + 0.035), (x, y), (x + 0.065, y + 0.035), (x + 0.13, y)], 0.020, 0.0245), "white", "matte", tones=_even(0.56))
    road = smooth_outline([(-2.30, -0.75), (-1.55, -0.88), (-0.75, -0.55), (-0.30, 0.10), (-0.75, 0.72), (-1.60, 0.88), (-2.30, 0.62), (-2.52, -0.05)], 6)
    p.add(_stroke(road, 0.300, 0.0210, 0.004, closed=True), "stone", "matte", tones=_even(0.36))
    lane = sum(hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(road, road[1:] + road[:1]))
    for k in range(22):
        (x, y), a = _along(road, lane * (k + 0.5) / 22)
        p.add(_stroke([(x - cos(a) * 0.065, y - sin(a) * 0.065), (x + cos(a) * 0.065, y + sin(a) * 0.065)], 0.024, 0.0235), "white", "matte", tones=_even(0.56))
    # Yukarıdan görünen ağaçlar, evler ve istasyon
    for x, y, r in ((0.10, -0.86, 0.21), (-0.22, -0.60, 0.16), (2.38, 0.52, 0.19), (0.30, 0.86, 0.20), (2.42, -0.66, 0.17)):
        crown = [(x + cos(TAU * k / 24) * r * (1 + 0.09 * cos(6 * TAU * k / 24)), y + sin(TAU * k / 24) * r * (1 + 0.09 * cos(6 * TAU * k / 24))) for k in range(24)]
        p.add(_paint(crown, 0.0240, 0.006), "green" if r > 0.18 else "teal", "matte", tones=_even(0.24 if r > 0.18 else 0.40))
        for a in (0.4, 2.5, 4.6):
            p.add(_paint([(x + cos(a) * r * 0.5 + cos(TAU * k / 9) * 0.026, y + sin(a) * r * 0.5 + sin(TAU * k / 9) * 0.026) for k in range(9)], 0.0262), "ruby", "glaze", tones=_even(0.52))
    for x, y, a, wall, roof in ((-1.95, 0.20, 0.2, "cream", "ruby"), (-1.42, -0.20, -0.25, "yellow", "blue"), (-1.00, 0.24, 0.1, "pink", "teal")):
        spot = lambda line: _turn(line, a, (x, y))
        p.add(_paint(spot([(-0.17, -0.20), (0.17, -0.20), (0.17, 0.06), (-0.17, 0.06)]), 0.0230, 0.006), wall, "matte", tones=_even(0.50))
        p.add(_paint(spot([(-0.23, 0.05), (0.23, 0.05), (0.0, 0.26)]), 0.0255, 0.006), roof, "matte", tones=_even(0.50))
        p.add(_paint(spot([(-0.045, -0.20), (0.045, -0.20), (0.045, -0.05), (-0.045, -0.05)]), 0.0250), "wood_dark", "matte", tones=_even(0.44))
        for s in (1, -1):
            p.add(_paint(spot([(s * 0.11 - 0.030, -0.08), (s * 0.11 + 0.030, -0.08), (s * 0.11 + 0.030, -0.02), (s * 0.11 - 0.030, -0.02)]), 0.0250), "blue_dark", "glaze", tones=_even(0.46))
    return finish([p], reach=0.05)


CATALOG = {"decor": {f"floor_{name}": (lambda make=make: _pressed(make)) for name, make in {
    "clock_dial": dial, "plinth_star": plinth_star, "alchemy_circle": alchemy_circle, "snakes_ladders": snakes_and_ladders, "railway": railway}.items()}}
