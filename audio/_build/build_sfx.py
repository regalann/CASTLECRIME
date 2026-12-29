"""Oyunun efektlerini kaynak kayıtlardan üretir: python build_sfx.py [ad parçası]

Her tarif bir dosyanın sesini döndürür. Adın sonundaki sayı aynı sesin çeşididir;
oyun çeşitler arasında rastgele seçer (bkz. ../sound_bank.gd).
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

import sfx_emotes
import sfx_finale
import sfx_house
import sfx_obstacles
from dsp import SR, audible_bass, level, level_by_ear, write_ogg
from recipes import RECIPES
from sources import used

OUT = Path(__file__).parent.parent / "sfx"


def build(name):
    make, index, db, quality, window, looped, ear = RECIPES[name]
    x = make(index)
    if looped:
        # Süzgeç döngünün başını sonundan sonra gelmiş gibi görsün.
        n = min(SR // 2, len(x))
        x = audible_bass(np.concatenate([x[-n:], x, x[:n]]))[n:-n]
    else:
        x = audible_bass(x)
    x = level_by_ear(x, db, window) if ear else level(x, db, window=window)
    write_ogg(OUT / f"{name}.ogg", x, quality)
    return name, len(x) / SR, dict(used)


def write_credits():
    rows = sorted({(title, author, page) for title, author, page in used.values()}, key=lambda r: (r[1].lower(), r[0].lower()))
    lines = [
        "# Ses ve müzik lisansları",
        "",
        "Buradaki her şey CC0 (kamu malı): ticari oyunda kullanılabilir, isim vermek gerekmez. Yine de teşekkür borcumuz var.",
        "Bu dosyayı `_build/build_sfx.py` yazar, elle değiştirme.",
        "",
        "- **Müzik ve bazı efektler:** bu oyun için `_build/build_music.py` içinde bestelendi. Çalgılar",
        "  [VSCO 2 Community Edition](https://github.com/sgossner/VSCO-2-CE) ve [VCSL](https://github.com/sgossner/VCSL) kayıtlarıdır (Versilian Studios, CC0).",
        "- **Efektler:** aşağıdaki kayıtlardan kesildi, karıştırıldı, perdesi değiştirildi.",
        "",
        "| Kayıt | Yapan | Kaynak |",
        "|---|---|---|",
    ]
    lines += [f"| {title.replace('|', '/')} | {author} | <{page}> |" for title, author, page in rows]
    (OUT.parent / "LISANSLAR.md").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    wanted = [n for n in RECIPES if len(sys.argv) < 2 or any(part in n for part in sys.argv[1:])]
    with ProcessPoolExecutor() as pool:
        for name, duration, credits in pool.map(build, wanted):
            used.update(credits)
            print(f"{name:26} {duration:5.2f} sn")
    if len(wanted) == len(RECIPES):
        write_credits()
