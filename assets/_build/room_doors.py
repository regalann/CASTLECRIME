"""Her şatonun kendi oda kapısı.

Kanadın menteşesi x = 0'dadır, kanat +X'e uzanır; iki yüzü de aynıdır. `door_<ad>` duvarın kemerine oturan tek kanattır,
`door_<ad>_wide` iki kanatlı geniş geçidin düz tepeli, daha dar kanadıdır (öbür yana aynı model 180 derece döner). Süslerin
çoğu kanadı boydan boya geçen levhadır (`Leaf.bar`): iki yüzünde birden görünür, üçgeni bir kez ödenir. Hiçbir süs
ortadan 11,8 cm'den öteye çıkmaz: açık kanat duvara yaslanır. Duvarın boyu ve rengi oyundadır (visuals/pieces/door_leaf.gd).
"""
import random
from math import cos, hypot, pi, sin, tau

from clockworks import circle, plate
from entrance import ARCH, SKIN, _arch, _knocker
from gilding import HALF, Piece, Vector, box, finish, joined, orb, placed, ring, tube, turned, wire
from joinery import heart, round_rect
from music_room import domed, smooth_outline
from railings import inset, medal, tone

FRONT = 0.001 - SKIN      # süsün arkası tahtanın bir milim içinde
HIGH = 3.190              # m, çift kanadın tepesi
HAND = 1.300              # m, tokmağın yeri


def both(shape):
    """Şeklin kendisi ve kapının öbür yüzündeki aynası."""
    verts, faces = shape[0], shape[1]
    n = len(verts)
    out = ([Vector(v) for v in verts] + [Vector((v[0], -v[1], v[2])) for v in verts], [list(f) for f in faces] + [[n + i for i in f][::-1] for f in faces])
    return out if len(shape) < 3 else (*out, [Vector(w) for w in shape[2]] + [Vector((w[0], -w[1], w[2])) for w in shape[2]])


def moved(outline, x, z, size=1.0):
    return [(x + a * size, z + b * size) for a, b in outline]


class Leaf:
    def __init__(self, p, wide):
        self.p, self.wide = p, wide
        self.half = 0.875 if wide else 1.0

    def add(self, shape, color, *how, **more):
        """İki yüze birden."""
        self.p.add(both(shape), color if isinstance(color, str) else list(color) * 2, *how, **more)

    def bar(self, outline, deep, color, *how, edge=0.006, **more):
        """Kanadı boydan boya geçen levha; iki yüzden de `deep` kadar taşar."""
        self.p.add(medal(outline, SKIN + deep, edge), color, *how, **more)

    def relief(self, outline, deep, color, *how, edge=0.006, low=0.0, **more):
        """Yan duvarı olmayan alçak kabartma: dibi `low`, üstü `deep` kadar çıkar. Küçük süslerde `bar`dan hafiftir."""
        n, outline = len(outline), _turning(outline)
        verts = [Vector((x, y, z)) for line_, y in ((outline, FRONT - low), (inset(outline, edge), FRONT - deep)) for x, z in line_]
        self._open((verts, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n, 2 * n))]), color, *how, **more)

    def flat(self, outlines, out, color, kind="matte", tone_=0.5):
        """Boyayla çizilmiş gibi duran düz resim; her çizgi yüz başına tek yüzeydir."""
        verts, faces = [], []
        for outline in map(_turning, outlines):
            faces.append(list(range(len(verts), len(verts) + len(outline))))
            verts += [Vector((x, -SKIN - out, z)) for x, z in outline]
        self._open((verts, faces), color, kind, tones=tone(tone_, 0.0))

    def _open(self, shape, color, *how, **more):
        """Arkası açık şekil; yüzünün yönü kendisinden gelir, Blender tahmin etmez."""
        first = len(self.p.faces)
        self.add(shape, color, *how, **more)
        self.p.sided |= set(range(first, len(self.p.faces)))

    def panel(self, x0, x1, low=0.0, lift=0.0, high=None):
        """Kanadın x0 ile x1 arasındaki dilimi; high verilmezse tepesi kanadın tepesini izler."""
        if high is not None:
            return [(x0, low), (x1, low), (x1, high), (x0, high)]
        if self.wide:
            return [(x0, low), (x1, low), (x1, HIGH + lift), (x0, HIGH + lift)]
        # Kenara çok yakın köşe atlanır: pah orada kendi üstüne katlanır, tahtada delik açılırdı.
        tops = sorted({x0, x1} | {s * a for a, _ in ARCH for s in (-1, 1) if x0 + 0.035 < s * a < x1 - 0.035}, reverse=True)
        return [(x0, low), (x1, low)] + [(x, _arch(x) + lift) for x in tops]

    def plate(self):
        """Çerçeveli kanadın ortasındaki levha; kenarı çerçeveninkiyle aynı düzlemde değildir (`panel` bununla çağrılır)."""
        return 0.006 - self.half, self.half - 0.006, 0.006, -0.006

    def planks(self, edges, color, low=0.0, high=None, kind="matte", base=0.24, rise=0.42, light=(0.02, -0.06, 0.06, -0.03, 0.04), dark=None, gap=0.006, lift=0.0):
        """Dik tahtalar; aralarından öbür oda görünmesin diye içlerinde ince bir levha durur."""
        h = self.half
        self.p.add(medal(self.panel(-h + 0.015, h - 0.015, low + 0.008, -0.008, high and high - 0.008), 0.022, 0.004), dark or color, "matte", tones=tone(0.06, 0.0))
        for k, (a, b) in enumerate(zip(edges, edges[1:])):
            a, b = a * h + (gap if k else 0), b * h - (gap if k < len(edges) - 2 else 0)
            self.p.add(medal(self.panel(a, b, low, lift, high), SKIN - 0.004 * (k % 2), 0.014), color, kind, tones=_wooden(base + light[k % len(light)], rise))

    def boards(self, rows, color, kind="matte", base=0.24, rise=0.42, light=(0.02, -0.06, 0.05, -0.03, 0.04, -0.01), gap=0.006):
        """Enine tahtalar."""
        h = self.half
        self.p.add(medal(self.panel(-h + 0.015, h - 0.015, 0.008, -0.008), 0.022, 0.004), color, "matte", tones=tone(0.06, 0.0))
        for k, (a, b) in enumerate(zip(rows, rows[1:])):
            last = k == len(rows) - 2
            self.p.add(medal(self.panel(-h, h, a + (gap if k else 0), 0.0, None if last else b - gap), SKIN - 0.004 * (k % 2), 0.014), color, kind, tones=_wooden(base + light[k % len(light)], rise))

    def hoop(self, outline, wide, deep, color, *how, edge=0.006, **more):
        """Levhanın çevresini dolaşan çerçeve; iki yüzden taşar."""
        n, half = len(outline), SKIN + deep
        rows = [(outline, edge - half), (inset(outline, edge), -half), (inset(outline, wide - edge), -half), (inset(outline, wide), edge - half),
                (inset(outline, wide), half - edge), (inset(outline, wide - edge), half), (inset(outline, edge), half), (outline, half - edge)]
        verts = [Vector((x, y, z)) for line, y in rows for x, z in line]
        self.p.add((verts, [[n * r + i, n * r + (i + 1) % n, n * ((r + 1) % 8) + (i + 1) % n, n * ((r + 1) % 8) + i] for r in range(8) for i in range(n)]), color, *how, **more)

    def studs(self, points, r=0.019, out=0.0, color="iron", kind="gilt", lift=0.26):
        verts, faces = [], []
        for x, z in points:
            n = len(verts)
            verts += [Vector((x + cos(tau * k / 6) * r, FRONT - out, z + sin(tau * k / 6) * r)) for k in range(6)] + [Vector((x, FRONT - out - r * 0.85, z))]
            faces += [[n + k, n + (k + 1) % 6, n + 6] for k in range(6)]
        self._open((verts, faces), color, kind, lift=lift)

    def hinge(self, z, color="iron"):
        self.add(turned([(0, -0.125), (0.030, -0.100), (0.030, 0.100), (0, 0.125)], 6, (0.042 - self.half, FRONT - 0.005, z)), color, "gilt", lift=0.16)

    def pull(self, x, z, r=0.072, color="iron", plate_color="gold_dark"):
        """Halkalı tokmak."""
        self.bar(moved(round_rect(0.090, 0.200, 0.036, 2), x, z), 0.014, plate_color, "gilt", lift=0.02)
        self.add(orb((0.026, 0.024, 0.026), (x, FRONT - 0.022, z + 0.030), 7, 4), plate_color, "gilt", lift=0.14)
        self.add(ring(r, 0.0125, (x, FRONT - 0.034, z + 0.030 - r), 12, (HALF - 0.10, 0, 0), 5), color, "gilt", lift=0.22)


