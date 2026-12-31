# player/: oyuncu gövdesi ve eşya fiziği

Deneme odası: `player/demo/player_demo.tscn` (WASD, Shift, Ctrl, Boşluk; arkadaşının yanında Q boy verir, E ondan alır; 1 su, 2 rüzgâr, 3 tutulma).
Test: `tests/run.sh test_player`, `tests/run.sh test_jump`, `tests/run.sh test_zones`, `tests/run.sh test_dwarf_and_giant`, `tests/run.sh test_dungeon` (on şatonun zindanı), `tests/run.sh test_shared_spot` (aynı yere konan oyuncular), `tests/run.sh test_felt_soles`, `tests/run.sh test_dart_flight`

## PlayerBody (`player.tscn`)

Başlangıç noktası ayakların altıdır. Her gövde `players` grubundadır. `Placeholder` geçici görüntüdür, modelle değişir.

| Kim | Ne yapar |
|---|---|
| gameplay | Her fizik karesinde `move_input` (y geri), `wants_run`, `wants_crouch`, `wants_sneak` (ayakta sessiz yürüyüş), `wants_jump`, `holds_jump` (zıplama tuşu hâlâ basılı mı) ve `rotation.y` yazar. Kamera için `eye_height()`, erişim için `reach()` okur. |
| ağ | `peer_id` ve düğümün yetkisini verir. Konum, `rotation.y` ve `gait` eşitlenir; başka alan gerekmez. Boy `EventBus.height_changed` ile gelir. Host hızı `MovementRules.top_speed` ile denetler. İstemcide `push_requested` sinyalini host'a iletir, host eşyaya `apply_impulse` uygular. |
| etkileşim | Saklanınca `movement_enabled = false`, büyük eşyada `carried_mass` (kg), doğma ve zindan için `teleport()`. Host, başka oyuncunun yerde olup olmadığını `is_grounded()` ile sorar; `is_on_floor()` uzaktaki kopyada hep false döner. |
| animasyon, ses | `stepped(gait, loudness)`, `step_loudness(gait)`, `gait`, `body_height`, `velocity`, `is_grounded()`; hepsi uzaktaki kopyada da doğrudur. |

- Adım sesi (`noise_made`, STEP) her makinede, uzaktaki kopyalar dahil, yer değişiminden hesaplanır. **Ağ katmanı STEP gürültüsünü yeniden yaymamalı**, yoksa iki kez sayılır. Konum saniyede 20 kez gelse de adım sayısı değişmez.
- **Keçe tabanlar:** `step_loudness(gait)` boyu, basılan zemini ve üste alınan `felt_soles` basamağını (`HideoutCatalog.SOLES_STEP_NOISE`) hesaba katar. Basamak `EventBus.hideout_changed` ile gelir; sonradan katılanın gövdesi onu arkadaşından okur. Yere inişi de hafifletir, kulacı ve düşen eşyayı değiştirmez.
- **Zıplama:** tepe yüksekliği boyla belirlidir ve hiçbir şey onu artırmaz. Çıkış ve iniş yerçekimi ayrıdır (`RISE_GRAVITY`, `FALL_GRAVITY`): herkes çıktığından hızlı iner, dev ağır kalkıp sert iner. `holds_jump` false olursa yükselme kesilir ve alçak sıçranır. Kenardan çıkan `COYOTE_TIME` içinde yine zıplayabilir; savrulan zıplayamaz. Havada yön vermek kısada kolay, devde zordur (`AIR_CONTROL`); tuşu bırakan momentumunu sürdürür.
- **İniş:** gürültü düşülen yüksekliğe göredir (`MovementRules.landing_mult`): kendi zıplamasından inen koşan adım kadar, alçak sıçrayan daha az, yüksekten düşen en çok `LAND_MULT_MAX` kat ses çıkarır. `eye_height()` inişte kısa bir an çöküp doğrulur.
- Gövde boyu kendisi değiştirmez; yalnızca `EventBus.height_changed` ile gelen değeri uygular. Boy oyuncular arasında geçer, kimse tek başına uzayıp kısalamaz. `reset_height()` yalnızca gün başı içindir.
- Alçak tavan altında uzayan oyuncu sığdığı kadar uzar. Gövdesi boyunun %90'ından kısa kalırsa eğilmiş sayılır: çömelme hızında ve sessizliğinde yürür, koşamaz, zıplayamaz. Tavan bitince doğrulur.
- `teleport()` ile alçak bir yere konan uzun oyuncu (zindana atılan dev) o anda tavana sığacak kadar kısalır; her makinede aynı olur.
- Gövde kendiliğinden çömelmez: çömelse de sığmadığı kapının, alçak tavanın önünde takılmadan durur, geri dönebilir, boy verince geçer.
- **Arkadaşının durduğu yere konan** (dolaptan çıkan, zindana atılan, oyuna giren) onunla ayrılana kadar çarpışmaz; ikisi birbirinden `PART_SPEED` ile yavaşça ayrılır, yürüyen de içinden çıkıp gider. Kaç kişi olduğu fark etmez. Her makine bunu `teleport()` ve doğma anında kendisi hesaplar, ek mesaj gerekmez. Çarpışsalardı motor onları tek adımda yarım metre fırlatır, host da geri çekerdi. Savrulanla savuran arasında ayrılma `PASS_TIME` kadar bekler ki savuran yerinden oynamasın.
- Dar aralıkta uzayan oyuncu genişlemez; aralıktan çıkınca yavaşça genişler.

