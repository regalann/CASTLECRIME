"""Hırsızların kışkırtıcı hareketlerinin sesleri. Her vuruş ayrı dosyadır; ritmi ve ezgiyi ../emote_sounds.gd çalar.
Perdeleri 1,85 m boyundaki oyuncuya göredir, oyun boya göre inceltip kalınlaştırır."""
import numpy as np

from dsp import *
from recipes import cue
from sfx_obstacles import _piece
from sources import esc, kit, vsco


def _voice(hz, duration, track, seed):
    """İnsan gırtlağı: hafif titrek, burundan."""
    n = seconds(duration)
    t = np.arange(n) / SR
    curve = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(hz)), hz) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
    phase = 2 * np.pi * np.cumsum(curve) / SR
    glottis = sum(np.sin(k * phase) / k**1.1 for k in range(1, 30)) + noise(duration, seed) * 0.03
    return formants(glottis, track)


@cue("emote/na", 2, -17, window=0.1)
def emote_na(i):
    """Nanik ezgisinin tek hecesi: 'na'. Notası sol (196 Hz)."""
    vowel = [(760, 1350), (680, 1650)][i]
    track = [(0, 260, 1000, 0.05), (0.05, 300, 1100, 0.1), (0.09, *vowel, 1), (0.2, *vowel, 1), (0.29, 420, 1150, 0.4)]
    x = _voice([190, 196, 196, 196, 188], 0.29, track, 50 + i)
    return shape(x, [(0, 0), (0.025, 0.55), (0.08, 0.7), (0.11, 1), (0.2, 0.85), (0.29, 0)])


@cue("emote/cluck", 4, -17, window=0.05)
def emote_cluck(i):
    """'Bık'. Arkası temiz tek gıdaklama."""
    at = [0.155, 0.4, 0.68, 1.015][i]
    return fade(highpass(kit("freesound/chicken-1", at, at + 0.1), 250), 0.003, 0.03)


@cue("emote/bagawk", 2, -15, window=0.1)
def emote_bagawk(i):
    """'Bıgaaak!': uzayan gıdaklama."""
    x = [kit("freesound/chicken-3", 0.72, 1.3), kit("freesound/chicken-2", 0.305, 0.78)][i]
    return fade(highpass(x, 300), 0.02, 0.05)


@cue("emote/flap", 3, -25)
def emote_flap(i):
    """Dirsekle çırpılan kanat: kolun kumaşı 'fup' diye gövdeye vurur."""
    cloth = kit(f"rpg-audio/cloth{i + 1}")
    swish = shape(bandpass(noise(0.16, 60 + i), 300, 1800), [(0, 0), (0.03, 1), (0.16, 0)])
    pat = lowpass(pitch(kit(f"impact-sounds/impactSoft_medium_00{i}"), 1.2), 1600)
    return fade(mix((level(cloth, -28), 0, 0), (level(swish, -31), 0, 0), (level(pat, -25), 0.005, 0))[: seconds(0.22)], 0.002, 0.08)


@cue("emote/clap", 4, -15)
def emote_clap(i):
    """Boş salonda tek, ağır el çırpma. Avuçlar çukur, o yüzden tok."""
    start = [2.22, 2.7, 3.05, 3.47][i]
    x = esc("2-76408-A", start, start + 0.4)
    x = x[max(np.argmax(np.abs(x) > np.abs(x).max() * 0.2) - 60, 0) :]
    palm = lowpass(pitch(kit(f"impact-sounds/impactPunch_medium_00{i}"), 1.1), 700)
    return fade(mix((level(pitch(x, 0.82), -15), 0, 0), (level(palm, -23), 0, 0)), 0.001, 0.12)


