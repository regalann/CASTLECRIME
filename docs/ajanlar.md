# Ajan listesi

Altısı baştan istenen, dokuzu eklenen ajanlar. Mimari masası ayrıca ortak temeli tutar. "Dalga", işin başlama sırasıdır: 2. dalga 1.'nin çıktısına yaslanır, ama beklerken yapabileceği iş "Hemen" sütunundadır.

| Kimlik | Ad | Klasör | Kapsam | Bağlı olduğu | Hemen | Dalga |
|---|---|---|---|---|---|---|
| `ag` | Çok Oyunculu | `net/` | Host/istemci, lobi, katılma-ayrılma, eşitleme, Steam | yok | İki oyunculu ENet bağlantısı, boyların eşitlenmesi | 1 |
| `seslisohbet` | Sesli Sohbet | `voice/` | Mikrofon, yakınlık, boya göre perde, konuşma şiddeti ölçümü | ag | Tek makinede kayıttan perde denemesi: gecikme ve kalite | 1 |
| `fizik` | Fizik | `player/` | Yürüme, koşma, çömelme, boyla değişen çarpışma gövdesi, eşya fiziği | yok | Boyu değişen oyuncu gövdesi ve hareketi | 1 |
| `gameplay` | Gameplay | `gameplay/`, `core/tuning.gd` | Boy aktarımının kullanımı, kontroller, kamera, denge | fizik | Tuş düzeni, birinci şahıs kamera, aktarım akışı | 1 |
| `mantik` | Mantık | `rules/` | Gün, hedef, para, gürültü sayacı, kayıt | yok | Gün akışı ve sayaç, testleriyle | 1 |
| `seviye` | Seviye Tasarımı | `levels/` | Şato planı, odalar, eşya ve saklanma yerleşimi | fizik | Kat planı ve gri kutularla ilk kat | 1 |
| `assetler` | Assetler | `assets/` | Karakter, eşya ve mobilya modelleri, lisans listesi | gorseller | CC0 kaynak taraması ve asset listesi | 1 |
| `test` | Test ve Kalite | `tests/` | Otomatik testler, 5 oyunculu denemeler, performans, hata listesi | hepsi | Test düzeni ve headless çalıştırma betiği | 1 |
| `yapayzeka` | Kedi ve Şato Sahibi | `ai/` | Kedi ve sahibin duyma, görme, arama, kovalama davranışı | seviye, mantik | Gri kutu odada kedi durum makinesi | 2 |
| `etkilesim` | Eşya ve Etkileşim | `interact/` | Alma, bırakma, envanter, süt, kapı, saklanma yerleri, zindan | fizik, ag | Etkileşim arayüzü ve eşya veri biçimi | 2 |
| `gorseller` | Görseller | `visuals/` | Sanat yönü, ışık, malzeme, efekt | seviye | Renk paleti ve tek odalık ışık denemesi | 2 |
| `animasyon` | Animasyon | `animation/` | Yürüyüş, uzama-kısalma, kedi ve sahip hareketleri | assetler, fizik | İskelet standardı ve animasyon listesi | 2 |
| `ses` | Ses ve Müzik | `audio/` | Adım, ortam, kedi, sahip sesleri, müzik, ses yolları | yok | Ses listesi, CC0 kaynaklar, ses yolu düzeni | 2 |
| `hud` | HUD | `ui/` | Sayaç, hedef, süre, boy göstergesi, uyarılar, menüler, ayarlar, dil | mantik | Sahte sinyallerle gösterge ekranı | 2 |
| `yayin` | Yayın ve Depo | `.github/`, `tools/` | Git düzeni, otomatik derleme, Windows paketi, Steam sayfası | depo erişimi | Derleme ayarı ve arkadaş için kurulum notu | 2 |

`seslisohbet` oyuncu mikrofonuyla, `ses` oyunun kendi sesleriyle ilgilenir; ses yolu adlarını `ses` belirler. Şu anki iki sınır durumu: saklanma yerinin davranışı `etkilesim`, konumu `seviye` işidir; sayacın hesabı `mantik`, görünümü `hud` işidir.

## Birinci hedef: oynanabilir küçük parça

Tek oda, iki oyuncu, boy aktarımı, perdesi değişen konuşma, yüksekte bir eşya, gürültü sayacı. Bu eğlenceli değilse gerisini büyütmeden önce onu düzeltiriz. Sonra sırayla: kedi ve süt; şato sahibi ve saklanma; tam gün ve şato; beş oyuncu ve yayın.
