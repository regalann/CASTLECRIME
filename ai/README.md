# ai/: kedi, şato sahibi ve öteki canlılar

Oyun sahnesine tek düğüm konur: `ai/creatures.tscn`. Adı ve yolu her makinede aynı olmalıdır. Yanında `Castles` (CastleLoader) varsa onu kendisi bulur; `castle_ready` gelince canlıları doğurur, soygun başlayınca uyandırır. Kararı yalnızca host verir.

| Dosya | İçindeki |
|---|---|
| `creatures.gd` | Doğurma, gürültüyü dağıtma, yemler, istemcilere yer ve hareket gönderme |
| `creature.gd` | Ortak gövde: yol bulma, zemine basma, görüş çizgisi. Yeni canlı bunu genişletir. |
| `cat.gd` (`CastleCat`), `castle_owner.gd` | Kedi ve şato sahibi |
| `obstacle_creature.gd` | Öteki canlıların ortak alanları: `obstacle_id`, `tag`, `state` |
| `flock.gd` | Birlikte karar verenlerin ortağı: `goose_flock.gd`, `penguin_flock.gd`, `soldier_squad.gd`; üyeleri `goose.gd`, `penguin.gd`, `toy_soldier.gd` |
| `portrait.gd`, `ghost.gd`, `parrot.gd`, `mimic.gd`, `dragon.gd` | Tek başına duranlar |
| `guest.gd`, `kitten_litter.gd` (üyeleri `kitten.gd`) | Yalnızca bazı gecelerde gelenler: sahibin misafiri ve kedinin yavruları (`core/night_rules.gd`) |
| `pace_watch.gd` | Oyuncuların hızı; koşanı host'ta yerinden anlar |
| `creature_ear.gd` | Duyduklarını biriktiren kulak |
| `thief_watch.gd` | Kim ortada, kim saklı, kim zindanda |
| `creature_tuning.gd` | Davranış sayıları [V]. Ortak olanlar `core/tuning.gd` içindedir. |
| `demo/ai_demo.tscn` | Denemek için (F6): üç hırsız, yemler, saklanma, bağırma. Başka gün: `godot --path . res://ai/demo/ai_demo.tscn -- --day=2` |

Test: `tests/run.sh ai/`

## Kedi

- Yanındaki adımı ve konuşmayı biriktirir. Tek yürüyen geçer; beş yürüyen, bir koşan veya bir iki saniye konuşan uyandırır.
- En yakın hırsızı kovalar: yürüyeni yakalar, koşan kurtulur. Yakalayınca elindekini düşürtür ve miyavlar (gürültü 14). 22 saniyede yorulur, yatağına döner.
- 2,20 m ve üstü, ayakta duran biri 4 m'ye girince uyurken bile kaçar, 20 saniye saklanır, döner. Çömelen uzun onu korkutmaz.
- 6 m yakınına konan süte gider, 45 saniye hiçbir şeye aldırmaz. Uzağa konan süt yerde bekler.

## Şato sahibi

