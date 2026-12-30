"""Bazı şatoların kapısını açan özel eşyalar (docs/us.md, bölüm 4). Adları core/hideout_catalog.gd içindekilerdir.

Hep en yüksekte dururlar ve aşağıdan tanınmaları gerekir: resimleri dik durur, kenarları kalın, renkleri parlaktır.
"""
from math import cos, pi, sin

from gilding import (HALF, Piece, Vector, ball, box, cabochon, curve, cylinder, finish, joined, leaf, melted, moulding, orb, placed, ring,
                     slab, spiral, tube, turned, wire)
from shapes import loft

# (en, boy, derinlik) m
SIZE = {
    "invitation": (0.462, 0.431, 0.210), "pirate_map": (0.478, 0.422, 0.091),
    "dragon_key_1": (0.403, 0.441, 0.136), "dragon_key_2": (0.403, 0.430, 0.246), "dragon_key_3": (0.403, 0.366, 0.092),
}


def made(p, **how):
    return finish([p], SIZE[p.name], **how)


def invitation():
    """Portreler Köşkü'nün mühürlü davetiyesi: süslü altın ayağın üstünde dik duran zarf."""
    p = Piece("invitation", smooth=38)
    w, h, low, y = 0.216, 0.150, 0.118, 0.0  # zarfın yarı eni, yarı boyu, alt kenarı
    mid = low + h
    # Ayak: kıvrılan iki ön bacak, arkada destek
    for s in (1, -1):
        p.add(wire([(s * 0.070, 0.004, low - 0.010), (s * 0.118, -0.006, low - 0.016), (s * 0.140, -0.040, 0.066), (s * 0.150, -0.078, 0.026), (s * 0.168, -0.098, 0.012)], [0.007, 0.009, 0.0085, 0.009, 0.011], 8, 4), "gold")
        p.add(wire(spiral((s * 0.170, -0.086, 0.026), -HALF, s, 0.016, 0.004, 1.0, 8), [0.0085, 0.007, 0.005], 6, 1), "gold")
        p.add(wire([(s * 0.128, 0.020, low - 0.008), (s * 0.128, -0.026, low - 0.012), (s * 0.128, -0.036, low + 0.006), (s * 0.128, -0.033, low + 0.026)], [0.008, 0.009, 0.008, 0.004], 7, 3), "gold", lift=0.05)
        p.add(wire(spiral((s * 0.052, 0.000, low - 0.024), HALF, -s, 0.020, 0.005, 1.1, 9), [0.0065, 0.0055, 0.004], 6, 1), "gold")
        p.add(orb(0.0075, (s * 0.128, -0.036, low + 0.027), 7, 5), "gold", lift=0.14)
    p.add(wire([(0, 0.018, mid + 0.020), (0, 0.034, low), (0, 0.066, 0.050), (0, 0.092, 0.010)], [0.006, 0.010, 0.009, 0.011], 8, 4), "gold")
    p.add(orb((0.013, 0.013, 0.010), (0, 0.092, 0.010), 8, 5), "gold")
    p.add(tube([(-0.140, 0.004, low - 0.010), (0, 0.014, low - 0.014), (0.140, 0.004, low - 0.010)], 0.0080, 7), "gold")
    cabochon(p, "ruby", 0.0110, (0, -0.002, low - 0.016), (HALF, 0, 0))
    # Zarf: dört kapağı birbirinin üstüne katlanır
    p.add(box((2 * w, 0.020, 2 * h), (0, y + 0.004, mid), 0.004), "cream", "matte", lift=0.05)

    def flap(points, out, color, lift, thick=0.006):
        p.add(slab(points, thick, (0, y - 0.006 - out, 0)), color, "matte", lift=lift)

    e = 0.004
    for s in (1, -1):
        side = curve([(s * (w - e), 0, low + 2 * h - e), (s * 0.070, 0, mid + 0.022), (s * 0.022, 0, mid - 0.012), (s * 0.070, 0, mid - 0.044), (s * (w - e), 0, low + e)], 3)
        flap([(v.x, v.z) for v in side][::s], 0.003, "cream", 0.10)
    under = curve([(-w + e, 0, low + e), (-0.080, 0, mid - 0.050), (0, 0, mid - 0.010), (0.080, 0, mid - 0.050), (w - e, 0, low + e)], 3)
    flap([(v.x, v.z) for v in under][::-1], 0.008, "cream", 0.14)
    over = curve([(-w + e, 0, low + 2 * h - e), (-0.100, 0, mid + 0.052), (0, 0, mid - 0.040), (0.100, 0, mid + 0.052), (w - e, 0, low + 2 * h - e)], 4)
    flap([(v.x, v.z) for v in over], 0.013, "cream", 0.34)
    p.add(tube([v * 1.0 + Vector((0, y - 0.0225, 0)) for v in over], 0.0036, 5), "gold", lift=0.10)  # yaldızlı kenarlar
    p.add(tube([Vector((v.x * 0.86, y - 0.0220, low + 2 * h - e - (low + 2 * h - e - v.z) * 0.80)) for v in over], 0.0018, 4), "gold", lift=0.05)
    p.add(tube([v + Vector((0, y - 0.0170, 0)) for v in under], 0.0026, 5), "gold_dark", lift=0.12)
    p.add(placed(moulding(2 * w + 0.018, 2 * h + 0.018, [(0, -0.014), (0, 0.008), (0.004, 0.0125), (0.010, 0.0120), (0.013, 0.007), (0.013, -0.014)]), (0, y - 0.004, low - 0.009)), "gold")
    for sx in (1, -1):
        for sz in (1, -1):  # köşebentler
            at = Vector((sx * (w - 0.002), y - 0.014, mid + sz * (h - 0.002)))
            p.add(orb(0.0085, at + Vector((sx * 0.004, -0.004, sz * 0.004)), 8, 5), "gold", lift=0.14)
            if sz < 0:
                p.add(wire(spiral(at + Vector((-sx * 0.036, -0.002, sz * -0.024)), -sz * HALF, sx * sz, 0.017, 0.004, 1.1, 8), [0.0040, 0.0036, 0.0026], 5, 1), "gold", lift=0.05)
                p.add(placed(leaf(0.044, 0.017, 0.006), at + Vector((-sx * 0.012, -0.002, sz * -0.010)), (0, -sx * 0.80, 0)), "gold", lift=0.08)
    # Mühür: akmış mum, üstünde taç, altında kurdeleler
    x, z = 0.0, mid - 0.030
    for s in (1, -1):
        path = curve([(s * 0.012, y - 0.028, z - 0.030), (s * 0.030, y - 0.032, z - 0.070), (s * 0.040, y - 0.028, z - 0.104), (s * 0.058, y - 0.034, z - 0.140)], 4)
        verts = [q + Vector((k * 0.0170, t, 0)) for q in path for k, t in ((-1, 0), (0, -0.002), (1, 0), (0, 0.003))]
        n = len(path)
        verts[-4:] = [verts[-4] + Vector((0, 0, -0.012)), verts[-3] + Vector((0, 0, 0.012)), verts[-2] + Vector((0, 0, -0.012)), verts[-1] + Vector((0, 0, 0.012))]
        p.add((verts, [[4 * i + k, 4 * i + (k + 1) % 4, 4 * i + 4 + (k + 1) % 4, 4 * i + 4 + k] for i in range(n - 1) for k in range(4)] + [[4 * n - 4, 4 * n - 3, 4 * n - 2, 4 * n - 1]]), "red", "matte", lift=0.02)
    seal = Vector((x, y - 0.030, z))
    blob = lambda a, r, q, k: (r * (1 + (0.085 * sin(3 * a + 0.6) + 0.055 * sin(5 * a + 2.0)) * (1 if k < 4 else 0)), q)
    p.add(placed(turned([(0.060, 0), (0.0690, 0.004), (0.0680, 0.011), (0.0580, 0.0155), (0.0520, 0.0130), (0.0490, 0.0095), (0, 0.0095)], 26, wave=blob), seal, (HALF, 0, 0)), "red", "glaze", lift=-0.04)
    crown = [(-0.030, -0.022), (0.030, -0.022), (0.036, 0.020), (0.018, 0.002), (0.0, 0.030), (-0.018, 0.002), (-0.036, 0.020)]
    p.add(slab([(x + a, z + b) for a, b in crown], 0.010, (0, seal.y - 0.0120, 0)), "gold", lift=0.08)
    p.add(joined([orb(0.0068, (x + a, seal.y - 0.0150, z + b), 7, 5) for a, b in ((-0.036, 0.023), (0.0, 0.033), (0.036, 0.023))]), "gold", lift=0.16)
    p.add(box((0.062, 0.013, 0.008), (x, seal.y - 0.0130, z - 0.021), 0.002), "gold", lift=0.14)
    return made(p, reach=0.05)


