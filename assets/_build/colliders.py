"""Her durağan modelin elle yazılmış basit çarpışması: birkaç kutu, silindir ya da dışbükey gövde.

Ölçüler Godot eksenlerinde ve model uzayındadır (Y yukarı, ön +Z, metre). Sonuç .glb içine
OMI_physics uzantısıyla yazılır; Godot bunu StaticBody3D ve CollisionShape3D olarak açar.
"""
import numpy as np

import glb_tools as glb


# --- Şekiller ---

def box(x0, x1, y0, y1, z0, z1):
    return {"kind": "box", "low": (x0, y0, z0), "high": (x1, y1, z1)}


def slab(x, z, y0, y1):
    """Ortası sıfırda olan kutu; x ve z yarım genişliktir."""
    return box(-x, x, y0, y1, -z, z)


def cylinder(radius, start, end, at=(0.0, 0.0), axis="y"):
    """axis 'y' ise at = (x, z); 'z' ise at = (x, y)."""
    return {"kind": "cylinder", "radius": radius, "start": start, "end": end, "at": at, "axis": axis}


def hull(points):
    return {"kind": "hull", "points": points}


def prism_x(profile, x0, x1):
    """(z, y) kesitini X boyunca uzatır. Kesit dışbükey olmalıdır."""
    return hull([(x, y, z) for z, y in profile for x in (x0, x1)])


def prism_z(profile, z0, z1):
    """(x, y) kesitini Z boyunca uzatır. Kesit dışbükey olmalıdır."""
    return hull([(x, y, z) for x, y in profile for z in (z0, z1)])


def rocks(min_triangles):
    """Ağın en az bu kadar üçgenli her kopuk parçası için bir dışbükey gövde."""
    return {"kind": "rocks", "min_triangles": min_triangles}


# --- KayKit duvar düzeni: 50 cm kalın gövde, altta ve üstte 1 m kalın kuşak ---

CORE, TRIM, BASE_TOP, CROWN = 0.25, 0.5, 0.5, 3.35
DOOR_HOLE = (-0.95, 0.95, 0.0, 3.02)


def _minus(rect, hole):
    """Dikdörtgenden bir boşluk çıkarır, kalanı en çok dört dikdörtgene böler."""
    x0, x1, y0, y1 = rect
    if hole is None or hole[0] >= x1 or hole[1] <= x0 or hole[2] >= y1 or hole[3] <= y0:
        return [rect]
    a, b, c, d = max(hole[0], x0), min(hole[1], x1), max(hole[2], y0), min(hole[3], y1)
    parts = [(x0, a, y0, y1), (b, x1, y0, y1), (a, b, y0, c), (a, b, d, y1)]
    return [p for p in parts if p[1] - p[0] > 1e-6 and p[3] - p[2] > 1e-6]


def wall(x0=-2.0, x1=2.0, trim=None, hole=None, z=0.0):
    """X boyunca duvar. trim: kuşakların uçları gövdeninkinden farklıysa."""
    t0, t1 = trim or (x0, x1)
    out = []
    for rect, half in (((x0, x1, 0, 4), CORE), ((t0, t1, 0, BASE_TOP), TRIM), ((t0, t1, CROWN, 4), TRIM)):
        out += [box(*r, z - half, z + half) for r in _minus(rect, hole)]
    return out


def wall_side(z0, z1, trim=None, x=0.0):
    """Z boyunca duvar."""
    turned = wall(z0, z1, trim)
    return [box(x + b["low"][2], x + b["high"][2], b["low"][1], b["high"][1], b["low"][0], b["high"][0])
            for b in turned]


def pillar():
    return [slab(0.55, 0.55, 0, 4), slab(0.75, 0.75, 0, BASE_TOP), slab(0.75, 0.75, CROWN, 4)]


def door_leaf():
    return [box(-0.98, 0.98, 0, 3.0, -0.1, 0.1)]


def table(x, z, top, under, leg, inset=0.0):
    """Üstü (under-top arası) dolu, altı boş masa. leg: ayak kalınlığı, inset: ayağın kenardan payı."""
    out = [slab(x, z, under, top)]
    for sx in (1, -1):
        for sz in (1, -1):
            a, b = sorted((sx * (x - inset), sx * (x - inset - leg)))
            c, d = sorted((sz * (z - inset), sz * (z - inset - leg)))
            out.append(box(a, b, 0, under, c, d))
    return out


def sofa(x, arm):
    return [box(-x, x, 0, 0.4, -0.6, 0.62), box(-x, x, 0.4, 0.95, -0.6, -0.36),
            box(-x, -arm, 0.4, 0.8, -0.36, 0.62), box(arm, x, 0.4, 0.8, -0.36, 0.62)]


def chair(back=(-0.3, 0.3, -0.36, -0.2)):
    x0, x1, z0, z1 = back
    return [slab(0.3, 0.3, 0, 0.4), box(x0, x1, 0.4, 1.0, z0, z1)]


def stairs(steps):
    """Basamak burunlarından geçen eğik düzlem. İlk basamağın 30 cm önünde yerden başlar."""
    half, rise = steps * 0.15, steps * 0.2
    return [prism_x([(half + 0.3, 0), (-half + 0.3, rise), (-half, rise), (-half, 0)], -1.5, 1.5)]


