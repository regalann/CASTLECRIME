"""Saklanılan sandığın süsleri: her şatonunki kendinindir (visuals/rooms/hiding_looks.gd). chest_* gövdenin önü ile
ayakları, lid_* kapağın üstüdür; kapağınki menteşesiyle birlikte döner. Sandığın kendisi hideaways.hide_chest'tir.

Ölçüler sandığın kendi yerindedir: önü -Y, tahtası y = -0,42. Kilit |x| < 0,10'da, demir kuşaklar x = 0,43'tedir. İçerideki
kapağın altından x = 0,36'dan bakar: kapağın önünden, z = 0,70 ile 0,82 arasına hiçbir şey sarkmaz.
"""
import random
from math import atan2, cos, pi, sin, tau

from clockworks import circle, plate
from doorcases import Open, lid
from gilding import HALF, Piece, Vector, box, curve, finish, leaf, melted, orb, placed, ring, slab, tube, turned, wire
from hide_crowns import _mirrored, _plait, _smooth, _toes
from hideaways import CHEST
from railings import tone
from room_doors import _heart, line, moved, paw, star
from talking_doors import Skin
from wells import _cog, _put

W, D, H = CHEST
FRONT = -D / 2 - 0.001
AT = (0.248, 0.335)   # öndeki boş tahtanın ortası


def _plaque(p, outline, x, z, color, kind="matte", deep=0.016, edge=0.006, size=1.0, **more):
    """Ön tahtaya çakılmış kabartma."""
    _put(p, Open(placed(tuple(lid(moved(outline, 0, 0, size), deep, edge)), (x, FRONT, z))), color, kind, **more)


def _on_lid(shape, x, t, out=0.0, turn=0.0):
    """Şekli kapağın sırtına oturtur: +Z'si kapaktan dışarı, -Y'si öne iner. t: 0 arka kenar, 0,5 tepe, 1 ön kenar."""
    a = pi * t
    way = Vector((0, cos(a) / (D / 2), sin(a) / 0.255)).normalized()
    at = Vector((x, cos(a) * D / 2, H + 0.006 + sin(a) * 0.255)) + way * out
    return placed(placed(shape, rot=(0, 0, turn)), at, (atan2(-way.y, way.z), 0, 0))


def _body(name):
    return Piece(f"chest_{name}", smooth=48)


def _lid(name):
    return Piece(f"lid_{name}", (0, D / 2 - 0.01, H), smooth=48)


def _feet(p, make):
    """Öndeki iki köşeye ayak; başlangıcı köşenin yerdeki ucudur."""
    for s in (1, -1):
        make(s, lambda x, y, z: (s * (W / 2 - 0.050 + x), -D / 2 + 0.008 + y, z))


def _done(p):
    return finish([p], reach=0.16)


# --- 1: kedi. Kilit burnudur: iki yanında bıyık, kapakta uykulu gözler ve kulaklar ---
def chest_cat():
    p = _body("cat")
    for s in (1, -1):
        for z, drop in ((0.632, 0.022), (0.596, 0.0), (0.560, -0.022)):
            p.add(wire([(s * 0.108, FRONT - 0.020, z), (s * 0.220, FRONT - 0.040, z + drop * 0.5), (s * 0.350, FRONT - 0.030, z + drop * 1.5)], [0.0095, 0.0080, 0.0035], 6, 2), "white", "matte", lift=0.04)
        for outline in paw(0, 0, 0.100):
            _plaque(p, outline, s * AT[0], 0.300, "cream", deep=0.012, edge=0.004, tones=tone(0.56, 0.10))
    _feet(p, lambda s, at: _toes(p, s, at, "cream", size=0.95))
    return _done(p)


def lid_cat():
    p = _lid("cat")
    for s in (1, -1):
        ear = _smooth([(s * 0.150, 0.0), (s * 0.190, 0.090), (s * 0.270, 0.172), (s * 0.318, 0.100), (s * 0.352, 0.0)], 3, False)
        p.add(plate(ear, 0.060, 0.010, (0, -0.030, 0.972), (0.10, 0, 0), centre=(s * 0.256, 0.060)), "wood", "matte", lift=0.04)
        inner = _smooth([(s * 0.190, 0.032), (s * 0.214, 0.086), (s * 0.266, 0.138), (s * 0.296, 0.090), (s * 0.314, 0.032)], 2)
        _put(p, Open(placed(tuple(lid(inner, 0.010, 0.005)), (0, -0.0905, 0.972), (0.10, 0, 0))), "pink", "matte", lift=0.0)
        eye = [(-0.066, 0.022), (-0.024, -0.010), (0.024, -0.010), (0.066, 0.022)]
        flat = lambda x, y, out=0.0: _on_lid(([Vector((0, y, out))], []), s * 0.245 + x, 0.790, 0.016)[0][0]
        p.add(tube([flat(v.x, v.z) for v in curve([(x, 0, z) for x, z in eye], 3)], [0.006, 0.008, 0.010, 0.012, 0.012, 0.012, 0.010, 0.008, 0.006, 0.005][:10], 7), "black", "glaze", lift=-0.06)
        for x in (-0.034, 0.0, 0.034):
            p.add(tube([flat(x, -0.008), flat(x * 1.5, -0.044, 0.006)], [0.006, 0.0025], 5), "black", "glaze", lift=-0.06)
    return _done(p)


# --- 2: kaz. Önünde atkılı iki kaz, kapağında papatya zinciri ---
GOOSE = [(-0.118, 0.020), (-0.150, 0.066), (-0.090, 0.058), (-0.020, 0.052), (0.034, 0.058), (0.050, 0.110), (0.046, 0.160), (0.066, 0.196), (0.104, 0.194), (0.118, 0.164), (0.104, 0.136),
         (0.096, 0.080), (0.096, 0.006), (0.052, -0.050), (-0.010, -0.066), (-0.076, -0.040)]


