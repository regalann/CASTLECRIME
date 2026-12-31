"""Denizin bastığı mahzenin duvar dibine yığdıkları: ıslak kum, mercanlar, kabuklar, yosun, şişede mektup.

Ölçüleri heaps.py ile birdir: başlangıç yığının ortası, zemin z = 0, duvar +Y'dedir; kum alçak ve gevşektir.
"""
from math import atan2, cos, exp, pi, sin

from gilding import HALF, Piece, Vector, finish, orb, placed, tube, turned, wire
from heaps import _mound, _top
from hideaways import cloth
from litter import _puff
from music_room import smooth_outline


def _branch(p, foot, way, long, r, color, left, turn):
    """Çatallanan mercan dalı: her çatalda kısalır, incelir; uçları açık renk düğmedir."""
    foot, way = Vector(foot), Vector(way).normalized()
    side = way.cross(Vector((cos(turn), sin(turn), 0.25))).normalized()
    end = foot + way * long
    p.add(wire([foot - way * r * 0.8, foot.lerp(end, 0.5) + side * long * 0.10, end], [r, r * 0.84, r * 0.74], 6, 2 if left else 1), color, "matte", tones=lambda v, t, w: 0.34 + 0.22 * t + 0.42 * max(v.z, 0.0))
    if left == 0:
        p.add(orb((r * 1.02, r * 1.02, r * 1.02), tuple(end), 6, 3), color, "matte", lift=0.24)
        return
    for s, open_ in ((-1, 0.78), (1, 0.62)):
        _branch(p, end, way + side * s * open_ + Vector((0, 0, 0.10)), long * (0.74 if s > 0 else 0.62), r * 0.74, color, left - 1, turn + 1.9 * s)


def _fan(p, foot, wide, tall, color):
    """Yelpaze mercanı: açılan damarların arasında ince kemerler."""
    foot = Vector(foot)
    at = lambda u, h: foot + Vector((sin(u) * h * wide, 0.030 * sin(u * 3.0) * h + 0.10 * h * h, cos(u) * h * tall))
    for k in range(9):
        u = (k - 4) * 0.235
        top = 0.88 + 0.12 * cos(k * 2.4)
        p.add(wire([foot + Vector((0, 0, -0.03)), at(u * 0.75, 0.34), at(u * 0.94, 0.68), at(u, top)], [0.0125, 0.0100, 0.0075, 0.0055], 5, 2), color, "matte", tones=lambda v, t, w: 0.30 + 0.26 * t + 0.5 * max(v.z, 0.0))
    for h in (0.36, 0.52, 0.68, 0.82):
        p.add(tube([tuple(at((k / 8 - 0.5) * 1.88 * (0.70 + 0.30 * min(h / 0.68, 1.0)), h + 0.012 * (k % 2))) for k in range(9)], 0.0046, 4), color, "matte", lift=0.06)


def _sponge(p, at, r, tall, lean):
    """Boru süngeri: ağzı açık, dudağı kıvrık."""
    shape = turned([(r * 0.70, -0.03), (r * 0.80, tall * 0.35), (r * 0.98, tall * 0.92), (r * 1.06, tall), (r * 0.94, tall * 1.03), (r * 0.66, tall * 0.97), (r * 0.50, tall * 0.70), (0, tall * 0.66)], 12, lobes=0, wave=lambda a, rr, z, k: (rr * (1 + 0.05 * sin(a * 3 + z * 30)), z))
    p.add(placed(shape, at, lean), "yellow", "matte", tones=lambda v, t, w: 0.34 + 0.30 * t + 0.35 * max(v.z - 0.10, 0.0))


