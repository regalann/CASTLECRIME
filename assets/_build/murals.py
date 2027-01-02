"""Duvar resimleri: visuals/materials/murals/<kapının adı>.png (room_wall.gdshaderinc sıvanın üstüne boyar).

    python3 assets/_build/murals.py [ad…]

Her şatonun iki resmi vardır, üst üste durur: o şatonun hikâyesi, eski bir masal kitabı gibi düz renk ve mürekkep çizgi. Resim
3,6 x 1,4 m'dir; (0, 0) sol alt, x sağa, y yukarı. Solmayı, dökülmeyi ve mala izini gölgelendirici ekler.
"""
import math
import random
import sys
from math import cos, pi, sin, tau
from pathlib import Path

from PIL import Image, ImageDraw

from beam_strips import arc, smooth, turned

WIDE, TALL = 3.6, 1.4
DOTS = (1024, 400)
FINE = 3
S = DOTS[0] * FINE / WIDE
OUT = Path(__file__).resolve().parents[2] / "visuals/materials/murals"
INK = "3a2a2c"
CREAM, WHITE, GOLD, RED = "efe0bd", "f6efdd", "e0a63c", "b8433a"
LINE = 0.011


def rgb(c):
    return tuple(int(c[k:k + 2], 16) for k in (0, 2, 4))


def tone(c, by):
    """by < 1 koyu, > 1 açık."""
    return "%02x%02x%02x" % tuple(min(255, int(v * by + (255 * (by - 1) * 0.35 if by > 1 else 0))) for v in rgb(c))


class Page:
    def __init__(self, paper):
        self.image = Image.new("RGB", (DOTS[0] * FINE, DOTS[1] * FINE), rgb(paper))
        self.pen = ImageDraw.Draw(self.image)
        self.ink = INK

    def at(self, points):
        return [(x * S, (TALL - y) * S) for x, y in points]

    def poly(self, points, color, line=LINE):
        dots = self.at(points)
        if color:
            self.pen.polygon(dots, fill=rgb(color))
        if line:
            self.pen.line(dots + dots[:2], fill=rgb(self.ink), width=round(line * S), joint="curve")

    def blob(self, points, color, line=LINE):
        """Noktalardan geçen yuvarlak kapalı biçim."""
        n = len(points)
        out = []
        for i in range(n):
            a, b, c, d = (points[(i + k) % n] for k in (-1, 0, 1, 2))
            for t in (k / 8 for k in range(8)):
                out.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
        self.poly(out, color, line)

    def disc(self, x, y, r, color, line=LINE, tall=1.0, turn=0.0):
        self.poly([turned(x, y, cos(tau * k / 40) * r, sin(tau * k / 40) * r * tall, turn) for k in range(40)], color, line)

    def line(self, points, wide, color=None, taper=False, round_=True):
        """Kalın çizgi, uçları yuvarlak; kıvrılır."""
        path = smooth(points, 8) if round_ and len(points) > 2 else points
        n = len(path)
        for k, (a, b) in enumerate(zip(path, path[1:])):
            w = wide * (1 - 0.85 * k / n if taper else 1)
            self.pen.line(self.at([a, b]), fill=rgb(color or self.ink), width=max(round(w * S), 1))
            x, y = self.at([a])[0]
            self.pen.ellipse([x - w * S / 2, y - w * S / 2, x + w * S / 2, y + w * S / 2], fill=rgb(color or self.ink))
        x, y = self.at([path[-1]])[0]
        w = wide * (0.15 if taper else 1)
        self.pen.ellipse([x - w * S / 2, y - w * S / 2, x + w * S / 2, y + w * S / 2], fill=rgb(color or self.ink))

    def limb(self, points, wide, color, taper=False):
        """Mürekkeple çevrili kol, boyun, kuyruk."""
        self.line(points, wide + LINE * 2, None, taper)
        self.line(points, wide, color, taper)


# --- ortak küçükler ---

def star(p, x, y, r, color=GOLD, points=5, inner=0.45, turn=0.0, line=0.0):
    p.poly([(x + sin(pi * k / points + turn) * (r if k % 2 == 0 else r * inner), y + cos(pi * k / points + turn) * (r if k % 2 == 0 else r * inner)) for k in range(points * 2)], color, line)


def stars(p, seed, count, color, low=0.75, r=0.022):
    dice = random.Random(seed)
    for _ in range(count):
        star(p, dice.uniform(0.15, WIDE - 0.15), dice.uniform(low, TALL - 0.15), dice.uniform(0.6, 1.2) * r, color, 4, 0.30)


def hills(p, color, *humps, base=0.0):
    """humps: (orta, yarı en, yükseklik)."""
    for x, w, h in humps:
        p.poly([(x - w, base)] + [(x - w + 2 * w * k / 40, base + h * sin(pi * k / 40) ** 1.1) for k in range(1, 40)] + [(x + w, base)], color)


def ground(p, color, y=0.20, wave=0.02, seed=0.0):
    p.poly([(-0.1, -0.1)] + [(-0.1 + 3.8 * k / 60, y + wave * sin(k * 0.45 + seed)) for k in range(61)] + [(3.7, -0.1)], color)


def tufts(p, seed, color, y=0.12, count=16):
    dice = random.Random(seed)
    for _ in range(count):
        x, b = dice.uniform(0.12, WIDE - 0.12), y + dice.uniform(-0.05, 0.03)
        for a in (-0.5, 0.0, 0.5):
            p.line([(x, b), (x + a * 0.05, b + 0.045)], 0.009, color, round_=False)


def flower(p, x, y, r, color, heart=GOLD, stem="5d7a3e", tall=0.16):
    if tall:
        p.line([(x, y - tall), (x + 0.01, y - tall / 2), (x, y)], 0.012, stem)
        for e in (1, -1):
            p.disc(x + e * 0.030, y - tall * 0.55, 0.030, stem, 0, 0.42, e * 0.6)
    for k in range(6):
        p.disc(x + cos(tau * k / 6) * r * 0.62, y + sin(tau * k / 6) * r * 0.62, r * 0.44, color, 0.006)
    p.disc(x, y, r * 0.36, heart, 0.006)


def crown(p, x, y, w, h, color=GOLD, turn=0.0):
    p.poly([turned(x, y, u * w, v * h, turn) for u, v in ((-0.5, 0), (-0.58, 1.0), (-0.28, 0.48), (0, 1.15), (0.28, 0.48), (0.58, 1.0), (0.5, 0))], color)
    for u, v in ((-0.58, 1.0), (0, 1.15), (0.58, 1.0)):
        p.disc(*turned(x, y, u * w, v * h, turn), h * 0.13, RED, 0.006)


def eye(p, x, y, r, look=0.3, white=True):
    if white:
        p.disc(x, y, r, WHITE, 0.006)
        p.disc(x + r * look, y, r * 0.55, INK, 0)
    else:
        p.disc(x, y, r, INK, 0)
        p.disc(x + r * 0.3, y + r * 0.35, r * 0.30, WHITE, 0)


def smile(p, x, y, w, wide=0.009, sad=False):
    p.line(arc(x, y + (-w * 0.5 if sad else w * 0.5), w, *((0.6, pi - 0.6) if sad else (pi + 0.6, tau - 0.6)), 10), wide, round_=False)


def rays(p, x, y, near, far, count, color, turn=0.0):
    for k in range(count):
        a = tau * k / count + turn
        p.poly([(x + cos(a - 0.07) * near, y + sin(a - 0.07) * near), (x + cos(a) * far, y + sin(a) * far), (x + cos(a + 0.07) * near, y + sin(a + 0.07) * near)], color, 0)


def moon(p, x, y, r, color=CREAM, face=True):
    p.disc(x, y, r, color)
    for dx, dy, s in ((-0.42, 0.40, 0.16), (0.45, 0.46, 0.11), (0.10, -0.62, 0.13)):
        p.disc(x + dx * r, y + dy * r, s * r, tone(color, 0.90), 0)
    if face:
        for e in (1, -1):
            p.line(arc(x + e * r * 0.34, y + r * 0.06, r * 0.13, pi + 0.3, tau - 0.3, 8), 0.009, round_=False)
        smile(p, x, y - r * 0.24, r * 0.24)


def cloud(p, x, y, s, color=WHITE):
    p.blob([(x - 0.24 * s, y), (x - 0.20 * s, y + 0.07 * s), (x - 0.10 * s, y + 0.08 * s), (x - 0.02 * s, y + 0.14 * s), (x + 0.10 * s, y + 0.09 * s), (x + 0.20 * s, y + 0.07 * s), (x + 0.25 * s, y), (x, y - 0.015 * s)], color)


def pennant(p, x, y, tall, color, way=1, wide=0.20):
    p.line([(x, y), (x, y + tall)], 0.016, "7a5230", round_=False)
    p.poly([(x, y + tall), (x + way * wide, y + tall - 0.055), (x, y + tall - 0.12)], color)


def castle(p, x, y, s, wall, roof, light=GOLD):
    """Üç kuleli küçük şato; (x, y) dibinin ortası."""
    for dx, w, h in ((-0.26, 0.15, 0.42), (0.26, 0.15, 0.36), (0.0, 0.19, 0.60)):
        p.poly([(x + (dx - w / 2) * s, y), (x + (dx - w / 2) * s, y + h * s), (x + (dx + w / 2) * s, y + h * s), (x + (dx + w / 2) * s, y)], wall)
        p.poly([(x + (dx - w * 0.68) * s, y + h * s), (x + dx * s, y + (h + w * 1.45) * s), (x + (dx + w * 0.68) * s, y + h * s)], roof)
        p.disc(x + dx * s, y + h * 0.72 * s, w * 0.19 * s, light, 0.007, 1.4)
    body = [(-0.30, 0), (-0.30, 0.24)] + [(-0.30 + 0.60 * (k + j) / 7, 0.24 + (0.05 if k % 2 == 0 else 0)) for k in range(7) for j in (0, 1)] + [(0.30, 0.24), (0.30, 0)]
    p.poly([(x + u * s, y + v * s) for u, v in body], tone(wall, 1.08))
    p.poly([(x + u * s, y + v * s) for u, v in [(-0.07, 0), (-0.07, 0.10)] + arc(0, 0.10, 0.07, pi, 0, 10) + [(0.07, 0)]], "6b4028")


# --- 1: kedi ---

def cat(p, x, y, s, fur, way=1, tail=True, belly=CREAM, happy=True):
    """Oturan kedi, yüzü bize dönük; (x, y) dibinin ortası."""
    q = lambda u, v: (x + way * u * s, y + v * s)
    if tail:
        p.limb([q(0.13, 0.04), q(0.27, 0.05), q(0.33, 0.18), q(0.26, 0.28), q(0.32, 0.36)], 0.055 * s, fur)
    p.blob([q(-0.17, 0.0), q(-0.17, 0.14), q(-0.10, 0.30), q(0.10, 0.30), q(0.17, 0.14), q(0.17, 0.0), q(0, -0.015)], fur)
    p.blob([q(-0.08, 0.02), q(-0.09, 0.14), q(0, 0.24), q(0.09, 0.14), q(0.08, 0.02)], belly, 0)
    for e in (1, -1):
        p.disc(*q(e * 0.085, 0.012), 0.050 * s, fur, LINE, 0.55)
        p.poly([q(e * 0.155, 0.44), q(e * 0.165, 0.60), q(e * 0.045, 0.52)], fur)
        p.poly([q(e * 0.135, 0.46), q(e * 0.145, 0.555), q(e * 0.075, 0.51)], "d98f86", 0)
    p.disc(*q(0, 0.405), 0.175 * s, fur, LINE, 0.80)
    for e in (1, -1):
        if happy:
            p.line(arc(*q(e * 0.075, 0.405), 0.030 * s, 0.3, pi - 0.3, 8), 0.011, round_=False)
        else:
            eye(p, *q(e * 0.075, 0.42), 0.032 * s, 0.3 * way)
        for k in (-1, 1):
            p.line([q(e * 0.09, 0.362 + k * 0.008), q(e * 0.215, 0.355 + k * 0.032)], 0.006, round_=False)
        p.line(arc(*q(e * 0.022, 0.350), 0.022 * s, pi, tau, 8), 0.008, round_=False)
        for k in range(2):
            p.line([q(e * 0.165, 0.10 + 0.07 * k), q(e * 0.110, 0.095 + 0.07 * k)], 0.012 * s + 0.004, tone(fur, 0.72), round_=False)
    p.poly([q(-0.018, 0.378), q(0.018, 0.378), q(0, 0.356)], "b8574f", 0)
    for u in (-0.03, 0, 0.03):
        p.line([q(u, 0.535 - abs(u) * 0.3), q(u * 0.8, 0.485)], 0.012 * s + 0.003, tone(fur, 0.72), round_=False)


