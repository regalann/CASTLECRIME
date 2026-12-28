# Testler

```
tests/run.sh             # hepsi
tests/run.sh transfer    # dosya veya fonksiyon adında "transfer" geçenler
```

Betik Godot 4.8'i `GODOT` değişkeninde, PATH'te ve önbellekte arar; Linux'ta bulamazsa indirip doğrular. Hata varsa 0'dan farklı kodla çıkar, 300 saniyeyi aşarsa durur (`TEST_TIMEOUT` ile değişir). Windows'ta Git Bash içinde `GODOT=/c/yol/Godot_console.exe tests/run.sh` ile çalıştır.

## Kendi klasörüne test eklemek

Adı `test_` ile başlayan her `.gd` dosyası kendiliğinden bulunur, kayıt gerekmez. Testlerini kendi klasöründe tut, örneğin `net/tests/test_lobby.gd`:

```gdscript
extends TestCase

func test_player_falls() -> void:
	var player := preload("res://player/player.tscn").instantiate()
	add_child(player)
	await frames(30)
	check("oyuncu düşüyor", player.position.y < 0.0)
```

- `check(açıklama, koşul)`, `equal(açıklama, gelen, beklenen)`, `near(açıklama, gelen, beklenen, tolerans)`, `await frames(n)`.
- Her `test_` fonksiyonu temiz bir örnekle çalışır. Hazırlık için `before_each`, temizlik için `after_each`.
- Test sırasında motorun yazdığı her hata testi düşürür. Hiç kontrol yapmayan test de düşer.

### Test sahnesi

Kendi sürecini isteyen testler (örneğin ağ) sahne olabilir. Adı `_tests.tscn` ile biter; iş bitince `get_tree().quit(0)`, hata varsa `quit(1)` çağırır. Motor hatası yazarsa da kalır. Sahneler aynı anda çalışır, bu yüzden her biri kendi ağ portunu kullanır.

## Herkes için çalışan kontroller

`test_project.gd` yeni dosyaları kendiliğinden kapsar: her betik derlenir, her sahne tek başına hatasız açılır, 20 MB üstü dosya ve e-posta/gizli anahtar yoktur. `addons/` bunların dışındadır.

Bulunan sorunlar: [HATALAR.md](HATALAR.md).
