"""Her duvarda görülen iki parça: kemerli kapının kanadı ve duvar meşalesi.

Kapının duvarı KayKit'ten kalır, yalnızca kanadı değişir (glb_tools.graft). Kanadın tahtası KayKit dokusunun ahşabıdır,
şatonun teması onu kirişlerle aynı renge boyar; demiri kendi renginde kalır (CastlePaint.KEEP). Kanat iki yüzünden de
görülür: her süs iki yana da konur, 24 cm kalınlığı oyunun kapısının iki katıdır ve orada ezilmez.
"""
import random
from math import cos, pi, sin

from clockworks import plate
from gilding import HALF, Piece, Vector, finish, joined, orb, placed, ring, turned, wire

ARCH = [(1.0, 2.850), (0.950, 2.955), (0.807, 3.044), (0.593, 3.103), (0.340, 3.124)]
SKIN = 0.055   # m, tahtanın yarı kalınlığı
HINGE = -0.820001


def _arch(x):
    side = [(-1.01, 2.80)] + [(-a, z) for a, z in ARCH] + ARCH[::-1] + [(1.01, 2.80)]
    for (a, low), (b, high) in zip(side, side[1:]):
        if a <= x <= b:
            return low + (high - low) * (x - a) / max(b - a, 1e-6)
    return ARCH[0][1]


def _both(shape):
    """Şeklin kendisi ve kapının öbür yüzündeki aynası."""
    verts, faces = shape[0], shape[1]
    n = len(verts)
    return ([Vector(v) for v in verts] + [Vector((v[0], -v[1], v[2])) for v in verts],
            [list(f) for f in faces] + [[n + i for i in f][::-1] for f in faces])


def _plank(x0, x1, half, edge):
    """Boydan boya tahta; üst ucu kemeri izler, iki yüzünün de kenarı pahlıdır."""
    tops = sorted({x0, x1} | {s * a for a, _ in ARCH for s in (-1, 1) if x0 < s * a < x1}, reverse=True)
    outline = [(x0, 0.0), (x1, 0.0)] + [(x, _arch(x)) for x in tops]
    cx, n = (x0 + x1) / 2, len(outline)
    small = [(x + (edge if x < cx else -edge if x > cx else 0), z + edge if z == 0 else z - edge) for x, z in outline]
    rows = [(small, -half), (outline, edge - half), (outline, half - edge), (small, half)]
    verts = [Vector((x, y, z)) for row, y in rows for x, z in row]
    faces = [[n * r + i, n * r + (i + 1) % n, n * r + n + (i + 1) % n, n * r + n + i] for r in range(3) for i in range(n)]
    return verts, faces + [list(range(n)), list(range(3 * n, 4 * n))[::-1]]


def _stud(x, z, r=0.022, y=0.0):
    return turned([(r * 1.15, 0), (r * 0.95, r * 0.45), (0, r * 0.95)], 6, (x, -SKIN - y, z), (HALF, 0, 0))


def _sliver(x, z, long, wide):
    """Tahtanın damarı: iki ucu sivri ince çizgi."""
    return [(x - wide, z), (x, z - long / 2), (x + wide * 0.7, z), (x, z + long / 2)]


