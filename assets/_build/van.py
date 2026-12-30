"""Kaçış minibüsü. Ekip gibi giyinmiştir: farlarının çevresinde siyah göz maskesi, üstünde çizgili gömleği, tepesinde beresi
vardır; yanlarındaki tabelaya göre değirmenin un arabasıdır.

Önü -Y'dir (Godot'da +Z). Kasanın, kapıların, dingillerin ve farların yeri visuals/ içindeki koda bağlıdır: VanBody,
VanHaul, VanLights, GetawayVan. Göz kapakları da ayrı parçadır: motoru susunca uyur.
"""
from math import cos, exp, pi, sin

import bmesh
import bpy

from gilding import HALF, Piece, Vector, band, box, curve, cylinder, finish, joined, loft, orb, placed, ring, slab, tube, turned, wire
from hideaways import quilted
from shapes import Part

PAINT, STRIPE, FELT, TRIM = "cream", "red", "black", "yellow"

SIDE, RIB = 0.978, 0.014          # yan duvarın yarı eni ve şeritlerin kabarıklığı
SILL, WINDOW = 0.44, 1.165        # gövdenin altı, pencerelerin altı
STRIPES = [(0.600, 0.712), (0.806, 0.918), (1.012, 1.124)]
BACK, FRONT = 2.29, -0.47         # kasanın iki ucu
AXLE, AXLES = 0.40, (-1.45, 1.55)
ARCH = 0.455                      # çamurluğun içi
LAMP = Vector((0.560, 0, 0.862))  # sol far; y'si burnun yüzeyinden bulunur


# --- Takım ---

def fresh(v, tone, way):
    """Geniş sacın boyası: kuytuya göre az kararır, yukarı doğru açılır; gölgesi lekeye dönmez."""
    return 0.53 + 0.050 * v.z + 0.30 * min(tone - 0.50, 0.10)


def soft(v, tone, way):
    return 0.45 * tone + 0.55 * fresh(v, tone, way)


def even(v, tone, way):
    """Dönen tekerlek: üstü çamurluğun gölgesinde kararmaz."""
    return 0.50


def chrome(v, tone, way):
    """Krom: üstünde gök, ortasında koyu ufuk, altında yer yansır."""
    sky = 0.60 + 0.38 * way.z if way.z > 0.10 else 0.17 + 0.36 * (0.10 - way.z)
    return sky + 0.35 * min(tone - 0.46, 0.0)


def coat(p, shape, paint):
    """Kapalı şeklin yüzlerini ayrı ayrı boyar: paint(yüzün ortası) -> (renk, cila, ton[, tones])."""
    p.add(shape, PAINT)
    for k, face in enumerate(shape[1], len(p.tones) - len(shape[1])):
        color, kind, lift, *own = paint(sum((shape[0][i] for i in face), Vector()) / len(face))
        p.tones[k] = (color, lift, own[0] if own else None, kind)


def glass(p, shape, color="glass", kind="window"):
    Part.add(p, shape[:2], color, kind)
    p.tones += [None] * len(shape[1])


def carved(shape, tools):
    """Kapalı şekilden `tools` şekillerini oyar."""
    made = []
    for verts, faces in [shape[:2]] + [t[:2] for t in tools]:
        mesh = bpy.data.meshes.new("oyma")
        mesh.from_pydata(verts, [], faces)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        made.append(bpy.data.objects.new("oyma", mesh))
        bpy.context.scene.collection.objects.link(made[-1])
    for tool in made[1:]:
        cut = made[0].modifiers.new("oyma", "BOOLEAN")
        cut.object, cut.operation, cut.solver = tool, "DIFFERENCE", "EXACT"
    out = made[0].evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    verts, faces = [v.co.copy() for v in out.vertices], [list(q.vertices) for q in out.polygons]
    for thing in made:
        bpy.data.objects.remove(thing)
    return verts, faces


def framed(outer, inner, r, k=4, m=1):
    """Yuvarlak köşeli pencere ile çevresindeki dikdörtgen: eşleşen iki (u, v) yolu. outer, inner: (u0, v0, u1, v1)."""
    (a0, b0, a1, b1), (u0, v0, u1, v1) = outer, inner
    rim, hole = [], []
    corners = [((a0, b0), (u0 + r, v0 + r), pi, (a0, v0 + r), (u0 + r, b0)), ((a1, b0), (u1 - r, v0 + r), 1.5 * pi, (u1 - r, b0), (a1, v0 + r)),
               ((a1, b1), (u1 - r, v1 - r), 0.0, (a1, v1 - r), (u1 - r, b1)), ((a0, b1), (u0 + r, v1 - r), HALF, (u0 + r, b1), (a0, v1 - r))]
    mix = lambda p, q, t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)
    for corner, mid, start, came, goes in corners:
        for i in range(k + 1):
            t = i / k
            hole.append((mid[0] + r * cos(start + t * HALF), mid[1] + r * sin(start + t * HALF)))
            rim.append(mix(came, corner, t * 2) if t < 0.5 else mix(corner, goes, t * 2 - 1))
    full = []
    for path in (rim, hole):  # düz kenarların arasına nokta: levha eğilince cam da eğilsin
        out = []
        for i, q in enumerate(path):
            out.append(q)
            if i % (k + 1) == k:
                out += [mix(q, path[(i + 1) % len(path)], (j + 1) / (m + 1)) for j in range(m)]
        full.append(out)
    return full


def pierced(rim, hole, place, thick):
    """Ortası delik levha: place(u, v, derinlik) -> köşe."""
    n = len(rim)
    verts = [Vector(place(u, v, d)) for d in (0.0, thick) for path in (rim, hole) for u, v in path]
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces += [[i, j, n + j, n + i], [2 * n + i, 3 * n + i, 3 * n + j, 2 * n + j], [i, 2 * n + i, 2 * n + j, j], [n + i, n + j, 3 * n + j, 3 * n + i]]
    return verts, faces


def pane(hole, place, deep, thick=0.006):
    n = len(hole)
    verts = [Vector(place(u, v, d)) for d in (deep, deep + thick) for u, v in hole]
    return verts, [list(range(n)), list(range(2 * n - 1, n - 1, -1))] + [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)]


def shine(p, place, deep, bars, low, high, lean):
    """Camın üstünde yatık iki parıltı: bars (u, en) listesi."""
    for u, wide in bars:
        glass(p, pane([(u, low), (u + wide, low), (u + wide + lean, high), (u + lean, high)], place, deep, 0.002), "white")


def swept(profile, y, s, a0=0.03, a1=pi - 0.03, steps=12):
    """Dingilin çevresinde dolanan kapalı (yarıçap, x) kesiti."""
    return loft([[Vector((s * x, y + cos(a) * r, AXLE + sin(a) * r)) for r, x in profile] for a in (a0 + (a1 - a0) * k / steps for k in range(steps + 1))])


def eased(table, s):
    """(yer, değer...) tablosundan yumuşak ara değer."""
    for a, b in zip(table, table[1:]):
        if s <= b[0]:
            t = (s - a[0]) / (b[0] - a[0])
            t = t * t * (3 - 2 * t)
            return [p + (q - p) * t for p, q in zip(a[1:], b[1:])]
    return list(table[-1][1:])


# --- Gövde ---

def _striped(z):
    return any(low - 1e-4 < z < high + 1e-4 for low, high in STRIPES)


