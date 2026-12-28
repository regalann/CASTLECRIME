# Şato planı

Zemin kat gri kutu olarak hazır: `levels/castles/castle_01.tscn`. Üst kat ve mahzen aşağıda planlı, henüz kurulmadı. Bu belgedeki bütün sayılar varsayımdır [V].

![Zemin kat](plan.svg)

Çizim plandan üretilir; planı değiştirince `godot --headless --path . --script res://levels/dev/export_plan.gd` çalıştır.

## Zemin katın fikri

- **Döngüler:** Servis koridoru ve Büyük Salon şatoyu iki yandan dolaşır. Zindan dışında her odanın en az iki çıkışı vardır, sahipten kaçan çıkmaza girmez. Hazine Odası'nın ikinci çıkışı yalnızca alçak geçittir.
- **Boy, ilk günden gerekir:** Normal boyla uzanılan 16 eşyanın toplamı 450, ilk günün hedefi 500. Boy isteyen 16 eşya 1985 eder. Toplam 2435, 5. günün hedefine (1660) yeter; 6. günden sonrası üst kat ister.
- **Dört basamak:** Yüksek eşyalar 2,00 / 2,20 / 2,45 / 2,65 m boy ister. 2,20 m aynı zamanda kediyi kaçıran boydur. 2,65 m için en az 80 cm toplanır, veren arkadaşlar iyice kısalır.
- **Alçak geçitler:** Açıklık 95 cm. Çömelince boyun %60'ına inildiği için 1,58 m ve altı sığar. Arkadaşına 35 cm verip onu 2,20 m yapan oyuncu 1,50 m kalır ve geçidi de açmış olur. Biri Merdiven Holü'nden Hazine'ye, biri Misafir Odası'ndan avluya çıkar.
- **Kedi:** Galeri'de, Hazine kapısının önünde uyur. Bugünkü sayılarla tek kişi yürüyerek sıyrılır, beş kişi birden yürürse uyanır. Çözümler: uzun arkadaş, sessiz geçiş, mutfaktaki iki sütten biri veya alçak geçit. Hazinenin yüksek eşyaları yine uzun birini kedinin yanından geçirir.
- **Sahip:** Merdiven Holü'nden iner; alçak geçidin ağzı da oradadır. Üst kat gelene kadar sahanlıkta uyur.
- **Zindan:** Yemek Odası ve koridora yakındır, kurtarma turu kısa sürer.
- **Saklanma:** 17 yer, zindan dışında her odada en az bir tane. Uzun oyuncu yalnızca 5 perdeye sığar.

## Ölçüler

| | |
|---|---|
| Kapı | 1,6 m en, 3,0 m yükseklik; 2,70 m oyuncu geçer |
| Tavan | 4,5 m; Büyük Salon ve Merdiven Holü 8,5 m |
| Üst kat zemini | 5,0 m |
| Eşya erişimi | uzanma noktası en çok 3,05 m, yatayda 1,35 m |
| Yüksek eşya | yanında 1,35 m içinde üstüne çıkılacak mobilya yok |

**Zıplama kuralı:** Uzanma yalnızca oyuncu yerdeyken sayılmalı. Normal boy 40 cm zıplayarak 2,60 m'ye uzanır ve 2,55 m'ye kadar olan yüksek eşyaları boy aktarmadan alır.

## Diğer sistemler nasıl kullanır

```gdscript
var level: Level = $Castle
for m in level.markers(LevelMarker.Kind.LOOT):
	print(m.id, m.tag, m.position, m.value, m.large, m.fragile, m.needed_height())
```

| Tür | Kullanan | Alanlar |
|---|---|---|
| `LOOT`, `MILK` | etkileşim | `tag`, `value`, `large`, `fragile` |
| `HIDE` | etkileşim, yapay zekâ | `tag` (chest, bed, wardrobe, curtain), `max_height`; yönü çıkış tarafıdır (+Z) |
| `DOOR` | etkileşim | `tag` (door, gate, cell, crawl), `opening`, `room` = "a\|b" |
| `CELL`, `PLAYER_SPAWN` | mantık, ağ | konum ve yön (+Z) |
| `CAT_BED`, `OWNER_BED`, `PATROL` | yapay zekâ | konum |

- Eşya değerleri `Level.day` gününün hedefine göre ölçeklenir. Sahneyi ağaca eklemeden önce `day` alanını yaz.
- `id` ve düğüm adları her makinede aynıdır. Plan sırası değişirse değişir; kayda `id` yazma.
- Gezinme haritası arka planda hazırlanır. Soygunu başlatmadan ve yol sormadan önce `await level.wait_navigation()` bekle (`navigation_ready` sinyali de var).
- Yürünebilir alan `level.nav_region` içindedir (sahip ölçüsü, alçak geçide girmez). Kedi için `level.bake_navigation(0.25, 0.75)` sonucunu **ayrı bir haritada** kullan.
- Duvarlar, zemin ve mobilya oda başına bir `StaticBody3D`, çarpışma katmanı 1.
- `Extraction` bir `Area3D`'dir (`level_extraction` grubu), arabanın çevresini kaplar.
- `level.room_at(konum)` odanın kimliğini verir.
- Görünen mobilyalar gri kutudur; modeller gelince `LevelLayout.block` satırlarının yerini alır, noktalar yerinde kalır.

## Sonraki katlar (plan)

**Üst kat, 5,0 m:** Merdiven sahanlığından girilir. Sahibin yatak odası Kütüphane'nin üstünde, en değerli küçük eşyalar başucunda. Büyük Salon'un boşluğunu çevreleyen balkon aşağıyı görür ve eşya aşağı atılabilir. Çalışma odası ve gözlem kulesi 2,65 m isteyen eşyaları taşır. İkinci iniş, Mutfak'a servis asansörü: yalnızca kısalar sığar.

**Mahzen, -4,0 m:** Kiler'deki kapaktan inilir. Şarap mahzeni, iki kişilik büyük fıçılar ve avluya açılan dar bir tünel. Loş, ayak sesinin yankılandığı kısa bir alan.
