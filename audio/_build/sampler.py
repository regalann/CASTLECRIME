"""Müziği gerçek enstrüman kayıtlarından çalan küçük örnekleyici."""
import re
from functools import cache

import numpy as np
from scipy.signal import fftconvolve

import sources
from dsp import SR, lowpass, pitch, seconds

NOTES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}

#: ad: (depo, klasör, dosya deseni, oktav düzeltmesi, bırakma süresi sn, en az süre sn)
#: Kısa sesler (pizzicato, staccato) kendi kendine söner; en az süre onları kesilmekten korur.
INSTRUMENTS = {
    "bass_pizz": ("vsco", "Strings/Solo Contrabass/Pizz", "*.wav", 1, 0.25, 0.9),
    "bass_spic": ("vsco", "Strings/Solo Contrabass/Spic", "*.wav", 1, 0.15, 0.4),
    "cello_pizz": ("vsco", "Strings/Cello Section/pizzT", "*.wav", 1, 0.2, 0.7),
    "cello_spic": ("vsco", "Strings/Cello Section/spic", "*.wav", 1, 0.12, 0.3),
    "cello_trem": ("vsco", "Strings/Cello Section/trem", "*.wav", 1, 0.35, 0),
    "cello": ("vsco", "Strings/Cello Section/susvib", "*.wav", 1, 0.3, 0),
    "viola_pizz": ("vsco", "Strings/Viola Section/pizz", "*.wav", 1, 0.2, 0.6),
    "viola_spic": ("vsco", "Strings/Viola Section/spic", "*.wav", 1, 0.12, 0.3),
    "viola_trem": ("vsco", "Strings/Viola Section/trem", "*.wav", 1, 0.35, 0),
    "violin_pizz": ("vsco", "Strings/Violin Section/Pizz", "*.wav", 1, 0.2, 0.6),
    "violin_spic": ("vsco", "Strings/Violin Section/Spic", "*.wav", 1, 0.12, 0.3),
    "violin_trem": ("vsco", "Strings/Violin Section/Trem", "*.wav", 1, 0.35, 0),
    "violin": ("vsco", "Strings/Violin Section/susVib", "*.wav", 1, 0.3, 0),
    "bassoon": ("vsco", "Woodwinds/Bassoon/stac", "*.wav", 1, 0.12, 0.25),
    "bassoon_long": ("vsco", "Woodwinds/Bassoon/vib", "*.wav", 1, 0.2, 0),
    "clarinet": ("vsco", "Woodwinds/Clarinet/stac", "*.wav", 1, 0.12, 0.25),
    "clarinet_long": ("vsco", "Woodwinds/Clarinet/susLong", "*.wav", 1, 0.2, 0),
    "flute": ("vsco", "Woodwinds/Flute/stac", "*.wav", 1, 0.12, 0.25),
    "flute_long": ("vsco", "Woodwinds/Flute/susvib", "*.wav", 1, 0.2, 0),
    "oboe": ("vsco", "Woodwinds/Oboe/Stacc", "*.wav", 1, 0.12, 0.25),
    "oboe_long": ("vsco", "Woodwinds/Oboe/Vib", "*.wav", 1, 0.2, 0),
    "piccolo": ("vsco", "Woodwinds/Piccolo/Stac", "*.wav", 1, 0.12, 0.2),
    "horn": ("vsco", "Brass/F Horn/stac", "*.wav", 1, 0.2, 0.3),
    "horn_long": ("vsco", "Brass/F Horn/sus", "*.wav", 1, 0.3, 0),
    "tuba": ("vsco", "Brass/Tuba/stac", "*.wav", 1, 0.15, 0.3),
    "trombone": ("vsco", "Brass/Tenor Trombone/stac", "*.wav", 1, 0.15, 0.3),
    "trombone_long": ("vsco", "Brass/OldTrombone/Sustain", "*.wav", 1, 0.2, 0),
    "trumpet": ("vsco", "Brass/Trumpet/stac", "*.wav", 1, 0.15, 0.3),
    "trumpet_long": ("vsco", "Brass/Trumpet/susvib", "*.wav", 1, 0.2, 0),
    "trumpet_mute": ("vsco", "Brass/Trumpet/harmonM-sus", "*.wav", 1, 0.2, 0),
    "harpsichord": ("vcsl", "Chordophones/Zithers/Harpsichord, Italian/Sustains/stop1", "*.wav", 1, 0.12, 0),
    "harp": ("vcsl", "Chordophones/Composite Chordophones/Concert Harp", "*.wav", 0, 0.6, 1.5),
    "glock": ("vcsl", "Idiophones/Struck Idiophones/Glockenspiel", "*.wav", 1, 0.8, 1.8),
    "chimes": ("vcsl", "Idiophones/Struck Idiophones/Hand Chimes", "*.wav", 1, 0.8, 2.0),
    "xylophone": ("vcsl", "Idiophones/Struck Idiophones/Xylophone/Hard Mallets", "*.wav", 1, 0.2, 0.6),
    "marimba": ("vcsl", "Idiophones/Struck Idiophones/Marimba", "*Outrigger*.wav", 1, 0.3, 1.0),
    "tubular": ("vcsl", "Idiophones/Struck Idiophones/Tubular Bells 1", "*.wav", 1, 1.0, 3.0),
}

