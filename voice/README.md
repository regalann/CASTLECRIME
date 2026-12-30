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
| `await calibrate_mic(4.0)` | Ayarlarda "normal konuş" düğmesi; mikrofon seviyesini dört saniyede bulur |
| `sender.gain_db` | Düğmeyle bulunan seviye (dB). Oyun yeniden açılınca ayar ekranı geri yazar. 0 ise düzeyi oyun kendisi öğrenir |
| `get_speaker(peer_id).muted`, `.user_volume_db` | Kişiyi susturma, kişi sesi |
| `EventBus.talking_changed(peer_id, talking)`, `is_talking(peer_id)` | Konuşan göstergesi |

- Boyu `EventBus.height_changed` ile öğrenir.
- Host, konuşan herkes için saniyede en çok dört kez `EventBus.noise_made` (VOICE) yayar. Şiddet, `Tuning.VOICE_*` gibi bir saniyelik konuşma değeridir; süreye bölünmez.
- Ses `Voice` adlı ses yoluna gider; o yol yoksa `Master`'a gider.
- Sesi yalnızca `StaticBody3D` engeller (`VoiceSpeaker.wall_mask`, varsayılan 1. katman).

## Papağan

`VoiceEcho` düğümünü (`voice/voice_echo.gd`) papağan sahnesine çocuk olarak koy; her makinede `VoiceChat`'e göre aynı yolda dursun. `VoiceChat`'i kendisi bulur.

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

Mikrofon, 24 kHz'e indirme, şiddet ölçümü ve konuşma algılama, perde, IMA ADPCM, güvenilmez ağ kanalı, tampon, 3B hoparlör.

- **Perde konuşanın makinesinde değişir.** Tasarım belgesi dinleyenin makinesini söylüyordu. Burada kişi başına tek işlem yeter, herkes aynı sesi duyar ve ses yolu başına efekt gerekmez.
- **Her santim farklı duyulur.** Perde basamaklı değil, süreklidir. 0,50-2,70 m arasında santim başına en az %0,35 değişir ve test her santimi ölçer. 2,70 m'den sonra eğri yatıktır (santim başına yaklaşık %0,1); test orada her beş santimi ölçer.
- **Cüce ve dev sesinde ünlüler bozulmaz.** 1,00 m'nin altında ve 2,70 m'nin üstünde perde ile formantlar ayrılır; ayrıntısı aşağıda.
- **Şiddet perdeden önce ölçülür.** Boy, konuşmanın gürültüsünü değiştirmez.
- **Sesi host dağıtır.** Konuşan, kaç kişi duyarsa duysun yalnızca host'a bir kopya yollar (paket başlıklarıyla 117 kbit/sn). Host onu menzilin en çok 2 m dışında duranlara kadar iletir. Beş kişi yan yana ve hepsi aynı anda konuşurken host 1,9 Mbit/sn yükler, 0,5 Mbit/sn indirir; tek kişi konuşurken en çok 0,5 ve 0,1.
- **Kaybolan paket iz bırakmaz.** "Konuşma bitti" paketi tek ve güvenilmezdir; 0,4 saniye paketi gelmeyen kişi susmuş sayılır (`VoicePacket.SILENCE_MSEC`). Yeni konuşma her sıra numarasından başlayabilir, bu yüzden mikrofonunu kapatıp açan hemen duyulur.
- **Mikrofon oyun sürerken takılıp çıkarılabilir** (`voice/voice_mic.gd`). Godot, bağlantısı kopan ya da oda açılırken takılı olmayan mikrofona bir daha bağlanmaz. Üç saniye hiç kare gelmezse mikrofon yeniden açılır; açılamıyorsa en çok 30 saniyede bir denenir, yeni bir aygıt takılınca hemen. Kulaklık değişip mikrofonun hızı değişirse perde bozulmaz. Oyun takılınca biriken sesin son 0,2 saniyesi yollanır, eskisi atılır.
- **Mikrofonun düzeyini oyun kendisi ayarlar** (`voice/voice_level.gd`); ayrıntısı aşağıda.
- **Menzil, kedinin duyma yarıçapıyla aynı kuraldan gelir** (`NoiseRules.hear_radius`), 5 ile 45 m arasında tutulur. Uzak ses kısılır ve boğuklaşır; her duvar 7 dB kısar ve tizleri keser. Bu denge sayıları şimdilik `voice_rules.gd` içindedir.

