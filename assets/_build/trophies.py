"""Hatıra duvarı. Gözlerinde duran on hatıra keepsakes.py içindedir."""
from math import cos, pi, sin

from castle_kit import HALF, disc
from glyphs import writing
from hideout import mask, ribbon, slot
from gilding import Fitted, fitted
from shapes import box, moved, ring, slab, tube

NICHE = 0.60              # gözlerin arası
ROWS = (1.16, 0.42)       # üst ve alt sıranın tabanı


def write(p, text, at, size, color, rot=(0, 0, 0), bold=0.17, thick=0.006):
    """Yüzü -Y'ye bakan yazı; at, yazının ortasıdır. rot önce uygulanır."""
    for path, closed in writing(text, size):
        p.add(moved(ribbon(path, size * bold, thick, closed), at, rot), color, flat=True)


def trophy_wall():
    """On gözlü hatıra duvarı: slot_1..5 üst sıra, 6..10 alt sıra. Arkası duvara dayanır."""
    p = Fitted("trophy_wall")
    w, d = 1.60, 0.27
    p.add(box((2 * w - 0.07, 0.03, 1.52), (0, -0.015, 1.13), 0.0), "wood_dark")
    p.add(box((2 * w, d + 0.02, 0.10), (0, -(d + 0.02) / 2, 0.05), 0.012), "wood_dark")
    p.add(box((2 * w - 0.06, d - 0.02, 0.28), (0, -(d - 0.02) / 2 - 0.004, 0.23), 0.0), "wood")
    for i in range(5):  # alttaki kapaklar
        x = (i - 2) * NICHE
        p.add(box((NICHE - 0.09, 0.022, 0.20), (x, -d + 0.008, 0.235), 0.008), "wood_light")
        p.add(ring(0.022, 0.006, (x, -d - 0.008, 0.245), 11, (HALF, 0, 0), 5), "gold_dark", "metal")
    for z in (*ROWS, 1.90):
        p.add(box((2 * w - 0.05, d - 0.005, 0.045), (0, -d / 2 - 0.004, z - 0.0225), 0.006), "wood_light" if z < 1.5 else "wood_dark")
        p.add(box((2 * w - 0.01, 0.030, 0.062), (0, -d + 0.004, z - 0.028), 0.008), "wood_dark")
    for k in range(6):
        x = (k - 2.5) * NICHE
        edge = k in (0, 5)
        p.add(box((0.10 if edge else 0.05, d - 0.02, 1.50), (x + (0.05 * (1 if k else -1) if edge else 0), -d / 2, 1.11), 0.008), "wood", shade=(-0.2, 2.2))
        if edge:
            p.add(box((0.115, 0.030, 1.42), (x + (0.05 if k else -0.05), -d + 0.002, 1.12), 0.010), "wood_dark")
    cloth = ("red_dark", "blue_dark", "green_dark", "purple", "red_dark", "blue_dark", "green_dark", "purple", "red_dark", "blue_dark")
    parts = [p]
    for i in range(10):
        x, z = (i % 5 - 2) * NICHE, ROWS[i // 5]
        p.add(box((NICHE - 0.05, 0.016, 0.67), (x, -0.036, z + 0.335), 0.0), cloth[i], shade=(z - 0.3, z + 0.9))
        for s in (1, -1):  # gözün üst köşelerindeki kemer
            arch = [(s * 0.275, 0.695)] + [(s * (0.275 - 0.17 * (1 - cos(a))), 0.695 - 0.17 * (1 - sin(a))) for a in (HALF * k / 5 for k in range(6))]
            p.add(slab([(x + px, z + pz) for px, pz in arch], 0.022, (0, -d + 0.020, 0)), "wood")
        p.add(box((0.15, 0.010, 0.050), (x, -d - 0.014, z - 0.031), 0.004), "gold", "metal")
        write(p, str(i + 1), (x, -d - 0.0195, z - 0.031), 0.034, "black", bold=0.20, thick=0.004)
        parts.append(slot(f"slot_{i + 1}", (x, -0.170, z)))
    # Alınlık: maskeli arma, iki yanda çapraz levye ve kurdele
    crest = [(-1.42, 1.90), (1.42, 1.90), (1.36, 2.00), (0.95, 2.03), (0.66, 2.16), (0.40, 2.32), (0.0, 2.37), (-0.40, 2.32), (-0.66, 2.16), (-0.95, 2.03), (-1.36, 2.00)]
    p.add(slab(crest, 0.060, (0, -d + 0.075, 0)), "wood", shade=(1.7, 2.5))
    p.add(slab([(x * 0.94, 1.925 + (z - 1.90) * 0.87) for x, z in crest], 0.020, (0, -d + 0.042, 0)), "wood_dark", shade=(1.7, 2.7))
    for s in (1, -1):
        p.add(tube([(s * -0.24, -d + 0.018, 1.975), (s * 0.23, -d + 0.018, 2.255), (s * 0.275, -d + 0.018, 2.262), (s * 0.30, -d + 0.018, 2.225)], [0.013, 0.015, 0.015, 0.009], 7), "steel", "metal")
    p.add(disc(0.135, 0.026, (0, -d + 0.022, 2.120), 20), "gold", "metal")
    p.add(disc(0.114, 0.026, (0, -d + 0.015, 2.120), 20), "red", flat=True)
    mask(p, (0, -d - 0.012, 2.125), 0.185, 0.010)
    for s in (1, -1):
        leaf = [(0.0, 0.0), (0.035, 0.022), (0.085, 0.012), (0.035, -0.014)]
        for k in range(5):
            a = -0.7 + 0.42 * k
            p.add(moved(slab(leaf, 0.010), (s * (0.17 + 0.012 * k), -d + 0.022, 2.03 + 0.045 * k), (0, -a if s > 0 else pi + a, 0)), "gold", "metal")
        band = [(s * 0.42, 1.985), (s * 0.62, 1.955), (s * 0.80, 1.975), (s * 0.98, 1.945)]
        p.add(slab([(x, z + 0.026) for x, z in band] + [(x, z - 0.026) for x, z in band[::-1]], 0.012, (0, -d + 0.028, 0)), "red")
    return parts


CATALOG = {"hideout": {"trophy_wall": fitted(trophy_wall)}}
