"""Odanın duvar dibinde duran eşyalar: giysi yığını, açık bavul, gülle ve kalkan, oyuncaklar.

`heaps.py`deki yığınlarla aynı yeri kaplarlar: başlangıç ortaları, zemin z = 0, duvar +Y'de; en yüksek yerleri 42 cm'dir.
Çalınabilen hiçbir eşyaya benzemezler: altın, mücevher, kılıç ve miğfer burada yoktur.
"""
import random
from math import atan2, cos, pi, sin

from clockworks import circle, plate
from gilding import HALF, Piece, Vector, box, curve, finish, joined, orb, placed, ring, tube, turned, wire
from hideaways import cloth
from joinery import heart
from lines import draw_drawers, draw_nightcap, draw_shirt, sack
from pegs import _arrow

FLAT = (-HALF, 0, 0)  # XZ düzleminde çizilen levha sırtüstü yatar


def _star(r, inner=0.46):
    return [(cos(HALF + pi * k / 5) * (r if k % 2 == 0 else r * inner), sin(HALF + pi * k / 5) * (r if k % 2 == 0 else r * inner)) for k in range(10)]


class _Laid:
    """Asılı çizilen giysiyi (`lines.py`) yere serer: önü yukarı bakar, altındakinin biçimini alır."""

    def __init__(self, p, at, turn, scale, ground, flat=0.55):
        self.p, self.at, self.turn, self.scale, self.ground, self.flat = p, at, turn, scale, ground, flat

    def add(self, shape, *how, **more):
        c, s, out = cos(self.turn), sin(self.turn), []
        for v in shape[0]:
            x, y, high = v.x * self.scale, (v.z + 0.28) * self.scale, -v.y * self.scale
            x, y = self.at[0] + x * c - y * s, self.at[1] + x * s + y * c
            out.append(Vector((x, y, self.ground(x, y) + self.at[2] + high * self.flat + 0.006 * sin(x * 31 + y * 17))))
        self.p.add((out, *shape[1:]), *how, **more)


def _crumple(p, at, size, top, rows, sides, band):
    """Buruşmuş kumaş: ortası `at`, yarı boyları `size`; `top` her yerdeki yüksekliği, `band` sıranın rengini verir."""
    verts = [Vector((*at, top(*at)))]
    for j in range(1, rows + 1):
        for k in range(sides):
            a, r = 2 * pi * (k + 0.5 * (j % 2)) / sides, (j / rows) ** 0.9
            edge = 1 + 0.07 * sin(a * 5 + 1) + 0.05 * sin(a * 8)
            x, y = at[0] + size[0] * r * edge * cos(a), at[1] + size[1] * r * edge * sin(a)
            verts.append(Vector((x, y, top(x, y) if j < rows else -0.003)))
    faces, paint = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)], [band(0)] * sides
    for j in range(rows - 1):
        paint += [band(j + 1)] * sides * 2
        a, b, s = 1 + j * sides, 1 + (j + 1) * sides, (j + 1) % 2
        for k in range(sides):
            m = (k + 1) % sides
            faces += ([[a + k, b + k, a + m], [a + m, b + k, b + m]] if s == 0 else [[a + k, b + k, b + m], [a + k, b + m, a + m]])
    p.add((verts, faces), paint, "matte", tones=lambda v, t, w: 0.10 + 0.40 * t + 0.24 * w.z)


def _slipper(p, at, turn, lean=0.0):
    """Tavşan kulaklı terlik; burnu -Y'ye bakar."""
    put = lambda shape: placed(placed(shape, (0, 0, 0), (0, lean, 0)), at, (0, 0, turn))
    fur = lambda v, t, w: 0.40 + 0.34 * t
    p.add(put(tube([(0, 0.105, 0.014), (0.002, 0.045, 0.014), (0.003, -0.040, 0.014), (0, -0.100, 0.014)], [0.040, 0.044, 0.052, 0.042], 10, 0.34)), "cream", "matte", lift=-0.04)
    p.add(put(orb((0.054, 0.076, 0.046), (0, -0.050, 0.034), 12, 7)), "pink", "matte", tones=fur)
    p.add(put(orb((0.036, 0.016, 0.026), (0, 0.022, 0.036), 10, 5)), "black", "matte", tones=lambda v, t, w: 0.18)  # ağzı
    for s in (-1, 1):
        ear = tube([(s * 0.020, -0.028, 0.070), (s * 0.030, 0.002, 0.108), (s * 0.044, 0.036, 0.126), (s * 0.052, 0.066, 0.116)], [0.010, 0.019, 0.018, 0.007], 7, 0.5)
        p.add(put(ear), "pink", "matte", tones=fur)
        p.add(put(orb((0.0066, 0.0050, 0.0080), (s * 0.021, -0.112, 0.050), 6, 4)), "black", "glaze")
    p.add(put(orb((0.0085, 0.0065, 0.0060), (0, -0.1255, 0.036), 7, 4)), "red", "matte", lift=0.10)


