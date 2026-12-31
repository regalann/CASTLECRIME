"""Üssün oyun köşesi ve değirmen odasının sıcak parçaları: şapka askısı, dart, kara tahta, soygun panosu ve un çuvalları.

Ölçüleri ve üstündeki yerler oyunun kurallarına bağlıdır (docs/us.md, assets/tests/test_hideout_models.gd). Önleri -Y'ye bakar.
"""
import random
from math import atan2, cos, pi, sin

from clockworks import FACE, plate
from gilding import HALF, Piece, Vector, ball, box, curve, joined, leaf, orb, placed, ring, tube, turned, wire
from glyphs import SUITS, suit, writing
from hideaways import cloth
from hideout import ribbon, slot
from joinery import board, round_rect, stacked
from keepsakes import TAU, _done
from mirrors import inset, pane, pearls, swept
from music_room import domed, smooth_outline
from shapes import Part, color_uv, loft


def _write(p, text, at, size, color, rot=(0, 0, 0), bold=0.17, thick=0.004, lift=0.10):
    """Yüzü -Y'ye bakan yazı; at, yazının ortasıdır."""
    for path, closed in writing(text, size):
        p.add(placed(ribbon(path, size * bold, thick, closed), at, rot), color, "matte", lift=lift)


def _emblem(p, at, size, rot=(0, 0, 0), color="black", thick=0.004):
    """Çetenin maskesi; at arka yüzün ortası, size eni."""
    w = size / 2
    half = [(0.0, 0.16), (0.30, 0.30), (0.72, 0.36), (1.0, 0.22), (0.94, -0.10), (0.66, -0.34), (0.34, -0.31), (0.0, -0.10)]
    outline = smooth_outline([(x * w, z * w) for x, z in half] + [(-x * w, z * w) for x, z in half[-2:0:-1]], 2)
    turn = lambda shape: placed(shape, at, rot)
    p.add(turn(domed(outline, thick * 0.6, thick * 0.4, (0, 0.05 * w))), color, "matte", lift=-0.05)
    for s in (1, -1):
        p.add(turn(ball((0.21 * w, thick * 0.35, 0.145 * w), (s * 0.46 * w, -thick * 0.92, 0.03 * w), 14, 6)), "white", "matte", lift=0.12)
        p.add(turn(ball((0.075 * w, thick * 0.30, 0.105 * w), (s * 0.42 * w, -thick * 1.18, 0.03 * w), 10, 5)), "black", "matte", lift=-0.05)


# --- Şapka askısı ---

HEADS = [(-0.63, 1.02), (-0.36, 1.62), (0.0, 1.02), (0.36, 1.62), (0.63, 1.02)]
FRONT = -0.09
SQUASH = 0.94
SKULL = [(0.0, 0.0), (0.060, -0.004), (0.125, -0.020), (0.180, -0.055), (0.203, -0.100), (0.206, -0.150), (0.201, -0.200), (0.184, -0.246), (0.152, -0.285), (0.108, -0.314), (0.062, -0.330), (0.046, -0.340)]


def _reach(dz):
    """Kafanın tepeden dz aşağıdaki yarıçapı."""
    for (a, q), (b, w) in zip(SKULL, SKULL[1:]):
        if w <= dz <= q:
            return a + (b - a) * (q - dz) / (q - w)
    return SKULL[-1][0]


def _face_at(a, dz, out=0.0):
    """Yüzün üstündeki nokta: a öne göre açı (+ sağ), dz tepeden aşağı."""
    r = _reach(dz)
    way = Vector((sin(a), -cos(a) * SQUASH, 0))
    return way * r + way.normalized() * out + Vector((0, 0, dz))


def _dummy(p, x, top, mood):
    """Tornadan çıkmış ahşap kafa: maskeli, düğme burunlu; her birinin kendi hâli var."""
    put = lambda shape: placed(shape, (x, FRONT, top))
    p.add(put(turned(SKULL[::-1], 36, squash=(1, SQUASH))), "wood_light", "glaze", lift=0.10)
    # Maske: önde geniş, arkada düğüm
    rows = []
    for k in range(41):
        a = TAU * k / 40 - pi
        front = max(cos(a), 0.0)
        high = 0.018 + 0.028 * front ** 0.45 + 0.008 * abs(sin(a * 2)) * (front > 0) - 0.014 * max(0.0, cos(a * 1.0)) ** 40
        rows.append([_face_at(a, -0.158 + dz * high, out) for dz, out in ((-1, 0.002), (-0.82, 0.0085), (0.82, 0.0085), (1, 0.002), (0.8, -0.006), (-0.8, -0.006))])
    p.add(put(loft(rows)), "black", "matte", lift=0.02)
    back = _face_at(pi, -0.158, 0.010)
    p.add(put(orb((0.022, 0.014, 0.017), back, 10, 6)), "black", "matte", lift=0.08)
    for s in (1, -1):
        tail = [back, back + Vector((s * 0.022, 0.016, -0.018)), back + Vector((s * 0.040, 0.012, -0.062))]
        p.add(put(cloth([[q + Vector((d * (0.009 + 0.006 * i), 0, 0.004 * s * d)) for d in (-1, 0, 1)] for i, q in enumerate(curve(tail, 3))], (0, 0.004, 0))), "black", "matte", lift=0.06)
    look, lids, mouth = mood
    for s in (1, -1):
        eye = s * 0.40
        spin = lambda shape, a, dz, out: placed(shape, _face_at(a, dz, out), (0, 0, a))
        p.add(put(spin(ball((0.036, 0.0075, 0.029), (0, 0, 0), 18, 8), eye, -0.156, 0.0085)), "white", "glaze", lift=0.10)
        p.add(put(spin(ball((0.0145, 0.0050, 0.0175), (0, 0, 0), 12, 6), eye + look[0] * 0.075, -0.156 + look[1] * 0.009, 0.0142)), "black", "glaze", lift=-0.10)
        p.add(put(spin(orb((0.0050, 0.0022, 0.0055), (0, 0, 0), 7, 4), eye + look[0] * 0.075 + 0.028, -0.149 + look[1] * 0.009, 0.0185)), "white", "glaze", lift=0.25)
        if lids[s < 0] is not None:  # göz kapağı: maskenin kumaşından
            drop, slant = lids[s < 0]
            lid = [(-0.040, 0.034), (0.040, 0.034), (0.040, 0.030 - drop + s * slant), (0.0, 0.024 - drop), (-0.040, 0.030 - drop - s * slant)]
            p.add(put(placed(domed(smooth_outline(lid, 2), 0.0035, 0.0055, (0, 0.026 - drop / 2)), _face_at(eye, -0.156, 0.0105), (0, 0, eye))), "black", "matte", lift=0.05)
        p.add(put(spin(ball((0.024, 0.0040, 0.018), (0, 0, 0), 14, 5), s * 0.74, -0.226, -0.0005)), "pink", "matte", lift=0.04)
    p.add(put(ball((0.022, 0.024, 0.020), _face_at(0, -0.207, 0.012), 16, 10)), "red", "glaze", lift=0.04)
    line = lambda pts, r=0.0036: p.add(put(wire([_face_at(a, dz, 0.0008) for a, dz in pts], [r * 0.55] + [r] * (len(pts) - 2) + [r * 0.55], 6, 4)), "wood_dark", "matte", lift=-0.14)
    if mouth == "smile" or mouth == "tongue":
        line([(-0.36, -0.246), (-0.18, -0.262), (0, -0.268), (0.18, -0.262), (0.36, -0.246)])
        if mouth == "tongue":
            p.add(put(placed(domed(smooth_outline([(-0.013, 0.004), (0.013, 0.004), (0.013, -0.016), (0, -0.026), (-0.013, -0.016)], 3), 0.004, 0.004, (0, -0.008)), _face_at(0.12, -0.266, -0.001), (-0.45, 0, 0.12))), "pink", "glaze", lift=0.0)
    elif mouth == "smirk":
        line([(-0.22, -0.260), (0, -0.264), (0.20, -0.256), (0.38, -0.236)])
        line([(0.37, -0.228), (0.41, -0.236), (0.39, -0.246)], 0.0028)
    elif mouth == "whistle":
        p.add(put(placed(ring(0.0105, 0.0042, (0, 0, 0), 14, FACE, 6), _face_at(0.10, -0.258, 0.001), (-0.35, 0, 0.10))), "wood", "matte", lift=0.05)
        p.add(put(ball((0.009, 0.004, 0.009), _face_at(0.10, -0.258, -0.001), 10, 5)), "black", "matte", lift=-0.1)
    else:
        line([(-0.28, -0.264), (-0.12, -0.252), (0, -0.250), (0.12, -0.252), (0.28, -0.264)])


