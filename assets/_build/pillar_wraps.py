"""Salonun ortasında duran sütuna sarılanlar: tırmalama ipi, buhar boruları, balık ağı, atkı, naneli şeker şeridi, altın
ejderha ve üst katların kumaş asması.

Başlangıç sütununkiyle aynıdır, zemin z = 0'dır. Sütunun gövdesi 0,50 ile 3,27 m arasındadır, üstünden taşan taşlarla
birlikte 0,56 m'lik bir silindire sığar (stonework.py); süsler `SKIN`den başlar ve kaidenin 0,75 m'sini geçmez. Kırmızı
şerit şatonun halı rengine, mor şerit ip rengine boyanır (visuals/materials/dyed.gdshader).
"""
import random
from math import atan2, cos, hypot, pi, sin

from castle_kit import gear_shape
from clockworks import circle, plate
from gilding import HALF, Piece, Vector, finish, joined, leaf, orb, placed, ring, tube, turned, wire
from glyphs import writing
from hideaways import cloth, tassel
from joinery import heart
from music_room import domed, smooth_outline

TAU = 2 * pi
SKIN = 0.566       # m, sütunun en çok taşan taşının dışı


def _at(a, r, z):
    return Vector((cos(a) * r, sin(a) * r, z))


def _bent(shape, turn=0.0, out=0.0):
    """Önü -Y'ye bakan düz şekli sütuna sarar: x çevre boyunca gider, `turn` ön yüzden sola açıdır."""
    verts = []
    for v in shape[0]:
        a = turn - HALF + v[0] / SKIN
        verts.append(_at(a, SKIN + out - v[1], v[2]))
    return verts, shape[1]


def _band(profile, sides=48, wave=None):
    """Sütunu saran kuşak; (yarıçap, yükseklik) kapalı kesittir, içi görünmez."""
    return turned(profile, sides, wave=wave)


def _hoop(p, r, z, thick, color="gold", finish_="gilt", sides=40, **more):
    p.add(ring(r, thick, (0, 0, z), sides, tube_sides=6), color, finish_, **more)


def _even(value):
    return lambda v, t, w: value


# --- 1. Kedi şatosu: sütun koca bir tırmalama direği ---

def _cat_face(p, turn, z):
    """Keçeden uyuyan kedi başı."""
    head = smooth_outline([(-0.165, 0.02), (-0.172, 0.12), (-0.150, 0.235), (-0.070, 0.150), (0.070, 0.150), (0.150, 0.235), (0.172, 0.12), (0.165, 0.02), (0.100, -0.105), (0.0, -0.130), (-0.100, -0.105)], 3)
    put = lambda shape, out=0.0: _bent(placed(shape, (0, 0, z)), turn, out)
    p.add(put(domed([(x * 1.09, y * 1.09) for x, y in head], 0.020, 0.010, (0, 0.02)), 0.030), "purple", "matte", lift=-0.06)
    p.add(put(domed(head, 0.026, 0.022, (0, 0.02)), 0.040), "orange", "matte")
    for s in (-1, 1):
        p.add(put(domed([(s * 0.128 + x * 0.7, 0.165 + y * 0.7) for x, y in ((-0.034, -0.02), (0.030, -0.02), (s * 0.016, 0.052))], 0.006, 0.003, (s * 0.128, 0.165), (1.0, 0.7)), 0.074), "pink", "matte")
        p.add(put(wire([(s * 0.105, 0, 0.044), (s * 0.086, 0, 0.022), (s * 0.062, 0, 0.018), (s * 0.040, 0, 0.040)], 0.0062, 5, 3), 0.092), "black", "matte", lift=0.05)
        for k in (-1, 0, 1):
            p.add(put(wire([(s * 0.060, 0, -0.030 + 0.006 * k), (s * 0.140, -0.004, -0.028 + 0.026 * k), (s * 0.212, 0.010, -0.040 + 0.046 * k)], [0.0042, 0.0034, 0.0016], 4, 2), 0.088), "cream", "matte", lift=0.14)
    p.add(put(domed([(x, y - 0.050) for x, y in circle(0.062, 14, squash=0.72)], 0.012, 0.012, (0, -0.050)), 0.076), "cream", "matte", lift=0.04)
    p.add(put(domed([(0.018, -0.020), (-0.018, -0.020), (-0.010, -0.034), (0.0, -0.040), (0.010, -0.034)], 0.010, 0.006, (0, -0.028)), 0.090), "pink", "matte", lift=0.05)
    for s in (-1, 1):
        p.add(put(wire([(0, 0, -0.040), (s * 0.010, 0, -0.060), (s * 0.030, 0, -0.060)], 0.0042, 4, 3), 0.100), "black", "matte", lift=0.05)
    for x in (-0.045, 0.0, 0.045):  # alnındaki çizgiler
        p.add(put(domed(smooth_outline([(x - 0.010, 0.142), (x + 0.010, 0.142), (x * 0.8 + 0.004, 0.082), (x * 0.8 - 0.004, 0.082)], 2), 0.004, 0.002, (x, 0.11), (1.0, 0.7)), 0.090), "wood", "matte", lift=0.02)


