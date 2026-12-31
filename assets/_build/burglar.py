"""Hırsız: oyuncunun kendisi. Kemikleri ve elleri characters.py'den gelir, kumaşı ve yüzü folk.py ile boyanır.

Ölçüler animation/ ile ortaktır: gözlerin ve ağzın yeri göz kapağıyla konuşan ağzın altına, kalınlıklar da kolun
gövdeye girmediği duruşlara göredir (uyluk 0,083, baldır 0,072, üst kol 0,066, önkol 0,058, göğüs 0,205 x 0,16 m).
"""
from math import atan2, cos, hypot, pi, sin

from characters import finger_bones, gloved_hand, human_bones, oval, spread
from folk import Outfit, Skull, bare, dim, fade, knit, mix, patch, rgb, rib, ribbon, sheet, smooth_path, spun, star, stitches, wave
from shapes import Part, Vector, ball, box, chain, loft, ring, skeleton, tube

TAU = 2 * pi
D = dict(hips=0.80, spine=0.93, chest=1.10, neck=1.37, head=1.45, top=1.85, arm_z=1.27,
         arm_x=(0.05, 0.19, 0.46, 0.71, 0.90), leg_x=0.10, knee=0.44, ankle=0.10)
FLAT = (1, 0.78)
JAW = lambda k: (1 - 0.17 * fade(-k, 0.25, 1.0) + 0.025 * fade(-k, 0.0, 0.3) - 0.03 * fade(k, 0.4, 1), 1 - 0.10 * fade(-k, 0.35, 1.0))
HEAD = Skull((0, 0, 1.646), (0.184, 0.168, 0.196), 3.1, JAW)
EYE = 1.70


# --- Kumaşlar ---

def wool(v, u, along):
    """Oyuncunun rengiyle çarpılan ya da krem ilmekler."""
    return 0.80 + 0.20 * knit(u, along)


def denim(v, n):
    """Koyu pantolon: ince çapraz dokuma, dizlerde açılmış, yan dikişi."""
    s = 1 if v.x > 0 else -1
    x = abs(v.x) - D["leg_x"]
    a = atan2(v.y, x)
    color = rgb("#4a4856") * (0.97 + 0.05 * sin((v.z + v.x * 0.6 + v.y * 0.6) * TAU / 0.009))
    if v.z < 0.72:
        worn = (1 - fade(abs(v.z - 0.45), 0.02, 0.09)) * fade(-v.y, 0.02, 0.07)
        color = mix(color, "#6d6b7c", 0.35 * worn)
        color = mix(color, "#2f2d38", 0.75 * (1 - fade(abs(a) * 0.075, 0.0015, 0.0045)))
        for side in (0.007, -0.007):
            color = mix(color, "#8f8ca0", 0.55 * stitches(v.z, a * 0.075 - side))
    else:  # ceplerin ağzı ve ortadaki dikiş
        t = atan2(v.x, -v.y)
        pocket = v.z - (0.868 - 0.10 * fade(abs(t), 0.62, 1.25))
        if 0.55 < abs(t) < 1.45:
            color = mix(color, "#2f2d38", 0.8 * (1 - fade(abs(pocket), 0.0015, 0.004)))
            color = mix(color, "#8f8ca0", 0.55 * stitches(t * 0.18, pocket + 0.009))
        if abs(t) > 1.75:  # arka cepler
            px, pz = abs(abs(t) - 2.45) * 0.17, v.z - 0.812
            box_ = max(px - 0.042, abs(pz) - 0.036 + max(0, -pz) * 0.0)
            color = mix(color, "#2f2d38", 0.7 * (1 - fade(abs(box_), 0.001, 0.0035)))
            color = mix(color, "#8f8ca0", 0.5 * stitches(px + pz, box_ + 0.007))
        color = mix(color, "#2f2d38", 0.8 * (1 - fade(abs(v.x), 0.001, 0.004)))
    return color


