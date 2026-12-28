# Asset listesi

220 model. Bu dosyayı `_build/make_catalog.py` üretir, elle değiştirme. Kullanım kuralları: [README.md](README.md). Aynı bilgi kod için `catalog.json` içinde.

## Karakterler ve şapkalar (`characters/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `cat` | Kedi (iskeletli) | 0,33 x 0,64 x 0,86 | 1800 |  |  |
| `cat_sleeping` | Uyuyan kedi (sabit) | 0,56 x 0,32 x 0,55 | 1260 |  |  |
| `hat_bandana` | Bandana | 0,44 x 0,27 x 0,49 | 430 |  |  |
| `hat_beanie` | Bere | 0,46 x 0,24 x 0,44 | 162 |  |  |
| `hat_bowler` | Melon şapka | 0,61 x 0,20 x 0,58 | 278 |  |  |
| `hat_propeller` | Pervaneli şapka | 0,43 x 0,27 x 0,52 | 296 |  | `propeller` |
| `hat_top` | Silindir şapka | 0,61 x 0,37 x 0,58 | 276 |  |  |
| `owner` | Şato sahibi (iskeletli) | 2,02 x 2,25 x 0,68 | 2932 |  |  |
| `thief` | Hırsız (iskeletli, rengi değişir) | 1,86 x 1,85 x 0,45 | 2332 |  |  |

## Ganimet (`loot/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `bust_marble` | Mermer büst | 0,37 x 0,66 x 0,26 | 840 |  |  |
| `candelabra_silver` | Gümüş şamdan | 0,38 x 0,52 x 0,19 | 540 |  |  |
| `chest_gold` | Altın dolu sandık (büyük) | 1,36 x 1,04 x 1,16 | 1568 |  | `chest_gold_lid` |
| `coin` | Altın para | 0,18 x 0,06 x 0,18 | 80 |  |  |
| `coin_stack_large` | Çok altın | 0,72 x 0,58 x 0,83 | 1776 |  |  |
| `coin_stack_medium` | Orta altın | 0,50 x 0,32 x 0,52 | 968 |  |  |
| `coin_stack_small` | Az altın | 0,48 x 0,24 x 0,45 | 416 |  |  |
| `crown` | Taç | 0,26 x 0,15 x 0,27 | 1010 |  |  |
| `gem_emerald` | Zümrüt | 0,14 x 0,12 x 0,14 | 48 |  |  |
| `gem_ruby` | Yakut | 0,14 x 0,12 x 0,14 | 48 |  |  |
| `gem_sapphire` | Safir | 0,14 x 0,12 x 0,14 | 48 |  |  |
| `globe` | Küre | 0,34 x 0,43 x 0,32 | 812 |  |  |
| `goblet_gold` | Altın kadeh | 0,14 x 0,21 x 0,15 | 358 |  |  |
| `grandfather_clock` | Ayaklı saat (büyük) | 0,66 x 2,18 x 0,41 | 676 |  |  |
| `hand_mirror` | El aynası | 0,17 x 0,04 x 0,35 | 216 |  |  |
| `helmet_knight` | Şövalye miğferi | 0,27 x 0,45 x 0,38 | 494 |  |  |
| `jewel_egg` | Mücevherli yumurta | 0,14 x 0,21 x 0,14 | 808 |  |  |
| `mantel_clock` | Şömine saati | 0,34 x 0,33 x 0,15 | 656 |  |  |
| `necklace` | İnci kolye | 0,20 x 0,03 x 0,32 | 780 |  |  |
| `painting_cat` | Kedi tablosu | 0,52 x 0,53 x 0,08 | 572 |  |  |
| `painting_landscape` | Manzara tablosu | 1,22 x 0,83 x 0,08 | 588 |  |  |
| `painting_portrait` | Kral portresi | 0,72 x 0,98 x 0,08 | 628 |  |  |
| `ring_box` | Yüzük kutusu | 0,10 x 0,14 x 0,12 | 300 |  | `ring_box_lid` |
| `scepter` | Asa | 0,13 x 0,69 x 0,13 | 328 |  |  |
| `statue_golden_cat` | Altın kedi heykeli (büyük) | 0,62 x 1,29 x 0,62 | 1072 |  |  |
| `sword_jeweled` | Taşlı kılıç | 0,24 x 0,95 x 0,05 | 244 |  |  |
| `sword_shield_gold` | Altın kalkan ve kılıç | 1,79 x 1,33 x 0,27 | 542 |  |  |
| `teapot_silver` | Gümüş çaydanlık | 0,38 x 0,21 x 0,20 | 334 |  |  |
| `tray_silver` | Gümüş tepsi | 0,50 x 0,04 x 0,30 | 230 |  |  |
| `vase_porcelain` | Porselen vazo | 0,27 x 0,45 x 0,28 | 666 |  |  |
| `vase_tall` | Uzun vazo | 0,43 x 0,86 x 0,35 | 870 |  |  |

