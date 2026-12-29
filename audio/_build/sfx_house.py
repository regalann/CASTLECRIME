"""Her şatoda duyulan sesler: adımlar, kedi, şato sahibi, eşyalar, ortam, arayüz."""
import numpy as np
from scipy.signal import fftconvolve

from dsp import *
from recipes import cue
from sources import esc, kit, vcsl, vsco


# --- Adımlar: zemin türüne göre beşer çeşit ---

#: Üç yürüyüşün kulağa gelen düzeyi (dB, cue'da ear=True). Farkın çoğu kayıttadır ki yakında tavana dayanan adımda da
#: kalsın; geri kalanını oyun ekler (AudioRules.GAIT_DB). Hışırtı ve çıtırtı da aynı sırada olmalı: baslar küçük
#: hoparlörde duyulmaz, geriye yalnızca onlar kalır.
SNEAK, WALK, RUN = -36, -27.5, -21


def _grit(i, db):
    """Tabanın çıtırtısı; db, adımın geri kalanına göre."""
    return level(fade(highpass(_snow(i), 2200)[: seconds(0.09)], 0.003, 0.05), db)


def _heel_toe(floor, i, toe_db, grit_db):
    """Yürüyüş: topuk, ardından usulca burun."""
    heel, toe = (trim(kit(f"impact-sounds/footstep_{floor}_00{n}"), -35) for n in (i, (i + 2) % 5))
    step = mix((heel, 0, 0), (level(fade(pitch(toe, 1.2), 0.003, 0.03), loudest(heel) + toe_db), 0.085, 0))
    return fade(mix((step, 0, 0), (_grit(i, loudest(step) + grit_db), 0.006, 0), (_grit((i + 1) % 5, loudest(step) + grit_db - 5), 0.09, 0)), 0.001, 0.05)


@cue("step/stone", 5, WALK, ear=True)
def step_stone(i):
    return lowpass(_heel_toe("concrete", i, -8, -9), 7500)


@cue("step/wood", 5, WALK, ear=True)
def step_wood(i):
    return _heel_toe("wood", i, -9, -14)


@cue("step/carpet", 5, WALK, ear=True)
def step_carpet(i):
    return _heel_toe("carpet", i, -8, -14)


@cue("step/grass", 5, WALK, ear=True)
def step_grass(i):
    return _heel_toe("grass", i, -7, -14)


# Koşu ve parmak ucu ayrı kayıtlardır; üç yürüyüş yalnızca gürlükle ayrılsaydı yakında aynı duyulurdu.
# Koşan ayak tek parça ve sert iner, arkasından sürter.
# Parmak ucunda vuruş yoktur: taban yavaşça yayılır, topuk usulca iner, pantolon hışırdar. Saniyede dört adım
# atılır; ses bir sonrakine değmeden biter ki adımlar tek tek seçilsin.

def _thud(name, i, speed, hz):
    return trim(lowpass(pitch(kit(f"impact-sounds/{name}_00{i}"), speed), hz), -30)


def _snow(i, speed=1.0):
    return trim(highpass(pitch(kit(f"impact-sounds/footstep_snow_00{i}"), speed), 200), -35)


def _swish(i, speed):
    """Halıda sürünen taban."""
    a, b = [(2.03, 2.30), (2.50, 2.80), (2.03, 2.26), (2.54, 2.80), (2.85, 3.03)][i]
    return shape(bandpass(pitch(esc("5-234855-A", a, b), speed), 350, 4500), [(0, 0), (0.05, 1), (0.1, 0.55), (0.19, 0)])[: seconds(0.19)]


def _soft(x):
    """Sessiz yürüyüşün hışırtısı boğuktur; tizi kalırsa normal adımdan daha çok duyulur."""
    return lowpass(x, 1900, 2)


def _cloth(i):
    x = bandpass(kit(f"rpg-audio/{['cloth2', 'cloth4', 'cloth1', 'cloth3', 'clothBelt'][i]}", 0.03), 1000, 6000)
    return shape(x[: seconds(0.16)], [(0, 0), (0.06, 1), (0.16, 0)])


