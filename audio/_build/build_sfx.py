"""Oyunun efektlerini kaynak kayıtlardan üretir: python build_sfx.py [ad parçası]

Her tarif bir dosya adı ve sesi döndürür. Adın sonundaki sayı aynı sesin çeşididir;
oyun çeşitler arasında rastgele seçer (bkz. ../sound_bank.gd).
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

from dsp import *
from sources import esc, kit, used, vcsl, vsco

OUT = Path(__file__).parent.parent / "sfx"
RECIPES = {}


def cue(name, count=1, db=-18.0, quality=3, window=0.08):
    """Tarifi kaydeder. db: en yüksek anın düzeyi; döngüler ve hafif sesler daha düşüktür."""
    def register(make):
        for i in range(count):
            RECIPES[f"{name}_{i + 1}" if count > 1 else name] = (make, i, count > 1, db, quality, window)
        return make
    return register


# --- Adımlar: zemin türüne göre beşer çeşit ---

@cue("step/stone", 5, -20)
def step_stone(i):
    boot = trim(kit(f"impact-sounds/footstep_concrete_00{i}"))
    return fade(lowpass(boot, 7500), 0.001, 0.05)


@cue("step/wood", 5, -20)
def step_wood(i):
    return fade(trim(kit(f"impact-sounds/footstep_wood_00{i}")), 0.001, 0.05)


@cue("step/carpet", 5, -22)
def step_carpet(i):
    return fade(trim(kit(f"impact-sounds/footstep_carpet_00{i}")), 0.001, 0.05)


@cue("step/grass", 5, -21)
def step_grass(i):
    return fade(trim(kit(f"impact-sounds/footstep_grass_00{i}")), 0.001, 0.05)


@cue("step/heavy", 4, -15)
def step_heavy(i):
    """Uzun oyuncunun adımına eklenen gümbürtü."""
    thud = pitch(kit(f"impact-sounds/impactSoft_heavy_00{i}"), 0.62)
    knock = lowpass(pitch(kit(f"impact-sounds/impactWood_heavy_00{i}"), 0.7), 900)
    return fade(trim(mix((lowpass(thud, 500), 0, 0), (knock, 0.004, -8))), 0.001, 0.08)


@cue("step/creak", 5, -22)
def step_creak(i):
    """Uzun oyuncunun altında inleyen tahta."""
    clip, a, b = [("5-51149-A", 0.0, 0.35), ("5-51149-A", 1.08, 1.45), ("5-51149-A", 1.68, 2.1),
                  ("3-103401-A", 0.95, 1.2), ("3-103401-A", 1.95, 2.5)][i]
    return fade(highpass(esc(clip, a, b), 250), 0.02, 0.08)


@cue("step/owner", 5, -17)
def step_owner(i):
    """Terlik: şap diye iner, arkasından sürünür."""
    slap = pitch(kit(f"impact-sounds/footstep_carpet_00{i}"), 0.8)
    floor = lowpass(pitch(kit(f"impact-sounds/impactSoft_medium_00{i}"), 0.75), 700)
    flap = highpass(kit(f"rpg-audio/{['cloth1', 'cloth2', 'cloth3', 'cloth4', 'cloth2'][i]}"), 900)[: seconds(0.16)]
    return fade(trim(mix((slap, 0, 0), (floor, 0, -2), (fade(flap, 0.03, 0.08), 0.14, -13))), 0.001, 0.06)


@cue("step/cat", 4, -24)
def step_cat(i):
    return fade(highpass(pitch(trim(kit(f"impact-sounds/footstep_carpet_00{i}")), 1.7), 200), 0.001, 0.03)


# --- Kedi ---

@cue("cat/sleep", db=-24, window=0.4)
def cat_sleep(_):
    """Mırlama, üstüne incecik bir horultu. Dönen ses."""
    breath_in, breath_out = _purr(1.15, 25.5, 1), _purr(1.55, 22.5, 2)
    snore = pitch(esc("5-234145-A", 2.25, 3.25), 2.1)
    snore = fade(highpass(snore, 500), 0.08, 0.15)
    whistle = shape(tone([950, 1500, 1250], 0.5), [(0, 0), (0.15, 1), (0.5, 0)]) * 0.02
    one = mix((breath_in, 0, -3), (breath_out, 1.3, 0), (level(snore, -30), 0.35, 0), (whistle, 1.55, 0))
    two = mix((breath_in, 0, -3), (breath_out, 1.3, 0), (level(pitch(snore, 1.1), -32), 0.4, 0))
    return wrap(mix((one, 0, 0), (two, 3.0, 0)), 6.0)


def _purr(duration, hz, seed):
    """Saniyede ~25 kısa gırtlak vuruşu."""
    rng = np.random.default_rng(seed)
    out = silence(duration + 0.1)
    at = 0.0
    while at < duration:
        pulse = bandpass(rng.standard_normal(seconds(0.034)), 90, 750) * np.exp(-np.linspace(0, 6, seconds(0.034)))
        i = seconds(at)
        out[i : i + len(pulse)] += pulse * rng.uniform(0.75, 1.1)
        at += rng.normal(1 / hz, 0.0012)
    t = np.linspace(0, 1, len(out))
    return out * np.sin(np.pi * t) ** 0.6


@cue("cat/stir", 3, -22)
def cat_stir(i):
    """Uykusunda: mrr?"""
    clip, a, b = [("4-149940-A", 0.33, 0.72), ("4-133047-A", 4.02, 4.68), ("4-133047-C", 0.0, 0.62)][i]
    return fade(lowpass(esc(clip, a, b), 5000), 0.04, 0.12)


@cue("cat/wake", 2, -11)
def cat_wake(i):
    """Kovalamaya başlarken attığı çığlık."""
    if i == 0:
        return fade(esc("3-146972-A", 0.0, 1.5), 0.005, 0.5)
    return fade(esc("4-133047-B", 3.35, 4.45), 0.01, 0.2)


@cue("cat/meow", 5, -15)
def cat_meow(i):
    clip, a, b = [("4-133047-A", 0.0, 0.78), ("4-133047-A", 0.95, 1.85), ("4-133047-A", 2.38, 3.38),
                  ("4-133047-C", 1.15, 2.35), ("4-133047-C", 2.72, 3.55)][i]
    return fade(esc(clip, a, b), 0.02, 0.1)


@cue("cat/scared", 2, -13)
def cat_scared(i):
    """2,20 m'lik hırsızı gören kedi."""
    if i == 0:
        return fade(pitch(esc("3-146965-A", 0.0, 1.4), 1.25), 0.005, 0.4)
    return fade(pitch(esc("3-146964-A", 0.0, 1.3), [1.15, 1.5]), 0.005, 0.4)


