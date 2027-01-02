"""Her şatonun kendi mutfak ocağı: gülen kedi, gagası kızaran kaz, oyuncak ocak, ağzında ateş yanan ejderha.
visuals/pieces/piece_looks.gd planın ocağının (furnishings.kitchen_stove) yerine takar.

Ölçüler onunkidir: gövde 1,17 x 0,77 m, üstü 0,95 m'de düz ve boştur (tencere ve ganimet durur), borusu aynı yerdedir; çarpışma da
onunkidir. Ateş hep önde, ortanın biraz solunda görünür: ışığını living_pieces.gd oradan verir. Önü -Y'dedir.
"""
import random
from math import atan2, cos, floor, hypot, pi, sin, tau

from castle_kit import gear_shape
from clockworks import circle, plate
from gilding import HALF, Piece, Vector, band, box, curve, cylinder, finish, joined, leaf, melted, orb, placed, ring, slab, spiral, tube, turned, wire
from hide_crowns import _mask, _mirrored, _plait, _smooth, _toes
from railings import _digit, tone
from room_doors import star
from talking_doors import Skin
from wall_shelves import UNDER, _sleeper

FRONT = -0.385               # gövdenin önü
TOP = 0.950
PIPE = (0.380, 0.240)        # borunun yeri
ROUND = 0.116                # borunun yarıçapı
RAIL = (-0.4510, 0.868)      # önde bez asılan çubuk: y, z
GILT, GLAZE, MATTE = "gilt", "glaze", "matte"


def _body(name, enamel, kind=GLAZE, lift=0.04, trim="iron", rim="steel", pipe="black", hoop="iron", smooth=44, rail=True):
    """Ayaksız ve yüzsüz ocak: emaye gövde, düz üst sac, iki göz, çubuk ve boru."""
    p = Piece(name, smooth=smooth)
    p.add(box((1.170, 0.770, 0.700), (0, 0, 0.480), 0.040), enamel, kind, lift=lift)
    for z, h in ((0.142, 0.050), (0.848, 0.036)):
        p.add(box((1.210, 0.810, h), (0, 0, z), 0.014), trim, GILT, lift=0.02)
    p.add(box((1.250, 0.850, 0.060), (0, 0, 0.920), 0.012), "iron", GILT, lift=-0.04)
    corners = [(sx * (0.6265 - dx), sy * (0.4265 - dy), 0.918) for sx, sy, way in ((1, 1, 0), (-1, 1, 1), (-1, -1, 0), (1, -1, 1)) for dx, dy in (((0, 0.040), (0.012, 0.012), (0.040, 0)) if not way else ((0.040, 0), (0.012, 0.012), (0, 0.040)))]
    p.add(tube(corners, 0.0135, 8, closed=True), rim, GILT, lift=0.10)
    for s in (1, -1):
        p.add(turned([(0.178, 0.944), (0.178, 0.953), (0.168, 0.956), (0.164, 0.952), (0.118, 0.952), (0.115, 0.956), (0.108, 0.956), (0.105, 0.952), (0.052, 0.952), (0.049, 0.956), (0, 0.956)], 26, (s * 0.300, -0.050, 0)), "black", GILT, lift=0.02)
        p.add(ring(0.180, 0.0060, (s * 0.300, -0.050, 0.951), 26, tube_sides=5), rim, GILT, lift=0.06)
    if rail:
        for x in (-0.560, 0.560):
            p.add(tube([(x, -0.418, 0.905), (x, -0.446, 0.893), (x, -0.452, 0.870)], [0.012, 0.011, 0.012], 7), rim, GILT, lift=0.0)
        p.add(cylinder(0.0090, 1.190, (-0.595, *RAIL), 10, (0, HALF, 0)), rim, GILT, lift=0.12)
        for s in (1, -1):
            p.add(orb(0.0160, (s * 0.600, *RAIL), 10, 6), rim, GILT, lift=0.10)
    at = (*PIPE, 0)
    p.add(turned([(0.150, 0.946), (0.156, 0.954), (0.134, 0.978), (0.120, 0.990)], 22, at), trim, GILT, lift=0.10)
    if pipe:
        p.add(turned([(ROUND, 0.950), (ROUND, 2.940)], 22, at), pipe, GILT if pipe in ("black", "iron", "copper") else kind, lift=0.10)
    for z in (1.480, 2.080, 2.660):
        _hoop(p, z, hoop)
    return p


def _hoop(p, z, color, kind=GILT, wide=0.028):
    p.add(turned([(ROUND + 0.001, z - wide), (ROUND + 0.012, z - wide * 0.85), (ROUND + 0.008, z), (ROUND + 0.012, z + wide * 0.85), (ROUND + 0.001, z + wide)], 22, (*PIPE, 0)), color, kind, lift=0.10)


def _done(p):
    """Borunun boyu ve ayakların yere bastığı yer hep aynıdır."""
    a, b = ([pick(v[k] for v in p.verts) for k in range(3)] for pick in (min, max))
    assert -0.668 <= a[0] and b[0] <= 0.668 and -0.540 <= a[1] and b[1] <= 0.452 and abs(a[2]) < 0.012 and abs(b[2] - 2.940) < 0.002, (p.name, [round(x, 3) for x in a + b])
    for v in p.verts:
        v.z = max(v.z, 0.0)
    return finish([p], reach=0.16)


def _feet(p, make, back=None):
    """Dört ayak; `make(at)` başlangıcı ayağın yerde, ortasında olan şekiller ekler. Arkadakiler görünmez, sade kalır."""
    for s in (1, -1):
        make(lambda x, y, z: (s * (0.500 + x), -0.330 + y, z), s)
        (back or _knob)(p, (s * 0.500, 0.310))


def _knob(p, at):
    p.add(turned([(0.0, 0.0), (0.034, 0.0), (0.046, 0.030), (0.034, 0.064), (0.046, 0.128)], 10, (*at, 0)), "iron", GILT, lift=0.0)


def _span(outline, x):
    """Çizginin x'teki alt ve üst kenarı."""
    cuts = []
    for (a, b), (c, d) in zip(outline, outline[1:] + outline[:1]):
        if (a - x) * (c - x) <= 0 and a != c:
            cuts.append(b + (d - b) * (x - a) / (c - a))
    return min(cuts), max(cuts)


def _fire(p, outline, frame=("iron", GILT), thick=0.0150, bars=(), bar=0.0078, steel=("iron", GILT), y=FRONT, lift=0.06):
    """Ateşin göründüğü ağız: dibi sarı, kenarı turuncu kor; çevresinde çerçeve, önünde ızgara çubukları."""
    xs, zs = zip(*outline)
    c = ((min(xs) + max(xs)) / 2, min(zs) + (max(zs) - min(zs)) * 0.40)
    n = len(outline)
    verts = [Vector((c[0], y - 0.0050, c[1]))]
    for k in (0.55, 1.0):
        verts += [Vector((c[0] + (x - c[0]) * k, y - 0.0045, c[1] + (z - c[1]) * k)) for x, z in outline]
    verts += [Vector((x, y + 0.010, z)) for x, z in outline]
    faces = [[0, 1 + (i + 1) % n, 1 + i] for i in range(n)]
    faces += [[1 + r * n + i, 1 + r * n + (i + 1) % n, 1 + (r + 1) * n + (i + 1) % n, 1 + (r + 1) * n + i] for r in (0, 1) for i in range(n)]
    faces.append([1 + 2 * n + i for i in range(n)])
    tall, wide = max(zs) - min(zs), (max(xs) - min(xs)) / 2
    p.add((verts, faces), "flame", "flame", tones=lambda v, t, way: max(0.24 - 0.22 * hypot((v.x - c[0]) / wide, 1.2 * (v.z - min(zs)) / tall), 0.0))
    _tongues(p, outline, c, wide, tall, y)
    for x in bars:
        low, high = _span(outline, x)
        p.add(tube([(x, y - 0.0125, low), (x, y - 0.0145, high)], bar, 6), *steel, lift=lift + 0.04)
    if frame:
        p.add(tube([(x, y - 0.0080, z) for x, z in outline], thick, 7, closed=True), *frame, lift=lift)


def _tongues(p, outline, c, wide, tall, y):
    """Ağzın içinde yanan diller: arkada turuncu, önde sarı; ortadakiler uzundur. Çerçevenin dışına taşmaz."""
    for row, (count, long, tone_, out) in enumerate(((5, 0.90, 0.30, 0.0066), (4, 0.60, 0.56, 0.0084))):
        step = 1.56 * wide / count
        for k in range(count):
            x = c[0] + (k - (count - 1) / 2) * step
            low, top = _span(outline, x)
            near = 1 - 0.50 * abs(x - c[0]) / wide
            high = min(tall * long * near * (0.84 if k % 2 else 1.0), (top - low) * 0.93)
            lean, w = (0.18 if (k + row) % 2 else -0.18), step * 0.64
            shape = [(-0.16, 0.0), (-0.44, 0.10), (-0.50, 0.26), (-0.34, 0.50), (-0.04 + lean, 0.78), (0.10 + lean * 2.2, 1.0), (0.22 + lean, 0.74), (0.44, 0.46), (0.50, 0.24), (0.42, 0.10), (0.16, 0.0)]
            shape = _smooth([(x + a * w, low + 0.006 + b * (high - 0.006)) for a, b in shape], 2)
            shape = [(a, max(b, _span(outline, min(max(a, c[0] - wide * 0.97), c[0] + wide * 0.97))[0] + 0.004)) for a, b in shape]
            n = len(shape)
            heart = Vector((x, y - out, low + high * 0.26))
            p.add(([heart] + [Vector((a, y - out, b)) for a, b in shape], [[0, 1 + (i + 1) % n, 1 + i] for i in range(n)]), "flame", "flame", tones=lambda v, t, way, tone_=tone_, low=low, high=high: tone_ + 0.16 * (1 - (v.z - low) / high))


def _splash(p, outline, color, kind=MATTE, deep=0.036, edge=0.010, lift=0.02, centre=(0, 1.05)):
    """Ocağın arkasındaki dik levha, borunun ardında."""
    p.add(plate(outline, deep, edge, (0, 0.424, 0), centre=centre), color, kind, lift=lift)