def fish(p, x, y, s, color, way=1, turn=0.0):
    q = lambda u, v: turned(x, y, way * u * s, v * s, turn)
    p.poly([q(-0.10, 0), q(-0.20, 0.07), q(-0.17, 0), q(-0.20, -0.07)], tone(color, 0.85))
    p.blob([q(0.14, 0), q(0.06, 0.065), q(-0.06, 0.045), q(-0.12, 0), q(-0.06, -0.045), q(0.06, -0.065)], color)
    p.disc(*q(0.085, 0.018), 0.012 * s + 0.003, INK, 0)
    for k in range(3):
        p.line([q(0.035 - 0.035 * k, 0.030), q(0.022 - 0.035 * k, 0), q(0.035 - 0.035 * k, -0.030)], 0.008, tone(color, 0.7))


def mouse(p, x, y, s, way=1, color="a8a0a0"):
    q = lambda u, v: (x + way * u * s, y + v * s)
    p.line([q(-0.09, 0.03), q(-0.17, 0.02), q(-0.20, 0.09), q(-0.26, 0.08)], 0.012, "c98f8a")
    p.blob([q(0.14, 0.075), q(0.04, 0.15), q(-0.07, 0.12), q(-0.10, 0.02), q(0.05, 0.0)], color)
    p.disc(*q(0.015, 0.165), 0.046 * s, color)
    p.disc(*q(0.015, 0.165), 0.026 * s, "d9a29c", 0)
    p.disc(*q(0.150, 0.075), 0.014 * s, "b8574f", 0.005)
    p.disc(*q(0.085, 0.095), 0.011 * s + 0.002, INK, 0)


def cat_a(p):
    """Kral kedi tahtında; fareler balık taşır."""
    rays(p, 1.8, 0.78, 0.50, 1.55, 18, "e9c98a")
    p.disc(1.8, 0.80, 0.56, "e8b85c")
    ground(p, "8c6a48")
    p.poly([(1.28, 0.10), (1.28, 0.24), (2.32, 0.24), (2.32, 0.10)], "a8743e")
    p.blob([(1.34, 0.25), (1.30, 0.34), (1.45, 0.40), (1.8, 0.41), (2.15, 0.40), (2.30, 0.34), (2.26, 0.25), (1.8, 0.22)], RED)
    for x in (1.33, 2.27):
        p.disc(x, 0.33, 0.035, GOLD)
    cat(p, 1.8, 0.37, 1.28, "d98a3c")
    crown(p, 1.8, 1.045, 0.25, 0.14)
    for k, (x, way) in enumerate(((0.42, 1), (0.92, 1), (3.18, -1), (2.68, -1))):
        mouse(p, x, 0.17, 1.15, way, ("a8a0a0", "8f7a6c")[k % 2])
        fish(p, x + way * 0.02, 0.43, 1.25, ("5f97a8", "c9785c", "7fa06a", "5f97a8")[k], way, way * 0.10)
    for x, c in ((0.24, "b8433a"), (3.38, "b8433a"), (1.16, "efe0bd"), (2.44, "efe0bd")):
        flower(p, x, 0.90 if c == "b8433a" else 0.80, 0.07, c, tall=0)
    for x in (0.60, 3.0):
        p.limb([(x - 0.16, 1.06), (x - 0.04, 1.17), (x + 0.08, 1.06), (x + 0.20, 1.16)], 0.018, "5f97a8")
        p.disc(x - 0.17, 1.00, 0.105, "5f97a8")
        for k in range(3):
            p.line(arc(x - 0.20 + 0.03 * k, 0.96 + 0.01 * k, 0.075, 0.4, 2.2, 8), 0.008, tone("5f97a8", 0.7))


