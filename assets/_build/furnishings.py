"""Her şatoda duran büyük mobilyalar: kitaplık, mutfak tezgâhı, ocak, şömine, uyuyan zırh, ayaklı şamdan.

Ganimet değildirler: demir, taş ve ahşaptandır, yaldızları donuktur. Dış ölçüleri, üstüne eşya konan yüzeyleri ve alev
yerleri eskisi gibidir; seviye masası (level_kit.gd), ışıklar ve ses bunlara güvenir.
"""
import random
from math import cos, pi, sin

from gilding import HALF, Piece, Vector, band, box, curve, cylinder, finish, joined, leaf, orb, placed, ring, slab, spiral, tube, turned, wire
from hideaways import _column, _inset, cloth
from shelf_friends import apple, book_house, fern, ghost, hourglass, map_basket, mouse_head, nightcap, owl_bookend, reading_mouse, ship, snow_globe, teddy
from talking_doors import Skin

BOOKS = ("red", "blue_dark", "teal", "cream", "purple", "orange", "green", "red_dark", "blue")


def _book(p, x, z, thick, tall, deep, color, lean=0.0, y=-0.010, bands=2, mark=None):
    """Rafta sırtı öne bakan kitap; `x` sol alt köşesidir, `lean` kadar sağa yatar."""
    put = lambda shape: placed(shape, (x, y, z), (0, lean, 0))
    front = -deep / 2
    arc = [(thick / 2 - cos(a) * thick / 2, front - sin(a) * thick * 0.30) for a in (pi * k / 4 for k in range(5))]
    outline = arc + [(thick, front + 0.012), (0, front + 0.012)]
    spine = ([Vector((a, b, h)) for h in (0, tall) for a, b in outline], [list(range(7))[::-1], list(range(7, 14))] + [[i, (i + 1) % 7, (i + 1) % 7 + 7, i + 7] for i in range(7)])
    board = lambda at: box((0.005, deep - 0.010, tall), (at, 0.005, tall / 2), 0)
    p.add(put(joined([spine, board(0.0032), board(thick - 0.0032)])), color, "matte", lift=0.02)
    p.add(put(box((thick - 0.008, deep - 0.024, tall - 0.014), (thick / 2, 0.004, tall / 2 - 0.001), 0)), "cream", "matte", lift=-0.04)
    stripes = []
    for h in ((0.18, 0.80) if bands == 2 else (0.14, 0.24, 0.78) if bands == 3 else ()):
        rim = [(a, b - 0.0022) for a, b in arc]
        stripes.append(([Vector((a, b, tall * h + e)) for e in (-0.007, 0.007) for a, b in rim], [[i, i + 1, i + 6, i + 5] for i in range(4)]))
    if stripes:
        p.add(put(joined(stripes)), "gold_dark" if color != "cream" else "red", "matte", lift=0.12)
    if mark:
        p.add(put(slab([(thick / 2 + cos(a) * thick * 0.26, tall * 0.52 + sin(a) * thick * 0.26) for a in (HALF + 2 * pi * k / mark for k in range(mark))], 0.004, (0, front - thick * 0.30 - 0.001, 0))), "gold_dark" if color != "cream" else "red", "matte", lift=0.14)


def _books(p, dice, z, start, stop, lean_last=True, order=None):
    """start ile stop arası dolu kitap sırası; sonuncusu öncekine yaslanır. `order` verilirse renkler o sırayla değişir."""
    x, k = start, dice.randrange(len(BOOKS))
    while True:
        thick, tall = dice.uniform(0.040, 0.074), dice.uniform(0.265, 0.375)
        last = x + thick * 2 + 0.075 > stop
        k += dice.choice((1, 2, 4))
        lean = -0.21 if last and lean_last else 0.0
        color = order[min(int((x - start) / (stop - start) * len(order)), len(order) - 1)] if order else BOOKS[k % len(BOOKS)]
        _book(p, x + (0.375 * 0.205 if lean else 0), z + (0.0 if lean else 0), thick, 0.315 if lean else tall, dice.uniform(0.235, 0.265), color, lean, bands=dice.choice((0, 2, 2, 3)), mark=dice.choice((None, None, 5, 4, 14)))
        x += thick + 0.0025
        if last:
            break


def _flat_books(p, dice, at, colors):
    """Yatık duran kitap yığını; üstünün yüksekliğini döndürür."""
    x, y, z = at
    for color in colors:
        thick, long, deep, turn = dice.uniform(0.040, 0.058), dice.uniform(0.270, 0.310), dice.uniform(0.200, 0.225), dice.uniform(-0.12, 0.12)
        put = lambda shape: placed(shape, (x, y, z), (0, 0, turn))
        for h in (0.003, thick - 0.003):
            p.add(put(box((long, deep, 0.006), (0, 0, h), 0)), color, "matte", lift=0.04)
        p.add(put(tube([(-long / 2, -deep / 2 + 0.002, thick / 2), (long / 2, -deep / 2 + 0.002, thick / 2)], thick / 2 - 0.0005, 8, 1.0)), color, "matte", lift=0.0)
        p.add(put(box((long - 0.014, deep - 0.012, thick - 0.012), (0, 0.004, thick / 2), 0)), "cream", "matte", lift=-0.04)
        for u in (-0.32, 0.32):
            p.add(put(ring(thick / 2 + 0.0010, 0.0022, (u * long, -deep / 2 + 0.002, thick / 2), 10, (0, HALF, 0), 4)), "gold_dark", "matte", lift=0.12)
        z += thick + 0.0005
    return z


def bookcase_tall(name="bookcase_tall", fill=None, seed=12):
    """Raf yükseklikleri: 0,10 / 0,60 / 1,10 / 1,60 / 2,10 / 2,60 m, üstü 2,95 m. 1,10 ve 2,60 rafları ganimet için boştur."""
    p, dice = Piece(name, smooth=40), random.Random(seed)
    # Ayak ve gövde
    p.add(box((1.660, 0.460, 0.052), (0, 0, 0.026), 0.012), "wood_dark", "matte")
    p.add(box((1.630, 0.440, 0.030), (0, 0, 0.066), 0.010), "wood", "matte", lift=0.06)
    for s in (1, -1):
        p.add(box((0.056, 0.396, 2.790), (s * 0.772, 0.004, 1.470), 0.006), "wood", "matte", lift=-0.05)
        for z, h in ((0.590, 0.900), (1.480, 0.700), (2.330, 0.820)):
            _inset(p, (0.300, h), (s * 0.803, 0.010, z), s * HALF, 0.012)
        _column(p, s * 0.767, -0.196, 0.080, 2.850, 0.0300)
    for k in range(6):  # arka tahtalar
        p.add(box((0.246, 0.026, 2.780), (-0.620 + 0.248 * k, 0.188, 1.470), 0.005), "wood_dark", "matte", lift=0.04 + 0.05 * (k % 2))
    for z in (0.080, 0.580, 1.080, 1.580, 2.080, 2.580):  # raflar, kenarında yuvarlak çıta
        p.add(box((1.490, 0.360, 0.036), (0, 0.000, z + 0.002), 0.004), "wood", "matte", lift=0.0)
        p.add(tube([(-0.744, -0.184, z), (0.744, -0.184, z)], 0.0155, 8), "wood_dark", "matte", lift=0.16)
    # Taç: diş sırası, korniş, ortasında baykuş
    p.add(box((1.560, 0.400, 0.030), (0, 0, 2.870), 0.006), "wood_dark", "matte", lift=0.04)
    p.add(joined([box((0.034, 0.014, 0.022), (-0.714 + 0.084 * k, -0.202, 2.868), 0.003) for k in range(18)]), "wood_light", "matte", lift=-0.02)
    p.add(box((1.660, 0.460, 0.030), (0, 0, 2.898), 0.010), "wood", "matte", lift=0.06)
    p.add(box((1.720, 0.500, 0.040), (0, 0, 2.930), 0.014), "wood_dark", "matte", lift=0.08)
    (fill or _worm_shelves)(p, dice)
    return finish([p], (1.720, 2.950, 0.500), reach=0.20)


def _worm_shelves(p, dice):
    """Kitap kurdu, kaktüs ve rulo haritalar."""
    _books(p, dice, 0.100, -0.715, 0.430)
    _books(p, dice, 0.600, -0.715, 0.130)
    _books(p, dice, 1.600, -0.300, 0.715)
    _books(p, dice, 2.100, -0.715, 0.330)
    # Boş köşeler: yatık kitaplar, saksıda kaktüs, rulo haritalar
    _flat_books(p, dice, (0.585, -0.010, 0.100), ("teal", "red", "blue_dark", "cream", "purple"))
    top = _flat_books(p, dice, (0.480, -0.010, 0.600), ("orange", "blue", "green"))
    _bookworm(p, (0.480, -0.045, top))
    _cactus(p, (-0.540, -0.020, 1.600))
    for x, z, y, a, color in ((0.450, 2.133, 0.02, 0.04, "cream"), (0.520, 2.133, -0.01, -0.05, "cream"), (0.484, 2.190, 0.0, 0.02, "yellow")):
        p.add(placed(turned([(0.020, -0.130), (0.032, -0.130), (0.032, 0.130), (0.020, 0.130), (0.018, 0.110)], 14), (x + 0.03, y, z), (HALF, 0, a)), color, "matte", lift=0.02)
        p.add(placed(ring(0.0330, 0.0042, (0, 0, 0.0), 14, tube_sides=5), (x + 0.03, y, z), (HALF, 0, a)), "red", "matte", lift=0.08)


def _mouse_shelves(p, dice):
    """Kitapta oturan fare, renk sırasına dizilmiş kitaplar, kar küresi, sarkan sarmaşık."""
    map_basket(p, dice, (-0.510, -0.015, 0.100))
    _books(p, dice, 0.100, -0.300, 0.715)
    _books(p, dice, 0.600, -0.715, 0.090)
    book_house(p, (0.330, 0.010, 0.600))
    reading_mouse(p, (0.555, -0.050, 0.600), -0.35)
    _books(p, dice, 1.600, -0.715, 0.330, order=("red_dark", "red", "orange", "yellow", "green", "teal", "blue", "blue_dark", "purple", "pink"))
    snow_globe(p, (0.535, -0.030, 1.600))
    owl_bookend(p, (-0.640, -0.020, 2.100))
    _books(p, dice, 2.100, -0.572, 0.240)
    fern(p, dice, (0.500, -0.010, 2.100))


def _ghost_shelves(p, dice):
    """Kitapların arasından el sallayan hayalet, yelkenli, kum saati, elma."""
    top = _flat_books(p, dice, (-0.560, -0.010, 0.100), ("purple", "green", "red", "blue"))
    apple(p, (-0.545, -0.030, top))
    _books(p, dice, 0.100, -0.370, 0.715)
    _books(p, dice, 0.600, -0.715, 0.220)
    ship(p, (0.495, -0.030, 0.600))
    _books(p, dice, 1.600, -0.715, -0.170)
    ghost(p, (-0.060, -0.030, 1.600))
    _books(p, dice, 1.600, 0.085, 0.715)
    hourglass(p, (-0.630, -0.020, 2.100))
    _books(p, dice, 2.100, -0.540, 0.300)
    _flat_books(p, dice, (0.545, -0.010, 2.100), ("blue_dark", "cream", "orange"))


