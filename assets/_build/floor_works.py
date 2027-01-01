"""Halısı olmayan odaların zemin ortası: mutfağın hasırı, nöbetçinin talim minderi, ahırın harman taşı, kazan dairesinin
demir kapağı, atölyenin boya örtüsü, kilerin ızgarası, şekerlemecinin döner minderi.

Başlangıç parçanın ortası, zemin z = 0'dır; boyları X boyuncadır. Üstlerine basılır ve eşya düşer, çarpışmaları yoktur;
kolye, el aynası ve ayak izi gömülmesin diye çizildikten sonra `FLAT` katına bastırılırlar: hiçbiri 1,5 cm'yi geçmez. Kırmızı şerit şatonun halı rengine, mor şerit ip rengine boyanır (visuals/materials/dyed.gdshader).
"""
import random
from math import atan2, cos, hypot, pi, sin

from gilding import HALF, Piece, Vector, finish, joined, leaf, orb, placed, ring, tube, turned
from glyphs import writing
from joinery import board
from litter import _puff
from music_room import smooth_outline

TAU = 2 * pi
STEP = 0.0016      # m, üst üste iki boyanın arası
FLAT = 0.4         # bitmiş parçanın kalınlığı bu katına iner; aşağıdaki bütün yükseklikler inmeden öncekidir


def _flat(verts, faces):
    return [Vector(v) for v in verts], faces


def _disc(radii, sides, high, low=-0.004):
    """Yere yatan halkalar; `high(r, a)` yüksekliktir. Dış kenarı yere iner. Yüzler içten dışa, her sıra `sides` tanedir."""
    verts, faces = [], []
    solid = radii[0] < 1e-6
    rows = radii[1:] if solid else radii
    if solid:
        verts.append((0, 0, high(0, 0)))
    first = len(verts)
    for r in rows:
        verts += [(cos(TAU * k / sides) * r, sin(TAU * k / sides) * r, high(r, TAU * k / sides)) for k in range(sides)]
    verts += [(cos(TAU * k / sides) * rows[-1] * 1.002, sin(TAU * k / sides) * rows[-1] * 1.002, low) for k in range(sides)]
    if solid:
        faces += [[0, first + k, first + (k + 1) % sides] for k in range(sides)]
    for j in range(len(rows)):
        a, b = first + j * sides, first + (j + 1) * sides
        faces += [[a + k, b + k, b + (k + 1) % sides, a + (k + 1) % sides] for k in range(sides)]
    return _flat(verts, faces)


def _paint(line, z, thick=STEP * 0.8):
    """Boyayla çizilmiş dolu şekil: çevresi (x, y) noktaları."""
    n = len(line)
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(line, line[1:] + line[:1])) < 0:
        line = line[::-1]
    verts = [(x, y, z - thick) for x, y in line] + [(x, y, z) for x, y in line]
    return _flat(verts, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n, 2 * n))])


def _stroke(points, wide, z, thick=STEP * 0.8, closed=False):
    """Boyayla çekilmiş çizgi."""
    n, left, right = len(points), [], []
    for i, (x, y) in enumerate(points):
        a = points[(i - 1) % n] if closed or i else points[i]
        b = points[(i + 1) % n] if closed or i < n - 1 else points[i]
        dx, dy = b[0] - a[0], b[1] - a[1]
        far = hypot(dx, dy) or 1.0
        left.append((x - dy / far * wide / 2, y + dx / far * wide / 2))
        right.append((x + dy / far * wide / 2, y - dx / far * wide / 2))
    verts = [(x, y, z) for x, y in left + right] + [(x, y, z - thick) for x, y in left + right]
    faces = []
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        faces += [[i, n + i, n + j, j], [i, j, 2 * n + j, 2 * n + i], [n + j, n + i, 3 * n + i, 3 * n + j]]
    return _flat(verts, faces)


def _arc(r, a, b, steps):
    return [(cos(a + (b - a) * k / steps) * r, sin(a + (b - a) * k / steps) * r) for k in range(steps + 1)]


def _even(value):
    return lambda v, t, w: value


# --- Mutfak: sepet örgüsü hasır, kenarı kumaş ---