def cat_b(p):
    """Ay ışığında balığa çıkan kediler."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("41587c"))
    stars(p, 3, 26, CREAM, 0.72)
    moon(p, 2.95, 1.04, 0.20)
    p.poly([(-0.1, -0.1)] + [(3.8 * k / 90 - 0.1, 0.44 + 0.022 * sin(k * 0.70)) for k in range(91)] + [(3.7, -0.1)], "35708a")
    for y, n in ((0.34, 0.0), (0.22, 1.3), (0.11, 2.1)):
        for k in range(9):
            x = 0.2 + 0.42 * k + 0.16 * sin(n * 3)
            p.line([(x, y), (x + 0.06, y + 0.025), (x + 0.12, y), (x + 0.18, y + 0.025)], 0.009, "8fc0c8")
    for x, c, s in ((1.02, "d98a3c", 0.95), (1.88, "8d8a90", 0.95)):
        cat(p, x, 0.50, s, c, 1 if x < 1.5 else -1, False, happy=x > 1.5)
    p.blob([(0.55, 0.60), (0.66, 0.42), (0.92, 0.33), (1.45, 0.31), (2.0, 0.33), (2.25, 0.42), (2.37, 0.62), (2.20, 0.555), (1.45, 0.53), (0.72, 0.555)], "a8683c")
    p.line([(0.66, 0.50), (1.45, 0.44), (2.28, 0.51)], 0.012, tone("a8683c", 0.65))
    for x in (0.92, 1.45, 1.98):
        p.disc(x, 0.395, 0.030, GOLD)
    p.line([(1.16, 0.72), (1.40, 1.02), (1.50, 1.22)], 0.018, "7a5230")
    p.line([(1.50, 1.22), (1.50, 0.80)], 0.006, CREAM, round_=False)
    fish(p, 1.50, 0.73, 0.80, GOLD, 1, 1.35)
    p.line([(2.02, 0.70), (2.40, 1.00), (2.62, 1.06)], 0.018, "7a5230")
    p.line([(2.62, 1.06), (2.66, 0.44)], 0.006, CREAM, round_=False)
    for x, y, w, t, c in ((2.68, 0.25, 1, 0.5, "d9785c"), (3.14, 0.30, -1, -0.3, "7fb06a"), (0.28, 0.24, 1, 0.25, "e0a63c"), (1.25, 0.16, 1, 0.0, "c98fb0"), (2.0, 0.15, -1, 0.1, "e0a63c")):
        fish(p, x, y, 1.05, c, w, t)
    cloud(p, 0.42, 1.05, 1.2, "8fa0b8")
    cloud(p, 2.25, 1.20, 0.8, "8fa0b8")


# --- 2: kaz ---

def goose(p, x, y, s, way=1, color=WHITE, up=0.0):
    """Yürüyen kaz; (x, y) ayağının altı."""
    q = lambda u, v: (x + way * u * s, y + v * s)
    for u, k in ((-0.03, 0.05), (0.08, -0.03)):
        p.line([q(u, 0.16), q(u + k, 0.015)], 0.018 * s + 0.004, "d9823a", round_=False)
        p.poly([q(u + k - 0.02, 0.0), q(u + k + 0.075, 0.0), q(u + k, 0.032)], "d9823a", 0.006)
    p.limb([q(0.15, 0.27), q(0.25, 0.38), q(0.22, 0.52), q(0.26, 0.60 + up)], 0.070 * s, color)
    p.blob([q(-0.34, 0.33), q(-0.20, 0.17), q(0.05, 0.12), q(0.22, 0.22), q(0.20, 0.33), q(0.02, 0.36), q(-0.16, 0.34)], color)
    p.blob([q(-0.27, 0.30), q(-0.13, 0.20), q(0.06, 0.20), q(0.10, 0.28), q(-0.06, 0.31)], tone(color, 0.86))
    for k in range(2):
        p.line([q(-0.20 + 0.09 * k, 0.275 - 0.015 * k), q(-0.08 + 0.09 * k, 0.235)], 0.008, tone(color, 0.62))
    p.disc(*q(0.265, 0.615 + up), 0.062 * s, color, LINE, 0.90)
    p.poly([q(0.310, 0.640 + up), q(0.405, 0.605 + up), q(0.315, 0.580 + up)], "d9823a")
    p.disc(*q(0.280, 0.635 + up), 0.012 * s + 0.002, INK, 0)


def goose_a(p):
    """Miğferli kazlar sefere çıkar."""
    p.disc(2.9, 1.02, 0.17, "e8b85c")
    rays(p, 2.9, 1.02, 0.20, 0.34, 14, "d99a4a")
    hills(p, "93a860", (0.6, 0.9, 0.50), (2.1, 1.1, 0.42), (3.4, 0.8, 0.55))
    ground(p, "6f8c48", 0.24)
    tufts(p, 4, "4c6a34")
    castle(p, 0.42, 0.44, 0.75, CREAM, RED)
    for k, x in enumerate((0.98, 1.66, 2.34, 3.02)):
        goose(p, x, 0.13, 1.06, 1, WHITE)
        hx, hy = x + 0.281, 0.13 + 0.66
        p.poly([(hx + cos(a) * 0.085, hy + 0.02 + sin(a) * 0.085) for a in (pi * j / 14 for j in range(15))], "9aa4ac")
        p.line([(hx - 0.01, hy + 0.10), (hx - 0.06, hy + 0.17), (hx - 0.14, hy + 0.15)], 0.036, RED, True)
        if k % 2 == 0:
            p.line([(x + 0.06, 0.20), (x + 0.06, 1.10)], 0.017, "7a5230", round_=False)
            p.poly([(x + 0.03, 1.08), (x + 0.06, 1.20), (x + 0.09, 1.08)], "9aa4ac")
        else:
            pennant(p, x + 0.06, 0.20, 1.02, (RED, GOLD)[k // 2], -1, 0.30)
        p.disc(x + 0.02, 0.385, 0.085, (RED, "4f7f9a")[k % 2])
        p.disc(x + 0.02, 0.385, 0.026, GOLD, 0.006)
    cloud(p, 1.30, 1.19, 0.7)
    cloud(p, 2.10, 1.15, 0.55)


def goose_b(p):
    """Altın yumurta yuvasında, kazlar başında."""
    rays(p, 1.8, 0.62, 0.30, 1.9, 22, "ecd08c", 0.07)
    ground(p, "6f8c48", 0.22)
    tufts(p, 9, "4c6a34")
    for k in range(3):
        p.blob([(1.30 - 0.03 * k, 0.26 + 0.05 * k), (1.45, 0.17 + 0.05 * k), (1.8, 0.14 + 0.05 * k), (2.15, 0.17 + 0.05 * k), (2.30 + 0.03 * k, 0.26 + 0.05 * k), (1.8, 0.24 + 0.06 * k)], ("a87a3c", "bf9048", "d0a458")[k])
    p.disc(1.8, 0.66, 0.27, "e8b030", LINE, 1.28)
    p.blob([(1.66, 0.74), (1.70, 0.88), (1.77, 0.93), (1.74, 0.80), (1.70, 0.70)], "f8dc8c", 0)
    for k in range(14):
        x = 1.36 + 0.068 * k
        p.line([(x, 0.34), (x + 0.10 * (-1) ** k, 0.44)], 0.014, ("bf9048", "d0a458")[k % 2], round_=False)
    for x, w, u in ((0.80, 1, -0.02), (2.80, -1, -0.02), (0.30, 1, 0.05), (3.30, -1, 0.05)):
        goose(p, x, 0.14, 1.12, w, WHITE if abs(x - 1.8) < 1.2 else "d9cdb8", u)
    for x in (0.55, 1.06, 2.54, 3.05):
        flower(p, x, 1.13 - 0.10 * (x in (1.06, 2.54)), 0.065, ("b8433a", "4f7f9a")[x in (0.55, 3.05)], tall=0)
    star(p, 1.8, 1.19, 0.085, GOLD, line=LINE)
    for x in (1.58, 2.02):
        star(p, x, 1.14, 0.045, GOLD, line=0.007)


# --- 3: saat kulesi ---

def cog(p, x, y, r, color, teeth=10, turn=0.0, hub=CREAM):
    p.poly([(x + cos(tau * (k + o) / teeth + turn) * r * d, y + sin(tau * (k + o) / teeth + turn) * r * d) for k in range(teeth) for o, d in ((-0.24, 1.0), (0.24, 1.0), (0.32, 0.80), (0.68, 0.80))], color)
    p.disc(x, y, r * 0.55, tone(color, 1.12), 0.007)
    p.disc(x, y, r * 0.18, hub, 0.007)


def dial(p, x, y, r, color=CREAM, rim="b0703c", hour=-0.9, minute=0.3):
    p.disc(x, y, r, rim)
    p.disc(x, y, r * 0.84, color, 0.007)
    for k in range(12):
        a = tau * k / 12
        p.line([(x + cos(a) * r * 0.66, y + sin(a) * r * 0.66), (x + cos(a) * r * 0.76, y + sin(a) * r * 0.76)], 0.010, round_=False)
    p.line([(x, y), (x + sin(hour) * r * 0.42, y + cos(hour) * r * 0.42)], 0.020, round_=False)
    p.line([(x, y), (x + sin(minute) * r * 0.64, y + cos(minute) * r * 0.64)], 0.013, round_=False)
    p.disc(x, y, r * 0.08, RED, 0.005)


def gears_a(p):
    """Zeplin, çarktan güneşin altında saat kulesine gelir."""
    cog(p, 0.60, 1.02, 0.25, "d99a4a", 14, 0.1, "e8b85c")
    cog(p, 0.92, 0.80, 0.13, "b0703c", 9, 0.3)
    cloud(p, 1.45, 1.17, 0.8, "e8d6b4")
    cloud(p, 3.25, 1.16, 0.9, "e8d6b4")
    hills(p, "a88858", (0.5, 0.9, 0.34), (1.9, 1.0, 0.28))
    ground(p, "7a6244", 0.18)
    x = 2.72
    p.poly([(x - 0.20, 0.10), (x - 0.17, 0.86), (x + 0.17, 0.86), (x + 0.20, 0.10)], "b08a64")
    for k in range(5):
        for j in range(3 - k % 2):
            p.line([(x - 0.11 + 0.11 * j + 0.05 * (k % 2), 0.24 + 0.075 * k), (x - 0.05 + 0.11 * j + 0.05 * (k % 2), 0.24 + 0.075 * k)], 0.008, tone("b08a64", 0.72), round_=False)
    p.poly([(x - 0.24, 0.86), (x - 0.24, 0.91), (x + 0.24, 0.91), (x + 0.24, 0.86)], "7a5230")
    p.poly([(x - 0.21, 0.91), (x, 1.24), (x + 0.21, 0.91)], "4c7a68")
    p.disc(x, 1.25, 0.022, GOLD)
    dial(p, x, 0.72, 0.145)
    p.poly([(x - 0.06, 0.10), (x - 0.06, 0.22)] + arc(x, 0.22, 0.06, pi, 0, 10) + [(x + 0.06, 0.10)], "5c3a28")
    for dx, r, t in ((0.42, 0.17, 0.0), (0.68, 0.11, 0.2), (-0.38, 0.13, 0.1)):
        cog(p, x + dx, 0.25, r, ("b0703c", "8c8c88", "d99a4a")[int(r * 30) % 3], 9, t)
    # Zeplin
    z, y = 1.62, 0.86
    p.poly([(z - 0.46, y + 0.03), (z - 0.64, y + 0.17), (z - 0.58, y), (z - 0.64, y - 0.17), (z - 0.46, y - 0.03)], RED)
    p.disc(z, y, 0.50, "c98a4c", LINE, 0.40)
    for e in (0.55, 0.0, -0.55):
        p.line([(z + 0.5 * cos(a) * 1.0, y + 0.20 * sin(a) * 1.0 * e / 0.55 if e else y) for a in (pi * k / 20 for k in range(21))], 0.010, tone("c98a4c", 0.68), round_=False)
    for dx in (-0.16, 0.16):
        p.line([(z + dx, y - 0.19), (z + dx * 0.8, y - 0.29)], 0.010, round_=False)
    p.blob([(z - 0.20, y - 0.28), (z - 0.17, y - 0.38), (z, y - 0.40), (z + 0.17, y - 0.38), (z + 0.22, y - 0.28), (z, y - 0.275)], "7a5230")
    for dx in (-0.09, 0.0, 0.09):
        p.disc(z + dx, y - 0.325, 0.024, GOLD, 0.006)
    p.disc(z - 0.25, y - 0.33, 0.016, "8c8c88", 0.006)
    p.disc(z - 0.265, y - 0.33, 0.012, CREAM, 0.006, 7.0)


def gears_b(p):
    """Kurmalı hayvanlar geçidi: fil, ördek, tavşan."""
    ground(p, "7a6244", 0.20, 0.008)
    for x, r, t, c in ((0.38, 0.20, 0.0, "c98a4c"), (1.80, 0.26, 0.1, "d99a4a"), (3.20, 0.20, 0.2, "c98a4c")):
        cog(p, x, 1.05, r, c, 12, t, "b0703c")
    def wheels(x, *at):
        for dx in at:
            p.disc(x + dx, 0.19, 0.065, "8c4a34")
            p.disc(x + dx, 0.19, 0.022, GOLD, 0.006)
    def key(x, y, way=1):
        p.line([(x, y), (x + way * 0.09, y + 0.05)], 0.018, "8c8c88", round_=False)
        for e in (1, -1):
            p.disc(x + way * 0.125 - e * way * 0.018, y + 0.07 + e * 0.036, 0.034, GOLD)
    # Fil
    x = 1.72
    for dx in (-0.24, 0.16):
        p.poly([(x + dx - 0.07, 0.22), (x + dx - 0.07, 0.46), (x + dx + 0.09, 0.46), (x + dx + 0.09, 0.22)], "8fa0a4")
    p.blob([(x - 0.36, 0.52), (x - 0.34, 0.72), (x - 0.12, 0.84), (x + 0.16, 0.80), (x + 0.28, 0.62), (x + 0.24, 0.42), (x - 0.04, 0.37), (x - 0.30, 0.40)], "a4b4b6")
    p.limb([(x + 0.46, 0.60), (x + 0.58, 0.48), (x + 0.60, 0.34), (x + 0.71, 0.34), (x + 0.72, 0.42)], 0.062, "a4b4b6")
    p.disc(x + 0.34, 0.68, 0.18, "a4b4b6")
    p.blob([(x + 0.24, 0.80), (x + 0.07, 0.82), (x + 0.03, 0.62), (x + 0.15, 0.50), (x + 0.26, 0.58)], "8fa0a4")
    p.poly([(x + 0.40, 0.56), (x + 0.50, 0.50), (x + 0.45, 0.60)], WHITE, 0.007)
    eye(p, x + 0.41, 0.71, 0.026)
    p.blob([(x - 0.24, 0.80), (x - 0.22, 0.58), (x - 0.02, 0.55), (x + 0.10, 0.80), (x - 0.06, 0.86)], RED)
    p.disc(x - 0.07, 0.70, 0.055, GOLD, 0.007)
    wheels(x, -0.23, 0.17)
    key(x - 0.34, 0.66, -1)
    # Ördek ile tavşan
    x = 0.66
    p.blob([(x - 0.30, 0.50), (x - 0.20, 0.30), (x + 0.10, 0.27), (x + 0.24, 0.38), (x + 0.16, 0.50), (x - 0.06, 0.47)], "e0b840")
    p.disc(x + 0.17, 0.58, 0.115, "e0b840")
    p.poly([(x + 0.26, 0.61), (x + 0.40, 0.575), (x + 0.265, 0.53)], "d9703a")
    eye(p, x + 0.195, 0.61, 0.024)
    p.blob([(x - 0.18, 0.44), (x - 0.08, 0.34), (x + 0.06, 0.35), (x + 0.03, 0.43)], tone("e0b840", 0.84), 0.008)
    wheels(x, -0.14, 0.12)
    key(x - 0.10, 0.50, -1)
    x = 2.92
    p.blob([(x - 0.24, 0.30), (x - 0.24, 0.46), (x - 0.05, 0.55), (x + 0.14, 0.46), (x + 0.18, 0.28), (x - 0.04, 0.26)], "c9a890")
    for dx, lean in ((0.13, -0.05), (0.21, 0.04)):
        p.limb([(x + dx, 0.70), (x + dx + lean * 0.5, 0.84), (x + dx + lean, 0.95)], 0.050, "c9a890")
    p.disc(x + 0.17, 0.62, 0.115, "c9a890")
    eye(p, x + 0.20, 0.645, 0.024)
    p.disc(x + 0.275, 0.60, 0.016, RED, 0.005)
    p.disc(x - 0.26, 0.38, 0.045, WHITE)
    wheels(x, -0.14, 0.12)
    key(x - 0.05, 0.545, -1)
    for x in (1.10, 2.56):
        star(p, x, 1.10, 0.05, CREAM, 4, 0.3)
        star(p, x, 0.95, 0.03, GOLD, 4, 0.3)


# --- 4: portreler köşkü ---

def bat(p, x, y, s, color="40304e", turn=0.0):
    q = lambda u, v: turned(x, y, u * s, v * s, turn)
    half = [(0.03, 0.05), (0.13, 0.13), (0.30, 0.10), (0.42, -0.02), (0.31, -0.02), (0.24, -0.08), (0.16, -0.03), (0.09, -0.09), (0.0, -0.07)]
    p.poly([q(u, v) for u, v in half] + [q(-u, v) for u, v in half[::-1]], color, LINE)
    for e in (1, -1):
        p.poly([q(e * 0.015, 0.10), q(e * 0.060, 0.17), q(e * 0.070, 0.08)], color, 0.008)
    p.disc(*q(0, 0.055), 0.078 * s, color, 0)
    for e in (1, -1):
        p.disc(*q(e * 0.030, 0.065), 0.016 * s, "f0c860", 0)


def ghost(p, x, y, s, way=1, color=WHITE):
    q = lambda u, v: (x + way * u * s, y + v * s)
    p.blob([q(-0.13, 0.28), q(0, 0.40), q(0.13, 0.28), q(0.16, 0.10), q(0.20, -0.02), q(0.10, 0.03), q(0.02, -0.03), q(-0.06, 0.03), q(-0.15, -0.02), q(-0.14, 0.12)], color)
    for e in (1, -1):
        p.disc(*q(e * 0.045 + 0.01, 0.285), 0.018 * s, INK, 0, 1.5)
    p.disc(*q(0.01, 0.215), 0.022 * s, INK, 0, 1.3)
    p.disc(*q(-0.085, 0.235), 0.022 * s, "d9a0b4", 0)
    p.disc(*q(0.105, 0.235), 0.022 * s, "d9a0b4", 0)


def bat_a(p):
    """Tepedeki köşk, dolunayın önünde yarasalar."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("8a78b8"))
    stars(p, 8, 30, "fff4d0", 0.55)
    moon(p, 1.80, 0.80, 0.46, "f0e0b0", False)
    hills(p, "6a5a98", (0.5, 0.8, 0.42), (3.2, 0.9, 0.46))
    hills(p, "504280", (1.8, 1.25, 0.46))
    castle(p, 1.80, 0.43, 0.92, "a48cc0", "4c3c78", "f0c860")
    p.ink = "241a30"
    for side in (1, -1):
        b = 1.8 + side * 1.30
        p.limb([(b, 0.16), (b - side * 0.04, 0.48), (b + side * 0.05, 0.78), (b - side * 0.02, 1.06)], 0.060, "6c5068", True)
        for y, dx, dy in ((0.50, 0.30, 0.22), (0.66, -0.26, 0.20), (0.80, 0.22, 0.20), (0.40, -0.26, 0.10)):
            p.line([(b, y), (b + side * dx * 0.5, y + dy * 0.45), (b + side * dx, y + dy)], 0.026, "6c5068", True)
    for x, y, s, t in ((0.95, 1.10, 0.70, 0.2), (1.42, 0.96, 0.45, -0.2), (2.30, 1.16, 0.62, -0.15), (2.66, 0.84, 0.48, 0.25), (1.95, 1.22, 0.34, 0.1)):
        bat(p, x, y, s, "2e2240", t)
    p.ink = INK
    ground(p, "40346a", 0.15)
    for x in (0.22, 0.86, 2.78, 3.38):
        p.poly([(x - 0.06, 0.10), (x - 0.06, 0.23)] + arc(x, 0.23, 0.06, pi, 0, 10) + [(x + 0.06, 0.10)], "c8c0d4")
        for y, w in ((0.235, 0.022), (0.205, 0.034), (0.175, 0.028)):
            p.line([(x - w, y), (x + w, y)], 0.008, "6c6480", round_=False)