def chest_goose():
    p = _body("goose")
    for s in (1, -1):   # ikisi de kilide yürür
        face = lambda points: [(-s * x, z) for x, z in points]
        x, z = s * AT[0], 0.290
        _plaque(p, _smooth(face(GOOSE), 2), x, z, "white", deep=0.022, edge=0.010, tones=lambda v, t, way: 0.50 + 0.20 * way.z + 0.10 * t)
        _plaque(p, face([(0.114, 0.178), (0.158, 0.158), (0.112, 0.148)]), x, z, "orange", deep=0.017, edge=0.004, tones=tone(0.50, 0.10))
        for k in (-0.030, 0.030):
            _plaque(p, face([(k - 0.006, -0.056), (k - 0.004, -0.098), (k - 0.016, -0.118), (k + 0.036, -0.118), (k + 0.008, -0.096), (k + 0.008, -0.056)]), x, z, "orange", deep=0.012, edge=0.003, tones=tone(0.46, 0.10))
        _plaque(p, face([(0.040, 0.104), (0.102, 0.096), (0.104, 0.122), (0.044, 0.130)]), x, z, "blue", deep=0.030, edge=0.006, tones=tone(0.48, 0.16))
        _plaque(p, face([(0.046, 0.112), (0.030, 0.050), (0.006, 0.060), (0.030, 0.122)]), x, z, "blue", deep=0.029, edge=0.006, tones=tone(0.42, 0.16))
        _plaque(p, _smooth(face([(-0.100, 0.030), (-0.020, 0.036), (0.040, 0.014), (0.006, -0.022), (-0.050, -0.016)]), 2), x, z, "white", deep=0.030, edge=0.008, tones=tone(0.62, 0.12))
        p.add(orb((0.008, 0.005, 0.009), (x - s * 0.090, FRONT - 0.022, z + 0.172), 8, 5), "black", "glaze", tones=tone(0.16, 0.0))

    def web(s, at):
        rim = [(-0.034, 0.0), (-0.080, -0.082), (-0.042, -0.074), (0.0, -0.104), (0.042, -0.074), (0.080, -0.082), (0.034, 0.0)]
        p.add(placed(slab(rim, 0.024), at(0, 0.0, 0.014), (-HALF, 0, 0)), "orange", "matte", lift=-0.04)
        for k in (-1, 0, 1):
            p.add(wire([at(0, 0.0, 0.044), at(k * 0.074, -0.082 - 0.020 * (k == 0), 0.020)], [0.022, 0.011], 6, 1), "orange", "matte", lift=0.08)
        p.add(wire([at(0, 0.010, 0.120), at(0, -0.004, 0.030)], [0.022, 0.026], 8, 1), "orange", "matte", lift=0.02)
    _feet(p, web)
    return _done(p)


def _daisy(p, x, t, r, petals=8, turn=0.0, white="white"):
    for k in range(petals):
        a = tau * k / petals + turn
        p.add(_on_lid(placed(orb((r * 0.25, r * 0.46, r * 0.11), (0, r * 0.62, 0), 7, 4), rot=(0.16, 0, a)), x, t, 0.018), white, "matte", tones=lambda v, tt, way: 0.56 + 0.16 * way.z)
    p.add(_on_lid(orb((r * 0.32, r * 0.32, r * 0.22), (0, 0, 0), 9, 5), x, t, 0.022), "yellow", "matte", lift=0.0)


def lid_goose():
    p, dice = _lid("goose"), random.Random(22)
    for s in (1, -1):
        spots = [(s * (0.110 + 0.090 * k), 0.640 + 0.085 * sin(pi * k / 3)) for k in range(4)]
        vine = [_on_lid(([Vector()], []), x, t, 0.014)[0][0] for x, t in [(s * 0.050, 0.620)] + spots + [(s * 0.382, 0.630)]]
        p.add(wire(vine, 0.0095, 6, 3), "green", "matte", lift=-0.10)
        for k, (x, t) in enumerate(spots):
            _daisy(p, x, t, 0.050 if k % 2 else 0.040, turn=dice.uniform(0, 1))
            for e in (1, -1):
                p.add(_on_lid(placed(leaf(0.078, 0.042, 0.008, ribs=3), rot=(HALF, 0, e * 1.0 + dice.uniform(-0.3, 0.3) + (0 if k % 2 else pi))), x, t, 0.012), "green", "matte", lift=0.0)
    return _done(p)