DRUMS = {
    "woodblock": ("vcsl", "Idiophones/Struck Idiophones/Woodblock", "wood_click3*.wav"),
    "woodblock_low": ("vcsl", "Idiophones/Struck Idiophones/Slit Drum", "LogDrumHi*.wav"),
    "log": ("vcsl", "Idiophones/Struck Idiophones/Slit Drum", "LogDrumLo*.wav"),
    "claves": ("vcsl", "Idiophones/Struck Idiophones/Claves", "Claves1*.wav"),
    "shaker": ("vcsl", "Idiophones/Struck Idiophones/Shaker, Small", "*.wav"),
    "tambourine": ("vcsl", "Idiophones/Struck Idiophones/Tambourine 1", "Tamb1_Hit*.wav"),
    "triangle": ("vcsl", "Idiophones/Struck Idiophones/Triangles", "Triangle1_Hit_*.wav"),
    "cymbal": ("vsco", "Percussion", "cymbal-crash1_*.wav"),
    "cymbal_swell": ("vsco", "Percussion", "susCymb1-cresc-Median*.wav"),
    "snare": ("vsco", "Percussion", "Snare2-HitSN*.wav"),
    "snare_tap": ("vsco", "Percussion", "Snare2-taps*.wav"),
    "snare_roll": ("vsco", "Percussion", "Snare2-rollSN_v3*.wav"),
    "bassdrum": ("vsco", "Percussion", "BDrumNewhit*.wav"),
    "timpani_low": ("vcsl", "Membranophones/Struck Membranophones/Timpani 1/Hit", "Timpani1_Hit*.wav"),
    "timpani_roll": ("vcsl", "Membranophones/Struck Membranophones/Timpani 1/Roll", "Timpani1_Roll*.wav"),
    "slapstick": ("vcsl", "Idiophones/Struck Idiophones/Slapstick", "slapstick_rr*.wav"),
    "ratchet": ("vcsl", "Idiophones/Struck Idiophones/Ratchet", "Ratchet1_Fast*.wav"),
    "cowbell": ("vcsl", "Idiophones/Struck Idiophones/Cowbells", "*.wav"),
    "sleigh": ("vcsl", "Idiophones/Struck Idiophones/Sleigh Bells", "*.wav"),
    "guiro": ("vcsl", "Idiophones/Struck Idiophones/Guiro", "*.wav"),
    "vibraslap": ("vcsl", "Idiophones/Struck Idiophones/Vibraslap/Legacy", "*.wav"),
    "gong": ("vcsl", "Idiophones/Struck Idiophones/Gong 1", "*.wav"),
    "chime_low": ("vcsl", "Idiophones/Struck Idiophones/Tubular Bells 1", "*D4*.wav"),
    "marktree": ("vcsl", "Idiophones/Struck Idiophones/Mark Trees/Legacy", "windchimes_asc*.wav"),
}


def midi(name):
    """'F#3' -> 54 (C4 = 60)."""
    m = re.fullmatch(r"([A-G]#?)(-?\d)", name)
    return NOTES[m[1]] + 12 * (int(m[2]) + 1)


