"""Her şatonun kendi kuyusu. Hepsi garden.well'in yerine geçer: bileziği, iki direği ve çatısı onun çarpışma kutularının
yerindedir (colliders.py), seviye planı değişmez (visuals/pieces/piece_looks.gd).

Taşın ve tahtanın rengi KayKit dokusundandır (kk_), şatonun teması boyar; yaldız, kadife, oyuncak ve lav kendi rengindedir.
"""
import random
from math import atan2, cos, hypot, pi, sin, sqrt, tau

import bmesh


from castle_kit import gear_shape
from clockworks import circle
from doorcases import GOOSE, Open, brick, dome, flat, lid
from garden import _frond
from gilding import HALF, Piece, Vector, box, curve, cylinder, finish, joined, orb, placed, ring, slab, tube, turned, wire
from music_room import smooth_outline
from railings import BAT, _lyre, tone
from room_doors import line, moved, star
from shapes import settle

RIM, WATER, INNER = 0.735, 0.655, 0.615   # m: bileziğin üstü, su, bileziğin içi; üstüne konan eşya 0,72'de durur
POST, AXLE = 0.810, 1.620                 # m: direklerin yanı, çıkrığın yüksekliği
EAVE, SPRING, RIDGE = 0.840, 2.020, 2.760   # m: saçağın öne uzanışı, yüksekliği, sırtın yüksekliği
HALF_ROOF = 1.140                         # m: çatının yarı boyu
LONG = hypot(EAVE, RIDGE - SPRING)        # m: saçaktan sırta
UP = Vector((0, 0, 1))


# --- Yerleştirme ---

def _hung(shape, at, right, up):
    """Önden çizilmiş şekli (x sağa, z yukarı, önü -Y) `right` ve `up` yönlerine oturtur."""
    right, up = Vector(right).normalized(), Vector(up).normalized()
    way = right.cross(up)
    turn = lambda v: right * v[0] + up * v[2] - way * v[1]
    out = ([Vector(at) + turn(v) for v in shape[0]], shape[1], *([[turn(w) for w in shape[2]]] if len(shape) > 2 else []))
    return Open(out) if isinstance(shape, Open) else out


def _roof(shape, s, x=0.0, up=0.0, out=0.0):
    """Çatının öndeki (s = -1) ya da arkadaki (1) yüzüne; `up` saçaktan sırta doğru, m."""
    rise = Vector((0, -s * EAVE, RIDGE - SPRING)).normalized()
    right = Vector((-s, 0, 0))
    return _hung(shape, Vector((0, s * EAVE, SPRING)) + right * x + rise * up + right.cross(rise) * out, right, rise)


def _head_room(x):
    """Saçağın x'inde ne kadar sarkılabilir, m. Ortada bilezik oyuncuyu dışarıda tutar; köşelerde çatının altına girilir, göz oradadır."""
    return 0.030 + 0.210 * min(max((0.620 - abs(x)) / 0.200, 0), 1)


def _gable(shape, s, z, out=0.0, y=0.0):
    """Çatının yan üçgenine (s = 1 sağdaki); x oradan bakanın sağıdır."""
    return _hung(shape, (s * (HALF_ROOF + out), s * y, z), (0, s, 0), UP)


def _round(shape, a, z, r):
    """Bileziğin çevresine; `a` -pi/2 iken öndedir."""
    way = Vector((cos(a), sin(a), 0))
    return _hung(shape, way * r + UP * z, (-way.y, way.x, 0), UP)


def _put(p, shape, color, *how, **more):
    """Arkası açık şeklin yönü kendisindendir."""
    first = len(p.faces)
    p.add(tuple(shape), color, *how, **more)
    if isinstance(shape, Open):
        p.sided |= set(range(first, len(p.faces)))


def _backed(shape):
    """`lid`in arkasını da kapatır: saçaktan ve yandan taşan kiremidin altı görünür."""
    return Open((shape[0], shape[1] + [list(range(len(shape[1][-1])))[::-1]]))


def _seated(shape):
    """Sırtın üstünde duran şeklin dibini çatıya oturtur; iki yüze birden binen taban kapağını atar. Yoksa altından bakana görünür."""
    for v in shape[0]:
        v.z = max(v.z, RIDGE - abs(v.y) * (RIDGE - SPRING) / EAVE - 0.016)
    return Open((shape[0], [face for face in shape[1] if len(face) < 5 or shape[0][face[0]].z > RIDGE]))


def _cloth(rows, thick=0.012):
    """Nokta sıralarından iki yüzü de görünen örtü (kumaş, kar, zar) ve her yüzünün (sıra, sütun) yeri. Sıralar saçaktan sırta,
    noktalar dışarıdan bakanın solundan sağına gider. thick: sayı ya da (sıra, sütun) -> kalınlık."""
    n, m = len(rows), len(rows[0])
    deep = thick if callable(thick) else lambda i, j: thick
    top = [Vector(q) for row in rows for q in row]
    low = []
    for i in range(n):
        for j in range(m):
            across = top[i * m + min(j + 1, m - 1)] - top[i * m + max(j - 1, 0)]
            rise = top[min(i + 1, n - 1) * m + j] - top[max(i - 1, 0) * m + j]
            low.append(top[i * m + j] - across.cross(rise).normalized() * deep(i, j))
    faces, cells, k = [], [], n * m
    for i in range(n - 1):
        for j in range(m - 1):
            quad = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]
            faces += [quad, [k + q for q in quad[::-1]]]
            cells += [(i, j), (i, j)]
    edge = [(0, j) for j in range(m)] + [(i, m - 1) for i in range(1, n)] + [(n - 1, j) for j in range(m - 2, -1, -1)] + [(i, 0) for i in range(n - 2, 0, -1)]
    for (a, b), (c, d) in zip(edge, edge[1:] + edge[:1]):
        faces.append([a * m + b, k + a * m + b, k + c * m + d, c * m + d])
        cells.append((min(a, c, n - 2), min(b, d, m - 2)))
    return (top + low, faces), cells


# --- Ortak parçalar ---

def _masonry(p, dice, rows=4, count=13, color="kk_stone", lift=(-0.22, 0.10), rim=12, cap="kk_stone", moss=True):
    """Kuyunun taş gövdesi: iç duvar, taban halkası, şaşırtmalı taşlar, üstünde bilezik."""
    p.add(turned([(0.700, 0.020), (0.735, 0.020), (0.735, 0.640), (INNER - 0.005, 0.640), (INNER - 0.005, 0.300), (0.700, 0.100)], 28), "kk_stone_dark", "matte", lift=-0.20)
    p.add(turned([(0.855, 0), (0.865, 0.030), (0.857, 0.085), (0.800, 0.105), (0.700, 0.105)], 28), color, "matte", lift=-0.12)
    low, tall = 0.108, (RIM - 0.110 - 0.108) / rows
    for row in range(rows if count else 0):
        for k in range(count):
            a = tau * (k + 0.5 * (row % 2)) / count
            wide = tau * 0.755 / count - 0.014 + dice.uniform(-0.02, 0.01)
            high = tall - 0.010 + dice.uniform(-0.008, 0.004)
            _put(p, _round(brick(wide, dice.uniform(0.058, 0.070), -high / 2, high / 2, 0.026, dice.uniform(-0.03, 0.03)), a, low + tall * (row + 0.5), 0.725), color, "matte", lift=dice.uniform(*lift))
    for k in range(rim):
        a = tau * (k + 0.5) / rim
        p.add(box((tau * 0.735 / rim + dice.uniform(-0.015, 0.006), 0.270, 0.112), (cos(a) * 0.720, sin(a) * 0.720, RIM - 0.056 + dice.uniform(-0.006, 0.0)), 0.028, (0, 0, a - HALF)), cap, "matte", lift=dice.uniform(-0.04, 0.14))
    for _ in range(26 if moss else 0):
        a, z = dice.uniform(0, tau), dice.choice((0.020, 0.020, 0.105, 0.240, 0.370))
        r = 0.870 if z < 0.05 else 0.795
        way = Vector((cos(a), sin(a), 0.3)).normalized()
        p.add(_frond(Vector((cos(a) * (r - 0.02), sin(a) * (r - 0.02), z)), way, Vector((-sin(a) * dice.uniform(-0.7, 0.7), cos(a) * dice.uniform(-0.7, 0.7), 1)).normalized(), dice.uniform(0.09, 0.16), 0.15), "kk_grass", "matte", lift=dice.uniform(-0.05, 0.15))


def _pool(p, color="kk_water", kind="matte", dark=0.55, light=0.92, ripples=((0.05, -0.04, 0.20), (0.05, -0.04, 0.36))):
    """Kuyunun suyu ve halkaları."""
    p.add(turned([(INNER + 0.010, WATER), (0, WATER)], 24), color, kind, tones=lambda v, t, way: dark)
    for x, y, r in ripples:
        p.add(ring(r, 0.0060, (x, y, WATER + 0.0005), 24, tube_sides=4), color, kind, tones=lambda v, t, way: light)


def _posts(p, color="kk_wood", low=0.690, high=2.140, braces=True):
    """Dört köşe direk, taş papucu, çatıyı tutan payandaları."""
    for s in (1, -1):
        p.add(box((0.125, 0.145, high - low), (s * POST, 0, (low + high) / 2), 0.018), color, "matte")
        p.add(box((0.165, 0.185, 0.090), (s * POST, 0, RIM + 0.040), 0.014), "kk_stone_dark", "matte", lift=0.10)
        if braces:
            for t in (1, -1):
                p.add(tube([(s * POST, t * 0.040, 1.800), (s * POST, t * 0.430, 2.215)], 0.038, 4), color, "matte", lift=0.10)
            p.add(tube([(s * (POST - 0.020), 0, 1.880), (s * 0.480, 0, 2.240)], 0.034, 4), color, "matte", lift=0.10)


def _axle(p, color="kk_wood_light", iron="kk_stone_dark", handle=True):
    """Çıkrığın mili ve kolu; kol direkten 20 cm'den çok çıkmaz."""
    p.add(cylinder(0.040, 2 * POST + 0.05, (-POST - 0.025, 0, AXLE), 12, (0, HALF, 0)), color, "matte")
    if handle:
        p.add(tube([(POST, 0, AXLE), (0.925, 0, AXLE), (0.938, 0, AXLE - 0.013), (0.938, 0, AXLE - 0.205), (0.952, 0, AXLE - 0.218), (0.975, 0, AXLE - 0.218)], 0.018, 8), iron, "matte", lift=0.10)
        p.add(turned([(0.020, 0), (0.028, 0.010), (0.024, 0.040), (0.028, 0.070), (0.018, 0.080), (0, 0.082)], 10, (0.962, 0, AXLE - 0.218), (0, HALF, 0)), color, "matte", lift=0.10)


def _reel(p, color="kk_cream", count=9, r=0.054, kind="matte", x=0.0, lift=-0.20):
    """Mile dolanmış ip."""
    pitch, rows = 0.0305, []
    for k in range(count):
        z = (k - count / 2) * pitch
        rows += [(r - 0.004, z), (r + 0.0145, z + pitch * 0.30), (r + 0.0145, z + pitch * 0.70)]
    rows = [(0.030, rows[0][1] - 0.001)] + rows + [(r - 0.004, count / 2 * pitch), (0.030, count / 2 * pitch + 0.001)]
    p.add(placed(turned(rows, 12), (x, 0, AXLE), (0, HALF, 0)), color, kind, lift=lift, tones=lambda v, t, way: 0.34 + 0.26 * (hypot(v.y, v.z - AXLE) - r) / 0.0145 + 0.16 * t)


def _stud(r, h, sides=6):
    """Perçin; tabanı z = 0'dadır."""
    return turned([(r, 0), (r * 0.74, h * 0.72), (0, h)], sides)


def _studs(p, z, r, count, size=(0.015, 0.011), color="gold", turn=0.0):
    """Çemberin çevresine dizili perçinler."""
    p.add(joined([placed(_stud(*size), (cos(a) * r, sin(a) * r, z), (HALF, 0, a + HALF)) for a in (tau * (k + turn) / count for k in range(count))]), color, "gilt", lift=0.04)


def _bucket(p, at, wood="kk_wood_light", hoop="kk_stone_dark", kind="matte", rope="kk_cream", staves=True, water="kk_water"):
    """Çıkrığa asılı kova; `at` dibinin ortasıdır."""
    drop = Vector(at)
    p.add(turned([(0, 0.010), (0.106, 0), (0.112, 0.010), (0.146, 0.270), (0.134, 0.272), (0.104, 0.030), (0, 0.030)], 18, drop), wood, kind)
    if staves:
        p.add(joined([placed(box((0.006, 0.010, 0.262), (0, 0, 0), 0), tuple(drop + Vector((cos(a) * 0.1290, sin(a) * 0.1290, 0.136))), (0, 0.128, a)) for a in (tau * k / 12 for k in range(12))]), "kk_wood", "matte", lift=-0.16)
    for h, r in ((0.055, 0.1200), (0.215, 0.1405)):
        p.add(turned([(r - 0.008, h - 0.014), (r + 0.004, h - 0.014), (r + 0.007, h + 0.014), (r - 0.004, h + 0.014)], 18, drop), hoop, kind if hoop[:2] != "kk" else "matte", lift=0.10)
    top = drop + Vector((0, -0.005, 0.412))
    p.add(wire([tuple(drop + Vector((-0.144, 0, 0.245))), tuple(drop + Vector((-0.100, 0, 0.370))), tuple(top), tuple(drop + Vector((0.100, 0, 0.370))), tuple(drop + Vector((0.144, 0, 0.245)))], 0.0100, 6, 3), hoop, kind if hoop[:2] != "kk" else "matte", lift=0.16)
    if water:
        p.add(turned([(0.126, 0.235), (0, 0.238)], 16, drop), water, "matte", tones=lambda v, t, way: 0.80)
    if rope:
        p.add(tube([(top.x * 0.2, -0.058, AXLE), (top.x * 0.7, -0.060, AXLE - 0.14), tuple(top)], 0.0135, 6), rope, "matte", lift=-0.20)


def _done(p):
    """Çatının altına bakan yüzler dümdüz aşağı bakıyormuş gibi aydınlanır. Ay alçaktır: eğik duran alt yüz ona dönüktür, gölge
    haritasının kaçırdığı kenarlarda benek benek parlardı."""
    finish([p], reach=0.24)
    bm = bmesh.new()
    made = [bm.verts.new(v + p.origin) for v in p.verts]
    faces, corner = {}, 0
    for k, f in enumerate(p.faces):
        try:
            faces[k] = (bm.faces.new([made[i] for i in f]), corner)
        except ValueError:   # iki kez yazılmış yüz
            pass
        corner += len(f)
    bm.normal_update()
    before = {k: face.normal.copy() for k, (face, _) in faces.items()}
    settle(bm, [face for k, (face, _) in faces.items() if k not in p.sided])
    bm.normal_update()
    for k, (face, first) in faces.items():
        middle = face.calc_center_median()
        under = EAVE * (RIDGE - middle.z) / (RIDGE - SPRING)   # çatının o yükseklikte öne uzandığı
        if face.normal.z > -0.12 or middle.z < SPRING - 0.10 or abs(middle.y) > under or abs(middle.x) > HALF_ROOF:
            continue
        f, count, base = p.faces[k], len(p.faces[k]), len(p.verts)
        if face.normal.dot(before[k]) < 0:
            f = f[::-1]
            p.uvs[first:first + count] = p.uvs[first:first + count][::-1]
        p.verts += [p.verts[i] for i in f]
        p.weights += [{} for _ in f]
        p.normals |= {base + i: Vector((0, 0, -1)) for i in range(count)}
        p.faces[k] = [base + i for i in range(count)]
        p.sided.add(k)
    bm.free()
    return [p]


def _ridge_beam(p, color, kind="matte"):
    """İki yüzün içeride birleştiği çizgiyi kapatır: gölge orada bir parmak kadar eksik kalır, ay ışığı benek benek sızardı."""
    p.add(box((2 * HALF_ROOF - 0.190, 0.110, 0.080), (0, 0, RIDGE - 0.135), 0.012), color, kind, lift=-0.10)


