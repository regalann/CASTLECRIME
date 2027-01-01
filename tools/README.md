# tools/: Windows paketi ve boyut denetimi

```
tools/build_windows.sh                                 # ana sahneyle
tools/build_windows.sh res://net/demo/net_demo.tscn    # başka bir sahneyle deneme
STEAM=eklenti.zip STEAM_APP_ID=123 tools/build_windows.sh   # Steam'e yüklenen paket
```

Sonuç `build/windows/CASTLECRIME-windows-<tarih>-<commit>.zip`. İçinde tek `.exe` ve oyuncu için iki dilde not vardır: `OKUBENI.txt` ve İngilizcesi `README.txt`. Biri değişince öteki de değişir. Godot gerekmez. Linux'ta veya Windows'ta (Git Bash) çalışır; ilk seferde Godot'yu ve 1,3 GB'lık dışa aktarma şablonunu indirip doğrular.

- Pakete yalnızca commit edilmiş dosyalar girer. `tests/` klasörleri ve `tools/` girmez.
- Betik sonunda paketi görüntüsüz açar ve `--host` ile oda kurdurur. Bu sırada tek bir hata yazılırsa paket geçmez.
- Sürüm, oyunda `ProjectSettings.get_setting("application/config/version")` ile okunur. Birlikte oynayanların sürümü aynı olmalıdır. Steam'siz pakette yalnızca tek başına oynanır.
- Paket imzasızdır, Windows ilk açılışta uyarır.

`.github/workflows/build.yml` her pull request'te testleri çalıştırır ve paketi gerçek Windows'ta üretip açar. Paketi GitHub'a yüklemez: depo herkese açılırsa bu, oyunu yayınlamak olur.

### Steam'li paket

`STEAM`, Godot'nun AssetLib'indeki "GodotSteam GDExtension 4.4+" sayfasından inen zip'i gösterir. Betik onu geçici kopyaya koyar, çıkan zip'in adında `steam` yazar ve `CASTLECRIME.exe`'nin yanına iki `.dll` gelir.

- `STEAM_APP_ID` oyunun Steam'deki numarasıdır, pakete `config/steam_app_id` diye yazılır ve oyun Steam'den değil elle açılınca kullanılır. Steam'den açılınca numarayı Steam söyler, bu yüzden aynı paket hem Playtest'e hem asıl oyuna yüklenir. Verilmezse Valve'ın deneme numarası kullanılır (480).
- Steam'e klasörün kendisi yüklenir, zip'i değil. Açılacak dosya `CASTLECRIME.exe`'dir.
- `tools/steam/YUKLE.bat` paketi Windows'tan Steam'e yükler: yanına zip'in içi `oyun` adıyla konur, çift tıklanır. Şifreyi Steam'in kendi programı sorar. Yüklenen sürüm oyunculara, Steamworks'te elle `default` dalına verilince gider.
- Eklenti depoya konmaz ve bu paket, ekip Valve'ın [Steamworks sözleşmesini](https://partner.steamgames.com/documentation/sdk_access_agreement) kabul etmeden kimseye verilmez: `steam_api64.dll` Valve'ındır.
- Betikteki sha256 yayıncının değil, bizim indirdiğimiz dosyanın değeridir. Yalnızca dosyanın o günden beri değişmediğini gösterir.

## Paketi Wine'da oynatmak

```
tools/try_windows.sh                    # build/windows/ içindeki paket
tools/try_windows.sh Ada.exe Bora.exe   # iki ayrı paket
DRIVER=opengl3 tools/try_windows.sh     # Vulkan'ı olmayan bilgisayar gibi
FIRST_RUN=1 tools/try_windows.sh        # oyunu ilk kez açan bilgisayarlar gibi
```

`CASTLECRIME.exe`'nin kendisini penceresiyle açar ve oyuncunun yapacağı sırayı oynar: Ada oda kurar, Bora katılır, arabanın şoför kapısından ekibi yola çıkarır, şatoda sanal mikrofona konuşur, sonra kulaklığı çıkmış gibi olur. Sonunda Ada menüden tek başına bir oyun açar. Birlikte oynamak Steam'den olduğu için oda, denemelere ayrılmış `--host` ve `--join` ile kurulur; Steam yolu burada denenmez. Her adım için `tamam` ya da `BOZUK` yazar. Ekran görüntüleri ve günlükler `build/deneme/` içindedir; görüntülere gözle bakılır.

- Ubuntu 24.04'te root olarak çalışır. İlk seferde Wine'ı, PulseAudio'yu ve ekran kartsız Vulkan'ı kurar.
- `FIRST_RUN=1` gölgelendirici önbelleklerini siler: ikisi de üssü ilk kez çizerken iki dakikaya kadar donar, Bora odaya tam o sırada girmeye çalışır.
- Ekran kartı olmadığı için saniyede birkaç kare çizilir ve deneme birkaç dakika sürer. Oyunun hızı ve gerçek ekran kartı sürücüleri böyle denenmez.

## Şato başına boyut

`tools/tests/test_castle_size.gd`, `CastleList.PATHS` içindeki her şatonun yalnızca kendisinin kullandığı dosyaları toplar; 20 MB'ı aşarsa testler kalır. Pakete giren boyut sayılır, şato çalışırken yüklenen modeller dahildir. Şato sahnesinin dışından yüklenen dosyalar (örneğin müzik) sayılmaz.

```
tests/run.sh castle_size
```
