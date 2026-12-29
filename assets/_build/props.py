"""Ganimet, saklanma yerleri, mobilya ve etkileşim eşyaları.

Her işlev Part listesi döndürür. İlk parça gövdedir; sonrakiler menteşesi kendi
başlangıç noktasında olan hareketli parçalardır (kapı, kapak).
"""
import random
from math import cos, pi, sin
from pathlib import Path

import numpy as np

import glb_tools as glb
from shapes import Part, ball, bmesh, box, cylinder, lathe, ring, slab, tube

ASSETS = Path(__file__).resolve().parent.parent

HALF = pi / 2


# --- Ganimet ---

def goblet_gold():
    p = Part("goblet_gold")
    p.add(lathe([(0.055, 0), (0.055, 0.012), (0.018, 0.035), (0.014, 0.09), (0.028, 0.105), (0.055, 0.14),
                 (0.062, 0.21), (0.052, 0.21), (0.044, 0.145), (0, 0.13)], 12), "gold", "metal")
    for i in range(4):
        a = HALF * i
        p.add(ball(0.013, (cos(a) * 0.06, sin(a) * 0.06, 0.175), 6, 4), "red", "gem")
    return [p]


def crown():
    p = Part("crown")
    p.add(lathe([(0.115, 0), (0.12, 0.05), (0.105, 0.05), (0.10, 0)], 16), "gold", "metal")
    p.add(ring(0.118, 0.012, (0, 0, 0.008), 16), "gold_dark", "metal")
    p.add(lathe([(0.10, 0.01), (0.095, 0.08), (0.05, 0.11), (0, 0.115)], 12), "red_dark")
    for i in range(8):
        a = 2 * pi * i / 8
        x, y = cos(a) * 0.115, sin(a) * 0.115
        p.add(lathe([(0.03, 0), (0.0, 0.085)], 4, (x, y, 0.045), (0, 0, a), (0.4, 1), 0), "gold", "metal")
        p.add(ball(0.014, (x, y, 0.135), 6, 4), "gold", "metal")
        p.add(ball(0.013, (x * 1.04, y * 1.04, 0.032), 6, 4), ("red", "blue")[i % 2], "gem")
    return [p]


def scepter():
    p = Part("scepter")
    p.add(cylinder(0.014, 0.55, (0, 0, 0.03), 8), "gold", "metal")
    for z in (0.03, 0.2, 0.42):
        p.add(lathe([(0.014, -0.02), (0.025, 0), (0.014, 0.02)], 8, (0, 0, z)), "gold_dark", "metal")
    p.add(lathe([(0.0, 0.56), (0.045, 0.59), (0.05, 0.63), (0, 0.70)], 6), "purple", "gem")
    for i in range(4):
        a = HALF * i
        p.add(tube([(cos(a) * r, sin(a) * r, z) for r, z in ((0.014, 0.55), (0.055, 0.58), (0.058, 0.64), (0.02, 0.70))],
                   0.008, 5), "gold", "metal")
    return [p]


def gem(name, color):
    p = Part(name)
    p.add(lathe([(0, 0), (0.075, 0.075), (0.075, 0.085), (0.045, 0.115), (0, 0.115)], 8), color, "gem")
    return [p]


def necklace():
    p = Part("necklace")
    pts = [(cos(a) * 0.09, sin(a) * 0.12, 0.014) for a in (2 * pi * i / 18 for i in range(18))]
    for q in pts:
        p.add(ball(0.0135, q, 6, 4), "white", "gem")
    p.add(lathe([(0, 0), (0.026, 0.012), (0, 0.026)], 6, (0, -0.15, 0.0)), "green", "gem")
    p.add(ring(0.03, 0.006, (0, -0.15, 0.012), 10), "gold", "metal")
    return [p]


def ring_box():
    p = Part("ring_box")
    p.add(box((0.10, 0.09, 0.05), (0, 0, 0.025), 0.008), "red_dark")
    p.add(box((0.08, 0.07, 0.01), (0, 0, 0.05), 0.003), "cream")
    p.add(ring(0.022, 0.005, (0, 0, 0.066), 12, (HALF, 0, 0)), "gold", "metal")
    p.add(lathe([(0, 0), (0.014, 0.012), (0.009, 0.02), (0, 0.02)], 6, (0, 0, 0.086)), "glass", "gem")
    lid = Part("ring_box_lid", (0, 0.045, 0.052))
    lid.add(box((0.10, 0.03, 0.09), (0, 0.055, 0.092), 0.008, (-0.2, 0, 0)), "red_dark")
    return [p, lid]


def candelabra_silver():
    p = Part("candelabra_silver")
    p.add(lathe([(0.10, 0), (0.10, 0.015), (0.03, 0.045), (0.016, 0.10), (0.024, 0.14), (0.014, 0.18), (0.014, 0.34)], 12),
          "silver", "metal")
    for s in (1, -1):
        p.add(tube([(0, 0, 0.21), (s * 0.08, 0, 0.19), (s * 0.15, 0, 0.23), (s * 0.155, 0, 0.30)], 0.011, 6), "silver", "metal")
    for x, z in ((0, 0.34), (0.155, 0.30), (-0.155, 0.30)):
        p.add(lathe([(0.012, 0), (0.035, 0.014), (0.028, 0.02)], 10, (x, 0, z)), "silver", "metal")
        p.add(cylinder(0.016, 0.11, (x, 0, z + 0.018), 8), "white")
        p.add(lathe([(0, 0), (0.011, 0.015), (0, 0.045)], 6, (x, 0, z + 0.13)), "yellow", "glow", flat=True)
    return [p]


def vase_porcelain():
    p = Part("vase_porcelain")
    prof = [(0.07, 0), (0.075, 0.015), (0.12, 0.13), (0.135, 0.22), (0.11, 0.31), (0.055, 0.37), (0.05, 0.41),
            (0.075, 0.45), (0.06, 0.45), (0.04, 0.40), (0, 0.38)]
    p.add(lathe(prof, 14), "white", "gem")
    p.add(lathe([(0.1385, 0.195), (0.1385, 0.245)], 14), "blue", "gem")
    for z, r in ((0.05, 0.092), (0.355, 0.068)):
        p.add(ring(r, 0.008, (0, 0, z), 14), "blue_dark", "gem")
    return [p]


def vase_tall():
    p = Part("vase_tall")
    p.add(lathe([(0.12, 0), (0.12, 0.03), (0.07, 0.08), (0.16, 0.38), (0.17, 0.55), (0.10, 0.72), (0.07, 0.78),
                 (0.11, 0.86), (0.09, 0.86), (0.055, 0.78), (0, 0.76)], 14), "teal", "gem")
    for z, r in ((0.045, 0.108), (0.46, 0.167), (0.72, 0.102)):
        p.add(ring(r, 0.012, (0, 0, z), 14), "gold", "metal")
    for s in (1, -1):
        p.add(tube([(s * 0.095, 0, 0.73), (s * 0.18, 0, 0.74), (s * 0.20, 0, 0.64), (s * 0.155, 0, 0.58)], 0.014, 6), "gold", "metal")
    return [p]


def teapot_silver():
    p = Part("teapot_silver")
    p.add(lathe([(0.05, 0), (0.055, 0.012), (0.10, 0.06), (0.105, 0.10), (0.075, 0.155), (0.05, 0.165), (0.045, 0.18), (0, 0.19)], 12),
          "silver", "metal")
    p.add(ball(0.015, (0, 0, 0.20), 8, 5), "gold", "metal")
    p.add(tube([(0.09, 0, 0.07), (0.145, 0, 0.09), (0.16, 0, 0.14), (0.195, 0, 0.165)], [0.026, 0.02, 0.014, 0.012], 8), "silver", "metal")
    p.add(tube([(-0.08, 0, 0.14), (-0.15, 0, 0.15), (-0.165, 0, 0.09), (-0.10, 0, 0.055)], 0.011, 6), "wood_dark")
    return [p]


def tray_silver():
    p = Part("tray_silver")
    p.add(lathe([(0.17, 0), (0.21, 0.022), (0.20, 0.026), (0.165, 0.009), (0, 0.009)], 18, squash=(1, 0.72)), "silver", "metal")
    for s in (1, -1):
        p.add(tube([(s * 0.195, -0.05, 0.022), (s * 0.245, -0.03, 0.035), (s * 0.245, 0.03, 0.035), (s * 0.195, 0.05, 0.022)], 0.008, 6), "gold", "metal")
    return [p]


