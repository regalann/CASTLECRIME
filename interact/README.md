# interact/: eşya, envanter, saklanma, kapı, zindan

Deneme: `interact/demo/interact_demo.tscn` (E al, sol tık fırlat, sütü koy ya da boş elle it, G yavaşça bırak, 1-5 cep, sağ tık boy ver, Tab öbür hırsız, K kedi çarptı, Y sahip yakaladı). Başka şato: `-- --day=5`.
Test: `tests/run.sh interact/`

## Oyun sahnesine takmak

`gameplay/main/world.tscn` içindeki `Interaction` düğümüdür (betiği `interact/interaction.gd`). Yolu her makinede aynı olmalıdır. Başka bağlantı gerekmez: şatoyu ve üssü `castle_ready` ile kurar, soygunda ve üste çalışır, yerel oyuncuyu gövdesindeki `PlayerRig`'den, eşya ve saklanma noktalarını `LevelMarker` gruplarından bulur.

## Kurallar

- **Uzanma yerden ölçülür.** Oyuncu şatonun zeminine basmalı. Zıplamak, arkadaşının ya da bir eşyanın üstüne çıkmak uzanmayı artırmaz; yüksek eşya için boy istemek gerekir.
- **Raflar kişi sayısına göre yükselir.** `castle_heights_changed` gelince hiç dokunulmamış eşya ve araçlar noktalarına oturur; alınmış, bırakılmış ya da arabadaki eşya yerinde kalır.
- **Dev (7,25 m'ye kadar)** yerdeki eşyayı ve alçak rafı alır: göz hedeften uzaklaştıkça nişan payı büyür. G ile bıraktığı eşya ayağının dibine usulca konur ve kırılmaz; elinden düşen ya da fırlattığı kırılgan eşya o yükseklikten kırılır.
- **Cüce (0,50 m)** kapıları ve zindanı açar, her saklanma yerine girer; uzanması 0,85 m'dir.
- **Envanter:** 5 cep, bir de eller. Rakam tuşu cebi, tekerlek sıradakini seçer; tekerlek boş cebi atlamaz. Büyük eşya iki eli de doldurur, ağırlığı kadar yavaşlatır; elindeyken başka bir şey alınmaz, yüzmeye başlayınca düşer.
- **Bırakmak ve fırlatmak:** G sessizce önüne koyar. Sol tık fırlatır: ses çıkarır, kırılgan eşyanın değerini yarıya indirir (en az beşte biri kalır). Arabanın alanına düşen eşya sayılır, üstündekiler orada E ile yüklenir. Şato sahibine çarpan eşya onu uyandırır, uyanıksa sersemletir; bırakılan ya da elden düşen eşya bunu yapmaz.
- **Kaybolan eşya:** Kimsenin uzanamayacağı yerde (çatı, yüksek çıkıntı, dolabın arkası) on saniye duran ya da şatonun dışına düşen eşya, onu son tutanın durduğu yere (merdivendeyse yakın ucuna) döner; oradan da kaybolursa ilk yerine. "Kimse" o gecenin ekibidir: tek kişi dolabın tepesine yetişemez, iki kişi yetişir ve eşya orada kalır. Kararı `LeftBehind` verir.
- **Şakalar (`pranks.gd`):** atılan eşya arkadaşa çarparsa onu ağırlığına göre 1,7-3 saniye sersemletir ve elindekini düşürtür. En az hız 1 kiloda 2, 12 kiloda 1 m/sn'dir; dibindekine atılan, elden çıkarken değdiği için hep çarpmış sayılır; ayılan 3 saniye yeniden sersemlemez. Eli boşken sol tık, 1,5 m içinde bakılan arkadaşı iter: hız iki boyun oranıyla artar, iten 1,8 kat uzunsa itilen 1,2 saniye sersemler de. Saklanan ne itilir ne sersemler. Sersemleyenin isteklerini host da geri çevirir. Havadaki eşyayı E ile yakalayan sersemlemez.
- **Kapağı tutmak:** içinde biri olan dolabın ya da sandığın önünde E basılı tutulursa kapak örtük kalır (bir kişi yeter). İçerideki E'yi basılı tutup zorlar; süre `LID_TIME` çarpı tutanın boyu bölü içeridekinin boyudur. Dolarsa kapak tutanı savurur ve sersemletir. Tutan, içerideki zorlarken bırakır, uzaklaşır ya da sersemlerse içerideki dışarı kapaklanır. Sahip kapağı tutunca (`HANDLE`) arkadaşın tuttuğu biter, içerideki yine çarpabilir.
- **Günü bitirmek:** hedef dolunca arabanın şoför kapısında (sürücünün solu) E 1,5 saniye basılı tutulur; host olmayan da bitirebilir. Hedef dolunca kapının önündeki lamba yanar, dolmadıysa kapı nedenini söyler. Kapıya ganimetle gelen önce onu yükler.
- **Süt:** sol tık önüne koyar. Konan süt geri alınmaz.
- **Saklanma:** bir yere bir kişi. Boyu sığmayan giremez. Büyük eşya dışarıda kalır. Perdenin altından ayakkabılar görünür, dolabın panjurundan içerideki görünür, yatağın altındaki yüzüstü yatıp başını çıkarır.
  - **Boşluk** nefesini tutar (`BREATH_HOLD`, 12 sn). Tutmayanı dibindeki uyanık sahip duyar; ciğeri biten soluğunu tutamaz, sesi gürültü sayılır (`GASP_LOUDNESS`).
  - **W** dolabın ve sandığın kapağını aralar: göz öne gelir, sahip de içeriyi görür.
  - **E** çıkarır. Sahip kapağı tuttuysa onu yüzüne çarpar (yatakta ve perdede üstüne atlar), açtıysa geçtir; uzaktaki oyuncuya `SLAM_LATE` kadar pay verilir.
- **Zindan:** yakalananın bütün eşyaları olduğu yere düşer. Tutsaklar hücrenin içinde, birbirine ve duvara değmeyen yerlere konur. Kapıyı dışarıdan bir arkadaşı 1,5 saniye basılı tutarak açar. Oyundan çıkıp girmek kurtarmaz.
- **Yüksek kollar** 2,55 m'dedir, 2,20 m boy yetişir. Kümesin sürgüsü çekilince avluya bakan kapısı kapanır; o kapı elle oynatılmaz ve açık başlar.
- **Guguklu saat:** önüne biri girince kapağı 1,5 saniye titrer, sonra kuş öter (gürültü 15). Uzun biri E'yi basılı tuttukça ötmez. İçeride bekleyen için yeniden ötmez, çıkıp girene öter.
- **Mısır, balık, bisküvi** süt gibi önüne konur.
- **Avize kolu** 60 saniye, **havalandırma kolu** 30 saniye çalışır, sonra kendiliğinden geri döner. **Müzik kolu** tutuldukça sürer.
- **Örtü** tabloya ya da papağan kafesine asılınca envanterden çıkar, geri alınabilir.
- **Sesli kapı** kalın ya da ince sesle konuşulunca açılır ve açık kalır. Ses tanıma yoktur: konuşanın boyuna bakılır, mırıldanmak da sayılır.
- **Vitrin** ince sesle sessizce çatlar. Eşya fırlatmak da kırar, ama çok ses çıkarır ve içindekilerin değeri yarıya iner.
- **Sahibin kasası:** anahtarı (`owner_key.gd`) sahibin üstündedir: uyurken yanında yatar, gezerken belinde sallanır. E 2 saniye basılı tutularak çalınır (`STEAL_TIME`) ve şıngırdar: yatağın yanında yüksek sesle (`STEAL_NOISE`), sahip ayaktayken hafifçe (`STEAL_NOISE_AFOOT`), o zaman yalnızca omzunun üstünden bakar; kovalayan sahipten alınmaz, sersemletilenden alınır. Alındıktan sonra öteki küçük eşyalar gibidir: cebe girer, düşer, elden ele geçer. Kasa (`wall_safe.gd`) en yüksek eşyalar kadar boy ister; anahtar içinde kalır, kapak gıcırdayarak açılır (`SAFE_NOISE`) ve bir daha kapanmaz. İçindeki 18 kiloluk külçe yığını büyük eşyadır, kapak açılana kadar ne görünür ne alınır.
- **Boy ölçer kapı** önünde duran herkesin boyu tam ölçüdeyse açılır, geçince kapanır. Anahtar kilidi kalıcı açar ve harcanmaz.
- **Kilitli kapılar** içeriden elle açılır. Sahip geçerken de açılır; arkasından süzülmek serbesttir.
- **Yer sisi:** başı sisin altında kalan 3 saniyede bir öksürür. Islak bez hangi cepte olursa olsun korur.
- **Taklit sandığın tuttuğu arkadaş** E basılı tutularak çekilir; 2,20 m ve üstü daha çabuk çeker.
- **Kapılar** kapalı başlar. Kapalı kapı oyuncuyu, eşyayı ve görüşü keser; kediye ve sahibe kendiliğinden açılır.

- **Üs** (docs/us.md): her şey E ile, boy koşulu olmadan kullanılır; bakılan şey 4 cm kalkar, değişen yaylanır.
  - **Harita masası:** on maketten biri gecenin şatosu olur, seçilenin yanında bayrak durur. Kapısı özel eşya isteyen şato, eksik olanı ve nerede bulunacağını yazar (`BLOCK_NEEDS_<ETİKET>`).
  - **Tezgâh:** geliştirme E bir saniye basılı tutularak alınır. Önündeki çivilerden altın olanlar alınan basamaklardır.
  - **Alet rafı:** her basışta geceye bir alet alınır. Alınan, kamyonetin şoför yanındaki rafta belirir; orada E geri koyar, parası döner.
  - **Şoför kapısı** ekibi yola çıkarır (E 1,5 saniye basılı).
  - **Kâğıt masası:** E oturtur ve kaldırır, kalkan oturmadan önce durduğu yere döner. Oturan itilmez, başka bir şeye uzanmaz. Misafir hayvan yerini oyuncuya bırakır.
  - **Dart:** çizginin arkasında E üç ok verir, sol tık atar. Ok nişan noktasının gösterdiği yöne gider, düşer; el boya göre titrer. Üç ok bitince el kara tahtaya geçer ve sıra boşalır. Uzaklaşan, oturan, odadan çıkan ya da 45 saniye atmayan sırayı bırakır, yarım eli sayılmaz. Önüne geçen arkadaş sersemler.
- **Üsten getirilen aletler** şatoda aynı rafta durur, cüce de yetişir. Alet işe yarayınca ertesi geceye kalmaz: yem yere konunca, örtü asılınca, ıslak bez taşıyanını siste ilk kez koruyunca. Örtü ve bez o gece kullanılmaya devam eder. Unutulan ya da düşürülen alet harcanmış sayılmaz.
- **Özel eşyalar** (`HideoutCatalog.TREASURES`, `level_treasure` grubundaki noktalar) küçük eşya gibi cebe girer, değeri 0'dır. Arabaya konunca `item_secured` değil `hideout_treasure_secured` yayılır. Üste zaten olan o şatoda görünmez.
- **Taşıma kayışı** büyük eşyanın yavaşlatmasını azaltır (`InteractRules.felt_mass`).

Bu listedeki her sayı ve "bir yere bir kişi", "kapalı başlar" gibi seçimler varsayımdır [V]; sayılar `interact_tuning.gd` içinde.

## Dosyalar

| Dosya | İçindeki |
|---|---|
| `interaction.gd` | Tek giriş düğümü: kurulum, istemci istekleri, durumların taşınması |
| `interactor.gd` | Yerel oyuncunun nişanı, ipucu ve tuşları |
| `interactable.gd`, `interact_offer.gd` | E ile kullanılan şeylerin temeli ve önerisi. İpucu ile host kararı aynı hesaptır |
| `interact_rules.gd` | Uzanma, nişan, yere bırakma, kırılma hesapları |
| `item_world.gd`, `game_item.gd`, `item_handle.gd`, `van_load.gd` | Eşyalar, envanter, araba |
| `van_door.gd` | Şoför kapısı: günü bitirmek, üste yola çıkmak |
| `stations.gd` | Üssün duraklarını dizer, kasayı dinler; götürülen aletleri şatoda kamyonetin rafına koyar |
| `card_seats.gd`, `seat_piece.gd` | Kâğıt masasının sandalyeleri; kimin oturduğunu `CardTable.view.seats` söyler |
| `darts.gd`, `dart_board.gd` | Dart: sıra, atış, puan (`DartFace.score`). Okun yolu `DartFlight`'tandır; saplanınca `stuck(yer, puan)` yayılır |
| `hat_piece.gd` | Şapka askısı: E ile takılır, askı eksilmez. Seçimi `Net.players[...].hat` tutar (`hat_requested`) |
| `score_board.gd` | Oyun köşesinin kara tahtası (`scores` durağı): dartın en iyi elleri, kâğıtta kazanılan eller |
| `station_piece.gd`, `map_piece.gd`, `bench_piece.gd`, `rack_piece.gd`, `packed_piece.gd` | Durakların üstündekiler: maket, geliştirme, raftaki örnek, kamyonetteki alet |
| `pranks.gd` | Arkadaşı eşyayla sersemletmek, boş elle itmek; tutulan kapağın sonu |
| `item_catalog.gd` | Etiketten model ve ağırlık. `assets/loot/<etiket>.glb` varsa satır gerekmez |
| `hiding.gd`, `hide_spot.gd`, `breath.gd` | Saklanma: kim nerede ve gözü; yerin ölçüleri, kapakları ve durumu; nefes hesabı |
| `door.gd`, `cell_door.gd`, `jail.gd` | Kapılar ve zindan |
| `obstacles.gd` | Kolları, saatleri ve gıcırdayan zemini seviye noktalarından kurar |
| `high_switch.gd`, `coop_latch.gd`, `cover.gd` | Yüksek kol ve türleri |
| `item_grips.gd` | Hangi eşya neresinden tutulur. Saplı bir model yeniden çizilince buradaki yer ve yarıçap da yenilenir; `test_hands` ikisini karşılaştırır |
| `held_switch.gd`, `cuckoo.gd`, `music_crank.gd` | Basılı tutuldukça çalışan kollar |
| `timed_switch.gd`, `chandelier_switch.gd`, `vent_lever.gd` | Süreli kollar |
| `locked_door.gd`, `voice_door.gd`, `height_gate.gd` | Elle açılmayan kapılar |
| `owner_key.gd`, `wall_safe.gd` | Sahibin belindeki anahtar ve duvardaki kasası |
| `voice_lock.gd`, `glass_case.gd`, `fog_cough.gd` | Ses kilidi, vitrin, sis |
| `rescue.gd`, `key_puller.gd` | Tutulan arkadaşı çekmek, askerin anahtarını çekmek |

Yeni bir şey eklemek (kol, kapak, vitrin): `Interactable`'ı genişlet, `offer()` ve `perform()` yaz, `Interaction.add_thing()` ile kaydet. Basılı tutuldukça süren şeylerde öneriye `sustained` yaz, bırakınca `release()` gelir. Durumunu `set_state()` ile değiştirirsen her makineye ve sonradan katılana kendiliğinden gider.

## Diğer masalarla anlaşma

| Sinyal | |
|---|---|
| `interact_target_changed`, `interact_progress_changed`, `inventory_changed`, `item_broken` | Her makinede yerel yayılır, ağ taşımaz. Anahtarlar `interact_offer.gd` içinde; konular `ITEM_<ETİKET>`, `HIDE_<ETİKET>`, `CASTLE_<ŞATO>`, `UPGRADE_<AD>`, `DOOR`, `CELL_DOOR`, `VAN`, `VAN_DOOR`. |
| `phase_advance_requested` | Şoför kapısından gün bitirilince host'ta bir kez yayılır; hedefi `loot_total_changed` söyler. |
| `hideout_changed(state)` | `rules/` yayar, her makineye gider. Durakların gösterdiği her şey buradan gelir. |
| `hideout_castle_requested`, `hideout_upgrade_requested`, `hideout_tool_requested` | Üste, yalnızca host'ta: durağa dokunuldu. Parası, yeri ya da izni olmayan istek hiç yayılmaz, nedeni ipucunda yazar. |
| `hideout_tool_spent(tag)` | Soygunda, yalnızca host'ta: üsten getirilen alet işe yaradı. Alet başına bir kez. |
| `item_picked_up`, `item_dropped`, `item_secured`, `hide_entered`, `hide_exited`, `player_freed` | Host'ta bir kez yayılır, istemcilere `EventRelay` götürür. |
| `hide_state_changed(spot_id, state)` | Her makinede yerel: `HideSpot.AJAR`, `HOLDING`, `WINDED`, `HANDLE`, `OPENED`, `SLAMMED`, `PUSHING` bitleri. `HOLDER_SHIFT` bitinden yukarısı kapağı dışarıdan tutanın kimliğidir, `==` ile karşılaştırma. Host belirler, `set_state` taşır. |
| `hide_held(spot_id, by_peer_id, grip)` | Her makinede yerel: arkadaşı kapağı dışarıdan tutuyor, `grip` iki elinin ortası; bırakınca `by_peer_id` 0. |
| `hide_spot_checked(spot_id, state)` | `ai/` yayar, yalnızca host'ta: sahip kapağı tuttu (`HANDLE`), açtı (`OPENED`), bıraktı (0). |
| `hide_slammed(spot_id, peer_id)` | Yalnızca host'ta: içerideki kapağı sahibin yüzüne çarpıp çıktı. `hide_exited`'dan hemen sonra gelir. |
| `breath_changed(air, holding, threat)` | Yalnızca saklananın makinesinde, her fizik karesinde. `threat` 1 olunca sahip nefesi duyacak kadar yakındır. |
| `owner_struck(peer_id, from)` | Yalnızca host'ta: fırlatılan eşya, yere varmadan şato sahibine çarptı. Eşya başına bir kez. |
| `player_stunned(peer_id, by_peer_id, seconds)` | Host yayar, her makineye gider: sersemledi. `by_peer_id` yapandır, kendi attığı kendine düştüyse 0. Başka bir şey de oyuncuyu sersemletecekse host'ta `Pranks.stun()` çağırır. |
| `player_shoved(peer_id, by_peer_id, velocity)` | Host yayar, her makineye gider: arkadaşı itti. Hareketi itilenin kendi gövdesi yapar. |
| `shove_target_changed(peer_id)` | Yalnızca bu makinede: boş elle itilebilecek arkadaş, yoksa 0. İpucu için. |
| `bait_placed` | Yalnızca host'ta. Yiyen canlı bitirince `bait_finished` yayar, kap boşalır. |
| `switch_changed(hazard_id, tag, on, switch_id)` | Host'ta. Sürgü için `on`, kapı kapalı demektir; saat için kapak tutuluyor, tablo ve papağan için örtülü, hayalet için avize yanıyor. |
| `obstacle_state_changed` | `cuckoo` için 0 sakin, 1 uyarı, 2 ötüyor, 3 tutuluyor. `fog` için 1 dağıldı, 0 geri geldi. |
| `castle_cycle_hold_requested(soldiers, on)` | Müzik kolu tutuluyor. |
| `item_snatched`, `snatch_ended` | `ai/` yayar: hayalet eşyayı kapar, bırakınca eşya verilen yere düşer. `item_dropped` ancak o zaman yayılır. |
| `player_grabbed`, `player_released` | Tutmayı ve süre dolunca bırakmayı `ai/` yayar, arkadaşı çekince bırakmayı burası. |
| `key_pulled(obstacle_id, member_id)` | Askerin sırtındaki anahtar çekildi. Asker `can_pull_key(konum)` ile izin verir. |
| `drop_forced(peer_id)` | Bir engel oyuncuya elindekini düşürtür. Cepteki öbür eşyalar kalır. |
| `player_caught(peer_id)` | `ai/` yayar. Saklandığı yerden çıkarmak, eşyaları düşürmek ve hücreye taşımak burada olur. |

- **Eşya numarası:** ganimette nokta kimliği + 1, araçlarda (süt) nokta kimliği + 1000, kasanın anahtarında 1900, üsten getirilen aletlerde raftaki sırası + 2000.
- **Durakların yerleri:** mobilyasının modelinde (`LevelMarker.model`) `slot_1`, `slot_2`... düğümleri varsa oraya, yoksa `settings["size"]` alanına dizilir. Modeller adından bulunur: maket `CastleModel.of(gün)`, geliştirme `assets/hideout/upgrade_<ad>.glb`, bayrak `map_flag.glb`, raf `van_shelf.glb`; olmayanın yerinde sarı kutu durur.
- **Eldeki eşyanın görüntüsü** `ThiefView`'dan gelir: `item_world.gd` eşya eldeyken her karede `hold_item`, alınınca `take_from`, koyunca ve fırlatınca `let_go` çağırır. Durum host'ta hemen değişir; rafta bekleyen yalnızca görüntüdür. Kapı ve kol için `perform()`'dan önce el önerinin `aim_at` noktasına uzanır, `aimed()` kullanmayan öneri bu noktayı kendisi yazar.
- **Saklanan gövde** noktanın içindedir (`HideSpot.STYLES`) ve çarpmaz; fizik işlemi durur, `body_height` o yerin göz hizasına iner. Yalnızca `seen` olan yerlerde (dolap, yatak altı), başkalarına görünür; duruşunu `ThiefView.hide_in()` verir. Kamera gövdeden bağımsızdır: `PlayerRig.tuck_in()` onu yarım saniyede içeri kaydırır, `lean` gözü panjurun aralığına getirir, `step_out()` geri verir.
- **Kapı kanadı** çarpışma katmanı 8'dedir (bit değeri), noktanın +Z tarafına açılır. `creatures` grubundaki canlı 1,3 m yaklaşınca açılır.
- **Dolap ve sandık kapakları:** `LevelMarker` altındaki `wardrobe_door_left/right` ve `chest_lid` düğümleri bulunursa oynatılır. Yalnızca görüntüleri açılır, çarpışmaları kapalı yerlerinde kalır: kapanan kapak kimseyi içeri itmez. Göz, panjurun en yakın aralığından bakar; modelde aralıkların yeri değişirse `HideSpot.GAP` de değişmeli.
- **Eşya gövdeleri** alınabilir oldukları sürece `loot_items` grubundadır; `item_id` ve `tag` taşır.
