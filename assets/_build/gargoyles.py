"""Avluya bakan duvarların çörtenleri: her şatonunki kendinindir. Birinci katın kirişinden dışarı uzanırlar; yağmurlu
şatoda kazın ağzından su dökülür (visuals/ambience/gargoyles.gd).

Başlangıç duvarın yüzüdür: önü -Y, z = 0 konsolun üstü. Aşağıdan, iki metre uzaktan görünürler; yüzleri bu yüzden eğiktir.
Gövdeleri şatonun taşındandır ya da boyalıdır, gözleri karanlıkta parlar.
"""
import random
from math import cos, pi, sin, tau

from clockworks import circle
from doorcases import Open, lid
from gilding import HALF, Piece, Vector, box, curve, finish, leaf, melted, orb, placed, ring, tube, turned, wire
from railings import tone
from talking_doors import Skin
from wells import _put

SIZE = 1.45


def _corbel(p, color="stone", wide=0.44, deep=0.42, lift=0.0, trim=None):
    """Duvardan çıkan kademeli konsol."""
    p.add(box((wide, deep, 0.070), (0, 0.020 - deep / 2, -0.035), 0.016), color, "matte", lift=lift)
    for k, (w, d, z, h) in enumerate(((0.78, 0.74, -0.112, 0.084), (0.58, 0.52, -0.192, 0.076), (0.40, 0.32, -0.258, 0.056))):
        p.add(box((wide * w, deep * d, h), (0, 0.020 - deep * d / 2, z), 0.018), color, "matte", lift=lift - 0.03 * (k + 1))
    p.add(orb((wide * 0.16, deep * 0.15, 0.040), (0, 0.000, -0.300), 8, 5), color, "matte", lift=lift - 0.10)
    if trim:
        p.add(box((wide + 0.014, deep + 0.008, 0.018), (0, 0.020 - deep / 2, -0.060), 0.004), trim, "gilt", lift=0.04)


def _eye(p, at, r, color, way=(0, -1, -0.35), slit=True, glow=0.56):
    """Karanlıkta ışıldayan göz; bebeği aşağı, avluya bakar."""
    at, way = Vector(at), Vector(way).normalized()
    p.add(orb(r, at, 12, 8), color, "flame", tones=lambda v, t, n: glow - 0.16 * max(0.0, (v.z - at.z) / r))
    turn = way.to_track_quat("-Y", "Z").to_euler()
    p.add(placed(orb((r * (0.26 if slit else 0.50), r * 0.20, r * (0.72 if slit else 0.56)), (0, -r * 0.88, 0), 10, 6), at, turn), "black", "glaze", tones=lambda v, t, n: 0.20)
    p.add(orb(r * 0.16, at + way * r * 0.98 + Vector((-r * 0.26, 0, r * 0.34)), 6, 4), "white", "glaze", lift=0.3)


def _lid_over(p, at, r, color, kind="matte", lift=0.05, turn=0.0):
    """Gözün üstüne yarım inmiş kapak: tembel tembel bakar."""
    p.add(placed(turned([(r * 1.10, 0.0), (r * 1.04, r * 0.42), (r * 0.72, r * 0.84), (0, r * 1.10)], 12), at, (0.42, turn, 0)), color, kind, lift=lift)


# --- 1: Miskin Kedi Şatosu ---
def gargoyle_cat():
    """Konsola serilmiş, patilerini sarkıtmış uykulu kedi."""
    p = Piece("gargoyle_cat", smooth=55)
    _corbel(p)
    head = (0, -0.335, 0.315)
    blobs = [orb((0.185, 0.215, 0.165), (0, -0.150, 0.130), 14, 9), orb((0.140, 0.130, 0.130), (0, -0.290, 0.170), 12, 8), orb((0.165, 0.130, 0.128), head, 14, 9)]
    for s in (1, -1):
        blobs += [orb((0.066, 0.060, 0.048), (s * 0.052, -0.446, 0.272), 10, 7), wire([(s * 0.085, -0.318, 0.392), (s * 0.126, -0.330, 0.470), (s * 0.142, -0.334, 0.530)], [0.066, 0.040, 0.007], 9, 2),
                  wire([(s * 0.105, -0.270, 0.100), (s * 0.110, -0.420, 0.040), (s * 0.108, -0.462, -0.060), (s * 0.106, -0.470, -0.120)], [0.060, 0.058, 0.050, 0.054], 9, 2)]
    skin = melted(blobs, 0.0155, 1100)
    p.add(skin, "stone", "matte", lift=0.04)
    face = Skin(skin)
    for x, low in ((-0.036, 0.416), (0.0, 0.400), (0.036, 0.416)):
        p.add(wire([face.at(x, low, 0.000), face.at(x * 1.1, 0.434, 0.001)], [0.004, 0.010], 6, 2), "stone", "matte", lift=-0.24)
    tail = [(0.130, -0.040, 0.090), (0.255, -0.110, 0.060), (0.300, -0.200, -0.050), (0.268, -0.236, -0.190), (0.200, -0.240, -0.258), (0.168, -0.236, -0.205)]
    p.add(wire(tail, [0.050, 0.048, 0.044, 0.040, 0.036, 0.018], 8, 4), "stone", "matte", tones=lambda v, t, way: t - (0.22 if sin((v.x - 1.4 * v.z) * 34) > 0.25 else 0.0))
    for s in (1, -1):
        at = face.at(s * 0.076, 0.340, -0.014)
        _eye(p, at, 0.047, "yellow", (s * 0.10, -1, -0.42))
        p.add(placed(turned([(0.050, 0.012), (0.046, 0.026), (0.030, 0.044), (0, 0.051)], 12), at, (0.34, s * 0.16, 0)), "stone", "matte", lift=0.05)
        p.add(wire([(s * 0.094, -0.372, 0.408), (s * 0.124, -0.366, 0.468)], [0.026, 0.006], 6, 2, squash=0.5), "pink", "matte", lift=0.02)
        for z, drop in ((0.276, 0.012), (0.252, -0.020)):
            p.add(wire([face.at(s * 0.070, z, 0.002), (s * 0.170, -0.470, z + drop), (s * 0.250, -0.440, z + drop * 2.4)], [0.0070, 0.0055, 0.0030], 5, 2), "white", "matte", lift=0.10)
        for k in (-1, 0, 1):   # pati çizgileri
            p.add(orb((0.010, 0.012, 0.026), (s * 0.106 + k * 0.026, -0.514, -0.136), 6, 4), "black", "matte", lift=0.08)
    p.add(orb((0.024, 0.016, 0.016), face.at(0, 0.290, 0.000), 9, 6), "pink", "glaze", lift=0.06)
    p.add(ring(0.128, 0.020, (0, -0.300, 0.206), 18, (0.62, 0, 0), 6), "red", "matte", lift=0.06)
    p.add(orb(0.036, (0, -0.425, 0.168), 10, 7), "gold", lift=0.12)
    return finish([p], reach=0.20)