def _turning(outline):
    """Çizgiyi önden bakınca saat yönünün tersine çevirir."""
    turn = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(outline, outline[1:] + outline[:1]))
    return list(outline) if turn > 0 else list(outline)[::-1]


def _heart(r):
    """Ucundaki sık köşeleri atılmış kalp; geniş pah orada katlanmaz."""
    return [q for k, q in enumerate(heart(r, n=16)) if k not in (7, 9)]


def _wooden(low, rise):
    """Geniş tahta: köşesi komşusunun gölgesinde kalsa da boydan boya kararmaz, yalnız dibi kirlidir."""
    return lambda v, t, way: low + rise * (0.62 + 0.38 * t) - 0.10 * max(0.35 - v.z, 0) / 0.35


def line(a, b, wide, wide_b=None):
    """İki nokta arasında düz çıta."""
    k = hypot(b[0] - a[0], b[1] - a[1])
    nx, nz = (a[1] - b[1]) / k / 2, (b[0] - a[0]) / k / 2
    w = wide if wide_b is None else wide_b
    return [(a[0] - nx * wide, a[1] - nz * wide), (b[0] - nx * w, b[1] - nz * w), (b[0] + nx * w, b[1] + nz * w), (a[0] + nx * wide, a[1] + nz * wide)]


def star(points, r, inner):
    return [(sin(pi * i / points) * (r if i % 2 == 0 else inner), cos(pi * i / points) * (r if i % 2 == 0 else inner)) for i in range(points * 2)]


# --- 1. Kedi şatosu: balık kılçığı menteşe, pati, kedi kapısı, tırmık izi ---

PAD = smooth_outline([(0, 0.62), (0.62, 0.20), (1.0, -0.42), (0.72, -0.86), (0.26, -0.70), (-0.26, -0.70), (-0.72, -0.86), (-1.0, -0.42), (-0.62, 0.20)], 2)


def paw(x, z, r):
    """Pati: ayası ve dört parmağı, ayrı çizgiler olarak."""
    toes = [(-0.98, 0.52, 0.34, 0.42), (-0.37, 0.98, 0.37, 0.48), (0.37, 0.98, 0.37, 0.48), (0.98, 0.52, 0.34, 0.42)]
    return [moved(PAD, x, z - 0.26 * r, r * 0.62)] + [[(x + (a + b * cos(t)) * r * 0.74, z + (c + d * sin(t)) * r * 0.74) for t in (tau * k / 10 for k in range(10))] for a, c, b, d in toes]


def cat(d):
    h = d.half
    d.planks([-1.0, -0.615, -0.205, 0.190, 0.605, 1.0], "wood")
    for z in (2.300, 0.900):
        d.hinge(z)
        spine = [(-h + 0.02, -0.034), (0.06, -0.018), (0.06, 0.018), (-h + 0.02, 0.034)]
        d.bar(moved(spine, 0, z), 0.016, "iron", "gilt", lift=0.08)
        d.bar(moved([(-h + 0.020, -0.110), (-h + 0.190, -0.020), (-h + 0.190, 0.020), (-h + 0.020, 0.110), (-h + 0.075, 0.0)], 0, z), 0.019, "iron", "gilt", lift=0.10)
        for k in range(4):
            x, tall = -h + 0.300 + 0.165 * k * h, 0.150 - 0.016 * k
            d.bar(moved([(-0.013, -tall), (0.013, -tall), (0.034, 0.0), (0.013, tall), (-0.013, tall), (0.008, 0.0)], x, z), 0.019, "iron", "gilt", lift=0.12)
        head = smooth_outline([(0.02, 0.0), (0.075, 0.088), (0.180, 0.092), (0.300, 0.020), (0.245, -0.012), (0.285, -0.046), (0.180, -0.088), (0.075, -0.082)], 2)
        d.bar(moved(head, 0, z), 0.021, "iron", "gilt", lift=0.10)
        d.add(orb((0.020, 0.010, 0.020), (0.150, FRONT - 0.020, z + 0.026), 7, 4), "black", "glaze", lift=0.0)
    # Kedi kapısı: çerçevesi, kanadı, üstündeki pati
    x = -0.02
    d.bar(moved(round_rect(0.600, 0.620, 0.150, 3), x, 0.365), 0.020, "wood_dark", "matte", edge=0.010, tones=tone(0.28, 0.50))
    d.bar(moved(round_rect(0.470, 0.500, 0.100, 3), x, 0.350), 0.030, "wood_light", "matte", edge=0.010, tones=tone(0.34, 0.42))
    d.add(tube([(x - 0.190, FRONT - 0.032, 0.590), (x + 0.190, FRONT - 0.032, 0.590)], 0.0160, 6), "gold_dark", "gilt", lift=0.08)
    d.flat(paw(x, 0.340, 0.140), 0.0325, "pink", tone_=0.46)
    # Tepedeki madalyon
    d.bar(moved(circle(0.205, 16), 0, 2.760), 0.014, "gold_dark", "gilt", lift=-0.04)
    d.bar(moved(circle(0.176, 16), 0, 2.760), 0.019, "gold", "gilt", tones=tone(0.30, 0.30))
    for outline in paw(0, 2.752, 0.118):
        d.relief(outline, 0.027, "gold_dark", "gilt", edge=0.005, low=0.016, tones=tone(0.20, 0.16))
    scratches = []
    for k in range(3):  # tırmık izi
        for at, lean in (((0.42 * h, 0.965 - 0.02 * k), 0.10), ((-0.50 * h, 1.560 + 0.02 * k), -0.12)):
            a, b = (at[0] + 0.070 * k + lean, at[1] + 0.150), (at[0] + 0.070 * k - lean, at[1] - 0.150)
            mid = ((a[0] + b[0]) / 2 + 0.014, (a[1] + b[1]) / 2)
            scratches.append([a, (mid[0] - 0.015, mid[1]), b, (mid[0] + 0.005, mid[1])])
    d.flat(scratches, 0.0016, "wood_light", tone_=0.74)
    _knocker(d.p, 0.690 * h, HAND)


# --- 2. Kaz çiftliği: ikiye bölünmüş ahır kapısı ---

