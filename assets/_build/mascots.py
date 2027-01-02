"""Mobilyanın şatoya göre süsü: koltuğun sırtından bakan, kitaplığın alınlığına oturan, tezgâhın arkalığına konan şatonun hayvanı.

Her hayvanın başı bir kez çizilir, üç yere üç boyda takılır (visuals/rooms/mascots.gd). `decor/seat_<ad>` koltuk ile kanepenin,
`decor/shelftop_<ad>` uzun kitaplığın, `decor/splash_<ad>` mutfak tezgâhının yerindedir; başlangıçları mobilyanınkiyle aynıdır.
Önü -Y'dedir. Çarpışmaları yoktur; tezgâhın ve rafların üstündeki eşya yerine taşmazlar.
"""
from math import cos, pi, sin, tau

from castle_kit import gear_shape
from clockworks import plate
from gilding import HALF, Piece, Vector, band, curve, finish, joined, leaf, melted, orb, placed, ring, slab, spiral, tube, turned, wire
from hide_crowns import _mirrored, _smooth
from railings import tone
from talking_doors import Skin

GILT, GLAZE, MATTE = "gilt", "glaze", "matte"


class Head:
    """Ortası `at`te, `k` boyunda baş; ölçüler yarıçapı 0,12 m olan baş içindir."""

    def __init__(self, p, at, k, rough=1.0):
        self.p, self.at, self.k, self.cell = p, Vector(at), k, 0.0150 * k * rough

    def put(self, x, y, z):
        return self.at + Vector((x, y, z)) * self.k

    def ball(self, r, at, sides=14, rings=9):
        r = (r,) * 3 if isinstance(r, (int, float)) else r
        return orb(tuple(v * self.k for v in r), self.put(*at), sides, rings)

    def skin(self, balls, color, kind=MATTE, lift=0.0, triangles=620, tones=None):
        shape = melted([self.ball(*b) for b in balls], self.cell, triangles)
        self.p.add(shape, color, kind, lift=lift, tones=tones)
        self.face = Skin(shape)

    def spot(self, x, z, wide, tall, color, out=0.0035, kind=MATTE, turn=0.0, n=14, **more):
        q = self.put(x, 0, z)
        self.p.add(self.face.patch(q.x, q.z, wide * self.k, tall * self.k, out * self.k, turn, n), color, kind, **more)

    def eye(self, x, z, r, color="black"):
        q = self.put(x, 0, z)
        at = self.face.at(q.x, q.z)
        self.p.add(orb((r * 0.86 * self.k, r * 0.55 * self.k, r * self.k), at, 11, 8), color, GLAZE, tones=tone(0.10, 0.04) if color == "black" else tone(0.52, 0.10))
        self.p.add(orb((r * 0.28 * self.k,) * 3, at + Vector((-r * 0.28, -r * 0.48, r * 0.36)) * self.k, 6, 4), "white", GLAZE, tones=tone(0.9, 0.0))

    def line(self, path, r, color, out=0.002, lift=0.0, kind=MATTE):
        q = [(self.put(x, 0, z).x, self.put(x, 0, z).z) for x, z in path]
        radii = [r * self.k * (0.5 if i in (0, len(path) - 1) else 1.0) for i in range(len(path))]
        self.p.add(wire([self.face.at(a, b, out * self.k) for a, b in q], radii, 6, 3), color, kind, lift=lift)


