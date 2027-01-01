"""Her şatonun kendi kapı çerçevesi: iki yanda süpürgeliğe basan direkler, üstte kornişin eğimine yaslanan alınlık.

Model duvarın tek yüzünedir: y = 0 duvarın yüzü, önü -Y, x = 0 geçidin ortasıdır. `doorcase_<ad>` kemerli tek kapının,
`doorcase_<ad>_wide` iki kanatlı geniş geçidindir; direkleri de alınlığı da aynıdır, yalnız araları başkadır. Arkası duvara
dayandığı için arka yüzleri yoktur. Açılan kanat 1,12 m'ye kadar gelir ve 3,12 m'yi (genişte 3,19 m'yi) süpürür: direk de
alınlık da onun dışında kalır. Nereye konacağı ve boyası oyundadır (visuals/rooms/doorcases.gd).
"""
import random
from math import atan2, cos, hypot, pi, sin, sqrt, tau

from castle_kit import gear_shape
from clockworks import circle
from gilding import HALF, Piece, Vector, box, finish, joined, orb, placed, ring, tube, turned, wire
from joinery import heart, round_rect
from music_room import smooth_outline
from railings import BAT, inset, tone
from room_doors import _ICE, _SNOW, _heart, _turning, line, moved, star

FOOT = 0.300        # m, direğin dibi: süpürgeliğin eğimi orada 0,20 m öndedir
TOP = 3.240         # m, direğin tepesi kornişin altına gömülür
POST = {False: 1.275, True: 1.875}   # m, direğin ortası; genişte duvarın kendi dikmesinin üstüne oturur
REACH = 0.120       # m, direğin yarı eni bunu geçmez
# Çift kapının direği duvardan 20 cm çıkar; duvara yapışan cücenin gözü duvara 13 cm'ye kadar gelir, direğin içine girerdi. O
# direğin dibi yassıdır, yukarı çıktıkça bir konsol gibi öne açılır.
SLAB, LEDGE = 0.640, 1.250   # m, açılmanın başı ve sonu
SLIM = 0.32                  # dibin derinliği direğinkinin bu kadarı
SLOPE = 3.200       # m, kornişin eğiminin başladığı yer
BEAM = 3.566        # m, tavan kirişlerinin altı 3,570'tedir
LEAF = {False: 3.135, True: 3.193}   # m, açılırken alınlığın altından geçen kanadın tepesi


class Open(tuple):
    """Arkası açık şekil; yüzünün yönü kendisinden gelir, Blender tahmin etmez."""


def lid(outline, deep, edge=0.010, foot=-0.012):
    """Önü pahlı, arkası açık levha: y = -foot'tan başlar, -deep'e çıkar."""
    n, line_ = len(outline), _turning(outline)
    verts = [Vector((x, y, z)) for row, y in ((line_, -foot), (line_, edge - deep), (inset(line_, edge), -deep)) for x, z in row]
    return Open((verts, [[n * r + i, n * r + (i + 1) % n, n * r + n + (i + 1) % n, n * r + n + i] for r in (0, 1) for i in range(n)] + [list(range(2 * n, 3 * n))]))


def flat(outlines, out):
    """Boyayla çizilmiş gibi duran düz resim."""
    verts, faces = [], []
    for outline in map(_turning, outlines):
        faces.append(list(range(len(verts), len(verts) + len(outline))))
        verts += [Vector((x, -out, z)) for x, z in outline]
    return Open((verts, faces))


def dome(outline, deep, rise, centre=(0, 0), loops=(1.0, 0.80, 0.45)):
    """Ortası bombeli, arkası açık kapak."""
    outline = _turning(outline)
    n, verts = len(outline), [Vector((x, 0.006, z)) for x, z in outline]
    for k in loops:
        verts += [Vector((centre[0] + (x - centre[0]) * k, -deep - rise * (1 - k ** 2.2), centre[1] + (z - centre[1]) * k)) for x, z in outline]
    verts.append(Vector((centre[0], -deep - rise, centre[1])))
    rows = len(loops) + 1
    return Open((verts, [[r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i] for r in range(rows - 1) for i in range(n)]
                 + [[(rows - 1) * n + i, (rows - 1) * n + (i + 1) % n, rows * n] for i in range(n)]))


def column(rows, centre=0.080, arc=4, wave=None):
    """Duvara gömülü yuvarlak direk: rows alttan üste (yarıçap, z). wave(sıra, açı, r, z) -> (x, derinlik, z) biçimi oynatır."""
    verts, ways, m = [], [], arc + 3
    for k, (r, z) in enumerate(rows):
        a, b = rows[max(k - 1, 0)], rows[min(k + 1, len(rows) - 1)]
        slope = -(b[0] - a[0]) / max(b[1] - a[1], 1e-4)
        for i in range(m):
            t = pi * min(max(i - 1, 0), arc) / arc
            x, y, zz = cos(t) * r, centre + sin(t) * r, z
            if wave:
                x, y, zz = wave(k, t, r, z)
            if i in (0, m - 1):
                y = -0.012
            verts.append(Vector((x, -y, zz)))
            ways.append(Vector((cos(t), -sin(t), max(min(slope, 2.0), -2.0))).normalized())
    return Open((verts, [[m * k + i + 1, m * k + i, m * k + m + i, m * k + m + i + 1] for k in range(len(rows) - 1) for i in range(m - 1)], ways))


def shelf(rows, centre=0.080, arc=4):
    """Direği saran halka ya da başlık; altı ve üstü de kapalıdır."""
    verts, faces, ways = column(rows, centre, arc)
    m = arc + 3
    return Open((verts, faces + [list(range(m)), list(range(len(verts) - m, len(verts)))[::-1]]))


def brick(w, d, low, high, edge=0.012, lean=0.0, chip=0.0):
    """Arkası açık blok: önünün dört kenarı pahlıdır. lean: dikine çevrilişi."""
    shape = lid([(-w / 2, low), (w / 2, low), (w / 2, high), (-w / 2, high)], d, edge)
    return Open(placed(shape, rot=(0, 0, lean))) if lean else shape


def _cut(verts, faces, ways, z):
    """Yüzleri z yüksekliğinden böler. Her yeni yüzün hangi yüzden çıktığını da verir."""
    verts, ways, out, source, made = list(verts), ways and list(ways), [], [], {}

    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in made:
            t = (z - verts[a][2]) / (verts[b][2] - verts[a][2])
            made[key] = len(verts)
            verts.append(verts[a] + (verts[b] - verts[a]) * t)
            if ways:
                ways.append((ways[a] + (ways[b] - ways[a]) * t).normalized())
        return made[key]

    for n, face in enumerate(faces):
        for side in (-1, 1):
            kept = []
            for a, b in zip(face, [*face[1:], face[0]]):
                ha, hb = (verts[a][2] - z) * side, (verts[b][2] - z) * side
                if ha >= -1e-6:
                    kept.append(a)
                if ha * hb < -1e-12 and min(abs(ha), abs(hb)) > 1e-6:
                    kept.append(between(a, b))
            if len(kept) > 2 and any((verts[v][2] - z) * side > 1e-6 for v in kept):
                out.append(kept)
                source.append(n)
    return verts, out, ways, source


def _slimmed(shape, color):
    """Dibi yassı, oradan öne açılan direk parçası: derinliği yüksekliğine göre kısalır, ışığı da ona göre döner."""
    verts, faces, ways = [Vector(v) for v in shape[0]], shape[1], shape[2] if len(shape) > 2 else None
    for z in (SLAB, LEDGE):
        if min(v.z for v in verts) < z - 0.005 and max(v.z for v in verts) > z + 0.005:
            verts, faces, ways, source = _cut(verts, faces, ways, z)
            if isinstance(color, list):
                color = [color[n] for n in source]
    size = lambda z: SLIM + (1 - SLIM) * min(max((z - SLAB) / (LEDGE - SLAB), 0), 1)
    if ways:
        slope = lambda z: (size(z + 0.001) - size(z - 0.001)) / 0.002
        ways = [Vector((w[0], w[1] / size(v.z), w[2] - w[1] * v.y * slope(v.z) / size(v.z))).normalized() for v, w in zip(verts, ways)]
    # Üstüne yapıştırılmış süs (`flat`) yüzeyden 1 mm öndedir; yassılınca ona yapışır, uzaktan kırpışırdı.
    way = (verts[faces[0][1]] - verts[faces[0][0]]).cross(verts[faces[0][2]] - verts[faces[0][0]]).normalized()
    lift = 0.001 if all(abs((v - verts[0]).dot(way)) < 1e-5 for v in verts) else 0.0
    out = ([Vector((v.x, v.y * size(v.z) - lift * (1 - size(v.z)), v.z)) for v in verts], faces, *([ways] if ways else []))
    return Open(out) if isinstance(shape, Open) else out, color


