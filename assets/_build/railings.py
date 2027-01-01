"""Şatoların kendi korkulukları: kaz malikânesinde çapraz tahta, saat kulesinde dişli, portre evinde yarasa, operada lir,
korsanda dümen, buz şatosunda kar kristali, oyuncakta kalem ve abaküs, simyacıda deney tüpü, ejderhada alev.

Her biri üç modeldir: 4 m'lik düz parça (`rail_<ad>`), merdiveninki (`rail_<ad>_stairs`) ve boşta kalan ucun, köşenin direği
(`rail_<ad>_post`). Hepsi stonework.py'deki korkuluğun kutusuna sığar: düzü ±0,25 m ve 1,10 m, merdiveninki ±0,11 m.
Kesitler boydan boyadır, aralıklar parçanın ucunda yarımdır; yan yana gelenler tek korkuluk görünür. Taş şeridi şatonun
taşına, kırmızısı kumaşına, moru ipine boyanır (visuals/materials/railing.gdshader).
"""
import random
from math import atan2, cos, hypot, pi, sin, tau

from castle_kit import gear_shape
from clockworks import circle, plate
from gilding import HALF, Piece, Vector, box, finish, joined, orb, placed, ring, slab, tube, turned, wire
from hideaways import cloth
from joinery import heart
from music_room import domed, smooth_outline

FACE = (HALF, 0, 0)        # Z ekseni öne (-Y) bakar
STEPS = 20                 # 4 m'lik merdivenin basamağı
FOOT = STEPS * 0.15 - 0.15  # m, merdivenin ortasından ilk ve son basamağın ortasına
SLOPE = 2 / 3              # basamağın yüksekliği / eni


# --- Çizim tahtası ---

class Run:
    """Bir boy korkuluk: u boyunca, v enine, w yukarı. Düzü de merdiveninki de aynı çizimden çıkar: merdivende `add` eğime
    uyar (dikler dik kalır), `hang` biçimini bozmadan yerine oturur."""

    def __init__(self, p, half, stairs=False):
        self.p, self.half, self.stairs = p, half, stairs
        self.slim = 0.46 if stairs else 1.0    # merdivende enine bu kadar yer var

    def _laid(self, shape):
        if not self.stairs:
            return shape
        out = [Vector((-v[1], v[0], v[2] + SLOPE * v[0] + (STEPS + 1) * 0.1)) for v in shape[0]]
        if len(shape) < 3:
            return out, shape[1]
        return out, shape[1], [Vector((-n[1], n[0] - SLOPE * n[2], n[2])).normalized() for n in shape[2]]

    def add(self, shape, *how, **more):
        self.p.add(self._laid(shape), *how, **more)

    def hang(self, shape, u, w, *how, size=1.0, **more):
        """Ortası (u, w) olan süs; merdivende araya sığacak kadar küçülür."""
        k = size * (0.86 if self.stairs else 1.0)
        verts = [Vector(v) * k for v in shape[0]]
        if self.stairs:
            verts = [Vector((-v.y, v.x + u, v.z + w + SLOPE * u + (STEPS + 1) * 0.1)) for v in verts]
            ways = [[Vector((-n[1], n[0], n[2])) for n in shape[2]]] if len(shape) > 2 else []
        else:
            verts = [v + Vector((u, 0, w)) for v in verts]
            ways = list(shape[2:3])
        self.p.add((verts, shape[1], *ways), *how, **more)

    def along(self, outline, *how, cuts=1, wave=None, **more):
        """Boydan boya uzanan çıta; outline kesitin sağ yarısıdır, alttan üste (v, w). wave(u, v, w) -> (v, w) yüzeyi oynatır.
        Uçları açıktır: yandaki parçayla, direkle ya da duvarla kapanır, uzakta sadeleşirken de yerinden oynamaz."""
        whole = [(v, w) for v, w in outline] + [(-v, w) for v, w in outline[::-1] if v > 1e-6]
        n = len(whole)
        verts = []
        for k in range(cuts + 1):
            u = self.half * (2 * k / cuts - 1)
            verts += [Vector((u, *(wave(u, v, w) if wave else (v, w)))) for v, w in whole]
        faces = [[n * k + i, n * k + (i + 1) % n, n * k + n + (i + 1) % n, n * k + n + i] for k in range(cuts) for i in range(n)]
        self.add((verts, faces), *how, **more)

    def spots(self):
        """(büyük süslerin, parmaklıkların) yerleri."""
        if self.stairs:
            return (-1.2, 1.2), (-2.4, -2.0, -0.4, 0.0, 0.4, 2.0, 2.4)
        return (0.0,), (-1.8, -1.4, -1.0, 1.0, 1.4, 1.8)


def tone(low, rise):
    return lambda v, t, way: low + rise * t


def inset(outline, d):
    """Çizgiyi içeri çeker; içbükey köşede de bozulmaz."""
    n, out = len(outline), []
    turn = sum(outline[i][0] * outline[(i + 1) % n][1] - outline[(i + 1) % n][0] * outline[i][1] for i in range(n))
    s = 1 if turn > 0 else -1
    for i in range(n):
        (ax, az), (bx, bz), (cx, cz) = outline[i - 1], outline[i], outline[(i + 1) % n]
        la, lb = hypot(bx - ax, bz - az) or 1e-6, hypot(cx - bx, cz - bz) or 1e-6
        nx, nz = -(bz - az) / la - (cz - bz) / lb, (bx - ax) / la + (cx - bx) / lb
        long = hypot(nx, nz)
        if long < 1e-3:
            out.append((bx, bz))
            continue
        k = min(2 / long, 1.6) * s * d / long
        out.append((bx + nx * k, bz + nz * k))
    return out


def medal(outline, half, edge):
    """İki yüzü de pahlı levha: outline XZ düzlemindedir, y = ±half arasında durur."""
    n, slim = len(outline), inset(outline, edge)
    rows = [(slim, -half), (outline, edge - half), (outline, half - edge), (slim, half)]
    verts = [Vector((x, y, z)) for line, y in rows for x, z in line]
    faces = [[n * r + i, n * r + (i + 1) % n, n * r + n + (i + 1) % n, n * r + n + i] for r in range(3) for i in range(n)]
    return verts, faces + [list(range(n))[::-1], list(range(3 * n, 4 * n))]


def lath(a, b, wide, half, v=0.0, chip=0.008):
    """(u, w) iki ucu arasında, uçları dik kesilmiş çapraz tahta."""
    (u0, w0), (u1, w1) = a, b
    tall = wide / 2 * hypot(u1 - u0, w1 - w0) / abs(u1 - u0)
    cut = [(-half, chip - tall), (chip - half, -tall), (half - chip, -tall), (half, chip - tall), (half, tall - chip), (half - chip, tall), (chip - half, tall), (-half, tall - chip)]
    verts = [Vector((u, v + y, w + z)) for u, w in (a, b) for y, z in cut]
    faces = [[i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i] for i in range(8)]
    return verts, faces + [list(range(8))[::-1], list(range(8, 16))]


def _curb(r, color="stone", kind="matte", lift=0.0):
    """Dipteki kesme taş; merdivende basamakların yanını kapatan eğik taş."""
    if r.stairs:
        r.along([(0.092, -0.170), (0.092, 0.108), (0.070, 0.136)], color, kind, tones=tone(0.20 + lift, 0.56))
    else:
        r.along([(0.215, 0.0), (0.215, 0.092), (0.196, 0.118), (0.150, 0.136)], color, kind, tones=tone(0.20 + lift, 0.56))


def _both_sides(shape, v):
    """Aynı süs iki yüzde: shape'in önü -Y'ye bakar, arkası y = 0'dadır."""
    return joined([placed(shape, (0, -v, 0)), placed(shape, (0, v, 0), (0, 0, pi))])


# --- 2. Kaz malikânesi: ambar tahtası, nal, başı kazlı direk ---

def _goose(add):
    """Direğin başındaki oyma kaz başı; boynunda kurdele."""
    add(wire([(0, 0.020, -0.020), (0, 0.022, 0.070), (0, -0.004, 0.150), (0, -0.030, 0.205)], [0.066, 0.052, 0.046, 0.050], 10, 2), "white", "matte", tones=tone(0.30, 0.50))
    add(orb((0.060, 0.076, 0.058), (0, -0.046, 0.232), 12, 8), "white", "matte", tones=tone(0.34, 0.48))
    add(turned([(0.036, 0.0), (0.037, 0.014), (0.028, 0.050), (0.021, 0.090), (0.010, 0.110), (0, 0.114)], 10, (0, -0.104, 0.222), (HALF + 0.16, 0, 0), (1.0, 0.72)), "orange", "glaze", lift=0.06)
    for s in (-1, 1):
        add(orb((0.011, 0.013, 0.015), (s * 0.051, -0.078, 0.250), 8, 5), "black", "glaze", lift=-0.06)
        add(orb((0.004, 0.004, 0.005), (s * 0.060, -0.084, 0.257), 5, 3), "white", "matte", lift=0.24)
        add(placed(domed([(x * 0.050, z * 0.050) for x, z in ((0.0, -0.20), (0.70, -0.78), (1.05, -0.30), (1.05, 0.40), (0.70, 0.80), (0.0, 0.20))], 0.006, 0.010, (0.03, 0.0), (1.0, 0.6)), (0, -0.048, 0.088), (0, 0 if s > 0 else pi, 0)), "red", "matte", lift=0.10)
    add(ring(0.055, 0.0120, (0, 0.016, 0.086), 12, (0.14, 0, 0), 5), "red", "matte", lift=0.02)
    add(orb((0.016, 0.012, 0.018), (0, -0.056, 0.088), 7, 5), "red", "matte", lift=0.16)


# Çitin bittiği yerde oyuncunun gözü direğin ortasına gövdesinin yarıçapı kadar sokulur: yarım metrelikte 13 cm, bir
# metrelikte 22 cm. Direk orada bundan 5 cm daha incedir ki kamera içini göstermesin (visuals/tests/test_railings.gd).
NECK = (0.290, 0.680)   # m, direğin ince yeri
WAIST = 0.079           # m, en küçüğün göz hizasındaki (0,38 m) yarıçap
HEAD = 0.134            # m, ince yerin hemen üstündeki yarım en


