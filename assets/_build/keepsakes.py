"""Geçilen on şatodan birer hatıra; hatıra duvarının gözlerinde durur (`trophies.py`). Adları core/castles.gd kimlikleriyle biter.

Göz 0,55 m eninde, 0,65 m boyundadır: hatıra x'te 0,24 m, arkada 0,126 m, önde 0,14 m'yi geçmez, tabanı z = 0'dadır.
"""
import random
from math import atan2, cos, pi, sin

from mathutils import Euler, Matrix

from alchemy import flame
from castle_kit import gear_shape
from clockworks import FACE, circle, plate, wheel
from gilding import HALF, Piece, Vector, ball, band, beads, box, cabochon, curve, finish, joined, leaf, moulding, orb, placed, ring, spun, tube, turned, wire
from hideaways import cloth, pillow, tassel
from joinery import heart, round_rect, stacked
from music_room import domed, smooth_outline
from shapes import Part, lathe, loft

TAU = 2 * pi


def _blown(profile, sides=36):
    """Üflenmiş cam: kesiti yumuşatılmış torna."""
    return lathe([(max(q.x, 0.0), q.z) for q in curve([(r, 0, z) for r, z in profile], 3)], sides)


def _done(p, *panes, reach=0.075, fit=1.0, out=0.0):
    """Cam, içindekini karartmasın diye tonlar bulunduktan sonra eklenir. Yerine sığsın diye fit kadar küçülür, out kadar öne gelir."""
    finish([p], reach=reach)
    for shape in panes:
        Part.add(p, shape, "glass", "pane")
    p.verts = [v * fit + Vector((0, -out, 0)) for v in p.verts]
    return [p]


def _base(p, wide, deep, high=0.044, color="wood_dark"):
    """Silmeli ahşap kaide ve iki vidalı pirinç künye."""
    rows = [(0.0, 0.0), (0.0, 0.40), (0.006, 0.52), (0.014, 0.60), (0.014, 0.86), (0.020, 1.0)]
    p.add(stacked([(round_rect(wide - 2 * q, deep - 2 * q, 0.016, 3), high * t) for q, t in rows]), color, "matte", lift=0.06)
    _label(p, (0, -deep / 2, high * 0.22), wide * 0.30, high * 0.42)
    return high


def _label(p, at, wide, high, rot=(0, 0, 0)):
    line = [(x, z + high / 2) for x, z in round_rect(wide, high, high * 0.28, 2)]
    p.add(placed(plate(line, 0.0045, 0.0015, centre=(0, high / 2)), at, rot), "gold", lift=0.06)
    for s in (1, -1):
        p.add(placed(orb((0.0026, 0.0018, 0.0026), (s * wide * 0.40, -0.005, high / 2), 6, 3), at, rot), "gold_dark", lift=-0.05)


def _bow(p, at, size, color="red", rot=(0, 0, 0)):
    """Saten fiyonk: iki ilmek, düğüm, çatal uçlar."""
    put = lambda shape: placed(shape, at, rot, size)
    for s in (1, -1):
        loop = [(0, 0, 0), (s * 0.030, -0.010, 0.024), (s * 0.064, -0.006, 0.020), (s * 0.066, 0.0, -0.014), (s * 0.030, 0.004, -0.012), (0, 0, 0)]
        path = curve(loop, 4)
        p.add(put(loft([[q + Vector((0, d, 0)) for d in (-w, w)] + [q + Vector((0, w, 0.0025)), q + Vector((0, -w, 0.0025))] for q, w in ((q, 0.007 + 0.010 * sin(pi * i / (len(path) - 1))) for i, q in enumerate(path))])), color, "glaze", lift=-0.04)
        rows = [[(s * (0.006 + 0.034 * v) + u * (0.010 + 0.004 * v), -0.004 - 0.005 * sin(v * 6 + u), -0.008 - 0.074 * v + (0.012 * abs(u) if v == 1 else 0)) for u in (-1, 0, 1)] for v in (0, 0.25, 0.5, 0.75, 1)]
        p.add(put(cloth(rows, (0, 0.003, 0))), color, "glaze", lift=-0.10)
    p.add(put(ball((0.012, 0.013, 0.014), (0, -0.006, 0.002), 10, 6)), color, "glaze", lift=0.04)


def _easel(p, w, h, wide):
    """Geriye yatık duran yaldızlı çerçeve: parçaları yerine koyan işlev."""
    lean = (-0.16, 0, 0)
    put = lambda shape: placed(shape, (0, 0.006, 0.004), lean)
    profile = [(0, 0.010), (0, -0.004), (wide * 0.10, -0.011), (wide * 0.26, -0.014), (wide * 0.40, -0.008), (wide * 0.56, -0.013), (wide * 0.74, -0.012), (wide * 0.88, -0.004), (wide, 0.002), (wide, 0.010)]
    p.add(put(moulding(w, h, [(q, -y) for q, y in profile])), "gold")
    beads_ = [(x, z) for x in (wide * 0.56 - w / 2, w / 2 - wide * 0.56) for z in (wide * 0.56 + (h - wide * 1.12) * k / 22 for k in range(23))]
    beads_ += [(x, z) for z in (wide * 0.56, h - wide * 0.56) for x in (wide * 0.56 - w / 2 + (w - wide * 1.12) * k / 16 for k in range(1, 16))]
    p.add(put(joined([orb((0.0042, 0.0035, 0.0042), (x, -0.0135, z), 5, 3) for x, z in beads_])), "gold", lift=0.10)
    for sx in (1, -1):
        for sz in (1, -1):
            x, z, turn = sx * (w / 2 - wide * 0.45), h / 2 + sz * (h / 2 - wide * 0.45), atan2(sx, sz)
            for t, long in ((0.74, 1.25), (-0.74, 1.25), (0.0, 0.70)):
                p.add(put(placed(leaf(wide * long, wide * 0.50, 0.010, bend=0.004), (x, -0.013, z), (0, turn + (pi if t else 0) + t, 0))), "gold", lift=0.03)
            p.add(put(turned([(0.0085, 0), (0.0095, 0.004), (0.006, 0.009), (0, 0.010)], 12, (x, -0.014, z), FACE)), "gold", lift=0.12)
    back = put(([Vector((0, 0.012, h * 0.72))], []))[0][0]
    p.add(tube([back, (0, 0.118, 0.007)], [0.006, 0.007], 7), "wood_dark", "matte")
    _label(p, put(([Vector((0, -0.0135, wide * 0.22))], []))[0][0], 0.074, wide * 0.44, lean)
    return put


# --- 1. Kedi şatosu ---

