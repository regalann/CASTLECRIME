"""Hırsız, şato sahibi, kedi ve şapkalar. İskelet adları Godot'nun insansı profiline uyar."""
from math import atan2, cos, pi, sin

from shapes import Part, ball, box, chain, cylinder, lathe, ring, skeleton, slab, tube


def spread(axis, joints):
    """Ağırlığı eklemler arasında doğrusal dağıtır; kemikler uzaklaşınca gövde eşit uzar."""
    def weigh(v):
        t = v[axis]
        if t <= joints[0][0]:
            return {joints[0][1]: 1.0}
        for (a, first), (b, second) in zip(joints, joints[1:]):
            if t <= b:
                k = (t - a) / (b - a)
                return {first: 1 - k, second: k}
        return {joints[-1][1]: 1.0}
    return weigh


def human_bones(d):
    """d: kalça, bel, göğüs, boyun, baş, tepe yükseklikleri ve omuz, kol, bacak ölçüleri."""
    arm = d["arm_z"]
    bones = {
        "Hips": ((0, 0, d["hips"]), (0, 0, d["spine"]), None),
        "Spine": ((0, 0, d["spine"]), (0, 0, d["chest"]), "Hips"),
        "Chest": ((0, 0, d["chest"]), (0, 0, d["neck"]), "Spine"),
        "Neck": ((0, 0, d["neck"]), (0, 0, d["head"]), "Chest"),
        "Head": ((0, 0, d["head"]), (0, 0, d["top"]), "Neck"),
    }
    for side, s in (("Left", 1), ("Right", -1)):
        x0, x1, x2, x3, x4 = (s * v for v in d["arm_x"])
        leg = s * d["leg_x"]
        bones |= {
            side + "Shoulder": ((x0, 0, arm), (x1, 0, arm), "Chest"),
            side + "UpperArm": ((x1, 0, arm), (x2, 0, arm), side + "Shoulder"),
            side + "LowerArm": ((x2, 0, arm), (x3, 0, arm), side + "UpperArm"),
            side + "Hand": ((x3, 0, arm), (x4, 0, arm), side + "LowerArm"),
            side + "UpperLeg": ((leg, 0, d["hips"]), (leg, 0, d["knee"]), "Hips"),
            side + "LowerLeg": ((leg, 0, d["knee"]), (leg, 0, d["ankle"]), side + "UpperLeg"),
            side + "Foot": ((leg, 0, d["ankle"]), (leg, -0.18, 0.03), side + "LowerLeg"),
        }
    return bones


def limbs(p, d, sleeve, trouser, hand, arm_r, leg_r):
    for side, s in (("Left", 1), ("Right", -1)):
        _, x1, x2, x3, _ = d["arm_x"]
        z = d["arm_z"]
        arm = chain(0, [(0, side + "UpperArm"), (x2, side + "LowerArm"), (x3, side + "Hand")], 0.05)
        xs = [x1 - 0.06, x1 + 0.05, x2 - 0.05, x2, x2 + 0.05, x3 - 0.05, x3 + 0.03]
        r = arm_r
        p.add(tube([(s * x, 0, z) for x in xs], [r * 1.15, r * 1.1, r, r * 1.02, r, r * 0.92, r * 0.95]),
              sleeve, weight=lambda v, f=arm, s=s: f((v.x * s, v.y, v.z)))
        # El: avuç, tek parça parmaklar ve başparmak
        p.add(box((0.13, 0.13, 0.085), (s * (x3 + 0.085), 0, z), 0.03), hand, weight=side + "Hand")
        p.add(box((0.085, 0.115, 0.07), (s * (x3 + 0.18), 0, z - 0.004), 0.03), hand, weight=side + "Hand")
        p.add(box((0.05, 0.08, 0.05), (s * (x3 + 0.08), -0.085, z), 0.02, (0, 0, s * 0.4)), hand,
              weight=side + "Hand")
        leg = chain(2, [(0, side + "Foot"), (d["ankle"] + 0.03, side + "LowerLeg"),
                        (d["knee"], side + "UpperLeg")], 0.05)
        k, h, a = d["knee"], d["hips"], d["ankle"]
        r = leg_r
        p.add(tube([(s * d["leg_x"], 0, q) for q in (a - 0.03, a + 0.08, k - 0.05, k, k + 0.05, h - 0.08, h + 0.02)],
                   [r * 0.95, r * 0.9, r * 0.95, r, r, r * 1.15, r * 1.15]), trouser, weight=leg)


