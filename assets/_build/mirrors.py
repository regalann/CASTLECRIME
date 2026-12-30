"""Boy aynaları: duvara yaslanan altın, oyma ve buz çerçeveler, üsteki koca ekip aynası, makyaj aynası.

Camı ayrı parçadır: `mirror_glass`, başlangıcı camın tam ortası, önü -Y. Oyunda yansımayı visuals/mirrors/ çizer; o yokken
el aynasının boyalı camı görünür. `wick_*` alevin, `badge` şatonun armasının konacağı yerdir. Başlangıç duvarın dibidir.
"""
from math import asin, atan2, cos, hypot, pi, sin

from gilding import (HALF, Euler, Piece, Vector, ball, beads, box, cylinder, curve, facets, finish, joined, leaf, loft, orb, placed, ring, slab,
                     spiral, tube, turned, wire)
from shapes import Part

GLASS = 0.022        # m, cam çerçevenin arkasından bu kadar önde
BEVEL = 0.026        # m, camın pahlı kenarı


def slot(name, at):
    return Part(name, at)


# --- Yol boyunca şekiller ---

def arched(w, low, shoulder, top, steps=12):
    """Üstü yay olan dikdörtgenin çevresi; önden bakınca sol alttan başlar, saat yönünün tersine döner."""
    rise = top - shoulder
    r = (w * w / 4 + rise * rise) / (2 * rise)
    wide = asin(min(w / 2 / r, 1.0))
    if rise > w / 2:
        wide = pi - wide
    arc = [(sin(a) * r, top - r + cos(a) * r) for a in (wide - 2 * wide * k / steps for k in range(steps + 1))]
    return [(-w / 2, low), (w / 2, low)] + arc


def inset(path, q):
    """Kapalı yolu q kadar içeri alır (eksi: dışarı); köşeler gönyelidir."""
    n = len(path)
    out = []
    for i, (x, z) in enumerate(path):
        ways = []
        for a, b in ((path[i - 1], path[i]), (path[i], path[(i + 1) % n])):
            dx, dz = b[0] - a[0], b[1] - a[1]
            long = hypot(dx, dz)
            ways.append((-dz / long, dx / long))
        (ax, az), (bx, bz) = ways
        k = q / (1 + ax * bx + az * bz)
        out.append((x + (ax + bx) * k, z + (az + bz) * k))
    return out


def swept(path, profile):
    """Çerçeve: (dıştan içe uzaklık, öne çıkıntı) kesitini kapalı yolun çevresinde dolaştırır."""
    n, m = len(path), len(profile)
    loops = [inset(path, q) for q, _ in profile]
    verts = [Vector((loops[k][i][0], -profile[k][1], loops[k][i][1])) for i in range(n) for k in range(m)]
    faces = [[i * m + k, j * m + k, j * m + (k + 1) % m, i * m + (k + 1) % m] for i in range(n) for j in ((i + 1) % n,) for k in range(m)]
    return verts, faces


def spread(path, gap, start=0.5, skip=None):
    """Kapalı yol boyunca eşit aralıklı yerler: (x, z, dışa bakan açı). Açı 0 iken yukarı bakar."""
    n = len(path)
    legs = [(path[i], path[(i + 1) % n]) for i in range(n)]
    total = sum(hypot(b[0] - a[0], b[1] - a[1]) for a, b in legs)
    count = round(total / gap)
    out = []
    for k in range(count):
        at = total * (k + start) / count
        for a, b in legs:
            long = hypot(b[0] - a[0], b[1] - a[1])
            if at <= long:
                t = at / long
                x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                if not (skip and skip(x, z)):
                    out.append((x, z, atan2((b[1] - a[1]) / long, -(b[0] - a[0]) / long)))
                break
            at -= long
    return out


def pearls(path, gap, r, out, flat=0.7, skip=None):
    return joined([orb((r, r * flat, r), (x, -out, z), 6, 3) for x, z, _ in spread(path, gap, skip=skip)])


def pane(path, out=GLASS, bevel=BEVEL):
    """Pahlı cam, başlangıcı kutusunun ortasında."""
    xs, zs = [x for x, _ in path], [z for _, z in path]
    middle = Vector(((min(xs) + max(xs)) / 2, -out - 0.004, (min(zs) + max(zs)) / 2))
    wide, tall = max(xs) - min(xs), max(zs) - min(zs)
    p = Piece("mirror_glass", middle, smooth=3)
    inner = inset(path, bevel)
    n = len(path)
    verts = [Vector((x, -out - 0.0040, z)) for x, z in inner] + [Vector((x, -out + 0.0015, z)) for x, z in path] + [Vector((x, -out + 0.0060, z)) for x, z in path]
    faces = [list(range(n)), list(range(3 * n - 1, 2 * n - 1, -1))]
    faces += [[k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n] for k in range(2) for i in range(n)]
    p.draw((verts, faces), "mirror", lambda v, f: (min(max(0.5 + v.x / wide, 0), 1), min(max((v.z - middle.z) / tall + 0.5, 0), 1)))
    return p


# --- Süsler ---

def shell(p, at, r, color="gold", ribs=9, lift=0.06):
    """Yelpaze gibi açılan deniz kabuğu."""
    x, y, z = at
    for k in range(ribs):
        a = (k - (ribs - 1) / 2) / (ribs - 1) * 2.5
        long = r * (1.0 - 0.10 * abs(a) / 1.25)
        tip = (x + sin(a) * long, y - 0.004, z + cos(a) * long)
        mid = (x + sin(a) * long * 0.62, y - r * 0.20, z + cos(a) * long * 0.62)
        p.add(wire([(x + sin(a) * r * 0.10, y - r * 0.06, z + cos(a) * r * 0.10), mid, tip], [r * 0.030, r * 0.105, r * 0.125, r * 0.060], 6, 3), color, lift=lift)
    p.add(orb((r * 0.20, r * 0.16, r * 0.17), (x, y - r * 0.06, z + r * 0.02), 10, 6), color, lift=lift + 0.05)