# --- 2: Kaz Malikânesi ---
def _feathers(p, s, root, rows, color, tip):
    """Duvara doğru açılmış kanadın tüyleri."""
    for count, long, wide, a0, a1, out, lift in rows:
        for k in range(count):
            t = k / (count - 1)
            p.add(placed(leaf(long * (1 - 0.18 * abs(t - 0.4)), wide, 0.016, bend=0.020, ribs=3), (s * root[0], root[1] - out, root[2]), (0.10, s * (a0 + (a1 - a0) * t), 0)), tip if k == 0 else color, "matte", lift=lift + 0.05 * (k % 2))


def gargoyle_goose():
    """Boynunu avluya uzatmış, gagası açık kaz: saçağın suyu ağzından akar."""
    p = Piece("gargoyle_goose", smooth=55)
    _corbel(p)
    neck = [(0, -0.120, 0.180), (0, -0.250, 0.300), (0, -0.370, 0.330), (0, -0.440, 0.300)]
    skin = melted([orb((0.165, 0.200, 0.160), (0, -0.100, 0.140), 14, 9), wire(neck, [0.120, 0.080, 0.070, 0.076], 10, 3), orb((0.092, 0.104, 0.086), (0, -0.450, 0.300), 12, 8)], 0.0145, 760)
    p.add(skin, "stone", "matte", lift=0.10)
    for s in (1, -1):
        _feathers(p, s, (0.120, -0.040, 0.100), ((5, 0.360, 0.110, 0.30, 1.50, 0.000, -0.02), (4, 0.240, 0.096, 0.36, 1.40, 0.026, 0.08)), "stone", "stone")
        _eye(p, (s * 0.066, -0.486, 0.330), 0.027, "yellow", (s * 0.8, -1, -0.3), slit=False)
        p.add(wire([(s * 0.036, -0.505, 0.368), (s * 0.074, -0.498, 0.366), (s * 0.096, -0.470, 0.352)], [0.006, 0.014, 0.006], 6, 2), "stone", "matte", lift=-0.10)
        for k in (-1, 0, 1):   # perdeli ayak, konsolun kenarında
            p.add(wire([(s * 0.100, -0.270, 0.012), (s * 0.100 + k * 0.034, -0.390, 0.014), (s * 0.100 + k * 0.040, -0.424, -0.020)], [0.020, 0.018, 0.008], 6, 2), "orange", "matte", lift=0.04)
    p.add(wire([(0, -0.510, 0.310), (0, -0.580, 0.292), (0, -0.650, 0.262)], [0.056, 0.046, 0.020], 10, 3, squash=0.55), "orange", "glaze", lift=0.06)
    p.add(wire([(0, -0.500, 0.268), (0, -0.560, 0.226), (0, -0.606, 0.184)], [0.048, 0.040, 0.016], 10, 3, squash=0.45), "orange", "glaze", lift=-0.06)
    p.add(orb((0.034, 0.040, 0.022), (0, -0.530, 0.268), 9, 6), "black", "matte", tones=lambda v, t, way: 0.16)
    p.add(ring(0.082, 0.024, (0, -0.330, 0.330), 16, (HALF - 0.16, 0, 0), 7), "red", "matte", lift=0.06)
    for s, long in ((1, 0.150), (-1, 0.120)):
        p.add(placed(leaf(long, 0.070, 0.016, bend=-0.02, ribs=3), (s * 0.020, -0.352, 0.262), (-0.10, pi - s * 0.26, 0)), "red", "matte", lift=0.02)
    return finish([p], reach=0.20)