def skin(v, n):
    """Ten: yanaklar pembe, çenenin altı ve kulağın arkası biraz koyu, burnun iki yanında çiller."""
    color = rgb("skin") * 0.96
    front = fade(-v.y, 0.03, 0.10)
    for s in (1, -1):
        blush = 1 - fade(hypot(v.x - s * 0.112, (v.z - 1.600) * 1.15), 0.012, 0.050)
        color = mix(color, "#e8806f", 0.42 * blush * front)
        for x, z in ((0.090, 1.622), (0.106, 1.628), (0.121, 1.618), (0.098, 1.609), (0.114, 1.606)):
            color = mix(color, "#a9683f", 0.55 * front * (1 - fade(hypot(v.x - s * x, v.z - z), 0.0016, 0.0034)))
    color = mix(color, "#c98a63", 0.40 * (1 - fade(v.z, 1.455, 1.50)))
    smile = abs(hypot(v.x - 0.058, v.z - 1.545) - 0.020)  # gülüşün ucundaki gamze
    color = mix(color, "#a9683f", 0.55 * front * (1 - fade(smile, 0.0008, 0.0030)) * fade(v.x, 0.068, 0.073))
    # Kısacık sakalının gölgesi: çenede ve ağzın çevresinde
    beard = (1 - fade(v.z, 1.530, 1.580)) * fade(-v.y, -0.02, 0.06) * fade(v.z, 1.445, 1.47)
    mouth = 1 - fade(hypot((v.x - 0.01) * 0.75, v.z - 1.522), 0.020, 0.044)
    dots = 0.5 + 0.5 * wave(v.x * 520, v.y * 520, v.z * 520)
    return mix(color, "#a97c66", 0.34 * beard * (1 - mouth) * (0.45 + 0.55 * dots))


def hair(v, n):
    a = atan2(v.y, v.x)
    lock = 0.5 + 0.5 * sin(a * 23 + 9 * (v.z - 1.7) + 1.5 * sin(a * 5))
    return mix(mix("#4c2a25", "#84503c", lock), "#a86a4c", 0.5 * fade(lock, 0.75, 1.0) * fade(n.z, -0.2, 0.7))


def _mask(low, high):
    def paint(v, n):
        a = atan2(v.y, v.x)
        color = rgb("#33313d") * (0.97 + 0.06 * sin((v.z * 1.0 + a * 0.18) * TAU / 0.008))
        edge = min(v.z - low(a), high(a) - v.z)
        back = fade(sin(a), 0.55, 1.0)  # düğüme doğru toplanan kıvrımlar
        color = mix(color, "#1d1c25", 0.7 * back * fade(sin((v.z - 1.70) * TAU / 0.021), 0.1, 0.9))
        return mix(color, "#7b7790", 0.65 * stitches(a * 0.185, edge - 0.008, 0.013))
    return paint


# --- Baş ---

def _head(o):
    o.wear(HEAD.skin(28, 13), skin, "Head", zoom=1.4, veil=0.65)
    low = lambda a: 1.6425 + 0.010 * fade(sin(a), -0.2, 0.9) + 0.010 * (1 - fade(abs(a + pi / 2), 0.02, 0.22))
    high = lambda a: 1.7575 - 0.016 * fade(sin(a), -0.2, 0.9)
    o.wear(HEAD.band(low, high, 0.0125, 36, 2, inside=-0.002), _mask(low, high), "Head", zoom=1.6)
    # Maskenin düğümü ve iki ucu
    knot = HEAD.level(pi / 2, 1.698, 0.015)
    cloth = lambda v, n: rgb("#33313d") * (0.93 + 0.10 * sin((v.x * 0.8 + v.z) * TAU / 0.012))
    o.wear(ball((0.023, 0.017, 0.021), knot, 12, 8), cloth, "Head")
    for s, long, out in ((1, 0.135, 0.030), (-1, 0.105, 0.040)):
        way = smooth_path([knot + Vector((s * 0.008, 0, 0)), knot + Vector((s * 0.030, 0.010, -0.024)), knot + Vector((s * (0.030 + out * 0.6), 0.007, -long * 0.62)),
                           knot + Vector((s * (0.024 + out * 1.4), 0.016, -long))], 7)
        o.wear(ribbon(way, (0.006, 0.013, 0.018, 0.021, 0.022, 0.022, 0.024), 0.0035, (0, 1, 0.15)), cloth, "Head")
    # Saç: maskenin altından ensesine iner, önde kaküle ayrılır
    def line(a):
        front = fade(-sin(a), 0.30, 0.75)
        nape = 1.540 + 0.012 * sin(a * 9) - 0.012 * fade(sin(a), 0.6, 1.0)
        side = 1.655 + 0.004 * sin(a * 11)
        behind = fade(sin(a), 0.05, 0.40)
        base = side * (1 - behind) + nape * behind
        fringe = 1.772 + 0.010 * abs(sin(a * 5 + 0.6)) + 0.010 * fade(cos(a), -0.2, 0.9)
        return base * (1 - front) + fringe * front

    def thick(a, t):
        z = line(a) + (1.842 - line(a)) * t
        under = fade(z, 1.625, 1.650) * (1 - fade(z, 1.755, 1.775))  # maske saçın üstünden geçer
        return 0.0120 + 0.0020 * sin(a * 16) * (1 - t) - 0.0070 * under
    o.wear(HEAD.cap(line, thick, 40, 9), hair, "Head", zoom=1.2)
    # Kulak: kıvrımlı kenar, içi koyu
    for s in (1, -1):
        at = Vector((s * 0.190, 0.012, 1.668))

        def ear(v, n, at=at, s=s):
            y, z = (v.y - at.y) / 0.040, (v.z - at.z) / 0.055
            deep = (1 - fade(hypot(y + 0.10, z * 0.9 - 0.12), 0.42, 0.72)) * fade(n.x * s, 0.2, 0.6)
            return mix(mix(rgb("skin") * 0.95, "#e8806f", 0.30), "#a4593f", 0.62 * deep)
        o.wear(ball((0.026, 0.040, 0.054), at, 12, 8, (0, s * 0.12, s * 0.28)), ear, "Head", zoom=1.8)
        rim = [at + Vector((s * (0.016 + 0.004 * sin(q)), 0.004 + 0.036 * -cos(q) * -1, 0.048 * sin(q))) for q in (-0.9 + 0.62 * k for k in range(7))]
        o.wear(tube(rim, [0.0045, 0.0075, 0.0085, 0.0088, 0.0085, 0.0080, 0.0045], 7), lambda v, n: rgb("skin") * 0.97, "Head", zoom=1.4)
    _face(o)


