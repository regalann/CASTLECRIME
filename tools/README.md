# tools/: Windows paketi ve boyut denetimi

```
tools/build_windows.sh                                 # ana sahneyle
tools/build_windows.sh res://net/demo/net_demo.tscn    # başka bir sahneyle deneme
```

Sonuç `build/windows/CASTLECRIME-windows-<tarih>-<commit>.zip`. İçinde tek `.exe` ve oyuncu için iki dilde not vardır: `OKUBENI.txt` ve İngilizcesi `README.txt`. Biri değişince öteki de değişir. Godot gerekmez. Linux'ta veya Windows'ta (Git Bash) çalışır; ilk seferde Godot'yu ve 1,3 GB'lık dışa aktarma şablonunu indirip doğrular.

- Pakete yalnızca commit edilmiş dosyalar girer. `tests/` klasörleri ve `tools/` girmez.
- Betik sonunda paketi görüntüsüz açar ve `--host` ile oda kurdurur. Bu sırada tek bir hata yazılırsa paket geçmez.
- Sürüm, oyunda `ProjectSettings.get_setting("application/config/version")` ile okunur. Birlikte oynayanların sürümü aynı olmalıdır.
- Paket imzasızdır, Windows ilk açılışta uyarır.

`.github/workflows/build.yml` her pull request'te testleri çalıştırır ve paketi gerçek Windows'ta üretip açar. Paketi GitHub'a yüklemez, çünkü depo herkese açıktır.

## Şato başına boyut

`tools/tests/test_castle_size.gd`, `CastleList.PATHS` içindeki her şatonun yalnızca kendisinin kullandığı dosyaları toplar; 20 MB'ı aşarsa testler kalır. Pakete giren boyut sayılır, şato çalışırken yüklenen modeller dahildir. Şato sahnesinin dışından yüklenen dosyalar (örneğin müzik) sayılmaz.

```
tests/run.sh castle_size
```