- Sayaç dolunca uyanır, 4 saniyede kalkar (kalkarken kimseyi görmez) ve onu uyandıran sesin yerine gider. Kapısının önündekini 4, uzak odadakini 8-15 saniyede bulur; saklanma zamanı budur.
- **Uyurken üstüne eşya atılınca** homurdanır, yarım saniye sonra uyanır ve eşyanın atıldığı yere gider. Gövdesi (`LAYER_CREATURE`) yalnızca atılan eşyayı durdurur, oyuncular içinden geçer.
- **Uyanıkken kafasına eşya yiyince** 10 saniye yerde oturur: görmez, duymaz, kimseyi tutamaz. Kovaladığını ve açmak üzere olduğu dolabı bırakır; kalkınca eşyayı son atanın yerine koşar. Yerdeyken ve kalktıktan sonraki 6 saniyede gelen eşya onu yeniden sersemletmez. Yatağından kalktığı 4 saniyede de sersemlemez, yalnızca nereye gideceğini öğrenir.
- **Her sersemleyişten sonra** (dolap kapağı da sayılır) yürüyüşü ve koşusu %10 hızlanır, en çok beş kez. Yatağına dönüp uyuyunca yatışır.
- 90 saniye oda oda arar; yolda duyduğu sese sapar. Fısıltıyı ve çömelerek yürümeyi ancak dibinde duyar.
- 2,70'i 16 m'den, 1,85'i 12 m'den, 1,00'i ve çömelen 1,85'i 9 m'den görür. Uzaktakini fark etmesi bir saniye sürer.
- **Kovalarken** hırsızdan yalnızca biraz hızlıdır. Yeni gördüğünü önce 0,8 saniye gösterir, 3,2 m/sn ile başlar, 4 saniyede hızlanır: kovaladığının koşusundan (boyu ve yükü hesaba katılır) 0,5 m/sn hızlı, en çok 6 m/sn. Düz koşuda herkese yavaş yavaş yetişir; uzun ve yüklü olan o sürede daha az yol alır, 1,30 m'den kısa olan ondan hızlı koşar. Köşe dönen, saklanan ve arkadaşı eşya atan kurtulur.
- On şatoda, saklanmadan ve yardım almadan koşan normal boylu hırsızla ölçüldü: üçte biri gözden kaybolup kurtulur, yakalananlar görüldükten 5-12 saniye sonra yakalanır. Sahip bir kez sersemletildiyse 4,5-7,5, beş kez sersemletildiyse 3-4 saniye sonra.
- **Cüce ve dev (boy sınırı yok):** devin başı kapının üstünde kalsa da bacaklarından görür; yüksek odadaki devi uyandıktan 5-17 saniye sonra görür, 7-21 saniyede tutar. Daha fazla yaklaşamadığı hırsıza eğilip 1,6 m uzanır. Yürüyemediği ama gördüğü köşedekine (yatağın duvar tarafı, sandıkların arası) 1,2 saniye bakıp 3,5 m'ye kadar uzanır; on şatoda bundan uzak köşe yok (`test_dwarf_and_giant.gd` tarar). Görmediği cüceyi kaybeder, başında beklemez.
- **Saklanıp nefesini tutan bulunmaz.** Bulunma yolları: girerken görülmek, içeride konuşmak, sahip 2,6 m'deyken nefes almak (sakin 2,8, soluk soluğa 1,2 saniyede), kapağı aralamak (8 m'den, önündeyken), perde (ayakları 3,5 m'den görünür), kovalanırken onu kaybettiği yerin 2,5 m yakınındaki dolaba girmek.
- **Bildiği dolabın** önüne gelince kulpu tutar (`hide_spot_checked`: `HANDLE`), 1 saniye sonra açar (`OPENED`), içeridekini çıkarır. O bir saniyede kapağı yüzüne yerse (`hide_slammed`) 1,4 m geri sendeler, 2,4 saniye sersemler, kaçanın ilk 0,8 saniyede gittiği yere koşar. Her çarpılışta kulpu daha kısa tutar (0,7, sonra 0,45 saniye).
- Boş dolaplara da eğilip bakar. Dolu ama şüphelenmediği dolabı açmaz.
- Süre bitince yatağına yürür. Yatınca `owner_state_changed(SLEEPING)` yayar, sayacı `rules/` sıfırlar. Dönerken gördüğünü yine kovalar.
- **Gezinti:** saatini `NightRules.strolls` verir (ilk üç şatoda bir, sonra iki kez; gece sayısı 0 ise hiç). 4 saniyede kalkar, yatağından 6-60 m uzaktaki bir yere ve ona en yakın iki yere uğrar, on şatoda 37-81 saniyede yatağına döner. O sırada `RETURNING` durumundadır, dolaplara bakmaz. Gördüğünü kovalar, belirgin sese (`OWNER_HEAR_SURE`) ya da eşyanın geldiği yere gider, sayaç dolarsa olduğu yerden aramaya başlar; hafif sese ve engellerin sesine yalnızca bakar. O an ayaktaysa o gezinti atlanır.
- **Uykusu kaçınca** (`owner_sleepless`, üçüncü uyandırış) arama süresi bitmez.

## Gecenin sürprizi (her şatoda)

Hangi gecede ne olacağı `Level.night_seed`den çıkar (`core/night_rules.gd`); sayı 0 ise kimse gelmez.

- **Işıklar kesilince** (`power_changed`) sahip ve misafir %55 uzağı görür, en az 4 m: fenerin ve mumun aydınlattığı yer. Tablolar kördür. Kulaklar aynıdır.
- **Misafir** girişten en uzak odadan başlar, mumuyla oda oda gezer, kimseyi yakalamaz. 8 m'den ve 0,8 saniyede fark eder; saklananı görmez. 1,35 m ve altına el sallar, bağırmaz. Daha uzununu görünce çığlık atar (30, sayacın üçte biri; uyuyan sahibe 6 m yakınsa tek başına uyandırır; uyanık sahip oraya gelir), kaçar, 12 saniye siner. 2,20 m ve üstünü görünce veya kafasına eşya yiyince sessizce bayılır, 10 saniye yatar.
- **Yavrular** annelerinin yanında uyur, ondan önce uyanırlar (0,6). En yakın hırsızın peşine takılıp 3 saniyede bir miyavlarlar; her miyav sayacın üç saniyelik inişini karşılar. Saklanan, 14 m uzaklaşan veya koşan onlardan kurtulur; annelerinin yanına getirilince 25 saniye uyurlar. Süt onları 30 saniye oyalar, 2,20 m ve üstünden kaçarlar.

## Kazlar (2. şato)

- Beş kaz avluda elebaşının arkasında gezer. Yürüyene karışmazlar.
- Avluda koşana 0,2 saniyede başlarını kaldırır, 0,8 saniyede peşine takılırlar. Her kaz saniyede bir bağırır; koşmayı sürdüren sayacı beş kişide 29, iki kişide 16 saniyede doldurur. 3 saniye koşmayınca, saklanınca veya avludan çıkınca yatışırlar.
- 1,40 m ve altından kaçarlar ve onu kovalamazlar. Arkalarından yürüyen kısa oyuncu onları kümese sokar; sürgü kapanınca içeridekiler kilitli kalır, kapanmazsa 12 saniye sonra çıkarlar.
- 14 m yakına, avluya veya kümese konan mısırı 30 saniye yerler, o sırada kimseye aldırmazlar.

## Tablo ve hayalet (4. şato)

- **Tablo** alanındaki hırsızın gözü 1,50-2,00 m arasındaysa 0,8 saniyede bağırır (12), görmeyi sürdürürse yaklaşık 3 saniyede bir yineler. Çömelen, 1,60'tan kısa ve 2,10'dan uzun olan görünmez. Örtülünce kördür.
- **Hayalet** yalnızca üstünde eşya olana yaklaşır (2,4 m/sn; yürüyen uzaklaşır). 14 m içinden yüzü ona dönük biri varken donar. Dokununca elindekini kapar, 2,5 saniye bakışa aldırmadan kaçar, eşyayı başka odaya bırakır; bu sırada 1,5 saniye bakılırsa orada bırakır. Sonra 20 saniye kimseye yaklaşmaz. Avizesi yanan odaya girmez, içindeyse kaçar.

## Papağan (6. ve 9. şato)

Yakınındaki konuşmayı 6 saniye sonra bağırarak yineler (12). Fısıltıyı ve uzaktakini duymaz. Örtü susturur; 3 m yakına konan bisküviyi 40 saniye yer. Sözü `voice/voice_echo.gd` çalar.

## Penguenler (7. şato)

Kapının önünde durur ve gövdeleriyle yolu kapatırlar. 9 m yakındaki en uzun oyuncunun peşine tek sıra takılırlar; her adımları gürültüdür. En uzun iki kişinin boy farkı 10 cm'den azsa şaşırıp dururlar. Balığı 30 saniye yerler. Annesiz kalınca avluda gezip ara ara kapıya dönerler. Yürürken içlerinden geçilir.

## Kurmalı askerler (8. şato)

Dört asker müzikle yürür. Müzik susunca 0,3 saniye pay verir, sonra durduğu yerden 20 cm kayanı 16 m'den görüp boru öttürürler (25; oyuncu başına sessizlikte bir kez). Arkadan yaklaşan anahtarlarını çekerse o gün bir daha kıpırdamazlar.

## Taklit sandık (9. şato)

5 m içinde konuşulunca kıkırdar. 95 cm'ye gireni ısırıp tutar (20), 15 saniyede bırakır. Yanına 1,5 m'ye düşen eşyayı da ısırır. Isırdıktan sonra 25 saniye ağzı açık ve zararsızdır.

## Ejderha (10. şato)

Horlarken duymaz. Nefes alırken salondaki sesleri biriktirir: önce tek gözünü açar, sonra uyanır. Uyanınca salondakiler elindekini düşürür, kükremesi sayacı doldurup sahibi kaldırır. 8 m içinde biri ince (1,35 ve altı) biri kalın (2,35 ve üstü) 5 saniye ninni söylerse 20 saniye hiçbir şey duymaz; ince ve kalın ses tek başına da uyandırmaz.

## Öteki masalarla anlaşma

| Yön | Sinyal |
|---|---|
| Dinleriz | `castle_ready`, `phase_changed`, `heist_time_changed` (gezinti saati), `owner_sleepless`, `noise_made`, `noise_meter_changed` (dolunca uyanır), `noise_mask_changed` (açıkken sağırdırlar), `hide_entered`/`hide_exited` (`spot_id`, `LevelMarker` HIDE kimliğidir), `hide_state_changed` (nefesini tutuyor mu, kapağı aralık mı), `hide_slammed`, `player_freed`, `player_rejoined` |
| `owner_struck(peer_id, from)` | `interact/` yayar: atılan eşya sahibe çarptı. `from`, atıldığı yerdir. |
| `bait_placed(id, kind, konum)` | `interact/` yayar. Kedi `&"milk"`, kazlar `&"corn"`, papağan `&"biscuit"`, penguenler `&"fish"` ile ilgilenir. Biri geri alınırsa `item_picked_up` yeter. |
| `switch_changed(hazard_id, tag, on, switch_id)` | `interact/` yayar: `geese` için `on` sürgü kapalı, `portrait` ve `parrot` için örtülü, `ghost` için avize yanık (oda, `switch_id` noktasının `settings.room` alanı). |
| `key_pulled(obstacle_id, member_id)` | `interact/` yayar: askerin anahtarı çekildi. Çekilebilir mi: `ToySoldier.can_pull_key(oyuncunun yeri)`. |
| `item_snatched`, `snatch_ended` | Biz yayarız (hayalet). Eşyayı `interact/` taşır. |
| `player_grabbed(peer_id, obstacle_id)` | Biz yayarız (taklit sandık). Tutulan, `player_released` gelene kadar yürüyemez. Süre dolunca, tutulan yakalanınca ve soygun bitince bizden, arkadaşı kurtarınca `interact/`'tan gelir. |
| `castle_cycle_changed` | `rules/` yayar: `soldiers` açıkken müzik susmuştur, `dragon` açıkken horlar. Uyanan ejderha `castle_cycle_hold_requested` ile horlamayı durdurur. |
| `bait_finished(id)` | Biz yayarız; kabı `interact/` boşaltır. |
| `drop_forced(peer_id)` | Biz yayarız; elindekini `interact/` düşürür. |
| `hide_spot_checked(spot_id, state)` | Biz yayarız: sahip kapağı tuttu, açtı, bıraktı. Kapağı `interact/` oynatır. |
| `player_caught(peer_id)` | Biz yayarız; saklandığı yerden çıkarmak ve zindana taşımak `interact/` işidir. |
| `owner_dazed(seconds)` | Biz yayarız, her makinede yerel: sahip sersemledi, bu kadar saniye öyle kalacak (eşyada 10, kapakta 2,4). Eşya çarpıp sersemletmezse yayılmaz, yalnızca `owner/bonk` çalar. |
| `noise_made(..., OBSTACLE, 0)` | Biz yayarız: canlıların bağırışı ve penguenlerin adımı. |
| `cat_state_changed`, `owner_state_changed`, `obstacle_state_changed` | Değiştiği anda. Şato kurulunca başlangıç durumu da yayılır, soygun sürerken katılan istemcide son bilinen durum. |

- **Gruplar:** hepsi `creatures`, kediler ayrıca `cats`, sahip `castle_owner`, ötekiler `obstacles` (sürünün üyeleri aynı `obstacle_id` ve `state` değerini taşır). `state` alanı her makinede doğrudur.
- **Görüntü:** `animation/<ad>_view.tscn` (`cat`, `owner`, `goose`, `portrait`, `ghost`, `parrot`, `penguin`, `soldier`, `mimic`, `dragon`) varsa kendiliğinden eklenir, yoksa düz model. `look_at_point`, `pounce`, `peek`, `catch_player`, `struck`, `dazed(seconds)`, `slammed`, `honk`, `peck`, `shout`, `snatch`, `trumpet`, `roar` çağrıları her makinede oynar.
- **Kapılar:** canlılar gezinme ağıyla yürür, hiçbir gövdeye çarpmaz; yalnızca sahibin atılan eşyayı durduran bir gövdesi vardır. Kapalı kanat katman 8'de ise görüşü keser.
- **Ağ:** yerler 4. kanaldan saniyede 20 kez, yalnızca şatosunu kurmuş istemcilere gider. İki süreçli deneme: `tests/test_two_machines.gd`.

## Durumların anlamı

| Kedi | |
|---|---|
| `SLEEPING` | Yatağında uyur |
| `STIRRING` | Yatağında kulak kabartır ya da uykulu uykulu yatağına yürür (hızından ayrılır) |
| `CHASING` | 0,7 sn gerinir, sonra koşar. Yakalayınca 4 sn oturur; `pounce` o an çağrılır. |
| `SCARED` | Önce kaçar, varınca 20 sn büzülür |
| `DRINKING` | Süte yürümeye başlayınca başlar; içme, durunca |

| Sahip | |
|---|---|
| `SLEEPING` | Yatağında uyur |
| `SEARCHING` | 4 sn kalkar, sonra arar. Saklanma yerine bakarken `peek`, yakalayınca `catch_player` çağrılır. Sersemken de bu durumdadır. |
| `CHASING` | Hırsızı gösterir, sonra koşar |
| `RETURNING` | Yatağına yürür ya da kendiliğinden kalkmış geziniyordur (`SLEEPING`'den gelmişse) |

| Kazlar (`geese`) | |
|---|---|
| 0 `GUARD` | Gezer, otlar |
| 1 `ALERT` | Durup koşana bakar |
| 2 `CHASING` | Kovalar; saniyede bir `honk`, dibindeyse `peck` |
| 3 `HERDED` | Kısa oyuncudan kaçar |
| 4 `EATING` | Mısıra gider ve yer |
| 5 `PENNED` | Hepsi kümeste kilitli |

Ötekiler, `obstacle_state_changed` ile aynı sayılar:

| `tag` | 0 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| `portrait` | bakınır | şüphelendi | bağırıyor | örtülü | |
| `ghost` | geziyor | yaklaşıyor | donuk | eşya götürüyor | ışıktan kaçıyor |
| `parrot` | sakin | ezberledi, bekliyor | bağırıyor | yiyor | örtülü |
| `penguins` | sakin | peşinde | şaşkın | yiyor | |
| `soldiers` | yürüyor | duruyor, bakıyor | yakaladı | kurması bitti | |
| `mimic` | gizli | kıkırdıyor | ısırdı, tutuyor | ağzı açık | |
| `dragon` | nefes alıyor | horluyor | tek gözü açık | uyanık | |

Kurması biten asker yalnızca kendisi için, `ToySoldier.member_id` (1000 ve üstü) kimliğiyle 3 yayar.

## Yeni canlı eklemek

`Creature`'ı genişlet; `setup` içinde görüntüyü ekle, `think(delta)` içinde karar ver, `on_noise` ile dinle. `travel`, `face`, `clear_line`, `path_length` hazırdır. Kedi ve sahip dışındakiler `ObstacleCreature`'dır. Ardından `Creatures.setup` içinde kendi etiketli noktasından (`marked`) doğur.