def stairs_rail(steps):
    front, back, rise = steps * 0.15 - 0.05, -steps * 0.15 + 0.05, steps * 0.2
    return [prism_x([(front, 0.2), (front, 1.2), (back, rise + 0.95), (back, rise)], -0.07, 0.07)]


def bookcase():
    out = [box(s * 0.765 - 0.035, s * 0.765 + 0.035, 0, 2.95, -0.21, 0.21) for s in (1, -1)]
    out += [box(-0.76, 0.76, 0, 2.95, -0.21, -0.17), slab(0.86, 0.25, 2.86, 2.95), slab(0.83, 0.23, 0, 0.10)]
    out += [box(-0.74, 0.74, z - 0.02, z + 0.02, -0.18, 0.18) for z in (0.58, 1.08, 1.58, 2.08, 2.58)]
    # Kitap sıraları
    out += [box(a, b, y, y + 0.36, -0.13, 0.13)
            for y, a, b in ((0.10, -0.70, 0.73), (0.60, -0.70, 0.18), (1.60, -0.25, 0.73), (2.10, -0.70, 0.48))]
    return out


def wardrobe():
    return [slab(0.60, 0.42, 0, 0.10), slab(0.62, 0.43, 2.16, 2.30), box(-0.55, 0.55, 0.1, 2.16, -0.39, -0.34),
            box(0.51, 0.59, 0.1, 2.16, -0.39, 0.40), box(-0.59, -0.51, 0.1, 2.16, -0.39, 0.40)]


def chest_shell():
    return [slab(0.68, 0.42, 0, 0.06), box(-0.68, 0.68, 0, 0.74, 0.36, 0.42), box(-0.68, 0.68, 0, 0.74, -0.42, -0.36),
            box(0.62, 0.68, 0, 0.74, -0.42, 0.42), box(-0.68, -0.62, 0, 0.74, -0.42, 0.42)]


def canopy_bed():
    out = [slab(0.99, 1.18, 0.64, 0.99), slab(1.06, 1.26, 2.28, 2.38), box(-0.95, 0.95, 0.75, 1.6, -1.19, -1.11)]
    for x in (0.95, -0.95):
        for z in (1.15, -1.15):
            out += [box(x - 0.08, x + 0.08, 0, 0.9, z - 0.08, z + 0.08), box(x - 0.05, x + 0.05, 0.9, 2.3, z - 0.05, z + 0.05)]
    return out


def van():
    out = [box(-0.95, 0.95, 0.12, 0.60, -2.30, 2.2), box(-1.0, 1.0, 2.18, 2.30, -2.32, 0.52),
           box(-0.95, 0.95, 0.6, 2.2, 0.37, 0.47), box(-0.99, 0.99, 0.5, 1.14, 0.41, 1.55),
           box(-0.92, 0.92, 1.12, 2.21, 0.41, 1.38), box(-0.96, 0.96, 0.5, 1.10, 1.5, 2.04),
           box(-0.90, 0.90, 0.5, 1.02, 2.0, 2.25), box(-0.98, 0.98, 0.41, 0.54, 2.05, 2.37),
           box(-1.05, 1.05, 0.31, 0.52, 1.92, 2.12), box(-1.05, 1.05, 0.31, 0.52, -2.40, -2.08)]    # tamponların uçları
    for s in (1, -1):
        out += [box(s * 0.95 - 0.06, s * 0.95 + 0.06, 0.45, 2.22, -2.30, 0.46),
                box(s * 1.12 - 0.12, s * 1.12 + 0.12, 0.61, 2.17, -2.31, -1.41),       # yana yaslanan arka kapı
                box(s * 1.08 - 0.09, s * 1.08 + 0.09, 1.29, 1.49, 1.455, 1.555)]       # yan ayna; daha geride olursa şoför kapısına varılmaz
    return out


def _floor(x, z, top):
    return [slab(x, z, -0.1, top)]


SOLID_WALL = wall()
SLOPE = [(-2, 0), (2, 0), (2, 0.3), (-0.9, 3.05), (-0.9, 4), (-2, 4)]