def cat(h):
    h.skin([((0.122, 0.094, 0.104), (0, 0, 0)), ((0.050, 0.040, 0.034), (0.030, -0.074, -0.034)), ((0.050, 0.040, 0.034), (-0.030, -0.074, -0.034))], "orange", lift=-0.04)
    for s in (1, -1):
        ear = [(s * 0.030, 0.070), (s * 0.076, 0.164), (s * 0.114, 0.036)]
        h.p.add(plate([(h.put(x, 0, z).x, h.put(x, 0, z).z) for x, z in (ear if s < 0 else ear[::-1])], 0.040 * h.k, 0.010 * h.k, (0, h.put(0, 0.012, 0).y, 0), centre=(h.put(s * 0.074, 0, 0).x, h.put(0, 0, 0.090).z)), "orange", MATTE, lift=-0.06)
        inner = [(s * 0.050, 0.078), (s * 0.076, 0.134), (s * 0.100, 0.060)]
        h.p.add(plate([(h.put(x, 0, z).x, h.put(x, 0, z).z) for x, z in (inner if s < 0 else inner[::-1])], 0.006 * h.k, 0.002 * h.k, (0, h.put(0, -0.027, 0).y, 0), centre=(h.put(s * 0.074, 0, 0).x, h.put(0, 0, 0.090).z)), "pink", MATTE, lift=0.04)
        h.spot(s * 0.030, -0.036, 0.038, 0.027, "cream", 0.004, lift=0.06)
        h.line([(s * 0.032, 0.014), (s * 0.052, 0.004), (s * 0.074, 0.018)], 0.0062, "wood_dark", lift=-0.1)
        for e in (1, -1):
            h.p.add(wire([h.put(s * 0.056, -0.092, -0.034 + e * 0.007), h.put(s * 0.116, -0.092, -0.030 + e * 0.022), h.put(s * 0.164, -0.066, -0.038 + e * 0.036)], [0.0032 * h.k, 0.0028 * h.k, 0.0010 * h.k], 5, 2), "white", MATTE, lift=0.1)
    for x, z in ((-0.030, 0.096), (0, 0.090), (0.030, 0.096)):
        h.line([(x, z), (x * 0.9, z - 0.034)], 0.0078, "wood_dark", 0.0015, lift=0.10)
    h.p.add(h.ball((0.015, 0.012, 0.011), (0, -0.112, -0.016), 9, 6), "pink", GLAZE, lift=0.0)


def goose(h):
    h.skin([((0.092, 0.092, 0.096), (0, 0, 0.010)), ((0.058, 0.060, 0.100), (0, 0.020, -0.080))], "white", lift=-0.04)
    h.p.add(melted([h.ball((0.046, 0.062, 0.018), (0, -0.106, -0.008)), h.ball((0.030, 0.030, 0.026), (0, -0.078, 0.008)), h.ball((0.040, 0.050, 0.011), (0, -0.096, -0.028))], 0.0078 * h.k, 300), "orange", GLAZE, lift=0.04)
    for s in (1, -1):
        h.eye(s * 0.048, 0.034, 0.014)
        h.spot(s * 0.062, -0.006, 0.016, 0.011, "pink", lift=0.06)
        h.p.add(orb((0.046 * h.k, 0.020 * h.k, 0.030 * h.k), h.put(s * 0.046, -0.058, -0.096), 11, 7), "blue", MATTE, lift=0.02)
    h.p.add(h.ball((0.017, 0.016, 0.019), (0, -0.064, -0.096), 9, 6), "blue", MATTE, lift=0.14)
    # Hasır şapka
    h.p.add(turned([(0.0, 0.160 * h.k), (0.052 * h.k, 0.154 * h.k), (0.064 * h.k, 0.092 * h.k), (0.130 * h.k, 0.080 * h.k), (0.132 * h.k, 0.072 * h.k), (0.060 * h.k, 0.074 * h.k)], 22, h.at, (-0.10, 0, 0)), "yellow", MATTE, lift=-0.08)
    h.p.add(turned([(0.0640 * h.k, 0.096 * h.k), (0.0665 * h.k, 0.098 * h.k), (0.0625 * h.k, 0.118 * h.k), (0.0600 * h.k, 0.116 * h.k)], 22, h.at, (-0.10, 0, 0)), "blue", MATTE, lift=0.0)