def _boards(p, dice, color="kk_wood", count=4, lift=-0.16):
    """Çatının altı: kaplama tahtaları, yan üçgenlerin mertekleri, sırt kirişi. Sırtta çakışan iki yüzün uçları aynı hizada bitmez."""
    _ridge_beam(p, color)
    for s in (1, -1):
        slip = 0.002 * (s > 0)
        for k in range(count):
            h = LONG / count
            p.add(_roof(box((2 * (HALF_ROOF - 0.025 - slip), 0.024, h - 0.008), (0, 0, 0), 0.006), s, 0, h * (k + 0.5), -0.044), color, "matte", lift=lift + dice.uniform(-0.05, 0.05))
        wide, long = HALF_ROOF - 0.030, LONG / 2 - 0.006   # aralıklarından gök görünmesin
        _put(p, _under(flat([[(-wide, -long), (wide, -long), (wide, long), (-wide, long)]], 0.049), s, 0, LONG / 2), color, "matte", tones=tone(0.04, 0.0))
        for x in (-1, 1):
            p.add(_roof(box((0.060, 0.070, LONG + 0.010), (0, 0, 0), 0.010), s, x * (HALF_ROOF - 0.062 - slip), LONG / 2, -0.086), color, "matte", lift=-0.04)


# --- 1: Miskin Kedi Şatosu ---
def well_cat():
    """Çatısı uyuyan tekirin başı: pul pul kürk, iki kulak, saçaktan sarkan patiler. Direkleri tırmalama direği, ipi yumaktan gelir."""
    p, dice = Piece("well_cat", smooth=48), random.Random(4)
    _masonry(p, dice)
    for a in (-HALF, -HALF + 0.95, -HALF - 0.95, HALF, HALF + 0.95, HALF - 0.95):   # taşlardaki pati izleri
        paw = [dome(smooth_outline([(0, 0.030), (0.050, 0.004), (0.060, -0.038), (0.022, -0.050), (-0.022, -0.050), (-0.060, -0.038), (-0.050, 0.004)], 2), 0.012, 0.016, (0, -0.012), (1.0,))]
        paw += [Open(placed(dome(circle(0.0200, 7), 0.010, 0.012, loops=(1.0,)), (x, 0, z))) for x, z in ((-0.066, 0.030), (-0.026, 0.066), (0.026, 0.066), (0.066, 0.030))]
        for part in paw:
            _put(p, _round(part, a, 0.372, 0.792), "kk_cream", "matte", lift=0.06)
    _pool(p)
    _posts(p)
    rope = []
    for k in range(13):
        rope += [(0.088, 0.870 + 0.052 * k), (0.104, 0.896 + 0.052 * k)]
    for s in (1, -1):
        p.add(turned([(0.060, 0.860)] + rope + [(0.088, 1.548), (0.060, 1.552)], 10, (s * POST, 0, 0)), "cream", "matte", tones=lambda v, t, way: 0.22 + 0.34 * t + 0.05 * sin(v.z * 7))
    _axle(p)
    # Yumak: mile geçmiş, ucu kovaya iner
    wool = Vector((0.03, 0, AXLE))
    p.add(orb(0.135, tuple(wool), 14, 9), "pink", "matte", lift=-0.04)
    for k, turn in enumerate(((0.4, 0.2, 0), (1.3, 0.6, 0.4), (0.2, 1.2, 1.0), (1.0, -0.5, 1.9), (0.7, 0.9, 2.6), (1.5, -0.1, 0.9))):
        p.add(ring(0.1345 - 0.001 * (k % 2), 0.0100, tuple(wool), 18, turn, 4), "pink", "matte", lift=0.14 - 0.03 * (k % 3))
    _bucket(p, (0.020, -0.030, 0.900), rope=None)
    p.add(wire([(0.050, -0.120, 1.580), (0.055, -0.128, 1.480), (0.022, -0.040, 1.380), (0.020, -0.035, 1.312)], 0.0125, 6, 3), "pink", "matte", lift=0.10)
    for s, x in ((1, -0.50), (1, 0.48)):   # milden sarkan oyuncak balıklar
        y, z = -0.02, 1.235 if x < 0 else 1.300
        p.add(tube([(x, y, AXLE - 0.030), (x, y, z + 0.060)], 0.006, 4), "cream", "matte")
        body = smooth_outline([(0.120, 0.0), (0.060, 0.050), (-0.020, 0.046), (-0.082, 0.010), (-0.140, 0.055), (-0.128, 0.0), (-0.140, -0.055), (-0.082, -0.010), (-0.020, -0.046), (0.060, -0.050)], 2)
        turn = 0.5 if x < 0 else -0.9
        p.add(placed(slab(body, 0.030), (x, y, z), (0, 0, turn)), "teal" if x < 0 else "yellow", "matte", lift=0.04)
        for side in (1, -1):
            p.add(placed(orb(0.0110, (0.072, side * 0.016, 0.014), 6, 4), (x, y, z), (0, 0, turn)), "black", "matte")
    _boards(p, dice)
    # Kürk: ucu yuvarlak pullar; alnında ve yanaklarında tekir çizgileri
    rows, high = 6, LONG / 6
    for s in (1, -1):
        for row in range(rows):
            n = 10 if row % 2 else 9
            for k in range(n):
                wide = 2 * HALF_ROOF / 9.5
                x = (k - (n - 1) / 2) * wide
                up = high * (row + 1) + 0.030
                stripe = (row >= 4 and min(abs(x), abs(abs(x) - 0.30)) < 0.07) or (abs(x) > 0.86 and row in (1, 3))
                w, h = min(wide, 2 * (HALF_ROOF + 0.015 + 0.001 * s - abs(x))) / 2 - 0.003, high + 0.075
                shape = lid([(-w, 0), (-w, -h * 0.58), (-w * 0.70, -h * 0.88), (0, -h), (w * 0.70, -h * 0.88), (w, -h * 0.58), (w, 0)], 0.030, 0.009, 0.004)
                lean = Open(([Vector((v.x, v.y + 0.110 * v.z, v.z)) for v in shape[0]], shape[1]))
                lean = _backed(lean) if row == 0 or abs(x) + w > HALF_ROOF - 0.040 else lean
                _put(p, _roof(lean, s, x, up, -0.024), "orange", "matte", lift=dice.uniform(-0.05, 0.05) - (0.30 if stripe else 0.04))
        # Yüz: kapalı gözler, burun, ağız, bıyıklar
        for side in (1, -1):
            arc = [(side * 0.480 + x, 0.045, -0.085 * (1 - (x / 0.175) ** 2)) for x in (-0.175, -0.115, -0.040, 0.040, 0.115, 0.175)]
            p.add(_roof(wire([(x, -y, z) for x, y, z in arc], [0.012, 0.027, 0.030, 0.027, 0.012], 7, 3), s, 0, 0.570), "black", "matte", lift=-0.06)
            p.add(_roof(orb((0.150, 0.070, 0.105), (side * 0.118, -0.030, 0.205), 12, 8), s), "cream", "matte", lift=0.04)
            for dz, drop in ((0.050, 0.060), (0.0, 0.0), (-0.050, -0.060)):
                p.add(_roof(wire([(side * 0.215, -0.085, 0.205 + dz * 0.6), (side * 0.520, -0.125, 0.225 + dz * 1.5), (side * 0.860, -0.105, 0.195 + dz * 1.6 + drop)], [0.0120, 0.0100, 0.0040], 5, 3), s), "white", "matte", lift=0.05)
            # Saçağı tutan pati
            p.add(_roof(orb((0.108, 0.070, 0.118), (side * 0.560, -0.030, 0.020), 12, 8), s), "cream", "matte", lift=0.02)
            for toe in (-0.034, 0.034):
                p.add(_roof(wire([(side * 0.560 + toe, -0.088, 0.030), (side * 0.560 + toe, -0.092, -0.030), (side * 0.560 + toe, -0.062, -0.078)], [0.006, 0.008, 0.005], 4, 2), s), "wood_light", "matte", lift=-0.20)
        p.add(_roof(placed(orb((0.070, 0.040, 0.046), (0, 0, 0), 10, 6), (0, -0.108, 0.262)), s), "pink", "matte", lift=0.06)
    for side in (1, -1):   # kulaklar: sırtın iki yanında, ikisi de iki yüze bakar
        ear = turned([(0.285, -0.120), (0.262, 0.020), (0.180, 0.190), (0.078, 0.340), (0, 0.395)], 14, squash=(1, 0.52))
        _put(p, _seated(placed(ear, (side * 0.700, 0, RIDGE - 0.010), (0, side * 0.24, 0))), "orange", "matte", lift=-0.02)
        for s in (1, -1):
            inner = lid([(-0.145, 0.040), (0.145, 0.040), (0.0, 0.270)], 0.030, 0.012, 0.030)
            lean = placed(Open(([Vector((v.x, v.y + 0.46 * v.z, v.z)) for v in inner[0]], inner[1])), (0, -0.146, 0))
            _put(p, Open(placed(placed(lean, rot=(0, 0, 0 if s < 0 else pi)), (side * 0.700, 0, RIDGE - 0.010), (0, side * 0.24, 0))), "pink", "matte", lift=0.02)
    p.add(tube([(-HALF_ROOF - 0.010, 0, RIDGE + 0.012), (HALF_ROOF + 0.010, 0, RIDGE + 0.012)], 0.052, 8), "orange", "matte", lift=-0.10)
    return _done(p)


# --- 2: Kaz Malikânesi ---
def well_goose():
    """Yuvarlak tarla taşından gövde, kalın hasır çatı, sırtında kaz biçimli rüzgâr gülü; suyunda sarı ördek yüzer."""
    p, dice = Piece("well_goose", smooth=52), random.Random(12)
    _masonry(p, dice, count=0, rim=10)
    for row, (z, n, tall) in enumerate(((0.190, 15, 0.098), (0.358, 14, 0.104), (0.528, 15, 0.096))):
        for k in range(n):
            a = tau * (k + 0.5 * (row % 2) + dice.uniform(-0.06, 0.06)) / n
            wide = tau * 0.765 / n * dice.uniform(0.50, 0.58)
            stone = orb((wide, dice.uniform(0.072, 0.092), tall * dice.uniform(0.90, 1.05)), (0, 0, 0), 8, 5)
            p.add(placed(stone, (cos(a) * 0.728, sin(a) * 0.728, z), (0, dice.uniform(-0.15, 0.15), a - HALF)), "kk_stone", "matte", lift=dice.uniform(-0.20, 0.14))
    _pool(p, ripples=((0.235, -0.200, 0.155), (0.235, -0.200, 0.225)))
    # Lastik ördek
    duck = Vector((0.235, -0.200, WATER))
    put = lambda shape: placed(shape, tuple(duck), (0.04, -0.05, 0.9))
    p.add(put(orb((0.105, 0.080, 0.062), (0, 0, 0.034), 12, 8)), "yellow", "glaze", lift=-0.04)
    p.add(put(turned([(0.040, 0), (0.030, 0.040), (0, 0.075)], 8, (-0.082, 0, 0.055), (0, -0.90, 0))), "yellow", "glaze", lift=-0.02)
    p.add(put(orb(0.054, (0.058, 0, 0.122), 12, 8)), "yellow", "glaze", lift=-0.02)
    p.add(put(orb((0.034, 0.028, 0.012), (0.116, 0, 0.116), 8, 5)), "orange", "glaze", lift=0.02)
    for s in (1, -1):
        p.add(put(orb(0.0095, (0.096, s * 0.030, 0.140), 6, 4)), "black", "glaze")
        p.add(put(orb((0.055, 0.020, 0.034), (-0.010, s * 0.072, 0.050), 8, 6)), "yellow", "glaze", lift=0.06)
    _posts(p)
    _axle(p)
    _reel(p)
    _bucket(p, (0.004, -0.030, 0.900))
    _boards(p, dice, "kk_wood_light")
    # Hasır: üst üste üç sıra demet; her demetin ucu kesik durur
    for s in (1, -1):
        for row in range(3):
            n = 20
            for k in range(n):
                x = (k - (n - 1) / 2) * (2 * HALF_ROOF + 0.010) / n + dice.uniform(-0.010, 0.010)
                long, r = 0.470 + dice.uniform(-0.030, 0.050), dice.uniform(0.065, 0.074)
                slip = dice.uniform(0, tau)
                fray = lambda a, rr, z, k: (rr, z + (0.052 * sin(4 * a + slip) if k == 0 else 0.0))   # ucu tarazlanmış
                sheaf = turned([(r * 1.04, 0), (r, 0.075), (r * 0.92, long * 0.55), (r * 0.60, long)], 7, squash=(1, 0.66), wave=fray)
                p.add(_roof(placed(sheaf, rot=(0.085, dice.uniform(-0.06, 0.06), 0)), s, x, -0.040 + 0.345 * row, 0.036), ("yellow", "gold_dark")[dice.random() < 0.16], "matte",
                      tones=lambda v, t, way, d=dice.uniform(-0.10, 0.06) + 0.05 * row: 0.06 + 0.52 * t + d)
        for x in (-0.760, -0.380, 0.0, 0.380, 0.760):   # sırtı bağlayan çapraz dallar
            for t in (1, -1):
                p.add(_roof(tube([(x - 0.085 * t, -0.118, LONG - 0.290), (x + 0.085 * t, -0.100, LONG - 0.060)], 0.0120, 5), s), "wood_dark", "matte", lift=0.16)
        p.add(_roof(tube([(-HALF_ROOF, -0.108, LONG - 0.300), (HALF_ROOF, -0.108, LONG - 0.300)], 0.0125, 5), s), "wood_dark", "matte", lift=0.12)
    p.add(tube([(-HALF_ROOF - 0.030 + 0.335 * k * (2 * HALF_ROOF + 0.060) / 2.345, 0, RIDGE + 0.030 + 0.006 * sin(2.6 * k)) for k in range(8)], [0.082, 0.096, 0.090, 0.098, 0.092, 0.098, 0.096, 0.082], 9), "yellow", "matte", lift=-0.14)
    for k in range(6):
        p.add(ring(0.0965, 0.0115, (-0.950 + 0.380 * k, 0, RIDGE + 0.030), 10, (0, HALF, 0), 4), "wood_dark", "matte", lift=0.10)
    # Rüzgâr gülü
    turn = lambda shape: placed(shape, (0, 0, 0), (0, 0, 0.42))
    p.add(turn(turned([(0.030, RIDGE + 0.100), (0.022, RIDGE + 0.135), (0.0115, RIDGE + 0.150), (0.0115, 3.030), (0.0080, 3.040), (0.0080, 3.180), (0, 3.185)], 8)), "iron", "gilt", lift=0.06)
    p.add(turn(orb(0.036, (0, 0, 2.965), 9, 6)), "gold", "gilt")
    p.add(turn(tube([(-0.270, 0, 3.045), (0.270, 0, 3.045)], 0.0100, 6)), "iron", "gilt", lift=0.10)
    p.add(turn(slab([(0.260, 2.995), (0.370, 3.045), (0.260, 3.095)], 0.016)), "gold", "gilt")
    p.add(turn(slab([(-0.220, 3.045), (-0.300, 3.100), (-0.360, 3.100), (-0.300, 3.045), (-0.360, 2.990), (-0.300, 2.990)], 0.014)), "gold", "gilt")
    p.add(turn(slab([(x * 0.420, 3.030 + z * 0.420) for x, z in smooth_outline(GOOSE, 2)], 0.022)), "white", "glaze", lift=0.02)
    p.add(turn(slab([(x * 0.420, 3.030 + z * 0.420) for x, z in ((0.420, 0.900), (0.445, 0.790), (0.640, 0.800))], 0.018)), "orange", "glaze", lift=0.04)
    for s in (1, -1):
        p.add(turn(orb((0.012, 0.006, 0.012), (0.139, s * 0.0115, 3.398), 6, 4)), "black", "matte")
    return _done(p)


# --- 3: Saat Kulesi ---
def _clock(p, s, z, r, minutes):
    """Yan üçgendeki kadran: yaldız çerçeve, emaye yüz, çizgiler, akreple yelkovan."""
    _put(p, _gable(lid(circle(r + 0.030, 20), 0.050, 0.014), s, z), "gold", "gilt", lift=0.04)
    _put(p, _gable(flat([circle(r, 20)], 0.0512), s, z), "cream", "glaze", tones=tone(0.66, 0.0))
    marks = [line((sin(a) * r * (0.70 if k % 3 == 0 else 0.80), cos(a) * r * (0.70 if k % 3 == 0 else 0.80)), (sin(a) * r * 0.92, cos(a) * r * 0.92), r * (0.085 if k % 3 == 0 else 0.045)) for k, a in enumerate(tau * k / 12 for k in range(12))]
    _put(p, _gable(flat(marks, 0.0524), s, z), "black", "matte", tones=tone(0.26, 0.0))
    for a, long, wide, out in ((tau * (minutes / 720), 0.50, 0.110, 0.0540), (tau * (minutes % 60) / 60, 0.78, 0.075, 0.0556)):
        _put(p, _gable(flat([line((-sin(a) * r * 0.14, -cos(a) * r * 0.14), (sin(a) * r * long, cos(a) * r * long), r * wide, r * wide * 0.3)], out), s, z), "black", "matte", tones=tone(0.20, 0.0))
    p.add(_gable(orb((r * 0.085, 0.010, r * 0.085), (0, -0.056, 0), 8, 5), s, z), "gold", "gilt", lift=0.06)