def trophy_cat_castle():
    """Kedinin çanlı tasması, püsküllü minderde; yanında balık biçimli maması."""
    p = Piece("trophy_cat_castle", smooth=60)
    body, edge = pillow(0.40, 0.250, 0.118, 12)
    lift = lambda shape: placed(shape, (0, 0.002, 0.058))
    p.add(lift(body), "red", "matte", lift=0.04)
    p.add(lift(tube(edge, 0.0058, 6, closed=True)), "gold", lift=0.02)
    for s in (1, -1):
        for t in (1, -1):
            tassel(p, (s * 0.196, 0.002 + t * 0.122, 0.060), 0.046, "gold", 0.0095)
    at, lean = (0, 0.026, 0.262), (1.10, 0, 0)
    put = lambda shape: placed(shape, at, lean)
    r = 0.122
    p.add(put(band([(r - 0.005, -0.024), (r + 0.004, -0.026), (r + 0.008, -0.020), (r + 0.009, 0.020), (r + 0.004, 0.026), (r - 0.005, 0.024)], 40)), "blue", "matte", lift=0.02)
    for z in (-0.0185, 0.0185):  # dikiş
        p.add(put(joined([placed(orb((0.0062, 0.0016, 0.0016), (0, -r - 0.0088, z), 5, 3), rot=(0, 0, TAU * k / 32)) for k in range(32)])), "cream", "matte", lift=0.05)
    for k in range(14):
        a = TAU * (k + 0.5) / 14
        if abs(a - 1.5 * pi) > 0.30 and abs(a - HALF) > 0.36:
            p.add(put(placed(turned([(0.0092, 0), (0.0088, 0.003), (0.0045, 0.0068), (0, 0.0075)], 10), (cos(a) * (r + 0.008), sin(a) * (r + 0.008), 0), (0, HALF, a))), "gold", lift=0.04)
    p.add(put(placed(tube([(x, 0, z) for x, z in round_rect(0.046, 0.066, 0.010, 2)], 0.0042, 6, closed=True), (0, r + 0.013, 0))), "silver", lift=0.04)  # toka
    p.add(put(tube([(0, r + 0.015, 0), (0.026, r + 0.016, 0)], 0.0030, 6)), "silver", lift=0.05)
    low = put(([Vector((0, -r - 0.012, -0.030))], []))[0][0]
    bell, big = low + Vector((0, -0.014, -0.022)), 0.045
    p.add(ring(0.010, 0.0032, bell + Vector((0, 0.004, big + 0.004)), 12, (0, HALF, 0), 5), "gold_dark")
    p.add(ball(big, bell, 22, 13), "gold", lift=0.02)
    p.add(ring(big + 0.0005, 0.0034, bell + Vector((0, 0, 0.003)), 24, tube_sides=6), "gold", lift=0.14)
    p.add(ring(big * 0.985, 0.0018, bell + Vector((0, 0, 0.012)), 24, tube_sides=5), "gold_dark")
    for turn in (0.0, HALF):  # çanın dört dilimi
        middle, run = Vector((0, -0.66, -0.75)), Vector((1, 0, 0)) if turn else Vector((0, -0.75, 0.66))
        path = [bell + (middle * cos(e) + run * sin(e)) * big * 1.003 for e in (-0.72, -0.36, 0, 0.36, 0.72)]
        p.add(tube(path, [0.0052, 0.0026, 0.0026, 0.0026, 0.0052], 6), "black", "matte", lift=-0.2)
    # Pati künyesi
    root = put(([Vector((0.098, -0.088, -0.026))], []))[0][0]
    p.add(ring(0.0085, 0.0022, root + Vector((0.003, -0.004, -0.004)), 12, (HALF, 0, 0.5), 5), "gold_dark")
    tag = lambda shape: placed(shape, root + Vector((0.005, -0.007, -0.042)), (0.12, 0, 0.35))
    p.add(tag(domed(circle(0.030, 24), 0.0045, 0.002, (0, 0))), "silver", lift=0.04)
    p.add(tag(ring(0.0262, 0.0016, (0, -0.0055, 0), 24, FACE, 5)), "steel", lift=0.10)
    p.add(tag(domed(smooth_outline([(0, 0.002), (0.0105, -0.007), (0.007, -0.014), (0, -0.012), (-0.007, -0.014), (-0.0105, -0.007)], 3), 0.0075, 0.0015, (0, -0.006))), "blue_dark", "glaze", lift=0.05)
    for x, z in ((-0.0135, 0.004), (-0.0050, 0.0115), (0.0050, 0.0115), (0.0135, 0.004)):
        p.add(tag(orb((0.0040, 0.0025, 0.0050), (x, -0.0068, z), 7, 4)), "blue_dark", "glaze", lift=0.05)
    # Balık bisküvi
    fish = smooth_outline([(-0.034, 0.0), (-0.012, 0.0165), (0.014, 0.011), (0.026, 0.0035), (0.043, 0.0165), (0.039, 0.0), (0.043, -0.0165), (0.026, -0.0035), (0.014, -0.011), (-0.012, -0.0165)], 3)
    bite = lambda shape: placed(shape, (-0.118, -0.056, 0.103), (-1.22, 0.10, 0.45))
    p.add(bite(domed(fish, 0.007, 0.005, (-0.006, 0))), "wood_light", "matte", lift=0.08)
    p.add(bite(orb((0.0032, 0.002, 0.0032), (-0.020, -0.0118, 0.004), 6, 3)), "black", "glaze")
    for x in (-0.004, 0.006):
        p.add(bite(tube([(x, -0.0122, 0.009), (x + 0.004, -0.0126, 0), (x, -0.0122, -0.009)], [0.0006, 0.0014, 0.0006], 4)), "leather", "matte")
    return _done(p, fit=0.95, out=0.007)


# --- 2. Kaz malikânesi ---

def trophy_goose_manor():
    """Kazın ısırıp kopardığı kalpli don, çerçevede mandallarla asılı; suçlunun tüyü de yanında."""
    p = Piece("trophy_goose_manor", smooth=50)
    w, h, wide = 0.42, 0.44, 0.046
    put = _easel(p, w, h, wide)
    p.add(put(box((w - 0.06, 0.008, h - 0.06), (0, 0.004, h / 2), 0)), "blue_dark", "matte", lift=0.12, tones=lambda v, t, way: 0.42 + 0.25 * t)
    for k in range(5):  # arkadaki kumaşın noktaları
        for i in range(4 + k % 2):
            x, z = (i - 1.5 - 0.5 * (k % 2)) * 0.082, 0.085 + 0.070 * k
            p.add(put(orb((0.0042, 0.0014, 0.0042), (x, -0.0004, z), 6, 3)), "blue", "matte", lift=0.10)
    top = 0.338
    sag = lambda x: top + 0.026 - 0.030 * (1 - (x / 0.166) ** 2)
    p.add(put(tube([(x, -0.0115, sag(x)) for x in (0.166 * (k / 6 - 1) for k in range(13))], 0.0020, 5)), "cream", "matte")
    fold = lambda x, v: -0.0095 - 0.0060 * (0.3 + 0.7 * v) * sin(x * 62 + 1.2) - 0.004 * v

    def leg(s):
        rows = []
        for k in range(15):
            v = k / 14
            inner = 0.0 if v < 0.45 else 0.006 + 0.020 * (v - 0.45)
            outer = 0.112 + 0.026 * v
            if s > 0 and 0.44 < v < 1.0:  # ısırık: tırtıklı bir yarım ay
                outer -= 0.058 * max(1 - ((v - 0.74) / 0.30) ** 2, 0) ** 0.5 + (0.007 if k % 2 else 0)
            rows.append([(s * (inner + (outer - inner) * i / 8), fold(s * (inner + (outer - inner) * i / 8), v), sag(s * (inner + (outer - inner) * i / 8)) - 0.026 - 0.215 * v) for i in range(9)])
        return rows if s > 0 else [row[::-1] for row in rows]
    for s in (1, -1):
        rows = leg(s)
        p.add(put(cloth(rows, (0, 0.004, 0))), "white", "matte", lift=0.05)
        p.add(put(tube([Vector(q) + Vector((0, -0.0005, 0.004)) for q in rows[-1]], 0.0042, 5)), "red", "matte")
    p.add(put(tube([(0, fold(0, v) - 0.0012, sag(0) - 0.028 - 0.215 * v) for v in (0, 0.15, 0.30, 0.44)], 0.0016, 4)), "silver", "matte", lift=-0.1)
    waist = [[(x, fold(x, 0) - 0.003 - 0.0016 * (i % 2), z + sag(x)) for i, x in enumerate(0.118 * (k / 24 - 1) for k in range(49))] for z in (-0.003, -0.017, -0.032)]
    p.add(put(cloth(waist, (0, 0.006, 0))), "red", "matte", lift=0.02)
    for x, v, r, turn in ((-0.088, 0.22, 0.0165, 0.2), (-0.034, 0.30, 0.0135, -0.2), (0.030, 0.20, 0.0160, 0.1), (0.088, 0.28, 0.0140, -0.3), (-0.106, 0.60, 0.0130, 0.3), (-0.060, 0.58, 0.0180, -0.1), (-0.032, 0.84, 0.0120, 0.2), (-0.096, 0.86, 0.0160, -0.2), (0.040, 0.52, 0.0170, 0.2), (0.036, 0.84, 0.0130, -0.1)):
        z = sag(x) - 0.026 - 0.215 * v
        slope = atan2(fold(x + 0.006, v) - fold(x - 0.006, v), 0.012)
        p.add(put(placed(domed(heart(r), 0.0022, 0.0022, (0, 0)), (x, fold(x, v) + 0.0004, z), (0, turn, slope))), "red", "matte", lift=0.04)
    for x in (-0.096, 0.096):  # mandallar
        z = sag(x)
        for s in (1, -1):
            p.add(put(placed(box((0.0065, 0.009, 0.050), (0, 0, 0), 0.0015, taper=0.75), (x + s * 0.0042, -0.0205, z - 0.004), (0, s * 0.05, 0))), "wood_light", "matte", lift=0.05)
        p.add(put(ring(0.0066, 0.0016, (x, -0.0205, z - 0.002), 10, tube_sides=4, squash=(1.2, 1))), "steel")
    # Kazın tüyü
    quill = lambda shape: put(placed(shape, (0.118, -0.030, 0.034), (0, 0.16, 0)))
    vane = [(0.0, 0.0), (0.008, 0.020), (0.024, 0.050), (0.029, 0.100), (0.025, 0.160), (0.014, 0.205), (0.0, 0.228)]
    for s in (1, -1):
        edge = [(s * (x * (1.0 if s > 0 else 0.72) - (0.006 if k in (5, 9, 13) else 0)), z) for k, (x, z) in enumerate((q.x, q.z) for q in curve([(x, 0, z) for x, z in vane], 3))]
        rows = [[(0.0015 * s, -0.002, z), (x * 0.5, -0.006, z + 0.004), (x, -0.001, z + 0.010)] for x, z in edge]
        p.add(quill(cloth([r[::s] for r in rows][::-1], (0, 0.0025, 0))), "white", "matte", lift=0.10)
    p.add(quill(wire([(0, 0, -0.034), (0.001, -0.004, 0.03), (-0.001, -0.005, 0.13), (0, -0.002, 0.225)], [0.0034, 0.0030, 0.0022, 0.0008], 5, 3)), "cream", "glaze", lift=0.04)
    return _done(p)


