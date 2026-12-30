"""Şatoların gösterişli düzenekleri: sergi kaidesi, kristal ve buz vitrin, orkestranın gongu, gözleri oynayan tablo ile örtüsü."""
import random
from math import cos, pi, sin

from gilding import (HALF, Piece, Vector, ball, box, curve, cylinder, finish, joined, leaf, moulding, orb, placed, ring, slab,
                     spiral, tube, turned, wire)
from hideaways import cloth, quilted, tassel
from shapes import Part

EYE = 1.75  # tablonun göz hizası: PORTRAIT_EYE_MIN ile PORTRAIT_EYE_MAX'ın ortası


# --- Kaide ve vitrin ---

def _flat_frame(w, z, profile):
    """Yatay kare çerçeve: (dıştan içe uzaklık, yükseklik) kesiti."""
    return placed(moulding(w, w, profile), (0, -w / 2, z), (-HALF, 0, 0))


def _square(rows, at=(0, 0, 0)):
    """Dört köşeli torna: (yarım en, yükseklik) listesi."""
    return turned([(h * 2 ** 0.5, z) for h, z in rows], 4, at)


def _corner(k, x):
    return ((-x, -x), (x, -x), (x, x), (-x, x))[k]


def _stand(p):
    """Sergi kaidesi: ayağı 0,55 x 0,55 m, tablası y = 1."""
    p.add(_square([(0.275, 0), (0.275, 0.054), (0.268, 0.062), (0.254, 0.064), (0.252, 0.076), (0.242, 0.092), (0.222, 0.102), (0.212, 0.104), (0.212, 0.114), (0.170, 0.118)]), "stone", "matte", lift=0.04)
    p.add(_flat_frame(0.440, 0.1015, [(0, 0), (0.004, 0.012), (0.014, 0.016), (0.022, 0.010), (0.022, 0)]), "gold")
    p.add(_square([(0.174, 0.110), (0.174, 0.900)]), "marble", "matte", lift=-0.14)
    for k in range(4):
        put = lambda shape: placed(shape, (0, 0, 0), (0, 0, k * HALF))
        # Pano: yaldız çıtanın içinde mor mermer
        p.add(put(moulding(0.262, 0.690, [(0, 0), (0.002, 0.010), (0.009, 0.015), (0.018, 0.008), (0.018, 0)], (0, -0.173, 0.160))), "gold")
        p.add(put(box((0.232, 0.006, 0.660), (0, -0.1745, 0.505), 0)), "purple", "matte", lift=-0.10)
        # Defne askısı
        swag = curve([(-0.082, -0.188, 0.792), (-0.050, -0.193, 0.748), (0, -0.196, 0.730), (0.050, -0.193, 0.748), (0.082, -0.188, 0.792)], 3)
        p.add(put(tube(swag, [0.007 + 0.009 * sin(pi * i / (len(swag) - 1)) for i in range(len(swag))], 6)), "gold", lift=0.04)
        for s in (1, -1):
            p.add(put(placed(turned([(0.018, 0), (0.019, 0.006), (0.010, 0.013), (0, 0.015)], 10), (s * 0.082, -0.180, 0.795), (HALF, 0, 0))), "gold", lift=0.14)
            p.add(put(placed(leaf(0.090, 0.024, 0.010), (s * 0.084, -0.183, 0.786), (0, pi, 0))), "gold", lift=0.08)
        if k:  # öbür yüzlerde baklava
            p.add(put(slab([(0, 0.330), (0.058, 0.470), (0, 0.610), (-0.058, 0.470)], 0.012, (0, -0.180, 0))), "gold", lift=-0.04)
            p.add(put(slab([(0, 0.365), (0.043, 0.470), (0, 0.575), (-0.043, 0.470)], 0.014, (0, -0.1815, 0))), "marble", "matte", lift=0.06)
        x, y = _corner(k, 0.170)
        p.add(turned([(0.030, 0.108), (0.030, 0.128), (0.021, 0.138), (0.028, 0.152), (0.020, 0.166)], 12, (x, y, 0)), "gold", lift=0.02)
        p.add(turned([(0.021, 0.164, 0.08), (0.026, 0.186, 0.22), (0.026, 0.826, 0.22), (0.021, 0.848, 0.08)], 18, (x, y, 0), lobes=6), "marble", "matte", lift=-0.02)
        p.add(turned([(0.020, 0.846), (0.028, 0.860), (0.021, 0.874), (0.030, 0.884), (0.030, 0.904)], 12, (x, y, 0)), "gold", lift=0.02)
    # Künye
    p.add(slab([(-0.086, 0.490), (0.086, 0.490), (0.100, 0.504), (0.100, 0.566), (0.086, 0.580), (-0.086, 0.580), (-0.100, 0.566), (-0.100, 0.504)], 0.016, (0, -0.182, 0)), "gold", lift=0.05)
    for z, w in ((0.552, 0.110), (0.535, 0.140), (0.518, 0.090)):
        p.add(box((w, 0.004, 0.006), (0, -0.1905, z), 0), "gold_dark", "matte", lift=-0.30)
    for s in (1, -1):
        p.add(orb((0.006, 0.005, 0.006), (s * 0.086, -0.190, 0.535), 6, 3), "gold", lift=0.20)
    # Tabla
    p.add(_square([(0.170, 0.884), (0.194, 0.890), (0.202, 0.898), (0.205, 0.908), (0.226, 0.914), (0.242, 0.928), (0.247, 0.940), (0.252, 0.942), (0.260, 0.950), (0.260, 0.982), (0.254, 0.992), (0.244, 0.996), (0, 0.996)]), "stone", "matte", lift=0.08)
    p.add(_flat_frame(0.4185, 0.8985, [(0, 0), (0.002, 0.010), (0.010, 0.012), (0.014, 0)]), "gold", lift=0.06)
    p.add(box((0.452, 0.452, 0.012), (0, 0, 0.994), 0.003), "purple", "matte", lift=-0.30)
    p.add(_flat_frame(0.470, 0.990, [(0, 0), (0.001, 0.008), (0.005, 0.0095), (0.009, 0.008), (0.010, 0)]), "gold", lift=0.06)