def _on_front(shape, x, z, out=0.0, turn=0.0):
    return placed(shape, (x, FRONT - out, z), (0, turn, 0))


def _flat(outline, thick=0.012, out=0.0, edge=0.004, centre=None):
    """Öne yapışan, kenarı pahlı levha; outline gövdenin kendi yerindedir."""
    centre = centre or (sum(a for a, _ in outline) / len(outline), sum(b for _, b in outline) / len(outline))
    return plate(outline, thick, edge, (0, FRONT - out, 0), centre=centre)


def _plume(long, wide, thick=0.014):
    """Ucu yuvarlak, ortası sırtlı tüy; dibi başlangıçta, yukarı uzanır."""
    line = _smooth([(-0.22, 0.0), (-0.44, 0.45), (-0.50, 0.76), (-0.30, 0.96), (0.0, 1.0), (0.30, 0.96), (0.50, 0.76), (0.44, 0.45), (0.22, 0.0)], 2)
    return plate([(a * wide, b * long) for a, b in line], thick, 0.006, centre=(0, long * 0.5))


def _ear(s, wide=0.150, high=0.190, lean=0.030, foot=0.935, x=0.535):
    """Üst köşeye konan sivri kulağın çizgisi."""
    return _smooth([(s * (x - wide / 2), foot), (s * (x - wide * 0.16 + lean), foot + high * 0.72), (s * (x + lean), foot + high), (s * (x + wide * 0.34 + lean * 0.7), foot + high * 0.56), (s * (x + wide / 2), foot)], 3, False)


def _tail(p, r, thick, color, kind=MATTE, low=0.925, high=1.900, turns=1.5, start=1.1, sides=9, tones=None, lift=0.0, tip=()):
    """Boruya sarılan kuyruk."""
    n = round(20 * turns)
    path = [(PIPE[0] + cos(start + tau * turns * k / n) * r, PIPE[1] + sin(start + tau * turns * k / n) * r, low + (high - low) * (k / n) ** 1.05) for k in range(n + 1)]
    path += curve([path[-1], *tip], 4)[1:] if tip else []
    radii = [thick * (1.0 - 0.42 * (k / (len(path) - 1)) ** 2) for k in range(len(path) - 1)] + [thick * 0.12]
    p.add(tube(path, radii, sides), color, kind, lift=lift, tones=tones)
    return path, radii


# --- 1: Miskin Kedi Şatosu ---
def stove_cat():
    """Tekir ocak: kulakları, bıyıkları, pati ayakları; kuyruğu borusuna sarılı."""
    p = _body("stove_cat", "orange", lift=-0.04, trim="wood_dark", rim="gold", hoop="gold_dark")
    for s in (1, -1):
        ear = _ear(s)
        p.add(plate(ear, 0.050, 0.012, (0, -0.362, 0), centre=(s * 0.540, 0.98)), "orange", MATTE, lift=0.0)
        inner = [((x - s * 0.545) * 0.56 + s * 0.545, (z - 0.950) * 0.64 + 0.958) for x, z in ear]
        p.add(plate(inner, 0.008, 0.003, (0, -0.411, 0), centre=(s * 0.540, 0.98)), "pink", MATTE, lift=0.06)
        # Yarı kapalı göz
        c = (s * 0.300, FRONT, 0.640)
        p.add(band([(0.086, 0.0), (0.102, 0.0), (0.103, 0.010), (0.092, 0.020), (0.084, 0.014)], 26, c, (HALF, 0, 0)), "wood_dark", GLAZE, lift=0.0)
        p.add(placed(turned([(0.087, 0.008), (0.060, 0.013), (0, 0.015)], 24), c, (HALF, 0, 0)), "flame", "flame", tones=tone(0.40, 0.0))
        p.add(orb((0.017, 0.008, 0.056), (c[0] - s * 0.012, FRONT - 0.016, 0.628), 10, 7), "black", GLAZE, tones=tone(0.10, 0.0))
        lid = [(cos(pi * k / 14) * 0.090, max(sin(pi * k / 14) * 0.090, 0.0)) for k in range(15)]
        p.add(placed(slab(lid, 0.020), (c[0], FRONT - 0.014, 0.650), (0, s * 0.16, 0)), "orange", MATTE, lift=-0.08)
        p.add(wire([(c[0] - 0.094, FRONT - 0.026, 0.652 + s * 0.015), (c[0], FRONT - 0.029, 0.642), (c[0] + 0.094, FRONT - 0.026, 0.652 - s * 0.015)], 0.0075, 6, 3), "wood_dark", MATTE, lift=-0.1)
        # Yanak ve bıyık
        p.add(orb((0.132, 0.044, 0.074), (s * 0.104, FRONT - 0.006, 0.512), 16, 10), "cream", MATTE, lift=0.06)
        for k, (z, drop) in enumerate(((0.548, 0.030), (0.516, 0.0), (0.484, -0.030))):
            p.add(wire([(s * 0.190, FRONT - 0.030, z), (s * 0.360, FRONT - 0.058, z + drop * 0.5 + 0.006), (s * 0.560, FRONT - 0.048, z + drop * 1.5 - 0.014)], [0.0085, 0.0070, 0.0030], 6, 3), "white", MATTE, lift=0.10)
            p.add(orb((0.0085, 0.005, 0.0085), (s * (0.110 + 0.030 * (k % 2)), FRONT - 0.0485, z - 0.004), 7, 4), "wood_dark", MATTE, lift=-0.1)
        for z, long in ((0.700, 0.300), (0.540, 0.360), (0.380, 0.300)):   # böğrünün çizgileri
            p.add(placed(leaf(long, 0.074, 0.010, ribs=5), (s * 0.583, 0.230, z), (HALF, 0, 0) if s > 0 else (HALF, 0, 0)), "wood_dark", MATTE, lift=0.10)
    for x, high in ((-0.078, 0.110), (0.0, 0.150), (0.078, 0.110)):
        p.add(_on_front(leaf(high, 0.040, 0.008, ribs=4), x, 0.828, 0.001, pi), "wood_dark", MATTE, lift=0.10)
    p.add(melted([orb((0.040, 0.026, 0.022), (0, FRONT - 0.050, 0.580), 12, 8), orb((0.018, 0.020, 0.022), (0, FRONT - 0.048, 0.562), 10, 7)], 0.008, 200), "pink", GLAZE, lift=0.0)
    grin = _smooth([(-0.300, 0.440), (-0.240, 0.290), (-0.110, 0.216), (0.0, 0.204), (0.110, 0.216), (0.240, 0.290), (0.300, 0.440), (0.150, 0.428), (0.0, 0.446), (-0.150, 0.428)], 3)
    _fire(p, grin, ("wood_dark", GLAZE), 0.0160, [0.052 * k for k in range(-4, 5)], steel=("steel", GILT))
    for s in (1, -1):   # köpek dişleri
        p.add(placed(turned([(0.020, 0.0), (0.015, 0.034), (0.0, 0.074)], 9, squash=(1, 0.8)), (s * 0.158, FRONT - 0.026, 0.436), (pi, 0, 0)), "white", GLAZE, lift=0.10)
    rings = lambda v, t, way: 0.20 + 0.34 * t if floor((v.z - 0.99) / 0.105) % 2 else 0.44 + 0.22 * t
    path, radii = _tail(p, ROUND + 0.046, 0.046, "orange", high=1.620, turns=1.35, tones=rings, tip=((0.172, 0.190, 1.730), (0.150, 0.180, 1.850), (0.190, 0.178, 1.935)))
    p.add(joined([orb((0.032, 0.032, 0.050), (0.181, 0.178, 1.918), 10, 7)]), "cream", MATTE, lift=0.06)
    back = _mirrored(_smooth([(0, 1.250), (0.220, 1.236), (0.420, 1.170), (0.540, 1.040), (0.570, 0.944)], 4, False))
    _splash(p, back, "orange", GLAZE, lift=-0.06)
    for dx, dz, r in ((0, 0, 0.056), (-0.072, 0.050, 0.025), (-0.028, 0.086, 0.027), (0.028, 0.086, 0.027), (0.072, 0.050, 0.025)):   # pati izi
        p.add(placed(orb((r, 0.008, r * (0.84 if r > 0.05 else 1.15)), (0, 0, 0), 14, 6), (-0.150 + dx, 0.388, 1.070 + dz)), "cream", MATTE, lift=0.06)
    _feet(p, lambda at, s: _toes(p, s, lambda x, y, z: at(x, y * 1.0, z * 1.45), "cream", size=1.36, spread=0.048))
    for s in (1, -1):
        p.add(wire([(s * 0.500, -0.290, 0.140), (s * 0.500, -0.310, 0.060)], [0.070, 0.076], 12, 2), "orange", MATTE, lift=-0.06)
    return _done(p)


