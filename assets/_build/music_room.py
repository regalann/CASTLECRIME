"""Opera'nın çalgıları ve ressamın şövalesi. Ön yüz -Y'dedir."""
from math import cos, pi, sin

from clockworks import circle, plate
from gilding import HALF, Piece, Vector, box, finish, orb, placed, ring, tube, turned, wire
from joinery import Wood

NOTE = [(0.0, 0.0), (0.010, 0.0), (0.010, 0.074), (0.040, 0.058), (0.040, 0.076), (0.010, 0.094), (0.0, 0.094)]


def smooth_outline(points, steps=3):
    """Kapalı çizgiyi yumuşatır (Catmull-Rom)."""
    out, n = [], len(points)
    for i in range(n):
        a, b, c, d = (points[(i + k) % n] for k in (-1, 0, 1, 2))
        for k in range(steps):
            t = k / steps
            out.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out


def domed(outline, depth, rise, centre, loops=(1.0, 0.93, 0.72, 0.40)):
    """Kenarı yuvarlak, ortası bombeli kapak: önü -Y'ye bakar, arkası y = 0'dadır."""
    n, verts = len(outline), [Vector((x, 0, z)) for x, z in outline]
    for k in loops:
        lift = depth + rise * (1 - k ** 2.2)
        verts += [Vector((centre[0] + (x - centre[0]) * k, -lift, centre[1] + (z - centre[1]) * k)) for x, z in outline]
    verts.append(Vector((centre[0], -depth - rise, centre[1])))
    rows = len(loops) + 1
    faces = [[r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i] for r in range(rows - 1) for i in range(n)]
    faces += [[(rows - 1) * n + i, (rows - 1) * n + (i + 1) % n, rows * n] for i in range(n)] + [list(range(n))[::-1]]
    return verts, faces