## Şatolardaki alanlar (`zones/`)

Üçü de `Area3D`'dir: `size` verilir, her makinede aynı yere konur, içindeki oyuncuyu kendisi bulur. Başlangıç noktası tabanın ortasıdır. Durumlarını (`active`, `target_depth`) alanı yöneten masa her makinede değiştirir.

| Alan | Ayarı | Gövdeye etkisi |
|---|---|---|
| `FloorZone` | `tag`: `creaky_floor`, `gold_floor` | Adım gürültüsü `ObstacleRules.creak_mult` veya `GOLD_MULT` kadar artar. Hangi zemine basıldığı: `floor_tag()`. |
| `WaterZone` | `target_depth` | Su saniyede 30 cm yükselir veya alçalır. `ObstacleRules.can_wade` diyen yavaşlayarak yürür, öteki yüzer: başı suyun 25 cm üstünde kalır, `gait` `SWIM` olur, kulaçları yürümekten iki kat gürültülüdür. |
| `WindZone` | `active`, yön (-Z) | `outside_push` kadar savurur. 2,20 m ve üstü bir arkadaşın veya duvarın 1,5 m arkasında esmez. |

- **Yüzen** yerde sayılmaz (`is_grounded()` false), bu yüzden eşya alamaz; yoksa su yüksek rafa boy yerine geçerdi. Büyük eşyayı `swimming_changed(true)` gelince `interact/` düşürür. Sudan merdiven veya rampayla çıkılır, kenara tırmanılmaz.
- **Rüzgâr ve ağ:** host'un hız sınırına `outside_push.length()` eklenmeli, yoksa savrulan oyuncu geri çekilir. İçinden ayrıldığı arkadaşının itişi de bunun içindedir.
- **Sersemlemek:** `EventBus.player_stunned` gelince o kadar saniye yürüyemez ve zıplayamaz; rüzgâr ve arkadaşları yine sürükler, bakabilir ve konuşabilir. Her makinede `is_stunned()`.
- **İtilmek:** `EventBus.player_shoved` hızı gövdenin hızına eklenir (en çok `SHOVE_TOP`). Yere basana kadar havada yavaşlamaz ve yerdeki eşyanın üstünden uçar. Host hız denetimine `SHOVE_TOP` kadar pay verir. Savuranla iç içe başladıysa ayrılana kadar çarpışmazlar.
- **İçine giren eşya:** istemcide eşyalar donuktur, host onları gövdenin geriden gelen kopyasıyla iter. Gövdenin içine girmiş donuk eşyaya çarpılmaz; yoksa ikisi birbirini sürükleyip sonsuza kadar kayar.
- **Tutulmak:** `EventBus.player_grabbed` gelince gövde o anda durur, duruşu değişmez, rüzgâr itmez; `player_released` ile çözülür. Tutulan oyuncu bakabilir, konuşabilir, boy alıp verebilir.

## LootBody (`loot_body.gd`)

`RigidBody3D`; altına bir `CollisionShape3D` ve model eklenir, `mass` verilir. Çarpınca `impacted(speed)` ve ITEM gürültüsü yayar; oyuncuya ya da, maskesinde `LAYER_CREATURE` varsa, canlıya çarpınca `struck(gövde, hız)` yayar. Bırakmak veya fırlatmak için `release(konum, hız)`. Yalnızca host'ta serbesttir, istemcide `freeze = true` olur ve itilince yerinden oynamaz, `push_requested` ile host'tan istenir; ITEM gürültüsünü istemcilere ağ katmanı taşır.

## Dart oku (`dart_flight.gd`)

Ok `RigidBody3D` değildir, yolu kapalı bir formüldür: aynı `from`, `velocity` ve süre her makinede aynı yeri verir.