def face(p, z, w, depth, nose, skin):
    """Göz, burun ve kulaklar. z: göz hizası, w: baş genişliği, depth: yüzün -Y konumu."""
    for s in (1, -1):
        p.add(ball((0.055, 0.03, 0.065), (s * 0.075, -depth, z), 10, 6), "white", weight="Head", flat=True)
        p.add(ball((0.022, 0.014, 0.03), (s * 0.066, -depth - 0.026, z - 0.005), 8, 5), "black",
              weight="Head", flat=True)
        p.add(ball((0.03, 0.045, 0.06), (s * (w / 2 + 0.005), 0.01, z - 0.03), 8, 5), skin, weight="Head")
    p.add(ball(nose, (0, -depth - 0.035, z - 0.085), 10, 6), skin, weight="Head")


def thief():
    d = dict(hips=0.80, spine=0.93, chest=1.10, neck=1.37, head=1.45, top=1.85, arm_z=1.27,
             arm_x=(0.05, 0.19, 0.46, 0.71, 0.90), leg_x=0.10, knee=0.44, ankle=0.10)
    rig = skeleton("Skeleton", human_bones(d))
    p = Part("Body")
    torso = spread(2, [(d["hips"], "Hips"), (d["spine"], "Spine"), (d["chest"], "Chest"),
                       (d["neck"] - 0.03, "Neck")])
    flat = (1, 0.78)
    p.add(lathe([(0.13, 0.70), (0.19, 0.76), (0.195, 0.90)], 12, squash=flat), "charcoal", weight=torso)
    p.add(lathe([(0.203, 0.885), (0.203, 0.93)], 12, squash=flat), "leather", weight=torso)
    p.add(box((0.07, 0.03, 0.055), (0, -0.16, 0.907), 0.008), "gold", "metal", weight=torso)
    # Çizgili kazak: tint bölümü Godot'da oyuncunun rengiyle boyanır
    shape = [(0.198, 0.92), (0.20, 1.00), (0.206, 1.08), (0.212, 1.16), (0.212, 1.24), (0.185, 1.31), (0.10, 1.365)]
    for i, (a, b) in enumerate(zip(shape, shape[1:])):
        stripe = i % 2 == 0
        p.add(lathe([a, b], 12, squash=flat), "tint" if stripe else "cream", weight=torso, flat=True)
    p.add(ring(0.085, 0.032, (0, 0, 1.375), 12), "tint", weight="Neck", flat=True)
    p.add(lathe([(0.075, 1.34), (0.075, 1.50)], 10), "skin", weight="Neck")
    limbs(p, d, "tint", "charcoal", "black", 0.062, 0.078)
    for s, side in ((1, "Left"), (-1, "Right")):
        x3 = d["arm_x"][3]
        p.add(cylinder(0.068, 0.05, (s * x3 - 0.025, 0, d["arm_z"]), 8, (0, pi / 2, 0)), "cream",
              weight=side + "Hand", flat=True)
        x = s * d["leg_x"]
        p.add(box((0.15, 0.30, 0.10), (x * 1.05, -0.055, 0.075), 0.04), "red_dark", weight=side + "Foot")
        p.add(box((0.165, 0.32, 0.035), (x * 1.05, -0.055, 0.0175), 0.01), "white", weight=side + "Foot")
    # Baş
    p.add(box((0.37, 0.34, 0.40), (0, 0, 1.65), 0.09), "skin", weight="Head")
    w, h, c = 0.192, 0.177, 0.085  # maske, başın köşelerini izler
    p.add(slab([(w, -h + c), (w, h - c), (w - c, h), (c - w, h), (-w, h - c), (-w, c - h), (c - w, -h), (w - c, -h)],
               0.115, (0, 0, 1.70), (pi / 2, 0, 0)), "black", weight="Head")
    p.add(box((0.10, 0.03, 0.05), (0.05, 0.18, 1.68), 0.012, (0, 0.5, 0)), "black", weight="Head")
    p.add(box((0.10, 0.03, 0.05), (-0.05, 0.18, 1.68), 0.012, (0, -0.5, 0)), "black", weight="Head")
    p.add(box((0.35, 0.32, 0.075), (0, 0.012, 1.8125), 0.035), "wood_dark", weight="Head")
    face(p, 1.70, 0.37, 0.168, (0.05, 0.055, 0.045), "skin_dark")
    p.add(box((0.11, 0.02, 0.022), (0.01, -0.168, 1.525), 0.008, (0, -0.12, 0)), "red_dark", weight="Head")
    p.build(armature=rig)


