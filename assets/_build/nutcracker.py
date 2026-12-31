"""Kurmalı asker: tornadan çıkmış, boyanıp cilalanmış ahşap oyuncak. Dirseği ve dizi ahşap bilyedir; iki yanında
her parça tek kemiğe bağlıdır, onun için hiçbir yeri esnemez. Boya folk.py'nindir."""
from math import atan2, cos, hypot, pi, sin

from characters import human_bones, oval, spread
from folk import Outfit, Skull, bare, dim, fade, fluff, mix, rgb, seated, smooth_path, spun, tuft, wave
from shapes import Part, Vector, ball, cylinder, lathe, loft, ring, skeleton, slab, tube

TAU, HALF = 2 * pi, pi / 2
D = dict(hips=0.80, spine=0.93, chest=1.10, neck=1.37, head=1.45, top=1.85, arm_z=1.27,
         arm_x=(0.05, 0.21, 0.47, 0.71, 0.90), leg_x=0.105, knee=0.44, ankle=0.10)
FLAT = (1, 0.80)
HEAD = Skull((0, 0, 1.640), (0.178, 0.168, 0.195), 3.6)
EYE = 1.69
RED, BLUE, WHITE, GOLD, WOOD = "#d23f3f", "#33599c", "#f6f0e2", "#e2ab3d", "#c98d5c"


def lacquer(color, v, along=2):
    """Cilalı boya: fırçanın izi ve altından sezilen damar."""
    q = [v.x * 95, v.y * 95, v.z * 95]
    q[along] *= 0.10
    return rgb(color) * (0.955 + 0.05 * wave(*q) + 0.02 * wave(v.x * 14, v.y * 14, v.z * 14))


def bare_wood(v, along=2, base=WOOD):
    q = [v.x * 70, v.y * 70, v.z * 70]
    q[along] *= 0.12
    return mix(base, "#9a6238", 0.45 * fade(wave(*q), -0.1, 0.9))


def chipped(color, v, near, along=2):
    """near: kenara yakınlık 0..1; orada boya yer yer kalkmıştır, altından ahşap görünür."""
    worn = fade(wave(v.x * 60, v.y * 60, v.z * 60) * 0.5 + near, 1.12, 1.24)
    return mix(lacquer(color, v, along), bare_wood(v, along), 0.9 * worn)