def door_leaf(name):
    dice = random.Random(7)
    p = Piece(name, origin=(HINGE, 0, 0), smooth=30)
    edges = [-1.0, -0.615, -0.205, 0.190, 0.605, 1.0]
    p.add(placed(_plank(-0.985, 0.985, 0.022, 0.004), (0, 0, 0.010), (0, 0, 0), (1, 1, 0.994)), "kk_wood", tones=lambda v, t, w: 0.06)
    for k, (a, b) in enumerate(zip(edges, edges[1:])):
        light = (0.03, -0.09, 0.08, -0.05, 0.05)[k]
        p.add(_plank(a + (0.007 if k else 0), b - (0.007 if k < 4 else 0), SKIN - 0.004 * (k % 2), 0.016), "kk_wood", tones=lambda v, t, w, s=light: 0.10 + 0.62 * t + s)
        for _ in range(3):
            x, z = dice.uniform(a + 0.07, b - 0.07), dice.uniform(0.95, 2.05)
            p.add(_both(placed(plate(_sliver(x, z, dice.uniform(0.22, 0.46), 0.006), 0.0016, 0.0004), (0, 0.0004 + 0.004 * (k % 2) - SKIN, 0))), "kk_wood", tones=lambda v, t, w: 0.16)
    # Menteşe kayışları: duvardan başlayıp incelir, ucu yoncadır.
    for z, long in ((2.420, 0.50), (0.640, 0.50)):
        tip = [(long, 0.036), (long + 0.045, 0.062), (long + 0.030, 0.118), (long + 0.085, 0.128), (long + 0.128, 0.072), (long + 0.250, 0.0)]
        strap = [(-0.985, -0.078), (-0.30, -0.056)] + [(x, -h) for x, h in tip[:-1]] + tip[::-1] + [(-0.30, 0.056), (-0.985, 0.078)]
        p.add(_both(plate(strap, 0.018, 0.006, (0, -SKIN + 0.001, z), centre=(-0.2, 0))), "iron", lift=0.10)
        p.add(_both(turned([(0, -0.125), (0.030, -0.100), (0.030, 0.100), (0, 0.125)], 6, (-0.958, -SKIN - 0.004, z))), "iron", lift=0.16)
        for x in (-0.80, -0.41, 0.0, 0.40, 0.605):
            p.add(_both(_stud(x, z, 0.020 if x < 0.6 else 0.026, 0.016)), "iron", lift=0.30)
    # Altta tekmelik, üstte çivili kuşak.
    p.add(_both(plate([(-0.955, 0.035), (0.955, 0.035), (0.955, 0.250), (0.0, 0.285), (-0.955, 0.250)], 0.012, 0.005, (0, -SKIN + 0.001, 0), centre=(0, 0.15))), "iron", lift=0.02)
    for x in (-0.89, -0.45, 0.0, 0.45, 0.89):
        p.add(_both(_stud(x, 0.205 if x else 0.235, 0.017, 0.010)), "iron", lift=0.28)
    star = [(cos(HALF + pi * k / 8) * r, sin(HALF + pi * k / 8) * r) for k in range(16) for r in ((0.190 if k % 4 == 0 else 0.120) if k % 2 == 0 else 0.060,)]
    p.add(_both(plate(star, 0.016, 0.010, (-0.0075, -SKIN + 0.001, 2.790))), "gold_dark", lift=-0.10)
    p.add(_both(_stud(-0.0075, 2.790, 0.036, 0.014)), "gold", lift=0.05)
    _knocker(p, 0.660, 1.300)
    return finish([p], floor=False, reach=0.16)


def _knocker(p, x, z):
    """Ağzında halka tutan uykulu kedi, altında anahtar deliği."""
    y = -SKIN + 0.001
    face = [(0.0, -0.108), (0.062, -0.094), (0.106, -0.052), (0.122, 0.004), (0.116, 0.052), (0.106, 0.132), (0.052, 0.094), (0.0, 0.100),
            (-0.052, 0.094), (-0.106, 0.132), (-0.116, 0.052), (-0.122, 0.004), (-0.106, -0.052), (-0.062, -0.094)]
    p.add(_both(plate(face, 0.026, 0.014, (x, y, z))), "gold_dark", lift=0.02)
    p.add(_both(joined([orb((0.034, 0.026, 0.028), (x + s * 0.024, y - 0.026, z - 0.044), 7, 4) for s in (-1, 1)])), "gold_dark", lift=0.12)
    p.add(_both(orb((0.014, 0.010, 0.010), (x, y - 0.046, z - 0.020), 6, 3)), "black")
    for side in (-1, 1):
        eye = [(x + side * (0.052 + 0.026 * cos(a)), y - 0.0275, z + 0.030 - 0.014 * sin(a)) for a in (0.0, pi / 3, 2 * pi / 3, pi)]
        p.add(_both(wire(eye, 0.0042, 4, 1)), "black")
    p.add(_both(ring(0.072, 0.0115, (x, y - 0.046, z - 0.122), 12, (HALF - 0.12, 0, 0), 4)), "iron", lift=0.24)
    p.add(_both(plate([(0.0, -0.082), (0.040, -0.040), (0.044, 0.036), (0.0, 0.066), (-0.044, 0.036), (-0.040, -0.040)], 0.012, 0.005, (x, y, z - 0.330))), "gold_dark", lift=0.02)
    hole = [(0.013, 0.010), (0.007, 0.024), (-0.007, 0.024), (-0.013, 0.010), (-0.006, -0.002), (-0.012, -0.040), (0.012, -0.040), (0.006, -0.002)]
    p.add(_both(plate(hole[::-1], 0.0016, 0.0005, (x, y - 0.0118, z - 0.330))), "black", tones=lambda v, t, w: 0.10)