def _bookworm(p, at):
    """Gözlüklü kitap kurdu, en üstteki kitabın üstünde."""
    x, y, z = at
    spine = [(x + 0.105, y + 0.010, z + 0.024), (x + 0.062, y + 0.004, z + 0.052), (x + 0.018, y, z + 0.026), (x - 0.028, y - 0.004, z + 0.028), (x - 0.050, y - 0.010, z + 0.068), (x - 0.046, y - 0.022, z + 0.108)]
    path = curve(spine, 2)
    for k, q in enumerate(path):
        r = 0.0245 * (0.72 + 0.28 * sin(pi * min((k + 2) / len(path), 1.0)))
        p.add(orb((r * 1.08,) * 3, q, 8, 5), "green", "matte", lift=0.12 if k % 2 else -0.02)
    head = Vector((x - 0.046, y - 0.030, z + 0.122))
    p.add(orb((0.034, 0.031, 0.032), head, 14, 9), "green", "matte", lift=0.08)
    for s in (1, -1):
        eye = head + Vector((s * 0.0140, -0.0270, 0.006))
        p.add(orb((0.0105, 0.0060, 0.0115), eye, 10, 6), "white", "glaze", lift=0.12)
        p.add(orb((0.0045, 0.0030, 0.0055), eye + Vector((0, -0.0050, -0.001)), 7, 4), "black", "glaze", lift=-0.2)
        p.add(ring(0.0138, 0.0018, eye + Vector((0, -0.0030, 0)), 14, (HALF, 0, 0), 5), "red_dark", "glaze", lift=0.05)
        p.add(wire([head + Vector((s * 0.012, 0, 0.028)), head + Vector((s * 0.018, -0.004, 0.046)), head + Vector((s * 0.026, -0.010, 0.054))], [0.0026, 0.0022, 0.0020], 5, 2), "green", "matte", lift=-0.08)
        p.add(orb(0.0052, head + Vector((s * 0.026, -0.010, 0.055)), 7, 4), "yellow", "matte", lift=0.08)
        p.add(orb((0.0060, 0.0022, 0.0040), head + Vector((s * 0.0210, -0.0245, -0.0085)), 7, 4), "pink", "matte", lift=0.05)
    p.add(wire([head + Vector((-0.0075, -0.0300, -0.0125)), head + Vector((0, -0.0312, -0.0165)), head + Vector((0.0075, -0.0300, -0.0125))], 0.0016, 5, 3), "black", "matte", lift=-0.1)


def _cactus(p, at):
    x, y, z = at
    p.add(turned([(0.046, 0), (0.050, 0.004), (0.064, 0.074), (0.071, 0.076), (0.072, 0.096), (0.062, 0.097), (0.058, 0.086), (0, 0.086)], 18, at), "orange", "matte", lift=-0.04)
    p.add(turned([(0.036, 0.080), (0.048, 0.110), (0.050, 0.170), (0.040, 0.215), (0.020, 0.236), (0, 0.240)], 30, at, lobes=10, wave=lambda a, r, h, k: (r * (1 - 0.10 * abs(sin(5 * a))), h)), "green", "matte", lift=0.02)
    for s, h, long in ((1, 0.135, 0.062), (-1, 0.155, 0.046)):
        p.add(wire([(x + s * 0.040, y, z + h), (x + s * 0.074, y, z + h + 0.004), (x + s * 0.082, y, z + h + long)], [0.017, 0.020, 0.017], 9, 3), "green", "matte", lift=0.06)
        p.add(orb(0.0175, (x + s * 0.082, y, z + h + long), 9, 6), "green", "matte", lift=0.08)
    for k in range(5):
        a = 2 * pi * k / 5
        p.add(orb((0.0115, 0.0115, 0.0070), (x + cos(a) * 0.0135, y + sin(a) * 0.0135, z + 0.243), 7, 4), "pink", "matte", lift=0.06)
    p.add(orb(0.0085, (x, y, z + 0.249), 7, 4), "yellow", "matte", lift=0.1)


# --- Mutfak ---

def _heart(r, n=16):
    out = []
    for k in range(n):
        a = 2 * pi * k / n
        out.append((r * sin(a) ** 3 * 0.95, r * (0.82 * cos(a) - 0.32 * cos(2 * a) - 0.13 * cos(3 * a) - 0.05 * cos(4 * a))))
    return out[::-1]


def kitchen_counter(name="kitchen_counter", mouse=False):
    """Üç kapaklı tezgâh; üstü 0,94 m'de düzdür. Bir çekmecesi aralıktır, bir kapağında havlu asılıdır.
    `mouse`: orta kapağını fare kemirmiştir, havlusu öteki kapaktadır."""
    p, ajar, hung = Piece(name, smooth=40), 2 if mouse else 1, -0.602 if mouse else 0.602
    p.add(box((1.840, 0.540, 0.090), (0, 0.010, 0.045), 0.006), "wood_dark", "matte", lift=-0.06)
    p.add(box((1.880, 0.590, 0.770), (0, 0.010, 0.470), 0.008), "wood", "matte")
    p.add(box((1.910, 0.620, 0.034), (0, 0.004, 0.100), 0.010), "wood_dark", "matte", lift=0.08)
    for s in (1, -1):
        _column(p, s * 0.918, -0.288, 0.116, 0.852, 0.0300)
        _inset(p, (0.440, 0.660), (s * 0.941, 0.030, 0.480), s * HALF, 0.012)
    # Taş tezgâh: yuvarlak burunlu, altında ince silme
    p.add(box((1.950, 0.672, 0.022), (0, 0, 0.864), 0.008), "stone", lift=-0.06, kind="matte")
    nose = [(-0.360, 0.884), (-0.360, 0.926), (-0.346, 0.940), (0.360, 0.940), (0.360, 0.875), (-0.346, 0.875)]
    p.add(([Vector((x, y, z)) for x in (-1.0, 1.0) for y, z in nose], [list(range(6)), list(range(6, 12))[::-1]] + [[i, i + 6, (i + 1) % 6 + 6, (i + 1) % 6] for i in range(6)]), "stone", "matte", lift=0.12)
    front = -0.2850
    for i in range(3):
        x = (i - 1) * 0.602
        # Kapak: çıta çerçeve, kabartma pano, ortasında kalp oyuk
        p.add(box((0.548, 0.026, 0.478), (x, front - 0.010, 0.372), 0.007), "wood_light", "matte", lift=-0.02)
        _inset(p, (0.440, 0.370), (x, front - 0.0250, 0.372), 0, 0.013, "wood_light", 0.04)
        rim = [Vector((x + a, front - 0.0352, 0.375 + b)) for a, b in _heart(0.050, 22)]
        p.add(slab(_heart(0.048, 22), 0.004, (x, front - 0.0338, 0.375)), "wood_dark", "matte", lift=-0.24)
        p.add(tube(rim, 0.0050, 6, closed=True), "wood", "matte", lift=0.14)
        knob = Vector((x + (0.245 if i < 2 else -0.245), front - 0.024, 0.470))
        p.add(placed(turned([(0.0190, 0), (0.0200, 0.004), (0.0080, 0.007), (0.0070, 0.016), (0.0160, 0.022), (0.0175, 0.029), (0.0100, 0.036), (0, 0.037)], 12), knob, (HALF, 0, 0)), "steel", lift=0.04)
        for z in (0.210, 0.535):  # menteşeler
            p.add(turned([(0.0075, -0.026), (0.0100, -0.022), (0.0100, 0.022), (0.0075, 0.026)], 8, (x + (-0.272 if i < 2 else 0.272), front - 0.024, z)), "iron", lift=0.10)
        # Çekmece, kepçe kulplu
        out = 0.036 if i == ajar else 0.0
        if out:
            p.add(box((0.500, 0.020, 0.140), (x, front - 0.0015, 0.732), 0), "black", "matte", lift=-0.1)
            p.add(box((0.480, 0.060, 0.100), (x, front - 0.020, 0.708), 0.003), "wood", "matte", lift=-0.10)
        p.add(box((0.548, 0.026, 0.172), (x, front - 0.010 - out, 0.728), 0.008), "wood_light", "matte", lift=0.0)
        p.add(tube([(x + a, front - 0.0235 - out, 0.728 + b) for a, b in ((-0.246, -0.062), (0.246, -0.062), (0.246, 0.062), (-0.246, 0.062))], 0.0040, 4, closed=True), "wood", "matte", lift=0.10)
        cup = [(sin(a) * 0.046, cos(a) * 0.030) for a in (-HALF + pi * k / 10 for k in range(11))]
        verts = [Vector((x + a * q, front - 0.022 - out - w, 0.716 + b * q)) for q, w in ((1.0, 0.0), (0.94, 0.012), (0.62, 0.022), (0.0, 0.025)) for a, b in cup]
        p.add((verts, [[r * 11 + k, r * 11 + k + 1, r * 11 + k + 12, r * 11 + k + 11] for r in range(3) for k in range(10)]), "steel", lift=0.04)
    if mouse:
        _gnawed_hole(p, front - 0.0350)
    # Havlu: çubuğundan sarkar, şeritli
    for x in (hung - 0.140, hung + 0.140):
        p.add(turned([(0.012, 0), (0.012, 0.004), (0.006, 0.006), (0.006, 0.040), (0, 0.042)], 9, (x, front - 0.022, 0.628), (HALF, 0, 0)), "steel", lift=0.05)
    p.add(cylinder(0.0065, 0.320, (hung - 0.160, -0.340, 0.628), 9, (0, HALF, 0)), "steel", lift=0.10)
    rows = []
    for t, (dy, z) in enumerate(((0.012, 0.590), (0.0095, 0.625), (0.0, 0.6395), (-0.0095, 0.628), (-0.012, 0.560), (-0.011, 0.470), (-0.012, 0.385), (-0.011, 0.300))):
        rows.append([(hung + u * (0.090 + 0.004 * max(t - 3, 0) / 4), -0.340 + dy - (0.0035 * sin(u * 7.5 + 0.6) * max(t - 3, 0) / 4), z + (0.004 * cos(u * 6) if t == 7 else 0)) for u in (-1 + 2 * k / 12 for k in range(13))])
    towel = cloth(rows, (0, 0.0040, 0))
    p.add(towel, "white", "matte", lift=0.10)
    for a, b, t0, t1 in ((5, 6, 0.10, 0.34), (5, 6, 0.48, 0.60), (6, 7, 0.30, 0.52)):
        strip = [[Vector(rows[a][k]).lerp(Vector(rows[b][k]), t) + Vector((0, -0.0014, 0)) for k in range(13)] for t in (t0, t1)]
        p.add(cloth(strip, (0, 0.0012, 0)), "blue" if mouse else "red", "matte", lift=0.06)
    return finish([p], (2.0, 0.940, 0.720), reach=0.14)


