"""Hazine odasının büyük parçaları: ağzı açık altın sandığı, duvardaki kalkan ile kılıçlar."""
import random
from math import cos, pi, sin

import loot
from gilding import (HALF, Piece, Vector, ball, box, brilliant, cabochon, curve, finish, joined, leaf, orb, placed, ring, slab,
                     sparkle, spiral, tube, turned, wire)

# (en, boy, derinlik) m
SIZE = {"chest_gold": (1.360, 1.040, 1.157), "sword_shield_gold": (1.786, 1.334, 0.269)}


# --- Sandık ---

BACK, RIM, DEEP = 0.500, 0.530, 1.030  # menteşenin yeri ve yüksekliği, kapağın derinliği
OPEN = 0.40                            # kapağın açıklığı, radyan


def _arch(t, grow=0.0):
    """Kapağın kesiti: t 0 arkada, 1 önde. Menteşeye göre (y, z)."""
    a = pi * t
    return -DEEP / 2 + cos(a) * (DEEP / 2 + grow), sin(a) * (0.235 + grow)


def hoop(x, wide, grow, thick, steps=12, arch=_arch):
    """Kapağın üstünü boydan boya saran şerit. arch(t, kabarma): kapağın kesiti."""
    n = steps + 1
    outer, inner = [arch(k / steps, grow + thick) for k in range(n)], [arch(k / steps, grow) for k in range(n)]
    verts = [Vector((x + s * wide / 2, y, z)) for s in (-1, 1) for row in (outer, inner) for y, z in row]
    faces = []
    for k in range(steps):
        a, b, c, d = k, k + n, k + 2 * n, k + 3 * n  # sol dış, sol iç, sağ dış, sağ iç
        faces += [[a, a + 1, c + 1, c], [b, d, d + 1, b + 1], [a, b, b + 1, a + 1], [c, c + 1, d + 1, d]]
    faces += [[0, 2 * n, 3 * n, n], [n - 1, 2 * n - 1, 4 * n - 1, 3 * n - 1]]
    return verts, faces


def staves(count, half, arch=_arch):
    """Yuvarlak sırtın tahtaları; altları birbirine değer, üstte aralarında oluk vardır."""
    for k in range(count):
        lo, hi = k / count + 0.006, (k + 1) / count - 0.006
        rows = [arch(lo, 0.0), arch((lo + hi) / 2, 0.004), arch(hi, 0.0), arch((k + 1) / count, -0.012), arch((k + 1) / count, -0.045), arch(k / count, -0.045), arch(k / count, -0.012)]
        verts = [Vector((s * half, y, z)) for s in (-1, 1) for y, z in rows]
        n = len(rows)
        yield verts, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]


