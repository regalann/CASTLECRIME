"""Az poligonlu parçaları birleştirip Blender ağına çeviren küçük yapı takımı.

Eksenler Blender'ınkidir: Z yukarı, modelin önü -Y. Dışa aktarınca ön +Z olur.
"""
from math import cos, pi, sin

import bpy  # bmesh ve mathutils ancak bpy yüklendikten sonra bulunur
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

# Her renk ortak dokuda bir sütundur; sütun aşağıdan yukarı hafifçe açılır.
COLORS = {
    "skin": "#e9b48c", "skin_dark": "#c98a63", "black": "#2b2a33", "charcoal": "#45434f",
    "white": "#f1ece0", "cream": "#e6d3ae", "wood": "#a65f46", "wood_dark": "#6f3f34",
    "wood_light": "#c98d5c", "stone": "#7f8c94", "stone_dark": "#56626b", "iron": "#5f6873",
    "steel": "#aab4be", "silver": "#d3dae2", "gold": "#f2b632", "gold_dark": "#c07f1c",
    "bronze": "#a8683a", "red": "#c8393f", "red_dark": "#8b2733", "blue": "#3f7fc4",
    "blue_dark": "#2c4a80", "green": "#4c9a58", "green_dark": "#2e6148", "teal": "#2ea893",
    "purple": "#7a4fa3", "pink": "#e58a97", "orange": "#e58a3a", "orange_dark": "#b8602a",
    "yellow": "#f4d35e", "glass": "#a9dbe6", "leather": "#8c5a3c", "tint": "#ffffff",
}
NAMES = list(COLORS)
CELL, HEIGHT = 16, 64


# KayKit dokusundaki renkler: (sütun, satır). Şato parçaları duvarlarla aynı görünsün diye.
KAYKIT = {
    "kk_stone": (1, 0), "kk_stone_dark": (0, 0), "kk_wood": (4, 0), "kk_wood_light": (2, 0),
    "kk_black": (3, 0), "kk_grass": (1, 2), "kk_leaf": (6, 1), "kk_earth": (7, 0), "kk_water": (6, 2), "kk_cream": (0, 3),
}


def color_uv(color: str, t: float) -> tuple[float, float]:
    """Rengin dokudaki yeri; t 0 altta (koyu), 1 üstte (açık)."""
    if color in KAYKIT:
        column, row = KAYKIT[color]
        return (column + 0.4) / 8, 1 - (row + 0.95 - 0.9 * t) / 4
    return (NAMES.index(color) + 0.5) / 32, 0.08 + 0.84 * t


def write_palette(path: str) -> None:
    from PIL import Image
    ramp = np.linspace(1.10, 0.80, HEIGHT)[:, None]
    image = np.zeros((HEIGHT, CELL * 32, 3), np.uint8)
    for i, value in enumerate(COLORS.values()):
        rgb = np.array([int(value[k:k + 2], 16) for k in (1, 3, 5)])
        if NAMES[i] == "tint":
            rgb = rgb * 0.9
        image[:, i * CELL:(i + 1) * CELL] = np.clip(rgb * ramp, 0, 255)[:, None]
    Image.fromarray(image).save(path)


# --- Geometri: her işlev (köşeler, yüzler) döndürür ---

