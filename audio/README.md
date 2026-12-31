# audio/: ses efektleri ve müzik

Ana sahneye tek düğüm konur: `audio/game_audio.tscn`, `Main`'in altına (menüde de çalar, `World` ile silinmez). Kimse onu çağırmaz: `EventBus`'ı ve düğüm gruplarını dinler, her makinede yereldir. Oyuncuların konuşması `voice/` işidir.

| Dosya | İçindeki |
|---|---|
| `step_sounds.gd` | Ayak sesi: yürüyüş, şiddet, boya göre kalınlık, zemin |
| `creature_sounds.gd` | Kedi ve şato sahibi |
| `event_sounds.gd` | Eşya, boy aktarımı, mırıldanma, saklanma, yakalanma, süre |
| `emote_sounds.gd` | Kışkırtıcı hareketler: vuruşların anı, ezgisi, boya göre perdesi |
| `obstacle_sounds.gd` | 2-10. şatoların engelleri |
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
- **Yürüyüş:** her zeminin üç ayrı kaydı var. Yürüyen topuk ve burun basar (`step/stone`), koşan sert vurur ve sürter (`step/stone_run`), çömelen ve ayakta sessiz yürüyen parmak ucunda süzülür, pantolonu hışırdar (`step/stone_sneak`). Zıplayan koşan ayak gibi iner. Sıra hep aynıdır: koşma > yürüme > sessiz yürüme, aralarında en az 5 dB (çoğu boyda 8-10 dB). Farkın çoğu kayıttadır ve kulağa göre ölçülür (`_build/sfx_house.py`: `SNEAK`, `WALK`, `RUN`); `AudioRules.GAIT_DB` ve `GAIT_LAYER_DB` üstüne biner. Kendi ayağının düzeyi uzaklıktan değil `AudioRules.own_step_db`'den gelir; yoksa kulağa yakın olduğu için yürüyüş de koşu da tavana dayanır ve aynı duyulurdu.
- **Dolu cep:** cebinde ganimet olan yürürken ve koşarken her adımda şıngırdar (`item/pick_coins`, `AudioRules.jingle_db`), cepler doldukça daha çok. Çömelince ve sessiz yürüyünce susar.
- **Keçe taban:** üste alınınca taş ve tahta, halıya basar gibi tok duyulur (`step/carpet`); her basamak adımı biraz daha kısar. Kısılma tek başına en çok 3 dB'dir, kulak onu zor seçer.
- **Cüce ve dev:** boyun sınırı yok (0,50 m - 7,25 m). Cüce minik minik tıpırdar; ayakları saniyede on beş kez bassa da ses saniyede en çok on kez çıkar. 3,2 m'den sonra her adımda yer titrer, raflardaki tabaklar şıngırdar (`step/quake`); titreme boyla artar. Dev kendi adımını da duyar: ses kulağının en çok 2 m altından gelir. Boy aktarma ve mırıldanma sesi 7 m'ye kadar kalınlaşarak sürer ve gövdenin göğsünde kalır.
- **An:** gövdenin `foot_down` bildiren bir görüntüsü varsa (`animation/thief_player.tscn`) adım sesi `noise_made`'i beklemez, ayak yere değince çıkar; şiddeti aynı kuraldan hesaplanır. Zıplayıp inme ve yüzme yine `noise_made` ile duyulur.
- **Kedi:** mırlar, kıpırdanır, uyanınca tıslar, koşarken patileri duyulur, süt içer.
- **Şato sahibi:** horlar, uyanınca bağırır, ararken homurdanır, görünce seslenir, vazgeçer. Kendiliğinden kalkıp gezinirken bağırmaz, homurdanıp öksürür; vurgu müziği de çalmaz. Yatınca "uyumaya gitti" müziği çalar. Saklanan oyuncunun kalbi, sahip yaklaştıkça hızlanır.
- **Müzik:** dört katman hep birlikte döner. Sayaç doldukça gerilir, sahip ararken timpani, kovalarken tam orkestra girer.
- **Duvar arkası** boğuk ve kısık duyulur.

## Öteki masalarla anlaşma