def hand_mirror():
    p = Part("hand_mirror")
    p.add(cylinder(0.085, 0.016, (0, 0.10, 0), 16), "gold", "metal")
    p.add(cylinder(0.068, 0.004, (0, 0.10, 0.015), 16), "glass", "gem")
    p.add(tube([(0, 0.02, 0.009), (0, -0.05, 0.009), (0, -0.14, 0.009)], [0.012, 0.016, 0.012], 6), "gold", "metal")
    p.add(ball(0.018, (0, -0.15, 0.012), 8, 5), "red", "gem")
    return [p]


def jewel_egg():
    p = Part("jewel_egg")
    p.add(lathe([(0.05, 0), (0.05, 0.01), (0.02, 0.03), (0.032, 0.05)], 10), "gold", "metal")
    p.add(lathe([(0, 0.04), (0.045, 0.06), (0.063, 0.105), (0.052, 0.155), (0.028, 0.185), (0, 0.195)], 12), "blue_dark", "gem")
    p.add(ring(0.064, 0.006, (0, 0, 0.108), 14), "gold", "metal")
    for i in range(6):
        a = 2 * pi * i / 6
        p.add(ball(0.011, (cos(a) * 0.057, sin(a) * 0.057, 0.14), 6, 4), "white", "gem")
        p.add(ball(0.011, (cos(a) * 0.055, sin(a) * 0.055, 0.076), 6, 4), "red", "gem")
    p.add(ball(0.013, (0, 0, 0.20), 6, 4), "gold", "metal")
    return [p]


def globe():
    p = Part("globe")
    p.add(lathe([(0.12, 0), (0.12, 0.02), (0.03, 0.05), (0.02, 0.10)], 12), "wood_dark")
    p.add(ball(0.14, (0, 0, 0.26), 14, 9), "blue")
    for at, r, h in (((0.09, -0.085, 0.31), 0.05, 0.03), ((-0.07, -0.10, 0.23), 0.045, 0.03), ((0.03, 0.12, 0.28), 0.06, 0.03),
                     ((-0.10, 0.05, 0.33), 0.05, 0.03), ((0.12, 0.03, 0.21), 0.04, 0.03)):
        p.add(ball((r, r, r * 0.8), at, 7, 5), "green")
    p.add(ring(0.16, 0.01, (0, 0, 0.26), 18, (HALF, 0, 0)), "gold", "metal")
    return [p]


def mantel_clock():
    p = Part("mantel_clock")
    p.add(box((0.34, 0.14, 0.04), (0, 0, 0.02), 0.01), "wood_dark")
    p.add(box((0.22, 0.10, 0.20), (0, 0, 0.13), 0.015), "wood")
    p.add(cylinder(0.11, 0.11, (0, 0.055, 0.22), 16, (HALF, 0, 0)), "wood")
    _dial(p, (0, -0.055, 0.21), 0.08)
    for s in (1, -1):
        p.add(cylinder(0.014, 0.17, (s * 0.135, -0.03, 0.04), 8), "gold", "metal")
        p.add(ball(0.02, (s * 0.135, -0.03, 0.22), 8, 5), "gold", "metal")
    return [p]


def _dial(p, at, r):
    """Yüzü -Y'ye bakan saat kadranı."""
    x, y, z = at
    p.add(cylinder(r, 0.012, (x, y, z), 16, (HALF, 0, 0)), "white", flat=True)
    p.add(ring(r, r * 0.1, (x, y - 0.008, z), 16, (HALF, 0, 0)), "gold", "metal")
    for i in range(4):
        a = HALF * i
        p.add(box((r * 0.09, 0.006, r * 0.2), (x + sin(a) * r * 0.75, y - 0.014, z + cos(a) * r * 0.75), 0, (0, a, 0)), "black")
    p.add(box((r * 0.09, 0.006, r * 0.5), (x - r * 0.15, y - 0.016, z + r * 0.18), 0, (0, -0.7, 0)), "black")
    p.add(box((r * 0.07, 0.006, r * 0.65), (x + r * 0.14, y - 0.018, z + r * 0.27), 0, (0, 0.5, 0)), "black")


def bust_marble():
    p = Part("bust_marble")
    p.add(box((0.22, 0.18, 0.08), (0, 0, 0.04), 0.015), "stone_dark")
    p.add(lathe([(0.05, 0.08), (0.05, 0.13), (0.17, 0.20), (0.19, 0.28), (0.13, 0.34), (0.055, 0.37), (0.055, 0.42)], 12, squash=(1, 0.65)), "white")
    p.add(box((0.17, 0.19, 0.24), (0, -0.01, 0.52), 0.045), "white")
    p.add(ball((0.02, 0.03, 0.035), (0, -0.115, 0.515), 8, 5), "white")
    p.add(tube([(-0.05, -0.105, 0.475), (0, -0.115, 0.485), (0.05, -0.105, 0.475)], [0.01, 0.018, 0.01], 6), "cream")
    p.add(box((0.14, 0.02, 0.02), (0, -0.105, 0.56), 0.006), "cream")
    for i in range(7):
        a = -0.2 + i * (pi + 0.4) / 6
        p.add(ball(0.04, (cos(a) * 0.075, 0.03 + sin(a) * 0.05, 0.62), 8, 5), "cream")
    return [p]


def helmet_knight():
    p = Part("helmet_knight")
    p.add(lathe([(0.14, 0.005), (0.13, 0.05), (0.145, 0.16), (0.13, 0.26), (0.075, 0.33), (0, 0.35)], 12, squash=(0.9, 1)), "steel", "metal")
    p.add(lathe([(0.155, 0), (0.145, 0.03)], 12, squash=(0.9, 1)), "gold", "metal")
    def slit(z, r, half, thick):  # miğferin yuvarlağını izleyen yarık
        pts = [(sin(half * i / 4) * r * 0.9, -cos(half * i / 4) * r, z) for i in range(-4, 5)]
        p.add(tube(pts, thick, 4), "black", flat=True)

    slit(0.20, 0.141, 0.95, 0.014)
    for z, r in ((0.07, 0.133), (0.10, 0.137), (0.13, 0.141)):
        slit(z, r, 0.4, 0.008)
    p.add(tube([(0, -0.03, 0.35), (0, 0.07, 0.42), (0, 0.17, 0.38), (0, 0.22, 0.26)], [0.02, 0.045, 0.045, 0.012], 8, 0.6), "red")
    return [p]


def sword_jeweled():
    p = Part("sword_jeweled")
    blade = [(-0.028, 0.20), (0.028, 0.20), (0.028, 0.86), (0, 0.95), (-0.028, 0.86)]
    p.add(slab(blade, 0.014), "silver", "metal")
    p.add(slab([(-0.007, 0.2), (0.007, 0.2), (0.007, 0.8), (-0.007, 0.8)], 0.02), "steel", "metal")
    p.add(box((0.24, 0.035, 0.035), (0, 0, 0.19), 0.01), "gold", "metal")
    p.add(cylinder(0.016, 0.13, (0, 0, 0.045), 8), "red_dark")
    p.add(ball(0.028, (0, 0, 0.028), 8, 6), "gold", "metal")
    p.add(ball((0.02, 0.026, 0.02), (0, 0, 0.19), 8, 5), "blue", "gem")
    return [p]


def _frame(p, w, h, thick=0.06):
    for s in (1, -1):
        p.add(box((thick, 0.06, h), (s * (w - thick) / 2, 0, h / 2), 0.012), "gold", "metal")
        p.add(box((w, 0.064, thick), (0, 0, h / 2 + s * (h - thick) / 2), 0.012), "gold", "metal")
        for t in (1, -1):
            p.add(ball((0.045, 0.045, 0.045), (s * (w / 2 - 0.03), 0, h / 2 + t * (h / 2 - 0.03)), 8, 5), "gold_dark", "metal")


def painting_landscape():
    p = Part("painting_landscape")
    w, h = 1.2, 0.8
    _frame(p, w, h)
    a, b, c, d = -w / 2 + 0.05, w / 2 - 0.05, 0.05, h - 0.05
    p.add(slab([(a, c), (b, c), (b, d), (a, d)], 0.02), "blue_dark")
    p.add(cylinder(0.07, 0.014, (0.30, -0.008, 0.60), 14, (HALF, 0, 0)), "yellow", flat=True)
    p.add(slab([(a, c), (b, c), (b, 0.32), (0.28, 0.50), (0.08, 0.30), (-0.18, 0.58), (a, 0.28)], 0.044), "purple")
    p.add(slab([(a, c), (b, c), (b, 0.24), (0.2, 0.18), (-0.15, 0.27), (a, 0.2)], 0.056), "green_dark")
    p.add(slab([(-0.36, 0.20), (-0.12, 0.20), (-0.12, 0.36), (-0.16, 0.36), (-0.16, 0.33), (-0.2, 0.33), (-0.2, 0.44), (-0.24, 0.50),
                (-0.28, 0.44), (-0.28, 0.33), (-0.32, 0.33), (-0.32, 0.36), (-0.36, 0.36)], 0.066), "black")
    return [p]