class Case:
    def __init__(self, p, wide):
        self.p, self.at, self.wide, self.parts = p, POST[wide], wide, []

    def post(self, shape, color, *how, only=0, **more):
        """Direğin parçası: sağdakinin ortası x = 0'dadır, soldaki onun aynasıdır. only: yalnız sağda (1) ya da solda (-1)."""
        if self.wide:
            shape, color = _slimmed(shape, color)
        for s in (1, -1):
            if only in (0, s):
                verts = [Vector((s * (self.at + v[0]), v[1], v[2])) for v in shape[0]]
                faces = [list(f) if s > 0 else list(f)[::-1] for f in shape[1]]
                ways = [[Vector((s * w[0], w[1], w[2])) for w in shape[2]]] if len(shape) > 2 else []
                self._put(Open((verts, faces, *ways)) if isinstance(shape, Open) else (verts, faces, *ways), color, *how, **more)

    def crown(self, shape, color, *how, **more):
        """Alınlığın parçası: (x, -çıkıntı, eğim boyunca yukarı). `hang` hepsini birlikte yerine koyar."""
        self.parts.append((shape, color, how, more))

    def hang(self):
        """Korniş 45 derece öne eğilir, alınlık ona yaslanıp aşağıdan gelene bakar. Tepesi tavan kirişine, dibi açılan kanada
        değmesin diye eğim boyunca kaydırılır; araya sığmıyorsa boyu biraz kısalır."""
        low, high, size = (LEAF[self.wide] - SLOPE) * sqrt(2), (BEAM - SLOPE) * sqrt(2), 1.0
        ends = lambda: [v[2] * size + v[1] for shape, *_ in self.parts for v in shape[0]]
        while max(ends()) - min(ends()) > high - low:
            size -= 0.01
        up = min(max(low - min(ends()), 0.0), high - max(ends()))
        print(self.p.name, "alınlık: boy %.2f, kayma %.3f" % (size, up))
        for shape, color, how, more in self.parts:
            put = placed(placed(shape, (0, 0, up), scale=(1, 1, size)), (0, 0, SLOPE), (pi / 4, 0, 0))
            self._put(Open(put) if isinstance(shape, Open) else put, color, *how, **more)

    def _put(self, shape, color, *how, **more):
        first = len(self.p.faces)
        self.p.add(tuple(shape), color, *how, **more)
        if isinstance(shape, Open):
            self.p.sided |= set(range(first, len(self.p.faces)))


def _grain(low=0.26, rise=0.40):
    """Direk boyunca giden ahşabın tonu: dibi kirli, kenarı açık."""
    return lambda v, t, way: low + rise * (0.55 + 0.45 * t) - 0.10 * max(0.9 - v.z, 0) / 0.6


# --- 1. Kedi şatosu: tırmalama direği, yumak, alınlıkta uyuyan tekir ---

def cat(c):
    cloth = tone(0.32, 0.34)
    c.post(brick(0.236, 0.200, FOOT, 0.640, 0.016), "red", "matte", tones=cloth)
    rope = []
    for k in range(15):
        rope += [(0.070, 0.636 + 0.094 * k), (0.087, 0.683 + 0.094 * k)]
    c.post(column(rope + [(0.070, 2.046)], 0.085), "cream", "matte", tones=lambda v, t, way: 0.20 + 0.30 * t + 0.05 * sin(v.z * 7))
    c.post(shelf([(0.074, 2.030), (0.096, 2.050), (0.096, 2.270), (0.074, 2.290)], 0.085), "red", "matte", tones=cloth)
    c.post(column([(0.066, 2.270), (0.066, 2.960)], 0.085), "wood_light", "matte", tones=_grain())
    c.post(brick(0.240, 0.235, 2.930, 2.985, 0.010), "wood_dark", "matte", tones=tone(0.30, 0.40))
    c.post(brick(0.240, 0.245, 2.985, 3.050, 0.016), "red", "matte", tones=cloth)
    # Yumak: rafın üstünde; ipi aşağı sarkar
    for only, color in ((1, "pink"), (-1, "teal")):
        ball = (0.0, -0.140, 3.130)
        c.post(orb(0.086, ball, 8, 5), color, "matte", only=only, lift=0.0)
        c.post(joined([ring(0.0865, 0.0105, ball, 10, rot, 3) for rot in ((0.5, 0.3, 0), (1.3, 0.5, 0.4))]), color, "matte", only=only, lift=0.16)
        c.post(wire([(0.050, -0.205, 3.110), (0.066, -0.262, 3.030), (0.052, -0.258, 2.840), (0.070, -0.256, 2.700)], 0.0085, 4, 3), color, "matte", only=only, lift=0.14)
    # Uyuyan tekir
    fur = lambda v, t, way: 0.42 + 0.20 * t
    face = [(0.0, 0.030), (0.34, 0.030), (0.560, 0.070), (0.640, 0.175), (0.610, 0.300), (0.640, 0.440), (0.600, 0.535), (0.500, 0.470), (0.360, 0.392), (0.180, 0.405)]
    face = face + [(-x, w) for x, w in face[:0:-1]]
    c.crown(lid(face, 0.060, 0.026), "orange", "matte", tones=fur)
    c.crown(lid([(0.395, 0.372), (0.595, 0.335), (0.606, 0.488)], 0.066, 0.006, 0.05), "pink", "matte", tones=tone(0.34, 0.20))
    c.crown(lid([(-0.395, 0.372), (-0.595, 0.335), (-0.606, 0.488)], 0.066, 0.006, 0.05), "pink", "matte", tones=tone(0.34, 0.20))
    for s in (-1, 1):
        c.crown(Open(placed(dome(circle(1.0, 10), 0.10, 0.9, loops=(1.0, 0.62)), (s * 0.072, -0.050, 0.118), scale=(0.088, 0.030, 0.064))), "cream", "matte", tones=tone(0.50, 0.20))
        lid_ = [(s * (0.285 + 0.105 * cos(t)), 0.232 - 0.052 * sin(t)) for t in (pi * k / 6 for k in range(7))]   # kapalı göz
        c.crown(flat([lid_ + [(x, w + 0.020 + 0.012 * sin(pi * k / 6)) for k, (x, w) in reversed(list(enumerate(lid_)))]], 0.0625), "black", "matte", tones=tone(0.34, 0.0))
        c.crown(flat([line((s * 0.190, 0.118 + 0.045 * k), (s * (0.800 - 0.05 * abs(k - 1)), 0.075 + 0.085 * k), 0.015, 0.005) for k in range(3)], 0.0640), "white", "matte", tones=tone(0.72, 0.0))
    c.crown(Open(placed(dome([(-0.050, 0.026), (0.050, 0.026), (0.018, -0.030), (-0.018, -0.030)], 0.010, 0.016, (0, 0.004), (1.0, 0.6)), (0, -0.074, 0.176))), "pink", "matte", lift=0.0)
    c.crown(flat([line((x, 0.398 - 0.02 * abs(x) * 4), (x * 0.86, 0.305 + abs(x) * 0.10), 0.040, 0.012) for x in (-0.110, 0.0, 0.110)], 0.0622), "orange", "matte", tones=tone(0.20, 0.0))


# --- 2. Kaz malikânesi: ambar direği, başak demeti, tahtada yürüyen kazlar ---

GOOSE = [(-0.580, 0.470), (-0.400, 0.220), (-0.120, 0.100), (0.150, 0.140), (0.310, 0.330), (0.310, 0.560), (0.270, 0.720), (0.370, 0.730), (0.450, 0.830), (0.400, 0.945), (0.260, 0.980), (0.140, 0.880), (0.120, 0.660), (0.050, 0.520), (-0.200, 0.480)]


