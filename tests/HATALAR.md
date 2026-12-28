# Hata listesi

Durum: açık, düzeltildi, istenen davranış. Düzeltilen satır silinmez, durumu değişir.

| No | Masa | Durum | Sorun | Nasıl görülür |
|---|---|---|---|---|
| 1 | `gameplay` | açık (denge sorusu) | Normal konuşma şato sahibini çok çabuk uyandırıyor. Beş kişi yürürken biri aralıksız konuşursa 40 saniyede, beşi birden konuşursa 12 saniyede uyanıyor. Soygun 10 dakika ve oyunun komikliği konuşmaya dayanıyor. | `tests/run.sh noise_meter` çıktısındaki tablo |
