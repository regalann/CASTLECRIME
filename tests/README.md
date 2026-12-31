# Testler

```
tests/run.sh             # hepsi
tests/run.sh transfer    # dosya veya fonksiyon adında "transfer" geçenler
```

Betik Godot 4.8'i `GODOT` değişkeninde, PATH'te ve önbellekte arar; Linux'ta bulamazsa indirip doğrular. Hata varsa 0'dan farklı kodla çıkar, bir dosya 600 saniyeyi aşarsa durur (`TEST_TIMEOUT` ile değişir). Windows'ta Git Bash içinde `GODOT=/c/yol/Godot_console.exe tests/run.sh` ile çalıştır.

Her dosya kendi sürecinde çalışır, çekirdek sayısının yarısı kadarı aynı anda (`TEST_JOBS` ile değişir). GitHub dosyaları üç makineye böler (`TEST_PART=2/3` ikinci üçte biri çalıştırır); üçü birden yeşilse hepsi geçmiştir. Depo özel olduğu için dakikası sayılıdır: orada istek başına yalnız Windows paketi koşar, testler elle başlatılır (`.github/workflows/build.yml`). İsteği göndermeden önce ilgili testleri kendin çalıştır; hepsini birleştirmeden önce test masası çalıştırır. Bu yüzden testler dosya adı ve ağ portu paylaşmamalı. En uzun dosya toplam süreyi belirler; 60 saniyeyi aşanı bölmek herkesi hızlandırır. Gerçek zaman ölçtüğü için dolu makinede yanılan dosya `tests/solo.txt` listesine yazılır; o dosyalar sonda, tek başına çalışır. Kayıtlar `.godot/tests/` klasöründedir.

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

- `check(açıklama, koşul)`, `equal(açıklama, gelen, beklenen)`, `near(açıklama, gelen, beklenen, tolerans)`, `await frames(n)`, `await process_frames(n)`.
- `frames` fizik karesi bekler. `_process` içinde değişen bir şeye (ışık, yazı, görüntü) bakacaksan `process_frames` kullan; yoksa test yalnızca yüklü makinede, ara sıra kalır.
- Ara sıra kalan bir testi her seferinde görmek için: `TEST_FPS=15 tests/run.sh dosya_adı`. Her çizim karesine dört fizik karesi düşer. Oyun saati gerçek saatten hızlı aktığı için ağ ve sesli sohbet testleri bu kipte kalabilir, onlar için kullanma.
- Her `test_` fonksiyonu temiz bir örnekle çalışır. Hazırlık için `before_each`, temizlik için `after_each`.
- Test sırasında motorun yazdığı her hata testi düşürür. Hiç kontrol yapmayan test de düşer.

### Test sahnesi

Kendi sürecini isteyen testler (örneğin ağ) sahne olabilir. Adı `_tests.tscn` ile biter; iş bitince `get_tree().quit(0)`, hata varsa `quit(1)` çağırır. Motor hatası yazarsa da kalır. Her sahne kendi ağ portunu kullanır.

## Herkes için çalışan kontroller

`test_project.gd` yeni dosyaları kendiliğinden kapsar: her betik derlenir, her sahne tek başına hatasız açılır, 20 MB üstü dosya ve e-posta/gizli anahtar yoktur. `addons/` bunların dışındadır.

`test_language.gd` oyunun iki dilini korur: bir masanın gönderdiği her anahtarın, şatolardaki her eşya, saklanma yeri ve engelin Türkçe ve İngilizce adı olmalı; oyuncunun gördüğü yazı koda ya da sahneye gömülmemeli. Eksik kalırsa hangi anahtarın hangi dilde olmadığını söyler; metni `ui/lang/tr.po` ve `ui/lang/en.po` içine ekle.

## Beş oyunculu deneme