# Model adı -> {parça adı: şekiller}. Gövdenin adı "" ile yazılır.
COLLIDERS: dict[str, dict[str, list]] = {
    # Duvarlar
    **{name: {"": SOLID_WALL} for name in (
        "wall", "wall_cracked", "wall_scaffold", "wall_gated", "wall_archedwindow_gated",
        "wall_archedwindow_gated_scaffold", "wall_window_closed", "wall_window_closed_scaffold")},
    "wall_arched": {"": wall(hole=(-0.95, 0.95, 0.5, 2.7)) + [box(-0.95, 0.95, 0.5, 2.7, -0.05, 0.05)]},
    "wall_archedwindow_open": {"": wall(hole=(-0.95, 0.95, 1.05, 2.65))},
    "wall_window_open": {"": wall(hole=(-0.7, 0.7, 1.3, 2.6))},
    "wall_window_open_scaffold": {"": wall(hole=(-0.7, 0.7, 1.3, 2.6))},
    "wall_broken": {"": wall(hole=(-0.6, 0.8, 1.4, 2.15))},
    "wall_doorway": {"": wall(hole=DOOR_HOLE), "wall_doorway_door": door_leaf()},
    "wall_doorway_scaffold": {"": wall(hole=DOOR_HOLE), "wall_doorway_scaffold_door": door_leaf()},
    "wall_doorway_tsplit": {"": wall(-4, 4, hole=DOOR_HOLE) + wall_side(0.25, 2, (0.5, 2), 2)
                            + wall_side(0.25, 2, (0.5, 2), -2)},
    "wall_doorway_sides": {"": wall(-1.75, 1.75, (-1.5, 1.5), DOOR_HOLE) + wall_side(-2, 2, x=2) + wall_side(-2, 2, x=-2)},
    "wall_crawl": {"": wall(hole=(-0.5, 0.5, 0, 1.0)) + [slab(0.74, 0.54, 1.0, 1.16)]},
    "wall_gap": {"": wall(hole=(-0.25, 0.25, 0, 3.0))},
    **{name: {"": wall(-2, 0.25, (-2, 0.5)) + wall_side(0.25, 2, (0.5, 2))}
       for name in ("wall_corner", "wall_corner_gated", "wall_corner_scaffold")},
    "wall_corner_small": {"": wall(-1, 0.25, (-1, 0.5)) + wall_side(0.25, 1, (0.5, 1))},
    "wall_crossing": {"": wall() + wall_side(0.25, 2, (0.5, 2)) + wall_side(-2, -0.25, (-2, -0.5))},
    "wall_tsplit": {"": wall() + wall_side(0.25, 2, (0.5, 2))},
    "wall_tsplit_sloped": {"": wall() + [prism_x([(0.25, 0), (1.7, 0), (1.7, 1.6), (0.85, 2.35), (0.25, 2.35)], -0.25, 0.25),
                                         box(-0.25, 0.25, 2.3, 4, 0.25, 0.85), box(-0.5, 0.5, 0, 0.3, 0.5, 2.0)]},
    "wall_endcap": {"": wall(0, 1.0)},
    "wall_half": {"": wall(0, 2)},
    "wall_half_endcap": {"": wall(-2, -0.3, (-2, 0))},
    "wall_half_endcap_sloped": {"": [box(-2, -1.2, 0, 4, -CORE, CORE), box(-2, -0.9, CROWN, 4, -TRIM, TRIM), box(-2, 0, 0, 0.3, -TRIM, TRIM),
                                     prism_z([(-1.2, 0), (-0.3, 0), (-0.3, 1.55), (-1.2, 2.35)], -CORE, CORE)]},
    "wall_sloped": {"": [prism_z([(-2, 0), (1.9, 0), (1.9, 0.35), (-1.0, 3.05), (-2, 3.05)], -CORE, CORE),
                         box(-2, -1.1, 3.0, 4, -CORE, CORE), box(-2, -0.9, CROWN, 4, -TRIM, TRIM), box(-2, 2, 0, 0.3, -TRIM, TRIM)]},
    "wall_pillar": {"": wall() + pillar()},
    "wall_open_scaffold": {"": [box(-2, -1.75, 0, 4, -CORE, CORE), box(1.75, 2, 0, 4, -CORE, CORE), slab(2, CORE, 3.2, 4), slab(2, TRIM, CROWN, 4)]},
    "wall_shelves": {"": wall() + [box(-0.95, 0.95, y, y + 0.2, 0.25, 0.75) for y in (1.0, 2.5)]},
    "dungeon_cell_door": {"": [box(-2, -0.7, 0, 4, -0.05, 0.05), box(0.7, 2, 0, 4, -0.05, 0.05), box(-0.7, 0.7, 3.05, 4, -0.05, 0.05)],
                          "cell_door": [box(-0.68, 0.68, 0.04, 3.02, -0.04, 0.04)]},
    # Sütun ve korkuluk
    "pillar": {"": pillar()}, "pillar_decorated": {"": pillar()},
    "column": {"": [slab(0.35, 0.35, 0, 1.4)]},
    "barrier": {"": [slab(2, 0.25, 0, 1.1)]},
    "barrier_column": {"": [slab(2, 0.25, 0, 1.1), slab(0.35, 0.35, 0, 1.4)]},
    "barrier_column_half": {"": [box(0, 2, 0, 1.1, -0.25, 0.25), slab(0.35, 0.35, 0, 1.4)]},
    "barrier_corner": {"": [box(-2, 0, 0, 1.1, -0.25, 0.25), box(-0.25, 0.25, 0, 1.1, 0, 2), slab(0.35, 0.35, 0, 1.4)]},
    "barrier_half": {"": [box(0, 2, 0, 1.1, -0.25, 0.25)]},
    # Merdiven
    "stairs_2m": {"": stairs(10)}, "stairs_4m": {"": stairs(20)},
    "stairs_rail_2m": {"": stairs_rail(10)}, "stairs_rail_4m": {"": stairs_rail(20)},
    # Zemin ve tavan
    **{name: {"": _floor(2, 2, 0.05)} for name in ("floor_tile_large", "floor_wood_large", "floor_wood_large_dark")},
    **{name: {"": _floor(1, 1, 0.05)} for name in (
        "floor_tile_small", "floor_tile_small_broken_a", "floor_tile_small_broken_b", "floor_tile_small_weeds_a",
        "floor_wood_small", "floor_wood_small_dark")},
    "floor_tile_small_corner": {"": [hull([(x, y, z) for x, z in ((-1, -1), (1, -1), (1, 1)) for y in (-0.1, 0.05)])]},
    "floor_tile_large_rocks": {"": _floor(2, 2, 0.05) + [box(-1.2, 0.9, 0.05, 0.3, -0.8, 0.95)]},
    "floor_dirt_large": {"": _floor(2, 2, 0.02)}, "floor_dirt_large_rocky": {"": _floor(2, 2, 0.02)},
    "floor_dirt_small_a": {"": _floor(1, 1, 0.02)}, "floor_dirt_small_weeds": {"": _floor(1, 1, 0.02)},
    "floor_grass_large": {"": _floor(2, 2, 0.02)},
    # Izgaraların demiri 14 cm aşağıdadır
    **{name: {"": [box(*r[:2], -0.2, 0.05, *r[2:]) for r in _minus((-2, 2, -2, 2), (-1.6, 1.6, -1.6, 1.6))] + [slab(1.6, 1.6, -0.2, -0.09)]}
       for name in ("floor_tile_big_grate", "floor_tile_big_grate_open")},
    "floor_tile_grate": {"": [box(*r[:2], -0.2, 0.05, *r[2:]) for r in _minus((-2, 2, -1, 1), (-1.72, 1.72, -0.73, 0.73))] + [slab(1.72, 0.73, -0.2, -0.09)]},
    "floor_foundation_allsides": {"": [slab(1.05, 1.05, 0, 2)]},
    "floor_foundation_corner": {"": [box(-1.05, 1, 0, 2, -1, 1.05)]},
    "floor_foundation_front": {"": [box(-1, 1, 0, 2, -1, 1.05)]},
    "ceiling_wood_large": {"": [slab(2, 2, 0, 0.05)]},
    "rubble_half": {"": [rocks(24)]}, "rubble_large": {"": [rocks(35)]},
    # Avlu
    **dict.fromkeys(("hedge", "hedge_cat", "hedge_goose", "hedge_gears", "hedge_bat", "hedge_lyre", "hedge_abacus", "hedge_abacus_b", "hedge_flasks"), {"": [slab(1, 0.27, 0, 1.17)]}),
    **dict.fromkeys(("well", "well_cat", "well_goose", "well_gears", "well_bat", "well_lyre", "well_helm", "well_frost", "well_abacus", "well_flasks", "well_flames"), {"": [
        cylinder(0.80, 0, 0.72), box(-0.88, -0.74, 0.7, 2.15, -0.08, 0.08), box(0.74, 0.88, 0.7, 2.15, -0.08, 0.08), prism_x([(0.80, 2.05), (0, 2.75), (-0.80, 2.05)], -1.15, 1.15)]}),
    **dict.fromkeys(("tree", "tree_b", "tree_cat", "tree_fish", "tree_goose", "tree_apple", "tree_hourglass", "tree_clock", "tree_gnarled", "tree_blossom", "tree_palm", "tree_fir", "tree_candy", "tree_balloon", "tree_shroom", "tree_potion", "tree_ember", "tree_nest"), {"": [cylinder(0.22, 0, 2.3)]}),
    # Mobilya
    "armchair": {"": sofa(0.72, 0.48)}, "couch": {"": sofa(1.2, 0.96)},
    **dict.fromkeys(("armor_stand", "armor_stand_b"), {"": [slab(0.35, 0.28, 0, 0.12), slab(0.34, 0.17, 0.12, 1.92)]}),
    "barrel_large": {"": [cylinder(0.70, 0, 1.55)]}, "barrel_small": {"": [cylinder(0.38, 0, 0.8)]},
    "barrel_small_stack": {"": [cylinder(0.36, -0.4, 0.4, at, "z") for at in ((-0.37, 0.37), (0.37, 0.37), (0, 1.045))]},
    "keg": {"": [cylinder(0.71, -0.76, 0.78, (0, 0.92), "z"), slab(0.6, 0.37, 0, 0.35)]},
    **{name: {"": [slab(x, 1.2, 0, 0.42), box(-x - 0.04, x + 0.04, 0, 0.78, -1.2, -0.97)]}
       for name, x in (("bed_double_a", 1.2), ("bed_single_a", 0.6))},
    **{name: {"": [slab(x, 1.2, 0, 0.42), box(-x - 0.04, x + 0.04, 0, 0.78, -1.2, -0.97), box(-x - 0.04, x + 0.04, 0, 0.56, 0.97, 1.2)]}
       for name, x in (("bed_double_b", 1.2), ("bed_single_b", 0.6))},
    "bed_floor": {"": [slab(0.6, 1.2, 0, 0.18)]}, "bed_frame": {"": [slab(0.6, 1.2, 0, 0.58)]},
    **dict.fromkeys(("bookcase_tall", "bookcase_tall_b", "bookcase_tall_c"), {"": bookcase()}),
    "box_large": {"": [slab(0.6, 0.6, 0, 1.2)]}, "box_small": {"": [slab(0.4, 0.4, 0, 0.8)]},
    "crates_stacked": {"": [box(-0.87, 0.47, 0, 1.44, -0.86, 0.2), box(-0.08, 0.8, 0, 0.8, 0, 0.87)]},
    "cabinet_medium": {"": [slab(0.8, 0.4, 0, 0.8)]}, "cabinet_small": {"": [slab(0.4, 0.4, 0, 0.8)]},
    **{name: {"": chair()} for name in ("chair_a", "chair_a_wood", "chair_b_wood")},
    "chair_rustic": {"": chair((0.12, 0.3, -0.3, 0.3))},
    "chair_stool": {"": [slab(0.3, 0.3, 0, 0.4)]}, "stool_rustic": {"": [slab(0.3, 0.3, 0, 0.4)]},
    "chest": {"": [box(-0.62, 0.62, 0, 0.48, -0.46, 0.46)], "chest_lid": [box(-0.66, 0.66, 0.48, 0.98, -0.5, 0.5)]},
    "fireplace": {"": [box(-1.04, -0.6, 0, 1.23, -0.33, 0.33), box(0.6, 1.04, 0, 1.23, -0.33, 0.33), box(-0.6, 0.6, 0, 1.23, -0.33, -0.22),
                       slab(1.17, 0.39, 1.23, 1.67), slab(0.65, 0.27, 1.67, 3.99), box(-0.6, 0.6, 0, 0.06, -0.3, 0.3)]},
    **dict.fromkeys(("kitchen_counter", "kitchen_counter_b"), {"": [slab(1.0, 0.36, 0, 0.94)]}),
    "kitchen_stove": {"": [slab(0.64, 0.44, 0, 0.96), cylinder(0.12, 0.94, 2.94, (0.38, -0.24))]},
    "pedestal": {"": [slab(0.275, 0.275, 0, 0.12), slab(0.2, 0.2, 0.1, 0.92), slab(0.26, 0.26, 0.9, 1.0)]},
    **{name: {"": [box(-x, x, -0.08, 0.08, 0, 0.4)]}
       for name, x in (("shelf_a_big", 0.8), ("shelf_a_small", 0.4), ("shelf_large", 0.8), ("shelf_small", 0.4))},
    "shelves": {"": [box(-0.8, 0.8, y, y + 0.16, 0.2, 0.6) for y in (0.8, 2.0)]},
    "table_long": {"": table(0.8, 1.6, 0.8, 0.64, 0.32, 0.08)}, "table_long_tablecloth": {"": table(0.8, 1.6, 0.8, 0.64, 0.32, 0.08)},
    "table_long_broken": {"": [box(-0.92, 0, 0.6, 0.82, -1.6, 1.7), box(0, 0.46, 0.35, 0.8, -1.6, 1.55), box(-0.72, 0.72, 0, 0.6, 1.2, 1.52),
                               box(-0.72, 0.72, 0, 0.6, -1.52, -1.2), box(0.4, 0.8, 0, 0.45, -1.7, 1.7)]},
    "table_rustic_medium": {"": table(0.8, 0.8, 0.8, 0.64, 0.32, 0.08)}, "table_medium_tablecloth": {"": table(0.8, 0.8, 0.8, 0.64, 0.32, 0.08)},
    "table_rustic_small": {"": table(0.4, 0.4, 0.8, 0.64, 0.24, 0.04)},
    "table_low": {"": [slab(0.96, 0.6, 0, 0.4)]},
    "table_medium": {"": table(0.8, 0.8, 0.8, 0.48, 0.18, 0.05)}, "table_medium_long": {"": table(1.2, 0.8, 0.8, 0.48, 0.18, 0.05)},
    "table_small": {"": table(0.4, 0.4, 0.8, 0.48, 0.18, 0.04)},
    "trunk_large_a": {"": [slab(0.58, 0.48, 0, 0.76)]}, "trunk_medium_a": {"": [slab(0.36, 0.32, 0, 0.55)]},
    "trunk_small_a": {"": [slab(0.26, 0.21, 0, 0.37)]},
    # Saklanma yerleri
    "hide_wardrobe": {"": wardrobe(), "wardrobe_door_left": [box(-0.50, -0.005, 0.11, 2.14, 0.365, 0.405)],
                      "wardrobe_door_right": [box(0.005, 0.50, 0.11, 2.14, 0.365, 0.405)]},
    "hide_chest": {"": chest_shell(), "chest_lid": [slab(0.68, 0.40, 0.75, 0.96)]},
    "hide_bed": {"": canopy_bed()},
    "hide_curtain": {"": [slab(1.3, 0.04, 3.16, 3.24)]},
    # Araba
    "getaway_van": {"": van(), "van_door_left": [box(0.01, 0.895, 0.61, 2.17, -2.33, -2.27)],
                    "van_door_right": [box(-0.895, -0.01, 0.61, 2.17, -2.33, -2.27)]},
}

