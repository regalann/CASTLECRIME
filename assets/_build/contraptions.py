"""Elle kullanılan düzenekler: guguklu saat, müzik kutusu, papağan kafesi ile örtüsü, havalandırma ve kolu.

Boyla ilgili düzeneklerin başlangıç noktası yerdedir; uzun oyuncunun tuttuğu kırmızı topuz hep HIGH yüksekliğindedir.
"""
import random
from math import cos, pi, sin

from castle_kit import HIGH
from gilding import (HALF, Piece, Vector, ball, band, beads, box, curve, cylinder, finish, joined, leaf, melted, moulding, orb, placed,
                     ring, slab, spiral, tube, turned, wire)


def knob(p, at, size=1.0):
    """Uzun oyuncunun tutacağı kırmızı topuz: bütün yüksek düzeneklerde aynıdır."""
    p.add(orb(0.065 * size, at, 14, 9), "red", "glaze", lift=0.10)


def heart(w, n=18):
    """Kalp; ortası başlangıç noktasındadır, eni w."""
    out = []
    for i in range(n):
        t = 2 * pi * (i + 0.5) / n
        out.append((16 * sin(t) ** 3 / 32 * w, (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t) + 2.5) / 32 * w))
    return out


def grown(outline, k):
    return [(x * k, z * k) for x, z in outline]


def chain(p, x, y, top, low, color="gold", r=0.016):
    """Sırayla dönen halkalardan zincir."""
    n = max(round((top - low) / (r * 2.5)), 1)
    step = (top - low) / n
    p.add(joined([ring(r, r * 0.30, (x, y, top - step * (i + 0.5)), 6, (HALF, 0, HALF * (i % 2)), 4, (0.72, 1.12)) for i in range(n)]), color, lift=0.06)


# --- Guguklu saat ---

EAVE, RIDGE = (0.805, 2.780), (0.0, 3.457)  # çatının ön kenarı: saçak ve tepe (x, z)


def _slope(s, t, out=0.0):
    """Çatının ön kenarında yer: t 0 saçak, 1 tepe; out: çatıya dik uzaklık."""
    dx, dz = RIDGE[0] - EAVE[0], RIDGE[1] - EAVE[1]
    k = (dx * dx + dz * dz) ** 0.5
    return s * (EAVE[0] + dx * t + out * dz / k), EAVE[1] + dz * t - out * dx / k


def _pine_cone(p, x, y, top):
    p.add(turned([(0.008, top + 0.012), (0.014, top + 0.004), (0.020, top - 0.012), (0.038, top - 0.050), (0.040, top - 0.100), (0.026, top - 0.165), (0.0, top - 0.205)], 10, (x, y, 0)), "wood_dark", "matte", lift=-0.10)
    scale = leaf(0.040, 0.036, 0.012, bend=0.008, ribs=2)
    rows = ((0.036, 0.034, 7), (0.062, 0.043, 8), (0.090, 0.045, 8), (0.118, 0.041, 8), (0.146, 0.032, 7), (0.172, 0.020, 5))
    p.add(joined([placed(placed(scale, rot=(0.42, pi, 0)), (x + sin(a) * r, y - cos(a) * r, top - down + 0.026), (0, 0, a))
                  for i, (down, r, n) in enumerate(rows) for a in (2 * pi * (k + 0.5 * (i % 2)) / n for k in range(n))]), "wood", "matte", lift=0.12)
    p.add(orb(0.012, (x, y, top + 0.012), 7, 4), "gold", lift=0.1)