def _torso(o, torso):
    coat = [(0.246, 0.722), (0.2520, 0.730), (0.2480, 0.760), (0.2350, 0.820), (0.2210, 0.880), (0.2150, 0.925), (0.2130, 0.985), (0.2160, 1.050),
            (0.2250, 1.120), (0.2330, 1.180), (0.2340, 1.230), (0.2260, 1.285), (0.1980, 1.330), (0.1500, 1.362), (0.0950, 1.382)]

    def paint(v, n):
        t = atan2(v.x, -v.y / 0.80)
        u = t * 0.225
        c = chipped(RED, v, 1 - fade(v.z, 0.724, 0.745))
        hem = max(1 - fade(abs(v.z - 0.756), 0.0055, 0.0075), 0.0)
        c = mix(c, GOLD, 0.95 * hem)
        if abs(t) < 1.2 and 0.97 < v.z < 1.30:  # düğmelerin arasındaki sırma
            for z in (1.02, 1.12, 1.22):
                braid = (1 - fade(abs(v.z - z + 0.010 * cos(u * 60)), 0.0036, 0.0056)) * (1 - fade(abs(u), 0.108, 0.113))
                c = mix(c, GOLD, 0.95 * braid)
        if abs(t) > 2.4 and v.z < 0.91:  # arkadaki yırtmaç
            c = mix(c, "#7c1f2b", 0.9 * (1 - fade((pi - abs(t)) * 0.225, 0.0015, 0.0045)))
            c = mix(c, GOLD, 0.9 * (1 - fade(abs((pi - abs(t)) * 0.225 - 0.012), 0.0014, 0.0030)))
        return c
    inside = [(0.0, 0.800), (0.150, 0.796), (0.225, 0.770)]
    o.wear(spun(inside + coat, 32, None, FLAT), paint, torso, zoom=1.1, veil=0.55)
    o.wear(spun([(0.0, 0.700), (0.080, 0.706), (0.150, 0.726), (0.190, 0.765), (0.200, 0.810)], 22, None, FLAT), lambda v, n: lacquer(WHITE, v), torso)
    # Kemer ve tokası
    o.wear(spun([(0.208, 0.896), (0.2275, 0.899), (0.2285, 0.927), (0.2260, 0.955), (0.206, 0.958)], 32, None, FLAT),
           lambda v, n: mix(lacquer(WHITE, v, 0), GOLD, 0.85 * (1 - fade(abs(abs(v.z - 0.927) - 0.022), 0.0016, 0.0030))), torso)
    o.add(seated(slab([(cos(a) * 0.046, sin(a) * 0.036) for a in (TAU * i / 20 for i in range(20))], 0.014), (0, -0.188, 0.927)), "gold", "metal", torso)
    points = [(sin(TAU * i / 10) * (0.022 if i % 2 == 0 else 0.0095), cos(TAU * i / 10) * (0.022 if i % 2 == 0 else 0.0095)) for i in range(10)]
    o.add(seated(slab(points, 0.010), (0, -0.196, 0.927)), "bronze", "metal", torso)
    # Çapraz kayışlar göğsün üstünden ve sırttan dolanır
    def on(t, z, out=0.0):
        r = 0.2
        for (a, p), (b, q) in zip(coat, coat[1:]):
            if p <= z <= q:
                r = a + (b - a) * (z - p) / (q - p)
        return Vector((sin(t) * (r + out), -cos(t) * (r + out) * 0.80, z))
    def away(t, z):
        e = 0.004
        return (on(t + 0.02, z) - on(t - 0.02, z)).cross(on(t, z + e) - on(t, z - e)).normalized()
    half = ((-0.86, 0.945), (-0.56, 1.030), (-0.20, 1.125), (0.16, 1.210), (0.46, 1.278), (0.74, 1.325), (1.10, 1.350))
    round_ = half + ((HALF, 1.356),) + tuple((pi - t, z) for t, z in half[::-1])
    for k, s in enumerate((1, -1)):  # biri sağ kalçadan sol omza, arkadan yine sağ kalçaya
        turns = [(q.x, q.y) for q in smooth_path([Vector((t, z, 0)) for t, z in round_], 25)]
        pts = [on(s * t, z, 0.004 + 0.0045 * k) for t, z in turns]
        sections = []
        for i, (p, (t, z)) in enumerate(zip(pts, turns)):
            face = away(s * t, z)
            side = (pts[min(i + 1, 24)] - pts[max(i - 1, 0)]).normalized().cross(face).normalized()
            sections.append([p + side * x * 0.026 + face * y * 0.0045 for x, y in ((1, -1.6), (1, 0.5), (0.8, 1), (-0.8, 1), (-1, 0.5), (-1, -1.6))])
        o.wear(loft(sections), lambda v, n: lacquer(WHITE, v), torso, veil=0.7)
    plate = on(0, 1.170, 0.012)
    o.add(ball((0.034, 0.011, 0.040), plate, 14, 7), "gold", "metal", torso)
    o.add(seated(slab([(x * 0.85, z * 0.85) for x, z in points], 0.010), plate + Vector((0, -0.010, 0))), "bronze", "metal", torso)
    for s in (1, -1):
        for z in (1.02, 1.12, 1.22):
            at = on(s * 0.56, z, 0.005)
            o.add(ball((0.0165, 0.0125, 0.0165), at, 10, 6), "gold", "metal", torso)
        o.add(ball((0.0150, 0.0110, 0.0150), on(pi - s * 0.20, 0.880, 0.004), 10, 6), "gold", "metal", torso)
    # Dik yaka
    o.wear(spun([(0.090, 1.352), (0.1230, 1.356), (0.1260, 1.372), (0.1180, 1.410), (0.1210, 1.424), (0.1130, 1.430), (0.1040, 1.422), (0.0700, 1.418)], 26, None, (1, 0.95)),
           lambda v, n: mix(lacquer(BLUE, v, 0), GOLD, 0.95 * (1 - fade(abs(v.z - 1.416), 0.0060, 0.0085))), "Neck")
    o.wear(spun([(0.074, 1.36), (0.074, 1.50)], 18), lambda v, n: bare_wood(v), "Neck", veil=0.6)


