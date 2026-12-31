"""Ganimetin ortak boyası: textures/treasure.png (renk), treasure_finish.png (parlaklık) ve treasure_glow.png (kendi ışığı).

Altta 32 zengin renk şeridi vardır: kuytuda koyu ve sıcak, ortada rengin kendisi, kenarda parlak. Hangi köşenin şeridin
neresine düştüğünü gilding.py hesaplar. Şeritler her cila için bir kez, alt alta durur: yaldız, sır, kumaş, taş ve alev aynı
malzemedir, model tek seferde çizilir. Üstte elle boyanmış gibi duran resimler durur: tablolar, dünya haritası, porselen.
"""
from math import cos, pi, sin
from pathlib import Path

import numpy as np

SIZE = 1024  # dokunun eni
STRIP, TALL = 32, 256  # bir renk şeridinin eni ve boyu
TOP = 768  # resimlerin yeri, dokunun üstünde
# Cila: (pürüz, metal, kendi ışığı). Şerit sıraları üstten alta bu düzendedir.
FINISHES = {"gilt": (0.30, 0.28, 0.0), "glaze": (0.14, 0.0, 0.0), "matte": (0.72, 0.0, 0.0), "jewel": (0.06, 0.0, 0.25), "flame": (0.90, 0.0, 1.0)}
HIGH = TOP + TALL * len(FINISHES)  # dokunun boyu

# Koyudan açığa beş durak; ortadaki rengin kendisidir.
RAMPS = {
    "gold": "#84401a #d48a22 #fab236 #ffd462 #fff0b4", "gold_dark": "#5a2a12 #a0601f #d88d30 #f2b552 #fddc92",
    "copper": "#3b170f #7d3a22 #b9633a #e09463 #ffd3ad", "silver": "#5a6180 #a0aac0 #d5dce6 #f0f4f8 #ffffff",
    "steel": "#3c4460 #7481a0 #a9b6c8 #d2dae4 #f8fbff", "iron": "#20232f #3c4252 #5b6474 #87919f #bcc5cf",
    "marble": "#8b7a86 #c9bdbf #efe7dc #faf5ec #ffffff", "stone": "#3a3f4b #626b77 #8b97a0 #b3bdc2 #dce3e4",
    "white": "#9a8f9c #d2cac9 #f4eee2 #fdf9f0 #ffffff", "cream": "#8a6a4e #c9a97c #ecd6ac #f8e9cb #fffaea",
    "wood": "#3d1b14 #74402c #a9654a #cc8a63 #ecb88b", "wood_dark": "#25110f #47251f #6d3d32 #935a47 #bd8468",
    "wood_light": "#5a341f #94623c #c98f5e #e4b483 #f8dcb4", "leather": "#36190f #643821 #915c3b #b98259 #e0b288",
    "black": "#0d0c13 #1c1a24 #2f2d39 #514e5f #8b8799", "red": "#4a0a1c #8f1c2c #cc353c #e9635a #ffb09c",
    "red_dark": "#2c0716 #5a1424 #8a2433 #b34349 #df8078", "pink": "#7d3148 #b9617a #e892a0 #f7b8bd #ffe3e0",
    "orange": "#6b2a10 #b25a20 #e98b3c #f9b268 #ffdfaa", "yellow": "#8a5a14 #c9982b #f5d35d #fce893 #fffbd6",
    "green": "#123a2a #2a6b45 #4c9d5b #7fc480 #c4ebb6", "teal": "#0d3b42 #1b706f #2fa595 #6ccdb6 #c3f2df",
    "blue": "#152a5c #2c5796 #4585c8 #7db1e2 #cbe6fa", "blue_dark": "#0f1636 #1d2c60 #2d4b86 #5475b0 #9fbbe0",
    "purple": "#25103f #4b2a75 #7b51a8 #a883cd #dcc6f0", "skin": "#8c4b3a #c98363 #eab58d #f8d1b0 #ffeede",
    "ruby": "#38020f #8d0a22 #dc2a37 #ff7a6b #ffe6dc", "emerald": "#02271d #0a6440 #25ab66 #7ce6a0 #e6ffe4",
    "sapphire": "#060f42 #123a9c #2f73de #83bdff #eaf6ff", "amethyst": "#1d0638 #531a86 #9145c8 #cb93f2 #f8e9ff",
    "diamond": "#4e7391 #96c0d6 #cfeaf3 #f0fbff #ffffff", "flame": "#e0561b #f79a2a #ffd158 #fff0a6 #ffffff",
}
NAMES = list(RAMPS)
assert len(NAMES) == SIZE // STRIP

# Resmin dokudaki yeri: sol, üst, en, boy (nokta)
PLACES = {
    "globe": (0, 0, 512, 256), "porcelain": (512, 0, 512, 256), "landscape": (0, 256, 480, 306), "portrait": (480, 256, 288, 408),
    "cat": (768, 256, 256, 256), "clock": (768, 512, 192, 192), "peacock": (0, 562, 240, 206), "island": (240, 562, 240, 206), "tray": (480, 664, 144, 104),
    "record": (624, 664, 104, 104), "mirror": (768, 704, 64, 64), "coin": (832, 704, 64, 64), "satin": (896, 704, 64, 64),
}


# Resmin cilası
COATS = {"globe": "matte", "porcelain": "glaze", "landscape": "matte", "portrait": "matte", "cat": "matte", "clock": "glaze", "peacock": "glaze",
         "island": "matte", "tray": "gilt", "record": "glaze", "mirror": "glaze", "coin": "gilt", "satin": "matte"}


WOODS = ("wood", "wood_dark", "wood_light")
RUNS = (0.25, 0.75, 0.5)  # damarı enine (x), derine (y) ve yukarı (z) giden tahtanın şeritteki yeri


def ramp_uv(color, t, finish, run=2):
    """Rengin o ciladaki şeridinde yer; t 0 kuytu, 0.5 rengin kendisi, 1 parlak kenar. run: tahtanın uzandığı eksen;
    rengi değiştirmez, oyundaki gölgelendirici damarı ona göre çizer (visuals/materials/joinery.gdshaderinc)."""
    foot = TALL * (len(FINISHES) - 1 - list(FINISHES).index(finish))
    return (NAMES.index(color) + (RUNS[run] if color in WOODS else 0.5)) / len(NAMES), (foot + 6 + (TALL - 12) * min(max(t, 0.0), 1.0)) / HIGH


def art_uv(name, x, y):
    """Resmin içindeki yer; x soldan sağa, y aşağıdan yukarı, 0-1."""
    left, top, w, h = PLACES[name]
    return (left + 1.5 + x * (w - 3)) / SIZE, 1 - (top + 1.5 + (1 - y) * (h - 3)) / HIGH


def rgb(value):
    return np.array([int(value[k:k + 2], 16) for k in (1, 3, 5)], float) / 255


def spread(stops, t):
    """Durakların arasında yumuşak geçiş; t dizi olabilir."""
    stops = np.array([rgb(s) for s in stops.split()])
    at = np.clip(np.asarray(t, float), 0, 1) * (len(stops) - 1)
    low = np.minimum(at.astype(int), len(stops) - 2)
    k = (at - low)[..., None]
    return stops[low] * (1 - k) + stops[low + 1] * k