def goose(d):
    h, cut, edges = d.half, 1.420, [-1.0, -0.60, -0.20, 0.20, 0.60, 1.0]
    d.planks(edges, "wood", 0.0, cut - 0.014)
    d.planks(edges, "wood", cut + 0.014, light=(-0.04, 0.05, -0.02, 0.06, 0.0))
    d.p.add(medal(d.panel(0.016 - h, h - 0.016, cut - 0.034, 0.0, cut + 0.034), 0.016, 0.003), "wood", "matte", tones=tone(0.04, 0.0))   # iki yarının arasından öbür oda görünmesin
    paint = dict(kind="matte", tones=lambda v, t, way: 0.36 + 0.40 * max(t, 0.35))
    w, x = 0.118, h - 0.020
    d.hoop(d.panel(-x, x, 0.045, 0.0, cut - 0.034), w, 0.020, "cream", **paint)
    inner = x - w
    for s, deep in ((1, 0.014), (-1, 0.018)):
        d.bar(line((-s * inner, 0.045 + w), (s * inner, cut - 0.034 - w), 0.100), deep, "cream", **paint)
    d.hoop(d.panel(-x, x, cut + 0.034, -0.030), w, 0.020, "cream", **paint)
    # Kalpli pencere; karanlığın içinden bakan kaz
    d.bar(moved(_heart(0.255), 0, 2.300), 0.018, "cream", **paint)
    d.bar(moved(_heart(0.200), 0, 2.300), 0.020, "black", "matte", edge=0.003, tones=tone(0.16, 0.0))
    for s in (-1, 1):
        d.add(orb((0.030, 0.008, 0.034), (s * 0.058, FRONT - 0.020, 2.345), 8, 4), "white", "matte", lift=0.10)
        d.add(orb((0.013, 0.008, 0.016), (s * 0.052, FRONT - 0.026, 2.342), 6, 4), "black", "glaze", lift=-0.05)
    d.add(placed(domed(smooth_outline([(-0.052, 0.010), (0.0, 0.030), (0.052, 0.010), (0.030, -0.030), (0.0, -0.040), (-0.030, -0.030)], 2), 0.010, 0.016, (0, 0), (1.0, 0.7)), (0, FRONT - 0.014, 2.252)), "orange", "matte", lift=0.04)
    # Dört menteşe
    for z in (0.330, 1.120, 1.720, 2.560):
        d.hinge(z)
        d.bar(moved([(-h + 0.02, -0.040), (-0.42 * h, -0.028), (-0.36 * h, -0.058), (-0.22 * h, 0.0), (-0.36 * h, 0.058), (-0.42 * h, 0.028), (-h + 0.02, 0.040)], 0, z), 0.030, "iron", "gilt", lift=0.10)
        d.studs([(-0.80 * h, z), (-0.56 * h, z)], 0.017, 0.030)
    # Nal tokmak
    bow = [(sin(t) * 0.100, 0, -cos(t) * 0.116) for t in (-2.45 + 4.9 * k / 9 for k in range(10))]
    d.add(placed(wire(bow, [0.016, 0.023, 0.025, 0.023, 0.016], 6, 1, squash=0.70), (0.745 * h, FRONT - 0.040, 1.180)), "iron", "gilt", lift=0.18)
    d.studs([(0.745 * h + sin(t) * 0.100, 1.180 - cos(t) * 0.116) for t in (-1.9, 0.0, 1.9)], 0.013, 0.050, "gold_dark", lift=0.20)
    d.bar(moved(round_rect(0.110, 0.070, 0.020, 2), 0.745 * h, 1.660), 0.032, "iron", "gilt", lift=0.06)   # iki yarıyı tutan sürgü
    d.bar(line((0.560 * h, 1.660), (0.900 * h, 1.660), 0.032), 0.040, "iron", "gilt", lift=0.16)
    # Alt kayıttaki kaz ayakları
    foot = [(0.0, -0.040), (0.014, -0.012), (0.052, 0.034), (0.022, 0.028), (0.0, 0.052), (-0.022, 0.028), (-0.052, 0.034), (-0.014, -0.012)]
    prints = []
    for k, lean in enumerate((0.5, 0.25, 0.45, 0.2)):
        x, z = (-0.52 + 0.34 * k) * h, 0.104 + 0.022 * (-1) ** k
        prints.append([(x + 1.15 * (a * cos(lean) + b * sin(lean)), z + 1.15 * (b * cos(lean) - a * sin(lean))) for a, b in foot])
    d.flat(prints, 0.0215, "orange", tone_=0.44)


# --- 3. Saat kulesi: bakır saç, kasa kapısı dişlileri, kadran ---

def gears(d):
    h = d.half
    d.p.add(medal(d.panel(*d.plate()), SKIN - 0.008, 0.008), "copper", "gilt", tones=lambda v, t, way: 0.20 + 0.26 * t + 0.05 * sin(v.z * 5))
    seams = [(-h, 0.060, -0.010 * h), (0.010 * h, 0.060, h)]
    for k, (a, b, c) in enumerate(seams):  # saçın iki yaprağı
        for low, high in ((0.300, 0.990), (1.010, 1.960)):
            d.bar(d.panel(a + 0.085 * (k == 0), c - 0.085 * (k == 1), low, 0.0, high), -0.002, "copper", "gilt", edge=0.006, tones=tone(0.30 + 0.06 * ((k + (low > 1)) % 2), 0.34))
    d.hoop(d.panel(-h, h), 0.105, 0.012, "iron", "gilt", tones=tone(0.30, 0.46))
    d.bar(d.panel(-h + 0.012, h - 0.012, 0.012, 0.0, 0.270), 0.016, "iron", "gilt", lift=0.06)
    side = [0.50, 0.95, 1.75, 2.20, 2.62]
    d.studs([(s * (h - 0.052), z) for s in (-1, 1) for z in side] + [(x * h, 0.215) for x in (-0.80, -0.27, 0.27, 0.80)], 0.021, 0.012)
    d.flat([moved(round_rect(0.300 * h, 0.034, 0.016, 2), x * h, 0.110) for x in (-0.50, 0.0, 0.50)], 0.0175, "black", tone_=0.10)  # havalandırma yarıkları
    # Kadran
    z = 2.400
    d.hoop(moved(circle(0.395, 18), 0, z), 0.060, 0.034, "gold", "gilt", edge=0.014, tones=tone(0.28, 0.46))
    d.relief(moved(circle(0.345, 18), 0, z), 0.016, "cream", "glaze", tones=lambda v, t, way: 0.66 - 0.22 * (hypot(v.x + d.half - d.half, v.z - z) / 0.345) ** 3)
    ticks = []
    for k in range(12):
        a, r = tau * k / 12, 0.262 if k % 3 else 0.246
        ticks.append(line((sin(a) * r, z + cos(a) * r), (sin(a) * 0.312, z + cos(a) * 0.312), 0.030 if k % 3 == 0 else 0.014))
    d.flat(ticks, 0.0175, "black", tone_=0.34)
    d.bar(line((-0.045, z - 0.040), (0.165, z + 0.150), 0.034, 0.012), 0.024, "black", "matte", edge=0.003, tones=tone(0.30, 0.10))
    d.bar(line((0.018, z - 0.060), (-0.100, z + 0.255), 0.030, 0.010), 0.029, "black", "matte", edge=0.003, tones=tone(0.30, 0.10))
    d.add(orb((0.030, 0.018, 0.030), (0, FRONT - 0.030, z), 8, 4), "gold", "gilt", lift=0.06)
    # Kilidin dişlileri ve sürgüleri
    for teeth, r, tooth, x, zz, color, turn in ((12, 0.326, 0.056, -0.120 * h, HAND - 0.020, "gold", 0.0), (8, 0.185, 0.048, -0.120 * h + 0.335, HAND - 0.395, "steel", 0.20), (7, 0.140, 0.042, -0.120 * h - 0.285, HAND + 0.345, "gold_dark", 0.1)):
        _wheel(d, teeth, r, tooth, x, zz, color, turn, 0.040 if color == "gold" else 0.034)
    for dz in (-0.140, 0.0, 0.140):
        d.add(tube([(0.330 * h, FRONT - 0.030, HAND - 0.020 + dz), (h - 0.016, FRONT - 0.030, HAND - 0.020 + dz)], 0.026, 7), "steel", "gilt", lift=0.06)
    d.bar(moved(round_rect(0.095, 0.440, 0.022, 2), 0.560 * h, HAND - 0.020), 0.050, "iron", "gilt", lift=0.10)


