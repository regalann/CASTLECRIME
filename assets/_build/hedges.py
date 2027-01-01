"""Her şatonun kendi budanmış çiti. Hepsi garden.hedge'in yerine geçer: 2 m uzunluğundadır, çarpışma kutusunu doldurur
(2 x 0,54 x 1,17 m, colliders.py), uçları düz kesilmiştir, yan yana dizilir. Tepesinin ortası boş kalır, oradan bir hayvan
bakar (visuals/ambience/night_life.gd). Yaprağı şatonun çimi rengindedir; çiçek, demir ve oyuncak kendi renginde.
"""
import random
from math import cos, pi, sin, tau

from doorcases import Open, flat, lid
from gilding import HALF, Piece, Vector, box, finish, joined, orb, placed, ring, slab, tube, turned, wire
from trees import LEAF, _clipped, _flower
from wells import _cog, _put, _rose, _stud, circle, tone

END = 0.965                                # m: gövdenin ucu; yaprakları 1 m'ye varır
SIDE = 0.262                               # m: yaprakların yanda vardığı yer; süsler bunun hemen dışındadır
SECTION = [(-1.0, 0.0), (-1.04, 0.36), (-1.0, 0.78), (-0.90, 0.90), (-0.56, 0.975), (0, 1.0), (0.56, 0.975), (0.90, 0.90), (1.0, 0.78), (1.04, 0.36), (1.0, 0.0)]


def _body(top, xs=None, half=0.225, section=SECTION):
    """Uzun çalı gövdesi; top(x) tepesinin yüksekliğidir."""
    xs = xs or [-END + 2 * END * k / 14 for k in range(15)]
    n = len(section)
    verts = [Vector((x, y * half, z * top(x))) for x in xs for y, z in section]
    faces = [[i * n + k, (i + 1) * n + k, (i + 1) * n + (k + 1) % n, i * n + (k + 1) % n] for i in range(len(xs) - 1) for k in range(n)]
    last = len(verts)   # uçlarının köşesi ayrıdır: oradaki yapraklar da uca bakar
    return verts + verts[:n] + verts[-n:], faces + [list(range(last, last + n)), list(range(last + n, last + 2 * n))[::-1]]


def _facing(s, shape, x=0.0, z=0.0, out=SIDE):
    """Önden çizilmiş şekli çitin bir yanına (s = -1 önü) koyar; x o yandan bakanın sağıdır."""
    shape = placed(shape, (x, -out, z))
    shape = placed(shape, rot=(0, 0, 0 if s < 0 else pi))
    return shape


def _spot(s, x, z, out=SIDE):
    """Yanda bir nokta; x o yandan bakanın sağıdır."""
    return Vector((-s * x, s * out, z))


