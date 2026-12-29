"""Şatoların canlıları: kaz, guguk kuşu ve ötekiler.

İskelet düzeni bütün canlılarda aynıdır: Hips, Chest, Neck1.., Head; kuşlarda Beak alt gagadır.
Kemiğin Y ekseni kemik boyuncadır, köşe başına en çok dört ağırlık vardır.
"""
from math import cos, pi, sin

from characters import face, human_bones, limbs, spread
from props import _v, hide_chest
from shapes import Part, ball, box, chain, cylinder, lathe, ring, skeleton, slab, tube

HALF = pi / 2
SIDES = (("Left", 1), ("Right", -1))


def mirror(v, s):
    return v[0] * s, v[1], v[2]


def _scaled(v, factor):
    return tuple(c * factor for c in v)


def eyes(p, at, white, pupil, weight="Head", look=(0, 0)):
    """Her göz tek parça beyaz elips ve gözbebeğidir; göz kapağını animasyon ekler."""
    x, y, z = at
    for s in (1, -1):
        p.add(ball(white, (s * x, y, z), 10, 6), "white", weight=weight, flat=True)
        p.add(ball(pupil, (s * (x + look[0]), y - white[1] * 0.85, z + look[1]), 8, 5), "black", weight=weight, flat=True)


def feathered(p, s, at, outline, thick, color, weight, tilt=0.0):
    """Gövdenin yanına yatık kanat katı. outline: (arkaya, yukarı) noktaları."""
    x, y, z = at
    points = outline if s > 0 else outline[::-1]
    p.add(slab(points, thick, (s * x, y, z), (0, s * tilt, HALF)), color, weight=weight)


# --- Kaz ---