def owner():
    d = dict(hips=0.86, spine=1.02, chest=1.20, neck=1.48, head=1.56, top=1.98, arm_z=1.37,
             arm_x=(0.06, 0.25, 0.53, 0.79, 0.98), leg_x=0.12, knee=0.46, ankle=0.10)
    rig = skeleton("Skeleton", human_bones(d))
    p = Part("Body")
    upper = spread(2, [(d["hips"], "Hips"), (d["spine"], "Spine"), (d["chest"], "Chest"),
                       (d["neck"] - 0.03, "Neck")])

    def gown(v):
        if v.z >= d["hips"]:
            return upper(v)
        k = min((d["hips"] - v.z) / 0.45, 1) * 0.75
        left = min(max(v.x / 0.24 + 0.5, 0), 1)
        return {"Hips": 1 - k, "LeftUpperLeg": k * left, "RightUpperLeg": k * (1 - left)}

    squash = (1, 0.92)
    p.add(lathe([(0.36, 0.42), (0.34, 0.60), (0.335, 0.80), (0.345, 0.95), (0.33, 1.10), (0.29, 1.24),
                 (0.265, 1.36), (0.20, 1.45), (0.09, 1.49)], 14, squash=squash), "white", weight=gown)
    p.add(lathe([(0.37, 0.40), (0.368, 0.45)], 14, squash=squash), "blue", weight=gown, flat=True)
    p.add(ring(0.10, 0.04, (0, 0, 1.485), 12), "blue", weight="Neck")
    for z in (1.36, 1.25, 1.14):
        r = {1.36: 0.245, 1.25: 0.266, 1.14: 0.297}[z]
        p.add(ball((0.02, 0.014, 0.02), (0, -r - 0.005, z), 8, 5), "gold", "metal", weight=upper)
    limbs(p, d, "white", "skin", "skin", 0.078, 0.07)
    for s, side in ((1, "Left"), (-1, "Right")):
        p.add(cylinder(0.092, 0.05, (s * d["arm_x"][3] - 0.025, 0, d["arm_z"]), 8, (0, pi / 2, 0)),
              "blue", weight=side + "Hand", flat=True)
        x = s * d["leg_x"] * 1.05
        p.add(box((0.17, 0.33, 0.11), (x, -0.06, 0.075), 0.045), "blue_dark", weight=side + "Foot")
        p.add(ball(0.045, (x, -0.22, 0.13), 8, 6), "white", weight=side + "Foot")
    p.add(lathe([(0.10, 1.44), (0.10, 1.60)], 10), "skin", weight="Neck")
    p.add(box((0.40, 0.37, 0.42), (0, 0, 1.77), 0.10), "skin", weight="Head")
    p.add(box((0.30, 0.10, 0.10), (0, -0.12, 1.60), 0.045), "skin", weight="Head")
    face(p, 1.80, 0.40, 0.183, (0.062, 0.07, 0.058), "pink")
    for s in (1, -1):
        p.add(box((0.13, 0.04, 0.035), (s * 0.08, -0.20, 1.885), 0.012, (0, s * 0.35, 0)), "cream", weight="Head")
        p.add(tube([(s * 0.005, -0.225, 1.665), (s * 0.08, -0.225, 1.65), (s * 0.15, -0.21, 1.665),
                    (s * 0.19, -0.19, 1.71)], [0.035, 0.036, 0.025, 0.008], 8), "cream", weight="Head")
        p.add(box((0.06, 0.18, 0.13), (s * 0.19, 0.06, 1.80), 0.025), "cream", weight="Head")
    # Gece takkesi ve ponponu
    p.add(ring(0.20, 0.045, (0, 0, 1.94), 12, squash=(1, 0.95)), "white", weight="Head")
    p.add(tube([(0, 0, 1.93), (0, 0.01, 2.06), (0.06, 0.04, 2.17), (0.18, 0.08, 2.17), (0.28, 0.11, 2.06)],
               [0.195, 0.165, 0.115, 0.07, 0.03], 10), "blue", weight="Head")
    p.add(ball(0.055, (0.295, 0.115, 2.01), 8, 6), "white", weight="Head")
    p.build(armature=rig)


