# assets/: modeller

Bütün modeller: [ASSET_LISTESI.md](ASSET_LISTESI.md). Lisanslar: [LISANSLAR.md](LISANSLAR.md).
Hepsini görmek için `assets/showcase/showcase.tscn` sahnesini aç (sağ/sol ok: bölüm, yukarı/aşağı ok: oyuncunun boyu).
Test: `tests/run.sh test_assets` (dosyalar), `tests/run.sh test_passages` (kim nereden geçer) ve `tests/run.sh test_hideout_models` (üs)

## Herkes için

- 1 birim 1 metre, ölçek 1. Modelleri büyütüp küçültme; ölçü yanlışsa assetler masasına yaz.
- Başlangıç noktası tabanın ortasıdır. Duvara asılanlarda (tablo, raflar, kandil) ve tavana asılan `chandelier`'da asıldığı yerdedir.
- **Modellerin önü +Z'dir.** Godot'da oyuncu -Z'ye baktığı için karakteri gövdenin altına koyarken `rotation.y = PI` ver. Tek ayrıksı `chair_rustic`: oturanın yüzü -X'e bakar, haritalar onu böyle dizer.
- Düğüm yolu hep aynıdır: `<ad>/<ad>`, hareketli parçalar onun altındadır. Örnek: `hide_wardrobe/wardrobe_door_left`.
- Hareketli parçaların başlangıç noktası menteşesidir, açmak için döndürmek yeter:

| Parça | Açık hali |
|---|---|
| `wardrobe_door_left` / `right` | `rotation.y` = -1,9 / +1,9 |
| `chest_lid` | `rotation.x` = -1,2 |
| `cell_door` | `rotation.y` = -1,6 |
| `van_door_left` / `right` | `rotation.y` = -1,9 / +1,9 |
| `van_lid_left` / `right` | farların göz kapağı: `rotation.x` = -0,8 açık, 1,1 kapalı |
| `van_wheel_front_left` ... `rear_right` | `rotation.x`, yarıçapı 0,40 m |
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
- Avlu: `floor_grass_large` (üst yüzü y = 0,02), `hedge` (2 m'de bir yan yana), `well`, `tree` (gövde çarpışır, yapraklar çarpışmaz). Plana hep `tree` konur; `tree_*` eşlerini görseller şatosuna göre diker.
- `bookcase_tall` rafları 0,10 / 0,60 / 1,10 / 1,60 / 2,10 / 2,60 m'dedir. 1,10 ve 2,60 rafları ganimet için boştur; 2,60'a ancak 2,25 m ve üstü yetişir.

## On şatonun engelleri

Şato numaraları `docs/satolar.md` sırasıdır. Düzenekler `obstacles/`, süsler `decor/`, taşınanlar `props/` içindedir.
Boyla ilgili düzeneklerin başlangıç noktası **yerdedir**: y = 0'a koyunca tutacakları tam 2,55 m'ye (`HIGH_REACH`) gelir. Uzun oyuncunun tuttuğu her şeyin ucunda aynı kırmızı topuz vardır. Aşağıdaki "açık" değerleri yerel eksendedir; kapalı hal 0'dır.

| Şato | Model | Hareketli parça ve kullanım |
|---|---|---|
| 2 | `goose_coop` | `coop_door`: `position.y` 1,05 yukarıda (açık), 0,06 inik. `coop_latch`: `rotation.z` = 1,2 çekilmiş |
| 2, 3 | `floor_creaky` | `plank_1..4`: basılınca `rotation.x` ile en çok 0,04 oynar |
| 3 | `bell_great` | `bell`: `rotation.x` ±0,3 sallanır. `clapper` onun altındadır, çana göre ±0,42 sallanır |
| 3, 8 | `cuckoo_clock` | Arkası duvara. `shutter`: `rotation.x` = -1,7 açık. `bird_spring`: `scale.z` 1 içeride, 3 dışarıda. `cuckoo` kuşu y = 2,385, z = 0,06 + 0,30 x ölçek. `pendulum`: `rotation.z` |
| 4, 9 | `portrait_watcher` | Arkası duvara, gözler 1,75 m'de. `eye_left` / `eye_right`: x ±0,05, y ±0,02 kayar. `mouth`: y -0,06 açık. Örtülünce aynı yere `portrait_drape` |
| 4 | `chandelier`, `candelabra_floor` | `flames` gizlenince söner |
| 5, 7 | `glass_case`, `glass_case_ice` | Eşya y = 1,00 tablasına. Kaidesi `furniture/pedestal` ile aynıdır, oyunda kaide seviyeden gelir. `glass_frame`: tepsi ve çerçeve, hep yerindedir. Kırılınca `glass` silinir, aynı yere `glass_broken` konur |
| 5, 10 | `voice_door_low`, `voice_door_high` | `wall_doorway` ile aynı duvar. `voice_door_leaf`: `rotation.y` = -1,6 açık. `mouth`: y -0,15 ağzı açık. `eye_*` gözbebeği, `rotation` ile bakar; `lid_*` kapak, `rotation.x` = 1,12 kapalı |
| 6 | `voice_door_pirate` | Aynısı; tek gözlü, sakalı çenesiyle oynar |
| 5 | `gong_stand` | `gong`: `rotation.x` |
| 6, 9 | `parrot_cage` | Papağan y = 1,52'deki tüneğe. Örtülünce aynı yere `parrot_cover` |
| 6 | `tide_gauge` | `marker` (korsan ördek): `position.y` = su yüksekliği. Mavi çizgi 1,80, kırmızı 2,05 m |
| 7 | `wind_face` | Başlangıç noktası ortasıdır, çarpışması yoktur. `cheeks`: üflemeden önce `scale` 1,25. `mouth`: üflerken büyür |
| 7 | `ice_bridge`, `ice_pillar` | Köprü 4 m'de bir -Z'ye dizilir, üst yüzü y = 0,02 |
| 8 | `music_box` | `crank`: `rotation.x`, 0 iken topuz 2,55'te. `dancer`: `rotation.y` |
| 8, 10 | `height_gate` | `height_bar`: `position.y` = istenen boy (çubuğun altı). `gate_left`: `rotation.y` = 1,6, `gate_right`: -1,6 açık. `bar_pole`: kapı açılınca yukarı kalkar; üstünde bekçi baykuş durur (`keeper`, `keeper_head`, `wing_*`, `eye_*`, `lid_*`: `rotation.x` = 1,42 kapalı). Önündeki giriş: `gate_frame`, `gate_stars`, sırayla yanan `bulbs_a` ve `bulbs_b`. Yazı alanı: 1,0 x 0,2 m, ortası (0; 3,34; 0,61) |
| 9 | `vent_lever` | `lever`: `rotation.x` = 1,2 çekilmiş. `fan`: `rotation.z` döner |
| 9 | `cauldron` | `brew`: sıvının yüzeyi |
| 10 | `floor_gold_large` | Üst yüzü y = 0,03. Çevresine `gold_pile_*`; üstlerine tırmanılabilir |

Bütün şatolar: `wall_safe`, sahibin duvar kasası. Arkası duvara, başlangıç noktası tabanının ortasıdır. `safe_dial`: `rotation.z` çevrilir, `safe_door`: `rotation.y` = -1,9 açık. İçine `loot/gold_stack` konur, anahtarı `props/safe_key` yatıktır: belde +X ucundaki halkasından asılır.

Aynalar (`decor/mirror_*`, `hideout/mirror_crew`, `hat_rack`): `mirror_glass` camdır, başlangıcı ortası, +Z'si yüzüdür; `visuals/mirrors/` onu canlandırır. `badge`: şatonun arması, `wick_1..2`: mum alevleri, `glow`: ampullü çerçevenin ışığı.

Yemler: `milk_bottle` (kedi), `corn`, `corn_sack`, `corn_scattered` (kaz), `biscuit`, `biscuit_tin` (papağan), `fish`, `fish_bucket` (penguen). Örtü `cloth_folded`; ıslak bez `cloth_wet` (`Head` kemiğine), kovası `cloth_bucket`.

## Hırsızların üssü

Tasarımı `docs/us.md`, modelleri `hideout/` içindedir. Üstüne bir şey konan yerler boş `Node3D` düğümleridir: `model.find_child("slot_1", true, false)`. Konan şeyin taban ortası düğüme gelir. Durak mobilyalarının çarpışması vardır, gözlerin önü açıktır; üstlerine konanların çarpışması yoktur.

| Model | Yerleri ve kullanımı |
|---|---|
| `map_table` | `slot_1..10`: 1. şatodan 10. şatoya, parşömendeki yolun sırasıyla, en az 0,50 m arayla. Seçilen maketin yanına `map_flag` |
| `workbench` | `slot_1..4`: `upgrade_<geliştirme>` modelleri, 0,46 m arayla |
| `tool_shelf` | `slot_1..4` üst sıra, `5..8` alt sıra; göz 0,52 x 0,52 m |
| `van_shelf` | Üstü y = 0'dadır, arkası z = 0'da kamyonete dayanır. `slot_1..5`, 0,32 m arayla |
| `hat_rack` | `slot_1..5`: şapka olduğu gibi konur. Tepesinde küçük ayna |
| `mirror_crew` | Ekip aynası; duvara yaslanır |
| `trophy_wall` | Arkası duvara. `slot_1..5` üst, `6..10` alt sıra: `trophy_<şato kimliği>` |
| `dart_board` | Arkası duvara. `bull`: tahtanın yüzünün ortası, y = 1,73. Oku çarpışması tam çizilen yüzde durdurur. `at = bull.to_local(isabet)` ise puan `DartFace.score(Vector2(at.x, at.y))`. `dart_line` 2,37 m uzağa |
| `dart` | Ucu başlangıç noktasındadır, `look_at` ile -Z'ye uçar. Tüyü `player_color` malzemesidir |
| `card_table` | `seat_1..4` (+Z, +X, -Z, -X; masaya bakar), `hand_1..4` oturanın kâğıtları, `pile` orta, `deck` kapalı deste |
| `card`, `card_deck` | Yatıktır, kâğıdın başı -Z'ye bakar. Yüzü `CardFace.apply(card, rank, suit)`; ekran aynı dokudan `CardFace.region(rank, suit)` ile çizer. Sayılar `Cards.rank` ve `Cards.suit` ile aynıdır |
| `score_board` | Arkası duvara. `text`: 0,80 x 0,42 m yazı alanının sol üst köşesi |
| `mill_gears`, `millstones` | Kanat mili `t` radyan dönünce dişler `wind_shaft.rotation.z = t`, `main_shaft.rotation.y = 2 t`, `lay_shaft.rotation.x = -6 t`, `runner_stone.rotation.y = 3 t` ile birbirine geçer. İkisi de döndürülmeden durur, taşlar dişlilerin tam 4,60 m doğusundadır (+X) |
| `chandelier_long` | `props/` içinde; `chandelier` ile aynıdır, zinciri 4 m uzundur |

Kapı açan özel eşyalar `loot/` içindedir: `invitation`, `pirate_map`, `dragon_key_1..3`. Anahtarın parçaları 0,36 m arayla yan yana konunca tek anahtar olur. Yüksek rafta öne yakın dursunlar: yerden bakan yalnızca üst yarılarını görür.

## Canlılar

- Kuşlar (`goose`, `goose_captain`, `cuckoo`, `parrot`, `penguin`): `Hips, Chest, Neck1.., Head, Beak` (alt gaga), `Tail, LeftWing, LeftWingTip` ve thief ile aynı bacak adları. Kanatlar kapalı duruştadır.
- `toy_soldier`: thief ile aynı iskelet ve `Key` (Y ekseninde döner). Borusu `toy_trumpet`.
- `ghost`: `Hips, Chest, Head, Jaw, Trail1-3` ve kollar. `mimic`: `Lid, Tongue1-4, LeftEye, RightEye`; kapalıyken `hide_chest` ile aynı görünür.
- `dragon`: kedi düzeni ve `Neck1-4, Jaw, Tail1-6, LeftWing1-3`. Boynu dik 3,3 m, uzunluğu 7 m.
- Hayvanların boyası ortak palette değil, kendi dokusundadır: `textures/pelt_<ad>.png`. `mouse` iskeletsizdir, kolu ayrı parçadır (`mouse_arm`).
- İnsanların ve şapkaların kumaşı, teni ve saçı da kendi dokusundadır (`pelt_thief`, `pelt_owner*`, `pelt_hat_*`). Hırsızın boyanan çizgileri aynı dokuyu `player_color` malzemesinden okur: renk, örgünün üstüne çarpılır.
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

`_build/` Godot tarafından okunmaz (`.gdignore`). Model `.glb` dosyasını elle değiştirme, betiği değiştir. `wall_crawl` ve `wall_gap` KayKit duvarından kesilir, kapı kanadı KayKit kemerinin içine konur, pencerelerin taş çerçevesi KayKit duvarına eklenir; bu yüzden sıra önemlidir:

```
pip install bpy numpy pillow
npm install --prefix ~/.cache/castlecrime meshoptimizer@1.3.0
python assets/_build/import_kaykit.py <dungeon-remastered klonu> <furniture-bits klonu>
python assets/_build/build_models.py [ad ...]
python assets/_build/make_catalog.py
```

İki parçanın yüzleri aynı düzleme gelmesin, arada en az 3 mm kalsın; yoksa iki renk ekranda kırpışır. `tests/test_flicker.gd` bütün modellerde bunu denetler.

**Duvar taşları:** KayKit'in her panele yapıştırdığı on bir kutu taşın yerini `masonry.py`'nin yuvarlak köşeli taşları aldı. Her taş ikinci doku koordinatında duvar örgüsünün hangi gözünde durduğunu söyler; oyunda gölgelendirici onu sıvası dökülmüş bir göze geçirir (`visuals/README.md`, sıvanın altındaki taşlar). Taşlar uzak basamaklar gibi dosyanın sonradan eklenen kısmıdır: `glb_tools.load` ikisini de söker. Duvarı `build_models.py` ile yeniden üretince kendiliğinden dizilirler; başka bir yolla değiştirdiysen `python assets/_build/masonry.py <ad>` çalıştır.

**Uzaktan görünen sade hâller:** her modelin dosyasında, uzaklaştıkça sırayla kullanılan daha az üçgenli hâlleri de durur. Godot'nunkiler bu çizimlerde işe yaramıyordu: yüzeyler düz renkli, köşeler keskin olduğu için birleştiremiyor, model 25 metreye kadar bütün üçgenleriyle çiziliyordu. Bizimkileri `far.mjs` hesaplar: modeli her uzaklıkta beş yandan küçük bir resme çizer, sadesi ile tam hâlinin resmi ayırt edilmiyorsa onu seçer; parmaklık ve zincir gibi inceler bu yüzden kaybolmaz. Modelin kendisi değişmez, hâller dosyanın sonuna eklenir, içeri alınırken `far_steps.gd` takar (`.glb.import` dosyasındaki `import_script`). Yukarıdaki iki betik bunu kendisi yapar. Modeli başka bir yolla değiştirdiysen `python assets/_build/far.py assets/<klasör>/<ad>.glb` çalıştır, sonra `--import`; unutursan `test_far_steps` söyler. Kemikli modellerin hâllerini Godot çıkarır. Her sapı tek tek görünen örgülerin (`floor_straw_mat`, `hay_bale`) sade hâli yoktur. Sadesi uzakta göze batanlar (olukları kaybolan tahta döşemeler, ayna camı) `far.mjs` içindeki `WHOLE`dadır, hep tam çizilir.

Betikler: `props.py` ortak eşyalar, `characters.py` insanların ortak kemikleri ve eli, `folk.py` onların kumaşı, teni ve saçı, `burglar.py` hırsız, `owners.py` şato sahibi ile on geceliği, `headwear.py` beş şapka, `nutcracker.py` kurmalı asker, `creatures.py` hayalet ve sandık, `cats.py` kediler, `birds.py` kuşlar, `dragon.py` ejderha, `mouse.py` fare, `pelt.py` hayvan derisi, `castle_*.py` şatoların düzenekleri, `hideaways.py` saklanma yerleri, `furnishings.py` her şatoda duran büyük mobilyalar ve eşleri, `stoves.py` ve `hearths.py` her şatonun kendi ocağı ile şöminesi, `shelf_friends.py` raflardaki küçük şeyler, `joinery.py` masa, sandalye, çekmeceli dolap ve raf, `upholstery.py` koltuk ve yataklar (mavi yerleri şatonun kumaşı olur), `cellar.py` fıçı, kasa, sandıklar ve ganimet çuvalı, `clockworks.py` kule saati, sarkaç, dişliler ve dişli tezgâhı, `toys.py` oyuncaklar, `alchemy.py` kazan, imbik, iksirler, ejderha kemeri ve altın yığınları, `seafaring.py` top, gülle, kayık, çapa ve dümen, `music_room.py` çalgılar ve şövale, `winter.py` sarkıt, kardan adam ve kar yığını, `garden.py` ağaçlar, çalı ve kuyu, `farm.py` saman, çit, korkuluk ve yalak, `entrance.py` kapı kanadı ve duvar meşalesi, `stonework.py` sütunlar ve taş korkuluklar, `railings.py` dokuz şatonun kendi korkuluğu, `room_doors.py` on şatonun oda kapısı, `doorcases.py` kapıların çerçevesi ve hazine tacı, `windows.py` pencerelerin taş çerçevesi, `ironwork.py` zindanın parmaklıkları ile hücre kapısı, `masonry.py` duvarın sıvasından çıkan taşlar, `heraldry.py` sancaklar ve kalkanlar, `rugs.py` kilimler, `pegs.py` duvara asılanlar, `trinkets.py` her şatonun kendi iki duvar süsü, `hangings.py` tavandan sarkanlar, `litter.py` yere dökülenler, `heaps.py` duvar dibindeki yığınlar, `floor_works.py` odaların ortasına serilen hasır, minder, taş döşeme ve kapaklar, `hall_floors.py` büyük salonların kadranı, mermer yıldızı, simya dairesi ve oyun örtüsü, `pillar_wraps.py` salon sütunlarının süsü, `room_things.py` odanın köşesinde duran giysi, bavul, gülle, oyuncaklar ve zindandaki çukur, `sea_things.py` denizin bastığı mahzenin mercanları, `lines.py` duvardan duvara ipler ve onlara dizilenler, `museum.py` tavana asılı balina, zeplin, gezegenler ve ejderha iskeleti, `sideboard.py` tabak, yemek, mum, şişe, kitap ve yastık, `handy.py` elde taşınan eşyalar, `gallery.py` vitrinler, gong ve gözleri oynayan tablo, `van.py` kaçış minibüsü ile şoförünün kasketi, `loot.py`, `treasure.py` ve `hoard.py` ganimetler, `gilding.py` hepsinin işçiliği (altın kaplama, oyma, taş, boncuk, çıta), `entry_items.py` kapı açan eşyalar, `talking_doors.py` konuşan kapılar, `height_gate.py` boy kapısı, `contraptions.py` guguklu saat, müzik kutusu, papağan kafesi ve duvar kolları, `alarms.py` büyük çan, su cetveli ve üfleyen bulut, `strongroom.py` sahibin kasası ve anahtarı, `mirrors.py` aynalar, `colliders.py` çarpışma. Ortak gereçler: `shapes.py` parçaları birleştirir, `glyphs.py` rakam ve harf çizer, `glb_tools.py` model dosyasını okuyup yazar. Üs: `hideout.py` duraklar, `mill.py` değirmen, `game_corner.py` kart masası ve kâğıtlar, `playroom.py` şapka askısı, dart, kara tahta, soygun panosu ve un çuvalları, `trophies.py` hatıra duvarı, `keepsakes.py` on şatonun hatıraları, `gadgets.py` geliştirme eşyaları ve radyo.

`treasure_art.py` ganimetin dokusunu (`textures/treasure.png`) boyar: altta altın, gümüş, taş ve kumaş tonları, üstte tablolar, küre, porselen, saat yüzü. Yanındaki `treasure_finish.png` parlaklığı, `treasure_glow.png` taşların ve alevin kendi ışığını taşır; böylece altını, sırı, kumaşı ve taşı olan bir model tek malzemedir ve tek seferde çizilir. Rengi değiştirmek için doku yeter, model yeniden üretilmez. Şeritlerden boyanan modelin dokusu küçültülmeden okunur (`far_steps.gd` içeri alırken ayarlar): küçültülmüşünde komşu şeritler karışır, uzaktaki ince altın griye dönerdi. Tablo, küre ve saat yüzü gibi resimli modellerinki küçültülür. Ganimetin ölçüsü `SIZE` tablosundadır, model her zaman tam o ölçüye getirilir: raflar ve çarpışma kutusu ona göredir, rastgele değiştirme.

`cards.py` iskambil kâğıtlarının dokusunu çizer. Resimli kâğıtlardaki yüzler oyunun kendi modelleridir; onlar değişince elle çalıştırılır.