# --- 3. Saat kulesi ---

ROMAN = ("XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI")


def _roman(text, high):
    """Rakam, ortası başlangıçta: her çizgi ince bir levhadır."""
    wide = {"I": 0.34, "V": 0.70, "X": 0.70}
    x, out = -sum(wide[c] for c in text) / 2, []
    for c in text:
        mid = x + wide[c] / 2
        for lean, off, fat in {"I": ((0, 0, 0.17),), "V": ((-0.24, -0.13, 0.18), (0.24, 0.13, 0.10)), "X": ((-0.42, 0, 0.10), (0.42, 0, 0.18))}[c]:
            out.append(box((fat * high, 0.003, high), ((mid + off) * high, 0, 0), 0, (0, lean, 0)))
        x += wide[c]
    return joined(out)


def _hand(long, wide, tip):
    """Delikli göbekli, maça uçlu saat ibresi."""
    stem = [(-wide * 0.32, -long * 0.20), (wide * 0.32, -long * 0.20), (wide * 0.5, 0), (wide * 0.26, long - tip * 1.8), (-wide * 0.26, long - tip * 1.8), (-wide * 0.5, 0)]
    spade = smooth_outline([(0, long), (tip * 0.30, long - tip * 0.95), (tip, long - tip * 1.9), (tip * 0.55, long - tip * 2.5), (0, long - tip * 2.1), (-tip * 0.55, long - tip * 2.5), (-tip, long - tip * 1.9), (-tip * 0.30, long - tip * 0.95)], 2)
    eye = long * 0.60 - tip * 0.2
    return joined([plate(stem, 0.005, 0.0015), domed(spade, 0.004, 0.003, (0, long - tip * 1.7)), ring(tip * 0.52, 0.0034, (0, -0.003, eye), 14, FACE, 5), ball((wide * 0.75, 0.004, wide * 0.75), (0, -0.002, -long * 0.20), 10, 5)])


def trophy_clock_tower():
    """Kule saatinin ibreleri, sökülmüş dişlisine çakılmış."""
    p = Piece("trophy_clock_tower", smooth=40)
    foot = _base(p, 0.32, 0.165)
    z, r = 0.262, 0.172
    at = lambda shape: placed(shape, (0, 0.012, z))
    p.add(at(plate(gear_shape(18, r, 0.026), 0.040, 0.006, (0, 0.020, 0))), "copper", lift=0.0)
    p.add(at(turned([(r * 0.86, 0), (r * 0.86, 0.004), (r * 0.82, 0.007), (r * 0.79, 0.007), (r * 0.79, 0.0)], 40, (0, -0.020, 0), FACE)), "gold", lift=0.06)
    p.add(at(turned([(r * 0.78, 0), (r * 0.78, 0.003), (r * 0.40, 0.0045), (0, 0.005)], 40, (0, -0.020, 0), FACE)), "cream", "glaze", tones=lambda v, t, way: 0.66)
    p.add(at(ring(r * 0.72, 0.0016, (0, -0.0236, 0), 40, FACE, 4)), "blue_dark", "matte")
    p.add(at(ring(r * 0.46, 0.0014, (0, -0.0246, 0), 36, FACE, 4)), "blue_dark", "matte")
    for k in range(12):
        a = TAU * k / 12
        p.add(at(placed(placed(_roman(ROMAN[k], 0.027), (0, -0.0248, r * 0.590)), rot=(0, a, 0))), "blue_dark", "matte", lift=0.0)
        p.add(at(placed(orb((0.0030, 0.0020, 0.0030), (0, -0.0238, r * 0.755), 6, 3), rot=(0, a + TAU / 24, 0))), "red", "matte", lift=0.05)
    for k in range(6):
        a = TAU * (k + 0.5) / 6
        p.add(at(orb((0.0065, 0.004, 0.0065), (sin(a) * r * 0.925, -0.0205, cos(a) * r * 0.925), 8, 4)), "gold_dark", lift=0.10)
    for turn, long, wide, tip, y in ((-0.98, 0.118, 0.020, 0.0185, -0.028), (0.52, 0.176, 0.015, 0.0150, -0.035)):
        p.add(at(placed(_hand(long, wide, tip), (0, y, 0), (0, turn, 0))), "blue_dark", lift=0.10)
    p.add(at(turned([(0.0165, 0), (0.0165, 0.012), (0.012, 0.017), (0.006, 0.020), (0, 0.021)], 16, (0, -0.030, 0), FACE)), "gold", lift=0.06)
    for s in (1, -1):  # dişliyi tutan kıvrık ayaklar
        p.add(wire([(s * 0.135, 0.012, foot), (s * 0.128, 0.012, foot + 0.030), (s * 0.098, 0.012, foot + 0.046), (s * 0.092, 0.012, foot + 0.064)], [0.013, 0.010, 0.009, 0.012], 8, 3), "wood", "matte", lift=0.06)
        p.add(orb(0.0105, (s * 0.092, -0.004, foot + 0.066), 8, 5), "gold", lift=0.05)
    p.add(placed(box((0.110, 0.060, 0.034), (0, 0, 0.017), 0.007, taper=0.86), (0, 0.012, foot - 0.002)), "wood", "matte", lift=0.05)
    # Yerinden fırlamış küçük dişli ve yay
    small = Piece("small", smooth=40)
    wheel(small, 10, 0.040, 0.011, 0.014, "gold_dark", 4)
    finish([small], reach=0.02)
    p.take(small, (0.122, -0.052, foot + 0.010), (-1.32, 0, 0.3))
    p.add(tube([(-0.118 + cos(a) * 0.013, -0.046 + sin(a) * 0.013, foot + 0.004 + 0.0011 * k) for k, a in enumerate(k * 0.62 for k in range(42))], 0.0020, 5), "steel", lift=0.08)
    return _done(p)


# --- 4. Tablolu ev ---

