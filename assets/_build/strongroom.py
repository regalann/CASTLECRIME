"""Sahibin kasası: duvardaki çelik kasa, belindeki anahtar ve kasanın içindeki külçe yığını.

Kasa hep en yüksekte durur ve aşağıdan tanınması gerekir: kapağı iri, dümeni parlaktır. Uzun oyuncunun tuttuğu her şeydeki
kırmızı topuz dümenin kollarında da vardır.
"""
from math import atan2, cos, pi, sin

from gilding import (HALF, Piece, Vector, beads, box, cabochon, cylinder, finish, joined, moulding, orb, placed, ring, slab, spiral, tube,
                     turned, wire)
from treasure import gold_bar

# Kasa: eni, boyu, derinliği ve sac kalınlığı (m). Başlangıç noktası duvarda, tabanın hizasındadır; y önü eksidir.
W, H, D, T = 0.84, 0.62, 0.44, 0.05
FLOOR = T + 0.012  # kadifenin üstü; core tarafında LevelKit.SURFACES
FRONT = 0.052      # kapağın kalınlığı


def _keyhole(p, at, size=1.0):
    x, y, z = at
    p.add(placed(turned([(0.052 * size, 0), (0.056 * size, 0.006), (0.048 * size, 0.014), (0.036 * size, 0.010)], 18), at, (HALF, 0, 0)), "gold", lift=0.05)
    p.add(placed(cylinder(0.0150 * size, 0.0050, sides=14), (x, y - 0.0085, z + 0.010 * size), (HALF, 0, 0)), "black", "matte", lift=-0.3)
    p.add(slab([(-0.0070 * size, 0.004 * size), (0.0070 * size, 0.004 * size), (0.0135 * size, -0.030 * size), (-0.0135 * size, -0.030 * size)], 0.005, (x, y - 0.011, z)), "black", "matte", lift=-0.3)


def _body():
    p = Piece("wall_safe", smooth=35)
    steel, w, h = "blue_dark", W / 2, H
    p.add(box((W - 0.030, 0.028, H - 0.030), (0, -0.020, h / 2), 0.004), steel, lift=-0.12)
    p.add(box((W, D, T), (0, -D / 2, T / 2), 0.010), steel)
    p.add(box((W, D, T), (0, -D / 2, h - T / 2), 0.010), steel)
    for s in (1, -1):
        p.add(box((T, D - 0.006, H - 0.02), (s * (w - T / 2 - 0.003), -D / 2, h / 2), 0.008), steel)  # tabandan 3 mm içeride
    # İçi: kırmızı kadife
    p.add(box((W - 2 * T, D - 0.05, 0.014), (0, -D / 2 - 0.005, T + 0.005), 0.003), "red_dark", "matte", lift=0.10)
    p.add(box((W - 2 * T, 0.012, H - 2 * T), (0, -0.034, h / 2), 0), "red_dark", "matte", lift=-0.05)
    # Ağzındaki yaldızlı çerçeve ve köşebentler
    p.add(placed(moulding(W + 0.012, H + 0.012, [(0, -0.030), (0, 0.004), (0.008, 0.010), (0.022, 0.010), (0.028, 0.002), (0.028, -0.030)]), (0, -D, -0.006)), "gold", lift=-0.02)
    for sx in (1, -1):
        for sz in (0, 1):
            p.add(box((0.090, 0.080, 0.014), (sx * (w - 0.041), -0.041, sz * h + (0.004 if sz else -0.004)), 0.004), "gold_dark")
        for k in range(4):  # yandaki perçinler
            p.add(orb((0.008, 0.014, 0.014), (sx * (w + 0.002), -0.10 - 0.085 * k, h - 0.055), 8, 5), "gold", lift=0.10)
            p.add(orb((0.008, 0.014, 0.014), (sx * (w + 0.002), -0.10 - 0.085 * k, 0.055), 8, 5), "gold", lift=0.10)
    # Duvara basan iki dirsek
    for s in (1, -1):
        x = s * 0.27
        p.add(box((0.050, 0.028, 0.185), (x, -0.014, -0.085), 0.006), "iron")
        p.add(wire([(x, -0.020, -0.165), (x, -0.120, -0.115), (x, -0.215, -0.060), (x, -0.275, -0.008)], [0.018, 0.016, 0.015, 0.018], 8, 4), "iron")
        p.add(orb(0.020, (x, -0.024, -0.168), 9, 6), "gold", lift=0.05)
        p.add(wire(spiral((x, -0.100, -0.045), -HALF, 1, 0.030, 0.007, 1.0, 9, "yz"), [0.0085, 0.007, 0.005], 6, 1), "iron")
    # Tepesindeki taç
    p.add(tube([(-0.16, -0.20, h + 0.004), (0, -0.20, h + 0.004), (0.16, -0.20, h + 0.004)], 0.011, 8), "gold")
    crown = [(-0.085, 0.0), (0.085, 0.0), (0.104, 0.078), (0.050, 0.036), (0.0, 0.100), (-0.050, 0.036), (-0.104, 0.078)]
    p.add(slab([(x, z + h + 0.006) for x, z in crown], 0.026, (0, -0.20, 0)), "gold", lift=0.04)
    p.add(joined([orb(0.0145, (x, -0.20, z + h + 0.014), 9, 6) for x, z in ((-0.106, 0.080), (0, 0.104), (0.106, 0.080))]), "gold", lift=0.14)
    cabochon(p, "ruby", 0.015, (0, -0.212, h + 0.038), (HALF, 0, 0))
    return p