def cat():
    bones = {
        "Hips": ((0, 0.17, 0.27), (0, 0.04, 0.28), None),
        "Spine": ((0, 0.04, 0.28), (0, -0.10, 0.28), "Hips"),
        "Chest": ((0, -0.10, 0.28), (0, -0.21, 0.31), "Spine"),
        "Neck": ((0, -0.21, 0.31), (0, -0.25, 0.37), "Chest"),
        "Head": ((0, -0.25, 0.37), (0, -0.42, 0.40), "Neck"),
    }
    tail = [(0, 0.24, 0.30), (0, 0.32, 0.35), (0, 0.36, 0.44), (0, 0.35, 0.53), (0, 0.30, 0.60)]
    for i in range(4):
        bones[f"Tail{i + 1}"] = (tail[i], tail[i + 1], f"Tail{i}" if i else "Hips")
    for side, s in (("Left", 1), ("Right", -1)):
        for part, y, parent in (("Front", -0.17, "Chest"), ("Back", 0.17, "Hips")):
            x = s * 0.075
            n = side + part
            bones[n + "UpperLeg"] = ((x, y, 0.24), (x, y + 0.01, 0.13), parent)
            bones[n + "LowerLeg"] = ((x, y + 0.01, 0.13), (x, y, 0.04), n + "UpperLeg")
            bones[n + "Paw"] = ((x, y, 0.04), (x, y - 0.06, 0.02), n + "LowerLeg")
    rig = skeleton("Skeleton", bones)
    p = Part("Body")
    ys = [0.27, 0.23, 0.12, 0.0, -0.12, -0.21, -0.27]
    rs = [0.04, 0.10, 0.125, 0.118, 0.122, 0.105, 0.05]
    zs = [0.27, 0.27, 0.27, 0.275, 0.28, 0.30, 0.32]
    flip = spread(1, [(-0.24, "Neck"), (-0.12, "Chest"), (-0.02, "Spine"), (0.12, "Hips")])
    p.add(tube([(0, y, z) for y, z in zip(ys, zs)], rs, 12), "orange", weight=flip)
    for y, r in ((0.13, 0.128), (0.05, 0.124), (-0.03, 0.122)):  # sırt çizgileri
        p.add(box((0.15, 0.035, 0.03), (0, y, 0.272 + r - 0.012), 0.008), "orange_dark", weight=flip)
    p.add(ball((0.085, 0.06, 0.09), (0, -0.225, 0.285), 10, 6), "white", weight="Chest")
    p.add(tube([(0, 0.20, 0.28)] + tail, [0.03, 0.032, 0.032, 0.03, 0.028, 0.024], 8), "orange",
          weight=lambda v: _nearest_tail(v, tail))
    p.add(ball((0.032, 0.032, 0.035), tail[-1], 8, 6), "white", weight="Tail4")
    for side, s in (("Left", 1), ("Right", -1)):
        for part, y in (("Front", -0.17), ("Back", 0.17)):
            n, x = side + part, s * 0.075
            w = chain(2, [(0, n + "Paw"), (0.05, n + "LowerLeg"), (0.13, n + "UpperLeg")], 0.02)
            p.add(tube([(x, y, z) for z in (0.03, 0.09, 0.13, 0.17, 0.26)],
                       [0.033, 0.033, 0.036, 0.042, 0.055], 8), "orange", weight=w)
            p.add(box((0.075, 0.10, 0.045), (x, y - 0.015, 0.0225), 0.018), "white", weight=n + "Paw")
    cat_head(p, (0, -0.33, 0.42), True, "Head")
    p.build(armature=rig)


