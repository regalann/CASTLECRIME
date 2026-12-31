"""Her odada duran marangoz işi: masalar, sandalyeler, tabure, çekmeceli dolaplar, duvar rafları.

Dış ölçüleri ve üstleri eskisi gibidir: seviye planı ganimeti ve tabağı üstlerine koyar, örtüler ("table_runners.gd") üstlerine
serilir. O yüzden hiçbirinin üstünden bir milimetreden çok bir şey çıkmaz. Şatoda onlarcası durur; her biri birkaç bin üçgendir.
"""
import random
from math import cos, pi, sin

from gilding import HALF, Piece, Vector, box, finish, orb, placed, ring, slab, tube, turned, wire
from hideaways import cloth

RISE = 0.0011  # m, damarla kakmanın tahtadan yüksekliği


class Wood(Piece):
    """Ahşabı odanın kapısı ve kirişleri kadar koyu tutan parça. Yana yatık ayakların altını yere düz keser."""
    stands = True
    facing = 0.0  # köşeleri Z çevresinde çevirir; `turn` düğümü çevirirdi, tek ağa bakanlar onu görmez

    def add(self, shape, color, kind="gilt", lift=0.0, tones=None):
        if self.facing:
            shape = placed(shape, rot=(0, 0, self.facing))
        if self.stands:
            shape = ([Vector((v[0], v[1], max(v[2], 0.0))) for v in shape[0]], shape[1])
        return super().add(shape, color, kind, lift - {"wood": 0.17, "wood_dark": 0.08, "wood_light": 0.10}.get(color, 0.0), tones)


# --- Tahta işçiliği ---

def inlay(p, outline, z, color="wood_dark", lift=0.0):
    """Tahtanın üstüne gömülü ince kakma; outline üstten bakınca (x, y) köşeleridir."""
    n = len(outline)
    verts = [Vector((x, y, h)) for h in (z - 0.004, z + RISE) for x, y in outline]
    p.add((verts, [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]), color, "matte", lift=lift)


def grain(p, dice, area, z, count, turn=False):
    """Tahtanın damarı: iki ucu sivri ince çizgiler ve bir budak. area: (x0, x1, y0, y1); turn: damar Y boyuncadır."""
    x0, x1, y0, y1 = area
    for _ in range(count):
        long = min(dice.uniform(0.10, 0.30), 0.8 * ((y1 - y0) if turn else (x1 - x0)))
        wide, bow = dice.uniform(0.0022, 0.0042), dice.uniform(-0.008, 0.008)
        line = [(-long / 2, 0), (0, bow - wide), (long / 2, 0), (0, bow + wide)]
        x, y = (dice.uniform(x0 + 0.02, x1 - 0.02), dice.uniform(y0 + long / 2, y1 - long / 2)) if turn else (dice.uniform(x0 + long / 2, x1 - long / 2), dice.uniform(y0 + 0.02, y1 - 0.02))
        inlay(p, [(x - b, y + a) if turn else (x + a, y + b) for a, b in line], z, lift=dice.uniform(-0.04, 0.12))


def heart(r, at=(0, 0), n=16):
    out = []
    for k in range(n):
        a = 2 * pi * k / n
        out.append((at[0] + r * sin(a) ** 3, at[1] + r * (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 16))
    return out


def board(long, wide, thick, dice, parts=3, wave=0.005, chamfer=0.010):
    """X boyunca, üstü z = 0'da düz duran elde yontulmuş tahta: iki yanı hafif dalgalıdır."""
    verts = []
    for k in range(parts + 1):
        x = long * (k / parts - 0.5)
        a, b = -wide / 2 + dice.uniform(0, wave), wide / 2 - dice.uniform(0, wave)
        if k in (0, parts):
            a, b = a + 0.004, b - 0.004
        e = chamfer
        verts += [Vector((x, y, z)) for y, z in ((a + e, 0), (b - e, 0), (b, -e), (b, -thick + e), (b - e, -thick), (a + e, -thick), (a, -thick + e), (a, -e))]
    faces = [[8 * i + j, 8 * i + (j + 1) % 8, 8 * i + 8 + (j + 1) % 8, 8 * i + 8 + j] for i in range(parts) for j in range(8)]
    return verts, faces + [list(range(8))[::-1], list(range(8 * parts, 8 * parts + 8))]


def beam(a, b, wide, narrow=None):
    """İki nokta arasında köşeli kiriş."""
    return tube([a, b], [wide * 0.7071, (narrow or wide) * 0.7071], 4)[:2]


def pull(p, at, way=0.0, color="gold_dark"):
    """Çekmece düğmesi; way: baktığı yönün dönüşü (Z), 0 ön."""
    p.add(placed(turned([(0.0250, 0), (0.0260, 0.004), (0.0120, 0.010), (0.0110, 0.018), (0.0215, 0.028), (0.0190, 0.038), (0, 0.042)], 10, (0, 0, 0), (HALF, 0, 0)), at, (0, 0, way)), color, "gilt", lift=0.04)


def drawer(p, wide, tall, at, way=0.0, knobs=1):
    """Pahlı, açık renk çekmece kapağı."""
    put = lambda shape: placed(shape, at, (0, 0, way))
    p.add(put(box((wide + 0.022, 0.012, tall + 0.022), (0, 0.004, 0), 0.004)), "wood_dark", "matte", lift=-0.10)
    p.add(put(box((wide, 0.026, tall), (0, -0.006, 0), 0.010)), "wood_light", "matte", lift=0.0)
    turn = lambda x, y: (at[0] + x * cos(way) - y * sin(way), at[1] + x * sin(way) + y * cos(way), at[2])
    for k in range(knobs):
        pull(p, turn(wide * ((k + 0.5) / knobs - 0.5) * (1.15 if knobs > 1 else 1), -0.018), way)


def round_rect(w, d, r, steps=4):
    """Köşeleri yuvarlak dikdörtgen, üstten bakınca saat yönünün tersine."""
    out = []
    for cx, cy, start in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 1), (-w / 2 + r, -d / 2 + r, 2), (w / 2 - r, -d / 2 + r, 3)):
        out += [(cx + cos(HALF * (start + k / steps)) * r, cy + sin(HALF * (start + k / steps)) * r) for k in range(steps + 1)]
    return out