def pedestal():
    p = Piece("pedestal", smooth=45)
    _stand(p)
    return finish([p], (0.550, 1.000, 0.550), reach=0.12)


def _note(p, at, k):
    """Altın nota: vitrini tiz ses kırar."""
    put = lambda shape: placed(shape, at, scale=(k, 1.0, k))
    for x, z in ((-0.056, -0.072), (0.046, -0.054)):
        p.add(put(placed(orb((0.034, 0.010, 0.025), (0, 0, 0), 10, 6), (x, 0, z), (0, -0.35, 0))), "gold", lift=0.08)
        p.add(put(box((0.014, 0.010, 0.135), (x + 0.027, 0, z + 0.070), 0.002)), "gold", lift=0.08)
    p.add(put(slab([(-0.036, 0.050), (0.080, 0.070), (0.080, 0.100), (-0.036, 0.080)], 0.012)), "gold", lift=0.08)


def _flake(p, at, k):
    for i in range(6):
        put = lambda shape: placed(shape, at, (0, i * pi / 3, 0), (k, 1.0, k))
        p.add(put(box((0.016, 0.010, 0.088), (0, 0, 0.046), 0.002)), "silver", "glaze", lift=0.16)
        for s in (1, -1):
            p.add(put(box((0.013, 0.008, 0.038), (s * 0.014, 0, 0.066), 0.002, (0, s * 0.95, 0))), "silver", "glaze", lift=0.16)