def trophy_portrait_house():
    """Kralın portresi; birisi kalemle gözlük, bıyık ve sakal çizmiş. Kalem de çerçevede kalmış."""
    p = Piece("trophy_portrait_house", smooth=45)
    w, h, wide = 0.340, 0.446, 0.043
    put = _easel(p, w, h, wide)
    iw, ih = w - 2 * wide + 0.004, h - 2 * wide + 0.004
    where = (Matrix.Translation((0, 0.006, 0.004)) @ Euler((-0.16, 0, 0)).to_matrix().to_4x4()).inverted()

    def uv(v, f):
        q = where @ v
        return min(max(0.5 + q.x / iw, 0), 1), min(max((q.z - h / 2) / ih + 0.5, 0), 1)
    n, m = 10, 13  # tuval ortada hafifçe kabarır
    grid = [[(iw * (i / n - 0.5), -0.002 - 0.004 * sin(pi * i / n) * sin(pi * k / m), h / 2 + ih * (0.5 - k / m)) for i in range(n + 1)] for k in range(m + 1)]
    p.draw(put(cloth(grid, (0, 0.006, 0))), "portrait", uv)
    unit = lambda x, y, out=0.0072: Vector(((x - 0.5) * iw, -out, h / 2 - ih / 2 + y * iw))
    pen = lambda points, r=0.0030, color="black", steps=4, closed=False: p.add(put(wire([unit(*q) for q in points], r, 5, steps, closed)), color, "matte", lift=-0.12)
    for s in (1, -1):
        pen([(0.5 + s * 0.092 + 0.072 * cos(a), 0.80 + 0.064 * sin(a)) for a in (TAU * k / 9 + 0.2 for k in range(9))], 0.0032, closed=True, steps=2)
        pen([(0.5 + s * 0.164, 0.815), (0.5 + s * 0.235, 0.835)])
        pen([(0.5, 0.640), (0.5 + s * 0.09, 0.610), (0.5 + s * 0.20, 0.625), (0.5 + s * 0.29, 0.700), (0.5 + s * 0.27, 0.765), (0.5 + s * 0.215, 0.745), (0.5 + s * 0.225, 0.705)], [0.0046, 0.0050, 0.0044, 0.0036, 0.0030, 0.0026, 0.0018])
    pen([(0.480, 0.812), (0.5, 0.826), (0.520, 0.812)])
    pen([(0.455, 0.545), (0.47, 0.44), (0.5, 0.385), (0.53, 0.44), (0.545, 0.545)], 0.0032)
    for x in (0.482, 0.5, 0.518):
        pen([(x, 0.53), (0.5 + (x - 0.5) * 0.6, 0.43)], 0.0020, steps=1)
    # Çerçevenin dibine bırakılmış kalem
    felt = lambda shape: placed(shape, (0.150, -0.052, 0.0098), (0, -HALF, 0.16))
    p.add(felt(turned([(0, -0.012), (0.0070, -0.011), (0.0095, -0.006), (0.0095, 0.088), (0.0078, 0.092), (0.0078, 0.100), (0, 0.101)], 14)), "white", "glaze", lift=0.02)
    p.add(felt(turned([(0.0097, 0.004), (0.0099, 0.006), (0.0099, 0.046), (0.0097, 0.048)], 14)), "black", "glaze", lift=0.02)
    p.add(felt(turned([(0.0050, 0.099), (0.0042, 0.108), (0.0030, 0.120), (0, 0.122)], 10)), "black", "matte", lift=-0.1)
    cap = lambda shape: placed(shape, (-0.045, -0.075, 0.0105), (0, HALF, 0.55))
    p.add(cap(turned([(0, 0.0), (0.0085, 0.001), (0.0105, 0.005), (0.0105, 0.036), (0.0085, 0.036), (0.0085, 0.010), (0, 0.010)], 14)), "black", "glaze", lift=0.06)
    return _done(p)


# --- 5. Opera ---

def trophy_opera_castle():
    """Altın nota: operanın ödülü. Mermer kaide, defne dalları, saten fiyonk."""
    p = Piece("trophy_opera_castle", smooth=50)
    p.add(turned([(0.118, 0), (0.122, 0.004), (0.122, 0.022), (0.116, 0.028), (0.098, 0.030), (0.096, 0.034), (0.096, 0.056), (0.088, 0.062), (0.050, 0.063), (0.044, 0.070), (0.040, 0.086), (0, 0.088)], 40), "black", "glaze", lift=0.06)
    p.add(ring(0.1165, 0.0032, (0, 0, 0.0285), 40, tube_sides=5), "gold", lift=0.06)
    p.add(beads(0.0890, 0.0036, 34, 0.0625), "gold", lift=0.08)
    p.add(turned([(0.040, 0.084), (0.044, 0.088), (0.040, 0.094), (0.022, 0.098), (0, 0.098)], 24), "gold", lift=0.05)
    bent = [[(sin(x / 0.1235) * 0.1245, -cos(x / 0.1235) * 0.1245, z) for x in (0.046 * (i / 6 - 1) for i in range(13))] for z in (0.0205, 0.0065)]
    p.add(cloth(bent, (0, 0.003, 0)), "gold", lift=0.04)
    for s in (1, -1):
        p.add(orb(0.0028, (sin(s * 0.33) * 0.1245, -cos(0.33) * 0.1245, 0.0135), 6, 4), "gold_dark")
    # İki başlı nota
    heads = ((-0.088, 0.158), (0.098, 0.188))
    for x, z in heads:
        p.add(ball((0.054, 0.032, 0.039), (x, 0, z), 22, 12, (0, -0.40, 0)), "gold", lift=0.02)
    stems = ((-0.041, 0.168, 0.392), (0.145, 0.198, 0.440))
    for x, low, high in stems:
        p.add(tube([(x, 0, low), (x, 0, (low + high) / 2), (x, 0, high)], [0.0100, 0.0085, 0.0105], 12), "gold", lift=0.04)
    for drop, thick in ((0.0, 0.015), (0.050, 0.012)):  # kavisli kirişler
        rows = []
        for k in range(9):
            t = k / 8
            x = -0.0505 + 0.205 * t
            z = 0.396 + 0.048 * t - 0.016 * sin(pi * t) - drop
            rows.append([Vector((x, y, z + q)) for y, q in ((-0.013, -thick + 0.003), (-0.013, thick - 0.003), (-0.010, thick), (0.010, thick), (0.013, thick - 0.003), (0.013, -thick + 0.003), (0.010, -thick), (-0.010, -thick))])
        p.add(loft(rows), "gold", lift=0.0 if drop else 0.05)
    p.add(wire([(0, 0, 0.092), (-0.004, 0, 0.112), (-0.040, 0, 0.128), (-0.076, 0, 0.140)], [0.018, 0.012, 0.010, 0.016], 9, 4), "gold", lift=0.02)
    p.add(wire([(0.004, 0, 0.098), (0.030, 0, 0.122), (0.066, 0, 0.140), (0.090, 0, 0.166)], [0.012, 0.009, 0.009, 0.014], 9, 4), "gold", lift=0.02)
    # Defne dalları
    for s in (1, -1):
        way = curve([(s * 0.026, -0.030, 0.094), (s * 0.090, -0.034, 0.110), (s * 0.150, -0.030, 0.160), (s * 0.182, -0.022, 0.236), (s * 0.176, -0.014, 0.312)], 5)
        p.add(tube(way, [0.0034 * (1 - 0.6 * k / (len(way) - 1)) for k in range(len(way))], 5), "green", "glaze", lift=-0.10)
        for k in range(2, len(way), 2):
            run = (way[k] - way[k - 1]).normalized()
            turn = atan2(run.x, run.z)
            for t in (0.62, -0.62):
                p.add(placed(leaf(0.044 - 0.0008 * k, 0.019, 0.004, bend=0.006), way[k], (0, turn + t, 0)), "green", "glaze", lift=0.04 if t > 0 else 0.0)
            if k % 4 == 0:
                p.add(orb(0.0052, way[k] + Vector((0, -0.007, 0)), 7, 4), "gold", lift=0.12)
    _bow(p, (0, -0.050, 0.112), 1.0)
    return _done(p)


# --- 6. Korsan kalesi ---

