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
    "vehicles": "Kaçış arabası", "obstacles": "On şatonun engel düzenekleri", "decor": "Şatolara özgü süsler",
    "hideout": "Hırsızların üssü",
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
    "lantern": "Fener", "loot_sack": "Ganimet çuvalı", "chandelier": "Avize", "chandelier_long": "Uzun zincirli avize (5,05 m)", "cooking_pot": "Tencere",
    "frying_pan": "Tava", "cheese": "Peynir", "key": "Anahtar", "safe_key": "Kasa anahtarı", "keyring": "Anahtarlık",
    "bookcase_tall": "Uzun kitaplık", "pedestal": "Sergi kaidesi", "fireplace": "Şömine",
    "kitchen_counter": "Mutfak tezgâhı", "kitchen_stove": "Ocak", "armor_stand": "Mızrağına yaslanıp uyuyan zırh",
    "bookcase_tall_b": "Uzun kitaplığın fareli eşi", "bookcase_tall_c": "Uzun kitaplığın hayaletli eşi",
    "kitchen_counter_b": "Mutfak tezgâhının fare delikli eşi", "armor_stand_b": "Uyuyan zırhın gece takkeli eşi",
    "dungeon_cell_door": "Zindan parmaklığı ve kapısı", "stairs_2m": "Merdiven, 2 m yükselir",
    "stairs_4m": "Merdiven, 4 m yükselir", "stairs_rail_2m": "Korkuluk, 2 m", "stairs_rail_4m": "Korkuluk, 4 m",
    "wall_doorway": "Kapılı duvar", "wall_doorway_scaffold": "Kapılı duvar, ahşap destekli",
    "wall_doorway_tsplit": "Kapı boşluğu, iki yan duvar kolu", "wall_doorway_sides": "Kapı boşluğu, yan duvarlı",
    "wall_crawl": "Emekleme delikli duvar (1,00 x 1,00 m)", "wall_gap": "Yarıklı duvar (0,50 x 3,00 m)",
    "ceiling_wood_large": "Kirişli ahşap tavan", "floor_grass_large": "Çim zemin", "hedge": "Budanmış çit", "hedge_cat": "İçinde kedi uyuyan çit, çiçekten pati izi (1. şato)", "hedge_goose": "Dibi söğüt örgülü, ayçiçekli çit (2.)", "hedge_gears": "Tepesi dişli, çarklı çit (3.)", "hedge_bat": "Dikenli, içinden gözler bakan çit (4.)", "hedge_lyre": "Yaldız kemerli gül çiti (5.)", "hedge_abacus": "Budanarak lokomotif yapılmış çit (8.)", "hedge_abacus_b": "Lokomotifin vagonu (8.)", "hedge_flasks": "Işıldayan mantarlı, köpüklü çit (9.)",
    "well": "Kuyu", "well_cat": "Çatısı uyuyan kedi başı olan kuyu (1. şato)", "well_goose": "Hasır çatılı, rüzgâr güllü, ördekli kuyu (2.)", "well_gears": "Bakır çatılı, dişlilerle dönen kuyu (3.)", "well_bat": "Yarasalı, mumlu kuyu (4.)", "well_lyre": "Kadife perde çatılı mermer kuyu (5.)", "well_helm": "Fıçıdan gövdeli, yelken çatılı kuyu (6.)", "well_frost": "Buz kalıbından, çatısı karlı kuyu (7.)", "well_abacus": "Çatısı masal kitabı, içi top havuzu olan kuyu (8.)", "well_flasks": "Kaynayan kazan, çatısı büyücü şapkası (9.)", "well_flames": "Lavlı kuyu, çatısı ejderhanın kanatları (10.)", "tree": "Ağaç, kovuklu", "tree_b": "Ağacın kuş evli eşi", "tree_far": "Uzaktan görünen ağaç (orman, yol kenarı)", "tree_cat": "Kedi kafası biçiminde budanmış ağaç (1. şato)", "tree_fish": "Balık biçiminde budanmış ağaç (1.)", "tree_goose": "Kaz biçiminde budanmış ağaç (2.)", "tree_apple": "Elma ağacı (2. ve üs)",
    "tree_hourglass": "Kum saati biçiminde budanmış ağaç (3.)", "tree_clock": "Çalar saat biçiminde budanmış ağaç (3.)", "tree_gnarled": "Dallarından portreler sarkan yaşlı ağaç (4.)", "tree_blossom": "Çiçek açmış kiraz (5.)", "tree_palm": "Palmiye (6.)",
    "tree_fir": "Karlı çam (7.)", "tree_candy": "Lolipop ağacı (8.)", "tree_balloon": "Balon ağacı (8.)", "tree_shroom": "Dev mantar (9.)", "tree_potion": "Dallarından iksir şişeleri sarkan ağaç (9.)", "tree_ember": "Korlu kavruk ağaç (10.)", "tree_nest": "Ejderha yuvası taşıyan ağaç (10.)", "tree_far_palm": "Uzaktan görünen palmiye (6. şatonun adası)", "tree_far_fir": "Uzaktan görünen karlı çam (7. şatonun ormanı)", "tree_far_candy": "Uzaktan görünen lolipop ağacı (8.)", "tree_far_shroom": "Uzaktan görünen dev mantar (9.)", "tree_far_ember": "Uzaktan görünen kavruk ağaç (10.)", "getaway_van": "Kaçış minibüsü, ekip gibi giyinik", "driver_cap": "Şoför kazın kasketi ve göz maskesi",
    # On şato: canlılar
    "goose": "Kaz (iskeletli)", "goose_captain": "Miğferli elebaşı kaz (iskeletli)", "cuckoo": "Guguk kuşu (iskeletli)",
    "parrot": "Papağan (iskeletli)", "penguin": "Penguen (iskeletli)", "ghost": "Utangaç hayalet (iskeletli)",
    "toy_soldier": "Kurmalı asker (iskeletli)", "mimic": "Taklit sandık (iskeletli), kapalıyken hide_chest gibi",
    "dragon": "Ejderha (iskeletli)", "cat_black": "Kara kedi (iskeletli)",
    "owner_goose_manor": "Şato sahibi, çiftçi", "owner_clock_tower": "Şato sahibi, saatçi", "owner_portrait_house": "Şato sahibi, ressam",
    "owner_opera_castle": "Şato sahibi, opera yıldızı", "owner_pirate_fort": "Şato sahibi, korsan", "owner_ice_castle": "Şato sahibi, kalpaklı",
    "owner_toy_castle": "Şato sahibi, soytarı", "owner_alchemist_castle": "Şato sahibi, simyacı", "owner_dragon_castle": "Şato sahibi, miğferli",
    # On şato: engeller
    "goose_coop": "Kümes (2. şato)", "floor_creaky": "Gıcırdayan zemin, 2 x 2 m (2. ve 3.)", "bell_great": "Büyük çan (3.)",
    "cuckoo_clock": "Guguklu saat (3. ve 8.)", "portrait_watcher": "Gözleri oynayan tablo (4. ve 9.)", "portrait_drape": "Tablonun üstüne asılmış örtü",
    "glass_case": "Kristal vitrin (5.)", "glass_case_ice": "Buz vitrin (7.)", "glass_broken": "Kırılmış vitrin camı", "wall_safe": "Duvar kasası (bütün şatolar)",
    "voice_door_low": "Kalın ses isteyen kapı (5. ve 10.)", "voice_door_high": "İnce ses isteyen kapı (5. ve 10.)", "voice_door_pirate": "Korsan sesli kapı (6.)",
    "gong_stand": "Orkestra gongu (5.)", "parrot_cage": "Papağan kafesi (6. ve 9.)", "parrot_cover": "Kafesin üstüne atılmış örtü",
    "tide_gauge": "Su cetveli (6.)", "wind_face": "Rüzgârı üfleyen bulut (7.)", "ice_bridge": "Buz köprü, 4 m (7.)", "ice_pillar": "Rüzgâr siperi sütun (7.)",
    "music_box": "Müzik kutusu (8.)", "height_gate": "Boy ölçer kapı (8. ve 10.)", "vent_lever": "Havalandırma ve kolu (9.)",
    "floor_gold_large": "Altın zemin (10.)",
    # On şato: süsler
    "fence": "Çiftlik çiti, 2 m", "fence_b": "Çitin kırığı iple sarılı eşi", "fence_c": "Çitin salyangozlu eşi", "hay_bale": "Saman balyası", "scarecrow": "Şato sahibine benzeyen korkuluk", "trough": "Yalak",
    "clock_face_large": "Kule saati kadranı", "pendulum_great": "Büyük sarkaç", "clockwork_box": "Dişli tezgâhı",
    "gear_large": "Büyük dişli", "gear_medium": "Orta dişli", "gear_small": "Küçük dişli", "candelabra_floor": "Ayaklı şamdan", "easel": "Şövale",
    "cello": "Çello", "music_stand": "Nota sehpası", "timpani": "Timpani", "rowboat": "Kayık", "cannon": "Top", "cannonballs": "Gülle yığını",
    "anchor": "Çapa", "ship_wheel": "Gemi dümeni", "floor_ice_large": "Buz zemin", "icicles": "Buz sarkıtları, 2 m", "snowman": "Kardan adam",
    "snow_pile": "Kar yığını", "height_ruler": "Zürafalı boy cetveli", "toy_block_star": "Oyuncak küp, yıldız", "toy_block_crown": "Oyuncak küp, taç",
    "toy_block_heart": "Oyuncak küp, kalp", "toy_ball": "Oyuncak top", "toy_train": "Oyuncak tren", "rocking_horse": "Sallanan at",
    "cauldron": "Kazan", "alembic": "Damıtma takımı", "dragon_arch": "Ejder başlı kemer", "gold_pile_small": "Altın yığını, küçük", "gold_pile_large": "Altın yığını, büyük",
    "mirror_gilded": "Altın yaldızlı boy aynası", "mirror_carved": "Meşe oymalı boy aynası", "mirror_ice": "Buz kristalli boy aynası (7.)",
    "mirror_fun": "Lunapark aynası (8.)",
    # On şato: yemler, eşyalar, ganimet
    "corn": "Mısır koçanı", "corn_sack": "Mısır çuvalı", "corn_scattered": "Serpilmiş mısır", "biscuit": "Bisküvi", "biscuit_tin": "Bisküvi kutusu",
    "fish": "Balık", "fish_bucket": "Balık kovası", "cloth_folded": "Katlı örtü (tablo ve kafes için)", "cloth_wet": "Islak bandana (elde)", "cloth_mask": "Islak bandana (yüzde)",
    "cloth_bucket": "Islak bez kovası", "toy_trumpet": "Askerin borusu", "potion_red": "Kırmızı iksir", "potion_green": "Yeşil iksir", "potion_purple": "Mor iksir",
    "egg_golden": "Altın yumurta", "gramophone": "Gramofon (büyük)", "suit_of_armor": "Zırh (büyük)", "golden_mask": "Altın maske", "gold_bar": "Külçe altın", "gold_stack": "Külçe yığını (büyük, kasada durur)",
    "golden_ladle": "Altın kepçe", "dagger": "Taşlı hançer", "silver_jug": "Gümüş sürahi", "spice_box": "Baharat kutusu", "coin_pouch": "Para kesesi",
    "jewelry_box": "Mücevher kutusu", "figurine": "Porselen biblo",
    # Kapı açan özel eşyalar
    "invitation": "Mühürlü davetiye (4. şato)", "pirate_map": "Korsan haritası (6.)", "dragon_key_1": "Ejderha anahtarının sapı (10.)",
    "dragon_key_2": "Ejderha anahtarının gövdesi (10.)", "dragon_key_3": "Ejderha anahtarının dişi (10.)",
    # Üs: duraklar
    "map_table": "Harita masası", "map_flag": "Seçilen şatonun bayrağı", "workbench": "Atölye tezgâhı", "tool_shelf": "Alet rafı",
    "van_shelf": "Kamyonetin alet rafı", "hat_rack": "Şapka askısı ve küçük aynası", "mirror_crew": "Karalamalı ekip aynası",
    "upgrade_felt_soles": "Keçe tabanlar", "upgrade_tool_rack": "Alet sepeti", "upgrade_carry_strap": "Taşıma kayışı", "upgrade_snow_chain": "Kar zinciri",
    # Üs: oyun köşesi
    "dart_board": "Dart tahtası ve panosu", "dart": "Dart oku, tüyü oyuncunun renginde", "dart_line": "Dart atış çizgisi", "card_table": "Kart masası",
    "card": "Tek kâğıt", "card_deck": "Kapalı deste", "score_board": "Kazananların kara tahtası", "radio": "Radyo", "plan_board": "Soygun planı panosu",
    # Üs: değirmen
    "mill_gears": "Değirmenin dişlileri", "millstones": "Değirmen taşları", "flour_sack": "Un çuvalı", "flour_sack_pile": "Un çuvalı yığını",
    # Üs: hatıralar
    "trophy_wall": "Hatıra duvarı", "trophy_cat_castle": "Hatıra: kedinin tasması", "trophy_goose_manor": "Hatıra: ısırılmış don",
    "trophy_clock_tower": "Hatıra: kule saatinin ibreleri", "trophy_portrait_house": "Hatıra: karalanmış portre", "trophy_opera_castle": "Hatıra: altın nota",
    "trophy_pirate_fort": "Hatıra: şişedeki gemi", "trophy_ice_castle": "Hatıra: kar küresi", "trophy_toy_castle": "Hatıra: kurma anahtarı",
    "trophy_alchemist_castle": "Hatıra: kaynayan iksir", "trophy_dragon_castle": "Hatıra: çatlak ejderha yumurtası",
    "table_small": "Çekmeceli küçük masa", "table_medium": "Çekmeceli kare masa", "table_medium_long": "İki çekmeceli uzun masa", "table_low": "Kedi patisi ayaklı sehpa",
    "table_rustic_small": "Küçük kalas masa", "table_rustic_medium": "Kalas masa", "table_long": "Uzun kalas masa", "table_long_broken": "Ortasından çökmüş uzun masa",
    "table_medium_tablecloth": "Keten örtülü masa", "table_long_tablecloth": "Keten örtülü uzun masa",
    "chair_a": "Kumaş minderli sandalye", "chair_a_wood": "Kalpli ahşap sandalye", "chair_rustic": "Yamalı kalas sandalye", "stool_rustic": "Kalas tabure",
    "cabinet_small": "İki çekmeceli dolap", "cabinet_medium": "Üç çekmeceli dolap", "shelf_large": "Uzun duvar rafı", "shelf_small": "Kısa duvar rafı", "shelves": "İki katlı duvar rafı",
    "flower_bed": "Çiçek tarhının taşları ve toprağı",
    "floor_railway": "Yere serili tren yolu halısı",
    "seat_cat": "Koltuğun sırtından bakan uyuyan kedi", "seat_goose": "Koltuğun sırtından bakan hasır şapkalı kaz", "seat_gears": "Koltuğun sırtından bakan gülen saat", "seat_bat": "Koltuğun sırtından bakan yarasa", "seat_lyre": "Koltuğun sırtından bakan gülen tiyatro maskesi", "seat_helm": "Koltuğun sırtından bakan korsan ahtapot", "seat_frost": "Koltuğun sırtından bakan bereli kutup ayısı", "seat_abacus": "Koltuğun sırtından bakan düğme gözlü ayıcık", "seat_flasks": "Koltuğun sırtından bakan mantar şapkalı kurbağa", "seat_flames": "Koltuğun sırtından bakan ejderha",
    "shelftop_cat": "Kitaplığın alınlığında uyuyan kedi", "shelftop_goose": "Kitaplığın alınlığında hasır şapkalı kaz", "shelftop_gears": "Kitaplığın alınlığında gülen saat", "shelftop_bat": "Kitaplığın alınlığında yarasa", "shelftop_lyre": "Kitaplığın alınlığında gülen tiyatro maskesi", "shelftop_helm": "Kitaplığın alınlığında korsan ahtapot", "shelftop_frost": "Kitaplığın alınlığında bereli kutup ayısı", "shelftop_abacus": "Kitaplığın alınlığında düğme gözlü ayıcık", "shelftop_flasks": "Kitaplığın alınlığında mantar şapkalı kurbağa", "shelftop_flames": "Kitaplığın alınlığında ejderha",
    "splash_cat": "Tezgâhın arkalığında uyuyan kedi", "splash_goose": "Tezgâhın arkalığında hasır şapkalı kaz", "splash_gears": "Tezgâhın arkalığında gülen saat", "splash_bat": "Tezgâhın arkalığında yarasa", "splash_lyre": "Tezgâhın arkalığında gülen tiyatro maskesi", "splash_helm": "Tezgâhın arkalığında korsan ahtapot", "splash_frost": "Tezgâhın arkalığında bereli kutup ayısı", "splash_abacus": "Tezgâhın arkalığında düğme gözlü ayıcık", "splash_flasks": "Tezgâhın arkalığında mantar şapkalı kurbağa", "splash_flames": "Tezgâhın arkalığında ejderha",
    "stove_cat": "Gülen kedi ocak", "stove_goose": "Gagası kızaran kaz ocak", "stove_gears": "Gözleri basınç saati bakır ocak", "stove_bat": "Yarasa ocak", "stove_lyre": "Ateşi sahnede yanan ocak",
    "stove_helm": "Ahtapotun sarıldığı lombozlu ocak", "stove_frost": "Çinili soba, üstünde penguen", "stove_abacus": "Düğme gözlü oyuncak ocak", "stove_flasks": "Kurbağa ocak", "stove_flames": "Ejderha ocak",
    "hearth_cat": "Kedi yüzlü şömine", "hearth_goose": "İki kazlı şömine", "hearth_bat": "Yarasa şömine", "hearth_helm": "Köpekbalığı şömine", "hearth_frost": "Buz kulübesi şömine", "hearth_flasks": "Bakır borulu şömine", "hearth_flames": "Ejderha ağzı şömine",
    "couch": "Kapitone kanepe (kumaşı şatonun renginde)", "armchair": "Kapitone koltuk (kumaşı şatonun renginde)",
    "bed_double_a": "Çift kişilik yatak", "bed_double_b": "Ayak ucu parmaklıklı çift kişilik yatak", "bed_single_a": "Tek kişilik yatak", "bed_floor": "Saman dolu yer yatağı",
    "barrel_large": "Büyük fıçı", "barrel_small": "Kalpli küçük fıçı", "barrel_small_stack": "Üst üste üç fıçı", "keg": "Musluklu fıçı ve damla kovası",
    "box_small": "Oklu küçük kasa", "box_large": "Balıklı büyük kasa", "crates_stacked": "Kasa yığını, üstünde şişeler", "trunk_medium_a": "Orta yol sandığı", "trunk_large_a": "Etiketli büyük yol sandığı",
}
# KayKit dokusunu kullanan ama projede üretilen modeller
OWN = {"ceiling_wood_large", "floor_grass_large"} | {name for name in TURKISH if name.startswith(("tree", "hedge", "well"))}
SOURCES = {"dungeon_texture.png": "KayKit Dungeon Remastered", "furniturebits_texture.png": "KayKit Furniture Bits",
           "palette.png": "CASTLECRIME", "cards.png": "CASTLECRIME", "treasure.png": "CASTLECRIME"}


def _source(name: str, doc: dict) -> str:
    """Projede üretilen modellerde ortak palet ya da kendi boyası (pelt_*.png) vardır; yalnız KayKit dokulu olanlar paketten gelir."""
    images = [Path(i["uri"]).name for i in doc["images"]]
    return SOURCES.get("palette.png" if name in OWN or "palette.png" in images else images[0], "CASTLECRIME")


def number(value: float) -> str:
    return f"{value:.2f}".replace(".", ",")


def main() -> None:
    catalog, lines = {}, []
    for folder, title in FOLDERS.items():
        lines += [f"## {title} (`{folder}/`)", "", "| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |",
                  "|---|---|---|---|---|---|"]
        for path in sorted((ASSETS / folder).glob("*.glb")):
            doc, _ = glb.load(path, stones=True)
            info = glb.describe(doc)
            nodes = doc["nodes"]
            children = {c for n in nodes if "mesh" in n for c in n.get("children", [])}
            info["moving"] = sorted(nodes[c]["name"] for c in children if "mesh" in nodes[c])
            info["shapes"] = len(doc.get("extensions", {}).get("OMI_physics_shape", {}).get("shapes", []))
            info["source"] = _source(path.stem, doc)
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