```
tests/trial.sh            # on şatonun hepsi, yaklaşık 13 dakika
tests/trial.sh 3 7        # 3. ve 7. gün
tests/trial.sh 3 --players=2  # iki kişi oynar
tests/trial.sh 3 --giant  # önce dört cüce ve bir dev olurlar
tests/trial.sh 3 --safe --players=2   # biri sahibin anahtarını çalar, dev olan duvar kasasını açar
tests/trial.sh 3 --pranks # hep birbirlerini iter, kafalarına eşya atar, saklananın kapağını tutarlar
tests/trial.sh 1 --nights=5 --time=20   # oyunlar kapanmadan beş gece üst üste
tests/trial.sh 9 --nights=3 --dawn      # her gecenin süresi, herkes bir işin ortasındayken dolar
tests/trial.sh 1 --nights=12 --wins --time=15   # bütün bir akşam: on şato, zafer ve yeniden 1. şato, 7 dakika
tests/trial.sh --keys     # iki oyun, menüden başlayıp yalnızca klavye ve fareyle oynanır, iki dakika
tests/trial.sh 1 4 --talk          # soygun boyunca konuşurlar
tests/trial.sh 1 --homes=2 --talk  # her oyun ayrı evde; odayı kuranın yüklemesi 2 Mbit/sn
tests/trial.sh 1 --slow=20 --nights=2   # hepsi yavaş bilgisayarda: üssü ve her yeni şatoyu ilk kez çizerken 20 saniye donarlar
tests/trial.sh 3 --hideout --nights=2   # soygundan önce üste gezer, alışveriş eder, kâğıt oynarlar
tests/trial.sh --keys --homes      # arkadaş, odayı kuranın ekranında yazan 26'lı adresi yazıp girer
```

Beş ayrı oyun aynı odaya girer ve kendi başına oynar: eşya toplar, arabaya taşır, boy verir, yakalanır, kapıları ve kolları kullanır. Başta biri 2,40 m'ye uzar: yüksek kollara o yetişir, ona boy veren de ince sesli kalır. Sahip uyanınca saklanır, nefesini tutar, dolabın kapağını yüzüne çarpar; elinde eşya varsa kafasına atar. Sonunda beş makinenin gördüğü karşılaştırılır: boylar, eşyalar, arabadaki para, kapılar, canlılar ve olayların sayısı. Fark, motor hatası, oyundan düşen veya duvarın içinde kalan oyuncu varsa deneme bozuktur. Kötü internet (`--bad-net`) ve kesinti (`--outage=8`) da denenir. `--rejoin` ile soygunun ortasında birinin oyunu birden kapanır; yeniden açıp döndüğünde herkesle aynı şeyi görmelidir. Odada yer varsa (`--players=3 --nights=2`) biri soygunun ortasında, biri de sonuç ekranında ilk kez gelir.

`--keys` ötekilerin atladığı yolu dener: oda kurmak, adresi yazıp girmek, üste tezgâhtan ve raftan almak, masaya oturup pişti oynamak, kamyonetle yola çıkmak, eşyayı nişan alıp almak, cep değiştirmek, arabaya yüklemek, koşmak, çömelmek, zıplamak, saklanmak, durdurmak, boy vermek, itmek, hareket çekmek ve şoför kapısından günü bitirmek. Hepsi gerçek tuş olaylarıyla, iki makinede ayrı ayrı.

`--talk` ile herkes mikrofona konuşuyormuş gibi cümleler kurar, fısıldar, bağırır; sahip ve kedi bu sesi duyar. Sonunda herkes mikrofonunu ayarlardan kapatıp açar ve bağırır: ötekilerin hepsi onu duymalı, sustuğunda da kimsede "konuşuyor" görünmemelidir. Her denemenin sonunda odayı kuranın internetinden saniyede ne kadar geçtiği yazılır.

`--homes` her oyunu ayrı bir ağa koyar (`tests/trial/homes.py`): evlerin hepsinde 192.168.1.x, aralarında Radmin'deki gibi 26 ile başlayan adresler, 20-28 ms gecikme, %0,5 kayıp ve dar bir yükleme hattı vardır. Linux, root ve `iproute2` ister. Windows'un güvenlik duvarını ve Radmin'in kendisini denemez.

`--nights` ile bir gece kazanır, bir gece kaybederler (`--wins` ile hep kazanırlar). Her gece üsten başlar, bitince oraya dönülür (`--hideout` ile yola çıkmadan orada da gezerler). Her yeni gece temiz başlamalıdır: kimse saklı, tutsak, uzamış ya da kısalmış değildir, herkes yürüyebilir, eşyalar ve kapılar yerindedir. Üsse dönünce sahnedeki düğüm sayısı da artmış olmamalıdır; artıyorsa bir şey silinmiyordur ve uzun oyunda birikir.

`tests/run.sh` bunu çalıştırmaz. Birden çok masanın işi birleşince ve paket çıkarmadan önce çalıştır; oyuncular rastgele oynadığı için her koşu başka yerlere bakar.

## Görüntüye bakmak

Ekran kartı olmayan Linux'ta oyun `xvfb-run` ile çizilir. Önce `mesa-vulkan-drivers` paketini kur: yoksa Godot eski çiziciye (OpenGL) düşer ve görüntü oyuncunun gördüğünden farklı olur, örneğin ay ışığı huzmeleri hiç çizilmez.

Bulunan sorunlar: [HATALAR.md](HATALAR.md).