def box(size, at=(0, 0, 0), bevel=0.02, rot=(0, 0, 0), taper=1.0):
    """taper: üst yüzün alta oranı."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = taper if v.co.z > 0 else 1.0
        v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2]))
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45),
                        segments=1, affect="EDGES", profile=0.5)
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    bm.verts.index_update()
    out = [m @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return out


def lathe(profile, sides=12, at=(0, 0, 0), rot=(0, 0, 0), squash=(1, 1), turn=0.5):
    """(yarıçap, yükseklik) listesini Z çevresinde döndürür."""
    verts, faces, rings = [], [], []
    for r, z in profile:
        if r < 1e-5:
            rings.append([len(verts)])
            verts.append(Vector((0, 0, z)))
            continue
        rings.append(list(range(len(verts), len(verts) + sides)))
        for i in range(sides):
            a = 2 * pi * (i + turn) / sides
            verts.append(Vector((cos(a) * r * squash[0], sin(a) * r * squash[1], z)))
    _skin(rings, faces, sides)
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    return [m @ v for v in verts], faces


def _skin(rings, faces, sides):
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                faces.append([a[0], b[j], b[i]])
            elif len(b) == 1:
                faces.append([a[i], a[j], b[0]])
            else:
                faces.append([a[i], a[j], b[j], b[i]])
    if len(rings[0]) > 1:
        faces.append(rings[0][::-1])
    if len(rings[-1]) > 1:
        faces.append(rings[-1][:])


def ball(radius, at=(0, 0, 0), sides=12, rings=7, rot=(0, 0, 0)):
    r = radius if isinstance(radius, (tuple, list)) else (radius,) * 3
    prof = [(sin(pi * i / rings), -cos(pi * i / rings) * r[2]) for i in range(rings + 1)]
    prof[0], prof[-1] = (0, -r[2]), (0, r[2])
    return lathe(prof, sides, at, rot, (r[0], r[1]))


def cylinder(radius, height, at=(0, 0, 0), sides=12, rot=(0, 0, 0), bevel=0.0, top=None):
    """at, tabanın ortasıdır."""
    top = radius if top is None else top
    prof = [(radius, 0), (top, height)]
    if bevel:
        prof = [(radius - bevel, 0), (radius, bevel), (top, height - bevel), (top - bevel, height)]
    return lathe(prof, sides, at, rot)


def tube(points, radii, sides=8, squash=1.0, closed=False):
    """Bir yol boyunca boru. squash: kesitin ikinci eksendeki oranı."""
    pts = [Vector(p) for p in points]
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * len(pts)
    n = len(pts)
    verts, faces, rings, side = [], [], [], None
    for i, p in enumerate(pts):
        before = pts[(i - 1) % n] if closed or i else p
        after = pts[(i + 1) % n] if closed or i < n - 1 else p
        way = (after - before).normalized()
        if side is None:
            ref = Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((0, 1, 0))
            side = way.cross(ref).normalized()
        side = (side - way * side.dot(way)).normalized()
        up = way.cross(side)
        rings.append(list(range(len(verts), len(verts) + sides)))
        for k in range(sides):
            a = 2 * pi * (k + 0.5) / sides
            verts.append(p + side * cos(a) * radii[i] + up * sin(a) * radii[i] * squash)
    if closed:
        for a, b in zip(rings, rings[1:] + rings[:1]):
            for i in range(sides):
                j = (i + 1) % sides
                faces.append([a[i], a[j], b[j], b[i]])
    else:
        _skin(rings, faces, sides)
    return verts, faces


def loft(sections):
    """Aynı sayıda köşesi olan kesitleri sırayla birleştirir; tek köşeli kesit sivri uçtur. İki uç kapalıdır."""
    verts, faces, rings = [], [], []
    for section in sections:
        rings.append(list(range(len(verts), len(verts) + len(section))))
        verts += section
    _skin(rings, faces, max(map(len, rings)))
    return verts, faces


def ring(radius, thick, at=(0, 0, 0), sides=16, rot=(0, 0, 0), tube_sides=6, squash=(1, 1)):
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    pts = [m @ Vector((cos(2 * pi * i / sides) * radius * squash[0],
                       sin(2 * pi * i / sides) * radius * squash[1], 0)) for i in range(sides)]
    return tube(pts, thick, tube_sides, closed=True)


def slab(outline, depth, at=(0, 0, 0), rot=(0, 0, 0)):
    """XZ düzleminde çizilen şekli Y yönünde kalınlaştırır (tablo, plaka, amblem)."""
    n = len(outline)
    verts = [Vector((x, -depth / 2, z)) for x, z in outline]
    verts += [Vector((x, depth / 2, z)) for x, z in outline]
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)]
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    return [m @ v for v in verts], faces


def moved(shape, at=(0, 0, 0), rot=(0, 0, 0)):
    """Hazır bir şekli başlangıç noktasında döndürür, sonra taşır."""
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    return [m @ v for v in shape[0]], shape[1]


# --- Model ---

MATERIALS = {}
CLOTH = {}  # folk.py'nin boyadıkları: malzeme -> pürüz. Kumaş ve ten mat, cila parlaktır
# Arkası görünen camların opaklığı: hayaletli şişe, içindeki seçilen vitrin camı, arkasındaki şoförün yüzü okunan araba camı
CLEAR = {"clear": 0.38, "pane": 0.20, "window": 0.12}


def material(kind: str):
    if kind in MATERIALS:
        return MATERIALS[kind]
    mat = bpy.data.materials.new(kind)
    texture = {"kaykit": "dungeon_texture", "cards": "cards", "card_face": "cards", "treasure": "treasure"}.get(kind, "palette")
    if kind.startswith("pelt_"):  # hayvanın ve insanın kendi boyası (pelt.py, folk.py)
        texture = kind
    if kind == "player_color":  # kazağın örgüsü hırsızın dokusundadır; oyuncunun rengi onunla çarpılır
        texture = next((image.name for image in bpy.data.images if image.name.startswith("pelt_")), texture)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images[texture]
    link = mat.node_tree.links.new
    link(tex.outputs["Color"], shader.inputs["Base Color"])
    rough, metal = {"metal": (0.35, 0.45), "gem": (0.12, 0.1), "clear": (0.08, 0.1), "pane": (0.05, 0.0), "window": (0.05, 0.0)}.get(kind, (0.45 if kind == "kaykit" else CLOTH.get(kind, 0.75), 0.0))
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    if kind == "glow":
        link(tex.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 1.0
    if kind == "ghost":  # hafifçe kendinden ışıklı kumaş
        link(tex.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 0.35
    if kind in CLEAR:
        shader.inputs["Alpha"].default_value = CLEAR[kind]
        mat.surface_render_method = "BLENDED"
    mat.use_backface_culling = True
    MATERIALS[kind] = mat
    return mat


def settle(bm, faces):
    """Yüzleri dışa çevirir. Köşesi sivri kapalı parçada (yastık) Blender'ın tahmini ters çıkabilir: hacmin işaretine bakılır."""
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    left = set(faces)
    while left:
        island, todo = [], [left.pop()]
        while todo:
            f = todo.pop()
            island.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g in left:
                        left.discard(g)
                        todo.append(g)
        if any(len(e.link_faces) != 2 for f in island for e in f.edges):
            continue
        middle = island[0].verts[0].co.copy()
        size = sum((f.verts[0].co - middle).dot((a.co - middle).cross(b.co - middle)) for f in island for a, b in zip(f.verts[1:], f.verts[2:]))
        room = [max(v.co[k] for f in island for v in f.verts) - min(v.co[k] for f in island for v in f.verts) for k in range(3)]
        if size / 6 < -0.06 * room[0] * room[1] * room[2]:  # içi boş ince kabuğun (gramofonun borusu) hacmi söz söylemez
            bmesh.ops.reverse_faces(bm, faces=island)