def _barn_post(add, half, high):
    (a, b), slim = NECK, min(half, HEAD)
    for low, top, wide in ((0.0, a - 0.030, half), (b + 0.030, high, slim)):
        add(box((wide * 2, wide * 2, top - low), (0, 0, (low + top) / 2), wide * 0.14), "wood", "matte", tones=tone(0.22, 0.52))
    add(turned([(0.122, a - 0.034), (0.122, a - 0.006), (0.084, a + 0.020), (WAIST, a + 0.060), (WAIST, a + 0.100), (0.100, (a + b) / 2 + 0.030), (0.088, b - 0.060), (0.092, b - 0.018), (0.122, b + 0.006), (0.122, b + 0.034)], 10), "wood", "matte", tones=tone(0.18, 0.52))
    cap = (half + slim) / 2
    add(box((cap * 2.36, cap * 2.36, 0.050), (0, 0, high + 0.014), 0.014), "wood_dark", "matte", tones=tone(0.28, 0.50))
    add(turned([(cap * 1.06, 0.034), (cap * 0.96, 0.060), (cap * 0.50, 0.086), (0, 0.088)], 12, (0, 0, high)), "wood_dark", "matte", tones=tone(0.28, 0.50))
    for way in range(4):
        add(placed(placed(plate(heart(slim * 0.50, n=12), 0.012, 0.005), (0, -slim + 0.001, high * 0.74)), (0, 0, 0), (0, 0, way * HALF)), "red_dark", "matte", lift=0.14)


def goose(r):
    _sill(r)
    r.along([(0.085, 0.985), (0.118, 1.002), (0.124, 1.050), (0.100, 1.086), (0.060, 1.100)], "wood", "matte", tones=tone(0.26, 0.52))
    posts = (-0.95, 0.95) if r.stairs else (-1.0, 1.0)
    ends = r.half
    k = 0.8 if r.stairs else 1.0
    for u in posts:
        r.add(box((0.130, 0.130 * k, 0.880), (u, 0, 0.555), 0.012), "wood", "matte", tones=tone(0.20, 0.52))
        for s in (-1, 1):
            r.hang(placed(plate(heart(0.040, n=12), 0.010, 0.004), (0, s * (0.065 * k / (0.86 if r.stairs else 1.0) - 0.001), 0), (0, 0, 0 if s < 0 else pi)), u, 0.800, "red_dark", "matte", lift=0.14)
    low, high, gap = 0.205, 0.925, 0.055
    bays = [(-ends, posts[0]), posts, (posts[1], ends)] if r.stairs else [posts]
    for a, b in bays:
        r.add(lath((a + gap, low), (b - gap, high), 0.092, 0.021, -0.022), "wood_light", "matte", tones=tone(0.24, 0.50))
        r.add(lath((a + gap, high), (b - gap, low), 0.092, 0.021, 0.022), "wood_light", "matte", tones=tone(0.18, 0.50))
    if not r.stairs:  # uçtaki yarım çaprazı yandaki parça tamamlar
        middle = (low + high) / 2
        for s in (-1, 1):
            r.add(lath((s * (1.0 + gap), low if s < 0 else high), (s * 2.0, middle), 0.092, 0.021, -0.022), "wood_light", "matte", tones=tone(0.24, 0.50))
            r.add(lath((s * (1.0 + gap), high if s < 0 else low), (s * 2.0, middle), 0.092, 0.021, 0.022), "wood_light", "matte", tones=tone(0.18, 0.50))
    for a, b in bays:
        bow = [(sin(t) * 0.096, 0, -cos(t) * 0.108 + 0.012) for t in (-2.45 + 4.9 * k / 8 for k in range(9))]
        for s in (-1, 1):
            r.hang(placed(wire(bow, [0.015, 0.021, 0.023, 0.021, 0.015], 6, 1, squash=0.62), (0, s * 0.050, 0)), (a + b) / 2, 0.565, "iron", "gilt", lift=0.16)


def _sill(r):
    if r.stairs:
        r.along([(0.092, -0.170), (0.092, 0.126), (0.074, 0.146)], "wood_dark", "matte", tones=tone(0.22, 0.52))
    else:
        r.along([(0.165, 0.0), (0.170, 0.012), (0.170, 0.128), (0.150, 0.148)], "wood_dark", "matte", tones=tone(0.22, 0.52))


# --- 3. Saat kulesi: bakır boru, birbirine geçen dişliler, çalar saatli direk ---

def _cog(teeth, radius, tooth, half, spokes):
    """İki yüzü de görünen dişli: (çember ve dişler, kollar, göbek)."""
    outer = gear_shape(teeth, radius, tooth)
    n, inner = len(outer), radius * 0.72
    hole = [(x * inner / hypot(x, z), z * inner / hypot(x, z)) for x, z in outer]
    verts = [Vector((x, y, z)) for line, y in ((hole, -half), (outer, -half), (outer, half), (hole, half)) for x, z in line]
    rim = verts, [[n * q + i, n * q + (i + 1) % n, n * ((q + 1) % 4) + (i + 1) % n, n * ((q + 1) % 4) + i] for q in range(4) for i in range(n)]
    arms = joined([placed(box((radius * 0.17, half * 1.4, inner), (0, 0, inner * 0.52), 0.0), (0, 0, 0), (0, tau * k / spokes, 0)) for k in range(spokes)])
    hub = turned([(0, -half * 1.9), (radius * 0.22, -half * 1.3), (radius * 0.25, 0), (radius * 0.22, half * 1.3), (0, half * 1.9)], 10, (0, 0, 0), FACE)
    return rim, arms, hub


def _flange(r, u, w, pipe, half=0.016, color="gold"):
    r.add(turned([(pipe, -half), (pipe + 0.022, -half * 0.7), (pipe + 0.022, half * 0.7), (pipe, half)], 10, (u, 0, w), (0, HALF, 0)), color, "gilt", lift=0.02)


def _pipe(r, w, radius, color, sides=12, lift=0.0):
    verts, faces, ways = tube([(-r.half, 0, w), (r.half, 0, w)], radius, sides)
    r.add((verts, [f for f in faces if len(f) == 4], ways), color, "gilt", tones=tone(0.28 + lift, 0.46))


def gears(r):
    _curb(r)
    r.along([(0.062, 0.120), (0.062, 0.158), (0.050, 0.170)], "iron", "gilt", lift=0.06)
    _pipe(r, 1.040, 0.058, "copper")
    _pipe(r, 0.868, 0.018, "steel", 6)
    marks, bars = r.spots()
    for u in [-0.8, 0.8] if not r.stairs else [-2.2, -0.2, 0.2, 2.2]:
        _flange(r, u, 1.040, 0.056)
    if not r.stairs:
        for s in (-1, 1):  # iki borunun ağız ağza bağlandığı yer
            _flange(r, s * 1.984, 1.040, 0.056, 0.0155, "gold_dark")
    for u in bars:
        r.add(turned([(0.032, 0.160), (0.017, 0.212), (0.017, 0.474), (0.037, 0.506), (0.037, 0.534), (0.017, 0.566), (0.017, 0.990)], 6, (u, 0, 0)), "iron", "gilt", lift=0.10)
    for u in marks:
        for (x, z), teeth, radius, half, spokes, color, dark, spin in (((0.0, 0.0), 12, 0.262, 0.026, 5, "gold", "iron", 0.0), ((-0.418, 0.110), 8, 0.142, 0.022, 4, "copper", "gold_dark", 0.30), ((0.405, -0.150), 8, 0.142, 0.022, 4, "steel", "gold_dark", 0.10)):
            for shape, paint, light in zip(_cog(teeth, radius, 0.040, half, spokes), (color, color, dark), (0.02, -0.06, 0.06)):
                r.hang(placed(shape, (x, 0, z), (0, spin, 0)), u, 0.510, paint, "gilt", lift=light)
        for x, z, a, b in ((-0.418, 0.110, 0.170, 0.868), (0.405, -0.150, 0.170, 0.868)):  # küçük dişlilerin mili
            r.add(tube([(u + x * (0.86 if r.stairs else 1), 0, a), (u + x * (0.86 if r.stairs else 1), 0, b)], 0.014, 6), "iron", "gilt", lift=0.08)
        r.add(tube([(u, 0, 0.170), (u, 0, 0.990)], 0.016, 6), "iron", "gilt", lift=0.08)


def _alarm_clock(add):
    """Çalar saat: iki yüzünde kadran, tepesinde iki çan."""
    z = 0.150
    add(turned([(0.096, -0.062), (0.116, -0.060), (0.126, -0.044), (0.126, 0.044), (0.116, 0.060), (0.096, 0.062)], 20, (0, 0, z), FACE), "copper", "gilt", lift=0.04)
    for s in (-1, 1):
        put = lambda shape: placed(shape, (0, 0, z), (0, 0, 0 if s < 0 else pi))
        add(put(turned([(0.101, 0.0600), (0.099, 0.0650), (0, 0.0660)], 18, (0, 0, 0), FACE)), "cream", "glaze", tones=tone(0.58, 0.20))
        for k in range(4):
            add(put(placed(box((0.011, 0.004, 0.020), (0, -0.0672, 0.080), 0), (0, 0, 0), (0, k * HALF, 0))), "black", "matte", lift=0.0)
        add(put(box((0.014, 0.005, 0.050), (0.022, -0.0690, 0.013), 0, (0, 1.05, 0))), "black", "matte", lift=0.0)
        add(put(box((0.010, 0.005, 0.072), (-0.013, -0.0715, 0.032), 0, (0, -0.38, 0))), "black", "matte", lift=0.04)
        add(put(orb((0.013, 0.008, 0.013), (0, -0.072, 0), 7, 4)), "red_dark", "glaze", lift=0.20)
        add(turned([(0.054, 0.0), (0.056, 0.008), (0.044, 0.032), (0.016, 0.047), (0.010, 0.056), (0, 0.062)], 10, (s * 0.070, 0, z + 0.112), (0, s * 0.52, 0)), "gold", "gilt", lift=0.04)
        add(tube([(s * 0.060, 0, z - 0.100), (s * 0.086, 0, z - 0.146)], [0.016, 0.013], 7), "gold_dark", "gilt", lift=0.04)
    add(tube([(0, 0, z + 0.120), (0, 0, z + 0.172)], 0.007, 6), "steel", "gilt", lift=0.04)
    add(orb((0.022, 0.016, 0.014), (0, 0, z + 0.178), 8, 5), "steel", "gilt", lift=0.08)