def _face(o):
    for s in (1, -1):
        eye = Vector((s * 0.075, -0.168, EYE))

        def white(v, n, eye=eye):
            color = mix("#fbf8f0", "#c3bfcb", 0.65 * fade(v.z - eye.z, 0.020, 0.062))
            return mix(color, "#e8c4b8", 0.30 * (1 - fade(v.z - eye.z, -0.062, -0.040)))
        o.wear(ball((0.055, 0.030, 0.065), eye, 18, 9), white, "Head", zoom=1.8, plain=True)
        seen = Vector((s * 0.066, -0.194, EYE - 0.005))
        o.wear(ball((0.022, 0.014, 0.030), seen, 14, 6), lambda v, n, seen=seen: mix("#6a4a3c", "#1d1b22", fade(1 - hypot((v.x - seen.x) / 0.022, (v.z - seen.z) / 0.030), 0.06, 0.20)),
               "Head", zoom=2.0, plain=True)
        for dx, dz, r in ((0.0075, 0.0125, 0.0062), (-0.0065, -0.0120, 0.0034)):
            o.wear(ball((r, r * 0.5, r * 1.15), (seen.x + dx, -0.2045, seen.z + dz), 9, 5), "#ffffff", "Head", plain=True)
        # Kaş: maskenin üst kenarında, uca doğru incelen
        brow = [(s * 0.030, 1.770), (s * 0.058, 1.7795), (s * 0.090, 1.780), (s * 0.122, 1.769)]
        way = [Vector((x, HEAD.front(x, z, 0.010), z)) for x, z in brow]
        o.wear(tube(smooth_path(way, 7), [0.0060, 0.0095, 0.0105, 0.0100, 0.0085, 0.0062, 0.0025], 8, 0.8), hair, "Head", zoom=1.3)
    # Burun: ucu pembeleşmiş, iki kanadı belli
    def nose(v, n):
        color = mix("skin_dark", "#dd7a62", 0.55 * fade(-v.y, 0.205, 0.245))
        shine = 1 - fade(hypot(v.x + 0.014, v.z - 1.636), 0.004, 0.012)
        return mix(mix(color, "#a3623f", 0.45 * fade(1.612 - v.z, 0.0, 0.035)), "#ffd9bd", 0.55 * shine * fade(-v.y, 0.21, 0.235))
    o.wear(ball((0.050, 0.055, 0.045), (0, -0.203, 1.615), 16, 9), nose, "Head", zoom=1.7)
    # Ağız: bir ucu yukarıda, sinsi bir gülüş; ucunda gamze
    curve = smooth_path([Vector((x, HEAD.front(x, z, 0.0), z)) for x, z in ((-0.050, 1.5165), (-0.022, 1.5105), (0.012, 1.5130), (0.044, 1.5235), (0.068, 1.5400))], 10)
    o.wear(tube(curve, [0.0020, 0.0055, 0.0085, 0.0098, 0.0100, 0.0095, 0.0085, 0.0070, 0.0052, 0.0020], 8), lambda v, n: mix("#8b2733", "#c4505a", 0.8 * fade(-n.z, 0.15, 0.8)), "Head", zoom=1.6)
    line = [q + Vector((0, -0.0078, 0.0012)) for q in curve[1:-1]]
    o.wear(tube(line, [0.0008, 0.0020, 0.0026, 0.0026, 0.0026, 0.0022, 0.0018, 0.0008], 5), "#4c1420", "Head")


