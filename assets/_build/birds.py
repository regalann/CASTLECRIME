"""Kuşlar: nöbetçi kaz, guguk kuşu, papağan ve penguen. Gövde pelt.py ile tek parçadır, kanat ve kuyruk tek tek tüylerdendir.

İskelet düzeni bütün canlılarda aynıdır: Hips, Chest, Neck1.., Head; kuşlarda Beak alt gagadır.
Göz kapağı animation/creatures/ içindeki görünümden gelir ve buradaki gözün üstüne oturur.
"""
from math import atan2, cos, pi, sin

from characters import spread
from creatures import SIDES, along, mirror
from pelt import Pelt, eyes, fade, mix, rgb, scallop, wave
from shapes import Part, Vector, ball, chain, lathe, ring, skeleton, slab, tube


# --- Ortak parçalar ---

def plume(pelt, root, way, out, long, wide, weight, color, tip=None, edge=None, curl=0.0, sharp=0.72):
    """Tek tüy: dibi dar, ucu yuvarlak, ortası sırtlı. out: tüyün dışa bakan yüzü, curl: ucunun dışa kıvrılması."""
    root, way, out = Vector(root), Vector(way).normalized(), Vector(out)
    side = way.cross(out).normalized()
    out = side.cross(way).normalized()
    thick = wide * 0.16
    verts, faces = [], []
    for t, w in ((0.0, 0.42), (0.30, 0.88), (0.66, 1.0), (0.88, sharp)):
        at = root + way * long * t + out * curl * long * t * t
        verts += [at + side * wide * w / 2, at + out * thick * (1.1 - t * 0.5), at - side * wide * w / 2, at - out * thick * 0.35]
    verts.append(root + way * long + out * curl * long)
    faces.append([3, 2, 1, 0])
    for k in range(3):
        faces += [[4 * k + i, 4 * k + (i + 1) % 4, 4 * k + 4 + (i + 1) % 4, 4 * k + 4 + i] for i in range(4)]
    faces += [[12 + i, 12 + (i + 1) % 4, 16] for i in range(4)]
    tip, edge = tip or color, edge or color

    def paint(v, n):
        t, c = (v - root).dot(way) / long, abs((v - root).dot(side)) / (wide / 2)
        shade = mix(mix(color, tip, fade(t, 0.50, 0.90)), edge, fade(c + 0.35 * max(t - 0.7, 0) / 0.3, 0.72, 0.95))
        shade = mix(shade, "black", 0.22 * (1 - fade(c, 0.03, 0.10)) * fade(t, 0.95, 0.80))  # tüyün sapı
        return mix(shade, "black", 0.07 * fade(sin((t * long * 2.2 + c * wide * 0.7) / wide * 9), 0.3, 0.9) * fade(c, 0.1, 0.3))
    pelt.trim((verts, faces), weight, paint)


def wing(pelt, s, skin, rows, weight):
    """Kapalı kanat: alttaki sıradan üsttekine dizilen tüyler. skin(arka, yukarı) -> kanadın gövdeden uzaklığı.
    Satır: sayı, ilk ve son tüyün dibi (arka, yukarı), geriye göre aşağı açısı, boyu, eni, kalkıklığı, rengi, ucu, kenarı."""
    for count, first, last, turns, longs, wide, lift, color, tip, edge in rows:
        for i in range(count):
            t = i / max(count - 1, 1)
            y, z = first[0] + (last[0] - first[0]) * t, first[1] + (last[1] - first[1]) * t
            a, long = turns[0] + (turns[1] - turns[0]) * t, longs[0] + (longs[1] - longs[0]) * t
            e = 0.004
            x = skin(y, z)
            slope = Vector((1, -(skin(y + e, z) - x) / e, -(skin(y, z + e) - x) / e)).normalized()
            end = skin(y + cos(a) * long * 0.8, z - sin(a) * long * 0.8)
            way = Vector(((end - x) / (0.8 * long), cos(a), -sin(a))).normalized()
            slope = (slope + way.cross(slope) * -0.10).normalized()  # kiremit gibi: bir kenarı komşusunun üstünde
            plume(pelt, mirror((x + lift, y, z), s), mirror(way, s), mirror(slope, s), long, wide, weight, color, tip, edge, 0.02)


def beak(pelt, points, radii, squash, weight, color, dark, sides=10):
    """Dibinden ucuna koyulaşan gaga."""
    points = [Vector(p) for p in points]
    first, last = points[0], points[-1]

    def paint(v, n):
        t = (v - first).dot(last - first) / (last - first).length_squared
        tone = mix(mix(color, "#fff1c4", 0.28 * fade(n.z, 0.4, 1.0) * fade(t, 0.9, 0.3)), dark, fade(t, 0.62, 1.05) * 0.75)
        return mix(tone, dark, 0.55 * fade(t, 0.10, 0.0))
    pelt.trim(tube(points, radii, sides, squash), weight, paint)


def webbed(pelt, part, at, long, wide, thick, weight, color, dark, turn=0.0):
    """Perdeli ayak: üç parmak, aralarında ince zar, uçlarında tırnak. at: bileğin yerdeki izi."""
    at = Vector(at)

    def to(x, y, z):
        return at + Vector((x * cos(turn) + y * sin(turn), -y * cos(turn) + x * sin(turn), z))
    toes = [(-0.42 * wide, 0.88 * long), (0, long), (0.42 * wide, 0.88 * long)]
    web = [(0, -0.14 * long), (0.12 * wide, -0.12 * long), (0.46 * wide, 0.80 * long), (0.20 * wide, 0.76 * long), (0, 0.90 * long), (-0.20 * wide, 0.76 * long), (-0.46 * wide, 0.80 * long), (-0.12 * wide, -0.12 * long)]
    n = len(web)
    top = [to(x, y, thick * 0.62) for x, y in web]
    verts = top + [Vector((v.x, v.y, at.z + thick * 0.12)) for v in top]
    faces = [list(range(n)), [n] + list(range(2 * n - 1, n, -1))] + [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)]

    def paint(v, n):
        far = (v - at).length / long
        return mix(mix(color, dark, 0.45 * fade(far, 0.25, 0.9)), dark, 0.35 * fade(sin(far * 24), 0.5, 0.9))
    pelt.trim((verts, faces), weight, paint)
    for x, y in toes:
        pelt.trim(tube([to(0, -0.05 * long, thick * 0.9), to(x * 0.55, y * 0.5, thick * 0.80), to(x, y, thick * 0.50)], [thick * 0.62, thick * 0.56, thick * 0.46], 6), weight, paint)
        part.add(tube([to(x, y * 0.98, thick * 0.55), to(x * 1.06, y * 1.10, thick * 0.35)], [thick * 0.30, thick * 0.05], 5), "charcoal", weight=weight, flat=True)
    pelt.trim(tube([to(0, 0, thick * 0.8), to(0, -0.24 * long, thick * 0.5)], [thick * 0.55, thick * 0.3], 6), weight, paint)


