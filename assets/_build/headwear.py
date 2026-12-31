"""Hırsızların beş şapkası. Başlangıç noktası başın tepesidir; kumaşları folk.py boyar."""
from math import atan2, cos, hypot, pi, sin

from folk import Outfit, dim, fade, fluff, knit, mix, rgb, rib, ribbon, sheet, smooth_path, spun, stitches, tuft, wave
from shapes import Part, Vector, ball, cylinder, loft, tube

TAU = 2 * pi
FLAT = (1, 0.94)


def _hat(name, draw, size=512):
    def make():
        part, outfit = Part(name), Outfit(name, size)
        rest = draw(outfit)
        outfit.onto(part)
        return [part, *(rest or [])]
    return make


def _around(r, z, k=0.94):
    """Başın çevresindeki yer: açı 0 önde, sola doğru artar."""
    return lambda t, out=0.0, up=0.0: Vector((sin(t) * (r + out), -cos(t) * (r + out) * k, z + up))


def _beanie(o):
    """Örgü bere: kıvrık lastik kenar, dikili etiket, ponpon."""
    grey = rgb("#4b4a58")

    def wool(v, n):
        a = atan2(v.y / 0.94, v.x)
        c = mix(grey, "#c9c2d6", 0.55 * fade(sin((v.z - 0.020) * TAU / 0.074), 0.62, 0.74) * (v.z < 0.085))
        return c * (0.72 + 0.34 * knit(a * 0.205, v.z if v.z < 0.10 else 0.10 + (0.215 - hypot(v.x, v.y)) * 0.6))
    o.wear(spun([(0.214, -0.090), (0.219, -0.030), (0.211, 0.020), (0.188, 0.070), (0.146, 0.112), (0.086, 0.138), (0.0, 0.146)], 30, None, FLAT), wool, None)
    cuff = spun([(0.206, -0.098), (0.228, -0.106), (0.242, -0.094), (0.2455, -0.066), (0.2445, -0.040), (0.237, -0.026), (0.222, -0.022), (0.206, -0.026)], 44, None, FLAT, lambda a, r, z: r * (1 + 0.007 * cos(a * 44)))
    o.wear(cuff, lambda v, n: rgb("#5d5b6d") * (0.66 + 0.40 * rib(atan2(v.y / 0.94, v.x), TAU / 44)), None)
    o.wear(tuft(0.052, (0, 0, 0.180), 15, 10, 0.15), lambda v, n: fluff("#d9d3e4", v), None)
    at = _around(0.2455, -0.064)
    tag = [[at(0.55 + x * 0.115, y, z * 0.021) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (-0.006, 0.0038)]

    def label(v, n):
        x, z = atan2(v.x, -v.y / 0.94) - 0.55, v.z + 0.064
        c = mix("#e2ab3d", "#7a4a37", 0.85 * stitches(x * 0.24 + z, max(abs(x) * 0.24 - 0.0225, abs(z) - 0.0165), 0.0075))
        lock = max(1 - fade(max(abs(x * 0.24) - 0.0070, abs(z + 0.0030) - 0.0050), 0.0, 0.0016), 1 - fade(abs(hypot(x * 0.24, z - 0.0030) - 0.0052), 0.0007, 0.0020))
        return mix(c, "#5a3a2c", 0.9 * lock)
    o.wear(loft(tag), label, None, zoom=2.0, plain=True, smooth=30)


def _felt(color, k=1.0):
    base = rgb(color)
    return lambda v, n: base * (0.95 + 0.09 * wave(v.x * 210 * k, v.y * 210 * k, v.z * 210 * k) + 0.05 * wave(v.x * 40, v.y * 40, v.z * 40))


def _satin(color):
    base = rgb(color)
    return lambda v, n: base * (0.90 + 0.14 * (0.5 + 0.5 * sin(v.z * TAU / 0.010)))


def _bow(o, at, paint, size=1.0, out=Vector((1, 0, 0)), along=Vector((0, 1, 0))):
    """Yassı fiyonk: at ortası, out baktığı yön, along kulaklarının açıldığı yön."""
    up = Vector((0, 0, 1))
    for s in (1, -1):
        loop = [at, at + along * s * 0.026 * size + out * 0.010 * size + up * 0.014 * size, at + along * s * 0.052 * size + out * 0.004 * size + up * 0.008 * size,
                at + along * s * 0.050 * size + out * 0.001 * size - up * 0.012 * size, at + along * s * 0.024 * size + out * 0.005 * size - up * 0.011 * size, at]
        o.wear(ribbon(smooth_path(loop, 9), [w * size for w in (0.006, 0.013, 0.018, 0.020, 0.020, 0.020, 0.018, 0.013, 0.007)], 0.0028, out + up * 0.35), paint, None)
    o.wear(ball((0.012 * size,) * 3, at + out * 0.004, 10, 7), paint, None)


def _bowler(o):
    """Melon şapka: kıvrık kenar, saten kuşak, yan fiyonk."""
    felt = _felt("#46424f")
    brim = [(0.205, -0.060), (0.250, -0.066), (0.290, -0.058), (0.312, -0.036), (0.3175, -0.028), (0.3180, -0.040), (0.300, -0.066), (0.255, -0.079), (0.205, -0.074)]
    shape = spun(brim, 40, None, (1, 0.95))
    shape = [v + Vector((0, 0, 0.024 * abs(cos(atan2(v.y, v.x))) ** 2 * fade(hypot(v.x, v.y), 0.23, 0.31))) for v in shape[0]], shape[1]
    o.wear(shape, felt, None)
    edge = [Vector((cos(q) * 0.3165, sin(q) * 0.3165 * 0.95, -0.031 + 0.024 * cos(q) ** 2)) for q in (TAU * i / 40 for i in range(40))]
    o.wear(tube(edge, 0.0052, 6, closed=True), _satin("#2c2933"), None)
    o.wear(spun([(0.216, -0.072), (0.2175, -0.020), (0.2120, 0.030), (0.1920, 0.080), (0.1520, 0.118), (0.0900, 0.138), (0.0, 0.142)], 32, None, FLAT), felt, None)
    band = spun([(0.210, -0.064), (0.2235, -0.062), (0.2250, -0.030), (0.2210, 0.012), (0.207, 0.014)], 36, None, FLAT)
    o.wear(band, _satin("#c8393f"), None)
    _bow(o, Vector((0.2265, 0, -0.022)), _satin("#c8393f"), 1.15)


def _top(o):
    """Silindir şapka: ipek kumaş, mor kurdele, içine sıkıştırılmış maça ası."""
    def silk(v, n):
        a = atan2(v.y, v.x)
        return rgb("#34313d") * (0.90 + 0.16 * wave(a * 14, v.z * 5, 0.0) + 0.05 * sin(a * 130))
    brim = [(0.200, -0.056), (0.252, -0.060), (0.294, -0.050), (0.314, -0.030), (0.3200, -0.022), (0.3200, -0.034), (0.302, -0.060), (0.255, -0.074), (0.200, -0.070)]
    shape = spun(brim, 40, None, (1, 0.95))
    shape = [v + Vector((0, 0, 0.034 * abs(cos(atan2(v.y, v.x))) ** 2 * fade(hypot(v.x, v.y), 0.23, 0.32))) for v in shape[0]], shape[1]
    o.wear(shape, silk, None)
    edge = [Vector((cos(q) * 0.3185, sin(q) * 0.3185 * 0.95, -0.027 + 0.034 * cos(q) ** 2)) for q in (TAU * i / 40 for i in range(40))]
    o.wear(tube(edge, 0.0052, 6, closed=True), _satin("#1f1d26"), None)
    o.wear(spun([(0.216, -0.066), (0.211, 0.010), (0.209, 0.090), (0.214, 0.180), (0.229, 0.262), (0.239, 0.292), (0.236, 0.302), (0.222, 0.305), (0.0, 0.299)], 34, None, FLAT), silk, None)
    band = spun([(0.208, -0.058), (0.2225, -0.056), (0.2215, -0.010), (0.2180, 0.040), (0.206, 0.042)], 36, None, FLAT)
    purple = _satin("#7a4aa6")
    o.wear(band, lambda v, n: mix(purple(v, n), "#e2ab3d", 0.9 * (1 - fade(abs(abs(v.z + 0.008) - 0.043), 0.0016, 0.0030))), None)
    _bow(o, Vector((0.2215, 0, -0.008)), purple, 1.25)
    at = _around(0.2190, 0.052)
    tilt = 0.22
    middle = at(-0.62, 0.006)
    side, up = Vector((cos(-0.62), sin(-0.62), 0)), Vector((0, 0, 1))
    side, up = side * cos(tilt) + up * sin(tilt), up * cos(tilt) - side * sin(tilt)
    face = side.cross(up).normalized()
    outward = at(-0.62, 1.0) - at(-0.62)

    def pip(x, z):  # maça
        heart = min(hypot(abs(x) - 0.0062, z + 0.0035) - 0.0072, max(abs(x) * 0.86 + (z - 0.0150) * 0.50, -z - 0.0035))
        stem = max(abs(x) - 0.0014 - 0.18 * max(-z - 0.008, 0), abs(z + 0.0110) - 0.0050)
        return 1 - fade(min(heart, stem), -0.0004, 0.0012)

    def card(v, n):
        x, z = (v - middle).dot(side), (v - middle).dot(up)
        c = rgb("#fbf6ea")
        if abs(n.dot(face)) < 0.3 or (v - middle).dot(outward) < 0:
            return mix(c, "#c8393f", 0.8 * (1 - fade(max(abs(x) / 0.030, abs(z) / 0.044), 0.80, 0.86)))
        ink = max(pip(x * 0.82, z * 0.82), pip((x + 0.0215) * 2.3, (z - 0.033) * 2.3), pip(-(x - 0.0215) * 2.3, -(z + 0.033) * 2.3))
        return mix(c, "#2c2933", 0.95 * ink)
    def corner(u, w):
        x, z = 2 * u - 1, 2 * w - 1
        cut = 1 - 0.045 * (abs(x) * abs(z)) ** 8
        return middle + side * (x * 0.031 * cut) + up * (z * 0.045 * cut) + face * 0.0015
    o.wear(sheet(corner, 4, 4, lambda u, w: face * -0.0030), card, None, zoom=2.0, plain=True, smooth=30)


def _bandana(o):
    """Puantiyeli bandana: kumaş kıvrımları, arkada düğüm ve iki uç."""
    red = rgb("#c5353d")

    def cloth(u, w):
        x, y = u / 0.052, w / 0.045
        x += 0.5 * (int(y // 1) % 2)
        far = hypot((x % 1 - 0.5) * 0.052, (y % 1 - 0.5) * 0.045)
        small = hypot(((x + 0.5) % 1 - 0.5) * 0.052, (y % 1 - 0.5) * 0.045)
        c = mix(red, "#fbf6ea", 0.95 * (1 - fade(far, 0.0078, 0.0098)))
        return mix(c, "#e58a90", 0.8 * (1 - fade(small, 0.0024, 0.0040)))

    def wrap(v, n, t, q):
        a = atan2(v.x, -v.y / 0.94)
        c = cloth(a * 0.212, t) if t < 0.112 else cloth(v.x, v.y)
        crease = fade(sin(a * 11 + v.z * 30), 0.55, 1.0) * fade(abs(a), 1.7, 2.9)
        return c * (1 - 0.24 * crease)
    dome = spun([(0.208, -0.096), (0.222, -0.100), (0.2270, -0.090), (0.2265, -0.056), (0.2190, -0.018), (0.1960, 0.020), (0.1500, 0.044), (0.0850, 0.055), (0.0, 0.058)], 40, None, FLAT,
                lambda a, r, z: r * (1 + 0.010 * sin(a * 11 + 0.6) * fade(sin(a), 0.1, 0.9)))
    o.wear(dome, wrap, None, along=True, veil=0.5)
    hem = [Vector((cos(q) * 0.2265, sin(q) * 0.2265 * 0.94, -0.094)) for q in (TAU * i / 40 for i in range(40))]
    o.wear(tube(hem, 0.0065, 7, closed=True), lambda v, n: red * (0.78 + 0.10 * sin(atan2(v.y, v.x) * 60)), None)
    knot = Vector((0, 0.232, -0.062))
    o.wear(ball((0.037, 0.026, 0.032), knot, 16, 10), lambda v, n: cloth(v.x + 0.01, v.z) * (0.90 + 0.12 * sin(v.x * 170 + v.z * 90)), None)
    for s in (1, -1):
        way = smooth_path([knot + Vector((s * q[0], q[1], q[2])) for q in ((0.004, 0.006, -0.004), (0.032, 0.026, -0.036), (0.050, 0.034, -0.088), (0.074, 0.050, -0.140), (0.080, 0.044, -0.182))], 10)
        wide = (0.013, 0.021, 0.028, 0.033, 0.036, 0.037, 0.035, 0.029, 0.018, 0.003)
        o.wear(ribbon(way, wide, 0.0032, (s * 0.35, 1, 0.25)), lambda v, n: cloth(v.x * 0.9 + 0.4 * v.z, v.z) * (0.95 + 0.06 * sin(v.x * 190)), None)
        ear = smooth_path([knot + Vector((s * q[0], q[1], q[2])) for q in ((0.010, 0.004, 0.006), (0.044, 0.018, 0.030), (0.078, 0.014, 0.026), (0.098, 0.004, 0.004))], 7)
        o.wear(ribbon(ear, (0.010, 0.017, 0.023, 0.025, 0.022, 0.014, 0.003), 0.0032, (s * 0.25, 1, 0.3)), lambda v, n: cloth(v.x, v.z), None)


def _propeller(o):
    """Pervaneli kep: dört renk dilim, dikişler, siperlik; pervanesi ayrı parçadır, döner."""
    colors = ("#4c9a58", "#c8393f", "#f2c53a", "#3f7fc4")

    def panel(v, n):
        a = atan2(v.y / 0.94, v.x)
        k = a / (pi / 2)
        c = rgb(colors[int(k % 4)]) * (0.96 + 0.06 * sin((v.x + v.z) * TAU / 0.008) * sin((v.y - v.z) * TAU / 0.008))
        far = abs((k + 0.5) % 1 - 0.5) * (pi / 2) * max(hypot(v.x, v.y), 0.02)
        c = mix(c, dim(rgb(colors[int(k % 4)]), 0.5), 0.8 * (1 - fade(far, 0.0010, 0.0035)))
        return mix(c, "#fffaf0", 0.75 * stitches(v.z + hypot(v.x, v.y), far - 0.0090, 0.013))
    dome = [(0.221, -0.092), (0.2215, -0.050), (0.2130, -0.004), (0.1880, 0.044), (0.1420, 0.078), (0.0820, 0.098), (0.0, 0.104)]
    o.wear(spun(dome, 40, None, FLAT), panel, None)
    o.wear(spun([(0.208, -0.100), (0.2215, -0.102), (0.2275, -0.092), (0.2270, -0.076), (0.2210, -0.068), (0.208, -0.070)], 36, None, FLAT), lambda v, n: rgb("#2f5f94") * (0.94 + 0.07 * sin(atan2(v.y, v.x) * 120)), None)

    def peak(u, w):
        t = (u - 0.5) * 2.36
        out = 0.215 + 0.118 * w * max(cos(t * 1.32), 0) ** 0.8
        return Vector((sin(t) * out, -cos(t) * out * 0.94, -0.078 + 0.012 * w * max(cos(t * 1.32), 0) ** 0.5 - 0.030 * sin(t) ** 2 * w))
    blue = rgb("#3f7fc4")
    o.wear(sheet(peak, 20, 5, lambda u, w: Vector((0, 0.002, -0.0095))), lambda v, n: mix(blue * (0.96 + 0.05 * sin(v.x * 700)), "#fffaf0", 0.7 * max(stitches(atan2(v.x, -v.y) * 0.3, hypot(v.x, v.y / 0.94) - 0.215 - 0.118 * k * max(cos(atan2(v.x, -v.y / 0.94) * 1.32), 0) ** 0.8, 0.013) for k in (0.45, 0.80))), None)
    o.add(ball((0.024, 0.024, 0.013), (0, 0, 0.106), 14, 7), "red_dark")
    o.add(cylinder(0.0075, 0.070, (0, 0, 0.100), 10), "steel", "metal")
    blade = Part("propeller", (0, 0, 0.16))
    for s in (1, -1):
        rows = []
        for i in range(8):
            t = i / 7
            wide, turn = 0.010 + 0.030 * sin(pi * min(t * 0.62 + 0.10, 1)) ** 0.8 * (1 - fade(t, 0.80, 1.05)), 0.55 - 0.30 * t
            x = 0.012 + 0.150 * t
            rows.append([Vector((s * x, s * (cos(turn) * p * wide - sin(turn) * q * 0.0045), 0.166 + sin(turn) * p * wide + cos(turn) * q * 0.0045)) for p, q in ((1, 0), (0.6, 1), (-0.6, 1), (-1, 0), (-0.6, -1), (0.6, -1))][::s])
        blade.add(loft(rows), "yellow" if s > 0 else "red", flat=True)
    blade.add(ball((0.021, 0.021, 0.017), (0, 0, 0.168), 14, 8), "blue")
    blade.add(ball(0.008, (0, 0, 0.187), 10, 6), "gold", "metal")
    return [blade]


HATS = {"hat_beanie": _beanie, "hat_bowler": _bowler, "hat_top": _top, "hat_bandana": _bandana, "hat_propeller": _propeller}


def hats():
    return {name: _hat(name, draw) for name, draw in HATS.items()}