@cue("cat/drink", db=-24, window=0.3)
def cat_drink(_):
    """Süt yalama ve keyif mırıltısı. Dönen ses."""
    lap = trim(kit("opengameart/squish-2"))[: seconds(0.09)]
    lap = fade(highpass(pitch(lap, 1.6), 500), 0.004, 0.05)
    rng = np.random.default_rng(7)
    parts = [(_purr(3.4, 24, 3), 0.0, -9), (_purr(2.4, 23, 4), 3.4, -9)]
    at = 0.05
    while at < 5.7:
        if not 3.3 < at < 3.9:
            parts.append((level(pitch(lap, rng.uniform(0.9, 1.15)), -24), at, rng.uniform(-3, 0)))
        at += rng.normal(0.27, 0.012)
    return wrap(mix(*parts), 6.0)


# --- Şato sahibi: gerçek horultu ve nefes, konuşması trombon ---

@cue("owner/snore", db=-17, window=0.4)
def owner_snore(_):
    """Hırıltı, bekleme, ıslık. Dönen ses."""
    inhale = fade(pitch(esc("5-233312-A", 3.15, 4.65), 0.88), 0.25, 0.12)
    exhale = fade(highpass(esc("1-20545-A", 2.65, 4.5), 300), 0.1, 0.5)
    whistle = tone([1050, 1650, 1500, 620], 1.15, (1, 0.12))
    vibrato = 1 + 0.25 * np.sin(2 * np.pi * 7 * np.arange(len(whistle)) / SR)
    whistle = shape(whistle * vibrato, [(0, 0), (0.12, 1), (0.8, 0.7), (1.15, 0)])
    inhale2 = fade(pitch(esc("4-183882-B", 0.2, 1.7), 0.85), 0.2, 0.12)
    parts = [(level(inhale, -17), 0, 0), (level(exhale, -30), 1.75, 0), (level(whistle, -33), 1.85, 0),
             (level(inhale2, -18), 3.7, 0), (level(exhale, -31), 5.55, 0), (level(pitch(whistle, 0.92), -35), 5.6, 0)]
    return wrap(mix(*parts), 7.6)


