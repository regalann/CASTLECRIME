extends Node
## Sistemler birbirini doğrudan çağırmaz, bu sinyallerle konuşur.
## Buraya sinyal eklemek serbest; var olanın adını veya alanlarını değiştirmek mimari masasından geçer.
## Sinyaller yereldir. Host karar verir, ağ katmanı sonucu her makinede yeniden yayar.

@warning_ignore_start("unused_signal")
## LOBBY üstür. TRAVEL: yola çıkıldı, şato kuruluyor; herkes kurunca host soygunu başlatır.
enum Phase { LOBBY, HEIST, RESULTS, GAME_OVER, VICTORY, TRAVEL }
enum CatState { SLEEPING, STIRRING, CHASING, SCARED, DRINKING }
enum OwnerState { SLEEPING, SEARCHING, CHASING, RETURNING }
enum NoiseKind { STEP, VOICE, ITEM, CAT, OBSTACLE }
enum HeightStop { RELEASED, OUT_OF_RANGE, GIVER_AT_MIN, RECEIVER_AT_MAX, UNAVAILABLE }

signal height_changed(peer_id: int, height: float)
## İstemciden host'a istek: giver_id boyunu target_id'ye vermek istiyor. target_id 0 ise bıraktı.
## Ağ katmanı bunu host'ta yeniden yayar ve giver_id'nin gönderenle aynı olduğunu denetler.
signal height_give_requested(giver_id: int, target_id: int)
signal height_flow_started(giver_id: int, receiver_id: int)
signal height_flow_stopped(giver_id: int, receiver_id: int, reason: HeightStop)
## Yalnızca bu makine için: yerel oyuncunun boy verebileceği kişi değişti (0: kimse).
signal height_target_changed(target_id: int)
signal noise_made(position: Vector3, loudness: float, kind: NoiseKind, peer_id: int)
signal noise_meter_changed(value: float)
## Kedi dışındaki bütün engeller. tag, core/castles.gd'deki etikettir; state'in anlamını engeli yazan masa belgeler.
signal obstacle_state_changed(obstacle_id: int, tag: StringName, state: int)
## Host: yüksek bir kol, sürgü veya örtü değişti. hazard_id bağlı olduğu engelin, switch_id kolun nokta kimliğidir (tabloda -1);
## on: sürgü kapalı, avize yanık, örtü takılı.
signal switch_changed(hazard_id: int, tag: StringName, on: bool, switch_id: int)
## Host: oyuncu kurmalı bir askerin anahtarını arkadan çekti (ToySoldier.member_id).
signal key_pulled(obstacle_id: int, member_id: int)
## Çan veya horlama: açıkken hiçbir gürültü sayılmaz ve duyulmaz.
signal noise_mask_changed(active: bool)
## Mırıldanma tuşu; mikrofonu olmayan da sesle açılan engelleri çözebilsin.
signal humming_changed(peer_id: int, humming: bool)
signal player_grabbed(peer_id: int, obstacle_id: int)
signal player_released(peer_id: int)
signal cat_state_changed(cat_id: int, state: CatState)
signal owner_state_changed(state: OwnerState)
## Host: uyandırılan sahip yatağına döndü. wakings, o gece kaç kez uyandığıdır; her seferinde uykusu hafifler
## (NoiseRules.light_sleep). Yeni gün 0'dan başlar, onun için ayrıca yayılmaz.
signal owner_sleep_changed(wakings: int)
## Host: sahip bu gece son kez uyandırıldı (Tuning.OWNER_SLEEPLESS_AT); soygun bitene kadar arar, yatağına dönmez.
signal owner_sleepless()
## Her makinede yerel, ai/ yayar: sahip sersemledi (kafasına eşya ya da kapak yedi) ve seconds saniye öyle kalacak.
signal owner_dazed(seconds: float)
signal item_picked_up(item_id: int, peer_id: int)
signal item_dropped(item_id: int, position: Vector3)
signal item_secured(item_id: int, value: int)
## Host: kedi veya başka bir engel, oyuncuya elindekini düşürttü.
signal drop_forced(peer_id: int)
## Host: yem yere kondu (kind: milk, corn, fish, biscuit). Yiyen canlı bitirince bait_finished yayar.
signal bait_placed(item_id: int, kind: StringName, position: Vector3)
signal bait_finished(item_id: int)
## Host: engel (hayalet) oyuncunun elindekini kaptı; bıraktığında snatch_ended gelir.
signal item_snatched(peer_id: int, obstacle_id: int)
signal snatch_ended(obstacle_id: int, position: Vector3)
## Host: fırlatılan eşya şato sahibine çarptı. from, fırlatanın durduğu yerdir.
signal owner_struck(peer_id: int, from: Vector3)
## Host: fırlatılan eşya sahibin misafirine çarptı (NightRules.GUEST).
signal guest_struck(peer_id: int)
## Her makinede yerel, rules/night_events.gd yayar: şatonun ışıkları söndü (false) ya da geri geldi (true).
signal power_changed(on: bool)
# Arkadaşlar arası şakalar (interact/pranks.gd); host karar verir, her makinede yayılır
## Kafasına eşya geldi ya da dev itti: seconds kadar sersem, yürüyemez, eli tutmaz. by_peer_id yapandır, kendi
## attığı kendine düştüyse 0.
signal player_stunned(peer_id: int, by_peer_id: int, seconds: float)
## Arkadaşı onu boş elle itti; gövdesi bu hızla savrulur (dünya, m/sn).
signal player_shoved(peer_id: int, by_peer_id: int, velocity: Vector3)
## Bu makinedeki oyuncunun isteği. emote: Emotes.ALL'dan biri; boşsa süren hareketi bırakır.
signal emote_requested(peer_id: int, emote: StringName)
## Host'un kararı, herkeste. Boş emote hareketin bittiğini söyler: süresi doldu, yürüdü, büyük eşya aldı, sersemledi.
signal player_emoted(peer_id: int, emote: StringName)
## Yalnızca bu makine için: emote çarkı açık mı, hangi dilimi seçili (Emotes.ALL'daki sırası, hiçbiri değilse -1).
signal emote_wheel_changed(open: bool, pick: int)
## Yalnızca bu makine için: yerel oyuncunun boş elle itebileceği arkadaş değişti (0: kimse).
signal shove_target_changed(target_id: int)
# Ağ (net/)
signal session_started()  # odaya girildi; Net.players dolu
signal session_ended(reason_key: StringName)
signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal player_rejoined(old_peer_id: int, new_peer_id: int)  # yalnızca host'ta, player_joined'den önce
signal lobby_changed()  # ad, hazır olma, şapka veya oyuncu listesi değişti
signal internet_door_changed()  # yalnızca oda kuranda: Net.door değişti (NetDoor)
## Host'ta: üsteki askıdan şapka seçildi. hat: ThiefView.HATS'taki sırası. Sonucu Net.players[...].hat ve lobby_changed.
signal hat_requested(peer_id: int, hat: int)
signal hide_entered(spot_id: int, peer_id: int)
signal hide_exited(spot_id: int, peer_id: int)
## Her makinede yerel, interact/ yayar: saklanma yerinin durumu (HideSpot.AJAR, HOLDING, OPENED...) değişti.
signal hide_state_changed(spot_id: int, state: int)
## Her makinede yerel, interact/ yayar: by_peer_id, içinde biri olan yerin kapağını dışarıdan tutuyor; bırakınca 0.
## grip: iki elinin ortası, dünyada.
signal hide_held(spot_id: int, by_peer_id: int, grip: Vector3)
## Host, ai/ yayar: sahip saklanma yerinin başında. HideSpot.HANDLE kapağı tuttu, HideSpot.OPENED açtı, 0 bıraktı.
signal hide_spot_checked(spot_id: int, state: int)
## Host, interact/ yayar: içerideki, açılan kapağı sahibin yüzüne çarpıp fırladı.
signal hide_slammed(spot_id: int, peer_id: int)
signal player_caught(peer_id: int)
signal player_freed(peer_id: int)
# Etkileşim (interact/); her makinede yerel yayılır, ağ katmanı taşımaz
## Yalnızca bu makine için: nişandaki şey. action boşsa hiçbir şey yok; blocker doluysa neden yapılamadığıdır.
## Anahtarlar interact/interact_offer.gd içinde. needed_height boyun engel olduğu durumda gereken boydur, yoksa 0.
signal interact_target_changed(action: StringName, subject: StringName, value: int, blocker: StringName, needed_height: float)
## Yalnızca bu makine için: basılı tutulan işin ilerlemesi, 0-1.
signal interact_progress_changed(ratio: float)
## Yalnızca bu makine için, saklanırken: kalan nefes (0-1), onu tutuyor mu, uyanık sahip ne kadar yakın
## (0 uzakta, 1 nefesi duyacak kadar yakında).
signal breath_changed(air: float, holding: bool, threat: float)
## Önce cepler (InteractTuning.POCKETS tane), son eleman eldeki büyük eşya. Boş yer &"". active, eldekinin sırasıdır.
signal inventory_changed(peer_id: int, items: Array[StringName], active: int)
## Kırılgan eşya çarpınca değer kaybetti; value yeni değeridir.
signal item_broken(item_id: int, value: int)
signal talking_changed(peer_id: int, talking: bool)
signal phase_changed(phase: Phase, day: int)
signal loot_total_changed(total: int, quota: int)
signal toast_requested(text_key: StringName)
## Yalnızca bu makine için uyarı. toast_requested host'tan herkese gider; bu, oyuncunun kendi işiyle ilgilidir.
signal own_toast_requested(text_key: StringName)
## Sinyali olmayan bir olayın sesi (kapı, kırılma, süt). cue: audio/sound_bank.gd. Her makinede yerel yayılır.
signal sound_requested(cue: StringName, position: Vector3)
# Üs (rules/hideout.gd); host karar verir. Tasarımı: docs/us.md
## Host: üssün son hâli. money; upgrades {geliştirme: basamak}; tools [etiket]; treasures [özel eşya]; castle: gecenin
## şatosu; open: açık olan son şato; needs [etiket]: onun kapısının istediği ama üste olmayanlar, doluysa kilitlidir;
## passed: kaç şato geçildi (0-10); next: sonuç ekranından sonra haritada seçili gelecek şato.
## Her evre değişiminde ve üste bir şey değişince yayılır, sonradan katılana da anlatılır.
signal hideout_changed(state: Dictionary)
## Host'ta: atölye tezgâhından geliştirmenin sıradaki basamağı isteniyor. Yalnızca lobide işler.
signal hideout_upgrade_requested(id: StringName)
## Host'ta: alet rafından geceye bir alet alınıyor (take) ya da geri konuyor. Yalnızca lobide işler.
signal hideout_tool_requested(tag: StringName, take: bool)
## Host'ta: harita masasında gecenin şatosu seçildi. Yalnızca lobide işler.
signal hideout_castle_requested(day: int)
## Host'ta: üsten getirilen alet şatoda kullanıldı, bir daha gelmez.
signal hideout_tool_spent(tag: StringName)
## Host'ta: özel eşya (HideoutCatalog.TREASURES) arabaya kondu. Hedefe sayılmaz; hedef tutarsa üssün olur.
signal hideout_treasure_secured(tag: StringName)
## Soygunda kalan süre, saniyede bir.
signal heist_time_changed(seconds_left: int)
## Host'un "başla / devam" düğmesi; soygunda arabanın şoför kapısı. İstemciden gelirse yok sayılır.
signal phase_advance_requested()
## Günün şatosu bu makinede kuruldu; doğma yerleri ve gezinme haritası hazır. Her makinede yerel yayılır.
## Üs kurulduysa day, Castles.HIDEOUT'tur.
signal castle_ready(day: int)
## Gecenin sayısı: eşyaların yerini ve gecenin gözdesini belirler, her makine aynı şatoyu kursun. Host her lobide ve
## her yola çıkışta phase_changed'den hemen önce yayar; hiç 0 olmaz.
signal night_rolled(night_seed: int)
## Gecenin gözdesi belli oldu: şatonun en değerli parçasının etiketi, yoksa boş. castle_ready'den hemen önce,
## her makinede yerel yayılır.
signal night_star_chosen(tag: StringName)
## Hedefi ve eşya yüksekliklerini belirleyen kişi sayısı. Host yayar. Soygunda ayrılan olunca düşer.
signal crew_size_changed(players: int)
## Raflar kişi sayısına göre yeni yerini aldı; alınmamış eşyalar noktalarına oturtulur. Her makinede yerel yayılır.
signal castle_heights_changed()
## Şato saati: dönemli engel (clock_gong, tide, wind, soldiers, dragon) açıldı veya kapandı. Host yayar.
signal castle_cycle_changed(tag: StringName, on: bool)
## Host'ta: engel tutulduğu sürece kapalı kalsın (müzik kutusunun kolu, uyanan ejderha).
signal castle_cycle_hold_requested(tag: StringName, held: bool)