def scroll(p, center, r, turn, start, tail, thick, color="gold", lift=0.05, out=0.0):
    """Kuyruğu `tail` noktalarından geçip kıvrıma giren C."""
    coil = spiral(center, start, turn, r, r * 0.22, 1.05, 9)
    path = [Vector(q) for q in tail] + coil
    n = len(path)
    p.add(wire(path, [thick * (0.45 + 0.55 * min(i / (n * 0.45), 1.0)) * (1.0 if i < n - 2 else 0.8) for i in range(n)], 7, 2), color, lift=lift)
    p.add(orb((r * 0.30, thick * 1.25, r * 0.30), center, 8, 5), color, lift=lift + 0.06)


def acanthus(p, at, turn, long, color="gold", lift=0.04, spreadout=((0.0, 1.0), (0.50, 0.86), (-0.50, 0.86), (0.98, 0.62), (-0.98, 0.62))):
    """Bir kökten açılan yapraklar; turn 0 iken yukarı bakar."""
    for a, k in sorted(spreadout, key=lambda s: s[1]):
        p.add(placed(leaf(long * k, long * 0.42, 0.020, bend=long * 0.10, curl=0.05), at, (0, turn + a, 0)), color, lift=lift)


def sconce(p, side, x, z, out, reach=0.20, color="gold"):
    """Çerçeveden çıkan mumlu kol. Alevin yerini döndürür."""
    s = side
    end = Vector((s * (x + 0.115), -out - reach, z + 0.075))
    p.add(turned([(0.040, 0), (0.044, 0.008), (0.030, 0.020), (0.012, 0.026), (0, 0.028)], 12, (s * x, -out, z), (HALF, 0, 0)), color, lift=0.05)
    p.add(wire([(s * x, -out - 0.010, z), (s * (x + 0.030), -out - reach * 0.42, z - 0.070), (s * (x + 0.085), -out - reach * 0.86, z - 0.050), end - Vector((0, 0, 0.060)), end - Vector((0, 0, 0.028))],
               [0.013, 0.015, 0.012, 0.010, 0.012], 7, 5), color, lift=0.04)
    p.add(placed(leaf(0.085, 0.040, 0.012, bend=0.02), (s * (x + 0.030), -out - reach * 0.40, z - 0.066), (-HALF, 0, s * 0.35)), color, lift=0.06)
    p.add(turned([(0.010, -0.030), (0.020, -0.022), (0.040, -0.008, 0.10), (0.052, 0.004, 0.14), (0.050, 0.007, 0.14), (0.022, 0.002), (0.021, 0.018), (0, 0.018)], 16, end, lobes=8), color, lift=0.04)
    p.add(turned([(0.0165, 0.004), (0.0170, 0.030), (0.0160, 0.085), (0.0125, 0.105), (0.006, 0.100), (0, 0.100)], 10, end + Vector((0, 0, 0.012)), wave=lambda a, r, q, k: (r, q + (0.010 * sin(a * 2) if k in (3, 4) else 0))), "cream", "matte", lift=0.16)
    p.add(wire([end + Vector((0.0165, 0, 0.100)), end + Vector((0.0195, 0, 0.078)), end + Vector((0.0185, 0, 0.050))], [0.004, 0.0055, 0.0065], 5, 2), "cream", "matte", lift=0.18)
    p.add(cylinder(0.0022, 0.022, end + Vector((0, 0, 0.110)), 5), "black", "matte")
    return end + Vector((0, 0, 0.122))


# --- Altın boy aynası ---