# --- Gövde ---

def _torso(o, torso):
    def pelvis(a, r, z):
        return r * (1 + 0.012 * cos(2 * a))
    o.wear(spun([(0.0, 0.693), (0.075, 0.700), (0.135, 0.722), (0.176, 0.760), (0.190, 0.800), (0.194, 0.850), (0.193, 0.905)], 26, 9, FLAT, pelvis), denim, torso, zoom=0.9)
    # Kemer: iki kenarı dikişli, delikleri ve ucu görünür
    def belt(v, n):
        t = atan2(v.x, -v.y)
        z = v.z - 0.9075
        color = mix("leather", "#6b4029", 0.5 * fade(abs(z), 0.012, 0.0225)) * (0.97 + 0.05 * wave(v.x * 160, v.y * 160, v.z * 90))
        color = mix(color, "#e0b98a", 0.75 * stitches(t * 0.20, abs(z) - 0.0155, 0.012))
        for k in range(3):
            color = mix(color, "#3a2118", 0.9 * (1 - fade(hypot((t - 0.34 - 0.09 * k) * 0.17, z), 0.0025, 0.0042)))
        return color
    o.wear(spun([(0.196, 0.8830), (0.2035, 0.8850), (0.2055, 0.8900), (0.2055, 0.9250), (0.2035, 0.9300), (0.196, 0.9320)], 32, None, FLAT), belt, torso, smooth=70)
    for t in (0.78, -0.78, 2.35, -2.35):
        place = lambda u, w, t=t: Vector((sin(t + (u - 0.5) * 0.075) * (0.2085 - 0.012 * fade(abs(w - 0.5), 0.40, 0.5)), -cos(t + (u - 0.5) * 0.075) * 0.78 * (0.2090 - 0.012 * fade(abs(w - 0.5), 0.40, 0.5)), 0.877 + 0.061 * w))
        o.wear(sheet(place, 2, 6), lambda v, n: rgb("#4a4856") * (0.95 + 0.10 * sin(v.z * TAU / 0.006)), torso)
    # Toka: çerçeve, dili ve kemerin ucu
    o.add(_frame((0, -0.1685, 0.9075), 0.036, 0.0275, 0.0058), "gold", "metal", torso)
    o.add(tube([(-0.034, -0.172, 0.9075), (-0.004, -0.1765, 0.9085), (0.031, -0.1735, 0.9075)], [0.0036, 0.0036, 0.0028], 7), "gold", "metal", torso)
    # Kazak: kemerin üstünde hafifçe torbalanır; her çizgi kendi parçasıdır, tint olanlar oyuncunun rengiyle boyanır
    edge = [(0.1985, 0.920), (0.2085, 0.940), (0.2125, 0.968), (0.2085, 1.000), (0.2070, 1.040), (0.2090, 1.080), (0.2125, 1.120), (0.2150, 1.160),
            (0.2155, 1.200), (0.2145, 1.240), (0.2090, 1.274), (0.1950, 1.306), (0.1620, 1.336), (0.0950, 1.366)]
    full = [(q.x, q.y) for q in smooth_path([Vector((r, z, 0)) for r, z in edge], 22)]
    cuts = [0, 3, 6, 9, 12, 15, 18, 21]  # çizgilerin bittiği halkalar
    fold = lambda a, r, z: r * (1 + 0.010 * sin(a * 7 + 1.0) * (1 - fade(z, 0.95, 1.02)))
    for k, (a, b) in enumerate(zip(cuts, cuts[1:])):
        tint = k % 2 == 0
        base = "#ffffff" if tint else "cream"

        def paint(v, n, base=base, tint=tint):
            t = atan2(v.x, -v.y / 0.78)
            u = t * 0.205
            if v.z < 0.953:
                c = rgb(base) * (0.74 + 0.22 * rib(u, 0.0143))
            else:
                c = rgb(base) * wool(v, u, v.z)
            return c * (0.94 if tint else 1.0)
        rows = full[a:b + 1]
        shape = spun(rows, 26, None, FLAT, fold)
        o.wear(shape, paint, torso, kind="player_color" if tint else None, zoom=1.25, veil=lambda v: 1 - 0.7 * fade(v.z, 1.10, 1.20) * fade(abs(v.x), 0.12, 0.18))
    # Boğazlı yaka: kıvrılmış lastik örgü
    lobes = lambda a, r, z: r * (1 + 0.016 * cos(a * 20))
    roll = [(0.080, 1.350), (0.1000, 1.3440), (0.1135, 1.3535), (0.1160, 1.3720), (0.1120, 1.3910), (0.0990, 1.4000), (0.0840, 1.3930), (0.0770, 1.3780)]
    o.wear(spun(roll, 40, 7, (1, 0.96), lobes), lambda v, n: rgb("#ffffff") * (0.70 + 0.25 * rib(atan2(v.y, v.x), TAU / 20)), "Neck", kind="player_color")
    o.wear(spun([(0.074, 1.34), (0.074, 1.42), (0.078, 1.50)], 20), lambda v, n: rgb("skin") * 0.90, "Neck")
    _pouch(o, torso)


