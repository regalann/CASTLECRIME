"""Boyalı tavan kirişlerinin desen şeritleri: visuals/materials/beams/<kapının adı>.png (castle_ceiling.gdshader okur).

    python3 assets/_build/beam_strips.py

Şerit 2 m'lik kirişi anlatır ve uç uca sürer. Üst yarısı kirişin yanı (18 cm, yukarısı tahta; aşağıdan en çok burası görünür,
boyalı zeminin üstünde şatonun resimleri), alt yarısı altıdır (18 cm, ortası kirişin ortası; çıplak tahtada tek sıra desen). Renk değil pay taşır: kırmızı, desenin ipi (temanın `thread`i); yeşil, vurgusu (ilk çiçek rengi); mavi, zemine
sürülen boya (odanın duvarının rengi). Uzaktan ortalamasına döner, o yüzden küçük ve sık nokta koyma.
"""
import math
from math import cos, pi, sin, tau
from pathlib import Path

from PIL import Image, ImageDraw

LONG, TALL = 2.0, 0.18            # m
WIDE, HIGH = 1024, 92             # nokta
FINE = 4                          # kenar yumuşatma
OUT = Path(__file__).resolve().parents[2] / "visuals/materials/beams"
THREAD, ACCENT, COAT = 0, 1, 2
S = WIDE * FINE / LONG            # nokta/m


class Strip:
    """Bir yarı şerit; (0, 0) sol alt, x boyuna (2 m'de başa sarar), y yukarı."""

    def __init__(self):
        size = (WIDE * FINE, HIGH * FINE)
        self.layers = [Image.new("L", size, 0) for _ in range(3)]
        self.pens = [ImageDraw.Draw(layer) for layer in self.layers]
        self.lens = None   # (orta, büyütme, dönüş): deseni ortasının çevresinde büyütür ve çevirir

    def seen(self, x, y):
        if not self.lens:
            return x, y
        if len(self.lens) > 3:
            return x, MID + (y - self.lens[4]) * self.lens[3]
        middle, grow, turn = self.lens
        return turned(middle, MID, (x - middle) * grow, (y - MID) * grow, turn)

    def shape(self, points, ink=THREAD, over=True):
        """İçi dolu biçim; over: altındaki öteki mürekkebi siler. ink None ise yalnız siler (zemin görünür)."""
        for shift in (-LONG, 0.0, LONG):
            dots = [((x + shift) * S, (TALL - y) / TALL * HIGH * FINE) for x, y in (self.seen(*point) for point in points)]
            if max(x for x, _ in dots) < 0 or min(x for x, _ in dots) > WIDE * FINE:
                continue
            for layer in (THREAD, ACCENT):
                if layer == ink:
                    self.pens[layer].polygon(dots, fill=255)
                elif over:
                    self.pens[layer].polygon(dots, fill=0)
            if ink == COAT:
                self.pens[COAT].polygon(dots, fill=255)

    def disc(self, x, y, r, ink=THREAD, squash=1.0, turn=0.0):
        self.shape([turned(x, y, cos(tau * k / 28) * r, sin(tau * k / 28) * r * squash, turn) for k in range(28)], ink)

    def line(self, points, wide, ink=THREAD, taper=False):
        """Yuvarlak uçlu çizgi."""
        n = len(points)
        for k, ((ax, ay), (bx, by)) in enumerate(zip(points, points[1:])):
            long = math.hypot(bx - ax, by - ay) or 1e-6
            a = wide / 2 * (1 - k / (n - 1) if taper else 1)
            b = wide / 2 * (1 - (k + 1) / (n - 1) if taper else 1)
            nx, ny = -(by - ay) / long, (bx - ax) / long
            self.shape([(ax + nx * a, ay + ny * a), (bx + nx * b, by + ny * b), (bx - nx * b, by - ny * b), (ax - nx * a, ay - ny * a)], ink)
            self.disc(bx, by, b, ink)
        self.disc(*points[0], wide / 2, ink)


def turned(x, y, u, v, a):
    return x + u * cos(a) - v * sin(a), y + u * sin(a) + v * cos(a)


def arc(x, y, r, start, end, n=14, squash=1.0):
    return [(x + cos(start + (end - start) * k / n) * r, y + sin(start + (end - start) * k / n) * r * squash) for k in range(n + 1)]


