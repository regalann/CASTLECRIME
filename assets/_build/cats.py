"""Kediler: ayaktaki tekir, smokinli siyah kardeşi ve kıvrılıp uyuyan. Deri pelt.py ile tek parçadır.

Kemiklerin ve gözlerin yeri animation/ ile ortaktır (cat_view.gd): göz kapağı, buradaki gözün üstüne oturur.
"""
from math import atan2, cos, pi, sin

from characters import spread
from pelt import Pelt, fade, mix, rgb, wave
from shapes import Part, Vector, ball, chain, lathe, moved, ring, skeleton, slab, tube

HEAD = Vector((0, -0.33, 0.42))

TABBY = {"fur": "#e98f3c", "light": "#f8e6c8", "stripe": "#b1591f", "sock": "#f7eddc", "iris": "#ffd84a", "rim": "#e08a1c", "collar": "blue"}
TUXEDO = {"fur": "#4a4756", "light": "#f1ece0", "stripe": "#33313c", "sock": "#f1ece0", "iris": "#c8ee5a", "rim": "#5fa83a", "collar": "red"}


def _head(pelt, at, weight):
    """Yuvarlak kafa: yanaklar, burnun iki yanı, çene ve kulaklar aynı deridendir."""
    add = lambda shape: pelt.add(shape, weight, "Head")
    x, y, z = at
    add(ball((0.122, 0.104, 0.099), at, 16, 10))
    add(ball((0.070, 0.050, 0.030), (x, y - 0.045, z + 0.062), 12, 7))
    add(ball((0.030, 0.050, 0.024), (x, y - 0.066, z - 0.004), 10, 6))
    add(ball((0.024, 0.026, 0.018), (x, y - 0.082, z - 0.064), 10, 6))
    for s in (1, -1):
        add(ball((0.041, 0.034, 0.044), (x + s * 0.060, y - 0.066, z + 0.016), 12, 8))
        add(ball((0.056, 0.056, 0.048), (x + s * 0.074, y - 0.020, z - 0.036), 12, 7))
        for k in range(3):  # yanak tüyleri
            tuft = lathe([(0.030, -0.02), (0.026, 0.012), (0.014, 0.036), (0.003, 0.058)], 9, squash=(1, 0.7))
            add(moved(tuft, (x + s * 0.098, y - 0.004 + 0.016 * k, z - 0.022 - 0.021 * k), (0.35 - 0.2 * k, s * (1.75 + 0.30 * k), 0)))
        add(ball((0.036, 0.034, 0.027), (x + s * 0.025, y - 0.094, z - 0.041), 12, 7))
        ear = lathe([(0.058, -0.03), (0.055, 0.0), (0.042, 0.045), (0.022, 0.085), (0.004, 0.112)], 12, squash=(1, 0.50))
        add(moved(ear, (x + s * 0.080, y + 0.012, z + 0.072), (-0.08, s * 0.24, s * 0.28)))