def torch(name, wall=True):
    """Alev dibi zeminden 0,46 m yukarıda, duvardan 0,27 m ilerideki sepetin içindedir (CastleLights.KINDS)."""
    p = Piece(name, smooth=40)
    out = -0.273 if wall else 0.0
    at = lambda z: (0, out, z)
    if wall:
        shield = [(0.0, -0.165), (0.062, -0.100), (0.080, 0.0), (0.072, 0.105), (0.030, 0.128), (0.0, 0.165), (-0.030, 0.128), (-0.072, 0.105), (-0.080, 0.0), (-0.062, -0.100)]
        p.add(plate(shield, 0.022, 0.009, (0, 0, 0.030)), "iron", lift=0.06)
        for x, z in ((0, 0.145), (0, -0.088)):
            p.add(orb((0.015, 0.010, 0.015), (x, -0.023, z), 6, 3), "iron", lift=0.28)
        p.add(wire([(0, -0.015, 0.085), (0, -0.110, 0.115), (0, -0.215, 0.072)], [0.019, 0.016, 0.017], 6, 3), "iron", lift=0.10)
        p.add(wire([(0, -0.015, -0.030), (0, -0.090, -0.085), (0, -0.165, -0.040), (0, -0.140, 0.020), (0, -0.095, 0.0)], [0.017, 0.014, 0.012, 0.010, 0.007], 5, 3), "iron", lift=0.10)
    # Sap: aşağı doğru incelir, ucunda topuz; tutamağı deri sargılı.
    p.add(turned([(0, -0.262), (0.022, -0.258), (0.030, -0.180), (0.040, 0.0), (0.046, 0.200), (0, 0.210)], 9, at(0)), "wood", lift=-0.10)
    p.add(turned([(0, -0.305), (0.018, -0.300), (0.030, -0.280), (0.018, -0.258), (0.032, -0.250), (0.032, -0.236), (0, -0.234)], 9, at(0)), "iron", lift=0.12)
    p.add(turned([(0.030, -0.170)] + [(0.0365 + 0.006 * (k % 2) + 0.0010 * k, -0.160 + 0.013 * k) for k in range(9)] + [(0.034, -0.045)], 9, at(0)), "leather", "matte", lift=0.02)
    if wall:
        p.add(turned([(0.040, 0.030), (0.060, 0.034), (0.063, 0.074), (0.060, 0.112), (0.040, 0.116)], 10, at(0)), "iron", lift=0.10)
    # Sepet: dilimli çanak, dışa kıvrılan altı kol, iki çember.
    p.add(turned([(0.040, 0.185), (0.060, 0.196), (0.105, 0.230), (0.140, 0.285), (0.147, 0.300), (0.132, 0.300), (0.095, 0.262), (0, 0.250)], 12, at(0)), "iron", lift=0.02)
    for k in range(6):
        a = 2 * pi * k / 6
        way = Vector((cos(a), sin(a), 0))
        path = [way * r + Vector(at(z)) for r, z in ((0.100, 0.222), (0.158, 0.310), (0.164, 0.420), (0.198, 0.522))]
        p.add(wire(path, [0.016, 0.015, 0.013, 0.010], 5, 2), "iron", lift=0.06)
        p.add(orb(0.0195, tuple(way * 0.2005 + Vector(at(0.526))), 5, 4), "gold_dark", lift=0.02)
    p.add(ring(0.163, 0.0125, at(0.348), 14, tube_sides=5), "iron", lift=0.12)
    p.add(ring(0.170, 0.0100, at(0.446), 14, tube_sides=5), "gold_dark", lift=-0.02)
    dice = random.Random(4)
    for k in range(7):  # közler; ışımazlar, elektrik kesilince meşale kararır
        a, r = 2.4 * k, 0.030 * k ** 0.62
        p.add(orb((0.046, 0.042, 0.034), (cos(a) * r, out + sin(a) * r, 0.312 + dice.uniform(0, 0.030) - r * 0.2), 5, 3), "black" if k % 3 else "red_dark", "matte", lift=0.10)
    size = (0.440, 0.850, 0.493) if wall else (0.440, 0.833, 0.440)
    return finish([p], size, floor=False, reach=0.10)


CATALOG = {
    "structure": {"wall_doorway": lambda: door_leaf("wall_doorway_door"), "wall_doorway_scaffold": lambda: door_leaf("wall_doorway_scaffold_door")},
    "props": {"torch_mounted": lambda: torch("torch_mounted")},
}
# Yalnızca adı geçen parçası çizilen modeller; gerisi assets/ altındaki dosyada durur.
GRAFTS = {"wall_doorway": "wall_doorway_door", "wall_doorway_scaffold": "wall_doorway_scaffold_door"}
