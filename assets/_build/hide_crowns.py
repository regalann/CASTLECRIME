"""Saklanılan dolabın tacı ve ayakları: her şatonunki kendinindir (visuals/rooms/hiding_looks.gd). Dolabın ay oymalı
alınlığının (hideaways.hide_wardrobe içindeki wardrobe_crest) yerine geçerler; gövdesi, kapakları ve çarpışması aynı kalır.

Ölçüler dolabın kendi yerindedir: önü -Y, kornişin üstü z = 2,26, yüzü y = -0,44. Kapakların üstü 2,14'te, altı 0,10'dadır ve
öne açılır; o aralıkta önde hiçbir şey durmaz. Süs oyulmuş ve boyanmış mobilya gibidir: gerçek hayvan ya da ganimet
sanılmasın.
"""
import random
from math import cos, pi, sin, tau

from clockworks import circle, plate
from doorcases import Open, lid
from gilding import HALF, Piece, Vector, box, curve, cylinder, finish, leaf, melted, orb, placed, ring, slab, spiral, tube, turned, wire
from railings import tone
from talking_doors import Skin
from wells import _cog, _put

TOP = 2.258     # kornişin üstü
FACE = -0.372   # alınlığın ortası
NOSE = -0.440   # kornişin önü


def _smooth(points, steps=4, closed=True):
    return [(v.x, v.z) for v in curve([(x, 0, z) for x, z in points], steps, closed)]


def _mirrored(half):
    """Sağ yarısı verilen alınlığın tümü."""
    return half + [(-x, z) for x, z in half[::-1] if x > 1e-6]


def _board(p, outline, color="wood", deep=0.070, edge=0.012, y=FACE + 0.030, kind="matte", lift=0.02, centre=(0, 2.33)):
    """Alınlığın tahtası: önü pahlı, arkası düz."""
    p.add(plate(outline, deep, edge, (0, y, 0), centre=centre), color, kind, lift=lift)


def _feet(p, make):
    """Öndeki iki ayağa; `make(s)` başlangıcı köşenin yerde, yüzünde olan şekiller ekler."""
    for s in (1, -1):
        make(s, lambda x, y, z: (s * (0.520 + x), -0.420 + y, z))


def _done(p, reach):
    """Açılan kapaklar ayakların üstünden geçer: kapağın altı 0,10 m'dedir."""
    low = [i for i, v in enumerate(p.verts) if v.z < 1.0]
    tall = max(p.verts[i].z for i in low)
    for i in low:
        p.verts[i].z *= min(0.094 / tall, 1.0)
    return finish([p], reach=reach)


def _toes(p, s, at, color, claw=None, kind="matte", size=1.0, spread=0.034, lift=0.04):
    """Üç parmaklı yassı pati; tırnağı varsa öne uzar."""
    p.add(melted([orb((0.088 * size, 0.070 * size, 0.046), at(0, -0.018, 0.040), 12, 7)]
                 + [orb((0.032 * size, 0.040 * size, 0.032), at(k * spread, -0.066 * size, 0.032), 9, 6) for k in (-1, 0, 1)], 0.0125, 300), color, kind, lift=lift)
    if claw:
        for k in (-1, 0, 1):
            p.add(wire([at(k * spread * 1.06, -0.084 * size, 0.040), at(k * spread * 1.16, -0.118 * size, 0.034), at(k * spread * 1.20, -0.134 * size, 0.008)], [0.015, 0.012, 0.002], 6, 2), claw[0], claw[1], lift=0.08)


# --- 1: Miskin Kedi Şatosu ---
def crown_cat():
    """Dolabın kendisi kedi olur: kulaklar, uykulu oyma yüz, pati ayaklar, boynunda çıngırak."""
    p = Piece("crown_cat", smooth=46)
    brow = _mirrored(_smooth([(0, 2.452), (0.120, 2.446), (0.230, 2.424), (0.275, 2.420)], 3, False)[:-1]
                     + _smooth([(0.275, 2.420), (0.350, 2.520), (0.440, 2.620), (0.500, 2.668)], 3, False)[:-1]
                     + _smooth([(0.500, 2.668), (0.546, 2.560), (0.572, 2.420), (0.566, 2.250)], 3, False))
    _board(p, brow, "wood", 0.084, 0.014, centre=(0, 2.28))
    for s in (1, -1):
        ear = _smooth([(s * 0.345, 2.408), (s * 0.420, 2.506), (s * 0.486, 2.584), (s * 0.512, 2.500), (s * 0.528, 2.396), (s * 0.440, 2.376)], 2)
        _put(p, Open(placed(tuple(lid(ear, 0.016, 0.008)), (0, FACE - 0.050, 0))), "pink", "matte", lift=0.04)
        # Uykulu göz: aşağı kıvrık kapak, üç kirpik
        eye = [(s * 0.100, 2.372), (s * 0.140, 2.346), (s * 0.186, 2.342), (s * 0.228, 2.366)]
        p.add(wire([(x, FACE - 0.058, z) for x, z in eye], [0.006, 0.013, 0.013, 0.006], 7, 3), "black", "glaze", lift=-0.06)
        for x, z, dx in ((0.134, 2.346, -0.010), (0.168, 2.340, 0.004), (0.202, 2.348, 0.018)):
            p.add(wire([(s * x, FACE - 0.058, z), (s * (x + dx), FACE - 0.062, z - 0.032)], [0.006, 0.0025], 5, 1), "black", "glaze", lift=-0.06)
        for k, (z, drop) in enumerate(((2.338, 0.018), (2.316, 0.000), (2.294, -0.016))):
            p.add(wire([(s * 0.262, FACE - 0.056, z), (s * 0.360, FACE - 0.078, z + drop * 0.6), (s * 0.470, FACE - 0.072, z + drop * 1.6)], [0.0085, 0.0070, 0.0035], 6, 2), "white", "matte", lift=0.06)
        muzzle = orb((0.062, 0.034, 0.040), (s * 0.046, FACE - 0.054, 2.310), 12, 8)
        p.add(muzzle, "cream", "matte", lift=0.04)
    p.add(orb((0.034, 0.024, 0.022), (0, FACE - 0.084, 2.338), 10, 7), "pink", "glaze", lift=0.0)
    for x, high in ((-0.060, 0.050), (0, 0.070), (0.060, 0.050)):   # alnındaki çizgiler
        p.add(wire([(x, FACE - 0.056, 2.440 - abs(x) * 0.16), (x * 0.86, FACE - 0.057, 2.440 - high)], [0.014, 0.005], 6, 2), "wood_dark", "matte", lift=0.04)
    # Tasma: korniş boyunca kırmızı bant, ortasında çıngırak
    p.add(box((1.272, 0.014, 0.030), (0, NOSE - 0.005, 2.240), 0.005), "red", "matte", lift=0.04)
    for k in range(9):
        p.add(orb((0.0085, 0.006, 0.0085), (-0.520 + 0.130 * k, NOSE - 0.012, 2.240), 7, 4) if k != 4 else orb(0.036, (0, NOSE - 0.030, 2.206), 12, 8), "gold", "gilt", lift=0.08)
    p.add(box((0.050, 0.008, 0.007), (0, NOSE - 0.066, 2.200), 0.002), "black", "matte", lift=-0.1)
    _feet(p, lambda s, at: _toes(p, s, at, "cream"))
    return _done(p, 0.18)