def gears(h):
    k = h.k
    h.p.add(placed(plate([(x * k, z * k) for x, z in gear_shape(12, 0.140, 0.026)], 0.050 * k, 0.010 * k), h.put(0, 0.020, 0)), "gold", GILT, lift=-0.06)
    h.p.add(placed(turned([(0.104 * k, 0.0), (0.104 * k, 0.014 * k), (0.092 * k, 0.020 * k), (0.086 * k, 0.012 * k), (0, 0.012 * k)], 28), h.put(0, -0.029, 0), (HALF, 0, 0)), "copper", GILT, lift=0.0)
    h.p.add(placed(turned([(0.086 * k, 0.0), (0, 0.0)], 28), h.put(0, -0.0436, 0), (HALF, 0, 0)), "cream", MATTE, tones=tone(0.64, 0.0))
    for s in (1, -1):
        at = h.put(s * 0.034, -0.044, 0.022)
        h.p.add(orb((0.017 * k, 0.008 * k, 0.020 * k), at, 12, 7), "white", GLAZE, tones=tone(0.72, 0.1))
        h.p.add(orb((0.008 * k, 0.005 * k, 0.011 * k), at + Vector((0.002, -0.007, -0.002)) * k, 8, 5), "black", GLAZE, tones=tone(0.1, 0.0))
        h.p.add(wire([h.put(s * 0.016, -0.045, 0.050), h.put(s * 0.036, -0.046, 0.058), h.put(s * 0.056, -0.045, 0.048)], [0.003 * k, 0.005 * k, 0.003 * k], 6, 3), "wood_dark", MATTE, lift=-0.1)
    h.p.add(wire([h.put(-0.040, -0.044, -0.024), h.put(-0.018, -0.045, -0.042), h.put(0.018, -0.045, -0.042), h.put(0.040, -0.044, -0.024)], [0.003 * k, 0.005 * k, 0.005 * k, 0.003 * k], 6, 3), "red", MATTE, lift=-0.1)
    h.p.add(h.ball((0.012, 0.016, 0.012), (0, -0.046, 0.0), 10, 6), "red", GLAZE, lift=0.06)
    h.p.add(joined([h.ball((0.0055, 0.004, 0.0055), (sin(tau * j / 12) * 0.076, -0.0425, cos(tau * j / 12) * 0.076), 6, 3) for j in range(12)]), "black", MATTE, tones=tone(0.2, 0.0))


def bat(h):
    h.skin([((0.112, 0.090, 0.100), (0, 0, 0)), ((0.040, 0.030, 0.026), (0, -0.080, -0.020))], "purple", lift=-0.14)
    for s in (1, -1):
        for size, y, color, lift in ((1.0, 0.014, "purple", -0.16), (0.58, -0.022, "pink", -0.10)):
            ear = [(s * (0.076 + x * size), 0.060 + z * size) for x, z in ((-0.046, 0.0), (-0.020, 0.090), (0.026, 0.150), (0.050, 0.070), (0.044, -0.020))]
            ear = _smooth(ear, 2, False)
            h.p.add(plate([(h.put(x, 0, z).x, h.put(x, 0, z).z) for x, z in (ear if s < 0 else ear[::-1])], (0.036 if size == 1.0 else 0.006) * h.k, (0.010 if size == 1.0 else 0.002) * h.k, (0, h.put(0, y, 0).y, 0), centre=(h.put(s * 0.080, 0, 0).x, h.put(0, 0, 0.100).z)), color, MATTE, lift=lift)
        h.eye(s * 0.044, 0.018, 0.023, "yellow")
        q = h.put(s * 0.044, 0, 0.016)
        h.p.add(orb((0.008 * h.k, 0.006 * h.k, 0.013 * h.k), h.face.at(q.x, q.z, 0.0115 * h.k), 8, 5), "black", GLAZE, tones=tone(0.1, 0.0))
        h.p.add(placed(turned([(0.0085 * h.k, 0), (0.0, 0.030 * h.k)], 8), h.put(s * 0.022, -0.098, -0.042), (pi, 0, 0)), "white", GLAZE, lift=0.1)
        # İki yana açılan küçük kanat
        wing = [(0.080, 0.010), (0.150, 0.070), (0.230, 0.060), (0.214, 0.014), (0.236, -0.040), (0.180, -0.030), (0.150, -0.070), (0.110, -0.040), (0.080, -0.060)]
        h.p.add(plate([(h.put(s * x, 0, z).x, h.put(0, 0, z).z) for x, z in (wing if s < 0 else wing[::-1])], 0.014 * h.k, 0.005 * h.k, (0, h.put(0, 0.030, 0).y, 0), centre=(h.put(s * 0.150, 0, 0).x, h.put(0, 0, 0).z)), "purple", MATTE, lift=-0.28)
    h.line([(-0.054, -0.036), (-0.024, -0.050), (0.024, -0.050), (0.054, -0.036)], 0.0050, "black", lift=-0.1)
    h.p.add(h.ball((0.015, 0.011, 0.012), (0, -0.108, -0.008), 9, 6), "pink", GLAZE, lift=-0.1)


