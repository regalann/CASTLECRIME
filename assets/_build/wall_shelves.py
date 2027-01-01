"""Her şatonun kendi duvar rafı: kısası (0,80 m) ve uzunu (1,60 m). visuals/pieces/piece_looks.gd takar.

Ganimet üstünde durur: tahtanın üstü eskisi gibi düzdür, tam 0,08 m'dedir ve ondan hiçbir şey taşmaz. Raflar baş hizasından
yüksektedir, görünen altlarıdır; süs de oradadır: rafı kedi, kaz, ahtapot, mantar tutar. Sırtı duvarda (y = 0), önü -Y'dedir.
Ölçüler `joinery.shelf`in kutusunu aşmaz; yalnız ejderhanın tırnağı gibi öndekiler bir buçuk santim öne çıkar.
"""
import random
from math import atan2, cos, hypot, pi, sin, tau

from clockworks import plate
from gilding import HALF, Vector, box, finish, leaf, melted, orb, placed, ring, slab, spiral, tube, turned, wire
from hide_crowns import _plait, _smooth
from joinery import Wood, board, grain, heart
from railings import _digit, tone
from room_doors import star
from torches import _prism
from wells import _cog

TOP = 0.080      # m, ganimetin durduğu yüz
UNDER = 0.010    # tahtanın altı
LIP = -0.386     # tahtanın önü; süslemesi bunun önündedir
SHORT, LONG = 0.800, 1.600


def _planks(p, dice, w, color="wood", lift=0.0, batten="wood_dark", kind="matte"):
    """İki tahtalı düz raf ve altında, duvar boyunca onu tutan çıta."""
    half = -LIP / 2
    for k, e in enumerate((-1, 1)):
        p.add(placed(board(w, half - 0.002, TOP - UNDER, dice, 3, 0.004, 0.010), (0, LIP / 2 + e * half / 2, TOP)), color, kind, lift=lift + 0.04 + 0.08 * k)
        if kind == "matte":
            grain(p, dice, (-w / 2 + 0.05, w / 2 - 0.05, LIP / 2 + e * half / 2 - half / 2, LIP / 2 + e * half / 2 + half / 2), TOP, round(4 * w))
    p.add(box((w - 0.060, 0.036, 0.046), (0, -0.020, UNDER - 0.021), 0.008), batten, "matte", lift=0.04)


def _along(w, step, margin=0.03):
    """Ön kenar boyunca eşit aralıklı yerler."""
    count = max(round((w - 2 * margin) / step), 1)
    gap = (w - 2 * margin) / count
    return [(-w / 2 + margin + gap * (k + 0.5), k) for k in range(count)], gap


def _front(shape):
    """Duvarın içinde kalan yüzleri atar."""
    return shape[0], [f for f in shape[1] if min(shape[0][i].y for i in f) < -1e-4]


def _done(p, w, low):
    for v in p.verts:   # duvarın içinde kalan uçlar sırta çekilir, duvara yaslanan levhaların bir milim önüne
        v.y = v.y if v.y < 1e-6 else -0.0015
    a = [min(v[k] for v in p.verts) for k in range(3)]
    b = [max(v[k] for v in p.verts) for k in range(3)]
    assert -w / 2 - 0.006 <= a[0] and b[0] <= w / 2 + 0.006 and -0.416 <= a[1] and b[1] <= 1e-6 and low - 0.004 <= a[2] and b[2] <= TOP + 0.0012, (p.name, a, b)
    return finish([p], floor=False, reach=0.12)


# --- 1: rafı iki kedi sırtlar; gözlerini sıkmış, kuyruklarını kıvırmışlardır ---
def cat(p, w, low, dice):
    _planks(p, dice, w, "wood", 0.02)
    for s in (-1, 1):
        x, k = s * (w / 2 - 0.170), low / -0.240
        at = lambda dx, y, z: (x + dx, y, z * k)
        coat, pale = ("orange", "cream") if s < 0 else ("iron", "white")
        blobs = [orb((0.056, 0.048, 0.070), at(0, -0.056, -0.146), 12, 8), orb((0.060, 0.052, 0.046), at(0, -0.108, -0.052), 14, 9)]
        for e in (1, -1):
            blobs += [wire([at(e * 0.036, -0.070, -0.112), at(e * 0.086, -0.110, -0.096), at(e * 0.096, -0.176, -0.040), at(e * 0.086, -0.216, 0.000)], [0.022, 0.021, 0.020, 0.025], 9, 3),
                      orb((0.030, 0.038, 0.022), at(e * 0.036, -0.076, -0.212), 9, 6),
                      wire([at(e * 0.034, -0.100, -0.030), at(e * 0.062, -0.102, -0.006), at(e * 0.078, -0.104, 0.004)], [0.022, 0.014, 0.004], 7, 2)]
        blobs.append(wire([at(s * 0.020, -0.030, -0.196), at(s * 0.084, -0.030, -0.214), at(s * 0.124, -0.034, -0.170), at(s * 0.106, -0.036, -0.126), at(s * 0.128, -0.036, -0.092)], [0.018, 0.017, 0.016, 0.015, 0.010], 8, 4))
        p.add(melted(blobs, 0.0118, 720), coat, "matte", tones=lambda v, t, way: 0.30 + 0.30 * t)
        p.add(orb((0.040, 0.024, 0.052), at(0, -0.088, -0.150), 12, 8), pale, "matte", lift=0.06)
        p.add(orb((0.030, 0.018, 0.020), at(0, -0.150, -0.068), 11, 7), pale, "matte", lift=0.08)
        p.add(orb((0.009, 0.007, 0.006), at(0, -0.168, -0.058), 7, 5), "pink", "matte", lift=0.06)
        for e in (1, -1):
            # Sıkılmış göz: > <
            eye = [at(e * 0.044, -0.148, -0.036), at(e * 0.022, -0.1585, -0.045), at(e * 0.044, -0.150, -0.055)]
            p.add(tube([Vector(q) for q in eye], 0.0036, 5), "black", "matte", tones=tone(0.14, 0.0))
            p.add(orb((0.024, 0.014, 0.010), at(e * 0.088, -0.236, -0.004), 8, 5), pale, "matte", lift=0.06)
    # Ön kenarda tırnak izleri ve kılçık
    for x, n in _along(w, 0.40)[0]:
        for k in range(3):
            q = x - 0.118 + 0.020 * k
            p.add(placed(slab([(q - 0.0035, 0.026), (q + 0.010, 0.066), (q + 0.0145, 0.066), (q + 0.0035, 0.026)], 0.004), (0, LIP - 0.0008, 0)), "wood_light", "matte", lift=0.16)
        fish = (x + 0.040, LIP - 0.004, 0.046)
        p.add(tube([(fish[0] - 0.050, fish[1], fish[2]), (fish[0] + 0.050, fish[1], fish[2])], 0.0042, 6), "cream", "matte", lift=0.10)
        for k in range(5):
            q, h = fish[0] - 0.030 + 0.016 * k, 0.019 - 0.0030 * k
            p.add(tube([(q + 0.006, fish[1], fish[2] - h), (q, fish[1] - 0.001, fish[2]), (q + 0.006, fish[1], fish[2] + h)], 0.0032, 5), "cream", "matte", lift=0.10)
        p.add(placed(slab([(0.0, 0.0), (0.024, 0.020), (0.020, 0.0), (0.024, -0.020)], 0.006), (fish[0] + 0.046, fish[1] - 0.002, fish[2])), "cream", "matte", lift=0.10)
        p.add(placed(slab(_smooth([(-0.034, 0.0), (-0.012, 0.020), (0.006, 0.014), (0.008, 0.0), (0.006, -0.014), (-0.012, -0.018)], 2), 0.008), (fish[0] - 0.050, fish[1] - 0.001, fish[2])), "cream", "matte", lift=0.10)
        p.add(orb((0.0042, 0.002, 0.0042), (fish[0] - 0.060, fish[1] - 0.0062, fish[2] + 0.005), 6, 4), "black", "matte", lift=0.0)


