"""Zindanın demiri: parmaklıklı duvarların ızgarası ile taş çerçevesi, zindan kapısı ve kilidi.

Duvarın kendisi ve çarpışması KayKit'ten gelir, kara demirleri çıkarılıp bunlar takılır (`glb_tools.dress`). Demir ±0,09 m'den
dışarı çıkmaz: dibine sokulan cücenin gözü içine girmesin.
"""
from math import cos, pi, sin, tau

import windows
from clockworks import circle, plate
from doorcases import Open, dome, flat, lid
from gilding import HALF, Piece, Vector, finish, orb, placed, ring, turned, wire
from joinery import round_rect
from railings import medal, tone
from room_doors import both, line, moved

DARK = "kk_stone_dark"
FACE = -0.236              # m, taş çerçevenin arkası: duvarın düz yüzünün hemen içi


class Work:
    """Demirci tezgâhı: her parça iki yüzden de aynı görünür."""

    def __init__(self, p):
        self.p = p

    def add(self, shape, *how, twin=True, **more):
        first = len(self.p.faces)
        self.p.add(both(shape) if twin else shape, *how, **more)
        if isinstance(shape, Open):
            self.p.sided |= set(range(first, len(self.p.faces)))

    def iron(self, shape, lift=0.0, **more):
        """İnce demirin her köşesi kenardır, kendi hâline bırakılırsa gümüş gibi parlar: tonu kısılır."""
        self.add(shape, "iron", "gilt", tones=tone(0.06 + lift, 0.46), **more)

    def rod(self, x, rows, sides=4, lift=0.0):
        """Dik demir: (yükseklik, yarım en[, dönüş]) sıraları."""
        k = 1 / cos(pi / sides)
        verts = [Vector((x + cos(a) * h * k, sin(a) * h * k, z)) for z, h, *spin in rows for a in (tau * (i + 0.5) / sides + sum(spin) for i in range(sides))]
        n = len(rows)
        faces = [[sides * r + i, sides * r + (i + 1) % sides, sides * r + sides + (i + 1) % sides, sides * r + sides + i] for r in range(n - 1) for i in range(sides)]
        self.iron((verts, faces + [list(range(sides))[::-1], list(range(sides * n - sides, sides * n))]), lift, twin=False)

    def bar(self, x, low, high, half, twists=(), knuckles=()):
        """Parmaklık: `twists` aralıklarında burgulu, `knuckles` yüksekliklerinde boğumludur."""
        rows = [(low, half)]
        for a, b in twists:
            rows += [(a + (b - a) * i / 12, half, 1.5 * pi * i / 12) for i in range(13)]
        self.rod(x, rows + [(high, half)], lift=0.02)
        for z in knuckles:
            self.rod(x, [(z - 0.046, half), (z - 0.032, half + 0.020), (z - 0.010, half + 0.029), (z + 0.010, half + 0.029), (z + 0.032, half + 0.020), (z + 0.046, half)], 8, 0.05)

    def strap(self, x0, x1, z, tall=0.090, half=0.022):
        self.iron(medal([(x0, z - tall / 2), (x1, z - tall / 2), (x1, z + tall / 2), (x0, z + tall / 2)], half, 0.007), 0.04, twin=False)

    def rosette(self, x, z, r=0.078, out=0.056):
        """Çubukla kuşağın kesiştiği yerde baklava pul ve perçin."""
        self.iron(lid([(x, z - r), (x + r, z), (x, z + r), (x - r, z)], out, 0.014, 0.020), 0.06)
        self.iron(placed(dome(circle(0.026, 6), 0.008, 0.014, loops=(1.0, 0.62)), (x, -out, z)), 0.24)

    def shoe(self, x, z, way, half):
        """Çubuğun taşa girdiği yerdeki yuva."""
        self.rod(x, sorted([(z, half + 0.036), (z + way * 0.040, half + 0.036), (z + way * 0.074, half + 0.010)]), 4, -0.08)


