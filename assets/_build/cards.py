"""İskambil kâğıtlarının dokusu: assets/textures/cards.png. Kullanım: python cards.py (bpy ve pillow ister).

13 sütun (As, 2..10, Vale, Kız, Papaz) x 4 satır (maça, kupa, karo, sinek); 5. satırın ilk gözü arka yüzdür.
Resimli kâğıtlar oyunun kendi modellerinden çizilir: Vale hırsız, Kız hayvan, Papaz şato sahibi.
"""
import sys
import tempfile
from math import cos, pi, radians, sin
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import bpy
from mathutils import Euler, Vector
from PIL import Image, ImageDraw

from glyphs import SUITS, suit, writing

ASSETS = HERE.parent
WIDE, HIGH, FINE = 160, 224, 4  # bir kâğıdın pikselleri ve çizim inceliği
INK = {"spade": "#2b2a33", "heart": "#c8393f", "diamond": "#c8393f", "club": "#2b2a33"}
PAPER, GOLD, NAVY, RED = "#fbf7ec", "#d99a26", "#2c4a80", "#c8393f"
FACE = (106, 96)  # resimli kâğıtta bir yarının pikselleri
RANKS = ("A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K")
# Sayı kâğıtlarında işaretlerin yeri: (sütun -1..1, yukarıdan aşağı 0..1)
PIPS = {
    2: [(0, 0), (0, 1)], 3: [(0, 0), (0, 0.5), (0, 1)], 4: [(-1, 0), (1, 0), (-1, 1), (1, 1)],
    5: [(-1, 0), (1, 0), (0, 0.5), (-1, 1), (1, 1)], 6: [(-1, 0), (1, 0), (-1, 0.5), (1, 0.5), (-1, 1), (1, 1)],
    7: [(-1, 0), (1, 0), (0, 0.25), (-1, 0.5), (1, 0.5), (-1, 1), (1, 1)],
    8: [(-1, 0), (1, 0), (0, 0.25), (-1, 0.5), (1, 0.5), (0, 0.75), (-1, 1), (1, 1)],
    9: [(-1, 0), (1, 0), (-1, 1 / 3), (1, 1 / 3), (0, 0.5), (-1, 2 / 3), (1, 2 / 3), (-1, 1), (1, 1)],
    10: [(-1, 0), (1, 0), (0, 1 / 6), (-1, 1 / 3), (1, 1 / 3), (-1, 2 / 3), (1, 2 / 3), (0, 5 / 6), (-1, 1), (1, 1)],
}


# --- Resimli kâğıtların portreleri ---

def _bring(folder, name):
    """Modeli sahneye açar ve yeni nesnelerini döndürür."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ASSETS / folder / f"{name}.glb"))
    return [o for o in bpy.data.objects if o not in before]


def _portrait(folder, name, look, wide, tint=None, hat=None, turn=0.0, pose=None):
    """Şeffaf zeminli büst. look: bakılan yer; wide: karenin metre olarak eni; hat: (klasör, ad, yer, ölçü, eğim)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    objects = _bring(folder, name)
    if tint:
        for mat in bpy.data.materials:
            if mat.name.startswith("player_color"):
                nodes = mat.node_tree.nodes
                shader = nodes["Principled BSDF"]
                for link in list(shader.inputs["Base Color"].links):
                    mat.node_tree.links.remove(link)
                rgb = [int(tint[k:k + 2], 16) / 255 for k in (1, 3, 5)]
                shader.inputs["Base Color"].default_value = [c ** 2.2 for c in rgb] + [1]
    skeleton = next((o for o in objects if o.type == "ARMATURE"), None)
    for bone, angles in (pose or {}).items():
        part = skeleton.pose.bones[bone]
        part.rotation_mode = "XYZ"
        # Açılar modelin eksenlerindedir; kemiğin kendi eksenlerine çevrilir
        rest = part.bone.matrix_local.to_3x3()
        part.rotation_euler = (rest.inverted() @ Euler(angles).to_matrix() @ rest).to_euler()
    if hat:
        folder, name, at, size, tilt = hat
        for o in _bring(folder, name):
            if o.parent is None:
                o.location, o.scale = Vector(at), (size,) * 3
                o.rotation_mode = "XYZ"
                o.rotation_euler = tilt
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = FACE[0] * FINE, FACE[1] * FINE
    eye = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    eye.data.type, eye.data.ortho_scale = "ORTHO", wide
    eye.location = Vector(look) + Vector((sin(turn) * 6, -cos(turn) * 6, 0.9))
    eye.rotation_euler = (Vector(look) - eye.location).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 2.2, radians(8)
    sun.rotation_euler = (radians(48), 0, radians(-32) + turn)
    for o in (eye, sun):
        scene.collection.objects.link(o)
    scene.camera = eye
    scene.world = bpy.data.worlds.new("world")
    scene.world.use_nodes = True
    light = scene.world.node_tree.nodes["Background"]
    light.inputs[0].default_value, light.inputs[1].default_value = (1, 1, 1, 1), 0.65
    with tempfile.TemporaryDirectory() as tmp:
        scene.render.filepath = str(Path(tmp) / "portrait.png")
        bpy.ops.render.render(write_still=True)
        return Image.open(scene.render.filepath).convert("RGBA").copy()


