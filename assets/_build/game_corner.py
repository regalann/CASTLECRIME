"""Üssün oyun köşesi: dart, kart masası, kâğıtlar ve kazananların tahtası (docs/us.md, bölüm 5)."""
from math import cos, pi, sin

from castle_kit import HALF
from glyphs import SUITS, suit, writing
from hideout import FLAT, mask, planks, ribbon, slot
from gilding import Fitted, fitted
from shapes import Vector, ball, box, color_uv, cylinder, lathe, moved, ring, slab, tube


def write(p, text, at, size, color, rot=(0, 0, 0), bold=0.17, thick=0.006):
    """Yüzü -Y'ye bakan yazı; at, yazının ortasıdır. rot önce uygulanır."""
    for path, closed in writing(text, size):
        p.add(moved(ribbon(path, size * bold, thick, closed), at, rot), color, flat=True)


def suit_plate(p, kind, at, size, color, rot=(0, 0, 0), thick=0.006, steps=14):
    """Kabartma iskambil işareti."""
    for outline in suit(kind, steps):
        p.add(moved(slab([(x * size, z * size) for x, z in outline], thick), at, rot), color, flat=True)


# --- Dart ---

BULL_Y = 1.73                                    # tahtanın ortasının yerden yüksekliği
SECTORS = (20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5)  # tepeden saat yönünde
BULL, OUTER = 0.035, 0.075                       # 50 ve 25
TRIPLE, DOUBLE, RIM = (0.180, 0.215), (0.300, 0.340), 0.450
FACE = 0.105                                     # tahtanın yüzünün duvardan uzaklığı