| Ne | Nasıl |
|---|---|
| Oyuncu | `players` grubu; `peer_id`, `height` |
| Kedi, sahip | `cats` grubu ve `cat_id`; `castle_owner` grubu. Adımları görüntülerinin `foot_down` sinyalinden, o yoksa hareketlerinden çıkar. |
| Eşya | `loot_items` grubu; `item_id`, `tag`. Malzeme etiketten bulunur (`EventSounds.MATERIALS`), tanınmayan metaldir. |
| Yem | Yere konunca `item/pour_<etiket>` çalar. Yeni yemin (`ItemCatalog.BAIT_BOWLS`) sesi yoksa testte kalır. |
| Saklanma yeri | `LevelMarker` HIDE kimliği ve etiketi |
| Zemin | Modelin dosya adından (`floor_wood...`, `rug...`). Başka türlü bir zemine `surface` meta'sı yazılır: `"carpet"`. |
| Sinyali olmayan ses | `EventBus.sound_requested.emit(&"door/open", konum)`, her makinede yerel |
| Dönen bir şeyin sesi | Düğümü `sound_source` grubuna koy, `sound` meta'sına `SoundBank.LOOPS` içinden bir ad yaz |
| Düğme | Tık sesi kendiliğinden gelir. Başka ses için `sound` meta'sı: `"ui/confirm"`, `"ui/back"`; boşsa sessizdir. |

Dolap ve sahip için hazır, çağıranın `sound_requested` ile istediği sesler:

| Ses | Ne zaman |
|---|---|
| `hide/breath` | Saklanırken arada bir: gergin, hafif nefes |
| `hide/hold`, `hide/gasp` | Nefesini tutunca; dayanamayıp bırakınca |
| `hide/creak` | Dolabın kapağı içeriden aralanınca |
| `owner/bonk` | Sahibin kafasına eşya çarpınca |

Nefes sesleri, konumun 3 m yakınındaki oyuncunun boyuna göre incelir veya kalınlaşır.

Hareketlerin (`Emotes`) sesi `player_emoted` ile kendiliğinden çalar, boş emote gelince kesilir. Vuruşların anı `EmoteSounds.hits` tablosundadır ve animasyonla aynıdır: birini değiştiren ötekini de değiştirir. Gürültü sayılmaz.

`weather/thunder` uzak gök gürlemesidir: yönsüz, dört çeşit, 4-5 sn, patlaması yok, 1. saniyeye doğru kabarır. Çağıran, şimşeğin ışığından birkaç saniye sonra ister. Kısıktır ve kalındır; ayak sesinin ve fısıltının tizini örtmez. Gürültü sayılmaz.

Soygunun başındaki ve sonundaki sahneler için yönsüz sesler; konumun önemi yoktur:

| Ses | İçindeki |
|---|---|
| `finale/drive` | 8 sn. Kamyonet gaza basar, 0,55. saniyede sarsılır, 2,2 ve 4,2'de vites atar, 6'dan sonra söner |
| `finale/crash` | Duvar patlar, tuğlalar saçılır |
| `finale/crowd` | 4 sn. On sahip söylenerek koşar |
| `finale/firework` | Patlama hemen başta, ardından çıtırtı |
| `finale/pillow` | Yastığın "puf"u ve yüzüne yiyenin boğuk "mmf"i |
| `finale/arrive` | 2,6 sn. Kamyonet 0,5. saniyede dibinden geçer, 1,15'te motoru susar, çakılda süzülür; 2,35'ten sonrası sessizdir |
| `finale/shush` | İki hırsız birbirine "şşş" der |
| `finale/peek` | 1,2 sn. Nöbetçi görününce cevapsız kalan dört nota |
| `finale/snore` | 1,5 sn. Tek horultu ve ıslık |

Lobiye dönünce veya yeni soygun başlayınca soygun sonu sesleri kendiliğinden susar (`EventSounds.ENDINGS`). Yarıda geçilen bir sahne sesini kendisi susturur: `get_tree().call_group(Sfx.GROUP, &"hush", [&"finale/arrive"])`.

### Engeller

`ObstacleSounds` şunları kendiliğinden çalar, engeli yazanın bir şey yapması gerekmez:

- **Şato saati** (`castle_cycle_changed`): çan, gelgit, rüzgâr, asker müziği, ejderhanın horlaması. Çan, gelgit ve rüzgârdan önce uyarı sesi gelir.
- **Gürültü** (`noise_made`, OBSTACLE): 6 m içindeki en yakın engelin sesi; gürültüsü olmayan engeller (gıcırdayan döşeme, gelgit) sayılmaz. Kaz bağırır, tablo çığlık atar, guguk öter, taklit sandık ısırır. `peer_id` doluysa siste öksüren oyuncudur; boyuna göre öksürür. Penguen sürüsü yürürken yarım saniyede bir duyurur; cıvıltısı en çok saniyede bir çalar (`NOISE_GAP`).
- **Adımlar ve boştaki ses:** `obstacles` grubundaki, `tag` alanı olan canlılar. Canlı yoksa ses, şatodaki HAZARD noktasından gelir.
- **Engelin durumu** (`obstacle_state_changed`): tabloya veya kafese örtü asılınca hışırtı; dağıtılan sis dönene kadar tıslamaz.
- **Zemin ve su:** `PlayerBody.floor_tag()` ve `is_swimming()`.

Kalan anları engeli yazan `sound_requested(ses, konum)` ile her makinede ister:

| Engel | Sesler |
|---|---|
| Hepsi | `obstacle/lever` kol çekildi, `obstacle/unlock` kilit açıldı |
| Kazlar | `geese/hiss` saldırmadan önceki uyarı, `geese/flap` kaçarken |
| Guguklu saat | `cuckoo/whirr` ötmeden önce, `cuckoo/shut` kapağı kapatılınca |
| Tablo, hayalet | `portrait/look` gözü döndü, `ghost/flee` ışıktan kaçtı |
| Vitrin | `glass/crack` çatladı; titreşim için düğümü `sound_source` grubuna koy, `sound` = `glass/ring` |
| Sesli kapı | `voice_door/ask` biri yaklaştı, `voice_door/open`, `voice_door/refuse` yanlış ses |
| Papağan, penguen | `parrot/content` bisküvi yedi, `penguins/confused` kimi izleyeceğini şaşırdı |
| Asker | `soldiers/unwind` kurma anahtarı çekildi |
| Boy ölçer kapı | `height_gate/measure`, `height_gate/right`, `height_gate/wrong` |
| Sis, taklit sandık | `fog/vent` kol çekildi; `mimic/giggle` yanında konuşuldu, `mimic/release` bıraktı |
| Gecenin sürprizi | `night/power_off`, `night/power_on` ışıklar gitti, geldi; misafirin çığlığı tablonunki, yavruların miyavı kedininkidir, perdeleri incedir (`ObstacleSounds.PITCH`). Misafirin çığlığı daha gürdür ve 100 m'den duyulur (`LOUD`) |
| Ejderha | `dragon/stir` tek gözünü açtı, `dragon/soothed` ninni tuttu |

**Ses yolları:** `Master` altında `Music`, `Effects`, `Voice`. `World`, `Muffled`, `Ambience` ve `Interface` hepsi `Effects`'e gider. Ayar ekranı `Master`, `Music`, `Effects` ve `Voice` düzeyini değiştirir; ses masası bu dördünün düzeyine çalışırken dokunmaz. Biri konuşunca müzik kendiliğinden kısılır.

## Yeni ses

1. `_build/sfx_house.py`, `sfx_obstacles.py` veya `sfx_finale.py` içine tarif ekle, `build_sfx.py` ile üret. Yalnızca CC0 kayıt kullan; `sources.py` künyesini tutar ve tam üretimde [LISANSLAR.md](LISANSLAR.md) yeniden yazılır.
2. Adını `sound_bank.gd` içine ekle. Adı olmayan dosya ve dosyası olmayan ad testte kalır.

On şato aynı ezgiyi başka çalgılarla çalar: `_build/build_music.py` içindeki `STYLES`. Gergin ve kovalamaca katmanları (`cat_castle_tense`, `cat_castle_chase`) ortaktır; bir şatoya özel olanı `music/<şato>_tense.ogg` adıyla konursa o çalar. Bütün katmanlar aynı uzunlukta olmalı.

Üretim araçları oyuna girmez. Kurulumu: `pip install numpy scipy soundfile`, `ffmpeg` ve şu depolar `SES_KAYNAK` klasörüne: [VSCO-2-CE](https://github.com/sgossner/VSCO-2-CE) `vsco`, [VCSL](https://github.com/sgossner/VCSL) `vcsl`, [game-sfx](https://github.com/ChrisWu132/game-sfx) `game-sfx`, [ESC-50](https://github.com/karolpiczak/ESC-50) `esc50` (bundan yalnızca tek tek CC0 işaretli kayıtlar alınır).
