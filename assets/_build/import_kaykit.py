"""KayKit (CC0) paketlerinden seçilen modelleri oyun ölçüsüne çevirip assets/ altına yazar.

Kemerli kapılar ayrıca yükseltilir: özgün açıklıktan 2,70 m boyundaki oyuncu geçemiyor.

Kullanım: python3 -I import_kaykit.py <dungeon-remastered klonu> <furniture-bits klonu>
"""
import shutil
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import colliders
import glb_tools as glb

ASSETS = Path(__file__).resolve().parent.parent
FURNITURE, TABLEWARE, PROP = 0.8, 0.5, 0.8

# (klasör, ölçek, çarpışma, modeller). "eski>yeni" yazımı adı değiştirir.
# KayKit merdivenleri alınmadı: basamakları 50 cm, oyuncu en çok 30 cm çıkabiliyor.
DUNGEON = [
    ("structure", 1.0, True, """
        wall wall_Tsplit wall_Tsplit_sloped wall_arched wall_archedwindow_gated
        wall_archedwindow_gated_scaffold wall_archedwindow_open wall_broken wall_corner
        wall_corner_gated wall_corner_scaffold wall_corner_small wall_cracked wall_crossing
        wall_doorway wall_doorway_Tsplit wall_doorway_scaffold wall_doorway_sides wall_endcap
        wall_gated wall_half wall_half_endcap wall_half_endcap_sloped wall_open_scaffold
        wall_pillar wall_scaffold wall_shelves wall_sloped wall_window_closed
        wall_window_closed_scaffold wall_window_open wall_window_open_scaffold
        floor_dirt_large floor_dirt_large_rocky floor_dirt_small_A floor_dirt_small_weeds
        floor_foundation_allsides floor_foundation_corner floor_foundation_front
        floor_tile_big_grate floor_tile_big_grate_open floor_tile_grate floor_tile_large
        floor_tile_large_rocks floor_tile_small floor_tile_small_broken_A
        floor_tile_small_broken_B floor_tile_small_corner floor_tile_small_weeds_A
        floor_wood_large floor_wood_large_dark floor_wood_small floor_wood_small_dark
        pillar pillar_decorated column barrier barrier_colum_half>barrier_column_half
        barrier_column barrier_corner barrier_half rubble_half rubble_large"""),
    ("furniture", FURNITURE, True, """
        bed_floor bed_frame chair>chair_rustic stool>stool_rustic shelf_large shelf_small shelves
        table_long table_long_broken table_long_tablecloth table_medium>table_rustic_medium
        table_medium_tablecloth table_small>table_rustic_small barrel_large barrel_small
        barrel_small_stack box_large box_small crates_stacked keg
        trunk_large_A trunk_medium_A trunk_small_A chest"""),
    ("props", PROP, False, """
        banner_red banner_blue banner_patternA_red banner_patternA_blue banner_shield_red
        banner_shield_blue banner_thin_red banner_thin_blue banner_triple_red banner_triple_blue
        sword_shield sword_shield_broken torch torch_lit torch_mounted keyring_hanging"""),
    ("props", TABLEWARE, False, """
        bottle_A_brown bottle_A_green bottle_A_labeled_green bottle_B_brown bottle_B_green
        bottle_C_brown bottle_C_green candle candle_lit candle_melted candle_thin candle_thin_lit
        candle_triple plate plate_small plate_stack plate_food_A plate_food_B key keyring"""),
    ("loot", PROP, False, "chest_gold sword_shield_gold"),
    ("loot", TABLEWARE, False, "coin coin_stack_small coin_stack_medium coin_stack_large"),
]
BITS = [
    ("furniture", FURNITURE, True, """
        armchair couch bed_double_A bed_double_B bed_single_A bed_single_B
        cabinet_medium cabinet_small chair_A_wood chair_B_wood chair_A chair_stool
        shelf_A_big shelf_A_small table_low table_medium table_medium_long table_small"""),
    ("furniture", FURNITURE, False, "rug_oval_A rug_rectangle_A rug_rectangle_stripes_A"),
    ("props", PROP, False, "pillow_A pillow_B"),
    ("props", 0.6, False, "book_set book_single"),
]