# --- 2: Kaz Malikânesi ---
def crown_goose():
    """Kıvrık alınlığın iki ucu kaz boynudur; ortasında buğday demeti, ayakları perdelidir."""
    p = Piece("crown_goose", smooth=50)
    dice = random.Random(2)
    low = _mirrored(_smooth([(0, 2.372), (0.110, 2.360), (0.220, 2.318), (0.360, 2.300), (0.520, 2.306), (0.566, 2.290)], 3, False) + [(0.566, 2.250)])
    _board(p, low, "wood", 0.070)
    for s in (1, -1):
        neck = [(s * 0.190, FACE, 2.300), (s * 0.330, FACE, 2.330), (s * 0.440, FACE, 2.420), (s * 0.416, FACE, 2.540), (s * 0.452, FACE, 2.640)]
        skin = melted([wire(neck, [0.052, 0.066, 0.056, 0.042, 0.046], 12, 4), orb((0.070, 0.054, 0.056), (s * 0.476, FACE, 2.652), 12, 8)], 0.0125, 560)
        p.add(skin, "white", "matte", lift=0.04)
        p.add(wire([(s * 0.520, FACE, 2.654), (s * 0.572, FACE, 2.644), (s * 0.628, FACE, 2.622)], [0.036, 0.028, 0.012], 9, 2, squash=0.8), "orange", "glaze", lift=0.06)
        p.add(tube([(s * 0.536, FACE - 0.026, 2.636), (s * 0.620, FACE - 0.012, 2.616)], 0.0035, 5), "red_dark", "matte", lift=-0.1)
        for y in (-1, 1):
            p.add(orb((0.012, 0.007, 0.014), (s * 0.486, FACE + y * 0.052, 2.668), 8, 5), "black", "glaze", tones=tone(0.16, 0.0))
        p.add(ring(0.050, 0.014, (s * 0.418, FACE, 2.560), 14, (0, s * 0.10, 0), 6), "blue", "matte", lift=0.06)
        for turn, long in ((-0.5, 0.110), (0.24, 0.130)):   # fiyongun ucu
            p.add(placed(leaf(long, 0.042, 0.012, ribs=3), (s * 0.404, FACE - 0.050, 2.552), (0.10, pi + s * turn, 0)), "blue", "matte", lift=0.0)
        for k in range(4):   # boynun dibindeki kanat tüyleri
            p.add(placed(leaf(0.170 - 0.022 * k, 0.062, 0.016, bend=0.010, ribs=3), (s * (0.380 - 0.030 * k), FACE - 0.052 - 0.006 * k, 2.376 - 0.014 * k), (0.06, -s * (1.20 + 0.10 * k), 0)), "white", "matte", lift=-0.06 + 0.05 * (k % 2))
    # Buğday demeti
    for k in range(11):
        lean = (k - 5) * 0.135 + dice.uniform(-0.03, 0.03)
        long = 0.250 - 0.010 * abs(k - 5) + dice.uniform(-0.012, 0.012)
        y = FACE - 0.058 - 0.010 * (k % 3)
        foot, top = Vector((sin(lean) * 0.060, y, 2.392)), Vector((sin(lean) * long, y - 0.004, 2.392 + cos(lean) * long))
        p.add(tube([(-foot.x * 1.1, y, 2.290), foot, foot.lerp(top, 0.55)], 0.0055, 5), "yellow", "matte", lift=-0.10)
        way = (top - foot).normalized()
        for j in range(5):
            at = foot.lerp(top, 0.52 + 0.115 * j)
            for e in (1, -1):
                p.add(placed(orb((0.011, 0.009, 0.021), (0, 0, 0), 6, 4), at + Vector((way.z * e * 0.010, 0, -way.x * e * 0.010)), (0, lean + e * 0.45, 0)), "yellow", "matte", lift=0.02 + 0.06 * (j % 2))
        p.add(wire([top, top + way * 0.034], [0.005, 0.001], 5, 1), "yellow", "matte", lift=0.12)
    p.add(box((0.086, 0.060, 0.030), (0, FACE - 0.066, 2.384), 0.010), "blue", "matte", lift=0.06)
    for s in (1, -1):
        p.add(placed(leaf(0.110, 0.060, 0.016, ribs=3), (s * 0.014, FACE - 0.098, 2.384), (0, s * 1.15, 0)), "blue", "matte", lift=0.10)
        p.add(placed(leaf(0.110, 0.040, 0.012, ribs=3), (s * 0.010, FACE - 0.096, 2.378), (0, pi - s * 0.36, 0)), "blue", "matte", lift=-0.02)
    p.add(orb(0.017, (0, FACE - 0.104, 2.384), 8, 5), "blue", "matte", lift=0.14)

    def web(s, at):
        p.add(wire([at(0, 0.010, 0.082), at(0, -0.014, 0.060), at(0, -0.030, 0.030)], [0.040, 0.030, 0.026], 8, 2), "orange", "matte", lift=0.0)
        rim = [(-0.030, 0.0), (-0.074, -0.090), (-0.040, -0.082), (0.0, -0.112), (0.040, -0.082), (0.074, -0.090), (0.030, 0.0)]
        p.add(placed(slab([(x, y) for x, y in rim], 0.022), at(0, 0.0, 0.013), (-HALF, 0, 0)), "orange", "matte", lift=-0.04)
        for k in (-1, 0, 1):
            p.add(wire([at(0, -0.020, 0.034), at(k * 0.070, -0.088 - 0.020 * (k == 0), 0.020)], [0.018, 0.010], 6, 1), "orange", "matte", lift=0.08)
    _feet(p, web)
    return _done(p, 0.18)


