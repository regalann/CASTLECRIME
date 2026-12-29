"""Oyuncak, Simyacı ve Ejderha şatoları: düzenekler ve süsler."""
import random
from math import cos, pi, sin

from castle_kit import HALF, HIGH, disc, grip, kaykit_part, quadrant_ball
from shapes import Part, ball, box, cylinder, lathe, ring, slab, tube

# Rakamlar oyuncak bloklarına yakışsın diye 3 x 5 kareden yapılır
DIGITS = {"0": "75557", "1": "26227", "2": "71747", "5": "74717", ".": "00002"}


def digit_text(p, text, at, size, color, depth=0.03):
    """Yüzü -Y'ye bakan bloklu rakamlar; at, yazının ortasıdır."""
    cell = size / 5
    width = len(text) * 4 - 1
    x0, y, z0 = at[0] - width * cell / 2, at[1], at[2] + size / 2
    for i, letter in enumerate(text):
        for row, bits in enumerate(DIGITS[letter]):
            for column in range(3):
                if int(bits) & (4 >> column):
                    p.add(box((cell * 1.02, depth, cell * 1.02), (x0 + (i * 4 + column + 0.5) * cell, y, z0 - (row + 0.5) * cell), 0), color, flat=True)


# --- 8. şato: Oyuncak Şatosu ---

def music_box():
    """Askerlerin müzik kutusu. crank x ekseninde döner, topuzu HIGH'tan geçer; dancer kendi ekseninde döner."""
    p = Part("music_box")
    p.add(box((1.70, 1.10, 0.14), (0, 0, 0.07), 0.03), "purple")
    p.add(box((1.50, 0.92, 1.20), (0, 0, 0.74), 0.04), "pink")
    p.add(box((1.66, 1.06, 0.12), (0, 0, 1.39), 0.03), "purple")
    for s in (1, -1):
        for t in (1, -1):
            p.add(lathe([(0.075, 0.14), (0.06, 0.25), (0.06, 1.2), (0.08, 1.33)], 8, (s * 0.74, t * 0.45, 0)), "gold", "metal")
            p.add(ball(0.09, (s * 0.74, t * 0.45, 0.0), 8, 5), "gold", "metal")
    window = [(sin(2 * pi * i / 16) * 0.42, cos(2 * pi * i / 16) * 0.40) for i in range(16)]
    p.add(slab(window, 0.03, (0, -0.455, 0.74)), "black", flat=True)
    p.add(ring(0.42, 0.035, (0, -0.47, 0.74), 18, (HALF, 0, 0)), "gold", "metal")
    p.add(cylinder(0.17, 0.62, (-0.31, -0.48, 0.70), 14, (0, HALF, 0)), "gold", "metal")  # iğneli silindir
    rng = random.Random(6)
    for _ in range(26):
        a = rng.uniform(pi * 0.9, pi * 2.1)
        p.add(ball(0.013, (rng.uniform(-0.28, 0.28), -0.48 + sin(a) * 0.168, 0.70 + cos(a) * 0.168), 5, 4), "red")
    for i in range(9):
        p.add(box((0.05, 0.03, 0.17), (-0.26 + 0.065 * i, -0.50, 0.96 - 0.006 * i), 0.004), "silver", "metal")
    p.add(box((1.50, 0.06, 1.15), (0, 0.46, 1.98), 0.03), "pink")  # açık kapak ve aynası
    p.add(box((1.26, 0.03, 0.92), (0, 0.425, 1.98), 0.01), "glass", "gem")
    p.add(cylinder(0.36, 0.05, (0, -0.08, 1.45), 18, bevel=0.012), "white")
    # Kol: kutunun yanındaki direkten çıkar
    x = 0.98
    p.add(box((0.34, 0.24, 2.22), (x, 0, 1.11), 0.03), "purple")
    p.add(cylinder(0.13, 0.42, (x - 0.21, 0, 2.20), 12, (0, HALF, 0), 0.02), "gold", "metal")
    crank = Part("crank", (x + 0.24, 0, 2.20))
    crank.add(cylinder(0.04, 0.10, (x + 0.20, 0, 2.20), 8, (0, HALF, 0)), "iron", "metal")
    crank.add(box((0.05, 0.07, 0.42), (x + 0.28, 0, 2.375), 0.015), "iron", "metal")
    crank.add(cylinder(0.025, 0.16, (x + 0.28, 0, HIGH), 7, (0, HALF, 0)), "iron", "metal")
    grip(crank, (x + 0.44, 0, HIGH), 1.15)
    d = Part("dancer", (0, -0.08, 1.50))  # tek ayak üstünde balerin: hırsız maskeli
    d.add(tube([(0, -0.08, 1.50), (0.01, -0.08, 1.70), (0, -0.08, 1.88)], [0.018, 0.024, 0.034], 7), "white")
    d.add(tube([(0, -0.08, 1.86), (0.10, -0.08, 1.74), (0.02, -0.08, 1.70)], [0.032, 0.026, 0.014], 7), "white")
    d.add(lathe([(0.24, 1.86), (0.25, 1.875), (0.05, 1.92), (0.055, 1.98), (0.075, 2.06), (0.03, 2.10)], 14, (0, -0.08, 0)), "teal")
    d.add(ball(0.085, (0, -0.08, 2.18), 10, 7), "skin")
    d.add(box((0.155, 0.10, 0.04), (0, -0.125, 2.195), 0.012), "black")
    for s in (1, -1):
        d.add(ball((0.016, 0.01, 0.018), (s * 0.034, -0.176, 2.195), 6, 4), "white", flat=True)
        d.add(tube([(s * 0.06, -0.08, 2.05), (s * 0.17, -0.09, 2.14), (s * 0.05, -0.09, 2.34)], [0.018, 0.016, 0.012], 6), "skin")
    d.add(ball((0.09, 0.085, 0.06), (0, -0.07, 2.235), 10, 5), "wood_dark")
    d.add(ball(0.04, (0, -0.06, 2.30), 8, 5), "wood_dark")
    return [p, crank, d]