def bat_b(p):
    """Hayaletlerin çay saati."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("7c5c94"))
    for k in range(7):
        x = 0.3 + 0.5 * k
        p.poly([(x - 0.20, 1.4), (x, 1.22), (x + 0.20, 1.4)], ("5a3f9a", "c98fb0")[k % 2])
    ground(p, "4c3a62", 0.20, 0.0)
    for x, w, s in ((0.95, 1, 1.45), (2.65, -1, 1.45), (0.40, 1, 1.0), (3.22, -1, 1.0)):
        ghost(p, x, 0.34 if s > 1.2 else 0.56, s, w)
    for x in (0.95, 2.65):
        p.poly([(x - 0.10, 0.90), (x + 0.12, 0.90), (x + 0.12, 0.925), (x - 0.10, 0.925)], "40304e")
        p.poly([(x - 0.06, 0.925), (x - 0.06, 1.08), (x + 0.08, 1.08), (x + 0.08, 0.925)], "40304e")
        p.line([(x - 0.06, 0.95), (x + 0.08, 0.95)], 0.020, RED, round_=False)
    p.poly([(1.24, 0.44), (1.24, 0.50), (2.36, 0.50), (2.36, 0.44)], "8c4a34")
    for x in (1.34, 2.26):
        p.poly([(x - 0.03, 0.14), (x - 0.03, 0.44), (x + 0.03, 0.44), (x + 0.03, 0.14)], "8c4a34")
    p.poly([(1.30, 0.50)] + [(1.30 + 0.1 * (k + 0.5 * j), 0.30 + (0.05 if j else 0.0)) for k in range(10) for j in (0, 1)] + [(2.30, 0.50)], CREAM)
    p.blob([(1.64, 0.53), (1.60, 0.66), (1.70, 0.76), (1.90, 0.76), (2.00, 0.66), (1.96, 0.53), (1.80, 0.505)], "4f9a94")
    p.limb([(1.97, 0.60), (2.07, 0.64), (2.11, 0.73)], 0.030, "4f9a94")
    p.line(arc(1.58, 0.65, 0.07, 1.0, 5.2, 12), 0.018, round_=False)
    p.disc(1.80, 0.79, 0.030, GOLD)
    for x in (1.42, 2.19):
        p.poly([(x - 0.055, 0.60), (x - 0.035, 0.51), (x + 0.035, 0.51), (x + 0.055, 0.60)], "f0c8d4")
        p.line([(x, 0.64), (x + 0.02, 0.68), (x - 0.01, 0.72), (x + 0.02, 0.77)], 0.009, "e0ccff")
    for x, y in ((1.80, 0.99), (1.62, 0.90), (1.99, 0.93)):
        star(p, x, y, 0.035, "f0c860", 4, 0.3)
    bat(p, 1.80, 1.16, 0.55)


# --- 5: opera ---

def note(p, x, y, s, color=INK, flag=True):
    p.disc(x, y, 0.038 * s, color, 0, 0.75, 0.35)
    p.line([(x + 0.033 * s, y), (x + 0.033 * s, y + 0.17 * s)], 0.014 * s, color, round_=False)
    if flag:
        p.line([(x + 0.033 * s, y + 0.17 * s), (x + 0.085 * s, y + 0.12 * s), (x + 0.075 * s, y + 0.06 * s)], 0.016 * s, color)


def drapes(p, color=RED, trim=GOLD):
    for side in (0, 1):
        m = lambda u: u if side == 0 else WIDE - u
        p.poly([(m(u), v) for u, v in ((-0.1, 1.5), (0.62, 1.5), (0.50, 1.10), (0.30, 0.80), (0.24, 0.55), (0.34, 0.08), (-0.1, 0.08))], color)
        for k in range(4):
            p.line([(m(0.08 + 0.13 * k), 1.38), (m(0.06 + 0.09 * k), 0.95), (m(0.04 + 0.055 * k), 0.58)], 0.012, tone(color, 0.68))
            p.line([(m(0.04 + 0.055 * k), 0.52), (m(0.05 + 0.07 * k), 0.10)], 0.012, tone(color, 0.68))
        p.line([(m(-0.02), 0.50), (m(0.12), 0.545), (m(0.27), 0.58)], 0.045, trim)
    p.poly([(-0.1, 1.5), (-0.1, 1.22)] + [(WIDE * (k + j / 8) / 6, 1.22 - 0.09 * sin(pi * j / 8)) for k in range(6) for j in range(8)] + [(3.7, 1.22), (3.7, 1.5)], color)
    for k in range(6):
        p.line([(WIDE * (k + j / 10) / 6, 1.225 - 0.09 * sin(pi * j / 10)) for j in range(11)], 0.018, trim, round_=False)


def lyre_a(p):
    """Soprano son notada; bardaklar çatlar, kediler kulağını tıkar."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("e8cf9c"))
    rays(p, 1.8, 0.72, 0.30, 2.0, 20, "f2e0b4", 0.05)
    p.poly([(-0.1, -0.1), (-0.1, 0.22), (3.7, 0.22), (3.7, -0.1)], "a8683c")
    for k in range(9):
        p.line([(0.2 + 0.4 * k, 0.22), (1.8 + (0.2 + 0.4 * k - 1.8) * 1.3, 0.0)], 0.008, tone("a8683c", 0.7), round_=False)
    drapes(p)
    x = 1.8
    for e in (1, -1):
        p.limb([(x + e * 0.19, 0.74), (x + e * 0.38, 0.84), (x + e * 0.50, 1.00)], 0.085, "e8b898")
        p.disc(x + e * 0.515, 1.02, 0.045, "e8b898")
    p.blob([(x - 0.20, 0.80), (x + 0.20, 0.80), (x + 0.24, 0.62), (x + 0.38, 0.30), (x + 0.42, 0.15), (x, 0.11), (x - 0.42, 0.15), (x - 0.38, 0.30), (x - 0.24, 0.62)], "4f7f9a")
    p.blob([(x - 0.21, 0.79), (x, 0.84), (x + 0.21, 0.79), (x + 0.18, 0.66), (x, 0.60), (x - 0.18, 0.66)], "9aa4ac")
    for k in range(-2, 3):
        p.disc(x + 0.14 * k, 0.24 - 0.015 * abs(k), 0.035, GOLD, 0.007)
    for e in (1, -1):
        p.limb([(x + e * 0.15, 0.98), (x + e * 0.21, 0.84), (x + e * 0.17, 0.66)], 0.052, "e0b04c")
        p.disc(x + e * 0.17, 0.64, 0.026, RED, 0.007)
    p.disc(x, 0.96, 0.165, "e8b898", LINE, 0.95)
    p.disc(x, 0.895, 0.060, "7a2c30", 0.009, 1.05)
    p.disc(x, 0.865, 0.032, "d9706c", 0, 0.7)
    for e in (1, -1):
        p.line(arc(x + e * 0.065, 0.985, 0.028, 0.3, pi - 0.3, 8), 0.011, round_=False)
        p.disc(x + e * 0.115, 0.915, 0.026, "e0907c", 0)
        p.limb([(x + e * 0.12, 1.10), (x + e * 0.22, 1.13), (x + e * 0.24, 1.23)], 0.036, CREAM, True)
    p.poly([(x + cos(a) * 0.155, 1.045 + sin(a) * 0.115) for a in (pi * k / 16 for k in range(17))], "9aa4ac")
    p.disc(x, 1.085, 0.022, GOLD, 0.006)
    for k, (dx, y, s) in enumerate(((0.70, 0.96, 0.9), (0.92, 0.80, 1.1), (1.12, 0.98, 0.8), (-0.72, 0.92, 1.0), (-0.95, 0.78, 0.85), (-1.10, 0.97, 1.0))):
        note(p, x + dx, y, s, (INK, RED)[k % 2])
    for dx, way in ((0.82, -1), (-0.82, 1)):
        cat(p, x + dx, 0.14, 0.80, ("8d8a90", "d98a3c")[way > 0], way, happy=False)


def swan(p, x, y, s, way=1, color=WHITE):
    q = lambda u, v: (x + way * u * s, y + v * s)
    p.limb([q(0.20, 0.10), q(0.34, 0.20), q(0.24, 0.34), q(0.20, 0.44), q(0.28, 0.50)], 0.048 * s, color)
    p.blob([q(-0.34, 0.22), q(-0.26, 0.03), q(0.0, -0.02), q(0.24, 0.04), q(0.22, 0.16), q(0.02, 0.18), q(-0.14, 0.24)], color)
    p.blob([q(-0.30, 0.28), q(-0.16, 0.08), q(0.10, 0.07), q(0.08, 0.18), q(-0.08, 0.26)], tone(color, 0.90))
    p.disc(*q(0.285, 0.505), 0.042 * s, color, LINE)
    p.poly([q(0.315, 0.520), q(0.385, 0.480), q(0.310, 0.475)], "d9823a", 0.007)
    p.disc(*q(0.293, 0.515), 0.009 * s + 0.002, INK, 0)
    crown(p, *q(0.275, 0.545), 0.055 * s, 0.045 * s, GOLD)


def dancer(p, x, y, s, way=1, dress="e8a0b4", hair="7a4a30"):
    q = lambda u, v: (x + way * u * s, y + v * s)
    p.limb([q(0, 0.36), q(0.01, 0.18), q(0, 0.03)], 0.040 * s, "f0d0bc")
    p.limb([q(0, 0.36), q(-0.16, 0.34), q(-0.30, 0.42)], 0.040 * s, "f0d0bc")
    p.limb([q(0.0, 0.56), q(0.13, 0.66), q(0.10, 0.82)], 0.030 * s, "f0d0bc")
    p.limb([q(0.0, 0.56), q(-0.13, 0.66), q(-0.08, 0.82)], 0.030 * s, "f0d0bc")
    p.blob([q(-0.20, 0.35), q(-0.10, 0.42), q(0.10, 0.42), q(0.20, 0.35), q(0.10, 0.325), q(0, 0.335), q(-0.10, 0.325)], dress)
    p.blob([q(-0.055, 0.40), q(-0.065, 0.56), q(0.065, 0.56), q(0.055, 0.40)], dress)
    p.disc(*q(0, 0.665), 0.070 * s, "f0d0bc")
    p.poly([q(cos(a) * 0.074, 0.675 + sin(a) * 0.074) for a in (pi * k / 12 for k in range(13))], hair, 0.007)
    p.disc(*q(0, 0.765), 0.030 * s, hair, 0.007)
    for e in (1, -1):
        p.line(arc(*q(e * 0.026, 0.650), 0.012 * s, 0.2, pi - 0.2, 6), 0.007, round_=False)


def lyre_b(p):
    """Kuğu gölü."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("5c6a9a"))
    stars(p, 12, 26, CREAM, 0.72)
    moon(p, 1.80, 1.05, 0.22)
    hills(p, "48588a", (0.4, 0.8, 0.66), (3.3, 0.8, 0.70), (1.8, 0.8, 0.52))
    p.poly([(-0.1, -0.1), (-0.1, 0.44), (3.7, 0.44), (3.7, -0.1)], "6f9ab4")
    for y, w in ((0.37, 0.16), (0.30, 0.26), (0.22, 0.20), (0.14, 0.30)):
        p.line([(1.8 - w, y), (1.8 + w, y)], 0.014, CREAM, round_=False)
    for k in range(10):
        x = 0.14 + 0.37 * k
        p.line([(x, 0.10 + 0.05 * (k % 3)), (x + 0.07, 0.125 + 0.05 * (k % 3)), (x + 0.14, 0.10 + 0.05 * (k % 3))], 0.009, "b4d0d8")
    swan(p, 1.16, 0.24, 1.12, 1)
    swan(p, 2.44, 0.24, 1.12, -1)
    for x in (0.52, 3.08):
        p.poly([(x - 0.36, 0.14), (x - 0.28, 0.22), (x + 0.28, 0.22), (x + 0.36, 0.14)], "8a7a5c")
    dancer(p, 0.52, 0.19, 1.15, 1)
    dancer(p, 3.08, 0.19, 1.15, -1, "c9b0e0", "40304e")
    for x in (1.62, 1.98, 1.80):
        p.disc(x, 0.10, 0.075, "4f8a5c", 0.008, 0.35)
        for k in range(5):
            p.disc(x + (k - 2) * 0.020, 0.135 - abs(k - 2) * 0.006, 0.017, "f0b0c8", 0.005, 1.5, -(k - 2) * 0.3)


# --- 6: korsan ---

def ship(p, x, y, s, hull="8c5430", sail=CREAM, way=1):
    q = lambda u, v: (x + way * u * s, y + v * s)
    for u, v in ((-0.22, 0.86), (0.14, 0.98)):
        p.line([q(u, 0.15), q(u, v)], 0.022 * s, "5c3a28", round_=False)
    for u, low, high, w in ((-0.22, 0.30, 0.56, 0.17), (-0.22, 0.58, 0.78, 0.13), (0.14, 0.30, 0.62, 0.20), (0.14, 0.64, 0.88, 0.15)):
        p.blob([q(u - w, high), q(u, high + 0.01), q(u + w, high), q(u + w * 1.05 + 0.04, (low + high) / 2), q(u + w * 1.05, low), q(u + 0.04, low + 0.035), q(u - w * 1.05, low), q(u - w * 0.90 + 0.04, (low + high) / 2)], sail)
    p.disc(*q(0.18, 0.47), 0.070 * s, INK, 0)
    for e in (1, -1):
        p.disc(*q(0.18 + e * 0.026, 0.475), 0.018 * s, sail, 0)
    p.line([q(0.145, 0.395), q(0.215, 0.395)], 0.020 * s, round_=False)
    p.blob([q(-0.46, 0.34), q(-0.40, 0.10), q(-0.20, 0.0), q(0.20, 0.0), q(0.38, 0.10), q(0.54, 0.30), q(0.30, 0.19), q(-0.16, 0.18), q(-0.30, 0.30)], hull)
    p.line([q(-0.38, 0.16), q(-0.10, 0.10), q(0.20, 0.10), q(0.42, 0.20)], 0.014 * s, tone(hull, 0.62))
    for k in range(4):
        p.disc(*q(-0.22 + 0.14 * k, 0.065), 0.022 * s, GOLD, 0.006)
    p.poly([q(0.14, 0.98), q(0.34, 0.94), q(0.14, 0.89)], RED)


def sea(p, color, y, foam, seed=0.0):
    p.poly([(-0.1, -0.1)] + [(-0.1 + 3.8 * k / 120, y + 0.028 * abs(sin(k * 0.24 + seed))) for k in range(121)] + [(3.7, -0.1)], color)
    for k in range(10):
        x = 0.05 + 0.38 * k + 0.1 * sin(seed * 7)
        p.line(arc(x, y - 0.075, 0.055, 0.2, 2.6, 10), 0.010, foam, round_=False)


def helm_a(p):
    """Ahtapot kalyonu kucaklar."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("c9d0b4"))
    cloud(p, 0.55, 1.14, 1.2, "8fa0a4")
    cloud(p, 2.10, 1.20, 0.8, "8fa0a4")
    cloud(p, 3.20, 1.10, 1.1, "8fa0a4")
    sea(p, "3f8088", 0.46, "a0ccc8")
    arms = [([(2.15, 0.30), (1.96, 0.56), (1.90, 0.86), (2.06, 1.04), (2.16, 0.96), (2.09, 0.88)], 0.085), ([(3.05, 0.30), (3.28, 0.55), (3.36, 0.86), (3.22, 1.02), (3.12, 0.94)], 0.085)]
    for path, w in arms:
        p.limb(path, w, "b8433a", True)
    ship(p, 1.08, 0.36, 0.98)
    p.blob([(2.30, 0.34), (2.22, 0.66), (2.36, 0.94), (2.60, 1.03), (2.84, 0.94), (2.98, 0.66), (2.90, 0.34), (2.60, 0.26)], "b8433a")
    for x, y, r in ((2.42, 0.86, 0.030), (2.52, 0.94, 0.022), (2.80, 0.84, 0.026)):
        p.disc(x, y, r, "d97a64", 0)
    for e in (1, -1):
        eye(p, 2.60 + e * 0.115, 0.68, 0.085, -0.45)
        p.line([(2.60 + e * 0.20, 0.80), (2.60 + e * 0.05, 0.765)], 0.018, round_=False)
    smile(p, 2.60, 0.52, 0.08, 0.012)
    p.limb([(2.32, 0.30), (2.04, 0.34), (1.72, 0.46), (1.62, 0.66), (1.72, 0.76), (1.78, 0.68)], 0.075, "b8433a", True)
    for x, y in ((2.06, 0.355), (1.93, 0.395), (1.80, 0.445), (1.69, 0.53)):
        p.disc(x, y, 0.014, "f0c0a8", 0)
    sea(p, "2f6a78", 0.22, "8fc0c0", 1.1)
    fish(p, 0.34, 0.13, 0.75, GOLD, 1, 0.2)
    fish(p, 3.24, 0.12, 0.75, "d9785c", -1, -0.1)