def painting_portrait():
    p = Part("painting_portrait")
    w, h = 0.7, 0.95
    _frame(p, w, h)
    a, b = -w / 2 + 0.05, w / 2 - 0.05
    p.add(slab([(a, 0.05), (b, 0.05), (b, h - 0.05), (a, h - 0.05)], 0.02), "green_dark")
    p.add(slab([(-0.25, 0.05), (0.25, 0.05), (0.2, 0.30), (0.08, 0.38), (-0.08, 0.38), (-0.2, 0.30)], 0.04), "red_dark")
    p.add(slab([(-0.10, 0.36), (0.10, 0.36), (0.13, 0.45), (0.12, 0.62), (0.07, 0.68), (-0.07, 0.68), (-0.12, 0.62), (-0.13, 0.45)], 0.05), "skin", flat=True)
    p.add(slab([(-0.14, 0.60), (0.14, 0.60), (0.15, 0.76), (0.08, 0.69), (0, 0.79), (-0.08, 0.69), (-0.15, 0.76)], 0.056), "yellow")
    p.add(slab([(-0.13, 0.50), (-0.05, 0.475), (0, 0.49), (0.05, 0.475), (0.13, 0.50), (0.05, 0.445), (-0.05, 0.445)], 0.058), "cream")
    for s in (1, -1):
        p.add(slab([(s * 0.05 - 0.012, 0.545), (s * 0.05 + 0.012, 0.545), (s * 0.05 + 0.012, 0.58), (s * 0.05 - 0.012, 0.58)], 0.058), "black")
    p.add(ball((0.028, 0.02, 0.022), (0, -0.026, 0.52), 8, 5), "pink")
    return [p]


def painting_cat():
    p = Part("painting_cat")
    w, h = 0.5, 0.5
    _frame(p, w, h, 0.05)
    p.add(slab([(-0.21, 0.04), (0.21, 0.04), (0.21, 0.46), (-0.21, 0.46)], 0.02), "teal")
    p.add(slab([(-0.12, 0.04), (0.12, 0.04), (0.10, 0.18), (0.13, 0.26), (0.12, 0.40), (0.05, 0.34), (-0.05, 0.34), (-0.12, 0.40),
                (-0.13, 0.26), (-0.10, 0.18)], 0.044), "charcoal")
    for s in (1, -1):
        p.add(cylinder(0.022, 0.008, (s * 0.055, -0.021, 0.27), 8, (HALF, 0, 0)), "yellow", flat=True)
        p.add(box((0.008, 0.006, 0.03), (s * 0.055, -0.03, 0.27), 0), "black")
    p.add(box((0.02, 0.01, 0.014), (0, -0.024, 0.228), 0), "pink")
    return [p]


def statue_golden_cat():
    p = Part("statue_golden_cat")
    p.add(box((0.62, 0.62, 0.22), (0, 0, 0.11), 0.03), "stone_dark")
    p.add(box((0.52, 0.52, 0.06), (0, 0, 0.25), 0.015), "stone")
    p.add(lathe([(0.21, 0.28), (0.23, 0.40), (0.19, 0.65), (0.13, 0.85), (0.11, 0.92)], 12, squash=(0.85, 1)), "gold", "metal")
    for s in (1, -1):
        p.add(tube([(s * 0.08, -0.17, 0.80), (s * 0.085, -0.2, 0.55), (s * 0.085, -0.2, 0.31)], [0.05, 0.05, 0.055], 8), "gold", "metal")
        p.add(ball((0.06, 0.09, 0.045), (s * 0.085, -0.22, 0.32), 8, 5), "gold", "metal")
        p.add(ball((0.08, 0.15, 0.13), (s * 0.17, -0.02, 0.38), 10, 6), "gold", "metal")
        p.add(lathe([(0.065, 0), (0, 0.14)], 4, (s * 0.09, -0.04, 1.15), (0, s * 0.15, 0), (1, 0.6)), "gold", "metal")
        p.add(ball((0.03, 0.02, 0.035), (s * 0.07, -0.195, 1.07), 8, 5), "green", "gem")
    p.add(box((0.30, 0.26, 0.25), (0, -0.07, 1.05), 0.07), "gold", "metal")
    p.add(ball((0.07, 0.04, 0.045), (0, -0.20, 0.99), 8, 5), "gold", "metal")
    p.add(ring(0.13, 0.025, (0, -0.02, 0.90), 12), "red", "gem")
    p.add(tube([(0, 0.2, 0.33), (0.15, 0.27, 0.32), (0.28, 0.15, 0.32), (0.28, -0.05, 0.32)], [0.045, 0.045, 0.04, 0.03], 8), "gold", "metal")
    return [p]


def grandfather_clock():
    p = Part("grandfather_clock")
    p.add(box((0.60, 0.38, 0.30), (0, 0, 0.15), 0.02), "wood_dark")
    p.add(box((0.44, 0.30, 1.05), (0, 0, 0.82), 0.015), "wood")
    p.add(box((0.28, 0.02, 0.80), (0, -0.15, 0.82), 0.005), "black")
    p.add(cylinder(0.008, 0.52, (0, -0.165, 0.62), 6), "gold", "metal")
    p.add(cylinder(0.075, 0.015, (0, -0.16, 0.60), 14, (HALF, 0, 0)), "gold", "metal")
    p.add(box((0.58, 0.37, 0.52), (0, 0, 1.60), 0.02), "wood_dark")
    _dial(p, (0, -0.185, 1.60), 0.20)
    p.add(slab([(-0.33, 1.86), (0.33, 1.86), (0.33, 1.92), (0.12, 1.98), (0, 2.12), (-0.12, 1.98), (-0.33, 1.92)], 0.40), "wood")
    p.add(ball(0.04, (0, -0.02, 2.14), 8, 6), "gold", "metal")
    return [p]


# --- Saklanma yerleri. İç ölçüler core/tuning ve tasarımdaki en büyük boylara göredir ---

def hide_wardrobe():
    """İçi 1,02 x 0,72 x 2,05 m."""
    p = Part("hide_wardrobe")
    p.add(box((1.20, 0.84, 0.10), (0, 0, 0.05), 0.02), "wood_dark")
    for s in (1, -1):
        p.add(box((0.07, 0.78, 2.07), (s * 0.545, 0, 1.125), 0.012), "wood")
        p.add(cylinder(0.045, 2.06, (s * 0.555, -0.375, 0.10), 8), "wood_dark")
    p.add(box((1.10, 0.045, 2.07), (0, 0.3625, 1.125), 0.01), "wood_dark")
    p.add(box((1.26, 0.88, 0.10), (0, 0, 2.21), 0.025), "wood_dark")
    p.add(slab([(-0.55, 2.26), (0.55, 2.26), (0.40, 2.34), (0.12, 2.36), (0, 2.46), (-0.12, 2.36), (-0.40, 2.34)], 0.08, (0, -0.36, 0)), "wood")
    p.add(ball((0.05, 0.03, 0.05), (0, -0.40, 2.36), 8, 6), "gold", "metal")
    p.add(cylinder(0.014, 1.04, (-0.52, 0.05, 2.09), 6, (0, HALF, 0)), "iron", "metal")
    parts = [p]
    for s, side in ((1, "right"), (-1, "left")):  # bakana göre sağ kapak +X'tedir
        d = Part(f"wardrobe_door_{side}", (s * 0.505, -0.385, 0.10))
        for x in (0.035, 0.473):
            d.add(box((0.06, 0.04, 2.03), (s * x, -0.385, 1.125), 0.008), "wood")
        for z, h in ((0.19, 0.16), (1.12, 0.05), (2.08, 0.12)):
            d.add(box((0.40, 0.036, h), (s * 0.254, -0.385, z), 0.008), "wood")
        # Panjur: içerideki aralıklardan dışarıyı görür. Aralıkların ortası HideSpot.GAP'tedir.
        for i in range(17):
            if i != 8:  # orta kayıt
                d.add(box((0.39, 0.05, 0.014), (s * 0.254, -0.385, 0.32 + 0.10 * i), 0, (0.5, 0, 0)), "wood_light")
        d.add(ball(0.026, (s * 0.035, -0.42, 1.12), 8, 5), "gold", "metal")
        parts.append(d)
    return parts