def mirror_gilded():
    """Şatoların boy aynası: iki kademeli yaldızlı silme, kabuk tepelik, iki yanında mumlu kol, aslan pençesi ayak."""
    p = Piece("mirror_gilded", smooth=44)
    path = arched(1.30, 0.075, 2.02, 2.46, 12)
    p.add(swept(path, [(0, 0), (0, 0.036), (0.008, 0.044), (0.020, 0.044), (0.028, 0.058), (0.046, 0.074), (0.068, 0.078), (0.086, 0.066), (0.096, 0.050), (0.110, 0.047), (0.120, 0.054), (0.130, 0.048), (0.136, 0.034), (0.136, 0)]), "gold")
    p.add(pearls(inset(path, 0.103), 0.070, 0.0135, 0.050, skip=lambda x, z: z < 0.25), "gold", lift=0.14)
    g = pane(inset(path, 0.118))
    # Silmenin sırtında yaprak yaprak kurdele
    for x, z, a in spread(inset(path, 0.057), 0.19, skip=lambda x, z: z < 0.42 or z > 2.24):
        s = 1 if x > 0 else -1
        p.add(placed(leaf(0.115, 0.058, 0.014, bend=-0.003), (x, -0.077, z - 0.04), (0, 0.18 * s, 0)), "gold", lift=0.08)
    # Alt: iki pençe, ortada madalyon ve kıvrımlar
    for s in (1, -1):
        x = s * 0.575
        p.add(loft_box(x, 0.120, 0.105, 0.0, 0.115), "gold", lift=0.0)
        for k in (-1, 0, 1):
            p.add(wire([(x + k * 0.034, -0.060, 0.105), (x + k * 0.040, -0.120, 0.070), (x + k * 0.043, -0.146, 0.030), (x + k * 0.043, -0.140, 0.006)], [0.018, 0.024, 0.024, 0.014], 7, 3), "gold", lift=0.04)
        acanthus(p, (x, -0.070, 0.110), -s * 0.35, 0.25)
        scroll(p, (s * 0.235, -0.074, 0.150), 0.058, s * 1.0, pi / 2 - s * pi / 2 + (pi if s < 0 else 0), [(s * 0.500, -0.070, 0.135), (s * 0.400, -0.076, 0.100), (s * 0.310, -0.078, 0.105)], 0.020)
    shell(p, (0, -0.066, 0.085), 0.135, ribs=7)
    # Tepelik: madalyon, arkasında kabuk, iki yanında kıvrım ve yaprak
    top = 2.470
    shell(p, (0, -0.040, top + 0.020), 0.265, ribs=11)
    for s in (1, -1):
        scroll(p, (s * 0.300, -0.062, top - 0.008), 0.066, -s * 1.0, 0.0 if s > 0 else pi, [(s * 0.575, -0.046, top - 0.300), (s * 0.520, -0.056, top - 0.190), (s * 0.430, -0.062, top - 0.090)], 0.022)
        for a, long, dx in ((0.95, 0.24, 0.12), (1.45, 0.27, 0.16), (1.95, 0.22, 0.14)):
            p.add(placed(leaf(long, 0.085, 0.020, bend=0.012), (s * dx, -0.058, top - 0.015), (0, s * a, 0)), "gold", lift=0.05)
    p.add(turned([(0.128, 0), (0.132, 0.018), (0.122, 0.034), (0.106, 0.036), (0.100, 0.026), (0, 0.026)], 28, (0, -0.066, top + 0.020), (HALF, 0, 0)), "gold", lift=0.03)
    p.add(placed(turned([(0.098, 0), (0.098, 0.004), (0, 0.004)], 24), (0, -0.091, top + 0.020), (HALF, 0, 0)), "red_dark", "glaze", lift=0.10)
    p.add(placed(beads(0.114, 0.0085, 20, 0.0), (0, -0.1015, top + 0.020), (HALF, 0, 0)), "gold", lift=0.16)
    parts = [p, g, slot("badge", (0, -0.0965, top + 0.020))]
    for s, name in ((-1, "wick_1"), (1, "wick_2")):
        parts.append(slot(name, sconce(p, s, 0.590, 1.500, 0.074)))
    return finish(parts[:2], reach=0.16) + parts[2:]


# --- Oyma ahşap boy aynası ---

def _acorn(p, at, turn, size=1.0):
    turn_ = lambda shape: placed(placed(shape, (0, 0, 0), (0, turn, 0), size), at)
    p.add(turn_(turned([(0, 0), (0.024, 0.008), (0.036, 0.034), (0.034, 0.062), (0, 0.066)], 12)), "wood_light", lift=0.12)
    p.add(turn_(turned([(0.036, 0.050), (0.044, 0.056), (0.042, 0.074), (0.026, 0.088), (0.008, 0.092), (0.007, 0.112), (0, 0.113)], 12)), "wood_dark", lift=0.10)


def _oak_leaf(long, wide):
    """Kenarı girintili meşe yaprağı, sırtı -Y'ye bakar."""
    half = [(0.0, 0.05), (0.10, 0.10), (0.20, 0.30), (0.30, 0.22), (0.42, 0.46), (0.54, 0.28), (0.66, 0.42), (0.78, 0.22), (0.90, 0.24), (1.0, 0.0)]
    line = [(-b * wide, a * long) for a, b in half] + [(b * wide, a * long) for a, b in half[-2::-1]]
    verts, faces = slab(line[::-1], 0.012)
    bend = lambda v: Vector((v.x, v.y - 0.10 * long * sin(pi * min(max(v.z / long, 0), 1)) + abs(v.x) * 0.20, v.z))
    return [bend(Vector(v)) for v in verts], faces


def mirror_carved():
    """Taşradaki ve denizdeki şatoların aynası: kalın meşe çerçeve, kenarında halat, tepesinde meşe dalı, demir şamdanlar."""
    p = Piece("mirror_carved", smooth=44)
    path = arched(1.34, 0.090, 2.16, 2.36, 10)
    p.add(swept(path, [(0, 0), (0, 0.042), (0.012, 0.056), (0.046, 0.060), (0.054, 0.046), (0.074, 0.044), (0.082, 0.062), (0.128, 0.058), (0.140, 0.040), (0.140, 0)]), "wood")
    p.add(joined([placed(orb((0.0130, 0.0120, 0.0360), (0, 0, 0), 5, 3), (x, -0.052, z), (0, a + 0.85, 0)) for x, z, a in spread(inset(path, 0.064), 0.043)]), "wood_light", lift=0.10)
    g = pane(inset(path, 0.122))
    for x, z, a in spread(inset(path, 0.024), 0.34, start=0.25):
        p.add(placed(turned([(0.011, 0), (0.011, 0.004), (0.006, 0.007), (0, 0.007)], 8, rot=(HALF, 0, 0)), (x, -0.0595, z)), "iron", lift=0.12)
    # Yan direklerdeki yaprak oymaları
    for s in (1, -1):
        for k, z in enumerate((0.62, 0.92, 1.22, 1.78)):
            p.add(placed(_oak_leaf(0.17, 0.115), (s * 0.565, -0.066, z), (0, s * (0.16 if k % 2 else -0.16), 0)), "wood_light", lift=0.02)
        p.add(loft_box(s * 0.590, 0.170, 0.135, 0.0, 0.150), "wood_dark", lift=0.06)
        p.add(placed(turned([(0.050, 0), (0.054, 0.010), (0.040, 0.020), (0.018, 0.022), (0, 0.030)], 14, rot=(HALF, 0, 0)), (s * 0.590, -0.128, 0.078)), "wood_light", lift=0.06)
    # Tepede yuvarlak kalkan, arkasında meşe dalları ve palamutlar
    top = 2.420
    for s in (1, -1):
        p.add(wire([(s * 0.02, -0.050, top - 0.030), (s * 0.24, -0.056, top + 0.010), (s * 0.44, -0.050, top - 0.070), (s * 0.60, -0.040, top - 0.210)], [0.022, 0.018, 0.013, 0.006], 7, 5), "wood_dark", lift=0.10)
        for a, long, dx, dz in ((0.35, 0.26, 0.11, 0.05), (0.95, 0.28, 0.18, 0.02), (1.50, 0.26, 0.27, -0.01), (2.10, 0.22, 0.33, -0.05), (1.95, 0.20, 0.46, -0.10)):
            p.add(placed(_oak_leaf(long, long * 0.62), (s * dx, -0.062, top + dz), (0, s * a, 0)), "wood_light" if a in (0.95, 2.10) else "wood", lift=0.06)
        _acorn(p, (s * 0.265, -0.104, top - 0.085), -s * 2.6)
        _acorn(p, (s * 0.200, -0.098, top - 0.105), -s * 2.95, 0.85)
    p.add(turned([(0.150, 0), (0.156, 0.016), (0.148, 0.036), (0.126, 0.040), (0.118, 0.028), (0, 0.028)], 28, (0, -0.066, top + 0.030), (HALF, 0, 0)), "wood", lift=0.06)
    p.add(placed(turned([(0.114, 0), (0.114, 0.004), (0, 0.004)], 24), (0, -0.093, top + 0.030), (HALF, 0, 0)), "green", "matte", lift=0.02)
    p.add(placed(beads(0.136, 0.0080, 12, 0.0), (0, -0.1055, top + 0.030), (HALF, 0, 0)), "iron", lift=0.16)
    parts = [p, g, slot("badge", (0, -0.0985, top + 0.030))]
    for s, name in ((-1, "wick_1"), (1, "wick_2")):
        parts.append(slot(name, sconce(p, s, 0.605, 1.520, 0.060, color="iron")))
    return finish(parts[:2], reach=0.16) + parts[2:]