def cello():
    """Çello; f delikleri, kıvrık sapı, telleri ve yayı ile."""
    p = Wood("cello", smooth=46)
    half = [(0.0, 0.112), (0.090, 0.118), (0.180, 0.158), (0.222, 0.240), (0.212, 0.345), (0.160, 0.420), (0.128, 0.485), (0.140, 0.555), (0.172, 0.620), (0.168, 0.710), (0.120, 0.790), (0.050, 0.830)]
    body = smooth_outline([(-x, z) for x, z in half[:0:-1]][::1] + half, 2)[:-1]
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(body, body[1:] + body[:1])) < 0:
        body = body[::-1]
    grain = lambda v, t, way: 0.60 - 0.18 * min((abs(v.x) / 0.22) ** 3, 1) - 0.10 * abs(way.x) + 0.05 * sin(60 * v.x)
    p.add(placed(domed(body, 0.052, 0.022, (0, 0.45)), (0, 0, 0)), "orange", "glaze", tones=grain)
    p.add(placed(domed([(-x, z) for x, z in body][::-1], 0.040, 0.020, (0, 0.45)), (0, 0, 0), (0, 0, pi)), "wood", "glaze", lift=0.04)
    for y in (-0.050, 0.038):  # kenar fitili
        p.add(tube([(x * 1.008, y, 0.45 + (z - 0.45) * 1.006) for x, z in body + body[:1]], 0.0065, 5), "wood_dark", "matte", lift=0.06)
    for s in (1, -1):
        hole = [(s * 0.060, -0.0745, 0.545), (s * 0.052, -0.0745, 0.530), (s * 0.064, -0.0735, 0.500), (s * 0.082, -0.0705, 0.440), (s * 0.094, -0.0675, 0.385), (s * 0.106, -0.0660, 0.370), (s * 0.098, -0.0675, 0.352)]
        p.add(tube(hole, [0.007, 0.006, 0.005, 0.0055, 0.005, 0.006, 0.007], 5), "black", "matte", lift=0.0)
    p.add(box((0.118, 0.014, 0.012), (0, -0.0800, 0.432), 0.002), "wood_light", "matte", lift=0.0)  # köprü
    p.add(placed(plate([(-0.058, 0), (-0.030, 0), (-0.020, 0.018), (0.020, 0.018), (0.030, 0), (0.058, 0), (0.040, 0.036), (0, 0.044), (-0.040, 0.036)], 0.012, 0.003), (0, -0.074, 0.432), (HALF, 0, 0)), "wood_light", "matte", lift=0.10)
    p.add(plate([(-0.012, 0.128), (0.012, 0.128), (0.034, 0.300), (-0.034, 0.300)], 0.020, 0.006, (0, -0.082, 0)), "black", "glaze", lift=0.10)
    p.add(plate([(-0.032, 0.560), (0.032, 0.560), (0.022, 1.225), (-0.022, 1.225)], 0.020, 0.007, (0, -0.092, 0)), "black", "glaze", lift=0.10)
    p.add(wire([(0, -0.030, 0.780), (0, -0.060, 0.860), (0, -0.074, 1.000), (0, -0.076, 1.230)], [0.045, 0.030, 0.024, 0.021], 9, 2), "wood", "glaze", lift=0.06)
    p.add(wire([(0, -0.078, 1.210), (0, -0.070, 1.290), (0, -0.078, 1.345), (0, -0.104, 1.378), (0, -0.130, 1.352), (0, -0.116, 1.328), (0, -0.104, 1.340)], [0.024, 0.026, 0.024, 0.022, 0.018, 0.014, 0.010], 9, 2), "wood", "glaze", lift=0.0)  # kıvrık baş
    for s in (1, -1):
        p.add(turned([(0.024, 0.0), (0.024, 0.006), (0.010, 0.009), (0, 0.010)], 10, (s * 0.018, -0.106, 1.346), (0, s * HALF, 0)), "wood", "glaze", lift=0.06)
        for z in (1.250, 1.292):
            z += 0.018 * (s > 0)
            p.add(tube([(s * 0.018, -0.076, z), (s * 0.068, -0.076, z)], 0.0055, 6), "black", "glaze", lift=0.10)
            p.add(orb((0.013, 0.007, 0.017), (s * 0.080, -0.076, z), 8, 5), "black", "glaze", lift=0.10)
    for k in (-1.5, -0.5, 0.5, 1.5):
        p.add(tube([(k * 0.0090, -0.110, 1.224), (k * 0.0150, -0.1205, 0.436), (k * 0.0130, -0.106, 0.298)], 0.0014, 3), "steel", "gilt", lift=0.24)
    p.add(tube([(0, 0, 0.004), (0, 0, 0.130)], [0.006, 0.009], 7), "steel", "gilt", lift=0.10)
    p.add(orb((0.016, 0.016, 0.012), (0, 0, 0.118), 8, 5), "black", "glaze", lift=0.10)
    p.add(tube([(0.150, -0.118, 0.330), (0.052, -0.134, 1.130)], 0.0062, 6), "wood", "glaze", lift=0.0)  # yay
    p.add(tube([(0.138, -0.121, 0.332), (0.040, -0.134, 1.120)], 0.0024, 4), "white", "matte", lift=0.10)
    p.add(placed(box((0.026, 0.018, 0.060), (0, 0, 0), 0.004), (0.142, -0.121, 0.360), (0, -0.12, 0)), "black", "glaze", lift=0.10)
    p.add(placed(box((0.020, 0.012, 0.024), (0, 0, 0), 0.003), (0.047, -0.133, 1.126), (0, -0.12, 0)), "black", "glaze", lift=0.10)
    return finish([p], (0.450, 1.405, 0.229), reach=0.06)