MOODS = [((1, 0), (None, None), "smile"), ((0.6, -0.8), ((0.016, 0.0), (0.016, 0.0)), "whistle"), ((0, 0.9), (None, None), "tongue"), ((-0.8, -0.4), ((0.012, 0.010), (0.026, 0.004)), "smirk"), ((-1, 0), ((0.012, -0.008), (0.012, -0.008)), "grump")]


def hat_rack():
    """Beş maskeli ahşap kafa; şapka slot'a olduğu gibi konur. Üstte takanın baktığı ayna."""
    p = Piece("hat_rack", smooth=48)
    dice = random.Random(11)
    p.add(placed(stacked([(round_rect(1.80, 0.36, 0.03, 3), 0.018), (round_rect(1.86, 0.40, 0.04, 3), 0.026), (round_rect(1.86, 0.40, 0.04, 3), 0.050), (round_rect(1.83, 0.37, 0.03, 3), 0.058), (round_rect(1.82, 0.36, 0.03, 3), 0.070)])), "wood_dark", "matte", lift=0.05)
    p.add(tube([(x, y, 0.071) for x, y in round_rect(1.72, 0.27, 0.03, 3)], 0.0045, 5, closed=True), "gold_dark", lift=0.02)
    for s in (1, -1):
        for t in (1, -1):
            p.add(turned([(0.026, 0), (0.040, 0.004), (0.043, 0.012), (0.034, 0.022)], 14, (s * 0.84, t * 0.145, 0)), "gold_dark")
        x, y = s * 0.84, 0.165  # torna direk
        p.add(turned([(0.040, 0.060), (0.044, 0.075), (0.036, 0.095), (0.031, 0.120), (0.034, 0.300), (0.036, 0.480), (0.030, 0.500), (0.043, 0.515), (0.043, 0.535), (0.031, 0.552), (0.034, 0.800), (0.034, 1.220), (0.031, 1.265), (0.043, 1.282), (0.043, 1.320), (0.031, 1.340),
                              (0.032, 1.560), (0.043, 1.600), (0.043, 1.640), (0.028, 1.655), (0.036, 1.672)], 16, (x, y, 0)), "wood_dark", "matte", lift=0.05)
        p.add(turned([(0.030, 1.668), (0.040, 1.676), (0.026, 1.686), (0.045, 1.706), (0.050, 1.728), (0.040, 1.752), (0.018, 1.768), (0.012, 1.780), (0, 1.786)], 18, (x, y, 0), lobes=0), "gold", lift=0.02)
    for z, high in ((0.525, 0.052), (1.300, 0.062), (1.620, 0.062)):
        p.add(box((1.62, 0.036, high), (0, 0.165, z), 0.009), "wood", "matte", lift=0.05)
        p.add(box((1.60, 0.006, high * 0.34), (0, 0.1445, z), 0.0025), "wood_light", "matte", lift=0.02)
    # Arkalık: tek tek tahtalar
    each = 1.60 / 9
    for k in range(9):
        shape = board(0.722, each - 0.005, 0.016, dice, 3, 0.0, 0.004)
        p.add(placed(shape, ((k - 4) * each, 0.168, 0.912), (HALF, HALF, 0)), ("wood_light", "wood")[k % 2], "matte", lift=dice.uniform(-0.03, 0.05))
    p.add(box((1.62, 0.010, 0.74), (0, 0.181, 0.912), 0), "wood_dark", "matte", lift=-0.1)
    parts = [p]
    for i, (x, top) in enumerate(HEADS):
        if top < 1.3:
            p.add(turned([(0.078, 0.070), (0.092, 0.076), (0.094, 0.090), (0.070, 0.104), (0.044, 0.118), (0.034, 0.150), (0.030, 0.200), (0.046, 0.218), (0.046, 0.232), (0.031, 0.248), (0.037, 0.330), (0.049, 0.420), (0.044, 0.480), (0.030, 0.530),
                          (0.048, 0.546), (0.048, 0.562), (0.034, 0.576), (0.034, 0.640), (0.050, top - 0.350)], 20, (x, FRONT, 0)), "wood", "matte", lift=0.06)
            p.add(ring(0.0475, 0.0050, (x, FRONT, 0.225), 20, tube_sides=6), "gold", lift=0.03)
            p.add(ring(0.0495, 0.0050, (x, FRONT, 0.554), 20, tube_sides=6), "gold", lift=0.03)
        else:  # yukarıdakiler kirişten kıvrılıp gelir
            p.add(wire([(x, 0.150, 1.235), (x, 0.085, 1.165), (x, 0.0, 1.155), (x, FRONT - 0.004, 1.195), (x, FRONT, top - 0.345)], [0.022, 0.026, 0.027, 0.026, 0.034], 12, 5), "wood", "matte", lift=0.06)
            p.add(box((0.085, 0.020, 0.130), (x, 0.142, 1.250), 0.008), "wood_dark", "matte", lift=0.08)
            for dz in (-0.045, 0.045):
                p.add(ball((0.0085, 0.005, 0.0085), (x, 0.131, 1.250 + dz), 9, 5), "gold", lift=0.05)
        p.add(turned([(0.048, top - 0.352), (0.056, top - 0.345), (0.056, top - 0.334), (0.046, top - 0.328)], 20, (x, FRONT, 0)), "gold", lift=0.03)
        _dummy(p, x, top, MOODS[i])
        parts.append(slot(f"slot_{i + 1}", (x, FRONT, top)))
    # Şapka takan, başını bu aynada görür: camı oyunda yansıtır (visuals/mirrors)
    oval = [(sin(-2 * pi * k / 40) * 0.195, 1.74 + cos(2 * pi * k / 40) * 0.275) for k in range(40)]
    p.add(placed(swept(oval, [(0, 0), (0, 0.014), (0.005, 0.024), (0.013, 0.027), (0.019, 0.022), (0.023, 0.026), (0.029, 0.024), (0.032, 0.010), (0.032, 0)]), (0, 0.147, 0)), "gold_dark", lift=0.02)
    p.add(placed(pearls(inset(oval, 0.0125), 0.030, 0.0065, 0.027), (0, 0.147, 0)), "gold", lift=0.10)
    for a, k in ((0, 1.0), (0.55, 0.8), (-0.55, 0.8)):
        p.add(placed(leaf(0.085 * k, 0.040, 0.010, bend=0.012), (0, 0.130, 1.992), (0, a, 0)), "gold", lift=0.05)
    p.add(orb((0.020, 0.014, 0.020), (0, 0.122, 1.998), 12, 7), "ruby", "jewel", lift=0.1)
    parts.append(pane(inset(oval, 0.025), out=-0.134, bevel=0.016))
    _done(p, reach=0.10)
    return parts


# --- Un çuvalları ---

SACK = [(0.0, 0.004), (0.110, 0.0), (0.170, 0.008), (0.212, 0.040), (0.232, 0.105), (0.235, 0.175), (0.228, 0.270), (0.206, 0.365), (0.168, 0.440), (0.110, 0.492), (0.066, 0.515)]


def _girth(z):
    for (a, q), (b, w) in zip(SACK[1:], SACK[2:]):
        if q <= z <= w:
            return a + (b - a) * (z - q) / (w - q)
    return SACK[-1][0]