# --- 3: saat. Önünde iki gösterge, kapağında dişliler ve bakır boru ---
def chest_gears():
    p = _body("gears")
    for s, lean in ((1, 0.8), (-1, -0.5)):
        dial = (s * AT[0], FRONT + 0.004, 0.360)
        put = lambda shape, out: placed(placed(shape, (0, 0, out)), dial, (HALF, 0, 0))
        p.add(put(turned([(0.118, 0.0), (0.122, 0.010), (0.122, 0.026), (0.110, 0.036), (0.098, 0.034), (0.094, 0.022)], 24), 0), "gold", "gilt", lift=0.0)
        p.add(put(turned([(0.096, 0.0), (0, 0.0)], 20), 0.0235), "cream", "matte", tones=tone(0.66, 0.0))
        for a0, a1, color in ((-2.20, -0.50, "green"), (-0.44, 0.90, "yellow"), (0.96, 2.20, "ruby")):
            arc = [(sin(a0 + (a1 - a0) * k / 6), cos(a0 + (a1 - a0) * k / 6)) for k in range(7)]
            p.add(placed(slab([(x * 0.084, z * 0.084) for x, z in arc] + [(x * 0.062, z * 0.062) for x, z in arc[::-1]], 0.004), (dial[0], dial[1] - 0.0260, dial[2])), color, "matte", tones=tone(0.50, 0.0))
        p.add(placed(slab([(-0.009, -0.024), (0.009, -0.024), (0.003, 0.072), (-0.003, 0.072)], 0.005), (dial[0], dial[1] - 0.0315, dial[2]), (0, lean, 0)), "black", "matte", tones=tone(0.2, 0.0))
        p.add(put(orb((0.014, 0.014, 0.008), (0, 0, 0), 9, 5), 0.035), "gold", "gilt", lift=0.1)
        p.add(wire([(s * AT[0], FRONT - 0.012, 0.245), (s * AT[0], FRONT - 0.016, 0.150), (s * (AT[0] - 0.060), FRONT - 0.016, 0.105), (s * 0.060, FRONT - 0.016, 0.105), (0.0, FRONT - 0.016, 0.105)], 0.019, 10, 3), "copper", "gilt", lift=0.04)
        for at, turn in (((s * AT[0], FRONT - 0.013, 0.212), 0.0), ((s * 0.100, FRONT - 0.016, 0.105), HALF)):
            p.add(placed(turned([(0.019, -0.012), (0.028, -0.009), (0.028, 0.009), (0.019, 0.012)], 11), at, (0, turn, 0)), "gold", "gilt", lift=0.04)

    def foot(s, at):
        p.add(turned([(0.0, 0.0), (0.082, 0.0), (0.088, 0.012), (0.076, 0.028), (0.0, 0.030)], 14, at(0, -0.004, 0)), "gold", "gilt", lift=0.02)
        for k in range(5):
            a = -HALF + (k - 2) * 0.62
            p.add(orb(0.009, at(s * cos(a) * 0.066, -0.004 + sin(a) * 0.066, 0.030), 7, 4), "steel", "gilt", lift=0.10)
    _feet(p, foot)
    return _done(p)


def lid_gears():
    p = _lid("gears")
    for x, t, teeth, r, color, turn in ((0.165, 0.640, 11, 0.088, "gold_dark", 0.0), (0.308, 0.590, 8, 0.056, "copper", 0.24), (-0.205, 0.620, 12, 0.108, "copper", 0.1), (-0.345, 0.710, 7, 0.046, "gold_dark", 0.1)):
        # Çarkın yüzü öne bakar; kapağın sırtına yatırılır
        a = pi * t
        way = Vector((0, cos(a) / (D / 2), sin(a) / 0.255)).normalized()
        at = Vector((x, cos(a) * D / 2, H + 0.006 + sin(a) * 0.255)) + way * 0.028
        _cog(p, teeth, r, r * 0.24, 0.024, at, color, turn, 5 if r > 0.07 else 4, rot=(atan2(-way.y, way.z) - HALF, 0, 0))
    return _done(p)


# --- 4: yarasa. Önünde iki minik portre, kapağında kanat açmış yarasa ve mum dipleri ---
def chest_bat():
    p = _body("bat")
    for s in (1, -1):
        x, z = s * AT[0], 0.350
        oval = [(a * 0.100, b * 0.136) for a, b in circle(1.0, 22)]
        _plaque(p, oval, x, z, "gold_dark", "gilt", deep=0.030, edge=0.014, tones=tone(0.30, 0.40))
        _plaque(p, [(a * 0.76, b * 0.80) for a, b in oval], x, z, "amethyst", deep=0.032, edge=0.003, tones=tone(0.20, 0.06))
        bust = [(0.0, 0.066), (0.026, 0.058), (0.034, 0.030), (0.026, 0.000), (0.014, -0.014), (0.016, -0.030), (0.052, -0.050), (0.056, -0.078)]
        _plaque(p, _mirrored(bust), x, z - 0.004, "black", deep=0.036, edge=0.003, tones=tone(0.24, 0.0))
        if s > 0:   # silindir şapkalı bey, topuzlu hanım
            _plaque(p, _mirrored([(0.0, 0.108), (0.024, 0.106), (0.022, 0.068), (0.040, 0.066), (0.040, 0.058)]), x, z - 0.004, "black", deep=0.037, edge=0.002, tones=tone(0.26, 0.0))
        else:
            _plaque(p, circle(0.020, 12, (0, 0.076)), x, z - 0.004, "black", deep=0.037, edge=0.002, tones=tone(0.26, 0.0))
        for e in (1, -1):
            p.add(orb((0.0062, 0.004, 0.0062), (x + e * 0.012, FRONT - 0.037, z + 0.028), 7, 4), "amethyst", "flame", tones=tone(0.64, 0.0))
        p.add(orb((0.018, 0.012, 0.018), (x, FRONT - 0.028, z + 0.142), 9, 6), "gold", "gilt", lift=0.08)
    _feet(p, lambda s, at: _toes(p, s, at, "blue_dark", ("gold", "gilt"), size=0.95))
    return _done(p)