def _face(part, pelt, at, look, awake, weight):
    """Gözler, burun, ağız, bıyıklar ve kulakların içi."""
    x, y, z = at
    for s in (1, -1):
        ear = lathe([(0.036, 0.0), (0.030, 0.035), (0.015, 0.068), (0.002, 0.086)], 9, squash=(1, 0.34))
        part.add(moved(ear, (x + s * 0.0815, y - 0.0125, z + 0.082), (-0.08, s * 0.24, s * 0.28)), "pink", weight=weight)
        if awake:
            eye = Vector((x + s * 0.062, y - 0.097, z + 0.018))

            def iris(v, n, eye=eye):  # göz bebeğinin çevresi parlak, kenarı koyu
                out = (((v.x - eye.x) / 0.030) ** 2 + ((v.z - eye.z) / 0.034) ** 2) ** 0.5
                return mix(mix(mix(look["iris"], "#fff6cf", 0.45 * fade(eye.z - v.z, 0.0, 0.03)), look["rim"], fade(out, 0.50, 0.92)), "charcoal", fade(out, 0.93, 0.99))
            pelt.trim(ball((0.030, 0.014, 0.034), eye, 16, 10), weight, iris, plain=True)
            part.add(ball((0.0125, 0.010, 0.026), (x + s * 0.0605, y - 0.1055, z + 0.018), 10, 7), "black", weight=weight, flat=True)
            for dx, dz, r in ((0.010, 0.013, 0.0062), (-0.008, -0.013, 0.0034)):
                part.add(ball((r, r * 0.55, r), (x + s * 0.0605 + dx, y - 0.1120, z + 0.018 + dz), 7, 5), "white", weight=weight, flat=True)
        else:
            arc = [(-0.034, 0.013), (-0.020, -0.002), (0.0, -0.007), (0.020, -0.002), (0.034, 0.013)]
            part.add(tube([(x + s * (0.062 + k), y - 0.099 + abs(k) * 0.28, z + 0.008 + h) for k, h in arc], [0.003, 0.0060, 0.0066, 0.0060, 0.003], 6),
                     "black", weight=weight, flat=True)
        for k in range(3):  # bıyık: dibi kalın, ucu ince ve kıvrık
            lift = 0.012 - 0.011 * k
            root = Vector((x + s * 0.048, y - 0.115, z - 0.036 - 0.007 * k))
            part.add(tube([root, root + Vector((s * 0.042, 0.004, lift * 0.8)), root + Vector((s * 0.082, 0.020, lift * 0.8 - 0.010))],
                          [0.0014, 0.0011, 0.0004], 4), "white", weight=weight, flat=True)
        if awake:  # uyurken ağzı kuyruğunun arkasındadır
            part.add(tube([(x, y - 0.127, z - 0.046), (x + s * 0.010, y - 0.1275, z - 0.054), (x + s * 0.024, y - 0.123, z - 0.052)],
                          [0.0024, 0.0030, 0.0012], 5), "charcoal", weight=weight, flat=True)
    nose = [(0, -0.010), (0.007, -0.003), (0.015, 0.006), (0.011, 0.011), (0, 0.010), (-0.011, 0.011), (-0.015, 0.006), (-0.007, -0.003)]
    part.add(slab(nose, 0.018, (x, y - 0.125, z - 0.020), (0.25, 0, 0)), "pink", weight=weight)


def _head_paint(look, at):
    at = Vector(at)

    def paint(v, n):
        p = v - at
        side = abs(p.x)
        color = rgb(look["fur"])
        # Alnında M: ortada bir, yanlarda ikişer çizgi arkaya uzanır.
        top = fade(p.z, 0.030, 0.052) * fade(p.y, 0.09, 0.05)
        for center, wide in ((0.0, 0.0085), (0.028, 0.0085), (0.054, 0.007)):
            line = 1 - fade(abs(side - center - 0.10 * max(p.y, -0.1) * (center > 0)), wide * 0.55, wide * 1.5)
            color = mix(color, look["stripe"], line * top * 0.92)
        # Yanağa inen iki çizgi.
        for base in (0.002, -0.026):
            line = 1 - fade(abs(p.z - base + 0.22 * (side - 0.09)), 0.004, 0.010)
            color = mix(color, look["stripe"], line * fade(side, 0.082, 0.100) * 0.85)
        muzzle = 1 - fade(((p.x / 0.062) ** 2 + ((p.z + 0.050) / 0.036) ** 2) ** 0.5 + 0.10 * wave(p.x * 60, p.z * 60), 0.85, 1.20)
        color = mix(color, look["light"], muzzle * fade(p.y, -0.055, -0.085))
        blaze = 1 - fade(side, 0.006, 0.015 - 0.10 * max(p.z, 0))
        color = mix(color, look["light"], blaze * fade(p.y, -0.055, -0.08) * fade(p.z, 0.040, 0.0))
        throat = fade(p.z, -0.060, -0.085)
        return mix(color, look["light"], throat)
    return paint


# --- Ayaktaki kedi ---