GATE_HALF, GATE_TOP = 0.80, 2.90


def height_gate():
    """Boy ölçer kapı. height_bar'ın y konumu istenen boya ayarlanır; gate_left ve gate_right menteşesinde döner."""
    p = kaykit_part("wall_doorway", "wall_doorway", "height_gate")
    for s in (1, -1):
        p.add(box((0.17, 0.70, 3.02), (s * 0.875, 0, 1.51), 0.02), "yellow")
        for i in range(6):  # şekerleme çubuğu şeritleri
            p.add(box((0.19, 0.72, 0.14), (s * 0.875, 0, 0.25 + 0.5 * i), 0.02, (0, s * 0.35, 0)), "red")
    p.add(box((1.60, 0.70, 0.14), (0, 0, 2.97), 0.02), "yellow")
    # Kapının iki yanındaki cetveller
    for s in (1, -1):
        x = s * 1.36
        p.add(box((0.50, 0.08, 3.00), (x, -0.36, 1.52), 0.02), "white")
        p.add(box((0.07, 0.10, 3.02), (x + s * 0.25, -0.36, 1.52), 0.01), "blue")
        for i in range(1, 30):
            long = 0.26 if i % 5 == 0 else 0.13
            p.add(box((long, 0.02, 0.02 if i % 5 else 0.034), (x - s * (0.25 - long / 2), -0.405, i * 0.10), 0), "red" if i % 5 == 0 else "black", flat=True)
        for i, text in ((10, "1.0"), (15, "1.5"), (20, "2.0"), (25, "2.5")):
            digit_text(p, text, (x + s * 0.05, -0.405, i * 0.10 + 0.115), 0.13, "blue_dark", 0.02)
    p.add(slab([(-0.95, 0), (0.95, 0), (0.95, 0.42), (0.55, 0.50), (0, 0.62), (-0.55, 0.50), (-0.95, 0.42)], 0.12, (0, -0.52, 3.12)), "blue")
    p.add(slab([(-0.86, 0.07), (0.86, 0.07), (0.86, 0.36), (-0.86, 0.36)], 0.14, (0, -0.52, 3.12)), "white")  # yazı alanı: kod yazar
    bar = Part("height_bar", (0, -0.44, 0.0))  # başlangıç noktası yerde: y = istenen boy
    bar.add(box((3.30, 0.06, 0.05), (0, -0.46, 0.025), 0.01), "red")
    for s in (1, -1):
        bar.add(slab([(0, 0), (s * 0.20, 0.13), (s * 0.20, -0.13)][::s], 0.10, (s * 1.62, -0.46, 0.0)), "red")
    bar.add(ball((0.16, 0.08, 0.14), (0, -0.46, 0.09), 10, 6), "yellow")  # çubuğun üstünde bekçi yüz
    for s in (1, -1):
        bar.add(ball((0.03, 0.02, 0.036), (s * 0.055, -0.53, 0.12), 7, 5), "black", flat=True)
    parts = [p, bar]
    for s, side in ((1, "right"), (-1, "left")):  # bakana göre
        g = Part(f"gate_{side}", (s * 0.79, 0, 0.0))
        w = 0.785
        for i in range(4):
            x = s * (0.79 - w * (i + 0.5) / 4)
            g.add(box((w / 4 - 0.02, 0.07, GATE_TOP - 0.06), (x, 0, GATE_TOP / 2 + 0.01), 0.015), ("blue", "green", "yellow", "red")[i if s > 0 else 3 - i])
        for z in (0.45, 1.45, 2.45):
            g.add(box((w - 0.03, 0.10, 0.12), (s * (0.79 - w / 2), 0, z), 0.02), "white")
        g.add(ball((0.055, 0.12, 0.055), (s * 0.10, 0, 1.15), 9, 6), "gold", "metal")
        parts.append(g)
    return parts