def _sack(p, at, rot=(0, 0, 0), size=1.0, color="cream", tie="leather", seed=1, patch=None, buried=False):
    """Ağzı iple bağlı dolu çuval; at tabanının ortasıdır. Önünde başak damgası, yanlarında dikiş. buried: ağzı üstündeki çuvalın altında kalır, çizilmez."""
    dice = random.Random(seed)
    put = lambda shape: placed(shape, at, rot, size)
    slip = [dice.uniform(0, TAU) for _ in range(4)]

    def swell(a, z):
        """Unun kumaşı yer yer şişirmesi; ağza doğru büzgü."""
        t = z / 0.515
        return 1 + 0.016 * sin(3 * a + slip[0] + 5 * t) + 0.012 * sin(5 * a + slip[1] - 7 * t) + 0.045 * max(0, t - 0.72) / 0.28 * cos(12 * a + slip[2])

    def front(x, z, out=0.0):
        r = _girth(z)
        a = atan2(-(max(1 - min(abs(x) / r, 0.98) ** 2, 0)) ** 0.5, x / r)
        k = swell(a, z)
        return Vector((x * k, sin(a) * r * k * 0.76 - out, z))
    smooth_ = [(q.x, q.z) for q in curve([(r, 0, z) for r, z in SACK[1:]], 2)]
    p.add(put(turned(SACK[:1] + smooth_, 36, squash=(1, 0.76), wave=lambda a, r, z, k: (r * swell(a, z), z))), color, "matte", lift=0.0)
    if not buried:  # büzülen ağız
        p.add(put(turned([(0.062, 0.508), (0.058, 0.528), (0.064, 0.545, 0.10), (0.092, 0.585, 0.16), (0.118, 0.622, 0.20), (0.108, 0.624, 0.18), (0.070, 0.585, 0.12), (0.035, 0.560), (0, 0.556)], 40, squash=(1, 0.82), lobes=10, twist=0.10)), color, "matte", lift=0.05)
        for dz in (0.0, 0.0125):
            p.add(put(ring(0.0635, 0.0074, (0, 0, 0.5215 + dz), 24, tube_sides=6, squash=(1, 0.86))), tie, "matte", lift=0.05)
        knot = Vector((0.012, -0.062, 0.526))
        p.add(put(orb((0.014, 0.011, 0.012), knot, 9, 6)), tie, "matte", lift=0.10)
        for s, long in ((1, 0.085), (-1, 0.062)):
            p.add(put(wire([knot, knot + Vector((s * 0.020, -0.016, -0.012)), knot + Vector((s * 0.034, -0.030 - 0.02 * (long > 0.07), -long))], [0.0052, 0.0050, 0.0068], 6, 4)), tie, "matte", lift=0.05)
    # Dipteki kulaklar ve yan dikiş
    for s in (1, -1):
        ear = [(0.165 * s, 0, 0.030), (0.205 * s, 0, 0.034), (0.236 * s, 0, 0.022), (0.250 * s, 0, 0.040)]
        p.add(put(tube([Vector(q) for q in ear], [0.040, 0.030, 0.018, 0.004], 9, 0.62)), color, "matte", lift=0.02)
        seam = [Vector((s * _girth(z) * swell(0 if s > 0 else pi, z) * 1.004, 0, z)) for z in (0.050 + 0.026 * k for k in range(17))]
        p.add(put(tube(seam, 0.0032, 5)), color, "matte", lift=-0.10)
        p.add(put(joined([tube([q + Vector((0.001 * s, -0.011, 0.004)), q + Vector((0.0040 * s, 0, 0)), q + Vector((0.001 * s, 0.011, -0.004))], 0.0016, 4) for q in seam[1:-1]])), tie, "matte", lift=0.05)
    # Damga: çemberin içinde başak
    mid = 0.225
    for r, w in ((0.094, 0.0032), (0.083, 0.0018)):
        p.add(put(tube([front(cos(a) * r, mid + sin(a) * r, 0.0004) for a in (TAU * k / 32 for k in range(32))], w, 4, closed=True)), "gold_dark", "matte", lift=-0.06)
    p.add(put(tube([front(0.004 * sin(k), mid - 0.066 + 0.016 * k, 0.0005) for k in range(8)], 0.0034, 5)), "gold_dark", "matte", lift=-0.06)
    grains = []
    for k in range(5):
        for s in (1, -1):
            x, z = s * (0.0155 + 0.003 * (k in (1, 2))), mid - 0.012 + 0.0165 * k
            grains.append(placed(ball((0.0078, 0.0030, 0.0150), (0, 0, 0), 9, 5), front(x, z, 0.0006), (0, s * 0.52, atan2(x, 0.30))))
    grains.append(placed(ball((0.0078, 0.0030, 0.0160), (0, 0, 0), 9, 5), front(0, mid + 0.070, 0.0006)))
    p.add(put(joined(grains)), "gold_dark", "matte", lift=-0.02)
    for s in (1, -1):
        p.add(put(placed(ball((0.0070, 0.0024, 0.028), (0, 0, 0), 9, 5), front(s * 0.020, mid - 0.042, 0.0004), (0, s * 0.85, 0))), "gold_dark", "matte", lift=-0.04)
    if patch:
        x0, z0 = 0.112, 0.105
        rows = [[front(x0 + (u - 0.5) * 0.086 + (v - 0.5) * 0.014, z0 - (v - 0.5) * 0.078 + (u - 0.5) * 0.014, 0.0055) for u in (0, 0.25, 0.5, 0.75, 1)] for v in (0, 0.25, 0.5, 0.75, 1)]
        p.add(put(cloth(rows, (0, 0.010, 0))), patch, "matte", lift=0.04)
        edge = rows[0] + [r[-1] for r in rows[1:]] + rows[-1][-2::-1] + [r[0] for r in rows[-2:0:-1]]
        middle = sum(edge, Vector()) / len(edge)
        stitches = []
        for a, b in zip(edge, edge[1:] + edge[:1]):
            for t in (0.25, 0.75):
                q = a.lerp(b, t)
                stitches.append(tube([q + (middle - q) * 0.13 + Vector((0, -0.0008, 0)), q + (q - middle) * 0.10 + Vector((0, 0.0005, 0))], 0.0018, 4))
        p.add(put(joined(stitches)), "white", "matte", lift=0.08)


def flour_sack():
    p = Piece("flour_sack", smooth=60)
    _sack(p, (0, 0, 0), seed=3, patch="blue")
    return _done(p, reach=0.10)


def flour_sack_pile():
    """Altı çuval, biri açık; yerde saçılmış un, kürek ve undan geçen bir farenin izleri."""
    p = Piece("flour_sack_pile", smooth=60)
    _sack(p, (-0.46, 0.12, 0.0), (0, 0, 0.15), seed=1, buried=True)
    _sack(p, (0.02, 0.16, 0.0), (0, 0, -0.08), 1.04, "white", "red", seed=2)
    _sack(p, (0.50, 0.10, 0.0), (0, 0, -0.25), 0.98, seed=5, patch="blue", buried=True)
    _sack(p, (-0.52, 0.12, 0.60), (0, HALF + 0.10, 0.10), 0.96, seed=7)
    _sack(p, (0.62, 0.18, 0.60), (0, -HALF - 0.08, -0.05), 0.92, "white", "red", seed=9)
    # Ağzı açık çuval: kenarı dışa kıvrık
    at = (-0.16, -0.36, 0)
    lump = lambda a, r, z, k: (r * (1 + 0.014 * sin(3 * a + 8 * z) + 0.012 * sin(5 * a - 9 * z)), z)
    p.add(turned([(0, 0.004), (0.110, 0), (0.160, 0.008), (0.192, 0.045), (0.204, 0.120), (0.200, 0.200), (0.188, 0.270), (0.180, 0.305)], 34, at, squash=(1, 0.88), wave=lump), "cream", "matte")
    p.add(turned([(0.178, 0.262), (0.205, 0.258), (0.219, 0.272), (0.216, 0.300), (0.206, 0.330), (0.192, 0.345), (0.178, 0.340), (0.172, 0.310), (0.168, 0.280)], 34, at, squash=(1, 0.88), wave=lambda a, r, z, k: (r * (1 + 0.020 * sin(4 * a + 1) + 0.012 * sin(9 * a)), z + 0.006 * sin(5 * a))), "cream", "matte", lift=0.06)
    p.add(turned([(0.172, 0.296), (0.150, 0.318), (0.105, 0.352), (0.052, 0.378), (0, 0.386)], 30, at, squash=(1, 0.88), wave=lambda a, r, z, k: (r, z + 0.008 * sin(3 * a + k) + 0.005 * sin(5 * a - k))), "white", "matte", lift=0.14)
    # Kürek: unun içine saplı
    scoop = lambda shape: placed(shape, (at[0] + 0.030, at[1] - 0.012, 0.385), (0.10, 0.62, 0.20))
    half = [[Vector((cos(a) * 0.046 * k, sin(a) * 0.046 * k, z)) for a in (pi * i / 12 - pi for i in range(13))] for k, z in ((0.55, -0.095), (0.95, -0.070), (1.0, 0.0), (0.92, 0.030), (0.40, 0.040))]
    p.add(scoop(cloth(half, (0, 0.0035, 0))), "steel", lift=0.02)
    p.add(scoop(turned([(0.011, 0.030), (0.015, 0.042), (0.011, 0.054), (0.0125, 0.080), (0.0165, 0.120), (0.0150, 0.158), (0.0100, 0.172), (0.0135, 0.184), (0.008, 0.196), (0, 0.198)], 14, (0, -0.012, 0))), "wood_dark", "matte", lift=0.08)
    p.add(scoop(ring(0.0125, 0.0030, (0, -0.012, 0.052), 14, tube_sides=5)), "gold")
    # Yerdeki un
    dice = random.Random(4)
    spill = lambda a, r, z, k: (r * (1 + 0.13 * sin(3 * a + 0.6) + 0.09 * sin(5 * a + 2) + 0.05 * sin(9 * a)), z)
    p.add(turned([(0.285, 0.0), (0.280, 0.0045), (0.235, 0.0100), (0.150, 0.0170), (0.070, 0.0230), (0, 0.0245)], 48, (0.13, -0.43, 0), squash=(1.12, 0.58), wave=spill), "white", "matte", lift=0.16)
    for _ in range(9):
        a, r = dice.uniform(-1.3, 0.7), dice.uniform(0.37, 0.52)
        w = dice.uniform(0.014, 0.040)
        p.add(turned([(w, 0), (w * 0.9, 0.004), (w * 0.4, 0.008), (0, 0.009)], 12, (0.13 + cos(a) * r, -0.42 + sin(a) * r * 0.36, 0.0012), squash=(1, dice.uniform(0.7, 1.0))), "white", "matte", lift=0.16)
    for k in range(6):  # fare ayak izleri, undan çıkıp gider
        x, y = 0.34 + 0.052 * k, -0.455 + 0.012 * sin(k * 1.3) + (0.013 if k % 2 else -0.013)
        paw = [orb((0.0075, 0.0060, 0.0022), (x, y, 0.0012), 7, 3)] + [orb((0.0030, 0.0025, 0.0018), (x + 0.0105, y + t * 0.0055, 0.0012), 5, 3) for t in (-1, 0, 1)]
        if x > 0.46:
            p.add(joined(paw), "white", "matte", lift=0.14)
    return _done(p, reach=0.12)