def pirate_map():
    """İki rulosunun arasında gerilmiş korsan haritası."""
    p = Piece("pirate_map", smooth=40)
    y, half, low, high = 0.004, 0.176, 0.058, 0.364
    for s in (1, -1):  # rulolar: sarılı kâğıt, tahta mil, altın başlık
        x = s * 0.197
        roll = [(cos(a) * r, sin(a) * r) for a, r in ((s * 2 * pi * 1.6 * k / 26, 0.0335 - 0.010 * k / 26) for k in range(27))]
        rows = [low - 0.012, low - 0.004, high + 0.004, high + 0.012]
        verts = [Vector((x + u * k, y + v * k, z)) for z, k in zip(rows, (0.94, 1.0, 1.0, 0.94)) for u, v in roll]
        n = len(roll)
        p.add((verts, [[r * n + i, r * n + i + 1, (r + 1) * n + i + 1, (r + 1) * n + i] for r in range(3) for i in range(n - 1)]), "cream", "matte", lift=0.06)
        p.add(cylinder(0.0225, high - low + 0.016, (x, y, low - 0.008), 12), "cream", "matte", lift=-0.16)
        for z, up in ((low - 0.010, pi), (high + 0.010, 0)):
            p.add(turned([(0.030, -0.004), (0.0400, 0.000), (0.0415, 0.008), (0.0340, 0.014), (0.0200, 0.017)], 16, (x, y, z), (up, 0, 0)), "wood_dark", "matte", lift=0.14)
            p.add(turned([(0.0180, 0.012), (0.0215, 0.018), (0.0130, 0.024), (0.0190, 0.031), (0.0165, 0.040), (0, 0.048)], 14, (x, y, z), (up, 0, 0)), "gold")
        p.add(ring(0.0355, 0.0040, (x, y, 0.110 if s > 0 else 0.318), 16, tube_sides=5), "gold", lift=0.05)
    # Harita: hafif dalgalı, kenarı yırtık
    cols, rows = 14, 5
    torn = lambda i, side: 0.0045 * sin(i * 2.4 + side * 1.7) + 0.003 * sin(i * 5.1 + side) - (0.014 if (i, side) in ((4, 1), (9, 0)) else 0)
    spot = lambda i, k: Vector((half * (2 * i / cols - 1), y - 0.014 - 0.009 * sin(pi * i / cols) - 0.004 * sin(3 * pi * i / cols + k * 0.5), low + (high - low) * k / rows + (torn(i, 1) if k == rows else -torn(i, 0) if k == 0 else 0)))
    grid = [spot(i, k) for k in range(rows + 1) for i in range(cols + 1)]
    quads = [[k * (cols + 1) + i, k * (cols + 1) + i + 1, (k + 1) * (cols + 1) + i + 1, (k + 1) * (cols + 1) + i] for k in range(rows) for i in range(cols)]
    p.draw((grid, quads), "island", lambda v, f: ((v.x / half + 1) / 2, (v.z - low) / (high - low)))
    p.sided |= set(range(len(p.faces) - len(quads), len(p.faces)))
    p.add(([v + Vector((0, 0.004, 0)) for v in grid], [q[::-1] for q in quads]), "cream", "matte", lift=-0.10)
    p.sided |= set(range(len(p.faces) - len(quads), len(p.faces)))
    for k, side in ((rows, 1), (0, 0)):  # kâğıdın kalınlığı
        edge = grid[k * (cols + 1):(k + 1) * (cols + 1)]
        p.add(tube([v + Vector((0, 0.002, 0)) for v in edge], 0.0034, 5), "leather", "matte", lift=0.10)
    # Sol ruloda kırmızı kurdele, mum mühür
    x, z = -0.197, 0.205
    p.add(turned([(0.0345, -0.013), (0.0365, -0.012), (0.0365, 0.012), (0.0345, 0.013)], 16, (x, y, z)), "red", "matte", lift=0.02)
    for s in (1, -1):
        p.add(slab([(x, z), (x + s * 0.020, z - 0.074), (x + s * 0.008, z - 0.064), (x + s * 0.001, z - 0.078)][::s], 0.0050, (0, y - 0.0385 - 0.003 * (s > 0), 0)), "red", "matte", lift=-0.06 * (s > 0))
    p.add(placed(turned([(0.0170, 0), (0.0185, 0.003), (0.0150, 0.007), (0.0125, 0.0055), (0, 0.0055)], 14, wave=lambda a, r, q, k: (r * (1 + 0.07 * sin(4 * a)), q)), (x, y - 0.0400, z), (HALF, 0, 0)), "red_dark", "glaze", lift=0.08)
    p.add(placed(orb((0.0070, 0.0070, 0.0030), (0, 0, 0.0055), 8, 4), (x, y - 0.0400, z), (HALF, 0, 0)), "gold", lift=0.12)
    return made(p, reach=0.05)