def music_stand():
    """Nota sehpası; sayfalarda notalar, tepede kıskaçlı küçük lamba."""
    p = Piece("music_stand", smooth=44)
    for i in range(3):
        a = 2 * pi * i / 3 + HALF
        p.add(wire([(cos(a) * 0.270, sin(a) * 0.270, 0.018), (cos(a) * 0.200, sin(a) * 0.200, 0.040), (cos(a) * 0.110, sin(a) * 0.110, 0.150), (0, 0, 0.215)], [0.012, 0.012, 0.012, 0.013], 7, 2), "iron", "gilt", lift=0.06)
        p.add(orb((0.020, 0.020, 0.016), (cos(a) * 0.270, sin(a) * 0.270, 0.018), 8, 5), "gold", "gilt", lift=0.0)
    p.add(turned([(0.024, 0.170), (0.030, 0.190), (0.024, 0.230), (0.016, 0.250), (0.016, 0.660), (0.024, 0.668), (0.026, 0.690), (0.024, 0.712), (0.012, 0.720), (0.012, 1.120)], 10), "iron", "gilt", lift=0.04)
    p.add(turned([(0.0300, 0.670), (0.0320, 0.680), (0.0320, 0.700), (0.0300, 0.710)], 12), "gold", "gilt", lift=0.04)
    p.add(tube([(0.024, 0, 0.690), (0.052, 0, 0.690)], 0.007, 6), "gold", "gilt", lift=0.0)
    p.add(orb(0.013, (0.056, 0, 0.690), 8, 5), "gold", "gilt", lift=0.06)
    turn, mid = -0.35, (0, 0.020, 1.220)
    lean = lambda shape: placed(shape, mid, (turn, 0, 0))
    edge = [(-0.255, -0.165), (0.255, -0.165), (0.255, 0.110), (0.200, 0.165), (0.070, 0.182), (0, 0.172), (-0.070, 0.182), (-0.200, 0.165), (-0.255, 0.110)]
    p.add(lean(plate(edge, 0.016, 0.005, (0, 0.012, 0))), "iron", "gilt", lift=-0.04)
    p.add(lean(box((0.520, 0.062, 0.016), (0, -0.026, -0.165), 0.005)), "iron", "gilt", lift=0.06)
    p.add(lean(box((0.520, 0.008, 0.022), (0, -0.056, -0.158), 0.002)), "gold", "gilt", lift=0.0)
    lyre = [(sin(a) * 0.040, 0.130 - cos(a) * 0.030) for a in (-2.2 + 4.4 * k / 10 for k in range(11))]
    p.add(lean(tube([(x, 0.022, z) for x, z in lyre], 0.006, 5)), "gold", "gilt", lift=0.0)
    for s in (1, -1):  # açık nota defteri
        rows = [[Vector((s * x, -0.006 - 0.020 * sin(pi * min(x / 0.226, 1)) ** 0.8, z)) for x in (0.002, 0.040, 0.100, 0.170, 0.226)] for z in (-0.150, 0.146)]
        faces = [[k, k + 1, 6 + k, 5 + k] for k in range(4)]
        p.add(lean(([v for row in rows for v in row] + [v + Vector((0, 0.010, 0)) for row in rows for v in row], (faces if s > 0 else [f[::-1] for f in faces]) + [[10 + i for i in f][::-1] for f in (faces if s > 0 else [f[::-1] for f in faces])]
                    + ([[4, 14, 19, 9], [5, 6, 16, 15], [6, 7, 17, 16], [7, 8, 18, 17], [8, 9, 19, 18], [0, 10, 11, 1], [1, 11, 12, 2], [2, 12, 13, 3], [3, 13, 14, 4]] if s > 0 else [f[::-1] for f in ([4, 14, 19, 9], [5, 6, 16, 15], [6, 7, 17, 16], [7, 8, 18, 17], [8, 9, 19, 18], [0, 10, 11, 1], [1, 11, 12, 2], [2, 12, 13, 3], [3, 13, 14, 4])]))), "cream", "matte", lift=0.14)
        for j in range(3):  # dizekler ve notalar
            z = 0.090 - 0.092 * j
            for k in range(3):
                p.add(lean(tube([(s * 0.040, -0.0205, z + 0.011 * (k - 1)), (s * 0.110, -0.0278, z + 0.011 * (k - 1)), (s * 0.190, -0.0205, z + 0.011 * (k - 1))], 0.0014, 3)), "wood_dark", "matte", lift=0.0)
            for k in range(4):
                x, up = 0.060 + 0.038 * k, 0.011 * ((k * 2 + j + (s > 0)) % 3 - 1)
                y = -0.0205 - 0.0073 * (1 - abs(x - 0.112) / 0.075)
                p.add(lean(orb((0.0085, 0.0030, 0.0062), (s * x, y - 0.001, z + up), 6, 4)), "black", "matte", lift=0.0)
                p.add(lean(box((0.0026, 0.0030, 0.036), (s * x + 0.0070, y - 0.001, z + up + 0.018), 0)), "black", "matte", lift=0.0)
    p.add(lean(box((0.060, 0.014, 0.050), (0.150, -0.036, -0.130), 0.004)), "red", "matte", lift=0.0)  # ayraç kurdelesi
    return finish([p], (0.520, 1.388, 0.439), reach=0.06)


