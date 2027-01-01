"""Her şatonun kendi duvar meşalesi (visuals/pieces/piece_looks.gd takar).

Sırtı duvardadır (y = 0), önü -Y'ye bakar. Alevin dibi bütün meşalelerde aynı yerdedir: duvardan 0,273 m önde, 0,46 m yukarıda
(CastleLights.KINDS). Ağızlar onu bir iki santim geçer, dibi aşağıdan bakana görünmez. Hiçbir yanı kendiliğinden ışımaz: elektrik kesilince kararır.
Ölçüler `entrance.torch`un kutusunu aşmaz: eni 0,44, derinliği 0,493, altı -0,305; yalnız alevin arkasındakiler (istiridye, boynuz) biraz daha yükselir.
"""
import random
from math import cos, pi, sin, tau

from clockworks import circle, plate
from gilding import HALF, Piece, Vector, band, box, curve, finish, leaf, melted, orb, placed, ring, slab, tube, turned, wire
from hide_crowns import _mirrored, _plait, _smooth
from railings import tone
from room_doors import line, star
from talking_doors import Skin
from wells import _cloth, _cog

OUT = -0.273
DOWN = Vector((0, 0, -1))


def at(z, x=0.0, y=0.0):
    return (x, OUT + y, z)


def _start(name, smooth=46):
    return Piece(f"torch_{name}", smooth=smooth)


def _done(p):
    for v in p.verts:   # duvarın içinde kalan uçlar sırtla aynı hizaya gelir
        v.y = min(v.y, 0.0)
    low = [min(v[k] for v in p.verts) for k in range(3)]
    high = [max(v[k] for v in p.verts) for k in range(3)]
    assert -0.222 <= low[0] and high[0] <= 0.222 and -0.495 <= low[1] and high[1] <= 0.002 and -0.308 <= low[2] and high[2] <= 0.612, (p.name, low, high)
    return finish([p], floor=False, reach=0.10)


def _plaque(p, outline, color, kind="gilt", z=0.0, deep=0.022, edge=0.008, lift=0.06, x=0.0, y=0.0, **more):
    p.add(plate(outline, deep, edge, (x, y, z)), color, kind, lift=lift, **more)


def _coals(p, z, r, seed=4, count=7):
    """Sönük közler: alev kısılınca görünür."""
    dice = random.Random(seed)
    for k in range(count):
        a, far = 2.4 * k, r * 0.66 * (k / count) ** 0.6
        p.add(orb((r * 0.44, r * 0.40, r * 0.30), (cos(a) * far, OUT + sin(a) * far, z + dice.uniform(0, r * 0.22) - far * 0.2), 6, 4), "black" if k % 3 else "red_dark", "matte", lift=0.10)


def _bowl(p, low, high, r, color="iron", kind="gilt", foot=0.045, sides=20, lift=0.02, lip=0.012):
    """Ağzı kıvrık, içi kömür dolu çanak."""
    tall = high - low
    p.add(turned([(0.0, low), (foot, low + tall * 0.02), (r * 0.72, low + tall * 0.30), (r * 0.95, low + tall * 0.72), (r, high - lip), (r + lip, high - lip * 0.4), (r + lip * 0.7, high), (r - lip * 0.6, high - lip * 0.2), (r * 0.86, high - tall * 0.30), (0.0, high - tall * 0.42)], sides, at(0)), color, kind, lift=lift)
    _coals(p, high - tall * 0.34, r * 0.84)


