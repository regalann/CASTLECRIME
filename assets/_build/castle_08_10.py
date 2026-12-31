"""Ejderha Şatosu'nun altın kaplı zemini."""
import random
from math import pi

from shapes import Part, box, cylinder, lathe


def coins(p, rng, count, place, size=0.075):
    for _ in range(count):
        x, y, z, lean = place()
        p.add(cylinder(size * rng.uniform(0.85, 1.15), 0.018, (x, y, z), 9, (rng.uniform(-lean, lean), rng.uniform(-lean, lean), rng.uniform(0, pi))), rng.choice(("gold", "gold", "yellow")), "metal")


def floor_gold_large():
    """4 x 4 m altın kaplı zemin; adım sesi burada üç kat çıkar. Çarpışması düzdür."""
    p = Part("floor_gold_large")
    p.add(box((4.0, 4.0, 0.12), (0, 0, -0.03), 0), "gold_dark", "metal", shade=(-0.4, 0.05))
    rng = random.Random(10)

    def place():
        return rng.uniform(-1.86, 1.86), rng.uniform(-1.86, 1.86), rng.uniform(0.028, 0.045), 0.16
    coins(p, rng, 230, place, 0.095)
    for color in ("red", "blue", "green", "purple"):
        for _ in range(2):
            p.add(lathe([(0, 0), (0.05, 0.035), (0.03, 0.06), (0, 0.06)], 6, (rng.uniform(-1.8, 1.8), rng.uniform(-1.8, 1.8), 0.035), (rng.uniform(-0.5, 0.5), 0, rng.uniform(0, 3))), color, "gem")
    return [p]


CATALOG = {"obstacles": {"floor_gold_large": floor_gold_large}}