def detect(x, expected):
    """Kayıttaki gerçek perde: beklenen notanın bir oktav altı ve üstü arasında harmonik toplamı."""
    part = x[: seconds(1.2)]
    n = 2**17
    spec = np.abs(np.fft.rfft(part * np.hanning(len(part)), n))
    spec /= spec.max() + 1e-12
    grid = np.arange(expected - 25, expected + 25, 0.05)
    hz = 440 * 2 ** ((grid - 69) / 12)
    score = np.zeros(len(grid))
    for k in range(1, 7):
        at = hz * k * n / SR
        ok = at < len(spec) - 1
        score[ok] += np.interp(at[ok], np.arange(len(spec)), spec) * 0.8 ** (k - 1)
    # Alt harmoniklere kaçmasın: temel ses de duyulmalı.
    base = np.interp(hz * n / SR, np.arange(len(spec)), spec)
    return grid[np.argmax(score * (0.15 + np.minimum(base * 4, 1)))]


@cache
def _files(repo, folder, pattern):
    root = {"vsco": sources.VSCO, "vcsl": sources.VCSL}[repo]
    found = sorted((root / folder).glob(pattern))
    if not found:
        raise FileNotFoundError(f"{folder}/{pattern}")
    return found


@cache
def _sample(path):
    repo = sources.vsco if sources.VSCO in path.parents else sources.vcsl
    x = repo(path.relative_to(sources.VSCO if repo is sources.vsco else sources.VCSL), channels=2)
    mono = np.abs(x).max(axis=1)
    start = max(int(np.argmax(mono > mono.max() * 0.06)) - seconds(0.004), 0)
    return x[start:]


@cache
def _layers(name):
    """{nota: [düzey sırasına göre [çeşitler]]}. Düzey dosya adından değil, sesin kendisinden ölçülür."""
    repo, folder, pattern, octave, _, _ = INSTRUMENTS[name]
    notes = {}
    for path in _files(repo, folder, pattern):
        m = re.search(r"(?<![A-Za-z])([A-G]#?)(-?\d)(?!\d)", path.stem)
        if m:
            layer = re.search(r"_(v[l]?\d|ff|f|mf|mp|pp|p|loud|med|medium|soft)\d*(?=_|$)", path.stem)
            key = midi(m[1] + m[2]) + 12 * octave
            notes.setdefault(key, {}).setdefault(layer[1] if layer else "", []).append(path)
    order = {"pp": 0, "p": 1, "soft": 1, "mp": 2, "med": 3, "medium": 3, "mf": 3, "f": 4, "loud": 4, "ff": 5}
    return {k: [v[x] for x in sorted(v, key=lambda s: order.get(s, int(re.sub(r"\D", "", s) or 0)))] for k, v in notes.items()}