def _iron_post(add, half, high):
    k = half / 0.10
    add(box((half * 2.1, half * 2.1, 0.150), (0, 0, 0.075), 0.012), "stone", "matte", tones=tone(0.20, 0.56))
    add(turned([(0.084 * k, 0.145), (0.084 * k, 0.190), (0.062 * k, 0.215), (0.050 * k, 0.260), (0.050 * k, high - 0.16), (0.066 * k, high - 0.13), (0.066 * k, high - 0.10), (0.052 * k, high - 0.08), (0.084 * k, high - 0.02), (0.096 * k, high), (0.096 * k, high + 0.022), (0, high + 0.030)], 12), "iron", "gilt", lift=0.10)
    for z in (0.330, high - 0.220):
        add(turned([(0.050 * k, -0.020), (0.064 * k, -0.018), (0.066 * k, 0.0), (0.064 * k, 0.018), (0.050 * k, 0.020)], 12, (0, 0, z)), "gold", "gilt", lift=0.04)


# --- 4. Portre evi: dövme demir, sivri kemerler, kanat açmış yarasa, hayaletli direk ---

BAT = [(0.0, -0.170), (0.030, -0.105), (0.074, -0.052), (0.112, -0.128), (0.160, -0.036), (0.226, -0.116), (0.276, -0.010), (0.362, -0.070), (0.396, 0.022), (0.480, 0.014),
       (0.404, 0.122), (0.286, 0.176), (0.270, 0.214), (0.236, 0.160), (0.140, 0.086), (0.060, 0.082), (0.074, 0.178), (0.030, 0.128)]


def bat(r):
    _curb(r)
    step = 0.25
    iron = lambda shape, light=0.10: r.add(shape, "iron", "gilt", lift=light)
    r.along([(0.018, 0.196), (0.018, 0.226)], "iron", "gilt", lift=0.08)
    r.along([(0.040, 0.858), (0.052, 0.868), (0.052, 0.892), (0.034, 0.908)], "iron", "gilt", lift=0.14)
    count = round(2 * r.half / step)
    spots = [-r.half + (i + 0.5) * 2 * r.half / count for i in range(count)]
    for u in spots:
        iron(turned([(0.0165, 0.120), (0.0165, 0.928), (0.031, 0.944), (0.014, 0.960), (0.037, 1.000), (0, 1.100)], 4, (u, 0, 0)))
    for a, b in zip(spots[::2], spots[1::2]):  # iki demiri birleştiren sivri kemer, ortasında baklava
        for s, u in ((1, a), (-1, b)):
            iron(wire([(u, 0, 0.630), (u + s * 0.022, 0, 0.752), ((a + b) / 2, 0, 0.862)], 0.0115, 4, 2), 0.14)
        iron(medal([((a + b) / 2 + x * 0.030, 0.694 + z * 0.046) for x, z in ((1, 0), (0, 1), (-1, 0), (0, -1))], 0.014, 0.006), 0.18)
    for u in r.spots()[0]:
        r.hang(medal(BAT + [(-x, z) for x, z in BAT[:0:-1]], 0.032, 0.011), u, 0.470, "black", "gilt", lift=0.16)
        for s in (-1, 1):  # gövdesi iki yüzde de kabarık
            r.hang(orb((0.058, 0.026, 0.118), (0, s * 0.026, -0.022), 9, 6), u, 0.470, "black", "matte", lift=0.24)
            for side in (-1, 1):
                r.hang(orb((0.019, 0.010, 0.021), (side * 0.027, s * 0.050, 0.078), 7, 4), u, 0.470, "yellow", "flame", lift=-0.06)
                r.hang(orb((0.007, 0.005, 0.011), (side * 0.025, s * 0.059, 0.076), 5, 3), u, 0.470, "black", "glaze", lift=-0.10)


def _ghost(add):
    """Direğin üstünde oturan küçük hayalet; dalgalı eteği, iki kolu, şaşkın ağzı var."""
    def skirt(a, rad, z, k):
        return rad * (1 + (0.16 * sin(5 * a) if k < 2 else 0.05 * sin(5 * a) if k < 3 else 0)), z + (0.018 * sin(5 * a + 1.2) if k < 1 else 0)
    add(turned([(0.118, -0.004), (0.104, 0.030), (0.094, 0.080), (0.090, 0.150), (0.086, 0.200), (0.070, 0.246), (0.040, 0.274), (0, 0.284)], 20, wave=skirt), "diamond", "flame", tones=lambda v, t, way: 0.34 + 0.30 * t)
    for s in (-1, 1):
        add(wire([(s * 0.078, -0.016, 0.150), (s * 0.126, -0.052, 0.146), (s * 0.140, -0.086, 0.176)], [0.030, 0.026, 0.016], 8, 2), "diamond", "flame", tones=lambda v, t, way: 0.36 + 0.28 * t)
        add(orb((0.015, 0.010, 0.022), (s * 0.033, -0.083, 0.204), 9, 6), "black", "glaze", lift=-0.06)
        add(orb((0.005, 0.004, 0.006), (s * 0.033 - 0.004, -0.093, 0.212), 5, 3), "white", "matte", lift=0.24)
        add(orb((0.014, 0.006, 0.009), (s * 0.062, -0.073, 0.176), 7, 4), "pink", "matte", lift=0.10)
    add(orb((0.013, 0.008, 0.018), (0, -0.092, 0.164), 9, 6), "black", "matte", lift=-0.10)


def _gothic_post(add, half, high):
    k = half / 0.10
    square = lambda rows, color, kind, **more: add(turned([(h * k * 2 ** 0.5, z) for h, z in rows], 4), color, kind, **more)
    square([(0.109, 0), (0.109, 0.140), (0.088, 0.160)], "stone", "matte", tones=tone(0.20, 0.56))
    a, b = NECK   # incelen yeri sekizgen sütun
    add(turned([(0.120, 0.150), (0.120, a - 0.050), (0.124, a - 0.030), (0.124, a - 0.006), (0.090, a + 0.020), (0.090, b - 0.020), (0.124, b + 0.006), (0.124, b + 0.040)], 8), "iron", "gilt", lift=0.06)
    square([(0.078, b + 0.030), (0.078, high - 0.060), (0.100, high - 0.030), (0.100, high + 0.010), (0.080, high + 0.024), (0, high + 0.024)], "iron", "gilt", lift=0.10)
    for way in range(4):
        put = lambda shape: placed(shape, (0, 0, 0), (0, 0, way * HALF))
        arch = [(-0.042 * k, 0, b + 0.060), (-0.042 * k, 0, high - 0.210), (-0.030 * k, 0, high - 0.150), (0, 0, high - 0.090), (0.030 * k, 0, high - 0.150), (0.042 * k, 0, high - 0.210), (0.042 * k, 0, b + 0.060)]
        add(put(placed(wire(arch, 0.0090 * k ** 0.5, 4, 1), (0, -0.079 * k, 0))), "iron", "gilt", lift=0.24)
        add(placed(turned([(0.022 * k, 0), (0.017 * k, 0.020), (0, 0.105)], 4, (0.082 * k, 0.082 * k, high + 0.008)), (0, 0, 0), (0, 0, way * HALF)), "iron", "gilt", lift=0.16)


# --- 5. Opera: kadife küpeşte, püsküllü farbela, altın lir, maskeli direk ---

def lyre(r):
    _curb(r, "marble", "glaze", 0.06)
    r.along([(0.078, 0.128), (0.078, 0.146), (0.060, 0.156)], "gold", "gilt", lift=0.04)
    r.along([(0.088, 0.955), (0.108, 0.966), (0.108, 0.992), (0.092, 1.004)], "gold", "gilt", lift=0.06)
    r.along([(0.096, 1.000), (0.118, 1.018), (0.122, 1.050), (0.104, 1.080), (0.064, 1.097), (0.0, 1.100)], "red", "matte", tones=tone(0.34, 0.46))
    marks, bars = r.spots()
    # Küpeştenin altından sarkan dilimli kumaş
    per, n = 4, round(2 * r.half / 0.40)
    top, low = [], []
    for k in range(n * per + 1):
        u = -r.half + 2 * r.half * k / (n * per)
        drop = abs(sin(pi * k / per)) ** 0.7
        top.append((u, -0.004, 0.962))
        low.append((u, -0.004 - 0.010 * sin(tau * k / per), 0.905 - 0.052 * drop))
    r.add(cloth([top, low], (0, 0.008, 0)), "red", "matte", lift=0.04)
    for k in range(n + 1):
        u = -r.half + 2 * r.half * k / n
        if abs(u) < r.half - 0.01:
            r.add(turned([(0.010, 0.912), (0.015, 0.896), (0.009, 0.884), (0.020, 0.842)], 5, (u, 0, 0)), "gold", "gilt", lift=0.10)
    for u in bars:
        r.add(turned([(0.042, 0.150), (0.040, 0.178), (0.020, 0.196), (0.046, 0.330), (0.036, 0.430), (0.016, 0.580), (0.016, 0.690), (0.032, 0.712), (0.016, 0.734), (0.022, 0.960)], 7, (u, 0, 0)), "gold", "gilt", tones=tone(0.30, 0.44))
    for u in marks:
        _lyre(lambda shape, *how, **more: r.hang(shape, u, 0.155, *how, **more))


def _lyre(add):
    gold = lambda shape, light=0.04: add(shape, "gold", "gilt", lift=light)
    gold(turned([(0.112, 0.0), (0.112, 0.016), (0.048, 0.048), (0.034, 0.080), (0.050, 0.098)], 10, squash=(1.0, 0.56)))
    gold(orb((0.118, 0.046, 0.070), (0, 0, 0.140), 12, 7), 0.0)
    for s in (-1, 1):
        gold(wire([(s * 0.060, 0, 0.140), (s * 0.186, 0, 0.206), (s * 0.184, 0, 0.350), (s * 0.118, 0, 0.500), (s * 0.160, 0, 0.620), (s * 0.228, 0, 0.624), (s * 0.204, 0, 0.560)], [0.030, 0.030, 0.025, 0.020, 0.019, 0.015, 0.018], 6, 2))
        gold(wire([(s * 0.100, 0, 0.022), (s * 0.300, 0, 0.018), (s * 0.440, 0, 0.096), (s * 0.380, 0, 0.214), (s * 0.302, 0, 0.158), (s * 0.342, 0, 0.122)], [0.010, 0.017, 0.019, 0.016, 0.012, 0.018], 5, 2), 0.0)
    gold(tube([(-0.150, 0, 0.546), (0.150, 0, 0.546)], 0.014, 6), 0.08)
    for x in (-0.054, -0.018, 0.018, 0.054):
        add(tube([(x, 0, 0.190), (x, 0, 0.546)], 0.0044, 3), "silver", "gilt", lift=0.16)
    for s in (-1, 1):
        add(placed(turned([(0.032, 0.0), (0.026, 0.012), (0, 0.018)], 8, (0, 0, 0), FACE), (0, s * 0.041, 0.142), (0, 0, 0 if s < 0 else pi)), "ruby", "jewel", lift=0.10)


