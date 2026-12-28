"""assets/ içindeki modelleri ölçüp catalog.json ve ASSET_LISTESI.md dosyalarını yazar."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import glb_tools as glb

ASSETS = Path(__file__).resolve().parent.parent
FOLDERS = {
    "characters": "Karakterler ve şapkalar", "loot": "Ganimet", "hide_spots": "Saklanma yerleri",
    "props": "Etkileşim ve süs eşyaları", "furniture": "Mobilya", "structure": "Duvar, zemin, merdiven",
    "vehicles": "Kaçış arabası",
}
TURKISH = {
    "thief": "Hırsız (iskeletli, rengi değişir)", "owner": "Şato sahibi (iskeletli)", "cat": "Kedi (iskeletli)",
    "cat_sleeping": "Uyuyan kedi (sabit)", "hat_beanie": "Bere", "hat_bowler": "Melon şapka", "hat_top": "Silindir şapka",
    "hat_bandana": "Bandana", "hat_propeller": "Pervaneli şapka",
    "goblet_gold": "Altın kadeh", "crown": "Taç", "scepter": "Asa", "gem_ruby": "Yakut", "gem_sapphire": "Safir",
    "gem_emerald": "Zümrüt", "necklace": "İnci kolye", "ring_box": "Yüzük kutusu", "candelabra_silver": "Gümüş şamdan",
    "vase_porcelain": "Porselen vazo", "vase_tall": "Uzun vazo", "teapot_silver": "Gümüş çaydanlık",
    "tray_silver": "Gümüş tepsi", "hand_mirror": "El aynası", "jewel_egg": "Mücevherli yumurta", "globe": "Küre",
    "mantel_clock": "Şömine saati", "bust_marble": "Mermer büst", "helmet_knight": "Şövalye miğferi",
    "sword_jeweled": "Taşlı kılıç", "painting_landscape": "Manzara tablosu", "painting_portrait": "Kral portresi",
    "painting_cat": "Kedi tablosu", "statue_golden_cat": "Altın kedi heykeli (büyük)",
    "grandfather_clock": "Ayaklı saat (büyük)", "chest_gold": "Altın dolu sandık (büyük)", "coin": "Altın para",
    "coin_stack_small": "Az altın", "coin_stack_medium": "Orta altın", "coin_stack_large": "Çok altın",
    "sword_shield_gold": "Altın kalkan ve kılıç",
    "hide_wardrobe": "Dolap (en çok 2,00 m)", "hide_chest": "Sandık (en çok 1,30 m)",
    "hide_bed": "Yatak altı (en çok 1,60 m)", "hide_curtain": "Perde (sınırsız, ayaklar görünür)",
    "milk_bottle": "Süt şişesi", "cat_bowl_empty": "Boş kedi kabı", "cat_bowl_milk": "Süt dolu kedi kabı",
    "lantern": "Fener", "loot_sack": "Ganimet çuvalı", "chandelier": "Avize", "cooking_pot": "Tencere",
    "frying_pan": "Tava", "cheese": "Peynir", "key": "Anahtar", "keyring": "Anahtarlık",
    "bookcase_tall": "Uzun kitaplık", "pedestal": "Sergi kaidesi", "fireplace": "Şömine",
    "kitchen_counter": "Mutfak tezgâhı", "kitchen_stove": "Ocak", "armor_stand": "Zırh",
    "dungeon_cell_door": "Zindan parmaklığı ve kapısı", "stairs_2m": "Merdiven, 2 m yükselir",
    "stairs_4m": "Merdiven, 4 m yükselir", "stairs_rail_2m": "Korkuluk, 2 m", "stairs_rail_4m": "Korkuluk, 4 m",
    "wall_doorway": "Kapılı duvar", "wall_doorway_scaffold": "Kapılı duvar, ahşap destekli",
    "wall_doorway_tsplit": "Kapı boşluğu, iki yan duvar kolu", "wall_doorway_sides": "Kapı boşluğu, yan duvarlı",
    "wall_crawl": "Emekleme delikli duvar (1,00 x 1,00 m)", "wall_gap": "Yarıklı duvar (0,50 x 3,00 m)",
    "ceiling_wood_large": "Kirişli ahşap tavan", "floor_grass_large": "Çim zemin", "hedge": "Budanmış çit",
    "well": "Kuyu", "tree": "Ağaç", "getaway_van": "Kaçış kamyoneti",
}
# KayKit dokusunu kullanan ama projede üretilen modeller
OWN = {"ceiling_wood_large", "floor_grass_large", "hedge", "well", "tree"}
SOURCES = {"dungeon_texture.png": "KayKit Dungeon Remastered", "furniturebits_texture.png": "KayKit Furniture Bits",
           "palette.png": "CASTLECRIME"}


def number(value: float) -> str:
    return f"{value:.2f}".replace(".", ",")


def main() -> None:
    catalog, lines = {}, []
    for folder, title in FOLDERS.items():
        lines += [f"## {title} (`{folder}/`)", "", "| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |",
                  "|---|---|---|---|---|---|"]
        for path in sorted((ASSETS / folder).glob("*.glb")):
            doc, _ = glb.load(path)
            info = glb.describe(doc)
            nodes = doc["nodes"]
            children = {c for n in nodes if "mesh" in n for c in n.get("children", [])}
            info["moving"] = sorted(nodes[c]["name"] for c in children if "mesh" in nodes[c])
            info["shapes"] = len(doc.get("extensions", {}).get("OMI_physics_shape", {}).get("shapes", []))
            info["source"] = "CASTLECRIME" if path.stem in OWN else SOURCES[Path(doc["images"][0]["uri"]).name]
            catalog[f"{folder}/{path.stem}"] = info
            size = " x ".join(number(v) for v in info["size"])
            lines.append(f"| `{path.stem}` | {TURKISH.get(path.stem, '')} | {size} | {info['triangles']} "
                         f"| {info['shapes'] or ''} | {', '.join(f'`{m}`' for m in info['moving'])} |")
        lines.append("")
    (ASSETS / "catalog.json").write_text(
        "{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(v)}" for k, v in catalog.items()) + "\n}\n")
    head = (f"# Asset listesi\n\n{len(catalog)} model. Bu dosyayı `_build/make_catalog.py` üretir, elle değiştirme. "
            "Kullanım kuralları: [README.md](README.md). Aynı bilgi kod için `catalog.json` içinde.\n\n")
    (ASSETS / "ASSET_LISTESI.md").write_text(head + "\n".join(lines).rstrip() + "\n")
    print(len(catalog), "model")


if __name__ == "__main__":
    main()