# --- 2: Kaz Malikânesi ---
def stove_goose():
    """Beyaz emaye kaz: ateş gagasının altında, kanatları yanında, kuyruğu arkada; borusunda mavi fiyonk."""
    p = _body("stove_goose", "white", lift=-0.04, trim="blue", rim="gold", pipe="iron", hoop="blue")
    for s in (1, -1):
        p.add(orb((0.034, 0.016, 0.044), (s * 0.262, FRONT - 0.006, 0.700), 14, 9), "black", GLAZE, tones=tone(0.12, 0.05))
        p.add(orb((0.011, 0.006, 0.013), (s * 0.262 - 0.010, FRONT - 0.021, 0.716), 8, 5), "white", GLAZE, tones=tone(0.9, 0.0))
        p.add(wire([(s * 0.214, FRONT - 0.006, 0.768), (s * 0.262, FRONT - 0.010, 0.784), (s * 0.316, FRONT - 0.006, 0.766)], [0.005, 0.009, 0.004], 6, 3), "iron", MATTE, lift=-0.1)
        p.add(orb((0.056, 0.008, 0.036), (s * 0.392, FRONT - 0.001, 0.610), 14, 6), "pink", MATTE, tones=tone(0.56, 0.05))
        # Kanat: omuzdan geriye ve aşağı açılan uzun tüyler, üstünde kısaları
        for row, (count, long, wide) in enumerate(((6, 0.500, 0.130), (5, 0.300, 0.110))):
            for k in range(count):
                t = k / (count - 1)
                put = placed(_plume(long * (1.0 - 0.34 * t), wide), (0, 0, 0), (0, 0, HALF))
                p.add(placed(put, (s * (0.592 + 0.012 * row + 0.0030 * (count - k)), -0.200, 0.640), (-(1.62 + 1.02 * t), 0, 0)), "white", MATTE, lift=-0.16 + 0.10 * (k % 2) + 0.06 * row)
        p.add(orb((0.034, 0.080, 0.070), (s * 0.596, -0.190, 0.645), 14, 9), "white", MATTE, lift=0.0)
    # Gaga: üstü kabarık, altı dudak
    beak = melted([orb((0.150, 0.060, 0.050), (0, FRONT - 0.010, 0.588), 18, 10), orb((0.190, 0.070, 0.030), (0, FRONT - 0.020, 0.548), 18, 9), orb((0.060, 0.050, 0.044), (0, FRONT - 0.006, 0.640), 12, 8)], 0.0125, 620)
    p.add(beak, "orange", GLAZE, lift=0.02)
    skin = Skin(beak)
    for s in (1, -1):
        p.add(orb((0.013, 0.007, 0.008), skin.at(s * 0.046, 0.612, -0.001), 8, 5), "wood_dark", MATTE, lift=-0.2)
    mouth = _smooth([(-0.260, 0.528), (-0.246, 0.360), (-0.150, 0.236), (0.0, 0.210), (0.150, 0.236), (0.246, 0.360), (0.260, 0.528), (0.0, 0.534)], 4)
    _fire(p, mouth, ("orange", GLAZE), 0.0230, [0.066 * k for k in range(-3, 4)], lift=0.0)
    # Kuyruk yelpazesi
    fan = _mirrored(_smooth([(0, 1.170), (0.240, 1.150), (0.460, 1.090), (0.560, 1.000), (0.570, 0.944)], 4, False))
    _splash(p, fan, "white", GLAZE, lift=-0.10)
    for k in range(9):
        a = (k - 4) * 0.25
        p.add(placed(_plume(0.350 - 0.018 * abs(k - 4), 0.118), (-0.130 + sin(a) * 0.050, 0.388 - 0.010 * (k % 2), 1.000), (0.0, a, 0)), "white", MATTE, lift=0.0 if k % 2 else -0.18)
    p.add(orb((0.090, 0.030, 0.050), (-0.130, 0.376, 1.000), 14, 8), "white", MATTE, lift=0.04)
    # Boruda fiyonk ve başaklar
    _hoop(p, 1.200, "blue", MATTE, 0.040)
    knot = Vector((PIPE[0], PIPE[1] - ROUND - 0.024, 1.200))
    for s in (1, -1):
        p.add(placed(orb((0.088, 0.024, 0.046), (s * 0.084, 0, 0), 12, 8), knot, (0, -s * 0.30, 0)), "blue", MATTE, lift=0.02)
        p.add(placed(leaf(0.190, 0.064, 0.014, ribs=3), knot + Vector((s * 0.012, 0.0, -0.010)), (0.04, pi - s * 0.34, 0)), "blue", MATTE, lift=-0.06)
    p.add(orb((0.026, 0.026, 0.030), knot, 10, 7), "blue", MATTE, lift=0.14)
    for lean in (-0.34, -0.10, 0.16, 0.38):
        foot, top = knot + Vector((0, 0.012, 0)), knot + Vector((sin(lean) * 0.300, 0.004, cos(lean) * 0.300))
        p.add(tube([foot, top], 0.0055, 5), "yellow", MATTE, lift=-0.10)
        for j in range(5):
            q = foot.lerp(top, 0.58 + 0.10 * j)
            p.add(joined([placed(orb((0.013, 0.011, 0.024), (e * 0.011, 0, 0), 6, 4), q, (0, lean + e * 0.40, 0)) for e in (1, -1)]), "yellow", MATTE, lift=0.06 * (j % 2))

    def web(at, s):
        p.add(wire([at(0, 0.020, 0.150), at(0, 0.0, 0.080), at(0, -0.030, 0.030)], [0.044, 0.030, 0.030], 9, 3), "orange", MATTE, lift=0.0)
        rim = [(-0.034, 0.010), (-0.094, -0.108), (-0.050, -0.098), (0.0, -0.134), (0.050, -0.098), (0.094, -0.108), (0.034, 0.010)]
        p.add(placed(slab(rim, 0.026), at(0, 0.0, 0.013), (-HALF, 0, 0)), "orange", MATTE, lift=-0.04)
        for k in (-1, 0, 1):
            p.add(wire([at(0, -0.014, 0.036), at(k * 0.086, -0.104 - 0.024 * (k == 0), 0.022)], [0.021, 0.011], 7, 1), "orange", MATTE, lift=0.08)
    _feet(p, web)
    return _done(p)


# --- 3: Saat Kulesi ---
def _rivets(p, spots, r=0.011, color="gold"):
    p.add(joined([orb((r, r * 0.6, r), (x, FRONT - 0.001, z), 7, 4) for x, z in spots]), color, GILT, lift=0.16)


def stove_gears():
    """Bakır kazan: gözleri basınç saati, ağzı perçinli fırın kapağı; arkasında dişliler, borusunda kırmızı vana."""
    p = _body("stove_gears", "copper", GILT, lift=-0.14, trim="gold_dark", rim="gold", pipe="copper", hoop="gold")
    _rivets(p, [(s * 0.545, 0.215 + 0.072 * k) for s in (1, -1) for k in range(9)] + [(-0.473 + 0.0788 * k, 0.800) for k in range(13)])
    for s, lean in ((1, 0.9), (-1, -0.7)):
        c = (s * 0.310, FRONT, 0.640)
        p.add(band([(0.098, 0.0), (0.122, 0.0), (0.124, 0.016), (0.108, 0.034), (0.096, 0.026)], 28, c, (HALF, 0, 0)), "gold", GILT, lift=0.02)
        p.add(placed(turned([(0.099, 0.012), (0, 0.012)], 28), c, (HALF, 0, 0)), "cream", MATTE, tones=tone(0.66, 0.0))
        for k in range(9):
            a = HALF + (k - 4) * 0.56
            p.add(_on_front(box((0.008, 0.004, 0.020 if k % 4 else 0.030), (0, 0, 0.076), 0), c[0], c[2], 0.0135, HALF - a), "black" if k < 7 else "red", MATTE, tones=tone(0.16, 0.0) if k < 7 else None)
        p.add(_on_front(leaf(0.078, 0.022, 0.006, ribs=3), c[0], c[2], 0.016, lean), "red", GLAZE, lift=0.0)
        p.add(orb((0.018, 0.012, 0.018), (c[0], FRONT - 0.018, c[2]), 10, 6), "gold_dark", GILT, lift=0.06)
        p.add(wire([(s * 0.190, FRONT - 0.012, 0.790), (s * 0.310, FRONT - 0.016, 0.806 - 0.012 * s), (s * 0.420, FRONT - 0.012, 0.776)], [0.010, 0.015, 0.009], 7, 3), "gold_dark", GILT, lift=0.0)
    # Burun: küçük tapa; ağız: kapak
    p.add(placed(turned([(0.034, 0.0), (0.036, 0.016), (0.022, 0.024), (0.022, 0.040), (0.034, 0.052), (0.030, 0.066), (0, 0.070)], 8), (0, FRONT, 0.570), (HALF, 0, 0)), "gold", GILT, lift=0.06)
    door = _smooth([(-0.380, 0.216), (0.0, 0.208), (0.380, 0.216), (0.392, 0.360), (0.330, 0.486), (0.0, 0.508), (-0.330, 0.486), (-0.392, 0.360)], 4)
    p.add(_flat(door, 0.026, edge=0.008), "iron", GILT, lift=-0.06)
    grin = _smooth([(-0.310, 0.440), (-0.240, 0.300), (0.0, 0.252), (0.240, 0.300), (0.310, 0.440), (0.0, 0.412)], 4)
    _fire(p, grin, ("gold", GILT), 0.0120, [0.072 * k for k in range(-3, 4)], y=FRONT - 0.026, steel=("gold_dark", GILT))
    p.add(joined([orb((0.0095, 0.006, 0.0095), (x * 0.935, FRONT - 0.027, 0.362 + (z - 0.362) * 0.87), 7, 4) for x, z in door[::2]]), "gold", GILT, lift=0.16)
    for z in (0.290, 0.430):
        p.add(tube([(0.404, FRONT - 0.016, z - 0.030), (0.404, FRONT - 0.016, z + 0.030)], 0.016, 8), "gold_dark", GILT, lift=0.0)
    # Arkada birbirine geçen iki dişli
    back = _mirrored(_smooth([(0, 1.060), (0.300, 1.056), (0.520, 1.030), (0.570, 0.944)], 3, False))
    _splash(p, back, "copper", GILT, lift=-0.16)
    for x, y, z, teeth, r, tooth, color, turn in ((-0.290, 0.386, 1.090, 14, 0.240, 0.044, "gold", 0.0), (0.060, 0.350, 1.130, 9, 0.140, 0.040, "steel", 0.16)):
        rim = gear_shape(teeth, r, tooth)
        p.add(placed(plate(rim, 0.030, 0.006), (x, y, z), (0, turn, 0)), color, GILT, lift=-0.06)
        p.add(band([(r * 0.50, 0.0), (r * 0.70, 0.0), (r * 0.70, 0.010), (r * 0.50, 0.010)], 24, (x, y - 0.014, z), (HALF, 0, 0)), color, GILT, lift=-0.24)
        p.add(placed(turned([(r * 0.24, 0.0), (r * 0.22, 0.018), (r * 0.10, 0.026), (0, 0.028)], 12), (x, y - 0.014, z), (HALF, 0, 0)), "gold_dark", GILT, lift=0.08)
    # Vana ve düdük
    y = PIPE[1] - ROUND
    p.add(tube([(PIPE[0], y + 0.010, 1.240), (PIPE[0], y - 0.050, 1.240)], 0.020, 8), "gold_dark", GILT)
    p.add(ring(0.078, 0.013, (PIPE[0], y - 0.052, 1.240), 20, (HALF, 0, 0), 7), "red", GLAZE, lift=0.06)
    for k in range(4):
        a = tau * k / 4 + 0.4
        p.add(tube([(PIPE[0], y - 0.052, 1.240), (PIPE[0] + cos(a) * 0.074, y - 0.052, 1.240 + sin(a) * 0.074)], 0.0085, 6), "red", GLAZE, lift=0.0)
    p.add(orb(0.019, (PIPE[0], y - 0.056, 1.240), 10, 6), "gold", GILT, lift=0.1)
    x = PIPE[0] - ROUND
    p.add(wire([(x + 0.010, PIPE[1], 1.700), (x - 0.070, PIPE[1], 1.710), (x - 0.090, PIPE[1], 1.790)], 0.018, 9, 4), "gold_dark", GILT, lift=0.0)
    p.add(turned([(0.020, 1.780), (0.036, 1.790), (0.036, 1.870), (0.022, 1.880), (0.022, 1.896), (0.036, 1.904), (0.030, 1.950), (0, 1.966)], 12, (x - 0.090, PIPE[1], 0)), "gold", GILT, lift=0.06)

    def bolt(at, s):
        p.add(turned([(0.0, 0.0), (0.064, 0.0), (0.066, 0.034), (0.036, 0.046), (0.036, 0.128)], 6, at(0, -0.010, 0)), "gold_dark", GILT, lift=0.0)
    _feet(p, bolt)
    return _done(p)