def _mask(add, glad):
    """Tiyatro maskesi; önü -Y'ye bakar. glad: gülen, değilse ağlayan."""
    face = smooth_outline([(0.0, 0.118), (0.070, 0.116), (0.104, 0.086), (0.102, 0.010), (0.074, -0.070), (0.0, -0.126), (-0.074, -0.070), (-0.102, 0.010), (-0.104, 0.086), (-0.070, 0.116)], 2)
    way = 1 if glad else -1
    add(domed(face, 0.020, 0.042, (0, 0.010)), "cream" if glad else "gold", "glaze" if glad else "gilt", lift=0.08 if glad else 0.0)
    out = lambda x, z: -0.022 - 0.042 * (1 - min(hypot(x / 0.104, (z - 0.010) / 0.122), 1.0) ** 2.2)
    for s in (-1, 1):
        eye = [(s * (0.046 + 0.030 * cos(t)), 0.030 + way * 0.004 + 0.015 * sin(t) * (1.0 if sin(t) * way > 0 else 0.15)) for t in (tau * k / 10 for k in range(10))]
        add(placed(plate([(x - s * 0.046, z - 0.030) for x, z in eye], 0.010, 0.002), (s * 0.046, out(0.046, 0.030) + 0.006, 0.030), (0, 0, s * 0.34)), "black", "matte", lift=-0.08)
        add(wire([(s * 0.020, out(0.020, 0.064) - 0.002, 0.060 - way * 0.004), (s * 0.048, out(0.048, 0.074) - 0.002, 0.070 + way * 0.006), (s * 0.078, out(0.078, 0.060) + 0.002, 0.058 - way * 0.008)], [0.005, 0.008, 0.004], 5, 2), "gold_dark" if glad else "copper", "gilt", lift=0.0)
        if glad:
            add(orb((0.018, 0.006, 0.013), (s * 0.062, out(0.062, -0.008) + 0.001, -0.008), 8, 5), "pink", "matte", lift=0.04)
    add(turned([(0.010, 0.0), (0.014, 0.014), (0.009, 0.036), (0, 0.044)], 8, (0, out(0, 0.0) + 0.006, 0.0), (HALF - 0.5, 0, 0)), "cream" if glad else "gold", "glaze" if glad else "gilt", lift=0.02)
    grin = [(x, -0.054 - way * 0.024 * (1 - (x / 0.050) ** 2) + 0.010 * way) for x in (-0.050, -0.030, 0.0, 0.030, 0.050)]
    grin += [(x, z + way * (0.020 if abs(x) < 0.04 else 0.008)) for x, z in grin[::-1]]
    add(plate(grin, 0.056, 0.002, centre=(0, -0.056)), "black", "matte", lift=-0.08)


def _opera_post(add, half, high):
    k = half / 0.10
    square = lambda rows, color, kind, **more: add(turned([(h * k * 2 ** 0.5, z) for h, z in rows], 4), color, kind, **more)
    square([(0.106, 0), (0.106, 0.130), (0.094, 0.152), (0.080, 0.160)], "marble", "glaze", tones=tone(0.26, 0.56))
    a, b = NECK   # incelen yeri yuvarlak sütun, altında üstünde yaldız bilezik
    add(turned([(0.112, 0.152), (0.118, a - 0.040), (0.092, a + 0.010), (WAIST, a + 0.050), (WAIST, b - 0.120), (0.088, b - 0.030), (0.106, b + 0.010), (0.106, b + 0.040)], 12), "marble", "glaze", tones=tone(0.30, 0.50))
    for z in (a - 0.070, b + 0.016):
        add(turned([(0.110, z - 0.020), (0.128, z - 0.014), (0.128, z + 0.014), (0.110, z + 0.020)], 12), "gold", "gilt", lift=0.04)
    square([(0.078, b + 0.032), (0.078, high - 0.060)], "marble", "glaze", tones=tone(0.26, 0.56))
    square([(0.080, high - 0.066), (0.092, high - 0.050), (0.104, high - 0.026), (0.104, high + 0.014), (0.090, high + 0.026), (0, high + 0.026)], "gold", "gilt", lift=0.04)
    for way in range(4):
        put = lambda shape: placed(shape, (0, 0, 0), (0, 0, way * HALF))
        panel = [(-0.050 * k, b + 0.066), (0.050 * k, b + 0.066), (0.050 * k, high - 0.120), (0.036 * k, high - 0.092), (-0.036 * k, high - 0.092), (-0.050 * k, high - 0.120)]
        add(put(wire([(x, -0.079 * k, z) for x, z in panel], 0.0070 * k ** 0.5, 5, 1, closed=True)), "gold", "gilt", lift=0.08)
        add(put(placed(domed(circle(0.024 * k, 10, squash=1.7), 0.004, 0.012, (0, 0)), (0, -0.077 * k, (high + b - 0.026) / 2))), "ruby", "jewel", lift=0.10)


def _masks(add):
    """Direğin tepesinde sırt sırta iki maske: bir yüz güler, öteki ağlar."""
    add(turned([(0.062, -0.006), (0.050, 0.016), (0.020, 0.030), (0.016, 0.062), (0.024, 0.074)], 12), "gold", "gilt", lift=0.04)
    for glad, way in ((True, 0.0), (False, pi)):
        _mask(lambda shape, *how, **more: add(placed(placed(shape, (0, -0.004, 0.196), (0.04, 0, 0)), (0, 0, 0), (0, 0, way)), *how, **more), glad)
    for s in (-1, 1):  # kurdelesi
        rows = [[(s * (0.088 + 0.028 * t + 0.012 * sin(5 * t)), y, 0.236 - 0.190 * t) for y in (-0.016, 0.016)] for t in (0, 0.25, 0.5, 0.75, 1.0)]
        add(cloth(rows, (s * 0.006, 0, 0)), "red", "matte", lift=0.10)


# --- 6. Korsan kalesi: küpeşte, tornalı gemi parmaklığı, dümen, halat, papağanlı direk ---

def _hemp(add, points, r=0.018, sides=6, steps=3, lift=0.0):
    """Halat: bükümü açıklı koyulu halkalardan okunur."""
    add(wire(points, r, sides, steps), "cream", "matte", tones=lambda v, t, way: 0.30 + lift + 0.14 * sin(62 * (v.x + v.y) + 62 * v.z + 3 * way.z))


def helm(r):
    _sill(r)
    r.along([(0.080, 0.962), (0.122, 0.978), (0.134, 1.010), (0.134, 1.052), (0.112, 1.084), (0.066, 1.100)], "wood_dark", "matte", tones=tone(0.28, 0.52))
    marks, bars = r.spots()
    for u in bars:
        r.add(turned([(0.056, 0.140), (0.056, 0.180), (0.034, 0.202), (0.064, 0.370), (0.056, 0.480), (0.031, 0.660), (0.031, 0.722), (0.052, 0.750), (0.032, 0.780), (0.046, 0.970)], 7, (u, 0, 0)), "wood", "matte", tones=tone(0.24, 0.52))
    for u in marks:
        _helm(lambda shape, *how, **more: r.hang(shape, u, 0.555, *how, **more))
        for s in (-1, 1):  # küpeştenin altındaki kamaya halat kangalı asılı
            at = u + s * 0.60
            r.add(turned([(0, 0.826), (0.016, 0.840), (0.020, 0.968)], 6, (at, 0, 0)), "wood_light", "matte", lift=0.04)
            for j in (-1, 1):
                loop = [(at + sin(a) * (0.060 + 0.008 * j), j * 0.016, 0.752 + cos(a) * (0.150 + 0.010 * j)) for a in (tau * i / 12 for i in range(12))]
                r.add(tube(loop, 0.0145, 5, closed=True), "cream", "matte", tones=lambda v, t, way: 0.36 + 0.13 * sin(70 * (v.x + v.y + v.z)))


def _helm(add):
    """İki yüzü de görünen dümen."""
    add(ring(0.235, 0.031, (0, 0, 0), 18, FACE, 6), "wood", "matte", lift=0.02)
    for s in (-1, 1):
        add(ring(0.235, 0.0090, (0, s * 0.028, 0), 18, FACE, 4), "gold", "gilt", lift=0.06)
    for i in range(8):
        add(placed(turned([(0.016, 0.050), (0.021, 0.136), (0.014, 0.206), (0.014, 0.272), (0.021, 0.318), (0.016, 0.352), (0, 0.360)], 5), (0, 0, 0), (0, tau * (i + 0.5) / 8, 0)), "wood_light", "matte", lift=0.0)
    add(turned([(0, -0.052), (0.046, -0.040), (0.066, -0.028), (0.066, 0.028), (0.046, 0.040), (0, 0.052)], 12, (0, 0, 0), FACE), "gold", "gilt", lift=0.02)


def _ship_post(add, half, high):
    k, (a, b) = half / 0.10, NECK
    neck, rope = min(0.075 * k, WAIST), min(0.096 * k, HEAD)
    body = min(0.075 * k, rope - 0.032)   # halatın sarıldığı yer
    shaft = [(0.076 * k, a - 0.008), (neck, a + 0.030)] + ([(neck, b - 0.150), (body, b - 0.020), (body, 0.880)] if neck < body else [])
    add(turned([(0.106 * k, 0), (0.106 * k, 0.130), (0.090 * k, 0.156), (0.080 * k, 0.166)] + shaft + [(0.075 * k, high - 0.120), (0.092 * k, high - 0.096), (0.108 * k, high - 0.060), (0.110 * k, high - 0.006), (0.096 * k, high + 0.020), (0, high + 0.030)], 14), "wood", "matte", tones=tone(0.24, 0.52))
    add(turned([(rope * 0.76, 0.680)] + [q for j in range(5) for q in ((rope, 0.692 + 0.034 * j), (rope, 0.708 + 0.034 * j), (rope * 0.875, 0.717 + 0.034 * j))] + [(rope * 0.76, 0.860)], 14), "cream", "matte", tones=lambda v, t, way: 0.20 + 0.40 * t + 0.08 * sin(9 * atan2(way.y, way.x) + 60 * v.z))
    add(turned([(0.080 * k, 0.236), (0.088 * k, 0.240), (0.088 * k, 0.276), (0.080 * k, 0.280)], 14), "iron", "gilt", lift=0.12)