def coral():
    p = Piece("heap_coral", smooth=60)
    top = _top(lambda x, y: 0.035 * sin(x * 22 + 4 * sin(y * 7)) + 0.10 * exp(-((x + 0.26) ** 2 + (y - 0.05) ** 2) * 18), 0.150)
    _mound(p, top, "cream", lambda v, t, w: 0.17 + 0.08 * sin(v.x * 22 + 4 * sin(v.y * 7) + 1.1) + 0.06 * w.z, 9, 30)
    on = lambda x, y, up=0.0: Vector((x, y, top(x, y) + up))

    # Pembe çalı: aynı kökten dört gövde; yanında küçük bir turuncusu
    root = on(-0.300, 0.060, -0.014)
    for k, (way, long, r, deep) in enumerate((((-0.12, 0.10, 1.0), 0.125, 0.0290, 3), ((0.62, -0.05, 0.80), 0.095, 0.0240, 2), ((-0.78, -0.12, 0.72), 0.100, 0.0240, 2), ((0.05, -0.60, 0.72), 0.075, 0.0210, 2))):
        _branch(p, tuple(root + Vector((way[0], way[1], 0)) * 0.022), way, long, r, "pink", deep, 0.3 + 1.7 * k)
    root = on(-0.560, 0.075, -0.012)
    for k, way in enumerate(((-0.45, 0.0, 1.0), (0.40, -0.12, 0.9), (0.0, -0.65, 0.7))):
        _branch(p, tuple(root + Vector((way[0], way[1], 0)) * 0.014), way, 0.070, 0.0170, "orange", 2, 1.2 + 2.1 * k)
    _fan(p, on(0.340, 0.130, -0.005), 0.300, 0.330, "purple")
    for x, y, r, tall, lean in ((0.030, 0.090, 0.046, 0.225, (0.08, -0.08, 0)), (0.115, 0.050, 0.038, 0.160, (0.16, 0.22, 0)), (-0.035, 0.010, 0.034, 0.115, (0.30, -0.26, 0)), (0.060, -0.010, 0.027, 0.080, (0.42, 0.10, 0))):
        _sponge(p, tuple(on(x, y, -0.012)), r, tall, lean)

    # Beyin mercanı: kıvrım kıvrım yarım küre
    at = on(0.230, -0.150, -0.034)
    p.add(turned([(0.124, 0.0), (0.135, 0.034), (0.122, 0.076), (0.087, 0.108), (0.041, 0.124), (0, 0.126)], 40, tuple(at), wave=lambda a, r, z, k: (r * (1 + 0.055 * sin(a * 10 + 2.2 * sin(k * 1.7))), z + 0.007 * sin(a * 10 + k * 2.6))), "teal", "matte", tones=lambda v, t, w: 0.26 + 0.42 * t)

    # Deniz minaresi: sivri uçlu, sarmal kabuk
    shell = turned([(0.010, 0.0), (0.036, 0.018), (0.046, 0.042), (0.034, 0.060), (0.037, 0.072), (0.026, 0.092), (0.028, 0.102), (0.017, 0.120), (0.018, 0.128), (0.006, 0.150), (0, 0.156)], 16, wave=lambda a, r, z, k: (r * (1 + 0.05 * cos(a - k)), z + 0.006 * sin(a)))
    p.add(placed(shell, tuple(on(-0.130, -0.330, 0.030)), (1.32, 0.10, 0.85), 1.25), "cream", "matte", tones=lambda v, t, w: 0.44 + 0.34 * t)
    p.add(placed(orb((0.030, 0.015, 0.018), (0, 0, 0), 8, 5), tuple(on(-0.105, -0.355, 0.026)), (0, 0.3, 0.85)), "orange", "matte", lift=0.04)
    # Taraklar
    for x, y, a, lean, r, color in ((-0.400, -0.215, 2.4, 0.30, 0.066, "orange"), (0.430, -0.200, 0.5, 0.42, 0.074, "pink"), (0.060, -0.420, 1.3, 0.12, 0.054, "cream")):
        ribbed = turned([(0, 0.0), (r, 0.004, 0.10), (r * 0.80, 0.016, 0.10), (r * 0.40, 0.026, 0.06), (0, 0.029)], 36, lobes=9, squash=(1.0, 0.88))
        where = on(x, y, 0.004 + r * 0.45 * sin(lean))
        # Yelpaze gibi dilimli; menteşesinde iki kulak
        p.add(placed(ribbed, tuple(where), (lean, 0, a)), color, "matte", tones=lambda v, t, w, c=where, turn=a: 0.40 + 0.20 * cos(9 * (atan2(v.y - c.y, v.x - c.x) - turn)) + 0.12 * w.z)
        for s in (-1, 1):
            p.add(placed(orb((r * 0.20, r * 0.13, r * 0.08), (s * r * 0.20, r * 0.86, 0.006), 6, 3), tuple(where), (lean, 0, a)), color, "matte", lift=-0.04)
    # Kumda uyuyan denizyıldızı
    arm = []
    for k in range(5):
        a = HALF + 2 * pi * k / 5
        arm += [(cos(a) * 0.094, sin(a) * 0.094), (cos(a + pi / 5) * 0.040, sin(a + pi / 5) * 0.040)]
    p.add(placed(_puff(smooth_outline(arm, 3), 0.004, 0.020, loops=(1.0, 0.86, 0.50)), tuple(on(-0.555, -0.120, 0.004)), (0.10, -0.24, 0.5)), "red", "matte", lift=0.08)

    # Yosun: kumun üstüne serilmiş, ucu kıvrık şeritler
    for x, y, a, long, wide, lift in ((-0.190, -0.120, -1.95, 0.360, 0.040, 0.00), (-0.120, -0.090, -1.45, 0.300, 0.034, 0.10), (0.520, 0.050, -0.95, 0.300, 0.036, 0.04), (0.560, 0.080, -0.40, 0.210, 0.030, 0.12), (-0.600, 0.060, -2.60, 0.200, 0.030, 0.06)):
        rows = [[], []]
        for k in range(10):
            q = k / 9
            turn = a + 0.55 * sin(q * 5.0 + x * 9)
            cx, cy = x + cos(a) * long * q + 0.030 * sin(q * 7 + y * 20) * -sin(a), y + sin(a) * long * q + 0.030 * sin(q * 7 + y * 20) * cos(a)
            half = wide * 0.5 * (0.55 + 0.45 * sin(pi * min(q * 1.15 + 0.10, 1.0))) * (1 - 0.7 * max(q - 0.85, 0) / 0.15)
            for s, row in ((-1, rows[0]), (1, rows[1])):
                px, py = cx - sin(turn) * half * s, cy + cos(turn) * half * s
                row.append((px, py, max(top(px, py), 0.0) + 0.010 + 0.008 * sin(q * 16 + s * 1.3)))
        p.add(cloth(rows, (0, 0, -0.0045)), "green", "matte", tones=lambda v, t, w, up=lift: 0.22 + up + 0.30 * t)

    # Yarısı kuma gömülü şişe, içinde rulo mektup
    where, how = tuple(on(0.545, -0.245, 0.024)), (1.12, 0.0, -0.75)
    p.add(placed(turned([(0, -0.055), (0.030, -0.055), (0.036, -0.046), (0.036, 0.030), (0.028, 0.050), (0.013, 0.064), (0.012, 0.086), (0.016, 0.088), (0.016, 0.096), (0.010, 0.097), (0, 0.097)], 14), where, how), "green", "glaze", lift=0.10)
    p.add(placed(turned([(0, 0.090), (0.0098, 0.090), (0.0108, 0.112), (0, 0.113)], 9), where, how), "wood_light", "matte")
    p.add(placed(turned([(0.0364, -0.026), (0.0376, -0.022), (0.0376, 0.018), (0.0364, 0.022)], 14), where, how), "cream", "matte", lift=0.06)
    return finish([p], reach=0.08)


CATALOG = {"decor": {"heap_coral": coral}}