def timpani():
    """Bakır orkestra davulu; gergi vidaları, tekerlekli ayaklar, üstünde iki tokmak."""
    p = Piece("timpani", smooth=46)
    p.add(turned([(0.060, 0.160), (0.180, 0.185), (0.300, 0.270), (0.375, 0.400), (0.408, 0.560), (0.414, 0.735)], 28), "copper", "gilt", lift=0.02)
    for z, r in ((0.300, 0.332), (0.610, 0.413)):
        p.add(ring(r, 0.0090, (0, 0, z), 28, tube_sides=5), "copper", "gilt", lift=0.16)
    p.add(turned([(0.418, 0.722), (0.434, 0.728), (0.436, 0.752), (0.430, 0.792), (0.418, 0.802), (0.408, 0.796)], 28), "gold_dark", "gilt", lift=0.04)
    p.add(turned([(0.408, 0.796), (0.300, 0.7985), (0, 0.7985)], 28), "cream", "matte", tones=lambda v, t, way: 0.66 - 0.16 * ((v.x ** 2 + v.y ** 2) ** 0.5 / 0.41) ** 4 - 0.10 * (abs((v.x + 0.10) ** 2 + (v.y + 0.14) ** 2) < 0.015))
    for i in range(8):  # gergi vidaları
        a = 2 * pi * (i + 0.5) / 8
        x, y = cos(a), sin(a)
        p.add(tube([(x * 0.420, y * 0.420, 0.620), (x * 0.420, y * 0.420, 0.812)], 0.0095, 6), "steel", "gilt", lift=0.10)
        p.add(placed(box((0.040, 0.012, 0.014), (0, 0, 0), 0.004), (x * 0.4195, y * 0.4195, 0.818), (0, 0, a + HALF)), "steel", "gilt", lift=0.16)
        p.add(orb((0.017, 0.017, 0.020), (x * 0.413, y * 0.413, 0.612), 7, 5), "gold", "gilt", lift=0.0)
    for i in range(4):  # ayaklar
        a = HALF * i + pi / 4
        p.add(wire([(cos(a) * r, sin(a) * r, z) for r, z in ((0.412, 0.560), (0.402, 0.330), (0.300, 0.180), (0.340, 0.100), (0.395, 0.068))], [0.014, 0.017, 0.018, 0.017, 0.015], 7, 2), "iron", "gilt", lift=0.06)
        at, way = (cos(a) * 0.398, sin(a) * 0.398, 0.036), (HALF, 0, a)
        p.add(turned([(0.030, -0.016), (0.036, -0.012), (0.036, 0.012), (0.030, 0.016)], 12, at, way), "black", "glaze", lift=0.10)
        p.add(turned([(0.014, -0.021), (0.014, 0.021)], 8, at, way), "gold", "gilt", lift=0.0)
    p.add(turned([(0.050, 0.110), (0.064, 0.120), (0.064, 0.160), (0.050, 0.175)], 12), "iron", "gilt", lift=0.04)
    p.add(ring(0.290, 0.0110, (0, 0, 0.170), 20, tube_sides=5), "iron", "gilt", lift=0.10)
    for s in (1, -1):  # keçe başlı tokmaklar
        p.add(tube([(s * 0.050, -0.190, 0.812), (s * 0.205, 0.170, 0.826)], [0.0100, 0.0080], 7), "wood_light", "matte", lift=0.0)
        p.add(tube([(s * 0.050, -0.190, 0.812), (s * 0.078, -0.125, 0.8145)], 0.0125, 7), "black", "matte", lift=0.10)
        p.add(orb((0.042, 0.042, 0.037), (s * 0.215, 0.194, 0.837), 12, 8), "red", "matte", lift=0.04)
    return finish([p], (0.873, 0.877, 0.873), reach=0.12)