# On şatonun engelleri ve süsleri
GLASS_CASE = {"": COLLIDERS["pedestal"][""], "glass": [slab(0.385, 0.385, 1.0, 1.795)]}
VOICE_DOOR = {"": wall(hole=DOOR_HOLE), "voice_door_leaf": door_leaf()}


def gold_pile(radius, height):
    """Yığının üstüne tırmanılabilsin diye eğimi 40 dereceden azdır."""
    ring = [(np.cos(a), np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)]
    return [hull([(x * r, y, z * r) for r, y in ((radius, 0.0), (radius * 0.80, height * 0.22), (radius * 0.52, height * 0.60), (radius * 0.12, height)) for x, z in ring])]


COLLIDERS |= {
    "goose_coop": {
        "": [slab(1.65, 1.25, -0.03, 0.07)]
            + [box(*sorted((s * 1.55, s * 1.67)), 0.07, 2.2, -1.25, 1.25) for s in (1, -1)]
            + [box(*sorted((s * 0.56, s * 1.6)), 0.07, 2.2, 1.14, 1.26) for s in (1, -1)]
            + [box(-1.6, 1.6, 0.07, 2.2, -1.26, -1.14), box(-0.6, 0.6, 1.09, 2.2, 1.14, 1.24),
               prism_z([(-1.85, 2.1), (1.85, 2.1), (0, 3.38)], -1.42, 1.42),
               prism_x([(1.2, 0.07), (1.8, 0.0), (1.2, 0.0)], -0.52, 0.52)],
        "coop_door": [box(-0.52, 0.52, 0.06, 1.10, 1.26, 1.36)],
    },
    "floor_creaky": {"": [box(-1, 1, -0.07, 0.03, -1, 1)]},
    "bell_great": {
        "": [hull([(s * (x + a), y, t * (z + b)) for x, y, z in ((1.42, 0, 0.80), (1.12, 2.98, 0.12)) for a in (-0.11, 0.11) for b in (-0.11, 0.11)])
             for s in (1, -1) for t in (1, -1)]
            + [box(*sorted((s * 1.26, s * 1.40)), 0.67, 0.83, -0.66, 0.66) for s in (1, -1)] + [box(-1.45, 1.45, 2.98, 3.25, -0.13, 0.13)],
        "bell": [cylinder(0.80, 1.28, 1.62), cylinder(0.57, 1.62, 2.52)],
    },
    "cuckoo_clock": {"": [box(-0.70, 0.70, 1.46, 3.42, 0, 0.55)]},
    **dict.fromkeys(("fence", "fence_b", "fence_c"), {"": [box(-1, 1, 0, 1.06, -0.06, 0.10)]}),
    "hay_bale": {"": [slab(0.55, 0.31, 0, 0.55)]},
    "scarecrow": {"": [cylinder(0.24, 0, 1.9)]},
    "trough": {"": [slab(0.78, 0.28, 0, 0.48)]},
    "clockwork_box": {"": [slab(0.75, 0.42, 0, 1.43)]},
    "portrait_watcher": {"": [box(-0.74, 0.74, 0.86, 2.62, 0, 0.13)]},
    "glass_case": GLASS_CASE, "glass_case_ice": GLASS_CASE,
    "voice_door_low": VOICE_DOOR, "voice_door_high": VOICE_DOOR, "voice_door_pirate": VOICE_DOOR,
    "wall_safe": {"": [box(-0.42, 0.42, 0, 0.05, 0, 0.44), box(-0.42, 0.42, 0.57, 0.62, 0, 0.44), box(-0.37, 0.37, 0.05, 0.57, 0, 0.04)]
                      + [box(*sorted((s * 0.37, s * 0.42)), 0.05, 0.57, 0, 0.44) for s in (1, -1)]},
    "gong_stand": {"": [box(*sorted((s * 0.88, s * 1.02)), 0, 2.35, -0.10, 0.10) for s in (1, -1)] + [box(-1.1, 1.1, 2.06, 2.18, -0.06, 0.06)],
                   "gong": [cylinder(0.72, -0.07, 0.09, (0, 1.22), "z")]},
    "parrot_cage": {"": [cylinder(0.32, 0, 0.12), cylinder(0.10, 0.12, 1.2), cylinder(0.46, 1.2, 2.4)]},
    "tide_gauge": {"": [box(-0.22, 0.22, 0, 2.7, 0, 0.07)]},
    "ice_bridge": {"": [slab(1.2, 2, -0.26, 0.02)] + [box(*sorted((s * 1.04, s * 1.20)), 0.02, 0.16, -2, 2) for s in (1, -1)]},
    "ice_pillar": {"": [cylinder(0.46, 0, 3.2)]},
    "candelabra_floor": {"": [cylinder(0.18, 0, 1.5)]},
    "easel": {"": [box(-0.42, 0.42, 0, 1.75, -0.30, 0.22)]},
    "cello": {"": [box(-0.20, 0.20, 0.1, 1.40, -0.09, 0.13)]},
    "music_stand": {"": [cylinder(0.05, 0, 1.0), box(-0.26, 0.26, 1.0, 1.4, -0.10, 0.10)]},
    "timpani": {"": [cylinder(0.44, 0, 0.80)]},
    "rowboat": {"": [hull([(x, y, z) for z, half, top in ((1.55, 0.05, 0.78), (0.9, 0.5, 0.60), (-1.45, 0.45, 0.60)) for x in (-half, half) for y in (0.04, top)])]},
    "cannon": {"": [box(-0.40, 0.40, 0, 0.62, -0.62, 0.56), cylinder(0.19, -0.55, 0.88, (0, 0.63), "z")]},
    "cannonballs": {"": [prism_x([(-0.31, 0), (0.31, 0), (0.12, 0.50), (-0.12, 0.50)], -0.24, 0.24)]},
    "anchor": {"": [box(-0.62, 0.62, 0, 0.72, -0.08, 0.10), box(-0.10, 0.10, 0.72, 1.72, -0.08, 0.10)]},
    "floor_ice_large": {"": [slab(2, 2, -0.10, 0.02)]},
    "snowman": {"": [cylinder(0.44, 0, 0.78), cylinder(0.32, 0.78, 1.7)]},
    "snow_pile": {"": [hull([(x, y, z) for x, z in ((-1.0, 0.1), (-0.5, 0.55), (0.5, 0.55), (1.0, -0.2), (0.4, -0.65), (-0.5, -0.6)) for y in (0, 0.06)]
                            + [(x, 0.40, z) for x in (-0.25, 0.25) for z in (-0.2, 0.2)])]},
    "music_box": {"": [slab(0.85, 0.55, 0, 1.45), box(-0.75, 0.75, 1.45, 2.55, -0.50, -0.34), box(0.81, 1.15, 0, 2.30, -0.12, 0.12)]},
    "height_gate": {
        "": wall(hole=DOOR_HOLE),
        "gate_right": [box(0.0, 0.92, 0.02, 2.98, -0.05, 0.05)], "gate_left": [box(-0.92, 0.0, 0.02, 2.98, -0.05, 0.05)],
    },
    "vent_lever": {"": [box(-0.63, 0.63, 0.30, 1.60, 0, 0.27), box(-0.56, -0.18, 1.60, 3.60, 0, 0.30), box(0.30, 0.50, 1.55, 2.64, 0, 0.20), box(-0.15, 0.15, 1.60, 2.64, 0, 0.19)]},
    "floor_gold_large": {"": [slab(2, 2, -0.09, 0.03)]},
    "height_ruler": {"": [box(-0.18, 0.18, 0, 2.7, 0, 0.04)]},
    "toy_block_star": {"": [slab(0.30, 0.30, 0, 0.60)]}, "toy_block_crown": {"": [slab(0.30, 0.30, 0, 0.60)]},
    "toy_block_heart": {"": [slab(0.30, 0.30, 0, 0.60)]},
    "toy_ball": {"": [cylinder(0.33, 0, 0.68)]},
    "toy_train": {"": [box(-0.26, 0.26, 0, 0.70, 0.42, 1.36)] + [box(-0.26, 0.26, 0, 0.49, z - 0.37, z + 0.37) for z in (-0.05, -0.95)]},
    "rocking_horse": {"": [box(-0.26, 0.26, 0, 0.98, -0.65, 0.55), box(-0.13, 0.13, 0.98, 1.45, 0.30, 0.80)]},
    "cauldron": {"": [cylinder(0.64, 0, 1.03)]},
    "dragon_arch": {"": [box(*sorted((s * 1.10, s * 1.66)), 0, 3.12, -0.35, 0.35) for s in (1, -1)] + [box(-1.65, 1.65, 3.12, 3.98, -0.30, 0.45)]},
    "gold_pile_small": {"": gold_pile(0.75, 0.40)}, "gold_pile_large": {"": gold_pile(2.0, 1.15)},
}