# --- 2: kaz başının üstünde taşır; kenarında pötikare örtü ---
def goose(p, w, low, dice):
    _planks(p, dice, w, "wood_light", 0.0)
    for s in (-1, 1):
        x, k = s * (w / 2 - 0.160), low / -0.240
        neck = [(x, -0.010, -0.118 * k), (x, -0.080, -0.184 * k), (x, -0.174, -0.180 * k), (x, -0.204, -0.108 * k), (x, -0.194, -0.040)]
        skin = melted([wire(neck, [0.062, 0.052, 0.042, 0.036, 0.042], 12, 4), orb((0.054, 0.062, 0.050), (x, -0.206, -0.036), 13, 8), orb((0.038, 0.036, 0.030), (x, -0.250, -0.046), 9, 6)], 0.0115, 520)
        p.add(skin, "white", "matte", tones=lambda v, t, way: 0.34 + 0.34 * t)
        for e in (1, -1):
            p.add(orb((0.015, 0.015, 0.018), (x + e * 0.042, -0.240, -0.024), 9, 6), "black", "glaze", tones=tone(0.16, 0.0))
            p.add(orb(0.0044, (x + e * 0.051, -0.252, -0.016), 6, 4), "white", "glaze", lift=0.3)
        p.add(wire([(x, -0.252, -0.044), (x, -0.298, -0.048), (x, -0.336, -0.060)], [0.028, 0.025, 0.010], 11, 3, squash=0.50), "orange", "glaze", lift=0.06)
        p.add(wire([(x, -0.252, -0.060), (x, -0.288, -0.070), (x, -0.314, -0.082)], [0.023, 0.020, 0.008], 11, 3, squash=0.42), "orange", "glaze", lift=-0.10)
        p.add(ring(0.040, 0.0150, (x, -0.204, -0.106 * k), 16, (0.10, 0, 0), 7), "red", "matte", lift=0.06)
        for e in (1, -1):   # papyon
            p.add(placed(leaf(0.066, 0.044, 0.014, ribs=3), (x, -0.256, -0.110 * k), (0, e * (HALF + 0.20), 0)), "red", "matte", lift=0.02)
        p.add(orb((0.013, 0.012, 0.013), (x, -0.262, -0.110 * k), 8, 6), "red", "matte", lift=0.12)
        p.add(plate(_smooth([(x + 0.072 * cos(a) * (1.0 + 0.12 * sin(a)), -0.118 * k + 0.082 * sin(a)) for a in (tau * j / 8 for j in range(8))], 2), 0.020, 0.007, centre=(x, -0.118 * k)), "wood", "matte", lift=0.04)
    spots, gap = _along(w, 0.094, 0.006)
    for x, k in spots:   # örtünün dilimleri: biri yeşil, biri beyaz
        r = gap / 2
        tip = [(x - r, TOP - 0.002), (x + r, TOP - 0.002), (x + r, 0.030)] + [(x + r * cos(a), 0.030 - 0.050 * sin(a)) for a in (pi * j / 6 for j in range(1, 6))] + [(x - r, 0.030)]
        p.add(plate(tip, 0.008 + 0.0016 * (k % 2), 0.002, (0, LIP + 0.001, 0), centre=(x, 0.030)), "green" if k % 2 == 0 else "white", "matte", lift=0.06 if k % 2 == 0 else 0.0)
        if k % 2 == 0:   # yeşilin üstünde beyaz papatya
            for j in range(5):
                a = tau * j / 5
                p.add(orb((0.0062, 0.0024, 0.0062), (x + cos(a) * 0.0086, LIP - 0.0090, 0.030 + sin(a) * 0.0086), 6, 4), "white", "matte", lift=0.06)
            p.add(orb((0.0052, 0.0032, 0.0052), (x, LIP - 0.0092, 0.030), 6, 4), "yellow", "matte", lift=0.0)


