# Şatoların planı

Engeller ve gün sırası [docs/satolar.md](../../docs/satolar.md) içindedir; burada o engellerin nereye, neden konduğu var. Bütün sayılar varsayımdır [V]. Çizimler plandan üretilir: `godot --headless --path . --script res://levels/dev/export_plan.gd`

## Her şatoda geçerli

- **Boy gerekir:** Normal boyla alınabilenler beş kişilik hedefin en çok %36'sıdır (`CastleTuning.LOOT_EASY_MAX`). Tek kişiye yeter, iki kişiye bile boy vermeden yetmez.
- **Yükseklik kişi sayısına göredir:** Plandaki raf ve tablo yükseklikleri iki kişiliktir. `Level.players` arttıkça duvarda yükselirler (`HeightRules.needed_height`), tek kişide normal boya inerler. Yanlarında üstüne çıkılacak mobilya, yukarıda uzanılacak balkon yoktur.
- **Yüksek odalar:** Her şatoda iki kat yüksek odalar vardır (planda bir üst katta küçük harf). En değerli eşyalar orada asılıdır; kalabalık ekipte birkaç arkadaşın boyunu ister. Alçak odada raf tavana kadar yükselir.
- **Kasa:** Her şatoda bir tane (`safe(oda, duvar, yer)`), iki kat yüksek bir odada, en yüksek raflarla aynı yükseklikte. Külçesi (`SAFE_LOOT`) şatodaki toplamın onda biridir, öteki eşyalar kalanı paylaşır. Yatak odasında olmaz: anahtar oradan çalınır, kasaya yürünür. Önünü kesen mobilya yoktur.
- **Çıkmaz yok:** Zindan ve bilerek seçilenler dışında her odanın en az iki çıkışı, içeride en az bir saklanma yeri vardır.
- **Boysuz yol var:** Kilitli kapıların arkasına daha uzun bir yoldan ya da anahtarla da varılır.
- **Dev kurtulabilir:** En yüksek rafların altındaki 5,80 m'lik oyuncu, sahip uyanınca boyunu geri verip yakındaki bir dolaba yetişir (`tests/test_giant_escape.gd`). Yetişemiyorsa odaya dolap konur ya da sahibin yolu uzatılır: 1, 4, 6 ve 10. şatoda yatak odasının, 1. şatoda yemek odasının, 9. şatoda seranın bir çıkışı dar yarıktır, kısalar geçer, sahip geçemez.
- **Süsler:** Her şatonun `assets/decor/` süsleri plandaki `_decor()` işlevindedir. Kapı önlerini, dolaplara ve raflara giden yolu kapatmazlar; üstüne çıkılabilecek alçak süs boy isteyen rafın yanına konmaz. Dişliler yan yana, dişleri birbirine geçecek uzaklıkta asılır. 8. şatoda boy cetvelleri boy ölçer kapıların yanındadır.
- **Uzun oyuncu sığar:** Boyu 4,5 m'ye kadar olan oyuncu, çömelerek, sahibin gezdiği her odaya girer. Alçak geçitlere yalnızca 1,60 m ve altı, çömelerek girer; arkadaşına 35 cm veren oyuncu 1,50 m kalır ve geçidi açmış olur.

## Şatolar