def _wah(syllables):
    """Trombonla konuşma. Hece: (başlangıç perdesi, bitiş perdesi, süre, sonraki boşluk, ağız açıklığı, düzey dB).
    Perde MIDI numarasıdır; ağız her hecede 'u'dan 'a'ya açılıp kapanır."""
    names = {46: "A#1", 48: "C2", 50: "D2", 53: "F2", 55: "G2", 58: "A#2"}
    parts, at = [], 0.0
    for p0, p1, duration, gap, opening, db in syllables:
        root = min(names, key=lambda m: abs(m - (p0 + p1) / 2))
        x = vsco(f"Brass/OldTrombone/Sustain/Trombone_Sustain_{names[root]}_v5_1.wav")
        x = x[np.argmax(np.abs(x) > np.abs(x).max() * 0.2) :][: seconds(duration * 2.2 + 0.1)]
        bend = np.array([p0 - 1.5, p0, (p0 + p1) / 2, p1, p1 - 0.7]) - root
        x = pitch(x, 2 ** (bend / 12))[: seconds(duration)]
        t = duration
        track = [(0, 290, 650, 0.05), (t * 0.3, 290 + 430 * opening, 650 + 560 * opening, opening),
                 (t * 0.7, 270 + 400 * opening, 650 + 480 * opening, opening * 0.85), (t, 280, 620, 0.05)]
        voice = fade(formants(np.tanh(level(x, -10) * 4), track), 0.02, min(0.09, t * 0.4))
        parts.append((level(voice, -18), at, db))
        at += duration + gap
    return mix(*parts)


@cue("owner/wake", db=-12, window=0.15)
def owner_wake(_):
    """Horultusu boğazına kaçar, yatak gıcırdar, 'Wah? WAAH?!'"""
    snort = fade(pitch(esc("2-52001-B", 3.0, 3.75), 0.9), 0.02, 0.05)
    cough = pitch(esc("4-155650-A", 0.18, 0.62), 0.85)
    bed = fade(esc("3-103401-A", 1.9, 2.55), 0.03, 0.1)
    talk = _wah([(50, 55, 0.24, 0.22, 0.6, -4), (50, 60, 0.62, 0, 1.0, 0)])
    return mix((level(snort, -15), 0, 0), (level(fade(cough), -17), 0.72, 0), (level(bed, -20), 1.05, 0), (level(talk, -12), 1.55, 0))


@cue("owner/mutter", 5, -18, window=0.15)
def owner_mutter(i):
    """Ararken söylenir."""
    return _wah([
        [(48, 47, 0.16, 0.05, 0.5, -3), (50, 49, 0.14, 0.05, 0.7, -1), (47, 46, 0.18, 0.12, 0.4, -4), (48, 53, 0.42, 0, 0.9, 0)],
        [(50, 48, 0.3, 0.1, 0.8, 0), (48, 46, 0.26, 0.1, 0.6, -2), (46, 43, 0.5, 0, 0.35, -3)],
        [(46, 47, 0.12, 0.04, 0.5, -3), (47, 48, 0.12, 0.04, 0.6, -2), (48, 49, 0.12, 0.04, 0.6, -2), (50, 57, 0.5, 0, 1.0, 0)],
        [(45, 45, 0.7, 0.15, 0.12, -2), (47, 52, 0.34, 0, 0.3, 0)],
        [(52, 50, 0.2, 0.06, 0.9, 0), (50, 48, 0.16, 0.18, 0.7, -2), (52, 50, 0.2, 0.06, 0.9, 0), (48, 45, 0.4, 0, 0.6, -2)],
    ][i])


@cue("owner/spot", 3, -11, window=0.15)
def owner_spot(i):
    """'HEY! HIRSIZ!'"""
    return _wah([
        [(55, 62, 0.42, 0.08, 1.0, 0), (58, 57, 0.18, 0.05, 1.0, -1), (60, 52, 0.6, 0, 1.0, 0)],
        [(57, 58, 0.16, 0.05, 1.0, -1), (57, 58, 0.16, 0.05, 1.0, -1), (58, 64, 0.7, 0, 1.0, 0)],
        [(62, 55, 0.65, 0.1, 1.0, 0), (55, 60, 0.3, 0, 1.0, 0)],
    ][i])


