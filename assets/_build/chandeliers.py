"""Şatoların kendi avizeleri (visuals/pieces/piece_looks.gd takar). Kancası ve zinciri ortaktır: `chandelier_chain`.

Başlangıç noktası tavandaki kancadır; gövde zincirin ucundan (z = -0,635) başlar, `furnishings.chandelier`ın kutusunu aşmaz:
yarıçapı 0,666 m, altı -1,055. Uzun zincirlide gövde 4 m aşağı kaydırılır. Alevler `flames` parçasındadır, gizlenirse söner.
Avize hep aşağıdan görülür, süslerin yüzü oraya bakar. Saat kulesinde ve korsan kalesinde avizeli oda yoktur.
"""
import random
from math import cos, pi, sin, tau

from clockworks import plate
from furnishings import _candle, _flame, hook_and_chain
from gilding import HALF, Piece, Vector, band, finish, leaf, melted, orb, placed, ring, slab, tube, turned, wire
from railings import tone
from room_doors import _heart, star
from torches import _prism

UP = Vector((0, 0, 1))
TOP = -0.620        # zincirin son halkasının içi
R, LOW = 0.666, -1.056


def _start(name, smooth=50):
    return Piece(f"chandelier_{name}", smooth=smooth), Piece("flames", smooth=70), random.Random(9)


def _done(p, f):
    far = max((v.x ** 2 + v.y ** 2) ** 0.5 for v in p.verts)
    low, high = min(v.z for v in p.verts), max(v.z for v in p.verts)
    assert far <= R + 0.004 and low >= LOW and high <= TOP + 0.03, (p.name, far, low, high)
    return finish([p, f], floor=False, reach=0.10)


def _way(a, r=1.0, z=0.0):
    return Vector((cos(a) * r, sin(a) * r, z))


def _round(count, turn=0.0):
    return [turn + tau * k / count for k in range(count)]


def _facing(shape, a, r, z):
    """Önden çizilmiş (önü -Y) şekli, halkanın `a` yönünde dışarı baktırır."""
    return placed(shape, _way(a, r, z), (0, 0, a + HALF))


def _links(p, start, end, color="iron", size=0.0190, thick=0.0055, lift=0.0, count=9):
    """İki nokta arasında gergin zincir."""
    start, end = Vector(start), Vector(end)
    turn = (end - start).normalized().to_track_quat("Z", "Y")
    for j in range(count):
        loop = placed(ring(size, thick, (0, 0, 0), 6, (HALF, 0, 0), 3, (0.62, 1.60)), rot=(0, 0, HALF * (j % 2)))
        p.add(([turn @ v + start + (end - start) * (j + 0.5) / count for v in loop[0]], loop[1]), color, "gilt", lift=lift)


def _hang(p, top, low, color="iron"):
    p.add(tube([top, low], 0.0028, 4), color, "gilt", lift=0.06)