def _wheel(d, teeth, r, tooth, x, z, color, turn, deep):
    """Kapının iki yüzünden de taşan dişli."""
    rim, hole, half = [], [], SKIN + deep
    for i in range(teeth):
        a = tau * i / teeth + turn
        for line_, s, rr in ((hole, -0.25, r * 0.80), (rim, -0.30, r), (rim, -0.17, r + tooth), (rim, 0.17, r + tooth), (rim, 0.30, r), (hole, 0.25, r * 0.80)):
            line_.append((x + sin(a + s * tau / teeth) * rr, z + cos(a + s * tau / teeth) * rr))
    small = inset(rim, 0.009)
    verts = [Vector((q, y, w)) for y in (-half, half) for q, w in hole] + [Vector((q, y, w)) for line_, y in ((small, -half), (rim, 0.009 - half), (rim, half - 0.009), (small, half)) for q, w in line_]
    n, m = len(rim), len(hole)
    faces = [[i, (i + 1) % m, m + (i + 1) % m, m + i] for i in range(m)] + [[2 * m + n * q + i, 2 * m + n * q + (i + 1) % n, 2 * m + n * q + n + (i + 1) % n, 2 * m + n * q + n + i] for q in range(3) for i in range(n)]
    for inner, outer in ((0, 2 * m), (m, 2 * m + n * 3)):   # ön ve arka yüz: diş, sonra iki dişin arası
        for i in range(teeth):
            faces.append([inner + 2 * i] + [outer + 4 * i + k for k in range(4)] + [inner + 2 * i + 1])
            faces.append([inner + 2 * i + 1, outer + 4 * i + 3, outer + (4 * i + 4) % n, inner + (2 * i + 2) % m])
    d.p.add((verts, faces), color, "gilt", tones=tone(0.28, 0.46))
    for k in range(5 if r > 0.25 else 4):
        a = tau * k / (5 if r > 0.25 else 4) + turn
        d.relief(line((x, z), (x + sin(a) * r * 0.84, z + cos(a) * r * 0.84), r * 0.17, r * 0.12), deep - 0.012, color, "gilt", lift=-0.02)
    d.add(turned([(r * 0.24, 0), (r * 0.24, deep + 0.008), (r * 0.16, deep + 0.018), (0, deep + 0.020)], 7, (x, FRONT, z), (HALF, 0, 0)), "iron" if color != "steel" else "gold_dark", "gilt", lift=0.10)


# --- 4. Tablolu ev: örümcek ağı parmaklık, karanlıktan bakan gözler, yarasa menteşe ---

def bat(d):
    h, z = d.half, 2.120
    d.planks([-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0], "wood_dark", base=0.34, rise=0.44, light=(0.03, -0.05, 0.06, -0.03, 0.04, -0.06))
    r = 0.465
    web = lambda k, grow=1.0: (sin(tau * k / 8) * r * grow, z + cos(tau * k / 8) * r * grow)
    d.hoop(moved(circle(r + 0.055, 16), 0, z), 0.075, 0.022, "iron", "gilt", tones=tone(0.26, 0.46))
    d.bar(moved(circle(r - 0.010, 16), 0, z), 0.0025, "black", "matte", edge=0.001, tones=tone(0.13, 0.0))
    for s in (-1, 1):  # gözler
        d.relief([(s * 0.092 + a, z + 0.030 + b) for a, b in circle(0.058, 12, squash=1.18)], 0.010, "yellow", "flame", edge=0.012, tones=lambda v, t, way: 0.46 + 2.2 * (v.z - z - 0.030))
        d.flat([[(s * 0.084 + a * 0.30, z + 0.028 + b) for a, b in circle(0.044, 8)]], 0.0108, "black", tone_=0.16)
    threads = [tube([(0, FRONT - 0.018 - 0.0012 * (k % 4), z), (web(k, 0.96)[0], FRONT - 0.018, web(k, 0.96)[1])], 0.0090, 3) for k in range(8)]
    for grow in (0.44, 0.78):
        sag = 0.90
        path = []
        for k in range(8):
            path += [(web(k, grow)[0], FRONT - 0.021, web(k, grow)[1]), (web(k + 0.5, grow * sag * cos(pi / 8))[0], FRONT - 0.021, web(k + 0.5, grow * sag * cos(pi / 8))[1])]
        threads.append(tube(path, 0.0078, 3, closed=True))
    d.add(joined(threads), "iron", "gilt", lift=0.24)
    # Yarasa menteşeler: gövdesi kapının kenarında, kanadı tahtaya açılmış
    wing = [(0.0, 0.105), (0.060, 0.060), (0.170, 0.120), (0.330, 0.170), (0.400, 0.235), (0.450, 0.160), (0.640, 0.110), (0.790, 0.020), (0.660, 0.012), (0.570, -0.060), (0.470, -0.020), (0.350, -0.110), (0.255, -0.040), (0.140, -0.125), (0.0, -0.110)]
    for zz in (1.320, 0.420):
        d.hinge(zz)
        d.bar([(-h + 0.020 + u * h, zz + w) for u, w in wing], 0.014, "iron", "gilt", edge=0.008, lift=-0.02)
        for k, (tip, root) in enumerate((((0.140, -0.118), (0.390, 0.215)), ((0.350, -0.102), (0.400, 0.205)), ((0.570, -0.052), (0.420, 0.190)), ((0.775, 0.020), (0.430, 0.170)))):
            d.relief(line((-h + 0.020 + root[0] * h, zz + root[1]), (-h + 0.020 + tip[0] * h, zz + tip[1]), 0.022, 0.010), 0.020 + 0.0014 * k, "iron", "gilt", edge=0.004, low=0.012, lift=0.22)
    d.bar(d.panel(-h + 0.014, h - 0.014, 0.014, 0.0, 0.175), 0.014, "iron", "gilt", lift=0.02)
    d.studs([(x * h, 0.095) for x in (-0.84, -0.42, 0.0, 0.42, 0.84)], 0.019, 0.014)
    # Örümcek tokmak; ipi ağdan iner. İp bir noktadan incedir: tahtadan çok açık olsa uzaktan nokta nokta yanıp sönerdi
    x, zz = 0.660 * h, HAND
    d.add(tube([(0.47, FRONT - 0.020, z - 0.290), (x, FRONT - 0.022, zz + 0.090)], 0.0062, 4), "iron", "matte", tones=tone(0.52, 0.0))
    d.add(orb((0.066, 0.046, 0.076), (x, FRONT - 0.038, zz + 0.010), 11, 7), "iron", "gilt", lift=0.02)
    d.add(orb((0.042, 0.036, 0.040), (x, FRONT - 0.038, zz - 0.082), 9, 6), "iron", "gilt", lift=0.10)
    d.add(joined([orb((0.0090, 0.007, 0.0090), (x + s * 0.016, FRONT - 0.071, zz - 0.090), 6, 4) for s in (-1, 1)]), "ruby", "flame", lift=0.12)
    legs = []
    for s in (-1, 1):
        for k, (up, out, down) in enumerate(((0.120, 0.120, 0.150), (0.060, 0.150, 0.040), (0.000, 0.150, -0.080), (-0.050, 0.110, -0.190))):
            legs.append(tube([(x + s * 0.040, FRONT - 0.036, zz - 0.036 + 0.014 * (1.5 - k)), (x + s * out * 0.72, FRONT - 0.056, zz - 0.030 + up * 0.8), (x + s * out, FRONT - 0.010, zz - 0.030 + down)], [0.0100, 0.0085, 0.0050], 4))
    d.add(joined(legs), "iron", "gilt", lift=0.06)


# --- 5. Opera: kapitone kadife, yaldız çerçeve, yıldız, sol anahtarı ---

