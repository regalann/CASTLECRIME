"""Hayvanların derisi: üst üste binen yuvarlak parçaları tek ve yumuşak bir yüzeyde eritir, sonra ona özel doku boyar.

Bir deri `Pelt()` ile başlar, `add()` ile kapalı parçalar eklenir, `trim()` ile erimeden kalacaklar (tüy, göz),
`onto()` hepsini boyayıp bir Part'a koyar. Boya, yüzeydeki noktayı renge çeviren bir işlevdir; çizgiler ve benekler
üçgenlerin boyuna bağlı kalmaz. Doku assets/textures/pelt_<ad>.png dosyasına yazılır.
"""
from functools import lru_cache
from math import atan2, cos, exp, pi, sin
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from shapes import COLORS, ball

TEXTURES = Path()          # build_models.py yazar
EYE_SCALE = 3.0
RAYS = [Vector((cos(a) * r, sin(a) * r, z)) for z, r in ((0.35, 0.94), (0.75, 0.66))
        for a in (2 * pi * k / 7 for k in range(7))] + [Vector((0, 0, 1))]


@lru_cache(None)
def _named(color):
    value = COLORS.get(color, color)
    return Vector([int(value[k:k + 2], 16) / 255 for k in (1, 3, 5)]).freeze()


def rgb(color):
    """Palet adı ya da "#rrggbb"."""
    return _named(color) if isinstance(color, str) else color if isinstance(color, Vector) else Vector(color)


def mix(a, b, t):
    t = min(max(t, 0.0), 1.0)
    return rgb(a) * (1 - t) + rgb(b) * t


def fade(x, a, b):
    """a'da 0, b'de 1; arası yumuşak."""
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def wave(x, y=0.0, z=0.0):
    """Çizgileri ve benek kenarlarını eğriltmek için -1..1 arası düzensizlik; hep aynı sonucu verir."""
    return (sin(x * 1.7 + 2.1 * sin(y * 1.3 + 0.7)) + sin(y * 2.3 + 1.9 * sin(z * 1.1 + 1.9)) + sin(z * 1.9 + 1.7 * sin(x * 0.9 + 3.1))) / 3


def _links(blend, tables):
    """Karışan kemiklerden en ağır dördü."""
    total = {}
    for k, table in zip(blend, tables):
        for bone, w in table.items():
            total[bone] = total.get(bone, 0.0) + k * w
    top = sorted(total.items(), key=lambda q: -q[1])[:4]
    whole = sum(w for _, w in top) or 1.0
    return {bone: w / whole for bone, w in top if w > 0.01 * whole}


def _table(weight, v):
    if weight is None:
        return {}
    return {weight: 1.0} if isinstance(weight, str) else weight(v)


def _noise(points):
    """0..1 arası değer gürültüsü."""
    cell = np.floor(points)
    f = points - cell
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(points))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                corner = cell + (dx, dy, dz)
                h = np.sin(corner @ (127.1, 311.7, 74.7)) * 43758.5453
                h -= np.floor(h)
                out += h * np.abs(1 - dx - f[:, 0]) * np.abs(1 - dy - f[:, 1]) * np.abs(1 - dz - f[:, 2])
    return out