# --- 3: Saat Kulesi ---
def crown_gears():
    """Buhar göstergesi, birbirine geçen dişliler, vanalı bakır borular."""
    p = Piece("crown_gears", smooth=40)
    base = _mirrored([(0, 2.330), (0.500, 2.330), (0.540, 2.300), (0.566, 2.300), (0.566, 2.250)])
    _board(p, base, "copper", 0.064, 0.008, kind="gilt", lift=-0.04)
    for k in range(8):
        p.add(orb((0.012, 0.008, 0.012), (-0.490 + 0.140 * k, FACE - 0.036, 2.292), 7, 4), "gold", "gilt", lift=0.08)
    dial = (0, FACE - 0.010, 2.452)
    p.add(placed(turned([(0, -0.044), (0.166, -0.044), (0.172, -0.020), (0.172, 0.030), (0.160, 0.046), (0.146, 0.046), (0.138, 0.030), (0, 0.030)], 28), dial, (HALF, 0, 0)), "gold", "gilt", lift=0.04)
    put = lambda shape, out: placed(placed(shape, (0, 0, out)), dial, (HALF, 0, 0))
    p.add(put(turned([(0.137, 0.0), (0, 0.0)], 24), 0.0318), "cream", "matte", tones=tone(0.66, 0.0))
    for a0, a1, color in ((-2.20, -0.55, "green"), (-0.50, 0.85, "yellow"), (0.90, 2.20, "ruby")):   # yay yay boyalı ölçek
        arc = [(sin(a0 + (a1 - a0) * k / 8), cos(a0 + (a1 - a0) * k / 8)) for k in range(9)]
        outline = [(x * 0.120, z * 0.120) for x, z in arc] + [(x * 0.092, z * 0.092) for x, z in arc[::-1]]
        p.add(placed(slab(outline, 0.004), (dial[0], dial[1] - 0.0345, dial[2])), color, "matte", tones=tone(0.50, 0.0))
    p.add(placed(slab([(-0.011, -0.034), (0.011, -0.034), (0.003, 0.104), (-0.003, 0.104)], 0.006), (dial[0], dial[1] - 0.041, dial[2]), (0, -0.95, 0)), "black", "matte", tones=tone(0.2, 0.0))
    p.add(placed(orb((0.018, 0.018, 0.010), (0, 0, 0), 10, 5), (dial[0], dial[1] - 0.045, dial[2]), (HALF, 0, 0)), "gold", "gilt", lift=0.1)
    for s in (1, -1):
        big, small = (s * 0.262, FACE - 0.006, 2.420), (s * 0.420, FACE + 0.011, 2.372)
        _cog(p, 12, 0.098, 0.024, 0.036, big, "gold_dark", 0.0, 5, rot=(0, 0, 0))
        _cog(p, 8, 0.060, 0.022, 0.032, small, "copper", 0.24, 4, rot=(0, 0, 0))
        # Köşedeki boru: dolabın tepesinden çıkar, öne kıvrılıp kornişe iner
        pipe = [(s * 0.545, 0.180, TOP - 0.02), (s * 0.545, 0.180, 2.460), (s * 0.545, 0.060, 2.540), (s * 0.545, -0.180, 2.540), (s * 0.545, FACE + 0.014, 2.470), (s * 0.545, FACE + 0.014, 2.290)]
        p.add(wire(pipe, 0.036, 12, 4), "copper", "gilt", lift=0.04)
        for at, rot in (((s * 0.545, 0.180, 2.290), (0, 0, 0)), ((s * 0.545, -0.060, 2.5445), (HALF, 0, 0)), ((s * 0.545, FACE + 0.014, 2.420), (0, 0, 0)), ((s * 0.545, FACE + 0.014, 2.316), (0, 0, 0))):
            p.add(placed(turned([(0.036, -0.018), (0.050, -0.014), (0.050, 0.014), (0.036, 0.018)], 12), at, rot), "gold", "gilt", lift=0.0)
    valve = (0.545, FACE - 0.046, 2.420)
    p.add(placed(turned([(0.012, -0.034), (0.012, 0.014), (0.020, 0.018), (0.0, 0.024)], 8), valve, (HALF, 0, 0)), "gold", "gilt", lift=0.06)
    p.add(placed(ring(0.044, 0.0095, (0, 0, 0.006), 16, tube_sides=6), valve, (HALF, 0, 0)), "ruby", "glaze", lift=0.06)
    for k in range(2):
        p.add(placed(placed(box((0.010, 0.076, 0.008), (0, 0, 0.006), 0.002), rot=(0, 0, HALF * k)), valve, (HALF, 0, 0)), "ruby", "glaze", lift=0.0)
    p.add(turned([(0.0, 0.0), (0.022, 0.0), (0.030, 0.020), (0.018, 0.034), (0.018, 0.064), (0.030, 0.072), (0.014, 0.096), (0.0, 0.100)], 12, (-0.545, FACE + 0.014, 2.500)), "gold", "gilt", lift=0.06)   # düdük
    # Perçinli ayak: yaylı pirinç ayak
    def foot(s, at):
        p.add(turned([(0.0, 0.0), (0.072, 0.0), (0.078, 0.012), (0.066, 0.030), (0.040, 0.036), (0.040, 0.060), (0.062, 0.066), (0.062, 0.084), (0.0, 0.086)], 14, at(0, -0.010, 0)), "gold", "gilt", lift=0.02)
        p.add(ring(0.046, 0.0075, at(0, -0.010, 0.048), 14, tube_sides=5), "steel", "gilt", lift=0.06)
    _feet(p, foot)
    return _done(p, 0.16)


# --- 4: Portreler Köşkü ---
def crown_bat():
    """Kanatlarını bütün dolaba açmış oyma yarasa; ayakları pençedir."""
    p = Piece("crown_bat", smooth=48)
    for s in (1, -1):
        tips = [(0.060, 2.400), (0.150, 2.520), (0.300, 2.640), (0.400, 2.624), (0.520, 2.560), (0.606, 2.420), (0.600, 2.300), (0.566, 2.252)]
        top = _smooth(tips, 3, False)
        low = []
        for a, b, dip in (((0.566, 2.252), (0.420, 2.250), 0.052), ((0.420, 2.250), (0.270, 2.250), 0.048), ((0.270, 2.250), (0.120, 2.250), 0.040)):
            low += [(a[0] + (b[0] - a[0]) * t, 2.252 + dip * sin(pi * t)) for t in (0.18, 0.36, 0.5, 0.64, 0.82, 1.0)]
        wing = [(s * x, z) for x, z in top + low + [(0.060, 2.252)]]
        p.add(plate(wing[::s], 0.050, 0.010, (0, FACE + 0.028, 0), centre=(s * 0.34, 2.40)), "amethyst", "matte", lift=-0.16)
        p.add(wire([(s * x, FACE - 0.026, z) for x, z in tips[:-1]], [0.026, 0.024, 0.022, 0.018, 0.016, 0.013, 0.008], 8, 3), "blue_dark", "matte", lift=0.06)
        for x, z in ((0.420, 2.262), (0.270, 2.262), (0.545, 2.262)):   # parmak kemikleri
            p.add(wire([(s * 0.300, FACE - 0.026, 2.636), (s * (0.300 + (x - 0.300) * 0.62), FACE - 0.034, 2.470), (s * x, FACE - 0.026, z)], [0.016, 0.012, 0.005], 6, 3), "blue_dark", "matte", lift=0.04)
        p.add(wire([(s * 0.300, FACE - 0.026, 2.630), (s * 0.306, FACE - 0.034, 2.680), (s * 0.284, FACE - 0.040, 2.706)], [0.016, 0.013, 0.002], 7, 2), "gold", "gilt", lift=0.08)
    blobs = [orb((0.086, 0.070, 0.110), (0, FACE - 0.030, 2.360), 12, 9), orb((0.092, 0.074, 0.080), (0, FACE - 0.046, 2.486), 12, 9), orb((0.040, 0.034, 0.028), (0, FACE - 0.110, 2.462), 9, 6)]
    for s in (1, -1):
        blobs.append(wire([(s * 0.050, FACE - 0.030, 2.540), (s * 0.096, FACE - 0.030, 2.610), (s * 0.112, FACE - 0.030, 2.690)], [0.040, 0.034, 0.005], 9, 2, squash=0.6))
    skin = melted(blobs, 0.0120, 760)
    p.add(skin, "blue_dark", "matte", lift=0.0)
    face = Skin(skin)
    for s in (1, -1):
        p.add(wire([(s * 0.074, FACE - 0.050, 2.560), (s * 0.096, FACE - 0.054, 2.610), (s * 0.106, FACE - 0.050, 2.650)], [0.020, 0.018, 0.003], 7, 2, squash=0.4), "pink", "matte", lift=-0.10)
        p.add(orb((0.021, 0.014, 0.024), face.at(s * 0.040, 2.500, -0.004), 10, 7), "amethyst", "flame", tones=tone(0.50, 0.0))
        p.add(orb((0.008, 0.006, 0.014), face.at(s * 0.040, 2.500, 0.010), 7, 5), "black", "glaze", tones=tone(0.16, 0.0))
        p.add(wire([face.at(s * 0.016, 2.446, 0.002), face.at(s * 0.016, 2.424, 0.010)], [0.008, 0.0015], 6, 1), "white", "glaze", lift=0.2)
        for k in (-1, 0, 1):   # kornişi tutan ayakları
            x = s * 0.056 + k * 0.022
            p.add(wire([(x, FACE - 0.060, 2.272), (x, NOSE - 0.016, 2.272), (x, NOSE - 0.022, 2.236)], [0.012, 0.012, 0.003], 6, 2), "gold", "gilt", lift=0.04)
    p.add(orb((0.018, 0.012, 0.012), face.at(0, 2.478, 0.002), 8, 5), "pink", "glaze", lift=-0.04)
    for k in range(3):   # göğsünün tüyleri
        for i in range(3 - k % 2):
            x = (i - (2 - k % 2) / 2) * 0.034
            p.add(placed(leaf(0.046, 0.030, 0.008, ribs=2), face.at(x, 2.400 - 0.034 * k, 0.002), (0.04, pi, 0)), "amethyst", "matte", lift=0.04)
    _feet(p, lambda s, at: _toes(p, s, at, "blue_dark", ("gold", "gilt")))
    return _done(p, 0.18)