def smooth(points, steps=6):
    """Noktalardan geçen yumuşak yol (Catmull-Rom)."""
    out, n = [], len(points)
    for i in range(n - 1):
        a, b, c, d = (points[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for t in (k / steps for k in range(steps)):
            out.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
    return out + [points[-1]]


def wave(low, high, period, n=96, phase=0.0):
    return [(LONG * k / n, (low + high) / 2 + (high - low) / 2 * sin(tau * (LONG * k / n) / period + phase)) for k in range(n + 1)]


def petal(s, x, y, long, wide, a, ink=THREAD):
    """İki ucu sivri yaprak; (x, y) dibi, a yönü."""
    half = [(long * t, wide / 2 * sin(pi * t) ** 0.8) for t in (k / 10 for k in range(11))]
    s.shape([turned(x, y, u, v, a) for u, v in half] + [turned(x, y, u, -v, a) for u, v in half[::-1]], ink)


def star(s, x, y, r, points=5, inner=0.45, turn=0.0, ink=THREAD):
    s.shape([(x + sin(pi * k / points + turn) * (r if k % 2 == 0 else r * inner), y + cos(pi * k / points + turn) * (r if k % 2 == 0 else r * inner)) for k in range(points * 2)], ink)


def coat(s, low=0.0, high=TALL):
    s.shape([(0, low), (LONG, low), (LONG, high), (0, high)], COAT)


def rails(s, *heights, wide=0.006, ink=THREAD):
    for y in heights:
        s.shape([(0, y - wide / 2), (LONG, y - wide / 2), (LONG, y + wide / 2), (0, y + wide / 2)], ink)


MID = TALL / 2


def band(s, *motifs):
    """Kirişin yanı: boyalı zemin, kenarlarında çizgi, yarım metrede bir sırayla iki desen. motifs: (çizen, büyütme, dönüş)."""
    coat(s)
    rails(s, 0.010, TALL - 0.010, wide=0.008)
    between = motifs[2] if len(motifs) > 2 else lambda s, x: star(s, x, MID, 0.024, 4, 0.38)
    for k in range(4):
        draw, grow, *turn = motifs[k % 2]
        s.lens = (0.25 + 0.5 * k, grow, turn[0] if turn else 0.0)
        draw(s, 0.25 + 0.5 * k)
        s.lens = (0.5 * k, 1.0, 0.0)
        between(s, 0.5 * k)
    s.lens = None


def centred(s):
    """Kirişin altı çıplak tahtadır, ortasından tek sıra desen geçer: çizimler 0,075'in çevresindedir, şeridi doldursun diye açılır."""
    s.lens = (0.0, 1.0, 0.0, 1.3, 0.075)


# --- 1: kedi: balık ile pati; yanında yumağından açılan ip ---
def cat(low, side):
    def fish(s, x):
        s.shape([turned(x - 0.014, MID, cos(tau * k / 24) * 0.062, sin(tau * k / 24) * 0.030, 0) for k in range(24)])
        s.shape([(x + 0.034, MID), (x + 0.078, MID + 0.032), (x + 0.064, MID), (x + 0.078, MID - 0.032)])
        s.disc(x - 0.048, MID + 0.007, 0.006, None)
        for k in range(3):
            s.line(arc(x - 0.040 + 0.022 * k, MID, 0.018, -0.9, 0.9, 6), 0.0045, ACCENT)

    def paw(s, x):
        s.disc(x, MID - 0.014, 0.027, squash=0.82)
        for k in range(4):
            a = pi / 2 + (k - 1.5) * 0.50
            s.disc(x + cos(a) * 0.046, MID - 0.018 + sin(a) * 0.050, 0.0125, squash=1.25)
    band(side, (fish, 1.6), (paw, 1.5))
    low.line(wave(0.046, 0.092, 1.0), 0.012)
    for x in (0.25, 1.25):
        low.disc(x, 0.092, 0.046, ACCENT, 0.77)
        for k in range(3):
            low.line(arc(x - 0.010 + 0.010 * k, 0.080 + 0.006 * k, 0.030 + 0.002 * k, 0.9, 2.6, 8), 0.005, THREAD)


# --- 2: kaz: papatya ile yumurta; yanında başak dalı ---
def goose(low, side):
    def daisy(s, x):
        for k in range(8):
            petal(s, x, MID, 0.056, 0.026, tau * k / 8)
        s.disc(x, MID, 0.017, ACCENT)

    def egg(s, x):
        for q, t in ((-0.050, 0.35), (0.050, -0.35), (0.0, 0.0)):
            s.shape([turned(x + q, MID - 0.004, cos(a) * 0.026, sin(a) * (0.040 if sin(a) > 0 else 0.030), t) for a in (tau * k / 24 for k in range(24))])
            s.line([turned(x + q, MID - 0.004, u, 0.0, t) for u in (-0.018, 0.018)], 0.006, ACCENT)
    band(side, (daisy, 1.3), (egg, 1.5))
    path = wave(0.050, 0.086, 1.0)
    low.line(path, 0.010)
    for k in range(20):
        x = 0.1 * (k + 0.5)
        y = (0.050 + 0.086) / 2 + 0.018 * sin(tau * x)
        up = 1 if k % 2 else -1
        petal(low, x, y, 0.058, 0.026, up * 0.85 + 0.25 * cos(tau * x), THREAD if k % 4 < 2 else ACCENT)


# --- 3: saat kulesi: çark ile saat kadranı; yanında basamaklı diş ---
def gears(low, side):
    def cog(s, x):
        teeth = 10
        s.shape([(x + cos(tau * (k + 0.5 * j - 0.25) / teeth + (0.10 if j else -0.10) * 0.3) * r, MID + sin(tau * (k + 0.5 * j - 0.25) / teeth) * r) for k in range(teeth) for j, r in ((0, 0.056), (1, 0.056), (1, 0.043), (2, 0.043))])
        s.disc(x, MID, 0.024, None)
        s.disc(x, MID, 0.011, ACCENT)

    def dial(s, x):
        s.disc(x, MID, 0.055)
        s.disc(x, MID, 0.045, None)
        for k in range(12):
            a = tau * k / 12
            s.line([(x + cos(a) * 0.033, MID + sin(a) * 0.033), (x + cos(a) * 0.039, MID + sin(a) * 0.039)], 0.005)
        s.line([(x, MID), (x + 0.018, MID + 0.014)], 0.008, ACCENT)
        s.line([(x, MID), (x - 0.006, MID + 0.031)], 0.006, ACCENT)
    band(side, (cog, 1.3), (dial, 1.3))
    for k in range(20):
        x = 0.1 * k
        low.line([(x, 0.044), (x, 0.084), (x + 0.05, 0.084), (x + 0.05, 0.044), (x + 0.1, 0.044)], 0.011)
        low.disc(x + 0.025, 0.064, 0.008, ACCENT)
    rails(low, 0.110)


# --- 4: portreler köşkü: yarasa ile hilal; yanında sivri kemerler ---
def bat(low, side):
    def wings(s, x):
        half = [(0.0, 0.016), (0.012, 0.034), (0.018, 0.018), (0.042, 0.030), (0.088, 0.022), (0.078, -0.004), (0.060, -0.022), (0.050, -0.006), (0.034, -0.026), (0.022, -0.010), (0.0, -0.036)]
        s.shape([(x + a, MID + b) for a, b in half] + [(x - a, MID + b) for a, b in half[::-1]])
        for e in (1, -1):
            s.disc(x + e * 0.0065, MID + 0.011, 0.0042, ACCENT)

    def moon(s, x):
        s.disc(x - 0.010, MID, 0.050)
        s.disc(x + 0.012, MID + 0.008, 0.042, None)
        star(s, x + 0.040, MID + 0.006, 0.022, 5, 0.42, 0.2, ACCENT)
    band(side, (wings, 1.5), (moon, 1.4))
    for k in range(16):
        x = 0.125 * k
        arch = arc(x, 0.030, 0.125, 0, pi / 3, 8) + arc(x + 0.125, 0.030, 0.125, 2 * pi / 3, pi, 8)
        low.line([(a, 0.030 + (b - 0.030) * 0.68) for a, b in arch], 0.009)
        star(low, x + 0.0625, 0.056, 0.015, 4, 0.40, 0.0, ACCENT)
    rails(low, 0.030)


# --- 5: opera: gülen maske ile gül; yanında dizekte notalar ---
def lyre(low, side):
    def mask(s, x):
        face = [(0.0, 0.050), (0.034, 0.046), (0.048, 0.022), (0.042, -0.016), (0.022, -0.046), (0.0, -0.054)]
        for e, glad in ((-0.034, True), (0.040, False)):
            s.shape([(x + e + a, MID + b) for a, b in face] + [(x + e - a, MID + b) for a, b in face[::-1]], THREAD if glad else ACCENT)
            for q in (1, -1):
                s.line(arc(x + e + q * 0.018, MID + (0.006 if glad else 0.014), 0.010, 0.3, pi - 0.3, 6) if glad else arc(x + e + q * 0.018, MID + 0.018, 0.010, pi + 0.3, tau - 0.3, 6), 0.0060, None)
            s.line(arc(x + e, MID - 0.012, 0.020, pi + 0.5, tau - 0.5, 8) if glad else arc(x + e, MID - 0.040, 0.020, 0.5, pi - 0.5, 8), 0.0075, None)

    def rose(s, x):
        for k in range(5):
            a = tau * k / 5 + 0.3
            s.disc(x + cos(a) * 0.024, MID + sin(a) * 0.024, 0.021, ACCENT)
        s.line([(x + cos(t) * 0.0036 * t, MID + sin(t) * 0.0036 * t) for t in (0.45 * k for k in range(22))], 0.006, THREAD)
        for a in (0.5, pi - 0.5, pi + 0.5, -0.5):
            petal(s, x + cos(a) * 0.040, MID + sin(a) * 0.032, 0.046, 0.022, a * 0.55 if abs(a) < 1 else pi + (a - pi) * 0.55)
    band(side, (mask, 1.35), (rose, 1.5))
    rails(low, *(0.030 + 0.022 * k for k in range(5)), wide=0.0052)
    tune = [2, 4, 3, 5, 6, 4, 2, 3, 5, 7, 6, 4, 3, 1, 2, 4]
    for k, step in enumerate(tune):
        x, y = 0.0625 + 0.125 * k, 0.030 + 0.011 * step
        low.disc(x, y, 0.0135, ACCENT if k % 4 == 0 else THREAD, 0.74, 0.35)
        way = 1 if step < 4 else -1
        low.line([(x + way * 0.011, y), (x + way * 0.011, y + way * 0.056)], 0.0055, ACCENT if k % 4 == 0 else THREAD)
        if k % 4 == 2:
            low.line([(x + way * 0.011, y + way * 0.056), (x + way * 0.011 + 0.125 * 0.18, y + way * 0.040)], 0.007)


# --- 6: korsan: çapa ile rüzgâr gülü; yanında dalgalar ---
def helm(low, side):
    def anchor(s, x):
        s.line([(x - 0.050, MID), (x + 0.052, MID)], 0.011)
        s.disc(x - 0.060, MID, 0.014)
        s.disc(x - 0.060, MID, 0.007, None)
        s.line([(x - 0.032, MID - 0.026), (x - 0.032, MID + 0.026)], 0.009)
        s.line(arc(x + 0.010, MID, 0.044, -1.15, 1.15, 14), 0.010)
        for e in (1, -1):
            a = e * 1.15
            q = (x + 0.010 + cos(a) * 0.044, MID + sin(a) * 0.044)
            s.shape([(q[0] - 0.022, q[1] + e * 0.002), (q[0] + 0.010, q[1] + e * 0.014), (q[0] + 0.008, q[1] - e * 0.016)])

    def rose(s, x):
        star(s, x, MID, 0.040, 4, 0.30, pi / 4, ACCENT)
        star(s, x, MID, 0.060, 4, 0.20)
        s.disc(x, MID, 0.007, None)
    band(side, (anchor, 1.05, -pi / 2), (rose, 1.2), lambda s, x: s.disc(x, MID, 0.011))
    for k in range(10):   # kıvrılan dalga
        x = 0.2 * k
        crest = [(x, 0.040), (x + 0.050, 0.046), (x + 0.092, 0.070), (x + 0.118, 0.104), (x + 0.156, 0.116), (x + 0.184, 0.100), (x + 0.178, 0.080), (x + 0.160, 0.080)]
        low.line(smooth(crest), 0.010)
        low.line(smooth([(x + 0.118, 0.100), (x + 0.132, 0.070), (x + 0.160, 0.047), (x + 0.2, 0.040)]), 0.010)
        low.disc(x + 0.060, 0.096, 0.009, ACCENT)
    rails(low, 0.026, wide=0.005)


# --- 7: buz: kar tanesi ile çam; yanında kazak örgüsü ---
def frost(low, side):
    def flake(s, x):
        for k in range(6):
            a = tau * k / 6 + pi / 6
            s.line([(x, MID), (x + cos(a) * 0.056, MID + sin(a) * 0.056)], 0.0075)
            for e in (1, -1):
                for far, long in ((0.026, 0.020), (0.042, 0.014)):
                    q = (x + cos(a) * far, MID + sin(a) * far)
                    s.line([q, (q[0] + cos(a + e * 0.95) * long, q[1] + sin(a + e * 0.95) * long)], 0.0055)
        s.disc(x, MID, 0.010, ACCENT)

    def fir(s, x):   # kazaktaki gibi basamaklı çam; kiriş boyunca yatar
        for k in range(3):
            q = x - 0.044 + 0.030 * k
            s.shape([(q, MID - 0.046 + 0.010 * k), (q + 0.040, MID), (q, MID + 0.046 - 0.010 * k)])
        s.line([(x - 0.064, MID), (x - 0.044, MID)], 0.014, ACCENT)
    band(side, (flake, 1.18), (fir, 1.1, pi / 2))
    for k in range(20):
        x = 0.1 * k
        low.shape([(x, 0.034), (x + 0.1, 0.034), (x + 0.05, 0.078)])
        low.shape([(x + 0.022, 0.0385), (x + 0.078, 0.0385), (x + 0.05, 0.063)], None)
        low.shape([(x - 0.012, 0.090), (x, 0.102), (x + 0.012, 0.090), (x, 0.078)], ACCENT)
        low.shape([(x + 0.05 - 0.012, 0.114), (x + 0.05, 0.126), (x + 0.05 + 0.012, 0.114), (x + 0.05, 0.102)], THREAD)
    rails(low, 0.024)


# --- 8: oyuncak: yıldız ile kalp; yanında bayrak dizisi ---
def abacus(low, side):
    def sun(s, x):
        star(s, x, MID, 0.058, 5, 0.50)
        star(s, x, MID, 0.030, 5, 0.50, 0.0, ACCENT)

    def heart(s, x):
        s.shape([(x + 0.0031 * 16 * sin(a) ** 3, MID + 0.004 + 0.0030 * (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) for a in (tau * k / 40 for k in range(40))], ACCENT)
        s.disc(x - 0.020, MID + 0.016, 0.0085, THREAD)
    band(side, (sun, 1.25), (heart, 1.45), lambda s, x: s.disc(x, MID, 0.014))
    for k in range(4):   # ipi sarkan bayraklar
        x = 0.5 * k
        rope = lambda t, x=x: (x + 0.5 * t, 0.132 - 0.044 * sin(pi * t))
        low.line([rope(j / 16) for j in range(17)], 0.006)
        for j in range(5):
            t = (j + 0.5) / 5
            (ax, ay), (bx, by) = rope(t - 0.075), rope(t + 0.075)
            low.shape([(ax, ay), (bx, by), ((ax + bx) / 2, (ay + by) / 2 - 0.058)], THREAD if (j + k) % 2 else ACCENT)


# --- 9: simyacı: mantar ile simya işareti; yanında kabarcıklı şişeler ---
def flasks(low, side):
    def shroom(s, x):
        s.shape([(x - 0.050, MID - 0.013), (x + 0.0, MID - 0.018), (x + 0.0, MID + 0.018), (x - 0.050, MID + 0.013)])
        s.shape([(x - 0.008, MID - 0.054)] + [(x - 0.008 + cos(a) * 0.060, MID + sin(a) * 0.054) for a in (-pi / 2 + pi * k / 16 for k in range(17))], ACCENT)
        for dx, dy, r in ((0.026, 0.0, 0.011), (0.010, 0.029, 0.008), (0.010, -0.029, 0.008)):
            s.disc(x + dx, MID + dy, r)

    def sign(s, x):
        s.line(arc(x, MID, 0.056, 0, tau, 32), 0.007)
        corner = [(x + cos(a) * 0.046, MID + sin(a) * 0.046) for a in (pi / 2, pi * 7 / 6, pi * 11 / 6, pi / 2)]
        s.line(corner, 0.007)
        s.disc(x, MID, 0.013, ACCENT)
    band(side, (shroom, 1.4, pi / 2), (sign, 1.15))
    for k in range(5):
        x = 0.4 * k + 0.1
        low.shape([(x - 0.011, 0.118), (x - 0.011, 0.086), (x - 0.040, 0.040), (x - 0.032, 0.028), (x + 0.032, 0.028), (x + 0.040, 0.040), (x + 0.011, 0.086), (x + 0.011, 0.118)])
        low.shape([(x - 0.026, 0.050), (x - 0.030, 0.038), (x + 0.030, 0.038), (x + 0.026, 0.050), (x + 0.012, 0.056), (x - 0.010, 0.046)], ACCENT)
        low.line([(x - 0.017, 0.120), (x + 0.017, 0.120)], 0.008)
        for dx, y, r in ((0.100, 0.050, 0.014), (0.150, 0.086, 0.019), (0.205, 0.058, 0.011), (0.255, 0.094, 0.013), (0.300, 0.048, 0.008)):
            low.disc(x + dx, y, r)
            low.disc(x + dx, y, r - 0.0055, None)


# --- 10: ejderha: göz ile alev; yanında pullar ---
def flames(low, side):
    def eye(s, x):
        lid = [(x + 0.072 * cos(a), MID + 0.040 * sin(a) * (1 - 0.35 * cos(a) ** 2)) for a in (tau * k / 32 for k in range(32))]
        s.shape(lid, ACCENT)
        s.disc(x, MID, 0.026)
        s.shape([(x, MID + 0.025), (x + 0.007, MID), (x, MID - 0.025), (x - 0.007, MID)], None)

    def fire(s, x):
        s.shape([(x - 0.052, MID - 0.020), (x - 0.030, MID - 0.040), (x + 0.014, MID - 0.038), (x + 0.044, MID - 0.030), (x + 0.018, MID - 0.018), (x + 0.074, MID + 0.002), (x + 0.020, MID + 0.016), (x + 0.040, MID + 0.034), (x - 0.006, MID + 0.040), (x - 0.040, MID + 0.030), (x - 0.056, MID + 0.006)])
        s.shape([(x - 0.040, MID - 0.010), (x - 0.018, MID - 0.022), (x + 0.030, MID - 0.002), (x - 0.010, MID + 0.022), (x - 0.038, MID + 0.012)], ACCENT)
    band(side, (eye, 1.55), (fire, 1.1, pi / 2))
    for row in range(3):
        for k in range(20):
            x = 0.1 * k + (0.05 if row % 2 else 0.0)
            y = 0.060 + 0.030 * row
            scale = [(x - 0.050, y)] + arc(x, y, 0.050, pi, tau, 12, 0.92) + [(x + 0.050, y)]
            low.shape(scale, None)
            low.line(arc(x, y, 0.046, pi, tau, 12, 0.92), 0.007)
            low.disc(x, y - 0.022, 0.007, ACCENT)
    rails(low, 0.122)


EVERY = {"cat": cat, "goose": goose, "gears": gears, "bat": bat, "lyre": lyre, "helm": helm, "frost": frost, "abacus": abacus, "flasks": flasks, "flames": flames}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in EVERY.items():
        side, low = Strip(), Strip()
        centred(low)
        draw(low, side)
        sheet = Image.new("RGB", (WIDE, 2 * HIGH))
        for row, strip in enumerate((side, low)):
            sheet.paste(Image.merge("RGB", strip.layers).resize((WIDE, HIGH), Image.LANCZOS), (0, HIGH * row))
        sheet.save(OUT / f"{name}.png", optimize=True)
        print(name, (OUT / f"{name}.png").stat().st_size)


if __name__ == "__main__":
    main()