def clothes():
    """Giysi yığını: buruşmuş pike, çizgili fanila, kalpli don, ponponlu takke, tek çorap, tavşanlı terlikler."""
    p = Piece("heap_clothes", smooth=65)

    def top(x, y):
        far = min(((x + 0.06) / 0.66) ** 2 + ((y + 0.02) / 0.34) ** 2, 1.0)
        folds = 0.20 * sin(x * 15 + 3 * sin(y * 9)) + 0.12 * sin(y * 27 + x * 8)
        return 0.165 * (1 - far) ** 0.70 * (1 + folds)
    _crumple(p, (-0.06, -0.02), (0.66, 0.34), top, 11, 40, lambda j: "white" if j in (8, 9) else "blue")
    draw_shirt(_Laid(p, (-0.290, -0.020, 0.028), 0.55, 0.70, top))
    draw_drawers(_Laid(p, (0.230, 0.040, 0.034), -0.30, 0.66, top))
    draw_nightcap(_Laid(p, (0.480, -0.180, 0.032), 0.95, 0.72, top, 0.75))
    # Tek çorap, yığından yere iner
    path = curve([(0.020, -0.120), (0.030, -0.230), (0.050, -0.330), (0.085, -0.385), (0.150, -0.400)], 3)
    path = [Vector((q[0], q[1], 0)) for q in path]
    wide = [0.036] * 8 + [0.040, 0.043, 0.042, 0.038, 0.022]
    paint = ["yellow" if k % 4 in (0, 1) else "green" for k in range(12)]
    for k in range(12):
        ends = [(q.x, q.y, top(q.x, q.y) + 0.022) for q in path[k:k + 2]]
        p.add(tube(ends, wide[k:k + 2], 9, 0.46), paint[k], "matte", lift=0.02, tones=lambda v, t, w: 0.34 + 0.32 * t)
    _slipper(p, (-0.420, -0.435, 0.0), 0.35)
    _slipper(p, (-0.255, -0.455, 0.0), -0.30, 0.10)
    return finish([p], reach=0.08)


def _folded(p, at, size, color, stripe=None, turn=0.0):
    """Katlanmış giysi: üst üste iki kat, kenarları yuvarlak."""
    w, d, t = size
    for k in range(2):
        p.add(box((w, d, t * 0.54), (at[0], at[1], at[2] + t * (0.27 + 0.48 * k)), t * 0.22, (0, 0, turn)), color, "matte", lift=0.04 * k, tones=lambda v, t_, w_: 0.36 + 0.34 * t_)
    for u in (-0.30, -0.10, 0.10, 0.30) if stripe else ():
        p.add(placed(box((0.018, d * 0.99, 0.004), (u * w, 0, t * 1.02), 0), at, (0, 0, turn)), stripe, "matte", lift=0.04)