# --- Parmaklıklı duvar ---

def _stone(p, outline, deep, way, light):
    middle = tuple(sum(q[k] for q in outline) / len(outline) for k in (0, 1))
    p.add(placed(plate(outline, deep, 0.020, (0, FACE, 0), centre=middle), (0, 0, 0), (0, 0, way)), DARK, tones=lambda v, t, w: 0.10 + 0.66 * t + light)


def _frame(p, way):
    """Açıklığın çevresindeki kesme taşlar: eşik, bir uzun bir kısa yanlar, yatık kemer."""
    gap = 0.006
    for k in range(4):
        a, b = -1.90 + 0.95 * k, -0.95 + 0.95 * k
        _stone(p, [(a + gap, 0.540), (b - gap, 0.540), (b - gap, 0.655), (a + gap, 0.655)], (0.130, 0.118, 0.126, 0.114)[k], way, (0.06, -0.02, 0.03, 0.08)[k])
    step = (3.006 - 0.664) / 6
    for side in (1, -1):
        for k in range(6):
            low, far = 0.664 + step * k, 1.672 + (0.236 if k % 2 == 0 else 0.150)
            outline = [(1.672, low), (far, low), (far, low + step - 2 * gap), (1.672, low + step - 2 * gap)]
            _stone(p, [(side * x, z) for x, z in outline][::side], 0.094 if k % 2 else 0.082, way, (0.04, -0.05, 0.02, 0.07, -0.02, 0.05)[k])
    for k in range(7):
        a, b = (-1.66 + 3.32 * i / 7 for i in (k, k + 1))
        lean = 1.115
        if k == 3:
            _stone(p, [(a, 2.962), (b, 2.962), (b * 1.34, 3.190), (a * 1.34, 3.190)], 0.136, way, 0.12)
        else:
            a, b = (a * 1.34 / lean if k == 4 else a), (b * 1.34 / lean if k == 2 else b)
            _stone(p, [(a + gap, 3.018), (b - gap, 3.018), (b * lean - gap, 3.186), (a * lean + gap, 3.186)], 0.100 if k % 2 else 0.088, way, (0.03, -0.04, 0.06, 0, 0.0, 0.05, -0.03)[k])


STRAPS = (1.120, 1.850, 2.580)


def wall_gated():
    p = Piece("wall_gated", smooth=34)
    for way in (0.0, pi):
        _frame(p, way)
    w = Work(p)
    for z in STRAPS:
        w.strap(-1.640, 1.640, z, 0.096, 0.022)
    for k, x in enumerate((-1.25, -0.75, -0.25, 0.25, 0.75, 1.25)):
        gaps = list(zip(STRAPS, STRAPS[1:]))
        w.bar(x, 0.740, 2.960, 0.040, [(a + 0.150, b - 0.150) for a, b in gaps] if k % 2 else (), () if k % 2 else [(a + b) / 2 for a, b in gaps])
        w.shoe(x, 0.752, 1, 0.040)
        w.shoe(x, 2.944, -1, 0.040)
        for z in STRAPS:
            w.rosette(x, z)
    return finish([p], reach=0.24)


def wall_archedwindow_gated():
    """Kemerli pencerenin taş çerçevesi windows.py'dendir, demiri buradan."""
    p, = windows.arched("wall_archedwindow_gated")
    grille = Piece("grille", smooth=34)
    w = Work(grille)
    for z, half in ((1.500, 1.02), (2.050, 1.00)):
        w.strap(-half, half, z, 0.088, 0.020)
    for k, (x, top) in enumerate(((-0.66, 2.60), (-0.22, 2.76), (0.22, 2.76), (0.66, 2.60))):
        twisted = k in (1, 2)
        w.bar(x, 1.020, top, 0.036, [(1.620, 1.930)] if twisted else (), () if twisted else [1.775])
        w.shoe(x, 1.045, 1, 0.036)
        for z in (1.500, 2.050):
            w.rosette(x, z, 0.070, 0.050)
    finish([grille], reach=0.24)
    return [p.take(grille)]


