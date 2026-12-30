# On şato

[E] Her gün istenen para artar, on farklı şato vardır ve her birinde başka engeller çıkar. Geri kalan bütün ayrıntılar varsayımdır [V]; oyun sahibi isterse değişir.

Sıra ve etiketler `core/castles.gd`, sayılar `core/castle_tuning.gd`, boy hesapları `core/obstacle_rules.gd` içindedir. Bu belge ile kod çelişirse kod geçerlidir.

## 1. Günler, hedef ve kaybetmek

**Her gün bir şato; bir şato geçilince sıradaki açılır.** Gün geçtikçe hedef 1,35 kat artar. Soygun ilk üç şatoda 10, sonraki üçünde 9,5, son dördünde 9 dakikadır (`DayRules.heist_time`); eşya sayısı değil, eşyaların değeri büyür.

| Gün | Şato | Kimlik | Hedef | Şatodaki toplam |
|---|---|---|---|---|
| 1 | Miskin Kedi Şatosu | `cat_castle` | 1.000 | 1.800 |
| 2 | Kaz Malikânesi | `goose_manor` | 1.350 | 2.400 |
| 3 | Saat Kulesi | `clock_tower` | 1.820 | 3.200 |
| 4 | Portreler Köşkü | `portrait_house` | 2.460 | 4.260 |
| 5 | Opera Şatosu | `opera_castle` | 3.320 | 5.680 |
| 6 | Korsan Kalesi | `pirate_fort` | 4.480 | 7.570 |
| 7 | Buz Şatosu | `ice_castle` | 6.050 | 10.080 |
| 8 | Oyuncak Şatosu | `toy_castle` | 8.170 | 13.440 |
| 9 | Simyacı Şatosu | `alchemist_castle` | 11.030 | 17.890 |
| 10 | Ejderha Şatosu | `dragon_castle` | 14.890 | 23.820 |

- **Ganimet payı:** şatodaki toplam, 1. gün beş kişilik hedefin 1,8 katı, 10. gün 1,6 katıdır; sonlara doğru hata payı azalır. Bunun onda biri sahibin kasasındadır ve hedef kasa açılmadan da tutar. İki kişi 1. gün kasanın dışındakilerin %37'sini, beş kişi %62'sini götürmek zorundadır; 10. gün %42 ve %69. Normal boyla alınabilenler iki kişinin hedefinin yaklaşık yarısıdır: boy aktarmadan kazanılmaz. Tek kişide bütün raflar indiği için boy gerekmez.
- **Sahibin kasası:** her şatoda, yatak odasından uzak bir duvarda bir kasa vardır; içinde şatodaki toplamın onda biri değerinde, büyük bir külçe yığını durur (`SAFE_SHARE`). En yüksek raflar kadar yukarıdadır, tek kişide normal boya iner. Anahtarı uyuyan sahibin yanında yatar, gezerken belinde sallanır; E iki saniye basılı tutularak çalınır. Kovalayan sahipten çalınmaz, sersemletilenden çalınır. Yani kasa cesaret, sonra boy ister; hedefi yarıda kalan ekibin son umudu ya da hedefi geçenin ek kazancıdır. Sessiz çare, anahtarı sahip gece kendiliğinden gezerken arkasından yürüyüp çalmaktır: 1,4 m'den yakına sokulan sezilir, çömelen yetişemez, koşan duyulur. Bütünü varsayımdır [V].
- **Her gece başka ganimet [E]:** eşyaların yeri ve raflardaki en değerli parça (gecenin gözdesi) her soygunda değişir. Gözdenin adı soygun başlarken yazar, kendisi hale taşır; nerede olduğunu ekip bulur. Şatodaki toplam, boysuz alınabilen pay ve yükseklik kuralları her gece aynıdır (`levels/docs/plan.md`).
- **Az kişiyle:** hedef 5, 4, 3, 2, 1 kişi için %100, 88, 75, 60 ve 55'tir. Soygun başlarken belirlenir. Biri ayrılırsa düşer, geri dönerse eski hâline gelir; hiçbir zaman soygun başındaki sayının hedefini aşmaz, yeni katılan artırmaz.
- **Yükseklikler kişi sayısına göre [E]:** kalabalık ekipte eşyalar çok daha yukarıdadır, iki kişiyle iki kişinin yetişeceği yere iner. Sayılar varsayımdır [V]:

  | Kişi | Çıkılabilen en büyük boy | En yüksek eşyanın istediği boy | En az kaç arkadaşın boyu gerekir |
  |---|---|---|---|
  | 1 | 1,85 m | 1,80 m | hiç |
  | 2 | 3,20 m | 2,65 m | 1 |
  | 3 | 4,55 m | 3,60 m | 2 |
  | 4 | 5,90 m | 4,45 m | 2 |
  | 5 | 7,25 m | 5,80 m | 3 |

  - 4 ve 5 kişide en yüksek eşya bir kişi eksikken de alınabilir; biri zindandayken ya da gözcüyken oyun durmaz.
  - Planlar 2,00-2,65 m arası bir boy yazar; gerçeğini `HeightRules.needed_height(plandaki, kişi, tavan)` verir. 2,00 m isteyen eşya kalabalıkta da tek arkadaşla alınır, 2,65 m isteyen en yükseğe çıkar, aradakiler oranla. Normal boyla alınan eşya hiç yükselmez.
  - Alçak tavanlı odada eşya tavana göre kesilir. En yüksek ve en değerli eşyalar bu yüzden duvarı yüksek odalarda durur; her şatoda böyle odalar vardır.
  - Kişi sayısı, hedefi belirleyen sayıdır ve `crew_size_changed(players)` ile duyurulur. Lobide artıp azalabilir. Soygunda yalnızca azalınca duyurulur: raflar iner, bir daha yükselmez, kalanlar her şeye yetişir.
  - Engellerdeki boylar (2,20 / 2,35 / 1,35 m) kişi sayısıyla değişmez.
