"""Üssün kart masası, kâğıtları ve dartın atış çizgisi (docs/us.md, bölüm 5). Dart tahtası, ok ve kara tahta: playroom.py."""
from math import cos, pi, sin

from castle_kit import HALF
from glyphs import SUITS, suit
from hideout import FLAT, slot
from gilding import Fitted, fitted
from shapes import ball, box, cylinder, lathe, moved, ring, slab, tube


def suit_plate(p, kind, at, size, color, rot=(0, 0, 0), thick=0.006, steps=14):
    """Kabartma iskambil işareti."""
    for outline in suit(kind, steps):
        p.add(moved(slab([(x * size, z * size) for x, z in outline], thick), at, rot), color, flat=True)


# --- Dart ---

def dart_line():
    """Yerdeki atış çizgisi, 1,20 m."""
    p = Fitted("dart_line")
    p.add(box((1.20, 0.085, 0.010), (0, 0, 0.005), 0.003), "gold_dark", "metal")
    for i in range(8):
        p.add(slab([(-0.068, -0.026), (0.050, -0.026), (0.068, 0.026), (-0.050, 0.026)], 0.006, ((i - 3.5) * 0.143, 0, 0.0105), FLAT), ("red", "white")[i % 2], flat=True)
    for s in (1, -1):
        p.add(cylinder(0.012, 0.005, (s * 0.587, 0, 0.009), 8), "iron", "metal")
    return [p]


# --- Kart masası ---

FELT = 0.80


def card_table():
    """1,50 m'lik yuvarlak masa; dört kişi. Sıra seat_1'den (+Z) saat yönünün tersine döner."""
    p = Fitted("card_table")
    p.add(lathe([(0.60, FELT - 0.075), (0.715, FELT - 0.070), (0.750, FELT - 0.045), (0.750, FELT - 0.005), (0.730, FELT + 0.014), (0.690, FELT + 0.014), (0.676, FELT - 0.006), (0, FELT - 0.006)], 32), "wood", shade=(0.70, 0.83))
    p.add(cylinder(0.680, 0.020, (0, 0, FELT - 0.020), 32), "green_dark", flat=True)
    p.add(cylinder(0.630, 0.004, (0, 0, FELT - 0.0005), 32), "gold_dark", flat=True)
    p.add(cylinder(0.616, 0.007, (0, 0, FELT - 0.0005), 32), "green", flat=True)
    p.add(lathe([(0.52, FELT - 0.13), (0.56, FELT - 0.12), (0.56, FELT - 0.07)], 24), "wood_dark")
    p.add(lathe([(0.19, 0.09), (0.21, 0.13), (0.10, 0.19), (0.075, 0.26), (0.125, 0.36), (0.135, 0.44), (0.085, 0.54), (0.11, 0.60), (0.26, 0.66), (0.30, FELT - 0.12)], 14), "wood_dark", shade=(-0.2, 0.9))
    for z, r in ((0.135, 0.208), (0.545, 0.087)):
        p.add(ring(r, 0.014, (0, 0, z), 14, tube_sides=6), "gold_dark", "metal")
    parts = [p]
    for k in range(4):
        a = HALF * k + HALF / 2
        x, y = cos(a), sin(a)
        p.add(tube([(x * 0.12, y * 0.12, 0.155), (x * 0.30, y * 0.30, 0.135), (x * 0.46, y * 0.46, 0.060), (x * 0.56, y * 0.56, 0.052)], [0.060, 0.052, 0.042, 0.052], 8), "wood_dark", shade=(-0.1, 0.4))
        p.add(ball((0.058, 0.058, 0.048), (x * 0.565, y * 0.565, 0.048), 9, 6), "gold_dark", "metal")
        # Köşelerde bardak yuvası ve keçeye işlenmiş dört işaret
        p.add(cylinder(0.050, 0.004, (x * 0.560, y * 0.560, FELT + 0.0035), 14), "wood_dark", flat=True)
        p.add(ring(0.050, 0.007, (x * 0.560, y * 0.560, FELT + 0.0065), 14, tube_sides=5), "gold", "metal")
        suit_plate(p, SUITS[k], (x * 0.385, y * 0.385, FELT + 0.0065), 0.078, "red" if k in (1, 2) else "black", (-HALF, 0, a + HALF), 0.005, 20)
    for k in range(4):  # Godot'da +Z, +X, -Z, -X
        a = HALF * k - HALF
        turn = HALF * k
        parts.append(slot(f"seat_{k + 1}", (cos(a) * 1.15, sin(a) * 1.15, 0), turn + pi))
        parts.append(slot(f"hand_{k + 1}", (cos(a) * 0.50, sin(a) * 0.50, FELT + 0.008), turn))
    parts.append(slot("pile", (0, 0, FELT + 0.008)))
    parts.append(slot("deck", (0.22, 0.0, FELT + 0.008)))
    return parts


def _card_outline(wide, high, corner=0.0062):
    """Köşeleri yuvarlak dikdörtgen, saat yönünün tersine."""
    out = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for i in range(4):
            a = HALF * (k + i / 3)
            out.append((sx * (wide / 2 - corner) + cos(a) * corner, sy * (high / 2 - corner) + sin(a) * corner))
    return out


CARD = (0.10, 0.14)
COLUMNS, ROWS, BACK = 13, 5, (0, 4)  # cards.py'nin dokusundaki gözler: sütun değer, satır işaret; 5. satır arka yüz


def _card_uv(x, y, column, row):
    """Kâğıdın üstündeki yer -> dokudaki yer. Kâğıdın başı arkaya (+Y) bakar."""
    return (column + 0.5 + x / CARD[0]) / COLUMNS, 1 - (row + 0.5 - y / CARD[1]) / ROWS


def _paper(p, z, thick, cell, face="cards", at=(0, 0), turn=0.0):
    """Tek kâğıt: üstünde cell gözü, altında arka yüz, kenarında kâğıt rengi. face: üst yüzün malzemesi."""
    outline, n = _card_outline(*CARD), 16
    place = lambda x, y, high: (at[0] + x * cos(turn) - y * sin(turn), at[1] + x * sin(turn) + y * cos(turn), high)
    verts = [place(x, y, high) for high in (z, z + thick) for x, y in outline]
    faces = [list(range(n, 2 * n)), list(range(n))[::-1]] + [[k, (k + 1) % n, n + (k + 1) % n, n + k] for k in range(n)]
    uvs = [_card_uv(x, y, *cell) for x, y in outline] + [_card_uv(-x, y, *BACK) for x, y in outline[::-1]]
    p.add_mesh(verts, faces, uvs + [_card_uv(0, CARD[1] * 0.485, *BACK)] * 4 * n, [face] + ["cards"] * (n + 1))


def card():
    """Yatık tek kâğıt: yüzü +Y'ye bakar, başı -Z'dedir. card_face malzemesini card_face.gd değiştirir."""
    p = Fitted("card")
    _paper(p, 0.0, 0.0012, (0, 0), "card_face")
    return [p]


def card_deck():
    """Kapalı deste; kâğıtlar hafifçe kaymış."""
    p = Fitted("card_deck")
    for i in range(8):
        _paper(p, 0.0042 * i, 0.0036, BACK, at=(0.0014 * sin(2.1 * i), 0.0016 * cos(1.7 * i)), turn=0.022 * sin(3.3 * i))
    return [p]


CATALOG = {"hideout": {name: fitted(make) for name, make in {
    "dart_line": dart_line, "card_table": card_table, "card": card, "card_deck": card_deck,
}.items()}}