def luggage():
    """Misafirin bavulu: açık kalmış, içinden çorap sarkan, üstü etiketli; yanında şapka kutusu ve şemsiye."""
    p = Piece("heap_luggage", smooth=35)
    x0, y0, w, d, h, wall = -0.300, 0.020, 0.600, 0.290, 0.120, 0.014

    def tray(put, color, h=h):
        """Bavulun yarısı: tabanı ve dört kenarı; ağzı +Z'ye bakar."""
        p.add(put(box((w - 0.008, d - 0.008, 0.016), (0, 0, 0.006), 0.004)), color, "matte")
        for s in (-1, 1):
            p.add(put(box((w, wall, h), (0, s * (d - wall) / 2, h / 2), 0.004)), color, "matte")
            p.add(put(box((wall, d, h), (s * (w - wall) / 2, 0, h / 2), 0.004)), color, "matte")
            for q in (-1, 1):  # köşe takviyeleri
                p.add(put(box((0.050, 0.046, h + 0.008), (s * (w / 2 - 0.020), q * (d / 2 - 0.018), h / 2), 0.010)), "leather", "matte", lift=-0.10)
        p.add(put(box((w - 2 * wall, d - 2 * wall, 0.004), (0, 0, 0.018), 0)), "cream", "matte")
    tray(lambda shape: placed(shape, (x0, y0, 0)), "teal")
    # Kapak arkaya yaslanır.
    lid = lambda shape: placed(placed(shape, (0, d / 2, 0), (0, 0, 0)), (x0, y0 + d / 2 - 0.004, h), (HALF * 1.04, 0, 0))
    tray(lid, "teal", 0.062)
    for s in (-1, 1):  # kapağın içindeki çapraz lastikler
        p.add(lid(placed(box((0.300, 0.020, 0.005), (0, 0, 0.026), 0), (0, 0, 0), (0, 0, s * 0.80))), "red", "matte", lift=0.04)
    p.add(lid(orb((0.017, 0.017, 0.008), (0, 0, 0.030), 9, 4)), "gold_dark", "matte")
    # İçindekiler
    _folded(p, (x0 - 0.170, y0 + 0.004, 0.022), (0.200, 0.225, 0.118), "white", "blue", 0.05)
    _folded(p, (x0 + 0.045, y0 + 0.016, 0.022), (0.195, 0.215, 0.096), "yellow", None, -0.08)
    _folded(p, (x0 + 0.050, y0 + 0.010, 0.118), (0.160, 0.180, 0.044), "purple", "white", 0.20)
    p.add(tube([(x0 + 0.215, y0 + 0.075, 0.105), (x0 + 0.215, y0 - 0.050, 0.120)], [0.040, 0.046], 10, 0.9), "pink", "matte")
    for k in range(3):
        p.add(ring(0.040 - 0.011 * k, 0.0035, (x0 + 0.215, y0 - 0.0505, 0.120), 11, (HALF, 0, 0), 4, (1.0, 0.9)), "white", "matte", lift=0.04)
    # Önden sarkan çizgili çorap
    path = [(x0 - 0.055, y0 - 0.050, 0.132), (x0 - 0.055, y0 - 0.120, 0.142), (x0 - 0.055, y0 - 0.160, 0.122), (x0 - 0.053, y0 - 0.168, 0.085), (x0 - 0.048, y0 - 0.170, 0.050), (x0 - 0.022, y0 - 0.174, 0.028), (x0 + 0.018, y0 - 0.178, 0.022)]
    for k in range(6):
        p.add(tube(path[k:k + 2], [0.030, 0.030], 9, 0.42), "red" if k % 2 else "white", "matte", lift=0.04, tones=lambda v, t, w_: 0.36 + 0.32 * t)
    p.add(orb((0.026, 0.013, 0.014), path[-1], 8, 5), "red", "matte", lift=0.04)
    # Sapı, kilitleri, etiketleri
    front = y0 - d / 2
    p.add(wire([(x0 + 0.075, front, 0.070), (x0 + 0.085, front - 0.034, 0.052), (x0 + 0.155, front - 0.040, 0.047), (x0 + 0.225, front - 0.034, 0.052), (x0 + 0.235, front, 0.070)], 0.0095, 6, 3), "leather", "matte", lift=0.04)
    for s in (-1, 1):
        p.add(box((0.040, 0.012, 0.044), (x0 + s * 0.250 - (0.02 if s > 0 else 0), front - 0.004, h - 0.022), 0.004), "steel", "matte", lift=0.04)
    p.add(plate(circle(0.036, 14, squash=0.86), 0.004, 0.0015, (x0 - 0.150, front + 0.001, 0.052), (0, 0.20, 0)), "orange", "matte", lift=0.04)
    p.add(plate(_star(0.024), 0.006, 0.0015, (x0 - 0.150, front + 0.001, 0.052), (0, 0.20, 0)), "white", "matte", lift=0.06)
    p.add(placed(plate(heart(0.030, n=14), 0.004, 0.0015), (x0 + 0.010, front + 0.001, 0.040), (0, -0.15, 0)), "red", "matte", lift=0.06)
    # Şapka kutusu
    hx, hy, r, tall = 0.360, 0.080, 0.165, 0.200
    p.add(turned([(0, 0.003), (r, 0.0), (r, tall), (0, tall)], 22, (hx, hy, 0)), "pink", "matte", tones=lambda v, t, w_: 0.42 + 0.26 * t)
    p.add(joined([placed(box((0.020, 0.005, tall - 0.050), (0, -r, tall / 2 - 0.022), 0), (hx, hy, 0), (0, 0, 2 * pi * k / 12)) for k in range(12)]), "white", "matte", lift=0.04)
    p.add(turned([(r * 1.050, tall - 0.045), (r * 1.060, tall - 0.040), (r * 1.060, tall + 0.008), (r * 1.010, tall + 0.018), (0, tall + 0.022)], 22, (hx, hy, 0)), "red_dark", "matte", lift=0.10)
    for a in (0.5, 0.5 + HALF):  # kurdelesi
        p.add(placed(box((r * 2.05, 0.024, 0.005), (0, 0, tall + 0.022), 0), (hx, hy, 0), (0, 0, a)), "yellow", "matte")
    for s in (-1, 1):
        loop = curve([(0, 0, 0), (s * 0.050, -0.010, 0.040), (s * 0.090, -0.004, 0.026), (s * 0.070, 0.004, 0.002), (0, 0, 0)], 3)
        p.add(placed(tube([tuple(q) for q in loop], [0.010] + [0.016] * (len(loop) - 2) + [0.010], 6, 0.45), (hx, hy, tall + 0.030), (0, 0, 0.35)), "yellow", "matte", lift=0.04)
    p.add(orb((0.016, 0.014, 0.014), (hx, hy, tall + 0.034), 8, 5), "yellow", "matte", lift=0.08)
    # Kapalı şemsiye, önde yatar
    a = Vector((0.050, -0.360, 0.036))
    way = Vector((1.0, 0.24, 0.0)).normalized()
    turn = (0, HALF, atan2(way.y, way.x))
    flutes = lambda ang, q, z, k: (q * (1 + 0.14 * sin(ang * 6 + z * 14)), z)
    p.add(placed(turned([(0, 0.0), (0.010, 0.004), (0.014, 0.040), (0.036, 0.120), (0.044, 0.300), (0.030, 0.400), (0.040, 0.420), (0.026, 0.424), (0, 0.410)], 18, wave=flutes), tuple(a), turn), "blue_dark", "matte", lift=0.06)
    p.add(placed(ring(0.0395, 0.0055, (0, 0, 0.215), 14), tuple(a), turn), "yellow", "matte", lift=0.04)
    p.add(tube([tuple(a - way * 0.045), tuple(a + way * 0.010)], [0.005, 0.007], 7), "steel", "matte")
    hook = [a + way * 0.405, a + way * 0.500, a + way * 0.555 + Vector((0.008, -0.020, 0)), a + way * 0.555 + Vector((0.014, -0.066, -0.004)), a + way * 0.505 + Vector((0.016, -0.080, -0.006))]
    p.add(wire([tuple(q) for q in hook], 0.0125, 7, 3), "wood", "matte", lift=0.06)
    return finish([p], reach=0.08)