def _lid():
    p = Piece("chest_gold_lid", origin=(0, BACK, RIM), parent="chest_gold", smooth=35)
    put = lambda shape: placed(shape, (0, BACK, RIM), (-OPEN, 0, 0))
    for k, board in enumerate(staves(7, 0.590)):
        p.add(put(board), "red", "matte", lift=-0.10 + 0.05 * (k % 2))
    # Astar: kapitone saten
    rows = [_arch(k / 7, -0.050) for k in range(8)]
    for k in range(7):
        for i in range(8):
            x0, x1 = -0.580 + 0.145 * i, -0.580 + 0.145 * (i + 1)
            quad = [Vector((x0, *rows[k])), Vector((x1, *rows[k])), Vector((x1, *rows[k + 1])), Vector((x0, *rows[k + 1]))]
            verts = put((quad, []))[0]
            p.draw((verts, [[0, 1, 2, 3]]), "satin", lambda v, f, at=verts: [(0, 0), (1, 0), (1, 1), (0, 1)][min(range(4), key=lambda j: (at[j] - v).length)])
            p.sided.add(len(p.faces) - 1)
    for s in (1, -1):
        side = [(y, max(z, 0.006)) for y, z in (_arch(k / 14, -0.008) for k in range(15))]
        p.add(put(placed(slab(side, 0.040), (s * 0.590, 0, 0), (0, 0, HALF))), "red", "matte", lift=-0.12)
        p.add(put(hoop(s * 0.600, 0.075, 0.000, 0.022)), "gold")
        p.add(put(hoop(s * 0.330, 0.130, 0.000, 0.022)), "gold")
        for e in (1, -1):
            p.add(put(hoop(s * 0.330 + e * 0.058, 0.018, 0.020, 0.012)), "gold", lift=0.10)
        for k in range(1, 7):
            y, z = _arch(k / 7, 0.024)
            p.add(put(orb(0.018, (s * 0.330, y, z), 5, 3)), "gold", lift=0.12)
        y, z = _arch(0.5, -0.02)
        p.add(put(placed(turned([(0.070, 0), (0.076, 0.010), (0.050, 0.022), (0, 0.026)], 14), (s * 0.612, y, z - 0.105), (0, s * HALF, 0))), "gold")
        for e in (1, -1):
            p.add(put(placed(leaf(0.210, 0.080, 0.022), (s * 0.612, y + e * 0.055, z - 0.112), (0, e * HALF, s * HALF))), "gold", lift=0.05)
        p.add(put(orb(0.030, (s * 0.640, y, z - 0.105), 10, 6)), "ruby", "jewel", lift=0.08)
        p.add(put(box((0.032, DEEP + 0.020, 0.040), (s * 0.606, -DEEP / 2, 0.008), 0.008)), "gold")
    p.add(put(box((1.252, 0.032, 0.046), (0, -DEEP + 0.004, 0.012), 0.008)), "gold")
    p.add(put(box((1.252, 0.032, 0.036), (0, -0.006, 0.010), 0.008)), "gold")
    # Tepedeki işleme ve kilidin dili
    for t, r in ((0.50, 0.032), (0.36, 0.022), (0.64, 0.022)):
        y, z = _arch(t, 0.004)
        a = HALF - pi * t
        p.add(put(placed(turned([(r * 1.5, 0), (r * 1.55, 0.008), (r, 0.018)], 14), (0, y, z), (-a, 0, 0))), "gold")
        p.add(put(placed(orb((r, r, r * 0.6), (0, 0, 0.012), 10, 6), (0, y, z), (-a, 0, 0))), "sapphire" if r > 0.03 else "emerald", "jewel", lift=0.08)
    p.add(put(slab([(-0.055, 0.030), (0.055, 0.030), (0.050, -0.090), (0, -0.125), (-0.050, -0.090)], 0.026, (0, -DEEP - 0.018, 0))), "gold", lift=0.04)
    p.add(put(placed(ring(0.024, 0.008, sides=14, tube_sides=6), (0, -DEEP - 0.034, -0.060), (HALF, 0, 0))), "gold", lift=0.14)
    p.add(put(orb((0.018, 0.010, 0.018), (0, -DEEP - 0.034, -0.060), 8, 5)), "ruby", "jewel", lift=0.08)
    return p