# --- Ejderha anahtarı: PITCH arayla yan yana konunca tek anahtar olur ---

PITCH = 0.36                     # iki parçanın ortasının arası
AXIS, SHAFT = 0.140, 0.032       # sapın yerden yüksekliği ve yarıçapı
JAG = (0.9, -0.5, 0.6, -1.0, 0.4, -0.3, 1.0, -0.8, 0.2, -0.6)
BITE = 0.018                     # kırığın dişleri
EDGE = PITCH / 2 + BITE + 0.0035  # her parça ortasından iki yana bu kadar uzanır


def _shaft(p, x0, x1, r0=SHAFT, r1=SHAFT):
    """Yatay sap. x0 ya da x1 parçanın kenarıysa (±PITCH/2) orası kırıktır; kırıklar birbirine tam oturur."""
    n = len(JAG)

    def end(x, r, push=0.0):
        broken = abs(abs(x) - PITCH / 2) < 1e-6
        return [Vector((x + push + (JAG[k] * BITE if broken else 0), cos(2 * pi * k / n) * r, AXIS + sin(2 * pi * k / n) * r)) for k in range(n)]

    p.add(loft([end(x0, r0), end(x1, r1)]), "gold")
    for x, r, s in ((x0, r0, -1), (x1, r1, 1)):
        if abs(abs(x) - PITCH / 2) < 1e-6:  # kırığın içi hâlâ sıcak
            p.add(loft([end(x, r * 0.78, -s * 0.012), end(x, r * 0.78, s * 0.0035)]), "flame", "flame", lift=-0.34)
            # Kırığa kadar gelen burgulu tel
            turns, m = 1.5, 22
            far = x - s * (BITE + 0.040)
            p.add(tube([(far + s * 0.034 * i / m, cos(2 * pi * turns * i / m) * (r + 0.001), AXIS + sin(2 * pi * turns * i / m) * (r + 0.001)) for i in range(m + 1)], 0.0032, 4), "gold", lift=0.16)