def _parrot(add):
    """Direğe tünemiş papağan."""
    add(turned([(0.030, 0.0), (0.062, 0.028), (0.078, 0.080), (0.074, 0.130), (0.056, 0.176), (0.040, 0.200)], 12, (0, 0.006, 0.012), (-0.10, 0, 0), (0.94, 1.0)), "green", "matte", tones=tone(0.32, 0.50))
    add(orb((0.056, 0.030, 0.064), (0, -0.056, 0.092), 10, 7), "yellow", "matte", lift=0.0)
    add(orb((0.058, 0.060, 0.056), (0, -0.022, 0.232), 12, 8), "red_dark", "matte", lift=0.26)
    add(turned([(0.026, 0.0), (0.027, 0.014), (0.019, 0.040), (0.008, 0.058), (0, 0.064)], 8, (0, -0.072, 0.230), (HALF + 0.75, 0, 0), (0.8, 1.0)), "yellow", "glaze", lift=-0.04)
    add(orb((0.014, 0.014, 0.010), (0, -0.074, 0.206), 7, 5), "black", "matte", lift=0.06)
    for s in (-1, 1):
        add(orb((0.008, 0.020, 0.020), (s * 0.048, -0.040, 0.240), 9, 6), "white", "matte", lift=0.12)
        add(orb((0.006, 0.010, 0.011), (s * 0.054, -0.046, 0.242), 8, 5), "black", "glaze", lift=-0.06)
        wing = smooth_outline([(-0.034, 0.066), (0.030, 0.070), (0.044, 0.010), (0.020, -0.070), (-0.006, -0.110), (-0.026, -0.050), (-0.042, 0.010)], 2)
        add(placed(domed(wing, 0.008, 0.014, (0, 0)), (s * 0.068, 0.014, 0.112), (0.14, 0, s * HALF)), "blue", "matte", lift=0.0)
        add(placed(domed([(x * 0.72, z * 0.46 + 0.040) for x, z in wing], 0.0185, 0.010, (0, 0.040)), (s * 0.073, 0.014, 0.112), (0.14, 0, s * HALF)), "yellow", "matte", lift=0.0)
        for x in (-0.014, 0.0, 0.014):
            add(wire([(s * 0.030 + x, -0.020, 0.026), (s * 0.030 + x * 1.5, -0.052, 0.010), (s * 0.030 + x * 1.5, -0.070, -0.008)], [0.009, 0.009, 0.006], 5, 1), "orange", "matte", lift=-0.06)
    for x, color, long in ((-0.022, "blue", 0.150), (0.022, "blue", 0.150), (0.0, "red_dark", 0.190)):
        add(placed(medal([(-0.016, 0.0), (0.016, 0.0), (0.018, -long * 0.7), (0.0, -long), (-0.018, -long * 0.7)], 0.005, 0.003), (x, 0.070 if x else 0.0765, 0.050), (-0.42, 0, 0)), color, "matte", lift=0.0 if x else 0.16)
    for a, long in ((-0.5, 0.040), (0.0, 0.056), (0.5, 0.040)):
        add(placed(turned([(0.010, 0), (0.008, long * 0.6), (0, long)], 5), (0, 0.002, 0.278), (-0.5, a, 0)), "red_dark", "matte", lift=0.28)


# --- 7. Buz şatosu: karlı kaide, kristaller, kar tanesi, kardan adamlı direk ---

def _ice(v, t, way):
    return 0.46 + 0.34 * t + 0.12 * way.x + 0.10 * way.z


def _powder(v, t, way):
    """Karın tonu: üstü parlak, altı mavimsi gölge."""
    return 0.60 + 0.26 * way.z


def _crystal(add, u, v, low, high, r, lean, turn):
    tip = high - low
    add(placed(turned([(r * 0.72, -0.02), (r, tip * 0.26), (r * 0.86, tip * 0.74), (0, tip)], 6), (u, v, low), (0, lean, turn), (1, 1, 1)), "blue", "jewel", tones=_ice)


def frost(r):
    dice = random.Random(7)
    _curb(r, "stone", "matte", 0.06)
    k = 0.44 if r.stairs else 1.0
    soft = lambda u: 1 + 0.16 * sin(tau * u / 1.0 + 0.8) + 0.10 * sin(tau * u / 0.571)
    r.along([(0.212 * k, 0.108), (0.222 * k, 0.136), (0.170 * k, 0.172), (0.0, 0.190)], "white", "matte", cuts=14 if not r.stairs else 18, wave=lambda u, v, w: (v * (0.90 + 0.10 * soft(u)), w + (0.018 * (soft(u) - 1) * 4 if w > 0.15 else 0)), tones=_powder)
    r.along([(0.040, 0.946), (0.080, 0.972), (0.080, 1.018), (0.050, 1.040)], "blue", "jewel", tones=_ice)
    r.along([(0.086, 1.018), (0.104, 1.036), (0.100, 1.062), (0.062, 1.084), (0.0, 1.092)], "white", "matte", cuts=14 if not r.stairs else 18, wave=lambda u, v, w: (v * soft(u), w - (0.030 * (soft(u) - 0.9) if w < 1.03 else 0) + 0.006 * (soft(u) - 1)), tones=_powder)
    marks, bars = r.spots()
    for u in bars:
        side = dice.choice((-1, 1))
        _crystal(r.add, u, 0, 0.150, 0.985, 0.046, dice.uniform(-0.03, 0.03), 0.3)
        _crystal(r.add, u + side * 0.066, 0.026, 0.150, dice.uniform(0.44, 0.58), 0.034, side * 0.20, 0.9)
        _crystal(r.add, u - side * 0.060, -0.024, 0.150, dice.uniform(0.30, 0.42), 0.030, -side * 0.24, 0.1)
    for i in range(9 if not r.stairs else 11):  # küpeşteden sarkan buzlar
        u = r.half * (2 * (i + 0.5) / (9 if not r.stairs else 11) - 1)
        long = (0.10, 0.17, 0.08, 0.13)[i % 4]
        r.add(turned([(0, -long), (0.010, -long * 0.5), (0.020, 0.0)], 5, (u, (0.030, -0.034)[i % 2] * k, 0.966)), "blue", "jewel", tones=_ice)
    for u in marks:
        r.hang(medal(_flake(0.335), 0.026, 0.008), u, 0.570, "diamond", "jewel", tones=lambda v, t, way: 0.40 + 0.40 * t)
        for s in (-1, 1):
            r.hang(placed(turned([(0.060, 0.0), (0.052, 0.014), (0, 0.022)], 6, (0, 0, 0), FACE), (0, s * 0.024, 0), (0, 0, 0 if s < 0 else pi)), u, 0.570, "blue", "jewel", lift=0.10)


def _flake(r):
    """Altı kollu kar tanesi."""
    arm = [(0.020, 0.100), (0.020, 0.40), (0.120, 0.52), (0.140, 0.47), (0.160, 0.56), (0.020, 0.50 + 0.10), (0.020, 0.70), (0.100, 0.80), (0.130, 0.86), (0.026, 0.84), (0.026, 0.92)]
    arm = [(0.045, 0.16), (0.045, 0.42), (0.200, 0.56), (0.200, 0.68), (0.045, 0.56), (0.045, 0.72), (0.145, 0.81), (0.145, 0.92), (0.045, 0.85), (0.040, 0.96)]
    out = []
    for i in range(6):
        a = tau * i / 6
        for x, z in [(-x, z) for x, z in arm] + [(0, 1.02)] + arm[::-1]:
            out.append(((x * cos(a) + z * sin(a)) * r, (z * cos(a) - x * sin(a)) * r))
    return out


def _ice_post(add, half, high):
    k = half / 0.10
    add(turned([(0.106 * k * 1.08, 0), (0.106 * k * 1.08, 0.130), (0.088 * k, 0.160)], 8), "stone", "matte", tones=tone(0.26, 0.56))
    add(turned([(0.084 * k, 0.150), (min(0.073 * k, 0.086), NECK[0]), (min(0.070 * k, WAIST), 0.390), (min(0.069 * k, 0.096), 0.490), (0.073 * k, NECK[1]), (0.086 * k, high - 0.090), (0.096 * k, high - 0.030), (0.090 * k, high)], 6), "blue", "jewel", tones=_ice)
    for j in range(4):
        a = tau * j / 4 + 0.5
        add(placed(turned([(0.030 * k, 0), (0.032 * k, 0.06), (0, (0.145, 0.12, 0.15, 0.13)[j])], 6), (cos(a) * 0.088 * k, sin(a) * 0.088 * k, 0.140), (-sin(a) * 0.16, cos(a) * 0.16, 0)), "blue", "jewel", tones=_ice)
    add(turned([(0.070 * k, high - 0.022), (0.106 * k, high - 0.010), (0.112 * k, high + 0.014), (0.090 * k, high + 0.036), (0, high + 0.046)], 14, wave=lambda a, rad, z, q: (rad * (1 + 0.06 * sin(3 * a + q)), z - (0.016 * max(sin(2 * a + 1), 0) if q == 1 else 0))), "white", "matte", tones=_powder)


def _snow_child(add):
    """Direğe yapılmış küçük kardan adam; atkısı şatonun renginde, şapkası bir kova."""
    for r, z in ((0.100, 0.082), (0.072, 0.218)):
        add(orb((r, r, r * 0.94), (0, 0, z), 14, 9), "white", "matte", tones=_powder)
    add(turned([(0.014, 0.0), (0.014, 0.010), (0, 0.078)], 7, (0, -0.064, 0.218), (HALF + 0.08, 0, 0)), "orange", "matte", lift=0.02)
    for s in (-1, 1):
        add(orb((0.0105, 0.008, 0.0125), (s * 0.027, -0.064, 0.242), 7, 5), "black", "glaze", lift=-0.04)
        add(wire([(s * 0.086, -0.004, 0.110), (s * 0.140, -0.016, 0.146), (s * 0.170, -0.018, 0.182)], [0.0070, 0.0060, 0.0040], 5, 1), "wood_dark", "matte", lift=0.0)
        add(tube([(s * 0.146, -0.016, 0.152), (s * 0.172, -0.030, 0.158)], [0.0050, 0.0030], 4), "wood_dark", "matte", lift=0.0)
    add(wire([(-0.026, -0.065, 0.196), (0, -0.071, 0.186), (0.026, -0.065, 0.196)], [0.004, 0.006, 0.004], 5, 2), "black", "matte", lift=0.0)
    add(ring(0.066, 0.0165, (0, 0, 0.158), 14, tube_sides=6), "red", "matte", lift=0.04)
    add(cloth([[(0.030, -0.078, 0.158), (0.060, -0.066, 0.158)], [(0.034, -0.108, 0.116), (0.068, -0.094, 0.116)], [(0.040, -0.106, 0.060), (0.076, -0.092, 0.062)]], (0, 0.010, 0)), "red", "matte", lift=0.08)
    for z in (0.110, 0.064):
        add(orb((0.0100, 0.0070, 0.0100), (0, -0.098, z), 7, 5), "black", "matte", lift=0.04)
    add(turned([(0.060, 0.0), (0.064, 0.006), (0.060, 0.012), (0.052, 0.014), (0.044, 0.076), (0.040, 0.080), (0, 0.080)], 12, (0.006, 0.006, 0.272), (-0.10, 0.16, 0)), "steel", "gilt", lift=0.04)