ARMS = {"LeftUpperArm": (0, 1.15, 0), "RightUpperArm": (0, -1.15, 0)}  # kollar yanda


def _crown(at, size, tilt=0.0):
    return "loot", "crown", at, size, (0, tilt, 0)


def _hat(name, tilt):
    return "characters", name, (0, 0, 1.85), 1.0, (0, tilt, 0)


def _thief(tint, hat, tilt, turn):
    return lambda: _portrait("characters", "thief", (0, 0, 1.70), 1.02, tint, _hat(hat, tilt), turn, ARMS)


def _owner(name, turn, high=1.80):
    return lambda: _portrait("characters", name, (0, 0, high), 1.16, None, None, turn, ARMS)


PORTRAITS = {
    ("J", "spade"): _thief("#3f7fc4", "hat_beanie", 0.0, 0.25), ("J", "heart"): _thief("#c8393f", "hat_bowler", 0.10, -0.25),
    ("J", "diamond"): _thief("#f2b632", "hat_propeller", 0.0, 0.25), ("J", "club"): _thief("#4c9a58", "hat_top", -0.08, -0.25),
    ("Q", "spade"): lambda: _portrait("characters", "cat_black", (0, -0.30, 0.445), 0.52, None, _crown((0, -0.265, 0.505), 0.62), 0.22),
    ("Q", "heart"): lambda: _portrait("characters", "goose", (0, -0.30, 0.90), 0.52, None, _crown((0.02, -0.215, 1.005), 0.62, 0.12), 0.40),
    ("Q", "diamond"): lambda: _portrait("characters", "ghost", (0, 0, 1.52), 1.12, None, _crown((0, 0.02, 1.735), 1.15), 0.25,
                                      {"LeftUpperArm": (0, 1.0, 0), "RightUpperArm": (0, -1.0, 0)}),
    ("Q", "club"): lambda: _portrait("characters", "penguin", (0, 0, 0.665), 0.62, None, _crown((0, 0.01, 0.785), 0.90), 0.35),
    ("K", "spade"): _owner("owner", 0.25), ("K", "heart"): _owner("owner_opera_castle", -0.25),
    ("K", "diamond"): _owner("owner_dragon_castle", 0.25), ("K", "club"): _owner("owner_pirate_fort", -0.25),
}
FIELD = {"spade": ("#a9c1de", "#c9d8ea"), "heart": ("#e6a5a2", "#f2c9c6"), "diamond": ("#ecbf5c", "#f5da9b"), "club": ("#a3cba3", "#c9e0c7")}


# --- Çizim ---

def _smooth(points, closed):
    """Hafif köşeleri yuvarlar, sivri köşelere dokunmaz."""
    for _ in range(3):
        out, n = [], len(points)
        for i, here in enumerate(points):
            if not closed and i in (0, n - 1):
                out.append(here)
                continue
            before, after = points[i - 1], points[(i + 1) % n]
            a, b = Vector(here) - Vector(before), Vector(after) - Vector(here)
            if a.length < 1e-6 or b.length < 1e-6 or a.angle(b) > radians(68):
                out.append(here)
            else:
                out += [tuple(Vector(here) - a * 0.25), tuple(Vector(here) + b * 0.25)]
        points = out
    return points


