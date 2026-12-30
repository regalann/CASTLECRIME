"""Elle kullanılan düzenekler: guguklu saat, müzik kutusu, papağan kafesi ile örtüsü, havalandırma ve kolu, duvar kolu, gıcırdayan
tahtalar.

Boyla ilgili düzeneklerin başlangıç noktası yerdedir; uzun oyuncunun tuttuğu kırmızı topuz hep HIGH yüksekliğindedir.
"""
import random
from math import atan2, cos, pi, sin

from castle_kit import HIGH
from gilding import (HALF, Piece, Vector, ball, band, beads, box, curve, cylinder, finish, joined, leaf, melted, moulding, orb, placed,
                     ring, slab, spiral, spun, tube, turned, wire)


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
    scale = leaf(0.046, 0.042, 0.012, bend=0.008, ribs=1)
    rows = ((0.038, 0.034, 6), (0.070, 0.044, 7), (0.104, 0.043, 7), (0.138, 0.035, 6), (0.170, 0.021, 4))
    p.add(joined([placed(placed(scale, rot=(0.42, pi, 0)), (x + sin(a) * r, y - cos(a) * r, top - down + 0.026), (0, 0, a))
                  for i, (down, r, n) in enumerate(rows) for a in (2 * pi * (k + 0.5 * (i % 2)) / n for k in range(n))]), "wood", "matte", lift=0.12)
    p.add(orb(0.012, (x, y, top + 0.012), 7, 4), "gold", lift=0.1)


def cuckoo_clock():
    """Guguklu saat. Arkası duvara dayanır, başlangıç noktası duvarın dibinde yerdedir.
    shutter üstten menteşelidir ve topuzu HIGH'tadır; bird_spring z ölçeğiyle uzar:
    kuşun yeri y = 2,385, z = 0,06 + 0,30 * ölçek."""
    p = Piece("cuckoo_clock", smooth=40)
    low, high, w, d = 1.52, 2.92, 0.62, 0.50
    h0, h1 = 2.34, 2.83  # kapağın boşluğu
    # Gövde: dik tahtalar, ortada kuşun yuvası
    p.add(box((2 * w - 0.03, 0.030, high - low), (0, -0.018, (low + high) / 2), 0), "wood_dark", "matte", lift=-0.10)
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
    p.add(slab(heart(0.216), 0.030, (0, -d + 0.004, high + 0.215)), "wood_dark", "matte", lift=0.12)
    p.add(slab(heart(0.156), 0.020, (0, -d - 0.008, high + 0.215)), "yellow", "flame", lift=0.10)
    p.add(joined([box((0.011, 0.010, 0.140), (0, -d - 0.020, high + 0.210), 0), box((0.146, 0.010, 0.011), (0, -d - 0.020, high + 0.228), 0)]), "wood_dark", "matte", lift=0.10)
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
        shaft += [(0.032, 1.650 + 1.160 * k / 10, 0.24) for k in range(11)]
        shaft += [(0.026, 2.828), (0.036, 2.842), (0.028, 2.858), (0.042, 2.872), (0.042, 2.896)]
        p.add(turned(shaft, 12, (s * 0.600, -d - 0.018, 0), lobes=4, twist=4.4), "wood_light", "matte", lift=0.05)
        for z in (1.636, 2.824):
            p.add(ring(0.031, 0.008, (s * 0.600, -d - 0.018, z), 12, tube_sides=4), "gold", lift=0.05)
    # Kadran
    at = Vector((0, -d, 1.930))
    face = turned([(0.300, 0), (0.300, 0.012), (0, 0.014)], 40, at, (HALF, 0, 0))
    p.draw(face, "clock", lambda v, f: (0.5 + v.x / 0.600 * 0.98, 0.5 + (v.z - at.z) / 0.600 * 0.98))
    p.add(band([(0.292, 0), (0.392, 0), (0.392, 0.018), (0.374, 0.036), (0.352, 0.034), (0.340, 0.050), (0.318, 0.046), (0.296, 0.024)], 40, at, (HALF, 0, 0)), "wood_dark", "matte", lift=0.10)
    p.add(band([(0.292, 0.010), (0.316, 0.044), (0.312, 0.054), (0.298, 0.050), (0.284, 0.018)], 40, at, (HALF, 0, 0)), "gold", lift=0.04)
    p.add(placed(beads(0.364, 0.0105, 30, 0.036), at, (HALF, 0, 0)), "gold", lift=0.14)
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
                p.add(orb(0.0185, (v.x + dx, v.y - 0.026 - 0.004 * k, v.z + dz), 7, 5), "red", "glaze", lift=0.12)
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
                wide, long = deep / 6 - 0.006, 0.295
                q = [(-wide / 2, 0), (wide / 2, 0), (wide / 2, -long * 0.80), (wide * 0.34, -long * 0.95), (0, -long), (-wide * 0.34, -long * 0.95), (-wide / 2, -long * 0.80)]
                x, z = _slope(s, 0.270 + 0.186 * r, 0.000)
                y = -deep / 6 * (k + 0.5) - 0.002 * (r % 2)
                tile = placed(slab(q, 0.022), (0, 0, 0), (0, 0, s * HALF))  # yüzü +X'e (sağ yamaç) bakar
                tile = placed(tile, (x + s * 0.008, y, z + 0.012), (0, -s * (HALF - tilt - 0.075), 0))
                p.add(tile, "green", "matte", lift=0.05 * ((r * 5 + k * 3) % 4 - 1.5) - 0.06)
    # Saçağın alnı ve üstündeki kar
    for s in (1, -1):
        (x0, z0), (x1, z1) = _slope(s, -0.010, -0.040), _slope(s, 1.0, -0.040)
        board = [Vector((x0, -deep - 0.008, z0)), Vector((x1, -deep - 0.008, z1))]
        mid = (board[0] + board[1]) / 2
        p.add(box((1.050, 0.030, 0.088), mid, 0.008, (0, s * tilt, 0)), "wood_light", "matte", lift=0.04)
        for k in range(7):
            q = board[0].lerp(board[1], (k + 0.7) / 7.6)
            p.add(placed(turned([(0.022, 0), (0.016, 0.010), (0, 0.013)], 8), (q.x, q.y - 0.014, q.z), (HALF, 0, 0)), "red", "glaze", lift=0.08)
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
    p.add(melted(snow, 0.018, 2600), "white", "matte", lift=0.10)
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
    pendulum.add(turn(beads(0.122, 0.0075, 20, 0.014)), "gold", lift=0.16)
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


# --- Müzik kutusu ---

def pierced(outer, inner, y0, y1):
    """Ortası delik levha: aynı sayıda noktalı iki çevrenin (x, z) arası; önü y0'da, arkası y1'de."""
    n = len(outer)
    verts = [Vector((x, y, z)) for y in (y0, y1) for line in (outer, inner) for x, z in line]
    a, b, c, d = 0, n, 2 * n, 3 * n  # ön dış, ön iç, arka dış, arka iç
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces += [[a + i, a + j, b + j, b + i], [c + j, c + i, d + i, d + j], [a + j, a + i, c + i, c + j], [b + i, b + j, d + j, d + i]]
    return verts, faces


def oval(rx, rz, z, angles):
    return [(cos(a) * rx, z + sin(a) * rz) for a in angles]


def quaver(p, at, size, color="gold", mirror=1):
    """Kabartma nota: hangi dilde olursa olsun müzik."""
    x, y, z = at
    s = size * mirror
    p.add(placed(orb((0.30 * size, 0.10 * size, 0.21 * size), (0, 0, 0), 10, 6), (x - 0.12 * s, y, z - 0.42 * size), (0, -0.35 * mirror, 0)), color, lift=0.06)
    p.add(tube([(x + 0.13 * s, y, z - 0.40 * size), (x + 0.13 * s, y, z + 0.56 * size)], 0.040 * size, 6), color, lift=0.06)
    p.add(wire([(x + 0.13 * s, y, z + 0.54 * size), (x + 0.24 * s, y, z + 0.34 * size), (x + 0.42 * s, y, z + 0.20 * size), (x + 0.34 * s, y, z - 0.06 * size)], [0.075 * size, 0.085 * size, 0.055 * size, 0.012 * size], 6, 3, squash=0.6), color, lift=0.06)


def scroll(p, x, y, z, s, up, size, color="gold"):
    """Köşe süsü: iki kıvrım ile arasındaki yaprak; s ve up kıvrımın hangi köşeye bakacağıdır."""
    for a, b, start in ((s, up, 0.0), (0, 0, 0.0)):
        if a:
            p.add(wire([(x, y, z), (x - a * 0.10 * size, y, z + b * 0.015 * size), (x - a * 0.20 * size, y, z - b * 0.02 * size), (x - a * 0.27 * size, y, z - b * 0.075 * size), (x - a * 0.235 * size, y, z - b * 0.125 * size), (x - a * 0.185 * size, y, z - b * 0.095 * size)],
                       [0.020 * size, 0.022 * size, 0.020 * size, 0.017 * size, 0.014 * size, 0.010 * size], 5, 2), color, lift=0.06)
            p.add(wire([(x, y, z), (x + a * 0.012 * size, y, z - b * 0.10 * size), (x - a * 0.02 * size, y, z - b * 0.20 * size), (x - a * 0.075 * size, y, z - b * 0.26 * size), (x - a * 0.125 * size, y, z - b * 0.225 * size), (x - a * 0.095 * size, y, z - b * 0.18 * size)],
                       [0.020 * size, 0.022 * size, 0.020 * size, 0.017 * size, 0.014 * size, 0.010 * size], 5, 2), color, lift=0.06)
            p.add(placed(leaf(0.15 * size, 0.080 * size, 0.022 * size, bend=0.010), (x - a * 0.015 * size, y - 0.004, z - b * 0.015 * size), (0, -a * (0.785 if b < 0 else pi - 0.785), 0)), color, lift=0.10)
            p.add(orb(0.024 * size, (x, y - 0.006, z), 8, 5), color, lift=0.14)


