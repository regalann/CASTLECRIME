"""Şato sahibi ve on geceliği. Gövdesi hep aynıdır; şatosu geceliğinin desenini, terliğini ve başlığını değiştirir.

Kemikler characters.py'den gelir, kumaş ve yüz folk.py ile boyanır. Gözlerin ve ağzın yeri animation/ ile ortaktır
(owner_view.gd: göz kapağı ve konuşan ağız bunların üstüne oturur).
"""
from math import atan2, cos, hypot, pi, sin

from characters import human_bones, oval, spread
from folk import (Outfit, Skull, bare, fade, fluff, mix, patch, rgb, rib, ribbon, seated, sheet, smooth_path, spun, star, stitches, tuft, wave)
from pelt import scallop
from shapes import Part, Vector, ball, chain, cylinder, lathe, loft, ring, skeleton, slab, tube

TAU = 2 * pi
D = dict(hips=0.86, spine=1.02, chest=1.20, neck=1.48, head=1.56, top=1.98, arm_z=1.37,
         arm_x=(0.06, 0.25, 0.53, 0.79, 0.98), leg_x=0.12, knee=0.46, ankle=0.10)
FLAT = (1, 0.92)
# Alnı dar, yanakları ve gıdısı dolgun
BEND = lambda k: (1 - 0.05 * fade(k, 0.1, 1.0) + 0.045 * (1 - fade(abs(k + 0.42), 0.10, 0.50)) - 0.13 * fade(-k, 0.72, 1.0),
                  1 + 0.075 * (1 - fade(abs(k + 0.66), 0.12, 0.42)) - 0.05 * fade(-k, 0.85, 1.0))
HEAD = Skull((0, 0, 1.770), (0.198, 0.183, 0.210), 3.1, BEND)
EYE = 1.80
HAIR, BEARD = "#efe6d2", "#f3ebd9"


# Şatosuna göre kumaş, süs ve terlik rengi
OUTFITS = {
    "": ("white", "blue", "blue_dark"), "goose_manor": ("cream", "green", "leather"),
    "clock_tower": ("stone", "bronze", "wood_dark"), "portrait_house": ("teal", "red", "red_dark"),
    "opera_castle": ("red_dark", "gold", "black"), "pirate_fort": ("cream", "red", "black"),
    "ice_castle": ("blue", "white", "blue_dark"), "toy_castle": ("yellow", "pink", "green"),
    "alchemist_castle": ("purple", "teal", "green_dark"), "dragon_castle": ("orange_dark", "charcoal", "iron"),
}


# --- Geceliğin desenleri: (u, w) kumaşın üstündeki yer, metre ---