def height_ruler():
    """Duvara asılan zürafalı boy cetveli; başlangıç noktası duvarın dibinde yerdedir."""
    p = Part("height_ruler")
    p.add(box((0.36, 0.04, 2.70), (0, -0.02, 1.35), 0.012), "yellow")
    for i in range(1, 27):
        long = 0.18 if i % 5 == 0 else 0.09
        p.add(box((long, 0.014, 0.016 if i % 5 else 0.03), (0.18 - long / 2, -0.044, i * 0.10), 0), "black", flat=True)
    for i, text in ((10, "1.0"), (15, "1.5"), (20, "2.0"), (25, "2.5")):
        digit_text(p, text, (-0.045, -0.048, i * 0.10 + 0.04), 0.10, "red", 0.014)
    rng = random.Random(3)
    for i in range(9):
        p.add(slab([(cos(a) * 0.05, sin(a) * 0.045) for a in (0.2, 1.2, 2.3, 3.4, 4.4, 5.4)], 0.014, (rng.uniform(-0.12, -0.04), -0.044, 0.22 + 0.28 * i)), "orange", flat=True)
    p.add(box((0.26, 0.20, 0.17), (0, -0.10, 2.80), 0.05), "yellow")
    p.add(box((0.17, 0.12, 0.11), (0, -0.23, 2.765), 0.04), "cream")
    for s in (1, -1):
        p.add(ball((0.034, 0.022, 0.04), (s * 0.065, -0.20, 2.84), 8, 5), "white", flat=True)
        p.add(ball((0.013, 0.01, 0.018), (s * 0.062, -0.22, 2.84), 6, 4), "black", flat=True)
        p.add(cylinder(0.014, 0.10, (s * 0.05, -0.08, 2.87), 6), "orange")
        p.add(ball(0.027, (s * 0.05, -0.08, 2.98), 7, 5), "wood_dark")
        p.add(ball((0.07, 0.02, 0.035), (s * 0.17, -0.07, 2.85), 7, 5, (0, s * -0.3, 0)), "yellow")
    return [p]


def toy_block(name, color, symbol):
    """60 cm'lik ahşap küp; oyuncular üstüne çıkabilir ve arkasına saklanabilir."""
    p = Part(name)
    k = 0.60
    p.add(box((k, k, k), (0, 0, k / 2), 0.035), "wood_light")
    for turn in range(4):
        a = HALF * turn
        for w, c in ((0.48, color), (0.40, "cream")):
            t = 0.612 if c == "cream" else 0.606
            p.add(box((w, 0.02, w), (sin(a) * (t / 2 - 0.004), -cos(a) * (t / 2 - 0.004), k / 2), 0, (0, 0, a)), c, flat=True)
        at = (sin(a) * 0.306, -cos(a) * 0.306, k / 2)
        if symbol == "star":
            out = [(sin(pi * i / 5) * (0.16 if i % 2 == 0 else 0.07), cos(pi * i / 5) * (0.16 if i % 2 == 0 else 0.07)) for i in range(10)]
        elif symbol == "crown":
            out = [(-0.14, -0.11), (0.14, -0.11), (0.16, 0.10), (0.07, 0.0), (0, 0.13), (-0.07, 0.0), (-0.16, 0.10)]
        else:
            out = [(0, -0.15), (0.14, 0.01), (0.15, 0.09), (0.09, 0.14), (0, 0.08), (-0.09, 0.14), (-0.15, 0.09), (-0.14, 0.01)]
        p.add(slab(out, 0.02, at, (0, 0, a)), color, flat=True)
    return [p]