def _cog(p, teeth, r, tooth, thick, at, color, turn=0.0, spokes=5, hub=0.24, rot=(0, 0, HALF)):
    """Ortası açık çarklı dişli; rot verilmezse yana (X) bakar."""
    lay = lambda shape: placed(shape, at, rot)
    outer = gear_shape(teeth, r, tooth)
    spin = lambda q, a: (q[0] * cos(a) + q[1] * sin(a), -q[0] * sin(a) + q[1] * cos(a))
    outer = [spin(q, turn) for q in outer]
    n, hole = len(outer), r * 0.74
    inner = [(x * hole / hypot(x, z), z * hole / hypot(x, z)) for x, z in outer]
    verts = [Vector((x, y, z)) for y in (-thick / 2, thick / 2) for loop in (outer, inner) for x, z in loop]
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces += [[i, j, n + j, n + i], [2 * n + j, 2 * n + i, 3 * n + i, 3 * n + j], [j, i, 2 * n + i, 2 * n + j], [n + i, n + j, 3 * n + j, 3 * n + i]]
    p.add(lay((verts, faces)), color, "gilt", lift=0.02)
    for k in range(spokes):
        a = tau * k / spokes + turn
        p.add(lay(slab(line((sin(a) * r * 0.12, cos(a) * r * 0.12), (sin(a) * r * 0.80, cos(a) * r * 0.80), r * 0.17, r * 0.13), thick * 0.70)), color, "gilt", lift=-0.04)
    p.add(lay(placed(turned([(r * hub, -thick * 0.75), (r * hub, thick * 0.75), (r * hub * 0.5, thick * 0.95)], 12), rot=(HALF, 0, 0))), "gold_dark", "gilt", lift=0.06)


def well_gears():
    """Bakır saclı çatı, yanlarında kadranlar, direkler boru, çıkrığı birbirine geçen dişliler döndürür."""
    p, dice = Piece("well_gears", smooth=42), random.Random(21)
    _masonry(p, dice, moss=False)
    for z in (0.190, 0.545):   # perçinli bakır kuşak
        p.add(turned([(0.780, z - 0.036), (0.806, z - 0.032), (0.806, z + 0.032), (0.780, z + 0.036)], 28), "copper", "gilt")
        _studs(p, z, 0.806, 20)
    for a in (-HALF, HALF):   # basınç göstergesi
        _put(p, _round(lid(circle(0.094, 16), 0.050, 0.012), a, 0.372, 0.785), "gold", "gilt", lift=0.04)
        _put(p, _round(flat([circle(0.074, 16)], 0.0512), a, 0.372, 0.785), "cream", "glaze", tones=tone(0.66, 0.0))
        _put(p, _round(flat([line((sin(b) * 0.046, cos(b) * 0.046), (sin(b) * 0.066, cos(b) * 0.066), 0.009) for b in (-2.0, -1.2, -0.4, 0.4, 1.2, 2.0)], 0.0524), a, 0.372, 0.785), "black", "matte", tones=tone(0.26, 0.0))
        _put(p, _round(flat([line((-0.018, -0.020), (0.038, 0.042), 0.014, 0.004)], 0.0536), a, 0.372, 0.785), "red_dark", "matte", tones=tone(0.60, 0.0))
    _pool(p)
    for s in (1, -1):   # boru direkler
        p.add(turned([(0.058, 0.690), (0.058, 2.160)], 14, (s * POST, 0, 0)), "copper", "gilt", lift=-0.02)
        for z, tall in ((RIM + 0.034, 0.068), (1.120, 0.050), (1.370, 0.050), (1.960, 0.060)):
            p.add(turned([(0.058, z - tall / 2 - 0.006), (0.084, z - tall / 2), (0.084, z + tall / 2), (0.058, z + tall / 2 + 0.006)], 14, (s * POST, 0, 0)), "gold_dark", "gilt", lift=0.04)
        for t in (1, -1):   # dirsekli payandalar
            p.add(wire([(s * POST, t * 0.030, 1.860), (s * POST, t * 0.230, 1.930), (s * POST, t * 0.420, 2.190)], 0.030, 8, 4), "copper", "gilt", lift=0.04)
    # Solda vana
    p.add(tube([(-POST - 0.050, 0, 1.245), (-POST - 0.120, 0, 1.245)], 0.016, 7), "iron", "gilt", lift=0.10)
    p.add(ring(0.088, 0.0145, (-POST - 0.118, 0, 1.245), 14, (0, HALF, 0), 6), "red_dark", "glaze", lift=0.22)
    for k in range(3):
        p.add(placed(box((0.014, 0.020, 0.164), (0, 0, 0), 0.0), (-POST - 0.118, 0, 1.245), (tau * k / 6, 0, 0)), "red_dark", "glaze", lift=0.18)
    _axle(p, "copper", handle=False)
    _cog(p, 16, 0.262, 0.042, 0.040, (0.688, 0, AXLE), "gold", 0.0, 6)   # direklerin içinde: yanından geçenin gözüne girmez
    _cog(p, 9, 0.136, 0.042, 0.040, (0.688, 0.345, AXLE - 0.300), "copper", 0.18, 4, 0.34)
    p.add(tube([(POST, 0.030, AXLE - 0.300), (POST, 0.345, AXLE - 0.300), (0.664, 0.345, AXLE - 0.300)], 0.022, 7), "iron", "gilt", lift=0.06)
    _cog(p, 8, 0.118, 0.036, 0.034, (-0.300, 0, AXLE), "gold_dark", 0.2, 4, 0.40)
    # Zincir ve pirinç kova
    for k in range(7):
        p.add(ring(0.0250, 0.0075, (0, -0.045, AXLE - 0.030 - 0.0395 * k), 9, (HALF, 0, HALF * (k % 2)), 5, (1.0, 1.5)), "iron", "gilt", lift=0.12)
    _reel(p, "iron", 5, 0.050, "gilt", lift=0.06)
    _bucket(p, (0, -0.040, 0.900), "gold_dark", "copper", "gilt", None, False)
    # Çatı: birbirine binen bakır saclar, perçinler, sırtta yarım dişliler
    _ridge_beam(p, "iron", "gilt")
    for s in (1, -1):
        for k in range(6):
            wide = 2 * HALF_ROOF / 6
            x = (k - 2.5) * wide
            p.add(_roof(box((wide + 0.012 * (0 < k < 5), 0.026, LONG + 0.020), (0, 0, 0), 0.006), s, x, LONG / 2 - 0.006, (0.004, -0.004)[k % 2] + dice.uniform(-0.001, 0.001)), "copper", "gilt", lift=dice.uniform(-0.12, 0.06))
            p.add(joined([_roof(placed(_stud(0.016, 0.011), (x + d, -0.016, 0.050), (HALF, 0, 0)), s) for d in (-0.120, -0.040, 0.040, 0.120)]), "gold", "gilt", lift=0.06)
        for k in range(7):
            p.add(_roof(tube([(-HALF_ROOF + 0.012 + k * (2 * HALF_ROOF - 0.024) / 6, -0.018, -0.014), (-HALF_ROOF + 0.012 + k * (2 * HALF_ROOF - 0.024) / 6, -0.018, LONG - 0.010)], 0.0190, 6), s), "gold_dark", "gilt", lift=0.02)
        p.add(_roof(box((2 * HALF_ROOF + 0.030, 0.070, 0.050), (0, 0, 0), 0.012), s, 0, -0.012, -0.006), "iron", "gilt", lift=0.06)
        for k in range(4):   # alttaki kirişler
            p.add(_roof(box((2 * HALF_ROOF - 0.080, 0.044, 0.050), (0, 0, 0), 0.0), s, 0, 0.130 + 0.290 * k, -0.040), "iron", "gilt", lift=-0.06)
    p.add(tube([(-HALF_ROOF - 0.010, 0, RIDGE + 0.014), (HALF_ROOF + 0.010, 0, RIDGE + 0.014)], 0.048, 10), "gold_dark", "gilt", lift=0.02)
    for x, teeth, r in ((0.0, 12, 0.150), (-0.420, 9, 0.095), (0.420, 9, 0.095), (-0.780, 8, 0.068), (0.780, 8, 0.068)):
        half = [(a, max(b, 0.0)) for a, b in gear_shape(teeth, r, r * 0.20) if b > -0.01]
        half.sort(key=lambda q: atan2(q[0], q[1]))
        p.add(slab([(x + a, RIDGE + 0.040 + b) for a, b in half], 0.030), "gold", "gilt", lift=0.04)
        p.add(placed(turned([(r * 0.30, -0.024), (r * 0.30, 0.024)], 10), (x, 0, RIDGE + 0.040 + r * 0.42), (HALF, 0, 0)), "copper", "gilt", lift=0.04)
    for s, minutes in ((1, 2 * 60 + 52), (-1, 10 * 60 + 8)):
        _clock(p, s, 2.300, 0.170, minutes)
        p.add(_gable(slab([(-0.800, SPRING - 2.300 + 0.020), (0.800, SPRING - 2.300 + 0.020), (0.0, RIDGE - 2.300 - 0.029)], 0.034), s, 2.300, -0.026), "iron", "gilt", lift=-0.02)
    return _done(p)


# --- 4: Portreler Köşkü ---
def well_bat():
    """Burma direkler, yamuk koyu çatı, yanlarında kanadını açmış yarasa; bileziğinde mumlar yanar, sudan iki göz bakar."""
    p, dice = Piece("well_bat", smooth=46), random.Random(31)
    _masonry(p, dice, rows=3, count=11, color="kk_stone_dark", lift=(-0.10, 0.20), rim=10, cap="kk_stone_dark", moss=False)
    for k in range(8):   # taşlarda sivri kemerli nişler, içlerinde demir parmaklık
        a = tau * (k + 0.5) / 8
        arch = lambda w, h: [(-w, -h), (w, -h), (w, h * 0.25), (w * 0.62, h * 0.72), (0, h * 1.12), (-w * 0.62, h * 0.72), (-w, h * 0.25)]
        _put(p, _round(lid(arch(0.104, 0.190), 0.034, 0.014), a, 0.350, 0.782), "kk_stone", "matte", lift=0.02)
        _put(p, _round(flat([arch(0.070, 0.152)], 0.0352), a, 0.350, 0.782), "black", "matte", tones=tone(0.12, 0.0))
        for x in (-0.034, 0.0, 0.034):
            _put(p, _round(lid([(x - 0.007, -0.150), (x + 0.007, -0.150), (x + 0.007, 0.120 - abs(x)), (x, 0.150 - abs(x)), (x - 0.007, 0.120 - abs(x))], 0.046, 0.003, -0.030), a, 0.350, 0.782), "iron", "gilt", lift=0.10)
    _pool(p, "amethyst", "jewel", 0.26, 0.62, ((-0.160, -0.160, 0.170), (-0.160, -0.160, 0.255)))
    for s in (1, -1):   # sudan bakan gözler
        at = Vector((-0.160 + s * 0.070, -0.160 - s * 0.020, WATER + 0.018))
        p.add(orb((0.056, 0.056, 0.058), tuple(at), 12, 8), "yellow", "flame", tones=lambda v, t, way: 0.50)
        p.add(orb((0.014, 0.012, 0.032), tuple(at + Vector((0.004, -0.050, 0.020))), 8, 6), "black", "glaze", lift=-0.10)
        p.add(placed(turned([(0.060, 0.0), (0.056, 0.026), (0.034, 0.050), (0, 0.060)], 12), tuple(at + Vector((0, 0.004, 0.006))), (-0.42, 0, 0)), "black", "matte", lift=0.0)
    for s in (1, -1):   # iki kalın ipten burulmuş direk
        for phase in (0.0, pi):
            path = [(s * POST + 0.034 * cos(phase + 7.2 * z), 0.034 * sin(phase + 7.2 * z), z) for z in (0.690 + 0.0735 * k for k in range(21))]
            p.add(tube(path, 0.046, 7), "wood_dark", "glaze", lift=0.02)
        for z, r in ((RIM + 0.030, 0.104), (1.330, 0.092), (2.120, 0.104)):
            p.add(turned([(0.060, z - 0.040), (r, z - 0.030), (r + 0.006, z), (r, z + 0.030), (0.060, z + 0.040)], 12, (s * POST, 0, 0)), "gold_dark", "gilt", lift=0.04)
        for t in (1, -1):
            p.add(wire([(s * POST, t * 0.050, 1.840), (s * POST, t * 0.300, 1.900), (s * POST, t * 0.330, 2.060), (s * POST, t * 0.480, 2.140)], [0.024, 0.022, 0.020, 0.014], 6, 4), "iron", "gilt", lift=0.10)
    _axle(p, "kk_wood", "kk_stone_dark")
    _reel(p, "kk_cream", 7)
    _bucket(p, (0.004, -0.030, 0.900), "iron", "black", "gilt", "kk_cream", False, "kk_water")
    # Mumlar
    for a, tall, r in ((-2.32, 0.150, 0.036), (-2.10, 0.090, 0.040), (-0.84, 0.118, 0.038), (0.72, 0.140, 0.036), (0.95, 0.080, 0.040), (2.35, 0.112, 0.038)):
        at = (cos(a) * 0.715, sin(a) * 0.715, RIM - 0.006)
        p.add(turned([(r * 1.50, 0), (r * 1.35, 0.012), (r, 0.020), (r, tall), (r * 0.80, tall + 0.004), (r * 0.66, tall - 0.012), (0, tall - 0.012)], 10, at, wave=lambda b, rr, z, k: (rr * (1 + 0.10 * sin(3 * b + a)) if k < 2 else rr, z)), "cream", "glaze", lift=-0.02)
        for b, long in ((0.4, 0.5), (2.2, 0.7), (4.0, 0.4)):   # akan mum
            p.add(wire([(at[0] + cos(b) * r, at[1] + sin(b) * r, at[2] + tall), (at[0] + cos(b) * r * 1.10, at[1] + sin(b) * r * 1.10, at[2] + tall * (1 - long * 0.5)), (at[0] + cos(b) * r * 1.06, at[1] + sin(b) * r * 1.06, at[2] + tall * (1 - long))], [0.008, 0.008, 0.011], 5, 2), "cream", "glaze", lift=0.06)
        p.add(tube([(at[0], at[1], at[2] + tall - 0.014), (at[0], at[1], at[2] + tall + 0.016)], 0.004, 4), "black", "matte")
        p.add(turned([(0, 0), (0.013, 0.014), (0.014, 0.026), (0.007, 0.052), (0, 0.074)], 8, (at[0], at[1], at[2] + tall + 0.008)), "flame", "flame", tones=lambda v, t, way, z=at[2] + tall: 0.40 + 5.0 * (v.z - z))
    _boards(p, dice)
    # Yamuk kiremitler: sıraları eğri, birkaçı kaymış
    for s in (1, -1):
        for row in range(5):
            high, x = LONG / 5, -HALF_ROOF - 0.006
            while x < HALF_ROOF - 0.01:
                w = min(dice.uniform(0.165, 0.250), HALF_ROOF + 0.006 - x)
                if HALF_ROOF + 0.006 - x - w < 0.09:
                    w = HALF_ROOF + 0.006 - x
                slip, lean = dice.choice((0, 0, 0, 0.02, 0.05)), dice.uniform(-0.05, 0.05) * (2.2 if dice.random() < 0.12 else 1)
                h = high + 0.060
                tile = lid([(-w / 2 + 0.004, 0), (-w / 2 + 0.004, -h * 0.72), (0, -h), (w / 2 - 0.004, -h * 0.72), (w / 2 - 0.004, 0)], 0.032, 0.008, 0.004)
                tile = Open(placed(Open(([Vector((v.x, v.y + 0.115 * v.z, v.z)) for v in tile[0]], tile[1])), rot=(0, lean, 0)))
                tile = _backed(tile) if row == 0 or x < 0.050 - HALF_ROOF or x + w > HALF_ROOF - 0.050 else tile
                _put(p, _roof(tile, s, x + w / 2, high * (row + 1) + 0.024 - slip + 0.020 * sin(3 * x + row), -0.022), "amethyst", "matte", lift=dice.uniform(-0.30, -0.10))
                x += w
    p.add(tube([(-HALF_ROOF - 0.030, 0, RIDGE + 0.060), (-0.700, 0, RIDGE + 0.006), (0, 0, RIDGE - 0.006), (0.700, 0, RIDGE + 0.006), (HALF_ROOF + 0.030, 0, RIDGE + 0.060)], [0.030, 0.044, 0.048, 0.044, 0.030], 7), "iron", "gilt", lift=0.06)
    for s in (1, -1):   # sırtın iki ucundaki sivri demir, yandaki yarasa ve asılı portre
        p.add(wire([(s * (HALF_ROOF + 0.020), 0, RIDGE + 0.058), (s * (HALF_ROOF + 0.060), 0, RIDGE + 0.120), (s * (HALF_ROOF + 0.010), 0, RIDGE + 0.230)], [0.030, 0.026, 0.003], 6, 4), "iron", "gilt", lift=0.10)
        half = [(x * 1.52, 0.030 + w * 1.10) for x, w in BAT]
        outline = half + [(-x, w) for x, w in half[:0:-1]]
        p.add(_gable(slab(outline, 0.026), s, 2.215, 0.050), "iron", "gilt", tones=lambda v, t, way: 0.24 + 0.30 * t)
        p.add(_gable(orb((0.084, 0.060, 0.150), (0, -0.010, 0.020), 10, 7), s, 2.215, 0.050), "iron", "gilt", tones=lambda v, t, way: 0.18 + 0.26 * t)
        for e in (1, -1):
            p.add(_gable(orb((0.025, 0.014, 0.027), (e * 0.034, -0.064, 0.072), 8, 6), s, 2.215, 0.050), "yellow", "flame", tones=lambda v, t, way: 0.52)
            p.add(_gable(orb((0.006, 0.006, 0.016), (e * 0.031, -0.077, 0.070), 6, 4), s, 2.215, 0.050), "black", "matte")
    return _done(p)


