"""Hazinenin üstünde uyuyan tombul ejderha: 3,1 m yüksek, burnundan kuyruğuna 7 m."""
from math import cos, pi, sin

import numpy as np

from creatures import SIDES, along, mirror
from pelt import Pelt, eyes, fade, mix, rgb, scallop, wave
from shapes import Part, Vector, ball, chain, skeleton, tube

TAIL = [(0, 1.10, 1.12), (0, 1.75, 0.92), (0, 2.35, 0.68), (0, 2.90, 0.46), (0, 3.45, 0.31), (0, 3.98, 0.24), (0, 4.50, 0.26)]
TRUNK = [(0, 1.10, 1.12), (0, 0.42, 1.20), (0, -0.30, 1.25), (0, -0.92, 1.42)]
NECK = [(0, -0.92, 1.42), (0, -1.22, 1.72), (0, -1.36, 2.06), (0, -1.40, 2.40), (0, -1.50, 2.70)]
WING = [(0.42, -0.45, 1.85), (1.05, -0.20, 2.62), (1.95, 0.10, 2.70), (2.65, 0.75, 2.25)]
CHAINS = [("Tail6", "Tail5", "Tail4", "Tail3", "Tail2", "Tail1"), ("Hips", "Spine", "Chest"), ("Neck1", "Neck2", "Neck3", "Neck4")]
SPINE = [Vector(p) for p in TAIL[::-1] + TRUNK[1:] + NECK[1:]]
RADII = [0.05, 0.10, 0.155, 0.215, 0.29, 0.40, 0.63, 0.86, 0.84, 0.63, 0.43, 0.34, 0.30, 0.30]

LEAF, MOSS, LIME = rgb("#58b062"), rgb("#2c7650"), rgb("#93d072")
SAND, FLAME, SUN = rgb("#f5e3b4"), rgb("#ec8434"), rgb("#ffd15c")


def _bones():
    bones, before = {}, None
    for names, points in ((CHAINS[1], TRUNK), (CHAINS[2], NECK)):
        for name, a, b in zip(names, points, points[1:]):
            bones[name], before = (a, b, before), name
    bones["Head"] = (NECK[-1], (0, -2.35, 2.70), "Neck4")
    bones["Jaw"] = ((0, -1.72, 2.56), (0, -2.36, 2.47), "Head")
    for i in range(6):
        bones[f"Tail{i + 1}"] = (TAIL[i], TAIL[i + 1], f"Tail{i}" if i else "Hips")
    for side, s in SIDES:
        for i in range(3):
            bones[f"{side}Wing{i + 1}"] = (mirror(WING[i], s), mirror(WING[i + 1], s), f"{side}Wing{i}" if i else "Chest")
        for part, y, up in (("Front", -0.62, "Chest"), ("Back", 0.72, "Hips")):
            n, x = side + part, s * (0.56 if part == "Front" else 0.62)
            bones[n + "UpperLeg"] = ((x, y, 1.05), (x, y + 0.06, 0.56), up)
            bones[n + "LowerLeg"] = ((x, y + 0.06, 0.56), (x, y, 0.15), n + "UpperLeg")
            bones[n + "Paw"] = ((x, y, 0.15), (x, y - 0.34, 0.06), n + "LowerLeg")
    return bones


def _bow(points, count):
    """Noktalardan geçen yumuşak eğri (Catmull-Rom)."""
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(count):
        t = i / (count - 1) * (len(p) - 3)
        k = min(int(t), len(p) - 4)
        t -= k
        a, b, c, d = p[k:k + 4]
        out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) / 2)
    return out


CURVE = np.array(_bow(SPINE, 66))
CURVE_RADII = np.interp(np.linspace(0, len(SPINE) - 1, 66), range(len(SPINE)), RADII)
STARTS = np.concatenate([[0], np.linalg.norm(np.diff(CURVE, axis=0), axis=1).cumsum()])
WAYS = np.gradient(CURVE, axis=0)
WAYS /= np.linalg.norm(WAYS, axis=1)[:, None]