class Pelt:
    def __init__(self, name, cell, soft=2.0, relax=6):
        """cell: eritirken kullanılan küpün boyu; bundan ince ayrıntı kaybolur. soft: kemiklerin karıştığı pay, küp sayısı."""
        self.name, self.cell, self.soft, self.relax = "pelt_" + name, cell, cell * soft, relax
        self.blobs, self.trims = [], []

    def add(self, shape, weight, chart=""):
        """chart: dokuda ayrı serilecek uzuv (bacak, kuyruk). Yandan bakınca gövdenin önünde duran parça ayrı serilmezse
        ikisinin boyası üst üste düşer."""
        self.blobs.append((shape, weight, chart))
        return self

    def trim(self, shape, weight, paint=None, plain=False):
        """Erimeden kalan parça. paint verilmezse derinin boyasını alır; plain (göz gibi) gölgesiz ve tüysüz boyanır."""
        self.trims.append((shape, weight, paint, plain))
        return self

    def _melt(self, triangles):
        """Az üçgenli ağ ve her köşesinin, ince ağdan alınan yönü."""
        verts, faces = [], []
        for (v, f), *_ in self.blobs:
            base = len(verts)
            verts += v
            faces += [[base + i for i in face] for face in f]
        mesh = bpy.data.meshes.new("melt")
        mesh.from_pydata(verts, [], faces)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("melt", mesh)
        bpy.context.scene.collection.objects.link(obj)
        remesh = obj.modifiers.new("Remesh", "REMESH")
        remesh.mode, remesh.voxel_size, remesh.adaptivity = "VOXEL", self.cell, 0.0
        relax = obj.modifiers.new("Relax", "SMOOTH")
        relax.factor, relax.iterations = 0.5, self.relax

        def baked():
            done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
            return [v.co.copy() for v in done.vertices], [list(p.vertices) for p in done.polygons], [v.normal.copy() for v in done.vertices]

        fine_verts, fine_faces, fine_normals = baked()
        shrink = obj.modifiers.new("Shrink", "DECIMATE")
        shrink.ratio = min(triangles / sum(len(f) - 2 for f in fine_faces), 1.0)
        shrink.use_symmetry, shrink.symmetry_axis = True, "X"
        verts, faces, _ = baked()
        bpy.data.objects.remove(obj)
        sides = [frozenset(f) for f in faces]
        faces = [f for f, side in zip(faces, sides) if sides.count(side) == 1]  # üst üste kapanmış ikizler
        tree = BVHTree.FromPolygons(fine_verts, fine_faces)
        normals = []
        for v in verts:
            at, _, index, _ = tree.find_nearest(v)
            near = [(1.0 / max((fine_verts[i] - at).length, 1e-6), fine_normals[i]) for i in fine_faces[index]]
            normals.append(sum((n * w for w, n in near), Vector()).normalized())
        return verts, faces, normals

    def _bones(self, verts):
        trees = [BVHTree.FromPolygons(v, [list(q) for q in f]) for (v, f), *_ in self.blobs]
        out, charts = [], []
        for v in verts:
            far = [tree.find_nearest(v)[3] for tree in trees]
            near = min(far)
            close = [(exp(-(((d - near) / self.soft) ** 2)), i) for i, d in enumerate(far) if d - near < self.soft * 2.5]
            out.append(_links([k for k, _ in close], [_table(self.blobs[i][1], v) for _, i in close]))
            charts.append(self.blobs[far.index(near)][2])
        return out, charts

    def onto(self, part, triangles, paint, size=512, shade=0.45, reach=None, grain=0.05, flow=(1.0, 0.25, 0.4), hair=0.0035):
        """paint(nokta, yön) -> renk. shade: kuytuların koyuluğu, reach: kuytunun aranacağı uzaklık (m).
        grain: tüyün belirginliği, hair: bir kılın eni, flow: kılların eksen başına sıklığı (küçük olan yöne uzar)."""
        reach = reach or self.cell * 12
        verts, faces, normals = self._melt(triangles)
        skin = len(verts), len(faces)
        weights, charts = self._bones(verts)
        paints = [(paint, False)] * len(faces)
        spread_out = list(verts)  # dokuyu açarken gözler büyütülür: halkaları keskin çıkar
        for shape, weight, own, plain in self.trims:
            base = len(verts)
            new, sides = shape
            bm = bmesh.new()
            points = [bm.verts.new(v) for v in new]
            for f in sides:
                bm.faces.new([points[i] for i in f])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.normal_update()
            bm.verts.index_update()
            verts += [v.co.copy() for v in bm.verts]
            normals += [v.normal.copy() for v in bm.verts]
            middle = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
            spread_out += [middle + (v.co - middle) * (EYE_SCALE if plain else 1.0) for v in bm.verts]
            weights += [_table(weight, v.co) for v in bm.verts]
            faces += [[base + v.index for v in f.verts] for f in bm.faces]
            paints += [(own or paint, plain)] * len(bm.faces)
            bm.free()
        hidden = self._hollows(verts[:skin[0]], faces[:skin[1]], verts[:skin[0]], normals, reach)  # açılan kanat gövdede gölge izi bırakmasın
        hidden += self._hollows(verts, faces, verts[skin[0]:], normals[skin[0]:], reach)
        uvs = _unwrap(spread_out, faces, charts + [""] * (len(verts) - len(charts)))
        self._bake(verts, faces, normals, hidden, uvs, paints, size, shade, grain, np.array(flow) / hair)
        part.add_mesh(verts, faces, [uv for face in uvs for uv in face], self.name, weights, normals)
        return self

    def _hollows(self, verts, faces, points, normals, reach):
        """Nokta başına, çevresinin ne kadarı kapalı (0-1)."""
        tree = BVHTree.FromPolygons(verts, faces)
        out = []
        for v, n in zip(points, normals):
            turn = n.to_track_quat("Z", "Y")
            hits = [tree.ray_cast(v + n * reach * 0.03, turn @ ray, reach)[3] for ray in RAYS]
            out.append(sum(1.0 - h / reach for h in hits if h is not None) / len(RAYS))
        return out

    def _bake(self, verts, faces, normals, hidden, uvs, paints, size, shade, grain, flow, ways=None):
        """ways: köşe başına (boyuna uzaklık, kesitteki yönün kosinüsü ve sinüsü); paints'te üçüncü öğesi olan boyaya verilir."""
        image = np.zeros((size, size, 3))
        full = np.zeros((size, size), bool)
        taken, clash = np.zeros((size, size), bool), 0
        table = np.array([(*v, *n, h) for v, n, h in zip(verts, normals, hidden)])
        if ways:
            table = np.hstack([table, np.array(ways)])
        for face, corners, (paint, plain, *along) in zip(faces, uvs, paints):
            for k in range(1, len(face) - 1):
                pick = (0, k, k + 1)
                p = np.array([corners[i] for i in pick]) * size - 0.5
                low = np.maximum(np.floor(p.min(0) - 1).astype(int), 0)
                high = np.minimum(np.ceil(p.max(0) + 1).astype(int), size - 1)
                gx, gy = np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))
                a, b, c = p
                area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
                if abs(area) < 1e-9:
                    continue
                u = ((b[0] - gx) * (c[1] - gy) - (b[1] - gy) * (c[0] - gx)) / area
                v = ((c[0] - gx) * (a[1] - gy) - (c[1] - gy) * (a[0] - gx)) / area
                w = 1 - u - v
                core = np.minimum(np.minimum(u, v), w) > 1e-6
                clash += (core & taken[gy, gx]).sum()
                taken[gy, gx] |= core
                slack = -0.75 * max(np.abs(b - a).max(), np.abs(c - a).max()) / abs(area)
                inside = (np.minimum(np.minimum(u, v), w) >= slack) & ~full[gy, gx]
                if not inside.any():
                    continue
                share = np.clip(np.stack([u[inside], v[inside], w[inside]], 1), 0, 1)
                share /= share.sum(1, keepdims=True)
                here = share @ table[[face[i] for i in pick]]
                color = np.array([rgb(paint(Vector(q[:3]), Vector(q[3:6]).normalized(), *([q[7], atan2(q[9], q[8])] if along else ()))) for q in here])
                strands = _noise(here[:, :3] * flow) - 0.5
                soft = _noise(here[:, :3] * flow * 0.31) - 0.5
                dark = np.clip(1 - shade * 1.6 * here[:, 6], 0.35, 1) * (0.92 + 0.08 * here[:, 5]) * (1 + grain * (1.5 * strands + soft))
                if plain:
                    dark[:] = 1.0
                image[gy[inside], gx[inside]] = color * dark[:, None]
                full[gy[inside], gx[inside]] = True
        if clash > 0.0006 * taken.sum():
            print(f"UYARI {self.name}: dokuda {clash} nokta üst üste; uzuvlara chart ver")
        for _ in range(8):  # parçaların kenarından dışarı taşır; uzaktan bakınca ek yeri görünmez
            grown, count = np.zeros_like(image), np.zeros((size, size))
            for axis, way in ((0, 1), (0, -1), (1, 1), (1, -1)):
                near = np.roll(full, way, axis)
                grown += np.roll(image, way, axis) * near[..., None]
                count += near
            edge = ~full & (count > 0)
            image[edge] = grown[edge] / count[edge][:, None]
            full |= edge
        image[~full] = image[full].mean(0)
        from PIL import Image
        picture = Image.fromarray((np.clip(image[::-1], 0, 1) * 255).astype(np.uint8))
        path = TEXTURES / f"{self.name}.png"
        picture.quantize(256, Image.Quantize.MAXCOVERAGE, kmeans=1, dither=Image.Dither.NONE).save(path, optimize=True)
        bpy.data.images.load(str(path)).name = self.name


