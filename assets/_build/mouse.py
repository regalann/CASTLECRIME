"""Fare evinde oturan 16 cm'lik fare: çizgili kazağı, göz maskesi ve beresiyle o da hırsızdır (visuals/ambience/mouse_house.gd)."""
from math import atan2, cos, pi, sin

from pelt import Pelt, eyes, fade, mix, rgb, wave
from shapes import Part, Vector, ball, lathe, moved, tube

FUR, SOFT, ROSE = rgb("#a08a7e"), rgb("#e9d9cb"), rgb("#f2a0a6")
RED, WOOL = rgb("#d8433f"), rgb("#f3ead8")
SHOULDER = (0.026, -0.006, 0.066)


def _knit(v):
    """Kırmızı beyaz örgü çizgileri."""
    band = mix(WOOL, RED, fade(sin((v.z - 0.012) * 2 * pi / 0.0245), -0.12, 0.12))
    return mix(band, "black", 0.10 * fade(sin(v.z * 2600 + 2 * abs(sin(atan2(v.x, v.y) * 22))), 0.2, 0.9))


def _paint(v, n):
    if v.y > 0.038 and v.z < 0.05:  # kuyruk
        return mix(ROSE, "#c97480", 0.6 * fade(sin(v.y * 2 * pi / 0.0065), 0.3, 0.9))
    if v.z < 0.0745 and Vector((v.x, v.y - 0.002, v.z - 0.106)).length > 0.0315:
        if v.z < 0.0175 + 0.0015 * wave(v.x * 300, v.y * 300):
            return mix(FUR, SOFT, fade(-v.y, 0.0, 0.025))
        return mix(_knit(v), "#a8322f", 0.8 * (fade(v.z, 0.022, 0.018) + fade(v.z, 0.068, 0.072)))
    muzzle = 1 - fade((v.x / 0.021) ** 2 + ((v.z - 0.094) / 0.014) ** 2, 0.7, 1.3)
    color = mix(FUR, SOFT, max(muzzle * fade(v.y, -0.020, -0.028), fade(v.z, 0.092, 0.082) * fade(v.y, 0.0, -0.02)))
    return mix(color, "#262031", fade(abs(v.z - 0.1135), 0.0115, 0.0100))


def mouse():
    p, pelt = Part("mouse", smooth=70), Pelt("mouse", 0.0022, relax=6)
    pelt.add(lathe([(0.012, 0.006), (0.030, 0.011), (0.0375, 0.024), (0.0385, 0.036), (0.035, 0.052), (0.028, 0.068), (0.020, 0.082)], 16), None)
    pelt.add(ball(0.0335, (0, -0.004, 0.107), 16, 10), None, "Head")
    pelt.add(ball((0.0165, 0.020, 0.0135), (0, -0.031, 0.0975), 12, 8), None, "Head")
    pelt.add(tube([(0, 0.030, 0.018), (0.004, 0.050, 0.012), (0.014, 0.070, 0.0085), (0.012, 0.092, 0.0085), (-0.002, 0.110, 0.012), (-0.010, 0.122, 0.021)],
                  [0.0072, 0.0058, 0.0050, 0.0044, 0.0036, 0.0022], 8), None, "Tail")
    for s in (1, -1):
        pelt.add(ball((0.0155, 0.013, 0.013), (s * 0.017, -0.026, 0.0985), 10, 7), None, "Head")
        turn = (0.12, 0, s * 0.38)
        pelt.trim(moved(ball((0.0265, 0.0046, 0.0275), sides=16, rings=9), (s * 0.0315, -0.001, 0.1425), turn), None, lambda v, n: FUR)
        inner = moved(ball((0.0195, 0.0030, 0.0205), sides=14, rings=8), (s * 0.0315, -0.0040, 0.1420), turn)
        pelt.trim(inner, None, lambda v, n, s=s: mix(ROSE, "#d97c86", fade(((v.x - s * 0.031) ** 2 + (v.z - 0.138) ** 2) ** 0.5, 0.013, 0.004) * 0.7))
        pelt.trim(ball((0.0095, 0.0155, 0.0062), (s * 0.0175, -0.0145, 0.0062), 10, 7), None, lambda v, n: ROSE)
        for k in range(3):  # bıyık
            root = Vector((s * 0.013, -0.0455, 0.0955 - 0.0030 * k))
            p.add(tube([root, root + Vector((s * 0.014, 0.001, 0.0040 - 0.0034 * k)), root + Vector((s * 0.027, 0.006, 0.0045 - 0.0062 * k))], [0.00055, 0.00045, 0.0002], 4), "white", flat=True)
    for s in (1, -1):
        p.add(ball((0.0024, 0.0016, 0.0042), (s * 0.0025, -0.0465, 0.0895), 6, 4), "white", flat=True)
    eyes(pelt, p, (0.0135, -0.0320, 0.1145), (0.0090, 0.0058, 0.0100), (0.0046, 0.0030, 0.0058), "#7a5a3a", (-0.0010, 0), None)
    p.add(ball((0.0068, 0.0056, 0.0054), (0, -0.0510, 0.1005), 10, 7), "pink")
    # Lacivert bere
    cap = lambda v, n: mix(rgb("#3a3f63"), "#2a2d4a", 0.8 * fade(sin(atan2(v.x, v.y) * 16), 0.2, 0.9))
    pelt.trim(moved(lathe([(0.0225, 0.0), (0.0240, 0.003), (0.0225, 0.0065), (0.0205, 0.0085), (0.0170, 0.0150), (0.0100, 0.0200), (0.0, 0.0220)], 16), (0, 0.0045, 0.1310), (-0.18, 0, 0)), None, cap)
    pelt.trim(ball(0.0062, (0, 0.0085, 0.1548), 8, 6), None, lambda v, n: RED)
    pelt.onto(p, 1500, _paint, size=256, grain=0.05, hair=0.0011)
    # El sallayan kol: omuzdan yukarı uzanır, dönme yeri omuzdur
    arm = Part("mouse_arm", SHOULDER)
    x, y, z = SHOULDER
    stops = [(-0.006, 0.0060), (0.004, 0.0100), (0.013, 0.0098), (0.0135, 0.0098), (0.022, 0.0092), (0.0225, 0.0092), (0.030, 0.0086), (0.0365, 0.0092), (0.0385, 0.0070)]
    for k, (a, b, color) in enumerate(((0, 2, "white"), (3, 4, "red"), (5, 8, "white"))):
        arm.add(lathe([(r, h) for h, r in stops[a:b + 1]], 10, (x, y, z)), color)
    arm.add(ball((0.0092, 0.0075, 0.0088), (x, y, z + 0.0445), 9, 6), "pink")
    for k in (-1, 0, 1):
        arm.add(ball((0.0034, 0.0036, 0.0048), (x + k * 0.0060, y - 0.0010, z + 0.0525 - 0.0015 * abs(k)), 6, 4), "pink")
    return [p, arm]


CATALOG = {"mouse": mouse}
