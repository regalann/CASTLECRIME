# audio/: ses efektleri ve müzik

Ana sahneye tek düğüm konur: `audio/game_audio.tscn`, `Main`'in altına (menüde de çalar, `World` ile silinmez). Kimse onu çağırmaz: `EventBus`'ı ve düğüm gruplarını dinler, her makinede yereldir. Oyuncuların konuşması `voice/` işidir.

| Dosya | İçindeki |
|---|---|
| `step_sounds.gd` | Ayak sesi: şiddet, boya göre kalınlık, zemin |
| `creature_sounds.gd` | Kedi ve şato sahibi |
| `event_sounds.gd` | Eşya, boy aktarımı, mırıldanma, saklanma, yakalanma, süre |
| `ambience.gd` | Gece, ateş, saatler, ev gıcırtısı, odaya göre yankı |
| `music_director.gd` | Katmanlı soygun müziği, lobi müziği, kısa müzikler |
| `ui_sounds.gd` | Bütün düğmelere kendiliğinden tık sesi |
| `sound_bank.gd` | Seslerin adları ve kaç metreden duyuldukları |
| `sfx.gd`, `sound_loop.gd` | Çalma havuzu, dönen sesler, duvar arkasında boğulma |
| `audio_rules.gd` | Saf hesaplar ve ayar sayıları |
| `bus_layout.tres` | Ses yolları |
| `demo/listening_room.tscn` | Dinleme odası (F6): boyu kaydır, kediyi uyandır, her sesi tek tek çal |

Test: `tests/run.sh audio/`. Hazır turu kaydetmek için: `godot --path . --write-movie /tmp/tur.avi res://audio/demo/listening_room.tscn -- --tour`

## Oyuncu ne duyar

- **Boy:** uzunun adımı daha gür, daha kalın ve uzaktan duyulur; 1,95 m'den sonra altına gümleme biner. Kısanınki ince ve hafiftir. Düzey, `noise_made` ile gelen şiddetten hesaplanır: kedi neyi duyuyorsa oyuncu da onu duyar.
- **Kedi:** mırlar, kıpırdanır, uyanınca tıslar, koşarken patileri duyulur, süt içer.
- **Şato sahibi:** horlar, uyanınca bağırır, ararken homurdanır, görünce seslenir, vazgeçer. Yatınca "uyumaya gitti" müziği çalar. Saklanan oyuncunun kalbi, sahip yaklaştıkça hızlanır.
- **Müzik:** dört katman hep birlikte döner. Sayaç doldukça gerilir, sahip ararken timpani, kovalarken tam orkestra girer.
- **Duvar arkası** boğuk ve kısık duyulur.

## Öteki masalarla anlaşma

| Ne | Nasıl |
|---|---|
| Oyuncu | `players` grubu; `peer_id`, `height` |
| Kedi, sahip | `cats` grubu ve `cat_id`; `castle_owner` grubu. Adımları hareketlerinden çıkar. |
| Eşya | `loot_items` grubu; `item_id`, `tag`. Malzeme etiketten bulunur (`EventSounds.MATERIALS`), tanınmayan metaldir. |
| Saklanma yeri | `LevelMarker` HIDE kimliği ve etiketi |
| Zemin | Modelin dosya adından (`floor_wood...`, `rug...`). Başka türlü bir zemine `surface` meta'sı yazılır: `"carpet"`. |
| Sinyali olmayan ses | `EventBus.sound_requested.emit(&"door/open", konum)`, her makinede yerel |
| Dönen bir şeyin sesi | Düğümü `sound_source` grubuna koy, `sound` meta'sına `SoundBank.LOOPS` içinden bir ad yaz |
| Düğme | Tık sesi kendiliğinden gelir. Başka ses için `sound` meta'sı: `"ui/confirm"`, `"ui/back"`; boşsa sessizdir. |

**Ses yolları:** `Master` altında `Music`, `Effects`, `Voice`. `World`, `Muffled`, `Ambience` ve `Interface` hepsi `Effects`'e gider. Ayar ekranı `Master`, `Music`, `Effects` ve `Voice` düzeyini değiştirir; ses masası bu dördünün düzeyine çalışırken dokunmaz. Biri konuşunca müzik kendiliğinden kısılır.

## Yeni ses

1. `_build/build_sfx.py` içine tarif ekle, çalıştır. Yalnızca CC0 kayıt kullan; `sources.py` künyesini tutar ve tam üretimde [LISANSLAR.md](LISANSLAR.md) yeniden yazılır.
2. Adını `sound_bank.gd` içine ekle. Adı olmayan dosya ve dosyası olmayan ad testte kalır.

Bir şatonun kendi müziği için `music/<şato>_calm|sneak|tense|chase.ogg` yeter; dördü aynı uzunlukta olmalı. Yoksa ilk şatonunki çalar.

Üretim araçları oyuna girmez. Kurulumu: `pip install numpy scipy soundfile`, `ffmpeg` ve şu depolar `SES_KAYNAK` klasörüne: [VSCO-2-CE](https://github.com/sgossner/VSCO-2-CE) `vsco`, [VCSL](https://github.com/sgossner/VCSL) `vcsl`, [game-sfx](https://github.com/ChrisWu132/game-sfx) `game-sfx`, [ESC-50](https://github.com/karolpiczak/ESC-50) `esc50` (bundan yalnızca tek tek CC0 işaretli kayıtlar alınır).