def _gnawed_hole(p, front):
    """Orta kapağın dibinde kemirilmiş delik; fare başını uzatmış, patisinde peynir."""
    x, z = 0.090, 0.148
    edge = [(cos(a) * (0.062 + 0.006 * sin(7 * a + 1)), max(sin(a), 0) * (0.088 + 0.008 * sin(9 * a))) for a in (pi * k / 14 for k in range(15))]
    p.add(slab([(a, b) for a, b in edge[::-1]], 0.004, (x, front - 0.001, z)), "black", "matte", lift=-0.2)
    p.add(tube([(x + a, front - 0.003, z + b) for a, b in edge], 0.0060, 6), "wood_light", "matte", lift=0.16)
    mouse_head(p, (x - 0.004, front - 0.006, z + 0.040), -0.30, 0.05)
    for s in (1, -1):
        p.add(orb((0.0095, 0.0110, 0.0070), (x - 0.004 + s * 0.030, front - 0.014, z + 0.006), 8, 5), "pink", "matte", lift=0.04)
    wedge = [(x + 0.030, z - 0.002), (x + 0.084, z - 0.002), (x + 0.084, z + 0.026)]
    p.add(slab([(a, b) for a, b in wedge], 0.026, (0, front - 0.018, 0)), "yellow", "matte", lift=0.06)
    for a, b, r in ((0.066, 0.006, 0.0050), (0.077, 0.014, 0.0040)):
        p.add(orb((r, 0.0015, r), (x + a, front - 0.0312, z + b), 8, 4), "orange", "matte", lift=0.0)


def kitchen_stove():
    """Uykulu suratlı döküm ocak: gözleri hava kapakları, ağzı ateşin göründüğü ızgaradır. Üstü 0,95 m."""
    p = Piece("kitchen_stove", smooth=42)
    for sx in (1, -1):
        for sy in (1, -1):  # aslan pençesi ayaklar
            x, y = sx * 0.520, sy * 0.310
            p.add(wire([(x - sx * 0.030, y - sy * 0.020, 0.150), (x + sx * 0.012, y + sy * 0.008, 0.100), (x - sx * 0.004, y, 0.050), (x + sx * 0.010, y + sy * 0.006, 0.026)], [0.052, 0.040, 0.026, 0.032], 9, 3), "iron", lift=0.06)
            for k in (-1, 0, 1):
                p.add(orb((0.017, 0.024, 0.017), (x + sx * 0.010 + k * 0.021, y - 0.030 + 0.006 * abs(k), 0.017), 8, 5), "iron", lift=0.12)
    p.add(box((1.170, 0.770, 0.700), (0, 0, 0.480), 0.040), "black", "glaze", lift=0.16)
    p.add(box((1.210, 0.810, 0.050), (0, 0, 0.142), 0.018), "iron", lift=0.02)
    p.add(box((1.210, 0.810, 0.036), (0, 0, 0.848), 0.014), "iron", lift=0.02)
    for s in (1, -1):  # yanlarda kabartma yıldız
        p.add(placed(ring(0.200, 0.010, (0, 0, 0), 28, (0, HALF, 0), 6), (s * 0.586, 0.020, 0.490)), "iron", lift=0.10)
        for k in range(8):
            a = 2 * pi * k / 8
            p.add(placed(leaf(0.150, 0.056, 0.012), (s * 0.584, 0.020, 0.490), (0, a, s * HALF)), "iron", lift=0.06)
        p.add(orb((0.012, 0.034, 0.034), (s * 0.590, 0.020, 0.490), 12, 6), "steel", lift=0.05)
    # Üst sac, kenarında nikel çıta; iki pişirme gözü
    p.add(box((1.250, 0.850, 0.060), (0, 0, 0.920), 0.012), "iron", lift=-0.04)
    rim = [(sx * (0.6265 - dx), sy * (0.4265 - dy), 0.918) for sx, sy, way in ((1, 1, 0), (-1, 1, 1), (-1, -1, 0), (1, -1, 1)) for dx, dy in (((0, 0.040), (0.012, 0.012), (0.040, 0)) if not way else ((0.040, 0), (0.012, 0.012), (0, 0.040)))]
    p.add(tube(rim, 0.0135, 8, closed=True), "steel", lift=0.10)
    for s in (1, -1):
        p.add(turned([(0.178, 0.944), (0.178, 0.953), (0.168, 0.956), (0.164, 0.952), (0.118, 0.952), (0.115, 0.956), (0.108, 0.956), (0.105, 0.952), (0.052, 0.952), (0.049, 0.956), (0, 0.956)], 30, (s * 0.300, -0.050, 0)), "black", "gilt", lift=0.02)
        p.add(ring(0.180, 0.0060, (s * 0.300, -0.050, 0.951), 30, tube_sides=6), "steel", lift=0.06)
        p.add(box((0.034, 0.012, 0.005), (s * 0.300, -0.050, 0.9565), 0.001), "black", "matte", lift=-0.2)
    # Fırın kapağı: ızgaralı gülüş
    x0, y0 = -0.180, -0.385
    door = [(-0.325, 0.205), (0.325, 0.205), (0.325, 0.610), (0.290, 0.700), (0.200, 0.762), (0.0, 0.786), (-0.200, 0.762), (-0.290, 0.700), (-0.325, 0.610)]
    p.add(slab(door, 0.034, (x0, y0 - 0.004, 0)), "iron", lift=0.02)
    p.add(tube([(x0 + a * 0.968, y0 - 0.0215, 0.480 + (b - 0.480) * 0.965) for a, b in door], 0.0095, 6, closed=True), "steel", lift=0.06)
    low = [(cos(a) * 0.225, sin(a) * 0.165) for a in (pi + pi * k / 14 for k in range(15))]
    grin = low + [(0.205, 0.024), (0.100, 0.006), (0, 0.000), (-0.100, 0.006), (-0.205, 0.024)]
    mouth = [(a, 0.455 + b) for a, b in grin]
    glow = lambda v, t, way: 0.46 - 1.1 * abs(v.x - x0) - 1.2 * max(v.z - 0.370, 0)
    p.add(slab(mouth, 0.006, (x0, y0 - 0.0225, 0)), "flame", "flame", tones=glow)
    p.add(tube([(x0 + a, y0 - 0.026, b) for a, b in mouth], 0.0135, 7, closed=True), "iron", lift=0.12)
    for k in range(-4, 5):  # ızgara: dişler
        a = k * 0.046
        bottom = 0.455 - 0.165 * (max(1 - (a / 0.225) ** 2, 0)) ** 0.5
        p.add(tube([(x0 + a, y0 - 0.030, bottom + 0.004), (x0 + a, y0 - 0.032, 0.452 + 0.6 * a * a)], 0.0072, 6), "iron", lift=0.10)
    for s in (1, -1):  # göz: yarı kapalı hava kapağı
        eye = Vector((x0 + s * 0.128, y0 - 0.0215, 0.602))
        p.add(band([(0.0600, 0.0), (0.0710, 0.0), (0.0720, 0.006), (0.0650, 0.013), (0.0590, 0.010)], 26, eye, (HALF, 0, 0)), "steel", lift=0.06)
        p.add(placed(turned([(0.0600, 0.006), (0, 0.006)], 26), eye, (HALF, 0, 0)), "flame", "flame", tones=lambda v, t, way: 0.44)
        p.add(placed(turned([(0.0260, 0.0062), (0.0240, 0.0115), (0, 0.0130)], 16), eye + Vector((-s * 0.004, 0, -0.022)), (HALF, 0, 0)), "black", "glaze", lift=-0.2)
        lid = [(cos(a) * 0.0600, sin(a) * 0.0600) for a in (pi * k / 14 for k in range(15))]
        lid = [(a, b if b > 0.004 else 0.004) for a, b in lid]
        p.add(slab(lid, 0.010, eye + Vector((0, -0.0110, 0))), "iron", lift=0.06)
        p.add(tube([(eye.x - 0.0610, eye.y - 0.0150, eye.z + 0.002), (eye.x, eye.y - 0.0172, eye.z - 0.0045), (eye.x + 0.0610, eye.y - 0.0150, eye.z + 0.002)], 0.0052, 6), "steel", lift=0.0)
    p.add(orb((0.026, 0.024, 0.020), (x0, y0 - 0.026, 0.520), 14, 8), "steel", lift=0.08)  # burun: kapağın topuzu
    for z in (0.300, 0.600):  # menteşeler
        p.add(turned([(0.012, -0.042), (0.017, -0.036), (0.017, 0.036), (0.012, 0.042)], 9, (x0 - 0.336, y0 - 0.014, z)), "steel", lift=0.0)
    # Sağda kül çekmecesi ve odun kapağı
    for z, h, name in ((0.655, 0.170, "yakacak"), (0.430, 0.200, "hava"), (0.250, 0.100, "kül")):
        p.add(box((0.300, 0.026, h), (0.360, -0.388, z), 0.010), "iron", lift=0.04)
        p.add(tube([(0.360 + a, -0.4025, z + b) for a, b in ((-0.134, -h / 2 + 0.018), (0.134, -h / 2 + 0.018), (0.134, h / 2 - 0.018), (-0.134, h / 2 - 0.018))], 0.0048, 5, closed=True), "iron", lift=0.14)
        if name == "hava":
            p.add(joined([box((0.016, 0.006, 0.090), (0.360 + 0.040 * k, -0.4030, z), 0.002) for k in range(-2, 3)]), "flame", "flame", tones=lambda v, t, way: 0.26)
        else:
            p.add(placed(turned([(0.0190, 0), (0.0200, 0.004), (0.0080, 0.008), (0.0075, 0.018), (0.0170, 0.026), (0.0180, 0.034), (0.0100, 0.041), (0, 0.042)], 12), (0.360, -0.401, z), (HALF, 0, 0)), "steel", lift=0.06)
    # Önde tutamak çubuğu
    for x in (-0.560, 0.0, 0.560):
        p.add(tube([(x, -0.418, 0.905), (x, -0.446, 0.893), (x, -0.452, 0.870)], [0.012, 0.011, 0.012], 7), "steel", lift=0.0)
        p.add(ring(0.0145, 0.0060, (x, -0.4510, 0.868), 12, (0, HALF, 0), 6), "steel", lift=0.06)
    p.add(cylinder(0.0090, 1.190, (-0.595, -0.4510, 0.868), 10, (0, HALF, 0)), "steel", lift=0.12)
    for s in (1, -1):
        p.add(orb(0.0155, (s * 0.600, -0.4510, 0.868), 10, 6), "steel", lift=0.10)
    # Boru: ek yerleri bilezikli, damper kollu
    at = (0.380, 0.240, 0)
    p.add(turned([(0.150, 0.946), (0.156, 0.954), (0.134, 0.978), (0.120, 0.990)], 22, at), "iron", lift=0.10)
    p.add(turned([(0.116, 0.950), (0.116, 2.940)], 22, at), "black", "gilt", lift=0.10)
    for z in (1.480, 2.080, 2.660):
        p.add(turned([(0.117, z - 0.028), (0.128, z - 0.024), (0.124, z), (0.128, z + 0.024), (0.117, z + 0.028)], 22, at), "iron", lift=0.10)
    p.add(joined([orb(0.0055, (at[0] - 0.040, at[1] - 0.112, 1.06 + 0.075 * k), 6, 3) for k in range(5)]), "iron", lift=0.24)
    p.add(cylinder(0.0070, 0.310, (at[0] - 0.155, at[1], 1.300), 8, (0, HALF, 0)), "steel")
    p.add(wire([(at[0] - 0.155, at[1], 1.300), (at[0] - 0.168, at[1] - 0.004, 1.290), (at[0] - 0.172, at[1] - 0.006, 1.235)], [0.0075, 0.0080, 0.0110], 8, 3), "steel", lift=0.08)
    return finish([p], (1.280, 2.940, 0.930), reach=0.16)


# --- Şömine ---

