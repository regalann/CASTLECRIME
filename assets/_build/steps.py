"""Avlunun patikalarındaki basamak taşları: her şatonunki kendinindir. Kedinin patisi, köyün kütük dilimi, saatin kadranı,
operanın yıldızı, korsanın fıçı kapağı, ejderhanın çatlağından köz sızan taşı...

Başlangıç taşın ortasıdır, z = 0 çimin yüzüdür. Resimler yukarıdan bakana göredir: x sağı, y ilerisi. Üstleri `TOP`tadır,
oyuncunun bastığı yerle aynı hizada; çarpışmaları yoktur, kabartmaları da bu yüzden birkaç milimdir. Yerlerini
visuals/ambience/stepping_stones.gd bulur.
"""
import random
from math import atan2, cos, hypot, pi, sin, tau

from castle_kit import gear_shape
from clockworks import circle
from doorcases import Open, flat, lid
from gilding import Piece, Vector, finish, orb, turned
from music_room import smooth_outline
from railings import BAT, inset
from room_doors import line, moved, paw, star
from wells import _put

TOP = 0.030        # m: çimin 2 cm üstünde başlayan 5 cm'lik döşemenin yüzü
INK = 0.0016       # m: boyayla çizilenin taştan yüksekliği
RELIEF = 0.005     # m: kabartma


def _laid(shape):
    """Önden çizilmiş şekli yere yatırır; önü yukarı bakar."""
    return Open(([Vector((v[0], v[2], -v[1])) for v in shape[0]], shape[1]))


def _even(value):
    return lambda v, t, way: value


def _slab(p, outline, color="stone", kind="matte", lift=0.0, top=TOP, edge=0.012):
    """Yere gömülü, kenarı pahlı taş."""
    _put(p, _laid(lid(outline, top, edge)), color, kind, tones=lambda v, t, way: 0.30 + lift + (0.22 if way.z > 0.5 else 0.0) + 0.04 * v.z / TOP)


def _raised(p, outline, color, kind="matte", value=0.56, low=TOP, high=RELIEF, edge=0.0035):
    """Taşın üstündeki kabartma."""
    _put(p, _laid(lid(outline, low + high, edge, low - 0.003)), color, kind, tones=lambda v, t, way: value - (0.0 if way.z > 0.5 else 0.14))


def _ink(p, outlines, color, kind="matte", value=0.50, at=TOP + INK):
    """Taşa çizilmiş ya da oyulmuş gibi duran düz şekiller."""
    _put(p, _laid(flat(outlines, at)), color, kind, tones=_even(value))


def _hoop(p, outer, inner, color, kind="matte", value=0.50, at=TOP + INK):
    """İki çizgi arasında kalan halka."""
    n = len(outer)
    verts = [Vector((x, -at, z)) for x, z in outer + inner]
    _put(p, _laid((verts, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)])), color, kind, tones=_even(value))


def _pen(p, points, wide, color, kind="matte", value=0.50, at=TOP + INK):
    """Uçları incelen çizgi."""
    n, left, right = len(points), [], []
    for i, (x, z) in enumerate(points):
        (ax, az), (bx, bz) = points[max(i - 1, 0)], points[min(i + 1, n - 1)]
        far = hypot(bx - ax, bz - az) or 1.0
        half = wide / 2 * (0.35 if i in (0, n - 1) else 1.0)
        left.append(Vector((x - (bz - az) / far * half, -at, z + (bx - ax) / far * half)))
        right.append(Vector((x + (bz - az) / far * half, -at, z - (bx - ax) / far * half)))
    _put(p, _laid((left + right, [[i, n + i, n + i + 1, i + 1] for i in range(n - 1)])), color, kind, tones=_even(value))


def _blob(dice, rx, rz, n=14, rough=0.05):
    """Elle yontulmuş taşın çevresi."""
    return [(cos(tau * k / n) * rx * (1 + dice.uniform(-rough, rough)), sin(tau * k / n) * rz * (1 + dice.uniform(-rough, rough))) for k in range(n)]


def _arc(x, z, r, a, b, steps=6, squash=1.0):
    return [(x + cos(a + (b - a) * k / steps) * r, z + sin(a + (b - a) * k / steps) * r * squash) for k in range(steps + 1)]