def stacked(rows):
    """[(çevre, z)] sıralarını alttan üste birleştirir."""
    n = len(rows[0][0])
    verts = [Vector((x, y, z)) for line, z in rows for x, y in line]
    faces = [[n * k + i, n * k + (i + 1) % n, n * k + n + (i + 1) % n, n * k + n + i] for k in range(len(rows) - 1) for i in range(n)]
    return verts, faces + [list(range(n))[::-1], list(range(len(verts) - n, len(verts)))]


# --- Salon masaları ---

LEG = [(0.030, 0.0), (0.046, 0.016), (0.044, 0.044), (0.028, 0.066), (0.046, 0.130), (0.056, 0.210), (0.047, 0.310), (0.034, 0.390), (0.049, 0.420), (0.036, 0.452), (0.054, 0.480), (0.054, 0.505)]


def _table_leg(p, x, y, high):
    """Torna ayak; üstte köşe takozuna girer."""
    p.add(turned([(r, z) for r, z in LEG], 10, (x, y, 0)), "wood", "matte", lift=0.02)
    p.add(box((0.124, 0.124, high - 0.500), (x, y, (high + 0.500) / 2), 0.012), "wood", "matte", lift=0.04)
    p.add(ring(0.0385, 0.0062, (x, y, 0.392), 10, tube_sides=4), "gold_dark", "gilt", lift=0.04)


def _apron(p, long, low, high, at, way, waves):
    """Masanın eteği: altı dalgalı tahta."""
    edge = [(-long / 2 + long * k / (4 * waves), low + 0.034 * abs(sin(pi * k / 4)) ** 0.8) for k in range(4 * waves + 1)]
    p.add(placed(slab(edge + [(long / 2, high), (-long / 2, high)], 0.030), at, (0, 0, way)), "wood", "matte", lift=-0.06)


def _parlour(name, w, d, seed, drawers, waves):
    """Çerçeveli tablası, dalgalı eteği ve çekmecesi olan torna ayaklı masa; üstü 0,80 m'dedir."""
    p, dice = Wood(name, smooth=40), random.Random(seed)
    rim = 0.105
    p.add(box((w - 0.040, d - 0.040, 0.036), (0, 0, 0.729), 0.010), "wood_dark", "matte", lift=0.02)
    for s in (1, -1):  # çerçeve
        p.add(box((w, rim, 0.062), (0, s * (d - rim) / 2, 0.769), 0.017), "wood", "matte", lift=0.05)
        p.add(box((rim, d - 2 * rim - 0.003, 0.062), (s * (w - rim) / 2, 0, 0.769), 0.017), "wood", "matte", lift=0.0)
    inside, count = d - 2 * rim, max(round((d - 2 * rim) / 0.29), 2)
    for k in range(count):  # orta tahtalar
        y = -inside / 2 + inside * (k + 0.5) / count
        p.add(box((w - 2 * rim - 0.004, inside / count - 0.003, 0.050), (0, y, 0.7735), 0.005), "wood", "matte", lift=dice.choice((-0.02, 0.06, 0.12)))
        grain(p, dice, (-w / 2 + rim, w / 2 - rim, y - inside / count / 2, y + inside / count / 2), 0.7985, max(round(w * 2.4), 2))
    for sx in (1, -1):
        for sy in (1, -1):
            _table_leg(p, sx * (w / 2 - 0.115), sy * (d / 2 - 0.115), 0.712)
    for s in (1, -1):
        _apron(p, w - 0.350, 0.540, 0.712, (0, s * (d / 2 - 0.105), 0), 0, waves[0])
        _apron(p, d - 0.350, 0.540, 0.712, (s * (w / 2 - 0.105), 0, 0), HALF, waves[1])
        for x, wide in drawers:
            drawer(p, wide, 0.082, (s * x, -s * (d / 2 - 0.082), 0.648), 0 if s > 0 else pi)
    return finish([p], (w, 0.800, d), reach=0.16)