def _face_paint(v, n):
    """Yüz, ahşabın üstüne boyanmıştır: al yanaklar, kaşlar, çenenin iki yarığı."""
    c = rgb("#f2b98f") * (0.985 + 0.035 * wave(v.x * 80, v.y * 80, v.z * 9))
    front, x = fade(-v.y, 0.02, 0.09), abs(v.x)
    c = mix(c, "#ee6f74", 0.85 * front * (1 - fade(hypot(x - 0.112, v.z - 1.603), 0.030, 0.038)))
    c = mix(c, "#fbd9d4", 0.5 * front * (1 - fade(hypot(x - 0.121, v.z - 1.614), 0.004, 0.010)))
    slot = max((1 - fade(abs(x - 0.076), 0.0022, 0.0042)) * (1 - fade(v.z, 1.553, 1.558)), (1 - fade(abs(v.z - 1.5555), 0.0018, 0.0036)) * (1 - fade(x, 0.076, 0.079)))
    c = mix(c, "#6a3b2a", 0.92 * front * slot)
    # Ensede boyalı saç
    hair = fade(v.y, 0.010 + 0.05 * fade(v.z, 1.60, 1.70), 0.020 + 0.05 * fade(v.z, 1.60, 1.70)) * fade(v.z, 1.560 + 0.008 * sin(atan2(v.y, v.x) * 14), 1.566 + 0.008 * sin(atan2(v.y, v.x) * 14))
    return mix(c, dim("#3a2f2c", 0.95 + 0.12 * sin(atan2(v.y, v.x) * 60)), hair)


