# Hata listesi

Durum: açık, düzeltildi, istenen davranış. Düzeltilen satır silinmez, durumu değişir.

| No | Masa | Durum | Sorun | Nasıl görülür |
|---|---|---|---|---|
| 1 | `gameplay` | düzeltildi (PR 4) | Normal konuşma şato sahibini çok çabuk uyandırıyor. Beş kişi yürürken biri aralıksız konuşursa 40 saniyede, beşi birden konuşursa 12 saniyede uyanıyor. Soygun 10 dakika ve oyunun komikliği konuşmaya dayanıyor. Yeni sayılarla 100 ve 20 saniye. | `tests/run.sh noise_meter` çıktısındaki tablo |
| 2 | `seviye` | düzeltildi (PR 6) | Şato testi, önceki şatonun gezinme haritasına soru sorduğu için bütün takımla birlikte kalıyordu. Artık `navigation_ready` bekleniyor. | `tests/run.sh test_castle` |
| 3 | `seslisohbet` | düzeltildi (PR 100) | Ses testi sabit ağ portu (47613) kullanıyordu; aynı makinede iki takım birlikte çalışınca biri "Couldn't create an ENet host" ile kalıyordu. | İki kopyada aynı anda `tests/run.sh voice_tests` |
| 4 | `ses` | düzeltildi (PR 41) | `audio/tests/test_sound_in_game.gd` ara sıra kalıyordu: "ararken terlikleri duyulur". Sekiz saniyelik sabit süre yavaş makinede yetmiyordu. | Yüklü makinede `tests/run.sh test_sound_in_game` |
| 5 | `yayin` | düzeltildi (PR 42) | GitHub'daki "Windows paketi" denetimi, oyun aniden kapatılırken çalan sesler yüzünden "resources still in use at exit" satırıyla kalıyordu. Oyuncuya zararı yoktu, denetim yanlış alarm veriyordu. | Ana dalın `d0f0a50` koşusu |
| 6 | `yapayzeka` | düzeltildi (PR 38) | `ai/tests/test_two_machines.gd` yüklü makinede bazen kalıyordu: arkadaş soyguna sonradan girince kedinin ya da askerin yeri iki makinede 0,9 m'ye kadar ayrışıyordu. Test değişti, sonraki 24 tam koşunun hiçbirinde kalmadı. | Tam takım koşarken `tests/run.sh test_two_machines` |
| 7 | `ag` | düzeltildi (PR 36, PR 61) | `net/tests/test_net_movement.gd` GitHub'ın yavaş makinelerinde kalıyordu: hareket testi (3,1 m ilerleme, 0,45 m sıçrama) ve rüzgâr testi (22,7 m). Sabit süre yerine artık sonuç bekleniyor. | GitHub'daki "Testler" koşuları |
| 8 | `hud` | düzeltildi (PR 47) | `test_toasts_wait_in_line_but_owner_goes_first` tek başına çalışınca kalıyordu. Oyunda gecikme yoktu: test fizik karesi bekliyordu, uyarı ise çizim karesinde ilerliyor. | `tests/run.sh test_toasts_wait` |
| 9 | `seviye`, `gorseller` | bilgi | Birinci şatonun çizim yükü (ekran kartsız makinede, 1280x720): PR 45'ten önce 1750-2430 çizim çağrısı ve 508-655 bin üçgen, sonra 1470-2070 çağrı ve 428-549 bin üçgen. Süslerden (PR 79, 88) sonra 1560-2260 çağrı ve 457-579 bin üçgen. 38 ışık, 6'sı gölgeli. Kare hızı gerçek ekran kartında ölçülmedi. | Tek oyuncuyla avlu, salon, mutfak ve hazine odasında `Performance` sayaçları |
| 10 | `seslisohbet` | düzeltildi (PR 59) | Papağan sesi testi ara sıra 240,98 Hz ölçüyordu (beklenen 257,55). Kayan papağan değil testteki konuşandı: 7,25 m'den 1,40 m'ye inince perdesi oturmadan konuşmaya başlıyordu. | `TEST_JOBS=1 tests/run.sh voice_tests`, birkaç kez |
| 11 | `etkilesim` | düzeltildi (PR 71) | Serbest kalan arkadaş hücrede dururken yeni yakalanan aynı noktaya konuyordu, ikisi birbirini itiyordu. | `tests/run.sh test_main_scene`, makine doluyken |
| 12 | `ag` | düzeltildi (PR 83) | 10 saniyeden kısa kesintide oyuncu düşebiliyordu: yerel ağda 5 saniyede, yavaş ağda bazen 15 saniyede. `net/tests/test_net_blackout.gd` bu yüzden tam takımda bir kez kaldı. | `tests/run.sh test_net_blackout` |
| 13 | `oynanis` | düzeltildi (PR 69) | `test_campaign` yarıda kesilirse kayıt dosyası kalıyor, sonraki koşu 5. günden başlayıp yanlış yerde kalıyordu. Test artık önce eski kaydı siliyor. | Testi yarıda durdurup yeniden başlatmak |
| 14 | `ag` | düzeltildi (PR 77) | Host'un ağı 1 saniye kesilince oda kapanıyor, herkes oyundan atılıyordu (Godot 4.8 hatası, godot#115890). Artık kendi bağlantımız kullanılıyor. | Beş oyunculu soygunda host'un gönderdiği paketleri 1 saniye düşürmek. Eski ana dal `b3b7ec3` kalıyor, yenisi `0606697` geçiyor. |
| 15 | `oynanis` | düzeltildi (PR 78) | Yakalanan oyuncu oyundan çıkıp girince zindan yerine başlangıç yerine konuyor, kurtuluyordu. | `tests/run.sh test_main` |
| 16 | `oynanis` | düzeltildi (PR 78) | `test_giant_leaves_during_the_heist` ara sıra kalıyordu. Arkadaşın yerleşme isteği soygun başladıktan sonra ulaşıyor, onu başlangıca geri koyuyordu. | Süzgeç `test_giant_leaves`, dört kopya yan yana |
| 17 | `etkilesim` | düzeltildi (PR 81) | Host, istemcinin şatosu kurulurken çıkarsa `interact/interaction.gd` bağlantı yokken çağrı yolluyordu. Oyunu etkilemiyor, motor hatasını sayan testleri düşürebiliyordu. | Şato kurulurken host'u kapatmak |
| 18 | `ag` | düzeltildi (PR 83) | `net/tests/test_net_movement.gd` yüklü makinede "istemci eşyayı itti: 0.8 m" satırında kalabiliyordu (sınır 1,0 m). Yeni bağlantıdan (PR 77) önce de vardı. | Süzgeç `test_five_players`, dört kopya yan yana |
| 19 | `oynanis` | düzeltildi (PR 85) | `interact/tests/test_van_door.gd` tam takımda bir kez "lambası yandı" satırında kaldı. Oyunda sorun yoktu: test fizik karesi bekliyordu, lamba çizim karesinde yanıyor. | `TEST_FPS=15 tests/run.sh test_van_door` |
| 20 | `animasyon`, `ses`, `oynanis`, `gorseller` | düzeltildi (PR 86-89) | Saniyede 15 kareyle koşunca 8 test kalıyordu. Biri oyunda da görünen hataydı: yavaş bilgisayarda kısa bacaklıların ayağı sıçrıyor, cüce fazladan adım sesi çıkarıyordu. Ötekiler testin beklemesindendi. | `TEST_FPS=15 tests/run.sh dosya_adı` |
| 21 | `ses` | düzeltildi (PR 97) | Mısır, bisküvi ve balık yere konunca ses çıkmıyor, motor hatası düşüyordu: "Bilinmeyen ses: item/pour_biscuit". Yalnızca sütün sesi vardı. | `tests/trial.sh 9`, ya da 2, 6, 7 veya 9. şatoda yemi yere koymak |
| 22 | `mantik`, `test` | düzeltildi (PR 106) | Aynı makinede iki test takımı yan yana çalışınca kural testleri kalıyordu: ağ portu da `user://` altındaki kayıt adı da ortaktı. Artık her test dosyasının `user://` klasörü de ayrı (`tests/run.sh`, Linux). | İki kopyada aynı anda `tests/run.sh rules/` |
| 23 | `oynanis` | düzeltildi (PR 102) | Sandığın içinden bakınca kapağın kilidi görüşün ortasını kapatıyordu. | Sandığa girmek |
| 24 | `ag`, `yayin` | düzeltildi (PR 103) | Farklı paketi açan iki oyuncu uyarılmadan aynı odaya giriyor, katılan hiçbir eşyayı alamıyordu. Artık odaya giremiyor ve nedenini görüyor. | İki farklı zip'le aynı odaya girmek |
| 25 | `ag` | düzeltildi (PR 116) | `net/tests/test_net_blackout.gd` içindeki `test_alive_without_a_body` GitHub'da bir kez kaldı: "oyuncu host'un yaşadığını biliyor: -19.97". Oyunda sorun yoktu: test, host'un ilk haberi oyuncuya varmadan soruyordu. | Yavaş makinede `tests/run.sh test_net_blackout` |
| 26 | `ag` | düzeltildi (PR 122) | `test_net_blackout.gd` içindeki `test_short_blackout` bir kez kaldı: "istemci de odada kaldı: beklenen false, gelen true". Oyunda sorun yok: oyuncu listesinin paketi kayboldu, test istemcinin odaya girdiğini görmeden ağı kesti, istemcinin 10 saniyelik giriş süresi doldu. İncelerken bulunan oyun hatası da düzeldi: girer girmez kopan oyuncu 30 saniye içinde dönerse eski yerini ve boyunu alamıyordu. | 12. satırdaki beklemeyi silip `tests/run.sh test_net_blackout` |
| 27 | `gorseller` | düzeltildi (PR 129) | Bir kez çıkan parçacıklar (toz, yıldız, para, konfeti, su sıçraması) bitince sahneden silinmiyordu. Beş oyunlu denemede saniyede bir düğüm birikti, on dakikalık soygunda 600 eder. Godot parçacığı açık doğurur; açıkken yeniden başlatılınca `finished` sinyali hiç gelmez, silen satır çalışmaz. | `tests/trial.sh 1 --nights=4 --time=15 --pranks` |
| 28 | `gorseller` | düzeltildi (PR 129) | `visuals/tests/test_effects.gd` içindeki `test_the_owner_lifts_the_caught_thief_in_a_sack` GitHub'da bir kez kaldı: "çuval sahibin ellerinde değil". Oyunda sorun yoktu: test, sahibin görüntüsü yeni yerine varmadan yakalatıyordu. | İlk fizik karesi bakıştan hemen önceki kareye denk gelince |
| 29 | `ag` | düzeltildi (PR 128, PR 142) | `test_net_movement.gd` içindeki `test_five_players_move_and_items` GitHub'da üç kez kaldı: "koşan arkadaş ilerliyor: 0.0 m". Oyunda sorun yoktu: ilkinde izleyen süreç o bir saniyede işlemci bulamayınca yolu ölçemiyordu, sonrakilerde koş emri kötü ağda kaybolunca koşu ölçümden geç başlıyordu. | İzlerken izleyeni 1,1 saniye dondurmak ya da koş emri giderken ağı 1,2 saniye kesmek |
| 30 | `seslisohbet` | düzeltildi (PR 140) | `voice/tests/session_tests.gd` GitHub'da bir kez kaldı: "kötü ağda gecikme 450 ms altında", ölçülen 844 ms. Oyunda sorun yoktu: dinle isteği kötü ağda kaybolunca dinleyen, konuşma başladıktan sonra kulak veriyordu ve bu bekleme sesin gecikmesi sayılıyordu. | Dinle isteği giderken ağı 0,6 saniye kesmek |
| 31 | `fizik`, `ag` | düzeltildi (PR 142, PR 143) | `interact/tests/test_pranks_net.gd` içindeki `test_the_lid_between_two_machines` GitHub'da bir kez kaldı: "host kimseyi geri çekmedi: beklenen 1, gelen 2". Oyunda da görülüyordu: saklanan, girdiği yere çıkarken orada arkadaşı duruyorsa hızlı bağlantıda dört kez geri çekiliyor, 0,15 saniye titriyordu. Motor iç içe gövdeyi bir adımda yarım metre dışarı itiyor, host bunu fazla hızlı buluyordu. | `Hiding._prank` içinde `_burst_out` ile `fling` arasına `OS.delay_msec(40)` koymak |