# --- 5: Opera Şatosu ---
def _mask(p, at, lean, glad, color):
    face = _smooth([(0.0, 0.118), (0.082, 0.110), (0.118, 0.060), (0.106, -0.034), (0.058, -0.112), (0.0, -0.138), (-0.058, -0.112), (-0.106, -0.034), (-0.118, 0.060), (-0.082, 0.110)], 2)
    from doorcases import dome, flat
    put = lambda shape: Open(placed(tuple(shape), at, (0, lean, 0)))
    _put(p, put(dome(face, 0.050, 0.034, (0, 0.0), (1.0, 0.72))), color, "glaze" if glad else "gilt", tones=tone(0.56, 0.20) if glad else None)
    way, holes = 1 if glad else -1, []
    for s in (-1, 1):
        holes.append([(s * (0.050 + 0.029 * cos(t)), 0.036 + way * 0.020 * sin(t) * (1.0 if sin(t) > 0 else -0.35)) for t in (tau * k / 8 for k in range(8))])
    grin = [(a, -0.050 - way * 0.027 * (1 - (a / 0.056) ** 2) + 0.010 * way) for a in (-0.056, -0.032, 0.0, 0.032, 0.056)]
    holes.append(grin + [(a, b + way * (0.024 if abs(a) < 0.048 else 0.008)) for a, b in grin[::-1]])
    _put(p, put(flat(holes, 0.0860)), "black", "matte", tones=tone(0.16, 0.0))
    if glad:
        for s in (1, -1):
            _put(p, put(flat([[(s * 0.080 + cos(tau * k / 10) * 0.018, -0.012 + sin(tau * k / 10) * 0.013) for k in range(10)]], 0.0835)), "pink", "matte", tones=tone(0.58, 0.0))


def crown_lyre():
    """Yaldızlı istiridye, önünde gülen ve ağlayan maske; köşelerinde püsküllü kadife."""
    p = Piece("crown_lyre", smooth=46)
    base = _mirrored(_smooth([(0, 2.330), (0.200, 2.326), (0.360, 2.300), (0.480, 2.312), (0.560, 2.340)], 3, False) + [(0.580, 2.330), (0.566, 2.250)])
    _board(p, base, "wood_dark", 0.066, lift=0.06)
    p.add(tube([(x, FACE - 0.040, z) for x, z in sorted(base) if z > 2.26], 0.012, 6), "gold", "gilt", lift=0.06)
    for k in range(9):   # istiridyenin dilimleri
        a = (k - 4) * 0.335
        long = 0.400 - 0.022 * abs(k - 4)
        rib = [(-0.018, 0), (-0.066, long * 0.76), (-0.050, long * 0.94), (0, long), (0.050, long * 0.94), (0.066, long * 0.76), (0.018, 0)]
        p.add(placed(plate(rib, 0.034 + 0.010 * (k % 2), 0.012, centre=(0, long * 0.6)), (0, FACE + 0.020 - 0.0012 * k, 2.318), (0, a, 0)), "gold" if k % 2 == 0 else "gold_dark", "gilt", lift=0.0)
    p.add(tube([(sin((k - 4) * 0.335) * (0.330 - 0.018 * abs(k - 4)), FACE - 0.020, 2.318 + cos((k - 4) * 0.335) * (0.330 - 0.018 * abs(k - 4))) for k in range(9)], 0.008, 5), "gold", "gilt", lift=0.10)
    _mask(p, (-0.102, FACE - 0.057, 2.410), -0.20, True, "cream")
    _mask(p, (0.118, FACE - 0.030, 2.404), 0.24, False, "gold_dark")
    for s in (1, -1):
        # Kadife: ortadan köşeye sarkan iki kıvrım
        for a, b, drop, y in ((0.215, 0.400, 0.060, -0.052), (0.390, 0.560, 0.050, -0.046)):
            for k in range(3):
                path = [(s * (a + (b - a) * t), FACE + y - 0.010 * k, 2.392 - 0.020 * k - (drop + 0.022 * k) * sin(pi * t) - 0.050 * (a + (b - a) * t - 0.215)) for t in (0, 0.25, 0.5, 0.75, 1)]
                p.add(wire(path, [0.012, 0.022, 0.026, 0.022, 0.012], 7, 2), "red", "matte", lift=0.06 - 0.07 * (k % 2))
        for x, z in ((0.215, 2.396), (0.395, 2.386), (0.562, 2.376)):
            p.add(orb((0.024, 0.022, 0.024), (s * x, FACE - 0.072, z), 10, 7), "gold", "gilt", lift=0.08)
        p.add(turned([(0.0, 0.0), (0.016, -0.006), (0.013, -0.024), (0.026, -0.096), (0.0, -0.098)], 9, (s * 0.562, FACE - 0.076, 2.360)), "gold", "gilt", lift=0.0)
        p.add(turned([(0.030, 0.0), (0.040, 0.012), (0.024, 0.026), (0.020, 0.036), (0.044, 0.062, 0.16), (0.052, 0.090, 0.20), (0.034, 0.118, 0.14), (0.0, 0.132)], 16, (s * 0.545, FACE + 0.010, 2.332), lobes=8), "gold", "gilt", lift=0.02)

    def scroll(s, at):   # kıvrımlı yaldız ayak
        p.add(wire([at(0.0, 0.020, 0.080), at(0, -0.030, 0.076), at(0, -0.074, 0.050), at(0, -0.066, 0.016), at(0, -0.030, 0.018), at(0, -0.034, 0.040)], [0.034, 0.032, 0.028, 0.024, 0.018, 0.012], 9, 3), "gold", "gilt", lift=0.02)
        for k in (-1, 1):
            p.add(placed(leaf(0.090, 0.046, 0.014, ribs=3), at(k * 0.022, -0.010, 0.074), (-0.9, k * 1.1, 0)), "gold_dark", "gilt", lift=0.06)
    _feet(p, scroll)
    return _done(p, 0.18)


# --- 6: Korsan Kalesi ---
def _plait(p, path, r, color, lift=0.0, turns=5.0, strands=2):
    """Burulmuş kalın halat."""
    way = curve(path, 6)
    n = len(way) - 1
    for s in range(strands):
        line = []
        for i, q in enumerate(way):
            ahead = (way[min(i + 1, n)] - way[max(i - 1, 0)]).normalized()
            side = ahead.cross(Vector((0, 1, 0))).normalized()
            a = tau * (turns * i / n + s / strands)
            line.append(q + side * cos(a) * r * 0.52 + ahead.cross(side) * sin(a) * r * 0.52)
        p.add(tube(line, r * 0.66, 6), color, "matte", lift=lift + 0.06 * s)


