"""Soygunun sonundaki kısa sahneler: kamyonetle kaçış, zindan, zafer. Hepsi yönsüz çalar."""
import numpy as np

from dsp import *
from recipes import cue
from sfx_house import _wah
from sources import esc, kit


def _scatter(clips, at, db, speeds, seed, longest=0.25):
    """Aynı birkaç kaydı her seferinde başka perdede saçar: tuğla, kıvılcım, terlik."""
    rng = np.random.default_rng(seed)
    parts = []
    for t, loud in zip(at, db):
        x = pitch(clips[rng.integers(len(clips))], rng.uniform(*speeds))[: seconds(longest)]
        parts.append((level(fade(x, 0.0005, 0.03), loud, window=0.03), t, 0))
    return mix(*parts)


# Motorun devri: gaza basar, 0,5. saniyede duvara toslar, iki kez vites atar.
REVS = [(0, 0.75), (0.45, 1.6), (0.55, 0.95), (2.1, 1.75), (2.25, 1.15), (4.1, 1.7), (4.25, 1.25), (6.2, 1.6), (8, 1.45)]


@cue("finale/drive", db=-17, window=0.3)
def finale_drive(_):
    """Eski kamyonet: lastik öter, motor pat pat bağırır, yük şangırdar, uzaklaşıp söner."""
    t, revs = zip(*REVS)
    curve = np.interp(np.linspace(0, 8, 400), t, revs)
    hum = pitch(kit("freesound/generator-2", 0.5, 14.0), curve, 8)[: seconds(8)]
    putt = tone(curve * 38, 8, (1, 0.7, 0.5, 0.35))
    engine = level(np.tanh(level(hum, -14) * 3) * (0.6 + 0.4 * np.clip(putt, -1, 1)), -19) + level(lowpass(np.tanh(putt * 2), 900), -25)
    road = level(bandpass(noise(8, 3), 150, 1400), -31)
    bumps = [0.56, 1.35, 1.95, 2.9, 3.7, 4.8, 5.6]
    clank = _scatter([trim(kit(f"impact-sounds/impactMetal_medium_00{i}")) for i in range(4)], bumps, [-14, -26, -24, -26, -25, -28, -30], (0.6, 0.8), 5)
    loot = _scatter([kit("rpg-audio/handleCoins"), kit("rpg-audio/handleCoins2")], [b + 0.06 for b in bumps], [-20, -29, -28, -30, -29, -32, -34], (0.9, 1.1), 6, 0.5)
    skid = fade(kit("freesound/tire_skid-2", 0.0, 0.55), 0.03, 0.15)
    swerve = fade(kit("freesound/tire_skid-3", 0.2, 1.1), 0.05, 0.4)
    bang = lowpass(kit("freesound/firework-1", 1.37, 1.75), 2500)
    x = mix((engine, 0, 0), (road, 0, 0), (clank, 0, 0), (loot, 0, 0), (level(skid, -23), 0.02, 0), (level(swerve, -27), 0.95, 0),
            (level(bang, -20), 2.17, 0), (level(bang, -25), 4.17, 0))[: seconds(8)]
    # Uzaklaşan sesin tizi de gider.
    far = np.clip((np.arange(len(x)) / SR - 3.5) / 4.0, 0, 1)
    x = x * (1 - far) + lowpass(x, 900) * far
    return shape(x, [(0, 0), (0.08, 1), (3.5, 1), (6.0, 0.45), (8, 0)])


@cue("finale/crash", 2, -11)
def finale_crash(i):
    """Taş duvar patlar, tuğlalar yola saçılır."""
    slam = trim(kit(f"opengameart/ground_slam-{[1, 4][i]}"), -25)
    boom = lowpass(pitch(kit("impact-sounds/impactPunch_heavy_001"), 0.45), 400)
    stones = [trim(kit(f"impact-sounds/impactMining_00{n}"), -30) for n in range(5)]
    rng = np.random.default_rng(70 + i)
    at = np.sort(np.r_[rng.uniform(0.01, 0.35, 16), 0.35 + rng.beta(1.2, 2.4, 22) * 1.3])
    bricks = _scatter(stones, at, -15 - 11 * at + rng.uniform(-4, 2, len(at)), (0.55, 1.1), 80 + i)
    dust = shape(bandpass(noise(1.6, 9 + i), 500, 5000), [(0, 0), (0.03, 1), (0.3, 0.35), (1.6, 0)])
    return fade(mix((level(pitch(slam, 0.75), -12), 0, 0), (level(boom, -14), 0, 0), (bricks, 0, 0), (level(dust, -24), 0, 0)), 0.001, 0.2)