# --- 4: Yarasa Köşkü ---
def stove_bat():
    """Mor emaye yarasa: kanatları arkada açık, iki dişi ateşin önünde; çubuğunda iki yavru uyur."""
    p = _body("stove_bat", "purple", lift=-0.02, trim="black", rim="gold", hoop="gold_dark")
    for s in (1, -1):
        ear = _ear(s, 0.160, 0.230, 0.020)
        p.add(plate(ear, 0.050, 0.012, (0, -0.362, 0), centre=(s * 0.540, 0.98)), "purple", MATTE, lift=-0.04)
        inner = [((x - s * 0.540) * 0.54 + s * 0.540, (z - 0.950) * 0.66 + 0.956) for x, z in ear]
        p.add(plate(inner, 0.008, 0.003, (0, -0.411, 0), centre=(s * 0.540, 0.98)), "pink", MATTE, lift=-0.06)
        c = (s * 0.235, FRONT, 0.655)
        p.add(placed(turned([(0.086, 0.0), (0.076, 0.020), (0.044, 0.034), (0, 0.040)], 22), c, (HALF, 0, 0)), "yellow", GLAZE, tones=tone(0.60, 0.10))
        p.add(orb((0.020, 0.010, 0.040), (c[0] - s * 0.016, FRONT - 0.034, 0.632), 10, 7), "black", GLAZE, tones=tone(0.10, 0.0))
        lid = [(cos(pi * k / 14) * 0.094, max(sin(pi * k / 14) * 0.094, 0.0)) for k in range(15)]
        p.add(placed(slab(lid, 0.050), (c[0], FRONT - 0.021, 0.664), (0, -s * 0.20, 0)), "purple", MATTE, lift=-0.18)
        p.add(orb((0.050, 0.008, 0.030), (s * 0.400, FRONT - 0.001, 0.540), 14, 6), "pink", MATTE, tones=tone(0.40, 0.05))
    nose = melted([orb((0.040, 0.026, 0.026), (0, FRONT - 0.012, 0.556), 12, 8)] + [orb((0.024, 0.024, 0.030), (s * 0.026, FRONT - 0.010, 0.574), 10, 7) for s in (1, -1)], 0.009, 260)
    p.add(nose, "pink", GLAZE, lift=-0.10)
    grin = _smooth([(-0.400, 0.500), (-0.330, 0.340), (-0.180, 0.250), (0.0, 0.228), (0.180, 0.250), (0.330, 0.340), (0.400, 0.500), (0.200, 0.446), (0.0, 0.470), (-0.200, 0.446)], 3)
    _fire(p, grin, ("black", GLAZE), 0.0150, [0.070 * k for k in range(-4, 5) if abs(k) != 2], steel=("black", GILT))
    for s in (1, -1):
        p.add(placed(turned([(0.028, 0.0), (0.020, 0.050), (0.0, 0.104)], 10, squash=(1, 0.8)), (s * 0.140, FRONT - 0.026, 0.452), (pi, 0, 0)), "white", GLAZE, lift=0.12)
        n = len(p.verts)
        _sleeper(p, s * 0.470, RAIL[0] - 0.006, 1.0, s > 0)
        for v in p.verts[n:]:
            v.z += RAIL[1] - UNDER
    # Kanatlar: parmakları altın, perdesi kara
    wing = _smooth([(0.0, 1.100), (0.090, 1.180), (0.200, 1.300)], 3, False)[:-1] + _smooth([(0.200, 1.300), (0.360, 1.400), (0.560, 1.372)], 3, False)[:-1] + _smooth([(0.560, 1.372), (0.566, 1.220), (0.620, 1.080)], 3, False)[:-1] + _smooth([(0.620, 1.080), (0.560, 1.060), (0.510, 0.944)], 3, False)
    _splash(p, _mirrored(wing), "black", MATTE, 0.030, lift=0.06, centre=(0, 1.08))
    for s in (1, -1):
        for a, b in (((0.200, 1.300), (0.560, 1.368)), ((0.200, 1.300), (0.616, 1.084)), ((0.200, 1.300), (0.420, 0.960)), ((0.060, 1.060), (0.200, 1.300))):
            p.add(wire([(s * a[0], 0.390, a[1]), (s * (a[0] + b[0]) / 2, 0.382, (a[1] + b[1]) / 2 + 0.018), (s * b[0], 0.392, b[1])], [0.015, 0.012, 0.006], 7, 3), "purple", MATTE, lift=0.04)
        p.add(placed(turned([(0.014, 0.0), (0.010, 0.030), (0, 0.060)], 7), (s * 0.196, 0.388, 1.300), (0, -s * 0.2, 0)), "gold", GILT, lift=0.1)
    _feet(p, lambda at, s: _toes(p, s, lambda x, y, z: at(x, y, z * 1.3), "purple", ("gold", GILT), size=1.16, spread=0.042, lift=-0.10))
    for s in (1, -1):
        p.add(wire([(s * 0.500, -0.290, 0.140), (s * 0.500, -0.312, 0.050)], [0.060, 0.066], 11, 2), "purple", MATTE, lift=-0.12)
    return _done(p)


# --- 5: Gece Operası ---
def stove_lyre():
    """Ocak bir sahnedir: kadife perdelerin arasında ateş oynar, iki maske seyreder; arkasında yaldızlı lir."""
    p = _body("stove_lyre", "red_dark", lift=0.02, trim="gold_dark", rim="gold", pipe="black", hoop="gold")
    arch = [(-0.330, 0.226), (-0.330, 0.520)] + [(cos(pi - pi * k / 14) * 0.330, 0.520 + sin(pi * k / 14) * 0.230) for k in range(1, 14)] + [(0.330, 0.520), (0.330, 0.226)]
    _fire(p, arch, None)
    wide = [(-0.385, 0.200), (-0.385, 0.530)] + [(cos(pi - pi * k / 14) * 0.385, 0.530 + sin(pi * k / 14) * 0.265) for k in range(1, 14)] + [(0.385, 0.530), (0.385, 0.200)]
    p.add(tube([(x, FRONT - 0.016, z) for x, z in wide], 0.026, 9), "gold", GILT, lift=0.02)
    p.add(tube([(x * 0.93, FRONT - 0.018, 0.47 + (z - 0.47) * 0.95) for x, z in wide], 0.0090, 6), "gold_dark", GILT, lift=0.06)
    for s in (1, -1):   # perdenin kıvrımları: yukarıdan gelir, bağında toplanır, aşağı dökülür
        for k in range(5):
            top, tie = 0.345 - 0.062 * k, 0.335 - 0.016 * k
            high = 0.520 + 0.225 * max(1 - (top / 0.345) ** 2, 0.0) ** 0.5
            p.add(wire([(s * top, FRONT - 0.016, high), (s * (top * 0.80 + tie * 0.20), FRONT - 0.022, 0.580), (s * tie, FRONT - 0.026, 0.420), (s * (tie - 0.008 * k), FRONT - 0.022, 0.330), (s * (0.338 - 0.026 * k), FRONT - 0.020, 0.222)], [0.024, 0.026, 0.015, 0.019, 0.023], 7, 4), "red", MATTE, lift=-0.06 + 0.07 * (k % 2))
        p.add(wire([(s * 0.366, FRONT - 0.030, 0.430), (s * 0.310, FRONT - 0.050, 0.412), (s * 0.254, FRONT - 0.034, 0.424)], 0.010, 7, 3), "gold", GILT, lift=0.10)
        p.add(turned([(0.0, 0.070), (0.012, 0.064), (0.015, 0.046), (0.011, 0.040), (0.020, 0.0), (0, 0.0)], 9, (s * 0.318, FRONT - 0.050, 0.344)), "gold", GILT, lift=0.0)
        _mask(p, (s * 0.476, FRONT + 0.006, 0.700), s * 0.12, s < 0, "cream" if s < 0 else "gold")
    for k in range(5):   # saçaklı üst perde
        x = (k - 2) * 0.118
        p.add(placed(orb((0.070, 0.020, 0.062), (0, 0, 0), 12, 8), (x, FRONT - 0.030, 0.720 - 0.016 * abs(k - 2))), "red", MATTE, lift=0.0 if k % 2 else -0.08)
        p.add(wire([(x - 0.062, FRONT - 0.040, 0.706 - 0.016 * abs(k - 2)), (x, FRONT - 0.052, 0.660 - 0.016 * abs(k - 2)), (x + 0.062, FRONT - 0.040, 0.706 - 0.016 * abs(k - 2))], 0.0075, 6, 3), "gold", GILT, lift=0.10)
    p.add(box((0.830, 0.060, 0.034), (0, FRONT - 0.026, 0.190), 0.010), "gold", GILT, lift=0.0)
    for k in range(7):   # sahne önü ışıkları
        x = (k - 3) * 0.118
        p.add(placed(turned([(0.0, 0.0), (0.024, 0.006), (0.030, 0.026), (0.022, 0.028), (0.0, 0.018)], 12), (x, FRONT - 0.046, 0.206), (0.9, 0, 0)), "gold", GILT, lift=0.10)
        p.add(orb(0.0125, (x, FRONT - 0.064, 0.222), 9, 6), "flame", "flame", tones=tone(0.55, 0.0))
    # Lir
    back = _mirrored(_smooth([(0, 1.120), (0.160, 1.110), (0.300, 1.060), (0.430, 1.080), (0.540, 1.030), (0.570, 0.944)], 4, False))
    _splash(p, back, "red_dark", GLAZE, lift=0.0)
    x0 = -0.140
    for s in (1, -1):
        p.add(wire([(x0 + s * 0.030, 0.380, 1.010), (x0 + s * 0.170, 0.376, 1.060), (x0 + s * 0.190, 0.372, 1.200), (x0 + s * 0.120, 0.372, 1.300), (x0 + s * 0.170, 0.372, 1.395), (x0 + s * 0.226, 0.372, 1.372), (x0 + s * 0.206, 0.372, 1.334)], [0.028, 0.032, 0.026, 0.020, 0.018, 0.015, 0.010], 9, 4), "gold", GILT, lift=0.04)
        p.add(wire(spiral((s * 0.420, 0.382, 1.010), HALF, -s, 0.074, 0.012, 1.3, 14), [0.017, 0.013, 0.008], 7, 1), "gold", GILT, lift=0.0)
        p.add(placed(leaf(0.150, 0.066, 0.016, ribs=4), (s * 0.300, 0.380, 1.000), (0, s * 1.0, 0)), "gold", GILT, lift=-0.06)
    p.add(tube([(x0 - 0.150, 0.372, 1.306), (x0 + 0.150, 0.372, 1.306)], 0.014, 8), "gold", GILT, lift=0.08)
    for k in range(-2, 3):
        p.add(tube([(x0 + k * 0.034, 0.374, 1.040), (x0 + k * 0.034, 0.374, 1.300)], 0.0042, 5), "silver", GILT, lift=0.16)
    p.add(orb((0.070, 0.030, 0.040), (x0, 0.378, 1.016), 14, 8), "gold", GILT, lift=0.10)

    def scroll(at, s):
        p.add(wire([at(0.020, 0.040, 0.140), at(-0.010, 0.0, 0.110), at(0.030, -0.040, 0.070), at(0.030, -0.010, 0.026)], [0.044, 0.040, 0.032, 0.026], 10, 4), "gold", GILT, lift=0.0)
        p.add(wire(spiral(at(0.030, -0.014, 0.040), 0.6, 1, 0.040, 0.008, 1.2, 12, "yz"), [0.022, 0.018, 0.010], 7, 1), "gold", GILT, lift=0.06)
        p.add(placed(leaf(0.110, 0.070, 0.016, bend=0.010, ribs=3), at(0.006, -0.040, 0.136), (pi + 0.2, 0, 0)), "gold", GILT, lift=0.10)
    _feet(p, scroll)
    return _done(p)