def lyre(h):
    k = h.k
    for j in range(15):   # yaldızlı ışınlar
        a = -1.9 + 3.8 * j / 14
        h.p.add(placed(placed(leaf((0.096 if j % 2 else 0.070) * k, 0.030 * k, 0.012 * k, ribs=2), (0, 0, 0.088 * k)), h.put(0, 0.010, 0.0), (0, a, 0)), "gold", GILT, lift=0.0 if j % 2 else -0.14)
    from hide_crowns import _mask
    n = len(h.p.verts)
    _mask(h.p, (0, 0, 0), 0.0, True, "cream")
    for v in h.p.verts[n:]:
        q = h.put(v.x * 0.92, v.y * 0.90, v.z * 0.92)
        v.x, v.y, v.z = q
    for s in (1, -1):
        h.p.add(wire([h.put(s * 0.098, -0.010, 0.0), h.put(s * 0.150, -0.016, -0.030), h.put(s * 0.136, -0.016, -0.100), h.put(s * 0.190, -0.010, -0.120)], [0.014 * k, 0.012 * k, 0.011 * k, 0.003 * k], 7, 4, squash=0.5), "red", MATTE, lift=0.02)


def helm(h):
    h.skin([((0.100, 0.082, 0.096), (0, 0, 0.040)), ((0.112, 0.074, 0.046), (0, 0, -0.040))], "ruby", lift=-0.04)
    for s in (1, -1):
        h.eye(s * 0.040, 0.010, 0.026, "white")
        q = h.put(s * 0.040 + 0.004, 0, 0.006)
        h.p.add(orb((0.011 * h.k, 0.007 * h.k, 0.014 * h.k), h.face.at(q.x, q.z, 0.0125 * h.k), 8, 6), "black", GLAZE, tones=tone(0.1, 0.0))
        for j, (reach, low, r) in enumerate(((0.220, -0.064, 0.022), (0.150, -0.080, 0.020))):   # kıvrılan kollar
            way = [h.put(s * 0.070, -0.010 * j, -0.040), h.put(s * reach * 0.66, -0.022 - 0.014 * j, low - 0.010), h.put(s * reach, -0.018 - 0.014 * j, low + 0.012), h.put(s * reach * 1.02, -0.020 - 0.014 * j, low + 0.046), h.put(s * (reach - 0.030), -0.022 - 0.014 * j, low + 0.046)]
            h.p.add(wire(way, [r * h.k, r * 0.86 * h.k, r * 0.66 * h.k, r * 0.44 * h.k, r * 0.16 * h.k], 8, 3), "ruby", MATTE, lift=-0.08 * j)
    h.line([(-0.020, -0.030), (0, -0.038), (0.020, -0.030)], 0.0045, "red_dark", lift=-0.2)
    for x, z, r in ((-0.056, 0.084, 0.011), (-0.030, 0.106, 0.008), (0.060, 0.080, 0.010)):
        h.spot(x, z, r, r, "orange", lift=0.0, n=10)
    # Korsan şapkası
    hat = _mirrored(_smooth([(0, 0.196), (0.050, 0.180), (0.084, 0.140), (0.140, 0.120), (0.128, 0.092), (0.060, 0.098), (0, 0.104)], 3, False))
    hat = [(h.put(x, 0, z).x, h.put(x, 0, z).z) for x, z in hat]
    h.p.add(plate(hat, 0.060 * h.k, 0.014 * h.k, (0, h.put(0, -0.002, 0).y, 0), centre=(h.at.x, h.put(0, 0, 0.136).z)), "black", MATTE, lift=0.08)
    h.p.add(h.ball((0.018, 0.008, 0.017), (0, -0.063, 0.148), 10, 6), "white", MATTE, lift=0.0)