def _side(out=0.0):
    """Yan duvarın dışı, alttan pencerenin altına: (x, z)."""
    line = [(SIDE - 0.045, SILL), (SIDE - 0.008, SILL + 0.016), (SIDE, SILL + 0.055)]
    for low, high in STRIPES:
        line += [(SIDE, low), (SIDE + RIB, low + 0.012), (SIDE + RIB, high - 0.012), (SIDE, high)]
    return [(x + out, z) for x, z in line]


def _wells(y, deep=0.765):
    return [cylinder(ARCH, 0.6, (s * deep, y, AXLE), 28, (0, s * HALF, 0)) for s in (1, -1)]


def _box_body(p):
    """Yük kasası: altı ve arkası açık kalın kabuk."""
    right = _side() + [(SIDE, 1.40), (SIDE, 1.95)] + [(0.793 + 0.185 * cos(a), 2.112 + 0.185 * sin(a)) for a in (HALF * k / 5 for k in range(6))] + [(0.40, 2.303)]
    outer = right + [(0.0, 2.306)] + [(-x, z) for x, z in right[::-1]]
    inner = [(-0.895, SILL), (-0.895, 2.140), (-0.875, 2.175), (-0.835, 2.190), (0.835, 2.190), (0.875, 2.175), (0.895, 2.140), (0.895, SILL)]
    rows = []
    for y, tuck in ((FRONT, 0.034), (FRONT + 0.012, 0.012), (FRONT + 0.026, 0.005), (FRONT + 0.040, 0.0), (0.45, 0.0), (1.55, 0.0), (BACK - 0.040, 0.0), (BACK - 0.010, 0.010), (BACK, 0.026)):
        rows.append([Vector((x * (1 - tuck), y, z - tuck * max(z - 1.4, 0) / 0.9)) for x, z in outer] + [Vector((x, y, z)) for x, z in inner])
    shell = carved(loft(rows), _wells(AXLES[1]))

    calm = lambda v, tone, way: 0.24 + 0.45 * tone

    def paint(mid):
        if mid.y < FRONT + 0.024 and mid.z < ROOF_Z - 0.04 and abs(mid.x) > 0.9:
            return "black", "matte", 0.04  # şoför bölümüyle birleştiği aralık: boyalıyken fenerde parlak çizgi olurdu
        if not FRONT + 0.02 < mid.y < BACK - 0.02:
            return PAINT, "glaze", 0.0, fresh
        if abs(mid.x) < 0.8951 and mid.z < 2.1901:
            return ("wood", "matte", 0.0, calm) if mid.z < 1.9 else (PAINT, "matte", -0.10, calm)
        if abs((mid - Vector((mid.x, AXLES[1], AXLE))).length - ARCH) < 0.012:
            return "black", "matte", -0.1
        return STRIPE if _striped(mid.z) else PAINT, "glaze", 0.0, fresh
    coat(p, shell, paint)
    coat(p, box((1.80, 0.050, 1.70), (0, FRONT + 0.050, 1.345), 0), lambda mid: (PAINT, "glaze", 0.0) if mid.y < FRONT + 0.03 else ("wood", "matte", 0.0, calm))


def _hold(p):
    """Kasanın içi: tahta döşeme, çıtalar, tavan lambası, tekerlek kutuları."""
    for i in range(5):
        p.add(box((0.300, BACK + 0.36, 0.045), (-0.612 + 0.306 * i, (BACK - 0.36) / 2 - 0.01, 0.5775), 0.006), ("wood_dark", "wood")[i % 2], "matte", lift=0.05)
    for s in (1, -1):
        for y0, y1 in ((-0.37, 1.070), (2.030, BACK - 0.01)):
            p.add(box((0.124, y1 - y0, 0.045), (s * 0.830, (y0 + y1) / 2, 0.5775), 0.006), "wood_dark", "matte", lift=0.05)
        for z in (0.98, 1.42, 1.84):  # ip bağlanan çıtalar
            p.add(box((0.014, BACK - FRONT - 0.13, 0.075), (s * 0.888, (BACK + FRONT) / 2 + 0.03, z), 0), "wood_light", "matte", lift=-0.04)
    for z in (0.98, 1.42, 1.84):
        p.add(box((1.74, 0.014, 0.075), (0, FRONT + 0.082, z), 0), "wood_light", "matte", lift=-0.04)
    lamp = [(0.090, 0.0), (0.094, 0.012), (0.080, 0.022), (0.074, 0.022)]
    p.add(placed(turned(lamp + [(0, 0.022)], 12), (0, 0.70, 2.190), (pi, 0, 0)), "silver", lift=0.05)
    p.add(placed(turned([(0.070, 0.020), (0.058, 0.046), (0, 0.063)], 12), (0, 0.70, 2.190), (pi, 0, 0)), "flame", "flame", lift=0.20)


def _arches(p):
    """Çamurlukların kıvrık dudağı, içindeki kutu ve gövdenin altı."""
    lip = [(0.560, 0.950), (0.560, SIDE - 0.004), (0.546, SIDE + 0.016), (0.514, SIDE + 0.050), (0.476, SIDE + 0.064), (0.450, SIDE + 0.050), (0.450, 0.950)]
    for y in AXLES:
        for s in (1, -1):
            p.add(swept(lip, y, s), PAINT, "glaze", lift=0.0, tones=soft)
            coat(p, swept([(0.448, 0.770), (0.448, 0.955), (0.472, 0.955), (0.472, 0.770)], y, s, -0.10, pi + 0.10),
                 lambda mid: ("wood_dark", "matte", 0.06) if y > 0 and mid.z > 0.56 and (mid - Vector((mid.x, y, AXLE))).length > 0.462 else ("black", "matte", -0.06))
            half = [(cos(a) * 0.474, sin(a) * 0.474) for a in (-0.10 + (pi + 0.20) * k / 12 for k in range(13))]
            coat(p, placed(slab(half, 0.016), (s * 0.770, y, AXLE), (0, 0, HALF)), lambda mid: ("wood_dark", "matte", 0.06) if y > 0 and abs(mid.x) < 0.765 else ("black", "matte", -0.06))
        p.add(tube([(-0.80, y, AXLE), (0.80, y, AXLE)], 0.036, 8), "iron", "matte")
    p.add(box((1.50, 4.10, 0.20), (0, 0.10, 0.450), 0.03), "black", "matte", lift=0.0)
    p.add(tube([(0, -1.4, 0.33), (0, 1.5, 0.33)], 0.040, 8), "iron", "matte", lift=-0.05)
    # Egzoz: sağ arka köşeden yana kıvrılır
    p.add(tube([(-0.50, 0.55, 0.325), (-0.50, 1.10, 0.325)], 0.085, 10), "iron", "matte", lift=0.06)
    p.add(wire([(-0.50, 1.08, 0.325), (-0.52, 1.80, 0.315), (-0.60, 2.08, 0.300), (-0.80, 2.135, 0.290), (-0.985, 2.140, 0.285)], 0.030, 6, 2), "iron", "matte", lift=0.08)
    p.add(placed(band([(0.026, 0), (0.040, 0), (0.044, 0.10), (0.040, 0.112), (0.030, 0.108), (0.026, 0.02)], 12), (-0.940, 2.140, 0.286), (0, -HALF, 0)), "steel", tones=chrome)