@cue("step/stone_run", 5, RUN, ear=True)
def step_stone_run(i):
    at = [0.388, 0.930, 2.564, 3.646, 4.184][i]
    heel = highpass(esc("1-155858-E", at - 0.004, at + 0.07), 110)
    sole = highpass(esc("1-155858-E", at + 0.07, at + 0.24), 300)
    grit = highpass(_snow(i), 2500)[: seconds(0.14)]
    return fade(mix((level(heel, -16), 0, 0), (level(_thud("impactSoft_heavy", i, 0.95, 480), -18), 0.002, 0),
                    (level(sole, -23), 0.035, 0), (level(fade(grit, 0.02, 0.08), -29), 0.05, 0)), 0.001, 0.08)


@cue("step/wood_run", 5, RUN, ear=True)
def step_wood_run(i):
    at = [0.578, 1.122, 1.708, 2.250, 2.850][i]
    heel = esc("5-51149-A", at - 0.004, at + 0.10)
    sole = fade(esc("5-51149-A", at + 0.09, at + 0.32), 0.01, 0.1)
    return fade(mix((level(heel, -17), 0, 0), (level(sole, -18), 0.03, 0),
                    (level(_thud("impactWood_heavy", i, 0.62, 700), -17), 0.002, 0)), 0.001, 0.1)


@cue("step/carpet_run", 5, RUN, ear=True)
def step_carpet_run(i):
    at = [3.848, 4.192, 3.468, 3.148, 3.848][i]
    hit = highpass(esc("5-234855-A", at - 0.004, at + 0.16), 90)
    foot = pitch(trim(kit(f"impact-sounds/footstep_carpet_00{i}")), 0.78)
    return fade(mix((level(hit, -21), 0, 0), (level(foot, -18), 0.002, 0), (level(_thud("impactSoft_medium", i, 0.72, 800), -18), 0, 0),
                    (level(_swish(i, 1.35), -25), 0.02, 0)), 0.001, 0.07)


@cue("step/grass_run", 5, RUN, ear=True)
def step_grass_run(i):
    at = [0.536, 1.246, 1.996, 2.634, 3.988][i]
    leaves = highpass(esc("4-218304-A", at - 0.004, at + 0.24), 150)
    foot = pitch(trim(kit(f"impact-sounds/footstep_grass_00{i}")), 0.75)
    return fade(mix((level(leaves, -19), 0, 0), (level(foot, -18), 0.002, 0), (level(fade(_snow(i, 1.1), 0.004, 0.06), -22), 0.01, 0),
                    (level(_thud("impactSoft_heavy", i, 0.8, 380), -19), 0, 0)), 0.001, 0.08)


@cue("step/stone_sneak", 5, SNEAK, ear=True)
def step_stone_sneak(i):
    toe = fade(trim(lowpass(pitch(kit(f"impact-sounds/footstep_concrete_00{i}"), 0.8), 1100), -30), 0.012, 0.05)
    return fade(_soft(mix((level(_swish(i, 1.2), -17), 0, 0), (level(toe, -26), 0.015, 0), (level(toe, -29), 0.11, 0),
                    (level(_cloth(i), -23), 0.05, 0))), 0.01, 0.05)


@cue("step/wood_sneak", 5, SNEAK, ear=True)
def step_wood_sneak(i):
    at = [0.596, 1.178, 1.830, 3.748, 2.420][i]
    board = lowpass(esc("4-198962-B", at - 0.01, at + 0.2), 900)
    return fade(_soft(mix((level(fade(board, 0.03, 0.1), -20), 0, 0), (level(_swish(i, 1.0), -21), 0.005, 0), (level(_cloth(i), -23), 0.05, 0))), 0.01, 0.05)


@cue("step/carpet_sneak", 5, SNEAK, ear=True)
def step_carpet_sneak(i):
    return fade(_soft(mix((level(lowpass(_swish(i, 0.85), 3000), -18), 0, 0), (level(lowpass(_cloth(i), 4000), -23), 0.05, 0))), 0.01, 0.05)


@cue("step/grass_sneak", 5, SNEAK, ear=True)
def step_grass_sneak(i):
    clip, a, b = [("leaves-3", 0.05, 0.40), ("leaves-5", 0.30, 0.66), ("leaves-1", 0.02, 0.36), ("leaves-4", 0.05, 0.42), ("leaves-5", 0.70, 1.05)][i]
    rustle = shape(bandpass(kit(f"opengameart/{clip}", a, b), 500, 6000), [(0, 0), (0.06, 1), (0.12, 0.5), (0.21, 0)])[: seconds(0.21)]
    toe = fade(trim(lowpass(pitch(kit(f"impact-sounds/footstep_grass_00{i}"), 0.8), 1200), -30), 0.012, 0.05)
    return fade(_soft(mix((level(rustle, -18), 0, 0), (level(toe, -25), 0.02, 0), (level(_cloth(i), -26), 0.05, 0))), 0.01, 0.05)