# --- Zindan kapısı ---

WIDE = 0.683               # m, kanadın yarı eni; oyunda 0,70'e çekilir
LOCK = (0.500, 1.270)
RAILS = (0.085, 1.270, 2.975)


def _spear(x0, x1, z, half):
    """Menteşeden uzanan, ucu mızrak gibi biten sac."""
    return [(x0, z - half), (x1 - 0.150, z - half * 0.62), (x1 - 0.120, z - half * 1.25), (x1, z), (x1 - 0.120, z + half * 1.25), (x1 - 0.150, z + half * 0.62), (x0, z + half)]


def _face(w):
    """Kilidin yüzü; ağzı anahtar deliğidir. Nöbetçi odasına somurtur, tutsağa göz kırpıp dil çıkarır."""
    x, z = LOCK
    w.iron(medal(moved(round_rect(0.290, 0.350, 0.080, 3), x, z), 0.058, 0.010), 0.02, twin=False)
    w.add(medal(moved(round_rect(0.244, 0.304, 0.066, 3), x, z), 0.070, 0.010), "gold_dark", "gilt", lift=-0.06, twin=False)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        w.iron(placed(dome(circle(0.013, 6), 0.004, 0.008, loops=(1.0, 0.6)), (x + sx * 0.092, -0.070, z + sz * 0.122)), 0.16)
    hole = circle(0.026, 10, (x, z - 0.040))
    slot = [(x - 0.011, z - 0.052), (x + 0.011, z - 0.052), (x + 0.021, z - 0.106), (x - 0.021, z - 0.106)]
    w.add(flat([hole, slot], 0.0712), "black", "matte", tones=tone(0.16, 0.0))
    black = ("black", "glaze")

    def eye(put, side, look):
        put(orb((0.034, 0.016, 0.040), (x + side * 0.046, -0.071, z + 0.052), 10, 5), "white", "glaze", tones=tone(0.34, 0.44))
        put(placed(dome(circle(0.0150, 8), 0.003, 0.004, loops=(1.0, 0.6)), (x + side * 0.046 + look[0], -0.085, z + 0.052 + look[1])), *black, tones=tone(0.10, 0.30))

    front = lambda shape, *how, **more: w.add(shape, *how, twin=False, **more)
    back = lambda shape, *how, **more: w.add(Open(_turned_back(shape)) if isinstance(shape, Open) else _turned_back(shape), *how, twin=False, **more)
    for side in (1, -1):
        eye(front, side, (-side * 0.008, -0.012))
        front(lid(line((x + side * 0.014, z + 0.082), (x + side * 0.088, z + 0.112), 0.026, 0.018), 0.096, 0.006, 0.060), *black, tones=tone(0.20, 0.40))
        front(wire([(x + side * 0.006, -0.082, z - 0.006), (x + side * 0.044, -0.088, z - 0.012), (x + side * 0.082, -0.082, z + 0.010)], [0.013, 0.012, 0.004], 6, 3), *black, tones=tone(0.20, 0.40))
    eye(back, 1, (-0.006, 0.006))
    back(wire([(x - 0.078, -0.072, z + 0.046), (x - 0.046, -0.078, z + 0.066), (x - 0.014, -0.072, z + 0.046)], [0.005, 0.008, 0.005], 5, 3), *black, tones=tone(0.16, 0.30))
    back(lid(line((x + 0.014, z + 0.104), (x + 0.082, z + 0.116), 0.018, 0.014), 0.096, 0.005, 0.060), *black, tones=tone(0.20, 0.40))
    back(lid(line((x - 0.016, z + 0.092), (x - 0.086, z + 0.080), 0.018, 0.014), 0.088, 0.005, 0.060), *black, tones=tone(0.20, 0.40))
    tongue = [(-0.024, -0.046), (0.024, -0.046), (0.030, -0.100), (0.020, -0.132), (0.0, -0.142), (-0.020, -0.132), (-0.030, -0.100)]
    lean = [(x + a * 0.96 - (b + 0.046) * 0.20, z + b) for a, b in tongue]
    back(dome(lean, 0.076, 0.012, (x + 0.010, z - 0.096), (1.0, 0.72)), "pink", "glaze", tones=tone(0.16, 0.34))
    back(lid(line((x + 0.002, z - 0.058), (x + 0.012, z - 0.108), 0.006, 0.004), 0.0905, 0.002, 0.070), "red_dark", "glaze", tones=tone(0.36, 0.10))