def _walker(c, x, w, size, scarf):
    """Yürüyen kaz: gövdesi, kanadı, gagası, ayakları; büyüğünün atkısı var."""
    put = lambda outline: [(x + a * size, w + b * size) for a, b in outline]
    c.crown(lid(put(smooth_outline(GOOSE, 2)), 0.056, 0.010, -0.02), "white", "matte", tones=tone(0.42, 0.30))
    c.crown(Open(placed(dome(smooth_outline([(-0.42, 0.44), (-0.20, 0.24), (0.10, 0.26), (0.16, 0.40), (0.0, 0.47)], 2), 0.02, 0.06, (-0.10, 0.36), (1.0, 0.6)), (x, -0.054, w), scale=(size, size, size))), "cream", "matte", tones=tone(0.50, 0.20))
    c.crown(lid(put([(0.420, 0.900), (0.445, 0.790), (0.640, 0.800)]), 0.050, 0.006, -0.02), "orange", "matte", tones=tone(0.40, 0.20))
    c.crown(flat([put(circle(0.030, 7, (0.330, 0.875)))], 0.0580), "black", "matte", tones=tone(0.20, 0.0))
    c.crown(flat([put([(a, 0.0), (a + 0.170, 0.0), (a + 0.045, 0.045), (a + 0.040, 0.190), (a, 0.190)]) for a in (-0.110, 0.060)], 0.0400), "orange", "matte", tones=tone(0.40, 0.0))
    if scarf:
        c.crown(lid(put([(0.090, 0.610), (0.300, 0.590), (0.300, 0.690), (0.100, 0.710)]), 0.064, 0.006, 0.03), "red", "matte", tones=tone(0.44, 0.20))
        c.crown(lid(put([(0.120, 0.640), (0.020, 0.420), (0.110, 0.380), (0.190, 0.620)]), 0.070, 0.006, 0.03), "red", "matte", tones=tone(0.40, 0.20))


def goose(c):
    paint = tone(0.40, 0.36)
    c.post(brick(0.190, 0.140, 0.560, TOP - 0.020, 0.018), "wood", "matte", tones=_grain())
    c.post(brick(0.238, 0.200, FOOT, 0.620, 0.016), "cream", "matte", tones=paint)
    c.post(brick(0.238, 0.195, 3.030, TOP, 0.016), "cream", "matte", tones=paint)
    c.post(lid([(-0.112, 2.990), (0.112, 2.990), (0.085, 3.040), (-0.085, 3.040)], 0.165, 0.008), "cream", "matte", tones=paint)
    # Başak demeti
    straw = lambda v, t, way: 0.28 + 0.26 * t + 0.10 * sin(v.x * 150)
    c.post(Open(placed(column([(0.100, 1.180), (0.085, 1.240), (0.050, 1.560), (0.052, 1.640), (0.088, 1.900)], 0.020, 5), (0, -0.140, 0), scale=(1.0, 0.80, 1.0))), "yellow", "matte", tones=straw)
    ears = []
    for k, (x, z, lean) in enumerate(((-0.078, 1.900, -0.34), (-0.040, 1.955, -0.16), (0.0, 1.990, 0.0), (0.040, 1.950, 0.16), (0.078, 1.905, 0.34), (-0.020, 1.880, -0.06), (0.024, 1.870, 0.10))):
        front = 0.160 if k < 5 else 0.205
        ears.append(placed(turned([(0.014, -0.110), (0.028, -0.020), (0.022, 0.060), (0, 0.130)], 5), (x, -front, z), (0.10, lean, 0)))
    c.post(joined(ears), "orange", "matte", tones=lambda v, t, way: 0.46 + 0.20 * t + 0.08 * sin(v.z * 130))
    c.post(Open(placed(shelf([(0.052, 1.560), (0.062, 1.572), (0.062, 1.628), (0.052, 1.640)], 0.020, 5), (0, -0.140, 0), scale=(1.0, 0.86, 1.0))), "red", "matte", lift=0.06)
    # Kazların yürüdüğü tahta
    c.crown(lid(round_rect(1.620, 0.300, 0.050, 2) and [(x, w + 0.185) for x, w in round_rect(1.620, 0.300, 0.050, 2)], 0.030, 0.010), "green", "matte", tones=tone(0.20, 0.34))
    c.crown(lid([(-0.800, 0.040), (0.800, 0.040), (0.800, 0.078), (-0.800, 0.078)], 0.052, 0.008, -0.02), "cream", "matte", tones=paint)
    _walker(c, 0.330, 0.078, 0.440, True)
    _walker(c, -0.175, 0.078, 0.280, False)
    _walker(c, -0.535, 0.078, 0.250, False)
    tuft = [(0, 0), (-0.030, 0.085), (0.010, 0.050), (0.022, 0.120), (0.040, 0.048), (0.075, 0.080), (0.060, 0)]
    c.crown(flat([moved(tuft, x, 0.076, k) for x, k in ((-0.770, 1.0), (-0.360, 0.7), (0.060, 0.8), (0.660, 1.1))], 0.0440), "green", "matte", tones=tone(0.62, 0.0))


# --- 3. Saat kulesi: bakır boru, vana, gösterge; alınlıkta yarım dişli ---

def _toothed(teeth, r, tooth, hole, deep, at=(0, 0), turn=0.0, half=False):
    """Önden görünen dişli: dışı dişli, içi boş çember. half: yalnız üst yarısı."""
    outer = []
    for i in range(teeth):
        a = tau * i / teeth + turn
        for s, rr in ((-0.30, r), (-0.17, r + tooth), (0.17, r + tooth), (0.30, r)):
            outer.append((sin(a + s * tau / teeth) * rr, cos(a + s * tau / teeth) * rr))
    if half:
        outer = [(-r, 0.0)] + sorted((q for q in outer if q[1] > 0.012), key=lambda q: atan2(q[0], q[1])) + [(r, 0.0)]
    inner = [(x * hole / hypot(x, w), w * hole / hypot(x, w)) for x, w in outer]
    n, e = len(outer), 0.008
    slim = [(x * (1 - e / hypot(x, w)), w * (1 - e / hypot(x, w))) for x, w in outer]
    rows = [(outer, 0.012), (outer, e - deep), (slim, -deep), (inner, -deep), (inner, 0.012)]
    if r < 0.2:   # küçüğünün pahı aşağıdan seçilmez
        rows[1:3] = [(outer, -deep)]
    verts = [Vector((at[0] + x, y, at[1] + w)) for row, y in rows for x, w in row]
    m = n - 1 if half else n
    return Open((verts, [[n * q + (i + 1) % n, n * q + i, n * q + n + i, n * q + n + (i + 1) % n] for q in range(len(rows) - 1) for i in range(m)]))