# --- 6: Korsan Köşkü ---
def _arm(p, path, r, color="ruby", suck="cream", side=1, count=9):
    """Ahtapotun kolu: ucuna doğru incelir, iç kenarında vantuzlar."""
    way = curve(path, 4)
    n = len(way)
    radii = [r * (1 - (k / (n - 1)) ** 1.6) + 0.006 for k in range(n)]
    p.add(tube(way, radii, 8), color, MATTE, lift=0.0)
    for j in range(count):
        k = 1 + round((n - 5) * j / max(count - 1, 1))
        run = (way[k + 1] - way[k - 1]).normalized()
        edge = Vector((-run.z, 0, run.x)) * side
        q = way[k] + edge * radii[k] * 0.62 + Vector((0, -radii[k] * 0.72, 0))
        p.add(placed(turned([(radii[k] * 0.42, 0.0), (radii[k] * 0.36, radii[k] * 0.20), (radii[k] * 0.16, radii[k] * 0.12), (0, radii[k] * 0.10)], 7), q, (HALF, 0, 0)), suck, MATTE, lift=0.06)


def stove_helm():
    """Lombozdan ateşi görünen dalgıç ocağı; arkasından ahtapot sarılmış, kollarıyla ısınıyor."""
    p = _body("stove_helm", "blue_dark", lift=0.06, trim="copper", rim="copper", pipe="iron", hoop="copper")
    c = (0.0, 0.500)
    p.add(placed(band([(0.226, 0.0), (0.300, 0.0), (0.302, 0.020), (0.280, 0.040), (0.240, 0.044), (0.224, 0.030)], 36), (c[0], FRONT, c[1]), (HALF, 0, 0)), "copper", GILT, lift=0.02)
    _fire(p, circle(0.232, 28, c), None)
    for turn in (0.0, HALF):
        p.add(tube([(c[0] - cos(turn) * 0.236, FRONT - 0.020, c[1] - sin(turn) * 0.236), (c[0], FRONT - 0.026, c[1]), (c[0] + cos(turn) * 0.236, FRONT - 0.020, c[1] + sin(turn) * 0.236)], 0.0120, 7), "copper", GILT, lift=0.0)
    for k in range(10):
        a = tau * (k + 0.5) / 10
        p.add(placed(turned([(0.020, 0.0), (0.020, 0.012), (0.010, 0.020), (0, 0.021)], 6), (c[0] + cos(a) * 0.264, FRONT - 0.038, c[1] + sin(a) * 0.264), (HALF, 0, 0)), "gold", GILT, lift=0.06)
    for s in (1, -1):   # menteşe ile mandal
        p.add(box((0.070, 0.036, 0.110 if s < 0 else 0.050), (s * 0.326, FRONT - 0.012, c[1]), 0.012), "copper", GILT, lift=-0.06)
    p.add(tube([(0.340, FRONT - 0.040, c[1]), (0.340, FRONT - 0.040, c[1] - 0.090)], [0.014, 0.011], 8), "gold", GILT, lift=0.06)
    _plait(p, [(-0.600 + 0.100 * k, FRONT - 0.020, 0.806 - 0.006 * sin(pi * k / 12)) for k in range(13)], 0.018, "cream", lift=-0.04, turns=10)
    # Kollar: yanlardan dolanır, uçları kıvrılır
    y = FRONT - 0.034
    _arm(p, [(-0.550, -0.150, 0.560), (-0.604, -0.290, 0.520), (-0.600, y, 0.440), (-0.500, y - 0.012, 0.330), (-0.390, y - 0.006, 0.250), (-0.290, y, 0.196), (-0.200, y, 0.214), (-0.196, y, 0.270), (-0.240, y, 0.280)], 0.050, side=-1)
    _arm(p, [(-0.550, -0.190, 0.790), (-0.600, -0.290, 0.764), (-0.600, y, 0.716), (-0.510, y - 0.012, 0.660), (-0.420, y - 0.006, 0.706), (-0.380, y, 0.760), (-0.410, y, 0.784), (-0.440, y, 0.762)], 0.042, side=-1, count=7)
    _arm(p, [(0.550, -0.150, 0.660), (0.604, -0.290, 0.620), (0.600, y, 0.560), (0.510, y - 0.012, 0.430), (0.440, y - 0.006, 0.310), (0.340, y, 0.220), (0.250, y, 0.226), (0.246, y, 0.276), (0.290, y, 0.290)], 0.048, side=1)
    _arm(p, [(0.550, -0.190, 0.810), (0.600, -0.290, 0.800), (0.600, y, 0.772), (0.540, y - 0.010, 0.700), (0.470, y - 0.006, 0.716), (0.440, y, 0.766), (0.470, y, 0.786), (0.494, y, 0.768)], 0.036, side=1, count=6)
    # Başı arkadan bakıyor; bir kolu boruda
    head = melted([orb((0.220, 0.090, 0.190), (-0.160, 0.350, 1.190), 18, 12), orb((0.260, 0.086, 0.090), (-0.160, 0.340, 1.000), 16, 9), orb((0.160, 0.080, 0.130), (-0.190, 0.360, 1.300), 14, 10)], 0.0165, 800)
    p.add(head, "ruby", MATTE, lift=-0.02)
    skin = Skin(head)
    for s in (1, -1):
        at = skin.at(-0.160 + s * 0.092, 1.110, -0.026)
        p.add(orb((0.066, 0.046, 0.070), at, 16, 11), "white", GLAZE, tones=tone(0.66, 0.10))
        p.add(orb((0.032, 0.014, 0.038), at + Vector((0.012, -0.040, -0.016)), 11, 7), "black", GLAZE, tones=tone(0.10, 0.0))
        p.add(orb((0.010, 0.006, 0.011), at + Vector((0.000, -0.053, 0.002)), 7, 5), "white", GLAZE, tones=tone(0.9, 0.0))
        p.add(wire([at + Vector((-s * 0.060, -0.020, 0.072 - 0.006)), at + Vector((0, -0.036, 0.074)), at + Vector((s * 0.062, -0.014, 0.050))], [0.014, 0.019, 0.010], 7, 3), "ruby", MATTE, lift=-0.16)
    for x, z, r in ((-0.300, 1.270, 0.022), (-0.250, 1.340, 0.016), (-0.040, 1.300, 0.018), (-0.330, 1.170, 0.014)):
        p.add(skin.patch(x, z, r, r, 0.004, n=12), "orange", MATTE, lift=0.0)
    p.add(wire([skin.at(-0.200, 1.020, 0.002), skin.at(-0.160, 1.006, 0.004), skin.at(-0.120, 1.022, 0.002)], [0.005, 0.008, 0.005], 6, 3), "red_dark", MATTE, lift=-0.2)
    _tail(p, ROUND + 0.036, 0.040, "ruby", low=1.000, high=1.720, turns=2.1, start=2.7, tip=((0.196, 0.180, 1.790), (0.160, 0.172, 1.850), (0.178, 0.170, 1.905), (0.218, 0.168, 1.890)))
    _plait(p, [(PIPE[0] + cos(tau * 2.4 * k / 40) * (ROUND + 0.016), PIPE[1] + sin(tau * 2.4 * k / 40) * (ROUND + 0.016), 2.210 + 0.110 * k / 40) for k in range(0, 41, 2)], 0.018, "cream", lift=-0.04, turns=15)

    def keg(at, s):
        p.add(turned([(0.0, 0.0), (0.046, 0.0), (0.066, 0.040), (0.068, 0.066), (0.060, 0.104), (0.044, 0.128)], 12, at(0, -0.006, 0)), "wood_light", MATTE, lift=-0.06)
        for z, r in ((0.026, 0.0605), (0.100, 0.0615)):
            p.add(turned([(r, z - 0.010), (r + 0.006, z - 0.009), (r + 0.006, z + 0.009), (r, z + 0.010)], 12, at(0, -0.006, 0)), "copper", GILT, lift=0.0)
    _feet(p, keg)
    return _done(p)