## Saklanma yerleri (`hide_spots/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `hide_bed` | Yatak altı (en çok 1,60 m) | 2,14 x 2,38 x 2,52 | 1476 | 11 |  |
| `hide_chest` | Sandık (en çok 1,30 m) | 1,43 x 1,02 x 0,92 | 1028 | 6 | `chest_lid` |
| `hide_curtain` | Perde (sınırsız, ayaklar görünür) | 2,65 x 3,12 x 0,39 | 2260 | 1 | `curtain_left`, `curtain_right` |
| `hide_wardrobe` | Dolap (en çok 2,00 m) | 1,26 x 2,46 x 0,89 | 792 | 7 | `wardrobe_door_left`, `wardrobe_door_right` |

## Etkileşim ve süs eşyaları (`props/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `banner_blue` |  | 1,20 x 2,56 x 0,25 | 97 |  |  |
| `banner_patterna_blue` |  | 1,20 x 2,56 x 0,25 | 110 |  |  |
| `banner_patterna_red` |  | 1,20 x 2,56 x 0,25 | 110 |  |  |
| `banner_red` |  | 1,20 x 2,56 x 0,25 | 97 |  |  |
| `banner_shield_blue` |  | 1,79 x 2,56 x 0,30 | 639 |  |  |
| `banner_shield_red` |  | 1,79 x 2,56 x 0,30 | 639 |  |  |
| `banner_thin_blue` |  | 0,88 x 2,54 x 0,29 | 83 |  |  |
| `banner_thin_red` |  | 0,88 x 2,54 x 0,29 | 83 |  |  |
| `banner_triple_blue` |  | 2,96 x 2,56 x 0,29 | 263 |  |  |
| `banner_triple_red` |  | 2,96 x 2,56 x 0,29 | 263 |  |  |
| `book_set` |  | 0,47 x 0,30 x 0,22 | 196 |  |  |
| `book_single` |  | 0,16 x 0,30 x 0,22 | 68 |  |  |
| `bottle_a_brown` |  | 0,18 x 0,44 x 0,18 | 144 |  |  |
| `bottle_a_green` |  | 0,18 x 0,44 x 0,18 | 144 |  |  |
| `bottle_a_labeled_green` |  | 0,18 x 0,44 x 0,18 | 144 |  |  |
| `bottle_b_brown` |  | 0,28 x 0,44 x 0,28 | 144 |  |  |
| `bottle_b_green` |  | 0,28 x 0,44 x 0,28 | 144 |  |  |
| `bottle_c_brown` |  | 0,37 x 0,45 x 0,37 | 144 |  |  |
| `bottle_c_green` |  | 0,37 x 0,45 x 0,37 | 144 |  |  |
| `candle` |  | 0,17 x 0,44 x 0,17 | 66 |  |  |
| `candle_lit` |  | 0,17 x 0,53 x 0,17 | 120 |  |  |
| `candle_melted` |  | 0,17 x 0,35 x 0,17 | 66 |  |  |
| `candle_thin` |  | 0,10 x 0,44 x 0,10 | 66 |  |  |
| `candle_thin_lit` |  | 0,10 x 0,53 x 0,10 | 120 |  |  |
| `candle_triple` |  | 0,25 x 0,44 x 0,20 | 198 |  |  |
| `cat_bowl_empty` | Boş kedi kabı | 0,23 x 0,06 x 0,24 | 138 |  |  |
| `cat_bowl_milk` | Süt dolu kedi kabı | 0,23 x 0,06 x 0,24 | 190 |  |  |
| `chandelier` | Avize | 1,33 x 1,05 x 1,33 | 1104 |  |  |
| `cheese` | Peynir | 0,24 x 0,09 x 0,26 | 52 |  |  |
| `cooking_pot` | Tencere | 0,48 x 0,18 x 0,36 | 390 |  |  |
| `frying_pan` | Tava | 0,53 x 0,07 x 0,31 | 142 |  |  |
| `key` | Anahtar | 0,45 x 0,20 x 0,07 | 160 |  |  |
| `keyring` | Anahtarlık | 0,52 x 0,13 x 0,60 | 728 |  |  |
| `keyring_hanging` |  | 0,54 x 0,98 x 0,31 | 728 |  |  |
| `lantern` | Fener | 0,15 x 0,32 x 0,15 | 332 |  |  |
| `loot_sack` | Ganimet çuvalı | 0,48 x 0,53 x 0,50 | 350 |  |  |
| `milk_bottle` | Süt şişesi | 0,12 x 0,28 x 0,12 | 320 |  |  |
| `pillow_a` |  | 0,52 x 0,16 x 0,40 | 86 |  |  |
| `pillow_b` |  | 0,52 x 0,16 x 0,40 | 86 |  |  |
| `plate` |  | 0,48 x 0,07 x 0,48 | 120 |  |  |
| `plate_food_a` |  | 0,51 x 0,39 x 0,48 | 547 |  |  |
| `plate_food_b` |  | 0,48 x 0,12 x 0,48 | 306 |  |  |
| `plate_small` |  | 0,24 x 0,07 x 0,24 | 120 |  |  |
| `plate_stack` |  | 0,50 x 0,28 x 0,50 | 360 |  |  |
| `sword_shield` |  | 1,79 x 1,33 x 0,27 | 542 |  |  |
| `sword_shield_broken` |  | 1,14 x 1,57 x 0,27 | 396 |  |  |
| `torch` |  | 0,44 x 0,83 x 0,44 | 216 |  |  |
| `torch_lit` |  | 0,44 x 0,90 x 0,44 | 270 |  |  |
| `torch_mounted` |  | 0,44 x 0,85 x 0,49 | 278 |  |  |

