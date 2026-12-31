"""Ganimetin yapı takımı: süslü şekiller ve kendiliğinden eskiyen boya.

`Piece`, `Part` gibi kullanılır ama rengi treasure.png'deki zengin şeritlerden alır. Her köşenin şeritteki yeri modelin
bütününe bakılarak bulunur: kuytular koyu, dışa çıkan kenarlar parlak olur; ayrı bir gölge dokusu gerekmez. Yaldız, sır,
kumaş, taş ve alev (treasure_art.FINISHES) aynı malzemenin ayrı şeritleridir: hepsi bir arada tek çizimdir.
"""
from math import atan2, cos, pi, sin

import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

import shapes
from shapes import KAYKIT, Part, _skin, ball, box, color_uv, cylinder, loft, settle, slab  # noqa: F401  (modeller buradan alır)
from treasure_art import NAMES, art_uv, ramp_uv

HALF = pi / 2
RAYS = [Vector((cos(a) * r, sin(a) * r, z)) for z, r in ((0.25, 0.97), (0.60, 0.80), (0.88, 0.47))
        for a in (2 * pi * (k + z) / 6 for k in range(6))] + [Vector((0, 0, 1))]


class Piece(Part):
    """add(): şeritten boyanan parça. draw(): treasure.png'deki resimle kaplanan parça. Rengin adı kk_ ile başlıyorsa parça
    KayKit dokusundan boyanır: şatonun teması onu taşı, ahşabı ve çimiyle aynı renge çevirir."""

    def __init__(self, name, origin=(0, 0, 0), smooth=42, parent=None):
        super().__init__(name, origin, smooth, parent)
        self.tones = []  # yüz başına (renk, kaydırma, yüz tonları ya da None, cila, damarın ekseni); resimli yüzde None

    def add(self, shape, color, kind="gilt", lift=0.0, tones=None):
        """color: renk adı ya da yüz başına bir ad (çizgili kumaş tek parça kalır). lift: parçanın tümü ne kadar açık (+) ya da koyu (-). tones: yüz başına sabit ton (taşların yüzeyleri) ya da
        (köşe, bulunan ton, köşenin yönü) -> ton: kuytusu lekelenmesin istenen geniş sac, krom, dönen tekerlek."""
        faces = shape[1]
        if tones and not callable(tones):
            self.sided |= set(range(len(self.faces), len(self.faces) + len(faces)))
        each = [color] * len(faces) if isinstance(color, str) else color
        self._put(shape, "kaykit" if each[0] in KAYKIT else "treasure")
        run = _run(shape[0])
        for k, f in enumerate(faces):
            self.uvs += [(0.0, 0.0)] * len(f)
            self.tones.append((each[k], lift, tones if callable(tones) else tones[k] if tones else None, kind, run))
        return self

    def draw(self, shape, art, place):
        """place(köşe, yüz) -> resimdeki (x, y). Cilası resmin kendisindedir (treasure_art.COATS)."""
        verts, faces = shape[:2]
        self._put(shape)
        for f in faces:
            self.uvs += [art_uv(art, *place(verts[i], f)) for i in f]
            self.tones.append(None)
        return self

    def wrap(self, shape, art, low, high, sides, turns=1, back=0):
        """Resmi Z çevresine sarar; low ve high resmin alt ve üst kenarının yüksekliğidir. Resmin ek yeri bir köşe sırasına
        gelsin diye `sides`, `turns` katı olmalıdır; back ek yerini o kadar köşe kaydırır."""
        start = -turns * (0.5 + back) / sides
        verts, faces = shape[:2]
        self._put(shape)
        for f in faces:
            around = [atan2(verts[i].y, verts[i].x) / (2 * pi) for i in f]
            first = next((a for i, a in zip(f, around) if abs(verts[i].x) + abs(verts[i].y) > 1e-6), 0.0)
            for i, a in zip(f, around):
                if abs(verts[i].x) + abs(verts[i].y) < 1e-6:
                    a = sum(b for j, b in zip(f, around) if j != i) / max(len(f) - 1, 1) if max(around) - min(around) < 0.5 else first
                a += round(first - a)
                x = (a * turns + start)
                self.uvs.append((x, (verts[i].z - low) / (high - low)))
            row = self.uvs[-len(f):]
            slip = np.floor(min(u for u, _ in row) + 1e-4)
            self.uvs[-len(f):] = [art_uv(art, u - slip, min(max(v, 0.0), 1.0)) for u, v in row]
            self.tones.append(None)
        return self

    def take(self, other, at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
        """Bitmiş bir modeli (tonları bulunmuş) olduğu gibi içine koyar: sandıktaki kadeh, kalkanın arkasındaki kılıç."""
        base, first = len(self.verts), len(self.faces)
        ways = [other.normals.get(i, Vector()) for i in range(len(other.verts))]
        verts, _, ways = placed(([v + other.origin for v in other.verts], [], ways), at, rot, scale)
        self.verts += [v - self.origin for v in verts]
        self.normals |= {base + i: ways[i] for i in other.normals}
        self.sided |= {first + k for k in other.sided}
        self.weights += [{} for _ in verts]
        self.faces += [[base + i for i in f] for f in other.faces]
        self.uvs += other.uvs
        self.tones += [None] * len(other.faces)
        self.mats += [m for m in other.mats if m not in self.mats]
        self.kinds += [self.mats.index(other.mats[k]) for k in other.kinds]
        return self

    def _put(self, shape, sheet="treasure"):
        """Şeklin üçüncü öğesi varsa köşe yönleridir: az köşeli boncuk da yuvarlak görünür."""
        verts, faces = shape[:2]
        base = len(self.verts)
        if len(shape) > 2:
            self.normals |= {base + i: n for i, n in enumerate(shape[2])}
        if sheet not in self.mats:
            self.mats.append(sheet)
        if len(faces) > 1 and sum(len(f) for f in faces) == len(verts):  # yüzleri ayrık taş (facets): yönü kendindendir
            self.sided |= set(range(len(self.faces), len(self.faces) + len(faces)))
        self.verts += [Vector(v) - self.origin for v in verts]
        self.weights += [{} for _ in verts]
        self.faces += [[base + i for i in f] for f in faces]
        self.kinds += [self.mats.index(sheet)] * len(faces)


class Fitted(Piece):
    """Part gibi yazılmış modeli (üssün mobilyası, kupalar) zengin şeritten boyar. Cam, ışıklı lamba ve oyuncunun rengi
    kendi malzemesinde kalır. flat=True: resim ve yazı; tonu her yerinde aynıdır."""
    NEAR = {"charcoal": ("black", 0.10), "bronze": ("copper", -0.08), "orange_dark": ("orange", -0.18), "skin_dark": ("skin", -0.18)}
    COATS = {"palette": ("matte", -0.08), "metal": ("gilt", -0.15)}  # küçük parça hep kenardır, solmasın diye koyulur

    def __init__(self, name, origin=(0, 0, 0), smooth=42, parent=None, turn=0.0):
        super().__init__(name, origin, smooth, parent)
        self.turn = turn

    def add(self, shape, color, kind="palette", weight=None, flat=False, shade=None):
        ramp, lift = self.NEAR.get(color, (color, 0.0))
        if kind not in self.COATS or ramp not in NAMES:
            Part.add(self, shape, color, kind, weight, flat, shade)
            self.tones += [None] * len(shape[1])
            return self
        coat, deep = self.COATS[kind]
        super().add(shape, ramp, coat, lift + deep)
        if flat:
            count = len(shape[1])
            self.tones[-count:] = [(ramp, 0.0, 0.5 + lift, *mark[3:]) for mark in self.tones[-count:]]
        return self

    def add_mesh(self, verts, faces, *how, **more):
        super().add_mesh(verts, faces, *how, **more)
        self.tones += [None] * len(faces)
        return self


def fitted(make):
    """Bitince tonları bulunan modelin işlevi; CATALOG'a bununla yazılır."""
    def made():
        parts = make()
        finish([p for p in parts if isinstance(p, Fitted)])
        return parts
    return made


def finish(parts, size=None, floor=True, reach=None):
    """Ölçüyü tam `size` yapar (en, boy, derinlik; Godot sırası) ve her köşenin tonunu bulur."""
    every = [v + p.origin for p in parts for v in p.verts]
    low = Vector([min(v[k] for v in every) for k in range(3)])
    high = Vector([max(v[k] for v in every) for k in range(3)])
    if size:
        grow = Vector((size[0] / (high.x - low.x), size[2] / (high.y - low.y), size[1] / (high.z - low.z)))
        if max(abs(g - 1) for g in grow) > 0.12:
            print(f"UYARI {parts[0].name}: ölçü {tuple(round(high[k] - low[k], 3) for k in (0, 2, 1))}, istenen {size}")
        for p in parts:
            p.verts = [Vector((v.x * grow.x, v.y * grow.y, v.z * grow.z)) for v in p.verts]
            p.origin = Vector((p.origin.x * grow.x, p.origin.y * grow.y, p.origin.z * grow.z))
        low, high = (Vector((q.x * grow.x, q.y * grow.y, q.z * grow.z)) for q in (low, high))
    reach = reach or (high - low).length * 0.16
    verts, faces = [], []
    for p in parts:
        base = len(verts)
        verts += [v + p.origin for v in p.verts]
        faces += [[base + i for i in f] for f in p.faces]
    tree = BVHTree.FromPolygons(verts, faces)
    for p in parts:
        _tone(p, tree, low, high, reach, floor)
    return parts


def _run(verts):
    """Tahtanın uzandığı eksen (0 x, 1 y, 2 z). Enine boyuna yakın olanın damarı yukarı gider."""
    long = [max(v[k] for v in verts) - min(v[k] for v in verts) for k in range(3)]
    best = max(range(3), key=lambda k: long[k])
    return 2 if long[2] > long[best] * 0.8 else best


def _tone(p, tree, low, high, reach, floor):
    points = [v + p.origin for v in p.verts]
    bm = bmesh.new()
    made = [bm.verts.new(v) for v in points]
    loose = []
    for k, f in enumerate(p.faces):
        try:
            face = bm.faces.new([made[i] for i in f])
        except ValueError:  # iki kez yazılmış yüz
            continue
        if k not in p.sided:
            loose.append(face)
    settle(bm, loose)
    bm.normal_update()
    bm.verts.index_update()
    tone, ways = [], []
    tall = max(high.z - low.z, 1e-6)
    for v in bm.verts:
        n = v.normal
        ways.append(n.copy())
        bend = [n.dot((v.co - e.other_vert(v).co).normalized()) for e in v.link_edges if (v.co - e.other_vert(v).co).length > 1e-7]
        bend = sum(bend) / len(bend) if bend else 0.0
        turn = n.to_track_quat("Z", "Y") if n.length > 0.5 else None
        shut = 0.0
        if turn:
            for ray in RAYS:
                way = turn @ ray
                start = v.co + n * reach * 0.02 + way * reach * 0.01
                hit = tree.ray_cast(start, way, reach)[3]
                if hit is None and floor and way.z < -0.05 and (start.z - low.z) / -way.z < reach:
                    hit = max((start.z - low.z) / -way.z, 0.0)
                if hit is not None:
                    shut += 1.0 - hit / reach
            shut /= len(RAYS)
        sharp = max(bend - 0.12, 0.0) * 0.75 - max(-bend, 0.0) * 0.85
        tone.append(0.54 + sharp - 0.48 * shut ** 0.85 + 0.07 * n.z + 0.10 * ((v.co.z - low.z) / tall - 0.4))
    bm.free()
    k = 0
    for f, mark in zip(p.faces, p.tones):
        if mark is not None:
            color, lift, own, finish_, *run = mark
            for j, i in enumerate(f):
                t = own(points[i], tone[i], ways[i]) + lift if callable(own) else own if own is not None else tone[i] + lift
                t = min(max(t, 0.03), 0.97)
                p.uvs[k + j] = color_uv(color, t) if color in KAYKIT else ramp_uv(color, t, finish_, *run)
        k += len(f)


# --- Şekiller ---

def turned(profile, sides=20, at=(0, 0, 0), rot=(0, 0, 0), squash=(1, 1), lobes=0, wave=None, twist=0.0):
    """Torna: (yarıçap, yükseklik[, dilim derinliği]) listesi. lobes: çevredeki dilim sayısı; derinliği olan halkalar
    kavun gibi dilimlenir. wave(açı, yarıçap, yükseklik, sıra) -> (yarıçap, yükseklik) daha özel biçimler içindir."""
    verts, rings = [], []
    for k, row in enumerate(profile):
        r, z = row[0], row[1]
        depth = row[2] if len(row) > 2 else 0.0
        if r < 1e-5:
            rings.append([len(verts)])
            verts.append(Vector((0, 0, z)))
            continue
        rings.append(list(range(len(verts), len(verts) + sides)))
        for i in range(sides):
            a = 2 * pi * (i + 0.5) / sides
            rr, zz = r, z
            if depth:
                rr = r * (1 - depth * (1 - abs(cos(lobes * (a + twist * z) / 2)) ** 0.7))
            if wave:
                rr, zz = wave(a, rr, zz, k)
            verts.append(Vector((cos(a) * rr * squash[0], sin(a) * rr * squash[1], zz)))
    faces = []
    _skin(rings, faces, sides)
    return _set(verts, at, rot), faces


def _set(verts, at, rot):
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    return [m @ Vector(v) for v in verts]


def tube(points, radii, sides=8, squash=1.0, closed=False):
    """shapes.tube, köşe yönleriyle: beş köşeli tel de yuvarlak görünür."""
    verts, faces = shapes.tube(points, radii, sides, squash, closed)
    path = [Vector(q) for q in points for _ in range(sides)]
    return verts, faces, [(v - q).normalized() for v, q in zip(verts, path)]


def ring(radius, thick, at=(0, 0, 0), sides=16, rot=(0, 0, 0), tube_sides=6, squash=(1, 1)):
    path = [(cos(2 * pi * i / sides) * radius * squash[0], sin(2 * pi * i / sides) * radius * squash[1], 0) for i in range(sides)]
    return tube(_set(path, at, rot), thick, tube_sides, closed=True)


def curve(points, steps=5, closed=False):
    """Noktalardan geçen yumuşak yol (Catmull-Rom)."""
    p = [Vector(q) for q in points]
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return out


def wire(points, radii, sides=6, steps=4, closed=False, squash=1.0):
    """Yumuşak yol boyunca incelip kalınlaşan tel. radii: tek sayı ya da nokta başına yarıçap."""
    path = curve(points, steps, closed)
    if isinstance(radii, (list, tuple)):
        n = len(path) - (0 if closed else 1)
        at = [i / n * (len(radii) - 1) for i in range(len(path))]
        radii = [radii[int(t)] + (radii[min(int(t) + 1, len(radii) - 1)] - radii[int(t)]) * (t % 1) for t in at]
    return tube(path, radii, sides, squash, closed)


def spiral(center, start, turn, r0, r1, turns=1.1, steps=9, plane="xz"):
    """Kıvrım: dışta r0, içte r1 yarıçaplı sarmalın noktaları."""
    out = []
    for i in range(steps + 1):
        t = i / steps
        a, r = start + turn * 2 * pi * turns * t, r0 + (r1 - r0) * t ** 0.8
        u, v = cos(a) * r, sin(a) * r
        out.append(Vector(center) + (Vector((u, 0, v)) if plane == "xz" else Vector((u, v, 0)) if plane == "xy" else Vector((0, u, v))))
    return out


def orb(r, at=(0, 0, 0), sides=6, rings=4):
    """Az köşeli ama yuvarlak görünen küre; r tek sayı ya da eksen başına yarıçap."""
    size = Vector(r if isinstance(r, (tuple, list)) else (r,) * 3)
    verts, faces = ball(tuple(size), at, sides, rings)
    ways = [v - Vector(at) for v in verts]
    return verts, faces, [Vector((w.x / size.x ** 2, w.y / size.y ** 2, w.z / size.z ** 2)).normalized() for w in ways]


def beads(radius, r, count, z, squash=(1, 1), sides=5, start=0.0):
    """Çember boyunca dizilmiş boncuklar, tek şekil olarak."""
    return joined([orb(r, (cos(a) * radius * squash[0], sin(a) * radius * squash[1], z), sides, 3)
                   for a in (2 * pi * (i + start) / count for i in range(count))])


def joined(shapes):
    verts, faces, ways = [], [], []
    for shape in shapes:
        base = len(verts)
        verts += list(shape[0])
        faces += [[base + i for i in q] for q in shape[1]]
        ways += shape[2] if len(shape) > 2 else [Vector()] * len(shape[0])
    return (verts, faces, ways) if any(w.length for w in ways) else (verts, faces)


def spun(shape, count, start=0.0):
    """Şekli Z çevresinde `count` kez çoğaltır."""
    return joined([placed(shape, rot=(0, 0, 2 * pi * (i + start) / count)) for i in range(count)])


def placed(shape, at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    s = Vector((scale,) * 3) if isinstance(scale, (int, float)) else Vector(scale)
    verts = _set([Vector((v[0] * s.x, v[1] * s.y, v[2] * s.z)) for v in shape[0]], at, rot)
    return (verts, shape[1]) if len(shape) < 3 else (verts, shape[1], _set(shape[2], (0, 0, 0), rot))


def leaf(long, wide, thick, bend=0.0, curl=0.0, ribs=4):
    """+Z'ye uzanan, sırtı -Y'ye bakan kanca uçlu akantus yaprağı. bend: öne kavis, curl: ucun kıvrımı."""
    verts, rings = [], []
    for k in range(ribs + 1):
        t = k / ribs
        w = wide * sin(pi * min(0.18 + t * 0.82, 1.0)) ** 0.8 if k < ribs else 0.0
        y, z = -bend * t * t - curl * max(t - 0.6, 0) ** 2 * 6, long * t - curl * max(t - 0.7, 0) * 1.5
        if w < 1e-5:
            rings.append([len(verts)])
            verts.append(Vector((0, y, z)))
            continue
        rings.append(list(range(len(verts), len(verts) + 6)))
        verts += [Vector((w * u / 2, y + thick * h, z)) for u, h in ((-1, 0.0), (-0.45, -0.45), (0, -0.85), (0.45, -0.45), (1, 0.0), (0, 0.45))]
    faces = []
    _skin(rings, faces, 6)
    return verts, faces


def facets(shape):
    """Dışbükey şeklin yüzlerini ayırır: kesme taş gibi hep keskin görünür."""
    middle = sum(shape[0], Vector()) / len(shape[0])
    verts, faces = [], []
    for f in shape[1]:
        p = [shape[0][i] for i in f]
        way = sum(((p[k] - p[0]).cross(p[k + 1] - p[0]) for k in range(1, len(p) - 1)), Vector())
        if way.dot(sum(p, Vector()) / len(p) - middle) < 0:
            f = f[::-1]
        faces.append(list(range(len(verts), len(verts) + len(f))))
        verts += [shape[0][i].copy() for i in f]
    return verts, faces


def sparkle(shape, seed=1, low=0.22, high=0.95):
    """Kesme taşın yüzlerinin tonu: yukarı bakanlar açık, komşular birbirinden ayrı."""
    out = []
    for k, f in enumerate(shape[1]):
        p = [shape[0][i] for i in f]
        n = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
        noise = (sin((k + 1) * 12.9898 * seed + 4.1) * 43758.5453) % 1
        out.append(low + (high - low) * (0.42 * noise + 0.38 * abs(n.z) + 0.20 * (0.5 - 0.5 * n.x)))
    return out


def brilliant(r, tall, at=(0, 0, 0), sides=8, squash=(1, 1), rot=(0, 0, 0), pavilion=0.70):
    """Pırlanta kesim: tablası, yıldızları, uçurtma yüzleri olan taş. at: alt ucu."""
    step = 2 * pi / sides
    top = tall * (1 - pavilion)
    waist = tall * pavilion

    def loop(radius, z, n, slip):
        return [Vector((cos(2 * pi * (i + slip) / n) * radius * squash[0], sin(2 * pi * (i + slip) / n) * radius * squash[1], z)) for i in range(n)]

    n = sides
    table, star = loop(r * 0.58, tall, n, 0), loop(r * 0.80, waist + top * 0.62, n, 0.5)
    girdle, under = loop(r, waist + top * 0.10, 2 * n, 0), loop(r, waist, 2 * n, 0)
    deep = loop(r * 0.46 / cos(step / 2), waist * 0.44, n, 0.5)
    verts = table + star + girdle + under + deep + [Vector((0, 0, 0))]
    t, s, g, u, d, tip = 0, n, 2 * n, 4 * n, 6 * n, 7 * n
    faces = [list(range(n))]
    for i in range(n):
        j, h = (i + 1) % n, (i - 1) % n
        faces += [[t + i, s + i, t + j], [t + i, s + h, g + 2 * i, s + i], [s + i, g + 2 * i, g + 2 * i + 1], [s + i, g + 2 * i + 1, g + (2 * i + 2) % (2 * n)],
                  [g + 2 * i, u + 2 * i, u + 2 * i + 1, g + 2 * i + 1], [g + 2 * i + 1, u + 2 * i + 1, u + (2 * i + 2) % (2 * n), g + (2 * i + 2) % (2 * n)],
                  [d + i, u + 2 * i + 1, u + 2 * i], [d + i, u + (2 * i + 2) % (2 * n), u + 2 * i + 1], [tip, d + i, u + 2 * i, d + h]]
    return facets((_set(verts, at, rot), faces))


def stepped(size, tall, at=(0, 0, 0), corner=0.28, pavilion=0.62):
    """Zümrüt kesim: köşeleri kırık, basamaklı taş."""
    w, d = size[0] / 2, size[1] / 2

    def loop(k, z):
        x, y, c = w * k, d * k, min(w, d) * corner * k * 2
        return [Vector((a, b, z)) for a, b in ((x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c), (-x + c, -y), (x - c, -y))]

    waist = tall * pavilion
    rows = [loop(k, z) for k, z in ((0.10, 0.0), (0.48, waist * 0.40), (0.80, waist * 0.76), (1.0, waist), (1.0, waist + tall * 0.05),
                                    (0.86, waist + (tall - waist) * 0.55), (0.66, tall))]
    verts = [v for row in rows for v in row]
    faces = []
    _skin([list(range(8 * i, 8 * i + 8)) for i in range(len(rows))], faces, 8)
    return facets((_set(verts, at, (0, 0, 0)), faces))


def cabochon(p, color, r, at, rot=(0, 0, 0), setting="gold"):
    """Yuvasına oturmuş yuvarlak taş; +Z'ye bakar, rot ile çevrilir."""
    p.add(turned([(r * 1.30, 0), (r * 1.36, r * 0.22), (r * 1.02, r * 0.42)], 9, at, rot), setting)
    dome = [(r, r * 0.30), (r * 0.72, r * 0.70), (0, r * 0.90)]
    ways = [Vector((cos(a) * u, sin(a) * u, v)).normalized() for u, v in ((0.9, 0.45), (0.55, 0.85)) for a in (2 * pi * (i + 0.5) / 9 for i in range(9))]
    p.add(placed((*turned(dome, 9), ways + [Vector((0, 0, 1))]), at, rot), color, "jewel", lift=0.06)


def band(profile, sides=24, at=(0, 0, 0), rot=(0, 0, 0)):
    """Ortası açık çember: kapalı (yarıçap, yükseklik) kesitini Z çevresinde döndürür."""
    n = len(profile)
    verts = [Vector((cos(a) * r, sin(a) * r, z)) for a in (2 * pi * (k + 0.5) / sides for k in range(sides)) for r, z in profile]
    faces = [[n * k + i, n * j + i, n * j + (i + 1) % n, n * k + (i + 1) % n] for k in range(sides) for j in ((k + 1) % sides,) for i in range(n)]
    return _set(verts, at, rot), faces


def moulding(w, h, profile, at=(0, 0, 0)):
    """Tablo çerçevesi: (dıştan içe uzaklık, öne çıkıntı) kesitini w x h dikdörtgenin çevresinde gönyeli dolaştırır."""
    verts, rings = [], []
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        rings.append(list(range(len(verts), len(verts) + len(profile))))
        verts += [Vector((at[0] + sx * (w / 2 - q), at[1] - out, at[2] + h / 2 + sz * (h / 2 - q))) for q, out in profile]
    n = len(profile)
    faces = []
    for a, b in zip(rings, rings[1:] + rings[:1]):
        faces += [[a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]] for i in range(n)]
    return verts, faces


def melted(blobs, cell, triangles, relax=6):
    """Üst üste binen parçaları tek ve yumuşak yüzeyde eritir."""
    from pelt import Pelt
    skin = Pelt("ganimet", cell, relax=relax)
    for shape in blobs:
        skin.add(shape[:2], None)
    verts, faces, _ = skin._melt(triangles)
    return [Vector(v) for v in verts], [list(f) for f in faces]


def length(points):
    return sum((b - a).length for a, b in zip(points, points[1:]))


def blade(length_, wide, thick, at=(0, 0, 0), rot=(0, 0, 0), fuller=0.6, belly=0.0):
    """Ortası oluklu, iki yanı bilenmiş namlu; +Z'ye uzanır. fuller: oluğun boyu, belly: yaprak gibi genişleme."""
    verts, rings = [], []
    for t in (0.0, 0.12, fuller * 0.6, fuller, fuller + 0.10, 0.88, 1.0):
        w = wide / 2 * (1 + belly * sin(pi * min(t * 1.15, 1.0))) * (1.0 if t < 0.86 else 0.72)
        if t == 1.0:
            rings.append([len(verts)])
            verts.append(Vector((0, 0, length_)))
            continue
        dip = 0.45 if 0.05 < t <= fuller + 0.01 else 1.0
        rings.append(list(range(len(verts), len(verts) + 8)))
        verts += [Vector((x * w, y * thick / 2, t * length_)) for x, y in
                  ((1, 0), (0.34, 1), (0, dip), (-0.34, 1), (-1, 0), (-0.34, -1), (0, -dip), (0.34, -1))]
    faces = []
    _skin(rings, faces, 8)
    return _set(verts, at, rot), faces
