"""Hırsızların üssü: durakların mobilyası ve üstlerine konanlar (docs/us.md).

Üstüne bir şey konan yerler boş düğümdür: slot("slot_1", ...). Adları ve ölçüleri README.md içindedir.
"""
from math import cos, hypot, pi, sin

from castle_kit import HALF, disc
from mirrors import inset, pane, swept
from gilding import Fitted, fitted
from shapes import Part, Vector, ball, box, cylinder, lathe, loft, moved, ring, slab, tube

# slab() bununla yere yatar: çizimin yatayı X, dikeyi masanın önü olur
FLAT = (HALF, 0, 0)


def slot(name, at, turn=0.0):
    """Üstüne bir şey konan yer."""
    return Part(name, at, turn=turn)


def planks(p, count, size, at, axis=0, colors=("wood", "wood_light"), gap=0.006, bevel=0.008):
    """size boyutundaki levhayı axis yönünde yan yana count tahtaya böler."""
    step = size[axis] / count
    for i in range(count):
        board, spot = list(size), list(at)
        board[axis] = step - gap
        spot[axis] += (i - (count - 1) / 2) * step
        p.add(box(board, spot, bevel), colors[i % len(colors)])


def mask(p, at, size, thick=0.012, color="black", eyes="white", rot=(0, 0, 0)):
    """Çetenin amblemi: yüzü -Y'ye bakan soyguncu maskesi. size: eni; at: arka yüzün ortası."""
    w = size / 2
    half = [(0.0, 0.17), (0.30, 0.30), (0.72, 0.34), (1.0, 0.20), (0.94, -0.10), (0.66, -0.34), (0.34, -0.32), (0.0, -0.12)]
    outline = [(x * w, z * w) for x, z in half] + [(-x * w, z * w) for x, z in half[-2:0:-1]]
    turn = lambda shape: moved(shape, at, rot)
    p.add(turn(slab(outline, thick, (0, -thick / 2, 0))), color, flat=True)
    for s in (1, -1):
        eye = [(s * (0.45 + cos(a) * 0.23 + sin(a) * 0.05) * w, (0.02 + sin(a) * 0.13) * w) for a in (2 * pi * k / 8 for k in range(8))]
        p.add(turn(slab(eye, thick, (0, -thick, 0))), eyes, flat=True)
        p.add(turn(slab([(s * 0.40 * w + x * w, 0.02 * w + z * w) for x, z in ((-0.06, 0), (0, 0.10), (0.06, 0), (0, -0.10))], thick, (0, -thick * 1.4, 0))),
              color, flat=True)


def ribbon(points, width, thick, closed=False):
    """XZ düzlemindeki yolu izleyen yassı şerit; ön yüzü -Y'ye bakar."""
    pts, n = [Vector((x, 0, z)) for x, z in points], len(points)
    rings = []
    for i, here in enumerate(pts):
        before = pts[(i - 1) % n] if closed or i else None
        after = pts[(i + 1) % n] if closed or i < n - 1 else None
        ways = [(b - a).normalized() for a, b in ((before, here), (here, after)) if a is not None and b is not None]
        way = sum(ways, Vector()).normalized()
        side = Vector((-way.z, 0, way.x)) * (width / 2) / max(way.dot(ways[0]), 0.6)
        deep = Vector((0, thick / 2, 0))
        rings.append([here - side - deep, here + side - deep, here + side + deep, here - side + deep])
    if not closed:
        return loft(rings)
    verts, faces = [v for one in rings for v in one], []
    for i in range(n):
        a, b = 4 * i, 4 * ((i + 1) % n)
        faces += [[a + k, b + k, b + (k + 1) % 4, a + (k + 1) % 4] for k in range(4)]
    return verts, faces


def smooth_path(points, steps=10):
    """Noktaların hepsinden geçen yumuşak eğri (Catmull-Rom)."""
    out = []
    for i in range(len(points) - 1):
        ends = [points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]]
        for k in range(steps):
            t = k / steps
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(*ends)))
    return out + [points[-1]]


# --- Harita masası ---

# On şatonun yeri, 1. şatodan 10. şatoya: (x, öne doğru). Aralar en az 0,50 m; maketin tabanı 0,30 m
ROAD = [(-1.02, 0.36), (-0.52, 0.28), (-0.02, 0.38), (0.48, 0.28), (0.98, 0.36),
        (1.03, -0.16), (0.56, -0.34), (0.06, -0.20), (-0.46, -0.34), (-1.00, -0.22)]
GROUND = ("green", "yellow", "stone", "purple", "red_dark", "blue", "white", "pink", "teal", "orange_dark")
TABLE = 0.80  # parşömenin üst yüzü


def _blob(at, radius, seed, sides=20):
    """Elle boyanmış gibi duran yuvarlak leke."""
    out = []
    for k in range(sides):
        a = 2 * pi * k / sides
        r = radius * (1 + 0.05 * sin(2 * a + 1.3 * seed) + 0.045 * sin(3 * a + 2.1 * seed))
        out.append((at[0] + cos(a) * r, at[1] + sin(a) * r))
    return out


def _paper(p, outline, layer, color):
    """Parşömenin üstüne çizilmiş yassı şekil; her kat bir öncekinden 3 mm yukarıdadır."""
    p.add(slab(outline, 0.006 * layer, (0, 0, TABLE), FLAT), color, flat=True)


def _turned_leg(p, x, y, top):
    p.add(lathe([(0.055, 0), (0.075, 0.02), (0.075, 0.06), (0.045, 0.10), (0.07, 0.20), (0.075, 0.30), (0.05, 0.42), (0.075, 0.46), (0.075, 0.50)],
                10, (x, y, 0)), "wood_dark", shade=(-0.3, 0.8))
    p.add(box((0.14, 0.14, top - 0.50), (x, y, (top + 0.50) / 2), 0.012), "wood_dark", shade=(-0.3, 0.8))