| Gün | Biçim | Kısa yol ve uzun yol |
|---|---|---|
| [1. Miskin Kedi](castle_01.svg) | Tek kat; salon ve servis koridoru bir halka, yanında iki kat yüksek kış bahçesi | Hazine kapısında kedi; arkadan, sahibin yatak odasından alçak geçit |
| [2. Kaz Malikânesi](castle_02.svg) | Ortası kaz avlusu olan U; samanlık ile üst odalar yukarıda bir halka | Avlu ve gıcırdayan koridor kısa, ahır ve odalar sessiz. Kısalar kümesin alçak geçidinden girer |
| [3. Saat Kulesi](castle_03.svg) | Üç katlı makine boşluğunu saran balkonlar, dışında sur yolu | İki merdiven, tepede çan; kırık korkuluklardan aşağı atlanır |
| [4. Portreler Köşkü](castle_04.svg) | İç bahçeyi saran dört galeri, çift merdivenli salon, üst kat galerisi | Galeriler kısa ama tablolu, iç bahçe, üst kat ve arka odalar dolambaçlı |
| [5. Opera Şatosu](castle_05.svg) | İki katlı salon, sahne, localar; sahnenin altı ve üstündeki ışık köprüsü | Hazineye kulisteki kalın sesli kapıdan veya sahne ve kostüm odasından; sahne altından görünmeden geçilir |
| [6. Korsan Kalesi](castle_06.svg) | Avlunun altında su basan mahzen, beş merdiven, üstte sur yolu | Hazineye sesli kapıdan veya su çekilince mahzenden; iskeledeki kaçakçı tüneli mahzene çıkar |
| [7. Buz Şatosu](castle_07.svg) | Avlunun iki yanında iki bina, üst katta köprü, altta donmuş mağara | Karşıya penguenlerin tıkadığı kapıdan, rüzgârlı köprüden veya mağaranın dar yarığından; balkonlardan avluya atlanır |
| [8. Oyuncak Şatosu](castle_08.svg) | Tören alanının çevresinde rüzgârgülü gibi odalar, üst katta yarım halka | Hazineye 1,60 m'lik kapıdan veya bebek evindeki guguk kuşunun önünden; tren tünelinden yalnız kısalar geçer |
| [9. Simyacı Şatosu](castle_09.svg) | Basamak basamak kayan plan, altta üç odalı mahzen, üstte gözlemevi | Mahzen ve laboratuvar sisli; hazinede sandıklardan biri ısırır |
| [10. Ejderha Şatosu](castle_10.svg) | Üç katlı salonu saran iki halka, tepede gözcü kulesi | Hazineye kalın sesli kapıdan veya boy ölçer kapıdan (anahtarı sahibin odasında) |

### Büyüklük

Süre, yolu bilen ve hiç oyalanmayan bir ekibin hedefi arabaya koyması: en iyi hâl, gerçek oyuncu değil. Dolaşma, tek kişinin bütün odaları yürüyerek görmesi. 31 Aralık 2026'da plandan ölçüldü. Kasadaki külçe yığını sayılır, anahtarını sahibin belinden çalmanın süresi sayılmaz.

| Şato | İç alan, m² | Oda | Eşya | 5 kişi, sn | Hedefe yeten eşya | 2 kişi, sn | Dolaşma, sn |
|---|---|---|---|---|---|---|---|
| 1 | 1.872 | 17 | 45 | 56 | 16 | 60 | 74 |
| 2 | 1.648 | 16 | 39 | 62 | 12 | 79 | 98 |
| 3 | 2.816 | 23 | 46 | 79 | 16 | 85 | 128 |
| 4 | 2.080 | 19 | 47 | 76 | 18 | 76 | 106 |
| 5 | 3.072 | 22 | 43 | 72 | 15 | 56 | 138 |
| 6 | 2.272 | 16 | 44 | 66 | 16 | 76 | 104 |
| 7 | 2.192 | 20 | 46 | 73 | 17 | 85 | 140 |
| 8 | 2.240 | 17 | 45 | 70 | 17 | 62 | 89 |
| 9 | 2.576 | 18 | 45 | 71 | 18 | 68 | 116 |
| 10 | 3.904 | 22 | 46 | 72 | 20 | 71 | 129 |

## Giriş eşyaları

Bazı şatoların kapısını açan özel eşyalar (`HideoutCatalog.TREASURES`) önceki şatolarda, en değerli eşyalarla aynı yükseklikte, kendi raflarında durur: 2, 3, 4 ve 5 kişide 2,65, 3,60, 4,45 ve 5,80 m boy ister, tek kişide 1,80 m. Hepsi iki kat yüksek odalardadır. Değerleri 0'dır, hedefe ve ganimet toplamına girmezler. Altlarındaki dev, sahip uyanınca saklanmaya yetişir.

| Eşya | Yeri |
|---|---|
| `invitation` | 2. şato, çalışma odasının doğu duvarı |
| `pirate_map` | 4. şato, kütüphanenin doğu duvarı |
| `dragon_key_1` | 7. şato, hazine odasının kuzey duvarı |
| `dragon_key_2` | 8. şato, tören alanının güney duvarı, askerlerin önünde |
| `dragon_key_3` | 9. şato, büyük laboratuvarın güney duvarı |

## Üs

