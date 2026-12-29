# Hırsızların üssü

[E] Soygunlar arasında oyuncular bir üste toplanır: orada geliştirme yapar, bazı şeylerin kilidini açar, birbirleriyle oyun oynar; bazı şatolara girmek için eşya gerekir. [E] Sıradaki şato üsteki haritadan seçilir. [E] Soygunlar zordur ama abartılı değildir; her şey bir anda bitmez. Geri kalan ayrıntılar varsayımdır [V].

Fiyatlar ve etiketler `core/hideout_catalog.gd`, kasa `rules/hideout.gd`, akış `rules/run_state.gd` içindedir. Bu belge ile kod çelişirse kod geçerlidir.

## 1. Üs nedir

Şatolardan uzakta eski bir değirmen. Lobi ekranının yerini alır: oyuncular burada birinci şahıs dolaşır, konuşur, birbirine boy verir.

**Menü yoktur.** Her durak dokunulan gerçek bir eşyadır ve şatodaki gibi E ile kullanılır (`Interactable`). Yazıda ne olduğu, fiyatı, olmuyorsa nedeni durur.

| Durak | Ne yapılır |
|---|---|
| Harita masası | On şatonun küçük maketi durur, dokunulan gecenin şatosu olur. Kapalı olanın üstünde örtü vardır |
| Atölye tezgâhı | Kalıcı geliştirmeler; her biri kendi eşyasının başında alınır |
| Alet rafı | Geceye götürülecek aletler alınır ya da geri konur |
| Kamyonet | Arka kasasında bu gecenin aletleri görünür; şoför kapısı ekibi yola çıkarır |
| Oyun köşesi | Dart, pişti, batak (bölüm 5) |
| Hatıra duvarı | Geçilen her şatodan bir parça; yenilen hayvanlar üste misafir gelir |
| Şapka askısı | Var olan şapkalar buradan takılır |

Kasa ortaktır. Herkes harcayabilir, herkes seçebilir; tartışma oyunun parçasıdır.

## 2. Akış

`LOBBY` (üs) → `TRAVEL` (yol) → `HEIST` → sonuç → `LOBBY`

- Üste şoför kapısı `phase_advance_requested` yayar. `TRAVEL` boyunca ekran karanlıktır, şato kurulur. Yol en az 2,5 saniye sürer (`GameDirector.travel_time`), herkes kurunca soygun kendiliğinden başlar, varış filmi oynar. Süre yolda işlemez.
- Kazanınca haritada daha geçilmemiş şato, kaybedince aynı şato seçili gelir. Ekip açık olan her şatoya dönebilir.
- **Kaybedince** gecenin ganimeti, götürülen aletler ve kasanın beşte biri (kefalet) gider. Geliştirmeler ve açık şatolar kalır; kimse geri gönderilmez.
- 10. şato geçilince oyun biter ama üs kalır: bütün şatolar açık, kasa ve geliştirmeler yerinde.

## 3. Para

Kasaya yalnızca **hedefi aşan** ganimet girer. Hedefi tutmak geceyi kurtarır; fazlası için kalmak ekibin kararıdır.

| Şato | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Beş kişide en çok | 600 | 770 | 990 | 1.270 | 1.620 | 2.070 | 2.620 | 3.310 | 4.170 | 5.210 |

Soyulan şato yeniden soyulabilir, ama sahibi artık tetiktedir: gece bir kez uyandırılmış gibi hafif uykuyla başlar.

## 4. Neler alınır

Hiçbir şey boy vermez [E], hedefi ya da süreyi değiştirmez. Tabloya yalnızca oyunda işleyen şey yazılır; işleyen bir etkisi olmayan geliştirme katalogda durmaz.

| Kalıcı | Basamaklar | Etkisi |
|---|---|---|
| `felt_soles` keçe tabanlar | 300, 900, 2.200 | Adım sesi %10, 20, 30 azalır |
| `tool_rack` alet rafı | 350, 1.100, 2.400 | Geceye 3, 4, 5 alet (başta 2) |
| `carry_strap` taşıma kayışı | 400, 1.200 | Büyük eşyanın yavaşlatması dörtte bir, yarı azalır |
| `snow_chain` kar zinciri | 800 | Buz Şatosu'nun yolunu açar |

Aletler kullandıkça biter: süt 40, mısır 40, bisküvi 60, bez 60, balık 80, ıslak bez 80. Kullanılmayan, kazanılan geceden sonra kamyonette kalır.

**Sıradaki işler, daha kodda yok:** keşif haritası (250, 1.000), zindan maymuncuğu (800), kamyonet kornası (1.000), telsiz (1.500), kurmalı fare (120), papatya çayı (150).

**Giriş eşyaları.** [E] Dört şatonun kapısı eşya ister. Eşya önceki şatolardan birinde, hep en yüksekte durur, hedefe sayılmaz; hedefi tutan bir gecede arabaya konunca kalıcı olur (`HideoutCatalog.TREASURES`, `ENTRY`). Geçilmiş şatoya eşyasız da dönülür. Kapı kilitliyse haritada eksik eşyanın bulunduğu şato seçili gelir.