def _cushion(w, h, r, n=3):
    """Köşeleri yuvarlak dikdörtgen."""
    return [q for cx, cz, a in ((w - r, h - r, 0.0), (r - w, h - r, pi / 2), (r - w, r - h, pi), (w - r, r - h, 1.5 * pi)) for q in _arc(cx, cz, r, a, a + pi / 2, n)]


def _done(p):
    return finish([p], reach=0.05)


# --- 1: Miskin Kedi Şatosu ---
def step_cat():
    """Pati: ayası ve dört parmağı ayrı taşlardır, üstlerinde pembe yastıkları."""
    p = Piece("step_cat", smooth=40)
    for k, shape in enumerate(paw(0.0, -0.030, 0.262)):
        _slab(p, shape, lift=0.03 * (k % 2), edge=0.010)
        _raised(p, inset(shape, 0.024 if k else 0.034), "pink", value=0.50, high=0.0035)
    return _done(p)


def step_cat_b():
    """Uyuyan kedinin yüzü."""
    p = Piece("step_cat_b", smooth=40)
    chin = smooth_outline([(0.232, 0.040), (0.205, -0.110), (0.110, -0.196), (0.0, -0.212), (-0.110, -0.196), (-0.205, -0.110), (-0.232, 0.040)], 2)[:13]
    _slab(p, chin + [(-0.238, 0.262), (-0.188, 0.258), (-0.092, 0.168), (0.0, 0.178), (0.092, 0.168), (0.188, 0.258), (0.238, 0.262)])
    for s in (1, -1):
        _raised(p, [(s * 0.216, 0.222), (s * 0.206, 0.112), (s * 0.128, 0.160)], "pink", value=0.50, high=0.0035)
        _pen(p, _arc(s * 0.098, 0.052, 0.050, pi * 1.06, pi * 1.94, 5), 0.017, "black", value=0.30)
        _pen(p, _arc(s * 0.030, -0.058, 0.030, pi * (1.0 if s > 0 else 2.0), pi * (1.9 if s > 0 else 1.1), 4), 0.011, "black", value=0.30)
        for dz, rise in ((0.006, 0.014), (-0.038, -0.018)):
            _pen(p, [(s * 0.112, dz - 0.030), (s * 0.158, dz - 0.030 + rise * 0.5), (s * 0.204, dz - 0.030 + rise)], 0.009, "black", value=0.34)
    _raised(p, [(0.026, -0.020), (0.014, -0.006), (-0.014, -0.006), (-0.026, -0.020), (0.0, -0.046)], "pink", value=0.58)
    return _done(p)


# --- 2: Kaz Malikânesi ---
def _log(name, seed, r, n=16):
    """Kütük dilimi: kabuğu, halkaları, ortadan kenara çatlağı."""
    p, dice = Piece(name, smooth=36), random.Random(seed)
    rim = _blob(dice, r, r * 0.95, n, 0.045)
    _slab(p, rim, "wood_dark", lift=-0.02, top=TOP - 0.003, edge=0.007)
    _raised(p, inset(rim, 0.021), "wood_light", value=0.50, low=TOP - 0.003, high=0.0035, edge=0.002)
    heart = (dice.uniform(-0.02, 0.02), dice.uniform(-0.02, 0.02))
    for k in (0.70, 0.42):
        ring_ = [(heart[0] + x * k, heart[1] + z * k) for x, z in rim]
        _hoop(p, ring_, inset(ring_, 0.0085), "wood", value=0.52)
    _ink(p, [moved(circle(0.021, 7), *heart)], "wood", value=0.44)
    a = dice.uniform(0, tau)
    far = (heart[0] + cos(a) * r * 0.90, heart[1] + sin(a) * r * 0.90)
    _ink(p, [line(heart, far, 0.004, 0.026)], "wood_dark", value=0.26, at=TOP + INK * 2)
    return p


def step_goose():
    return _done(_log("step_goose", 5, 0.235))