def _head(o):
    o.wear(HEAD.skin(30, 14), _face_paint, "Head", zoom=1.5, veil=0.35)
    for s in (1, -1):
        eye = Vector((s * 0.075, -0.170, EYE))
        o.wear(ball((0.055, 0.030, 0.065), eye, 18, 9), lambda v, n, eye=eye: mix("#fdfaf2", "#cfc6cc", 0.5 * fade(v.z - eye.z, 0.02, 0.06)), "Head", zoom=1.4, plain=True)
        seen = Vector((s * 0.066, -0.196, EYE - 0.005))
        o.wear(ball((0.022, 0.014, 0.030), seen, 14, 6), lambda v, n, seen=seen: mix("#3f6fb0", "#1d1b22", fade(1 - hypot((v.x - seen.x) / 0.022, (v.z - seen.z) / 0.030), 0.10, 0.24)), "Head", zoom=1.8, plain=True)
        o.wear(ball((0.0070, 0.0035, 0.0080), (seen.x + 0.0075, -0.2070, seen.z + 0.0125), 8, 5), "#ffffff", "Head", plain=True)
        o.wear(ball((0.026, 0.042, 0.056), (s * 0.183, 0.012, 1.655), 12, 8, (0, s * 0.08, 0)), lambda v, n: mix(rgb("#f2b98f") * 0.96, "#c77f62", 0.8 * (1 - fade(hypot(v.y - 0.006, (v.z - 1.660) * 0.75), 0.012, 0.022)) * fade(abs(n.x), 0.3, 0.7)), "Head", zoom=1.3)
        # Kıvrık bıyık: oyulmuş, parlak siyah
        curl = smooth_path([Vector((s * x, y, z)) for x, y, z in ((0.004, -0.196, 1.590), (0.040, -0.207, 1.577), (0.082, -0.198, 1.578), (0.116, -0.182, 1.598), (0.134, -0.170, 1.626), (0.122, -0.172, 1.644), (0.108, -0.176, 1.634))], 13)
        thick = [q.x for q in smooth_path([Vector((r, 0, 0)) for r in (0.0150, 0.0225, 0.0190, 0.0125, 0.0085, 0.0070, 0.0030)], 13)]
        o.wear(tube(curl, thick, 10, 0.9), lambda v, n, t, a: mix("#2b2730", "#5a5260", 0.55 * fade(sin(a * 7), 0.3, 0.95)), "Head", zoom=1.2, along=True)
    o.wear(ball((0.030, 0.038, 0.030), (0, -0.196, 1.626), 14, 8), lambda v, n: mix("#f0a58c", "#e2574f", fade(-v.y, 0.205, 0.232)), "Head", zoom=1.4)
    # Ceviz kıran dişler
    for row, (z, high) in enumerate(((1.5370, 0.0165), (1.5130, 0.0140))):
        for k in range(6):
            x = (k - 2.5) * 0.0225
            y = HEAD.front(x, z, 0.0075 - 0.0025 * row)
            corners = [(cos(a) * 0.004 + sx * 0.0064, sin(a) * 0.004 + sz * (high / 2 + 0.002)) for sx, sz, first in ((1, -1, -HALF), (1, 1, 0), (-1, 1, HALF), (-1, -1, pi)) for a in (first, first + HALF)]
            o.wear(loft([[Vector((x + a, y + d, z + b)) for a, b in corners] for d in (0.012, 0.0, -0.0015)]), lambda v, n: mix("#fffaf0", "#d8cbb4", 0.4 * fade(v.z, 1.545, 1.552)), "Head", smooth=30, plain=True)


def _fur(sides=42, layers=7):
    """Kat kat inen kürk: her katın ucu tutam tutamdır, bir alttakinin üstüne düşer."""
    shape = ((1.785, 0.206), (1.870, 0.216), (1.950, 0.221), (2.030, 0.218), (2.110, 0.204), (2.170, 0.176), (2.210, 0.126), (2.232, 0.060))

    def wide(z):
        for (a, p), (b, q) in zip(shape, shape[1:]):
            if z <= b:
                return p + (q - p) * max(z - a, 0) / (b - a)
        return shape[-1][1]
    steps = [1.790 + 0.440 * (1 - (1 - j / layers) ** 1.25) for j in range(layers + 1)]
    ring_ = lambda r, z: [Vector((cos(TAU * i / sides) * r(i), sin(TAU * i / sides) * r(i) * 0.96, z(i))) for i in range(sides)]
    rows = [ring_(lambda i: 0.180, lambda i: 1.790)]
    for j in range(layers):
        low, high = steps[j], steps[j + 1]
        lock = lambda i, j=j: (1.0 if (i + j * 2) % 3 == 0 else 0.25) * (0.75 + 0.25 * wave(i * 1.7, j * 2.3, 0.5))
        rows.append(ring_(lambda i: wide(low) + 0.004 + 0.011 * lock(i), lambda i: low + (0.004 if j else 0.010) - 0.024 * lock(i) * (1 if j else 0.3)))
        rows.append(ring_(lambda i: wide((low + high) / 2) + 0.004 + 0.004 * lock(i), lambda i: (low + high) / 2))
        rows.append(ring_(lambda i: max(wide(high) - 0.003, 0.02), lambda i: high + 0.004))
    return bare(loft([*rows, [Vector((0, 0, 2.238))]]))