def crown_helm():
    """Üç köşeli şapkalı kurukafa, arkasında çapraz kemikler; korniş halatla bağlı, ayakları gülledir."""
    p = Piece("crown_helm", smooth=50)
    low = _mirrored(_smooth([(0, 2.360), (0.160, 2.352), (0.300, 2.310), (0.440, 2.316), (0.540, 2.300)], 3, False) + [(0.566, 2.280), (0.566, 2.250)])
    _board(p, low, "wood_dark", 0.064, lift=0.04)
    for s in (1, -1):   # kemikler
        a, b = Vector((-s * 0.300, FACE - 0.044 - 0.012 * s, 2.320)), Vector((s * 0.330, FACE - 0.044 - 0.012 * s, 2.600))
        p.add(wire([a, a.lerp(b, 0.5), b], [0.028, 0.022, 0.028], 9, 3), "cream", "matte", lift=0.0)
        way = (b - a).normalized()
        side = Vector((-way.z, 0, way.x))
        for end, out in ((a, -1), (b, 1)):
            for e in (1, -1):
                p.add(orb((0.040, 0.034, 0.040), end + way * out * 0.014 + side * e * 0.030, 10, 7), "cream", "matte", lift=0.06)
    skin = melted([orb((0.132, 0.104, 0.118), (0, FACE - 0.072, 2.460), 14, 10), orb((0.090, 0.076, 0.064), (0, FACE - 0.090, 2.360), 12, 8)]
                  + [orb((0.040, 0.034, 0.032), (s * 0.084, FACE - 0.128, 2.408), 9, 6) for s in (1, -1)], 0.0125, 760)
    p.add(skin, "white", "matte", lift=0.0)
    face = Skin(skin)
    for s in (1, -1):
        p.add(face.patch(s * 0.054, 2.450, 0.036, 0.038, 0.003, n=16), "black", "matte", tones=tone(0.14, 0.0))
        p.add(orb((0.011, 0.007, 0.011), face.at(s * 0.050, 2.446, 0.004), 8, 5), "flame", "flame", tones=tone(0.46, 0.0))
    p.add(placed(slab([(-0.016, -0.016), (0, 0.020), (0.016, -0.016)], 0.014), face.at(0, 2.396, 0.000)), "black", "matte", tones=tone(0.14, 0.0))
    for k in range(5):
        x = (k - 2) * 0.026
        p.add(placed(box((0.021, 0.018, 0.030), (0, 0, 0), 0.006), face.at(x, 2.338, 0.002)), "gold" if k == 3 else "cream", "gilt" if k == 3 else "matte", lift=0.12)
    # Şapka: önü yukarı kıvrık siper, tepesi, yaldız şeridi
    brim = []
    for k in range(25):
        a = tau * k / 24
        up = 0.056 * (1 + cos(3 * (a + HALF))) / 2
        brim.append((Vector((cos(a) * 0.150, FACE - 0.072 + sin(a) * 0.112, 2.524)), Vector((cos(a) * (0.236 - 0.046 * (1 - cos(3 * (a + HALF))) / 2), FACE - 0.072 + sin(a) * 0.150, 2.528 + 0.040 + up))))
    verts = [v for row in brim[:-1] for v in row]
    n = 24
    shell = [v + Vector((0, 0, 0.014)) for v in verts]
    faces = [[2 * i, 2 * i + 1, 2 * ((i + 1) % n) + 1, 2 * ((i + 1) % n)][::-1] for i in range(n)]
    m = len(verts)
    faces += [[m + q for q in f[::-1]] for f in faces] + [[2 * i + 1, m + 2 * i + 1, m + 2 * ((i + 1) % n) + 1, 2 * ((i + 1) % n) + 1] for i in range(n)]
    p.add((verts + shell, faces), "black", "matte", lift=0.02)
    p.add(tube([v + Vector((0, 0, 0.008)) for _, v in brim[:-1]], 0.0085, 5, closed=True), "gold", "gilt", lift=0.06)
    p.add(turned([(0.150, 0.0), (0.146, 0.050), (0.124, 0.100), (0.070, 0.126), (0.0, 0.132)], 18, (0, FACE - 0.072, 2.526), squash=(1, 0.75)), "black", "matte", lift=0.06)
    p.add(wire([(0.120, FACE - 0.130, 2.570), (0.220, FACE - 0.120, 2.660), (0.330, FACE - 0.100, 2.690), (0.400, FACE - 0.090, 2.650)], [0.010, 0.040, 0.044, 0.006], 8, 4, squash=0.4), "red", "matte", lift=0.02)   # tüy
    # Korniş halatı: üç yerinde düğüm
    for a, b in ((-0.610, -0.060), (0.060, 0.610)):
        _plait(p, [(a, NOSE - 0.014, 2.262), (a + (b - a) * 0.25, NOSE - 0.020, 2.214), (a + (b - a) * 0.5, NOSE - 0.022, 2.196), (a + (b - a) * 0.75, NOSE - 0.020, 2.214), (b, NOSE - 0.014, 2.262)], 0.019, "cream")
    for x in (-0.600, 0.0, 0.600):
        p.add(melted([orb((0.040, 0.026, 0.034), (x, NOSE - 0.014, 2.262), 10, 7), orb((0.026, 0.026, 0.040), (x + 0.012, NOSE - 0.018, 2.258), 9, 6)], 0.011, 130), "cream", "matte", lift=0.04)

    def ball_foot(s, at):
        p.add(orb(0.050, at(0, -0.022, 0.048), 12, 8), "iron", "gilt", lift=-0.10)
        p.add(turned([(0.056, 0.0), (0.066, 0.006), (0.060, 0.026), (0.050, 0.030)], 12, at(0, -0.022, 0.0)), "wood", "matte", lift=0.04)
    _feet(p, ball_foot)
    return _done(p, 0.18)