def gears(c):
    iron = tone(0.26, 0.46)
    c.post(brick(0.236, 0.200, FOOT, 0.600, 0.016), "iron", "gilt", tones=iron)
    c.post(flat([circle(0.016, 6, (s * 0.088, z)) for s in (-1, 1) for z in (0.380, 0.555)], 0.2015), "gold", "gilt", tones=tone(0.60, 0.0))
    c.post(column([(0.064, 0.580), (0.064, TOP)], 0.078, 5), "copper", "gilt", tones=tone(0.28, 0.46))
    for z in (0.640, 1.620, 2.420, 3.150):   # altı, üstü borunun içindedir; kapakları yoktur
        c.post(column([(0.066, z - 0.046), (0.096, z - 0.040), (0.096, z + 0.040), (0.066, z + 0.046)], 0.078, 5), "gold_dark", "gilt", tones=tone(0.28, 0.42))
    for z in (1.240, 2.800):   # boruyu duvara tutan kelepçe
        c.post(column([(0.066, z - 0.020), (0.074, z - 0.018), (0.074, z + 0.018), (0.066, z + 0.020)], 0.078, 5), "iron", "gilt", tones=iron)
    # Sağda kırmızı vana, solda basınç göstergesi
    z = 1.240
    c.post(tube([(0, -0.140, z), (0, -0.195, z)], 0.020, 6), "iron", "gilt", only=1, lift=0.10)
    c.post(ring(0.104, 0.0165, (0, -0.192, z), 12, (HALF, 0, 0), 5), "red_dark", "glaze", only=1, lift=0.22)
    c.post(joined([placed(box((0.022, 0.016, 0.190), (0, 0, 0), 0.0), (0, -0.192, z), (0, tau * k / 6, 0)) for k in range(3)]), "red_dark", "glaze", only=1, lift=0.18)
    c.post(orb((0.030, 0.016, 0.030), (0, -0.202, z), 7, 4), "gold", "gilt", only=1, lift=0.10)
    z = 2.020
    c.post(tube([(0, -0.120, z), (0, -0.160, z)], 0.030, 6), "gold_dark", "gilt", only=-1, lift=0.04)
    c.post(Open(placed(lid(circle(0.116, 14), 0.060, 0.012), (0, -0.140, z))), "gold", "gilt", only=-1, tones=tone(0.30, 0.44))
    c.post(flat([moved(circle(0.090, 14), 0, z)], 0.2015), "cream", "glaze", only=-1, tones=tone(0.64, 0.0))
    c.post(flat([line((sin(a) * 0.058, z + cos(a) * 0.058), (sin(a) * 0.080, z + cos(a) * 0.080), 0.010) for a in (-2.0, -1.2, -0.4, 0.4, 1.2, 2.0)], 0.2030), "black", "matte", only=-1, tones=tone(0.30, 0.0))
    c.post(flat([line((-0.020, z - 0.022), (0.046, z + 0.052), 0.016, 0.005)], 0.2045), "red_dark", "matte", only=-1, tones=tone(0.60, 0.0))
    # Alınlık: yarısı kornişin altında kalmış koca dişli, iki yanında küçükler
    brass = tone(0.28, 0.44)
    c.crown(_toothed(18, 0.400, 0.056, 0.300, 0.060, (0, 0.058), half=True), "gold", "gilt", tones=brass)
    for a in (-1.05, -0.35, 0.35, 1.05):
        c.crown(lid(line((sin(a) * 0.070, 0.058 + cos(a) * 0.070), (sin(a) * 0.318, 0.058 + cos(a) * 0.318), 0.062, 0.044), 0.044, 0.008), "gold", "gilt", tones=brass)
    c.crown(lid([(cos(t) * 0.120, 0.058 + sin(t) * 0.120) for t in (pi * k / 8 for k in range(9))], 0.080, 0.012), "iron", "gilt", tones=iron)
    c.crown(lid([(-0.900, 0.030), (0.900, 0.030), (0.900, 0.074), (-0.900, 0.074)], 0.070, 0.010), "iron", "gilt", tones=iron)
    for s in (-1, 1):
        c.crown(_toothed(7, 0.140, 0.044, 0.086, 0.046, (s * 0.600, 0.262), 0.20 * s), "steel", "gilt", tones=brass)
        c.crown(lid(moved(circle(0.060, 8), s * 0.600, 0.262), 0.056, 0.010), "gold_dark", "gilt", tones=brass)
        for a in (0.5, 0.5 + tau / 3, 0.5 + 2 * tau / 3):
            c.crown(lid(line((s * 0.600 + sin(a) * 0.050, 0.262 + cos(a) * 0.050), (s * 0.600 + sin(a) * 0.096, 0.262 + cos(a) * 0.096), 0.034), 0.034, 0.005), "steel", "gilt", tones=brass)


# --- 4. Portre evi: burma direk, kanadını açmış yarasa ---

def bat(c):
    iron = tone(0.24, 0.46)
    c.post(brick(0.236, 0.200, FOOT, 0.560, 0.016), "iron", "gilt", tones=iron)
    c.post(shelf([(0.104, 0.555), (0.112, 0.580), (0.086, 0.650)], 0.085, 5), "gold_dark", "gilt", tones=tone(0.28, 0.44))
    turn = lambda k, t, r, z: (0.034 * cos(k * 1.16) + cos(t) * r, 0.088 + 0.028 * sin(k * 1.16) + sin(t) * r, z)
    c.post(column([(0.058, 0.640 + 0.0945 * k) for k in range(26)], arc=3, wave=turn), "wood_dark", "glaze", tones=lambda v, t, way: 0.30 + 0.40 * t)
    c.post(shelf([(0.084, 2.990), (0.112, 3.050), (0.104, 3.080)], 0.085, 5), "gold_dark", "gilt", tones=tone(0.28, 0.44))
    c.post(brick(0.236, 0.200, 3.075, TOP, 0.016), "iron", "gilt", tones=iron)
    c.post(lid([(0.0, 1.720), (0.060, 1.800), (0.0, 1.930), (-0.060, 1.800)], 0.170, 0.012, 0.10), "ruby", "flame", tones=tone(0.34, 0.26))   # iki burma arasında yakut
    c.post(shelf([(0.066, 1.680), (0.098, 1.690), (0.098, 1.716), (0.066, 1.726)], 0.085, 5), "gold_dark", "gilt", tones=tone(0.28, 0.44))
    c.post(shelf([(0.066, 1.922), (0.098, 1.932), (0.098, 1.958), (0.066, 1.968)], 0.085, 5), "gold_dark", "gilt", tones=tone(0.28, 0.44))
    half = [(x * 1.90, 0.290 + w * 1.16) for x, w in BAT]
    c.crown(lid(half + [(-x, w) for x, w in half[:0:-1]], 0.044, 0.012), "iron", "gilt", tones=lambda v, t, way: 0.22 + 0.30 * t)
    for s in (-1, 1):   # kanadın parmakları
        root = (0.500, 0.508)
        for k, tip in enumerate(((0.220, 0.158), (0.436, 0.172), (0.690, 0.224), (0.895, 0.312))):
            c.crown(lid(line((s * root[0], root[1]), (s * tip[0], tip[1]), 0.030, 0.012), 0.052 + 0.0014 * k, 0.005, 0.03), "iron", "gilt", lift=0.24)
    body = smooth_outline([(0.0, 0.095), (0.082, 0.150), (0.108, 0.270), (0.096, 0.390), (0.0, 0.440), (-0.096, 0.390), (-0.108, 0.270), (-0.082, 0.150)], 2)
    c.crown(dome(body, 0.050, 0.060, (0, 0.270)), "iron", "gilt", tones=lambda v, t, way: 0.16 + 0.24 * t)
    for s in (-1, 1):
        c.crown(Open(placed(dome(circle(0.032, 8), 0.004, 0.012, loops=(1.0,)), (s * 0.044, -0.098, 0.330))), "yellow", "flame", tones=tone(0.50, 0.10))
        c.crown(flat([moved([(0, -0.022), (0.009, 0), (0, 0.022), (-0.009, 0)], s * 0.040, 0.328)], 0.1185), "black", "matte", tones=tone(0.10, 0.0))
        c.crown(flat([[(s * 0.014, 0.262), (s * 0.038, 0.262), (s * 0.026, 0.216)]], 0.1120), "white", "matte", tones=tone(0.70, 0.0))


# --- 5. Opera: yaldız direk, sahne ampulleri, kadife fiston, iki maske ---

def _mask(c, x, glad):
    face = smooth_outline([(0.0, 0.150), (0.100, 0.140), (0.146, 0.080), (0.130, -0.040), (0.070, -0.140), (0.0, -0.172), (-0.070, -0.140), (-0.130, -0.040), (-0.146, 0.080), (-0.100, 0.140)], 2)
    lean = -0.16 if glad else 0.16
    put = lambda shape: Open(placed(shape, (x, 0, 0.258), (0, lean, 0)))
    c.crown(put(dome(face, 0.070, 0.040, (0, 0.0), (1.0, 0.72))), "cream" if glad else "gold", "glaze" if glad else "gilt", tones=tone(0.50, 0.24) if glad else tone(0.30, 0.44))
    way, holes = 1 if glad else -1, []
    for s in (-1, 1):
        holes.append([(s * (0.062 + 0.036 * cos(t)), 0.045 + way * 0.024 * sin(t) * (1.0 if sin(t) > 0 else -0.35)) for t in (tau * k / 8 for k in range(8))])
    grin = [(a, -0.062 - way * 0.034 * (1 - (a / 0.070) ** 2) + 0.012 * way) for a in (-0.070, -0.040, 0.0, 0.040, 0.070)]
    holes.append(grin + [(a, b + way * (0.030 if abs(a) < 0.06 else 0.010)) for a, b in grin[::-1]])
    c.crown(put(flat(holes, 0.1125)), "black", "matte", tones=tone(0.18, 0.0))