def step_goose_b():
    """Üstünden perdeli ayağıyla bir kaz geçmiş taş."""
    p, dice = Piece("step_goose_b", smooth=40), random.Random(12)
    _slab(p, _blob(dice, 0.255, 0.232, 15, 0.055))
    half = [(0.016, -0.150), (0.024, -0.084), (0.074, 0.000), (0.146, 0.072), (0.142, 0.100), (0.110, 0.098), (0.062, 0.084), (0.026, 0.142)]
    foot = half + [(0.0, 0.158)] + [(-x, z) for x, z in half[::-1]]
    _raised(p, foot, "orange", value=0.46, high=0.0035)
    for x, z in ((0.108, 0.072), (0.0, 0.112), (-0.108, 0.072)):   # parmakları
        _ink(p, [line((x * 0.16, -0.060), (x, z), 0.018, 0.011)], "orange", value=0.26, at=TOP + 0.0035 + INK)
    return _done(p)


# --- 3: Saat Kulesi ---
def step_gears():
    """Yere gömülmüş dişli: demir dişleri, bakır göbeği, altı cıvatası."""
    p = Piece("step_gears", smooth=36)
    _slab(p, gear_shape(10, 0.218, 0.036), "iron", "gilt", 0.04, edge=0.008)
    _raised(p, circle(0.158, 18), "copper", "gilt", 0.46)
    _hoop(p, circle(0.136, 18), circle(0.122, 18), "gold_dark", "gilt", 0.24, TOP + RELIEF + INK)
    _raised(p, circle(0.050, 10), "gold", "gilt", 0.50, TOP + RELIEF, 0.004)
    for k in range(6):
        a = tau * k / 6
        _ink(p, [moved(circle(0.017, 6), cos(a) * 0.088, sin(a) * 0.088)], "iron", "gilt", 0.24, TOP + RELIEF + INK)
    return _done(p)


def step_gears_b():
    """Kadran: on iki çizgisi, biri kısa biri uzun iki kolu."""
    p = Piece("step_gears_b", smooth=40)
    _slab(p, circle(0.250, 20))
    _raised(p, circle(0.212, 20), "gold", "gilt", 0.42)
    _ink(p, [circle(0.196, 20)], "cream", "matte", 0.50, TOP + RELIEF + INK)
    face = TOP + RELIEF + INK * 2
    for k in range(12):
        a, big = tau * k / 12, k % 3 == 0
        _ink(p, [line((sin(a) * (0.146 if big else 0.160), cos(a) * (0.146 if big else 0.160)), (sin(a) * 0.184, cos(a) * 0.184), 0.020 if big else 0.011)], "black", "matte", 0.30, face)
    for a, long, wide in ((-0.95, 0.098, 0.026), (0.72, 0.146, 0.018)):
        way = (sin(a), cos(a))
        _ink(p, [[(-way[0] * 0.030 - way[1] * wide / 2, -way[1] * 0.030 + way[0] * wide / 2), (-way[0] * 0.030 + way[1] * wide / 2, -way[1] * 0.030 - way[0] * wide / 2), (way[0] * long, way[1] * long)]],
             "teal", "glaze", 0.34, face + INK * (1 if long < 0.1 else 2))
    _raised(p, circle(0.019, 8), "gold", "gilt", 0.52, face, 0.005, 0.002)
    return _done(p)


# --- 4: Portreler Köşkü ---
def step_bat():
    """Tabut biçiminde taş, üstünde kanat açmış yarasa ve bir anahtar deliği."""
    p = Piece("step_bat", smooth=40)
    lid_ = [(0.108, -0.300), (0.190, 0.110), (0.110, 0.290), (-0.110, 0.290), (-0.190, 0.110), (-0.108, -0.300)]
    _slab(p, lid_)
    edge = inset(lid_, 0.026)
    _hoop(p, edge, inset(edge, 0.011), "black", value=0.34)
    bat = BAT + [(-x, z) for x, z in BAT[:0:-1]]
    _raised(p, moved(bat, 0.0, 0.088, 0.300), "blue_dark", value=0.34)
    _raised(p, moved(circle(0.062, 12, squash=1.35), 0.0, -0.130), "gold_dark", "gilt", 0.44)
    _ink(p, [moved(circle(0.021, 8), 0.0, -0.108) , [(0.010, -0.122), (-0.010, -0.122), (-0.021, -0.176), (0.021, -0.176)]], "black", value=0.24, at=TOP + RELIEF + INK)
    return _done(p)