# --- 7: Buz Şatosu ---
def crown_frost():
    """Tepesine kar yığılmış; içinden bereli, havuç burunlu bir kardan adam bakar."""
    p, dice = Piece("crown_frost", smooth=58), random.Random(7)
    white = lambda v, t, way: 0.56 + 0.24 * max(way.z, 0.0) - 0.10 * max(-way.z, 0.0)
    heap = [orb((0.300, 0.300, 0.060), (x, y, TOP + 0.010), 14, 8) for x, y in ((-0.330, -0.120), (0.0, -0.140), (0.330, -0.120), (-0.300, 0.140), (0.300, 0.140), (0.0, 0.160))]
    heap += [orb((dice.uniform(0.090, 0.130), 0.070, 0.050), (-0.520 + 0.174 * k, NOSE + 0.030, TOP - 0.006 - 0.012 * (k % 2)), 10, 6) for k in range(7)]
    heap += [orb((0.170, 0.150, 0.110), (-0.380, FACE + 0.120, TOP + 0.050), 12, 8), orb((0.190, 0.160, 0.090), (0.400, FACE + 0.120, TOP + 0.050), 12, 8), orb((0.180, 0.150, 0.110), (0.0, FACE + 0.060, TOP + 0.040), 12, 8)]
    p.add(melted(heap, 0.0240, 1100), "white", "matte", tones=white)
    for k in range(13):   # kornişten sarkan kısa buzlar: açılan kapağın üstünde biterler
        x = -0.570 + 0.095 * k
        long = dice.uniform(0.034, 0.064)
        p.add(wire([(x, NOSE - 0.004, 2.232), (x, NOSE - 0.006, 2.218 - long)], [0.017, 0.0015], 6, 1), "diamond", "glaze", lift=-0.04)
    c = Vector((0, FACE - 0.010, 2.470))
    q = lambda x, y, z: c + Vector((x, y, z))
    skin = melted([orb((0.140, 0.124, 0.130), c, 14, 10)], 0.0160, 420)
    p.add(skin, "white", "matte", tones=lambda v, t, way: 0.62 + 0.16 * way.z)
    face = Skin(skin)
    for s in (1, -1):
        p.add(orb((0.020, 0.014, 0.022), face.at(s * 0.046, 2.494, 0.000), 9, 6), "black", "matte", tones=tone(0.18, 0.0))
        p.add(orb(0.0055, face.at(s * 0.046 - 0.006, 2.502, 0.013), 6, 4), "white", "glaze", lift=0.3)
        p.add(face.patch(s * 0.082, 2.450, 0.024, 0.018, 0.003, n=12), "pink", "matte", tones=tone(0.66, 0.0))
    p.add(wire([face.at(0, 2.466, -0.010), (0.010, c.y - 0.190, 2.460), (0.018, c.y - 0.240, 2.452)], [0.026, 0.018, 0.003], 9, 2), "orange", "matte", lift=0.06)
    for k in range(5):   # kömürden gülüş
        x = (k - 2) * 0.027
        p.add(orb((0.0095, 0.007, 0.0095), face.at(x, 2.412 + 9.0 * x * x, 0.000), 7, 4), "black", "matte", tones=tone(0.16, 0.0))
    # Bere, ponponu ve atkısı
    p.add(turned([(0.0, 0.128), (0.050, 0.120), (0.104, 0.080), (0.132, 0.020), (0.132, 0.0)], 18, q(0, 0.006, 0.062), lobes=9), "red", "matte", lift=0.04)
    p.add(ring(0.128, 0.026, q(0, 0.006, 0.066), 20, (0.06, 0, 0), 7), "white", "matte", lift=0.04)
    p.add(orb(0.040, q(0, 0.006, 0.208), 10, 7), "white", "matte", lift=0.10)
    p.add(ring(0.124, 0.034, q(0, 0.004, -0.100), 18, (0.06, 0, 0), 7), "red", "matte", lift=0.04)
    for turn, long in ((0.16, 0.150), (-0.30, 0.120)):
        p.add(placed(box((0.058, 0.022, long), (0, 0, -long / 2), 0.008), q(0.070, -0.124, -0.094), (-0.16, turn, 0)), "red", "matte", lift=-0.02)
    for s in (1, -1):   # karın içinden çıkan çam dalı ve kozalak
        for k in range(5):
            a = s * (0.66 + 0.24 * k)
            p.add(placed(leaf(0.250 - 0.022 * k, 0.070, 0.022, bend=0.020, ribs=4), (s * 0.170, FACE + 0.010 - 0.014 * (k % 2), 2.330), (0.10, a, 0)), "teal", "matte", lift=-0.10 + 0.07 * (k % 2))
        for k, (x, z) in enumerate(((0.226, 2.372), (0.262, 2.346), (0.214, 2.334))):
            p.add(orb(0.022, (s * x, FACE - 0.044, z), 9, 6), "ruby", "glaze", lift=0.10)

    def drift(s, at):
        p.add(melted([orb((0.110, 0.080, 0.052), at(0, 0.004, 0.022), 12, 7), orb((0.070, 0.056, 0.040), at(-0.080, -0.024, 0.014), 10, 6), orb((0.060, 0.060, 0.060), at(0.040, 0.0, 0.036), 10, 6)], 0.0150, 260), "white", "matte", tones=white)
    _feet(p, drift)
    return _done(p, 0.18)


# --- 8: Oyuncak Şatosu ---
def crown_abacus():
    """Küplerden kemer, ortasında kocaman kurma anahtarı; dolap tekerleklidir."""
    p = Piece("crown_abacus", smooth=40)

    def cube(at, size, color, sign):
        p.add(box((size, size, size), at + Vector((0, 0, size / 2)), 0.010), color, "matte", lift=-0.16)
        outline, paint = sign
        _put(p, Open(placed(tuple(lid([(x * size, z * size + size / 2) for x, z in outline], 0.008, 0.004)), at + Vector((0, -size / 2, 0)))), paint, "glaze", tones=tone(0.50, 0.10))
    star = [(sin(pi * k / 5) * (0.34 if k % 2 == 0 else 0.15), cos(pi * k / 5) * (0.34 if k % 2 == 0 else 0.15)) for k in range(10)]
    heart = [(0.0, -0.32), (-0.20, -0.12), (-0.32, 0.06), (-0.28, 0.22), (-0.15, 0.27), (0.0, 0.15), (0.15, 0.27), (0.28, 0.22), (0.32, 0.06), (0.20, -0.12)][::-1]
    y = FACE + 0.056
    at = lambda x, z=TOP: Vector((x, y, z))
    cube(at(-0.510), 0.160, "ruby", (star, "yellow"))
    cube(at(0.510), 0.160, "sapphire", (heart, "pink"))
    for s, color, roof in ((-1, "yellow", "green"), (1, "green", "ruby")):   # silindir, küpün üstünde çatı
        p.add(turned([(0.0, 0.0), (0.054, 0.0), (0.058, 0.006), (0.058, 0.158), (0.054, 0.164), (0.0, 0.164)], 16, at(s * 0.340)), color, "matte", lift=-0.12)
        p.add(box((0.170, 0.136, 0.026), at(s * 0.510, TOP + 0.172), 0.006), "wood_light", "matte", lift=0.02)
        p.add(slab([(-0.080, 0.0), (0.080, 0.0), (0.0, 0.104)], 0.120, at(s * 0.510, TOP + 0.184)), roof, "matte", tones=tone(0.46, 0.16))
    p.add(box((0.800, 0.130, 0.034), at(0, TOP + 0.180), 0.008), "orange", "matte", lift=-0.14)
    arch = [(cos(pi * k / 12) * 0.170, sin(pi * k / 12) * 0.140) for k in range(13)]
    hole = [(cos(pi * k / 12) * 0.078, sin(pi * k / 12) * 0.060) for k in range(13)]
    arc, n = [Vector((x, d, z)) for d in (-0.056, 0.056) for row in (arch, hole) for x, z in row], 13
    faces = [[k, k + 1, n + k + 1, n + k] for k in range(12)] + [[2 * n + k + 1, 2 * n + k, 3 * n + k, 3 * n + k + 1] for k in range(12)]
    faces += [[k + 1, k, 2 * n + k, 2 * n + k + 1] for k in range(12)] + [[n + k, n + k + 1, 3 * n + k + 1, 3 * n + k] for k in range(12)]
    p.add(placed((arc, faces + [[0, n, 3 * n, 2 * n], [n - 1, 3 * n - 1, 4 * n - 1, 2 * n - 1]]), at(0, TOP + 0.196)), "ruby", "matte", tones=tone(0.42, 0.12))
    # Köprünün altından bakan ayıcık
    c = at(0, TOP + 0.064) + Vector((0, -0.010, 0))
    skin = melted([orb((0.084, 0.072, 0.070), c, 12, 9), orb((0.036, 0.034, 0.028), c + Vector((0, -0.066, -0.016)), 9, 6)] + [orb((0.030, 0.020, 0.030), c + Vector((s * 0.064, 0, 0.054)), 9, 6) for s in (1, -1)], 0.0110, 420)
    p.add(skin, "leather", "matte", lift=0.10)
    face = Skin(skin)
    for s in (1, -1):
        p.add(orb((0.010, 0.007, 0.012), face.at(s * 0.032, c.z + 0.014, -0.001), 8, 5), "black", "glaze", tones=tone(0.16, 0.0))
        p.add(orb((0.018, 0.008, 0.018), c + Vector((s * 0.064, -0.018, 0.054)), 9, 5), "pink", "matte", lift=0.0)
    p.add(orb((0.014, 0.010, 0.010), face.at(0, c.z - 0.006, 0.000), 8, 5), "black", "glaze", tones=tone(0.16, 0.0))
    # Kurma anahtarı
    k0 = Vector((0, y, TOP + 0.476))
    for s in (1, -1):
        p.add(placed(ring(0.082, 0.026, (0, 0, 0), 20, (HALF, 0, 0), 8, (1.0, 0.86)), k0 + Vector((s * 0.098, 0, 0))), "gold", "gilt", lift=0.04)
    p.add(orb((0.036, 0.034, 0.036), k0, 12, 8), "gold", "gilt", lift=0.06)
    p.add(cylinder(0.020, 0.150, tuple(k0 + Vector((0, 0, -0.160))), 12), "gold", "gilt", lift=0.0)
    p.add(turned([(0.030, 0.0), (0.040, 0.006), (0.040, 0.024), (0.022, 0.030)], 14, k0 + Vector((0, 0, -0.140))), "gold", "gilt", lift=0.06)
    # Düğme dizisi: kornişin önünde
    for k, color in enumerate(("ruby", "yellow", "green", "sapphire", "orange", "pink", "ruby", "yellow", "green", "sapphire", "orange")):
        p.add(placed(turned([(0.0, 0.010), (0.018, 0.009), (0.022, 0.004), (0.022, -0.004)], 12), (-0.550 + 0.110 * k, NOSE - 0.002, 2.240), (HALF, 0, 0)), color, "glaze", lift=-0.14)

    def wheel(s, at):
        hub = at(0.0, -0.036, 0.048)
        turn = (HALF, 0, 0)
        p.add(placed(turned([(0.0, -0.018), (0.042, -0.018), (0.048, -0.012), (0.048, 0.012), (0.042, 0.018), (0.0, 0.018)], 18), hub, turn), "ruby", "matte", lift=-0.14)
        p.add(placed(turned([(0.022, 0.016), (0.022, 0.026), (0.014, 0.032), (0.0, 0.034)], 12), hub, turn), "yellow", "glaze", lift=0.06)
    _feet(p, wheel)
    return _done(p, 0.18)