## Mikrofon düzeyi

Fısıltı, normal konuşma ve bağırma düzeyle ayrılır, ama her mikrofonun düzeyi başkadır. Ayar yapılmazsa aynı konuşma kısık mikrofonda (-40 dB) 5 m'den, çok açık mikrofonda (-16 dB) 44 m'ye kadar duyulur ve kediyi uyandırır. `VoiceLevel` oyuncunun alışılmış konuşma düzeyini öğrenip farkı kapatır (en çok 18 dB yükseltir, 20 dB kısar).

- Yalnızca ünlülerden öğrenir: titreşimli, 100 ms'den uzun ve odanın sessizliğinden 20 dB yüksek ses. Arkadaşlardan biri duyulurken öğrenmez, çünkü o ses hoparlörden mikrofona sızıyor olabilir.
- İlk 15-20 saniyelik sözden çabuk öğrenir, sonra tutar. Tutmasaydı kedinin yanında uzun süre alçak sesle konuşan bir süre sonra normal sayılırdı.
- Mikrofon kapatılıp açılınca ya da başka bir mikrofona geçilince (ses 0,15 saniyeden uzun kesilince) eski düzeyle başlar ve yeniden öğrenir.
- Ayarlardaki düğmeyle bulunan seviye bunun yerine geçer.

Ölçümler, sohbet gibi 3 saniye söz ve 4 saniye susmayla:

| Durum | Sonuç |
|---|---|
| 12 konuşmacı, normal konuşması -46 ile -10 dB arasında yedi mikrofon, 40 saniye sonra | 84 denemenin 79'unda normalden en çok 4,5 dB uzak (ayarsız 18 dB'e kadar) |
| Bir dakika normal, sonra dört dakika 12 dB alçak konuşma | Alçak konuşma en çok 4 dB yüksek sayılır |
| Bir dakika normal, sonra yarım dakika bağırma | Normal konuşma en çok 1,5 dB alçak sayılır; kısık mikrofonda 10 dB, bir dakika normal konuşunca 3,5 dB |
| Fısıltı, tuş sesi, nefes, masaya vurma, vantilatör, şebeke uğultusu (40'ar saniye) | Hiç değişmez |
| Oyunun dört müziği hoparlörden mikrofona -48 ya da -38 dB sızarken birer dakika | En çok 3 dB |

Yanıldığı yerler: oyuncu hiç konuşmadan odada başka biri uzun süre konuşursa onun sesi öğrenilir ve oyuncunun ilk 20-40 saniyesi fazla yüksek sayılır. Odaya bağırarak giren (ilk sözlerinin çoğu bağırma olan) uzun süre alçak sayılır; mikrofonunu kapatıp açması yeter. Ölçümler kayıtlı seslerle yapıldı, gerçek mikrofonlarla henüz denenmedi.

## Hoparlörle oynayan

Hoparlörle oynayanın mikrofonu arkadaşlarının sesini de duyar. Ayırt edilmezse arkadaşı kendi sözünü geri işitir, kedi aynı sözü iki kişiden duyar. `VoiceLeak` bunu önler:

- Oyunun ana hattında çalan sesin düzeyini her karede okur. Mikrofondaki hızlı iniş çıkışlar 40-400 ms önce çalınanı izliyorsa ses sızıyordur. Kulaklıkta izlemez, o zaman hiçbir şey yapmaz.
- Sızarken, çalınan sesin her düzeyinde mikrofona ne kadar geldiğini öğrenir. O kadar gelen ses konuşma sayılmaz, üstüne çıkan oyuncunun sözüdür.
- Bas-konuş basılıyken karışmaz. `hear_self` açıkken kapalıdır.

Ölçümler: 12 konuşmacının kayıtlarından ikişer dakikalık sohbetler, oda yankısıyla; ilk 40 saniye sayılmadı.

| Durum | Oyuncu susarken mikrofon açık | Oyuncunun duyulmayan sözü |
|---|---|---|
| Kulaklık (beş durum: sohbet, üst üste konuşma, müzik, vantilatör, kısık ses) | değişmedi, en çok %2 | değişmedi, en çok %1 |
| Hoparlör, mikrofona 30 dB düşerek geliyor | değişmedi, %5: sızan ses çoğunca zaten duyulmayacak kadar kısık | %1 |
| 20 dB düşerek geliyor | %32 yerine %0 | %3 |
| 10 dB düşerek geliyor | %45 yerine %0,3 | %16 |
| 10 dB düşerek geliyor, arkada müzik var | %31 yerine %4 | %10 |
| Mikrofonda oyuncu kadar yüksek | %45 yerine %1 | %29 |
| Bluetooth gibi 250-350 ms geç çalan hoparlör | %43 yerine %1 | %5 |

Duyulmayan sözlerin hepsi arkadaş konuşurken söylenenlerdir. Gerçek ses sürücüsü ve sanal ses kartıyla da denendi: 25 saniyelik sohbetten sonra arkadaşın sesi geri gitmedi, oyuncunun sözü duyuldu. Gerçek hoparlör ve mikrofonla henüz denenmedi.

## Perde ölçümü

Bilinen perdeyle üretilmiş iki ses (110 ve 210 Hz) ve dört oran (0,70-1,45). Bozulma, olması gereken sese göre ortalama tayf farkıdır; küçük olan iyidir.

| Yöntem | Gecikme | Bozulma |
|---|---|---|
| `AudioEffectPitchShift`, varsayılan (2048) | 40-43 ms | 2,4-2,9 dB |
| `AudioEffectPitchShift`, 512 | 10-11 ms | 1,9-2,5 dB |
| `VoicePitchShifter`, 24 kHz ve sıkıştırma dahil | 5-19 ms | 0,6-1,9 dB |

Hazır efekt 512'de hızlıdır ama kalın seslerde pürüzlenir. Ayrıca perde tam 1,0 iken devre dışı kaldığından, boy değişirken gecikmesi sıçrar.

## Cüce ve dev sesi

Boy sınırı yok: herkes cüceye inip (0,50 m) bir kişiyi deve çevirebilir (beş kişide 7,25 m). `Tuning.VOICE_PITCH` bu uçlarda perdeyi 1,80 ve 0,45 kat yapar.

`VoicePitchShifter` perdeyle birlikte formantları (ağız boşluğunun sesini, yani ünlüleri birbirinden ayıran tınıyı) da aynı oranda kaydırır. 0,70-1,45 arasında bu sorun değildir. Formantlar çok kayınca ünlüler birbirine karışır: Smith ve arkadaşlarının ölçümünde (JASA 117, 2005, s. 305-318) formantlar yaklaşık 0,6 katın altına inince ya da 2,8 katın üstüne çıkınca ünlüleri tanıma yarıya düşüyor. Dev sesindeki 0,45 kat bu sınırın altındadır. Cüce sesindeki 1,80 kat sınırın içindedir; orada ayırma yalnızca pay bırakır.

Bu yüzden perde 0,70-1,45 aralığının dışına çıkınca iş `VoiceGrainShifter`'a geçer (`voice/voice_grain_shifter.gd`, PSOLA yöntemi). Perde `Tuning`'in istediği kadar kayar, formantlar ise onu ancak onda bir üsle izler (`VoiceRules.formant_ratio`):

| Boy | Perde | Formant |
|---|---|---|
| 0,50 m | 1,80 kat | 1,48 kat |
| 1,00 m | 1,45 kat | 1,45 kat |
| 2,70 m | 0,70 kat | 0,70 kat |
| 7,25 m | 0,45 kat | 0,67 kat |

Dev, 2,70 m'lik oyuncudan yaklaşık yedi buçuk yarım ses daha kalın konuşur ama ünlüleri 2,70 m'dekine yakın kalır. `Tuning`'deki sayılara dokunulmadı.

Ölçümler (24 kHz; dört gerçek konuşmacı ve üç yapay ses, 81-295 Hz):

- Perde, her seste ortanca olarak hedefin yüzde 1,2 içinde. Ötümlü ses dilimlerinin yüzde 85-98'i hedefin yüzde 5 içinde.
- Formantlar gerçek konuşmalarda devde 0,65-0,69 kat (hedef 0,67), cücede 1,48-1,67 kat (hedef 1,48).
- Ses düzeyi girişin en çok 2 dB altında.
- Bilinen sesle karşılaştırma (yukarıdaki bozulma ölçüsü): 2,0-4,2 dB. Aynı işi çevrimdışı ve gecikme sınırı olmadan yapan Rubber Band aynı seslerde 1,9-4,4 dB.
- Söz bilgisi korunuyor: 91 kelimelik İngilizce okuma, formant kayması geri alınıp konuşma tanıyıcıya verildi. Hata oranı işlenmemiş seste yüzde 30, dev sesinde yüzde 33, cüce sesinde yüzde 31.
- Gecikme devde 35 ms, cücede 24 ms (normal boylarda 5-19 ms). İşlemci yükü bulut makinesinde konuşulan saniye başına yaklaşık 15-20 ms.

İki yöntem arasındaki geçiş (boy 1,00 m ya da 2,70 m'yi geçerken) bir blok (20 ms) sürer; ses kesilmez, çıtırtı olmaz. Ötümsüz seslerde (s, ş, f) yalnızca formant değişir.

Kulakla deneme: örnek dev sesini bir kişi dinledi ve sözü anladı. Daha geniş bir dinleme denemesi yapılmadı; anlaşılırlık bunun dışında yukarıdaki ölçümlere ve kaynak gösterilen çalışmaya dayanıyor.

## Deneme

- `voice/demo/voice_demo.tscn`: kulaklıkla kendi sesini dinle; boy, uzaklık ve duvarı değiştir.
- `godot --headless --path . res://voice/tests/voice_tests.tscn`: hesaplar, perde ve papağan; tek süreçte bir host ve iki istemci.
- `godot --headless --path . res://voice/tests/session_tests.tscn`: gerçek oda (`Net`), iki ayrı istemci süreci. Biri kötü ağdan bağlanır (80-110 ms gecikme, %5 kayıp).

## Canlı ölçüm

Linux'ta sanal mikrofon ve gerçek ses sürücüsüyle, ağ olmadan: ağızdan kulağa yaklaşık 120 ms, kayıp blok yok. Bunun 60 ms'i ağ dalgalanmasına karşı tampondur. Gerçek mikrofonla ve gerçek Windows'ta henüz ölçülmedi.

Godot'nun Windows sürümü Wine'da, sanal mikrofonla denendi: mikrofon açılıyor (WASAPI, 48 kHz), bağlantısı koparılınca üç saniyede geri geliyor.

`session_tests.tscn` ağ dahil ölçer (ses sürücüsünün gecikmesi hariç): düz ağda çoğunlukla 70-110 ms, kötü ağda 130-230 ms, kesinti en çok %4. Konuşma, dinleyen hazır olunca başlar. Makinenin takıldığı süre gecikmeden ve kesintiden düşülür.

## Bilinen sınırlar

- Mikrofonda güçlü şebeke uğultusu varsa cüce ve dev sesinde perde bazı anlarda kaymaz. Uğultulu tek kayıtta dev sesinin ötümlü dilimlerinin yarısı hedefin yüzde 5 içindeydi. Konuşmadan 20 dB alçak uğultu iki temiz kaydı bozmadı.
- Hoparlörden sızan ses oyuncunun sesinden çıkarılmaz, yalnızca konuşma sayılmaz. Arkadaşı konuşurken söze giren, sesi hoparlörünkinden yüksek değilse duyulmaz; duyulursa arkadaşının sesi de altından gider. İlk 10-25 saniyelik sohbette, daha öğrenmemişken, ses geri gider. En iyisi kulaklık ya da bas-konuş.
- Konuşma, gönderen makinede bir çekirdeğin yaklaşık %4-7'sini kullanır (bulut makinesinde ölçüldü).