def goose(captain=False):
    """1,02 m boyunda nöbetçi kaz. captain: miğferli elebaşı."""
    bones = {
        "Hips": ((0, 0.12, 0.42), (0, -0.05, 0.44), None),
        "Chest": ((0, -0.05, 0.44), (0, -0.22, 0.54), "Hips"),
        "Neck1": ((0, -0.22, 0.54), (0, -0.275, 0.66), "Chest"),
        "Neck2": ((0, -0.275, 0.66), (0, -0.265, 0.78), "Neck1"),
        "Neck3": ((0, -0.265, 0.78), (0, -0.26, 0.89), "Neck2"),
        "Head": ((0, -0.26, 0.89), (0, -0.26, 1.02), "Neck3"),
        "Beak": ((0, -0.32, 0.915), (0, -0.47, 0.895), "Head"),
        "Tail": ((0, 0.30, 0.47), (0, 0.47, 0.57), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.14, -0.13, 0.52), s), mirror((0.21, 0.10, 0.48), s), "Chest"),
            side + "WingTip": (mirror((0.21, 0.10, 0.48), s), mirror((0.15, 0.38, 0.50), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.095, 0.03, 0.36), s), mirror((0.105, 0.05, 0.20), s), "Hips"),
            side + "LowerLeg": (mirror((0.105, 0.05, 0.20), s), mirror((0.105, 0.02, 0.045), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.105, 0.02, 0.045), s), mirror((0.105, -0.13, 0.02), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    neck = spread(2, [(0.55, "Chest"), (0.62, "Neck1"), (0.73, "Neck2"), (0.85, "Neck3")])
    trunk = spread(1, [(-0.16, "Chest"), (0.04, "Hips"), (0.27, "Hips"), (0.38, "Tail")])

    def body(v):
        return neck(v) if v.z > 0.55 and v.y < 0 else trunk(v)

    path = [((0, 0.44, 0.55), 0.035), ((0, 0.34, 0.49), 0.115), ((0, 0.18, 0.43), 0.19), ((0, -0.02, 0.415), 0.215),
            ((0, -0.17, 0.45), 0.18), ((0, -0.255, 0.55), 0.105), ((0, -0.278, 0.66), 0.066),
            ((0, -0.265, 0.78), 0.056), ((0, -0.26, 0.90), 0.06)]
    p.add(tube([at for at, _ in path], [r for _, r in path], 12), "white", weight=body, shade=(0.0, 0.75))
    for k in (-1, 0, 1):
        p.add(box((0.075, 0.20, 0.025), (k * 0.05, 0.46, 0.565 - abs(k) * 0.012), 0.01, (0.55, 0, -k * 0.32)),
              "white" if k else "cream", weight="Tail")
    for side, s in SIDES:
        fold = spread(1, [(0.04, side + "Wing"), (0.18, side + "WingTip")])
        feathered(p, s, (0.200, 0, 0.45), [(-0.17, 0.03), (-0.13, 0.11), (-0.02, 0.13), (0.16, 0.12), (0.40, 0.09), (0.30, 0.02),
                                           (0.33, -0.01), (0.20, -0.055), (0.21, -0.085), (0.05, -0.105), (-0.10, -0.07)],
                  0.045, "white", fold, 0.12)
        feathered(p, s, (0.226, 0, 0.47), [(-0.14, 0.02), (-0.10, 0.075), (0.02, 0.09), (0.16, 0.08), (0.12, 0.03), (0.14, 0.0),
                                           (0.02, -0.04), (-0.09, -0.025)], 0.03, "cream", fold, 0.12)
        x = 0.105
        leg = chain(2, [(0, side + "Foot"), (0.055, side + "LowerLeg"), (0.20, side + "UpperLeg")], 0.02)
        p.add(tube([mirror(v, s) for v in ((x, 0.02, 0.03), (x, 0.045, 0.14), (x, 0.05, 0.20), (x - 0.005, 0.04, 0.26))],
                   [0.022, 0.02, 0.026, 0.03], 7), "orange", weight=leg)
        p.add(ball((0.065, 0.075, 0.075), mirror((x - 0.01, 0.03, 0.29), s), 8, 5), "white", weight=side + "UpperLeg", shade=(0.0, 0.75))
        web = [(-0.02, -0.05), (0.02, -0.05), (0.05, 0.06), (0.085, 0.13), (0.035, 0.115), (0.0, 0.15), (-0.035, 0.115), (-0.085, 0.13), (-0.05, 0.06)]
        p.add(slab(web, 0.028, (s * x, 0.0, 0.016), (HALF, 0, 0)), "orange", weight=side + "Foot")
    # Baş
    p.add(ball((0.088, 0.105, 0.088), (0, -0.275, 0.94), 12, 7), "white", weight="Head", shade=(0.5, 1.05))
    p.add(tube([(0, -0.335, 0.95), (0, -0.40, 0.94), (0, -0.46, 0.928), (0, -0.495, 0.925)], [0.055, 0.046, 0.04, 0.018], 8, 0.55), "orange", weight="Head")
    p.add(tube([(0, -0.33, 0.918), (0, -0.40, 0.905), (0, -0.455, 0.90), (0, -0.48, 0.90)], [0.046, 0.038, 0.03, 0.012], 8, 0.4), "orange_dark", weight="Beak")
    p.add(ball((0.03, 0.03, 0.026), (0, -0.355, 0.985), 8, 5), "orange", weight="Head")
    eyes(p, (0.052, -0.342, 0.988), (0.033, 0.022, 0.038), (0.012, 0.010, 0.016), look=(-0.008, -0.004))
    if captain:
        p.add(lathe([(0.125, 0.0), (0.13, 0.012), (0.095, 0.02), (0.088, 0.05), (0.05, 0.085), (0, 0.095)], 12,
                    (0, -0.258, 1.0), (-0.12, 0, 0)), "steel", "metal", weight="Head")
        p.add(box((0.022, 0.19, 0.03), (0, -0.25, 1.085), 0.01, (-0.12, 0, 0)), "gold", "metal", weight="Head")
        p.add(tube([(0, -0.20, 1.09), (0, -0.16, 1.17), (0, -0.07, 1.21), (0, 0.02, 1.16)], [0.012, 0.03, 0.034, 0.008], 6, 0.5), "red", weight="Head")
    p.build(armature=rig)


# --- Guguk kuşu ---

def cuckoo():
    """Guguklu saatin 41 cm'lik ahşap kuşu; ayaklarının altı yayın ucuna oturur."""
    bones = {
        "Hips": ((0, 0.03, 0.13), (0, 0.0, 0.19), None),
        "Chest": ((0, 0.0, 0.19), (0, -0.02, 0.25), "Hips"),
        "Neck1": ((0, -0.02, 0.25), (0, -0.03, 0.29), "Chest"),
        "Head": ((0, -0.03, 0.29), (0, -0.03, 0.42), "Neck1"),
        "Beak": ((0, -0.12, 0.315), (0, -0.21, 0.305), "Head"),
        "Tail": ((0, 0.11, 0.17), (0, 0.26, 0.20), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.10, -0.04, 0.24), s), mirror((0.125, 0.05, 0.20), s), "Chest"),
            side + "WingTip": (mirror((0.125, 0.05, 0.20), s), mirror((0.10, 0.16, 0.17), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.045, 0.01, 0.10), s), mirror((0.045, 0.015, 0.06), s), "Hips"),
            side + "LowerLeg": (mirror((0.045, 0.015, 0.06), s), mirror((0.045, 0.01, 0.018), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.045, 0.01, 0.018), s), mirror((0.045, -0.05, 0.01), s), side + "LowerLeg"),
        }
    size = 0.8
    rig = skeleton("Skeleton", {name: (_scaled(head, size), _scaled(tail, size), up) for name, (head, tail, up) in bones.items()})
    p = Part("Body")
    trunk = spread(2, [(0.14, "Hips"), (0.21, "Chest"), (0.27, "Neck1")])
    p.add(lathe([(0, 0.06), (0.075, 0.08), (0.118, 0.14), (0.12, 0.19), (0.095, 0.25), (0.075, 0.28)], 10, squash=(1, 1.05)), "blue", weight=trunk)
    p.add(ball((0.088, 0.05, 0.085), (0, -0.088, 0.165), 10, 6), "cream", weight=trunk)
    for k in (-1, 0, 1):
        p.add(box((0.05, 0.17, 0.018), (k * 0.035, 0.185, 0.19), 0.007, (0.22, 0, -k * 0.25)), "blue_dark" if k else "blue", weight="Tail")
    for side, s in SIDES:
        fold = spread(1, [(0.02, side + "Wing"), (0.07, side + "WingTip")])
        feathered(p, s, (0.122, 0, 0.195), [(-0.07, 0.01), (-0.04, 0.055), (0.03, 0.05), (0.17, 0.0), (0.11, -0.02), (0.12, -0.04), (0.04, -0.06), (-0.04, -0.045)],
                  0.03, "blue_dark", fold, 0.1)
        leg = chain(2, [(0, side + "Foot"), (0.02, side + "LowerLeg"), (0.06, side + "UpperLeg")], 0.01)
        p.add(tube([mirror(v, s) for v in ((0.045, 0.01, 0.015), (0.045, 0.015, 0.06), (0.045, 0.01, 0.10))], 0.012, 6), "yellow", weight=leg)
        p.add(box((0.05, 0.085, 0.018), (s * 0.045, -0.015, 0.009), 0.006), "yellow", weight=side + "Foot")
    p.add(ball((0.105, 0.10, 0.10), (0, -0.03, 0.345), 12, 7), "blue", weight="Head")
    p.add(tube([(0, -0.115, 0.335), (0, -0.17, 0.325), (0, -0.225, 0.312)], [0.036, 0.024, 0.006], 8, 0.7), "yellow", weight="Head")
    p.add(tube([(0, -0.11, 0.315), (0, -0.165, 0.305), (0, -0.205, 0.30)], [0.03, 0.019, 0.005], 8, 0.55), "orange", weight="Beak")
    eyes(p, (0.048, -0.108, 0.375), (0.034, 0.022, 0.04), (0.013, 0.010, 0.018), look=(-0.006, 0))
    for k in (-1, 0, 1):  # tepelik
        p.add(tube([(k * 0.012, -0.05, 0.43), (k * 0.03, -0.045, 0.48), (k * 0.055, -0.02, 0.51)], [0.014, 0.012, 0.003], 5), "red", weight="Head")
    for s in (1, -1):  # papyon
        p.add(slab([(0, -0.012), (s * 0.05, -0.03), (s * 0.05, 0.03), (0, 0.012)][::s], 0.022, (0, -0.115, 0.262)), "red", weight="Neck1")
    p.add(ball(0.014, (0, -0.125, 0.262), 6, 4), "red_dark", weight="Neck1")
    p.scale(size).build(armature=rig)