def _on_spine(v):
    """Omurgadaki en yakın yer: kuyruk ucundan uzaklık, oradaki yarıçap, omurgadan dışa yön, kuyruktan başa yön."""
    i = int(((CURVE - v) ** 2).sum(1).argmin())
    way = Vector(WAYS[i])
    off = v - Vector(CURVE[i])
    ahead = off.dot(way)
    return STARTS[i] + ahead, float(CURVE_RADII[i]), off - way * ahead, way


def _hide(v, n):
    """Sırtı koyu, yanları açık yeşil pullar; karnında kat kat krem plakalar."""
    s, r, off, way = _on_spine(v)
    up = Vector((0, way.z, -way.y))  # sırt yönü: gövdede yukarı, boyunda arkaya
    out = off.normalized() if off.length > 1e-6 else n
    top = out.dot(up)
    turn = (1 - top) * 1.6
    color = mix(LEAF, MOSS, fade(top, 0.35, 0.98) * 0.85)
    color = mix(color, LIME, 0.55 * fade(top, 0.10, -0.45))
    spots = wave(v.y * 5.1 + 3, v.z * 5.6, v.x * 5.3)
    color = mix(color, MOSS, 0.55 * fade(spots, 0.42, 0.62) * fade(top, -0.2, 0.3))
    size = 0.10 + 0.10 * min(r, 0.8)
    color = mix(color, "#1f5a41", 0.30 * scallop(9 - s, turn * max(r, 0.15), size) * fade(top, -0.55, -0.2))
    # Karın plakaları: gövdenin altı, boynun önü
    edge = -0.42 - 0.05 * abs(sin(s * pi / 0.19))
    belly = fade(top, edge + 0.05, edge - 0.05) * fade(s, 0.9, 1.6)
    if belly > 0:
        step = (s / 0.19) % 1
        plate = mix(mix(SAND, "#fff4d2", 0.5 * fade(step, 0.3, 0.9)), "#b98f56", 0.85 * max(fade(step, 0.20, 0.04), fade(step, 0.93, 1.0)))
        color = mix(color, plate, belly)
    return color


def _limb(v, n):
    """Bacaklar: gövdeyle aynı pul, dizinden aşağısı koyulaşır, ayak altı krem."""
    spots = wave(v.y * 5.1 + 3, v.z * 5.6, v.x * 5.3)
    color = mix(mix(LEAF, LIME, 0.35 * fade(-n.z, -0.1, 0.8)), MOSS, 0.50 * fade(spots, 0.42, 0.62))
    color = mix(color, MOSS, 0.45 * fade(v.z, 0.50, 0.22))
    around = n.y * 0.24 + abs(n.x) * 0.08
    return mix(color, "#1f5a41", 0.30 * scallop(3 - v.z, around + v.y * 0.6, 0.115) * fade(v.z, 0.16, 0.26))


def _face(v, n):
    x = abs(v.x)
    color = mix(LEAF, MOSS, 0.8 * fade(v.z - 0.10 * (v.y + 1.62), 2.96, 3.14))
    color = mix(color, LIME, 0.65 * fade(v.y, -1.95, -2.30) * fade(v.z, 2.60, 2.70))
    for y, z, r in ((-2.02, 2.865, 0.026), (-2.10, 2.835, 0.020), (-2.06, 2.795, 0.017), (-1.72, 2.72, 0.032), (-1.64, 2.80, 0.026), (-1.60, 2.68, 0.022)):  # çiller
        color = mix(color, MOSS, 0.75 * (1 - fade(((v.y - y) ** 2 + (v.z - z) ** 2) ** 0.5, r * 0.75, r * 1.2)) * fade(x, 0.12, 0.17))
    scales = scallop(v.y + 3 + 0.4 * v.z, v.x if n.z > 0.6 else v.z, 0.105)
    color = mix(color, "#1f5a41", 0.22 * scales * fade(v.y, -1.95, -1.70) * fade(v.z, 2.70, 2.85))
    lip = fade(v.z, 2.625, 2.600) * fade(v.y, -1.70, -1.85)
    return mix(color, SAND, lip)