def frost(h):
    h.skin([((0.112, 0.092, 0.100), (0, 0, 0)), ((0.056, 0.050, 0.040), (0, -0.074, -0.030)), ((0.034, 0.024, 0.034), (0.086, 0.010, 0.080)), ((0.034, 0.024, 0.034), (-0.086, 0.010, 0.080))], "white", tones=lambda v, t, way: 0.46 + 0.26 * t)
    for s in (1, -1):
        h.eye(s * 0.040, 0.022, 0.0125)
        h.spot(s * 0.086, 0.080, 0.017, 0.017, "pink", lift=0.06)
        h.spot(s * 0.070, -0.016, 0.018, 0.012, "pink", lift=0.06)
    h.p.add(h.ball((0.020, 0.014, 0.014), (0, -0.120, -0.014), 10, 6), "black", GLAZE, tones=tone(0.14, 0.05))
    h.line([(-0.024, -0.040), (0, -0.050), (0.024, -0.040)], 0.0040, "black", lift=-0.1)
    # Ponponlu bere ve atkı
    h.p.add(turned([(0.0, 0.150 * h.k), (0.040 * h.k, 0.142 * h.k), (0.074 * h.k, 0.104 * h.k), (0.086 * h.k, 0.062 * h.k), (0.080 * h.k, 0.058 * h.k)], 20, h.put(0, 0.006, 0), (0.06, 0, 0)), "blue", MATTE, lift=0.0)
    h.p.add(turned([(0.080 * h.k, 0.056 * h.k), (0.097 * h.k, 0.060 * h.k), (0.097 * h.k, 0.084 * h.k), (0.080 * h.k, 0.088 * h.k)], 20, h.put(0, 0.006, 0), (0.06, 0, 0)), "white", MATTE, lift=0.0)
    h.p.add(h.ball(0.028, (0, 0.0, 0.164), 10, 7), "white", MATTE, lift=0.06)
    h.p.add(wire([h.put(-0.092, 0.0, -0.088), h.put(-0.050, -0.070, -0.096), h.put(0.050, -0.070, -0.096), h.put(0.092, 0.0, -0.088)], 0.021 * h.k, 8, 4), "red", MATTE, lift=0.0)