def toy_ball():
    p = Part("toy_ball")
    for i, c in enumerate(("red", "white", "blue", "white", "yellow", "white")):
        p.add(quadrant_ball(0.35, (0, 0, 0.35), i, 6), c)
    for z in (0.02, 0.68):
        p.add(ball((0.07, 0.07, 0.022), (0, 0, z), 9, 4), "red")
    return [p]


def toy_train():
    """Raysız oyuncak tren: 1 lokomotif, 2 vagon. Vagonlar ganimet taşıyabilir."""
    p = Part("toy_train")

    def wheels(y, count):
        for s in (1, -1):
            for i in range(count):
                yy = y + (i - (count - 1) / 2) * 0.30
                p.add(cylinder(0.115, 0.06, (s * 0.25 - 0.03, yy, 0.115), 12, (0, HALF, 0), 0.012), "yellow")
                p.add(cylinder(0.04, 0.08, (s * 0.25 - 0.04, yy, 0.115), 7, (0, HALF, 0)), "red")

    p.add(box((0.42, 0.95, 0.10), (0, -0.95, 0.20), 0.02), "blue_dark")
    p.add(cylinder(0.19, 0.55, (0, -0.80, 0.45), 14, (HALF, 0, 0), 0.03), "red")
    p.add(cylinder(0.12, 0.03, (0, -1.345, 0.45), 12, (HALF, 0, 0)), "gold", "metal")
    p.add(box((0.42, 0.36, 0.55), (0, -0.62, 0.50), 0.03), "blue")
    p.add(box((0.52, 0.46, 0.06), (0, -0.62, 0.80), 0.02), "yellow")
    for s in (1, -1):
        p.add(box((0.44, 0.20, 0.20), (0, -0.62, 0.60), 0.01), "glass", "gem")
        p.add(ball((0.035, 0.02, 0.045), (s * 0.05, -1.375, 0.50), 7, 5), "black", flat=True)
    p.add(tube([(-0.06, -1.38, 0.40), (0, -1.385, 0.37), (0.06, -1.38, 0.40)], 0.012, 5), "black", flat=True)
    p.add(lathe([(0.05, 0.60), (0.05, 0.76), (0.10, 0.88), (0.06, 0.88)], 10, (0, -1.18, 0)), "yellow")
    p.add(lathe([(0.07, 0.60), (0.06, 0.68), (0, 0.72)], 9, (0, -0.93, 0)), "gold", "metal")
    wheels(-0.95, 3)
    for y, c in ((0.05, "green"), (0.95, "purple")):
        p.add(box((0.46, 0.74, 0.08), (0, y, 0.20), 0.02), "blue_dark")
        for s in (1, -1):
            p.add(box((0.04, 0.74, 0.26), (s * 0.21, y, 0.36), 0.012), c)
            p.add(box((0.46, 0.04, 0.26), (0, y + s * 0.35, 0.36), 0.012), c)
        p.add(cylinder(0.022, 0.24, (0, y - 0.35, 0.20), 6, (HALF, 0, 0)), "iron", "metal")
        wheels(y, 2)
    return [p]


