# net/: çok oyunculu

Oyunculardan biri host olur, en çok dört arkadaşı ona bağlanır. Host karar verir; herkes yalnızca kendi gövdesini yürütür.

## Denemek

`net/demo/net_demo.tscn` sahnesini aç (F6), "Oda kur"a bas. İkinci pencere için aynı sahneyi bir daha başlatıp "Odaya katıl"a bas. Komutla:

```
godot --path . res://net/demo/net_demo.tscn -- --host --name=Ada
godot --path . res://net/demo/net_demo.tscn -- --join=127.0.0.1 --name=Bora
```

Aynı evdeki başka bilgisayardan, host'un ekranında yazan adresle katılınır. İnternetten katılmak için host'un modeminde UDP 24565 yönlendirilmelidir; Steam bağlantısı gelince buna gerek kalmayacak.

Testler: `tests/run.sh net/tests`. Oturum testleri gerçek istemciler için ayrı Godot süreçleri açar; ikisi 80-110 ms gecikme ve %5 paket kaybı ekler.

## Arayüz için (`ui/`)

| `Net` çağrısı | |
|---|---|
| `host(ad)`, `join(adres, ad)`, `leave()` | `host` ve `join` hata kodu döndürür; `join` sonucu sonra sinyalle gelir |
| `set_ready(bool)`, `everyone_ready()` | Lobi |
| `kick(peer_id)` | Yalnızca host |
| `players[peer_id]` | `name`, `slot` (0-4, renk için), `ready` |
| `state`, `is_online()`, `is_host()`, `my_id()` | `is_host()` bağlantı yokken de doğrudur |

| `EventBus` sinyali | |
|---|---|
| `session_started` | Odaya girildi, `Net.players` dolu |
| `session_ended(neden)` | `net_left`, `net_full`, `net_version_mismatch`, `net_connect_failed`, `net_host_lost`, `net_kicked` |
| `player_joined`, `player_left`, `lobby_changed` | Her makinede yerel yayılır |

## Bölüm sahnesi için

- `NetPlayerSpawner`: her oyuncuya bir gövde açar. `player_scene`, `local_rig` (PlayerRig), `voice` (VoiceChat) ve `spawn_points` alır. Gün başında host `respawn_all()` çağırır.
- `HeightTransfer` ve `VoiceChat` her makinede aynı sahne yolunda durur. Örnek: `net_demo.tscn`.

## Öteki masalarla anlaşma

**Kararı host verir, sinyali host'ta bir kez yay, gerisini ağ yapar.** `EventRelay.RELAYED` tablosundaki `EventBus` sinyalleri istemcilerde aynen yeniden yayılır. Sonradan katılana her konunun yalnızca son hâli anlatılır, önce evre gelir. Yeni bir karar sinyali eklenirse o tabloya bir satır yazılır.

| Sinyal | Yolu |
|---|---|
| `height_give_requested` | İstemciden host'a. Veren her zaman gönderendir, başkasının boyu verilemez. |
| `noise_made` STEP | İletilmez, her makine gövdelerin hareketinden hesaplar |
| `noise_made` VOICE | İletilmez, host ses paketlerinden çıkarır |
| `noise_made` ITEM, CAT | Host'tan istemcilere, ses çalınsın diye |
| `player_rejoined(eski, yeni)` | Yalnızca host'ta, gövdesi açılmadan önce. `peer_id` ile kayıt tutan her sistem (boy, zindan) kaydını yeni kimliğe taşır; yoksa oyuncu çıkıp girerek durumundan kurtulur. |

- **Bir oyuncuyu taşımak** (zindan, doğma): host'ta `Net.movement.teleport(peer_id, konum)`. Gövdenin konumunu doğrudan yazmak uzaktaki oyuncuyu taşımaz.
- **Eşya:** `LootBody`'nin altına `NetItemBody` ekle, `item_id` ver (her makinede aynı olmalı). Fizik host'ta işler. Eşya eldeyken her makinede `synced = false`, bırakılınca `true`.
- **Ses kanalı:** 0 olaylar, 1 hareket, 2 eşya, 3 sesli sohbet.

## Nasıl çalışır

- **Hareket:** saniyede 30 kez gider. Uzaktakiler 100 ms geriden, iki paketin arası doldurularak çizilir; paket gecikirse 80 ms daha aynı hızla yürütülür. Host, boya göre en yüksek hızın 1,25 katını aşanı geri çeker.
- **Kopup dönen:** her kurulumun rastgele bir kimliği vardır (`user://net_identity`), yalnızca host'a gönderilir. Aynı kişi, host kopmayı fark etmeden dönse bile eski yerini alır ve boyunu değiştiremez.
- **Yük:** beş kişi birden koşarken host yaklaşık 124 kbit/sn gönderir, 38 kbit/sn alır. Sesli sohbet bunun dışındadır.
- **Steam:** `NetTransport`'tan yeni bir sınıf yazılıp `Net.transport`'a verilecek; oyunun gerisi değişmez.

## Sınırlar ve varsayımlar [V]

- Host çıkarsa oda kapanır, başkasına geçmez.
- Soygun sürerken katılınabilir.
- Çöken ya da interneti kesilen oyuncu 5-15 saniyede düşer. Bölüm yüklerken bundan uzun donan makine de düşer.
- Eşya fiziği yalnızca host'ta işler; istemci ittiği eşyanın kımıldadığını kısa bir gecikmeyle görür.