def lyre(c):
    gilt = tone(0.26, 0.48)
    c.post(brick(0.238, 0.200, FOOT, 0.600, 0.018), "gold_dark", "gilt", tones=gilt)
    c.post(brick(0.200, 0.120, 0.580, 3.060, 0.016), "gold", "gilt", tones=gilt)
    c.post(brick(0.238, 0.160, 0.600, 0.660, 0.014), "gold", "gilt", tones=gilt)
    c.post(brick(0.222, 0.155, 3.020, 3.070, 0.012), "gold", "gilt", tones=gilt)
    c.post(brick(0.240, 0.210, 3.070, TOP, 0.018), "gold_dark", "gilt", tones=gilt)
    c.post(lid(round_rect(0.126, 2.240, 0.062, 3) and [(x, z + 1.860) for x, z in round_rect(0.126, 2.240, 0.062, 3)], 0.126, 0.004, 0.11), "red", "matte", tones=tone(0.26, 0.12))
    bulbs = [Open(placed(dome(circle(0.034, 7), 0.010, 0.030, loops=(1.0, 0.70)), (0, -0.126, 0.880 + 0.280 * k))) for k in range(8)]
    c.post(Open(joined(bulbs)), "flame", "flame", tones=lambda v, t, way: 0.50 + 0.22 * max(-way.y, 0))
    # Kadife fiston: dört kıvrım, altı sırma
    for x0, x1, drop in ((-0.920, -0.480, 0.0), (-0.500, 0.0, 0.030), (0.0, 0.500, 0.030), (0.480, 0.920, 0.0)):
        cols, rows, verts = 8, 4, []
        for r in range(rows + 1):
            for k in range(cols + 1):
                u, t = k / cols, r / rows
                sag = 1 - (2 * u - 1) ** 2
                w = 0.470 - t * (0.080 + sag * (0.250 + drop))
                verts.append(Vector((x0 + (x1 - x0) * u, -0.022 - 0.050 * sag * sin(pi * min(t * 1.1, 1)) - 0.014 * sin(t * 9.4) * sag, w)))
        m = cols + 1
        faces = [[m * r + m + k, m * r + m + k + 1, m * r + k + 1, m * r + k] for r in range(rows) for k in range(cols)]
        c.crown(Open((verts, faces)), ["red"] * (cols * (rows - 1)) + ["gold"] * cols, "matte", tones=lambda v, t, way: 0.40 + 0.22 * t + 0.22 * sin(v.z * 70) ** 2)
    for x in (-0.490, 0.490):
        c.crown(Open(placed(dome(circle(0.060, 10), 0.030, 0.026, loops=(1.0, 0.6)), (x, 0, 0.440))), "gold", "gilt", lift=0.04)
    _mask(c, 0.165, False)
    _mask(c, -0.140, True)


# --- 6. Korsan: halatlı direk, asılı halat, çapraz palalı kuru kafa ---

def _hemp(v, t, way):
    return 0.28 + 0.34 * t


def helm(c):
    c.post(brick(0.236, 0.200, FOOT, 0.620, 0.016), "wood_dark", "matte", tones=_grain(0.34, 0.44))
    c.post(flat([circle(0.016, 6, (s * 0.086, z)) for s in (-1, 1) for z in (0.390, 0.560)], 0.2015), "iron", "gilt", tones=tone(0.66, 0.0))
    c.post(column([(0.084, 0.600), (0.074, TOP)], 0.085, 5), "wood", "matte", tones=_grain(0.28, 0.44))
    for z in (0.760, 2.500):
        rope = []
        for k in range(4):
            rope += [(0.091, z + 0.052 * k), (0.104, z + 0.026 + 0.052 * k)]
        c.post(column(rope + [(0.090, z + 0.208)], 0.085), "cream", "matte", tones=_hemp)
    c.post(shelf([(0.080, 2.960), (0.096, 2.966), (0.096, 3.030), (0.080, 3.036)], 0.085, 5), "iron", "gilt", tones=tone(0.26, 0.46))
    # Kancaya asılı halat kangalı
    z = 1.900
    c.post(wire([(0, -0.150, z + 0.030), (0, -0.215, z + 0.010), (0, -0.226, z - 0.050), (0, -0.190, z - 0.080)], [0.016, 0.015, 0.010], 5, 2), "iron", "gilt", lift=0.14)
    for r, dz, y in ((0.096, 0.0, 0.196), (0.080, 0.012, 0.222)):
        c.post(tube([(cos(t) * r, -y, z - 0.235 + dz + sin(t) * r * 2.0) for t in (tau * k / 12 for k in range(12))], 0.0205, 5, closed=True), "cream", "matte", tones=lambda v, t, way: 0.34 + 0.16 * sin(95 * (v.x + v.z)) + 0.12 * t)
    c.post(box((0.150, 0.070, 0.050), (0, -0.208, z - 0.330), 0.012), "cream", "matte", lift=-0.10)
    # Palalar
    for s in (-1, 1):
        put = lambda outline: [(s * (x * 0.956 - w * 0.292), 0.240 + x * 0.292 + w * 0.956) for x, w in outline]
        deep = 0.034 if s > 0 else 0.046
        c.crown(lid(put(smooth_outline([(-0.500, -0.036), (-0.100, -0.052), (0.300, -0.030), (0.700, 0.085), (0.360, 0.052), (-0.100, 0.018), (-0.500, 0.030)], 2)), deep, 0.010), "steel", "gilt", tones=tone(0.34, 0.44))
        c.crown(lid(put(round_rect(0.050, 0.200, 0.024, 2) and [(x - 0.510, w) for x, w in round_rect(0.050, 0.200, 0.024, 2)]), deep + 0.014, 0.008), "gold", "gilt", tones=tone(0.30, 0.44))
        c.crown(lid(put([(-0.700, -0.030), (-0.530, -0.026), (-0.530, 0.026), (-0.700, 0.036)]), deep + 0.006, 0.008), "wood_dark", "matte", tones=tone(0.34, 0.40))
    # Kuru kafa: bandanası, göz bandı, sırıtışı
    skull = smooth_outline([(0.0, 0.500), (0.160, 0.462), (0.215, 0.340), (0.190, 0.225), (0.118, 0.180), (0.112, 0.085), (0.0, 0.072), (-0.112, 0.085), (-0.118, 0.180), (-0.190, 0.225), (-0.215, 0.340), (-0.160, 0.462)], 2)
    c.crown(dome(skull, 0.074, 0.046, (0, 0.300), (1.0, 0.72)), "white", "matte", tones=tone(0.36, 0.34))
    c.crown(flat([moved(circle(0.052, 9, squash=1.1), -0.084, 0.302), [(0.0, 0.248), (0.026, 0.200), (-0.026, 0.200)]] + [line((x, 0.094), (x, 0.146), 0.011) for x in (-0.060, -0.020, 0.020, 0.060)], 0.1220), "black", "matte", tones=tone(0.18, 0.0))
    c.crown(lid(moved(round_rect(0.124, 0.110, 0.048, 2), 0.088, 0.300), 0.128, 0.008, 0.06), "black", "glaze", tones=tone(0.28, 0.20))
    cap = [(-0.212, 0.360), (-0.100, 0.386), (0.0, 0.392), (0.100, 0.386), (0.212, 0.360), (0.196, 0.450), (0.120, 0.512), (0.0, 0.535), (-0.120, 0.512), (-0.196, 0.450)]
    c.crown(dome(cap, 0.088, 0.046, (0, 0.440), (1.0, 0.70)), "red", "matte", tones=tone(0.38, 0.30))
    c.crown(Open(joined([lid([(0.205, 0.392), (0.300, 0.300), (0.345, 0.345)], 0.080, 0.008), lid([(0.205, 0.402), (0.350, 0.385), (0.350, 0.445)], 0.086, 0.008)])), "red", "matte", tones=tone(0.34, 0.28))
    c.crown(flat([moved(circle(0.013, 6), x, w) for x, w in ((-0.130, 0.420), (-0.050, 0.436), (0.040, 0.430), (0.122, 0.418), (-0.090, 0.470), (0.0, 0.482), (0.088, 0.468))], 0.1355), "white", "matte", tones=tone(0.66, 0.0))


# --- 7. Buz şatosu: buz blokları, kar, çapraz kayaklar, kardan çıkan penguen ---

def _heap(x0, x1, w, high, seed, n=8):
    dice = random.Random(seed)
    return [(x0, w), (x1, w)] + [(x1 - (x1 - x0) * k / n, w + high * (0.35 + 0.65 * sin(pi * (k + 0.3) / (n + 0.6))) * dice.uniform(0.85, 1.12)) for k in range(n + 1)]