def lid_bat():
    p = _lid("bat")
    lay = lambda outline, out: [_on_lid(([Vector((0, 0, 0))], []), x, 0.745 - y * 0.92, out)[0][0] for x, y in outline]
    for s in (1, -1):
        rim = [(0.030, 0.070), (0.110, 0.150), (0.230, 0.190), (0.330, 0.140), (0.376, 0.020), (0.368, -0.090)]
        hem = [(0.344, -0.050), (0.318, -0.040), (0.292, -0.054), (0.268, -0.100), (0.242, -0.056), (0.216, -0.044), (0.190, -0.058), (0.164, -0.104), (0.138, -0.060), (0.112, -0.050), (0.030, -0.060)]
        wing = [(s * x, y) for x, y in _smooth(rim, 3, False) + hem]
        high = lay(wing, 0.030)
        low = lay(wing, 0.002)
        n = len(wing)
        middle = lay([(s * 0.200, 0.030)], 0.034)
        faces = [[i, (i + 1) % n, 2 * n] for i in range(n)] + [[n + i, n + (i + 1) % n, (i + 1) % n, i] for i in range(n)]
        if s > 0:
            faces = [f[::-1] for f in faces]
        _put(p, Open((high + low + middle, faces)), "amethyst", "matte", tones=lambda v, t, way: 0.26 + 0.20 * t)
        p.add(tube([v for v in lay([(s * x, y) for x, y in _smooth(rim, 3, False)], 0.034)], 0.0105, 6), "blue_dark", "matte", lift=0.10)
        for x, y in ((0.268, -0.098), (0.164, -0.102), (0.368, -0.088)):
            p.add(tube(lay([(s * 0.230, 0.186), (s * (0.230 + (x - 0.230) * 0.6), 0.050), (s * x, y)], 0.036), [0.010, 0.008, 0.004], 6), "blue_dark", "matte", lift=0.06)
    # Başı öne bakar, gövdesi kapağa yapışıktır
    c = Vector((0, -0.216, 1.016))
    q = lambda x, y, z: c + Vector((x, y, z))
    blobs = [orb((0.070, 0.058, 0.060), c, 12, 9), orb((0.032, 0.030, 0.022), q(0, -0.046, -0.018), 9, 6), _on_lid(orb((0.060, 0.100, 0.040), (0, 0, 0), 12, 8), 0, 0.740, 0.024)]
    for s in (1, -1):
        blobs.append(wire([q(s * 0.036, 0.006, 0.040), q(s * 0.070, 0.006, 0.090), q(s * 0.082, 0.004, 0.146)], [0.032, 0.027, 0.004], 9, 2, squash=0.6))
    skin = melted(blobs, 0.0105, 560)
    p.add(skin, "blue_dark", "matte", lift=0.02)
    face = Skin(skin)
    for s in (1, -1):
        p.add(wire([q(s * 0.052, -0.016, 0.060), q(s * 0.070, -0.016, 0.092), q(s * 0.077, -0.012, 0.120)], [0.014, 0.013, 0.002], 7, 2, squash=0.4), "pink", "matte", lift=-0.10)
        p.add(orb((0.0165, 0.010, 0.019), face.at(s * 0.030, c.z + 0.012, -0.003), 10, 7), "amethyst", "flame", tones=tone(0.54, 0.0))
        p.add(orb((0.0062, 0.005, 0.011), face.at(s * 0.030, c.z + 0.012, 0.008), 7, 5), "black", "glaze", tones=tone(0.14, 0.0))
        p.add(wire([face.at(s * 0.012, c.z - 0.028, 0.002), face.at(s * 0.012, c.z - 0.046, 0.008)], [0.0065, 0.001], 6, 1), "white", "glaze", lift=0.2)
    p.add(orb((0.013, 0.009, 0.009), face.at(0, c.z - 0.008, 0.001), 8, 5), "pink", "glaze", lift=-0.04)
    return _done(p)


# --- 5: opera. Önünde yaldız lirler, kapağında saçaklı kadife ---
def chest_lyre():
    p = _body("lyre")
    for s in (1, -1):
        x, z, y = s * AT[0], 0.300, FRONT - 0.014
        for e in (1, -1):
            p.add(wire([(x + e * 0.016, y, z - 0.084), (x + e * 0.082, y, z - 0.030), (x + e * 0.060, y, z + 0.060), (x + e * 0.050, y, z + 0.110), (x + e * 0.086, y, z + 0.140), (x + e * 0.098, y, z + 0.112)], [0.020, 0.018, 0.013, 0.011, 0.010, 0.012], 8, 3), "gold", "gilt", lift=0.06)
        p.add(tube([(x - 0.066, y, z + 0.100), (x + 0.066, y, z + 0.100)], 0.011, 7), "gold", "gilt", lift=0.08)
        for k in (-1, 0, 1):
            p.add(tube([(x + k * 0.022, y, z + 0.100), (x + k * 0.016, y, z - 0.060)], 0.0042, 5), "gold_dark", "gilt", lift=0.14)
        _plaque(p, [(a * 0.050, b * 0.026) for a, b in circle(1.0, 16)], x, z - 0.090, "gold_dark", "gilt", deep=0.024, edge=0.008, lift=0.02)
        p.add(orb((0.015, 0.011, 0.015), (x, FRONT - 0.026, z - 0.088), 9, 6), "ruby", "jewel", lift=0.0)

    def scroll(s, at):
        p.add(wire([at(0.0, 0.010, 0.130), at(0, -0.036, 0.096), at(0, -0.072, 0.050), at(0, -0.058, 0.016), at(0, -0.026, 0.020), at(0, -0.034, 0.042)], [0.036, 0.034, 0.030, 0.024, 0.018, 0.012], 9, 3), "gold", "gilt", lift=0.02)
    _feet(p, scroll)
    return _done(p)


def lid_lyre():
    p = _lid("lyre")
    for s in (1, -1):
        rows = []
        for j in range(12):
            t = 0.240 + 0.660 * j / 11
            row = []
            for i in range(13):
                u = i / 12
                x = s * (0.052 + 0.326 * u)
                fold = 0.5 + 0.5 * cos(u * tau * 3.0 + 1.1 * sin(t * 5))
                tt = t + (0.024 * sin(u * pi * 4) if j == 11 else 0.0)
                row.append(_on_lid(([Vector()], []), x, tt, 0.016 + 0.014 * fold)[0][0])
            rows.append(row)
        verts = [v for row in rows for v in row]
        faces = [[r * 13 + i, r * 13 + i + 1, (r + 1) * 13 + i + 1, (r + 1) * 13 + i][::-s] for r in range(11) for i in range(12)]
        edge = [i for i in range(13)] + [r * 13 + 12 for r in range(1, 12)] + [11 * 13 + i for i in range(11, -1, -1)] + [r * 13 for r in range(10, 0, -1)]
        base = len(verts)
        skirt = []
        for i in edge:
            v = verts[i]
            a = atan2((v.z - H - 0.006) / 0.255, v.y / (D / 2))
            skirt.append(Vector((v.x, cos(a) * D / 2, H + 0.006 + sin(a) * 0.255)))
        m = len(edge)
        faces += [[edge[k], base + k, base + (k + 1) % m, edge[(k + 1) % m]][::-s] for k in range(m)]
        _put(p, Open((verts + skirt, faces)), "red", "matte", lift=-0.06)
        p.add(tube([v + Vector((0, -0.004, 0.002)) for v in rows[-1]], 0.0095, 6), "gold", "gilt", lift=0.06)
        for i in (0, 3, 6, 9, 12):
            p.add(orb((0.014, 0.012, 0.014), rows[-1][i] + Vector((0, -0.008, 0)), 8, 5), "gold", "gilt", lift=0.08)
        gold_star = [(x * 0.070, z * 0.070) for x, z in star(5, 1.0, 0.45)]
        raised = placed(tuple(lid(gold_star, 0.010, 0.005)), rot=(-HALF, 0, 0))
        _put(p, Open(_on_lid(raised, s * 0.215, 0.640, 0.034)), "gold", "gilt", lift=0.06)
    return _done(p)