def table_low():
    """Kedi patisi ayaklı sehpa; tablasında kakma çizgi ve dört pati izi vardır."""
    p, dice = Wood("table_low", smooth=44), random.Random(5)
    line = lambda grow, r: round_rect(1.920 - 2 * grow, 1.200 - 2 * grow, r, 5)
    p.add(stacked([(line(0.070, 0.12), 0.296), (line(0.024, 0.16), 0.306), (line(0.0, 0.18), 0.330), (line(0.0, 0.18), 0.378), (line(0.010, 0.17), 0.394), (line(0.026, 0.16), 0.400)]), "wood", "matte", lift=0.04)
    outer, inner = line(0.110, 0.10), line(0.128, 0.09)
    n = len(outer)
    verts = [Vector((x, y, z)) for loop, z in ((outer, 0.396), (outer, 0.400 + RISE), (inner, 0.400 + RISE), (inner, 0.396)) for x, y in loop]
    p.add((verts, [[n * a + i, n * a + (i + 1) % n, n * ((a + 1) % 4) + (i + 1) % n, n * ((a + 1) % 4) + i] for a in range(4) for i in range(n)]), "wood_light", "matte", lift=0.04)
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * 0.745, sy * 0.385
            paw = [(cos(a) * 0.036, sin(a) * 0.028) for a in (2 * pi * k / 8 for k in range(8))]
            inlay(p, [(x + a, y + b - 0.010) for a, b in paw], 0.400, "wood_light", 0.04)
            for t in (-0.9, 0, 0.9):
                inlay(p, [(x + sin(t) * 0.052 + a * 0.36, y - 0.006 + cos(t) * 0.052 + b * 0.5) for a, b in paw[::2]], 0.400, "wood_light", 0.04)
    grain(p, dice, (-0.64, 0.64, -0.42, 0.42), 0.400, 16)
    p.add(box((1.560, 0.840, 0.060), (0, 0, 0.268), 0.014), "wood_dark", "matte", lift=0.02)
    for sx in (1, -1):
        for sy in (1, -1):  # pençe ayak: dizi dışarı kıvrık
            x, y = sx * 0.700, sy * 0.350
            p.add(wire([(x, y, 0.290), (x + sx * 0.052, y + sy * 0.052, 0.210), (x + sx * 0.030, y + sy * 0.030, 0.100), (x + sx * 0.062, y + sy * 0.062, 0.040)], [0.066, 0.070, 0.044, 0.046], 9, 3), "wood", "matte", lift=0.0)
            p.add(orb((0.066, 0.070, 0.044), (x + sx * 0.070, y + sy * 0.070, 0.042), 11, 6), "wood", "matte", lift=0.08)
            for t in (-0.75, 0, 0.75):
                a = pi / 4 * (1 if sx * sy > 0 else 3) + (0 if sy > 0 else pi) + t
                p.add(orb((0.026, 0.026, 0.022), (x + sx * 0.070 + cos(a) * 0.062, y + sy * 0.070 + sin(a) * 0.062, 0.024), 8, 5), "wood_light", "matte", lift=-0.02)
    return finish([p], (1.920, 0.400, 1.200), reach=0.16)


# --- Kaba masalar ---

def _trestle(p, w, d, high, lean=0.030, thick=0.130, nails=True):
    """Yana açılan kalın ayaklar, aralarında kiriş ve dışından geçen kama."""
    for sy in (1, -1):
        y = sy * (d / 2 - 0.160)
        for sx in (1, -1):
            p.add(beam((sx * (w / 2 - 0.095), y + sy * lean, 0.0), (sx * (w / 2 - 0.095 - lean * 1.6), y, high), thick, thick * 0.92), "wood", "matte", lift=-0.02 + 0.05 * (sx * sy))
            if nails:
                p.add(orb((0.0100, 0.0060, 0.0100), (sx * (w / 2 - 0.110), y + sy * (lean + thick / 2 - 0.004) * 0.98, high * 0.42), 6, 4), "iron", lift=0.10)
        p.add(beam((-w / 2 + 0.130, y + sy * lean * 0.6, high * 0.42), (w / 2 - 0.130, y + sy * lean * 0.6, high * 0.42), 0.074), "wood_dark", "matte", lift=0.06)