# --- 3: bakır borular taşır, altında çarklar döner ---
def gears(p, w, low, dice):
    _planks(p, dice, w, "wood_dark", 0.06, "wood")
    k = low / -0.240
    for s in (-1, 1):
        x = s * (w / 2 - 0.130)
        z = -0.172 * k
        p.add(wire([(x, -0.004, z), (x, -0.130, z), (x, -0.222, z + 0.006), (x, -0.244, z + 0.060), (x, -0.244, UNDER - 0.006)], 0.0215, 11, 4), "copper", "gilt", lift=0.10)
        p.add(turned([(0.0, 0.0), (0.056, 0.0), (0.058, 0.010), (0.034, 0.014), (0.032, 0.024), (0.0, 0.024)], 18, (x, 0, z), (HALF, 0, 0)), "gold_dark", "gilt", lift=0.02)
        p.add(turned([(0.0, -0.026), (0.032, -0.026), (0.034, -0.014), (0.058, -0.010), (0.060, 0.002), (0.0, 0.002)], 18, (x, -0.244, UNDER)), "gold_dark", "gilt", lift=0.02)
        for j in range(5):
            a = tau * (j + 0.25) / 5
            p.add(orb((0.0070, 0.0050, 0.0070), (x + sin(a) * 0.045, -0.0115, z + cos(a) * 0.045), 6, 4), "gold", "gilt", lift=0.10)
            p.add(orb((0.0070, 0.0070, 0.0050), (x + sin(a) * 0.046, -0.244 + cos(a) * 0.046, UNDER - 0.0115), 6, 4), "gold", "gilt", lift=0.10)
        p.add(placed(turned([(0.021, -0.012), (0.031, -0.010), (0.031, 0.010), (0.021, 0.012)], 14), (x, -0.108, z), (HALF, 0, 0)), "gold", "gilt", lift=0.0)
        # Vana
        p.add(tube([(x, -0.244, -0.062), (x, -0.292, -0.062)], 0.010, 8), "iron", "gilt", lift=0.06)
        p.add(ring(0.030, 0.0068, (x, -0.294, -0.062), 14, (HALF, 0, 0), 6), "red", "matte", lift=0.06)
        for j in range(3):
            a = pi * j / 3 + 0.3
            p.add(tube([(x - cos(a) * 0.030, -0.294, -0.062 - sin(a) * 0.030), (x + cos(a) * 0.030, -0.294, -0.062 + sin(a) * 0.030)], 0.0046, 6), "red", "matte", lift=0.0)
    # Duvarda birbirine geçmiş çarklar
    wheels = [(-0.088, -0.092, 0.080, 14, "gold_dark"), (0.060, -0.116, 0.064, 11, "copper"), (0.148, -0.058, 0.040, 8, "iron")]
    if w > 1.0:
        wheels = [(-0.300, -0.130, 0.096, 16, "gold_dark"), (-0.150, -0.072, 0.060, 11, "copper"), (-0.012, -0.136, 0.084, 14, "iron"), (0.140, -0.080, 0.070, 12, "gold_dark"), (0.290, -0.146, 0.090, 15, "copper"), (0.416, -0.078, 0.050, 9, "iron")]
    for j, (x, z, r, teeth, color) in enumerate(wheels):
        y = -0.030 - 0.0016 * j
        _cog(p, teeth, r, r * 0.22, 0.022, (x, y, z), color, 0.14 * j, 4 + j % 2, 0.28, (0, 0, 0))
        p.add(tube([(x, 0.0, z), (x, y, z)], 0.010, 7), "iron", "gilt", lift=0.0)
    p.add(box((w - 0.016, 0.010, 0.050), (0, LIP - 0.004, 0.044), 0.003), "gold_dark", "gilt", lift=0.04)
    for x, _ in _along(w, 0.096)[0]:
        p.add(orb((0.0075, 0.0055, 0.0075), (x, LIP - 0.010, 0.044), 7, 4), "gold", "gilt", lift=0.08)