def helm_b(p):
    """Define haritası: ada, noktalı yol, çarpı, balina."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("dcc48c"))
    for k in range(18):
        x, y = 0.2 + 0.41 * (k % 9) + 0.18 * (k // 9), 0.20 + 1.02 * (k // 9) - 0.10 * (k % 2)
        p.line([(x, y), (x + 0.05, y + 0.022), (x + 0.10, y), (x + 0.15, y + 0.022)], 0.009, "8a9a80")
    p.blob([(0.80, 0.42), (0.92, 0.80), (1.30, 1.04), (1.75, 0.98), (2.15, 1.10), (2.60, 0.92), (2.72, 0.58), (2.44, 0.32), (1.90, 0.38), (1.40, 0.26), (1.02, 0.28)], "b8b070")
    p.blob([(0.90, 0.46), (1.00, 0.76), (1.32, 0.97), (1.75, 0.91), (2.14, 1.02), (2.52, 0.87), (2.62, 0.58), (2.40, 0.39), (1.90, 0.45), (1.40, 0.33), (1.06, 0.35)], "9aa860", 0)
    for x, y, h in ((1.34, 0.66, 0.20), (1.50, 0.64, 0.15)):
        p.poly([(x - h * 0.75, y), (x, y + h), (x + h * 0.75, y)], "8a7a5c")
        p.poly([(x - h * 0.24, y + h * 0.68), (x, y + h), (x + h * 0.24, y + h * 0.68), (x + 0.02, y + h * 0.58), (x - 0.03, y + h * 0.66)], WHITE, 0.007)
    for x, y in ((2.06, 0.76), (2.44, 0.66)):
        p.limb([(x, y - 0.16), (x + 0.03, y - 0.05), (x + 0.02, y + 0.05)], 0.022, "a8743e")
        for a in (0.2, 0.9, 1.6, 2.3, 3.0):
            p.line([(x + 0.02, y + 0.05), (x + 0.02 + cos(a) * 0.07, y + 0.085 + sin(a) * 0.03), (x + 0.02 + cos(a) * 0.14, y + 0.03 + sin(a) * 0.05)], 0.026, "4c7a44", True)
    path = smooth([(0.98, 0.46), (1.16, 0.56), (1.24, 0.44), (1.50, 0.46), (1.72, 0.60), (1.78, 0.78), (1.98, 0.62), (2.18, 0.52)], 10)
    for k in range(0, len(path) - 3, 5):
        p.line([path[k], path[k + 2]], 0.018, RED, round_=False)
    for e in (1, -1):
        p.line([(2.25 - e * 0.065, 0.43), (2.25 + e * 0.065, 0.56)], 0.032, RED, round_=False)
    # Pusula gülü, balina, kalyon
    for k in range(8):
        a = pi * k / 4
        r = 0.21 if k % 2 == 0 else 0.12
        p.poly([(3.16 + cos(a) * r, 1.02 + sin(a) * r), (3.16 + cos(a + 0.4) * 0.05, 1.02 + sin(a + 0.4) * 0.05), (3.16, 1.02), (3.16 + cos(a - 0.4) * 0.05, 1.02 + sin(a - 0.4) * 0.05)], RED if k % 2 == 0 else GOLD, 0.008)
    p.blob([(2.88, 0.36), (2.96, 0.48), (3.14, 0.50), (3.30, 0.40), (3.38, 0.46), (3.48, 0.50), (3.42, 0.36), (3.24, 0.25), (2.98, 0.25)], "5f8a9a")
    p.disc(2.98, 0.38, 0.013, INK, 0)
    smile(p, 2.965, 0.325, 0.045, 0.008)
    for e in (1, -1):
        p.line([(3.08, 0.50), (3.08 + e * 0.02, 0.60), (3.08 + e * 0.08, 0.63), (3.08 + e * 0.10, 0.58)], 0.012, "5f8a9a")
    ship(p, 0.44, 0.74, 0.50)


# --- 7: buz ---

def penguin(p, x, y, s, way=1, scarf=RED, lean=0.0):
    q = lambda u, v: turned(x, y, way * u * s, v * s, lean)
    for e in (1, -1):
        p.poly([q(e * 0.02, 0.0), q(e * 0.11, 0.0), q(e * 0.06, 0.05)], "e0963c")
    p.limb([q(0.13, 0.32), q(0.22, 0.24), q(0.26, 0.15)], 0.045 * s, "35445c", True)
    p.limb([q(-0.13, 0.32), q(-0.22, 0.26), q(-0.27, 0.20)], 0.045 * s, "35445c", True)
    p.blob([q(-0.15, 0.10), q(-0.15, 0.34), q(-0.10, 0.50), q(0.0, 0.55), q(0.10, 0.50), q(0.15, 0.34), q(0.15, 0.10), q(0, 0.02)], "35445c")
    p.blob([q(-0.10, 0.09), q(-0.10, 0.30), q(-0.06, 0.46), q(0.0, 0.44), q(0.06, 0.46), q(0.10, 0.30), q(0.10, 0.09), q(0, 0.05)], WHITE, 0)
    for e in (1, -1):
        p.disc(*q(e * 0.042, 0.445), 0.014 * s + 0.002, INK, 0)
    p.poly([q(-0.028, 0.415), q(0.028, 0.415), q(0.0, 0.370)], "e0963c", 0.006)
    p.line([q(-0.12, 0.345), q(0, 0.325), q(0.12, 0.345)], 0.050 * s, scarf)
    p.line([q(0.07, 0.33), q(0.10, 0.24), q(0.08, 0.17)], 0.042 * s, scarf)


def pine(p, x, y, s, color="4c7a78"):
    p.poly([(x - 0.025 * s, y), (x - 0.025 * s, y + 0.10 * s), (x + 0.025 * s, y + 0.10 * s), (x + 0.025 * s, y)], "7a5230")
    for k in range(3):
        w, b = (0.20 - 0.045 * k) * s, y + (0.07 + 0.13 * k) * s
        p.poly([(x - w, b), (x, b + 0.24 * s), (x + w, b)], color)
        p.poly([(x - w * 0.42, b + 0.14 * s), (x, b + 0.24 * s), (x + w * 0.42, b + 0.14 * s), (x + w * 0.15, b + 0.115 * s), (x - w * 0.12, b + 0.15 * s)], WHITE, 0.006)


def flake(p, x, y, r, color=WHITE, wide=0.011):
    for k in range(6):
        a = tau * k / 6 + pi / 6
        p.line([(x, y), (x + cos(a) * r, y + sin(a) * r)], wide, color, round_=False)
        for e in (1, -1):
            q = (x + cos(a) * r * 0.6, y + sin(a) * r * 0.6)
            p.line([q, (q[0] + cos(a + e * 0.9) * r * 0.32, q[1] + sin(a + e * 0.9) * r * 0.32)], wide * 0.8, color, round_=False)


def aurora(p, colors):
    for k, c in enumerate(colors):
        y = 1.12 - 0.13 * k
        p.poly([(-0.1 + 3.8 * j / 40, y + 0.07 * sin(j * 0.34 + k)) for j in range(41)] + [(3.7 - 3.8 * j / 40, y - 0.10 + 0.07 * sin((40 - j) * 0.34 + k + 0.3)) for j in range(41)], c, 0)


def frost_a(p):
    """Taçlı kutup ayısı, kuzey ışıklarının altında."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("3f5a88"))
    aurora(p, ("5f9a9c", "7cb8a4", "8c8cc0"))
    stars(p, 21, 22, WHITE, 0.80)
    hills(p, "7c9cc0", (0.5, 0.8, 0.56), (3.1, 0.9, 0.60))
    ground(p, "dce8ee", 0.24, 0.025)
    for x, s in ((0.28, 1.0), (0.66, 0.72), (3.34, 1.0), (2.96, 0.70)):
        pine(p, x, 0.17, s)
    x = 1.8
    p.poly([(x - 0.52, 0.10), (x - 0.46, 0.34), (x + 0.46, 0.34), (x + 0.52, 0.10)], "a8d0e4")
    for k in range(-3, 4):
        p.poly([(x + 0.13 * k - 0.055, 0.34), (x + 0.13 * k + 0.02, 0.50 + 0.10 * abs(k) ** 1.3), (x + 0.13 * k + 0.055, 0.34)], "c4e4f0")
    p.blob([(x - 0.30, 0.34), (x - 0.30, 0.60), (x - 0.18, 0.82), (x + 0.18, 0.82), (x + 0.30, 0.60), (x + 0.30, 0.34), (x, 0.29)], WHITE)
    p.disc(x, 0.52, 0.16, "e4ecf0", 0, 1.15)
    for e in (1, -1):
        p.limb([(x + e * 0.24, 0.70), (x + e * 0.33, 0.58), (x + e * 0.25, 0.46)], 0.110, WHITE)
        p.disc(x + e * 0.17, 0.335, 0.085, WHITE, LINE, 0.75)
        p.disc(x + e * 0.17, 0.325, 0.035, "b4c4d0", 0, 0.8)
        p.disc(x + e * 0.145, 1.055, 0.055, WHITE)
        p.disc(x + e * 0.145, 1.055, 0.028, "d9b0b0", 0)
    p.disc(x, 0.95, 0.185, WHITE, LINE, 0.90)
    p.disc(x, 0.895, 0.080, "e4ecf0", 0.008, 0.75)
    p.disc(x, 0.925, 0.030, INK, 0, 0.75)
    smile(p, x, 0.885, 0.030, 0.008)
    for e in (1, -1):
        p.disc(x + e * 0.072, 0.985, 0.017, INK, 0)
    crown(p, x, 1.10, 0.20, 0.13, "8cd0ec")
    p.line([(x - 0.20, 0.775), (x, 0.735), (x + 0.20, 0.775)], 0.060, "4f7fc0")
    penguin(p, 1.02, 0.14, 0.92, 1)
    penguin(p, 2.58, 0.14, 0.92, -1, GOLD)