def _frame(at, wide, high, r):
    """Yuvarlak köşeli toka çerçevesi."""
    pts = []
    for i in range(20):
        a = TAU * i / 20
        x, z = (abs(q) ** 0.55 * (1 if q > 0 else -1) for q in (cos(a), sin(a)))
        pts.append(Vector(at) + Vector((x * wide, 0.004 * x * x, z * high)))
    return tube(pts, r, 7, closed=True)


def _pouch(o, torso):
    """Belin arkasında alet çantası ve maymuncuk halkası."""
    at = Vector((0.045, 0.176, 0.880))

    def leather(v, n):
        x, z = v.x - at.x, v.z - at.z
        color = mix("#7a4a30", "#93603f", fade(z, -0.045, 0.045)) * (0.95 + 0.08 * wave(v.x * 190, v.y * 190, v.z * 190))
        flap = 0.012 - 0.022 * (1 - (x / 0.052) ** 2) if abs(x) < 0.052 else 0.012
        if n.y > 0.3:
            color = mix(color, "#3f2418", 0.85 * (1 - fade(abs(z - flap), 0.0010, 0.0034)))
            color = mix(color, "#e0b98a", 0.75 * stitches(x, z - flap - 0.0070, 0.010))
        return color
    o.wear(box((0.100, 0.044, 0.088), at, 0.013), leather, torso, smooth=80)
    o.add(ball((0.0080, 0.0055, 0.0080), at + Vector((0, 0.0235, -0.012)), 10, 6), "gold", "metal", torso)
    hang = Vector((-0.062, 0.176, 0.868))
    o.add(ring(0.021, 0.0028, hang, 16, (pi / 2, 0.0, 0.15), 6), "steel", "metal", torso)
    for tilt, long in ((0.30, 0.062), (-0.12, 0.054), (-0.50, 0.058)):
        root = hang + Vector((sin(tilt) * 0.019, 0.004 + 0.003 * tilt, -cos(tilt) * 0.019))
        tip = root + Vector((sin(tilt) * long, 0.001, -cos(tilt) * long))
        side = Vector((cos(tilt), 0, sin(tilt)))
        o.add(tube([root, tip, tip + side * 0.009], [0.0026, 0.0024, 0.0020], 6), "steel", "metal", torso)


# --- Kollar ve bacaklar ---