@cue("emote/bounce", 3, -19)
def emote_bounce(i):
    """Jöle gibi: 'bıngıl'."""
    wobble = tone([150, 260, 170, 210, 160], 0.2, (1, 0.45, 0.2, 0.1)) * (1 + 0.5 * np.sin(2 * np.pi * 21 * np.arange(seconds(0.2)) / SR))
    wobble = shape(wobble, [(0, 0), (0.012, 1), (0.07, 0.5), (0.2, 0)])
    wet = lowpass(pitch(kit(f"opengameart/squish-{[1, 3, 4][i]}"), 0.9)[: seconds(0.12)], 3500)
    return fade(mix((level(pitch(wobble, [1.0, 1.08, 0.94][i]), -19), 0, 0), (level(fade(wet, 0.002, 0.05), -28), 0, 0)), 0.001, 0.03)


@cue("emote/kick", db=-15)
def emote_kick(_):
    thud = lowpass(pitch(kit("impact-sounds/impactPunch_heavy_002"), 0.7), 900)
    boom = shape(tone([150, 75, 58, 52], 0.2, (1, 0.3)), [(0, 1), (0.05, 0.8), (0.2, 0)])
    return fade(mix((level(thud, -20), 0, 0), (level(boom, -16), 0, 0))[: seconds(0.22)], 0.001, 0.08)


@cue("emote/bass", db=-18, window=0.1)
def emote_bass(_):
    """Alaycı tuba: kısa 'pom'. Notası do."""
    return fade(_piece([("tuba", "C2", 0, 0.5, 0.8, 0), ("bassoon", "C3", 0, 0.5, 0.6, -6)], 150, 1, 1.0)[: seconds(0.36)], 0.0, 0.12)


@cue("emote/crank", 3, -24)
def emote_crank(i):
    """Görünmez kurma kolunun tek dişi: 'tık'."""
    tooth = trim(kit(f"opengameart/clock_tick-{[1, 2, 4][i]}"), -30, 0.001)
    return fade(pitch(tooth, 1.15)[: seconds(0.07)], 0.0005, 0.03)


@cue("emote/ting", db=-17)
def emote_ting(_):
    """Parmak yay gibi fırlar: 'boing', ucunda parlayan 'tıng'."""
    spring = kit("opengameart/spring-4")
    ring = _piece([("glock", "E6", 0, 1, 0.7, 0), ("glock", "B6", 0.12, 1, 0.5, -4)], 120, 2, 1.0)
    return fade(mix((level(spring, -21), 0, 0), (level(ring, -18), 0, 0))[: seconds(1.0)], 0.0005, 0.4)


@cue("emote/smack", 2, -14)
def emote_smack(i):
    """Yumruk avuca oturur: 'şlak'."""
    slap = pitch(kit("opengameart/slap-1"), [0.95, 1.08][i])
    fist = lowpass(kit(f"impact-sounds/impactPunch_medium_00{i + 1}"), 1500)
    return fade(mix((level(slap, -15), 0, 0), (level(fist, -18), 0, 0))[: seconds(0.26)], 0.001, 0.08)


def _whistle(notes, seed):
    """Dudak ıslığı. notes: (başlangıç Hz eğrisi, süre, sonraki boşluk)."""
    parts, at = [], 0.0
    for n, (hz, duration, gap) in enumerate(notes):
        t = np.arange(seconds(duration)) / SR
        x = tone(hz, duration, (1, 0.06)) * (1 + 0.06 * np.sin(2 * np.pi * 6 * t))
        breath = bandpass(noise(duration, seed + n), hz[0] * 0.8, hz[0] * 1.6) * 0.12
        parts.append((shape(x + breath, [(0, 0), (0.03, 1), (duration - 0.06, 0.8), (duration, 0)]), at, 0))
        at += duration + gap
    return mix(*parts)


@cue("emote/whistle_down", db=-21, window=0.15)
def emote_whistle_down(_):
    """Acıyan ıslık: 'fiu, fiuuu'."""
    return _whistle([([1500, 1620, 1250], 0.26, 0.08), ([1420, 1500, 1050, 720], 0.62, 0)], 81)


@cue("emote/whistle_up", db=-21, window=0.15)
def emote_whistle_up(_):
    """Köpek çağırır gibi: 'fuit!'"""
    return _whistle([([1250, 1350, 2100], 0.27, 0)], 85)