def _collar(p, x, r, wide=0.020, stones=0):
    """Sapın bileziği; çevresinde taşları olabilir."""
    rows = [(r * 0.80, -wide * 0.62), (r * 0.98, -wide * 0.50), (r * 1.02, -wide * 0.24), (r * 0.94, -wide * 0.10), (r * 0.94, wide * 0.10), (r * 1.02, wide * 0.24), (r * 0.98, wide * 0.50), (r * 0.80, wide * 0.62)]
    p.add(turned(rows, 18, (x, 0, AXIS), (0, HALF, 0)), "gold", lift=0.05)
    for i in range(stones):
        a = 2 * pi * (i + 0.25) / stones
        p.add(orb((0.0062, 0.0062, 0.0062), (x, cos(a) * r * 0.97, AXIS + sin(a) * r * 0.97), 6, 4), ("ruby", "emerald")[i % 2], "jewel", lift=0.10)


def _spine(p, root, tip, wide, back=(0, 0, 0)):
    """Kökü geniş, ucu geriye kıvrık diken."""
    root, tip = Vector(root), Vector(tip)
    mid = root.lerp(tip, 0.55) - Vector(back) * 0.5
    p.add(wire([root, mid, tip], [wide, wide * 0.62, wide * 0.06], 6, 3, squash=0.55), "red", "glaze", lift=0.04)


def _inset(outline, d):
    """Saat yönünün tersine çizilmiş şeklin kenarından d kadar içerideki çizgi."""
    out = []
    for i, q in enumerate(outline):
        a, b, c = (Vector((*outline[(i + k) % len(outline)], 0)) for k in (-1, 0, 1))
        m, n = (Vector((-w.y, w.x, 0)) for w in ((b - a).normalized(), (c - b).normalized()))
        way = (m + n).normalized()
        out.append(tuple((b + way * d / max(way.dot(m), 0.3))[:2]))
    return out