def _heap(p):
    """Sandığın içi: para yığını, aralarında taşlar, kadeh ve inci."""
    rng = random.Random(11)
    mid, wide, deep = Vector((0, -0.020, 0.505)), 0.585, 0.500

    def top(x, y):
        u, v = min(abs(x / wide), 1), min(abs((y - mid.y) / deep), 1)
        return mid.z + (0.030 + 0.150 * (1 - 0.25 * (y - mid.y) / deep)) * ((1 - u ** 3) * (1 - v ** 3)) ** 0.6 + 0.010 * sin(9 * x + 5 * y)

    cols, rows = 11, 9
    grid = [(wide * (2 * i / (cols - 1) - 1) * 0.985, mid.y + deep * (2 * k / (rows - 1) - 1) * 0.985) for k in range(rows) for i in range(cols)]
    p.add(([Vector((x, y, top(x, y))) for x, y in grid], [[k * cols + i, k * cols + i + 1, (k + 1) * cols + i + 1, (k + 1) * cols + i] for k in range(rows - 1) for i in range(cols - 1)]), "gold_dark", lift=-0.06)

    def coin(x, y, r, lean=Vector()):
        d = 0.02
        slope = Vector((top(x - d, y) - top(x + d, y), top(x, y - d) - top(x, y + d), 2 * d)).normalized()
        turn = (slope + Vector((rng.uniform(-0.34, 0.34), rng.uniform(-0.34, 0.34), 0.0)) + lean).to_track_quat("Z", "Y").to_euler()
        at = (x, y, top(x, y) - 0.004)
        rim, faces = turned([(r, 0), (r, 0.014), (r * 0.84, 0.0165), (r * 0.80, 0.0130)], 10, at, tuple(turn))
        p.add((rim, faces[:-1]), "gold", lift=rng.uniform(0.0, 0.12))  # üstünü resim kapatır
        face = turned([(r * 0.80, 0.0130), (0, 0.0132)], 10)
        verts, where = placed(face, at, tuple(turn))[0], [(0.5 + v.x / r * 0.60, 0.5 + v.y / r * 0.60) for v in face[0]]
        p.draw((verts, [f for f in face[1] if len(f) == 3]), "coin", lambda v, f: where[min(range(len(verts)), key=lambda i: (verts[i] - v).length)], "gilt")

    count = 64
    for k in range(count):  # ayçiçeği dizilişi: her yere eşit dağılır, köşelere kadar açılır
        a, far = k * 2.39996, ((k + 0.5) / count) ** 0.5
        square = 1 / max(abs(cos(a)), abs(sin(a))) ** 0.75
        coin(cos(a) * far * square * wide * 0.90, mid.y + sin(a) * far * square * deep * 0.90, rng.uniform(0.056, 0.068))
    for x in (-0.250, -0.080, 0.150, 0.440):  # ön kenardan taşanlar
        coin(x, -0.492, 0.058, Vector((0, -0.5, 0)))
    for x, y, r, color, turn in ((-0.230, -0.330, 0.066, "ruby", 0.5), (0.060, -0.360, 0.054, "sapphire", -0.4), (0.455, -0.330, 0.060, "emerald", 0.6), (-0.050, -0.170, 0.052, "amethyst", 0.2), (-0.440, -0.230, 0.050, "sapphire", -0.6)):
        stone = brilliant(r, r * 1.10, (x, y, top(x, y) - r * 0.25), 8, rot=(0.55, turn, 0))
        p.add(stone, color, "jewel", tones=sparkle(stone, x + 3))
    # Yana yatmış kadeh
    cup = Piece("goblet")
    cup.add(turned([(0.060, 0), (0.064, 0.008), (0.050, 0.020), (0.018, 0.036), (0.014, 0.060), (0.028, 0.072), (0.014, 0.084), (0.020, 0.100), (0.060, 0.120), (0.082, 0.155), (0.086, 0.210), (0.094, 0.236), (0.088, 0.238), (0.076, 0.205), (0.050, 0.135), (0, 0.122)], 16), "gold")
    cup.add(ring(0.091, 0.006, (0, 0, 0.236), 16, tube_sides=4), "gold", lift=0.12)
    for i in range(5):
        a = 2 * pi * i / 5
        cabochon(cup, ("ruby", "emerald")[i % 2], 0.015, (cos(a) * 0.083, sin(a) * 0.083, 0.182), (0, HALF, a))
    finish([cup], floor=False)
    p.take(cup, (0.185, -0.260, 0.700), (0.60, 1.00, 0.30))
    # Ön kenardan sarkan inci
    path = curve([(-0.300, -0.330, 0.690), (-0.370, -0.420, 0.660), (-0.418, -0.510, 0.592), (-0.420, -0.552, 0.500), (-0.446, -0.562, 0.400), (-0.474, -0.552, 0.500), (-0.482, -0.505, 0.590), (-0.520, -0.400, 0.640), (-0.540, -0.300, 0.640)], 4)
    p.add(joined([orb(0.0175, q, 6, 4) for q in path]), "white", "glaze", lift=0.08)