def _turned_back(shape):
    """Önü -Y'ye bakan şeklin arka yüzdeki aynası."""
    verts, faces = shape[0], shape[1]
    out = ([Vector((v[0], -v[1], v[2])) for v in verts], [list(f)[::-1] for f in faces])
    return out if len(shape) < 3 else (*out, [Vector((n[0], -n[1], n[2])) for n in shape[2]])


def _leaf():
    p = Piece("cell_door", (-WIDE, 0, 0), smooth=34)
    w = Work(p)
    for z in RAILS:
        w.strap(-WIDE + 0.006, WIDE - 0.006, z, 0.090, 0.026)
    for side in (1, -1):
        x = side * (WIDE - 0.045)
        w.iron(medal([(x - 0.045, 0.040), (x + 0.045, 0.040), (x + 0.045, 3.020), (x - 0.045, 3.020)], 0.034, 0.009), 0.05, twin=False)
    for k, x in enumerate((-0.440, -0.220, 0.0, 0.220, 0.440)):
        twisted = k % 2 == 1
        w.bar(x, 0.060, 3.000, 0.027, [(0.400, 0.950), (1.700, 2.550)] if twisted else (), () if twisted else (0.675, 2.125))
        for z in RAILS:
            if (x, z) != (0.440, RAILS[1]):
                w.rosette(x, z, 0.060, 0.044)
    for z in (0.460, 2.560):
        w.iron(lid(_spear(0.005 - WIDE, 0.300, z, 0.040), 0.050, 0.008, 0.020), 0.10)
        for x in (-0.600, -0.440, -0.220, 0.0):
            w.iron(placed(dome(circle(0.017, 6), 0.004, 0.011, loops=(1.0, 0.6)), (x, -0.050, z)), 0.26)
        w.iron(turned([(0, -0.085), (0.030, -0.070), (0.030, 0.070), (0, 0.085)], 8, (-WIDE + 0.031, -0.034, z)), 0.16)
    _face(w)
    x, z = LOCK
    w.iron(ring(0.066, 0.011, (x, -0.060, z - 0.245), 14, (HALF, 0, 0), 5), 0.10)
    w.iron(lid(moved([(-0.030, -0.030), (0.030, -0.030), (0.030, 0.040), (-0.030, 0.040)], x, z - 0.205), 0.046, 0.008, 0.020), 0.10)
    return p