def _cased(ice):
    """Vitrinin camı tutan tepsisi ve çerçevesi. Kaidenin tablasını sarar; cam kırılınca da yerinde kalır."""
    f = Piece("glass_frame", (0, 0, 1.0), smooth=45)
    trim, kind, velvet, cushion, emblem = ("silver", "glaze", "white", "blue_dark", "blue_dark") if ice else ("gold", "gilt", "red_dark", "purple", "red")
    under = ("diamond", "glaze", -0.20) if ice else ("wood_dark", "matte", 0.04)
    f.add(_square([(0.255, 0.902), (0.268, 0.904), (0.282, 0.914), (0.330, 0.926), (0.372, 0.944), (0.384, 0.952), (0.402, 0.954), (0.402, 0.990)]), *under[:2], lift=under[2])
    f.add(_flat_frame(0.828, 0.962, [(0.012, 0), (0.002, 0.008), (0, 0.022), (0.004, 0.040), (0.014, 0.050), (0.026, 0.050), (0.034, 0.040), (0.036, 0.020), (0.036, 0)]), trim, kind, lift=0.04)

    def pad(u, v, puff):
        x, y = (2 * u - 1) * 0.384, (2 * v - 1) * 0.384
        flat = min(max((max(abs(x), abs(y)) - 0.215) / 0.050, 0.0), 1.0)  # eşyanın durduğu yer düzdür
        return x, y, 1.0015 + 0.009 * flat * _tucked(u, v, puff)
    f.add(quilted(pad, 12, 12, (0, 0, -0.010), 2), cushion, "matte", lift=-0.22)
    # Dört yana sarkan saçaklı kumaş
    n = 24
    for k in range(4):
        put = lambda shape: placed(shape, (0, 0, 0), (0, 0, k * HALF))
        drop = lambda t, deep: deep * abs(sin(3 * pi * t)) ** 0.75
        row = lambda z, out, deep: [Vector(((2 * i / n - 1) * 0.400, -0.4035 - out * (0.6 + 0.4 * cos(6 * pi * i / n)), z - drop(i / n, deep))) for i in range(n + 1)]
        rows = [row(0.968, 0.000, 0.0), row(0.930, 0.007, 0.016), row(0.892, 0.012, 0.042)]
        hem = row(0.880, 0.012, 0.044)
        f.add(put(cloth(rows, (0, 0.006, 0))), velvet, "matte", lift=0.04)
        f.add(put(cloth([rows[-1], hem, row(0.868, 0.013, 0.045)], (0, 0.005, 0))), trim, "matte", lift=0.04)
        f.add(put(tube([v - Vector((0, 0.002, 0)) for v in rows[-1]], 0.0045, 5)), trim, kind, lift=0.12)
        for i in (1, 2):
            at = put(([Vector(((2 * i / 3 - 1) * 0.400, -0.418, 0.880))], []))[0][0]
            tassel(f, at, 0.052, trim, 0.0085)
        x, y = _corner(k, 0.404)
        tassel(f, (x, y, 0.966), 0.150, trim, 0.0140)
        # Köşe direği ve tepesindeki top
        x, y = _corner(k, 0.397)
        f.add(turned([(0.023, 1.002), (0.026, 1.012), (0.016, 1.022), (0.021, 1.034), (0.012, 1.050)], 12, (x, y, 0)), trim, kind, lift=0.06)
        f.add(tube([(x, y, 1.020), (x, y, 1.800)], 0.0100, 8), trim, kind, lift=0.06)
        f.add(turned([(0.010, 1.752), (0.017, 1.762), (0.012, 1.772), (0.020, 1.784), (0.024, 1.800), (0.019, 1.816), (0.008, 1.826), (0, 1.842)], 12, (x, y, 0)), trim, kind, lift=0.10)
        f.add(put(tube([(-0.397, -0.397, 1.804), (0.397, -0.397, 1.804)], 0.0100, 8)), trim, kind, lift=0.06)
        for s in (1, -1):  # köşelerde kıvrım destekler
            f.add(put(wire([(s * 0.390, -0.397, 1.690), (s * 0.374, -0.397, 1.756), (s * 0.336, -0.397, 1.780), (s * 0.300, -0.397, 1.772), (s * 0.304, -0.397, 1.752)], [0.006, 0.008, 0.007, 0.004], 5, 3)), trim, kind, lift=0.10)
        if ice:  # tepsiden sarkan buz saçakları
            for i, long in enumerate((0.060, 0.038, 0.085, 0.050, 0.070, 0.040)):
                f.add(put(turned([(0.012, 0.880), (0.008, 0.880 - long * 0.5), (0, 0.880 - long)], 6, (-0.333 + 0.1333 * i, -0.412, -0.040))), "diamond", "glaze", lift=-0.05)
    # Önde madalyon
    turn = lambda shape: placed(shape, (0, -0.414, 0.924), (HALF, 0, 0))
    f.add(turn(turned([(0.068, -0.006), (0.072, 0.008), (0.064, 0.016), (0.056, 0.010), (0, 0.011)], 24)), trim, kind, lift=0.04)
    f.add(turn(joined([orb(0.0050, (cos(a) * 0.0635, sin(a) * 0.0635, 0.0155), 5, 3) for a in (2 * pi * i / 16 for i in range(16))])), trim, kind, lift=0.16)
    f.add(turn(turned([(0.055, 0.009), (0.053, 0.0135), (0, 0.0145)], 24)), emblem, "matte", lift=0.05)
    (_flake if ice else _note)(f, (-0.002 if not ice else 0, -0.431, 0.922), 0.44)
    return f


def _tucked(u, v, puff):
    """Kapitone kumaşın kabarıklığı; kenarda çerçevenin altına yatar."""
    return puff * min(1.0, 7 * min(u, 1 - u), 7 * min(v, 1 - v))


def glass_case(name="glass_case", ice=False):
    """Kristal vitrin. Oyunda kaide seviyenin, glass_frame görselin, glass etkileşimindir; kırılınca yalnız glass gider."""
    p = Piece(name, smooth=45)
    _stand(p)
    f = _cased(ice)
    g = Part("glass", (0, 0, 1.0))
    g.add(box((0.760, 0.760, 0.790), (0, 0, 1.399), 0.012), "glass", "pane", flat=True)
    # Camın üstünde çapraz iki parıltı
    for k in range(4):
        for x0, w, z0, z1 in ((-0.270, 0.070, 1.140, 1.700), (-0.150, 0.026, 1.140, 1.700)):
            lean = 0.300
            streak = [Vector((x0, -0.3812, z0)), Vector((x0 + w, -0.3812, z0)), Vector((x0 + w + lean, -0.3812, z1)), Vector((x0 + lean, -0.3812, z1))]
            g.add(placed((streak, [[0, 1, 2, 3]]), (0, 0, 0), (0, 0, k * HALF)), "white", "pane", flat=True)
    e = Piece("glass_edges", (0, 0, 1.0), parent="glass", smooth=45)
    e.add(_flat_frame(0.768, 1.004, [(0, 0), (0, 0.012), (0.006, 0.014), (0.010, 0.008), (0.010, 0)]), "diamond", "glaze", lift=0.10)
    e.add(_flat_frame(0.768, 1.782, [(0, 0), (0, 0.010), (0.006, 0.012), (0.010, 0.008), (0.010, 0)]), "diamond", "glaze", lift=0.10)
    finish([p, f, e], reach=0.12)
    return [p, f, g, e]