def arms():
    """Cephanelik köşesi: çatılmış gülleler, tahta kalkan, ok demeti, yay, barut fıçısı."""
    p = Piece("heap_arms", smooth=45)
    r, x0, y0 = 0.064, -0.460, -0.020
    step = 2 * r + 0.001
    for layer, count in enumerate((3, 2, 1)):
        for row in range(count):
            for k in range(count - row):
                x = x0 + (k + row / 2 - (count - 1) / 2) * step
                y = y0 - ((count - 1) / 3 - row) * step * 0.866
                p.add(orb(r, (x, y, r + 0.018 + layer * step * 0.816), 13, 8), "iron", "matte", lift=-0.12, tones=lambda v, t, w: 0.10 + 0.24 * t + 0.34 * max(w.z, 0) ** 3)
    # Güllelerin üçgen tahtası
    out = 1.62 * step
    corner = [(x0 + out * 1.10 * cos(a), y0 + 0.004 + out * 1.10 * sin(a)) for a in (HALF, HALF + 2 * pi / 3, HALF + 4 * pi / 3)]
    for i in range(3):
        (ax, ay), (bx, by) = corner[i], corner[(i + 1) % 3]
        a = atan2(by - ay, bx - ax)
        p.add(box((((bx - ax) ** 2 + (by - ay) ** 2) ** 0.5 + 0.02, 0.030, 0.036 + 0.004 * i), ((ax + bx) / 2, (ay + by) / 2, 0.018 + 0.004 * i), 0.005, (0, 0, a)), "wood", "matte", lift=0.02 * i)
    # Duvara yaslanan kalkan
    put = lambda shape: placed(shape, (-0.050, 0.185, 0.196), (HALF - 0.24, 0, 0))
    p.add(put(turned([(0, -0.012), (0.186, -0.012), (0.196, 0.0), (0.186, 0.010), (0.100, 0.026), (0, 0.032)], 26)), "red_dark", "matte", lift=0.10)
    p.add(put(turned([(0.170, 0.008), (0.196, 0.004), (0.203, 0.008), (0.200, 0.018), (0.176, 0.021)], 26)), "wood_dark", "matte", lift=0.14)
    p.add(put(turned([(0.052, 0.024), (0.052, 0.036), (0.036, 0.056), (0, 0.064)], 14)), "iron", "matte", lift=0.10)
    p.add(put(joined([orb((0.0085, 0.0085, 0.0060), (0.187 * cos(a), 0.187 * sin(a), 0.021), 6, 3) for a in (2 * pi * k / 8 for k in range(8))])), "iron", "matte", lift=0.16)
    for k in range(4):  # yıldız kolları
        arm = tube([(0, 0.056, 0.026), (0, 0.110, 0.026), (0, 0.160, 0.016)], [0.022, 0.015, 0.003], 6, 0.35)
        p.add(put(placed(arm, (0, 0, 0), (0, 0, HALF * k + HALF / 2))), "cream", "matte", lift=0.04)
    # Ok demeti
    tail, tip = Vector((0.690, -0.205, 0.052)), Vector((0.150, -0.330, 0.040))
    way = (tail - tip).normalized()
    side = Vector((-way.y, way.x, 0))
    for i, (u, high, slip) in enumerate(((-0.040, -0.020, 0.00), (-0.012, -0.022, 0.03), (0.016, -0.020, -0.02), (0.044, -0.022, 0.02), (-0.026, 0.004, -0.03), (0.002, 0.005, 0.01), (0.030, 0.004, -0.01), (0.004, 0.028, 0.02))):
        off = side * u + Vector((0, 0, high)) + way * slip
        spread = side * u * 0.5
        _arrow(p, tip + off + spread, tail + off + spread, ("red", "white", "teal")[i % 3])
        head = placed(turned([(0, -0.040), (0.0055, -0.024), (0.0165, 0.0), (0.0060, 0.004), (0.0055, 0.018), (0, 0.018)], 6), tuple(tip + off + spread), tuple((way).to_track_quat("Z", "Y").to_euler()))
        p.add(head, "steel", "matte")
    mid = tip.lerp(tail, 0.46)
    for k in (-1, 0, 1):
        p.add(placed(ring(0.056, 0.0065, (0, 0, 0), 14, squash=(1.0, 0.66)), tuple(mid + way * 0.013 * k), tuple(way.to_track_quat("Z", "Y").to_euler())), "wood_light", "matte", lift=0.06)
    # Yay
    bow = [(-0.700, -0.300, 0.016), (-0.640, -0.330, 0.016), (-0.500, -0.448, 0.016), (-0.330, -0.490, 0.018), (-0.160, -0.470, 0.016), (0.010, -0.370, 0.016), (0.070, -0.345, 0.016)]
    line = curve(bow, 3)
    p.add(tube([tuple(q) for q in line], [0.006 + 0.010 * sin(pi * k / (len(line) - 1)) for k in range(len(line))], 7), "wood", "matte", lift=0.06)
    p.add(tube([bow[0], bow[-1]], 0.0032, 4), "cream", "matte", lift=0.06)
    p.add(tube([(-0.375, -0.4835, 0.018), (-0.330, -0.490, 0.018), (-0.285, -0.4875, 0.018)], 0.0205, 8), "leather", "matte", lift=0.06)
    # Barut fıçısı
    kx, ky = 0.380, 0.120
    p.add(turned([(0, 0.0), (0.092, 0.0), (0.108, 0.050), (0.114, 0.110), (0.108, 0.170), (0.092, 0.220), (0.080, 0.220), (0.078, 0.208), (0, 0.208)], 16, (kx, ky, 0)), "wood", "matte")
    p.add(joined([ring(q, 0.0085, (kx, ky, z), 16, tube_sides=4) for q, z in ((0.104, 0.040), (0.1135, 0.085), (0.1135, 0.138), (0.104, 0.182))]), "iron", "matte", lift=0.04)
    p.add(orb((0.015, 0.015, 0.012), (kx, ky, 0.210), 8, 4), "wood_dark", "matte", lift=0.10)
    p.add(wire([(kx, ky, 0.214), (kx + 0.020, ky - 0.010, 0.258), (kx + 0.066, ky - 0.030, 0.262), (kx + 0.090, ky - 0.046, 0.232)], 0.0060, 5, 3), "cream", "matte")
    p.add(placed(plate(circle(0.040, 14), 0.005, 0.0015), (kx - 0.018, ky - 0.1105, 0.110), (0, 0, -0.16)), "black", "matte", lift=-0.05)
    p.add(placed(plate(_star(0.026), 0.008, 0.002), (kx - 0.018, ky - 0.1105, 0.110), (0, 0, -0.16)), "orange", "matte", lift=0.10)
    p.add(orb(r, (0.250, -0.110, r), 13, 8), "iron", "matte", lift=-0.12, tones=lambda v, t, w: 0.10 + 0.24 * t + 0.34 * max(w.z, 0) ** 3)
    return finish([p], reach=0.08)