def abacus(h):
    h.skin([((0.112, 0.090, 0.100), (0, 0, 0)), ((0.052, 0.046, 0.038), (0, -0.074, -0.030)), ((0.044, 0.026, 0.044), (0.090, 0.006, 0.084)), ((0.044, 0.026, 0.044), (-0.090, 0.006, 0.084))], "wood_light", lift=0.0)
    h.spot(0, -0.030, 0.044, 0.031, "cream", 0.005, lift=0.04)
    for s in (1, -1):
        h.spot(s * 0.092, 0.086, 0.025, 0.025, "cream", lift=0.0)
    h.eye(-0.042, 0.022, 0.014)
    q = h.put(0.044, 0, 0.022)   # bir gözü düğme
    at = h.face.at(q.x, q.z, 0.002 * h.k)
    h.p.add(placed(turned([(0.023 * h.k, 0.0), (0.024 * h.k, 0.005 * h.k), (0.018 * h.k, 0.008 * h.k), (0, 0.006 * h.k)], 14), at, (HALF, 0, 0.30)), "red", GLAZE, lift=0.0)
    for e in (1, -1):
        h.p.add(tube([at + Vector((-0.010, -0.007, -e * 0.010)) * h.k, at + Vector((0.010, -0.010, e * 0.010)) * h.k], 0.0026 * h.k, 5), "white", MATTE, lift=0.1)
    h.p.add(h.ball((0.019, 0.012, 0.013), (0, -0.120, -0.014), 9, 6), "black", GLAZE, tones=tone(0.14, 0.05))
    h.line([(-0.024, -0.041), (0, -0.051), (0.024, -0.041)], 0.0038, "black", lift=-0.1)
    for s in (1, -1):   # papyon
        h.p.add(orb((0.046 * h.k, 0.020 * h.k, 0.030 * h.k), h.put(s * 0.044, -0.068, -0.100), 11, 7), "blue", MATTE, lift=0.02)
    h.p.add(h.ball((0.016, 0.018, 0.018), (0, -0.074, -0.100), 9, 6), "yellow", MATTE, lift=0.1)
    # Kurma parti külahı
    h.p.add(turned([(0.0, 0.200 * h.k), (0.046 * h.k, 0.088 * h.k), (0.040 * h.k, 0.084 * h.k)], 18, h.at, (0, 0.10, 0)), "red", GLAZE, lift=0.0)
    h.p.add(orb(0.017 * h.k, h.put(0.020, 0, 0.198), 9, 6), "yellow", GLAZE, lift=0.0)


def flasks(h):
    h.skin([((0.126, 0.090, 0.074), (0, 0, -0.016)), ((0.040, 0.040, 0.040), (0.066, -0.006, 0.058)), ((0.040, 0.040, 0.040), (-0.066, -0.006, 0.058))], "green", GLAZE, lift=-0.06)
    for s in (1, -1):
        h.p.add(h.ball(0.030, (s * 0.066, -0.026, 0.064), 14, 9), "yellow", GLAZE, tones=tone(0.52, 0.12))
        h.p.add(h.ball((0.019, 0.007, 0.010), (s * 0.064, -0.054, 0.062), 10, 6), "black", GLAZE, tones=tone(0.1, 0.0))
        h.spot(s * 0.088, -0.026, 0.018, 0.013, "pink", lift=0.0)
        h.spot(s * 0.014, 0.012, 0.005, 0.006, "black", n=8, tones=tone(0.16, 0.0))
    h.line([(-0.088, -0.022), (-0.050, -0.040), (0, -0.046), (0.050, -0.040), (0.088, -0.022)], 0.0052, "black", lift=0.0)
    h.p.add(melted([h.ball((0.022, 0.012, 0.018), (0.040, -0.088, -0.058)), h.ball((0.022, 0.010, 0.010), (0.040, -0.086, -0.044))], 0.0060 * h.k, 130), "pink", GLAZE, lift=0.0)
    for x, z, r in ((-0.030, 0.034, 0.011), (0.024, 0.040, 0.008), (-0.090, 0.006, 0.010)):
        h.spot(x, z, r, r, "green", lift=-0.34, n=10)
    # Mantardan şapka
    at = h.put(0, 0.014, 0.052)
    h.p.add(turned([(0.024 * h.k, -0.010 * h.k), (0.020 * h.k, 0.050 * h.k)], 11, at), "cream", MATTE, lift=0.04)
    h.p.add(turned([(0.018 * h.k, 0.046 * h.k), (0.064 * h.k, 0.040 * h.k), (0.070 * h.k, 0.052 * h.k), (0.056 * h.k, 0.082 * h.k), (0.030 * h.k, 0.100 * h.k), (0, 0.106 * h.k)], 18, at), "red", GLAZE, lift=0.0)
    for a, e in ((-1.2, 0.5), (-1.9, 0.7), (-0.5, 0.8), (-1.5, 1.1)):
        h.p.add(orb(0.0085 * h.k, at + Vector((cos(a) * cos(e) * 0.066, sin(a) * cos(e) * 0.066, 0.052 + sin(e) * 0.050)) * h.k, 7, 4), "white", MATTE, lift=0.1)