# --- 3: Saat Kulesi ---
def gargoyle_gears():
    """Gözleri saat kadranı olan pirinç baykuş; altında sarkacı sallanır gibi durur."""
    p = Piece("gargoyle_gears", smooth=45)
    _corbel(p, trim="copper")
    p.add(turned([(0.0, 0.0), (0.128, 0.004), (0.172, 0.080), (0.180, 0.170), (0.160, 0.260), (0.150, 0.300), (0.0, 0.310)], 16, (0, -0.215, 0), squash=(1, 0.94)), "copper", "gilt", lift=0.0)
    for k, (z, n) in enumerate(((0.196, 4), (0.144, 5), (0.092, 4))):   # göğsünün pulları
        for i in range(n):
            a = -HALF + (i - (n - 1) / 2) * 0.34
            p.add(placed(leaf(0.080, 0.070, 0.012, bend=0.004, ribs=2), (cos(a) * 0.176, -0.215 + sin(a) * 0.166, z + 0.040), (0.06, pi, a + HALF)), "gold_dark" if (i + k) % 2 else "gold", "gilt", lift=0.0)
    head = (0, -0.235, 0.390)
    p.add(turned([(0.0, -0.105), (0.120, -0.100), (0.176, -0.060), (0.182, 0.030), (0.150, 0.092), (0.080, 0.118), (0.0, 0.122)], 16, head, squash=(1, 0.84)), "copper", "gilt", lift=0.04)
    for s in (1, -1):
        c = (s * 0.080, -0.380, 0.400)
        face = (HALF + 0.30, 0, s * 0.16)
        p.add(placed(turned([(0.0, 0.0), (0.090, 0.0), (0.094, 0.016), (0.084, 0.030), (0.078, 0.020), (0.0, 0.020)], 18), c, face), "gold", "gilt", lift=0.08)
        p.add(placed(turned([(0.077, 0.0215), (0.0, 0.0215)], 18), c, face), "yellow", "flame", tones=lambda v, t, way: 0.60)
        for k in range(12):
            a = tau * k / 12
            p.add(placed(box((0.007, 0.016, 0.004), (0, 0.062, 0.0245), 0, (0, 0, 0)), c, face) if k == 0 else placed(placed(box((0.007, 0.016, 0.004), (0, 0.062, 0.0245), 0), rot=(0, 0, a)), c, face), "black", "matte", tones=lambda v, t, way: 0.2)
        for a, long in ((0.9 * s, 0.050), (-0.5, 0.034)):
            p.add(placed(placed(box((0.011, long, 0.005), (0, long / 2, 0.0265), 0), rot=(0, 0, a)), c, face), "black", "matte", tones=lambda v, t, way: 0.2)
        p.add(placed(orb(0.013, (0, 0, 0.028), 8, 5), c, face), "gold", "gilt", lift=0.1)
        p.add(wire([(s * 0.060, -0.300, 0.478), (s * 0.130, -0.290, 0.530), (s * 0.176, -0.262, 0.600)], [0.034, 0.030, 0.005], 7, 2, squash=0.55), "gold_dark", "gilt", lift=0.04)
        for k in range(4):   # kanadın sac tüyleri
            p.add(placed(leaf(0.250 - 0.020 * k, 0.086, 0.014, bend=0.012, ribs=3), (s * (0.178 + 0.004 * k), -0.150 - 0.046 * k, 0.262), (0.10 - 0.05 * k, pi - s * 0.12, s * 1.15)), "iron" if k % 2 else "steel", "gilt", lift=-0.06)
        for k in (-1, 0, 1):
            p.add(wire([(s * 0.080 + k * 0.034, -0.330, 0.020), (s * 0.080 + k * 0.040, -0.404, 0.018), (s * 0.080 + k * 0.040, -0.424, -0.040)], [0.018, 0.018, 0.006], 6, 2), "gold", "gilt", lift=0.04)
    p.add(wire([(0, -0.380, 0.372), (0, -0.436, 0.352), (0, -0.448, 0.316)], [0.026, 0.022, 0.003], 8, 2), "gold", "gilt", lift=0.10)
    for a, x in ((0.0, -0.060), (0.3, 0.060)):   # kafasındaki dişliler
        _put(p, Open(placed(tuple(lid([(cos(tau * i / 20) * (0.056 if i % 4 < 2 else 0.044), sin(tau * i / 20) * (0.056 if i % 4 < 2 else 0.044)) for i in range(20)], 0.022, 0.004)), (x, -0.236, 0.505 - 0.008), (-HALF, 0, a))), "gold", "gilt", lift=0.06)
    p.add(tube([(0, -0.250, -0.240), (0, -0.250, -0.470)], 0.011, 6), "gold_dark", "gilt", lift=0.04)
    p.add(placed(turned([(0.0, -0.014), (0.066, -0.012), (0.074, 0.0), (0.066, 0.012), (0.0, 0.016)], 16), (0, -0.250, -0.520), (HALF, 0, 0)), "gold", "gilt", lift=0.08)
    return finish([p], reach=0.20)