# --- 4: dövme demir kollar; altında baş aşağı uyuyan yarasalar ---
def _sleeper(p, x, y, k, peeks):
    at = lambda dx, dy, z: (x + dx, y + dy, UNDER + z * k)
    p.add(melted([orb((0.036, 0.032, 0.056), at(0, 0, -0.078), 11, 8), orb((0.036, 0.034, 0.030), at(0, -0.004, -0.144), 12, 8),
                  wire([at(0.020, -0.004, -0.158), at(0.034, -0.002, -0.188), at(0.034, 0.0, -0.212)], [0.019, 0.013, 0.003], 7, 2),
                  wire([at(-0.020, -0.004, -0.158), at(-0.034, -0.002, -0.188), at(-0.034, 0.0, -0.212)], [0.019, 0.013, 0.003], 7, 2)], 0.0105, 380), "purple", "matte", tones=lambda v, t, way: 0.24 + 0.24 * t)
    for s in (1, -1):
        p.add(tube([at(s * 0.014, 0, 0.002), at(s * 0.014, 0, -0.040)], 0.0065, 6), "black", "matte", lift=0.10)
        # Gövdesine sardığı kanat: içbükey üç dilim
        rows = [(-0.030, 0.90), (-0.066, 1.14), (-0.104, 1.10), (-0.134, 0.72)]
        verts = []
        for z, wide in rows:
            for j in range(5):
                a = -HALF + s * (0.10 + 0.56 * j)
                r = 0.0405 * wide + 0.005 * (1 - abs(j - 2) % 2)
                verts.append(Vector(at(cos(a) * r, sin(a) * r, z - (0.012 if j % 2 == 0 and z < -0.12 else 0.0))))
        faces = [[5 * i + j, 5 * i + j + 1, 5 * i + j + 6, 5 * i + j + 5] for i in range(3) for j in range(4)]
        n = len(verts)
        verts += [v + (Vector(at(0, 0, 0)) - v).xy.to_3d().normalized() * 0.006 for v in verts]
        faces += [[n + q for q in f[::-1]] for f in faces]
        rim = [0, 1, 2, 3, 4, 9, 14, 19, 18, 17, 16, 15, 10, 5]
        faces += [[a, n + a, n + b, b] for a, b in zip(rim, rim[1:] + rim[:1])]
        faces = [f if s > 0 else f[::-1] for f in faces]
        p.add((verts, faces), "purple", "matte", lift=-0.22)
        eye = at(s * 0.0145, -0.0330, -0.146)
        if peeks and s > 0:
            p.add(orb((0.0092, 0.0070, 0.0092), eye, 9, 6), "yellow", "glaze", tones=tone(0.60, 0.0))
            p.add(orb((0.0036, 0.0030, 0.0062), (eye[0], eye[1] - 0.0058, eye[2]), 6, 4), "black", "glaze", tones=tone(0.10, 0.0))
        else:
            p.add(tube([at(s * 0.0060, -0.0375, -0.146), at(s * 0.0145, -0.0375, -0.141), at(s * 0.0230, -0.0330, -0.146)], 0.0026, 5), "black", "matte", tones=tone(0.10, 0.0))
        p.add(placed(turned([(0.0036, 0), (0.0, 0.0105)], 5), at(s * 0.0078, -0.0365, -0.1280)), "white", "glaze", lift=0.1)
    p.add(orb((0.0072, 0.0055, 0.0055), at(0, -0.0385, -0.1360), 7, 5), "pink", "matte", lift=0.0)


def bat(p, w, low, dice):
    _planks(p, dice, w, "wood_dark", 0.04, "wood_dark")
    k = low / -0.240
    for s in (-1, 1):
        x = s * (w / 2 - 0.120)
        p.add(box((0.040, 0.012, UNDER - low - 0.014), (x, -0.007, (UNDER + low) / 2 + 0.006), 0.004), "iron", "gilt", lift=0.06)
        p.add(box((0.040, 0.330, 0.012), (x, -0.180, UNDER - 0.007), 0.004), "iron", "gilt", lift=0.10)
        bow = [(x, -0.018, low + 0.034), (x, -0.070, low + 0.022), (x, -0.126, low + 0.066), (x, -0.176, -0.104 * k), (x, -0.250, -0.052), (x, -0.318, -0.012)]
        p.add(wire(bow, [0.010, 0.014, 0.0145, 0.014, 0.013, 0.010], 8, 4), "iron", "gilt", lift=0.14)
        p.add(wire(spiral((x, -0.066, -0.050 * k), 0.0, 1, 0.046, 0.008, 1.35, 12, "yz"), [0.011, 0.010, 0.007], 7, 1), "iron", "gilt", lift=0.14)
        p.add(wire(spiral((x, -0.158, -0.046 * k), pi, -1, 0.034, 0.008, 1.2, 10, "yz"), [0.010, 0.009, 0.006], 7, 1), "iron", "gilt", lift=0.14)
        p.add(orb((0.017, 0.010, 0.017), (x, -0.012, low + 0.030), 9, 6), "amethyst", "jewel", lift=0.10)
    bats = [(0.0, -0.200, 1.0, True)] if w < 1.0 else [(-0.300, -0.180, 1.04, False), (-0.020, -0.230, 0.96, True), (0.250, -0.190, 1.10, False)]
    for x, y, size, peeks in bats:
        _sleeper(p, x, y, size, peeks)
    spots, gap = _along(w, 0.080, 0.004)
    for x, j in spots:   # sivri uçlu demir saçak
        r = gap / 2
        deep = 0.040 if j % 2 else 0.028
        arch = [(x - r, 0.058), (x + r, 0.058), (x + r, 0.026), (x + r * 0.45, 0.012), (x, UNDER - deep), (x - r * 0.45, 0.012), (x - r, 0.026)]
        p.add(plate(arch, 0.009 + 0.0014 * (j % 2), 0.002, (0, LIP + 0.001, 0), centre=(x, 0.030)), "iron", "gilt", lift=0.10)
        p.add(orb((0.0080, 0.0045, 0.0080), (x, LIP - 0.0100, 0.036), 7, 4), "amethyst" if j % 2 else "silver", "jewel" if j % 2 else "gilt", lift=0.10)


