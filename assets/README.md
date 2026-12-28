# assets/: modeller

Bütün modeller: [ASSET_LISTESI.md](ASSET_LISTESI.md). Lisanslar: [LISANSLAR.md](LISANSLAR.md).
Hepsini görmek için `assets/showcase/showcase.tscn` sahnesini aç (sağ/sol ok: bölüm, yukarı/aşağı ok: oyuncunun boyu).
Test: `tests/run.sh test_assets`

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
- `structure/`, `furniture/`, `hide_spots/`, `vehicles/` modellerinin durağan çarpışması hazırdır (katman 1). Halılarda, ateşte ve perde kumaşında yoktur.
- `stairs_2m` ve `stairs_4m` basamakları 20 cm yüksek, 30 cm derindir; oyuncu gövdesi bu ölçüde denendi. -Z yönüne çıkar. `stairs_rail_*` aynı z konumunda, x = ±1,43'e konur.
- `bookcase_tall` rafları 0,10 / 0,60 / 1,10 / 1,60 / 2,10 / 2,60 m'dedir. 1,10 ve 2,60 rafları ganimet için boştur; 2,60'a ancak 2,25 m ve üstü yetişir.

## Etkileşim

- `loot/` ve `props/` çarpışmasızdır. `LootBody` altına model ve basit bir şekil koy; ölçüler `catalog.json` içinde.
- Yanınca ışık isteyen modeller (`candelabra_silver`, `chandelier`, `lantern`, `fireplace/fire`) kendiliğinden parlar ama ışık yaymaz; `OmniLight3D` eklenir.

## Animasyon ve oyuncu görüntüsü

- `thief` ve `owner` kemik adları Godot'nun `SkeletonProfileHumanoid` profilindedir, duruş T'dir. `cat` iskeleti: `Hips, Spine, Chest, Neck, Head, Tail1-4` ve her bacak için `LeftFrontUpperLeg, LeftFrontLowerLeg, LeftFrontPaw` düzeni.
- Boy değişimi: `BodyStretch.apply(skeleton, boy)`. Kemik aralarını açar, kalınlığı ve başı değiştirmez. Gövde animasyonlarında yalnızca dönüş izi kullanılırsa ikisi birlikte çalışır.
- Oyuncu rengi: `Body` ağında adı `player_color` olan malzemeyi kopyala, `albedo_color` ver.
- Şapkalar `Head` kemiğine bağlı `BoneAttachment3D` altında `position.y = 0.40` ile durur.
- `cat_sleeping` iskeletsizdir, uyuma animasyonu gelene kadar kullanılır.

## Modelleri yeniden üretmek

`_build/` Godot tarafından okunmaz (`.gdignore`). Model `.glb` dosyasını elle değiştirme, betiği değiştir:

```
pip install bpy numpy pillow
python assets/_build/build_models.py [ad ...]
python assets/_build/import_kaykit.py <dungeon-remastered klonu> <furniture-bits klonu>
python assets/_build/make_catalog.py
```
