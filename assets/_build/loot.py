"""Her şatoda bulunabilen ganimet. Şatoya özgü olanlar treasure.py içindedir.

Boylar `SIZE` ile sabittir: seviye planı, elde taşıma ve çarpışma kutusu bu ölçülere göre kurulur.
"""
from math import asin, atan2, cos, pi, sin

from shapes import loft
from treasure_art import art_uv
from gilding import (HALF, Piece, Vector, ball, band, beads, blade, box, brilliant, cabochon, curve, cylinder, finish, joined, leaf,
                     melted, moulding, orb, placed, ring, slab, sparkle, spiral, spun, stepped, tube, turned, wire)

# (en, boy, derinlik) m
SIZE = {
    "goblet_gold": (0.143, 0.210, 0.146), "crown": (0.262, 0.153, 0.265), "scepter": (0.131, 0.694, 0.131),
    "gem_ruby": (0.139, 0.115, 0.139), "gem_sapphire": (0.139, 0.115, 0.139), "gem_emerald": (0.139, 0.115, 0.139),
    "necklace": (0.203, 0.027, 0.315), "ring_box": (0.100, 0.137, 0.122), "candelabra_silver": (0.377, 0.515, 0.193),
    "vase_porcelain": (0.270, 0.450, 0.277), "vase_tall": (0.428, 0.860, 0.346), "teapot_silver": (0.376, 0.215, 0.203),
    "tray_silver": (0.503, 0.043, 0.302), "hand_mirror": (0.167, 0.037, 0.349), "jewel_egg": (0.138, 0.213, 0.135),
    "globe": (0.337, 0.426, 0.317), "mantel_clock": (0.340, 0.328, 0.146), "bust_marble": (0.367, 0.660, 0.261),
    "helmet_knight": (0.269, 0.445, 0.377), "sword_jeweled": (0.240, 0.950, 0.052),
    "painting_landscape": (1.219, 0.830, 0.079), "painting_portrait": (0.719, 0.980, 0.083), "painting_cat": (0.519, 0.530, 0.079),
    "statue_golden_cat": (0.625, 1.288, 0.621), "grandfather_clock": (0.660, 2.180, 0.413),
}


def made(p, *more, **how):
    return finish([p, *more], SIZE[p.name], **how)


def rounded(a):
    return (0, HALF, a)


def goblet_gold():
    p = Piece("goblet_gold")
    p.add(turned([(0.050, 0), (0.054, 0.003), (0.054, 0.009), (0.049, 0.012), (0.046, 0.016), (0.030, 0.025, 0.10), (0.016, 0.040, 0.05), (0.011, 0.054),
                  (0.012, 0.060), (0.020, 0.063), (0.012, 0.067)], 24, lobes=8), "gold")
    p.add(turned([(0.012, 0.064), (0.023, 0.071, 0.12), (0.025, 0.079, 0.16), (0.020, 0.087, 0.10), (0.012, 0.092), (0.017, 0.096), (0.012, 0.100)], 24, lobes=6), "gold_dark", lift=0.08)
    p.add(turned([(0.012, 0.097), (0.030, 0.104), (0.044, 0.115), (0.053, 0.132), (0.056, 0.150), (0.057, 0.172), (0.060, 0.192), (0.064, 0.203), (0.0665, 0.209),
                  (0.064, 0.211), (0.060, 0.205), (0.055, 0.190), (0.052, 0.165), (0.045, 0.135), (0.028, 0.118), (0, 0.113)], 24), "gold")
    petal = leaf(0.050, 0.034, 0.006, bend=-0.014)
    p.add(spun(placed(petal, (0, -0.028, 0.103), (0.98, 0, 0)), 8), "gold", lift=0.04)
    p.add(beads(0.0580, 0.0042, 18, 0.1535), "gold", lift=0.10)
    p.add(ring(0.0625, 0.0030, (0, 0, 0.196), 24, tube_sides=5), "gold_dark", lift=0.10)
    p.add(beads(0.0520, 0.0042, 18, 0.0125), "gold", lift=0.10)
    for i in range(6):
        a = 2 * pi * i / 6
        cabochon(p, ("ruby", "sapphire")[i % 2], 0.0088, (cos(a) * 0.0565, sin(a) * 0.0565, 0.175), rounded(a))
    return made(p)


def crown():
    p = Piece("crown")
    p.add(turned([(0.108, 0.004), (0.114, 0.004), (0.115, 0.046), (0.108, 0.046), (0.106, 0.030)], 32), "gold")
    for z, r in ((0.006, 0.1165), (0.045, 0.1175)):
        p.add(ring(r, 0.0068, (0, 0, z), 32, tube_sides=6), "gold_dark", lift=0.12)
    # Kabarık kadife başlık, tepesinde düğmesi
    p.add(turned([(0.101, 0.012), (0.104, 0.040, 0.05), (0.100, 0.068, 0.11), (0.084, 0.092, 0.16), (0.055, 0.106, 0.16), (0.022, 0.108, 0.08), (0, 0.105)], 32, lobes=8, twist=2.0), "red", "matte")
    p.add(turned([(0.015, 0.104), (0.014, 0.110), (0.007, 0.114), (0, 0.115)], 12), "gold", lift=0.1)
    for i in range(8):
        a = 2 * pi * i / 8 + pi / 8
        x, y = cos(a), sin(a)
        turn = a + HALF
        if i % 2:  # zambak
            p.add(placed(leaf(0.078, 0.036, 0.013, bend=0.010), (x * 0.112, y * 0.112, 0.042), (0, 0, turn)), "gold")
            for s in (1, -1):
                p.add(placed(wire([(0, 0, 0), (s * 0.014, -0.004, 0.018), (s * 0.030, -0.008, 0.026), (s * 0.034, -0.010, 0.014), (s * 0.026, -0.009, 0.011)], [0.0065, 0.0075, 0.0062, 0.005, 0.0035], 6, 3),
                              (x * 0.113, y * 0.113, 0.050), (0, 0, turn)), "gold")
            p.add(placed(box((0.030, 0.012, 0.007), (0, 0, 0), 0.003), (x * 0.115, y * 0.115, 0.068), (0, 0, turn)), "gold_dark", lift=0.12)
            p.add(orb(0.0095, (x * 0.1225, y * 0.1225, 0.124), 8, 6), "white", "glaze", lift=0.12)
        else:  # taşlı sivri uç
            spike = [(0.030, 0), (0.024, 0.022), (0.013, 0.052), (0.0070, 0.088), (0.0060, 0.094)]
            p.add(placed(turned(spike, 10, squash=(1, 0.42)), (x * 0.113, y * 0.113, 0.042), (0.09, 0, turn)), "gold")
            p.add(orb(0.0125, (x * 0.1215, y * 0.1215, 0.140), 9, 6), "gold", lift=0.12)
            cabochon(p, "emerald", 0.0075, (x * 0.1235, y * 0.1235, 0.064), rounded(a))
        cabochon(p, ("ruby", "sapphire")[i % 2], 0.0105, (x * 0.1150, y * 0.1150, 0.0258), rounded(a))
    return made(p)


def scepter():
    p = Piece("scepter")
    p.add(turned([(0, 0.0), (0.012, 0.003), (0.020, 0.014, 0.10), (0.021, 0.024, 0.14), (0.014, 0.036), (0.009, 0.040)], 18, lobes=6), "gold")
    p.add(turned([(0.0120, 0.036 + 0.484 * k / 14, 0.16) for k in range(15)], 18, lobes=6, twist=18.0), "gold_dark", lift=0.12)
    for z in (0.052, 0.205, 0.225, 0.425, 0.515):
        p.add(turned([(0.012, -0.010), (0.019, -0.006), (0.0215, 0), (0.019, 0.006), (0.012, 0.010)], 14, (0, 0, z)), "gold", lift=0.05)
    p.add(turned([(0.012, 0.205), (0.0165, 0.215), (0.012, 0.225)], 12), "blue_dark", "glaze")
    p.add(turned([(0.012, 0.505), (0.017, 0.525), (0.030, 0.548), (0.036, 0.562, 0.12), (0.032, 0.568), (0.0, 0.560)], 18, lobes=6), "gold")
    stone = brilliant(0.045, 0.105, (0, 0, 0.548), 6, pavilion=0.52)
    p.add(stone, "amethyst", "jewel", tones=sparkle(stone, 3))
    claw = wire([(0, -0.028, 0.556), (0, -0.049, 0.582), (0, -0.0525, 0.610), (0, -0.041, 0.640), (0, -0.019, 0.660), (0, -0.010, 0.668)], [0.0070, 0.0100, 0.0100, 0.0076, 0.006, 0.006], 6, 3)
    p.add(spun(claw, 6), "gold")
    p.add(turned([(0.012, 0.660), (0.016, 0.667), (0.010, 0.674), (0.005, 0.677)], 12), "gold")
    for turn in (0, HALF):
        p.add(placed(slab([(-0.0045, 0), (0.0045, 0), (0.0035, 0.008), (0.012, 0.007), (0.012, 0.016), (0.0035, 0.015), (0.0045, 0.024), (-0.0045, 0.024), (-0.0035, 0.015), (-0.012, 0.016), (-0.012, 0.007), (-0.0035, 0.008)], 0.005),
                     (0, 0, 0.674), (0, 0, turn)), "gold", lift=0.12)
        break
    return made(p)


def gem(name, color):
    """Üç taşın kesimi de ayrıdır: rengi seçemeyen oyuncu biçiminden tanır."""
    p = Piece(name, smooth=1)
    if color == "emerald":
        stone = stepped((0.139, 0.139), 0.115)
    elif color == "sapphire":  # yastık kesim
        stone = brilliant(0.0695, 0.115, sides=12, pavilion=0.66)
        stone = ([Vector((v.x * k, v.y * k, v.z)) for v in stone[0] for k in (1.0 - 0.13 * abs(sin(2 * atan2(v.y, v.x))) ** 1.5 * -1.0 if v.x or v.y else 1.0,)], stone[1])
    else:
        stone = brilliant(0.0695, 0.115, sides=8, pavilion=0.68)
    p.add(stone, color, "jewel", tones=sparkle(stone, {"ruby": 1, "sapphire": 2, "emerald": 3}[color], 0.12, 0.98))
    return made(p)