- **Kaybedince** ekip aynı şatoyu yeniden dener; üssün kasasından kefalet öder ([us.md](us.md), 2. bölüm).
- **Geçilen şatoya dönülebilir**, ama sahibi artık hafif uyur.
- **10. gün kazanılınca** oyun biter (`Phase.VICTORY`); bütün şatolar açık, kasa ve geliştirmeler yerinde kalır.
- Hiçbir engel hedefi veya süreyi değiştirmez. Engeller yalnızca gürültü çıkarır, eşya düşürtür, yolu kapatır ya da gürültüyü örter.

## 2. Bütün engellerin uyduğu kurallar

1. **Hiçbir engel boy değiştirmez, çalmaz, vermez.** [E] Boy yalnızca oyuncudan oyuncuya geçer.
2. Her engelin biri boyla, biri boysuz en az iki çözümü vardır.
3. Zorunlu her engel iki kişiyle aşılır. Daha çok kişi işi kolaylaştırır, şart olmaz.
4. Sesle açılan her şey mırıldanma tuşuyla da açılır. Mikrofonu olmayan oyuncu takılmaz.
5. Engel oyuncuyu öldürmez. En kötüsü: elindeki düşer, gürültü çıkar, kısa süre tutulur.
6. Her engel tetiklenmeden önce kendini belli eder (ses veya hareket).
7. Bir şato en çok iki yeni engel tanıtır; eskiler yeni bir birleşimle geri gelir.

Kolay ezberlenen iki aktarım: **35 cm** veren arkadaşını 2,20 m yapar (yüksek kol, avize, kedi). **50 cm** veren 1,35 m, alan 2,35 m olur: biri ince, öbürü kalın sesli.

## 3. Şatolar

### 1. Miskin Kedi Şatosu
Öğrenme şatosu. Yeni: `cat`.
- **Kedi** hazine kapısında uyur. Boyla: 2,20 m olan kaçırır. Boysuz: süt koymak, sessiz geçmek.

### 2. Kaz Malikânesi
Ahırlı, çamurlu bir çiftlik evi. Yeni: `geese`, `creaky_floor`.
- **Kaz sürüsü** avluda nöbettedir. Koşanın peşine takılır, bağırışları sayacı yarım dakikada doldurur. Boyla: 1,40 m ve altındaki oyuncudan kaçarlar; kısa olan çobanlık yapıp onları kümese sürer, uzun olan yüksek sürgüyü (2,55 m) kapatır. Boysuz: mısır serpmek.
- **Gıcırdayan tahta** 1,60 m'den uzunun altında dört kat ses çıkarır. Boyla: kısalar geçer. Boysuz: çömelerek yürümek.

