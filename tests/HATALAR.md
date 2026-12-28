# Hata listesi

Durum: açık, düzeltildi, istenen davranış. Düzeltilen satır silinmez, durumu değişir.

| No | Masa | Durum | Sorun | Nasıl görülür |
|---|---|---|---|---|
| 1 | `gameplay` | düzeltildi (PR 4) | Normal konuşma şato sahibini çok çabuk uyandırıyor. Beş kişi yürürken biri aralıksız konuşursa 40 saniyede, beşi birden konuşursa 12 saniyede uyanıyor. Soygun 10 dakika ve oyunun komikliği konuşmaya dayanıyor. Yeni sayılarla 100 ve 20 saniye. | `tests/run.sh noise_meter` çıktısındaki tablo |
| 2 | `seviye` | düzeltildi (PR 6) | Şato testi, önceki şatonun gezinme haritasına soru sorduğu için bütün takımla birlikte kalıyordu. Artık `navigation_ready` bekleniyor. | `tests/run.sh test_castle` |
| 3 | `seslisohbet` | açık (küçük) | Ses testi sabit ağ portu (47613) kullanıyor; aynı makinede iki takım birlikte çalışınca biri "Couldn't create an ENet host" ile kalıyor. | İki kopyada aynı anda `tests/run.sh voice_tests` |
| 4 | `ses` | düzeltildi (PR 41) | `audio/tests/test_sound_in_game.gd` ara sıra kalıyordu: "ararken terlikleri duyulur". Sekiz saniyelik sabit süre yavaş makinede yetmiyordu. | Yüklü makinede `tests/run.sh test_sound_in_game` |
| 5 | `yayin` | düzeltildi (PR 42) | GitHub'daki "Windows paketi" denetimi, oyun aniden kapatılırken çalan sesler yüzünden "resources still in use at exit" satırıyla kalıyordu. Oyuncuya zararı yoktu, denetim yanlış alarm veriyordu. | Ana dalın `d0f0a50` koşusu |
| 6 | `yapayzeka` | açık (ara sıra) | `ai/tests/test_two_machines.gd` yüklü makinede bazen kalıyor: arkadaş soyguna sonradan girince kedinin ya da askerin yeri iki makinede 0,9 m'ye kadar ayrışıyor. Tek başına 3 kez geçti. PR 38 testi değiştirdi, sonraki iki tam koşuda görülmedi. | Tam takım koşarken `tests/run.sh test_two_machines` |
| 7 | `ag` | düzeltildi (PR 36, PR 61) | `net/tests/test_net_movement.gd` GitHub'ın yavaş makinelerinde kalıyordu: hareket testi (3,1 m ilerleme, 0,45 m sıçrama) ve rüzgâr testi (22,7 m). Sabit süre yerine artık sonuç bekleniyor. | GitHub'daki "Testler" koşuları |
| 8 | `hud` | düzeltildi (PR 47) | `test_toasts_wait_in_line_but_owner_goes_first` tek başına çalışınca kalıyordu. Oyunda gecikme yoktu: test fizik karesi bekliyordu, uyarı ise çizim karesinde ilerliyor. | `tests/run.sh test_toasts_wait` |
| 9 | `seviye`, `gorseller` | bilgi | Birinci şatonun çizim yükü (ekran kartsız makinede, 1280x720): PR 45'ten önce 1750-2430 çizim çağrısı ve 508-655 bin üçgen, sonra 1470-2070 çağrı ve 428-549 bin üçgen. 24 ışık, 6'sı gölgeli. Kare hızı gerçek ekran kartında ölçülmedi. | Tek oyuncuyla avlu, salon, mutfak ve hazine odasında `Performance` sayaçları |
| 10 | `seslisohbet` | düzeltildi (PR 59) | Papağan sesi testi ara sıra 240,98 Hz ölçüyordu (beklenen 257,55). Kayan papağan değil testteki konuşandı: 7,25 m'den 1,40 m'ye inince perdesi oturmadan konuşmaya başlıyordu. | `TEST_JOBS=1 tests/run.sh voice_tests`, birkaç kez |
| 11 | `etkilesim` | düzeltildi (PR 71) | Serbest kalan arkadaş hücrede dururken yeni yakalanan aynı noktaya konuyordu, ikisi birbirini itiyordu. | `tests/run.sh test_main_scene`, makine doluyken |
| 12 | `ag` | açık (ara sıra) | `net/tests/test_net_blackout.gd` tam takımda bir kez kaldı: 7,5 saniyelik kesintide istemci odadan düştü. Tek başına 3 kez, sonraki dört tam koşuda da geçti. | Tam takım koşarken |
| 13 | `oynanis` | açık (küçük) | `test_campaign` yarıda kesilirse kayıt dosyası kalıyor, sonraki koşu 5. günden başlayıp yanlış yerde kalıyor. Etkileşim masası iki kez gördü, burada yeniden üretilmedi. | Testi yarıda durdurup yeniden başlatmak |

## Elle yapılan denemeler

| Tarih | Ana dal | Deneme | Sonuç |
|---|---|---|---|
| 28 Aralık | `d0f0a50` | Beş penceresiz oyun, 90 saniyelik soygun, rastgele hedefler | Eşyalar, boylar, kapılar, kedi ve sahip beş makinede aynı. Betik hatası yok. Kare süresi en kötü 30 ms. |
| 28 Aralık | `d4a3d95` | Aynı deneme, iki kez | İkinci koşuda her şey santimetresine kadar aynı. İlk koşudaki 0,2-0,4 m yükseklik farkı oyundan değil denemedendi: betik zıplama tuşunu basılı bırakıyordu. |
| 28 Aralık | `763aa8b` | Dört cüce (0,50 m) ve bir dev (7,22 m) ile 54 saniyelik soygun | Boy aktarımı 7 saniyede bitti, toplam boy 9,250 m'de kaldı. Boylar, eşyalar, kapılar, oyuncular ve kedi beş makinede aynı. Sahibin yeri 2,4 m farklı göründü: o yürürken host'un ölçümü 0,8 saniye geç alındı. Kare süresi en kötü 42 ms. |

Denenmeyenler: gerçek mikrofon, iki ayrı bilgisayar, internet üzerinden bağlantı, Steam, gerçek ekran kartı.