def trophy_pirate_fort():
    """Şişedeki gemi: şişmiş yelkenler, köpüklü deniz, halatla sarılmış boyun."""
    p = Piece("trophy_pirate_fort", smooth=50)
    z, r = 0.142, 0.096
    for s in (1, -1):  # beşik
        saddle = [(-0.092, 0.0), (0.092, 0.0), (0.094, 0.018), (0.078, 0.034), (0.074, 0.074)] + [(r * 1.02 * sin(a), z - r * 1.02 * cos(a)) for a in (0.78 - 1.56 * k / 10 for k in range(11))] + [(-0.074, 0.074), (-0.078, 0.034), (-0.094, 0.018)]
        p.add(placed(plate(saddle, 0.018, 0.003, (0, 0.009, 0), centre=(0, 0.03)), (s * 0.092 - 0.030, 0, 0), (0, 0, HALF)), "wood", "matte", lift=0.05)
    for y in (0.066, -0.066):
        p.add(tube([(-0.150, y, 0.018), (0.090, y, 0.018)], 0.0075, 8), "wood_dark", "matte", lift=0.05)
        for x in (-0.150, 0.090):
            p.add(orb(0.0105, (x, y, 0.018), 8, 5), "gold", lift=0.04)
    _label(p, (-0.030, -0.0735, 0.007), 0.080, 0.022)
    side = lambda shape: placed(shape, (-0.028, 0, z), (0, HALF, 0))
    glass = side(_blown([(0, -0.182), (0.050, -0.181), (0.082, -0.170), (0.095, -0.146), (0.096, 0.050), (0.088, 0.084), (0.060, 0.112), (0.037, 0.130), (0.032, 0.150), (0.032, 0.196), (0.039, 0.200), (0.040, 0.212), (0.036, 0.216), (0.027, 0.216)]))
    p.add(side(turned([(0, 0.186), (0.026, 0.188), (0.0265, 0.216), (0.031, 0.234), (0.029, 0.246), (0, 0.248)], 16)), "wood_light", "matte", lift=0.0)
    for k in range(5):
        p.add(side(ring(0.0345, 0.0036, (0, 0, 0.154 + 0.0068 * k), 20, tube_sides=5)), "cream", "matte", lift=-0.08 + 0.05 * (k % 2))
    p.add(wire([(0.130, -0.034, z), (0.134, -0.044, z - 0.018), (0.128, -0.046, z - 0.046), (0.134, -0.044, z - 0.062)], [0.0038, 0.0036, 0.0034, 0.0048], 5, 3), "cream", "matte", lift=-0.04)
    # Deniz
    level = lambda x, y: z - 0.030 + 0.0060 * sin(x * 62 + y * 26) + 0.0035 * sin(x * 118 - y * 60)
    rows = []
    for k in range(23):
        x = -0.196 + 0.246 * k / 22
        far = min((x + 0.206) / 0.030, 1.0) ** 0.5 if x < -0.176 else 1.0 if x < 0.022 else 1.0 - ((x - 0.022) / 0.05) * 0.34
        q = (r - 0.005) * far
        half = (max(q * q - 0.030 ** 2, 1e-5)) ** 0.5
        top = [Vector((x, half * (1 - 2 * i / 8), level(x, half * (1 - 2 * i / 8)))) for i in range(9)]
        start = atan2(0.030, half)
        rows.append(top + [Vector((x, -q * cos(a), z - q * sin(a))) for a in (start + (pi - 2 * start) * i / 8 for i in range(1, 8))])
    p.add(loft(rows), "blue", "glaze", lift=0.10)
    # Gemi
    sea = z - 0.030
    ribs = ((-0.128, 0.018, 0.052, 0.020), (-0.112, 0.024, 0.048, 0.004), (-0.080, 0.028, 0.036, -0.006), (-0.040, 0.029, 0.030, -0.010), (0.000, 0.023, 0.034, -0.008), (0.022, 0.012, 0.042, 0.002), (0.036, 0.002, 0.050, 0.018))
    deck = lambda t: [Vector((x, y, sea + q)) for x, w, high, low in ribs for y, q in ((w * t, high),)]
    p.add(loft([[Vector((x, y * w, sea + low + (high - low) * t)) for y, t in ((-1.06, 1.0), (-1.0, 0.62), (-0.72, 0.25), (-0.20, 0.0), (0.20, 0.0), (0.72, 0.25), (1.0, 0.62), (1.06, 1.0), (0.80, 0.94), (-0.80, 0.94))] for x, w, high, low in ribs]), "wood", "matte", lift=0.10)
    for s in (1, -1):
        p.add(wire(deck(1.08 * s), 0.0026, 5, 2), "gold", lift=0.08)
        p.add(wire([(x, s * w * 1.03, sea + low + (high - low) * 0.60) for x, w, high, low in ribs], 0.0016, 4, 2), "red", "matte", lift=0.10)
        for x in (-0.096, -0.068, -0.040, -0.012):
            p.add(orb((0.0040, 0.0020, 0.0040), (x, s * 0.0295 * (1.0 if x < -0.02 else 0.92), sea + 0.0155), 7, 4), "black", "matte", lift=-0.1)
        p.add(wire([(x, s * (w + 0.0035), sea + 0.002) for x, w, *_ in ribs[1:]], [0.0020, 0.0040, 0.0034, 0.0046, 0.0024], 5, 2), "white", "matte", lift=0.15)
    p.add(box((0.026, 0.042, 0.016), (-0.112, 0, sea + 0.054), 0.003), "wood_light", "matte", lift=0.05)
    for y in (-0.012, 0.0, 0.012):
        p.add(box((0.002, 0.007, 0.007), (-0.1255, y, sea + 0.053), 0), "yellow", "flame")
    p.add(tube([(0.028, 0, sea + 0.044), (0.056, 0, sea + 0.062)], [0.0026, 0.0012], 5), "wood_light", "matte")
    for x, tall, wide in ((-0.090, 0.092, 0.027), (-0.048, 0.106, 0.034), (-0.004, 0.094, 0.028)):
        foot, top = sea + 0.026, sea + tall
        p.add(tube([(x, 0, foot), (x, 0, top)], [0.0026, 0.0015], 6), "wood_light", "matte", lift=0.05)
        for k in range(2):
            high = top - 0.005 - 0.031 * k
            span = wide * (0.72 + 0.28 * k)
            p.add(tube([(x + 0.002, -span, high), (x + 0.002, span, high)], 0.0013, 5), "wood_light", "matte")
            sail = [[(x + 0.003 + 0.011 * sin(pi * v) * (1 - 0.6 * u * u), u * span * (1 + 0.10 * v), high - 0.027 * v + 0.004 * v * (1 - u * u)) for u in (-1, -0.5, 0, 0.5, 1)] for v in (0, 0.25, 0.5, 0.75, 1)]
            p.add(cloth(sail, (-0.0012, 0, 0)), "white", "matte", lift=0.10)
        p.add(cloth([[(x - 0.020 * u, 0.002 * sin(u * 7), top + 0.001 - 0.010 * v) for u in (0, 0.33, 0.66, 1)] for v in (0, 1)], (0, 0.0012, 0)), "black" if x == -0.048 else "red", "matte", lift=0.05)
    peaks = [(-0.090, sea + 0.090), (-0.048, sea + 0.104), (-0.004, sea + 0.092), (0.056, sea + 0.062)]
    for (a, b), (c, d) in zip(peaks, peaks[1:]):
        p.add(tube([(a, 0, b), (c, 0, d)], 0.0007, 3), "leather", "matte")
    dice = random.Random(3)
    for _ in range(16):  # dalgaların köpüğü
        x, y = dice.uniform(-0.165, 0.030), dice.choice((1, -1)) * dice.uniform(0.042, 0.070)
        p.add(orb((dice.uniform(0.005, 0.010), 0.0030, 0.0018), (x, y, level(x, y) + 0.0006), 6, 3), "white", "matte", lift=0.15)
    return _done(p, glass)


# --- 7. Buz şatosu ---

