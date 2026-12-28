"""Projeye özel modelleri üretir ve assets/ altına yazar. Kullanım: python build_models.py [ad ...]

Gerekenler: pip install bpy numpy pillow
"""
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import bpy

import characters
import glb_tools as glb
import props
import shapes

ASSETS = HERE.parent
COLLIDE = {"hide_spots", "furniture", "structure", "vehicles"}
NO_COLLISION = {"fire", "curtain_left", "curtain_right"}


def export(folder: str, name: str, make) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    shapes.MATERIALS.clear()
    image = bpy.data.images.load(str(ASSETS / "textures" / "palette.png"))
    image.name = "palette"
    parts = make()
    if parts:
        root = parts[0].build()
        for part in parts[1:]:
            part.build(parent=root)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "model.glb"
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True,
                                  export_animations=False, export_extras=False)
        doc, blob = glb.load(path)
    glb.share_texture(doc, "../textures/palette.png")
    if folder in COLLIDE:
        for node in doc["nodes"]:
            if "mesh" in node and node["name"] not in NO_COLLISION:
                node["name"] += "-col"
    glb.save(ASSETS / folder / f"{name}.glb", doc, blob)


def main() -> None:
    (ASSETS / "textures").mkdir(exist_ok=True)
    shapes.write_palette(str(ASSETS / "textures" / "palette.png"))
    jobs = {(folder, name): make for folder, group in props.CATALOG.items() for name, make in group.items()}
    jobs |= {("characters", name): make for name, make in characters.hats().items()}
    for make in (characters.thief, characters.owner, characters.cat, characters.cat_sleeping):
        jobs[("characters", make.__name__)] = make
    wanted = set(sys.argv[1:])
    for (folder, name), make in jobs.items():
        if not wanted or name in wanted:
            export(folder, name, make)


if __name__ == "__main__":
    main()