def _paint(v, n):
    if v.y < -1.44 and v.z > 2.50 or v.z > 2.86:
        k = fade(v.y, -1.36, -1.56)
        return mix(_hide(v, n), _face(v, n), k) if k < 1 else _face(v, n)
    if abs(v.x) > 0.24 and v.z < 1.10 and abs(v.y - 0.05) < 1.35:
        k = fade(v.z, 1.10, 0.55) * max(fade(abs(v.x), 0.24, 0.40), fade(v.z, 0.50, 0.40))
        return mix(_hide(v, n), _limb(v, n), k) if k < 1 else _limb(v, n)
    return _hide(v, n)


# --- Boynuz, diken, kanat ---

def horn(pelt, points, radius, weight, base, tip, rings=0, count=9, squash=1.0, sides=9, swell=0.0):
    """Ucu sivri boynuz. rings: boğum sayısı, swell: ortasının şişkinliği (yassı diken için)."""
    path = _bow(points, count)
    radii = []
    for i in range(count):
        t = i / (count - 1)
        r = radius * ((1 - t) ** 0.75 + swell * sin(pi * t))
        radii.append(max(r * (1.10 if rings and i % 2 and t < 0.8 else 1.0), radius * 0.04))
    first, whole = path[0], sum((b - a).length for a, b in zip(path, path[1:]))

    def paint(v, n):
        t = (v - first).length / whole
        color = mix(base, tip, fade(t, 0.15, 0.95))
        return mix(color, "wood_dark", 0.40 * fade(sin(t * rings * 2 * pi), 0.45, 0.95) * fade(t, 0.95, 0.7)) if rings else color
    pelt.trim(tube(path, radii, sides, squash), weight, paint)