@cue("step/gold_run", 4, RUN + 4, ear=True)
def step_gold_run(i):
    """Altın yığınında koşmak: her adımda bir avuç para saçılır."""
    spill = pitch(kit("rpg-audio/handleCoins2" if i % 2 else "rpg-audio/handleCoins"), 0.8 + 0.05 * i)[: seconds(0.45)]
    chips = [level(kit(f"casino-audio/chips-collide-{n}"), -21) for n in (1, 2)]
    return fade(mix((step_stone_run(i), 0, -5), (level(spill, -16), 0.01, 0), (chips[i % 2], 0.05, 0), (chips[1 - i % 2], 0.14, -3)), 0.001, 0.1)


@cue("step/gold_sneak", 4, SNEAK + 4, ear=True)
def step_gold_sneak(i):
    """Parmak ucunda bile birkaç para kayar."""
    slide = pitch(kit("rpg-audio/handleCoins" if i % 2 else "rpg-audio/handleCoins2"), 1.05 - 0.05 * i)[: seconds(0.22)]
    chip = kit(f"casino-audio/chips-collide-{i % 2 + 1}")[: seconds(0.12)]
    return fade(mix((level(_swish(i, 1.1), -21), 0, 0), (level(fade(slide, 0.05, 0.1), -22), 0.02, 0), (level(chip, -26), 0.12, 0)), 0.01, 0.05)


@cue("step/heavy", 4, -15)
def step_heavy(i):
    """Uzun oyuncunun adımına eklenen gümbürtü."""
    thud = pitch(kit(f"impact-sounds/impactSoft_heavy_00{i}"), 0.62)
    knock = lowpass(pitch(kit(f"impact-sounds/impactWood_heavy_00{i}"), 0.7), 900)
    return fade(trim(mix((lowpass(thud, 500), 0, 0), (knock, 0.004, -8))), 0.001, 0.08)


@cue("step/quake", 4, -15, window=0.12)
def step_quake(i):
    """Devin adımı: gümbürtünün ardından uzun uzun inleyen taşlar ve raflarda şıngırdayan tabaklar.
    İlk vuruş `step/heavy` ile üst üste bindiği için hafiftir; asıl ağırlık kuyruktadır."""
    boom = lowpass(pitch(kit(f"impact-sounds/impactSoft_heavy_00{i}"), 0.42), 380)
    stones = lowpass(pitch(kit(f"impact-sounds/impactMining_00{i}"), 0.5), 1400)
    rumble = shape(bandpass(noise(1.15, 40 + i), 70, 420), [(0, 0), (0.05, 1), (0.3, 0.6), (0.7, 0.25), (1.15, 0)])
    parts = [(level(boom, -19), 0, 0), (level(stones, -21), 0.04, 0), (level(rumble, -15), 0.03, 0)]
    for n, (at, speed) in enumerate([(0.10, 1.0), (0.18, 1.12), (0.25, 0.94), (0.36, 1.06), (0.50, 1.2), (0.66, 0.9)]):
        plate = highpass(pitch(kit(f"impact-sounds/impactGlass_light_00{(i + n) % 4}"), speed), 900)
        parts.append((level(plate, -27 - 2.0 * n), at + 0.013 * i, 0))
    return fade(trim(mix(*parts)), 0.001, 0.25)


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

@cue("cat/sleep", db=-24, window=0.4, looped=True)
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


@cue("cat/drink", db=-24, window=0.3, looped=True)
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

@cue("owner/snore", db=-17, window=0.4, looped=True)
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
        x = pitch(x, 2 ** (bend / 12), duration)[: seconds(duration)]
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