def necklace():
    p = Piece("necklace")
    n = 24
    for i in range(n):
        a = 2 * pi * (i + 0.5) / n - HALF
        near = (1 - sin(a)) / 2  # öndekiler iri
        r = 0.0078 + 0.0052 * near
        x, y = cos(a) * 0.089, sin(a) * 0.118 + 0.022
        p.add(orb(r, (x, y, r), 8, 6), "white", "glaze", lift=0.05 + 0.03 * (i % 2))
        b = a + pi / n
        p.add(orb(0.0046, (cos(b) * 0.089, sin(b) * 0.118 + 0.022, 0.0105), 5, 3), "gold", lift=0.10)
    y = -0.128
    p.add(turned([(0.030, 0.001), (0.0335, 0.004), (0.0325, 0.010), (0.026, 0.013), (0.022, 0.009), (0, 0.008)], 24, (0, y, 0), squash=(0.92, 1.12)), "gold")
    p.add(placed(beads(0.0318, 0.0040, 16, 0.0105, (0.92, 1.12)), (0, y, 0)), "gold", lift=0.18)
    stone = brilliant(0.0225, 0.026, (0, y, 0.000), 8, (0.88, 1.10), pavilion=0.45)
    p.add(stone, "emerald", "jewel", tones=sparkle(stone, 5))
    p.add(wire([(-0.010, y + 0.034, 0.010), (0, y + 0.046, 0.012), (0.010, y + 0.034, 0.010)], 0.0035, 6), "gold", lift=0.05)
    for x, yy, r in ((0, y - 0.045, 0.0085), (-0.020, y - 0.034, 0.0060), (0.020, y - 0.034, 0.0060)):
        p.add(orb(r, (x, yy, r + 0.001), 8, 6), "white", "glaze", lift=0.08)
        p.add(orb(0.0036, (x * 0.86, yy + r + 0.002, 0.008), 5), "gold", lift=0.1)
    return made(p)


def ring_box():
    p = Piece("ring_box")
    p.add(box((0.096, 0.086, 0.046), (0, 0, 0.026), 0.012), "red_dark", "matte", lift=0.10)
    for z in (0.0145, 0.0400):
        p.add(moved_frame(0.0965, 0.0865, 0.0034, z), "gold")
    p.add(box((0.082, 0.072, 0.010), (0, 0, 0.050), 0.004), "white", "matte")
    p.add(cylinder(0.0115, 0.066, (-0.033, 0.010, 0.053), 10, (0, HALF, 0)), "cream", "matte", lift=0.1)
    p.add(cylinder(0.0115, 0.066, (-0.033, -0.010, 0.053), 10, (0, HALF, 0)), "cream", "matte", lift=0.1)
    p.add(ring(0.0215, 0.0042, (0, 0, 0.069), 24, (HALF, 0, 0), 7), "gold")
    for s in (1, -1):
        p.add(orb(0.0036, (s * 0.0135, 0, 0.0865), 6), "diamond", "jewel", lift=0.2)
    p.add(turned([(0.004, 0.086), (0.0095, 0.094), (0.0088, 0.095), (0, 0.090)], 12), "gold")
    stone = brilliant(0.0125, 0.017, (0, 0, 0.088), 8, pavilion=0.55)
    p.add(stone, "diamond", "jewel", tones=sparkle(stone, 2, 0.10, 0.95))
    for i in range(4):
        a = HALF * i + pi / 4
        p.add(tube([(cos(a) * 0.006, sin(a) * 0.006, 0.088), (cos(a) * 0.0125, sin(a) * 0.0125, 0.0985)], [0.002, 0.0014], 5), "gold", lift=0.1)
    lid = Piece("ring_box_lid", (0, 0.045, 0.052))
    tilt = (-0.2, 0, 0)
    lid.add(box((0.096, 0.030, 0.084), (0, 0.055, 0.094), 0.013, tilt), "red_dark", "matte", lift=0.10)
    lid.add(placed(moulding(0.099, 0.088, [(0, -0.003), (0, 0.003), (0.006, 0.004), (0.006, -0.003)]), (0, 0.0372, 0.0470), tilt), "gold")
    lid.add(placed(box((0.080, 0.012, 0.068), (0, 0, 0), 0.005), (0, 0.0412, 0.0910), tilt), "white", "matte")
    lid.add(placed(joined([orb((0.0045, 0.0025, 0.0045), (x, 0, z), 6, 4) for x, z in ((0, 0), (-0.020, 0.016), (0.020, 0.016), (-0.020, -0.016), (0.020, -0.016))]), (0, 0.0350, 0.0897), tilt), "gold", lift=0.1)
    lid.add(box((0.018, 0.008, 0.012), (0, 0.058, 0.136), 0.003, tilt), "gold", lift=0.1)
    return made(p, lid)


def moved_frame(w, d, r, z):
    """Kutunun çevresini saran ince altın şerit."""
    c = 0.010
    path = []
    for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        a = [(sx * (w / 2 - c), sy * d / 2, z), (sx * w / 2, sy * (d / 2 - c), z)]
        path += a[::-1] if sx * sy > 0 else a
    return tube(path, r, 5, closed=True)