# --- 5: Opera Şatosu ---
def _pick(shape, cells, test):
    """Örtünün yalnızca test(sıra, sütun) doğru olan yüzleri."""
    faces = [f for f, cell in zip(shape[1], cells) if test(*cell)]
    at = {i: k for k, i in enumerate(sorted({i for f in faces for i in f}))}
    return Open(([shape[0][i] for i in at], [[at[i] for i in f] for f in faces]))


def _rose(p, at, r, color, way=UP, fine=False):
    """Yaprakları iç içe açmış gül."""
    turn = Vector(way).to_track_quat("Z", "Y").to_euler()
    if fine:
        rows = [(0.20, 0), (0.86, 0.22, 0.10), (1.00, 0.62, 0.16), (0.70, 0.72, 0.12), (0.60, 0.52), (0.64, 0.94, 0.14), (0.36, 0.98, 0.10), (0.24, 0.80), (0.18, 1.06), (0, 1.02)]
        p.add(placed(turned([(q[0] * r, q[1] * r, *q[2:]) for q in rows], 8, lobes=4), tuple(at), turn), color, "matte", lift=0.02)
        return
    for size, low, rise, spin in ((1.0, 0.10, 0.34, 0.0), (0.72, 0.34, 0.36, 0.63), (0.42, 0.62, 0.30, 0.20)):   # üç kat yaprak, arkası yoktur
        rim = [Vector((cos(a) * r * size * q, sin(a) * r * size * q, r * (low + rise * q))) for a, q in ((tau * k / 10 + spin, 1.0 if k % 2 else 0.74) for k in range(10))]
        _put(p, Open(placed((rim + [Vector((0, 0, r * low))], [[k, (k + 1) % 10, 10] for k in range(10)]), tuple(at), turn)), color, "matte", tones=lambda v, t, way, d=size: 0.34 + 0.30 * (1 - d) + 0.22 * t)