def chest_gold():
    """Altın kuşaklı, kapağı aralık sandık; içi para, taş ve kadeh dolu."""
    p = Piece("chest_gold", smooth=35)
    front, back = -0.520, 0.500
    y, deep = (front + back) / 2, back - front
    for k in range(3):
        z = 0.080 + 0.147 * k
        p.add(box((1.180, deep - 0.030, 0.143), (0, y, z + 0.0735), 0.014), "red", "matte", lift=-0.10 + 0.05 * (k % 2))
    for z, grow, tall in ((0.092, 0.030, 0.052), (0.512, 0.026, 0.044)):  # alt ve üst kuşak
        for s in (1, -1):
            p.add(box((1.180 + grow, 0.034, tall), (0, (back if s > 0 else front) - s * 0.012, z), 0.008), "gold")
            p.add(box((0.034, deep + grow, tall), (s * 0.590, y, z), 0.008), "gold")
    for s in (1, -1):
        for e in (1, -1):  # köşeler, ayaklar
            ex = back if e > 0 else front
            p.add(box((0.110, 0.110, 0.400), (s * 0.556, ex - e * 0.036, 0.300), 0.014), "gold")
            for z in (0.170, 0.300, 0.430):
                p.add(orb(0.016, (s * 0.556, ex + e * 0.018, z), 5, 3), "gold", lift=0.12)
            p.add(turned([(0.040, 0), (0.066, 0.014), (0.074, 0.040), (0.060, 0.066), (0.044, 0.080)], 14, (s * 0.530, ex - e * 0.060, 0)), "gold")
            p.add(placed(joined([ball((0.017, 0.030, 0.022), (t * 0.030, -0.062, 0.022), 7, 5) for t in (-1, 0, 1)]), (s * 0.530, ex - e * 0.060, 0), (0, 0, 0 if e < 0 else pi)), "gold", lift=0.05)
            p.add(box((0.130, 0.030, 0.400), (s * 0.330, ex + e * 0.000, 0.300), 0.008), "gold")
            for t in (1, -1):
                p.add(box((0.018, 0.042, 0.400), (s * 0.330 + t * 0.058, ex, 0.300), 0.005), "gold", lift=0.10)
            for z in (0.160, 0.300, 0.440):
                p.add(orb(0.018, (s * 0.330, ex + e * 0.014, z), 5, 3), "gold", lift=0.12)
        # Yan kulp
        p.add(placed(turned([(0.036, 0), (0.040, 0.010), (0.022, 0.026), (0, 0.030)], 12), (s * 0.590, y - 0.110, 0.360), (0, s * HALF, 0)), "gold")
        p.add(placed(turned([(0.036, 0), (0.040, 0.010), (0.022, 0.026), (0, 0.030)], 12), (s * 0.590, y + 0.110, 0.360), (0, s * HALF, 0)), "gold")
        p.add(wire([(s * 0.612, y - 0.110, 0.360), (s * 0.650, y - 0.116, 0.330), (s * 0.664, y - 0.070, 0.262), (s * 0.664, y, 0.245), (s * 0.664, y + 0.070, 0.262), (s * 0.650, y + 0.116, 0.330), (s * 0.612, y + 0.110, 0.360)], [0.012, 0.014, 0.017, 0.020, 0.017, 0.014, 0.012], 8, 3), "gold")
        for t in (1, -1):  # ön yüzde kıvrımlar
            p.add(wire(spiral((s * 0.200, front + 0.002, 0.300 + t * 0.072), HALF * t, -s * t, 0.056, 0.012, 1.15, 10), [0.013, 0.011, 0.007], 6, 1), "gold")
        p.add(placed(leaf(0.110, 0.050, 0.020), (s * 0.205, front + 0.006, 0.300), (0, -s * HALF, 0)), "gold", lift=0.06)
    # Kilit: taçlı kalkan
    crest = curve([(-0.105, 0, 0.455), (0, 0, 0.480), (0.105, 0, 0.455), (0.118, 0, 0.350), (0.080, 0, 0.230), (0, 0, 0.165), (-0.080, 0, 0.230), (-0.118, 0, 0.350)], 3, True)
    p.add(slab([(v.x, v.z) for v in crest], 0.050, (0, front - 0.006, 0)), "gold")
    p.add(tube([(v.x * 0.93, front - 0.032, 0.325 + (v.z - 0.325) * 0.93) for v in crest], 0.0085, 6, closed=True), "gold", lift=0.14)
    p.add(placed(turned([(0.040, 0), (0.046, 0.008), (0.034, 0.018)], 14), (0, front - 0.028, 0.330), (HALF, 0, 0)), "gold_dark", lift=0.05)
    p.add(placed(turned([(0.020, 0), (0.020, 0.004), (0, 0.005)], 12), (0, front - 0.044, 0.338), (HALF, 0, 0)), "black", "matte", lift=-0.2)
    p.add(slab([(-0.008, 0.336), (0.008, 0.336), (0.014, 0.290), (-0.014, 0.290)], 0.010, (0, front - 0.045, 0)), "black", "matte", lift=-0.2)
    for x, z, color in ((0, 0.222, "ruby"), (0.072, 0.400, "emerald"), (-0.072, 0.400, "emerald")):
        cabochon(p, color, 0.015, (x, front - 0.030, z), (HALF, 0, 0))
    for s in (1, -1):  # menteşeler
        p.add(placed(turned([(0.020, -0.080), (0.026, -0.070), (0.026, 0.070), (0.020, 0.080)], 10), (s * 0.330, back + 0.030, RIM - 0.010), (0, HALF, 0)), "gold_dark", lift=0.08)
    _heap(p)
    return finish([p, _lid()], SIZE["chest_gold"], reach=0.16)