# --- Burun: maske, farlar, sırıtan ızgara ---

NOSE_Y, STATIONS = -1.47, 26
# (yükseklik, yarı en, uzunluk): alttan üste, burnun yatay dilimleri
NOSE = [(0.440, 0.900, 0.640), (0.456, 0.945, 0.690), (0.500, 0.968, 0.728), (0.600, 0.976, 0.756), (0.750, 0.978, 0.770), (0.880, 0.978, 0.764),
        (0.960, 0.977, 0.742), (1.012, 0.976, 0.706), (1.056, 0.973, 0.630), (1.096, 0.968, 0.510), (1.128, 0.950, 0.360), (1.150, 0.910, 0.215), (1.163, 0.840, 0.080)]


def _outline(wide, deep):
    """Burnun dilimi: soldan öne, sağa; eşit aralıklı noktalar."""
    e = 2 / 3.6
    dense = [Vector((wide * abs(cos(a)) ** e * (1 if cos(a) >= 0 else -1), NOSE_Y - deep * sin(a) ** e, 0)) for a in (pi * i / 400 for i in range(401))]
    dense[-1].y = NOSE_Y
    far = [0.0]
    for a, b in zip(dense, dense[1:]):
        far.append(far[-1] + (b - a).length)
    out, k = [], 0
    for i in range(STATIONS + 1):
        want = far[-1] * i / STATIONS
        while k < len(far) - 2 and far[k + 1] < want:
            k += 1
        t = (want - far[k]) / max(far[k + 1] - far[k], 1e-9)
        out.append(dense[k].lerp(dense[k + 1], min(t, 1.0)))
    return out


SLICES = [(z, _outline(w, d)) for z, w, d in NOSE]


def _nose_at(f, z, out=0.0):
    """Burnun yüzeyi: f soldan sağa 0-1, z yükseklik; `out` kadar dışında."""
    def at(f, z):
        f, z = min(max(f, 0.0), 1.0) * STATIONS, min(max(z, SLICES[0][0]), SLICES[-1][0])
        k = min(int(f), STATIONS - 1)
        row = next(i for i in range(len(SLICES) - 1) if z <= SLICES[i + 1][0] + 1e-9)
        (z0, a), (z1, b) = SLICES[row], SLICES[row + 1]
        t = (z - z0) / (z1 - z0)
        v = a[k].lerp(a[k + 1], f - k).lerp(b[k].lerp(b[k + 1], f - k), t)
        return Vector((v.x, v.y, z))
    here = at(f, z)
    if not out:
        return here
    way = (at(f + 0.01, z) - at(f - 0.01, z)).cross(at(f, z + 0.012) - at(f, z - 0.012)).normalized()
    return here + way * out * (1 if way.dot(here - Vector((0, NOSE_Y, 0.80))) > 0 else -1)


def _nose_f(x, z):
    """Öndeki `x`e düşen f."""
    low, high = 0.5, 0.0
    for _ in range(30):
        mid = (low + high) / 2
        low, high = (mid, high) if _nose_at(mid, z).x < abs(x) else (low, mid)
    return low if x > 0 else 1 - low


# Maskenin (önün ortasından uzaklığı, üstü, altı)
MASK = [(0.00, 0.978, 0.842), (0.14, 0.998, 0.800), (0.32, 1.040, 0.712), (0.56, 1.056, 0.676), (0.80, 1.036, 0.706), (0.96, 1.006, 0.792), (1.15, 1.018, 0.872), (1.35, 1.070, 0.950), (1.60, 1.124, 1.012)]


def _nose(p):
    coat(p, carved(loft([[Vector((v.x, v.y, z)) for v in path] for z, path in SLICES]), _wells(AXLES[0])),
         lambda mid: ("black", "matte", -0.06) if abs((mid - Vector((mid.x, AXLES[0], AXLE))).length - ARCH) < 0.012 or abs(mid.x) < 0.7651 and abs(abs(mid.x) - 0.765) < 1e-3 else (PAINT, "glaze", 0.0, soft))
    long = sum((b - a).length for a, b in zip(SLICES[5][1], SLICES[5][1][1:]))
    rows = []
    for k in range(STATIONS + 1):
        f = k / STATIONS
        top, low = eased(MASK, abs(f - 0.5) * long)
        at = lambda t, out: _nose_at(f, low + (top - low) * t, out)
        rows.append([at(t, o) for t, o in ((0.0, -0.010), (0.035, RIB * 0.8), (0.12, RIB), (0.37, RIB), (0.63, RIB), (0.88, RIB), (0.965, RIB * 0.8), (1.0, -0.010))] + [at(0.6, -0.030), at(0.4, -0.030)])
    p.add(loft(rows), FELT, "matte", lift=0.03)
    # Kaputun ortasındaki krom çıta
    ridge = [_nose_at(0.5, z, 0.004) for z in (1.030, 1.056, 1.096, 1.128, 1.146)]
    p.add(tube(ridge, [0.010, 0.013, 0.013, 0.013, 0.010], 6), "steel", tones=chrome)
    p.add(orb((0.020, 0.030, 0.016), ridge[0] + Vector((0, -0.006, 0.004)), 8, 5), "steel", tones=chrome)


def _lamp_at(s):
    return _nose_at(_nose_f(s * LAMP.x, LAMP.z), LAMP.z, RIB)


def _eyes(p):
    """Farlar, gözleri; kapakları ayrı parçadır."""
    lids = []
    for s, side in ((1, "left"), (-1, "right")):
        at = _lamp_at(s)
        put = lambda shape: placed(shape, at, (HALF, 0, s * 0.10))
        p.add(put(turned([(0.150, -0.030), (0.180, -0.010), (0.186, 0.012), (0.178, 0.030), (0.166, 0.036), (0.158, 0.024)], 20)), "steel", tones=chrome)
        p.add(put(turned([(0.152, 0.016), (0.138, 0.046), (0.088, 0.080), (0, 0.094)], 18)), "yellow", "jewel", lift=0.22)
        lid = Piece(f"van_lid_{side}", at)
        if lids:
            lid.twin = lids[0]
        else:  # göz kapağı: iki ucu yanda birleşen küre dilimi; açılınca burnun içine kıvrılır
            r, rows = 0.166, []
            for i in range(9):
                a = -1.40 + 2.80 * i / 8
                arc = lambda grow, turns: [at + Vector((sin(a) * grow, -cos(a) * cos(b) * grow * 0.80, cos(a) * sin(b) * grow)) for b in turns]
                rows.append(arc(r + 0.005, (0.27, 0.34)) + arc(r, (0.38, 0.80, 1.25, 1.75, 2.30, 2.95)) + arc(r - 0.010, (2.95, 1.75, 0.80, 0.29)))
            lid.add(loft(rows), FELT, "matte", lift=0.10)
        lids.append(lid)
    return lids


