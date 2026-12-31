"""İnsanların boyası: hırsız, ev sahibi ve şapkalar. Parçalar oldukları gibi kalır (hayvanların derisi gibi erimez),
hepsi tek dokuya boyanır: örgü, dikiş, desen ve yanakların pembesi üçgenlerin boyuna bağlı değildir.

`Outfit()` ile başlanır; `wear()` parçayı kendi boyasıyla, `add()` palet rengiyle ekler (Part.add ile aynı imza),
`onto()` hepsini assets/textures/pelt_<ad>.png dosyasına boyayıp bir Part'a koyar.
"""
from math import atan2, copysign, cos, hypot, pi, sin

import bmesh
from mathutils import Euler, Matrix

from pelt import Pelt, _table, _unwrap, fade, mix, rgb, wave
from shapes import CLOTH, Vector, _skin, ball, lathe, loft

TAU = 2 * pi


def _rings(shape):
    """Torna, boru ve loft halka halka yazılır: (halkalar, kenar sayısı). Başka biçimse None."""
    verts, faces = shape[:2]
    quad = next((f for f in faces if len(f) == 4), None)
    if quad is None:
        return None
    sides = quad[3] - quad[0]
    first = 1 if len(faces[0]) == 3 and faces[0][0] == 0 else 0
    last = (len(verts) - first) % sides if sides > 4 else 9
    if sides < 5 or last > 1:
        return None
    rings = ([[0]] if first else []) + [list(range(k, k + sides)) for k in range(first, len(verts) - last, sides)] + ([[len(verts) - 1]] if last else [])
    faces_, seen = [], {tuple(sorted(f)) for f in faces if len(f) <= 4}
    _skin(rings, faces_, sides)
    return (rings, sides) if {tuple(sorted(f)) for f in faces_ if len(f) <= 4} == seen else None


def _strip(shape):
    """Halkalı biçimin dokuda serilişi: (en, boy, yüz başına köşe -> (x, y)); birimi metredir. Uç kapakları tek noktaya düşer."""
    rings, sides = _rings(shape)
    verts, faces = shape[:2]
    around = [sum((verts[r[i]] - verts[r[i - 1]]).length for i in range(sides)) if len(r) > 1 else 0.0 for r in rings]
    steps = [0.0]
    for a, b in zip(rings, rings[1:]):
        pairs = [(a[i % len(a)], b[i % len(b)]) for i in range(sides)]
        steps.append(steps[-1] + max(sum((verts[i] - verts[j]).length for i, j in pairs) / sides, 1e-4))
    wide = max(around)
    row = {i: k for k, r in enumerate(rings) for i in r}
    spot = {i: j for r in rings if len(r) > 1 for j, i in enumerate(r)}
    out = []
    for f in faces:
        columns = [spot[i] for i in f if i in spot]
        if len(f) > 4:
            out.append({i: (wide * (0.5 + 0.02 * cos(TAU * spot[i] / sides)), steps[row[i]]) for i in f})
            continue
        wraps = max(columns) - min(columns) > sides / 2
        places = {i: (spot[i] + sides if wraps and spot[i] < sides / 2 else spot[i]) for i in f if i in spot}
        middle = sum(places.values()) / len(places)
        out.append({i: (places.get(i, middle) / sides * wide, steps[row[i]]) for i in f})
    return wide, steps[-1], out


def _ways(shape):
    """Köşe başına (boyuna uzaklık, kesit açısının kosinüsü, sinüsü)."""
    rings, sides = _rings(shape)
    middles = [sum((shape[0][i] for i in r), Vector()) / len(r) for r in rings]
    out, far = {}, 0.0
    for k, r in enumerate(rings):
        far += (middles[k] - middles[k - 1]).length if k else 0.0
        for j, i in enumerate(r):
            a = TAU * j / sides
            out[i] = (far, cos(a), sin(a)) if len(r) > 1 else (far, 1.0, 0.0)
    return out