def _mound(x0, x1, w, high, deep, seed, n=15):
    """Eğimin üstüne yığılmış kar: önü yuvarlak, sırtı inişli çıkışlı."""
    dice = random.Random(seed)
    verts = []
    for k in range(n + 1):
        size = (sin(pi * (k + 0.25) / (n + 0.5)) ** 0.55) * dice.uniform(0.78, 1.12)
        verts += [Vector((x0 + (x1 - x0) * k / n, -y * size * deep, w + z * size * high)) for y, z in ((-0.1, 0.0), (0.70, 0.02), (1.0, 0.34), (0.74, 0.78), (-0.1, 1.0))]
    return Open((verts, [[5 * k + i, 5 * k + 5 + i, 5 * k + 6 + i, 5 * k + 1 + i] for k in range(n) for i in range(4)]))


def frost(c):
    low = FOOT
    for k, tall in enumerate((0.440, 0.520, 0.400, 0.560, 0.430, 0.480)):
        wide = (0.236, 0.206, 0.222, 0.200, 0.216, 0.208)[k]
        c.post(brick(wide, (0.200, 0.165, 0.185, 0.160, 0.180, 0.170)[k], low, low + tall - 0.006, 0.026), "blue", "jewel", tones=lambda v, t, way, k=k: 0.44 + 0.30 * t + 0.10 * way.x + 0.05 * (-1) ** k)
        low += tall
    for z, wide, deep, seed in ((0.734, 0.236, 0.196, 1), (1.654, 0.220, 0.182, 5)):   # blokların omzuna yağan kar
        c.post(lid(_heap(-wide / 2 - 0.002, wide / 2 + 0.002, z - 0.008, 0.060, seed, 5), deep, 0.022), "white", "matte", tones=_SNOW)
    c.post(lid(_heap(-0.118, 0.118, 3.126, 0.120, 3, 5), 0.200, 0.030), "white", "matte", tones=_SNOW)
    c.post(brick(0.240, 0.205, 3.080, 3.134, 0.014), "wood_light", "matte", tones=tone(0.30, 0.46))
    drops = []
    for x, y, tall, r in ((-0.090, 0.176, 0.150, 0.019), (-0.030, 0.186, 0.235, 0.024), (0.036, 0.180, 0.130, 0.018), (0.092, 0.176, 0.200, 0.022)):
        drops.append(turned([(r, 0), (r * 0.66, -tall * 0.5), (0, -tall)], 5, (x, -y, 3.088)))
    c.post(joined(drops), "diamond", "jewel", tones=_ICE)
    # Kayaklar
    for s, color, stripe in ((-1, "red_dark", "cream"), (1, "orange", "cream")):
        lean, deep = 0.36, 0.050 if s > 0 else 0.032
        put = lambda outline: [(s * (x * cos(lean) - w * sin(lean)), 0.270 + x * sin(lean) + w * cos(lean)) for x, w in outline]
        ski = [(-0.600, -0.034), (0.560, -0.040), (0.660, -0.030), (0.730, 0.0), (0.660, 0.030), (0.560, 0.040), (-0.600, 0.034)]
        c.crown(lid(put(ski), deep, 0.008), color, "glaze", tones=tone(0.50 if s < 0 else 0.34, 0.26))
        c.crown(flat([put([(a, -0.039), (a + 0.050, -0.039), (a + 0.050, 0.039), (a, 0.039)]) for a in (0.330, 0.420, 0.510)], deep + 0.0015), stripe, "glaze", tones=tone(0.60, 0.0))
    # Penguen
    head = smooth_outline([(0.0, 0.530), (0.120, 0.498), (0.176, 0.390), (0.184, 0.230), (0.190, 0.080), (-0.190, 0.080), (-0.184, 0.230), (-0.176, 0.390), (-0.120, 0.498)], 2)
    c.crown(dome(head, 0.066, 0.060, (0, 0.320), (1.0, 0.76)), "black", "matte", tones=tone(0.36, 0.30))
    for s in (-1, 1):
        c.crown(Open(placed(dome(circle(1.0, 10, squash=1.25), 0.2, 0.8, loops=(1.0,)), (s * 0.058, -0.094, 0.375), scale=(0.068, 0.030, 0.068))), "white", "matte", tones=tone(0.56, 0.16))
        c.crown(flat([moved(circle(0.019, 7, squash=1.2), s * 0.050, 0.382)], 0.1260), "black", "matte", tones=tone(0.10, 0.0))
    c.crown(Open(placed(dome([(-0.052, 0.012), (0.0, 0.030), (0.052, 0.012), (0.0, -0.040)], 0.012, 0.040, (0, 0.0), (1.0,)), (0, -0.108, 0.322))), "orange", "matte", tones=tone(0.44, 0.20))
    c.crown(lid([(-0.200, 0.176), (0.200, 0.176), (0.192, 0.262), (-0.192, 0.262)], 0.118, 0.026), "red", "matte", tones=tone(0.40, 0.28))
    c.crown(lid([(0.086, 0.200), (0.150, 0.060), (0.220, 0.086), (0.156, 0.220)], 0.136, 0.014), "red", "matte", tones=tone(0.40, 0.28))
    c.crown(_mound(-0.930, 0.930, 0.060, 0.170, 0.135, 11), "white", "matte", tones=_SNOW)


# --- 8. Oyuncak şatosu: üst üste tahta bloklar, çatılı alınlık ---