def step_bat_b():
    """Yaldızlı oval çerçevede bir hayaletin portresi."""
    p = Piece("step_bat_b", smooth=40)
    oval = circle(0.262, 20, squash=1.0)
    egg = lambda k: [(x * 0.80 * k, z * k) for x, z in oval]
    _slab(p, egg(1.0))
    _raised(p, egg(0.865), "gold", "gilt", 0.42)
    at = TOP + RELIEF + INK
    _ink(p, [egg(0.715)], "blue_dark", "matte", 0.30, at)
    sheet = smooth_outline([(0.096, -0.125), (0.060, -0.098), (0.030, -0.132), (-0.002, -0.100), (-0.034, -0.134), (-0.062, -0.100), (-0.096, -0.125), (-0.090, 0.030), (-0.052, 0.112), (0.004, 0.132), (0.056, 0.110), (0.090, 0.030)], 2)
    _ink(p, [sheet], "white", "matte", 0.56, at + INK)
    _ink(p, [moved(circle(0.018, 8, squash=1.35), x, 0.042) for x in (-0.034, 0.038)] + [moved(circle(0.014, 7, squash=1.2), 0.002, -0.012)], "black", "matte", 0.24, at + INK * 2)
    return _done(p)


# --- 5: Opera Şatosu ---
def _marble(p, outline, veins):
    _slab(p, outline, "marble", "matte", -0.21)
    for k, path in enumerate(veins):
        _pen(p, path, 0.011 - 0.002 * (k % 3), "marble", value=0.20, at=TOP + INK * 0.5)


def step_lyre():
    """Ünlüler yolundaki yıldız."""
    p = Piece("step_lyre", smooth=40)
    _marble(p, _cushion(0.236, 0.236, 0.050), [[(-0.220, 0.120), (-0.150, 0.136), (-0.110, 0.186), (-0.060, 0.220)], [(0.222, -0.030), (0.170, -0.086), (0.184, -0.150), (0.130, -0.220)], [(-0.220, -0.070), (-0.164, -0.110), (-0.170, -0.172)]])
    _raised(p, star(5, 0.200, 0.088), "gold", "gilt", 0.46)
    _ink(p, [star(5, 0.160, 0.070)], "red", "glaze", 0.46, TOP + RELIEF + INK)
    return _done(p)


def step_lyre_b():
    """Yaldız halkalı mermer pulda bağlı iki nota."""
    p = Piece("step_lyre_b", smooth=40)
    _marble(p, circle(0.244, 20), [[(-0.170, 0.040), (-0.100, 0.086), (-0.084, 0.140), (-0.020, 0.176)], [(0.160, 0.060), (0.150, -0.020), (0.176, -0.080)], [(-0.130, -0.030), (-0.020, -0.120), (0.010, -0.184)]])
    _hoop(p, circle(0.214, 20), circle(0.196, 20), "gold", "gilt", 0.46)
    heads = [[(x + a * cos(0.42) - b * sin(0.42), z + a * sin(0.42) + b * cos(0.42)) for a, b in circle(0.044, 10, squash=0.72)] for x, z in ((-0.084, -0.096), (0.066, -0.066))]
    for head in heads:
        _raised(p, head, "black", "glaze", 0.34)
    _raised(p, [(-0.052, -0.090), (-0.036, -0.090), (-0.036, 0.062), (0.098, 0.090), (0.098, -0.060), (0.114, -0.060), (0.114, 0.136), (-0.052, 0.102)], "black", "glaze", 0.34, high=RELIEF + 0.0012)
    return _done(p)


# --- 6: Korsan Kalesi ---
def step_helm():
    """Kıyıya vurmuş üç güverte tahtası, çivileri paslı."""
    p, dice = Piece("step_helm", smooth=30), random.Random(31)
    for k, z in enumerate((-0.158, 0.0, 0.158)):
        a, b, lean = -0.250 + dice.uniform(-0.03, 0.03), 0.250 + dice.uniform(-0.03, 0.03), dice.uniform(-0.012, 0.012)
        half = 0.070
        _slab(p, [(a, z - half - lean), (b, z - half + lean), (b + 0.012, z - 0.02 + lean), (b - 0.014, z + 0.02 + lean), (b + 0.004, z + half + lean), (a, z + half - lean), (a + 0.014, z + 0.012), (a - 0.010, z - 0.030)],
              "wood_light" if k % 2 else "wood", lift=dice.uniform(-0.03, 0.04), top=TOP - 0.002 * (k % 2), edge=0.008)
        for x in (a + 0.050, b - 0.050):
            _raised(p, moved(circle(0.012, 6), x, z + dice.uniform(-0.03, 0.03)), "iron", "gilt", 0.34, high=0.003, edge=0.002)
    return _done(p)