# --- 1: Miskin Kedi Şatosu ---
def hedge_cat():
    """İçinde bir kedi uyuyor gibi budanmış: bir ucunda iki kulak ve kapalı gözler, öbür ucunda çiçekten pati izi."""
    p, dice = Piece("hedge_cat", smooth=50), random.Random(19)
    ears = [placed(turned([(0.150, -0.060), (0.132, 0.050), (0.078, 0.160), (0, 0.245)], 10, squash=(1, 0.66)), (-0.520 + e * 0.170, 0, 1.050), (0, e * 0.26, 0)) for e in (1, -1)]
    _clipped(p, dice, [_body(lambda x: 1.075 + 0.012 * sin(5 * x))] + ears, 0.160, 0.088)
    for s in (1, -1):
        cx = 0.520 if s > 0 else -0.520   # kulaklar iki yandan da aynı kedinin üstündedir
        put = lambda x, z, out=0.0: tuple(_spot(s, cx + x, z, SIDE + 0.016 + out))
        for e in (1, -1):
            p.add(wire([put(e * 0.155 + x, 0.845 - 0.050 * (1 - (x / 0.085) ** 2)) for x in (-0.085, -0.030, 0.030, 0.085)], [0.008, 0.0165, 0.0165, 0.008], 6, 2), "black", "matte", lift=-0.10)
            for dz, drop in ((0.030, 0.040), (-0.030, -0.045)):
                p.add(wire([put(e * 0.110, 0.730 + dz * 0.6), put(e * 0.260, 0.738 + dz * 1.5, 0.020), put(e * 0.400, 0.726 + dz * 1.6 + drop, 0.006)], [0.0105, 0.0095, 0.0045], 4, 2), "wood_light", "matte", lift=0.10)
            p.add(wire([put(0, 0.716, 0.004), put(e * 0.030, 0.680, 0.004), put(e * 0.072, 0.690)], [0.009, 0.0105, 0.005], 5, 2), "black", "matte", lift=-0.10)
            for dx, h in ((-0.022, 0.100), (0.036, 0.108), (0.004, 0.165)):   # kulağın içi çiçekli
                _flower(p, _spot(s, cx + e * 0.172 + dx + e * h * 0.25, 1.030 + h, 0.112 - 0.30 * (h - 0.100)), Vector((0, s, 0.25)).normalized(), 0.036, "pink", "cream")
        p.add(orb((0.046, 0.030, 0.032), put(0, 0.742, 0.006), 9, 6), "pink", "matte", lift=0.08)
        pad = [(0.0, 0.034), (-0.066, -0.052), (0.066, -0.052)]
        for x, z in pad + [(-0.170, 0.110), (-0.064, 0.190), (0.064, 0.190), (0.170, 0.110)]:
            big = (x, z) not in pad
            _flower(p, _spot(s, -cx + x, 0.560 + z, SIDE + 0.006), Vector((0, s, 0.10)).normalized(), 0.064 if big else 0.078, "pink" if big else "white", "yellow")
    return finish([p], reach=0.16)


# --- 2: Kaz Malikânesi ---
def hedge_goose():
    """Dibi söğüt dalından örülmüş, tepesi yuvarlak yuvarlak kırpılmış köy çiti; iki ayçiçeği üstünden bakar."""
    p, dice = Piece("hedge_goose", smooth=50), random.Random(23)
    _clipped(p, dice, [_body(lambda x: 0.985 + 0.150 * abs(sin(pi * (x / END + 1) * 2)) ** 0.7, [-END + 2 * END * k / 24 for k in range(25)])], lambda at: 0.145 if at.z > 0.34 else 0.090, 0.078)
    stakes = [-0.920 + 0.230 * k for k in range(9)]
    for s in (1, -1):
        for k, x in enumerate(stakes):
            p.add(tube([tuple(_spot(s, x, -0.010, 0.276)), tuple(_spot(s, x + dice.uniform(-0.012, 0.012), 0.430 + dice.uniform(-0.03, 0.03), 0.276))], [0.0165, 0.0130], 6), "kk_wood", "matte", lift=dice.uniform(-0.05, 0.10))
        for row in range(7):
            weave = [tuple(_spot(s, x, 0.040 + 0.052 * row + dice.uniform(-0.005, 0.005), 0.276 + 0.022 * (1 if (k + row) % 2 else -1))) for k, x in enumerate([-0.985] + stakes + [0.985])]
            p.add(tube(weave, 0.0180 - 0.0012 * (row % 3), 4), "kk_wood_light", "matte", lift=-0.16 + 0.09 * (row % 3))
        for x, z, r in ((-0.500, 0.880, 0.125), (0.500, 0.820, 0.110)):   # ayçiçekleri
            at, way = _spot(s, x, z, SIDE + 0.040), Vector((0, s, 0.30)).normalized()
            turn = way.to_track_quat("Z", "Y").to_euler()
            petals = [(cos(tau * k / 26) * r * (1.0 if k % 2 else 0.66), sin(tau * k / 26) * r * (1.0 if k % 2 else 0.66)) for k in range(26)]
            verts = [Vector((a, b, 0.010 if k % 2 else -0.004)) for k, (a, b) in enumerate(petals)] + [Vector((0, 0, 0.022))]
            _put(p, Open(placed((verts, [[k, (k + 1) % 26, 26] for k in range(26)]), at, turn)), "yellow", "matte", lift=0.04)
            p.add(placed(turned([(r * 0.52, 0.004), (r * 0.46, 0.026), (r * 0.22, 0.036), (0, 0.030)], 10), at, turn), "wood_dark", "matte", lift=0.10)
            p.add(wire([tuple(_spot(s, x, z - 0.02, SIDE + 0.016)), tuple(_spot(s, x + 0.030, z - 0.26, SIDE + 0.020)), tuple(_spot(s, x - 0.010, 0.380, SIDE))], 0.0120, 5, 2), LEAF, "matte", lift=0.10)
        for k in range(9):   # papatyalar
            x, z = -0.880 + 0.220 * k, dice.uniform(0.500, 0.980)
            if min(abs(x - 0.5), abs(x + 0.5)) > 0.12 or z < 0.66:
                _flower(p, _spot(s, x + dice.uniform(-0.05, 0.05), z, SIDE - 0.004 - 0.16 * max(z - 0.90, 0)), Vector((0, s, 0.12)).normalized(), 0.046, "white", "yellow")
    return finish([p], reach=0.16)