def straw_mat():
    p, dice = Piece("floor_straw_mat", smooth=60), random.Random(3)
    cell, nx, ny = 0.1370, 30, 20
    wide, deep = cell * nx, cell * ny
    for i in range(nx):
        for j in range(ny):
            x, y = (i - nx / 2 + 0.5) * cell, (j - ny / 2 + 0.5) * cell
            along = (i + j) % 2
            # Boyalı saz: yan yana üç baklava
            across, down = abs(i - nx / 2 + 0.5), abs(j - ny / 2 + 0.5)
            far = round(min(across, abs(across - 10)) + down)
            dyed = far in (1, 7)
            third = far == 4
            for s in range(3):
                off = (s - 1) * cell / 3
                half, tone = cell / 6, dice.uniform(-0.09, 0.09)   # sazların arası açık kalırsa altındaki döşeme nokta nokta görünür
                verts = []
                for k in range(3):
                    t = k / 2 - 0.5
                    z = 0.0150 - 0.0400 * abs(t) ** 2.2
                    for q, dz in ((-half, -0.0045), (0.0, 0.0), (half, -0.0045)):
                        a, b = t * cell * 1.05, off + q
                        verts.append((x + a, y + b, z + dz) if along else (x - b, y + a, z + dz))
                faces = [[3 * k + q, 3 * k + 3 + q, 3 * k + 4 + q, 3 * k + 1 + q] for k in range(2) for q in range(2)]
                low = 0.0150 - 0.0400 * 0.5 ** 2.2
                color = "red" if dyed else "purple" if third else "cream"
                base = 0.46 if dyed or third else 0.34
                p.add(_flat(verts, faces), color, "matte",
                      tones=lambda v, t, w, tone=tone, base=base, low=low: base + tone + 0.17 * min((v.z - low + 0.004) / 0.012, 1.0) - 0.16 * (v.z < low + 0.004))
    # Kumaş kenar: dört şerit, köşeleri gönye; ortası kabarık, iki yanı dikişli
    hem = 0.225
    a, b = wide / 2 - 0.012, deep / 2 - 0.012
    rows = [(0.0, 0.0095), (0.012, 0.0150), (0.05, 0.0165), (hem * 0.5, 0.0175), (hem - 0.05, 0.0165), (hem - 0.012, 0.0140), (hem, -0.004)]
    steps = 26
    for turn, long, out in ((0, a, b), (1, b, a), (2, a, b), (3, b, a)):
        verts = []
        for q, z in rows:
            for k in range(steps + 1):
                u = (2 * k / steps - 1) * (long + q)
                wave = 0.0022 * sin(u * 9 + turn) * (0.02 < q < hem - 0.02)
                x, y = u, -(out + q)
                verts.append(placed(([Vector((x, y, z + wave))], []), rot=(0, 0, HALF * turn))[0][0])
        n = steps + 1
        faces = [[n * r + k, n * r + n + k, n * r + n + k + 1, n * r + k + 1] for r in range(len(rows) - 1) for k in range(steps)]
        p.add(_flat(verts, faces), "red", "matte", tones=lambda v, t, w: 0.42 + 0.05 * sin(v.x * 7) * sin(v.y * 7) - 0.10 * (v.z < 0.012))
        spin = lambda shape: placed(shape, rot=(0, 0, HALF * turn))
        for q in (0.030, hem - 0.030):
            line = [(u * (long + q) , -(out + q)) for u in (-1, 1)]
            p.add(spin(_stroke(line, 0.013, 0.0208, 0.006)), "purple", "matte", tones=_even(0.52))
        count = round(2 * long / 0.23)
        for k in range(count + 1):
            u, y = (k / count - 0.5) * 2 * (long - 0.02), -(out + hem * 0.5)
            gem = [(u - 0.062, y), (u, y - 0.040), (u + 0.062, y), (u, y + 0.040)]
            p.add(spin(_paint(gem, 0.0216, 0.006)), "purple", "matte", tones=_even(0.50))
            p.add(spin(_paint([(u - 0.024, y), (u, y - 0.0155), (u + 0.024, y), (u, y + 0.0155)], 0.0232, 0.004)), "red", "matte", tones=_even(0.36))
        corner = (long + hem * 0.5, -(out + hem * 0.5))
        p.add(spin(placed(_puff(smooth_outline([(cos(TAU * k / 8) * (0.066 if k % 2 == 0 else 0.030), sin(TAU * k / 8) * (0.066 if k % 2 == 0 else 0.030)) for k in range(8)], 2), 0.004, 0.003), (*corner, 0.0165))), "purple", "matte", tones=_even(0.54))
    # Kısa uçlarda sazdan püskül
    for s in (1, -1):
        for k in range(46):
            y = (k / 45 - 0.5) * 2 * (b + hem - 0.03)
            long, lean = dice.uniform(0.085, 0.125), dice.uniform(-0.03, 0.03)
            x = s * (a + hem - 0.006)
            verts = [(x, y - 0.020, 0.004), (x, y + 0.020, 0.004), (x, y, 0.013), (x + s * long * 0.6, y - 0.026 + lean / 2, 0.002), (x + s * long * 0.6, y + 0.026 + lean / 2, 0.002), (x + s * long * 0.6, y + lean / 2, 0.012), (x + s * long, y - 0.022 + lean, 0.001), (x + s * long, y + 0.022 + lean, 0.001), (x + s * long, y + lean, 0.007)]
            faces = [[0, 3, 5, 2], [2, 5, 4, 1], [3, 6, 8, 5], [5, 8, 7, 4]]
            p.add(_flat(verts, [f if s > 0 else f[::-1] for f in faces]), "cream", "matte", tones=lambda v, t, w, d=dice.uniform(-0.06, 0.06): 0.36 + d + 0.18 * (v.z > 0.006))
    return finish([p], reach=0.05)


# --- Nöbetçi: talim minderi ---

def _boot(x, y, turn, left, size=1.0):
    """Boya basılmış çizme izi: taban ve topuk. (x, y) ayağın ortası, turn baktığı yön."""
    sole = smooth_outline([(-0.034, 0.010), (-0.047, 0.060), (-0.046, 0.115), (-0.022, 0.158), (0.012, 0.160), (0.040, 0.122), (0.043, 0.065), (0.030, 0.010)], 2)
    heel = smooth_outline([(-0.032, -0.022), (0.028, -0.022), (0.030, -0.066), (0.0, -0.092), (-0.034, -0.068)], 2)
    out = []
    for line in (sole, heel):
        spot = [((-q if left else q) * size, (v - 0.035) * size) for q, v in line]
        out.append([(x + q * cos(turn) - v * sin(turn), y + q * sin(turn) + v * cos(turn)) for q, v in spot])
    return out