def flames(h):
    h.skin([((0.108, 0.090, 0.090), (0, 0, 0.010)), ((0.070, 0.062, 0.046), (0, -0.080, -0.036)), ((0.026, 0.026, 0.022), (0.030, -0.124, -0.018)), ((0.026, 0.026, 0.022), (-0.030, -0.124, -0.018)), ((0.034, 0.024, 0.020), (0.044, -0.064, 0.056)), ((0.034, 0.024, 0.020), (-0.044, -0.064, 0.056))], "ruby", lift=-0.12, triangles=760)
    for s in (1, -1):
        h.eye(s * 0.046, 0.028, 0.019, "yellow")
        q = h.put(s * 0.046, 0, 0.026)
        h.p.add(orb((0.0042 * h.k, 0.006 * h.k, 0.014 * h.k), h.face.at(q.x, q.z, 0.0085 * h.k), 7, 6), "black", GLAZE, tones=tone(0.08, 0.0))
        h.spot(s * 0.030, -0.014, 0.0085, 0.006, "black", n=10, tones=tone(0.12, 0.0))
        h.p.add(wire([h.put(s * 0.054, 0.020, 0.080), h.put(s * 0.086, 0.030, 0.120), h.put(s * 0.104, 0.040, 0.164), h.put(s * 0.088, 0.044, 0.200)], [0.021 * h.k, 0.017 * h.k, 0.011 * h.k, 0.002 * h.k], 9, 3), "gold", GILT, lift=0.0)
        for j in range(3):   # yanak yüzgeci
            h.p.add(placed(leaf(0.076 * h.k, 0.040 * h.k, 0.010 * h.k, ribs=2), h.put(s * 0.088, 0.020, 0.030 - 0.034 * j), (0, s * (1.10 + 0.36 * j), 0)), "gold_dark", MATTE, lift=0.04)
        h.p.add(placed(turned([(0.0085 * h.k, 0), (0.0, 0.026 * h.k)], 8), h.put(s * 0.044, -0.110, -0.052), (pi, 0, 0)), "white", GLAZE, lift=0.1)
    h.line([(-0.060, -0.048), (-0.030, -0.056), (0.030, -0.056), (0.060, -0.048)], 0.0046, "black", lift=-0.1)
    for j in range(3):
        h.p.add(placed(turned([(0.016 * h.k, -0.006 * h.k), (0.0, 0.044 * h.k)], 7), h.put(0, 0.010 + 0.030 * j, 0.092 - 0.010 * j), (-0.35 * j, 0, 0)), "gold", GILT, lift=0.04)


HEADS = {"cat": cat, "goose": goose, "gears": gears, "bat": bat, "lyre": lyre, "helm": helm, "frost": frost, "abacus": abacus, "flasks": flasks, "flames": flames}
HANDS = {"cat": ("orange", MATTE), "goose": ("orange", MATTE), "gears": ("gold", GILT), "bat": ("purple", MATTE), "lyre": ("gold", GILT), "helm": ("ruby", MATTE), "frost": ("white", MATTE), "abacus": ("wood_light", MATTE), "flasks": ("green", GLAZE), "flames": ("ruby", MATTE)}


def _carved(p, half, deep, back, centre, color="wood_dark", trim=0.0095):
    """Yaldız kenarlı oymalı tahta; `half` sağ yarısının çizgisi, üst ortadan başlar."""
    outline = _mirrored(half)
    p.add(plate(outline, deep, 0.010, (0, back, 0), centre=centre), color, MATTE, lift=0.06)
    edge = [(x, back - deep - 0.001, z) for x, z in half]
    p.add(tube([(-x, y, z) for x, y, z in edge[:0:-1]] + edge, trim, 7), "gold_dark", GILT, lift=0.06)