@cue("finale/crowd", db=-14, window=0.3)
def finale_crowd(_):
    """On sahip birden söylenerek koşar: her birinin sesi başka kalınlıkta, terlikleri şap şap."""
    rng = np.random.default_rng(10)
    grumbles = [[(50, 56, 0.2, 0.05, 1.0, 0), (55, 50, 0.3, 0.12, 0.9, 0)], [(47, 45, 0.16, 0.05, 0.5, -2), (48, 47, 0.14, 0.05, 0.6, -2), (50, 45, 0.35, 0.1, 0.8, 0)],
                [(55, 61, 0.4, 0.15, 1.0, 0)], [(45, 47, 0.13, 0.04, 0.5, -2), (47, 48, 0.13, 0.04, 0.7, -1), (48, 54, 0.3, 0.12, 1.0, 0)]]
    parts = []
    for man in range(10):
        words = [grumbles[n] for n in rng.permutation(4)] + [grumbles[man % 4]]
        voice = pitch(_wah(sum(words, [])), [0.8, 1.25, 0.92, 1.12, 0.86, 1.3, 1.0, 1.18, 0.96, 1.06][man])
        parts.append((voice, 0.05 + 0.06 * man, rng.uniform(-5, 0)))
    slaps = [pitch(kit(f"impact-sounds/footstep_carpet_00{n}"), 0.8) for n in range(5)]
    steps = np.sort(np.concatenate([rng.uniform(0, 0.3) + np.arange(0, 3.7, rng.uniform(0.26, 0.34)) for _ in range(10)]))
    feet = _scatter(slaps, steps, rng.uniform(-29, -23, len(steps)), (0.8, 1.2), 11, 0.12)
    x = mix((level(mix(*parts), -15, window=0.3), 0, 0), (feet, 0, 0))[: seconds(4)]
    return shape(x, [(0, 0), (0.25, 0.7), (1.2, 1), (3.0, 0.9), (4, 0)])


@cue("finale/firework", 3, -14)
def finale_firework(i):
    """Patlar, kıvılcımları çıtırdayarak söner."""
    bang, crackle = [(("firework-4", 1.56, 2.9), ("firework-2", 3.15, 4.9)), (("firework-1", 1.36, 1.8), ("firework-1", 1.8, 2.42)),
                     (("firework-2", 0.0, 1.0), ("firework-2", 3.4, 4.9))][i]
    bang = fade(kit(f"freesound/{bang[0]}", *bang[1:]), 0.001, 0.3)
    sparks = fade(highpass(pitch(kit(f"freesound/{crackle[0]}", *crackle[1:]), [1.0, 0.85, 1.2][i]), 1500), 0.08, 0.5)
    boom = lowpass(pitch(kit("impact-sounds/impactPunch_heavy_003"), [0.5, 0.6, 0.42][i]), 350)
    return mix((level(trim(bang, -40), -14), 0, 0), (level(boom, -18), 0, 0), (level(sparks, -25), 0.22, 0))


@cue("finale/pillow", 2, -14)
def finale_pillow(i):
    """Yastık yüze çarpar: tok bir 'puf', tüy hışırtısı, yastığın içinden bir 'mmf'."""
    puff = lowpass(pitch(kit(f"impact-sounds/impactSoft_heavy_00{i + 1}"), [0.85, 0.75][i]), 1500)
    slap = lowpass(pitch(kit("opengameart/slap-1"), 0.7), 2500)
    down = highpass(kit(f"rpg-audio/cloth{i + 1}"), 1500)[: seconds(0.3)]
    grunt = lowpass(_wah([[(52, 46, 0.28, 0, 0.1, 0)], [(55, 47, 0.32, 0, 0.12, 0)]][i]), 900)
    return fade(mix((level(puff, -14), 0, 0), (level(slap, -19), 0, 0), (level(fade(down, 0.01, 0.15), -27), 0.03, 0), (level(grunt, -19), 0.13, 0))[: seconds(0.46)], 0.001, 0.06)
