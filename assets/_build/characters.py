"""İnsanların ortak kemikleri ve parmaklı eli. İskelet adları Godot'nun insansı profiline uyar."""
from math import copysign, cos, pi, sin

from shapes import Vector, ball, cylinder, lathe, loft, tube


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


# Hırsızın parmakları, sol elde: kök, orta eklem ve uç (x, y), sonra kalınlık. Yükseklikleri kolunkidir.
# Kemikler de ağ da buradan çıkar; animation/ duruşları bu ölçülere göre yazar.
FINGERS = {
    "Index": ((0.845, -0.048), (0.890, -0.048), (0.930, -0.048), 0.0150),
    "Middle": ((0.850, -0.016), (0.900, -0.016), (0.944, -0.016), 0.0155),
    "Ring": ((0.845, 0.016), (0.890, 0.016), (0.931, 0.016), 0.0150),
    "Little": ((0.838, 0.047), (0.874, 0.047), (0.907, 0.047), 0.0132),
    "Thumb": ((0.765, -0.050), (0.805, -0.090), (0.838, -0.120), 0.0172),
}


def finger_joints(z):
    """(taraf, yön, ad, eklemler, kalınlık) - iki elin on parmağı."""
    for side, s in (("Left", 1), ("Right", -1)):
        for name, (*joints, r) in FINGERS.items():
            yield side, s, name, [Vector((s * x, y, z)) for x, y in joints], r


def finger_bones(z):
    bones = {}
    for side, _, name, (root, middle, tip), _ in finger_joints(z):
        bones[f"{side}{name}Proximal"] = (root, middle, side + "Hand")
        bones[f"{side}{name}Distal"] = (middle, tip, f"{side}{name}Proximal")
    return bones


def oval(at, side, up, wide, high, sides=10, square=1.0):
    """Yola dik kesit. square 1 elips, küçüldükçe köşeli."""
    points = []
    for i in range(sides):
        a = 2 * pi * (i + 0.5) / sides
        x, y = (copysign(abs(q) ** square, q) for q in (cos(a), sin(a)))
        points.append(at + side * (x * wide) + up * (y * high))
    return points


def finger(p, side, name, joints, r, up, shade):
    """Kesik eldivenli parmak: kökü siyah, ortası ve ucu ten, tırnaklı. Her bölüm tek kemiğe bağlıdır; eklemi
    yarım küre doldurur, böylece parmak ne kadar kıvrılırsa kıvrılsın köşe yuvarlak kalır, ezilmez."""
    root, middle, tip = joints
    first, second = f"{side}{name}Proximal", f"{side}{name}Distal"
    long, end = (middle - root).length, (tip - middle).length
    cut = long * 0.60
    near, far = (middle - root) / long, (tip - middle) / end

    def rounds(start, way, profile, color, bone):
        """profile: (eklemden uzaklık, kalınlığın katı); 0 kat sivri uçtur."""
        across = way.cross(up).normalized()
        lift = across.cross(way)
        p.add(loft([oval(start + way * t, across, lift, r * k * 0.93, r * k) if k else [start + way * t] for t, k in profile]),
              color, weight=bone, shade=shade, flat=color == "skin")  # renk geçişi, kıvrılan eklemde yama gibi dururdu

    rounds(root, near, [(-1.09 * r, 0), (-0.77 * r, 0.77), (0, 1.09), (cut - 0.005, 1.06), (cut - 0.004, 1.13), (cut, 1.13), (cut, 0.9)],
           "black", first)
    rounds(root, near, [(cut - 0.004, 0.97), (long, 1), (long + 0.5 * r, 0.87), (long + 0.87 * r, 0.5), (long + r, 0)], "skin", first)
    rounds(middle, far, [(0, 0.965), (end * 0.55, 0.94), (end - r * 0.65, 0.80), (end - r * 0.2, 0.47), (end, 0)], "skin", second)
    across = far.cross(up).normalized()
    lift = across.cross(far)
    nail = [oval(tip - far * (r * back) + lift * (r * high), across, lift, r * wide, r * thick, 8)
            for back, high, wide, thick in ((1.38, 0.78, 0.55, 0.24), (0.58, 0.72, 0.62, 0.26), (0.26, 0.66, 0.44, 0.12))]
    p.add(loft(nail), "cream", weight=second, flat=True)


def gloved_hand(p, side, s, wrist, z):
    """Avuç, bilek kayışı ve beş parmak. Kesitler: (bilekten uzaklık, yarım genişlik, yarım kalınlık, parmak kökü kavisi)."""
    hand, shade = side + "Hand", (z - 0.035, z + 0.03)
    front, up = Vector((0, 1, 0)), Vector((0, 0, 1))

    def palm(rows, color):
        sections = []
        for x, wide, high, bow in rows:
            edge = oval(Vector((0, 0, z)), front, up, wide, high, 14, 0.72)
            sections.append([v + Vector((s * (wrist + x - bow * ((v.y + 0.016) / 0.07) ** 2), 0, 0)) for v in edge])
        p.add(loft(sections), color, weight=hand, shade=shade)

    palm([(-0.010, 0.044, 0.036, 0), (0.028, 0.046, 0.034, 0), (0.050, 0.056, 0.031, 0), (0.080, 0.0635, 0.029, 0),
          (0.112, 0.0655, 0.0255, 0.006), (0.137, 0.0645, 0.0195, 0.010), (0.147, 0.060, 0.010, 0.010)], "black")
    palm([(0.028, 0.049, 0.037, 0), (0.044, 0.055, 0.0355, 0)], "charcoal")
    p.add(cylinder(0.0085, 0.006, (s * (wrist + 0.036), 0, z + 0.034), 8), "gold", "metal", weight=hand)
    for y in (-0.032, 0, 0.0315):  # elin sırtındaki dikişler, parmak aralarına doğru
        p.add(tube([(s * (wrist + x), y * k, z + h) for x, k, h in ((0.064, 0.72, 0.0285), (0.090, 0.86, 0.0275), (0.116, 1, 0.0235))],
                   [0.0012, 0.0030, 0.0012], 4), "charcoal", weight=hand, flat=True)
    for _, way, name, joints, r in finger_joints(z):
        if way != s:
            continue
        thumb = name == "Thumb"
        finger(p, side, name, joints, r, Vector((-s * 0.39, -0.39, 0.83)) if thumb else up, shade)
        if not thumb:  # parmak kökündeki boğum
            p.add(lathe([(0.020, 0), (0.0173, 0.0055), (0.010, 0.0095), (0, 0.011)], 10, joints[0] + Vector((-s * 0.006, 0, 0.0125)),
                        squash=(1, 0.73)), "black", weight=hand, shade=shade)
    # Başparmağın kökündeki etli yer, parmakla birlikte yarım döner
    p.add(ball((0.040, 0.026, 0.020), (s * (wrist + 0.066), -0.040, z - 0.0115), 10, 5, (0, 0, -s * 0.6)), "black",
          weight=lambda v: {hand: 0.6, side + "ThumbProximal": 0.4}, shade=shade)