TAIL = [(0, 0.24, 0.30), (0, 0.32, 0.35), (0, 0.36, 0.44), (0, 0.35, 0.53), (0, 0.30, 0.60)]


def _bones():
    bones = {
        "Hips": ((0, 0.17, 0.27), (0, 0.04, 0.28), None),
        "Spine": ((0, 0.04, 0.28), (0, -0.10, 0.28), "Hips"),
        "Chest": ((0, -0.10, 0.28), (0, -0.21, 0.31), "Spine"),
        "Neck": ((0, -0.21, 0.31), (0, -0.25, 0.37), "Chest"),
        "Head": ((0, -0.25, 0.37), (0, -0.42, 0.40), "Neck"),
    }
    for i in range(4):
        bones[f"Tail{i + 1}"] = (TAIL[i], TAIL[i + 1], f"Tail{i}" if i else "Hips")
    for side, s in (("Left", 1), ("Right", -1)):
        for part, y, parent in (("Front", -0.17, "Chest"), ("Back", 0.17, "Hips")):
            x, n = s * 0.075, side + part
            bones[n + "UpperLeg"] = ((x, y, 0.24), (x, y + 0.01, 0.13), parent)
            bones[n + "LowerLeg"] = ((x, y + 0.01, 0.13), (x, y, 0.04), n + "UpperLeg")
            bones[n + "Paw"] = ((x, y, 0.04), (x, y - 0.06, 0.02), n + "LowerLeg")
    return bones


def _tail_links(v):
    near = sorted(((v - Vector(TAIL[i])).length, i) for i in range(4))
    (a, i), (b, j) = near[0], near[1]
    return {f"Tail{i + 1}": b / (a + b), f"Tail{j + 1}": a / (a + b)}


def _along_tail(v):
    """0 dipte, 1 uçta."""
    best = (9.0, 0.0)
    for i, (a, b) in enumerate(zip(TAIL, TAIL[1:])):
        a, b = Vector(a), Vector(b)
        k = min(max((v - a).dot(b - a) / (b - a).length_squared, 0), 1)
        best = min(best, ((v - a - (b - a) * k).length, (i + k) / 4))
    return best


def _coat(look):
    face = _head_paint(look, HEAD)

    def paint(v, n):
        if v.y < -0.245 and v.z > 0.335 or v.z > 0.45 and v.y < -0.1:
            return face(v, n)
        far, t = _along_tail(v)
        if far < 0.052 and v.y > 0.225 and v.z > 0.27:
            rings = fade(sin(t * 26.0 + 0.4), 0.15, 0.65) * fade(t, 0.02, 0.12)
            return mix(mix(look["fur"], look["stripe"], rings * 0.9), look["light"], fade(t, 0.80, 0.88))
        color = rgb(look["fur"])
        if v.z > 0.165:  # sırttan yanlara inen kaplan çizgileri
            bend = v.y + 0.35 * (0.36 - v.z) * (1 if v.y < 0 else -0.6) + 0.010 * wave(v.x * 30, v.y * 22, v.z * 30)
            bars = fade(sin(bend * 2 * pi / 0.074), 0.28, 0.72)
            color = mix(color, look["stripe"], bars * fade(v.z, 0.205, 0.275 + 0.03 * wave(v.y * 40)) * 0.92)
            color = mix(color, look["stripe"], (1 - fade(abs(v.x), 0.010, 0.022)) * fade(n.z, 0.6, 0.9) * fade(v.z, 0.33, 0.37) * 0.9)
        else:
            color = mix(color, look["stripe"], fade(sin(v.z * 2 * pi / 0.045), 0.35, 0.8) * fade(v.z, 0.075, 0.095) * fade(abs(v.x), 0.070, 0.095) * 0.85)
        belly = fade(-n.z, 0.15, 0.75) * fade(v.z, 0.15, 0.19)
        bib = (1 - fade((v.x / 0.066) ** 2 + ((v.z - 0.275) / 0.085) ** 2 + 0.25 * wave(v.x * 50, v.z * 50), 0.7, 1.25)) * fade(v.y, -0.17, -0.215)
        inner = fade(-n.x * (1 if v.x > 0 else -1), 0.35, 0.9) * fade(v.z, 0.26, 0.20) * 0.7
        color = mix(color, look["light"], max(belly, bib, inner))
        return mix(color, look["sock"], 1 - fade(v.z + 0.008 * wave(v.x * 60, v.y * 60), 0.052, 0.070))
    return paint


