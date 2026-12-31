"""Buz Şatosu'nun buz köprüsü, sütunu ve zemini."""
import random
from math import cos, pi, sin

from shapes import Part, ball, box, lathe, tube


def _ice(p, size, at, bevel=0.05, rot=(0, 0, 0), taper=1.0, color="glass"):
    p.add(box(size, at, bevel, rot, taper), color, "gem")


def ice_bridge():
    """4 m'lik köprü gözü, -Z yönünde uzar; üst yüzü y = 0. Uç uca dizilir."""
    p = Part("ice_bridge")
    rng = random.Random(2)
    for i in range(5):
        _ice(p, (2.38, 0.78, 0.26), (0, -1.6 + 0.8 * i, -0.13), 0.035)
    p.add(box((2.0, 4.0, 0.04), (0, 0, 0.0), 0), "white", shade=(-0.2, 0.05))
    for s in (1, -1):
        _ice(p, (0.16, 4.0, 0.16), (s * 1.12, 0, 0.08), 0.03, color="blue")
        for i in range(8):
            y, long = -1.8 + 0.5 * i + rng.uniform(-0.08, 0.08), rng.uniform(0.35, 0.95)
            p.add(lathe([(rng.uniform(0.06, 0.10), 0), (0, long)], 6, (s * rng.uniform(0.75, 1.12), y, -0.24), (pi, 0, 0)), "glass", "gem")
    return [p]


def ice_pillar():
    """Rüzgâr siperi olan buz sütun: 0,9 m geniş, 3,2 m yüksek."""
    p = Part("ice_pillar", smooth=20)
    p.add(lathe([(0.62, 0.01), (0.60, 0.22), (0.46, 0.34), (0.40, 1.6), (0.46, 2.72), (0.58, 2.86), (0.60, 3.05)], 7), "glass", "gem", shade=(-0.8, 3.2))
    p.add(lathe([(0.64, 3.02), (0.62, 3.12), (0.35, 3.22), (0, 3.26)], 9), "white")
    p.add(lathe([(0.86, 0), (0.70, 0.10), (0.46, 0.20)], 10), "white")
    for i in range(6):
        a = 2 * pi * i / 6 + 0.3
        p.add(lathe([(0.075, 0), (0, 0.32 + 0.16 * (i % 3))], 5, (cos(a) * 0.52, sin(a) * 0.52, 2.90), (pi, 0, 0)), "white", "gem")
    return [p]


def floor_ice_large():
    """4 x 4 m buz zemin; üst yüzü y = 0,02."""
    p = Part("floor_ice_large")
    p.add(box((4.0, 4.0, 0.12), (0, 0, -0.04), 0), "glass", "gem", shade=(-0.35, 0.05))
    rng = random.Random(8)
    for _ in range(9):
        x, y, a = rng.uniform(-1.4, 1.4), rng.uniform(-1.4, 1.4), rng.uniform(0, pi)
        points = [(x + cos(a) * t + rng.uniform(-0.07, 0.07), y + sin(a) * t + rng.uniform(-0.07, 0.07), 0.020) for t in (-0.45, -0.15, 0.12, 0.42)]
        p.add(tube(points, [0.003, 0.012, 0.012, 0.003], 4, 0.5), "white", flat=True)
    for x, y, r in ((-1.55, 1.45, 0.42), (1.5, -1.35, 0.5), (1.3, 1.6, 0.3)):
        p.add(ball((r, r * 0.75, 0.08), (x, y, 0.0), 10, 5), "white", shade=(-0.2, 0.08))
    return [p]


CATALOG = {
    "obstacles": {
        "ice_bridge": ice_bridge, "ice_pillar": ice_pillar,
    },
    "decor": {
        "floor_ice_large": floor_ice_large,
    },
}