[Eski Değirmen](hideout.svg) iki soygun arasında gezilen evdir ([docs/us.md](../../docs/us.md)). Değirmen (12 x 12 m, 11,75 m yüksek) ile oyun köşesi tek mekândır, beş kişinin bütün boyunu alan 7,25 m'lik dev orada dik gezer. Alçak atölye tezgâh ile aletlerin, üstündeki yatakhane yatakların yeridir; yatakhanenin kırık korkuluğundan değirmene atlanır. Avlunun çiti alçaktır, ardında 12 m yüksek görünmez duvar vardır; arabanın çıktığı yerde çit yoktur, duvar yine vardır. Oyuncular kamyonetin iki yanında, yüzleri kapıya dönük doğar: ilk karede kule ve kanatlar bütün görünür. Kanatların mili kulenin güney yüzünden girer, odanın ortasındaki dişlileri, onlar da yerden 3,1 m yukarıdaki yan mille taşları döndürür; dişliler, taşlar ve duvar bu yüzden birbirine göre kıpırdatılmaz.

Her durak bir `STATION` noktasıdır: +Z oyuncunun durduğu yana bakar, `settings.size` ayrılan yerdir (en, derinlik; duvardakilerde en, boy). Konum masa ve rafta üst yüzün, duvarda ayrılan yerin ortasıdır. Mobilya `model` alanındadır; üstüne konacakların yeri modelin `slot_1`, `slot_2`... düğümleridir. O yere başka mobilya konmaz (`tests/test_hideout.gd`).

| `tag` | Yeri | `size` | Modelin düğümleri ve ek ayar |
|---|---|---|---|
| `map` | Değirmende, kapının tam karşısındaki masa | 2,4 x 1,2 | `slot_1..10` |
| `bench` | Atölyenin tezgâhı | 2,0 x 0,6 | `slot_1..4` |
| `rack` | Atölyede, avlu kapısının yanındaki raf | 2,2 x 0,5 | `slot_1..8` |
| `dart` | Oyun köşesinin kuzey duvarı; konum tahtanın yüzünün ortası, 1,73 m | 1,08 x 1,08 | `bull`. `line`: atış çizgisinin tahtanın yüzüne uzaklığı, 2,37 m |
| `scores` | Dart tahtasının yanındaki kara tahta | 0,8 x 0,42 | `text`: yazının sol üst köşesi |
| `cards` | Oyun köşesinin ortasındaki masa | 1,0 x 1,0 | `hand_1..4`, `pile`, `deck`. `seats`: dört sandalyenin yeri, oyun sırasıyla (saat yönünün tersi), `seat_1..4` ile aynı |
| `trophies` | Oyun köşesinin doğu duvarı | 3,2 x 2,37 | `slot_1..10` |
| `hats` | Değirmende, giriş kapısının yanındaki askı | 1,86 x 1,74 | `slot_1..5` |

## Her gece başka ganimet

`Level.night_seed` 0 değilse `LevelLayout.shuffle_loot` eşyaların yerini değiştirir ve gecenin gözdesini seçer. Host sayıyı her lobide ve yola çıkışta seçer (`EventBus.night_rolled`), her makine aynı şatoyu kurar. Planda bir şey yazmak gerekmez:

- Noktalar ve `id` değerleri değişmez, yalnızca üstlerindeki eşya değişir. Plandaki eşyaların hepsi her gece şatodadır.
- Eşya kendi yükseklik katında kalır: normal boyla alınanlar, bir arkadaş isteyenler (plan 2,20-2,40), en yukarıdakiler (2,65 ve üstü). Boysuz alınabilen değer bu yüzden sabittir.
- Yalnızca aynı türden yerler değişir: küçük raf ve mobilya üstü, büyük raf, tablo, vitrin, yer. Yeni yerine sığmayan (mobilyadan taşan, kapıya ya da süse değen) eşya yerinde kalır.
- Kasadaki külçe hep kasadadır ve gözde seçilmez.
- Gözde, en yukarıdakilerden, şatoda eşi olmayan bir eşyadır. Payı `STAR_VALUE` olur, ötekiler o kadar azalır: toplam aynı kalır.
- `test_night_loot.gd` on şatoyu altı ayrı gecede, 1-5 kişiyle denetler.

## Noktalar

```gdscript
for m in level.markers(LevelMarker.Kind.LOOT):
	print(m.id, m.tag, m.position, m.value, m.needed_height())
for m in level.tagged(LevelMarker.Kind.HAZARD, &"cat"):
	print(m.position, m.zone, m.settings)
```