def _arms(o):
    """Sol kol; sağdaki eşini Outfit çıkarır. Omuz ucu yarım küredir: kol inince de yuvarlak kalır."""
    z = D["arm_z"]
    x1, x2, x3 = D["arm_x"][1:4]
    ball_ = [(x1 - 0.0680 * cos(q), 0.0680 * sin(q)) for q in (0.12, 0.45, 0.85, 1.25)]
    radii = [*ball_, (x1 + 0.03, 0.0685), (x1 + 0.09, 0.0665), (x2 - 0.070, 0.0640), (x2 - 0.035, 0.0640), (x2, 0.0645), (x2 + 0.035, 0.0630), (x2 + 0.070, 0.0612),
             (x3 - 0.105, 0.0600), (x3 - 0.060, 0.0630), (x3 - 0.032, 0.0625), (x3 - 0.012, 0.0560)]
    weight = chain(0, [(0, "LeftUpperArm"), (x2, "LeftLowerArm"), (x3, "LeftHand")], 0.05)
    shown = lambda v: fade(v.x, x1 + 0.02, x1 + 0.09)

    def radius(x):
        for p, q in zip(radii, radii[1:]):
            if x <= q[0]:
                return p[1] + (q[1] - p[1]) * max(x - p[0], 0) / (q[0] - p[0])
        return radii[-1][1]
    # Krem iki çizgi ayrı parçadır: ötekiler oyuncunun rengiyle boyanır
    stops = [radii[0][0], x1 + 0.095, x1 + 0.150, x2 + 0.095, x2 + 0.150, radii[-1][0]]
    for k, (a, b) in enumerate(zip(stops, stops[1:])):
        tint = k % 2 == 0
        inner = [x for x, _ in radii if a + 0.008 < x < b - 0.008]

        def paint(v, n, tint=tint):
            return rgb("#ffffff" if tint else "cream") * wool(v, atan2(v.y, v.z - z) * 0.064, v.x) * (0.94 if tint else 1.0)
        rings = [[Vector((x, cos(q) * radius(x), z + sin(q) * radius(x))) for q in (TAU * (i + 0.5) / 16 for i in range(16))] for x in (a, *inner, b)]
        if k == 0:
            rings.insert(0, [Vector((x1 - 0.0685, 0, z))])
        o.wear(bare(loft(rings)), paint, weight, kind="player_color" if tint else None, zoom=1.25, veil=shown)

    def place(px, py, sunk=False):  # dirsek yaması, kolun arkasında
        x, a = x2 + px * 0.047, 0.12 + py * 0.62
        r = radius(x) + (-0.004 if sunk else 0.0045)
        return Vector((x, cos(a) * r, z - sin(a) * r))

    def suede(v, n):
        px, py = (v.x - x2) / 0.047, (atan2(z - v.z, v.y) - 0.12) / 0.62
        return mix(dim("#9a6a45", 0.95 + 0.10 * wave(v.x * 210, v.y * 210, v.z * 210)), "#f0d3a2", 0.8 * stitches(atan2(py, px) * 0.045, (hypot(px, py) - 0.84) * 0.045, 0.012))
    o.wear(patch(place, 14, 3), suede, weight, zoom=1.3, casts=False)
    # Lastik manşet
    cuff = spun([(0.044, x3 - 0.034), (0.0610, x3 - 0.032), (0.0670, x3 - 0.022), (0.0675, x3 + 0.010), (0.0610, x3 + 0.0235), (0.0480, x3 + 0.0240), (0.0300, x3 + 0.0120)],
                32, None, (1, 1), lambda a, r, q: r * (1 + 0.022 * cos(a * 16)))
    o.wear(([Vector((v.z, v.x, z + v.y)) for v in cuff[0]], cuff[1]), lambda v, n: rgb("cream") * (0.74 + 0.28 * rib(atan2(v.z - z, v.y), TAU / 16)), weight, smooth=70, zoom=1.2)
    gloved_hand(_Glove(o), "Left", 1, x3, z)


class _Glove:
    """gloved_hand() parçalarını deri, ten ve tırnak renginde boyar; ötekilere dokunmaz."""

    def __init__(self, outfit):
        self.o = outfit

    def add(self, shape, color, kind="palette", weight=None, flat=False, shade=None):
        if color == "cream":  # tırnak
            return self.o.wear(shape, "#efc6b0", weight, plain=True, veil=0.2)
        if kind != "palette" or color not in ("black", "skin"):
            return self.o.add(shape, color, kind, weight, flat, shade)
        if color == "skin":
            return self.o.wear(shape, lambda v, n: rgb("skin") * 0.96, weight, zoom=1.2)
        return self.o.wear(shape, lambda v, n: rgb("#393743") * (0.96 + 0.09 * wave(v.x * 330, v.y * 330, v.z * 330)), weight, zoom=1.2)