def _hat(o):
    """Ayı kürkünden uzun başlık: altın şerit, arma, zincir, siperlik ve kırmızı tüy."""
    o.wear(_fur(), lambda v, n: mix("#24212a", "#4f4a59", 0.30 + 0.24 * wave(atan2(v.y, v.x) * 30, v.z * 16, 1.0) + 0.20 * wave(atan2(v.y, v.x) * 74, v.z * 30, 5.0)), "Head", zoom=0.9, veil=0.8)
    o.wear(spun([(0.140, 1.762), (0.2010, 1.760), (0.2040, 1.774), (0.2010, 1.789), (0.180, 1.792)], 32, None, (1, 0.96)), lambda v, n: lacquer("#b8313a", v, 0), "Head")
    for z in (1.761, 1.789):
        o.add(tube([(cos(q) * 0.2030, sin(q) * 0.2030 * 0.96, z) for q in (TAU * i / 28 for i in range(28))], 0.0055, 6, closed=True), "gold", "metal", "Head")

    def peak(k, i, count=12):
        t = (i / count - 0.5) * 2.0
        out = 0.196 + 0.092 * k * max(cos(t * 1.5), 0) ** 0.6
        return Vector((sin(t) * out, -cos(t) * out * 0.96, 1.768 - 0.030 * k * max(cos(t * 1.5), 0) ** 0.5))
    rows = [[peak(k, i) for i in range(13)] + [peak(k, i) + Vector((0, 0, -0.010)) for i in range(12, -1, -1)] for k in (0.0, 0.5, 0.88, 1.0)]
    o.wear(loft(rows), lambda v, n: mix("#2b2730", GOLD, 0.95 * fade(hypot(v.x, v.y / 0.96), 0.196 + 0.080 * max(cos(atan2(v.x, -v.y / 0.96) * 1.5), 0) ** 0.6, 0.199 + 0.081 * max(cos(atan2(v.x, -v.y / 0.96) * 1.5), 0) ** 0.6) * fade(n.z, 0.1, 0.4)), "Head", smooth=50)
    # Arma: ışınlı levha
    rays = [(sin(TAU * i / 24) * (0.066 if i % 2 == 0 else 0.052), cos(TAU * i / 24) * (0.074 if i % 2 == 0 else 0.058)) for i in range(24)]
    o.add(seated(slab(rays, 0.012), (0, -0.2300, 1.945), (0.02, 0, 0)), "gold", "metal", "Head")
    o.add(ball((0.038, 0.014, 0.042), (0, -0.236, 1.945), 14, 7), "bronze", "metal", "Head")
    points = [(sin(TAU * i / 10) * (0.026 if i % 2 == 0 else 0.0115), cos(TAU * i / 10) * (0.028 if i % 2 == 0 else 0.0125)) for i in range(10)]
    o.add(seated(slab(points, 0.012), (0, -0.2465, 1.945)), "gold", "metal", "Head")
    # Alnın üstünden sarkan zincir
    chain_ = [Vector((sin(t) * 0.2380, -cos(t) * 0.2380 * 0.96, 1.905 - 0.075 * cos(t * 1.25))) for t in (-1.22 + 2.44 * i / 16 for i in range(17))]
    o.add(tube(chain_, [0.0052 * (1.25 if i % 2 else 0.85) for i in range(17)], 6), "gold", "metal", "Head")
    for end in (chain_[0], chain_[-1]):
        o.add(ball(0.016, end, 10, 6), "gold", "metal", "Head")
    # Yandaki kabarık tüy ve yuvası
    o.wear(tuft((0.036, 0.044, 0.165), (0.262, 0.012, 2.020), 14, 13, 0.10, 2.0), lambda v, n: fluff(mix("#a32a33", "#ee6a5c", fade(v.z, 1.86, 2.16)), v) * (0.94 + 0.08 * sin(v.z * 150 + atan2(v.y - 0.012, v.x - 0.262) * 5)), "Head")
    o.add(lathe([(0.0, 0.0), (0.020, 0.004), (0.017, 0.022), (0.027, 0.050), (0.022, 0.052)], 12, (0.262, 0.012, 1.832)), "gold", "metal", "Head")