def _grin(p):
    """Izgara: sırıtan ağız. Dişlerinden biri altın."""
    top = curve([(-0.415, 0, 0.672), (-0.235, 0, 0.640), (0, 0, 0.630), (0.235, 0, 0.640), (0.415, 0, 0.672)], 2)
    low = curve([(0.420, 0, 0.634), (0.300, 0, 0.564), (0, 0, 0.532), (-0.300, 0, 0.564), (-0.420, 0, 0.634)], 2)
    y = _nose_at(0.5, 0.60).y
    ring_ = [Vector((v.x, y - 0.012 + 0.05 * v.x ** 2, v.z)) for v in top + low]
    p.add(slab([(v.x, v.z) for v in ring_], 0.050, (0, y + 0.016, 0)), "black", "matte", lift=-0.16)
    p.add(tube(ring_, 0.015, 6, closed=True), "steel", tones=chrome)
    for i in range(10):
        x = 0.072 * (i - 4.5)
        up, down = 0.630 + 0.22 * x * x, 0.532 + 0.40 * x * x
        p.add(box((0.048, 0.030, up - down - 0.010), (x, y - 0.010 + 0.05 * x * x, (up + down) / 2 + 0.002), 0.011), *(("gold", "gilt") if i == 6 else ("white", "glaze")), lift=0.02)


def _bumpers(p):
    path = [(-1.000, -1.990), (-0.965, -2.130), (-0.850, -2.235), (-0.560, -2.300), (0, -2.325), (0.560, -2.300), (0.850, -2.235), (0.965, -2.130), (1.000, -1.990)]
    p.add(tube(curve([(x, y, 0.470) for x, y in path], 2), 0.056, 8, squash=1.25), "steel", tones=chrome)
    for s in (1, -1):
        p.add(orb(0.058, (s * 1.000, -1.990, 0.470), 8, 5), "steel", tones=chrome)
        p.add(turned([(0.022, 0.390), (0.034, 0.402), (0.036, 0.470), (0.034, 0.545), (0.018, 0.564)], 8, (s * 0.440, -2.362, 0), squash=(1, 0.75)), "steel", tones=chrome)
        p.add(box((0.05, 0.30, 0.06), (s * 0.560, -2.140, 0.440), 0.01), "iron", "matte")
    _plate(p, (0, -2.388, 0.470), 0.0)
    # Arkada tahta basamak
    p.add(box((1.960, 0.150, 0.058), (0, 2.330, 0.512), 0.012), "wood_light", "matte", lift=0.02)
    for s in (1, -1):
        p.add(box((0.060, 0.156, 0.070), (s * 0.952, 2.331, 0.511), 0.012), "iron", lift=0.10)
        p.add(box((0.040, 0.22, 0.10), (s * 0.60, 2.250, 0.445), 0.01), "iron", "matte")
    p.add(box((1.940, 0.022, 0.100), (0, 2.395, 0.470), 0.008), "iron", lift=0.02)
    _plate(p, (0, 2.409, 0.470), pi)


def _plate(p, at, turn):
    """Plaka: hapishane duvarındaki gibi beşlik çentik, iki kez."""
    put = lambda shape: placed(shape, at, (0, 0, turn))
    p.add(put(box((0.330, 0.016, 0.112), bevel=0.006)), "black", "matte", lift=0.02)
    p.add(put(box((0.310, 0.012, 0.094), (0, -0.006, 0), 0.004)), "white", "glaze", lift=0.0)
    for s in (1, -1):
        for i in range(4):
            p.add(put(box((0.009, 0.006, 0.062), (s * 0.075 + (i - 1.5) * 0.024, -0.0135, 0), 0, (0, 0.06 * (-1) ** i, 0))), "black", "matte", lift=-0.2)
        p.add(put(box((0.112, 0.006, 0.009), (s * 0.075, -0.0165, 0), 0, (0, -0.42, 0))), "red", "matte", lift=0.0)


# --- Şoför bölümü ---

ROOF_Z, RAKE = 2.045, 0.245      # pencerelerin üstü; ön camın yatıklığı


def _lean(z):
    """Pencerelerin olduğu yerde yan duvar içeri yatar."""
    t = max(z - WINDOW, 0.0) / (ROOF_Z - WINDOW)
    return SIDE - 0.092 * t ** 1.3


def _wind(x, t):
    """Ön cam: x, yükseklik oranı 0-1."""
    return Vector((x * (1 - 0.090 * t ** 1.3), -1.540 + RAKE * t + 0.110 * (x / 0.9) ** 2, WINDOW - 0.020 + (ROOF_Z - WINDOW + 0.020) * t))