def abacus(c):
    shine = lambda low: tone(0.30 + low, 0.38)
    low = FOOT
    faces = {"heart": _heart(0.066), "star": star(5, 0.074, 0.034), "ring": circle(0.060, 10), "tri": [(-0.066, -0.052), (0.066, -0.052), (0.0, 0.064)]}
    stack = [("cube", "blue", "star", "yellow"), ("roll", "yellow", 0.460), ("cube", "red_dark", "ring", "cream"), ("roll", "green", 0.400), ("cube", "orange", "heart", "cream"), ("roll", "amethyst", 0.440), ("cube", "teal", "tri", "yellow"), ("roll", "pink", 0.300)]
    for k, part in enumerate(stack):
        if part[0] == "cube":
            lean = 0.05 * (-1) ** (k // 2)
            c.post(brick(0.222, 0.196, low, low + 0.232, 0.016, lean), part[1], "glaze", tones=shine(0.14 if part[1] == "red_dark" else 0.02))
            c.post(Open(placed(lid(moved(faces[part[2]], 0, low + 0.116), 0.206, 0.006, 0.19), rot=(0, 0, lean))), part[3], "glaze", tones=tone(0.48, 0.20))
            low += 0.232
        else:
            tall = part[2] if k < len(stack) - 1 else TOP - low
            c.post(shelf([(0.080, low), (0.092, low + 0.012), (0.092, low + tall - 0.012), (0.080, low + tall)], 0.092, 5), part[1], "glaze", tones=shine(0.02))
            low += tall
    # Alınlık: taban tahtası, iki kemer blok, kırmızı çatı
    c.crown(lid([(-0.940, 0.050), (0.940, 0.050), (0.940, 0.130), (-0.940, 0.130)], 0.096, 0.014), "yellow", "glaze", tones=shine(0.04))
    for s, color in ((-1, "green"), (1, "blue")):
        arch = [(s * 0.700 + cos(t) * 0.210, 0.134 + sin(t) * 0.230) for t in (pi * k / 10 for k in range(11))] + [(s * 0.700 + cos(t) * 0.096, 0.134 + sin(t) * 0.106) for t in (pi - pi * k / 6 for k in range(7))]
        n, line_ = len(arch), _turning(arch)
        verts = [Vector((x, y, w)) for y in (0.012, -0.084) for x, w in line_]
        front = [[n + a for a in (i, i + 1, 17 - (i * 6 + 6) // 10, 17 - i * 6 // 10)] for i in range(10)]
        front = [[a for j, a in enumerate(f) if a not in f[:j]] for f in front]
        c.crown(Open((verts, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + front)), color, "glaze", tones=shine(0.04))
        c.crown(Open(placed(dome(circle(0.050, 9), 0.020, 0.040, loops=(1.0, 0.6)), (s * 0.700, -0.030, 0.416))), "orange", "glaze", tones=shine(0.06))
    c.crown(lid([(-0.450, 0.134), (0.450, 0.134), (0.0, 0.540)], 0.094, 0.020), "red_dark", "glaze", tones=shine(0.18))
    c.crown(lid(moved(circle(0.096, 14), 0, 0.262), 0.106, 0.010, 0.08), "cream", "glaze", tones=tone(0.50, 0.20))
    c.crown(flat([moved(circle(0.013, 7, squash=1.3), s * 0.034, 0.284) for s in (-1, 1)] + [[(cos(t) * 0.052, 0.256 + sin(t) * 0.040) for t in (pi + pi * k / 6 for k in range(7))] + [(cos(t) * 0.040, 0.256 + sin(t) * 0.022) for t in (tau - pi * k / 6 for k in range(7))]], 0.1075), "wood_dark", "matte", tones=tone(0.24, 0.0))


# --- 9. Simyacı: kitap kuleleri, ışıyan mantarlar, açık büyü kitabı ---

def flasks(c):
    dice = random.Random(29)
    low, k = FOOT, 0
    cloths = ["amethyst", "green", "red_dark", "blue_dark", "leather", "teal", "orange"]
    ledges = []
    while low < TOP - 0.05:
        tall = dice.choice((0.096, 0.118, 0.140, 0.165))
        if low + tall > TOP - 0.07:
            tall = TOP - low
        wide, deep, lean, slip = dice.uniform(0.196, 0.226), dice.uniform(0.150, 0.196), dice.uniform(-0.09, 0.09), dice.uniform(-0.006, 0.006)
        color = cloths[k % len(cloths)]
        put = lambda shape: Open(placed(shape, (slip, 0, 0), (0, 0, lean)))
        dye = tone(0.34 if color != "red_dark" else 0.44, 0.34)
        if k % 4 == 2:   # sayfaları öne bakan
            c.post(put(brick(wide, deep, low, low + 0.020, 0.006)), color, "matte", tones=dye)
            c.post(put(brick(wide - 0.018, deep - 0.014, low + 0.018, low + tall - 0.018, 0.004)), "cream", "matte", tones=lambda v, t, way: 0.40 + 0.20 * t + 0.07 * sin(v.z * 420))
            c.post(put(brick(wide, deep, low + tall - 0.020, low + tall, 0.006)), color, "matte", tones=dye)
        else:
            c.post(put(brick(wide, deep, low, low + tall, 0.014)), color, "matte", tones=dye)
            c.post(put(flat([[(a, low + 0.012), (a + 0.012, low + 0.012), (a + 0.012, low + tall - 0.012), (a, low + tall - 0.012)] for a in (-wide * 0.36, wide * 0.36 - 0.012)], deep + 0.0012)), "gold", "gilt", tones=tone(0.50, 0.0))
        ledges.append((low + tall, deep))
        low, k = low + tall, k + 1
    # Kitapların arasından çıkan mantarlar; solda da sağda da başka yerdedir
    for only, spots in ((1, ((4, 0.040, 1.0), (4, -0.046, 0.7), (11, -0.030, 0.9))), (-1, ((7, 0.030, 1.0), (7, -0.050, 0.72), (14, 0.020, 0.85)))):
        for at, x, size in spots:
            z, deep = ledges[at]
            root = (x, -deep + 0.012, z - 0.030)
            top = (x * 1.15, -deep - 0.040 * size, z + 0.062 * size)
            c.post(tube([root, (x * 1.05, -deep - 0.034 * size, z), top], [0.013 * size, 0.011 * size, 0.011 * size], 5), "cream", "matte", only=only, lift=0.10)
            c.post(turned([(0.026 * size, -0.008 * size), (0.052 * size, -0.004 * size), (0.044 * size, 0.024 * size), (0, 0.046 * size)], 8, top), "emerald", "flame", only=only, tones=lambda v, t, way: 0.34 + 0.16 * way.z)
    # Açık büyü kitabı
    c.crown(lid(round_rect(0.960, 0.440, 0.030, 2) and [(x, w + 0.290) for x, w in round_rect(0.960, 0.440, 0.030, 2)], 0.034, 0.010), "amethyst", "matte", tones=tone(0.24, 0.34))
    for s in (-1, 1):
        rows = [0.0, 0.10, 0.28, 0.52, 0.78, 1.0]
        rise = [0.050, 0.086, 0.100, 0.092, 0.076, 0.056]
        verts = [Vector((s * t * 0.445, -h, w)) for t, h in zip(rows, rise) for w in (0.095, 0.485)]
        faces = [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(5)]
        edge = [Vector((s * t * 0.445, -0.030, w)) for t in rows for w in (0.095, 0.485)]
        rim = [[12 + 2 * i, 14 + 2 * i, 2 * i + 2, 2 * i] for i in range(5)] + [[2 * i + 1, 2 * i + 3, 15 + 2 * i, 13 + 2 * i] for i in range(5)] + [[22, 23, 11, 10]]
        every = faces + rim
        c.crown(Open((verts + edge, every if s > 0 else [f[::-1] for f in every])), "cream", "matte", tones=lambda v, t, way: 0.34 + 0.36 * min(abs(v.x) / 0.14, 1))
        text = [line((s * 0.120, 0.420 - 0.048 * k), (s * (0.390 - 0.05 * (k % 3)), 0.420 - 0.048 * k), 0.012) for k in range(7) if k not in ((2, 3, 4) if s > 0 else ())]
        page = lambda x: 0.1025 - 0.050 * max(abs(x) / 0.445 - 0.30, 0)
        c.crown(Open((lambda q: ([Vector((v.x, -page(v.x), v.z)) for v in q[0]], q[1]))(flat(text, 0.0))), "wood_dark", "matte", tones=tone(0.50, 0.0))
    glow = tone(0.44, 0.0)
    c.crown(flat([moved([(0, 0.070), (0.066, -0.044), (-0.066, -0.044)], 0.256, 0.290)], 0.1010), "emerald", "flame", tones=glow)
    c.crown(flat([moved(circle(0.022, 8), 0.256, 0.280)], 0.1025), "cream", "matte", tones=tone(0.66, 0.0))
    c.crown(lid([(-0.020, 0.480), (-0.022, 0.050), (0.0, 0.090), (0.022, 0.050), (0.020, 0.480)], 0.094, 0.004, 0.04), "red", "matte", tones=tone(0.44, 0.20))
    for s in (-1, 1):   # iki yanda ışıyan kristaller
        for x, tall, r, lean in ((0.640, 0.330, 0.052, 0.10), (0.745, 0.230, 0.042, 0.42), (0.560, 0.180, 0.036, -0.34)):
            c.crown(placed(turned([(r * 0.7, 0), (r, tall * 0.30), (r * 0.84, tall * 0.74), (0, tall)], 6), (s * x, -0.030, 0.110), (0, s * lean, 0)), "emerald", "flame", tones=lambda v, t, way: 0.24 + 0.16 * (v.z - 3.2) / 0.3 + 0.08 * way.x)
        c.crown(Open(placed(dome(circle(1.0, 10, squash=0.5), 0.3, 0.7, loops=(1.0, 0.6)), (s * 0.650, 0, 0.110), scale=(0.170, 0.075, 0.130))), "stone", "matte", tones=tone(0.30, 0.40))


# --- 10. Ejderha: pullu direk, taşı kavrayan pençe, aşağı bakan ejderha başı ---

def flames(c):
    c.post(brick(0.236, 0.190, FOOT, 0.560, 0.016), "iron", "gilt", tones=tone(0.24, 0.44))
    step, rows = 0.262, 10
    for k in range(rows):   # üst sıra alttakinin üstüne biner; eteği diş diş iner
        z = 0.500 + step * k
        hang = lambda row, t, r, zz: (cos(t) * r, 0.085 + sin(t) * r, zz - (0.064 * abs(sin(t * 2.5)) if row < 2 else 0.0))
        c.post(column([(0.082, z + 0.050), (0.108, z + 0.046), (0.084, z + step + 0.048)], arc=5, wave=hang), ["gold_dark"] * 7 + ["iron" if k % 2 else "black"] * 7, "gilt", tones=lambda v, t, way: 0.26 + 0.42 * t)
    c.post(shelf([(0.088, 3.090), (0.112, 3.100), (0.112, 3.170), (0.088, 3.180)], 0.085, 5), "gold", "gilt", tones=tone(0.28, 0.44))
    for s in (-1, 0, 1):   # pençe
        root, knee, tip = (s * 0.060, -0.150, 0.640), (s * 0.086, -0.216, 0.520), (s * 0.094, -0.208, 0.330)
        c.post(wire([root, knee, tip], [0.032, 0.026, 0.004], 5, 2), "gold", "gilt", lift=0.04)
    # Baş
    skin, dark = (lambda v, t, way: 0.20 + 0.40 * t), tone(0.24, 0.40)
    head = [(0.0, 0.060), (0.110, 0.070), (0.150, 0.170), (0.240, 0.250), (0.300, 0.330), (0.215, 0.360), (0.180, 0.440), (0.0, 0.470)]
    head = head + [(-x, w) for x, w in head[-2:0:-1]]
    c.crown(dome(head, 0.050, 0.070, (0, 0.270), (1.0, 0.74, 0.40)), "iron", "gilt", tones=skin)
    snout = smooth_outline([(0.0, 0.075), (0.104, 0.085), (0.122, 0.160), (0.086, 0.270), (0.0, 0.320), (-0.086, 0.270), (-0.122, 0.160), (-0.104, 0.085)], 2)
    c.crown(Open(placed(dome(snout, 0.020, 0.070, (0, 0.150), (1.0, 0.72)), (0, -0.090, 0))), "iron", "gilt", tones=lambda v, t, way: 0.28 + 0.36 * t)
    for w, y, r in ((0.455, 0.085, 0.036), (0.395, 0.118, 0.030), (0.340, 0.142, 0.024)):   # alnından inen sırt dikenleri
        c.crown(wire([(0, -y + 0.030, w), (0, -y - 0.022, w + 0.020), (0, -y - 0.030, w + 0.074)], [r, r * 0.7, 0.002], 5, 2), "gold", "gilt", lift=0.04)
    for s in (-1, 1):
        c.crown(Open(placed(dome(circle(0.026, 7), 0.006, 0.014, loops=(1.0,)), (s * 0.052, -0.164, 0.128))), "black", "matte", tones=tone(0.16, 0.0))
        c.crown(lid([(s * 0.060, 0.318), (s * 0.168, 0.352), (s * 0.150, 0.300), (s * 0.092, 0.288)], 0.132, 0.004, 0.08), "flame", "flame", tones=tone(0.44, 0.10))
        c.crown(flat([[(s * 0.112, 0.298), (s * 0.122, 0.320), (s * 0.112, 0.338), (s * 0.104, 0.318)]], 0.1335), "black", "matte", tones=tone(0.08, 0.0))
        c.crown(lid([(s * 0.036, 0.326), (s * 0.208, 0.396), (s * 0.190, 0.430), (s * 0.040, 0.376)], 0.146, 0.012, 0.06), "black", "gilt", tones=tone(0.36, 0.40))
        horn = lambda v, t, way: 0.30 + 0.34 * t + 0.12 * sin(abs(v.x) * 62)
        c.crown(wire([(s * 0.095, -0.060, 0.395), (s * 0.170, -0.100, 0.450), (s * 0.300, -0.100, 0.470), (s * 0.440, -0.085, 0.560)], [0.046, 0.045, 0.034, 0.003], 6, 2), "gold", "gilt", tones=horn)
        fin = [(0.150, 0.180), (0.300, 0.190), (0.400, 0.130), (0.390, 0.222), (0.520, 0.236), (0.420, 0.306), (0.500, 0.392), (0.340, 0.352), (0.180, 0.372)]   # perdeli kulak
        c.crown(lid([(s * x, w) for x, w in fin], 0.040, 0.008), "orange", "matte", tones=lambda v, t, way: 0.18 + 0.30 * t)
        for tip in ((0.395, 0.136), (0.512, 0.238), (0.492, 0.386)):
            c.crown(lid(line((s * 0.160, 0.275), (s * tip[0], tip[1]), 0.034, 0.010), 0.052, 0.005, 0.03), "iron", "gilt", lift=0.10)
        c.crown(flat([[(s * a, 0.088), (s * (a + 0.026), 0.088), (s * (a + 0.013), 0.036)] for a in (0.030, 0.066)], 0.1350), "white", "matte", tones=tone(0.66, 0.0))
        x = s * 0.810   # kornişi kavrayan pati
        c.crown(Open(placed(dome(circle(1.0, 9, squash=0.72), 0.25, 0.75, loops=(1.0, 0.6)), (x, 0, 0.400), scale=(0.120, 0.090, 0.120))), "iron", "gilt", tones=skin)
        for k in (-1, 0, 1):
            finger = [(x + 0.066 * k, -0.050, 0.360), (x + 0.084 * k, -0.076, 0.280), (x + 0.086 * k, -0.052, 0.200)]
            c.crown(wire(finger, [0.032, 0.030, 0.024], 5, 1), "iron", "gilt", lift=0.06)
            c.crown(wire([finger[-1], (x + 0.086 * k, -0.048, 0.140), (x + 0.082 * k, -0.012, 0.100)], [0.025, 0.018, 0.002], 5, 1), "gold", "gilt", lift=0.06)


CASES = {f.__name__: f for f in (cat, goose, gears, bat, lyre, helm, frost, abacus, flasks, flames)}


def doorcase(name, wide):
    p = Piece(f"doorcase_{name}" + ("_wide" if wide else ""), smooth=34)
    case = Case(p, wide)
    CASES[name](case)
    case.hang()
    return finish([p], floor=False, reach=0.16)


def treasury_crown():
    """Hazine odasının kapısındaki taç: kornişe yaslanır. Kürkü beyaz, bandı taşlı, kadifesi şatonun renginde."""
    p = Piece("treasury_crown", smooth=34)
    c, arc = Case(p, False), 8
    at = lambda t, r, z: Vector((cos(t) * r, -(0.014 + sin(t) * r * 0.46), z))
    wave = lambda row, t, r, z: (cos(t) * r, 0.014 + sin(t) * r * 0.46, z)
    c._put(column([(0.256, -0.034), (0.290, -0.020), (0.294, 0.022), (0.262, 0.040)], arc=arc, wave=wave), "white", "matte", tones=tone(0.40, 0.34))
    c._put(Open(([at(pi * (k + 0.5) / arc + d, 0.2965, z) for k in range(arc) for d, z in ((-0.030, 0.018), (0.0, -0.014), (0.030, 0.018))], [[3 * k + 2, 3 * k + 1, 3 * k] for k in range(arc)])), "black", "matte", tones=tone(0.20, 0.0))   # kakım kuyrukları
    c._put(column([(0.262, 0.034), (0.276, 0.044), (0.276, 0.138), (0.262, 0.150)], arc=arc, wave=wave), "gold", "gilt", tones=tone(0.30, 0.40))
    # Beş ucu dışa açılan altın duvar
    low = [at(pi * k / arc, 0.264, 0.146) for k in range(arc + 1)]
    high = [at(pi * k / arc, *((0.330, 0.420 if k == arc // 2 else 0.370) if k % 2 == 0 else (0.284, 0.222))) for k in range(arc + 1)]
    n = arc + 1
    c._put(Open((low + high, [[k + 1, k, n + k, n + k + 1] for k in range(arc)])), "gold", "gilt", tones=tone(0.34, 0.40))
    c._put(dome(smooth_outline([(-0.246, 0.140), (0.246, 0.140), (0.215, 0.270), (0.110, 0.345), (0.0, 0.362), (-0.110, 0.345), (-0.215, 0.270)], 2), 0.030, 0.082, (0, 0.215), (1.0, 0.66)), "red", "matte", tones=tone(0.24, 0.40))
    for k in range(0, arc + 1, 2):
        c._put(orb(0.036 if k == arc // 2 else 0.029, tuple(high[k] + Vector((0, 0, 0.014))), 7, 4), "white", "glaze", lift=0.10)
    for t, r, color in ((0.14, 0.022, "blue"), (0.32, 0.026, "green"), (0.5, 0.034, "ruby"), (0.68, 0.026, "green"), (0.86, 0.022, "blue")):
        c._put(orb((r, 0.022, r), tuple(at(pi * t, 0.278, 0.091)), 6, 4), color, "jewel", lift=0.12)
    return finish([p], floor=False, reach=0.16)


CATALOG = {"decor": {"treasury_crown": treasury_crown}}
for _name in CASES:
    CATALOG["decor"] |= {f"doorcase_{_name}": lambda n=_name: doorcase(n, False), f"doorcase_{_name}_wide": lambda n=_name: doorcase(n, True)}