def easel():
    """Şövale: gülümseyen bir hırsızın yarım kalmış portresi, rafında boyalar ve fırçalar."""
    p = Wood("easel", smooth=38)
    for s in (1, -1):
        p.add(tube([(s * 0.410, -0.200, 0.0), (s * 0.055, 0.030, 1.810)], 0.026, 7), "wood_light", "matte", lift=-0.06)
        p.add(turned([(0.030, 0.0), (0.034, 0.010), (0.028, 0.040)], 9, (s * 0.408, -0.199, 0)), "gold_dark", "gilt", lift=0.0)
    p.add(tube([(0, 0.550, 0.0), (0, 0.060, 1.740)], 0.026, 7), "wood_light", "matte", lift=-0.12)
    p.add(turned([(0.030, 0.0), (0.034, 0.010), (0.028, 0.040)], 9, (0, 0.546, 0)), "gold_dark", "gilt", lift=0.0)
    p.add(box((0.200, 0.040, 0.060), (0, 0.030, 1.790), 0.010), "wood", "matte", lift=0.04)
    p.add(orb((0.026, 0.026, 0.026), (0, 0.008, 1.790), 9, 6), "gold", "gilt", lift=0.0)
    p.add(box((0.690, 0.030, 0.040), (0, -0.146, 0.420), 0.008), "wood", "matte", lift=0.04)
    p.add(tube([(0, -0.146, 0.420), (0, 0.430, 0.420)], 0.0100, 6), "iron", "gilt", lift=0.10)
    # Raf
    p.add(box((0.860, 0.120, 0.034), (0, -0.140, 0.800), 0.008), "wood", "matte", lift=0.04)
    p.add(box((0.866, 0.018, 0.050), (0, -0.204, 0.806), 0.006), "wood_dark", "matte", lift=0.10)
    mid, turn = (0, -0.110, 1.290), -0.13
    lean = lambda shape: placed(shape, mid, (turn, 0, 0))
    p.add(lean(box((0.760, 0.034, 0.920), (0, 0.004, 0), 0.005)), "cream", "matte", lift=0.10)
    # Boyalı resim: zemin, ay, omuz, yüz, bere, maske, yaka
    put = lambda shape, color, lift=0.0: p.add(lean(shape), color, "matte", lift=lift)
    paint = lambda points, d, y: plate(points, d, 0.002, (0, y, 0))
    rough = [(-0.325, -0.400), (0.300, -0.410), (0.335, -0.200), (0.315, 0.040), (0.335, 0.240), (0.290, 0.395), (0.060, 0.375), (-0.120, 0.410), (-0.330, 0.380), (-0.310, 0.120), (-0.335, -0.100)]
    put(paint(rough, 0.004, -0.0132), "blue_dark", 0.10)
    put(paint(circle(0.082, 16, (0.205, 0.265)), 0.004, -0.0162), "yellow", 0.14)
    for x, z, k in ((-0.235, 0.300, 0.020), (-0.265, 0.120, 0.014), (0.265, 0.075, 0.016), (0.080, 0.330, 0.013)):
        put(paint([(x + sin(pi * j / 4) * k * (1 if j % 2 == 0 else 0.4), z + cos(pi * j / 4) * k * (1 if j % 2 == 0 else 0.4)) for j in range(8)][::-1], 0.004, -0.0162), "yellow", 0.20)
    put(paint([(-0.270, -0.398), (0.262, -0.400), (0.240, -0.230), (0.130, -0.160), (-0.130, -0.160), (-0.245, -0.225)], 0.005, -0.0162), "red", 0.0)
    for k in range(3):  # çizgili kazak
        z = -0.355 + 0.066 * k
        put(paint([(-0.250 + 0.010 * k, z), (0.246 - 0.010 * k, z), (0.240 - 0.010 * k, z + 0.028), (-0.246 + 0.010 * k, z + 0.028)], 0.003, -0.0206), "cream", 0.06)
    for s in (1, -1):
        put(paint(circle(0.040, 10, (s * 0.168, 0.010)), 0.005, -0.0162), "skin", -0.06)
    put(paint(circle(0.172, 20, (0, 0.0), 1.10), 0.006, -0.0176), "skin", 0.06)
    put(paint([(-0.180, 0.082), (0.180, 0.082), (0.172, 0.160), (0.110, 0.232), (0, 0.256), (-0.110, 0.232), (-0.172, 0.160)], 0.008, -0.0200), "black", 0.10)
    put(paint([(-0.192, 0.070), (0.192, 0.070), (0.192, 0.112), (-0.192, 0.112)], 0.010, -0.0206), "black", 0.26)
    put(paint([(-0.170, -0.020), (-0.060, -0.030), (0, -0.012), (0.060, -0.030), (0.170, -0.020), (0.172, 0.052), (-0.172, 0.052)], 0.005, -0.0226), "black", 0.04)
    for s in (1, -1):
        put(paint(circle(0.030, 12, (s * 0.074, 0.014), 1.1), 0.003, -0.0268), "white", 0.16)
        put(paint(circle(0.014, 9, (s * 0.074 + 0.008, 0.012), 1.2), 0.003, -0.0290), "black", 0.0)
        put(paint(circle(0.026, 9, (s * 0.108, -0.066), 0.7), 0.003, -0.0226), "pink", 0.0)
    put(paint(circle(0.024, 10, (0, -0.044), 0.9), 0.006, -0.0226), "skin", -0.16)
    p.add(lean(tube([(sin(a) * 0.062, -0.0245, -0.075 - cos(a) * 0.034) for a in (-1.2 + 2.4 * k / 6 for k in range(7))], [0.003, 0.006, 0.007, 0.007, 0.007, 0.006, 0.003], 4)), "red_dark", "matte", lift=0.0)
    # Üstteki kıskaç, raftaki boyalar, fırçalar
    p.add(lean(box((0.110, 0.070, 0.050), (0, 0.006, 0.470), 0.010)), "wood", "matte", lift=0.04)
    for k, c in enumerate(("red", "yellow", "blue", "green")):
        x = -0.350 + 0.074 * k
        p.add(turned([(0.024, 0.0), (0.026, 0.004), (0.026, 0.038), (0.022, 0.042)], 10, (x, -0.166, 0.817)), "white", "glaze", lift=-0.06)
        p.add(turned([(0.0215, 0.0410), (0.0200, 0.0470), (0, 0.0480)], 10, (x, -0.166, 0.817)), c, "glaze", lift=0.06)
    p.add(turned([(0.030, 0.0), (0.034, 0.006), (0.036, 0.080), (0.030, 0.078), (0, 0.060)], 12, (0.330, -0.162, 0.817)), "teal", "glaze", lift=0.0)
    for k, (dx, dy, c) in enumerate(((0.020, 0.012, "red"), (-0.022, 0.006, "yellow"), (0.002, -0.018, "blue"))):
        a, b = Vector((0.330, -0.162, 0.850)), Vector((0.330 + dx * 1.9, -0.162 + dy * 1.6, 1.030))
        p.add(tube([tuple(a), tuple(b)], 0.0055, 6), "wood_light", "matte", lift=0.0)
        way = (b - a).normalized()
        p.add(tube([tuple(b), tuple(b + way * 0.020)], 0.0075, 6), "steel", "gilt", lift=0.10)
        p.add(tube([tuple(b + way * 0.018), tuple(b + way * 0.038), tuple(b + way * 0.062)], [0.0080, 0.0100, 0.0010], 6), c, "matte", lift=0.0)
    return finish([p], (0.880, 1.862, 0.809), floor=False, reach=0.10)


CATALOG = {"decor": {"cello": cello, "music_stand": music_stand, "timpani": timpani, "easel": easel}}
