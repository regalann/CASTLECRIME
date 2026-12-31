# animation/: karakter hareketleri

Hepsini görmek için `animation/demo/animation_demo.tscn` sahnesini aç (sağ/sol ok: bölüm, yukarı/aşağı ok: ortadaki hırsızın boyu, boşluk: durdur). Öteki şatoların canlıları: `creature_demo.tscn`.
Test: `tests/run.sh animation`

Hareketler dosyada kayıtlı animasyon değildir; her karede boydan ve hızdan hesaplanır. Basılı ayak dünyada sabit durur, gövde üstünden geçer. Yan giderken göğüs baktığı yerde kalır, kalça ve bacaklar yola döner (`HumanView.LEGS_TURN`); bacaklar çaprazlanmaz. Böylece 0,50 m'lik cüceden 7,25 m'lik deve her boyda ayak kaymaz: kısa oyuncu sık ve küçük, uzun oyuncu ağır ve geniş adım atar.

Eklemler insanınki kadar döner: diz ayak ucunun baktığı yöne bükülür, bilek yetmediğinde topuk kalkar, kollar gövdenin ve birbirinin içinden geçmez, bilek avucu ters çevirmez (sınırlar `HumanView` ve `HumanRig` başındadır). Birden ters yöne giden önce geri geri basar, kalçasını ayaklarının ayrıldığı bir adımda döndürür (`HumanView._legs_part`). Havadaki ayak öbürüne dolanmadan kendi yanından geçer (`Stepper.apart`), dizler yaklaşınca dışa açılır; döngü ayakların durduğu yere uydurulur, gövde çökmez (`Stepper._turn_back`). Çömelen kalçasını topuklarının gerisine indirir. Sessiz yürüyen (`Gait.SNEAK`) parmak ucuna kalkar ve omuzlarını kısar, boyu ve gözünün yüksekliği değişmez. Bunların hepsini `test_human_body.gd` korur.

## Cüceden deve

- Biçim `BodyStretch` içindedir: cücede baş, el ve ayak küçülür, devde irileşir ve kalınlaşır. Ayak açıklığı, basış ve avuç `BodyStretch.girth(boy)` ile büyür.
- Cüce saniyede en çok 9 kez basar (`StrideRules.MAX_FREQUENCY`); arada iki ayağı da havadadır. Dev yürürken saniyede bir adım bile atmaz, her basışta gövdesi çöker.
- Boy alıp verirken eller iki arkadaşın omuzları arasında buluşur. Arkadaşı çok kısaysa uzun olan diz çöküp eğilir. Kendi gözünden bakan eğilmez, kamerası yerinde kalır.
- Elde ve kucakta duran eşya, taşıyan kaç metre olursa olsun kendi ölçüsünde kalır; kemikler büyümez, yalnızca görüntü kalınlaşır.

## Takmak

| Sahne | Nereye | Ne yapmak gerekir |
|---|---|---|
| `thief_player.tscn` | Oyuncu sahnesi olarak `player/player.tscn` yerine | Hiçbir şey. İçinde `PlayerBody` ve `ThiefView` vardır; rengi ve şapkayı lobi sırasından alır. |
| `owner_view.tscn` | Şato sahibinin gövdesinin altına | Şatodaki sahip yatağını kendisi bulur; başka yatak için `bed`: yatak düğümü, başucu -Z. `belt`: anahtarının halkasının yeri, anahtar -Y yönüne sarkar |
| `cat_view.tscn` | Kedinin gövdesinin altına | `cat_id` |
| Öteki canlılar | Aşağıda | Gövdenin `state` alanı veya `set_state(sayı)` |

Sahibin kıyafeti ve kara kedi günün şatosundan (`Level.day`) kendiliğinden seçilir. Denemede `OwnerView.castle` ile elle verilebilir.

Gövdenin önü -Z, başlangıcı ayak altıdır. Yürüyüş ve koşu yalnızca gövdenin yer değişiminden çıkar; uzaktaki kopyada ve istemcide de çalışır, ağdan ek bir şey gitmez. Kamera oyuncu gövdesinin altındaysa birinci şahıs görünüme kendiliğinden geçilir: baş gizlenir, gölgesi kalır, aşağı bakınca gövde ve eller görünür.

## Kendiliğinden gelenler (EventBus)