Planda `LevelMarker.Kind.TREASURE` türünde bir noktadır: `tag` özel eşyanın adıdır, modeli `assets/loot/<tag>.glb`. Yüksekliği öteki eşyalar gibi kişi sayısıyla değişir, tek kişi de yetişir. Küçük eşya gibi cebe girer, değeri 0'dır. Üste zaten olan (`hideout_changed`, `treasures`) o gece konmaz.

Anahtarı `GameDirector.entry_items`'tır, `world.tscn` içinde açıktır. Kar zinciri tezgâhta satılır. Her gece yalnızca hedefi ve bir değerli eşya fazlasını alan iki kişi, 7. şatoya kadar 1.025 biriktiriyor (`test_campaign.gd`); fiyatı bu yüzden 800'dür.

| Şato | İstediği | Nerede |
|---|---|---|
| 4. Portreler Köşkü | `invitation` mühürlü davetiye | Kaz Malikânesi |
| 6. Korsan Kalesi | `pirate_map` korsan haritası | Portreler Köşkü |
| 7. Buz Şatosu | `snow_chain` kar zinciri | Atölye tezgâhı, 800 |
| 10. Ejderha Şatosu | `dragon_key_1`, `_2`, `_3` ejderha anahtarının parçaları | 7, 8 ve 9. şatolar |

## 5. Oyun köşesi

[E] Dart, pişti ve batak. Para oynanmaz: kasa ortaktır. Kazananın adı masanın üstündeki tahtaya yazılır. [V]

- **Pişti** 2-4, **batak** 4 kişiliktir. Boş kalan sandalyelere değirmenin misafirleri oturur (Miskin Kedi, kaz): iki kişi de batak oynayabilir.
- **Dart** tahtasına gerçek bir ok atılır; sırası ve puanı `interact/` içindedir. Atış çizgisi yerdedir; boy vermek serbesttir, dev olan tahtaya uzanabilir ama eli ağırdır.
- Oyun sürerken üs beklemez: şoför kapısı her zaman çalışır, yarım kalan oyun sayılmaz.
- **Kâğıt masası** `World/CardTable` düğümüdür (`rules/cards/card_table.gd`): sandalyeler, sıra, misafirler ve ağ onun içindedir. Host oynatır, bir oyuncunun eli yalnızca kendisine gönderilir. Sandalye host'ta `answer(oyuncu, &"sit", yer)` ve `answer(oyuncu, &"stand")`, ekran oyuncunun makinesinde `ask(&"pisti")`, `ask(&"batak")` ve `ask(&"play", hamle)` çağırır; `changed` gelince `view` çizilir. Kâğıt 0-51 arası bir sayıdır (`Cards.suit`, `Cards.rank`).
- 30 saniye oynamayanın yerine masa oynar. Oyunun ortasında kalkanın elini bir misafir sürdürür.

## 6. Zorluk

[E] Abartı olmadan zor. Ölçü [V]: **yeni bir şatoyu sıradan bir ekip ikinci ya da üçüncü denemede geçer**; ilk şato ilk denemede geçilir. Bir geceyi kaybetmek can sıkar ama ekibi geri göndermez, bu yüzden şatolar gerçekten zor olabilir.

29 Aralık 2026'da büyüyen planlardan (PR 249) ölçüldü: yolu bilen, hiç oyalanmayan ve hiçbir engelle karşılaşmayan bir ekip hedefi ne kadar sürede tutar? Ekip, süresine göre en çok kazandıran eşyadan başlar.

| Şato | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| 2 kişi, sn | 84 | 85 | 97 | 120 | 83 | 109 | 112 | 110 | 106 | 126 |
| 5 kişi, sn | 111 | 108 | 123 | 133 | 114 | 138 | 171 | 132 | 163 | 166 |
| 5 kişide alınan eşya | 28 / 44 | 23 / 38 | 29 / 45 | 31 / 46 | 27 / 42 | 31 / 43 | 30 / 45 | 30 / 44 | 30 / 44 | 32 / 45 |

- Kişi başına 5-6 eşya düşer: beş cep ve bir büyük eşyayla hedef hâlâ yaklaşık **tek seferde** taşınır (10. şatoda en değerli 25 eşya yeter). On dakikanın çoğu aramaya, engellere ve sahibe kalır; süre tek başına sıkıştırmaz.
- Sahibin bir uyanışı 90 saniye alır. Bu yüzden zorluk hedefi büyütmekten değil, gürültünün bedelinden gelir.
- Bunlar en iyi hâldir, gerçek oyuncunun süresi değildir. Fiyatlar ve hedefler gerçek ekiple oynanmadan ince ayarlanmaz (bölüm 8, 3. adım).

Uygulananlar: soygun bölümden bölüme kısalır (10, 9, 8 dakika), soyulmuş şatonun sahibi hafif uyur (bölüm 3), kaybeden kefalet öder (bölüm 2).