def _door():
    """Menteşesi soldadır (bakana göre); açılınca kasanın soluna döner."""
    hinge = (-W / 2 + 0.030, -D - 0.006, 0)
    p = Piece("safe_door", origin=hinge, parent="wall_safe", smooth=35)
    w, low, high = W - 0.076, 0.036, H - 0.036
    tall, mid, y = high - low, (low + high) / 2, -D - 0.004
    p.add(box((w, FRONT, tall), (0, y - FRONT / 2, mid), 0.012), "steel", lift=-0.08)
    p.add(box((W - 2 * T - 0.012, 0.07, H - 2 * T - 0.012), (0, y + 0.032, mid), 0.008), "iron", lift=-0.05)  # içeri giren tıkaç
    face = y - FRONT
    p.add(placed(moulding(w - 0.050, tall - 0.050, [(0, -0.004), (0, 0.006), (0.006, 0.010), (0.014, 0.010), (0.020, 0.004), (0.020, -0.004)]), (0, face, low + 0.025)), "gold", lift=0.02)
    for sx in (1, -1):
        for sz in (1, -1):
            p.add(orb((0.014, 0.010, 0.014), (sx * (w / 2 - 0.018), face - 0.001, mid + sz * (tall / 2 - 0.018)), 9, 5), "gold", lift=0.12)
    p.add(placed(turned([(0.205, 0), (0.212, 0.010), (0.196, 0.020), (0.176, 0.014), (0.170, 0.008), (0, 0.008)], 36), (0.03, face + 0.002, mid + 0.018), (HALF, 0, 0)), "blue_dark", lift=0.02)
    p.add(placed(beads(0.194, 0.0085, 24, 0.019), (0.03, face + 0.002, mid + 0.018), (HALF, 0, 0)), "gold", lift=0.10)
    _keyhole(p, (0.285, face, mid - 0.150), 0.95)
    for z in (low + 0.095, high - 0.095):  # menteşeler
        p.add(cylinder(0.019, 0.110, (hinge[0] - 0.012, y - 0.024, z - 0.055), 10, bevel=0.005), "gold", lift=0.02)
        p.add(box((0.105, 0.010, 0.050), (hinge[0] + 0.055, face - 0.003, z), 0.004), "gold_dark", lift=0.08)
        for k in (0.035, 0.080):
            p.add(orb((0.008, 0.006, 0.008), (hinge[0] + k, face - 0.009, z), 7, 4), "gold", lift=0.14)
    return p, (0.03, face - 0.030, mid + 0.018)


def _wheel(at):
    p = Piece("safe_dial", origin=at, parent="safe_door", smooth=40)
    x, y, z = at
    p.add(placed(turned([(0.030, 0), (0.030, 0.030), (0.044, 0.036), (0.048, 0.050), (0.036, 0.062), (0.016, 0.068), (0, 0.069)], 18), (x, y + 0.030, z), (HALF, 0, 0)), "gold", lift=0.05)
    p.add(ring(0.098, 0.0105, (x, y - 0.012, z), 30, (HALF, 0, 0), 8), "gold")
    for k in range(3):
        a = HALF + 2 * pi * k / 3
        way = Vector((cos(a), 0, sin(a)))
        at_ = Vector((x, y - 0.012, z))
        p.add(tube([at_ + way * 0.030, at_ + way * 0.098, at_ + way * 0.150], [0.0125, 0.0105, 0.0120], 8), "gold", lift=0.04)
        p.add(orb(0.030, at_ + way * 0.158, 12, 8), "red", "glaze", lift=0.08)
    return p


def wall_safe():
    door, hub = _door()
    return finish([_body(), door, _wheel(hub)], reach=0.10, floor=False)