def glass_broken():
    """Kırılmış vitrinin çerçevesinde kalan camlar, tepsiye ve yere saçılanlar; kaideyle aynı yere konur."""
    p = Part("glass_broken", smooth=20)
    e = Piece("glass_shards_edges", smooth=60)
    dice = random.Random(23)
    for side in range(4):
        put = lambda shape: placed(placed(shape, (0, 0, 0), (0, 0, side * HALF)), scale=(0.80 / 0.76, 1, 1))  # tek eşyalık camın eni
        # Dibinde kalan dişler: köşelerde uzun, ortada kısa
        x, low, tops = -0.376, 1.004, [(-0.376, dice.uniform(0.34, 0.52))]
        while x < 0.376:
            x = min(x + dice.uniform(0.050, 0.120), 0.376)
            far = abs(x) / 0.376
            tops.append((x, dice.choice((0.03, 0.07, 0.12)) + 0.40 * far ** 3 * dice.uniform(0.6, 1.1)))
        p.add(put(slab([(-0.376, low), (0.376, low)] + [(x, low + h) for x, h in tops[::-1]], 0.010, (0, -0.375, 0))), "glass", "pane", flat=True)
        e.add(put(tube([(x, -0.375, low + h) for x, h in tops], 0.0042, 4)), "diamond", "glaze", lift=0.16)
        # Üst köşelerde asılı kalan üçgenler
        for s in (1, -1):
            a, b = dice.uniform(0.09, 0.20), dice.uniform(0.09, 0.24)
            q = [(s * 0.376, 1.790), (s * (0.376 - a), 1.790), (s * (0.376 - a * 0.42), 1.790 - b * 0.46), (s * 0.376, 1.790 - b)]
            p.add(put(slab(q if s < 0 else q[::-1], 0.010, (0, -0.375, 0))), "glass", "pane", flat=True)
            e.add(put(tube([(x, -0.375, z) for x, z in q[1:]], 0.0042, 4)), "diamond", "glaze", lift=0.16)
    lying = []
    while len(lying) < 30:  # yere ve tepsiye saçılanlar; birbirinin üstüne binmezler
        spread = len(lying) >= 7
        a, r = dice.uniform(0, 2 * pi), dice.uniform(0.52, 1.10) if spread else dice.uniform(0.24, 0.34)
        k = dice.uniform(0.030, 0.095) if spread else dice.uniform(0.020, 0.045)
        at = Vector((cos(a) * r, sin(a) * r, (0.006 if spread else 1.014) + k * 0.08))
        if any((at - other).length < (k + size) * 1.35 for other, size in lying):
            continue
        lying.append((at, k))
        q = [(-k, -k * dice.uniform(0.3, 0.8)), (k * dice.uniform(0.6, 1.0), -k * 0.4), (k * dice.uniform(0.2, 0.7), k * 0.5), (-k * dice.uniform(0.1, 0.5), k * dice.uniform(0.7, 1.2))]
        way = (HALF + dice.uniform(-0.10, 0.10), 0, a)
        p.add(slab(q, 0.008, at, way), "glass", "pane", flat=True)
        e.add(placed(tube([(x, 0, z) for x, z in q], 0.0055, 3, closed=True), at, way), "diamond", "glaze", lift=0.16)
    finish([e], reach=0.05)
    return [p, e]


# --- Gong ---