def rocking_horse():
    p = Part("rocking_horse")
    for s in (1, -1):
        p.add(tube([(s * 0.22, sin(a) * 0.95, 0.99 - cos(a) * 0.95) for a in (-0.72, -0.36, 0, 0.36, 0.72)], 0.04, 6), "red")
        for y, t in ((-0.33, -0.40), (0.33, 0.42)):
            p.add(tube([(s * 0.12, y, 0.72), (s * 0.21, t, 0.12)], [0.075, 0.05], 7), "white")
    for y in (-0.42, 0.44):
        p.add(cylinder(0.025, 0.44, (-0.22, y, 0.13), 6, (0, HALF, 0)), "red_dark")
    p.add(tube([(0, 0.46, 0.80), (0, 0.32, 0.79), (0, 0, 0.75), (0, -0.30, 0.80), (0, -0.44, 0.88)], [0.08, 0.19, 0.18, 0.20, 0.12], 11), "white")
    p.add(tube([(0, -0.34, 0.86), (0, -0.50, 1.10), (0, -0.56, 1.28)], [0.16, 0.115, 0.10], 9), "white")
    p.add(tube([(0, -0.48, 1.32), (0, -0.66, 1.25), (0, -0.80, 1.17)], [0.115, 0.095, 0.07], 9), "white")
    p.add(ball((0.075, 0.05, 0.06), (0, -0.82, 1.165), 8, 5), "pink")
    for s in (1, -1):
        p.add(ball((0.02, 0.03, 0.035), (s * 0.098, -0.60, 1.32), 7, 5), "black", flat=True)
        p.add(lathe([(0.035, 0), (0, 0.10)], 5, (s * 0.06, -0.47, 1.40)), "white")
    for i in range(6):
        p.add(box((0.06, 0.13, 0.13), (0, -0.30 - 0.035 * i, 0.98 + 0.085 * i), 0.03, (0.4, 0, 0)), "orange_dark")
    p.add(tube([(0, 0.46, 0.86), (0, 0.62, 0.84), (0, 0.68, 0.62), (0, 0.63, 0.45)], [0.05, 0.07, 0.06, 0.012], 7), "orange_dark")
    p.add(box((0.34, 0.34, 0.07), (0, 0.02, 0.92), 0.03), "blue")
    p.add(box((0.30, 0.08, 0.13), (0, 0.17, 0.98), 0.03), "blue")
    p.add(cylinder(0.02, 0.42, (-0.21, -0.47, 1.12), 6, (0, HALF, 0)), "red")
    return [p]


def toy_trumpet():
    """Kurmalı askerin borusu; LeftHand ya da RightHand kemiğine bağlanır, ağızlığı +Z'dedir."""
    p = Part("toy_trumpet")
    p.add(lathe([(0.018, 0), (0.012, 0.02), (0.014, 0.30), (0.030, 0.40), (0.085, 0.50), (0.075, 0.50), (0.02, 0.41)], 11, (0, 0.20, 0), (HALF, 0, 0)), "gold", "metal")
    p.add(tube([(0, 0.05, 0), (0, 0.03, -0.055), (0, -0.09, -0.055), (0, -0.11, 0)], 0.011, 6), "gold", "metal")
    p.add(box((0.008, 0.17, 0.12), (0, -0.03, -0.12), 0.002), "red")
    return [p]


# --- 9. şato: Simyacı Şatosu ---

def vent_lever():
    """Sisi çeken havalandırma. lever aşağı çekilir (topuzu HIGH'ta), fan döner. Arkası duvara dayanır."""
    p = Part("vent_lever")
    p.add(box((1.30, 0.16, 1.30), (0, -0.08, 0.95), 0.03), "stone_dark")
    p.add(disc(0.56, 0.05, (0, -0.15, 0.95), 24, 0.01), "black", flat=True)
    p.add(ring(0.56, 0.055, (0, -0.19, 0.95), 24, (HALF, 0, 0)), "bronze", "metal")
    for i in range(3):
        p.add(cylinder(0.014, 1.10, (-0.55, -0.24, 0.65 + 0.30 * i), 5, (0, HALF, 0)), "iron", "metal")
    for s in (1, -1):
        for t in (1, -1):
            p.add(ball(0.04, (s * 0.56, -0.16, 0.95 + t * 0.56), 7, 5), "gold", "metal")
    p.add(tube([(0, -0.12, 1.55), (0, -0.12, 2.0), (0.0, -0.12, 2.30)], 0.085, 9), "bronze", "metal")
    p.add(tube([(-0.40, -0.12, 1.55), (-0.40, -0.12, 2.75), (-0.40, -0.12, 3.35), (-0.15, -0.12, 3.60), (0.30, -0.12, 3.60)], 0.13, 10), "bronze", "metal")
    for z in (1.70, 2.6, 3.2):
        p.add(ring(0.14, 0.03, (-0.40, -0.12, z), 12), "gold_dark", "metal")
    p.add(box((0.30, 0.16, 0.44), (0, -0.10, 2.42), 0.02), "iron", "metal")
    p.add(box((0.06, 0.03, 0.34), (0, -0.185, 2.42), 0), "black", flat=True)
    p.add(disc(0.12, 0.05, (0.42, -0.10, 2.05), 14, 0.01), "white")
    p.add(ring(0.12, 0.02, (0.42, -0.15, 2.05), 14, (HALF, 0, 0)), "gold", "metal")
    p.add(box((0.012, 0.012, 0.10), (0.40, -0.165, 2.08), 0, (0, -0.5, 0)), "red", flat=True)
    p.add(tube([(0.42, -0.08, 1.93), (0.42, -0.08, 1.60)], 0.03, 6), "bronze", "metal")
    fan = Part("fan", (0, -0.20, 0.95))
    for i in range(5):
        a = 2 * pi * i / 5
        blade = [(-0.05, 0.08), (0.05, 0.08), (0.17, 0.30), (0.14, 0.49), (-0.10, 0.49), (-0.13, 0.30)]
        fan.add(slab(blade, 0.02, (0, -0.20, 0.95), (0, a, 0)), "teal", "metal")
    fan.add(disc(0.10, 0.07, (0, -0.165, 0.95), 12, 0.02), "gold", "metal")
    lever = Part("lever", (0, -0.17, 2.30))
    lever.add(tube([(0, -0.17, 2.30), (0, -0.30, HIGH)], 0.024, 6), "steel", "metal")
    grip(lever, (0, -0.31, HIGH + 0.02), 1.1)
    return [p, fan, lever]