# --- 5: yaldızlı konsollar, önünde kadife ve püskül ---
def lyre(p, w, low, dice):
    _planks(p, dice, w, "cream", -0.06, "gold_dark", "glaze")
    k = low / -0.240
    for s in (-1, 1):
        x = s * (w / 2 - 0.130)
        side = _smooth([(-0.000, 0.004), (-0.262, 0.004), (-0.288, -0.030), (-0.262, -0.066), (-0.216, -0.064), (-0.168, -0.072), (-0.122, -0.108), (-0.108, -0.158 * k), (-0.090, -0.204 * k), (-0.050, -0.222 * k), (-0.014, -0.204 * k), (0.0, -0.170 * k)], 2)
        p.add(placed(slab(side, 0.056), (x, 0, 0), (0, 0, HALF)), "cream", "glaze", lift=-0.10)
        for y, z, r in ((-0.244, -0.030, 0.034), (-0.052, -0.184 * k, 0.031)):   # kıvrımın gözleri
            p.add(turned([(0.0, -0.041), (r * 0.45, -0.041), (r * 0.60, -0.035), (r, -0.034), (r + 0.006, -0.028), (r + 0.006, 0.028), (r, 0.034), (r * 0.60, 0.035), (r * 0.45, 0.041), (0.0, 0.041)], 16, (x, y, z), (0, HALF, 0)), "gold", "gilt", lift=0.04)
        # Akantus: öne bakan yüzde kat kat üç yaprak
        for j, (y, z, long, lean) in enumerate(((-0.108, -0.196 * k, 0.120, -0.10), (-0.118, -0.140 * k, 0.110, 0.48), (-0.160, -0.084, 0.100, 1.00))):
            p.add(placed(leaf(long, 0.074 - 0.008 * j, 0.014, bend=0.030, ribs=4), (x, y, z), (lean, 0, 0)), "gold" if j % 2 == 0 else "gold_dark", "gilt", lift=0.04)
    p.add(tube([(-w / 2 + 0.006, LIP - 0.006, 0.066), (w / 2 - 0.006, LIP - 0.006, 0.066)], 0.0110, 8), "gold", "gilt", lift=0.06)
    spots, gap = _along(w, 0.196 if w < 1.0 else 0.260, 0.014)
    for x, _ in spots:   # kadife: kat kat sarkan kıvrımlar, altında sırma
        for j in range(3):
            path = [(x + gap * (t - 0.5), LIP - 0.004 - 0.0030 * j, 0.046 - 0.013 * j - (0.024 + 0.012 * j) * sin(pi * t)) for t in (0, 0.25, 0.5, 0.75, 1)]
            p.add(wire(path, [0.007, 0.0125, 0.0145, 0.0125, 0.007], 7, 2), "red", "matte", lift=0.08 - 0.08 * (j % 2))
        p.add(wire([(x + gap * (t - 0.5), LIP - 0.011, 0.012 - 0.054 * sin(pi * t)) for t in (0, 0.25, 0.5, 0.75, 1)], 0.0052, 6, 2), "gold", "gilt", lift=0.10)
    for j in range(len(spots) + 1):
        x = -w / 2 + 0.014 + gap * j
        p.add(orb((0.0135, 0.0100, 0.0135), (x, LIP - 0.013, 0.044), 9, 6), "gold", "gilt", lift=0.08)
        p.add(turned([(0.0, 0.0), (0.008, -0.004), (0.007, -0.014), (0.0125, -0.050), (0.0, -0.051)], 8, (x, LIP - 0.012, 0.032)), "gold", "gilt", lift=0.0)


# --- 6: ahtapot kollarıyla kaldırır; kenarında halat ---
def helm(p, w, low, dice):
    _planks(p, dice, w, "wood", -0.04)
    big = 1.0 if w < 1.0 else 1.18
    k = low / -0.240
    head = [orb((0.080 * big, 0.066 * big, 0.064 * big), (0, -0.104, -0.100 * k), 15, 10), orb((0.062 * big, 0.056 * big, 0.050 * big), (0, -0.092, -0.166 * k), 13, 8)]
    reach = [(0.100, -0.300, 0.030), (0.215, -0.250, 0.060), (0.330, -0.170, 0.020)]   # kolun uçta geldiği yer: x, y, kıvrım
    arms = []
    for s in (-1, 1):
        for j, (x, y, curl) in enumerate(reach):
            x *= 1.0 if w < 1.0 else 2.15
            z = UNDER - 0.014
            sag = (-0.214 + 0.026 * j) * k
            arms.append([(s * 0.030, -0.096 - 0.020 * (2 - j), -0.176 * k), (s * (x * 0.42 + 0.040), -0.120 - 0.030 * (2 - j), sag), (s * (x * 0.80 + 0.030), y * 0.86, -0.110 * k), (s * (x + 0.006), y, z - 0.004), (s * (x - 0.030), y - 0.038, z), (s * (x - 0.056), y - 0.010, z - 0.004)])
    blobs = head + [wire(a, [0.030, 0.026, 0.0215, 0.0185, 0.0135, 0.0075], 8, 4) for a in arms]
    p.add(melted(blobs, 0.0112 if w < 1.0 else 0.0130, 1500 if w < 1.0 else 2000), "red", "matte", tones=lambda v, t, way: 0.34 + 0.26 * t)
    for j, a in enumerate(arms):   # vantuzlar: kolun alta bakan yüzünde
        path = [Vector(q) for q in wire(a, 0.001, 3, 4)[0][::3]]
        for m in range(3, 15, 2):
            i = min(round(m / 20 * (len(path) - 1)), len(path) - 2)
            ahead = (path[i + 1] - path[i - 1]).normalized()
            down = Vector((0, -0.55, -0.85))
            down = (down - ahead * down.dot(ahead)).normalized()
            r = 0.0285 - 0.0135 * (m / 20)
            p.add(placed(turned([(0.0, 0.0), (0.0082, 0.0), (0.0092, 0.0045), (0.0055, 0.0060), (0.0, 0.0030)], 8), path[i] + down * (r - 0.0035), down.to_track_quat("Z", "Y").to_euler(), 1.25 - 0.6 * m / 20), "cream", "matte", lift=0.06)
    for s in (1, -1):
        q = Vector((s * 0.038 * big, -0.104 - 0.050 * big, -0.088 * k))
        p.add(orb((0.0250 * big, 0.0220 * big, 0.0270 * big), q, 13, 9), "white", "glaze", lift=0.24)
        p.add(orb((0.0120 * big, 0.0080 * big, 0.0140 * big), q + Vector((-s * 0.004, -0.0165 * big, 0.004)), 10, 6), "black", "glaze", tones=tone(0.12, 0.0))
        p.add(orb(0.0040 * big, q + Vector((0.004, -0.0238 * big, 0.010)), 6, 4), "white", "glaze", lift=0.3)
        p.add(wire([q + Vector((-s * 0.024, -0.010, 0.022)) * big, q + Vector((0, -0.016, 0.029)) * big, q + Vector((s * 0.024, -0.006, 0.020)) * big], [0.005, 0.009, 0.005], 7, 2), "red", "matte", lift=-0.10)
    mouth = Vector((0, -0.104 - 0.064 * big, -0.128 * k))
    p.add(tube([mouth + Vector((dx * big, abs(dx) * 0.20, abs(dx) * 0.5)) for dx in (-0.018, -0.009, 0.0, 0.009, 0.018)], 0.0036, 5), "black", "matte", tones=tone(0.12, 0.0))
    # Ön kenar boyunca halat, iki ucunda düğüm
    _plait(p, [(-w / 2 + 0.022, LIP - 0.005, 0.046), (0, LIP - 0.005, 0.040), (w / 2 - 0.022, LIP - 0.005, 0.046)], 0.0125, "cream", 0.02, 11 * w, 2)
    for s in (1, -1):
        p.add(orb((0.021, 0.018, 0.022), (s * (w / 2 - 0.022), LIP - 0.006, 0.046), 10, 7), "cream", "matte", lift=-0.06)
        p.add(turned([(0.0, 0.0), (0.0085, -0.004), (0.0080, -0.014), (0.0150, -0.046), (0.0, -0.046)], 8, (s * (w / 2 - 0.022), LIP - 0.006, 0.030)), "cream", "matte", lift=0.04)