# --- 6: korsan. Önünde çapalar, kapağında halatlar ve kurukafa ---
def chest_helm():
    p = _body("helm")
    for s in (1, -1):
        x, z = s * AT[0], 0.330
        k = 0.36
        _plaque(p, line((0, -0.300 * k), (0, 0.300 * k), 0.075 * k, 0.060 * k), x, z, "iron", "gilt", deep=0.022, edge=0.006, lift=0.12)
        _plaque(p, line((-0.180 * k, 0.190 * k), (0.180 * k, 0.190 * k), 0.062 * k), x, z, "iron", "gilt", deep=0.026, edge=0.006, lift=0.12)
        bow = lambda r: [(sin(t) * r * k, (-0.010 - cos(t) * r) * k) for t in (-1.15 + 2.30 * i / 10 for i in range(11))]
        _plaque(p, bow(0.345) + bow(0.270)[::-1], x, z, "iron", "gilt", deep=0.024, edge=0.005, lift=0.10)
        for e in (1, -1):
            _plaque(p, [(e * a * k, b * k) for a, b in ((0.215, -0.100), (0.400, -0.170), (0.365, 0.050))][::e], x, z, "iron", "gilt", deep=0.028, edge=0.005, lift=0.14)
        p.add(ring(0.074 * k, 0.020 * k, (x, FRONT - 0.018, z + 0.375 * k), 14, (HALF, 0, 0), 6), "iron", "gilt", lift=0.14)
        p.add(wire([(x, FRONT - 0.030, z + 0.420 * k), (x + 0.050, FRONT - 0.016, z + 0.320 * k), (x + 0.020, FRONT - 0.036, z + 0.110 * k), (x - 0.036, FRONT - 0.034, z - 0.030 * k), (x + 0.020, FRONT - 0.034, z - 0.160 * k), (x + 0.050, FRONT - 0.014, z - 0.230 * k)], 0.0085, 6, 3), "cream", "matte", lift=0.0)

    def ball_foot(s, at):
        p.add(orb(0.056, at(0, -0.016, 0.054), 12, 8), "iron", "gilt", lift=-0.10)
        p.add(turned([(0.062, 0.0), (0.072, 0.006), (0.066, 0.026), (0.054, 0.030)], 12, at(0, -0.016, 0.0)), "wood", "matte", lift=0.04)
    _feet(p, ball_foot)
    return _done(p)


def _skull(p, at, k, turn=0.0):
    """Küçük kurukafa; `at` çenesinin altıdır, öne bakar."""
    put = lambda q: tuple(Vector(at) + Vector(q) * k)
    skin = melted([orb((0.132 * k, 0.110 * k, 0.118 * k), put((0, 0, 0.190)), 14, 10), orb((0.090 * k, 0.080 * k, 0.064 * k), put((0, -0.020, 0.080)), 12, 8)]
                  + [orb((0.040 * k, 0.034 * k, 0.032 * k), put((s * 0.084, -0.060, 0.130)), 9, 6) for s in (1, -1)], 0.0130 * k, 420)
    p.add(skin, "white", "matte", tones=lambda v, t, way: 0.34 + 0.40 * t)
    face = Skin(skin)
    x, y, z = at
    for s in (1, -1):
        p.add(face.patch(x + s * 0.054 * k, z + 0.172 * k, 0.037 * k, 0.040 * k, 0.003, n=14), "black", "matte", tones=tone(0.14, 0.0))
    p.add(placed(slab([(-0.016 * k, -0.016 * k), (0, 0.020 * k), (0.016 * k, -0.016 * k)], 0.012), face.at(x, z + 0.118 * k)), "black", "matte", tones=tone(0.14, 0.0))
    for i in range(4):
        p.add(placed(box((0.024 * k, 0.020 * k, 0.034 * k), (0, 0, 0), 0.004), face.at(x + (i - 1.5) * 0.030 * k, z + 0.050 * k, 0.001)), "gold" if i == 2 else "cream", "gilt" if i == 2 else "matte", lift=0.10)


def lid_helm():
    p = _lid("helm")
    for s in (1, -1):
        path = [_on_lid(([Vector()], []), s * (0.215 + 0.010 * sin(t * 9)), t, 0.018)[0][0] for t in (0.06, 0.2, 0.35, 0.5, 0.65, 0.8, 0.90)]
        _plait(p, path, 0.026, "cream", turns=7.0)
        at = _on_lid(([Vector()], []), s * 0.218, 0.895, 0.026)[0][0]
        p.add(melted([orb((0.040, 0.032, 0.034), at, 10, 7), orb((0.028, 0.028, 0.044), at + Vector((0.012, -0.006, -0.004)), 9, 6)], 0.0115, 130), "cream", "matte", lift=0.04)
    _skull(p, (0.0, -0.150, 0.978), 0.66)
    for s in (1, -1):   # altında çapraz kemik
        a, b = _on_lid(([Vector()], []), -s * 0.145, 0.540, 0.032)[0][0], _on_lid(([Vector()], []), s * 0.145, 0.770, 0.032 + 0.018 * (s > 0))[0][0]
        p.add(tube([a, a.lerp(b, 0.5) + Vector((0, 0, 0.012)), b], [0.019, 0.015, 0.019], 8), "cream", "matte", lift=0.0)
        way = (b - a).normalized()
        side = way.cross(Vector((0, -0.4, 1)).normalized())
        for end, out in ((a, -1), (b, 1)):
            for e in (1, -1):
                p.add(orb(0.025, end + way * out * 0.010 + side * e * 0.019, 8, 6), "cream", "matte", lift=0.06)
    return _done(p)