class Card:
    """Tek kâğıt; ölçüler pikseldir, çizim FINE kat büyük yapılıp küçültülür. y aşağı doğrudur."""

    def __init__(self):
        self.image = Image.new("RGBA", (WIDE * FINE, HIGH * FINE), PAPER)
        self.pen = ImageDraw.Draw(self.image)

    def shape(self, outline, color):
        self.pen.polygon([(x * FINE, y * FINE) for x, y in outline], color)

    def rect(self, x0, y0, x1, y1, color, line=0.0, corner=0.0):
        at = [x0 * FINE, y0 * FINE, x1 * FINE - 1, y1 * FINE - 1]
        self.pen.rounded_rectangle(at, corner * FINE, None if line else color, color if line else None, round(line * FINE))

    def stroke(self, points, width, color, closed=False):
        path = [(x * FINE, y * FINE) for x, y in points]
        path += path[:1] if closed else []
        r = width * FINE / 2
        self.pen.line(path, color, round(2 * r), "curve")
        for x, y in path:
            self.pen.ellipse([x - r, y - r, x + r, y + r], color)

    def suit(self, kind, x, y, size, color=None, down=False):
        sign = 1 if down else -1
        for outline in suit(kind, 64):
            self.shape([(x + px * size, y + sign * py * size) for px, py in outline], color or INK[kind])

    def text(self, text, x, y, size, color, bold=0.18):
        for path, closed in writing(text, size):
            self.stroke([(x + px, y - py) for px, py in _smooth(path, closed)], size * bold, color, closed)

    def mirror(self):
        """Üst yarıyı alta ters çevirip kopyalar."""
        half = self.image.crop((0, 0, WIDE * FINE, HIGH * FINE // 2))
        self.image.paste(half.rotate(180), (0, HIGH * FINE // 2))

    def done(self):
        """Köşeleri yuvarlatıp küçültür; dışarıda kalan yerin rengi kâğıdınkidir, küçülen dokuda koyu saçak kalmaz."""
        cut = Image.new("L", self.image.size, 0)
        ImageDraw.Draw(cut).rounded_rectangle([0, 0, WIDE * FINE - 1, HIGH * FINE - 1], 10 * FINE, 255)
        small = self.image.convert("RGB").resize((WIDE, HIGH), Image.LANCZOS)
        small.putalpha(cut.resize((WIDE, HIGH), Image.LANCZOS))
        return small


def _corner(card, rank, kind):
    if rank == "10":  # iki rakam köşeye sığsın diye sıkışık
        card.text("1", 9.0, 24, 21, INK[kind], 0.19)
        card.text("0", 20.0, 24, 21, INK[kind], 0.19)
    else:
        card.text(rank, 14.5, 24, 23, INK[kind], 0.19)
    card.suit(kind, 14.5, 47, 8.5)


def number_card(rank, kind):
    card = Card()
    _corner(card, rank, kind)
    if rank == "A":
        card.mirror()
        if kind == "spade":  # maça ası çetenin kâğıdıdır
            card.suit(kind, 80, 112, 50)
            card.mask(80, 117, 47)
        else:
            card.suit(kind, 80, 112, 36)
        return card.done()
    card.mirror()
    count = int(rank)
    for column, down in PIPS[count]:
        x, y = 80 + column * 29, 44 + down * 136
        card.suit(kind, x, y, 14.5, down=down > 0.5)
    return card.done()


def _mask(card, x, y, wide, color="#2b2a33", eyes="#fbf7ec", edge=None):
    """Soyguncu maskesi; hideout.mask() ile aynı çizgi."""
    w = wide / 2
    half = [(0.0, 0.17), (0.30, 0.30), (0.72, 0.34), (1.0, 0.20), (0.94, -0.10), (0.66, -0.34), (0.34, -0.32), (0.0, -0.12)]
    outline = [(x + px * w, y - py * w) for px, py in half] + [(x - px * w, y - py * w) for px, py in half[-2:0:-1]]
    if edge:
        card.stroke(_smooth(outline, True), wide * 0.07, edge, True)
    card.shape(_smooth(outline, True), color)
    for s in (1, -1):
        card.shape([(x + s * (0.45 + cos(a) * 0.23 + sin(a) * 0.05) * w, y - (0.02 + sin(a) * 0.13) * w) for a in (2 * pi * k / 32 for k in range(32))], eyes)
        card.shape([(x + s * 0.40 * w + cos(a) * 0.075 * w, y - 0.02 * w - sin(a) * 0.10 * w) for a in (2 * pi * k / 24 for k in range(24))], color)


Card.mask = lambda self, x, y, wide: _mask(self, x, y, wide, GOLD, PAPER)


def face_card(rank, kind):
    card = Card()
    left, right, top, middle = (WIDE - FACE[0]) / 2, (WIDE + FACE[0]) / 2, HIGH / 2 - FACE[1], HIGH / 2
    card.rect(left, top, right, HIGH - top, FIELD[kind][0])
    for k in range(9):  # arkadaki ışınlar
        a = pi * (k + 0.25) / 9
        ends = [(80 + cos(t) * 200, middle - sin(t) * 200) for t in (a, a + pi / 18)]
        card.shape([(80, middle), *ends], FIELD[kind][1])
    card.rect(0, 0, left, HIGH, PAPER), card.rect(right, 0, WIDE, HIGH, PAPER), card.rect(0, 0, WIDE, top, PAPER)
    picture = PORTRAITS[rank, kind]()
    card.image.alpha_composite(picture, (round(left * FINE), round(top * FINE)))
    card.pen = ImageDraw.Draw(card.image)
    card.suit(kind, left + 14, top + 15, 10)
    _corner(card, rank, kind)
    card.mirror()
    card.pen = ImageDraw.Draw(card.image)
    card.rect(left, middle - 5, right, middle + 5, NAVY)
    for k in range(9):
        x = left + 9 + k * (FACE[0] - 18) / 8
        card.shape([(x - 5, middle), (x, middle - 3.4), (x + 5, middle), (x, middle + 3.4)], GOLD if k % 2 else RED)
    card.rect(left - 1.5, top - 1.5, right + 1.5, HIGH - top + 1.5, NAVY, 2)
    return card.done()


def back_card():
    card = Card()
    card.rect(8, 8, WIDE - 8, HIGH - 8, RED, corner=6)
    for k in range(-16, 24):  # kafes çizgileri, kesiştikleri yerde altın baklava
        for ends in (((16 * k - 4, 0), (16 * k - 4 + HIGH, HIGH)), ((16 * k + 8, 0), (16 * k + 8 - HIGH, HIGH))):
            card.stroke(ends, 1.4, "#8b2733")
    for row in range(-1, 28):
        for column in range(-1, 11):
            x, y = 10 + 16 * column + 8 * (row % 2), 14 + 8 * row
            card.shape([(x - 2.8, y), (x, y - 2.8), (x + 2.8, y), (x, y + 2.8)], GOLD)
    frame = Image.new("L", card.image.size, 255)
    ImageDraw.Draw(frame).rounded_rectangle([8 * FINE, 8 * FINE, (WIDE - 8) * FINE - 1, (HIGH - 8) * FINE - 1], 6 * FINE, 0)
    card.image.paste(PAPER, mask=frame)
    card.pen = ImageDraw.Draw(card.image)
    card.rect(12, 12, WIDE - 12, HIGH - 12, GOLD, 2, 4)
    for r, color in ((44, GOLD), (41, NAVY), (36, "#e6d3ae")):
        card.pen.ellipse([(80 - r) * FINE, (112 - r) * FINE, (80 + r) * FINE, (112 + r) * FINE], color)
    _mask(card, 80, 112, 62)
    return card.done()


def main() -> None:
    sheet = Image.new("RGBA", (WIDE * 13, HIGH * 5), (251, 247, 236, 0))
    for row, kind in enumerate(SUITS):
        for column, rank in enumerate(RANKS):
            made = face_card(rank, kind) if rank in "JQK" else number_card(rank, kind)
            sheet.paste(made, (column * WIDE, row * HIGH))
    sheet.paste(back_card(), (0, 4 * HIGH))
    sheet.save(ASSETS / "textures" / "cards.png", optimize=True)


if __name__ == "__main__":
    main()