def _arms(o):
    x1, x2, x3 = D["arm_x"][1:4]
    z = D["arm_z"]
    turned = lambda shape: ([Vector((v.z, v.x, z + v.y)) for v in shape[0]], shape[1])
    sleeve = lambda v, n: chipped(RED, v, max(1 - fade(abs(v.x - (x2 - 0.040)), 0.0, 0.016), 1 - fade(abs(v.x - (x2 + 0.042)), 0.0, 0.016)), 0)
    upper = [(0.0, x1 - 0.066), (0.040, x1 - 0.052), (0.062, x1 - 0.022), (0.0690, x1 + 0.015), (0.0680, x2 - 0.100), (0.0650, x2 - 0.044), (0.0600, x2 - 0.034), (0.030, x2 - 0.030)]
    o.wear(turned(spun(upper, 18)), sleeve, "LeftUpperArm", veil=lambda v: fade(v.x, x1 + 0.01, x1 + 0.08))
    o.wear(ball(0.0520, (x2, 0, z), 14, 9), lambda v, n: bare_wood(v, 0), "LeftLowerArm")
    lower = [(0.030, x2 + 0.030), (0.0600, x2 + 0.034), (0.0640, x2 + 0.046), (0.0620, x3 - 0.090), (0.0600, x3 - 0.020), (0.030, x3 - 0.018)]
    o.wear(turned(spun(lower, 18)), sleeve, "LeftLowerArm")
    cuff = [(0.050, x3 - 0.082), (0.0690, x3 - 0.080), (0.0760, x3 - 0.064), (0.0800, x3 - 0.012), (0.0780, x3 - 0.004), (0.0600, x3 - 0.008), (0.030, x3 - 0.014)]
    o.wear(turned(spun(cuff, 22)), lambda v, n: mix(lacquer(BLUE, v, 0), GOLD, 0.95 * max(1 - fade(abs(v.x - x3 + 0.016), 0.0050, 0.0072), 1 - fade(abs(v.x - x3 + 0.071), 0.0030, 0.0050))), "LeftLowerArm")
    for k in range(2):
        o.add(ball((0.009, 0.007, 0.009), (x3 - 0.055 + 0.024 * k, -0.079, z), 8, 5), "gold", "metal", "LeftLowerArm")
    # Beyaz eldiven: bitişik dört parmak, ayrı başparmak
    front, up = Vector((0, 1, 0)), Vector((0, 0, 1))

    def glove(v, n):
        c = lacquer(WHITE, v, 0)
        groove = min(abs(v.y - y) for y in (-0.030, 0.000, 0.029))
        return mix(c, "#a59c98", 0.8 * (1 - fade(groove, 0.0012, 0.0036)) * fade(v.x, x3 + 0.098, x3 + 0.108))
    palm = [oval(Vector((x3 + dx, dy, z + dz)), front, up, wide, high, 16, 0.75) for dx, wide, high, dy, dz in
            ((-0.030, 0.040, 0.034, 0, 0), (0.010, 0.040, 0.034, 0, 0), (0.050, 0.055, 0.034, 0, 0), (0.095, 0.0605, 0.031, 0, -0.001), (0.140, 0.0570, 0.027, 0.001, -0.004), (0.175, 0.0490, 0.022, 0.001, -0.010), (0.195, 0.0330, 0.013, 0.001, -0.015))]
    o.wear(loft(palm), glove, "LeftHand", zoom=1.2)
    thumb = smooth_path([Vector((x3 + 0.030, -0.034, z)), Vector((x3 + 0.062, -0.064, z + 0.001)), Vector((x3 + 0.095, -0.080, z + 0.001)), Vector((x3 + 0.122, -0.084, z - 0.001))], 7)
    o.wear(tube(thumb, [0.021, 0.022, 0.021, 0.0205, 0.020, 0.015, 0.005], 10), lambda v, n: lacquer(WHITE, v, 0), "LeftHand")
    # Saçaklı apolet
    top = Vector((x1 + 0.012, 0, z + 0.050))
    dome = lathe([(0.112, -0.004), (0.114, 0.008), (0.096, 0.026), (0.060, 0.036), (0.0, 0.040)], 20, (0, 0, 0), squash=(0.92, 1.0))
    o.add(seated(bare(dome), top, (0, 0.10, 0)), "gold", "metal", "LeftShoulder")
    o.add(seated(ring(0.108, 0.0085, (0, 0, 0.000), 20, tube_sides=6, squash=(0.92, 1.0)), top, (0, 0.10, 0)), "gold", "metal", "LeftShoulder")
    for i in range(13):
        a = -1.9 + 3.8 * i / 12
        at = top + Vector((cos(a) * 0.100, sin(a) * 0.108, -0.004 - 0.010 * cos(a)))
        fall = Vector((cos(a) * 0.012, sin(a) * 0.012, -0.046))
        o.wear(tube([at, at + fall * 0.5, at + fall], [0.0095, 0.0105, 0.0070], 5), lambda v, n: rgb(GOLD) * (0.80 + 0.22 * sin(v.z * TAU / 0.009)), "LeftShoulder", veil=0.5)