def _target(at, back):
    """Tahtanın tek parça ağı: her göz kendi renginde. (köşeler, yüzler, dokudaki yerler)"""
    steps = 60  # göz başına 3 dilim
    radii = (BULL, OUTER, TRIPLE[0], TRIPLE[1], DOUBLE[0], DOUBLE[1], RIM)
    x0, y0, z0 = at
    verts = [(x0, y0, z0)]
    for r in radii:
        # Göz sınırları 9 derecenin katlarındadır; açı tepeden saat yönündedir
        verts += [(x0 + sin(2 * pi * (k - 1.5) / steps) * r, y0, z0 + cos(2 * pi * (k - 1.5) / steps) * r) for k in range(steps)]
    ring_at = lambda i, k: 1 + i * steps + k % steps
    last = len(verts)
    verts += [(x, y0 + back, z) for x, y, z in verts[ring_at(len(radii) - 1, 0):ring_at(len(radii) - 1, 0) + steps]] + [(x0, y0 + back, z0)]
    faces, colors = [], []
    for k in range(steps):
        even = (k // 3) % 2 == 0  # 20 siyahtır
        faces.append([0, ring_at(0, k), ring_at(0, k + 1)])
        colors.append("red")
        bands = ("green", "black" if even else "cream", "red" if even else "green", "black" if even else "cream", "red" if even else "green", "charcoal")
        for i, color in enumerate(bands):
            faces.append([ring_at(i, k), ring_at(i + 1, k), ring_at(i + 1, k + 1), ring_at(i, k + 1)])
            colors.append(color)
        faces.append([ring_at(len(radii) - 1, k), last + k, last + (k + 1) % steps, ring_at(len(radii) - 1, k + 1)])
        colors.append("black")
        faces.append([last + steps, last + (k + 1) % steps, last + k])
        colors.append("black")
    return verts, faces, [color_uv(c, 0.5) for c, f in zip(colors, faces) for _ in f]


def dart_board():
    """Yerden 2,30 m tahta pano. bull: tahtanın yüzünün ortası. Puanlar: dart_face.gd."""
    p = Fitted("dart_board")
    planks(p, 6, (0.98, 0.035, 2.06), (0, -0.0205, 1.13), 0, ("wood", "wood_light"))
    p.add(box((1.00, 0.010, 2.10), (0, -0.005, 1.13), 0.0), "wood_dark")
    for s in (1, -1):
        p.add(box((0.07, 0.065, 2.12), (s * 0.505, -0.0335, 1.16), 0.010), "wood_dark", shade=(-0.4, 2.8))
        p.add(ball(0.035, (s * 0.505, -0.040, 2.265), 9, 6), "gold_dark", "metal")
    p.add(box((1.08, 0.085, 0.10), (0, -0.0435, 0.05), 0.012), "wood_dark")
    p.add(box((1.02, 0.060, 0.07), (0, -0.0325, 2.19), 0.010), "wood_dark")
    p.add(cylinder(0.500, 0.036, (0, -0.036, BULL_Y), 28, (HALF, 0, 0), 0.008), "bronze", flat=True)  # mantar halka
    verts, faces, uvs = _target((0, -FACE, BULL_Y), 0.045)
    p.add_mesh(verts, faces, uvs, "palette")
    p.add(ring(RIM + 0.004, 0.010, (0, -FACE + 0.010, BULL_Y), 30, (HALF, 0, 0), 5), "iron", "metal")
    for i, number in enumerate(SECTORS):
        a = 2 * pi * i / 20
        up = a if cos(a) > -0.1 else a + pi  # alt yarıda da düz okunur
        write(p, str(number), (sin(a) * 0.394, -FACE - 0.002, BULL_Y + cos(a) * 0.394), 0.062, "white", (0, up, 0))
    # Üstte iki küçük lamba, altta okların rafı ve ıskaların izleri
    for s in (1, -1):
        p.add(tube([(s * 0.36, -0.03, 2.19), (s * 0.36, -0.09, 2.235), (s * 0.36, -0.115, 2.215)], 0.008, 6), "gold_dark", "metal")
        p.add(lathe([(0.014, 0.022), (0.042, -0.012), (0.036, -0.012), (0, 0.012)], 11, (s * 0.355, -0.108, 2.208), (0.5, 0, 0)), "gold_dark", "metal")
        p.add(ball(0.018, (s * 0.355, -0.103, 2.197), 7, 5), "yellow", "glow", flat=True)
    p.add(box((0.62, 0.088, 0.022), (0, -0.0825, 1.085), 0.006), "wood_dark")
    p.add(box((0.62, 0.012, 0.045), (0, -0.128, 1.100), 0.004), "wood")
    for s in (1, -1):
        p.add(slab([(0, 0), (0, -0.10), (0.075, 0)], 0.018, (s * 0.24, -0.040, 1.075), (0, 0, -HALF)), "wood")
    holes = ((-0.30, 0.90), (0.18, 0.83), (0.33, 1.00), (-0.12, 0.72), (0.41, 0.62), (-0.40, 0.55), (0.06, 0.97), (-0.42, 1.18), (0.44, 1.22), (-0.45, 2.10), (0.30, 0.38))
    for x, z in holes:
        p.add(cylinder(0.0075, 0.004, (x, -0.0375, z), 6, (HALF, 0, 0)), "black", flat=True)
    p.add(slab([(-0.13, -0.045), (0.12, -0.05), (0.135, 0.045), (-0.12, 0.05)], 0.004, (0.06, -0.041, 0.58), (0, 0.09, 0)), "cream", flat=True)  # duvara iğnelenmiş not
    mask(p, (0.06, -0.044, 0.58), 0.11, 0.004, rot=(0, 0.09, 0))
    p.add(ball(0.009, (0.06, -0.048, 0.618), 7, 5), "red")
    return [p, slot("bull", (0, -FACE, BULL_Y))]


def dart():
    """Ucu başlangıç noktasında, gövdesi +Z'de: look_at ile -Z'ye uçar. Tüyü oyuncunun rengindedir."""
    p = Fitted("dart")
    back = (HALF, 0, 0)  # yukarı doğru çizilen ok geriye yatar
    p.add(lathe([(0, 0), (0.0022, 0.010), (0.0026, 0.045)], 6, rot=back), "silver", "metal")
    p.add(lathe([(0.0035, 0.040), (0.0085, 0.052), (0.0098, 0.066), (0.0078, 0.070), (0.0098, 0.074), (0.0098, 0.084), (0.0078, 0.088), (0.0098, 0.092), (0.0090, 0.108), (0.0050, 0.116)], 9, rot=back), "gold", "metal")
    p.add(cylinder(0.0042, 0.050, (0, -0.112, 0), 7, back), "black")
    fin = [(0.0, 0.142), (0.010, 0.144), (0.029, 0.160), (0.029, 0.196), (0.022, 0.200), (0.0, 0.192)]
    stripe = [(0.004, 0.166), (0.0245, 0.171), (0.0245, 0.179), (0.004, 0.176)]
    for k in range(4):
        for outline, thick, color in ((fin, 0.0022, "tint"), (stripe, 0.0034, "white")):
            p.add(moved(slab(outline, thick, rot=(0, 0, HALF * k + HALF / 2)), rot=back), color, flat=color == "white")
    return [p]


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


def score_board():
    """Kazananların yazıldığı kara tahta. text: yazılacak alanın (0,80 x 0,42 m) sol üst köşesi."""
    p = Fitted("score_board")
    w, h = 0.50, 0.75
    p.add(box((2 * w - 0.05, 0.016, h - 0.05), (0, -0.013, h / 2), 0.0), "wood_dark")
    p.add(box((2 * w - 0.09, 0.012, h - 0.09), (0, -0.022, h / 2), 0.0), "charcoal", flat=True)
    for s in (1, -1):
        p.add(box((0.055, 0.045, h), (s * (w - 0.0275), -0.0235, h / 2), 0.008), "wood")
        p.add(box((2 * w - 0.11, 0.043, 0.055), (0, -0.0225, h / 2 + s * (h / 2 - 0.0275)), 0.008), "wood")
        for t in (1, -1):
            p.add(ball(0.012, (s * (w - 0.0275), -0.047, h / 2 + t * (h / 2 - 0.0275)), 7, 5), "gold_dark", "metal")
    y = -0.0285
    # Tebeşirle çizilmiş kupa, dört işaret ve başlığın altındaki çizgi
    for k, x in enumerate((-0.36, -0.24, 0.24, 0.36)):
        suit_plate(p, SUITS[k], (x, y, 0.625), 0.034, "red" if k in (1, 2) else "white", thick=0.003, steps=16)
    cup = [(-0.060, 0.055), (0.060, 0.055), (0.052, 0.005), (0.018, -0.022), (0.012, -0.045), (0.036, -0.058), (-0.036, -0.058), (-0.012, -0.045), (-0.018, -0.022), (-0.052, 0.005)]
    p.add(slab([(x, 0.630 + z) for x, z in cup], 0.003, (0, y, 0)), "yellow", flat=True)
    for s in (1, -1):
        p.add(moved(ribbon([(s * 0.056, 0.040), (s * 0.088, 0.036), (s * 0.082, 0.004), (s * 0.044, -0.008)], 0.009, 0.003), (0, y, 0.630)), "yellow", flat=True)
    p.add(moved(ribbon([(-0.40, 0.0), (-0.15, 0.004), (0.12, -0.003), (0.40, 0.002)], 0.007, 0.003), (0, y, 0.545)), "white", flat=True)
    # Tebeşir rafı
    p.add(box((0.56, 0.060, 0.016), (0, -0.072, 0.040), 0.004), "wood_dark")
    p.add(box((0.56, 0.010, 0.026), (0, -0.099, 0.046), 0.003), "wood")
    for x, c, a in ((-0.20, "white", 0.1), (-0.11, "red", -0.15), (-0.03, "yellow", 0.05)):
        p.add(cylinder(0.0065, 0.060, (x - 0.03, -0.072, 0.0555), 7, (0, HALF, a)), c, flat=True)
    p.add(box((0.105, 0.040, 0.020), (0.17, -0.070, 0.0590), 0.005), "wood_light")
    p.add(box((0.100, 0.036, 0.010), (0.17, -0.070, 0.0515), 0.0), "blue", flat=True)
    for s in (1, -1):  # asıldığı ip
        p.add(tube([(s * 0.30, -0.012, h - 0.01), (0, -0.012, h + 0.085)], 0.005, 5), "leather")
    p.add(ball(0.014, (0, -0.016, h + 0.085), 7, 5), "iron", "metal")
    return [p, slot("text", (-0.40, -0.0302, 0.525))]


# --- Eğlence ---

def radio():
    """Masaüstü radyo; kadranı içeriden aydınlıktır."""
    p = Fitted("radio")
    w = 0.21
    arch = [(-w, 0.0)] + [(-cos(a) * w, 0.17 + sin(a) * 0.155) for a in (pi * i / 12 for i in range(13))] + [(w, 0.0)]
    p.add(slab(arch, 0.19, (0, 0, 0.018)), "wood", shade=(-0.1, 0.45))
    grow = [(x * 0.90, 0.016 + z * 0.92) for x, z in arch]
    p.add(slab(grow, 0.012, (0, -0.0965, 0.018)), "wood_light", shade=(-0.1, 0.45))
    p.add(box((0.45, 0.215, 0.022), (0, 0, 0.011), 0.006), "wood_dark")
    cloth = [(x * 0.66, 0.130 + max(0.0, z - 0.02) * 0.56) for x, z in arch]
    p.add(slab(cloth, 0.006, (0, -0.1045, 0.018)), "gold_dark", flat=True)  # hoparlör bezi ve çıtaları
    for k in range(5):
        x = (k - 2) * 0.050
        top = 0.018 + 0.130 + (0.15 + (1 - (x / (0.66 * w)) ** 2) ** 0.5 * 0.155) * 0.56 - 0.006
        p.add(box((0.012, 0.010, top - 0.150), (x, -0.1085, (top + 0.150) / 2), 0.003), "wood_dark")
    p.add(box((0.250, 0.010, 0.050), (0, -0.1055, 0.105), 0.004), "gold_dark", "metal")
    p.add(box((0.232, 0.010, 0.036), (0, -0.1080, 0.105), 0.002), "yellow", "glow", flat=True)
    for k in range(9):
        p.add(box((0.003, 0.004, 0.010 + 0.008 * (k % 2 == 0)), ((k - 4) * 0.024, -0.1135, 0.100), 0.0), "wood_dark", flat=True)
    p.add(box((0.005, 0.005, 0.032), (0.036, -0.1145, 0.105), 0.0), "red", flat=True)
    for s in (1, -1):
        p.add(cylinder(0.026, 0.022, (s * 0.145, -0.103, 0.056), 12, (HALF, 0, 0), 0.005), "wood_dark")
        p.add(cylinder(0.014, 0.006, (s * 0.145, -0.124, 0.056), 10, (HALF, 0, 0)), "gold", "metal")
        p.add(ball(0.012, (s * 0.055, -0.106, 0.056), 8, 5), "gold", "metal")
    p.add(tube([(0.15, 0.06, 0.27), (0.17, 0.07, 0.40), (0.215, 0.09, 0.56)], [0.005, 0.004, 0.003], 5), "steel", "metal")
    p.add(ball(0.010, (0.215, 0.09, 0.562), 7, 5), "red")
    p.add(ball(0.013, (0.15, 0.06, 0.278), 7, 5), "steel", "metal")
    return [p]


def _photo(p, at, size, tilt, draw):
    """Mantara iğnelenmiş fotoğraf; draw(put) resmi çizer: put(çizgi, renk, kat)."""
    put = lambda outline, color, layer=0: p.add(moved(slab([(x * size, z * size) for x, z in outline], 0.004), (at[0], at[1] - 0.0045 - 0.0035 * layer, at[2]), (0, tilt, 0)), color, flat=True)
    put([(-0.50, -0.62), (0.50, -0.62), (0.50, 0.60), (-0.50, 0.60)], "white", 0)
    put([(-0.42, -0.40), (0.42, -0.40), (0.42, 0.52), (-0.42, 0.52)], "blue_dark", 1)
    draw(put)
    p.add(ball(0.013, (at[0] + sin(tilt) * size * 0.54, at[1] - 0.018, at[2] + cos(tilt) * size * 0.54), 8, 5), "red")


def _round(x, z, rx, rz, n=12):
    return [(x + cos(2 * pi * k / n) * rx, z + sin(2 * pi * k / n) * rz) for k in range(n)]


def _owner_face(put):
    put([(-0.34, -0.40), (0.34, -0.40), (0.24, -0.16), (-0.24, -0.16)], "purple", 2)
    put(_round(0, 0.05, 0.22, 0.25), "skin", 3)
    put([(-0.23, 0.14), (0.23, 0.14), (0.16, 0.36), (0.30, 0.20), (0.34, 0.30), (0.10, 0.50), (-0.14, 0.38)], "blue", 4)
    put(_round(0.33, 0.26, 0.05, 0.05, 8), "white", 5)
    for s in (1, -1):
        put([(s * 0.03, 0.05), (s * 0.15, 0.05), (s * 0.15, 0.075), (s * 0.03, 0.075)], "black", 4)
        put([(0, -0.03), (s * 0.13, -0.07), (s * 0.17, -0.02), (s * 0.10, -0.12), (0, -0.09)], "wood_dark", 4)


def _cat_face(put):
    put([(-0.26, -0.40), (0.26, -0.40), (0.18, -0.12), (-0.18, -0.12)], "orange_dark", 2)
    put(_round(0, 0.05, 0.27, 0.22), "orange", 3)
    for s in (1, -1):
        put([(s * 0.10, 0.20), (s * 0.27, 0.10), (s * 0.27, 0.42)], "orange", 3)
        put(_round(s * 0.11, 0.08, 0.055, 0.065, 8), "yellow", 4)
        put([(s * 0.11 - 0.012, 0.02), (s * 0.11 + 0.012, 0.02), (s * 0.11 + 0.012, 0.14), (s * 0.11 - 0.012, 0.14)], "black", 5)
    put([(-0.035, 0.0), (0.035, 0.0), (0, -0.04)], "pink", 4)


def _goose_face(put):
    put([(-0.12, -0.40), (0.16, -0.40), (0.11, 0.10), (-0.07, 0.10)], "white", 2)
    put(_round(0.02, 0.20, 0.17, 0.16), "white", 3)
    put([(-0.10, 0.25), (-0.38, 0.14), (-0.10, 0.11)], "orange", 4)
    put(_round(0.0, 0.25, 0.035, 0.04, 8), "black", 4)
    put([(-0.09, 0.34), (0.08, 0.28), (0.08, 0.31), (-0.08, 0.375)], "black", 5)


def plan_board():
    """Soygun planı: mantar pano, şatonun krokisi, şüphelilerin fotoğrafları ve kırmızı ip. 1,80 x 1,20 m."""
    p = Fitted("plan_board")
    w, h = 0.90, 1.20
    p.add(box((2 * w - 0.06, 0.026, h - 0.06), (0, -0.018, h / 2), 0.0), "wood_light", flat=True)
    for s in (1, -1):
        p.add(box((0.07, 0.055, h), (s * (w - 0.035), -0.0285, h / 2), 0.010), "wood_dark")
        p.add(box((2 * w - 0.14, 0.053, 0.07), (0, -0.0275, h / 2 + s * (h / 2 - 0.035)), 0.010), "wood_dark")
    y = -0.031
    # Mavi kroki: odalar, kapı boşlukları, giriş oku ve hedef
    x0, z0 = -0.06, 0.56
    p.add(moved(slab([(-0.36, -0.26), (0.36, -0.27), (0.365, 0.26), (-0.355, 0.27)], 0.006), (x0, y - 0.002, z0), (0, 0.03, 0)), "blue_dark", flat=True)
    draw = lambda path, color="white", bold=0.008, closed=False, layer=1: p.add(moved(ribbon(path, bold, 0.004, closed), (x0, y - 0.003 - 0.0035 * layer, z0), (0, 0.03, 0)), color, flat=True)
    draw([(-0.30, -0.20), (-0.05, -0.20)])
    draw([(0.05, -0.20), (0.30, -0.20), (0.30, 0.20), (-0.30, 0.20), (-0.30, -0.20)])
    draw([(-0.10, 0.20), (-0.10, 0.06)])
    draw([(-0.10, -0.03), (-0.10, -0.08), (-0.30, -0.08)])
    draw([(0.12, 0.20), (0.12, 0.02), (0.20, 0.02)])
    draw([(0.26, 0.02), (0.30, 0.02)])
    for s in (1, -1):  # köşe kuleleri
        draw([(s * 0.30 + a * 0.035, 0.20 + b * 0.035) for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1))], closed=True, layer=2)
    route = [(0.0, -0.25), (0.0, -0.10), (0.05, 0.0), (0.21, -0.04), (0.23, 0.08)]
    for a, b in zip(route, route[1:]):
        n = 3
        for k in range(n):
            t0, t1 = (k + 0.15) / n, (k + 0.75) / n
            draw([(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in (t0, t1)], "yellow", 0.010, layer=3)
    for s in (1, -1):
        draw([(0.225 - s * 0.030, 0.10), (0.225 + s * 0.030, 0.16)], "red", 0.014, layer=3 + (s > 0))
    # Fotoğraflar ve aralarındaki ip
    pins = {"owner": (-0.62, 0.86, 0.10), "cat": (-0.63, 0.40, -0.08), "goose": (0.64, 0.84, -0.12)}
    for name, face in (("owner", _owner_face), ("cat", _cat_face), ("goose", _goose_face)):
        x, z, tilt = pins[name]
        _photo(p, (x, y, z), 0.27, tilt, face)
    mark = [(-0.085, 0.10), (-0.05, 0.145), (0.02, 0.150), (0.07, 0.11), (0.06, 0.05), (0.0, 0.01), (-0.005, -0.045)]  # koca soru işareti
    p.add(moved(slab([(-0.12, -0.15), (0.12, -0.155), (0.125, 0.18), (-0.115, 0.185)], 0.006), (0.63, y - 0.002, 0.36), (0, 0.10, 0)), "yellow", flat=True)
    p.add(moved(ribbon(mark, 0.034, 0.004), (0.63, y - 0.0065, 0.37), (0, 0.10, 0)), "red", flat=True)
    p.add(moved(slab(_round(0, 0, 0.021, 0.021, 10), 0.004), (0.622, y - 0.0065, 0.275), (0, 0.10, 0)), "red", flat=True)
    p.add(moved(slab([(-0.10, -0.06), (0.10, -0.055), (0.10, 0.06), (-0.10, 0.055)], 0.006), (0.12, y - 0.002, 0.985), (0, -0.05, 0)), "cream", flat=True)
    mask(p, (0.12, y - 0.0045, 0.985), 0.150, 0.004, rot=(0, -0.05, 0))
    knots = []
    for x, z in ((0.63, 0.535), (0.12, 1.040), (0.17, 0.70), (-0.40, 0.80), (0.27, 0.805)):
        knots.append((x, z))
    top = lambda name: (pins[name][0] + sin(pins[name][2]) * 0.146, pins[name][1] + cos(pins[name][2]) * 0.146)
    for x, z in ((0.622, 0.530), (0.115, 1.035), (0.165, 0.66)):
        p.add(ball(0.013, (x, y - 0.018, z), 8, 5), "red")
    for a, b in ((top("owner"), (0.165, 0.66)), (top("cat"), (0.165, 0.66)), (top("goose"), (0.165, 0.66)), ((0.622, 0.530), (0.165, 0.66)), (top("owner"), top("cat")), ((0.115, 1.035), top("goose"))):
        sag = Vector(((a[0] + b[0]) / 2, y - 0.024, (a[1] + b[1]) / 2 - 0.018))
        p.add(tube([(a[0], y - 0.022, a[1]), sag, (b[0], y - 0.022, b[1])], 0.0038, 4), "red")
    return [p]


CATALOG = {"hideout": {name: fitted(make) for name, make in {
    "dart_board": dart_board, "dart": dart, "dart_line": dart_line, "card_table": card_table, "card": card, "card_deck": card_deck,
    "score_board": score_board, "radio": radio, "plan_board": plan_board,
}.items()}}