def _cabin(p):
    tall = ROOF_Z - WINDOW
    corner = _wind(SIDE - 0.02, 0.0).y
    front = lambda v: corner + RAKE * v / tall
    for s in (1, -1):
        # Yan duvarın altı, üstünde dışa taşan kapı
        for y0, y1, out in ((-1.475, FRONT + 0.02, 0.0), (-1.385, -0.540, 0.014)):
            line = _side(out) + [(SIDE + out, WINDOW + 0.004)]
            line = [q for q in line if not out or q[1] > SILL + 0.04]
            inner = 0.920 if out else 0.905
            loop = line + [(inner, WINDOW + 0.004), (inner, line[0][1])]
            rows = [[Vector((s * (x - (tuck if x > 0.92 else 0)), y, z)) for x, z in loop] for y, tuck in ((y0, 0.012), (y0 + 0.010, 0.0), (-1.380, 0.0), (y1 - 0.010, 0.0), (y1, 0.012)) if not out or y != -1.380]
            wells = [w for w in _wells(AXLES[0]) if w[0][0].x * s > 0]
            gap = lambda y: y > y1 - 0.008 or (out and y < y0 + 0.008)     # kapının iki kenarı ve kasayla birleşen uç: aralık koyu durur
            coat(p, carved(loft(rows), wells), lambda mid: (("black", "matte", 0.04) if abs(mid.x) < inner + 0.0001 or gap(mid.y) else (FELT, "matte", 0.03) if not out and mid.y < -1.379 and _striped(mid.z) and mid.z > 1.0 and abs(mid.x) > 0.93 else (STRIPE if _striped(mid.z) and abs(mid.x) > 0.93 else PAINT, "glaze", 0.0, fresh)))
        # Pencereli üst: gövdenin direkleri, sonra kapının çerçevesi
        place = lambda out: lambda u, v, d: Vector((s * (_lean(WINDOW + v) + out - d), front(v) + u * (FRONT + 0.02 - front(v)), WINDOW + v))
        p.add(pierced(*framed((0, 0, 1, tall), (0.075, 0.035, 0.900, tall - 0.050), 0.07), place(0.0), 0.050), PAINT, "glaze", lift=0.0)
        rim, hole = framed((0.045, 0.004, 0.925, tall - 0.020), (0.115, 0.070, 0.860, tall - 0.085), 0.075)
        frame = pierced(rim, hole, place(0.014), 0.030)
        p.add(frame, PAINT, "glaze", lift=0.03)
        for k in range(2, len(frame[1]), 4):     # dış kenarı: kapının aralığı
            p.tones[k - len(frame[1])] = ("black", 0.04, None, "matte")
        glass(p, pane(hole, place(0.0), 0.004))
        shine(p, place(0.0), -0.003, ((0.22, 0.10), (0.36, 0.04)), 0.12, tall - 0.12, 0.26)
        path = [place(0.017)(u, v, 0.0) for u, v in hole]
        p.add(tube(path, 0.011, 4, closed=True), "black", "matte", lift=0.10)
        # Kapının kolu ve menteşeleri
        handle = SIDE + 0.040
        p.add(wire([(s * SIDE, -0.680, 0.966), (s * handle, -0.672, 0.970), (s * (handle + 0.006), -0.620, 0.970), (s * handle, -0.575, 0.966), (s * (SIDE + 0.02), -0.568, 0.962)], 0.011, 5, 2), "steel", tones=chrome)
        p.add(placed(turned([(0.024, 0), (0.022, 0.012), (0, 0.014)], 9), (s * (SIDE + 0.012), -0.590, 0.900), (0, s * HALF, 0)), "silver", lift=0.05)
        for z in (0.955, 1.075):
            p.add(tube([(s * (SIDE + 0.018), -1.400, z - 0.030), (s * (SIDE + 0.018), -1.400, z + 0.030)], 0.014, 7), "silver", lift=0.0)
        _mirror(p, s)
    # Ön cam: ortadan direkli iki pencere
    for s in (1, -1):
        rim, hole = framed((0, 0, 0.958, 1), (0.036, 0.085, 0.872, 0.930), 0.090)
        far = lambda u, v, d: _wind(s * u, v) + Vector((0, d, d * -0.15))
        p.add(pierced(rim, hole, far, 0.050), PAINT, "glaze", lift=0.02)
        glass(p, pane(hole, far, 0.022))
        shine(p, far, 0.008, ((0.16, 0.13), (0.34, 0.05)) if s > 0 else ((0.44, 0.13), (0.62, 0.05)), 0.13, 0.89, 0.20 * s)
        p.add(tube([far(u, v, 0.0) for u, v in hole], 0.012, 4, closed=True), "black", "matte", lift=0.10)
        # Köşe direği
        post = [_wind(s * 0.958, t) + Vector((s * 0.002, 0.004, 0)) for t in (0.0, 0.33, 0.66, 1.0)]
        p.add(tube(post, [0.040, 0.037, 0.036, 0.036], 8), PAINT, "glaze", lift=0.06)
        # Silecek
        a, b = far(0.42, 0.055, -0.020), far(0.16, 0.42, -0.020)
        p.add(tube([a, a.lerp(b, 0.5) + Vector((0, -0.010, 0)), b], [0.009, 0.006, 0.005], 5), "iron", lift=0.05)
        p.add(tube([far(0.10, 0.36, -0.012), far(0.24, 0.56, -0.012)], 0.0075, 5), "black", "matte")
        p.add(orb(0.018, a, 8, 5), "iron", lift=0.10)
    # Bere: kabarık, bir yana yatık
    rings, e = [], 2 / 2.7
    for k, z, slip in ((0.86, 2.018, 0), (0.965, 2.012, 0), (1.000, 2.028, 0), (1.032, 2.066, 0.004), (1.030, 2.112, 0.010), (0.965, 2.160, 0.020), (0.800, 2.202, 0.032), (0.520, 2.230, 0.040), (0.200, 2.240, 0.044)):
        path = []
        for i in range(28):
            c, n = cos(2 * pi * (i + 0.5) / 28), sin(2 * pi * (i + 0.5) / 28)
            path.append(Vector((0.950 * k * abs(c) ** e * (1 if c > 0 else -1) + slip, -0.915 + 0.440 * k * abs(n) ** e * (1 if n > 0 else -1), z - 0.030 * max(c, 0) * (k > 1.0) + 0.006 * sin(3 * 2 * pi * i / 28) * (0.5 < k < 1.0))))
        rings.append(path)
    p.add(loft(rings), FELT, "matte", lift=0.05)
    p.add(wire([(0.044, -0.895, 2.232), (0.050, -0.888, 2.262), (0.072, -0.880, 2.284)], [0.019, 0.015, 0.014], 6, 2), FELT, "matte", lift=0.18)


def _mirror(p, s):
    """Yan ayna: krom kolun ucunda yuvarlak."""
    root = Vector((s * (SIDE + 0.006), -1.415, 1.210))
    at = Vector((s * 1.092, -1.470, 1.400))
    p.add(wire([root, root + Vector((s * 0.060, -0.030, 0.020)), at + Vector((-s * 0.020, 0.010, -0.110)), at + Vector((0, 0.004, -0.070))], 0.0100, 5, 2), "steel", tones=chrome)
    put = lambda shape: placed(shape, at, (-HALF, 0, -s * 0.16))
    p.add(put(turned([(0, -0.038), (0.050, -0.028), (0.080, 0.000), (0.080, 0.016), (0.070, 0.013)], 14)), "steel", tones=chrome)
    p.add(put(turned([(0.071, 0.010), (0, 0.0165)], 14)), "sapphire", "glaze", lift=0.26)


def _cockpit(p):
    """Camdan görünen iç: kapitone koltuk, direksiyon, göstergeler, dikiz aynasından sarkan zarlar."""
    p.add(box((1.800, 0.980, 0.040), (0, -0.970, 0.560), 0), "black", "matte", lift=0.02)
    p.add(quilted(lambda u, v, puff: ((2 * u - 1) * 0.830, -0.560 - 0.090 * v - 0.030 * puff * min(1, 6 * min(u, 1 - u)) - 0.0 * v, 1.560 - 0.720 * v), 8, 3, (0, 0.050, 0), 2), "leather", "matte", lift=0.06)
    p.add(quilted(lambda u, v, puff: ((2 * u - 1) * 0.830, -0.620 - 0.440 * v, 0.900 - 0.020 * v + 0.028 * puff * min(1, 6 * min(u, 1 - u), 5 * (1 - v))), 8, 2, (0, 0, -0.140), 2), "leather", "matte", lift=0.10)
    p.add(tube([(-0.830, -0.585, 1.565), (0.830, -0.585, 1.565)], 0.022, 7), "leather", "matte", lift=0.18)
    p.add(box((1.640, 0.360, 0.180), (0, -0.800, 0.670), 0.02), "wood_dark", "matte")
    # Torpido
    p.add(box((1.800, 0.250, 0.200), (0, -1.360, 1.060), 0.045), "wood", "glaze", lift=0.06)
    for x, r in ((0.330, 0.050), (0.500, 0.060)):
        put = lambda shape: placed(shape, (x, -1.232, 1.080), (-HALF, 0, 0))
        p.add(put(turned([(r * 1.10, 0), (r, 0.014), (r * 0.88, 0.008)], 12)), "silver", lift=0.05)
        p.add(put(turned([(r * 0.90, 0.007), (0, 0.0125)], 12)), "white", "matte", lift=0.10)
        p.add(placed(box((0.006, 0.004, r * 0.8), (0, 0, r * 0.35), 0), (x, -1.2170, 1.080), (0, 0.7 - x, 0)), "red", "matte")
    # Direksiyon: kasnağı şoföre yatık
    hub = Vector((0.420, -1.090, 1.215))
    turn = (-0.62, 0, 0)
    p.add(ring(0.168, 0.0150, hub, 18, turn, 5), "black", "glaze", lift=0.10)
    p.add(placed(joined([tube([(0, 0, 0), (cos(a) * 0.165, sin(a) * 0.165, 0)], 0.009, 5) for a in (HALF, HALF + 2 * pi / 3, HALF + 4 * pi / 3)]), hub, turn), "silver", lift=0.06)
    p.add(placed(turned([(0.040, -0.020), (0.042, 0.008), (0.026, 0.020), (0, 0.023)], 12), hub, turn), "red", "glaze", lift=0.10)
    p.add(tube([hub, Vector((0.420, -1.270, 1.010))], 0.018, 7), "iron", "matte", lift=0.05)
    # Vites: topuzu sekiz numaralı bilardo topu
    p.add(tube([(0.020, -1.110, 0.590), (0.020, -1.080, 0.860), (0.030, -1.030, 1.000)], 0.011, 5), "silver", lift=0.05)
    p.add(orb(0.038, (0.032, -1.024, 1.026), 9, 6), "black", "glaze", lift=0.12)
    p.add(orb((0.018, 0.018, 0.006), (0.034, -1.018, 1.060), 7, 3), "white", "glaze", lift=0.10)
    # Dikiz aynası ve zarlar
    p.add(box((0.260, 0.024, 0.076), (0, -1.255, 1.905), 0.010), "black", "glaze", lift=0.10)
    p.add(box((0.238, 0.008, 0.058), (0, -1.240, 1.905), 0.003), "sapphire", "glaze", lift=0.26)
    p.add(tube([(0, -1.270, 1.905), (0, -1.300, 2.010)], 0.008, 5), "iron", "matte")
    for x, z, turn_ in ((-0.190, 1.715, 0.5), (-0.112, 1.672, -0.35)):  # yolcu tarafında: şoförün yüzünü kapatmaz
        p.add(tube([(-0.110, -1.246, 1.870), (x, -1.240, z + 0.040)], 0.0030, 4), "white", "matte", lift=0.10)
        _die(p, (x, -1.240, z), 0.066, turn_)
    # Torpidonun üstünde katlanmış harita
    p.add(box((0.300, 0.150, 0.010), (-0.420, -1.380, 1.166), 0.002, (0, 0, 0.18)), "cream", "matte", lift=0.10)