def _nearest_tail(v, tail):
    k = sorted(((v - type(v)(tail[i])).length, i) for i in range(4))
    (a, i), (b, j) = k[0], k[1]
    total = a + b
    return {f"Tail{i + 1}": b / total, f"Tail{j + 1}": a / total}


def cat_head(p, at, awake, weight=None):
    x, y, z = at
    p.add(box((0.25, 0.20, 0.19), at, 0.055), "orange", weight=weight)
    for s in (1, -1):
        p.add(lathe([(0.052, 0), (0.0, 0.10)], 4, (x + s * 0.082, y + 0.01, z + 0.08), (0, s * 0.18, 0), (1, 0.6)),
              "orange", weight=weight)
        p.add(lathe([(0.03, 0), (0.0, 0.065)], 4, (x + s * 0.083, y - 0.012, z + 0.087), (0, s * 0.18, 0), (1, 0.6)),
              "pink", weight=weight)
        p.add(ball((0.038, 0.03, 0.028), (x + s * 0.028, y - 0.098, z - 0.04), 8, 6), "white", weight=weight)
        if awake:
            p.add(ball((0.03, 0.014, 0.034), (x + s * 0.062, y - 0.097, z + 0.018), 10, 6), "yellow",
                  weight=weight, flat=True)
            p.add(ball((0.009, 0.01, 0.027), (x + s * 0.06, y - 0.107, z + 0.018), 6, 5), "black",
                  weight=weight, flat=True)
        else:
            p.add(tube([(x + s * (0.062 + k), y - 0.1015, z + 0.008 + h) for k, h in
                        ((-0.03, 0.008), (-0.012, -0.004), (0.012, -0.004), (0.03, 0.008))], 0.006, 5),
                  "black", weight=weight, flat=True)
        for k in (0, 1):  # bıyık
            p.add(box((0.10, 0.004, 0.005), (x + s * 0.115, y - 0.10, z - 0.032 - 0.02 * k), 0,
                      (0, s * (0.12 + 0.18 * k), 0)), "white", weight=weight)
    p.add(ball((0.016, 0.012, 0.011), (x, y - 0.127, z - 0.018), 6, 5), "pink", weight=weight)
    for k in (-1, 0, 1):
        p.add(box((0.018, 0.09, 0.02), (x + k * 0.034, y - 0.02, z + 0.088), 0.005), "orange_dark", weight=weight)


def cat_sleeping():
    p = Part("cat_sleeping")
    pts, rs = [], []
    for i in range(11):
        a = pi * (0.05 + 1.35 * i / 10)
        pts.append((cos(a) * 0.17, sin(a) * 0.15, 0.115))
        rs.append([0.07, 0.105, 0.12, 0.125, 0.125, 0.125, 0.125, 0.125, 0.12, 0.10, 0.06][i])
    p.add(tube(pts, rs, 12, 0.92), "orange")
    for i in (2, 4, 6, 8):
        a = pi * (0.05 + 1.35 * i / 10)
        arc = [(cos(a) * (0.17 + sin(k) * 0.121), sin(a) * (0.15 + sin(k) * 0.121), 0.115 + cos(k) * 0.112)
               for k in (-0.7, -0.35, 0, 0.35, 0.7)]
        p.add(tube(arc, [0.006, 0.015, 0.017, 0.015, 0.006], 6), "orange_dark")
    tail = []
    for i in range(8):
        a = pi * (1.35 + 0.62 * i / 7)
        tail.append((cos(a) * 0.23, sin(a) * 0.245, 0.04))
    p.add(tube(tail, [0.045, 0.04, 0.036, 0.034, 0.033, 0.032, 0.03, 0.024], 8), "orange")
    p.add(ball(0.036, tail[-1], 8, 6), "white")
    p.add(box((0.075, 0.12, 0.05), (0.02, -0.12, 0.03), 0.02, (0, 0, 0.4)), "white")
    cat_head(p, (0.10, -0.09, 0.135), False)
    p.build()


