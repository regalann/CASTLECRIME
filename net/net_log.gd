class_name NetLog
extends RefCounted
## Bağlantının başından geçenleri oyunun günlüğüne yazar. İki ev arasındaki sorunu ancak bu dosya anlatır: paketler
## host'a hiç mi varmadı, host mu almadı, sonradan mı koptu, yoksa gecikme mi yüksek.

## Testlerin çıktısı dolmasın diye ekransız çalışırken susar.
static var enabled := DisplayServer.get_name() != "headless"

## printerr, çünkü yayın sürümünde print'in yazdığı dosyaya ancak oyun kapanınca geçer.
static func write(text: String) -> void:
	if enabled:
		printerr("[ağ %s] %s" % [Time.get_time_string_from_system(), text])