def lyre(d):
    h = d.half
    d.p.add(medal(d.panel(*d.plate()), SKIN - 0.022, 0.006), "red", "matte", tones=tone(0.22, 0.10))
    d.hoop(d.panel(-h, h), 0.110, 0.014, "gold", "gilt", edge=0.016, tones=tone(0.24, 0.50))
    low, left, right = 0.520, -h + 0.120, h - 0.120
    cols, tall = 4, 0.370
    wide = (right - left) / cols
    top = lambda x: (HIGH if d.wide else _arch(x)) - 0.120
    pads, knobs = [], []
    for row in range(-1, 15):  # baklava yastıklar: dört yüzü de kabarık
        for col in range(cols + 1):
            cx = left + wide * (col + (0.5 if row % 2 else 0.0))
            cz = low + tall / 2 * (row + 1)
            corner = [(cx, cz - tall / 2), (cx + wide / 2, cz), (cx, cz + tall / 2), (cx - wide / 2, cz)]
            shape = [(min(max(x, left), right), min(max(z, low), top(min(max(x, left), right)))) for x, z in corner]
            if (shape[1][0] - shape[3][0]) < 0.02 or (shape[2][1] - shape[0][1]) < 0.06:
                continue
            mid = (sum(x for x, _ in shape) / 4, sum(z for _, z in shape) / 4)
            edge_ = []
            for (ax, az), (bx, bz) in zip(shape, shape[1:] + shape[:1]):
                edge_ += [(ax, az, 0.0), ((ax + bx) / 2, (az + bz) / 2, 0.011)]
            pads.append(([Vector((x, 0.024 - SKIN - y, z)) for x, z, y in edge_ + [(*mid, 0.040)]], [[i, (i + 1) % 8, 8] for i in range(8)]))
            x, z = corner[2]
            if left + 0.05 < x < right - 0.05 and z < top(x) - 0.06:
                knobs.append((x, z))
    d.add(joined(pads), "red", "matte", tones=lambda v, t, way: 0.30 + 0.26 * t + 0.16 * way.z)
    d.studs(knobs, 0.024, -0.020, "gold", lift=0.12)
    # Alttaki yaldız tekmelik: içinde nota çizgileri
    d.bar(d.panel(left, right, 0.110, 0.0, 0.500), -0.004, "gold", "gilt", tones=tone(0.26, 0.34))
    d.flat([line((left + 0.060, 0.200 + 0.062 * k), (right - 0.060, 0.200 + 0.062 * k), 0.010) for k in range(4)], -0.0025, "gold_dark", "gilt", 0.14)
    for k, (x, z) in enumerate(((-0.52, 0.230), (-0.16, 0.292), (0.18, 0.200), (0.52, 0.262))):
        note = [(x * h + a * 0.050, z + b * 0.036) for a, b in circle(1.0, 9)]
        d.relief(note, 0.008, "black", "gilt", edge=0.008, low=-0.004, lift=0.0)
        d.relief(line((x * h + 0.042, z + 0.010), (x * h + 0.042, z + 0.165), 0.018), 0.004, "black", "gilt", edge=0.005, low=-0.004, lift=0.0)
    # Soyunma odası yıldızı
    d.bar(moved(star(5, 0.300, 0.128), 0, 2.330), 0.020, "gold_dark", "gilt", edge=0.008, lift=-0.06)
    d.add(placed(domed(star(5, 0.258, 0.110), 0.022, 0.026, (0, 0), (1.0, 0.5)), (0, FRONT, 2.330)), "gold", "gilt", lift=0.04)
    # Sol anahtarı tokmak
    clef = [(0.012, -0.300), (-0.040, -0.315), (-0.062, -0.270), (-0.030, -0.240), (0.010, -0.262), (0.012, -0.160), (-0.004, 0.060), (-0.012, 0.200), (0.030, 0.280), (0.062, 0.215), (0.020, 0.120), (-0.070, 0.030), (-0.095, -0.060), (-0.040, -0.140), (0.050, -0.130), (0.085, -0.060), (0.045, 0.000), (-0.015, -0.010), (-0.030, -0.060)]
    x = 0.680 * h
    d.bar(moved(round_rect(0.300, 0.760, 0.140, 3), x, HAND), 0.012, "gold_dark", "gilt", edge=0.008, lift=-0.04)
    d.relief(moved(round_rect(0.256, 0.716, 0.120, 3), x, HAND), 0.016, "black", "glaze", edge=0.006, low=0.010, tones=tone(0.24, 0.16))
    d.add(wire([(x + a, FRONT - 0.040 - 0.008 * sin(k * 1.3), HAND + b) for k, (a, b) in enumerate(clef)], [0.010, 0.014, 0.018, 0.020, 0.018, 0.014, 0.009], 4, 2), "gold", "gilt", lift=0.06)


# --- 6. Korsan: gemi tahtası, lumboz, çapa, denizyıldızı ---

def helm(d):
    h, z = d.half, 2.220
    d.boards([0.0, 0.440, 0.860, 1.300, 1.730, 2.150, 2.560, 3.2], "wood", base=0.20, rise=0.46)
    for s in (-1, 1):  # iki demir kuşak
        x = s * 0.800 * h
        d.bar(d.panel(x - 0.058, x + 0.058, 0.010, -0.010), 0.014, "iron", "gilt", lift=0.0)
        d.studs([(x, zz) for zz in (0.220, 0.650, 1.080, 1.940 if s < 0 else 1.800, 2.360, 2.700)], 0.022, 0.014)
    for zz in (0.650, 2.360):
        d.hinge(zz)
    # Lumboz: pirinç çember, cıvatalar, camın ardından geçen balık
    d.hoop(moved(circle(0.375, 18), 0, z), 0.105, 0.040, "gold_dark", "gilt", edge=0.018, tones=tone(0.28, 0.50))
    sea = lambda v, t, way: 0.34 + 0.34 * (v.z - z + 0.28) / 0.56
    d.bar(moved(circle(0.285, 18), 0, z), 0.010, "teal", "jewel", edge=0.004, tones=sea)
    d.studs([(sin(tau * k / 8) * 0.322, z + cos(tau * k / 8) * 0.322) for k in range(8)], 0.021, 0.040, "gold", lift=0.16)
    fish = smooth_outline([(-0.145, 0.0), (-0.060, 0.072), (0.050, 0.060), (0.095, 0.014), (0.160, 0.066), (0.145, 0.0), (0.160, -0.066), (0.095, -0.014), (0.050, -0.060), (-0.060, -0.068)], 2)
    d.bar(moved(fish, 0.010, z - 0.030), 0.0155, "orange", "matte", edge=0.003, tones=tone(0.46, 0.16))
    d.add(orb((0.018, 0.006, 0.018), (-0.070, FRONT - 0.0155, z - 0.016), 7, 4), "white", "matte", lift=0.16)
    d.add(orb((0.008, 0.005, 0.009), (-0.073, FRONT - 0.0205, z - 0.016), 5, 3), "black", "matte", lift=-0.05)
    d.flat([moved(circle(rr, 8), x, z + y) for x, y, rr in ((-0.165, 0.060, 0.019), (-0.150, 0.118, 0.014), (-0.120, 0.162, 0.010))] + [line((0.085, z + 0.205), (0.195, z + 0.105), 0.026, 0.012)], 0.0118, "white", "jewel", 0.66)
    # Çapa
    a = 0.930
    d.bar(line((0, a - 0.330), (0, a + 0.330), 0.062, 0.050), 0.026, "iron", "gilt", lift=0.14)
    d.bar(line((-0.190, a + 0.215), (0.190, a + 0.215), 0.050), 0.029, "iron", "gilt", lift=0.14)
    d.hoop(moved(circle(0.078, 12), 0, a + 0.395), 0.030, 0.024, "iron", "gilt", lift=0.14)
    bow = lambda r, lean: [(sin(t) * r, a + 0.010 - cos(t) * r * lean) for t in (-1.20 + 2.40 * k / 10 for k in range(11))]
    d.bar(bow(0.345, 1.0) + bow(0.290, 0.95)[::-1], 0.0275, "iron", "gilt", lift=0.12)
    for s in (-1, 1):
        d.bar([(s * x, a + y) for x, y in ((0.235, -0.110), (0.390, -0.160), (0.362, 0.030))], 0.029, "iron", "gilt", lift=0.16)
    rope = [(0.045, a + 0.420), (0.150, a + 0.330), (0.060, a + 0.180), (-0.095, a + 0.060), (0.060, a - 0.060), (0.130, a - 0.190), (0.060, a - 0.270)]
    d.add(wire([(x, FRONT - (0.046 if k % 2 else 0.018), zz) for k, (x, zz) in enumerate(rope)], 0.0170, 4, 3), "cream", "matte", tones=lambda v, t, way: 0.34 + 0.18 * sin(95 * (v.x + v.z)))
    # Halat tokmak, denizyıldızı, midyeler
    x = 0.620 * h
    d.bar(moved(circle(0.052, 10), x, HAND + 0.235), 0.018, "gold_dark", "gilt", lift=0.06)
    loop = [(x, 0.020, 0.230), (x - 0.060, 0.034, 0.130), (x - 0.055, 0.040, 0.010), (x, 0.042, -0.040), (x + 0.055, 0.040, 0.010), (x + 0.060, 0.034, 0.130)]
    d.add(wire([(u, FRONT - v, HAND + w) for u, v, w in loop], 0.0210, 5, 2, closed=True), "cream", "matte", tones=lambda v, t, way: 0.36 + 0.18 * sin(95 * (v.x + v.z)))
    arm = [(sin(pi * i / 5 + 0.3) * (0.120 if i % 2 == 0 else 0.046), cos(pi * i / 5 + 0.3) * (0.120 if i % 2 == 0 else 0.046)) for i in range(10)]
    d.add(placed(domed(smooth_outline(arm, 2), 0.012, 0.018, (0, 0), (1.0, 0.55)), (-0.500 * h, FRONT + 0.002, 0.330)), "orange", "matte", tones=tone(0.34, 0.36))
    for x, zz, r in ((0.520 * h, 0.130, 0.050), (0.610 * h, 0.190, 0.036), (0.480 * h, 0.215, 0.030)):
        d.add(turned([(r, 0), (r * 0.80, r * 0.45), (r * 0.36, r * 0.80), (0, r * 0.62)], 7, (x, FRONT, zz), (HALF, 0, 0)), "white", "matte", tones=tone(0.18, 0.50))