def _die(p, at, size, turn):
    put = lambda shape: placed(shape, at, (0.12, 0.10, turn))
    p.add(put(box((size,) * 3, bevel=size * 0.16)), "red", "matte", lift=0.14)
    spots = ((0, 0),), ((-1, -1), (1, 1)), ((-1, -1), (0, 0), (1, 1)), ((-1, -1), (1, 1), (-1, 1), (1, -1))
    dot = [(cos(a) * size * 0.095, sin(a) * size * 0.095) for a in (2 * pi * (i + 0.5) / 5 for i in range(5))]
    dots = [placed(slab([(u * size * 0.24 + x, v * size * 0.24 + z) for x, z in dot], 0.006, (0, -size * 0.5, 0)), rot=(0, 0, k * HALF)) for k, face in enumerate(spots) for u, v in face]
    p.add(put(joined(dots)), "white", "matte", lift=0.10)


# --- Yanlar, tekerlekler, arka kapılar ---

def _sign(p, s):
    """Değirmenin tabelası: iki başağın arasında yel değirmeni."""
    put = lambda shape: placed(shape, (s * (SIDE - 0.002), 0.480, 1.700), (0, 0, s * HALF))
    face = lambda shape: put(placed(shape, rot=(HALF, 0, 0)))
    disc = turned([(0.352, 0), (0.352, 0.014), (0.342, 0.020), (0.330, 0.015), (0.262, 0.013), (0.258, 0.019), (0, 0.020)], 24)
    coat(p, face(disc), lambda mid: ((TRIM, "glaze", 0.06, even) if (r := (mid - Vector((mid.x, 0.480, 1.700))).length) > 0.329 else (STRIPE, "glaze", 0.0, even) if r > 0.2595 else ("blue", "glaze", 0.14, even)))
    # Kulesi, kapısı, penceresi, çatısı
    p.add(put(slab([(-0.082, -0.176), (0.082, -0.176), (0.054, 0.030), (-0.054, 0.030)], 0.012, (0, -0.0240, 0))), "white", "glaze", lift=0.12)
    p.add(put(slab([(-0.030, -0.170), (0.030, -0.170), (0.030, -0.116), (0.018, -0.096), (0, -0.089), (-0.018, -0.096), (-0.030, -0.116)], 0.012, (0, -0.0275, 0))), "wood_dark", "glaze", lift=0.0)
    p.add(put(slab([(cos(a) * 0.016, -0.040 + sin(a) * 0.020) for a in (2 * pi * i / 8 for i in range(8))], 0.012, (0, -0.0275, 0))), "wood_dark", "glaze", lift=0.0)
    p.add(put(slab([(-0.066, 0.026)] + [(-cos(a) * 0.060, 0.034 + sin(a) * 0.060) for a in (pi * i / 8 for i in range(9))] + [(0.066, 0.026)], 0.014, (0, -0.0260, 0))), STRIPE, "glaze", lift=0.02)
    # Kanatları
    for k in range(4):
        arm = lambda shape: put(placed(shape, (0, 0, 0.048), (0, 0.55 + k * HALF, 0)))
        p.add(arm(box((0.012, 0.007, 0.205), (0, -0.0385, 0.105), 0)), "wood", "glaze", lift=0.0)
        p.add(arm(slab([(0.006, 0.052), (0.056, 0.060), (0.056, 0.200), (0.006, 0.192)], 0.005, (0, -0.0370, 0))), TRIM, "glaze", lift=0.02)
        for z in (0.102, 0.150):
            p.add(arm(box((0.050, 0.004, 0.0065), (0.031, -0.0405, z), 0)), "wood", "glaze", lift=0.0)
    p.add(put(orb((0.017, 0.012, 0.017), (0, -0.0430, 0.048), 8, 4)), "gold", lift=0.12)
    # Tepenin çimeni ve iki başak
    hill = [(cos(a) * 0.2560, sin(a) * 0.2560) for a in (pi + 0.745 + (pi - 1.49) * i / 12 for i in range(13))]
    p.add(put(slab(hill + [(0.090, -0.160), (0, -0.152), (-0.090, -0.160)], 0.008, (0, -0.0225, 0))), "green", "glaze", lift=0.04)
    for k in (1, -1):
        stem = [Vector((k * cos(a) * 0.296, -0.0165, sin(a) * 0.296)) for a in (-1.30 + 1.85 * i / 5 for i in range(6))]
        p.add(put(tube(stem, 0.0055, 4)), TRIM, "glaze", lift=0.08)
        for a in (-0.60 + 0.185 * j for j in range(7)):
            for side in (1, -1):
                grain = placed(turned([(0, -0.012), (0.0140, 0.012), (0, 0.052)], 4, squash=(1, 0.7)), (side * 0.0135, 0, 0.004), (0, side * 0.42, 0))
                p.add(put(placed(grain, (k * cos(a) * 0.296, -0.0205, sin(a) * 0.296), (0, -a if k > 0 else a, 0))), TRIM, "glaze", tones=lambda v, t, n: 0.56)


