# Hata listesi

Durum: açık, düzeltildi, istenen davranış. Düzeltilen satır silinmez, durumu değişir.

| No | Masa | Durum | Sorun | Nasıl görülür |
|---|---|---|---|---|
| 1 | `gameplay` | düzeltildi (PR 4) | Normal konuşma şato sahibini çok çabuk uyandırıyor. Beş kişi yürürken biri aralıksız konuşursa 40 saniyede, beşi birden konuşursa 12 saniyede uyanıyor. Soygun 10 dakika ve oyunun komikliği konuşmaya dayanıyor. Yeni sayılarla 100 ve 20 saniye. | `tests/run.sh noise_meter` çıktısındaki tablo |
| 2 | `seviye` | düzeltildi (PR 6) | Şato testi, önceki şatonun gezinme haritasına soru sorduğu için bütün takımla birlikte kalıyordu. Artık `navigation_ready` bekleniyor. | `tests/run.sh test_castle` |
| 3 | `seslisohbet` | açık (küçük) | Ses testi sabit ağ portu (47613) kullanıyor; aynı makinede iki takım birlikte çalışınca biri "Couldn't create an ENet host" ile kalıyor. | İki kopyada aynı anda `tests/run.sh voice_tests` |
