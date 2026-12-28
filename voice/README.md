# Sesli sohbet

Mikrofon, boya göre perde, uzak/yakın ses ve konuşma şiddeti. Eklenti istemez; tamamı GDScript.

## Kullanım

`VoiceChat` düğümünü (`voice/voice_chat.gd`) her makinede aynı sahne yoluna koy.

| Çağrı | Ne zaman |
|---|---|
| `register_player(peer_id, govde)` | Oyuncu doğunca, her makinede |
| `unregister_player(peer_id)` | Oyuncu ayrılınca |
| `mode`, `push_to_talk(basili)` | Açık mikrofon veya bas-konuş |
| `mic_enabled` | Mikrofonu kapatma |
| `await calibrate_mic(4.0)` | Ayarlarda "normal konuş" düğmesi; mikrofon seviyesini kendisi bulur |
| `sender.gain_db` | Mikrofon seviyesi (dB). Oyun yeniden açılınca ayar ekranı geri yazar |
| `get_speaker(peer_id).muted`, `.user_volume_db` | Kişiyi susturma, kişi sesi |
| `EventBus.talking_changed(peer_id, talking)`, `is_talking(peer_id)` | Konuşan göstergesi |

- Boyu `EventBus.height_changed` ile öğrenir.
- Host, konuşan herkes için saniyede en çok dört kez `EventBus.noise_made` (VOICE) yayar. Şiddet, `Tuning.VOICE_*` gibi bir saniyelik konuşma değeridir; süreye bölünmez.
- Ses `Voice` adlı ses yoluna gider; o yol yoksa `Master`'a gider.
- Sesi yalnızca `StaticBody3D` engeller (`VoiceSpeaker.wall_mask`, varsayılan 1. katman).

## Papağan

`VoiceEcho` düğümünü (`voice/voice_echo.gd`) papağan sahnesine çocuk olarak koy; her makinede aynı yolda dursun. `VoiceChat`'i kendisi bulur.

| Çağrı | Anlamı |
|---|---|
| `hear(peer_id, gecikme)` | Yalnızca host'ta. Oyuncunun sözünü alır (en çok 3 sn), `gecikme` saniye sonra tekrarlar. Meşgulse `false` |
| `cancel()` | Örtü atılınca veya bisküvi verilince sözü unutur, konuşuyorsa susar |
| `repeat_started(peer_id, seconds)` | Tekrar başladı. Oyuncu yalnızca mırıldandıysa `seconds` 0'dır; papağan kendi sesiyle ötmeli |
| `repeat_finished` | Bitti ya da iptal edildi |

- Kimi duyduğuna papağanın kendisi karar verir: `noise_made` (VOICE) gelince `CastleTuning.PARROT_HEARS` ile karşılaştırıp `hear(peer_id, CastleTuning.PARROT_DELAY)` çağırır.
- Bu düğüm `noise_made` yaymaz; gürültüyü papağan yayar.
- Söz yalnızca host'un belleğinde durur ve en geç 5 saniyede silinir (tekrarlanacak söz tekrar bitince). Dosyaya yazılmaz. Sahnede papağan yoksa hiçbir konuşma hatırlanmaz.
- Papağan 1,3 kat ince ve bağırarak konuşur; kalın sesli oyuncunun tekrarı yine daha kalındır.

## Nasıl çalışır

Mikrofon, 24 kHz'e indirme, şiddet ölçümü ve konuşma algılama, perde, IMA ADPCM (konuşurken kişi başına yaklaşık 98 kbit/sn), güvenilmez ağ kanalı, tampon, 3B hoparlör.

- **Perde konuşanın makinesinde değişir.** Tasarım belgesi dinleyenin makinesini söylüyordu. Burada kişi başına tek işlem yeter, herkes aynı sesi duyar ve ses yolu başına efekt gerekmez.
- **Her santim farklı duyulur.** Perde basamaklı değil, süreklidir: santim başına en az %0,35 değişir. Test 1,00-2,70 m arasındaki her santimi ölçer.
- **Şiddet perdeden önce ölçülür.** Boy, konuşmanın gürültüsünü değiştirmez.
- **Menzil, kedinin duyma yarıçapıyla aynı kuraldan gelir** (`NoiseRules.hear_radius`), 5 ile 45 m arasında tutulur. Uzak ses kısılır ve boğuklaşır; her duvar 7 dB kısar ve tizleri keser. Bu denge sayıları şimdilik `voice_rules.gd` içindedir.

## Perde ölçümü

Bilinen perdeyle üretilmiş iki ses (110 ve 210 Hz) ve dört oran (0,70-1,45). Bozulma, olması gereken sese göre ortalama tayf farkıdır; küçük olan iyidir.

| Yöntem | Gecikme | Bozulma |
|---|---|---|
| `AudioEffectPitchShift`, varsayılan (2048) | 40-43 ms | 2,4-2,9 dB |
| `AudioEffectPitchShift`, 512 | 10-11 ms | 1,9-2,5 dB |
| `VoicePitchShifter`, 24 kHz ve sıkıştırma dahil | 5-19 ms | 0,6-1,9 dB |

Hazır efekt 512'de hızlıdır ama kalın seslerde pürüzlenir. Ayrıca perde tam 1,0 iken devre dışı kaldığından, boy değişirken gecikmesi sıçrar.

## Deneme

- `voice/demo/voice_demo.tscn`: kulaklıkla kendi sesini dinle; boy, uzaklık ve duvarı değiştir.
- `godot --headless --path . res://voice/tests/voice_tests.tscn`: hesaplar, perde ve papağan; tek süreçte bir host ve iki istemci.
- `godot --headless --path . res://voice/tests/session_tests.tscn`: gerçek oda (`Net`), iki ayrı istemci süreci. Biri kötü ağdan bağlanır (80-110 ms gecikme, %5 kayıp).

## Canlı ölçüm

Linux'ta sanal mikrofon ve gerçek ses sürücüsüyle, ağ olmadan: ağızdan kulağa yaklaşık 120 ms, kayıp blok yok. Bunun 60 ms'i ağ dalgalanmasına karşı tampondur. Windows'ta ve gerçek mikrofonla henüz ölçülmedi.

`session_tests.tscn` ağ dahil ölçer (ses sürücüsünün gecikmesi hariç): düz ağda 70-130 ms, kötü ağda 160-270 ms, kesinti %3'ün altında.

## Bilinen sınırlar

- Yankı engelleme yok. Hoparlörle oynayanın mikrofonu arkadaşlarını geri gönderir; kulaklık veya bas-konuş gerekir.
- Konuşma, gönderen makinede bir çekirdeğin yaklaşık %4-7'sini kullanır (bulut makinesinde ölçüldü).