## Elle yapılan denemeler

| Tarih | Ana dal | Deneme | Sonuç |
|---|---|---|---|
| 28 Aralık | `d0f0a50` | Beş penceresiz oyun, 90 saniyelik soygun, rastgele hedefler | Eşyalar, boylar, kapılar, kedi ve sahip beş makinede aynı. Betik hatası yok. Kare süresi en kötü 30 ms. |
| 28 Aralık | `d4a3d95` | Aynı deneme, iki kez | İkinci koşuda her şey santimetresine kadar aynı. İlk koşudaki 0,2-0,4 m yükseklik farkı oyundan değil denemedendi: betik zıplama tuşunu basılı bırakıyordu. |
| 28 Aralık | `763aa8b` | Dört cüce (0,50 m) ve bir dev (7,22 m) ile 54 saniyelik soygun | Boy aktarımı 7 saniyede bitti, toplam boy 9,250 m'de kaldı. Boylar, eşyalar, kapılar, oyuncular ve kedi beş makinede aynı. Sahibin yeri 2,4 m farklı göründü: o yürürken host'un ölçümü 0,8 saniye geç alındı. Kare süresi en kötü 42 ms. |
| 28 Aralık | `2e38ea2` | Dört cüce ve bir dev, 48 saniye | Boylar, eşyalar, kapılar, oyuncular, kedi ve sahip beş makinede aynı. |
| 28 Aralık | `0606697` | Aynı deneme, ortasında host'un ağı 1 saniye kesik | Kimse düşmedi, sonunda beş makine aynı. Aynı kesinti eski bağlantıda odayı kapattı. |
| 28 Aralık | `4a9e70a` | Beş oyun, günü şoför kapısından bitirmek | Hedef dolmadan kapı gün bitirmedi. Dolunca konuk oyuncu bitirdi, beşi de sonuç ekranına geçti. |
| 28 Aralık | `20441dd` | Dört cüce ve bir dev, 60 saniye, ortasında host'un ağı 8 saniye kesik | Kimse düşmedi. Boylar, eşyalar, kapılar, oyuncular, kedi ve sahip beş makinede aynı. Kare süresi en kötü 50 ms. |
| 28 Aralık | `94fb3ac` | `tests/trial.sh`: on şatonun hepsi | Kimse düşmedi, beş makine hepsinde aynı. 9. şatoda ses hatası çıktı (21 numara). |
| 28 Aralık | `94fb3ac` | 1, 5, 8 ve 10. şatolar: dört cüce bir dev, ortasında 8 saniyelik kesinti | Hata yok, beş makine aynı. |
| 28 Aralık | `b54c991` | 6-10. şatolar kötü internette: 80-110 ms gecikme, %5 kayıp | Hata yok, beş makine aynı. |
| 28 Aralık | `d5ade39` | 1, 2, 5, 6, 7 ve 9. şatolar: dolapta nefes tutmak, kapağı aralamak, sahibin yüzüne çarpmak | Hata yok, beş makine aynı. 2 ve 5'te oyuncular 90 saniyede 43 kez saklandı. |
| 28 Aralık | `7a4f7d0` | On şatonun hepsi, Windows paketinden önce | Hata yok, beş makine aynı. |
| 28 Aralık | `5df50e4` | 1, 4 ve 7. şatolar; 2. şatoda beşi hep birbirine sataştı (`--pranks`) | Hata yok, beş makine aynı. 2. şatoda bir dakikada 31 itme oldu, kimse duvara girmedi. |
| 28 Aralık | `f9696a6` | 3 ve 6. şatolar, `--pranks`: şakaların hareketleri, yıldızları ve çift görmesiyle | Hata yok, beş makine aynı. İki dakikada 87 itme, bir sersemleme. |
| 28 Aralık | `17abf78` | 2 ve 8. şatolar `--pranks`, 1 ve 7. şatolar 90 saniye: saklananın kapağını tutmak ve zorlamak, uyanık sahibin kafasına eşya atmak | Hata yok, beş makine aynı. Kapak dört kez tutuldu, sahip dört kez sersemledi. |
| 28 Aralık | `c014790` | On şatonun hepsi, Windows paketinden önce | Hata yok, beş makine aynı. En uzun kare 50 ms. |
| 28 Aralık | `c014790` | 1 ve 8. şatolar kötü internette `--pranks`; 4. şato dört cüce bir dev, `--pranks` | Hata yok, beş makine aynı. |
| 28 Aralık | `b19dbc6` | 2, 5, 6, 8, 9 ve 10. şatolar: biri 2,40 m olup yüksek kollara uzandı, biri 1,30 m olup ince sesiyle vitrini çatlattı | Hata yok, beş makine aynı. Kümes sürgüsü çekildi, sesli kapı açıldı. |
| 28 Aralık | `b19dbc6` | Oyunlar kapanmadan beş gece üst üste (`--nights=5`, `--pranks`), 1 ve 2. şatolar arasında gidip gelerek | Kimse düşmedi, her gece temiz başladı, beş makine aynı. Parçacıkların birikmesi bulundu (27 numara). |
| 28 Aralık | `b19dbc6` + PR 126, 127 | 3 ve 6. şatolar, `--pranks` | Hata yok, beş makine aynı. |
| 28 Aralık | `e575a08` | Bütün bir akşam: oyunlar kapanmadan on iki gece, on şatonun hepsi, zafer ekranı, yeniden 1. ve 2. şato | Kimse düşmedi, her gece temiz başladı, beş makine aynı. 2. şatoya dönünce düğüm sayısı 3055'ten 3061'e, bellek 176 MB'tan 190 MB'a çıktı. |
| 28 Aralık | `e575a08` | 3 ve 4. şatolar, kötü internette üç gece üst üste, `--pranks` | Kimse düşmedi, her gece temiz başladı, beş makine aynı. |
| 28 Aralık | `1ce6b5a` | On şatonun hepsi: kafadaki şişlikler kalktıktan sonra | Hata yok, beş makine aynı. En uzun kare 50 ms. |
| 28 Aralık | `abeccc4` | On şatonun hepsi: ganimet kamyonette yığılıyor, çalınanın yerinde kart kalıyor | Hata yok, beş makine aynı. En uzun kare 36 ms. |
| 28 Aralık | `eb78331` | 1-4. şatolar iki kişiyle (`--players=2`), kötü internette | Hata yok, iki makine aynı. |
| 28 Aralık | `4149976` | 5-10. şatolar iki kişiyle | Hata yok, iki makine aynı. |
| 28 Aralık | `4149976` + PR 136, 137 | 2, 5 ve 9. şatolar: yatağın altında, sandıkta ve perdede saklanan dışarıdan görünüyor. Ayrıca saklıyken oyundan düşen arkadaş | Hata yok, beş makine aynı. Düşenin başı ortada kalmadı. |
| 28 Aralık | `21dd001` + PR 137 | 1 ve 4. şatolar iki kişiyle, üç gece üst üste; soygunun ortasında ve sıradaki şato kurulurken bağlantı 8 saniye kesik | Kimse düşmedi, her gece temiz başladı, iki makine aynı. |
| 28 Aralık | `21dd001` + PR 137 | 7 ve 8. şatolar beş kişiyle, kötü internette iki gece üst üste; aynı iki yerde bağlantı 8 saniye kesik | Kimse düşmedi, her gece temiz başladı, beş makine aynı. |
| 28 Aralık | `f71dbce` | 1 ve 3. şatolar iki kişiyle, `--pranks`, çok uzak bağlantıyla: gidiş dönüş yaklaşık 430 ms, %5 kayıp | Hata yok, iki makine aynı. |
| 29 Aralık | `f71dbce` + PR 139-141 | 1 ve 6. şatolar. Ayrıca iki gerçek oyunla "Aranıyor" afişleri | Hata yok, beş makine aynı. Afiş arkadaş girince beliriyor, çıkınca iniyor; arabaya eşya atanın ödülü ertesi gün büyüyor. |
| 29 Aralık | `63e6c16` | On şatonun hepsi: soygunun ortasında bir arkadaşın oyunu birden kapanıyor, yeniden açıp dönüyor (`--rejoin`). 4. şatoda arkasından odaya hiç girmemiş biri de geliyor | Dönen de yeni gelen de hem girdiğinde hem gecenin sonunda herkesle aynı şeyi gördü. Hata yok. |
| 29 Aralık | `63e6c16` | 1 ve 6. şatolar iki kişiyle, kötü internette, `--rejoin` | Hata yok, iki makine aynı. |
| 29 Aralık | `63e6c16` | 10. şato tek gecede altı dakika, beşi de yakalanana kadar | Hata yok, beş makine aynı. 40 saklanma, 20 yakalanma, 15 kurtarma. |

Denenmeyenler: gerçek mikrofon, iki ayrı bilgisayar, internet üzerinden bağlantı, Steam, gerçek ekran kartı.