# --- 1: kedi. Kırmızı tasma, ortasında çıngırak; mumları patiler tutar, aralarında yumak ile kılçık sallanır ---
def chandelier_cat():
    p, f, dice = _start("cat", 56)
    z = -0.900
    p.add(turned([(0.0, -0.632), (0.022, -0.636), (0.016, -0.652), (0.058, -0.676), (0.066, -0.700), (0.040, -0.716), (0.014, -0.722), (0.012, -0.880), (0.0, -0.882)][::-1], 16), "gold_dark", "gilt", lift=0.06)
    # Çıngırak
    c = Vector((0, 0, -0.962))
    p.add(orb((0.088, 0.088, 0.086), c, 22, 14), "gold", "gilt", lift=0.02)
    p.add(ring(0.0885, 0.0100, tuple(c + UP * 0.012), 26, tube_sides=6), "gold_dark", "gilt", lift=0.10)
    for a in (0.0, HALF):
        p.add(tube([c + Vector((cos(a) * 0.0885 * sin(t), sin(a) * 0.0885 * sin(t), -0.0870 * cos(t))) for t in (-0.62, -0.31, 0.0, 0.31, 0.62)], [0.010, 0.0075, 0.0070, 0.0075, 0.010], 6), "black", "matte", lift=-0.06)
    # Tasma: kabaralı deri kuşak ve tokası
    p.add(band([(0.462, z - 0.0365), (0.476, z - 0.0365), (0.480, z - 0.030), (0.480, z + 0.030), (0.476, z + 0.0365), (0.462, z + 0.0365)], 48), "red", "matte", lift=0.06)
    for edge in (-0.0405, 0.0405):
        p.add(ring(0.470, 0.0100, (0, 0, z + edge), 44, tube_sides=6), "gold_dark", "gilt", lift=0.06)
    for a in _round(24, tau / 48):
        p.add(orb((0.0125, 0.0125, 0.0125), _way(a, 0.480, z), 7, 5), "gold", "gilt", lift=0.10)
    for a in _round(4, pi / 4):
        _links(p, _way(a, 0.050, -0.704), _way(a, 0.462, z + 0.036), "gold_dark", lift=0.06)
    furs = (("orange", -0.06, "cream"), ("steel", -0.06, "white"), ("black", 0.16, "white"), ("cream", 0.0, "wood_dark"))
    for k, a in enumerate(_round(8)):
        fur, lift, sock = furs[k % 4]
        out = _way(a)
        arm = [out * 0.474 + UP * (z - 0.006), out * 0.526 + UP * (z - 0.046), out * 0.584 + UP * (z - 0.040), out * 0.598 + UP * (z - 0.006)]
        side = Vector((-out.y, out.x, 0))
        cup = out * 0.598
        blobs = [wire(arm, [0.025, 0.024, 0.025, 0.032], 9, 3), orb((0.043, 0.043, 0.024), cup + UP * (z + 0.008), 10, 7)]
        for t in (-0.86, 0.0, 0.86, pi):
            way = out * cos(t) + side * sin(t)
            blobs.append(orb((0.0225, 0.0225, 0.0290), cup + way * 0.046 + UP * (z + 0.034), 8, 6))
            p.add(orb((0.0232, 0.0232, 0.0225), cup + way * 0.0475 + UP * (z + 0.045), 9, 6), sock, "matte", lift=0.04)
            p.add(wire([cup + way * 0.050 + UP * (z + 0.056), cup + way * 0.049 + UP * (z + 0.068), cup + way * 0.041 + UP * (z + 0.077)], [0.0052, 0.0040, 0.0008], 5, 2), "white", "glaze", lift=0.10)
        p.add(melted(blobs, 0.0100, 340), fur, "matte", lift=lift)
        _candle(p, f, (cup.x, cup.y, z + 0.026), z + 0.136, dice)
    for k, a in enumerate(_round(8, pi / 8)):
        at = _way(a, 0.470)
        if k % 2:   # yumak
            color = ("blue", "teal", "yellow", "pink")[k // 2]
            c = at + UP * -1.000
            _hang(p, at + UP * (z - 0.040), c, color)
            p.add(orb(0.0480, c, 14, 9), color, "matte", lift=-0.06)
            for turn in ((0.4, 0.2, 0), (1.3, 0.5, 0.6), (0.9, -0.9, 1.1), (1.5, 1.2, 0.3)):
                p.add(ring(0.0475, 0.0052, tuple(c), 14, turn, 4), color, "matte", lift=0.14)
        else:   # kılçık
            _hang(p, at + UP * (z - 0.040), at + UP * -0.978)
            lay = lambda shape, a=a: _facing(shape, a, 0.470, -1.004)
            p.add(lay(tube([(-0.056, 0, 0), (0.050, 0, 0)], [0.0045, 0.0060], 6)), "white", "matte", lift=0.10)
            head = [(0.044, -0.020), (0.072, -0.016), (0.092, 0.0), (0.072, 0.016), (0.044, 0.020)]
            p.add(lay(slab(head, 0.014)), "white", "matte", lift=0.10)
            p.add(lay(placed(orb(0.0050, (0, 0, 0), 6, 4), (0.068, -0.0070, 0.004))), "black", "matte", lift=0.0)
            p.add(lay(placed(orb(0.0050, (0, 0, 0), 6, 4), (0.068, 0.0070, 0.004))), "black", "matte", lift=0.0)
            p.add(lay(slab([(-0.050, 0.0), (-0.086, 0.028), (-0.076, 0.0), (-0.086, -0.028)], 0.010)), "white", "matte", lift=0.10)
            for j in range(4):
                x, high = 0.028 - 0.020 * j, 0.027 - 0.0035 * j
                p.add(lay(tube([(x - 0.008, 0, -high), (x, 0, 0), (x - 0.008, 0, high)], [0.0026, 0.0042, 0.0026], 5)), "white", "matte", lift=0.10)
    return _done(p, f)


# --- 2: kaz. Araba tekerleği; mumlar yumurta kabuğunda durur, altında nal ve başak sallanır ---
def chandelier_goose():
    p, f, dice = _start("goose", 44)
    z = -0.900
    p.add(turned([(0.0, -0.632), (0.022, -0.636), (0.014, -0.654), (0.034, -0.670), (0.034, -0.694), (0.012, -0.706), (0.012, -0.836), (0.0, -0.838)][::-1], 14), "iron", "gilt", lift=0.06)
    p.add(turned([(0.0, z - 0.072), (0.040, z - 0.072), (0.056, z - 0.056), (0.088, z - 0.040), (0.096, z), (0.088, z + 0.040), (0.052, z + 0.060), (0.0, z + 0.066)], 18), "wood", "matte", lift=0.0)
    for up in (-0.040, 0.036):
        p.add(ring(0.090, 0.0085, (0, 0, z + up), 20, tube_sides=6), "iron", "gilt", lift=0.10)
    inner, outer = 0.480, 0.556
    for k, a in enumerate(_round(8, pi / 8)):   # ispitler birer parça: aralarındaki ek görünür
        arc = [a - pi / 8 + 0.010 + (pi / 4 - 0.020) * j / 6 for j in range(7)]
        verts, faces = [], []
        for b in arc:
            verts += [_way(b, r, z + h) for r, h in ((inner, -0.030), (outer, -0.030), (outer, 0.030), (inner, 0.030))]
        for j in range(6):
            faces += [[j * 4 + i, j * 4 + (i + 1) % 4, j * 4 + 4 + (i + 1) % 4, j * 4 + 4 + i] for i in range(4)]
        faces += [[3, 2, 1, 0], [24, 25, 26, 27]]
        p.add((verts, faces), "wood", "matte", lift=(-0.04, 0.06, 0.0, -0.08)[k % 4])
    p.add(band([(outer - 0.004, z - 0.034), (outer + 0.012, z - 0.032), (outer + 0.012, z + 0.032), (outer - 0.004, z + 0.034)], 48), "iron", "gilt", lift=0.06)
    for a in _round(8):   # parmaklar
        spoke = turned([(0.022, 0.0), (0.016, 0.040), (0.022, 0.110), (0.026, 0.200), (0.020, 0.330), (0.022, 0.412)], 9)
        p.add(placed(spoke, _way(a, 0.076, z), _way(a).to_track_quat("Z", "Y").to_euler()), "wood_light", "matte", lift=-0.02)
    for a in _round(4, pi / 4):
        _links(p, _way(a, 0.026, -0.684), _way(a, 0.512, z + 0.030), count=10)
    for k, a in enumerate(_round(8)):   # kırık yumurta kabuğu, içinde mum
        at = _way(a, 0.592)
        p.add(tube([_way(a, 0.560, z - 0.006), at + UP * (z - 0.010)], 0.0110, 7), "iron", "gilt", lift=0.06)
        jag = lambda b, r, h, row: (r, h + (0.011 * (1 if int(b * 9 / pi) % 2 else -1) if row in (4, 5) else 0.0))
        shell = [(0.0, -0.034), (0.030, -0.026), (0.047, -0.002), (0.050, 0.022), (0.046, 0.046), (0.042, 0.046), (0.044, 0.020), (0.0, 0.006)]
        p.add(turned(shell, 18, at + UP * z, wave=jag), "white" if k % 2 else "cream", "glaze", lift=0.06)
        for _ in range(3):
            b = dice.uniform(0, tau)
            p.add(orb((0.0050, 0.0050, 0.0050), at + _way(b, 0.0445, z - 0.010 + dice.uniform(0, 0.020)), 6, 4), "wood_light", "matte", lift=-0.10)
        _candle(p, f, (at.x, at.y, z + 0.004), z + 0.112, dice)
    for k, a in enumerate(_round(8, pi / 8)):
        at = _way(a, 0.518)
        if k % 2:   # nal
            _hang(p, at + UP * (z - 0.030), at + UP * -0.960)
            shoe = [(0.040 * sin(t) * 1.05, -1.000 - 0.046 * cos(t) * -1 + 0.0) for t in (pi * 0.14 + (tau - pi * 0.28) * j / 12 for j in range(13))]
            path = [Vector((x, 0, h + 1.000)) for x, h in shoe]
            path = [Vector((v.x, 0, -v.z)) for v in path]
            p.add(_facing(tube(path, [0.0100] + [0.0125] * 11 + [0.0100], 7, 0.7), a, 0.518, -1.003), "iron", "gilt", lift=0.16)
            for j in (2, 4, 8, 10):
                for side in (-1, 1):
                    p.add(_facing(orb(0.0034, path[j] + Vector((0, side * 0.0090, 0)), 5, 3), a, 0.518, -1.003), "black", "matte", lift=0.0)
        else:   # kurdeleli başak demeti
            for j in range(5):
                lean = (j - 2) * 0.16
                stem = [Vector((0, 0, -0.030)), Vector((0.022 * (j - 2), 0.010 * (j % 2), -0.090))]
                p.add(_facing(tube([stem[0] + Vector((0, 0, 0.0)), stem[1]], 0.0032, 4), a, 0.518, z), "yellow", "matte", lift=-0.10)
                for i in range(4):
                    for s in (1, -1):
                        q = stem[1] + Vector((lean * 0.060 * i * 0.25 + s * 0.0055, 0, 0.014 - 0.014 * i))
                        p.add(_facing(orb((0.0060, 0.0052, 0.0105), q, 5, 4), a, 0.518, z), "yellow", "matte", lift=0.06 - 0.06 * (i % 2))
            p.add(_facing(ring(0.0120, 0.0062, (0, 0, -0.052), 10, tube_sides=5), a, 0.518, z), "red", "matte", lift=0.06)
            for s in (1, -1):
                p.add(_facing(placed(leaf(0.034, 0.022, 0.006, ribs=2), (0, -0.014, -0.052), (0, s * 1.35, 0)), a, 0.518, z), "red", "matte", lift=0.10)
    return _done(p, f)


# --- 4: yarasa. Gümüş halka, mumların arasında baş aşağı uyuyan yarasalar ---
def _sleeper(p, a, r, z):
    """Kanatlarına sarınmış, baş aşağı uyuyan yarasa; tırnakları z'dedir."""
    lay = lambda shape: _facing(placed(shape, scale=1.22), a, r, z)
    p.add(lay(orb((0.030, 0.026, 0.044), (0, 0, -0.060), 10, 8)), "purple", "matte", tones=tone(0.24, 0.10))
    p.add(lay(orb((0.027, 0.025, 0.024), (0, -0.004, -0.112), 10, 7)), "purple", "matte", tones=tone(0.34, 0.06))
    for s in (1, -1):
        p.add(lay(placed(leaf(0.034, 0.022, 0.008, ribs=2), (s * 0.015, -0.002, -0.122), (0, pi - s * 0.34, 0))), "purple", "matte", lift=-0.10)
        p.add(lay(wire([(s * 0.008, 0, 0.004), (s * 0.010, -0.002, -0.020)], [0.0050, 0.0040], 5, 1)), "black", "matte", lift=0.14)
        wing = [Vector((s * x, y, h)) for x, y, h in ((0.008, -0.029, -0.026), (0.034, -0.016, -0.018), (0.038, 0.012, -0.034), (0.030, 0.004, -0.108), (0.010, -0.030, -0.094))]
        verts = wing + [v * 1.0 + Vector((s * 0.0045, -0.0045, 0)) for v in wing]
        faces = [[0, 1, 2, 3, 4], [9, 8, 7, 6, 5]] + [[i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5] for i in range(5)]
        p.add(lay((verts, faces)), "purple", "matte", tones=lambda v, t, way: 0.14 + 0.16 * t)
        p.add(lay(tube([wing[1] + Vector((s * 0.003, -0.003, 0.002)), wing[4] + Vector((s * 0.002, -0.004, -0.004))], [0.0050, 0.0030], 5)), "black", "matte", lift=0.10)
        p.add(lay(tube([(s * 0.005, -0.0270, -0.1100), (s * 0.010, -0.0285, -0.1125), (s * 0.016, -0.0250, -0.1100)], 0.0017, 4)), "black", "matte", lift=-0.10)   # kapalı göz


def chandelier_bat():
    p, f, dice = _start("bat", 52)
    z = -0.836
    p.add(turned([(0.0, -0.632), (0.024, -0.636), (0.016, -0.654), (0.044, -0.672), (0.062, -0.700), (0.044, -0.730), (0.018, -0.746), (0.028, -0.764), (0.016, -0.784), (0.016, -0.872), (0.046, -0.892), (0.056, -0.918), (0.030, -0.946), (0.0, -0.952)][::-1], 18), "silver", "gilt", lift=-0.14)
    # Ortada ametist küme
    for k, a in enumerate(_round(6)):
        _prism(p, _way(a, 0.022, -0.940), (cos(a) * 0.42, sin(a) * 0.42, -1.0), 0.0150, 0.078, "amethyst", k * 0.5, 6, 0.10)
    _prism(p, (0, 0, -0.940), (0, 0, -1), 0.0200, 0.112, "amethyst", 0.2, 6, 0.16)
    # Halka: iki bilezik arasında dönen kıvrımlar
    for up, r in ((0.030, 0.0115), (-0.030, 0.0115)):
        p.add(ring(0.470, r, (0, 0, z + up), 48, tube_sides=7), "silver", "gilt", lift=-0.10)
    for k, a in enumerate(_round(16, pi / 16)):
        s = 1 if k % 2 else -1
        curl = [(-0.070 * s, 0.000, -0.018), (-0.034 * s, 0.0, 0.016), (0.012 * s, 0.0, 0.014), (0.026 * s, 0.0, -0.008), (0.010 * s, 0.0, -0.014), (0.002 * s, 0.0, -0.002)]
        p.add(_facing(wire(curl, [0.0045, 0.0065, 0.0065, 0.0060, 0.0050, 0.0035], 5, 3), a, 0.470, z), "silver", "gilt", lift=-0.16)
    for a in _round(4, pi / 4):
        _links(p, _way(a, 0.050, -0.704), _way(a, 0.470, z + 0.034), "silver", lift=-0.14)
        p.add(tube([_way(a, 0.030, -0.906), _way(a, 0.462, z - 0.024)], 0.0100, 6), "silver", "gilt", lift=-0.20)
    for a in _round(8):   # kollar
        put = lambda shape: placed(shape, rot=(0, 0, a))
        p.add(put(wire([(0.470, 0, z - 0.026), (0.520, 0, z - 0.070), (0.586, 0, z - 0.066), (0.616, 0, z - 0.026), (0.612, 0, z + 0.006)], [0.0125, 0.0130, 0.0125, 0.0115, 0.0105], 7, 3)), "silver", "gilt", lift=-0.12)
        p.add(put(wire([(0.540, 0, z - 0.072), (0.556, 0, z - 0.036), (0.540, 0, z - 0.020), (0.526, 0, z - 0.032)], [0.0090, 0.0080, 0.0060, 0.0040], 6, 3)), "silver", "gilt", lift=-0.10)
        x, y = cos(a) * 0.612, sin(a) * 0.612
        p.add(turned([(0.010, z - 0.004), (0.022, z + 0.006), (0.046, z + 0.014), (0.0480, z + 0.026), (0.0430, z + 0.027), (0.0270, z + 0.020), (0.0, z + 0.020)], 14, (x, y, 0)), "silver", "gilt", lift=-0.06)
        _candle(p, f, (x, y, z + 0.018), z + 0.112, dice)
    for a in _round(8, pi / 8):
        _sleeper(p, a, 0.470, z - 0.030)
    return _done(p, f)


# --- 5: opera. İki katlı yaldızlı billur avize ---
def chandelier_lyre():
    p, f, dice = _start("lyre", 52)
    z = -0.930
    p.add(turned([(0.0, -0.632), (0.024, -0.636), (0.016, -0.652), (0.050, -0.668), (0.074, -0.690), (0.050, -0.716), (0.020, -0.730), (0.036, -0.752), (0.046, -0.790), (0.028, -0.830), (0.016, -0.850), (0.030, -0.874), (0.060, -0.902), (0.074, -0.934), (0.050, -0.966), (0.020, -0.982), (0.026, -0.994), (0.0, -1.004)][::-1], 20), "gold", "gilt", lift=0.02)
    for a in _round(8, pi / 8):   # tepesindeki taç
        p.add(placed(leaf(0.070, 0.050, 0.010, bend=0.026, ribs=3), _way(a, 0.060, -0.700), (-0.35, 0, a + HALF)), "gold", "gilt", lift=0.06)
    p.add(orb((0.036, 0.036, 0.034), (0, 0, -1.020), 9, 6), "diamond", "jewel", lift=-0.10)
    for r, up, thick in ((0.440, z, 0.0165), (0.440, z + 0.030, 0.0100), (0.250, -0.986, 0.0125)):
        p.add(ring(r, thick, (0, 0, up), 44 if r > 0.3 else 30, tube_sides=7), "gold", "gilt", lift=0.06)
    for a in _round(4, pi / 4):
        p.add(wire([_way(a, 0.060, -0.930), _way(a, 0.150, -0.972), _way(a, 0.250, -0.986), _way(a, 0.350, -0.968), _way(a, 0.440, z)], [0.0130, 0.0110, 0.0105, 0.0110, 0.0125], 7, 3), "gold", "gilt", lift=-0.02)
    def string(a, top, low, sag, count, size):
        """İki nokta arasında sarkan billur dizisi."""
        for j in range(count):
            t = (j + 0.5) / count
            q = Vector(top).lerp(Vector(low), t) - UP * sag * sin(pi * t)
            p.add(orb(size * (0.82 + 0.36 * sin(pi * t)), q, 6, 4), "diamond", "jewel", lift=0.04 + 0.05 * (j % 2))
    for a in _round(16):   # taçtan halkaya billur etek
        string(a, _way(a, 0.072, -0.694), _way(a, 0.436, z + 0.036), 0.070, 11, 0.0125)
    def drop(at, long, wide):
        p.add(orb(wide * 0.50, Vector(at) + UP * -0.006, 6, 4), "gold", "gilt", lift=0.10)
        p.add(turned([(0, -long), (wide * 0.80, -long * 0.72), (wide, -long * 0.56), (wide * 0.44, -long * 0.26), (0, -long * 0.14)], 6, at), "diamond", "jewel", lift=-0.02)
    for a in _round(16, pi / 16):
        drop(_way(a, 0.440, z - 0.014), 0.066, 0.0150)
    for a in _round(8, pi / 8):
        drop(_way(a, 0.250, -0.996), 0.054, 0.0130)
    for k, a in enumerate(_round(8)):   # kuğu boyunlu kollar
        put = lambda shape: placed(shape, rot=(0, 0, a))
        p.add(put(wire([(0.440, 0, z), (0.490, 0, z - 0.052), (0.560, 0, z - 0.054), (0.604, 0, z - 0.010), (0.608, 0, z + 0.034)], [0.0130, 0.0135, 0.0125, 0.0115, 0.0110], 8, 4)), "gold", "gilt", lift=0.0)
        p.add(put(wire([(0.470, 0, z - 0.040), (0.492, 0, z + 0.008), (0.520, 0, z + 0.016), (0.530, 0, z - 0.008), (0.512, 0, z - 0.014)], [0.0100, 0.0085, 0.0070, 0.0055, 0.0040], 6, 3)), "gold", "gilt", lift=0.06)
        x, y = cos(a) * 0.608, sin(a) * 0.608
        p.add(turned([(0.010, z + 0.026), (0.020, z + 0.034), (0.048, z + 0.044, 0.10), (0.0530, z + 0.060, 0.14), (0.0460, z + 0.056, 0.10), (0.0270, z + 0.048), (0.0, z + 0.048)], 24, (x, y, 0), lobes=8), "gold", "gilt", lift=0.06)
        _candle(p, f, (x, y, z + 0.046), z + 0.140, dice, wax="white")
        drop((x, y, z + 0.018 - 0.044), 0.058, 0.0135)
        b = a + pi / 8
        string(a, _way(a, 0.596, z + 0.020), _way(a + tau / 8, 0.596, z + 0.020), 0.066, 9, 0.0100)
    return _done(p, f)


# --- 7: buz. Aşağıdan bakana dev bir kar tanesi ---
def chandelier_frost():
    p, f, dice = _start("frost", 30)
    z = -0.905
    p.add(turned([(0.0, -0.632), (0.024, -0.636), (0.016, -0.654), (0.040, -0.672), (0.050, -0.696), (0.030, -0.716), (0.014, -0.730), (0.016, -0.866), (0.0, -0.868)][::-1], 16), "silver", "gilt", lift=-0.04)
    ice = lambda v, t, way: 0.26 + 0.34 * t + 0.10 * way.x
    bar = lambda a, b, wide, tall: placed(turned([(wide * 0.9, 0.0), (wide, (b - a).length * 0.35), (wide * 0.66, (b - a).length * 0.94), (0.0, (b - a).length)], 6, squash=(1.0, tall)), a, (b - a).to_track_quat("Z", "Y").to_euler())
    p.add(placed(turned([(0.0, -0.050), (0.070, -0.038), (0.104, 0.0), (0.082, 0.032), (0.0, 0.040)], 6), (0, 0, z), (0, 0, pi / 6)), "diamond", "jewel", tones=ice)
    for k, a in enumerate(_round(6, pi / 6)):
        out, side = _way(a), _way(a + HALF)
        p.add(bar(out * 0.070 + UP * z, out * 0.640 + UP * z, 0.034, 1.0), "diamond", "jewel", tones=ice)
        for far, long in ((0.210, 0.130), (0.350, 0.168), (0.480, 0.110)):   # dalcıklar
            for s in (1, -1):
                start = out * far + UP * (z + 0.002 * s)
                p.add(bar(start, start + (out * 0.60 + side * s * 0.80).normalized() * long, 0.0200, 1.0), "blue" if far == 0.350 else "diamond", "jewel", tones=ice)
        for j in range(5):   # altındaki saçaklar
            far = 0.150 + 0.086 * j
            long = (0.060, 0.100, 0.118, 0.084, 0.050)[j]
            p.add(turned([(0.0, -long), (0.0050, -long * 0.60), (0.0120, -long * 0.16), (0.0160, 0.0), (0.0, 0.010)], 6, tuple(out * far + UP * (z - 0.020))), "diamond", "jewel", tones=lambda v, t, way, long=long: 0.20 + 0.50 * (v.z - z + 0.020 + long) / long)
        # Ucunda buzdan kadeh, içinde mum
        at = out * 0.590
        p.add(turned([(0.0, z - 0.030), (0.020, z - 0.020), (0.046, z + 0.016), (0.052, z + 0.054), (0.044, z + 0.052), (0.030, z + 0.030), (0.0, z + 0.028)], 7, (at.x, at.y, 0)), "blue", "jewel", tones=ice)
        _candle(p, f, (at.x, at.y, z + 0.026), z + 0.124, dice, wax="white")
        _links(p, out * 0.036 + UP * -0.700, out * 0.350 + UP * (z + 0.030), "silver", lift=-0.06, count=8)
        b = a + pi / 6   # kollar arasında ince çember
        p.add(tube([_way(a, 0.300, z), _way(b, 0.318, z), _way(a + pi / 3, 0.300, z)], 0.0110, 6), "diamond", "jewel", tones=ice)
        q = _way(b, 0.318, z)
        p.add(turned([(0.0, -0.088), (0.0055, -0.050), (0.0130, -0.014), (0.0160, 0.0), (0.0, 0.010)], 6, q), "diamond", "jewel", tones=lambda v, t, way: 0.20 + 0.50 * (v.z - z + 0.088) / 0.088)
    _prism(p, (0, 0, z - 0.030), (0, 0, -1), 0.034, 0.118, "blue", 0.2, 6, 0.10)
    for a in _round(6):
        _prism(p, _way(a, 0.046, z - 0.024), (cos(a) * 0.30, sin(a) * 0.30, -1), 0.0165, 0.074, "diamond", a, 6, 0.10)
    return _done(p, f)


# --- 8: oyuncak. Bebek dönencesi: renkli çember, boncuklu ipler, sallanan yıldız, ay, top ve kalp ---
MOON = [(cos(t) * 0.052 - 0.008, sin(t) * 0.052) for t in (0.764 + (tau - 1.528) * k / 16 for k in range(17))] + [(0.019 + cos(t) * 0.0374, sin(t) * 0.0374) for t in (tau - 1.44 - (tau - 2.88) * k / 10 for k in range(11))]


def chandelier_abacus():
    p, f, dice = _start("abacus", 50)
    z = -0.880
    p.add(turned([(0.0, -0.632), (0.024, -0.634), (0.030, -0.650), (0.0, -0.652)][::-1], 14), "yellow", "glaze", lift=0.14)
    for k, (a, b) in enumerate((((0.030, -0.650), (0.072, -0.672)), ((0.072, -0.672), (0.098, -0.704)), ((0.098, -0.704), (0.100, -0.730)))):
        p.add(turned([b, a], 24), ("red", "white", "blue")[k], "glaze", lift=0.06)
    p.add(turned([(0.0, -0.734), (0.094, -0.736), (0.106, -0.730), (0.100, -0.722)], 24), "yellow", "glaze", lift=0.10)
    colors = ("red", "yellow", "blue", "green", "orange", "purple", "teal", "pink")
    for k, a in enumerate(_round(8, pi / 8)):   # çember sekiz renk
        arc = [a - pi / 8 + (pi / 4) * j / 6 for j in range(7)]
        p.add(tube([_way(b, 0.470, z) for b in arc], 0.0270, 9), colors[k], "glaze", lift=0.10)
    for k, a in enumerate(_round(8)):   # ekleri beyaz bilezik
        p.add(placed(ring(0.0275, 0.0075, (0, 0, 0), 12, tube_sides=5), _way(a, 0.470, z), _way(a + HALF).to_track_quat("Z", "Y").to_euler()), "white", "glaze", lift=0.10)
    for k, a in enumerate(_round(4, pi / 8)):   # boncuklu ipler
        start, end = _way(a, 0.090, -0.732), _way(a, 0.470, z + 0.020)
        p.add(tube([start, end], 0.0035, 5), "white", "matte", lift=0.0)
        for j in range(7):
            p.add(orb(0.0200 if j % 2 else 0.0150, start.lerp(end, (j + 0.7) / 7.6), 9, 6), colors[(j + k * 2) % 8], "glaze", lift=0.10)
    for k, a in enumerate(_round(8)):   # iç içe geçen kaplar şamdan olmuş
        at = _way(a, 0.566)
        p.add(tube([_way(a, 0.480, z), at + UP * (z + 0.002)], 0.0130, 8), "white", "glaze", lift=0.06)
        p.add(turned([(0.0, z - 0.030), (0.032, z - 0.030), (0.035, z - 0.024), (0.048, z + 0.030), (0.052, z + 0.032), (0.052, z + 0.042), (0.044, z + 0.042), (0.040, z + 0.010), (0.0, z + 0.008)], 18, (at.x, at.y, 0)), colors[(k * 3 + 1) % 8], "glaze", lift=0.10)
        r, low, top = 0.0200, z + 0.008, z + 0.128
        _candle(p, f, (at.x, at.y, low), top, dice, r=r, wax="white")
        turns = [Vector((at.x, at.y, 0)) + _way(tau * 2.4 * t, r * 1.02, low + 0.034 + (top - low - 0.044) * t) for t in (j / 20 for j in range(21))]
        p.add(tube(turns, 0.0042, 4), colors[(k * 3 + 1) % 8], "matte", lift=0.06)
    for k, a in enumerate(_round(8, pi / 8)):
        kind = k % 4
        c = -0.992
        _hang(p, _way(a, 0.470, z - 0.024), _way(a, 0.470, c + 0.030), "white")
        lay = lambda shape: _facing(shape, a, 0.470, c)
        both = lambda outline, deep, edge, color: [p.add(lay(placed(plate(outline, deep, edge), rot=(0, 0, turn))), color, "glaze", lift=0.10) for turn in (0.0, pi)]
        if kind == 0:
            both(star(5, 0.060, 0.029), 0.016, 0.006, "orange")
        elif kind == 1:
            p.add(lay(orb(0.050, (0, 0, 0), 14, 9)), "red" if k < 4 else "blue", "glaze", lift=0.10)
            p.add(lay(ring(0.0495, 0.0075, (0, 0, 0), 20, (0.35, 0.2, 0), 5)), "white", "glaze", lift=0.10)
            p.add(lay(ring(0.0495, 0.0075, (0, 0, 0), 20, (1.35, 0.9, 0), 5)), "white", "glaze", lift=0.10)
        elif kind == 2:
            p.add(lay(slab(MOON, 0.026)), "yellow", "glaze", tones=tone(0.74, 0.10))
        else:
            both(_heart(0.050), 0.016, 0.006, "pink")
    return _done(p, f)


# --- 9: simyacı. Bakır boru çemberi; iksir şişeleri gaz lambası gibi ağızlarından yanar ---
def chandelier_flasks():
    p, f, dice = _start("flasks", 54)
    z = -0.880
    p.add(turned([(0.0, -0.632), (0.024, -0.636), (0.016, -0.652), (0.044, -0.668), (0.050, -0.692), (0.026, -0.708), (0.018, -0.716), (0.018, -0.860), (0.0, -0.862)][::-1], 16), "gold_dark", "gilt", lift=0.06)
    coil = [_way(tau * 5 * t, 0.046 + 0.012 * sin(pi * t), -0.722 - 0.130 * t) for t in (j / 60 for j in range(61))]
    p.add(tube(coil, 0.0080, 6), "copper", "gilt", lift=0.16)
    # Ortadaki imbik: yarısı dolu büyük küre
    c, r = -0.948, 0.100
    ball = lambda k: (cos(k) * r, c + sin(k) * r)
    low = [(0.0, c - r)] + [ball(-HALF + 0.26 * j) for j in range(1, 7)]
    p.add(turned(low + [(0.0, low[-1][1] + 0.001)], 22), "purple", "jewel", tones=lambda v, t, way: 0.36 + 0.30 * t)
    p.add(turned([(low[-1][0], low[-1][1] + 0.002)] + [ball(-HALF + 0.26 * j) for j in range(7, 11)] + [(0.026, c + r * 0.98), (0.022, -0.836), (0.0, -0.834)], 22), "diamond", "jewel", lift=-0.10)
    p.add(ring(r + 0.003, 0.0075, (0, 0, c + 0.030), 24, tube_sides=6), "gold_dark", "gilt", lift=0.06)
    for k in range(9):
        b, up = dice.uniform(0, tau), dice.uniform(-1.3, -0.2)
        size = dice.uniform(0.005, 0.011)
        p.add(orb(size, Vector((cos(b) * cos(up), sin(b) * cos(up), sin(up))) * (r - size * 0.3) + UP * c, 7, 5), "pink", "jewel", lift=0.20)
    p.add(ring(0.440, 0.0210, (0, 0, z), 46, tube_sides=9), "copper", "gilt", lift=0.10)
    for a in _round(8, pi / 8):   # boru bilezikleri
        p.add(placed(turned([(0.019, -0.018), (0.029, -0.015), (0.029, 0.015), (0.019, 0.018)], 10), _way(a, 0.440, z), _way(a + HALF).to_track_quat("Z", "Y").to_euler()), "gold_dark", "gilt", lift=0.06)
    for a in _round(4, pi / 4):
        _links(p, _way(a, 0.040, -0.692), _way(a, 0.440, z + 0.018), "gold_dark", lift=0.06)
        p.add(wire([_way(a, 0.100, c + 0.030), _way(a, 0.240, c + 0.010), _way(a, 0.425, z - 0.004)], [0.0095, 0.0095, 0.0100], 7, 4), "copper", "gilt", lift=0.10)
    brews = ("green", "ruby", "sapphire", "orange")
    for k, a in enumerate(_round(8)):
        at = _way(a, 0.588)
        mid, rr = -0.956, 0.062
        ball = lambda b: (cos(b) * rr, mid + sin(b) * rr)
        part = [(0.0, mid - rr)] + [ball(-HALF + 0.30 * j) for j in range(1, 7 - k % 2)]
        p.add(turned(part + [(0.0, part[-1][1] + 0.001)], 16, (at.x, at.y, 0)), brews[k % 4], "jewel", tones=lambda v, t, way: 0.42 + 0.26 * t)
        p.add(turned([(part[-1][0], part[-1][1] + 0.002)] + [ball(-HALF + 0.30 * j) for j in range(7 - k % 2, 10)] + [(0.021, mid + rr * 1.02), (0.019, mid + 0.110), (0.028, mid + 0.120), (0.029, mid + 0.128), (0.0, mid + 0.130)], 16, (at.x, at.y, 0)), "diamond", "jewel", lift=-0.08)
        p.add(ring(0.0240, 0.0070, (at.x, at.y, mid + 0.082), 14, tube_sides=6), "gold_dark", "gilt", lift=0.06)
        p.add(tube([_way(a, 0.440, z), _way(a, 0.566, mid + 0.082)], 0.0110, 7), "copper", "gilt", lift=0.06)
        for j in range(4):
            b, up = a + dice.uniform(-1.4, 1.4), dice.uniform(-1.1, -0.1)
            p.add(orb(0.0062, at + Vector((cos(b) * cos(up), sin(b) * cos(up), sin(up))) * (rr - 0.002) + UP * mid, 6, 4), brews[k % 4], "jewel", lift=0.34)
        top = mid + 0.128
        p.add(turned([(0.011, top - 0.002), (0.012, top + 0.012), (0.0, top + 0.014)], 8, (at.x, at.y, 0)), "cream", "matte", lift=0.10)   # fitil
        f.add(_flame((at.x, at.y, top + 0.012), 0.0205, 0.084, 0.003, dice.uniform(0, 6), 8), "flame", "flame", tones=lambda v, t, way: min(max(0.86 - 7.5 * (v.z - top - 0.012), 0.12), 0.90))
    return _done(p, f)


# --- 10: ejderha. Kuyruğunu ısıran ejder, sırtındaki dikenler mum taşır ---
def chandelier_flames():
    p, f, dice = _start("flames", 50)
    z, r = -0.912, 0.450
    p.add(turned([(0.0, -0.632), (0.024, -0.636), (0.016, -0.654), (0.050, -0.676), (0.064, -0.704), (0.040, -0.730), (0.016, -0.748), (0.030, -0.772), (0.016, -0.796), (0.014, -0.880), (0.0, -0.882)][::-1], 16), "iron", "gilt", lift=-0.06)
    head = -HALF
    thick = lambda t: 0.060 * min(1.0, 0.16 + 1.30 * (1 - t)) * (0.84 + 0.16 * min(t * 8, 1.0))
    spine = lambda t: _way(head + 0.34 + (tau - 0.30) * t, r, z + 0.010 * sin(3 * tau * t))
    steps = 46
    body = tube([spine(k / steps) for k in range(steps + 1)], [thick(k / steps) for k in range(steps + 1)], 12)
    p.add(body, "red_dark", "matte", tones=lambda v, t, way: 0.34 + 0.16 * t - 0.10 * way.z)
    for k in range(1, 40):   # karnının levhaları: aşağıdan asıl bunlar görünür
        t = k / 41
        q, w = spine(t), thick(t)
        out = Vector((q.x, q.y, 0)).normalized()
        p.add(tube([q + (out * sin(b) - UP * cos(b)) * w * 0.97 for b in (-0.85, -0.45, 0.0, 0.45, 0.85)], [0.003, w * 0.17, w * 0.21, w * 0.17, 0.003], 5), "gold_dark", "gilt", lift=0.06)
    # Başı: kuyruğunun ucu ağzında
    lay = lambda shape: placed(shape, _way(head + 0.30, r, z), (0, 0, head + 0.30))   # +Y geriye, gövdeye; -Y ağzın önüne bakar
    skull = melted([orb((0.066, 0.076, 0.058), (0, 0.004, 0.004), 12, 8), wire([(0, -0.030, 0.008), (0, -0.090, 0.006), (0, -0.140, 0.004)], [0.054, 0.046, 0.036], 10, 3, squash=0.80)]
                   + [orb((0.016, 0.018, 0.015), (s * 0.020, -0.156, 0.022), 7, 5) for s in (1, -1)] + [orb((0.026, 0.030, 0.022), (s * 0.044, -0.020, 0.034), 8, 6) for s in (1, -1)], 0.0115, 560)
    p.add(lay(skull), "red_dark", "matte", lift=0.0)
    p.add(lay(wire([(0, -0.010, -0.040), (0, -0.080, -0.054), (0, -0.132, -0.046)], [0.040, 0.036, 0.022], 9, 3, squash=0.55)), "red_dark", "matte", lift=-0.04)
    for s in (1, -1):
        p.add(lay(orb(0.0150, (s * 0.060, -0.030, 0.014), 10, 7)), "yellow", "glaze", tones=tone(0.56, 0.10))
        p.add(lay(orb((0.0050, 0.0042, 0.0110), (s * 0.0725, -0.036, 0.012), 7, 5)), "black", "glaze", tones=tone(0.12, 0.0))
        p.add(lay(wire([(s * 0.040, 0.030, 0.036), (s * 0.076, 0.074, 0.050), (s * 0.098, 0.124, 0.034), (s * 0.090, 0.164, 0.006)], [0.020, 0.018, 0.012, 0.002], 8, 3)), "gold_dark", "gilt", lift=0.06)
        for j in range(4):
            y = -0.062 - 0.024 * j
            p.add(lay(wire([(s * (0.038 - 0.004 * j), y, -0.014), (s * (0.039 - 0.004 * j), y - 0.003, -0.044)], [0.0080, 0.0012], 6, 1)), "white", "glaze", lift=0.12)
        for j in range(3):
            p.add(lay(placed(leaf(0.084 - 0.016 * j, 0.040, 0.008, ribs=2), (s * 0.050, 0.026 + 0.012 * j, -0.006 - 0.016 * j), (HALF * 0.9, 0, s * (pi - 0.9 - 0.25 * j)))), "orange", "matte", lift=0.04 - 0.05 * j)
    for k in range(20):   # sırtının dikenleri dışarı bakar
        t = 0.06 + 0.84 * k / 19
        q, w = spine(t), thick(t)
        out = Vector((q.x, q.y, 0)).normalized()
        high = 0.052 * (0.45 + 0.55 * sin(pi * min(t * 1.2 + 0.12, 1.0)))
        p.add(placed(turned([(0.0150, 0.0), (0.0100, high * 0.42), (0.0, high)], 6, squash=(1.0, 0.6)), q + (out * 0.82 + UP * 0.45) * w * 0.90, (out * 0.85 + UP * 0.45).to_track_quat("Z", "Y").to_euler()), "orange", "matte", lift=0.06)
    for a in _round(4, pi / 4 + 0.10):
        _links(p, _way(a, 0.050, -0.704), _way(a, r - 0.010, z + 0.050), "iron", lift=-0.02)
    # Mumlar: gövdeye dolanan demir pençelerde
    for k, a in enumerate(_round(8, pi / 8 + 0.05)):
        put = lambda shape: placed(shape, rot=(0, 0, a))
        p.add(put(wire([(r - 0.066, 0, z + 0.020), (r - 0.034, 0, z - 0.062), (r + 0.046, 0, z - 0.070), (0.572, 0, z - 0.050), (0.604, 0, z - 0.004), (0.602, 0, z + 0.022)], [0.0060, 0.0120, 0.0135, 0.0130, 0.0115, 0.0105], 7, 3)), "iron", "gilt", lift=-0.04)
        x, y = cos(a) * 0.602, sin(a) * 0.602
        p.add(turned([(0.0, z + 0.008), (0.024, z + 0.016), (0.040, z + 0.030), (0.0430, z + 0.044), (0.0360, z + 0.044), (0.0270, z + 0.034), (0.0, z + 0.034)], 14, (x, y, 0)), "iron", "gilt", lift=0.06)
        for b in _round(5, a):
            q = Vector((x, y, 0)) + _way(b, 0.041, z + 0.034)
            p.add(wire([q, q + _way(b, 0.013, 0.014), q + _way(b, 0.010, 0.038)], [0.0062, 0.0050, 0.0010], 5, 2), "iron", "gilt", lift=0.16)
        _candle(p, f, (x, y, z + 0.032), z + 0.128, dice, wax="red_dark")
    # Ortasında kara demirden alev sorgucu
    for k, a in enumerate(_round(6)):
        path = [_way(a, 0.014, -0.872), _way(a, 0.072, -0.900), _way(a + 0.16, 0.080, -0.950), _way(a + 0.34, 0.036, -0.996), _way(a + 0.40, 0.030, -1.038)]
        p.add(wire(path, [0.0120, 0.0135, 0.0120, 0.0085, 0.0015], 7, 3), "iron" if k % 2 else "gold_dark", "gilt", lift=0.04)
    p.add(orb((0.036, 0.036, 0.042), (0, 0, -0.936), 12, 8), "ruby", "jewel", lift=0.10)
    return _done(p, f)


def _chain(name, drop=0.0):
    p = Piece(name, smooth=50)
    hook_and_chain(p, drop)
    return finish([p], floor=False, reach=0.10)


KINDS = ("cat", "goose", "bat", "lyre", "frost", "abacus", "flasks", "flames")
CATALOG = {"props": {**{f"chandelier_{kind}": globals()[f"chandelier_{kind}"] for kind in KINDS},
                     "chandelier_chain": lambda: _chain("chandelier_chain"), "chandelier_chain_long": lambda: _chain("chandelier_chain_long", 4.0)}}