# --- Dart ---

BULL_Y = 1.73                                    # tahtanın ortasının yerden yüksekliği
SECTORS = (20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5)  # tepeden saat yönünde
BULL, OUTER = 0.035, 0.075                       # 50 ve 25
TRIPLE, DOUBLE, RIM = (0.180, 0.215), (0.300, 0.340), 0.450
BOARD = 0.105                                    # tahtanın yüzünün duvardan uzaklığı


def _target(at, back):
    """Tahtanın tek parça ağı: her göz kendi renginde. (köşeler, yüzler, dokudaki yerler)"""
    steps = 60  # göz başına 3 dilim
    radii = (BULL, OUTER, TRIPLE[0], TRIPLE[1], DOUBLE[0], DOUBLE[1], RIM)
    x0, y0, z0 = at
    verts = [(x0, y0, z0)]
    for r in radii:
        # Göz sınırları 9 derecenin katlarındadır; açı tepeden saat yönündedir
        verts += [(x0 + sin(2 * pi * (k - 1.5) / steps) * r, y0, z0 + cos(2 * pi * (k - 1.5) / steps) * r) for k in range(steps)]
    ring_at = lambda i, k: 1 + i * steps + k % steps
    last = len(verts)
    verts += [(x, y0 + back, z) for x, y, z in verts[ring_at(len(radii) - 1, 0):ring_at(len(radii) - 1, 0) + steps]] + [(x0, y0 + back, z0)]
    faces, colors = [], []
    for k in range(steps):
        even = (k // 3) % 2 == 0  # 20 siyahtır
        faces.append([0, ring_at(0, k), ring_at(0, k + 1)])
        colors.append("red")
        bands = ("green", "black" if even else "cream", "red" if even else "green", "black" if even else "cream", "red" if even else "green", "charcoal")
        for i, color in enumerate(bands):
            faces.append([ring_at(i, k), ring_at(i + 1, k), ring_at(i + 1, k + 1), ring_at(i, k + 1)])
            colors.append(color)
        faces.append([ring_at(len(radii) - 1, k), last + k, last + (k + 1) % steps, ring_at(len(radii) - 1, k + 1)])
        colors.append("black")
        faces.append([last + steps, last + (k + 1) % steps, last + k])
        colors.append("black")
    return verts, faces, [color_uv(c, 0.5) for c, f in zip(colors, faces) for _ in f]


def dart_board():
    """Yerden 2,30 m tahta pano. bull: tahtanın yüzünün ortası. Puanlar: dart_face.gd."""
    p = Piece("dart_board", smooth=42)
    dice = random.Random(6)
    each = 0.98 / 6
    for k in range(6):
        p.add(placed(board(2.06, each - 0.005, 0.030, dice, 5, 0.0, 0.005), ((k - 2.5) * each, -0.0375, 1.13), (HALF, HALF, 0)), ("wood", "wood_light")[k % 2], "matte", lift=dice.uniform(-0.04, 0.05))
    p.add(box((1.00, 0.010, 2.10), (0, -0.005, 1.13), 0.0), "wood_dark", "matte", lift=-0.1)
    for s in (1, -1):
        x = s * 0.505
        p.add(box((0.070, 0.050, 2.12), (x, -0.026, 1.16), 0.010), "wood_dark", "matte", lift=0.04)
        p.add(box((0.030, 0.016, 1.96), (x, -0.053, 1.16), 0.006), "wood", "matte", lift=0.02)
        for z in (0.165, 2.155):
            p.add(placed(domed(smooth_outline([(-0.028, 0), (0, -0.028), (0.028, 0), (0, 0.028)], 2), 0.006, 0.010, (0, 0)), (x, -0.050, z)), "gold", lift=0.03)
        p.add(turned([(0.026, 2.215), (0.036, 2.222), (0.036, 2.232), (0.018, 2.240), (0.034, 2.258), (0.035, 2.276), (0.022, 2.294), (0, 2.300)], 18, (x, -0.036, 0)), "gold", lift=0.03)
    p.add(box((1.08, 0.080, 0.100), (0, -0.041, 0.05), 0.014), "wood_dark", "matte", lift=0.05)
    p.add(box((1.02, 0.014, 0.028), (0, -0.084, 0.055), 0.006), "wood", "matte", lift=0.02)
    crest = smooth_outline([(-0.47, 0.0), (0.47, 0.0), (0.47, 0.055), (0.30, 0.062), (0.17, 0.085), (0, 0.110), (-0.17, 0.085), (-0.30, 0.062), (-0.47, 0.055)], 2)
    p.add(plate(crest, 0.044, 0.010, (0, -0.004, 2.150), centre=(0, 0.04)), "wood_dark", "matte", lift=0.05)
    p.add(placed(turned([(0.036, 0), (0.038, 0.004), (0.032, 0.008), (0, 0.009)], 24, rot=FACE), (0, -0.047, 2.206)), "gold", lift=0.0)
    _emblem(p, (0, -0.0555, 2.206), 0.052)
    # Tahtanın halkası: fıçı çemberi
    p.add(turned([(0.500, 0.036), (0.500, 0.060), (0.490, 0.070), (0.470, 0.072), (0.462, 0.066), (0, 0.066)], 56, (0, 0, BULL_Y), FACE), "wood", "matte", lift=0.0)
    p.add(ring(0.501, 0.0075, (0, -0.048, BULL_Y), 56, FACE, 6), "iron", lift=0.08)
    for k in range(10):
        a = TAU * (k + 0.5) / 10
        p.add(ball((0.0085, 0.0055, 0.0085), (sin(a) * 0.483, -0.0715, BULL_Y + cos(a) * 0.483), 9, 5), "gold", lift=0.05)
    verts, faces, uvs = _target((0, -BOARD, BULL_Y), 0.045)
    Part.add_mesh(p, verts, faces, uvs, "palette")
    p.tones += [None] * len(faces)
    # Tel örümcek: gözlerin arasındaki sınırlar
    web = [ring(r, 0.0015, (0, -BOARD - 0.0030, BULL_Y), 60 if r > 0.1 else 30, FACE, 4) for r in (BULL, OUTER, *TRIPLE, *DOUBLE)]
    for k in range(20):
        a = TAU * (k + 0.5) / 20
        web.append(tube([(sin(a) * r, -BOARD - 0.0030, BULL_Y + cos(a) * r) for r in (OUTER, DOUBLE[1] + 0.012)], 0.0015, 4))
    p.add(joined(web), "silver", lift=0.05)
    p.add(ring(RIM + 0.004, 0.0100, (0, -BOARD + 0.010, BULL_Y), 60, FACE, 7), "iron", lift=0.06)
    for i, number in enumerate(SECTORS):
        a = 2 * pi * i / 20
        up = a if cos(a) > -0.1 else a + pi  # alt yarıda da düz okunur
        _write(p, str(number), (sin(a) * 0.396, -BOARD - 0.0040, BULL_Y + cos(a) * 0.396), 0.060, "silver", (0, up, 0), 0.16, 0.004)
    # Üstte iki küçük lamba
    for s in (1, -1):
        p.add(wire([(s * 0.36, -0.030, 2.190), (s * 0.36, -0.080, 2.240), (s * 0.36, -0.115, 2.222)], 0.0070, 8, 4), "gold_dark", lift=0.05)
        p.add(turned([(0.017, 0.008), (0.022, 0.0), (0.022, -0.006), (0.014, -0.010)], 14, (s * 0.36, -0.036, 2.190), FACE), "gold_dark", lift=0.05)
        p.add(turned([(0, 0.026), (0.013, 0.024), (0.015, 0.012), (0.030, -0.002), (0.043, -0.020), (0.045, -0.024), (0.041, -0.022), (0.027, -0.006), (0, 0.004)], 22, (s * 0.355, -0.110, 2.206), (0.5, 0, 0)), "green", "glaze", lift=0.02)
        p.add(ball((0.019, 0.019, 0.021), (s * 0.355, -0.104, 2.192), 12, 8), "yellow", "flame", tones=lambda v, t, way: 0.75)
    # Altta okların rafı: delikli
    p.add(box((0.62, 0.086, 0.020), (0, -0.0815, 1.086), 0.006), "wood_dark", "matte", lift=0.06)
    p.add(box((0.62, 0.012, 0.040), (0, -0.128, 1.098), 0.005), "wood", "matte", lift=0.05)
    for k in range(6):
        p.add(ring(0.0110, 0.0032, ((k - 2.5) * 0.085, -0.082, 1.0965), 12, tube_sides=5), "gold", lift=0.02)
        p.add(turned([(0.0095, 0), (0, 0.0006)], 10, ((k - 2.5) * 0.085, -0.082, 1.0963)), "black", "matte", lift=-0.1)
    for s in (1, -1):
        p.add(placed(plate(smooth_outline([(0, 0.004), (0, -0.100), (0.012, -0.100), (0.022, -0.055), (0.050, -0.022), (0.075, -0.010), (0.075, 0.004)], 2), 0.018, 0.004, (0, 0.009, 0), centre=(0.025, -0.03)), (s * 0.24, -0.040, 1.075), (0, 0, -HALF)), "wood", "matte", lift=0.05)
    # Iskaların izleri ve duvara iğnelenmiş not
    for x, z in ((-0.30, 0.90), (0.18, 0.83), (0.33, 1.00), (-0.12, 0.72), (0.41, 0.62), (-0.40, 0.55), (0.06, 0.97), (-0.42, 1.18), (0.44, 1.22), (-0.45, 2.10), (0.30, 0.38)):
        p.add(turned([(0.0078, 0.001), (0.0070, 0.003), (0.0035, 0.0012), (0, 0.0008)], 9, (x, -0.0374, z), FACE), "black", "matte", lift=-0.05)
    note = lambda shape: placed(shape, (0.06, -0.0385, 0.58), (0, 0.09, 0))
    rows = [[((u - 0.5) * 0.26, -0.004 - 0.016 * max(0, abs(u - 0.5) * 2 - 0.55) ** 1.5 * (v > 0.5) - 0.010 * (v * v * 0.4), 0.050 - 0.100 * v) for u in (0, 0.15, 0.35, 0.5, 0.65, 0.85, 1)] for v in (0, 0.33, 0.66, 1)]
    p.add(note(cloth(rows, (0, 0.0022, 0))), "cream", "matte", lift=0.12)
    _emblem(p, (0.055, -0.0465, 0.592), 0.095, (0, 0.09, 0), thick=0.003)
    p.add(note(turned([(0.0095, 0), (0.0095, 0.004), (0.0060, 0.007), (0.0060, 0.012), (0.0100, 0.015), (0.0085, 0.020), (0, 0.021)], 14, (0, -0.004, 0.041), FACE)), "red", "glaze", lift=0.04)
    return _done(p, reach=0.09) + [slot("bull", (0, -BOARD, BULL_Y))]


def dart():
    """Ucu başlangıç noktasında, gövdesi +Z'de: look_at ile -Z'ye uçar. Tüyü oyuncunun rengindedir."""
    p = Piece("dart", smooth=42)
    back = lambda shape: placed(shape, (0, 0, 0), (HALF, 0, 0))  # yukarı doğru çizilen ok geriye yatar
    p.add(back(turned([(0, 0), (0.0012, 0.004), (0.0022, 0.012), (0.0025, 0.036), (0.0034, 0.040), (0.0034, 0.044)], 12)), "silver", lift=0.05)
    grip = [(0.0040, 0.041), (0.0070, 0.045), (0.0088, 0.053)]
    for k in range(6):  # parmakların tuttuğu boğumlar
        z = 0.056 + 0.0062 * k
        grip += [(0.0096, z), (0.0096, z + 0.0030), (0.0080, z + 0.0038), (0.0080, z + 0.0052)]
    grip += [(0.0092, 0.0955), (0.0084, 0.106), (0.0058, 0.114), (0.0045, 0.1165)]
    p.add(back(turned(grip, 18)), "gold", lift=0.03)
    p.add(back(turned([(0.0044, 0.114), (0.0044, 0.130), (0.0056, 0.1315), (0.0056, 0.1345), (0.0042, 0.136), (0.0038, 0.196), (0.0050, 0.198), (0.0050, 0.203), (0.0026, 0.207), (0, 0.2075)], 14)), "black", "glaze", lift=0.04)
    p.add(back(ring(0.0056, 0.0011, (0, 0, 0.133), 14, tube_sides=5)), "gold", lift=0.05)
    fin = smooth_outline([(0.0022, 0.141), (0.0090, 0.1425), (0.0225, 0.1540), (0.0305, 0.1640), (0.0305, 0.1860), (0.0265, 0.1980), (0.0150, 0.1985), (0.0022, 0.1935)], 2)
    stripe = [(0.0045, 0.1640), (0.0268, 0.1690), (0.0268, 0.1770), (0.0045, 0.1745)]
    tinted = []
    for k in range(4):
        turn = lambda shape: back(placed(shape, (0, 0, 0), (0, 0, HALF * k + HALF / 2)))
        tinted.append(turn(plate(fin, 0.0020, 0.0006, (0, 0.0010, 0), centre=(0.016, 0.170))))
        p.add(turn(plate(stripe, 0.0032, 0.0002, (0, 0.0016, 0), centre=(0.016, 0.171))), "white", "matte", lift=0.10)
    _done(p, reach=0.02)
    for shape in tinted:
        Part.add(p, shape, "tint")
    return [p]


# --- Kazananların tahtası ---

def score_board():
    """Kazananların yazıldığı kara tahta. text: yazılacak alanın (0,80 x 0,42 m) sol üst köşesi."""
    p = Piece("score_board", smooth=45)
    w, h = 0.50, 0.75
    p.add(box((2 * w - 0.05, 0.016, h - 0.05), (0, -0.012, h / 2), 0.0), "wood_dark", "matte")
    n = 12
    slate = [[((u / n - 0.5) * (2 * w - 0.09), -0.0275, h - 0.045 - (h - 0.09) * v / n) for u in range(n + 1)] for v in range(n + 1)]
    p.add(cloth(slate, (0, 0.006, 0)), "black", "matte", tones=lambda v, t, way: 0.60 + 0.05 * sin(v.x * 9 + v.z * 5) * sin(v.z * 11 - v.x * 3) + min(t - 0.54, 0) * 0.5)
    rim = [(-w, 0), (w, 0), (w, h), (-w, h)]
    p.add(swept(rim, [(0, 0), (0, 0.032), (0.006, 0.042), (0.014, 0.046), (0.028, 0.046), (0.036, 0.040), (0.044, 0.042), (0.052, 0.034), (0.055, 0.024)]), "wood", "matte", lift=0.04)
    for s in (1, -1):
        for z, t in ((0.0275, 1), (h - 0.0275, -1)):  # pirinç köşelikler
            corner = smooth_outline([(-0.026, -0.026), (0.075, -0.026), (0.083, -0.008), (0.050, 0.004), (0.020, 0.020), (0.004, 0.050), (-0.008, 0.083), (-0.026, 0.075)], 2)
            shape = plate(corner if s * t < 0 else [(z_, x_) for x_, z_ in corner], 0.004, 0.0015, centre=(0.0, 0.0))
            turn = {(1, 1): pi / 2 * 3, (1, -1): pi, (-1, 1): 0.0, (-1, -1): pi / 2}[(s, t)]
            p.add(placed(shape, (s * (w - 0.0275), -0.0455, z), (0, turn, 0), (0.86, 1, 0.86)), "gold", lift=0.0)
            p.add(ball((0.0075, 0.0045, 0.0075), (s * (w - 0.0275), -0.0500, z), 9, 5), "gold", lift=0.08)
    y = -0.0285
    chalk = lambda pts, color="white", r=0.0024, closed=False: p.add(tube([(x, y, z) for x, z in pts], r, 5, closed=closed), color, "matte", lift=0.10)
    # Tebeşirle çizilmiş kupa, dört işaret ve başlığın altındaki çizgi
    for k, x in enumerate((-0.37, -0.25, 0.25, 0.37)):
        for outline in suit(SUITS[k], 20):
            p.add(plate([(x + a * 0.034, 0.625 + b * 0.034) for a, b in outline], 0.0022, 0.0004, (0, y + 0.001, 0), centre=(x, 0.625)), "red" if k in (1, 2) else "white", "matte", lift=0.12)
    cup = smooth_outline([(-0.060, 0.055), (0, 0.055), (0.060, 0.055), (0.054, 0.012), (0.022, -0.018), (0.010, -0.032), (0.012, -0.046), (0.036, -0.056), (0, -0.058), (-0.036, -0.056), (-0.012, -0.046), (-0.010, -0.032), (-0.022, -0.018), (-0.054, 0.012)], 2)
    p.add(plate([(x, 0.630 + z) for x, z in cup], 0.0022, 0.0004, (0, y + 0.001, 0), centre=(0, 0.63)), "yellow", "matte", lift=0.05)
    star = [(cos(HALF + TAU * k / 10) * (0.020 if k % 2 == 0 else 0.0085), 0.654 + sin(HALF + TAU * k / 10) * (0.020 if k % 2 == 0 else 0.0085)) for k in range(10)]
    p.add(plate(star, 0.0016, 0.0003, (0, y - 0.0012, 0), centre=(0, 0.654)), "white", "matte", lift=0.15)
    for s in (1, -1):
        chalk([(q.x, q.z) for q in curve([(s * 0.057, 0, 0.674), (s * 0.086, 0, 0.668), (s * 0.080, 0, 0.640), (s * 0.044, 0, 0.622)], 4)], "yellow", 0.0040)
        for a in (0.35, 0.75, 1.15):  # kupanın ışıltısı
            chalk([(s * sin(a) * q, 0.640 + cos(a) * q) for q in (0.098, 0.116)], "white", 0.0020)
    chalk([(-0.41 + 0.041 * k, 0.5455 + 0.0022 * sin(k * 1.9) + 0.0012 * sin(k * 4.1)) for k in range(21)], "white", 0.0030)
    # Tebeşir rafı
    p.add(box((0.56, 0.058, 0.014), (0, -0.074, 0.040), 0.005), "wood_dark", "matte", lift=0.08)
    p.add(box((0.56, 0.010, 0.026), (0, -0.100, 0.046), 0.004), "wood", "matte", lift=0.05)
    for s in (1, -1):
        p.add(placed(plate(smooth_outline([(0, 0), (0, -0.034), (0.010, -0.032), (0.022, -0.014), (0.044, -0.006), (0.044, 0)], 2), 0.012, 0.003, (0, 0.006, 0), centre=(0.014, -0.010)), (s * 0.20, -0.046, 0.034), (0, 0, -HALF)), "wood_dark", "matte", lift=0.08)
    for x, c, a, long in ((-0.215, "white", 0.10, 0.060), (-0.120, "red", -0.16, 0.044), (-0.050, "yellow", 0.06, 0.052)):
        p.add(placed(turned([(0, 0), (0.0055, 0.0004), (0.0066, 0.003), (0.0066, long - 0.004), (0.0050, long), (0, long)], 12), (x - long / 2, -0.076, 0.0538), (0, HALF, a)), c, "matte", lift=0.08)
    felt = lambda shape: placed(shape, (0.165, -0.074, 0.0470), (0, 0, 0.12))
    p.add(felt(stacked([(round_rect(0.108, 0.042, 0.006, 2), 0.0), (round_rect(0.110, 0.044, 0.006, 2), 0.004), (round_rect(0.108, 0.042, 0.006, 2), 0.013)])), "blue", "matte", lift=0.0)
    p.add(felt(stacked([(round_rect(0.108, 0.040, 0.006, 2), 0.013), (round_rect(0.108, 0.040, 0.006, 2), 0.020), (round_rect(0.092, 0.026, 0.006, 2), 0.030), (round_rect(0.080, 0.018, 0.006, 2), 0.031)])), "wood_light", "matte", lift=0.06)
    p.add(turned([(0.030, 0), (0.020, 0.0012), (0, 0.0016)], 14, (0.075, -0.074, 0.0470), squash=(1, 0.5)), "white", "matte", lift=0.05)  # tebeşir tozu
    for s in (1, -1):  # asıldığı ip
        p.add(ring(0.0085, 0.0022, (s * 0.30, -0.020, h + 0.006), 12, FACE, 5), "gold", lift=0.05)
        rope = [Vector((s * 0.30, -0.020, h + 0.012)).lerp(Vector((0, -0.020, h + 0.085)), k / 26) for k in range(27)]
        for o in (0, pi):
            p.add(tube([q + Vector((0, cos(k * 1.1 + o), sin(k * 1.1 + o))) * 0.0026 for k, q in enumerate(rope)], 0.0030, 5), "leather", "matte", lift=0.05)
    p.add(turned([(0.0045, 0), (0.0045, 0.018), (0.0130, 0.020), (0.0135, 0.024), (0.008, 0.030), (0, 0.031)], 14, (0, -0.004, h + 0.080), FACE), "iron", lift=0.08)
    return _done(p, reach=0.06) + [slot("text", (-0.40, -0.0302, 0.525))]


# --- Soygun panosu ---

def _snap(p, at, size, tilt, draw, pin="red"):
    """Mantara iğnelenmiş fotoğraf; draw(put) resmi çizer: put(çizgi, renk, kat, yumuşak)."""
    here = lambda shape: placed(shape, at, (0, tilt, 0))
    frame = [[((u - 0.5) * size, -0.004 - 0.020 * size * max(0, v - 0.55) ** 1.4, (0.60 - 1.22 * v) * size) for u in (0, 0.5, 1)] for v in (0, 0.25, 0.5, 0.75, 1)]
    p.add(here(cloth(frame, (0, 0.0025, 0))), "white", "matte", lift=0.14)
    p.add(here(plate([(x * size, z * size) for x, z in ((-0.42, -0.40), (0.42, -0.40), (0.42, 0.52), (-0.42, 0.52))], 0.0075, 0.0004, centre=(0, 0.02))), "blue_dark", "matte", tones=lambda v, t, way: 0.42 + 0.9 * (v.z - at[2] + 0.1))

    def put(outline, color, layer=0, soft=True, lift=0.08):
        line = smooth_outline(outline, 3) if soft else outline
        mx, mz = sum(x for x, _ in line) / len(line), sum(z for _, z in line) / len(line)
        p.add(here(placed(domed([(x * size, z * size) for x, z in line], 0.0014, 0.0012, (mx * size, mz * size), (1.0, 0.85, 0.45)), (0, -0.0072 - 0.0016 * layer, 0))), color, "matte", lift=lift)
    draw(put)
    p.add(here(turned([(0.0045, 0), (0.0045, 0.010), (0.0120, 0.0125), (0.0125, 0.0165), (0.0075, 0.020), (0.0075, 0.026), (0.0125, 0.030), (0.0110, 0.036), (0, 0.038)], 14, (0, -0.002, 0.555 * size), FACE)), pin, "glaze", lift=0.04)


def _oval(x, z, rx, rz, n=14):
    return [(x + cos(TAU * k / n) * rx, z + sin(TAU * k / n) * rz) for k in range(n)]


def _owner_shot(put):
    """Uykulu şato sahibi: gecelik başlığı, kalın bıyık."""
    put([(-0.36, -0.40), (0.36, -0.40), (0.33, -0.25), (0.17, -0.15), (-0.17, -0.15), (-0.33, -0.25)], "purple", 0)
    for s in (1, -1):
        put([(0, -0.17), (s * 0.16, -0.13), (s * 0.20, -0.24), (s * 0.05, -0.27)], "white", 1)
        put(_oval(s * 0.215, 0.035, 0.045, 0.060), "skin", 1, False, 0.0)
    put(_oval(0, 0.03, 0.215, 0.235, 20), "skin", 2, False)
    put([(-0.24, 0.13), (0, 0.17), (0.24, 0.13), (0.22, 0.26), (0.28, 0.36), (0.36, 0.30), (0.34, 0.36), (0.18, 0.49), (-0.06, 0.47), (-0.20, 0.32)], "blue", 3)
    put([(-0.26, 0.10), (0, 0.145), (0.26, 0.10), (0.27, 0.165), (0, 0.21), (-0.27, 0.165)], "white", 4)
    put(_oval(0.355, 0.285, 0.050, 0.050), "white", 5, False, 0.14)
    for s in (1, -1):
        put([(s * 0.035, 0.060), (s * 0.095, 0.040), (s * 0.155, 0.060), (s * 0.150, 0.075), (s * 0.095, 0.058), (s * 0.040, 0.075)], "black", 4, False)
        put(_oval(s * 0.145, -0.035, 0.042, 0.032), "pink", 3, False)
        put([(0, -0.050), (s * 0.075, -0.040), (s * 0.150, -0.075), (s * 0.205, -0.030), (s * 0.195, -0.100), (s * 0.110, -0.135), (0, -0.105)], "wood_dark", 4)
    put(_oval(0, -0.018, 0.042, 0.038), "red", 6, False, 0.04)


def _cat_shot(put):
    put([(-0.27, -0.40), (0.27, -0.40), (0.23, -0.22), (0.12, -0.12), (-0.12, -0.12), (-0.23, -0.22)], "orange", 0, True, -0.05)
    put([(-0.10, -0.40), (0.10, -0.40), (0.08, -0.22), (-0.08, -0.22)], "white", 1)
    for s in (1, -1):
        put([(s * 0.07, 0.20), (s * 0.255, 0.08), (s * 0.265, 0.26), (s * 0.235, 0.43), (s * 0.14, 0.34)], "orange", 1, True, 0.0)
        put([(s * 0.12, 0.22), (s * 0.215, 0.17), (s * 0.220, 0.34)], "pink", 2)
    put(_oval(0, 0.05, 0.275, 0.215, 20), "orange", 2, False)
    for a, long in ((-0.075, 0.075), (0, 0.10), (0.075, 0.075)):
        put([(a - 0.016, 0.255), (a + 0.016, 0.255), (a * 0.8 + 0.004, 0.255 - long), (a * 0.8 - 0.004, 0.255 - long)], "wood", 3, True, -0.05)
    for s in (1, -1):
        put(_oval(s * 0.115, 0.075, 0.066, 0.070), "yellow", 3, False)
        put(_oval(s * 0.110, 0.075, 0.022, 0.058, 10), "black", 4, False, -0.05)
        put(_oval(s * 0.052, -0.050, 0.062, 0.045), "white", 3, False)
        for dz in (0.012, -0.014):
            put([(s * 0.11, -0.045 + dz * 0.4), (s * 0.33, -0.030 + dz * 2.2), (s * 0.33, -0.037 + dz * 2.2), (s * 0.11, -0.053 + dz * 0.4)], "white", 5, False)
    put([(-0.034, -0.012), (0.034, -0.012), (0, -0.045)], "pink", 5, True, 0.0)


def _goose_shot(put):
    put([(-0.17, -0.40), (0.27, -0.40), (0.22, -0.22), (0.125, -0.06), (0.105, 0.12), (-0.075, 0.12), (-0.080, -0.08), (-0.13, -0.24)], "white", 0, True, 0.0)
    put([(-0.12, -0.215), (0.03, -0.245), (0.185, -0.205), (0.170, -0.150), (0.03, -0.185), (-0.10, -0.160)], "red", 1)
    put(_oval(0.010, 0.200, 0.170, 0.155, 18), "white", 1, False)
    put([(-0.10, 0.265), (-0.20, 0.225), (-0.385, 0.185), (-0.370, 0.155), (-0.20, 0.150), (-0.10, 0.120)], "orange", 2)
    put([(-0.12, 0.185), (-0.24, 0.176), (-0.36, 0.168), (-0.24, 0.164), (-0.12, 0.170)], "red_dark", 3, False)
    put(_oval(-0.012, 0.240, 0.046, 0.052), "blue", 2, False, 0.15)
    put(_oval(-0.022, 0.236, 0.026, 0.032, 10), "black", 3, False, -0.05)
    put([(-0.085, 0.340), (-0.010, 0.300), (0.070, 0.285), (0.074, 0.312), (0, 0.330), (-0.075, 0.372)], "black", 4)
    put(_oval(0.080, 0.150, 0.040, 0.026), "pink", 2, False)


def plan_board():
    """Soygun planı: mantar pano, şatonun krokisi, şüphelilerin fotoğrafları ve kırmızı ip. 1,80 x 1,20 m."""
    p = Piece("plan_board", smooth=45)
    dice = random.Random(8)
    w, h = 0.90, 1.20
    n, m = 24, 16
    cork = [[((u / n - 0.5) * (2 * w - 0.10), -0.031, h - 0.05 - (h - 0.10) * v / m) for u in range(n + 1)] for v in range(m + 1)]
    flecks = {}
    p.add(cloth(cork, (0, 0.020, 0)), "leather", "matte", tones=lambda v, t, way: 0.74 + flecks.setdefault((round(v.x, 2), round(v.z, 2)), dice.uniform(-0.05, 0.05)) + min(t - 0.54, 0) * 0.4)
    bits = []
    for _ in range(170):
        x, z = dice.uniform(-0.82, 0.82), dice.uniform(0.09, 1.11)
        bits.append(placed(orb((dice.uniform(0.004, 0.010), 0.0012, dice.uniform(0.003, 0.006)), (0, 0, 0), 6, 3), (x, -0.0312, z), (0, dice.uniform(0, pi), 0)))
    p.add(joined(bits[:100]), "leather", "matte", lift=-0.10)
    p.add(joined(bits[100:]), "cream", "matte", lift=-0.18)
    rim = [(-w, 0), (w, 0), (w, h), (-w, h)]
    p.add(swept(rim, [(0, 0), (0, 0.044), (0.008, 0.054), (0.020, 0.057), (0.038, 0.057), (0.048, 0.050), (0.058, 0.052), (0.068, 0.042), (0.072, 0.026)]), "wood_dark", "matte", lift=0.05)
    for s in (1, -1):
        for z in (0.035, h - 0.035):
            p.add(placed(domed(smooth_outline([(-0.030, 0), (0, -0.030), (0.030, 0), (0, 0.030)], 2), 0.004, 0.009, (0, 0)), (s * (w - 0.035), -0.056, z)), "gold", lift=0.03)
    y = -0.0325
    # Mavi kroki
    x0, z0 = -0.06, 0.56
    here = lambda shape: placed(shape, (x0, y, z0), (0, 0.03, 0))
    sheet = [[((u - 0.5) * 0.74, -0.004 - 0.020 * max(0, abs(u - 0.5) * 2 - 0.80) * (abs(v - 0.5) > 0.35), 0.27 - 0.54 * v) for u in (0, 0.08, 0.3, 0.5, 0.7, 0.92, 1)] for v in (0, 0.12, 0.4, 0.6, 0.88, 1)]
    p.add(here(cloth(sheet, (0, 0.0025, 0))), "blue", "matte", tones=lambda v, t, way: 0.38 + 0.12 * (v.z - z0) + 0.4 * abs(v.x - x0) ** 3)

    def draw(path, color="white", bold=0.0036, closed=False, layer=0):
        p.add(here(tube([(x, -0.0052 - 0.0016 * layer, z) for x, z in path], bold, 5, closed=closed)), color, "matte", lift=0.12)
    draw([(-0.05, -0.20), (-0.30, -0.20), (-0.30, 0.20), (0.30, 0.20), (0.30, -0.20), (0.05, -0.20)])
    draw([(-0.10, 0.20), (-0.10, 0.06)])
    draw([(-0.10, -0.03), (-0.10, -0.08), (-0.30, -0.08)])
    draw([(0.12, 0.20), (0.12, 0.02), (0.20, 0.02)])
    draw([(0.26, 0.02), (0.30, 0.02)])
    for x, z, a in ((-0.05, -0.20, 0.0), (0.26, 0.02, pi)):  # açılan kapıların yayı
        s = 1 if a == 0.0 else -1
        draw([(x + s * sin(q) * 0.075, z + cos(q) * 0.075) for q in (HALF * k / 7 for k in range(8))], "white", 0.0016)
        draw([(x, z), (x, z + 0.075)], "white", 0.0024)
    for sx in (1, -1):  # köşe kuleleri
        for sz in (1, -1):
            draw([(sx * 0.30 + cos(TAU * k / 16) * 0.034, sz * 0.20 + sin(TAU * k / 16) * 0.034) for k in range(16)], closed=True, layer=1)
    for k in range(5):  # merdiven
        draw([(-0.27 + 0.022 * k, 0.10), (-0.27 + 0.022 * k, 0.16)], "white", 0.0018)
    route = curve([(0.0, 0, -0.255), (0.0, 0, -0.10), (0.05, 0, 0.0), (0.20, 0, -0.045), (0.228, 0, 0.085)], 9)
    for a, b in zip(route[::3], route[2::3]):
        draw([(a.x, a.z), ((a.x + b.x) / 2, (a.z + b.z) / 2), (b.x, b.z)], "yellow", 0.0052, layer=1)
    draw([(-0.028, -0.232), (0, -0.258), (0.028, -0.232)], "yellow", 0.0048, layer=2)
    for s in (1, -1):
        draw([(0.226 - s * 0.030, 0.100), (0.226 + s * 0.030, 0.160)], "red", 0.0068, layer=2 + (s > 0))
    draw([(0.226 + cos(TAU * k / 20) * 0.056, 0.130 + sin(TAU * k / 20) * 0.052) for k in range(20)], "red", 0.0030, True, 2)
    for sx in (1, -1):  # bantlar
        for sz in (1, -1):
            p.add(here(placed(box((0.070, 0.0014, 0.024), (0, 0, 0), 0), (sx * 0.352, -0.0125, sz * 0.252), (0, -sx * sz * 0.70, 0))), "cream", "matte", lift=0.06)
    # Fotoğraflar
    pins = {"owner": (-0.62, 0.86, 0.10), "cat": (-0.63, 0.40, -0.08), "goose": (0.64, 0.84, -0.12)}
    for name, face, pin in (("owner", _owner_shot, "red"), ("cat", _cat_shot, "blue"), ("goose", _goose_shot, "green")):
        x, z, tilt = pins[name]
        _snap(p, (x, y, z), 0.27, tilt, face, pin)
    # Soru işareti, çetenin notu, küçük kâğıtlar
    note = lambda shape: placed(shape, (0.63, y, 0.36), (0, 0.10, 0))
    curl = [[((u - 0.5) * 0.245, -0.004 - 0.022 * v ** 3, 0.180 - 0.335 * v) for u in (0, 0.5, 1)] for v in (0, 0.25, 0.5, 0.75, 1)]
    p.add(note(cloth(curl, (0, 0.0025, 0))), "yellow", "matte", tones=lambda v, t, way: 0.56 - 0.25 * (v.z - 0.36))
    mark = curve([(-0.070, -0.0075, 0.100), (-0.048, -0.0075, 0.140), (0.010, -0.0075, 0.150), (0.058, -0.0075, 0.112), (0.044, -0.0085, 0.060), (0.0, -0.0095, 0.025), (-0.004, -0.0110, -0.030)], 5)
    p.add(note(tube(mark, [0.010 + 0.006 * min(k / 8, 1) for k in range(len(mark))], 8, 0.35)), "red", "matte", lift=0.05)
    p.add(note(ball((0.019, 0.006, 0.019), (-0.004, -0.0150, -0.075), 14, 6)), "red", "matte", lift=0.05)
    memo = lambda shape: placed(shape, (0.12, y, 0.985), (0, -0.05, 0))
    p.add(memo(cloth([[((u - 0.5) * 0.215, -0.004 - 0.014 * v ** 3, 0.062 - 0.122 * v) for u in (0, 0.5, 1)] for v in (0, 0.33, 0.66, 1)], (0, 0.0025, 0))), "cream", "matte", lift=0.12)
    _emblem(p, (0.121, y - 0.0085, 0.985), 0.145, (0, -0.05, 0))
    slip = lambda shape: placed(shape, (-0.33, y, 0.985), (0, 0.07, 0))
    p.add(slip(cloth([[((u - 0.5) * 0.20, -0.004 - 0.010 * v ** 3, 0.055 - 0.110 * v) for u in (0, 0.5, 1)] for v in (0, 0.33, 0.66, 1)], (0, 0.0025, 0))), "white", "matte", lift=0.10)
    for k, long in enumerate((0.150, 0.130, 0.145, 0.080)):  # karalama satırları
        z = 0.030 - 0.020 * k
        p.add(slip(tube([(-0.078 + long * q / 14, -0.0072 - 0.010 * ((0.055 - z) / 0.11) ** 3, z + 0.0030 * sin(q * 2.3 + k)) for q in range(15)], 0.0016, 4)), "blue_dark", "matte")
    foot = (pins["owner"][0] - sin(pins["owner"][2]) * 0.158, pins["owner"][1] - cos(pins["owner"][2]) * 0.158)  # yüzünün üstünden ip geçmesin
    heads = [(*foot, "red"), (0.622, 0.530, "red"), (0.115, 1.035, "red"), (-0.334, 1.032, "yellow"), (0.165, 0.665, "red")]
    for x, z, color in heads:
        p.add(turned([(0.0045, 0), (0.0045, 0.010), (0.0120, 0.0125), (0.0125, 0.0165), (0.0075, 0.020), (0.0075, 0.026), (0.0125, 0.030), (0.0110, 0.036), (0, 0.038)], 14, (x, y - 0.003, z), FACE), color, "glaze", lift=0.04)
    # Aralarındaki ip
    top = lambda name: (pins[name][0] + sin(pins[name][2]) * 0.150, pins[name][1] + cos(pins[name][2]) * 0.150)
    goal = (0.165, 0.665)
    for k, (a, b) in enumerate(((top("owner"), goal), (top("cat"), goal), (top("goose"), goal), ((0.622, 0.530), goal), (foot, top("cat")), ((0.115, 1.035), top("goose")))):
        out = y - 0.0200 - 0.0012 * k
        path = curve([(a[0], out, a[1]), ((a[0] + b[0]) / 2, out - 0.002, (a[1] + b[1]) / 2 - 0.018), (b[0], out, b[1])], 6)
        p.add(tube(path, 0.0030, 5), "red", "matte", lift=0.06)
        for q in (a, b):
            p.add(ring(0.0088, 0.0026, (q[0], out, q[1]), 10, FACE, 4), "red", "matte", lift=0.06)
    return _done(p, reach=0.05)


CATALOG = {"hideout": {make.__name__: make for make in (hat_rack, flour_sack, flour_sack_pile, dart_board, dart, score_board, plan_board)}}
