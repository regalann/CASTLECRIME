# Arayüz

Ana fikir: **her şey boyla ölçülür.** Yazılar hırsızların bacakları gibi uzayan kendi alfabemizle çizilir; oyundaki gibi biri uzarken diğeri kısalır.

| Ekranda | Nasıl okunur |
| --- | --- |
| Gürültü | Şato sahibinin kulakları uzar, göz kapakları açılır. Gürültü örtülünce kulağına çanlar gelir. Uyandırılıp yeniden uyuyan sahibin bir gözü aralık kalır, altında "Uykusu hafif" yazar (`owner_sleep_changed`). Kendiliğinden kalktıysa "Evi geziyor", üçüncü uyandırıştan sonra "Uykusu kaçtı" yazar (`owner_sleepless`); uykusu kaçanın gözleri aradıkça kapanmaz. Kafasına eşya ya da kapak yiyince sersemler: her yıldız 2 saniyedir, kalan saniye altında yazar (`owner_dazed`) |
| Süre | Eriyen mum |
| Para | Rakamlar hedef rafına uzanır; değince gün tamamdır ve üstünde "Şoför kapısına git" yazar |
| Ekip | Boyları kadar uzun hırsızlar: konuşan, saklanan, tutulan ve zindandaki belli olur. Dev (7,25 m) ve cüce (0,50 m) sıkıştırılarak çizilir, yanlarında gerçek metre yazar |
| Boy verme | İki ad yan yana; veren kısalır, alan uzar |
| Basılı tutulan iş | İpucunun altında "basılı tut" yazar, tuttukça harfler soldan sağa uzar |
| Saklanınca | Kapağı aralama ve nefes tutma tuşları; tutunca kabarcıklar azalır. Sahip yaklaştıkça nefes yazısı kabarır, nefesi duyacak kadar yakınken kızarır. Kapağı tutunca yalnızca çarpma tuşu ve "Şimdi!" kalır |
| Boy yetmeyince | Eksik ya da fazla santim: "40 CM DAHA LAZIM", 1 m'den fazlası metreyle. Birden çok arkadaş gerekiyorsa kaç kişi olduğu; 4,8 m'yi geçen deve kapıya sığmadığı söylenir |
| Emote çarkı | Seçilen dilim uzar, iki komşusu ona boy verip kısalır; ortadaki baş seçime bakar. Resimleri yerel oyuncunun kazağı ve şapkasıyla çizilir. Seçimi kontroller yapar, çark yalnızca `emote_wheel_changed` sinyalini gösterir. Kâğıt masasında açılınca ortadaki kâğıtlar ve yazılar çekilir, tık çarkındır |
| Üste gezerken | Sağ altta ortak kasa: para kazandıkça altın kulesi uzar, harcayınca kısalır. Üstte gecenin şatosu ve hedefi. Durağın altında basamağı ve etkisi, şatonun hedefi ya da kamyonetteki yer yazar (`hideout_book.gd`) |
| Kâğıt masasında | Pişti ve batak (`cards/`). Eli altta, oyuncular masadaki yerlerinde. Kâğıdın ortasındaki işaret sayısı kadar uzundur; vale hırsız, kız kedi, papaz şato sahibidir. Sırası gelenin yanındaki mum, masa onun yerine oynayana kadar erir |
| Yolda | Ekip kamyonetin damında; şato kurulana kadar (`menu/travel_screen.gd`) |
| Menü | Seçilen kelime boyunu komşularından alır |
| On gün | Lobideki merdiven; her günün basamağı istenen para kadar yüksek |

Boy farkı bilgi verir ama ölçülü kalır: menü ve uyarı harfleri normal boyun %85-140'ı arasındadır (`test_ui_type.gd` denetler); daha çok uzayan yalnızca hedefe varan para ve oyunun adıdır. Canlı çizgi de yalnızca oyunun adındadır. Yeni yazıyı 1080 satırlık ekranda 24 pikselden küçük yazma.