@cue("owner/bonk", 3, -12)
def owner_bonk(i):
    """Uyurken kafasına eşya yer: içi boş bir 'tok', ardından homurtu."""
    block = "Idiophones/Struck Idiophones/Woodblock/wood_click_ff.wav"
    tok = trim(pitch(vcsl(block), [0.54, 0.6, 0.48][i]))
    skull = trim(lowpass(pitch(vcsl("Idiophones/Struck Idiophones/Slit Drum/LogDrumLo_MedM_v3_rr1_Sum.wav"), [1.5, 1.7, 1.35][i]), 1500))[: seconds(0.2)]
    grunt = _wah([[(54, 46, 0.3, 0, 0.6, 0)], [(47, 48, 0.1, 0.03, 0.2, -4), (53, 45, 0.32, 0, 0.8, 0)], [(50, 42, 0.42, 0, 0.3, 0)]][i])
    snort = fade(pitch(esc("2-52001-B", 3.0, 3.3), 1.05), 0.02, 0.1)
    return mix((level(tok, -12), 0, 0), (level(fade(skull, 0.001, 0.08), -17), 0.001, 0), (level(grunt, -15), 0.17, 0), (level(snort, -23), 0.15, 0))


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


@cue("height/grow", db=-22, window=0.3, looped=True)
def height_grow(_):
    return _stretch(720, 12.5)


@cue("height/shrink", db=-23, window=0.3, looped=True)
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


# Nefesler oyuncunundur: Sfx, sesi çıkaranın boyuna göre kalınlaştırır.

def _breath(clip, a, b, speed=0.85):
    x = highpass(pitch(esc(clip, a, b), speed), 280)
    return fade(x, 0.04, 0.1)


@cue("hide/breath", 5, -23, window=0.2)
def hide_breath(i):
    """Dolapta: içine çeker, titreyerek bırakır."""
    if i < 3:
        clip, a, b = [("3-112557-B", 0.04, 0.98), ("3-112557-B", 0.99, 2.02), ("3-112557-A", 0.98, 1.90)][i]
        x = _breath(clip, a, b, 0.8)
        t = np.arange(len(x)) / SR
        return x * (1 - 0.3 * (t / t[-1]) * (1 + np.sin(2 * np.pi * (8 + i) * t)))
    return _breath(*[("3-166125-A", 0.85, 2.15), ("3-166125-B", 3.05, 4.15)][i - 3], 0.95)


@cue("hide/hold", 3, -20, window=0.12)
def hide_hold(i):
    """Sahip yaklaştı: hızlıca içine çeker ve tutar."""
    x = [lambda: kit("freesound/gasp-1", 0.03, 0.36), lambda: kit("freesound/gasp-2", 0.02, 0.38), lambda: kit("freesound/gasp-3", 2.29, 2.64)][i]()
    return fade(highpass(pitch(x, [0.95, 1.0, 0.92][i]), 250), 0.03, 0.05)


@cue("hide/gasp", 3, -14, window=0.12)
def hide_gasp(i):
    """Nefesi yetmedi: patlar gibi bırakır, gürültüyle içine çeker."""
    if i == 0:
        return fade(highpass(esc("3-112557-A", 2.52, 3.66), 180), 0.01, 0.12)
    burst = fade(highpass(esc("1-30709-A", 1.80, 2.45), 200), 0.01, 0.2)
    if i == 1:
        return mix((level(burst, -15), 0, 0), (level(fade(kit("freesound/gasp-2", 0.0, 0.4), 0.02, 0.08), -16), 0.5, 0),
                   (level(_breath("3-112557-A", 3.66, 4.02, 0.9), -24), 0.95, 0))
    return mix((level(fade(highpass(kit("freesound/gasp-3", 0.05, 0.3), 200), 0.01, 0.1), -16), 0, 0),
               (level(fade(highpass(esc("3-112557-A", 3.28, 3.66), 180), 0.02, 0.05), -14), 0.24, 0), (level(burst, -20), 0.62, 0))


@cue("hide/creak", 4, -23, window=0.12)
def hide_creak(i):
    """Dolabın kapağı içeriden aralanır: kısık, ince, uzayan bir gıcırtı."""
    clip, a, b, speed = [("1-51805-C", 3.53, 3.99, 0.72), ("3-103401-B", 2.95, 3.66, 0.95), ("1-51805-E", 3.76, 4.40, 0.8), ("3-103401-B", 3.68, 4.31, 1.05)][i]
    return fade(highpass(pitch(esc(clip, a, b), speed), 300), 0.06, 0.12)