def trophy_ice_castle():
    """Kar küresi: içinde ışıkları yanan buz şatosu, çamlar ve kardan adam."""
    p = Piece("trophy_ice_castle", smooth=50)
    p.add(turned([(0.128, 0), (0.132, 0.004), (0.132, 0.018), (0.122, 0.026), (0.112, 0.032), (0.112, 0.062), (0.118, 0.068), (0.118, 0.078), (0.104, 0.086), (0, 0.086)], 40), "blue_dark", "glaze", lift=0.12)
    p.add(ring(0.1225, 0.0042, (0, 0, 0.0265), 40, tube_sides=6), "silver", lift=0.05)
    p.add(ring(0.1185, 0.0040, (0, 0, 0.0735), 40, tube_sides=6), "silver", lift=0.05)
    for k in range(12):  # kaidenin çevresindeki kar taneleri
        a = TAU * (k + 0.5) / 12
        flake = joined([tube([(sin(q) * -0.0105, 0, cos(q) * -0.0105), (sin(q) * 0.0105, 0, cos(q) * 0.0105)], 0.0014, 4) for q in (0, pi / 3, 2 * pi / 3)])
        if 0.5 < k < 11.5 and abs((a + HALF) % TAU - 0) > 0.45 and abs((a + HALF) % TAU - TAU) > 0.45:
            p.add(placed(flake, (cos(a) * 0.1135, sin(a) * 0.1135, 0.0475), (0, 0, a + HALF)), "silver", lift=0.12)
    _label(p, (0, -0.1115, 0.038), 0.070, 0.020)
    z, r = 0.218, 0.146
    glass = ball(r, (0, 0, z), 36, 20)
    p.add(turned([(0.100, 0.086), (0.106, 0.092), (0.118, 0.112), (0.106, 0.122), (0.080, 0.124), (0.050, 0.132), (0.020, 0.137), (0, 0.138)], 30, wave=lambda a, q, h, k: (q, h + (0.006 * sin(a * 3 + 0.6) * (1 - q / 0.13) + 0.003 * sin(a * 5) if k > 2 else 0))), "white", "matte", lift=0.12)
    # Şato: üç kule, sur, yanan pencereler
    towers = ((0.026, 0.040, 0.030, 0.086, 0.052), (-0.030, 0.052, 0.021, 0.110, 0.046), (0.076, 0.030, 0.018, 0.056, 0.036))
    for x, y, q, high, roof in towers:
        p.add(turned([(q * 1.08, 0.118), (q, 0.126), (q * 0.94, 0.122 + high * 0.86), (q * 1.16, 0.122 + high * 0.93), (q * 1.16, 0.122 + high), (q * 0.9, 0.122 + high), (0, 0.122 + high)], 16, (x, y, 0)), "diamond", "glaze", lift=-0.02)
        p.add(placed(spun(box((q * 0.42, q * 0.26, 0.007), (0, -q * 1.05, 0), 0), 8), (x, y, 0.1245 + high)), "diamond", "glaze", lift=0.05)
        p.add(turned([(q * 0.98, 0), (q * 0.62, roof * 0.34), (q * 0.30, roof * 0.70), (0, roof)], 14, (x, y, 0.121 + high)), "blue", "glaze", lift=0.10)
        p.add(orb(0.0034, (x, y, 0.122 + high + roof), 6, 4), "gold", lift=0.10)
        p.add(placed(turned([(0, 0), (q * 0.62, -0.001), (q * 0.40, 0.006), (0, 0.011)], 9), (x, y, 0.121 + high + roof * 0.40)), "white", "matte", lift=0.15)
    for x, y, high in ((0.024, 0.0085, 0.164), (0.034, 0.0105, 0.186), (-0.032, 0.0305, 0.176), (-0.026, 0.0305, 0.206), (0.077, 0.0115, 0.156)):
        p.add(ball((0.0042, 0.0026, 0.0066), (x, y, high), 7, 4), "yellow", "flame")
    p.add(ball((0.0095, 0.006, 0.017), (0.027, 0.0095, 0.134), 10, 6), "blue_dark", "matte", lift=0.05)
    for x, y, tall in ((-0.082, 0.024, 0.064), (0.092, -0.012, 0.050), (-0.060, 0.054, 0.052)):  # çamlar
        for k in range(3):
            q, h0 = 0.021 * (1 - 0.24 * k) * tall / 0.055, 0.124 + tall * (0.16 + 0.25 * k)
            p.add(turned([(q * 0.4, h0 + 0.002), (q, h0), (q * 0.42, h0 + tall * 0.24), (0, h0 + tall * 0.36)], 9, (x, y, 0)), "teal", "matte", lift=0.0)
            p.add(turned([(q * 0.66, h0 + tall * 0.135), (q * 0.36, h0 + tall * 0.27), (0, h0 + tall * 0.375)], 9, (x, y, 0)), "white", "matte", lift=0.15)
    # Kardan adam
    x, y = -0.040, -0.052
    p.add(ball((0.029, 0.028, 0.025), (x, y, 0.147), 16, 10), "white", "matte", lift=0.14)
    p.add(ball((0.0205, 0.020, 0.019), (x, y, 0.182), 14, 9), "white", "matte", lift=0.14)
    p.add(wire([(x, y - 0.018, 0.182), (x + 0.001, y - 0.032, 0.181), (x + 0.002, y - 0.042, 0.179)], [0.0045, 0.0030, 0.0006], 7, 2), "orange", "matte", lift=0.05)
    for s in (1, -1):
        p.add(orb(0.0031, (x + s * 0.0075, y - 0.0185, 0.189), 7, 4), "black", "glaze")
        p.add(wire([(x + s * 0.024, y, 0.155), (x + s * 0.042, y - 0.004, 0.168), (x + s * 0.054, y - 0.006, 0.184)], [0.0022, 0.0018, 0.0010], 5, 2), "wood_dark", "matte")
        p.add(tube([(x + s * 0.043, y - 0.004, 0.169), (x + s * 0.056, y - 0.004, 0.170)], [0.0015, 0.0007], 4), "wood_dark", "matte")
    for k in range(5):
        a = -0.8 + 0.4 * k
        p.add(orb(0.0015, (x + sin(a) * 0.0105, y - 0.0190, 0.176 - 0.004 * cos(a)), 5, 3), "black", "matte")
    for h0 in (0.142, 0.153):
        p.add(orb(0.0028, (x, y - 0.0275, h0), 6, 4), "black", "matte")
    p.add(ring(0.0175, 0.0052, (x, y, 0.1665), 16, tube_sides=7, squash=(1.05, 1.05)), "red", "matte", lift=0.05)
    p.add(cloth([[(x + 0.010 + 0.009 * u + 0.004 * v, y - 0.0215 - 0.006 * v, 0.166 - 0.028 * v) for u in (0, 1)] for v in (0, 0.5, 1)], (0, 0.003, 0)), "red", "matte", lift=0.05)
    p.add(turned([(0, 0.1955), (0.0235, 0.1955), (0.0240, 0.1975), (0.0150, 0.1990), (0.0140, 0.2170), (0.0148, 0.2180), (0, 0.2185)], 16, (x, y, 0)), "black", "matte", lift=0.10)
    p.add(band([(0.0146, 0.1995), (0.0162, 0.1995), (0.0160, 0.2040), (0.0144, 0.2040)], 16, (x, y, 0)), "red", "matte", lift=0.10)
    dice = random.Random(9)
    for _ in range(46):  # savrulan kar
        a, b, q = dice.uniform(0, TAU), dice.uniform(-0.30, 1.4), dice.uniform(0.070, 0.132)
        p.add(orb(dice.uniform(0.0020, 0.0040), (cos(a) * cos(b) * q, sin(a) * cos(b) * q, z + sin(b) * q), 6, 3), "white", "flame", tones=lambda v, t, way: 0.8)
    return _done(p, glass, fit=0.90, out=0.007)


# --- 8. Oyuncak şatosu ---

def trophy_toy_castle():
    """Askerin kurma anahtarı, trampetinin üstünde; bagetleri de yanında."""
    p = Piece("trophy_toy_castle", smooth=50)
    r, tall = 0.122, 0.128
    p.add(turned([(r - 0.004, 0.012), (r - 0.004, tall - 0.012)], 40), "blue", "glaze", lift=0.06)
    for low, high in ((0.0, 0.026), (tall - 0.026, tall)):
        p.add(band([(r - 0.008, low), (r + 0.004, low), (r + 0.007, low + 0.004), (r + 0.007, high - 0.004), (r + 0.004, high), (r - 0.008, high)], 40), "red", "glaze", lift=0.04)
        for z in (low + 0.0035, high - 0.0035):
            p.add(ring(r + 0.0062, 0.0020, (0, 0, z), 40, tube_sides=5), "gold", lift=0.06)
    p.add(turned([(r - 0.006, tall - 0.005), (r * 0.6, tall - 0.004), (0, tall - 0.004)], 40), "cream", "matte", lift=0.14)
    n = 10
    for k in range(n):  # davulun ipleri ve deri tokaları
        a, b = TAU * k / n, TAU * (k + 0.5) / n
        q = r + 0.0035
        for c, e, low, high in ((a, b, 0.022, tall - 0.022), (b, a + TAU / n, tall - 0.022, 0.022)):
            p.add(tube([(cos(c + (e - c) * t) * q, sin(c + (e - c) * t) * q, low + (high - low) * t) for t in (0, 0.5, 1)], 0.0026, 5), "cream", "matte", lift=0.02)
        at = lambda shape: placed(placed(shape, (0, -q - 0.0015, tall * 0.40)), rot=(0, 0, b + HALF))
        p.add(at(domed([(-0.0075, 0.012), (0.0075, 0.012), (0.0045, -0.012), (-0.0045, -0.012)], 0.0040, 0.0010, (0, 0))), "leather", "matte", lift=0.08)
    star = lambda q: [(sin(TAU * i / 10) * (q if i % 2 == 0 else q * 0.45), cos(TAU * i / 10) * (q if i % 2 == 0 else q * 0.45)) for i in range(10)]
    for k in range(n):
        a = TAU * k / n
        p.add(placed(placed(domed(star(0.0125), 0.0024, 0.0018, (0, 0)), (0, -r + 0.0040, tall * 0.62)), rot=(0, 0, a + HALF)), "gold", lift=0.06)
    for s in (1, -1):  # bagetler
        stick = [Vector((-s * 0.150, 0.030 - 0.0, 0)), Vector((s * 0.160, -0.046, 0))]
        z = tall + 0.0065 + (0.0125 if s < 0 else 0)
        way = [stick[0] + (stick[1] - stick[0]) * t + Vector((0, 0, z)) for t in (0, 0.25, 0.85, 0.93)]
        p.add(tube(way, [0.0070, 0.0066, 0.0045, 0.0040], 9), "wood_light", "matte", lift=0.04)
        p.add(ball(0.0105, stick[0] + (stick[1] - stick[0]) * 0.96 + Vector((0, 0, z + 0.003)), 12, 8), "wood_light", "matte", lift=0.08)
        p.add(tube([stick[0] + (stick[1] - stick[0]) * t + Vector((0, 0, z)) for t in (0.03, 0.09)], 0.0076, 9), "red", "matte", lift=0.04)
    # Anahtar
    y = 0.030
    p.add(turned([(0.040, 0), (0.042, 0.004), (0.036, 0.012), (0.026, 0.016), (0.0225, 0.028), (0, 0.030)], 24, (0, y, tall - 0.005)), "gold_dark", lift=0.05)
    p.add(tube([(0, y, tall + 0.02), (0, y, tall + 0.175)], 0.0125, 14), "gold", lift=0.02)
    for z in (tall + 0.052, tall + 0.142):
        p.add(ring(0.0145, 0.0058, (0, y, z), 18, tube_sides=7), "gold", lift=0.10)
    top = tall + 0.205
    for s in (1, -1):
        wing = [(s * a, y, top + b) for a, b in ((0.010, 0.010), (0.052, 0.044), (0.108, 0.048), (0.138, 0.0), (0.108, -0.048), (0.052, -0.044), (0.010, -0.010))]
        p.add(wire(wing, [0.0110, 0.0125, 0.0135, 0.0140, 0.0135, 0.0125, 0.0110], 10, 4), "gold", lift=0.03)
    p.add(ball((0.028, 0.021, 0.028), (0, y, top), 18, 10), "gold", lift=0.05)
    cabochon(p, "ruby", 0.011, (0, y - 0.018, top), FACE)
    return _done(p, fit=0.98, out=0.007)