def hide_chest():
    """Çömelmiş 1,30 m'lik oyuncu sığar: içi 1,24 x 0,72 x 0,72 m."""
    p = Part("hide_chest")
    w, d, h = 1.36, 0.84, 0.74
    p.add(box((w - 0.02, d - 0.02, 0.055), (0, 0, 0.0325), 0.01), "wood_dark")
    for s in (1, -1):
        p.add(box((w, 0.06, h), (0, s * (d / 2 - 0.03), h / 2), 0.012), "wood")
        p.add(box((0.06, d, h), (s * (w / 2 - 0.03), 0, h / 2), 0.012), "wood")
        for t in (1, -1):
            p.add(box((0.11, 0.11, h + 0.01), (s * (w / 2 - 0.035), t * (d / 2 - 0.035), h / 2), 0.02), "iron", "metal")
        p.add(ring(0.09, 0.016, (s * (w / 2 + 0.02), 0, 0.42), 10, (0, HALF, 0), 6), "iron", "metal")
    lid = Part("chest_lid", (0, d / 2 - 0.01, h))
    n = 8
    arc = [(cos(pi * i / n) * d / 2, sin(pi * i / n) * 0.26) for i in range(n + 1)]
    inner = [(x * 0.86, z * 0.80) for x, z in arc]
    outline = arc + inner[::-1]
    lid.add(slab(outline, w, (0, 0, h + 0.004), (0, 0, HALF)), "wood")
    end = [(x * 0.97, 0.006 + z * 0.96) for x, z in arc]  # kapağın iki ucunu kapatır, kabuğun 1 cm içindedir
    for x in (-w / 2 + 0.04, w / 2 - 0.04):
        lid.add(slab(end, 0.06, (x, 0, h + 0.004), (0, 0, HALF)), "wood_dark")
    for x in (-0.45, 0, 0.45):
        band = [(a * 1.03, z * 1.05) for a, z in arc] + arc[::-1]
        lid.add(slab(band, 0.10, (x, 0, h + 0.004), (0, 0, HALF)), "iron", "metal")
    lid.add(box((0.16, 0.05, 0.18), (0, -d / 2 - 0.02, h - 0.02), 0.012), "gold", "metal")
    lid.add(box((0.03, 0.02, 0.06), (0, -d / 2 - 0.046, h - 0.03), 0), "black")
    return [p, lid]


def hide_bed():
    """Altında 0,62 m boşluk olan cibinlikli yatak."""
    p = Part("hide_bed")
    w, l = 1.9, 2.3
    for s in (1, -1):
        for t in (1, -1):
            p.add(lathe([(0.075, 0), (0.075, 0.5), (0.09, 0.62), (0.09, 0.86), (0.05, 0.95), (0.045, 2.3)], 8,
                        (s * w / 2, t * l / 2, 0)), "wood_dark")
        p.add(box((0.08, l, 0.20), (s * w / 2, 0, 0.74), 0.015), "wood")
        p.add(box((w, 0.08, 0.20), (0, s * l / 2, 0.74), 0.015), "wood")
    p.add(box((w - 0.06, l - 0.06, 0.06), (0, 0, 0.66), 0.01), "wood_dark")
    p.add(box((w - 0.08, l - 0.08, 0.26), (0, 0, 0.85), 0.07), "white")
    p.add(box((w - 0.02, l * 0.66, 0.20), (0, -l * 0.15, 0.91), 0.06), "red")
    p.add(box((w - 0.01, 0.30, 0.22), (0, l * 0.13, 0.91), 0.06), "cream")
    for s in (1, -1):
        p.add(box((0.75, 0.45, 0.18), (s * 0.43, 0.83, 1.04), 0.07, (0.25, 0, 0)), "cream")
    p.add(slab([(-w / 2, 0.75), (w / 2, 0.75), (w / 2, 1.45), (0.5, 1.6), (0, 1.75), (-0.5, 1.6), (-w / 2, 1.45)], 0.07, (0, l / 2, 0)), "wood")
    p.add(box((w + 0.22, l + 0.22, 0.09), (0, 0, 2.33), 0.02), "wood_dark")
    for s in (1, -1):  # saçaklar
        for i in range(7):
            x = -w / 2 + w * (i + 0.5) / 7
            p.add(slab([(-0.135, 0), (0.135, 0), (0.135, -0.13), (0, -0.21), (-0.135, -0.13)], 0.02, (x, s * (l / 2 + 0.07), 2.30)), ("red", "red_dark")[i % 2])
        for i in range(8):
            y = -l / 2 + l * (i + 0.5) / 8
            p.add(slab([(-0.143, 0), (0.143, 0), (0.143, -0.13), (0, -0.21), (-0.143, -0.13)], 0.02, (s * (w / 2 + 0.07), y, 2.30), (0, 0, HALF)), ("red", "red_dark")[i % 2])
        p.add(tube([(s * (w / 2 - 0.02), l / 2 - 0.12, 2.28), (s * (w / 2), l / 2 - 0.14, 1.6), (s * (w / 2 + 0.02), l / 2 - 0.12, 1.25),
                    (s * w / 2, l / 2 - 0.13, 0.95)], [0.15, 0.10, 0.05, 0.11], 8, 0.7), "red")
    return [p]


def hide_curtain():
    """3,2 m kornişli perde. Alt kenarı yerden 14 cm yukarıda, ayaklar görünür."""
    rail = Part("hide_curtain")
    rail.add(cylinder(0.028, 2.5, (-1.25, 0, 3.2), 8, (0, HALF, 0)), "gold", "metal")
    for s in (1, -1):
        rail.add(ball(0.06, (s * 1.27, 0, 3.2), 8, 6), "gold", "metal")
        rail.add(box((0.05, 0.34, 0.05), (s * 1.18, 0.15, 3.2), 0.01), "iron", "metal")
    parts = [rail]
    for s, side in ((1, "right"), (-1, "left")):
        c = Part(f"curtain_{side}", (s * 1.17, 0, 3.2))
        n, front, back = 25, [], []
        for i in range(n):
            x = s * (0.01 + 1.16 * i / (n - 1))
            y = 0.065 * sin(i * 2 * pi / 4 + 0.4)
            front.append((x, y - 0.012))
            back.append((x, y + 0.012))
        loop = front + back[::-1]
        for z0, z1, color in ((0.14, 0.30, "gold_dark"), (0.30, 3.14, "red_dark")):
            m = len(loop)
            verts = [_v(x, y, z0) for x, y in loop] + [_v(x, y, z1) for x, y in loop]
            faces = [[i, (i + 1) % m, (i + 1) % m + m, i + m] for i in range(m)]
            for i in range(n - 1):
                faces.append([i, m - 1 - i, m - 2 - i, i + 1])
                faces.append([i + m, i + 1 + m, 2 * m - 2 - i, 2 * m - 1 - i])
            c.add((verts, faces), color)
        for i in range(6):
            c.add(ring(0.045, 0.009, (s * (0.08 + 0.2 * i), 0, 3.18), 10, (0, HALF, 0), 5), "gold", "metal")
        parts.append(c)
    return parts


def _v(x, y, z):
    from mathutils import Vector
    return Vector((x, y, z))


# --- Büyük mobilya ---

def bookcase_tall():
    """Raf yükseklikleri: 0,10 / 0,60 / 1,10 / 1,60 / 2,10 / 2,60 m, üstü 2,95 m."""
    p = Part("bookcase_tall")
    w, d, h = 1.6, 0.42, 2.95
    for s in (1, -1):
        p.add(box((0.07, d, h - 0.03), (s * (w / 2 - 0.035), 0, h / 2 - 0.005), 0.012), "wood")
    p.add(box((w - 0.08, 0.04, h - 0.04), (0, d / 2 - 0.025, h / 2), 0.005), "wood_dark")
    p.add(box((w + 0.12, d + 0.08, 0.09), (0, 0, h - 0.045), 0.02), "wood_dark")
    p.add(box((w + 0.06, d + 0.04, 0.07), (0, 0, 0.035), 0.015), "wood_dark")
    for z in (0.08, 0.58, 1.08, 1.58, 2.08, 2.58):
        p.add(box((w - 0.12, d - 0.03, 0.04), (0, 0, z), 0.006), "wood")
    colors = ("red", "blue_dark", "green_dark", "cream", "purple", "orange_dark", "teal")
    k = 0
    # Dolu raflar; 1,10 ve 2,60 rafları ganimet için boş bırakıldı
    for z, start, stop in ((0.10, -0.70, 0.70), (0.60, -0.70, 0.15), (1.60, -0.25, 0.70), (2.10, -0.70, 0.45)):
        x = start
        while x < stop:
            k += 1
            t = 0.045 + 0.012 * (k * 7 % 4)
            hh = 0.28 + 0.03 * (k * 5 % 4)
            p.add(box((t, 0.25, hh), (x + t / 2, 0.0, z + hh / 2), 0.006), colors[k * 3 % 7])
            x += t + 0.003
    return [p]