@cue("owner/give_up", 2, -16, window=0.15)
def owner_give_up(i):
    """Bulamadı: homurtu ve esneme."""
    talk = _wah([[(50, 48, 0.24, 0.08, 0.6, 0), (47, 45, 0.24, 0.08, 0.5, -2), (45, 40, 0.75, 0, 0.35, -3)],
                 [(48, 47, 0.5, 0.12, 0.15, -2), (47, 41, 0.8, 0, 0.5, 0)]][i])
    yawn = _wah([(45, 57, 1.3, 0, 0.9, 0)])
    yawn = shape(yawn, [(0, 0), (0.5, 1), (0.9, 0.8), (1.3, 0)])
    sigh = fade(lowpass(pitch(esc("5-234335-A", 0.0, 1.4), 0.8), 3000), 0.15, 0.6)
    return mix((level(talk, -16), 0, 0), (level(yawn, -20), len(talk) / SR + 0.35, 0), (level(sigh, -28), len(talk) / SR + 1.35, 0))


@cue("owner/bed", db=-18)
def owner_bed(_):
    """Yatağa devrilir."""
    thump = lowpass(pitch(kit("impact-sounds/impactSoft_heavy_002"), 0.6), 600)
    creak = fade(esc("3-103401-A", 1.9, 2.55), 0.02, 0.1)
    cloth = kit("rpg-audio/cloth1")
    return mix((level(cloth, -26), 0, 0), (level(thump, -16), 0.35, 0), (level(creak, -19), 0.38, 0), (level(pitch(creak, 1.15), -24), 0.95, 0))


@cue("owner/laugh", db=-14, window=0.15)
def owner_laugh(_):
    """Birini yakalayınca: wah-ha-ha-ha."""
    return _wah([(55, 57, 0.2, 0.04, 1.0, 0), (55, 54, 0.13, 0.05, 1.0, -1), (54, 53, 0.13, 0.05, 1.0, -1),
                 (52, 51, 0.13, 0.05, 1.0, -2), (51, 50, 0.13, 0.05, 1.0, -2), (50, 43, 0.5, 0, 0.8, -2)])


@cue("owner/cough", 2, -19)
def owner_cough(i):
    return fade(pitch([esc("5-209719-A", 0.05, 0.75), esc("4-154443-A", 0.0, 0.95)][i], 0.86), 0.005, 0.1)


# --- Eşya: maddeye göre alma ve çarpma ---

IMPACTS = {"metal": ("impactMetal_medium", 1.0), "metal_big": ("impactPlate_heavy", 0.85), "glass": ("impactGlass_medium", 1.0),
           "wood": ("impactWood_medium", 1.0), "stone": ("impactMining", 0.9), "soft": ("impactSoft_medium", 1.0)}
for material, (source, speed) in IMPACTS.items():
    def impact(i, source=source, speed=speed):
        x = trim(kit(f"impact-sounds/{source}_00{i}"))
        if source == "impactMining":
            x = lowpass(x, 5000)
        return fade(pitch(x, speed), 0.001, 0.08)
    cue(f"item/hit_{material}", 4, -16)(impact)


@cue("item/hit_coins", 3, -18)
def hit_coins(i):
    return fade(kit(["casino-audio/chips-collide-1", "rpg-audio/handleCoins", "rpg-audio/handleCoins2"][i]), 0.001, 0.08)


@cue("item/break", 3, -12)
def item_break(i):
    clip, a = [("3-203373-A", 0), ("3-203374-A", 0), ("3-203377-A", 0)][i]
    crash = fade(esc(clip, a, a + 0.85), 0.001, 0.2)
    return mix((level(crash, -13), 0, 0), (level(kit(f"impact-sounds/impactGlass_heavy_00{i}"), -16), 0, 0))


@cue("item/pick_metal", 2, -22)
def pick_metal(i):
    return mix((level(kit(f"impact-sounds/impactMetal_light_00{i}"), -24), 0.05, 0), (level(kit("rpg-audio/cloth2"), -30), 0, 0))


@cue("item/pick_glass", 2, -22)
def pick_glass(i):
    return mix((level(kit(f"impact-sounds/impactGlass_light_00{i}"), -25), 0.05, 0), (level(kit("rpg-audio/cloth4"), -30), 0, 0))