Denemek için `ui/demo/ui_demo.tscn` sahnesini aç ve F6'ya bas. Ağ ve oyun gerekmez, tuşlar ekranda yazar.

## Oyuna bağlamak

Ana sahneye bir `res://ui/ui_root.tscn` koymak yeter. Hangi ekranın açılacağını `EventBus.phase_changed` ve `Net` belirler; fareyi de o yakalar ve bırakır.

- `menu_open` ve `menu_open_changed(open)`: menü açıkken oyuncunun kontrollerini kapat. Duraklatma oyunu durdurmaz. Menü, onu kapatan tuş bırakılınca kapanmış sayılır: "Devam"ı seçen boşluk ya da A zıplatmaz, tık eldekini attırmaz.
- Kol: menülerde yön tuşları ve sol çubuk gezdirir, A seçer, B geri döner, Start molayı açıp kapatır (`menu_keys.gd`). Yeni bir menü tuşu okurken `event.is_action_pressed` yerine `MenuKeys.pressed` kullan; yoksa itilen çubuk her kıpırtısında bir adım daha atar.
- Arkadaşlarla yalnızca Steam'den oynanır: "Arkadaşlarla" Steam odası kurar, "Tek başına" kimsenin giremeyeceği bir oyun açar. Steam kapalıysa "Arkadaşlarla" odayı kurmaz, Steam'i açmasını söyler; GodotSteam eklentisi yoksa hiç görünmez. Oda hazır olunca "Davet et" kendiliğinden çıkar.
- `save`: bu bilgisayardaki ilerlemenin `SaveStore`'u. Kayıt varsa ana menü "Devam et" ve "Yeni oyun" ile açılır, sıradaki şato ile kasa yazar; kiminle oynanacağı ondan sonra sorulur (Steam'siz pakette sorulmaz). "Yeni oyun" önce onay ister; eski kayıt onaylayınca değil, oyun açılınca silinir. Kayıt yoksa ya da `save` verilmezse menü doğrudan "Arkadaşlarla" ve "Tek başına" ile açılır. Kayıt yalnızca oda kuranındır.
- `hideout`: üs sahnesi kuruluysa (`CastleLoader.hideout_scene`) `true` ver. O zaman lobi ekranı açılmaz: `LOBBY`'de kontroller açık, üssün göstergeleri görünür; Esc mola menüsünü açar, davet oradadır. Steam odasını kurana arkadaşlarının kendi ana menülerinden girebileceği yazar (`FriendsNote`); tek başınayken bu üstte de durur. Arkadaşların menüsünde odalar (`Net.steam.rooms`) ad levhasının altında durur (`FriendRooms`). Oda ilk kez yola çıkana kadar üstte şoför kapısına gidileceği yazar. `TRAVEL` ekranını arayüz çizer.
- Kâğıt masası: üs kurulunca sahnedeki `CardTable` düğümünü arayüz kendisi bulur. Oyuncu oturunca ekran açılır, fare serbest kalır, `menu_open` kapalı kalır.
- `voice`: oyuncunun `VoiceChat` düğümünü ver; vermezsen mikrofon ayarları görünmez.
- Görüntü kalitesi: `castle_atmosphere` grubundaki düğüme uygulanır (`UiSettings.apply_quality`). "Otomatik" varsayılandır ve seçimi görsel masasına bırakır.
- Lobideki ve sonuç ekranındaki "başla" düğmesi `EventBus.phase_advance_requested` yayar. Soygunu menü bitirmez; o iş arabanın şoför kapısındadır (`interact/van_door.gd`).
- Ana menünün arkası: `menu_view` grubundaki `CanvasLayer`, menü açılınca `raise()`, kapanınca `lower()` duyar (ayarlar kapatmaz). Görünürse menünün duvarı silinir, raf iplere asılır ve ayarlar onun üstüne koyu bir perdeyle açılır. Görünmüyorsa ya da yoksa duvar kalır. Başlık her pencerede ekranın üst 350 birimindedir, kelimeler tabandadır.
- Yol: `TRAVEL`'da `finale` düğümü görünürse arayüz yalnızca "Yoldayız" ile şatonun adını yazar, yoksa yolu kendisi çizer.
- Varış filmi: soygun başlarken `finale` düğümü görünürse gösterge o gizlenene kadar bekler, sağ üstte ilk 2,6 saniye şatonun adı durur (`hud/castle_card.gd`). Kontroller açıktır; Esc filmi geçer, duraklatmaz.
- Gün sonu filmi: `finale` grubundaki düğümün (`visuals/finale/finale.gd`) `seconds_left()` değeri 0 olana kadar sonuç ekranı bekler, gösterge gizlidir ve menü açık sayılır. Tuş ya da tık `skip()` çağırır (konuşma tuşu sayılmaz). Düğüm görünürse sonuç ekranı saydam açılır. Düğüm yoksa sonuç hemen gelir.