def pedestal():
    p = Part("pedestal")
    p.add(box((0.55, 0.55, 0.12), (0, 0, 0.06), 0.02), "stone_dark")
    p.add(box((0.40, 0.40, 0.80), (0, 0, 0.50), 0.02), "stone")
    p.add(box((0.52, 0.52, 0.10), (0, 0, 0.95), 0.02), "stone_dark")
    p.add(box((0.24, 0.02, 0.10), (0, -0.205, 0.72), 0.005), "gold", "metal")
    return [p]


def fireplace():
    p = Part("fireplace")
    for s in (1, -1):
        p.add(box((0.40, 0.60, 1.19), (s * 0.80, 0, 0.605), 0.04), "stone")
        p.add(box((0.48, 0.66, 0.14), (s * 0.80, 0, 0.07), 0.03), "stone_dark")
        p.add(box((0.48, 0.66, 0.12), (s * 0.80, 0, 1.20), 0.03), "stone_dark")
    p.add(box((2.10, 0.62, 0.34), (0, 0, 1.40), 0.04), "stone")
    p.add(box((2.35, 0.78, 0.10), (0, 0, 1.62), 0.02), "wood_dark")
    p.add(box((1.5, 0.62, 2.35), (0, 0.0, 2.82), 0.05, taper=0.72), "stone")
    p.add(box((1.24, 0.08, 1.23), (0, 0.26, 0.625), 0), "black")
    p.add(box((1.24, 0.59, 0.06), (0, -0.005, 0.03), 0.01), "stone_dark")
    for x, a in ((-0.12, 0.35), (0.14, -0.3), (0, 0)):
        z = 0.24 if a == 0 else 0.13
        p.add(cylinder(0.075, 0.70, (x - cos(a) * 0.35, -sin(a) * 0.35 + 0.02, z), 8, (0, HALF, a)), "wood_dark")
    fire = Part("fire", (0, 0, 0.28))
    for x, y, r, h, c in ((0, 0.03, 0.17, 0.62, "orange"), (-0.2, 0.05, 0.11, 0.40, "orange"), (0.2, 0.05, 0.12, 0.44, "orange"), (0.02, -0.07, 0.10, 0.36, "yellow")):
        fire.add(lathe([(0, 0), (r, h * 0.22), (r * 0.6, h * 0.6), (0, h)], 7, (x, y, 0.26)), c, "glow", flat=True)
    p.add(slab([(-0.22, 1.90), (0, 1.80), (0.22, 1.90), (0.22, 2.25), (-0.22, 2.25)], 0.06, (0, -0.31, 0)), "red")
    p.add(slab([(-0.04, 1.845), (0.04, 1.845), (0.04, 2.255), (-0.04, 2.255)], 0.08, (0, -0.31, 0)), "gold", "metal")
    return [p, fire]


def kitchen_counter():
    p = Part("kitchen_counter")
    p.add(box((1.9, 0.62, 0.82), (0, 0, 0.45), 0.02), "wood")
    p.add(box((2.0, 0.72, 0.08), (0, 0, 0.90), 0.02), "stone")
    p.add(box((1.84, 0.56, 0.08), (0, 0, 0.04), 0), "wood_dark")
    for i in range(3):
        x = (i - 1) * 0.62
        p.add(box((0.54, 0.03, 0.46), (x, -0.31, 0.36), 0.01), "wood_light")
        p.add(box((0.54, 0.03, 0.16), (x, -0.31, 0.71), 0.01), "wood_light")
        p.add(ball(0.022, (x, -0.34, 0.71), 8, 5), "iron", "metal")
        p.add(ball(0.022, (x + 0.2, -0.34, 0.45), 8, 5), "iron", "metal")
    return [p]


def kitchen_stove():
    p = Part("kitchen_stove")
    p.add(box((1.20, 0.80, 0.86), (0, 0, 0.47), 0.04), "charcoal")
    p.add(box((1.28, 0.88, 0.07), (0, 0, 0.92), 0.02), "iron", "metal")
    for s in (1, -1):
        p.add(cylinder(0.17, 0.02, (s * 0.30, -0.05, 0.955), 14), "black")
        p.add(cylinder(0.05, 0.05, (s * 0.5, -0.3, 0), 8), "iron", "metal")
        p.add(cylinder(0.05, 0.05, (s * 0.5, 0.3, 0), 8), "iron", "metal")
    p.add(box((0.62, 0.04, 0.42), (-0.18, -0.41, 0.45), 0.015), "iron", "metal")
    p.add(box((0.40, 0.02, 0.10), (-0.18, -0.435, 0.52), 0), "orange", "glow", flat=True)
    p.add(cylinder(0.02, 0.44, (-0.40, -0.47, 0.70), 6, (0, HALF, 0)), "gold", "metal")
    p.add(cylinder(0.12, 2.0, (0.38, 0.24, 0.94), 10), "iron", "metal")
    p.add(ring(0.12, 0.025, (0.38, 0.24, 1.5), 10), "gold", "metal")
    return [p]


def chandelier(name="chandelier", drop=0.0):
    """Başlangıç noktası tavandaki kanca, 1,05 m aşağı sarkar; drop: zincirin fazladan boyu. flames gizlenirse söner."""
    p, f = Part(name), Part("flames")
    p.add(cylinder(0.02, 0.72, (0, 0, -0.72 - drop), 6), "iron", "metal")
    links = round(drop / 0.5)
    for i in range(links):  # halkalarla birbirine bağlı çubuklar
        p.add(cylinder(0.02, drop / links - 0.10, (0, 0, -drop * (i + 1) / links + 0.05), 6), "iron", "metal")
        p.add(ring(0.042, 0.013, (0, 0, -drop * (i + 1) / links), 10, (HALF, 0, HALF * (i % 2)), 5), "gold", "metal")
    p.add(lathe([(0.09, -0.04), (0.09, 0.0)], 10), "iron", "metal")
    p.add(ring(0.62, 0.035, (0, 0, -1.02 - drop), 16, tube_sides=6), "iron", "metal")
    p.add(ball(0.07, (0, 0, -0.72 - drop), 8, 6), "gold", "metal")
    for i in range(8):
        a = 2 * pi * i / 8
        x, y = cos(a) * 0.62, sin(a) * 0.62
        if i % 2 == 0:
            p.add(tube([(0, 0, -0.70 - drop), (x * 0.5, y * 0.5, -0.80 - drop), (x, y, -1.0 - drop)], 0.014, 5), "iron", "metal")
        p.add(lathe([(0.02, 0), (0.05, 0.02), (0.045, 0.03)], 8, (x, y, -0.99 - drop)), "gold", "metal")
        p.add(cylinder(0.026, 0.12, (x, y, -0.97 - drop), 8), "white")
        f.add(lathe([(0, 0), (0.017, 0.022), (0, 0.07)], 6, (x, y, -0.845 - drop)), "yellow", "glow", flat=True)
    return [p, f]


def armor_stand():
    p = Part("armor_stand")
    p.add(box((0.70, 0.55, 0.12), (0, 0, 0.06), 0.02), "wood_dark")
    for s in (1, -1):
        p.add(box((0.15, 0.28, 0.10), (s * 0.13, -0.05, 0.17), 0.04), "steel", "metal")
        p.add(tube([(s * 0.13, 0, 0.18), (s * 0.13, 0, 0.5), (s * 0.13, 0, 0.6), (s * 0.12, 0, 0.98)], [0.075, 0.07, 0.085, 0.10], 8), "steel", "metal")
        p.add(ball(0.055, (s * 0.13, -0.06, 0.58), 8, 5), "gold", "metal")
        p.add(ball((0.14, 0.14, 0.11), (s * 0.28, 0, 1.45), 10, 6), "steel", "metal")
        p.add(tube([(s * 0.31, 0, 1.42), (s * 0.36, -0.02, 1.18), (s * 0.24, -0.20, 1.02)], [0.065, 0.06, 0.055], 8), "steel", "metal")
        p.add(ball(0.07, (s * 0.21, -0.24, 1.0), 8, 6), "iron", "metal")
    p.add(lathe([(0.20, 0.90), (0.16, 1.02), (0.24, 1.32), (0.22, 1.48), (0.10, 1.55)], 12, squash=(1, 0.75)), "steel", "metal")
    p.add(lathe([(0.23, 0.86), (0.19, 1.0)], 12, squash=(1, 0.78)), "red_dark")
    for v in (helmet_knight()[0],):
        base = len(p.verts)
        slots = []
        for kind in v.mats:
            if kind not in p.mats:
                p.mats.append(kind)
            slots.append(p.mats.index(kind))
        p.verts += [q + _v(0, 0, 1.50) for q in v.verts]
        p.weights += v.weights
        p.faces += [[base + i for i in f] for f in v.faces]
        p.uvs += v.uvs
        p.kinds += [slots[k] for k in v.kinds]
    p.add(cylinder(0.022, 1.75, (0.21, -0.27, 0.12), 8), "wood")
    p.add(lathe([(0.02, 1.86), (0.05, 1.92), (0, 2.14)], 4, (0.21, -0.27, 0), squash=(1, 0.4)), "steel", "metal")
    return [p]