def _wheels():
    """Dört tekerlek tek ağdır; soldakiler dışa, sağdakiler dönüp öbür yana bakar."""
    first, out = None, []
    for y, place in zip(AXLES, ("front", "rear")):
        for s, side in ((1, "left"), (-1, "right")):
            p = Piece(f"van_wheel_{place}_{side}", (s * 0.910, y, AXLE))
            p.turn = 0.0 if s > 0 else pi
            out.append(p)
            if first:
                p.twin = first
                continue
            first = p
            put = lambda shape: placed(shape, (0.790, y, AXLE), (0, HALF, 0))
            tyre = [(0.180, 0.030), (0.340, 0.000), (0.386, 0.022), (0.400, 0.070), (0.400, 0.170), (0.388, 0.214), (0.346, 0.238), (0.340, 0.243), (0.290, 0.246), (0.268, 0.234), (0.262, 0.243), (0.246, 0.238), (0.236, 0.214), (0.150, 0.224), (0, 0.226)]

            def paint(mid):
                r, out_ = (mid - Vector((mid.x, y, AXLE))).length, mid.x - 0.790
                if r < 0.266 and out_ > 0.1:
                    return STRIPE, "glaze", 0.04, even
                return (PAINT, "glaze", 0.06, even) if 0.285 < r < 0.342 and out_ > 0.23 else ("black", "matte", -0.10 if out_ < 0.05 else -0.03, even)
            coat(p, put(turned(tyre, 20)), paint)
            for k in range(6):  # jantın delikleri: döndüğü görünsün
                a = 2 * pi * k / 6
                p.add(put(placed(turned([(0.030, -0.004), (0.026, 0.005), (0, 0.006)], 7, squash=(1.0, 1.35)), (cos(a) * 0.196, sin(a) * 0.196, 0.2165), (0, 0, a))), "black", "matte", tones=lambda v, t, n: 0.30)
            p.add(put(turned([(0.136, 0.218), (0.132, 0.242), (0.086, 0.260), (0.040, 0.264)], 16)), "steel", tones=lambda v, t, n: 0.30 + 0.62 * max(n.x, 0.0) ** 4)
            p.add(put(turned([(0.042, 0.260), (0.034, 0.272), (0, 0.273)], 8)), TRIM, "glaze", lift=0.05, tones=even)
    return out


def _rear(p):
    """Kasanın ağzının çevresi: lambalar ve kapıların üstündeki tabela ışığı."""
    for s in (1, -1):
        at = lambda z: (s * 0.937, BACK - 0.004, z)
        p.add(placed(turned([(0.040, 0), (0.044, 0.010), (0.038, 0.020), (0.033, 0.014)], 12, squash=(1, 2.45)), at(0.985), (-HALF, 0, 0)), "steel", tones=chrome)
        for z, tall, color in ((0.952, 1.55, "red"), (1.050, 0.72, "orange")):
            p.add(placed(turned([(0.031, 0.008), (0.026, 0.030), (0, 0.040)], 10, squash=(1, tall)), at(z), (-HALF, 0, 0)), color, "jewel", lift=0.10)


def _door(side, s):
    d = Piece(f"van_door_{side}", (s * 0.90, 2.30, 0.60))
    x0, x1, z0, z1 = 0.008, 0.884, 0.612, 2.168
    # Altı şeritli, üstü pencereli kanat
    line = [(0.0, z0), (0.024, z0 + 0.010)]
    for low, high in STRIPES:
        low = max(low, z0 + 0.012)
        line += [(0.024, low), (0.024 + RIB, low + 0.012), (0.024 + RIB, high - 0.012), (0.024, high)]
    loop = line + [(0.024, 1.300), (-0.024, 1.300), (-0.024, z0)]
    rows = [[Vector((s * x, 2.300 + y - (tuck if y > 0.02 else 0), z)) for y, z in loop] for x, tuck in ((x0, 0.012), (x0 + 0.010, 0.0), (x1 - 0.010, 0.0), (x1, 0.012))]
    coat(d, loft(rows), lambda mid: ("wood", "matte", 0.04) if mid.y < 2.2761 else (STRIPE if _striped(mid.z) else PAINT, "glaze", 0.0, fresh))
    rim, hole = framed((x0 + 0.001, 1.296, x1 - 0.001, z1), (0.170, 1.480, 0.725, 2.010), 0.100, 4, 0)  # kenarı alttakiyle aynı düzleme gelmesin
    place = lambda u, v, depth: Vector((s * u, 2.324 - depth, v))
    coat(d, pierced(rim, hole, place, 0.048), lambda mid: ("wood", "matte", 0.04) if mid.y < 2.2761 else (PAINT, "glaze", 0.0, fresh))
    glass(d, pane(hole, place, 0.021))
    for y in (2.327, 2.273):
        d.add(tube([Vector((s * u, y, v)) for u, v in hole], 0.0135, 4, closed=True), "black", "matte", lift=0.10)
    # Menteşeler ve kol
    for z in (0.760, 1.390, 2.050):
        d.add(tube([(s * 0.895, 2.336, z - 0.050), (s * 0.895, 2.336, z + 0.050)], 0.016, 6), "steel", tones=chrome)
        d.add(box((0.150, 0.008, 0.040), (s * 0.812, 2.330, z), 0), "silver", lift=-0.10)
    d.add(wire([(s * 0.085, 2.324, 1.420), (s * 0.085, 2.362, 1.400), (s * 0.085, 2.366, 1.300), (s * 0.085, 2.362, 1.210), (s * 0.085, 2.330, 1.190)], 0.012, 5, 2), "steel", tones=chrome)
    # İç yüzü: hırsızın takım panosu
    d.add(box((0.760, 0.012, 0.700), (s * 0.446, 2.271, 1.020), 0.004), "wood_light", "matte", lift=-0.02)
    (_ropes if s > 0 else _tools)(d, s)
    return d


def _ropes(d, s):
    """Sol kanadın içi: askıda ip kangalı ve levye."""
    at = Vector((s * 0.300, 2.246, 1.060))
    for r, y, grow in ((0.142, 0.0, 1.10), (0.130, -0.016, 1.16)):
        d.add(tube([at + Vector((sin(a) * r, y * 0.5, -0.060 + cos(a) * r * grow)) for a in (2 * pi * i / 15 for i in range(15))], 0.0140, 5, closed=True), "wood_light", "matte", lift=0.10)
    d.add(ring(0.030, 0.0125, at + Vector((0, 0, 0.088)), 10, (0, 0.2, 0), 6), "wood_light", "matte", lift=0.02)
    d.add(placed(cylinder(0.013, 0.050, bevel=0.003, sides=8), at + Vector((0, 0.024, 0.066)), (HALF, 0, 0)), "iron", lift=0.10)
    bar = [(0.640, 0.740), (0.652, 1.080), (0.655, 1.240), (0.640, 1.300), (0.600, 1.318), (0.572, 1.290)]
    d.add(wire([(s * x, 2.248, z) for x, z in bar], [0.013, 0.013, 0.013, 0.013, 0.012, 0.007], 6, 2), "red", "glaze", lift=0.04)
    for z in (0.860, 1.170):
        d.add(box((0.070, 0.022, 0.026), (s * 0.650, 2.253, z), 0.004), "leather", "matte", lift=0.10)