def map_table():
    """On şatonun maketi slot_1..10'da durur; parşömendeki yol 1'den 10'a gider."""
    p = Fitted("map_table")
    planks(p, 4, (2.44, 1.30, 0.06), (0, 0, TABLE - 0.035), 1)
    p.add(box((2.40, 1.20, 0.03), (0, 0, TABLE - 0.075), 0.005), "wood_dark")
    for s in (1, -1):
        p.add(box((0.08, 1.30, 0.075), (s * 1.26, 0, TABLE - 0.0405), 0.012), "wood_dark")
        p.add(box((2.24, 0.05, 0.13), (0, s * 0.53, TABLE - 0.155), 0.008), "wood")
        p.add(box((0.05, 0.96, 0.13), (s * 1.12, 0, TABLE - 0.155), 0.008), "wood")
        p.add(box((0.07, 0.96, 0.06), (s * 1.09, 0, 0.13), 0.01), "wood")
        for t in (1, -1):
            _turned_leg(p, s * 1.09, t * 0.50, TABLE - 0.09)
            p.add(box((0.13, 0.13, 0.082), (s * 1.243, t * 0.593, TABLE - 0.0425), 0.012), "gold_dark", "metal")
    for i in range(3):  # harita çekmeceleri
        x = (i - 1) * 0.68
        p.add(box((0.62, 0.02, 0.09), (x, -0.560, TABLE - 0.155), 0.006), "wood_light")
        for s in (1, -1):
            p.add(ball(0.016, (x + s * 0.16, -0.578, TABLE - 0.155), 8, 5), "gold", "metal")
    planks(p, 3, (2.12, 0.84, 0.03), (0, 0, 0.175), 1, ("wood_light", "wood"))
    # Alt raf: kasada rulo haritalar, yanında kitaplar ve ip
    for s in (1, -1):
        p.add(box((0.46, 0.025, 0.22), (-0.62, s * 0.16, 0.30), 0.005), "wood_dark")
        p.add(box((0.025, 0.30, 0.22), (-0.62 + s * 0.218, 0, 0.30), 0.005), "wood")
    for k, (x, y, lean, c) in enumerate(((-0.76, -0.06, -0.25, "cream"), (-0.68, 0.06, 0.10, "white"), (-0.60, -0.05, 0.32, "cream"), (-0.52, 0.05, 0.05, "blue"), (-0.47, -0.06, 0.40, "cream"))):
        p.add(cylinder(0.032, 0.34, (x, y, 0.20), 8, (0.12 * (-1) ** k, lean, 0)), c)
        p.add(cylinder(0.036, 0.022, (x + sin(lean) * 0.22, y - sin(0.12 * (-1) ** k) * 0.22, 0.20 + 0.215), 8, (0.12 * (-1) ** k, lean, 0)), "red")
    for i, (w, d, c, a) in enumerate(((0.34, 0.24, "blue_dark", 0.0), (0.31, 0.22, "red_dark", 0.12), (0.27, 0.20, "green_dark", -0.10))):
        p.add(box((w, d, 0.05), (0.30, 0.02, 0.216 + 0.052 * i), 0.008, (0, 0, a)), c)
        p.add(box((w - 0.02, d, 0.034), (0.305, 0.008, 0.216 + 0.052 * i), 0.0, (0, 0, a)), "cream")
    for i in range(3):
        p.add(ring(0.115 - 0.004 * i, 0.021, (0.74, 0, 0.212 + 0.036 * i), 14, tube_sides=6), ("leather", "wood_light")[i % 2])
    # Parşömen: kenarı tırtıklı, iki ucu rulo
    edge = []
    for (x0, y0), (x1, y1), n in (((-1.19, 0.56), (1.19, 0.56), 16), ((1.19, 0.56), (1.19, -0.56), 6), ((1.19, -0.56), (-1.19, -0.56), 16), ((-1.19, -0.56), (-1.19, 0.56), 6)):
        for k in range(n):
            t, bite = k / n, 0.018 * (0.5 + 0.5 * sin(5.1 * len(edge) + 0.7)) if k else 0.03
            out = Vector((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
            edge.append(tuple(out - Vector((_inward(out.x, 1.18), _inward(out.y, 0.55))) * bite))
    p.add(slab(edge, 0.006, (0, 0, TABLE - 0.003), FLAT), "cream", flat=True)
    for s in (1, -1):
        p.add(cylinder(0.017, 1.10, (s * 1.195, -0.55, TABLE + 0.012), 8, (-HALF, 0, 0)), "wood_light")
        for t in (1, -1):
            p.add(ball(0.024, (s * 1.195, t * 0.565, TABLE + 0.017), 8, 5), "gold", "metal")
    parts = [p]
    for i, (x, y) in enumerate(ROAD):
        _paper(p, _blob((x, y), 0.200, i), 1, "leather")
        _paper(p, _blob((x, y), 0.190, i), 2, GROUND[i])
        parts.append(slot(f"slot_{i + 1}", (x, -y, TABLE + 0.006)))
    walked, last = 0.0, ROAD[0]
    for here in smooth_path(ROAD, 24)[1:]:  # maketlerin arasında kırmızı kesik çizgi
        walked += hypot(here[0] - last[0], here[1] - last[1])
        if walked > 0.07 and min(hypot(here[0] - x, here[1] - y) for x, y in ROAD) > 0.165:
            way = Vector((here[0] - last[0], here[1] - last[1])).normalized()
            side = Vector((-way.y, way.x)) * 0.008
            mid, half = Vector(here), way * 0.022
            _paper(p, [tuple(mid - half - side), tuple(mid + half - side), tuple(mid + half + side), tuple(mid - half + side)], 3, "red")
            walked = 0.0
        last = here
    _compass(p, (-0.25, -0.01))
    for x, y, r in ((-0.80, 0.09, 0.040), (-0.735, 0.055, 0.048), (-0.79, 0.015, 0.036)):  # koru
        _paper(p, [(x - r, y), (x + r, y), (x, y - 2.1 * r)], 1, "green_dark")
        _paper(p, [(x - 0.007, y), (x + 0.007, y), (x + 0.007, y + 0.016), (x - 0.007, y + 0.016)], 1, "wood_dark")
    for x, y, r in ((0.21, 0.075, 0.055), (0.29, 0.06, 0.070), (0.36, 0.08, 0.045)):  # dağlar
        _paper(p, [(x - r, y), (x + r, y), (x, y - 1.5 * r)], 1, "stone")
        _paper(p, [(x - 0.29 * r, y - r), (x - 0.08 * r, y - 0.85 * r), (x + 0.12 * r, y - 1.02 * r), (x + 0.29 * r, y - r), (x, y - 1.43 * r)], 2, "white")
    for i in range(3):  # deniz ve yelkenli
        wave = [(0.70 + 0.018 * k + 0.02 * (i % 2), 0.02 + 0.032 * i + 0.007 * sin(k * 1.6)) for k in range(9)]
        _paper(p, wave + [(x, y + 0.008) for x, y in wave[::-1]], 1, "blue")
    _paper(p, [(0.745, 0.0), (0.825, 0.0), (0.81, 0.018), (0.76, 0.018)], 2, "wood_dark")
    _paper(p, [(0.783, -0.006), (0.783, -0.075), (0.825, -0.012)], 2, "red")
    return parts


def _inward(value, limit):
    """Kenara değen eksende içeri doğru birim yön."""
    return 0.0 if abs(value) < limit else 1.0 if value > 0 else -1.0


def _compass(p, at, size=0.105):
    """Haritanın rüzgâr gülü."""
    x, y = at
    for r, layer, color in ((0.80, 1, "wood_light"), (0.68, 2, "cream")):
        _paper(p, [(x + cos(2 * pi * k / 20) * size * r, y + sin(2 * pi * k / 20) * size * r) for k in range(20)], layer, color)
    for k in range(4):
        a = HALF * k
        tip, left, right = [(x + sin(a + t) * r, y - cos(a + t) * r) for t, r in ((0, size * 1.15), (-pi / 4, size * 0.28), (pi / 4, size * 0.28))]
        _paper(p, [at, left, tip], 3, "red" if k == 0 else "charcoal")
        _paper(p, [at, tip, right], 3, "red_dark" if k == 0 else "stone")


def map_flag():
    """Seçili şatonun yanına konan flama: çetenin maskesi."""
    p = Fitted("map_flag")
    p.add(cylinder(0.032, 0.010, (0, 0, 0), 14, bevel=0.003), "gold_dark", "metal")
    p.add(lathe([(0.020, 0.010), (0.010, 0.022), (0.006, 0.028)], 10), "gold", "metal")
    p.add(cylinder(0.0045, 0.215, (0, 0, 0.022), 7), "wood_light")
    p.add(ball(0.010, (0, 0, 0.240), 8, 5), "gold", "metal")
    # Dalgalanan flama: dikey kesitler uca doğru alçalır, maskenin durduğu yer düzdür
    cloth = []
    for k in range(9):
        t = k / 8
        x, y, high = 0.004 + 0.162 * t, 0.045 * max(0.0, t - 0.5) * sin(8 * (t - 0.5)), 0.052 * (1 - t) ** 0.75 + 0.001
        cloth.append([Vector((x, y - 0.0025, 0.182 - high)), Vector((x, y + 0.0025, 0.182 - high)), Vector((x, y + 0.0025, 0.182 + high)), Vector((x, y - 0.0025, 0.182 + high))])
    p.add(loft(cloth), "red", shade=(0.08, 0.26))
    for turn in (0.0, pi):
        mask(p, (0.047, 0.0, 0.182), 0.072, 0.005, rot=(0, 0, turn))
    return [p]


# --- Atölye tezgâhı ---

BENCH = 0.86


def workbench():
    """Dört geliştirmenin durduğu tezgâh; arkasında takım panosu, solunda mengene."""
    p = Fitted("workbench")
    planks(p, 4, (2.16, 0.655, 0.07), (0, -0.0275, BENCH - 0.041), 1, ("wood_light", "wood"))
    p.add(box((2.20, 0.05, 0.11), (0, -0.375, BENCH - 0.062), 0.010), "wood")
    for s in (1, -1):
        p.add(box((0.10, 0.10, BENCH - 0.08), (s * 1.0, -0.29, (BENCH - 0.08) / 2), 0.012), "wood_dark", shade=(-0.2, 1.2))
        p.add(box((0.09, 0.09, 1.95), (s * 1.045, 0.345, 0.975), 0.012), "wood_dark", shade=(-0.2, 2.4))
        p.add(box((0.06, 0.58, 0.09), (s * 1.0, 0.03, 0.17), 0.010), "wood")
    planks(p, 3, (1.94, 0.60, 0.03), (0, 0.02, 0.23), 1, ("wood", "wood_light"))
    p.add(box((2.08, 0.05, 0.10), (0, 0.34, BENCH - 0.13), 0.008), "wood")
    # Çekmeceler
    p.add(box((0.56, 0.60, 0.50), (0.64, 0.0, 0.505), 0.010), "wood")
    for i in range(3):
        z = 0.345 + 0.158 * i
        p.add(box((0.50, 0.02, 0.135), (0.64, -0.307, z), 0.006), "wood_light")
        p.add(tube([(0.56, -0.317, z), (0.56, -0.345, z), (0.72, -0.345, z), (0.72, -0.317, z)], 0.008, 6), "iron", "metal")
    # Alt raf: takım çantası, boya kutuları, tahta artıkları
    p.add(box((0.42, 0.22, 0.17), (-0.66, -0.08, 0.333), 0.012), "red")
    p.add(box((0.43, 0.23, 0.05), (-0.66, -0.08, 0.440), 0.012), "red_dark")
    p.add(tube([(-0.78, -0.08, 0.46), (-0.76, -0.08, 0.515), (-0.56, -0.08, 0.515), (-0.54, -0.08, 0.46)], 0.011, 6), "iron", "metal")
    for s in (1, -1):
        p.add(box((0.035, 0.02, 0.06), (-0.66 + s * 0.12, -0.198, 0.425), 0.004), "steel", "metal")
    for x, y, c in ((-0.20, -0.04, "teal"), (-0.03, 0.08, "yellow")):
        p.add(cylinder(0.075, 0.15, (x, y, 0.247), 12), "steel", "metal")
        p.add(lathe([(0.077, 0.02), (0.077, 0.10)], 12, (x, y, 0.262)), c)
        p.add(ring(0.073, 0.006, (x, y, 0.396), 12, tube_sides=5), "iron", "metal")
        p.add(cylinder(0.066, 0.004, (x, y, 0.392), 12), c, flat=True)
        p.add(tube([(x + cos(a) * 0.077, y + sin(a) * 0.077, z) for a, z in ((0.4, 0.30), (0.4, 0.265))], [0.014, 0.008], 6), c)
    _pegboard(p)
    _vise(p, (-0.985, -0.34))
    # Lamba: panonun üstünden tezgâha eğilir
    p.add(tube([(0.98, 0.30, 1.86), (0.96, 0.14, 1.98), (0.86, -0.02, 1.90)], 0.013, 6), "iron", "metal")
    p.add(ball(0.024, (0.96, 0.14, 1.98), 8, 5), "gold", "metal")
    p.add(lathe([(0.022, 0.09), (0.045, 0.07), (0.105, -0.03), (0.098, -0.03), (0.035, 0.055), (0, 0.06)], 14, (0.84, -0.05, 1.85), (0.35, 0.25, 0)), "green_dark", "metal")
    p.add(ball(0.036, (0.833, -0.052, 1.845), 9, 6), "yellow", "glow", flat=True)
    parts = [p]
    for i in range(4):  # her geliştirmenin altında keçe
        x = 0.03 + (i - 1.5) * 0.46
        p.add(box((0.42, 0.36, 0.010), (x, -0.12, BENCH - 0.004), 0.003), "gold_dark", flat=True)
        p.add(box((0.40, 0.34, 0.010), (x, -0.12, BENCH), 0.003), "green_dark", flat=True)
        parts.append(slot(f"slot_{i + 1}", (x, -0.12, BENCH + 0.005)))
    return parts


def _pegboard(p):
    """Takım panosu: her takım kendi çivisinde."""
    p.add(box((2.02, 0.02, 1.08), (0, 0.368, 1.37), 0.0), "wood_dark")
    planks(p, 6, (2.00, 0.03, 1.06), (0, 0.345, 1.37), 2, ("wood_light", "wood"))
    p.add(box((2.20, 0.13, 0.05), (0, 0.33, 1.928), 0.010), "wood_dark")
    y, m = 0.315, "metal"
    p.add(cylinder(0.016, 0.30, (-0.80, y, 1.36), 7), "wood_light")  # çekiç
    p.add(box((0.17, 0.045, 0.055), (-0.80, y, 1.665), 0.010), "steel", m)
    p.add(cylinder(0.032, 0.03, (-0.90, y, 1.665), 9, (0, HALF, 0)), "iron", m)
    p.add(slab([(-0.21, 0.055), (0.19, 0.015), (0.19, -0.035), (-0.21, -0.065)], 0.008, (-0.44, y + 0.004, 1.62)), "silver", m)  # testere
    p.add(slab([(0, 0.065), (0.11, 0.075), (0.13, -0.05), (0.09, -0.085), (0.0, -0.065)], 0.028, (-0.70 + 0.44, y, 1.62)), "wood_dark")
    p.add(slab([(0.035, 0.028), (0.085, 0.032), (0.090, -0.028), (0.040, -0.032)], 0.030, (-0.70 + 0.44, y, 1.62)), "wood_light", flat=True)
    p.add(tube([(0.02, y, 1.74), (0.055, y, 1.77), (0.095, y, 1.745), (0.10, y, 1.70), (0.10, y, 1.22), (0.115, y, 1.18)], [0.010, 0.014, 0.014, 0.014, 0.014, 0.009], 7), "red", m)  # levye
    for i, c in enumerate(("yellow", "red", "blue")):  # tornavidalar
        x = 0.27 + 0.085 * i
        p.add(cylinder(0.018, 0.10, (x, y, 1.60 - 0.02 * i), 8, bevel=0.005), c)
        p.add(cylinder(0.0065, 0.17 - 0.02 * i, (x, y, 1.435), 6), "steel", m)
    for s in (1, -1):  # pense
        p.add(tube([(0.60 + s * 0.045, y, 1.36), (0.60 + s * 0.05, y, 1.45), (0.60 + s * 0.012, y, 1.53)], [0.012, 0.014, 0.012], 6), "blue")
        p.add(slab([(0, 0), (s * 0.026, 0.01), (s * 0.018, 0.075), (s * 0.003, 0.085)], 0.018, (0.60, y, 1.535)), "steel", m)
    p.add(cylinder(0.016, 0.026, (0.60, y + 0.008, 1.535), 8, (HALF, 0, 0)), "iron", m)
    p.add(ring(0.045, 0.006, (-0.40, y, 1.44), 14, (HALF, 0, 0), 5), "iron", m)  # maymuncuk halkası
    for i, a in enumerate((-0.55, -0.18, 0.18, 0.55)):
        x, z = -0.40 + sin(a) * 0.045, 1.44 - cos(a) * 0.045
        p.add(tube([(x, y, z), (x + sin(a) * 0.11, y, z - cos(a) * 0.11), (x + sin(a) * 0.125 + 0.014, y, z - cos(a) * 0.115)], 0.0045, 5), ("gold", "steel")[i % 2], m)
    for i in range(3):  # ip kangalı
        p.add(ring(0.085 - 0.006 * i, 0.012, (-0.80 + 0.006 * i, y - 0.012 * (i % 2), 1.20 - 0.004 * i), 14, (HALF, 0, 0), 5), ("leather", "wood_light")[i % 2])
    p.add(box((0.62, 0.11, 0.022), (-0.36, 0.285, 1.085), 0.005), "wood_dark")  # kavanozlu küçük raf
    for i, c in enumerate(("red", "gold", "steel", "green")):
        x = -0.57 + 0.14 * i
        p.add(cylinder(0.034, 0.055, (x, 0.278, 1.097), 10), c, flat=True)
        p.add(cylinder(0.044, 0.095, (x, 0.278, 1.0965), 10, bevel=0.008), "glass", "clear")
        p.add(cylinder(0.040, 0.020, (x, 0.278, 1.192), 10), "iron", m)
    for x, z in ((-0.80, 1.70), (0.10, 1.78), (0.60, 1.56), (-0.40, 1.485), (-0.80, 1.288)):  # çiviler
        p.add(ball(0.010, (x, y - 0.022, z), 6, 4), "gold_dark", m)


def _vise(p, at):
    """Tezgâhın önüne bağlı mengene."""
    x, y = at
    m = "metal"
    p.add(box((0.16, 0.17, 0.035), (x, y + 0.075, BENCH + 0.012), 0.006), "blue_dark", m)
    p.add(box((0.10, 0.11, 0.06), (x, y + 0.075, BENCH + 0.055), 0.010), "blue", m)
    p.add(box((0.17, 0.045, 0.075), (x, y + 0.040, BENCH + 0.105), 0.008), "blue", m)
    p.add(box((0.17, 0.045, 0.075), (x, y - 0.030, BENCH + 0.105), 0.008), "blue", m)
    for t in (0.015, -0.005):
        p.add(box((0.15, 0.008, 0.045), (x, y + t, BENCH + 0.122), 0.002), "steel", m)
    p.add(cylinder(0.018, 0.10, (x, y - 0.045, BENCH + 0.092), 9, (HALF, 0, 0)), "steel", m)
    p.add(cylinder(0.026, 0.03, (x, y - 0.095, BENCH + 0.092), 9, (HALF, 0, 0)), "steel", m)
    p.add(cylinder(0.007, 0.17, (x - 0.06, y - 0.110, BENCH + 0.030), 6, (0, 0.75, 0)), "silver", m)
    for t, z in ((-0.060, 0.030), (0.056, 0.154)):
        p.add(ball(0.013, (x + t, y - 0.110, BENCH + z), 7, 5), "steel", m)


# --- Geliştirmeler ---

def _strap(p, points, width, thick, color, at=(0, 0, 0)):
    """XZ düzlemindeki yol boyunca yassı kayış; eni Y yönündedir."""
    path = [Vector((x, 0, z)) for x, z in points]
    rings = []
    for i, here in enumerate(path):
        way = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        up = Vector((-way.z, 0, way.x)) * thick / 2
        side = Vector((0, width / 2, 0))
        rings.append([Vector(at) + here + q for q in (-side - up, side - up, side + up, -side + up)])
    p.add(loft(rings), color)


def upgrade_felt_soles():
    """Keçe tabanlı bir çift ayakkabı; sağ teki yan yatmış, tabanı görünür."""
    p = Fitted("upgrade_felt_soles")
    foot = [(0.0, -0.135), (0.036, -0.120), (0.052, -0.075), (0.048, -0.020), (0.036, 0.040), (0.041, 0.090), (0.030, 0.122), (0.0, 0.132)]
    foot += [(-x, y) for x, y in foot[-2:0:-1]]
    for at, rot in (((-0.075, 0.0, 0.0), (0, 0, 0.10)), ((0.085, 0.01, 0.058), (0, -1.20, -0.12))):
        put = lambda shape: moved(shape, at, rot)
        grow = lambda k: [(x * k, y * k) for x, y in foot]
        p.add(put(slab([(x, -y) for x, y in grow(1.10)], 0.020, (0, 0, 0.010), FLAT)), "green", shade=(-0.05, 0.05))
        p.add(put(slab([(x, -y) for x, y in grow(1.07)], 0.018, (0, 0, 0.028), FLAT)), "green_dark", shade=(-0.05, 0.08))
        p.add(put(slab([(x, -y) for x, y in grow(1.02)], 0.012, (0, 0, 0.042), FLAT)), "white", flat=True)
        p.add(put(tube([(0, -0.118, 0.060), (0, -0.085, 0.072), (0, -0.030, 0.088), (0, 0.040, 0.100), (0, 0.112, 0.088)], [0.026, 0.046, 0.050, 0.046, 0.034], 10, 0.92)), "charcoal", shade=(-0.02, 0.20))
        p.add(put(lathe([(0.046, 0.085), (0.044, 0.135), (0.047, 0.175), (0.040, 0.175), (0.036, 0.13), (0, 0.12)], 12, (0, 0.062, 0), squash=(0.92, 1.12))), "charcoal", shade=(-0.02, 0.20))
        p.add(put(ring(0.046, 0.007, (0, 0.062, 0.172), 12, tube_sides=5, squash=(0.92, 1.12))), "red")
        for k in range(3):  # bağcık
            y, z = -0.040 + 0.030 * k, 0.1285 + 0.0075 * k
            p.add(put(tube([(-0.026, y, z - 0.008), (0.0, y - 0.004, z + 0.004), (0.026, y, z - 0.008)], 0.0045, 5)), "white")
    # Rulo keçe
    for k, r in enumerate((0.034, 0.022, 0.010)):
        p.add(cylinder(r, 0.15 + 0.004 * k, (0.075 + 0.002 * k, 0.145, 0.034), 12, (0, HALF, 0)), ("green", "green_dark", "green")[k], flat=k == 1)
    p.add(box((0.15, 0.10, 0.006), (0.150, 0.100, 0.003), 0.0), "green")
    return [p]


def upgrade_tool_rack():
    """Kulplu alet sepeti: süt, mısır, bez ve bir balık."""
    p = Fitted("upgrade_tool_rack")
    w, d = 0.20, 0.10
    p.add(box((2 * w, 2 * d, 0.018), (0, 0, 0.012), 0.004), "wood_dark")
    for s in (1, -1):
        p.add(box((2 * w - 0.014, 0.014, 0.085), (0, s * (d - 0.007), 0.063), 0.004), "wood")
        p.add(slab([(-d, 0), (d, 0), (d, 0.09), (0.035, 0.235), (0.022, 0.255), (-0.022, 0.255), (-0.035, 0.235), (-d, 0.09)], 0.018,
                   (s * (w + 0.002), 0, 0.012), (0, 0, HALF)), "wood_light", shade=(-0.1, 0.35))
        p.add(ball(0.012, (s * (w + 0.016), 0, 0.232), 7, 5), "gold_dark", "metal")
    p.add(cylinder(0.014, 2 * w, (-w, 0, 0.232), 8, (0, HALF, 0)), "wood_dark")
    p.add(lathe([(0.036, 0.022), (0.036, 0.135), (0.017, 0.170), (0.017, 0.190)], 11, (-0.125, 0.012, 0)), "white")
    p.add(cylinder(0.020, 0.018, (-0.125, 0.012, 0.188), 11), "blue")
    p.add(lathe([(0.018, 0.02), (0.032, 0.06), (0.030, 0.13), (0.012, 0.185), (0, 0.19)], 9, (-0.035, -0.02, 0.01), (0.10, 0.22, 0)), "yellow")
    for a in (0.3, 2.4, 4.4):
        p.add(ball((0.026, 0.009, 0.075), (-0.028 + cos(a) * 0.026, -0.02 + sin(a) * 0.026, 0.085), 7, 5, (0.10, 0.22, a + HALF)), "green")
    p.add(tube([(0.055, 0.02, 0.03), (0.062, 0.02, 0.12), (0.075, 0.018, 0.165)], [0.036, 0.034, 0.020], 9), "blue", shade=(-0.05, 0.2))
    p.add(ring(0.035, 0.006, (0.0625, 0.02, 0.115), 10, (0, 0.08, 0), 5), "white")
    lean = (0, 0.16, 0)  # balık başı yukarıda bakar
    p.add(moved(ball((0.036, 0.024, 0.090), (0, 0, 0), 10, 8), (0.140, -0.012, 0.125), lean), "teal", shade=(0.02, 0.24))
    p.add(moved(ball((0.022, 0.026, 0.066), (0.012, 0, -0.006), 9, 6), (0.140, -0.012, 0.125), lean), "white", shade=(0.0, 0.2))
    for s in (1, -1):
        p.add(moved(ball((0.0125, 0.008, 0.0125), (-0.010, s * 0.019, 0.048), 8, 5), (0.140, -0.012, 0.125), lean), "white", flat=True)
        p.add(moved(ball((0.0065, 0.005, 0.0065), (-0.010, s * 0.0255, 0.049), 7, 5), (0.140, -0.012, 0.125), lean), "black", flat=True)
    p.add(moved(slab([(0, 0.02), (0.030, 0.045), (0.026, -0.02), (0, -0.045)], 0.006, (-0.030, 0, 0.0), (0, pi, 0)), (0.140, -0.012, 0.125), lean), "blue", flat=True)
    return [p]


def upgrade_carry_strap():
    """Sarılı taşıma kayışı: omuzluğu kırmızı, tokası pirinç."""
    p = Fitted("upgrade_carry_strap")
    coil = [(cos(a) * r - 0.075, sin(a) * r + 0.098) for a, r in ((HALF * 3 - 0.42 * k, 0.094 - 0.0020 * k) for k in range(36))]
    tail = [(0.185, 0.030), (0.150, 0.012), (0.08, 0.005), (0.0, 0.0045)]
    _strap(p, tail + coil, 0.068, 0.0075, "leather")
    pad = [(cos(a) * 0.104 - 0.075, sin(a) * 0.104 + 0.098) for a in (HALF * 3 - 1.1 - 0.30 * k for k in range(9))]
    _strap(p, pad, 0.092, 0.014, "red")
    for k in (1, 4, 7):
        x, z = pad[k]
        p.add(box((0.008, 0.075, 0.012), (x - 0.0045 * cos(k), 0, z), 0.002), "red_dark")
    p.add(box((0.022, 0.094, 0.008), (0.185, 0, 0.040), 0.003, (0, -0.60, 0)), "gold", "metal")  # toka
    for s in (1, -1):
        p.add(box((0.062, 0.012, 0.009), (0.208, s * 0.041, 0.055), 0.003, (0, -0.60, 0)), "gold", "metal")
    p.add(box((0.012, 0.094, 0.009), (0.232, 0, 0.0725), 0.003, (0, -0.60, 0)), "gold", "metal")
    p.add(cylinder(0.0045, 0.062, (0.183, 0, 0.043), 6, (0, 0.98, 0)), "gold_dark", "metal")
    p.add(ring(0.030, 0.007, (0.055, -0.075, 0.008), 14, tube_sides=6, squash=(1.45, 1)), "steel", "metal")  # karabina
    p.add(cylinder(0.010, 0.030, (0.040, -0.105, 0.008), 7, (0, HALF, 0)), "iron", "metal")
    return [p]


def _links(p, path, pitch, color, out, thick=0.0034):
    """Yolu izleyen zincir: baklalar bir yassı, bir dikine durur. out: noktadan dışarı bakan yön."""
    path = [Vector(q) for q in path]
    spots, left = [], pitch / 2
    for a, b in zip(path, path[1:]):
        long = (b - a).length
        while left <= long:
            spots.append((a.lerp(b, left / long), (b - a).normalized()))
            left += pitch
        left -= long
    for i, (at, way) in enumerate(spots):
        up = out(at)
        up = (up - way * up.dot(way)).normalized()
        wide = way.cross(up) if i % 2 else up
        wide = (wide + (up if i % 2 else way.cross(up)) * 0.35).normalized()  # biraz yan yatık: gerçek zincir gibi
        turn = [2 * pi * (k + 0.5) / 6 for k in range(6)]
        p.add(tube([at + way * cos(a) * pitch * 0.66 + wide * sin(a) * pitch * 0.40 for a in turn], thick, 3, closed=True), color, "metal")


def upgrade_snow_chain():
    """Kar zinciri: tekerleğe sarılmış, gergisi kırmızı, üstünde kar taneli künye."""
    p = Fitted("upgrade_snow_chain")
    r, half, z = 0.158, 0.052, 0.172
    side = (HALF, 0, 0)
    tread = [(0.080, -half + 0.006), (r - 0.022, -half), (r - 0.004, -half + 0.014), (r, 0.0), (r - 0.004, half - 0.014), (r - 0.022, half), (0.080, half - 0.006)]
    p.add(moved(lathe(tread, 22), (0, 0, z), side), "black", shade=(-0.10, 0.50))
    for s in (1, -1):  # jant ve göbek
        p.add(disc(0.086, 0.006, (0, s * (half - 0.006) + 0.003, z), 18), "steel", "metal")
        p.add(moved(ring(0.082, 0.009, (0, 0, 0), 18, tube_sides=5), (0, s * half, z), side), "silver", "metal")
        p.add(moved(ball((0.030, 0.030, 0.014), (0, 0, 0), 10, 5), (0, s * half, z), side), "red")
        for k in range(5):
            a = 2 * pi * k / 5
            p.add(ball(0.0065, (cos(a) * 0.052, s * (half + 0.001), z + sin(a) * 0.052), 6, 4), "gold_dark", "metal")
    for s in (1, -1):  # yanlardaki halkalar
        loop = [(cos(2 * pi * k / 40) * 0.116, s * (half + 0.009), z + sin(2 * pi * k / 40) * 0.116) for k in range(41)]
        _links(p, loop, 0.0260, "silver", lambda v, s=s: Vector((0, s, 0)))
    for k in range(9):  # sırtın üstünden geçenler
        a = HALF + 2 * pi * k / 9
        edge = ((0.120, half + 0.010), (r - 0.012, half + 0.007), (r + 0.007, half - 0.012))
        across = [(q, -y) for q, y in edge] + [(r + 0.010, 0)] + list(edge[::-1])
        _links(p, [(cos(a) * q, y, z + sin(a) * q) for q, y in across], 0.0250, "steel", lambda v: Vector((v.x, v.y * 1.5, v.z - z)), 0.0038)
    # Gergi: yanındaki kırmızı lastik ve kancalar
    grip = [(cos(a) * 0.066, -half - 0.026, z + sin(a) * 0.066) for a in (2 * pi * k / 5 + 0.3 for k in range(5))]
    p.add(tube(grip, 0.0055, 6, closed=True), "red")
    for k in range(5):
        a = 2 * pi * k / 5 + 0.3
        p.add(tube([(cos(a) * 0.063, -half - 0.027, z + sin(a) * 0.063), (cos(a) * 0.090, -half - 0.028, z + sin(a) * 0.090), (cos(a) * 0.116, -half - 0.018, z + sin(a) * 0.116)], [0.0040, 0.0045, 0.0060], 5), "gold", "metal")
    # Takozlar: tekerlek yuvarlanmasın
    for s in (1, -1):
        p.add(slab([(s * 0.052, 0.0), (s * 0.165, 0.0), (s * 0.160, 0.055)] if s > 0 else [(s * 0.052, 0.0), (s * 0.160, 0.055), (s * 0.165, 0.0)], 0.13, (0, 0, 0)), "wood_light")
    # Künye: mavi, üstünde kar tanesi
    tag = lambda shape: moved(shape, (0.122, -half - 0.0195, 0.052), (0, 0.18, 0))
    p.add(tag(slab([(-0.034, -0.044), (0.034, -0.044), (0.034, 0.026), (0.016, 0.044), (-0.016, 0.044), (-0.034, 0.026)], 0.008)), "blue", flat=True)
    p.add(tag(moved(ring(0.006, 0.0022, (0, 0, 0), 8, tube_sides=4), (0, -0.0055, 0.034), side)), "gold", "metal")
    bar = lambda start, end, wide: ribbon([start, end], wide, 0.004)  # kar tanesinin kolları
    for k in range(6):
        c, s = cos(pi * k / 3), sin(pi * k / 3)
        turn = lambda x, y: (c * x - s * y, -0.008 + s * x + c * y)
        if k < 3:
            p.add(tag(moved(bar(turn(-0.025, 0), turn(0.025, 0), 0.0044), (0, -0.0055 - 0.0012 * k, 0))), "white", flat=True)
        for side in (1, -1):
            p.add(tag(moved(bar(turn(0.0145, 0), turn(0.0211, side * 0.0061), 0.0032), (0, -0.0050, 0))), "white", flat=True)
    return [p]


# --- Alet rafı ---

CELL = 0.57            # gözlerin arası
SHELVES = (1.13, 0.55)  # üst ve alt sıranın tabanı


def tool_shelf():
    """Sekiz gözlü alet dolabı: slot_1..4 üst sıra, 5..8 alt sıra, soldan sağa."""
    p = Fitted("tool_shelf")
    w, d = 4 * CELL, 0.52
    p.add(box((w + 0.10, d, 0.06), (0, 0, 0.03), 0.008), "wood_dark")
    p.add(box((w, 0.03, 1.70), (0, d / 2 - 0.025, 0.89), 0.0), "wood_dark")
    for i in range(4):
        p.add(box((CELL - 0.05, 0.02, 0.50), ((i - 1.5) * CELL, d / 2 - 0.045, 0.835), 0.004), "wood")
        p.add(box((CELL - 0.05, 0.02, 0.54), ((i - 1.5) * CELL, d / 2 - 0.045, 1.42), 0.004), "wood")
    for i in range(5):  # dikmeler
        x = (i - 2) * CELL
        p.add(box((0.06 if i in (0, 4) else 0.035, d - 0.02 * (i not in (0, 4)), 1.66), (x, 0.004 * (i not in (0, 4)), 0.89), 0.006), "wood" if i in (0, 4) else "wood_dark", shade=(-0.4, 2.0))
    for z in SHELVES:
        p.add(box((w - 0.02, d - 0.03, 0.036), (0, 0.004, z - 0.018), 0.004), "wood_light")
        p.add(box((w + 0.02, 0.025, 0.060), (0, -d / 2 - 0.004, z - 0.030), 0.006), "wood")
        for i in range(4):  # pirinç etiketler
            x = (i - 1.5) * CELL
            p.add(box((0.17, 0.012, 0.038), (x, -d / 2 - 0.018, z - 0.030), 0.004), "gold_dark", "metal")
            p.add(box((0.145, 0.012, 0.022), (x, -d / 2 - 0.021, z - 0.030), 0.002), "cream", flat=True)
    # Altta dört kapak
    for i in range(4):
        x = (i - 1.5) * CELL
        p.add(box((CELL - 0.055, 0.03, 0.41), (x, -d / 2 + 0.022, 0.27), 0.008), "wood_light")
        for t in (1, -1):
            p.add(box((CELL - 0.10, 0.02, 0.045), (x, -d / 2 + 0.006, 0.27 + t * 0.155), 0.005), "wood")
        p.add(box((0.045, 0.02, 0.40), (x, -d / 2 + 0.004, 0.27), 0.005, (0, 0.92, 0)), "wood")
        p.add(ring(0.030, 0.007, (x, -d / 2 - 0.018, 0.30), 12, (HALF, 0, 0), 5), "iron", "metal")
        p.add(ball(0.013, (x, -d / 2 - 0.016, 0.332), 7, 5), "iron", "metal")
    # Tepe: kornişin üstünde kemerli alınlık ve çetenin amblemi
    p.add(box((w + 0.10, d + 0.03, 0.05), (0, 0, 1.735), 0.012), "wood_dark")
    crest = [(-0.62, 0.0)] + [(sin(a) * 0.62, 0.02 + cos(a) * 0.135) for a in (-1.25 + 2.5 * k / 10 for k in range(11))] + [(0.62, 0.0)]
    p.add(slab(crest, 0.05, (0, -d / 2 + 0.05, 1.757)), "wood", shade=(1.6, 2.0))
    p.add(disc(0.075, 0.020, (0, -d / 2 + 0.028, 1.828), 18), "gold_dark", "metal")
    p.add(disc(0.064, 0.020, (0, -d / 2 + 0.023, 1.828), 18), "red", flat=True)
    mask(p, (0, -d / 2 + 0.003, 1.828), 0.104, 0.008)
    for s in (1, -1):  # yan duvarda ip kangalı ve fener
        p.add(ball(0.016, (s * (w / 2 + 0.034), -0.05, 1.44), 7, 5), "iron", "metal")
    for i in range(3):
        p.add(ring(0.095, 0.014, (w / 2 + 0.050 + 0.012 * (i % 2), -0.05 + 0.012 * (i - 1), 1.35 - 0.006 * i), 14, (0, HALF, 0), 5), ("leather", "wood_light")[i % 2])
    x = -w / 2 - 0.095
    p.add(tube([(-w / 2 - 0.030, -0.05, 1.44), (x, -0.05, 1.46), (x, -0.05, 1.40)], 0.008, 5), "iron", "metal")
    p.add(lathe([(0.055, 1.17), (0.055, 1.19), (0.045, 1.20)], 10, (x, -0.05, 0)), "iron", "metal")
    p.add(cylinder(0.040, 0.13, (x, -0.05, 1.198), 10), "yellow", "glow", flat=True)
    p.add(cylinder(0.048, 0.13, (x, -0.05, 1.199), 10), "glass", "clear")
    p.add(lathe([(0.057, 1.328), (0.052, 1.345), (0.020, 1.375), (0.018, 1.392)], 10, (x, -0.05, 0)), "iron", "metal")
    p.add(ring(0.024, 0.006, (x, -0.05, 1.405), 10, (HALF, 0, 0), 5), "iron", "metal")
    return [p] + [slot(f"slot_{i + 1}", ((i % 4 - 1.5) * CELL, -0.02, SHELVES[i // 4])) for i in range(8)]


def van_shelf():
    """Kamyonetin iki tekerinin arasına asılan raf: üstü y = 0, arkası z = 0'da. Kapıdaki ucu (-X) katlı bez sığsın diye uzundur."""
    p = Fitted("van_shelf")
    mid, half = -0.150, 0.140
    planks(p, 2, (1.60, 0.25, 0.024), (-0.07, mid, -0.012), 1, ("wood", "wood_light"))
    p.add(box((1.64, 0.018, 0.060), (-0.07, mid - half + 0.009, -0.002), 0.005), "wood_dark")
    p.add(box((1.64, 0.016, 0.075), (-0.07, mid + half - 0.009, -0.034), 0.004), "wood_dark")
    for x in (-0.884, 0.744):
        p.add(box((0.020, 0.250, 0.060), (x, mid, -0.0025), 0.005), "wood_dark")
    for s in (1, -1):
        p.add(slab([(0.0, 0.0), (-0.19, 0.0), (0.0, -0.17)], 0.018, (s * 0.55, mid + half - 0.002, -0.026), (0, 0, HALF)), "iron", "metal")
    for i in range(4):  # eşyayı ayıran çıtalar
        p.add(box((0.014, 0.235, 0.016), ((i - 1.5) * 0.32, mid + 0.002, 0.006), 0.003), "wood_dark")
    return [p] + [slot(f"slot_{i + 1}", ((i - 2) * 0.32, mid - 0.010, 0.0)) for i in range(5)]


# --- Şapka askısı ---

HEADS = [(-0.63, 1.02), (-0.36, 1.62), (0.0, 1.02), (0.36, 1.62), (0.63, 1.02)]


def hat_rack():
    """Beş kel ve maskeli kafa; şapka slot'a olduğu gibi konur."""
    p = Fitted("hat_rack")
    front = -0.09
    p.add(box((1.86, 0.40, 0.05), (0, 0.0, 0.045), 0.012), "wood_dark")
    for s in (1, -1):
        for t in (1, -1):
            p.add(lathe([(0.030, 0), (0.042, 0.012), (0.030, 0.03)], 9, (s * 0.84, t * 0.15, 0)), "gold_dark", "metal")
        p.add(box((0.07, 0.06, 1.62), (s * 0.84, 0.165, 0.86), 0.010), "wood_dark", shade=(-0.3, 2.0))
        p.add(ball(0.045, (s * 0.84, 0.165, 1.70), 9, 6), "gold_dark", "metal")
    for z in (0.52, 1.30, 1.62):
        p.add(box((1.64, 0.035, 0.075), (0, 0.165, z), 0.008), "wood")
    p.add(box((1.60, 0.02, 0.70), (0, 0.172, 0.91), 0.0), "wood_dark")
    planks(p, 8, (1.60, 0.02, 0.70), (0, 0.155, 0.91), 0, ("wood_light", "wood"))
    parts = [p]
    for i, (x, top) in enumerate(HEADS):
        low = top < 1.3
        if low:
            p.add(lathe([(0.085, 0.07), (0.095, 0.085), (0.045, 0.12), (0.032, 0.20), (0.042, 0.45), (0.030, 0.62), (0.055, top - 0.30), (0.075, top - 0.26)], 10, (x, front, 0)), "wood", shade=(-0.2, 1.1))
        else:  # yukarıdakiler arkadaki kirişten uzanır
            p.add(tube([(x, 0.16, 1.30), (x, 0.02, 1.27), (x, front, 1.32), (x, front, 1.38)], [0.030, 0.034, 0.034, 0.045], 8), "wood")
        p.add(lathe([(0.075, top - 0.275), (0.150, top - 0.250), (0.190, top - 0.205), (0.206, top - 0.150), (0.203, top - 0.100), (0.180, top - 0.055), (0.125, top - 0.020), (0.060, top - 0.004), (0, top)],
                    16, (x, front, 0), squash=(1, 0.94)), "skin", shade=(top - 0.55, top + 0.05))
        _painted_mask(p, (x, front, top - 0.158))
        parts.append(slot(f"slot_{i + 1}", (x, front, top)))
    # Şapka takan, başını bu aynada görür: camı oyunda yansıtır (visuals/mirrors)
    oval = [(sin(-2 * pi * k / 32) * 0.195, 1.74 + cos(2 * pi * k / 32) * 0.275) for k in range(32)]
    p.add(moved(swept(oval, [(0, 0), (0, 0.020), (0.010, 0.032), (0.024, 0.026), (0.030, 0.010), (0.030, 0)]), (0, 0.147, 0)), "gold_dark", "metal")
    parts.append(pane(inset(oval, 0.025), out=-0.134, bevel=0.016))
    return parts


def _painted_mask(p, at, r=0.206, deep=0.94):
    """Kafanın yarısını dolanan maske ve iki göz."""
    x, y, z = at
    band = []
    for k in range(13):
        a = -HALF + (k - 6) / 6 * 1.75
        high = 0.040 + 0.012 * abs(sin((k - 6) / 6 * pi)) - 0.018 * (abs(k - 6) / 6) ** 3
        ring_points = []
        for grow, dz in ((1.012, -high), (1.045, -high), (1.045, high), (1.012, high)):
            ring_points.append(Vector((x + cos(a) * r * grow, y + sin(a) * r * deep * grow, z + dz)))
        band.append(ring_points)
    p.add(loft(band), "black", flat=True)
    for s in (1, -1):
        a = -HALF + s * 0.42
        way = Vector((cos(a), sin(a) * deep))
        p.add(ball((0.034, 0.012, 0.021), (x + way.x * r * 1.035, y + way.y * r * 1.035, z), 10, 5, (0, 0, s * 0.42)), "white", flat=True)
        p.add(ball((0.013, 0.010, 0.015), (x + way.x * r * 1.075 - s * 0.006, y + way.y * r * 1.075, z), 8, 5, (0, 0, s * 0.42)), "black", flat=True)


CATALOG = {"hideout": {name: fitted(make) for name, make in {
    "map_table": map_table, "map_flag": map_flag, "workbench": workbench, "upgrade_felt_soles": upgrade_felt_soles,
    "upgrade_tool_rack": upgrade_tool_rack, "upgrade_carry_strap": upgrade_carry_strap, "upgrade_snow_chain": upgrade_snow_chain, "tool_shelf": tool_shelf,
    "van_shelf": van_shelf, "hat_rack": hat_rack,
}.items()}}