class Part:
    """Tek bir ağ nesnesi. add() ile parça eklenir, build() Blender nesnesini verir."""

    def __init__(self, name, origin=(0, 0, 0), smooth=42, parent=None, turn=0.0):
        """smooth: bu açıdan (derece) dar kenarlar yumuşak görünür. parent: bağlı olduğu hareketli parça.
        Hiçbir şekil eklenmezse Godot'da boş Node3D olur: üstüne bir şey konacak yer. turn: dikey eksende dönüşü."""
        self.name, self.origin, self.smooth, self.parent, self.turn = name, Vector(origin), smooth, parent, turn
        self.verts, self.faces, self.uvs, self.kinds, self.weights = [], [], [], [], []
        self.normals = {}  # köşe -> ağın kendi açısından daha yumuşak yön
        self.sided = set()  # yönü şeklin kendisinden gelen yüzler (ayrık taş yüzleri)
        self.mats = []
        self.twin, self.made = None, None  # twin: ağı onunla ortak olan önceki parça (dört tekerlek tek ağdır)

    def add(self, shape, color, kind="palette", weight=None, flat=False, shade=None):
        """weight: kemik adı ya da köşeyi {kemik: ağırlık} sözlüğüne çeviren işlev.
        shade: renk geçişinin (alt, üst) yüksekliği; verilmezse parçanın kendi boyu."""
        if color == "tint":
            kind = "player_color"  # Godot'da oyuncunun rengiyle boyanan malzeme
        if color in KAYKIT:
            kind = "kaykit"
        verts, faces = shape
        base = len(self.verts)
        low, high = shade or (min(v.z for v in verts), max(v.z for v in verts))
        span = max(high - low, 1e-6)
        if kind not in self.mats:
            self.mats.append(kind)
        slot = self.mats.index(kind)
        self.verts += [v - self.origin for v in verts]
        for v in verts:
            self.weights.append({weight: 1.0} if isinstance(weight, str)
                                else weight(v) if weight else {})
        for f in faces:
            self.faces.append([base + i for i in f])
            self.uvs += [color_uv(color, 0.5 if flat else min(max((verts[i].z - low) / span, 0), 1)) for i in f]
            self.kinds.append(slot)
        return self

    def add_mesh(self, verts, faces, uvs, kind, weights=None, normals=None, sided=False):
        """Hazır doku konumlarıyla gelen ağ; uvs her yüzün her köşesi için birer tanedir.
        kind: bütün yüzlerin malzemesi ya da yüz başına bir malzeme. normals: köşe başına yön. sided: yüzler doğru yöne bakıyor, bir daha hesaplanmasın."""
        if sided:
            self.sided |= set(range(len(self.faces), len(self.faces) + len(faces)))
        base = len(self.verts)
        kinds = [kind] * len(faces) if isinstance(kind, str) else kind
        self.mats += [k for k in dict.fromkeys(kinds) if k not in self.mats]
        self.verts += [Vector(v) - self.origin for v in verts]
        self.weights += weights or [{} for _ in verts]
        self.normals |= {base + i: n for i, n in enumerate(normals or [])}
        self.faces += [[base + i for i in f] for f in faces]
        self.uvs += uvs
        self.kinds += [self.mats.index(k) for k in kinds]
        return self

    def scale(self, factor):
        self.verts = [v * factor for v in self.verts]
        self.origin = self.origin * factor
        return self

    def _mesh(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", [c for uv in self.uvs for c in uv])
        for kind in self.mats:
            mesh.materials.append(material(kind))
        mesh.polygons.foreach_set("material_index", self.kinds)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        settle(bm, [f for f in bm.faces if f.index not in self.sided])
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            if len(e.link_faces) != 2 or e.calc_face_angle(0) > self.smooth * pi / 180:
                e.smooth = False
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        bm.to_mesh(mesh)
        bm.free()
        if self.normals:  # sıfır yön: Blender'ın kendi hesabı kalsın
            mesh.normals_split_custom_set([self.normals.get(l.vertex_index, (0, 0, 0)) for l in mesh.loops])
        return mesh

    def build(self, parent=None, armature=None):
        self.made = self.twin.made if self.twin else self._mesh() if self.faces else None
        obj = bpy.data.objects.new(self.name, self.made)
        obj.rotation_euler.z = self.turn
        bpy.context.scene.collection.objects.link(obj)
        if parent:
            obj.parent = parent
            obj.location = self.origin - Vector(parent.get("origin", (0, 0, 0)))
        else:
            obj.location = self.origin
        obj["origin"] = tuple(self.origin)
        if armature:
            for i, table in enumerate(self.weights):
                for bone, w in table.items():
                    if w > 0.001:
                        group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                        group.add([i], w, "REPLACE")
            obj.parent = armature
            obj.modifiers.new("Armature", "ARMATURE").object = armature
        return obj


def skeleton(name, bones):
    """bones: {ad: (baş, uç, ana kemik)}"""
    data = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, (head, tail, parent) in bones.items():
        eb = data.edit_bones.new(bone)
        eb.head, eb.tail = head, tail
        if parent:
            eb.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def chain(axis, joints, blend=0.05):
    """Eklem çevresinde yumuşak geçen ağırlık. joints: [(eksendeki konum, kemik), ...] artan."""
    def weigh(v):
        t = v[axis]
        table = {joints[0][1]: 1.0}
        for (at, bone) in joints[1:]:
            k = min(max((t - at) / (2 * blend) + 0.5, 0), 1)
            if k > 0:
                table = {b: w * (1 - k) for b, w in table.items()}
                table[bone] = table.get(bone, 0) + k
        return table
    return weigh