# --- 3: Saat Kulesi ---
def hedge_gears():
    """Tepesi dişli gibi diş diş kırpılmış, bakır kuşaklı çit; yanlarında dönecekmiş gibi duran iki çark."""
    p, dice = Piece("hedge_gears", smooth=46), random.Random(29)
    tooth = lambda x: 1.145 if 0.125 < (x + 2.0) % 0.5 < 0.375 else 1.005
    xs = sorted({-END, END} | {round(-0.875 + 0.25 * k + d, 3) for k in range(8) for d in (-0.016, 0.016)})
    _clipped(p, dice, [_body(tooth, xs)], 0.156, 0.087, clear=[((e * 0.500, s * 0.240, 0.545), 0.165) for e in (1, -1) for s in (1, -1)])
    for s in (1, -1):
        for z in (0.130, 0.810):
            p.add(_facing(s, box((1.960, 0.016, 0.060), (0, 0, 0), 0.004), 0, z, SIDE + 0.008), "copper", "gilt", lift=0.04)
            p.add(joined([_facing(s, placed(_stud(0.0150, 0.011, 5), rot=(HALF, 0, 0)), -0.875 + 0.350 * k, z, SIDE + 0.016) for k in range(6)]), "gold", "gilt", lift=0.06)
        for e, teeth, r, color, turn in ((1, 12, 0.235, "gold", 0.0), (-1, 10, 0.200, "copper", 0.2)):
            _cog(p, teeth, r, r * 0.17, 0.040, tuple(_spot(s, e * 0.500, 0.545, SIDE + 0.030)), color, turn, 5, rot=(0, 0, 0))
        for k in range(8):
            x, z = -0.850 + 0.243 * k, dice.uniform(0.25, 0.80)
            if min(abs(x - 0.5), abs(x + 0.5)) > 0.27:
                _flower(p, _spot(s, x, z, SIDE), Vector((0, s, 0.12)).normalized(), 0.050, "orange", "yellow")
    return finish([p], reach=0.16)