`height_changed`, `height_flow_started/stopped`, `talking_changed`, `humming_changed`, `owner_state_changed`, `owner_sleep_changed` (uyandırılmış sahip tek gözü aralık uyur), `cat_state_changed`, `player_caught/freed`, `player_grabbed/released`, `player_stunned` (süre dolana kadar başı döner), `player_shoved` (itilen savrulur, iten kollarını uzatır; şakayı yapan ardından güler), `player_emoted` (aşağıda), `hide_held` (iki elini kapağa basıp yaslanır; `HideSpot.PUSHING` gelince her sarsılmada geri itilir, eller kapakla gider), `hide_entered/exited`, `hide_state_changed` (dolapta bekleyen kapağı aralayınca bakar, nefesini tutunca donar), `phase_changed`. Geç katılan için sahip ve kedi, başlangıç durumunu ebeveynin `state` alanından okur.

## Emote'lar

Adları, çarktaki sırası ve süreleri `emotes.gd` içinde, duruşları `emote_clips.gd` içindedir. `EventBus.player_emoted(kimlik, ad)` başlatır, boş ad bitirir. Kimin ne zaman yapabileceğine host karar verir (`gameplay/`), sesi `audio/` çalar.

- Tek elle yapılanlar yürürken ve koşarken de oynar. `Emotes.WHOLE_BODY` olanlar (twerk, tavuk) durarak yapılır; kamera gövdenin dışına çıkınca (`ThiefView.seen_from_outside`) oyuncu kendini başıyla görür.
- Sağ elinde küçük eşya tutan aynısını sol eliyle yapar: `<ad>_left`, klibin aynalanmışıdır. Büyük eşyayı kucaklayınca hareket biter.
- Yüze, dizlere ve öteki ele değen eller her boyda `ThiefView._place_emote` ile yerine konur. Kendi gözünden bakan, elini kameranın önünde görür (`SEEN` kanalı). Emote sürerken kendi gövdesi duvarlardan önce çizilir (`z_clip_scale`), duvara yapışıkken de eli görünür.
- Yeni emote: `Emotes.ALL`'a adını, `emote_clips.gd`'ye aynı adla işlevini ekle. Yazısı `ui/lang/` içinde `emote_<ad>`.

## Parmaklar

Hırsızın her elinde beş parmak, her parmakta iki kemik vardır (`finger_rig.gd`). Duruşta `FINGERS`, `LITTLE` ve `THUMB` kanallarıyla yazılır; hazır eller `HumanPose` içindedir: `LOOSE, FLAT, FAN, FIST, GRIP, POINT`. Klibe `.with(HumanPose.hand(HumanPose.FIST))` diye eklenir. `HumanPose.facing(parmakların yönü, avucun yönü)` elin yönünü bilekten bağımsız verir. Şato sahibinin eli tek parçadır, bu kanallar onu etkilemez.

## Oturma

`ThiefView.sit_on(seat)` hırsızı sandalyeye oturtur, `stand_up()` kaldırır; evre değişince kendiliğinden kalkar. seat oturma yerinin ortasıdır (yerden 0,45 m), +Z'si masaya bakar. Masanın ölçüleri `SeatPose` içindedir (`TABLE_TOP`, `TABLE_EDGE`, `TABLE_RADIUS`); masa modeli değişirse eller ve patiler oradan düzelir. Görüntü gövdenin nerede olduğuna bakmaz.

- `seated_eye()` oturanın gözünün dünyadaki yeridir; kamerayı oraya `PlayerRig.lean` ile çağıran getirir, saklanmadaki gibi.
- `hold_cards(sayı)` sol eline kâğıt yelpazesi verir (`card_fan.gd`). Ötekiler arkalarını ve sayısını görür, tutan kendi gözünde görmez.
- Duruş `seat_pose.gd` içindedir: kısanın ayakları sallanır, dev dizlerini iki yana açar, 0,90 m'den kısa olan sandalyede ayakta durur, en küçükler bir kitabın üstüne çıkar.
- Tek elle yapılan emote'lar otururken de oynar; twerk ve tavuk oynamaz.
- Boş sandalyenin misafiri `CardGuest.new(sandalye)`: çift sandalyede Miskin Kedi, tekte kaz, ekrandaki yüzlerle aynı. Düğüm sandalyenin yerdeki yerine konur, +Z'si masaya bakar. `hold_cards(sayı)`, `held()`, `reach_to(nokta)` (kedi patisiyle, kaz gagasıyla atar), `look_at_point(nokta)`; kaldırmak için silinir.