# --- 9. Simyacı ---

def trophy_alchemist_castle():
    """Kaynayan iksir balonu, kıvrık ayaklı demirin üstünde; altında ispirto ocağı, yanında küçük şişe."""
    p = Piece("trophy_alchemist_castle", smooth=50)
    z, r = 0.232, 0.108
    for k in range(3):
        a = TAU * (k + 0.25) / 3
        at = lambda q, h: (cos(a) * q, sin(a) * q * 0.92, h)
        p.add(wire([at(0.088, 0.130), at(0.108, 0.080), at(0.104, 0.034), at(0.122, 0.0085), at(0.138, 0.012), at(0.136, 0.028), at(0.124, 0.026)], [0.0072, 0.0066, 0.0064, 0.0074, 0.0062, 0.0052, 0.0058], 8, 4), "iron", lift=0.08)
    p.add(ring(0.089, 0.0078, (0, 0, 0.132), 32, tube_sides=7), "iron", lift=0.10)
    p.add(turned([(0.040, 0), (0.044, 0.004), (0.044, 0.010), (0.038, 0.014), (0.042, 0.030), (0.036, 0.044), (0.018, 0.050), (0.016, 0.058), (0, 0.058)], 24), "gold", lift=0.02)
    p.add(ring(0.0425, 0.0026, (0, 0, 0.022), 24, tube_sides=5), "gold", lift=0.12)
    flame(p, (0, 0, 0.056), 0.060, 0.014, 2)
    # Balon ve içindeki
    level = z + 0.012
    p.add(turned([(0, z - r + 0.005), (0.046, z - 0.092), (0.080, z - 0.064), (0.099, z - 0.028), (0.1025, z), (0.1015, level - 0.002), (0.096, level + 0.001), (0.050, level - 0.001), (0, level)], 32), "emerald", "jewel", lift=0.16)
    glass = placed(_blown([(0, -r), (0.050, -0.096), (0.086, -0.066), (0.106, -0.028), (0.108, 0.010), (0.098, 0.046), (0.072, 0.078), (0.042, 0.098), (0.031, 0.114), (0.030, 0.168), (0.040, 0.174), (0.040, 0.184), (0.028, 0.186)]), (0, 0, z))
    p.add(turned([(0, 0.160), (0.0255, 0.162), (0.0265, 0.184), (0.0300, 0.196), (0, 0.197)], 16, (0, 0, z)), "wood_light", "matte", lift=0.02)
    skull = lambda shape: placed(shape, (0, 0, z + 0.222))  # tıpanın kurukafası
    p.add(skull(ball((0.027, 0.029, 0.026), (0, 0, 0.004), 18, 11)), "cream", "glaze", lift=0.08)
    p.add(skull(box((0.030, 0.030, 0.020), (0, -0.004, -0.021), 0.006)), "cream", "glaze", lift=0.04)
    for s in (1, -1):
        p.add(skull(ball((0.0080, 0.005, 0.0088), (s * 0.0105, -0.0245, 0.002), 10, 6)), "black", "matte", lift=-0.1)
        p.add(skull(orb((0.0030, 0.002, 0.0030), (s * 0.0100, -0.0290, 0.003), 7, 4)), "green", "flame")
    p.add(skull(ball((0.0028, 0.003, 0.0048), (0, -0.0272, -0.008), 7, 5)), "black", "matte", lift=-0.1)
    for x in (-0.0075, 0.0, 0.0075):
        p.add(skull(box((0.0014, 0.003, 0.011), (x, -0.0190, -0.0235), 0)), "black", "matte", lift=-0.1)
    p.add(ring(0.0315, 0.0036, (0, 0, z + 0.122), 20, tube_sides=6), "leather", "matte")
    p.add(ring(0.0315, 0.0030, (0, 0, z + 0.129), 20, tube_sides=6), "leather", "matte", lift=0.06)
    dice = random.Random(5)
    for _ in range(20):  # kabarcıklar: sıvının içinde ve yüzünde
        a, q, up = dice.uniform(0, TAU), dice.uniform(0.0, 0.074), dice.uniform(0.002, 0.050)
        p.add(ball(dice.uniform(0.005, 0.0125), (cos(a) * q * (1 - up * 5), sin(a) * q * (1 - up * 5), level + up), 10, 6), "green", "flame", tones=lambda v, t, way: 0.62 + 0.22 * way.z)
    # Künye
    tag = lambda shape: placed(shape, (0.030, -0.092, z + 0.076), (-0.90, 0.16, 0.18))
    p.add(wire([(0.020, -0.028, z + 0.120), (0.030, -0.052, z + 0.112), (0.034, -0.074, z + 0.098)], 0.0014, 4, 3), "leather", "matte")
    p.add(tag(plate([(-0.026, -0.030), (0.026, -0.030), (0.026, 0.012), (0.013, 0.026), (-0.013, 0.026), (-0.026, 0.012)], 0.0035, 0.001)), "cream", "matte", lift=0.10)
    p.add(tag(ring(0.0040, 0.0014, (0, -0.0040, 0.016), 10, FACE, 4)), "gold")
    p.add(tag(placed(domed(smooth_outline([(-0.0060, -0.021), (0.0060, -0.021), (0.0068, -0.0135), (0.0135, -0.007), (0.0130, 0.002), (0.0070, 0.008), (-0.0070, 0.008), (-0.0130, 0.002), (-0.0135, -0.007), (-0.0068, -0.0135)], 2), 0.0032, 0.0006, (0, -0.005)), (0, -0.0012, 0))), "black", "matte", lift=-0.05)
    for s in (1, -1):
        p.add(tag(orb((0.0037, 0.0012, 0.0040), (s * 0.0055, -0.0052, -0.0035), 7, 4)), "cream", "matte", lift=0.10)
        p.add(tag(box((0.0012, 0.0015, 0.0060), (s * 0.0024, -0.0050, -0.0185), 0)), "cream", "matte", lift=0.10)
    # Yandaki küçük şişe
    x, y = 0.176, -0.044
    p.add(turned([(0, 0.004), (0.026, 0.005), (0.034, 0.016), (0.034, 0.036), (0.026, 0.042), (0, 0.043)], 18, (x, y, 0)), "amethyst", "jewel", lift=0.16)
    vial = placed(_blown([(0, 0), (0.030, 0.001), (0.038, 0.014), (0.038, 0.040), (0.026, 0.060), (0.013, 0.070), (0.012, 0.086), (0.017, 0.088), (0.017, 0.093), (0.011, 0.094)], 20), (x, y, 0))
    p.add(turned([(0, 0.076), (0.0105, 0.077), (0.0105, 0.094), (0.0130, 0.104), (0, 0.105)], 12, (x, y, 0)), "wood_light", "matte")
    p.add(ring(0.0130, 0.0022, (x, y, 0.074), 14, tube_sides=5), "purple", "matte", lift=0.10)
    return _done(p, glass, vial)