def dragon_key_1():
    """Anahtarın halkası: sırtı dikenli ejderha, başı yukarıda."""
    p = Piece("dragon_key_1", smooth=60)
    cx, big, thick = 0.170 - EDGE, 0.108, 0.032
    # Halka gövde: kuyruktan boyna kalınlaşır, pullarla kaplı
    around = [2 * pi * k / 30 for k in range(30)]
    p.add(tube([(cx + cos(a) * big, 0, AXIS + sin(a) * big) for a in around], thick, 10, closed=True), "gold")
    for k in range(22):
        a = 2 * pi * (k + 0.5) / 22
        if 0.12 < a / pi < 0.62:
            continue
        out = Vector((cos(a), 0, sin(a)))
        for s in (1, -1):  # iki yanda sırayla mine pul
            at = Vector((cx, 0, AXIS)) + out * (big + 0.004) + Vector((0, s * (thick - 0.0015), 0))
            scale = leaf(0.034, 0.030, 0.008, bend=0.003, ribs=3)
            p.add(placed(scale, at + Vector((sin(a), 0, -cos(a))) * -0.016, (0 if s < 0 else pi, (HALF * 0 + a if s < 0 else -a) * -1 + (0 if s < 0 else 0), 0)), ("red", "red_dark")[k % 2], "glaze", lift=0.08)
    for k in range(9):  # dışa bakan dikenler
        a = pi * (0.90 + 0.085 * k)
        size = 0.034 - 0.0020 * k
        if AXIS + sin(a) * (big + thick + size) < 0.006:
            size = (AXIS - 0.006) / -sin(a) - big - thick
        if size > 0.006:
            out = Vector((cos(a), 0, sin(a)))
            side = Vector((-out.z, 0, out.x))
            base = Vector((cx, 0, AXIS)) + out * (big + thick - 0.008)
            _spine(p, base, base + out * (size + 0.008) - side * 0.010, 0.015, -side * 0.006)
    p.add(tube([(cx + cos(a) * (big - thick * 0.96), 0, AXIS + sin(a) * (big - thick * 0.96)) for a in around], 0.0040, 5, closed=True), "gold", lift=0.18)
    _shaft(p, 0.090, PITCH / 2)
    p.add(turned([(0.030, -0.030), (0.048, -0.016), (0.044, 0.004), (0.034, 0.012)], 18, (0.104, 0, AXIS), (0, HALF, 0)), "gold")
    _collar(p, 0.124, 0.047, 0.024, 8)
    # Baş ve boyun tek parça erimiş gövde
    hx, hz = -0.056, 0.306
    blobs = [tube([(cx + 0.088, 0, AXIS + 0.070), (cx + 0.074, 0, AXIS + 0.112), (hx + 0.036, 0, hz - 0.020), (hx + 0.006, 0, hz + 0.004)], [0.030, 0.034, 0.035, 0.036], 14),
             ball((0.050, 0.038, 0.036), (hx + 0.004, 0, hz + 0.012), 16, 10), ball((0.060, 0.026, 0.019), (hx - 0.062, 0, hz + 0.004), 14, 8), ball((0.022, 0.025, 0.017), (hx - 0.104, 0, hz + 0.007), 12, 8)]
    for s in (1, -1):
        blobs += [ball((0.026, 0.014, 0.010), (hx - 0.022, s * 0.026, hz + 0.036), 10, 6, (0, 0.30, s * -0.2)), ball((0.012, 0.010, 0.010), (hx - 0.112, s * 0.013, hz + 0.017), 10, 6), ball((0.026, 0.016, 0.018), (hx + 0.012, s * 0.030, hz - 0.012), 10, 6)]
    p.add(melted(blobs, 0.0048, 900, 3), "gold")
    jaw = [tube([(hx + 0.022, 0, hz - 0.024), (hx - 0.030, 0, hz - 0.042), (hx - 0.080, 0, hz - 0.054)], [0.024, 0.021, 0.014], 12), ball((0.016, 0.014, 0.010), (hx - 0.088, 0, hz - 0.052), 10, 6)]
    p.add(melted(jaw, 0.0045, 300, 3), "gold", lift=-0.02)
    p.add(wire([(hx + 0.004, 0, hz - 0.018), (hx - 0.034, 0, hz - 0.026), (hx - 0.066, 0, hz - 0.036)], [0.018, 0.017, 0.010], 8, 2, squash=0.6), "red_dark", "matte", lift=-0.05)
    p.add(wire([(hx - 0.030, 0, hz - 0.024), (hx - 0.072, 0, hz - 0.032), (hx - 0.106, 0, hz - 0.030), (hx - 0.124, 0, hz - 0.014)], [0.010, 0.009, 0.007, 0.002], 7, 3, squash=0.5), "red", "glaze", lift=0.12)  # dil
    for s in (1, -1):
        for x, top, size in ((-0.112, -0.002, 0.022), (-0.088, -0.008, 0.015), (-0.066, -0.010, 0.012), (-0.046, -0.012, 0.010)):
            p.add(placed(turned([(0.0056, -0.004), (0.0040, size * 0.5), (0, size)], 6), (hx + x, s * 0.017, hz + top), (pi, 0, 0)), "white", "glaze", lift=0.12)
        for x, low, size in ((-0.086, -0.048, 0.017), (-0.064, -0.040, 0.012)):
            p.add(placed(turned([(0.0050, -0.004), (0.0036, size * 0.5), (0, size)], 6), (hx + x, s * 0.0125, hz + low)), "white", "glaze", lift=0.12)
        eye = Vector((hx - 0.020, s * 0.0335, hz + 0.018))
        p.add(ball((0.0165, 0.0085, 0.0140), eye, 12, 7, (0, 0.18, s * -0.15)), "yellow", "flame", lift=0.10)
        p.add(ball((0.0044, 0.0040, 0.0125), eye + Vector((-0.002, s * 0.0070, 0)), 7, 5), "black", "matte", lift=-0.2)
        p.add(wire([(hx + 0.012, s * 0.034, hz + 0.030), (hx - 0.016, s * 0.039, hz + 0.036), (hx - 0.044, s * 0.030, hz + 0.024)], [0.0045, 0.0085, 0.0040], 7, 3), "red", "glaze", lift=0.05)  # kaş
        horn = curve([(hx + 0.014, s * 0.020, hz + 0.034), (hx + 0.046, s * 0.036, hz + 0.060), (hx + 0.090, s * 0.052, hz + 0.078), (hx + 0.126, s * 0.058, hz + 0.135)], 5)
        grow = [0.0145 * (1 - i / (len(horn) - 1)) ** 0.8 * (1 + 0.10 * (i % 2)) + 0.0010 for i in range(len(horn))]
        p.add(tube(horn, grow, 8), "cream", "glaze", lift=0.06)
        p.add(ring(0.0145, 0.0034, tuple(horn[1]), 12, (0, 0.85, 0), 5), "gold", lift=0.12)
        for k, (turn, long) in enumerate(((0.75, 0.048), (1.35, 0.056), (1.95, 0.046))):  # yelpaze kulak
            root = Vector((hx + 0.024, s * 0.032, hz + 0.004))
            p.add(placed(leaf(long, 0.026, 0.006, bend=0.004), root, (s * -0.52, turn, 0)), "red", "glaze", lift=0.02 + 0.04 * (k % 2))
            tip = root + Vector((sin(turn) * long * 0.92, s * 0.020 * abs(cos(turn)) + s * 0.010, cos(turn) * long * 0.92))
            p.add(tube([root, root.lerp(tip, 0.5) + Vector((0, s * 0.004, 0)), tip], [0.0042, 0.0032, 0.0012], 5), "gold", lift=0.12)
    for k in range(4):  # ense dikenleri
        t = k / 3
        root = Vector((hx + 0.034 + 0.044 * t, 0, hz + 0.026 - 0.052 * t))
        _spine(p, root, root + Vector((0.030, 0, 0.014 - 0.012 * t)), 0.012, (0, 0, -0.006))
    return made(p, reach=0.05)