# --- Buz aynası ---

def _crystal(p, at, long, r, turn, tilt=0.0, color="blue", lift=0.2):
    """Ucu sivri, altı yüzlü buz; turn 0 iken yukarı bakar, tilt öne eğer."""
    shape = facets(turned([(0, -0.02), (r * 0.80, 0.0), (r, long * 0.30), (r * 0.86, long * 0.72), (0, long)], 6, twist=0.0))
    p.add(placed(placed(shape, (0, 0, 0), (tilt, 0, 0)), at, (0, turn, 0)), color, "jewel", lift=lift)


def _snow(p, at, size, rot=0.0):
    p.add(placed(ball(size, (0, 0, 0), 14, 7), at, (0, rot, 0)), "white", "matte", lift=0.16)


def mirror_ice():
    """Buz sarayının aynası: gümüş çerçeveyi buz kristalleri sarmış, üstüne kar birikmiş."""
    p = Piece("mirror_ice", smooth=44)
    path = arched(1.30, 0.075, 1.98, 2.46, 12)
    p.add(swept(path, [(0, 0), (0, 0.034), (0.010, 0.046), (0.030, 0.050), (0.044, 0.066), (0.066, 0.070), (0.084, 0.058), (0.096, 0.046), (0.112, 0.046), (0.122, 0.052), (0.132, 0.034), (0.132, 0)]), "silver")
    p.add(pearls(inset(path, 0.104), 0.066, 0.0125, 0.049), "blue", "jewel", lift=0.30)
    g = pane(inset(path, 0.114))
    top = 2.470
    fan = ((0.0, 0.40, 0.050), (0.38, 0.34, 0.044), (-0.38, 0.34, 0.044), (0.74, 0.30, 0.040), (-0.74, 0.30, 0.040), (1.08, 0.25, 0.034), (-1.08, 0.25, 0.034), (1.42, 0.20, 0.028), (-1.42, 0.20, 0.028))
    for k, (a, long, r) in enumerate(fan):
        _crystal(p, (sin(a) * 0.075, -0.034 - 0.006 * (k % 3), top + cos(a) * 0.05), long, r, a, 0.06, ("blue", "teal", "blue_dark")[k % 3], (0.38, 0.30, 0.30)[k % 3])
    p.add(turned([(0.128, 0), (0.132, 0.018), (0.122, 0.034), (0.106, 0.036), (0.100, 0.026), (0, 0.026)], 28, (0, -0.066, top + 0.010), (HALF, 0, 0)), "silver", lift=0.03)
    p.add(placed(turned([(0.098, 0), (0.098, 0.004), (0, 0.004)], 24), (0, -0.091, top + 0.010), (HALF, 0, 0)), "blue_dark", "glaze", lift=0.10)
    for s in (1, -1):
        # Kemerin omzunda ve alt köşelerde kristal öbekleri
        for a, long, r, dx, dz in ((0.55, 0.22, 0.030, 0.520, 2.170), (0.95, 0.17, 0.024, 0.560, 2.110), (0.20, 0.15, 0.022, 0.470, 2.240), (1.30, 0.13, 0.020, 0.590, 2.050)):
            _crystal(p, (s * dx, -0.050, dz), long, r, s * a, 0.12, "blue" if a > 0.5 else "teal", 0.34)
        for a, long, r, dx, y in ((0.10, 0.34, 0.046, 0.600, 0.060), (0.62, 0.24, 0.036, 0.640, 0.075), (-0.42, 0.22, 0.034, 0.540, 0.095), (0.30, 0.17, 0.028, 0.585, 0.130), (-0.85, 0.15, 0.024, 0.470, 0.105)):
            _crystal(p, (s * dx, -y, 0.075), long, r, s * a, 0.16, ("teal", "blue", "blue_dark")[int(long * 100) % 3], 0.34)
        _snow(p, (s * 0.590, -0.080, 0.035), (0.165, 0.105, 0.070))
        _snow(p, (s * 0.420, -0.070, 0.022), (0.120, 0.075, 0.042))
        _snow(p, (s * 0.335, -0.058, 2.392), (0.115, 0.040, 0.026), s * 0.42)
        _snow(p, (s * 0.455, -0.054, 2.318), (0.075, 0.036, 0.022), s * 0.62)
    _snow(p, (0, -0.066, 0.075), (0.300, 0.050, 0.022))
    _snow(p, (0, -0.076, top + 0.140), (0.088, 0.034, 0.022))
    # Kemerin altından sarkan buzlar
    for x, long in ((-0.36, 0.070), (-0.29, 0.120), (-0.235, 0.060), (0.18, 0.055), (0.25, 0.100), (0.315, 0.140), (0.38, 0.065)):
        z = 2.46 - 0.128 - x * x * 1.02
        p.add(placed(turned([(0, 0), (0.0085, long * 0.45), (0.0150, long * 0.86), (0.0150, long), (0, long)], 7), (x, -0.036, z - long)), "blue", "jewel", lift=0.42)
    parts = [p, g, slot("badge", (0, -0.0965, top + 0.010))]
    for s, name in ((-1, "wick_1"), (1, "wick_2")):
        parts.append(slot(name, sconce(p, s, 0.590, 1.500, 0.070, color="silver")))
    return finish(parts[:2], reach=0.16) + parts[2:]