def step_helm_b():
    """Fıçı kapağına çizilmiş kuru kafa."""
    p = Piece("step_helm_b", smooth=36)
    r, cuts = 0.226, (-0.226, -0.136, -0.045, 0.045, 0.136, 0.226)
    _slab(p, circle(0.246, 20), "iron", "gilt", 0.02, top=TOP + 0.002, edge=0.006)
    for k, (a, b) in enumerate(zip(cuts, cuts[1:])):
        a, b = a + 0.003, b - 0.003
        side = lambda z: (max(r * r - z * z, 0.0)) ** 0.5
        path = [a + (b - a) * i / 4 for i in range(5)]
        _ink(p, [[(side(z), z) for z in path] + [(-side(z), z) for z in path[::-1]]], ("wood_light", "wood")[k % 2], value=0.50 - 0.05 * (k % 3), at=TOP + 0.002 + INK)
    at = TOP + 0.002 + INK * 2
    skull = smooth_outline([(0.064, -0.112), (0.066, -0.060), (0.122, -0.030), (0.136, 0.050), (0.086, 0.134), (0.0, 0.158), (-0.086, 0.134), (-0.136, 0.050), (-0.122, -0.030), (-0.066, -0.060), (-0.064, -0.112)], 2)
    _ink(p, [skull], "white", value=0.52, at=at)
    _ink(p, [moved(circle(0.036, 9), x, 0.022) for x in (-0.058, 0.058)] + [[(0.0, -0.012), (0.018, -0.044), (-0.018, -0.044)]] + [line((x, -0.116), (x, -0.078), 0.009) for x in (-0.022, 0.022)], "black", value=0.24, at=at + INK)
    return _done(p)


# --- 8: Oyuncak Şatosu ---
def _puzzle(name, color, tabs):
    """Yapboz parçası; `tabs` her kenarında çıkıntı (1) ya da girinti (-1) olduğunu söyler: sağ, üst, sol, alt."""
    p, half = Piece(name, smooth=40), 0.178
    edge = []
    for k, s in enumerate(tabs):
        a = pi / 2 * k
        knob = [(half, -half), (half, -0.040), (half + s * 0.018, -0.036)] + [(half + s * (0.058 + cos(t) * 0.050), sin(t) * 0.054) for t in (-2.25, -1.5, -0.75, 0.0, 0.75, 1.5, 2.25)] + [(half + s * 0.018, 0.036), (half, 0.040)]
        edge += [(x * cos(a) - z * sin(a), x * sin(a) + z * cos(a)) for x, z in knob]
    _slab(p, edge, color, "glaze", 0.02, edge=0.013)
    return _done(p)


def _button(name, color, thread):
    """Dört delikli kocaman düğme; ipliği çapraz geçer."""
    p = Piece(name, smooth=40)
    _slab(p, circle(0.240, 20), color, "glaze", 0.02, edge=0.014)
    _hoop(p, circle(0.186, 20), circle(0.170, 20), color, "glaze", 0.28)
    for s in (1, -1):
        _ink(p, [line((-0.058 * s, -0.058), (0.058 * s, 0.058), 0.030)], thread, value=0.50, at=TOP + INK * (2 if s > 0 else 3))
    _ink(p, [moved(circle(0.029, 8), x, z) for x in (-0.062, 0.062) for z in (-0.062, 0.062)], "black", value=0.24, at=TOP + INK)
    return _done(p)


# --- 9: Simyacı Şatosu ---
def _hexagon(r):
    return [(cos(tau * k / 6) * r, sin(tau * k / 6) * r) for k in range(6)]


def step_flasks():
    """Altıgen taşta ışıldayan simya işareti."""
    p = Piece("step_flasks", smooth=36)
    _slab(p, _hexagon(0.268))
    _hoop(p, circle(0.190, 20), circle(0.174, 20), "emerald", "flame", 0.50)
    for a in (0, 1, 2):
        b, c = tau * a / 3 + pi / 2, tau * (a + 1) / 3 + pi / 2
        _ink(p, [line((cos(b) * 0.176, sin(b) * 0.176), (cos(c) * 0.176, sin(c) * 0.176), 0.015)], "emerald", "flame", 0.50, TOP + INK * (1.5 + a * 0.5))
    _ink(p, [circle(0.036, 10)], "emerald", "flame", 0.58, TOP + INK)
    return _done(p)