def frost_b(p):
    """Penguenler kızakta ve buz pateninde."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("9cc4dc"))
    for x, y, r in ((0.35, 1.14, 0.075), (0.95, 1.00, 0.05), (1.62, 1.18, 0.065), (2.30, 1.05, 0.045), (2.85, 1.19, 0.07), (3.34, 0.98, 0.055)):
        flake(p, x, y, r)
    hills(p, "c4dcea", (2.6, 1.2, 0.44), (1.0, 0.9, 0.36))
    p.poly([(-0.1, -0.1), (-0.1, 1.02), (0.25, 0.94), (0.70, 0.66), (1.20, 0.40), (1.75, 0.25), (2.3, 0.20), (3.7, 0.20), (3.7, -0.1)], "eaf2f4")
    pine(p, 0.26, 0.90, 0.72)
    for x in (2.78, 3.38):
        pine(p, x, 0.25, 0.95)
    a = -0.46
    o = (1.02, 0.56)
    q = lambda u, v: turned(o[0], o[1], u, v, a)
    penguin(p, *q(-0.15, 0.07), 0.80, 1, GOLD, a)
    penguin(p, *q(0.13, 0.07), 0.80, 1, RED, a)
    p.poly([q(-0.34, 0.05), q(-0.34, 0.085), q(0.34, 0.085), q(0.34, 0.05)], "b8683c")
    p.line([q(-0.34, 0.0), q(0.32, 0.0), q(0.42, 0.05), q(0.38, 0.13)], 0.022, RED)
    for u in (-0.2, 0.18):
        p.line([q(u, 0.0), q(u, 0.05)], 0.016, round_=False)
    for k in range(5):
        x, y = q(-0.46 - 0.07 * k, 0.0 + 0.035 * (k % 2))
        p.disc(x, y, 0.030 - 0.003 * k, WHITE, 0.007)
    p.disc(2.32, 0.155, 0.56, "b4dcec", LINE, 0.15)
    penguin(p, 2.12, 0.17, 0.98, 1, "5f9a6c", -0.12)
    penguin(p, 2.58, 0.16, 0.84, -1, "8c6ab0", -0.20)
    p.line([(1.95, 0.12), (2.16, 0.10), (2.40, 0.125)], 0.008, WHITE)


# --- 8: oyuncak ---

def teddy(p, x, y, s, fur="b07c4a", way=1, bow=RED):
    q = lambda u, v: (x + way * u * s, y + v * s)
    for e in (1, -1):
        p.disc(*q(e * 0.11, 0.03), 0.070 * s, fur, LINE, 0.85)
        p.disc(*q(e * 0.11, 0.025), 0.034 * s, CREAM, 0, 0.85)
        p.limb([q(e * 0.12, 0.26), q(e * 0.21, 0.20), q(e * 0.22, 0.12)], 0.070 * s, fur)
        p.disc(*q(e * 0.125, 0.535), 0.055 * s, fur)
        p.disc(*q(e * 0.125, 0.535), 0.028 * s, CREAM, 0)
    p.disc(*q(0, 0.17), 0.150 * s, fur, LINE, 1.05)
    p.disc(*q(0, 0.155), 0.085 * s, CREAM, 0, 1.1)
    p.disc(*q(0, 0.43), 0.155 * s, fur, LINE, 0.90)
    p.disc(*q(0, 0.385), 0.065 * s, CREAM, 0.007, 0.78)
    p.disc(*q(0, 0.408), 0.022 * s, INK, 0, 0.75)
    smile(p, *q(0, 0.375), 0.024 * s, 0.007)
    for e in (1, -1):
        eye(p, *q(e * 0.062, 0.460), 0.017 * s + 0.002, 0, False)
        p.poly([q(0, 0.300), q(e * 0.085, 0.335), q(e * 0.085, 0.262)], bow, 0.008)
    p.disc(*q(0, 0.298), 0.020 * s, GOLD, 0.006)


def balloon(p, x, y, r, color, to):
    p.line([(x, y - r), ((x + to[0]) / 2 + 0.03, (y + to[1]) / 2), to], 0.007)
    p.poly([(x - 0.018, y - r * 1.18 - 0.02), (x, y - r * 1.10), (x + 0.018, y - r * 1.18 - 0.02)], color, 0.006)
    p.disc(x, y, r, color, LINE, 1.15)
    p.disc(x - r * 0.35, y + r * 0.45, r * 0.18, tone(color, 1.5), 0, 1.5, 0.5)


def abacus_a(p):
    """Sallanan atın üstünde ayıcık, balonlarıyla."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("f0d4dc"))
    for k in range(9):
        star(p, 0.28 + 0.38 * k, 1.20 - 0.10 * (k % 2), 0.036, ("e0a63c", "8fb8d8")[k % 2], 5, 0.5)
    ground(p, "9cc490", 0.20, 0.012)
    for x, c, n in ((0.36, "5f97c8", "A"), (0.60, RED, "B"), (0.48, "e0b040", "C"), (3.10, "6fae6a", "1"), (3.34, "e0b040", "2"), (3.22, "9a78c0", "3")):
        y = 0.14 if n in "AB12" else 0.37
        p.poly([(x - 0.115, y), (x - 0.115, y + 0.23), (x + 0.115, y + 0.23), (x + 0.115, y)], c)
        p.poly([(x - 0.080, y + 0.035), (x - 0.080, y + 0.195), (x + 0.080, y + 0.195), (x + 0.080, y + 0.035)], CREAM, 0.006)
        if n in "A1":
            star(p, x, y + 0.115, 0.060, c)
        elif n in "B2":
            p.disc(x, y + 0.115, 0.045, c, 0)
        else:
            p.poly([(x - 0.050, y + 0.070), (x, y + 0.165), (x + 0.050, y + 0.070)], c, 0)
    x = 1.72
    p.limb([(x - 0.58, 0.28), (x - 0.34, 0.16), (x, 0.13), (x + 0.34, 0.16), (x + 0.58, 0.28)], 0.045, "4f7fb0")
    for u, v in ((-0.22, -0.34), (0.20, 0.34)):
        p.limb([(x + u, 0.46), (x + v, 0.19)], 0.060, CREAM)
    p.blob([(x - 0.38, 0.56), (x - 0.30, 0.68), (x, 0.63), (x + 0.24, 0.70), (x + 0.32, 0.52), (x + 0.16, 0.42), (x - 0.24, 0.42)], CREAM)
    p.limb([(x + 0.24, 0.60), (x + 0.36, 0.80), (x + 0.42, 0.90)], 0.140, CREAM)
    p.blob([(x + 0.34, 0.98), (x + 0.48, 0.97), (x + 0.64, 0.84), (x + 0.60, 0.76), (x + 0.46, 0.80), (x + 0.36, 0.84)], CREAM)
    p.poly([(x + 0.36, 0.96), (x + 0.38, 1.06), (x + 0.43, 0.965)], CREAM)
    eye(p, x + 0.47, 0.905, 0.016, 0, False)
    for k in range(5):
        p.limb([(x + 0.33 - 0.035 * k, 0.96 - 0.08 * k), (x + 0.24 - 0.035 * k, 0.94 - 0.08 * k), (x + 0.22 - 0.035 * k, 0.86 - 0.08 * k)], 0.030, RED)
    p.limb([(x - 0.36, 0.62), (x - 0.50, 0.62), (x - 0.54, 0.46)], 0.050, RED, True)
    p.blob([(x - 0.20, 0.68), (x - 0.16, 0.50), (x + 0.06, 0.48), (x + 0.12, 0.66), (x - 0.04, 0.64)], "9a78c0")
    teddy(p, x - 0.04, 0.62, 0.95)
    for bx, by, c in ((1.16, 1.08, "5f97c8"), (0.98, 0.88, "e0b040"), (1.34, 0.92, "6fae6a")):
        balloon(p, bx, by, 0.105, c, (x - 0.25, 0.75))
    teddy(p, 2.72, 0.15, 0.78, "d9b48c", -1, "5f97c8")