# --- 7. Buz şatosu: karlı pervaz, buz sarkıtları, kar tanesi, asılı eldivenler ---

_SNOW = lambda v, t, way: 0.34 + 0.20 * t + 0.28 * max(way.z, 0)
_ICE = lambda v, t, way: 0.44 + 0.34 * t + 0.12 * way.x


def _drift(d, x0, x1, z, deep, high, seed):
    """Çıtanın üstünde biriken kar."""
    dice = random.Random(seed)
    n = 9
    top = [(x0 + (x1 - x0) * k / n, z + high * (0.45 + 0.55 * sin(pi * (k + 0.4) / (n + 0.8))) * dice.uniform(0.80, 1.15)) for k in range(n + 1)]
    d.bar([(x0 - 0.010, z - 0.010), (x1 + 0.010, z - 0.010)] + top[::-1], deep, "white", "matte", edge=0.016, tones=_SNOW)


def frost(d):
    h = d.half
    d.planks([-1.0, -0.60, -0.20, 0.20, 0.60, 1.0], "blue", kind="matte", base=0.52, rise=0.30, light=(0.02, -0.05, 0.05, -0.03, 0.03), dark="blue_dark")
    for z in (0.170, 1.620, 2.700 if d.wide else 2.560):  # üç yatay kuşak, üstleri karlı
        d.bar(moved(round_rect(2 * h - 0.060, 0.190, 0.040, 2), 0, z), 0.022, "wood_light", "matte", edge=0.010, tones=tone(0.30, 0.46))
        _drift(d, -h + 0.050, h - 0.050, z + 0.090, 0.030, 0.058, int(z * 100))
        d.studs([(x * h, z) for x in (-0.84, 0.84)], 0.022, 0.022)
    ice = []
    for z, spots in ((1.535, (-0.86, -0.70, -0.52, -0.30, 0.34, 0.78, 0.90)), (2.612 if d.wide else 2.475, (-0.88, -0.66, -0.50, -0.24, 0.10, 0.36, 0.56, 0.76, 0.90))):
        for k, x in enumerate(spots):  # kuşaktan sarkan buz
            tall, r = (0.170, 0.095, 0.215, 0.120, 0.150, 0.240, 0.090, 0.185, 0.130)[(k + int(z * 10)) % 9], (0.024, 0.018, 0.027, 0.021)[k % 4]
            ice.append(turned([(r, 0), (r * 0.66, -tall * 0.50), (0, -tall)], 5, (x * h, FRONT - 0.016, z)))
    d.add(joined(ice), "diamond", "jewel", tones=_ICE)
    # Kar tanesi
    d.bar(moved(circle(0.330, 18), 0, 2.085), 0.008, "blue_dark", "matte", edge=0.006, tones=tone(0.40, 0.24))
    arm, flake = [(0.050, 0.120), (0.050, 0.420), (0.215, 0.560), (0.215, 0.700), (0.050, 0.580), (0.050, 0.900)], []
    for k in range(6):
        a = tau * k / 6
        flake += [((x * cos(a) + w * sin(a)) * 0.315, 2.085 + (w * cos(a) - x * sin(a)) * 0.315) for x, w in [(-x, w) for x, w in arm] + [(0, 1.0)] + arm[::-1]]
    d.relief(flake, 0.026, "white", "matte", edge=0.006, low=0.006, tones=tone(0.44, 0.30))
    d.add(turned([(0.050, 0), (0.046, 0.022), (0, 0.040)], 6, (0, FRONT - 0.006, 2.085), (HALF, 0, 0)), "diamond", "jewel", tones=_ICE)
    for z in (0.170, 1.620):
        d.hinge(z)
    # Kütük tokmak ve ona ipiyle asılmış eldivenler
    x = 0.700 * h
    d.add(tube([(x, FRONT - 0.040, HAND - 0.200), (x, FRONT - 0.040, HAND + 0.160)], 0.0270, 8), "wood_dark", "matte", lift=0.10)
    d.add(joined([tube([(x, FRONT + 0.006, HAND + s), (x, FRONT - 0.040, HAND + s)], 0.0150, 6) for s in (-0.160, 0.120)]), "iron", "gilt", lift=0.14)
    mitten = smooth_outline([(-0.046, 0.0), (0.046, 0.0), (0.054, -0.070), (0.094, -0.060), (0.096, -0.108), (0.054, -0.142), (0.040, -0.196), (0.0, -0.212), (-0.042, -0.194), (-0.056, -0.110)], 1)
    for s, drop, lean in ((-1, 0.0, 0.10), (1, 0.050, -0.12)):
        put = lambda shape: placed(shape, (-0.440 * h + s * 0.098, FRONT - 0.014, 1.330 - drop), (0, lean, 0))
        d.add(put(placed(domed([(-s * u, w) for u, w in mitten], 0.014, 0.022, (0, -0.105), (1.0, 0.72)), (0, 0, 0))), "red", "matte", lift=0.10)
        d.add(put(box((0.118, 0.040, 0.052), (0, -0.018, 0.012), 0.014)), "white", "matte", tones=_SNOW)
    peg = (-0.440 * h, 1.560)
    d.add(wire([(peg[0] - 0.098, FRONT - 0.022, 1.350), (peg[0] - 0.040, FRONT - 0.034, 1.480), (peg[0], FRONT - 0.050, 1.525), (peg[0] + 0.050, FRONT - 0.034, 1.450), (peg[0] + 0.098, FRONT - 0.022, 1.300)], 0.0065, 4, 2), "red", "matte", lift=0.16)
    d.add(turned([(0.014, 0), (0.014, 0.050), (0.026, 0.056), (0.022, 0.072), (0, 0.076)], 7, (peg[0], FRONT + 0.002, 1.520), (HALF, 0, 0)), "wood_light", "matte", lift=0.10)