# --- 9: Simyacı Şatosu ---
def crown_flasks():
    """Devrilen kazandan taşan iksir kornişten süzülür; yanında ışıyan şişeler ve mantarlar."""
    p = Piece("crown_flasks", smooth=52)
    dice = random.Random(9)
    low = _mirrored(_smooth([(0, 2.330), (0.200, 2.312), (0.420, 2.300), (0.560, 2.316)], 3, False) + [(0.566, 2.250)])
    _board(p, low, "wood_dark", 0.064, lift=0.04)
    c = Vector((-0.060, FACE - 0.010, 2.430))
    pot = turned([(0.0, -0.118), (0.070, -0.110), (0.124, -0.066), (0.140, 0.0), (0.126, 0.056), (0.104, 0.084), (0.120, 0.100), (0.124, 0.112), (0.108, 0.116), (0.098, 0.092), (0.0, 0.086)], 20)
    p.add(placed(pot, c, (0.50, 0.10, 0)), "iron", "gilt", lift=-0.16)
    for s in (1, -1):
        p.add(placed(placed(ring(0.034, 0.009, (0, 0, 0), 12, (0, HALF, 0), 6), (s * 0.144, 0, 0.020)), c, (0.50, 0.10, 0)), "iron", "gilt", lift=-0.06)
    slime = [orb((0.088, 0.072, 0.030), (-0.046, FACE - 0.060, 2.514), 12, 7), wire([(-0.050, FACE - 0.100, 2.520), (-0.054, FACE - 0.158, 2.486), (-0.060, FACE - 0.160, 2.400), (-0.062, FACE - 0.130, 2.300)], [0.046, 0.038, 0.030, 0.042], 9, 3)]
    slime += [wire([(s_ * 0.050 - 0.050, FACE - 0.110, 2.512), (s_ * 0.062 - 0.052, FACE - 0.150, 2.470), (s_ * 0.066 - 0.054, FACE - 0.154, low_)], [0.026, 0.022, 0.018], 8, 2) for s_, low_ in ((1, 2.420), (-1, 2.390))]
    slime += [orb((0.180, 0.066, 0.034), (-0.060, NOSE + 0.010, 2.272), 12, 7), orb((0.090, 0.050, 0.028), (0.130, NOSE + 0.010, 2.266), 10, 6), orb((0.090, 0.050, 0.028), (-0.240, NOSE + 0.014, 2.266), 10, 6)]
    for x, r, long in ((-0.270, 0.022, 0.050), (-0.160, 0.030, 0.078), (-0.050, 0.026, 0.056), (0.050, 0.030, 0.082), (0.160, 0.021, 0.048)):
        slime.append(wire([(x, NOSE - 0.008, 2.262), (x, NOSE - 0.012, 2.250 - long * 0.6), (x, NOSE - 0.012, 2.250 - long)], [r, r * 0.66, r * 0.92], 8, 2))
    p.add(melted(slime, 0.0125, 1000), "green", "flame", tones=lambda v, t, way: 0.36 + 0.12 * way.z + 0.10 * max(-way.y, 0.0))
    for x, z, r in ((-0.090, 2.548, 0.026), (-0.020, 2.560, 0.018), (-0.060, 2.590, 0.012), (0.020, 2.536, 0.013)):
        p.add(orb(r, (x, FACE - 0.064, z), 9, 6), "green", "flame", tones=tone(0.50, 0.10))
    # Şişeler: biri yuvarlak, biri uzun, biri huni biçimli
    def flask(x, y, rows, neck, color, fill, glow):
        full = rows
        level = next(a[0] + (b[0] - a[0]) * (fill - a[1]) / (b[1] - a[1]) for a, b in zip(rows, rows[1:]) if b[1] >= fill)
        p.add(turned([(0.0, 0.0)] + [(r, z) for r, z in full if z < fill] + [(level, fill)], 14, (x, y, 2.318)), color, "flame", tones=tone(glow, 0.10))
        p.add(turned([(level * 1.05, fill - 0.004), (level * 1.05, fill + 0.006)] + [(r, z) for r, z in full if z > fill + 0.010] + [(neck, full[-1][1] + 0.050), (neck * 1.35, full[-1][1] + 0.056), (neck * 1.35, full[-1][1] + 0.068), (0.0, full[-1][1] + 0.068)], 14, (x, y, 2.318)), "diamond", "glaze", lift=-0.10)
        p.add(turned([(neck * 0.95, 0.0), (neck * 1.15, 0.034), (0.0, 0.038)], 9, (x, y, 2.318 + full[-1][1] + 0.066)), "wood_light", "matte", lift=0.0)
    flask(0.215, FACE - 0.020, [(0.040, 0.0), (0.078, 0.030), (0.090, 0.074), (0.076, 0.118), (0.040, 0.150), (0.022, 0.170)], 0.022, "amethyst", 0.090, 0.46)
    flask(0.368, FACE + 0.006, [(0.066, 0.0), (0.070, 0.012), (0.044, 0.090), (0.022, 0.150)], 0.020, "flame", 0.060, 0.34)
    flask(-0.300, FACE + 0.006, [(0.036, 0.0), (0.040, 0.010), (0.040, 0.180), (0.024, 0.204)], 0.020, "sapphire", 0.130, 0.56)
    # Köşelerdeki mantarlar
    for x, y, r, high, color in ((0.512, FACE - 0.006, 0.086, 0.150, "ruby"), (0.446, FACE - 0.060, 0.046, 0.070, "amethyst"), (0.566, FACE - 0.050, 0.040, 0.060, "amethyst"),
                                 (-0.500, FACE - 0.006, 0.096, 0.120, "amethyst"), (-0.408, FACE - 0.056, 0.048, 0.080, "ruby"), (-0.572, FACE - 0.050, 0.038, 0.056, "ruby")):
        foot = 2.296
        p.add(wire([(x, y, foot), (x + 0.006, y, foot + high * 0.6), (x, y, foot + high)], [r * 0.34, r * 0.24, r * 0.28], 9, 2), "cream", "matte", lift=0.0)
        p.add(turned([(0.0, r * 0.78), (r * 0.48, r * 0.68), (r * 0.86, r * 0.36), (r, 0.0), (r * 0.90, -r * 0.12), (r * 0.30, -r * 0.02), (0.0, 0.0)], 16, (x, y, foot + high - 0.006)), color, "matte", lift=0.02)
        for k in range(5 if r > 0.06 else 3):
            a, e = -HALF + (k - (2 if r > 0.06 else 1)) * 0.80, (0.60, 0.30)[k % 2]
            up = Vector((cos(a) * r * (0.90 - e * 0.4), sin(a) * r * (0.90 - e * 0.4), r * (0.30 + e * 0.5)))
            p.add(orb(r * 0.13, Vector((x, y, foot + high - 0.010)) + up * 0.99, 8, 5), "cream", "matte", lift=0.14)

    def hoof(s, at):   # kazan ayağı
        p.add(wire([at(0, 0.010, 0.088), at(0, -0.026, 0.060), at(0, -0.020, 0.020), at(0, -0.040, 0.010)], [0.040, 0.036, 0.028, 0.036], 10, 3), "iron", "gilt", lift=-0.12)
        p.add(ring(0.036, 0.008, at(0, -0.020, 0.032), 12, tube_sides=5), "gold", "gilt", lift=0.0)
    _feet(p, hoof)
    return _done(p, 0.18)


