"""Şatoların canlıları: hayalet, oyuncak asker ve sandık canavarı. Kediler cats.py, kuşlar birds.py, ejderha dragon.py içindedir.

İskelet düzeni bütün canlılarda aynıdır: Hips, Chest, Neck1.., Head; kuşlarda Beak alt gagadır.
Kemiğin Y ekseni kemik boyuncadır, köşe başına en çok dört ağırlık vardır.
"""
from math import cos, pi, sin

from characters import face, human_bones, limbs, spread
from hideaways import hide_chest
from props import _v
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


# --- Hayalet ---

def _smooth(path, parts):
    """Yarıçaplı yolu köşesiz geçen eğriye çevirir."""
    q = [_v(*at, r) if len(at) == 2 else (*at, r) for at, r in path]
    q = [q[0]] + q + [q[-1]]
    out = []
    for i in range(1, len(q) - 2):
        for k in range(parts):
            t = k / parts
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*q[i - 1:i + 3])))
    return out + [q[-1]]


def _sheet(path, sides, folds):
    """Çarşaf gövde: göğsünden aşağı indikçe derinleşen kıvrımları vardır."""
    path = _smooth(path, 2)
    verts, faces = tube([q[:3] for q in path], [q[3] for q in path], sides)
    for i, (x, y, z, r) in enumerate(path):
        deep = min(max((1.05 - z) / 0.75, 0), 1) * 0.13
        for k in range(sides):
            v = verts[i * sides + k]
            grow = 1 + deep * sin(2 * pi * folds * k / sides + z * 3.0)
            verts[i * sides + k] = _v(x + (v.x - x) * grow, y + (v.y - y) * grow, z + (v.z - z) * grow)
    return verts, faces


def _nightcap(p):
    """Yana devrilmiş çizgili uyku başlığı, ucunda ponpon."""
    path = _smooth([((0, 0.020, 1.605), 0.214), ((0, 0.030, 1.690), 0.186), ((0.020, 0.045, 1.780), 0.142), ((0.080, 0.065, 1.838), 0.100), ((0.165, 0.080, 1.822), 0.070), ((0.222, 0.085, 1.745), 0.046), ((0.236, 0.085, 1.672), 0.026)], 2)
    sides = 16
    verts, faces = tube([q[:3] for q in path], [q[3] for q in path], sides)
    for band in range(len(path) - 1):
        part = [f for f in faces if len(f) == 4 and min(f) // sides == band]
        used = sorted({i for f in part for i in f})
        slot = {i: n for n, i in enumerate(used)}
        p.add(([verts[i] for i in used], [[slot[i] for i in f] for f in part]), "blue" if band % 2 else "white", "ghost", weight="Head", flat=True)
    p.add(ring(0.212, 0.027, (0, 0.018, 1.612), 18, (0.02, 0, 0), 7), "white", "ghost", weight="Head", flat=True)
    p.add(ball(0.050, (0.238, 0.085, 1.640), 10, 7), "gold", "ghost", weight="Head", flat=True)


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
    p.add(_sheet(path, 21, 7), "white", "ghost", weight=trunk, shade=(-0.4, 1.5))
    for side, s in SIDES:
        reach = chain(0, [(0, side + "UpperArm"), (0.43, side + "LowerArm"), (0.64, side + "Hand")], 0.06)
        soft = lambda v, f=reach, s=s: f((v.x * s, v.y, v.z))
        # Bol kollu gecelik: ağzı aşağı sarkar, içinden dört parmaklı el çıkar.
        sleeve = [(0.15, 0, 0.088), (0.24, 0, 0.080), (0.33, 0, 0.077), (0.43, -0.004, 0.082), (0.52, -0.014, 0.096), (0.585, -0.026, 0.112), (0.600, -0.028, 0.108), (0.592, -0.022, 0.086), (0.56, -0.010, 0.05)]
        p.add(tube([(s * x, 0, arm + z) for x, z, _ in sleeve], [r for _, _, r in sleeve], 14), "white", "ghost", weight=soft, shade=(0.9, 1.2))
        p.add(tube([(s * x, 0, arm) for x in (0.52, 0.60, 0.66, 0.705, 0.725)], [0.050, 0.052, 0.062, 0.052, 0.02], 11), "white", "ghost", weight=soft, shade=(0.9, 1.2))
        for turn, long in ((-0.42, 0.088), (0.0, 0.105), (0.42, 0.088)):
            tip = lambda d: (s * (0.685 + cos(turn) * d), sin(turn) * d, arm - 0.004)
            p.add(tube([tip(0), tip(long * 0.55), tip(long * 0.88), tip(long)], [0.026, 0.028, 0.023, 0.006], 8), "white", "ghost", weight=side + "Hand", shade=(0.9, 1.2))
        p.add(tube([(s * 0.645, -0.035, arm + 0.012), (s * 0.672, -0.080, arm + 0.026), (s * 0.690, -0.098, arm + 0.032)], [0.026, 0.026, 0.006], 8), "white", "ghost", weight=side + "Hand", shade=(0.9, 1.2))
        p.add(ball((0.05, 0.02, 0.032), (s * 0.165, -0.222, 1.36), 9, 5), "pink", weight="Head", flat=True)
        p.add(tube([(s * 0.050, -0.258, 1.592), (s * 0.10, -0.25, 1.580), (s * 0.150, -0.225, 1.545)], [0.008, 0.013, 0.006], 5), "charcoal", weight="Head", flat=True)
    p.add(ball((0.062, 0.03, 0.05), (0, -0.262, 1.33), 10, 6), "black", weight="Head", flat=True)
    p.add(ball((0.085, 0.045, 0.045), (0, -0.255, 1.285), 10, 5), "white", "ghost", weight="Jaw", shade=(1.0, 1.4))
    eyes(p, (0.082, -0.252, 1.46), (0.056, 0.03, 0.072), (0.023, 0.014, 0.034), look=(-0.012, -0.014))
    _nightcap(p)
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
        p.normals |= {base + i: way for i, way in source.normals.items()}
        p.sided |= {len(p.faces) + k for k in source.sided}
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


CATALOG = {"ghost": ghost, "toy_soldier": toy_soldier, "mimic": mimic}