def music_box():
    """Askerlerin müzik kutusu. Önü -Y'dir, arkası duvara 0,6 m yakındır.
    crank x ekseninde döner ve topuzu HIGH'tan geçer; dancer kendi ekseninde döner."""
    p = Piece("music_box", smooth=40)
    low, high, w, d = 0.215, 1.300, 0.690, 0.440
    # Kaide: topuz ayaklar, basamaklı silme
    for s in (1, -1):
        for t in (1, -1):
            p.add(turned([(0.050, 0), (0.092, 0.018), (0.112, 0.056), (0.096, 0.094), (0.060, 0.112)], 14, (s * 0.690, t * 0.410, 0)), "gold", lift=0.02)
    for size, z, color in (((1.690, 1.080, 0.052), 0.132, "purple"), ((1.630, 1.030, 0.026), 0.168, "gold"), ((1.580, 0.990, 0.044), 0.200, "purple")):
        p.add(box(size, (0, 0, z), 0.014), color, "glaze" if color == "purple" else "gilt", lift=0.04)
    # Gövde: arkası dolu, önünde söbe pencere; içinde düzenek görünür
    n, mid = 44, 0.760
    corner = [atan2(sz * (high - low) / 2, sx * w) % (2 * pi) for sx in (1, -1) for sz in (1, -1)]
    angles = sorted({round(2 * pi * (k + 0.5) / n, 5) for k in range(n)} | {round(a, 5) for a in corner})
    edge = [(cos(a) * k, mid + sin(a) * k) for a in angles for k in (min(w / max(abs(cos(a)), 1e-9), (high - low) / 2 / max(abs(sin(a)), 1e-9)),)]
    p.add(pierced(edge, oval(0.500, 0.385, mid, angles), -d, -0.150), "pink", "glaze")
    p.add(box((2 * w, 0.590, high - low), (0, 0.145, mid), 0.004), "pink", "glaze", tones=lambda v, t, way: 0.10 if way.y < -0.7 else t)
    # Pencerenin yaldızlı çevresi: kabara dizisi, altta ve üstte istiridye, yanlarda kıvrım
    around = [2 * pi * k / 40 for k in range(40)]
    p.add(tube([(x, -d - 0.004, z) for x, z in oval(0.520, 0.405, mid, around)], 0.034, 7, closed=True), "gold", lift=0.02)
    p.add(tube([(x, -d - 0.018, z) for x, z in oval(0.486, 0.371, mid, around)], 0.013, 5, closed=True), "gold_dark", lift=0.08)
    p.add(joined([orb(0.0125, (x, -d - 0.035, z), 5, 3) for x, z in oval(0.522, 0.407, mid, [2 * pi * (k + 0.5) / 34 for k in range(34)])]), "gold", lift=0.20)
    for up, size in ((1, 1.0), (-1, 0.80)):
        z = mid + up * 0.405
        for k in range(-2, 3):
            p.add(placed(leaf(0.150 * size - 0.014 * abs(k), 0.062 * size, 0.030, bend=0.016), (0.022 * k * size, -d - 0.022 - 0.004 * (2 - abs(k)), z), (0, 0.46 * k if up > 0 else pi - 0.46 * k, 0)), "gold", lift=0.10 - 0.04 * abs(k))
        p.add(orb((0.034 * size, 0.026, 0.034 * size), (0, -d - 0.048, z), 10, 6), "red", "jewel", lift=0.02)
        for s in (1, -1):
            p.add(wire(spiral((s * 0.150 * size, -d - 0.022, z + up * 0.040), pi if s > 0 else 0, -s * up, 0.046 * size, 0.010, 1.1, 9), [0.017 * size, 0.013 * size, 0.008 * size], 6, 1), "gold", lift=0.10)
    # Ön yüzün köşelerinde kıvrımlı süsler, yanlarda çerçeve içinde nota
    for s in (1, -1):
        for up in (1, -1):
            scroll(p, s * 0.560, -d - 0.010, mid + up * 0.465, s, up, 0.94)
        side = moulding(0.640, 0.800, [(0, 0), (0.003, 0.012), (0.012, 0.018), (0.026, 0.008), (0.026, 0)])
        p.add(placed(side, (s * w, 0.0, 0.360), (0, 0, s * HALF)), "gold", lift=0.06)
        note = Piece("nota")
        quaver(note, (0, 0, 0), 0.330)
        for shape, (color, lift) in _parts_of(note):
            p.add(placed(shape, (s * (w + 0.012), 0.0, 0.760), (0, 0, s * HALF)), color, lift=lift)
    # Düzenek: iğneli pirinç silindir, dişlisi ve gökkuşağı tarağı
    cy, cz = -0.305, 0.640
    lay = lambda shape: placed(shape, (0, cy, cz), (0, HALF, 0))
    p.add(lay(turned([(0, -0.330), (0.026, -0.330), (0.026, -0.300), (0.128, -0.296), (0.136, -0.288), (0.136, -0.268), (0.122, -0.262), (0.122, 0.262), (0.136, 0.268), (0.136, 0.288), (0.128, 0.296), (0.026, 0.300), (0.026, 0.330), (0, 0.330)], 22)), "gold", lift=0.02)
    dice = random.Random(8)
    pins = []
    for k in range(11):
        for turn in range(3):
            a = 0.55 * k + 2.1 * turn + dice.uniform(-0.12, 0.12)
            pins.append(ball((0.0095, 0.0095, 0.0095), (-0.225 + 0.045 * k, cy + cos(a) * 0.124, cz + sin(a) * 0.124), 5, 3))
    p.add(joined(pins), "iron", lift=0.10)
    wheel = [(cos(2 * pi * k / 48) * r, sin(2 * pi * k / 48) * r) for k in range(48) for r in ((0.168 if k % 4 < 2 else 0.142),)]
    p.add(placed(slab(wheel, 0.024), (-0.362, cy, cz), (0, 0, HALF)), "copper", lift=0.02)
    rainbow = ("red", "orange", "yellow", "green", "teal", "blue", "purple")
    p.add(box((0.700, 0.060, 0.050), (0, -0.215, 1.010), 0.010), "steel", lift=0.02)
    for k in range(11):
        long = 0.250 - 0.0125 * k
        x = -0.225 + 0.045 * k
        p.add(box((0.037, 0.016, long), (x, -0.254 - 0.006, 1.030 - long / 2), 0.005, (0.10, 0, 0)), rainbow[k * 7 // 11], "glaze", lift=0.08)
        p.add(orb(0.0085, (x, -0.262, 1.010), 6, 3), "gold", lift=0.2)
    # Köşe direkleri: önde burmalı mor sütun ve yaldızlı bilezikler, duvar dibinde düzü
    for s in (1, -1):
        foot = [(0.066, low), (0.066, low + 0.030), (0.046, low + 0.046), (0.058, low + 0.070), (0.044, low + 0.090)]
        head = [(0.044, high - 0.120), (0.058, high - 0.098), (0.046, high - 0.074), (0.070, high - 0.030), (0.070, high)]
        shaft = [(0.052, low + 0.110 + 0.830 * k / 9, 0.26) for k in range(10)]
        p.add(turned(foot + shaft + head, 12, (s * 0.700, -0.452, 0), lobes=4, twist=5.0), "purple", "glaze", lift=0.06)
        p.add(turned([foot[0], foot[1], (0.052, low + 0.060), (0.052, high - 0.060), head[-2], head[-1]], 10, (s * 0.700, 0.452, 0)), "purple", "glaze", lift=0.06)
        for z in (low + 0.070, high - 0.098):
            p.add(ring(0.060, 0.012, (s * 0.700, -0.452, z), 14, tube_sides=4), "gold", lift=0.08)
    # Korniş ve sahnenin tabanı
    for size, z, color in (((1.560, 0.980, 0.034), 1.314, "gold"), ((1.640, 1.050, 0.056), 1.357, "purple"), ((1.580, 0.990, 0.022), 1.394, "gold")):
        p.add(box(size, (0, 0, z), 0.012), color, "glaze" if color == "purple" else "gilt", lift=0.05)
    studs = [(-0.756 + 0.126 * k, -0.527) for k in range(13)] + [(s * 0.822, -0.420 + 0.120 * k) for s in (1, -1) for k in range(7)]
    p.add(joined([orb(0.0155, (x, y, 1.357), 6, 3) for x, y in studs]), "gold", lift=0.18)
    p.add(box((1.500, 0.910, 0.020), (0, 0, 1.411), 0.006), "pink", "matte", lift=-0.04)
    # Dönen sahne: basamaklı, çevresi ampullü, ortası ayna
    at = (0, -0.080, 0)
    p.add(turned([(0.385, 1.415), (0.392, 1.424), (0.392, 1.446), (0.380, 1.456)], 30, at), "purple", "glaze", lift=0.06)
    p.add(turned([(0.352, 1.450), (0.362, 1.458), (0.362, 1.478), (0.350, 1.487), (0.330, 1.489)], 30, at), "gold", lift=0.08)
    p.add(turned([(0.322, 1.480), (0.322, 1.4925), (0, 1.4925)], 30, at), "white", "glaze", lift=0.12)
    p.add(joined([placed(orb((0.020, 0.020, 0.023), (0, 0, 0), 6, 4), (cos(a) * 0.371, -0.080 + sin(a) * 0.371, 1.468)) for a in (2 * pi * k / 18 for k in range(18))]), "yellow", "flame", lift=0.16)
    star = [(cos(HALF + pi * k / 8) * r, sin(HALF + pi * k / 8) * r) for k in range(16) for r in ((0.255, 0.110)[k % 2],)]
    p.add(placed(slab(star, 0.008), (0, -0.080, 1.4935), (HALF, 0, 0)), "pink", "glaze", lift=0.14)
    # Kapak: açılmış istiridye; dilimleri kökten uca kalınlaşır, ortasında söbe ayna
    root, lobes = Vector((0, 0.440, 1.450)), 9
    ribs = []
    for k in range(lobes):
        a = pi * (0.045 + 0.91 * k / (lobes - 1))
        far = Vector((cos(a) * 0.640, 0.004, 0.105 + sin(a) * 0.930))
        path = [root + far * t + Vector((0, -0.045 * sin(pi * t * 0.9) - 0.003 * (k % 3), 0)) for t in (0.04, 0.30, 0.62, 0.88, 1.0)]
        ribs.append((path, k))
        wide = 0.115 + 0.020 * abs(sin(a))
        p.add(_petal(path, [0.030, wide * 0.52, wide * 0.92, wide * 1.08, wide * 0.94], 0.050), "cream" if k % 2 else "pink", "glaze", lift=0.06)
    rim = []
    for path, k in ribs:
        end, way = path[-1], (path[-1] - path[-2]).normalized()
        turn = Vector((way.z, 0, -way.x))
        rim += [end + turn * (0.124 * cos(b)) + way * (0.094 * sin(b)) for b in (pi * (0.05 + 0.90 * i / 7) for i in range(8))]
    p.add(tube(rim, 0.020, 5), "gold", lift=0.08)
    for s, tip in ((1, rim[0]), (-1, rim[-1])):
        p.add(wire([tip, root + Vector((s * 0.40, -0.01, 0.055)), root + Vector((s * 0.12, -0.02, 0.012))], [0.020, 0.022, 0.026], 6, 4), "gold", lift=0.06)
        p.add(orb(0.034, (s * 0.470, 0.448, 1.434), 8, 6), "gold", lift=0.10)
    p.add(tube([(-0.460, 0.448, 1.434), (0.460, 0.448, 1.434)], 0.024, 8), "gold", lift=0.04)  # menteşe
    for x in (-0.300, 0.300):
        p.add(ring(0.028, 0.010, (x, 0.448, 1.434), 10, (0, HALF, 0), 4), "gold_dark", lift=0.08)
    glass = (0, 0.345, 1.985)
    p.add(placed(turned([(0.300, 0), (0.300, 0.016), (0, 0.018)], 32, squash=(0.86, 1.18)), glass, (HALF, 0, 0)), "diamond", "glaze", tones=lambda v, t, way: 0.30 + 0.45 * max(0.0, min(1.0, (v.z - 1.62) / 0.75)) + 0.10 * (sin((v.x + v.z) * 9.0) > 0.4))
    p.add(placed(band([(0.286, 0.006), (0.322, 0.000), (0.336, 0.016), (0.326, 0.034), (0.300, 0.034)], 32), glass, (HALF, 0, 0), (0.86, 1.18, 1.0)), "gold", lift=0.06)
    p.add(joined([orb(0.0125, (cos(a) * 0.316 * 0.86, glass[1] - 0.035, glass[2] + sin(a) * 0.316 * 1.18), 5, 3) for a in (2 * pi * k / 24 for k in range(24))]), "gold", lift=0.20)
    # Kolun direği: şekerleme çubuğu, üstünde dişli yuvası
    x = 0.985
    p.add(turned([(0.138, 0), (0.138, 0.050), (0.118, 0.070), (0.104, 0.110), (0.116, 0.140), (0.096, 0.160)], 20, (x, 0, 0)), "purple", "glaze", lift=0.04)
    p.add(cylinder(0.080, 1.850, (x, 0, 0.150), 16), "white", "glaze", lift=0.02)
    for k in range(2):
        helix = [(x + cos(a) * 0.066, sin(a) * 0.066, 0.165 + 1.820 * i / 40) for i in range(41) for a in (pi * k + 2 * pi * 4.0 * i / 40,)]
        p.add(tube(helix, 0.034, 5), "red", "glaze", lift=0.02)
    for z in (0.168, 1.372, 1.985):
        p.add(ring(0.092, 0.019, (x, 0, z), 16, tube_sides=5), "gold", lift=0.08)
    p.add(box((0.130, 0.060, 0.034), (0.868, 0, 1.372), 0.010), "gold", lift=0.04)  # kutuya bağ
    p.add(turned([(0.094, 1.990), (0.122, 2.020), (0.128, 2.048), (0.080, 2.060)], 18, (x, 0, 0)), "gold", lift=0.06)
    for a in (2 * pi * k / 7 for k in range(7)):
        p.add(placed(placed(leaf(0.120, 0.066, 0.016, bend=0.034, curl=0.03), rot=(0, 0, a)), (x - sin(a) * -0.092, -cos(a) * 0.092, 1.990)), "gold", lift=0.10)
    lay = lambda shape: placed(shape, (x, 0, 2.200), (0, HALF, 0))
    p.add(lay(turned([(0, -0.156), (0.120, -0.156), (0.146, -0.140), (0.158, -0.110), (0.158, 0.110), (0.146, 0.140), (0.120, 0.156), (0.040, 0.158), (0.040, 0.205), (0, 0.205)], 26)), "gold", lift=0.02)
    for u in (-0.112, 0.112):
        p.add(lay(ring(0.158, 0.014, (0, 0, u), 24, tube_sides=4)), "gold_dark", lift=0.12)
    p.add(lay(turned([(0.161, -0.074), (0.166, -0.066), (0.166, 0.066), (0.161, 0.074)], 26)), "purple", "glaze", lift=0.06)
    p.add(joined([placed(orb(0.0155, (0, 0, 0), 5, 3), (x, cos(a) * 0.166, 2.200 + sin(a) * 0.166)) for a in (2 * pi * k / 12 for k in range(12))]), "gold", lift=0.18)
    p.add(turned([(0.046, 2.340), (0.052, 2.364), (0.030, 2.380), (0.030, 2.396), (0.044, 2.412), (0.030, 2.440), (0, 2.452)], 14, (x, 0, 0)), "gold", lift=0.08)

    crank = Piece("crank", (1.225, 0, 2.200))
    x = 1.225
    crank.add(placed(turned([(0.030, -0.050), (0.052, -0.044), (0.060, -0.020), (0.060, 0.020), (0.052, 0.036), (0.024, 0.046), (0, 0.048)], 16), (x, 0, 2.200), (0, HALF, 0)), "gold", lift=0.06)
    crank.add(wire([(x, 0, 2.200), (x + 0.004, -0.044, 2.290), (x + 0.004, -0.020, 2.380), (x + 0.004, 0.040, 2.450), (x, 0, HIGH)], [0.030, 0.027, 0.024, 0.024, 0.028], 8, 4, squash=0.75), "steel", lift=0.04)
    crank.add(placed(turned([(0.030, -0.024), (0.040, -0.018), (0.040, 0.018), (0.024, 0.030), (0.016, 0.040), (0.016, 0.100)], 14), (x, 0, HIGH), (0, HALF, 0)), "gold", lift=0.06)
    knob(crank, (x + 0.120, 0, HIGH), 1.05)

    dancer = Piece("dancer", (0, -0.080, 1.500), smooth=55)
    _ballerina(dancer, 0, -0.080, 1.500)
    return finish([p, crank, dancer], reach=0.14)


def _parts_of(piece):
    """Bitmemiş parçanın şekillerini renkleriyle geri verir: süs bir kez çizilip çevrilerek kullanılır."""
    out, runs = [], []
    for k, mark in enumerate(piece.tones):
        if not runs or runs[-1][0] != mark[:2]:
            runs.append([mark[:2], []])
        runs[-1][1].append(piece.faces[k])
    for mark, faces in runs:
        used = sorted({i for f in faces for i in f})
        where = {i: k for k, i in enumerate(used)}
        ways = [piece.normals.get(i, Vector()) for i in used]
        shape = ([piece.verts[i] + piece.origin for i in used], [[where[i] for i in f] for f in faces])
        out.append(((*shape, ways) if any(w.length for w in ways) else shape, mark))
    return out


def _petal(path, wide, thick):
    """Yolu izleyen, ortası öne bombeli yassı dilim; ucu yuvarlaktır."""
    path = [Vector(q) for q in path]
    way = (path[-1] - path[-2]).normalized()
    end, w = path[-1], wide[-1]
    path, wide = path + [end + way * w * 0.42, end + way * w * 0.66, end + way * w * 0.76], list(wide) + [w * 0.76, w * 0.40, 0.0]
    verts, rings = [], []
    for k, (q, w) in enumerate(zip(path, wide)):
        a, b = path[max(k - 1, 0)], path[min(k + 1, len(path) - 1)]
        along = (b - a).normalized()
        side = Vector((along.z, 0, -along.x)).normalized()
        if w < 1e-5:
            rings.append([len(verts)])
            verts.append(q + Vector((0, 0.010, 0)))
            continue
        t = thick * min(1.0, 0.35 + w * 5.0)
        rings.append(list(range(len(verts), len(verts) + 8)))
        verts += [q + side * (w * u) + Vector((0, -t * h, 0)) for u, h in ((-1, 0.0), (-0.72, 0.62), (-0.28, 0.98), (0.28, 0.98), (0.72, 0.62), (1, 0.0), (0.5, -0.45), (-0.5, -0.45))]
    faces = []
    from shapes import _skin
    _skin(rings, faces, 8)
    return verts, faces


def _visor(at, rx, ry, reach, tall, thick=0.006, n=14):
    """Başın önünü saran maske; at başın ortası, reach yanlara uzandığı açı. Ortası burnun üstünde incelir, uçları sivridir."""
    verts, rings = [], []
    for k in range(n + 1):
        u = -1 + 2 * k / n
        a, h = reach * u, tall * (1 - abs(u) ** 3.5) * (0.72 + 0.28 * min(abs(u) / 0.35, 1.0))
        out, mid = Vector((sin(a) * rx, -cos(a) * ry, 0)), Vector(at) + Vector((0, 0, 0.006 * abs(u)))
        far = out * (1 + thick / rx)
        rings.append(list(range(len(verts), len(verts) + 6)))
        h = max(h, 0.002)
        verts += [mid + far + Vector((0, 0, h * 0.72)), mid + out + Vector((0, 0, h)), mid + out * 0.97 + Vector((0, 0, h * 0.8)), mid + out * 0.97 - Vector((0, 0, h * 0.8)),
                  mid + out - Vector((0, 0, h)), mid + far - Vector((0, 0, h * 0.72))]
    faces = [rings[0][::-1], rings[-1]]
    for a, b in zip(rings, rings[1:]):
        faces += [[a[i], b[i], b[(i + 1) % 6], a[(i + 1) % 6]] for i in range(6)]
    return verts, faces


def _ballerina(d, x, y, z):
    """Tek ayak üstünde, hırsız maskeli balerin; (x, y, z) parmak ucudur."""
    at = lambda *q: [(x + a, y + b, z + c) for a, b, c in q]
    # Bacaklar: biri dimdik, öbürü dizden kırık
    d.add(melted([wire(at((0, 0, 0.055), (0.006, 0, 0.110), (0.012, 0.004, 0.180), (0.002, 0, 0.255), (0, 0, 0.330), (0, 0, 0.390)), [0.015, 0.024, 0.027, 0.024, 0.036, 0.044], 9, 3),
                  wire(at((0.010, 0, 0.375), (0.080, -0.040, 0.330), (0.160, -0.075, 0.268)), [0.042, 0.034, 0.025], 9, 3),
                  wire(at((0.160, -0.075, 0.268), (0.100, -0.056, 0.222), (0.046, -0.036, 0.200)), [0.025, 0.024, 0.016], 9, 3)], 0.009, 640), "white", "matte", lift=0.08)
    d.add(turned([(0.011, 0.0), (0.017, 0.006), (0.024, 0.040), (0.021, 0.066), (0.014, 0.072)], 12, (x, y, z)), "pink", "glaze", lift=0.04)
    d.add(placed(turned([(0.010, 0.0), (0.017, 0.008), (0.023, 0.040), (0.020, 0.062), (0.012, 0.070)], 10), (x + 0.012, y - 0.027, z + 0.176), (0.25, 0.95, 0)), "pink", "glaze", lift=0.04)
    for k, h in enumerate((0.086, 0.104, 0.122)):  # çapraz kurdele
        d.add(ring(0.0225 + 0.001 * k, 0.0042, (x + 0.003 + 0.002 * k, y, z + h), 10, (0.35 * (-1) ** k, 0, 0), 4), "pink", "glaze", lift=0.10)
    # Tütü: iki kat fırfır
    for k, (r, h, color, lift) in enumerate(((0.255, 0.392, "teal", 0.02), (0.235, 0.372, "white", 0.08))):
        frill = lambda a, q, v, i, k=k: (q * (1 + (0.030 * cos(12 * a + k) if q > 0.10 else 0.0)), v + (0.013 * sin(12 * a + k) * (q / 0.25) if q > 0.10 else 0.0))
        d.add(turned([(0.030, h - 0.008), (0.120, h - 0.014), (r, h - 0.022), (r + 0.004, h - 0.016), (r - 0.004, h - 0.010), (0.120, h + 0.004), (0.040, h + 0.020)], 48, (x, y, z), wave=frill), color, "matte", lift=lift)
    d.add(joined([orb(0.0085, (x + cos(a) * 0.205, y + sin(a) * 0.205, z + 0.386), 6, 4) for a in (2 * pi * k / 14 for k in range(14))]), "gold", lift=0.2)
    # Korse
    d.add(turned([(0.044, 0.400), (0.047, 0.418), (0.042, 0.440), (0.050, 0.476), (0.063, 0.512), (0.066, 0.536), (0.050, 0.548)], 18, (x, y, z), squash=(1, 0.80)), "teal", "glaze", lift=0.06)
    d.add(ring(0.045, 0.0075, (x, y, z + 0.420), 16, tube_sides=5, squash=(1, 0.80)), "gold", lift=0.10)
    d.add(placed(slab(heart(0.034), 0.012), (x, y - 0.052, z + 0.520)), "red", "jewel", lift=0.10)
    # Ten: boyun, omuzlar, başın üstünde kavuşan kollar ve baş
    skin = [orb((0.062, 0.044, 0.030), (x, y, z + 0.548), 12, 7), wire(at((0, 0, 0.545), (0, 0, 0.620)), 0.024, 9, 2), orb((0.098, 0.092, 0.096), (x, y - 0.004, z + 0.690), 16, 11),
            orb((0.016, 0.016, 0.014), (x, y - 0.100, z + 0.676), 8, 6)]
    for s in (1, -1):
        skin.append(wire(at((s * 0.050, 0, 0.550), (s * 0.115, -0.010, 0.590), (s * 0.172, -0.024, 0.700), (s * 0.140, -0.040, 0.810), (s * 0.062, -0.050, 0.872), (s * 0.018, -0.054, 0.886)), [0.020, 0.019, 0.017, 0.015, 0.012, 0.009], 8, 4))
        skin.append(orb((0.018, 0.014, 0.020), (x + s * 0.098, y + 0.006, z + 0.684), 8, 6))
    d.add(melted(skin, 0.0085, 1500), "skin", "matte", lift=0.06)
    # Saç, topuz ve küçük taç
    d.add(melted([orb((0.104, 0.092, 0.078), (x, y + 0.020, z + 0.722), 14, 9), orb((0.052, 0.050, 0.044), (x, y + 0.016, z + 0.812), 12, 8), orb((0.034, 0.030, 0.030), (x + 0.052, y - 0.044, z + 0.756), 8, 6), orb((0.040, 0.030, 0.028), (x - 0.034, y - 0.056, z + 0.764), 8, 6)], 0.010, 460), "leather", "matte", lift=0.02)
    d.add(ring(0.040, 0.0085, (x, y + 0.016, z + 0.787), 14, tube_sides=5), "red", "glaze", lift=0.08)
    # Maske, gözler, yanaklar, gülüş
    d.add(_visor((x, y - 0.004, z + 0.700), 0.1005, 0.0945, 1.62, 0.030), "black", "matte", lift=0.10)
    for s in (1, -1):
        d.add(placed(orb((0.021, 0.008, 0.024), (0, 0, 0), 12, 7), (x + s * 0.038, y - 0.0985, z + 0.700), (0, 0, s * 0.38)), "white", "glaze", lift=0.24)
        d.add(placed(orb((0.0105, 0.006, 0.0135), (0, 0, 0), 9, 6), (x + s * 0.036, y - 0.1055, z + 0.698), (0, 0, s * 0.38)), "black", "glaze", lift=-0.10)
        d.add(placed(orb((0.016, 0.005, 0.011), (0, 0, 0), 9, 5), (x + s * 0.053, y - 0.0835, z + 0.655), (0.15, 0, s * 0.60)), "pink", "matte", lift=0.04)
    d.add(wire(at((-0.022, -0.0915, 0.644), (0, -0.0925, 0.634), (0.022, -0.0915, 0.644)), [0.0030, 0.0042, 0.0030], 5, 4), "red_dark", "matte", lift=0.06)


# --- Papağan kafesi ve örtüsü ---

CAGE = ((0.440, 1.310), (0.452, 1.600), (0.446, 1.950), (0.430, 2.064), (0.388, 2.172), (0.316, 2.278), (0.214, 2.364), (0.110, 2.422), (0.050, 2.440))


def _cage_radius(z):
    for (r0, z0), (r1, z1) in zip(CAGE, CAGE[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * max(z - z0, 0.0) / (z1 - z0)
    return CAGE[-1][0]


def parrot_cage():
    """Ayaklı kafes. Papağan y = 1,52'deki tüneğe konur, örtü HIGH'taki kırmızı halkaya asılır. Kapağı yukarı sürülmüştür:
    papağan görünür, örtü de hiçbir yere takılmaz."""
    p = Piece("parrot_cage", smooth=44)
    around = lambda r, a, z: (sin(a) * r, -cos(a) * r, z)  # a = 0 öndedir
    # Ayaklar ve direk
    for a in (pi / 3, pi, -pi / 3):
        path = [around(r, a, z) for r, z in ((0.030, 0.470), (0.115, 0.455), (0.190, 0.340), (0.176, 0.190), (0.230, 0.070), (0.300, 0.034))]
        p.add(wire(path, [0.030, 0.036, 0.033, 0.024, 0.023, 0.026], 8, 4), "gold", lift=0.02)
        p.add(turned([(0.020, 0), (0.038, 0.008), (0.045, 0.030), (0.036, 0.054), (0.018, 0.064)], 10, around(0.318, a, 0)), "gold_dark", lift=0.08)
        p.add(placed(placed(leaf(0.150, 0.075, 0.020, bend=0.012, curl=0.05), rot=(0.55, 0, 0)), around(0.150, a, 0.330), (0, 0, a)), "gold", lift=0.10)
    p.add(turned([(0, 0.205), (0.020, 0.212), (0.032, 0.236), (0.022, 0.262), (0.046, 0.290), (0.058, 0.340), (0.062, 0.430), (0.046, 0.486), (0.034, 0.500)], 16), "gold", lift=0.04)
    p.add(turned([(0.034, 0.496), (0.052, 0.520), (0.038, 0.548), (0.030, 0.570), (0.040, 0.660), (0.045, 0.760), (0.037, 0.880), (0.029, 0.960), (0.050, 0.992), (0.036, 1.018), (0.048, 1.040)], 16), "wood_dark", "glaze", lift=0.10)
    for z, r in ((0.520, 0.054), (0.992, 0.052), (0.570, 0.032), (0.950, 0.032)):
        p.add(ring(r, 0.0085, (0, 0, z), 16, tube_sides=5), "gold", lift=0.10)
    # Tepsi: dilimli çanak, boncuklu kenar, çekmecesi
    p.add(turned([(0.050, 1.030), (0.075, 1.070), (0.150, 1.120), (0.290, 1.150), (0.300, 1.165)], 24), "gold", lift=0.04)
    p.add(turned([(0.290, 1.155), (0.400, 1.178, 0.05), (0.455, 1.215, 0.06), (0.470, 1.250, 0.03), (0.470, 1.272)], 48, lobes=16), "teal", "glaze", lift=0.04)
    p.add(turned([(0.470, 1.262), (0.486, 1.272), (0.488, 1.296), (0.474, 1.312), (0.450, 1.316), (0.430, 1.306), (0.425, 1.284)], 40), "gold", lift=0.06)
    p.add(joined([orb(0.0125, around(0.487, 2 * pi * k / 32, 1.284), 5, 3) for k in range(32)]), "gold", lift=0.2)
    p.add(box((0.230, 0.060, 0.050), (0, -0.460, 1.226), 0.010), "teal", "glaze", lift=0.12)
    p.add(ring(0.018, 0.005, (0, -0.497, 1.216), 10, (HALF, 0, 0), 4), "gold", lift=0.12)
    p.add(orb(0.011, (0, -0.492, 1.236), 7, 4), "gold", lift=0.14)
    p.add(cylinder(0.428, 0.012, (0, 0, 1.288), 32), "gold_dark", lift=-0.10)
    sheet = [(cos(a) * r, sin(a) * r) for a, r in ((0.2, 0.40), (0.9, 0.37), (1.4, 0.41), (2.1, 0.38), (2.9, 0.40), (3.5, 0.36), (4.2, 0.40), (4.71, 0.42), (5.3, 0.38), (5.9, 0.40))]
    p.add(placed(slab(sheet, 0.005), (0, 0, 1.304), (HALF, 0, 0)), "cream", "matte", lift=0.10)
    dice = random.Random(21)
    seeds = [ball((0.010, 0.007, 0.004), (cos(a) * r, sin(a) * r, 1.3085), 5, 3, (0, 0, a * 3)) for a, r in ((dice.uniform(0, 2 * pi), dice.uniform(0.08, 0.36)) for _ in range(14))]
    p.add(joined(seeds), "wood", "matte", lift=0.16)
    for a, r, turn, color in ((0.75, 0.26, 0.6, "red"), (-0.95, 0.24, 2.2, "blue"), (2.6, 0.22, 1.2, "yellow")):  # dökülmüş tüyler
        p.add(placed(placed(leaf(0.130, 0.036, 0.008, bend=0.020), rot=(-HALF, 0, 0)), around(r, a, 1.322), (0.06, 0, turn)), color, "matte", lift=0.10)
    # Teller ve bilezikler
    n, gap = 22, 0.43
    for k in range(n):
        a = 2 * pi * (k + 0.5) / n
        a -= 2 * pi * (a > pi)
        rows = [q for q in CAGE if abs(a) > gap or q[1] > 1.9]
        if abs(a) < gap:
            rows = [(_cage_radius(1.800), 1.800 - 0.085 * (a / gap) ** 2)] + rows
        p.add(tube([around(r, a, z) for r, z in rows], 0.0078, 4), "gold", lift=0.02)
    for r, z, thick in ((0.443, 1.330, 0.016), (0.446, 1.950, 0.016), (0.316, 2.280, 0.011)):
        p.add(ring(r, thick, (0, 0, z), 32, tube_sides=5), "gold", lift=0.10)
    lower = [around(0.4515, gap + (2 * pi - 2 * gap) * k / 26, 1.610) for k in range(27)]
    p.add(tube(lower, 0.010, 5), "gold", lift=0.08)
    for k in range(11):  # üst bileziğin üstünde yapraklar
        a = 2 * pi * k / 11 + pi / 11
        p.add(placed(placed(leaf(0.090, 0.062, 0.014, bend=-0.012, curl=0.02, ribs=3), rot=(0, 0, a)), around(0.456, a, 1.956)), "gold", lift=0.12)
    # Kapının kemeri ve yukarı sürülmüş kapağı
    arch = [(-gap, 1.335), (-gap, 1.560), (-gap * 0.97, 1.680), (-gap * 0.78, 1.752), (-gap * 0.42, 1.792), (0, 1.806)]
    arch += [(-a, z) for a, z in arch[-2::-1]]
    p.add(tube([around(0.455, a, z) for a, z in arch], 0.0135, 6), "gold", lift=0.10)
    lid = [(-gap * 0.90, 0.0), (-gap * 0.90, 0.230), (-gap * 0.74, 0.300), (-gap * 0.40, 0.338), (0, 0.350)]
    lid += [(-a, z) for a, z in lid[-2::-1]]
    lift = 1.690
    p.add(tube([around(0.478, a, z + lift) for a, z in lid], 0.0095, 5, closed=True), "gold", lift=0.14)
    p.add(tube([around(0.478, -gap * 0.90 + gap * 1.8 * k / 6, lift) for k in range(7)], 0.0095, 5), "gold", lift=0.14)
    for a in (-0.26, -0.13, 0.0, 0.13, 0.26):
        p.add(tube([around(0.478, a, lift), around(0.478, a, lift + 0.345 - 0.055 * (a / 0.26) ** 2)], 0.0060, 4), "gold", lift=0.06)
    p.add(slab(heart(0.058), 0.014, (0, -0.492, lift + 0.030)), "red", "glaze", lift=0.10)
    # Tepesi ve örtünün asıldığı halka
    p.add(turned([(0.030, 2.405), (0.074, 2.416), (0.082, 2.430), (0.064, 2.446), (0.034, 2.456), (0.030, 2.464), (0.044, 2.480), (0.034, 2.498), (0, 2.504)], 16), "gold", lift=0.08)
    p.add(ring(0.046, 0.0145, (0, 0, HIGH), 16, (HALF, 0, 0), 7), "red", "glaze", lift=0.06)
    # Salıncak tünek, uçlarında çıngırak
    rod = [(0, -0.372), (0.020, -0.368), (0.026, -0.352), (0.020, -0.336), (0.0175, -0.326), (0.0175, 0.326), (0.020, 0.336), (0.026, 0.352), (0.020, 0.368), (0, 0.372)]
    p.add(placed(turned(rod, 10), (0, 0, 1.502), (0, HALF, 0)), "wood_light", "matte", lift=0.06)
    for s in (1, -1):
        p.add(tube([(s * 0.312, 0, 1.500), (s * 0.312, 0, 2.280)], 0.0055, 4), "steel", lift=0.04)
        for x in (0.300, 0.312, 0.324):
            p.add(ring(0.0190, 0.0050, (s * x, 0, 1.502), 9, (0, HALF, 0), 4), "red", "matte", lift=0.06)
        p.add(turned([(0.006, 1.482), (0.012, 1.476), (0.018, 1.456), (0.027, 1.440), (0.025, 1.436), (0, 1.440)], 10, (s * 0.312, 0, 0)), "gold", lift=0.10)
        p.add(orb(0.008, (s * 0.312, 0, 1.434), 6, 3), "gold_dark", lift=0.10)
    # Yemlik, suluk
    for a, color, inside in ((1.18, "blue", "yellow"), (-1.18, "white", "teal")):
        x, y, _ = around(0.372, a, 0)
        p.add(turned([(0, 1.405), (0.034, 1.408), (0.050, 1.430), (0.056, 1.462), (0.060, 1.470), (0.052, 1.470), (0.047, 1.455)], 14, (x, y, 0)), color, "glaze", lift=0.06)
        p.add(ball((0.048, 0.048, 0.013), (x, y, 1.456), 10, 4), inside, "matte" if inside == "yellow" else "glaze", lift=0.10)
        p.add(ring(0.056, 0.0050, (x, y, 1.448), 14, tube_sides=4), "gold", lift=0.10)
    return finish([p], reach=0.16)


FOLDS = 14
COVER = ((0.052, 2.490, 0.000), (0.100, 2.488, 0.003), (0.215, 2.452, 0.007), (0.345, 2.370, 0.012), (0.448, 2.245, 0.016), (0.508, 2.080, 0.020),
         (0.524, 1.880, 0.024), (0.532, 1.640, 0.029), (0.546, 1.400, 0.034), (0.566, 1.195, 0.042))


def _cloth(a, z):
    """Örtünün açı a'da (0 önde) ve z yüksekliğinde eksenden uzaklığı."""
    for (r0, z0, w0), (r1, z1, w1) in zip(COVER, COVER[1:]):
        if z >= z1 or z1 == COVER[-1][1]:
            t = min(max((z0 - z) / (z0 - z1), 0.0), 1.15)
            return r0 + (r1 - r0) * t + (w0 + (w1 - w0) * t) * (cos(FOLDS * a) + 0.22 * cos(2 * FOLDS * a))


def _stitched(rows, a, z, out=0.005):
    """Kumaşın kıvrımına oturan işleme. rows: (x, y) noktalarından şeritler; hepsinde aynı sayıda nokta vardır."""
    n = len(rows[0])
    verts = []
    for deep in (out, -0.006):
        for row in rows:
            for x, y in row:
                b, h = a + x / (_cloth(a, z)), z + y
                r = _cloth(b, h) + deep
                verts.append(Vector((sin(b) * r, -cos(b) * r, h)))
    m, faces = len(rows) * n, []
    at = lambda i, j: i * n + j
    for i in range(len(rows) - 1):
        for j in range(n - 1):
            q = [at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j)]
            faces += [q, [k + m for k in q[::-1]]]
    rim = [at(0, j) for j in range(n)] + [at(i, n - 1) for i in range(1, len(rows))] + [at(len(rows) - 1, j) for j in range(n - 2, -1, -1)] + [at(i, 0) for i in range(len(rows) - 2, 0, -1)]
    faces += [[rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + m, rim[k] + m] for k in range(len(rim))]
    return verts, faces


def _rows(a, b, n):
    """İki çizginin arasını n şeride böler: geniş işleme kıvrımın sırtına gömülmesin."""
    return [[(x0 + (x1 - x0) * k / n, z0 + (z1 - z0) * k / n) for (x0, z0), (x1, z1) in zip(a, b)] for k in range(n + 1)]


def parrot_cover():
    """Kafesin üstüne atılmış yıldızlı kadife örtü; parrot_cage ile aynı yere konur, tepesindeki delikten kırmızı halka çıkar."""
    p = Piece("parrot_cover", smooth=70)
    sides = FOLDS * 6
    angles = [2 * pi * i / sides for i in range(sides)]
    rows = []
    for k, (_, z, w) in enumerate(COVER):
        rows.append([(_cloth(a, z), a, z - (0.016 * cos(FOLDS * a) if k == len(COVER) - 1 else 0.0)) for a in angles])
    hem = rows[-1]
    rows.append([(r - 0.016, a, z + 0.004) for r, a, z in hem])
    rows.append([(_cloth(a, 1.440) - 0.016, a, 1.440) for a in angles])
    verts = [Vector((sin(a) * r, -cos(a) * r, z)) for row in rows for r, a, z in row]
    faces = [[k * sides + i, k * sides + (i + 1) % sides, (k + 1) * sides + (i + 1) % sides, (k + 1) * sides + i] for k in range(len(rows) - 1) for i in range(sides)]
    faces += [list(range(sides))[::-1], [(len(rows) - 1) * sides + i for i in range(sides)]]
    fold = lambda v, t, way: 0.10 if way.z < -0.9 or (way.x * v.x + way.y * v.y) < -0.01 else 0.45 + 0.16 * cos(FOLDS * atan2(v.x, -v.y)) * min(1.0, (2.52 - v.z) / 0.45) + 0.09 * (v.z - 1.7)
    p.add((verts, faces), "blue_dark", "matte", tones=fold)
    p.add(turned([(0.046, 2.482), (0.070, 2.484), (0.076, 2.494), (0.066, 2.504), (0.048, 2.504)], 18), "gold", lift=0.10)
    braid = [Vector((sin(a) * (r + 0.004), -cos(a) * (r + 0.004), z + 0.014)) for r, a, z in hem[::2]]
    p.add(tube(braid, 0.0120, 5, closed=True), "gold", lift=0.06)
    for k in range(FOLDS):  # kıvrımların ucunda püsküller
        a = 2 * pi * k / FOLDS
        r, z = _cloth(a, COVER[-1][1]), COVER[-1][1] - 0.016
        p.add(turned([(0, 0.008), (0.012, 0.0), (0.013, -0.012), (0.008, -0.020), (0.017, -0.056), (0.019, -0.070), (0, -0.070)], 7, (sin(a) * r, -cos(a) * r, z)), "gold", "matte", lift=0.08)
    star = [(sin(pi * k / 5) * (1.0 if k % 2 == 0 else 0.46), cos(pi * k / 5) * (1.0 if k % 2 == 0 else 0.46)) for k in range(11)]
    dice = random.Random(5)
    for k in range(FOLDS):
        for level, z in enumerate((1.340, 1.620, 1.880, 2.120)):
            if (k + level) % 2 or (k, level) in ((0, 1), (0, 0)) or (level == 3 and k % 4):
                continue
            size = (0.050, 0.060, 0.046, 0.036)[level] * dice.uniform(0.88, 1.08)
            p.add(_stitched(_rows([(x * size, y * size) for x, y in star], [(0.0, 0.0)] * 11, 2), 2 * pi * k / FOLDS, z + dice.uniform(-0.035, 0.035)), "yellow", "matte", lift=0.10)
    # Önde uyuyan ay: kapalı gözü, gülümsemesi
    arc = lambda r, x0, half, middle=pi, z0=0.0, n=12: [(x0 + r * cos(b), z0 + r * sin(b)) for b in (middle - half + 2 * half * i / n for i in range(n + 1))]
    p.add(_stitched(_rows(arc(0.132, 0.016, 2.05), arc(0.115, 0.076, 1.84), 4), 0.0, 1.640, 0.007), "yellow", "matte", lift=0.12)
    ink = lambda v, t, way: 0.12
    p.add(_stitched([arc(0.030, -0.070, 1.15, -HALF, 0.042, 6), arc(0.021, -0.070, 1.00, -HALF, 0.042, 6)], 0.0, 1.640, 0.016), "blue_dark", "matte", tones=ink)
    p.add(_stitched([arc(0.034, -0.056, 0.80, -HALF - 0.25, -0.026, 6), arc(0.026, -0.056, 0.70, -HALF - 0.25, -0.026, 6)], 0.0, 1.640, 0.016), "blue_dark", "matte", tones=ink)
    return finish([p], floor=False, reach=0.12)


# --- Havalandırma ve kolu ---

def _flange(p, at, r, rot=(0, 0, 0), bolts=8, color="gold"):
    """Borunun ekindeki vidalı bilezik."""
    p.add(placed(turned([(r * 0.94, -0.030), (r * 1.24, -0.026), (r * 1.30, -0.014), (r * 1.30, 0.014), (r * 1.24, 0.026), (r * 0.94, 0.030)], 20), at, rot), color, lift=0.06)
    heads = [orb(0.013, (cos(a) * r * 1.17, sin(a) * r * 1.17, s * 0.028), 6, 3) for a in (2 * pi * (k + 0.5) / bolts for k in range(bolts)) for s in (1, -1)]
    p.add(placed(joined(heads), at, rot), "steel", lift=0.14)


def vent_lever():
    """Sisi çeken havalandırma. lever aşağı çekilir (topuzu HIGH'ta), fan ortasındaki eksende döner. Arkası duvara dayanır."""
    p = Piece("vent_lever", smooth=40)
    cz = 0.950
    face = lambda shape, out=0.0: placed(shape, (0, -out, cz), (HALF, 0, 0))
    # Köşeleri kırık emaye levha ve köşelerindeki iri vidalar
    k = 0.620
    cut = [(k - 0.16, k), (k, k - 0.16), (k, -k + 0.16), (k - 0.16, -k), (-k + 0.16, -k), (-k, -k + 0.16), (-k, k - 0.16), (-k + 0.16, k)]
    p.add(slab(cut, 0.060, (0, -0.030, cz)), "gold", lift=-0.04)
    p.add(slab([(x * 0.955, z * 0.955) for x, z in cut], 0.040, (0, -0.066, cz)), "purple", "glaze", lift=0.04)
    for sx in (1, -1):
        for sz in (1, -1):
            x, z = sx * 0.476, cz + sz * 0.476
            p.add(turned([(0.040, 0), (0.040, 0.008), (0.030, 0.020), (0, 0.022)], 6, (x, -0.084, z), (HALF, 0, 0)), "gold", lift=0.12)
            for t in (0.10, -0.10):
                p.add(orb(0.014, (x + sx * t * 0.62, -0.086, z - sz * t * 0.62), 7, 4), "gold", lift=0.16)
    # Ağzı dışa kıvrılan bacalık, içi karanlık
    p.add(face(turned([(0.452, 0.086), (0.452, 0.0945), (0, 0.0955)], 32)), "black", "matte", tones=lambda v, t, way: 0.04)
    p.add(face(band([(0.450, 0.084), (0.452, 0.185), (0.474, 0.222), (0.512, 0.246), (0.556, 0.244), (0.580, 0.220), (0.576, 0.192), (0.548, 0.176), (0.528, 0.150), (0.524, 0.084)], 40)), "gold", lift=0.04)
    p.add(face(band([(0.434, 0.090), (0.434, 0.180), (0.451, 0.180), (0.451, 0.090)], 32)), "copper", lift=-0.16)
    p.add(face(joined([orb(0.0165, (cos(a) * 0.536, sin(a) * 0.536, 0.246), 6, 4) for a in (2 * pi * i / 20 for i in range(20))])), "copper", lift=0.16)
    # Önündeki tel kafes
    for r, out in ((0.445, 0.252), (0.300, 0.276), (0.160, 0.290)):
        p.add(face(ring(r, 0.0085, (0, 0, out), 32 if r > 0.2 else 20, tube_sides=4)), "steel", lift=0.08)
    for i in range(8):
        a = 2 * pi * (i + 0.5) / 8
        way = lambda r, out, slip: (cos(a + slip) * r, -out, cz + sin(a + slip) * r)
        p.add(wire([way(0.500, 0.244, 0), way(0.445, 0.256, 0.02), way(0.300, 0.280, 0.10), way(0.160, 0.294, 0.24)], 0.0085, 4, 2), "steel", lift=0.08)
    # Duvardaki kalın boru: şişkin süzgeç, vidalı bilezikler, duvara giren dirsek
    x, y = -0.370, -0.165
    sheen = lambda v, t, way: 0.46 + 0.10 * way.z - 0.10 * way.y - 0.10 * way.x  # boru iki parçadır; ek yerinde tonu atlamasın
    p.add(turned([(0.150, 1.545), (0.170, 1.560), (0.150, 1.600), (0.108, 1.660), (0.106, 1.700)], 20, (x, y, 0)), "copper", lift=0.04)
    p.add(turned([(0.106, 1.690), (0.106, 2.060), (0.112, 2.075), (0.150, 2.130), (0.172, 2.200), (0.178, 2.290), (0.172, 2.380), (0.150, 2.450), (0.112, 2.505), (0.106, 2.520), (0.106, 3.020)], 20, (x, y, 0), squash=(1, 0.90)), "copper", tones=sheen)
    for z in (1.700, 2.070, 2.510, 2.900):
        _flange(p, (x, y, z), 0.108)
    p.add(ring(0.176, 0.012, (x, y, 2.290), 24, tube_sides=5, squash=(1, 0.90)), "gold", lift=0.10)
    p.add(joined([orb(0.0115, (x + cos(a) * r, y + sin(a) * r * 0.90, z), 6, 3) for z, r in ((2.190, 0.172), (2.390, 0.172)) for a in (pi + 2 * pi * (i + 0.5) / 18 for i in range(9))]), "gold", lift=0.18)
    p.add(tube(curve([(x, y, 3.000), (x, y, 3.180), (x, y + 0.012, 3.290), (x, y + 0.060, 3.360), (x, y + 0.130, 3.385), (x, 0.0, 3.388)], 3), 0.106, 16), "copper", tones=sheen)
    p.add(turned([(0.200, 0), (0.200, 0.016), (0.180, 0.030), (0.120, 0.034), (0.104, 0.040)], 24, (x, -0.001, 3.388), (HALF, 0, 0)), "gold", lift=0.06)
    p.add(joined([orb(0.014, (x + cos(a) * 0.158, -0.034, 3.388 + sin(a) * 0.158), 6, 3) for a in (2 * pi * i / 8 for i in range(8))]), "steel", lift=0.14)
    # Dumanı tüten küçük düdük
    p.add(wire([(x + 0.10, y, 2.720), (x + 0.190, y, 2.725), (x + 0.215, y, 2.770), (x + 0.215, y, 2.840)], 0.022, 8, 4), "copper", lift=0.06)
    p.add(turned([(0.022, 2.830), (0.038, 2.842), (0.038, 2.910), (0.030, 2.920), (0.034, 2.932), (0.034, 3.000), (0.022, 3.022), (0, 3.026)], 12, (x + 0.215, y, 0)), "gold", lift=0.10)
    # Kolun yuvası: iki yay levha arasında yarık
    pivot = (0, -0.170, 2.300)
    p.add(box((0.270, 0.050, 0.560), (0, -0.025, 2.390), 0.016), "gold", lift=-0.02)
    p.add(box((0.220, 0.040, 0.500), (0, -0.056, 2.390), 0.012), "purple", "glaze", lift=0.04)
    for sx in (1, -1):
        for sz in (1, -1):
            p.add(orb(0.014, (sx * 0.112, -0.053, 2.390 + sz * 0.256), 7, 4), "steel", lift=0.14)
        arc = [(0.074, 0.180), (0.074, -0.180)] + [(-0.170 - cos(a) * 0.150 + 0.0, sin(a) * 0.180) for a in (-HALF + pi * i / 12 for i in range(13))]
        cheek = [(q, h) for q, h in arc]
        p.add(placed(slab(cheek, 0.016), (sx * 0.046, 0, 2.300), (0, 0, HALF)), "gold", lift=0.06)
        p.add(tube([(sx * 0.056, -0.170 - cos(a) * 0.138, 2.300 + sin(a) * 0.166) for a in (-1.35 + 2.70 * i / 10 for i in range(11))], 0.0085, 5), "gold_dark", lift=0.14)
        p.add(turned([(0.040, 0), (0.040, 0.012), (0.024, 0.022), (0, 0.024)], 12, (sx * 0.054, pivot[1], pivot[2]), (0, sx * HALF, 0)), "steel", lift=0.10)
    # İnce boru: yuvadan bacalığa, ortasında vanası
    p.add(tube([(0, -0.120, 2.140), (0, -0.120, 1.560)], 0.040, 12), "copper", lift=0.04)
    for z in (2.095, 1.600):
        _flange(p, (0, -0.120, z), 0.042, bolts=6)
    p.add(orb((0.062, 0.062, 0.070), (0, -0.120, 1.840), 14, 9), "gold", lift=0.04)
    p.add(cylinder(0.014, 0.090, (0, -0.170, 1.840), 8, (HALF, 0, 0)), "steel", lift=0.06)
    p.add(ring(0.078, 0.014, (0, -0.262, 1.840), 20, (HALF, 0, 0), 6), "teal", "glaze", lift=0.08)
    p.add(joined([tube([(0, -0.262, 1.840), (cos(a) * 0.076, -0.262, 1.840 + sin(a) * 0.076)], 0.009, 5) for a in (HALF + 2 * pi * i / 5 for i in range(5))]), "teal", "glaze", lift=0.04)
    p.add(orb((0.022, 0.014, 0.022), (0, -0.268, 1.840), 9, 5), "gold", lift=0.12)
    # Kabarcıklı cam tüp ile göstergesi
    x = 0.400
    p.add(turned([(0.060, 1.560), (0.076, 1.572), (0.076, 1.600), (0.092, 1.612), (0.092, 1.650), (0.070, 1.664)], 16, (x, -0.120, 0)), "gold", lift=0.06)
    p.add(cylinder(0.066, 0.520, (x, -0.120, 1.655), 16), "emerald", "jewel", tones=lambda v, t, way: 0.34 + 0.34 * (v.z - 1.655) / 0.52 + 0.20 * max(way.x * -0.6 - way.y * 0.6, 0.0))
    dice = random.Random(4)
    p.add(joined([orb(r, (x + cos(a) * 0.063, -0.120 + sin(a) * 0.063, z), 7, 4) for a, r, z in ((dice.uniform(pi, 2 * pi), dice.uniform(0.008, 0.018), 1.70 + 0.42 * i / 11) for i in range(12))]), "emerald", "jewel", lift=0.40)
    for a in (pi * 1.12, pi * 1.5, pi * 1.88, pi * 0.5):
        p.add(tube([(x + cos(a) * 0.082, -0.120 + sin(a) * 0.082, 1.640), (x + cos(a) * 0.082, -0.120 + sin(a) * 0.082, 2.190)], 0.0075, 5), "gold", lift=0.10)
    p.add(turned([(0.070, 2.168), (0.092, 2.180), (0.092, 2.218), (0.070, 2.232), (0.034, 2.262), (0.028, 2.300)], 16, (x, -0.120, 0)), "gold", lift=0.06)
    p.add(wire([(x, -0.120, 2.290), (x, -0.120, 2.360), (x - 0.030, -0.110, 2.402), (x - 0.120, -0.090, 2.410), (0.120, -0.070, 2.410)], 0.022, 8, 4), "copper", lift=0.06)
    dial = lambda shape, out=0.0: placed(shape, (x, -0.150 - out, 2.500), (HALF, 0, 0))
    p.add(dial(turned([(0.060, -0.050), (0.118, -0.036), (0.130, -0.010), (0.130, 0.020), (0.118, 0.032), (0.106, 0.030), (0.102, 0.012), (0, 0.012)], 24)), "gold", lift=0.06)
    p.add(dial(turned([(0.102, 0.010), (0.102, 0.016), (0, 0.017)], 24)), "white", "glaze", tones=lambda v, t, way: 0.72)
    for a0, a1, color in ((2.36, 1.10, "green"), (1.04, 0.10, "yellow"), (0.04, -0.80, "red")):
        rim = [(cos(a0 + (a1 - a0) * i / 5) * r, sin(a0 + (a1 - a0) * i / 5) * r) for r, order in ((0.090, range(6)), (0.066, range(5, -1, -1))) for i in order]
        p.add(slab(rim, 0.004, (x, -0.168, 2.500)), color, "glaze", lift=0.16)
    p.add(placed(slab([(-0.007, -0.022), (0.007, -0.022), (0.003, 0.078), (-0.003, 0.078)], 0.005), (x, -0.173, 2.500), (0, 0.80, 0)), "black", "glaze", lift=0.06)
    p.add(orb((0.014, 0.008, 0.014), (x, -0.176, 2.500), 9, 5), "gold", lift=0.14)
    p.add(cylinder(0.020, 0.080, (x, -0.120, 2.355), 8), "copper", lift=0.04)
    p.add(tube([(x, -0.120, 2.500), (x, 0.0, 2.500)], 0.030, 8), "gold_dark")

    fan = Piece("fan", (0, -0.200, cz), smooth=40)
    for i in range(6):  # ucuna doğru genişleyen, eğik kanatlar
        rows = []
        for r, wide, tilt in ((0.070, 0.045, 0.95), (0.140, 0.080, 0.80), (0.250, 0.120, 0.62), (0.350, 0.130, 0.50), (0.405, 0.100, 0.45), (0.424, 0.050, 0.42)):
            lag = 0.35 * (r - 0.07)
            rows.append([Vector((u * wide * cos(tilt) + lag, -0.190 + u * wide * sin(tilt) * 0.62 + h, r)) for u, h in ((-1, 0), (-0.3, -0.007), (0.4, -0.007), (1, 0), (0.4, 0.007), (-0.3, 0.007))])
        fan.add(placed((*_lofted(rows),), (0, 0, cz), (0, 2 * pi * i / 6, 0)), "teal" if i % 2 else "yellow", "glaze", lift=0.06)
    hub = lambda shape: placed(shape, (0, 0, cz), (HALF, 0, 0))
    fan.add(hub(turned([(0.050, 0.110), (0.092, 0.120), (0.098, 0.160), (0.094, 0.186), (0.074, 0.216), (0.042, 0.236), (0, 0.244)], 20)), "red_dark", "glaze", lift=0.08)
    swirl = []
    for i in range(23):
        t = i / 22
        r = 0.090 * (1 - t)
        swirl.append((cos(9.6 * t) * r, sin(9.6 * t) * r, 0.244 - 7.2 * r * r))
    fan.add(hub(tube(swirl, [0.0095 - 0.004 * i / 22 for i in range(23)], 5)), "white", "glaze", lift=0.16)

    lever = Piece("lever", pivot)
    lever.add(placed(turned([(0.040, -0.024), (0.044, -0.014), (0.044, 0.014), (0.040, 0.024)], 14), pivot, (0, HALF, 0)), "steel", lift=0.06)
    lever.add(tube([pivot, (0, -0.215, 2.387), (0, -0.262, 2.476), (0, -0.300, HIGH)], [0.024, 0.020, 0.018, 0.024], 9), "steel", lift=0.06)
    lever.add(placed(turned([(0.020, 0), (0.036, 0.008), (0.036, 0.022), (0.024, 0.034)], 12), (0, -0.273, 2.496), (0.46, 0, 0)), "gold", lift=0.10)
    knob(lever, (0, -0.310, HIGH + 0.020), 1.05)
    return finish([p, fan, lever], floor=False, reach=0.14)


def _lofted(rows):
    from shapes import _skin
    n = len(rows[0])
    faces = []
    _skin([list(range(n * i, n * i + n)) for i in range(len(rows))], faces, n)
    return [v for row in rows for v in row], faces


# --- Duvardaki kol ve gıcırdayan tahtalar ---

def coop_latch():
    """Duvara asılı ferforje kol: kırmızı topuzu HIGH'ta, mili topuzun 0,48 m sağındadır. Oyunda kümes sürgüsü ve avize kolu olur."""
    at = Vector((0.880, -1.350, HIGH))
    p = Piece("coop_latch", at, smooth=42)
    turn = lambda shape, out: placed(shape, at + Vector((0, 0.060 - out, 0)), (HALF, 0, 0))
    # Duvardaki gül levha ve mil
    p.add(turn(turned([(0.118, 0), (0.124, 0.008), (0.116, 0.020), (0.090, 0.026), (0.084, 0.018), (0.050, 0.020)], 32, lobes=8), 0.0), "gold", lift=0.04)
    p.add(turn(spun(placed(leaf(0.100, 0.060, 0.016, bend=0.010, ribs=3), rot=(-HALF, 0, 0)), 8), 0.018), "gold", lift=0.12)
    p.add(turn(turned([(0.056, 0.016), (0.056, 0.060), (0.046, 0.070)], 18), 0.0), "iron", lift=0.10)
    # Burmalı kol: kökte yassı, ortada burgu, uçta kıvrım
    k = -1  # kol sola uzanır
    x = lambda q: at.x + k * q
    y = at.y - 0.020
    p.add(tube([(x(-0.075), y, at.z), (x(0.0), y, at.z), (x(0.085), y, at.z)], [0.030, 0.050, 0.026], 10, 0.60), "iron", lift=0.12)
    twist = []
    for i in range(15):
        q = 0.075 + 0.270 * i / 14
        twist.append([Vector((x(q), y + cos(a) * 0.0245, at.z + sin(a) * 0.0245)) for a in (0.42 * i + HALF * j for j in range(4))])
    p.add(_lofted(twist), "iron", lift=0.10)
    for q in (0.082, 0.340):
        p.add(ring(0.030, 0.0095, (x(q), y, at.z), 14, (0, HALF, 0), 5), "gold", lift=0.10)
    p.add(tube([(x(0.340), y, at.z), (x(0.440), y, at.z)], [0.020, 0.015], 9), "iron", lift=0.10)
    p.add(turn(turned([(0.040, 0.066), (0.044, 0.076), (0.030, 0.088), (0, 0.092)], 16), 0.0), "gold", lift=0.12)
    tail = [(x(-0.070), y, at.z), (x(-0.115), y, at.z + 0.012), (x(-0.140), y, at.z + 0.050), (x(-0.112), y, at.z + 0.078), (x(-0.086), y, at.z + 0.056)]
    p.add(wire(tail, [0.024, 0.019, 0.015, 0.012, 0.010], 7, 3), "iron", lift=0.12)
    p.add(placed(turned([(0.018, 0), (0.034, 0.006), (0.034, 0.018), (0.022, 0.026)], 12), (x(0.415), y, at.z), (0, -HALF, 0)), "gold", lift=0.10)
    knob(p, (x(0.480), y, at.z), 1.05)
    return p


def creaky_planks():
    """Dört gevşek tahta: bir ucundan kalkmış, bel vermiş, çatlamış, çivisi oynamış. Döşemenin üstüne serilir."""
    dice = random.Random(33)
    parts = []
    for i, end in ((1, 1), (3, -1), (4, 1), (6, -1)):
        x = -0.875 + 0.25 * i
        p = Piece(f"plank_{len(parts) + 1}", (x, end * 0.995, 0.0), smooth=30)
        half, tilt = 0.108, 0.022
        # t: menteşe ucunda 0, kalkan uçta 1; kalkan uç yukarı kıvrılır, tahta boyunca hafifçe burulur
        lift = lambda t: 0.004 + tilt * 1.99 * t + 0.016 * max(t - 0.70, 0) ** 2 * 11
        spin = dice.uniform(-0.010, 0.010)
        lean = dice.uniform(-0.05, 0.05)
        split = dice.uniform(-0.035, 0.035)
        deep = dice.uniform(0.24, 0.34)  # kalkan uçtaki yarığın boyu
        cuts = [0.0, 0.004, 0.14, 0.30, 0.46, 0.60, 0.72, 0.80, 0.88, 0.94, 0.996, 1.0]
        ragged = [dice.uniform(-0.020, 0.020) for _ in range(6)]

        def place(u, t, h):
            yy = end * (0.995 - 1.985 * t)
            wave = 0.004 * sin(t * 9 + i)
            return Vector((x + u * half * (1 - 0.02 * sin(t * 7 + i)) + (t - 0.5) * 1.98 * spin * end + wave, yy, lift(t) + h + u * half * lean * (0.4 + t) - 0.004 * (1 - u * u)))

        for side in (-1, 1):  # yarık tahtayı kalkan ucunda ikiye ayırır
            rows = []
            for n, t in enumerate(cuts):
                gap = max(t - (1 - deep), 0.0) / deep
                inner = split / half + side * (0.0005 + 0.075 * gap ** 0.8)
                outer = side * (1.0 if 0 < n < len(cuts) - 1 else 0.985)
                jag = (0.012 * ragged[n % 6] / 0.02 if t > 0.99 else 0.0)
                tt = min(t + jag * 0.5, 1.004)
                thick = 0.040
                rows.append([place(inner, tt, thick * 0.5), place(outer - side * 0.05, tt, thick * 0.5), place(outer, tt, thick * 0.5 - 0.007), place(outer, tt, -thick * 0.35), place(outer - side * 0.05, tt, -thick * 0.5), place(inner, tt, -thick * 0.5)])
            verts, faces = _lofted(rows)
            p.add((verts, faces), "wood_light", "matte", lift=0.02 + 0.03 * side)
        # Damarlar: yüzeyde ince koyu çizgiler, bir de budak
        def top(u, t):
            """Tahtanın yüzünün 0,8 mm üstü; yüz yarıktan kenara düz iner."""
            crack, rim = split / half, 0.95 if u > split / half else -0.95
            return place(u, t, 0.0208 + 0.004 * (crack * crack + (rim * rim - crack * crack) * (u - crack) / (rim - crack) - u * u))

        for q in range(3):  # inceler uzaktan nokta nokta görünürdü
            u, t0 = -0.70 + 0.62 * q + dice.uniform(-0.12, 0.12), dice.uniform(0.04, 0.55)
            long = dice.uniform(0.14, 0.30)
            if abs(u - split / half) < 0.20:
                u += 0.32
            line = [top(u + 0.06 * sin(6 * s + i), t0 + long * s) for s in (k / 5 for k in range(6))]
            p.add(tube(line, [0.0010, 0.0050, 0.0074, 0.0062, 0.0040, 0.0010], 4, 0.30), "wood_dark", "matte", lift=0.02)
        u, t = dice.choice((-0.5, 0.5)), dice.uniform(0.20, 0.62)
        spot = top(u, t)
        for r, h, color, raise_ in ((0.026, 0.0012, "wood", 0.02), (0.017, 0.0024, "wood_dark", 0.06), (0.008, 0.0034, "wood", -0.06)):
            p.add(placed(turned([(r, -0.004), (r * 0.96, h * 0.6), (0, h)], 12, squash=(0.78, 1.25)), spot), color, "matte", lift=raise_)
        # Çiviler: kökteki ikisi sıkı, uçtakiler başını çıkarmış
        for t, up in ((0.035, 0.0), (0.905, 0.018)):
            for u in (-0.62, 0.62):
                q = top(u, t)
                p.add(placed(turned([(0.0045, -0.02), (0.0045, up), (0.0125, up + 0.001), (0.0115, up + 0.006), (0, up + 0.007)], 9), q, (0.16 * (up > 0) * u, 0.22 * (up > 0) * u, 0)), "steel", lift=0.10)
        parts.append(p)
    return parts


CATALOG = {"obstacles": {"cuckoo_clock": cuckoo_clock, "music_box": music_box, "parrot_cage": parrot_cage, "parrot_cover": parrot_cover, "vent_lever": vent_lever}}