def _thief(w, x, z, r):
    """Kapının üstündeki emaye levha: parmaklık arkasında bereli, maskeli hırsız."""
    w.add(medal(circle(r, 20, (x, z)), 0.030, 0.010), "gold_dark", "gilt", lift=-0.10, twin=False)
    w.add(medal(circle(r * 0.86, 20, (x, z)), 0.036, 0.006), "red_dark", "matte", tones=tone(0.40, 0.10), twin=False)
    k = r / 0.30
    at = lambda a, b: (x + a * k, z + b * k)
    face = [at(cos(a) * 0.135, sin(a) * 0.150 - 0.045) for a in (tau * i / 14 for i in range(14))]
    w.add(placed(lid(face, 0.042, 0.008, 0.030)), "skin", "matte", tones=tone(0.34, 0.22))
    cap = [at(-0.150, 0.030), at(0.150, 0.030)] + [at(cos(a) * 0.142, 0.050 + sin(a) * 0.130) for a in (pi * i / 8 for i in range(9))]
    w.add(placed(lid(cap, 0.050, 0.008, 0.030)), "blue_dark", "matte", tones=tone(0.40, 0.14))
    w.add(placed(lid([at(-0.158, 0.014), at(0.158, 0.014), at(0.158, 0.058), at(-0.158, 0.058)], 0.056, 0.006, 0.030)), "blue", "matte", tones=tone(0.44, 0.14))
    mask = [at(-0.136, -0.010), at(-0.120, -0.074), at(-0.050, -0.086), at(0.0, -0.062), at(0.050, -0.086), at(0.120, -0.074), at(0.136, -0.010)]
    w.add(placed(lid(mask, 0.048, 0.004, 0.040)), "black", "matte", tones=tone(0.30, 0.10))
    for side in (1, -1):
        w.add(flat([[at(side * 0.060 + cos(a) * 0.030, -0.043 + sin(a) * 0.022) for a in (tau * i / 8 for i in range(8))]], 0.0486), "white", "glaze", tones=tone(0.72, 0.0))
        w.add(flat([[at(side * 0.060 + 0.010 + cos(a) * 0.012, -0.046 + sin(a) * 0.014) for a in (tau * i / 6 for i in range(6))]], 0.0492), "black", "glaze", tones=tone(0.16, 0.0))
    w.add(flat([line(at(-0.040, -0.142), at(0.040, -0.130), 0.012 * k)], 0.0426), "black", "matte", tones=tone(0.20, 0.0))
    for a in (-0.150, 0.0, 0.150):
        high = (0.255 ** 2 - a * a) ** 0.5
        w.add(lid([at(a - 0.014, -high), at(a + 0.014, -high), at(a + 0.014, high), at(a - 0.014, high)], 0.068, 0.006, 0.040), "iron", "gilt", lift=0.10)


def _wheel(w, x, z, r, turn=0.0):
    """Üst kuşağın halkası: içinde çapraz iki çubuk ve baklava pul."""
    w.iron(ring(r, 0.021, (x, 0, z), 20, (HALF, 0, 0), 6), 0.08, twin=False)
    for a in (turn + pi / 4, turn - pi / 4):
        c, s = cos(a) * r, sin(a) * r
        w.iron(medal(line((x - c, z - s), (x + c, z + s), 0.030), 0.012, 0.005), 0.02, twin=False)
    w.rosette(x, z, 0.066, 0.040)


def _cup(w, x, z):
    """Tutsağın teneke bardağı; kuşaktaki çengele kulpundan asılı durur."""
    y = 0.088
    w.add(wire([(x, 0.020, z + 0.040), (x, 0.050, z + 0.050), (x, 0.072, z + 0.020), (x, 0.062, z - 0.022), (x, 0.046, z - 0.018)], 0.0065, 5, 3), "iron", "gilt", tones=tone(0.16, 0.46), twin=False)
    tip = (x + 0.006, y - 0.004, z - 0.098)
    w.add(turned([(0, -0.052), (0.040, -0.052), (0.044, -0.046), (0.046, 0.046), (0.050, 0.052), (0.046, 0.054), (0.041, 0.046), (0.038, -0.040), (0, -0.040)], 12, tip, (0.0, 0.10, 0.0)), "steel", "gilt", tones=tone(0.02, 0.46), twin=False)
    w.add(wire([(x - 0.002, y - 0.006, z - 0.050), (x - 0.003, y - 0.024, z - 0.022), (x - 0.001, y - 0.032, z - 0.020), (x, y - 0.046, z - 0.060), (x + 0.004, y - 0.046, z - 0.118)], 0.0075, 5, 3), "steel", "gilt", tones=tone(0.0, 0.46), twin=False)


