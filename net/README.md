# net/: çok oyunculu

Oyunculardan biri host olur, en çok dört arkadaşı ona bağlanır. Host karar verir; herkes yalnızca kendi gövdesini yürütür.

Arkadaşlarla yalnızca Steam'den oynanır (`SteamTransport`). Steam'siz oyun tek başınadır ve ağa hiç çıkmaz (`SoloTransport`). Adresle bağlanmak (`EnetTransport`) testler ve denemeler içindir, menüde yoktur.

## Denemek

`net/demo/net_demo.tscn` sahnesini aç (F6), "Oda kur"a bas. İkinci pencere için aynı sahneyi bir daha başlatıp "Odaya katıl"a bas. Komutla:

```
godot --path . res://net/demo/net_demo.tscn -- --host --name=Ada
godot --path . res://net/demo/net_demo.tscn -- --join=127.0.0.1 --name=Bora
```

Asıl oyun da, paketlenmişi dahil, aynı `--host` ve `--join` ile Steam'siz denenir.

Testler: `tests/run.sh net/tests`. Oturum testleri (`NetSessionCase`) gerçek istemciler için ayrı Godot süreçleri açar; çoğu 80-110 ms gecikme ve %5 paket kaybı ekler. Kötü ağda bir haberin varması saniyeler sürebilir, sabit süre yerine sonucu bekle. Bağlantı noktasını `NetTestLink.free_port()` seçer; rastgele sayı, yan yana çalışan başka bir testinkine denk gelebilir.

### Steam

GodotSteam eklentisi depoda yoktur ve `addons/godotsteam/` commit edilmez: içindeki `steam_api64.dll` Valve'ındır. Valve bunu yalnızca [Steamworks sözleşmesini](https://partner.steamgames.com/documentation/sdk_access_agreement) kabul eden geliştiricinin kendi oyunuyla birlikte dağıtmasına izin verir, depomuz ise herkese açık. Kurmak için Godot'da **AssetLib** sekmesinde "GodotSteam GDExtension 4.4+" aranıp indirilir ve editör yeniden başlatılır. Steam açıkken (oyundan sonra açılsa da) oyun kendiliğinden bağlanır; eklenti yoksa veya Steam kapalıysa yalnızca tek başına oynanır.

- Oyun Steam'e kaydedilene kadar Valve'ın deneme numarası (480) kullanılır, arkadaşların seni "Spacewar" oynuyor görür. İki kişide de oyun açık olmalı ve iki ayrı Steam hesabı gerekir. Kendi numaramız depoya yazılmaz: Steam'den açılan oyun, Steam'in söylediğini (`SteamAppId`) kullanır; elle açılan, paketin `project.godot`undaki `config/steam_app_id`yi. Böylece aynı paket Playtest'te de asıl oyunda da çalışır.
- **Gerçek Steam ile henüz denenmedi.** Testler sahte bir Steam kullanır (`FakeSteam`); çağrıların adı, girdileri, sabitleri ve `getFriendGamePlayed` cevabının alanları 4.24 sürümünün kendisiyle karşılaştırıldı.
- Eklenti kendiliğinden 4 kanal açar. Bizde 5 kanal var, `project.godot`taki `steam/multiplayer_peer/max_channels` bunun içindir.
- 480 numarasını başka oyunlar da dener; odamızın üstüne `game=CASTLECRIME` yazılır, listeye yalnızca böyle odalar girer.

## Arayüz için (`ui/`)