# --- 4: Portreler Köşkü ---
def gargoyle_bat():
    """Kanatlarına pelerin gibi sarınmış, koca kulaklı yarasa."""
    p = Piece("gargoyle_bat", smooth=52)
    _corbel(p, "stone", lift=-0.12)
    blobs = [orb((0.150, 0.140, 0.200), (0, -0.220, 0.180), 14, 10), orb((0.156, 0.132, 0.128), (0, -0.290, 0.400), 14, 9), orb((0.062, 0.050, 0.046), (0, -0.410, 0.368), 10, 7)]
    for s in (1, -1):
        blobs.append(wire([(s * 0.090, -0.250, 0.480), (s * 0.166, -0.262, 0.590), (s * 0.196, -0.270, 0.720)], [0.064, 0.056, 0.006], 9, 2, squash=0.6))
    skin = melted(blobs, 0.0155, 1000)
    p.add(skin, "stone", "matte", lift=-0.06)
    face = Skin(skin)
    for s in (1, -1):
        # Kanat: omuzdan inen üç parmak kemiği ve aralarındaki zar; eteği sivri sivri, önde kavuşur
        rows = []
        for k in range(9):
            a = -HALF + s * (1.62 - 0.19 * k)
            bone = k % 4 == 0
            fold = 1.0 if bone else 0.94
            foot = 0.008 if bone else (0.050 if k % 2 else 0.066)
            rows.append(curve([(cos(a) * 0.140, -0.215 + sin(a) * 0.128, 0.340), (cos(a) * 0.206 * fold, -0.215 + sin(a) * 0.196 * fold, 0.200), (cos(a) * 0.200 * fold, -0.215 + sin(a) * 0.200 * fold, foot)], 3))
        n = len(rows[0])
        verts = [v for row in rows for v in row]
        faces = [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for i in range(8) for j in range(n - 1)]
        faces = [f[::-1] for f in faces] if s > 0 else faces
        _put(p, Open((verts, faces)), "blue_dark", "matte", lift=-0.24)
        for row in rows[::4]:
            p.add(tube([v + Vector((v.x * 0.02, -0.003, 0)) for v in row], [0.013, 0.012, 0.011, 0.011, 0.010, 0.009, 0.003][:n], 6), "blue_dark", "matte", lift=0.0)
        p.add(wire([(s * 0.128, -0.318, 0.512), (s * 0.166, -0.306, 0.590), (s * 0.186, -0.296, 0.664)], [0.034, 0.030, 0.004], 7, 2, squash=0.4), "pink", "matte", lift=-0.10)
        _eye(p, face.at(s * 0.062, 0.424, -0.016), 0.038, "amethyst", glow=0.66)
        p.add(wire([face.at(s * 0.026, 0.330, 0.002), face.at(s * 0.027, 0.300, 0.016)], [0.012, 0.002], 6, 2), "white", "glaze", lift=0.2)
        for k in (-1, 0, 1):
            p.add(wire([(s * 0.070 + k * 0.028, -0.350, 0.020), (s * 0.070 + k * 0.032, -0.404, 0.016), (s * 0.070 + k * 0.032, -0.420, -0.044)], [0.015, 0.015, 0.004], 6, 2), "black", "matte", lift=0.10)
    p.add(orb((0.030, 0.020, 0.020), face.at(0, 0.392, 0.002), 9, 6), "pink", "glaze", lift=-0.06)
    p.add(face.line([(-0.046, 0.340), (-0.020, 0.328), (0, 0.336), (0.020, 0.328), (0.046, 0.340)], [0.003, 0.006, 0.006, 0.006, 0.003], 0.002, 5, 2), "black", "matte", lift=-0.06)
    return finish([p], reach=0.20)


# --- 5: Opera Şatosu ---
def gargoyle_lyre():
    """En tiz notada kalmış mermer soprano maskesi; defneden tacı, iki yanında kadife perdesi."""
    p = Piece("gargoyle_lyre", smooth=55)
    _corbel(p, "marble", trim="gold", lift=-0.06)
    skin = melted([orb((0.190, 0.130, 0.235), (0, -0.215, 0.260), 18, 12), orb((0.130, 0.100, 0.100), (0, -0.245, 0.110), 14, 9), orb((0.034, 0.050, 0.056), (0, -0.345, 0.262), 9, 7)]
                  + [orb((0.056, 0.040, 0.046), (s * 0.096, -0.312, 0.214), 10, 7) for s in (1, -1)], 0.0155, 900)
    p.add(skin, "marble", "glaze", lift=-0.02)
    face = Skin(skin)
    p.add(face.patch(0, 0.126, 0.062, 0.078, 0.004, n=18), "black", "matte", tones=lambda v, t, way: 0.14)
    p.add(face.line([(cos(tau * k / 16) * 0.066, 0.126 + sin(tau * k / 16) * 0.082) for k in range(17)], 0.016, 0.004, 7, 2), "red_dark", "glaze", lift=0.12)
    p.add(placed(orb((0.040, 0.024, 0.022), (0, 0, 0), 10, 6), face.at(0, 0.080, 0.006)), "pink", "glaze", lift=-0.02)
    for s in (1, -1):
        p.add(face.line([(s * 0.032, 0.300), (s * 0.066, 0.326), (s * 0.104, 0.318), (s * 0.134, 0.288)], [0.005, 0.013, 0.013, 0.005], 0.003, 6, 3), "black", "glaze", lift=-0.04)
        for k, x in enumerate((0.070, 0.100, 0.128)):   # kirpikler
            p.add(wire([face.at(s * x, 0.322 - 0.012 * k, 0.004), face.at(s * (x + 0.010 + 0.008 * k), 0.292 - 0.014 * k, 0.018)], [0.005, 0.002], 5, 2), "black", "glaze", lift=-0.04)
        p.add(face.line([(s * 0.028, 0.366), (s * 0.070, 0.408), (s * 0.118, 0.398)], [0.006, 0.012, 0.004], 0.003, 6, 3), "gold_dark", "gilt", lift=0.0)
        p.add(face.patch(s * 0.108, 0.214, 0.038, 0.030, 0.004, n=14), "pink", "glaze", tones=lambda v, t, way: 0.60)
        for k in range(6):   # defne
            a = 0.16 + 0.27 * k
            at = Vector((s * sin(a) * 0.178, -0.236 + 0.016 * k, 0.272 + cos(a) * 0.216))
            for e, lean in ((1, 0.70), (-1, -0.34)):
                p.add(placed(leaf(0.112, 0.052, 0.014, bend=0.012, ribs=3), at, (0.28, s * (a - HALF + lean), 0)), "gold", "gilt", lift=0.04 if e > 0 else -0.06)
        # Perde: konsolun yanından sarkan püsküllü kıvrım
        for k in range(4):
            x = s * (0.196 + 0.030 * k)
            p.add(wire([(x, -0.060 - 0.016 * (k % 2), 0.020), (x + s * 0.010, -0.085 - 0.022 * (k % 2), -0.140), (x + s * 0.004, -0.070 - 0.018 * (k % 2), -0.300 + 0.050 * k)], [0.020, 0.030, 0.026], 7, 2), "red", "matte", lift=0.04 - 0.06 * (k % 2))
        p.add(wire([(s * 0.176, -0.118, -0.140), (s * 0.240, -0.140, -0.160), (s * 0.312, -0.110, -0.134)], 0.012, 6, 3), "gold", "gilt", lift=0.10)
        p.add(turned([(0.0, 0.0), (0.020, -0.010), (0.016, -0.030), (0.030, -0.100), (0.0, -0.102)], 9, (s * 0.240, -0.140, -0.168)), "gold", "gilt", lift=0.0)
    p.add(orb((0.030, 0.022, 0.034), (0, -0.300, 0.492), 10, 7), "ruby", "jewel", lift=0.1)
    return finish([p], reach=0.20)