def dungeon_cell_door():
    """KayKit'in 4 m'lik duvar aralığına uyar. Kapı boşluğu 1,40 x 3,05 m."""
    p = Piece("dungeon_cell_door", smooth=34)
    w = Work(p)
    top, mid, head, low = 3.925, 1.500, 3.110, 0.075
    for s in (1, -1):
        x = s * 0.760
        # Direk: tabanlı, iki boğumlu; kapıya bakan yüzü düz kalır.
        w.iron(medal([(x - 0.055, 0.0), (x + 0.055, 0.0), (x + 0.055, 3.985), (x - 0.055, 3.985)], 0.055, 0.010), 0.03, twin=False)
        for z, tall in ((0.092, 0.180), (mid, 0.130), (head, 0.150), (top, 0.110)):
            a, b = sorted((s * 0.706, s * 0.838))
            w.iron(medal([(a, z - tall / 2), (b, z - tall / 2), (b, z + tall / 2), (a, z + tall / 2)], 0.074, 0.012), 0.08, twin=False)
            w.iron(placed(dome(circle(0.024, 6), 0.006, 0.014, loops=(1.0, 0.62)), (s * 0.772, -0.074, z)), 0.26)
        for z in (low, mid, head, top):
            a, b = sorted((s * 0.820, s * 1.995))
            w.strap(a, b, z)
        for k in range(6):
            x = s * (0.935 + 0.198 * k)
            twisted = k % 2 == 1
            w.bar(x, 0.040, head + 0.010, 0.027, [(0.420, 1.160), (1.840, 2.760)] if twisted else (), () if twisted else (0.790, 2.300))
            w.rosette(x, mid, 0.060, 0.044)
            if twisted:
                w.rosette(x, low, 0.050, 0.040)
                w.rosette(x, head, 0.060, 0.044)
        for k in range(2):
            x = s * (1.120 + 0.580 * k)
            _wheel(w, x, (head + top) / 2, 0.285)
            for z0, z1 in ((head + 0.030, (head + top) / 2 - 0.275), ((head + top) / 2 + 0.275, top - 0.030)):
                w.rod(x, [(z0, 0.020), (z1, 0.020)], lift=0.02)
    w.strap(-0.720, 0.720, head, 0.120, 0.030)
    w.strap(-0.720, 0.720, top)
    z = (head + top) / 2 + 0.010
    for x in (-0.240, 0.240):
        w.rod(x, [(head + 0.040, 0.020), (top - 0.030, 0.020)], lift=0.02)
    _thief(w, 0.0, z, 0.300)
    for s in (1, -1):
        for way in (1, -1):     # levhanın iki yanında birer çift kıvrım
            hub = (s * 0.520, 0.0, z + way * 0.165)
            path = [Vector((hub[0] - s * cos(a) * r, 0.0, hub[2] + way * sin(a) * r)) for a, r in ((2.6 * pi * t - 0.5 * pi, 0.130 - 0.095 * t) for t in (i / 12 for i in range(13)))]
            w.iron(wire([Vector((s * 0.420, 0, z))] * 0 + path, [0.019, 0.017, 0.013, 0.018], 6, 2), 0.08, twin=False)
    _cup(w, -1.430, mid - 0.030)
    door = _leaf()
    finish([p], reach=0.24)
    finish([door], reach=0.24)
    return [p, door]


# KayKit duvarı -> çerçevenin altında kalan kabartma taşların kutuları (windows.CLEAR gibi)
BARRED = {"wall_gated": [(0.0, 2.0, 0.27, 3.10)], "wall_archedwindow_gated": windows.CLEAR["arched"]}
CATALOG = {"structure": {"wall_gated": wall_gated, "wall_archedwindow_gated": wall_archedwindow_gated, "dungeon_cell_door": dungeon_cell_door}}
