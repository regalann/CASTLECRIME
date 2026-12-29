# assets/: modeller

Bütün modeller: [ASSET_LISTESI.md](ASSET_LISTESI.md). Lisanslar: [LISANSLAR.md](LISANSLAR.md).
Hepsini görmek için `assets/showcase/showcase.tscn` sahnesini aç (sağ/sol ok: bölüm, yukarı/aşağı ok: oyuncunun boyu).
Test: `tests/run.sh test_assets` (dosyalar) ve `tests/run.sh test_passages` (kim nereden geçer)

## Herkes için

- 1 birim 1 metre, ölçek 1. Modelleri büyütüp küçültme; ölçü yanlışsa assetler masasına yaz.
- Başlangıç noktası tabanın ortasıdır. Duvara asılanlarda (tablo, KayKit rafları, kandil) ve tavana asılan `chandelier`'da asıldığı yerdedir.
- **Modellerin önü +Z'dir.** Godot'da oyuncu -Z'ye baktığı için karakteri gövdenin altına koyarken `rotation.y = PI` ver.
- Düğüm yolu hep aynıdır: `<ad>/<ad>`, hareketli parçalar onun altındadır. Örnek: `hide_wardrobe/wardrobe_door_left`.
- Hareketli parçaların başlangıç noktası menteşesidir, açmak için döndürmek yeter:

| Parça | Açık hali |
|---|---|
| `wardrobe_door_left` / `right` | `rotation.y` = -1,9 / +1,9 |
| `chest_lid` | `rotation.x` = -1,2 |
| `cell_door` | `rotation.y` = -1,6 |
| `van_door_left` / `right` | `rotation.y` = -1,9 / +1,9 |
| `wall_doorway_door` | `rotation.y` = -1,6 |
| `curtain_left` / `right` | `scale.x` = 0,25 |

## Seviye

- `structure/` 4 m'lik ızgaraya oturur: duvar 4 x 4 x 1 m, zemin 4 x 4 veya 2 x 2 m. Zeminin üst yüzü yaklaşık y = 0,05'tir.
- `structure/`, `furniture/`, `hide_spots/`, `vehicles/` modellerinin durağan çarpışması hazırdır (katman 1) ve birkaç sade kutudan oluşur: masa altı, raf arası, kapı ve pencere boşlukları açıktır. Halılarda, ateşte ve perde kumaşında çarpışma yoktur. Kutular `_build/colliders.py` içindedir; gövdenin adı `<parça>_body`.
- `stairs_2m` ve `stairs_4m` basamakları 20 cm yüksek, 30 cm derindir; -Z yönüne çıkar. Çarpışması eğik düzlemdir ve ilk basamağın 30 cm önünde başlar, oraya eşya koyma. `stairs_rail_*` aynı z konumunda, x = ±1,43'e konur.
- Geçitler. Ölçüler çarpışma boşluğudur ve gerçek oyuncu gövdesiyle denenir:

| Parça | Boşluk (en x boy) | Kim geçer |
|---|---|---|
| `wall_doorway`, `wall_doorway_scaffold` | 1,90 x 3,02 m, kanat açıkken 1,72 m | Herkes |
| `dungeon_cell_door` | 1,40 x 3,05 m | Herkes |
| `wall_crawl` | 1,00 x 1,00 m | Boyu 1,60 m'ye kadar olan, çömelerek |
| `wall_gap` | 0,50 x 3,00 m | Yalnızca çok kısalar (1,00 m geçer, 1,85 m geçemez) |