## Mobilya (`furniture/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `armchair` |  | 1,44 x 0,98 x 1,28 | 528 | 4 |  |
| `armor_stand` | Zırh | 0,83 x 2,14 x 0,58 | 1524 | 2 |  |
| `barrel_large` |  | 1,44 x 1,60 x 1,44 | 561 | 1 |  |
| `barrel_small` |  | 0,80 x 0,81 x 0,80 | 207 | 1 |  |
| `barrel_small_stack` |  | 1,48 x 1,42 x 0,80 | 1149 | 3 |  |
| `bed_double_a` |  | 2,48 x 0,80 x 2,40 | 540 | 2 |  |
| `bed_double_b` |  | 2,48 x 0,80 x 2,40 | 600 | 3 |  |
| `bed_floor` |  | 1,20 x 0,45 x 2,40 | 232 | 1 |  |
| `bed_frame` |  | 1,20 x 0,85 x 2,40 | 304 | 1 |  |
| `bed_single_a` |  | 1,28 x 0,80 x 2,40 | 474 | 2 |  |
| `bed_single_b` |  | 1,28 x 0,80 x 2,40 | 534 | 3 |  |
| `bookcase_tall` | Uzun kitaplık | 1,72 x 2,95 x 0,50 | 3432 | 14 |  |
| `box_large` |  | 1,20 x 1,20 x 1,20 | 188 | 1 |  |
| `box_small` |  | 0,80 x 0,80 x 0,80 | 188 | 1 |  |
| `cabinet_medium` |  | 1,60 x 0,80 x 0,80 | 428 | 1 |  |
| `cabinet_small` |  | 0,80 x 0,80 x 0,80 | 322 | 1 |  |
| `chair_a` |  | 0,60 x 1,01 x 0,68 | 308 | 2 |  |
| `chair_a_wood` |  | 0,60 x 1,01 x 0,68 | 308 | 2 |  |
| `chair_b_wood` |  | 0,60 x 1,01 x 0,68 | 384 | 2 |  |
| `chair_rustic` |  | 0,60 x 0,98 x 0,60 | 294 | 2 |  |
| `chair_stool` |  | 0,60 x 0,40 x 0,60 | 216 | 1 |  |
| `chest` |  | 1,36 x 1,04 x 1,16 | 728 | 2 | `chest_lid` |
| `couch` |  | 2,40 x 0,98 x 1,28 | 636 | 4 |  |
| `crates_stacked` |  | 1,67 x 1,71 x 1,80 | 1331 | 2 |  |
| `fireplace` | Şömine | 2,35 x 4,00 x 0,78 | 676 | 6 | `fire` |
| `keg` |  | 1,44 x 1,64 x 1,60 | 807 | 2 |  |
| `kitchen_counter` | Mutfak tezgâhı | 2,00 x 0,94 x 0,72 | 748 | 1 |  |
| `kitchen_stove` | Ocak | 1,28 x 2,94 x 0,93 | 536 | 2 |  |
| `pedestal` | Sergi kaidesi | 0,55 x 1,00 x 0,55 | 176 | 3 |  |
| `rug_oval_a` |  | 2,40 x 0,08 x 1,60 | 176 |  |  |
| `rug_rectangle_a` |  | 2,40 x 0,08 x 1,60 | 44 |  |  |
| `rug_rectangle_stripes_a` |  | 2,40 x 0,08 x 1,60 | 68 |  |  |
| `shelf_a_big` |  | 1,60 x 0,32 x 0,40 | 212 | 1 |  |
| `shelf_a_small` |  | 0,80 x 0,32 x 0,40 | 212 | 1 |  |
| `shelf_large` |  | 1,60 x 0,36 x 0,40 | 76 | 1 |  |
| `shelf_small` |  | 0,80 x 0,32 x 0,40 | 60 | 1 |  |
| `shelves` |  | 1,60 x 1,56 x 0,40 | 152 | 2 |  |
| `stool_rustic` |  | 0,60 x 0,40 x 0,60 | 172 | 1 |  |
| `table_long` |  | 1,60 x 0,80 x 3,20 | 280 | 5 |  |
| `table_long_broken` |  | 1,93 x 1,01 x 3,52 | 550 | 5 |  |
| `table_long_tablecloth` |  | 1,60 x 0,80 x 3,20 | 354 | 5 |  |
| `table_low` |  | 1,92 x 0,40 x 1,20 | 276 | 1 |  |
| `table_medium` |  | 1,60 x 0,80 x 1,60 | 168 | 5 |  |
| `table_medium_long` |  | 2,40 x 0,80 x 1,60 | 168 | 5 |  |
| `table_medium_tablecloth` |  | 1,60 x 0,80 x 1,60 | 270 | 5 |  |
| `table_rustic_medium` |  | 1,60 x 0,80 x 1,60 | 256 | 5 |  |
| `table_rustic_small` |  | 0,80 x 0,80 x 0,80 | 192 | 5 |  |
| `table_small` |  | 0,80 x 0,80 x 0,80 | 168 | 5 |  |
| `trunk_large_a` |  | 1,20 x 0,80 x 1,04 | 204 | 1 |  |
| `trunk_medium_a` |  | 0,76 x 0,58 x 0,70 | 148 | 1 |  |
| `trunk_small_a` |  | 0,54 x 0,39 x 0,47 | 204 | 1 |  |

