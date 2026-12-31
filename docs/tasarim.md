# CASTLECRIME: ortak tasarım ve mimari

Her ajan işe başlamadan önce bu belgeyi, `satolar.md` ve `ajanlar.md` dosyalarını okur. Bir kural burada yazıyorsa ona uyulur; değişmesi gerekiyorsa mimari masasına yazılır.

**Motor:** Godot 4.8 (28 Aralık 2026'da seçildi). Herkes aynı sürümü kullanır: 4.8-stable, standart (GDScript) paket.

**İşaretler:** [E] oyun sahibinin isteği. [V] bizim varsayımımız; oyun sahibi isterse değişir.

## 1. Oyun

Beş arkadaş gece bir şatoya girer, eşya çalar ve her gün belirlenen değere ulaşmaya çalışır. [E] Komikliği, boyların arkadaşlar arasında el değiştirmesinden ve herkesin birbirini duymasından gelir.

Günün akışı:

1. **Üs:** oyuncular toplanır, geliştirme yapar, sıradaki şatoyu haritadan seçer. [E] Ayrıntısı: [us.md](us.md).
2. **Soygun:** ilk şatolarda 10, sonlara doğru 9 dakika. [V] Eşyalar şatodan çıkarılıp arabaya konunca sayılır. [V] Hedef dolunca bir oyuncu arabanın şoför kapısına gidip "Günü bitir" der; soygun menüden bitirilmez. [E] Bunu herkes yapabilir ve tuş 1,5 saniye basılı tutulur; hedef dolunca kapının önünde lamba yanar. [V] Kimse bitirmezse süre dolunca biter.
3. **Sonuç:** toplam hedefe ulaştıysa ertesi gün başlar, hedef artar ve ekip başka bir şatoya geçer. [E] Ulaşmadıysa aynı şatoyu yeniden dener. [V] Hedefi aşan para üssün kasasına girer. [V]

On gün, on şato vardır; her şatonun kendi engelleri olur. [E] Sıra, hedefler ve bütün engeller: [satolar.md](satolar.md).

1-5 kişiyle oynanır; hedef kişi sayısına göre ayarlanır. [V]

## 2. Mekanikler

### Boy aktarımı
- **Temel kural [E]: kimse kendi kendine uzayamaz veya kısalamaz. Boy yalnızca oyuncudan oyuncuya geçer; uzamak için bir arkadaşının sana boyunu vermesi gerekir, veren o kadar kısalır.** Boyu tek başına değiştiren tuş, eşya veya güçlendirme eklenmez.
- Bu yüzden oyundaki takımın toplam boyu gün boyunca değişmez; yalnızca biri oyundan çıkarsa onun boyu da onunla gider.
- Herkes 1,85 m başlar. [E] **Boy sınırı yoktur: bütün oyuncular cüceye, biri deve dönüşebilir.** [E] Tek taban 0,50 m'dir; gövde bundan küçükken yürüyemez. [V] Üst sınır konmaz, toplam boy sabit olduğu için çıkılabilen boy kişi sayısından çıkar: 2 kişi 3,20 m, 3 kişi 4,55 m, 4 kişi 5,90 m, 5 kişi 7,25 m.
- Kapılar 3 m'dir: yaklaşık 4,8 m'ye kadar olan oyuncu çömelerek geçer, daha büyük dev bulunduğu odada kalır ve çıkmak için boyunu geri verir. [V] Bu yüzden ekip devini yüksek odanın içinde yapar; sahip gelirse dev kaçamaz.
- **Yükseklikler kişi sayısına göre ayarlanır [E]: bazı odaların duvarları normal bir insanın yetişemeyeceği kadar yüksektir ve üstündekine ulaşmak için iki üç kişinin boyu gerekir. Beş kişi girdiyse eşyalar çok daha yukarıdadır; iki kişi girdiyse iki kişinin yetişeceği yere iner. O anki ekibin yetişemeyeceği hiçbir eşya olmaz.** Sayılar: [satolar.md](satolar.md), 1. bölüm.
- Veren oyuncu, 2 m içindeki arkadaşına bakıp tuşa basılı tutar; saniyede 25 cm geçer. Normal boydan uzun olan, boyu oranında hızlı verir (5,80 m'lik dev saniyede yaklaşık 80 cm): dev, sahip gelirken boyunu çabuk geri verebilir. [V] Arkadaşından zorla boy alınamaz. [V]
- Aktarım dışında boy yalnızca gün başında değişir: herkes 1,85 m'ye döner. Oyundan çıkanın boyu kimseye dağıtılmaz, aynı gün dönerse kaldığı boydan sürer. [V]

| | Cüce (0,50 m) | 1,00 m | 2,70 m | Dev (7,25 m) |
|---|---|---|---|---|
| Hız [E] | 1,30 kat | 1,25 kat | 0,65 kat | 0,40 kat |
| Ayak sesi [E] | 0,35 kat | 0,5 kat | 1,8 kat | 3 kat |
| Konuşma sesi [E] | perde 1,80 | perde 1,45 | perde 0,70 | perde 0,45 |
| Uzanma (boy + 35 cm) | 0,85 m | 1,35 m | 3,05 m | 7,60 m |
| Saklanma | her yere sığar | her yere sığar | yalnızca perde | yalnızca perde |

Aradaki boylarda değerler akıcı değişir; normal boyda (1,85 m) hepsi 1'dir.

Uzayan oyuncu ayrıca hantallaşır: dönüşü ve hızlanması ağırlaşır. [E] Değişim iki yönde de anlık değil, akıcıdır.

### Gürültü sayacı
- 0-100 arası tek sayaç, herkesin ekranında görünür. Adım, konuşma şiddeti ve düşen eşya doldurur; sessizlikte yavaşça azalır (`METER_DECAY`). Küçük ekipte daha yavaş iner: iki kişide saniyede 2, üçte 3, dörtte 4, beşte 6. [V]
- 100 olunca şato sahibi uyanır. [E]
- Uyuyan sahibe yaklaştıkça aynı ses sayacı daha hızlı doldurur. [E] 20 m ve ötesinde olduğu gibi, 10 m'de 2 kat, 5 m'de 4 kat, başucunda 8 kat sayılır; çömelerek yürümek her yerde sessizdir. [V] Ayakta sessiz yürümek için ayrı bir tuş vardır (C). [E] Çömelmek kadar yavaş ve sessizdir; çömelenin üstünlüğü daha zor görülmesidir. [V]
- Uyandırılıp yeniden uyuyan sahip o gece daha hafif uyur. [E] Aynı ses sayacı bir uyanıştan sonra 2, iki ve sonrasında 3 kat hızlı doldurur; tek gözü aralık uyur ve yüzünün altında "Uykusu hafif" yazar. Yeni gün derin uykuyla başlar. [V]
- Cebinde ganimet olan yürürken ve koşarken şıngırdar: her eşya adımını onda bir gürültülü yapar. Çömelince ve sessiz yürüyünce susar. Dolu cep ya sessizce taşınır ya arabaya erken bırakılır. [V]
- Konuşma şiddeti, perde değişmeden önceki mikrofon sesinden ölçülür. Boy konuşmanın gürültüsünü değiştirmez, yalnızca perdesini değiştirir. [V]
- Denge hedefi [V]: derin uykudaki sahibi yalnızca yürümek uyandırmaz, yürürken konuşmak uyandırır; beş kişi birden koşarsa birkaç saniyede, tek kişi uzakta aralıksız bağırırsa yaklaşık 15-35, başucunda bağırırsa 1-2 saniyede uyanır. Kesin sayılar `core/tuning.gd` içindedir.

### Kedi
- Uyur. Yakınındaki adım veya konuşma onu önce kıpırdatır, sonra uyandırır. [E] Kedi sayacı değil, kendi duyduğunu dinler.
- Uyanınca en yakın hırsızı kovalar. [E] Yakalarsa oyuncu elindekini düşürür ve kedi miyavlar; bu da sayacı doldurur. [V]
- 2,20 m ve üstü bir oyuncu yaklaşırsa kedi kaçar. [E, sayı V] Bir arkadaştan 35 cm almak yeter.
- Mutfaktan alınan süt envanterde taşınır, kedinin önüne konunca kedi 45 saniye onunla oyalanır. [E, süre V]

### Şato sahibi
- Sayaç dolunca uyanır ve hırsızları aramaya çıkar. [E] Arama 90 saniye sürer. [V]
- Uyurken üstüne eşya atılırsa sayaca bakmadan uyanır [E] ve eşyanın atıldığı yere gider. Uyanıkken kafasına eşya yiyen 10 saniye yerde sersem kalır ve her kalkışında daha hızlıdır. [E] Her seferinde %10 hızlanır, en çok beş kez; uyuyunca yatışır. Kalktıktan sonra 6 saniye yeniden sersemlemez ve eşyayı atanın yerine koşar. [V]
- Oyuncular dolap, yatak altı, sandık, perde arkası gibi yerlerin içine girip saklanır. [E]
- Her saklanma yerinin en fazla boyu vardır: sandık 1,30 m, yatak altı 1,60 m, dolap 2,00 m, perde sınırsız ama ayakları görünür. [V] Böylece uzun arkadaş saklanmak için boyunu geri vermek zorunda kalır.
- Dolaba saklanan, panjurlu kapaktan dışarıyı ve gelen sahibi görür; arkadaşları da onu panjurun ardında görür. [E: saklanma geliştirilsin; bu ve aşağıdakiler V]
- Uyanık sahip 2,6 m'ye gelince saklananın nefesini duyar ve yaklaşık 3 saniyede onu bulur. Boşluk basılıyken nefes tutulur, 12 saniye yeter; yetmezse soluğu duyulur. On şatodaki 110 yerde ölçüldü: sahip dibindeyken nefesini tutan hiç bulunmadı, hiç tutmayan neredeyse hep bulundu.
- W basılıyken dolabın ve sandığın kapağı aralanır: saklanan daha iyi görür, ama önündeki sahibe 8 m'den görünür.
- Saklanırken konuşan duyulur.
- Bulunan son bir şans alır: sahip kapağı tutunca (ilkinde 1, sonra 0,7 ve 0,45 saniye) E ile kapağı yüzüne çarpar. Sahip 1,4 m geri sendeler, 2,4 saniye sersemler, sonra peşine düşer. Kapağı olmayan yerden üstüne atlanır, sonucu aynıdır.
- Gördüğünü kovalar; hırsızdan yalnızca biraz hızlı koşar. [E] Önce onu gösterir, 4 saniyede hızlanır, sonra kovaladığının koşusundan 0,5 m/sn hızlıdır: uzunun ve yüklünün peşinden de fırlamaz. [V] Yakaladığını zindana atar; bir arkadaşı kapıyı açınca çıkar. Herkes zindandaysa gün biter. [V]
- Kimseyi bulamayınca döner, "Ev sahibi uyumaya gitti" uyarısı çıkar [E] ve sayaç sıfırlanır, ama artık daha hafif uyur (bkz. Gürültü sayacı). [V]
- Gece kendiliğinden de kalkar: ilk üç şatoda bir, sonrakilerde iki kez. Kalktığı ekranda yazar; fenerini alıp üç yer dolaşır, bir dakika kadar sonra yatar. Dolaplara bakmaz, uykusu hafiflemez. Gezerken birini görür, belirgin bir ses duyar ya da eşya yerse uyandırılmış sayılır. [V]
- Aynı gece üçüncü kez uyandırılanın uykusu kaçar: soygun bitene kadar arar, bir daha yatmaz. [V]

### Gecenin sürprizi

Bazı gecelerde bir şey farklıdır; hangisi olduğunu soygun başlayınca kısa bir yazı söyler, kesinti habersiz gelir. [E] On gecenin altısında bir sürpriz olur, bir gecede en çok bir tane. [V] Hiçbiri kimsenin boyunu değiştirmez.

- **Elektrik kesilir:** soygunda iki kez, 40'ar saniye. Şömineler ve ay kalır, sahip ve misafir yarı uzağı görür, tablolar hiç görmez: kaçırılmayacak bir fırsat. [V]
- **Sahibin misafiri gelir:** elinde mumla gezer, gördüğü hırsıza çığlık atıp kaçar. Çığlığı çok uzaktan duyulur ve ev sahibine çok gürültü gider. [E] Tek çığlık sayacın yaklaşık üçte birini doldurur, sahibin dibinde onu uyandırır. [V] Cüceyi çocuk sanıp el sallar, devi görünce veya kafasına eşya yiyince bayılır. [V]
- **Kedi yavrulamıştır:** üç yavru uyanınca en yakındakinin peşine takılıp miyavlar. Annelerine geri götürülür, sütle oyalanır ya da uzun biri korkutur. Yalnızca kedili şatolarda. [V]

### Eşyalar
- Her eşyanın değeri, ağırlığı ve durduğu yükseklik vardır. Yüksekteki değerli eşya boy ister. [E]
- Envanter: 5 küçük eşya. [E] Büyük eşya elde taşınır ve yavaşlatır; bazıları iki kişi ister. [V]
- Her şatonun duvarında, içinde büyük bir külçe yığını duran yüksek bir kasa vardır. Anahtarı sahibin üstündedir: uyurken yanından, gezerken belinden çalınır. Hedef kasasız da tutar. [V]
- Kırılgan eşya düşünce değerinin bir kısmını kaybeder ve gürültü yapar. [V]

### Arkadaşlar arası şakalar
- Arkadaşına attığın eşya kafasına gelirse sersemler. [E] Küçük eşya 1,7, en ağırı 3 saniye: yürüyemez, eli tutmaz, elindekini düşürür, ekranı döner. Ayıldıktan sonra 3 saniye yeniden sersemlemez, kimse kilitli kalmaz. Yukarı atan, eşyayı kendi kafasına yer. [V]
- Eli boşken sol tık, yanındaki arkadaşı iter. [E: "gibi şeyler", ayrıntı V] Ne kadar uzağa savrulacağı ikisinin boyundan çıkar: eşit boyda yaklaşık 1,7 m, cüce devi ancak dürter, dev cüceyi 6 m uçurur ve sersemletir.
- Dolaba ya da sandığa saklanan arkadaşının kapağını E'yi basılı tutarak dışarıdan tutarsın, içeride kalır. [E: "gibi şeyler", ayrıntı V] O da E'yi basılı tutup zorlar: eşit boyda 1,8 saniyede açar, tutan uzunsa daha geç (en çok 4 saniye). Kapak giderek daha çok sarsılır. Sonuna kadar tutanın yüzüne çarpar ve onu sersemletir; tam zorlanırken bırakırsa içerideki yere kapaklanır. Sahip kapağa gelince tutan bırakmış sayılır, kimse sahibe kilitli yakalanmaz.
- İtilen, zıplamaktan yükseğe çıkmaz: şaka boy istemenin yerine geçmez. Şakanın bedeli gürültüdür; çarpan eşya, itiş ve çarpan kapak sayacı doldurur. [V]

## 3. Görünüm

Sade, köşeli, abartılı oranlı karakterler; mum ışığı ve ay ışığıyla aydınlanan sıcak bir şato. Korkunç değil, komik. Düşük poligon seçimi hem performans hem depo boyutu içindir. [V] Oyun Türkçe ve İngilizcedir; oyuncu dili ana menünün köşesinden ya da ayarlardan seçer. [E] Metinler koda gömülmez, anahtarla çağrılır.

## 4. Mimari

- **Dil:** GDScript, tip belirterek.
- **Ağ:** oyunculardan biri host olur. Host şunlara karar verir: boylar, gürültü sayacı, kedi, şato sahibi, eşyalar, para, gün. İstemci istek gönderir, sonucu bekler.
- **Hareket istisnası:** her oyuncu kendi hareketini kendi makinesinde yürütür, host hızı boya göre denetler. Gecikme böyle hissedilmez.
- **Bağlantı:** geliştirirken Godot'nun ENet'i, yayında Steam (GodotSteam). Oyun kodu yalnızca Godot'nun `MultiplayerAPI` arayüzünü bilir.
- **Sesli sohbet:** mikrofon, şiddet ölçümü, perde, sıkıştırma, güvenilmez kanal, 3B hoparlör. Perde konuşanın makinesinde, `HeightRules.voice_pitch` ile değişir; herkes aynı sesi duyar. Şiddet perdeden önce ölçülür. Sıkıştırma GDScript ile yazılmış IMA ADPCM'dir, dış eklenti gerekmez.
- **Sesin ağ yükü:** konuşan kişi başına yaklaşık 98 kbit/sn. Beş kişi aynı anda konuşur ve herkes birbirini duyarsa host yaklaşık 1,6 Mbit/sn yükler (hesap, ölçüm değil). İnternet denemesinde bu fazla gelirse Opus'a geçilir; değişecek yer yalnızca `voice/voice_codec.gd` ve paket boyutudur.
- **Kim konuşuyor:** `EventBus.talking_changed(peer_id, talking)`, her makinede yerel olarak yayılır. HUD bunu dinler, `voice/` klasörüne bağlanmaz.
- **Konuşan sistemler:** sistemler birbirini doğrudan çağırmaz, `EventBus` sinyallerini kullanır.

Hazır dosyalar:

| Dosya | İçindeki |
|---|---|
| `core/tuning.gd` | Bütün denge sayıları. Başka yere sayı yazılmaz. |
| `core/height_rules.gd` | Boydan hız, ses, perde, uzanma ve aktarım |
| `core/noise_rules.gd` | Duyma yarıçapı ve sayaç |
| `core/day_rules.gd` | Günün hedefi, kişi sayısına göre |
| `core/castles.gd` | Şato sırası, engel etiketleri, bölümler, ganimet toplamı |
| `core/castle_tuning.gd` | Şatoların ve engellerin sayıları |
| `core/obstacle_rules.gd` | Engellerin boy ve sesle ilgili hesapları |
| `core/event_bus.gd` | Ortak durumlar ve sinyaller |
| `tests/run_tests.gd` | Yukarıdakilerin testleri |

## 5. Birlikte çalışma kuralları

1. Her klasörün tek sahibi vardır (`ajanlar.md`). Başkasının klasörüne yazma; sahibine söyle.
2. `core/` mimarinindir, içindeki `tuning.gd` ve `castle_tuning.gd` sayıları gameplay'indir. Sinyal eklemek serbest, var olanı değiştirmek değil.
3. Başkasının işi hazır değilse sahtesini kendi klasöründe yap, sinyal adlarına uy.
4. Her sahne tek başına açılıp denenebilsin.
5. Ağ sınıfına bağlı her özellik en az iki oyuncuyla denenir.
6. Testler: `godot --headless --path . --import`, sonra `godot --headless --path . --script res://tests/run_tests.gd`. Godot'yu GitHub'daki `godotengine/godot` 4.8-stable sürümünden indir. `/mnt/project-files` ağ diskidir; projeyi kendi diskine kopyalayıp orada çalıştır.
7. Her ajan kendi dalında çalışır, `main` dalına doğrudan yazmaz. Depo herkese açıktır: isim, e-posta, anahtar koyma.
8. Dosya ve sınıf adları İngilizce, açıklamalar Türkçe. Oyun iki dillidir (Türkçe ve İngilizce) [E]: oyuncunun gördüğü yazı koda ya da sahneye yazılmaz, anahtarla çağrılır; anahtar aynı PR'da hem `ui/lang/tr.po` hem `ui/lang/en.po` içine eklenir (adlandırma: `ui/README.md`). Seslerde söz yoktur; sözlü bir ses eklenirse iki dilde kaydedilir. `tests/test_language.gd` bütün klasörleri denetler.

## 6. Depo ve dosya boyutu

- GitHub 100 MiB üstü tek dosyayı kabul etmez, deponun 1 GB altında kalmasını önerir. Ücretsiz hesapta büyük dosya alanı (LFS) ayda 10 GB depolama ve 10 GB indirmedir.
- Hedefimiz: depo 500 MB altında, tek dosya 20 MB altında. Model `.glb`, doku en çok 1024 px, müzik `.ogg`.
- Blender ve Photoshop kaynakları ile oyun çıktıları depoya girmez.
- Yalnızca lisansı ticari kullanıma izin veren asset girer (CC0 tercih); her biri `assets/LISANSLAR.md` dosyasına yazılır.