def _legs(o):
    """Sol bacak; sağdaki eşini Outfit çıkarır. Yama yalnız sol dizdedir."""
    k, h, a, x = D["knee"], D["hips"], D["ankle"], D["leg_x"]
    radii = [(h + 0.02, 0.0890), (h - 0.07, 0.0885), (0.63, 0.0820), (0.54, 0.0780), (k + 0.050, 0.0775), (k + 0.020, 0.0790), (k - 0.015, 0.0785), (k - 0.050, 0.0765), (0.33, 0.0745), (0.27, 0.0725),
             (0.235, 0.0750), (0.208, 0.0710), (0.184, 0.0750), (0.160, 0.0720)]
    leg = chain(2, [(0, "LeftFoot"), (a + 0.03, "LeftLowerLeg"), (k, "LeftUpperLeg")], 0.05)

    def fold(q, r, height):  # diz arkasında ve paçada kırışık
        back = fade(sin(q), 0.0, 0.8) * (1 - fade(abs(height - k), 0.03, 0.10))
        return r * (1 - 0.030 * back * (0.5 + 0.5 * sin(height * 150)) + 0.014 * sin(q * 3 + height * 40) * (1 - fade(height, 0.20, 0.36)))
    at = lambda shape, y=0.0: ([v + Vector((x, y, 0)) for v in shape[0]], shape[1])
    o.wear(at(spun([(r, q) for q, r in radii], 18, None, (1, 1), fold)), denim, leg, zoom=0.95, veil=lambda v: 1 - 0.6 * fade(v.z, 0.66, 0.76))
    # Kıvrılmış paça
    cuff = spun([(0.066, 0.186), (0.0800, 0.183), (0.0825, 0.174), (0.0825, 0.150), (0.0790, 0.1425), (0.0660, 0.1430)], 20)
    o.wear(at(cuff), lambda v, n: mix(dim("#6d6b7c", 0.97 + 0.05 * sin((v.z - v.x) * TAU / 0.009)), "#c9c5d6", 0.6 * stitches(atan2(v.y, v.x - x) * 0.08, v.z - 0.1745)), leg, smooth=70, zoom=1.2)
    # Çorap: oyuncunun renginde
    sock = spun([(0.0560, 0.104), (0.0600, 0.128), (0.0640, 0.158)], 16)
    o.wear(at(sock, 0.004), lambda v, n: rgb("#ffffff") * (0.66 + 0.26 * rib(atan2(v.y, v.x - x), TAU / 22)), leg, kind="player_color")
    _shoe(o, "LeftFoot")
    o.both = False

    def place(px, py, sunk=False):
        q, r = -pi / 2 - 0.10 + px * 0.62, 0.0790 + (-0.004 if sunk else 0.0045)
        return Vector((x + cos(q) * r, sin(q) * r, k + 0.028 + py * 0.046 + 0.006 * px))

    def plaid(v, n):
        u, w = (atan2(v.y, v.x - x) + pi / 2 + 0.10) / 0.62, (v.z - k - 0.028) / 0.046
        c = mix("#3f8279", "#7dbda9", 0.5 * (fade(sin(u * 9.5), -0.15, 0.15) + fade(sin(w * 9.5), -0.15, 0.15)))
        return mix(c, "#f3e2bb", 0.85 * stitches((u if abs(w) > abs(u) else w) * 0.048, (max(abs(u), abs(w)) - 0.84) * 0.048, 0.013))
    o.wear(patch(place, 16, 3, 0.45), plaid, leg, zoom=1.5, casts=False)


SHOE = [  # ayakkabının kesitleri: y, yarım en, alt, üst; altı tabanın içindedir
    (0.090, 0.030, 0.014, 0.090), (0.084, 0.047, 0.012, 0.118), (0.062, 0.060, 0.010, 0.134), (0.020, 0.067, 0.010, 0.140), (-0.022, 0.071, 0.010, 0.132),
    (-0.062, 0.0735, 0.010, 0.114), (-0.102, 0.0750, 0.010, 0.098), (-0.142, 0.0745, 0.010, 0.087), (-0.172, 0.0690, 0.010, 0.079), (-0.193, 0.0560, 0.011, 0.069), (-0.205, 0.0360, 0.014, 0.057), (-0.211, 0.0170, 0.020, 0.044)]


def _upper(y):
    """y'deki kesit: yarım en, alt, üst."""
    rows = SHOE[::-1]
    for (a, *p), (b, *q) in zip(rows, rows[1:]):
        if a <= y <= b:
            t = (y - a) / (b - a)
            return [m + (n - m) * t for m, n in zip(p, q)]
    return list(rows[0][1:] if y < rows[0][0] else rows[-1][1:])


def _on_shoe(x, y, grow=0.0):
    wide, low, high = _upper(y)
    middle, tall = (low + high) / 2, (high - low) / 2
    return middle + (tall + grow) * max(1 - abs(x / (wide + grow)) ** 2.78, 0) ** 0.36