### 3. Saat Kulesi
Her yer dişli ve tik tak. Yeni: `clock_gong`, `cuckoo`. Dönen: gıcırdayan tahta.
- **Büyük çan** 75 saniyede bir 10 saniye çalar. O sırada hiçbir gürültü sayılmaz: koşma, bağırma ve eşya düşürme zamanı.
- **Guguk kuşu** önünden geçince fırlayıp öter. Boyla: 2,20 m olan kapağını eliyle tutar, arkadaşları geçer. Boysuz: çan çalarken geçmek.

### 4. Portreler Köşkü
Biri sana bakar, birine sen bakarsın. Yeni: `portrait`, `ghost`. Dönen: kedi, bu kez kara ve loşta.
- **Gözleri oynayan tablo** yalnızca kendi göz hizasındakini görür (göz 1,50-2,00 m arası) ve "HIRSIZ!" diye bağırır. Boyla: hizanın altında kalan veya üstüne çıkan görünmez, uzun olan tabloya örtü asar. Boysuz: çömelmek.
- **Utangaç hayalet** ona bakan varken donar, kimse bakmazken yaklaşır, dokununca elindekini kapıp başka odaya bırakır. Boyla: uzun olan avizeyi yakar, hayalet 60 saniye o odaya giremez. Boysuz: biri gözünü ayırmadan geri geri yürürken öbürü çalar.

### 5. Opera Şatosu
Sahibi eski bir opera yıldızı. Yeni: `glass`, `voice_door`. Dönen: büyük çan; burada sahnedeki orkestra çalar.
- **Kristal vitrin** ince sesle çatlar. Boyla: 1,35 m ve altındaki oyuncu yakınında 2 saniye konuşur veya mırıldanır. Boysuz: eşya fırlatıp kırmak, ama çok gürültülüdür ve içindekinin değeri yarıya iner.
- **Sesli kapı** sahibinin kalın sesini bekler. Boyla: 2,35 m ve üstü biri 2 saniye konuşunca açılır; bazıları ince ses ister. Boysuz: uzun ve tehlikeli yoldan dolaşmak.

### 6. Korsan Kalesi
Mahzeni denize açılan kale. Yeni: `tide`, `parrot`. Dönen: sesli kapı, korsan parolası olarak.
- **Gelgit** iki dakikada bir 45 saniye boyunca mahzeni 1,80 m suyla doldurur. 2,05 m'den kısa olan yüzer: şapırtı çıkarır, büyük eşya taşıyamaz. Boyla: herkes boyunu bir hamala verir. Boysuz: suyun çekilmesini beklemek.
- **Papağan** duyduğu konuşmayı 6 saniye sonra bağırarak tekrarlar. Boyla: 2,20 m olan kafese örtü atar. Boysuz: bisküvi vermek, fısıldamak. Yanlış yöne konuşturup şato sahibini oraya çekmek de mümkündür.

### 7. Buz Şatosu
Yeni: `wind`, `penguins`. Dönen: vitrin, burada buzdandır.
- **Rüzgârlı köprü** 20 saniyede bir 6 saniye eser. 1,60 m ve altı savrulur, 2,20 m ve üstü kıpırdamaz. Boyla: kısalar uzun arkadaşın arkasına dizilir. Boysuz: iki esinti arasında sütundan sütuna koşmak.
- **Penguenler** en uzun oyuncuyu anneleri sanıp peşine takılır, paytak adımları gürültü yapar. Boyla: en uzun iki kişi boylarını eşitleyince şaşırıp dururlar. Boysuz: balık vermek. Kapıyı tıkayan sürüyü uzun biri peşine takıp götürebilir.

