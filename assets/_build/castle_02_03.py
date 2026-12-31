"""Kaz Malikânesi ve Saat Kulesi: kümes ve gıcırdayan zemin."""
from math import cos, sin

from castle_kit import HALF, HIGH, disc
from contraptions import coop_latch, creaky_planks
from gilding import finish
from shapes import Part, ball, box, cylinder, ring, slab


# --- 2. şato: Kaz Malikânesi ---

def goose_coop():
    """3,2 x 2,4 m kümes. Kapak yukarıdayken kazlar girer; HIGH'taki sürgü çekilince kapak iner."""
    p = Part("goose_coop")
    w, d, h = 1.6, 1.2, 2.2
    hole_w, hole_h = 0.60, 1.05
    p.add(box((2 * w + 0.1, 2 * d + 0.1, 0.10), (0, 0, 0.02), 0.01), "wood_dark")
    for s in (1, -1):  # yan ve arka duvar tahtaları
        for i in range(6):
            p.add(box((0.07, 0.385, h - 0.06), (s * w, -d + 0.2 + 0.4 * i, h / 2), 0.012), ("red", "red_dark")[i % 2], shade=(-0.6, 2.4))
        for t in (1, -1):
            p.add(box((0.14, 0.14, h + 0.05), (s * w, t * d, h / 2), 0.015), "white", shade=(-1.0, 2.2))
        n = 3
        for i in range(n):  # ön yüz, girişin iki yanı
            x = hole_w + (w - hole_w) * (i + 0.5) / n
            p.add(box(((w - hole_w) / n - 0.015, 0.07, h - 0.06), (s * x, -d, h / 2), 0.012), ("red", "red_dark")[(i + (s > 0)) % 2], shade=(-0.6, 2.4))
        p.add(box((0.10, 0.12, h), (s * (hole_w + 0.02), -d - 0.06, h / 2), 0.012), "white", shade=(-1.0, 2.2))
    for i in range(8):
        p.add(box((0.385, 0.07, h - 0.06), (-w + 0.2 + 0.4 * i, d, h / 2), 0.012), ("red_dark", "red")[i % 2], shade=(-0.6, 2.4))
    for i in range(3):
        p.add(box((0.385, 0.07, h - hole_h - 0.04), (-0.4 + 0.4 * i, -d + 0.01, (h + hole_h + 0.04) / 2), 0.012), ("red", "red_dark")[i % 2], shade=(-0.6, 2.4))
    gable = [(-w, 0), (w, 0), (0, 0.95)]
    for y in (-d, d):
        p.add(slab(gable, 0.07, (0, y, h)), "red", shade=(1.2, 3.4))
        p.add(box((2 * w + 0.12, 0.10, 0.12), (0, y, h), 0.012), "white")
    p.add(disc(0.24, 0.04, (0, -d - 0.03, h + 0.36), 16), "white")
    p.add(disc(0.18, 0.05, (0, -d - 0.04, h + 0.36), 16), "black")
    # Çatı: iki eğik yüz, üstünde padavralar. Açık olanlar 12 mm alçak ve kısa, binen kenarlar aynı düzleme düşmez
    angle = 0.536
    for s in (1, -1):
        for i in range(4):
            r, low = 0.26 + 0.47 * i, 0.012 * (i % 2)
            p.add(box((0.54, 2 * d + 0.44 - 2 * low, 0.07), (s * (r * cos(angle) - low * sin(angle)), 0, h + 1.06 - r * sin(angle) - low * cos(angle)), 0.012, (0, s * angle, 0)),
                  ("wood_dark", "wood")[i % 2])
    p.add(box((0.20, 2 * d + 0.50, 0.12), (0, 0, h + 1.09), 0.02), "wood_dark")
    p.add(cylinder(0.02, 0.42, (0, -d + 0.1, h + 1.12), 6), "iron", "metal")  # rüzgâr gülü
    p.add(slab([(-0.24, 0.02), (0.10, 0.0), (0.16, 0.10), (0.15, 0.24), (0.27, 0.24), (0.17, 0.32), (0.09, 0.30), (0.08, 0.14), (-0.10, 0.16), (-0.24, 0.22)],
               0.025, (0, -d + 0.1, h + 1.50)), "gold", "metal")
    for s in (1, -1):  # kapağın rayları ve saman
        p.add(box((0.05, 0.07, 2.1), (s * 0.555, -d - 0.115, 1.05), 0.008), "iron", "metal")
    p.add(ball((1.25, 0.85, 0.16), (0, 0.15, 0.06), 12, 4), "yellow", shade=(-0.4, 0.3))
    p.add(box((1.05, 0.55, 0.04), (0, -d - 0.32, 0.05), 0.01, (0.10, 0, 0)), "wood")  # rampa
    for i in range(3):
        p.add(box((1.0, 0.04, 0.03), (0, -d - 0.17 - 0.16 * i, 0.09 - 0.016 * i), 0.005), "wood_dark")
    p.add(box((0.26, 0.10, 0.44), (0.88, -d - 0.08, HIGH - 0.02), 0.015), "wood_dark")
    door = Part("coop_door", (0, -d - 0.10, 0.06))
    for i in range(5):
        door.add(box((0.205, 0.05, hole_h - 0.02), (-0.42 + 0.21 * i, -d - 0.10, 0.06 + hole_h / 2), 0.01), ("wood", "wood_light")[i % 2])
    for z in (0.22, 0.90):
        door.add(box((1.04, 0.04, 0.09), (0, -d - 0.14, z), 0.01), "wood_dark")
    door.add(ring(0.07, 0.016, (0, -d - 0.17, 0.90), 10, (HALF, 0, 0)), "iron", "metal")
    return [p, door] + finish([coop_latch()], floor=False, reach=0.12)


def floor_creaky():
    """2 x 2 m gıcırdayan zemin. Dört gevşek tahta, bir ucundan kalkıp iner."""
    p = Part("floor_creaky")
    p.add(box((2.0, 2.0, 0.05), (0, 0, -0.045), 0), "black", flat=True)
    for i in (0, 2, 5, 7):
        p.add(box((0.236, 1.99, 0.05), (-0.875 + 0.25 * i, 0, 0.0), 0.006), "wood_light" if i % 2 else "wood", shade=(-0.05, 0.06))
    return [p] + finish(creaky_planks(), floor=False, reach=0.10)


CATALOG = {
    "obstacles": {
        "goose_coop": goose_coop, "floor_creaky": floor_creaky,
    },
}