def cauldron():
    """Köpüren kazan. brew sıvının yüzeyidir; rengi ve kabarcığı görseller masası oynatır."""
    p = Part("cauldron")
    p.add(lathe([(0.10, 0.16), (0.40, 0.22), (0.62, 0.45), (0.66, 0.72), (0.56, 0.95), (0.62, 1.03), (0.56, 1.03), (0.50, 0.95), (0.50, 0.80)], 16), "charcoal", "metal")
    p.add(ring(0.60, 0.045, (0, 0, 1.02), 18), "iron", "metal")
    for i in range(3):
        a = 2 * pi * i / 3 + HALF
        p.add(tube([(cos(a) * 0.40, sin(a) * 0.40, 0.32), (cos(a) * 0.52, sin(a) * 0.52, 0.0)], [0.075, 0.05], 7), "charcoal", "metal")
        p.add(tube([(cos(a + 0.6) * 0.42, sin(a + 0.6) * 0.42, 0.05), (cos(a - 2.4) * 0.30, sin(a - 2.4) * 0.30, 0.09)], 0.06, 7), "wood_dark")
    for i in range(5):
        a = 2 * pi * i / 5
        p.add(lathe([(0.0, 0.05), (0.07, 0.10), (0, 0.28)], 6, (cos(a) * 0.16, sin(a) * 0.16, 0)), "orange", "glow", flat=True)
    for s in (1, -1):
        p.add(ring(0.10, 0.022, (s * 0.69, 0, 0.78), 10, (HALF, 0, 0)), "iron", "metal")
    p.add(tube([(0.15, 0.10, 0.80), (0.50, 0.30, 1.45)], 0.022, 6), "wood_light")
    brew = Part("brew", (0, 0, 0.94))
    brew.add(cylinder(0.53, 0.02, (0, 0, 0.93), 16), "green", "glow", flat=True)
    rng = random.Random(1)
    for _ in range(9):
        a, r = rng.uniform(0, 2 * pi), rng.uniform(0, 0.40)
        k = rng.uniform(0.04, 0.10)
        brew.add(ball((k, k, k * 0.8), (cos(a) * r, sin(a) * r, 0.95), 8, 5), "green", "glow", flat=True)
    return [p, brew]


def potion(name, shape, color):
    p = Part(name)
    if shape == "round":
        p.add(lathe([(0.045, 0), (0.085, 0.03), (0.095, 0.085), (0.07, 0.14), (0.028, 0.17), (0.028, 0.23), (0.038, 0.24)], 12), color, "gem")
        top = 0.24
    elif shape == "tall":
        p.add(lathe([(0.06, 0), (0.065, 0.02), (0.065, 0.18), (0.025, 0.24), (0.025, 0.30), (0.035, 0.31)], 10), color, "gem")
        top = 0.31
    else:
        p.add(lathe([(0.10, 0), (0.105, 0.015), (0.03, 0.17), (0.028, 0.22), (0.038, 0.23)], 12), color, "gem")
        top = 0.23
    p.add(cylinder(0.026, 0.045, (0, 0, top - 0.01), 8), "wood_light")
    p.add(box((0.075, 0.02, 0.05), (0, -0.088 if shape != "tall" else -0.062, 0.07), 0.004, (0.0 if shape != "cone" else -0.4, 0, 0)), "cream")
    return [p]