def _shoe(o, bone):
    cx = 0.105
    across, up = Vector((1, 0, 0)), Vector((0, 0, 1))
    rows = [oval(Vector((cx, y, (a + b) / 2)), across, up, w, (b - a) / 2, 16, 0.72) for y, w, a, b in SHOE] + [[Vector((cx, -0.2125, 0.031))]]

    def canvas(v, n):
        x, y = v.x - cx, v.y
        color = dim("#b0303c", 0.95 + 0.05 * sin((v.x + v.y) * TAU / 0.006) + 0.04 * sin((v.z - v.y) * TAU / 0.006))
        toe = 1 - fade(y + 0.55 * x * x / 0.075, -0.1535, -0.1505)
        color = mix(color, dim("#f4efe2", 0.98), toe)
        color = mix(color, "#7c1f2b", 0.75 * (1 - fade(abs(y + 0.55 * x * x / 0.075 + 0.147), 0.001, 0.0035)))
        lace = fade(v.z, 0.090, 0.098) * (1 - fade(abs(x), 0.030, 0.034)) * fade(y, -0.128, -0.120) * (1 - fade(y, 0.020, 0.030))
        color = mix(color, "#7c1f2b", 0.65 * lace)  # dil
        color = mix(color, "#f4efe2", 0.75 * stitches(y + v.z, abs(x) - 0.0385, 0.010) * fade(v.z, 0.085, 0.10) * fade(y, -0.125, -0.115))
        heel = fade(y, 0.062, 0.066) * (1 - fade(abs(x), 0.020, 0.023))
        color = mix(color, "#f4efe2", heel)
        if x > 0.03:  # dış yanında yıldızlı yuvarlak
            q, w = y - 0.022, v.z - 0.080
            color = mix(color, "#f4efe2", 1 - fade(hypot(q, w), 0.0215, 0.0235))
            color = mix(color, "#b0303c", star(q, w, 0.0165))
        return color
    o.wear(loft(rows), canvas, bone, zoom=1.7)
    # Kauçuk taban
    def outline(grow, z, count=24):
        """Ayakkabının izi, grow kadar taşmış: iki yanı kesitlerin enini izler."""
        ys = [-0.5 * cos(pi * k / (count // 2)) for k in range(count // 2 + 1)]
        ys = [-0.0575 + q * (0.299 + 2 * grow) for q in ys]
        wide = [_upper(min(max(-0.0575 + (y + 0.0575) * 0.975, -0.203), 0.090))[0] + 0.0015 + grow for y in ys]
        return [Vector((cx + w, y, z)) for y, w in zip(ys, wide)] + [Vector((cx - w, y, z)) for y, w in list(zip(ys, wide))[::-1]]

    def rubber(v, n):
        color = rgb("#f4efe2") * 0.98
        color = mix(color, "#b0303c", (1 - fade(abs(v.z - 0.0205), 0.0024, 0.0036)) * fade(abs(n.z), 0.75, 0.5))
        return mix(color, "#c9c0ae", 0.8 * fade(sin(v.y * TAU / 0.012), 0.2, 0.7) * (1 - fade(v.z, 0.008, 0.011)))
    o.wear(loft([outline(-0.003, 0.0), outline(0.004, 0.005), outline(0.0045, 0.028), outline(0.0015, 0.0335), outline(-0.012, 0.0345)]), rubber, bone, zoom=1.4, smooth=70)
    # Bağcıklar ve fiyonk
    white = lambda v, n: rgb("#f4efe2") * (0.93 + 0.08 * sin((v.x + v.y * 0.6) * TAU / 0.007))
    for k, y in enumerate((-0.108, -0.080, -0.052, -0.025)):
        pts = [Vector((cx + x, y + (0.007 if k % 2 else -0.007) * x / 0.030, _on_shoe(x, y, 0.0015) + 0.0005)) for x in (-0.037, -0.024, -0.009, 0.009, 0.024, 0.037)]
        o.wear(tube(pts, [0.0020, 0.0042, 0.0044, 0.0044, 0.0042, 0.0020], 5, 0.75), white, bone)
    knot = Vector((cx, -0.030, _on_shoe(0, -0.030) + 0.009))
    o.wear(ball((0.0075, 0.0065, 0.0060), knot, 9, 6), white, bone)
    for q in (1, -1):
        loop = [knot, knot + Vector((q * 0.018, -0.010, 0.010)), knot + Vector((q * 0.037, -0.013, 0.001)), knot + Vector((q * 0.034, -0.002, -0.006)), knot + Vector((q * 0.014, 0.002, -0.001))]
        o.wear(tube(smooth_path(loop, 8), 0.0032, 4), white, bone)
        end = [knot, knot + Vector((q * 0.012, -0.018, -0.001)), knot + Vector((q * 0.019, -0.034, -0.0095))]
        o.wear(tube(smooth_path(end, 4), 0.0028, 4), white, bone)


def thief():
    rig = skeleton("Skeleton", human_bones(D) | finger_bones(D["arm_z"]))
    p = Part("Body")
    o = Outfit("thief")
    torso = spread(2, [(D["hips"], "Hips"), (D["spine"], "Spine"), (D["chest"], "Chest"), (D["neck"] - 0.03, "Neck")])
    _head(o)
    _torso(o, torso)
    o.both = True
    _arms(o)
    _legs(o)
    o.onto(p)
    p.build(armature=rig)