def dragon_key_2():
    """Anahtarın sapı: kanatları açık, dört pençesinin üstünde duran gövde."""
    p = Piece("dragon_key_2", smooth=60)
    _shaft(p, -PITCH / 2, PITCH / 2)
    blobs = [tube([(-0.112, 0, AXIS), (-0.070, 0, AXIS - 0.004), (-0.012, 0, AXIS - 0.006), (0.050, 0, AXIS), (0.106, 0, AXIS)], [0.034, 0.052, 0.058, 0.050, 0.034], 16)]
    for s in (1, -1):
        for x in (-0.062, 0.060):
            blobs += [ball((0.034, 0.024, 0.040), (x + 0.004, s * 0.036, AXIS - 0.026), 12, 8), tube([(x + 0.012, s * 0.044, AXIS - 0.044), (x + 0.024, s * 0.050, 0.058), (x + 0.006, s * 0.052, 0.020)], [0.021, 0.014, 0.0125], 10),
                      ball((0.024, 0.020, 0.012), (x - 0.004, s * 0.052, 0.013), 10, 6)]
        blobs += [ball((0.026, 0.020, 0.026), (-0.052, s * 0.034, AXIS + 0.026), 10, 7)]
    p.add(melted(blobs, 0.0062, 1500, 3), "gold")
    for x, r in ((-0.128, 0.045), (0.122, 0.045)):
        _collar(p, x, r, 0.024, 8)
    for k in range(6):  # karın plakaları
        x = -0.074 + 0.029 * k
        p.add(placed(wire([(0, -0.030, 0.010), (0, -0.018, -0.004), (0, 0, -0.009), (0, 0.018, -0.004), (0, 0.030, 0.010)], [0.004, 0.008, 0.009, 0.008, 0.004], 6, 2), (x, 0, AXIS - 0.050 + 0.10 * abs(x + 0.01) ** 1.5)), "cream", "glaze", lift=0.02)
    for k in range(6):  # sırt dikenleri
        x, z = -0.092 + 0.036 * k, AXIS + 0.044 - 0.0016 * (k - 2) ** 2
        _spine(p, (x, 0, z), (x + 0.024, 0, z + 0.036 - 0.003 * abs(k - 2)), 0.015, (0.004, 0, -0.006))
    for s in (1, -1):
        for row, z in enumerate((0.020, 0.000, -0.020)):  # yan pullar
            for k in range(4):
                x = -0.052 + 0.028 * k + 0.014 * (row % 2)
                r = 0.0575 - 0.10 * abs(x + 0.01) ** 1.5
                y = (max(r * r - z * z, 0)) ** 0.5
                p.add(placed(orb((0.0125, 0.0045, 0.0105), (0, 0, 0), 7, 4), (x, s * y, AXIS + z - 0.004), (-s * z / r, 0, 0)), ("red", "red_dark")[(k + row) % 2], "glaze", lift=0.08)
        # Kanat: altın kemikler arasında gergin zar
        root, wrist = Vector((-0.050, 0, 0.0)), Vector((-0.092, 0, 0.150))
        tips = [Vector(q) for q in ((-0.036, 0, 0.274), (0.066, 0, 0.254), (0.142, 0, 0.186), (0.152, 0, 0.092))]
        wing = lambda shape: placed(shape, (0.004, s * 0.034, AXIS + 0.030), (-s * 0.32, 0, 0))
        bend = lambda q: Vector((q.x, -s * 0.10 * max(q.x + 0.05, 0) ** 1.6, q.z))  # zar dışa doğru şişer
        edge = [wrist, tips[0], Vector((0.012, 0, 0.222)), tips[1], Vector((0.082, 0, 0.176)), tips[2], Vector((0.112, 0, 0.122)), tips[3], Vector((0.078, 0, 0.046)), Vector((0.052, 0, 0.004))]
        fan, m = [], 4  # bilekten kenara doğru üçgen örgü
        for q in edge[1:]:
            fan.append([bend(wrist.lerp(q, t / m)) + Vector((0, s * 0.004 * sin(pi * t / m), 0)) for t in range(1, m + 1)])
        fan.append([bend(wrist.lerp(root, t / m)) for t in range(1, m + 1)])
        verts, faces = [bend(wrist)] + [v for ray in fan for v in ray], []
        for i in range(len(fan) - 1):
            a, b = 1 + i * m, 1 + (i + 1) * m
            faces.append([0, a, b])
            faces += [[a + t, a + t + 1, b + t + 1, b + t] for t in range(m - 1)]
        thick = Vector((0, s * 0.0030, 0))
        count = len(verts)
        rim = [0] + [1 + t for t in range(m)] + [1 + i * m + m - 1 for i in range(1, len(fan))] + [1 + (len(fan) - 1) * m + t for t in range(m - 2, -1, -1)]
        shell = [v + thick for v in verts] + [v - thick for v in verts]
        skin = faces + [[i + count for i in f[::-1]] for f in faces] + [[rim[i], rim[(i + 1) % len(rim)], rim[(i + 1) % len(rim)] + count, rim[i] + count] for i in range(len(rim))]
        p.add(wing((shell, skin)), "red", "glaze", lift=0.06)
        p.add(wing(wire([root, (root + wrist) / 2 + Vector((-0.014, 0, 0.002)), wrist], [0.016, 0.0125, 0.0115], 8, 4)), "gold")
        p.add(wing(orb(0.0145, tuple(wrist), 9, 6)), "gold", lift=0.06)
        p.add(wing(wire([wrist, wrist + Vector((-0.012, 0, 0.018)), wrist + Vector((-0.030, 0, 0.026))], [0.0085, 0.0060, 0.0008], 6, 3)), "white", "glaze", lift=0.10)
        for tip in tips:
            path = [bend(wrist.lerp(tip, t / 5) + Vector((0, 0, 0.012 * sin(pi * t / 5)))) for t in range(6)]
            for side in (1, -1):
                p.add(wing(tube([q + thick * 0.9 * side for q in path], [0.0088, 0.0074, 0.0062, 0.0050, 0.0040, 0.0022], 6)), "gold", lift=0.05)
        # Pençeler
        for x in (-0.062, 0.060):
            for k in (-1, 0, 1):
                p.add(wire([(x - 0.016, s * 0.052 + k * 0.012, 0.015), (x - 0.032, s * 0.052 + k * 0.016, 0.014), (x - 0.045, s * 0.052 + k * 0.018, 0.001)], [0.0076, 0.0062, 0.0010], 6, 3), "white", "glaze", lift=0.10)
    return made(p, reach=0.05)