1. Eldeki ok `DartFlight.velocity(bakış, boy, süre)` yönüne bakar; süre, oku eline alalı geçen saniyedir. Titreme bunun içindedir.
2. Atınca host `DartFlight.trace(world, göz, velocity, [atanın RID'i])` çağırır: `points`, `time`, `hit`, `normal`, `collider`. Duvar, kapı ve oyuncu oku durdurur; hiçbir şeye değmezse `collider` null olur.
3. Host `from`, `velocity` ve `time` yollar. Her makine oku `position_at()` ile uçurur, burnunu `velocity_at()` yönüne çevirir ve `time` dolunca durdurur.

| Boy | Hız | 2,4 m'de düşüş | 2,4 m'de elin en çok sapması |
|---|---|---|---|
| 0,50 m | 8 m/sn | 44 cm | 1 cm |
| 1,00 m | 11 m/sn | 23 cm | 2 cm |
| 1,85 m | 15 m/sn | 13 cm | 4 cm |
| 2,70 m | 20 m/sn | 7 cm | 10 cm |
| 7,25 m | 28 m/sn | 4 cm | 22 cm |

Sayılar, çizgisi tahtadan 2,4 m uzakta ve ortası yerden 1,73 m yukarıda olan tahtaya göredir; her boy ortayı bulabilir.

## Seviye için ölçüler

| | |
|---|---|
| Çarpışma katmanları | 1 dünya, 2 oyuncu, 3 eşya, 4 kapı (oyuncuyu ve eşyayı durdurur), 5 canlı (yalnızca fırlatılan eşyayı durdurur) |
| Basamak | en çok 30 cm yükseklik, her boyda; test edilen 20 cm yükseklik, 30 cm derinlik |
| Rampa | en çok 45 derece; test edilen 25 derece, şato merdiveninde denenen 33 derece |
| Çömelince yükseklik | boyun %60'ı |

Boya göre gövde; aradaki boylar bu satırların arasından düz çizgiyle bulunur (`BodyTuning`):

| Boy | Çap | Çömelince | Zıplama | Koşarken tam hıza çıkma | Durma |
|---|---|---|---|---|---|
| 0,50 m (en kısa) | 26 cm | 0,30 m | 35 cm | 0,20 sn | 0,17 sn |
| 1,00 m | 44 cm | 0,60 m | 45 cm | 0,22 sn | 0,18 sn |
| 1,85 m | 60 cm | 1,11 m | 40 cm | 0,26 sn | 0,20 sn |
| 2,70 m | 76 cm | 1,62 m | 20 cm | 0,48 sn | 0,38 sn |
| 7,25 m (beş kişinin devi) | 76 cm | 4,35 m | 20 cm | 0,69 sn | 0,52 sn |

Dev 2,70 m'den geniş değildir: görünen gövde yalnızca uzar, omuzlar büyümez; seviyenin 76 cm'lik yol denetimi de geçerli kalır.

Kim nereye sığar (gerçek duvar, kapı ve merdiven modelleriyle denendi):

| Yer | Sonuç |
|---|---|
| Kapı ve hücre kapısı (boşluk 3,00 m) | 3,00 m'ye kadar ayakta, 4,80 m'ye kadar çömelerek geçilir. Daha uzunu kapının önünde titremeden durur. |
| Kapının içinde uzamak | Gövde 3,00 m'de kalır, iki yana da yürüyüp çıkar, çıkınca doğrulur. Alçak geçidin içinde de böyledir. |
| Oda (tavan 3,75 m) | Yaklaşık 3,70 m'ye kadar dik durulur. Yaklaşık 4,10 m'den uzun olan eğilmiş sayılır ve odada emekler; kapıdan çıkmak için boy vermesi gerekir. |
| Zindan | Her şatoda 7,25 m ve 4,80 m yakalanıp hücreye kondu: tavana gömülmüyor, yerde duruyor, sığdığı kadar uzuyor. |
| İki katlı salon (tavan 7,75 m) | 7,25 m dik durur. Galerinin altına ve üst kata giremez: merdivende başı tavana değince durur, geri inebilir. 3,60 m üst kata çıkar. |
| 50 cm'lik aralık | 1,00 m geçer, 1,85 m geçemez. |
| 0,50 m | 30 cm basamağa ve şato merdivenine çıkar. 25 cm'den derin suda yüzer. Rüzgâr tam iter (4 m/sn), yürüyüşü ancak yetişir (4,2 m/sn). Kapalı hücre kapısından, duvar dibinden ve köşeden dışarı sızamaz: on şatonun zindanında 24 yöne koşarak, çömelerek ve zıplayarak denendi. |