# --- Şapkalar: Head kemiğine takılır, başlangıç noktası başın tepesi (1,85 m) ---

def hats():
    def beanie():
        p = Part("hat_beanie")
        p.add(lathe([(0.225, -0.10), (0.235, -0.06), (0.225, -0.01)], 14, squash=(1, 0.94)), "charcoal")
        p.add(lathe([(0.215, -0.02), (0.19, 0.06), (0.12, 0.12), (0, 0.145)], 14, squash=(1, 0.94)), "black")
        return [p]

    def bowler():
        p = Part("hat_bowler")
        p.add(lathe([(0.30, -0.075), (0.31, -0.055), (0.20, -0.055)], 16, squash=(1, 0.95)), "charcoal")
        p.add(lathe([(0.215, -0.06), (0.21, 0.02), (0.17, 0.09), (0.09, 0.125), (0, 0.13)], 16, squash=(1, 0.94)), "charcoal")
        p.add(lathe([(0.221, -0.055), (0.219, -0.01)], 16, squash=(1, 0.94)), "red")
        return [p]

    def top():
        p = Part("hat_top")
        p.add(lathe([(0.30, -0.07), (0.31, -0.05), (0.2, -0.05)], 16, squash=(1, 0.95)), "black")
        p.add(lathe([(0.215, -0.06), (0.205, 0.10), (0.235, 0.29), (0.22, 0.30)], 16, squash=(1, 0.94)), "black")
        p.add(lathe([(0.219, -0.05), (0.216, 0.02)], 16, squash=(1, 0.94)), "purple")
        return [p]

    def bandana():
        p = Part("hat_bandana")
        p.add(lathe([(0.222, -0.09), (0.224, -0.03), (0.17, 0.035), (0, 0.055)], 14, squash=(1, 0.94)), "red")
        p.add(ball(0.04, (0.0, 0.225, -0.06), 8, 6), "red_dark")
        for s in (1, -1):
            p.add(box((0.07, 0.02, 0.15), (s * 0.05, 0.245, -0.14), 0.008, (0.15, -s * 0.35, 0)), "red")
        for a in range(5):
            t = -pi / 2 + (a - 2) * 0.45
            p.add(ball((0.016, 0.016, 0.016), (cos(t) * 0.222, sin(t) * 0.209, -0.05), 6, 4), "white")
        return [p]

    def propeller():
        p = Part("hat_propeller")
        for i, c in enumerate(("red", "yellow", "blue", "green")):
            verts, faces = lathe([(0.222, -0.08), (0.215, -0.01), (0.16, 0.06), (0, 0.095)], 16, squash=(1, 0.94))
            keep = [f for f in faces if len(f) < 5 and
                    int((atan2(sum(verts[k].y for k in f), sum(verts[k].x for k in f)) % (2 * pi)) // (pi / 2)) == i]
            used = sorted({k for f in keep for k in f})
            p.add(([verts[k] for k in used], [[used.index(k) for k in f] for f in keep]), c)
        p.add(box((0.26, 0.13, 0.025), (0, -0.25, -0.065), 0.01), "blue")
        p.add(cylinder(0.01, 0.07, (0, 0, 0.09), 6), "steel", "metal")
        blade = Part("propeller", (0, 0, 0.16))
        for s in (1, -1):
            blade.add(box((0.15, 0.05, 0.012), (s * 0.08, 0, 0.16), 0.004, (s * 0.35, 0, 0)), "yellow")
        blade.add(ball(0.02, (0, 0, 0.165), 8, 5), "red")
        return [p, blade]

    return {"hat_beanie": beanie, "hat_bowler": bowler, "hat_top": top,
            "hat_bandana": bandana, "hat_propeller": propeller}