def gong_stand():
    """Sahnedeki orkestranın gongu; gong x ekseninde sallanır."""
    p = Piece("gong_stand", smooth=45)
    for s in (1, -1):
        x = s * 0.95
        foot = curve([(-0.350, 0, 0.000), (-0.346, 0, 0.066), (-0.290, 0, 0.082), (-0.200, 0, 0.074), (-0.090, 0, 0.140), (0.090, 0, 0.140), (0.200, 0, 0.074), (0.290, 0, 0.082),
                      (0.346, 0, 0.066), (0.350, 0, 0.000)], 3) + [Vector((0.200, 0, 0)), Vector((0.150, 0, 0.026)), Vector((-0.150, 0, 0.026)), Vector((-0.200, 0, 0))]
        p.add(placed(slab([(v.x, v.z) for v in foot], 0.110), (x, 0, 0), (0, 0, HALF)), "wood_dark", "matte", lift=0.06)
        for t in (1, -1):
            p.add(wire([(x, t * q.x, q.z) for q in spiral((0.286, 0, 0.046), 0.6, 1, 0.040, 0.010, 1.0, 8)], [0.010, 0.008, 0.006], 5, 1), "gold")
        p.add(turned([(0.072, 0.120), (0.080, 0.136), (0.066, 0.156), (0.074, 0.176), (0.056, 0.200)], 16, (x, 0, 0)), "gold")
        p.add(turned([(0.055, 0.190), (0.055, 2.060)], 16, (x, 0, 0)), "red", "glaze", lift=0.02)
        for z in (0.560, 1.220, 1.880):
            p.add(turned([(0.056, z - 0.040), (0.063, z - 0.034), (0.060, z - 0.012), (0.066, z), (0.060, z + 0.012), (0.063, z + 0.034), (0.056, z + 0.040)], 16, (x, 0, 0)), "gold")
        p.add(turned([(0.056, 2.030), (0.076, 2.044), (0.076, 2.060), (0.062, 2.070)], 16, (x, 0, 0)), "gold")
        # Tepede nilüfer tomurcuğu
        p.add(turned([(0.060, 2.170), (0.074, 2.182), (0.044, 2.200), (0.040, 2.212)], 16, (x, 0, 0)), "gold")
        p.add(turned([(0.040, 2.206), (0.074, 2.246, 0.16), (0.070, 2.290, 0.18), (0.030, 2.338, 0.10), (0, 2.360)], 20, (x, 0, 0), lobes=5), "gold", lift=0.06)
        p.add(wire([(s * 0.95, 0, 2.115), (s * 1.010, 0, 2.115), (s * 1.056, 0, 2.140), (s * 1.066, 0, 2.186), (s * 1.036, 0, 2.206), (s * 1.016, 0, 2.184)], [0.050, 0.048, 0.040, 0.030, 0.022, 0.014], 10, 3), "red", "glaze", lift=0.02)
        for t, z in ((1, 1.960), (-1, 0.420)):  # köşelerde bulut destekler
            p.add(wire([(s * 0.905, 0, z - t * 0.160), (s * 0.860, 0, z - t * 0.060), (s * 0.780, 0, z), (s * 0.700, 0, z + t * 0.020), (s * 0.690, 0, z + t * 0.060)], [0.024, 0.026, 0.024, 0.018, 0.012], 7, 3), "gold", lift=0.04)
        tassel(p, (s * 1.054, 0, 2.080), 0.220, "red", 0.026)
        p.add(tube([(s * 1.054, 0, 2.140), (s * 1.054, 0, 2.076)], 0.006, 5), "gold")
    p.add(tube([(-0.950, 0, 2.120), (0.950, 0, 2.120)], 0.050, 14), "red", "glaze", lift=0.02)
    p.add(tube([(-0.950, 0, 0.350), (0.950, 0, 0.350)], 0.030, 12), "red", "glaze", lift=-0.04)
    for x in (-0.350, 0.350, -0.620, 0.620):
        p.add(placed(turned([(0.050, -0.024), (0.058, -0.018), (0.058, 0.018), (0.050, 0.024)], 16), (x, 0, 2.120), (0, HALF, 0)), "gold", lift=0.04)
    p.add(placed(turned([(0.032, -0.060), (0.042, -0.050), (0.036, -0.030), (0.052, 0), (0.036, 0.030), (0.042, 0.050), (0.032, 0.060)], 14), (0, 0, 0.350), (0, HALF, 0)), "gold")
    g = Piece("gong", (0, 0, 2.12), smooth=35)
    face = [(0.700, -0.046), (0.720, -0.030), (0.720, 0.030), (0.694, 0.046), (0.640, 0.046), (0.622, 0.030), (0.560, 0.036), (0.548, 0.046), (0.532, 0.036), (0.470, 0.040), (0.458, 0.050), (0.442, 0.040), (0.250, 0.050)]
    turn = lambda shape: placed(shape, (0, 0, 1.220), (HALF, 0, 0))
    g.add(turn(turned(face, 40)), "gold", lift=0.0)
    g.add(turn(turned([(0.250, 0.050), (0.238, 0.062), (0.220, 0.056), (0.186, 0.060), (0.170, 0.110), (0.110, 0.142), (0, 0.150)], 28)), "gold", lift=0.05)
    g.add(turn(turned([(0.690, -0.045), (0.560, -0.030), (0, -0.030)], 40)), "gold_dark", lift=-0.05)
    marks = [placed(leaf(0.120, 0.052, 0.012), rot=(-HALF, 0, 0)) for _ in range(1)][0]  # yüzde ışın gibi kabartma
    g.add(turn(joined([placed(marks, (cos(a) * 0.290, sin(a) * 0.290, 0.046), (0, 0, a - HALF)) for a in (2 * pi * i / 12 for i in range(12))])), "gold_dark", lift=0.16)
    g.add(turn(joined([orb((0.013, 0.013, 0.010), (cos(a) * 0.592, sin(a) * 0.592, 0.033), 6, 4) for a in (2 * pi * i / 28 for i in range(28))])), "gold", lift=0.18)
    for s in (1, -1):  # kırmızı ip
        x = s * 0.350
        g.add(tube([(x, 0, 2.075), (x, 0, 1.840)], 0.014, 7), "red", "matte", lift=0.10)
        g.add(ring(0.060, 0.013, (x, 0, 2.120), 14, (0, HALF, 0), 6), "red", "matte", lift=0.10)
        g.add(orb(0.026, (x, 0, 2.052), 9, 6), "red", "matte", lift=0.16)
        g.add(ring(0.030, 0.011, (x, 0, 1.822), 12, (0, HALF, 0), 6), "red", "matte", lift=0.10)
    return finish([p, g], (2.200, 2.360, 0.700), reach=0.18)