@cue("hide/heartbeat", db=-18, window=0.2, looped=True)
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


@cue("item/pour_corn", 2, -21)
def pour_corn(i):
    """Bir avuç mısır taşa saçılır: önce sağanak, sonra seken son taneler."""
    dice = [trim(kit(f"casino-audio/die-throw-{n}"))[: seconds(0.03)] for n in (1, 2, 3, 4)]
    rng = np.random.default_rng(40 + i)
    at = np.r_[rng.beta(1.4, 2.2, 80) * 0.42, 0.4 + np.cumsum(rng.uniform(0.03, 0.08, 6))]
    grains = [(level(fade(highpass(pitch(dice[rng.integers(4)], rng.uniform(1.5, 2.6)), 900), 0.0005, 0.008),
                     rng.uniform(-34, -24) if t < 0.4 else -28 - 25 * (t - 0.4), window=0.01), t, 0) for t in at]
    return fade(mix(*grains), 0.001, 0.05)


@cue("item/pour_biscuit", 2, -22)
def pour_biscuit(i):
    """Kuru bisküvi yere konur: hafif bir tık, dökülen kırıntılar."""
    tap = highpass(trim(pitch(kit(f"impact-sounds/impactWood_light_00{i}"), 1.5)), 300)[: seconds(0.08)]
    crumbs = fade(highpass(pitch(kit("opengameart/eat-2", 0.12, 0.42), [1.25, 1.1][i]), 1200), 0.004, 0.12)
    return fade(mix((level(tap, -21), 0, 0), (level(crumbs, -25), 0.015, 0), (level(pitch(tap, 1.15), -27), 0.13 + 0.03 * i, 0)), 0.001, 0.05)


@cue("item/pour_fish", 2, -19)
def pour_fish(i):
    """Islak balık yere şap diye iner, kuyruğu bir daha çarpar."""
    slap = pitch(kit("opengameart/slap-1"), [0.8, 0.9][i])
    wet = kit("opengameart/squish-5" if i else "opengameart/squish-1")
    body = lowpass(pitch(kit(f"impact-sounds/impactSoft_medium_00{i}"), 0.9), 500)
    tail = highpass(pitch(slap, 1.4), 400)[: seconds(0.12)]
    return fade(mix((level(slap, -20), 0, 0), (level(wet, -23), 0.03, 0), (level(body, -21), 0, 0),
                    (level(fade(tail, 0.002, 0.05), -27), 0.27 + 0.05 * i, 0)), 0.001, 0.06)


# --- Süre ---

@cue("time/tick", 2, -20)
def time_tick(i):
    return kit(["opengameart/clock_tick-3", "opengameart/clock_tick-4"][i])


@cue("time/bell", db=-13, window=0.3)
def time_bell(_):
    """Kule saati: soygun başlar, biter."""
    return fade(highpass(esc("5-219044-A", 1.55, 5.0), 120, 3), 0.002, 1.6)


# --- Ortam ---

@cue("ambience/night", db=-26, quality=2, window=1.0, looped=True)
def ambience_night(_):
    """Taş duvarların dışında uğuldayan rüzgâr. Dönen ses."""
    wind = kit("opengameart/wind-4", 0.4, 14.6)
    gust = fade(kit("opengameart/wind-2"), 0.5, 1.0)
    deep = lowpass(pitch(wind, 0.8), 700)
    return loop(mix((level(deep, -27, window=1.0), 0, 0), (level(gust, -33, window=0.5), 2.5, 0), (level(pitch(gust, 0.8), -34, window=0.5), 9, 0))[: seconds(16)], 1.5)


@cue("ambience/crickets", db=-30, quality=2, window=0.5, looped=True)
def ambience_crickets(_):
    return loop(highpass(kit("opengameart/crickets-2", 0.3, 14.8), 1500), 1.0)


@cue("ambience/fire", db=-27, quality=3, window=0.5, looped=True)
def ambience_fire(_):
    roar = kit("opengameart/campfire-1", 0.3, 9.3)
    crackle = np.concatenate([esc("3-145774-A", 0, 5), esc("3-145774-A", 0, 5)[::-1]])[: len(roar)]
    return loop(level(roar, -29, window=0.5) + level(crackle, -30, window=0.5), 0.8)