BOOT = [(0.102, 0.052, 0.018, 0.120), (0.082, 0.068, 0.016, 0.138), (0.040, 0.076, 0.016, 0.146), (0.000, 0.079, 0.016, 0.142), (-0.045, 0.081, 0.016, 0.118), (-0.090, 0.081, 0.016, 0.100),
        (-0.135, 0.078, 0.016, 0.091), (-0.168, 0.066, 0.017, 0.080), (-0.186, 0.044, 0.020, 0.066), (-0.193, 0.018, 0.028, 0.052)]


def _legs(o):
    x, k = D["leg_x"], D["knee"]
    at = lambda shape: ([v + Vector((x, 0, 0)) for v in shape[0]], shape[1])

    def cloth(v, n):  # yanından sarı çizgi iner
        a = atan2(v.y, v.x - x)
        return mix(chipped(BLUE, v, 1 - fade(abs(v.z - (k + 0.050)), 0.0, 0.016)), GOLD, 0.95 * (1 - fade(abs(a), 0.13, 0.17)))
    o.wear(at(spun([(0.030, k + 0.038), (0.0740, k + 0.042), (0.0800, k + 0.056), (0.0830, 0.620), (0.0870, 0.740), (0.0880, 0.830), (0.060, 0.850)], 18)), cloth, "LeftUpperLeg", veil=lambda v: 1 - 0.6 * fade(v.z, 0.66, 0.78))
    o.wear(ball(0.0620, (x, 0, k), 14, 9), lambda v, n: bare_wood(v), "LeftLowerLeg")

    def leather(v, n):
        c = mix("#2b2730", "#48424f", 0.35 + 0.35 * wave(v.x * 46, v.y * 46, v.z * 20))
        return mix(c, "#8d8794", 0.20 * fade(sin(v.z * 110 + 1.2 * sin(atan2(v.y, v.x - x))), 0.55, 1.0) * fade(v.z, 0.105, 0.125) * (1 - fade(v.z, 0.19, 0.23)))
    shaft = [(0.0620, 0.100), (0.0700, 0.130), (0.0745, 0.180), (0.0800, 0.260), (0.0850, 0.330), (0.0890, 0.372), (0.0880, 0.392), (0.0700, 0.394), (0.030, 0.386)]
    o.wear(at(spun(shaft, 18)), leather, "LeftLowerLeg")
    o.wear(at(spun([(0.080, 0.366), (0.0925, 0.367), (0.0950, 0.380), (0.0930, 0.395), (0.080, 0.397)], 20)), lambda v, n: rgb(GOLD) * (0.85 + 0.16 * sin((atan2(v.y, v.x - x) * 0.09 + v.z) * TAU / 0.018)), "LeftLowerLeg")
    drop = Vector((x, -0.098, 0.368))
    o.wear(ball(0.0105, drop, 8, 6), GOLD, "LeftLowerLeg")
    o.wear(lathe([(0.006, 0.0), (0.0135, -0.012), (0.0165, -0.046), (0.0, -0.046)][::-1], 10, drop), lambda v, n: rgb(GOLD) * (0.78 + 0.26 * sin(atan2(v.y - drop.y, v.x - drop.x) * 10)), "LeftLowerLeg")
    across, up = Vector((1, 0, 0)), Vector((0, 0, 1))
    rows = [oval(Vector((x, y, (p + q) / 2)), across, up, w, (q - p) / 2, 18, 0.74) for y, w, p, q in BOOT]
    o.wear(loft(rows), lambda v, n: mix(leather(v, n), "#9a94a2", 0.5 * (1 - fade(hypot(v.x - x + 0.020, v.y + 0.140), 0.006, 0.022)) * fade(n.z, 0.3, 0.8)), "LeftFoot", zoom=1.1)
    sole = []
    for grow, z in ((0.000, 0.0), (0.0050, 0.005), (0.0050, 0.020), (-0.004, 0.026)):
        ys = [-0.045 - 0.5 * cos(pi * i / 10) * (0.298 + 2 * grow) for i in range(11)]
        wide = [_width(-0.045 + (y + 0.045) * 0.97) + grow for y in ys]
        sole.append([Vector((x + w, y, z)) for y, w in zip(ys, wide)] + [Vector((x - w, y, z)) for y, w in list(zip(ys, wide))[::-1]])
    o.wear(loft(sole), lambda v, n: bare_wood(v, 1, "#8a5a3a"), "LeftFoot", smooth=60)