# --- 6: Korsan Kalesi ---
def gargoyle_helm():
    """Konsola sarılmış tek gözü bantlı ahtapot."""
    p, dice = Piece("gargoyle_helm", smooth=58), random.Random(6)
    _corbel(p, "wood", lift=-0.08, trim="iron")
    arms = []
    for x0, path in ((0.10, [(0.150, -0.300, 0.050), (0.262, -0.330, 0.030), (0.290, -0.270, -0.120), (0.250, -0.240, -0.260), (0.300, -0.250, -0.350), (0.356, -0.260, -0.300)]),
                     (-0.10, [(-0.150, -0.300, 0.050), (-0.256, -0.340, 0.020), (-0.268, -0.300, -0.130), (-0.330, -0.280, -0.220), (-0.390, -0.270, -0.150), (-0.346, -0.276, -0.100)]),
                     (0.05, [(0.070, -0.370, 0.040), (0.090, -0.460, 0.010), (0.080, -0.440, -0.140), (0.120, -0.360, -0.240), (0.070, -0.330, -0.330), (0.020, -0.360, -0.290)]),
                     (-0.05, [(-0.070, -0.370, 0.040), (-0.084, -0.462, 0.000), (-0.100, -0.430, -0.130), (-0.050, -0.370, -0.210), (-0.090, -0.330, -0.290), (-0.140, -0.350, -0.250)]),
                     (0.10, [(0.120, -0.140, 0.060), (0.290, -0.120, 0.080), (0.390, -0.120, 0.190), (0.370, -0.130, 0.300), (0.300, -0.140, 0.270)]),
                     (-0.10, [(-0.120, -0.140, 0.060), (-0.280, -0.120, 0.060), (-0.370, -0.130, 0.140), (-0.420, -0.130, 0.250), (-0.480, -0.140, 0.220)])):
        arms.append([(x0, -0.220, 0.110)] + path)
    for path in arms:
        radii = [0.066, 0.058, 0.050, 0.042, 0.032, 0.022, 0.009][-len(path):]
        p.add(wire(path, radii, 8, 3), "orange", "matte", lift=dice.uniform(-0.05, 0.05))
        way = curve(path, 3)
        for k in range(3, len(way) - 2, 2):   # vantuzlar
            r = 0.062 * (1 - k / len(way)) + 0.004
            p.add(orb((r * 0.42, r * 0.30, r * 0.42), way[k] + Vector((0, -r * 0.92, -r * 0.20)), 7, 4), "cream", "matte", lift=0.04)
    skin = melted([orb((0.178, 0.160, 0.140), (0, -0.215, 0.180), 16, 10), orb((0.205, 0.176, 0.205), (0.014, -0.180, 0.385), 16, 11)], 0.0165, 620)
    p.add(skin, "orange", "matte", lift=0.04)
    face = Skin(skin)
    at = face.at(0.078, 0.262, -0.026)
    _eye(p, at, 0.054, "white", slit=False, glow=0.46)
    _lid_over(p, at, 0.057, "orange", lift=0.10, turn=0.14)
    p.add(face.patch(-0.078, 0.264, 0.056, 0.060, 0.012, n=16), "black", "matte", lift=0.04)
    p.add(face.line([(0.186, 0.340), (0.110, 0.352), (0.0, 0.332), (-0.080, 0.300), (-0.160, 0.262)], 0.0095, 0.004, 5, 4), "black", "matte", lift=0.04)
    p.add(face.line([(-0.040, 0.158), (0.0, 0.142), (0.046, 0.160), (0.066, 0.184)], [0.004, 0.009, 0.009, 0.004], 0.002, 6, 3), "red_dark", "matte", lift=-0.10)
    for x, z, r in ((0.100, 0.480, 0.026), (-0.050, 0.520, 0.034), (-0.130, 0.440, 0.022), (0.030, 0.440, 0.018)):
        p.add(face.patch(x, z, r, r, 0.003, n=10), "yellow", "matte", tones=lambda v, t, way: 0.34)
    return finish([p], reach=0.20)