def well_lyre():
    """Mermer fıskiye gibi dilimli gövde, gül çelenkleri, kurdele sarılı sütunlar; çatısı sırma püsküllü kadife perde."""
    p, dice = Piece("well_lyre", smooth=50), random.Random(47)
    white = lambda v, t, way: 0.30 + 0.34 * t
    p.add(turned([(0.700, 0.0), (0.862, 0.0), (0.866, 0.040), (0.830, 0.074), (0.790, 0.084)], 36), "cream", "glaze", tones=white)
    p.add(turned([(0.700, 0.070), (0.770, 0.080, 0.035), (0.805, 0.210, 0.085), (0.800, 0.400, 0.085), (0.745, 0.560, 0.040), (0.735, 0.610)], 64, lobes=16), "cream", "glaze",
          tones=lambda v, t, way: 0.26 + 0.20 * t + 0.20 * abs(cos(8 * atan2(v.y, v.x))) ** 0.7)
    p.add(turned([(0.700, 0.580), (0.770, 0.586), (0.782, 0.604), (0.770, 0.622), (0.700, 0.628)], 36), "gold", "gilt", lift=0.04)
    _put(p, Open(turned([(0.700, 0.622), (0.770, 0.626), (0.826, RIM - 0.060), (0.826, RIM - 0.022), (0.800, RIM), (INNER + 0.016, RIM), (INNER, RIM - 0.010), (INNER, 0.400)], 36)), "cream", "glaze", tones=white)
    for k in range(8):   # altın yıldızdan yıldıza sarkan gül çelengi
        a, step = tau * (k + 0.5) / 8, tau / 8
        sag = [(a + step * t, 0.545 - 0.150 * sin(pi * t)) for t in (j / 8 for j in range(9))]
        p.add(tube([(cos(c) * 0.818, sin(c) * 0.818, z) for c, z in sag], 0.0160, 5), "green", "matte", lift=0.04)
        for j in (2, 4, 6):
            c, z = sag[j]
            _rose(p, (cos(c) * 0.820, sin(c) * 0.820, z), 0.040 if j == 4 else 0.032, "pink" if j == 4 else "red", (cos(c), sin(c), 0.15))
        _put(p, _round(dome(star(6, 0.046, 0.030), 0.010, 0.018, loops=(1.0,)), a, 0.548, 0.806), "gold", "gilt", lift=0.06)
    _pool(p, ripples=((0.10, -0.12, 0.17), (0.10, -0.12, 0.30)))
    for k in range(10):   # yüzen yapraklar
        a, r = 2.39996 * k + 0.4, 0.16 + 0.040 * k
        p.add(placed(orb((0.042, 0.027, 0.006), (0, 0, 0), 6, 3), (cos(a) * r, sin(a) * r, WATER + 0.006), (dice.uniform(-0.12, 0.12), dice.uniform(-0.12, 0.12), dice.uniform(0, tau))), ("pink", "red", "pink")[k % 3], "matte", lift=0.10)
    for s in (1, -1):   # sütunlar
        p.add(turned([(0.096, RIM - 0.010), (0.096, RIM + 0.034), (0.078, RIM + 0.050), (0.084, RIM + 0.070), (0.060, RIM + 0.092), (0.066, 1.300), (0.058, 2.000)], 14, (s * POST, 0, 0)), "cream", "glaze", tones=white)
        p.add(turned([(0.058, 1.985), (0.076, 1.996), (0.064, 2.014), (0.070, 2.040), (0.108, 2.100), (0.108, 2.124), (0.070, 2.130)], 14, (s * POST, 0, 0)), "gold", "gilt", lift=0.04)
        helix = [(s * POST + cos(a) * 0.067, sin(a) * 0.067, RIM + 0.120 + 1.080 * a / (tau * 3.0)) for a in (tau * 3.0 * k / 27 for k in range(28))]
        p.add(tube(helix, 0.0130, 4), "red", "matte", lift=0.10)
        for k in range(4):
            c = helix[3 + 7 * k]
            _rose(p, c, 0.030, "pink" if k % 2 else "red", (c[0] - s * POST, c[1], 0.02))
        for t in (1, -1):
            p.add(wire([(s * POST, t * 0.050, 1.990), (s * POST, t * 0.230, 1.965), (s * POST, t * 0.360, 2.090), (s * POST, t * 0.480, 2.190), (s * POST, t * 0.400, 2.240), (s * POST, t * 0.350, 2.170)], [0.018, 0.020, 0.018, 0.015, 0.012, 0.016], 5, 3), "gold", "gilt", lift=0.06)
    # Çıkrık: yaldız çark, sırma ip, gül dolu altın kova
    _axle(p, "cream", handle=False)
    p.add(ring(0.150, 0.0150, (0.935, 0, AXLE), 18, (0, HALF, 0), 5), "gold", "gilt", lift=0.04)
    for k in range(3):
        p.add(placed(box((0.012, 0.018, 0.290), (0, 0, 0), 0.0), (0.935, 0, AXLE), (pi * k / 3, 0, 0)), "gold", "gilt", lift=0.02)
    p.add(placed(turned([(0.030, -0.045), (0.030, 0.016), (0.018, 0.028), (0, 0.032)], 10), (0.935, 0, AXLE), (0, HALF, 0)), "gold", "gilt", lift=0.06)
    p.add(placed(turned([(0.012, 0), (0.022, 0.012), (0.018, 0.034), (0, 0.044)], 8), (0.945, 0, AXLE + 0.150), (0, HALF, 0)), "red", "glaze", lift=0.06)
    _reel(p, "gold", 8, kind="gilt", lift=-0.02)
    _bucket(p, (0.004, -0.030, 0.900), "gold", "gold_dark", "gilt", None, False, None)
    p.add(tube([(0, -0.058, AXLE), (0.002, -0.050, AXLE - 0.14), (0.004, -0.035, 1.312)], 0.0130, 6), "gold", "gilt", lift=-0.10)
    for k in range(6):
        a, r = tau * k / 5, 0.0 if k == 5 else 0.078
        _rose(p, (0.004 + cos(a) * r, -0.030 + sin(a) * r, 1.145 + (0.030 if k == 5 else 0.0)), 0.056, ("red", "pink")[k % 2], (cos(a) * r * 5, sin(a) * r * 5, 1), True)
    # Kadife: sırttan saçağa dökülen kıvrımlar, dilimli eteği, sırma şeritleri ve püskülleri
    folds, cols = 11, 44
    fold = lambda x: cos(tau * folds * (x + HALF_ROOF) / (2 * HALF_ROOF))
    velvet = lambda v, t, way: 0.27 + 0.15 * fold(v.x) + 0.20 * t
    for s in (1, -1):
        spot = lambda x, up, out: _roof(([Vector((0, 0, 0))], []), s, x, up, out)[0][0]
        hang = lambda t: 0.030 - 0.050 * sin(pi * t)
        rows = [[spot(x, LONG * t, hang(t) + 0.017 * fold(x) * (1 - 0.75 * t)) for x in (-HALF_ROOF + 2 * HALF_ROOF * j / cols for j in range(cols + 1))] for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
        p.add(_cloth(rows, 0.016)[0], "red", "matte", tones=velvet)
        edge = rows[0]
        drop = [min(0.150 + 0.060 * abs(sin(pi * j / (cols / 8))) ** 0.8, _head_room(q.x) + 0.020 + 0.012 * abs(sin(pi * j / (cols / 8)))) for j, q in enumerate(edge)]   # etek saçaktan dik iner, sahne perdesi gibi köşelerde toplanır
        skirt = [[q + Vector((0, s * (0.010 + 0.010 * fold(q.x) * t), -drop[j] * t + 0.012)) for j, q in enumerate(edge)] for t in (1.0, 0.86, 0.12, 0.0)]
        shape, cells = _cloth(skirt, 0.018)
        _put(p, _pick(shape, cells, lambda i, j: i == 1), "red", "matte", tones=velvet)
        _put(p, _pick(shape, cells, lambda i, j: i != 1), "gold", "gilt", lift=0.02)
        for k in range(9):   # dilimlerin arasındaki püsküller
            q = skirt[0][round(k * cols / 8)]
            if _head_room(q.x) < 0.10:   # toplandığı yerde püskülün yerini yaldız düğme alır
                p.add(orb((0.020, 0.014, 0.020), (min(max(q.x, -HALF_ROOF + 0.020), HALF_ROOF - 0.020), q.y + s * 0.006, q.z + 0.016), 8, 5), "gold", "gilt", lift=0.06)
                continue
            p.add(turned([(0.008, 0.016), (0.021, 0.0), (0.013, -0.016), (0.027, -0.070), (0, -0.074)], 7, (min(max(q.x, -HALF_ROOF + 0.020), HALF_ROOF - 0.020), q.y + s * 0.004, q.z - 0.004)), "gold", "gilt", lift=0.06)
        for x in (1, -1):   # yan kenarların kordonu
            p.add(tube([tuple(spot(x * HALF_ROOF, LONG * k / 6, hang(k / 6) + 0.012)) for k in range(7)], 0.0210, 6), "gold", "gilt", lift=0.04)
    p.add(tube([(-HALF_ROOF - 0.040, 0, RIDGE + 0.020), (HALF_ROOF + 0.040, 0, RIDGE + 0.020)], 0.034, 10), "gold", "gilt", lift=0.02)
    for x, size in ((-HALF_ROOF, 1.0), (0.0, 1.35), (HALF_ROOF, 1.0)):
        p.add(turned([(0.030 * size, 0), (0.050 * size, 0.016 * size), (0.024 * size, 0.040 * size), (0.052 * size, 0.090 * size), (0.040 * size, 0.130 * size), (0.012 * size, 0.158 * size), (0.016 * size, 0.172 * size), (0, 0.230 * size)], 10, (x, 0, RIDGE + 0.034)), "gold", "gilt", lift=0.06)
    for s in (1, -1):   # yan üçgenlerde lir
        _lyre(lambda shape, color, kind="gilt", s=s, **more: p.add(_gable(placed(shape, scale=0.78), s, 2.130, -0.040), color, kind, **more))
        p.add(_gable(tube([(-0.560, 0, 0), (0.560, 0, 0)], 0.018, 6), s, 2.125, -0.040), "gold", "gilt", lift=0.02)
    return _done(p)


# --- 6: Korsan Kalesi ---
SKULL = smooth_outline([(0.0, 0.215), (0.130, 0.180), (0.172, 0.075), (0.150, -0.020), (0.092, -0.058), (0.086, -0.134), (0.0, -0.146), (-0.086, -0.134), (-0.092, -0.058), (-0.150, -0.020), (-0.172, 0.075), (-0.130, 0.180)], 2)


def well_helm():
    """Fıçıdan gövde, direk ve yelken beziyle örtülü çatı, dümenden çıkrık; suyundan bir ahtapot kolu uzanır."""
    p, dice = Piece("well_helm", smooth=46), random.Random(53)
    n, heights = 18, (0.0, 0.180, 0.370, 0.560, RIM - 0.030)
    bulge = lambda z: 0.800 + 0.048 * (1 - ((z - 0.360) / 0.360) ** 2)
    p.add(turned([(0.745, 0.010), (0.745, RIM - 0.060), (INNER, RIM - 0.060), (INNER, 0.400), (0.700, 0.300)], 28), "kk_black", "matte", lift=-0.10)
    for k in range(n):   # fıçı tahtaları
        a, half = tau * k / n, pi / n - 0.008
        verts, faces = [], []
        top = dice.uniform(-0.012, 0.0)
        for i, z in enumerate(heights):
            r = bulge(z)
            zz = z + (top if i == len(heights) - 1 else 0.0)
            verts += [Vector((cos(a + d) * q, sin(a + d) * q, zz)) for d, q in ((-half, r - 0.010), (-half * 0.84, r), (half * 0.84, r), (half, r - 0.010), (half, r - 0.190), (-half, r - 0.190))]
        for i in range(len(heights) - 1):
            faces += [[6 * i + j, 6 * i + (j + 1) % 6, 6 * i + 6 + (j + 1) % 6, 6 * i + 6 + j] for j in range(6)]
        faces += [[5, 4, 3, 2, 1, 0], [6 * (len(heights) - 1) + j for j in range(6)]]
        p.add((verts, faces), ("kk_wood", "kk_wood_light", "kk_wood")[k % 3], "matte", lift=dice.uniform(-0.14, 0.06))
    for z in (0.085, 0.300, 0.560):   # demir çemberler
        r = bulge(z)
        p.add(turned([(r - 0.020, z - 0.032), (r + 0.011, z - 0.030), (r + 0.011, z + 0.030), (r - 0.020, z + 0.032)], 36), "iron", "gilt", lift=0.02)
        _studs(p, z, r + 0.010, 9, (0.016, 0.011), "gold_dark", 0.5)
    for z, r in ((RIM - 0.030, 0.760), (RIM - 0.036, 0.690)):   # bileziği saran halat
        p.add(ring(r, 0.040, (0, 0, z), 36, (0, 0, 0), 6), "kk_cream", "matte", tones=lambda v, t, way: 0.34 + 0.30 * t + 0.16 * sin(34 * atan2(v.y, v.x) + 40 * v.z))
    _pool(p, ripples=((-0.250, -0.150, 0.160), (-0.250, -0.150, 0.260)))
    # Ahtapotun kolu: sudan çıkar, halatın üstünden dolanır, ucu kıvrılır
    path = [(-0.230, -0.130, 0.600), (-0.240, -0.160, 0.800), (-0.300, -0.300, 0.960), (-0.390, -0.480, 0.970), (-0.430, -0.620, 0.860), (-0.330, -0.690, 0.800), (-0.180, -0.710, 0.820), (-0.060, -0.690, 0.890), (-0.030, -0.650, 0.970), (-0.090, -0.630, 1.010), (-0.130, -0.640, 0.965)]
    radii = [0.078, 0.074, 0.068, 0.060, 0.052, 0.044, 0.036, 0.029, 0.022, 0.016, 0.006]
    arm = curve(path, 4)
    thick = [radii[min(int(k / 4), 9)] + (radii[min(int(k / 4) + 1, 10)] - radii[min(int(k / 4), 9)]) * (k / 4 % 1) for k in range(len(arm))]
    p.add(tube(arm, thick, 9), "orange", "glaze", lift=-0.06)
    for k in range(3, len(arm) - 3, 2):   # vantuzlar kıvrımın içinde
        along = (arm[k + 1] - arm[k - 1]).normalized()
        bend = arm[min(k + 4, len(arm) - 1)] + arm[max(k - 4, 0)] - 2 * arm[k]
        inner = (bend - along * bend.dot(along)).normalized()
        side = along.cross(inner)
        for e in (1, -1):
            way = (inner + side * 0.42 * e).normalized()
            p.add(placed(turned([(thick[k] * 0.42, 0), (thick[k] * 0.46, thick[k] * 0.12), (thick[k] * 0.22, thick[k] * 0.10), (0, thick[k] * 0.04)], 6), tuple(arm[k] + way * thick[k] * 0.93), way.to_track_quat("Z", "Y").to_euler()), "cream", "glaze", lift=0.04)
    for s in (1, -1):   # direkler, halat sargıları
        p.add(turned([(0.078, 0.690), (0.074, 1.400), (0.064, 2.220)], 14, (s * POST, 0, 0)), "kk_wood", "matte", lift=0.02)
        for low, turns in ((0.790, 4), (1.960, 4)):
            rope = []
            for k in range(turns):
                rope += [(0.080, low + 0.044 * k), (0.096, low + 0.022 + 0.044 * k)]
            p.add(turned([(0.060, low - 0.004)] + rope + [(0.080, low + 0.044 * turns), (0.060, low + 0.044 * turns + 0.004)], 12, (s * POST, 0, 0)), "kk_cream", "matte", lift=-0.06)
        p.add(tube([(s * POST, -0.560, 2.120), (s * POST, 0.560, 2.120)], [0.030, 0.030], 8), "kk_wood", "matte", lift=0.06)
        for t in (1, -1):   # seren ipleri
            p.add(tube([(s * POST, t * 0.540, 2.120), (s * POST, t * 0.030, 1.760)], 0.010, 5), "kk_cream", "matte", lift=-0.10)
    _axle(p, handle=False)
    _reel(p, "kk_cream", 11)
    lay = lambda shape: placed(shape, (0.930, 0, AXLE), (0, 0, HALF))   # dümen
    p.add(lay(ring(0.215, 0.0225, (0, 0, 0), 24, (HALF, 0, 0), 7)), "wood_light", "glaze", lift=0.02)
    p.add(lay(ring(0.215, 0.0120, (0, -0.0200, 0), 24, (HALF, 0, 0), 4)), "gold", "gilt", lift=0.06)
    for k in range(8):
        a = tau * k / 8 + 0.20
        p.add(lay(placed(turned([(0.013, 0.030), (0.017, 0.110), (0.012, 0.190), (0.014, 0.240), (0.021, 0.275), (0.016, 0.320), (0, 0.332)], 7), rot=(0, a, 0))), "wood", "glaze", lift=0.06)
    p.add(lay(placed(turned([(0.052, -0.030), (0.052, 0.022), (0.030, 0.040), (0, 0.046)], 12), rot=(HALF, 0, 0))), "gold", "gilt", lift=0.04)
    _bucket(p, (0.004, -0.030, 0.900))
    # Yelken bezi: direklerin arasında göbek yapar; yamalı, kenarı halatlı
    sag = lambda x, up: 0.062 * sin(pi * min(max(up / LONG, 0), 1)) * (1 - 0.45 * (x / HALF_ROOF) ** 2) + 0.012 * sin(5.5 * x + 3 * up)
    cols = 18
    for s in (1, -1):
        rows = [[_roof(([Vector((0, 0, 0))], []), s, x, up, 0.022 - sag(x, up))[0][0] for x in (-HALF_ROOF + 2 * HALF_ROOF * j / cols for j in range(cols + 1))] for up in (LONG * i / 7 for i in range(8))]
        shape, cells = _cloth(rows, 0.014)
        p.add(shape, "cream", "matte", tones=lambda v, t, way: 0.18 + 0.40 * t + 0.03 * sin(v.x * 42))
        draped = lambda shape, x, up, out=0.004: (lambda q: Open(q) if isinstance(shape, Open) else q)(_roof((([Vector((v.x, v.y - 0.022 - out + sag(x + v.x, up + v.z), v.z)) for v in shape[0]]), *shape[1:]), s, x, up))
        fine = lambda outline: [(outline[i][0] + (outline[(i + 1) % len(outline)][0] - outline[i][0]) * t, outline[i][1] + (outline[(i + 1) % len(outline)][1] - outline[i][1]) * t) for i in range(len(outline)) for t in (0.0, 0.5)]
        # Kuru kafa ve çapraz kemikler; aşağıdan basık göründüğü için uzun çizilir
        tall, mid = 1.42, 0.570
        for side in (1, -1):
            ends = [moved(circle(0.050, 9), side * x + side * dx, (z + dz) * tall) for x, z in ((-0.345, -0.200), (0.345, 0.130)) for dx, dz in ((-0.020, 0.030), (0.020, -0.030))]
            bone = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in (((side * -0.345, -0.200 * tall - 0.026), (side * 0.345, 0.130 * tall - 0.026)), ((side * 0.345, 0.130 * tall + 0.026), (side * -0.345, -0.200 * tall + 0.026))) for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
            for k, outline in enumerate([bone] + ends):
                _put(p, draped(lid(outline, 0.008 + 0.002 * (side > 0), 0.002, 0.004), 0, mid), "black", "matte", lift=0.08)
        skull = [(x * 1.16, z * 1.16 * tall) for x, z in SKULL]
        _put(p, draped(dome(skull, 0.012, 0.014, (0, 0.05), (1.0, 0.72, 0.36)), 0, mid), "black", "matte", lift=0.10)
        rise = lambda x, z: 0.0135 + 0.014 * (1 - min(hypot(x / 0.20, (z - 0.05) / (0.21 * tall)), 1.0) ** 2.2)
        holes = [moved(circle(0.046, 9, squash=1.15 * tall), e * 0.078, 0.066 * tall) for e in (1, -1)] + [[(0.0, 0.008 * tall), (0.028, -0.042 * tall), (-0.028, -0.042 * tall)]] + [line((x, -0.100 * tall), (x, -0.152 * tall), 0.012) for x in (-0.050, -0.017, 0.017, 0.050)]
        for hole in holes:
            x, z = sum(q[0] for q in hole) / len(hole), sum(q[1] for q in hole) / len(hole)
            _put(p, draped(flat([hole], rise(x, z) + 0.0025), 0, mid), "cream", "matte", tones=tone(0.56, 0.0))
        for x, up, w, h, color, lean in ((0.760, 0.300, 0.150, 0.130, "red", 0.14), (-0.800, 0.760, 0.140, 0.150, "teal", -0.10), (-0.720, 0.200, 0.115, 0.105, "orange", 0.20)):   # yamalar ve dikişleri
            x = x * -s
            square = [(cos(lean) * a - sin(lean) * b, sin(lean) * a + cos(lean) * b) for a, b in ((-w, -h), (w, -h), (w, h), (-w, h))]
            _put(p, draped(lid(square, 0.008, 0.003, 0.004), x, up), color, "matte", lift=0.0)
            stitches = []
            for (ax, az), (bx, bz) in zip(square, square[1:] + square[:1]):
                for t in (0.12, 0.37, 0.62, 0.87):
                    cx, cz = ax + (bx - ax) * t, az + (bz - az) * t
                    stitches.append(line((cx * 0.86, cz * 0.86), (cx * 1.12, cz * 1.12), 0.011))
            _put(p, draped(flat(stitches, 0.0096), x, up), "cream", "matte", tones=tone(0.66, 0.0))
        hem = [draped(([Vector((0, 0, 0))], []), x, 0.0, -0.004)[0][0] for x in (-HALF_ROOF + 2 * HALF_ROOF * j / 14 for j in range(15))]
        p.add(tube([tuple(q) for q in hem], 0.0190, 6), "kk_cream", "matte", lift=-0.10)
        for side in (1, -1):
            p.add(tube([tuple(draped(([Vector((0, 0, 0))], []), side * HALF_ROOF, LONG * k / 8, -0.004)[0][0]) for k in range(9)], 0.0190, 6), "kk_cream", "matte", lift=-0.10)
    p.add(tube([(-HALF_ROOF - 0.060, 0, RIDGE + 0.010), (HALF_ROOF + 0.060, 0, RIDGE + 0.010)], [0.036, 0.036], 10), "kk_wood", "matte", lift=0.10)
    for x in (-HALF_ROOF + 0.020, -0.400, 0.400, HALF_ROOF - 0.020):
        for d in (-0.018, 0.018):
            p.add(ring(0.044, 0.0130, (x + d, 0, RIDGE + 0.008), 12, (0, HALF, 0), 5), "kk_cream", "matte", lift=-0.06)
    # Sırttaki korsan bayrağı
    p.add(turned([(0.016, RIDGE), (0.013, 3.330), (0.022, 3.340), (0.022, 3.362), (0, 3.376)], 8, (-0.700, 0, 0)), "kk_wood", "matte", lift=0.10)
    flag = [[(-0.690 + 0.400 * j / 8, 0.030 * sin(1.3 * j) * j / 8, z + 0.012 * sin(0.9 * j)) for j in range(9)] for z in (3.060, 3.190, 3.320)]
    shape, _ = _cloth(flag, 0.008)
    p.add(shape, "black", "matte", lift=0.06)
    for way in (1, -1):
        wave = lambda v: Vector((v.x, 0.030 * sin(1.3 * (v.x + 0.690) / 0.050) * (v.x + 0.690) / 0.400 + (-0.0105 if way > 0 else 0.0025), v.z))
        skull = [(x * 0.42 * way, z * 0.42) for x, z in SKULL]
        outline = [Vector((-0.500 + x, 0, 3.190 + z)) for x, z in skull]
        mid = Vector((-0.500, 0, 3.190))
        verts = [wave(q) for q in outline] + [wave(mid)]
        m = len(outline)
        _put(p, Open((verts, [[i, (i + 1) % m, m] if way > 0 else [i, (i + 1) % m, m] for i in range(m)])), "white", "matte", tones=tone(0.60, 0.0))
    return _done(p)


# --- 7: Buz Şatosu ---
def well_frost():
    """Buz kalıplarından gövde, donmuş su ve balıkçı deliği, çatısında kalın kar, saçağında buz sarkıtları, direğinde atkı."""
    p, dice = Piece("well_frost", smooth=50), random.Random(61)
    ice = lambda v, t, way: 0.34 + 0.34 * t + 0.10 * way.x
    snow = lambda v, t, way: 0.36 + 0.24 * t + 0.26 * max(way.z, 0)
    p.add(turned([(0.690, 0.010), (0.715, 0.020), (0.715, 0.640), (INNER, 0.640), (INNER, 0.300), (0.650, 0.100)], 28), "white", "matte", lift=-0.24)
    for row in range(3):
        count, tall = 11, 0.196
        for k in range(count):
            a = tau * (k + 0.5 * (row % 2)) / count
            block = box((tau * 0.752 / count - 0.012, 0.150 + dice.uniform(-0.014, 0.014), tall - 0.010), (cos(a) * 0.715, sin(a) * 0.715, 0.070 + tall * (row + 0.5)), 0.030, (dice.uniform(-0.03, 0.03), dice.uniform(-0.03, 0.03), a - HALF))
            p.add(block, "blue", "jewel", tones=lambda v, t, way, d=dice.uniform(-0.10, 0.08): ice(v, t, way) + d)
    bump = lambda a, seed: 0.5 + 0.30 * sin(5 * a + seed) + 0.20 * sin(11 * a + 2.3 * seed)
    p.add(turned([(0.700, 0.0), (0.868, 0.0), (0.862, 0.030), (0.810, 0.085), (0.760, 0.110)], 36, wave=lambda a, r, z, k: (r - 0.030 * bump(a, 1.0) * (k in (1, 2, 3)), z * (0.70 + 0.75 * bump(a, 2.0)))), "white", "matte", tones=snow)
    p.add(turned([(0.740, RIM - 0.110), (0.800, RIM - 0.100), (0.822, RIM - 0.050), (0.780, RIM - 0.006), (0.700, RIM + 0.004), (0.640, RIM - 0.018), (INNER - 0.004, 0.668), (0.625, 0.600)], 36,
                 wave=lambda a, r, z, k: (r + (0.016 * bump(a, 4.0) if k in (2, 3) else 0.0), z + (0.022 * (bump(a, 3.0) - 0.5) if k in (3, 4, 5) else -0.030 * bump(a, 5.0) if k in (0, 1) else 0.0))), "white", "matte", tones=snow)
    # Donmuş su, çatlakları ve delik
    p.add(turned([(INNER + 0.010, WATER), (0, WATER)], 24), "diamond", "jewel", tones=lambda v, t, way: 0.46 - 0.10 * hypot(v.x - 0.2, v.y + 0.18))
    hole = Vector((0.210, -0.190, WATER))
    cracks = []
    for a, long in ((2.2, 0.55), (3.0, 0.62), (3.9, 0.30), (0.9, 0.30), (1.6, 0.44)):
        q = [(hole.x + cos(a + 0.16 * (-1) ** k) * (0.120 + long * k / 3), hole.y + sin(a + 0.16 * (-1) ** k) * (0.120 + long * k / 3)) for k in range(4)]
        cracks += [(b, c, 0.016 - 0.005 * k) for k, (b, c) in enumerate(zip(q, q[1:])) if hypot(*c) < INNER - 0.02]
    for b, c, wide in cracks:
        outline = line(b, c, wide, max(wide - 0.005, 0.003))
        _put(p, Open(([Vector((x, y, WATER + 0.0012)) for x, y in outline], [[0, 1, 2, 3]])), "white", "matte", tones=tone(0.80, 0.0))
    p.add(turned([(0.118, WATER + 0.0020), (0, WATER + 0.0020)], 14, (hole.x, hole.y, 0)), "blue_dark", "glaze", tones=tone(0.20, 0.0))
    for k in range(10):
        a = tau * k / 10
        p.add(box((0.072, 0.045, 0.040), (hole.x + cos(a) * 0.132, hole.y + sin(a) * 0.132, WATER + 0.014), 0.012, (dice.uniform(-0.3, 0.3), dice.uniform(-0.3, 0.3), a - HALF)), "diamond", "jewel", lift=dice.uniform(-0.06, 0.10))
    for lean in (0.5, -0.5):   # olta ayağı, misinası ve bayrağı
        p.add(tube([(hole.x + sin(lean) * 0.300, hole.y + 0.140, WATER - 0.010), (hole.x - sin(lean) * 0.070, hole.y + 0.135, WATER + 0.300)], 0.010, 6), "wood_light", "matte", lift=0.04)
    p.add(wire([(hole.x - 0.020, hole.y + 0.330, WATER + 0.110), (hole.x, hole.y + 0.140, WATER + 0.265), (hole.x + 0.004, hole.y - 0.010, WATER + 0.300)], [0.010, 0.008, 0.005], 6, 3), "red", "glaze", lift=0.06)
    p.add(tube([(hole.x + 0.004, hole.y - 0.010, WATER + 0.300), (hole.x + 0.004, hole.y - 0.010, WATER + 0.002)], 0.0035, 4), "white", "matte", lift=0.10)
    p.add(tube([(hole.x - 0.020, hole.y + 0.330, WATER + 0.110), (hole.x - 0.022, hole.y + 0.335, WATER + 0.400)], 0.007, 5), "wood_light", "matte")
    p.add(placed(slab([(0.0, 0.0), (0.110, 0.040), (0.0, 0.085)], 0.007), (hole.x - 0.020, hole.y + 0.335, WATER + 0.310), (0, 0, -0.5)), "red", "matte", lift=0.06)
    _posts(p)
    # Atkı
    for z, tilt in ((1.300, 0.10), (1.240, -0.06)):
        p.add(placed(ring(0.098, 0.036, (0, 0, 0), 14, (0, 0, 0), 7), (POST, 0, z), (tilt, 0.05, 0)), ["red" if (k // 7) % 4 < 3 else "cream" for k in range(14 * 7)], "matte", lift=0.04)
    for x, y, long, lean in ((POST - 0.030, -0.128, 0.300, 0.05), (POST + 0.035, -0.120, 0.230, -0.12)):
        tail = [[(x + side * 0.042 + lean * (1 - t) * long, y - 0.012 * sin(3 * t), 1.240 - long + long * t) for side in (-1, 1)] for t in (k / 7 for k in range(8))]
        shape, cells = _cloth(tail, 0.022)
        p.add(shape, ["cream" if i in (0, 3) else "red" for i, j in cells], "matte", lift=0.02)
        p.add(joined([tube([(x + (d - 1.5) * 0.024 + lean * long, y, 1.240 - long), (x + (d - 1.5) * 0.026 + lean * long * 1.1, y - 0.006, 1.240 - long - 0.040)], 0.007, 4) for d in range(4)]), "cream", "matte", lift=0.04)
    _axle(p)
    _reel(p)
    _bucket(p, (0.004, -0.030, 0.900), water=None)
    p.add(turned([(0.132, 0.225), (0.120, 0.270), (0.060, 0.300), (0, 0.306)], 14, (0.004, -0.030, 0.900)), "white", "matte", tones=snow)
    drops = [(x, -0.030 + 0.020 * sin(9 * x), AXLE - 0.036, t, r) for x, t, r in ((-0.600, 0.130, 0.016), (-0.470, 0.210, 0.021), (-0.330, 0.110, 0.015), (0.300, 0.170, 0.019), (0.440, 0.100, 0.014), (0.580, 0.190, 0.020))]
    for s in (1, -1):   # saçağın sarkıtları
        for k in range(15):
            x = -1.060 + 2.120 * k / 14 + dice.uniform(-0.03, 0.03)
            drops.append((x, s * (EAVE - 0.010), SPRING - 0.020, min(dice.uniform(0.07, 0.24), _head_room(x)), dice.uniform(0.016, 0.026)))
    p.add(joined([turned([(r, 0.020), (r * 0.94, 0), (r * 0.60, -t * 0.5), (0, -t)], 6, (x, y, z)) for x, y, z, t, r in drops]), "diamond", "jewel", tones=ice)
    _boards(p, dice)
    for s in (1, -1):   # karın altından görünen en alt sıra
        for k in range(10):
            w = 2 * HALF_ROOF / 10
            p.add(_roof(box((w - 0.010, 0.030, 0.260), (0, 0, 0), 0.007), s, (k - 4.5) * w, 0.110, -0.012 + dice.uniform(-0.003, 0.003)), "kk_wood", "matte", lift=dice.uniform(-0.14, 0.10))
        cols = 24
        edge = lambda j: 0.120 + 0.060 * sin(0.72 * j + s) + 0.034 * sin(1.35 * j + 2)
        outs = (0.0, 0.085, 0.128, 0.138, 0.140, 0.132, 0.120)
        rows = []
        for i, t in enumerate((0.0, 0.015, 0.090, 0.30, 0.55, 0.80, 1.0)):
            row = []
            for j in range(cols + 1):
                x = (-HALF_ROOF - 0.030 + (2 * HALF_ROOF + 0.060) * j / cols)
                up = edge(j) + (LONG - edge(j)) * t
                out = outs[i] * (0.94 + 0.10 * sin(0.9 * j + 1.3 * i) + 0.08 * sin(0.5 * j)) * (0.45 if j in (0, cols) else 0.85 if j in (1, cols - 1) else 1.0)
                row.append(_roof(([Vector((0, 0, 0))], []), s, x, up, 0.006 + out)[0][0])
            rows.append(row)
        flat_ = [[_roof(([Vector((0, 0, 0))], []), s, (-HALF_ROOF - 0.030 + (2 * HALF_ROOF + 0.060) * j / cols), edge(j) + (LONG - edge(j)) * t, -0.035)[0][0] for j in range(cols + 1)] for t in (0.0, 0.015, 0.090, 0.30, 0.55, 0.80, 1.0)]
        n, m = len(rows), cols + 1
        verts = [q for row in rows[1:] for q in row] + [q for q in flat_[0]] + [flat_[-1][0], flat_[-1][-1]]
        faces = [[(i) * m + j, (i) * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j] for i in range(n - 2) for j in range(cols)]
        base = (n - 1) * m
        faces += [[base + j, base + j + 1, j + 1, j] for j in range(cols)]
        for j, turn in ((0, 1), (cols, -1)):
            side = [base + j] + [i * m + j for i in range(n - 1)] + [base + m + (0 if j == 0 else 1)]
            faces.append(side if turn > 0 else side[::-1])
        faces.append([base + j for j in range(cols, -1, -1)] + [base + m, base + m + 1])   # tahtaların dışına taşan altı
        _put(p, Open((verts, faces)), "white", "matte", tones=snow)
    p.add(tube([(-HALF_ROOF - 0.032 + (2 * HALF_ROOF + 0.064) * k / 12, 0, RIDGE + 0.070 + 0.014 * sin(2.1 * k)) for k in range(13)], [0.050] + [0.118 + 0.014 * sin(1.7 * k) for k in range(11)] + [0.050], 10), "white", "matte", tones=snow)
    return _done(p)


# --- 8: Oyuncak Şatosu ---
BRIGHT = ("red", "yellow", "blue", "green", "orange", "teal")


def _under(shape, s, x=0.0, up=0.0, out=0.0):
    """Çatının altına, aşağıdan bakana dönük."""
    rise = Vector((0, -s * EAVE, RIDGE - SPRING)).normalized()
    right = Vector((s, 0, 0))
    return _hung(shape, Vector((0, s * EAVE, SPRING)) - right * x + rise * up + right.cross(rise) * out, right, rise)


def _wedge(a, b, inner, outer, low, high, edge=0.010):
    """Halkanın bir dilimi: üst kenarı pahlı blok."""
    at = lambda c, r, z: Vector((cos(c) * r, sin(c) * r, z))
    slip = edge / outer
    rings = [[at(a, inner, low), at(a, outer, low), at(b, outer, low), at(b, inner, low)], [at(a, inner, high - edge), at(a, outer, high - edge), at(b, outer, high - edge), at(b, inner, high - edge)],
             [at(a + slip, inner + edge, high), at(a + slip, outer - edge, high), at(b - slip, outer - edge, high), at(b - slip, inner + edge, high)]]
    return [v for loop in rings for v in loop], [[3, 2, 1, 0], [8, 9, 10, 11]] + [[4 * k + i, 4 * k + (i + 1) % 4, 4 * k + 4 + (i + 1) % 4, 4 * k + 4 + i] for k in (0, 1) for i in range(4)]


def well_abacus():
    """Oyuncak tuğladan gövde, suyu renkli toplar, direkleri boya kalemi, çıkrığı abaküs; çatısı yüzüstü bırakılmış masal kitabı."""
    p, dice = Piece("well_abacus", smooth=46), random.Random(83)
    n, tall = 10, 0.2105
    p.add(turned([(0.700, 0.010), (0.730, 0.020), (0.730, 0.640), (INNER + 0.010, 0.640), (INNER + 0.010, 0.300), (0.650, 0.100)], 20), "blue_dark", "matte", lift=-0.10)
    for row in range(3):
        for k in range(n):
            wide = tau * 0.768 / n - 0.008
            _put(p, _round(brick(wide, 0.075, 0.003, tall - 0.003, 0.012), tau * (k + 0.5 * (row % 2)) / n, tall * row, 0.728), BRIGHT[(k * 5 + row * 2 + (k == n - 1)) % 6], "glaze", lift=0.02)
    for k in range(n):   # bilezik: üstü düğmeli parçalar
        a, b = tau * (k + 0.5) / n + 0.005, tau * (k + 1.5) / n - 0.005
        color = BRIGHT[(k * 5 + 1 + 3 * (k == n - 1)) % 6]
        p.add(_wedge(a, b, INNER, 0.836, 3 * tall, RIM - 0.022), color, "glaze", lift=0.02)
        for t in (0.27, 0.73):
            c = a + (b - a) * t
            p.add(turned([(0.048, 0), (0.048, 0.017), (0.043, 0.022), (0, 0.022)], 10, (cos(c) * 0.726, sin(c) * 0.726, RIM - 0.0225)), color, "glaze", lift=0.05)
    p.add(turned([(INNER + 0.012, 0.560), (0, 0.560)], 16), "blue_dark", "matte", lift=-0.10)
    for k in range(29):   # top havuzu
        a, r = 2.39996 * k, 0.098 * sqrt(k + 0.25)
        p.add(turned([(0.094, 0), (0.080, 0.048), (0.046, 0.082), (0, 0.094)], 8, (cos(a) * r, sin(a) * r, 0.586 + dice.uniform(-0.012, 0.022))), BRIGHT[(k * 5 + k // 7) % 6] if k % 9 else "pink", "glaze", lift=0.04)
    for s, body in ((1, "red"), (-1, "blue")):   # boya kalemleri
        p.add(turned([(0.086, 0.700), (0.090, 0.720), (0.090, 0.800), (0.078, 0.806)], 12, (s * POST, 0, 0)), "pink", "matte", lift=0.02)
        p.add(turned([(0.070, 0.796), (0.088, 0.800), (0.088, 0.822), (0.082, 0.830), (0.088, 0.838), (0.088, 0.862), (0.070, 0.866)], 12, (s * POST, 0, 0)), "silver", "gilt", lift=0.04)
        p.add(turned([(0.084, 0.860), (0.084, 1.880)], 6, (s * POST, 0, 0)), body, "glaze", tones=lambda v, t, way: 0.48 + 0.12 * way.y * -1)
        p.add(turned([(0.0845, 1.800), (0.0865, 1.802), (0.0865, 1.838), (0.0845, 1.840)], 6, (s * POST, 0, 0)), "gold", "gilt", lift=0.06)
        p.add(turned([(0.084, 1.880), (0.034, 2.120)], 6, (s * POST, 0, 0)), "wood_light", "matte", lift=0.06)
        p.add(turned([(0.034, 2.120), (0, 2.285)], 6, (s * POST, 0, 0)), body, "glaze", lift=-0.02)
        for t, color in ((1, "green"), (-1, "orange")):
            p.add(tube([(s * POST, t * 0.040, 1.760), (s * POST, t * 0.470, 2.190)], 0.026, 7), color, "glaze", lift=0.04)
    # Abaküs mili, kurmalı oyuncak anahtarı, kum kovası
    _axle(p, "wood_light", handle=False)
    for side in (1, -1):
        for k in range(5):
            p.add(placed(turned([(0.036, -0.036), (0.062, -0.022), (0.068, 0.0), (0.062, 0.022), (0.036, 0.036)], 12), (side * (0.225 + 0.074 * k + (0.150 if k > 2 else 0.0)), 0, AXLE), (0, HALF, 0)), BRIGHT[(k * 2 + (side < 0)) % 6], "glaze", lift=0.06)
    p.add(tube([(POST, 0, AXLE), (0.950, 0, AXLE)], 0.022, 8), "gold", "gilt", lift=0.04)
    for t in (1, -1):
        p.add(ring(0.066, 0.0200, (0.945, t * 0.078, AXLE), 14, (0, HALF, 0), 6), "gold", "gilt", lift=0.06)
    p.add(orb((0.026, 0.040, 0.034), (0.945, 0, AXLE), 8, 6), "gold", "gilt", lift=0.02)
    _reel(p, "cream", 7, lift=-0.06)
    _bucket(p, (0.004, -0.030, 0.900), "red", "yellow", "glaze", None, False, None)
    p.add(tube([(0, -0.058, AXLE), (0.002, -0.050, AXLE - 0.14), (0.004, -0.035, 1.312)], 0.0130, 6), "cream", "matte", lift=-0.06)
    p.add(turned([(0.128, 0.225), (0.110, 0.262), (0.055, 0.300), (0, 0.312)], 12, (0.004, -0.030, 0.900)), "cream", "matte", lift=-0.10)
    for side in (1, -1):
        _put(p, Open(placed(placed(dome(star(5, 0.052, 0.025), 0.006, 0.010, loops=(1.0,)), (0, -0.130, 0.135), (-0.128, 0, 0)), (0.004, -0.030, 0.900), (0, 0, 0 if side > 0 else pi))), "yellow", "glaze", lift=0.06)
    p.add(tube([(0.030, -0.050, 1.150), (0.088, -0.095, 1.300)], 0.0120, 6), "green", "glaze", lift=0.06)
    p.add(placed(ring(0.026, 0.0100, (0, 0, 0.022), 10, (HALF, 0, 0), 5), (0.090, -0.097, 1.304), (0.30, 0.36, 0)), "green", "glaze", lift=0.06)
    # Kitap: kapağı, sayfaları, sırtı; iki kapağında yıldızlar arasında ayıcık
    ink = lambda outlines, out: flat(outlines, out)
    for s in (1, -1):
        p.add(_roof(box((2 * HALF_ROOF - 0.004 * (s > 0), 0.028, LONG + 0.010), (0, 0, 0), 0.008), s, 0, LONG / 2 - 0.005, 0.0), "blue", "matte", tones=lambda v, t, way: 0.34 + 0.16 * t)
        for k in range(4):   # sayfalar
            p.add(_roof(box((2 * HALF_ROOF - 0.080 - 0.012 * k, 0.014, LONG - 0.050 - 0.010 * (k % 2)), (0, 0, 0), 0.0), s, 0, LONG / 2 + 0.022, -0.0225 - 0.0150 * k), ("cream", "white")[k % 2], "matte", lift=0.02)
        w, h = HALF_ROOF - 0.055, LONG / 2 - 0.060
        frame = [line((-w, -h), (w, -h), 0.016), line((-w, h), (w, h), 0.016), line((-w, -h), (-w, h), 0.016), line((w, -h), (w, h), 0.016)]
        _put(p, _roof(ink(frame, 0.0155), s, 0, LONG / 2), "gold", "gilt", tones=tone(0.62, 0.0))
        for x in (1, -1):   # köşe demirleri
            tri = [(x * (HALF_ROOF + 0.003), 0), (x * (HALF_ROOF - 0.200), 0), (x * (HALF_ROOF + 0.003), 0.203)]
            _put(p, _roof(lid(tri if x < 0 else tri[::-1], 0.024, 0.006, 0.0), s, 0, -0.004), "gold", "gilt", lift=0.06)
        long = 1.38   # aşağıdan basık görünmesin diye uzatılmış resim
        mid, face = LONG * 0.500, lambda outline: [(x, z * long) for x, z in outline]
        _put(p, _roof(lid(face(circle(0.290, 24)), 0.022, 0.005, 0.0), s, 0, mid), "gold", "gilt", lift=0.06)
        _put(p, _roof(ink([face(circle(0.262, 24))], 0.0235), s, 0, mid), "cream", "matte", tones=tone(0.62, 0.0))
        for x in (1, -1):
            _put(p, _roof(Open(placed(dome(face(circle(0.066, 10)), 0.006, 0.016, loops=(1.0,)), (x * 0.126, -0.0225, 0.128 * long))), s, 0, mid), "leather", "matte", lift=0.04)
            _put(p, _roof(ink([moved(face(circle(0.038, 8)), x * 0.126, 0.126 * long)], 0.0430), s, 0, mid), "pink", "matte", tones=tone(0.60, 0.0))
        _put(p, _roof(Open(placed(dome(face(circle(0.175, 18)), 0.006, 0.026, loops=(1.0, 0.72)), (0, -0.0225, -0.010))), s, 0, mid), "leather", "matte", lift=0.08)
        _put(p, _roof(Open(placed(dome(face(circle(0.084, 12)), 0.004, 0.014, loops=(1.0,)), (0, -0.0500, -0.066 * long))), s, 0, mid), "cream", "matte", lift=0.02)
        _put(p, _roof(ink([moved(face(circle(0.030, 8)), 0, -0.040 * long)], 0.0690), s, 0, mid), "black", "glaze", tones=tone(0.30, 0.0))
        _put(p, _roof(ink([moved(face(circle(0.020, 8)), x * 0.072, 0.032 * long) for x in (1, -1)], 0.0545), s, 0, mid), "black", "glaze", tones=tone(0.24, 0.0))
        _put(p, _roof(ink([line((-0.036, -0.088 * long), (0, -0.104 * long), 0.009), line((0, -0.104 * long), (0.036, -0.088 * long), 0.009)], 0.0690), s, 0, mid), "black", "matte", tones=tone(0.30, 0.0))
        for x, up, r in ((-0.560, 0.700, 0.105), (-0.800, 0.340, 0.075), (-0.440, 0.240, 0.050), (0.560, 0.380, 0.105), (0.800, 0.740, 0.075), (0.440, 0.860, 0.050)):
            _put(p, _roof(Open(placed(dome(face(star(5, r, r * 0.46)), 0.006, 0.014, loops=(1.0,)), (0, -0.014, 0))), s, x, up), "yellow", "glaze", lift=0.06)
        # İç sayfalar aşağıdan görünür: bir yarısında resim, bir yarısında satırlar
        text = [line((-0.300, 0.300 - 0.105 * k), ((0.300, 0.240, 0.290, 0.120)[k % 4], 0.300 - 0.105 * k), 0.026) for k in range(7)]
        _put(p, _under(ink(text, 0.0785), s, 0.560, LONG / 2 + 0.02), "stone", "matte", tones=tone(0.46, 0.0))
        scene = lambda outline, out: _under(ink([face(outline)], out), s, -0.560, LONG / 2 + 0.02)
        _put(p, scene([(-0.340, -0.270), (0.340, -0.270), (0.340, 0.270), (-0.340, 0.270)], 0.0780), "blue", "matte", tones=tone(0.78, 0.0))
        _put(p, scene([(-0.340, -0.270), (0.340, -0.270), (0.340, -0.130), (0.120, -0.060), (-0.120, -0.120), (-0.340, -0.080)], 0.0790), "green", "matte", tones=tone(0.58, 0.0))
        _put(p, scene(moved(circle(0.070, 12), 0.220, 0.160), 0.0790), "yellow", "matte", tones=tone(0.66, 0.0))
        for outline, color in (([(-0.220, -0.150), (0.020, -0.150), (0.020, 0.060), (-0.220, 0.060)], "pink"), ([(-0.250, 0.060), (0.050, 0.060), (-0.100, 0.200)], "red")):
            _put(p, scene(outline, 0.0800), color, "matte", tones=tone(0.60, 0.0))
        _put(p, scene([(-0.130, -0.150), (-0.070, -0.150), (-0.070, -0.040), (-0.130, -0.040)], 0.0810), "wood", "matte", tones=tone(0.50, 0.0))
    p.add(tube([(-HALF_ROOF - 0.005, 0, RIDGE + 0.004), (HALF_ROOF + 0.005, 0, RIDGE + 0.004)], 0.050, 10), "blue", "matte", lift=-0.08)
    for x in (-0.960, -0.820, 0.820, 0.960):
        p.add(ring(0.0500, 0.0085, (x, 0, RIDGE + 0.004), 14, (0, HALF, 0), 4), "gold", "gilt", lift=0.06)
    # Ayraç kurdelesi
    tail = [[(HALF_ROOF + 0.016 + 0.010 * sin(5 * t), side * 0.040 + 0.020 * sin(4 * t), 2.170 + 0.560 * t + (0.050 if t == 0 and side == 0 else 0.0)) for side in (-1, 0, 1)] for t in (0.0, 0.2, 0.4, 0.6, 0.8, 1.0)]
    p.add(_cloth(tail, 0.010)[0], "red", "matte", lift=0.10)
    return _done(p)


# --- 9: Simyacı Şatosu ---
MOON = [(cos(a) * 1.0, sin(a) * 1.0) for a in (pi * (0.22 + 1.56 * k / 10) for k in range(11))] + [(0.34 + cos(a) * 0.72, sin(a) * 0.72) for a in (pi * (1.72 - 1.44 * k / 8) for k in range(9))]


def well_flasks():
    """Köz üstünde kaynayan kara kazan, budaklı dal direkler, cam sarmal; çatısı ucu kıvrık, yıldızlı bir büyücü şapkası."""
    p, dice = Piece("well_flasks", smooth=52), random.Random(97)
    # Ocak
    p.add(turned([(0.740, 0.035), (0, 0.035)], 20), "orange", "flame", tones=lambda v, t, way: 0.34)
    for k in range(13):
        a = tau * (k + 0.5) / 13
        high = dice.uniform(0.130, 0.185)
        p.add(box((tau * 0.770 / 13 - 0.020, 0.145, high), (cos(a) * 0.775, sin(a) * 0.775, high / 2), 0.034, (dice.uniform(-0.05, 0.05), dice.uniform(-0.05, 0.05), a - HALF)), "kk_stone", "matte", lift=dice.uniform(-0.18, 0.10))
        for b, r, tall in ((a + tau / 26, 0.700, dice.uniform(0.20, 0.30)), (a, 0.640, dice.uniform(0.24, 0.32))):
            tongue = turned([(0.030, 0), (0.050, 0.070), (0.026, 0.150), (0, tall)], 5, squash=(1, 0.6))
            p.add(placed(tongue, (cos(b) * r, sin(b) * r, 0.030), (dice.uniform(-0.15, 0.15), 0, b + HALF)), "orange" if b == a else "flame", "flame", tones=lambda v, t, way: 0.30 + 0.34 * t)
    # Kazan
    metal = lambda v, t, way: 0.30 + 0.16 * t + 0.12 * max(way.z, 0)
    _put(p, Open(turned([(0.300, 0.190), (0.560, 0.205), (0.735, 0.290), (0.815, 0.420), (0.806, 0.520), (0.745, 0.610), (0.722, 0.645), (0.745, 0.680), (0.822, 0.700), (0.830, 0.720), (0.806, RIM), (INNER + 0.030, RIM), (INNER, RIM - 0.022), (INNER, 0.560)], 32)), "iron", "gilt", tones=metal)
    p.add(turned([(0.805, 0.478), (0.823, 0.482), (0.819, 0.516), (0.800, 0.522)], 32), "gold_dark", "gilt", lift=0.06)
    for k in range(8):   # karnındaki yıldızlar ve aylar
        a = tau * (k + 0.5) / 8
        shape = dome(star(5, 0.064, 0.029), 0.010, 0.012, loops=(1.0,)) if k % 2 else lid([(x * 0.055, z * 0.055) for x, z in MOON], 0.020, 0.007)
        _put(p, _round(Open(placed(shape, rot=(-0.34, 0, 0))), a, 0.384, 0.792), "gold", "gilt", lift=0.06)
    for s in (1, -1):   # halka kulplar
        p.add(placed(ring(0.078, 0.0155, (0, 0, 0), 14, (HALF, 0, 0), 6), (0, s * 0.842, 0.560), (-s * 0.16, 0, 0)), "iron", "gilt", lift=0.16)
        p.add(orb((0.038, 0.030, 0.030), (0, s * 0.822, 0.634), 8, 5), "gold_dark", "gilt", lift=0.04)
    # Kaynayan iksir, köpükleri, koca tahta kaşık
    brew = lambda v, t, way: 0.40 + 0.09 * sin(3 * atan2(v.y, v.x) + 15 * hypot(v.x, v.y))
    p.add(turned([(INNER + 0.010, WATER), (0.440, WATER + 0.004), (0.260, WATER - 0.004), (0.110, WATER + 0.002), (0, WATER - 0.004)], 26), "emerald", "flame", tones=brew)
    for k in range(17):
        a, r = 2.39996 * k + 0.7, 0.16 + 0.027 * k
        size = dice.choice((0.030, 0.044, 0.062, 0.080))
        p.add(turned([(size, 0), (size * 0.84, size * 0.52), (size * 0.46, size * 0.86), (0, size)], 8, (cos(a) * min(r, 0.600 - size), sin(a) * min(r, 0.600 - size), WATER - 0.002)), "emerald", "flame", tones=lambda v, t, way: 0.44 + 0.34 * t)
    p.add(tube([(0.080, -0.130, 0.620), (0.290, -0.480, 1.060), (0.352, -0.585, 1.190)], [0.024, 0.022, 0.027], 8), "wood_light", "matte", lift=0.02)
    p.add(orb((0.033, 0.033, 0.040), (0.360, -0.598, 1.206), 8, 6), "wood_light", "matte", lift=0.04)
    # Budaklı dallar: çatallı uçları çatıyı tutar
    for s in (1, -1):
        sway = lambda z: (s * POST + 0.022 * sin(5.2 * z + s), 0.020 * sin(4.1 * z + 1.3 * s), z)
        high = [0.690, 0.800, 0.960, 1.120, 1.290, 1.460, 1.640, 1.820, 1.980, 2.160, 2.350]
        p.add(tube([sway(z) for z in high], [0.104, 0.080, 0.070, 0.078, 0.064, 0.070, 0.060, 0.072, 0.060, 0.054, 0.046], 9), "kk_wood", "matte", tones=lambda v, t, way: 0.30 + 0.16 * t + 0.10 * sin(9 * v.z + 5 * atan2(v.y, v.x - s * POST)))
        for t in (1, -1):
            root = sway(1.830)
            p.add(wire([root, (s * POST - s * 0.030, t * 0.200, 1.970), (s * POST + s * 0.010, t * 0.380, 2.130), (s * POST - s * 0.050, t * 0.500, 2.270)], [0.052, 0.040, 0.034, 0.024], 7, 2), "kk_wood", "matte", lift=0.02)
        for z, a, size in ((1.000, -1.9, 0.062), (1.075, -1.2, 0.044), (1.400, 1.4, 0.056), (1.500, -2.3, 0.048)):   # ağaç mantarları
            x, y, _ = sway(z)
            at = (x + cos(a) * 0.082, y + sin(a) * 0.082, z)
            p.add(tube([(x + cos(a) * 0.050, y + sin(a) * 0.050, z - size * 0.9), (at[0], at[1], z + size * 0.1)], [size * 0.28, size * 0.24], 6), "cream", "matte")
            p.add(turned([(size * 0.20, 0), (size, size * 0.06), (size * 0.84, size * 0.46), (size * 0.40, size * 0.76), (0, size * 0.84)], 9, at), "amethyst", "matte", lift=0.10)
            for d in range(3):
                b = a + (d - 1) * 1.1
                p.add(orb((size * 0.16, size * 0.16, size * 0.10), (at[0] + cos(b) * size * 0.58, at[1] + sin(b) * size * 0.58, z + size * 0.64), 6, 3), "cream", "matte", lift=0.10)
    coil = [(POST + cos(a) * 0.112, sin(a) * 0.112, 0.800 + 0.700 * a / (tau * 4)) for a in (tau * 4 * k / 44 for k in range(45))]   # damıtma sarmalı
    p.add(tube([tuple(q) for q in coil], 0.0150, 5), "pink", "jewel", lift=0.04)
    _axle(p, "kk_wood_light")
    _reel(p)
    # Kova yerine ipe bağlı iksir şişesi
    bottle = lambda shape: placed(shape, (0.004, -0.030, 0.905), scale=1.25)
    p.add(bottle(turned([(0.058, 0.0), (0.096, 0.030), (0.118, 0.080), (0.114, 0.124), (0, 0.126)], 14)), "amethyst", "flame", tones=lambda v, t, way: 0.28 + 0.22 * t)
    p.add(bottle(turned([(0.114, 0.124), (0.092, 0.168), (0.052, 0.204), (0.036, 0.226), (0.034, 0.276), (0.048, 0.284), (0.048, 0.298), (0.030, 0.300)], 14)), "diamond", "jewel", tones=lambda v, t, way: 0.34 + 0.24 * t)
    p.add(bottle(turned([(0.030, 0.292), (0.036, 0.326), (0.028, 0.338), (0, 0.338)], 9)), "wood_light", "matte")
    for z, r in ((0.232, 0.0400), (0.246, 0.0385)):
        p.add(bottle(ring(r, 0.0090, (0, 0, z), 12, tube_sides=5)), "kk_cream", "matte", lift=-0.10)
    for side in (1, -1):
        _put(p, Open(placed(placed(dome(star(5, 0.046, 0.021), 0.004, 0.006, loops=(1.0,)), (0, -0.146, 0.110)), (0.004, -0.030, 0.905), (0, 0, 0 if side > 0 else pi))), "gold", "gilt", lift=0.08)
        p.add(tube([(0.004 + side * 0.046, -0.030, 1.204), (0.004 + side * 0.040, -0.034, 1.320), (0.004, -0.044, 1.400)], 0.0100, 5), "kk_cream", "matte", lift=-0.14)
    p.add(tube([(0.004, -0.044, 1.390), (0.002, -0.056, 1.500), (0, -0.058, AXLE)], 0.0130, 6), "kk_cream", "matte", lift=-0.16)
    # Şapka: kalkık siperliği, ince kıvrımları, kuşağı, bükülmüş ucu
    cols = 24
    wrinkle = lambda x, t: 0.016 * sin(7.5 * x + 2.2 * t) * (1 - 0.5 * t) + 0.010 * sin(13 * x - 3 * t)
    felt = lambda v, t, way: 0.36 + 0.13 * sin(7.5 * v.x) + 0.16 * t
    for s in (1, -1):
        spot = lambda x, up, out: _roof(([Vector((0, 0, 0))], []), s, x, up, out)[0][0]
        rows = [[spot(x * (1.0 + 0.030 * (i == 0)), LONG * t - (0.030 if i == 0 else 0.0), lift + wrinkle(-s * x, t) * (1 - t ** 3)) for x in (-HALF_ROOF + 2 * HALF_ROOF * j / cols for j in range(cols + 1))]
                for i, (t, lift) in enumerate(((0.0, 0.105), (0.055, 0.035), (0.16, 0.0), (0.42, -0.020), (0.72, -0.014), (1.0, 0.018)))]
        p.add(_cloth(rows, 0.020)[0], "purple", "matte", tones=felt)
        p.add(tube([tuple(q) for q in rows[0]], 0.0210, 5), "gold", "gilt", lift=0.04)
        for side in (1, -1):
            p.add(tube([tuple(row[0 if side < 0 else -1]) for row in rows], 0.0190, 5), "gold", "gilt", lift=0.04)
        for x, up, r, moon in ((-0.800, 0.640, 0.120, False), (-0.560, 0.300, 0.070, False), (0.720, 0.560, 0.125, True), (0.960, 0.300, 0.060, False), (-0.960, 0.300, 0.055, False), (0.420, 0.300, 0.078, False), (-0.180, 0.330, 0.060, False)):
            shape = lid([(a * r * 0.84, b * r * 1.14) for a, b in MOON], 0.024, 0.010) if moon else dome([(a, b * 1.35) for a, b in star(5, r, r * 0.46)], 0.012, 0.014, loops=(1.0,))
            t = up / LONG
            base = -0.020 * (t > 0.3) - 0.012 * (t <= 0.3)
            _put(p, _roof(Open(placed(shape, (0, -base - 0.012, 0))), s, x, up), "gold", "gilt", lift=0.08)
    p.add(tube([(-HALF_ROOF + 2 * HALF_ROOF * k / 10, 0, RIDGE + 0.016 + 0.012 * sin(2.3 * k)) for k in range(11)], [0.034] + [0.050] * 9 + [0.034], 8), "purple", "matte", lift=-0.04)
    path = [((0, 2.440), 0.560, 0.330), ((0, 2.640), 0.430, 0.265), ((0.006, 2.860), 0.315, 0.220), ((0.014, 3.020), 0.235, 0.190), ((0.050, 3.170), 0.170, 0.150), ((0.150, 3.290), 0.120, 0.112), ((0.290, 3.320), 0.080, 0.078), ((0.410, 3.250), 0.044, 0.044), ((0.470, 3.150), 0.014, 0.014)]
    sides, verts, faces = 14, [], []
    for k, ((x, z), wide, deep) in enumerate(path):
        (ax, az), (bx, bz) = path[max(k - 1, 0)][0], path[min(k + 1, len(path) - 1)][0]
        way = Vector((bx - ax, 0, bz - az)).normalized()
        across = Vector((way.z, 0, -way.x))
        verts += [Vector((x, 0, z)) + across * cos(a) * wide * (1 + 0.05 * sin(5 * a + k)) + Vector((0, sin(a) * deep, 0)) for a in (tau * (i + 0.5) / sides for i in range(sides))]
    for k in range(len(path) - 1):
        faces += [[sides * k + i, sides * k + (i + 1) % sides, sides * (k + 1) + (i + 1) % sides, sides * (k + 1) + i] for i in range(sides)]
    faces.append([sides * (len(path) - 1) + i for i in range(sides)])
    _put(p, _seated((verts, faces)), "purple", "matte", tones=lambda v, t, way: 0.40 + 0.12 * sin(5 * atan2(v.y, v.x + 0.001) + 9 * v.z) + 0.10 * way.z)
    band = []   # kuşağı ve tokası
    for z, grow in ((2.800, 0.006), (2.806, 0.022), (2.900, 0.022), (2.906, 0.006)):
        f = (z - 2.640) / 0.220
        wide, deep = 0.430 - 0.115 * f, 0.265 - 0.045 * f
        band.append([Vector((cos(a) * (wide * 1.03 + grow), sin(a) * (deep * 1.03 + grow), z)) for a in (tau * i / 20 for i in range(20))])
    _put(p, Open(([v for loop in band for v in loop], [[20 * k + i, 20 * k + (i + 1) % 20, 20 * k + 20 + (i + 1) % 20, 20 * k + 20 + i] for k in range(3) for i in range(20)])), "emerald", "matte", lift=-0.02)
    for s in (1, -1):
        buckle = [line((-0.062, 0.0), (0.062, 0.0), 0.024), line((-0.062, 0.120), (0.062, 0.120), 0.024), line((-0.062, -0.010), (-0.062, 0.130), 0.024), line((0.062, -0.010), (0.062, 0.130), 0.024)]
        for k, part in enumerate(buckle):
            p.add(placed(slab(part, 0.016 + 0.004 * (k > 1)), (0, s * 0.258, 2.793), (s * 0.20, 0, 0)), "gold", "gilt", lift=0.08)
    p.add(placed(slab(star(5, 0.085, 0.039), 0.026), (0.474, 0, 3.070), (0, 0.18, 0.3)), "gold", "gilt", lift=0.10)
    for x in (1, -1):   # dört köşesinde çıngırak
        for s in (1, -1):
            at = (x * (HALF_ROOF + 0.014), s * (EAVE + 0.090), SPRING + 0.060)
            p.add(turned([(0, -0.092), (0.030, -0.084), (0.040, -0.056), (0.030, -0.026), (0.009, -0.012), (0.009, 0.012)], 8, at), "gold", "gilt", lift=0.06)
    return _done(p)


# --- 10: Ejderha Şatosu ---
def well_flames():
    """Bazalt sütunların arasından lav sızar; direkleri ejderhanın bacakları, çatısı iki yana gerilmiş kanatlarıdır."""
    p, dice = Piece("well_flames", smooth=46), random.Random(113)
    # Gövde: altıgen sütunlar, aralarında kor
    _put(p, Open(turned([(0.728, 0.010), (0.728, 0.620)], 24)), "orange", "flame", tones=lambda v, t, way: 0.44 - 0.14 * t)
    p.add(turned([(0.700, 0), (0.866, 0), (0.860, 0.034), (0.800, 0.058)], 17), "kk_stone_dark", "matte", lift=-0.16)
    n = 16
    for k in range(n):
        a = tau * k / n
        high = RIM - (0.004 if min(abs(cos(a)), 1) > 0.96 else dice.uniform(0.0, 0.095))
        p.add(turned([(0.144, -0.002 - 0.002 * (k % 2)), (0.144, high - 0.014), (0.128, high), (0, high)], 6, (cos(a) * 0.700, sin(a) * 0.700, 0), (0, 0, a + pi / 6)), "kk_stone_dark", "matte", lift=dice.uniform(-0.16, 0.10))
    # Lav: üstünde yüzen kabuklar, kabarcıklar
    p.add(turned([(INNER + 0.030, WATER), (0.420, WATER), (0.210, WATER), (0, WATER)], 22), "orange", "flame", tones=lambda v, t, way: 0.38 + 0.10 * sin(4 * atan2(v.y, v.x) + 9 * hypot(v.x, v.y)))
    for k in range(10):
        a, r = 2.39996 * k + 0.9, 0.055 + 0.155 * sqrt(k)
        m = dice.choice((5, 6, 7))
        plate = [(cos(b) * q * 1.15, sin(b) * q) for b, q in ((tau * (j + dice.uniform(-0.16, 0.16)) / m, dice.uniform(0.088, 0.124)) for j in range(m))]
        _put(p, Open(placed(lid(plate, 0.022, 0.014, 0.004), (cos(a) * min(r, 0.49), sin(a) * min(r, 0.49), WATER), (-HALF + dice.uniform(-0.05, 0.05), dice.uniform(-0.05, 0.05), a))), "black", "matte", lift=dice.uniform(0.02, 0.12))
    for x, y, size in ((0.190, -0.330, 0.050), (-0.330, -0.060, 0.038), (0.090, 0.200, 0.044), (-0.110, 0.420, 0.034)):
        p.add(turned([(size, 0), (size * 0.84, size * 0.52), (size * 0.46, size * 0.86), (0, size)], 8, (x, y, WATER)), "flame", "flame", lift=0.02)
    # Bacaklar: üst üste binen pullar, bileziği kavrayan parmaklar
    for s in (1, -1):
        x0, rows = s * POST, [(0.030, 0.800)]
        size = lambda z: 0.060 + 0.052 * sin(pi * min(max((z - 0.95) / 2.1, 0), 1)) ** 1.4 + 0.012 * sin(pi * min(max((z - 0.85) / 0.55, 0), 1))
        for k in range(10):
            z = 0.815 + 0.142 * k
            rows += [(size(z) + 0.013, z), (size(z + 0.142) - 0.002, z + 0.136)]
        p.add(turned(rows, 10, (x0, 0, 0)), "red_dark", "glaze", tones=lambda v, t, way: 0.40 + 0.14 * t)
        p.add(wire([(x0, 0, 2.140), (x0 - s * 0.030, 0, 2.330), (x0 - s * 0.140, 0, 2.530), (x0 - s * 0.310, 0, 2.720)], [0.100, 0.112, 0.108, 0.060], 10, 2), "red_dark", "glaze", tones=lambda v, t, way: 0.40 + 0.10 * t)
        p.add(turned([(0.070, 0.905), (0.088, 0.912), (0.088, 0.952), (0.070, 0.960)], 12, (x0, 0, 0)), "gold", "gilt", lift=0.04)
        for t in (1, -1):
            for side in (1, -1):
                toe = [(x0, t * 0.030, 0.845), (x0 - 0.006 * s + side * 0.044, t * 0.090, 0.828), (x0 - 0.016 * s + side * 0.050, t * 0.146, 0.778)]
                p.add(wire(toe, [0.046, 0.040, 0.030], 7, 2), "red_dark", "glaze", tones=lambda v, t, way: 0.42 + 0.12 * way.z)
                p.add(wire([toe[-1], (x0 - 0.022 * s + side * 0.050, t * 0.178, 0.756), (x0 - 0.026 * s + side * 0.050, t * 0.190, 0.712)], [0.026, 0.018, 0.002], 6, 2), "gold", "gilt", lift=0.06)
    # Çıkrık, zincir, kor dolu demir kova
    _axle(p, "black", "iron")
    _reel(p, "iron", 7, 0.050, "gilt", lift=0.04)
    for k in range(7):
        p.add(ring(0.0250, 0.0080, (0, -0.045, AXLE - 0.030 - 0.0395 * k), 8, (HALF, 0, HALF * (k % 2)), 4, (1.0, 1.5)), "iron", "gilt", lift=0.12)
    _bucket(p, (0, -0.040, 0.900), "iron", "gold", "gilt", None, False, None)
    for k in range(10):
        a, r = 2.39996 * k, 0.032 * sqrt(k)
        p.add(orb(dice.uniform(0.030, 0.038), (cos(a) * r, -0.040 + sin(a) * r, 1.140 + 0.030 * (1 - r / 0.10)), 7, 5), "orange" if k % 3 else "black", "flame" if k % 3 else "matte", lift=0.04)
    # Gövde, kuyruk, boyun: sırt boyunca uzanır
    spine = [((-1.100, 0.210, 2.350), 0.018), ((-1.240, 0.165, 2.310), 0.030), ((-1.318, 0.080, 2.410), 0.040), ((-1.308, 0.020, 2.590), 0.056), ((-1.180, 0, 2.750), 0.078), ((-0.920, 0, 2.820), 0.108), ((-0.560, 0, 2.850), 0.146),
             ((-0.080, 0, 2.870), 0.172), ((0.400, 0, 2.870), 0.176), ((0.740, 0, 2.890), 0.140), ((0.930, 0, 3.000), 0.104), ((1.030, 0, 3.150), 0.088), ((1.060, 0, 3.310), 0.084), ((1.100, 0, 3.400), 0.080)]
    path = curve([q for q, _ in spine], 2)
    fat = [(spine[k // 2][1] + spine[min((k + 1) // 2, len(spine) - 1)][1]) / 2 for k in range(len(path))]
    p.add(tube(path, fat, 12), "red_dark", "glaze", tones=lambda v, t, way: 0.50 - 0.14 * max(way.z, 0) + 0.05 * sin(31 * v.x + 23 * v.z))
    belly = [(k, max(1 - abs(k - 13.5) / 6.5, 0) ** 0.35) for k in range(7, 21)]   # karnındaki açık plaka iki uca doğru incelir
    p.add(tube([(path[k].x, path[k].y, path[k].z - fat[k] * (1.10 - 0.84 * w)) for k, w in belly], [fat[k] * 0.84 * w + 0.004 for k, w in belly], 10), "gold_dark", "matte")
    for k in range(2, len(path) - 2):   # sırt dikenleri
        along = (path[k + 1] - path[k - 1]).normalized()
        up = (UP - along * along.z).normalized() if abs(along.z) < 0.9 else Vector((-1, 0, 0))
        if k >= 20:
            up = along.cross(Vector((0, 1, 0))).normalized() * (1 if along.cross(Vector((0, 1, 0))).x < 0 else -1)
        tall = 0.055 + 0.62 * fat[k]
        p.add(_hung(turned([(tall * 0.42, 0), (tall * 0.26, tall * 0.52), (0, tall)], 4, squash=(1, 0.32)), path[k] + up * fat[k] * 0.84, along, up), "gold", "gilt", lift=0.04)
    p.add(_hung(slab([(-0.020, 0.022), (-0.045, 0.085), (0.150, 0.0), (-0.045, -0.085), (-0.020, -0.022)], 0.030), path[0], path[0] - path[1], UP), "gold", "gilt", lift=0.06)
    # Baş: uykulu değil, tetikte; burnu sağa bakar
    head = lambda shape: placed(shape, (1.130, 0, 3.430), (0, 0.20, 0))
    skin = dict(tones=lambda v, t, way: 0.42 + 0.14 * t)
    p.add(head(orb((0.140, 0.112, 0.102), (0, 0, 0), 12, 8)), "red_dark", "glaze", **skin)
    p.add(head(orb((0.130, 0.082, 0.062), (0.150, 0, -0.030), 12, 7)), "red_dark", "glaze", **skin)
    p.add(head(orb((0.120, 0.068, 0.034), (0.126, 0, -0.082), 10, 5)), "gold_dark", "matte", lift=0.04)
    for s in (1, -1):
        p.add(head(orb((0.026, 0.022, 0.018), (0.244, s * 0.036, 0.004), 7, 5)), "red_dark", "glaze", lift=0.06)
        p.add(head(orb((0.008, 0.008, 0.008), (0.264, s * 0.040, 0.012), 6, 4)), "black", "matte")
        p.add(head(orb((0.036, 0.028, 0.036), (0.066, s * 0.082, 0.040), 9, 6)), "flame", "flame", lift=-0.04)
        p.add(head(orb((0.011, 0.007, 0.028), (0.084, s * 0.107, 0.042), 6, 5)), "black", "glaze")
        p.add(head(wire([(0.112, s * 0.092, 0.058), (0.060, s * 0.104, 0.084), (-0.010, s * 0.096, 0.070)], [0.010, 0.019, 0.012], 6, 2)), "red_dark", "glaze", lift=-0.06)
        p.add(head(wire([(-0.050, s * 0.056, 0.066), (-0.150, s * 0.090, 0.130), (-0.260, s * 0.092, 0.150), (-0.350, s * 0.066, 0.220)], [0.036, 0.030, 0.020, 0.003], 7, 3)), "gold", "gilt", lift=0.04)
        for k, (x, z, long) in enumerate(((-0.040, 0.000, 0.110), (-0.030, -0.045, 0.085), (0.000, -0.080, 0.060))):   # yanak dikenleri
            p.add(head(wire([(x, s * 0.090, z), (x - long * 0.6, s * (0.118 + 0.010 * k), z + 0.004), (x - long, s * (0.128 + 0.010 * k), z + 0.022)], [0.018, 0.012, 0.002], 5, 2)), "gold", "gilt", lift=0.02)
        p.add(head(turned([(0.011, 0), (0, -0.036)], 6, (0.216, s * 0.046, -0.058))), "white", "glaze", lift=0.06)
    # Kanatlar: altı parmak kemiği, aralarında gergin zar, saçakta oyuklu kenar
    panels, steps = 5, 4
    reach = lambda x, t: x * (1 - 0.43 * t) + 0.060 * t
    for s in (1, -1):
        spot = lambda x, up, out: _roof(([Vector((0, 0, 0))], []), s, x, up, out)[0][0]
        rows = []
        for t in (0.0, 0.22, 0.48, 0.75, 1.0):
            row = []
            for j in range(panels * steps + 1):
                u, x = (j % steps) / steps, -HALF_ROOF + 2 * HALF_ROOF * j / (panels * steps)
                low = 0.175 * sin(pi * u) ** 0.8 if u else 0.0
                row.append(spot(reach(x, t), low + (LONG - low) * t, 0.030 - 0.062 * sin(pi * u) * sin(pi * (0.15 + 0.80 * t))))
            rows.append(row)
        p.add(_cloth(rows, 0.011)[0], "orange", "matte", tones=lambda v, t, way: 0.60 - 0.36 * t)
        for j in range(panels + 1):
            x = -HALF_ROOF + 2 * HALF_ROOF * j / panels
            p.add(tube([tuple(spot(reach(x, t), -0.016 + (LONG + 0.030) * t, 0.036 + 0.022 * sin(pi * t))) for t in (0.0, 0.25, 0.5, 0.75, 1.0)], [0.017, 0.020, 0.024, 0.029, 0.036], 7), "red_dark", "glaze", lift=0.06)
            p.add(_roof(placed(turned([(0.021, 0), (0.014, 0.050), (0, 0.100)], 6), rot=(pi - 0.25, 0, 0)), s, x, -0.008, 0.036), "gold", "gilt", lift=0.06)
            p.add(_roof(orb((0.030, 0.026, 0.034), (0, 0, 0), 7, 5), s, reach(x, 0.5), LONG * 0.5, 0.058), "red_dark", "glaze", lift=0.10)
    return _done(p)


CATALOG = {"structure": {f.__name__: f for f in (well_cat, well_goose, well_gears, well_bat, well_lyre, well_helm, well_frost, well_abacus, well_flasks, well_flames)}}