def _outward(bm):
    """Yüzleri dışa çevirir. Ucu açık parçada (şapka kenarı, kol ağzı) Blender yanılabilir: uçları kapalı sayıp hacmin işaretine bakar."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    size = sum(f.verts[0].co.dot(f.verts[i].co.cross(f.verts[i + 1].co)) for f in bm.faces for i in range(1, len(f.verts) - 1))
    after = {}
    for e in bm.edges:
        if len(e.link_loops) == 1:
            q = e.link_loops[0]
            after[q.link_loop_next.vert] = q.vert  # kapağın yönü yüzünkinin tersidir
    while after:
        first, there = after.popitem()
        rim = [first]
        while there is not first and there in after:
            rim.append(there)
            there = after.pop(there)
        middle = sum((v.co for v in rim), Vector()) / len(rim)
        size += sum(middle.dot(a.co.cross(b.co)) for a, b in zip(rim, rim[1:] + rim[:1]))
    if size < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)


def _flatten(shape):
    """Halkasız biçim (kutu, şerit): akıllı açılım; ölçüsü gerçeğine getirilir."""
    verts, faces = shape[:2]
    uvs = _unwrap(list(verts), faces, [""] * len(verts))
    area = lambda pts: sum(((b - a).cross(c - a)).length for a, b, c in ((pts[0], pts[k], pts[k + 1]) for k in range(1, len(pts) - 1))) / 2
    real = sum(area([verts[i] for i in f]) for f in faces)
    flat = sum(area([Vector((*q, 0)) for q in face]) for face in uvs)
    k = (real / flat) ** 0.5
    xs, ys = [u for face in uvs for u, _ in face], [w for face in uvs for _, w in face]
    return (max(xs) - min(xs)) * k, (max(ys) - min(ys)) * k, [{i: ((u - min(xs)) * k, (w - min(ys)) * k) for i, (u, w) in zip(f, face)} for f, face in zip(faces, uvs)]


def _pack(sizes, size, gap=3):
    """Dikdörtgenleri kareye dizer: (ölçek nokta/m, köşeler). Her parça sığdığı en dar boşluğa girer, boşluk ikiye bölünür."""
    order = sorted(range(len(sizes)), key=lambda i: -max(sizes[i]) - sizes[i][1])

    def lay(scale):
        free, spots = [(0, 0, size, size)], {}
        for i in order:
            w, h = (int(q * scale) + 1 + gap for q in sizes[i])
            fits = [(min(fw - w, fh - h), k) for k, (_, _, fw, fh) in enumerate(free) if fw >= w and fh >= h]
            if not fits:
                return None
            x, y, fw, fh = free.pop(min(fits)[1])
            spots[i] = (x + gap / 2, y + gap / 2)
            if fw - w > fh - h:
                free += [(x + w, y, fw - w, fh), (x, y + h, w, fh - h)]
            else:
                free += [(x + w, y, fw - w, h), (x, y + h, fw, fh - h)]
        return spots
    low, best = 10.0, None
    for k in range(400):  # büyükten küçüğe: dizilim ölçekle düzgün değişmez
        scale = 1200.0 * 0.99 ** k
        best = lay(scale)
        if best:
            return scale, best
    raise ValueError("doku küçük")


SWAP = {"Left": "Right", "Right": "Left"}


def _other(table):
    return {next((SWAP[s] + bone[len(s):] for s in SWAP if bone.startswith(s)), bone): w for bone, w in table.items()}


class Outfit:
    def __init__(self, name, size=1024, reach=0.10, shade=0.55, grain=0.05, rough=0.95):
        self.pelt = Pelt(name, 0.01)
        self.name, self.size, self.reach, self.shade, self.grain = self.pelt.name, size, reach, shade, grain
        CLOTH.update({self.name: rough, "player_color": 0.95})
        self.pieces, self.others = [], []
        self.both = False  # açıkken eklenen parçanın sağdaki eşi de çıkar; ikisi dokuda aynı yeri kullanır

    def wear(self, shape, paint, weight, kind=None, zoom=1.0, plain=False, smooth=55, veil=1.0, casts=True, along=False):
        """paint(nokta, yön) -> renk ya da bir renk adı. kind: "player_color" oyuncunun rengiyle çarpılır. zoom: dokuda ne
        kadar büyük yer tuttuğu. plain: gölgesiz (göz). smooth: bu açıdan (derece) keskin kenarlar kırık görünür.
        veil: kuytu gölgesinin payı ya da köşe -> pay; kol inince açığa çıkan omuz kararmasın diye. casts: altındakini karartır mı.
        along: boya ayrıca (t, a) alır: halkalar boyunca uzaklık (m) ve kesitteki açı. Kıvrılan boruda çizgi ve kıl içindir."""
        if isinstance(paint, str):
            color = paint
            paint = lambda v, n: rgb(color)
        self.pieces.append((shape, paint, weight, kind or self.name, zoom, plain, smooth, veil, casts, along, self.both))
        return self

    def add(self, shape, color, kind="palette", weight=None, flat=False, shade=None):
        if kind != "palette":  # altın toka, düğme: kendi malzemesinde kalır
            self.others.append((shape, color, kind, weight, flat, shade))
            if self.both:
                swap = (lambda v, w=weight: _other(_table(w, Vector((-v.x, v.y, v.z)))))
                self.others.append((([Vector((-v.x, v.y, v.z)) for v in shape[0]], [f[::-1] for f in shape[1]]), color, kind, swap, flat, shade))
            return self
        low, high = shade or (min(v.z for v in shape[0]), max(v.z for v in shape[0]))
        span = max(high - low, 1e-6)
        base = rgb(color)
        return self.wear(shape, lambda v, n: base * (0.95 if flat else 0.83 + 0.24 * min(max((v.z - low) / span, 0), 1)), weight)

    def onto(self, part):
        verts, faces, normals, weights, kinds, paints, places, veils, sizes, twins, solid, ways = [], [], [], [], [], [], [], [], [], [], [], []
        for shape, paint, weight, kind, zoom, plain, smooth, veil, casts, along, both in self.pieces:
            points, sides = shape[:2]
            wide, tall, flat = _strip(shape) if _rings(shape) else _flatten(shape)
            turned = tall > wide  # uzun kenar yatay dursun
            sizes.append((max(wide, tall) * zoom, min(wide, tall) * zoom))
            bm = bmesh.new()
            name, order = bm.verts.layers.int.new("name"), bm.faces.layers.int.new("order")
            made = [bm.verts.new(v) for v in points]
            for i, v in enumerate(made):
                v[name] = i
            for k, f in enumerate(sides):
                bm.faces.new([made[i] for i in f])[order] = k
            _outward(bm)
            bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > smooth * pi / 180])
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
            bm.normal_update()
            bm.verts.index_update()
            base, first = len(verts), len(faces)
            here = [v.co.copy() for v in bm.verts]
            verts += here
            normals += [v.normal.copy() for v in bm.verts]
            weights += [_table(weight, v) for v in here]
            veils += [veil(v) if callable(veil) else veil for v in here]
            for f in bm.faces:
                faces.append([base + v.index for v in f.verts])
                spots = [flat[f[order]][v[name]] for v in f.verts]
                places.append((len(sizes) - 1, zoom, [q[::-1] if turned else q for q in spots]))
            solid += [casts] * len(bm.faces)
            kinds += [kind] * len(bm.faces)
            paints += [(paint, plain, True) if along else (paint, plain)] * len(bm.faces)
            spots = _ways(shape) if along else None
            ways += [spots[v[name]] for v in bm.verts] if along else [(0.0, 1.0, 0.0)] * len(here)
            if both:
                twins.append((base, len(verts), first, len(faces)))
            bm.free()
        scale, corners = _pack(sizes, self.size)
        print(f"{self.name}: {1000 / scale:.2f} mm/nokta, {sum(len(f) - 2 for f in faces)} üçgen (eşsiz)")
        uvs = [[((corners[i][0] + 0.5 + x * zoom * scale) / self.size, (corners[i][1] + 0.5 + y * zoom * scale) / self.size) for x, y in spots] for i, zoom, spots in places]
        whole, sheets = list(verts), [f for f, on in zip(faces, solid) if on]
        for a, b, c, d in twins:  # gölgeyi hesaplarken sağdaki eşler de yerindedir
            base = len(whole)
            whole += [Vector((-v.x, v.y, v.z)) for v in verts[a:b]]
            sheets += [[base + i - a for i in f[::-1]] for f, on in zip(faces[c:d], solid[c:d]) if on]
        hidden = [h * k for h, k in zip(self.pelt._hollows(whole, sheets, verts, normals, self.reach), veils)]
        self.pelt._bake(verts, faces, normals, hidden, uvs, paints, self.size, self.shade, self.grain, (420.0, 420.0, 420.0), ways)
        for a, b, c, d in twins:
            base = len(verts)
            verts += [Vector((-v.x, v.y, v.z)) for v in verts[a:b]]
            normals += [Vector((-n.x, n.y, n.z)) for n in normals[a:b]]
            weights += [_other(table) for table in weights[a:b]]
            faces += [[base + i - a for i in f[::-1]] for f in faces[c:d]]
            uvs += [face[::-1] for face in uvs[c:d]]
            kinds += kinds[c:d]
        part.add_mesh(verts, faces, [uv for face in uvs for uv in face], kinds, weights, normals, sided=True)
        for shape, color, kind, weight, flat, shade in self.others:
            part.add(shape, color, kind, weight=weight, flat=flat, shade=shade)
        return self


# --- Şekiller ---

def bare(shape):
    """Gövdenin içinde kalan uç kapakları olmadan."""
    return shape[0], [f for f in shape[1] if len(f) <= 4]


def smooth_path(knots, count):
    """Noktalardan geçen yumuşak eğri (Catmull-Rom); sayı dizileri de olur."""
    knots = [Vector(k) if isinstance(k, (tuple, list, Vector)) else k for k in knots]
    out = []
    for i in range(count):
        t = i / (count - 1) * (len(knots) - 1)
        k = min(int(t), len(knots) - 2)
        t -= k
        a, b, c, d = knots[max(k - 1, 0)], knots[k], knots[k + 1], knots[min(k + 2, len(knots) - 1)]
        out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t * t * t) * 0.5)
    return out


def spun(profile, sides=28, count=None, squash=(1, 1), wave=None):
    """Yumuşatılmış torna, kapaksız. wave(açı, yarıçap, z) -> yarıçap: kıvrımlar ve lastik örgü."""
    if count:
        flat = smooth_path([Vector((r, z, 0)) for r, z in profile], count)
        profile = [(max(q.x, 0.0), q.y) for q in flat]
    verts, faces = lathe(profile, sides, squash=squash)
    if wave:
        for i, v in enumerate(verts):
            x, y = v.x / squash[0], v.y / squash[1]
            r = hypot(x, y)
            if r > 1e-5:
                k = wave(atan2(y, x), r, v.z) / r
                verts[i] = Vector((v.x * k, v.y * k, v.z))
    return bare((verts, faces))


class Skull:
    """Köşeleri yuvarlak kafa: yönü verilen noktanın yarıçapı üstel elipstendir. bend(k): yüksekliğe (-1..1) göre (en, derinlik) katı."""

    def __init__(self, at, size, power=3.0, bend=lambda k: (1.0, 1.0)):
        self.at, self.size, self.power, self.bend = Vector(at), size, power, bend

    def level(self, a, z, grow=0.0):
        """a yönünde (0 = +X, -pi/2 = yüz), dünya yüksekliği z olan yüzey noktası."""
        rx, ry, rz = (q + grow for q in self.size)
        k = min(max((z - self.at.z) / rz, -1), 1)
        left = max(1 - abs(k) ** self.power, 0) ** (1 / self.power)
        r = left * (abs(cos(a) / rx) ** self.power + abs(sin(a) / ry) ** self.power) ** (-1 / self.power)
        wide, deep = self.bend(k)
        return Vector((self.at.x + cos(a) * r * wide, self.at.y + sin(a) * r * deep, z))

    def toward(self, a, e, grow=0.0):
        """a yönünde, e yükseliş açısındaki yüzey noktası."""
        rx, ry, rz = (q + grow for q in self.size)
        way = (cos(a) * cos(e), sin(a) * cos(e), sin(e))
        r = sum(abs(d / q) ** self.power for d, q in zip(way, (rx, ry, rz))) ** (-1 / self.power)
        wide, deep = self.bend(way[2] * r / rz)
        return self.at + Vector((way[0] * r * wide, way[1] * r * deep, way[2] * r))

    def front(self, x, z, grow=0.0):
        """Yüzün (x, z) noktasındaki derinliği (y)."""
        rx, ry, rz = (q + grow for q in self.size)
        k = min(max((z - self.at.z) / rz, -1), 1)
        wide, deep = self.bend(k)
        left = max(1 - abs(k) ** self.power - abs((x - self.at.x) / (rx * wide)) ** self.power, 0)
        return self.at.y - ry * deep * left ** (1 / self.power)

    def skin(self, sides=32, rings=18):
        rows = [[self.toward(TAU * (i + 0.5) / sides, -pi / 2 + pi * k / rings) for i in range(sides)] for k in range(1, rings)]
        return loft([[self.toward(0, -pi / 2)], *rows, [self.toward(0, pi / 2)]])

    def band(self, low, high, grow, sides=40, rows=3, inside=0.0):
        """Başı saran kumaş ya da saç: low(a) ve high(a) kenarların yüksekliği, grow kalınlığı ya da (a, t) -> kalınlık."""
        rings = []
        for k in range(-1, rows + 2):
            t = min(max(k / rows, 0), 1)
            out = (lambda a, t: inside) if k in (-1, rows + 1) else grow if callable(grow) else (lambda a, t: grow)
            rings.append([self.level(a, low(a) + (high(a) - low(a)) * t, out(a, t)) for a in (TAU * (i + 0.5) / sides for i in range(sides))])
        return bare(loft(rings))

    def cap(self, line, grow, sides=40, rows=7):
        """Saç: line(a) saç çizgisinin yüksekliği, grow(a, t) kalınlığı (t: 0 çizgide, 1 tepede)."""
        rings = []
        for k in range(-1, rows):
            t = max(k, 0) / rows
            ring = []
            for i in range(sides):
                a = TAU * (i + 0.5) / sides
                foot = self.level(a, line(a)) - self.at
                e = atan2(foot.z, hypot(foot.x, foot.y))
                ring.append(self.toward(a, e + (pi / 2 - e) * t, 0.0 if k < 0 else grow(a, t)))
            rings.append(ring)
        return bare(loft([*rings, [self.toward(0, pi / 2, grow(0, 1))]]))


def sheet(place, across, along, thick=None):
    """place(u, v) -> nokta, u ve v 0..1. thick verilirse arkası da vardır: place(u, v) + thick(u, v)."""
    rows = [[place(i / across, k / along) for i in range(across + 1)] for k in range(along + 1)]
    n = across + 1
    verts = [v for row in rows for v in row]
    faces = [[k * n + i, k * n + i + 1, (k + 1) * n + i + 1, (k + 1) * n + i] for k in range(along) for i in range(across)]
    if thick:
        base = len(verts)
        verts += [v + thick(i % n / across, i // n / along) for i, v in enumerate(verts)]
        faces += [[base + i for i in f[::-1]] for f in faces]
        edge = list(range(n)) + [k * n + across for k in range(1, along + 1)] + [along * n + i for i in range(across - 1, -1, -1)] + [k * n for k in range(along - 1, 0, -1)]
        faces += [[a, b, base + b, base + a] for a, b in zip(edge, edge[1:] + edge[:1])]
    return verts, faces


def patch(place, sides=14, rings=2, square=1.0):
    """Yüzeyin üstüne konan yama: place(x, y) -> nokta, x ve y birim dairededir; kenarı place(x, y, True) ile içeri gömülür."""
    def edge(i, r):
        a = TAU * (i + 0.5) / sides
        return copysign(abs(cos(a)) ** square, cos(a)) * r, copysign(abs(sin(a)) ** square, sin(a)) * r
    rows = [[place(0, 0)]] + [[place(*edge(i, k / rings)) for i in range(sides)] for k in range(1, rings + 1)]
    rows.append([place(*edge(i, 1.0), True) for i in range(sides)])
    return bare(loft(rows))


def ribbon(points, widths, thick, normal=(0, 1, 0)):
    """Yassı şerit (maske ucu, kurdele, bağcık): widths yarım en, normal yüzünün baktığı yön."""
    face = Vector(normal).normalized()
    pts = [Vector(p) for p in points]
    sections = []
    for i, p in enumerate(pts):
        way = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = way.cross(face).normalized()
        up = side.cross(way)
        w = widths[i]
        sections.append([p + side * x * w + up * y * thick for x, y in ((1, 0), (0.75, 1), (-0.75, 1), (-1, 0), (-0.75, -1), (0.75, -1))])
    return loft(sections)


def tuft(r, at, sides=14, rings=9, rough=0.10, seed=0.0):
    """Tüylü top: ponpon, kürk kenar, kıvırcık saç."""
    size = r if isinstance(r, tuple) else (r, r, r)
    verts, faces = ball(size, (0, 0, 0), sides, rings)
    out = []
    for v in verts:
        q = Vector((v.x / size[0], v.y / size[1], v.z / size[2]))
        k = 1 + rough * wave(q.x * 5.1 + seed, q.y * 5.3 + seed * 1.7, q.z * 5.7 - seed)
        out.append(v * k + Vector(at))
    return out, faces


def seated(shape, at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    """Başlangıç noktasında çizilen parçayı döndürüp yerine koyar."""
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Scale(scale, 4)
    return [m @ Vector(v) for v in shape[0]], shape[1]


def fluff(color, v, k=1.0):
    """Kürk ve pamuk: kısa tüylerin aydınlığı ve gölgesi."""
    n = wave(v.x * 260 * k, v.y * 260 * k, v.z * 210 * k) * 0.6 + wave(v.x * 90 * k + 3, v.y * 90 * k, v.z * 90 * k) * 0.4
    return rgb(color) * (0.93 + 0.10 * n)


# --- Boyalar ---

def dim(color, k):
    return rgb(color) * k


def knit(u, v, wide=0.0135, high=0.0115):
    """Düz örgü: V biçimli ilmekler. 1 ilmeğin sırtı, 0 arası."""
    x = u / wide % 1 - 0.5
    y = (v / high + abs(x) * 1.5) % 1
    return (1 - fade(abs(y - 0.5), 0.26, 0.50) * 0.85) * (1 - 0.8 * fade(0.5 - abs(x), 0.13, 0.0)) * (1 - 0.45 * fade(abs(x), 0.10, 0.0))


def rib(u, wide=0.017):
    """Lastik örgü: dik oluklar."""
    return 0.5 + 0.5 * cos(TAU * u / wide)


def stitches(along, across, long=0.011, wide=0.0016):
    """Kesik kesik dikiş: 1 ipin üstü."""
    return (1 - fade(abs(across), wide * 0.6, wide * 1.4)) * (1 - fade(abs(along / long % 1 - 0.5), 0.30, 0.38))


def star(x, y, r, points=5, inner=0.45):
    """(x, y) merkezli yıldızın içi 1."""
    a = (atan2(x, y) / TAU * points) % 1
    edge = r * (inner + (1 - inner) * abs(a - 0.5) * 2)
    return 1 - fade(hypot(x, y), edge * 0.92, edge * 1.05)