# --- 7: Buz Şatosu ---
def gargoyle_frost():
    """Karlı konsola oturmuş atkılı penguen; altından buz sarkar."""
    p, dice = Piece("gargoyle_frost", smooth=58), random.Random(7)
    _corbel(p)
    snow = melted([orb((0.250, 0.235, 0.052), (0, -0.190, 0.006), 16, 8), orb((0.110, 0.080, 0.056), (0.140, -0.360, 0.000), 12, 7), orb((0.100, 0.076, 0.050), (-0.130, -0.372, -0.004), 12, 7)], 0.0170, 420)
    p.add(snow, "white", "matte", tones=lambda v, t, way: 0.60 + 0.22 * way.z)
    for k in range(9):
        x = -0.200 + 0.050 * k
        long = dice.uniform(0.070, 0.190)
        p.add(wire([(x, -0.392 + 0.018 * (k % 2), -0.020), (x, -0.392 + 0.018 * (k % 2), -0.040 - long)], [0.022, 0.002], 6, 1), "diamond", "glaze", lift=-0.04)
    skin = melted([orb((0.166, 0.150, 0.190), (0, -0.205, 0.220), 16, 11), orb((0.126, 0.118, 0.120), (0, -0.235, 0.440), 14, 10)], 0.0150, 620)
    white = lambda v: v.y < -0.240 and abs(v.x) < 0.116 and v.z < 0.385
    p.add(skin, ["white" if white(sum((skin[0][i] for i in f), Vector()) / len(f)) else "blue_dark" for f in skin[1]], "matte", lift=0.04)
    face = Skin(skin)
    for s in (1, -1):
        p.add(face.patch(s * 0.050, 0.462, 0.040, 0.046, 0.004, n=14), "white", "matte", lift=0.10)
        p.add(orb((0.018, 0.014, 0.022), face.at(s * 0.048, 0.462, 0.008), 9, 6), "black", "glaze", tones=lambda v, t, way: 0.2)
        p.add(orb(0.006, face.at(s * 0.048 - 0.006, 0.470, 0.022), 6, 4), "white", "glaze", lift=0.3)
        p.add(placed(leaf(0.270, 0.112, 0.030, bend=-0.030, ribs=4), (s * 0.150, -0.200, 0.335), (-0.08, pi - s * 0.46, s * 1.0)), "blue_dark", "matte", lift=0.02)
        for k in (-1, 0, 1):
            p.add(wire([(s * 0.078, -0.290, 0.060), (s * 0.084 + k * 0.032, -0.400, 0.062), (s * 0.086 + k * 0.034, -0.424, 0.040)], [0.026, 0.023, 0.010], 7, 2), "orange", "matte", lift=0.04)
    p.add(wire([(0, -0.336, 0.436), (0, -0.392, 0.424), (0, -0.420, 0.408)], [0.032, 0.024, 0.005], 9, 2, squash=0.7), "orange", "glaze", lift=0.06)
    p.add(ring(0.126, 0.036, (0, -0.222, 0.350), 18, (0.10, 0, 0), 7), "red", "matte", lift=0.06)
    p.add(wire([(0.080, -0.330, 0.335), (0.108, -0.372, 0.250), (0.096, -0.374, 0.150)], [0.030, 0.036, 0.032], 7, 2, squash=0.5), "red", "matte", lift=-0.02)
    for s in (1, -1):   # kulaklık
        p.add(placed(turned([(0.0, 0.0), (0.044, 0.004), (0.050, 0.022), (0.030, 0.040), (0.0, 0.042)], 12), (s * 0.110, -0.232, 0.448), (0, s * HALF, 0)), "red", "matte", lift=0.10)
    p.add(wire([(-0.130, -0.232, 0.462), (-0.096, -0.232, 0.560), (0, -0.232, 0.594), (0.096, -0.232, 0.560), (0.130, -0.232, 0.462)], 0.013, 6, 3), "iron", "gilt", lift=0.10)
    return finish([p], reach=0.20)


# --- 8: Oyuncak Şatosu ---
def gargoyle_abacus():
    """Kutusundan yayıyla fırlamış soytarı şapkalı tavşan."""
    p = Piece("gargoyle_abacus", smooth=52)
    _corbel(p, "wood_light", trim="gold")
    half = 0.155
    p.add(box((half * 2, half * 2, 0.240), (0, -0.215, 0.122), 0.016), "blue", "matte", lift=0.02)
    for z in (0.012, 0.232):
        p.add(box((half * 2 + 0.022, half * 2 + 0.022, 0.026), (0, -0.215, z), 0.006), "yellow", "glaze", lift=0.02)
    star_ = [(sin(pi * i / 5) * (0.074 if i % 2 == 0 else 0.034), 0.122 + cos(pi * i / 5) * (0.074 if i % 2 == 0 else 0.034)) for i in range(10)]
    _put(p, Open(placed(tuple(lid(star_, 0.016, 0.005)), (0, -0.215 - half, 0))), "yellow", "glaze", lift=0.06)
    p.add(placed(box((half * 2 + 0.020, 0.026, half * 2), (0, 0, half), 0.008), (0, -0.056, 0.250), (0.30, 0, 0)), "red", "matte", lift=0.04)   # açık kapak
    spring = [(cos(a) * (0.082 - 0.010 * t), -0.215 - 0.150 * t + sin(a) * (0.082 - 0.010 * t), 0.236 + 0.185 * t) for t, a in ((k / 30, tau * 3.0 * k / 30) for k in range(31))]
    p.add(tube(spring, 0.0125, 6), "steel", "gilt", lift=0.06)
    c = Vector((0, -0.380, 0.505))
    q = lambda x, y, z: c + Vector((x, y, z))
    skin = melted([orb((0.128, 0.116, 0.112), c, 14, 10)] + [orb((0.050, 0.044, 0.040), q(s * 0.036, -0.090, -0.034), 10, 7) for s in (1, -1)], 0.0145, 520)
    p.add(skin, "white", "matte", lift=0.02)
    face = Skin(skin)
    p.add(ring(0.096, 0.030, q(0, 0.006, -0.112), 14, (0.2, 0, 0), 6), "yellow", "matte", lift=0.04)
    for k in range(10):   # fırfırlı yaka
        a = tau * k / 10
        p.add(orb((0.034, 0.034, 0.020), q(cos(a) * 0.118, 0.006 + sin(a) * 0.112, -0.118 - 0.022 * sin(a)), 8, 5), ("red", "blue")[k % 2], "matte", lift=0.06)
    for s in (1, -1):
        at = face.at(s * 0.048, 0.528, -0.010)
        p.add(orb((0.026, 0.020, 0.032), at, 10, 7), "black", "glaze", tones=lambda v, t, way: 0.2)
        p.add(orb(0.009, at + Vector((-0.008, -0.019, 0.010)), 6, 4), "white", "glaze", lift=0.3)
        p.add(face.patch(s * 0.088, 0.476, 0.024, 0.018, 0.003, n=12), "pink", "matte", tones=lambda v, t, way: 0.60)
        # Şapkanın iki ucu kulak gibi sarkar, ucunda çıngırak
        horn = [q(s * 0.040, 0.010, 0.080), q(s * 0.120, 0.000, 0.190), q(s * 0.220, -0.020, 0.180), q(s * 0.270, -0.030, 0.090)]
        p.add(wire(horn, [0.074, 0.064, 0.042, 0.014], 9, 3), "red" if s > 0 else "green", "matte", lift=0.04)
        p.add(orb(0.030, horn[-1] + Vector((0, 0, -0.018)), 10, 7), "gold", lift=0.12)
    p.add(wire([q(0, 0.030, 0.070), q(0, 0.070, 0.190), q(0, 0.160, 0.230)], [0.070, 0.050, 0.014], 9, 3), "yellow", "matte", lift=0.04)
    p.add(orb((0.022, 0.018, 0.016), face.at(0, 0.494, 0.004), 9, 6), "pink", "glaze", lift=0.04)
    p.add(face.line([(-0.052, 0.462), (-0.024, 0.444), (0, 0.452), (0.024, 0.444), (0.052, 0.462)], [0.003, 0.006, 0.006, 0.006, 0.003], 0.002, 5, 2), "black", "matte", lift=-0.06)
    p.add(box((0.030, 0.012, 0.026), face.at(0, 0.432, 0.000), 0.003), "white", "glaze", lift=0.2)
    return finish([p], reach=0.20)


