"""Şatolara özgü modellerin ortak ölçüleri ve küçük yardımcıları.

Boyla ilgili düzeneklerin başlangıç noktası yerdedir: uzun oyuncunun tuttuğu kol, sürgü
ve kapaklar hep HIGH yüksekliğindedir (core/castle_tuning.gd, HIGH_REACH).
"""
from math import atan2, cos, pi, sin

import numpy as np

import glb_tools as glb
from props import ASSETS
from shapes import Part, Vector, ball, cylinder

HALF = pi / 2
HIGH = 2.55


def disc(radius, thick, at, sides=20, bevel=0.0):
    """Yüzü -Y'ye bakan yuvarlak; at, arka yüzün ortasıdır."""
    return cylinder(radius, thick, at, sides, (HALF, 0, 0), bevel)


def hoop(profile, sides=16):
    """Ortası boş çember: kapalı (yarıçap, yükseklik) kesitini Z çevresinde döndürür."""
    n = len(profile)
    verts = [Vector((cos(a) * r, sin(a) * r, z)) for a in (2 * pi * k / sides for k in range(sides)) for r, z in profile]
    faces = [[n * k + i, n * j + i, n * j + (i + 1) % n, n * k + (i + 1) % n] for k in range(sides) for j in ((k + 1) % sides,) for i in range(n)]
    return verts, faces


def gear_shape(teeth, radius, tooth):
    """Dişlinin dış çizgisi."""
    out = []
    for i in range(teeth):
        a = 2 * pi * i / teeth
        step = 2 * pi / teeth
        for k, r in ((-0.29, radius), (-0.17, radius + tooth), (0.17, radius + tooth), (0.29, radius)):
            out.append((sin(a + k * step) * r, cos(a + k * step) * r))
    return out


def grip(p, at, size=1.0):
    """Uzun oyuncunun tutacağı kırmızı topuz: bütün yüksek düzeneklerde aynıdır."""
    p.add(ball(0.065 * size, at, 10, 6), "red")


def quadrant_ball(radius, at, index, count):
    """Dikey dilimlere ayrılmış kürenin tek dilimi; renkli toplar için."""
    verts, faces = ball(radius, at, count * 3, 9)
    keep = [f for f in faces if int(atan2(sum(verts[i].y for i in f), sum(verts[i].x for i in f)) % (2 * pi) // (2 * pi / count)) == index]
    used = sorted({i for f in keep for i in f})
    return [verts[i] for i in used], [[used.index(i) for i in f] for f in keep]


def kaykit_part(file, node, name, origin=(0, 0, 0)):
    """structure/ altındaki bir KayKit modelinin tek düğümünü Part olarak açar."""
    doc, blob = glb.load(ASSETS / "structure" / f"{file}.glb")
    index = next(i for i, n in enumerate(doc["nodes"]) if n["name"] == node)
    at = glb.origins(doc)[index]
    p = Part(name, origin)
    for prim in doc["meshes"][doc["nodes"][index]["mesh"]]["primitives"]:
        points = glb.view(doc, blob, prim["attributes"]["POSITION"])
        coords = glb.view(doc, blob, prim["attributes"]["TEXCOORD_0"])
        faces = glb.view(doc, blob, prim["indices"]).ravel().reshape(-1, 3)
        # Aynı yerdeki köşeler birleşir, yoksa yüzlerin dışı içi bulunamaz
        spots, same = np.unique(points.round(4), axis=0, return_inverse=True)
        same = same.ravel()
        faces = [f for f in faces.tolist() if len({same[i] for i in f}) == 3]
        verts = [(x + at[0], -(z + at[2]), y + at[1]) for x, y, z in spots]
        p.add_mesh(verts, [[int(same[i]) for i in f] for f in faces], [(coords[i][0], 1 - coords[i][1]) for f in faces for i in f], "kaykit")
    return p