# --- Kalkan ---

def sword_shield_gold():
    """Dörde bölünmüş kabarık kalkan, arkasında çapraz iki kılıç."""
    p = Piece("sword_shield_gold", smooth=40)
    half = curve([(0, 0, 0.560), (0.200, 0, 0.500), (0.420, 0, 0.545), (0.490, 0, 0.500), (0.492, 0, 0.260), (0.470, 0, 0.000), (0.390, 0, -0.260), (0.230, 0, -0.470), (0, 0, -0.618)], 2)
    right = [(v.x, v.z) for v in half]
    outline = right + [(-x, z) for x, z in right[-2:0:-1]]
    mid, n = 0.060, len(outline)
    out = lambda k: 0.030 + 0.115 * (1 - k * k)  # yüzün duvardan uzaklığı

    def on(k, x, z, lift=0.0):
        return Vector((x * k, -out(k) - lift, mid + (z - mid) * k))

    rows = [[on(k, x, z) for x, z in outline] for k in (0.97, 0.80, 0.60, 0.40, 0.20)]
    for q, color in enumerate(("red", "gold", "red", "gold")):
        verts, faces = [v for row in rows for v in row] + [on(0, 0, 0)], []
        for r in range(len(rows)):
            for i in range(n):
                j = (i + 1) % n
                x, z = outline[i][0] + outline[j][0], (outline[i][1] + outline[j][1]) / 2 - mid
                if (0 if x > 0 and z > 0 else 1 if x > 0 else 2 if z < 0 else 3) == q:
                    faces.append([r * n + i, r * n + j, (r + 1) * n + j, (r + 1) * n + i] if r + 1 < len(rows) else [r * n + i, r * n + j, len(verts) - 1])
        used = sorted({i for f in faces for i in f})
        p.add(([verts[i] for i in used], [[used.index(i) for i in f] for f in faces]), color, "glaze" if color == "red" else "gilt", lift=0.0 if color == "red" else 0.06)
    p.add(slab([(x * 0.985, mid + (z - mid) * 0.985) for x, z in outline], 0.030, (0, -0.020, 0)), "wood_dark", "matte")
    # Kalın kenar, içinde ince burgu
    rim = [Vector((x, -0.044, z)) for x, z in outline]
    p.add(tube(rim, 0.036, 8, closed=True), "gold", lift=0.02)
    p.add(tube([on(0.905, x, z, 0.004) for x, z in outline], 0.0105, 6, closed=True), "gold", lift=0.14)
    for i in range(0, n, 2):
        x, z = outline[i]
        p.add(orb(0.021, (x, -0.080, z), 7, 4), "gold", lift=0.16)
    # Haç kuşak: yüzün kavisini izler
    ways = {"dik": [(0, z) for z in (outline[0][1], outline[len(right) - 1][1])], "yatay": [(x, mid) for x in (-0.485, 0.485)]}
    for name, ends in ways.items():
        path = [on(k, *ends[0]) for k in (0.95, 0.75, 0.5, 0.25)] + [on(0, 0, 0)] + [on(k, *ends[1]) for k in (0.25, 0.5, 0.75, 0.95)]
        flat = (0.044, 0.018)
        verts, rings = [], []
        for v in path:
            rings.append(len(verts))
            for a, b in ((-1, -0.3), (-0.72, 1), (0.72, 1), (1, -0.3)):
                verts.append(v + Vector((a * flat[0] if name == "dik" else 0, -b * flat[1], 0 if name == "dik" else a * flat[0])))
        p.add((verts, [[r + i, r + (i + 1) % 4, r + 4 + (i + 1) % 4, r + 4 + i] for r in rings[:-1] for i in range(4)]), "gold", lift=0.05)
        for k in (0.36, 0.56, 0.76):
            for end in ends:
                p.add(orb(0.014, on(k, *end, 0.020), 5, 3), "gold", lift=0.16)
    # Ortadaki göbek
    hub = on(0, 0, 0)
    p.add(placed(turned([(0.128, 0), (0.132, 0.012), (0.112, 0.028), (0.096, 0.024), (0.086, 0.036), (0.070, 0.046)], 26), hub, (HALF, 0, 0)), "gold")
    p.add(placed(joined([orb(0.0115, (cos(a) * 0.110, sin(a) * 0.110, 0.030), 6, 4) for a in (2 * pi * i / 16 for i in range(16))]), hub, (HALF, 0, 0)), "white", "glaze", lift=0.1)
    p.add(placed(orb((0.070, 0.070, 0.040), (0, 0, 0.040), 16, 8), hub, (HALF, 0, 0)), "sapphire", "jewel", lift=0.05)
    # Dört köşede taç ve zambak
    for s in (1, -1):
        for x, z, color, kind in ((0.255, 0.320, "gold", "gilt"), (0.205, -0.205, "red", "glaze")):
            if s < 0:
                color, kind = ("red", "glaze") if color == "gold" else ("gold", "gilt")
            k = ((x / 0.480) ** 2 + ((z - mid) / 0.60) ** 2) ** 0.5
            at = Vector((s * x, -out(k) - 0.010, z))
            rot = (0.36 * (z - mid) / 0.4 * -1, 0, s * 0.30)
            if z > 0:
                crown = [(-0.082, -0.060), (0.082, -0.060), (0.100, 0.050), (0.046, 0.004), (0, 0.078), (-0.046, 0.004), (-0.100, 0.050)]
                p.add(placed(slab(crown, 0.030), at, rot), color, kind, lift=0.08)
                p.add(placed(joined([orb(0.016, (u, -0.012, v), 5, 3) for u, v in ((-0.100, 0.060), (0, 0.090), (0.100, 0.060))]), at, rot), color, kind, lift=0.14)
                p.add(placed(box((0.170, 0.040, 0.022), (0, 0, -0.056), 0.006), at, rot), color, kind, lift=0.14)
            else:
                p.add(placed(leaf(0.180, 0.066, 0.030), at + Vector((0, 0, -0.075)), rot), color, kind, lift=0.08)
                for t in (1, -1):
                    p.add(placed(wire([(0, -0.006, -0.050), (t * 0.036, -0.008, 0.012), (t * 0.074, -0.008, 0.032), (t * 0.082, -0.006, -0.002), (t * 0.060, -0.006, -0.008)], [0.012, 0.017, 0.015, 0.012, 0.008], 7, 3), at, rot), color, kind, lift=0.08)
                p.add(placed(box((0.080, 0.036, 0.018), (0, 0, -0.030), 0.005), at, rot), color, kind, lift=0.16)
    # Kılıçlar
    sword = loot.sword_jeweled()[0]
    for s in (1, -1):
        p.take(sword, (s * 0.880, 0.018 if s > 0 else 0.034, 0.664), (0, s * (pi - 0.86) * -1, 0), (1.85, 1.6, 1.85))
    return finish([p], SIZE["sword_shield_gold"], floor=False, reach=0.14)


CATALOG = {"loot": {"chest_gold": chest_gold, "sword_shield_gold": sword_shield_gold}}
