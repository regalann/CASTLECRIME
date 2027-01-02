"""Avludaki çiçek tarhının yeri: otlu toprak ve çevresindeki taşlar. Çiçekleri oyun diker (visuals/ambience/flower_beds.gd),
her şatoda başka bir resim çıkar. Başlangıç tarhın ortası, çimin üstü z = 0'dır. Çarpışması yoktur.
"""
import random
from math import cos, pi, sin, tau

from gilding import Piece, Vector, finish, placed
from joinery import round_rect, stacked

STONES = 36
AWAY = 2.085         # m, taşların ortası


def flower_bed():
    p, dice = Piece("flower_bed", smooth=50), random.Random(12)
    rows, sides = [(0.0, 0.050), (1.0, 0.046), (1.85, 0.036), (2.06, 0.020), (2.06, -0.030)], 36
    verts = [Vector((0, 0, rows[0][1]))] + [Vector((cos(tau * k / sides) * r, sin(tau * k / sides) * r, z)) for r, z in rows[1:] for k in range(sides)]
    faces = [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)]
    for j in range(len(rows) - 2):
        a, b = 1 + j * sides, 1 + (j + 1) * sides
        faces += [[a + k, b + k, b + (k + 1) % sides, a + (k + 1) % sides] for k in range(sides)]
    p.add((verts, faces), "green", "matte", tones=lambda v, t, w: 0.16 + 0.03 * sin(v.x * 9) * sin(v.y * 8))
    for k in range(STONES):
        a = tau * (k + dice.uniform(-0.10, 0.10)) / STONES
        long, deep, high = dice.uniform(0.300, 0.350), dice.uniform(0.160, 0.200), dice.uniform(0.072, 0.100)
        line = lambda grow: round_rect(deep - 2 * grow, long - 2 * grow, 0.040, 1)
        stone = stacked([(line(0.0), -0.030), (line(0.0), high * 0.62), (line(0.030), high)])
        p.add(placed(stone, (cos(a) * AWAY, sin(a) * AWAY, 0), (dice.uniform(-0.05, 0.05), dice.uniform(-0.05, 0.05), a)), "stone", "matte", lift=dice.uniform(-0.10, 0.05))
    return finish([p], floor=False, reach=0.12)


CATALOG = {"decor": {"flower_bed": flower_bed}}