def alembic():
    """Damıtma düzeneği: masa üstü simya takımı."""
    p = Part("alembic")
    p.add(box((0.70, 0.30, 0.03), (0, 0, 0.015), 0.006), "wood_dark")
    p.add(lathe([(0.03, 0.15), (0.095, 0.19), (0.10, 0.26), (0.03, 0.34), (0.03, 0.42), (0.055, 0.46), (0, 0.50)], 12, (-0.18, 0, 0)), "purple", "gem")
    p.add(tube([(-0.16, 0, 0.45), (0.0, 0, 0.43), (0.14, 0, 0.27), (0.19, 0, 0.20)], [0.03, 0.02, 0.014, 0.012], 7), "glass", "gem")
    p.add(lathe([(0.075, 0.03), (0.085, 0.045), (0.03, 0.15), (0.03, 0.19), (0.038, 0.20)], 11, (0.20, 0, 0)), "teal", "gem")
    p.add(lathe([(0.05, 0.03), (0.04, 0.06), (0.012, 0.075)], 9, (-0.18, 0, 0)), "bronze", "metal")
    p.add(lathe([(0, 0.07), (0.018, 0.09), (0, 0.145)], 6, (-0.18, 0, 0)), "orange", "glow", flat=True)
    for i in range(3):
        a = 2 * pi * i / 3 + HALF
        p.add(cylinder(0.007, 0.15, (-0.18 + cos(a) * 0.075, sin(a) * 0.075, 0.03), 5), "iron", "metal")
    p.add(ring(0.075, 0.008, (-0.18, 0, 0.18), 12), "iron", "metal")
    return [p]


def cloth_wet():
    """Sise karşı yüze takılan ıslak bez; Head kemiğinde ağzı örter. Başlangıç noktası arkasının ortasıdır."""
    p = Part("cloth_wet", smooth=60)
    p.add(tube([(sin(a) * 0.205, -cos(a) * 0.195 + 0.0, 0) for a in (-1.9, -1.3, -0.7, 0, 0.7, 1.3, 1.9)], [0.03, 0.05, 0.075, 0.085, 0.075, 0.05, 0.03], 8, 0.3), "blue")
    p.add(slab([(-0.12, 0), (0.12, 0), (0.04, -0.15), (-0.04, -0.15)], 0.03, (0, -0.20, -0.04), (-0.08, 0, 0)), "blue")
    for x, z in ((-0.06, -0.22), (0.05, -0.25), (0.0, -0.31)):
        p.add(lathe([(0, -0.02), (0.016, 0), (0, 0.045)], 6, (x, -0.20, z)), "glass", "gem", flat=True)
    return [p]


def cloth_bucket():
    """Islak bezlerin alındığı kova."""
    p = Part("cloth_bucket")
    p.add(lathe([(0.19, 0), (0.24, 0.32), (0.225, 0.32), (0.21, 0.26), (0, 0.26)], 12), "wood_light")
    for z, r in ((0.06, 0.203), (0.26, 0.234)):
        p.add(ring(r, 0.012, (0, 0, z), 14), "iron", "metal")
    p.add(cylinder(0.213, 0.01, (0, 0, 0.268), 12), "blue", "gem", flat=True)
    for x, y, a in ((0.20, -0.06, 0.2), (-0.17, -0.13, 1.1), (-0.05, 0.21, -1.4)):
        p.add(box((0.13, 0.03, 0.17), (x * 1.13, y * 1.13, 0.26), 0.012, (0, 0, a + HALF)), "blue")
        p.add(box((0.13, 0.09, 0.03), (x * 0.95, y * 0.95, 0.332), 0.012, (0, 0, a + HALF)), "blue")
    return [p]


# --- 10. şato: Ejderha Şatosu ---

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