## Çağrılacaklar

| Kim | Çağrı |
|---|---|
| etkileşim | `ThiefView.hold_item(ölçü, büyük_mü, görünen_yer, tutuş)`: eşya eldeyken her karede; eşyanın duracağı yeri verir, çağrı kesilince kollar iner. Küçük eşya sağ elde, büyük eşya kucakta durur. `tutuş` bir `HandGrip`: saplı eşya yumruğun içinden geçer, ötekiler avucun üstünde durur ya da kenarından sıkışır; kendi gözünden yeri `HandGrip.seen` verir. `take_from(yeri, tutma_noktası)`: eşya alınınca bir kez; el uzanır, eşya el varana kadar yerinde görünür, sonra elle gelir. `reach_to(nokta)`: kapı, kol gibi şeylere sağ eliyle uzanır (0,55 sn, en uzak anı 0,27 sn). `let_go(&"put")` / `let_go(&"throw")`: koyar, fırlatır; elinden düşende çağrılmaz. `view_scale()`: kendi gözünden, eşyanın kameraya uzaklığı ve boyu bununla çarpılır ki cücenin eli yetişsin. `hide_in(HideSpot)`: saklanan gövde yerine konunca, her makinede; o yerin duruşuna geçer. Yatağın altında yüzüstü yatar, bakınırken yalnızca başı döner, şapkası gizlenir |
| yapay zekâ | `OwnerView`: `look_at_point`, `peek(tür)` (ilk saniye kulpu tutar, sonra açar), `catch_player(gövde)`, `struck()`, `slammed()`, `dazed(saniye)` (yere oturur, başı döner; süre dolduğunda ayaktadır, bu sırada gövdesi yerinde durmalı); `WAKE_TIME`, `LIE_DOWN_TIME`, `PEEK_TIME`. `CatView`: `look_at_point`, `pounce()`, `WAKE_TIME` |
| ses | `foot_down(ayak, konum)`: ayağın gerçekten yere değdiği an. Adım sesi bununla çalınırsa görüntüyle tam denk gelir. Gürültü sayacı buna bağlı değildir, `PlayerBody.stepped` ile sürer. |

## Öteki şatoların canlıları

Hepsi durumunu üstündeki gövdenin `state` (int) alanından her karede okur; alan yoksa `set_state()` çağrılır. `look_at_point(nokta)` hepsinde vardır. Sayılar 0'dan başlar.

| Sahne | Durumlar | Ek çağrı |
|---|---|---|
| `goose_view.tscn` | `CALM, ALERT, CHASING, FLEEING, EATING, PENNED` | `honk()`, `peck()`; eklemeden önce `captain = true` lideri getirir |
| `cuckoo_view.tscn` | `HIDDEN, WARNING, CALLING, HELD` | `cuckoo_clock` modelinin altına konur; kapağı, yayı ve sarkacı da o oynatır |
| `portrait_view.tscn` | `WATCHING, SUSPICIOUS, SHOUTING, COVERED` | `shout()`. Gövdenin altına konur, tabloyu kendisi getirir; `portrait_watcher` modelinin altına da konabilir |
| `ghost_view.tscn` | `ROAMING, APPROACHING, FROZEN, CARRYING, FLEEING` | `snatch()`; eşya `hand_socket` altına |
| `parrot_view.tscn` | `IDLE, LISTENING, REPEATING, EATING, COVERED` | Başlangıcı ayaklarının altıdır; `position` ile tüneğe konur |
| `penguin_view.tscn` | `CALM, FOLLOWING, CONFUSED, EATING` | `honk()` |
| `soldier_view.tscn` | `MARCHING, WATCHING, ALARM, UNWOUND` | `trumpet()`; borusu yalnızca öttürürken görünür |
| `mimic_view.tscn` | `HIDDEN, GIGGLING, BITING, OPENED` | `HIDDEN` iken gerçek sandıktan ayırt edilemez |
| `guest_view.tscn` | `STROLLING, GREETING, SCREAMING, FLEEING, FAINTED` | Sahibin modeli, şapkalı ve mumlu |
| `kitten_view.tscn` | `SLEEPING, FOLLOWING, DRINKING, HOMING` | Kedinin modeli, küçüğü |
| `dragon_view.tscn` | `BREATHING, SNORING, STIRRING, AWAKE` | `roar()`; uyanınca kendiliğinden bir kez kükrer (2,6 sn) |