def posts(x, z, half, low, high):
    """Dört köşedeki direkler ya da ayaklar."""
    return [box(sx * x - half, sx * x + half, low, high, sz * z - half, sz * z + half) for sx in (1, -1) for sz in (1, -1)]


# Hırsızların üssü. Üstüne bir şey konan gözlerin önü açıktır: oyuncu eşyayı görüp seçebilmelidir.
COLLIDERS |= {
    "map_table": {"": [slab(1.30, 0.65, 0.58, 0.80), slab(1.06, 0.42, 0.10, 0.42)] + posts(1.09, 0.50, 0.075, 0, 0.58)},
    "workbench": {"": [box(-1.10, 1.10, 0.75, 0.86, -0.38, 0.40), box(-1.09, 1.09, 0.86, 1.95, -0.38, -0.32), box(-1.0, 1.0, 0.13, 0.25, -0.30, 0.30),
                       box(0.36, 0.92, 0.25, 0.75, -0.30, 0.32), box(-0.88, -0.44, 0.25, 0.47, -0.04, 0.20)] + posts(1.02, 0.31, 0.07, 0, 0.75)},
    "tool_shelf": {"": [slab(1.17, 0.26, 0, 0.55), box(-1.14, 1.14, 0.55, 1.71, -0.26, -0.21), slab(1.14, 0.25, 1.09, 1.13), slab(1.19, 0.27, 1.71, 1.76)]
                       + [box(x - 0.025, x + 0.025, 0.55, 1.71, -0.25, 0.25) for x in (-1.14, -0.57, 0, 0.57, 1.14)]},
    "hat_rack": {"": [slab(0.93, 0.20, 0, 0.07), box(-0.88, 0.88, 0.07, 1.74, -0.20, -0.13)]
                     + [cylinder(0.08, 0.07, 0.75, (x, 0.09)) for x in (-0.63, 0, 0.63)]
                     + [cylinder(0.19, top - 0.27, top - 0.02, (x, 0.09)) for x, top in ((-0.63, 1.02), (-0.36, 1.62), (0, 1.02), (0.36, 1.62), (0.63, 1.02))]},
    "trophy_wall": {"": [box(-1.60, 1.60, 0, 0.42, 0, 0.28), box(-1.57, 1.57, 0.42, 1.84, 0, 0.045), box(-1.58, 1.58, 1.11, 1.16, 0, 0.275),
                         box(-1.59, 1.59, 1.84, 1.90, 0, 0.28), box(-1.36, 1.36, 1.90, 2.20, 0.16, 0.26)]
                        + [box(x - 0.03, x + 0.03, 0.42, 1.84, 0.04, 0.27) for x in (-1.55, -0.90, -0.30, 0.30, 0.90, 1.55)]},
    # Ok tahtanın yüzünde durur: silindirin önü çizilen yüzle aynı yerdedir
    "dart_board": {"": [box(-0.54, 0.54, 0, 2.22, 0, 0.038), cylinder(0.50, 0, 0.072, (0, 1.73), "z"), cylinder(0.455, 0, 0.105, (0, 1.73), "z"),
                        box(-0.31, 0.31, 1.07, 1.12, 0.03, 0.134)]},
    "card_table": {"": [cylinder(0.75, 0.73, 0.807), cylinder(0.54, 0.67, 0.73), cylinder(0.14, 0.16, 0.67), cylinder(0.32, 0, 0.16)]},
    "mill_gears": {"": posts(0.90, 0.90, 0.08, 0, 8.20) + [cylinder(0.52, 0, 0.365), cylinder(0.17, 0.365, 8.80), box(1.0, 4.2, 3.02, 3.18, -0.08, 0.08)]
                       + [box(-0.82, 0.82, 2.22, 2.38, s * 0.90 - 0.06, s * 0.90 + 0.06) for s in (1, -1)]
                       + [box(s * 0.90 - 0.06, s * 0.90 + 0.06, 2.22, 2.38, -0.82, 0.82) for s in (1, -1)]},
    "millstones": {"": posts(0.80, 0.80, 0.065, 0, 3.0) + [cylinder(0.64, 0, 0.62), cylinder(0.72, 0.62, 0.735), cylinder(0.585, 0.735, 1.07),
                       cylinder(0.17, 0, 0.39, (0, 0.865)), box(-0.32, 0.32, 1.60, 2.12, -0.75, -0.11)]},
    "flour_sack": {"": [slab(0.21, 0.16, 0, 0.50)]},
    "flour_sack_pile": {"": [box(-0.70, 0.73, 0, 0.50, -0.34, 0.06), box(-0.55, 0.65, 0.50, 0.82, -0.34, 0.02), cylinder(0.19, 0, 0.35, (-0.16, 0.36))]},
}