def gold_pile(name, radius, height, count, seed):
    """Altın yığını; içinden kadeh, taç ve mücevher çıkar."""
    p = Part(name, smooth=50)
    rng = random.Random(seed)
    profile = [(radius, -0.02), (radius * 0.80, height * 0.22), (radius * 0.52, height * 0.60), (radius * 0.24, height * 0.92), (0, height)]
    p.add(lathe(profile, 14), "gold_dark", "metal", shade=(-height * 0.3, height))

    def surface(r):
        for (r1, z1), (r0, z0) in zip(profile, profile[1:]):
            if r >= r0:
                return z0 + (z1 - z0) * (r - r0) / max(r1 - r0, 1e-6)
        return height

    def place():
        a, r = rng.uniform(0, 2 * pi), radius * 0.98 * rng.random() ** 0.55
        return cos(a) * r, sin(a) * r, max(surface(r), 0.0) + 0.005, 0.55
    coins(p, rng, count, place, 0.085)
    for i in range(count // 16):
        a, r = rng.uniform(0, 2 * pi), radius * rng.uniform(0.2, 0.85)
        at = (cos(a) * r, sin(a) * r, surface(r))
        k = i % 4
        if k == 3:
            p.add(lathe([(0.04, 0), (0.015, 0.03), (0.015, 0.09), (0.06, 0.14), (0.065, 0.22), (0.05, 0.22), (0, 0.13)], 9, at, (rng.uniform(-0.7, 0.7), rng.uniform(-0.7, 0.7), 0)), "silver", "metal")
        else:
            p.add(lathe([(0, 0), (0.075, 0.055), (0.05, 0.095), (0, 0.095)], 6, at, (rng.uniform(-0.6, 0.6), 0, a)), ("red", "blue", "green")[k], "gem")
    return [p]


def dragon_arch():
    """Ejderha salonunun girişindeki taş ejder başlı kemer: 2,2 m geniş, 3,1 m yüksek geçit."""
    p = Part("dragon_arch", smooth=30)
    for s in (1, -1):
        for i in range(5):
            p.add(box((0.55 - 0.02 * (i % 2), 0.70 - 0.03 * (i % 2), 0.60), (s * 1.38, 0, 0.31 + 0.61 * i), 0.04), "stone_dark" if i % 2 else "stone", shade=(-1, 3.6))
        p.add(lathe([(0.10, 0), (0, 0.55)], 6, (s * 0.75, -0.28, 3.18), (pi, 0, 0)), "white")
        p.add(lathe([(0.075, 0), (0, 0.34)], 6, (s * 0.42, -0.36, 3.18), (pi, 0, 0)), "white")
        p.add(tube([(s * 0.75, 0.0, 3.80), (s * 1.15, 0.05, 4.10), (s * 1.62, 0.05, 4.12), (s * 1.92, 0.0, 4.42)], [0.20, 0.16, 0.10, 0.015], 8), "stone_dark")
        p.add(ball((0.20, 0.10, 0.12), (s * 0.52, -0.42, 3.66), 9, 5, (0, s * -0.35, 0)), "red", "glow", flat=True)
        p.add(box((0.52, 0.16, 0.12), (s * 0.55, -0.42, 3.83), 0.03, (0, s * -0.40, 0)), "stone_dark")
        p.add(ball((0.09, 0.08, 0.07), (s * 0.18, -0.66, 3.42), 8, 5), "stone_dark")
    p.add(box((3.30, 0.72, 0.62), (0, 0, 3.42), 0.08), "stone")
    p.add(box((1.75, 0.72, 0.66), (0, -0.10, 3.66), 0.16, taper=0.75), "stone")
    p.add(box((0.80, 0.55, 0.34), (0, -0.40, 3.34), 0.11, taper=0.85), "stone")
    return [p]


CATALOG = {
    "obstacles": {
        "music_box": music_box, "height_gate": height_gate, "vent_lever": vent_lever, "floor_gold_large": floor_gold_large,
    },
    "decor": {
        "height_ruler": height_ruler, "toy_block_star": lambda: toy_block("toy_block_star", "red", "star"),
        "toy_block_crown": lambda: toy_block("toy_block_crown", "blue", "crown"),
        "toy_block_heart": lambda: toy_block("toy_block_heart", "green", "heart"),
        "toy_ball": toy_ball, "toy_train": toy_train, "rocking_horse": rocking_horse,
        "cauldron": cauldron, "alembic": alembic, "dragon_arch": dragon_arch,
        "gold_pile_small": lambda: gold_pile("gold_pile_small", 0.75, 0.40, 60, 21),
        "gold_pile_large": lambda: gold_pile("gold_pile_large", 2.0, 1.15, 210, 22),
    },
    "props": {
        "toy_trumpet": toy_trumpet, "cloth_wet": cloth_wet, "cloth_bucket": cloth_bucket,
        "potion_red": lambda: potion("potion_red", "round", "red"),
        "potion_green": lambda: potion("potion_green", "cone", "green"),
        "potion_purple": lambda: potion("potion_purple", "tall", "purple"),
    },
}