# --- 10: Ejderha Şatosu ---
def crown_flames():
    """Boynuzlu ejderha alnı: pençeleri kornişe geçmiş, yarı açık gözleri köz gibi."""
    p = Piece("crown_flames", smooth=46)
    brow = [orb((0.330, 0.110, 0.110), (0, FACE + 0.016, 2.330), 18, 10), orb((0.150, 0.110, 0.080), (0, FACE - 0.040, 2.320), 14, 9)]
    for s in (1, -1):
        brow += [orb((0.170, 0.096, 0.090), (s * 0.380, FACE + 0.030, 2.300), 14, 9), wire([(s * 0.060, FACE - 0.110, 2.372), (s * 0.170, FACE - 0.100, 2.430), (s * 0.290, FACE - 0.050, 2.432)], [0.030, 0.044, 0.026], 9, 3),
                 orb((0.030, 0.034, 0.024), (s * 0.044, FACE - 0.146, 2.320), 9, 6)]
    skin = melted(brow, 0.0165, 1100)
    p.add(skin, "ruby", "matte", lift=-0.10)
    face = Skin(skin)
    for s in (1, -1):
        at = face.at(s * 0.176, 2.372, -0.024)
        p.add(orb((0.050, 0.036, 0.036), at, 12, 8), "flame", "flame", tones=tone(0.36, 0.0))
        p.add(orb((0.011, 0.012, 0.030), at + Vector((0, -0.030, 0)), 8, 6), "black", "glaze", tones=tone(0.12, 0.0))
        p.add(orb((0.012, 0.010, 0.009), face.at(s * 0.044, 2.322, -0.002), 8, 5), "black", "matte", tones=tone(0.12, 0.0))
        # Boynuz: halka halka
        path = curve([(s * 0.300, FACE + 0.020, 2.370), (s * 0.420, FACE + 0.030, 2.470), (s * 0.540, FACE + 0.020, 2.560), (s * 0.560, FACE - 0.010, 2.680), (s * 0.490, FACE - 0.030, 2.770)], 5)
        radii = [0.066 * (1 - (k / (len(path) - 1)) ** 1.5) + 0.004 for k in range(len(path))]
        p.add(tube(path, [r * (1.10 if k % 3 == 0 else 0.94) for k, r in enumerate(radii)], 11), "gold_dark", "gilt", tones=lambda v, t, way: 0.34 + 0.40 * min(max((v.z - 2.40) / 0.36, 0.0), 1.0))
        for k in range(3):   # yüzgeç kulak
            p.add(placed(leaf(0.190 - 0.034 * k, 0.090, 0.016, bend=0.010, ribs=3), (s * 0.430, FACE - 0.030 + 0.020 * k, 2.336 - 0.016 * k), (0.06, s * (1.06 + 0.28 * k), 0)), "orange", "matte", lift=0.0 - 0.06 * k)
        for k in range(3):   # kornişe geçen pençeler
            x = s * (0.300 + 0.052 * k)
            p.add(wire([(x, FACE - 0.050, 2.286), (x, NOSE - 0.018, 2.284), (x, NOSE - 0.030, 2.240), (x, NOSE - 0.014, 2.186)], [0.026, 0.025, 0.018, 0.002], 8, 2), "black", "glaze", lift=0.08)
            p.add(orb((0.027, 0.030, 0.022), (x, FACE - 0.060, 2.290), 9, 6), "ruby", "matte", lift=-0.04)
    for k in range(5):   # alnının dikenleri
        x = (k - 2) * 0.072
        high = 0.150 - 0.034 * abs(k - 2)
        p.add(placed(turned([(0.030, 0.0), (0.022, high * 0.40), (0.0, high)], 7, squash=(0.9, 0.7)), (x, FACE - 0.014, 2.420 - 0.008 * abs(k - 2)), (0.10, 0.22 * (k - 2), 0)), "orange", "matte", lift=0.06)
    for j in range(3):   # pullar
        for k in range(4 - j % 2):
            x = (k - (3 - j % 2) / 2) * 0.056
            p.add(placed(leaf(0.050, 0.050, 0.010, ribs=2), face.at(x, 2.420 - 0.030 * j, 0.000), (0.20, pi, 0)), "ruby", "matte", tones=tone(0.50, 0.10))
    _feet(p, lambda s, at: _toes(p, s, at, "ruby", ("gold", "gilt"), lift=-0.06))
    return _done(p, 0.18)


CATALOG = {"decor": {f.__name__: f for f in (crown_cat, crown_goose, crown_gears, crown_bat, crown_lyre, crown_helm, crown_frost, crown_abacus, crown_flasks, crown_flames)}}