def abacus_b(p):
    """Oyuncak tren: lokomotifte ayıcık, vagonlarda yıldızlar ve bir kurşun asker."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("bcd8e4"))
    hills(p, "a8cc98", (0.6, 0.9, 0.46), (2.0, 0.9, 0.38), (3.3, 0.8, 0.50))
    cloud(p, 0.62, 1.12, 0.9)
    cloud(p, 1.55, 1.18, 0.7)
    p.poly([(-0.1, -0.1), (-0.1, 0.17), (3.7, 0.17), (3.7, -0.1)], "c8a06c")
    for k in range(19):
        p.line([(0.02 + 0.2 * k, 0.085), (0.02 + 0.2 * k, 0.165)], 0.035, "8c5a38", round_=False)
    p.line([(0, 0.165), (3.6, 0.165)], 0.018, "7a7a80", round_=False)
    def wheel(x, r, c):
        p.disc(x, 0.175 + r, r, c)
        for k in range(4):
            a = pi * k / 4
            p.line([(x - cos(a) * r * 0.75, 0.175 + r - sin(a) * r * 0.75), (x + cos(a) * r * 0.75, 0.175 + r + sin(a) * r * 0.75)], 0.008, round_=False)
        p.disc(x, 0.175 + r, r * 0.25, GOLD, 0.006)
    x = 2.62
    teddy(p, x - 0.24, 0.50, 0.72, bow="5f97c8")
    p.poly([(x - 0.46, 0.30), (x - 0.46, 0.68), (x - 0.02, 0.68), (x - 0.02, 0.30)], RED)
    p.poly([(x - 0.42, 0.68), (x - 0.42, 1.06), (x - 0.385, 1.06), (x - 0.385, 0.68)], RED, 0.008)
    p.poly([(x - 0.09, 0.68), (x - 0.09, 1.06), (x - 0.055, 1.06), (x - 0.055, 0.68)], RED, 0.008)
    p.blob([(x - 0.54, 1.05), (x - 0.24, 1.13), (x + 0.06, 1.05), (x - 0.24, 1.03)], "4f7fb0")
    p.poly([(x - 0.02, 0.34), (x - 0.02, 0.66), (x + 0.44, 0.66), (x + 0.44, 0.34)], "4f7fb0")
    p.disc(x + 0.44, 0.50, 0.16, "e0b040")
    p.disc(x + 0.46, 0.51, 0.085, CREAM, 0.007)
    for e in (1, -1):
        p.disc(x + 0.46 + e * 0.030, 0.530, 0.011, INK, 0)
    smile(p, x + 0.46, 0.492, 0.030, 0.008)
    p.poly([(x + 0.24, 0.66), (x + 0.20, 0.86), (x + 0.38, 0.86), (x + 0.34, 0.66)], "6fae6a")
    p.disc(x + 0.12, 0.68, 0.055, GOLD)
    for dx, y, s in ((0.30, 1.00, 0.35), (0.10, 1.13, 0.50), (-0.28, 1.22, 0.60)):
        cloud(p, x + dx, y, s)
    for dx, r in ((-0.30, 0.10), (0.02, 0.085), (0.24, 0.085)):
        wheel(x + dx, r, "b8433a")
    p.poly([(x + 0.40, 0.18), (x + 0.44, 0.34), (x + 0.64, 0.18)], GOLD)
    for k, (cx, c) in enumerate(((1.66, "e0b040"), (0.94, "6fae6a"), (0.26, "9a78c0"))):
        p.line([(cx + 0.26, 0.32), (cx + 0.46, 0.32)], 0.020, round_=False)
        if k == 0:
            for dx, dy, col in ((-0.17, 0.62, RED), (0.0, 0.67, "5f97c8"), (0.17, 0.62, "6fae6a"), (-0.09, 0.73, "e8a0b4"), (0.10, 0.75, "9a78c0")):
                p.disc(cx + dx, dy, 0.095, col)
                star(p, cx + dx, dy, 0.045, CREAM)
        elif k == 1:
            p.poly([(cx - 0.09, 0.50), (cx - 0.09, 0.76), (cx + 0.09, 0.76), (cx + 0.09, 0.50)], RED)
            p.line([(cx - 0.085, 0.72), (cx + 0.085, 0.56)], 0.024, CREAM, round_=False)
            p.disc(cx, 0.84, 0.080, "f0d0bc")
            p.blob([(cx - 0.085, 0.88), (cx - 0.095, 1.02), (cx, 1.10), (cx + 0.095, 1.02), (cx + 0.085, 0.88), (cx, 0.865)], "35303c")
            for e in (1, -1):
                p.disc(cx + e * 0.030, 0.842, 0.009, INK, 0)
            smile(p, cx, 0.812, 0.022, 0.007)
        else:
            cat(p, cx, 0.48, 0.78, "d98a3c", 1, False)
        p.poly([(cx - 0.28, 0.30), (cx - 0.31, 0.58), (cx + 0.31, 0.58), (cx + 0.28, 0.30)], c)
        star(p, cx, 0.435, 0.075, CREAM, 5, 0.5, 0, 0.007)
        wheel(cx - 0.16, 0.08, "8c5a38")
        wheel(cx + 0.16, 0.08, "8c5a38")


# --- 9: simyacı ---

def toadstool(p, x, y, s, cap, spots=CREAM, stem=CREAM, lean=0.0):
    p.blob([(x - 0.055 * s, y), (x - 0.040 * s + lean * 0.5, y + 0.20 * s), (x - 0.050 * s + lean, y + 0.36 * s), (x + 0.050 * s + lean, y + 0.36 * s), (x + 0.040 * s + lean * 0.5, y + 0.20 * s), (x + 0.065 * s, y)], stem)
    cx, cy = x + lean, y + 0.34 * s
    p.poly([(cx + cos(a) * 0.21 * s, cy + sin(a) * 0.20 * s) for a in (pi * k / 20 for k in range(21))] + [(cx - 0.10 * s, cy - 0.025 * s), (cx + 0.10 * s, cy - 0.025 * s)], cap)
    for u, v, r in ((-0.11, 0.07, 0.030), (0.0, 0.13, 0.038), (0.11, 0.06, 0.032), (0.05, 0.04, 0.020), (-0.045, 0.035, 0.018)):
        p.disc(cx + u * s, cy + v * s, r * s, spots, 0, 0.9)


def flask(p, x, y, s, liquid, glass="d4e8e0"):
    q = lambda u, v: (x + u * s, y + v * s)
    p.blob([q(-0.035, 0.30), q(-0.035, 0.20), q(-0.12, 0.10), q(-0.10, 0.01), q(0.10, 0.01), q(0.12, 0.10), q(0.035, 0.20), q(0.035, 0.30)], glass)
    p.blob([q(-0.105, 0.105), q(-0.088, 0.025), q(0.088, 0.025), q(0.105, 0.105), q(0, 0.118)], liquid, 0)
    p.poly([q(-0.050, 0.30), q(-0.050, 0.325), q(0.050, 0.325), q(0.050, 0.30)], glass, 0.008)
    for u, v, r in ((0.0, 0.16, 0.012), (0.02, 0.37, 0.016), (-0.02, 0.43, 0.011)):
        p.disc(*q(u, v), r * s, tone(liquid, 1.3), 0.005)


def frog(p, x, y, s, color="6fae4a", way=1):
    q = lambda u, v: (x + way * u * s, y + v * s)
    for e in (1, -1):
        p.blob([q(e * 0.10, 0.02), q(e * 0.24, 0.0), q(e * 0.24, 0.10), q(e * 0.14, 0.16)], tone(color, 0.86))
    p.blob([q(-0.16, 0.08), q(-0.15, 0.24), q(0, 0.30), q(0.15, 0.24), q(0.16, 0.08), q(0, 0.01)], color)
    p.disc(*q(0, 0.11), 0.095 * s, "d8e0a0", 0, 0.8)
    for e in (1, -1):
        p.disc(*q(e * 0.085, 0.300), 0.052 * s, color)
        eye(p, *q(e * 0.085, 0.305), 0.032 * s, 0.2)
    p.line(arc(*q(0, 0.255), 0.090 * s, pi + 0.5, tau - 0.5, 10), 0.010, round_=False)


def flasks_a(p):
    """Simyacı kazanını karıştırır, buhardan kurbağa çıkar."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("5f8f74"))
    for k in range(12):
        star(p, 0.22 + 0.29 * k, 1.20 - 0.09 * (k % 2), 0.026, "d8e0a0", 4, 0.3)
    ground(p, "6a5a4c", 0.20, 0.0)
    for y, x0, x1 in ((0.72, 2.56, 3.40), (1.06, 2.66, 3.40)):
        p.poly([(x0, y - 0.035), (x0, y), (x1, y), (x1, y - 0.035)], "8c5a38")
    for x, y, c, s in ((2.72, 0.72, "c05ab0", 0.62), (2.96, 0.72, "e0a63c", 0.74), (3.22, 0.72, "5f97c8", 0.62), (2.84, 1.06, "b8433a", 0.50), (3.10, 1.06, "7fd060", 0.52)):
        flask(p, x, y, s, c)
    for k in range(4):
        p.poly([(2.62 + 0.20 * k, 0.16), (2.62 + 0.20 * k, 0.16 + (0.34, 0.40, 0.30, 0.37)[k]), (2.79 + 0.20 * k, 0.16 + (0.34, 0.40, 0.30, 0.37)[k]), (2.79 + 0.20 * k, 0.16)], (RED, "5f97c8", "9a78c0", GOLD)[k])
        p.line([(2.65 + 0.20 * k, 0.24), (2.76 + 0.20 * k, 0.24)], 0.012, CREAM, round_=False)
    # Buhar
    p.blob([(1.34, 0.64), (1.20, 0.84), (1.36, 0.98), (1.26, 1.16), (1.56, 1.27), (1.86, 1.25), (2.12, 1.14), (2.02, 0.98), (2.18, 0.82), (2.04, 0.64), (1.70, 0.60)], "b8dc8c")
    for x, y, r in ((1.34, 0.86, 0.05), (1.98, 1.08, 0.06), (1.40, 1.10, 0.035), (2.02, 0.80, 0.035)):
        p.line(arc(x, y, r, 0.3, 4.6, 14), 0.010, "8fc06a", round_=False)
    frog(p, 1.69, 0.79, 1.08)
    crown(p, 1.69, 1.125, 0.13, 0.085)
    # Kazan
    for dx in (-0.28, -0.10, 0.10, 0.28):
        p.poly([(1.69 + dx - 0.07, 0.13), (1.69 + dx - 0.02, 0.25), (1.69 + dx + 0.01, 0.19), (1.69 + dx + 0.05, 0.27), (1.69 + dx + 0.08, 0.13)], ("e0963c", RED)[int(abs(dx) > 0.2)])
    p.blob([(1.28, 0.58), (1.24, 0.40), (1.40, 0.24), (1.69, 0.20), (1.98, 0.24), (2.14, 0.40), (2.10, 0.58), (1.69, 0.56)], "40404c")
    p.disc(1.69, 0.59, 0.45, "54545f", LINE, 0.15)
    p.disc(1.69, 0.595, 0.37, "7fc04a", 0.008, 0.13)
    for dx in (-0.2, 0.05, 0.22):
        p.disc(1.69 + dx, 0.61, 0.035, "b8dc8c", 0.006)
    # Simyacı
    x = 0.74
    p.blob([(x - 0.17, 0.74), (x + 0.17, 0.74), (x + 0.24, 0.45), (x + 0.30, 0.14), (x, 0.11), (x - 0.30, 0.14), (x - 0.24, 0.45)], "6a4f9a")
    for u, v in ((-0.14, 0.28), (0.12, 0.34), (0.0, 0.20), (-0.06, 0.48)):
        star(p, x + u, v, 0.030, GOLD)
    p.disc(x, 0.84, 0.145, "e8b898")
    p.blob([(x - 0.13, 0.84), (x - 0.14, 0.66), (x - 0.02, 0.44), (x + 0.10, 0.64), (x + 0.15, 0.84), (x + 0.07, 0.78), (x, 0.80), (x - 0.06, 0.78)], WHITE)
    p.disc(x + 0.035, 0.835, 0.032, "d99a80", 0.008, 0.8)
    for e in (1, -1):
        p.disc(x + 0.02 + e * 0.060, 0.875, 0.036, "d4e8e0", 0.009)
        p.disc(x + 0.03 + e * 0.060, 0.875, 0.011, INK, 0)
    p.poly([(x - 0.20, 0.935), (x + 0.20, 0.935), (x + 0.10, 1.06), (x - 0.05, 1.29), (x - 0.09, 1.05)], "6a4f9a")
    star(p, x + 0.005, 1.03, 0.038, GOLD)
    p.line([(1.20, 0.90), (1.55, 0.62)], 0.022, "a8743e", round_=False)
    p.limb([(x + 0.14, 0.66), (x + 0.30, 0.70), (x + 0.45, 0.84)], 0.085, "7c60b0")
    p.disc(x + 0.465, 0.855, 0.040, "e8b898")
    p.limb([(x - 0.15, 0.66), (x - 0.27, 0.56), (x - 0.30, 0.66)], 0.085, "7c60b0")
    flask(p, x - 0.33, 0.67, 0.66, "e0509a")


def snail(p, x, y, s, way=1, shell="c98a4c", body="d8c8a0"):
    q = lambda u, v: (x + way * u * s, y + v * s)
    for u in (0.24, 0.30):
        p.line([q(u, 0.13), q(u + 0.02, 0.24)], 0.014, body)
        p.disc(*q(u + 0.02, 0.25), 0.015 * s + 0.002, INK, 0)
    p.blob([q(-0.28, 0.0), q(-0.10, 0.07), q(0.14, 0.07), q(0.20, 0.15), q(0.30, 0.17), q(0.34, 0.09), q(0.26, 0.0)], body)
    p.disc(*q(-0.02, 0.17), 0.145 * s, shell)
    p.line([(q(-0.02, 0.17)[0] + way * cos(t) * 0.0125 * t * s, y + 0.17 * s + sin(t) * 0.0125 * t * s) for t in (0.5 * k for k in range(1, 20))], 0.013, tone(shell, 0.62))
    smile(p, *q(0.285, 0.105), 0.022 * s, 0.007)