# --- .glb'ye yazma ---

def _hull_mesh(doc, data: bytearray, points) -> int:
    """Dışbükey gövdeyi Godot noktalardan hesaplar; üçgenler yalnızca biçim gereğidir."""
    points = np.asarray(points, "<f4")
    order = np.arange(len(points), dtype="<u2")
    index = np.concatenate([order, order[: -len(order) % 3]])

    def view(array, count, component, kind, **extra):
        data.extend(b"\0" * (-len(data) % 4))
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": array.nbytes})
        data.extend(array.tobytes())
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": component,
                                 "count": count, "type": kind, **extra})
        return len(doc["accessors"]) - 1

    position = view(points, len(points), 5126, "VEC3", min=points.min(0).tolist(), max=points.max(0).tolist())
    indices = view(index, len(index), 5123, "SCALAR")
    doc["meshes"].append({"name": "hull", "primitives": [{"attributes": {"POSITION": position}, "indices": indices}]})
    return len(doc["meshes"]) - 1


def attach(name: str, doc: dict, blob: bytes) -> bytes:
    """Modelin COLLIDERS kaydını uygular ve yeni veriyi döndürür."""
    data = bytearray(blob)
    shapes, nodes = [], doc["nodes"]
    origins = glb.origins(doc)
    for part, wanted in COLLIDERS[name].items():
        owner = next(i for i, n in enumerate(nodes) if n["name"] == (part or name))
        origin = np.array(origins[owner])
        triangles = glb.triangles(doc, blob, owner)
        flat = []
        for shape in wanted:
            if shape["kind"] == "rocks":
                points = triangles.reshape(-1, 3)
                parts = glb.components(points, np.arange(len(points)))
                flat += [hull(np.unique(points[p], axis=0)) for p in parts if len(p) >= 3 * shape["min_triangles"]]
            else:
                flat.append(shape)
        children = []
        for number, shape in enumerate(flat, 1):
            node = {"name": f"{part or name}_shape{number}"}
            if shape["kind"] == "box":
                low, high = np.array(shape["low"]), np.array(shape["high"])
                if not (high > low).all():
                    raise ValueError(f"{name}: ters kutu {shape}")
                shapes.append({"type": "box", "box": {"size": (high - low).round(4).tolist()}})
                node["translation"] = ((low + high) / 2 - origin).round(4).tolist()
            elif shape["kind"] == "cylinder":
                length, middle = shape["end"] - shape["start"], (shape["start"] + shape["end"]) / 2
                shapes.append({"type": "cylinder", "cylinder": {
                    "height": round(length, 4), "radius": shape["radius"],  # Godot yalnızca radius alanını okur
                    "radiusTop": shape["radius"], "radiusBottom": shape["radius"]}})
                a, b = shape["at"]
                at = np.array((a, middle, b) if shape["axis"] == "y" else (a, b, middle))
                node["translation"] = (at - origin).round(4).tolist()
                if shape["axis"] == "z":
                    node["rotation"] = [0.70710678, 0, 0, 0.70710678]
            else:
                mesh = _hull_mesh(doc, data, np.array(shape["points"]) - origin)
                shapes.append({"type": "convex", "convex": {"mesh": mesh}})
            node["extensions"] = {"OMI_physics_body": {"collider": {"shape": len(shapes) - 1}}}
            nodes.append(node)
            children.append(len(nodes) - 1)
        nodes.append({"name": f"{part or name}_body", "children": children,
                      "extensions": {"OMI_physics_body": {"motion": {"type": "static"}}}})
        nodes[owner].setdefault("children", []).append(len(nodes) - 1)
    doc.setdefault("extensions", {})["OMI_physics_shape"] = {"shapes": shapes}
    doc["extensionsUsed"] = sorted({*doc.get("extensionsUsed", []), "OMI_physics_body", "OMI_physics_shape"})
    return bytes(data)