# --- Gözleri oynayan tablo ---

def portrait_watcher():
    """Gözleri oynayan tablo. Arkası duvara dayanır, başlangıç noktası duvarın dibinde yerdedir."""
    p = Piece("portrait_watcher", smooth=52)
    w, low, high = 1.20, 0.95, 2.45
    middle = (low + high) / 2
    # Tuval: ortası aydınlık koyu yeşil
    n, m = 6, 8
    grid = [Vector((-w / 2 - 0.01 + (w + 0.02) * i / n, -0.055 + (0.012 if 0 < i < n and 0 < k < m else 0), low - 0.01 + (high - low + 0.02) * k / m)) for k in range(m + 1) for i in range(n + 1)]
    back = [Vector((x, -0.004, z)) for x, z in ((-w / 2, low), (w / 2, low), (w / 2, high), (-w / 2, high))]
    faces = [[k * (n + 1) + i, k * (n + 1) + i + 1, (k + 1) * (n + 1) + i + 1, (k + 1) * (n + 1) + i] for k in range(m) for i in range(n)]
    a, b, c, d = 0, n, (m + 1) * (n + 1) - 1, m * (n + 1)
    q = len(grid)
    edge = [(list(range(a, b + 1)), q, q + 1), ([b + k * (n + 1) for k in range(m + 1)], q + 1, q + 2), (list(range(c, d - 1, -1)), q + 2, q + 3), ([d - k * (n + 1) for k in range(m + 1)], q + 3, q)]
    faces += [[*reversed(row), u, v] for row, u, v in edge] + [[q + 3, q + 2, q + 1, q]]
    p.add((grid + back, faces), "green", "matte", lift=-0.16)
    # Çerçeve: kalın silme, köşelerde yapraklı kabartma
    p.add(moulding(1.420, 1.740, [(0, 0), (0, 0.046), (0.018, 0.076), (0.044, 0.092), (0.070, 0.074), (0.094, 0.072), (0.114, 0.104), (0.134, 0.092), (0.154, 0.050), (0.154, 0)], (0, 0, 0.830)), "gold")
    for s in (1, -1):
        for k in range(15):  # silmenin oluğunda boncuklar
            p.add(orb((0.012, 0.012, 0.012), (s * 0.628, -0.076, 1.050 + 0.0929 * k), 5, 3), "gold", lift=0.18)
        for t in (1, -1):
            x, z = s * 0.630, middle + t * 0.790
            p.add(placed(turned([(0.094, 0), (0.104, 0.014), (0.082, 0.036), (0.060, 0.030), (0.042, 0.050), (0, 0.062)], 18), (x, -0.066, z), (HALF, 0, 0)), "gold", lift=0.02)
            p.add(placed(leaf(0.270, 0.090, 0.030), (x - s * 0.070, -0.092, z + t * 0.006), (0, -s * HALF, 0)), "gold", lift=0.08)
            p.add(placed(leaf(0.270, 0.090, 0.030), (x + s * 0.006, -0.092, z - t * 0.070), (0, pi if t > 0 else 0, 0)), "gold", lift=0.08)
        p.add(placed(leaf(0.200, 0.070, 0.026), (s * 0.052, -0.094, 0.905), (0, s * HALF, 0)), "gold", lift=0.08)
        p.add(wire(spiral((s * 0.216, -0.088, 2.590), 0 if s > 0 else pi, s, 0.050, 0.012, 1.1, 10), [0.020, 0.016, 0.010], 7, 1), "gold", lift=0.06)
    p.add(orb((0.050, 0.034, 0.050), (0, -0.094, 0.905), 12, 7), "gold", lift=0.05)
    # Tepede taç
    p.add(slab([(-0.130, 2.525), (0.130, 2.525), (0.176, 2.650), (0.074, 2.618), (0, 2.735), (-0.074, 2.618), (-0.176, 2.650)], 0.070, (0, -0.066, 0)), "gold", lift=0.05)
    p.add(box((0.270, 0.090, 0.036), (0, -0.068, 2.545), 0.010), "gold", lift=0.12)
    for x, z in ((-0.176, 2.656), (0, 2.734), (0.176, 2.656)):
        p.add(orb(0.016, (x, -0.070, z), 8, 5), "gold", lift=0.16)
    for x in (-0.080, 0, 0.080):
        p.add(orb((0.017, 0.010, 0.013), (x, -0.114, 2.545), 9, 6), "red" if x == 0 else "blue", "glaze", lift=0.10)
    # Kabartma gövde: kırmızı kaftan, benekli kürk yaka, zincir, somurtkan yüz
    p.add(slab([(-0.560, low + 0.030), (0.560, low + 0.030), (0.548, low + 0.180), (0.480, low + 0.330), (0.280, low + 0.440), (-0.280, low + 0.440), (-0.480, low + 0.330), (-0.548, low + 0.180)], 0.115, (0, -0.070, 0)), "red_dark", "matte", lift=0.06)
    p.add(slab([(-0.240, low + 0.450), (0.240, low + 0.450), (0.080, low + 0.140), (0, low + 0.032), (-0.080, low + 0.140)], 0.148, (0, -0.070, 0)), "white", "matte", lift=-0.10)
    for s in (1, -1):
        for x0, x1 in ((0.330, 0.400), (0.430, 0.500)):  # kaftanın kıvrımları
            p.add(tube([(s * x0, -0.128, low + 0.330), (s * x1, -0.128, low + 0.045)], [0.008, 0.013], 5), "red_dark", "matte", lift=0.16)
        fur = curve([(s * 0.300, -0.090, low + 0.460), (s * 0.270, -0.150, low + 0.390), (s * 0.170, -0.160, low + 0.230), (s * 0.060, -0.156, low + 0.080), (s * 0.040, -0.140, low + 0.042)], 3)
        p.add(tube(fur, [0.050, 0.060, 0.064, 0.066, 0.068, 0.068, 0.067, 0.066, 0.064, 0.060, 0.054, 0.046, 0.034], 9), "white", "matte", lift=0.06)
        for k, side in ((2, 1), (4, -1), (6, 1), (8, -1), (10, 1)):
            at = fur[k] + Vector((s * side * 0.018, -0.058, 0.012))
            p.add(slab([(at.x, at.z + 0.020), (at.x + 0.009, at.z - 0.008), (at.x, at.z - 0.018), (at.x - 0.009, at.z - 0.008)], 0.010, (0, at.y, 0)), "black", "matte")
    for k in range(6):  # fırfırlı boyunbağı
        p.add(orb((0.070 - 0.007 * k, 0.030, 0.034), (0, -0.140, low + 0.395 - 0.040 * k), 10, 6), "white", "matte", lift=0.06)
    p.add(orb((0.036, 0.022, 0.042), (0, -0.172, low + 0.225), 14, 8), "blue", "glaze", lift=0.05)
    p.add(placed(ring(0.044, 0.009, sides=16, tube_sides=6, squash=(0.86, 1)), (0, -0.166, low + 0.225), (HALF, 0, 0)), "gold", lift=0.08)
    p.add(box((0.240, 0.100, 0.200), (0, -0.090, 1.420), 0.030), "skin", "matte", lift=-0.20)
    p.add(box((0.520, 0.160, 0.620), (0, -0.110, 1.710), 0.100), "skin", "matte")
    for s in (1, -1):
        p.add(orb((0.055, 0.050, 0.090), (s * 0.270, -0.090, 1.700), 9, 6), "skin", "matte", lift=-0.04)
        p.add(orb((0.050, 0.016, 0.034), (s * 0.170, -0.186, 1.622), 10, 6), "pink", "matte", lift=-0.12)  # al yanak
        p.add(orb((0.095, 0.030, 0.075), (s * 0.120, -0.185, EYE), 14, 8), "white", "matte", lift=0.10)
        p.add(tube([(s * (0.120 + 0.098 * cos(a)), -0.186 - 0.012 * sin(a), EYE + 0.006 + 0.074 * sin(a)) for a in (pi * k / 8 for k in range(9))], 0.014, 6), "skin", "matte", lift=-0.16)  # göz kapağı
        p.add(wire([(s * 0.018, -0.214, EYE + 0.080), (s * 0.110, -0.220, EYE + 0.118), (s * 0.200, -0.208, EYE + 0.148), (s * 0.240, -0.190, EYE + 0.140)], [0.022, 0.030, 0.026, 0.010], 7, 3), "black", "matte", lift=0.10)
        p.add(wire([(s * 0.006, -0.215, 1.580), (s * 0.090, -0.224, 1.552), (s * 0.180, -0.212, 1.566), (s * 0.250, -0.196, 1.620), (s * 0.290, -0.180, 1.684), (s * 0.268, -0.180, 1.704)], [0.030, 0.038, 0.034, 0.024, 0.014, 0.006], 8, 3), "black", "matte", lift=0.10)
        p.add(box((0.100, 0.120, 0.340), (s * 0.270, -0.080, 1.860), 0.040), "black", "matte", lift=0.06)
        for z in (1.750, 1.830, 1.910):  # favorinin bukleleri
            p.add(orb((0.056, 0.060, 0.050), (s * 0.292, -0.100, z), 9, 6), "black", "matte", lift=0.08)
    p.add(orb((0.055, 0.075, 0.075), (0, -0.205, 1.655), 12, 8), "skin", "matte", lift=-0.12)
    # Kralın tacı
    p.add(box((0.600, 0.150, 0.110), (0, -0.100, 2.030), 0.030), "gold")
    for z in (1.980, 2.080):
        p.add(box((0.616, 0.166, 0.022), (0, -0.100, z), 0.008), "gold", lift=0.12)
    for k in (-1, 0, 1):
        tall = 0.180 if k == 0 else 0.140
        x = k * 0.210
        p.add(slab([(x - 0.092, 2.084), (x + 0.092, 2.084), (x + 0.040, 2.084 + tall * 0.45), (x, 2.080 + tall), (x - 0.040, 2.084 + tall * 0.45)], 0.050, (0, -0.110, 0)), "gold", lift=0.05)
        p.add(orb(0.020, (x, -0.110, 2.086 + tall), 9, 6), "gold", lift=0.14)
        p.add(orb((0.032, 0.020, 0.032), (x, -0.178, 2.030), 12, 7), "red" if k == 0 else "green", "glaze", lift=0.08)
    p.add(orb((0.085, 0.030, 0.035), (0, -0.182, 1.495), 12, 6), "black", "matte", lift=-0.3)
    parts = [p]
    for s, side in ((1, "left"), (-1, "right")):
        e = Piece(f"eye_{side}", (s * 0.12, -0.212, EYE))
        e.add(orb((0.033, 0.014, 0.045), (s * 0.12, -0.212, EYE), 12, 7), "black", "matte", lift=-0.1)
        e.add(orb((0.010, 0.006, 0.012), (s * 0.12 - 0.010, -0.2235, EYE + 0.018), 7, 5), "white", "matte", lift=0.3)
        parts.append(e)
    mouth = Piece("mouth", (0, -0.17, 1.51), smooth=52)
    mouth.add(box((0.240, 0.070, 0.085), (0, -0.185, 1.462), 0.028), "skin", "matte", lift=-0.10)
    return finish([*parts, mouth], (1.471, 1.950, 0.284), floor=False, reach=0.10)