@cue("ambience/clock_big", db=-24, quality=2, looped=True)
def ambience_clock_big(_):
    """Sarkaçlı saat: tik... tak. Dönen ses."""
    tick = fade(lowpass(pitch(kit("opengameart/clock_tick-4"), 0.7), 4500), 0.001, 0.05)
    tock = fade(lowpass(pitch(kit("opengameart/clock_tick-4"), 0.56), 3500), 0.001, 0.05)
    knock = lowpass(pitch(kit("impact-sounds/impactWood_light_001"), 0.7), 1200)
    return wrap(mix((level(tick, -24), 0.02, 0), (level(knock, -32), 0.02, 0), (level(tock, -25), 1.02, 0), (level(pitch(knock, 0.9), -32), 1.02, 0)), 2.0)


@cue("ambience/clock_small", db=-28, quality=2, looped=True)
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


@cue("weather/thunder", 4, -27, quality=2, window=0.5)
def weather_thunder(i):
    """Uzak gök gürlemesi: patlamaz; kabarır, bulutlarda yuvarlanır, söner."""
    clip, start, end, speed = [("4-161519-A", 0.8, 4.6, 0.95), ("3-144891-A", 0.3, 4.5, 0.95), ("1-101296-B", 0.75, 4.9, 1.0), ("4-156993-A", 0.5, 3.7, 0.9)][i]
    x = fade(lowpass(pitch(esc(clip, start, end), speed), 450, 2), 0.1, 0.5)
    # Uzaktan gelen gürleme pek çok buluttan seker: çatırtısı, yavaş kabaran bu kuyrukta dağılır.
    t = np.arange(seconds(1.8)) / SR
    x = fftconvolve(x, noise(1.8, 90 + i) * t * np.exp(-4.5 * t))[: len(x) + seconds(0.7)]
    return fade(highpass(x, 40), 1.6, 1.5)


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

@cue("voice/hum", db=-20, window=0.3, looped=True)
def voice_hum(_):
    """'Mmm'. Dönen ses; perdesini oyun boya göre değiştirir (1,0 = 1,85 m)."""
    t = np.arange(seconds(3.0)) / SR
    phase = 2 * np.pi * 138 * t + 0.35 * np.sin(2 * np.pi * 5 * t) + 0.6 * np.sin(2 * np.pi * t)
    glottis = sum(np.sin(k * phase) / k**1.3 for k in range(1, 26)) + noise(3.0, 5) * 0.02
    hz = np.fft.rfftfreq(len(glottis), 1 / SR)
    nasal = 1 / (1 + ((hz - 270) / 90) ** 2) + 0.18 / (1 + ((hz - 1000) / 160) ** 2) + 0.08 / (1 + ((hz - 2200) / 250) ** 2)
    return np.fft.irfft(np.fft.rfft(glottis) * nasal, len(glottis))


# --- Elektrik kesintisi ---

def _hum(hz, duration, points):
    """Trafonun uğultusu; hz: süre boyunca perdenin geçtiği yerler."""
    return shape(lowpass(tone(hz, duration, (1, 0.7, 0.5, 0.35, 0.25, 0.18)), 1800), points)


def _switch(seed):
    """Şalterin 'tak'ı."""
    knock = shape(tone([190, 95], 0.09, (1, 0.5, 0.3)), [(0, 1), (0.03, 0.4), (0.09, 0)])
    click = shape(bandpass(noise(0.03, seed), 900, 5000), [(0, 1), (0.03, 0)])
    return mix((level(knock, -16), 0, 0), (level(click, -20), 0, 0))


@cue("night/power_off", 1, -17, window=0.1)
def power_off(_):
    """Şalter atar, uğultu inip susar."""
    hum = _hum([110, 104, 70, 38], 1.3, [(0, 1), (0.4, 0.7), (1.3, 0)])
    return fade(mix((_switch(71), 0, 0), (level(hum, -20), 0.03, 0)), 0.001, 0.2)


@cue("night/power_on", 1, -19, window=0.1)
def power_on(_):
    """Uğultu yükselir, şalter oturur."""
    hum = _hum([45, 80, 110, 110], 0.9, [(0, 0), (0.5, 0.8), (0.65, 1), (0.9, 0)])
    return fade(mix((level(hum, -21), 0, 0), (_switch(72), 0.55, 0)), 0.02, 0.15)