Göstergelerin gerisi `core/event_bus.gd` sinyallerini dinler. Arayüz oyunun durumunu hiçbir zaman değiştirmez.

## Diğer masalar için

- **Uyarı:** `EventBus.toast_requested.emit(&"TOAST_…")`, metni `lang/` içine. Kendi rengi olsun istersen `hud/toast.gd` içindeki `_COLORS`. Bu sinyal host'tan herkese gider; yalnızca bu oyuncunun göreceği uyarı `own_toast_requested` ile gelir.
- **Yeni eşya:** anahtarı `ITEM_` + model adının büyük hâlidir. Cepteki resmi `assets/loot/` ya da `assets/props/` içindeki modelden kendiliğinden çıkar; yalnızca adını `lang/` içine ekle.
- **Yeni emote:** `Emotes.ALL` listesine ekle, adını `lang/` içine `emote_` + ad anahtarıyla, resmini `hud/emote_art.gd` içine yaz.
- **Yeni engel ya da şato:** `OBSTACLE_` + etiket, `CASTLE_` + kimlik.
- **Yeni tuş:** `Controls` içinde tanımla, `key_binds.gd` listesine ve `lang/` içine `ACT_` + eylem adıyla ekle; tuş ayarlarında çıkar.
- **Metin:** `lang/tr.po` ve `lang/en.po` birlikte değişir. Eksik kalan anahtarı ve alfabede olmayan harfi testler söyler; başka masaların anahtarlarını, şatolardaki adları ve koda gömülü yazıyı `tests/test_language.gd` denetler.
- **Dil:** oyuncu dili ana menünün sol üst köşesinden (`menu/language_pick.gd`) ya da ayarlardan seçer; ikisi de `UiSettings.language` değerini değiştirir. Seçilmemişse Türkçe bilgisayarda Türkçe, ötekilerde İngilizce açılır.

## Klasörler

- `type/`: alfabe (`stretch_glyphs.gd`), yazı çizimi, yaylar ve düz renkli şekiller. Alfabede olmayan harf (örneğin bir oyuncunun adında) yedek yazı tipiyle çıkar.
- `cards/`: kâğıtların çizimi ve masanın ekranı. `hud/`: soygun ve üs ekranı. `menu/`: ana menü, lobi, duraklatma, sonuç, ayarlar, tuşlar.
- `splash.png`: oyun açılırken görünen resim, ana menünün kelimeleri gelmeden önceki hâli. Menü onun üstüne açıldığı için duvar, raf ya da oyunun adı değişince `ui/demo/ui_demo.tscn` içinde soygundayken P'ye basıp yeniden çiz.
- `icon.png` ve `icon.ico`: oyunun simgesi. Onu da aynı P tuşu çizer (`demo/icon_art.gd`); 16 ve 32 pikselde yalnızca kafa kalır.
- `ui_settings.gd`: ayarlar, `user://settings.cfg`. `ui_session.gd`: menülerin ağdan istedikleri; gerçeği `net_session.gd`.
- `tests/`: `tests/run.sh ui/`