# --- Kaz ---

def goose(captain=False):
    """1,02 m boyunda nöbetçi kaz. captain: miğferli elebaşı."""
    bones = {
        "Hips": ((0, 0.12, 0.42), (0, -0.05, 0.44), None),
        "Chest": ((0, -0.05, 0.44), (0, -0.22, 0.54), "Hips"),
        "Neck1": ((0, -0.22, 0.54), (0, -0.275, 0.66), "Chest"),
        "Neck2": ((0, -0.275, 0.66), (0, -0.265, 0.78), "Neck1"),
        "Neck3": ((0, -0.265, 0.78), (0, -0.26, 0.89), "Neck2"),
        "Head": ((0, -0.26, 0.89), (0, -0.26, 1.02), "Neck3"),
        "Beak": ((0, -0.32, 0.915), (0, -0.47, 0.895), "Head"),
        "Tail": ((0, 0.30, 0.47), (0, 0.47, 0.57), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.14, -0.13, 0.52), s), mirror((0.21, 0.10, 0.48), s), "Chest"),
            side + "WingTip": (mirror((0.21, 0.10, 0.48), s), mirror((0.15, 0.38, 0.50), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.095, 0.03, 0.36), s), mirror((0.105, 0.05, 0.20), s), "Hips"),
            side + "LowerLeg": (mirror((0.105, 0.05, 0.20), s), mirror((0.105, 0.02, 0.045), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.105, 0.02, 0.045), s), mirror((0.105, -0.13, 0.02), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", bones)
    p, pelt = Part("Body", smooth=70), Pelt("goose", 0.014, relax=18)
    path = [((0, 0.44, 0.55), 0.040), ((0, 0.34, 0.49), 0.115), ((0, 0.18, 0.43), 0.19), ((0, -0.02, 0.415), 0.218),
            ((0, -0.17, 0.45), 0.186), ((0, -0.255, 0.55), 0.112), ((0, -0.278, 0.66), 0.071),
            ((0, -0.265, 0.78), 0.061), ((0, -0.262, 0.90), 0.064)]
    pelt.add(tube([at for at, _ in path], [r for _, r in path], 18), along([at for at, _ in path], ["Tail", "Hips", "Hips", "Chest", "Chest", "Neck1", "Neck2", "Neck3"]))
    pelt.add(ball((0.145, 0.135, 0.150), (0, -0.175, 0.450), 16, 10), "Chest")
    pelt.add(ball((0.090, 0.106, 0.088), (0, -0.275, 0.94), 14, 9), "Head", "Head")
    for s in (1, -1):
        pelt.add(ball((0.046, 0.055, 0.042), (s * 0.046, -0.300, 0.918), 10, 7), "Head", "Head")
    fluff, quill, tint = "#fdf9f1", "#f4ede0", "#d8cfc8"

    def paint(v, n):
        color = rgb(fluff)
        if v.z > 0.60 and v.y < -0.15:  # boyundaki tüy olukları
            turn = atan2(v.x, -(v.y + 0.27))
            groove = fade(sin(turn * 11 + v.z * 34 + 0.7 * sin(v.z * 25)), 0.35, 0.95) * fade(v.z, 0.62, 0.70) * fade(v.z, 0.88, 0.80)
            return mix(mix(color, tint, 0.34 * groove), "#f3cfae", 0.45 * (1 - fade(((abs(v.x) - 0.060) / 0.03) ** 2 + ((v.y + 0.315) / 0.03) ** 2 + ((v.z - 0.920) / 0.022) ** 2, 0.3, 1.4)))
        turn = atan2(v.x, v.z - 0.42)
        rows = scallop(v.y + 0.02 * wave(v.x * 20, v.z * 20), turn * 0.17, 0.052)
        color = mix(color, tint, 0.42 * rows * fade(v.y, -0.30, -0.16))
        return mix(color, "#e4d4bd", 0.55 * fade(-n.z, 0.25, 0.9))

    for k in (-2, -1, 0, 1, 2):  # yelpaze kuyruk
        plume(pelt, (k * 0.018, 0.385, 0.525 - abs(k) * 0.006), (k * 0.23, 0.82, 0.50), (k * 0.10, -0.50, 0.82), 0.20 - abs(k) * 0.016, 0.072, "Tail", fluff, quill, tint, 0.10)
    for k in (-1, 1):
        plume(pelt, (k * 0.018, 0.345, 0.560), (k * 0.20, 0.86, 0.42), (0, -0.42, 0.86), 0.13, 0.068, "Tail", fluff, quill, tint, 0.05)
    for side, s in SIDES:
        fold = spread(1, [(0.04, side + "Wing"), (0.18, side + "WingTip")])

        def skin(y, z):
            return 0.222 - 0.55 * max(y - 0.05, 0) ** 1.35 - 0.9 * max(-0.04 - y, 0) ** 1.5 - 1.5 * (z - 0.44) ** 2
        pelt.trim(ball((0.026, 0.185, 0.085), mirror((0.200, 0.015, 0.462), s), 14, 8, (0, 0, s * 0.10)), fold, lambda v, n: rgb(quill))
        wing(pelt, s, skin, [
            (5, (0.10, 0.40), (0.14, 0.515), (0.10, -0.16), (0.20, 0.29), 0.066, -0.004, quill, "#b9b2b4", "#e6ddd1"),
            (6, (-0.03, 0.375), (0.10, 0.525), (0.34, 0.02), (0.17, 0.20), 0.068, 0.004, fluff, quill, tint),
            (6, (-0.10, 0.395), (0.02, 0.545), (0.38, 0.08), (0.13, 0.15), 0.062, 0.012, fluff, fluff, tint),
            (5, (-0.145, 0.42), (-0.06, 0.545), (0.35, 0.10), (0.10, 0.12), 0.058, 0.018, fluff, fluff, tint),
        ], fold)
        x = 0.105
        leg = chain(2, [(0, side + "Foot"), (0.055, side + "LowerLeg"), (0.20, side + "UpperLeg")], 0.02)
        pelt.trim(tube([mirror(v, s) for v in ((x, 0.02, 0.025), (x, 0.034, 0.09), (x, 0.045, 0.14), (x, 0.05, 0.20), (x - 0.005, 0.04, 0.27))],
                       [0.023, 0.018, 0.019, 0.026, 0.030], 9), leg,
                  lambda v, n: mix("#ef9a3f", "#c9682a", 0.55 * fade(sin(v.z * 2 * pi / 0.024), 0.5, 0.95)))
        pelt.add(ball((0.068, 0.085, 0.088), mirror((x - 0.012, 0.03, 0.300), s), 12, 8), side + "UpperLeg", side)
        webbed(pelt, p, (s * x, 0.012, 0.0), 0.165, 0.185, 0.030, side + "Foot", "#ef9a3f", "#c9682a", s * 0.10)
    beak(pelt, [(0, -0.325, 0.955), (0, -0.37, 0.950), (0, -0.42, 0.938), (0, -0.465, 0.930), (0, -0.500, 0.922)], [0.056, 0.050, 0.043, 0.036, 0.012], 0.55, "Head", "#f09a3a", "#c8622a")
    beak(pelt, [(0, -0.325, 0.918), (0, -0.40, 0.905), (0, -0.455, 0.900), (0, -0.482, 0.900)], [0.046, 0.039, 0.030, 0.010], 0.40, "Beak", "#d9772f", "#a9501f")
    p.add(tube([(0, -0.34, 0.927), (0, -0.40, 0.917), (0, -0.445, 0.912)], [0.024, 0.021, 0.008], 7, 0.35), "pink", weight="Beak")
    pelt.trim(ball((0.032, 0.032, 0.028), (0, -0.352, 0.982), 10, 7), "Head", lambda v, n: mix("#f09a3a", "#ffc06a", fade(n.z, 0.2, 0.9)))
    for s in (1, -1):
        p.add(ball((0.0035, 0.011, 0.006), (s * 0.0415, -0.405, 0.952), 7, 5, (0.1, 0, -s * 0.15)), "wood_dark", weight="Head", flat=True)
    eyes(pelt, p, (0.052, -0.342, 0.988), (0.033, 0.022, 0.038), (0.0145, 0.010, 0.019), "#4b9ad4", (-0.008, -0.004))
    pelt.onto(p, 3000, paint, grain=0.035)
    if captain:
        p.add(lathe([(0.125, 0.0), (0.131, 0.006), (0.128, 0.014), (0.098, 0.021), (0.094, 0.042), (0.080, 0.066), (0.052, 0.086), (0, 0.096)], 18,
                    (0, -0.258, 1.0), (-0.12, 0, 0)), "steel", "metal", weight="Head")
        p.add(ring(0.0965, 0.006, (0, -0.2612, 1.0265), 18, (-0.12, 0, 0), 5), "gold", "metal", weight="Head")
        for k in range(8):  # kenarındaki perçinler
            a = pi / 4 * (k + 0.5)
            p.add(ball(0.0062, (cos(a) * 0.111, -0.258 + sin(a) * 0.111 * 0.99, 1.0185 - sin(a) * 0.0133), 6, 4), "gold", "metal", weight="Head")
        p.add(tube([(0, -0.345, 1.045), (0, -0.305, 1.083), (0, -0.25, 1.100), (0, -0.195, 1.088), (0, -0.160, 1.055)], [0.008, 0.012, 0.013, 0.012, 0.008], 6), "gold", "metal", weight="Head")
        for k, (y, z, lean, long) in enumerate([(-0.290, 1.095, 0.30, 0.10), (-0.262, 1.102, 0.65, 0.125), (-0.232, 1.100, 1.0, 0.145), (-0.203, 1.090, 1.4, 0.155), (-0.182, 1.072, 1.8, 0.150)]):
            crest = tube([(0, y, z - 0.012), (0, y + sin(lean) * long * 0.35, z + cos(lean) * long * 0.45 + 0.012), (0, y + sin(lean) * long * 0.8, z + cos(lean) * long * 0.8 + 0.010), (0, y + sin(lean) * long * 1.1, z + cos(lean) * long * 0.9 - 0.012)],
                         [0.014, 0.024, 0.021, 0.004], 8, 0.55 + 0.02 * k)
            p.add(crest, "red" if k % 2 == 0 else "red_dark", weight="Head")
        for s in (1, -1):  # çene kayışı
            p.add(tube([(s * 0.093, -0.250, 1.012), (s * 0.099, -0.250, 0.955), (s * 0.088, -0.262, 0.900), (s * 0.050, -0.285, 0.862), (0, -0.296, 0.852)], 0.0065, 6), "leather", weight="Head")
    p.build(armature=rig)


# --- Guguk kuşu ---

def cuckoo():
    """Guguklu saatin 41 cm'lik boyalı ahşap kuşu; ayaklarının altı yayın ucuna oturur."""
    k = 0.8
    bones = {
        "Hips": ((0, 0.03, 0.13), (0, 0.0, 0.19), None),
        "Chest": ((0, 0.0, 0.19), (0, -0.02, 0.25), "Hips"),
        "Neck1": ((0, -0.02, 0.25), (0, -0.03, 0.29), "Chest"),
        "Head": ((0, -0.03, 0.29), (0, -0.03, 0.42), "Neck1"),
        "Beak": ((0, -0.12, 0.315), (0, -0.21, 0.305), "Head"),
        "Tail": ((0, 0.11, 0.17), (0, 0.26, 0.20), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.10, -0.04, 0.24), s), mirror((0.125, 0.05, 0.20), s), "Chest"),
            side + "WingTip": (mirror((0.125, 0.05, 0.20), s), mirror((0.10, 0.16, 0.17), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.045, 0.01, 0.10), s), mirror((0.045, 0.015, 0.06), s), "Hips"),
            side + "LowerLeg": (mirror((0.045, 0.015, 0.06), s), mirror((0.045, 0.01, 0.018), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.045, 0.01, 0.018), s), mirror((0.045, -0.05, 0.01), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", {name: (tuple(c * k for c in head), tuple(c * k for c in tail), up) for name, (head, tail, up) in bones.items()})
    p, pelt = Part("Body", smooth=70), Pelt("cuckoo", 0.0085, relax=8)
    trunk = spread(2, [(0.14, "Hips"), (0.21, "Chest"), (0.27, "Neck1")])
    pelt.add(lathe([(0, 0.06), (0.055, 0.066), (0.092, 0.095), (0.118, 0.14), (0.121, 0.19), (0.100, 0.25), (0.082, 0.29)], 18, squash=(1, 1.05)), trunk)
    pelt.add(ball((0.092, 0.055, 0.088), (0, -0.080, 0.165), 14, 9), trunk)
    pelt.add(ball((0.107, 0.102, 0.102), (0, -0.03, 0.345), 18, 11), "Head", "Head")
    for s in (1, -1):
        pelt.add(ball((0.046, 0.042, 0.040), (s * 0.055, -0.080, 0.318), 12, 8), "Head", "Head")
    blue, deep, cream = rgb("#4a8fd6"), rgb("#2d5596"), rgb("#f4e2bd")

    def paint(v, n):
        color = mix(blue, deep, 0.35 * fade(v.z, 0.16, 0.08))
        if v.z > 0.268:  # başı: yanaklar allı, tepesi koyu
            cap = fade(v.z + 0.35 * v.y, 0.378, 0.390)
            color = mix(color, deep, cap)
            for s in (1, -1):
                color = mix(color, "#ef8f86", 0.85 * (1 - fade(((v.x - s * 0.082) / 0.021) ** 2 + ((v.z - 0.318) / 0.019) ** 2, 0.55, 1.2)) * fade(v.y, -0.05, -0.075))
            return color
        apron = 1 - fade((v.x / 0.080) ** 2 + ((v.z - 0.168) / 0.082) ** 2, 0.86, 1.0)
        apron *= fade(v.y, -0.03, -0.06)
        color = mix(color, cream, apron)
        rim = fade(abs((v.x / 0.080) ** 2 + ((v.z - 0.168) / 0.082) ** 2 - 0.93), 0.09, 0.04) * fade(v.y, -0.03, -0.06)
        color = mix(color, "#e8b54a", rim)
        if apron > 0.5:  # göğsünde boyalı kalp ve iki lale
            x, z = abs(v.x), v.z - 0.172
            heart = (x / 0.026) ** 2 + ((z - 0.62 * x + 0.004) / 0.024) ** 2
            color = mix(color, "#d2424a", 1 - fade(heart, 0.85, 1.15))
            for cx, cz, r, c in ((0.043, 0.178, 0.0085, "#e8b54a"), (0.034, 0.128, 0.0070, "#4c9a58"), (0.0, 0.122, 0.0075, "#d2424a"), (0.045, 0.150, 0.0055, "#4c9a58"), (0.030, 0.216, 0.0065, "#4c9a58"), (0.0, 0.226, 0.0060, "#e8b54a")):
                color = mix(color, c, 1 - fade(((x - cx) ** 2 + (v.z - cz) ** 2) ** 0.5, r * 0.8, r * 1.15))
        elif v.y > 0:  # sırtında benekler
            row = (v.z - 0.07) / 0.030
            a = atan2(v.x, v.y) / 0.42 + 0.5 * (int(row) % 2)
            dot = ((a - round(a)) * 0.42 * 0.115) ** 2 + ((row % 1 - 0.5) * 0.030) ** 2
            color = mix(color, cream, (1 - fade(dot ** 0.5, 0.0040, 0.0058)) * 0.9)
        return color

    for j in (-1, 1, 0):
        plume(pelt, (j * 0.022, 0.092, 0.170 + 0.004 * (j == 0)), (j * 0.24, 0.96, 0.22), (0, -0.22, 0.97), 0.175 - 0.02 * abs(j), 0.060, "Tail", deep if j else blue, "#f4e2bd" if j else "#e8b54a", deep, 0.05)
    for side, s in SIDES:
        fold = spread(1, [(0.02, side + "Wing"), (0.07, side + "WingTip")])

        def skin(y, z):
            return 0.129 - 1.2 * max(y - 0.02, 0) ** 1.5 - 1.6 * max(-0.01 - y, 0) ** 1.5 - 2.6 * (z - 0.195) ** 2
        pelt.trim(ball((0.017, 0.085, 0.050), mirror((0.116, 0.010, 0.200), s), 12, 8, (0, 0, s * 0.12)), fold, lambda v, n: deep)
        wing(pelt, s, skin, [
            (4, (0.030, 0.158), (0.045, 0.212), (0.34, 0.06), (0.105, 0.150), 0.040, 0.000, deep, "#1d3a6e", "#6fa4e0"),
            (4, (-0.025, 0.162), (0.010, 0.228), (0.45, 0.16), (0.080, 0.095), 0.040, 0.005, blue, "#f4e2bd", deep),
            (3, (-0.055, 0.185), (-0.030, 0.232), (0.42, 0.22), (0.060, 0.066), 0.038, 0.009, "#e8b54a", "#e8b54a", "#c07f1c"),
        ], fold)
        leg = chain(2, [(0, side + "Foot"), (0.02, side + "LowerLeg"), (0.06, side + "UpperLeg")], 0.01)
        pelt.add(ball((0.034, 0.038, 0.034), mirror((0.045, 0.010, 0.088), s), 10, 7), side + "UpperLeg", side)
        yellow = lambda v, n: mix("#f2c14e", "#d08a2a", 0.5 * fade(sin(v.z * 2 * pi / 0.014), 0.4, 0.9))
        pelt.trim(tube([mirror(v, s) for v in ((0.045, 0.01, 0.012), (0.045, 0.015, 0.05), (0.045, 0.01, 0.09))], [0.0125, 0.0105, 0.0125], 8), leg, yellow)
        for turn in (-0.45, 0.0, 0.45):
            pelt.trim(tube([(s * 0.045, 0.012, 0.010), (s * 0.045 + sin(turn) * 0.036, 0.012 - cos(turn) * 0.036, 0.0095), (s * 0.045 + sin(turn) * 0.068, 0.012 - cos(turn) * 0.068, 0.0065)], [0.0100, 0.0092, 0.0062], 6), side + "Foot", yellow)
        pelt.trim(tube([(s * 0.045, 0.008, 0.010), (s * 0.045, 0.040, 0.0065)], [0.0095, 0.0060], 6), side + "Foot", yellow)
    beak(pelt, [(0, -0.112, 0.337), (0, -0.150, 0.332), (0, -0.190, 0.323), (0, -0.228, 0.311)], [0.037, 0.030, 0.018, 0.004], 0.72, "Head", "#f7c84a", "#d98a26")
    beak(pelt, [(0, -0.110, 0.315), (0, -0.160, 0.306), (0, -0.205, 0.300)], [0.030, 0.020, 0.004], 0.55, "Beak", "#ee9b3a", "#b8602a", 8)
    eyes(pelt, p, (0.048, -0.108, 0.375), (0.034, 0.022, 0.040), (0.0155, 0.010, 0.020), "#4fae5c", (-0.006, 0))
    for j, long, red in ((-1, 0.075, "#b93038"), (1, 0.075, "#b93038"), (0, 0.092, "#d2424a")):  # tepelik
        plume(pelt, (j * 0.014, -0.045, 0.428), (j * 0.42, 0.22, 0.88), (0, -0.97, 0.24), long, 0.036, "Head", red, "#e8b54a", red, 0.10)
    for s in (1, -1):  # papyon
        for lift in (0, 1):
            bow = [(0.002, -0.010 + 0.004 * lift), (0.030, -0.026 + 0.012 * lift), (0.050, -0.030 + 0.012 * lift), (0.053, 0.0), (0.050, 0.030 - 0.012 * lift), (0.030, 0.026 - 0.012 * lift), (0.002, 0.010 - 0.004 * lift)]
            p.add(slab([(s * a, b) for a, b in bow][::s], 0.022 - 0.004 * lift, (0, -0.118 - 0.006 * lift, 0.262), (0, 0, s * 0.18)), "red_dark" if lift else "red", weight="Neck1")
    p.add(ball((0.014, 0.011, 0.015), (0, -0.131, 0.262), 9, 6), "gold", weight="Neck1")
    pelt.onto(p, 2400, paint, size=384, shade=0.38, grain=0.03, flow=(1.0, 1.0, 0.15), hair=0.004)
    p.scale(k).build(armature=rig)


# --- Papağan ---

def parrot():
    """62 cm'lik korsan papağanı; ayaklarının altı tüneğe oturur."""
    bones = {
        "Hips": ((0, 0.03, 0.12), (0, 0.01, 0.20), None),
        "Chest": ((0, 0.01, 0.20), (0, -0.01, 0.31), "Hips"),
        "Neck1": ((0, -0.01, 0.31), (0, -0.02, 0.37), "Chest"),
        "Head": ((0, -0.02, 0.37), (0, -0.02, 0.52), "Neck1"),
        "Beak": ((0, -0.105, 0.405), (0, -0.165, 0.375), "Head"),
        "Tail": ((0, 0.09, 0.14), (0, 0.24, -0.12), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.095, -0.01, 0.31), s), mirror((0.125, 0.05, 0.21), s), "Chest"),
            side + "WingTip": (mirror((0.125, 0.05, 0.21), s), mirror((0.08, 0.14, 0.05), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.045, -0.01, 0.11), s), mirror((0.045, -0.015, 0.06), s), "Hips"),
            side + "LowerLeg": (mirror((0.045, -0.015, 0.06), s), mirror((0.045, -0.01, 0.02), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.045, -0.01, 0.02), s), mirror((0.045, -0.06, 0.01), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", bones)
    p, pelt = Part("Body", smooth=70), Pelt("parrot", 0.0085, relax=9)
    trunk = spread(2, [(0.13, "Hips"), (0.24, "Chest"), (0.34, "Neck1")])
    pelt.add(lathe([(0, 0.055), (0.052, 0.064), (0.088, 0.100), (0.113, 0.16), (0.119, 0.24), (0.104, 0.31), (0.090, 0.37), (0.080, 0.40)], 18), trunk)
    pelt.add(ball((0.090, 0.055, 0.105), (0, -0.068, 0.215), 14, 9), trunk)
    pelt.add(tube([(0, 0.03, 0.165), (0, 0.085, 0.125), (0, 0.120, 0.070)], [0.075, 0.056, 0.030], 12), spread(1, [(0.06, "Hips"), (0.11, "Tail")]))
    pelt.add(ball((0.106, 0.102, 0.105), (0, -0.02, 0.43), 18, 11), "Head", "Head")
    for s in (1, -1):
        pelt.add(ball((0.050, 0.044, 0.056), (s * 0.052, -0.078, 0.428), 12, 8), "Head", "Head")
    red, wine, gold, sea = rgb("#e0393c"), rgb("#a3222f"), rgb("#f7c23c"), rgb("#2f7fd0")

    def paint(v, n):
        color = rgb(red)
        if v.z > 0.36:  # yüzündeki çıplak beyaz yama ve üstündeki ince tüy çizgileri
            x, z = abs(v.x), v.z
            patch = (1 - fade(((x - 0.058) / 0.048) ** 2 + ((z - 0.432) / 0.058) ** 2 + 0.06 * wave(x * 90, z * 90), 0.80, 1.02)) * fade(v.y, -0.035, -0.060)
            lines = fade(sin((z + 0.35 * (x - 0.05)) * 2 * pi / 0.0145), 0.62, 0.92) * fade(((x - 0.052) / 0.036) ** 2 + ((z - 0.468) / 0.038) ** 2, 0.8, 1.1)
            return mix(mix(color, wine, 0.35 * fade(v.y, 0.0, 0.07)), mix("#fdf6ea", red, 0.75 * lines), patch)
        turn = atan2(v.x, -v.y)
        rows = scallop(0.6 - v.z + 0.006 * wave(turn * 6, v.z * 40), turn * 0.112, 0.030)
        warm = (1 - fade((v.x / 0.088) ** 2 + ((v.z - 0.205) / 0.100) ** 2, 0.35, 1.15)) * fade(v.y, -0.02, -0.07)
        color = mix(mix(color, "#f58a34", warm), gold, 0.8 * warm * fade(v.z, 0.21, 0.13))
        color = mix(color, wine, 0.55 * rows)
        return mix(color, sea, fade(v.y, 0.045, 0.085) * fade(v.z, 0.17, 0.13))  # kuyruk sokumu mavi

    for j, long, color, tip in ((-2, 0.215, sea, "#1d4f9c"), (2, 0.215, sea, "#1d4f9c"), (-1, 0.275, red, wine), (1, 0.275, red, wine), (0, 0.345, red, sea)):
        plume(pelt, (j * 0.013, 0.098 - 0.006 * abs(j), 0.132), (j * 0.055, 0.50, -0.86), (j * 0.06, 0.86, 0.50), long, 0.043, "Tail", color, tip, wine if color == red else "#1d4f9c", 0.02, 0.62)
    for side, s in SIDES:
        fold = spread(2, [(0.12, side + "WingTip"), (0.22, side + "Wing")])

        def skin(y, z):
            return 0.124 - 1.0 * max(y - 0.03, 0) ** 1.4 - 1.8 * max(-0.01 - y, 0) ** 1.5 - 1.1 * abs(z - 0.25) ** 1.8
        pelt.trim(ball((0.017, 0.060, 0.090), mirror((0.108, 0.030, 0.258), s), 12, 8, (0.35, 0, s * 0.10)), fold, lambda v, n: rgb("#1d4f9c"))
        wing(pelt, s, skin, [
            (5, (-0.012, 0.215), (0.075, 0.262), (1.10, 0.98), (0.165, 0.235), 0.040, 0.000, sea, "#1b3f86", "#1d4f9c"),
            (5, (-0.025, 0.245), (0.068, 0.290), (1.18, 0.95), (0.105, 0.130), 0.040, 0.005, "#2f7fd0", "#46b06a", "#1d4f9c"),
            (5, (-0.032, 0.275), (0.055, 0.312), (1.22, 0.92), (0.085, 0.095), 0.040, 0.010, gold, gold, "#d9932a"),
            (4, (-0.030, 0.308), (0.040, 0.334), (1.25, 0.95), (0.066, 0.072), 0.040, 0.014, red, red, wine),
        ], fold)
        grey = lambda v, n: mix("#6d7480", "#474d5a", 0.8 * fade(sin(v.z * 2 * pi / 0.012 + v.y * 2 * pi / 0.012), 0.3, 0.9))
        pelt.add(ball((0.036, 0.040, 0.040), mirror((0.045, -0.006, 0.098), s), 10, 7), side + "UpperLeg", side)
        pelt.trim(tube([mirror(v, s) for v in ((0.045, -0.01, 0.014), (0.045, -0.015, 0.05), (0.045, -0.004, 0.09))], [0.0150, 0.0125, 0.0150], 8), side + "LowerLeg", grey)
        for x, y in ((-0.018, -1), (0.018, -1), (-0.013, 0.72), (0.013, 0.72)):  # iki parmak önde, iki arkada
            x0 = s * 0.045
            pelt.trim(tube([(x0, -0.008, 0.013), (x0 + x * 0.8, -0.008 + y * 0.030, 0.0150), (x0 + x * 1.15, -0.008 + y * 0.052, 0.0085)], [0.0115, 0.0108, 0.0080], 7), side + "Foot", grey)
            p.add(tube([(x0 + x * 1.12, -0.008 + y * 0.050, 0.0100), (x0 + x * 1.22, -0.008 + y * 0.064, 0.0085), (x0 + x * 1.26, -0.008 + y * 0.071, 0.0015)], [0.0062, 0.0046, 0.0008], 6), "black", weight=side + "Foot")
    # Gaga: üst parça kanca gibi kıvrılır
    hook = [(0, -0.088, 0.452), (0, -0.122, 0.463), (0, -0.155, 0.455), (0, -0.180, 0.433), (0, -0.192, 0.403), (0, -0.189, 0.368)]
    first = Vector(hook[0])
    pelt.trim(tube(hook, [0.036, 0.040, 0.037, 0.030, 0.019, 0.003], 12), "Head",
              lambda v, n: mix(mix("#f6e7bd", "#f2c14e", fade((v - first).length, 0.02, 0.07)), "charcoal", max(fade(v.z, 0.402, 0.372), 0.85 * fade((v - first).length, 0.026, 0.012))))
    beak(pelt, [(0, -0.100, 0.408), (0, -0.135, 0.394), (0, -0.158, 0.382), (0, -0.168, 0.378)], [0.029, 0.026, 0.017, 0.006], 0.70, "Beak", "#5b5763", "#2b2a33")
    p.add(tube([(0, -0.105, 0.420), (0, -0.135, 0.408), (0, -0.152, 0.402)], [0.013, 0.012, 0.005], 6, 0.6), "pink", weight="Beak")
    for s in (1, -1):
        p.add(ball((0.005, 0.005, 0.004), (s * 0.0165, -0.121, 0.497), 7, 5), "charcoal", weight="Head", flat=True)
    eyes(pelt, p, (0.052, -0.112, 0.468), (0.026, 0.017, 0.029), (0.0118, 0.008, 0.0150), "#e8a92e", (-0.004, 0))
    # Korsan şapkası: üç kıvrımlı kenar, altın şerit, kuru kafa, tüy
    brim = [(-0.150, 0.034), (-0.125, 0.006), (-0.085, -0.010), (0, -0.020), (0.085, -0.010), (0.125, 0.006), (0.150, 0.034), (0.118, 0.046), (0.088, 0.062), (0.052, 0.092), (0, 0.106), (-0.052, 0.092), (-0.088, 0.062), (-0.118, 0.046)]
    p.add(slab(brim, 0.052, (0, -0.035, 0.53), (-0.1, 0, 0)), "black", weight="Head")
    p.add(ball((0.078, 0.078, 0.055), (0, -0.010, 0.525), 14, 8), "charcoal", weight="Head")
    lace = [Vector((x, -0.0300, z)) for x, z in brim[6:] + brim[:1]]
    turn = lambda v: Vector((v.x, v.y * cos(-0.1) - v.z * sin(-0.1) - 0.035, v.y * sin(-0.1) + v.z * cos(-0.1) + 0.53))
    p.add(tube([turn(v) for v in lace], [0.0045] * len(lace), 6), "gold", weight="Head")
    p.add(ball((0.0215, 0.010, 0.0195), (0, -0.0655, 0.580), 12, 8), "white", weight="Head", flat=True)
    p.add(ball((0.0130, 0.008, 0.0100), (0, -0.0660, 0.5635), 9, 6), "white", weight="Head", flat=True)
    for s in (1, -1):
        p.add(ball((0.0058, 0.004, 0.0066), (s * 0.0082, -0.0745, 0.5795), 7, 5), "black", weight="Head", flat=True)
        ends = [Vector((s * 0.034, -0.0650, 0.5400)), Vector((-s * 0.034, -0.0665, 0.5610))]
        p.add(tube(ends, 0.0042, 6), "white", weight="Head", flat=True)
        for at in ends:
            p.add(ball(0.0066, at, 6, 4), "white", weight="Head", flat=True)
    p.add(ball((0.0028, 0.003, 0.0034), (0, -0.0748, 0.5715), 5, 4), "black", weight="Head", flat=True)
    plume(pelt, (0.070, -0.018, 0.560), (0.42, 0.62, 0.66), (0.75, -0.55, 0.30), 0.150, 0.042, "Head", "#fdf6ea", "#46b06a", "#cfe8cf", 0.16)
    pelt.onto(p, 2400, paint, shade=0.40, grain=0.03)
    p.build(armature=rig)


# --- Penguen ---

def penguin():
    """80 cm'lik, atkılı penguen."""
    bones = {
        "Hips": ((0, 0.02, 0.16), (0, 0.01, 0.30), None),
        "Chest": ((0, 0.01, 0.30), (0, 0, 0.48), "Hips"),
        "Neck1": ((0, 0, 0.48), (0, 0, 0.55), "Chest"),
        "Head": ((0, 0, 0.55), (0, 0, 0.80), "Neck1"),
        "Beak": ((0, -0.13, 0.625), (0, -0.24, 0.615), "Head"),
        "Tail": ((0, 0.17, 0.15), (0, 0.30, 0.09), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.19, 0, 0.46), s), mirror((0.25, 0, 0.32), s), "Chest"),
            side + "WingTip": (mirror((0.25, 0, 0.32), s), mirror((0.29, 0, 0.20), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.10, 0, 0.17), s), mirror((0.10, 0, 0.10), s), "Hips"),
            side + "LowerLeg": (mirror((0.10, 0, 0.10), s), mirror((0.10, 0, 0.04), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.10, 0, 0.04), s), mirror((0.11, -0.16, 0.02), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", bones)
    p, pelt = Part("Body", smooth=70), Pelt("penguin", 0.0125, relax=12)
    trunk = spread(2, [(0.18, "Hips"), (0.38, "Chest"), (0.53, "Neck1")])
    pelt.add(lathe([(0, 0.045), (0.110, 0.052), (0.180, 0.085), (0.226, 0.16), (0.238, 0.27), (0.212, 0.40), (0.172, 0.50), (0.150, 0.57), (0.140, 0.61)], 22), trunk)
    pelt.add(ball((0.190, 0.105, 0.200), (0, -0.155, 0.265), 16, 10), trunk)
    pelt.add(ball((0.166, 0.158, 0.156), (0, 0, 0.655), 20, 12), "Head", "Head")
    for s in (1, -1):
        pelt.add(ball((0.076, 0.066, 0.070), (s * 0.066, -0.098, 0.622), 14, 9), "Head", "Head")
    night, slate, snow = rgb("#3f4358"), rgb("#2c2f40"), rgb("#fbf6ec")

    def paint(v, n):
        x = abs(v.x)
        if v.z > 0.560:  # yüz: göz çevresinden çeneye beyaz, yanakta sarı-turuncu
            heart = ((x - 0.064) / 0.072) ** 2 + ((v.z - 0.655) / 0.088) ** 2 + 0.05 * wave(v.x * 40, v.z * 40)
            chin = (x / 0.105) ** 2 + ((v.z - 0.590) / 0.055) ** 2
            face = (1 - fade(min(heart, chin), 0.90, 1.06)) * fade(v.y, -0.055, -0.085)
            blush = (1 - fade(((x - 0.112) / 0.030) ** 2 + ((v.z - 0.625) / 0.026) ** 2, 0.45, 1.25)) * fade(v.y, -0.03, -0.06)
            ear = 1 - fade(((v.y + 0.020) / 0.042) ** 2 + ((v.z - 0.640) / 0.062) ** 2 + 0.10 * wave(v.y * 60, v.z * 60), 0.55, 1.10)
            color = mix(mix(night, slate, fade(v.z, 0.70, 0.79)), "#f6b23c", ear * fade(x, 0.09, 0.12))
            return mix(mix(color, snow, face), "#f3a08a", blush * 0.75)
        wide = 0.172 + 0.012 * wave(v.z * 14) - 0.10 * max(v.z - 0.36, 0)
        belly = (1 - fade(x + 0.010 * wave(v.z * 60, v.x * 60), wide - 0.012, wide + 0.012)) * fade(v.y, -0.02, -0.06) * fade(v.z, 0.055, 0.075)
        turn = atan2(v.x, -v.y)
        rows = scallop(0.8 - v.z, turn * 0.22, 0.050)
        back = mix(mix(night, slate, 0.7 * rows), "#6b7590", 0.35 * fade(n.z, 0.1, 0.8))
        front = mix(mix(snow, "#f9d58a", 0.85 * fade(v.z, 0.38, 0.52)), "#d9d3cf", 0.35 * rows * fade(v.z, 0.36, 0.28))
        return mix(back, front, belly)

    for j in (-1, 1, 0):
        plume(pelt, (j * 0.040, 0.170, 0.170), (j * 0.22, 0.86, -0.46), (j * 0.1, 0.46, 0.88), 0.160 - 0.02 * abs(j), 0.075, "Tail", night, slate, slate, 0.02, 0.65)
    for side, s in SIDES:
        fold = spread(2, [(0.27, side + "WingTip"), (0.37, side + "Wing")])
        flipper = [mirror(v, s) for v in ((0.150, 0, 0.500), (0.190, 0, 0.465), (0.225, 0.0, 0.40), (0.252, 0.0, 0.33), (0.272, 0.004, 0.265), (0.286, 0.010, 0.215), (0.290, 0.014, 0.190))]
        out = Vector((s * 0.9, 0, 0.35))
        pelt.trim(tube(flipper, [0.040, 0.058, 0.070, 0.068, 0.057, 0.036, 0.010], 14, 0.36), fold,
                  lambda v, n, out=out: mix(mix(night, slate, 0.8 * fade(sin(v.z * 2 * pi / 0.030 + 1.5 * sin(v.y * 40)), 0.35, 0.9)), snow, fade(-n.dot(out), 0.25, 0.55)))
        pelt.add(ball((0.062, 0.066, 0.066), mirror((0.100, -0.004, 0.092), s), 12, 8), side + "UpperLeg", side)
        webbed(pelt, p, (s * 0.105, 0.005, 0.0), 0.150, 0.190, 0.042, side + "Foot", "#f2a03c", "#c9682a", s * 0.12)
    beak(pelt, [(0, -0.135, 0.648), (0, -0.175, 0.646), (0, -0.220, 0.638), (0, -0.262, 0.620)], [0.044, 0.037, 0.024, 0.005], 0.70, "Head", "#f4a53c", "#c8622a", 12)
    beak(pelt, [(0, -0.132, 0.621), (0, -0.19, 0.614), (0, -0.236, 0.607)], [0.035, 0.024, 0.005], 0.50, "Beak", "#e08a35", "#a9501f")
    eyes(pelt, p, (0.062, -0.152, 0.70), (0.034, 0.020, 0.039), (0.0165, 0.010, 0.0210), "#7a5a3a", (-0.006, -0.002))
    # Örgü atkı: çizgili halka, sarkan iki uç ve püsküller
    scarf, cream = rgb("#d23c42"), rgb("#f7e9cd")
    loop = [Vector((cos(a) * 0.158, sin(a) * 0.158, 0.535 + 0.008 * sin(2 * a))) for a in (2 * pi * i / 24 for i in range(24))]

    def knit(v, n):
        a = atan2(v.y, v.x)
        color = mix(scarf, cream, fade(sin(a * 9), 0.55, 0.75))
        return mix(color, "black", 0.16 * fade(sin(a * 90 + 6 * abs(sin(v.z * 260))), 0.2, 0.9))
    pelt.trim(tube(loop, 0.043, 10, closed=True), "Neck1", knit)

    def strip(v, n):
        color = mix(scarf, cream, fade(sin((v.z - 0.335) * 2 * pi / 0.062), 0.50, 0.70))
        return mix(color, "black", 0.16 * fade(sin(v.z * 520 + 5 * abs(sin(v.x * 260))), 0.2, 0.9))
    for x, y, long, turn in ((0.092, -0.192, 0.195, 0.10), (0.058, -0.206, 0.130, -0.12)):
        end = Vector((x + turn * long, y - 0.030, 0.525 - long))
        pelt.trim(tube([(x, y + 0.030, 0.528), (x + turn * long * 0.4, y - 0.020, 0.525 - long * 0.45), end], [0.040, 0.043, 0.045], 10, 0.38), "Chest", strip)
        for j in range(5):
            at = end + Vector(((j - 2) * 0.0175, 0, 0.004))
            p.add(tube([at, at + Vector((turn * 0.02, -0.004, -0.024)), at + Vector((turn * 0.03 + (j - 2) * 0.002, 0.0, -0.044))], [0.0072, 0.0080, 0.0035], 5), "cream" if j % 2 else "red", weight="Chest")
    pelt.trim(ball((0.050, 0.036, 0.046), (0.078, -0.176, 0.530), 12, 8), "Neck1", knit)
    pelt.onto(p, 2600, paint, shade=0.40, grain=0.035)
    p.build(armature=rig)


CATALOG = {"goose": goose, "goose_captain": lambda: goose(True), "cuckoo": cuckoo, "parrot": parrot, "penguin": penguin}