# --- 7: duvardan çıkan billurlar; kenarına kar birikmiş, saçak sarkmıştır ---
def frost(p, w, low, dice):
    _planks(p, dice, w, "wood_light", -0.06, "blue")
    k = low / -0.240
    for s in (-1, 1):
        x = s * (w / 2 - 0.170)
        foot = (x, -0.004, low + 0.052)
        for j, (dx, y, z, r, long) in enumerate(((0.0, -0.95, 1.10, 0.036, 0.330), (-0.34, -0.70, 1.10, 0.029, 0.290), (0.36, -0.62, 1.10, 0.028, 0.270), (-0.16, -0.40, 1.20, 0.025, 0.250), (0.20, -1.15, 0.72, 0.024, 0.190), (-0.52, -0.55, 0.62, 0.019, 0.138), (0.58, -0.60, 0.50, 0.018, 0.126))):
            way = Vector((dx, y, z * k)).normalized()
            room = (UNDER - 0.004 - foot[2]) / max(way.z, 0.1) if z > 1.0 else 9.0   # uçları tahtaya saplanır
            _prism(p, foot, way, r, min(long * k, room + 0.040), "diamond" if j % 2 == 0 else "blue", 0.4 * j, 6, 0.05 * (j % 2))
        p.add(melted([orb((0.064, 0.034, 0.024), (x, -0.020, low + 0.034), 11, 7), orb((0.036, 0.040, 0.020), (x + 0.030, -0.034, low + 0.028), 9, 6), orb((0.030, 0.034, 0.018), (x - 0.036, -0.030, low + 0.026), 9, 6)], 0.0105, 200), "white", "matte", tones=tone(0.60, 0.20))
    drift = []
    for x, j in _along(w, 0.066, 0.010)[0]:
        drift.append(orb((0.046, 0.019, dice.uniform(0.018, 0.031)), (x, LIP + 0.006, 0.060 - dice.uniform(0.0, 0.008)), 9, 6))
    snow = melted(drift, 0.0095, round(620 * w))
    p.add(([Vector((v.x, max(v.y, -0.404), min(v.z, TOP - 0.0012))) for v in snow[0]], snow[1]), "white", "matte", tones=lambda v, t, way: 0.60 + 0.26 * t)
    for x, j in _along(w, 0.088, 0.030)[0]:   # saçaklar
        long = (0.074, 0.040, 0.058, 0.030, 0.066)[j % 5]
        p.add(turned([(0.0, -long), (0.0044, -long * 0.60), (0.0094, -long * 0.16), (0.0125, 0.0), (0.0, 0.010)], 7, (x + dice.uniform(-0.016, 0.016), LIP + 0.002, 0.036)), "diamond", "jewel", tones=lambda v, t, way: 0.30 + 0.40 * t)


