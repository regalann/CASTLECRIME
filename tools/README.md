# tools/: Windows paketi ve boyut denetimi

```
tools/build_windows.sh                                 # ana sahneyle
tools/build_windows.sh res://net/demo/net_demo.tscn    # başka bir sahneyle deneme
```

Sonuç `build/windows/CASTLECRIME-windows-<tarih>-<commit>.zip`. İçinde tek `.exe` ve oyuncu için `OKUBENI.txt` vardır; Godot gerekmez. Linux'ta veya Windows'ta (Git Bash) çalışır; ilk seferde Godot'yu ve 1,3 GB'lık dışa aktarma şablonunu indirip doğrular.

- Pakete yalnızca commit edilmiş dosyalar girer. `tests/` klasörleri ve `tools/` girmez.
- `project.godot` içinde `run/main_scene` yazana kadar `net/demo/net_demo.tscn` paketlenir.
- Betik paketi sonunda açar. Oyun açılırken tek bir hata yazarsa paket geçmez.
- Sürüm, oyunda `ProjectSettings.get_setting("application/config/version")` ile okunur. Birlikte oynayanların sürümü aynı olmalıdır.
- Paket imzasızdır, Windows ilk açılışta uyarır.

`.github/workflows/build.yml` her pull request'te testleri çalıştırır ve paketi gerçek Windows'ta üretip açar. Paketi GitHub'a yüklemez, çünkü depo herkese açıktır.

## Şato başına boyut

`tools/tests/test_castle_size.gd`, `CastleList.PATHS` içindeki her şatonun yalnızca kendisinin kullandığı dosyaları toplar; 20 MB'ı aşarsa testler kalır. Pakete giren boyut sayılır, şato çalışırken yüklenen modeller dahildir. Şato sahnesinin dışından yüklenen dosyalar (örneğin müzik) sayılmaz.

```
tests/run.sh castle_size
```