# --- 1: kedi. Duvardan uzanan pati, avcunda ateş tası tutar ---
def torch_cat():
    p = _start("cat", 56)
    arm = [(0, -0.030, -0.110), (0, -0.130, -0.170), (0, -0.240, -0.110), (0, OUT, 0.050), (0, OUT, 0.196)]
    blobs = [wire(arm, [0.074, 0.070, 0.066, 0.062, 0.072], 14, 4), orb((0.108, 0.104, 0.062), at(0.238), 16, 9)]
    toes = [-HALF + a for a in (-0.62, 0.0, 0.62)] + [HALF - 0.75, HALF + 0.75]
    spread = lambda a, r, z: (cos(a) * r, OUT + sin(a) * r, z)
    for a in toes:
        blobs += [wire([spread(a, 0.070, 0.242), spread(a, 0.128, 0.280), spread(a, 0.146, 0.342), spread(a, 0.136, 0.384)], [0.034, 0.038, 0.037, 0.026], 9, 3)]
    fur = melted(blobs, 0.0120, 1150)
    # Tekir: kolu çizgili, patisi beyaz çoraplıdır
    p.add(fur, "orange", "matte", tones=lambda v, t, way: 0.26 + 0.34 * t)
    way = curve(arm, 6)
    for k in (4, 8, 12, 16):
        q, ahead = way[k], (way[k + 1] - way[k - 1]).normalized()
        side = Vector((1, 0, 0))
        front = side.cross(ahead)
        r = (0.0745, 0.0715, 0.0690, 0.0655)[k // 4 - 1]
        p.add(tube([q + side * sin(b) * (r - 0.0095) + front * cos(b) * (r - 0.0095) for b in ((j - 4) * 0.42 for j in range(9))], [0.003, 0.011, 0.016, 0.018, 0.018, 0.018, 0.016, 0.011, 0.003], 7), "orange", "matte", lift=-0.30)
    skin = Skin(fur)
    for a in toes:
        out = Vector((cos(a), sin(a), 0))
        p.add(orb((0.036, 0.036, 0.036), Vector(spread(a, 0.143, 0.358)), 10, 7), "cream", "matte", lift=0.06)
        p.add(wire([Vector(at(0.382)) + out * 0.140, Vector(at(0.424)) + out * 0.148, Vector(at(0.464)) + out * 0.126], [0.013, 0.010, 0.002], 7, 3), "white", "glaze", lift=0.12)
    _bowl(p, 0.290, 0.472, 0.108, "iron", foot=0.050, lift=0.10)
    # Bileğindeki tasma ve çıngırağı
    q, ahead = way[19], (way[20] - way[18]).normalized()
    turn = ahead.to_track_quat("Z", "Y").to_euler()
    p.add(ring(0.066, 0.0135, tuple(q), 18, turn, 7), "red", "matte", lift=0.06)
    bell = q + Vector((0, -0.088, -0.020))
    p.add(orb((0.027, 0.027, 0.027), bell, 12, 8), "gold", "gilt", lift=0.06)
    p.add(ring(0.0265, 0.0045, tuple(bell), 12, (0, 0, 0), 5), "gold_dark", "gilt", lift=0.0)
    p.add(box((0.030, 0.008, 0.006), bell + Vector((0, -0.024, -0.010)), 0.001), "black", "matte", lift=0.0)
    # Duvar halkası: kedi deliği
    p.add(turned([(0.0, 0.0), (0.150, 0.0), (0.154, 0.010), (0.140, 0.026), (0.116, 0.030), (0.104, 0.020), (0.0, 0.018)], 24, (0, 0, -0.110), (HALF, 0, 0)), "iron", "gilt", lift=0.10)
    for k in range(6):
        a = tau * (k + 0.5) / 6
        p.add(orb((0.012, 0.008, 0.012), (sin(a) * 0.128, -0.028, -0.110 + cos(a) * 0.128), 7, 4), "gold_dark", "gilt", lift=0.10)
    return _done(p)


# --- 2: kaz. Başının üstünde yuvasını taşır, ateş yuvada yanar ---
def torch_goose():
    p = _start("goose", 56)
    neck = [(0, -0.060, -0.110), (0, -0.120, -0.180), (0, -0.235, -0.200), (0, -0.300, -0.060), (0, -0.262, 0.110), (0, -0.268, 0.232)]
    skin = melted([wire(neck, [0.080, 0.070, 0.056, 0.048, 0.046, 0.052], 12, 4), orb((0.070, 0.082, 0.066), (0, -0.290, 0.260), 14, 9), orb((0.050, 0.046, 0.040), (0, -0.345, 0.244), 10, 7)], 0.0120, 760)
    p.add(skin, "white", "matte", tones=lambda v, t, way: 0.34 + 0.34 * t)
    for s in (1, -1):
        p.add(orb((0.019, 0.019, 0.022), (s * 0.055, -0.330, 0.280), 10, 7), "black", "glaze", tones=tone(0.16, 0.0))
        p.add(orb(0.0052, (s * 0.068, -0.345, 0.290), 6, 4), "white", "glaze", lift=0.3)
        p.add(wire([(s * 0.030, -0.366, 0.298), (s * 0.058, -0.350, 0.310), (s * 0.072, -0.316, 0.304)], [0.004, 0.009, 0.004], 6, 2), "white", "matte", lift=-0.14)
    p.add(wire([(0, -0.350, 0.252), (0, -0.410, 0.248), (0, -0.462, 0.230)], [0.036, 0.032, 0.014], 12, 3, squash=0.50), "orange", "glaze", lift=0.06)
    p.add(wire([(0, -0.350, 0.230), (0, -0.400, 0.218), (0, -0.436, 0.202)], [0.030, 0.026, 0.010], 12, 3, squash=0.42), "orange", "glaze", lift=-0.10)
    # Atkı
    p.add(ring(0.055, 0.0190, (0, -0.266, 0.106), 18, (0.10, 0, 0), 8, (1.0, 0.98)), "red", "matte", lift=0.06)
    for s, long in ((1, 0.130), (-1, 0.100)):
        p.add(placed(leaf(long, 0.056, 0.014, bend=-0.012, ribs=3), (s * 0.016, -0.322, 0.100), (-0.10, pi - s * 0.24, 0)), "red", "matte", lift=0.0)
    # Yuva: birbirine dolanmış dallar, arasında samanlar
    dice = random.Random(12)
    p.add(turned([(0.0, 0.312), (0.080, 0.318), (0.122, 0.366), (0.136, 0.440), (0.120, 0.464), (0.104, 0.430), (0.0, 0.404)], 18, at(0)), "wood_dark", "matte", lift=-0.20)
    for k in range(13):
        z = 0.332 + 0.0106 * k
        r = 0.098 + 0.044 * sin(min((z - 0.322) / 0.090, 1.0) * HALF) + dice.uniform(-0.004, 0.005)
        lean = (dice.uniform(-0.10, 0.10), dice.uniform(-0.10, 0.10), dice.uniform(0, tau))
        wave = [Vector((cos(tau * j / 14) * r * (1 + 0.035 * sin(3 * j + k)), sin(tau * j / 14) * r * (1 + 0.035 * sin(3 * j + k)), 0.006 * sin(2 * j + k * 2))) for j in range(14)]
        p.add(placed(tube(wave, dice.uniform(0.0085, 0.0125), 5, closed=True), at(z), lean), ("wood", "wood_light", "wood_dark")[k % 3], "matte", lift=dice.uniform(-0.06, 0.06))
    for k in range(16):   # dışarı fırlayan çöpler
        a, z = tau * (k + dice.uniform(-0.3, 0.3)) / 16, dice.uniform(0.342, 0.464)
        r = 0.130
        q = Vector((cos(a) * r, OUT + sin(a) * r, z))
        way = Vector((-sin(a) * dice.choice((1, -1)) + cos(a) * 0.5, cos(a) * dice.choice((1, -1)) * 0.9 + sin(a) * 0.5, dice.uniform(-0.1, 0.6))).normalized()
        end = q + way * dice.uniform(0.045, 0.075)
        end.x, end.y = max(min(end.x, 0.212), -0.212), max(end.y, -0.488)
        p.add(tube([q - way * 0.03, q, end], [0.006, 0.006, 0.002], 5), "wood_light" if k % 2 else "gold_dark", "matte", lift=0.04)
    _coals(p, 0.428, 0.100)
    # Duvarda kürek biçimli tahta
    board = _mirrored(_smooth([(0, 0.150), (0.066, 0.128), (0.104, 0.050), (0.108, -0.040), (0.070, -0.110), (0, -0.140)], 3, False))
    _plaque(p, board, "wood", "matte", z=-0.095, deep=0.026, lift=0.0)
    for s, z in ((1, -0.010), (-1, -0.010), (1, -0.170), (-1, -0.170)):
        p.add(orb((0.010, 0.007, 0.010), (s * 0.068, -0.027, z), 7, 4), "iron", "gilt", lift=0.24)
    return _done(p)


# --- 3: saat kulesi. Dişli çanak, buhar borusundan beslenir ---
def torch_gears():
    p = _start("gears", 40)
    p.add(turned([(0.0, 0.0), (0.128, 0.0), (0.132, 0.010), (0.146, 0.022), (0.100, 0.024), (0.094, 0.018), (0.0, 0.016)], 24, (0, 0, -0.060), (HALF, 0, 0)), "copper", "gilt", lift=0.02)
    for k in range(8):
        a = tau * (k + 0.5) / 8
        p.add(orb((0.010, 0.007, 0.010), (sin(a) * 0.111, -0.024, -0.060 + cos(a) * 0.111), 7, 4), "gold", "gilt", lift=0.06)
    bend = [(0, -0.010, -0.060), (0, -0.120, -0.060), (0, -0.200, -0.066), (0, -0.256, -0.040), (0, OUT, 0.030), (0, OUT, 0.290)]
    p.add(wire(bend, 0.036, 14, 4), "copper", "gilt", lift=0.10)
    for z in (0.050, 0.240):   # bilezikler
        p.add(turned([(0.034, z - 0.018), (0.050, z - 0.016), (0.052, z), (0.050, z + 0.016), (0.034, z + 0.018)], 16, at(0)), "gold_dark", "gilt", lift=0.06)
    p.add(placed(turned([(0.034, -0.016), (0.050, -0.014), (0.050, 0.014), (0.034, 0.016)], 16), (0, -0.100, -0.060), (HALF, 0, 0)), "gold_dark", "gilt", lift=0.06)
    # Yatan büyük çark, altında küçüğü; ikisi de borunun üstünde döner gibi durur
    _cog(p, 14, 0.158, 0.036, 0.030, at(0.372), "gold_dark", 0.1, 6, 0.30, (HALF, 0, 0))
    _cog(p, 10, 0.066, 0.024, 0.022, (0.116, OUT + 0.010, 0.140), "iron", 0.2, 4, 0.30, (HALF, 0, 0))
    _cog(p, 8, 0.048, 0.022, 0.020, (-0.098, OUT - 0.020, 0.176), "gold", 0.0, 4, 0.32, (HALF, 0, 0))
    for x, y, z in ((0.116, 0.010, 0.140), (-0.098, -0.020, 0.176)):
        p.add(tube([at(z - 0.030, x, y), at(z + 0.030, x, y)], 0.011, 8), "iron", "gilt", lift=0.16)
        p.add(tube([at(z - 0.022, x, y), at(z - 0.022, x * 0.3, y * 0.3)], 0.009, 7), "iron", "gilt", lift=0.06)
    # Perçinli bakır çanak
    p.add(turned([(0.0, 0.282), (0.040, 0.286), (0.088, 0.326), (0.112, 0.380), (0.120, 0.444), (0.134, 0.454), (0.134, 0.470), (0.118, 0.472), (0.104, 0.450), (0.096, 0.418), (0.0, 0.404)], 22, at(0)), "copper", "gilt", lift=0.10)
    for k in range(12):
        a = tau * k / 12
        p.add(orb(0.0085, (cos(a) * 0.118, OUT + sin(a) * 0.118, 0.418), 7, 5), "gold", "gilt", lift=0.10)
    _coals(p, 0.424, 0.100)
    # Öne bakan basınç saati: ibresi kırmızıda
    p.add(tube([(0, OUT, 0.146), (0, OUT - 0.070, 0.146)], 0.016, 10), "gold_dark", "gilt", lift=0.0)
    c = (0, OUT - 0.066, 0.146)
    p.add(placed(turned([(0.0, 0.0), (0.054, 0.0), (0.060, 0.010), (0.060, 0.030), (0.050, 0.036), (0.046, 0.026), (0.0, 0.026)], 20), c, (HALF, 0, 0)), "gold", "gilt", lift=0.02)
    face = OUT - 0.066 - 0.0262
    p.add(placed(turned([(0.0, 0.0), (0.046, 0.0), (0.046, 0.002), (0.0, 0.002)], 18), (0, face, 0.146), (HALF, 0, 0)), "white", "matte", tones=tone(0.66, 0.0))
    for k in range(7):
        a = -2.1 + 4.2 * k / 6
        p.add(placed(slab([(-0.0022, 0.030), (0.0022, 0.030), (0.0022, 0.041), (-0.0022, 0.041)], 0.002), (0, face - 0.003, 0.146), (0, a, 0)), "red" if k > 4 else "black", "matte", tones=tone(0.34, 0.0))
    p.add(placed(slab([(-0.0042, -0.010), (0.0042, -0.010), (0.0012, 0.036), (-0.0012, 0.036)], 0.003), (0, face - 0.0055, 0.146), (0, 1.75, 0)), "red", "matte", tones=tone(0.40, 0.0))
    p.add(placed(orb((0.006, 0.004, 0.006), (0, 0, 0), 8, 5), (0, face - 0.007, 0.146)), "gold_dark", "gilt", lift=0.0)
    # Yandaki vana
    p.add(tube([(0, -0.160, -0.063), (0, -0.160, -0.126)], 0.013, 9), "iron", "gilt", lift=0.06)
    p.add(ring(0.046, 0.0090, (0, -0.160, -0.130), 16, (0, 0, 0), 6), "red", "matte", lift=0.06)
    for k in range(4):
        a = tau * k / 4 + 0.4
        p.add(tube([(0, -0.160, -0.130), (cos(a) * 0.046, -0.160 + sin(a) * 0.046, -0.130)], 0.0065, 6), "red", "matte", lift=0.0)
    return _done(p)


# --- 4: yarasa. Kanatlarını tasın çevresine kaldırmış ---
def torch_bat():
    p = _start("bat", 54)
    body = melted([orb((0.066, 0.062, 0.090), (0, OUT - 0.040, 0.090), 12, 9), orb((0.078, 0.070, 0.066), (0, OUT - 0.082, 0.200), 14, 9), orb((0.032, 0.026, 0.024), (0, OUT - 0.140, 0.180), 9, 6)]
                  + [wire([(s * 0.044, OUT - 0.074, 0.240), (s * 0.084, OUT - 0.084, 0.290), (s * 0.104, OUT - 0.092, 0.352)], [0.034, 0.030, 0.005], 9, 3, squash=0.6) for s in (1, -1)], 0.0110, 700)
    p.add(body, "purple", "matte", tones=lambda v, t, way: 0.12 + 0.24 * t)
    face = Skin(body)
    for s in (1, -1):
        p.add(wire([(s * 0.056, OUT - 0.104, 0.252), (s * 0.084, OUT - 0.108, 0.290), (s * 0.099, OUT - 0.104, 0.330)], [0.018, 0.016, 0.003], 7, 2, squash=0.5), "pink", "matte", lift=-0.14)
        eye = face.at(s * 0.032, 0.212, -0.010)
        p.add(orb(0.0200, eye, 12, 8), "yellow", "glaze", tones=tone(0.60, 0.10))
        p.add(orb((0.0090, 0.0070, 0.0110), eye + Vector((s * -0.002, -0.0165, -0.002)), 9, 6), "black", "glaze", tones=tone(0.14, 0.0))
        p.add(orb(0.0034, eye + Vector((-0.005, -0.0205, 0.007)), 6, 4), "white", "glaze", lift=0.3)
        p.add(wire([face.at(s * 0.013, 0.162, 0.001), face.at(s * 0.013, 0.144, 0.006)], [0.0058, 0.0012], 6, 2), "white", "glaze", lift=0.2)
        # Kanat: omuzdan yükselir, tasın önüne doğru kıvrılır; eteği sivri sivridir
        def wing(u, t):
            """u omuzdan (0) uca (1), t alttan (0) üste (1)."""
            a = -HALF + s * (0.52 + 1.18 * u)
            r = 0.126 + 0.072 * sin(pi * min(u * 0.9 + 0.1, 1.0)) * (0.4 + 0.6 * t)
            bones = 3.0 * u
            arch = abs(sin(pi * bones))
            foot = 0.070 + 0.110 * u + 0.050 * arch
            top = 0.250 + 0.310 * u ** 0.75 - 0.060 * max(u - 0.72, 0) / 0.28
            return (cos(a) * r, OUT + sin(a) * r, foot + (top - foot) * t)
        rows = [[wing((k if s > 0 else 12 - k) / 12, t) for k in range(13)] for t in (0.0, 0.34, 0.68, 1.0)]
        cloth, _cells = _cloth(rows, 0.008)
        p.add(cloth, "purple", "matte", tones=lambda v, t, way: 0.20 + 0.22 * t)
        for k in range(4):   # parmak kemikleri
            p.add(tube([Vector(wing(k / 3, t)) + Vector((cos(-HALF + s * (0.52 + 1.18 * k / 3)), sin(-HALF + s * (0.52 + 1.18 * k / 3)), 0)) * 0.002 for t in (1.0, 0.66, 0.33, 0.0)], [0.0095, 0.0080, 0.0065, 0.0030], 7), "black", "matte", lift=0.0)
        p.add(tube([Vector(wing(k / 9, 1.0)) for k in range(10)], [0.0140, 0.0130, 0.0120, 0.0115, 0.0110, 0.0105, 0.0100, 0.0095, 0.0090, 0.0080], 7), "black", "matte", lift=0.04)
        tip = Vector(wing(0.70, 1.0))
        p.add(wire([tip, tip + Vector((s * 0.004, 0, 0.016)), tip + Vector((s * -0.006, -0.012, 0.022))], [0.010, 0.007, 0.001], 6, 2), "white", "glaze", lift=0.1)
        for k in (-1, 0, 1):   # ayakları dala tutunur
            p.add(wire([(s * 0.034 + k * 0.014, OUT - 0.052, 0.016), (s * 0.034 + k * 0.015, OUT - 0.072, -0.008), (s * 0.034 + k * 0.015, OUT - 0.056, -0.034)], [0.010, 0.0095, 0.002], 6, 2), "black", "matte", lift=0.14)
    p.add(orb((0.014, 0.010, 0.010), face.at(0, 0.190, 0.002), 9, 6), "pink", "glaze", lift=-0.06)
    _bowl(p, 0.262, 0.474, 0.108, "silver", foot=0.040, lift=-0.20)
    # Kol: duvardaki oval çerçeveden çıkan kıvrık gümüş dal
    p.add(wire([(0, -0.014, -0.110), (0, -0.120, -0.150), (0, -0.230, -0.110), (0, OUT - 0.030, -0.012), (0, OUT, 0.120), (0, OUT, 0.270)], [0.026, 0.022, 0.020, 0.021, 0.024, 0.030], 10, 4), "silver", "gilt", lift=-0.16)
    p.add(tube([(-0.082, OUT - 0.040, -0.010), (-0.030, OUT - 0.040, -0.014), (0.030, OUT - 0.040, -0.014), (0.082, OUT - 0.040, -0.010)], [0.009, 0.015, 0.015, 0.009], 9), "silver", "gilt", lift=-0.10)
    for s in (1, -1):
        p.add(orb(0.0155, (s * 0.088, OUT - 0.040, -0.010), 9, 6), "silver", "gilt", lift=0.0)
    oval = circle(0.112, 26, squash=1.28)
    _plaque(p, oval, "silver", z=-0.110, deep=0.020, edge=0.010, lift=-0.14)
    _plaque(p, circle(0.088, 24, squash=1.34), "purple", "matte", z=-0.110, deep=0.0215, edge=0.002, y=-0.002, tones=tone(0.16, 0.0))
    for k in range(14):
        a = tau * k / 14
        p.add(orb(0.0078, (sin(a) * 0.100, -0.021, -0.110 + cos(a) * 0.128), 7, 5), "silver", "gilt", lift=0.10)
    return _done(p)


# --- 5: opera. Yaldızlı istiridye, altında lir ---
def torch_lyre():
    p = _start("lyre", 48)
    # İstiridye alevin arkasında yelpaze gibi açılır, ışığı salona çevirir
    hinge = Vector((0, -0.136, 0.322))
    ribs = 9
    def shell(u, t):
        """u yelpazede soldan sağa (-1..1), t menteşeden ağza."""
        a = u * 1.16
        bump = abs(sin(pi * ribs * (u + 1) / 2))
        r = t * (0.244 + 0.013 * bump)
        return hinge + Vector((sin(a) * r * 0.90, 0.070 * sin(t * HALF) * cos(a * 0.8) - 0.070 * t ** 2.2 * (0.35 + 0.65 * abs(u)) - 0.0100 * bump * t, cos(a) * r * 1.04 + 0.010 * t))
    rows = [[shell(-1 + 2 * k / (ribs * 4), t) for k in range(ribs * 4 + 1)] for t in (0.14, 0.45, 0.76, 1.0)]
    p.add(_cloth(rows, 0.012)[0], "gold", "gilt", tones=lambda v, t, way: 0.30 + 0.34 * t)
    p.add(tube([shell(-1 + 2 * k / (ribs * 4), 1.0) + Vector((0, 0.005, 0)) for k in range(ribs * 4 + 1)], 0.0085, 6), "gold", "gilt", lift=0.14)
    p.add(orb((0.050, 0.034, 0.034), hinge + Vector((0, -0.010, 0.006)), 12, 8), "gold_dark", "gilt", lift=0.06)
    # Dilimli tas
    p.add(turned([(0.0, 0.300), (0.030, 0.304), (0.076, 0.330, 0.10), (0.106, 0.388, 0.12), (0.118, 0.452, 0.10), (0.129, 0.463, 0.06), (0.119, 0.470, 0.05), (0.102, 0.444), (0.0, 0.416)], 40, at(0), lobes=10), "gold", "gilt", lift=0.02)
    p.add(turned([(0.0, 0.200), (0.016, 0.206), (0.030, 0.230), (0.016, 0.256), (0.034, 0.280), (0.030, 0.306), (0.0, 0.308)], 14, at(0)), "gold_dark", "gilt", lift=0.04)
    _coals(p, 0.432, 0.096)
    # Yapraklı kol
    arm = [(0, -0.014, 0.020), (0, -0.110, -0.030), (0, -0.220, 0.010), (0, OUT, 0.110), (0, OUT, 0.215)]
    p.add(wire(arm, [0.026, 0.022, 0.019, 0.018, 0.018], 10, 4), "gold", "gilt", lift=-0.02)
    for s in (1, -1):
        p.add(wire([(0, -0.140, -0.026), (s * 0.040, -0.190, -0.066), (s * 0.076, -0.196, -0.030), (s * 0.058, -0.190, 0.004), (s * 0.036, -0.190, -0.012)], [0.014, 0.012, 0.010, 0.008, 0.005], 8, 4), "gold", "gilt", lift=0.02)
        p.add(orb(0.0115, (s * 0.038, -0.190, -0.012), 8, 6), "gold", "gilt", lift=0.12)
    for k, (y, z, lean) in enumerate(((-0.060, -0.004, 0.9), (-0.150, -0.020, 0.5), (-0.245, 0.060, -0.1))):
        p.add(placed(leaf(0.090, 0.060, 0.012, bend=0.018, curl=0.05, ribs=4), (0, y, z + 0.014), (lean, 0, 0)), "gold_dark", "gilt", lift=0.06)
    # Duvarda kırmızı kadife levha üstünde lir
    board = _mirrored(_smooth([(0, 0.190), (0.060, 0.176), (0.110, 0.120), (0.118, 0.020), (0.098, -0.090), (0.046, -0.160), (0, -0.184)], 3, False))
    _plaque(p, board, "red", "matte", z=-0.095, deep=0.014, edge=0.004, tones=tone(0.18, 0.20))
    p.add(tube([(x, -0.014, z - 0.095) for x, z in board], 0.0095, 6, closed=True), "gold", "gilt", lift=0.06)
    for s in (1, -1):
        horn = [(s * 0.014, -0.030, -0.214), (s * 0.058, -0.032, -0.196), (s * 0.076, -0.034, -0.146), (s * 0.050, -0.034, -0.086), (s * 0.052, -0.034, -0.040), (s * 0.080, -0.034, -0.022), (s * 0.088, -0.034, -0.044)]
        p.add(wire(horn, [0.014, 0.0145, 0.014, 0.0110, 0.0095, 0.0080, 0.0050], 9, 4), "gold", "gilt", lift=0.06)
        p.add(orb(0.0110, (s * 0.086, -0.034, -0.046), 8, 6), "gold", "gilt", lift=0.14)
    p.add(tube([(-0.060, -0.034, -0.062), (0.060, -0.034, -0.062)], 0.0090, 8), "gold", "gilt", lift=0.10)
    p.add(orb((0.034, 0.018, 0.020), (0, -0.026, -0.210), 10, 7), "gold_dark", "gilt", lift=0.06)
    for k in range(5):
        x = (k - 2) * 0.0150
        p.add(tube([(x * 1.2, -0.036, -0.062), (x, -0.036, -0.200)], 0.0022, 4), "white", "glaze", lift=0.06)
    # Püskül
    p.add(tube([(0, -0.020, -0.268), (0, -0.024, -0.286)], 0.0060, 6), "gold", "gilt", lift=0.0)
    return _done(p)


# --- 6: korsan. Dümene bağlı yarım fıçı ---
def torch_helm():
    p = _start("helm", 42)
    c = Vector((0, -0.032, -0.080))
    lay = lambda shape: placed(shape, c, (0, pi / 8, 0))
    p.add(lay(ring(0.128, 0.0200, (0, 0, 0), 28, (HALF, 0, 0), 9)), "wood", "matte", lift=0.10)
    p.add(lay(ring(0.128, 0.0072, (0, -0.0185, 0), 28, (HALF, 0, 0), 6)), "gold_dark", "gilt", lift=0.10)
    for k in range(8):
        spoke = turned([(0.0, 0.0), (0.012, 0.004), (0.010, 0.060), (0.014, 0.084), (0.010, 0.112), (0.010, 0.140), (0.0155, 0.156), (0.0165, 0.180), (0.0110, 0.200), (0.0, 0.206)], 9)
        p.add(lay(placed(spoke, rot=(0, tau * k / 8, 0))), "wood_light", "matte", lift=-0.02)
    p.add(placed(turned([(0.0, 0.0), (0.050, 0.0), (0.052, 0.040), (0.040, 0.052), (0.0, 0.052)], 18), (0, 0, -0.080), (HALF, 0, 0)), "gold_dark", "gilt", lift=0.06)
    # Cıvadra: dümenin göbeğinden fıçının altına
    beam = [(0, -0.030, -0.080), (0, -0.150, 0.010), (0, OUT, 0.130)]
    p.add(wire(beam, [0.036, 0.033, 0.034], 12, 3), "wood_dark", "matte", lift=0.08)
    way = curve(beam, 3)
    for k in (2, 3):   # palamar sarımı
        q, ahead = way[k], (way[k + 1] - way[k - 1]).normalized()
        for j in range(3):
            p.add(ring(0.0385, 0.0085, tuple(q + ahead * 0.0155 * (j - 1)), 14, ahead.to_track_quat("Z", "Y").to_euler(), 6), "cream", "matte", lift=0.04 - 0.04 * (j % 2))
    # Yarım fıçı: on dört tahta, üç çember
    wide = lambda z: 0.104 + 0.040 * sin(min(max((z - 0.120) / 0.330, 0.0), 1.0) * HALF)
    dice = random.Random(6)
    for k in range(14):
        a, half, hue = tau * k / 14, pi / 14 * 0.94, dice.uniform(-0.12, 0.10)
        levels = (0.126, 0.210, 0.310, 0.468 + dice.choice((0.0, 0.0, -0.010, 0.008)))
        verts, faces = [], []
        for z in levels:
            for r, b in ((wide(z), -half), (wide(z), half), (wide(z) - 0.020, half), (wide(z) - 0.020, -half)):
                verts.append(Vector((cos(a + b) * r, OUT + sin(a + b) * r, z)))
        for i in range(3):
            faces += [[i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j] for j in range(4)]
        faces += [[3, 2, 1, 0], [12, 13, 14, 15]]
        p.add((verts, faces), "wood", "matte", lift=hue)
    p.add(turned([(0.0, 0.118), (0.100, 0.118), (0.100, 0.134), (0.0, 0.134)], 18, at(0)), "wood_dark", "matte", lift=0.0)
    for z, tall in ((0.156, 0.024), (0.290, 0.026), (0.424, 0.022)):
        r0, r1 = wide(z - tall / 2), wide(z + tall / 2)
        p.add(band([(r0 - 0.002, z - tall / 2), (r0 + 0.007, z - tall / 2), (r1 + 0.007, z + tall / 2), (r1 - 0.002, z + tall / 2)], 28, at(0)), "iron", "gilt", lift=0.10)
    p.add(turned([(0.0, 0.412), (0.126, 0.412), (0.126, 0.420), (0.0, 0.426)], 18, at(0)), "black", "matte", lift=0.0)
    _coals(p, 0.434, 0.116)
    # Çapraz kemik damgası yerine küçük çapa
    f = OUT - wide(0.216) - 0.006
    p.add(wire([(-0.040, f + 0.012, 0.212), (-0.024, f, 0.190), (0, f - 0.002, 0.184), (0.024, f, 0.190), (0.040, f + 0.012, 0.212)], [0.003, 0.007, 0.008, 0.007, 0.003], 7, 3), "gold", "gilt", lift=0.06)
    p.add(tube([(0, f - 0.002, 0.184), (0, f - 0.004, 0.244)], 0.0060, 7), "gold", "gilt", lift=0.06)
    p.add(tube([(-0.018, f - 0.002, 0.232), (0.018, f - 0.002, 0.232)], 0.0050, 6), "gold", "gilt", lift=0.06)
    p.add(ring(0.0095, 0.0036, (0, f - 0.004, 0.252), 10, (HALF, 0, 0), 5), "gold", "gilt", lift=0.06)
    # Fıçıyı dümene bağlayan iki halat
    for s in (1, -1):
        _plait(p, [(s * 0.060, -0.046, 0.046), (s * 0.110, -0.110, 0.120), (s * 0.132, -0.215, 0.290)], 0.0115, "cream", turns=6.0)
        p.add(ring(0.0200, 0.0055, (s * 0.147, -0.222, 0.300), 12, (HALF, 0, s * 1.2), 6), "iron", "gilt", lift=0.16)
    return _done(p)


# --- 7: buz. Billur küme, altından saçaklar sarkar ---
def _prism(p, foot, way, r, long, color="diamond", turn=0.0, sides=6, lift=0.0):
    """Ucu kesme billur."""
    shape = turned([(r * 0.72, 0.0), (r, long * 0.30), (r * 0.90, long * 0.72), (0.0, long)], sides)
    low = Vector(foot).z
    p.add(placed(placed(shape, rot=(0, 0, turn)), foot, Vector(way).to_track_quat("Z", "Y").to_euler()), color, "jewel", tones=lambda v, t, n: 0.04 + lift + 0.62 * min(max((v.z - low) / long, 0.0), 1.0) ** 1.3 + 0.10 * n.x)


def torch_frost():
    p = _start("frost", 30)
    dice = random.Random(7)
    count = 11
    for k in range(count):   # çanağı çeviren billurlar: önde kısa, yanlarda uzun
        a = -HALF + tau * k / count
        side = abs(cos(a))
        long = 0.190 + 0.084 * side + dice.uniform(-0.018, 0.018) + (0.030 if sin(a) > 0.5 else 0.0)
        r = 0.094
        way = (cos(a) * 0.34, sin(a) * (0.34 if sin(a) < 0 else 0.10), 1.0)
        _prism(p, (cos(a) * r, OUT + sin(a) * r, 0.232), way, 0.034 + 0.006 * (k % 2), long, "diamond" if k % 3 else "blue", dice.uniform(0, 1), lift=0.04 * (k % 2))
    for k in range(8):   # aralardaki küçükler
        a = -HALF + tau * (k + 0.5) / 8
        _prism(p, (cos(a) * 0.126, OUT + sin(a) * 0.126, 0.226), (cos(a) * 0.75, sin(a) * (0.75 if sin(a) < 0 else 0.3), 1.0), 0.019, 0.090 + dice.uniform(0, 0.030), "blue" if k % 2 else "diamond", k * 0.7, 5, 0.06)
    p.add(turned([(0.0, 0.196), (0.046, 0.200), (0.100, 0.222), (0.138, 0.250), (0.132, 0.268), (0.090, 0.280), (0.0, 0.300)], 22, at(0)), "silver", "gilt", lift=-0.06)
    for k in range(10):   # kenardan sarkan saçaklar
        a = -HALF + tau * (k + 0.25) / 10
        long = (0.110, 0.064, 0.086)[k % 3]
        p.add(turned([(0.0, -long), (0.006, -long * 0.60), (0.013, -long * 0.16), (0.017, 0.0), (0.0, 0.010)], 7, (cos(a) * 0.116, OUT + sin(a) * 0.116, 0.236)), "diamond", "jewel", tones=lambda v, t, way: 0.16 + 0.44 * (v.z - 0.126) / 0.110)
    _coals(p, 0.330, 0.086)
    # Kar: çanağın kenarına birikmiş
    drift = [orb((0.046, 0.030, 0.020), (sin(b) * 0.132, OUT - cos(b) * 0.132, 0.262), 10, 6) for b in (-0.5, 0.1, 0.72)] + [wire([(sin(b) * 0.134, OUT - cos(b) * 0.134, 0.256) for b in (-0.9, -0.3, 0.3, 1.0)], [0.012, 0.018, 0.016, 0.010], 8, 3)]
    p.add(melted(drift, 0.0105, 220), "white", "matte", tones=tone(0.66, 0.16))
    # Kol: buz tutmuş gümüş dal
    arm = [(0, -0.036, -0.070), (0, -0.120, -0.105), (0, -0.225, -0.060), (0, OUT, 0.060), (0, OUT, 0.205)]
    p.add(wire(arm, [0.026, 0.022, 0.021, 0.023, 0.034], 10, 4), "silver", "gilt", lift=-0.10)
    for y, z, long in ((-0.070, -0.094, 0.062), (-0.118, -0.122, 0.110), (-0.170, -0.112, 0.076), (-0.214, -0.080, 0.050)):
        p.add(turned([(0.0, -long), (0.005, -long * 0.60), (0.011, -long * 0.18), (0.015, 0.0), (0.0, 0.012)], 7, (0, y, z)), "diamond", "jewel", lift=0.06)
    for s in (1, -1):
        p.add(wire([(0, -0.235, -0.044), (s * 0.050, -0.262, -0.010), (s * 0.086, -0.266, 0.040), (s * 0.062, -0.266, 0.078), (s * 0.040, -0.266, 0.056)], [0.013, 0.012, 0.010, 0.008, 0.004], 8, 4), "silver", "gilt", lift=-0.04)
    # Duvarda kar tanesi
    z0 = -0.060
    for k in range(6):
        a = tau * k / 6
        turn = lambda shape: placed(shape, (0, 0, z0), (0, a, 0))
        p.add(turn(plate(line((0, 0.0), (0, 0.176), 0.030, 0.018), 0.024, 0.006, (0, -0.0006 * k, 0))), "silver", "gilt", lift=0.06)
        for s in (1, -1):
            for far, long in ((0.078, 0.060), (0.124, 0.042)):
                p.add(turn(plate(line((0, far), (s * long * 0.80, far + long * 0.62), 0.017, 0.010), 0.019, 0.004, (0, -0.0024 - 0.0006 * k - 0.0004 * s, 0))), "silver", "gilt", lift=0.0)
    p.add(placed(turned([(0.0, 0.0), (0.050, 0.0), (0.052, 0.020), (0.034, 0.038), (0.0, 0.042)], 6), (0, -0.0045, z0), (HALF, 0, 0)), "diamond", "jewel", lift=0.0)
    return _done(p)


# --- 8: oyuncak. Topacın üstünde yanar, kolu boncuk dizili ---
def torch_abacus():
    p = _start("abacus", 50)
    _plaque(p, circle(0.142, 28), "blue", "matte", z=-0.090, deep=0.020, edge=0.007, lift=0.06)
    _plaque(p, star(5, 0.118, 0.056), "yellow", "matte", z=-0.090, y=-0.002, deep=0.0300, edge=0.006, lift=0.0)
    for k in range(10):
        a = tau * (k + 0.5) / 10
        p.add(orb((0.0105, 0.0080, 0.0105), (sin(a) * 0.126, -0.0205, -0.090 + cos(a) * 0.126), 8, 5), "white", "glaze", lift=0.06)
    arm = [(0, -0.020, -0.090), (0, -0.110, -0.172), (0, -0.226, -0.160), (0, -0.284, -0.060), (0, OUT, 0.040), (0, OUT, 0.130)]
    p.add(wire(arm, 0.0120, 8, 5), "white", "glaze", lift=-0.06)
    way = curve(arm, 24)
    gone = [0.0]
    for a, b in zip(way, way[1:]):
        gone.append(gone[-1] + (b - a).length)
    beads = [("red", 0.034), ("yellow", 0.030), ("green", 0.034), ("blue", 0.030), ("orange", 0.034), ("pink", 0.030), ("red", 0.034), ("yellow", 0.030), ("blue", 0.026)]
    far = 0.066
    for color, r in beads:
        far += r * 0.80
        i = next(j for j, g in enumerate(gone) if g >= far)
        ahead = (way[min(i + 1, len(way) - 1)] - way[i - 1]).normalized()
        p.add(placed(turned([(0.011, -r * 0.80), (r * 0.72, -r * 0.62), (r, -r * 0.10), (r, r * 0.10), (r * 0.72, r * 0.62), (0.011, r * 0.80)], 13), tuple(way[i]), ahead.to_track_quat("Z", "Y").to_euler()), color, "glaze", lift=0.06)
        far += r * 0.80
    # Topaç: sivri ucu boncukların üstünde, gövdesi kuşak kuşak boyalı
    rows = [(0.0, 0.128), (0.014, 0.140), (0.018, 0.160), (0.052, 0.190), (0.096, 0.242), (0.126, 0.296), (0.140, 0.346), (0.138, 0.394), (0.124, 0.440)]
    for (a, b), color in zip(((0, 2), (2, 4), (4, 5), (5, 6), (6, 7), (7, 8)), ("gold_dark", "red", "yellow", "blue", "white", "red")):
        p.add(turned(rows[a:b + 1], 22, at(0)), color, "gilt" if a == 0 else "glaze", lift=0.24 if color == "yellow" else 0.10)
    p.add(turned([(0.124, 0.438), (0.136, 0.446), (0.138, 0.460), (0.124, 0.468), (0.110, 0.452), (0.0, 0.432)], 22, at(0)), "yellow", "glaze", lift=0.20)
    for z, r in ((0.242, 0.096), (0.296, 0.126), (0.346, 0.140), (0.394, 0.138)):
        p.add(ring(r, 0.0042, at(z), 22, tube_sides=4), "white", "glaze", lift=0.06)
    _coals(p, 0.428, 0.106)
    # Palyaço yakası: yedi sivri dil, uçlarında çıngırak
    for k in range(7):
        a = -HALF + tau * (k + 0.5) / 7
        out = Vector((cos(a), sin(a), 0))
        q = Vector(at(0.0)) + out * 0.126
        tongue = [q + Vector((0, 0, 0.456)), q + out * 0.030 + Vector((0, 0, 0.484)), q + out * 0.056 + Vector((0, 0, 0.470)), q + out * 0.064 + Vector((0, 0, 0.442))]
        p.add(wire(tongue, [0.026, 0.021, 0.014, 0.006], 9, 3, squash=0.55), "green" if k % 2 else "red", "matte", lift=0.06)
        p.add(orb(0.0150, tongue[-1] + Vector((0, 0, -0.010)), 10, 7), "gold", "gilt", lift=0.06)
    return _done(p)


# --- 9: simyacı. Kıskaçta fokurdayan iksir şişesi, alev ağzından çıkar ---
def torch_flasks():
    p = _start("flasks", 54)
    c, r = 0.160, 0.124
    ball = lambda k: (cos(k) * r, c + sin(k) * r)
    low = [(0.0, c - r)] + [ball(-HALF + 0.22 * j) for j in range(1, 9)]
    level = low[-1][1]
    p.add(turned(low + [(low[-1][0] * 0.55, level + 0.003), (0.0, level + 0.001)], 24, at(0)), "green", "jewel", tones=lambda v, t, way: 0.40 + 0.26 * t)
    p.add(ring(low[-1][0] - 0.002, 0.0055, at(level + 0.002), 24, tube_sides=5), "yellow", "jewel", lift=0.10)
    glass = [(low[-1][0] + 0.001, level + 0.006)] + [ball(-HALF + 0.22 * j) for j in range(9, 13)] + [(0.046, c + r * 0.965), (0.040, 0.310), (0.040, 0.414), (0.050, 0.440), (0.068, 0.454), (0.073, 0.465), (0.064, 0.474), (0.050, 0.465), (0.036, 0.446), (0.030, 0.430), (0.0, 0.426)]
    p.add(turned(glass, 24, at(0)), "diamond", "jewel", lift=-0.10)
    dice = random.Random(9)
    for k in range(11):   # fokurtular camın önünde parlar
        a, b = -HALF + dice.uniform(-1.3, 1.3), dice.uniform(-1.0, 0.16)
        size = dice.uniform(0.006, 0.014)
        q = Vector((cos(a) * cos(b), sin(a) * cos(b), sin(b))) * (r - size * 0.30)
        p.add(orb(size, Vector(at(c)) + q, 8, 6), "yellow" if k % 3 == 0 else "green", "jewel", lift=0.24)
    for k, z in enumerate((0.330, 0.344)):
        p.add(ring(0.0425, 0.0065, at(z), 16, (0.05 * (1 - 2 * k), 0, 0), 6), "cream", "matte", lift=0.0)
    p.add(placed(plate([(-0.028, -0.030), (0.028, -0.030), (0.028, 0.018), (0.0, 0.034), (-0.028, 0.018)], 0.005, 0.0015), (0.016, OUT - 0.050, 0.298), (-0.50, 0.14, 0)), "cream", "matte", lift=0.14)
    p.add(placed(slab([(x * 0.011, z * 0.011) for x, z in ((0, 1.1), (0.95, -0.7), (-0.95, -0.7))], 0.004), (0.014, OUT - 0.0560, 0.296), (-0.50, 0.14, 0)), "red", "matte", tones=tone(0.34, 0.0))
    # Kıskaç: duvardaki çubuktan iki kol, şişenin belinde ve boynunda
    _plaque(p, _mirrored([(0, 0.190), (0.040, 0.176), (0.052, 0.140), (0.052, -0.140), (0.040, -0.176), (0, -0.190)]), "wood_dark", "matte", z=0.060, deep=0.022, lift=0.08)
    p.add(tube([(0, -0.048, -0.150), (0, -0.048, 0.290)], 0.0135, 10), "iron", "gilt", lift=0.16)
    for z in (-0.096, 0.216):
        p.add(tube([(0, -0.010, z), (0, -0.050, z)], 0.0120, 8), "iron", "gilt", lift=0.06)
        p.add(orb((0.018, 0.018, 0.015), (0, -0.050, z), 10, 7), "gold_dark", "gilt", lift=0.06)
    for s in (-1, 1):
        p.add(orb(0.0190, (0, -0.048, 0.072 + s * 0.220 - 0.002), 10, 7), "gold", "gilt", lift=0.06)
    p.add(tube([(0, -0.050, 0.362), (0, OUT + 0.050, 0.362)], 0.0100, 8), "gold_dark", "gilt", lift=0.04)
    p.add(tube([(0, -0.048, 0.286), (0, -0.048, 0.372)], 0.0135, 10), "iron", "gilt", lift=0.16)
    p.add(ring(0.0500, 0.0095, at(0.362), 18, tube_sides=7), "gold_dark", "gilt", lift=0.06)
    p.add(wire([(0, -0.050, -0.040), (0, -0.110, -0.050), (0, OUT + 0.116, 0.050)], [0.013, 0.012, 0.011], 9, 4), "gold_dark", "gilt", lift=0.04)
    for a in (HALF, HALF + tau / 3, HALF - tau / 3):   # şişeyi alttan tutan üç pençe
        claw = [Vector((0, OUT + 0.0, c - r - 0.030))]
        claw += [Vector((cos(a) * cos(b), sin(a) * cos(b), sin(b))) * (r + 0.008) + Vector(at(c)) for b in (-1.10, -0.66, -0.20)]
        p.add(wire(claw, [0.013, 0.012, 0.011, 0.008], 8, 4), "gold_dark", "gilt", lift=0.04)
        p.add(orb(0.0130, claw[-1], 9, 6), "gold", "gilt", lift=0.10)
    p.add(turned([(0.0, -0.046), (0.012, -0.040), (0.020, -0.022), (0.014, -0.004), (0.026, 0.008), (0.0, 0.016)], 12, at(0)), "gold", "gilt", lift=0.06)
    # Kıvrılan bakır boru, damıtma kabına iner
    coil = [Vector((0.082 + 0.026 * cos(tau * t * 4), -0.086 + 0.026 * sin(tau * t * 4), 0.130 - 0.190 * t)) for t in (k / 44 for k in range(45))]
    p.add(tube([Vector((0.040, -0.050, 0.196)), Vector((0.092, -0.060, 0.180))] + coil + [Vector((0.100, -0.086, -0.090)), Vector((0.090, -0.086, -0.120))], 0.0072, 7), "copper", "gilt", lift=0.16)
    p.add(tube([(0, -0.050, 0.216), (0.042, -0.050, 0.196)], 0.0080, 7), "copper", "gilt", lift=0.10)
    jar = (0.090, -0.086, 0)
    p.add(turned([(0.0, -0.216), (0.030, -0.214), (0.036, -0.200), (0.036, -0.160), (0.0, -0.158)], 14, jar), "purple", "jewel", tones=tone(0.50, 0.10))
    p.add(turned([(0.0362, -0.156), (0.036, -0.146), (0.022, -0.130), (0.020, -0.116), (0.025, -0.110), (0.020, -0.106), (0.0, -0.108)], 14, jar), "diamond", "jewel", lift=-0.06)
    p.add(box((0.096, 0.100, 0.012), (0.082, -0.056, -0.223), 0.004), "wood", "matte", lift=0.0)
    p.add(tube([(0.0, -0.010, -0.160), (0.060, -0.060, -0.224)], 0.0085, 7), "iron", "gilt", lift=0.06)
    return _done(p)


# --- 10: ejderha. Başını kaldırmış, alevi kendi üfler ---
def torch_flames():
    p = _start("flames", 50)
    neck = [(0, -0.064, -0.120), (0, -0.120, -0.186), (0, -0.220, -0.160), (0, -0.262, -0.010), (0, -0.222, 0.150), (0, -0.206, 0.262)]
    upper = [(0, -0.186, 0.282), (0, -0.160, 0.392), (0, -0.158, 0.492), (0, -0.168, 0.554)]
    blobs = [wire(neck, [0.086, 0.078, 0.066, 0.058, 0.062, 0.070], 12, 4), orb((0.086, 0.072, 0.074), (0, -0.200, 0.288), 14, 9), wire(upper, [0.074, 0.062, 0.050, 0.038], 12, 3, squash=0.86)]
    for s in (1, -1):
        blobs += [orb((0.022, 0.024, 0.022), (s * 0.026, -0.148, 0.558), 8, 6), orb((0.034, 0.036, 0.040), (s * 0.066, -0.170, 0.352), 10, 7)]
    skin = melted(blobs, 0.0118, 1050)
    p.add(skin, "red_dark", "matte", tones=lambda v, t, way: 0.22 + 0.32 * t)
    jaw = melted([wire([(0, -0.214, 0.258), (0, -0.300, 0.298), (0, -0.372, 0.362), (0, -0.402, 0.432)], [0.060, 0.060, 0.050, 0.032], 12, 3, squash=0.60)], 0.0115, 260)
    p.add(jaw, "red_dark", "matte", tones=lambda v, t, way: 0.24 + 0.30 * t)
    # Ağzının içi: dil ve boğaz
    p.add(orb((0.056, 0.058, 0.068), (0, -0.270, 0.392), 12, 8), "black", "matte", tones=tone(0.16, 0.0))
    p.add(wire([(0, -0.290, 0.352), (0, -0.342, 0.392), (0, -0.368, 0.454)], [0.030, 0.026, 0.010], 9, 3, squash=0.45), "red", "matte", lift=0.10)
    for s in (1, -1):
        for k in range(4):   # dişler
            q = Vector((s * (0.050 - 0.006 * k), -0.306 - 0.027 * k, 0.344 + 0.030 * k))
            p.add(wire([q, q + Vector((s * 0.002, 0.022, 0.020)), q + Vector((0, 0.036, 0.036 + 0.004 * (k == 3)))], [0.0125, 0.0090, 0.0015], 7, 2), "white", "glaze", lift=0.12)
            q = Vector((s * (0.050 - 0.005 * k), -0.202 - 0.001 * k, 0.398 + 0.040 * k))
            p.add(wire([q, q + Vector((s * 0.002, -0.019, -0.006)), q + Vector((0, -0.032, -0.018))], [0.0120, 0.0085, 0.0015], 7, 2), "white", "glaze", lift=0.12)
        eye = Vector((s * 0.096, -0.206, 0.350))
        p.add(orb(0.0280, eye, 12, 8), "yellow", "glaze", tones=tone(0.56, 0.10))
        p.add(placed(orb((0.0065, 0.0060, 0.0190), (0, 0, 0), 8, 6), eye + Vector((s * 0.0110, -0.0235, -0.006))), "black", "glaze", tones=tone(0.12, 0.0))
        p.add(wire([(s * 0.056, -0.226, 0.386), (s * 0.096, -0.214, 0.384), (s * 0.116, -0.160, 0.366)], [0.010, 0.018, 0.009], 8, 3), "red_dark", "matte", lift=-0.06)
        p.add(wire([(s * 0.062, -0.130, 0.332), (s * 0.118, -0.082, 0.380), (s * 0.172, -0.066, 0.446), (s * 0.190, -0.084, 0.518), (s * 0.166, -0.104, 0.582)], [0.034, 0.030, 0.024, 0.015, 0.003], 9, 4), "gold_dark", "gilt", lift=0.06)
        for k in range(3):   # yüzgeç kulak
            p.add(placed(leaf(0.116 - 0.020 * k, 0.056, 0.011, bend=0.008, ribs=3), (s * 0.076, -0.150 + 0.012 * k, 0.294 - 0.026 * k), (0.10, s * (1.26 + 0.36 * k), 0)), "orange", "matte", lift=0.04 - 0.05 * k)
        p.add(orb((0.0080, 0.0095, 0.0080), (s * 0.026, -0.166, 0.570), 7, 5), "black", "matte", tones=tone(0.14, 0.0))
    for k in range(6):   # karnının halkaları
        t = k / 5
        way = curve(neck, 6)
        q = way[10 + 3 * k]
        ahead = (way[11 + 3 * k] - way[9 + 3 * k]).normalized()
        front = Vector((1, 0, 0)).cross(ahead)
        r = (0.0800, 0.0740, 0.0690, 0.0655, 0.0620, 0.0615)[k]
        p.add(tube([q + Vector((1, 0, 0)) * sin(b) * r + front * cos(b) * r for b in ((j - 3) * 0.34 for j in range(7))], [0.004, 0.010, 0.0125, 0.0130, 0.0125, 0.010, 0.004], 7, 0.7), "gold_dark", "gilt", lift=0.06)
    # Duvarda alev biçimli demir levha
    fire = _mirrored([(0, 0.196), (0.032, 0.130), (0.064, 0.168), (0.084, 0.086), (0.128, 0.098), (0.118, 0.010), (0.146, -0.034), (0.112, -0.086), (0.074, -0.132), (0, -0.160)])
    _plaque(p, fire, "iron", z=-0.112, deep=0.020, edge=0.006, lift=-0.16)
    _plaque(p, [(x * 0.76, z * 0.76) for x, z in fire], "gold_dark", z=-0.116, y=-0.002, deep=0.024, edge=0.005, lift=0.06)
    return _done(p)


KINDS = ("cat", "goose", "gears", "bat", "lyre", "helm", "frost", "abacus", "flasks", "flames")
CATALOG = {"props": {f"torch_{kind}": globals()[f"torch_{kind}"] for kind in KINDS}}