@cue("item/pick_wood", 2, -22)
def pick_wood(i):
    return mix((level(kit(f"impact-sounds/impactWood_light_00{i}"), -24), 0.04, 0), (level(kit("rpg-audio/cloth3"), -30), 0, 0))


@cue("item/pick_soft", 2, -23)
def pick_soft(i):
    return kit(["rpg-audio/cloth1", "rpg-audio/handleSmallLeather"][i])


@cue("item/pick_coins", 2, -20)
def pick_coins(i):
    return kit(["rpg-audio/handleCoins2", "rpg-audio/handleCoins"][i])


@cue("item/secure", 3, -14)
def item_secure(i):
    """Eşya arabada: torba, kasa çekmecesi, para."""
    bag = level(kit("rpg-audio/dropLeather"), -20)
    coins = level(kit(["rpg-audio/handleCoins", "rpg-audio/handleCoins2", "rpg-audio/handleCoins"][i]), -17)
    bell = level(pitch(kit(f"impact-sounds/impactBell_heavy_00{i}"), [1.5, 1.68, 1.89][i]), -21)
    return fade(mix((bag, 0, 0), (level(kit("rpg-audio/metalLatch"), -22), 0.1, 0), (coins, 0.17, 0), (bell, 0.2, 0)), 0.001, 0.3)


# --- Boy aktarımı ---

def _stretch(whistle_hz, grain_hz):
    """Esneyen lastik ile kayan ıslık. İki saniyede her şey tam sayıda döner, dikişsizdir.
    Perdesini oyun boya göre değiştirir."""
    t = np.arange(seconds(2.0)) / SR
    wobble = 0.0112 * (1 - np.cos(2 * np.pi * 5 * t))  # saniyede 5 titreme
    phase = 2 * np.pi * (t + wobble / 10)
    whistle = sum(a * np.sin(k * whistle_hz * phase) for k, a in ((1, 1), (2, 0.18), (3, 0.05)))
    rubber = sum(0.6 / k * np.sin(k * 150 * phase) for k in range(1, 14))
    rubber *= 0.55 + 0.45 * np.abs(np.sin(np.pi * grain_hz * t))
    rubber = bandpass(np.tile(rubber, 2), 300, 1800)[len(t) :]
    return level(whistle, -26) + level(rubber, -23)


@cue("height/grow", db=-22, window=0.3)
def height_grow(_):
    return _stretch(720, 12.5)


@cue("height/shrink", db=-23, window=0.3)
def height_shrink(_):
    return _stretch(760, 15)


@cue("height/stop", db=-20)
def height_stop(_):
    return fade(kit("opengameart/pop-1"), 0.001, 0.03)


@cue("height/limit", db=-16)
def height_limit(_):
    """Sınıra gelince yay gibi geri tepme."""
    return fade(kit("opengameart/spring-5"), 0.001, 0.2)


# --- Saklanma, yakalanma, kapı ---

@cue("hide/wardrobe", db=-19)
def hide_wardrobe(_):
    creak = fade(esc("1-51805-D", 2.4, 3.55), 0.05, 0.05)
    return mix((level(pitch(creak, 1.3), -22), 0, 0), (level(kit("rpg-audio/cloth1"), -26), 0.6, 0), (level(kit("rpg-audio/doorClose_4"), -19), 0.9, 0))


@cue("hide/chest", db=-19)
def hide_chest(_):
    return mix((level(kit("rpg-audio/creak1"), -22), 0, 0), (level(kit("rpg-audio/handleSmallLeather2"), -25), 0.45, 0),
               (level(pitch(kit("impact-sounds/impactWood_heavy_001"), 0.85), -18), 0.8, 0))


@cue("hide/bed", db=-22)
def hide_bed(_):
    drag = fade(kit("rpg-audio/clothBelt"), 0.02, 0.1)
    return mix((level(drag, -23), 0, 0), (level(pitch(drag, 0.85), -24), 0.4, 0), (level(kit("rpg-audio/creak3"), -28), 0.8, 0))


@cue("hide/curtain", db=-21)
def hide_curtain(_):
    rings = fade(highpass(kit("opengameart/chain-2"), 2500), 0.02, 0.1)
    return mix((level(kit("rpg-audio/cloth3"), -21), 0, 0), (level(rings, -30), 0.02, 0), (level(kit("rpg-audio/cloth4"), -24), 0.3, 0))