def _cell(u, w, size, shift=0.5):
    """Desenin tekrarı: karenin ortasına göre yer ve karenin sırası."""
    row = w / size // 1
    x = u / size + (shift if int(row) % 2 else 0.0)
    return (x % 1 - 0.5) * size, (w / size % 1 - 0.5) * size, int(x // 1), int(row)


def _moon(x, y, r):
    return (1 - fade(hypot(x, y), r * 0.92, r * 1.06)) * fade(hypot(x - r * 0.42, y - r * 0.18), r * 0.78, r * 0.92)


def _gear(x, y, r):
    a = atan2(y, x)
    edge = r * (1 + 0.16 * fade(sin(a * 8), -0.35, 0.35))
    return (1 - fade(hypot(x, y), edge * 0.95, edge * 1.05)) * fade(hypot(x, y), r * 0.34, r * 0.44)


def _flake(x, y, r):
    a, far = atan2(y, x), hypot(x, y)
    a = (a / (pi / 3) % 1 - 0.5) * pi / 3
    along, off = far * cos(a), abs(far * sin(a))
    arm = 1 - fade(off, 0.0012, 0.0030)
    twig = (1 - fade(abs(off - (along - r * 0.48) * 0.9), 0.0010, 0.0028)) * fade(along, r * 0.48, r * 0.52) * (1 - fade(along, r * 0.76, r * 0.82))
    return max(arm * (1 - fade(along, r * 0.94, r)), twig)


def _pajama(c, u, w):
    x = (u / 0.052 % 1 - 0.5) * 0.052
    c = mix(c, "#9cc0e6", 0.75 * (1 - fade(abs(x), 0.0040, 0.0058)) + 0.55 * (1 - fade(abs(abs(x) - 0.0095), 0.0008, 0.0020)))
    x, y, i, j = _cell(u + 0.026, w, 0.104)
    return mix(c, "#3f7fc4", 0.9 * (_moon(x, y, 0.017) if (i + j) % 2 else star(x, y, 0.016)))


def _gingham(c, u, w):
    a, b = fade(sin(u * TAU / 0.056), -0.12, 0.12), fade(sin(w * TAU / 0.056), -0.12, 0.12)
    return mix(mix(c, "#8fc48c", 0.62 * a), "#6fae72", 0.62 * b)


def _gears(c, u, w):
    c = mix(c, "#a3b0b8", 0.8 * (1 - fade(abs((u / 0.030 % 1 - 0.5) * 0.030), 0.0010, 0.0024)))
    x, y, i, j = _cell(u, w, 0.105)
    return mix(c, "#b5713c" if (i + j) % 2 else "#e0a94a", 0.92 * _gear(x, y, 0.024 if (i + j) % 2 else 0.018))


def _splats(c, u, w):
    paints = ("#e5484d", "#f4d35e", "#f1ece0", "#3f7fc4", "#e58a3a", "#b06bd0")
    for size, seed in ((0.115, 0), (0.083, 5)):
        x, y, i, j = _cell(u + 0.03 * seed, w, size, 0.37)
        pick = (i * 7 + j * 13 + seed) % 11
        x += 0.016 * sin(pick * 2.3)
        y += 0.016 * cos(pick * 3.1)
        a = atan2(y, x)
        r = (0.012 + 0.0012 * pick) * (1 + 0.20 * sin(a * 5 + pick) + 0.12 * sin(a * 9 + 2 * pick))
        spot = 1 - fade(hypot(x, y), r * 0.92, r * 1.08)
        for k in range(3):  # sıçrayan damlalar
            q = pick + 2.1 * k
            spot = max(spot, 1 - fade(hypot(x - cos(q) * r * 1.7, y - sin(q) * r * 1.7), 0.0022, 0.0038))
        c = mix(c, paints[pick % 6], 0.95 * spot)
    return c


def _brocade(c, u, w):
    x, y, i, j = _cell(u, w, 0.090)
    far = abs(x) + abs(y)
    line = 1 - fade(abs(far - 0.045), 0.0014, 0.0034)
    a = atan2(y, x)
    leaf = 1 - fade(hypot(x, y) - 0.016 * abs(cos(2 * a)) ** 0.7 - 0.004, 0.0, 0.003)
    c = mix(c, "#6d1c27", 0.45 * fade(sin(u * TAU / 0.012) * sin(w * TAU / 0.012), 0.1, 0.5))
    return mix(c, "#e2ab3d", 0.85 * max(line, leaf))


def _sailor(c, u, w):
    return mix(c, "#c8393f", 0.92 * fade(sin(w * TAU / 0.092 + 0.6), -0.06, 0.06))


def _snow(c, u, w):
    x, y, i, j = _cell(u, w, 0.092)
    return mix(c, "#f4f8ff", 0.95 * (_flake(x, y, 0.030) if (i + j) % 2 else 1 - fade(hypot(x, y), 0.0042, 0.0060)))


def _dots(c, u, w):
    x, y, i, j = _cell(u, w, 0.076)
    paint = ("#e5738a", "#4c9a58", "#3f7fc4", "#e58a3a")[(i * 3 + j) % 4]
    c = mix(c, paint, 0.92 * (1 - fade(hypot(x, y), 0.0165, 0.0190)))
    return mix(c, "#fff3c4", 0.6 * (1 - fade(hypot(x + 0.006, y - 0.006), 0.0025, 0.0055)))


def _night(c, u, w):
    x, y, i, j = _cell(u, w, 0.098)
    c = mix(c, "#5d3a86", 0.35 * fade(sin(u * 21) + sin(w * 17 + u * 9), -0.6, 1.2))
    big = _moon(x, y, 0.024) if (i + 2 * j) % 3 == 0 else star(x, y, 0.024 if (i + j) % 2 else 0.016)
    x, y, *_ = _cell(u + 0.049, w + 0.02, 0.049)
    return mix(c, "#f7dc6f", max(0.95 * big, 0.6 * (1 - fade(hypot(x, y), 0.0016, 0.0030))))


def _scales(c, u, w):
    size = 0.052
    edge = scallop(-w, u, size)
    row = -w / size % 1
    return mix(mix(c, "#7d3a18", 0.85 * edge), "#efa35a", 0.45 * (1 - edge) * fade(row, 0.75, 0.2))


CLOTHS = {"": _pajama, "goose_manor": _gingham, "clock_tower": _gears, "portrait_house": _splats, "opera_castle": _brocade, "pirate_fort": _sailor,
          "ice_castle": _snow, "toy_castle": _dots, "alchemist_castle": _night, "dragon_castle": _scales}
BASES = {"clock_tower": "#6f7c85", "opera_castle": "#96303c", "dragon_castle": "#c9692c", "toy_castle": "#f6d863", "": "#f6f2e8"}


# --- Baş ---

def _skin(v, n):
    color = rgb("skin") * 0.97
    front = fade(-v.y, 0.03, 0.11)
    x = abs(v.x)
    color = mix(color, "#ea8a80", 0.55 * front * (1 - fade(hypot(x - 0.128, (v.z - 1.705) * 1.1), 0.014, 0.056)))
    for k, z in enumerate((1.872, 1.893, 1.914)):  # alın kırışıkları
        line = abs(v.z - z - 0.10 * x * x + 0.0035 * sin(v.x * 34 + k))
        color = mix(color, "#c07f5c", 0.55 * front * (1 - fade(line, 0.0008, 0.0030)) * (1 - fade(x, 0.070 - 0.012 * k, 0.095 - 0.012 * k)))
    for s, r, k in ((1, 0.066, 0.75), (1, 0.078, 0.45)):  # göz altı torbaları
        far = hypot(x - 0.075, (v.z - (EYE - 0.004)) * 0.94)
        color = mix(color, "#c5806a", k * front * (1 - fade(abs(far - r), 0.0010, 0.0036)) * fade(EYE - 0.030 - v.z, 0.0, 0.016) * (1 - fade(x, 0.112, 0.130)))
    fold = abs(v.z - 1.600 - 0.9 * v.x * v.x)  # gıdı
    color = mix(color, "#c07f5c", 0.45 * front * (1 - fade(fold, 0.001, 0.0045)) * (1 - fade(x, 0.070, 0.10)))
    return mix(color, "#c98a63", 0.35 * (1 - fade(v.z, 1.565, 1.60)))


def _strands(color, dark, a):
    """a boyunca akan kıl demetleri."""
    k = 0.5 + 0.5 * sin(a) * 0.7 + 0.15 * sin(a * 2.7 + 1.0)
    return mix(dark, color, fade(k, 0.10, 0.75))


def _head(o):
    o.wear(HEAD.skin(28, 14), _skin, "Head", zoom=1.45, veil=0.6)
    # Kulakların çevresinden enseye dolanan pamuk gibi saç; önde derinin altındadır
    def puff(a, t):
        behind = fade(sin(a), -0.32, -0.05)
        return -0.006 + behind * (0.016 + 0.026 * abs(sin(a * 5.5 + 0.5 + 0.6 * (t > 0.5))) * abs(sin(t * pi * 2 + 0.3))) * (0.35 + 0.65 * sin(pi * min(max(t, 0.06), 0.94)))
    low = lambda a: 1.655 + 0.020 * abs(sin(a * 4)) + 0.05 * (1 - fade(sin(a), 0.0, 0.5))
    o.wear(HEAD.band(low, lambda a: 1.905, puff, 44, 5, inside=-0.010), lambda v, n: fluff(HAIR, v), "Head")
    o.wear(spun([(0.098, 1.44), (0.097, 1.52), (0.104, 1.61)], 20), lambda v, n: mix(rgb("skin") * 0.88, "#b4774f", 0.5 * (1 - fade(abs(v.z - 1.545), 0.001, 0.005))), "Neck", veil=0.45)
    for s in (1, -1):
        eye = Vector((s * 0.075, -0.183, EYE))

        def white(v, n, eye=eye):
            color = mix("#fbf8f0", "#c9c0c8", 0.65 * fade(v.z - eye.z, 0.018, 0.062))
            red = fade(sin(atan2(v.z - eye.z, v.x - eye.x) * 9 + 1), 0.86, 0.98) * fade(hypot(v.x - eye.x, v.z - eye.z), 0.036, 0.050)  # uykusuzluk
            return mix(color, "#e39a90", 0.40 * red + 0.30 * (1 - fade(v.z - eye.z, -0.062, -0.042)))
        o.wear(ball((0.055, 0.030, 0.065), eye, 18, 9), white, "Head", zoom=1.7, plain=True)
        seen = Vector((s * 0.066, -0.209, EYE - 0.005))
        o.wear(ball((0.022, 0.014, 0.030), seen, 14, 6), lambda v, n, seen=seen: mix("#4d6f8f", "#1d1b22", fade(1 - hypot((v.x - seen.x) / 0.022, (v.z - seen.z) / 0.030), 0.08, 0.22)), "Head", zoom=1.9, plain=True)
        for dx, dz, r in ((0.0075, 0.0125, 0.0062), (-0.0065, -0.0120, 0.0034)):
            o.wear(ball((r, r * 0.5, r * 1.15), (seen.x + dx, -0.2195, seen.z + dz), 9, 5), "#ffffff", "Head", plain=True)
        # Çalı gibi kaş: dışa doğru kalkan kıl demetleri
        brow = smooth_path([Vector((s * x, HEAD.front(x, min(z, 1.90), 0.012), z)) for x, z in ((0.018, 1.8800), (0.048, 1.8960), (0.084, 1.8980), (0.118, 1.8840), (0.150, 1.8700))], 9)
        radii = [0.008, 0.0165, 0.0185, 0.0205, 0.0190, 0.0195, 0.0155, 0.0110, 0.0030]
        o.wear(tube(brow, radii, 10, 0.80), lambda v, n, t, a: _strands(BEARD, "#c4b08c", a * 5 + t * 150), "Head", zoom=1.3, along=True)
        # Kulak
        at = Vector((s * 0.207, 0.005, 1.770))

        def ear(v, n, at=at, s=s):
            y, z = (v.y - at.y) / 0.045, (v.z - at.z) / 0.062
            deep = (1 - fade(hypot(y + 0.10, z * 0.9 - 0.12), 0.42, 0.72)) * fade(n.x * s, 0.2, 0.6)
            return mix(mix(rgb("skin") * 0.95, "#e58a97", 0.55), "#a8505a", 0.60 * deep)
        o.wear(ball((0.028, 0.045, 0.062), at, 12, 8, (0, s * 0.10, s * 0.28)), ear, "Head", zoom=1.6)
        rim = [at + Vector((s * (0.017 + 0.004 * sin(q)), 0.004 + 0.040 * cos(q), 0.056 * sin(q))) for q in (-0.9 + 0.62 * k for k in range(7))]
        o.wear(tube(rim, [0.0050, 0.0085, 0.0095, 0.0098, 0.0095, 0.0085, 0.0050], 7), lambda v, n: mix("skin", "#e58a97", 0.45), "Head", zoom=1.3)
        o.wear(tuft((0.013, 0.012, 0.015), at + Vector((s * 0.020, -0.010, -0.004)), 9, 6, 0.25, s), lambda v, n: fluff(HAIR, v), "Head")  # kulağından çıkan kıllar
        # Bıyık: burnun altından yana açılır, ucu yukarı kıvrılır
        path = [(0.002, -0.224, 1.672), (0.040, -0.238, 1.654), (0.088, -0.232, 1.649), (0.136, -0.214, 1.664), (0.172, -0.196, 1.696), (0.184, -0.190, 1.730), (0.166, -0.192, 1.748), (0.150, -0.196, 1.736)]
        curl = smooth_path([Vector((s * x, y, z)) for x, y, z in path], 14)
        thick = smooth_path([Vector((r, 0, 0)) for r in (0.022, 0.0370, 0.0365, 0.0280, 0.0190, 0.0125, 0.0085, 0.0035)], 14)

        hairs = lambda v, n, t, a: _strands(BEARD, "#c4b08c", a * 9 + 1.6 * sin(t * 30))
        o.wear(tube(curl, [q.x for q in thick], 12, 0.92), hairs, "Head", zoom=1.4, along=True)

    def nose(v, n):
        color = mix("pink", "#d9606c", 0.45 * fade(-v.y, 0.235, 0.28))
        shine = 1 - fade(hypot(v.x + 0.017, v.z - 1.741), 0.004, 0.015)
        return mix(mix(color, "#b35560", 0.40 * fade(1.712 - v.z, 0.0, 0.045)), "#ffe0dc", 0.65 * shine * fade(-v.y, 0.23, 0.26))
    o.wear(ball((0.062, 0.070, 0.058), (0, -0.218, 1.715), 18, 10), nose, "Head", zoom=1.5)
    chin = smooth_path([Vector((x, HEAD.front(x, z, 0.0015), z)) for x, z in ((-0.030, 1.6085), (0.0, 1.6020), (0.030, 1.6085))], 5)
    o.wear(tube(chin, [0.001, 0.003, 0.0035, 0.003, 0.001], 6), "#cf8f69", "Head")


# --- Gecelik ---

def _body(o, castle, upper, gown):
    cloth, trim, _ = OUTFITS[castle]
    base, pattern = rgb(BASES.get(castle, cloth)), CLOTHS[castle]
    edge = [(0.345, 0.405), (0.352, 0.430), (0.346, 0.520), (0.340, 0.620), (0.336, 0.720), (0.336, 0.820), (0.341, 0.910), (0.342, 0.990), (0.334, 1.080), (0.316, 1.170),
            (0.292, 1.250), (0.270, 1.320), (0.246, 1.385), (0.205, 1.440), (0.150, 1.474), (0.092, 1.492)]

    def folds(a, r, z):
        deep = 0.042 * (1 - fade(z, 0.40, 1.00))
        return r * (1 - 0.35 * deep + deep * (sin(a * 9 + 0.6) + 0.4 * sin(a * 4 + 2.0)) * 0.75)

    def fabric(v, n):
        t = atan2(v.x, -v.y / 0.92)
        c = pattern(base, t / TAU * 2.10, v.z) * (0.97 + 0.04 * sin(t * 330) * sin(v.z * 900))
        a = atan2(v.y / 0.92, v.x)  # kıvrımların dibi koyu
        return c * (1 - 0.13 * (1 - fade(v.z, 0.40, 1.05)) * fade(-sin(a * 9 + 0.6), 0.1, 1.0))
    arm = lambda v: 1 - 0.7 * fade(v.z, 1.20, 1.30) * fade(abs(v.x), 0.14, 0.22)
    lining = [(0.0, 0.600), (0.150, 0.596), (0.290, 0.560), (0.334, 0.450)]  # yatarken eteğin içi boş görünmesin
    o.wear(spun(lining + edge, 36, None, FLAT, folds), fabric, gown, zoom=0.92, veil=lambda v: arm(v) * (0.45 + 0.55 * fade(v.z, 0.44, 0.60)))
    # Eteğin danteli: dilimli, delikli
    t0 = rgb(trim)
    lace = lambda v, n: mix(t0 * (0.92 + 0.08 * rib(atan2(v.y, v.x), TAU / 36)), "#ffffff" if castle != "ice_castle" else "#8db7e6",
                            0.85 * (1 - fade(hypot((atan2(v.y, v.x) / (TAU / 36) % 1 - 0.5) * 0.060, v.z - 0.401), 0.0050, 0.0080)))
    ruffle = lambda a, r, z: folds(a, r, 0.42) * (1 + 0.010 * cos(a * 36) * fade(0.45 - z, 0.0, 0.05))
    skirt = spun([(0.344, 0.452), (0.3575, 0.449), (0.3640, 0.425), (0.3690, 0.396), (0.3700, 0.384), (0.3560, 0.386), (0.345, 0.410)], 64, None, FLAT, ruffle)
    skirt = [v + Vector((0, 0, -0.012 * abs(cos(atan2(v.y, v.x) * 18)) * fade(0.42 - v.z, 0.0, 0.03))) for v in skirt[0]], skirt[1]
    o.wear(skirt, lace, gown)
    # Önündeki düğmeli pat
    front = lambda z: max(0.092, _along(edge, z))
    def place(u, w):
        z = 0.985 + 0.500 * w - 0.016 * (1 - abs(2 * u - 1)) * (w == 0)
        r = front(z)
        x = (u - 0.5) * 0.058
        return Vector((x, -0.92 * (r * r - x * x) ** 0.5 - 0.0060, z + 0.0040 * fade(z, 1.40, 1.46)))

    def placket(v, n):
        c = t0 * (0.96 + 0.05 * sin(v.z * TAU / 0.007))
        cross = max(stitches(v.z, abs(v.x) - 0.0215, 0.012), (1 - fade(abs(v.z - 1.014), 0.0006, 0.0018)) * (1 - fade(abs(v.x), 0.0205, 0.0225)))
        return mix(c, "#ffffff", 0.75 * cross)
    o.wear(sheet(place, 4, 14, lambda u, w: Vector((0, 0.016, -0.004 * w))), placket, upper, casts=False)
    for z in (1.400, 1.295, 1.190, 1.085):
        y = -0.92 * front(z) - 0.0085
        o.add(ball((0.0185, 0.0090, 0.0185), (0, y, z), 14, 7), "gold", "metal", upper)
        o.add(ring(0.0155, 0.0034, (0, y - 0.0050, z), 14, (pi / 2 - 0.12, 0, 0), 6), "gold", "metal", upper)
    # Göğüs cebi ve mendili
    def pocket(px, py, sunk=False):
        t, z = 0.56 + px * 0.185, 1.185 + py * 0.055 - 0.012 * (1 - abs(px)) * (py < -0.5)
        r = front(z) + (-0.004 if sunk else 0.0065)
        return Vector((sin(t) * r, -cos(t) * r * 0.92, z))

    def badge(v, n):
        px, pz = (atan2(v.x, -v.y / 0.92) - 0.56) * 0.285, v.z - 1.182
        c = mix(t0 * 0.98, "#ffffff", 0.8 * stitches(px + pz, max(abs(px) / 0.053, abs(pz - 0.003) / 0.055) * 0.054 - 0.0465, 0.011))
        return mix(c, "gold", 0.95 * _badge(castle, px, pz + 0.004))
    o.wear(patch(pocket, 20, 3, 0.35), badge, upper, zoom=1.5, casts=False)
    if castle not in ("goose_manor", "dragon_castle"):
        for k, (dx, high) in enumerate(((-0.018, 0.030), (0.006, 0.042), (0.026, 0.027))):
            t = 0.56 + dx / 0.285
            r = front(1.24) + 0.002
            at = Vector((sin(t) * r, -cos(t) * r * 0.92, 1.228))
            out = Vector((sin(t), -cos(t), 0))
            o.wear(lathe([(0.017, 0.0), (0.012, high * 0.55), (0.0015, high)], 8, at + out * 0.002, (0.10, 0.18 * (k - 1), 0), (1, 0.45)), lambda v, n: rgb("#fbf6ea" if castle != "" else "#8db7e6"), upper)
    # Yuvarlak yaka: iki kanat, kenarı dilimli
    o.both = True
    def collar(u, w):
        t = 0.10 + u * (pi - 0.10)
        wide = 0.098 + (0.088 + 0.010 * abs(sin(t * 7))) * w * (0.55 + 0.45 * fade(u, 0.0, 0.10))
        drop = 1.5120 - 0.020 * w - 0.050 * w * w
        return Vector((sin(t) * wide, -cos(t) * wide * 0.95, drop))
    o.wear(sheet(collar, 20, 3, lambda u, w: Vector((0, 0, -0.011))), lambda v, n: mix(t0 * 0.98, "#ffffff", 0.75 * stitches(atan2(v.x, -v.y) * 0.15, hypot(v.x, v.y / 0.95) - 0.168, 0.012)), upper, zoom=1.2, veil=0.7)
    o.both = False
    o.wear(spun([(0.094, 1.487), (0.1130, 1.494), (0.1160, 1.512), (0.1080, 1.530), (0.0930, 1.520)], 32, None, (1, 0.95), lambda a, r, z: r * (1 + 0.03 * cos(a * 16) * fade(z, 1.495, 1.52))),
           lambda v, n: t0 * (0.80 + 0.20 * rib(atan2(v.y, v.x), TAU / 16)), "Neck")
    if castle in ("goose_manor", "opera_castle", "toy_castle", "pirate_fort"):  # fiyonk
        color = {"goose_manor": "green_dark", "opera_castle": "gold", "toy_castle": "blue", "pirate_fort": "blue_dark"}[castle]
        c = lambda v, n: rgb(color) * (0.94 + 0.07 * sin(v.x * 260))
        at = Vector((0, -0.150, 1.480))
        for s in (1, -1):
            loop = [at, at + Vector((s * 0.030, -0.012, 0.020)), at + Vector((s * 0.062, -0.006, 0.012)), at + Vector((s * 0.060, 0.002, -0.016)), at + Vector((s * 0.026, -0.002, -0.014)), at]
            o.wear(ribbon(smooth_path(loop, 10), (0.006, 0.012, 0.017, 0.020, 0.021, 0.021, 0.019, 0.015, 0.010, 0.006), 0.0030, (0, 1, 0.25)), c, "Neck")
            o.wear(ribbon([at, at + Vector((s * 0.018, -0.020, -0.034)), at + Vector((s * 0.030, -0.040, -0.074))], (0.006, 0.011, 0.015), 0.0028, (0, 1, 0.3)), c, "Neck")
        o.wear(ball((0.013, 0.011, 0.014), at + Vector((0, -0.006, 0)), 10, 7), c, "Neck")


def _along(edge, z):
    for (a, p), (b, q) in zip(edge, edge[1:]):
        if p <= z <= q:
            return a + (b - a) * (z - p) / (q - p)
    return edge[-1][0]


def _badge(castle, x, y):
    """Cepteki arma."""
    if castle in ("", "alchemist_castle"):
        return _moon(x, y, 0.024)
    if castle == "clock_tower":
        return _gear(x, y, 0.022)
    if castle == "ice_castle":
        return _flake(x, y, 0.028)
    if castle in ("pirate_fort", "dragon_castle"):  # çapraz kılıçlar gibi iki çizgi
        return max(1 - fade(abs(x * 0.7 - s * y * 0.7), 0.0022, 0.0040) for s in (1, -1)) * (1 - fade(hypot(x, y), 0.024, 0.027))
    if castle == "goose_manor":  # yaprak
        return 1 - fade(hypot(x * 1.9 - y * 0.5, y) - 0.006 * cos(y * 60), 0.017, 0.020)
    if castle == "opera_castle":  # nota
        return max(1 - fade(hypot((x + 0.006) * 0.85, (y + 0.014) * 1.2), 0.0085, 0.0105), (1 - fade(abs(x - 0.0035), 0.0014, 0.0030)) * fade(y, -0.016, -0.013) * (1 - fade(y, 0.018, 0.021)),
                   (1 - fade(abs(y - 0.0165 + (x - 0.0035) * 0.7), 0.0018, 0.0036)) * fade(x, 0.002, 0.004) * (1 - fade(x, 0.013, 0.016)))
    return star(x, y, 0.024)


def _arms(o, castle):
    cloth, trim, _ = OUTFITS[castle]
    base, pattern, t0 = rgb(BASES.get(castle, cloth)), CLOTHS[castle], rgb(trim)
    z = D["arm_z"]
    x1, x2, x3 = D["arm_x"][1:4]
    radii = [*((x1 - 0.080 * cos(q), 0.080 * sin(q)) for q in (0.12, 0.50, 0.90, 1.28)), (x1 + 0.03, 0.0840), (x1 + 0.09, 0.0850), (x2 - 0.080, 0.0815), (x2 - 0.040, 0.0800), (x2, 0.0790), (x2 + 0.040, 0.0790),
             (x2 + 0.085, 0.0800), (x3 - 0.120, 0.0835), (x3 - 0.080, 0.0830), (x3 - 0.050, 0.0740), (x3 - 0.034, 0.0690), (x3 - 0.020, 0.0700)]
    weight = chain(0, [(0, "LeftUpperArm"), (x2, "LeftLowerArm"), (x3, "LeftHand")], 0.05)

    def cloth_(v, n):
        t = atan2(v.y, v.z - z)
        gather = 1 - 0.10 * fade(v.x, x3 - 0.11, x3 - 0.045) * (0.5 + 0.5 * sin(t * 14))
        return pattern(base, t / TAU * 0.52, v.x) * gather
    puff = lambda x, q, r: r * (1 + 0.022 * sin(q * 7 + x * 9) * fade(x, x3 - 0.16, x3 - 0.07) + 0.012 * sin(x * 88) * (1 - fade(abs(x - x2), 0.03, 0.09)))
    rings = [[Vector((x, cos(q) * puff(x, q, r), z + sin(q) * puff(x, q, r))) for q in (TAU * (i + 0.5) / 18 for i in range(18))] for x, r in radii]
    o.wear(bare(loft([[Vector((x1 - 0.0805, 0, z))], *rings])), cloth_, weight, zoom=1.05, veil=lambda v: fade(v.x, x1 + 0.02, x1 + 0.10))
    # Büzgülü kol ağzı
    cuff = spun([(0.060, x3 - 0.036), (0.0745, x3 - 0.034), (0.0760, x3 - 0.020), (0.0860, x3 + 0.000), (0.0960, x3 + 0.018), (0.0930, x3 + 0.0205), (0.0800, x3 + 0.004), (0.0600, x3 - 0.008), (0.0360, x3 - 0.012)], 40, None, (1, 1),
                lambda a, r, q: r * (1 + 0.070 * cos(a * 10) * fade(q, x3 - 0.022, x3 + 0.018)))
    o.wear(([Vector((v.z, v.x, z + v.y)) for v in cuff[0]], cuff[1]),
           lambda v, n: mix(t0 * (0.84 + 0.18 * rib(atan2(v.z - z, v.y), TAU / 20)), "#ffffff", 0.7 * (1 - fade(abs(hypot(v.y, v.z - z) - 0.089), 0.0010, 0.0030))), weight, smooth=80)
    _hand(o, x3, z)


def _hand(o, x3, z):
    """Tombul el: avuç, dört parmak, başparmak. Parmakların kemiği yoktur, hafifçe kıvrık dururlar."""
    front, up = Vector((0, 1, 0)), Vector((0, 0, 1))

    def flesh(v, n):
        color = rgb("skin") * 0.97
        for y in (-0.045, -0.015, 0.015, 0.043):  # boğumlar
            color = mix(color, "#d98f78", 0.45 * fade(n.z, 0.1, 0.7) * (1 - fade(hypot(v.x - x3 - 0.100, v.y - y), 0.003, 0.012)))
            color = mix(color, "#c07f5c", 0.45 * fade(n.z, 0.1, 0.7) * (1 - fade(abs((v.x - x3 - 0.150) % 0.007 - 0.0035), 0.0004, 0.0016)) * (1 - fade(abs(v.x - x3 - 0.150), 0.006, 0.009)))
        return color
    palm = [oval(Vector((x3 + dx, 0, z + dz)), front, up, wide, high, 16, 0.80) for dx, wide, high, dz in
            ((-0.030, 0.040, 0.036, 0), (0.012, 0.043, 0.037, 0), (0.040, 0.053, 0.036, 0), (0.070, 0.061, 0.035, 0), (0.096, 0.063, 0.031, -0.001), (0.110, 0.061, 0.025, -0.002), (0.122, 0.054, 0.013, -0.004))]
    o.wear(loft(palm), flesh, "LeftHand", zoom=1.2)
    for y, long, r in ((-0.045, 0.108, 0.0172), (-0.015, 0.1205, 0.0180), (0.015, 0.111, 0.0176), (0.043, 0.092, 0.0160)):
        root = Vector((x3 + 0.090, y, z - 0.001))
        way = smooth_path([root, root + Vector((long * 0.45, y * 0.05, -0.001)), root + Vector((long * 0.80, y * 0.07, -0.008)), root + Vector((long, y * 0.07, -0.015))], 8)
        o.wear(tube(way, [r * 0.95, r * 1.02, r * 0.99, r * 1.02, r * 0.97, r * 0.92, r * 0.74, r * 0.30], 8), flesh, "LeftHand", zoom=1.1)
        tip = way[-2] + Vector((0.0015, 0, r * 0.66))
        o.wear(ball((0.0080, 0.0075, 0.0028), tip, 8, 4, (0, 0.40, 0)), "#f7dccb", "LeftHand", veil=0.25, casts=False)
    way = smooth_path([Vector((x3 + 0.036, -0.036, z - 0.004)), Vector((x3 + 0.062, -0.066, z - 0.004)), Vector((x3 + 0.090, -0.088, z - 0.003)), Vector((x3 + 0.112, -0.100, z - 0.004))], 8)
    o.wear(tube(way, [0.0230, 0.0235, 0.0215, 0.0200, 0.0198, 0.0190, 0.0150, 0.0060], 10), flesh, "LeftHand", zoom=1.1)
    o.wear(ball((0.0085, 0.0078, 0.0028), way[-2] + Vector((-0.001, -0.003, 0.0135)), 8, 4, (0, 0.25, -0.5)), "#f7dccb", "LeftHand", veil=0.25, casts=False)


SLIPPER = [(0.104, 0.030, 0.014, 0.062), (0.092, 0.052, 0.012, 0.084), (0.050, 0.068, 0.010, 0.096), (0.000, 0.077, 0.010, 0.106), (-0.050, 0.083, 0.010, 0.116), (-0.100, 0.0855, 0.010, 0.114),
           (-0.150, 0.0820, 0.010, 0.102), (-0.190, 0.0690, 0.010, 0.084), (-0.214, 0.0470, 0.013, 0.066), (-0.224, 0.0220, 0.020, 0.050)]


def _legs(o, castle):
    trim, slipper = OUTFITS[castle][1:]
    k, h, a, x = D["knee"], D["hips"], D["ankle"], D["leg_x"]
    leg = chain(2, [(0, "LeftFoot"), (a + 0.03, "LeftLowerLeg"), (k, "LeftUpperLeg")], 0.05)

    def shin(v, n):
        q = atan2(v.y, v.x - x)
        color = mix(rgb("skin") * 0.95, "#e59a86", 0.55 * (1 - fade(hypot(q + pi / 2, (v.z - k) * 14), 0.2, 1.0)))
        i, j = q / 0.42 // 1, v.z / 0.026 // 1  # bacak kılları
        dx = (q / 0.42 % 1 - 0.5) * 0.030 + 0.007 * sin(i * 7 + j * 3)
        dz = (v.z / 0.026 % 1 - 0.5) * 0.026 + 0.004 * sin(i * 5 + j * 11)
        hairy = (1 - fade(abs(dx + 0.35 * dz), 0.0006, 0.0018)) * (1 - fade(abs(dz), 0.0045, 0.0070))
        return mix(color, "#8a5a44", 0.55 * hairy * fade(v.z, 0.13, 0.16) * (1 - fade(v.z, 0.38, 0.42)))
    rows = [(0.066, 0.085), (0.064, 0.120), (0.068, 0.190), (0.075, 0.270), (0.076, 0.320), (0.071, 0.390), (0.074, 0.435), (0.077, 0.465), (0.074, 0.500), (0.078, 0.600), (0.082, 0.760), (0.082, 0.880)]
    shape = spun(rows, 16)
    o.wear(([v + Vector((x, 0.010 * sin((v.z - 0.12) * 8) * (v.z < 0.42), 0)) for v in shape[0]], shape[1]), shin, leg)
    # Terlik: pofuduk ağızlı, ponponlu
    cx = x * 1.05
    across, up = Vector((1, 0, 0)), Vector((0, 0, 1))
    s0, t0 = rgb(slipper), rgb(trim)
    curl = castle in ("toy_castle", "alchemist_castle")

    def felt(v, n):
        c = s0 * (0.96 + 0.08 * wave(v.x * 230, v.y * 230, v.z * 230))
        c = mix(c, t0 * 0.95 if castle != "" else "#8db7e6", 0.75 * stitches(v.y + v.x, abs(v.z - 0.040), 0.014))
        if castle in ("goose_manor", "ice_castle", "portrait_house"):
            return c
        return mix(c, s0 * 1.35, 0.6 * (1 - fade(abs(abs(v.x - cx) - 0.030 - 0.10 * fade(v.y, -0.05, 0.10) * 0.3), 0.0010, 0.0030)) * fade(v.z, 0.07, 0.09))
    rows = [oval(Vector((cx, y, (p + q) / 2)), across, up, w, (q - p) / 2, 16, 0.80) for y, w, p, q in SLIPPER]
    o.wear(loft([*rows, [Vector((cx, -0.228, 0.034))]]), felt, "LeftFoot", zoom=1.3)
    if curl:  # kıvrık burun ve ucunda çıngırak
        tip = smooth_path([Vector((cx, -0.200, 0.052)), Vector((cx, -0.236, 0.062)), Vector((cx, -0.256, 0.092)), Vector((cx, -0.238, 0.118)), Vector((cx, -0.214, 0.108))], 9)
        o.wear(tube(tip, [0.036, 0.034, 0.030, 0.025, 0.021, 0.017, 0.013, 0.010, 0.006], 10), felt, "LeftFoot")
        o.add(ball(0.0145, tip[-1] + Vector((0, 0.006, -0.006)), 10, 7), "gold", "metal", "LeftFoot")
    sole = []
    for grow, z in ((-0.004, 0.0), (0.0025, 0.006), (0.0025, 0.021), (-0.008, 0.026)):
        ys = [-0.060 - 0.5 * cos(pi * i / 16) * (0.332 + 2 * grow) for i in range(17)]
        wide = [max(w for w in (_width(min(max(-0.060 + (y + 0.060) * 0.96, -0.224), 0.104)),)) + 0.001 + grow for y in ys]
        sole.append([Vector((cx + w, y, z)) for y, w in zip(ys, wide)] + [Vector((cx - w, y, z)) for y, w in list(zip(ys, wide))[::-1]])
    o.wear(loft(sole), lambda v, n: rgb("#7a5a44") * (0.95 + 0.08 * sin(v.y * TAU / 0.014)), "LeftFoot", smooth=70)
    fur = "#f4efe4" if castle not in ("ice_castle", "") else "#ffffff"
    band = [Vector((cx + 0.0655 * cos(q), 0.020 + 0.068 * sin(q), 0.112 - 0.016 * sin(q))) for q in (TAU * i / 16 for i in range(16))]
    puffs = [0.019 + 0.003 * sin(i * 2.4) for i in range(16)]
    o.wear(tube(band, puffs, 7, closed=True), lambda v, n: fluff(fur, v), "LeftFoot")
    if not curl:
        o.wear(tuft(0.038, (cx, -0.128, 0.134), 12, 8, 0.14), lambda v, n: fluff(fur, v), "LeftFoot", zoom=1.2)


def _width(y):
    rows = [(a, b) for a, b, *_ in SLIPPER[::-1]]
    for (a, p), (b, q) in zip(rows, rows[1:]):
        if a <= y <= b:
            return p + (q - p) * (y - a) / (b - a)
    return rows[0][1] if y < rows[0][0] else rows[-1][1]


def owner(castle=""):
    rig = skeleton("Skeleton", human_bones(D))
    p = Part("Body")
    o = Outfit(f"owner_{castle}" if castle else "owner")
    upper = spread(2, [(D["hips"], "Hips"), (D["spine"], "Spine"), (D["chest"], "Chest"), (D["neck"] - 0.03, "Neck")])

    def gown(v):
        if v.z >= D["hips"]:
            return upper(v)
        k = min((D["hips"] - v.z) / 0.45, 1) * 0.75
        left = min(max(v.x / 0.24 + 0.5, 0), 1)
        return {"Hips": 1 - k, "LeftUpperLeg": k * left, "RightUpperLeg": k * (1 - left)}
    _head(o)
    _body(o, castle, upper, gown)
    o.both = True
    _arms(o, castle)
    _legs(o, castle)
    o.both = False
    HATS[castle](o)
    o.onto(p)
    p.build(armature=rig)


# --- Başlıklar: başın üstüne oturur, tepesi 1,98 m'dedir ---

def _night_cap(o):
    """Çizgili gece takkesi, pofuduk kenar ve ponpon."""
    way = smooth_path([Vector(q) for q in ((0, 0, 1.915), (0, 0.004, 1.995), (0.010, 0.014, 2.075), (0.060, 0.036, 2.150), (0.140, 0.062, 2.172), (0.215, 0.088, 2.128), (0.268, 0.106, 2.050))], 18)
    fat = smooth_path([Vector((r, 0, 0)) for r in (0.212, 0.196, 0.168, 0.132, 0.095, 0.062, 0.032)], 18)
    def wool(v, n, t, a):
        c = mix("#3f7fc4", "#8db7e6", fade(sin((t - 0.075) * TAU / 0.082), -0.10, 0.10))
        return mix(c, "#f7dc6f", 0.9 * star((a / TAU * 9 % 1 - 0.5) * 0.12, t - 0.068, 0.019) * (t < 0.095)) * (0.95 + 0.06 * sin(v.z * 520) * sin(v.x * 520))
    shape = tube(way, [q.x for q in fat], 22, 0.95)
    o.wear(shape, wool, "Head", zoom=1.05, along=True)
    _fur_ring(o, 1.932, 0.205, 0.040, "#ffffff")
    o.wear(tuft(0.058, (0.284, 0.112, 1.998), 16, 11, 0.12), lambda v, n: fluff("#ffffff", v), "Head")


def _fur_ring(o, z, r, thick, color, squash=0.95):
    pts = [Vector((cos(q) * r, sin(q) * r * squash, z)) for q in (TAU * i / 28 for i in range(28))]
    o.wear(tube(pts, [thick * (1 + 0.09 * sin(i * 2.1) + 0.05 * sin(i * 5.3)) for i in range(28)], 10, 0.95, closed=True), lambda v, n: fluff(color, v), "Head")


def _straw_hat(o):
    def straw(v, n):
        a, r = atan2(v.y, v.x), hypot(v.x, v.y)
        ring_ = r + abs(v.z - 1.93) * 0.9
        c = mix("#d9a93f", "#f8df83", 0.5 + 0.5 * sin(ring_ * TAU / 0.013))
        return mix(c, "#b98526", 0.45 * fade(sin(a * 60 + int(ring_ / 0.013) * pi), 0.35, 0.95))
    brim = [(0.212, 1.952), (0.255, 1.944), (0.320, 1.930), (0.375, 1.918), (0.408, 1.913), (0.412, 1.906), (0.400, 1.901), (0.320, 1.915), (0.215, 1.932)]
    dip = lambda a, r, z: r * (1 + 0.012 * sin(a * 3))
    shape = spun(brim, 40, None, (1, 0.95), dip)
    shape = [v + Vector((0, 0, 0.022 * sin(atan2(v.y, v.x) * 2 + 0.7) * fade(hypot(v.x, v.y), 0.22, 0.41))) for v in shape[0]], shape[1]
    o.wear(shape, straw, "Head")
    o.wear(spun([(0.222, 1.930), (0.222, 1.985), (0.216, 2.045), (0.196, 2.088), (0.150, 2.112), (0.080, 2.122), (0.0, 2.124)], 30, None, (1, 0.95)), straw, "Head")
    _band(o, 1.948, 1.992, 0.226, lambda v, n: mix("#3f8a4c", "#2a6338", 0.8 * (1 - fade(abs(abs(v.z - 1.970) - 0.014), 0.0010, 0.0030))))
    feather = smooth_path([Vector((0.150, -0.180, 1.962)), Vector((0.196, -0.208, 2.050)), Vector((0.222, -0.188, 2.150)), Vector((0.196, -0.150, 2.236))], 9)

    def vane(v, n):
        near = min(feather, key=lambda q: (q - v).length)
        off = (v - near).dot(Vector((0.90, 0.35, -0.15)).normalized())
        c = mix("#fbf6ea", "#d6ccb8", 0.7 * fade(sin(v.z * 420 + abs(off) * 520), 0.2, 0.9))
        return mix(c, "#a58c62", 0.9 * (1 - fade(abs(off), 0.0012, 0.0036)))
    o.wear(ribbon(feather, (0.004, 0.018, 0.026, 0.030, 0.031, 0.029, 0.024, 0.015, 0.002), 0.0035, (-0.35, 0.94, 0.0)), vane, "Head", zoom=1.4)
    for x, z in ((0.095, 1.974), (0.060, 1.962), (0.128, 1.966)):  # papatyalar
        t = x / 0.228
        at = Vector((sin(t) * 0.232, -cos(t) * 0.232 * 0.95, z))
        for k in range(7):
            q = TAU * k / 7
            o.wear(ball((0.0080, 0.0030, 0.0055), at + Vector((cos(q) * 0.0115, -0.003, sin(q) * 0.0115)), 7, 4, (0, -q, 0)), "#fffaf0", "Head")
        o.wear(ball((0.0070, 0.0050, 0.0070), at + Vector((0, -0.005, 0)), 9, 5), "#f2b632", "Head")


def _band(o, low, high, r, paint, squash=0.95, sides=32):
    o.wear(spun([(r - 0.012, low - 0.001), (r + 0.003, low), (r + 0.004, (low + high) / 2), (r + 0.001, high), (r - 0.012, high + 0.001)], sides, None, (1, squash)), paint, "Head")


def _inventor_hat(o):
    def hide(v, n):
        a = atan2(v.y, v.x)
        c = mix("#5b342a", "#7a4a37", 0.5 + 0.5 * wave(v.x * 34, v.y * 34, v.z * 34)) * (0.96 + 0.06 * wave(v.x * 260, v.y * 260, v.z * 260))
        return mix(c, "#d8a56c", 0.75 * stitches(v.z, (a - 0.9) * 0.22 - 0.004, 0.013) * (hypot(v.x, v.y) < 0.27))
    brim = [(0.205, 1.950), (0.262, 1.936), (0.312, 1.940), (0.330, 1.950), (0.332, 1.941), (0.314, 1.927), (0.262, 1.921), (0.205, 1.932)]
    o.wear(spun(brim, 36, None, (1, 0.95)), lambda v, n: mix(hide(v, n), "#d8a56c", 0.75 * stitches(atan2(v.y, v.x) * 0.3, hypot(v.x, v.y / 0.95) - 0.306, 0.013)), "Head")
    o.wear(spun([(0.224, 1.930), (0.213, 2.020), (0.208, 2.120), (0.220, 2.220), (0.237, 2.276), (0.232, 2.288), (0.205, 2.290), (0.0, 2.282)], 30, None, (1, 0.95)), hide, "Head")
    o.add(bare(lathe([(0.229, 1.944), (0.2275, 1.996)], 28, squash=(1, 0.95))), "bronze", "metal", "Head")
    for x, z, r, teeth, color in ((0.085, 2.105, 0.058, 10, "gold"), (0.150, 2.046, 0.036, 8, "bronze"), (0.022, 2.162, 0.028, 8, "steel")):
        t = x / 0.215
        at = Vector((sin(t) * 0.216, -cos(t) * 0.216 * 0.95 - 0.004, z))
        gear = []
        for i in range(teeth * 4):
            q = TAU * i / (teeth * 4)
            gear.append((sin(q) * r * (1.0 if i % 4 < 2 else 0.80), cos(q) * r * (1.0 if i % 4 < 2 else 0.80)))
        o.add(seated(slab(gear, 0.016), at, (0, 0, t)), color, "metal", "Head")
        o.add(seated(ring(r * 0.45, r * 0.10, (0, -0.010, 0), 14, (pi / 2, 0, 0), 6), at, (0, 0, t)), color, "metal", "Head")
        o.add(seated(ball((r * 0.18, 0.010, r * 0.18), (0, -0.010, 0), 9, 5), at, (0, 0, t)), "bronze", "metal", "Head")
    strap = lambda v, n: rgb("#3a2620") * (0.95 + 0.1 * wave(v.x * 200, v.y * 200, v.z * 200))
    _band(o, 1.997, 2.019, 0.221, strap)
    for s in (1, -1):  # gözlük
        at = Vector((s * 0.078, -0.2225, 2.006))
        o.add(ring(0.045, 0.0115, at, 18, (pi / 2, 0, s * 0.30), 8), "gold", "metal", "Head")
        o.add(seated(cylinder(0.041, 0.020, (0, 0, -0.010), 16), at, (pi / 2, 0, s * 0.30)), "teal", "gem", "Head", True)
    o.add(tube([(-0.034, -0.232, 2.006), (0, -0.236, 2.010), (0.034, -0.232, 2.006)], 0.0065, 7), "bronze", "metal", "Head")


def _beret(o):
    def felt(v, n):
        a = atan2(v.y, v.x - 0.045)
        c = rgb("#c5353d") * (0.94 + 0.10 * wave(v.x * 170, v.y * 170, v.z * 170))
        c = mix(c, "#8b2733", 0.35 * (1 - fade(abs((a / (TAU / 8) % 1 - 0.5) * 0.2), 0.0015, 0.006)))
        for x, y, r, paint in ((-0.10, -0.14, 0.020, "#f4d35e"), (0.05, -0.20, 0.015, "#3f7fc4"), (0.17, -0.12, 0.018, "#f1ece0"), (0.10, 0.08, 0.022, "#4c9a58")):
            q = atan2(v.y - y, v.x - x)
            c = mix(c, paint, 0.92 * (1 - fade(hypot(v.x - x, v.y - y), r * (0.92 + 0.18 * sin(q * 5 + x * 40)), r * (1.05 + 0.18 * sin(q * 5 + x * 40)))) * fade(n.z, 0.1, 0.3))
        return c
    _band(o, 1.912, 1.978, 0.211, lambda v, n: mix("#7b202b", "#a93440", 0.5 + 0.5 * rib(atan2(v.y, v.x), TAU / 40)))
    pad = ball((0.292, 0.268, 0.082), (0, 0, 0), 34, 14)
    slouch = [Vector((v.x, v.y, v.z * (1 + 0.10 * sin(atan2(v.y, v.x) * 5)) + 0.012 * (1 - fade(hypot(v.x, v.y), 0.0, 0.05)))) for v in pad[0]]
    o.wear(seated((slouch, pad[1]), (0.045, 0.010, 2.003), (0, 0.20, 0)), felt, "Head")
    o.wear(tube([(0.052, 0.010, 2.076), (0.058, 0.010, 2.105), (0.072, 0.012, 2.128)], [0.012, 0.009, 0.008], 8), felt, "Head")
    # Kulağının arkasındaki fırça
    a, b = Vector((-0.232, 0.130, 1.862)), Vector((-0.243, -0.200, 1.902))
    o.wear(tube(smooth_path([a, (a + b) / 2, b], 6), [0.0050, 0.0080, 0.0092, 0.0095, 0.0085, 0.0080], 9), lambda v, n: mix("#c98d5c", "#a65f46", 0.5 + 0.5 * wave(v.x * 90, v.y * 22, v.z * 90)), "Head")
    way = (b - a).normalized()
    o.add(tube([b - way * 0.004, b + way * 0.040], [0.0098, 0.0110], 10), "steel", "metal", "Head")
    tip = [b + way * k for k in (0.036, 0.055, 0.080, 0.104)]
    o.wear(tube(tip, [0.0105, 0.0150, 0.0110, 0.0010], 10), lambda v, n: mix("#5a4030", "#3f7fc4", fade((v - b).dot(way), 0.058, 0.072 + 0.006 * sin(atan2(v.z - b.z, v.x - b.x) * 5))), "Head")


def _wig(o):
    """Pudralı peruk: dalgalı tepe, yanlarda üçer bukle, arkada kurdeleli kuyruk."""
    powder = lambda v, n: _strands("#fbf8f0", "#cfc8c2", atan2(v.y, v.x) * 26 + v.z * 40)
    crown = ball((0.236, 0.222, 0.175), (0, 0.022, 1.965), 36, 11)
    o.wear(([Vector((v.x * (1 + 0.028 * sin(atan2(v.y, v.x) * 13 + v.z * 14)), v.y * (1 + 0.028 * sin(atan2(v.y, v.x) * 13 + v.z * 14)), v.z)) for v in crown[0]], crown[1]), powder, "Head")

    def roll(at, long, r, rot):
        curl = spun([(0.0, -long / 2 + 0.006), (r * 0.70, -long / 2), (r * 0.96, -long / 2 + 0.010), (r, -long * 0.18), (r, long * 0.18), (r * 0.96, long / 2 - 0.010), (r * 0.70, long / 2), (0.0, long / 2 - 0.006)], 14)
        place = seated(curl, at, rot)
        back = Euler(rot).to_matrix().inverted()

        def spiral(v, n):
            q = back @ (v - Vector(at))
            far, a = hypot(q.x, q.y), atan2(q.y, q.x)
            if abs(q.z) > long / 2 - 0.012 and far < r * 0.93:
                return mix("#fbf8f0", "#a59c98", 0.85 * fade(sin(far / r * 15 - a), 0.25, 0.8))
            return _strands("#fbf8f0", "#d2cac4", q.z * 230 + a * 1.2)
        o.wear(place, spiral, "Head", zoom=1.2)
    from mathutils import Euler
    for s in (1, -1):
        for k, (z, r) in enumerate(((1.905, 0.050), (1.805, 0.054), (1.700, 0.052))):
            roll((s * (0.236 + 0.004 * k), 0.010, z), 0.150, r, (pi / 2, 0, 0))
    for k in range(5):  # alnın üstündeki bukleler
        a = pi * (k + 0.5) / 5
        roll((cos(a) * 0.178, -0.130 + 0.020 * abs(cos(a)), 1.960 + sin(a) * 0.105), 0.118, 0.046, (pi / 2, 0, 0))
    tail = smooth_path([Vector((0, 0.215, 1.840)), Vector((0, 0.262, 1.780)), Vector((0, 0.268, 1.690)), Vector((0, 0.246, 1.590))], 9)
    o.wear(tube(tail, [0.040, 0.034, 0.036, 0.042, 0.043, 0.038, 0.030, 0.020, 0.005], 12), lambda v, n: _strands("#fbf8f0", "#cfc8c2", v.x * 300 + v.z * 20), "Head")
    at = Vector((0, 0.292, 1.792))
    silk = lambda v, n: rgb("#26242e") * (1.0 + 0.25 * sin(v.x * 190))
    for s in (1, -1):
        loop = [at, at + Vector((s * 0.040, 0.012, 0.026)), at + Vector((s * 0.080, 0.004, 0.012)), at + Vector((s * 0.074, 0.000, -0.022)), at + Vector((s * 0.030, 0.004, -0.018)), at]
        o.wear(ribbon(smooth_path(loop, 10), (0.008, 0.015, 0.021, 0.024, 0.024, 0.024, 0.022, 0.018, 0.012, 0.008), 0.0035, (0, 1, 0)), silk, "Head")
    o.wear(ball((0.016, 0.013, 0.018), at + Vector((0, 0.006, 0)), 10, 7), silk, "Head")


def _tricorn(o):
    def felt(v, n):
        return rgb("#2e2c37") * (0.95 + 0.12 * wave(v.x * 190, v.y * 190, v.z * 190))
    o.wear(spun([(0.216, 1.915), (0.212, 1.985), (0.196, 2.050), (0.150, 2.092), (0.080, 2.108), (0.0, 2.110)], 28, None, (1, 0.95)), felt, "Head")
    # Üç yanından kıvrılmış kenar: önündeki kanadında bayrağı, köşeleri iki yanında ve arkasında
    def lift(a):  # 0 köşede, 1 kanadın ortasında
        return 0.5 + 0.5 * cos(3 * (a + pi / 2))

    def brim(k, a):
        t = k / 5
        up = lift(a)
        out = 0.222 + (0.185 - 0.120 * up) * t
        high = 1.925 + (0.030 * (1 - up) + 0.175 * up) * t ** 1.3
        return Vector((cos(a) * out, sin(a) * out * 0.95, high))
    sides, rings = 48, []
    for k in range(6):
        rings.append([brim(k, TAU * (i + 0.5) / sides) for i in range(sides)])
    inner = [[q + Vector((-cos(TAU * (i + 0.5) / sides) * 0.012, -sin(TAU * (i + 0.5) / sides) * 0.012, 0.004)) for i, q in enumerate(row)] for row in rings[::-1]]

    def flag(v, n):
        c = felt(v, n)
        if v.y > -0.05 or abs(v.x) > 0.12:
            return c
        x, z = v.x, v.z - 2.020  # kurukafa ve çapraz kemikler
        skull = max(1 - fade(hypot(x, (z - 0.012) * 1.05), 0.0310, 0.0335), (1 - fade(abs(x), 0.0165, 0.0185)) * (1 - fade(abs(z + 0.022), 0.0125, 0.0145)))
        holes = max(1 - fade(hypot(abs(x) - 0.0125, z - 0.009), 0.0075, 0.0095), 1 - fade(hypot(x * 1.3, z + 0.0075), 0.0030, 0.0048), (1 - fade(abs(abs(x) - 0.0055), 0.0008, 0.0020)) * (1 - fade(z + 0.022, 0.0, 0.004)))
        bones = max((1 - fade(abs(x * s * 0.42 - (z + 0.030)), 0.0042, 0.0062)) * (1 - fade(abs(x), 0.060, 0.063)) for s in (1, -1))
        ends = max(1 - fade(hypot(abs(x) - 0.061, abs(z + 0.030) - 0.0256 - q), 0.0060, 0.0080) for q in (0.004, -0.005))
        c = mix(c, "#f4efe2", 0.96 * max(bones, ends))
        c = mix(c, "#2e2c37", 1 - fade(hypot(x, (z - 0.006) * 0.85), 0.0350, 0.0375))
        return mix(mix(c, "#f4efe2", 0.97 * skull), "#2e2c37", holes * skull)
    o.wear(bare(loft(rings + inner)), flag, "Head", zoom=1.35, smooth=80)
    o.wear(tube([q + Vector((0, 0, 0.004)) for q in rings[-1]], 0.0095, 7, closed=True), lambda v, n: rgb("#e2ab3d") * (0.86 + 0.16 * sin((atan2(v.y, v.x) * 0.3 + v.z) * TAU / 0.020)), "Head")
    plume = smooth_path([Vector((-0.150, 0.060, 1.985)), Vector((-0.215, 0.090, 2.120)), Vector((-0.170, 0.170, 2.235)), Vector((-0.060, 0.255, 2.235)), Vector((0.010, 0.300, 2.170))], 12)
    fat = (0.010, 0.026, 0.036, 0.042, 0.045, 0.046, 0.046, 0.044, 0.040, 0.034, 0.024, 0.006)
    o.wear(ribbon(plume, fat, 0.0075, (0.75, 0.0, 0.66)), lambda v, n: mix("#c8393f", "#8b2733", 0.8 * fade(sin(v.y * 230 - v.x * 160 + v.z * 200), 0.1, 0.9)), "Head", zoom=1.2)


def _fur_hat(o):
    quilt = lambda v, n: mix("#2c4a80", "#3f66a8", 0.55 * fade(abs(sin(atan2(v.y, v.x) * 7 + v.z * 26)) * abs(sin(atan2(v.y, v.x) * 7 - v.z * 26)), 0.05, 0.6))
    o.wear(spun([(0.232, 1.960), (0.236, 2.040), (0.226, 2.100), (0.190, 2.146), (0.110, 2.166), (0.0, 2.170)], 32, None, (1, 0.95), lambda a, r, z: r * (1 + 0.016 * abs(sin(a * 4)) * (z < 2.16))), quilt, "Head")
    white = lambda v, n: fluff("#f6f5f2", v)
    fuzzy = lambda a, r, z: r * (1 + 0.030 * sin(a * 11 + z * 60) + 0.018 * sin(a * 23 - z * 90))
    o.wear(spun([(0.205, 1.892), (0.238, 1.886), (0.266, 1.908), (0.276, 1.950), (0.274, 1.996), (0.258, 2.032), (0.232, 2.042), (0.205, 2.036)], 44, None, (1, 0.95), fuzzy), white, "Head")
    o.wear(tuft(0.052, (0, 0, 2.196), 15, 10, 0.14, 2.0), white, "Head")
    for s in (1, -1):  # kulaklıklar
        o.wear(tuft((0.040, 0.092, 0.118), (s * 0.232, 0.022, 1.822), 16, 11, 0.08, s * 3.0), white, "Head")
        cord = smooth_path([Vector((s * 0.236, -0.004, 1.722)), Vector((s * 0.244, -0.020, 1.668)), Vector((s * 0.236, -0.036, 1.620))], 6)
        o.wear(tube(cord, 0.0065, 7), lambda v, n: mix("#2c4a80", "#8db7e6", fade(sin(v.z * TAU / 0.018), -0.2, 0.2)), "Head")
        o.wear(tuft(0.019, cord[-1] + Vector((0, 0, -0.012)), 10, 7, 0.16, s), white, "Head")
    o.add(ball((0.020, 0.010, 0.020), (0, -0.262, 1.965), 12, 6), "teal", "gem", "Head", True)
    o.add(ring(0.0225, 0.0052, (0, -0.264, 1.965), 14, (pi / 2, 0, 0), 6), "silver", "metal", "Head")


def _jester(o):
    for x, y, c, d in ((0.33, -0.02, "#e5738a", "#f8d7dd"), (-0.33, -0.02, "#4c9a58", "#bfe0bb"), (0.0, 0.31, "#3f7fc4", "#b9d6f2")):
        way = smooth_path([Vector((x * 0.10, y * 0.10, 1.935)), Vector((x * 0.34, y * 0.34, 2.075)), Vector((x * 0.70, y * 0.70, 2.172)), Vector((x * 1.02, y * 1.02, 2.142)), Vector((x * 1.17, y * 1.17, 2.050))], 12)
        fat = [q.x for q in smooth_path([Vector((r, 0, 0)) for r in (0.196, 0.162, 0.106, 0.064, 0.026)], 12)]

        def check(v, n, t, a, c=c, d=d):  # baklavalı kumaş
            p, q = t / 0.105 + a / TAU * 4, t / 0.105 - a / TAU * 4
            return mix(c, d, 0.85 * fade(sin(p * pi) * sin(q * pi), -0.05, 0.05)) * (0.97 + 0.05 * wave(v.x * 200, v.y * 200, v.z * 200))
        o.wear(tube(way, fat, 18), check, "Head", along=True)
        o.add(ball(0.036, way[-1] + Vector((0, 0, -0.028)), 14, 9), "gold", "metal", "Head")
        o.add(ring(0.036, 0.0042, way[-1] + Vector((0, 0, -0.028)), 16, (0, 0, 0), 6), "gold", "metal", "Head")
        o.wear(ball((0.009, 0.0375, 0.009) if x else (0.0375, 0.009, 0.009), way[-1] + Vector((0, 0, -0.046)), 8, 5), "#4a3412", "Head", plain=True)
    pts = [Vector((cos(q) * 0.208, sin(q) * 0.198, 1.934)) for q in (TAU * i / 32 for i in range(32))]
    o.wear(tube(pts, 0.034, 10, closed=True), lambda v, n: mix("#f6d863", "#e5738a", fade(sin(atan2(v.y, v.x) * 12 + v.z * 40), -0.08, 0.08)), "Head")


def _wizard(o):
    base = rgb("#74499c")

    def velvet(v, n, t=0.0, q=0.0):
        a = atan2(v.y, v.x)
        c = _night(base, q / TAU * 0.98, t) if t > 0.06 else base * (0.95 + 0.08 * wave(v.x * 120, v.y * 120, v.z * 120))
        return mix(c, "#f2b632", 0.9 * stitches(a * 0.34, hypot(v.x, v.y / 0.95) - 0.350, 0.017)) if v.z < 1.95 else c
    brim = [(0.205, 1.958), (0.265, 1.938), (0.330, 1.924), (0.374, 1.918), (0.378, 1.909), (0.360, 1.903), (0.300, 1.911), (0.205, 1.932)]
    shape = spun(brim, 44, None, (1, 0.95))
    o.wear(([v + Vector((0, 0, 0.026 * sin(atan2(v.y, v.x) * 3 + 0.4) * fade(hypot(v.x, v.y), 0.22, 0.37))) for v in shape[0]], shape[1]), velvet, "Head")
    way = smooth_path([Vector(q) for q in ((0, 0, 1.930), (0, 0.004, 2.030), (0.006, 0.014, 2.140), (0.004, 0.034, 2.240), (0.045, 0.058, 2.330), (0.120, 0.075, 2.390), (0.185, 0.080, 2.372))], 18)
    fat = [q.x * (1 + 0.035 * sin(i * 2.2) * (i > 5)) for i, q in enumerate(smooth_path([Vector((r, 0, 0)) for r in (0.226, 0.186, 0.142, 0.106, 0.074, 0.043, 0.008)], 18))]
    o.wear(tube(way, fat, 22, 0.96), velvet, "Head", along=True)
    _band(o, 1.946, 1.996, 0.226, lambda v, n: mix("#3a2620", "#54382c", 0.5 + 0.5 * wave(v.x * 150, v.y * 150, v.z * 150)))
    o.add(_square((0, -0.2235, 1.971), 0.036, 0.031, 0.0068), "gold", "metal", "Head")
    o.add(ball((0.016, 0.009, 0.016), way[-1] + Vector((0.010, 0, -0.012)), 10, 7), "gold", "metal", "Head")


def _square(at, wide, high, r):
    pts = []
    for i in range(20):
        a = TAU * i / 20
        x, z = (abs(q) ** 0.5 * (1 if q > 0 else -1) for q in (cos(a), sin(a)))
        pts.append(Vector(at) + Vector((x * wide, 0.004 * x * x, z * high)))
    return tube(pts, r, 8, closed=True)


def _helmet(o):
    """Boynuzlu miğfer: perçinli kuşaklar, dövme sac, kürk kenar."""
    shell = [(0.238, 1.915), (0.240, 1.955), (0.230, 2.010), (0.205, 2.065), (0.160, 2.110), (0.090, 2.140), (0.0, 2.148)]
    o.add(bare(lathe(shell, 28, squash=(1, 0.95))), "iron", "metal", "Head")
    o.add(bare(lathe([(0.236, 1.920), (0.2495, 1.924), (0.2510, 1.945), (0.2490, 1.968), (0.2360, 1.972)], 28, squash=(1, 0.95))), "gold", "metal", "Head")
    for turn in (0.0, pi / 2):
        half = smooth_path([Vector((r, 0, z)) for r, z in shell[1:]], 8)
        arc = [q + Vector((0.004, 0, 0.002)) for q in half[:-1]] + [half[-1] + Vector((0, 0, 0.004))]
        arc += [Vector((-q.x, 0, q.z)) for q in arc[-2::-1]]
        pts = [Vector((p.x * cos(turn), p.x * sin(turn) * 0.95, p.z)) for p in arc]
        face = [p - Vector((0, 0, 1.93)) for p in pts]
        o.add(_strap(pts, face, 0.021, 0.0075), "gold", "metal", "Head")
        for i in (1, 3, 5, 9, 11, 13):
            o.add(ball(0.0072, pts[i] + face[i].normalized() * 0.0078, 8, 5), "bronze", "metal", "Head")
    for i in range(16):
        a = TAU * (i + 0.5) / 16
        o.add(ball(0.0078, (cos(a) * 0.2510, sin(a) * 0.2510 * 0.95, 1.946), 8, 5), "bronze", "metal", "Head")

    def horn(v, n, t, a):
        c = mix("#f1e3c4", "#8d6240", 0.85 * fade(t, 0.17, 0.33))
        return mix(c, "#8d6a45", 0.55 * fade(sin(t * TAU / 0.028), 0.45, 0.95) * (1 - fade(t, 0.20, 0.28)))
    for s in (1, -1):
        way = smooth_path([Vector((s * x, y, z)) for x, y, z in ((0.195, 0, 1.992), (0.270, 0.000, 2.008), (0.335, -0.006, 2.060), (0.366, -0.018, 2.140), (0.352, -0.034, 2.225), (0.318, -0.044, 2.290))], 14)
        fat = [q.x * (1 + 0.03 * (i % 2)) for i, q in enumerate(smooth_path([Vector((r, 0, 0)) for r in (0.056, 0.055, 0.047, 0.035, 0.020, 0.002)], 14))]
        o.wear(tube(way, fat, 14), horn, "Head", zoom=1.2, along=True)
        o.add(tube([way[2] + Vector((-s * 0.004, 0, 0)), way[3], way[4]], [0.0600, 0.0625, 0.0590], 16), "gold", "metal", "Head")
    _fur_ring(o, 1.905, 0.224, 0.030, "#8a6248")


def _strap(pts, face, wide, thick):
    sections = []
    for i, p in enumerate(pts):
        way = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        up = face[i].normalized()
        side = way.cross(up).normalized()
        sections.append([p + side * x * wide + up * y * thick for x, y in ((1, -0.6), (1, 0.6), (0.7, 1), (-0.7, 1), (-1, 0.6), (-1, -0.6))])
    return loft(sections)


HATS = {"": _night_cap, "goose_manor": _straw_hat, "clock_tower": _inventor_hat, "portrait_house": _beret, "opera_castle": _wig, "pirate_fort": _tricorn,
        "ice_castle": _fur_hat, "toy_castle": _jester, "alchemist_castle": _wizard, "dragon_castle": _helmet}