# --- 9: Simyacı Şatosu ---
def gargoyle_flasks():
    """Sırtında ışıldayan mantarlar bitmiş koca kurbağa."""
    p, dice = Piece("gargoyle_flasks", smooth=58), random.Random(9)
    _corbel(p)
    blobs = [orb((0.215, 0.215, 0.150), (0, -0.190, 0.140), 16, 10), orb((0.200, 0.150, 0.112), (0, -0.330, 0.225), 16, 10), orb((0.150, 0.100, 0.080), (0, -0.370, 0.130), 12, 8)]
    for s in (1, -1):
        blobs += [orb((0.066, 0.062, 0.064), (s * 0.112, -0.330, 0.330), 10, 7), orb((0.092, 0.130, 0.110), (s * 0.190, -0.130, 0.090), 12, 8),
                  wire([(s * 0.150, -0.310, 0.130), (s * 0.190, -0.390, 0.060), (s * 0.176, -0.430, 0.020)], [0.054, 0.044, 0.040], 8, 2)]
    skin = melted(blobs, 0.0165, 1000)
    p.add(skin, "green", "matte", lift=-0.06)
    face = Skin(skin)
    p.add(face.line([(-0.172, 0.236), (-0.120, 0.206), (-0.050, 0.198), (0, 0.202), (0.050, 0.198), (0.120, 0.206), (0.172, 0.236)], [0.004, 0.011, 0.012, 0.012, 0.012, 0.011, 0.004], 0.002, 6, 3), "black", "matte", lift=0.04)
    for s in (1, -1):
        at = Vector((s * 0.116, -0.366, 0.346))
        _eye(p, at, 0.050, "yellow", slit=False, glow=0.60)
        _lid_over(p, at, 0.054, "green", lift=0.0, turn=s * 0.20)
        p.add(orb((0.008, 0.008, 0.006), face.at(s * 0.022, 0.268, 0.000), 6, 4), "black", "matte", lift=-0.06)
        for k in (-1, 0, 1):
            tip = Vector((s * 0.180 + k * 0.040, -0.440, -0.036))
            p.add(wire([(s * 0.176, -0.420, 0.016), (s * 0.178 + k * 0.034, -0.446, 0.006), tuple(tip)], [0.022, 0.018, 0.016], 6, 2), "green", "matte", lift=0.02)
            p.add(orb(0.021, tip, 8, 5), "emerald", "matte", lift=0.14)
    for _ in range(13):   # siğiller
        x, z = dice.uniform(-0.20, 0.20), dice.uniform(0.245, 0.30) if dice.random() < 0.4 else dice.uniform(0.03, 0.17)
        r = dice.uniform(0.010, 0.019)
        p.add(orb((r, r * 0.8, r), face.at(x, z, 0.000), 7, 4), "green", "matte", lift=0.16)
    for x, y, z, r, color in ((0.060, -0.130, 0.270, 0.078, "amethyst"), (-0.080, -0.160, 0.272, 0.058, "emerald"), (-0.010, -0.060, 0.290, 0.050, "emerald"), (0.170, -0.080, 0.190, 0.046, "amethyst")):
        p.add(wire([(x, y, z - 0.020), (x * 1.06, y, z + r * 1.0)], [r * 0.34, r * 0.24], 7, 1), "cream", "matte", lift=0.0)
        p.add(turned([(r * 0.24, r * 0.92), (r, r * 0.96), (r * 0.92, r * 1.24), (r * 0.56, r * 1.60), (0, r * 1.74)], 12, (x * 1.06, y, z)), color, "flame", tones=lambda v, t, way: 0.50 + 0.10 * way.z)
        for k in range(4):
            a = tau * k / 4 + x * 30
            p.add(orb(r * 0.14, (x * 1.06 + cos(a) * r * 0.66, y + sin(a) * r * 0.66, z + r * 1.50), 6, 4), "cream", "flame", tones=lambda v, t, way: 0.60)
    return finish([p], reach=0.20)