def _panel(pelt, corners, weight, sag, bite, veins, nu=7, nv=5):
    """Kanat zarı: iki parmak arasında gergin bez. corners: kol başı, kol ucu, uç parmağı, dip parmağı; bite: arka kenarın oyuğu."""
    a, b, c, d = (Vector(q) for q in corners)
    normal = (b - a).cross(d - a).normalized()
    if normal.z < 0:
        normal = -normal
    grid = []
    for j in range(nv):
        for i in range(nu):
            u, v = i / (nu - 1), j / (nv - 1)
            q = (a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v
            hold = sin(pi * u)
            q = q + ((a + b) / 2 - (c + d) / 2).normalized() * bite * hold * v ** 1.6 - normal * sag * hold * sin(pi * min(v + 0.12, 1) * 0.85)
            grid.append(q)
    verts = [q + normal * 0.011 for q in grid] + [q - normal * 0.011 for q in grid]
    n, faces = nu * nv, []
    for j in range(nv - 1):
        for i in range(nu - 1):
            k = j * nu + i
            faces += [[k, k + 1, k + nu + 1, k + nu], [n + k, n + k + nu, n + k + nu + 1, n + k + 1]]
    border = [i for i in range(nu)] + [j * nu + nu - 1 for j in range(1, nv)] + [(nv - 1) * nu + i for i in range(nu - 2, -1, -1)] + [j * nu for j in range(nv - 2, 0, -1)]
    faces += [[p, n + p, n + q, q] for p, q in zip(border, border[1:] + border[:1])]
    arm, out = (a + b) / 2, ((c + d) / 2 - (a + b) / 2)

    def paint(v, _n):
        t = (v - arm).dot(out) / out.length_squared
        color = mix(mix("#c4512c", FLAME, fade(t, 0.0, 0.55)), SUN, 0.75 * fade(t, 0.55, 1.05))
        for p, q in veins:
            p, q = Vector(p), Vector(q)
            way = q - p
            k = min(max((v - p).dot(way) / way.length_squared, 0), 1)
            far = (v - p - way * k + (0.018 * sin(k * 17)) * normal.cross(way).normalized()).length
            color = mix(color, "#a63f28", 0.55 * (1 - fade(far, 0.006, 0.020 - 0.010 * k)))
        return mix(color, "#c4512c", 0.10 + 0.10 * wave(v.x * 9, v.y * 9, v.z * 9))
    pelt.trim((verts, faces), weight, paint)


def _wing(pelt, side, s):
    arm = [mirror(v, s) for v in WING]
    weight = along(arm, [f"{side}Wing{i}" for i in (1, 2, 3)])
    root = mirror((0.36, 0.60, 1.60), s)
    first, second = mirror((1.13, 1.05, 1.96), s), mirror((1.98, 1.22, 2.16), s)
    a, b, c, d = (Vector(v) for v in arm)
    skin = lambda v, n: mix(mix(MOSS, LEAF, fade(n.z, 0.0, 0.9)), "#1f5a41", 0.35 * scallop(v.x * s + v.y + 5, v.z + v.y * 0.5, 0.085))
    pelt.trim(tube(_bow(arm, 13), [0.150, 0.125, 0.105, 0.100, 0.112, 0.092, 0.078, 0.074, 0.080, 0.060, 0.046, 0.032, 0.012], 10), weight, skin)
    for at, tip in ((b, first), (c, second)):
        tip = Vector(tip)
        middle = (at + tip) / 2 + Vector((0, 0, 0.045))
        pelt.trim(tube(_bow([at, middle, tip, tip + (tip - middle) * 0.10], 7), [0.062, 0.050, 0.042, 0.036, 0.030, 0.022, 0.006], 8), weight, skin)
    horn(pelt, [b, b + Vector((s * 0.03, -0.06, 0.13)), b + Vector((s * 0.10, -0.16, 0.20))], 0.050, f"{side}Wing2", SAND, "#b98f56", 0, 6)
    mid = lambda p, q, k: Vector(p) * (1 - k) + Vector(q) * k
    _panel(pelt, [a, b, first, root], weight, 0.05, 0.14, [(b, mid(root, first, 0.62)), (mid(a, b, 0.5), mid(root, first, 0.30))])
    _panel(pelt, [b, c, second, first], weight, 0.05, 0.16, [(b, mid(first, second, 0.36)), (c, mid(first, second, 0.68))])
    _panel(pelt, [c, d, mid(second, d, 0.55), second], weight, 0.03, 0.06, [(c, mid(second, d, 0.40))])


def dragon():
    rig = skeleton("Skeleton", {n: (tuple(a), tuple(b), up) for n, (a, b, up) in _bones().items()})
    p, pelt = Part("Body", smooth=70), Pelt("dragon", 0.052, relax=10)
    weigh = along(SPINE, [*CHAINS[0], *CHAINS[1], *CHAINS[2]])
    pelt.add(tube([Vector(q) for q in CURVE[::2]] + [SPINE[-1]], [float(r) for r in CURVE_RADII[::2]] + [RADII[-1]], 22), weigh)
    pelt.add(ball((0.66, 0.70, 0.62), (0, -0.22, 1.02), 18, 11), weigh)
    # Baş: tombul kafa, yuvarlak burun, yanaklar, burun delikleri
    pelt.add(ball((0.39, 0.42, 0.35), (0, -1.62, 2.80), 18, 11), "Head")
    pelt.add(tube([(0, -1.70, 2.755), (0, -1.90, 2.745), (0, -2.12, 2.735), (0, -2.28, 2.730), (0, -2.37, 2.725)], [0.33, 0.300, 0.275, 0.245, 0.170], 18, 0.56), "Head")
    for s in (1, -1):
        pelt.add(ball((0.155, 0.24, 0.135), (s * 0.215, -1.74, 2.690), 14, 9), "Head")
        pelt.add(ball((0.090, 0.105, 0.080), (s * 0.128, -2.300, 2.850), 12, 8), "Head")
        pelt.add(ball((0.130, 0.120, 0.130), (s * 0.175, -1.86, 2.945), 12, 8), "Head")
    for side, s in SIDES:
        for part, y, up in (("Front", -0.62, "Chest"), ("Back", 0.72, "Hips")):
            n, x = side + part, s * (0.56 if part == "Front" else 0.62)
            thigh = 0.30 if part == "Front" else 0.40
            w = chain(2, [(0, n + "Paw"), (0.17, n + "LowerLeg"), (0.56, n + "UpperLeg")], 0.07)
            pelt.add(tube([(x, y, 0.08), (x, y + 0.02, 0.30), (x, y + 0.06, 0.56), (x * 0.95, y + 0.03, 0.85), (x * 0.86, y, 1.12)],
                          [0.185, 0.180, 0.215, thigh, thigh * 0.85], 16), w, n)
            pelt.add(ball((0.215, 0.275, 0.135), (x, y - 0.075, 0.120), 14, 9), n + "Paw", n)
            for k in (-1, 0, 1):
                pelt.add(ball((0.080, 0.120, 0.082), (x + k * 0.130, y - 0.290 - 0.035 * (k == 0), 0.080), 10, 7), n + "Paw", n)
                at = Vector((x + k * 0.130, y - 0.375 - 0.035 * (k == 0), 0.085))
                horn(pelt, [at, at + Vector((0, -0.085, 0.000)), at + Vector((0, -0.150, -0.075))], 0.050, n + "Paw", SAND, "#b98f56", 0, 6, sides=8)
            horn(pelt, [(x, y + 0.20, 0.60), (x, y + 0.30, 0.64), (x, y + 0.40, 0.72)], 0.055, n + "LowerLeg", FLAME, SUN, 0, 5, 0.6, 8)
        _wing(pelt, side, s)
    # Sırt dikenleri: enseden kuyruğa küçülen, geriye kıvrık yassı yelkenler
    count = 19
    for i in range(count):
        t = 0.55 + (len(SPINE) - 1.75) * i / (count - 1)
        k = min(int(t), len(SPINE) - 2)
        a, b = SPINE[k], SPINE[k + 1]
        way = (b - a).normalized()
        up = Vector((0, -way.z, way.y))
        if up.z < 0 and way.z < 0.9 or up.y < 0 and way.z >= 0.9:
            up = -up
        r = RADII[k] + (RADII[k + 1] - RADII[k]) * (t - k)
        size = 0.13 + 0.24 * min(r, 0.7)
        at = a + (b - a) * (t - k) + up * r * 0.90
        w = weigh(at)
        # tube() kesiti yola dik açar: yassı yüzü yana bakması için yarısı yana, yarısı omurga boyunca ezilir
        path = _bow([at, at + up * size * 0.75 - way * size * 0.10, at + up * size * 1.40 - way * size * 0.62], 6)
        verts, faces = tube(path, [size * q for q in (0.50, 0.47, 0.37, 0.25, 0.13, 0.015)], 8)
        middle = 0.0
        verts = [Vector((middle + v.x * 0.30, v.y, v.z)) for v in verts]
        first, whole = Vector(at), size * 1.5
        pelt.trim((verts, faces), lambda v, w=w: w,
                  lambda v, n, first=first, whole=whole: mix(mix("#d2632b", FLAME, fade((v - first).length / whole, 0.0, 0.4)), SUN, fade((v - first).length / whole, 0.45, 0.95)))
    # Kuyruğun ucundaki yaprak
    leaf = tube([(0, 4.38, 0.262), (0, 4.50, 0.268), (0, 4.64, 0.275), (0, 4.78, 0.280), (0, 4.90, 0.285)], [0.050, 0.165, 0.205, 0.120, 0.010], 12)
    leaf = [Vector((v.x, v.y, 0.27 + (v.z - 0.27) * 0.24)) for v in leaf[0]], leaf[1]
    pelt.trim(leaf, "Tail6", lambda v, n: mix(mix(FLAME, SUN, fade(abs(v.x), 0.05, 0.19)), "#c4512c", 1 - fade(abs(v.x), 0.012, 0.030)))
    # Çene, dil, dişler
    jaw = tube([(0, -1.66, 2.560), (0, -1.86, 2.535), (0, -2.08, 2.520), (0, -2.26, 2.515), (0, -2.355, 2.520)], [0.235, 0.262, 0.245, 0.205, 0.110], 16, 0.33)
    pelt.trim(jaw, "Jaw", lambda v, n: mix(mix(mix(SAND, LEAF, 0.75 * fade(abs(n.x), 0.55, 0.95)), "#b98f56", 0.35 * fade(sin(v.y * 2 * pi / 0.11), 0.6, 0.95) * fade(-n.z, 0.2, 0.7)), "#8b2733", fade(n.z, 0.55, 0.80) * (1 - fade(abs(v.x), 0.165, 0.200))))
    p.add(tube([(0, -1.72, 2.590), (0, -1.95, 2.610), (0, -2.15, 2.612), (0, -2.27, 2.604)], [0.095, 0.110, 0.095, 0.030], 10, 0.24), "pink", weight="Jaw")
    for s in (1, -1):
        for y, x, long, r in ((-2.270, 0.172, 0.085, 0.032), (-2.120, 0.225, 0.052, 0.024), (-1.985, 0.246, 0.048, 0.022)):
            horn(pelt, [(s * x, y, 2.640), (s * x * 1.01, y - 0.004, 2.640 - long * 0.5), (s * x * 0.98, y + 0.010, 2.640 - long)], r, "Head", "#fffaf0", "#f3e6c8", 0, 4, sides=7)
        for y, x in ((-2.200, 0.160),):
            horn(pelt, [(s * x, y, 2.570), (s * x, y, 2.600), (s * x, y + 0.006, 2.635)], 0.022, "Jaw", "#fffaf0", "#f3e6c8", 0, 4, sides=6)
        p.add(ball((0.034, 0.022, 0.026), (s * 0.128, -2.397, 2.868), 9, 6, (0.2, 0, 0)), "black", weight="Head", flat=True)
        # Boynuzlar, kulak yüzgeci, kaş
        horn(pelt, [(s * 0.19, -1.47, 3.02), (s * 0.265, -1.31, 3.22), (s * 0.300, -1.08, 3.345), (s * 0.275, -0.84, 3.33)], 0.098, "Head", "#f7e3b0", "#c98f35", 6, 14, sides=10)
        ribs = [(0.44, 0.27), (0.50, 0.10), (0.47, -0.07), (0.36, -0.20)]
        lay = lambda a, b: Vector((s * (0.31 + a * cos(0.62)), -1.52 + a * sin(0.62), 2.80 + b))
        rim = []
        for (a, b), (c, d) in zip(ribs, ribs[1:]):
            rim += [(a, b), ((a + c) / 2 * 0.80, (b + d) / 2 * 0.86)]
        fan = [(0, 0.075)] + rim + [ribs[-1], (0, -0.085)]
        side_way = Vector((-sin(0.62) * s, cos(0.62), 0)) * 0.011
        front, back = [lay(a, b) + side_way for a, b in fan], [lay(a, b) - side_way for a, b in fan]
        m = len(fan)
        middle_f, middle_b = [2 * m], [2 * m + 1]
        verts = front + back + [lay(0.16, 0.0) + side_way * 1.5, lay(0.16, 0.0) - side_way * 1.5]
        faces = [[i, (i + 1) % m, middle_f[0]] for i in range(m)] + [[m + (i + 1) % m, m + i, middle_b[0]] for i in range(m)] + [[i, m + i, m + (i + 1) % m, (i + 1) % m] for i in range(m)]
        heart = lay(0, 0)
        pelt.trim((verts, faces), "Head", lambda v, n, heart=heart: mix(mix("#c4512c", FLAME, fade((v - heart).length, 0.02, 0.22)), SUN, 0.8 * fade((v - heart).length, 0.24, 0.48)))
        for a, b in ribs:
            pelt.trim(tube([lay(0, b * 0.15), lay(a * 0.55, b * 0.58), lay(a * 1.05, b * 1.05)], [0.034, 0.024, 0.007], 7), "Head", lambda v, n: mix(MOSS, LEAF, fade(n.z, 0.0, 0.9)))
        horn(pelt, [(s * 0.085, -1.955, 3.092), (s * 0.160, -1.960, 3.092), (s * 0.240, -1.930, 3.060), (s * 0.300, -1.865, 3.005)], 0.038, "Head", MOSS, "#1f5a41", 0, 8, sides=8, swell=0.35)
    eyes(pelt, p, (0.175, -1.93, 2.955), (0.10, 0.06, 0.115), (0.026, 0.022, 0.072), "#f2b632", (-0.016, -0.010), halo=(0.066, 0.082))
    pelt.onto(p, 6200, _paint, size=1024, shade=0.40, grain=0.05, flow=(1.0, 1.0, 1.0), hair=0.03)
    p.build(armature=rig)


CATALOG = {"dragon": dragon}