def toys():
    """Oyuncaklar: halka kulesi, küpler, tekerlekli ördek, topaç, misketler."""
    p = Piece("heap_toys", smooth=42)
    paint = lambda v, t, w: 0.42 + 0.30 * t
    # Halka kulesi
    x, y = -0.500, 0.050
    p.add(turned([(0, 0), (0.145, 0), (0.150, 0.010), (0.145, 0.024), (0, 0.026)], 20, (x, y, 0)), "wood_light", "matte")
    z = 0.026
    for q, color in ((0.090, "red"), (0.078, "orange"), (0.066, "yellow"), (0.054, "green"), (0.043, "blue")):
        p.add(ring(q, 0.031, (x + 0.004 * sin(z * 60), y, z + 0.028), 18, tube_sides=8), color, "matte", tones=paint)
        z += 0.056
    p.add(tube([(x, y, 0.02), (x, y, z + 0.010)], 0.016, 8), "wood_light", "matte")
    p.add(orb(0.034, (x, y, z + 0.026), 12, 8), "red", "matte", tones=paint)
    # Yere düşmüş halka
    p.add(ring(0.062, 0.028, (-0.270, -0.140, 0.028), 18, tube_sides=8), "purple", "matte", tones=paint)
    # Küpler
    for bx, by, bz, a, color, face in ((-0.090, 0.130, 0.0, 0.20, "red", "star"), (0.120, 0.120, 0.0, -0.14, "blue", "heart"), (0.012, 0.130, 0.178, 0.42, "yellow", "dot"), (0.060, -0.330, 0.0, 0.70, "green", "star")):
        size = 0.176 if bz < 0.1 else 0.160
        put = lambda shape: placed(shape, (bx, by, bz), (0, 0, a))
        p.add(put(box((size, size, size), (0, 0, size / 2), 0.014)), color, "matte", tones=paint)
        for k in range(4):
            badge = {"star": _star(size * 0.30), "heart": heart(size * 0.26, n=16), "dot": circle(size * 0.25, 16)}[face]
            p.add(put(placed(placed(plate(badge, 0.006, 0.002), (0, -size / 2, size / 2)), (0, 0, 0), (0, 0, HALF * k))), "white", "matte", lift=0.04)
        p.add(put(placed(plate({"star": heart(size * 0.26, n=16), "heart": _star(size * 0.30), "dot": _star(size * 0.30)}[face], 0.006, 0.002), (0, 0, size), FLAT)), "white", "matte", lift=0.04)
    # Tekerlekli ördek
    put = lambda shape: placed(shape, (0.500, -0.060, 0.0), (0, 0, 0.50))
    p.add(put(box((0.250, 0.110, 0.022), (0, 0, 0.052), 0.006)), "teal", "matte", tones=paint)
    for s in (-1, 1):
        for q in (-1, 1):
            p.add(put(placed(turned([(0, -0.012), (0.036, -0.012), (0.042, -0.006), (0.042, 0.006), (0.036, 0.012), (0, 0.012)], 14), (s * 0.080, q * 0.070, 0.042), (HALF, 0, 0))), "red", "matte", tones=paint)
            p.add(put(orb((0.010, 0.006, 0.010), (s * 0.080, q * 0.083, 0.042), 7, 4)), "yellow", "matte")
    p.add(put(orb((0.100, 0.066, 0.062), (0.008, 0, 0.118), 14, 9)), "yellow", "matte", tones=paint)
    p.add(put(tube([(0.085, 0, 0.130), (0.115, 0, 0.158), (0.128, 0, 0.176)], [0.036, 0.024, 0.006], 8)), "yellow", "matte", tones=paint)
    p.add(put(orb((0.052, 0.050, 0.050), (-0.076, 0, 0.198), 13, 8)), "yellow", "matte", tones=paint)
    p.add(put(tube([(-0.118, 0, 0.192), (-0.146, 0, 0.190), (-0.166, 0, 0.194)], [0.024, 0.024, 0.012], 8, 0.42)), "orange", "matte", tones=paint)
    for s in (-1, 1):
        p.add(put(orb((0.0085, 0.0060, 0.0100), (-0.102, s * 0.0375, 0.215), 7, 5)), "black", "glaze")
        p.add(put(orb((0.052, 0.014, 0.032), (0.022, s * 0.062, 0.124), 10, 6)), "orange", "matte", lift=0.04)
    p.add(put(wire([(-0.125, 0, 0.052), (-0.200, -0.020, 0.010), (-0.230, -0.110, 0.006), (-0.160, -0.170, 0.006), (-0.070, -0.150, 0.006)], 0.0042, 4, 4)), "cream", "matte")
    p.add(put(orb(0.018, (-0.062, -0.148, 0.018), 8, 5)), "red", "matte", lift=0.04)
    # Topaç: yan yatmış
    put = lambda shape: placed(shape, (-0.420, -0.350, 0.074), (1.02, 0.30, 0.2))
    p.add(put(turned([(0, -0.100), (0.006, -0.096), (0.030, -0.052)], 16)), "blue", "matte", tones=paint)
    p.add(put(turned([(0.030, -0.052), (0.086, -0.008)], 16)), "white", "matte", tones=paint)
    p.add(put(turned([(0.086, -0.008), (0.092, 0.004), (0.080, 0.018)], 16)), "red", "matte", tones=paint)
    p.add(put(turned([(0.080, 0.018), (0.030, 0.034), (0.014, 0.040), (0.012, 0.090), (0.019, 0.098), (0.012, 0.106), (0, 0.108)], 16)), "yellow", "matte", tones=paint)
    for mx, my, q, color in ((-0.160, -0.420, 0.020, "blue"), (-0.215, -0.370, 0.017, "green"), (-0.110, -0.350, 0.017, "red"), (0.230, -0.400, 0.018, "orange"), (-0.060, -0.450, 0.016, "purple")):
        p.add(orb(q, (mx, my, q), 9, 6), color, "glaze", lift=0.06)
    return finish([p], reach=0.08)


