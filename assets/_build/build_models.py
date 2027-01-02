"""Projeye özel modelleri üretir ve assets/ altına yazar. Kullanım: python build_models.py [ad ...]

Gerekenler: pip install bpy numpy pillow; uzaktan görünen sade hâller için far.py'ninkiler. wall_crawl ve wall_gap,
import_kaykit.py'nin yazdığı wall.glb'den kesilir.
"""
import room_things
import sea_things
import rugs
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import bpy

import alarms
import alchemy
import birds
import burglar
import castle_02_03
import castle_04_07
import castle_08_10
import cats
import cellar
import clockworks
import colliders
import contraptions
import creatures
import dragon
import entrance
import entry_items
import far
import farm
import floor_works
import furnishings
import gadgets
import gallery
import game_corner
import garden
import gargoyles
import glb_tools as glb
import hall_floors
import handy
import hangings
import heaps
import hedges
import height_gate
import heraldry
import hide_chests
import hide_crowns
import hide_pelmets
import chandeliers
import torches
import wall_shelves
import stoves
import hearths
import mascots
import flower_beds
import hideaways
import hideout
import headwear
import hoard
import ironwork
import joinery
import keepsakes
import lines
import litter
import loot
import masonry
import mill
import mirrors
import mouse
import museum
import music_room
import owners
import pegs
import pelt
import pillar_wraps
import railings
import room_doors
import doorcases
import playroom
import props
import seafaring
import shapes
import sideboard
import steps
import stonework
import strongroom
import talking_doors
import treasure
import trinkets
import trophies
import toys
import trees
import wells
import upholstery
import van
import windows
import winter

ASSETS = HERE.parent


def export(folder: str, name: str, make) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    shapes.MATERIALS.clear()
    pelt.TEXTURES = ASSETS / "textures"
    for texture in ("palette", "dungeon_texture", "cards", "treasure"):
        bpy.data.images.load(str(ASSETS / "textures" / f"{texture}.png")).name = texture
    parts = make()
    if parts:
        built = {parts[0].name: parts[0].build()}
        for part in parts[1:]:
            built[part.name] = part.build(parent=built[part.parent or parts[0].name])
    (ASSETS / folder).mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "model.glb"
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True,
                                  export_animations=False, export_extras=False)
        doc, blob = glb.load(path)
    glb.share_textures(doc)
    if name in entrance.GRAFTS:
        whole, data = glb.load(ASSETS / folder / f"{name}.glb")
        blob = glb.graft(whole, data, entrance.GRAFTS[name], doc, blob)
        doc = whole
    elif name in windows.DRESS or name in ironwork.BARRED:
        whole, data = glb.load(ASSETS / folder / f"{name}.glb")
        clear = ironwork.BARRED[name] if name in ironwork.BARRED else windows.CLEAR[windows.DRESS[name]]
        blob = glb.dress(whole, data, name, doc, blob, clear, name in ironwork.BARRED)
        doc = whole
    elif name in colliders.COLLIDERS:
        blob = colliders.attach(name, doc, blob)
    glb.save(ASSETS / folder / f"{name}.glb", doc, blob)
    if name in masonry.WALLS:
        masonry.lay(name)


def main() -> None:
    (ASSETS / "textures").mkdir(exist_ok=True)
    shapes.write_palette(str(ASSETS / "textures" / "palette.png"))
    jobs = {(folder, name): make for module in (props, hideaways, gallery, loot, hoard, castle_02_03, castle_04_07, castle_08_10, treasure, hideout, mill, game_corner, trophies, keepsakes, gadgets, playroom, entry_items, strongroom, van, mirrors, contraptions, talking_doors, height_gate, alarms, handy, furnishings, garden, farm, joinery, upholstery, cellar, clockworks, toys, alchemy, seafaring, music_room, winter, entrance, stonework, sideboard, windows, ironwork, heraldry, rugs, pegs, trinkets, hangings, litter, heaps, floor_works, hall_floors, pillar_wraps, railings, room_doors, doorcases, room_things, sea_things, museum, lines, trees, wells, hedges, steps, gargoyles, hide_crowns, hide_chests, hide_pelmets, torches, chandeliers, wall_shelves, stoves, hearths, mascots, flower_beds)
            for folder, group in module.CATALOG.items() for name, make in group.items()}
    jobs |= {("characters", name): make for name, make in headwear.hats().items()}
    for make in (burglar.thief, owners.owner, cats.cat, cats.cat_sleeping):
        jobs[("characters", make.__name__)] = make
    jobs[("characters", "cat_black")] = lambda: cats.cat(cats.TUXEDO, "cat_black")
    for castle in filter(None, owners.OUTFITS):
        jobs[("characters", f"owner_{castle}")] = lambda castle=castle: owners.owner(castle)
    jobs |= {("characters", name): make for name, make in (creatures.CATALOG | birds.CATALOG | dragon.CATALOG | mouse.CATALOG).items()}
    wanted = set(sys.argv[1:])
    made = []
    for (folder, name), make in jobs.items():
        if not wanted or name in wanted:
            export(folder, name, make)
            made.append(ASSETS / folder / f"{name}.glb")
    far.add(made)


if __name__ == "__main__":
    main()