def step_flasks_b():
    """Altıgen taşta hilal ve üç yıldız."""
    p = Piece("step_flasks_b", smooth=36)
    _slab(p, _hexagon(0.262), lift=-0.05)
    moon = _arc(-0.030, 0.0, 0.152, pi * 0.32, pi * 1.68, 12) + _arc(0.030, 0.0, 0.126, pi * 1.62, pi * 0.38, 10)
    _raised(p, moon, "silver", "gilt", 0.50, high=0.0035, edge=0.002)
    for x, z, r in ((0.064, 0.010, 0.056), (0.140, 0.086, 0.034), (0.138, -0.078, 0.030)):
        _raised(p, moved(star(4, r, r * 0.40), x, z), "amethyst", "flame", 0.52, high=0.003, edge=0.001)
    return _done(p)


# --- 10: Ejderha Şatosu ---
def step_flames():
    """Çatlamış bazalt: parçalarının arasından köz görünür."""
    p, dice = Piece("step_flames", smooth=30), random.Random(44)
    rim = _blob(dice, 0.262, 0.240, 16, 0.060)
    _ink(p, [inset(rim, 0.020)], "orange", "flame", 0.50, 0.018)
    left, right = (-0.066, 0.030), (0.072, -0.026)   # çatlakların buluştuğu iki yer
    cracks = []
    for heart, at in ((right, 0), (right, 3), (left, 6), (left, 9), (left, 11), (right, 14)):
        mid = [(heart[k] + rim[at][k]) / 2 + dice.uniform(-0.024, 0.024) for k in (0, 1)]
        cracks.append((heart, tuple(mid), at))
    for (h0, m0, a), (h1, m1, b) in zip(cracks, cracks[1:] + cracks[:1]):
        shard = [h0, m0] + [rim[i % 16] for i in range(a, (b if b > a else b + 16) + 1)] + [m1] + ([h1] if h1 != h0 else [])
        _slab(p, inset(shard, 0.0085), "black", lift=0.10 + dice.uniform(-0.03, 0.05), top=TOP - dice.uniform(0.0, 0.003), edge=0.007)
    return _done(p)


def step_flames_b():
    """Taşa basmış ejderhanın hâlâ kızgın pençe izi."""
    p, dice = Piece("step_flames_b", smooth=36), random.Random(47)
    _slab(p, _blob(dice, 0.250, 0.262, 15, 0.055), "black", lift=0.12)
    heel = smooth_outline([(0.0, -0.020), (0.064, -0.056), (0.052, -0.128), (0.0, -0.158), (-0.052, -0.128), (-0.064, -0.056)], 2)
    claws = [smooth_outline([(x0, z0), (x0 + dx * 0.55 + w, z0 + dz * 0.45), (x0 + dx, z0 + dz), (x0 + dx * 0.55 - w, z0 + dz * 0.45)], 2)
             for x0, z0, dx, dz, w in ((-0.070, -0.010, -0.076, 0.150, 0.040), (0.0, 0.012, 0.0, 0.196, 0.042), (0.070, -0.010, 0.076, 0.150, 0.040))]
    for shape in [heel] + claws:
        _ink(p, [shape], "orange", "flame", 0.30)
        _ink(p, [inset(shape, 0.010)], "orange", "flame", 0.56, TOP + INK * 2)
    return _done(p)


CATALOG = {"decor": {f.__name__: f for f in (step_cat, step_cat_b, step_goose, step_goose_b, step_gears, step_gears_b, step_bat, step_bat_b, step_lyre, step_lyre_b, step_helm, step_helm_b,
                                            step_flasks, step_flasks_b, step_flames, step_flames_b)} | {
    "step_abacus": lambda: _puzzle("step_abacus", "blue", (1, -1, 1, -1)), "step_abacus_b": lambda: _button("step_abacus_b", "pink", "cream"),
    "step_abacus_c": lambda: _puzzle("step_abacus_c", "yellow", (-1, 1, 1, -1)), "step_abacus_d": lambda: _button("step_abacus_d", "green", "yellow")}}