# Kapı kemeri: özgün yükseklik -> yeni yükseklik. Kemerin başladığı yer 2,85 m'ye çıkar.
ARCH_FROM, ARCH_TO = (0.0, 2.09, 2.861), (0.0, 2.85, 3.17)
HALF_OPENING = 1.12  # açıklığın pahla birlikte yarım genişliği


def raise_doorway(doc: dict, blob: bytes) -> bytes:
    data = bytearray(blob)
    for node in doc["nodes"]:
        if "mesh" not in node:
            continue
        shift = np.array(node.get("translation", [0, 0, 0]))
        leaf = node["name"].endswith("_door")
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            acc = doc["accessors"][prim["attributes"]["POSITION"]]
            pos = glb.view(doc, data, prim["attributes"]["POSITION"])
            normal = glb.view(doc, data, prim["attributes"]["NORMAL"])
            for part in glb.components(pos, glb.view(doc, data, prim["indices"]).ravel()):
                at = pos[part] + shift
                low, high = at.min(0), at.max(0)
                if high[1] - low[1] > 1.0:  # duvarın kendisi ya da kapı tahtaları
                    edge = part if leaf else part[(np.abs(at[:, 0]) < 1.45) & (at[:, 1] > 0.6) & (at[:, 1] < 3.1)
                                                  & (np.abs(at[:, 2]) < 0.26)]
                    y = pos[edge, 1]
                    slope = np.where(y > ARCH_FROM[1], np.diff(ARCH_TO)[1] / np.diff(ARCH_FROM)[1], ARCH_TO[1] / ARCH_FROM[1])
                    pos[edge, 1] = np.interp(y, ARCH_FROM, ARCH_TO)
                    turned = normal[edge] / np.stack([np.ones_like(slope), slope, np.ones_like(slope)], 1)
                    normal[edge] = turned / np.linalg.norm(turned, axis=1, keepdims=True)
                elif leaf:  # kuşaklar tahtalarla, halka elin yetişeceği yerde kalacak kadar yükselir
                    middle = (low[1] + high[1]) / 2
                    band = high[0] - low[0] > 1.5
                    pos[part, 1] += np.interp(middle, ARCH_FROM, ARCH_TO) - middle if band else 0.15
                elif high[1] > 2.0 and np.abs(at[:, 0]).min() < HALF_OPENING and np.abs(at[:, 0]).max() < 1.75:
                    side = np.sign(at[:, 0].mean())  # yeni kemere değen tuğla dışarı kayar
                    pos[part, 0] += side * (HALF_OPENING - np.abs(at[:, 0]).min())
            acc["min"], acc["max"] = pos.min(0).tolist(), pos.max(0).tolist()
    return bytes(data)


def convert(pack: Path, groups: list, texture: str) -> int:
    root = next(pack.glob("addons/*/Assets"))
    shutil.copyfile(root / "texture" / texture, ASSETS / "textures" / texture)
    count = 0
    for folder, factor, collide, names in groups:
        for entry in names.split():
            old, _, new = entry.partition(">")
            source = next(p for ext in (".gltf", ".gltf.glb", ".glb")
                          if (p := root / "gltf" / (old + ext)).exists())
            doc, blob = glb.load(source)
            blob = glb.scale(doc, blob, factor)
            name = (new or old).lower()
            glb.name_nodes(doc, name)
            if "doorway" in name:
                blob = raise_doorway(doc, blob)
            glb.share_textures(doc)
            if collide:
                blob = colliders.attach(name, doc, blob)
            glb.save(ASSETS / folder / f"{name}.glb", doc, blob)
            count += 1
    return count


if __name__ == "__main__":
    (ASSETS / "textures").mkdir(exist_ok=True)
    total = convert(Path(sys.argv[1]), DUNGEON, "dungeon_texture.png")
    total += convert(Path(sys.argv[2]), BITS, "furniturebits_texture.png")
    print(f"{total} model yazıldı")
