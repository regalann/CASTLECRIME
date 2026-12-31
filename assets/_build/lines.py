"""Duvardan duvara gerili iplere dizilenler: çamaşırlar, havlular, flamalar, şekerler, notalar, ampuller ve ipin kendisi.

Başlangıç ipin ortasıdır, ip X boyunca uzanır; hepsi Z boyunca aşağı iner (en uzunu 0,8 m) ve iki yüzünden de görünür.
Kırmızı şatonun kumaşı, mor şatonun ipi olur (`visuals/materials/dyed.gdshaderinc`); şekerler kendi renginde kalır.
Esinti ve başı değen dev `visuals/ambience/hanging.gdshader` ile sallar.
"""
from math import cos, pi, sin

from clockworks import circle, plate
from gilding import HALF, Piece, Vector, box, curve, finish, joined, orb, placed, ring, tube, turned, wire
from joinery import heart
from music_room import smooth_outline

ROPE = 0.011
STEP = 0.5  # m, ipin bir parçası


def _cloth(v, tone, way):
    """Kumaş: kuytusu ve kıvrımı koyulan, kenarı parlamayan yüzey."""
    return 0.30 + 0.40 * tone


def _loop(closed_rows, sides):
    """Halkaları birleştirir, iki ucunu önden arkaya şeritle kapatır (kıvrılan ağızda da kendi üstüne binmez)."""
    verts, faces = [v for row in closed_rows for v in row], []
    for r in range(len(closed_rows) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            faces.append([r * sides + i, r * sides + j, (r + 1) * sides + j, (r + 1) * sides + i])
    for r in (0, len(closed_rows) - 1):
        faces += [[r * sides + k for k in dict.fromkeys((i, i + 1, sides - i - 1, (sides - i) % sides))] for i in range(sides // 2)]
    return verts, faces


def sack(p, rows, colors, sides=18, folds=(0.0, 1.0, 0.0), lift=0.0, mouths=(True, True), tones=_cloth):
    """İçi hafif dolu giysi parçası. rows: (x, y, z, yarı en, yarı kalınlık); kesit yolun gidişine diktir. colors: aralık
    başına renk. folds: aşağı indikçe büyüyen kıvrımın (boyu, sıklığı, kayması). mouths: içi görünen ağızlar.
    Ön yüzün (x, z) noktasındaki yerini veren işlevi döndürür."""
    colors = list(colors)
    way = [Vector((rows[min(k + 1, len(rows) - 1)][i] - rows[max(k - 1, 0)][i] for i in range(3))).normalized() for k in range(len(rows))]
    if mouths[0]:
        x, y, z, w, d = rows[0]
        rows, colors = [(*(Vector((x, y, z)) + way[0] * 0.045), w * 0.80, d * 0.55), (x, y, z, w * 0.90, d * 0.76)] + rows, ["black", colors[0]] + colors
        way = way[:1] * 2 + way
    if mouths[1]:
        x, y, z, w, d = rows[-1]
        rows, colors = rows + [(x, y, z, w * 0.93, d * 0.80), (*(Vector((x, y, z)) - way[-1] * 0.045), w * 0.84, d * 0.55)], colors + [colors[-1], "black"]
        way = way + way[-1:] * 2
    top, low = rows[0][2], rows[-1][2]
    bend = lambda x, z: folds[0] * min(max((top - z) / max(top - low, 1e-6), 0.0), 1.0) * sin(x * folds[1] + folds[2])
    loops = []
    for (x, y, z, w, d), go in zip(rows, way):
        side = Vector((-go.z, 0, go.x))
        ring_ = [Vector((x, y, z)) + side * cos(a) * w + Vector((0, sin(a) * d, 0)) for a in (2 * pi * i / sides for i in range(sides))]
        loops.append([v + Vector((0, bend(v.x, v.z), 0)) for v in ring_])
    shape = _loop(loops, sides)
    ends = [colors[0]] * (sides // 2) + [colors[-1]] * (sides // 2)
    p.add(shape, [c for c in colors for _ in range(sides)] + ends, "matte", lift, tones)

    def front(x, z, back=False):
        k = next((i for i in range(len(rows) - 1) if rows[i][2] >= z > rows[i + 1][2]), len(rows) - 2)
        a, b = rows[k], rows[k + 1]
        t = min(max((a[2] - z) / max(a[2] - b[2], 1e-6), 0.0), 1.0)
        cx, cy, _, w, d = (u + (v - u) * t for u, v in zip(a, b))
        q = max(1 - ((x - cx) / w) ** 2, 0.0) ** 0.5
        return cy + (d if back else -d) * q + bend(x, z)
    return front


def sheet(p, grid, colors, thick=0.010, lift=0.0, tones=_cloth):
    """Serili kumaş: grid[sıra][sütun] orta yüzün köşeleri. colors: sıra aralığı başına renk ya da (sıra, sütun) -> renk."""
    m, n = len(grid), len(grid[0])
    pick = colors if callable(colors) else lambda r, i: colors[r]
    out = []
    for r in range(m):
        for i in range(n):
            along = grid[r][min(i + 1, n - 1)] - grid[r][max(i - 1, 0)]
            down = grid[min(r + 1, m - 1)][i] - grid[max(r - 1, 0)][i]
            out.append(along.cross(down).normalized() * thick / 2)
    flat = [v for row in grid for v in row]
    verts, faces, paint, k = [v + o for v, o in zip(flat, out)] + [v - o for v, o in zip(flat, out)], [], [], m * n
    for r in range(m - 1):
        for i in range(n - 1):
            a, b = r * n + i, (r + 1) * n + i
            faces += [[a, b, b + 1, a + 1], [k + a, k + a + 1, k + b + 1, k + b]]
            paint += [pick(r, i)] * 2
    for i in range(n - 1):
        faces += [[i, i + 1, k + i + 1, k + i], [(m - 1) * n + i, k + (m - 1) * n + i, k + (m - 1) * n + i + 1, (m - 1) * n + i + 1]]
        paint += [pick(0, i), pick(m - 2, i)]
    for r in range(m - 1):
        a, b = r * n, (r + 1) * n
        faces += [[a, k + a, k + b, b], [a + n - 1, b + n - 1, k + b + n - 1, k + a + n - 1]]
        paint += [pick(r, 0), pick(r, n - 2)]
    p.add((verts, faces), paint, "matte", lift, tones)


def stuck(outline, front, thick=0.005, back=False, plain=False):
    """Kumaşın yüzüne dikilmiş yama: outline (x, z), front `sack`ın döndürdüğü yüz. plain: pahsız, az köşeli."""
    n, out = len(outline), 1 if back else -1
    cx, cz = (sum(q[k] for q in outline) / n for k in (0, 1))
    verts = []
    rows = ((1.0, -0.006), (1.0, thick)) if plain else ((1.0, -0.006), (1.0, thick * 0.6), (0.84, thick))
    for k, off in rows:
        verts += [Vector((x, front(x, z, back) + out * off, z)) for x, z in ((cx + (x - cx) * k, cz + (z - cz) * k) for x, z in outline)]
    verts += [Vector((cx, front(cx, cz, back) + out * thick, cz)), Vector((cx, front(cx, cz, back) - out * 0.006, cz))]
    faces = [[r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i] for r in range(len(rows) - 1) for i in range(n)]
    m = len(rows) * n
    faces += [[m - n + i, m - n + (i + 1) % n, m] for i in range(n)] + [[i, (i + 1) % n, m + 1] for i in range(n)]
    return verts, faces


def peg(p, x, thick=0.016, lean=0.0):
    """İpi ve kumaşı tutan mandal; thick: arasındakinin yarı kalınlığı."""
    for s in (-1, 1):
        bar = [(-0.0105, -0.050), (0.0105, -0.050), (0.0120, -0.010), (0.0120, 0.040), (0.0085, 0.050), (-0.0085, 0.050), (-0.0120, 0.040), (-0.0120, -0.010)]
        p.add(placed(plate(bar, 0.011, 0.0035), (x, s * (thick - 0.002), 0.004), (s * 0.10, lean * s, 0 if s < 0 else pi)), "wood_light", "matte", lift=0.12)
    p.add(placed(ring(0.0095, 0.0032, (0, 0, 0), 7, (0, HALF, 0), 3), (x, 0, 0.026)), "steel", "matte", lift=0.05)


def _button(p, at, r=0.0125, color="yellow"):
    p.add(placed(turned([(0, 0), (r, 0), (r, 0.004), (r * 0.72, 0.0065), (0, 0.0050)], 9), at, (HALF, 0, 0)), color, "glaze", lift=0.06)


# --- Çamaşırlar ---

def draw_shirt(p):
    body = [(0, 0, -0.022, 0.092, 0.030), (0, 0, -0.034, 0.150, 0.034), (0, 0, -0.055, 0.205, 0.036), (0, 0, -0.105, 0.222, 0.042)]
    body += [(0, 0, -0.105 - 0.0595 * k, 0.214 + 0.003 * k, 0.044 + 0.001 * k) for k in range(1, 10)]
    front = sack(p, body, ["white"] * 3 + ["red" if k % 2 else "white" for k in range(9)], 16, (0.026, 21.0, 0.0))
    p.add(ring(0.092, 0.0105, (0, 0, -0.022), 14, tube_sides=5, squash=(1.0, 0.36)), "red", "matte", lift=0.02, tones=_cloth)
    for s in (-1, 1):
        arm = curve([(s * 0.172, 0, -0.082), (s * 0.262, -0.006 * s, -0.150), (s * 0.318, 0.010 * s, -0.262), (s * 0.326, 0.026 * s, -0.372)], 3)
        wide = [0.052 + 0.016 * min(k / 3, 1.0) - 0.004 * max(k - 3, 0) / 6 for k in range(len(arm))]
        rows = [(*q, w, 0.031) for q, w in zip(arm, wide)]
        sack(p, rows, ["white", "white", "white", "red", "white", "red", "white", "red", "red"], 9, mouths=(False, True))
    p.add(stuck(heart(0.036, (0.105, -0.180), 14), front), "yellow", "matte", lift=0.04)


def shirt():
    """Çizgili denizci fanilası; göğsünde kalp."""
    p = Piece("line_shirt", smooth=70)
    draw_shirt(p)
    for x in (-0.158, 0.158):
        peg(p, x, 0.034)
    return finish([p], floor=False, reach=0.07)


def long_johns():
    """Paçalı uzun don: dizi yamalı, arkası düğmeli kapaklı."""
    p = Piece("line_long_johns", smooth=70)
    front = sack(p, [(0, 0, 0.004, 0.158, 0.026), (0, 0, -0.050, 0.166, 0.036), (0, 0, -0.140, 0.178, 0.050), (0, 0, -0.230, 0.188, 0.056), (0, 0, -0.300, 0.184, 0.052), (0, 0, -0.335, 0.150, 0.036)],
                 ["white"] + ["red"] * 4, 16, mouths=(True, False))
    legs = []
    for s in (-1, 1):
        kick = 0.030 * s
        rows = [(s * 0.086, 0, -0.262, 0.066, 0.030), (s * 0.092, kick * 0.1, -0.312, 0.083, 0.044), (s * 0.095, kick * 0.2, -0.360, 0.086, 0.050), (s * 0.099, kick * 0.5, -0.460, 0.079, 0.047), (s * 0.102, kick * 0.8, -0.560, 0.073, 0.043),
                (s * 0.104, kick, -0.655, 0.068, 0.040), (s * 0.104, kick, -0.662, 0.076, 0.046), (s * 0.105, kick * 1.1, -0.700, 0.076, 0.046), (s * 0.106, kick * 1.2, -0.735, 0.072, 0.044)]
        legs.append(sack(p, rows, ["red"] * 6 + ["white"] * 2, 11, mouths=(False, True)))
    p.add(stuck([(0.062, -0.418), (0.140, -0.424), (0.142, -0.505), (0.058, -0.500)], legs[1], 0.006), "yellow", "matte", lift=0.02)
    for x, z, a in ((0.062, -0.440, 0), (0.060, -0.478, 0), (0.140, -0.444, 0), (0.142, -0.484, 0), (0.086, -0.419, HALF), (0.118, -0.421, HALF), (0.082, -0.502, HALF), (0.118, -0.504, HALF)):  # dikişleri
        d = Vector((cos(a), 0, sin(a))) * 0.011
        ends = [Vector((x, 0, z)) - d, Vector((x, 0, z)) + d]
        p.add(tube([(q.x, legs[1](q.x, q.z) - 0.007, q.z) for q in ends], 0.0026, 4), "wood_dark", "matte")
    for k in range(3):
        _button(p, (0, front(0, -0.085 - 0.062 * k) - 0.001, -0.085 - 0.062 * k))
    p.add(stuck([(-0.108, -0.135), (-0.108, -0.262), (-0.080, -0.286), (0.080, -0.286), (0.108, -0.262), (0.108, -0.135), (0, -0.128)], front, 0.008, True), "red", "matte", lift=0.10, tones=_cloth)
    for x in (-0.078, 0.078):
        p.add(placed(turned([(0, 0), (0.0125, 0), (0.0125, 0.004), (0.009, 0.0065), (0, 0.0050)], 9), (x, front(x, -0.160, True) + 0.007, -0.160), (-HALF, 0, 0)), "yellow", "glaze", lift=0.06)
    for x in (-0.115, 0.115):
        peg(p, x, 0.026)
    return finish([p], floor=False, reach=0.07)


def socks():
    """Birbirini tutmayan iki çorap; birinin burnu delik."""
    p = Piece("line_socks", smooth=70)
    for s, base, trim in ((-1, "white", "red"), (1, "purple", "white")):
        x = s * 0.115 - 0.030
        path = curve([(x, 0, 0.004), (x, 0.004 * s, -0.090), (x, 0.010 * s, -0.195), (x + 0.012, 0.010 * s, -0.268), (x + 0.064, 0.006 * s, -0.312), (x + 0.120, 0, -0.318)], 3)
        wide = [0.048, 0.048, 0.047, 0.046, 0.046, 0.046, 0.046, 0.046, 0.048, 0.052, 0.056, 0.055, 0.050, 0.047, 0.044, 0.028]
        deep = [0.022] + [0.030] * 13 + [0.028, 0.018]
        paint = [trim, trim, base, trim, base, trim, base, base, base, trim, trim, base, base, trim, trim]
        sack(p, [(*q, w, d) for q, w, d in zip(path, wide, deep)], paint, 11, mouths=(True, False))
        if s < 0:
            p.add(orb((0.014, 0.004, 0.012), (x + 0.106, -0.028, -0.312), 9, 4), "black", "matte", tones=lambda v, t, w: 0.2)
            p.add(ring(0.0135, 0.0028, (x + 0.106, -0.0295, -0.312), 9, (HALF, 0, 0.12), 4, (1.0, 0.86)), "red", "matte", lift=0.12)
        else:
            face = lambda u, z, back=False: -0.030
            p.add(stuck(heart(0.026, (x + 0.002, -0.118), 12), face, 0.007), "yellow", "matte", lift=0.04)
        peg(p, x, 0.024)
    return finish([p], floor=False, reach=0.06)


def draw_drawers(p):
    rows = [(0, 0, 0.004, 0.262, 0.028), (0, 0, -0.046, 0.268, 0.040), (0, 0, -0.054, 0.276, 0.050), (0, 0, -0.130, 0.304, 0.066), (0, 0, -0.210, 0.322, 0.070), (0, 0, -0.272, 0.318, 0.062), (0, 0, -0.300, 0.270, 0.040)]
    front = sack(p, rows, ["red"] * 2 + ["white"] * 4, 20, mouths=(True, False))
    legs = []
    for s in (-1, 1):
        rows = [(s * 0.158, 0, -0.232, 0.150, 0.054), (s * 0.166, 0, -0.310, 0.155, 0.064), (s * 0.172, 0.006 * s, -0.388, 0.158, 0.066), (s * 0.174, 0.008 * s, -0.396, 0.163, 0.071), (s * 0.175, 0.008 * s, -0.425, 0.163, 0.071)]
        legs.append(sack(p, rows, ["white", "white", "red", "red"], 14, mouths=(False, True)))
    for x, z in ((-0.185, -0.115), (0.0, -0.150), (0.185, -0.115), (-0.105, -0.215), (0.105, -0.215), (-0.245, -0.225), (0.245, -0.225)):
        for back in (False, True):
            p.add(stuck(heart(0.026, (x, z), 10), front, 0.005, back, True), "red", "matte", lift=0.02)
    for s, x, z in ((-1, -0.165, -0.330), (1, 0.165, -0.330)):
        for back in (False, True):
            p.add(stuck(heart(0.026, (x, z), 10), legs[(s + 1) // 2], 0.005, back, True), "red", "matte", lift=0.02)


def drawers():
    """Ev sahibinin kalpli kocaman donu."""
    p = Piece("line_drawers", smooth=70)
    draw_drawers(p)
    for x in (-0.205, 0.205):
        peg(p, x, 0.028)
    return finish([p], floor=False, reach=0.08)


def draw_nightcap(p):
    path = curve([(0, 0, -0.040), (0.004, 0, -0.140), (0.020, 0.004, -0.245), (0.058, 0.010, -0.340), (0.118, 0.012, -0.405), (0.168, 0.010, -0.470)], 2)
    wide = [0.136, 0.132, 0.124, 0.110, 0.094, 0.078, 0.062, 0.048, 0.036, 0.026, 0.016]
    sack(p, [(*q, w, w * 0.40 + 0.006) for q, w in zip(path, wide)], ["red" if k % 2 else "white" for k in range(10)], 18, mouths=(False, False))
    fluff = lambda a, q, z, k: (q * (1 + 0.035 * sin(a * 9 + k * 2.1)), z + 0.005 * sin(a * 7 + k))
    p.add(turned([(0.118, 0.004), (0.146, 0.002), (0.162, -0.022), (0.158, -0.052), (0.136, -0.070), (0.110, -0.066)], 20, squash=(1.0, 0.36), wave=fluff), "white", "matte", lift=0.06, tones=_cloth)
    tuft = lambda a, q, z, k: (q * (1 + 0.09 * sin(a * 5 + k * 2.4)), z)
    p.add(turned([(0, 0.044), (0.026, 0.036), (0.043, 0.014), (0.045, -0.012), (0.030, -0.034), (0, -0.044)], 12, (0.182, 0.010, -0.505), wave=tuft), "white", "matte", lift=0.08, tones=_cloth)


def nightcap():
    """Ev sahibinin ponponlu gece takkesi."""
    p = Piece("line_nightcap", smooth=70)
    draw_nightcap(p)
    for x in (-0.100, 0.100):
        peg(p, x, 0.036)
    return finish([p], floor=False, reach=0.07)


def teddy():
    """Yıkanıp kulaklarından asılmış oyuncak ayı."""
    p = Piece("line_teddy", smooth=70)
    fur = lambda v, t, w: 0.30 + 0.40 * t
    p.add(orb((0.112, 0.088, 0.100), (0, 0, -0.158), 13, 8), "wood_light", "matte", tones=fur)
    for s in (-1, 1):
        p.add(tube([(s * 0.066, 0, -0.098), (s * 0.086, 0, -0.058), (s * 0.096, 0, -0.018), (s * 0.098, 0, 0.006)], [0.036, 0.046, 0.034, 0.016], 8, 0.52), "wood_light", "matte", tones=fur)
        p.add(orb((0.024, 0.008, 0.028), (s * 0.087, -0.019, -0.056), 9, 5), "cream", "matte", lift=0.02)
        p.add(tube([(s * 0.062, 0, -0.290), (s * 0.112, -0.010, -0.340), (s * 0.128, -0.016, -0.415), (s * 0.126, -0.018, -0.440)], [0.034, 0.037, 0.037, 0.020], 8), "wood_light", "matte", tones=fur)
        p.add(tube([(s * 0.046, 0, -0.430), (s * 0.060, -0.004, -0.500), (s * 0.066, -0.012, -0.560)], [0.042, 0.044, 0.040], 8), "wood_light", "matte", tones=fur)
        p.add(orb((0.040, 0.056, 0.036), (s * 0.068, -0.030, -0.574), 9, 6), "wood_light", "matte", tones=fur)
        p.add(orb((0.027, 0.010, 0.024), (s * 0.068, -0.080, -0.574), 9, 5), "cream", "matte", lift=0.02)
        p.add(wire([(s * 0.026, -0.081, -0.146), (s * 0.040, -0.0855, -0.136), (s * 0.055, -0.076, -0.146)], 0.0042, 5, 3), "black", "glaze")  # mutlu, kapalı göz
        p.add(orb((0.018, 0.006, 0.012), (s * 0.066, -0.0665, -0.182), 8, 4), "pink", "matte", lift=0.02)
    p.add(orb((0.094, 0.080, 0.122), (0, 0, -0.360), 13, 8), "wood_light", "matte", tones=fur)
    p.add(orb((0.066, 0.030, 0.088), (0, -0.057, -0.368), 11, 6), "cream", "matte", lift=0.02, tones=fur)
    p.add(orb((0.046, 0.030, 0.034), (0, -0.080, -0.188), 9, 6), "cream", "matte", lift=0.02, tones=fur)
    p.add(orb((0.016, 0.010, 0.011), (0, -0.1085, -0.172), 8, 5), "black", "glaze", lift=0.04)
    p.add(wire([(-0.016, -0.1075, -0.198), (0, -0.1110, -0.206), (0.016, -0.1075, -0.198)], 0.0030, 4, 3), "black", "glaze")
    p.add(placed(plate(heart(0.024, n=12), 0.010, 0.003), (0.026, -0.080, -0.345), (0, 0, 0.35)), "red", "matte", lift=0.02)
    band = ring(0.066, 0.013, (0, 0, -0.256), 12, tube_sides=5, squash=(1.0, 0.86))
    p.add(band, "red", "matte", lift=0.02, tones=_cloth)
    for s in (-1, 1):  # fiyongu
        p.add(placed(turned([(0, 0), (0.016, 0.010), (0.025, 0.036), (0.019, 0.052), (0, 0.056)], 9, squash=(1, 0.5)), (0, -0.066, -0.262), (0, s * HALF, 0)), "red", "matte", lift=0.04)
    p.add(orb(0.0125, (0, -0.072, -0.262), 8, 5), "red", "matte", lift=0.12)
    for s in (-1, 1):
        peg(p, s * 0.098, 0.020, 0.05)
    return finish([p], floor=False, reach=0.07)


def _drape(wide, front, back, rows, amp, freq, slip=0.0, cols=9, taper=1.0):
    """İpin üstünden aşağı sarkan kumaşın ızgarası: önde `front`, arkada `back` metre. rows: öndeki sıraların payı (0-1)."""
    lay = ROPE + 0.006
    line = [(-lay, -front * t) for t in rows[::-1]] + [(-lay * 0.72, lay * 0.70), (0, lay), (lay * 0.72, lay * 0.70)] + [(lay, -back * t) for t in rows]
    grid = []
    for y, z in line:
        deep = max(-z, 0.0)
        half = wide / 2 * (1 + (taper - 1) * deep / front)
        grid.append([Vector((u * half, y + (1 if y >= 0 else -1) * 0.12 * deep * 0.4 + amp * (deep / front) * sin(u * freq + slip + deep * 3), z)) for u in (2 * i / (cols - 1) - 1 for i in range(cols))])
    return grid[::-1]


ROWS = (0.0, 0.16, 0.34, 0.52, 0.68, 0.76, 0.84, 0.92, 1.0)


def _bands(cloth, trim):
    """`_drape` sıralarının renkleri: iki ucunda ikişer şerit."""
    half = [cloth, cloth, cloth, cloth, trim, cloth, trim, cloth]
    return half[::-1] + [cloth] * 4 + half


def _fringe(p, grid, color, count=8):
    """Havlunun iki ucundaki saçak."""
    for row in (grid[0], grid[-1]):
        for k in range(count):
            at = k / (count - 1) * (len(row) - 1)
            i = min(int(at), len(row) - 2)
            q = row[i].lerp(row[i + 1], at - i)
            p.add(tube([(q.x * 0.985, q.y, q.z + 0.004), (q.x * 0.985, q.y, q.z - 0.030)], [0.0065, 0.0095], 5), color, "matte", lift=0.04)


def ghost_sheet():
    """Kuruyan çarşaf; birisi göz delikleri açmış."""
    p = Piece("line_sheet", smooth=70)
    grid = _drape(0.60, 0.54, 0.46, ROWS, 0.030, 6.2, cols=11)
    sheet(p, grid, _bands("white", "red"), 0.010, 0.02)
    m = len(ROWS)
    rows = grid[-m:]  # öndeki yüz, üstten alta

    def at(x, z):
        k = next(i for i in range(m - 1) if rows[i + 1][0].z <= z)
        t = (rows[k][0].z - z) / (rows[k][0].z - rows[k + 1][0].z)
        u = (x / 0.60 + 0.5) * 10
        i = min(int(u), 9)
        return rows[k][i].lerp(rows[k][i + 1], u - i).lerp(rows[k + 1][i].lerp(rows[k + 1][i + 1], u - i), t).y
    face = lambda x, z, back=False: at(x, z) - 0.005
    for s in (-1, 1):
        p.add(stuck([(s * 0.085 + 0.030 * cos(a), -0.150 + 0.042 * sin(a)) for a in (2 * pi * k / 14 for k in range(14))], face, 0.003), "black", "matte", tones=lambda v, t, w: 0.22)
        p.add(stuck(circle(0.024, 10, (s * 0.155, -0.215), 0.62), face, 0.003), "pink", "matte", lift=0.02)
    p.add(stuck(circle(0.024, 12, (0, -0.232), 1.15), face, 0.003), "black", "matte", tones=lambda v, t, w: 0.22)
    for x in (-0.245, 0.245):
        peg(p, x, 0.026)
    return finish([p], floor=False, reach=0.08)


# --- Havlular ---

def towel():
    """Ördekli banyo havlusu."""
    p = Piece("line_towel", smooth=70)
    grid = _drape(0.42, 0.50, 0.40, ROWS, 0.020, 5.0, 0.8)
    sheet(p, grid, _bands("white", "red"), 0.014, 0.02)
    _fringe(p, grid, "red")
    y = min(v.y for v in grid[3 - len(ROWS)]) - 0.006
    duck = smooth_outline([(-0.075, -0.250), (-0.060, -0.285), (0.000, -0.300), (0.055, -0.285), (0.080, -0.235), (0.050, -0.238), (0.010, -0.232), (0.004, -0.205), (0.010, -0.170), (-0.020, -0.145), (-0.055, -0.160), (-0.060, -0.195), (-0.040, -0.222)], 2)
    p.add(plate(duck, 0.010, 0.004, (0, y + 0.012, 0), centre=(0, -0.24)), "yellow", "matte", lift=0.04)
    p.add(plate(smooth_outline([(-0.055, -0.172), (-0.092, -0.182), (-0.088, -0.196), (-0.055, -0.194)], 2), 0.012, 0.004, (0, y + 0.012, 0), centre=(-0.07, -0.186)), "orange", "matte")
    p.add(orb((0.0055, 0.003, 0.0075), (-0.034, y + 0.0015, -0.172), 7, 4), "black", "glaze")
    p.add(wire([(0.004, y + 0.002, -0.255), (0.024, y + 0.001, -0.270), (0.048, y + 0.002, -0.252)], 0.0030, 4, 3), "orange", "matte")
    for x in (-0.160, 0.160):
        peg(p, x, 0.028)
    return finish([p], floor=False, reach=0.07)


def towel_long():
    """Uzun, koyu havlu."""
    p = Piece("line_towel_long", smooth=70)
    grid = _drape(0.44, 0.68, 0.50, ROWS, 0.026, 5.6, 2.2)
    sheet(p, grid, _bands("red", "white"), 0.014, 0.0)
    _fringe(p, grid, "white")
    for x in (-0.170, 0.170):
        peg(p, x, 0.028)
    return finish([p], floor=False, reach=0.07)


# --- Flamalar ---

def _star(r, inner=0.48, n=5, at=(0, 0)):
    return [(at[0] + sin(pi * k / n) * r * (inner if k % 2 else 1.0), at[1] + cos(pi * k / n) * r * (inner if k % 2 else 1.0)) for k in range(2 * n)]


def _crown(at=(0, 0)):
    return [(at[0] + x, at[1] + z) for x, z in ((-0.042, -0.026), (0.042, -0.026), (0.050, 0.030), (0.024, 0.006), (0.0, 0.040), (-0.024, 0.006), (-0.050, 0.030))]


def _pennant(name, color, trim, mark, mark_color, slip):
    """İpe dikilmiş üçgen flama; kenarı şeritli, ucu püsküllü, iki yüzünde de işlemesi var."""
    p = Piece(name, smooth=70)
    long, half = 0.340, 0.140
    wave = lambda x, z: 0.016 * (-z / long) * sin(x * 24 + slip - z * 7)
    rows = []
    for k in range(9):
        t = k / 8
        w = half * (1 - t) + 0.010 * t
        rows.append([Vector((u * w, wave(u * w, -long * t), -long * t)) for u in (-1, -0.78, -0.4, 0, 0.4, 0.78, 1)])
    sheet(p, rows, lambda r, i: trim if i in (0, 5) else color, 0.008)
    p.add(tube([(-half - 0.006, 0, 0), (0, 0, 0), (half + 0.006, 0, 0)], ROPE + 0.007, 8), trim, "matte", lift=0.02)
    p.add(orb(0.0125, (0, wave(0, -long), -long - 0.004), 8, 5), "yellow", "glaze", lift=0.04)
    p.add(tube([(0, wave(0, -long), -long - 0.012), (0, wave(0, -long), -long - 0.050)], [0.007, 0.016], 8), "yellow", "matte", lift=0.02)
    for s in (-1, 1):
        outline = [(x * -s, z) for x, z in mark]
        p.add(placed(plate(outline, 0.009, 0.003, centre=(0, -0.105)), (0, s * 0.005, 0), (0, 0, 0 if s < 0 else pi)), mark_color, "matte", lift=0.04)
    return finish([p], floor=False, reach=0.06)


def pennant_star():
    return _pennant("line_pennant_star", "red", "white", _star(0.052, at=(0, -0.105)), "yellow", 0.0)


def pennant_heart():
    return _pennant("line_pennant_heart", "white", "red", heart(0.044, (0, -0.105), 14), "red", 1.9)


def pennant_crown():
    return _pennant("line_pennant_crown", "purple", "white", _crown((0, -0.108)), "red", 3.6)


# --- Şekerler ---

def _string(p, long, color="cream"):
    p.add(tube([(0, 0, ROPE + 0.002), (0, 0, -long)], 0.0038, 4), color, "matte")
    p.add(joined([ring(ROPE + 0.0035, 0.0036, (x, 0, 0), 8, (0, HALF, 0), 4) for x in (-0.004, 0.004)]), color, "matte", lift=0.02)


def _swirl(r, thick, loops=5, sides=24, arms=6, twist=1.5):
    """İki yüzü kıvrım kıvrım çizgili yuvarlak şeker; (şekil, yüz başına sıra)."""
    rows = []
    for s in (-1, 1):
        half = [[Vector((cos(a + twist * (1 - k / loops)) * r * k / loops, s * thick * (1 - 0.55 * (k / loops) ** 2.5), sin(a + twist * (1 - k / loops)) * r * k / loops)) for a in (2 * pi * i / sides for i in range(sides))]
                for k in range(1, loops + 1)]
        rows += half if s < 0 else half[::-1]
    verts = [v for row in rows for v in row] + [Vector((0, -thick, 0)), Vector((0, thick, 0))]
    n = len(rows)
    faces = [[q * sides + i, q * sides + (i + 1) % sides, (q + 1) * sides + (i + 1) % sides, (q + 1) * sides + i] for q in range(n - 1) for i in range(sides)]
    faces += [[i, (i + 1) % sides, n * sides] for i in range(sides)] + [[(n - 1) * sides + i, (n - 1) * sides + (i + 1) % sides, n * sides + 1] for i in range(sides)]
    step = sides // arms
    return (verts, faces), [i % sides // step for i in range(len(faces))]


def candy():
    """Kâğıdına sarılı çizgili şeker."""
    p = Piece("line_candy", smooth=60)
    _string(p, 0.165)
    z, sides = -0.232, 16
    prof = [(0.018, -0.080), (0.046, -0.066), (0.070, -0.036), (0.077, 0.0), (0.070, 0.036), (0.046, 0.066), (0.018, 0.080)]
    ball = turned(prof, sides, (0, 0, z), (0, HALF, 0), wave=lambda a, r, h, k: (r, h))
    p.add(ball, [("pink", "white")[(i % sides) // 2 % 2] if i < (len(prof) - 1) * sides else "pink" for i in range(len(ball[1]))], "glaze", tones=lambda v, t, w: 0.30 + 0.40 * t)
    for s in (-1, 1):  # bükülmüş kâğıdı
        crimp = lambda a, r, h, k: (r * (1 + (0.26 if k in (2, 3) else 0.10) * cos(a * 7)), h)
        fan = turned([(0.012, 0.0), (0.020, 0.012), (0.056, 0.060), (0.050, 0.056), (0.012, 0.016)], 14, (s * 0.074, 0, z), (0, s * HALF, 0), wave=crimp, squash=(1.0, 0.62))
        p.add(fan, "pink", "glaze", lift=0.10)
        p.add(ring(0.0165, 0.0052, (s * 0.078, 0, z), 9, (0, HALF, 0), 5), "yellow", "glaze", lift=0.04)
    p.add(orb(0.009, (0, 0, -0.158), 7, 4), "yellow", "glaze", lift=0.06)
    return finish([p], floor=False, reach=0.06)


def cane():
    """Kendi kancasıyla ipe takılan baston şeker."""
    p = Piece("line_cane", smooth=60)
    hook = 0.050
    path = [Vector((-2 * hook, 0, -0.036)), Vector((-2 * hook, 0, -0.012))]
    path += [Vector((-hook + cos(pi - pi * k / 10) * hook, 0, -0.004 + sin(pi - pi * k / 10) * hook)) for k in range(11)]
    path += [Vector((0, 0, -0.004 - 0.0385 * k)) for k in range(1, 11)]
    path = [q + Vector((hook, 0, ROPE + 0.022 - hook)) for q in path]  # kancanın içi ipe oturur
    long = [0.0]
    for a, b in zip(path, path[1:]):
        long.append(long[-1] + (b - a).length)

    def on(s):
        s = min(max(s, 0.0), long[-1])
        k = next((i for i in range(len(path) - 1) if long[i + 1] >= s), len(path) - 2)
        t = (s - long[k]) / max(long[k + 1] - long[k], 1e-9)
        return path[k].lerp(path[k + 1], t), (path[k + 1] - path[k]).normalized()
    sides, count, r = 8, 36, 0.0205
    pitch = long[-1] / count
    rows = []
    for k in range(count + 5):
        row = []
        for i in range(sides):  # her sıra bir tur dönerken dört sıra ilerler: çizgiler bastonu sarar
            c, go = on(k * pitch + (i / sides) * 4 * pitch - 2 * pitch)
            side = Vector((-go.z, 0, go.x))
            row.append(c + side * cos(2 * pi * i / sides) * r + Vector((0, sin(2 * pi * i / sides) * r, 0)))
        rows.append(row)
    verts, faces, paint = [v for row in rows for v in row], [], []
    for k in range(count + 4):
        for i in range(sides):
            j, up = (i + 1) % sides, 4 if i == sides - 1 else 0
            if k + 1 + up <= count + 4 and (verts[k * sides + i] - verts[(k + 1) * sides + i]).length + (verts[(k + up) * sides + j] - verts[(k + 1 + up) * sides + j]).length > 1e-5:
                faces.append([k * sides + i, (k + up) * sides + j, (k + 1 + up) * sides + j, (k + 1) * sides + i])
                paint.append("red" if k % 4 < 2 else "white")
    p.add((verts, faces), paint, "glaze", tones=lambda v, t, w: 0.30 + 0.42 * t)
    for end, go in ((path[0], 1), (path[-1], -1)):
        p.add(orb((r * 1.02, r * 1.02, r * 0.9), tuple(end + Vector((0, 0, 0.004 * (1 if go < 0 else 0)))), 10, 6), "white", "glaze", lift=0.02)
    for s in (-1, 1):  # fiyongu
        p.add(placed(turned([(0, 0), (0.014, 0.008), (0.024, 0.034), (0.018, 0.050), (0, 0.054)], 9, squash=(1, 0.5)), (hook, -0.026, -0.170), (0, s * 1.85, 0)), "green", "glaze", lift=0.02)
        p.add(tube([(hook, -0.026, -0.172), (hook + s * 0.018, -0.028, -0.200), (hook + s * 0.024, -0.026, -0.226)], [0.008, 0.009, 0.011], 6, 0.5), "green", "glaze", lift=-0.04)
    p.add(orb(0.012, (hook, -0.030, -0.170), 8, 5), "green", "glaze", lift=0.10)
    return finish([p], floor=False, reach=0.05)


def lolly():
    """Kocaman kıvrımlı lolipop."""
    p = Piece("line_lolly", smooth=60)
    _string(p, 0.150)
    shape, turn = _swirl(0.098, 0.022)
    p.add(placed(shape, (0, 0, -0.238)), [("yellow", "pink", "teal")[k % 3] for k in turn], "glaze", tones=lambda v, t, w: 0.32 + 0.36 * t)
    p.add(tube([(0, 0, -0.325), (0, 0, -0.505)], 0.0085, 8), "white", "matte", lift=0.02)
    for s in (-1, 1):
        p.add(placed(turned([(0, 0), (0.012, 0.007), (0.021, 0.030), (0.016, 0.044), (0, 0.048)], 9, squash=(1, 0.5)), (0, -0.012, -0.352), (0, s * 1.75, 0)), "teal", "glaze", lift=0.02)
    p.add(orb(0.011, (0, -0.016, -0.352), 8, 5), "teal", "glaze", lift=0.10)
    p.add(orb(0.008, (0, 0, -0.144), 7, 4), "yellow", "glaze", lift=0.06)
    return finish([p], floor=False, reach=0.05)


def gingerbread():
    """Gülümseyen zencefilli kurabiye adam."""
    p = Piece("line_gingerbread", smooth=60)
    _string(p, 0.135)
    half = [(0.0, -0.118), (0.040, -0.128), (0.060, -0.165), (0.046, -0.205), (0.060, -0.222), (0.112, -0.206), (0.138, -0.228), (0.122, -0.262), (0.062, -0.272), (0.056, -0.315), (0.088, -0.385), (0.074, -0.418), (0.036, -0.412), (0.0, -0.345)]
    outline = smooth_outline(half + [(-x, z) for x, z in half[-2:0:-1]], 2)
    for s in (-1, 1):
        p.add(placed(plate([(x * -s, z) for x, z in outline], 0.017, 0.007, centre=(0, -0.26)), (0, 0, 0), (0, 0, 0 if s < 0 else pi)), "wood_light", "matte", lift=0.0)
    for t in (1, -1):  # iki yüzü de süslü
        y = -0.0185 * t
        ice = lambda pts: p.add(wire([(x, y, z) for x, z in pts], 0.0042, 4, 1), "white", "glaze", lift=0.06)
        for s in (-1, 1):
            ice([(s * 0.100, -0.212), (s * 0.106, -0.226), (s * 0.094, -0.240), (s * 0.100, -0.262)])
            ice([(s * 0.036, -0.374), (s * 0.052, -0.384), (s * 0.064, -0.372), (s * 0.080, -0.382)])
            p.add(orb((0.0075, 0.004, 0.010), (s * 0.021, y, -0.160), 7, 4), "black", "glaze")
            p.add(orb((0.011, 0.003, 0.007), (s * 0.038, y + 0.001 * t, -0.180), 7, 4), "pink", "glaze", lift=0.04)
        ice([(-0.018, -0.182), (0.0, -0.192), (0.018, -0.182)])
        ice([(-0.034, -0.140), (-0.018, -0.130), (0.0, -0.138), (0.018, -0.130), (0.034, -0.140)])
        for k, color in enumerate(("red", "green", "red")):
            p.add(orb((0.010, 0.007, 0.010), (0, y, -0.232 - 0.036 * k), 7, 4), color, "glaze", lift=0.06)
    p.add(ring(0.008, 0.0030, (0, 0, -0.128), 8, (HALF, 0, 0), 4), "white", "glaze")
    return finish([p], floor=False, reach=0.05)


def donut():
    """Pembe kremalı, renkli serpmeli halka çörek."""
    p = Piece("line_donut", smooth=70)
    c, big, small = -0.250, 0.066, 0.036
    p.add(ring(big, small, (0, 0, c), 18, (HALF, 0, 0), 8), "wood_light", "matte", tones=lambda v, t, w: 0.30 + 0.36 * t)
    for s in (-1, 1):  # iki yüzünün kreması: kenarı akmış
        rows, sides = [], 20
        for k, a in enumerate((-0.35, 0.10, 0.60, 1.10, 1.60, 2.10, 2.55)):  # halkanın kesitinde, dıştan içe
            row = []
            for i in range(sides):
                t = 2 * pi * i / sides
                b = a - (0.22 * sin(t * 5 + 1.0 + s) + 0.12 * sin(t * 8)) * (1 if k == 0 else 0.5 if k == 1 else 0)
                q = small + (0.0008 if k in (0, 6) else 0.0065)
                out = big + cos(b) * q
                row.append(Vector((cos(t) * out, s * max(sin(b), -0.35) * q, c + sin(t) * out)))
            rows.append(row)
        inner = [[Vector((0, v.y, c)) + (v - Vector((0, v.y, c))) * 1.0 - Vector((0, s * 0.004, 0)) for v in row] for row in (rows[-1], rows[0])]
        loops = rows + inner
        n = len(loops)
        verts = [v for row in loops for v in row]
        faces = [[r * sides + i, r * sides + (i + 1) % sides, (r + 1) % n * sides + (i + 1) % sides, (r + 1) % n * sides + i] for r in range(n) for i in range(sides)]
        p.add((verts, faces), "pink", "glaze", lift=0.02, tones=lambda v, t, w: 0.36 + 0.34 * t)
        for k in range(12):
            t, off = k * 2.39996, (k % 3 - 1) * 0.013
            at = Vector((cos(t) * (big + off), s * (0.0425 - abs(off) * 0.16), c + sin(t) * (big + off)))
            p.add(placed(box((0.0165, 0.0055, 0.0055), (0, 0, 0), 0), tuple(at), (0, k * 1.3, 0)), ("yellow", "teal", "white", "blue")[k % 4], "glaze", lift=0.10)
    top = c + big + small + 0.007
    p.add(tube([(0, 0, ROPE + 0.002), (0, 0, top + 0.024)], 0.0038, 4), "cream", "matte")
    p.add(ring(small + 0.0095, 0.0038, (0, 0, c + big), 14, (0, HALF, 0), 4), "cream", "matte")
    p.add(orb(0.0085, (0, 0, top + 0.012), 7, 4), "yellow", "glaze", lift=0.06)
    p.add(joined([ring(ROPE + 0.0035, 0.0036, (x, 0, 0), 8, (0, HALF, 0), 4) for x in (-0.004, 0.004)]), "cream", "matte", lift=0.02)
    return finish([p], floor=False, reach=0.06)


# --- Notalar ---

def _head(p, at, color):
    """Notanın başı: şarkı söyleyen bir yüz."""
    x, z = at
    p.add(placed(orb((0.058, 0.026, 0.042), (0, 0, 0), 12, 7), (x, 0, z), (0, -0.32, 0)), color, "glaze", tones=lambda v, t, w: 0.28 + 0.42 * t)
    for q in (-1, 1):
        p.add(wire([(x + q * 0.020 - 0.008, -0.0255, z + 0.004), (x + q * 0.020, -0.0275, z + 0.012), (x + q * 0.020 + 0.008, -0.0255, z + 0.004)], 0.0026, 4, 2), "black", "glaze")
    p.add(orb((0.0075, 0.004, 0.0085), (x, -0.0250, z - 0.014), 8, 4), "black", "glaze")
    p.add(orb((0.0045, 0.004, 0.0030), (x, -0.0265, z - 0.019), 6, 3), "pink", "glaze", lift=0.06)


def _stem(p, x, top, low, color):
    p.add(tube([(x, 0, top), (x, 0, low)], 0.0125, 7), color, "glaze", tones=lambda v, t, w: 0.28 + 0.42 * t)
    p.add(orb((0.0150, 0.0150, 0.0110), (x, 0, top), 8, 5), color, "glaze", lift=0.06)


def note():
    p = Piece("line_note", smooth=60)
    _string(p, 0.120)
    x = 0.0
    _stem(p, x, -0.125, -0.385, "red")
    _head(p, (x - 0.046, -0.392), "red")
    flag = smooth_outline([(0.004, -0.118), (0.020, -0.158), (0.076, -0.196), (0.090, -0.252), (0.070, -0.300), (0.066, -0.250), (0.040, -0.212), (0.004, -0.196)], 2)
    for s in (-1, 1):
        p.add(placed(plate([(q * -s, z) for q, z in flag], 0.009, 0.004, centre=(0.045 * -s, -0.215)), (0, 0, 0), (0, 0, 0 if s < 0 else pi)), "red", "glaze", lift=0.04)
    return finish([p], floor=False, reach=0.05)


def notes_joined():
    p = Piece("line_notes", smooth=60)
    for s in (-1, 1):
        x, top = s * 0.100, -0.150 - 0.020 * s
        p.add(tube([(x, 0, ROPE + 0.002), (x, 0, top)], 0.0038, 4), "cream", "matte")
        p.add(joined([ring(ROPE + 0.0035, 0.0036, (x + q, 0, 0), 8, (0, HALF, 0), 4) for q in (-0.004, 0.004)]), "cream", "matte", lift=0.02)
        _stem(p, x, top - 0.004, top - 0.262, "purple")
        _head(p, (x - 0.046, top - 0.268), "purple")
    beam = [(-0.106, -0.143), (0.106, -0.181), (0.106, -0.231), (-0.106, -0.193)][::-1]
    for s in (-1, 1):
        p.add(placed(plate([(x * -s, z) for x, z in (beam if s < 0 else beam[::-1])], 0.0135, 0.004, centre=(0, -0.187)), (0, 0, 0), (0, 0, 0 if s < 0 else pi)), "purple", "glaze", lift=0.04)
    return finish([p], floor=False, reach=0.05)


def clef():
    """Yaldızlı sol anahtarı."""
    p = Piece("line_clef", smooth=70)
    _string(p, 0.092)
    path = [(-0.030, -0.440), (-0.046, -0.470), (-0.016, -0.488), (0.014, -0.462), (0.006, -0.380), (-0.008, -0.270), (-0.012, -0.180), (0.010, -0.118), (0.036, -0.120), (0.040, -0.170), (0.004, -0.232), (-0.050, -0.292), (-0.062, -0.352), (-0.022, -0.402), (0.040, -0.392), (0.058, -0.342), (0.028, -0.302), (-0.016, -0.312), (-0.022, -0.346)]
    n = len(path)
    p.add(wire([(x, 0.010 * sin(k * 0.55), z) for k, (x, z) in enumerate(path)], [0.010, 0.0115, 0.011, 0.010, 0.010, 0.010, 0.0115, 0.011, 0.0125, 0.0135, 0.0145, 0.0155, 0.0155, 0.014, 0.013, 0.012, 0.010, 0.008, 0.006][:n], 6, 2), "gold", "gilt", lift=0.02)
    p.add(orb(0.0190, (-0.028, 0.0, -0.446), 10, 6), "gold", "gilt", lift=0.04)
    p.add(orb(0.0110, (-0.022, 0.010 * sin(18 * 0.55), -0.346), 8, 5), "gold", "gilt", lift=0.04)
    p.add(ring(0.0110, 0.0036, (0.0, 0, -0.100), 8, (HALF, 0, 0), 5), "gold", "gilt")
    return finish([p], floor=False, reach=0.05)


# --- Ampuller ---

def _socket(p):
    p.add(joined([ring(ROPE + 0.0045, 0.0050, (x, 0, 0), 8, (0, HALF, 0), 4) for x in (-0.006, 0.006)]), "gold_dark", "gilt")
    p.add(turned([(0, -0.012), (0.0165, -0.014), (0.0205, -0.020), (0.0205, -0.030), (0.0185, -0.033), (0.0215, -0.040), (0.0195, -0.047), (0.0225, -0.056), (0, -0.056)], 9), "gold", "gilt", lift=0.02)


def bulb():
    p = Piece("line_bulb", smooth=70)
    _socket(p)
    p.add(turned([(0.0185, -0.052), (0.0215, -0.062), (0.038, -0.082), (0.049, -0.106), (0.051, -0.124), (0.044, -0.148), (0.026, -0.166), (0, -0.172)], 11), "flame", "flame", tones=lambda v, t, w: 0.62 + 0.20 * w.z)
    return finish([p], floor=False, reach=0.05)


def bulb_star():
    """Yıldız biçimli ampul."""
    p = Piece("line_bulb_star", smooth=50)
    _socket(p)
    c, n, verts = -0.122, 5, []
    outline = _star(0.074, 0.52, n)
    for k, y in ((0.0, -0.030), (1.0, 0.0), (0.0, 0.030)):
        verts += [Vector((x * k, y, c + z * k)) for x, z in outline] if k else [Vector((0, y, c))]
    m = 2 * n
    faces = [[0, 1 + i, 1 + (i + 1) % m] for i in range(m)] + [[m + 1, 1 + (i + 1) % m, 1 + i] for i in range(m)]
    p.add((verts, faces), "flame", "flame", tones=lambda v, t, w: 0.80 - 4.6 * ((v.x ** 2 + (v.z - c) ** 2) ** 0.5 - 0.02))
    return finish([p], floor=False, reach=0.05)


# --- İp ---

def rope():
    """İki kollu burma ip; uç uca eklenir, X boyunca yarım metredir."""
    p = Piece("line_rope", smooth=80)
    turns, steps = 3, 12
    for s in (0, 1):
        path = [(STEP * k / steps, 0.0056 * cos(2 * pi * turns * k / steps + pi * s), 0.0056 * sin(2 * pi * turns * k / steps + pi * s)) for k in range(steps + 1)]
        p.add(tube(path, 0.0070, 3), "cream", "matte", lift=-0.08 + 0.05 * s)
    return finish([p], floor=False, reach=0.02)


def end():
    """İpin bağlandığı takoz ve demir halka; başlangıç duvarın yüzüdür, oda +X'tedir. Takoz duvarın çıkıntılı taşlarını örter."""
    p = Piece("line_end", smooth=50)
    p.add(box((0.105, 0.150, 0.150), (0.0425, 0, 0), 0.014), "wood", "matte", lift=0.04)
    p.add(placed(turned([(0, 0), (0.052, 0), (0.052, 0.008), (0.044, 0.014), (0.018, 0.016), (0.014, 0.024), (0, 0.024)], 12), (0.092, 0, 0), (0, HALF, 0)), "iron", "matte", lift=0.10)
    for a in (0.6, 2.7, 4.8):
        p.add(orb((0.006, 0.0075, 0.0075), (0.103, cos(a) * 0.035, sin(a) * 0.035), 6, 4), "steel", "matte", lift=0.08)
    p.add(ring(0.024, 0.0070, (0.137, 0, -0.004), 10, (HALF, 0, 0), 5), "iron", "matte", lift=0.14)
    p.add(joined([ring(0.0145, 0.0062, (0.165 + 0.012 * k, 0, 0.001), 7, (0, HALF, 0), 4) for k in range(3)]), "cream", "matte", lift=0.0)
    p.add(wire([(0.177, -0.012, -0.008), (0.187, -0.020, -0.040), (0.181, -0.018, -0.084)], [0.0070, 0.0066, 0.0072], 5, 3), "cream", "matte", lift=-0.04)
    p.add(orb((0.0115, 0.0115, 0.0100), (0.181, -0.018, -0.090), 7, 4), "cream", "matte", lift=0.06)
    return finish([p], floor=False, reach=0.04)


CATALOG = {"decor": {
    "line_shirt": shirt, "line_long_johns": long_johns, "line_socks": socks, "line_drawers": drawers, "line_nightcap": nightcap, "line_teddy": teddy,
    "line_sheet": ghost_sheet, "line_towel": towel, "line_towel_long": towel_long,
    "line_pennant_star": pennant_star, "line_pennant_heart": pennant_heart, "line_pennant_crown": pennant_crown,
    "line_candy": candy, "line_cane": cane, "line_lolly": lolly, "line_gingerbread": gingerbread, "line_donut": donut,
    "line_note": note, "line_notes": notes_joined, "line_clef": clef, "line_bulb": bulb, "line_bulb_star": bulb_star, "line_rope": rope, "line_end": end,
}}