def scratcher():
    p, dice = Piece("pillar_scratcher", smooth=50), random.Random(4)
    low, high, rows, sides = 0.640, 2.100, 27, 40
    step = (high - low) / rows
    tone = [dice.uniform(-0.07, 0.07) for _ in range(rows)]
    fat = [dice.uniform(0.0, 0.006) for _ in range(rows)]
    profile = []
    for k in range(rows):
        z = low + step * k
        profile += [(SKIN + 0.004, z), (SKIN + 0.024 + fat[k], z + step * 0.28), (SKIN + 0.024 + fat[k], z + step * 0.72)]
    profile.append((SKIN + 0.004, high))
    p.add(turned(profile, sides), "wood_light", "matte", tones=lambda v, t, w: 0.47 + tone[min(max(int((v.z - low) / step), 0), rows - 1)] + 5.0 * (hypot(v.x, v.y) - SKIN - 0.020) + 0.05 * sin(atan2(v.y, v.x) * 20 + v.z * 90))
    # Üstte ve altta keçe manşet, dikişli
    for z0, z1 in ((0.505, 0.665), (2.060, 2.300)):
        p.add(_band([(SKIN - 0.03, z0), (SKIN + 0.030, z0), (SKIN + 0.042, z0 + 0.016), (SKIN + 0.042, z1 - 0.016), (SKIN + 0.030, z1), (SKIN - 0.03, z1)]), "red", "matte", tones=lambda v, t, w: 0.42 + 0.06 * sin(v.x * 9) * sin(v.y * 8 + v.z * 5) + 0.10 * (abs(w.z) > 0.3))
        for z in (z0 + 0.030, z1 - 0.030):
            for k in range(36):
                a = TAU * k / 36
                p.add(tube([_at(a - 0.030, SKIN + 0.0425, z), _at(a + 0.030, SKIN + 0.0425, z)], 0.0055, 4), "purple", "matte", tones=_even(0.54))
    for k in range(10):  # manşetteki patiler
        a = TAU * (k + 0.5) / 10
        if min(abs((a - s + pi) % TAU - pi) for s in (0, pi)) < 0.5:
            continue
        pad = [domed([(x, y - 0.016) for x, y in circle(0.034, 10, squash=0.8)], 0.006, 0.004, (0, -0.016), (1.0, 0.7))]
        pad += [domed(circle(0.0135, 7, (x, y)), 0.006, 0.003, (x, y), (1.0, 0.6)) for x, y in ((-0.040, 0.018), (-0.015, 0.036), (0.015, 0.036), (0.040, 0.018))]
        p.add(_bent(placed(joined(pad), (0, 0, 2.178)), a, 0.040), "purple", "matte", tones=_even(0.56))
    _cat_face(p, 0.0, 2.235)
    _cat_face(p, pi, 2.235)
    # Pençe izleri ve kalkmış ipler
    for a, z in ((0.55, 1.62), (2.35, 1.20), (3.70, 1.70), (5.35, 1.34)):
        for k in range(4):
            x, lean = (k - 1.5) * 0.062, 0.018
            path = [(x + lean * 1.6, 0.004, z + 0.20 - 0.016 * abs(k - 1.5)), (x + lean, -0.004, z + 0.08), (x, -0.004, z - 0.06), (x - lean * 1.6, 0.006, z - 0.20 + 0.03 * abs(k - 1.5))]
            p.add(_bent(wire(path, [0.003, 0.0135, 0.0125, 0.003], 5, 4), a, 0.026), "wood_dark", "matte", lift=-0.10)
            for i in range(4):
                h, s = z + 0.14 - 0.085 * i - 0.02 * k, 1 if (i + k) % 2 else -1
                q = x + lean * (0.8 - 0.5 * i)
                p.add(_bent(wire([(q, 0, h), (q + s * 0.022, -0.026, h + 0.012), (q + s * 0.040, -0.038, h - 0.018)], [0.0065, 0.0060, 0.0030], 4, 2), a, 0.030), "wood_light", "matte", lift=0.14)
    # İpinden sallanan oyuncaklar: ponpon ve balık
    for a, drop in ((1.30, 1.42), (4.45, 1.58)):
        x, y, _ = _at(a, SKIN + 0.075, 0)
        p.add(tube([_at(a, SKIN + 0.045, 2.085), Vector((x, y, 2.02)), Vector((x, y, drop + 0.05))], 0.0055, 5), "cream", "matte")
        if a < 2:
            p.add(orb(0.062, (x, y, drop), 14, 9), "red", "matte", tones=lambda v, t, w: 0.46 + 0.10 * w.z + 0.10 * sin(v.x * 190) * sin(v.y * 170) * sin(v.z * 180))
            for i in range(26):
                way = Vector((dice.gauss(0, 1), dice.gauss(0, 1), dice.gauss(0, 1))).normalized()
                foot = Vector((x, y, drop)) + way * 0.055
                p.add(tube([foot, foot + way * 0.022], [0.007, 0.002], 4), "red", "matte", lift=0.10)
        else:
            fish = smooth_outline([(0.0, 0.085), (0.034, 0.050), (0.042, 0.0), (0.024, -0.050), (0.008, -0.072), (0.040, -0.115), (0.0, -0.100), (-0.040, -0.115), (-0.008, -0.072), (-0.024, -0.050), (-0.042, 0.0), (-0.034, 0.050)], 2)
            for s in (1, -1):
                p.add(placed(domed(fish, 0.006, 0.014, (0, -0.01)), (x, y, drop - 0.03), (0, 0, a + HALF * s)), "teal", "matte", lift=0.03)
                spot = placed(([Vector((0.0, -0.022, 0.048))], []), (x, y, drop - 0.03), (0, 0, a + HALF * s))[0][0]
                p.add(orb(0.0085, spot, 6, 4), "black", "glaze", lift=0.1)
    return finish([p], reach=0.10)


# --- 3. Saat kulesi: pirinç borular ---

def _dial(p, turn, z, r=0.135):
    put = lambda shape, out=0.0: placed(shape, _at(turn - HALF, SKIN + 0.090 + out, z), (0, 0, turn))
    p.add(put(turned([(0, -0.055), (r * 0.80, -0.055), (r * 1.02, -0.040), (r * 1.02, 0.020), (r * 0.92, 0.034), (r * 0.86, 0.020), (0, 0.020)], 26, rot=(HALF, 0, 0))), "gold", lift=0.04)
    p.add(put(plate(circle(r * 0.87, 26), 0.003, 0.001), 0.0205), "cream", "glaze", tones=_even(0.62))
    p.add(put(plate([(cos(a) * q, sin(a) * q) for a, q in [(-0.55 + 0.14 * k, r * 0.80) for k in range(8)] + [(0.43 - 0.14 * k, r * 0.62) for k in range(8)]], 0.002, 0.0005), 0.0240), "orange", "matte", tones=_even(0.46))
    for k in range(9):
        a = pi * 1.25 - pi * 1.5 * k / 8
        p.add(put(tube([(cos(a) * r * 0.62, 0, sin(a) * r * 0.62), (cos(a) * r * 0.78, 0, sin(a) * r * 0.78)], 0.0045 if k % 2 else 0.0065, 4), 0.0240), "black", "matte", tones=_even(0.42))
    p.add(put(placed(plate([(-0.010, -0.030), (0.010, -0.030), (0.003, r * 0.70), (-0.003, r * 0.70)], 0.005, 0.001), rot=(0, 0.75, 0)), 0.0290), "black", "matte", tones=_even(0.46))
    p.add(put(orb((0.017, 0.010, 0.017), (0, 0, 0), 9, 4), 0.034), "gold", lift=0.12)


def _joint(p, path_at, way, r):
    """Borunun bilezikli eki."""
    end = [Vector(path_at) - Vector(way) * 0.038, Vector(path_at) + Vector(way) * 0.038]
    p.add(tube(end, r * 1.32, 14), "gold", lift=0.05)
    p.add(tube([Vector(path_at) - Vector(way) * 0.012, Vector(path_at) + Vector(way) * 0.012], r * 1.55, 6), "gold_dark", lift=0.12)