def cat(look=TABBY, name="cat"):
    rig = skeleton("Skeleton", _bones())
    part = Part("Body", smooth=75)
    trunk = spread(1, [(-0.24, "Neck"), (-0.12, "Chest"), (-0.02, "Spine"), (0.12, "Hips")])
    pelt = Pelt(name, 0.0085)
    path = [((0, 0.265, 0.275), 0.035), ((0, 0.225, 0.275), 0.092), ((0, 0.13, 0.272), 0.116), ((0, 0.02, 0.276), 0.108),
            ((0, -0.09, 0.280), 0.116), ((0, -0.18, 0.292), 0.108), ((0, -0.235, 0.318), 0.082), ((0, -0.29, 0.362), 0.076)]
    pelt.add(tube([at for at, _ in path], [r for _, r in path], 16), trunk)
    pelt.add(ball((0.064, 0.050, 0.080), (0, -0.222, 0.272), 12, 8), "Chest")
    pelt.add(tube([(0, 0.18, 0.285), (0, 0.235, 0.297)] + TAIL[1:], [0.040, 0.038, 0.035, 0.037, 0.038, 0.030], 12),
             lambda v: _tail_links(v) if v.y > 0.235 else {"Hips": 1.0}, "Tail")
    pelt.add(ball((0.031, 0.031, 0.036), (0, 0.292, 0.608), 10, 7), "Tail4")
    for side, s in (("Left", 1), ("Right", -1)):
        for name, y in (("Front", -0.17), ("Back", 0.17)):
            n, x = side + name, s * 0.075
            leg = chain(2, [(0, n + "Paw"), (0.05, n + "LowerLeg"), (0.13, n + "UpperLeg")], 0.02)
            if name == "Front":
                pelt.add(tube([(x, y, 0.03), (x, y + 0.002, 0.08), (x, y + 0.008, 0.13), (x, y + 0.004, 0.18), (x * 0.95, y, 0.25)],
                              [0.029, 0.029, 0.032, 0.041, 0.054], 12), leg, n)
                pelt.add(ball((0.046, 0.062, 0.080), (s * 0.072, -0.150, 0.262), 12, 8), n + "UpperLeg", n)
            else:
                pelt.add(tube([(x, y + 0.004, 0.03), (x, y + 0.017, 0.075), (x, y + 0.022, 0.115), (x, y + 0.002, 0.165), (x * 0.95, y, 0.24)],
                              [0.029, 0.027, 0.031, 0.050, 0.066], 12), leg, n)
                pelt.add(ball((0.050, 0.082, 0.086), (s * 0.076, 0.150, 0.222), 14, 8), n + "UpperLeg", n)
            pelt.add(ball((0.037, 0.050, 0.026), (x, y - 0.014, 0.026), 12, 7), n + "Paw", n)
            for k, reach in ((-1, 0.0), (0, 0.007), (1, 0.0)):  # parmaklar
                pelt.add(ball((0.0155, 0.022, 0.0190), (x + k * 0.0235, y - 0.052 - reach, 0.0200), 9, 6), n + "Paw", n)
    _head(pelt, HEAD, "Head")
    paint = _coat(look)
    _face(part, pelt, HEAD, look, True, "Head")
    pelt.onto(part, 3600, paint)
    for s in (1, -1):
        for y in (-0.17, 0.17):
            for k in (-1, 1):  # parmak araları
                part.add(tube([(s * 0.075 + k * 0.0105, y - 0.0655, 0.0100), (s * 0.075 + k * 0.0105, y - 0.0690, 0.0200), (s * 0.075 + k * 0.0100, y - 0.0585, 0.0325)],
                              [0.0010, 0.0022, 0.0008], 4), "charcoal", weight=("Left" if s > 0 else "Right") + ("Front" if y < 0 else "Back") + "Paw", flat=True)
    # Tasma ve çıngırağı
    part.add(ring(0.0835, 0.0115, (0, -0.258, 0.345), 20, (0.68, 0, 0), 8), look["collar"], weight="Neck")
    part.add(ball(0.019, (0, -0.334, 0.268), 10, 7), "gold", "metal", weight="Neck")
    part.add(slab([(-0.013, -0.0022), (0.013, -0.0022), (0.013, 0.0022), (-0.013, 0.0022)], 0.004, (0, -0.3525, 0.263)), "black", weight="Neck", flat=True)
    part.build(armature=rig)