def candelabra_silver():
    p = Piece("candelabra_silver")
    p.add(turned([(0.092, 0), (0.0965, 0.004), (0.0965, 0.011), (0.088, 0.015), (0.080, 0.018, 0.08), (0.050, 0.030, 0.14), (0.026, 0.048, 0.06), (0.016, 0.066), (0.013, 0.082)], 30, lobes=10), "silver")
    p.add(beads(0.0915, 0.0062, 22, 0.0145), "silver", lift=0.14)
    p.add(turned([(0.013, 0.078), (0.022, 0.084), (0.023, 0.090), (0.014, 0.096), (0.014, 0.102, 0.05), (0.026, 0.122, 0.16), (0.029, 0.138, 0.18), (0.021, 0.158, 0.10), (0.011, 0.172), (0.012, 0.180),
                  (0.021, 0.186), (0.021, 0.194), (0.012, 0.200)], 18, lobes=6), "silver")
    p.add(turned([(0.014, 0.196), (0.024, 0.206), (0.026, 0.216), (0.018, 0.228), (0.010, 0.240), (0.0095, 0.300), (0.013, 0.316), (0.018, 0.322), (0.013, 0.330), (0.012, 0.342)], 12), "silver")
    p.add(spun(placed(leaf(0.046, 0.022, 0.007, bend=0.008), (0, -0.012, 0.228), (0.10, 0, 0)), 4, 0.5), "silver", lift=0.05)
    for s in (1, -1):
        p.add(wire([(s * 0.014, 0, 0.214), (s * 0.050, 0, 0.196), (s * 0.092, 0, 0.188), (s * 0.130, 0, 0.206), (s * 0.152, 0, 0.242), (s * 0.155, 0, 0.300)], [0.012, 0.0105, 0.0095, 0.0095, 0.009, 0.008], 7, 3), "silver")
        p.add(wire(spiral((s * 0.074, 0, 0.226), -HALF, s, 0.032, 0.007, 1.15, 10), [0.0085, 0.0075, 0.0060, 0.0050], 7, 1), "silver")
        p.add(ball(0.0095, (s * 0.074, 0, 0.226), 8, 5), "silver", lift=0.12)
        p.add(wire(spiral((s * 0.132, 0, 0.254), 0 if s < 0 else pi, -s, 0.020, 0.005, 0.9, 7), [0.0065, 0.0055, 0.0045], 6, 1), "silver")
    for x, z in ((0, 0.34), (0.155, 0.30), (-0.155, 0.30)):
        p.add(turned([(0.008, -0.004), (0.028, 0.005), (0.0345, 0.013), (0.0330, 0.016), (0.019, 0.012), (0.0225, 0.028), (0.0225, 0.033), (0.015, 0.033)], 16, (x, 0, z)), "silver")
        # Eriyip akmış mum
        p.add(turned([(0.0150, 0.020), (0.0150, 0.085), (0.0158, 0.112), (0.0150, 0.121), (0.0105, 0.123), (0.0055, 0.117), (0, 0.116)], 10, (x, 0, z), wave=lambda a, r, h, k: (r, h + (0.004 * sin(2 * a + z * 30) if k in (2, 3, 4) else 0))), "white", "matte", lift=0.06)
        for a, long in ((0.6 + z * 9, 0.048), (2.5 + z * 7, 0.030), (4.4 + z * 5, 0.062)):
            u, v = x + cos(a) * 0.0152, sin(a) * 0.0152
            p.add(wire([(x + cos(a) * 0.012, sin(a) * 0.012, z + 0.121), (u, v, z + 0.113), (u, v, z + 0.113 - long * 0.6), (u, v, z + 0.113 - long)], [0.0030, 0.0036, 0.0034, 0.0048], 5, 1), "white", "matte", lift=0.12)
        p.add(cylinder(0.0014, 0.014, (x, 0, z + 0.115), 5), "black", "matte")
        flame = [(0, 0.0), (0.0072, 0.006), (0.0106, 0.015), (0.0086, 0.027), (0.0042, 0.039), (0, 0.048)]
        p.add(turned(flame, 10, (x, 0, z + 0.127)), "flame", "flame", tones=[0.95 - 0.16 * (k // 10) for k in range(50)])
    return made(p)


def vase_porcelain():
    p = Piece("vase_porcelain")
    n = 28
    body = [(0.074, 0.018), (0.090, 0.050), (0.112, 0.095), (0.128, 0.145), (0.1345, 0.200), (0.130, 0.250), (0.113, 0.298), (0.088, 0.335), (0.066, 0.360), (0.054, 0.380)]
    p.wrap(turned(body, n), "porcelain", 0.018, 0.372, n)
    p.add(turned([(0.070, 0), (0.077, 0.003), (0.079, 0.011), (0.075, 0.019), (0.060, 0.022)], n), "gold")
    p.add(turned([(0.050, 0.372), (0.058, 0.374), (0.061, 0.380), (0.057, 0.386), (0.050, 0.388)], n), "gold")
    p.add(turned([(0.050, 0.384), (0.048, 0.400), (0.053, 0.422), (0.066, 0.440), (0.073, 0.446), (0.066, 0.449), (0.056, 0.440), (0.043, 0.418), (0.036, 0.385), (0, 0.375)], n), "white", "glaze", lift=0.05)
    p.add(ring(0.0725, 0.0042, (0, 0, 0.446), n, tube_sides=6), "gold", lift=0.05)
    p.add(spun(placed(leaf(0.040, 0.018, 0.004, bend=-0.012), (0, -0.0492, 0.388), (0.10, 0, 0)), 8), "blue_dark", "glaze", lift=0.10)
    return made(p)


def vase_tall():
    p = Piece("vase_tall")
    n = 30
    p.add(turned([(0.112, 0), (0.120, 0.005), (0.121, 0.022), (0.110, 0.030), (0.094, 0.038), (0.074, 0.058), (0.066, 0.078), (0.076, 0.088), (0.060, 0.096)], n), "gold")
    p.add(beads(0.112, 0.009, 20, 0.031), "gold", lift=0.12)
    body = [(0.066, 0.090), (0.090, 0.150), (0.122, 0.240), (0.147, 0.330), (0.163, 0.420), (0.169, 0.500), (0.163, 0.570), (0.141, 0.640), (0.109, 0.700), (0.080, 0.742)]
    # Omuzda tavus tüyü resmi, altında sade sır
    p.add(turned(body[:5], n), "teal", "glaze")
    p.wrap(turned(body[4:], n), "peacock", 0.420, 0.880, n, turns=2)
    p.add(spun(placed(leaf(0.215, 0.052, 0.006, bend=-0.018), (0, -0.0665, 0.094), (0.445, 0, 0)), 9), "gold", lift=0.02)
    for z, r in ((0.420, 0.1645), (0.742, 0.082)):
        p.add(turned([(r - 0.010, -0.012), (r + 0.002, -0.010), (r + 0.006, 0), (r + 0.002, 0.010), (r - 0.010, 0.012)], n, (0, 0, z)), "gold")
        p.add(beads(r + 0.0045, 0.0085, 26 if r > 0.1 else 14, z), "gold", lift=0.14)
    p.add(turned([(0.074, 0.740), (0.066, 0.770), (0.072, 0.805), (0.094, 0.840), (0.109, 0.853), (0.098, 0.858), (0.080, 0.840), (0.058, 0.800), (0.052, 0.760), (0, 0.745)], n), "teal", "glaze", lift=0.05)
    p.add(ring(0.106, 0.0070, (0, 0, 0.853), n, tube_sides=6), "gold", lift=0.05)
    for s in (1, -1):
        p.add(wire([(s * 0.072, 0, 0.792), (s * 0.115, 0, 0.820), (s * 0.166, 0, 0.810), (s * 0.192, 0, 0.752), (s * 0.188, 0, 0.680), (s * 0.166, 0, 0.622), (s * 0.150, 0, 0.606)], [0.012, 0.012, 0.013, 0.014, 0.014, 0.012, 0.014], 8, 4), "gold")
        p.add(wire(spiral((s * 0.148, 0, 0.770), HALF, s, 0.034, 0.007, 1.1, 9), [0.0095, 0.008, 0.006], 7, 1), "gold")
        p.add(orb(0.010, (s * 0.148, 0, 0.770), 8, 5), "gold", lift=0.12)
        cabochon(p, "ruby", 0.013, (s * 0.1505, 0, 0.606), (0, s * HALF, 0))
    return made(p)


def teapot_silver():
    p = Piece("teapot_silver")
    p.add(turned([(0.050, 0), (0.054, 0.003), (0.054, 0.009), (0.044, 0.014), (0.036, 0.020)], 28), "silver")
    p.add(turned([(0.036, 0.016), (0.062, 0.026, 0.08), (0.088, 0.044, 0.13), (0.1005, 0.068, 0.15), (0.1015, 0.092, 0.15), (0.092, 0.118, 0.13), (0.074, 0.140, 0.08), (0.058, 0.150)], 40, lobes=10), "silver")
    p.add(turned([(0.052, 0.146), (0.061, 0.150), (0.063, 0.155), (0.057, 0.160), (0.050, 0.160)], 28), "silver", lift=0.05)
    p.add(beads(0.0600, 0.0046, 20, 0.1575), "gold", lift=0.12)
    p.add(turned([(0.054, 0.158), (0.052, 0.166, 0.05), (0.042, 0.177, 0.12), (0.024, 0.185, 0.10), (0.010, 0.189), (0, 0.189)], 30, lobes=10), "silver")
    p.add(turned([(0.007, 0.186), (0.006, 0.192), (0.013, 0.199, 0.14), (0.013, 0.206, 0.14), (0.007, 0.212), (0, 0.214)], 18, lobes=6), "gold")
    spout = [(0.080, 0, 0.070), (0.112, 0, 0.076), (0.136, 0, 0.098), (0.150, 0, 0.126), (0.172, 0, 0.152), (0.194, 0, 0.163)]
    p.add(wire(spout, [0.030, 0.0265, 0.0205, 0.0155, 0.0125, 0.0135], 10, 3, squash=0.86), "silver")
    p.add(placed(turned([(0.0135, -0.004), (0.0165, 0.0), (0.0145, 0.004), (0.009, 0.002), (0, -0.003)], 12), (0.1935, 0, 0.1615), (0, 1.02, 0)), "silver", lift=0.08)
    p.add(wire([(-0.074, 0, 0.142), (-0.104, 0, 0.158), (-0.122, 0, 0.160)], [0.0085, 0.0085, 0.010], 8, 3), "silver")
    p.add(wire([(-0.086, 0, 0.050), (-0.112, 0, 0.050), (-0.130, 0, 0.062)], [0.0085, 0.0085, 0.010], 8, 3), "silver")
    p.add(wire([(-0.118, 0, 0.160), (-0.150, 0, 0.154), (-0.169, 0, 0.128), (-0.166, 0, 0.094), (-0.146, 0, 0.070), (-0.126, 0, 0.059)], [0.0095, 0.0115, 0.0125, 0.0120, 0.0105, 0.0095], 9, 3), "wood_dark", "glaze", lift=0.10)
    p.add(wire([(-0.140, 0, 0.158), (-0.150, 0, 0.170), (-0.163, 0, 0.174)], [0.007, 0.006, 0.004], 6, 3), "wood_dark", "glaze", lift=0.10)
    for x, z, tilt in ((-0.119, 0.160, 1.5), (-0.128, 0.060, 0.95)):
        p.add(placed(turned([(0.009, -0.005), (0.0135, -0.002), (0.0135, 0.002), (0.009, 0.005)], 12), (x, 0, z), (0, tilt, 0)), "gold", lift=0.05)
    return made(p)


def tray_silver():
    p = Piece("tray_silver")
    flat = (1, 0.72)
    n = 40

    def ripple(a, r, z, k):
        return (r * (1 + 0.022 * cos(10 * a)), z) if k in (2, 3, 4, 5) else (r, z)

    p.add(turned([(0.150, 0.0), (0.172, 0.001), (0.196, 0.016), (0.207, 0.0225), (0.206, 0.0265), (0.194, 0.0235), (0.170, 0.0085), (0.160, 0.0070), (0.150, 0.0078)], n, squash=flat, wave=ripple), "silver")
    floor = turned([(0.1605, 0.0060), (0.1590, 0.0088), (0, 0.0088)], n, squash=flat)
    p.draw(floor, "tray", lambda v, f: (0.5 + v.x / 0.322, 0.5 + v.y / 0.232), "gilt")
    p.add(joined([orb(0.0068, (cos(a) * r, sin(a) * r * 0.72, 0.0258), 5, 3) for a, r in ((2 * pi * i / 40, 0.2035 * (1 + 0.022 * cos(10 * 2 * pi * i / 40))) for i in range(40))]), "silver", lift=0.12)
    p.add(ring(0.163, 0.0028, (0, 0, 0.0092), n, tube_sides=5, squash=flat), "gold", lift=0.05)
    for s in (1, -1):
        p.add(wire([(s * 0.190, -0.050, 0.024), (s * 0.222, -0.050, 0.030), (s * 0.244, -0.028, 0.036), (s * 0.248, 0, 0.037), (s * 0.244, 0.028, 0.036), (s * 0.222, 0.050, 0.030), (s * 0.190, 0.050, 0.024)],
                   [0.0075, 0.0062, 0.0068, 0.0082, 0.0068, 0.0062, 0.0075], 8, 3), "gold")
        for t in (1, -1):
            p.add(wire(spiral((s * 0.214, t * 0.033, 0.030), t * HALF, -s * t, 0.015, 0.004, 0.9, 7, "xy"), [0.0045, 0.004, 0.003], 6, 1), "gold")
    return made(p)


def hand_mirror():
    p = Piece("hand_mirror")
    y, z = 0.104, 0.012

    def scallop(a, r, h, k):
        return (r * (1 + 0.030 * abs(cos(6 * a)) ** 0.6), h) if k in (1, 2, 3) else (r, h)

    p.add(turned([(0.060, 0.000), (0.076, 0.002), (0.0795, 0.009), (0.077, 0.016), (0.068, 0.020), (0.0625, 0.0165), (0.060, 0.013)], 48, (0, y, 0), wave=scallop), "gold")
    p.add(placed(beads(0.0672, 0.0046, 26, 0.0), (0, y, 0.0192)), "gold", lift=0.14)
    p.draw(turned([(0.0632, 0.012), (0.0622, 0.0158), (0, 0.0168)], 30, (0, y, 0)), "mirror", lambda v, f: (0.5 + v.x / 0.127, 0.5 + (v.y - y) / 0.127), "glaze")
    for a, color in ((HALF, "ruby"), (0.0, "sapphire"), (pi, "sapphire")):
        cabochon(p, color, 0.0070, (cos(a) * 0.0730, y + sin(a) * 0.0730, 0.0165))
    for s in (1, -1):
        p.add(wire(spiral((s * 0.031, 0.025, z), -0.3 if s > 0 else pi + 0.3, s, 0.019, 0.005, 1.0, 8, "xy"), [0.0062, 0.0055, 0.0042], 6, 1), "gold")
        p.add(placed(leaf(0.046, 0.020, 0.007, bend=0.006), (s * 0.010, 0.024, 0.014), (-HALF, s * 0.62, 0)), "gold", lift=0.05)
    grip = [(0.0115, 0.0), (0.0125, 0.006), (0.0085, 0.013), (0.0095, 0.030, 0.10), (0.0135, 0.060, 0.16), (0.0145, 0.080, 0.16), (0.0110, 0.104, 0.10), (0.0080, 0.118), (0.0125, 0.124), (0.0125, 0.130), (0.0070, 0.136)]
    grip = [(r, q * 1.14, *more) for r, q, *more in grip]
    p.add(turned(grip, 18, (0, 0.028, z), (HALF, 0, 0), lobes=6), "gold")
    p.add(ring(0.0135, 0.0026, (0, 0.021, z), 14, (HALF, 0, 0), 5), "gold_dark", lift=0.15)
    p.add(ball(0.0145, (0, -0.139, 0.0145), 12, 7), "ruby", "jewel", lift=0.06)
    p.add(placed(turned([(0.008, 0), (0.0155, 0.005), (0.0135, 0.010)], 12), (0, -0.126, 0.0135), (HALF, 0, 0)), "gold", lift=0.05)
    return made(p)


def jewel_egg():
    p = Piece("jewel_egg")
    p.add(turned([(0.040, 0), (0.046, 0.002), (0.047, 0.007), (0.040, 0.011), (0.026, 0.014), (0.018, 0.019)], 24), "gold")
    p.add(beads(0.0415, 0.0042, 18, 0.0105), "gold", lift=0.12)
    foot = wire([(0, -0.030, 0.012), (0, -0.034, 0.022), (0, -0.022, 0.032), (0, -0.026, 0.043), (0, -0.040, 0.056), (0, -0.046, 0.066)], [0.0060, 0.0048, 0.0042, 0.0050, 0.0045, 0.0030], 7, 3)
    p.add(spun(foot, 3), "gold")
    p.add(turned([(0.004, 0.018), (0.009, 0.026), (0.006, 0.034), (0.010, 0.040)], 10), "gold")

    def shell(z, slip=0.0):  # yumurtanın yüzeyi
        t = min(max((z - 0.038) / 0.152, 0.0), 1.0)
        return 0.0600 * (max(1 - (2 * t ** 0.76 - 1) ** 2, 0)) ** 0.5 + slip

    egg = [(shell(z), z) for z in (0.0385, 0.042, 0.050, 0.062, 0.078, 0.096, 0.112, 0.130, 0.148, 0.164, 0.177, 0.186, 0.1895)]
    p.add(turned([(0, 0.038)] + egg + [(0, 0.190)], 24), "blue_dark", "glaze", lift=0.06)
    cells = 8
    for way in (1, -1):  # altın kafes
        for i in range(cells):
            path = []
            for k in range(9):
                z = 0.052 + (0.170 - 0.052) * k / 8
                a = 2 * pi * (i + way * k * 0.25) / cells
                path.append((cos(a) * shell(z, 0.0008), sin(a) * shell(z, 0.0008), z))
            p.add(tube(path, 0.0019, 4), "gold", lift=0.12)
    for row in range(1, 8, 2):
        z = 0.052 + (0.170 - 0.052) * row / 8
        for i in range(cells):
            a = 2 * pi * (i + (row * 0.25) % 0.5) / cells
            r = shell(z, 0.001)
            if row == 3:
                cabochon(p, ("ruby", "white")[i % 2], 0.0055, (cos(a) * r, sin(a) * r, z), rounded(a))
            elif (i + row // 2) % 2 == 0:
                p.add(orb(0.0050, (cos(a) * (r + 0.001), sin(a) * (r + 0.001), z), 6, 4), "white", "glaze", lift=0.12)
    z = 0.118
    p.add(turned([(shell(z - 0.005), z - 0.005), (shell(z - 0.004, 0.0045), z - 0.004), (shell(z + 0.004, 0.0045), z + 0.004), (shell(z + 0.005), z + 0.005)], 24), "gold")
    p.add(beads(shell(z, 0.0040), 0.0042, 20, z), "white", "glaze", lift=0.12)
    p.add(turned([(0.018, 0.182), (0.019, 0.187), (0.012, 0.192), (0.006, 0.194)], 14), "gold")
    p.add(spun(placed(leaf(0.016, 0.009, 0.003, bend=0.004), (0, -0.0125, 0.187), (0.35, 0, 0)), 6), "gold", lift=0.1)
    stone = brilliant(0.0085, 0.018, (0, 0, 0.1945), 6, pavilion=0.55)
    p.add(stone, "ruby", "jewel", tones=sparkle(stone, 4))
    return made(p)


def globe():
    p = Piece("globe")
    p.add(turned([(0.112, 0), (0.118, 0.004), (0.118, 0.014), (0.108, 0.020), (0.096, 0.024), (0.060, 0.030), (0.034, 0.040), (0.022, 0.054), (0.026, 0.062), (0.026, 0.070), (0.016, 0.078), (0.016, 0.092), (0.020, 0.098)], 26), "wood", "matte", lift=0.04)
    for z, r in ((0.021, 0.106), (0.066, 0.0265)):
        p.add(ring(r, 0.0040, (0, 0, z), 26, tube_sides=6), "gold", lift=0.05)
    p.add(spun(placed(ball((0.013, 0.016, 0.009), (0, 0, 0), 8, 5), (0, -0.104, 0.007)), 3, 0.5), "gold", lift=0.05)
    c, r, lean = Vector((0, 0, 0.262)), 0.146, 0.41
    sides, rows = 24, 14
    prof = [(sin(pi * i / rows) * r, -cos(pi * i / rows) * r) for i in range(rows + 1)]
    prof[0], prof[-1] = (0, -r), (0, r)
    ball_ = turned(prof, sides)
    p.wrap(ball_, "globe", -1, 1, sides, "matte")
    k = len(p.uvs) - sum(len(f) for f in ball_[1])
    for face in ball_[1]:  # enlemi yükseklik değil açı belirler
        for i in face:
            v = ball_[0][i]
            u = p.uvs[k][0]
            p.uvs[k] = (u, art_uv("globe", 0, 0.5 + asin(max(min(v.z / r, 1), -1)) / pi)[1])
            k += 1
    p.verts[-len(ball_[0]):] = placed(ball_, c, (0, lean, 0))[0]
    axis = Vector((sin(lean), 0, cos(lean)))
    for s in (1, -1):
        p.add(placed(turned([(0.009, 0), (0.011, 0.004), (0.007, 0.010), (0.007, 0.018), (0.010, 0.022), (0.006, 0.028), (0, 0.030)], 12), c + axis * s * (r - 0.002), (0, lean + (0 if s > 0 else pi), 0)), "gold")
    arc = []  # pirinç boylam yayı
    for i in range(19):
        a = lean - pi * i / 18
        way = Vector((sin(a), 0, cos(a)))
        arc.append((c + way * (r + 0.0135)))
    band = []
    for q in arc:
        way = (q - c).normalized()
        band.append([q + way * u + Vector((0, v, 0)) for u, v in ((0.0055, -0.0085), (0.0055, 0.0085), (-0.0055, 0.0085), (-0.0055, -0.0085))])
    p.add(loft(band), "gold")
    p.add(wire([(0, 0, 0.088), (-0.004, 0, 0.096), (-0.012, 0, 0.103)], [0.012, 0.010, 0.013], 8, 3), "gold")
    return made(p)


def _dial(p, at, r, hour=-0.72, minute=0.52):
    """Yüzü -Y'ye bakan saat kadranı: resimli yüz, pirinç çember, mavi ibreler."""
    x, y, z = at
    face = turned([(r, 0), (r, 0.006), (0, 0.007)], 32, at, (HALF, 0, 0))
    p.draw(face, "clock", lambda v, f: (0.5 + (v.x - x) / (2 * r) * 0.98, 0.5 + (v.z - z) / (2 * r) * 0.98), "glaze")
    p.add(band([(r * 0.95, 0), (r * 1.16, 0.0), (r * 1.18, r * 0.07), (r * 1.10, r * 0.15), (r * 1.02, r * 0.15), (r * 0.96, r * 0.08)], 28, at, (HALF, 0, 0)), "gold")
    for turn, long, wide, out in ((hour, 0.50, 0.105, 0.010), (minute, 0.76, 0.080, 0.0125)):
        hand = [(-wide * 0.22, -0.12), (wide * 0.22, -0.12), (wide * 0.22, long * 0.45), (wide * 0.62, long * 0.62), (wide * 0.30, long * 0.76), (0, long), (-wide * 0.30, long * 0.76), (-wide * 0.62, long * 0.62), (-wide * 0.22, long * 0.45)]
        p.add(placed(slab([(u * r, v * r) for u, v in hand], r * 0.022), (x, y - out, z), (0, turn, 0)), "blue_dark", "glaze", lift=-0.10)
    p.add(turned([(r * 0.07, 0), (r * 0.06, r * 0.05), (0, r * 0.07)], 12, (x, y - 0.013, z), (HALF, 0, 0)), "gold", lift=0.1)


def mantel_clock():
    p = Piece("mantel_clock")
    p.add(joined([box((0.330, 0.136, 0.016), (0, 0, 0.016), 0.005), box((0.306, 0.116, 0.014), (0, 0, 0.030), 0.004)]), "wood_dark", "matte", lift=0.08)
    for sx in (1, -1):
        for sy in (1, -1):
            p.add(ball((0.016, 0.014, 0.010), (sx * 0.148, sy * 0.052, 0.009), 9, 5), "gold")
    arch = [(-0.112, 0.036), (0.112, 0.036), (0.112, 0.190)] + [(cos(pi * k / 14) * 0.112, 0.196 + sin(pi * k / 14) * 0.112) for k in range(15)] + [(-0.112, 0.190)]
    p.add(slab(arch, 0.092, (0, 0.006, 0)), "wood", "matte")
    for grow, depth, y, color in ((1.045, 0.016, -0.036, "wood_dark"), (1.045, 0.016, 0.046, "wood_dark")):
        rim = [(x * grow, 0.036 + (z - 0.036) * grow) for x, z in arch]
        p.add(slab(rim, depth, (0, y, 0)), color, "matte", lift=0.08)
    trim = [(x * 0.93, 0.045 + (z - 0.036) * 0.945) for x, z in arch[1:-1]]
    p.add(tube([(x, -0.0455, z) for x, z in trim] + [(-trim[0][0], -0.0455, trim[0][1])], 0.0040, 5, closed=True), "gold", lift=0.05)
    _dial(p, (0, -0.044, 0.200), 0.070)
    for s in (1, -1):  # süslü köşelikler ve sütunlar
        p.add(wire(spiral((s * 0.066, -0.047, 0.094), pi if s > 0 else 0, s, 0.024, 0.005, 1.1, 9), [0.0060, 0.0052, 0.0036], 6, 1), "gold")
        p.add(placed(leaf(0.042, 0.020, 0.006, bend=0.004), (s * 0.044, -0.0455, 0.076), (0, s * -0.7, 0)), "gold", lift=0.05)
        shaft = [(0.0165, 0), (0.0175, 0.005), (0.0125, 0.010), (0.0118, 0.016, 0.14), (0.0118, 0.140, 0.14), (0.0125, 0.146), (0.0165, 0.152), (0.0180, 0.160), (0.0120, 0.163)]
        p.add(turned(shaft, 20, (s * 0.142, -0.030, 0.036), lobes=8), "gold")
        p.add(turned([(0.010, 0), (0.008, 0.005), (0.0165, 0.013), (0.0175, 0.020), (0.009, 0.030), (0.004, 0.036), (0, 0.038)], 14, (s * 0.142, -0.030, 0.197)), "gold", lift=0.05)
        p.add(box((0.034, 0.060, 0.010), (s * 0.136, 0.000, 0.200), 0.003), "wood_dark", "matte", lift=0.1)
    p.add(joined([placed(leaf(0.030, 0.020, 0.006, bend=0.003), (0, -0.047, 0.078), (0, t, 0)) for t in (-0.9, -0.45, 0, 0.45, 0.9)]), "gold", lift=0.05)
    p.add(ball((0.007, 0.005, 0.007), (0, -0.049, 0.078), 8, 5), "ruby", "jewel", lift=0.1)
    p.add(turned([(0.020, -0.004), (0.019, 0.003), (0.010, 0.005), (0.015, 0.012), (0.015, 0.017), (0.006, 0.024), (0, 0.026)], 14, (0, 0.006, 0.3035)), "gold", lift=0.05)
    return made(p)


def bust_marble():
    """Defne taçlı, koca burunlu, kendini beğenmiş imparator."""
    p = Piece("bust_marble", smooth=60)
    p.add(joined([box((0.215, 0.175, 0.026), (0, 0, 0.013), 0.006), box((0.190, 0.152, 0.030), (0, 0, 0.040), 0.005), box((0.205, 0.166, 0.016), (0, 0, 0.063), 0.005)]), "stone", "matte")
    p.add(moulding(0.110, 0.022, [(0, 0), (0, 0.004), (0.004, 0.004), (0.004, 0)], (0, -0.0755, 0.029)), "gold")
    p.add(placed(turned([(0.062, 0.070), (0.064, 0.076), (0.050, 0.084), (0.040, 0.098), (0.046, 0.112), (0.052, 0.122)], 20), (0, 0, 0)), "marble", "matte")
    body = [ball((0.150, 0.082, 0.070), (0, 0.008, 0.205), 20, 12), ball((0.070, 0.066, 0.062), (0.112, 0.008, 0.232), 14, 10), ball((0.070, 0.066, 0.062), (-0.112, 0.008, 0.232), 14, 10),
            ball((0.075, 0.052, 0.050), (0.055, -0.040, 0.220), 12, 9), ball((0.075, 0.052, 0.050), (-0.055, -0.040, 0.220), 12, 9), ball((0.085, 0.060, 0.060), (0, 0.004, 0.150), 14, 9),
            tube([(0, 0.016, 0.26), (0, 0.008, 0.32), (0, 0.000, 0.40)], [0.078, 0.060, 0.062], 14),
            ball((0.104, 0.100, 0.104), (0, 0.000, 0.505), 20, 14), ball((0.080, 0.074, 0.060), (0, -0.022, 0.430), 16, 10), ball((0.030, 0.020, 0.022), (0, -0.088, 0.402), 10, 8),
            ball((0.023, 0.028, 0.021), (0, -0.112, 0.476), 12, 9), tube([(0, -0.092, 0.535), (0, -0.108, 0.492)], [0.012, 0.015], 10)]
    for s in (1, -1):
        body += [ball((0.034, 0.024, 0.026), (s * 0.056, -0.072, 0.458), 10, 8), ball((0.012, 0.014, 0.011), (s * 0.021, -0.102, 0.470), 8, 6),
                 ball((0.016, 0.026, 0.032), (s * 0.104, 0.010, 0.485), 9, 8)]
    p.add(melted(body, 0.0062, 1750, 4), "marble", "matte")
    for s in (1, -1):
        p.add(ball((0.026, 0.014, 0.024), (s * 0.044, -0.085, 0.522), 12, 8), "white", "matte", lift=0.05)
        p.add(ball((0.0088, 0.006, 0.0105), (s * 0.044 + 0.004, -0.0968, 0.520), 9, 5), "stone", "matte", lift=0.05)
        p.add(turned([(0.0290, 0), (0.0275, 0.0120), (0.0170, 0.0235), (0, 0.0275)], 12, (s * 0.044, -0.0835, 0.5245), (0.30, 0, 0), squash=(1, 0.60)), "marble", "matte")  # yarı kapalı göz kapağı
        p.add(wire([(s * 0.014, -0.103, 0.556), (s * 0.044, -0.104, 0.572), (s * 0.080, -0.080, 0.558)], [0.0085, 0.0100, 0.0045], 6, 3), "marble", "matte", lift=0.08)
        p.add(wire([(0, -0.1000, 0.4400), (s * 0.020, -0.1000, 0.4385), (s * 0.038, -0.0880, 0.446), (s * 0.047, -0.077, 0.456)], [0.0044, 0.0046, 0.0038, 0.0018], 6, 3), "marble", "matte", lift=-0.40)
        p.add(wire([(0, -0.0975, 0.4270), (s * 0.014, -0.0955, 0.4275), (s * 0.026, -0.0880, 0.432)], [0.0075, 0.0068, 0.003], 7, 3), "marble", "matte", lift=0.05)
        for k in range(6):  # defne tacı
            a = 0.26 + k * 0.46
            x, y, z = sin(a) * 0.106, -cos(a) * 0.106 - 0.002, 0.590 + 0.004 * sin(k * 1.3) - 0.004 * k
            for up in (1, -1):
                p.add(placed(leaf(0.058, 0.027, 0.008, bend=0.010, ribs=3), (s * x, y, z), (0, s * (HALF + 0.15 - 0.55 * up), s * a)), "gold", lift=0.04 * up)
            if k % 2:
                p.add(orb(0.0070, (s * x * 1.07, y * 1.07, z + 0.004), 6, 4), "gold", lift=0.15)
    # Salyangoz gibi kıvrılmış bukleler
    curls = []
    for row, (r, z, n, size, lean) in enumerate(((0.100, 0.572, 9, 0.027, 1.25), (0.084, 0.614, 10, 0.028, 0.80), (0.046, 0.640, 6, 0.028, 0.35), (0.0, 0.648, 1, 0.028, 0.0))):
        for i in range(n):
            a = 2 * pi * (i + 0.5 * (row % 2)) / n if row else pi * (0.04 + 0.92 * i / (n - 1))
            path = spiral((0, 0, 0), 0.7 * i, 1 if i % 2 else -1, size * 0.70, size * 0.12, 1.15, 7, "xy")
            curl = tube([v + Vector((0, 0, 0.012 * k / 7)) for k, v in enumerate(path)], [size * (0.42 - 0.022 * k) for k in range(8)], 5, 0.8)
            q = placed(curl, rot=(0, lean, 0))
            curls.append(placed(q, (cos(a) * r, sin(a) * r * 1.02, z), (0, 0, a)))
    p.add(ball((0.098, 0.098, 0.052), (0, 0.004, 0.595), 16, 8), "marble", "matte", lift=-0.06)
    p.add(joined(curls), "marble", "matte", lift=0.04)
    # Omuzdan sarkan toga kıvrımları ve tokası
    for k in range(6):
        t = k / 5
        p.add(wire([(-0.150 + 0.026 * t, 0.060 - 0.02 * t, 0.262 - 0.020 * k), (-0.110 + 0.02 * t, -0.052 - 0.012 * t, 0.275 - 0.022 * k), (-0.010, -0.094 - 0.004 * t, 0.232 - 0.020 * k), (0.090, -0.076, 0.205 - 0.014 * k), (0.150, -0.010, 0.212 - 0.012 * k)],
                   [0.012, 0.0165, 0.0175, 0.0150, 0.010], 6, 3), "marble", "matte", lift=0.03 * (k % 2))
    p.add(turned([(0.021, 0), (0.023, 0.005), (0.016, 0.010), (0.0, 0.012)], 14, (-0.100, -0.068, 0.268), (HALF - 0.35, 0, -0.45)), "gold", lift=0.05)
    return made(p)


def helmet_knight():
    p = Piece("helmet_knight", smooth=50)
    oval = (0.90, 1.0)
    shell = [(0.150, 0.004), (0.143, 0.020), (0.131, 0.052), (0.133, 0.095), (0.141, 0.140), (0.144, 0.180), (0.140, 0.222), (0.126, 0.264), (0.098, 0.300), (0.056, 0.324), (0, 0.332)]
    p.add(turned(shell, 32, squash=oval), "steel")
    p.add(turned([(0.140, 0), (0.1545, 0.0), (0.157, 0.008), (0.152, 0.022), (0.142, 0.030), (0.134, 0.026)], 32, squash=oval), "gold")
    p.add(beads(0.1500, 0.0065, 20, 0.0225, oval), "gold", lift=0.14)
    # Tepe sırtı
    ridge = [(0, -sin(a) * 0.150, 0.176 + cos(a) * 0.162) for a in (-1.35 + 2.7 * k / 14 for k in range(15))]
    p.add(tube(ridge, [0.004] + [0.0105] * 13 + [0.004], 6), "gold")

    def skin(a, z, out=0.0):
        r = 0.0
        for (r0, z0), (r1, z1) in zip(shell, shell[1:]):
            if z0 <= z <= z1:
                r = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return Vector((sin(a) * (r + out) * 0.90, -cos(a) * (r + out), z))

    # Öne çıkan siperlik: gagalı, yarıklı, hava delikli
    rows = []
    for z, out, half in ((0.066, 0.010, 0.86), (0.098, 0.024, 1.00), (0.130, 0.030, 1.12), (0.160, 0.024, 1.20), (0.176, 0.017, 1.24)):
        rows.append([skin(half * (k / 8 - 1), z, 0.006 + (out + 0.010) * max(cos((k / 8 - 1) * 1.7), 0) ** 1.5) for k in range(17)])
    verts = [v for row in rows for v in row] + [skin(1.0 * (k / 8 - 1) * (0.86 + 0.09 * j), z, -0.006) for j, z in enumerate((0.066, 0.098, 0.130, 0.160, 0.176)) for k in range(17)]
    faces = []
    m = 5 * 17
    for j in range(4):
        for k in range(16):
            a = j * 17 + k
            faces += [[a, a + 1, a + 18, a + 17], [m + a + 1, m + a, m + a + 17, m + a + 18]]
    for k in range(16):
        faces += [[k + 1, k, m + k, m + k + 1], [68 + k, 69 + k, m + 69 + k, m + 68 + k]]
    for j in range(4):
        a, b = j * 17, j * 17 + 16
        faces += [[a, a + 17, m + a + 17, m + a], [b + 17, b, m + b, m + b + 17]]
    p.add((verts, faces), "silver", lift=0.04)
    p.add(tube([v + Vector((0, 0, 0.001)) for v in rows[-1]], 0.0062, 6), "gold", lift=0.05)
    p.add(tube([v for v in rows[0]], 0.0048, 6), "gold", lift=0.05)
    p.add(tube([skin(1.14 * (k / 8 - 1), 0.198, 0.0005) for k in range(17)], 0.0135, 6, 0.55), "black", "matte", lift=-0.2)
    p.add(tube([skin(1.18 * (k / 8 - 1), 0.216, 0.003) for k in range(17)], 0.0058, 6), "gold", lift=0.05)
    for s in (1, -1):
        for j, (z, n) in enumerate(((0.140, 4), (0.118, 4), (0.096, 3))):
            for k in range(n):
                a = s * (0.20 + 0.17 * k + 0.05 * (j % 2))
                at = skin(a, z, 0.006 + (0.032 if j < 2 else 0.024) * max(cos(a * 1.7), 0) ** 1.5 + 0.0065)
                p.add(ball((0.0068, 0.0040, 0.0068), at, 6, 3, (0, 0, a)), "black", "matte", lift=-0.2)
        at = skin(s * 1.42, 0.172, 0.004)
        p.add(turned([(0.021, 0), (0.022, 0.006), (0.016, 0.010), (0.010, 0.016), (0, 0.018)], 12, at, (HALF, 0, s * 1.42)), "gold")
        for z in (0.05, 0.075, 0.24):
            for a in (1.75, 2.35, 2.90):
                p.add(orb(0.0062, skin(s * a, z, 0.0005), 6, 3), "gold", lift=0.1)
    # Üç telli sorguç
    p.add(turned([(0.016, 0), (0.021, 0.006), (0.015, 0.014), (0.019, 0.022), (0.012, 0.030)], 12, (0, 0.012, 0.324)), "gold")
    for k, (side, lean, long, color) in enumerate(((0, 0, 1.0, "red"), (0.030, 0.16, 0.90, "red"), (-0.030, -0.16, 0.90, "red"))):
        spine = curve([(side * 0.1, 0.012 - abs(side) * 0.2, 0.345 + side * 0.08), (side * 0.4, 0.030, 0.392), (side, 0.085, 0.425 - abs(side) * 0.3), (side * 1.4, 0.150, 0.405 - abs(side) * 0.4), (side * 1.5, 0.200 * long, 0.335), (side * 1.4, 0.215 * long, 0.262)], 3)
        n = len(spine)
        radii = [0.012 + 0.030 * sin(pi * min((i + 0.6) / n, 1)) ** 0.7 * (1.0 + 0.16 * (-1) ** i) for i in range(n)]
        radii[-1] = 0.006
        p.add(tube(spine, radii, 8, 0.52), color, "matte", lift=0.04 - abs(side) * 2.0)
    return made(p)


def sword_jeweled():
    p = Piece("sword_jeweled", smooth=30)
    p.add(blade(0.745, 0.062, 0.017, (0, 0, 0.205), fuller=0.70), "silver")
    p.add(slab([(-0.0055, 0), (0.0055, 0), (0.0035, 0.44), (0, 0.47), (-0.0035, 0.44)], 0.0105, (0, 0, 0.215)), "gold", lift=0.06)
    p.add(turned([(0.034, 0), (0.037, 0.010), (0.030, 0.024), (0.022, 0.040)], 16, (0, 0, 0.192), squash=(1, 0.46)), "gold")
    for s in (1, -1):
        p.add(wire([(0, 0, 0.188), (s * 0.040, 0, 0.186), (s * 0.078, 0, 0.196), (s * 0.104, 0, 0.216)], [0.0165, 0.0125, 0.0110, 0.0095], 8, 4), "gold")
        p.add(ball(0.0150, (s * 0.1045, 0, 0.2180), 10, 7), "gold", lift=0.05)
        p.add(wire(spiral((s * 0.052, 0, 0.170), HALF, -s, 0.018, 0.005, 1.0, 8), [0.0060, 0.005, 0.0038], 6, 1), "gold")
        cabochon(p, "sapphire", 0.0135, (0, s * 0.0135, 0.190), (-s * HALF, 0, 0))
        for t in (1, -1):
            p.add(ball(0.0058, (t * 0.042, s * 0.0110, 0.1865), 7, 4), "ruby", "jewel", lift=0.1)
    p.add(turned([(0.0125, 0.052), (0.0150, 0.080), (0.0160, 0.110), (0.0140, 0.145), (0.0125, 0.176)], 14, squash=(1, 0.82)), "red_dark", "matte", lift=0.10)
    n = 44  # tel sargı
    p.add(tube([(cos(a) * r, sin(a) * r * 0.82, 0.056 + 0.116 * i / n) for i, a, r in ((i, 2 * pi * 5.5 * i / n, 0.0142 + 0.0026 * sin(pi * i / n)) for i in range(n + 1))], 0.0024, 4), "gold", lift=0.12)
    for z in (0.052, 0.176):
        p.add(turned([(0.012, -0.007), (0.0185, -0.003), (0.0185, 0.003), (0.012, 0.007)], 14, (0, 0, z), squash=(1, 0.85)), "gold", lift=0.05)
    p.add(turned([(0.010, 0.050), (0.021, 0.044, 0.08), (0.0265, 0.030, 0.12), (0.024, 0.014, 0.12), (0.013, 0.004), (0, 0.000)], 18, lobes=6, squash=(1, 0.86)), "gold")
    for s in (1, -1):
        cabochon(p, "ruby", 0.0095, (0, s * 0.0205, 0.027), (-s * HALF, 0, 0))
    return made(p)


def _frame(p, w, h, art, wide=0.075):
    """Oymalı altın çerçeve: iki kademeli silme, köşelerde akantus, ortalarda taç yapraklar."""
    p.add(moulding(w, h, [(0, -0.030), (0, 0.006), (wide * 0.08, 0.011), (wide * 0.16, 0.011), (wide * 0.24, 0.020), (wide * 0.42, 0.028), (wide * 0.60, 0.026), (wide * 0.72, 0.017), (wide * 0.94, 0.013), (wide, 0.006), (wide, -0.030)]), "gold")
    a, b = w / 2 - wide * 0.90, wide * 0.90
    canvas = ([Vector((x, -0.0010, z)) for x, z in ((-a, b), (a, b), (a, h - b), (-a, h - b))] + [Vector((x, 0.022, z)) for x, z in ((-a, b), (a, b), (a, h - b), (-a, h - b))],
              [[0, 1, 2, 3], [5, 4, 7, 6], [1, 0, 4, 5], [2, 1, 5, 6], [3, 2, 6, 7], [0, 3, 7, 4]])
    ow, oh = w - 2 * wide, h - 2 * wide
    p.draw(canvas, art, lambda v, f: (min(max(0.5 + v.x / ow, 0), 1), min(max((v.z - wide) / oh, 0), 1)))
    q = wide * 0.84  # iç kenarda inci dizisi
    n, m = int((w - 2 * q) / 0.032), int((h - 2 * q) / 0.032)
    row = [pearl_at(-w / 2 + q + (w - 2 * q) * i / n, z) for i in range(n + 1) for z in (q, h - q)]
    row += [pearl_at(x, q + (h - 2 * q) * i / m) for i in range(1, m) for x in (w / 2 - q, q - w / 2)]
    p.add(joined(row), "gold", lift=0.14)
    for sx in (1, -1):
        for sz in (1, -1):
            x, z, turn = sx * (w / 2 - wide * 0.42), h / 2 + sz * (h / 2 - wide * 0.42), atan2(sx, sz)
            for t, long in ((0.72, 1.30), (-0.72, 1.30), (0.26, 0.85), (-0.26, 0.85)):
                p.add(placed(leaf(wide * long, wide * 0.42, 0.014, bend=-0.004), (x, -0.027, z), (0, turn + pi + t, 0)), "gold", lift=0.04)
            p.add(placed(leaf(wide * 0.62, wide * 0.44, 0.014, bend=-0.004), (x, -0.026, z), (0, turn, 0)), "gold", lift=0.04)
            p.add(turned([(0.017, 0), (0.018, 0.008), (0.010, 0.013), (0, 0.014)], 12, (x, -0.029, z), (HALF, 0, 0)), "gold", lift=0.10)
    for x, z, turn in ((0, h - wide * 0.36, 0), (0, wide * 0.36, pi)):
        for t in (-1.50, -0.80, 0.80, 1.50):
            p.add(placed(leaf(wide * (1.25 if abs(t) > 1 else 0.62), wide * 0.36, 0.013, bend=-0.003), (x, -0.027, z), (0, turn + t, 0)), "gold", lift=0.04)
        p.add(ball((0.016, 0.012, 0.016), (x, -0.030, z), 9, 6), "ruby", "jewel", lift=0.08)
        p.add(ring(0.0165, 0.0045, (x, -0.030, z), 14, (HALF, 0, 0), 5), "gold", lift=0.08)


def pearl_at(x, z):
    return orb((0.0095, 0.0060, 0.0095), (x, -0.0125, z), 5, 3)


def painting_landscape():
    p = Piece("painting_landscape", smooth=30)
    _frame(p, 1.215, 0.826, "landscape", 0.085)
    return made(p, floor=False, reach=0.10)


def painting_portrait():
    p = Piece("painting_portrait", smooth=30)
    _frame(p, 0.715, 0.976, "portrait", 0.080)
    return made(p, floor=False, reach=0.10)


def painting_cat():
    p = Piece("painting_cat", smooth=30)
    _frame(p, 0.516, 0.527, "cat", 0.062)
    return made(p, floor=False, reach=0.08)


def statue_golden_cat():
    p = Piece("statue_golden_cat", smooth=60)
    p.add(joined([box((0.625, 0.625, 0.050), (0, 0, 0.025), 0.012), box((0.560, 0.560, 0.150), (0, 0, 0.115), 0.008), box((0.610, 0.610, 0.030), (0, 0, 0.190), 0.010), box((0.560, 0.560, 0.030), (0, 0, 0.215), 0.010)]), "stone", "matte")
    for turn in range(4):  # dört yüzünde altın kabartma: pati, balık, göz
        rot = (0, 0, HALF * turn)
        p.add(placed(moulding(0.440, 0.096, [(0, 0), (0, 0.010), (0.007, 0.012), (0.012, 0.008), (0.012, 0)], (0, -0.279, 0.068)), (0, 0, 0), rot), "gold")
        paw = [orb((0.020, 0.010, 0.016), (0, -0.281, 0.105), 8, 4)] + [orb((0.0085, 0.008, 0.0105), (x, -0.281, z), 5, 4) for x, z in ((-0.024, 0.122), (-0.009, 0.135), (0.009, 0.135), (0.024, 0.122))]
        p.add(placed(joined(paw), (0, 0, 0), rot), "gold", lift=0.05)
        for s in (1, -1):
            fish = [orb((0.040, 0.009, 0.015), (s * 0.115, -0.281, 0.116), 8, 4), slab([(s * 0.145, 0.116), (s * 0.178, 0.136), (s * 0.170, 0.116), (s * 0.178, 0.096)][::s], 0.012, (0, -0.282, 0))]
            p.add(placed(joined(fish), (0, 0, 0), rot), "gold", lift=0.05)
    base = 0.228
    blobs = [ball((0.176, 0.190, 0.170), (0, 0.060, base + 0.165), 20, 12), ball((0.150, 0.150, 0.200), (0, 0.000, base + 0.330), 20, 12), ball((0.128, 0.120, 0.150), (0, -0.060, base + 0.440), 18, 12),
             tube([(0, -0.030, base + 0.50), (0, -0.045, base + 0.62), (0, -0.055, base + 0.70)], [0.115, 0.088, 0.090], 16),
             ball((0.162, 0.140, 0.128), (0, -0.062, base + 0.800), 22, 14)]
    for s in (1, -1):
        blobs += [ball((0.086, 0.150, 0.130), (s * 0.150, 0.010, base + 0.130), 16, 10), ball((0.058, 0.100, 0.040), (s * 0.165, -0.120, base + 0.040), 14, 8),
                  tube([(s * 0.078, -0.110, base + 0.44), (s * 0.082, -0.158, base + 0.26), (s * 0.080, -0.170, base + 0.09)], [0.062, 0.050, 0.044], 12), ball((0.056, 0.082, 0.040), (s * 0.080, -0.195, base + 0.038), 14, 8),
                  ball((0.066, 0.050, 0.050), (s * 0.090, -0.142, base + 0.765), 12, 9), ball((0.040, 0.036, 0.034), (s * 0.030, -0.190, base + 0.750), 12, 8),
                  tube([(s * 0.092, -0.050, base + 0.87), (s * 0.118, -0.045, base + 0.955), (s * 0.134, -0.040, base + 1.030)], [0.066, 0.044, 0.010], 10, 0.55)]
    blobs += [ball((0.026, 0.024, 0.020), (0, -0.186, base + 0.720), 10, 7)]
    p.add(melted(blobs, 0.0125, 2400, 5), "gold")
    p.add(wire([(0.03, 0.225, base + 0.05), (0.150, 0.262, base + 0.040), (0.262, 0.180, base + 0.036), (0.292, 0.040, base + 0.036), (0.262, -0.090, base + 0.038), (0.205, -0.150, base + 0.044)], [0.048, 0.046, 0.042, 0.040, 0.038, 0.026], 10, 4), "gold", lift=0.02)
    for s in (1, -1):
        eye = (s * 0.068, -0.176, base + 0.822)
        p.add(ball((0.044, 0.026, 0.038), (eye[0], eye[1] + 0.004, eye[2]), 14, 8, (0, s * -0.22, s * 0.30)), "gold_dark", lift=-0.10)
        p.add(ball((0.036, 0.026, 0.030), (eye[0], eye[1] - 0.004, eye[2]), 14, 8, (0, s * -0.22, s * 0.30)), "emerald", "jewel", lift=0.10)
        p.add(ball((0.0080, 0.010, 0.024), (eye[0] - s * 0.002, eye[1] - 0.024, eye[2]), 8, 6), "black", "glaze", lift=-0.2)
        p.add(ball(0.0055, (eye[0] + 0.012, eye[1] - 0.028, eye[2] + 0.012), 6, 4), "white", "glaze", lift=0.3)
        p.add(wire([(s * 0.024, -0.197, base + 0.856), (s * 0.068, -0.196, base + 0.874), (s * 0.116, -0.160, base + 0.862)], [0.007, 0.010, 0.005], 6, 3), "gold", lift=0.08)
        p.add(placed(leaf(0.120, 0.052, 0.012, bend=0.004), (s * 0.104, -0.080, base + 0.895), (-0.06, s * 0.27, s * 0.12)), "red", "glaze", lift=-0.06)
        for k in (-1, 0, 1):  # bıyıklar
            p.add(wire([(s * 0.052, -0.212, base + 0.752 + 0.010 * k), (s * 0.120, -0.196, base + 0.752 + 0.024 * k), (s * 0.182, -0.150, base + 0.742 + 0.040 * k)], [0.0042, 0.0036, 0.0018], 5, 3), "gold", lift=0.18)
        for k in (-1, 0, 1):  # patilerin tırnak araları
            p.add(wire([(s * 0.080 + 0.018 * k, -0.262 + 0.004 * abs(k), base + 0.052), (s * 0.080 + 0.018 * k, -0.276 + 0.006 * abs(k), base + 0.034), (s * 0.080 + 0.018 * k, -0.272 + 0.006 * abs(k), base + 0.014)], 0.0030, 5, 2), "gold_dark", lift=-0.25)
        p.add(wire([(0, -0.222, base + 0.742), (s * 0.018, -0.224, base + 0.728), (s * 0.044, -0.214, base + 0.730)], [0.0036, 0.0036, 0.002], 5, 3), "gold_dark", lift=-0.25)
    p.add(ball((0.020, 0.013, 0.013), (0, -0.220, base + 0.772), 10, 6), "red", "glaze", lift=0.08)
    # Mısır usulü geniş gerdanlık
    collar = Vector((0, -0.050, base + 0.612))
    for r, drop, wide, color, kind in ((0.100, 0.0, 0.0150, "gold", "gilt"), (0.119, -0.026, 0.0165, "blue", "glaze"), (0.138, -0.054, 0.0165, "red", "glaze"), (0.154, -0.084, 0.0150, "gold", "gilt")):
        p.add(ring(r, wide, collar + Vector((0, -0.10 * (r - 0.10), drop)), 24, (0.10, 0, 0), 6), color, kind, lift=0.06)
    for k in range(9):
        a = -1.05 + 2.10 * k / 8
        q = collar + Vector((sin(a) * 0.160, -cos(a) * 0.166 - 0.004, -0.106))
        p.add(turned([(0, -0.032), (0.0095, -0.022), (0.0105, -0.010), (0.004, 0.004)], 8, q), ("emerald", "gold")[k % 2], ("glaze", "gilt")[k % 2], lift=0.08)
    p.add(ball((0.024, 0.014, 0.028), collar + Vector((0, -0.150, -0.030)), 12, 7), "ruby", "jewel", lift=0.08)
    p.add(ring(0.026, 0.006, collar + Vector((0, -0.146, -0.030)), 16, (HALF, 0, 0), 6, (1, 1.15)), "gold", lift=0.08)
    p.add(ring(0.016, 0.0055, (0.139, -0.047, base + 0.985), 14, (HALF, 0, 0.3), 6), "gold", lift=0.15)  # küpe
    return made(p, reach=0.16)


def grandfather_clock():
    p = Piece("grandfather_clock", smooth=30)
    dark, light = "wood_dark", "wood"
    p.add(joined([box((0.600, 0.370, 0.060), (0, 0, 0.055), 0.010), box((0.540, 0.330, 0.250), (0, 0, 0.200), 0.010), box((0.580, 0.360, 0.036), (0, 0, 0.330), 0.012)]), dark, "matte", lift=0.10)
    for s in (1, -1):
        for y in (-0.135, 0.135):
            p.add(turned([(0.030, 0), (0.042, 0.010), (0.044, 0.022), (0.026, 0.034)], 12, (s * 0.245, y, 0)), dark, "matte", lift=0.12)
    p.add(moulding(0.420, 0.180, [(0, 0), (0, 0.012), (0.012, 0.014), (0.022, 0.006), (0.022, 0)], (0, -0.164, 0.110)), light, "matte", lift=0.08)
    p.add(placed(joined([leaf(0.062, 0.030, 0.010, bend=0.004)]), (0, -0.166, 0.200), (0, 0, 0)), "gold")
    for t in (1.05, -1.05, 2.1, -2.1, pi):
        p.add(placed(leaf(0.062, 0.030, 0.010, bend=0.004), (0, -0.166, 0.200), (0, t, 0)), "gold")
    p.add(ball((0.014, 0.012, 0.014), (0, -0.172, 0.200), 9, 6), "gold", lift=0.1)
    # Gövde: ortası açık kasa, içinde sarkaç ve ağırlıklar
    for s in (1, -1):
        p.add(box((0.085, 0.290, 0.990), (s * 0.1775, 0, 0.835), 0.008), light, "matte")
        p.add(turned([(0.021, 0), (0.023, 0.012), (0.0165, 0.024), (0.0165, 0.040, 0.14), (0.0165, 0.900, 0.14), (0.0165, 0.916), (0.023, 0.928), (0.021, 0.944)], 18, (s * 0.190, -0.150, 0.362), lobes=6), light, "matte", lift=0.10)
        for z in (0.372, 1.296):
            p.add(turned([(0.022, -0.008), (0.027, 0), (0.022, 0.008)], 14, (s * 0.190, -0.150, z)), "gold", lift=0.05)
    p.add(box((0.280, 0.020, 0.980), (0, 0.130, 0.835), 0.002), dark, "matte", lift=-0.05)
    for z in (0.375, 1.300):
        p.add(box((0.290, 0.285, 0.070), (0, 0, z), 0.006), light, "matte")
    p.add(moulding(0.290, 0.885, [(0, 0), (0, 0.014), (0.010, 0.017), (0.018, 0.008), (0.018, 0)], (0, -0.142, 0.394)), "gold")
    p.add(cylinder(0.0060, 0.620, (0, -0.060, 0.660), 7), "gold")
    p.add(turned([(0.074, 0), (0.078, 0.006), (0.070, 0.013), (0.050, 0.018), (0, 0.022)], 26, (0, -0.056, 0.640), (HALF, 0, 0)), "gold", lift=0.05)
    for k in range(8):
        p.add(placed(leaf(0.046, 0.022, 0.006), (0, -0.0755, 0.640), (0, 2 * pi * k / 8, 0)), "gold_dark", lift=0.12)
    for s, z in ((1, 0.860), (-1, 0.760)):
        p.add(cylinder(0.0030, 1.260 - z, (s * 0.085, -0.020, z), 5), "gold", lift=-0.1)
        p.add(turned([(0.0, -0.155), (0.012, -0.150), (0.026, -0.140), (0.026, -0.015), (0.020, -0.004), (0.006, 0.004)], 14, (s * 0.085, -0.020, z)), "gold")
    # Başlık
    p.add(joined([box((0.560, 0.345, 0.040), (0, 0, 1.350), 0.012), box((0.510, 0.310, 0.440), (0, 0, 1.580), 0.008), box((0.570, 0.350, 0.032), (0, 0, 1.812), 0.012), box((0.620, 0.385, 0.026), (0, 0, 1.838), 0.010)]), dark, "matte", lift=0.10)
    _dial(p, (0, -0.160, 1.580), 0.172, hour=-0.95, minute=0.60)
    for sx in (1, -1):
        for sz in (1, -1):
            for t in (0, 0.55, -0.55):
                p.add(placed(leaf(0.055, 0.026, 0.008, bend=0.004), (sx * 0.186, -0.156, 1.580 + sz * 0.186), (0, atan2(sx, sz) + pi + t, 0)), "gold")
            p.add(ball((0.011, 0.009, 0.011), (sx * 0.186, -0.162, 1.580 + sz * 0.186), 8, 5), "gold", lift=0.12)
        p.add(turned([(0.020, 0), (0.022, 0.010), (0.0150, 0.022), (0.0150, 0.036, 0.14), (0.0150, 0.386, 0.14), (0.0150, 0.400), (0.022, 0.412), (0.020, 0.424)], 18, (sx * 0.262, -0.165, 1.370), lobes=6), light, "matte", lift=0.10)
        for z in (1.382, 1.784):
            p.add(turned([(0.021, -0.008), (0.026, 0), (0.021, 0.008)], 14, (sx * 0.262, -0.165, z)), "gold", lift=0.05)
        # Kuğu boynu alınlık
        horn = curve([(sx * 0.300, 1.856), (sx * 0.230, 1.880), (sx * 0.150, 1.950), (sx * 0.085, 2.030), (sx * 0.048, 2.050)][0:0] or [(sx * 0.300, 0, 1.862), (sx * 0.215, 0, 1.885), (sx * 0.140, 0, 1.950), (sx * 0.088, 0, 2.015), (sx * 0.055, 0, 2.026)], 4)
        shape = [(v.x, v.z) for v in horn] + [(sx * 0.055, 1.850), (sx * 0.300, 1.850)]
        p.add(slab(shape[::-1] if sx > 0 else shape, 0.300, (0, 0.010, 0)), dark, "matte", lift=0.10)
        p.add(tube([(v.x, -0.146, v.z) for v in horn], [0.010] * (len(horn) - 1) + [0.012], 6), "gold")
        p.add(turned([(0.026, 0), (0.028, 0.008), (0.018, 0.014), (0.010, 0.020), (0, 0.021)], 14, (sx * 0.056, -0.138, 2.018), (HALF, 0, 0)), "gold", lift=0.05)
        p.add(turned([(0.018, 0), (0.014, 0.010), (0.024, 0.030), (0.025, 0.042), (0.012, 0.062), (0.006, 0.082), (0, 0.088)], 12, (sx * 0.285, -0.140, 1.852)), "gold", lift=0.05)
    p.add(turned([(0.032, 0), (0.030, 0.140), (0.036, 0.146), (0.036, 0.160), (0.014, 0.172), (0.012, 0.186), (0.032, 0.214, 0.10), (0.037, 0.236, 0.14), (0.030, 0.262, 0.10), (0.012, 0.286), (0.006, 0.318), (0, 0.330)], 18, (0, -0.060, 1.850), lobes=6), "gold")
    return made(p, reach=0.20)


CATALOG = {"loot": {
    "goblet_gold": goblet_gold, "crown": crown, "scepter": scepter,
    "gem_ruby": lambda: gem("gem_ruby", "ruby"), "gem_sapphire": lambda: gem("gem_sapphire", "sapphire"),
    "gem_emerald": lambda: gem("gem_emerald", "emerald"), "necklace": necklace, "ring_box": ring_box,
    "candelabra_silver": candelabra_silver, "vase_porcelain": vase_porcelain, "vase_tall": vase_tall,
    "teapot_silver": teapot_silver, "tray_silver": tray_silver, "hand_mirror": hand_mirror, "jewel_egg": jewel_egg,
    "globe": globe, "mantel_clock": mantel_clock, "bust_marble": bust_marble, "helmet_knight": helmet_knight,
    "sword_jeweled": sword_jeweled, "painting_landscape": painting_landscape, "painting_portrait": painting_portrait,
    "painting_cat": painting_cat, "statue_golden_cat": statue_golden_cat, "grandfather_clock": grandfather_clock,
}}