def pipes():
    p = Piece("pillar_pipes", smooth=38)
    # Üç demir kuşak, perçinli
    for z in (0.800, 1.980, 3.080):
        p.add(_band([(SKIN - 0.03, z - 0.052), (SKIN + 0.008, z - 0.052), (SKIN + 0.016, z - 0.042), (SKIN + 0.016, z + 0.042), (SKIN + 0.008, z + 0.052), (SKIN - 0.03, z + 0.052)]), "iron", tones=lambda v, t, w: 0.46 + 0.05 * sin(v.x * 11) * sin(v.y * 9) + 0.18 * (abs(w.z) > 0.3))
        for k in range(16):
            p.add(orb(0.0150, _at(TAU * (k + 0.5) / 16, SKIN + 0.016, z), 7, 4), "gold", lift=0.10)
    # Borular: kaideden başlığa; biri yarı yolda sütunun çevresini dolanır
    r, far = 0.046, SKIN + 0.062
    def pipe(path, color, r):
        p.add(tube(path, r, 14), color, tones=lambda v, t, w: 0.40 + 0.24 * max(w.z, 0) + 0.10 * abs(w.x) + 0.05 * sin(v.z * 7 + v.x * 5))
    bend = 0.110
    def around(a0, a1, z, steps):
        return [_at(a0 + (a1 - a0) * k / steps, far, z) for k in range(steps + 1)]
    turn = bend / far
    a0, a1 = 0.30, 2.30
    corner = lambda a, z, s, up: [_at(a + s * turn * (1 - cos(HALF * k / 5)), far, z - up * bend * (1 - sin(HALF * k / 5))) for k in range(6)]
    first = [_at(a0, far, 0.36), _at(a0, far, 1.10)] + corner(a0, 1.310, 1, 1)
    last = corner(a1, 1.310, -1, -1)[::-1] + [_at(a1, far, 2.4), _at(a1, far, 3.52)]
    pipe(first + around(a0 + turn, a1 - turn, 1.310, 16)[1:-1] + last, "copper", r)
    for a, z in ((a0, 0.62), (a0, 1.12), (a1, 1.52), (a1, 2.60)):
        _joint(p, _at(a, far, z), (0, 0, 1), r)
    pipe([_at(3.45, far, 0.36), _at(3.45, far, 3.52)], "copper", r)
    pipe([_at(3.45 + 0.155, far - 0.018, 0.36), _at(3.45 + 0.155, far - 0.018, 3.52)], "gold", 0.028)
    for z in (0.62, 1.30, 2.60):
        _joint(p, _at(3.45, far, z), (0, 0, 1), r)
    for a, z in ((a0, 0.930), (a1, 2.230), (3.52, 1.640), (3.52, 2.850), (3.52, 0.960)):  # kelepçe
        p.add(_bent(placed(plate(smooth_outline([(-0.105, -0.020), (0.105, -0.020), (0.105, 0.020), (-0.105, 0.020)], 1), 0.114, 0.012), (0, 0, z)), a + HALF, 0.0), "iron", tones=lambda v, t, w: 0.46 + 0.14 * w.z)
    # Vana: kırmızı çarklı
    a, z = 1.30, 1.310
    hub = _at(a, far + 0.045, z)
    p.add(orb(0.070, _at(a, far, z), 14, 9), "gold", lift=0.03)
    p.add(placed(turned([(0.020, 0.0), (0.020, 0.062)], 9, rot=(HALF, 0, 0)), hub, (0, 0, a + HALF)), "gold_dark", lift=0.06)
    wheel = [ring(0.092, 0.0125, sides=22, rot=(HALF, 0, 0), tube_sides=6), orb((0.026, 0.018, 0.026), (0, 0, 0), 9, 5)]
    wheel += [tube([(0, 0, 0), (cos(TAU * k / 5 + 0.3) * 0.092, 0, sin(TAU * k / 5 + 0.3) * 0.092)], 0.0085, 5) for k in range(5)]
    p.add(placed(joined([(s[0], s[1]) for s in wheel]), _at(a, far + 0.100, z), (0, 0, a + HALF)), "red", "glaze", lift=0.02)
    _dial(p, 1.30 + HALF + 0.02, 1.690)
    p.add(tube([_at(1.32, far, 1.36), _at(1.32, far, 1.58)], 0.018, 8), "gold", lift=0.05)
    # Birbirine geçmiş iki dişli
    def cog(turn, z, teeth, radius, color, spin):
        put = lambda shape, out: placed(placed(shape, rot=(0, spin, 0)), _at(turn - HALF, SKIN + out, z), (0, 0, turn))
        p.add(put(plate(gear_shape(teeth, radius, 0.032), 0.034, 0.006), 0.026), color, lift=0.02)
        p.add(put(plate(circle(radius * 0.74, 24), 0.008, 0.003), 0.060), "gold_dark" if color == "gold" else "gold", lift=-0.02)
        for k in range(5):
            q = TAU * k / 5
            p.add(put(plate(circle(radius * 0.16, 9, (cos(q) * radius * 0.48, sin(q) * radius * 0.48)), 0.003, 0.001, centre=(cos(q) * radius * 0.48, sin(q) * radius * 0.48)), 0.0680), "black", "matte", tones=_even(0.36))
        p.add(put(orb((radius * 0.20, 0.020, radius * 0.20), (0, 0, 0), 10, 5), 0.068), color, lift=0.10)
    cog(5.35 + HALF, 2.480, 18, 0.260, "gold", 0.0)
    cog(5.35 + HALF - 0.52, 2.480 - 0.265, 10, 0.135, "copper", 0.30)
    p.add(placed(turned([(0.0, 0), (0.030, 0.0), (0.030, 0.030), (0.0, 0.030)], 8, rot=(HALF, 0, 0)), _at(5.35, SKIN - 0.005, 2.480), (0, 0, 5.35 + HALF)), "iron")
    # Düdük: tepesinden buhar çıkacakmış gibi
    x = _at(3.45, far + 0.075, 2.06)
    p.add(tube([_at(3.45, far, 1.98), _at(3.45, far + 0.06, 1.99), x], 0.016, 8), "gold", lift=0.05)
    p.add(turned([(0, 0.0), (0.024, 0.0), (0.030, 0.012), (0.030, 0.060), (0.018, 0.072), (0.018, 0.084), (0.032, 0.094), (0.032, 0.175), (0.022, 0.196), (0, 0.204)], 12, tuple(x)), "gold", lift=0.06)
    return finish([p], reach=0.12)


# --- 6. Korsan kalesi: halat, ağ, can simidi ---

def _rope_wrap(p, z, turns, r=0.030, start=0.0, color="cream"):
    n = 40
    last = int(turns * n)
    path = [_at(start + TAU * k / n, SKIN + r * 0.75 - r * 2.2 * max(1 - min(k, last - k) / 3, 0) ** 2, z + 2 * r * 0.98 * k / n) for k in range(last + 1)]
    p.add(tube(path, r, 7), color, "matte", tones=lambda v, t, w: 0.42 + 0.14 * w.z + 0.13 * sin(atan2(v.y, v.x) * 40 + (hypot(v.x, v.y) - SKIN) * 90 + v.z * 60))
    return path[-1]


