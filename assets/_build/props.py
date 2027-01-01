"""Mobilya ve etkileşim eşyaları.

Her işlev Part listesi döndürür. İlk parça gövdedir; sonrakiler menteşesi kendi
başlangıç noktasında olan hareketli parçalardır (kapı, kapak).
"""
import random
from math import pi
from pathlib import Path

import numpy as np

import glb_tools as glb
from shapes import Part, Vector, ball, bmesh, box, cylinder, lathe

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
        # Altı pahlı kiriş; yandaki karenin kirişiyle uç uca gelir.
        outline = [(-0.09, 0), (-0.09, -0.142), (-0.052, -0.18), (0.052, -0.18), (0.09, -0.142), (0.09, 0)]
        verts = [Vector((-1.5 + i + x, y, z)) for y in (-2.0, 2.0) for x, z in outline]
        sides = [[k, 6 + k, 7 + k, k + 1] for k in range(5)]
        p.add((verts, sides + [[5, 4, 3, 2, 1, 0], [6, 7, 8, 9, 10, 11]]), "kk_wood_light", shade=(-0.35, 0.02))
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


# --- Etkileşim ---

CATALOG = {
    "structure": {
        "wall_crawl": wall_crawl, "wall_gap": wall_gap,
        "ceiling_wood_large": ceiling_wood_large, "floor_grass_large": floor_grass_large,
        "stairs_2m": lambda: stairs("stairs_2m", 10),
        "stairs_4m": lambda: stairs("stairs_4m", 20),
    },
}