# --- 7: Buz Şatosu ---
def _sock(p, x, color, trim, way=1, size=1.0, swing=0.0):
    """Çubukta kuruyan örgü çorap."""
    line = _smooth([(-0.040, 0.0), (-0.042, -0.100), (-0.050, -0.150), (-0.030, -0.196), (0.050, -0.200), (0.104, -0.182), (0.106, -0.146), (0.052, -0.126), (0.040, -0.090), (0.040, 0.0)], 2)
    top = Vector((x, RAIL[0] - 0.014, RAIL[1] + 0.006))
    put = lambda shape: placed(shape, top, (0, swing, 0))
    p.add(put(plate([(way * a * size, b * size) for a, b in line], 0.026, 0.009, (0, 0.010, 0), centre=(0, -0.10 * size))), color, MATTE, lift=0.0)
    p.add(put(box((0.096 * size, 0.040, 0.034), (0, 0, -0.012), 0.010)), trim, MATTE, lift=0.06)
    for k in (1, 2):
        p.add(put(box((0.086 * size, 0.0300, 0.012), (way * -0.001, -0.004, -0.030 * k * size - 0.018), 0.003)), trim, MATTE, lift=0.04)


def stove_frost():
    """Mavi beyaz çinili soba: ağzı buzdan kulübe, çubuğunda çorap ile eldiven kurur; arkasında penguen ellerini ısıtır."""
    p = _body("stove_frost", "blue_dark", MATTE, lift=-0.10, trim="silver", rim="silver", pipe="blue_dark", hoop="silver")
    w, h = 0.1900, 0.1640
    for j in range(4):
        for k in range(6):
            x, z = (k - 2.5) * w, 0.248 + j * h
            if abs(x) < 0.34 and z < 0.60:
                continue
            odd = (j + k) % 2
            p.add(box((w - 0.010, 0.016, h - 0.010), (x, FRONT - 0.004, z), 0.005), "white" if odd else "diamond", GLAZE, tones=tone(0.52 if odd else 0.40, 0.24))
            if odd:
                p.add(joined([_on_front(box((0.0075, 0.004, 0.118), (0, 0, 0), 0), x, z, 0.0125, pi * i / 3) for i in range(3)]
                             + [_on_front(box((0.0055, 0.004, 0.030), (e * 0.011, 0, 0.040), 0, (0, e * 0.8, 0)), x, z, 0.0125, pi * i / 3) for i in range(6) for e in (1, -1)]), "blue", MATTE, lift=0.0)
    for s in (1, -1):
        for j in range(4):
            for k in range(4):
                odd = (j + k) % 2
                p.add(box((0.016, 0.1780, h - 0.010), (s * 0.589, (k - 1.5) * 0.188, 0.248 + j * h), 0.005), "white" if odd else "diamond", GLAZE, tones=tone(0.50 if odd else 0.40, 0.22))
    # Kulübenin ağzı: buz kalıpları
    arch = [(-0.215, 0.186), (-0.215, 0.330)] + [(cos(pi - pi * k / 12) * 0.215, 0.330 + sin(pi * k / 12) * 0.215) for k in range(1, 12)] + [(0.215, 0.330), (0.215, 0.186)]
    _fire(p, arch, None, y=FRONT - 0.006, bars=[-0.140, -0.070, 0.0, 0.070, 0.140], steel=("silver", GILT))
    n = 9
    for k in range(n):
        a0, a1 = pi * k / n + 0.020, pi * (k + 1) / n - 0.020
        q = [(cos(a) * r, 0.330 + sin(a) * r) for a, r in ((a0, 0.222), (a1, 0.222), (a1, 0.340), ((a0 + a1) / 2, 0.346), (a0, 0.340))]
        p.add(_flat(q, 0.064, edge=0.014), "diamond", GLAZE, tones=tone(0.36 + 0.07 * (k % 3), 0.30))
    for s in (1, -1):
        for z in (0.206, 0.290):
            p.add(box((0.116, 0.064, 0.080), (s * 0.282, FRONT - 0.030, z), 0.014), "diamond", GLAZE, tones=tone(0.40 if z < 0.25 else 0.48, 0.28))
    _sock(p, -0.480, "red", "white", 1, 1.0, 0.05)
    _sock(p, 0.300, "green", "white", 1, 0.92, -0.06)
    # Eldiven
    mitt = _smooth([(-0.042, 0.0), (-0.050, -0.070), (-0.052, -0.120), (-0.030, -0.160), (0.014, -0.162), (0.038, -0.128), (0.040, -0.096), (0.066, -0.110), (0.084, -0.096), (0.072, -0.066), (0.042, -0.040), (0.040, 0.0)], 2)
    top = Vector((0.490, RAIL[0] - 0.014, RAIL[1] + 0.006))
    p.add(placed(plate(mitt, 0.030, 0.010, (0, 0.012, 0), centre=(0, -0.09)), top, (0, 0.08, 0)), "blue", MATTE, lift=0.04)
    p.add(placed(box((0.096, 0.042, 0.034), (0, 0, -0.012), 0.010), top, (0, 0.08, 0)), "white", MATTE, lift=0.06)
    # Arkada kar tepeleri ve penguen
    back = _smooth([(-0.570, 0.944), (-0.560, 1.060), (-0.420, 1.130), (-0.260, 1.090), (-0.060, 1.060), (0.140, 1.120), (0.320, 1.180), (0.500, 1.110), (0.566, 1.020), (0.570, 0.944)], 4, False)
    _splash(p, back, "white", MATTE, 0.050, 0.020, lift=0.02)
    c = Vector((-0.150, 0.340, 0.956))
    body = melted([orb((0.096, 0.070, 0.130), c + Vector((0, 0, 0.126)), 14, 10), orb((0.072, 0.060, 0.072), c + Vector((0, -0.004, 0.276)), 14, 10)], 0.0110, 520)
    p.add(body, "black", MATTE, lift=0.10)
    skin = Skin(body)
    p.add(skin.patch(c.x, c.z + 0.110, 0.066, 0.096, 0.007, n=18), "white", MATTE, lift=0.04)
    for s in (1, -1):
        p.add(skin.patch(c.x + s * 0.026, c.z + 0.286, 0.027, 0.034, 0.005, n=12), "white", MATTE, lift=0.06)
        p.add(orb((0.0085, 0.006, 0.011), skin.at(c.x + s * 0.026, c.z + 0.290, 0.007), 7, 5), "black", GLAZE, tones=tone(0.1, 0.0))
        p.add(wire([c + Vector((s * 0.084, -0.010, 0.190)), c + Vector((s * 0.112, -0.060, 0.170)), c + Vector((s * 0.080, -0.128, 0.166))], [0.026, 0.026, 0.012], 8, 3, squash=0.6), "black", MATTE, lift=0.12)
        p.add(orb((0.040, 0.050, 0.016), c + Vector((s * 0.046, -0.062, 0.010)), 10, 6), "orange", MATTE, lift=0.04)
    p.add(placed(turned([(0.020, 0.0), (0.013, 0.022), (0, 0.046)], 8, squash=(1, 0.6)), skin.at(c.x, c.z + 0.262, -0.006), (HALF, 0, 0)), "orange", GLAZE, lift=0.06)
    p.add(ring(0.070, 0.021, c + Vector((0, -0.006, 0.216)), 18, tube_sides=7, squash=(1, 0.86)), "red", MATTE, lift=0.04)
    p.add(wire([c + Vector((0.030, -0.068, 0.212)), c + Vector((0.040, -0.082, 0.160)), c + Vector((0.034, -0.080, 0.110))], [0.020, 0.019, 0.022], 7, 2, squash=0.6), "red", MATTE, lift=0.0)

    def block(at, s):
        p.add(box((0.140, 0.130, 0.124), at(0, 0.0, 0.066), 0.016), "diamond", GLAZE, tones=tone(0.38, 0.32))
    _feet(p, block)
    return _done(p)