# --- 8. Oyuncak şatosu: şekil yerleştirme kutusu ---

def abacus(d):
    h = d.half
    d.p.add(medal(d.panel(*d.plate()), SKIN - 0.010, 0.010), "cream", "matte", tones=tone(0.44, 0.22))
    d.hoop(d.panel(-h, h), 0.120, 0.014, "blue", "glaze", edge=0.018, tones=tone(0.34, 0.40))
    ring_ = lambda outline, grow: inset(outline, -grow)
    plus = [(-0.34, -1), (0.34, -1), (0.34, -0.34), (1, -0.34), (1, 0.34), (0.34, 0.34), (0.34, 1), (-0.34, 1), (-0.34, 0.34), (-1, 0.34), (-1, -0.34), (-0.34, -0.34)]
    tri = [(-1.0, -0.78), (1.0, -0.78), (0.0, 0.98)]
    rows = (0.560, 1.220, 1.880, 2.520)
    col = 0.400 * h
    spots = [(-col, rows[0], star(5, 1.12, 0.50), "yellow"), (col, rows[0], circle(0.92, 16), "red_dark"), (-col, rows[1], tri, "green"),
             (-col, rows[2], _heart(1.02), "pink"), (col, rows[2], round_rect(1.70, 1.70, 0.16, 2), "orange"), (0.0, rows[3], plus, "teal")]
    bright = {"yellow": 0.02, "red_dark": 0.24, "green": 0.06, "pink": 0.02, "orange": 0.02, "teal": 0.10}
    for x, z, shape, color in spots:
        size = 0.200
        outline = [(a * size, b * size) for a, b in shape]
        d.bar(moved(ring_(outline, 0.026), x, z), -0.0075, "wood_dark", "matte", edge=0.001, tones=tone(0.20, 0.0))
        d.bar(moved(outline, x, z), 0.030, color, "glaze", edge=0.016, tones=tone(0.28 + bright[color], 0.40))
    # Kurma anahtarı tokmak; eğik durur
    x, lean = 0.440 * h, 0.62
    d.bar(moved(circle(0.074, 12), x, rows[1]), 0.012, "gold_dark", "gilt", lift=0.04)
    d.add(turned([(0.030, 0), (0.030, 0.040), (0.040, 0.046), (0.040, 0.058), (0, 0.062)], 8, (x, FRONT, rows[1]), (HALF, 0, 0)), "gold", "gilt", lift=0.12)
    for s in (-1, 1):
        bow = [(cos(t) * 0.098 + 0.112, sin(t) * 0.082 * (1.0 + 0.25 * cos(t))) for t in (tau * k / 12 for k in range(12))]
        d.add(tube([(x + s * (u * cos(lean) - w * sin(lean)), FRONT - 0.044, rows[1] + s * (u * sin(lean) + w * cos(lean))) for u, w in bow], 0.0210, 5, closed=True), "gold", "gilt", lift=0.06)
    for z, color in ((0.240, "red_dark"), (2.180, "red_dark")):  # oyuncak menteşe
        d.add(turned([(0, -0.130), (0.036, -0.104), (0.036, 0.104), (0, 0.130)], 8, (0.046 - h, FRONT - 0.008, z)), color, "glaze", lift=0.24)
    d.studs([(s * (h - 0.060), z) for s in (-1, 1) for z in (0.560, 1.220, 1.880, 2.600)], 0.026, 0.014, "yellow", "glaze", 0.06)


FACE_Y = (HALF, 0, 0)


# --- 9. Simyacı: tılsımlı çember, ay ve güneş, sarmaşık, bakır boru tokmak ---

def flasks(d):
    h, z = d.half, 1.980
    d.planks([-0.994, -0.56, -0.18, 0.22, 0.58, 0.994], "wood_dark", low=0.006, base=0.30, rise=0.46, lift=-0.006)   # çerçevesinden 6 mm içeride
    d.hoop(d.panel(-h, h), 0.075, 0.012, "copper", "gilt", edge=0.008, tones=tone(0.26, 0.46))
    # Tılsım: çember, üçgen, kare, ortasında kaynayan şişe camı
    r = 0.560 if not d.wide else 0.520
    d.hoop(moved(circle(r, 24), 0, z), 0.052, 0.016, "gold", "gilt", lift=0.02)
    d.hoop([(sin(tau * k / 3) * (r - 0.040), z + cos(tau * k / 3) * (r - 0.040)) for k in range(3)][::-1], 0.040, 0.013, "gold", "gilt", lift=0.04)
    d.hoop([(sin(tau * (k + 0.5) / 4) * 0.360, z + cos(tau * (k + 0.5) / 4) * 0.360) for k in range(4)][::-1], 0.032, 0.010, "gold_dark", "gilt", lift=0.06)
    d.hoop(moved(circle(0.205, 16), 0, z), 0.040, 0.026, "copper", "gilt", edge=0.010, lift=0.04)
    d.bar(moved(circle(0.172, 16), 0, z), 0.020, "emerald", "flame", edge=0.006, tones=lambda v, t, way: 0.30 + 0.26 * (1 - hypot(v.x, v.z - z) / 0.172))
    d.flat([moved(circle(rr, 8), x, z + y) for x, y, rr in ((-0.060, -0.040, 0.026), (0.040, 0.030, 0.018), (-0.010, 0.085, 0.012))], 0.0218, "white", "jewel", 0.60)
    signs = []
    for k in range(8):  # çemberdeki işaretler ışır
        a = tau * (k + 0.5) / 8
        x, zz = sin(a) * (r + 0.075), z + cos(a) * (r + 0.075)
        sign = ([(0, 0.040), (0.038, -0.026), (-0.038, -0.026)], [(0, 0.042), (0.030, 0), (0, -0.042), (-0.030, 0)], [(0, -0.040), (0.038, 0.026), (-0.038, 0.026)], circle(0.032, 8))[k % 4]
        if abs(x) < h - 0.10:
            signs.append(moved(sign, x, zz))
    d.flat(signs, 0.0016, "emerald", "flame", 0.42)
    # Ay, güneş
    moon = [(cos(t) * 0.130, sin(t) * 0.130) for t in (0.95 + (tau - 1.90) * k / 11 for k in range(12))]
    moon += [(0.0756 + cos(t) * 0.1058, sin(t) * 0.1058) for t in (pi + 1.56 - 3.12 * k / 7 for k in range(8))]
    d.relief([(-0.540 * h + a, 0.800 + b) for a, b in moon], 0.018, "silver", "gilt", edge=0.006, lift=0.0)
    d.bar(moved(star(10, 0.150, 0.094), 0.130 * h, 0.760), 0.014, "gold", "gilt", edge=0.005, lift=0.0)
    d.add(placed(domed(circle(0.078, 12), 0.018, 0.016, (0, 0), (1.0, 0.6)), (0.130 * h, FRONT, 0.760)), "gold", "gilt", lift=0.14)
    d.bar(d.panel(-h + 0.090, h - 0.090, 0.090, 0.0, 0.300), 0.012, "copper", "gilt", lift=0.0)
    d.studs([(x * h, 0.195) for x in (-0.78, -0.39, 0.0, 0.39, 0.78)], 0.019, 0.012, "gold_dark")
    for zz in (0.420, 2.560):
        d.hinge(zz, "copper")
    # Menteşe yanından tırmanan sarmaşık
    stem = [(-0.94 * h, 0.020), (-0.80 * h, 0.300), (-0.90 * h, 0.620), (-0.74 * h, 1.000), (-0.86 * h, 1.380), (-0.72 * h, 1.700), (-0.83 * h, 2.060), (-0.70 * h, 2.420)]
    d.add(wire([(x, FRONT - 0.020 - 0.010 * (k % 2), zz) for k, (x, zz) in enumerate(stem)], [0.027, 0.023, 0.019, 0.014, 0.008], 5, 3), "green", "matte", lift=-0.10)
    blade = [(0.0, 0.0), (0.052, 0.030), (0.046, 0.096), (0.0, 0.160), (-0.046, 0.096), (-0.052, 0.030)]
    leaves = []
    for k in range(15):
        t = (k + 0.7) / 15
        i = min(int(t * 7), 6)
        f = t * 7 - i
        x, zz = stem[i][0] + (stem[i + 1][0] - stem[i][0]) * f, stem[i][1] + (stem[i + 1][1] - stem[i][1]) * f
        fold = [Vector((u, 0.010 * abs(u) / 0.05, w)) for u, w in blade] + [Vector((0, -0.012, 0.085))]
        side, size = (1 if k % 2 else -0.75), 1.10 - 0.030 * k
        leaves.append(placed((fold, [[j, (j + 1) % 6, 6] for j in range(6)]), (x, FRONT - 0.040, zz), (0.16, side * (1.15 + 0.2 * sin(k * 2.1)), 0), size))
    d.add(joined(leaves), "green", "matte", tones=lambda v, t, way: 0.44 + 0.22 * sin(v.z * 41) ** 2 + 0.14 * way.z)
    # Boru tokmak
    x = 0.720 * h
    d.add(wire([(x, FRONT, HAND + 0.160), (x, FRONT - 0.046, HAND + 0.150), (x, FRONT - 0.050, HAND), (x, FRONT - 0.046, HAND - 0.150), (x, FRONT, HAND - 0.160)], 0.0230, 7, 2), "copper", "gilt", lift=0.10)
    for s in (-1, 1):
        d.bar(moved(circle(0.050, 9), x, HAND + s * 0.160), 0.012, "copper", "gilt", lift=0.14)