def portrait_drape():
    """Örtülmüş tablonun üstündeki bez; portrait_watcher ile aynı yere konur."""
    p = Piece("portrait_drape", smooth=70)
    n = 41

    def row(z, y, wave, wide, drop=0.0):
        out = []
        for i in range(n):
            t = i / (n - 1)
            a = 2 * pi * 5 * t + 0.6 + 0.5 * sin(3 * t + z)
            out.append(Vector(((2 * t - 1) * wide, y - 0.036 * wave * cos(a), z - drop * abs(sin(2 * pi * 2.5 * t + 0.3)) ** 0.8)))
        return out

    rows = [row(2.660, -0.012, 0.0, 0.790), row(2.664, -0.120, 0.1, 0.795), row(2.648, -0.200, 0.3, 0.800), row(2.560, -0.252, 0.6, 0.806), row(2.250, -0.274, 0.9, 0.814), row(1.700, -0.280, 1.0, 0.828), row(1.150, -0.282, 1.1, 0.842),
            row(0.800, -0.284, 1.2, 0.850, 0.080)]
    hem = row(0.760, -0.285, 1.2, 0.852, 0.080)
    p.add(cloth(rows, (0, 0.010, 0)), "purple", "matte", lift=0.04)
    p.add(cloth([rows[-1], hem], (0, 0.010, 0)), "gold_dark", "matte")
    fringe, faces = cloth([hem, [v - Vector((0, 0, 0.060)) for v in hem]], (0, 0.008, 0))
    p.add((fringe, faces), "gold", "matte", tones=[(0.62, 0.38)[k // 2 % 2] for k in range(len(faces))])
    for edge in (rows[-1], hem):
        p.add(tube([v - Vector((0, 0.004, 0)) for v in edge], 0.008, 5), "gold", lift=0.05)
    return finish([p], (1.728, 2.040, 0.331), floor=False, reach=0.12)


CATALOG = {"furniture": {"pedestal": pedestal}, "obstacles": {
    "glass_case": glass_case, "glass_case_ice": lambda: glass_case("glass_case_ice", True), "glass_broken": glass_broken, "gong_stand": gong_stand,
    "portrait_watcher": portrait_watcher, "portrait_drape": portrait_drape,
}}
