"""Mobilya ve etkileşim eşyaları.

Her işlev Part listesi döndürür. İlk parça gövdedir; sonrakiler menteşesi kendi
başlangıç noktasında olan hareketli parçalardır (kapı, kapak).
"""
import random
from math import cos, pi, sin
from pathlib import Path

import numpy as np

import glb_tools as glb
from shapes import Part, ball, bmesh, box, cylinder, lathe, ring, slab, tube

ASSETS = Path(__file__).resolve().parent.parent

HALF = pi / 2


def _v(x, y, z):
    from mathutils import Vector
    return Vector((x, y, z))


# --- Büyük mobilya ---

def _cut_wall(name, half, height):
    """KayKit düz duvarının ortasında, tabandan başlayan 2*half genişliğinde boşluk açar."""
    doc, blob = glb.load(ASSETS / "structure" / "wall.glb")
    node = next(i for i, n in enumerate(doc["nodes"]) if n["name"] == "wall")
    prim = doc["meshes"][doc["nodes"][node]["mesh"]]["primitives"][0]
    points = glb.view(doc, blob, prim["attributes"]["POSITION"])
    coords = glb.view(doc, blob, prim["attributes"]["TEXCOORD_0"])
    index = glb.view(doc, blob, prim["indices"]).ravel()
    keep = np.ones(len(points), bool)
    for part in glb.components(points, index):
        low, high = points[part].min(0), points[part].max(0)
        if high[1] - low[1] < 1 and low[0] < half + 0.18 and high[0] > -half - 0.18 and low[1] < height + 0.18:
            keep[part] = False  # açıklığa değen tuğlalar
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    verts = [bm.verts.new((x, -z, y)) for x, y, z in points]
    for tri in index.reshape(-1, 3):
        if keep[tri].all():
            face = bm.faces.new([verts[i] for i in tri])
            for loop, i in zip(face.loops, tri):
                loop[uv].uv = (coords[i][0], 1 - coords[i][1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    for at, normal in (((half, 0, 0), (1, 0, 0)), ((-half, 0, 0), (1, 0, 0)), ((0, 0, height), (0, 0, 1))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=normal)
    inside = [f for f in bm.faces if abs(f.calc_center_median().x) < half and f.calc_center_median().z < height]
    bmesh.ops.delete(bm, geom=inside, context="FACES")
    bm.verts.index_update()
    p = Part(name)
    p.add_mesh([v.co[:] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces],
               [tuple(loop[uv].uv) for f in bm.faces for loop in f.loops], "kaykit")
    bm.free()
    return p


def wall_crawl():
    """Ortasında 1,00 x 1,00 m emekleme deliği olan duvar."""
    p = _cut_wall("wall_crawl", 0.5, 1.0)
    for s in (1, -1):
        p.add(box((0.15, 1.07, 1.02), (s * 0.575, 0, 0.51), 0.02), "kk_wood")
    p.add(box((1.48, 1.12, 0.16), (0, 0, 1.08), 0.025), "kk_wood_light")
    for s in (1, -1):
        for y in (0.565, -0.565):
            p.add(ball((0.03, 0.015, 0.03), (s * 0.575, y, 1.08), 6, 4), "kk_black")
    return [p]


def wall_gap():
    """Ortasında 50 cm geniş, 3 m yüksek yarık olan duvar. Kenarları düzensiz taşlarla örülü."""
    half, height = 0.25, 3.0
    p = _cut_wall("wall_gap", half, height)
    for s in (1, -1):
        for i in range(10):
            wide = (0.20, 0.34, 0.26, 0.38, 0.22)[(i * 2 + (s > 0)) % 5]
            deep = 0.56 if i < 2 else 0.34 + 0.02 * (i % 2)
            p.add(box((wide, deep * 2, 0.296), (s * (half + wide / 2), 0, 0.3 * i + 0.15), 0.02),
                  "kk_stone_dark" if i < 2 else "kk_stone", shade=(-0.2, 0.62) if i < 2 else (-0.6, 3.4))
    p.add(box((1.20, 0.72, 0.24), (0, 0, height + 0.12), 0.03), "kk_stone", shade=(2.0, 3.3))
    return [p]


def ceiling_wood_large():
    """Tahtaların alt yüzü y = 0; kirişler 18 cm aşağı sarkar. 4 m'de bir kesintisiz döşenir."""
    p = Part("ceiling_wood_large")
    for i in range(8):
        p.add(box((4.0, 0.49, 0.04), (0, -1.75 + 0.5 * i, 0.02), 0), "kk_wood", shade=((-0.03, 0.07), (-0.05, 0.10), (-0.02, 0.09))[i % 3])
    p.add(box((3.99, 4.0, 0.01), (0, 0, 0.025), 0), "kk_black", flat=True)
    for i in range(4):
        p.add(box((0.18, 4.0, 0.18), (-1.5 + i, 0, -0.09), 0), "kk_wood_light", shade=(-0.35, 0.02))
    return [p]


def floor_grass_large():
    p = Part("floor_grass_large", smooth=10)
    p.add(box((4.0, 4.0, 0.12), (0, 0, -0.04), 0), "kk_grass", shade=(-0.25, 0.09))
    rng = random.Random(4)
    for _ in range(22):
        x, y = rng.uniform(-1.85, 1.85), rng.uniform(-1.85, 1.85)
        for _ in range(3):
            lean, turn = rng.uniform(0.1, 0.45), rng.uniform(0, 2 * pi)
            p.add(lathe([(0.022, 0), (0, rng.uniform(0.10, 0.17))], 3,
                        (x + rng.uniform(-0.05, 0.05), y + rng.uniform(-0.05, 0.05), 0.01), (lean, 0, turn)), "kk_grass", shade=(-0.05, 0.14))
    return [p]


def _leafy(p, center, size, seed, shade, rings=6, sides=9):
    """Yüzeyi hafifçe bozulmuş, köşeli yaprak öbeği."""
    rng = random.Random(seed)
    verts, faces = ball(size, center, sides, rings)
    middle = _v(*center)
    p.add(([middle + (v - middle) * rng.uniform(0.88, 1.10) for v in verts], faces), "kk_grass", shade=shade)


def hedge():
    """2 x 1,2 x 0,6 m budanmış çit; uçları düz, yan yana dizilir."""
    p = Part("hedge", smooth=8)
    rng = random.Random(7)
    section = [(0.28, 0.0), (0.27, 0.35), (0.28, 0.75), (0.24, 1.10), (0.08, 1.165), (-0.08, 1.165), (-0.24, 1.10), (-0.28, 0.75), (-0.27, 0.35), (-0.28, 0.0)]
    verts, faces, columns, n = [], [], 9, len(section)
    for i in range(columns):
        loose = 0 if i in (0, columns - 1) else 1
        for y, z in section:
            push = 1 + loose * rng.uniform(-0.09, 0.07)
            verts.append(_v(-1 + 2 * i / (columns - 1) + loose * rng.uniform(-0.05, 0.05), y * push, z * (1 + loose * rng.uniform(-0.03, 0.03)) if z else 0))
    for i in range(columns - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            for tri in ((a, b, b + n), (a, b + n, a + n)):
                faces.append(list(tri))
    faces += [list(range(n))[::-1], list(range((columns - 1) * n, columns * n))]
    p.add((verts, faces), "kk_grass", shade=(-0.25, 1.5))
    return [p]


def well():
    p = Part("well")
    p.add(lathe([(0.80, 0.01), (0.80, 0.70), (0.62, 0.70), (0.62, 0.10)], 14), "kk_stone")
    p.add(lathe([(0.86, 0), (0.86, 0.12), (0.80, 0.16)], 14), "kk_stone_dark")
    for i in range(14):
        a = 2 * pi * (i + 0.5) / 14
        p.add(box((0.27, 0.36, 0.14), (cos(a) * 0.72, sin(a) * 0.72, 0.76), 0.02, (0, 0, a - HALF)), "kk_stone", shade=(0.3, 0.85))
    p.add(cylinder(0.63, 0.01, (0, 0, 0.66), 14), "kk_water", flat=True)
    for s in (1, -1):
        p.add(box((0.14, 0.16, 1.95), (s * 0.81, 0, 1.17), 0.015), "kk_wood")
    p.add(cylinder(0.06, 1.75, (-0.875, 0, 1.72), 8, (0, HALF, 0)), "kk_wood_light")
    p.add(tube([(0.90, 0, 1.72), (1.02, 0, 1.72), (1.02, 0, 1.52), (1.14, 0, 1.52)], 0.022, 6), "kk_stone_dark")
    p.add(cylinder(0.014, 0.52, (0, 0, 1.20), 5), "kk_earth")
    p.add(lathe([(0.10, 0.92), (0.14, 1.18), (0.12, 1.18), (0.09, 0.95)], 10), "kk_wood")
    p.add(ring(0.128, 0.012, (0, 0, 1.12), 10), "kk_stone_dark")
    for s in (1, -1):
        for i in range(3):
            y, z = 0.17 + 0.27 * i, 2.62 - 0.21 * i
            p.add(box((2.30, 0.36, 0.05), (0, s * y, z), 0.01, (-s * 0.66, 0, 0)), ("kk_wood", "kk_wood_light")[i % 2])
    p.add(box((2.36, 0.14, 0.08), (0, 0, 2.75), 0.015), "kk_wood")
    return [p]


def tree():
    p = Part("tree", smooth=12)
    p.add(tube([(0, 0, 0), (0.02, 0, 0.35), (-0.03, 0.02, 1.3), (0.04, 0, 2.5)], [0.30, 0.20, 0.165, 0.12], 7), "kk_earth", shade=(-0.3, 3.0))
    for x, y, z, tx, ty, tz in ((0, 0, 1.55, 0.62, 0.15, 2.35), (0, 0, 1.75, -0.6, -0.2, 2.5)):
        p.add(tube([(x, y, z), (tx, ty, tz)], [0.09, 0.05], 6), "kk_earth", shade=(-0.3, 3.0))
    for i, (at, size) in enumerate((((0, 0, 3.35), (1.25, 1.2, 1.05)), ((0.85, 0.2, 2.75), (0.8, 0.8, 0.62)), ((-0.85, -0.3, 2.85), (0.85, 0.8, 0.65)),
                                    ((0.1, -0.75, 2.8), (0.75, 0.7, 0.58)), ((-0.1, 0.8, 2.9), (0.8, 0.7, 0.62)))):
        _leafy(p, at, size, i + 1, (1.9, 4.9), 7 if i == 0 else 5, 10 if i == 0 else 8)
    return [p]


def stairs(name, steps):
    """Basamak 20 cm yüksek, 30 cm derin: oyuncu gövdesinin denenmiş ölçüsü. 3 m genişlik, +Z'den -Z'ye çıkar."""
    p = Part(name)
    depth = steps * 0.30
    for i in range(steps):
        z = (i + 1) * 0.20
        y = -depth / 2 + (i + 0.5) * 0.30
        p.add(box((2.96, 0.30, z - 0.05), (0, y, (z - 0.05) / 2), 0), "stone_dark" if i % 2 else "stone", flat=True)
        p.add(box((3.0, 0.33, 0.05), (0, y - 0.015, z - 0.025), 0), "stone")
    return [p]


def stairs_rail(name, steps):
    """Merdivenin yan kenarına konan korkuluk; başlangıç noktası merdiveninkiyle aynı düzendedir."""
    p = Part(name)
    depth = steps * 0.30

    def at(i):
        return -depth / 2 + (i + 0.5) * 0.30, (i + 1) * 0.20

    for i in range(0, steps, 3):
        y, z = at(i)
        p.add(box((0.14, 0.14, 0.95), (0, y, z + 0.47), 0.02), "stone_dark")
    y0, z0 = at(0)
    y1, z1 = at(steps - 1)
    for up, r in ((0.95, 0.09), (0.45, 0.05)):
        p.add(tube([(0, y0 - 0.1, z0 + up - 0.067), (0, y1 + 0.1, z1 + up + 0.067)], r, 4), "stone")
    return [p]


def dungeon_cell_door():
    """KayKit'in 4 m'lik duvar aralığına uyar. Kapı boşluğu 1,40 x 3,05 m."""
    p = Part("dungeon_cell_door")

    def bars(part, x0, x1, z0, z1):
        n = max(round((x1 - x0) / 0.19), 1)
        for i in range(n + 1):
            part.add(cylinder(0.026, z1 - z0, (x0 + (x1 - x0) * i / n, 0, z0), 6), "iron", "metal")

    for z in (0.06, 1.5, 3.94):
        for s in (1, -1):
            p.add(box((1.25, 0.09, 0.09), (s * 1.375, 0, z), 0.01), "iron", "metal")
    p.add(box((1.50, 0.09, 0.09), (0, 0, 3.94), 0.01), "iron", "metal")
    p.add(box((1.50, 0.108, 0.10), (0, 0, 3.10), 0.01), "iron", "metal")
    for s in (1, -1):
        p.add(box((0.10, 0.10, 4.0), (s * 0.75, 0, 2.0), 0.01), "iron", "metal")
        bars(p, min(s * 0.91, s * 1.94), max(s * 0.91, s * 1.94), 0.06, 3.94)
    bars(p, -0.57, 0.57, 3.1, 3.94)
    door = Part("cell_door", (-0.69, 0, 0))
    for x in (-0.65, 0.65):
        door.add(box((0.07, 0.07, 2.98), (x, 0, 1.53), 0.01), "iron", "metal")
    for z in (0.08, 1.30, 2.98):
        door.add(box((1.36, 0.09, 0.08), (0, 0, z), 0.01), "iron", "metal")
    bars(door, -0.46, 0.46, 0.1, 2.98)
    door.add(box((0.20, 0.12, 0.26), (0.56, 0, 1.25), 0.015), "gold_dark", "metal")
    door.add(box((0.03, 0.13, 0.07), (0.56, 0, 1.23), 0), "black")
    return [p, door]


# --- Etkileşim ---

def loot_sack():
    p = Part("loot_sack")
    p.add(lathe([(0.14, 0), (0.22, 0.05), (0.25, 0.18), (0.21, 0.33), (0.10, 0.42), (0.06, 0.45), (0.11, 0.53), (0.08, 0.52), (0, 0.46)], 10), "cream")
    p.add(ring(0.07, 0.016, (0, 0, 0.45), 10), "wood_dark")
    p.add(slab([(0.045, 0.085), (0.02, 0.1), (-0.03, 0.1), (-0.05, 0.075), (-0.05, 0.045), (0.02, 0.015), (0.02, -0.01), (-0.045, -0.01), (-0.05, -0.035), (-0.03, -0.055),
                (0.03, -0.055), (0.05, -0.03), (0.05, 0.01), (-0.02, 0.045), (-0.02, 0.07), (0.045, 0.06)], 0.02, (0, -0.243, 0.18)), "green_dark")
    p.add(box((0.014, 0.02, 0.20), (0, -0.243, 0.20), 0), "green_dark")
    return [p]


CATALOG = {
    "structure": {
        "dungeon_cell_door": dungeon_cell_door, "wall_crawl": wall_crawl, "wall_gap": wall_gap,
        "ceiling_wood_large": ceiling_wood_large, "floor_grass_large": floor_grass_large,
        "hedge": hedge, "well": well, "tree": tree,
        "stairs_2m": lambda: stairs("stairs_2m", 10),
        "stairs_4m": lambda: stairs("stairs_4m", 20),
        "stairs_rail_2m": lambda: stairs_rail("stairs_rail_2m", 10),
        "stairs_rail_4m": lambda: stairs_rail("stairs_rail_4m", 20),
    },
    "props": {"loot_sack": loot_sack},
}