# --- 10. Ejderha: demir pullar, alev levhası, halkayı tutan pençe ---

def flames(d):
    h = d.half
    d.planks([-1.0, -0.62, -0.20, 0.20, 0.62, 1.0], "black", base=0.38, rise=0.46, light=(0.02, -0.04, 0.05, -0.03, 0.03))
    # Alttaki pullar: üst sıra alttakinin üstüne biner
    cols, tall = 5, 0.215
    wide = 2 * (h - 0.030) / cols
    scale = [(-0.50, 0.95), (-0.50, 0.30), (-0.30, -0.12), (0.0, -0.34), (0.30, -0.12), (0.50, 0.30), (0.50, 0.95)]
    for row in range(4):
        odd = row % 2
        for col in range(cols + odd):
            x = -h + 0.030 + wide * (col + (0.0 if odd else 0.5))
            outline = [(min(max(x + a * wide * 0.97, -h + 0.016), h - 0.016), max(0.120 + tall * (row + b), 0.014)) for a, b in scale]
            if outline[-1][0] - outline[0][0] < 0.08:
                continue
            d.relief(outline, 0.012 + 0.0085 * row, ["gold_dark"] * len(outline) + ["iron" if (row + col) % 3 else "black"], "gilt", edge=0.017, tones=tone(0.30, 0.42))
    d.bar(d.panel(-h + 0.014, h - 0.014, 0.960, 0.0, 1.060), 0.046, "iron", "gilt", edge=0.012, lift=0.04)
    d.studs([(x * h, 1.010) for x in (-0.84, -0.42, 0.0, 0.42, 0.84)], 0.022, 0.046, "gold")
    # Alev levhası
    z = 2.130
    fire = [(0.0, 0.0), (0.190, 0.030), (0.290, 0.150), (0.268, 0.270), (0.340, 0.430), (0.215, 0.372), (0.180, 0.530), (0.085, 0.480), (0.015, 0.780), (-0.080, 0.545), (-0.170, 0.620), (-0.195, 0.430), (-0.330, 0.470), (-0.268, 0.290), (-0.290, 0.140), (-0.190, 0.030)]
    for size, deep, color, kind, shade in ((1.24, 0.012, "iron", "gilt", tone(0.26, 0.40)), (1.00, 0.022, "gold", "gilt", tone(0.26, 0.48)), (0.70, 0.030, "flame", "flame", lambda v, t, way: 0.24 + 0.34 * min(max((v.z - z) / 0.5, 0), 1))):
        d.relief(moved(fire, 0, z + 0.052 * (1.24 - size) * 2, size), deep, color, kind, edge=0.008, tones=shade)
    # Pençe menteşeler
    for zz in (2.560 if not d.wide else 2.700, 1.420):
        d.hinge(zz)
        d.bar(moved([(-h + 0.02, -0.066), (-0.52 * h, -0.046), (-0.52 * h, 0.046), (-h + 0.02, 0.066)], 0, zz), 0.016, "iron", "gilt", lift=0.06)
        for lean in (0.50, 0.0, -0.50):
            root = (-0.540 * h, zz + 0.050 * lean)
            tip = (root[0] + 0.250 * h * cos(lean * 0.7), root[1] + 0.170 * lean)
            bend = (root[0] + 0.130 * h, root[1] + 0.120 * lean)
            d.add(wire([(root[0], FRONT - 0.014, root[1]), (bend[0], FRONT - 0.030, bend[1]), (tip[0], FRONT - 0.006, tip[1])], [0.034, 0.028, 0.004], 5, 1), "gold", "gilt", lift=0.0)
        d.studs([(-0.86 * h, zz), (-0.66 * h, zz)], 0.020, 0.016, "gold")
    _claw_pull(d, 0.660 * h, HAND + 0.120)


def _claw_pull(d, x, z):
    """Pullu levhadan çıkan pençe, kocaman halkayı kavrar."""
    d.bar(moved([(0.0, 0.190), (0.082, 0.140), (0.100, 0.020), (0.066, -0.075), (0.0, -0.110), (-0.066, -0.075), (-0.100, 0.020), (-0.082, 0.140)], x, z), 0.016, "iron", "gilt", edge=0.012, lift=0.08)
    d.add(orb((0.062, 0.040, 0.066), (x, FRONT - 0.018, z + 0.050), 8, 4), "gold_dark", "gilt", lift=0.02)
    for lean in (-1, 0, 1):
        foot = x + lean * 0.046
        d.add(wire([(x + lean * 0.030, FRONT - 0.034, z + 0.046), (foot, FRONT - 0.058, z - 0.004), (foot + lean * 0.008, FRONT - 0.054, z - 0.052), (foot + lean * 0.004, FRONT - 0.026, z - 0.084)], [0.024, 0.022, 0.016, 0.003], 5, 1), "gold", "gilt", lift=0.02)
    d.studs([(x, z + 0.150)], 0.020, 0.016, "gold")
    d.add(ring(0.118, 0.0165, (x, FRONT - 0.036, z - 0.140), 12, (HALF - 0.08, 0, 0), 4), "iron", "gilt", lift=0.24)


# --- Parçalar ---

DOORS = {"cat": cat, "goose": goose, "gears": gears, "bat": bat, "lyre": lyre, "helm": helm, "frost": frost, "abacus": abacus, "flasks": flasks, "flames": flames}


def door(name, wide):
    p = Piece(f"door_{name}" + ("_wide" if wide else ""), origin=(-0.875 if wide else -1.0, 0, 0), smooth=34)
    DOORS[name](Leaf(p, wide))
    return finish([p], floor=False, reach=0.16)


CATALOG = {"decor": {}}
for _name in DOORS:
    CATALOG["decor"] |= {f"door_{_name}": lambda n=_name: door(n, False), f"door_{_name}_wide": lambda n=_name: door(n, True)}