@cache
def _gain(name):
    """Enstrümanlar aynı düzeyden başlasın."""
    layers = _layers(name)
    levels = []
    for key in list(layers)[:: max(len(layers) // 5, 1)]:
        x = _sample(layers[key][-1][0])[: seconds(0.5)].mean(axis=1)
        levels.append(np.sqrt(np.mean(x**2)))
    return 0.06 / np.median(levels)


class Track:
    """Bir döngünün ya da kısa parçanın ses kaydı. Zaman vuruşla verilir."""

    def __init__(self, bpm, beats, swing=0.5, seed=1, tail=4.0):
        self.beat = 60.0 / bpm
        self.length = beats * self.beat
        self.swing = swing
        self.rng = np.random.default_rng(seed)
        self.dry = np.zeros((seconds(self.length + tail), 2))
        self.wet = np.zeros_like(self.dry)
        self.turn = {}

    def _time(self, beat):
        """Sekizlikler hafif sallanır: ikinci yarı geç gelir."""
        whole, part = divmod(beat, 1.0)
        part = part * 2 * self.swing if part < 0.5 else self.swing + (part - 0.5) * 2 * (1 - self.swing)
        return (whole + part) * self.beat

    def _place(self, x, at, gain, pan, room):
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        width = 0.5
        mid = x.mean(axis=1, keepdims=True)
        x = (mid + (x - mid) * width) * np.array([left, right]) * np.sqrt(2) * gain
        i = max(seconds(at), 0)
        n = min(len(x), len(self.dry) - i)
        if n > 0:
            self.dry[i : i + n] += x[:n]
            self.wet[i : i + n] += x[:n] * room

    def note(self, name, key, beat, length, velocity=0.7, db=0.0, pan=0.0, room=0.3, bend=None):
        if isinstance(key, str):
            key = midi(key)
        _, _, _, _, release, least = INSTRUMENTS[name]
        layers = _layers(name)
        root = min(layers, key=lambda k: (abs(k - key), k))
        steps = layers[root]
        variants = steps[min(int(velocity * len(steps)), len(steps) - 1)]
        self.turn[name] = turn = self.turn.get(name, -1) + 1
        path = variants[turn % len(variants)]
        x = _sample(path)
        ratio = 2 ** ((key - root - tuning(name, path, root)) / 12)
        start = self._time(beat)
        hold = max(self._time(beat + length) - start, least)
        need = seconds((hold + release) * max(ratio, 1) * 1.3) + 100
        x = x[:need]
        curve = ratio if bend is None else ratio * 2 ** (np.array(bend) / 12)
        x = np.stack([pitch(x[:, 0], curve, hold), pitch(x[:, 1], curve, hold)], axis=1)
        n = min(len(x), seconds(hold + release))
        x = x[:n].copy()
        r = min(seconds(release), n)
        x[n - r :] *= (np.linspace(1, 0, r) ** 1.5)[:, None]
        soft = lowpass(x, 1800 + 14000 * velocity, 1) if velocity < 0.75 else x
        gain = _gain(name) * 10 ** (db / 20) * (0.25 + 0.75 * velocity) * self.rng.uniform(0.92, 1.05)
        self._place(soft, start + self.rng.normal(0, 0.004), gain, pan, room)

    def drum(self, name, beat, velocity=0.7, db=0.0, pan=0.0, room=0.25, speed=1.0, length=None):
        files = _drum_layers(name)
        self.turn[name] = turn = self.turn.get(name, -1) + 1
        near = int(velocity * (len(files) - 1))
        path = files[min(near + turn % 2, len(files) - 1)]
        x = _sample(path)
        if speed != 1.0:
            x = np.stack([pitch(x[:, 0], speed), pitch(x[:, 1], speed)], axis=1)
        if length is not None:
            n = min(seconds(length), len(x))
            x = x[:n] * (np.linspace(1, 0, n) ** 0.7)[:, None]
        peak = np.abs(x[: seconds(0.3)]).max()
        gain = 0.22 / peak * 10 ** (db / 20) * (0.2 + 0.8 * velocity**1.5) * self.rng.uniform(0.93, 1.05)
        self._place(x, self._time(beat) + self.rng.normal(0, 0.003), gain, pan, room)

    def render(self, looped):
        """Kuru ses ile salon yankısını birleştirir."""
        wet = np.stack([fftconvolve(self.wet[:, c], _hall()[:, c])[: len(self.dry)] for c in (0, 1)], axis=1)
        out = self.dry + wet
        if not looped:
            return out
        n = seconds(self.length)
        total = np.zeros((n, 2))
        for i in range(0, len(out), n):
            part = out[i : i + n]
            total[: len(part)] += part
        return total


@cache
def _drum_layers(name):
    """Kısıktan gürültülüye."""
    return sorted(_files(*DRUMS[name]), key=lambda p: np.abs(_sample(p)).max())


@cache
def tuning(name, path, root):
    """Kaydın akort sapması (yarım ses). Yarım sesten çok sapıyorsa ölçüm güvenilmezdir, 0 sayılır."""
    off = detect(_sample(path).mean(axis=1), root) - root
    return off if abs(off) < 0.6 else 0.0


@cache
def _hall():
    """Taş salon: birkaç erken yansıma ve 1,5 saniyede sönen kuyruk."""
    rng = np.random.default_rng(3)
    n = seconds(1.7)
    t = np.arange(n) / SR
    tail = rng.standard_normal((n, 2)) * np.exp(-t * 4.2)[:, None]
    tail = lowpass(tail, 4200, 2)
    tail[: seconds(0.018)] = 0
    for ms in (13, 21, 29, 37, 47):
        tail[seconds(ms / 1000), rng.integers(2)] += 9 * np.exp(-ms / 30)
    tail -= lowpass(tail, 180, 1)
    return tail / np.sqrt((tail**2).sum(axis=0)) * 0.9
