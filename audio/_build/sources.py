"""Kaynak kayıtlar. Dört açık depo SES_KAYNAK klasörüne indirilir (bkz. README.md)."""
import json
import os
import re
from functools import cache
from pathlib import Path

from dsp import read

ROOT = Path(os.environ.get("SES_KAYNAK", Path.home() / "sources"))
GAME_SFX = ROOT / "game-sfx"
ESC50 = ROOT / "esc50"
VSCO = ROOT / "vsco"
VCSL = ROOT / "vcsl"

#: Kullanılan her kaydın künyesi; lisans tablosu buradan yazılır.
used = {}


@cache
def _more_sounds():
    return json.loads((GAME_SFX / "more-sounds.json").read_text())


@cache
def _esc_credits():
    line = re.compile(r"- \[(\d-\d+-[A-Z])\.ogg\]:\s*clip derived from (.*) \((http\S+)\) by (.*) \[(.*)\]")
    found = (line.match(row) for row in (ESC50 / "LICENSE").read_text(errors="replace").splitlines())
    return {m[1]: m.groups()[1:] for m in found if m}


def kit(name, start=0.0, end=None):
    """game-sfx deposundan: 'impact-sounds/footstep_wood_000'."""
    folder, sound = name.split("/")
    title, author, page = sound, "Kenney", f"https://kenney.nl/assets/{folder}"
    if folder in ("opengameart", "freesound"):
        key, index = sound.rsplit("-", 1)
        entry = _more_sounds()[key][int(index) - 1]
        source = entry["from"]
        if "page" in entry:
            author, page = entry.get("by", "OpenGameArt"), entry["page"]
        elif source.startswith("fsd50k"):
            number = Path(source).stem
            author, page = "Freesound (FSD50K)", f"https://freesound.org/s/{number}/"
        else:
            pack = source.split("/")[2]
            author, page = "OpenGameArt", f"https://opengameart.org/content/{pack}"
    used[f"game-sfx/{name}"] = (title, author, page)
    return read(GAME_SFX / "public/sounds" / f"{name}.mp3", start, end)


def esc(clip, start=0.0, end=None):
    """ESC-50'den yalnızca tek tek CC0 işaretli kayıtlar: '4-133047-B'."""
    title, page, author, license_name = _esc_credits()[clip]
    if license_name != "CC0":
        raise ValueError(f"{clip} CC0 değil: {license_name}")
    used[f"esc50/{clip}"] = (title, author, page.replace("http://www.", "https://"))
    path = next((ESC50 / "audio").glob(f"{clip}-*.wav"))
    return read(path, start, end)


def vsco(name, channels=1):
    used["vsco"] = ("VSCO 2: Community Edition", "Versilian Studios", "https://github.com/sgossner/VSCO-2-CE")
    return read(VSCO / name, channels=channels)


def vcsl(name, channels=1):
    used["vcsl"] = ("Versilian Community Sample Library", "Versilian Studios", "https://github.com/sgossner/VCSL")
    return read(VCSL / name, channels=channels)