# --- Güldüren ayna ---

def _striped(p, path, profile, run, colors, finish_="glaze"):
    """Şeker gibi çizgili çerçeve: yolun her `run` kenarı sıradaki renktedir."""
    n, m = len(path), len(profile)
    loops = [inset(path, q) for q, _ in profile]
    verts = [Vector((loops[k][i][0], -profile[k][1], loops[k][i][1])) for i in range(n) for k in range(m)]
    for c, color in enumerate(colors):
        faces = [[i * m + k, j * m + k, j * m + (k + 1) % m, i * m + (k + 1) % m]
                 for i in range(n) if i // run % len(colors) == c for j in ((i + 1) % n,) for k in range(m)]
        used = sorted({i for f in faces for i in f})
        back = {i: k for k, i in enumerate(used)}
        p.add(([verts[i] for i in used], [[back[i] for i in f] for f in faces]), color, finish_, lift=0.10)


def _bell(p, at, r):
    p.add(orb((r, r, r), at, 12, 8), "gold", lift=0.10)
    p.add(placed(turned([(r * 1.02, -r * 0.10), (r * 1.12, 0), (r * 1.02, r * 0.10)] + [(r * 0.90, 0)], 14), at), "gold", lift=0.18)
    p.add(orb((r * 0.24, r * 0.10, r * 0.42), (at[0], at[1] - r * 0.95, at[2] - r * 0.38), 7, 4), "black", "matte")


def _round_feet(path, r, steps=6):
    """Kemerli yolun iki alt köşesini yuvarlar: kalın çerçeve köşede kendi üstüne binmesin."""
    (left, low), (right, _) = path[:2]
    turns = [HALF * k / steps for k in range(steps + 1)]
    return [(left + r - r * cos(a), low + r - r * sin(a)) for a in turns] + [(right - r + r * sin(a), low + r - r * cos(a)) for a in turns] + path[2:]


def mirror_fun():
    """Oyuncak şatonun lunapark aynası: dalgalı şeker çerçeve, çevresinde ampuller, tepesinde soytarı külahı. Eğri gösterir."""
    p = Piece("mirror_fun", smooth=50)
    n = 96
    base = arched(1.34, 0.110, 1.92, 2.44, 40)
    # Yolu eşit aralıklarla yeniden örnekle, sonra dalgalandır
    soft = _round_feet(base, 0.22)
    even = spread(soft, sum(hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(soft, soft[1:] + soft[:1])) / n, 0.0)
    points = [(x, z) for x, z, _ in even]
    ways = [a for _, _, a in even]
    m = len(points)
    path = [(x - cos(a + HALF) * 0.020 * cos(2 * pi * 12 * k / m), z - sin(a + HALF) * 0.020 * cos(2 * pi * 12 * k / m)) for k, ((x, z), a) in enumerate(zip(points, ways))]
    _striped(p, path, [(0, 0), (-0.006, 0.030), (0.004, 0.062), (0.030, 0.084), (0.064, 0.088), (0.096, 0.076), (0.116, 0.052), (0.124, 0.030), (0.124, 0)], 4, ("red", "white"))
    g = pane(inset(base, 0.095), bevel=0.006)  # dalgasızdır, kenarı çerçevenin altında kalır
    for x, z, a in spread(inset(path, 0.058), 0.215):
        p.add(placed(turned([(0.026, 0), (0.028, 0.008), (0.018, 0.014), (0, 0.014)], 10, rot=(HALF, 0, 0)), (x, -0.084, z)), "gold", lift=0.05)
        p.add(orb((0.021, 0.024, 0.021), (x, -0.108, z), 9, 6), "yellow", "flame", lift=0.35)
    for s, color in ((1, "teal"), (-1, "purple")):
        p.add(ball((0.120, 0.105, 0.105), (s * 0.520, -0.070, 0.100), 18, 10), color, "glaze", lift=0.06)
        p.add(ball((0.052, 0.046, 0.046), (s * 0.690, -0.085, 0.046), 12, 7), "yellow", "glaze", lift=0.06)
    # Soytarı külahı: üç boynuz, uçlarında çıngırak
    top = 2.440
    for way, color, high in ((-1, "purple", 0.0), (1, "teal", 0.0)):
        horn = [(way * 0.060, -0.050, top + 0.060), (way * 0.190, -0.056, top + 0.250), (way * 0.370, -0.062, top + 0.270), (way * 0.485, -0.066, top + 0.120)]
        p.add(wire(horn, [0.130, 0.108, 0.064, 0.020], 12, 6, squash=0.55), color, "matte", lift=0.08)
        _bell(p, (way * 0.500, -0.066, top + 0.085), 0.036)
    p.add(wire([(0, -0.052, top + 0.080), (0.012, -0.060, top + 0.270), (-0.020, -0.066, top + 0.420), (0.040, -0.070, top + 0.520)], [0.140, 0.100, 0.052, 0.018], 12, 6, squash=0.55), "yellow", "matte", lift=0.06)
    _bell(p, (0.058, -0.070, top + 0.552), 0.036)
    p.add(turned([(0.150, 0), (0.154, 0.018), (0.142, 0.036), (0.124, 0.038), (0.116, 0.026), (0, 0.026)], 28, (0, -0.078, top + 0.030), (HALF, 0, 0)), "gold", lift=0.03)
    p.add(placed(turned([(0.114, 0), (0.114, 0.004), (0, 0.004)], 24), (0, -0.103, top + 0.030), (HALF, 0, 0)), "pink", "glaze", lift=0.02)
    parts = [p, g, slot("badge", (0, -0.1085, top + 0.030)), slot("glow", (0, -0.42, 1.90))]
    return finish(parts[:2], reach=0.16) + parts[2:]


# --- Üsteki ekip aynası ---

INK, LIP = "white", "pink"
MARKER = 1.7         # kalemin ucu; ince çizgi uzaktan kaybolur


def _stroke(points, r=0.0042, closed=False, steps=4):
    """Camın yüzüne kalemle çekilmiş çizgi. points: (x, z)."""
    path = curve([(x, 0, z) for x, z in points], steps, closed)
    return tube([(q.x, -GLASS - 0.0052, q.z) for q in path], r * MARKER, 4, closed=closed)


def _king(x, z):
    """Taç ve kıvrık bıyık. z: yansıyan başın tepesi."""
    w = 0.092
    crown = [(-w, 0.020), (-w * 1.12, 0.125), (-w * 0.55, 0.070), (0, 0.150), (w * 0.55, 0.070), (w * 1.12, 0.125), (w, 0.020)]
    lines = [tube([(x + a, -GLASS - 0.0052, z + b) for a, b in crown], 0.0046 * MARKER, 4, closed=True), _stroke([(x - w * 0.98, z + 0.040), (x, z + 0.034), (x + w * 0.98, z + 0.040)])]
    lines += [orb((0.0125, 0.005, 0.0125), (x + a, -GLASS - 0.005, z + b), 8, 4) for a, b in ((-w * 1.12, 0.136), (0, 0.162), (w * 1.12, 0.136))]
    curl = []
    for s in (1, -1):
        curl.append(_stroke([(x + a * s, z - 0.068 + b) for a, b in ((0, -0.122), (0.026, -0.116), (0.052, -0.128), (0.078, -0.118), (0.084, -0.098), (0.070, -0.094), (0.066, -0.106))], 0.0062))
    return lines, curl


def _cat(x, z):
    """Kedi kulakları, bıyıkları ve burnu."""
    out = []
    for s in (1, -1):
        out.append(_stroke([(x + s * 0.082, z - 0.030), (x + s * 0.094, z + 0.062), (x + s * 0.030, z + 0.012)], steps=3))
        for k, (a, b) in enumerate(((0.020, 0.038), (-0.002, 0.000), (-0.026, -0.036))):
            out.append(_stroke([(x + s * 0.055, z - 0.120 + a * 0.4), (x + s * 0.105, z - 0.122 + a * 0.8), (x + s * 0.150, z - 0.122 + b * 0.9)], 0.0034, steps=2))
    nose = slab([(x - 0.013, z - 0.108), (x, z - 0.122), (x + 0.013, z - 0.108)], 0.004, (0, -GLASS - 0.004, 0))
    return out, [nose]


def _gnome(x, z):
    """Cücenin sivri külahı ve sakalı; yarım boydaki başa göre."""
    hat = [_stroke([(x - 0.058, z - 0.010), (x - 0.030, z + 0.050), (x + 0.014, z + 0.125), (x + 0.030, z + 0.050), (x + 0.058, z - 0.010)], steps=3),
           _stroke([(x - 0.070, z - 0.012), (x, z - 0.022), (x + 0.070, z - 0.012)], 0.0050)]
    beard = [_stroke([(x - 0.044, z - 0.055), (x - 0.036, z - 0.100), (x, z - 0.150), (x + 0.036, z - 0.100), (x + 0.044, z - 0.055)], steps=4)]
    beard += [_stroke([(x + a, z - 0.092), (x + a * 0.6, z - 0.122)], 0.0034, steps=2) for a in (-0.018, 0.004, 0.022)]
    return beard, hat + [orb((0.016, 0.005, 0.016), (x + 0.014, -GLASS - 0.005, z + 0.138), 8, 4)]


def _imp(x, z):
    """Devin boynuzları ve keçi sakalı."""
    out = []
    for s in (1, -1):
        out.append(_stroke([(x + s * 0.036, z - 0.004), (x + s * 0.060, z + 0.030), (x + s * 0.094, z + 0.052), (x + s * 0.088, z + 0.016), (x + s * 0.074, z - 0.018)], 0.0046, steps=3))
        out.append(_stroke([(x + s * 0.020, z - 0.082), (x + s * 0.052, z - 0.066)], 0.0060, steps=2))
    return [], out + [_stroke([(x - 0.018, z - 0.196), (x - 0.010, z - 0.232), (x, z - 0.250), (x + 0.010, z - 0.232), (x + 0.018, z - 0.196)], 0.0046)]


def _brow(p, at, wide, tilt=0.0):
    """Tepedeki soyguncu maskesi, üstünde yan yatmış taç."""
    x, y, z = at
    w = wide / 2
    half = [(0.0, 0.20), (0.30, 0.33), (0.72, 0.37), (1.02, 0.22), (0.96, -0.12), (0.68, -0.38), (0.34, -0.36), (0.0, -0.15)]
    line = [(a * w, b * w) for a, b in half] + [(-a * w, b * w) for a, b in half[-2:0:-1]]
    line = [(q.x, q.z) for q in curve([(a, 0, b) for a, b in line], 3, True)][::-1]
    turn = lambda shape: placed(shape, at, (0, tilt, 0))
    p.add(turn(swept(line, [(0.0, 0.0), (0.0, 0.030), (0.010, 0.042), (0.024, 0.036), (0.030, 0.020), (0.030, 0.0)])), "gold", lift=0.05)
    inner = inset(line, 0.024)
    n = len(inner)
    dome = [Vector((a * k, -h, b * k)) for k, h in ((1.0, 0.018), (0.80, 0.052), (0.45, 0.072)) for a, b in inner] + [Vector((0, -0.076, 0.0))]
    faces = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(2) for i in range(n)] + [[2 * n + i, 2 * n + (i + 1) % n, 3 * n] for i in range(n)]
    faces += [list(range(n))[::-1]]
    p.add(turn((dome, faces)), "black", "glaze", lift=0.10)
    for s in (1, -1):
        p.add(turn(ball((0.23 * w, 0.030, 0.145 * w), (s * 0.45 * w, -0.058, 0.03 * w), 16, 8, (0, s * 0.10, 0))), "white", "glaze", lift=0.12)
        p.add(turn(ball((0.085 * w, 0.020, 0.105 * w), (s * 0.36 * w, -0.080, 0.02 * w), 12, 6)), "black", "glaze")
        p.add(turn(orb((0.026 * w, 0.008, 0.030 * w), (s * 0.36 * w + 0.030 * w, -0.099, 0.065 * w), 7, 4)), "white", "glaze", lift=0.3)