# --- 4: Portreler Köşkü ---
def hedge_bat():
    """Dikenli sarmaşığın sardığı, içinden gözler bakan, demir mızraklı ürkek çit."""
    p, dice = Piece("hedge_bat", smooth=48), random.Random(37)
    sharp = [(-1.0, 0.0), (-1.06, 0.34), (-1.0, 0.70), (-0.78, 0.84), (-0.40, 0.945), (0, 1.0), (0.40, 0.945), (0.78, 0.84), (1.0, 0.70), (1.06, 0.34), (1.0, 0.0)]
    looks = [(-0.640, 0.690, 0.046, 0.10), (0.240, 0.480, 0.034, -0.16), (0.700, 0.780, 0.040, 0.0)]   # göz çiftleri: x, z, yarıçap, eğim
    _clipped(p, dice, [_body(lambda x: 1.085 + 0.020 * sin(7 * x + 1), section=sharp)], 0.160, 0.084, clear=[((-s * (x + d * r * 1.25), s * 0.235, z + up), r * 1.5 + 0.034 * (up > 0)) for s in (1, -1) for x, z, r, _ in looks for d in (1, -1) for up in (0, 0.080, 0.150)])   # üstten sarkan yaprak gözü örtmez
    for x in (-0.750, -0.380, 0.380, 0.750):   # mızrak uçları
        p.add(turned([(0.0140, 0.960), (0.0140, 1.150), (0.030, 1.158), (0.030, 1.176), (0.0140, 1.184), (0.034, 1.222), (0.026, 1.262), (0, 1.345)], 6, (x, 0, 0), squash=(1, 0.62)), "iron", "gilt", lift=-0.06)
    for s in (1, -1):
        for x, z, r, lean in looks:
            p.add(_facing(s, placed(orb((r * 2.9, 0.030, r * 1.7), (0, 0, 0), 12, 6), rot=(0, lean, 0)), x, z, 0.226), "black", "matte", lift=-0.10)
            for d in (1, -1):
                at = (d * r * 1.25 * cos(lean), -0.020, -d * r * 1.25 * sin(lean))
                p.add(_facing(s, orb((r, 0.022, r * 1.10), at, 10, 6), x, z, 0.232), "yellow", "flame", tones=lambda v, t, way: 0.46)
                p.add(_facing(s, orb((r * 0.34, 0.010, r * 0.66), (at[0] + r * 0.14, at[1] - 0.018, at[2]), 7, 5), x, z, 0.232), "black", "glaze", lift=-0.10)
        for path in (((-0.960, 0.100), (-0.620, 0.420), (-0.300, 0.300), (-0.020, 0.640), (0.300, 0.820), (0.560, 0.560), (0.960, 0.400)), ((-0.960, 0.860), (-0.600, 0.930), (-0.280, 0.760), (0.060, 0.240), (0.420, 0.220), (0.960, 0.920))):
            vine = [tuple(_spot(s, x, z, SIDE + 0.012 + 0.014 * (k % 2) - 0.12 * max(z - 0.80, 0))) for k, (x, z) in enumerate(path)]
            p.add(wire(vine, [0.008] + [0.0165] * (len(vine) - 2) + [0.008], 5, 3), "purple", "matte", lift=-0.06)
            for (x, z), (x2, z2) in zip(path, path[1:]):
                for t in (0.3, 0.7):
                    spot = _spot(s, x + (x2 - x) * t, z + (z2 - z) * t, SIDE + 0.022 - 0.12 * max(z + (z2 - z) * t - 0.80, 0))
                    way = Vector((dice.uniform(-0.8, 0.8), s * 0.8, dice.uniform(-0.8, 0.8)))
                    p.add(placed(turned([(0.0120, 0), (0, 0.046)], 4), tuple(spot), way.to_track_quat("Z", "Y").to_euler()), "purple", "matte", lift=0.10)
        for x, z, r in ((-0.300, 0.318, 0.048), (0.400, 0.800, 0.052), (-0.860, 0.300, 0.042), (0.060, 0.262, 0.044), (-0.380, 0.850, 0.040)):
            _rose(p, tuple(_spot(s, x, z, SIDE + 0.014)), r, "red_dark", (0, s, 0.2))
    return finish([p], reach=0.16)