# --- 10: Ejderha Şatosu ---
def gargoyle_flames():
    """Boynuzlu ejderha başı: boğazında köz yanar."""
    p = Piece("gargoyle_flames", smooth=50)
    _corbel(p, "stone", lift=-0.16)
    neck = [(0, 0.012, 0.118), (0, -0.140, 0.230), (0, -0.270, 0.300)]
    blobs = [wire(neck, [0.160, 0.130, 0.110], 12, 3), orb((0.132, 0.130, 0.110), (0, -0.300, 0.320), 14, 9), wire([(0, -0.340, 0.310), (0, -0.470, 0.276), (0, -0.560, 0.262)], [0.096, 0.082, 0.064], 12, 3, squash=0.78)]
    for s in (1, -1):
        blobs += [orb((0.030, 0.034, 0.030), (s * 0.042, -0.590, 0.300), 9, 6), wire([(s * 0.050, -0.350, 0.392), (s * 0.104, -0.330, 0.410), (s * 0.140, -0.260, 0.420)], [0.030, 0.038, 0.020], 8, 2)]
    skin = melted(blobs, 0.0155, 1000)
    p.add(skin, "red_dark", "matte", lift=0.06)
    p.add(melted([wire([(0, -0.240, 0.220), (0, -0.400, 0.150), (0, -0.520, 0.120)], [0.086, 0.066, 0.044], 12, 3, squash=0.55)], 0.0150, 260), "red_dark", "matte", lift=-0.02)   # alt çene
    p.add(wire([(0, -0.330, 0.222), (0, -0.430, 0.188), (0, -0.500, 0.160)], [0.060, 0.046, 0.020], 9, 2, squash=0.40), "flame", "flame", tones=lambda v, t, way: 0.34)
    for s in (1, -1):
        for k in range(4):
            y = -0.400 - 0.048 * k
            p.add(wire([(s * (0.066 - 0.007 * k), y, 0.214 + 0.000 * k), (s * (0.064 - 0.007 * k), y - 0.006, 0.172)], [0.015, 0.002], 6, 1), "white", "glaze", lift=0.14)
            if k < 3:
                p.add(wire([(s * (0.052 - 0.006 * k), y - 0.020, 0.146 - 0.010 * k), (s * (0.052 - 0.006 * k), y - 0.024, 0.186 - 0.010 * k)], [0.013, 0.002], 6, 1), "white", "glaze", lift=0.10)
        _eye(p, (s * 0.094, -0.392, 0.366), 0.030, "flame", (s * 0.7, -1, -0.4), glow=0.30)
        p.add(wire([(s * 0.066, -0.250, 0.400), (s * 0.130, -0.160, 0.500), (s * 0.160, -0.060, 0.560), (s * 0.130, -0.010, 0.660)], [0.042, 0.036, 0.026, 0.004], 8, 3), "gold_dark", "gilt", lift=0.06)
        p.add(orb((0.012, 0.014, 0.012), (s * 0.044, -0.616, 0.308), 7, 5), "flame", "flame", tones=lambda v, t, way: 0.30)
        for k in range(3):   # yüzgeç kulak
            p.add(placed(leaf(0.170 - 0.030 * k, 0.080, 0.014, bend=0.010, ribs=3), (s * 0.112, -0.210 + 0.030 * k, 0.330 - 0.034 * k), (-0.25, s * (1.15 + 0.34 * k), 0)), "orange", "matte", lift=0.04 - 0.05 * k)
        p.add(wire([(s * 0.130, -0.120, 0.110), (s * 0.186, -0.240, 0.090), (s * 0.162, -0.345, 0.040)], [0.060, 0.050, 0.062], 9, 3, squash=0.75), "red_dark", "matte", lift=0.04)
        for k in range(3):
            p.add(wire([(s * (0.110 + 0.050 * k), -0.350, 0.046), (s * (0.110 + 0.054 * k), -0.420, 0.040), (s * (0.110 + 0.054 * k), -0.450, -0.050)], [0.026, 0.025, 0.004], 7, 2), "gold_dark", "gilt", lift=0.0)
    for k in range(5):   # ensesindeki dikenler
        y, z = -0.300 + 0.066 * k, 0.420 - 0.022 * k * (k * 0.5 + 0.6)
        p.add(placed(turned([(0.030, 0.0), (0.020, 0.034), (0.0, 0.092)], 6, squash=(0.5, 1)), (0, y, z), (-0.5, 0, 0)), "orange", "matte", lift=0.08)
    return finish([p], reach=0.20)


def _grown(make):
    """Aşağıdan rahat seçilsinler diye çizildikten sonra büyütülürler; yukarıdaki ölçüler büyümeden öncekidir."""
    parts = make()
    for p in parts:
        p.verts = [v * SIZE for v in p.verts]
    return parts


CATALOG = {"decor": {f.__name__: (lambda f=f: _grown(f)) for f in (gargoyle_cat, gargoyle_goose, gargoyle_gears, gargoyle_bat, gargoyle_lyre, gargoyle_helm, gargoyle_frost, gargoyle_abacus, gargoyle_flasks, gargoyle_flames)}}