def dragon_key_3():
    """Anahtarın dili: alevli dişler, ortasında ejderha gözü, ucunda kuyruk."""
    p = Piece("dragon_key_3", smooth=36)
    _shaft(p, -PITCH / 2, 0.125, SHAFT, 0.020)
    _collar(p, -0.098, 0.046, 0.024, 8)
    _collar(p, 0.112, 0.034, 0.018)
    # Diş yukarı da uzanır: rafın altından bakan onu görür
    bit = [(-0.058, 0), (-0.064, -0.080), (-0.054, -AXIS), (-0.020, -AXIS), (-0.020, -0.098), (-0.002, -0.098), (-0.002, -0.122), (0.030, -0.122),
           (0.030, -0.098), (0.050, -0.098), (0.050, -AXIS), (0.082, -AXIS), (0.092, -0.080), (0.084, 0), (0.096, 0.140), (0.090, 0.208), (0.052, 0.208),
           (0.052, 0.158), (0.034, 0.158), (0.034, 0.188), (0.004, 0.188), (0.004, 0.158), (-0.018, 0.158), (-0.018, 0.226), (-0.060, 0.226), (-0.066, 0.150)]
    p.add(slab([(x, AXIS + z) for x, z in bit], 0.034), "gold", lift=0.02)
    for s in (1, -1):
        p.add(tube([(x, s * 0.0170, AXIS + z) for x, z in _inset(bit, 0.0060)], 0.0040, 5, closed=True), "gold", lift=0.16)  # kenar kabartması
    p.add(turned([(0.030, -0.076), (0.041, -0.066), (0.041, 0.066), (0.030, 0.076)], 14, (0.015, 0, AXIS), (0, HALF, 0), squash=(0.75, 0.86)), "gold")
    for x in (-0.048, 0.078):
        p.add(turned([(0.030, -0.008), (0.040, -0.004), (0.040, 0.004), (0.030, 0.008)], 14, (x, 0, AXIS), (0, HALF, 0), squash=(0.80, 0.96)), "gold", lift=0.12)
    eye = AXIS + 0.094
    for s in (1, -1):
        turn = (HALF * s, 0, 0)  # +Z'yi yüzün dışına çevirir
        at = Vector((0.015, -s * 0.016, eye))
        # Göz: kat kat kapak, kor gibi iris
        p.add(placed(turned([(0.050, 0), (0.052, 0.005), (0.043, 0.011), (0.037, 0.007)], 22), at, turn), "gold")
        p.add(placed(orb((0.0375, 0.0375, 0.0150), (0, 0, 0.0045), 18, 8), at, turn), "orange", "flame", lift=0.06)
        p.add(placed(orb((0.0085, 0.0300, 0.0060), (0, 0, 0.0150), 8, 6), at, turn), "black", "matte", lift=-0.2)
        p.add(placed(orb((0.0042, 0.0042, 0.0026), (0.012, 0.015 * s, 0.0180), 6, 4), at, turn), "white", "glaze", lift=0.3)
        for t in (1, -1):
            lid = [(-0.050, 0.000), (-0.026, 0.030), (0.004, 0.038), (0.034, 0.026), (0.052, 0.000)]
            p.add(wire([at + Vector((x, -s * 0.012, z * t)) for x, z in lid], [0.0035, 0.0090, 0.0100, 0.0085, 0.0035], 7, 3), "gold", lift=0.08)
        for x, z, tilt in ((-0.038, 0.176, 0.05), (0.071, 0.168, -0.05)):  # kulelerin üstünde alev
            p.add(placed(leaf(0.050, 0.022, 0.008), (x, -s * 0.0175, AXIS + z - 0.004), (0 if s > 0 else pi, tilt if s > 0 else pi - tilt, 0)) if s > 0 else placed(leaf(0.050, 0.022, 0.008), (x, 0.0175, AXIS + z - 0.004), (0, tilt, pi)), "red", "glaze", lift=0.08)
        for q in (1, -1):  # dişlerin üstünde kıvrımlar
            p.add(wire(spiral((0.015 + q * 0.030, -s * 0.0175, AXIS - 0.064), HALF, -q, 0.018, 0.004, 1.1, 9), [0.0055, 0.0048, 0.0034], 6, 1), "gold", lift=0.12)
            p.add(orb((0.0085, 0.0050, 0.0110), (0.015 + q * 0.052, -s * 0.0180, AXIS - 0.108), 8, 5), "emerald", "jewel", lift=0.08)
        p.add(orb((0.0110, 0.0060, 0.0110), (0.015, -s * 0.0180, AXIS - 0.070), 9, 5), "ruby", "jewel", lift=0.08)
        p.add(placed(orb((0.0170, 0.0060, 0.0085), (0, 0, 0), 9, 5), (0.015, -s * 0.0355, AXIS)), "ruby", "jewel", lift=0.08)
    p.add(wire([(0.118, 0, AXIS), (0.138, 0, AXIS + 0.006), (0.160, 0, AXIS + 0.014)], [0.020, 0.0165, 0.0130], 9, 3), "gold")
    spade = curve([(0.146, 0, 0.012), (0.136, 0, 0.064), (0.164, 0, 0.050), (EDGE, 0, 0.030), (0.172, 0, -0.006), (0.148, 0, -0.038), (0.152, 0, 0.0)], 3, True)
    ridge = Vector((0.166, 0, 0.024))
    flat = [Vector((min(v.x, EDGE), 0, AXIS + v.z)) for v in spade]
    peak = [Vector((ridge.x, y, AXIS + ridge.z)) for y in (-0.017, 0.017)]
    p.add((flat + peak, [[i, (i + 1) % len(flat), len(flat)] for i in range(len(flat))] + [[(i + 1) % len(flat), i, len(flat) + 1] for i in range(len(flat))]), "red", "glaze", lift=0.06)
    return made(p, reach=0.06)


CATALOG = {"loot": {make.__name__: make for make in (invitation, pirate_map, dragon_key_1, dragon_key_2, dragon_key_3)}}