def _unwrap(verts, faces, charts):
    """Yüz başına köşelerin dokudaki yeri. charts: köşe başına uzuv; uzuvlar birbirinden kesilip ayrı serilir."""
    points, places, cut = [], {}, []
    for face in faces:
        names = [charts[i] for i in face]
        chart = max(sorted(set(names)), key=names.count)
        for i in face:
            if (i, chart) not in places:
                places[i, chart] = len(points)
                points.append(verts[i])
        cut.append([places[i, chart] for i in face])
    mesh = bpy.data.meshes.new("unwrap")
    mesh.from_pydata(points, [], cut)
    obj = bpy.data.objects.new("unwrap", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    layer = mesh.uv_layers.active.data
    out = [[tuple(layer[i].uv) for i in p.loop_indices] for p in mesh.polygons]
    bpy.data.objects.remove(obj)
    return out


# --- Hayvanların ortak parçaları ---

def scallop(a, b, size):
    """Balık pulu gibi dizilen kısa tüylerin alt kenarı: 0 içi, 1 kenarı."""
    row = a / size
    step = b / size + (0.5 if int(row // 1) % 2 else 0.0)
    x, y = (step % 1) - 0.5, row % 1
    return fade(y + 0.9 * (0.25 - x * x) * -1 + 0.225, 0.62, 0.95)


def eyes(pelt, part, at, white, pupil, iris, look=(0, 0), weight="Head", halo=None):
    """Beyaz yuvarlak, renkli halka, gözbebeği ve parıltısı. halo: halkanın (en, boy) yarıçapı."""
    halo = halo or (pupil[0] * 1.62, pupil[2] * 1.62)
    for s in (1, -1):
        middle = Vector((s * at[0], at[1], at[2]))
        seen = Vector((s * (at[0] + look[0]), at[1], at[2] + look[1]))

        def paint(v, n, middle=middle, seen=seen):
            color = mix("#fbf8f0", "#c9c2c4", fade(v.z - middle.z, white[2] * 0.35, white[2]) * 0.6)
            far = (((v.x - seen.x) / halo[0]) ** 2 + ((v.z - seen.z) / halo[1]) ** 2) ** 0.5
            ring = mix(mix(iris, "white", 0.30 * fade(seen.z - v.z, 0.0, halo[1])), "black", 0.45 * fade(far, 0.83, 0.98))
            return mix(color, ring, 1 - fade(far, 0.98, 1.04)) if v.y < middle.y else color
        pelt.trim(ball(white, middle, 14, 9), weight, paint, plain=True)
        front = at[1] - white[1] * 0.85
        part.add(ball(pupil, (seen.x, front, seen.z), 10, 6), "black", weight=weight, flat=True)
        r = halo[0] * 0.26
        part.add(ball((r, r * 0.6, r), (seen.x + halo[0] * 0.22, front - pupil[1] * 0.80, seen.z + halo[1] * 0.28), 6, 4), "white", weight=weight, flat=True)