def flasks_b(p):
    """Mantar ormanında evini sırtında taşıyan salyangoz ve ateşböcekleri."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("3c5a5c"))
    moon(p, 0.58, 1.06, 0.17, "d8e0a0")
    for k in range(22):
        dice = random.Random(40 + k)
        x, y = dice.uniform(0.2, 3.4), dice.uniform(0.45, 1.24)
        p.disc(x, y, 0.022, "6f9a70", 0)
        p.disc(x, y, 0.010, "f0f0a0", 0)
    hills(p, "4c7068", (1.0, 1.0, 0.36), (2.9, 0.9, 0.40))
    ground(p, "54703c", 0.20, 0.02)
    tufts(p, 30, "3c5430")
    for x, s, c, l in ((3.16, 2.05, "c05ab0", 0.05), (0.98, 1.65, "4f97a8", -0.04), (2.62, 1.20, "e0963c", -0.03), (0.34, 1.10, RED, 0.02), (1.36, 0.85, "c05ab0", 0.03), (2.22, 0.62, RED, 0.0)):
        toadstool(p, x, 0.13, s, c, lean=l)
    p.poly([(3.13, 0.14), (3.13, 0.30)] + arc(3.19, 0.30, 0.055, pi, 0, 10) + [(3.245, 0.14)], "7a4a30")
    p.disc(3.22, 0.58, 0.045, "f0e080")
    p.line([(3.22, 0.54), (3.22, 0.62)], 0.008, round_=False)
    p.line([(3.18, 0.58), (3.26, 0.58)], 0.008, round_=False)
    snail(p, 1.84, 0.12, 1.15)
    x, y = 1.82, 0.47
    p.poly([(x - 0.10, y), (x - 0.10, y + 0.13), (x + 0.10, y + 0.13), (x + 0.10, y)], CREAM)
    p.poly([(x - 0.14, y + 0.12), (x, y + 0.26), (x + 0.14, y + 0.12)], RED)
    p.poly([(x + 0.05, y + 0.22), (x + 0.05, y + 0.30), (x + 0.09, y + 0.30), (x + 0.09, y + 0.18)], "8c5a38", 0.008)
    p.disc(x, y + 0.065, 0.030, GOLD, 0.007)
    for k in range(3):
        p.disc(x + 0.09 + 0.04 * k, y + 0.35 + 0.07 * k, 0.022 + 0.008 * k, "b8c8c0", 0.006)


# --- 10: ejderha ---

def coins(p, x, y, wide, tall, seed=5):
    p.blob([(x - wide, y), (x - wide * 0.72, y + tall * 0.45), (x - wide * 0.30, y + tall * 0.9), (x, y + tall), (x + wide * 0.34, y + tall * 0.85), (x + wide * 0.74, y + tall * 0.42), (x + wide, y), (x, y - 0.03)], "d99a30")
    dice = random.Random(seed)
    for _ in range(46):
        u = dice.uniform(-0.90, 0.90)
        v = dice.uniform(0.04, 0.92) * (1 - abs(u) ** 1.4)
        p.disc(x + u * wide, y + v * tall, 0.034, ("f0c050", "e8b040", "f8d878")[dice.randrange(3)], 0.007, 0.62, dice.uniform(-0.4, 0.4))


def flames_a(p):
    """Ejderha altınının üstünde uyur."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("7a3630"))
    for k in range(11):
        h = 0.20 + 0.12 * ((k * 7) % 5) / 4
        x = 0.05 + 0.35 * k
        p.poly([(x - 0.16, 1.5), (x, 1.40 - h), (x + 0.16, 1.5)], "54242a")
    ground(p, "54242a", 0.16, 0.0)
    coins(p, 1.8, 0.12, 1.55, 0.40)
    c, d = "b83c34", "e0963c"
    p.limb([(2.60, 0.52), (2.98, 0.46), (3.20, 0.60), (3.12, 0.80), (2.96, 0.78)], 0.115, c, True)
    p.poly([(3.02, 0.84), (2.86, 0.88), (2.88, 0.74), (2.99, 0.75)], d)
    p.limb([(1.18, 0.62), (0.98, 0.72), (0.84, 0.60)], 0.17, c)
    p.blob([(1.02, 0.46), (1.10, 0.74), (1.50, 0.94), (2.05, 0.94), (2.52, 0.78), (2.70, 0.52), (2.20, 0.40), (1.50, 0.40)], c)
    for k in range(8):
        x = 1.24 + 0.17 * k
        y = 0.90 - 0.62 * ((x - 1.78) / 1.05) ** 2 * 0.45 + 0.02
        p.poly([(x - 0.065, y - 0.01), (x + 0.015, y + 0.12), (x + 0.075, y - 0.015)], d)
    p.blob([(1.62, 0.88), (1.44, 1.14), (1.56, 1.24), (1.84, 1.24), (2.20, 1.10), (2.42, 1.16), (2.34, 0.98), (2.22, 0.88), (2.06, 0.94), (1.92, 0.82), (1.78, 0.90)], tone(c, 0.82))
    for a in ((1.56, 1.22), (1.84, 1.22), (2.20, 1.09)):
        p.line([(1.66, 0.90), a], 0.012, tone(c, 0.55), round_=False)
    p.disc(2.30, 0.50, 0.17, c, LINE, 0.80)
    p.blob([(0.94, 0.66), (0.80, 0.74), (0.60, 0.68), (0.36, 0.58), (0.30, 0.48), (0.44, 0.42), (0.74, 0.42), (0.96, 0.50)], c)
    p.line([(0.34, 0.50), (0.52, 0.49), (0.70, 0.52)], 0.011)
    p.line(arc(0.70, 0.62, 0.045, pi + 0.2, tau - 0.2, 8), 0.014, round_=False)
    p.disc(0.38, 0.575, 0.016, INK, 0)
    for x, y in ((0.86, 0.72), (0.94, 0.68)):
        p.limb([(x, y), (x + 0.10, y + 0.12), (x + 0.22, y + 0.13)], 0.036, CREAM, True)
    for k in range(3):
        p.disc(0.30 - 0.03 * k + 0.04 * (k % 2), 0.68 + 0.13 * k, 0.040 + 0.014 * k, "a87870", 0.008)
    p.limb([(1.30, 0.50), (1.14, 0.38), (1.00, 0.40)], 0.080, c)
    for k in range(3):
        p.poly([(1.02 - 0.05 * k, 0.43 - 0.02 * k), (0.95 - 0.05 * k, 0.39 - 0.02 * k), (1.01 - 0.05 * k, 0.39 - 0.02 * k)], CREAM, 0.006)
    crown(p, 1.62, 0.36, 0.20, 0.12, "f0c050", 0.25)
    p.poly([(2.72, 0.22), (2.66, 0.36), (2.80, 0.46), (2.94, 0.36), (2.88, 0.22)], "5f97c8")
    star(p, 2.80, 0.38, 0.04, WHITE, 4, 0.3)
    p.line([(3.16, 0.14), (3.30, 0.56)], 0.022, "c8ccd0", round_=False)
    p.line([(3.19, 0.33), (3.33, 0.285)], 0.020, GOLD, round_=False)


def flames_b(p):
    """Şövalye kaçar, ejderha marşmelov kızartır gibi üfler."""
    p.pen.rectangle([0, 0, 9999, 9999], fill=rgb("e8b070"))
    p.disc(1.55, 1.02, 0.18, "f4d890")
    hills(p, "b06848", (0.5, 0.9, 0.52), (2.2, 1.0, 0.44), (3.4, 0.7, 0.60))
    ground(p, "7c4838", 0.20, 0.015)
    castle(p, 0.40, 0.46, 0.62, "d0a080", "7a2c30")
    c, d = "b83c34", "f0b040"
    # Ejderha sağda
    p.limb([(3.30, 0.30), (3.50, 0.22), (3.7, 0.30)], 0.14, c)
    p.limb([(2.94, 0.68), (2.98, 0.86), (2.86, 0.98)], 0.16, c)
    p.blob([(2.74, 0.20), (2.72, 0.50), (2.90, 0.76), (3.22, 0.72), (3.44, 0.44), (3.40, 0.18), (3.06, 0.12)], c)
    p.blob([(2.78, 0.22), (2.77, 0.48), (2.90, 0.66), (3.02, 0.50), (3.02, 0.24), (2.90, 0.16)], d, 0.008)
    for k in range(4):
        p.line([(2.79, 0.28 + 0.09 * k), (2.91, 0.265 + 0.09 * k), (3.01, 0.29 + 0.08 * k)], 0.009, tone(d, 0.66))
    p.blob([(3.12, 0.68), (3.10, 1.00), (3.26, 1.22), (3.50, 1.24), (3.42, 1.02), (3.52, 0.88), (3.36, 0.82), (3.34, 0.66)], tone(c, 0.80))
    for a in ((3.28, 1.20), (3.48, 1.21), (3.48, 0.90)):
        p.line([(3.18, 0.74), a], 0.012, tone(c, 0.55), round_=False)
    p.blob([(2.98, 1.04), (2.84, 1.14), (2.66, 1.06), (2.46, 1.02), (2.44, 0.94), (2.60, 0.92), (2.78, 0.86), (2.96, 0.90)], c)
    p.blob([(2.50, 0.89), (2.62, 0.86), (2.78, 0.82), (2.84, 0.86), (2.70, 0.80), (2.56, 0.80)], c)
    eye(p, 2.74, 1.035, 0.036, -0.4)
    p.disc(2.50, 1.00, 0.013, INK, 0)
    for x in (2.88, 2.97):
        p.limb([(x, 1.10), (x + 0.06, 1.19), (x + 0.16, 1.21)], 0.034, CREAM, True)
    for k in range(3):
        p.poly([(3.04 + 0.03 * k, 0.99 - 0.12 * k), (3.14 + 0.03 * k, 1.02 - 0.12 * k), (3.07 + 0.03 * k, 0.90 - 0.12 * k)], d)
    for x in (2.84, 3.20):
        p.disc(x, 0.15, 0.085, c, LINE, 0.6)
    # Alev
    p.poly(smooth([(2.48, 0.91), (2.20, 1.00), (2.05, 0.96), (1.90, 1.06), (1.84, 0.92), (1.62, 0.94), (1.72, 0.82), (1.52, 0.74), (1.76, 0.70), (1.80, 0.60), (1.98, 0.70), (2.16, 0.68), (2.30, 0.80), (2.48, 0.88)]), "e0702c")
    p.poly(smooth([(2.42, 0.90), (2.20, 0.94), (2.02, 0.90), (1.88, 0.92), (1.86, 0.84), (1.74, 0.80), (1.90, 0.76), (2.04, 0.78), (2.22, 0.80), (2.42, 0.89)]), "f8d060", 0)
    # Şövalye kaçıyor
    x, y = 1.06, 0.14
    p.limb([(x + 0.02, y + 0.24), (x + 0.16, y + 0.20), (x + 0.26, y + 0.27)], 0.062, "9aa4ac")
    p.limb([(x - 0.02, y + 0.24), (x - 0.12, y + 0.13), (x - 0.24, y + 0.06)], 0.062, "9aa4ac")
    p.blob([(x - 0.13, y + 0.26), (x - 0.15, y + 0.44), (x - 0.02, y + 0.52), (x + 0.12, y + 0.44), (x + 0.11, y + 0.24)], "b8c0c8")
    p.disc(x, y + 0.37, 0.050, RED, 0.008)
    for e in (1, -1):
        p.limb([(x + e * 0.11, y + 0.44), (x + e * 0.24, y + 0.54), (x + e * 0.22, y + 0.68)], 0.050, "9aa4ac")
    p.disc(x - 0.02, y + 0.62, 0.120, "b8c0c8")
    p.poly([(x - 0.14, y + 0.655), (x - 0.14, y + 0.585), (x + 0.02, y + 0.575), (x + 0.02, y + 0.665)], "35303c", 0.008)
    for u in (-0.095, -0.035):
        p.disc(x + u, y + 0.622, 0.016, WHITE, 0)
    p.limb([(x + 0.02, y + 0.73), (x + 0.10, y + 0.82), (x + 0.22, y + 0.80)], 0.050, RED, True)
    for k in range(3):
        p.line([(x + 0.36 + 0.02 * k, y + 0.12 + 0.13 * k), (x + 0.50 + 0.02 * k, y + 0.12 + 0.13 * k)], 0.011, CREAM, round_=False)
    p.line([(1.50, 0.15), (1.88, 0.24)], 0.022, "c8ccd0", round_=False)
    p.line([(1.60, 0.21), (1.63, 0.13)], 0.020, GOLD, round_=False)


EVERY = {"cat": (cat_a, cat_b), "goose": (goose_a, goose_b), "gears": (gears_a, gears_b), "bat": (bat_a, bat_b), "lyre": (lyre_a, lyre_b),
         "helm": (helm_a, helm_b), "frost": (frost_a, frost_b), "abacus": (abacus_a, abacus_b), "flasks": (flasks_a, flasks_b), "flames": (flames_a, flames_b)}
## Çerçeve: (koyu, açık, benek).
FRAMES = {"cat": ("2f5a8c", "e8d4a0", "d98a3c"), "goose": ("8c3a34", "efe0bd", "e0b040"), "gears": ("2f5c50", "d9a45c", "b0703c"), "bat": ("54408c", "f0d080", "b898f0"),
          "lyre": ("8c2c34", "e8c060", "efe0bd"), "helm": ("2c4c5c", "dcc48c", "b8433a"), "frost": ("2f5a8c", "eaf2f4", "8cc4e0"), "abacus": ("9a4a84", "f0d880", "5f97c8"),
          "flasks": ("2f5a3c", "b8dc8c", "9a78c0"), "flames": ("4c1c20", "e0963c", "b83c34")}
PAPER = {"cat": "efd9a4", "goose": "e4dcb4", "gears": "dcc090"}


def frame(p, colors):
    """Boyalı çerçeve: koyu şerit, içinde açık renkli baklavalar; iki kenarında ince çizgi."""
    dark, light, dot = colors
    for band, color in ((0.085, dark),):
        for x0, y0, x1, y1 in ((0, 0, WIDE, band), (0, TALL - band, WIDE, TALL), (0, 0, band, TALL), (WIDE - band, 0, WIDE, TALL)):
            p.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], color, 0)
    for inset, w in ((0.010, 0.012), (0.085, 0.014)):
        p.line([(inset, inset), (WIDE - inset, inset), (WIDE - inset, TALL - inset), (inset, TALL - inset), (inset, inset)], w, light, round_=False)
    def gem(x, y, k):
        p.poly([(x - 0.036, y), (x, y + 0.022), (x + 0.036, y), (x, y - 0.022)] if k % 2 == 0 else [(x + cos(a) * 0.014, y + sin(a) * 0.014) for a in (tau * j / 12 for j in range(12))], light if k % 2 == 0 else dot, 0)
    n = 34
    for k in range(1, n):
        for y in (0.047, TALL - 0.047):
            gem(WIDE * k / n, y, k)
    for k in range(1, 13):
        for x in (0.047, WIDE - 0.047):
            y = TALL * k / 13
            if 0.1 < y < TALL - 0.1:
                p.poly([(x, y - 0.034), (x + 0.021, y), (x, y + 0.034), (x - 0.021, y)] if k % 2 == 0 else [(x + cos(a) * 0.014, y + sin(a) * 0.014) for a in (tau * j / 12 for j in range(12))], light if k % 2 == 0 else dot, 0)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or EVERY:
        sheet = Image.new("RGB", (DOTS[0], DOTS[1] * 2))
        for row, draw in enumerate(EVERY[name]):
            page = Page(PAPER.get(name, "e8d8b0"))
            draw(page)
            frame(page, FRAMES[name])
            sheet.paste(page.image.resize(DOTS, Image.LANCZOS), (0, DOTS[1] * row))
        sheet.quantize(256, Image.Quantize.MEDIANCUT, kmeans=4, dither=Image.Dither.NONE).save(OUT / f"{name}.png", optimize=True)
        print(name, (OUT / f"{name}.png").stat().st_size)


if __name__ == "__main__":
    main()