# --- 10. Ejderha ---

def _scale_plate(wide, tall):
    """Ortası sırtlı, ucu aşağı bakan pul; -Y'ye bakar."""
    line = [(-wide, tall * 0.15), (-wide * 0.55, tall * 0.62), (0, tall * 0.78), (wide * 0.55, tall * 0.62), (wide, tall * 0.15), (wide * 0.62, -tall * 0.42), (0, -tall * 0.78), (-wide * 0.62, -tall * 0.42)]
    verts = [Vector((x, 0.004, z)) for x, z in line] + [Vector((x * 0.72, -0.0055, z * 0.72 - tall * 0.04)) for x, z in line] + [Vector((0, -0.0085, -tall * 0.10))]
    faces = [[i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i] for i in range(8)] + [[8 + i, 8 + (i + 1) % 8, 16] for i in range(8)]
    return verts, faces


def trophy_dragon_castle():
    """Çatlamış ejderha yumurtası, altın yuvada; içeriden biri bakıyor."""
    p = Piece("trophy_dragon_castle", smooth=50)
    dice = random.Random(2)
    p.add(turned([(0.178, 0), (0.172, 0.012), (0.140, 0.036), (0.092, 0.058), (0, 0.062)], 28, squash=(1, 0.72), wave=lambda a, q, h, k: (q * (1 + 0.03 * sin(a * 5) + 0.02 * sin(a * 9 + 1)), h)), "gold", lift=-0.04)
    for k in range(70):  # yuvanın paraları
        a, q = dice.uniform(0, TAU), 0.082 + 0.094 * dice.random() ** 0.8
        up = max(0.060 - 0.62 * max(0, q - 0.092), 0.006)
        tilt = (0.46 * sin(a) * -1 + dice.uniform(-0.25, 0.25), 0.46 * cos(a) + dice.uniform(-0.25, 0.25), 0)
        at = (cos(a) * q, sin(a) * q * 0.70, up + 0.009)
        coin = turned([(0, 0), (0.0185, 0.0), (0.0190, 0.0045), (0.0165, 0.0058), (0, 0.0062)], 11)
        p.add(placed(coin, at, tilt), "gold" if k % 3 else "gold_dark", lift=0.03)
    for a, q, color, size in ((3.9, 0.134, "ruby", 0.015), (5.35, 0.140, "sapphire", 0.014), (4.65, 0.150, "emerald", 0.013), (0.35, 0.140, "amethyst", 0.013), (2.7, 0.142, "sapphire", 0.012)):
        gem = [Vector((x, y, z)) for x, y, z in ((0, 0, -1.0), *((cos(TAU * i / 6), sin(TAU * i / 6), 0.0) for i in range(6)), *((cos(TAU * i / 6) * 0.6, sin(TAU * i / 6) * 0.6, 0.55) for i in range(6)))]
        faces = [[0, 1 + (i + 1) % 6, 1 + i] for i in range(6)] + [[1 + i, 1 + (i + 1) % 6, 7 + (i + 1) % 6, 7 + i] for i in range(6)] + [list(range(7, 13))]
        verts = [gem[i] for f in faces for i in f]
        faces = [list(range(sum(len(g) for g in faces[:k]), sum(len(g) for g in faces[:k + 1]))) for k in range(len(faces))]
        p.add(placed((verts, faces), (cos(a) * q, sin(a) * q * 0.72, max(0.060 - 0.62 * (q - 0.092), 0.01) + size * 0.8), (0.5, 0.3, a), size), color, "jewel", tones=[0.30 + 0.45 * ((k * 0.37) % 1) for k in range(len(faces))])
    base, tall, wide, n = 0.044, 0.330, 0.126, 28
    lid = ((0, -0.050, base + 0.050), (-0.30, 0.05, 0))  # yukarı itilmiş kapak

    def radius(t):
        return wide * sin(pi * t ** 0.82) ** 0.72 if 0 < t < 1 else 0.0

    def crack(a):
        return 0.555 + 0.030 * sin(a * 7 + 0.5) + 0.026 * (2 * abs((a * 9 / TAU) % 1 - 0.5) - 0.5) * 2
    for (at, tilt), below in ((((0, 0, base), (0, 0, 0)), True), (lid, False)):
        rings = []
        for thin in (1.0, 0.925):
            rows = []
            for i in range(11):
                s = i / 10
                rows.append([])
                for k in range(n):
                    a = TAU * k / n
                    t = crack(a) * s if below else crack(a) + (1 - crack(a)) * s
                    rows[-1].append(Vector((cos(a) * radius(t) * thin, sin(a) * radius(t) * thin, t * tall)))
            rings.append(rows if thin == 1.0 else rows[::-1])
        outer, inner = rings
        loops = outer + inner if below else outer[::-1] + inner[::-1]  # dış yüz, çatlağın kenarı, iç yüz
        verts = [v for line in loops for v in line]
        faces = [[n * r + k, n * r + (k + 1) % n, n * (r + 1) + (k + 1) % n, n * (r + 1) + k] for r in range(len(loops) - 1) for k in range(n)]
        names = ["red_dark"] * (10 * n) + ["cream"] * n + ["purple"] * (10 * n)
        p.add(placed((verts, faces), at, tilt), names, "glaze", lift=0.04)
        for row, t in enumerate((0.08, 0.155, 0.235, 0.315, 0.395, 0.470) if below else (0.655, 0.735, 0.810, 0.880, 0.940)):
            around = max(round(TAU * radius(t) / 0.056), 4)
            lean = (radius(t + 0.03) - radius(t - 0.03)) / (0.06 * tall)
            for k in range(around):
                a = TAU * (k + 0.5 * (row % 2)) / around
                size = TAU * radius(t) / around * 0.60
                one = placed(_scale_plate(size, 0.034 if t < 0.9 else 0.026), (0, -radius(t) - 0.004, t * tall), (lean * 0.85 - 0.16, 0, 0))
                p.add(placed(placed(one, rot=(0, 0, a)), at, tilt), ("red", "orange", "red")[(row + k) % 3], "glaze", lift=-0.02)
    p.add(ball((0.100, 0.100, 0.080), (0, 0.004, base + 0.186), 20, 12), "black", "matte", lift=-0.25)
    for s in (1, -1):  # içeriden bakan gözler ve kabuğa tutunan pençeler
        p.add(ball((0.0270, 0.016, 0.0290), (s * 0.038, -0.088, base + 0.226), 18, 11), "yellow", "flame", tones=lambda v, t, way: 0.52)
        p.add(ball((0.0070, 0.006, 0.0215), (s * 0.035, -0.1015, base + 0.225), 10, 7), "black", "glaze", lift=-0.1)
        p.add(orb((0.0045, 0.003, 0.0055), (s * 0.035 + 0.008, -0.1065, base + 0.236), 7, 4), "white", "flame", tones=lambda v, t, way: 0.95)
        for k in range(3):
            a = -HALF + s * (0.62 + 0.17 * k)
            edge = crack(a % TAU)
            at = lambda q, up: (cos(a) * q, sin(a) * q, base + edge * tall + up)
            q = radius(edge)
            p.add(wire([at(q * 0.86, -0.004), at(q * 0.97, 0.013), at(q + 0.009, 0.004), at(q + 0.010, -0.014)], [0.0090, 0.0100, 0.0088, 0.0070], 8, 3), "green", "matte", lift=0.08)
            p.add(wire([at(q + 0.010, -0.012), at(q + 0.013, -0.024), at(q + 0.008, -0.032)], [0.0058, 0.0038, 0.0006], 6, 2), "cream", "glaze", lift=0.06)
    return _done(p, fit=0.92, out=0.007)


CATALOG = {"hideout": {make.__name__: make for make in (
    trophy_cat_castle, trophy_goose_manor, trophy_clock_tower, trophy_portrait_house, trophy_opera_castle,
    trophy_pirate_fort, trophy_ice_castle, trophy_toy_castle, trophy_alchemist_castle, trophy_dragon_castle)}}