## Duvar, zemin, merdiven (`structure/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `barrier` |  | 4,00 x 1,10 x 0,50 | 90 | 1 |  |
| `barrier_column` |  | 4,00 x 1,40 x 0,70 | 110 | 2 |  |
| `barrier_column_half` |  | 2,35 x 1,40 x 0,70 | 86 | 2 |  |
| `barrier_corner` |  | 2,40 x 1,40 x 2,40 | 128 | 3 |  |
| `barrier_half` |  | 2,00 x 1,10 x 0,50 | 42 | 1 |  |
| `ceiling_wood_large` | Kirişli ahşap tavan | 4,00 x 0,22 x 4,00 | 156 | 1 |  |
| `column` |  | 0,70 x 1,40 x 0,70 | 44 | 1 |  |
| `dungeon_cell_door` | Zindan parmaklığı ve kapısı | 4,00 x 4,00 x 0,13 | 1216 | 4 | `cell_door` |
| `floor_dirt_large` |  | 4,00 x 0,21 x 4,00 | 104 | 1 |  |
| `floor_dirt_large_rocky` |  | 4,00 x 0,39 x 4,00 | 187 | 1 |  |
| `floor_dirt_small_a` |  | 2,00 x 0,19 x 2,00 | 45 | 1 |  |
| `floor_dirt_small_weeds` |  | 2,00 x 0,29 x 2,00 | 416 | 1 |  |
| `floor_foundation_allsides` |  | 2,20 x 2,00 x 2,20 | 360 | 1 |  |
| `floor_foundation_corner` |  | 2,10 x 2,00 x 2,10 | 202 | 1 |  |
| `floor_foundation_front` |  | 2,00 x 2,00 x 2,10 | 123 | 1 |  |
| `floor_grass_large` | Çim zemin | 4,00 x 0,28 x 4,00 | 276 | 1 |  |
| `floor_tile_big_grate` |  | 4,00 x 1,05 x 4,00 | 292 | 5 |  |
| `floor_tile_big_grate_open` |  | 4,00 x 1,05 x 4,00 | 284 | 5 |  |
| `floor_tile_grate` |  | 4,00 x 1,03 x 2,00 | 142 | 5 |  |
| `floor_tile_large` |  | 4,00 x 0,15 x 4,00 | 188 | 1 |  |
| `floor_tile_large_rocks` |  | 4,00 x 0,64 x 4,00 | 338 | 2 |  |
| `floor_tile_small` |  | 2,00 x 0,15 x 2,00 | 66 | 1 |  |
| `floor_tile_small_broken_a` |  | 2,00 x 0,15 x 2,00 | 94 | 1 |  |
| `floor_tile_small_broken_b` |  | 2,00 x 0,15 x 2,00 | 76 | 1 |  |
| `floor_tile_small_corner` |  | 2,00 x 0,15 x 2,00 | 31 | 1 |  |
| `floor_tile_small_weeds_a` |  | 2,00 x 0,29 x 2,00 | 589 | 1 |  |
| `floor_wood_large` |  | 4,00 x 0,15 x 4,00 | 272 | 1 |  |
| `floor_wood_large_dark` |  | 4,00 x 0,15 x 4,00 | 272 | 1 |  |
| `floor_wood_small` |  | 2,00 x 0,15 x 2,00 | 78 | 1 |  |
| `floor_wood_small_dark` |  | 2,00 x 0,15 x 2,00 | 78 | 1 |  |
| `hedge` | Budanmış çit | 2,00 x 1,20 x 0,59 | 176 | 1 |  |
| `pillar` |  | 1,50 x 4,00 x 1,50 | 136 | 3 |  |
| `pillar_decorated` |  | 2,23 x 4,00 x 1,71 | 761 | 3 |  |
| `rubble_half` |  | 4,00 x 3,50 x 3,00 | 390 | 4 |  |
| `rubble_large` |  | 8,13 x 3,50 x 3,18 | 788 | 5 |  |
| `stairs_2m` | Merdiven, 2 m yükselir | 3,00 x 2,00 x 3,03 | 240 | 1 |  |
| `stairs_4m` | Merdiven, 4 m yükselir | 3,00 x 4,00 x 6,03 | 480 | 1 |  |
| `stairs_rail_2m` | Korkuluk, 2 m | 0,14 x 2,88 x 2,97 | 200 | 1 |  |
| `stairs_rail_4m` | Korkuluk, 4 m | 0,14 x 4,88 x 5,97 | 332 | 1 |  |
| `tree` | Ağaç | 3,26 x 4,42 x 2,88 | 468 | 1 |  |
| `wall` |  | 4,00 x 4,00 x 1,00 | 494 | 3 |  |
| `wall_arched` |  | 4,00 x 4,00 x 1,00 | 724 | 7 |  |
| `wall_archedwindow_gated` |  | 4,00 x 4,00 x 1,00 | 732 | 3 |  |
| `wall_archedwindow_gated_scaffold` |  | 4,00 x 4,00 x 1,00 | 674 | 3 |  |
| `wall_archedwindow_open` |  | 4,00 x 4,00 x 1,00 | 635 | 6 |  |
| `wall_broken` |  | 4,00 x 4,00 x 1,00 | 784 | 6 |  |
| `wall_corner` |  | 2,50 x 4,00 x 2,50 | 443 | 6 |  |
| `wall_corner_gated` |  | 2,50 x 4,00 x 2,50 | 557 | 6 |  |
| `wall_corner_scaffold` |  | 2,50 x 4,00 x 2,50 | 515 | 6 |  |
| `wall_corner_small` |  | 1,50 x 4,00 x 1,50 | 223 | 6 |  |
| `wall_cracked` |  | 4,00 x 4,00 x 1,26 | 2010 | 3 |  |
| `wall_crawl` | Emekleme delikli duvar (1,00 x 1,00 m) | 4,00 x 4,00 x 1,16 | 910 | 7 |  |
| `wall_crossing` |  | 4,00 x 4,00 x 4,00 | 698 | 9 |  |
| `wall_doorway` | Kapılı duvar | 4,00 x 4,00 x 1,00 | 1068 | 7 | `wall_doorway_door` |
| `wall_doorway_scaffold` | Kapılı duvar, ahşap destekli | 4,00 x 4,00 x 1,00 | 1150 | 7 | `wall_doorway_scaffold_door` |
| `wall_doorway_sides` | Kapı boşluğu, yan duvarlı | 5,00 x 4,00 x 4,00 | 1160 | 12 |  |
| `wall_doorway_tsplit` | Kapı boşluğu, iki yan duvar kolu | 8,00 x 4,00 x 2,50 | 1096 | 12 |  |
| `wall_endcap` |  | 1,07 x 4,00 x 1,00 | 222 | 3 |  |
| `wall_gap` | Yarıklı duvar (0,50 x 3,00 m) | 4,00 x 4,00 x 1,12 | 1478 | 6 |  |
| `wall_gated` |  | 4,00 x 4,00 x 1,00 | 449 | 3 |  |
| `wall_half` |  | 2,00 x 4,00 x 1,00 | 272 | 3 |  |
| `wall_half_endcap` |  | 2,00 x 4,00 x 1,00 | 268 | 3 |  |
| `wall_half_endcap_sloped` |  | 2,00 x 4,00 x 1,00 | 230 | 4 |  |
| `wall_open_scaffold` |  | 4,00 x 4,00 x 1,00 | 196 | 4 |  |
| `wall_pillar` |  | 4,00 x 4,00 x 1,50 | 540 | 6 |  |
| `wall_scaffold` |  | 4,00 x 4,00 x 1,00 | 584 | 3 |  |
| `wall_shelves` |  | 4,00 x 4,00 x 1,37 | 1582 | 5 |  |
| `wall_sloped` |  | 4,00 x 4,00 x 1,00 | 257 | 4 |  |
| `wall_tsplit` |  | 4,00 x 4,00 x 2,50 | 596 | 6 |  |
| `wall_tsplit_sloped` |  | 4,00 x 4,00 x 2,50 | 555 | 6 |  |
| `wall_window_closed` |  | 4,00 x 4,00 x 1,00 | 664 | 3 |  |
| `wall_window_closed_scaffold` |  | 4,00 x 4,00 x 1,00 | 736 | 3 |  |
| `wall_window_open` |  | 4,00 x 4,00 x 1,00 | 604 | 6 |  |
| `wall_window_open_scaffold` |  | 4,00 x 4,00 x 1,00 | 676 | 6 |  |
| `well` | Kuyu | 2,36 x 2,79 x 1,80 | 1536 | 4 |  |

## Kaçış arabası (`vehicles/`)

| Dosya | Ne | En x boy x derinlik (m) | Üçgen | Çarpışma şekli | Hareketli parça |
|---|---|---|---|---|---|
| `getaway_van` | Kaçış kamyoneti | 2,22 x 2,29 x 4,70 | 2036 | 11 | `van_door_left`, `van_door_right` |