# --- Papağan ---

def parrot():
    """62 cm'lik korsan papağanı; ayaklarının altı tüneğe oturur."""
    bones = {
        "Hips": ((0, 0.03, 0.12), (0, 0.01, 0.20), None),
        "Chest": ((0, 0.01, 0.20), (0, -0.01, 0.31), "Hips"),
        "Neck1": ((0, -0.01, 0.31), (0, -0.02, 0.37), "Chest"),
        "Head": ((0, -0.02, 0.37), (0, -0.02, 0.52), "Neck1"),
        "Beak": ((0, -0.105, 0.405), (0, -0.165, 0.375), "Head"),
        "Tail": ((0, 0.09, 0.14), (0, 0.24, -0.12), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.095, -0.01, 0.31), s), mirror((0.125, 0.05, 0.21), s), "Chest"),
            side + "WingTip": (mirror((0.125, 0.05, 0.21), s), mirror((0.08, 0.14, 0.05), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.045, -0.01, 0.11), s), mirror((0.045, -0.015, 0.06), s), "Hips"),
            side + "LowerLeg": (mirror((0.045, -0.015, 0.06), s), mirror((0.045, -0.01, 0.02), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.045, -0.01, 0.02), s), mirror((0.045, -0.06, 0.01), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    trunk = spread(2, [(0.13, "Hips"), (0.24, "Chest"), (0.34, "Neck1")])
    p.add(lathe([(0, 0.055), (0.07, 0.08), (0.112, 0.16), (0.118, 0.24), (0.10, 0.31), (0.085, 0.37)], 11), "red", weight=trunk)
    p.add(ball((0.08, 0.05, 0.10), (0, -0.075, 0.21), 10, 6), "orange", weight=trunk)
    for k, color, long in ((-1, "blue", 0.27), (1, "blue", 0.27), (0, "red", 0.35)):
        p.add(box((0.045, 0.022, long), (k * 0.032, 0.09 + long * 0.27, 0.15 - long * 0.42), 0.008, (0.55, k * 0.10, 0)), color, weight="Tail")
    for side, s in SIDES:
        fold = spread(2, [(0.12, side + "WingTip"), (0.22, side + "Wing")])
        for color, top, x, outline in (
                ("blue", 0.0, 0.112, [(-0.04, 0.03), (0.02, 0.05), (0.09, -0.02), (0.13, -0.14), (0.16, -0.27), (0.11, -0.24), (0.09, -0.27), (0.05, -0.21), (0.03, -0.23), (-0.03, -0.10)]),
                ("yellow", 0.0, 0.124, [(-0.04, 0.02), (0.02, 0.04), (0.085, -0.03), (0.10, -0.12), (0.06, -0.11), (0.04, -0.14), (-0.025, -0.08)]),
                ("red", 0.0, 0.135, [(-0.035, 0.01), (0.02, 0.03), (0.07, -0.03), (0.05, -0.07), (0.02, -0.08), (-0.025, -0.05)])):
            feathered(p, s, (x, 0.01, 0.30 + top), outline, 0.022, color, fold, 0.05)
        p.add(tube([mirror(v, s) for v in ((0.045, -0.01, 0.02), (0.045, -0.015, 0.06), (0.045, 0.0, 0.11))], 0.014, 6), "stone", weight=side + "LowerLeg")
        for k in (-1, 1):
            p.add(tube([(s * 0.045 + k * 0.012, 0.02, 0.012), (s * 0.045 + k * 0.016, -0.03, 0.016), (s * 0.045 + k * 0.02, -0.065, 0.006)], [0.012, 0.012, 0.006], 5), "stone", weight=side + "Foot")
    p.add(ball((0.105, 0.10, 0.105), (0, -0.02, 0.43), 12, 7), "red", weight="Head")
    for s in (1, -1):
        p.add(ball((0.055, 0.03, 0.06), (s * 0.05, -0.088, 0.44), 9, 5), "white", weight="Head")
    p.add(tube([(0, -0.09, 0.455), (0, -0.15, 0.455), (0, -0.19, 0.42), (0, -0.19, 0.37)], [0.034, 0.036, 0.024, 0.004], 8), "yellow", weight="Head")
    p.add(tube([(0, -0.10, 0.405), (0, -0.145, 0.392), (0, -0.165, 0.375)], [0.026, 0.022, 0.006], 7, 0.7), "charcoal", weight="Beak")
    eyes(p, (0.052, -0.112, 0.468), (0.026, 0.017, 0.029), (0.011, 0.008, 0.014), look=(-0.004, 0))
    # Korsan şapkası
    brim = [(-0.15, 0.03), (-0.10, -0.012), (0, -0.02), (0.10, -0.012), (0.15, 0.03), (0.09, 0.05), (0.05, 0.095), (0, 0.105), (-0.05, 0.095), (-0.09, 0.05)]
    p.add(slab(brim, 0.055, (0, -0.035, 0.53), (-0.1, 0, 0)), "black", weight="Head")
    p.add(ball((0.075, 0.075, 0.05), (0, -0.01, 0.525), 9, 5), "black", weight="Head")
    p.add(ball((0.022, 0.01, 0.022), (0, -0.068, 0.572), 7, 5), "white", weight="Head", flat=True)
    for t in (0.75, -0.75):
        p.add(box((0.055, 0.008, 0.010), (0, -0.066, 0.553), 0, (0, t * 0.5, 0)), "white", weight="Head", flat=True)
    p.build(armature=rig)


# --- Penguen ---

def penguin():
    """80 cm'lik, atkılı penguen."""
    bones = {
        "Hips": ((0, 0.02, 0.16), (0, 0.01, 0.30), None),
        "Chest": ((0, 0.01, 0.30), (0, 0, 0.48), "Hips"),
        "Neck1": ((0, 0, 0.48), (0, 0, 0.55), "Chest"),
        "Head": ((0, 0, 0.55), (0, 0, 0.80), "Neck1"),
        "Beak": ((0, -0.13, 0.625), (0, -0.24, 0.615), "Head"),
        "Tail": ((0, 0.17, 0.15), (0, 0.30, 0.09), "Hips"),
    }
    for side, s in SIDES:
        bones |= {
            side + "Wing": (mirror((0.19, 0, 0.46), s), mirror((0.25, 0, 0.32), s), "Chest"),
            side + "WingTip": (mirror((0.25, 0, 0.32), s), mirror((0.29, 0, 0.20), s), side + "Wing"),
            side + "UpperLeg": (mirror((0.10, 0, 0.17), s), mirror((0.10, 0, 0.10), s), "Hips"),
            side + "LowerLeg": (mirror((0.10, 0, 0.10), s), mirror((0.10, 0, 0.04), s), side + "UpperLeg"),
            side + "Foot": (mirror((0.10, 0, 0.04), s), mirror((0.11, -0.16, 0.02), s), side + "LowerLeg"),
        }
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    trunk = spread(2, [(0.18, "Hips"), (0.38, "Chest"), (0.53, "Neck1")])
    p.add(lathe([(0, 0.05), (0.15, 0.07), (0.225, 0.16), (0.235, 0.27), (0.205, 0.40), (0.165, 0.50), (0.15, 0.57)], 14), "charcoal", weight=trunk)
    p.add(ball((0.185, 0.09, 0.20), (0, -0.165, 0.27), 12, 7), "white", weight=trunk)
    p.add(slab([(-0.07, 0.0), (0.07, 0.0), (0.03, -0.14), (-0.03, -0.14)], 0.04, (0, 0.19, 0.17), (0.75, 0, 0)), "black", weight="Tail")
    for side, s in SIDES:
        fold = spread(2, [(0.27, side + "WingTip"), (0.37, side + "Wing")])
        p.add(tube([mirror(v, s) for v in ((0.17, 0, 0.485), (0.225, 0.0, 0.40), (0.262, 0.0, 0.30), (0.285, 0, 0.21))], [0.045, 0.066, 0.058, 0.02], 8, 0.42), "charcoal", weight=fold)
        p.add(ball((0.055, 0.055, 0.06), (s * 0.10, 0, 0.09), 8, 5), "charcoal", weight=side + "UpperLeg")
        web = [(-0.03, -0.04), (0.03, -0.04), (0.055, 0.06), (0.09, 0.155), (0.035, 0.14), (0, 0.17), (-0.035, 0.14), (-0.09, 0.155), (-0.055, 0.06)]
        p.add(slab(web, 0.04, (s * 0.105, -0.01, 0.02), (HALF, 0, s * 0.12)), "orange", weight=side + "Foot")
    p.add(ball((0.165, 0.155, 0.155), (0, 0, 0.655), 13, 8), "charcoal", weight="Head")
    for s in (1, -1):
        p.add(ball((0.075, 0.04, 0.085), (s * 0.055, -0.122, 0.645), 9, 6), "white", weight="Head")
    p.add(tube([(0, -0.14, 0.645), (0, -0.20, 0.638), (0, -0.26, 0.622)], [0.042, 0.03, 0.006], 8, 0.7), "orange", weight="Head")
    p.add(tube([(0, -0.135, 0.622), (0, -0.19, 0.614), (0, -0.235, 0.608)], [0.034, 0.023, 0.005], 8, 0.5), "orange_dark", weight="Beak")
    eyes(p, (0.062, -0.152, 0.70), (0.034, 0.02, 0.039), (0.014, 0.010, 0.018), look=(-0.006, -0.002))
    p.add(ring(0.155, 0.042, (0, 0, 0.535), 14), "red", weight="Neck1")
    p.add(box((0.085, 0.035, 0.20), (0.09, -0.185, 0.445), 0.012, (0.10, -0.15, 0)), "red", weight="Chest")
    for k in (-1, 0, 1):
        p.add(box((0.018, 0.02, 0.05), (0.105 + k * 0.026, -0.196, 0.335), 0.004, (0.1, 0, 0)), "white", weight="Chest", flat=True)
    p.build(armature=rig)


# --- Hayalet ---

def ghost():
    """1,72 m'lik utangaç hayalet; etek ucu yerden 12 cm yukarıda sallanır."""
    arm = 1.12
    bones = {
        "Hips": ((0, 0, 0.72), (0, 0, 0.95), None),
        "Chest": ((0, 0, 0.95), (0, 0, 1.22), "Hips"),
        "Head": ((0, 0, 1.22), (0, 0, 1.70), "Chest"),
        "Jaw": ((0, -0.10, 1.30), (0, -0.26, 1.27), "Head"),
        "Trail1": ((0, 0, 0.72), (0, 0.04, 0.50), "Hips"),
        "Trail2": ((0, 0.04, 0.50), (0, 0.15, 0.31), "Trail1"),
        "Trail3": ((0, 0.15, 0.31), (0, 0.36, 0.17), "Trail2"),
    }
    for side, s in SIDES:
        bones |= {
            side + "UpperArm": ((s * 0.21, 0, arm), (s * 0.43, 0, arm), "Chest"),
            side + "LowerArm": ((s * 0.43, 0, arm), (s * 0.64, 0, arm), side + "UpperArm"),
            side + "Hand": ((s * 0.64, 0, arm), (s * 0.80, 0, arm), side + "LowerArm"),
        }
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    trunk = spread(2, [(0.22, "Trail3"), (0.40, "Trail2"), (0.60, "Trail1"), (0.78, "Hips"), (1.05, "Chest"), (1.24, "Head")])
    path = [((0, 0.46, 0.14), 0.015), ((0, 0.34, 0.17), 0.07), ((0, 0.17, 0.29), 0.14), ((0, 0.05, 0.47), 0.20), ((0, 0, 0.72), 0.245),
            ((0, 0, 0.98), 0.255), ((0, 0, 1.20), 0.262), ((0, 0, 1.40), 0.275), ((0, 0, 1.56), 0.235), ((0, 0, 1.67), 0.13), ((0, 0, 1.70), 0.02)]
    p.add(tube([at for at, _ in path], [r for _, r in path], 14), "white", "ghost", weight=trunk, shade=(-0.4, 1.5))
    for side, s in SIDES:
        reach = chain(0, [(0, side + "UpperArm"), (0.43, side + "LowerArm"), (0.64, side + "Hand")], 0.06)
        p.add(tube([(s * x, 0, arm) for x in (0.17, 0.30, 0.43, 0.55, 0.66, 0.76, 0.81)], [0.085, 0.072, 0.066, 0.066, 0.078, 0.066, 0.02], 9), "white", "ghost",
              weight=lambda v, f=reach, s=s: f((v.x * s, v.y, v.z)), shade=(0.9, 1.2))
        p.add(ball((0.03, 0.045, 0.03), (s * 0.70, -0.075, arm + 0.01), 7, 5), "white", "ghost", weight=side + "Hand")
        p.add(ball((0.05, 0.02, 0.032), (s * 0.165, -0.222, 1.36), 9, 5), "pink", weight="Head", flat=True)
        p.add(tube([(s * 0.050, -0.258, 1.592), (s * 0.10, -0.25, 1.580), (s * 0.150, -0.225, 1.545)], [0.008, 0.013, 0.006], 5), "charcoal", weight="Head", flat=True)
    p.add(ball((0.062, 0.03, 0.05), (0, -0.262, 1.33), 10, 6), "black", weight="Head", flat=True)
    p.add(ball((0.085, 0.045, 0.045), (0, -0.255, 1.285), 10, 5), "white", "ghost", weight="Jaw", shade=(1.0, 1.4))
    eyes(p, (0.082, -0.252, 1.46), (0.056, 0.03, 0.072), (0.023, 0.014, 0.034), look=(-0.012, -0.014))
    for k in (-1, 0, 1):
        p.add(tube([(k * 0.02, 0, 1.68), (k * 0.045, 0.01, 1.745), (k * 0.10, 0.03, 1.765)], [0.022, 0.015, 0.003], 5), "white", "ghost", weight="Head")
    p.build(armature=rig)


# --- Kurmalı asker ---

def toy_soldier():
    """Kürklü şapkasıyla 2,24 m kurmalı asker; gövdesi 1,85 m'lik hırsızla aynı iskelettedir."""
    d = dict(hips=0.80, spine=0.93, chest=1.10, neck=1.37, head=1.45, top=1.85, arm_z=1.27,
             arm_x=(0.05, 0.21, 0.47, 0.71, 0.90), leg_x=0.105, knee=0.44, ankle=0.10)
    rig = skeleton("Skeleton", human_bones(d) | {"Key": ((0, 0.17, 1.16), (0, 0.42, 1.16), "Chest")})
    p = Part("Body")
    torso = spread(2, [(d["hips"], "Hips"), (d["spine"], "Spine"), (d["chest"], "Chest"), (d["neck"] - 0.03, "Neck")])
    flat = (1, 0.80)
    p.add(lathe([(0.14, 0.70), (0.20, 0.76), (0.205, 0.90)], 12, squash=flat), "white", weight=torso)
    p.add(lathe([(0.25, 0.74), (0.215, 0.93), (0.215, 1.05), (0.235, 1.18), (0.225, 1.29), (0.11, 1.38)], 12, squash=flat), "red", weight=torso)
    p.add(lathe([(0.222, 0.90), (0.222, 0.955)], 12, squash=flat), "white", weight=torso, flat=True)
    p.add(box((0.09, 0.03, 0.07), (0, -0.182, 0.928), 0.01), "gold", "metal", weight=torso)
    for s in (1, -1):  # çapraz kayış ve düğmeler
        p.add(box((0.055, 0.02, 0.40), (0, -0.192, 1.13), 0.006, (-0.04, s * 0.62, 0)), "white", weight=torso, flat=True)
        for z in (1.02, 1.12, 1.22):
            p.add(ball((0.016, 0.012, 0.016), (s * 0.105, -0.187, z), 7, 4), "gold", "metal", weight=torso)
    p.add(ring(0.095, 0.03, (0, 0, 1.375), 12), "blue_dark", weight="Neck")
    p.add(lathe([(0.075, 1.34), (0.075, 1.50)], 10), "skin", weight="Neck")
    limbs(p, d, "red", "blue_dark", "white", 0.066, 0.082)
    for side, s in SIDES:
        x = d["arm_x"][1]
        p.add(ball((0.115, 0.115, 0.05), (s * (x + 0.02), 0, 1.335), 10, 5), "gold", "metal", weight=side + "UpperArm")
        p.add(cylinder(0.075, 0.07, (s * d["arm_x"][3] - 0.035, 0, d["arm_z"]), 9, (0, HALF, 0)), "blue_dark", weight=side + "LowerArm", flat=True)
        leg = s * d["leg_x"]
        p.add(box((0.15, 0.27, 0.11), (leg, -0.045, 0.07), 0.04), "black", weight=side + "Foot")
        p.add(cylinder(0.092, 0.20, (leg, 0, 0.12), 9, top=0.098), "black", weight=side + "LowerLeg")
        p.add(cylinder(0.052, 0.018, (s * 0.115, -0.158, 1.615), 10, (HALF, 0, 0)), "pink", weight="Head", flat=True)
        p.add(tube([(s * 0.005, -0.205, 1.585), (s * 0.055, -0.205, 1.575), (s * 0.10, -0.195, 1.60)], [0.02, 0.019, 0.004], 6), "black", weight="Head")
    p.add(lathe([(0.12, 1.45), (0.17, 1.50), (0.178, 1.62), (0.175, 1.78)], 12, squash=(1, 0.95)), "skin", weight="Head")
    face(p, 1.69, 0.35, 0.152, (0.03, 0.035, 0.03), "skin_dark")
    p.add(box((0.14, 0.03, 0.05), (0, -0.168, 1.525), 0.008), "white", weight="Head", flat=True)  # ceviz kıran dişleri
    for k in (-1, 0, 1):
        p.add(box((0.006, 0.01, 0.05), (k * 0.035, -0.184, 1.525), 0), "charcoal", weight="Head", flat=True)
    p.add(lathe([(0.19, 1.755), (0.215, 1.80), (0.225, 2.00), (0.205, 2.15), (0.13, 2.225), (0, 2.24)], 13), "black", weight="Head")
    p.add(ring(0.197, 0.014, (0, 0, 1.765), 14), "gold", "metal", weight="Head")
    p.add(box((0.24, 0.10, 0.025), (0, -0.20, 1.765), 0.008, (0.25, 0, 0)), "black", weight="Head")
    p.add(ball((0.045, 0.02, 0.055), (0, -0.222, 1.93), 8, 5), "gold", "metal", weight="Head")
    # Kurma anahtarı
    p.add(cylinder(0.022, 0.24, (0, 0.40, 1.16), 8, (HALF, 0, 0)), "gold", "metal", weight="Key")
    p.add(cylinder(0.055, 0.03, (0, 0.215, 1.16), 10, (HALF, 0, 0)), "gold_dark", "metal", weight="Chest")
    for s in (1, -1):
        p.add(ring(0.075, 0.022, (s * 0.092, 0.42, 1.16), 12, (HALF, 0, 0)), "gold", "metal", weight="Key")
    p.build(armature=rig)


# --- Taklit sandık ---

def mimic():
    """Kapalıyken hide_chest ile aynı görünür; dişi, dili ve gözleri kapağın altındadır."""
    w, d, h = 1.36, 0.84, 0.74
    hinge = d / 2 - 0.01
    tongue = [(0, 0.24, 0.60), (0, 0.08, 0.64), (0, -0.08, 0.655), (0, -0.22, 0.65), (0, -0.34, 0.63)]
    bones = {"Hips": ((0, 0, 0.0), (0, 0, 0.35), None), "Lid": ((0, hinge, h), (0, -d / 2, h), "Hips")}
    for i in range(4):
        bones[f"Tongue{i + 1}"] = (tongue[i], tongue[i + 1], f"Tongue{i}" if i else "Hips")
    for side, s in SIDES:
        bones[side + "Eye"] = ((s * 0.26, 0.05, 0.80), (s * 0.26, -0.08, 0.80), "Hips")
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    for source, bone in zip(hide_chest(), ("Hips", "Lid")):
        base = len(p.verts)
        slots = []
        for kind in source.mats:
            if kind not in p.mats:
                p.mats.append(kind)
            slots.append(p.mats.index(kind))
        p.verts += [v + source.origin for v in source.verts]
        p.weights += [{bone: 1.0} for _ in source.verts]
        p.faces += [[base + i for i in f] for f in source.faces]
        p.uvs += source.uvs
        p.kinds += [slots[k] for k in source.kinds]
    p.add(box((w - 0.13, d - 0.13, 0.02), (0, 0, 0.55), 0), "purple", weight="Hips", flat=True)
    p.add(slab([(cos(pi * i / 8) * d * 0.40, sin(pi * i / 8) * 0.19) for i in range(9)], w - 0.14, (0, 0, h + 0.006), (0, 0, HALF)), "purple", weight="Lid", flat=True)
    teeth = 9
    for i in range(teeth):
        x = -0.54 + 1.08 * i / (teeth - 1)
        long = 0.13 if i % 2 else 0.09
        p.add(lathe([(0.045, 0), (0, long)], 5, (x, -d / 2 + 0.10, h - 0.05)), "white", weight="Hips")
        if i < teeth - 1:
            p.add(lathe([(0.045, 0), (0, long + 0.02)], 5, (x + 0.0675, -d / 2 + 0.105, h + 0.05), (pi, 0, 0)), "cream", weight="Lid")
    for s in (1, -1):
        for y in (-0.12, 0.08):
            p.add(lathe([(0.04, 0), (0, 0.08)], 5, (s * (w / 2 - 0.10), y, h - 0.05)), "white", weight="Hips")
    path = spread(1, [(-0.28, "Tongue4"), (-0.15, "Tongue3"), (0.0, "Tongue2"), (0.16, "Tongue1")])
    p.add(tube([(0, 0.27, 0.58)] + tongue, [0.10, 0.14, 0.15, 0.15, 0.13, 0.07], 10, 0.32), "pink", weight=path)
    for side, s in SIDES:
        p.add(ball((0.085, 0.085, 0.09), (s * 0.26, 0.05, 0.80), 11, 7), "yellow", weight=side + "Eye", flat=True)
        p.add(ball((0.022, 0.02, 0.055), (s * 0.255, -0.022, 0.80), 7, 5), "black", weight=side + "Eye", flat=True)
        p.add(tube([(s * 0.26, 0.08, 0.56), (s * 0.26, 0.05, 0.74)], [0.035, 0.03], 7), "pink", weight="Hips")
    p.build(armature=rig)


# --- Ejderha ---

def along(points, names):
    """Ağırlığı kemik zinciri boyunca dağıtır: köşe, zincirdeki en yakın noktaya göre boyanır."""
    points = [_v(*q) for q in points]
    starts, total = [], 0.0
    for a, b in zip(points, points[1:]):
        starts.append(total)
        total += (b - a).length
    ends = starts[1:] + [total]
    middles = [((a + b) / 2, name) for a, b, name in zip(starts, ends, names)]
    table = spread(0, middles)

    def weigh(v):
        best = None
        for a, b, start in zip(points, points[1:], starts):
            way = b - a
            k = min(max((v - a).dot(way) / way.length_squared, 0), 1)
            far = (v - a - way * k).length
            if best is None or far < best[0]:
                best = far, start + k * way.length
        return table((best[1], 0, 0))
    return weigh


def dragon():
    """Hazinenin üstünde uyuyan tombul ejderha: 3,1 m yüksek, burnundan kuyruğuna 7 m."""
    tail = [(0, 1.10, 1.12), (0, 1.75, 0.92), (0, 2.35, 0.68), (0, 2.90, 0.46), (0, 3.45, 0.31), (0, 3.98, 0.24), (0, 4.50, 0.26)]
    trunk = [(0, 1.10, 1.12), (0, 0.42, 1.20), (0, -0.30, 1.25), (0, -0.92, 1.42)]
    neck = [(0, -0.92, 1.42), (0, -1.22, 1.72), (0, -1.36, 2.06), (0, -1.40, 2.40), (0, -1.50, 2.70)]
    chains = [("Tail6", "Tail5", "Tail4", "Tail3", "Tail2", "Tail1"), ("Hips", "Spine", "Chest"), ("Neck1", "Neck2", "Neck3", "Neck4")]
    bones, before = {}, None
    for name, a, b in zip(chains[1], trunk, trunk[1:]):
        bones[name], before = (a, b, before), name
    for name, a, b in zip(chains[2], neck, neck[1:]):
        bones[name], before = (a, b, before), name
    bones["Head"] = (neck[-1], (0, -2.35, 2.70), "Neck4")
    bones["Jaw"] = ((0, -1.72, 2.56), (0, -2.36, 2.47), "Head")
    before = "Hips"
    for i in range(6):
        bones[f"Tail{i + 1}"], before = (tail[i], tail[i + 1], before), f"Tail{i + 1}"
    wing = [(0.42, -0.45, 1.85), (1.05, -0.20, 2.62), (1.95, 0.10, 2.70), (2.65, 0.75, 2.25)]
    for side, s in SIDES:
        for i in range(3):
            bones[f"{side}Wing{i + 1}"] = (mirror(wing[i], s), mirror(wing[i + 1], s), f"{side}Wing{i}" if i else "Chest")
        for part, y, up in (("Front", -0.62, "Chest"), ("Back", 0.72, "Hips")):
            n = side + part
            x = s * (0.56 if part == "Front" else 0.62)
            bones[n + "UpperLeg"] = ((x, y, 1.05), (x, y + 0.06, 0.56), up)
            bones[n + "LowerLeg"] = ((x, y + 0.06, 0.56), (x, y, 0.15), n + "UpperLeg")
            bones[n + "Paw"] = ((x, y, 0.15), (x, y - 0.34, 0.06), n + "LowerLeg")
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    spine = tail[::-1] + trunk[1:] + neck[1:]
    weigh = along(spine, [*chains[0], *chains[1], *chains[2]])
    radii = [0.03, 0.10, 0.155, 0.215, 0.29, 0.39, 0.62, 0.86, 0.84, 0.62, 0.42, 0.33, 0.29, 0.30]
    p.add(tube(spine, radii, 14), "green", weight=weigh, shade=(0.0, 2.4))
    belly = []  # göbek, gövdenin altından ve boynun önünden taşan ikinci boru
    for k in range(3, len(spine) - 1):
        way = (_v(*spine[k + 1]) - _v(*spine[k - 1])).normalized()
        belly.append(_v(*spine[k]) + _v(0, way.z, -way.y) * -radii[k] * 0.30)
    p.add(tube(belly, [r * 0.80 for r in radii[3:-1]], 14), "cream", weight=weigh, shade=(-0.3, 2.2))
    count = 17
    for i in range(count):  # sırt dikenleri
        t = 0.6 + (len(spine) - 1.7) * i / (count - 1)
        k = min(int(t), len(spine) - 2)
        a, b = _v(*spine[k]), _v(*spine[k + 1])
        way = (b - a).normalized()
        up = _v(0, -way.z, way.y)
        if up.z < 0 and way.z < 0.9 or up.y < 0 and way.z >= 0.9:
            up = -up
        r = radii[k] + (radii[k + 1] - radii[k]) * (t - k)
        at = a + (b - a) * (t - k) + up * r * 0.93
        size = 0.10 + 0.20 * min(r, 0.7)
        tip = at + up * size * 1.5 + way * -size * 0.45
        base = [at + way * size * 0.75, at + _v(size * 0.26, 0, 0), at - way * size * 0.75, at - _v(size * 0.26, 0, 0)]
        w = weigh(at)
        p.add((base + [tip], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [3, 2, 1, 0]]), "orange", weight=lambda v, w=w: w)
    p.add(slab([(0, 0.34), (0.20, 0.02), (0.07, -0.03), (0, -0.12), (-0.07, -0.03), (-0.20, 0.02)], 0.07, (0, 4.52, 0.27), (-HALF, 0, 0)), "orange", weight="Tail6")
    for side, s in SIDES:
        for part, y, up in (("Front", -0.62, "Chest"), ("Back", 0.72, "Hips")):
            n = side + part
            x = s * (0.56 if part == "Front" else 0.62)
            thigh = 0.30 if part == "Front" else 0.40
            w = chain(2, [(0, n + "Paw"), (0.17, n + "LowerLeg"), (0.56, n + "UpperLeg")], 0.07)
            p.add(tube([(x, y, 0.08), (x, y + 0.02, 0.30), (x, y + 0.06, 0.56), (x * 0.94, y + 0.03, 0.85), (x * 0.86, y, 1.12)],
                       [0.19, 0.18, 0.21, thigh, thigh * 0.8], 10), "green", weight=w, shade=(0.0, 2.4))
            p.add(box((0.40, 0.50, 0.17), (x, y - 0.10, 0.085), 0.07), "green", weight=n + "Paw", shade=(0.0, 0.9))
            for k in (-1, 0, 1):
                p.add(lathe([(0.052, 0), (0, 0.17)], 6, (x + k * 0.13, y - 0.31, 0.065), (HALF, 0, 0)), "cream", weight=n + "Paw")
        # Kanat: üç kemik ve aralarında zar
        w = along([mirror(v, s) for v in wing], [f"{side}Wing{i}" for i in (1, 2, 3)])
        p.add(tube([mirror(v, s) for v in wing], [0.105, 0.085, 0.06, 0.02], 7), "green_dark", weight=w)
        p.add(lathe([(0.05, 0), (0, 0.20)], 6, mirror(wing[1], s), (0.3, s * 0.2, 0)), "cream", weight=side + "Wing2")
        edge = [(0.36, 0.55, 1.62), (0.95, 0.72, 1.72), (1.12, 0.95, 1.98), (1.75, 0.98, 1.95), (1.95, 1.12, 2.18), (2.45, 1.05, 2.12)]
        rim = [wing[0], wing[1], wing[1], wing[2], wing[2], wing[3]]
        verts, faces, m = [], [], len(edge)
        for lift in (0.012, -0.012):
            for row in (rim, edge):
                verts += [_v(*mirror((a, b, c + lift), s)) for a, b, c in row]
        for i in range(m - 1):
            faces += [[i, i + 1, m + i + 1, m + i], [2 * m + i, 3 * m + i, 3 * m + i + 1, 2 * m + i + 1], [m + i, m + i + 1, 3 * m + i + 1, 3 * m + i]]
        faces = [f for f in faces]
        p.add((verts, faces), "orange", weight=w, shade=(1.2, 3.0))
        for a, b in ((wing[1], edge[2]), (wing[2], edge[4])):
            p.add(tube([mirror(a, s), mirror(b, s)], [0.05, 0.012], 6), "green_dark", weight=w)
    # Baş
    p.add(ball((0.40, 0.42, 0.36), (0, -1.62, 2.80), 13, 8), "green", weight="Head", shade=(1.9, 3.1))
    p.add(box((0.54, 0.72, 0.32), (0, -2.02, 2.72), 0.12, taper=0.82), "green", weight="Head", shade=(1.9, 3.1))
    p.add(box((0.48, 0.70, 0.15), (0, -1.99, 2.515), 0.06), "cream", weight="Jaw")
    p.add(box((0.40, 0.60, 0.03), (0, -1.98, 2.585), 0.01), "red_dark", weight="Jaw", flat=True)
    p.add(box((0.24, 0.50, 0.05), (0, -2.0, 2.60), 0.02), "pink", weight="Jaw")
    for s in (1, -1):
        p.add(ball((0.075, 0.08, 0.06), (s * 0.13, -2.32, 2.87), 9, 5), "green", weight="Head", shade=(1.9, 3.0))
        p.add(ball((0.032, 0.02, 0.026), (s * 0.13, -2.392, 2.885), 7, 5), "black", weight="Head", flat=True)
        p.add(lathe([(0.04, 0), (0, 0.13)], 6, (s * 0.20, -2.27, 2.61), (pi, 0, 0)), "white", weight="Head")
        p.add(lathe([(0.03, 0), (0, 0.09)], 6, (s * 0.23, -2.05, 2.61), (pi, 0, 0)), "white", weight="Head")
        p.add(tube([(s * 0.20, -1.45, 3.05), (s * 0.27, -1.28, 3.24), (s * 0.29, -1.05, 3.33), (s * 0.27, -0.86, 3.30)], [0.085, 0.07, 0.045, 0.008], 8), "gold", weight="Head")
        fan = [(0, 0), (0.30, 0.18), (0.24, 0.05), (0.33, -0.02), (0.21, -0.07), (0.24, -0.18), (0.02, -0.12)]
        p.add(slab([(s * a, b) for a, b in fan][::s], 0.04, (s * 0.34, -1.50, 2.80), (0, 0, s * 0.5)), "orange", weight="Head")
        p.add(ball((0.13, 0.06, 0.05), (s * 0.19, -1.945, 3.075), 9, 5, (0, s * 0.25, 0)), "green_dark", weight="Head")
    eyes(p, (0.175, -1.93, 2.955), (0.10, 0.06, 0.115), (0.024, 0.022, 0.075), look=(-0.02, -0.01))
    p.build(armature=rig)


CATALOG = {"goose": goose, "goose_captain": lambda: goose(True), "cuckoo": cuckoo, "parrot": parrot, "penguin": penguin,
           "ghost": ghost, "toy_soldier": toy_soldier, "mimic": mimic, "dragon": dragon}