- `ceiling_wood_large` tahtalarının alt yüzü y = 0'dır, kirişler 18 cm daha sarkar. Üst yüzü y = 0,04'te kalır, üst katın zemininin altına gizlenir.
- Avlu: `floor_grass_large` (üst yüzü y = 0,02), `hedge` (2 m'de bir yan yana), `well`, `tree` (gövde çarpışır, yapraklar çarpışmaz).
- `bookcase_tall` rafları 0,10 / 0,60 / 1,10 / 1,60 / 2,10 / 2,60 m'dedir. 1,10 ve 2,60 rafları ganimet için boştur; 2,60'a ancak 2,25 m ve üstü yetişir.

## On şatonun engelleri

Şato numaraları `docs/satolar.md` sırasıdır. Düzenekler `obstacles/`, süsler `decor/`, taşınanlar `props/` içindedir.
Boyla ilgili düzeneklerin başlangıç noktası **yerdedir**: y = 0'a koyunca tutacakları tam 2,55 m'ye (`HIGH_REACH`) gelir. Uzun oyuncunun tuttuğu her şeyin ucunda aynı kırmızı topuz vardır. Aşağıdaki "açık" değerleri yerel eksendedir; kapalı hal 0'dır.

| Şato | Model | Hareketli parça ve kullanım |
|---|---|---|
| 2 | `goose_coop` | `coop_door`: `position.y` 1,05 yukarıda (açık), 0,06 inik. `coop_latch`: `rotation.z` = 1,2 çekilmiş |
| 2, 3 | `floor_creaky` | `plank_1..4`: basılınca `rotation.x` ile en çok 0,04 oynar |
| 3 | `bell_great` | `bell`: `rotation.x` ±0,5 sallanır. `clapper` onun altındadır, gecikmeli sallanır |
| 3, 8 | `cuckoo_clock` | Arkası duvara. `shutter`: `rotation.x` = -1,7 açık. `bird_spring`: `scale.z` 1 içeride, 3 dışarıda. `cuckoo` kuşu y = 2,385, z = 0,06 + 0,30 x ölçek. `pendulum`: `rotation.z` |
| 4, 9 | `portrait_watcher` | Arkası duvara, gözler 1,75 m'de. `eye_left` / `eye_right`: x ±0,05, y ±0,02 kayar. `mouth`: y -0,06 açık. Örtülünce aynı yere `portrait_drape` |
| 4 | `chandelier`, `candelabra_floor` | `flames` gizlenince söner |
| 5, 7 | `glass_case`, `glass_case_ice` | Eşya y = 0,98 tablasına. Kırılınca `glass` silinir, aynı yere `glass_broken` konur |
| 5, 10 | `voice_door_low`, `voice_door_high` | `wall_doorway` ile aynı duvar. `voice_door_leaf`: `rotation.y` = -1,6 açık. `mouth`: y -0,15 ağzı açık. `eye_*` kayar |
| 6 | `voice_door_pirate` | Aynısı; tek gözlü |
| 5 | `gong_stand` | `gong`: `rotation.x` |
| 6, 9 | `parrot_cage` | Papağan y = 1,52'deki tüneğe. Örtülünce aynı yere `parrot_cover` |
| 6 | `tide_gauge` | `marker`: `position.y` = su yüksekliği. Mavi çizgi 1,80, kırmızı 2,05 m |
| 7 | `wind_face` | Başlangıç noktası ortasıdır. `cheeks`: üflemeden önce `scale` 1,25 |
| 7 | `ice_bridge`, `ice_pillar` | Köprü 4 m'de bir -Z'ye dizilir, üst yüzü y = 0,02 |
| 8 | `music_box` | `crank`: `rotation.x`, 0 iken topuz 2,55'te. `dancer`: `rotation.y` |
| 8, 10 | `height_gate` | `height_bar`: `position.y` = istenen boy. `gate_left`: `rotation.y` = 1,6, `gate_right`: -1,6 açık. Yazı alanı: 1,7 x 0,28 m, ortası (0; 3,34; 0,60) |
| 9 | `vent_lever` | `lever`: `rotation.x` = 1,2 çekilmiş. `fan`: `rotation.z` döner |
| 9 | `cauldron` | `brew`: sıvının yüzeyi |
| 10 | `floor_gold_large` | Üst yüzü y = 0,03. Çevresine `gold_pile_*`; üstlerine tırmanılabilir |

Yemler: `milk_bottle` (kedi), `corn`, `corn_sack`, `corn_scattered` (kaz), `biscuit`, `biscuit_tin` (papağan), `fish`, `fish_bucket` (penguen). Örtü `cloth_folded`; ıslak bez `cloth_wet` (`Head` kemiğine), kovası `cloth_bucket`.

## Canlılar

- Kuşlar (`goose`, `goose_captain`, `cuckoo`, `parrot`, `penguin`): `Hips, Chest, Neck1.., Head, Beak` (alt gaga), `Tail, LeftWing, LeftWingTip` ve thief ile aynı bacak adları. Kanatlar kapalı duruştadır.
- `toy_soldier`: thief ile aynı iskelet ve `Key` (Y ekseninde döner). Borusu `toy_trumpet`.
- `ghost`: `Hips, Chest, Head, Jaw, Trail1-3` ve kollar. `mimic`: `Lid, Tongue1-4, LeftEye, RightEye`; kapalıyken `hide_chest` ile aynı görünür.
- `dragon`: kedi düzeni ve `Neck1-4, Jaw, Tail1-6, LeftWing1-3`. Boynu dik 3,3 m, uzunluğu 7 m.
- Gözler tek parça elipstir, göz kapağını animasyon ekler. Canlılarda çarpışma yoktur.
- Şato sahibinin kıyafeti: `characters/owner_<şato kimliği>`, 1. şatoda `owner`. İskelet ve hareketler aynıdır. 4. şatonun kedisi `cat_black`.

## Etkileşim

- `loot/` ve `props/` çarpışmasızdır. `LootBody` altına model ve basit bir şekil koy; ölçüler `catalog.json` içinde.
- Yanınca ışık isteyen modeller (`candelabra_silver`, `chandelier`, `lantern`, `fireplace/fire`) kendiliğinden parlar ama ışık yaymaz; `OmniLight3D` eklenir.

## Animasyon ve oyuncu görüntüsü

- `thief` ve `owner` kemik adları Godot'nun `SkeletonProfileHumanoid` profilindedir, duruş T'dir. `cat` iskeleti: `Hips, Spine, Chest, Neck, Head, Tail1-4` ve her bacak için `LeftFrontUpperLeg, LeftFrontLowerLeg, LeftFrontPaw` düzeni.
- Boy değişimi: `BodyStretch.apply(skeleton, boy)`. 0,50 m cüceden 7,25 m deve kadar çalışır. 1,00 ile 2,70 m arasında baş aynı kalır; cücede her şey küçülür, devde baş, el, ayak ve kalınlık büyür. O boydaki ölçüler `head_height`, `ankle_height` ve `girth` ile okunur. Gövde animasyonlarında yalnızca dönüş izi kullanılırsa ikisi birlikte çalışır.
- Hırsızın iki elinde beşer parmak vardır, her parmakta iki kemik: `LeftIndexProximal` > `LeftIndexDistal` gibi (`Thumb, Index, Middle, Ring, Little`; `Left`, `Right`). Dinlenirken düzdürler, yerleri `_build/characters.py` içindeki `FINGERS` tablosundadır. Her bölüm tek kemiğe bağlıdır ve eklemi yarım küre doldurur; yumrukta da ezilmez. Şato sahibinin parmak kemiği yoktur.
- Oyuncu rengi: `Body` ağında adı `player_color` olan malzemeyi kopyala, `albedo_color` ver.
- Şapkalar `Head` kemiğine bağlı `BoneAttachment3D` altında `position.y = BodyStretch.HEAD` ile durur; kemik boya göre büyüyüp küçüldüğü için şapka da onu izler.
- `cat_sleeping` iskeletsizdir, uyuma animasyonu gelene kadar kullanılır.

## Modelleri yeniden üretmek

`_build/` Godot tarafından okunmaz (`.gdignore`). Model `.glb` dosyasını elle değiştirme, betiği değiştir. `wall_crawl` ve `wall_gap`, KayKit duvarından kesildiği için sıra önemlidir:

```
pip install bpy numpy pillow
python assets/_build/import_kaykit.py <dungeon-remastered klonu> <furniture-bits klonu>
python assets/_build/build_models.py [ad ...]
python assets/_build/make_catalog.py
```

İki parçanın yüzleri aynı düzleme gelmesin, arada en az 3 mm kalsın; yoksa iki renk ekranda kırpışır. `tests/test_flicker.gd` bütün modellerde bunu denetler.

Betikler: `props.py` ortak eşyalar, `characters.py` insanlar ve kedi, `creatures.py` öteki canlılar, `castle_*.py` şatoların düzenekleri ve süsleri, `treasure.py` ek ganimetler, `colliders.py` çarpışma.