# --- Uyuyan kedi ---

def cat_sleeping(look=TABBY):
    part = Part("cat_sleeping", smooth=75)
    pelt = Pelt("cat_sleeping", 0.0085)
    head = Vector((0.10, -0.09, 0.135))
    spine = [(cos(a) * 0.17, sin(a) * 0.15, 0.115) for a in (pi * (0.05 + 1.35 * i / 10) for i in range(11))]
    pelt.add(tube(spine, [0.07, 0.105, 0.12, 0.122, 0.118, 0.118, 0.124, 0.130, 0.126, 0.105, 0.06], 16, 0.94), None)
    pelt.add(ball((0.085, 0.105, 0.090), (-0.165, -0.035, 0.098), 14, 8), None)
    tail = [(cos(a) * 0.232, sin(a) * 0.247, 0.045) for a in (pi * (1.30 + 0.66 * i / 8) for i in range(9))]
    pelt.add(tube(tail, [0.050, 0.044, 0.040, 0.039, 0.039, 0.039, 0.038, 0.035, 0.026], 12), None, "Tail")
    pelt.add(tube([(0.01, -0.02, 0.06), (0.02, -0.10, 0.040), (0.015, -0.165, 0.034)], [0.040, 0.034, 0.031], 10), None, "Paw")
    for k in (-1, 0, 1):
        pelt.add(ball((0.0155, 0.020, 0.017), (0.012 + k * 0.021, -0.194 - 0.005 * (k == 0), 0.028), 9, 6), None, "Paw")
    _head(pelt, head, None)
    face = _head_paint(look, head)

    def paint(v, n):
        p = v - head
        if (p.x / 0.15) ** 2 + (p.y / 0.125) ** 2 + (p.z / 0.13) ** 2 < 1.0 and p.y < 0.05 or p.z > 0.045 and abs(p.x) < 0.13 and p.y < 0.07:
            return face(v, n)
        best = min(((v - Vector(q)).length, i) for i, q in enumerate(tail))
        if best[0] < 0.058 and v.z < 0.10:
            a = best[1] / 8
            return mix(mix(look["fur"], look["stripe"], (best[1] % 2) * 0.8), look["light"], fade(a, 0.90, 0.98))
        if v.y < -0.075 and v.z < 0.075 and abs(v.x - 0.013) < 0.055:
            return mix(look["fur"], look["sock"], fade(-v.y, 0.10, 0.135))
        turn = atan2(v.y / 0.15, v.x / 0.17) + 0.05 * wave(v.x * 30, v.y * 30, v.z * 30)
        bars = fade(sin(turn * 9.5), 0.25, 0.70) * fade(v.z, 0.085, 0.135)
        color = mix(look["fur"], look["stripe"], bars * 0.92)
        inside = 1 - fade((v.x / 0.10) ** 2 + (v.y / 0.085) ** 2, 0.5, 1.2)
        return mix(color, look["light"], max(inside * 0.8, fade(-n.z, 0.3, 0.8)))

    _face(part, pelt, head, look, False, None)
    pelt.onto(part, 2800, paint)
    part.build()