def _spoon(p, bowl, way, long, bend=0.0):
    """Teneke kaşık: çukuru `bowl` noktasında, sapı `way` yönünde; `bend` sapın ne kadar eğrildiği."""
    bowl, way = Vector(bowl), Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(way)
    rows = [[tuple(bowl - way * q + side * wide * u - up * (deep * (1 - u * u))) for u in (-1, -0.5, 0, 0.5, 1)] for q, wide, deep in ((-0.046, 0.011, 0.003), (-0.022, 0.030, 0.010), (0.008, 0.034, 0.013), (0.034, 0.024, 0.008), (0.048, 0.009, 0.002))]
    p.add(cloth(rows, tuple(up * -0.004)), "steel", "matte", lift=0.08)
    p.add(wire([bowl + way * 0.040, bowl + way * (0.04 + long * 0.45) + up * bend * 0.5, bowl + way * (0.04 + long * 0.8) + up * bend, bowl + way * (0.04 + long) + up * bend * 0.7], [0.0062, 0.0058, 0.0074, 0.0098], 6, 3, squash=0.6), "steel", "matte", lift=0.08)


def escape():
    """Zindandakinin gizli işi: kaşıkla kazılırken kayaya dayanmış çukur, boyuna göre fazla merdiven, toprak yığını, yarım
    ekmek, mum. Çukurun dibi bilerek kayadır: oyuncu oradan kaçılacağını sanmasın."""
    p, dice = Piece("heap_escape", smooth=55), random.Random(5)
    soil = lambda v, t, w: 0.15 + 0.18 * t + 0.08 * sin(v.x * 31 + v.y * 17) * sin(v.y * 27) + 0.16 * w.z
    # Çukur: ağzına toprak yığılmış, dibinde kaşığın diş geçiremediği kaya
    hole = Vector((0.300, -0.070, 0.0))
    lip = lambda a, r, z, k: (r * (1 + 0.045 * sin(a * 3 + 0.6) + 0.030 * sin(a * 7 + k)), z * (1 + 0.22 * sin(a * 4 + 1.3) + 0.14 * sin(a * 9)) if z > 0.01 else z)
    p.add(turned([(0.405, -0.004), (0.355, 0.034), (0.300, 0.074), (0.262, 0.066), (0.238, 0.030), (0.226, 0.006)], 26, tuple(hole), wave=lip), "leather", "matte", tones=soil)
    # Dibinde ortada koca bir kaya, çevresinde toprağa gömülü taşlar: tek parça düz taş mavi ışıkta su gibi duruyordu
    p.add(turned([(0.240, 0.0085), (0.120, 0.0060), (0, 0.0060)], 13, tuple(hole)), "leather", "matte", lift=-0.16)
    rough = lambda a, r, z, k: (r * (1 + 0.10 * sin(a * 2 + 0.7) + 0.07 * sin(a * 5 + 2.0)), z + 0.003 * sin(a * 3 + r * 40))
    p.add(turned([(0.128, 0.002), (0.118, 0.018), (0.098, 0.0235), (0.050, 0.0215), (0, 0.0205)], 11, tuple(hole), wave=rough), "stone", "matte", tones=lambda v, t, w: 0.30 + 0.10 * sin(v.x * 41 + 1.0) * sin(v.y * 37) - 0.22 * (1 - w.z))
    for k in range(11):
        a, r = 2 * pi * (k + dice.uniform(-0.18, 0.18)) / 11, dice.uniform(0.172, 0.190)
        size = dice.uniform(0.030, 0.044)
        p.add(placed(orb((size, size * dice.uniform(0.72, 0.92), dice.uniform(0.014, 0.022)), sides=7), hole + Vector((cos(a) * r, sin(a) * r, 0.008)), (0, 0, a + dice.uniform(-0.6, 0.6))), "stone", "matte", lift=dice.uniform(-0.16, 0.10))
    for k, (x, y, turn) in enumerate(((-0.055, -0.035, 0.5), (-0.035, -0.050, 0.6), (-0.012, -0.060, 0.4), (0.060, 0.010, 2.0), (0.075, -0.010, 2.2), (0.010, 0.050, 1.2))):  # kaşığın çizikleri
        at, way = hole + Vector((x, y, 0.0215)), Vector((cos(turn), sin(turn), 0)) * 0.032
        p.add(tube([tuple(at - way), tuple(at + way)], 0.0028, 4), "stone", "matte", lift=0.30)
    _spoon(p, tuple(hole + Vector((0.070, -0.105, 0.036))), (-0.94, 0.30, 0.10), 0.120, 0.055)
    # Çatal bıçak sapından merdiven
    feet = [Vector((hole.x + s * 0.075, hole.y + 0.120, 0.010)) for s in (-1, 1)]
    lean = Vector((0.02, 0.230, 0.300))
    for s, foot in zip((-1, 1), feet):
        p.add(wire([foot, foot + lean * 0.5 + Vector((s * 0.004, 0, 0)), foot + lean * (1.0 if s < 0 else 0.93)], [0.0130, 0.0120, 0.0125], 7, 2), "wood", "matte")
    for q in (0.22, 0.50, 0.78):
        a, b = (foot + lean * q for foot in feet)
        p.add(tube([tuple(a - Vector((0.022, 0, 0))), tuple(b + Vector((0.022, 0.0, 0.006)))], 0.0085, 6), "wood_light", "matte")
        for at in (a, b):  # bağcık düğümü
            p.add(orb((0.0165, 0.0175, 0.0140), tuple(at), 7, 4), "cream", "matte")
    # Kazılan toprak
    top = lambda x, y: max(0.0, 0.215 * (1 - min(((x + 0.440) / 0.330) ** 2 + ((y - 0.020) / (0.270 if y > 0.02 else 0.330)) ** 2, 1.0)) ** 1.15 * (1 + 0.06 * sin(x * 33) * sin(y * 29)))
    verts, faces, rows, sides = [Vector((-0.440, 0.020, top(-0.440, 0.020)))], [], 6, 22
    for j in range(1, rows + 1):
        for k in range(sides):
            a, r = 2 * pi * (k + 0.5 * (j % 2)) / sides, (j / rows) ** 0.92 * (1 + 0.04 * sin(k * 2.1))
            x, y = -0.440 + cos(a) * r * 0.322, 0.020 + sin(a) * r * (0.262 if sin(a) > 0 else 0.322)
            verts.append(Vector((x, y, top(x, y) if j < rows else -0.003)))
    faces = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)]
    for j in range(rows - 1):
        a, b, s = 1 + j * sides, 1 + (j + 1) * sides, (j + 1) % 2
        for k in range(sides):
            m = (k + 1) % sides
            faces += ([[a + k, b + k, a + m], [a + m, b + k, b + m]] if s == 0 else [[a + k, b + k, b + m], [a + k, b + m, a + m]])
    p.add((verts, faces), "leather", "matte", tones=soil)
    for i in range(15):  # taşlar
        a, r = i * 2.4, 0.24 + 0.13 * dice.random()
        x, y = -0.440 + cos(a) * r, 0.020 + sin(a) * r * 0.86
        size = dice.uniform(0.016, 0.034)
        p.add(placed(orb((size, size * 0.85, size * 0.68), (0, 0, 0), 6, 4), (x, min(y, 0.27), top(x, y) + size * 0.35), (0.3 * i, 0, i)), "stone", "matte", lift=-0.12)
    _spoon(p, (-0.420, -0.015, 0.205), (0.34, -0.10, 0.92), 0.150)
    # Teneke tabakta ısırılmış ekmek, yanında maşrapa
    dish = Vector((-0.420, -0.440, 0.0))
    p.add(turned([(0, 0.004), (0.066, 0.004), (0.098, 0.018), (0.104, 0.017), (0.070, 0.000), (0, 0.000)], 20, tuple(dish)), "iron", "matte", lift=0.10)
    loaf = turned([(0.058, 0.0), (0.066, 0.016), (0.056, 0.038), (0.030, 0.050), (0, 0.052)], 18, squash=(1.0, 0.70), wave=lambda a, r, z, k: (r * (0.62 if abs(a - 0.5) < 0.42 else 1.0), z))
    p.add(placed(loaf, (dish.x, dish.y, 0.006), (0, 0, 0.7)), "wood_light", "matte", tones=lambda v, t, w: 0.44 + 0.26 * t + 0.10 * w.z)
    for k in range(3):
        p.add(placed(box((0.046, 0.005, 0.004), (0, 0, 0), 0.0015), (dish.x - 0.014 + 0.017 * k, dish.y - 0.010 + 0.014 * k, 0.0555 - 0.003 * abs(k - 1)), (0, 0, 2.2)), "cream", "matte")
    mug = Vector((-0.235, -0.400, 0.0))
    p.add(turned([(0, 0.0), (0.036, 0.0), (0.038, 0.004), (0.036, 0.072), (0.040, 0.076), (0.036, 0.078), (0.032, 0.070), (0.031, 0.018), (0, 0.016)], 16, tuple(mug)), "iron", "matte", lift=0.10)
    p.add(wire([mug + Vector((0.034, -0.008, 0.062)), mug + Vector((0.066, -0.016, 0.054)), mug + Vector((0.064, -0.015, 0.026)), mug + Vector((0.034, -0.008, 0.016))], 0.0048, 6, 3), "iron", "matte", lift=0.10)
    # Çukurun ağzında erimiş mum
    foot = Vector((0.020, -0.215, 0.022))
    p.add(turned([(0.050, -0.012), (0.044, 0.003), (0.026, 0.010), (0.022, 0.014), (0.021, 0.060), (0.017, 0.066), (0, 0.062)], 12, tuple(foot), wave=lambda a, r, z, k: (r * (1 + 0.10 * sin(a * 3 + k * 0.7)), z)), "cream", "matte", lift=0.05)
    p.add(tube([tuple(foot + Vector((0, 0, 0.060))), tuple(foot + Vector((0.002, 0, 0.078)))], 0.0028, 4), "black", "matte")
    # Kaçış planı
    at = lambda u, v: (0.560 + 0.200 * (u - 0.5) * cos(0.5) - 0.150 * (v - 0.5) * sin(0.5), -0.440 + 0.200 * (u - 0.5) * sin(0.5) + 0.150 * (v - 0.5) * cos(0.5), 0.006 + 0.016 * (2 * u - 1) ** 4 + 0.010 * v ** 3)
    p.add(cloth([[at(u / 5, v) for u in range(6)] for v in (0, 0.5, 1.0)], (0, 0, -0.002)), "cream", "matte", lift=0.02)
    over = lambda u, v: Vector(at(u, v)) + Vector((0, 0, 0.0025))
    p.add(tube([over(0.16 + 0.11 * k, 0.32 + 0.16 * sin(k * 1.4)) for k in range(5)], 0.0024, 3), "red", "matte")
    for s in (-1, 1):
        p.add(tube([over(0.80 - 0.07, 0.62 - 0.10 * s), over(0.80 + 0.07, 0.62 + 0.10 * s)], 0.0030, 3), "red", "matte")
    return finish([p], reach=0.08)


CATALOG = {"decor": {"heap_clothes": clothes, "heap_luggage": luggage, "heap_arms": arms, "heap_toys": toys, "heap_escape": escape}}