| `Net` çağrısı | |
|---|---|
| `host(ad)`, `leave()` | `host` tek başına oyunu açar, hata kodu döndürür |
| `set_ready(bool)`, `everyone_ready()` | Lobi |
| `kick(peer_id)` | Yalnızca host |
| `players[peer_id]` | `name`, `slot` (0-4, renk için), `ready`, `hat` (`ThiefView.HATS`'taki sırası; seçene kadar `slot`) |
| `state`, `is_online()`, `is_host()`, `my_id()` | `is_host()` bağlantı yokken de doğrudur |
| `steam.is_ready()` | Arkadaşlarla yalnızca bu doğruyken oynanır |
| `steam.host()` | Steam'de oda kurar; ad Steam'den gelir. Hata kodu döndürür; lobi açılamazsa `session_ended(net_connect_failed)` gelir |
| `steam.rooms`, `steam.rooms_changed`, `steam.join(lobi)` | Steam arkadaşlarının girilebilecek odaları (lobi kimliği -> arkadaşın adı), iki saniyede bir tazelenir; girmek için davet gerekmez. Durumu gizli veya çevrimdışı görünen arkadaşınki listelenmez |
| `steam.is_closed()` | Eklenti var ama Steam kapalı; Steam açılınca oyun kendiliğinden bağlanır |
| `steam.can_invite()`, `steam.invite()` | Odadayken Steam'in arkadaş davet penceresi; Steam oyunun üstüne çizemiyorsa `can_invite()` yanlıştır |

| `EventBus` sinyali | |
|---|---|
| `session_started` | Odaya girildi, `Net.players` dolu |
| `session_ended(neden)` | `net_left`, `net_full`, `net_version_mismatch`, `net_connect_failed`, `net_host_lost`, `net_kicked` |
| `player_joined`, `player_left`, `lobby_changed` | Her makinede yerel yayılır |

Daveti kabul eden oyuncu kendiliğinden katılır, oyunu kapalıysa Steam açar; arayüz yalnızca aynı sinyalleri görür.

## Bölüm sahnesi için

- `NetPlayerSpawner`: her oyuncuya bir gövde açar, ayrılanınkini siler. `player_scene`, `local_rig` (PlayerRig) ve `voice` (VoiceChat) alır; kamerayı ve ses kaydını kendisi bağlar. `bodies[peer_id]`, `local_body()`, `body_added(peer_id, body)`, `body_removed(peer_id)`.
- `EventBus.castle_ready` gelince herkesi o şatonun ya da üssün `PLAYER_SPAWN` noktalarına koyar. Şatosunu geç kuran ve sonradan katılan da kendi hazır olunca konur. Şatosuz sahnede `spawn_points` elle verilir.
- `VoiceChat` her makinede aynı sahne yolunda durur. Örnek: `net_demo.tscn`.
- İstemcide sıra hep şöyledir: `player_joined`, `session_started`, sonra evre ve öteki son durumlar. Sahnesi daha sonra açılan sistem son evreyi `Net.events.last(&"phase", 0, [])` ile okur: `[evre, gün]`.

## Öteki masalarla anlaşma

**Kararı host verir, sinyali host'ta bir kez yay, gerisini ağ yapar.** `EventRelay.RELAYED` tablosundaki `EventBus` sinyalleri istemcilerde aynen yeniden yayılır. Sonradan katılana her konunun yalnızca son hâli anlatılır, önce evre gelir. Yeni bir karar sinyali eklenirse o tabloya bir satır yazılır.

| Sinyal | Yolu |
|---|---|
| `height_give_requested` | İstemciden host'a. Veren her zaman gönderendir, başkasının boyu verilemez. |
| `noise_made` STEP | İletilmez, her makine gövdelerin hareketinden hesaplar |
| `noise_made` VOICE | İletilmez, host ses paketlerinden çıkarır |
| `noise_made` ITEM, CAT, OBSTACLE | Host'tan istemcilere, ses çalınsın diye |
| `humming_changed` | Tuşa basan makinede kendi `peer_id`'siyle yayılır; host'ta ve öteki istemcilerde yeniden yayılır |
| `emote_requested` | İstemciden host'a; isteyen her zaman gönderendir. Listede olmayan ad ve saniyede ondan çoğu yok sayılır, bırakma isteği hep geçer |
| `player_emoted` | Host yayar, isteyen dahil herkese gider. Sonradan gelene yalnızca süren emote anlatılır |
| `crew_size_changed` | Host yayar. Sonradan gelene `phase_changed`'den önce ulaşır, şato rafları doğru yükseklikte kurulur |
| `player_rejoined(eski, yeni)` | Yalnızca host'ta, gövdesi açılmadan önce. `peer_id` ile kayıt tutan her sistem (boy, zindan) kaydını yeni kimliğe taşır; yoksa oyuncu çıkıp girerek durumundan kurtulur. |

- **Bir oyuncuyu taşımak** (zindan, doğma): host'ta `Net.movement.teleport(peer_id, konum)`. Gövdenin konumunu doğrudan yazmak uzaktaki oyuncuyu taşımaz.
- **Eşya:** `LootBody`'nin altına `NetItemBody` ekle, `item_id` ver (her makinede aynı olmalı). Fizik host'ta işler. Eşya eldeyken her makinede `synced = false`, bırakılınca `true`.
- **Kanallar:** 0 güvenilir giden her şey, 1 hareket, 2 eşyanın akan yeri, 3 sesli sohbet, 4 canlılar. Sıra yalnızca aynı kanalda korunur: başka kanaldan giden güvenilir haber, ağ takılınca olayları geçer. Bu yüzden `"reliable"` RPC'ye kanal yazılmaz.

## Nasıl çalışır

- **Hareket:** saniyede 30 kez gider. Uzaktakiler 100 ms geriden, iki paketin arası doldurularak çizilir; paket gecikirse 80 ms daha aynı hızla yürütülür. Host, boya göre en yüksek hızın 1,25 katını (rüzgârda artı `outside_push`) aşanı geri çeker.
- **Sürüm:** odaya yalnızca aynı paketi açan girer, farklıysa `net_version_mismatch` ile döner. Paketleme her pakete ayrı bir `application/config/version` yazar; kaynaktan çalışanlarda boştur, kendi aralarında denetlenmez, orada herkes aynı commit'i açmalıdır.
- **Steam'de girerken host donmuşsa:** Steam, host'un oyunu 10 saniye içinde bağlantıyı açmazsa vazgeçer ama eklenti bunu söylemez, hep bağlanıyor görünür. Bu yüzden istemci 11 saniyede bir, lobiden çıkmadan bağlantıyı baştan kurar. Host'un oyunu açık olduğu lobinin sahibinden anlaşılır: 60 saniyeye kadar beklenir, sahip değiştiyse hemen vazgeçilir. Bağlantı bir kez açıldıktan sonra yenilenmez, onu oyun donarken de Steam tutar; o zaman 180 saniyeye kadar beklenir.
- **Adresle girerken cevap gelmezse (testler):** ENet cevapsız paketi her seferinde iki kat bekleyip yineler; art arda birkaç kayıpta ya da sanal ağ yeni kurulurken sıradaki deneme saniyeler sonraya kalır. Bu yüzden host'tan 3 saniye haber gelmezse istemci bağlantıyı kendiliğinden baştan kurar. Hiç cevap gelmezse 30 saniyede vazgeçer; bu kadar uzun, çünkü odayı o an kuran yavaş bilgisayar ilk şatoyu çizerken donmuş olabilir. Host bir kez cevap verdiyse oradadır: son cevabından sonra 60 saniyeye kadar, her denemede iki kat sabırla beklenir. Donduğunu bildiren host 180 saniyeye kadar beklenir, bu arada bağlantı yenilenmez. Host, aynı oyun penceresinin önceki denemesini hemen çıkarır.
- **Kopup dönen:** her kurulumun rastgele bir kimliği vardır (`user://net_identity`), yalnızca host'a gönderilir. Aynı kişi, host kopmayı fark etmeden dönse bile eski yerini alır ve boyunu değiştiremez.
- **Günlük:** `NetLog`, bağlantının adımlarını oyunun günlüğüne (`user://logs/godot.log`) yazar: oda, kapıya gelen, neden alınmadığı, çıkan, donma ve 30 saniyede bir gecikme ile kayıp. Uzaktaki arkadaş giremezse iki tarafın dosyasına bakılır. Host'ta "kapıda" satırı yoksa paketler ona hiç ulaşmamıştır.
- **Yük:** beş kişi birden koşarken host yaklaşık 124 kbit/sn gönderir, 38 kbit/sn alır. Sesli sohbet bunun dışındadır.
- **Testlerin ENet bağlantısı (`EnetPeer`):** Godot 4.8'in `ENetMultiplayerPeer`'i yerine kullanılır, paket biçimi aynıdır. Hazır olanda iki sorun yayın sürümünde yeniden üretildi: geçersiz numarayla gelen bağlantı host'u çökertebiliyor ([#125744](https://github.com/godotengine/godot/issues/125744)) ve yollanamayan tek paket odayı kapatıyor ([#115890](https://github.com/godotengine/godot/issues/115890)). İlkini editör sürümü gizler; denemek için yayın sürümü gerekir.
- **Donan oyun (`EnetWatch`):** Steam bağlantıyı kendi iş parçacığında sürdürür. Testlerde ise oyun yarım saniyeden uzun donarsa ENet'i ayrı bir iş parçacığı sürdürür: gelenlere cevap verir, önemli haberleri sırasıyla saklar, hareket ve sesin yalnızca sonuncusunu tutar, saniyede bir boş paketle "buradayım" der. Bu olmadan ENet donan arkadaşı saniyelerce gecikmeli sanıyor ve kaybolan haberi donma bittikten 50 saniye sonra yineliyordu. ENet iki yerden aynı anda kullanılamaz: `EnetPeer` içinde ona dokunan her iş `_watch.lock()` ile sarılır.
- **Bağlantı yolu:** `NetTransport`'un üç alt sınıfı vardır: Steam (`SteamTransport`), tek başına (`SoloTransport`, seçilmedikçe kullanılan) ve testlerde doğrudan adres (`EnetTransport`). Oyunun gerisi hangisi olduğunu bilmez. Steam lobisini ve daveti `SteamLink` yürütür.

## Sınırlar ve varsayımlar [V]

- Host çıkarsa oda kapanır, başkasına geçmez.
- Soygun sürerken katılınabilir.
- Çöken ya da interneti kesilen oyuncu 10 saniyede düşer; daha kısa kesintiyi oyuncu yalnızca donma olarak görür. Kesinti bitince hareket hemen sürer, eşya alma ve boy verme gibi haberler en çok kesinti kadar daha bekleyebilir. Oyunu donan ama çökmeyen düşmez: donduğunu kendisi bildirir (Steam odasında bağlantısının ayakta olmasından anlaşılır) ve 180 saniyeye kadar beklenir; host donarsa konukları da onu böyle bekler. Haberi hiç gelmeyen, odaya gireli ya da yeni şatoya geçeli bir dakika olmamışsa (donduğu süre sayılmaz) 60 saniye beklenir. Bu sürede çöken arkadaş, düşene kadar soygunun başlamasını bekletir; oyunu yeniden açarsa eski yerini hemen alır. Donmuş oyunun yanında aynı bilgisayardan ikinci bir oyun girerse ikisi de odada kalır.
- Eşya fiziği yalnızca host'ta işler; istemci ittiği eşyanın kımıldadığını kısa bir gecikmeyle görür.