# --- 8: Oyuncak Şatosu ---
def stove_abacus():
    """Oyuncak ocak: gözleri kocaman iki düğme, çubuğunda abaküs boncukları, arkasında sayılı küpler."""
    p = _body("stove_abacus", "yellow", lift=0.0, trim="red", rim="silver", pipe="", hoop="white")
    for k, (low, top) in enumerate(((0.950, 1.452), (1.508, 2.052), (2.108, 2.632), (2.688, 2.940))):   # borusu renk renk
        p.add(turned([(ROUND, low - 0.030), (ROUND, top + 0.030 if top < 2.9 else 2.940)], 22, (*PIPE, 0)), ("red", "green", "blue", "yellow")[k], GLAZE, lift=0.0)
    for k, color in enumerate(("red", "red", "blue", "green", "blue", "yellow", "green", "red")):
        x = (-0.520, -0.460, -0.400, -0.080, -0.020, 0.380, 0.440, 0.500)[k]
        p.add(turned([(0.010, -0.025), (0.030, -0.014), (0.034, 0.0), (0.030, 0.014), (0.010, 0.025)], 14, (x, *RAIL), (0, HALF, 0)), color, GLAZE, lift=0.10)
    for s, color in ((1, "blue"), (-1, "blue")):   # düğme gözler
        c = (s * 0.262, FRONT, 0.640)
        face = [(0.118, 0.0), (0.124, 0.012), (0.118, 0.026), (0.098, 0.030), (0.088, 0.020), (0, 0.018)]
        p.add(placed(turned(face, 30), c, (HALF, 0, 0)), color, GLAZE, lift=0.02)
        for dx, dz in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            p.add(placed(turned([(0.0165, 0.0), (0, 0.0)], 12), (c[0] + dx * 0.030, FRONT - 0.0188, c[2] + dz * 0.030), (HALF, 0, 0)), "black", MATTE, tones=tone(0.14, 0.0))
        for way in (1, -1):
            p.add(wire([(c[0] - 0.030, FRONT - 0.016, c[2] - way * 0.030), (c[0], FRONT - 0.032, c[2]), (c[0] + 0.030, FRONT - 0.016, c[2] + way * 0.030)], 0.0078, 7, 3), "white", MATTE, lift=0.06)
        p.add(wire([(c[0] - 0.072, FRONT - 0.006, 0.776 - s * 0.010), (c[0], FRONT - 0.012, 0.800), (c[0] + 0.072, FRONT - 0.006, 0.776 + s * 0.010)], [0.010, 0.014, 0.010], 8, 3), "red", GLAZE, lift=0.0)
        p.add(orb((0.056, 0.010, 0.040), (s * 0.440, FRONT - 0.001, 0.520), 14, 6), "red", GLAZE, tones=tone(0.66, 0.05))
    p.add(orb((0.048, 0.042, 0.048), (0, FRONT - 0.014, 0.548), 16, 10), "red", GLAZE, lift=0.10)
    grin = _smooth([(-0.340, 0.450), (-0.290, 0.330), (-0.160, 0.244), (0.0, 0.222), (0.160, 0.244), (0.290, 0.330), (0.340, 0.450), (0.170, 0.412), (0.0, 0.402), (-0.170, 0.412)], 3)
    _fire(p, grin, ("red", GLAZE), 0.0200, [0.084 * k for k in range(-3, 4)], 0.0105, ("white", GLAZE), lift=0.04)
    for s in (1, -1):   # böğründe yıldız
        p.add(placed(plate(star(5, 0.190, 0.096), 0.016, 0.005), (s * 0.588, 0.020, 0.480), (0, 0, s * HALF)), "white", GLAZE, lift=0.0)
    # Arkada küpler: 1, 2, 3
    low = _mirrored(_smooth([(0, 1.000), (0.300, 1.000), (0.540, 0.992), (0.570, 0.944)], 3, False))
    _splash(p, low, "red", GLAZE, lift=0.0)
    for x, z, size, turn, color, text in ((-0.420, 1.096, 0.184, 0.05, "blue", "1"), (-0.200, 1.096, 0.184, -0.06, "green", "2"), (-0.316, 1.284, 0.178, 0.10, "yellow", "3")):
        at = (x, 0.346, z)
        # yüzü -Y'ye bakan küp; önünde renkli çerçeve ile rakam
        p.add(placed(box((size, 0.140, size), (0, 0, 0), 0.016), at, (0, turn * 0.5, turn)), "wood_light", MATTE, lift=0.02)
        inner = size * 0.40
        p.add(placed(plate([(-inner, -inner), (inner, -inner), (inner, inner), (-inner, inner)], 0.010, 0.003, (0, -0.069, 0)), at, (0, turn * 0.5, turn)), color, GLAZE, lift=0.02)
        for shape in _digit(text, 0.0215):
            p.add(placed(([Vector((a, -0.0812, b)) for a, b in shape[0]], shape[1]), at, (0, turn * 0.5, turn)), "white" if color != "yellow" else "red", MATTE, tones=tone(0.78 if color != "yellow" else 0.50, 0.0))
    # Zıplayan top
    ball = Vector((0.060, 0.350, 1.076))
    p.add(orb(0.084, ball, 20, 13), "red", GLAZE, lift=0.0)
    p.add(placed(band([(0.0845, -0.022), (0.0875, -0.021), (0.0885, 0.0), (0.0875, 0.021), (0.0845, 0.022)], 24), ball, (0.4, 0.5, 0)), "white", GLAZE, lift=0.0)

    def ball_foot(at, s):
        color = "blue" if s > 0 else "green"
        p.add(turned([(0.0, 0.0), (0.030, 0.0), (0.062, 0.024), (0.072, 0.064), (0.062, 0.104), (0.040, 0.128)], 16, at(0, -0.006, 0)), color, GLAZE, lift=0.06)
    _feet(p, ball_foot)
    return _done(p)


# --- 9: Simya Laboratuvarı ---
def stove_flasks():
    """Koca ağızlı kurbağa ocak: gözleri üstten bakar; borusunda bakır imbik dolanır, arkasında mantarlar bitmiş."""
    p = _body("stove_flasks", "green", lift=-0.04, trim="copper", rim="copper", pipe="iron", hoop="copper")
    belly = _smooth([(-0.470, 0.190), (-0.505, 0.340), (-0.400, 0.450), (0.0, 0.480), (0.400, 0.450), (0.505, 0.340), (0.470, 0.190), (0.0, 0.180)], 4)
    p.add(_flat(belly, 0.016, edge=0.006), "yellow", GLAZE, lift=-0.04)
    for s in (1, -1):
        c = Vector((s * 0.350, FRONT - 0.006, 0.728))
        p.add(melted([orb((0.118, 0.056, 0.104), c, 18, 12), orb((0.150, 0.030, 0.060), c + Vector((0, 0.010, -0.050)), 14, 8)], 0.0125, 420), "green", GLAZE, lift=-0.04)
        p.add(orb((0.080, 0.050, 0.080), c + Vector((0, -0.022, 0.002)), 20, 13), "yellow", GLAZE, tones=tone(0.56, 0.14))
        p.add(orb((0.050, 0.010, 0.024), c + Vector((-s * 0.008, -0.068, -0.004)), 14, 8), "black", GLAZE, tones=tone(0.10, 0.0))
        p.add(orb((0.011, 0.005, 0.011), c + Vector((-s * 0.008 - 0.018, -0.075, 0.018)), 8, 5), "white", GLAZE, tones=tone(0.9, 0.0))
        lid = [(cos(pi * k / 14) * 0.092, max(sin(pi * k / 14) * 0.092, 0.0)) for k in range(15)]
        p.add(placed(slab(lid, 0.092), c + Vector((0, -0.030, 0.022)), (0, s * 0.10, 0)), "green", GLAZE, lift=-0.14)
        p.add(orb((0.012, 0.006, 0.016), (s * 0.040, FRONT - 0.004, 0.690), 8, 5), "black", MATTE, tones=tone(0.20, 0.0))
        p.add(orb((0.050, 0.010, 0.034), (s * 0.520, FRONT - 0.001, 0.500), 12, 6), "pink", MATTE, tones=tone(0.50, 0.05))
    for x, z, r in ((-0.100, 0.786, 0.026), (0.110, 0.770, 0.020), (-0.030, 0.740, 0.014), (-0.545, 0.620, 0.018), (0.552, 0.640, 0.022)):   # benekler
        p.add(orb((r, 0.007, r * 0.86), (x, FRONT - 0.001, z), 12, 5), "green", MATTE, lift=-0.34)
    grin = _smooth([(-0.440, 0.560), (-0.400, 0.440), (-0.240, 0.330), (0.0, 0.296), (0.240, 0.330), (0.400, 0.440), (0.440, 0.560), (0.220, 0.584), (0.0, 0.600), (-0.220, 0.584)], 3)
    _fire(p, grin, ("green", GLAZE), 0.0230, [0.080 * k for k in range(-4, 5)], steel=("copper", GILT), y=FRONT - 0.020, lift=-0.10)
    tongue = melted([orb((0.082, 0.050, 0.018), (0.170, FRONT - 0.022, 0.330), 12, 7), orb((0.060, 0.020, 0.056), (0.178, FRONT - 0.046, 0.290), 12, 8)], 0.0110, 260)
    p.add(tongue, "pink", GLAZE, lift=0.0)
    # Bakır imbik: boruya dolanır, ucu şişeye akar
    coil = [(PIPE[0] + cos(0.6 + tau * 4.5 * k / 72) * (ROUND + 0.026), PIPE[1] + sin(0.6 + tau * 4.5 * k / 72) * (ROUND + 0.026), 1.130 + 0.270 * k / 72) for k in range(73)]
    p.add(tube(coil, 0.0165, 8), "copper", GILT, lift=0.10)
    a = Vector(coil[0])
    p.add(wire([a, a + Vector((-0.020, -0.090, -0.006)), a + Vector((-0.240, -0.060, -0.010)), (0.130, 0.340, 1.140), (0.120, 0.340, 1.096)], [0.0165, 0.016, 0.015, 0.014, 0.011], 8, 4), "copper", GILT, lift=0.10)
    bottle = (0.120, 0.340, 0)
    p.add(turned([(0.0, 0.952), (0.066, 0.952), (0.070, 0.962), (0.046, 1.020), (0.024, 1.052), (0.024, 1.084), (0.031, 1.090), (0.020, 1.092), (0, 1.088)], 18, bottle), "purple", "jewel", lift=0.10)
    p.add(turned([(0.0275, 1.046), (0.0320, 1.052), (0.0275, 1.060)], 14, bottle), "gold", GILT, lift=0.1)
    back = _smooth([(-0.570, 0.944), (-0.566, 1.030), (-0.400, 1.080), (-0.200, 1.050), (0.060, 1.060), (0.300, 1.040), (0.540, 1.030), (0.570, 0.944)], 4, False)
    _splash(p, back, "copper", GILT, lift=-0.20)
    for x, high, r, color, lean in ((-0.420, 0.330, 0.112, "red", 0.10), (-0.250, 0.210, 0.078, "purple", -0.12), (-0.530, 0.160, 0.056, "orange", -0.10), (-0.120, 0.120, 0.048, "red", 0.14)):
        foot = Vector((x, 0.352, 0.950))
        top = foot + Vector((sin(lean) * high, 0, cos(lean) * high))
        p.add(wire([foot, foot.lerp(top, 0.5) + Vector((lean * 0.10, 0, 0)), top], [r * 0.36, r * 0.24, r * 0.26], 11, 3), "cream", MATTE, lift=0.04)
        put = lambda q: placed(q, top, (0.10, lean * 1.4, 0))
        wide = min(r, 0.084)
        p.add(put(turned([(r * 0.30, -r * 0.10), (r * 0.92, -r * 0.20), (r, -r * 0.06), (r * 0.86, r * 0.34), (r * 0.50, r * 0.62), (0, r * 0.72)], 20, squash=(1, wide / r))), color, GLAZE, lift=0.04)
        for u, t, k in ((-0.46, 0.34, 0.17), (0.10, 0.20, 0.15), (0.52, 0.30, 0.13), (-0.06, 0.52, 0.12)):
            y = -(max(1.0 - u * u - (t / 0.74) ** 2, 0.05) ** 0.5) * wide
            p.add(put(orb((r * k, r * k * 0.5, r * k), (u * r, y, t * r), 9, 5)), "white", MATTE, lift=0.06)

    def web(at, s):
        p.add(wire([at(0, 0.020, 0.150), at(0.006, 0.0, 0.080), at(0, -0.020, 0.030)], [0.056, 0.044, 0.040], 10, 3), "green", GLAZE, lift=-0.08)
        for k in (-1, 0, 1):
            p.add(wire([at(0, -0.014, 0.030), at(k * 0.060, -0.086 - 0.014 * (k == 0), 0.020)], [0.030, 0.014], 8, 1), "green", GLAZE, lift=-0.02)
            p.add(orb((0.023, 0.023, 0.018), at(k * 0.066, -0.098 - 0.014 * (k == 0), 0.018), 9, 6), "yellow", GLAZE, lift=0.04)
        rim = [(-0.030, 0.0), (-0.070, -0.086), (0.0, -0.094), (0.070, -0.086), (0.030, 0.0)]
        p.add(placed(slab(rim, 0.016), at(0, 0.0, 0.010), (-HALF, 0, 0)), "green", GLAZE, lift=-0.12)
    _feet(p, web)
    return _done(p)


