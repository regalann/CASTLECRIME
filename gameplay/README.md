# gameplay: ana sahne, kontroller, kamera, boy aktarımı, denge

| Dosya | İçindeki |
|---|---|
| `main/main.tscn` | Oyunun açılış sahnesi (F5): menü, ses, gök ve ışık. Odaya girilince `world.tscn`'i ekler, çıkılınca siler. |
| `main/game_exit.gd` | Oyunun tek çıkış yolu (pencerenin X'i, Alt+F4, menüdeki Çık). Arka planda derlenen gölgelendiriciler bitmeden `get_tree().quit()` çağrılırsa Godot 4.8 donar; burası odadan çıkar, sırayı bekler, sonra kapatır. |
| `main/world.tscn` | Oda açıkken yaşayan her şey. Diğer masaların parçaları buraya takılır, bkz. "Ana sahneye parça takma". |
| `player_rig.tscn` | Yerel oyuncunun kamerası, girdisi ve boy verme isteği. Yalnızca bu makinedeki oyuncunun gövdesine eklenir. |
| `height_transfer.gd` | Boy defteri. Oyun sahnesine bir tane konur, yalnızca host'ta çalışır. |
| `humming.gd` | Mırıldanmanın gürültüsü. Oyun sahnesine bir tane konur, yalnızca host'ta çalışır. |
| `emoting.gd` | Emote kuralı: kim yapabilir, ne zaman biter. Oyun sahnesine bir tane konur, kararı host verir. |
| `emote_picker.gd` | Emote çarkının seçimi (basılı tutma, dilim, kısa dokunuş). Çizimi `ui/` yapar. |
| `outside_camera.gd` | Twerk ve tavukta oyuncunun kendini gördüğü kamera; `player_rig.tscn` içindedir. |
| `transfer_rules.gd`, `look_rules.gd` | Mesafe, nişan ve dönüş hesapları |
| `controls.gd` | Tuş düzeni ve oyuncu ayarları (hassasiyet, ters eksen, görüş açısı, çömelme/koşma/sessiz yürüme aç-kapa, baş sallanması) |
| `demo/gameplay_demo.tscn` | Tek kişilik deneme odası (F6). Tab ile oyuncular arasında geçilir. |

Test: `tests/run.sh gameplay`

## Ana sahne

Menüyü atlayarak iki pencerede denemek için:

```
godot --path . -- --host --name=Ada
godot --path . -- --join=127.0.0.1 --name=Bora
```

`--port=` ile başka port seçilir.

```
Main                 GameMain
├─ Voice             VoiceChat
├─ Ui                UiRoot: menü, göstergeler
├─ Visuals           gök, ay, ışık, efektler
├─ Audio             ses efektleri ve müzik
└─ World             yalnızca odadayken
   ├─ Castles        CastleLoader: üs ya da günün şatosu (Castles.castle)
   ├─ Director       GameDirector: gün, para, gürültü, kayıt
   ├─ HeightTransfer boy defteri
   ├─ Humming        mırıldanmanın gürültüsü
   ├─ Emoting        emote kuralı
   ├─ Players        NetPlayerSpawner: oyuncu gövdeleri
   ├─ Creatures      kedi ve şato sahibi
   └─ Interaction    eşya, saklanma, kapı, zindan
```

### Ana sahneye parça takma

1. Parçan tek bir sahne ya da betikse `world.tscn`'e `World`'ün altına tek düğüm olarak eklenir. Adı her makinede aynı olur; RPC'ler ona yoluyla ulaşır.
2. Şatoya bağlı işe `EventBus.castle_ready(day)` gelince başla; şato `../Castles`.castle. Üs kurulunca gün `Castles.HIDEOUT`'tur, şatoya özgü iş o gün yapılmaz. Üs de şato da her gece baştan kurulur: öncekinden kalanı `phase_changed` `LOBBY` ya da `TRAVEL` olunca sil.
3. Odadan çıkılınca `World` ağaçtan çıkar ve silinir. Autoload'da ya da statik değişkende iz bırakma.
4. Kararı yalnızca host verir (`Net.is_host()`), sonucu `EventBus` ya da kendi RPC'n ile duyurur. Soygun sürerken katılan oyuncu da son durumu almalıdır.
5. Oyuncu gövdesini `Players.local_body()` ya da `players` grubuyla bul; gövdeyi yalnızca host, `Net.movement.teleport(peer_id, yer)` ile taşır.

### Üs, yol, soygun

`LOBBY` üste geçer (`docs/us.md`), şoför kapısı `TRAVEL`'ı, herkesin şatosu kurulunca host `HEIST`'i başlatır. Üs ya da şato kurulup birkaç kare çizilene kadar perde kapalıdır ve gövdeler `PlayerBody.waiting` ile olduğu yerde tutulur; yolda şatosu önce kurulan ötekileri bekler. Boylar hem `LOBBY`'de hem `TRAVEL`'da 1,85 m'ye döner: üste denenen boy soyguna taşınmaz.

Test ana sahnede soygun istiyorsa `await MainBot.start_heist(main)` çağırır.

## Tuşlar

| Eylem | Klavye ve fare | Kol |
|---|---|---|
| Yürü | WASD | Sol çubuk |
| Bak | Fare | Sağ çubuk |
| Koş | Shift | Sol çubuğa bas |
| Çömel | Ctrl | B |
| Ayakta sessiz ve yavaş yürü (basılı tut) | C | RB |
| Zıpla (kısa basınca alçak ve sessiz) | Boşluk | A |
| Boy ver (basılı tut) | Sağ tık | LT |
| Saklanırken nefesini tut (basılı tut) | Boşluk | A |
| Saklanırken kapağı arala (basılı tut) | W | Sol çubuk ileri |
| Etkileşim | E | X |
| Eşyayı at ya da önüne koy; eli boşken arkadaşını it | Sol tık | RT |
| Eşyayı bırak | G | Y |
| Envanter | 1-5, tekerlek | Yön tuşları sola, sağa |
| Bas-konuş | V | LB |
| Mırıldan (basılı tut) | H | Yön tuşu aşağı |
| Emote çarkı (basılı tut, seç, bırak); kısa dokunuş sonuncuyu tekrarlar | T | Yön tuşu yukarı |
| Menü | Esc | Start |

Tuş adları `Controls` sabitleridir. İlk kullanan `Controls.ensure_actions()` çağırır. Harfler fiziksel konumdur, Q ve F klavyede aynı yerdedir.

## Diğer masalarla anlaşma

- **ag:** `height_give_requested` istemciden host'a gider; host `giver_id` gönderenle aynı mı bakar ve sinyali kendinde yeniden yayar. `height_changed`, `height_flow_started`, `height_flow_stopped` host'tan herkese gider. Akış sürerken `height_changed` saniyede en çok 20 kez gelir. Sonradan katılana bütün boylar bir kez gönderilir. Kopup dönen oyuncu için host, gövde sahneye girmeden önce `player_rejoined(old_peer_id, new_peer_id)` yayar; saklanan boy yeni kimliğe geçer.
- **fizik:** gövde `players` grubundadır; `peer_id`, `height`, `body_height`, `eye_height()` verir, `move_input`, `wants_run`, `wants_crouch`, `wants_sneak`, `wants_jump`, `holds_jump` alır. `rotation.y` bu klasörden yazılır. Çömelme "bas ve kalsın" ayarındayken zıplama ve koşma tuşları da doğrultur; çömelikken basılan zıplama gövde doğrulana kadar bekler (`JUMP_FROM_CROUCH`).
- **etkilesim:** eşya almak için oyuncu yerde olmalı (`PlayerBody.is_grounded()`; `is_on_floor()` uzak oyuncuların kopyasında hep `false` döner). Yoksa zıplamak, boy istemenin yerini tutar. Saklanınca gövdenin `movement_enabled` alanı kapatılır, `controls_enabled` açık kalır ki oyuncu etrafına bakabilsin; `PlayerRig.tuck_in()` kamerayı içeri alır ve bakışı sınırlar, `step_out()` bırakır. Kâğıt masasında oturan için `pitch` kamerayı eğik başlatır, `shows_body` kendi ellerini gösterir. Masada fare serbesttir: imleç ekranın kenarına gidince baş o yana döner, emote çarkında imlecin üstünde durduğu dilim seçilir.
- **ses, seviye:** mırıldanma `humming_changed` ile başlar ve biter; host saniyede dört kez `noise_made` (VOICE, `VOICE_NORMAL`) yayar. Sesle açılan engel konuşmayla mırıldanmayı ayırmaz.
- **Emote:** adlar, sıra ve süreler `animation/emotes.gd` içindedir. Yerel oyuncu `emote_requested` yayar, ağ bunu host'a taşır; `Emoting` kabul ederse `player_emoted` herkese gider, boş ad hareketin bittiğini söyler. Kucağında büyük eşya olan, sersem, tutulmuş, saklanan, yüzen, boy alıp veren ve dolabın kapağını tutan yapamaz; küçük eşya engel değildir, zindanda beklerken de yapılır. Twerk ve tavuk yürüyünce ya da zıplayınca biter; yürürken seçilen, oyuncu 1,5 sn içinde durursa başlar. Oturan yalnızca elleriyle yapar; ötekiler için masadan kalkması söylenir. Çarkın durumu `emote_wheel_changed(open, pick)` ile, uyarılar `own_toast_requested` ile yalnızca bu makinede yayılır.
- **Twerk kamerası:** `PlayerRig.camera` hep gözdür; nişan, elin yetişmesi ve kafanın yönü ondan okunur. Ekranda görünen kamera twerkte `PlayerRig.outside` olur (`get_viewport().get_camera_3d()`).
- **Sersemleyen** (`player_stunned`) boy veremez, sürmekte olan aktarımı da kesilir; alabilir. Ekranı `LookRules.dizziness` kadar döner; "Baş sallanması" ayarı kapalıysa dönmez.
- **hud:** `height_target_changed` boy verme ipucunu açıp kapatır; `height_flow_stopped` nedeni söyler. Menü açılınca `PlayerRig.controls_enabled = false`; fareyi yakalayıp bırakmak da menünün işidir. Ayar ekranı `Controls` içindeki değişkenleri yazar.

**Kural [E]:** kimse kendi kendine uzayıp kısalamaz; boy yalnızca bir oyuncu diğerine verince değişir. Alanın üst sınırı yoktur: herkes cüceye, biri deve dönüşebilir. Veren `HEIGHT_MIN` boyunda durur.

## Varsayımlar [V]

- Oyundan çıkan, arkadaşlarından aldığı boyu geride bırakır: fazlası, normal boyunun altında kalanlara eksikleri oranında döner. Böylece kalanlar yüksek eşyalara yine yetişir ve kimse bununla normal boyunu aşamaz.
- Boy verip kısalmışken çıkan, aynı gün dönerse kaldığı boydan sürer; çıkıp girerek kimse uzayamaz.
- Aktarım saniyede 25 cm'dir; normal boydan uzun veren, boyu oranında hızlı verir (`TransferRules.rate`). Dev 5,80 m'den 1,85 m'ye 8,5 sn'de iner, sahip onu çoğu odada 7-11 sn'de görür.
- İki kişi birbirine aynı anda boy veremez, ama birkaç kişi aynı kişiye verebilir.
- Saklanan oyuncu boy alıp veremez.
- Boylar üsse dönünce (`LOBBY`) ve yola çıkınca (`TRAVEL`) sıfırlanır.

## Gürültü dengesi

`VOICE_NORMAL` 1, `VOICE_SHOUT` 9. Sayaç saniyede 1-5 kişide 2, 2, 3, 4 ve 6 iner (`METER_DECAY`): ekip yalnızca yürürse ya da durup konuşursa uyandırmaz, yürürken konuşursa uyandırır. Aralıksız sürerse kaç saniyede uyandırır:

| | 2 kişi | 3 kişi | 5 kişi |
|---|---|---|---|
| Hepsi yürüyüp konuşuyor | 62 | 42 | 33 |
| Hepsi koşuyor | 19 | 13 | 8 |
| Biri bağırıyor | 14 | 17 | 33 |
| Biri koşuyor | 62 | 167 | uyandırmaz |

- **Uzaklık:** süreler uyuyan sahipten 20 m ve ötesi içindir; yakında `Tuning.METER_FAR / uzaklık` kat hızlı dolar (en çok 8). Tek bağıran 10 m'de 6-8, 5 m'de 3, başucunda 1-2 sn.
- **Hafif uyku:** uyandırılıp yeniden uyuyan sahipte hepsi `Tuning.METER_LIGHT_SLEEP` kat (2, sonra 3) hızlanır. O zaman yalnızca yürümek de uyandırır: iki kişi 83, sonra 36 sn; beş kişi 50, sonra 17 sn.
- **Çömelen ve ayakta sessiz yürüyen** (`Gait.SNEAK`, aynı hız ve aynı gürültü; çömelen ayrıca daha yakından görülür): derin uykuda başucunda bile uyandırmaz. İki kişilik ekipte uykusu hafif sahibin başucunda 3 dakika, iki kez uyandırılmışsa 54 sn kalınabilir.
- **Dolu cep** (`JINGLE_PER_ITEM`): cepteki her ganimet yürüyenin ve koşanın adımına onda bir ekler; beş eşyayla koşmak bir buçuk kat gürültüdür. Çömelen, sessiz yürüyen, yüzen ve eldeki büyük eşya şıngırdamaz.

Sıradan bir ekibin gecesini oynatan benzetimde (kedi, engel ve üs geliştirmesi olmadan) ekip yeni bir şatoyu ilk denemede on geceden şu kadarında geçti: iki, üç ve dört kişi 5-6, beş kişi 4. Bu ayarlardan önce 7-8, 8, 6-7 ve 3'tü; iki kişi sahibi neredeyse hiç uyandırmıyordu. Ekip kasaya hiç gitmez; açan daha sık geçer. En zoru, yolları en uzun olan Buz Şatosu'dur. Gerçek oyuncularla denenmedi.