def _little_crown(p, at, r, tilt):
    """Maskenin üstüne konmuş taç; yalnız önü görünür."""
    turn = lambda shape: placed(shape, at, (0.10, tilt, 0))
    p.add(turn(turned([(r * 0.90, 0), (r, 0.004), (r * 1.03, r * 0.30), (r * 0.93, r * 0.30)], 22, squash=(1, 0.55))), "gold")
    p.add(turn(turned([(r * 0.88, r * 0.10), (r * 0.94, r * 0.42, 0.06), (r * 0.80, r * 0.72, 0.14), (r * 0.40, r * 0.86, 0.14), (0, r * 0.84)], 20, squash=(1, 0.55), lobes=6)), "red", "matte", lift=0.05)
    for z in (0.0, r * 0.31):
        p.add(turn(ring(r * 1.03, r * 0.050, (0, 0, z), 26, tube_sides=6, squash=(1, 0.55))), "gold", lift=0.12)
    for k in range(9):
        a = 2 * pi * (k + 0.5) / 9 - HALF
        x, y = cos(a) * r * 1.0, sin(a) * r * 0.55
        tall = r * (0.62 if k % 2 else 0.78)
        p.add(turn(turned([(r * 0.20, r * 0.28), (r * 0.10, r * 0.50), (r * 0.04, tall)], 7, (x, y, 0), squash=(1, 0.45), rot=(0, 0, a + HALF))), "gold", lift=0.05)
        p.add(turn(orb(r * 0.085, (x, y, tall + r * 0.05), 8, 5)), "gold", lift=0.15)
        if sin(a) < 0.1:
            p.add(turn(ball((r * 0.085, r * 0.05, r * 0.085), (cos(a) * r * 1.02, sin(a) * r * 0.57, r * 0.155), 9, 6)), ("ruby", "sapphire", "emerald")[k % 3], "jewel", lift=0.06)