# --- 7: buz. Önünde kar taneleri, kapağında kar ve eldivenler ---
def _flake(p, x, z, r):
    arm = [(0.040, 0.100), (0.040, 0.420), (0.200, 0.560), (0.200, 0.700), (0.040, 0.580), (0.040, 0.900)]
    out = []
    for k in range(6):
        a = tau * k / 6
        out += [((u * cos(a) + w * sin(a)) * r, (w * cos(a) - u * sin(a)) * r) for u, w in [(-u, w) for u, w in arm] + [(0, 1.0)] + arm[::-1]]
    _plaque(p, out, x, z, "white", deep=0.016, edge=0.004, tones=tone(0.56, 0.16))
    p.add(turned([(0.016, 0), (0.014, 0.010), (0, 0.016)], 6, (x, FRONT - 0.014, z), (HALF, 0, 0)), "diamond", "glaze", lift=0.0)


WHITE = lambda v, t, way: 0.56 + 0.24 * max(way.z, 0.0) - 0.10 * max(-way.z, 0.0)


def chest_frost():
    p = _body("frost")
    for s in (1, -1):
        _flake(p, s * AT[0], 0.350, 0.128)
        _flake(p, s * (AT[0] - 0.080), 0.140, 0.052)
        p.add(melted([orb((0.120, 0.080, 0.050), (s * 0.560, -0.440, 0.016), 12, 7), orb((0.080, 0.050, 0.034), (s * 0.440, -0.450, 0.008), 10, 6), orb((0.070, 0.060, 0.064), (s * 0.640, -0.430, 0.030), 10, 6)], 0.0150, 260), "white", "matte", tones=WHITE)
    return _done(p)


def lid_frost():
    p, dice = _lid("frost"), random.Random(77)
    heap = []
    for k in range(9):
        x = -0.600 + 0.150 * k
        heap.append(_on_lid(orb((0.120, 0.150 + dice.uniform(-0.02, 0.03), 0.044), (0, 0, 0), 12, 7), x, 0.500, 0.010))
        heap.append(_on_lid(orb((dice.uniform(0.060, 0.090), dice.uniform(0.070, 0.110), 0.030), (0, 0, 0), 10, 6), x + dice.uniform(-0.03, 0.03), 0.640 + dice.uniform(0.0, 0.05), 0.010))
        heap.append(_on_lid(orb((dice.uniform(0.060, 0.090), dice.uniform(0.070, 0.100), 0.030), (0, 0, 0), 10, 6), x + dice.uniform(-0.03, 0.03), 0.360 - dice.uniform(0.0, 0.05), 0.010))
    p.add(melted(heap, 0.0180, 1700), "white", "matte", tones=WHITE)
    # Üstünde unutulmuş bir çift eldiven
    for s, x, turn in ((1, 0.300, 0.45), (-1, 0.155, -0.10)):
        skin = melted([orb((0.040, 0.066, 0.022), (0, 0.0, 0.0), 12, 7), orb((0.036, 0.040, 0.021), (0, -0.040, 0.0), 10, 6), orb((0.018, 0.034, 0.018), (s * 0.044, 0.010, 0.0), 9, 6)], 0.0100, 220)
        lay = lambda shape: _on_lid(placed(shape, rot=(0, 0, turn), scale=1.25), x, 0.640, 0.060)
        p.add(lay(skin), "red", "matte", lift=0.0)
        p.add(lay(box((0.076, 0.034, 0.042), (0, 0.072, 0.0), 0.012)), "cream", "matte", lift=0.04)
    return _done(p)


# --- 8: oyuncak. Önünde yıldızla kalp, kapağında kurma anahtarı, altında tekerlekler ---
def chest_abacus():
    p = _body("abacus")
    for s, shape, color, back in ((-1, [(x * 0.112, z * 0.112) for x, z in star(5, 1.0, 0.46)], "yellow", "sapphire"), (1, _heart(0.096), "ruby", "yellow")):
        x, z = s * AT[0], 0.345
        _plaque(p, circle(0.128, 24), x, z, back, "matte", deep=0.014, edge=0.006, tones=tone(0.46, 0.10))
        _plaque(p, shape, x, z - (0.004 if s < 0 else 0.0), color, "glaze", deep=0.030, edge=0.010, tones=tone(0.42, 0.24))
    for k, color in enumerate(("ruby", "yellow", "green", "sapphire", "orange", "green", "yellow")):
        p.add(placed(turned([(0.0, 0.010), (0.020, 0.009), (0.024, 0.004), (0.024, -0.004)], 12), (-0.315 + 0.105 * k, FRONT, 0.125), (HALF, 0, 0)), color, "glaze", lift=-0.14)

    def wheel(s, at):
        hub, turn = at(0.0, -0.030, 0.060), (HALF, 0, 0)
        p.add(placed(turned([(0.0, -0.020), (0.054, -0.020), (0.060, -0.014), (0.060, 0.014), (0.054, 0.020), (0.0, 0.020)], 18), hub, turn), "ruby", "matte", lift=-0.14)
        p.add(placed(turned([(0.028, 0.018), (0.028, 0.028), (0.018, 0.036), (0.0, 0.038)], 12), hub, turn), "yellow", "glaze", lift=0.06)
    _feet(p, wheel)
    return _done(p)