| Tür | `tag` | Diğer alanlar |
|---|---|---|
| `LOOT` | `assets/loot/` model adı | `value`, `large`, `fragile`, `star` (gecenin gözdesi). Konum tutulan yerdir, taban 15 cm altındadır |
| `TREASURE` | `assets/loot/` model adı (yukarıda) | `value` 0. Konumu `LOOT` gibidir; kişi sayısı değişince o da yer değiştirir. Üste zaten varsa eşya konmaz, raf boş kalır |
| `SAFE` | `safe` | Konum içindeki külçenin altı, +Z odaya bakar; kasanın kendisi `model` alanındadır. `settings.loot`: külçenin `LOOT` kimliği. Kişi sayısı değişince ikisi birlikte yer değiştirir |
| `TOOL` | `milk`, `corn`, `biscuit`, `fish`, `cloth`, `wet_rag`, `key` | Konumu `LOOT` gibidir |
| `HIDE` | `chest`, `bed`, `wardrobe`, `curtain` | `max_height`; model noktanın çocuğudur, +Z çıkış yönüdür |
| `HAZARD` | `core/castles.gd` etiketi | `path`, `zone`, `settings` (aşağıda), `model` |
| `SWITCH` | Bağlı olduğu engelin etiketi | 2,55 m'de. `settings.hazard`: engelin `HAZARD` kimliği |
| `DOOR` | `door`, `wide`, `crawl`, `gap`, `cell` | `opening`, `room` = "a\|b". Kanat yoktur; +Z tarafına, `a` odasına açılır. Kilitliyse `settings.lock` engelin etiketidir |
| `LIGHT` | `torch`, `chandelier`, `fireplace` | Konum alevin yeridir, +Z odaya bakar |
| `OWNER_BED` | `owner` | Konum yatağın ayak ucudur; yatak `model` alanındadır |
| `PATROL`, `PLAYER_SPAWN`, `CELL` | | Konum ve yön |
| `STATION` | Durağın adı (yukarıda) | `settings.size`, `model`; yalnızca üste vardır |

`zone` ve `path` şatonun eksenlerindedir, noktaya göre değildir.

| Engel | `settings` ve yerleşim |
|---|---|
| `geese` | `coop`: kümesin içi (AABB). `path` avludaki tur, `zone` bekledikleri avlu |
| `cuckoo` | `zone` girilince öter; kapağı saatle aynı yerdeki `SWITCH` |
| `portrait` | Konum gözleri, `zone` gördüğü yer |
| `ghost` | `path` gezdiği halka. Her avize bir `SWITCH`: `room` ve `light` (`LIGHT` kimliği) |
| `glass` | `loot`: vitrindeki eşyaların `LOOT` kimlikleri; konum camın altı |
| `voice_door` | `voice`: `deep` veya `thin` |
| `tide` | `zone` suyun dolduğu yer, yüksekliği suyun derinliği |
| `parrot` | Konum kafes; örtüsü üstündeki `SWITCH` |
| `creaky_floor`, `gold_floor` | `zone` ses çıkaran döşeme |
| `wind` | `zone` köprü; noktanın +Z yönüne eser, sütunların o yanı korunaklıdır |
| `penguins` | `path` gezdikleri yer, `zone` avlu; sürü geniş kapının önünde başlar |
| `soldiers` | `path` tören turu, `zone` gördükleri alan; müzik kolu bir `SWITCH` |
| `height_gate` | `height`: istenen boy, metre |
| `fog` | `zone` yüksekliği sisin üstüdür; havalandırma kolu bir `SWITCH` |
| `mimic` | Konum ve yön; gerçek `chest_gold` yanında durur |
| `dragon` | `zone` duyduğu salon |

## Kullanırken

- Eşya değerleri `Level.day` gününün ganimetine ölçeklenir. Sahneyi ağaca eklemeden önce `day` alanını yaz.
- `Level.players` da aynı yerde yazılır. Sonra değişirse `EventBus.crew_size_changed` ile raflar yer değiştirir ve `castle_heights_changed` yayılır.
- `id` ve düğüm adları her makinede aynıdır. Plan değişirse değişir; kayda `id` yazma.
- Soygunu başlatmadan ve yol sormadan önce `await level.wait_navigation()` bekle.
- Yürünebilir alan `level.nav_region` içindedir (sahip ölçüsü, alçak geçide girmez). Küçükler için `level.bake_navigation(0.25, 0.75)` sonucunu ayrı bir haritada kullan.
- `level_extraction` grubundaki `Area3D`, kamyonetin kasasını ve önünü kaplar.
- `level_driver_door` grubundaki `Marker3D`, şoför kapısının dibindedir (sürücünün solu, doğu yanı); +Z yüzü dışarı bakar. Önü boş kalmalı, gün oradan bitirilir.