**Usta işi, daha kodda yok:** her şatonun üç mührü vardır: sahibi hiç uyandırmadan, bütün ganimeti alarak, sürenin yarısında. Geçmek için gerekmez, haritadaki makette yanar. Şatoyu geçmek orta, üç mührünü toplamak zordur; geçilen şatoya dönmenin nedeni budur.

## 7. Masalar arası anlaşma

| Sinyal | Kim yayar | Anlamı |
|---|---|---|
| `hideout_changed(state)` | `mantik` (host) | Kasa, basamaklar, aletler, özel eşyalar, seçili ve açık olan son şato, onun kapısının eksikleri, geçilen şato sayısı, sıradaki şato. Her evre değişiminde ve üste bir şey değişince gelir; ağdan geçer, sonradan katılana anlatılır |
| `hideout_upgrade_requested(id)` | `etkilesim` (host) | Tezgâhtan sıradaki basamak |
| `hideout_tool_requested(tag, take)` | `etkilesim` (host) | Raftan alet alma, geri koyma. Geri konanın parası döner |
| `hideout_castle_requested(day)` | `etkilesim` (host) | Haritadan şato seçme |
| `hideout_tool_spent(tag)` | `etkilesim` (host) | Üsten getirilen alet şatoda kullanıldı |
| `hideout_treasure_secured(tag)` | `etkilesim` (host) | Özel eşya arabaya kondu; `item_secured` yerine yayılır |
| `castle_ready(Castles.HIDEOUT)` | `mantik` (her makine) | Üs kuruldu. Şatoya özgü iş yapan her dinleyici bu günü atlar |

`Interactable.perform()` zaten host'ta çalıştığı için istek sinyalleri ağdan geçmez. İstekler yalnızca `LOBBY`'de işler; parası, yeri ya da izni olmayan istek sessizce yok sayılır, yazıyı durak kendisi gösterir.

**Durak noktaları:** değirmen `levels/castles/hideout.tscn` sahnesidir ve bir `Level`'dir; kamyoneti, doğma yerleri ve çıkışı şatodakinin aynısıdır. Her durak `LevelMarker.Kind.STATION` türünde bir noktadır, `+Z` oyuncunun durduğu yana bakar. `tag` alanı: `map`, `bench`, `rack`, `dart`, `cards`, `trophies`, `hats`. Üstündeki eşyaları (maketler, geliştirmeler, aletler) `etkilesim` noktanın çevresine dizer; plan yalnızca yerini ve boş alanını verir.

**Götürülen aletler** kamyonetin yanındaki küçük rafta durur; orada E'ye basınca geri konur. Alet başına bir kez harcanır: yem yere konunca, örtü asılınca, ıslak bez siste ilk kez koruyunca. Örtü o gece geri alınabilir ama ertesi geceye kalmaz; şatoda unutulan alet harcanmış sayılmaz.

**Anahtar:** `gameplay/main/world.tscn` içindeki `Castles.hideout_scene`, değirmene çevrilidir. Boşaltılırsa oyun eski hâline döner: lobi ekranı gelir, `TRAVEL` olmaz.

| Masa | Yapacağı |
|---|---|
| `seviye` | Değirmenin planı ve durak noktaları; `levels/castles/` ile aynı plan dili |
| `etkilesim` | Duraklar; götürülen aletlerin kamyonette belirmesi, kullanılınca `hideout_tool_spent`; taşıma kayışının etkisi; `Interaction` üste de açık |
| `fizik` | `HideoutCatalog.SOLES_STEP_NOISE` adım sesine uygulanır; dart okunun uçuşu |
| `hud` | Kasa göstergesi ve durak yazıları (`tr.po`, `en.po`), sonuç ekranında kasaya giren para, kart oyunlarının eli; lobi ekranı kalkar |
| `ag` | Üste doğma ve sonradan katılma; `player_spawner.gd` içindeki `_castle_day > 0` denetimleri |
| `gorsel`, `assetler` | Değirmen, duraklar, on maket, kart ve dart modelleri, hatıralar |
| `yapayzeka` | Misafir hayvanlar; `creatures.gd` üste çalışmaz |
| `ses` | Üssün müziği ve ortam sesi; `music_director.gd`, `event_sounds.gd` |
| `test` | Üsten şatoya ve geri beş oyunculu deneme |

## 8. Yapım sırası

1. ✓ Kurallar ve kayıt.
2. ✓ Gezilen değirmen, harita masası, kamyonet.
3. ✓ Tezgâh, alet rafı, üç geliştirme. **Gerçek ekiple oynanınca fiyat ve zorluk ona göre ayarlanır.**
4. ✓ Oyun köşesi: pişti, batak, dart; şapka askısı ve hatıra duvarı.
5. ✓ Giriş eşyaları. Mühürler daha kodda yok.
6. Yeni aletler, telsiz, keşif haritası.