def lid_abacus():
    p = _lid("abacus")
    top = Vector((0, 0, H + 0.262))
    p.add(turned([(0.046, 0.0), (0.050, 0.008), (0.050, 0.018), (0.026, 0.026), (0.020, 0.030), (0.020, 0.076)], 14, top), "gold_dark", "gilt", lift=0.06)
    for s in (1, -1):
        p.add(placed(ring(0.056, 0.0185, (0, 0, 0), 18, (HALF, 0, 0), 8, (1.0, 0.86)), top + Vector((s * 0.068, 0, 0.100))), "gold", "gilt", lift=0.04)
    p.add(orb((0.026, 0.024, 0.026), top + Vector((0, 0, 0.100)), 12, 8), "gold", "gilt", lift=0.06)
    for s in (1, -1):   # kapağın sırtına dizili renkli küpler
        for k, color in enumerate(("sapphire", "yellow", "ruby") if s > 0 else ("green", "orange", "sapphire")):
            x = s * (0.130 + 0.100 * k)
            p.add(_on_lid(placed(box((0.078, 0.078, 0.046), (0, 0, 0.012), 0.008), rot=(0, 0, (0.10, -0.14, 0.06)[k])), x, 0.680, 0.014), color, "matte", lift=-0.14)
            sign = ([(a * 0.026, b * 0.026) for a, b in star(5, 1.0, 0.46)], _heart(0.024), circle(0.022, 12))[(k + (s > 0)) % 3]
            _put(p, Open(_on_lid(placed(tuple(lid(sign, 0.007, 0.003)), rot=(-HALF, 0, (0.10, -0.14, 0.06)[k])), x, 0.680, 0.048)), "white", "glaze", tones=tone(0.66, 0.0))
    return _done(p)


# --- 9: simyacı. Önünde ay ile göz, kapağında mantarlar ve sızan iksir ---
def chest_flasks():
    p = _body("flasks")
    x, z = -AT[0], 0.350
    for s in (1, -1):
        _plaque(p, circle(0.124, 24), s * AT[0], z, "amethyst", "matte", deep=0.014, edge=0.006, tones=tone(0.22, 0.08))
        p.add(ring(0.122, 0.0095, (s * AT[0], FRONT - 0.014, z), 24, (HALF, 0, 0), 6), "gold", "gilt", lift=0.04)
    moon = [(cos(t) * 0.088, sin(t) * 0.088) for t in (0.95 + (tau - 1.90) * k / 13 for k in range(14))]
    moon += [(0.0512 + cos(t) * 0.0716, sin(t) * 0.0716) for t in (pi + 1.56 - 3.12 * k / 8 for k in range(9))]
    p.add(slab([(x - 0.008 + a, z + b) for a, b in moon], 0.016, (0, FRONT - 0.018, 0)), "gold", "gilt", lift=0.0)
    _plaque(p, [(a * 0.030, b * 0.030) for a, b in star(5, 1.0, 0.42)], x + 0.046, z + 0.010, "gold", "gilt", deep=0.022, edge=0.003, lift=0.10)
    x = AT[0]   # her şeyi gören göz
    almond = _smooth([(-0.090, 0.0), (-0.046, 0.044), (0.0, 0.056), (0.046, 0.044), (0.090, 0.0), (0.046, -0.040), (0.0, -0.050), (-0.046, -0.040)], 2)
    _plaque(p, almond, x, z, "white", "glaze", deep=0.022, edge=0.008, tones=tone(0.62, 0.08))
    p.add(orb((0.034, 0.012, 0.034), (x, FRONT - 0.022, z), 14, 8), "green", "flame", tones=tone(0.42, 0.10))
    p.add(orb((0.011, 0.006, 0.026), (x, FRONT - 0.033, z), 9, 6), "black", "glaze", tones=tone(0.14, 0.0))
    for k in range(5):
        a = (k - 2) * 0.42
        _plaque(p, line((sin(a) * 0.076, cos(a) * 0.066), (sin(a) * 0.098, cos(a) * 0.088), 0.010), x, z, "gold", "gilt", deep=0.022, edge=0.003, lift=0.10)

    def hoof(s, at):
        p.add(wire([at(0, 0.010, 0.120), at(0, -0.030, 0.070), at(0, -0.016, 0.022), at(0, -0.040, 0.012)], [0.044, 0.040, 0.030, 0.040], 10, 3), "iron", "gilt", lift=-0.12)
        p.add(ring(0.039, 0.009, at(0, -0.018, 0.036), 12, tube_sides=5), "gold", "gilt", lift=0.0)
    _feet(p, hoof)
    return _done(p)


def _shroom(p, x, t, r, high, color, dots=4):
    at = _on_lid(([Vector()], []), x, t, -0.010)[0][0]
    p.add(wire([at, at + Vector((0.006, 0, high * 0.6)), at + Vector((0, 0, high))], [r * 0.34, r * 0.24, r * 0.28], 9, 2), "cream", "matte", lift=0.0)
    p.add(turned([(0.0, r * 0.78), (r * 0.48, r * 0.68), (r * 0.86, r * 0.36), (r, 0.0), (r * 0.90, -r * 0.12), (r * 0.30, -r * 0.02), (0.0, 0.0)], 16, at + Vector((0, 0, high - 0.006))), color, "matte", lift=0.02)
    for k in range(dots):
        a, e = -HALF + (k - (dots - 1) / 2) * 0.90, (0.60, 0.20)[k % 2]
        p.add(orb(r * 0.13, at + Vector((cos(a) * r * (0.90 - e * 0.4), sin(a) * r * (0.90 - e * 0.4), high - 0.010 + r * (0.30 + e * 0.5))), 8, 5), "cream", "matte", lift=0.14)