def _cut_wall(name, half, height):
    """KayKit düz duvarının ortasında, tabandan başlayan 2*half genişliğinde boşluk açar."""
    doc, blob = glb.load(ASSETS / "structure" / "wall.glb")
    node = next(i for i, n in enumerate(doc["nodes"]) if n["name"] == "wall")
    prim = doc["meshes"][doc["nodes"][node]["mesh"]]["primitives"][0]
    points = glb.view(doc, blob, prim["attributes"]["POSITION"])
    coords = glb.view(doc, blob, prim["attributes"]["TEXCOORD_0"])
    index = glb.view(doc, blob, prim["indices"]).ravel()
    keep = np.ones(len(points), bool)
    for part in glb.components(points, index):
        low, high = points[part].min(0), points[part].max(0)
        if high[1] - low[1] < 1 and low[0] < half + 0.18 and high[0] > -half - 0.18 and low[1] < height + 0.18:
            keep[part] = False  # açıklığa değen tuğlalar
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    verts = [bm.verts.new((x, -z, y)) for x, y, z in points]
    for tri in index.reshape(-1, 3):
        if keep[tri].all():
            face = bm.faces.new([verts[i] for i in tri])
            for loop, i in zip(face.loops, tri):
                loop[uv].uv = (coords[i][0], 1 - coords[i][1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    for at, normal in (((half, 0, 0), (1, 0, 0)), ((-half, 0, 0), (1, 0, 0)), ((0, 0, height), (0, 0, 1))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=normal)
    inside = [f for f in bm.faces if abs(f.calc_center_median().x) < half and f.calc_center_median().z < height]
    bmesh.ops.delete(bm, geom=inside, context="FACES")
    bm.verts.index_update()
    p = Part(name)
    p.add_mesh([v.co[:] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces],
               [tuple(loop[uv].uv) for f in bm.faces for loop in f.loops], "kaykit")
    bm.free()
    return p


def wall_crawl():
    """Ortasında 1,00 x 1,00 m emekleme deliği olan duvar."""
    p = _cut_wall("wall_crawl", 0.5, 1.0)
    for s in (1, -1):
        p.add(box((0.15, 1.07, 1.02), (s * 0.575, 0, 0.51), 0.02), "kk_wood")
    p.add(box((1.48, 1.12, 0.16), (0, 0, 1.08), 0.025), "kk_wood_light")
    for s in (1, -1):
        for y in (0.565, -0.565):
            p.add(ball((0.03, 0.015, 0.03), (s * 0.575, y, 1.08), 6, 4), "kk_black")
    return [p]


def wall_gap():
    """Ortasında 50 cm geniş, 3 m yüksek yarık olan duvar. Kenarları düzensiz taşlarla örülü."""
    half, height = 0.25, 3.0
    p = _cut_wall("wall_gap", half, height)
    for s in (1, -1):
        for i in range(10):
            wide = (0.20, 0.34, 0.26, 0.38, 0.22)[(i * 2 + (s > 0)) % 5]
            deep = 0.56 if i < 2 else 0.34 + 0.02 * (i % 2)
            p.add(box((wide, deep * 2, 0.296), (s * (half + wide / 2), 0, 0.3 * i + 0.15), 0.02),
                  "kk_stone_dark" if i < 2 else "kk_stone", shade=(-0.2, 0.62) if i < 2 else (-0.6, 3.4))
    p.add(box((1.20, 0.72, 0.24), (0, 0, height + 0.12), 0.03), "kk_stone", shade=(2.0, 3.3))
    return [p]


def ceiling_wood_large():
    """Tahtaların alt yüzü y = 0; kirişler 18 cm aşağı sarkar. 4 m'de bir kesintisiz döşenir."""
    p = Part("ceiling_wood_large")
    for i in range(8):
        p.add(box((4.0, 0.49, 0.04), (0, -1.75 + 0.5 * i, 0.02), 0), "kk_wood", shade=((-0.03, 0.07), (-0.05, 0.10), (-0.02, 0.09))[i % 3])
    p.add(box((3.99, 4.0, 0.01), (0, 0, 0.025), 0), "kk_black", flat=True)
    for i in range(4):
        p.add(box((0.18, 4.0, 0.18), (-1.5 + i, 0, -0.09), 0), "kk_wood_light", shade=(-0.35, 0.02))
    return [p]


def floor_grass_large():
    p = Part("floor_grass_large", smooth=10)
    p.add(box((4.0, 4.0, 0.12), (0, 0, -0.04), 0), "kk_grass", shade=(-0.25, 0.09))
    rng = random.Random(4)
    for _ in range(22):
        x, y = rng.uniform(-1.85, 1.85), rng.uniform(-1.85, 1.85)
        for _ in range(3):
            lean, turn = rng.uniform(0.1, 0.45), rng.uniform(0, 2 * pi)
            p.add(lathe([(0.022, 0), (0, rng.uniform(0.10, 0.17))], 3,
                        (x + rng.uniform(-0.05, 0.05), y + rng.uniform(-0.05, 0.05), 0.01), (lean, 0, turn)), "kk_grass", shade=(-0.05, 0.14))
    return [p]


def _leafy(p, center, size, seed, shade, rings=6, sides=9):
    """Yüzeyi hafifçe bozulmuş, köşeli yaprak öbeği."""
    rng = random.Random(seed)
    verts, faces = ball(size, center, sides, rings)
    middle = _v(*center)
    p.add(([middle + (v - middle) * rng.uniform(0.88, 1.10) for v in verts], faces), "kk_grass", shade=shade)


def hedge():
    """2 x 1,2 x 0,6 m budanmış çit; uçları düz, yan yana dizilir."""
    p = Part("hedge", smooth=8)
    rng = random.Random(7)
    section = [(0.28, 0.0), (0.27, 0.35), (0.28, 0.75), (0.24, 1.10), (0.08, 1.165), (-0.08, 1.165), (-0.24, 1.10), (-0.28, 0.75), (-0.27, 0.35), (-0.28, 0.0)]
    verts, faces, columns, n = [], [], 9, len(section)
    for i in range(columns):
        loose = 0 if i in (0, columns - 1) else 1
        for y, z in section:
            push = 1 + loose * rng.uniform(-0.09, 0.07)
            verts.append(_v(-1 + 2 * i / (columns - 1) + loose * rng.uniform(-0.05, 0.05), y * push, z * (1 + loose * rng.uniform(-0.03, 0.03)) if z else 0))
    for i in range(columns - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            for tri in ((a, b, b + n), (a, b + n, a + n)):
                faces.append(list(tri))
    faces += [list(range(n))[::-1], list(range((columns - 1) * n, columns * n))]
    p.add((verts, faces), "kk_grass", shade=(-0.25, 1.5))
    return [p]


def well():
    p = Part("well")
    p.add(lathe([(0.80, 0.01), (0.80, 0.70), (0.62, 0.70), (0.62, 0.10)], 14), "kk_stone")
    p.add(lathe([(0.86, 0), (0.86, 0.12), (0.80, 0.16)], 14), "kk_stone_dark")
    for i in range(14):
        a = 2 * pi * (i + 0.5) / 14
        p.add(box((0.27, 0.36, 0.14), (cos(a) * 0.72, sin(a) * 0.72, 0.76), 0.02, (0, 0, a - HALF)), "kk_stone", shade=(0.3, 0.85))
    p.add(cylinder(0.63, 0.01, (0, 0, 0.66), 14), "kk_water", flat=True)
    for s in (1, -1):
        p.add(box((0.14, 0.16, 1.95), (s * 0.81, 0, 1.17), 0.015), "kk_wood")
    p.add(cylinder(0.06, 1.75, (-0.875, 0, 1.72), 8, (0, HALF, 0)), "kk_wood_light")
    p.add(tube([(0.90, 0, 1.72), (1.02, 0, 1.72), (1.02, 0, 1.52), (1.14, 0, 1.52)], 0.022, 6), "kk_stone_dark")
    p.add(cylinder(0.014, 0.52, (0, 0, 1.20), 5), "kk_earth")
    p.add(lathe([(0.10, 0.92), (0.14, 1.18), (0.12, 1.18), (0.09, 0.95)], 10), "kk_wood")
    p.add(ring(0.128, 0.012, (0, 0, 1.12), 10), "kk_stone_dark")
    for s in (1, -1):
        for i in range(3):
            y, z = 0.17 + 0.27 * i, 2.62 - 0.21 * i
            p.add(box((2.30, 0.36, 0.05), (0, s * y, z), 0.01, (-s * 0.66, 0, 0)), ("kk_wood", "kk_wood_light")[i % 2])
    p.add(box((2.36, 0.14, 0.08), (0, 0, 2.75), 0.015), "kk_wood")
    return [p]


def tree():
    p = Part("tree", smooth=12)
    p.add(tube([(0, 0, 0), (0.02, 0, 0.35), (-0.03, 0.02, 1.3), (0.04, 0, 2.5)], [0.30, 0.20, 0.165, 0.12], 7), "kk_earth", shade=(-0.3, 3.0))
    for x, y, z, tx, ty, tz in ((0, 0, 1.55, 0.62, 0.15, 2.35), (0, 0, 1.75, -0.6, -0.2, 2.5)):
        p.add(tube([(x, y, z), (tx, ty, tz)], [0.09, 0.05], 6), "kk_earth", shade=(-0.3, 3.0))
    for i, (at, size) in enumerate((((0, 0, 3.35), (1.25, 1.2, 1.05)), ((0.85, 0.2, 2.75), (0.8, 0.8, 0.62)), ((-0.85, -0.3, 2.85), (0.85, 0.8, 0.65)),
                                    ((0.1, -0.75, 2.8), (0.75, 0.7, 0.58)), ((-0.1, 0.8, 2.9), (0.8, 0.7, 0.62)))):
        _leafy(p, at, size, i + 1, (1.9, 4.9), 7 if i == 0 else 5, 10 if i == 0 else 8)
    return [p]


def stairs(name, steps):
    """Basamak 20 cm yüksek, 30 cm derin: oyuncu gövdesinin denenmiş ölçüsü. 3 m genişlik, +Z'den -Z'ye çıkar."""
    p = Part(name)
    depth = steps * 0.30
    for i in range(steps):
        z = (i + 1) * 0.20
        y = -depth / 2 + (i + 0.5) * 0.30
        p.add(box((2.96, 0.30, z - 0.05), (0, y, (z - 0.05) / 2), 0), "stone_dark" if i % 2 else "stone", flat=True)
        p.add(box((3.0, 0.33, 0.05), (0, y - 0.015, z - 0.025), 0), "stone")
    return [p]


def stairs_rail(name, steps):
    """Merdivenin yan kenarına konan korkuluk; başlangıç noktası merdiveninkiyle aynı düzendedir."""
    p = Part(name)
    depth = steps * 0.30

    def at(i):
        return -depth / 2 + (i + 0.5) * 0.30, (i + 1) * 0.20

    for i in range(0, steps, 3):
        y, z = at(i)
        p.add(box((0.14, 0.14, 0.95), (0, y, z + 0.47), 0.02), "stone_dark")
    y0, z0 = at(0)
    y1, z1 = at(steps - 1)
    for up, r in ((0.95, 0.09), (0.45, 0.05)):
        p.add(tube([(0, y0 - 0.1, z0 + up - 0.067), (0, y1 + 0.1, z1 + up + 0.067)], r, 4), "stone")
    return [p]


def dungeon_cell_door():
    """KayKit'in 4 m'lik duvar aralığına uyar. Kapı boşluğu 1,40 x 3,05 m."""
    p = Part("dungeon_cell_door")

    def bars(part, x0, x1, z0, z1):
        n = max(round((x1 - x0) / 0.19), 1)
        for i in range(n + 1):
            part.add(cylinder(0.026, z1 - z0, (x0 + (x1 - x0) * i / n, 0, z0), 6), "iron", "metal")

    for z in (0.06, 1.5, 3.94):
        for s in (1, -1):
            p.add(box((1.25, 0.09, 0.09), (s * 1.375, 0, z), 0.01), "iron", "metal")
    p.add(box((1.50, 0.09, 0.09), (0, 0, 3.94), 0.01), "iron", "metal")
    p.add(box((1.50, 0.108, 0.10), (0, 0, 3.10), 0.01), "iron", "metal")
    for s in (1, -1):
        p.add(box((0.10, 0.10, 4.0), (s * 0.75, 0, 2.0), 0.01), "iron", "metal")
        bars(p, min(s * 0.91, s * 1.94), max(s * 0.91, s * 1.94), 0.06, 3.94)
    bars(p, -0.57, 0.57, 3.1, 3.94)
    door = Part("cell_door", (-0.69, 0, 0))
    for x in (-0.65, 0.65):
        door.add(box((0.07, 0.07, 2.98), (x, 0, 1.53), 0.01), "iron", "metal")
    for z in (0.08, 1.30, 2.98):
        door.add(box((1.36, 0.09, 0.08), (0, 0, z), 0.01), "iron", "metal")
    bars(door, -0.46, 0.46, 0.1, 2.98)
    door.add(box((0.20, 0.12, 0.26), (0.56, 0, 1.25), 0.015), "gold_dark", "metal")
    door.add(box((0.03, 0.13, 0.07), (0.56, 0, 1.23), 0), "black")
    return [p, door]


# --- Etkileşim ---

def milk_bottle():
    p = Part("milk_bottle")
    p.add(lathe([(0.05, 0), (0.058, 0.01), (0.058, 0.15), (0.03, 0.21), (0.028, 0.25), (0.034, 0.262)], 12), "white", "gem")
    p.add(lathe([(0.035, 0.255), (0.036, 0.28), (0.02, 0.285)], 10), "blue")
    p.add(lathe([(0.0595, 0.05), (0.0595, 0.12)], 12), "blue", flat=True)
    p.add(ball((0.02, 0.006, 0.018), (0, -0.059, 0.082), 8, 5), "white", flat=True)
    for s in (1, -1):  # etiketteki kedi başının kulakları
        p.add(slab([(s * 0.004, 0), (s * 0.018, 0), (s * 0.016, 0.018)][::s], 0.006, (0, -0.0595, 0.092)), "white", flat=True)
    return [p]


def cat_bowl(full):
    name = "cat_bowl_milk" if full else "cat_bowl_empty"
    p = Part(name)
    p.add(lathe([(0.115, 0), (0.12, 0.008), (0.10, 0.06), (0.09, 0.06), (0.075, 0.02), (0, 0.02)], 14), "red")
    if full:
        p.add(cylinder(0.086, 0.004, (0, 0, 0.044), 14), "white", flat=True)
    return [p]


def lantern():
    p = Part("lantern")
    p.add(lathe([(0.075, 0), (0.075, 0.025), (0.06, 0.035)], 8), "iron", "metal")
    p.add(lathe([(0.05, 0.035), (0.058, 0.09), (0.05, 0.15)], 8), "yellow", "glow", flat=True)
    for i in range(4):
        a = HALF * i + pi / 4
        p.add(cylinder(0.007, 0.125, (cos(a) * 0.066, sin(a) * 0.066, 0.03), 5), "iron", "metal")
    p.add(lathe([(0.08, 0.15), (0.07, 0.165), (0.03, 0.20), (0.03, 0.215)], 8), "iron", "metal")
    p.add(ring(0.055, 0.007, (0, 0, 0.255), 12, (HALF, 0, 0), 5), "iron", "metal")
    return [p]


def loot_sack():
    p = Part("loot_sack")
    p.add(lathe([(0.14, 0), (0.22, 0.05), (0.25, 0.18), (0.21, 0.33), (0.10, 0.42), (0.06, 0.45), (0.11, 0.53), (0.08, 0.52), (0, 0.46)], 10), "cream")
    p.add(ring(0.07, 0.016, (0, 0, 0.45), 10), "wood_dark")
    p.add(slab([(0.045, 0.085), (0.02, 0.1), (-0.03, 0.1), (-0.05, 0.075), (-0.05, 0.045), (0.02, 0.015), (0.02, -0.01), (-0.045, -0.01), (-0.05, -0.035), (-0.03, -0.055),
                (0.03, -0.055), (0.05, -0.03), (0.05, 0.01), (-0.02, 0.045), (-0.02, 0.07), (0.045, 0.06)], 0.02, (0, -0.243, 0.18)), "green_dark")
    p.add(box((0.014, 0.02, 0.20), (0, -0.243, 0.20), 0), "green_dark")
    return [p]


def cooking_pot():
    p = Part("cooking_pot")
    p.add(lathe([(0.13, 0), (0.17, 0.03), (0.18, 0.18), (0.165, 0.18), (0.155, 0.04), (0, 0.035)], 14), "iron", "metal")
    p.add(cylinder(0.164, 0.01, (0, 0, 0.13), 14), "orange", flat=True)
    for s in (1, -1):
        p.add(ring(0.035, 0.01, (s * 0.195, 0, 0.14), 10, (0, 0, 0), 5), "iron", "metal")
    return [p]


def frying_pan():
    p = Part("frying_pan")
    p.add(lathe([(0.12, 0), (0.155, 0.04), (0.145, 0.04), (0.112, 0.01), (0, 0.01)], 14), "charcoal", "metal")
    p.add(tube([(0.145, 0, 0.034), (0.25, 0, 0.05), (0.38, 0, 0.055)], [0.012, 0.016, 0.018], 6), "wood_dark")
    return [p]


def cheese():
    p = Part("cheese")
    n = 12
    arc = [(cos(0.5 + (2 * pi - 1.0) * i / n) * 0.13, sin(0.5 + (2 * pi - 1.0) * i / n) * 0.13) for i in range(n + 1)] + [(0, 0)]
    p.add(slab(arc, 0.09, (0, 0, 0.045), (-HALF, 0, 0)), "yellow")
    return [p]


# --- Kaçış arabası: sürgü yerine arkada iki kanatlı kapı ---

def getaway_van():
    """2,1 x 4,6 m. Arka kapıdan 1,5 m'lik eşya geçer. Önü -Y (Godot'da +Z)."""
    p = Part("getaway_van")
    body, trim = "charcoal", "black"
    p.add(box((1.90, 2.70, 0.10), (0, 0.92, 0.55), 0.01), "wood_dark")
    for s in (1, -1):
        p.add(box((0.10, 2.75, 1.75), (s * 0.95, 0.92, 1.35), 0.03), body)
        p.add(box((0.12, 2.73, 0.12), (s * 0.95, 0.92, 1.25), 0.02), "yellow")
    p.add(box((2.0, 2.85, 0.12), (0, 0.90, 2.24), 0.04), body)
    p.add(box((1.90, 0.10, 1.75), (0, -0.42, 1.35), 0.02), body)
    # Kabin
    p.add(box((1.98, 1.15, 0.62), (0, -0.98, 0.80), 0.06), body)
    p.add(box((1.94, 1.10, 1.10), (0, -0.92, 1.62), 0.10, taper=0.86), body)
    p.add(box((1.92, 0.85, 0.45), (0, -1.80, 0.78), 0.12), body)
    p.add(box((1.56, 0.03, 0.62), (0, -1.442, 1.62), 0.01, (-0.075, 0, 0)), "glass", "gem")
    for s in (1, -1):
        # Kabin kapısı: koyu çerçeve, üstünde kanat, cam ve kol. Üst yarısı kabin duvarı gibi içeri yatar
        for size, grow, color in ((1.0, 0.0, "black"), (0.94, 0.012, body)):
            p.add(box((0.03, 0.96 * size, 0.58 * size), (s * (0.982 + grow), -0.93, 0.81), 0.01), color)
            p.add(box((0.03, 0.96 * size, 0.92 * size), (s * (0.902 + grow), -0.93, 1.60), 0.01, (0, -s * 0.12, 0)), color)
        p.add(box((0.03, 0.62, 0.52), (s * 0.925, -0.95, 1.66), 0.01, (0, -s * 0.12, 0)), "glass", "gem")
        p.add(box((0.05, 0.18, 0.05), (s * 1.02, -0.60, 0.98), 0.01), "steel", "metal")
        p.add(cylinder(0.14, 0.05, (s * 0.66, -2.20, 0.84), 12, (HALF, 0, 0)), "yellow", "glow", flat=True)
        p.add(box((0.08, 0.18, 0.22), (s * 1.06, -1.42, 1.38), 0.02), trim)
        for y in (-1.45, 1.55):
            p.add(cylinder(0.40, 0.26, (s * 0.97 - 0.13, y, 0.40), 16, (0, HALF, 0), 0.05), "black")
            p.add(cylinder(0.20, 0.28, (s * 0.97 - 0.14, y, 0.40), 10, (0, HALF, 0), 0.02), "steel", "metal")
        p.add(box((0.10, 0.04, 0.24), (s * 0.95, 2.30, 0.92), 0.01), "red", "glow", flat=True)
    p.add(box((1.98, 0.14, 0.18), (0, -2.24, 0.50), 0.03), "steel", "metal")
    p.add(box((1.98, 0.14, 0.14), (0, 2.32, 0.48), 0.03), "steel", "metal")
    for i in range(4):
        p.add(box((0.80, 0.03, 0.03), (0, -2.225, 0.68 + 0.075 * i), 0), "steel", "metal")
    parts = [p]
    for s, side in ((1, "left"), (-1, "right")):  # sürücüye göre sol +X'tedir
        d = Part(f"van_door_{side}", (s * 0.90, 2.30, 0.60))
        d.add(box((0.885, 0.06, 1.56), (s * 0.4525, 2.30, 1.39), 0.02), body)
        d.add(box((0.50, 0.07, 0.42), (s * 0.45, 2.30, 1.82), 0.02), "glass", "gem")
        d.add(box((0.05, 0.05, 0.24), (s * 0.09, 2.345, 1.30), 0.01), "steel", "metal")
        parts.append(d)
    return parts


CATALOG = {
    "loot": {
        "goblet_gold": goblet_gold, "crown": crown, "scepter": scepter,
        "gem_ruby": lambda: gem("gem_ruby", "red"), "gem_sapphire": lambda: gem("gem_sapphire", "blue"),
        "gem_emerald": lambda: gem("gem_emerald", "green"), "necklace": necklace, "ring_box": ring_box,
        "candelabra_silver": candelabra_silver, "vase_porcelain": vase_porcelain, "vase_tall": vase_tall,
        "teapot_silver": teapot_silver, "tray_silver": tray_silver, "hand_mirror": hand_mirror,
        "jewel_egg": jewel_egg, "globe": globe, "mantel_clock": mantel_clock, "bust_marble": bust_marble,
        "helmet_knight": helmet_knight, "sword_jeweled": sword_jeweled,
        "painting_landscape": painting_landscape, "painting_portrait": painting_portrait,
        "painting_cat": painting_cat, "statue_golden_cat": statue_golden_cat,
        "grandfather_clock": grandfather_clock,
    },
    "hide_spots": {
        "hide_wardrobe": hide_wardrobe, "hide_chest": hide_chest, "hide_bed": hide_bed,
        "hide_curtain": hide_curtain,
    },
    "furniture": {
        "bookcase_tall": bookcase_tall, "pedestal": pedestal, "fireplace": fireplace,
        "kitchen_counter": kitchen_counter, "kitchen_stove": kitchen_stove, "armor_stand": armor_stand,
    },
    "structure": {
        "dungeon_cell_door": dungeon_cell_door, "wall_crawl": wall_crawl, "wall_gap": wall_gap,
        "ceiling_wood_large": ceiling_wood_large, "floor_grass_large": floor_grass_large,
        "hedge": hedge, "well": well, "tree": tree,
        "stairs_2m": lambda: stairs("stairs_2m", 10),
        "stairs_4m": lambda: stairs("stairs_4m", 20),
        "stairs_rail_2m": lambda: stairs_rail("stairs_rail_2m", 10),
        "stairs_rail_4m": lambda: stairs_rail("stairs_rail_4m", 20),
    },
    "vehicles": {"getaway_van": getaway_van},
    "props": {
        "chandelier": chandelier, "chandelier_long": lambda: chandelier("chandelier_long", 4.0), "milk_bottle": milk_bottle,
        "cat_bowl_empty": lambda: cat_bowl(False), "cat_bowl_milk": lambda: cat_bowl(True), "lantern": lantern, "loot_sack": loot_sack,
        "cooking_pot": cooking_pot, "frying_pan": frying_pan, "cheese": cheese,
    },
}