def safe_key():
    """Sahibin belindeki anahtar. Halkasından sarkarken çizilir, yere yatık kaydedilir: halkası +X, dişleri -X ucundadır."""
    p = Piece("safe_key", smooth=40)
    p.add(ring(0.050, 0.0085, (0, 0, -0.050), 22, (HALF, 0, 0), 7), "steel", lift=0.05)
    # Topuzu taç, sapı burgulu, dişleri iri
    top = -0.100
    p.add(ring(0.058, 0.0145, (0, 0, top - 0.050), 24, (HALF, 0, HALF), 8), "gold")
    for s in (1, -1):
        p.add(ring(0.034, 0.0115, (0, s * 0.062, top - 0.092), 16, (HALF, 0, HALF), 7), "gold")
    cabochon(p, "ruby", 0.022, (0.004, 0, top - 0.100), (0, HALF, 0))
    cabochon(p, "ruby", 0.022, (-0.004, 0, top - 0.100), (0, -HALF, 0))
    p.add(turned([(0.0, -0.420), (0.017, -0.417), (0.019, -0.405), (0.0165, -0.396), (0.0160, -0.268), (0.024, -0.262), (0.027, -0.250), (0.022, -0.240), (0.017, -0.234), (0.020, -0.216), (0, -0.212)], 14, (0, 0, 0)), "gold", lift=0.03)
    p.add(box((0.022, 0.070, 0.036), (0, -0.044, -0.388), 0.005), "gold", lift=0.05)
    p.add(box((0.022, 0.052, 0.024), (0, -0.036, -0.340), 0.005), "gold", lift=0.05)
    p.add(box((0.022, 0.020, 0.052), (0, -0.068, -0.372), 0.005), "gold", lift=0.05)
    # Kırmızı püskül: yatakta da uzaktan seçilir
    p.add(orb((0.017, 0.017, 0.015), (0.004, 0.046, -0.088), 10, 6), "red", "matte", lift=0.10)
    p.add(turned([(0.006, 0), (0.015, -0.012), (0.017, -0.030), (0.022, -0.105), (0.018, -0.112), (0, -0.108)], 12, (0.004, 0.050, -0.094), (0.10, 0, 0), lobes=0), "red", "matte", lift=0.04)
    p.add(placed(beads(0.0165, 0.0045, 10, -0.026), (0.004, 0.050, -0.094), (0.10, 0, 0)), "gold", lift=0.12)
    finish([p], floor=False)
    p.verts = [Vector((v.z, v.y, -v.x)) for v in p.verts]
    return [p]


def gold_stack():
    """İki elle taşınan ganimet: tahtaya iki kayışla bağlanmış altı külçe."""
    p = Piece("gold_stack", smooth=38)
    bar, size = gold_bar()[0], 1.24
    long, wide, high = 0.216 * size, 0.098 * size, 0.0645 * size
    foot = 0.030
    p.add(box((3 * wide + 0.050, long + 0.030, 0.018), (0, 0, foot - 0.009), 0.005), "wood", "matte")
    for s in (1, -1):
        p.add(box((3 * wide + 0.030, 0.036, 0.014), (0, s * 0.085, 0.007), 0.004), "wood_dark", "matte")
    rows = [(-1, 0), (0, 0), (1, 0), (-0.5, 1), (0.5, 1), (0, 2)]
    for k, (x, row) in enumerate(rows):
        p.take(bar, (x * (wide + 0.003), (0.006, -0.004, 0.003, 0.004, -0.006, 0.0)[k], foot + row * high), (0, 0, HALF + (0.03, -0.02, 0.02, -0.03, 0.02, 0.04)[k]), size)
    # Kayışlar basamakların köşelerine basar; külçenin üstü altından dardır
    side = [(1.5 * wide + 0.004, 0.012), (1.5 * wide + 0.003, foot + 0.006), (1.39 * wide + 0.004, foot + high), (0.89 * wide + 0.004, foot + 2 * high), (0.37 * wide, foot + 3 * high)]
    for y in (0.068, -0.068):
        path = [Vector((-x, y, z)) for x, z in side] + [Vector((x, y, z)) for x, z in side[::-1]]
        for a, b in zip(path, path[1:]):
            way = b - a
            p.add(placed(box((way.length + 0.005, 0.026, 0.006), (0, 0, 0.003), 0.0015), (a + b) / 2, (0, -atan2(way.z, way.x), 0)), "red", "matte", lift=0.05)
        p.add(placed(moulding(0.038, 0.038, [(0, 0), (0, 0.005), (0.006, 0.005), (0.006, 0)]), (0, y - 0.019, foot + 3 * high + 0.005), (-HALF, 0, 0)), "gold", lift=0.12)
    return finish([p], reach=0.06)


CATALOG = {"obstacles": {"wall_safe": wall_safe}, "props": {"safe_key": safe_key}, "loot": {"gold_stack": gold_stack}}