def lid_flasks():
    p = _lid("flasks")
    for x, t, r, high, color in ((0.250, 0.560, 0.082, 0.110, "ruby"), (0.150, 0.630, 0.050, 0.060, "amethyst"), (0.345, 0.640, 0.046, 0.056, "amethyst"), (-0.345, 0.560, 0.050, 0.070, "ruby")):
        _shroom(p, x, t, r, high, color)
    slime = [_on_lid(orb((0.150, 0.080, 0.022), (0, 0, 0), 14, 7), -0.215, 0.600, 0.004), _on_lid(orb((0.090, 0.110, 0.022), (0, 0, 0), 12, 6), -0.190, 0.540, 0.004)]
    for x, t1, r in ((-0.318, 0.770, 0.022), (-0.258, 0.860, 0.030), (-0.190, 0.800, 0.024), (-0.120, 0.890, 0.027)):
        slime.append(tube([_on_lid(([Vector()], []), x, t, 0.006)[0][0] for t in (0.600, 0.700, t1 - 0.06, t1)], [r * 1.3, r * 0.85, r * 0.66, r], 8))
    p.add(melted(slime, 0.0120, 760), "green", "flame", tones=lambda v, t, way: 0.34 + 0.12 * way.z + 0.10 * max(-way.y, 0.0))
    for x, t, r in ((-0.250, 0.660, 0.022), (-0.150, 0.640, 0.028), (-0.185, 0.700, 0.014)):
        p.add(_on_lid(orb((r, r, r * 0.7), (0, 0, 0), 9, 6), x, t, 0.024), "green", "flame", tones=tone(0.50, 0.10))
    return _done(p)


# --- 10: ejderha. Önünde alevler, kapağında boynuz, diken ve aralık gözler ---
FIRE = [(0.0, 0.0), (0.190, 0.030), (0.290, 0.150), (0.268, 0.270), (0.340, 0.430), (0.215, 0.372), (0.180, 0.530), (0.085, 0.480), (0.015, 0.780), (-0.080, 0.545), (-0.170, 0.620), (-0.195, 0.430), (-0.300, 0.400), (-0.262, 0.250), (-0.300, 0.120), (-0.180, 0.025)]


def chest_flames():
    p = _body("flames")
    for s in (1, -1):
        x, z = s * AT[0], 0.215
        face = lambda k, up: [(s * a * k, b * k + up) for a, b in FIRE]
        _plaque(p, face(0.370, 0.0), x, z, "gold", "gilt", deep=0.016, edge=0.005, tones=tone(0.30, 0.40))
        _plaque(p, face(0.270, 0.016), x, z, "orange", "matte", deep=0.021, edge=0.004, tones=tone(0.46, 0.14))
        _plaque(p, face(0.170, 0.032), x, z, "flame", "flame", deep=0.026, edge=0.003, tones=tone(0.40, 0.0))
    _feet(p, lambda s, at: _toes(p, s, at, "ruby", ("gold", "gilt"), size=0.98, lift=-0.06))
    return _done(p)


def lid_flames():
    p = _lid("flames")
    brow = []
    for s in (1, -1):
        brow += [_on_lid(orb((0.120, 0.080, 0.040), (0, 0, 0), 12, 8), s * 0.245, 0.730, 0.008), _on_lid(wire([(-0.100 * s, -0.040, 0.030), (0.0, 0.016, 0.054), (0.110 * s, 0.040, 0.030)], [0.022, 0.032, 0.014], 8, 3), s * 0.245, 0.740, 0.014)]
    for part in (brow[:2], brow[2:]):
        p.add(melted(part, 0.0125, 360), "ruby", "matte", lift=-0.10)
    for s in (1, -1):
        p.add(_on_lid(orb((0.046, 0.032, 0.030), (0, 0, 0), 12, 8), s * 0.245, 0.790, 0.022), "flame", "flame", tones=tone(0.38, 0.0))
        p.add(_on_lid(orb((0.010, 0.026, 0.008), (0, -0.004, 0.027), 8, 6), s * 0.245, 0.790, 0.022), "black", "glaze", tones=tone(0.12, 0.0))
        path = curve([(s * 0.250, 0.030, 0.985), (s * 0.300, 0.060, 1.060), (s * 0.350, 0.040, 1.120), (s * 0.350, -0.010, 1.176)], 5)
        radii = [0.046 * (1 - (k / (len(path) - 1)) ** 1.5) + 0.003 for k in range(len(path))]
        p.add(tube(path, [r * (1.10 if k % 3 == 0 else 0.94) for k, r in enumerate(radii)], 10), "gold_dark", "gilt", tones=lambda v, t, way: 0.34 + 0.40 * min(max((v.z - 1.00) / 0.18, 0.0), 1.0))
    for k in range(5):   # sırtındaki dikenler
        t = 0.34 + 0.085 * k
        high = 0.110 - 0.014 * abs(k - 2)
        p.add(_on_lid(turned([(0.032, 0.0), (0.022, high * 0.40), (0.0, high)], 7, squash=(0.6, 1)), 0, t, 0.012), "orange", "matte", lift=0.06)
    for s in (1, -1):   # pullar
        for j in range(3):
            for k in range(3 - j % 2):
                x = s * (0.160 + 0.085 * k + 0.042 * (j % 2))
                p.add(_on_lid(placed(leaf(0.086, 0.088, 0.014, ribs=2), rot=(HALF, 0, 0)), x, 0.360 + 0.080 * j, 0.012), "ruby", "matte", tones=tone(0.40, 0.14))
    return _done(p)


KINDS = ("cat", "goose", "gears", "bat", "lyre", "helm", "frost", "abacus", "flasks", "flames")
CATALOG = {"decor": {f"{part}_{kind}": globals()[f"{part}_{kind}"] for kind in KINDS for part in ("chest", "lid")}}