@cue("hide/heartbeat", db=-18, window=0.2)
def hide_heartbeat(_):
    """Sahip yaklaşınca duyulan kalp. Dönen ses."""
    beat = fade(lowpass(kit("opengameart/heartbeat-2", 0.0, 0.62), 400), 0.005, 0.1)
    # Küçük hoparlörde de duyulsun diye bas vuruşa ahşap bir tok ses biner.
    knock = fade(bandpass(pitch(kit("impact-sounds/impactSoft_medium_001"), 0.8), 120, 500), 0.002, 0.05)
    return wrap(mix((level(beat, -18), 0, 0), (level(knock, -25), 0.02, 0), (level(knock, -21), 0.31, 0)), 0.8)


@cue("door/open", 2, -19)
def door_open(i):
    creak = [esc("1-51805-A", 0.55, 1.85), esc("1-51805-B", 0.35, 1.85)][i]
    return mix((level(kit("rpg-audio/metalLatch"), -22), 0, 0), (level(fade(creak, 0.05, 0.15), -21), 0.12, 0))


@cue("door/close", 2, -17)
def door_close(i):
    return kit(["rpg-audio/doorClose_1", "rpg-audio/doorClose_3"][i])


@cue("jail/caught", db=-12)
def jail_caught(_):
    """Tavayla vurulmuş gibi: tong!"""
    pan = highpass(vcsl("Idiophones/Struck Idiophones/Cowbells/Cowbell1_Hit_v4_rr1_Mid.wav"), 300)
    bell = pitch(kit("impact-sounds/impactBell_heavy_000"), 0.72)
    return fade(mix((level(pan, -13), 0, 0), (level(bell, -16), 0, 0), (level(kit("impact-sounds/impactPunch_heavy_001"), -15), 0, 0)), 0.001, 0.4)


@cue("jail/close", db=-13)
def jail_close(_):
    gate = kit("freesound/gate-1", 4.25, 5.0)
    slam = pitch(kit("impact-sounds/impactMetal_heavy_001"), 0.6)
    return mix((level(fade(kit("freesound/gate-1", 3.3, 4.05), 0.05, 0.1), -21), 0, 0), (level(gate, -14), 0.7, 0), (level(slam, -15), 0.72, 0),
               (level(kit("opengameart/unlock-1"), -21), 1.35, 0))


@cue("jail/open", db=-15)
def jail_open(_):
    return mix((level(kit("opengameart/unlock-3"), -17), 0, 0), (level(fade(kit("freesound/gate-1", 0.35, 1.75), 0.05, 0.3), -18), 0.65, 0))


@cue("jail/keys", db=-22)
def jail_keys(_):
    return kit("opengameart/chain-1")


@cue("item/pour_milk", db=-22)
def pour_milk(_):
    return fade(kit("opengameart/pour-1"), 0.02, 0.2)


# --- Süre ---

@cue("time/tick", 2, -20)
def time_tick(i):
    return kit(["opengameart/clock_tick-3", "opengameart/clock_tick-4"][i])


@cue("time/bell", db=-13, window=0.3)
def time_bell(_):
    """Kule saati: soygun başlar, biter."""
    return fade(highpass(esc("5-219044-A", 1.55, 5.0), 120, 3), 0.002, 1.6)


# --- Ortam ---

@cue("ambience/night", db=-26, quality=2, window=1.0)
def ambience_night(_):
    """Taş duvarların dışında uğuldayan rüzgâr. Dönen ses."""
    wind = kit("opengameart/wind-4", 0.4, 14.6)
    gust = fade(kit("opengameart/wind-2"), 0.5, 1.0)
    deep = lowpass(pitch(wind, 0.8), 700)
    return loop(mix((level(deep, -27, window=1.0), 0, 0), (level(gust, -33, window=0.5), 2.5, 0), (level(pitch(gust, 0.8), -34, window=0.5), 9, 0))[: seconds(16)], 1.5)


@cue("ambience/crickets", db=-30, quality=2, window=0.5)
def ambience_crickets(_):
    return loop(highpass(kit("opengameart/crickets-2", 0.3, 14.8), 1500), 1.0)


@cue("ambience/fire", db=-27, quality=3, window=0.5)
def ambience_fire(_):
    roar = kit("opengameart/campfire-1", 0.3, 9.3)
    crackle = np.concatenate([esc("3-145774-A", 0, 5), esc("3-145774-A", 0, 5)[::-1]])[: len(roar)]
    return loop(level(roar, -29, window=0.5) + level(crackle, -30, window=0.5), 0.8)