def _planked(p, dice, w, d, top, thick, count):
    """Uzunlamasına kalın tahtalardan tabla; uçları birbirini tutmaz, çivileri görünür. Uzun kenar neresiyse tahtalar oradadır."""
    long, wide, turn = (d, w, True) if d >= w else (w, d, False)
    each = wide / count
    for k in range(count):
        y = -wide / 2 + each * (k + 0.5)
        off = 0.0 if k in (0, count // 2) else dice.uniform(0.008, 0.030)
        put = lambda shape: placed(shape, (-y, 0, top) if turn else (0, y, top), (0, 0, HALF if turn else 0))
        p.add(put(board(long - 2 * off, each - 0.005, thick, dice, 4, 0.006, 0.013)), "wood", "matte", lift=(0.02, 0.12, -0.04, 0.08)[(k + count) % 4])
        area = (-y - each / 2, -y + each / 2, -long / 2 + 0.06, long / 2 - 0.06) if turn else (-long / 2 + 0.06, long / 2 - 0.06, y - each / 2, y + each / 2)
        grain(p, dice, area, top, max(round(long * 2.2), 2), turn)
        for s in (1, -1):  # çivi başları tahtayla bir
            for e in (-0.24, 0.24):
                u, v = s * (long / 2 - 0.160), y + e * each
                spot = (-v, u) if turn else (u, v)
                inlay(p, [(spot[0] + cos(a) * 0.0105, spot[1] + sin(a) * 0.0105) for a in (2 * pi * i / 7 for i in range(7))], top, "iron", 0.10)
    return turn


def _rustic(name, w, d, seed, count, top=0.800, short=0.0):
    p, dice = Wood(name, smooth=36), random.Random(seed)
    _planked(p, dice, w, d - short, top, 0.100, count)
    for sy in (1, -1):  # tahtaları tutan alt kuşaklar
        p.add(box((w - 0.120, 0.120, 0.060), (0, sy * (d / 2 - 0.160), top - 0.128), 0.010), "wood_dark", "matte", lift=0.04)
    _trestle(p, w, d, top - 0.150)
    if d > 2:  # boydan boya kiriş
        p.add(beam((0, -d / 2 + 0.100, (top - 0.150) * 0.42), (0, d / 2 - 0.100, (top - 0.150) * 0.42), 0.070), "wood_dark", "matte", lift=0.0)
        for s in (1, -1):
            p.add(box((0.030, 0.022, 0.130), (0, s * (d / 2 - 0.082), (top - 0.150) * 0.42), 0.005), "wood_light", "matte", lift=0.0)
    return p, dice


def table_rustic_small():
    p, dice = _rustic("table_rustic_small", 0.800, 0.800, 3, 3)
    return finish([p], (0.800, 0.800, 0.800), reach=0.15)


def table_rustic_medium():
    """Köşesine biri kalp kazımış."""
    p, dice = _rustic("table_rustic_medium", 1.600, 1.600, 7, 6)
    inlay(p, [(0.400 + x * cos(0.4) - y * sin(0.4), -0.560 + x * sin(0.4) + y * cos(0.4)) for x, y in heart(0.050)], 0.800, "wood_dark", -0.10)
    return finish([p], (1.600, 0.800, 1.600), reach=0.18)


def table_long():
    """Şölen masası: köşesi kemirilmiş, bir yerinde bardağın halka izi vardır."""
    p, dice = _rustic("table_long", 1.600, 3.200, 11, 6)
    for x, y, r in ((0.46, -0.96, 0.052), (0.53, -0.90, 0.048)):
        for k in range(9):
            a, b = 2 * pi * k / 11 + 0.4, 2 * pi * (k + 1) / 11 + 0.4
            inlay(p, [(x + cos(q) * e, y + sin(q) * e) for q, e in ((a, r), (b, r), (b, r - 0.007), (a, r - 0.007))], 0.800, "wood_dark", 0.10)
    return finish([p], (1.600, 0.800, 3.200), reach=0.20)


def _snapped(long, wide, thick, dice, ends):
    """Ucu kırılıp sivri sivri kalmış tahta, X boyunca, üstü z = 0'da. ends: sol ve sağ uç kırık mı."""
    n = 5
    def end(s, broken, short):
        if not broken:
            return [(s * long / 2, -s * wide / 2 * k) for k in (-1, 1)][::-1]
        teeth = [(s * (long / 2 - (dice.uniform(0.10, 0.20) if k % 2 else dice.uniform(0.0, 0.07)) - short), s * wide * (k / n - 0.5)) for k in range(n + 1)]
        return [(x, y + dice.uniform(-0.012, 0.012) * (0 < k < n)) for k, (x, y) in enumerate(teeth)]
    state = dice.getstate()
    top = end(1, ends[1], 0.0) + end(-1, ends[0], 0.0)
    dice.setstate(state)
    under = end(1, ends[1], 0.035) + end(-1, ends[0], 0.035)
    m = len(top)
    verts = [Vector((x, y * 0.965, 0)) for x, y in top] + [Vector((x, y, -0.010)) for x, y in top] + [Vector((x, y, -thick)) for x, y in under]
    faces = [list(range(m)), list(range(2 * m, 3 * m))[::-1]]
    return verts, faces + [[r * m + (i + 1) % m, r * m + i, (r + 1) * m + i, (r + 1) * m + (i + 1) % m] for r in range(2) for i in range(m)]


def table_long_broken():
    """Şölen masasının üstüne biri atlamış: ortasından çökmüş, bir tahtası dikilmiş, kıymığı yere saçılmış."""
    p, dice = Wood("table_long_broken", smooth=30), random.Random(29)
    thick, top, each = 0.100, 0.800, 0.262

    def plank(at, long, wide=each - 0.008, ends=(False, False), turn=(0, 0, 0), lift=0.0, nails=()):
        """Tahta masanın boyuncadır (Y); turn: önce kendi ekseninde yuvarlanır, sonra eğilir, sonra döner."""
        put = lambda shape: placed(placed(shape, (0, 0, 0), (turn[0], 0, 0)), at, (0, turn[1], HALF + turn[2]))
        p.add(put(_snapped(long, wide, thick, dice, ends) if any(ends) else board(long, wide, thick, dice, 4, 0.006, 0.013)), "wood", "matte", lift=lift)
        for _ in range(max(round(long * 2.4), 2)):  # damar
            run, thin = dice.uniform(0.10, 0.26), dice.uniform(0.0024, 0.0044)
            x, y = dice.uniform(-long / 2 + 0.10, long / 2 - 0.22 - run) if long > 0.7 else -run / 2, dice.uniform(-wide / 2 + 0.03, wide / 2 - 0.03)
            line = [(x, y), (x + run / 2, y - thin), (x + run, y), (x + run / 2, y + thin)]
            p.add(put(([Vector((a, b, h)) for h in (-0.004, RISE) for a, b in line], [[4, 5, 6, 7], [3, 2, 1, 0]] + [[i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4] for i in range(4)])), "wood_dark", "matte", lift=dice.uniform(-0.04, 0.12))
        for x in nails:
            for e in (-0.24, 0.24):
                p.add(put(placed(turned([(0.013, 0), (0.012, 0.004), (0, 0.005)], 7), (x, e * wide, 0))), "iron", "gilt", lift=0.12)

    x = lambda k: -0.790 + each * k
    # Sağlam kalan yarısı; ortadaki tahta çatlayıp çökmüş.
    plank((x(0) - 0.004, 0, top), 3.200, lift=0.06, nails=(-1.44, 1.44))
    plank((x(1), 0.55, top), 2.060, ends=(True, False), lift=-0.04, nails=(0.89,))
    plank((x(1) + 0.012, -1.075, top - 0.012), 1.050, ends=(False, True), turn=(0.05, 0.05, 0.02), lift=0.10, nails=(-0.37,))
    plank((x(2), -0.005, top), 3.180, lift=0.02, nails=(-1.44, 1.44))
    # Ortasından kırılan ikisi V olmuş.
    plank((x(3), 0.880, top - 0.155), 1.480, ends=(True, False), turn=(0, -0.205, 0), lift=0.09, nails=(0.60,))
    plank((x(3) + 0.010, -0.850, top - 0.165), 1.520, ends=(False, True), turn=(0.04, 0.215, 0.015), lift=-0.02, nails=(-0.60,))
    plank((x(4), 1.180, top), 0.840, ends=(True, False), lift=0.03, nails=(0.26,))
    plank((x(5), -1.330, top), 0.560, ends=(False, True), lift=0.12, nails=(-0.13,))
    # Fırlayıp masaya dayanan tahta ile yerde yatan.
    plank((0.640, 0.780, 0.560), 1.700, ends=(True, False), turn=(0.20, -0.560, 0.09), lift=0.05)
    plank((0.660, -0.450, 0.105), 1.340, ends=(True, True), turn=(0, 0, -0.16), lift=0.0)
    for s in (1, -1):
        p.add(box((1.480, 0.120, 0.060), (0, s * 1.440, top - 0.128), 0.010), "wood_dark", "matte", lift=0.04)
    _trestle(p, 1.600, 3.200, top - 0.150)
    # Boydan boya kiriş de iki parçadır.
    p.add(beam((0, -1.500, 0.273), (0.020, -0.260, 0.060), 0.070), "wood_dark", "matte", lift=0.0)
    p.add(beam((0, 1.500, 0.273), (-0.050, 0.200, 0.045), 0.070), "wood_dark", "matte", lift=0.04)
    for _ in range(11):  # kıymıklar
        long = dice.uniform(0.07, 0.19)
        put = (dice.uniform(-0.10, 0.88), dice.uniform(-0.90, 0.90), 0.016)
        p.add(placed(([Vector(v) for v in ((-long / 2, 0, -0.012), (long * 0.2, -0.022, -0.014), (long / 2, 0.004, -0.010), (long * 0.1, 0.020, -0.014), (0, 0, 0.022))], [[3, 2, 1, 0], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]), put, (0, 0, dice.uniform(0, 2 * pi))), "wood_light", "matte", lift=dice.uniform(-0.1, 0.06))
    return finish([p], reach=0.20)


def _runner(p, half, wide, dice):
    """Boydan boya kırmızı şeritli keten; iki ucu dalgalı sarkar, ucunda saçak vardır."""
    n = 10
    row = lambda y, z, wave=0.0, out=0.0: [(x, y - out * sin(4.2 * pi * u + 0.5), z - wave * cos(4.2 * pi * u)) for u in (k / n for k in range(n + 1)) for x in ((u - 0.5) * wide,)]
    for s in (1, -1):
        drop = [[(x, s * y, z) for x, y, z in r] for r in (row(half - 0.022, 0.7965), row(half - 0.004, 0.795), row(half, 0.780, 0, 0.002), row(half - 0.004, 0.690, 0, 0.008), row(half - 0.010, 0.560, 0.012, 0.016))]
        p.add(cloth(drop, (0, -s * 0.006, 0)), "cream", "matte", lift=0.12)
        for band in (0.645, 0.612):
            line = [(x, s * (y + 0.0045), z) for x, y, z in row(half - 0.004 - (0.690 - band) * 0.046, band, 0.004, 0.008 + (0.690 - band) * 0.06)]
            p.add(cloth([line, [(x, y, z - 0.016) for x, y, z in line]], (0, -s * 0.004, 0)), "red", "matte", lift=0.06)
        for k in range(15):
            u = (k + 0.5) / 15
            x, y, z = (u - 0.5) * wide, half - 0.012 - 0.016 * sin(4.2 * pi * u + 0.5), 0.560 - 0.012 * cos(4.2 * pi * u)
            p.add(beam((x, s * y, z + 0.004), (x + dice.uniform(-0.006, 0.006), s * y, z - 0.046), 0.0110, 0.0150), "cream", "matte", lift=dice.uniform(-0.04, 0.10))
    p.add(box((wide, 2 * half - 0.036, 0.0070), (0, 0, 0.7955), 0), "cream", "matte", tones=lambda v, t, way: 0.66)
    for s in (1, -1):
        for off, thick in ((0.045, 0.018), (0.078, 0.008)):
            inlay(p, [(s * (wide / 2 - off) + a * thick / 2, b * (half - 0.022)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 0.8000 - RISE, "red", 0.06)


def table_medium_tablecloth():
    p, dice = _rustic("table_medium_tablecloth", 1.600, 1.600, 19, 5, 0.790, 0.030)
    _runner(p, 0.8000, 0.660, dice)
    return finish([p], (1.600, 0.800, 1.600), reach=0.18)


def table_long_tablecloth():
    p, dice = _rustic("table_long_tablecloth", 1.600, 3.200, 23, 6, 0.790, 0.030)
    _runner(p, 1.6000, 0.660, dice)
    return finish([p], (1.600, 0.800, 3.200), reach=0.20)


# --- Oturulanlar ---

def _chair(name, soft):
    """Topuzlu arkalık: `soft` olanın minderi ve sırtı şatonun kumaşındandır, öteki kalpli tahtadır."""
    p = Wood(name, smooth=44)
    for s in (1, -1):
        p.add(turned([(0.026, 0.0), (0.040, 0.014), (0.036, 0.040), (0.026, 0.056), (0.043, 0.120), (0.046, 0.170), (0.032, 0.225), (0.045, 0.245), (0.045, 0.300)], 10, (s * 0.226, -0.226, 0)), "wood", "matte", lift=0.02)
        back = [(s * 0.232, 0.236, 0.0), (s * 0.230, 0.222, 0.180), (s * 0.228, 0.222, 0.360), (s * 0.226, 0.262, 0.640), (s * 0.222, 0.318, 0.930)]
        p.add(tube(back, [0.044, 0.050, 0.052, 0.046, 0.040], 8), "wood", "matte", lift=0.02)
        p.add(turned([(0.030, 0), (0.044, 0.008), (0.026, 0.020), (0.040, 0.042), (0.034, 0.066), (0, 0.078)], 10, (s * 0.222, 0.321, 0.929), (-0.18, 0, 0)), "wood_dark" if soft else "wood", "matte", lift=0.10)
        p.add(beam((s * 0.226, -0.200, 0.150), (s * 0.231, 0.205, 0.150), 0.040), "wood_dark", "matte", lift=0.08)
    p.add(beam((-0.210, 0.222, 0.215), (0.210, 0.222, 0.215), 0.040), "wood_dark", "matte", lift=0.08)
    p.add(beam((-0.226, -0.010, 0.150), (0.226, -0.010, 0.150), 0.036), "wood_dark", "matte", lift=0.08)
    line = lambda grow, r=0.075: [(x, y - 0.005) for x, y in round_rect(0.600 - 2 * grow, 0.590 - 2 * grow, r, 3)]
    p.add(stacked([(line(0.030), 0.246), (line(0.006), 0.258), (line(0.006), 0.300), (line(0.018), 0.312)]), "wood", "matte", lift=-0.02)
    lean = lambda z: 0.262 + (z - 0.640) * 0.193
    if soft:
        p.add(stacked([(line(0.028), 0.306), (line(0.002, 0.085), 0.330), (line(0.000, 0.090), 0.356), (line(0.026, 0.10), 0.388), (line(0.090, 0.10), 0.404), (line(0.200, 0.06), 0.408)]), "blue", "matte", lift=0.04)
        p.add(tube([(x, y, 0.318) for x, y in line(0.004, 0.085)], 0.0085, 5, closed=True), "blue", "matte", lift=0.24)
        for x, y in ((0, 0),):
            p.add(orb((0.017, 0.017, 0.008), (x, y - 0.005, 0.4085), 8, 4), "blue", "matte", lift=0.24)
        put = lambda shape: placed(shape, (0, lean(0.690), 0.690), (-0.19, 0, 0))
        oval = lambda w, h, n=20: [(cos(2 * pi * k / n) * w, sin(2 * pi * k / n) * h) for k in range(n)]
        p.add(put(slab([(x, z) for x, z in oval(0.178, 0.215)], 0.044)), "wood", "matte", lift=0.0)
        for s in (1, -1):  # iki yüzü de dolgulu
            rows = [(oval(0.150, 0.187), 0.0), (oval(0.146, 0.183), 0.034), (oval(0.110, 0.140), 0.050), (oval(0.045, 0.056), 0.055)]
            verts, faces = stacked(rows)
            p.add(put(([Vector((v.x, -s * v.z, v.y)) for v in verts], faces)), "blue", "matte", lift=0.04)
            p.add(put(tube([Vector((x, -s * 0.0235, z)) for x, z in oval(0.155, 0.192)], 0.0075, 5, closed=True)), "gold_dark", "gilt", lift=0.06)
            p.add(put(orb((0.014, 0.007, 0.014), (0, -s * 0.0555, 0), 8, 4)), "blue", "matte", lift=0.24)
        p.add(beam((-0.215, lean(0.690), 0.690), (0.215, lean(0.690), 0.690), 0.050), "wood", "matte", lift=0.0)
        p.add(beam((0, lean(0.300) + 0.012, 0.300), (0, lean(0.500), 0.500), 0.060), "wood", "matte", lift=0.0)
    else:
        p.add(stacked([(line(0.010, 0.08), 0.306), (line(0.0, 0.09), 0.322), (line(0.0, 0.09), 0.380), (line(0.016, 0.08), 0.396), (line(0.060, 0.08), 0.400), (line(0.110, 0.07), 0.393)]), "wood", "matte", lift=0.08)
        grain(p, random.Random(2), (-0.16, 0.16, -0.17, 0.16), 0.393, 6, True)
        for z, tall in ((0.560, 0.090), (0.800, 0.150)):
            arch = [(-0.200 + 0.400 * k / 8, z + tall / 2 + 0.030 * sin(pi * k / 8)) for k in range(8, -1, -1)]
            low = [(-0.200 + 0.400 * k / 8, z - tall / 2 + 0.020 * sin(pi * k / 8)) for k in range(9)]
            p.add(placed(slab([(x, h - z) for x, h in low + arch], 0.034), (0, lean(z), z), (-0.19, 0, 0)), "wood_light", "matte", lift=-0.04)
        for s in (1, -1):
            p.add(placed(slab(heart(0.040), 0.006), (0, lean(0.815) - s * 0.0185, 0.815), (-0.19, 0, 0)), "red", "matte", lift=0.0)
    return finish([p], (0.600, 1.007, 0.676), reach=0.13)


def stool_rustic():
    p, dice = Wood("stool_rustic", smooth=36), random.Random(4)
    _planked(p, dice, 0.600, 0.600, 0.400, 0.080, 3)
    p.add(box((0.500, 0.075, 0.040), (0, -0.160, 0.302), 0.008), "wood_dark", "matte", lift=0.04)
    p.add(box((0.500, 0.075, 0.040), (0, 0.160, 0.302), 0.008), "wood_dark", "matte", lift=0.04)
    for sx in (1, -1):
        for sy in (1, -1):
            p.add(beam((sx * 0.225, sy * 0.225, 0.0), (sx * 0.180, sy * 0.160, 0.310), 0.100, 0.090), "wood", "matte", lift=0.04 * sx * sy)
        p.add(beam((sx * 0.208, -0.190, 0.130), (sx * 0.208, 0.190, 0.130), 0.052), "wood_dark", "matte", lift=0.06)
    p.add(beam((-0.200, 0, 0.130), (0.200, 0, 0.130), 0.050), "wood_dark", "matte", lift=0.02)
    return finish([p], (0.600, 0.400, 0.600), reach=0.12)


def chair_rustic():
    """Üç tahtadan arkalık; ortadaki kırılmış, iki çivili yamayla tutturulmuş. Oturanın yüzü -X'e bakar (öteki
    sandalyelerinki Godot'ta +Z'ye): haritalar onu böyle dizer."""
    p, dice = Wood("chair_rustic", smooth=36), random.Random(9)
    p.facing = -HALF
    _planked(p, dice, 0.600, 0.600, 0.400, 0.080, 3)
    for sx in (1, -1):
        for sy in (1, -1):
            p.add(beam((sx * 0.225, sy * 0.225, 0.0), (sx * 0.185, sy * 0.170, 0.326), 0.100, 0.090), "wood", "matte", lift=0.04 * sx * sy)
        p.add(beam((sx * 0.210, -0.195, 0.130), (sx * 0.210, 0.195, 0.130), 0.052), "wood_dark", "matte", lift=0.06)
    p.add(beam((-0.205, 0, 0.130), (0.205, 0, 0.130), 0.050), "wood_dark", "matte", lift=0.02)
    lean = lambda z: 0.208 + (z - 0.4) * 0.080
    for k, high in enumerate((0.915, 0.981, 0.925)):
        x = (k - 1) * 0.192
        crown = [(0.092 * cos(a), high - 0.4 - 0.075 + 0.075 * sin(a)) for a in (pi * i / 6 for i in range(7))]
        p.add(placed(slab([(-0.092, -0.020), (0.092, -0.020)] + crown, 0.046), (x, lean(0.4), 0.400), (-0.08, 0, 0)), "wood", "matte", lift=(0.02, 0.10, -0.03)[k])
        if k != 1:
            p.add(orb((0.010, 0.006, 0.010), (x, lean(0.86) - 0.025, 0.862), 7, 4), "iron", lift=0.12)
    for z in (0.520, 0.760):  # arkadan tutan iki kuşak
        p.add(box((0.560, 0.030, 0.070), (0, lean(z) + 0.036, z), 0.008, (-0.08, 0, 0)), "wood_dark", "matte", lift=0.06)
    p.add(placed(slab([(-0.055, -0.026), (0.050, -0.032), (0.056, 0.028), (-0.050, 0.032)], 0.016), (0, lean(0.660) - 0.028, 0.660), (-0.08, 0.22, 0)), "wood_light", "matte", lift=0.04)
    for s in (1, -1):
        p.add(orb((0.0085, 0.006, 0.0085), (s * 0.034, lean(0.660) - 0.037, 0.660 - s * 0.008), 7, 4), "iron", lift=0.12)
    return finish([p], (0.600, 0.981, 0.600), reach=0.13)


# --- Çekmeceli dolaplar ---

def _cabinet(name, w, rows):
    """Bombeli ayaklı, köşesi sütunlu dolap; arkası da boş değildir. rows: üstten alta [(yükseklik, çekmecelerin yeri ve eni)]."""
    p, dice = Wood(name, smooth=40), random.Random(6)
    p.add(box((w - 0.110, 0.640, 0.520), (0, 0.010, 0.430), 0.010), "wood", "matte", lift=-0.02)
    line = lambda grow, r=0.050: round_rect(w - 2 * grow, 0.800 - 2 * grow, r, 2)
    p.add(stacked([(line(0.055), 0.690), (line(0.030), 0.704), (line(0.030), 0.722), (line(0.0), 0.744), (line(0.0), 0.780), (line(0.016), 0.800)]), "wood", "matte", lift=0.08)
    grain(p, dice, (-w / 2 + 0.06, w / 2 - 0.06, -0.33, 0.33), 0.800, round(9 * w))
    p.add(stacked([(line(0.022), 0.150), (line(0.010), 0.162), (line(0.010), 0.186), (line(0.050), 0.206)]), "wood_dark", "matte", lift=0.06)
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * (w / 2 - 0.075), sy * 0.315
            p.add(turned([(0.030, 0.0), (0.050, 0.020), (0.058, 0.060), (0.044, 0.104), (0.034, 0.122), (0.052, 0.136), (0.052, 0.156)], 10, (x, y, 0)), "wood_dark", "matte", lift=0.10)
            p.add(turned([(0.036, 0.200), (0.036, 0.232), (0.026, 0.246), (0.030, 0.270), (0.030, 0.620), (0.026, 0.644), (0.036, 0.658), (0.036, 0.692)], 9, (sx * (w / 2 - 0.060), sy * 0.318, 0)), "wood", "matte", lift=0.06)
        # yanda kabartma pano
        p.add(box((0.014, 0.440, 0.350), (sx * (w / 2 - 0.052), 0.0, 0.440), 0.006), "wood_dark", "matte", lift=0.06)
        p.add(box((0.022, 0.370, 0.280), (sx * (w / 2 - 0.050), 0.0, 0.440), 0.010), "wood", "matte", lift=0.10)
    for z, tall, spots in rows:
        for x, wide in spots:
            drawer(p, wide, tall, (x, -0.316, z), knobs=2 if wide > 0.7 else 1)
    p.add(placed(turned([(0.016, 0), (0.016, 0.004), (0, 0.005)], 9, (0, 0, 0), (HALF, 0, 0)), (rows[0][2][0][0], -0.3362, rows[0][0] + 0.052)), "gold_dark", "gilt", lift=0.0)  # anahtar deliği
    p.add(placed(slab([(-0.004, -0.010), (0.004, -0.010), (0.0025, 0.002), (0.0045, 0.008), (-0.0045, 0.008), (-0.0025, 0.002)], 0.002), (rows[0][2][0][0], -0.3420, rows[0][0] + 0.052)), "black", "matte", lift=-0.2)
    return finish([p], (w, 0.800, 0.800), reach=0.16)


# --- Duvar rafları ---

def _wall_shelf(p, dice, w, z, brackets, deep=(0.0, 0.400)):
    """Üstü z'de duran kalın raf; -Y'ye uzanır, altını kıvrık payandalar tutar."""
    front, back = -deep[1], -deep[0]
    middle, long = (front + back) / 2, back - front
    for k, e in enumerate((-1, 1)):
        p.add(placed(board(w, long / 2 - 0.002, 0.070, dice, 3, 0.004, 0.010), (0, middle + e * long / 4, z)), "wood", "matte", lift=0.04 + 0.08 * k)
        grain(p, dice, (-w / 2 + 0.05, w / 2 - 0.05, middle + e * long / 4 - long / 4, middle + e * long / 4 + long / 4), z, round(4 * w))
    p.add(box((w - 0.060, 0.040, 0.052), (0, back - 0.022, z - 0.094), 0.008), "wood_dark", "matte", lift=0.04)
    for x, low in brackets:
        tall = z - 0.070 - low
        arc = [(-0.030 - (long * 0.78 - 0.030) * sin(HALF * k / 6), low + 0.030 + (tall - 0.060) * (1 - cos(HALF * k / 6))) for k in range(7)]
        side = [(0, low), (-0.040, low)] + arc + [(-long * 0.80, z - 0.070), (0, z - 0.070)]
        p.add(placed(slab(side, 0.066), (x, back, 0), (0, 0, HALF)), "wood_dark", "matte", lift=0.08)
        p.add(orb((0.030, 0.026, 0.026), (x, back - 0.034, low + 0.006), 9, 5), "wood", "matte", lift=0.08)
        p.add(orb((0.012, 0.007, 0.012), (x, front - 0.0005, z - 0.036), 7, 4), "iron", lift=0.12)


def shelf(name, w, low):
    p, dice = Wood(name, smooth=38), random.Random(len(name))
    p.stands = False
    x = w / 2 - 0.160
    _wall_shelf(p, dice, w, 0.080, [(-x, -low + 0.020), (x, -low + 0.020)])
    return finish([p], (w, 0.080 + low, 0.400), floor=False, reach=0.12)


def shelves():
    """İki kat raf: üstleri 0,96 ve 2,16 m."""
    p, dice = Wood("shelves", smooth=38), random.Random(3)
    for z in (0.960, 2.160):
        _wall_shelf(p, dice, 1.600, z, [(-0.560, z - 0.340), (0.560, z - 0.340)], (0.200, 0.600))
    return finish([p], (1.600, 1.560, 0.400), floor=False, reach=0.12)


CATALOG = {"furniture": {
    "table_small": lambda: _parlour("table_small", 0.800, 0.800, 2, [(0, 0.250)], (2, 2)),
    "table_medium": lambda: _parlour("table_medium", 1.600, 1.600, 4, [(0, 0.420)], (4, 4)),
    "table_medium_long": lambda: _parlour("table_medium_long", 2.400, 1.600, 6, [(-0.45, 0.420), (0.45, 0.420)], (6, 4)),
    "table_low": table_low, "table_rustic_small": table_rustic_small, "table_rustic_medium": table_rustic_medium, "table_long": table_long,
    "table_long_broken": table_long_broken,
    "table_medium_tablecloth": table_medium_tablecloth, "table_long_tablecloth": table_long_tablecloth,
    "chair_a": lambda: _chair("chair_a", True), "chair_a_wood": lambda: _chair("chair_a_wood", False),
    "chair_rustic": chair_rustic, "stool_rustic": stool_rustic,
    "cabinet_small": lambda: _cabinet("cabinet_small", 0.800, [(0.555, 0.130, [(0, 0.560)]), (0.360, 0.180, [(0, 0.560)])]),
    "cabinet_medium": lambda: _cabinet("cabinet_medium", 1.600, [(0.555, 0.130, [(-0.350, 0.640), (0.350, 0.640)]), (0.360, 0.180, [(0, 1.340)])]),
    "shelf_large": lambda: shelf("shelf_large", 1.600, 0.280), "shelf_small": lambda: shelf("shelf_small", 0.800, 0.240), "shelves": shelves,
}}