def _star(r, arms=5, thin=0.42):
    return smooth_outline([(cos(HALF + pi * k / arms) * r * (1 if k % 2 == 0 else thin), sin(HALF + pi * k / arms) * r * (1 if k % 2 == 0 else thin)) for k in range(2 * arms)], 2)


def net():
    p, dice = Piece("pillar_net", smooth=50), random.Random(8)
    top, sag = 2.560, 0.95
    _rope_wrap(p, top, 4.4)
    _rope_wrap(p, 0.560, 3.2, start=1.0)
    _rope_wrap(p, 0.960, 1.0, 0.024, 2.0)
    # Ağ: iki yöne giden eğik ipler; alt kenarı dalga dalga
    foot = lambda a: 1.300 + 0.22 * cos(a * 3 + 0.6) + 0.08 * cos(a * 2)
    count, steps, swing = 22, 12, 1.15
    skin = lambda a, t: SKIN + 0.012 + 0.030 * sin(pi * min(t * 1.02, 1.0)) * (0.5 + 0.5 * sin(a * 3 - 0.8)) + 0.018 * t
    for s in (1, -1):
        for k in range(count):
            a0 = TAU * k / count
            path = []
            for i in range(steps + 1):
                t = i / steps
                a = a0 + s * swing * t
                z = top - (top - foot(a)) * t
                path.append(_at(a, skin(a, t) + (0.004 if s > 0 else 0.0), z))
            p.add(tube(path, 0.0072, 4), "wood_light", "matte", tones=lambda v, t, w: 0.40 + 0.14 * w.z + 0.04 * sin(v.z * 40))
    hem = [_at(TAU * k / 60, skin(TAU * k / 60, 1.0) + 0.004, foot(TAU * k / 60)) for k in range(60)]
    p.add(tube(hem, 0.0155, 6, closed=True), "cream", "matte", tones=lambda v, t, w: 0.44 + 0.14 * w.z + 0.10 * sin(atan2(v.y, v.x) * 60))
    for k in range(12):  # alt ipte mantar şamandıralar
        a = TAU * (k + 0.3) / 12
        slope = (foot(a + 0.05) - foot(a - 0.05)) / (0.1 * (SKIN + 0.05))
        at = _at(a, skin(a, 1.0) + 0.010, foot(a))
        p.add(placed(turned([(0, -0.052), (0.030, -0.050), (0.040, -0.030), (0.040, 0.030), (0.030, 0.050), (0, 0.052)], 10, rot=(0, HALF - atan2(slope, 1.0), 0)), at, (0, 0, a + HALF)), ("red_dark", "white", "orange")[k % 3], "matte", lift=0.04)
    # Ağa takılanlar
    for a, z, r, color, spin in ((0.15, 1.86, 0.115, "orange", 0.3), (2.62, 2.12, 0.085, "pink", 0.9), (3.75, 1.66, 0.105, "red_dark", 0.1), (5.75, 2.20, 0.070, "yellow", 0.6)):
        line = _star(r)
        line = [(x * cos(spin) - y * sin(spin), x * sin(spin) + y * cos(spin)) for x, y in line]
        p.add(_bent(placed(domed(line, 0.012, 0.020, (0, 0)), (0, 0, z)), a + HALF, 0.052), color, "matte", lift=0.04)
        for i in range(5):
            q = HALF + TAU * i / 5 + spin
            for f in (0.22, 0.46, 0.68):
                p.add(_bent(orb((0.0075, 0.005, 0.0075), (cos(q) * r * f, 0.002 - 0.014 * (1 - f), z + sin(q) * r * f), 6, 3), a + HALF, 0.080), "cream", "matte", lift=0.10)
    for a, z in ((1.02, 1.62), (4.70, 1.98)):  # tarak kabuğu
        fan = [(0.0, -0.070), (0.022, -0.062)] + [(sin(q) * 0.090, cos(q) * 0.090) for q in [1.75 - 3.5 * i / 14 for i in range(15)]] + [(-0.022, -0.062)]
        p.add(_bent(placed(domed(fan, 0.010, 0.022, (0, -0.02)), (0, 0, z)), a + HALF, 0.052), "pink", "glaze", tones=lambda v, t, w, a=a, z=z: 0.50 + 0.13 * cos(atan2(((atan2(v.y, v.x) - a + pi) % TAU - pi) * SKIN, v.z - z + 0.075) * 15))
    # Can simidi: halatın çivisine asılı
    turn, z = 4.05 + HALF - 2 * HALF, 1.830
    spot = _at(turn - HALF, SKIN + 0.082, z)
    sides = 40
    hoop = ring(0.190, 0.058, (0, 0, 0), sides, (HALF, 0, 0), 10)
    colors = [("orange", "white")[(i // 5) % 2] for i in range(sides) for _ in range(10)]
    p.add(placed((hoop[0], hoop[1]), spot, (0, 0, turn)), colors[:len(hoop[1])], "matte", tones=lambda v, t, w: 0.44 + 0.12 * w.z)
    for i in range(4):
        q = TAU * (i + 0.5) / 4
        p.add(placed(ring(0.066, 0.0085, (0, 0, 0), 14, (0, 0, 0), 5), tuple(spot + placed(([Vector((cos(q) * 0.190, 0, sin(q) * 0.190))], []), rot=(0, 0, turn))[0][0]), (0, -q, turn)), "wood_light", "matte", lift=0.05)
    p.add(tube([spot + Vector((0, 0, 0.245)), _at(turn - HALF, SKIN + 0.060, z + 0.36), _at(turn - HALF, SKIN + 0.050, top + 0.02)], 0.011, 6), "cream", "matte", lift=0.02)
    return finish([p], reach=0.10)


# --- 7. Buz şatosu: sütun üşümüş, atkı takmış ---

def _knit(p, a0, a1, z, wide, colors, rise=0.0, out=0.0, stitches=None):
    """Sütunu saran örgü: enine kabaran, boyuna yivli şerit."""
    long = abs(a1 - a0)
    n = int(long / TAU * 84)
    m = 6
    prof = [(0.0, -0.5), (0.030, -0.44), (0.044, -0.18), (0.044, 0.18), (0.030, 0.44), (0.0, 0.5)]
    verts, faces, dye = [], [], []
    for k in range(n + 1):
        t = k / n
        a = a0 + (a1 - a0) * t
        up = z + rise * t + 0.018 * sin(a * 2 + z * 5)
        rib = 0.007 * (k % 2)
        for q, h in prof:
            verts.append(_at(a, SKIN + out + q + rib * (q > 0.02), up + h * wide * (1 + 0.05 * sin(a * 3))))
    for k in range(n):
        for j in range(m - 1):
            f = [k * m + j, (k + 1) * m + j, (k + 1) * m + j + 1, k * m + j + 1]
            faces.append(f if a1 > a0 else f[::-1])
            dye.append(colors[(k // 6) % len(colors)])
    p.add((verts, faces), dye, "matte", tones=lambda v, t, w: 0.36 + 2.6 * (hypot(v.x, v.y) - SKIN - out) + 0.06 * w.z + 0.055 * cos(pi * round((atan2(v.y, v.x) - a0) * 84 / TAU)))


def _tail(p, turn, z0, long, wide, colors, sway, out):
    """Atkının sarkan ucu, saçaklı."""
    rows, n, m = [], int(long / 0.030), 9
    for k in range(n + 1):
        t = k / n
        off = sway * t * t
        rib = 0.006 * (k % 2)
        rows.append([(off + (i / (m - 1) - 0.5) * wide * (0.82 + 0.18 * t), -0.020 * sin(pi * i / (m - 1)) - 0.020 * sin(t * 3.0) - rib, z0 - long * t) for i in range(m)])
    shape = cloth(rows, (0, 0.022, 0))
    strip = [colors[(r // 5) % len(colors)] for r in range(n) for _ in range(2 * (m - 1))]
    strip += [colors[0]] * (len(shape[1]) - len(strip))
    p.add(_bent(shape, turn, out), strip, "matte", tones=lambda v, t, w: 0.42 + 0.10 * t + 0.05 * sin(v.z * 200))
    for i in range(9):
        x = sway + (i / 8 - 0.5) * wide * 0.94
        p.add(_bent(wire([(x, -0.008, z0 - long + 0.01), (x * 1.02 + 0.006 * (i % 2), -0.016, z0 - long - 0.045), (x * 1.05, -0.004, z0 - long - 0.095)], [0.0105, 0.0095, 0.0060], 5, 2), turn, out), colors[-1], "matte", lift=0.06)


def scarf():
    p, dice = Piece("pillar_scarf", smooth=60), random.Random(6)
    colors = ["red", "red", "purple", "blue", "purple"]
    _knit(p, 0.0, TAU * 1.03, 1.560, 0.270, colors, out=0.0)
    _knit(p, 0.4, TAU * 1.03 + 0.4, 1.780, 0.260, colors, out=0.020)
    # Düğüm ve iki uç
    knot = smooth_outline([(-0.120, -0.125), (0.105, -0.140), (0.135, 0.125), (-0.100, 0.140)], 4)
    _tail(p, 0.02, 1.660, 0.780, 0.230, colors, 0.085, 0.052)
    _tail(p, -0.10, 1.640, 0.560, 0.230, colors, -0.110, 0.084)
    p.add(_bent(placed(domed(knot, 0.060, 0.050, (0, 0)), (0, 0, 1.670)), 0.0, 0.040), "red", "matte", tones=lambda v, t, w: 0.42 + 0.14 * w.z + 0.07 * sin(v.z * 170) + 0.05 * sin(v.x * 160))
    # Kaidenin üstünde kar, başlığın altında sarkıtlar
    snow = lambda v, t, w: 0.60 + 0.16 * w.z
    p.add(turned([(0.520, 0.490), (0.600, 0.560), (0.660, 0.545), (0.712, 0.480), (0.728, 0.400), (0.724, 0.330), (0.700, 0.300), (0.560, 0.300)][::-1], 48, wave=lambda a, r, z, k: (r + 0.012 * sin(a * 5 + k), z + (0.030 * sin(a * 3 + 1) + 0.022 * sin(a * 7)) * (1 if 0 < k < 7 else 0) - (0.050 * max(sin(a * 9 + 0.5), 0) if k in (1, 2) else 0))), "white", "matte", tones=snow)
    p.add(turned([(0.540, 3.300), (0.590, 3.318), (0.628, 3.392), (0.650, 3.462), (0.640, 3.492), (0.560, 3.492)], 48, wave=lambda a, r, z, k: (r, z - 0.040 * max(sin(a * 8), 0) * (k in (0, 1)))), "white", "matte", tones=snow)
    for k in range(22):
        a = TAU * (k + dice.uniform(-0.3, 0.3)) / 22
        long, r = dice.uniform(0.12, 0.42) * (1.0 if k % 3 else 1.25), dice.uniform(0.022, 0.036)
        at = _at(a, 0.606, 3.345 + dice.uniform(-0.01, 0.03))
        p.add(turned([(0, -long), (r * 0.22, -long * 0.86), (r * 0.55, -long * 0.50), (r * 0.80, -long * 0.22), (r * 1.2, 0.0), (0, 0.02)], 7, tuple(at), wave=lambda a, q, z, i: (q * (1 + 0.10 * (i % 2)), z)), "blue", "glaze", tones=lambda v, t, w: 0.74 + 0.16 * w.z + 0.06 * w.x)
    # Atkıya iliştirilmiş örgü kalp ve üç kar tanesi
    p.add(_bent(placed(domed(heart(0.092), 0.018, 0.016, (0, 0)), (0, 0, 1.690)), pi, 0.062), "white", "matte", tones=lambda v, t, w: 0.52 + 0.10 * w.z + 0.05 * sin(v.z * 220))
    for a, z, r in ((1.15, 2.42, 0.125), (3.05, 2.70, 0.100), (5.05, 2.36, 0.115)):
        flake = []
        for i in range(6):
            q = TAU * i / 6
            tip = Vector((sin(q) * r, 0, cos(q) * r))
            flake.append(tube([(0, 0, 0), tip], 0.0095, 5))
            for f, s in ((0.55, 0.36), (0.80, 0.22)):
                for side in (1, -1):
                    way = q + side * 0.95
                    flake.append(tube([tip * f, tip * f + Vector((sin(way), 0, cos(way))) * r * s], 0.0075, 4))
        flake.append(orb((0.022, 0.014, 0.022), (0, 0, 0), 6, 4))
        p.add(_bent(placed(joined([(s[0], s[1]) for s in flake]), (0, 0, z)), a + HALF, 0.012), "white", "glaze", tones=lambda v, t, w: 0.62 + 0.10 * w.z)
    return finish([p], reach=0.12)


# --- 8. Oyuncak şato: naneli şeker direği, arkasında zürafalı boy cetveli ---

def candy():
    p, dice = Piece("pillar_candy", smooth=50), random.Random(2)
    low, high, turns, sides, rows = 0.515, 3.262, 1.75, 56, 34
    # Şeridi sütunu saran kılıfın yüzleri taşır: dört kırmızı, dört beyaz dilim yukarı doğru döner
    verts, faces, dye = [], [], []
    slant = TAU * turns / rows
    prof = lambda k: SKIN - 0.004 + 0.010 * min(min(k, rows - k) / 1.0, 1.0)
    for k in range(rows + 1):
        z = low + (high - low) * k / rows
        for i in range(sides):
            a = TAU * i / sides + slant * k
            near = min(i % 7, 7 - i % 7) / 3.5
            verts.append(_at(a, prof(k) + 0.010 * near ** 0.6, z))
    for k in range(rows):
        for i in range(sides):
            j = (i + 1) % sides
            faces.append([k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i])
            dye.append(("red", "white", "red_dark", "white")[(i // 7) % 4])
    p.add((verts, faces), dye, "glaze", tones=lambda v, t, w: 0.42 + 7.0 * (hypot(v.x, v.y) - SKIN))
    p.sided |= set(range(len(faces)))  # iki ucu açık kılıf: içi dışı kendiliğinden bulunamaz
    # Boy cetveli arkada (bayrak öndedir): çentikler yerden gerçek metredir
    back = pi
    wide = 0.230
    board = smooth_outline([(-wide, 0.640), (wide, 0.640), (wide + 0.012, 1.8), (wide, 3.040), (0.0, 3.120), (-wide, 3.040), (-wide - 0.012, 1.8)], 3)
    p.add(_bent(domed(board, 0.012, 0.004, (0, 1.88), (1.0, 0.95)), back, 0.022), "wood", "matte", lift=-0.02)
    face = [(x * 0.90, 1.88 + (z - 1.88) * 0.972) for x, z in board]
    p.add(_bent(domed(face, 0.005, 0.001, (0, 1.88), (1.0, 0.98)), back, 0.036), "cream", "matte", tones=_even(0.56))
    flat = lambda shape, color, tone, out=0.0435: p.add(_bent(shape, back, out), color, "matte", tones=_even(tone))
    for k in range(7, 31):
        z, main = k / 10, k % 5 == 0
        flat(plate([(-0.200, z - 0.004), (-0.200 + (0.085 if main else 0.045), z - 0.004), (-0.200 + (0.085 if main else 0.045), z + 0.004), (-0.200, z + 0.004)], 0.002, 0.0005, centre=(-0.17, z)), "black", 0.44)
        if k in (10, 20):
            for path, closed in writing(str(k // 10), 0.066):
                flat(tube([(-0.085 + x, 0, z + y) for x, y in path], 0.0068, 4, closed=closed), "red", 0.42, 0.0440)
    # Zürafa: gövdesi altta, boynu cetvel boyunca, başı tepede
    neck = smooth_outline([(0.010, 0.86), (0.185, 0.86), (0.190, 1.10), (0.135, 1.34), (0.115, 1.90), (0.112, 2.50), (0.020, 2.50), (0.016, 1.90), (0.004, 1.36), (-0.030, 1.10)], 3)
    p.add(_bent(domed(neck, 0.010, 0.012, (0.085, 1.6), (1.0, 0.86)), back, 0.040), "yellow", "matte", lift=0.0)
    for x, w in ((0.028, 0.036), (0.140, 0.036)):
        p.add(_bent(domed(smooth_outline([(x - w / 2, 0.700), (x + w / 2, 0.700), (x + w / 2, 0.90), (x - w / 2, 0.90)], 2), 0.010, 0.006, (x, 0.80)), back, 0.040), "yellow", "matte")
        p.add(_bent(domed(smooth_outline([(x - w * 0.62, 0.690), (x + w * 0.62, 0.690), (x + w * 0.55, 0.735), (x - w * 0.55, 0.735)], 2), 0.012, 0.006, (x, 0.71)), back, 0.044), "wood_dark", "matte")
    head = smooth_outline([(0.120, 2.50), (0.130, 2.62), (0.110, 2.70), (0.030, 2.71), (-0.040, 2.650), (-0.105, 2.590), (-0.120, 2.530), (-0.080, 2.495), (0.010, 2.500)], 3)
    p.add(_bent(domed(head, 0.014, 0.018, (0.01, 2.60)), back, 0.048), "yellow", "matte", lift=0.04)
    p.add(_bent(domed(smooth_outline([(-0.055, 2.590), (-0.108, 2.585), (-0.124, 2.530), (-0.082, 2.492), (-0.040, 2.510)], 3), 0.010, 0.010, (-0.08, 2.54)), back, 0.068), "cream", "matte", lift=0.06)
    for x in (0.060, 0.105):
        p.add(_bent(wire([(x, 0, 2.69), (x + 0.010, 0, 2.79)], 0.0095, 6, 2), back, 0.060), "yellow", "matte")
        p.add(_bent(orb(0.0185, (x + 0.010, 0, 2.800), 9, 6), back, 0.060), "wood_dark", "matte", lift=0.06)
    p.add(_bent(placed(domed(smooth_outline([(0, 0.022), (0.070, 0.034), (0.086, 0.0), (0.070, -0.026), (0, -0.018)], 2), 0.010, 0.006, (0.04, 0)), (0.122, 0, 2.650), (0, 0.25, 0)), back, 0.048), "orange", "matte")
    p.add(_bent(wire([(0.030, 0, 2.632), (0.012, 0, 2.618), (-0.010, 0, 2.626)], 0.0055, 5, 3), back, 0.088), "black", "matte", lift=0.05)
    p.add(_bent(wire([(-0.095, 0, 2.532), (-0.070, 0, 2.518), (-0.045, 0, 2.528)], 0.0042, 4, 3), back, 0.088), "black", "matte", lift=0.05)
    p.add(_bent(orb((0.014, 0.006, 0.011), (-0.010, 0, 2.590), 8, 4), back, 0.086), "pink", "matte", lift=0.06)
    for x, z, r in ((0.05, 0.96, 0.030), (0.135, 1.00, 0.026), (0.09, 1.10, 0.030), (0.03, 1.18, 0.022), (0.105, 1.24, 0.024), (0.055, 1.36, 0.026), (0.092, 1.50, 0.021), (0.046, 1.62, 0.022), (0.086, 1.76, 0.020), (0.044, 1.90, 0.021), (0.086, 2.04, 0.019), (0.046, 2.18, 0.020), (0.084, 2.31, 0.018), (0.050, 2.43, 0.018)):
        line = [(x + cos(TAU * k / 7 + z) * r * dice.uniform(0.80, 1.10), z + sin(TAU * k / 7 + z) * r * dice.uniform(0.85, 1.20)) for k in range(7)]
        p.add(_bent(domed(line, 0.004, 0.002, (x, z), (1.0, 0.7)), back, 0.0605), "orange", "matte", lift=-0.10)
    # Eskiden ölçülmüş boylar: kalem çizgisi ve kalp
    for z, color in ((1.13, "teal"), (1.67, "blue"), (2.24, "red_dark")):
        flat(placed(plate([(-0.060, -0.003), (0.014, -0.003), (0.014, 0.003), (-0.060, 0.003)], 0.002, 0.0005), (-0.100, 0, z), (0, 0.06, 0)), color, 0.44, 0.0440)
        flat(placed(plate(heart(0.018), 0.002, 0.0005), (-0.185, 0, z + 0.034)), color, 0.46, 0.0440)
    for x, z in ((-0.17, 0.72), (0.17, 0.72), (-0.17, 3.00), (0.17, 3.00)):
        p.add(_bent(orb((0.014, 0.008, 0.014), (x, 0, z), 9, 4), back, 0.044), "gold", lift=0.12)
    # Üstte ve altta şeker boncuk dizisi
    for z in (0.530, 3.245):
        for k in range(40):
            p.add(orb(0.030, _at(TAU * k / 40, SKIN + 0.016, z), 8, 5), ("yellow", "blue", "green", "pink")[k % 4], "glaze", lift=0.02)
    return finish([p], reach=0.10)


# --- 10. Ejderha şatosu: sütuna dolanmış altın ejder ---

def dragon():
    p, dice = Piece("pillar_dragon", smooth=52), random.Random(10)
    turns, n, sides = 2.20, 150, 12
    a_end = HALF * 3 + 0.30            # boynun bittiği yer: önün biraz solu
    path, radii = [], []
    for k in range(n + 1):
        t = k / n
        a = a_end - TAU * turns * (1 - t)
        fat = 0.016 + 0.084 * min(t * 1.55, 1.0) ** 0.8 - 0.024 * max(t - 0.80, 0) / 0.20
        path.append(_at(a, SKIN + 0.004 + fat * 0.86, 0.630 + 1.90 * t ** 0.92 + 0.02 * sin(t * 19)))
        radii.append(fat)
    verts, faces, _ = tube(path, radii, sides)
    # Pullar: gövde boyunca bindirmeli halkalar; içe bakan karın düz kalır
    for k in range(n + 1):
        for i in range(sides):
            v = verts[k * sides + i]
            out = (v - path[k]).normalized()
            verts[k * sides + i] = v + out * radii[k] * (0.10 * ((k + (i % 2)) % 2) - 0.02)
    p.add((verts, faces), "gold", tones=lambda v, t, w: 0.40 + 0.26 * w.z + 0.13 * t)
    # Sırt dikenleri
    for k in range(6, n - 6, 4):
        ahead = (path[k + 1] - path[k - 1]).normalized()
        out = Vector((path[k].x, path[k].y, 0)).normalized()
        up = (Vector((0, 0, 1)) * 0.86 + out * 0.50).normalized()
        foot, tall = path[k] + up * radii[k] * 0.92, 0.020 + radii[k] * 0.62
        side = ahead.cross(up).normalized()
        w = radii[k] * 0.34
        verts = [foot - ahead * w * 1.3, foot + side * w * 0.6, foot + ahead * w * 1.3, foot - side * w * 0.6, foot + up * tall - ahead * tall * 0.55]
        p.add((verts, [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [3, 2, 1, 0]]), "red_dark", "jewel", lift=0.08)
    # Kuyruk ucu
    tip = path[0]
    fin = [(0, 0), (0.045, 0.030), (0.030, 0.080), (0.0, 0.150), (-0.030, 0.080), (-0.045, 0.030)]
    p.add(_bent(placed(domed(fin, 0.012, 0.010, (0, 0.06)), (0.010, 0, tip.z), (0, -HALF, 0)), atan2(tip.y, tip.x) + HALF, 0.004), "red_dark", "jewel", lift=0.10)
    # Gövdeye sarılan dört pati
    for t, side in ((0.42, 1), (0.50, -1), (0.76, 1), (0.84, -1)):
        k = int(t * n)
        a, z = atan2(path[k].y, path[k].x), path[k].z - side * radii[k] * 0.75
        reach_ = 0.13
        knee = _at(a + side * 0.10, SKIN + 0.125, z - side * 0.075)
        paw = _at(a + 0.05 * side, SKIN + 0.030, z - side * reach_ * 1.35)
        p.add(tube([_at(a, SKIN + 0.085, z), knee, paw], [0.046, 0.040, 0.030], 9), "gold", tones=lambda v, t, w: 0.42 + 0.26 * w.z + 0.08 * sin(v.z * 120))
        for i in (-1, 0, 1):
            q = a + 0.05 * side + i * 0.050
            p.add(tube([_at(q, SKIN + 0.030, paw.z), _at(q + i * 0.012, SKIN + 0.034, paw.z - side * 0.036), _at(q + i * 0.016, SKIN + 0.008, paw.z - side * 0.066)], [0.019, 0.014, 0.003], 6), "gold", lift=0.10)
    # Küçük katlanmış kanatlar
    k = int(0.80 * n)
    for s in (1, -1):
        a, z = atan2(path[k].y, path[k].x) - 0.12, path[k].z
        wing = [(0.0, 0.0), (0.060, 0.105), (0.190, 0.190), (0.330, 0.215), (0.300, 0.130), (0.355, 0.075), (0.265, 0.045), (0.275, -0.020), (0.170, -0.010), (0.110, -0.045)]
        line = [(-x * 0.92, y * s) for x, y in wing]
        p.add(_bent(placed(domed(line, 0.012, 0.012, (-0.18, 0.08 * s), (1.0, 0.80)), (0, 0, z + s * 0.055)), a + HALF, 0.066 + 0.012 * s), "red_dark", "jewel", lift=0.04)
        for x, y in ((0.190, 0.190), (0.330, 0.215), (0.355, 0.075), (0.275, -0.020)):
            p.add(_bent(wire([(0, 0, z + s * 0.055), (-x * 0.46, -0.014, z + s * (0.055 + y * 0.62)), (-x * 0.92, 0.0, z + s * (0.055 + y))], [0.0135, 0.0105, 0.0050], 5, 3), a + HALF, 0.086 + 0.012 * s), "gold", lift=0.06)
    # Baş: aşağı, gelene bakar
    end = path[-1]
    a = atan2(end.y, end.x)
    base = _at(a + 0.12, SKIN + 0.165, end.z + 0.070)
    p.add(tube([path[-4], path[-1], _at(a + 0.06, SKIN + 0.110, end.z + 0.045), base], [radii[-4], radii[-1], 0.080, 0.084], 12), "gold", tones=lambda v, t, w: 0.42 + 0.26 * w.z)
    put = lambda shape: placed(shape, tuple(base), (0.34, 0, a + 0.22 + HALF), 1.36)
    gold = lambda v, t, w: 0.44 + 0.24 * w.z + 0.08 * t
    p.add(put(orb((0.098, 0.100, 0.084), (0, 0, 0), 16, 11)), "gold", tones=gold)
    p.add(put(orb((0.066, 0.092, 0.046), (0, -0.115, -0.022), 14, 9)), "gold", tones=gold)
    p.add(put(orb((0.056, 0.078, 0.026), (0, -0.098, -0.062), 12, 7)), "gold", tones=lambda v, t, w: 0.36 + 0.20 * w.z)
    for s in (-1, 1):
        p.add(put(orb((0.020, 0.022, 0.016), (s * 0.032, -0.188, 0.004), 9, 6)), "gold", lift=0.08)
        p.add(put(orb((0.0075, 0.006, 0.0065), (s * 0.034, -0.208, 0.008), 6, 4)), "black", "matte")
        p.add(put(orb((0.033, 0.025, 0.036), (s * 0.058, -0.068, 0.034), 13, 9)), "white", "glaze", tones=_even(0.70))
        p.add(put(orb((0.021, 0.012, 0.025), (s * 0.061, -0.085, 0.032), 11, 7)), "green", "jewel", lift=0.10)
        p.add(put(orb((0.0095, 0.006, 0.019), (s * 0.062, -0.094, 0.032), 8, 6)), "black", "glaze")
        p.add(put(orb((0.0055, 0.004, 0.0055), (s * 0.062 + 0.008, -0.099, 0.045), 5, 4)), "white", "glaze", tones=_even(0.95))
        p.add(put(wire([(s * 0.026, -0.090, 0.068), (s * 0.058, -0.086, 0.076), (s * 0.094, -0.058, 0.064)], [0.008, 0.013, 0.006], 6, 3)), "gold", lift=0.12)
        p.add(put(wire([(s * 0.046, 0.030, 0.066), (s * 0.072, 0.090, 0.120), (s * 0.082, 0.170, 0.142), (s * 0.070, 0.225, 0.190)], [0.022, 0.018, 0.012, 0.002], 8, 4)), "cream", "glaze", lift=0.02)
        p.add(put(placed(leaf(0.105, 0.070, 0.008, 0.015, 0.0, 4), (s * 0.086, 0.030, 0.010), (0.9, s * 1.35, 0))), "red_dark", "jewel", lift=0.08)
        p.add(put(turned([(0, -0.030), (0.0065, -0.004), (0.007, 0.004), (0, 0.006)], 6, (s * 0.034, -0.176, -0.044))), "white", "glaze", tones=_even(0.75))
        # Bıyık
        p.add(put(wire([(s * 0.050, -0.170, -0.014), (s * 0.120, -0.200, -0.010), (s * 0.165, -0.170, 0.030), (s * 0.200, -0.180, 0.060)], [0.0085, 0.0070, 0.0050, 0.0015], 5, 4)), "gold", lift=0.12)
    for k in range(5):  # alnından inen tarak
        y = -0.052 + 0.036 * k
        p.add(put(orb((0.010, 0.020, 0.018), (0, y, 0.082 - 0.010 * abs(k - 1.5)), 7, 5)), "red_dark", "jewel", lift=0.10)
    # Ağzında koca yakut
    p.add(put(orb((0.034, 0.034, 0.034), (0, -0.196, -0.064), 12, 8)), "red_dark", "jewel", lift=0.22)
    return finish([p], reach=0.12)


# --- Üst katlar: püsküllü kumaş asması ---

def swag():
    p = Piece("pillar_swag", smooth=55)
    top, count, nu, nv = 3.190, 8, 8, 5
    for k in range(count):
        a0 = TAU * k / count + pi / 8
        rows = []
        for j in range(nv + 1):
            v = j / nv
            row = []
            for i in range(nu + 1):
                u = i / nu
                dip = 1 - (2 * u - 1) ** 2
                z = top - 0.012 - (0.075 + 0.300 * dip) * v - 0.055 * dip * (1 - v)
                fold = 0.013 * sin(v * 4.2 * pi) * (0.35 + 0.65 * dip)
                row.append(_at(a0 + TAU / count * u, SKIN + 0.018 + 0.050 * dip * sin(pi * min(v * 0.9, 1.0)) + fold, z))
            rows.append(row)
        m = nu + 1
        verts = [q for row in rows for q in row]
        verts += [q - Vector((q.x, q.y, 0)).normalized() * 0.010 for q in verts]
        half = (nv + 1) * m
        faces = []
        for j in range(nv):
            for i in range(nu):
                f = [j * m + i, (j + 1) * m + i, (j + 1) * m + i + 1, j * m + i + 1]
                faces += [f, [half + q for q in f[::-1]]]
        faces += [[nv * m + i, half + nv * m + i, half + nv * m + i + 1, nv * m + i + 1] for i in range(nu)]
        p.add((verts, faces), "red_dark", "matte", lift=0.10, tones=lambda v, t, w: 0.42 + 0.16 * w.z + 0.22 * t)
        hem = [rows[-1][i] + Vector((0, 0, -0.004)) for i in range(nu + 1)]
        p.add(tube(hem, 0.0145, 6), "purple", "matte", lift=0.06)
        for i in range(1, nu):
            q = rows[-1][i]
            p.add(turned([(0.005, 0.0), (0.012, -0.014), (0, -0.046)], 5, (q.x, q.y, q.z - 0.010)), "purple", "matte", lift=0.02)
        # Askı gülü ve püskülü
        spot = _at(a0, SKIN + 0.034, top - 0.020)
        turn = a0 + HALF
        for i in range(6):
            q = TAU * i / 6
            p.add(placed(orb((0.021, 0.012, 0.027), (sin(q) * 0.033, 0, cos(q) * 0.033), 6, 3), tuple(spot), (0, 0, turn)), "gold", lift=0.05)
        p.add(placed(orb((0.022, 0.020, 0.022), (0, -0.010, 0), 9, 6), tuple(spot), (0, 0, turn)), "red_dark", "jewel", lift=0.12)
        tassel(p, tuple(_at(a0, SKIN + 0.034, top - 0.070)), 0.190, "gold", 0.021)
    _hoop(p, SKIN + 0.014, top, 0.020, tones=lambda v, t, w: 0.44 + 0.22 * w.z)
    return finish([p], reach=0.10)


CATALOG = {"decor": {f"pillar_{name}": make for name, make in {
    "scratcher": scratcher, "pipes": pipes, "net": net, "scarf": scarf, "candy": candy, "dragon": dragon, "swag": swag}.items()}}
