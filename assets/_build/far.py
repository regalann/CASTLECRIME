"""Uzaktan görünen sade hâlleri modellere ekler. Kullanım: python far.py [model.glb ...]   (adsız: hepsi)

Gereken: Node 18+ ve `npm install --prefix ~/.cache/castlecrime meshoptimizer@1.3.0` (MIT; oyuna girmez, yalnız burada çalışır).
Basamakları far.mjs hesaplar, içeri alırken far_steps.gd takar. `build_models.py` bunu kendisi çağırır.
"""
import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SCRIPT = "res://assets/_build/far_steps.gd"
WIDEST = 512  # dokudan okunacak en çok sütun; uzaktan bakışa yeter
# Yeni modelin ayarları; kalanını Godot ilk içeri alışta varsayılanlarla doldurur.
FRESH = f"""[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

meshes/ensure_tangents=false
import_script/path="{SCRIPT}"
"""


def add(models: list[Path]) -> None:
    with tempfile.TemporaryDirectory() as folder:
        for art in (HERE.parent / "textures").glob("*.png"):
            picture = Image.open(art).convert("RGB")
            if picture.width > WIDEST:
                picture = picture.resize((WIDEST, picture.height * WIDEST // picture.width), Image.Resampling.BOX)
            (Path(folder) / f"{art.stem}.raw").write_bytes(struct.pack("<2I", *picture.size) + picture.tobytes())
        queue = sorted(models, key=lambda model: -model.stat().st_size)
        hands = min(os.cpu_count() or 1, len(queue))  # ağırlar sırayla dağılır, hepsi birlikte biter
        work = [subprocess.Popen(["node", str(HERE / "far.mjs"), folder, *map(str, queue[hand::hands])]) for hand in range(hands)]
        if any([run.wait() for run in work]):
            sys.exit("far.mjs durdu")
    for model in models:
        settings = Path(f"{model}.import")
        text = settings.read_text() if settings.exists() else FRESH
        settings.write_text(text.replace('import_script/path=""', f'import_script/path="{SCRIPT}"'))


if __name__ == "__main__":
    add([Path(name) for name in sys.argv[1:]] or sorted(HERE.parent.glob("*/*.glb")))