### 8. Oyuncak Şatosu
Oyuncakçı bir dükün renkli şatosu. Yeni: `soldiers`, `height_gate`. Dönen: guguk kuşu.
- **Kurmalı askerler** heykel oyunu oynatır: müzik çalarken yürürsün, susunca kıpırdayanı görüp boru öttürürler. Boyla: uzunlar geç durur, koşarsa yakalanır; kısalar anında durur. 2,20 m olan müzik kutusunun kolunu tutup müziği uzatır. Boysuz: yürümek, arkadan yaklaşıp kurma anahtarını çekmek.
- **Boy ölçer kapı**: "Bu kapıdan tam 1,60 girer." 5 cm hata kabul eder. Boyla: arkadaşlar tam ölçüyü tutturur. Boysuz: içerideki veya yan odadaki anahtar.

### 9. Simyacı Şatosu
Köpüren kazanlar, renkli dumanlar. Yeni: `fog`, `mimic`. Dönen: papağan, tablo.
- **Yer sisi** 1,50 m'ye kadar çıkar; başı altında kalan öksürür. Burada kısalmak ve çömelmek tehlikelidir. Boyla: ayakta 1,50 m'nin üstünde kalmak, 2,20 m olanın havalandırma kolunu çekmesi. Boysuz: ıslak bez takmak.
- **Taklit sandık** gerçek sandığa benzer, dokunanı ısırıp tutar. Yakınında konuşunca kıkırdar, böyle anlaşılır. Kurtulmak: bir arkadaş 3 saniye çeker, 2,20 m olan 1 saniyede açar. Boysuz: önce eşya fırlatmak. Tek kalan 15 saniyede bırakılır.