def _width(y):
    rows = [(a, b) for a, b, *_ in BOOT[::-1]]
    for (a, p), (b, q) in zip(rows, rows[1:]):
        if a <= y <= b:
            return p + (q - p) * (y - a) / (b - a)
    return rows[0][1] if y < rows[0][0] else rows[-1][1]


def _key(o):
    """Kelebek kurma anahtarı ve sırttaki yuvası."""
    o.add(cylinder(0.060, 0.026, (0, 0.200, 1.16), 18, (HALF, 0, 0)), "bronze", "metal", "Chest")
    o.add(ring(0.052, 0.0085, (0, 0.214, 1.16), 18, (HALF, 0, 0), 6), "gold", "metal", "Chest")
    o.add(cylinder(0.019, 0.215, (0, 0.415, 1.16), 12, (HALF, 0, 0)), "gold", "metal", "Key")
    for y in (0.250, 0.352):
        o.add(ring(0.022, 0.0085, (0, y, 1.16), 14, (HALF, 0, 0), 6), "gold", "metal", "Key")
    for s in (1, -1):
        wing = smooth_path([Vector((s * a, 0.420, 1.16 + b)) for a, b in ((0.014, 0.012), (0.070, 0.060), (0.140, 0.062), (0.176, 0.0), (0.140, -0.062), (0.070, -0.060), (0.014, -0.012))], 15)
        o.add(tube(wing, 0.0165, 8), "gold", "metal", "Key")
    o.add(ball((0.034, 0.026, 0.034), (0, 0.415, 1.16), 14, 8), "gold", "metal", "Key")


def toy_soldier():
    """Kürklü şapkasıyla 2,24 m; gövdesi 1,85 m'lik hırsızla aynı iskelettedir."""
    rig = skeleton("Skeleton", human_bones(D) | {"Key": ((0, 0.17, 1.16), (0, 0.42, 1.16), "Chest")})
    p = Part("Body")
    o = Outfit("toy_soldier", rough=0.55)
    torso = spread(2, [(D["hips"], "Hips"), (D["spine"], "Spine"), (D["chest"], "Chest"), (D["neck"] - 0.03, "Neck")])
    _torso(o, torso)
    _head(o)
    _hat(o)
    o.both = True
    _arms(o)
    _legs(o)
    o.both = False
    _key(o)
    o.onto(p)
    p.build(armature=rig)