def drill_mat():
    p, dice = Piece("floor_drill_mat", smooth=40), random.Random(7)
    # Kenar: on iki dilim, kendi kumaşından ve düz çuldan sırayla
    wedges, per = 12, 8
    sides = wedges * per
    radii = [1.60, 1.625, 1.70, 1.85, 2.00, 2.075, 2.10]
    puff = [0.004, 0.015, 0.0225, 0.0245, 0.0225, 0.015, 0.004]

    def high(r, a):
        i = min(range(len(radii)), key=lambda k: abs(radii[k] - r))
        near = abs((a * wedges / TAU) % 1.0)
        near = min(near, 1 - near)
        return puff[i] - (0.012 if near < 1e-3 else 0.0) * (1.61 < r < 2.09)
    shape = _disc(radii, sides, high)
    colors = [("red", "cream")[(k // per) % 2] for _ in range(len(radii)) for k in range(sides)]
    p.add(shape, colors, "matte", tones=lambda v, t, w: 0.36 + 0.06 * sin(v.x * 5 + 1) * sin(v.y * 6) - 9.0 * max(0.0225 - v.z, 0) * (v.z > 0.0))
    for k in range(wedges):  # dilimlerin içindeki dikiş
        a0, a1 = TAU * (k + 0.10) / wedges, TAU * (k + 0.90) / wedges
        for r in (1.665, 2.035):
            for i in range(9):
                q = a0 + (a1 - a0) * (i + 0.5) / 9
                p.add(_stroke(_arc(r, q - 0.020, q + 0.020, 1), 0.012, 0.0246), "purple", "matte", tones=_even(0.50))
    # Orta: çul, iki boyalı halka
    rows = [0.0, 0.28, 0.56, 0.60, 0.95, 1.25, 1.44, 1.50, 1.612]
    dye = {2: "red", 6: "red"}
    colors = []
    for j in range(len(rows)):
        colors += [dye.get(j, "cream")] * 96
    weave = lambda v, t, w: 0.33 + 0.030 * sin(v.x * 11) * sin(v.y * 13) + 0.05 * sin(v.x * 2.1 + 1) * sin(v.y * 1.7) - 0.10 * (hypot(v.x, v.y) > 1.605)
    p.add(_disc(rows, 96, lambda r, a: 0.0110 + 0.0025 * sin(a * 5 + r * 3) * (0.1 < r < 1.5)), colors, "matte", tones=weave)
    top = 0.0152
    # Adım adım talim: numaralı çizme izleri, aralarında kesik oklar
    steps = [(-0.30, -1.06, 0.10, True), (0.26, -1.10, -0.10, False), (0.62, -0.58, -0.55, True), (1.08, -0.30, -0.45, False), (0.92, 0.42, 0.15, True), (0.52, 0.92, 0.75, False), (-0.22, 1.00, 1.35, True), (-0.80, 0.72, 2.2, False)]
    for n, (x, y, turn, left) in enumerate(steps):
        for line in _boot(x, y, turn, left, 1.28):
            p.add(_paint(line, top + STEP), "black", "matte", tones=_even(0.44 + 0.05 * (n % 2)))
        side = Vector((x, y, 0)).normalized() * 0.23
        for path, closed in writing(str(n + 1), 0.135):
            p.add(_stroke([(x + side.x + q, y + side.y + v) for q, v in path], 0.026, top + STEP, closed=closed), "red", "matte", tones=_even(0.40))
    for (x0, y0, *_a), (x1, y1, *_b) in zip(steps[1:], steps[2:]):
        way = Vector((x1 - x0, y1 - y0, 0))
        far = way.length
        way.normalize()
        for t in range(3):
            at = Vector((x0, y0, 0)) + way * (0.21 + (far - 0.46) * t / 3)
            if far > 0.5:
                p.add(_stroke([(at.x, at.y), (at.x + way.x * 0.055, at.y + way.y * 0.055)], 0.020, top + STEP), "wood", "matte", tones=_even(0.40))
        tip = Vector((x1, y1, 0)) - way * 0.19
        across = Vector((-way.y, way.x, 0))
        p.add(_paint([tuple((tip + q)[:2]) for q in (way * 0.045, across * 0.042 - way * 0.035, -across * 0.042 - way * 0.035)], top + STEP), "wood", "matte", tones=_even(0.40))
    # Ortada çapraz tahta kılıçlar
    for s in (1, -1):
        lay = lambda line, z: _paint([(q * cos(s * 0.72) - v * sin(s * 0.72), q * sin(s * 0.72) + v * cos(s * 0.72)) for q, v in line], z)
        z = top + STEP * (1 if s > 0 else 3)
        p.add(lay([(-0.042, -0.22), (0.042, -0.22), (0.042, 0.42), (0.0, 0.52), (-0.042, 0.42)], z), "purple", "matte", tones=_even(0.52))
        p.add(lay([(-0.007, -0.20), (0.007, -0.20), (0.007, 0.40), (-0.007, 0.40)], z + STEP), "black", "matte", tones=_even(0.50))
        p.add(lay(smooth_outline([(-0.135, -0.250), (0.135, -0.250), (0.135, -0.205), (-0.135, -0.205)], 3), z + STEP), "red", "matte", tones=_even(0.40))
        p.add(lay([(-0.024, -0.40), (0.024, -0.40), (0.024, -0.245), (-0.024, -0.245)], z), "wood", "matte", tones=_even(0.44))
        p.add(lay([(cos(TAU * k / 10) * 0.040, -0.415 + sin(TAU * k / 10) * 0.040) for k in range(10)], z + STEP), "red", "matte", tones=_even(0.36))
    # Yama ve sürtünme izleri
    patch = [(x + 0.985, y - 0.985) for x, y in ((-0.15, -0.10), (0.12, -0.14), (0.15, 0.09), (-0.11, 0.13))]
    p.add(_paint([(x - 1.72, y + 0.28) for x, y in patch], top + STEP), "red_dark", "matte", tones=_even(0.62))
    middle = (0.985 - 1.72, -0.985 + 0.28)
    for (x0, y0), (x1, y1) in zip(patch, patch[1:] + patch[:1]):
        for t in (0.12, 0.37, 0.62, 0.87):
            x, y = x0 + (x1 - x0) * t - 1.72, y0 + (y1 - y0) * t + 0.28
            way = Vector((x - middle[0], y - middle[1], 0)).normalized() * 0.026
            p.add(_stroke([(x - way.x, y - way.y), (x + way.x, y + way.y)], 0.009, top + STEP * 2), "purple", "matte", tones=_even(0.52))
    # Kenarın bükme ipi
    count = 226
    for k in range(count):
        a = TAU * k / count
        p.add(placed(orb((0.041, 0.0195, 0.0150), (0, 0, 0), 6, 4), (cos(a) * 2.108, sin(a) * 2.108, 0.0140), (0, 0, a + HALF + 0.52)), "cream", "matte", tones=lambda v, t, w, d=dice.uniform(-0.04, 0.04): 0.36 + d + 0.16 * w.z)
    return finish([p], reach=0.05)


# --- Toprak zemin: ortasında değirmen taşı, çevresinde döşeme taşları ---

def _cobble(r0, r1, a0, a1, dice, high):
    """Halkanın bir taşı: köşeleri yuvarlak, üstü hafif bombeli."""
    gap = 0.022
    line = []
    for r, a, b in ((r0 + gap, a0, a1), (r1 - gap, a1, a0)):
        s = 1 if b > a else -1
        cut = s * gap / r
        line += [(r + dice.uniform(-0.016, 0.016), a + cut + (b - a - 2 * cut) * k / 3 + (dice.uniform(-0.012, 0.012) / r)) for k in range(4)]
    line = smooth_outline([(cos(a) * r, sin(a) * r) for r, a in line], 2)
    n = len(line)
    cx, cy = sum(x for x, _ in line) / n, sum(y for _, y in line) / n
    lean = (dice.uniform(-0.004, 0.004), dice.uniform(-0.004, 0.004))
    verts = []
    for k, z in ((1.0, -0.012), (0.985, high - 0.010), (0.93, high - 0.0025), (0.55, high + 0.0025)):
        verts += [(cx + (x - cx) * k, cy + (y - cy) * k, z + (lean[0] * (x - cx) + lean[1] * (y - cy)) * 4 * (z > 0) + dice.uniform(-0.0012, 0.0012)) for x, y in line]
    verts.append((cx, cy, high + 0.003))
    faces = [[r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i] for r in range(3) for i in range(n)] + [[3 * n + i, 3 * n + (i + 1) % n, 4 * n] for i in range(n)]
    return _flat(verts, faces)


def stone_ring():
    p, dice = Piece("floor_stone_ring", smooth=38), random.Random(21)
    for r0, r1, count in ((0.70, 1.16, 9), (1.18, 1.68, 14), (1.70, 2.22, 19)):
        cuts = [(k + dice.uniform(-0.16, 0.16)) / count * TAU + r0 for k in range(count)]
        cuts.append(cuts[0] + TAU)
        for k in range(count):
            if r0 > 1.6 and k in (4, 13):
                continue  # kayıp taş: yerinde ot biter
            tone, color = dice.uniform(-0.10, 0.08), "stone" if dice.random() < 0.8 else "marble"
            tone -= 0.27 * (color == "marble")
            speck = lambda v, t, w, tone=tone: 0.46 + tone + 0.05 * sin(v.x * 23 + v.y * 9) * sin(v.y * 19) - 0.24 * (v.z < 0.014) + 0.04 * (w.z < 0.97)
            p.add(_cobble(r0, r1, cuts[k], cuts[k + 1], dice, dice.uniform(0.020, 0.026)), color, "matte", tones=speck)
            if dice.random() < 0.22:  # çatlak
                a, r = (cuts[k] + cuts[k + 1]) / 2, (r0 + r1) / 2
                x, y, turn = cos(a) * r, sin(a) * r, dice.uniform(0, pi)
                line = [(x + cos(turn) * t * 0.17 + dice.uniform(-0.016, 0.016), y + sin(turn) * t * 0.17 + dice.uniform(-0.016, 0.016)) for t in (-1, -0.45, 0.1, 0.6, 1)]
                p.add(_stroke(line, 0.0085, 0.0315, 0.004), "black", "matte", tones=_even(0.42))
    # Değirmen taşı: ortası delik, yüzünde un oyukları
    sides = 72
    rows = [0.115, 0.135, 0.17, 0.27, 0.38, 0.50, 0.600, 0.628, 0.640]

    def high(r, a):
        k = round(a / TAU * sides) % 9
        dent = 0.0085 * (0.16 < r < 0.61) * (k == round(3 * (r - 0.17) / 0.45) + 2)
        return {0.115: 0.004, 0.640: 0.014, 0.628: 0.026}.get(r, 0.0285) - dent
    p.add(_disc(rows, sides, high, -0.012), "marble", "matte", tones=lambda v, t, w: 0.30 + 0.04 * sin(v.x * 31) * sin(v.y * 27) - 0.14 * (v.z < 0.0245))
    p.add(_disc([0.0, 0.116], 24, lambda r, a: 0.005), "black", "matte", tones=_even(0.30))
    p.add(ring(0.128, 0.0125, (0, 0, 0.0165), 28, tube_sides=6), "iron", tones=lambda v, t, w: 0.44 + 0.22 * w.z)
    for s in (0, 1, 2, 3):  # demir göbeğin dört kanadı
        p.add(placed(_paint([(0.112, -0.030), (0.215, -0.050), (0.215, 0.050), (0.112, 0.030)], 0.0305, 0.006), rot=(0, 0, HALF * s + 0.4)), "iron", tones=_even(0.50))
        p.add(orb((0.012, 0.012, 0.004), (cos(HALF * s + 0.4) * 0.185, sin(HALF * s + 0.4) * 0.185, 0.0300), 7, 3), "iron", tones=_even(0.66))
    # Taş aralarında ot, birkaç papatya
    def tuft(x, y, size, blooms):
        for k in range(6):
            a, lean = TAU * k / 6 + dice.uniform(-0.4, 0.4), dice.uniform(0.9, 1.25)
            blade = placed(leaf(size * dice.uniform(0.8, 1.2), 0.026, 0.002, 0.010, 0.0, 3), (x + cos(a) * 0.010, y + sin(a) * 0.010, 0.002), (0, lean, a))
            p.add(blade, "green", "matte", tones=lambda v, t, w, d=dice.uniform(-0.08, 0.08): 0.34 + d + 4.0 * min(v.z, 0.05))
        for k in range(blooms):
            a = dice.uniform(0, TAU)
            cx, cy = x + cos(a) * 0.045, y + sin(a) * 0.045
            for q in range(6):
                p.add(placed(orb((0.0125, 0.0065, 0.0022), (0.0145, 0, 0), 6, 3), (cx, cy, 0.0285), (0, 0, TAU * q / 6)), "white", "matte", tones=_even(0.56))
            p.add(orb((0.0085, 0.0085, 0.005), (cx, cy, 0.0305), 7, 3), "yellow", "matte", tones=_even(0.50))
    for k in range(20):
        r, a = (0.672, 1.17, 1.69, 2.235)[k % 4], k * 2.39996
        tuft(cos(a) * r, sin(a) * r, 0.050, 1 if k % 3 == 0 else 0)
    return finish([p], reach=0.05)


# --- Kazan dairesi ve saat kulesi: dişli kapak ---

def gear_plate():
    p, dice = Piece("floor_gear_plate", smooth=32), random.Random(5)
    teeth, per = 18, 8
    sides = teeth * per
    shape_of = [1.0, 1.0, 1.0, 0.55, 0.0, 0.0, 0.0, 0.55]

    def rim(k, r, grow=0.17):
        return r + grow * shape_of[k % per]
    rows, z = [], [-0.006, 0.0150, 0.0210, 0.0210]
    for j, (r, grow) in enumerate(((1.640, 0.170), (1.636, 0.166), (1.618, 0.160), (1.430, 0.0))):
        rows += [(cos(TAU * (k + 0.5) / sides) * rim(k, r, grow), sin(TAU * (k + 0.5) / sides) * rim(k, r, grow), z[j]) for k in range(sides)]
    faces = [[j * sides + k, j * sides + (k + 1) % sides, (j + 1) * sides + (k + 1) % sides, (j + 1) * sides + k] for j in range(3) for k in range(sides)]
    rust = lambda v: max(0.0, sin(v.x * 3.1 + 0.6) * sin(v.y * 2.7 + 1.9) - 0.45)
    metal = lambda v, t, w: 0.50 + 0.05 * sin(v.x * 9) * sin(v.y * 8) - 0.22 * rust(v) + 0.18 * (abs(w.z) < 0.9 and w.z > 0.2) - 0.18 * (v.z < 0.0)
    p.add(_flat(rows, faces), "iron", tones=metal)
    for k in range(teeth):
        a = TAU * (k * per + 1.5) / sides
        p.add(turned([(0.036, 0.018), (0.036, 0.0235), (0.028, 0.0275), (0.0, 0.0290)][::-1], 9, (cos(a) * 1.655, sin(a) * 1.655, 0)), "gold", tones=lambda v, t, w: 0.42 + 0.20 * w.z)
    # Pirinç kuşak ve göbek
    p.add(_disc([1.330, 1.336, 1.346, 1.404, 1.414, 1.420], 96, lambda r, a: {1.330: 0.012, 1.336: 0.0225, 1.420: 0.012, 1.414: 0.0225}.get(r, 0.0255)), "gold", tones=lambda v, t, w: 0.44 + 0.14 * w.z + 0.05 * sin(atan2(v.y, v.x) * 7))
    # Sekiz dilim: baklava dişli sac, aralarında çerçeve
    p.add(_disc([0.50, 0.90, 1.34], 96, lambda r, a: 0.0120), "iron", tones=lambda v, t, w: 0.36 + 0.05 * sin(v.x * 7 + 2) * sin(v.y * 6) - 0.16 * rust(v))
    for s in range(8):
        a = TAU * s / 8
        bar = [(0.52, -0.045), (1.34, -0.045), (1.34, 0.045), (0.52, 0.045)]
        p.add(placed(_paint(bar, 0.0200, 0.009), rot=(0, 0, a)), "iron", tones=lambda v, t, w: 0.52 + 0.04 * sin(v.x * 9))
        for r in (0.66, 0.93, 1.20):
            p.add(orb((0.018, 0.018, 0.0065), (cos(a) * r, sin(a) * r, 0.0200), 8, 3), "gold", tones=lambda v, t, w: 0.40 + 0.24 * w.z)
        mid = a + TAU / 16
        for i in range(9):
            for j in range(9):
                r, off = 0.60 + 0.088 * i, (j - 4) * 0.088 + (0.044 if i % 2 else 0.0)
                spot = Vector((r, off, 0))
                if not 0.575 < spot.length < 1.285 or abs(off) > r * 0.414 - 0.095:
                    continue
                turn = (0.785 if (i + j) % 2 else -0.785)
                p.add(placed(placed(orb((0.034, 0.0105, 0.0065), (0, 0, 0), 6, 2), (r, off, 0.0125), (0, 0, turn)), rot=(0, 0, mid)), "iron", tones=lambda v, t, w: 0.52 + 0.22 * w.z)
    hub = lambda r, a: {0.525: 0.010, 0.515: 0.0210, 0.500: 0.0250, 0.430: 0.0250, 0.422: 0.0205}.get(r, 0.0200)
    p.add(_disc([0.0, 0.20, 0.422, 0.430, 0.500, 0.515, 0.525], 72, hub), "gold", tones=lambda v, t, w: 0.42 + 0.10 * w.z + 0.05 * sin(atan2(v.y, v.x) * 5) - 0.10 * (hypot(v.x, v.y) < 0.424))
    for k in range(12):  # göbek saat kadranıdır
        a, long = TAU * k / 12, 0.085 if k % 3 == 0 else 0.050
        p.add(_stroke([(cos(a) * (0.400 - long), sin(a) * (0.400 - long)), (cos(a) * 0.400, sin(a) * 0.400)], 0.026 if k % 3 == 0 else 0.015, 0.0220, 0.004), "black", "matte", tones=_even(0.40))
    for a, long, wide, high in ((2.35, 0.215, 0.030, 0.0236), (0.62, 0.315, 0.022, 0.0252)):
        hand = [(-0.055, -wide * 0.5), (long * 0.72, -wide * 0.5), (long * 0.72, -wide * 1.35), (long, 0), (long * 0.72, wide * 1.35), (long * 0.72, wide * 0.5), (-0.055, wide * 0.5)]
        p.add(placed(_paint(hand, high, 0.004), rot=(0, 0, a)), "black", "matte", tones=_even(0.46))
    p.add(turned([(0.0, 0.0300), (0.022, 0.0290), (0.032, 0.0255), (0.032, 0.018)], 12), "copper", tones=lambda v, t, w: 0.44 + 0.2 * w.z)
    for s in (0.0, pi):  # kaldırma halkaları, yuvasında yatık
        x, y = cos(s + TAU / 16) * 1.02, sin(s + TAU / 16) * 1.02
        p.add(placed(ring(0.070, 0.0085, (0, 0, 0), 20, tube_sides=6), (x, y, 0.0215)), "copper", tones=lambda v, t, w: 0.44 + 0.2 * w.z)
    return finish([p], reach=0.05)


# --- Atölye: boya örtüsü ---

def _wrinkle(x, y):
    """Örtünün yerden yüksekliği: birkaç uzun kırışık."""
    z = 0.0055
    for turn, off, wide, tall in ((0.50, 0.32, 0.060, 0.0185), (0.62, -0.74, 0.055, 0.0165), (2.30, 0.95, 0.060, 0.0170), (1.30, -1.35, 0.050, 0.0150), (2.75, -0.25, 0.055, 0.0120)):
        d = x * cos(turn) + y * sin(turn) - off + 0.05 * sin((x * -sin(turn) + y * cos(turn)) * 2.4)
        z += tall / (1 + (d / wide) ** 2) * (0.55 + 0.45 * sin((x * -sin(turn) + y * cos(turn)) * 1.7 + off * 5))
    return z + 0.0014 * sin(x * 6) * sin(y * 7)


def drop_cloth():
    p, dice = Piece("floor_drop_cloth", smooth=60), random.Random(12)
    wide, deep, nx, ny = 2.05, 1.35, 82, 54
    def lay(u, v):
        x = u * wide + 0.020 * sin(v * 5 + 1) * abs(u) ** 6 + 0.010 * sin(v * 13) * abs(u) ** 8
        y = v * deep + 0.022 * sin(u * 6) * abs(v) ** 6 + 0.010 * sin(u * 17) * abs(v) ** 8
        return x, y, _wrinkle(x, y)
    us, vs = [2 * i / nx - 1 for i in range(nx + 1)], [2 * j / ny - 1 for j in range(ny + 1)]
    verts = [lay(u, v) for v in vs for u in us]
    n = nx + 1
    faces = [[j * n + i, j * n + i + 1, j * n + n + i + 1, j * n + n + i] for j in range(ny) for i in range(nx)]
    p.add(_flat(verts, faces), "cream", "matte", tones=lambda v, t, w: 0.37 + 0.13 * min((v.z - 0.008) / 0.012, 1.0) + 0.55 * (w.x - w.y) * 0.7 - 0.30 * (1 - min(abs(w.z), 1.0)) + 0.03 * sin(v.x * 4) * sin(v.y * 5))
    # Kenar dikişi
    for line in ([(u, -0.968) for u in us], [(u, 0.968) for u in us], [(-0.980, v) for v in vs], [(0.980, v) for v in vs]):
        for a, b in zip(line[::2], line[1::2]):
            q, w = lay(*a), lay(a[0] + (b[0] - a[0]) * 0.55, a[1] + (b[1] - a[1]) * 0.55)
            long = Vector((w[0] - q[0], w[1] - q[1], 0)).normalized()
            side = Vector((-long.y, long.x, 0)) * 0.0045
            p.add(_flat([Vector(q) + side + Vector((0, 0, 0.0040)), Vector(q) - side + Vector((0, 0, 0.0040)), Vector(w) - side + Vector((0, 0, 0.0040)), Vector(w) + side + Vector((0, 0, 0.0040))], [[0, 1, 2, 3]]), "wood", "matte", tones=_even(0.42))
    # Boya lekeleri: şekil örtünün kırışığına oturur
    def over(shape, lift=0.0):
        return [Vector((v.x, v.y, _wrinkle(v.x, v.y) + v.z + lift)) for v in shape[0]], shape[1]

    def blot(x, y, size, color, seed, tone=0.46):
        rough = random.Random(seed)
        lobes = [(TAU * (k + rough.uniform(-0.3, 0.3)) / 9, rough.uniform(0.12, 0.42), rough.uniform(9, 16)) for k in range(9)]
        line = []
        for k in range(72):
            a = TAU * k / 72
            r = size * (0.66 + 0.05 * sin(a * 3 + seed) + sum(tall * max(cos(a - way_), 0.0) ** (sharp * 4) for way_, tall, sharp in lobes))
            line.append((cos(a) * r, sin(a) * r))
        shade = lambda v, t, w: tone + 0.12 * (w.z - 0.9)
        p.add(over(placed(_puff(line, 0.0022, 0.0022, loops=(1.0, 0.92, 0.70, 0.40, 0.18)), (x, y, 0))), color, "glaze", tones=shade)
        for way_, tall, _ in lobes[::2]:
            far = size * (1.05 + tall * 1.6)
            p.add(over(placed(orb((size * 0.10, size * 0.085, 0.004), (0, 0, 0), 9, 3), (x + cos(way_) * far, y + sin(way_) * far, 0.001), (0, 0, way_))), color, "glaze", tones=shade)
    blot(-1.32, 0.62, 0.235, "red", 3)
    blot(0.36, -0.86, 0.205, "blue", 4)
    blot(1.28, 0.70, 0.220, "yellow", 9, 0.42)
    blot(-0.62, -0.70, 0.125, "teal", 11)
    blot(0.58, 0.92, 0.100, "purple", 15)
    blot(-1.62, -0.92, 0.110, "yellow", 17, 0.42)
    for x, y, r, color in ((-0.86, 0.86, 0.150, "teal"), (-0.66, 0.66, 0.150, "purple")):  # kutunun dibinden kalan halka
        line = [(cos(TAU * k / 44) * r, sin(TAU * k / 44) * r) for k in range(42 if color == "teal" else 35)]
        shape = _stroke([(x + a, y + b) for a, b in line], 0.017, 0.0030, 0.002)
        p.add(over(shape, 0.0 if color == "teal" else STEP), color, "matte", tones=_even(0.48))
    # Boyaya basıp geçen kedi
    path = [Vector((0.42, -0.62)), Vector((0.20, -0.20)), Vector((-0.22, 0.12)), Vector((-0.30, 0.50)), Vector((0.06, 0.70)), Vector((0.34, 1.12))]
    walk = []
    for a, b, c, d in zip([path[0]] + path, path, path[1:], path[2:] + [path[-1]]):
        walk += [0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for t in (0.0, 0.34, 0.67)]
    for k, (a, b) in enumerate(zip(walk, walk[1:])):
        ahead = (b - a).normalized()
        side = Vector((-ahead.y, ahead.x)) * (0.042 if k % 2 else -0.042)
        turn = atan2(ahead.y, ahead.x)
        toes = [orb((0.030, 0.034, 0.0028), (0, 0, 0), 9, 3)] + [orb((0.0135, 0.0105, 0.0026), (0.041 - 0.006 * abs(t) ** 2, t * 0.0215, 0), 7, 3) for t in (-1.4, -0.5, 0.5, 1.4)]
        p.add(over(placed(joined(toes), (a.x + side.x, a.y + side.y, 0.0008), (0, 0, turn))), "blue", "matte", tones=_even(0.44 + 0.013 * k))
    # Unutulmuş fırça ve ucundan sürüklenen çizgi
    drag = [(-1.90 + 0.13 * k, -0.16 - 0.030 * k + 0.030 * sin(k * 1.1)) for k in range(7)]
    p.add(over(_stroke([(x + t * 0.08, y) for x, y in drag for t in (0, 1)], 0.062, 0.0030, 0.002)), "red", "glaze", tones=lambda v, t, w: 0.44 + 0.05 * sin(v.y * 160))
    put = lambda shape: placed(shape, (-1.02, -0.36, 0.0190), (0, 0, -0.35))
    p.add(put(placed(turned([(0.0, 0.0), (0.0085, 0.004), (0.0110, 0.04), (0.0085, 0.13), (0.0120, 0.21), (0.0145, 0.235)], 10), (0.330, 0, 0), (0, -HALF, 0))), "yellow", "glaze", tones=lambda v, t, w: 0.36 + 0.24 * w.z)
    p.add(put(placed(joined([orb((0.036, 0.034, 0.0105), (0.072, 0, 0), 10, 5)]), (0, 0, 0))), "steel", tones=lambda v, t, w: 0.44 + 0.24 * w.z)
    p.add(put(orb((0.060, 0.033, 0.0100), (0.010, 0, -0.001), 12, 5)), "red", "glaze", tones=lambda v, t, w: 0.40 + 0.14 * w.z + 0.05 * sin(v.y * 300))
    return finish([p], reach=0.06)


# --- Kiler ve süthane: tahta ızgara ---

def slats():
    p, dice = Piece("floor_slats", smooth=30), random.Random(31)
    count, each = 19, 0.178
    for y in (-0.86, 0.0, 0.86):
        p.add(placed(board(count * each - 0.05, 0.085, 0.013, dice, 6, 0.006, 0.003), (0, y, 0.0110)), "wood_dark", "matte", tones=_even(0.40))
    for k in range(count):
        x = (k - (count - 1) / 2) * each
        fresh = k in (5, 14)
        tone = dice.uniform(-0.09, 0.07) + (0.10 if fresh else 0.0)
        color = "wood_light" if fresh else ("wood", "wood", "wood_dark")[k % 3]
        lift = 0.10 if color == "wood_dark" else 0.0
        look = lambda v, t, w, tone=tone + lift: 0.46 + tone + 0.05 * sin(v.x * 150 + 3 * sin(v.y * 4)) * (w.z > 0.9) - 0.16 * (v.z < 0.018)
        turn, wide = HALF + dice.uniform(-0.012, 0.012), 0.142 + dice.uniform(-0.010, 0.010)
        if k == 11:  # kırık tahta: iki parçası da yerinde, ortası çentikli
            for s, long in ((1, 1.42), (-1, 0.62)):
                y = s * (1.10 - long / 2)
                p.add(placed(board(long, wide, 0.0145, dice, 5, 0.005, 0.004), (x + 0.004 * s, y, 0.0262), (0, 0, turn + 0.025 * s)), color, "matte", tones=look)
                q = y - s * (long / 2 - 0.012)
                spikes = [(-0.066, 0), (0.066, 0), (0.050, 0.030), (0.030, 0.012), (0.004, 0.070 + 0.02 * s), (-0.018, 0.022), (-0.040, 0.048), (-0.058, 0.010)]
                p.add(placed(_paint(spikes, 0.0235, 0.008), (x + 0.004 * s, q, 0), (0, 0, pi if s > 0 else 0)), "wood", "matte", tones=_even(0.62))
        else:
            p.add(placed(board(2.20 + dice.uniform(-0.05, 0.05), wide, 0.0145, dice, 8, 0.005, 0.004), (x, dice.uniform(-0.015, 0.015), 0.0262), (0, 0, turn)), color, "matte", tones=look)
        for y in (-0.86, 0.0, 0.86):
            for s in (-1, 1):
                p.add(turned([(0.0, 0.0284), (0.0070, 0.0278), (0.0092, 0.0258)], 7, (x + s * 0.038, y + dice.uniform(-0.012, 0.012), 0)), "iron", tones=lambda v, t, w: 0.44 + 0.18 * w.z)
    # Uçlardaki halat kulplar
    for s in (1, -1):
        x = s * (count * each / 2 - 0.02)
        line = [Vector((x - s * 0.02, -0.17, 0.018)), Vector((x + s * 0.055, -0.155, 0.015)), Vector((x + s * 0.098, -0.09, 0.0135)), Vector((x + s * 0.110, 0, 0.0135)), Vector((x + s * 0.098, 0.09, 0.0135)), Vector((x + s * 0.055, 0.155, 0.015)), Vector((x - s * 0.02, 0.17, 0.018))]
        p.add(tube(line, 0.0125, 7), "cream", "matte", tones=lambda v, t, w: 0.34 + 0.16 * w.z + 0.05 * sin(v.y * 190))
    return finish([p], reach=0.05)


# --- Şekerlemeci: döner lolipop minder ---

def sweet_mat():
    p, dice = Piece("floor_sweet_mat", smooth=50), random.Random(41)
    arms, per, turns = 10, 12, 1.15
    sides, rows = arms * per, [0.0] + [0.10 * k for k in range(1, 16)] + [1.56]
    colors = ["pink", "white", "red", "white", "yellow"]
    swirl = lambda r: turns * r
    verts, faces, dyes = [(0, 0, 0.022)], [], []
    for r in rows[1:]:
        for k in range(sides):
            a = TAU * k / sides + swirl(r)
            near = min((k % per) / per, 1 - (k % per) / per) * 2     # 0 kolun kenarında, 1 ortasında
            z = 0.0130 + 0.0105 * near ** 0.5 if r < 1.55 else 0.004
            verts.append((cos(a) * r, sin(a) * r, z))
    for k in range(sides):
        faces.append([0, 1 + k, 1 + (k + 1) % sides])
        dyes.append(colors[(k // per) % 5])
    for j in range(len(rows) - 2):
        a, b = 1 + j * sides, 1 + (j + 1) * sides
        for k in range(sides):
            m = (k + 1) % sides
            faces.append([a + k, b + k, b + m, a + m])
            dyes.append(colors[(k // per) % 5])
    p.add(_flat(verts, faces), dyes, "matte", tones=lambda v, t, w: 0.36 + 9.0 * max(v.z - 0.013, 0.0) + 0.07 * w.z)
    p.add(_puff([(cos(TAU * k / 28) * 0.17, sin(TAU * k / 28) * 0.17) for k in range(28)], 0.020, 0.008), "red", "matte", tones=lambda v, t, w: 0.38 + 0.12 * w.z)
    p.add(_puff(smooth_outline([(cos(TAU * k / 10 + HALF) * (0.105 if k % 2 == 0 else 0.050), sin(TAU * k / 10 + HALF) * (0.105 if k % 2 == 0 else 0.050)) for k in range(10)], 2), 0.023, 0.003, z=0.004), "yellow", "matte", tones=lambda v, t, w: 0.40 + 0.12 * w.z)
    # Krema kenar: iki renk lop, üstünde şeker serpintisi
    lobes = 24
    for k in range(lobes):
        a = TAU * k / lobes
        x, y = cos(a) * 1.665, sin(a) * 1.665
        p.add(placed(_puff([(cos(TAU * i / 20) * 0.150, sin(TAU * i / 20) * 0.222) for i in range(20)], 0.0105, 0.0125), (x, y, 0.0004 * (k % 2)), (0, 0, a)), ("cream", "pink")[k % 2], "matte", tones=lambda v, t, w: 0.36 + 0.16 * w.z + 2.0 * max(v.z - 0.010, 0))
        for i in range(4):
            q, r = dice.uniform(-0.075, 0.075), dice.uniform(-0.06, 0.09)
            spot = (x + cos(a) * r - sin(a) * q, y + sin(a) * r + cos(a) * q, 0.0225)
            p.add(placed(orb((0.020, 0.0068, 0.0048), (0, 0, 0), 6, 3), spot, (0, 0, dice.uniform(0, pi))), dice.choice(("red", "blue", "yellow", "green", "white")), "matte", tones=lambda v, t, w: 0.42 + 0.12 * w.z)
    return finish([p], reach=0.05)


def _pressed(make):
    parts = make()
    for p in parts:
        p.verts = [Vector((v.x, v.y, v.z * FLAT)) for v in p.verts]
    return parts


CATALOG = {"decor": {f"floor_{name}": (lambda make=make: _pressed(make)) for name, make in {
    "straw_mat": straw_mat, "drill_mat": drill_mat, "stone_ring": stone_ring, "gear_plate": gear_plate,
    "drop_cloth": drop_cloth, "slats": slats, "sweet_mat": sweet_mat}.items()}}