# --- 8: harfli küplerden basamak; kenarı cetveldir ---
def abacus(p, w, low, dice):
    _planks(p, dice, w, "wood_light", 0.04, "blue")
    k = low / -0.240
    side = 0.098 * (1.0 if w < 1.0 else 1.10)
    colors = ["red", "blue", "yellow", "green", "purple", "orange"]
    for s in (-1, 1):
        x = s * (w / 2 - 0.150)
        for j, (y, row) in enumerate(((-0.064, 0), (-0.064 - side * 1.05, 0), (-0.064, 1))):
            z = UNDER - side / 2 - row * (side + 0.0006)
            turn = (0.07, -0.10, -0.12)[j] * s
            at = (x + (0.006, -0.008, 0.010)[j] * s, y, z)
            color = colors[(j * 2 + (0 if s < 0 else 1)) % 6]
            lay = lambda shape: placed(shape, at, (0, 0, turn))
            p.add(lay(box((side, side, side), (0, 0, 0), 0.008)), color, "matte", lift=0.0)
            h = side / 2
            if j == 0:
                continue   # öndeki küp onu örter
            face = [(-h * 0.76, -h * 0.76), (h * 0.76, -h * 0.76), (h * 0.76, h * 0.76), (-h * 0.76, h * 0.76)]
            p.add(lay(placed(slab(face, 0.004), (0, -h - 0.0008, 0))), "cream", "matte", lift=0.10)
            shape = (star(5, h * 0.56, h * 0.27) if (j + (s > 0)) % 2 else [(a, b) for a, b in heart(h * 0.50)])
            p.add(lay(placed(slab(shape, 0.004), (0, -h - 0.0040, 0))), color, "matte", lift=0.06)
            for e in (1, -1):   # yanları da boş kalmasın
                p.add(lay(placed(slab([(a * 0.9, b * 0.9) for a, b in face], 0.004), (e * (h + 0.0008), 0, 0), (0, 0, HALF))), "cream", "matte", lift=0.06)
                p.add(lay(placed(orb((h * 0.34, 0.004, h * 0.34), (0, 0, 0), 12, 5), (e * (h + 0.0026), 0, 0), (0, 0, HALF))), color, "matte", lift=0.06)
            under = [(-h * 0.70, -h * 0.70), (h * 0.70, -h * 0.70), (h * 0.70, h * 0.70), (-h * 0.70, h * 0.70)]
            p.add(lay(placed(slab(under, 0.004), (0, 0, -h - 0.0008), (HALF, 0, 0))), "cream", "matte", lift=0.16)
            p.add(lay(placed(slab(star(5, h * 0.50, h * 0.24), 0.004), (0, 0, -h - 0.0040), (HALF, 0, 0))), color, "matte", lift=0.16)
    # Cetvel
    p.add(box((w - 0.010, 0.010, 0.060), (0, LIP - 0.004, 0.0465), 0.002), "yellow", "matte", lift=-0.06)
    marks = round((w - 0.06) / 0.02)
    for j in range(marks + 1):
        x = -w / 2 + 0.030 + (w - 0.06) * j / marks
        long = 0.022 if j % 5 == 0 else 0.012
        p.add(placed(slab([(-0.0016, 0.0), (0.0016, 0.0), (0.0016, long), (-0.0016, long)], 0.002), (x, LIP - 0.0094, 0.0755 - long)), "black", "matte", lift=0.0)
        if j % 5 == 0 and 0 < j < marks:
            text = str(j // 5)
            for m, letter in enumerate(text):
                dots, squares = _digit(letter, 0.0052)[0]
                p.add(([Vector((x + a + (m - (len(text) - 1) / 2) * 0.0208, LIP - 0.0100, 0.034 + b)) for a, b in dots], squares), "red", "matte", lift=0.0)


# --- 9: duvarda büyüyen raf mantarları; kenarında deney tüpleri ---
def flasks(p, w, low, dice):
    _planks(p, dice, w, "wood_dark", 0.0, "wood_dark")
    k = low / -0.240
    for s in (-1, 1):
        x = s * (w / 2 - 0.204)
        caps = [(0.0, 0.008, 0.178, 0.074, "purple"), (s * 0.066, -0.084 * k, 0.126, 0.056, "teal"), (-s * 0.044, -0.146 * k, 0.096, 0.044, "orange"), (s * 0.030, -0.194 * k, 0.062, 0.032, "purple")]
        for j, (dx, z, r, tall, color) in enumerate(caps):
            wavy = lambda a, rr, zz, n, j=j: (rr * (1 + 0.040 * sin(5 * a + j)), zz + 0.05 * r * sin(5 * a + 1.3 * j) * (rr / r) ** 2)
            sides = 30 if r > 0.1 else 22
            gill = lambda v, t, way, c=x + dx, n=sides: 0.66 - 0.34 * (round((atan2(v.y, v.x - c) / tau) * n - 0.5) % 2) * min(hypot(v.x - c, v.y) / 0.03, 1.0)
            # Üstü renkli bombe, altı kemik rengi, ışın ışın solungaçlı
            p.add(_front(turned([(r * 0.86, z - tall * 0.66), (r * 0.97, z - tall * 0.62), (r, z - tall * 0.46), (r * 0.94, z - tall * 0.24), (r * 0.74, z - tall * 0.06), (r * 0.40, z), (0.0, z)], sides, (x + dx, 0, 0), wave=wavy)), color, "matte", lift=0.04)
            p.add(_front(turned([(0.0, z - tall * 0.98), (r * 0.16, z - tall * 0.94), (r * 0.30, z - tall * 0.74), (r * 0.90, z - tall * 0.62)], sides, (x + dx, 0, 0), wave=wavy)), "cream", "matte", tones=gill)
            dots = 5 if r > 0.1 else 3
            for m in range(dots):   # kenarındaki benekler
                a = -HALF + (m - dots // 2) * (0.50 if r > 0.1 else 0.72) + 0.12 * j
                size = r * (0.090 if m % 2 else 0.062)
                p.add(placed(orb((size, size * 0.30, size), (0, 0, 0), 9, 5), (x + dx + cos(a) * r * 0.965, sin(a) * r * 0.965, z - tall * (0.30 if m % 2 else 0.40)), (0.5, 0, a + HALF)), "white", "matte", lift=0.06)
    # Bakır çubuk ve asılı tüpler
    p.add(tube([(-w / 2 + 0.014, LIP - 0.006, 0.040), (w / 2 - 0.014, LIP - 0.006, 0.040)], 0.0080, 8), "copper", "gilt", lift=0.10)
    for s in (1, -1):
        p.add(orb((0.013, 0.013, 0.013), (s * (w / 2 - 0.014), LIP - 0.006, 0.040), 9, 6), "gold_dark", "gilt", lift=0.06)
    for x, j in _along(w, 0.150, 0.060)[0]:
        color = ("emerald", "amethyst", "ruby", "sapphire")[j % 4]
        y, z = LIP - 0.006, 0.022
        p.add(ring(0.0115, 0.0030, (x, y, 0.040), 10, (0, HALF, 0), 5), "gold_dark", "gilt", lift=0.06)
        p.add(turned([(0.0, z + 0.010), (0.0090, z + 0.010), (0.0090, z - 0.004)], 9, (x, y, 0)), "wood_light", "matte", lift=0.10)
        p.add(turned([(0.0100, z - 0.000), (0.0125, z - 0.002), (0.0125, z - 0.007), (0.0105, z - 0.010), (0.0105, z - 0.024)], 10, (x, y, 0)), "white", "glaze", lift=0.10)
        p.add(turned([(0.0108, z - 0.022), (0.0108, z - 0.060), (0.0084, z - 0.069), (0.0, z - 0.073)], 10, (x, y, 0)), color, "jewel", tones=lambda v, t, way: 0.34 + 0.34 * t)
    for s in (1, -1):   # kenarda yosun
        p.add(melted([orb((0.046, 0.012, 0.020), (s * (w / 2 - 0.060), LIP + 0.002, 0.062), 9, 6), orb((0.026, 0.011, 0.026), (s * (w / 2 - 0.036), LIP + 0.002, 0.048), 8, 6), orb((0.018, 0.010, 0.012), (s * (w / 2 - 0.112), LIP + 0.002, 0.066), 8, 5)], 0.0085, 120), "green", "matte", lift=-0.10)


# --- 10: ejderhanın pençesi tutar; kenarı pulludur ---
def flames(p, w, low, dice):
    _planks(p, dice, w, "wood_dark", -0.06, "wood_dark")
    k = low / -0.240
    for s in (-1, 1):
        x = s * (w / 2 - 0.150)
        leg = [(x, -0.006, -0.120 * k), (x, -0.090, -0.190 * k), (x, -0.186, -0.160 * k), (x, -0.226, -0.072 * k), (x, -0.262, -0.026)]
        toes = [(j * 0.050, 1.0 - 0.10 * abs(j)) for j in (-1, 0, 1)]
        blobs = [wire(leg, [0.060, 0.050, 0.041, 0.037, 0.044], 11, 4), orb((0.068, 0.052, 0.028), (x, -0.272, -0.020), 12, 7)]
        for dx, far in toes:
            blobs.append(wire([(x + dx * 0.7, -0.286, -0.018), (x + dx * 1.15, -0.286 - 0.050 * far, -0.030), (x + dx * 1.30, LIP + 0.006, -0.012)], [0.024, 0.022, 0.018], 8, 3))
        p.add(melted(blobs, 0.0118, 640), "red_dark", "matte", tones=lambda v, t, way: 0.24 + 0.32 * t)
        for dx, far in toes:   # kenarı kavrayan tırnaklar
            q = x + dx * 1.30
            p.add(wire([(q, LIP + 0.006, -0.014), (q, LIP - 0.014, 0.004), (q, LIP - 0.015, 0.034), (q, LIP - 0.006, 0.062)], [0.0140, 0.0125, 0.0090, 0.0020], 8, 3), "black", "glaze", lift=0.16)
        way = wire(leg, 0.001, 3, 6)[0][::3]
        for j in range(5):   # karnının halkaları: aşağıya bakan yüzde
            i = 5 + 4 * j
            q = Vector(way[i])
            ahead = (Vector(way[i + 1]) - Vector(way[i - 1])).normalized()
            front = Vector((1, 0, 0)).cross(ahead)
            front = front if front.z < 0 or front.y < 0 else -front
            r = (0.0530, 0.0478, 0.0430, 0.0400, 0.0386)[j]
            p.add(tube([q + Vector((1, 0, 0)) * sin(b) * r + front * cos(b) * r for b in ((m - 3) * 0.32 for m in range(7))], [0.003, 0.0075, 0.0095, 0.0100, 0.0095, 0.0075, 0.003], 6, 0.7), "gold_dark", "gilt", lift=0.06)
        fire = [(0, 0.120), (0.022, 0.074), (0.046, 0.100), (0.060, 0.040), (0.094, 0.050), (0.088, -0.014), (0.104, -0.046), (0.074, -0.090), (0, -0.112)]
        fire = [(x + a, -0.122 * k + b) for a, b in fire + [(-a, b) for a, b in fire[::-1] if a > 1e-6]]
        p.add(plate(fire, 0.014, 0.005, centre=(x, -0.122 * k)), "iron", "gilt", lift=-0.10)
    spots, gap = _along(w, 0.066, 0.004)
    for row in (1, 0):   # kiremit gibi üst üste binen pullar
        for x, j in spots if row == 0 else [(x + gap / 2, j) for x, j in spots[:-1]]:
            r = gap * 0.50
            top = TOP - 0.003 if row == 0 else 0.052
            deep = 0.040 if row == 0 else 0.044
            scale = [(x - r, top), (x + r, top), (x + r, top - deep * 0.50), (x + r * 0.60, top - deep * 0.84), (x, top - deep), (x - r * 0.60, top - deep * 0.84), (x - r, top - deep * 0.50)]
            p.add(plate(scale, (0.0080 if row == 0 else 0.0050) + 0.0008 * (j % 2), 0.002, (0, LIP + 0.001, 0), centre=(x, top - deep * 0.45)), "red_dark" if (j + row) % 3 else "gold_dark", "matte" if (j + row) % 3 else "gilt", lift=0.04 + 0.05 * (j % 2))


EVERY = {"cat": cat, "goose": goose, "gears": gears, "bat": bat, "lyre": lyre, "helm": helm, "frost": frost, "abacus": abacus, "flasks": flasks, "flames": flames}


def _shelf(name, make, w, low):
    p = Wood(name, smooth=46)
    p.stands = False
    make(p, w, low, random.Random(len(name) * 7 + 3))
    return _done(p, w, low)


CATALOG = {"furniture": {f"shelf_{x}{tail}": (lambda x=x, tail=tail, w=w, low=low, make=make: _shelf(f"shelf_{x}{tail}", make, w, low))
                         for x, make in EVERY.items() for tail, w, low in (("", SHORT, -0.240), ("_large", LONG, -0.280))}}
