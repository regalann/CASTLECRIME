extends Node
## Sistemler birbirini doğrudan çağırmaz, bu sinyallerle konuşur.
## Buraya sinyal eklemek serbest; var olanın adını veya alanlarını değiştirmek mimari masasından geçer.
## Sinyaller yereldir. Host karar verir, ağ katmanı sonucu her makinede yeniden yayar.

@warning_ignore_start("unused_signal")
enum Phase { LOBBY, HEIST, RESULTS, GAME_OVER, VICTORY }
enum CatState { SLEEPING, STIRRING, CHASING, SCARED, DRINKING }
enum OwnerState { SLEEPING, SEARCHING, CHASING, RETURNING }
enum NoiseKind { STEP, VOICE, ITEM, CAT, OBSTACLE }

signal height_changed(peer_id: int, height: float)
signal noise_made(position: Vector3, loudness: float, kind: NoiseKind, peer_id: int)
signal noise_meter_changed(value: float)
## Kedi dışındaki bütün engeller. tag, core/castles.gd'deki etikettir; state'in anlamını engeli yazan masa belgeler.
signal obstacle_state_changed(obstacle_id: int, tag: StringName, state: int)
## Çan veya horlama: açıkken hiçbir gürültü sayılmaz ve duyulmaz.
signal noise_mask_changed(active: bool)
## Mırıldanma tuşu; mikrofonu olmayan da sesle açılan engelleri çözebilsin.
signal humming_changed(peer_id: int, humming: bool)
signal player_grabbed(peer_id: int, obstacle_id: int)
signal player_released(peer_id: int)
signal cat_state_changed(cat_id: int, state: CatState)
signal owner_state_changed(state: OwnerState)
signal item_picked_up(item_id: int, peer_id: int)
signal item_dropped(item_id: int, position: Vector3)
signal item_secured(item_id: int, value: int)
signal hide_entered(spot_id: int, peer_id: int)
signal hide_exited(spot_id: int, peer_id: int)
signal player_caught(peer_id: int)
signal player_freed(peer_id: int)
signal talking_changed(peer_id: int, talking: bool)
signal phase_changed(phase: Phase, day: int)
signal loot_total_changed(total: int, quota: int)
signal toast_requested(text_key: StringName)
## Soygunda kalan süre, saniyede bir.
signal heist_time_changed(seconds_left: int)
## Host'un "başla / devam" düğmesi. İstemciden gelirse yok sayılır.
signal phase_advance_requested()