def _board(p, at, long, wide, turn, color, thick=0.030):
    """Uçları kırık, iki çivili tahta."""
    x, y, z = at
    a, b = long / 2, wide / 2
    line = [(-a, -b), (a - 0.02, -b), (a + 0.015, -b * 0.25), (a - 0.010, b * 0.20), (a + 0.005, b), (-a + 0.012, b), (-a - 0.012, b * 0.30), (-a + 0.008, -b * 0.20)]
    p.add(placed(slab(line, thick), at, (0, turn, 0)), color, "matte", lift=0.05)
    for s in (1, -1):
        for v in (1, -1):
            nail = placed(turned([(0.012, 0), (0.012, 0.004), (0.006, 0.008), (0, 0.008)], 8, (0, -thick / 2, 0), (HALF, 0, 0)), (s * (a - 0.055), 0, v * b * 0.45))
            p.add(placed(nail, at, (0, turn, 0)), "iron", lift=0.10)


def mirror_crew():
    """Üsteki koca ayna: bütün ekip yan yana sığar. Bir şatodan sökülmüş: köşesi tahtayla onarılmış, altına takoz konmuş.
    Üstündeki karalamalar yansıyan yüze tam oturur: hangi uzaklıkta durursan dur, yansıman camda yarı boyundadır."""
    p = Piece("mirror_crew", smooth=44)
    path = arched(2.50, 0.075, 2.62, 2.92, 16)
    p.add(swept(path, [(0, 0), (0, 0.036), (0.008, 0.046), (0.022, 0.046), (0.032, 0.062), (0.054, 0.082), (0.084, 0.086), (0.106, 0.070), (0.118, 0.052), (0.134, 0.048), (0.146, 0.056), (0.158, 0.050), (0.166, 0.034), (0.166, 0)]), "gold")
    p.add(pearls(inset(path, 0.126), 0.085, 0.0150, 0.052), "gold", lift=0.14)
    g = pane(inset(path, 0.146), bevel=0.032)
    for x, z, a in spread(inset(path, 0.070), 0.205, skip=lambda x, z: z > 2.55 or z < 0.30 or (x < 0 and z < 0.95)):
        p.add(placed(leaf(0.130, 0.068, 0.016, bend=-0.003), (x, -0.085, z - 0.045), (0, 0.18 if x > 0 else -0.18, 0)), "gold", lift=0.08)
    for x, z, a in spread(inset(path, 0.070), 0.205, skip=lambda x, z: z < 2.60 or abs(x) < 0.52):
        p.add(placed(leaf(0.130, 0.068, 0.016, bend=-0.003), (x + (0.055 if x > 0 else -0.055), -0.085, z - 0.012), (0, -1.38 if x > 0 else 1.38, 0)), "gold", lift=0.08)
    # Tepelik: soyguncu maskesi, tacı kaymış
    top = 2.930
    for s in (1, -1):
        scroll(p, (s * 0.500, -0.070, top + 0.010), 0.076, -s * 1.0, 0.0 if s > 0 else pi, [(s * 0.900, -0.052, top - 0.185), (s * 0.780, -0.064, top - 0.120), (s * 0.650, -0.070, top - 0.070)], 0.026)
        for a, long, dx in ((1.10, 0.30, 0.20), (1.55, 0.33, 0.24), (1.95, 0.25, 0.22)):
            p.add(placed(leaf(long, 0.100, 0.022, bend=0.014), (s * dx, -0.060, top - 0.010), (0, s * a, 0)), "gold", lift=0.05)
    _brow(p, (0, -0.066, top + 0.030), 0.60)
    _little_crown(p, (0.105, -0.075, top + 0.118), 0.105, 0.34)
    # Sağ alt köşe sağlam, sol alt kırık: iki tahtayla tutturulmuş
    acanthus(p, (1.165, -0.074, 0.155), -0.62, 0.30)
    _board(p, (-1.045, -0.098, 0.250), 0.70, 0.125, 0.86, "wood_light")
    _board(p, (-1.165, -0.128, 0.420), 0.62, 0.110, HALF - 0.06, "wood")
    # Takozlar
    for x, turn, color in ((-0.92, 0.08, "wood_dark"), (0.98, -0.06, "wood")):
        p.add(placed(loft([[Vector((sx * 0.13 * k, sy * 0.075 - 0.060, z)) for sx, sy in ((-1, 1), (1, 1), (1, -1), (-1, -1))] for z, k in ((0.0, 0.97), (0.008, 1.0), (0.066, 1.0), (0.074, 0.97))]), (x, 0, 0), (0, 0, turn)), color, "matte", lift=0.08)
    # Köşeye sıkıştırılmış iki resim ve öpücük
    for x, z, turn, face, hat in ((0.955, 0.395, 0.16, "skin", "teal"), (0.870, 0.300, -0.22, "skin", "red")):
        flat = lambda shape, out: placed(placed(shape, (0, -out, 0)), (x, -GLASS - 0.012 - (0.006 if turn < 0 else 0.0), z), (0, turn, 0))
        p.add(flat(box((0.150, 0.004, 0.180), (0, 0, 0), 0), 0.0), "cream", "matte", lift=0.20)
        p.add(flat(box((0.126, 0.003, 0.126), (0, 0, 0.016), 0), 0.002), "blue", "matte", lift=0.10)
        p.add(flat(slab([(cos(2 * pi * k / 12) * 0.036, sin(2 * pi * k / 12) * 0.040) for k in range(12)], 0.003, (0, 0, 0.008)), 0.004), face, "matte", lift=0.10)
        p.add(flat(box((0.074, 0.003, 0.018), (0, 0, 0.014), 0), 0.0056), "black", "matte")
        p.add(flat(slab([(-0.040, 0.026), (0.040, 0.026), (0.034, 0.052), (0, 0.064), (-0.034, 0.052)], 0.003), 0.0056), hat, "matte", lift=0.08)
        for s in (1, -1):
            p.add(flat(orb((0.0085, 0.002, 0.0070), (s * 0.017, 0, 0.014), 7, 3), 0.0074), "white", "matte", lift=0.2)
    # Kalemle karalanmış yüzler: (yer, yansıyan başın tepesi)
    for draw, x, z, colors in ((_king, -0.66, 1.715, ("yellow", LIP)), (_cat, 0.70, 0.865, (INK, LIP)), (_gnome, -0.42, 0.372, (INK, "red")), (_imp, 0.62, 2.505, (INK, LIP))):
        for shapes_, color in zip(draw(x, z), colors):
            if shapes_:
                p.add(joined(shapes_), color, "matte", lift=0.16)
    return finish([p, g], reach=0.16)


def loft_box(x, wide, deep, z0, z1):
    """Pençenin üstündeki yastık; arkası çerçeveninkiyle aynı düzlemde değildir."""
    return loft([[Vector((x + sx * wide / 2 * k, y, z)) for sx, y in ((-1, 0.004), (1, 0.004), (1, -deep * k), (-1, -deep * k))] for z, k in ((z0, 0.92), (z0 + 0.012, 1.0), (z1 - 0.02, 0.96), (z1, 0.80))])


CATALOG = {"decor": {"mirror_gilded": mirror_gilded, "mirror_carved": mirror_carved, "mirror_ice": mirror_ice, "mirror_fun": mirror_fun},
           "hideout": {"mirror_crew": mirror_crew}}