def seat(name):
    """Koltuğun ve kanepenin sırtından bakan hayvan; patileri kıvrımın üstünde."""
    p = Piece(f"seat_{name}", smooth=48)
    _carved(p, _smooth([(0, 1.236), (0.110, 1.216), (0.200, 1.130), (0.290, 1.090), (0.372, 1.040), (0.400, 0.930)], 3, False), 0.034, 0.594, (0, 1.04))
    HEADS[name](Head(p, (0, 0.494, 1.098), 1.0))
    color, kind = HANDS[name]
    for s in (1, -1):
        p.add(melted([orb((0.040, 0.046, 0.030), (s * 0.205, 0.470, 0.984), 11, 7)] + [orb((0.016, 0.020, 0.016), (s * 0.205 + j * 0.020, 0.430, 0.974), 8, 5) for j in (-1, 0, 1)], 0.0090, 170), color, kind, lift=-0.04)
        p.add(wire(spiral((s * 0.318, 0.558, 1.024), pi if s < 0 else 0.0, s, 0.030, 0.006, 1.2, 10), [0.0090, 0.0070, 0.0045], 6, 1), "gold_dark", GILT, lift=0.04)
    return finish([p], floor=False, reach=0.14)


def shelftop(name):
    """Uzun kitaplığın alınlığı: iki yana kıvrılan kaş, ortasında hayvan."""
    p = Piece(f"shelftop_{name}", smooth=48)
    _carved(p, _smooth([(0, 3.060), (0.170, 3.120), (0.260, 3.110), (0.420, 3.040), (0.620, 3.006), (0.800, 2.990), (0.806, 2.943)], 3, False), 0.050, -0.130, (0, 3.00))
    for s in (1, -1):
        p.add(wire(spiral((s * 0.268, -0.184, 3.058), HALF, -s, 0.040, 0.008, 1.3, 12), [0.015, 0.011, 0.006], 7, 1), "gold_dark", GILT, lift=0.06)
        p.add(turned([(0.0, 2.949), (0.034, 2.949), (0.038, 2.960), (0.018, 2.976), (0.036, 3.010), (0.036, 3.024), (0.014, 3.050), (0.008, 3.078), (0, 3.084)], 14, (s * 0.778, -0.176, 0)), "gold_dark", GILT, lift=0.0)
        for j in range(2):
            p.add(placed(leaf(0.130 - 0.030 * j, 0.052, 0.012, ribs=3), (s * (0.400 + 0.130 * j), -0.184, 2.990), (0, s * 1.25, 0)), "gold_dark", GILT, lift=-0.06)
    HEADS[name](Head(p, (0, -0.160, 3.060), 0.94))
    return finish([p], floor=False, reach=0.14)


def splash(name):
    """Tezgâhın duvara dayanan alçak arkalığı; hayvan ortasından bakar. Eşyanın durduğu yere taşmaz."""
    p = Piece(f"splash_{name}", smooth=48)
    _carved(p, _smooth([(0, 1.140), (0.120, 1.126), (0.240, 1.060), (0.480, 1.040), (0.800, 1.046), (0.930, 1.020), (0.960, 0.941)], 3, False), 0.030, 0.352, (0, 1.00), "wood")
    for s in (1, -1):
        for x in (0.360, 0.640):
            p.add(placed(turned([(0.030, 0.0), (0.028, 0.006), (0.014, 0.010), (0, 0.011)], 14), (s * x, 0.321, 0.994), (HALF, 0, 0)), "gold_dark", GILT, lift=0.06)
            for e in (1, -1):
                p.add(placed(leaf(0.090, 0.034, 0.009, ribs=2), (s * x + e * 0.026, 0.320, 0.994), (0, e * HALF, 0)), "gold_dark", GILT, lift=-0.06)
    HEADS[name](Head(p, (0, 0.314, 1.046), 0.60, 1.25))
    return finish([p], floor=False, reach=0.14)


CATALOG = {"decor": {f"{kind}_{name}": (lambda make=make, name=name: make(name)) for kind, make in (("seat", seat), ("shelftop", shelftop), ("splash", splash)) for name in HEADS}}