# --- 10: Ejderhanın İni ---
def stove_flames():
    """Uyuklayan kırmızı ejderha: ateş ağzında yanar; boynuzları köşelerde, dikenli kuyruğu boruda."""
    p = _body("stove_flames", "ruby", MATTE, lift=-0.08, trim="black", rim="gold", pipe="iron", hoop="gold")
    for s in (1, -1):   # boynuz: köşeden geriye ve yukarı
        horn = [(s * 0.520, -0.330, 0.940), (s * 0.560, -0.320, 1.010), (s * 0.596, -0.270, 1.090), (s * 0.586, -0.220, 1.180)]
        p.add(wire(horn, [0.058, 0.050, 0.034, 0.004], 12, 4), "gold", GILT, lift=0.0)
        way = curve(horn, 4)
        for k in (2, 4, 6):
            p.add(placed(ring(0.050 - 0.0034 * k, 0.0060, (0, 0, 0), 14, tube_sides=6), way[k], (way[k + 1] - way[k - 1]).to_track_quat("Z", "Y").to_euler()), "gold_dark", GILT, lift=0.0)
        # Göz: mahmur
        c = Vector((s * 0.292, FRONT, 0.664))
        p.add(orb((0.090, 0.040, 0.072), c, 20, 12), "yellow", "flame", tones=tone(0.50, 0.0))
        p.add(orb((0.014, 0.010, 0.056), c + Vector((-s * 0.012, -0.036, -0.012)), 9, 8), "black", GLAZE, tones=tone(0.08, 0.0))
        lid = melted([orb((0.112, 0.046, 0.040), c + Vector((0, -0.006, 0.052)), 16, 9), orb((0.060, 0.044, 0.040), c + Vector((s * 0.070, -0.002, 0.036)), 12, 8), orb((0.050, 0.044, 0.034), c + Vector((-s * 0.084, -0.004, 0.026)), 12, 8)], 0.0115, 380)
        p.add(lid, "ruby", MATTE, lift=-0.20)
        p.add(melted([orb((0.096, 0.030, 0.022), c + Vector((0, -0.004, -0.072)), 14, 8)], 0.010, 160), "ruby", MATTE, lift=-0.16)
    # Burun: iki delikli, kabarık
    snout = melted([orb((0.200, 0.060, 0.070), (0, FRONT - 0.014, 0.560), 18, 10)] + [orb((0.078, 0.066, 0.062), (s * 0.090, FRONT - 0.022, 0.594), 14, 9) for s in (1, -1)], 0.0135, 640)
    p.add(snout, "ruby", MATTE, lift=0.02)
    skin = Skin(snout)
    for s in (1, -1):
        p.add(skin.patch(s * 0.092, 0.600, 0.026, 0.018, 0.002, s * 0.4, 14), "black", MATTE, tones=tone(0.12, 0.0))
    for k, (z, w) in enumerate(((0.800, 0.080), (0.746, 0.070), (0.694, 0.060))):   # alın pulları
        p.add(_on_front(placed(plate([(-w, 0.030), (0, 0.046), (w, 0.030), (w * 0.62, -0.024), (0, -0.046), (-w * 0.62, -0.024)], 0.020, 0.006), (0, 0, 0)), 0, z, 0.004 * k), "gold", GILT, lift=-0.04)
    grin = _smooth([(-0.440, 0.520), (-0.420, 0.360), (-0.270, 0.240), (0.0, 0.206), (0.270, 0.240), (0.420, 0.360), (0.440, 0.520), (0.220, 0.490), (0.0, 0.500), (-0.220, 0.490)], 3)
    _fire(p, grin, ("ruby", MATTE), 0.0250, lift=-0.14)
    for x, high, up in ((-0.360, 0.066, 0), (-0.270, 0.092, 0), (-0.170, 0.070, 0), (0.170, 0.070, 0), (0.270, 0.092, 0), (0.360, 0.066, 0), (-0.330, 0.056, 1), (-0.220, 0.074, 1), (-0.100, 0.060, 1), (0.100, 0.060, 1), (0.220, 0.074, 1), (0.330, 0.056, 1)):
        low, top = _span(grin, x)
        p.add(placed(turned([(0.026, 0.0), (0.020, high * 0.5), (0.0, high)], 9, squash=(1, 0.7)), (x, FRONT - 0.018, low if up else top), (0, 0, 0) if up else (pi, 0, 0)), "white", GLAZE, lift=0.04)
    for s in (1, -1):   # böğrünün pulları
        for row in range(3):
            for k in range(4):
                u, z = (k - 1.5) * 0.160 + (0.080 if row % 2 else 0) - 0.02, 0.700 - 0.170 * row
                scale = [(-0.070, 0.060), (0.070, 0.060), (0.070, 0.0), (0.040, -0.056), (0, -0.080), (-0.040, -0.056), (-0.070, 0.0)]
                p.add(placed(plate(scale, 0.014, 0.005), (s * 0.588, u, z), (0, 0, s * HALF)), "red_dark" if (row + k) % 3 else "gold_dark", MATTE if (row + k) % 3 else GILT, lift=0.06)
    # Kanatlar arkada, kuyruk boruda
    wing = [(0.0, 1.040), (0.080, 1.110), (0.190, 1.290)] + _smooth([(0.190, 1.290), (0.380, 1.410), (0.580, 1.360)], 3, False)[1:-1] + _smooth([(0.580, 1.360), (0.560, 1.230), (0.630, 1.090)], 3, False)[:-1] + _smooth([(0.630, 1.090), (0.560, 1.060), (0.500, 0.944)], 3, False)
    _splash(p, _mirrored(wing), "gold_dark", MATTE, 0.030, lift=-0.04, centre=(0, 1.08))
    for s in (1, -1):
        for a, b in (((0.190, 1.290), (0.580, 1.356)), ((0.190, 1.290), (0.626, 1.094)), ((0.190, 1.290), (0.420, 0.960)), ((0.060, 1.030), (0.190, 1.290))):
            p.add(wire([(s * a[0], 0.390, a[1]), (s * (a[0] + b[0]) / 2, 0.382, (a[1] + b[1]) / 2 + 0.018), (s * b[0], 0.392, b[1])], [0.018, 0.014, 0.007], 7, 3), "ruby", MATTE, lift=0.0)
        p.add(placed(turned([(0.016, 0.0), (0.011, 0.030), (0, 0.064)], 7), (s * 0.186, 0.388, 1.290), (0, -s * 0.2, 0)), "gold", GILT, lift=0.1)
    path, radii = _tail(p, ROUND + 0.044, 0.050, "ruby", high=1.640, turns=1.35, tip=((0.172, 0.190, 1.760), (0.150, 0.180, 1.880)), lift=-0.02)
    for k in range(2, len(path) - 5, 2):   # kuyruğun dikenleri dışa bakar
        q = Vector(path[k])
        out = Vector((q.x - PIPE[0], q.y - PIPE[1], 0)).normalized()
        if q.y > 0.36:
            continue
        r = radii[k]
        p.add(placed(turned([(r * 0.46, -0.008), (r * 0.30, 0.020), (0, 0.050)], 7), q + out * r * 0.90, (out + Vector((0, 0, 0.5))).to_track_quat("Z", "Y").to_euler()), "gold", GILT, lift=0.04)
    end = Vector(path[-1])
    spade = [(0, -0.030), (0.064, -0.014), (0.040, 0.046), (0.0, 0.130), (-0.040, 0.046), (-0.064, -0.014)]
    p.add(placed(plate(spade, 0.030, 0.010), end, (0, -0.30, 0)), "gold", GILT, lift=0.0)
    _feet(p, lambda at, s: _toes(p, s, lambda x, y, z: at(x, y, z * 1.4), "ruby", ("gold", GILT), size=1.20, spread=0.044, lift=-0.06))
    for s in (1, -1):
        p.add(wire([(s * 0.500, -0.290, 0.140), (s * 0.500, -0.312, 0.050)], [0.066, 0.074], 11, 2), "ruby", MATTE, lift=-0.12)
    return _done(p)


STOVES = {"cat": stove_cat, "goose": stove_goose, "gears": stove_gears, "bat": stove_bat, "lyre": stove_lyre, "helm": stove_helm, "frost": stove_frost, "abacus": stove_abacus, "flasks": stove_flasks, "flames": stove_flames}
CATALOG = {"furniture": {f"stove_{name}": make for name, make in STOVES.items()}}