class Canvas:
    """Büyük çizilip küçültülen tuval. Şekiller kabartma gibi gölgelenir: ışık sol üsttendir."""

    def __init__(self, name, over=4, wrap=False):
        _, _, self.w, self.h = PLACES[name]
        self.over, self.wrap = over, wrap
        self.px = np.zeros((self.h * over, self.w * over, 3))
        self.unit = self.w * over  # ölçüler resmin enine göredir; y aşağıdan yukarı

    def sky(self, stops, bend=1.0):
        rows = np.linspace(1, 0, self.px.shape[0]) ** bend
        self.px[:] = spread(stops, rows)[:, None]
        return self

    def grid(self):
        h, w = self.px.shape[:2]
        x, y = np.meshgrid((np.arange(w) + 0.5) / self.unit, (h - np.arange(h) - 0.5) / self.unit)
        return x, y

    def mask(self, *outlines, thick=0.0, blur=0.0, room=0.0):
        """Şeklin kapladığı dikdörtgen (satır, sütun dilimi) ve içindeki doluluk, 0-1."""
        from PIL import Image, ImageDraw, ImageFilter
        h, w = self.px.shape[:2]
        slips = (-1, 0, 1) if self.wrap else (0,)
        lines = [np.array(o, float) * (self.unit, -self.unit) + (slip * self.unit, h) for o in outlines for slip in slips]
        lines = [o for o in lines if o[:, 0].max() > -w * 0.1 and o[:, 0].min() < w * 1.1]
        pad = (thick + blur * 3 + room * 3) * self.unit + 3
        every = np.concatenate(lines or [np.zeros((1, 2))])
        x0, y0 = np.maximum(np.floor(every.min(0) - pad).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(every.max(0) + pad).astype(int), (w, h))
        if x1 <= x0 or y1 <= y0:
            return (slice(0, 0), slice(0, 0)), np.zeros((0, 0))
        image = Image.new("L", (int(x1 - x0), int(y1 - y0)))
        pen = ImageDraw.Draw(image)
        for line in lines:
            points = [(x - x0, y - y0) for x, y in line]
            if thick:
                r = thick * self.unit
                pen.line(points, 255, max(round(r), 1), joint="curve")
                for x, y in points:
                    pen.ellipse((x - r / 2, y - r / 2, x + r / 2, y + r / 2), 255)
            else:
                pen.polygon(points, 255)
        if blur:
            image = image.filter(ImageFilter.GaussianBlur(blur * self.unit))
        return (slice(int(y0), int(y1)), slice(int(x0), int(x1))), np.asarray(image, float) / 255

    def paint(self, where, mask, color, alpha=1.0, relief=0.0, soft=0.012):
        """color: tek renk ya da duraklar (aşağıdan yukarı). relief: kabartmanın gücü, soft: kenar payı."""
        from PIL import Image, ImageFilter
        if not mask.size:
            return self
        old = self.px[where]
        rows = np.flatnonzero(mask.max(1) > 0.5)
        if " " in color and len(rows):
            t = np.clip((rows[-1] - np.arange(mask.shape[0])) / max(rows[-1] - rows[0], 1), 0, 1)
            fill = np.broadcast_to(spread(color, t)[:, None], old.shape)
        else:
            fill = np.broadcast_to(rgb(color.split()[0]), old.shape)
        if relief:
            step = max(int(soft * self.unit), 1)
            haze = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(step)), float) / 255
            wide = np.pad(haze, step, mode="edge")
            light = (wide[2 * step:, 2 * step:] - wide[:-2 * step, :-2 * step])[..., None]
            fill = np.where(light < 0, fill * (1 + light * relief * 0.75), fill + (1 - fill) * light * relief * 0.6)
        cover = mask[..., None] * alpha
        self.px[where] = old * (1 - cover) + np.clip(fill, 0, 1) * cover
        return self

    def add(self, *outlines, color, alpha=1.0, thick=0.0, blur=0.0, relief=0.0, soft=0.012):
        return self.paint(*self.mask(*outlines, thick=thick, blur=blur, room=soft if relief else 0.0), color, alpha, relief, soft)

    def strokes(self, amount=0.05, across=0.02, seed=3):
        """Fırça izi: kısa, yatık çizgiler."""
        from PIL import Image
        rng = np.random.default_rng(seed)
        h, w = self.px.shape[:2]
        fine = rng.random((int(h / (across * self.unit) * 4), int(w / (across * self.unit) * 1.2)))
        noise = np.asarray(Image.fromarray((fine * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC), float) / 255 - 0.5
        self.px = np.clip(self.px * (1 + amount * 2 * noise[..., None]), 0, 1)
        return self

    def vignette(self, amount=0.4):
        h, w = self.px.shape[:2]
        x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
        far = np.clip((x * x + y * y) / 2, 0, 1) ** 1.3
        self.px *= 1 - amount * far[..., None]
        return self

    def done(self):
        from PIL import Image
        big = Image.fromarray((np.clip(self.px, 0, 1) * 255).astype(np.uint8))
        return big.resize((self.w, self.h), Image.Resampling.LANCZOS)


def oval(x, y, rx, ry=None, turn=0.0, n=40, arc=(0, 2 * pi)):
    ry = rx if ry is None else ry
    out = []
    for i in range(n):
        a = arc[0] + (arc[1] - arc[0]) * i / (n if arc[1] - arc[0] >= 2 * pi - 0.01 else n - 1)
        u, v = cos(a) * rx, sin(a) * ry
        out.append((x + u * cos(turn) - v * sin(turn), y + u * sin(turn) + v * cos(turn)))
    return out


def smooth(points, steps=8, closed=False):
    """Noktalardan geçen yumuşak eğri (Catmull-Rom)."""
    p = [np.array(q, float) for q in points]
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    if not closed:
        out.append(tuple(p[-1]))
    return out


def petal(x, y, long, wide, turn):
    """Ucu yuvarlak, dibi sivri yaprak."""
    shape = [(0, 0), (0.35, 0.42), (0.75, 0.5), (1.0, 0.0), (0.75, -0.5), (0.35, -0.42)]
    return [(x + u * long * cos(turn) - v * wide * sin(turn), y + u * long * sin(turn) + v * wide * cos(turn))
            for u, v in smooth(shape, 6, True)]


# --- Tablolar ---

def landscape():
    c = Canvas("landscape")
    top = c.h / c.w
    c.sky("#f6b48a #d9809a #7f5aa0 #3a4a8c #1d2c5e", 0.8)
    rng = np.random.default_rng(8)
    for _ in range(70):
        x, y = rng.random(), 0.34 + rng.random() * 0.3
        c.add(oval(x, y, 0.0012 + 0.0014 * rng.random(), n=8), color="#fff6d8", alpha=0.35 + 0.6 * rng.random())
    c.add(oval(0.76, 0.49, 0.16), color="#ffe9b0", alpha=0.35, blur=0.05)
    c.add(oval(0.76, 0.49, 0.062), color="#ffd98a #fff6d6", relief=0.4)
    for x, y, r in ((0.745, 0.505, 0.012), (0.778, 0.48, 0.016), (0.752, 0.468, 0.008)):
        c.add(oval(x, y, r, r * 0.9), color="#eec47c", alpha=0.5, blur=0.002)
    for x, y, w in ((0.17, 0.52, 0.12), (0.52, 0.56, 0.10), (0.90, 0.40, 0.09), (0.36, 0.43, 0.07)):
        puffs = [oval(x + (k - 1.5) * w * 0.36, y + (0.012 if k in (1, 2) else 0), w * 0.26, w * 0.13) for k in range(4)]
        c.add(*puffs, color="#d98aa6 #ffd9c2", alpha=0.75, relief=0.5, blur=0.003)
    far = [(0, 0), (0, 0.33), (0.10, 0.40), (0.17, 0.355), (0.27, 0.46), (0.36, 0.36), (0.44, 0.40), (0.55, 0.30), (0.68, 0.39), (0.80, 0.31), (0.92, 0.38), (1, 0.33), (1, 0)]
    c.add(far, color="#c77f9c #6d5aa2", relief=0.6, soft=0.02)
    c.add([(0.27, 0.46), (0.235, 0.422), (0.255, 0.418), (0.27, 0.43), (0.29, 0.412), (0.30, 0.425)], color="#ffe7e4", alpha=0.9)
    c.add([(0.68, 0.39), (0.655, 0.368), (0.67, 0.366), (0.682, 0.374), (0.70, 0.366), (0.712, 0.372)], color="#ffe7e4", alpha=0.9)
    near = smooth([(-0.05, 0.27), (0.12, 0.29), (0.30, 0.22), (0.47, 0.20), (0.62, 0.25), (0.80, 0.28), (1.05, 0.22)], 10)
    c.add([(-0.05, 0)] + near + [(1.05, 0)], color="#4c6a86 #5a5a94", relief=0.5, soft=0.02)
    c.add([(0, 0), (0, 0.205), (1, 0.205), (1, 0)], color="#2c4b80 #7a6fae #e6a0a0")  # göl
    for k in range(16):
        y = 0.195 - k * 0.0115
        half = 0.012 + 0.05 * rng.random()
        c.add([(0.76 - half, y), (0.76 + half, y)], color="#ffe6ad", alpha=0.75, thick=0.0045)
    for _ in range(40):
        x, y = rng.random(), 0.05 + 0.14 * rng.random()
        c.add([(x, y), (x + 0.03, y)], color="#ffd0c0", alpha=0.25, thick=0.0025)
    hill = smooth([(-0.05, 0.22), (0.06, 0.262), (0.17, 0.285), (0.27, 0.27), (0.37, 0.19), (0.47, 0.10), (0.56, 0.02), (0.60, -0.05)], 10)
    c.add([(-0.05, -0.05)] + hill, color="#1d4b4e #3f7d62 #7fae6a", relief=0.7, soft=0.02)
    path = smooth([(0.10, -0.02), (0.19, 0.06), (0.10, 0.13), (0.20, 0.19), (0.165, 0.265)], 10)
    c.add(path, color="#e9c79a", alpha=0.85, thick=0.016)
    dark, lit = "#3a3560 #5b4d86", "#7d6ba8"
    for x, w, y, h in ((0.075, 0.05, 0.25, 0.10), (0.225, 0.045, 0.25, 0.09), (0.15, 0.13, 0.26, 0.07), (0.15, 0.062, 0.26, 0.155), (0.192, 0.028, 0.30, 0.10)):
        c.add([(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h), (x - w / 2, y + h)], color=dark, relief=0.5, soft=0.006)
        n = max(int(w / 0.016), 2)
        for k in range(n):
            a = x - w / 2 + w * (k + 0.5) / n
            c.add([(a - 0.0045, y + h), (a + 0.0045, y + h), (a + 0.0045, y + h + 0.011), (a - 0.0045, y + h + 0.011)], color=lit)
    for x, y, w, h in ((0.075, 0.355, 0.066, 0.06), (0.15, 0.42, 0.08, 0.075), (0.225, 0.345, 0.058, 0.05), (0.192, 0.405, 0.036, 0.045)):
        c.add([(x - w / 2, y), (x + w / 2, y), (x, y + h)], color="#8d3350 #d8606a", relief=0.6, soft=0.006)
    c.add([(0.15, 0.495), (0.15, 0.525)], color="#f2c04a", thick=0.004)
    c.add([(0.15, 0.525), (0.185, 0.517), (0.15, 0.507)], color="#ffd35e")
    for x, y in ((0.075, 0.315), (0.15, 0.385), (0.138, 0.345), (0.162, 0.345), (0.225, 0.31), (0.115, 0.295), (0.192, 0.375)):
        c.add(oval(x, y, 0.016), color="#ffcf6a", alpha=0.45, blur=0.006)
        c.add([(x - 0.005, y - 0.009), (x + 0.005, y - 0.009), (x + 0.005, y + 0.004)] + oval(x, y + 0.004, 0.005, n=8, arc=(0, pi)) + [(x - 0.005, y + 0.004)], color="#fff0a8")
    c.add([(0.138, 0.262), (0.162, 0.262), (0.162, 0.283)] + oval(0.15, 0.283, 0.012, n=10, arc=(0, pi)), color="#ffb65a")
    shore = smooth([(0.50, -0.02), (0.60, 0.045), (0.74, 0.06), (0.88, 0.09), (1.05, 0.13)], 8)
    c.add(shore + [(1.05, -0.05), (0.5, -0.05)], color="#16383f #2b5e53", relief=0.6, soft=0.012)
    for x, y, h in ((0.66, 0.035, 0.12), (0.73, 0.05, 0.17), (0.80, 0.06, 0.13), (0.88, 0.08, 0.21), (0.955, 0.10, 0.17), (0.035, 0.10, 0.12), (0.30, 0.09, 0.09)):
        for k in range(4):
            w, a = h * (0.36 - 0.07 * k), y + h * 0.21 * k
            c.add([(x - w / 2, a), (x, a - h * 0.03), (x + w / 2, a), (x, a + h * 0.40)], color="#123238 #2f6a58", relief=0.7, soft=0.006)
    # Patikada sırtında çuvalla sıvışan küçük bir hırsız
    x, y, k = 0.215, 0.035, 1.9
    c.add([(x - 0.004 * k, y + 0.010 * k), (x - 0.009 * k, y)], [(x + 0.004 * k, y + 0.010 * k), (x + 0.011 * k, y + 0.002 * k)], color="#1d1a28", thick=0.006 * k)
    c.add(oval(x - 0.016 * k, y + 0.032 * k, 0.015 * k, 0.014 * k), color="#a8743c #e8c58c", relief=0.8, soft=0.006)
    c.add(oval(x, y + 0.022 * k, 0.0105 * k, 0.015 * k), color="#1d1a28 #3a3550", relief=0.6, soft=0.006)
    c.add(oval(x + 0.003 * k, y + 0.044 * k, 0.010 * k), color="#e2a87c #f8d1b0", relief=0.6, soft=0.005)
    c.add(oval(x + 0.002 * k, y + 0.0485 * k, 0.0108 * k, 0.0075 * k), color="#8a2433 #cc353c", relief=0.6, soft=0.004)
    c.add([(x - 0.002 * k, y + 0.043 * k), (x + 0.0135 * k, y + 0.043 * k)], color="#1d1a28", thick=0.0045 * k)
    c.add(oval(x + 0.008 * k, y + 0.043 * k, 0.0022 * k), color="#ffffff")
    return c.strokes(0.07, 0.018).vignette(0.32).done()


def portrait():
    c = Canvas("portrait")
    c.sky("#1d3a35 #2f5b4d #29493f")
    for k in range(9):
        for m in range(8):
            x, y = 0.0 + 0.14 * m + 0.07 * (k % 2), 0.08 + 0.16 * k
            for turn in (pi / 2, pi / 2 + 0.9, pi / 2 - 0.9, -pi / 2):
                c.add(petal(x, y, 0.05, 0.022, turn), color="#4f8268", alpha=0.45)
    c.add(oval(0.5, 0.82, 0.46, 0.52), color="#8fbf95", alpha=0.35, blur=0.12)
    robe = smooth([(0.02, -0.05), (0.05, 0.22), (0.18, 0.40), (0.36, 0.47), (0.64, 0.47), (0.82, 0.40), (0.95, 0.22), (0.98, -0.05)], 8)
    c.add(robe, color="#6d1730 #b22a3c #d9474a", relief=0.8, soft=0.03)
    for s in (1, -1):
        c.add(smooth([(0.5 + s * 0.30, 0.0), (0.5 + s * 0.33, 0.18), (0.5 + s * 0.27, 0.33)], 8), color="#6d1730", alpha=0.6, thick=0.014, blur=0.004)
    fur = smooth([(0.20, 0.30), (0.27, 0.45), (0.40, 0.52), (0.60, 0.52), (0.73, 0.45), (0.80, 0.30), (0.70, 0.22), (0.58, 0.20), (0.565, -0.04), (0.435, -0.04), (0.42, 0.20), (0.30, 0.22)], 8, True)
    c.add(fur, color="#e6d8cc #fffaf0", relief=0.9, soft=0.02)
    for x, y in ((0.28, 0.33), (0.36, 0.27), (0.35, 0.40), (0.65, 0.40), (0.64, 0.27), (0.72, 0.33), (0.47, 0.13), (0.53, 0.06), (0.47, 0.0), (0.53, 0.19)):
        c.add([(x - 0.012, y + 0.018), (x, y + 0.006), (x + 0.012, y + 0.018), (x + 0.004, y - 0.022), (x - 0.004, y - 0.022)], color="#2b2733")
    chain = smooth([(0.30, 0.44), (0.38, 0.29), (0.50, 0.235), (0.62, 0.29), (0.70, 0.44)], 6)
    for x, y in chain:
        c.add(oval(x, y, 0.018, n=16), color="#b87318 #ffdf78", relief=0.7, soft=0.006)
    c.add(oval(0.5, 0.185, 0.052, n=24), color="#a86414 #ffd45a", relief=0.9, soft=0.01)
    c.add(oval(0.5, 0.185, 0.028, n=20), color="#0e4fa8 #64b2ff", relief=0.8, soft=0.006)
    for s in (1, -1):  # saç ve kulak
        c.add(oval(0.5 + s * 0.215, 0.74, 0.075, 0.13), color="#d9cbb8 #fff5e2", relief=0.9, soft=0.015)
        c.add(oval(0.5 + s * 0.225, 0.625, 0.055, 0.055), color="#d9cbb8 #fff5e2", relief=0.9, soft=0.015)
        c.add(oval(0.5 + s * 0.20, 0.74, 0.03, 0.045), color="#e39a7c", relief=0.6)
    face = smooth([(0.5, 0.52), (0.62, 0.55), (0.695, 0.66), (0.70, 0.80), (0.67, 0.93), (0.5, 0.98), (0.33, 0.93), (0.30, 0.80), (0.305, 0.66), (0.38, 0.55)], 8, True)
    c.add(face, color="#e09a78 #f3bd96 #fbd3b0", relief=0.9, soft=0.03)
    for s in (1, -1):
        c.add(oval(0.5 + s * 0.125, 0.70, 0.055, 0.045), color="#ea6f6a", alpha=0.6, blur=0.018)
        c.add(oval(0.5 + s * 0.085, 0.80, 0.043, 0.038), color="#fffdf6", relief=0.4, soft=0.006)
        c.add(oval(0.5 + s * 0.085 + 0.012, 0.797, 0.024), color="#3b6ea8")
        c.add(oval(0.5 + s * 0.085 + 0.012, 0.797, 0.014), color="#1b1822")
        c.add(oval(0.5 + s * 0.085 + 0.020, 0.807, 0.007), color="#ffffff")
        c.add(oval(0.5 + s * 0.085, 0.818, 0.050, 0.030, n=20, arc=(0, pi)), color="#eab08c", relief=0.5, soft=0.006)  # mahmur göz kapağı
        c.add(smooth([(0.5 + s * 0.030, 0.862), (0.5 + s * 0.085, 0.892), (0.5 + s * 0.155, 0.868)], 8), color="#f4e8d2", thick=0.030, relief=0.8, soft=0.008)
    beard = smooth([(0.31, 0.68), (0.34, 0.55), (0.42, 0.45), (0.5, 0.40), (0.58, 0.45), (0.66, 0.55), (0.69, 0.68), (0.62, 0.62), (0.5, 0.60), (0.38, 0.62)], 8, True)
    c.add(beard, color="#d6c6b0 #fff6e4", relief=1.0, soft=0.02)
    for k in range(-3, 4):
        c.add(smooth([(0.5 + k * 0.042, 0.60), (0.5 + k * 0.034, 0.52), (0.5 + k * 0.016, 0.44)], 6), color="#cdbba4", alpha=0.55, thick=0.006)
    c.add(oval(0.5, 0.605, 0.045, 0.022), color="#8e3440 #c4565a")
    for s in (1, -1):
        c.add(smooth([(0.5, 0.640), (0.5 + s * 0.07, 0.660), (0.5 + s * 0.15, 0.628), (0.5 + s * 0.215, 0.660), (0.5 + s * 0.225, 0.70), (0.5 + s * 0.195, 0.695), (0.5 + s * 0.17, 0.668), (0.5 + s * 0.10, 0.628), (0.5 + s * 0.02, 0.612)], 6, True),
              color="#e4d5bf #fffbee", relief=1.0, soft=0.010)
    c.add(oval(0.5, 0.708, 0.052, 0.045), color="#d9706a #f5a58c", relief=1.0, soft=0.014)
    c.add(oval(0.484, 0.724, 0.012, 0.009), color="#ffe6d6", alpha=0.8, blur=0.002)
    c.add([(0.29, 0.905), (0.71, 0.905), (0.79, 1.19), (0.655, 1.08), (0.60, 1.235), (0.5, 1.10), (0.40, 1.235), (0.345, 1.08), (0.21, 1.19)], color="#c07a18 #f3b534 #ffe07c", relief=1.0, soft=0.014)
    c.add([(0.285, 0.895), (0.715, 0.895), (0.725, 0.965), (0.275, 0.965)], color="#9a5c14 #ffd45c", relief=1.0, soft=0.012)
    for x, y, color in ((0.21, 1.195, "#8d0a22 #ff7a6b"), (0.40, 1.24, "#123a9c #83bdff"), (0.60, 1.24, "#8d0a22 #ff7a6b"), (0.79, 1.195, "#123a9c #83bdff")):
        c.add(oval(x, y, 0.028), color=color, relief=0.9, soft=0.008)
    for x, color in ((0.35, "#123a9c #83bdff"), (0.5, "#8d0a22 #ff7a6b"), (0.65, "#0a6440 #7ce6a0")):
        c.add(oval(x, 0.93, 0.030, 0.024), color=color, relief=0.9, soft=0.008)
    return c.strokes(0.06, 0.03).vignette(0.38).done()


def cat():
    c = Canvas("cat")
    c.sky("#12444c #1f7a78 #2fa093 #1f7a78")
    for k in range(14):
        a = 2 * pi * k / 14
        c.add([(0.5, 0.52), (0.5 + cos(a) * 1.2, 0.52 + sin(a) * 1.2), (0.5 + cos(a + 0.22) * 1.2, 0.52 + sin(a + 0.22) * 1.2)], color="#6ccdb6", alpha=0.22, blur=0.004)
    c.add(oval(0.5, 0.55, 0.36), color="#c3f2df", alpha=0.35, blur=0.08)
    coat = "#17151f #2c2937 #4a4659"
    body = smooth([(0.14, -0.05), (0.18, 0.12), (0.32, 0.25), (0.5, 0.28), (0.68, 0.25), (0.82, 0.12), (0.86, -0.05)], 8)
    c.add(body, color=coat, relief=1.0, soft=0.03)
    for k in range(13):  # dantel yaka
        a = pi * (0.06 + 0.88 * k / 12)
        c.add(oval(0.5 - cos(a) * 0.255, 0.265 - sin(a) * 0.135, 0.052), color="#cfc6d2 #ffffff", relief=1.0, soft=0.010)
    c.add(oval(0.5, 0.275, 0.24, 0.115), color="#efe8ee #ffffff", relief=0.7, soft=0.015)
    for k in range(9):
        a = pi * (0.1 + 0.8 * k / 8)
        c.add([(0.5 - cos(a) * 0.06, 0.27 - sin(a) * 0.02), (0.5 - cos(a) * 0.25, 0.27 - sin(a) * 0.125)], color="#b9aebf", alpha=0.6, thick=0.005)
    for s in (1, -1):
        ear = smooth([(0.5 + s * 0.07, 0.72), (0.5 + s * 0.17, 0.80), (0.5 + s * 0.265, 0.925), (0.5 + s * 0.285, 0.90), (0.5 + s * 0.30, 0.70), (0.5 + s * 0.27, 0.56)], 6, True)
        c.add(ear, color=coat, relief=1.0, soft=0.015)
        c.add([(0.5 + s * 0.165, 0.745), (0.5 + s * 0.255, 0.865), (0.5 + s * 0.268, 0.68)], color="#a9526a #e58ca0", relief=0.7, soft=0.010)
    c.add(oval(0.5, 0.555, 0.305, 0.235), color=coat, relief=1.0, soft=0.035)
    for s in (1, -1):
        c.add(oval(0.5 + s * 0.19, 0.455, 0.12, 0.085), color=coat, relief=0.9, soft=0.03)
    c.add(oval(0.455, 0.435, 0.068, 0.052), oval(0.545, 0.435, 0.068, 0.052), oval(0.5, 0.385, 0.045, 0.035), color="#d5cad2 #ffffff", relief=1.0, soft=0.012)
    for s in (1, -1):
        c.add(oval(0.5 + s * 0.13, 0.585, 0.082, 0.074), color="#0d0c13")
        c.add(oval(0.5 + s * 0.13, 0.583, 0.074, 0.066), color="#d98a1c #ffc63a #fff08a", relief=0.6, soft=0.010)
        c.add(oval(0.5 + s * 0.13, 0.583, 0.026, 0.054), color="#0d0c13")
        c.add(oval(0.5 + s * 0.13 - 0.018, 0.612, 0.014), color="#ffffff")
        c.add(oval(0.5 + s * 0.13, 0.612, 0.090, 0.056, n=24, arc=(0, pi)), color="#2c2937 #3e3a4c")  # küçümseyen kapak
        for k in (-1, 0, 1):
            c.add(smooth([(0.5 + s * 0.09, 0.435 + 0.012 * k), (0.5 + s * 0.22, 0.44 + 0.035 * k), (0.5 + s * 0.36, 0.425 + 0.07 * k)], 6), color="#fdf8ff", alpha=0.9, thick=0.005)
        c.add(smooth([(0.5, 0.445), (0.5 + s * 0.02, 0.418), (0.5 + s * 0.06, 0.417), (0.5 + s * 0.085, 0.438)], 6), color="#3a3040", thick=0.007)
    c.add(smooth([(0.465, 0.487), (0.5, 0.494), (0.535, 0.487), (0.5, 0.452)], 6, True), color="#d9637a #ffa3b0", relief=0.9, soft=0.006)
    c.add([(0.40, 0.775), (0.60, 0.775), (0.635, 0.90), (0.565, 0.85), (0.5, 0.935), (0.435, 0.85), (0.365, 0.90)], color="#b87318 #f3b534 #ffe58a", relief=1.0, soft=0.010)
    for x, y, color in ((0.365, 0.905, "#8d0a22 #ff7a6b"), (0.5, 0.94, "#123a9c #83bdff"), (0.635, 0.905, "#8d0a22 #ff7a6b"), (0.5, 0.81, "#8d0a22 #ff7a6b")):
        c.add(oval(x, y, 0.018), color=color, relief=0.9, soft=0.006)
    return c.strokes(0.05, 0.03).vignette(0.35).done()


# --- Küre, porselen, saat ---

def _hum(p, seed, octaves=4):
    """Küre üstünde ek yeri olmayan gürültü, -1..1."""
    rng = np.random.default_rng(seed)
    out, weight = np.zeros(p.shape[:-1]), 0.0
    for k in range(octaves):
        for _ in range(7):
            way = rng.normal(size=3)
            out += np.sin(p @ way * 1.9 * 1.9 ** k + rng.random() * 6.3) / 1.75 ** k / 7
        weight += 1 / 1.75 ** k
    return out / weight * 2.4


def globe():
    from PIL import Image
    c = Canvas("globe", 3)
    h, w = c.px.shape[:2]
    lon, lat = np.meshgrid((np.arange(w) + 0.5) / w * 2 * pi, (0.5 - (np.arange(h) + 0.5) / h) * pi)
    p = np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1)
    land = _hum(p, 34) + 0.08 - 0.55 * np.clip(np.abs(p[..., 2]) - 0.72, 0, 1)
    depth = np.clip(0.55 + land * 0.8, 0, 1)
    c.px = spread("#1c4f8f #2d74b8 #4b9fd2 #86cbe0", depth)
    tint = _hum(p, 5, 1)
    ground = spread("#cf9a5c #e3c57c #b7c46c #86b268 #d9a56e", np.clip(tint * 0.6 + 0.5, 0, 1))
    ground *= (0.90 + 0.25 * np.clip(_hum(p, 9), -0.6, 0.6))[..., None]
    solid = np.clip(land / 0.02, 0, 1)[..., None]
    c.px = c.px * (1 - solid) + ground * solid
    coast = np.exp(-(land / 0.030) ** 2)[..., None]
    c.px = c.px * (1 - 0.72 * coast) + rgb("#54321f") * 0.72 * coast
    surf = np.exp(-((land + 0.13) / 0.022) ** 2)[..., None]
    c.px += (1 - c.px) * 0.35 * surf
    ice = np.clip((np.abs(p[..., 2]) - 0.965 + 0.03 * _hum(p, 13)) / 0.015, 0, 1)[..., None]
    c.px = c.px * (1 - ice) + rgb("#f6fbff") * ice
    x, y = c.grid()
    for k in range(12):
        c.px *= (1 - 0.20 * np.exp(-(((x - k / 12 + 0.5) % 1 - 0.5) / 0.0016) ** 2))[..., None]
    for k in range(1, 6):
        c.px *= (1 - (0.40 if k == 3 else 0.20) * np.exp(-((y - k / 12) / 0.0016) ** 2))[..., None]
    sea = land < -0.25
    ships = [(i, j) for j in range(h // 3, 2 * h // 3, 24) for i in range(40, w - 40, 24) if sea[j - 12:j + 12, i - 30:i + 30].all()]
    for i, j in ships[::max(len(ships) // 3, 1)][:3]:  # üç küçük yelkenli
        a, b = i / c.unit, (h - j) / c.unit
        c.add(oval(a, b, 0.018, 0.008, n=14, arc=(pi, 2 * pi)), color="#5a2f1f")
        c.add([(a, b), (a, b + 0.026)], color="#5a2f1f", thick=0.0025)
        c.add([(a + 0.002, b + 0.004), (a + 0.016, b + 0.008), (a + 0.002, b + 0.025)], [(a - 0.002, b + 0.004), (a - 0.012, b + 0.006), (a - 0.002, b + 0.020)], color="#fff6e0")
    return c.done()


def _flower(c, x, y, r, turn=0.3):
    for ring, long, tones in ((8, 1.0, "#5f8fd4 #dbe9fb"), (7, 0.70, "#2f5fb0 #a9c8f0"), (5, 0.42, "#1b3f86 #6d9be0")):
        for k in range(ring):
            a = turn + 2 * pi * (k + 0.5 * (ring % 2)) / ring
            leaf = petal(x, y, r * long, r * long * 0.72, a)
            c.add(leaf, color=tones, relief=0.6, soft=0.004)
            c.add(leaf + leaf[:1], color="#1f4592", thick=0.0022)
    c.add(oval(x, y, r * 0.15), color="#f2c04a #ffe48c", relief=0.6, soft=0.003)


def porcelain():
    c = Canvas("porcelain", 4, wrap=True)
    c.sky("#dfe6f2 #fbf8f1 #fdfbf6 #e9edf5")
    ink = "#2c5cae"
    for k in range(24):  # altta lotus yaprakları
        x = (k + 0.5) / 24
        for grow, color in ((1.0, "#2c5cae"), (0.78, "#e8effb"), (0.50, "#6c98da")):
            c.add([(x - 0.020 * grow, 0.0), (x + 0.020 * grow, 0.0), (x + 0.018 * grow, 0.040 * grow), (x, 0.064 * grow), (x - 0.018 * grow, 0.040 * grow)], color=color)
    for y in (0.072, 0.400, 0.476):
        c.add([(-0.1, y), (1.1, y)], color=ink, thick=0.006)
    for y in (0.082, 0.392, 0.484):
        c.add([(-0.1, y), (1.1, y)], color=ink, thick=0.002)
    for k in range(32):  # üstte kafes ve bulut
        x = (k + 0.5) / 32
        c.add([(x - 1 / 64, 0.406), (x + 1 / 64, 0.470)], [(x + 1 / 64, 0.406), (x - 1 / 64, 0.470)], color=ink, thick=0.0028)
        c.add(oval(x, 0.438, 0.006), color="#f2c04a" if k % 2 else ink)
    stems = (((0.02, 0.17), (0.12, 0.25), (0.24, 0.21), (0.36, 0.28), (0.50, 0.23)), ((0.52, 0.17), (0.62, 0.25), (0.74, 0.21), (0.86, 0.28), (1.00, 0.23)))
    for stem in stems:
        line = smooth(stem, 10)
        c.add(line, color="#24508f", thick=0.0055)
        for i in range(4, len(line) - 2, 5):
            (x, y), (u, v) = line[i], line[i + 1]
            turn = np.arctan2(v - y, u - x) + (0.95 if i % 2 else -0.95)
            leaf = petal(x, y, 0.052, 0.022, turn)
            c.add(leaf, color="#2f5fb0 #9fc0ee", relief=0.5, soft=0.004)
            c.add([(x, y), leaf[18]], color="#e8f0fc", thick=0.0018)
    for x, y, r in ((0.13, 0.235, 0.088), (0.63, 0.235, 0.088), (0.385, 0.285, 0.056), (0.885, 0.285, 0.056), (0.30, 0.145, 0.038), (0.80, 0.145, 0.038)):
        _flower(c, x, y, r, 0.3 + x * 5)
    for x, y, s in ((0.27, 0.325, 1), (0.77, 0.325, -1)):  # iki küçük kuş
        c.add(petal(x - s * 0.030, y, 0.060, 0.030, 0.0 if s > 0 else pi), color="#1b3f86 #6d9be0", relief=0.6, soft=0.004)
        c.add(petal(x, y + 0.004, 0.042, 0.020, pi / 2 + s * 0.6), color="#3f73c4 #cfe0f8", relief=0.6, soft=0.004)
        c.add(oval(x + s * 0.030, y + 0.008, 0.011), color="#1b3f86")
        c.add([(x + s * 0.038, y + 0.011), (x + s * 0.052, y + 0.007), (x + s * 0.038, y + 0.004)], color="#f2c04a")
        c.add(petal(x - s * 0.026, y, 0.045, 0.014, (pi if s > 0 else 0) + s * 0.25), color="#24508f")
    return c.done()


def peacock():
    """Turkuaz sır üstünde altın çizgili tavus tüyleri."""
    c = Canvas("peacock", 5, wrap=True)
    c.sky("#0f4c50 #1f8078 #35ab99")
    top = c.h / c.w
    cols = 5
    r = 0.5 / cols
    rows = int(top / (r * 0.92)) + 2
    for row in range(rows, -2, -1):
        for k in range(cols):
            x, y = (k + (0.5 if row % 2 else 0)) / cols, row * r * 0.92
            c.add(oval(x, y, r * 1.02, r * 1.10), color="#e2a935")
            c.add(oval(x, y, r * 0.93, r * 1.01), color="#0f5a5c #2fa595 #7fdcc4", relief=0.5, soft=0.006)
            for turn in (-0.8, -0.4, 0, 0.4, 0.8):
                c.add([(x, y - r * 0.2), (x + sin(turn) * r * 0.86, y + cos(turn) * r * 0.92)], color="#ffd978", alpha=0.35, thick=0.0016)
            c.add(oval(x, y + r * 0.46, r * 0.40, r * 0.44), color="#e2a935")
            c.add(oval(x, y + r * 0.44, r * 0.32, r * 0.35), color="#14407e #3f8fd4")
            c.add(oval(x, y + r * 0.40, r * 0.17, r * 0.18), color="#0e1a40")
    return c.done()


def island():
    """Korsan haritası: yıpranmış kâğıtta palmiyeli ada, kesik yol, çarpı, gemi ve pusula."""
    c = Canvas("island", 6)
    top = c.h / c.w
    c.sky("#d9ae70 #ecd09a #f6e3b8")
    rng = np.random.default_rng(5)
    for _ in range(26):  # lekeler
        r = 0.02 + 0.05 * rng.random()
        c.add(oval(rng.random(), rng.random() * top, r, r * 0.7, rng.random() * 3), color="#b98448" if rng.random() < 0.6 else "#fff0cc", alpha=0.16, blur=0.014)
    for k in range(1, 6):
        c.add([(k / 6, 0), (k / 6, top)], [(0, k * top / 5.2), (1, k * top / 5.2)], color="#a87440", alpha=0.35, thick=0.003)
    coast = smooth([(0.16, 0.24), (0.27, 0.14), (0.44, 0.17), (0.60, 0.11), (0.78, 0.17), (0.86, 0.29), (0.79, 0.42), (0.66, 0.44), (0.57, 0.53), (0.41, 0.56), (0.27, 0.49), (0.19, 0.38)], 8, True)
    grow = lambda k: [(0.51 + (x - 0.51) * k, 0.33 + (y - 0.33) * k) for x, y in coast]
    for k, a in ((1.24, 0.35), (1.13, 0.55)):  # kıyıya vuran dalgalar
        c.add(grow(k) + grow(k)[:1], color="#3f86a8", alpha=a, thick=0.007)
    c.add(grow(1.045), color="#5b3216")
    c.add(grow(1.0), color="#e6ad48 #ffdf8e", relief=0.5)
    c.add(grow(0.87), color="#2f7a3a #57a84c #96cc62", relief=0.7, soft=0.02)
    for x, y, r in ((0.665, 0.335, 0.075), (0.60, 0.385, 0.090), (0.51, 0.40, 0.065)):  # dağlar
        c.add([(x - r, y - r * 0.55), (x - r * 0.25, y + r * 0.8), (x, y + r), (x + r * 0.3, y + r * 0.7), (x + r, y - r * 0.55)], color="#7a4f2c #b98452 #ecc898", relief=0.7, soft=0.012)
        c.add([(x - r * 0.3, y + r * 0.74), (x, y + r), (x + r * 0.34, y + r * 0.66), (x + r * 0.10, y + r * 0.50), (x - r * 0.06, y + r * 0.66)], color="#fff8e6")
    for x, y, s in ((0.315, 0.385, 1.0), (0.375, 0.425, 0.8), (0.255, 0.315, 0.75)):  # palmiyeler
        trunk = smooth([(x, y - 0.075 * s), (x + 0.010 * s, y - 0.030 * s), (x + 0.030 * s, y + 0.012 * s)], 5)
        c.add(trunk, color="#4a2412", thick=0.022 * s)
        c.add(trunk, color="#a4642f", thick=0.013 * s)
        for a in (-0.35, 0.45, 1.25, 2.0, 2.8, 3.55):
            c.add(petal(x + 0.030 * s, y + 0.014 * s, 0.076 * s, 0.032 * s, a), color="#123f26")
            c.add(petal(x + 0.031 * s, y + 0.016 * s, 0.066 * s, 0.021 * s, a), color="#2c8a42 #6cc75a")
    road = smooth([(0.27, 0.225), (0.36, 0.265), (0.455, 0.225), (0.50, 0.285), (0.585, 0.270), (0.655, 0.225), (0.715, 0.225)], 12)
    for k in range(0, len(road) - 5, 9):
        c.add(road[k:k + 5], color="#fff2d0", thick=0.030)
        c.add(road[k:k + 5], color="#c81f2c", thick=0.020)
    for wide, color in ((0.050, "#fff2d0"), (0.034, "#c81f2c")):
        c.add([(0.725, 0.185), (0.815, 0.275)], [(0.725, 0.275), (0.815, 0.185)], color=color, thick=wide)
    # Kurukafa
    x, y = 0.17, 0.70
    for s in (1, -1):
        c.add([(x - 0.095, y - 0.060 * s), (x + 0.095, y + 0.060 * s)], color="#2b1a16", thick=0.026)
        for t in (1, -1):
            c.add(oval(x + 0.096 * t, y + 0.060 * s * t + 0.014, 0.018), oval(x + 0.104 * t, y + 0.060 * s * t - 0.012, 0.018), color="#2b1a16")
    c.add(oval(x, y + 0.014, 0.068, 0.062), [(x - 0.036, y - 0.066), (x + 0.036, y - 0.066), (x + 0.042, y), (x - 0.042, y)], color="#2b1a16")
    c.add(oval(x, y + 0.014, 0.056, 0.050), [(x - 0.026, y - 0.055), (x + 0.026, y - 0.055), (x + 0.032, y), (x - 0.032, y)], color="#e9d3a6 #fffaea", relief=0.4)
    for s in (1, -1):
        c.add(oval(x + 0.024 * s, y + 0.008, 0.016, 0.018), [(x + 0.010 * s, y - 0.055), (x + 0.010 * s, y - 0.034)], color="#2b1a16")
        c.add([(x + 0.010 * s, y - 0.056), (x + 0.010 * s, y - 0.036)], color="#2b1a16", thick=0.006)
    c.add([(x - 0.009, y - 0.022), (x + 0.009, y - 0.022), (x, y - 0.006)], color="#2b1a16")
    # Pusula gülü
    x, y = 0.845, 0.665
    c.add(oval(x, y, 0.092), color="#6b3d1c")
    c.add(oval(x, y, 0.078), color="#f2d699 #fff4d2")
    for k in (1, 3, 5, 7, 0, 2, 4, 6):
        a, long, w = k * pi / 4, 0.115 if k % 2 == 0 else 0.070, 0.026 if k % 2 == 0 else 0.018
        ux, uy = sin(a), cos(a)
        dark, pale = ("#a8172a", "#ef5a50") if k == 0 else ("#1d3d6b", "#5e93cc")
        c.add([(x, y), (x + ux * long, y + uy * long), (x + uy * w, y - ux * w)], color=dark)
        c.add([(x, y), (x + ux * long, y + uy * long), (x - uy * w, y + ux * w)], color=pale)
    c.add(oval(x, y, 0.014), color="#ffd978")
    # Yelkenli
    x, y = 0.505, 0.705
    c.add([(x, y - 0.02), (x, y + 0.115)], color="#4a2412", thick=0.010)
    c.add([(x - 0.074, y), (x + 0.082, y), (x + 0.056, y - 0.046), (x - 0.050, y - 0.046)], color="#5a2d14 #a5602e", relief=0.5)
    c.add(smooth([(x - 0.062, y + 0.016), (x - 0.040, y + 0.055), (x - 0.050, y + 0.092), (x + 0.044, y + 0.092), (x + 0.062, y + 0.055), (x + 0.050, y + 0.016)], 4, True), color="#e6cfa0 #fffaf0", relief=0.6)
    c.add(oval(x + 0.004, y + 0.054, 0.017), color="#2b1a16")
    c.add([(x, y + 0.112), (x + 0.040, y + 0.122), (x, y + 0.134)], color="#c81f2c")
    for x, y in ((0.40, 0.655), (0.615, 0.650), (0.075, 0.115), (0.93, 0.115), (0.93, 0.47), (0.055, 0.50), (0.34, 0.79), (0.66, 0.79)):
        wave = smooth([(x - 0.050, y), (x - 0.025, y + 0.014), (x, y), (x + 0.025, y + 0.014), (x + 0.050, y)], 5)
        c.add(wave, color="#2f7ba3", thick=0.009)
    for edge in ([(0, 0), (1, 0)], [(0, top), (1, top)], [(0, 0), (0, top)], [(1, 0), (1, top)]):  # kavrulmuş kenar
        c.add(edge, color="#7a441c", alpha=0.75, thick=0.05, blur=0.016)
    return c.strokes(0.03, 0.02).done()


# Romen rakamının eni ve kalem yolları (kalın mı, noktalar)
ROMAN = {
    "I": (0.42, [(True, (0.21, 0), (0.21, 1)), (False, (0.06, 0), (0.36, 0)), (False, (0.06, 1), (0.36, 1))]),
    "V": (0.80, [(True, (0.12, 1), (0.40, 0)), (False, (0.40, 0), (0.68, 1)), (False, (0.02, 1), (0.26, 1)), (False, (0.56, 1), (0.78, 1))]),
    "X": (0.80, [(True, (0.12, 1), (0.68, 0)), (False, (0.12, 0), (0.68, 1)), (False, (0.02, 1), (0.26, 1)), (False, (0.54, 0), (0.78, 0)),
                 (False, (0.02, 0), (0.24, 0)), (False, (0.56, 1), (0.78, 1))]),
}


def clock():
    c = Canvas("clock", 5)
    c.sky("#e2cfa4 #f8ecd0 #fffaea")
    c.add(oval(0.5, 0.5, 0.5), color="#e9d6ab #fffaec", relief=0.3)
    c.add(oval(0.5, 0.5, 0.485) + oval(0.5, 0.5, 0.485)[:1], color="#7a4a1c", thick=0.008)
    for k in range(60):
        a = 2 * pi * k / 60
        near = 0.445 if k % 5 else 0.430
        c.add([(0.5 + sin(a) * near, 0.5 + cos(a) * near), (0.5 + sin(a) * 0.47, 0.5 + cos(a) * 0.47)], color="#3a2418", thick=0.006 if k % 5 else 0.013)
    for k in range(12):
        c.add(petal(0.5, 0.5, 0.17, 0.05, 2 * pi * k / 12), color="#2d4b86 #7fa8dc" if k % 2 else "#c98f2c #ffdf86", relief=0.6, soft=0.006)
    c.add(oval(0.5, 0.5, 0.055), color="#b87318 #ffdf78", relief=0.8, soft=0.008)
    for k, text in enumerate(("XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI")):
        a = 2 * pi * k / 12
        up = -1 if 3 < k < 9 else 1  # alttakiler de okunsun diye dik durur
        x = -sum(ROMAN[letter][0] for letter in text) / 2
        for letter in text:
            wide, strokes = ROMAN[letter]
            for bold, *path in strokes:
                line = [((x + px) * 0.074 * up, (py - 0.5) * 0.086 * up + 0.335) for px, py in path]
                c.add([(0.5 + px * cos(a) + py * sin(a), 0.5 - px * sin(a) + py * cos(a)) for px, py in line], color="#3a2418", thick=0.015 if bold else 0.008)
            x += wide
    return c.done()


def tray():
    """Gümüş tepsinin ortasına kazınmış çiçekler."""
    c = Canvas("tray", 6)
    c.sky("#a9b3c4 #cbd3de #eef2f7")
    ink, top = "#69748c", c.h / c.w
    x0, y0 = 0.5, top / 2
    for r in (0.47, 0.455, 0.30):
        ring = oval(x0, y0, r, r * top * 1.0, n=80)
        c.add(ring + ring[:1], color=ink, thick=0.006)
    for k in range(20):
        a = 2 * pi * k / 20
        x, y = x0 + cos(a) * 0.38, y0 + sin(a) * 0.38 * top
        c.add(petal(x, y, 0.055, 0.035, a + 1.1), petal(x, y, 0.055, 0.035, a - 1.1), color="#8a96ad", relief=0.9, soft=0.006)
        c.add(oval(x, y, 0.010), color="#ffffff")
    for k in range(10):
        a = 2 * pi * k / 10
        c.add(petal(x0, y0, 0.20, 0.075, a), color="#96a2b7 #dfe6ee", relief=0.9, soft=0.008)
        c.add([(x0, y0), (x0 + cos(a) * 0.15, y0 + sin(a) * 0.15)], color=ink, thick=0.004)
    c.add(oval(x0, y0, 0.045), color="#cbd3de #ffffff", relief=0.9, soft=0.008)
    return c.done()


def record():
    c = Canvas("record", 6)
    c.sky("#1a1822 #1a1822")
    x, y = c.grid()
    far = np.hypot(x - 0.5, y - 0.5)
    shine = np.abs(np.cos(np.arctan2(y - 0.5, x - 0.5) - 0.7)) ** 10
    c.px[:] = (rgb("#17151e") * (1 + 0.5 * np.sin(far * 330)[..., None])) + (shine * 0.30)[..., None] * rgb("#b8b4d6")
    c.add(oval(0.5, 0.5, 0.185), color="#8d1c2c #e0504c", relief=0.4)
    c.add(oval(0.5, 0.5, 0.150) + oval(0.5, 0.5, 0.150)[:1], color="#ffd978", thick=0.012)
    for k in range(6):
        c.add(petal(0.5, 0.5, 0.115, 0.05, 2 * pi * k / 6), color="#ffd978")
    return c.done()


def mirror():
    c = Canvas("mirror", 6)
    c.sky("#7fa9c4 #b9dcea #eafaff")
    c.add([(0.12, 0), (0.52, 1), (0.74, 1), (0.34, 0)], [(0.42, 0), (0.82, 1), (0.88, 1), (0.48, 0)], color="#ffffff", alpha=0.6, blur=0.01)
    return c.done()


def coin():
    """Paranın yüzündeki taç."""
    c = Canvas("coin", 8)
    c.sky("#d88f26 #f7b23a #ffd05c")
    ring = oval(0.5, 0.5, 0.43)
    c.add(ring + ring[:1], color="#a85f1c", thick=0.05)
    c.add([(0.27, 0.32), (0.73, 0.32), (0.80, 0.66), (0.63, 0.52), (0.5, 0.74), (0.37, 0.52), (0.20, 0.66)], color="#ffd45c #fff2b0", relief=1.0, soft=0.03)
    c.add(oval(0.2, 0.67, 0.045), oval(0.5, 0.76, 0.045), oval(0.8, 0.67, 0.045), color="#fff2b0")
    return c.done()


def satin():
    """Düğmeli yastık: baklava dilimleri."""
    c = Canvas("satin", 6)
    x, y = c.grid()
    a, b = (x + y) * 2 * pi, (x - y) * 2 * pi
    puff = np.sqrt(np.abs(np.sin(a) * np.sin(b)))
    c.px[:] = spread("#7d1f38 #b7364f #e0607a #ffb3bd", 0.10 + 0.85 * puff)
    for i in range(5):
        for j in range(5):
            if (i + j) % 2 == 0:
                c.add(oval(i / 4, j / 4, 0.028), color="#ffd978", relief=0.8, soft=0.012)
    return c.done()


def write(folder):
    from PIL import Image
    sheet = Image.new("RGB", (SIZE, HIGH), "#808080")
    t = np.linspace(1, 0, TALL)
    strip = np.zeros((TALL, SIZE, 3))
    for i, stops in enumerate(RAMPS.values()):
        strip[:, i * STRIP:(i + 1) * STRIP] = spread(stops, t)[:, None]
    # Cila ile ışık yarım çözünürlüktedir: içlerinde ayrıntı yoktur
    finish = np.zeros((HIGH // 2, SIZE // 2, 3))
    glow = np.zeros((HIGH // 2, SIZE // 2, 3))
    finish[:] = (1.0, 0.72, 0.0)
    for k, (rough, metal, light) in enumerate(FINISHES.values()):
        top = TOP + k * TALL
        sheet.paste(Image.fromarray((strip * 255).astype(np.uint8)), (0, top))
        finish[top // 2:(top + TALL) // 2] = (1.0, rough, metal)
        lit = np.where(strip <= 0.04045, strip / 12.92, ((strip + 0.055) / 1.055) ** 2.4)[::2, ::2] * light
        glow[top // 2:(top + TALL) // 2] = np.where(lit <= 0.0031308, lit * 12.92, 1.055 * np.maximum(lit, 1e-9) ** (1 / 2.4) - 0.055)
    for name, (left, top, w, h) in PLACES.items():
        sheet.paste(globals()[name](), (left, top))
        rough, metal, _ = FINISHES[COATS[name]]
        finish[top // 2:(top + h) // 2, left // 2:(left + w) // 2] = (1.0, rough, metal)
    sheet.save(folder / "treasure.png", optimize=True)
    for name, data in (("treasure_finish", finish), ("treasure_glow", glow)):
        Image.fromarray((data * 255 + 0.5).astype(np.uint8)).save(folder / f"{name}.png", optimize=True)


if __name__ == "__main__":
    write(Path(__file__).resolve().parent.parent / "textures")
