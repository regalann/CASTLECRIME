"""Kilimler: yuvarlak kenarlı ince dokuma. Dikdörtgen olanların iki ucunda ip saçak vardır.

Deseni model değil `visuals/materials/braid.gdshader` çizer: sıralar gövdenin kenarından ortaya dolanır, gövdenin dışında
kalan saçak düz iplik renginde kalır. Saçağın boyu orada da yazılıdır (`CastlePaint.FRINGE`).
"""
from math import cos, sin

from clockworks import plate
from gilding import HALF, Piece, finish

SIZE = (2.4, 1.6)
THICK = 0.050
FRINGE = 0.100     # m, her uçta


def _outline(half, deep, corner, steps):
    return [(sx * (half - corner) + cos(a) * corner, sz * (deep - corner) + sin(a) * corner)
            for quarter, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1)))
            for a in (HALF * quarter + HALF * k / steps for k in range(steps + 1))]


def _rug(name, corner, steps, fringed):
    p, half = Piece(name), SIZE[0] / 2 - (FRINGE if fringed else 0)
    p.add(plate(_outline(half, SIZE[1] / 2, corner, steps), THICK, 0.022, (0, 0, 0), (-HALF, 0, 0)), "blue", "matte")
    if fringed:
        count = 22
        verts, faces = [], []
        for side in (-1, 1):
            for k in range(count):
                y = SIZE[1] * ((k + 0.5) / count - 0.5) * 0.985
                sway, long = 0.010 * sin(k * 2.3 + side), half + FRINGE - 0.014 * (0.5 + 0.5 * sin(k * 4.1 + side * 2)) * (k > 0)
                # Her ip bir düğümle başlar, ucuna doğru açılıp yere yatar.
                ring = [(half - 0.012, 0.016, 0.036), (half + 0.020, 0.020, 0.030), (half + 0.036, 0.011, 0.018), (long, 0.022, 0.010)]
                base = len(verts)
                for i, (x, wide, high) in enumerate(ring):
                    q = y + sway * i / 3
                    verts += [(side * x, q - wide, 0.001), (side * x, q, high), (side * x, q + wide, 0.001)]
                for i in range(3):
                    a = base + 3 * i
                    pair = [[a, a + 3, a + 4, a + 1], [a + 1, a + 4, a + 5, a + 2]]
                    faces += pair if side < 0 else [f[::-1] for f in pair]
                end = [base + 9, base + 11, base + 10]
                faces.append(end if side < 0 else end[::-1])
        p.add((verts, faces), "white", "matte", lift=-0.1)
    return finish([p], (SIZE[0], THICK, SIZE[1]))


CATALOG = {"furniture": {
    "rug_oval_a": lambda: _rug("rug_oval_a", 0.496, 9, False),
    "rug_rectangle_a": lambda: _rug("rug_rectangle_a", 0.020, 2, True),
    "rug_rectangle_stripes_a": lambda: _rug("rug_rectangle_stripes_a", 0.020, 2, True),
}}