@cue("ambience/clock_big", db=-24, quality=2)
def ambience_clock_big(_):
    """Sarkaçlı saat: tik... tak. Dönen ses."""
    tick = fade(lowpass(pitch(kit("opengameart/clock_tick-4"), 0.7), 4500), 0.001, 0.05)
    tock = fade(lowpass(pitch(kit("opengameart/clock_tick-4"), 0.56), 3500), 0.001, 0.05)
    knock = lowpass(pitch(kit("impact-sounds/impactWood_light_001"), 0.7), 1200)
    return wrap(mix((level(tick, -24), 0.02, 0), (level(knock, -32), 0.02, 0), (level(tock, -25), 1.02, 0), (level(pitch(knock, 0.9), -32), 1.02, 0)), 2.0)


@cue("ambience/clock_small", db=-28, quality=2)
def ambience_clock_small(_):
    clock = highpass(esc("4-198965-A", 0.02, 5.0), 400)
    beat = 0.668
    return wrap(fade(clock[: seconds(beat * 6)], 0.001, 0.004), beat * 6)


@cue("ambience/owl", 3, -26, quality=2, window=0.3)
def ambience_owl(i):
    return fade([kit("freesound/owl-1", 0.3, 1.3), kit("freesound/owl-3", 0.35, 1.9), kit("freesound/owl-3", 3.3, 4.6)][i], 0.05, 0.3)


@cue("ambience/house", 5, -28)
def ambience_house(i):
    """Eski şatonun kendi kendine çıkardığı tıkırtılar."""
    return fade(lowpass([esc("3-103401-A", 0.35, 0.65), pitch(kit("rpg-audio/creak2"), 0.7), pitch(kit("rpg-audio/creak3"), 0.6),
                         pitch(esc("4-107120-A", 0.1, 1.9), 0.6), pitch(kit("impact-sounds/impactWood_light_003"), 0.5)][i], 2500), 0.03, 0.2)


@cue("ambience/drip", 3, -27)
def ambience_drip(i):
    return fade(trim([kit("freesound/drip-1"), kit("freesound/drip-2"), kit("opengameart/bubbles-5")][i])[: seconds(0.8)], 0.002, 0.2)


# --- Arayüz ---

@cue("ui/hover", db=-30)
def ui_hover(_):
    return kit("interface-sounds/tick_001")


@cue("ui/click", db=-22)
def ui_click(_):
    return mix((level(kit("impact-sounds/impactWood_light_002"), -23), 0, 0), (level(kit("interface-sounds/click_003"), -28), 0, 0))


@cue("ui/confirm", db=-20)
def ui_confirm(_):
    return mix((level(kit("rpg-audio/metalClick"), -24), 0, 0), (level(kit("casino-audio/chips-collide-2"), -22), 0.05, 0))


@cue("ui/back", db=-24)
def ui_back(_):
    return kit("rpg-audio/bookClose")


@cue("ui/toast", db=-22)
def ui_toast(_):
    """Uyarı yazısı çıkınca."""
    return fade(vcsl("Idiophones/Struck Idiophones/Triangles/Legacy/2/triangle2_hit_p.wav")[: seconds(0.9)], 0.001, 0.5)


# --- Mırıldanma ---

@cue("voice/hum", db=-20, window=0.3)
def voice_hum(_):
    """'Mmm'. Dönen ses; perdesini oyun boya göre değiştirir (1,0 = 1,85 m)."""
    t = np.arange(seconds(3.0)) / SR
    phase = 2 * np.pi * 138 * t + 0.35 * np.sin(2 * np.pi * 5 * t) + 0.6 * np.sin(2 * np.pi * t)
    glottis = sum(np.sin(k * phase) / k**1.3 for k in range(1, 26)) + noise(3.0, 5) * 0.02
    hz = np.fft.rfftfreq(len(glottis), 1 / SR)
    nasal = 1 / (1 + ((hz - 270) / 90) ** 2) + 0.18 / (1 + ((hz - 1000) / 160) ** 2) + 0.08 / (1 + ((hz - 2200) / 250) ** 2)
    return np.fft.irfft(np.fft.rfft(glottis) * nasal, len(glottis))


def build(name):
    make, index, numbered, db, quality, window = RECIPES[name]
    x = level(audible_bass(make(index)), db, window=window)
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
