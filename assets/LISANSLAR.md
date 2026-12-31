# Asset lisansları

| Kaynak | Lisans | Oyunda kullanılan | Alındığı yer |
|---|---|---|---|
| KayKit: Dungeon Remastered 1.0, Kay Lousberg | CC0 1.0 | `structure/`, `furniture/`, `props/` içindeki modellerin bir bölümü, `textures/dungeon_texture.png` | [depo](https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0), sürüm `b0ca9bd` |
| KayKit: Furniture Bits 1.0, Kay Lousberg | CC0 1.0 | `furniture/`, `props/` içindeki modellerin bir bölümü, `textures/furniturebits_texture.png` | [depo](https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0), sürüm `96d5930` |
| Projeye özel modeller | Projenin kendisi | Karakterler, bütün canlılar, `obstacles/`, `decor/`, `hideout/`, bütün ganimet, saklanma yerleri, araba, `textures/palette.png`, `textures/cards.png`, `textures/treasure*.png` | `_build/` betikleriyle üretildi |

Her modelin kaynağı `catalog.json` içindeki `source` alanındadır. Paketlerin özgün lisans metinleri `licenses/` klasöründedir.
CC0 ticari kullanıma izin verir ve isim yazmayı zorunlu tutmaz; yine de jenerikte "KayKit, Kay Lousberg (kaylousberg.com)" yazmak iyi olur.

KayKit modellerinin ölçeği oyuna göre değiştirildi, dokuları ortak dosyaya bağlandı. `wall_doorway` kapıları yükseltildi; `wall_crawl` ve `wall_gap` KayKit duvarından kesildi. Tavan, çim, çit, kuyu, ağaç, kapı kanadı, meşale, sütun, korkuluk, pencere çerçevesi, sancak ve kilimler projede yapıldı, renkleri KayKit dokusundan gelir. `voice_door_*` ve `height_gate` modellerinin duvarı KayKit duvarıdır.

İskambil kâğıtlarının rakamları ve işaretleri `_build/glyphs.py` içinde çizilir, dışarıdan yazı tipi alınmadı. Resimli kâğıtlardaki yüzler projenin kendi karakterleridir.

## Yeni asset eklerken

1. Yalnızca CC0 ya da ticari kullanıma izin veren lisans. "NC" (ticari olmayan) ve lisansı belirsiz dosya girmez.
2. Yukarıdaki tabloya satır ekle, lisans metnini `licenses/` klasörüne koy.

## İncelenen, henüz kullanılmayan kaynaklar

| Kaynak | Lisans | Ne için |
|---|---|---|
| [Kenney Castle Kit](https://kenney-assets.itch.io/castle-kit) | CC0 | Şatonun dıştan görünüşü, surlar (70'ten fazla model) |
| [Quaternius Fantasy Props MegaKit](https://quaternius.com/packs/fantasypropsmegakit.html) | CC0, bir bölümü ücretsiz | Ek ganimet ve mutfak eşyası (toplam 211 model) |