def _block(p, dice, at, size, color="stone", rough=0.010, bevel=0.022):
    """Elde yontulmuş taş: ölçüsü ve tonu hafifçe oynar."""
    j = lambda: dice.uniform(-rough, rough) * 0.5
    p.add(box((size[0] + j(), size[1] + j(), size[2] - 0.004), (at[0], at[1] + j(), at[2]), bevel, (j() * 0.8, j() * 0.8, j() * 0.8)), color, "matte", lift=dice.uniform(-0.36, -0.12))


def _flame(at, r, tall, sway, turn, sides=9):
    """Kıvrılan alev dili."""
    rows = [(0.0, 0.0), (0.72, 0.05), (1.0, 0.20), (0.90, 0.38), (0.62, 0.58), (0.34, 0.78), (0.12, 0.93), (0.0, 1.0)]
    verts, faces = turned([(a * r, b * tall) for a, b in rows], sides, squash=(1.0, 0.72))
    out = []
    for v in verts:
        t = v.z / tall
        out.append(Vector((v.x + sway * sin(t * 4.2) * t, v.y + 0.3 * sway * sin(t * 3.1 + 1), v.z)))
    return placed((out, faces), at, (0, 0, turn))


def fireplace():
    """Taş şömine; rafı 1,67 m'de düzdür. Alevler `fire` parçasıdır."""
    p, dice = Piece("fireplace", smooth=36), random.Random(5)
    # Ocağın içi: isli arka, taş taban
    p.add(box((1.300, 0.060, 1.310), (0, 0.262, 0.675), 0), "black", "matte", lift=-0.10)
    for k in range(4):
        p.add(box((0.288, 0.560, 0.052), (-0.4365 + 0.291 * k, 0.010, 0.030), 0.008), "stone", "matte", lift=-0.22 + 0.05 * (k % 2))
    for s in (1, -1):
        x = s * 0.800
        p.add(box((0.380, 0.570, 1.130), (x, 0.015, 0.640), 0), "stone", "matte", lift=-0.50)   # derz
        for k in range(4):  # ayaklar: taş sıraları
            z = 0.245 + 0.262 * k
            if k % 2:
                _block(p, dice, (x, 0, z), (0.408, 0.606, 0.262))
            else:
                _block(p, dice, (x - 0.103, 0, z), (0.202, 0.606, 0.262))
                _block(p, dice, (x + 0.103, 0, z), (0.202, 0.606, 0.262))
        p.add(box((0.480, 0.660, 0.090), (x, 0, 0.045), 0.020), "stone", "matte", lift=-0.22)
        p.add(box((0.440, 0.632, 0.034), (x, 0, 0.106), 0.012), "stone", "matte", lift=-0.12)
        p.add(box((0.440, 0.632, 0.034), (x, 0, 1.162), 0.012), "stone", "matte", lift=-0.12)
        p.add(box((0.480, 0.660, 0.056), (x, 0, 1.206), 0.018), "stone", "matte", lift=-0.14)
        p.add(box((0.380, 0.520, 0.340), (x, 0.030, 1.400), 0), "stone", "matte", lift=-0.50)
        _block(p, dice, (x + s * 0.005, 0.030, 1.319), (0.396, 0.546, 0.164))
        _block(p, dice, (x + s * 0.005, 0.030, 1.483), (0.396, 0.546, 0.164))
        # Rafı taşıyan kıvrımlı payanda
        side = curve([(-0.300, 0, 1.560), (-0.372, 0, 1.555), (-0.384, 0, 1.490), (-0.340, 0, 1.420), (-0.332, 0, 1.340), (-0.350, 0, 1.270), (-0.300, 0, 1.235)], 4)
        side = [(v.x, v.z) for v in side]
        n = len(side)
        verts = [Vector((x + w, a, b)) for w in (-0.105, 0.105) for a, b in side]
        p.add((verts, [list(range(n)), list(range(n, 2 * n))[::-1]] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]), "stone", "matte", lift=-0.12)
        for w in (-0.1075, 0.1075):
            p.add(wire(spiral((x + w, -0.335, 1.495), -HALF, -1, 0.040, 0.008, 1.2, 10, "yz"), [0.0105, 0.009, 0.006], 6, 1), "stone", "matte", lift=-0.02)
        p.add(placed(leaf(0.170, 0.110, 0.022, bend=0.012), (x, -0.352, 1.425), (pi, 0, 0)), "stone", "matte", lift=0.0)
    # Basık kemer: kama taşları, ortasında kilit taşı
    p.add(box((1.180, 0.520, 0.330), (0, 0.030, 1.400), 0), "stone", "matte", lift=-0.50)
    n = 7
    for k in range(n):
        a0, a1 = (-0.600 + 1.200 * k / n, -0.600 + 1.200 * (k + 1) / n)
        low = lambda a: 1.180 + 0.075 * (1 - (a / 0.600) ** 2)
        key = k == n // 2
        g, top, y = 0.005, 1.566, -0.330 if key else -0.300
        lean = 0.10
        q = [(a0 + g, low(a0)), (a1 - g, low(a1)), (a1 - g + a1 * lean, top), (a0 + g + a0 * lean, top)]
        q = [(min(max(a, -0.625), 0.625), b) for a, b in q]
        p.add(slab([(a, b) for a, b in q], 0.560, (0, y + 0.280, 0)), "stone", "matte", lift=-0.10 if key else -0.44 + 0.05 * abs(k - n // 2) + dice.uniform(-0.04, 0.04))   # ortası isli
        if key:
            p.add(slab([((a - (a0 + a1) / 2) * 0.62 + (a0 + a1) / 2, (b - 1.41) * 0.62 + 1.415) for a, b in q], 0.020, (0, y - 0.004, 0)), "stone", "matte", lift=0.02)
    # Raf: kalın meşe kiriş
    p.add(box((2.200, 0.690, 0.034), (0, 0, 1.584), 0.012), "wood", "matte", lift=0.02)
    p.add(box((2.350, 0.780, 0.070), (0, 0, 1.635), 0.018), "wood_dark", "matte", lift=0.10)
    for s in (1, -1):  # kirişin ucundaki demir kuşak
        p.add(box((0.050, 0.792, 0.076), (s * 1.060, 0, 1.6345), 0.010), "iron", lift=0.0)
        p.add(joined([orb((0.011, 0.006, 0.011), (s * 1.060, -0.397, z), 8, 5) for z in (1.618, 1.652)]), "iron", lift=0.20)
    # Baca: daralan taş sıraları
    low, high = 1.670, 3.930
    width = lambda z: 1.460 - 0.420 * (z - low) / (high - low)
    deep = lambda z: 0.590 - 0.165 * (z - low) / (high - low)
    rows = 9
    for k in range(rows):
        z0, z1 = low + (high - low) * k / rows, low + (high - low) * (k + 1) / rows
        z, w, d = (z0 + z1) / 2, width((z0 + z1) / 2), deep((z0 + z1) / 2)
        p.add(box((w - 0.030, d - 0.030, z1 - z0 + 0.002), (0, 0, z), 0), "stone", "matte", lift=-0.50)
        cuts = [0.0, 0.36, 0.70, 1.0] if k % 2 else [0.0, 0.20, 0.52, 0.82, 1.0]
        for a, b in zip(cuts, cuts[1:]):
            _block(p, dice, (-w / 2 + w * (a + b) / 2, 0, z), (w * (b - a) - 0.006, d, z1 - z0), rough=0.012)
    p.add(box((width(high) + 0.090, deep(high) + 0.080, 0.065), (0, 0, 3.9625), 0.018), "stone", "matte", lift=-0.12)
    # Arma: çapraz iki maşa ve alev
    shield = curve([(-0.220, 0, 2.560), (0, 0, 2.590), (0.220, 0, 2.560), (0.235, 0, 2.380), (0.170, 0, 2.200), (0, 0, 2.070), (-0.170, 0, 2.200), (-0.235, 0, 2.380)], 3, True)
    flat = [(v.x, v.z) for v in shield]
    y = -deep(2.33) / 2 - 0.018
    p.add(slab(flat, 0.050, (0, y, 0)), "red_dark", "glaze", lift=0.10)
    p.add(tube([(a, y - 0.026, b) for a, b in flat], 0.0170, 8, closed=True), "iron", lift=0.10)
    for s in (1, -1):
        p.add(tube([(-s * 0.125, y - 0.032, 2.225), (s * 0.125, y - 0.032, 2.475)], 0.0095, 7), "iron", lift=0.16)
        p.add(ring(0.024, 0.0070, (s * 0.142, y - 0.032, 2.492), 12, (HALF, 0, 0), 6), "iron", lift=0.16)
        p.add(tube([(-s * 0.125, y - 0.032, 2.225), (-s * 0.150, y - 0.032, 2.215), (-s * 0.158, y - 0.032, 2.190)], [0.0095, 0.0085, 0.0050], 6), "iron", lift=0.16)
    tongue = curve([(0, 0, 2.475), (0.040, 0, 2.400), (0.078, 0, 2.340), (0.060, 0, 2.265), (0, 0, 2.240), (-0.060, 0, 2.265), (-0.072, 0, 2.335), (-0.032, 0, 2.372), (-0.022, 0, 2.420)], 3, True)
    p.add(slab([(v.x, v.z) for v in tongue], 0.022, (0, y - 0.040, 0)), "gold_dark", "matte", lift=0.10)
    # Demir ayaklık, kütükler, kor
    for s in (1, -1):
        p.add(tube([(s * 0.330, -0.235, 0.060), (s * 0.330, -0.235, 0.340)], 0.0155, 8), "iron", lift=0.10)
        p.add(orb(0.034, (s * 0.330, -0.235, 0.366), 12, 8), "iron", lift=0.14)
        p.add(tube([(s * 0.400, -0.250, 0.066), (s * 0.365, -0.240, 0.110), (s * 0.330, -0.235, 0.125), (s * 0.295, -0.240, 0.110), (s * 0.260, -0.250, 0.066)], 0.0125, 7), "iron", lift=0.10)
        p.add(tube([(s * 0.330, -0.235, 0.125), (s * 0.330, 0.180, 0.125)], 0.0125, 7), "iron", lift=0.04)
    for x, y0, z, a, r, long in ((0.0, -0.120, 0.190, 0.05, 0.062, 0.780), (0.02, 0.060, 0.192, -0.06, 0.066, 0.760), (-0.02, -0.030, 0.300, 0.22, 0.060, 0.660)):
        bark = turned([(r * 0.86, 0), (r, 0.012), (r * 0.96, long * 0.5), (r, long - 0.012), (r * 0.86, long)], 14, wave=lambda b, rr, h, k: (rr * (1 + 0.05 * sin(5 * b + 2 * k)), h))
        spot = (x - cos(a) * long / 2, y0 - sin(a) * long / 2, z)
        p.add(placed(bark, spot, (0, HALF, a)), "wood_dark", "matte", lift=-0.04)
        for h in (-0.0015, long + 0.0015):
            for rr, tone in ((0.80, 0.62), (0.52, 0.44), (0.26, 0.60)):
                p.add(placed(turned([(r * rr, 0), (0, 0)], 14), Vector(spot) + Vector((cos(a), sin(a), 0)) * (h + (0.0008 if h > 0 else -0.0008) * (1 - rr) * 4), (0, HALF, a)), "wood_light", "matte", tones=lambda v, t, way, tone=tone: tone)
    embers = [orb((dice.uniform(0.018, 0.034),) * 2 + (0.016,), (dice.uniform(-0.34, 0.34), dice.uniform(-0.17, 0.15), 0.064 + 0.010 * dice.random()), 7, 4) for _ in range(26)]
    p.add(joined(embers[::2]), "flame", "flame", tones=lambda v, t, way: 0.10 + 0.9 * max(v.z - 0.060, 0) * 8)
    p.add(joined(embers[1::2]), "black", "matte", lift=0.04)
    fire = Piece("fire", (0, 0, 0.280), smooth=70)
    heat = lambda v, t, way: min(max(0.62 - 0.95 * (v.z - 0.250), 0.02), 0.66)
    for x, y0, r, tall, sway, turn in ((0.0, 0.050, 0.150, 0.640, 0.055, 0.3), (-0.200, 0.040, 0.105, 0.430, -0.045, -0.4), (0.205, 0.045, 0.112, 0.470, 0.040, 0.7), (0.085, -0.060, 0.080, 0.330, -0.035, 0.2), (-0.100, -0.070, 0.085, 0.360, 0.040, 1.0), (-0.300, -0.010, 0.060, 0.230, 0.02, 0.0), (0.305, -0.020, 0.062, 0.250, -0.02, 0.4)):
        fire.add(_flame((x, y0, 0.250), r, tall, sway, turn), "flame", "flame", tones=heat)
    return finish([p, fire], (2.350, 3.995, 0.790), reach=0.18)


# --- Ayaklı şamdan ---

def candelabra_floor():
    """1,60 m'lik burma ayaklı şamdan. Alevler ayrı parçadır, gizlenirse söner."""
    p, f = Piece("candelabra_floor", smooth=55), Piece("flames", smooth=70)
    for k in range(3):  # üç kıvrık ayak
        a = 2 * pi * k / 3 - HALF
        put = lambda shape: placed(shape, rot=(0, 0, a))
        p.add(put(wire([(0.010, 0, 0.250), (0.060, 0, 0.215), (0.105, 0, 0.120), (0.150, 0, 0.048), (0.205, 0, 0.030), (0.232, 0, 0.052), (0.212, 0, 0.074), (0.192, 0, 0.060)], [0.016, 0.018, 0.018, 0.016, 0.016, 0.014, 0.011, 0.008], 8, 4)), "iron", lift=-0.10)
        p.add(put(orb((0.026, 0.024, 0.012), (0.172, 0, 0.012), 10, 6)), "iron", lift=-0.04)
    p.add(turned([(0.012, 0.180), (0.032, 0.196), (0.020, 0.214), (0.026, 0.240), (0.040, 0.256), (0.026, 0.276), (0.016, 0.290)], 16), "iron", lift=-0.04)
    n = 26
    for turn in range(2):  # burma gövde: iki demir birbirine dolanır
        path = [(cos(a) * 0.0135, sin(a) * 0.0135, 0.285 + 0.425 * k / n) for k in range(n + 1) for a in (2 * pi * 2.4 * k / n + pi * turn,)]
        p.add(tube(path, 0.0135, 7), "iron", lift=-0.10)
    p.add(turned([(0.014, 0.700), (0.030, 0.710), (0.046, 0.735), (0.046, 0.748), (0.028, 0.772), (0.014, 0.782)], 16), "iron", lift=-0.04)
    p.add(turned([(0.0165, 0.775), (0.0150, 1.140), (0.0240, 1.156), (0.0360, 1.176), (0.0240, 1.196), (0.0150, 1.214), (0.0150, 1.290), (0.0280, 1.306), (0.0200, 1.330), (0.0260, 1.352), (0.0100, 1.380), (0, 1.396)], 16), "iron", lift=-0.08)
    dice = random.Random(3)
    for k in range(5):
        a = 2 * pi * k / 5
        x, y = cos(a) * 0.270, sin(a) * 0.270
        put = lambda shape: placed(shape, rot=(0, 0, a))
        p.add(put(wire([(0.018, 0, 1.180), (0.080, 0, 1.120), (0.165, 0, 1.115), (0.245, 0, 1.165), (0.270, 0, 1.240), (0.270, 0, 1.322)], [0.013, 0.013, 0.012, 0.012, 0.011, 0.010], 7, 4)), "iron", lift=-0.10)
        p.add(put(wire(spiral((0.098, 0, 1.168), -HALF, -1, 0.040, 0.010, 1.15, 10), [0.0090, 0.0080, 0.0055], 6, 1)), "iron", lift=-0.06)
        p.add(turned([(0.010, 1.300), (0.018, 1.312), (0.050, 1.322), (0.056, 1.332), (0.052, 1.336), (0.030, 1.330), (0.026, 1.334), (0.028, 1.352), (0.022, 1.356)], 18, (x, y, 0)), "iron", lift=-0.04)
        top = 1.505
        p.add(turned([(0.0240, 1.345), (0.0235, top - 0.030), (0.0250, top - 0.010), (0.0225, top), (0.0120, top - 0.007), (0, top - 0.008)], 14, (x, y, 0), wave=lambda b, r, z, j: (r, z - (0.006 * sin(b * 2 + k) if j in (2, 3) else 0))), "cream", "matte", lift=0.14)
        for j in range(3):  # akan mum
            b = dice.uniform(0, 2 * pi)
            long = dice.uniform(0.030, 0.095)
            p.add(wire([(x + cos(b) * 0.0215, y + sin(b) * 0.0215, top - 0.006), (x + cos(b) * 0.0255, y + sin(b) * 0.0255, top - 0.020), (x + cos(b) * 0.0250, y + sin(b) * 0.0250, top - long)], [0.0060, 0.0062, 0.0072], 6, 2), "cream", "matte", lift=0.18)
            p.add(orb((0.0075, 0.0075, 0.0095), (x + cos(b) * 0.0250, y + sin(b) * 0.0250, top - long), 6, 4), "cream", "matte", lift=0.18)
        p.add(cylinder(0.0022, 0.020, (x, y, top - 0.010), 5), "black", "matte", lift=-0.1)
        f.add(_flame((x, y, 1.512), 0.0185, 0.083, 0.003, a, 8), "flame", "flame", tones=lambda v, t, way: min(max(0.86 - 7.5 * (v.z - 1.515), 0.12), 0.90))
    return finish([p, f], (0.600, 1.595, 0.600), reach=0.10)


# --- Uyuyan zırh ---

def _great_sword(p, y):
    """Ucu kaideye dayalı iki elli kılıç."""
    edge = [(-0.034, 0.915), (-0.030, 0.240), (0, 0.122), (0.030, 0.240), (0.034, 0.915)]
    for side in (1, -1):
        verts = [Vector((a, y, b)) for a, b in edge] + [Vector((0, y - side * 0.010, h)) for h in (0.915, 0.240)]
        faces = [[0, 1, 6, 5], [1, 2, 6], [2, 3, 6], [3, 4, 5, 6]]
        p.add((verts, faces if side > 0 else [f[::-1] for f in faces]), "steel", lift=0.06)
    p.add(wire([(-0.165, y, 0.905), (-0.140, y, 0.938), (0, y, 0.925), (0.140, y, 0.938), (0.165, y, 0.905)], [0.010, 0.015, 0.018, 0.015, 0.010], 8, 3), "iron", lift=0.10)
    for s in (1, -1):
        p.add(orb(0.0190, (s * 0.166, y, 0.898), 10, 7), "iron", lift=0.16)
    p.add(cylinder(0.0170, 0.150, (0, y, 0.930), 10), "leather", "matte", lift=0.0)
    p.add(tube([(cos(a) * 0.0175, y + sin(a) * 0.0175, 0.945 + 0.115 * a / (2 * pi * 6)) for a in (2 * pi * k / 7 for k in range(43))], 0.0048, 4), "leather", "matte", lift=0.14)


def _sleepy_helmet(plume=True):
    """Siperliği kapalı miğfer: göz yarıkları kapanmış göz gibi aşağı kıvrılır. Boynu başlangıç noktasındadır.
    `plume` yoksa sorgucun yerinde gece takkesi vardır."""
    p = Piece("helmet", smooth=52)
    shell = [(0.118, -0.012), (0.126, 0.010), (0.128, 0.040), (0.146, 0.085), (0.156, 0.150), (0.154, 0.215), (0.138, 0.275), (0.104, 0.322), (0.054, 0.348), (0, 0.354)]
    p.add(turned(shell, 30, squash=(0.96, 1.04)), "steel", lift=-0.08)
    p.add(band([(0.112, -0.030), (0.140, -0.032), (0.143, -0.014), (0.132, 0.004), (0.118, 0.000)], 28), "iron", lift=0.06)
    if plume:
        p.add(tube([(0, -sin(a) * 0.162, 0.172 + cos(a) * 0.184) for a in (-1.25 + 2.55 * k / 14 for k in range(15))], [0.004] + [0.0110] * 13 + [0.004], 7), "iron", lift=0.04)

    def face(a, z, out=0.0):
        """Öne kabaran siperliğin yüzeyi."""
        t = min(max((z - 0.040) / 0.200, 0.0), 1.0)
        r = 0.148 + 0.020 * sin(pi * t) + 0.052 * cos(min(abs(a) * 1.15, HALF)) ** 1.6 * sin(pi * (0.10 + 0.72 * t)) + out
        return Vector((sin(a) * r * 0.98, -cos(a) * r, z))

    rows, cols, half = 7, 19, 1.36
    front = [[face(half * (2 * k / (cols - 1) - 1) * (1 - 0.12 * abs(2 * j / (rows - 1) - 1) ** 2), 0.040 + 0.200 * j / (rows - 1)) for k in range(cols)] for j in range(rows)]
    p.add(cloth(front[::-1], (0, 0.022, 0)), "steel", lift=0.02)
    for row in (front[0], front[-1]):
        p.add(tube([v + Vector((0, -0.002, 0)) for v in row], 0.0070, 6), "iron", lift=0.06)
    for s in (1, -1):
        lid = [face(s * (0.145 + 0.38 * k / 10), 0.186 - 0.022 * sin(pi * k / 10), 0.002) for k in range(11)]
        p.add(tube(lid, [0.004] + [0.0095] * 9 + [0.004], 7), "black", "matte", lift=-0.2)
        for k in (2, 5, 8):  # kirpik
            p.add(tube([lid[k], lid[k] + Vector((s * 0.003 * (k - 4), -0.004, -0.021))], [0.0050, 0.0028], 5), "black", "matte", lift=-0.2)
        brow = [face(s * (0.120 + 0.43 * k / 8), 0.216 + 0.008 * sin(pi * k / 8), 0.002) for k in range(9)]
        p.add(tube(brow, [0.004] + [0.0075] * 7 + [0.004], 6), "iron", lift=0.10)
        for j, z in enumerate((0.118, 0.098, 0.078)):
            for k in range(3 - j // 2):
                p.add(orb((0.0068, 0.0040, 0.0068), face(s * (0.16 + 0.135 * k + 0.06 * (j % 2)), z, 0.0008), 8, 4), "black", "matte", lift=-0.2)
        p.add(placed(turned([(0.030, 0), (0.032, 0.006), (0.024, 0.013), (0.012, 0.016), (0, 0.018)], 16), (s * 0.150, -0.020, 0.152), (0, s * HALF, 0)), "iron", lift=0.10)
    # Horlayan ağız: küçük yuvarlak delik
    mouth = face(0, 0.092, 0.001)
    p.add(orb((0.0165, 0.0060, 0.0145), mouth, 14, 6), "black", "matte", lift=-0.2)
    p.add(ring(0.0185, 0.0040, mouth + Vector((0, -0.001, 0)), 16, (HALF, 0, 0), 6, (1, 0.9)), "iron", lift=0.12)
    if not plume:
        nightcap(p, (0.0, 0.036, 0.262), (-0.24, 0, 0))
        return finish([p], floor=False, reach=0.07)[0]
    # Solmuş, yana sarkan sorguç
    p.add(turned([(0.018, 0), (0.024, 0.008), (0.016, 0.018), (0.020, 0.028), (0.012, 0.036)], 14, (0, 0.012, 0.345)), "iron", lift=0.06)
    for side, long in ((0.0, 1.0), (0.030, 0.86), (-0.026, 0.90)):
        spine = curve([(side * 0.1, 0.012, 0.372), (side * 0.5 + 0.010, 0.030, 0.418), (side + 0.050, 0.075, 0.428), (side * 1.3 + 0.120, 0.130, 0.372 * long), (side * 1.5 + 0.165, 0.160, 0.262 * long), (side * 1.4 + 0.170, 0.160, 0.170 * long)], 3)
        n = len(spine)
        radii = [0.012 + 0.030 * sin(pi * min((i + 0.6) / n, 1)) ** 0.7 * (1.0 + 0.16 * (-1) ** i) for i in range(n)]
        p.add(tube(spine, radii[:-1] + [0.006], 8, 0.52), "red_dark", "matte", lift=0.10 - abs(side) * 1.5)
    return finish([p], floor=False, reach=0.07)[0]


def _sparrow(p, at, turn=0.0):
    """Omuzlukta uyuyan, tüylerini kabartmış serçe."""
    put = lambda shape: placed(shape, at, (0, 0, turn))
    p.add(put(orb((0.046, 0.054, 0.046), (0, 0, 0.044), 14, 10)), "leather", "matte", lift=0.06)
    p.add(put(orb((0.036, 0.034, 0.036), (0, -0.026, 0.040), 12, 8)), "cream", "matte", lift=0.0)
    p.add(put(orb((0.034, 0.034, 0.031), (0, -0.022, 0.094), 14, 9)), "leather", "matte", lift=0.10)
    p.add(put(placed(turned([(0.0085, 0), (0.0045, 0.010), (0, 0.017)], 8), (0, -0.053, 0.090), (HALF + 0.25, 0, 0))), "orange", "matte", lift=0.06)
    for s in (1, -1):
        p.add(put(orb((0.012, 0.008, 0.010), (s * 0.0185, -0.0465, 0.087), 9, 6)), "cream", "matte", lift=0.10)
        p.add(put(wire([(s * 0.0085, -0.0520, 0.1005), (s * 0.0135, -0.0525, 0.0965), (s * 0.0190, -0.0490, 0.1005)], 0.0019, 5, 3)), "black", "matte", lift=-0.2)
        p.add(put(placed(leaf(0.062, 0.040, 0.012, bend=0.006), (s * 0.043, -0.012, 0.062), (pi - 0.75, 0, s * (HALF - 0.25)))), "leather", "matte", lift=-0.08)
        p.add(put(wire([(s * 0.014, -0.020, 0.010), (s * 0.015, -0.030, 0.003), (s * 0.016, -0.042, 0.001)], 0.0030, 5, 2)), "orange", "matte", lift=0.0)
    p.add(put(placed(leaf(0.070, 0.034, 0.010), (0, 0.040, 0.040), (-1.95, 0, 0))), "leather", "matte", lift=-0.10)


def armor_stand(name="armor_stand", dreamer=False):
    """Mızrağına yaslanıp uyuyakalmış nöbetçi zırh: omzunda serçe uyur. Ganimet olan suit_of_armor'dan demir rengiyle ayrılır.
    `dreamer`: kılıcına dayanmış, miğferine gece takkesi geçirmiştir; dibinde oyuncak ayısı oturur."""
    p, coat = Piece(name, smooth=48), "blue_dark" if dreamer else "red_dark"
    p.add(box((0.700, 0.550, 0.066), (0, 0, 0.033), 0.014), "wood_dark", "matte")
    p.add(box((0.660, 0.512, 0.034), (0, 0, 0.081), 0.010), "wood", "matte", lift=0.02)
    p.add(box((0.630, 0.482, 0.024), (0, 0, 0.108), 0.008), "wood_dark", "matte", lift=0.08)
    p.add(slab([(-0.090, 0.018), (0.090, 0.018), (0.100, 0.034), (0.090, 0.050), (-0.090, 0.050), (-0.100, 0.034)], 0.008, (0, -0.2755, 0)), "iron", lift=0.10)
    shell, trim = "steel", "iron"
    for s in (1, -1):
        x = s * 0.132
        for k in range(4):  # katmanlı ayakkabı
            p.add(orb((0.074 - 0.008 * k, 0.082 - 0.006 * k, 0.062 - 0.010 * k), (x + s * 0.005 * k, -0.014 - 0.048 * k, 0.154 - 0.006 * k), 12, 7), shell, lift=-0.10 + 0.05 * (k % 2))
        p.add(box((0.124, 0.270, 0.016), (x + s * 0.010, -0.078, 0.127), 0.006), trim, lift=-0.10)
        p.add(turned([(0.058, 0.160), (0.066, 0.190), (0.080, 0.300), (0.088, 0.400), (0.078, 0.500), (0.070, 0.540)], 16, (x, 0, 0), squash=(1, 1.05)), shell, lift=-0.08)
        p.add(tube([(x, -0.080, 0.215), (x, -0.094, 0.360), (x, -0.092, 0.430), (x, -0.078, 0.525)], [0.004, 0.0085, 0.0085, 0.004], 6), shell, lift=0.06)
        for z, rr in ((0.186, 0.0700), (0.532, 0.0760)):
            p.add(ring(rr, 0.0080, (x, 0, z), 16, tube_sides=6, squash=(1, 1.05)), trim, lift=0.0)
        p.add(turned([(0.070, 0.625), (0.080, 0.680), (0.092, 0.790), (0.086, 0.900)], 16, (x * 0.97, 0, 0)), shell, lift=-0.10)
        p.add(orb((0.084, 0.088, 0.078), (x, -0.012, 0.582), 16, 10), shell, lift=-0.02)
        for z in (0.548, 0.620):
            p.add(ring(0.0785, 0.0075, (x, -0.004, z), 16, tube_sides=6), trim, lift=0.0)
        p.add(placed(turned([(0.030, 0), (0.032, 0.007), (0.018, 0.015), (0, 0.018)], 14), (x, -0.097, 0.584), (HALF, 0, 0)), trim, lift=0.06)
        p.add(placed(leaf(0.070, 0.050, 0.010), (x + s * 0.078, -0.010, 0.560), (0, 0, s * HALF)), trim, lift=0.04)
    # Zincir örgü etek, kemer, göbekli gövde
    mail = [(0.150, 0.780), (0.232, 0.786), (0.236, 0.815), (0.222, 0.900), (0.206, 0.975), (0.150, 0.980)]
    p.add(turned(mail, 54, squash=(1, 0.80), wave=lambda a, rr, z, k: (rr * (1 + (0.030 * cos(9 * a) if 0 < k < 4 else 0)), z + (0.012 * cos(9 * a) if k in (0, 1) else 0))), trim, lift=-0.10)
    for k in range(4):
        z = 0.824 + 0.040 * k
        rr = 0.2335 - 0.0065 * k
        p.add(joined([placed(ring(0.0150, 0.0034, (0, 0, 0), 7, tube_sides=3), (cos(a) * rr * (1 + 0.030 * cos(9 * a)) * 1.004, sin(a) * rr * 0.80 * (1 + 0.030 * cos(9 * a)) * 1.004, z), (HALF, 0, a + HALF)) for a in (2 * pi * (j + 0.5 * (k % 2)) / 32 for j in range(32)) if sin(a) < 0.30]), trim, lift=0.12)
    torso = turned([(0.190, 0.960), (0.212, 0.968), (0.222, 1.010), (0.250, 1.110), (0.262, 1.210), (0.256, 1.310), (0.232, 1.400), (0.176, 1.466), (0.112, 1.490)], 34, squash=(1, 0.80))
    p.add(torso, shell, lift=-0.08)
    p.add(turned([(0.190, 0.952), (0.2190, 0.954), (0.2260, 0.972), (0.2280, 1.000), (0.2220, 1.012), (0.190, 1.014)], 34, squash=(1, 0.815)), "leather", "matte", lift=0.0)
    p.add(tube([(a, -0.1905, 0.983 + b) for a, b in ((-0.030, -0.026), (0.030, -0.026), (0.030, 0.026), (-0.030, 0.026))], 0.0060, 6, closed=True), trim, lift=0.14)
    p.add(cylinder(0.0045, 0.052, (0.004, -0.1935, 0.957), 6), trim, lift=0.14)
    # Önlük: solmuş kırmızı kumaş, üstünde uyuyan ay
    on, rows = Skin(torso), []
    for t in (k / 15 for k in range(16)):
        z, row = 1.440 - 0.777 * t, []
        for u in (-1 + 2 * i / 12 for i in range(13)):
            x = u * (0.100 + 0.017 * t)
            y = on.at(x, z, 0.009).y if z > 1.03 else -0.200 - 0.010 * min((1.03 - z) / 0.15, 1) + 0.030 * u * u - 0.007 * sin(u * 6 + 0.8) * max(t - 0.60, 0) / 0.40
            row.append((x, y, z))
        rows.append(row)
    p.add(cloth(rows, (0, 0.006, 0)), coat, "matte", lift=0.12)
    for i in (0, 12):
        p.add(tube([Vector(row[i]) + Vector((0, 0.002, 0)) for row in rows], 0.0050, 6), "cream", "matte", lift=-0.12)
    p.add(tube([Vector(q) + Vector((0, 0.002, 0)) for q in rows[-1]], 0.0062, 6), "cream", "matte", lift=-0.12)
    moon = [(cos(a) * 0.056, sin(a) * 0.056) for a in (0.956 + (2 * pi - 1.912) * k / 16 for k in range(17))]
    moon += [(0.026 + cos(a) * 0.046, sin(a) * 0.046) for a in (2 * pi - 1.442 - (2 * pi - 2.884) * k / 12 for k in range(1, 12))]
    p.add(slab(moon, 0.012, (-0.004, on.at(0, 1.235).y - 0.013, 1.235)), "cream", "matte", lift=-0.06)
    p.add(turned([(0.104, 1.470), (0.134, 1.478), (0.126, 1.504), (0.110, 1.526)], 24, squash=(1, 0.94)), trim, lift=0.0)
    # Omuzluklar ve kollar; sağ el mızrakta, sol el sarkar
    pole = Vector((0.262, -0.205, 0))
    for s in (1, -1):
        for k, (rr, z, out) in enumerate(((0.126, 1.322, 0.330), (0.142, 1.360, 0.308), (0.158, 1.400, 0.276))):
            put = lambda shape, z=z, out=out: placed(shape, (s * out, 0, z), (0, s * 0.42, 0))
            cap = [(rr * 0.99, 0.012), (rr * 0.87, 0.062), (rr * 0.58, 0.102), (0, 0.118)] if k == 2 else [(rr * 0.97, 0.014), (rr * 0.80, 0.030)]  # alttakiler yalnızca şerit
            p.add(put(turned([(rr, -0.012)] + cap, 20)), shell, lift=-0.08 + 0.05 * (k % 2))
            p.add(put(ring(rr, 0.0080, (0, 0, -0.008), 20, tube_sides=6)), trim, lift=0.02)
        elbow = Vector((s * 0.372, -0.030 if s > 0 or dreamer else 0.0, 1.110))
        hand = Vector((pole.x + 0.020, pole.y + 0.052, 1.165)) if s > 0 else Vector((-0.385, -0.060, 0.860))
        if dreamer:
            hand = Vector((s * 0.058, -0.262 + 0.012 * s, 1.090 + 0.022 * s))
        p.add(wire([(s * 0.345, 0, 1.335), (s * 0.366, -0.006, 1.230), tuple(elbow)], [0.066, 0.062, 0.056], 12, 3), trim, lift=-0.08)
        p.add(orb((0.072, 0.074, 0.070), elbow, 14, 9), shell, lift=0.0)
        p.add(wire([tuple(elbow), tuple(elbow.lerp(hand, 0.5) + Vector((s * 0.008, -0.012, 0))), tuple(hand)], [0.050, 0.058, 0.044], 12, 3), shell, lift=-0.08)
        way = (hand - elbow).normalized().to_track_quat("Z", "Y").to_euler()
        spot = elbow.lerp(hand, 0.60)
        p.add(placed(turned([(0.044, 0), (0.074, 0.004), (0.066, 0.046), (0.048, 0.072)], 18), spot, tuple(way)), trim, lift=0.0)
        if dreamer:  # iki el kabzanın topuzunda üst üste
            p.add(orb((0.050, 0.040, 0.034), hand + Vector((-s * 0.016, -0.006, 0)), 12, 8), trim, lift=0.0)
            for k in range(4):
                a = hand + Vector((-s * 0.030, -0.030 + 0.017 * k, 0.012))
                p.add(wire([a, a + Vector((-s * 0.030, -0.004, 0.004)), a + Vector((-s * 0.050, -0.006, -0.018))], [0.0140, 0.0135, 0.0105], 7, 2), trim, lift=0.04 + 0.05 * (k % 2))
        elif s > 0:
            for k in range(4):
                z = hand.z + 0.034 - 0.024 * k
                p.add(wire([(pole.x + 0.052, pole.y + 0.034, z), (pole.x + 0.044, pole.y - 0.020, z), (pole.x + 0.002, pole.y - 0.040, z), (pole.x - 0.034, pole.y - 0.018, z)], [0.0170, 0.0165, 0.0155, 0.0120], 7, 2), trim, lift=0.04 + 0.05 * (k % 2))
            p.add(orb((0.044, 0.042, 0.056), (hand.x + 0.022, hand.y - 0.010, hand.z), 12, 8), trim, lift=0.0)
        else:
            p.add(orb((0.040, 0.046, 0.050), hand + Vector((0, -0.004, -0.030)), 12, 8), trim, lift=0.0)
            for k in range(4):
                a = hand + Vector((0.010, -0.036 + 0.022 * k, -0.060))
                p.add(wire([a, a + Vector((0.006, -0.004, -0.036)), a + Vector((0.026, -0.004, -0.062))], [0.0150, 0.0145, 0.0110], 7, 2), trim, lift=0.04 + 0.05 * (k % 2))
    if dreamer:
        _great_sword(p, -0.250)
        p.take(_sleepy_helmet(False), (0.0, -0.034, 1.500), (0.30, -0.10, -0.10), 1.0)
        teddy(p, (0.245, -0.120, 0.120), 0.42)
        return finish([p], (0.880, 2.140, 0.580), reach=0.16)
    _sparrow(p, (-0.275, -0.020, 1.512), 0.45)
    # Mızrak: burma ip sarılı sap, yaprak uç, küçük flama
    p.add(cylinder(0.0200, 1.780, (pole.x, pole.y, 0.120), 12), "wood", "matte", lift=0.02)
    p.add(turned([(0.021, 0.118), (0.028, 0.124), (0.026, 0.170), (0.020, 0.176)], 12, (pole.x, pole.y, 0)), trim, lift=0.04)
    p.add(tube([(pole.x + cos(a) * 0.0205, pole.y + sin(a) * 0.0205, 1.080 + 0.170 * a / (2 * pi * 9)) for a in (2 * pi * k / 7 for k in range(64))], 0.0068, 4), "leather", "matte", lift=0.06)
    p.add(turned([(0.021, 1.846), (0.032, 1.852), (0.034, 1.866), (0.026, 1.880), (0.022, 1.910), (0.030, 1.918), (0.018, 1.930)], 14, (pole.x, pole.y, 0)), trim, lift=0.08)
    blade = [(0.020, 1.920), (0.052, 1.970), (0.046, 2.030), (0.022, 2.095), (0, 2.140), (-0.022, 2.095), (-0.046, 2.030), (-0.052, 1.970), (-0.020, 1.920)]
    for side in (1, -1):
        verts = [Vector((pole.x + a, pole.y, b)) for a, b in blade] + [Vector((pole.x, pole.y - side * 0.013, z)) for z in (1.926, 2.090)]
        n = len(blade)
        faces = [[i, i + 1, n + (0 if i in (0, 7) else 1 if 2 <= i <= 5 else 0)] for i in range(n - 1)] + [[1 + 1, n + 1, n], [n - 3, n, n + 1], [n - 1, 0, n]]
        p.add((verts, faces if side > 0 else [f[::-1] for f in faces]), shell, lift=0.08)
    flag = [[(pole.x + 0.020 + 0.150 * u, pole.y + 0.012 * sin(u * 5.0) + 0.006 * u, 1.838 - 0.105 * v * (1 - 0.72 * u) - 0.030 * u) for u in (k / 9 for k in range(10))] for v in (0, 0.33, 0.66, 1.0)]
    p.add(cloth(flag, (0, 0.005, 0)), "red_dark", "matte", lift=0.14)
    # Miğfer mızrağa doğru düşmüştür
    p.take(_sleepy_helmet(), (0.012, -0.022, 1.505), (0.17, 0.24, 0.16), 1.0)
    return finish([p], (0.880, 2.140, 0.580), reach=0.16)


# --- Avize, fener, tencere, tava ---

def _candle(p, f, at, top, dice, r=0.0245, flame=0.074, wax="cream"):
    """`at` tabağın üstündeki mum; akan mumu ve fitiliyle. Alevi f parçasına girer."""
    x, y, z = at
    p.add(turned([(r, z), (r * 0.98, top - 0.022), (r * 1.05, top - 0.008), (r * 0.94, top), (r * 0.5, top - 0.006), (0, top - 0.007)], 12, (x, y, 0)), wax, "matte", lift=0.14)
    for _ in range(3):
        b, long = dice.uniform(0, 2 * pi), dice.uniform(0.3, 0.8) * (top - z)
        side = lambda k: (x + cos(b) * r * k, y + sin(b) * r * k)
        p.add(wire([(*side(0.90), top - 0.005), (*side(1.06), top - 0.016), (*side(1.04), top - long)], [0.0050, 0.0055, 0.0066], 5, 2), wax, "matte", lift=0.18)
    p.add(cylinder(0.0020, 0.016, (x, y, top - 0.008), 5), "black", "matte", lift=-0.1)
    low = top + 0.005
    f.add(_flame((x, y, low), 0.0172, flame, 0.003, dice.uniform(0, 6), 8), "flame", "flame", tones=lambda v, t, way: min(max(0.86 - 8.5 * (v.z - low), 0.12), 0.90))


def hook_and_chain(p, drop):
    """Avizenin tavandaki kancası ve zinciri: 0,635 m iner, drop kadar da uzar."""
    p.add(turned([(0.096, 0.0), (0.100, -0.010), (0.080, -0.022), (0.052, -0.034), (0.034, -0.052), (0.012, -0.060)][::-1], 18), "iron", lift=-0.04)
    # Zincir: bir enine bir boyuna halkalar
    long = 0.560 + drop
    count = round(long / 0.076)
    for k in range(count):
        z = -0.075 - long * (k + 0.5) / count
        p.add(placed(ring(0.0300, 0.0070, (0, 0, 0), 8, (HALF, 0, 0), 4, (0.62, 1.55)), (0, 0, z), (0, 0, HALF * (k % 2))), "iron", lift=-0.02 + 0.04 * (k % 2))


def chandelier(name="chandelier", drop=0.0):
    """Ferforje avize: mazgallı halka, kıvrık kollar, cam damlalar. Başlangıç noktası tavandaki kanca, 1,05 m aşağı sarkar;
    drop: zincirin fazladan boyu. flames gizlenirse söner."""
    p, f, dice = Piece(name, smooth=50), Piece("flames", smooth=70), random.Random(9)
    down = -drop
    hook_and_chain(p, drop)
    # Göbek
    p.add(turned([(0.010, -0.630), (0.030, -0.645), (0.022, -0.662), (0.046, -0.690), (0.062, -0.722), (0.046, -0.756), (0.022, -0.780), (0.034, -0.796), (0.018, -0.815), (0.018, -0.930), (0.040, -0.950), (0.052, -0.978), (0.034, -1.008), (0.014, -1.022), (0.020, -1.036), (0, -1.055)][::-1], 18, (0, 0, down)), "iron", lift=-0.02)
    # Mazgallı halka
    rr = 0.470
    p.add(band([(rr - 0.012, -0.992), (rr + 0.012, -0.992), (rr + 0.015, -0.984), (rr + 0.012, -0.936), (rr - 0.012, -0.936)], 40, (0, 0, down)), "iron", lift=-0.06)
    for z in (-0.996, -0.936):
        p.add(band([(rr - 0.017, z - 0.007), (rr + 0.017, z - 0.007), (rr + 0.021, z), (rr + 0.017, z + 0.007), (rr - 0.017, z + 0.007), (rr - 0.021, z)], 40, (0, 0, down)), "iron", lift=0.02)
    p.add(joined([placed(box((0.018, 0.062, 0.040), (rr, 0, down - 0.910), 0.004), rot=(0, 0, 2 * pi * (k + 0.5) / 16)) for k in range(16)]), "iron", lift=0.0)
    for k in range(4):  # göbekten halkaya zincir ve kuşak
        a = 2 * pi * (k + 0.5) / 4
        start, end = Vector((cos(a) * 0.046, sin(a) * 0.046, down - 0.690)), Vector((cos(a) * rr, sin(a) * rr, down - 0.925))
        way = end - start
        n = 9
        turn = way.normalized().to_track_quat("Z", "Y")
        for j in range(n):
            loop = placed(ring(0.0190, 0.0055, (0, 0, 0), 6, (HALF, 0, 0), 3, (0.62, 1.60)), rot=(0, 0, HALF * (j % 2)))
            p.add(([turn @ v + start + way * (j + 0.5) / n for v in loop[0]], loop[1]), "iron", lift=0.0)
        p.add(tube([(cos(a) * 0.040, sin(a) * 0.040, down - 0.965), (cos(a) * rr, sin(a) * rr, down - 0.965)], 0.0110, 6), "iron", lift=-0.06)
    for k in range(8):
        a = 2 * pi * k / 8
        put = lambda shape: placed(shape, (0, 0, down), (0, 0, a))
        x, y = cos(a) * 0.620, sin(a) * 0.620
        p.add(put(wire([(rr, 0, -0.985), (rr + 0.050, 0, -1.022), (0.585, 0, -1.020), (0.622, 0, -0.990), (0.620, 0, -0.962)], [0.0120, 0.0125, 0.0120, 0.0110, 0.0100], 7, 3)), "iron", lift=-0.02)
        p.add(put(wire(spiral((rr + 0.046, 0, -0.985), -HALF, 1, 0.032, 0.008, 1.1, 9), [0.0080, 0.0070, 0.0050], 5, 1)), "iron", lift=0.0)
        p.add(turned([(0.010, -0.985), (0.020, -0.976), (0.044, -0.970), (0.0460, -0.960), (0.0420, -0.957), (0.0270, -0.962), (0.0265, -0.946), (0.0230, -0.943)], 14, (x, y, down)), "iron", lift=0.04)
        _candle(p, f, (x, y, down - 0.960), down - 0.852, dice)
        b = a + pi / 8  # iki mumun arasında cam damla
        spot = Vector((cos(b) * rr, sin(b) * rr, down - 1.000))
        p.add(orb(0.0072, spot + Vector((0, 0, -0.006)), 7, 5), "iron", lift=0.10)
        p.add(turned([(0, -0.046), (0.0100, -0.036), (0.0125, -0.028), (0.0060, -0.014), (0, -0.008)], 6, spot), "diamond", "jewel", lift=0.0)
    return finish([p, f], (1.332, 1.055 + drop, 1.332), floor=False, reach=0.10)


def lantern():
    """Ev sahibinin elindeki fener: camının içinde alev, tepesinde bacası ve kulpu. Tabanı başlangıç noktasındadır."""
    p = Piece("lantern", smooth=50)
    p.add(turned([(0.060, 0), (0.070, 0.002), (0.074, 0.008), (0.070, 0.016), (0.058, 0.022), (0.060, 0.030), (0.052, 0.034), (0, 0.034)], 20), "iron", lift=-0.04)
    p.add(band([(0.0675, 0.009), (0.0755, 0.0060), (0.0777, 0.009), (0.0755, 0.0120)], 20), "gold_dark", lift=0.06)
    # Işıyan cam ve içindeki alevin rengi
    glass = turned([(0.044, 0.034), (0.052, 0.048), (0.0560, 0.080), (0.0540, 0.115), (0.0460, 0.146), (0.040, 0.152)], 22)
    p.add(glass, "flame", "flame", tones=lambda v, t, way: 0.74 - 2.6 * abs(v.z - 0.080) - 0.05 * abs(sin(4 * v.x / 0.05)))
    for k in range(4):
        a = HALF * k + pi / 4
        x, y = cos(a), sin(a)
        p.add(tube([(x * 0.058, y * 0.058, 0.026), (x * 0.0635, y * 0.0635, 0.050), (x * 0.0645, y * 0.0645, 0.086), (x * 0.0620, y * 0.0620, 0.124), (x * 0.054, y * 0.054, 0.152)], 0.0048, 6), "iron", lift=0.0)
    for z, r in ((0.062, 0.0610), (0.112, 0.0605)):  # koruma telleri
        p.add(ring(r, 0.0023, (0, 0, z), 22, tube_sides=4), "iron", lift=0.10)
    p.add(turned([(0.050, 0.148), (0.070, 0.150), (0.074, 0.156), (0.066, 0.164), (0.050, 0.178), (0.034, 0.190), (0.030, 0.196), (0.030, 0.208), (0.038, 0.212), (0.034, 0.220), (0.016, 0.228), (0, 0.230)], 20), "iron", lift=-0.02)
    p.add(band([(0.0675, 0.1555), (0.0755, 0.1525), (0.0777, 0.1555), (0.0755, 0.1585)], 20), "gold_dark", lift=0.06)
    p.add(joined([placed(box((0.0040, 0.0075, 0.0075), (0.0295, 0, 0.202), 0), rot=(0, 0, 2 * pi * k / 8)) for k in range(8)]), "flame", "flame", tones=lambda v, t, way: 0.22)
    p.add(wire([(0.036, 0, 0.196), (0.050, 0, 0.214), (0.054, 0, 0.262), (0.034, 0, 0.300), (0, 0, 0.3125), (-0.034, 0, 0.300), (-0.054, 0, 0.262), (-0.050, 0, 0.214), (-0.036, 0, 0.196)], 0.0042, 6, 3), "iron", lift=0.06)
    p.add(turned([(0.0045, -0.026), (0.0085, -0.022), (0.0092, 0), (0.0085, 0.022), (0.0045, 0.026)], 10, (0, 0, 0.3100), (0, HALF, 0)), "wood", "matte", lift=0.06)
    return finish([p], (0.148, 0.317, 0.148), reach=0.04)


def cooking_pot():
    """Benekli mavi emaye tencerede sebze çorbası."""
    p, dice = Piece("cooking_pot", smooth=55), random.Random(4)
    body = [(0, 0), (0.128, 0), (0.150, 0.006), (0.170, 0.026), (0.176, 0.060), (0.176, 0.150), (0.172, 0.166)]
    p.add(turned(body + [(0.160, 0.164), (0.160, 0.128), (0, 0.128)], 30), "blue", "glaze", lift=-0.04)
    p.add(ring(0.1700, 0.0085, (0, 0, 0.1690), 30, tube_sides=7), "white", "glaze", lift=0.10)
    on = Skin(turned(body, 60))
    for k in range(11):  # emayenin beyaz benekleri
        a = 2 * pi * k / 11
        for z, r in ((0.052 + 0.012 * (k % 2), 0.0085), (0.100 - 0.012 * (k % 3), 0.0105)):
            p.add(placed(on.patch(0.0, z, r, r, 0.0012, n=10), rot=(0, 0, a + (pi / 11 if r > 0.009 else 0))), "white", "glaze", lift=0.14)
    for s in (1, -1):
        p.add(wire([(s * 0.168, -0.044, 0.126), (s * 0.206, -0.040, 0.132), (s * 0.224, 0, 0.134), (s * 0.206, 0.040, 0.132), (s * 0.168, 0.044, 0.126)], [0.0095, 0.0110, 0.0125, 0.0110, 0.0095], 8, 4), "white", "glaze", lift=0.08)
    p.add(turned([(0.1605, 0.139), (0.120, 0.1415), (0.060, 0.1400), (0, 0.1420)], 30), "orange", "glaze", lift=-0.02)
    for k in range(15):
        a, r = dice.uniform(0, 2 * pi), 0.135 * dice.uniform(0.1, 1.0) ** 0.5
        x, y, what = cos(a) * r, sin(a) * r, k % 3
        if what == 0:  # havuç dilimi
            p.add(placed(turned([(0.0150, 0), (0.0165, 0.004), (0.0150, 0.008), (0.0070, 0.0085), (0, 0.0085)], 12), (x, y, 0.1385), (dice.uniform(-0.3, 0.3), dice.uniform(-0.3, 0.3), 0)), "orange", "matte", lift=0.16)
        elif what == 1:  # bezelye
            p.add(orb(0.0085, (x, y, 0.1425), 9, 6), "green", "matte", lift=0.10)
        else:  # patates
            p.add(placed(box((0.026, 0.022, 0.018), (0, 0, 0), 0.005), (x, y, 0.1420), (dice.uniform(-0.4, 0.4), 0.2, a)), "cream", "matte", lift=0.08)
    p.add(joined([orb((r, r, r * 0.6), (cos(a) * 0.140, sin(a) * 0.140, 0.1405), 8, 5) for a, r in ((0.5, 0.011), (0.68, 0.007), (2.5, 0.009), (3.9, 0.012), (4.1, 0.007))]), "yellow", "glaze", lift=0.12)
    return finish([p], (0.476, 0.180, 0.360), reach=0.07)


def frying_pan():
    """Döküm tava; içinde gülen yüzlü iki yumurta."""
    p = Piece("frying_pan", smooth=55)
    p.add(turned([(0, 0), (0.112, 0), (0.122, 0.004), (0.152, 0.036), (0.155, 0.041), (0.150, 0.043), (0.144, 0.038), (0.116, 0.010), (0, 0.009)], 30), "black", "gilt", lift=0.10)
    p.add(wire([(0.146, 0, 0.034), (0.180, 0, 0.044), (0.230, 0, 0.050)], [0.0130, 0.0105, 0.0110], 8, 3), "black", "gilt", lift=0.12)
    p.add(turned([(0.0100, 0), (0.0140, 0.006), (0.0150, 0.040), (0.0165, 0.100), (0.0140, 0.134), (0.0060, 0.142), (0, 0.143)], 12, (0.224, 0, 0.050), (0, HALF - 0.06, 0)), "wood", "matte", lift=0.04)
    p.add(ring(0.0100, 0.0028, (0.374, 0, 0.0590), 12, tube_sides=5), "iron", lift=0.10)
    for x, y, turn in ((-0.046, -0.022, 0.4), (0.046, 0.030, 2.2)):
        ooze = [(cos(a) * r, sin(a) * r) for a in (2 * pi * k / 22 for k in range(22)) for r in (0.052 + 0.0055 * sin(3 * a + turn) + 0.0035 * sin(5 * a + 2 * turn),)]
        white = [Vector((x + a, y + b, 0.0098)) for a, b in ooze] + [Vector((x + a * 0.86, y + b * 0.86, 0.0135)) for a, b in ooze] + [Vector((x, y, 0.0145))]
        n = len(ooze)
        p.add((white, [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n] for i in range(n)]), "white", "glaze", lift=0.14)
        p.add(orb((0.0230, 0.0230, 0.0125), (x, y, 0.0150), 16, 8), "yellow", "glaze", lift=0.0)
        for s in (1, -1):
            p.add(orb((0.0024, 0.0024, 0.0016), (x + s * 0.0075, y + 0.0040, 0.0265), 6, 4), "black", "matte", lift=-0.2)
        p.add(wire([(x - 0.0060, y - 0.0040, 0.0268), (x, y - 0.0085, 0.0262), (x + 0.0060, y - 0.0040, 0.0268)], 0.0011, 5, 3), "black", "matte", lift=-0.2)
    return finish([p], (0.532, 0.073, 0.310), reach=0.05)


# Sonu _b ve _c olanlar ölçüsü aynı, ayrıntısı farklı eşlerdir: yan yana duranlar birbirinin aynısı olmasın diye
# visuals/pieces/piece_looks.gd şatodakilerin bir kısmına onları giydirir. Seviye planına yalnızca ilki yazılır.
CATALOG = {
    "furniture": {
        "bookcase_tall": bookcase_tall,
        "bookcase_tall_b": lambda: bookcase_tall("bookcase_tall_b", _mouse_shelves, 23),
        "bookcase_tall_c": lambda: bookcase_tall("bookcase_tall_c", _ghost_shelves, 31),
        "kitchen_counter": kitchen_counter,
        "kitchen_counter_b": lambda: kitchen_counter("kitchen_counter_b", True),
        "armor_stand_b": lambda: armor_stand("armor_stand_b", True),
        "kitchen_stove": kitchen_stove, "fireplace": fireplace, "armor_stand": armor_stand},
    "decor": {"candelabra_floor": candelabra_floor},
    "props": {"chandelier": chandelier, "chandelier_long": lambda: chandelier("chandelier_long", 4.0), "lantern": lantern, "cooking_pot": cooking_pot, "frying_pan": frying_pan},
}