# --- 5: Opera Şatosu ---
def hedge_lyre():
    """Yaldız kemerli gül çiti; iki ucunda kurdeleli yuvarlak çalı."""
    p, dice = Piece("hedge_lyre", smooth=50), random.Random(41)
    balls = [orb((0.172, 0.172, 0.165), (x, 0, 1.165), 12, 8) for x in (-0.700, 0.700)]
    _clipped(p, dice, [_body(lambda x: 1.050)] + balls, 0.138, 0.075)
    for s in (1, -1):
        out = SIDE + 0.013   # kalın tel uzaktan da tek çizgi kalır
        for c in (-0.660, 0.0, 0.660):
            arch = [(c - 0.290, 0.0), (c - 0.290, 0.520), (c - 0.250, 0.740), (c - 0.140, 0.890), (c, 0.945), (c + 0.140, 0.890), (c + 0.250, 0.740), (c + 0.290, 0.520), (c + 0.290, 0.0)]
            p.add(wire([tuple(_spot(s, x, z, out - 0.10 * max(z - 0.86, 0))) for x, z in arch], 0.0175, 5, 2), "gold", "gilt", lift=0.04)
            for e in (1, -1):   # kemerin içindeki kıvrımlar
                p.add(wire([tuple(_spot(s, c + e * x, z, out)) for x, z in ((0.0, 0.300), (0.110, 0.420), (0.150, 0.560), (0.080, 0.660), (0.020, 0.600), (0.060, 0.540))], [0.0150, 0.0165, 0.0150, 0.0135, 0.0125, 0.0165], 5, 2), "gold", "gilt", lift=0.06)
        p.add(tube([tuple(_spot(s, x, 0.300, out)) for x in (-0.985, 0.985)], 0.0165, 5), "gold", "gilt", lift=0.02)
        for k in range(15):   # kemere tırmanan güller
            c, a = (-0.660, 0.0, 0.660)[k % 3], pi * (0.5 + (k // 3)) / 5
            x, z = c + 0.285 * cos(a), 0.560 + 0.385 * sin(a)
            _rose(p, tuple(_spot(s, x, z, out + 0.010 - 0.10 * max(z - 0.86, 0))), dice.uniform(0.040, 0.056), ("red", "pink", "red", "cream")[(k * 3 + k // 3) % 4], (dice.uniform(-0.3, 0.3), s, 0.2))
        for k in range(5):
            _rose(p, tuple(_spot(s, -0.900 + 0.450 * k, 0.150 + 0.05 * (k % 2), SIDE + 0.010)), 0.046, ("pink", "red")[k % 2], (0, s, 0.2))
    for x in (-0.700, 0.700):   # fiyonklu kurdele
        p.add(turned([(0.128, 1.020), (0.140, 1.024), (0.140, 1.056), (0.128, 1.060)], 14, (x, 0, 0)), "red", "glaze", lift=0.10)
        for s in (1, -1):
            for e in (1, -1):
                at = lambda a, z, y: (x + e * a, s * (0.146 + y), 1.040 + z)
                p.add(wire([at(0.0, 0, 0.0), at(0.060, 0.040, 0.016), at(0.096, 0.004, 0.020), at(0.056, -0.022, 0.012), at(0.0, 0, 0.0)], 0.0130, 5, 2, squash=0.5), "red", "glaze", lift=0.12)
                p.add(wire([at(0.0, 0, 0.004), at(0.034, -0.060, 0.050), at(0.050, -0.130, 0.100)], [0.011, 0.013, 0.015], 4, 2, squash=0.5), "red", "glaze", lift=0.08)
            p.add(orb(0.017, (x, s * 0.160, 1.040), 7, 5), "gold", "gilt", lift=0.06)
    return finish([p], reach=0.16)


# --- 8: Oyuncak Şatosu ---
def _wheel(p, s, x, r, color, rim="yellow"):
    """Tahta tekerlek: renkli çemberi, göbeği, vida başları."""
    lay = lambda shape: _facing(s, placed(shape, rot=(HALF, 0, 0)), x, r, 0.228)
    p.add(lay(turned([(r, 0), (r, 0.046), (r * 0.94, 0.056), (r * 0.80, 0.056), (r * 0.76, 0.044), (0, 0.044)], 18)), color, "glaze", lift=0.04)
    p.add(lay(turned([(r * 0.30, 0.040), (r * 0.30, 0.064), (r * 0.20, 0.076), (0, 0.080)], 10)), rim, "glaze", lift=0.06)
    p.add(joined([lay(placed(_stud(r * 0.085, 0.012, 5), (cos(a) * r * 0.54, sin(a) * r * 0.54, 0.043))) for a in (tau * k / 5 for k in range(5))]), "cream", "glaze", lift=0.06)


def hedge_abacus():
    """Budanarak lokomotif yapılmış çit: kazanı ve makinist yeri yapraktan, tekerlekleri, bacası ve çatısı tahtadan."""
    p, dice = Piece("hedge_abacus", smooth=48), random.Random(43)
    boiler = placed(turned([(0.215, 0), (0.262, 0.030), (0.262, 1.060), (0.215, 1.100)], 14), (-0.230, 0, 0.800), (0, HALF, 0))
    under = box((1.840, 0.440, 0.620), (0, 0, 0.310), 0.050)
    cabin = box((0.690, 0.470, 0.640), (-0.590, 0, 0.740), 0.050)
    _clipped(p, dice, [under, boiler, cabin], 0.132, 0.074)
    for s in (1, -1):
        for x, r, color in ((-0.610, 0.205, "red"), (-0.060, 0.205, "blue"), (0.420, 0.150, "red"), (0.760, 0.150, "blue")):
            _wheel(p, s, -s * x, r, color)
        p.add(_facing(s, box((0.620, 0.016, 0.046), (0, 0, 0), 0.006), s * 0.335, 0.205, 0.312), "yellow", "glaze", lift=0.06)   # biyel
        p.add(_facing(s, box((0.300, 0.030, 0.270), (0, 0, 0), 0.010), s * 0.590, 0.850, SIDE + 0.006), "red", "glaze", lift=0.04)   # ışıklı pencere
        _put(p, _facing(s, flat([[(-0.118, -0.103), (-0.010, -0.103), (-0.010, 0.103), (-0.118, 0.103)], [(0.010, -0.103), (0.118, -0.103), (0.118, 0.103), (0.010, 0.103)]], 0.0165), s * 0.590, 0.850, SIDE + 0.006), "yellow", "flame", tones=tone(0.50, 0.0))
    p.add(box((0.770, 0.590, 0.062), (-0.590, 0, 1.100), 0.026), "red", "glaze", lift=0.04)
    p.add(box((0.560, 0.400, 0.046), (-0.590, 0, 1.146), 0.020), "red", "glaze", lift=0.10)
    for x in (0.080, 0.700):   # kazanın kuşakları
        p.add(placed(turned([(0.276, -0.022), (0.288, -0.018), (0.288, 0.018), (0.276, 0.022)], 18), (x, 0, 0.800), (0, HALF, 0)), "yellow", "glaze", lift=0.04)
    p.add(turned([(0.070, 1.000), (0.074, 1.120), (0.066, 1.130), (0.074, 1.230), (0.118, 1.300), (0.118, 1.330), (0.096, 1.334), (0.070, 1.290), (0, 1.285)], 14, (0.560, 0, 0)), "blue", "glaze", lift=0.04)
    p.add(turned([(0.0745, 1.140), (0.084, 1.144), (0.084, 1.172), (0.0745, 1.176)], 14, (0.560, 0, 0)), "yellow", "glaze", lift=0.06)
    p.add(turned([(0.090, 1.030), (0.086, 1.080), (0.060, 1.130), (0.022, 1.150), (0.024, 1.172), (0, 1.184)], 12, (0.290, 0, 0)), "gold", "gilt", lift=0.06)
    face = lambda shape: placed(shape, (0.868, 0, 0.800), (0, HALF, 0))   # önü: kapağı ve feneri
    p.add(face(turned([(0.236, 0), (0.236, 0.040), (0.216, 0.054), (0.120, 0.058), (0.112, 0.066), (0, 0.066)], 18)), "blue", "glaze", lift=0.02)
    p.add(face(turned([(0.100, 0.064), (0.104, 0.090), (0.088, 0.096)], 14)), "gold", "gilt", lift=0.06)
    p.add(face(turned([(0.088, 0.086), (0.050, 0.104), (0, 0.108)], 12)), "yellow", "flame", tones=lambda v, t, way: 0.56)
    p.add(box((0.060, 0.520, 0.090), (0.935, 0, 0.300), 0.014), "red", "glaze", lift=0.04)
    for s in (1, -1):
        p.add(placed(turned([(0.026, 0), (0.026, 0.020), (0.050, 0.026), (0.050, 0.034), (0, 0.036)], 10), (0.962, s * 0.170, 0.300), (0, HALF, 0)), "yellow", "glaze", lift=0.06)
    return finish([p], reach=0.16)


def hedge_abacus_b():
    """Lokomotifin çektiği vagon: yapraktan kasasına küpler ve toplar yüklenmiş."""
    p, dice = Piece("hedge_abacus_b", smooth=48), random.Random(47)
    _clipped(p, dice, [box((1.820, 0.460, 0.806), (0, 0, 0.397), 0.050), _body(lambda x: 1.060 - 0.10 * (x / 0.86) ** 4, [-0.860 + 1.720 * k / 10 for k in range(11)], 0.200)], 0.132, 0.074)
    for s in (1, -1):
        for x, color in ((-0.580, "blue"), (0.580, "red")):
            _wheel(p, s, -s * x, 0.195, color)
        p.add(_facing(s, box((1.900, 0.046, 0.072), (0, 0, 0), 0.012), 0, 0.800, SIDE + 0.004), "red", "glaze", lift=0.04)
        p.add(_facing(s, box((1.900, 0.040, 0.060), (0, 0, 0), 0.012), 0, 0.445, SIDE), "yellow", "glaze", lift=0.04)
        for x in (-0.880, 0.0, 0.880):
            p.add(_facing(s, box((0.066, 0.052, 0.420), (0, 0, 0), 0.012), x, 0.620, SIDE + 0.004), "blue", "glaze", lift=0.04)
        star = [(sin(pi * i / 5) * (0.120 if i % 2 == 0 else 0.054), cos(pi * i / 5) * (0.120 if i % 2 == 0 else 0.054)) for i in range(10)]
        for x in (-0.440, 0.440):
            _put(p, Open(_facing(s, lid(star, 0.026, 0.008, 0.010), x, 0.620, SIDE)), "yellow", "glaze", lift=0.06)
    for x in (1, -1):
        p.add(box((0.050, 0.520, 0.072), (x * 0.935, 0, 0.800), 0.012), "red", "glaze", lift=0.04)
        p.add(tube([(x * 0.930, 0, 0.300), (x * 0.990, 0, 0.300)], 0.026, 8), "black", "matte", lift=0.10)
    for x, y, z, size, turn, color, mark in ((-0.620, 0.030, 1.085, 0.210, 0.30, "blue", "yellow"), (0.400, -0.020, 1.110, 0.190, -0.35, "orange", "cream"), (0.680, 0.040, 1.060, 0.180, 0.10, "green", "yellow")):
        cube = lambda shape: placed(shape, (x, y, z), (0.10, -0.08, turn))
        p.add(cube(box((size,) * 3, (0, 0, 0), 0.020)), color, "glaze", lift=0.04)
        for k in range(4):
            dot = [circle(size * 0.26, 12)] if k % 2 else [[(sin(pi * i / 5) * size * (0.36 if i % 2 == 0 else 0.16), cos(pi * i / 5) * size * (0.36 if i % 2 == 0 else 0.16)) for i in range(10)]]
            _put(p, Open(cube(placed(flat(dot, size / 2 + 0.0015), rot=(0, 0, k * HALF)))), mark, "glaze", tones=tone(0.60, 0.0))
    for x, y, r, color in ((-0.320, -0.060, 0.105, "red"), (-0.360, 0.110, 0.080, "yellow")):
        p.add(orb(r, (x, y, 1.055 + r * 0.55), 12, 8), color, "glaze", lift=0.06)
    return finish([p], reach=0.16)


# --- 9: Simyacı Şatosu ---
def hedge_flasks():
    """İksir dökülünce azmış çit: köpük köpük kabarmış, üstünde ışıldayan mantarlar ve kıvrık filizler bitmiş."""
    p, dice = Piece("hedge_flasks", smooth=52), random.Random(53)
    foam = [orb((r, r * 1.05, r), (x, y, z), 12, 8) for x, y, z, r in ((-0.740, 0.020, 1.040, 0.205), (-0.420, -0.030, 1.050, 0.140), (0.430, 0.030, 1.030, 0.190), (0.760, -0.020, 1.045, 0.150))]
    _clipped(p, dice, [_body(lambda x: 1.055 + 0.030 * sin(4.3 * x + 0.6), half=0.222)] + foam, 0.145, 0.077)
    caps = ("teal", "amethyst", "emerald")
    def shroom(at, way, size, color):
        turn = way.to_track_quat("Z", "Y").to_euler()
        p.add(placed(turned([(size * 0.30, -size * 0.55), (size * 0.20, 0), (size * 0.22, size * 0.14)], 7), at, turn), "cream", "matte", lift=0.04)
        p.add(placed(turned([(size * 0.20, size * 0.06), (size, size * 0.10), (size * 0.94, size * 0.36), (size * 0.58, size * 0.74), (0, size * 0.88)], 10), at, turn), color, "flame", tones=lambda v, t, way: 0.34 + 0.18 * way.z)
        for k in range(4):
            a = tau * k / 4 + size * 40
            spot = placed(([Vector((cos(a) * size * 0.66, sin(a) * size * 0.66, size * 0.64))], []), at, turn)[0][0]
            p.add(orb(size * 0.13, tuple(spot), 6, 3), "cream", "flame", tones=lambda v, t, way: 0.66)
    for s in (1, -1):
        for k, (x, z, size) in enumerate(((-0.820, 0.300, 0.085), (-0.640, 0.420, 0.060), (-0.160, 0.720, 0.078), (0.060, 0.600, 0.054), (0.420, 0.250, 0.072), (0.740, 0.640, 0.084), (0.860, 0.460, 0.052))):
            shroom(tuple(_spot(s, x, z, SIDE + 0.010 - 0.50 * max(size - 0.058, 0))), Vector((dice.uniform(-0.2, 0.2), s * 0.75, 1.0)).normalized(), size, caps[(k + (s > 0)) % 3])
        for x, z, e, size in ((-0.440, 0.330, 1, 1.0), (0.230, 0.420, -1, 0.85), (0.560, 0.860, 1, 0.7)):   # kıvrık filizler
            coil = [(0.0, 0.0, -0.02), (0.060, 0.090, 0.045), (0.030, 0.210, 0.055), (-0.070, 0.250, 0.05), (-0.120, 0.180, 0.05), (-0.080, 0.110, 0.045), (-0.020, 0.140, 0.05)]
            p.add(wire([tuple(_spot(s, x + e * a * size, z + b * size, SIDE + 0.010 + c * size)) for a, b, c in coil], [0.018, 0.016, 0.014, 0.012, 0.010, 0.008, 0.012], 5, 3), LEAF, "matte", lift=0.16)
    for x, y, size, k in ((-0.240, 0.070, 0.075, 0), (0.590, -0.030, 0.095, 1)):
        shroom((x, y, 1.085), Vector((dice.uniform(-0.2, 0.2), dice.uniform(-0.2, 0.2), 1)).normalized(), size, caps[k])
    return finish([p], reach=0.16)


CATALOG = {"structure": {f.__name__: f for f in (hedge_cat, hedge_goose, hedge_gears, hedge_bat, hedge_lyre, hedge_abacus, hedge_abacus_b, hedge_flasks)}}