# --- 8. Oyuncak şatosu: tahta küpler, kalemler, cetvel, abaküs, ayıcıklı direk ---

PAINTS = ("red_dark", "yellow", "blue", "green", "orange", "teal")
BRIGHT = {"red_dark": 0.24, "yellow": 0.0, "blue": 0.06, "green": 0.08, "orange": 0.02, "teal": 0.10}


def abacus(r):
    count = 8 if not r.stairs else 11
    long = 2 * r.half / count
    for i in range(count):
        color = PAINTS[(i * 2 + i // 3) % 4] if not r.stairs else PAINTS[i % 4]
        u = -r.half + (i + 0.5) * long
        shape = box((long - 0.008, 0.184 if r.stairs else 0.400, 0.306 if r.stairs else 0.150), (u, 0, -0.017 if r.stairs else 0.075), 0.016)
        r.add(shape, color, "glaze", tones=tone(0.20 + BRIGHT[color], 0.48))
    r.along([(0.026, 0.930), (0.032, 0.938), (0.032, 1.088), (0.024, 1.100)], "yellow", "glaze", tones=tone(0.34, 0.34))
    _ruler(r)
    marks, _ = r.spots()
    free = [u for u in ((-1.875 + 0.25 * i) for i in range(16)) if abs(u) > 0.70] if not r.stairs else [-2.55, -2.25, -1.95, -0.45, -0.15, 0.15, 0.45, 1.95, 2.25, 2.55]
    for i, u in enumerate(free):
        color = ("red_dark", "blue", "yellow", "green", "orange")[i % 5]
        # Silgi, teneke bilezik, gövde, yontulmuş tahta, uç: tek parça, her halkası kendi renginde.
        pen = turned([(0.040, 0.140), (0.040, 0.200), (0.040, 0.250), (0.042, 0.262), (0.042, 0.760), (0.016, 0.868), (0, 0.944)], 6, (u, 0, 0))
        hues = [q for q in ("pink", "silver", "silver", color, "wood_light", color) for _ in range(6)] + ["pink"] * (len(pen[1]) - 36)
        r.add(pen, hues, "glaze", tones=tone(0.28 + BRIGHT[color] * 0.6, 0.42))
    for u in marks:
        _abacus(lambda shape, *how, **more: r.hang(shape, u, 0.540, *how, **more))


def _ruler(r):
    """Cetvelin çizgileri ve metreleri; iki yüzünde de okunur."""
    quad = lambda u, w, wide, tall, s: ([Vector((u + a * wide / 2, s * 0.0335, w + b * tall / 2)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))][::-s], [[0, 1, 2, 3]])
    n = round(2 * r.half / 0.1)
    for s in (-1, 1):
        lines = []
        for i in range(n):
            u = -r.half + (i + 0.5) * 2 * r.half / n
            tall = 0.066 if i % 5 == 2 else 0.038
            lines.append(quad(u, 0.944 + tall / 2, 0.011, tall, s))
        r.add(joined(lines), "black", "matte", tones=tone(0.30, 0.0))
        spots = [(u, str(k + 1)) for k, u in enumerate((-1.5, -0.5, 0.5, 1.5))] if not r.stairs else [(u, str(k + 1)) for k, u in enumerate((-2.0, -1.0, 0.0, 1.0, 2.0))]
        for u, text in spots:
            for path in _digit(text):
                r.add(([Vector((u - s * x, s * 0.0335, 1.046 + z)) for x, z in path[0]], path[1]), "red_dark", "matte", tones=tone(0.60, 0.0))


DIGITS = {"1": ("010", "110", "010", "010", "111"), "2": ("111", "001", "111", "100", "111"), "3": ("111", "001", "111", "001", "111"), "4": ("101", "101", "111", "001", "001"), "5": ("111", "100", "111", "001", "111"),
          "6": ("111", "100", "111", "101", "111"), "7": ("111", "001", "010", "010", "010"), "8": ("111", "101", "111", "101", "111"), "9": ("111", "101", "111", "001", "111"), "0": ("111", "101", "101", "101", "111")}


def _digit(text, cell=0.0125):
    """Rakamın kareleri, tek parça."""
    verts, faces = [], []
    for row, bits in enumerate(DIGITS[text]):
        for column, bit in enumerate(bits):
            if bit == "1":
                x, z = (column - 1.5) * cell, (2.5 - row - 1) * cell
                faces.append([len(verts) + k for k in range(4)])
                verts += [(x, z), (x + cell, z), (x + cell, z + cell), (x, z + cell)]
    return [(verts, faces)]


def _abacus(add):
    for s in (-1, 1):
        add(box((0.056, 0.070, 0.780), (s * 0.560, 0, 0.0), 0.012), "wood_light", "matte", tones=tone(0.28, 0.48))
        add(turned([(0.040, 0.0), (0.040, 0.020), (0, 0.030)], 8, (s * 0.588, 0, 0.300), (0, s * HALF, 0)), "red_dark", "glaze", lift=0.22)
    rows = (("red_dark", (-0.44, -0.32, -0.20, 0.34)), ("yellow", (-0.44, 0.02, 0.14, 0.43)), ("blue", (-0.44, -0.32, 0.22, 0.43)))
    for (color, spots), z in zip(rows, (0.230, 0.0, -0.230)):
        add(tube([(-0.545, 0, z), (0.545, 0, z)], 0.0100, 5), "steel", "gilt", lift=0.06)
        for x in spots:
            add(turned([(0.014, -0.050), (0.070, -0.020), (0.070, 0.020), (0.014, 0.050)], 9, (x, 0, z), (0, HALF, 0)), color, "glaze", tones=tone(0.30 + BRIGHT[color], 0.40))


def _block_post(add, half, high):
    """Üst üste küp, silindir, küp; küplerin yüzlerinde yıldız, kalp, daire."""
    star = [(sin(pi * i / 5) * (1.0 if i % 2 == 0 else 0.46), cos(pi * i / 5) * (1.0 if i % 2 == 0 else 0.46)) for i in range(10)]
    a, b = NECK
    for i, (low, top, turn, wide) in enumerate(((0.0, a, 0.06, half), (b, high, -0.07, min(half, 0.128)))):
        put = lambda shape: placed(shape, (0, 0, (low + top) / 2), (0, 0, turn))
        add(put(box((wide * 1.96, wide * 1.96, top - low - 0.004), (0, 0, 0), wide * 0.16)), "wood_light", "matte", tones=tone(0.34, 0.44))
        for way in range(4):
            k = (i * 2 + way) % 3
            color, shape = ("blue", "red_dark", "green")[k], (star, heart(1.0, n=12), circle(0.86, 12))[k]
            size = min(wide, (top - low) / 2) * 0.62
            add(put(placed(placed(plate([(x * size, z * size) for x, z in shape], 0.008, 0.003), (0, -wide * 0.98 + 0.001, 0)), (0, 0, 0), (0, 0, way * HALF))), color, "glaze", lift=BRIGHT[color])
    add(turned([(0.112, a), (0.118, a + 0.010), (0.100, a + 0.030), (WAIST, a + 0.060), (WAIST, b - 0.130), (0.100, b - 0.050), (0.120, b - 0.030), (0.120, b - 0.010), (0.112, b)], 12), "yellow", "glaze", tones=tone(0.28 + BRIGHT["yellow"], 0.40))


def _teddy(add):
    """Küpün üstünde oturan ayıcık."""
    fur = lambda shape, light=0.0: add(shape, "leather", "matte", tones=tone(0.40 + light, 0.42))
    fur(orb((0.076, 0.066, 0.080), (0, 0.006, 0.076), 12, 8))
    add(orb((0.050, 0.020, 0.056), (0, -0.052, 0.072), 9, 6), "cream", "matte", lift=-0.06)
    fur(orb((0.082, 0.074, 0.074), (0, -0.004, 0.206), 14, 9))
    add(orb((0.038, 0.030, 0.029), (0, -0.068, 0.190), 10, 7), "cream", "matte", lift=-0.04)
    add(orb((0.014, 0.010, 0.010), (0, -0.096, 0.202), 7, 5), "black", "glaze", lift=0.0)
    add(wire([(-0.014, -0.094, 0.182), (0, -0.098, 0.176), (0.014, -0.094, 0.182)], 0.0030, 4, 2), "black", "matte", lift=0.0)
    for s in (-1, 1):
        fur(orb((0.030, 0.018, 0.030), (s * 0.062, 0.004, 0.266), 9, 6))
        add(orb((0.018, 0.008, 0.018), (s * 0.062, -0.013, 0.266), 8, 5), "pink", "matte", lift=0.06)
        add(orb((0.0100, 0.0075, 0.0115), (s * 0.030, -0.070, 0.222), 7, 5), "black", "glaze", lift=-0.06)
        fur(placed(orb((0.028, 0.030, 0.054), (0, 0, 0), 9, 6), (s * 0.082, -0.030, 0.098), (0.70, s * 0.30, 0)))
        fur(placed(orb((0.032, 0.056, 0.032), (0, 0, 0), 9, 6), (s * 0.050, -0.072, 0.030), (0, 0, s * 0.30)))
        add(orb((0.020, 0.008, 0.020), (s * 0.066, -0.123, 0.032), 8, 5), "cream", "matte", lift=-0.06)
        add(placed(domed([(x * 0.040, z * 0.040) for x, z in ((0.0, -0.20), (0.70, -0.78), (1.05, -0.30), (1.05, 0.40), (0.70, 0.80), (0.0, 0.20))], 0.005, 0.008, (0.024, 0.0), (1.0, 0.6)), (0, -0.064, 0.140), (0, 0 if s > 0 else pi, 0)), "red", "matte", lift=0.08)
    add(orb((0.011, 0.009, 0.012), (0, -0.074, 0.140), 7, 5), "red", "matte", lift=0.14)


# --- 9. Simyacı: bakır borular, askıda deney tüpleri, kaynayan balon şişe, iksirli direk ---

GLASS = lambda v, t, way: 0.27 + 0.20 * t
LIQUIDS = ("emerald", "amethyst", "orange", "teal", "pink")


def flasks(r):
    _curb(r)
    r.along([(0.058, 0.124), (0.058, 0.150), (0.046, 0.160)], "copper", "gilt", lift=0.02)
    _pipe(r, 1.042, 0.054, "copper")
    marks, _ = r.spots()
    spots = [-1.875 + 0.25 * i for i in range(16)] if not r.stairs else [-2.55 + 0.30 * i for i in range(18)]
    spots = [u for u in spots if all(abs(u - m) > 0.48 for m in marks)]
    for w in (0.400, 0.760):
        r.along([(0.044, w - 0.010), (0.050, w - 0.004), (0.050, w + 0.004), (0.044, w + 0.010)], "wood_dark", "matte", lift=0.04)
    for u in ((-0.56, 0.56, -2.0, 2.0) if not r.stairs else (-1.78, -0.62, 0.62, 1.78)):
        if abs(u) < r.half:
            r.add(turned([(0.026, 0.150), (0.014, 0.176), (0.014, 0.990)], 7, (u, 0, 0)), "copper", "gilt", lift=0.04)
            _flange(r, u, 1.042, 0.052)
    for i, u in enumerate(spots):
        color = LIQUIDS[(i * 2 + i // 5) % 5]
        full = (0.56, 0.68, 0.48, 0.62, 0.52, 0.72)[i % 6]
        r.add(turned([(0, 0.232), (0.030, 0.248), (0.040, 0.280), (0.040, full)], 7, (u, 0, 0)), color, "flame", tones=lambda v, t, way: 0.30 + 0.34 * t)
        r.add(turned([(0.040, full), (0.040, 0.862), (0.051, 0.874), (0.046, 0.888)], 7, (u, 0, 0)), "diamond", "jewel", tones=GLASS)
        r.add(turned([(0.030, 0.880), (0.034, 0.916), (0.024, 0.930)], 6, (u, 0, 0)), "wood_light", "matte", lift=0.0)
    for k, u in enumerate(marks):
        color = ("emerald", "amethyst")[k % 2]
        flask = lambda shape, *how, **more: r.hang(shape, u, 0.170, *how, **more)
        flask(turned([(0.090, 0.0), (0.166, 0.044), (0.216, 0.126), (0.222, 0.196), (0.208, 0.256)], 13), color, "flame", tones=lambda v, t, way: 0.28 + 0.32 * t)
        flask(turned([(0.208, 0.256), (0.176, 0.318), (0.106, 0.374), (0.052, 0.424), (0.046, 0.600), (0.063, 0.612), (0.058, 0.632)], 13), "diamond", "jewel", tones=GLASS)
        flask(turned([(0.036, 0.622), (0.042, 0.680), (0.030, 0.700)], 8), "wood_light", "matte", lift=0.0)
        flask(ring(0.226, 0.0130, (0, 0, 0.190), 14, tube_sides=4), "copper", "gilt", lift=0.08)
        for s in (-1, 1):
            flask(tube([(s * 0.232, 0, 0.190), (s * 0.340, 0, 0.214), (s * 0.470, 0, 0.230)], 0.011, 6), "copper", "gilt", lift=0.06)
            flask(wire([(s * 0.300, 0, 0.000), (s * 0.420, 0, 0.040), (s * 0.440, 0, 0.130), (s * 0.366, 0, 0.160), (s * 0.330, 0, 0.110), (s * 0.366, 0, 0.084)], [0.010, 0.012, 0.012, 0.010, 0.009, 0.014], 4, 2), "copper", "gilt", lift=0.06)
            flask(placed(orb((0.014, 0.006, 0.040), (0, 0, 0), 6, 4), (-s * 0.108, s * 0.142, 0.300), (s * 0.80, 0, 0)), "white", "jewel", lift=0.20)  # camın parıltısı
            flask(joined([orb(b, (x, s * 0.196, z), 6, 4) for b, x, z in ((0.020, -0.050, 0.150), (0.013, 0.030, 0.196), (0.016, 0.070, 0.120))]), "white", "jewel", lift=0.10)


def _copper_post(add, half, high):
    k = half / 0.10
    pipe = lambda z: min(0.056 * k, WAIST + 0.016 * min(max((z - 0.440) / 0.120, 0), 1))
    add(turned([(0.106 * k * 1.06, 0), (0.106 * k * 1.06, 0.126), (0.090 * k, 0.156)], 8), "stone", "matte", tones=tone(0.20, 0.56))
    add(turned([(0.074 * k, 0.150), (0.074 * k, 0.190), (pipe(0.214), 0.214), (pipe(0.440), 0.440), (pipe(0.560), 0.560), (0.056 * k, high - 0.130), (0.072 * k, high - 0.106), (0.096 * k, high - 0.070), (0.100 * k, high - 0.020), (0.092 * k, high), (0, high)], 14), "copper", "gilt", lift=0.04)
    for z in (0.320, 0.560, 0.800):
        if z < high - 0.14:
            r = pipe(z)
            add(turned([(r, -0.018), (r + 0.012 * k, -0.016), (r + 0.012 * k, 0.016), (r, 0.018)], 14, (0, 0, z)), "gold_dark", "gilt", lift=0.08)


def _elixir(add):
    """Kaynayan iksir şişesi."""
    add(turned([(0.058, 0.0), (0.096, 0.030), (0.118, 0.080), (0.114, 0.124)], 16), "emerald", "flame", tones=lambda v, t, way: 0.28 + 0.34 * t)
    add(turned([(0.114, 0.124), (0.092, 0.168), (0.052, 0.204), (0.036, 0.226), (0.034, 0.276), (0.048, 0.284), (0.048, 0.298), (0.030, 0.300)], 16), "diamond", "jewel", tones=GLASS)
    add(turned([(0.030, 0.292), (0.036, 0.326), (0.028, 0.338), (0, 0.338)], 10), "wood_light", "matte", lift=0.0)
    add(ring(0.0385, 0.0070, (0, 0, 0.232), 12, tube_sides=5), "gold", "gilt", lift=0.06)
    dice = random.Random(3)
    for i in range(7):
        a, z = tau * i / 7 + dice.uniform(-0.3, 0.3), dice.uniform(0.034, 0.112)
        rad = 0.104 if z < 0.05 else 0.116
        add(orb(dice.uniform(0.008, 0.014), (cos(a) * rad, sin(a) * rad, z), 7, 5), "yellow", "flame", lift=-0.10)
    for s in (-1, 1):  # etiketinde yıldız
        star = [(sin(pi * i / 5) * (0.034 if i % 2 == 0 else 0.015), cos(pi * i / 5) * (0.034 if i % 2 == 0 else 0.015)) for i in range(10)]
        add(placed(placed(plate(star, 0.008, 0.003), (0, -0.114, 0.090), (0.10, 0, 0)), (0, 0, 0), (0, 0, 0 if s < 0 else pi)), "gold", "gilt", lift=0.10)


# --- 10. Ejderha şatosu: bazalt, demir alevler, pullu sırt, kor tutan pençeli direk ---

def _blade(high, wide, bend, steps=(0.0, 0.16, 0.36, 0.58, 0.80)):
    """Kıvrılarak yükselen alev yaprağı."""
    mid = lambda t: bend * sin(pi * (t * 1.25)) * (0.35 + t)
    half = lambda t: wide * (0.55 + 1.35 * t) * (1 - t) ** 0.8 + 0.004
    left = [(mid(t) - half(t), high * t) for t in steps]
    right = [(mid(t) + half(t), high * t) for t in steps]
    return right + [(mid(1.0), high)] + left[::-1]


def flames(r):
    dice = random.Random(11)
    if r.stairs:
        _curb(r, "black", "matte", 0.16)
    else:  # kabaca yontulmuş bazalt taşlar
        edges = [-2.0, -1.46, -1.02, -0.50, 0.0, 0.54, 1.00, 1.48, 2.0]
        for a, b in zip(edges, edges[1:]):
            r.add(box((b - a - 0.012, 0.400 + dice.uniform(-0.02, 0.02), 0.140), ((a + b) / 2, 0, 0.070), 0.022), "black", "matte", tones=tone(0.34 + dice.uniform(-0.04, 0.07), 0.50))
        r.along([(0.172, 0.018), (0.172, 0.116)], "orange", "flame", tones=tone(0.40, 0.0))  # aralarından sızan kor
    r.along([(0.050, 0.128), (0.056, 0.140), (0.056, 0.166), (0.040, 0.176)], "black", "gilt", lift=0.16)
    r.along([(0.040, 0.948), (0.074, 0.968), (0.086, 1.000), (0.070, 1.030), (0.0, 1.046)], "black", "gilt", lift=0.18)
    n = 20 if not r.stairs else 26
    for i in range(n):  # sırt dikenleri
        u = r.half * (2 * (i + 0.5) / n - 1)
        r.add(([Vector((u - 0.058, 0, 1.030)), Vector((u - 0.010, -0.018, 1.030)), Vector((u + 0.050, 0, 1.030)), Vector((u - 0.010, 0.018, 1.030)), Vector((u + 0.022, 0, 1.100))], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [3, 2, 1, 0]]), "gold", "gilt", lift=0.0)
    marks, _ = r.spots()
    spots = [-1.875 + 0.25 * i for i in range(16)] if not r.stairs else [-2.55 + 0.30 * i for i in range(18)]
    spots = [u for u in spots if all(abs(u - m) > 0.40 for m in marks)]
    for i, u in enumerate(spots):
        side = (1, -1)[i % 2]
        r.add(placed(medal(_blade(0.800, 0.046, 0.030 * side), 0.017, 0.007), (u, 0, 0.165)), "black", "gilt", lift=0.22)
        r.add(placed(slab(_blade(0.400, 0.030, -0.022 * side, (0.0, 0.24, 0.56, 0.80)), 0.044), (u, 0, 0.165)), "orange", "flame", tones=lambda v, t, way: 0.30 + 0.22 * t)
    for u in marks:
        for size, half, color, kind, shade in ((1.0, 0.026, "black", "gilt", tone(0.36, 0.52)), (0.78, 0.036, "gold", "gilt", tone(0.26, 0.48)), (0.55, 0.046, "flame", "flame", lambda v, t, way: 0.26 + 0.30 * t)):
            r.hang(placed(medal([(x * size, z * size) for x, z in FIRE], half, 0.009), (0, 0, 0.030 * (1 - size))), u, 0.172, color, kind, tones=shade)


FIRE = [q for k, q in enumerate(smooth_outline([(0.0, 0.0), (0.170, 0.020), (0.275, 0.130), (0.262, 0.270), (0.330, 0.420), (0.215, 0.372), (0.190, 0.520), (0.085, 0.500), (0.020, 0.760), (-0.085, 0.560), (-0.170, 0.600), (-0.190, 0.430), (-0.320, 0.460), (-0.262, 0.290), (-0.280, 0.130), (-0.170, 0.020)], 2)) if k not in (1, 31)]


def _basalt_post(add, half, high):
    k = half / 0.10
    add(turned([(0.106 * k * 1.10, 0), (0.106 * k * 1.10, 0.120), (0.092 * k, 0.150)], 6), "black", "matte", tones=tone(0.34, 0.50))
    body = [(0.078 * k, 0.145), (min(0.060 * k, 0.068), NECK[0]), (min(0.060 * k, 0.058), 0.380), (min(0.059 * k, 0.066), 0.440), (min(0.058 * k, 0.092), 0.540), (0.058 * k, high * 0.55)]

    def hug(shape):
        """Alev gövdeye yapışıktır; onun inceldiği yerde içeri girer, daralır."""
        r = lambda z: next((p + (q - p) * (z - a) / (b - a) for (p, a), (q, b) in zip(body, body[1:]) if z <= b), body[-1][0])
        return [Vector((v.x * min(r(v.z + 0.150) / (0.060 * k), 1), v.y - 0.858 * r(v.z + 0.150), v.z)) for v in shape[0]], shape[1]

    add(turned(body + [(0.070 * k, high - 0.130), (0.100 * k, high - 0.040), (0.104 * k, high), (0, high + 0.010)], 6), "black", "gilt", lift=0.18)
    for way in range(6):  # dibinden gövdesini yalayan alevler
        a = tau * way / 6
        tall, side = (0.46, 0.34)[way % 2], (1, -1)[way % 2]
        for size, out, color, kind in ((1.0, 0.0, "gold", "gilt"), (0.58, 0.012, "orange", "flame")):
            shape = plate([(x * k * 1.05, z) for x, z in _blade(tall * size, 0.030 * size, 0.022 * side)], 0.016, 0.005, centre=(0, tall * size * 0.3))
            add(placed(placed(hug(shape), (0, -out, 0.150)), (0, 0, 0), (0, 0, a)), color, kind, lift=0.0 if kind == "gilt" else -0.10)
    add(turned([(0.060 * k, -0.022), (0.078 * k, -0.016), (0.078 * k, 0.016), (0.060 * k, 0.022)], 6, (0, 0, high - 0.170)), "gold", "gilt", lift=0.02)


def _claw(add):
    """Kor topunu kavrayan ejderha pençesi."""
    add(orb(0.096, (0, 0, 0.126), 14, 9), "orange", "flame", tones=lambda v, t, way: 0.42 + 0.20 * way.z + 0.10 * sin(38 * v.x + 9 * sin(30 * v.z)))
    add(turned([(0.072, -0.010), (0.080, 0.012), (0.066, 0.036), (0.040, 0.046)], 10), "black", "gilt", lift=0.20)
    for j in range(4):
        a = tau * (j + 0.5) / 4
        put = lambda x, z: (cos(a) * x, sin(a) * x, z)
        add(wire([put(0.050, 0.014), put(0.112, 0.060), put(0.126, 0.130), put(0.100, 0.196)], [0.026, 0.024, 0.021, 0.016], 7, 2), "black", "gilt", lift=0.22)
        add(wire([put(0.104, 0.188), put(0.078, 0.226), put(0.044, 0.238)], [0.016, 0.011, 0.002], 6, 2), "gold", "gilt", lift=0.04)
        add(orb((0.026, 0.026, 0.022), put(0.116, 0.072), 7, 5), "black", "gilt", lift=0.24)


# --- Operanın prova odasındaki bale barı ---

def barre():
    """İki ayaklı bale barı: üstünde kurdelelerinden asılı bir çift bale pabucu, altında havlu. Soldan sağa 2 m'dir."""
    p = Piece("rail_lyre_half", smooth=40)
    for u in (0.190, 1.810):
        for s in (-1, 1):
            p.add(wire([(u, 0, 0.100), (u, s * 0.110, 0.074), (u, s * 0.212, 0.022)], [0.030, 0.022, 0.018], 7, 3), "gold", "gilt", lift=0.02)
            p.add(orb((0.030, 0.036, 0.021), (u, s * 0.212, 0.021), 9, 6), "gold_dark", "gilt", lift=0.04)
        p.add(turned([(0.044, 0.070), (0.048, 0.110), (0.026, 0.140), (0.021, 0.220), (0.030, 0.400), (0.021, 0.560), (0.034, 0.590), (0.021, 0.620), (0.021, 0.960), (0.034, 0.985), (0.020, 1.010), (0.030, 1.050), (0.022, 1.082), (0, 1.100)], 12, (u, 0, 0)), "cream", "glaze", tones=tone(0.34, 0.44))
        for w, r in ((0.720, 0.024), (1.010, 0.028)):  # barı tutan pirinç kollar
            p.add(tube([(u, 0, w - 0.050), (u, -0.070, w - 0.046), (u, -0.096, w - 0.012)], [0.012, 0.012, 0.014], 7), "gold", "gilt", lift=0.04)
            p.add(ring(r + 0.006, 0.0075, (u, -0.100, w), 12, (0, HALF, 0), 5), "gold", "gilt", lift=0.08)
    for w, r in ((0.720, 0.024), (1.010, 0.028)):
        p.add(turned([(0, 0.0), (r * 0.96, 0.006), (r, 0.030), (r, 1.970), (r * 0.96, 1.994), (0, 2.0)], 12, (0, -0.100, w), (0, HALF, 0)), "wood_light", "matte", tones=tone(0.28, 0.50))
        for u in (0.020, 1.980):
            p.add(turned([(r + 0.002, -0.018), (r + 0.007, -0.012), (r + 0.007, 0.012), (r + 0.002, 0.018)], 12, (u, -0.100, w), (0, HALF, 0)), "gold", "gilt", lift=0.04)
    # Havlu: alt barın üstünden iki yana sarkar.
    over = [(-0.136, 0.470), (-0.134, 0.560), (-0.132, 0.660), (-0.128, 0.716), (-0.118, 0.742), (-0.100, 0.751), (-0.082, 0.742), (-0.072, 0.716), (-0.068, 0.640), (-0.066, 0.580)]
    rows = [[(0.440 + 0.320 * k / 6 + 0.006 * sin(3 * j), v + 0.007 * sin(k * 1.9) * min(abs(w - 0.751) * 8, 1), w) for k in range(7)] for j, (v, w) in enumerate(over)]
    p.add(cloth(rows, (0, 0.006, 0)), "red", "matte", lift=0.08)
    for w in (0.492, 0.516):
        p.add(cloth([[(0.443 + 0.314 * k / 6, -0.1395 + 0.007 * sin(k * 1.9), w + e) for k in range(7)] for e in (0.006, -0.006)], (0, 0.002, 0)), "gold", "matte", lift=0.06)
    # Pabuçlar: biri daha aşağıda, burunları yere bakar.
    for u, drop, lean in ((1.270, 0.250, 0.10), (1.350, 0.300, -0.14)):
        top = (u, -0.134, 1.010 - drop)
        p.add(wire([(u - 0.012, -0.100, 1.040), (u - 0.016, -0.132, 1.016), (u - 0.020, -0.136, 1.010 - drop * 0.5), (u - 0.022, -0.136, 1.010 - drop)], 0.0050, 5, 2, squash=0.5), "pink", "glaze", lift=0.06)
        p.add(wire([(u + 0.012, -0.100, 1.040), (u + 0.016, -0.132, 1.016), (u + 0.020, -0.136, 1.010 - drop * 0.5), (u + 0.022, -0.136, 1.010 - drop)], 0.0050, 5, 2, squash=0.5), "pink", "glaze", lift=0.06)
        shoe = lambda shape: placed(shape, top, (0.06, lean, 0))
        p.add(shoe(turned([(0.016, -0.214), (0.022, -0.204), (0.031, -0.150), (0.036, -0.080), (0.031, -0.020), (0.026, 0.012), (0.021, 0.008), (0.020, -0.030), (0, -0.060)], 12, squash=(1.0, 0.80))), "pink", "glaze", tones=tone(0.34, 0.44))
        p.add(shoe(orb((0.008, 0.006, 0.006), (0, -0.030, -0.070), 6, 4)), "pink", "glaze", lift=-0.16)
    return finish([p], reach=0.16)


# --- Parçalar ---

RAILS = {  # ad: (korkuluk, direğin gövdesi, başındaki)
    "goose": (goose, _barn_post, _goose), "gears": (gears, _iron_post, _alarm_clock), "bat": (bat, _gothic_post, _ghost),
    "lyre": (lyre, _opera_post, _masks), "helm": (helm, _ship_post, _parrot), "frost": (frost, _ice_post, _snow_child),
    "abacus": (abacus, _block_post, _teddy), "flasks": (flasks, _copper_post, _elixir), "flames": (flames, _basalt_post, _claw),
}
POST, HIGH = 0.170, 1.160  # m, direğin yarı eni ve gövdesinin boyu


def straight(name):
    p = Piece(f"rail_{name}", smooth=36)
    RAILS[name][0](Run(p, 2.0))
    return finish([p], reach=0.20)


def stairs(name):
    """Başlangıç noktası merdiveninkiyle aynıdır; iki ucunda ince direk, alttakinin başında süsü durur."""
    p = Piece(f"rail_{name}_stairs", smooth=36)
    RAILS[name][0](Run(p, FOOT - 0.080, True))
    for s in (-1, 1):
        y, z = s * FOOT, s * FOOT * SLOPE + (STEPS + 1) * 0.1
        add = lambda shape, *how, **more: p.add(placed(shape, (0, y, z - 0.060)), *how, **more)
        RAILS[name][1](add, 0.088, 1.120)
        if s < 0:
            RAILS[name][2](lambda shape, *how, **more: p.add(placed(shape, (0, y, z + 1.082), (0, 0, 0), 0.80), *how, **more))
    return finish([p], floor=False, reach=0.20)


def post(name):
    p = Piece(f"rail_{name}_post", smooth=40)
    RAILS[name][1](p.add, POST, HIGH)
    RAILS[name][2](lambda shape, *how, **more: p.add(placed(shape, (0, 0, HIGH + 0.024)), *how, **more))
    return finish([p], reach=0.16)


CATALOG = {"decor": {"rail_lyre_half": barre}}
for _name in RAILS:
    CATALOG["decor"] |= {f"rail_{_name}": lambda n=_name: straight(n), f"rail_{_name}_stairs": lambda n=_name: stairs(n), f"rail_{_name}_post": lambda n=_name: post(n)}