### 10. Ejderha Şatosu
Büyük final. Yeni: `dragon`, `gold_floor`. Dönen: kedi, sesli kapı, boy ölçer kapı.
- **Ejderha** hazinenin üstünde uyur. Horlarken (10 saniyenin 4'ü) hiçbir gürültü duyulmaz, nefes alırken duyar. Uyanmaya başlayınca tek gözünü açar. Boyla: biri ince, biri kalın sesle 5 saniye ninni söyler, yeniden dalar. Boysuz: horultuya uymak. Uyanırsa salondakiler elindekini düşürür ve şato sahibi kalkar.
- **Altın zemin** her adımı üç kat duyurur. Boyla: kısalar daha az ses çıkarır. Boysuz: horultuda yürümek.

**Yedek fikirler:** iki kişinin üst üste girdiği palto, 1,50 m'de balta savuran zırhlar, konuşma boruları, eşya çalıp kaçan köpek yavrusu, ince sesle susan bebek, uzunları yapıştıran örümcek ağı.

## 4. Nasıl yapılacak: beş yapı taşı

On dokuz engel tek tek yazılmaz; beş ortak parçadan çıkar.

| Yapı taşı | Yazan | Engeller |
|---|---|---|
| **Canlı:** duyar, görür, kovalar, yemle oyalanır | `yapayzeka` | `cat`, `geese`, `portrait`, `ghost`, `parrot`, `penguins`, `soldiers`, `mimic`, `dragon` |
| **Alan:** içindekine boyuna göre etki eder | `etkilesim`, gövdeye etkisi `fizik` | `creaky_floor`, `gold_floor`, `tide`, `wind`, `fog` |
| **Ses kilidi:** belli boydaki sesi bekler | `etkilesim` | `glass`, `voice_door`, ejderhanın ninnisi |
| **Boy düzeneği:** yüksek kol, kapak, boy ölçer | `etkilesim` | `cuckoo`, `height_gate`; kümes sürgüsü, avize, kafes örtüsü, müzik kutusu, havalandırma kolu |
| **Şato saati:** dönemli olaylar | `mantik` | `clock_gong`; gelgit, rüzgâr, asker müziği ve horlamanın zamanı |

Ortak anlaşma:

- **Yerleşim:** `seviye` her engeli aynı biçimde koyar: etiket, konum, yön, isteğe bağlı yol, alan ve ayar. Ayar örnekleri: boy ölçer kapının istediği boy, sesli kapının kalın mı ince mi istediği.
- **Karar host'undur.** Sonuç `EventBus.obstacle_state_changed(id, tag, state)` ile yayılır; istemci yalnızca gösterir. Kedi kendi sinyalini (`cat_state_changed`) kullanır.
- **Şato saati** dönemli engeli `castle_cycle_changed(tag, on)` ile duyurur; engelin kendi durumu ayrıca `obstacle_state_changed` ile gelir. `castle_cycle_hold_requested(tag, held)` tutulduğu sürece dönemi kapalı tutar: müzik kutusunun kolu müziği böyle uzatır, uyanan ejderha horlamayı böyle keser. `soldiers` için "açık", müziğin sustuğu andır. Ayrıntı: `rules/README.md`.
- **Gürültü** `noise_made` ile, `NoiseKind.OBSTACLE` olarak çıkar. `noise_mask_changed(true)` iken sayaç ve canlılar hiçbir şey duymaz.
- **Kalın veya ince ses**, konuşan oyuncunun boyudur; ses tanıma yoktur. `noise_made` (VOICE) ve o oyuncunun son `height_changed` değeri yeter.
- **Mırıldanma:** `gameplay` tuşu verir, host `humming_changed` ile birlikte normal konuşma şiddetinde VOICE gürültüsü yayar, `ses` perdesi boya göre değişen mırıltıyı çalar.
- **Tutulmak:** `player_grabbed` ve `player_released`. Tutulan oyuncu kıpırdayamaz ama konuşabilir.
- **Şato sahibi** her şatoda aynı davranır, yalnızca kıyafeti değişir.

## 5. Masalara göre iş

| Masa | Bu plandan düşen iş |
|---|---|
| `seviye` | On plan dosyası, engel noktaları, ganimet toplamı |
| `mantik` | Bölüm başına dönüş, zafer, kişi sayısına göre hedef, günün şatosunu yükleme, şato saati, gürültü örtme |
| `gameplay` | `core/castle_tuning.gd` sayıları, mırıldanma tuşu |
| `fizik` | Zeminin adım sesi çarpanı, dışarıdan itme (rüzgâr), yüzme, tutulma |
| `ag` | Yeni sinyallerin iletilmesi, herkes şatoyu yükleyince başlama |
| `yapayzeka` | Canlı yapı taşı ve dokuz canlı |
| `etkilesim` | Alan, ses kilidi, boy düzeneği; yemler (süt, mısır, balık, bisküvi), örtü, ıslak bez, anahtar |
| `assetler` | Kaz, penguen, papağan, asker, hayalet, ejderha, taklit sandık, tablo, guguklu saat, çan, vitrin, yüzlü kapı, boy cetveli, yemler |
| `animasyon` | Bu canlıların uyku, fark etme, kovalama ve şaşırma hareketleri; tutulma, yüzme, savrulma, mırıldanma |
| `gorseller` | Şato başına renk ve ışık, su, sis, kar, avize ışığı, ejderha dumanı |
| `ses` | Her engelin uyarı ve tetik sesi, şato başına ortam sesi, mırıltı, çan, horultu |
| `hud` | Şato adı ve günü, bölüm, zafer ekranı, gürültü örtülü göstergesi, boy ölçer kapıda hedef boy, tutulma uyarısı |
| `seslisohbet` | Papağanın son konuşmayı tekrarlaması (yalnızca bellekte, kaydedilmez) |
| `test` | `core/tests/test_castles.gd`; her şatoda iki kişiyle geçilebilirlik ve ganimet toplamı |
| `yayin` | Şato başına boyut denetimi |

Modeller ortaktır; bir şatonun kendine özgü dosyaları en çok 20 MB olur.

## 6. Yapım sırası

Seviye masası gri kutuları gün sırasıyla kurar. Günün sahnesi `CastleList.scene_for_day(gün)` ile bulunur; hazır olmayan şatonun yerine, değerleri o güne ölçeklenmiş hazır bir şato açılır. Böylece oyun her aşamada on gün boyunca oynanabilir. Davranışlar şu sırayla yapılır, çünkü her adım bir yapı taşını tamamlar:

1. **1. şato baştan sona oynanır:** kedi, süt, şato sahibi, saklanma. Bu eğlenceli olmadan ötesi büyütülmez.
2. **2. ve 3. şato:** sürü, zemin alanı, çan, yüksek kapak.
3. **5. şato:** ses kilidi. Boy ile sesin birleştiği yer, oyunun en özgün parçası.
4. **4., 6. ve 7. şato:** bakış, su, rüzgâr.
5. **8., 9. ve 10. şato.**