def _tools(d, s):
    """Sağ kanadın içi: raptiyeli hazine haritası, el feneri ve maymuncuklar."""
    w, h, cx, cz = 0.300, 0.250, 0.250, 1.150
    sheet = lambda u, v, y: Vector((s * cx + (u - 0.5) * w, y - 0.004 * sin(pi * u * 2), cz + (v - 0.5) * h))
    grid = [(u / 4, v / 2) for v in range(3) for u in range(5)]
    front, back = [sheet(u, v, 2.260) for u, v in grid], [sheet(u, v, 2.2635) for u, v in grid]
    quads = [[5 * r + i, 5 * r + i + 1, 5 * r + 6 + i, 5 * r + 5 + i] for r in range(2) for i in range(4)]
    rim = [0, 1, 2, 3, 4, 9, 14, 13, 12, 11, 10, 5]
    d.draw((front + back, quads + [[15 + i for i in q[::-1]] for q in quads] + [[a, b, 15 + b, 15 + a] for a, b in zip(rim, rim[1:] + rim[:1])]), "island",
           lambda v, f: (0.5 + (v.x - s * cx) / w, 0.5 + (v.z - cz) / h))
    for k in (1, -1):
        d.add(orb((0.012, 0.008, 0.012), (s * cx + k * 0.130, 2.254, cz + 0.105), 8, 5), "red", "glaze", lift=0.14)
    torch = lambda shape: placed(shape, (s * 0.620, 2.236, 0.800), (0.0, 0.10, 0))
    d.add(torch(turned([(0.018, 0), (0.021, 0.008), (0.021, 0.190), (0.034, 0.232), (0.036, 0.262), (0.030, 0.262), (0, 0.252)], 12)), "blue_dark", "glaze", lift=0.12)
    d.add(torch(turned([(0.0225, 0.020), (0.0225, 0.032), (0, 0.032)], 12)), TRIM, "glaze")
    for z in (0.860, 0.940):
        d.add(box((0.062, 0.030, 0.022), (s * 0.620 + (z - 0.80) * 0.10, 2.252, z), 0.004), "leather", "matte", lift=0.10)
    hook = Vector((s * 0.300, 2.258, 0.930))
    d.add(ring(0.034, 0.004, hook + Vector((0, 0, -0.034)), 14, (HALF, 0, 0), 5), "silver", lift=0.06)
    for k, lean in enumerate((-0.42, -0.10, 0.22, 0.52)):
        pick = lambda shape: placed(shape, hook + Vector((0, 0, -0.066)), (0, lean, 0))
        d.add(pick(box((0.009, 0.004, 0.130), (0, -0.002 - 0.003 * k, -0.065), 0.001)), ("silver", "gold", "iron", "silver")[k], lift=0.08)
        d.add(pick(box((0.022, 0.004, 0.008), (0.008 if k % 2 else -0.008, -0.002 - 0.003 * k, -0.126), 0.001)), ("silver", "gold", "iron", "silver")[k], lift=0.08)


def _bandage(p):
    """Göçüğün üstünde çapraz iki yara bandı: bu araba çok soygun gördü."""
    for turn in (0.75, -0.70):
        put = lambda shape: placed(shape, (-(SIDE - 0.001), -0.170, 1.360), (0, 0, -HALF))
        strip = [(x * 0.140, z * 0.036) for x, z in ((-1, -0.55), (-0.90, -1), (0.90, -1), (1, -0.55), (1, 0.55), (0.90, 1), (-0.90, 1), (-1, 0.55))]
        deep = 0.010 if turn > 0 else 0.017
        p.add(put(placed(slab(strip, deep), (0, -deep / 2, 0), (0, turn, 0))), "skin", "matte", lift=0.04)
    p.add(placed(box((0.052, 0.006, 0.052), bevel=0.002), (-(SIDE + 0.018), -0.170, 1.360), (0, 0.0, -HALF)), "skin", "matte", lift=0.20)


def getaway_van():
    """2,2 x 4,8 m. Arka kapıdan 1,5 m'lik eşya geçer."""
    p = Piece("getaway_van", smooth=40)
    _box_body(p)
    _hold(p)
    _nose(p)
    lids = _eyes(p)
    _grin(p)
    _bumpers(p)
    _cabin(p)
    _cockpit(p)
    _arches(p)
    _rear(p)
    _bandage(p)
    for s in (1, -1):
        _sign(p, s)
    return finish([p, _door("left", 1), _door("right", -1)] + lids + _wheels(), reach=0.34)  # sürücüye göre sol +X'tedir


def driver_cap():
    """Şoför kazın kasketi ve göz maskesi. Başlangıcı kazın baş kemiğidir, önü -Y."""
    p = Piece("driver_cap", smooth=50)
    # Maske: birds.goose'daki kafa topunun üstünde, gözlerin çevresinde genişleyen kuşak; gözler içinden taşar
    head, size, n = Vector((0, -0.015, 0.050)), Vector((0.090, 0.106, 0.088)), 26
    verts, faces = [], []
    for i in range(n):
        a = 2 * pi * i / n
        near = abs((a + pi) % (2 * pi) - pi) - 0.70
        eye = exp(-(near / 0.42) ** 2)
        low, high = 0.026 - 0.028 * eye, 0.054 + 0.024 * eye
        for grow, heights in ((0.006, (0, 0.33, 0.67, 1)), (-0.005, (1, 0.5, 0))):
            for t in heights:
                h = low + (high - low) * t
                out = (1 - (h / size.z) ** 2) ** 0.5
                verts.append(head + Vector((sin(a) * (size.x * out + grow), -cos(a) * (size.y * out + grow), h)))
    m = len(verts) // n
    for i in range(n):
        for k in range(m):
            faces.append([i * m + k, (i + 1) % n * m + k, (i + 1) % n * m + (k + 1) % m, i * m + (k + 1) % m])
    p.add((verts, faces), FELT, "matte", lift=0.04)
    for s in (1, -1):  # arkadaki düğümün uçları
        p.add(placed(slab([(-0.012, 0), (0.012, 0), (0.024, -0.095), (0.004, -0.086), (-0.014, -0.100)], 0.005), (s * 0.006, 0.098, 0.090), (0.35, -s * 0.42, 0)), FELT, "matte", lift=0.04)
    p.add(orb((0.018, 0.012, 0.014), (0, 0.098, 0.090), 7, 4), FELT, "matte", lift=0.08)
    # Kasket
    put = lambda shape: placed(shape, (0, 0.004, 0.120), (-0.20, 0, 0))
    p.add(put(turned([(0.070, 0.0), (0.081, 0.001), (0.082, 0.028)], 18, squash=(1, 1.06))), STRIPE, "matte", lift=0.04)
    p.add(put(turned([(0.079, 0.026), (0.088, 0.032), (0.112, 0.050), (0.118, 0.060), (0.110, 0.069), (0.070, 0.076), (0, 0.078)], 18, squash=(1, 1.06))), FELT, "matte", lift=0.08)
    p.add(put(ring(0.0845, 0.0042, (0, 0, 0.029), 18, squash=(1, 1.06), tube_sides=5)), "gold", "gilt")
    rows = []
    for i in range(9):  # siperlik
        a = -1.05 + 2.10 * i / 8
        long = 0.052 * cos(a * 1.35)
        edge = lambda r, z: Vector((sin(a) * r, -cos(a) * r * 1.06, z))
        rows.append([edge(0.076, 0.012), edge(0.082 + long * 0.55, 0.004), edge(0.082 + long, -0.010), edge(0.082 + long, -0.015), edge(0.082 + long * 0.55, -0.002), edge(0.076, 0.004)])
    p.add(put(loft(rows)), FELT, "glaze", lift=0.06)
    p.add(put(turned([(0.017, 0), (0.017, 0.004), (0.010, 0.007), (0, 0.008)], 10, (0, -0.090, 0.040), (HALF - 0.35, 0, 0))), "gold", "gilt", lift=0.05)
    return finish([p], floor=False)


CATALOG = {"vehicles": {"getaway_van": getaway_van, "driver_cap": driver_cap}}