def cuckoo_clock():
    """Guguklu saat. Arkası duvara dayanır, başlangıç noktası duvarın dibinde yerdedir.
    shutter üstten menteşelidir ve topuzu HIGH'tadır; bird_spring z ölçeğiyle uzar:
    kuşun yeri y = 2,385, z = 0,06 + 0,30 * ölçek."""
    p = Piece("cuckoo_clock", smooth=40)
    low, high, w, d = 1.52, 2.92, 0.62, 0.50
    hx, h0, h1 = 0.25, 2.34, 2.83  # kapağın boşluğu
    # Gövde: dik tahtalar, ortada kuşun yuvası
    p.add(box((2 * w - 0.03, 0.030, high - low), (0, -0.015, (low + high) / 2), 0), "wood_dark", "matte", lift=-0.10)
    for s in (1, -1):
        for i in range(3):
            p.add(box((0.040, 0.150, high - low - 0.01), (s * (w - 0.020), -0.105 - 0.157 * i, (low + high) / 2), 0.008), "wood", "matte", lift=(0.03, -0.05, 0.0)[i])
        for k, (x0, x1) in enumerate(((0.255, 0.425), (0.431, 0.597))):
            p.add(box((x1 - x0, 0.040, high - low - 0.01), (s * (x0 + x1) / 2, -d + 0.020, (low + high) / 2), 0.008), "wood", "matte", lift=(0.05, -0.02)[(k + (s > 0)) % 2])
        p.add(box((0.247, 0.040, h0 - low - 0.005), (s * 0.1255, -d + 0.020, (low + h0) / 2), 0.008), "wood", "matte", lift=0.04 * s)
        p.add(box((0.020, 0.430, h1 - h0 + 0.05), (s * 0.262, -0.245, (h0 + h1) / 2), 0), "wood_dark", "matte", lift=-0.20)
    for z in (h0 - 0.015, h1 + 0.015):
        p.add(box((0.520, 0.440, 0.020), (0, -0.250, z), 0), "wood_dark", "matte", lift=-0.20)
    p.add(box((0.515, 0.040, high - h1 - 0.005), (0, -d + 0.020, (h1 + high) / 2), 0.006), "wood", "matte")
    # Üçgen alınlık: sıvalı duvar, ahşap çatkı, içinde ışığı yanan kalp pencere
    p.add(slab([(-w + 0.01, high - 0.02), (w - 0.01, high - 0.02), (0, high + 0.50)], d - 0.060, (0, -d / 2 - 0.012, 0)), "cream", "matte", lift=-0.04)
    p.add(box((2 * w + 0.04, 0.060, 0.070), (0, -d + 0.008, high + 0.012), 0.012), "wood_dark", "matte", lift=0.10)
    for s in (1, -1):
        p.add(placed(box((0.046, 0.026, 0.400), (0, 0, 0), 0.006), (s * 0.300, -d - 0.002, high + 0.120), (0, s * 0.62, 0)), "wood_dark", "matte", lift=0.08)
    p.add(slab(grown(heart(0.210), 1.0), 0.030, (0, -d + 0.004, high + 0.215)), "wood_dark", "matte", lift=0.12)
    p.add(slab(heart(0.150), 0.036, (0, -d + 0.002, high + 0.215)), "yellow", "flame", tones=[0.62] * 20)
    p.add(joined([box((0.012, 0.010, 0.140), (0, -d - 0.018, high + 0.210), 0), box((0.150, 0.010, 0.012), (0, -d - 0.018, high + 0.225), 0)]), "wood_dark", "matte", lift=0.10)
    # Taban: basamaklı silme, altında dilimli önlük
    for size, z in (((1.440, 0.580, 0.040), 1.535), ((1.390, 0.555, 0.030), 1.500), ((1.330, 0.525, 0.024), 1.474)):
        p.add(box(size, (0, -size[1] / 2, z), 0.010), "wood_dark", "matte", lift=0.08)
    apron = [(-0.600, 1.470)]
    for i in range(8):
        apron += [(-0.600 + 0.150 * (i + t), 1.440 - 0.052 * sin(pi * t) - 0.030 * (1 - abs(i - 3.5) / 3.5)) for t in (0.10, 0.30, 0.50, 0.70, 0.90)]
    p.add(slab(apron + [(0.600, 1.470)], 0.030, (0, -0.480, 0)), "wood_light", "matte", lift=0.02)
    for i in range(7):
        p.add(orb((0.013, 0.010, 0.013), (-0.450 + 0.150 * i, -0.496, 1.448 - 0.022 * (1 - abs(i - 3) / 3)), 7, 4), "red", "glaze", lift=0.08)
    # Köşelerde burmalı direkler
    for s in (1, -1):
        shaft = [(0.040, 1.556), (0.040, 1.590), (0.028, 1.602), (0.036, 1.618), (0.026, 1.632)]
        shaft += [(0.032, 1.650 + 1.160 * k / 12, 0.24) for k in range(13)]
        shaft += [(0.026, 2.828), (0.036, 2.842), (0.028, 2.858), (0.042, 2.872), (0.042, 2.896)]
        p.add(turned(shaft, 18, (s * 0.600, -d - 0.018, 0), lobes=6, twist=5.2), "wood_light", "matte", lift=0.05)
        for z in (1.636, 2.824):
            p.add(ring(0.031, 0.008, (s * 0.600, -d - 0.018, z), 12, tube_sides=5), "gold", lift=0.05)
    # Kadran
    at = Vector((0, -d, 1.930))
    face = turned([(0.300, 0), (0.300, 0.012), (0, 0.014)], 40, at, (HALF, 0, 0))
    p.draw(face, "clock", lambda v, f: (0.5 + v.x / 0.600 * 0.98, 0.5 + (v.z - at.z) / 0.600 * 0.98))
    p.add(band([(0.292, 0), (0.392, 0), (0.392, 0.018), (0.374, 0.036), (0.352, 0.034), (0.340, 0.050), (0.318, 0.046), (0.296, 0.024)], 40, at, (HALF, 0, 0)), "wood_dark", "matte", lift=0.10)
    p.add(band([(0.292, 0.010), (0.316, 0.044), (0.312, 0.054), (0.298, 0.050), (0.284, 0.018)], 40, at, (HALF, 0, 0)), "gold", lift=0.04)
    p.add(placed(beads(0.364, 0.0095, 36, 0.036), at, (HALF, 0, 0)), "gold", lift=0.14)
    # İki yandan kadranı saran çobanpüskülü
    for s in (1, -1):
        vine = curve([(s * 0.060, -d - 0.022, 1.572), (s * 0.240, -d - 0.030, 1.590), (s * 0.400, -d - 0.030, 1.700), (s * 0.480, -d - 0.026, 1.880), (s * 0.470, -d - 0.026, 2.080), (s * 0.400, -d - 0.024, 2.230)], 3)
        p.add(tube(vine, [0.011 - 0.006 * i / (len(vine) - 1) for i in range(len(vine))], 5), "wood_dark", "matte", lift=0.10)
        for i, v in enumerate(vine[1:]):
            way = vine[i + 1] - vine[i]
            along = -s * (0.95 if i % 2 else -0.95) + (Vector((0, 0, 1)).rotation_difference(way.normalized()).to_euler().y)
            long = 0.135 + 0.022 * (i % 3)
            p.add(placed(leaf(long, long * 0.52, 0.016, bend=0.016, curl=0.05), (v.x, v.y - 0.004 - 0.003 * (i % 2), v.z), (0, along, 0)), "green", "glaze", lift=(0.02, -0.10, 0.10)[i % 3])
        for i in (3, 8, 12):
            v = vine[i]
            for k, (dx, dz) in enumerate(((0.020, 0.008), (-0.016, 0.014), (0.002, -0.020))):
                p.add(orb(0.0185, (v.x + dx, v.y - 0.026 - 0.004 * k, v.z + dz), 9, 6), "red", "glaze", lift=0.12)
    p.add(placed(leaf(0.110, 0.070, 0.018, bend=0.012), (0, -d - 0.020, 1.560), (0, 0, 0)), "green", "glaze", lift=0.06)
    # Kuş kapısının çevresi: eşik, iki direkçik, kemerli saçak
    p.add(box((0.680, 0.100, 0.030), (0, -d - 0.040, h0 - 0.022), 0.008), "wood_light", "matte", lift=0.06)
    p.add(box((0.610, 0.070, 0.022), (0, -d - 0.028, h0 - 0.046), 0.006), "wood_dark", "matte", lift=0.08)
    for s in (1, -1):
        p.add(turned([(0.024, h0 - 0.008), (0.026, h0 + 0.010), (0.016, h0 + 0.022), (0.019, h0 + 0.060), (0.021, h0 + 0.240), (0.018, h1 - 0.040), (0.016, h1 - 0.022), (0.026, h1 - 0.010), (0.026, h1 + 0.008)], 12, (s * 0.288, -d - 0.030, 0)), "wood_light", "matte", lift=0.06)
        p.add(ring(0.020, 0.0055, (s * 0.288, -d - 0.030, h0 + 0.150), 10, tube_sides=4), "gold")
        p.add(wire(spiral((s * 0.262, -d - 0.030, h1 + 0.058), pi if s > 0 else 0, -s, 0.034, 0.010, 1.0, 8), [0.012, 0.010, 0.007], 6, 1), "wood_light", "matte", lift=0.12)
    p.add(box((0.680, 0.080, 0.026), (0, -d - 0.032, h1 + 0.020), 0.008), "wood_light", "matte", lift=0.08)
    # Çatı: iki eğik tahta, üstünde beş sıra yuvarlak uçlu padavra
    deep = 0.660
    tilt = 0.699
    for s in (1, -1):
        cx, cz = _slope(s, 0.5, -0.045)
        p.add(box((1.030, deep, 0.050), (cx, -deep / 2, cz), 0.010, (0, s * tilt, 0)), "wood_dark", "matte", lift=-0.05)
        for r in range(5):
            for k in range(6):
                wide, long = deep / 6 - 0.006, 0.250
                q = [(-wide / 2, 0), (wide / 2, 0), (wide / 2, -long * 0.72), (wide * 0.34, -long * 0.93), (0, -long), (-wide * 0.34, -long * 0.93), (-wide / 2, -long * 0.72)]
                x, z = _slope(s, 0.235 + 0.190 * r, 0.000)
                y = -deep / 6 * (k + 0.5) if r % 2 else -deep / 6 * (k + 0.5)
                tile = placed(slab(q, 0.022), (0, 0, 0), (0, 0, s * HALF))  # yüzü +X'e (sağ yamaç) bakar
                tile = placed(tile, (x, y, z + 0.004), (0, -s * (HALF - tilt - 0.075), 0))
                p.add(tile, "green", "matte", lift=0.05 * ((r * 5 + k * 3) % 4 - 1.5) - 0.06)
    # Saçağın alnı ve üstündeki kar
    for s in (1, -1):
        (x0, z0), (x1, z1) = _slope(s, -0.010, -0.040), _slope(s, 1.0, -0.040)
        board = [Vector((x0, -deep - 0.008, z0)), Vector((x1, -deep - 0.008, z1))]
        mid = (board[0] + board[1]) / 2
        p.add(box((1.050, 0.030, 0.088), mid, 0.008, (0, s * tilt, 0)), "wood_light", "matte", lift=0.04)
        for k in range(7):
            q = board[0].lerp(board[1], (k + 0.7) / 7.6)
            p.add(placed(turned([(0.020, 0), (0.022, 0.006), (0.010, 0.012), (0, 0.013)], 10), (q.x, q.y - 0.014, q.z), (HALF, 0, 0)), "red", "glaze", lift=0.08)
    dice = random.Random(12)
    snow = []
    for s in (1, -1):
        for k in range(15):
            t = k / 14
            x, z = _slope(s, t, 0.026)
            snow.append(orb((0.058, 0.052, 0.044 + 0.010 * (k % 2)), (x, -deep + 0.018, z), 8, 6))
            if k % 2 == 0 and k < 14:  # alına sarkan damlalar
                drop = dice.uniform(0.045, 0.105)
                snow.append(tube([(x, -deep - 0.018, z), (x, -deep - 0.026, z - drop * 0.6), (x, -deep - 0.024, z - drop)], [0.034, 0.030, 0.022], 7))
        for k in range(4):  # saçağın ucunda
            x, z = _slope(s, 0.0, 0.020)
            snow.append(orb((0.050, 0.060, 0.034), (x - s * 0.010, -0.10 - 0.16 * k, z), 8, 5))
    for k in range(9):
        snow.append(orb((0.086, 0.060, 0.046), (0, -0.045 - 0.070 * k, RIDGE[1] + 0.036), 9, 6))
    p.add(melted(snow, 0.017, 4200), "white", "matte", lift=0.10)
    # Tuğla baca
    for i in range(4):
        p.add(box((0.150 + 0.004 * (i % 2), 0.150 + 0.004 * (i % 2), 0.066), (0.390, -0.230, 3.150 + 0.069 * i), 0.008), "red", "matte", lift=-0.06 + 0.05 * (i % 2))
    p.add(box((0.186, 0.186, 0.034), (0.390, -0.230, 3.408), 0.008), "stone", "matte", lift=0.06)
    p.add(melted([orb((0.090, 0.090, 0.034), (0.390, -0.230, 3.436), 10, 6), orb((0.050, 0.060, 0.034), (0.420, -0.250, 3.448), 8, 5)], 0.016, 260), "white", "matte", lift=0.10)
    # Zincirler ve kozalak ağırlıklar
    for s, drop in ((1, 0.98), (-1, 0.72)):
        chain(p, s * 0.300, -0.275, 1.470, 1.520 - drop)
        _pine_cone(p, s * 0.300, -0.275, 1.505 - drop)

    hour = Piece("hour_hand", (0, -d - 0.040, 1.930))
    minute = Piece("minute_hand", (0, -d - 0.052, 1.930))
    for q, long, wide, y in ((hour, 0.175, 0.052, -d - 0.034), (minute, 0.250, 0.040, -d - 0.046)):
        hand = [(-0.009, -0.045), (0.009, -0.045), (0.007, long * 0.48), (wide / 2, long * 0.60), (wide * 0.30, long * 0.72), (0.006, long * 0.78), (0, long),
                (-0.006, long * 0.78), (-wide * 0.30, long * 0.72), (-wide / 2, long * 0.60), (-0.007, long * 0.48)]
        q.add(slab(hand, 0.008, (0, y, 1.930)), "blue_dark", "glaze", lift=-0.10)
    minute.add(turned([(0.024, 0), (0.022, 0.012), (0.010, 0.020), (0, 0.021)], 14, (0, -d - 0.048, 1.930), (HALF, 0, 0)), "gold", lift=0.10)

    pendulum = Piece("pendulum", (0, -0.175, 1.50))
    y = -0.175
    pendulum.add(cylinder(0.011, 0.760, (0, y, 0.740), 8), "gold")
    pendulum.add(turned([(0.012, 0.900), (0.022, 0.912), (0.013, 0.926), (0.020, 0.940), (0.012, 0.952)], 10, (0, y, 0)), "gold", lift=0.06)
    turn = lambda shape: placed(shape, (0, y, 0.700), (HALF, 0, 0))
    pendulum.add(turn(turned([(0.112, -0.012), (0.130, -0.004), (0.130, 0.008), (0.116, 0.018), (0.104, 0.012), (0.060, 0.022), (0, 0.026)], 28)), "gold", lift=0.02)
    pendulum.add(turn(beads(0.122, 0.0065, 24, 0.014)), "gold", lift=0.16)
    pendulum.add(slab(heart(0.110), 0.018, (0, y - 0.024, 0.702)), "red", "glaze", lift=0.06)
    for s in (1, -1):
        pendulum.add(placed(leaf(0.110, 0.052, 0.014, bend=0.006), (s * 0.020, y - 0.012, 0.590), (0, s * 2.25, 0)), "green", "glaze", lift=0.04)
        pendulum.add(placed(leaf(0.090, 0.044, 0.012, bend=0.006), (s * 0.016, y - 0.014, 0.822), (0, s * 0.85, 0)), "green", "glaze", lift=0.04)
    pendulum.add(orb(0.020, (0, y - 0.014, 0.576), 9, 6), "red", "glaze", lift=0.10)

    spring = Piece("bird_spring", (0, -0.060, h0 + 0.030))
    z = h0 + 0.030
    for i in range(6):  # açılıp kapanan makas
        a, b = -0.060 - 0.050 * i, -0.060 - 0.050 * (i + 1)
        for s in (1, -1):
            spring.add(tube([(-s * 0.090, a, z + 0.006 * s), (s * 0.090, b, z + 0.006 * s)], 0.0090, 6, 0.55), "steel", lift=0.04)
            spring.add(orb((0.0100, 0.0100, 0.0160), (s * 0.090, b, z), 7, 4), "gold", lift=0.08)
    spring.add(turned([(0.105, z + 0.004), (0.112, z + 0.010), (0.108, z + 0.018), (0, z + 0.019)], 16, (0, -0.330, 0), squash=(1, 0.42)), "wood", "matte", lift=0.06)

    shutter = Piece("shutter", (0, -d - 0.020, h1))
    y = -d - 0.020
    for s in (1, -1):
        x = s * 0.1235
        shutter.add(box((0.236, 0.030, h1 - h0 - 0.012), (x, y, (h0 + h1) / 2), 0.008), "green", "glaze", lift=-0.12)
        shutter.add(moulding(0.206, 0.440, [(0, 0), (0.002, 0.012), (0.010, 0.016), (0.022, 0.006), (0.022, 0)], (x, y - 0.014, h0 + 0.025)), "green", "glaze", lift=0.06)
        shutter.add(slab(heart(0.110), 0.016, (x, y - 0.018, h0 + 0.360)), "cream", "glaze", lift=0.06)
        for k in range(3):  # panjur çıtaları
            shutter.add(box((0.158, 0.010, 0.030), (x, y - 0.020, h0 + 0.085 + 0.055 * k), 0.003, (0.5, 0, 0)), "green", "glaze", lift=0.04)
        for t in (0.075, 0.415):
            shutter.add(slab([(0, -0.012), (s * 0.075, -0.016), (s * 0.090, 0), (s * 0.075, 0.016), (0, 0.012)], 0.012, (s * 0.243 - s * 0.090, y - 0.0315, h0 + t)), "gold", lift=0.04)
    shutter.add(turned([(0.040, 0), (0.044, 0.008), (0.026, 0.016), (0.018, 0.030), (0.018, 0.075)], 14, (0, y - 0.012, HIGH), (HALF, 0, 0)), "gold", lift=0.05)
    knob(shutter, (0, y - 0.120, HIGH), 0.85)
    return finish([p, hour, minute, pendulum, spring, shutter], floor=False, reach=0.14)


CATALOG = {"obstacles": {"cuckoo_clock": cuckoo_clock}}