## Hareket listesi

- **Hırsız:** durma, yürüme, koşma, sinsi yürüme, yana ve geri yürüme, olduğu yerde dönme, zıplama ve iniş, boy verme ve alma, uzama yaylanması, konuşma, mırıldanma, konuşana bakma, uzanma, bırakma, fırlatma, büyük eşya taşıma, irkilme, titreme, yakalanma, zindan, sevinme, üzülme, dört saklanma duruşu, dolap aralığından bakma, yüzme, rüzgâra yatma, tutulma, sersemleme, itme, itilme, gülme, arkadaşının kapağını tutma ve içeriden zorlama, sekiz emote (orta parmak, nanik, nah, alay alkışı, ezik, gel gel, twerk, tavuk), dört bekleme hareketi, göz kırpma.
- **Şato sahibi:** horlayarak uyku, uyanıp kalkma, fenerle arama, eğilip ve perde aralayıp bakma, birini görünce gösterme, kovalama, yakalama, eşya yiyince yere oturup sersemleme, esneyerek dönme, yatma.
- **Kedi:** kıvrılıp uyuma, kulak kabartma, sıçrayarak uyanma, yürüme, dörtnal, atılma, kaçma, tıslama, süt içme.

## Dosyalar

| Dosya | İçindeki |
|---|---|
| `human_view.gd` | İki ayaklıların ortak hareketi; `thief_view.gd` ve `owner_view.gd` ondan türer |
| `cat_view.gd` | Dört ayaklı |
| `human_clips.gd`, `cat_clips.gd` | Kısa hareketler, duruş anahtarları olarak. Yeni hareket: bir fonksiyon ekle, adıyla çağır |
| `emotes.gd`, `emote_clips.gd` | Emote'ların adları ve duruşları |
| `hand_grip.gd` | Sağ elin küçük eşyayı tutuşu: avuçta, yumrukta, dik, kenarından, parmak ucunda. Parmaklar sapın kalınlığına göre kapanır |
| `seat_pose.gd`, `card_fan.gd` | Kâğıt masasında oturma ve eldeki kâğıtlar |
| `stepper.gd`, `stride_rules.gd` | Ayakların yere basması, adım uzunluğu ve sıklığı |
| `pose_rig.gd`, `human_rig.gd`, `finger_rig.gd`, `quad_rig.gd` | Duruştan kemiklere |
| `castle_look.gd` | Şatoya göre model: sahip kıyafeti, kara kedi |
| `creatures/` | Öteki canlılar. `creature_view.gd` ortak bölüm; `bird_*` dört kuşun iskeleti, duruşu ve hareketleri |
| `body_motion.gd`, `spring.gd`, `clip_player.gd`, `face_parts.gd` | Gövdeyi izleme, yaylanma, hareket karıştırma, göz kapağı ve ağız |

Karakter başına yaklaşık 0,07 ms işlemci süresi (ekransız sunucuda ölçüldü).

## Yeni canlılar için iskelet standardı

Ortak: köken tabanın ortası, ön +Z, ölçek 1, kemiğin Y ekseni kemik boyunca, `Skeleton` altında tek ağ, köşe başına en çok 4 ağırlık. Göz tek parça elips, kafaya bağlı; kapağı kod ekler.

| Tür | Kemikler |
|---|---|
| İki ayaklı | `thief` ile aynı, T duruşu. Kurmalı askerde ayrıca `Key` (Chest'e bağlı) |
| Dört ayaklı | `cat` ile aynı. Ejderhada ayrıca `Neck1-4`, `Jaw`, `Tail1-6`, `LeftWing1-3` |
| Kuş | `Hips, Chest, Neck1-3, Head, Beak` (alt gaga), `LeftWing`, `LeftWingTip`, `Tail`, `LeftUpperLeg, LeftLowerLeg, LeftFoot`; kanatlar kapalı |
| Hayalet | `Hips, Chest, Head, Jaw, Trail1-3`, kollar `thief` gibi |
| Taklit sandık | `Lid`, `Tongue1-4` |
