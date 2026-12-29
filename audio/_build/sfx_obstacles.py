"""2-10. şatoların engelleri. Her engelin bir uyarısı, bir de tetik sesi vardır."""
import numpy as np

from dsp import *
from recipes import cue
from sampler import Track
from sfx_house import WALK, _wah
from sources import esc, kit


def _throat(hz, duration, track, rough=0.0, seed=1, breath=0.02):
    """Hayvan ve canavar gırtlağı: testere dişi ses, `track` ağzından geçer. rough hırıltıdır."""
    rng = np.random.default_rng(seed)
    n = seconds(duration)
    curve = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(hz)), hz)
    jitter = lowpass(rng.standard_normal(n), 60, 2)
    curve = curve * (1 + rough * jitter / (np.abs(jitter).max() + 1e-9))
    phase = 2 * np.pi * np.cumsum(curve) / SR
    saw = sum(np.sin(k * phase) / k for k in range(1, 30) if k * max(hz) < SR * 0.45)
    return formants(saw + rng.standard_normal(n) * breath * 10, track)


def _chirp(points, duration, partials=(1.0, 0.25, 0.1)):
    return fade(tone(points, duration, partials), 0.005, 0.03)


def _piece(notes, bpm=120, beats=4, tail=2.0, drums=()):
    """Kısa çalgı sesi. notes: (çalgı, nota, vuruş, süre, vurgu, dB)."""
    t = Track(bpm, beats, tail=tail)
    for name, key, beat, length, velocity, db in notes:
        t.note(name, key, beat, length, velocity, db=db)
    for name, beat, velocity, db in drums:
        t.drum(name, beat, velocity, db)
    return trim(t.render(False).mean(axis=1), -50)


# --- Ortak düzenekler ---

@cue("obstacle/lever", 2, -17)
def lever(i):
    crank = kit("opengameart/wrench-1", 0.1 + i * 0.9, 1.0 + i * 0.9)
    thunk = pitch(kit("impact-sounds/impactMetal_heavy_001"), 0.7)
    return fade(mix((level(crank, -22), 0, 0), (level(thunk, -17), 0.75, 0)), 0.005, 0.2)


@cue("obstacle/unlock", db=-16)
def unlock(_):
    bolt = pitch(kit("opengameart/unlock-1"), 0.85)
    ring = _piece([("glock", "D6", 0, 0.5, 0.5, 0), ("glock", "A6", 0.5, 1, 0.6, 0)], 180, 2, 1.0)
    return mix((level(bolt, -16), 0, 0), (level(ring, -22), 0.25, 0))


# --- 2. Kaz Konağı ---

def _honk(i, up=1.0):
    """'Ha-onk': ses ortasında çatlayıp yukarı sıçrar."""
    low, high = [(360, 520), (330, 495), (390, 545), (345, 560)][i % 4]
    length = [0.34, 0.42, 0.28, 0.38][i % 4]
    voice = _throat([low * up, low * up * 1.03, high * up, high * up * 1.02, high * up * 0.86], length,
                    [(0, 650, 1500, 0.4), (length * 0.4, 900, 1900, 1.0), (length, 700, 1400, 0.5)], 0.05, i + 3, 0.04)
    quack = pitch(kit("freesound/duck-1"), 0.62)
    return mix((level(fade(voice, 0.01, 0.06), -14), 0, 0), (level(quack, -20), 0.02, 0))


@cue("geese/honk", 4, -13, window=0.15)
def geese_honk(i):
    return mix((_honk(i), 0, 0), (_honk(i + 1, 1.06), 0.3 + 0.05 * i, -3))


@cue("geese/hiss", 2, -18)
def geese_hiss(i):
    """Kovalamadan önceki uyarı: boynunu uzatıp tıslar."""
    air = highpass(noise(0.9, 40 + i), 1800) + 0.4 * bandpass(noise(0.9, 50 + i), 700, 1500)
    return shape(air, [(0, 0), (0.12, 0.7), (0.5, 1), (0.9, 0)])


@cue("geese/flap", 2, -18)
def geese_flap(i):
    flap = kit("opengameart/wing_flap-2")
    return mix(*[(pitch(flap, 1.1 + 0.1 * ((k + i) % 3)), 0.13 * k, -k) for k in range(4 + i)])


@cue("geese/murmur", db=-27, window=0.5, looped=True)
def geese_murmur(_):
    """Sürünün kendi arasında gaklaması. Dönen ses."""
    rng = np.random.default_rng(8)
    parts = []
    for k in range(13):
        hz = rng.uniform(210, 330)
        low = _throat([hz, hz * 1.08, hz * 0.95], 0.16, [(0, 480, 1100, 0.3), (0.16, 420, 1000, 0.2)], 0.04, k)
        parts.append((level(fade(low, 0.01, 0.05), -20), rng.uniform(0, 7.8), rng.uniform(-8, 0)))
    return wrap(mix(*parts), 8.0)


@cue("step/goose", 3, -26)
def step_goose(i):
    """Perdeli ayak: ıslak bir şap."""
    return fade(mix((level(pitch(kit(f"impact-sounds/footstep_carpet_00{i}"), 1.5), -20), 0, 0),
                    (level(highpass(kit("opengameart/squish-1"), 500)[: seconds(0.09)], -28), 0.01, 0)), 0.001, 0.05)


# --- 3. Saat Kulesi ---

@cue("clock/whirr", db=-19, window=0.3)
def clock_whirr(_):
    """Çan çalmadan önce dişliler toplanır."""
    gears = kit("opengameart/wrench-1", 0.0, 4.4)
    spin = pitch(gears, np.linspace(0.7, 1.7, 8))
    return shape(spin, [(0, 0), (0.3, 0.6), (len(spin) / SR - 0.1, 1), (len(spin) / SR, 0)])


@cue("clock/gong", db=-9, window=0.4)
def clock_gong(_):
    """Tek vuruş. Oyun, çan çaldığı sürece art arda çalar."""
    bell = _piece([("tubular", "D3", 0, 4, 1.0, 0), ("tubular", "A3", 0, 4, 0.5, -8), ("tuba", "D2", 0, 0.5, 0.8, -6)], 60, 3, 2.0)
    clang = pitch(kit("impact-sounds/impactBell_heavy_000"), 0.42)
    return fade(mix((level(bell, -12, window=0.4), 0, 0), (level(clang, -14), 0, 0)), 0.001, 1.0)


@cue("ambience/gears", db=-29, quality=2, window=0.5, looped=True)
def ambience_gears(_):
    """Kocaman dişliler: ağır tak, ince tık. Dönen ses, saniyede bir vuruş."""
    tock = pitch(kit("impact-sounds/impactWood_medium_000"), 0.6)
    tick = pitch(kit("opengameart/clock_tick-3"), 0.8)
    grind = bandpass(noise(8.0, 70), 150, 500)
    beat = 0.5 + 0.5 * np.sin(2 * np.pi * np.arange(len(grind)) / SR)
    parts = [(level(loop(mix((grind * beat, 0, 0)), 1.0)[: seconds(6)], -38, window=0.5), 0, 0)]
    for k in range(6):
        parts += [(level(tock, -24), k, -2 * (k % 2)), (level(tick, -30), k + 0.5, 0)]
    return wrap(mix(*parts), 6.0)


@cue("cuckoo/whirr", db=-20)
def cuckoo_whirr(_):
    """Kapağı açılmadan önce yay kurulur."""
    return mix((level(kit("opengameart/wrench-1", 0.4, 1.2), -21), 0, 0), (level(kit("opengameart/unlock-3"), -19), 0.75, 0))


@cue("cuckoo/call", db=-10, window=0.3)
def cuckoo_call(_):
    """Gu-guk! Üç kere, sonuncusu çatlar."""
    def pipe(hz, length):
        air = bandpass(noise(length, int(hz)), hz * 0.9, hz * 2.2) * 0.12
        return fade(tone([hz * 0.97, hz, hz, hz * 0.98], length, (1, 0.12, 0.3, 0.05)) + air, 0.02, 0.06)
    parts = []
    for k in range(3):
        parts += [(pipe(784, 0.22), k * 0.85, 0), (pipe(622 if k < 2 else 560, 0.34), k * 0.85 + 0.3, 0)]
    door = level(kit("impact-sounds/impactWood_light_000"), -22)
    return mix((level(mix(*parts), -10), 0.05, 0), (door, 0, 0))


@cue("cuckoo/shut", db=-15)
def cuckoo_shut(_):
    """Kapak kapatılınca içeride boğuk bir guguk."""
    slam = kit("impact-sounds/impactWood_heavy_001")
    inside = lowpass(mix((_chirp([760, 784], 0.16), 0, 0), (_chirp([622, 610], 0.24), 0.24, 0)), 700)
    return fade(mix((level(slam, -15), 0, 0), (level(inside, -26), 0.3, 0)), 0.001, 0.05)


# --- 4. Hayaletli Portre Evi ---

@cue("portrait/look", db=-21)
def portrait_look(_):
    """Tablonun gözleri gıcırdayarak döner."""
    creak = esc("5-191497-A", 1.7, 2.2)
    return fade(pitch(creak, np.array([1.5, 1.9, 1.6, 2.1])), 0.02, 0.05)


@cue("portrait/scream", 2, -10, window=0.2)
def portrait_scream(i):
    """Soylu bir hanımefendinin / beyefendinin 'Aaah! Hırsız!'ı."""
    if i == 0:
        voice = _throat([500, 880, 930, 900, 700], 1.1, [(0, 600, 1300, 0.6), (0.2, 950, 1700, 1.0), (1.1, 800, 1400, 0.6)], 0.02, 4)
        vibrato = 1 + 0.25 * np.sin(2 * np.pi * 7 * np.arange(len(voice)) / SR)
        return fade(voice * vibrato, 0.02, 0.15)
    return _wah([(60, 67, 0.2, 0.04, 1.0, 0), (67, 68, 0.7, 0, 1.0, 0)])


@cue("ghost/moan", db=-22, window=0.5, looped=True)
def ghost_moan(_):
    """'Uuuu'. Dönen ses; hayalet kımıldarken duyulur."""
    t = np.arange(seconds(6.0)) / SR
    wave = 1.0 * np.sin(2 * np.pi * t / 6) + 0.5 * np.sin(4 * np.pi * t / 6 + 1)
    hz = 311 * 2 ** (wave * 3.5 / 12)
    phase = 2 * np.pi * np.cumsum(hz) / SR
    phase *= 2 * np.pi * round(phase[-1] / (2 * np.pi)) / phase[-1]
    shake = 0.35 * np.sin(2 * np.pi * 5 * t)
    voice = np.sin(phase + shake) + 0.3 * np.sin(2 * phase + shake) + 0.08 * np.sin(3 * phase)
    air = loop(bandpass(noise(7.0, 21), 400, 1100), 1.0)
    return voice * (0.65 + 0.35 * np.sin(2 * np.pi * t / 3)) + air * 0.25


@cue("ghost/boo", 2, -11, window=0.2)
def ghost_boo(i):
    voice = _throat([[180, 420, 520, 300], [240, 200, 560, 260]][i], 0.9,
                    [(0, 300, 700, 0.1), (0.12, 450, 850, 0.7), (0.9, 330, 700, 0.2)], 0.03, 9 + i, 0.05)
    swell = shape(highpass(noise(0.9, 30 + i), 900), [(0, 0), (0.1, 1), (0.9, 0)])
    return mix((level(fade(voice, 0.02, 0.3), -11), 0, 0), (level(swell, -24), 0, 0))


@cue("ghost/flee", db=-16, window=0.2)
def ghost_flee(_):
    """Işık yanınca büzülüp kaçar."""
    whine = _chirp([620, 700, 1100, 1700, 2300], 0.9, (1, 0.4, 0.2))
    shaky = whine * (0.7 + 0.3 * np.sin(2 * np.pi * 11 * np.arange(len(whine)) / SR))
    return mix((level(shaky, -16), 0, 0), (level(pitch(kit("opengameart/whoosh-1"), 1.4)[: seconds(1.1)], -24), 0.2, 0))


# --- 5. Opera Şatosu ---

@cue("glass/ring", db=-22, window=0.3, looped=True)
def glass_ring(_):
    """İnce ses kristali titretir. Dönen ses; çatlamaya yaklaştıkça oyun inceltir."""
    t = np.arange(seconds(2.0)) / SR
    partials = [(1244, 1.0, 3), (1251, 0.8, 4), (3110, 0.35, 5), (5520, 0.12, 7)]
    return sum(a * np.sin(2 * np.pi * hz * t) * (0.75 + 0.25 * np.sin(2 * np.pi * beat * t)) for hz, a, beat in partials)


@cue("glass/crack", 2, -16)
def glass_crack(i):
    snap = highpass(kit(f"impact-sounds/impactGlass_light_00{i}"), 900)
    return mix((level(snap, -16), 0, 0), (level(pitch(snap, 1.3), -20), 0.06, 0), (level(pitch(snap, 1.7), -24), 0.15 + 0.05 * i, 0))


@cue("voice_door/ask", db=-16, window=0.2)
def voice_door_ask(_):
    """Kapının yüzü esner, 'Hmm? Söyle bakalım?' der."""
    return _wah([(43, 41, 0.45, 0.25, 0.15, -3), (45, 44, 0.2, 0.05, 0.7, 0), (43, 43, 0.18, 0.05, 0.5, -1), (44, 51, 0.5, 0, 0.9, 0)])


@cue("voice_door/open", db=-14, window=0.2)
def voice_door_open(_):
    """'Aaah, efendim!' Kapı açılır."""
    talk = _wah([(45, 52, 0.55, 0.1, 1.0, 0), (50, 48, 0.2, 0.04, 0.7, -2), (48, 43, 0.4, 0, 0.6, -2)])
    door = fade(pitch(esc("1-51805-A", 0.0, 1.6), 0.7), 0.05, 0.3)
    return mix((level(talk, -14), 0, 0), (level(door, -22), 0.5, 0))


@cue("voice_door/refuse", db=-15, window=0.2)
def voice_door_refuse(_):
    """'Cık cık. Olmaz.'"""
    click = level(pitch(kit("impact-sounds/impactWood_light_001"), 1.4), -20)
    return mix((click, 0, 0), (click, 0.2, 0), (level(_wah([(48, 46, 0.2, 0.04, 0.5, 0), (45, 38, 0.6, 0, 0.8, 0)]), -15), 0.45, 0))


# --- 6. Korsan Kalesi ---

@cue("tide/warn", db=-15, window=0.3)
def tide_warn(_):
    """Su gelmeden önce: uzakta sis düdüğü, borularda gurultu."""
    horn = _piece([("tuba", "D2", 0, 3, 0.8, 0), ("trombone_long", "A2", 0, 3, 0.4, -8)], 80, 4, 1.0)
    gurgle = kit("opengameart/bubbles-1", 0.3, 3.0)
    return fade(mix((level(horn, -16), 0, 0), (level(pitch(gurgle, 0.7), -22), 0.4, 0)), 0.01, 0.6)


@cue("tide/rise", db=-15, window=0.3)
def tide_rise(_):
    wave = pitch(kit("opengameart/ocean_wave-1"), 0.8)
    return fade(mix((level(wave, -15, window=0.3), 0, 0), (level(kit("opengameart/splash-3"), -20), 0.9, 0)), 0.05, 1.0)


@cue("tide/water", db=-27, window=0.5, looped=True)
def tide_water(_):
    """Mahzeni dolduran deniz. Dönen ses."""
    flow = kit("opengameart/water_flow-1")
    slosh = pitch(kit("opengameart/ocean_wave-1"), 0.6)
    bed = loop(mix((flow, 0, 0), (flow, 2.9, 0), (flow, 5.8, 0))[: seconds(8.0)], 1.0)
    return wrap(mix((level(lowpass(bed, 3000, 2), -28, window=0.5), 0, 0), (level(fade(slosh, 0.8, 1.5), -29, window=0.5), 0.5, 0)), 7.0)


@cue("tide/fall", db=-17, window=0.3)
def tide_fall(_):
    """Tıpa çekilmiş küvet gibi boşalır."""
    wave = pitch(kit("opengameart/ocean_wave-1")[::-1].copy(), 0.8)
    suck = pitch(kit("opengameart/bubbles-1", 0.0, 2.0), np.linspace(1.3, 0.6, 6))
    return fade(mix((level(wave, -19, window=0.3), 0, 0), (level(suck, -17), 1.8, 0)), 0.2, 0.3)


@cue("step/swim", 5, -19)
def step_swim(i):
    """Kulaç."""
    stroke = kit("opengameart/swim-1", 0.0, 0.5) if i % 2 == 0 else kit("opengameart/swim-1", 0.48, 0.98)
    return fade(mix((level(pitch(stroke, 0.85 + 0.07 * i), -19), 0, 0), (level(kit("opengameart/splash-1"), -26 - i), 0.04, 0)), 0.01, 0.1)


@cue("parrot/squawk", 3, -12, window=0.15)
def parrot_squawk(i):
    """'Raak!' Ezberlediği sözü tekrarlamadan önce."""
    parts = []
    for k in range(1 + i):
        cry = _throat([900, 1350, 1250, 1000], 0.3, [(0, 1100, 2400, 0.8), (0.15, 1500, 2900, 1.0), (0.3, 1100, 2300, 0.6)], 0.16, i * 5 + k, 0.08)
        parts.append((level(fade(cry, 0.01, 0.05), -13), k * 0.38, 0))
    return mix(*parts, (level(pitch(kit("opengameart/seagull-5"), 0.75)[: seconds(0.9)], -24), 0, 0))


@cue("parrot/content", db=-20)
def parrot_content(_):
    """Bisküviyi kıtır kıtır yer, keyifle öter."""
    crunch = kit("impact-sounds/footstep_grass_001")
    coo = _throat([700, 760, 690, 820], 0.4, [(0, 700, 1500, 0.3), (0.4, 800, 1700, 0.4)], 0.08, 6)
    return mix((level(pitch(crunch, 1.7), -21), 0, 0), (level(pitch(crunch, 2.0), -22), 0.18, 0), (level(pitch(crunch, 1.8), -23), 0.34, 0), (level(fade(coo, 0.03, 0.1), -21), 0.6, 0))


# --- 7. Buz Şatosu ---

@cue("wind/warn", db=-19, window=0.3)
def wind_warn(_):
    """Esintiden önce kirişlerde ince bir ıslık yükselir."""
    whistle = bandpass(noise(2.2, 77), 900, 1100, 3) + 0.5 * bandpass(noise(2.2, 78), 1350, 1500, 3)
    return shape(whistle, [(0, 0), (1.6, 1), (2.2, 0.2)])


@cue("wind/gust", db=-15, window=0.5, looped=True)
def wind_gust(_):
    """Dönen ses; esinti sürdükçe."""
    roar = esc("5-117773-A")
    howl = bandpass(noise(5.0, 80), 380, 620, 2) * (0.6 + 0.4 * np.sin(2 * np.pi * np.arange(seconds(5.0)) / SR / 2.0))
    return loop(level(roar[: seconds(5.0)], -17, window=0.5) + level(howl, -20, window=0.5), 1.0)


@cue("penguins/chatter", 3, -18, window=0.15)
def penguins_chatter(i):
    """Kısa kısa anırırlar, sonuncusu uzar."""
    parts = []
    for k in range(3 + i):
        long = k == 2 + i
        d = 0.32 if long else 0.1
        hz = 330 + 40 * i
        bray = _throat([hz, hz * 1.25, hz * (0.9 if long else 1.1)], d, [(0, 600, 1200, 0.4), (d * 0.5, 850, 1650, 0.9), (d, 600, 1200, 0.3)], 0.1, 10 * i + k, 0.05)
        parts.append((level(fade(bray, 0.01, 0.04), -16), k * 0.17, k - 3))
    return mix(*parts)


@cue("penguins/confused", db=-17, window=0.15)
def penguins_confused(_):
    """Anneleri hangisi? Sürü hep birlikte 'öö?' der."""
    parts = []
    for k, hz in enumerate((300, 350, 390, 330)):
        d = 0.4
        q = _throat([hz, hz * 0.95, hz * 1.5], d, [(0, 500, 1100, 0.4), (d, 800, 1700, 0.9)], 0.05, 60 + k)
        parts.append((level(fade(q, 0.02, 0.06), -18), k * 0.13, 0))
    return mix(*parts)


@cue("step/penguin", 3, -25)
def step_penguin(i):
    """Paytak: şap şap, buzda."""
    slap = pitch(kit(f"impact-sounds/footstep_carpet_00{i + 1}"), 1.8)
    return fade(mix((level(slap, -20), 0, 0), (level(slap, -23), 0.09, 0)), 0.001, 0.04)


# --- 8. Oyuncak Şatosu ---

@cue("soldiers/music", db=-18, window=0.5, looped=True)
def soldiers_music(_):
    """Müzik kutusu marşı. Dönen ses, 6 saniye: yürüme süresinin tamamı."""
    t = Track(160, 16, tail=3.0)
    tune = "D6 F#6 A6 F#6 G6 E6 C#6 E6 D6 F#6 A6 D7 C#7 A6 D7 A6".split()
    for i, key in enumerate(tune):
        t.note("glock", key, i, 0.5, 0.6, db=0)
        t.note("glock", ["D5", "A5", "D5", "A5", "E5", "A5", "E5", "A5"][i % 8], i + 0.5, 0.3, 0.35, db=-9)
        t.drum("snare_tap", i, 0.3 if i % 2 else 0.5, -20)
        t.drum("claves", i + 0.5, 0.2, -26)
    return t.render(True).mean(axis=1)


@cue("soldiers/stop", db=-14)
def soldiers_stop(_):
    """Yay boşalır, hepsi birden 'tak' diye durur."""
    wind = pitch(kit("opengameart/wrench-1", 0.1, 0.7), np.linspace(1.2, 0.5, 5))
    stamp = kit("impact-sounds/impactWood_heavy_002")
    return fade(mix((level(wind, -22), 0, 0), (level(stamp, -14), 0.05, 0), (level(pitch(stamp, 1.2), -17), 0.09, 0)), 0.001, 0.15)


@cue("soldiers/horn", db=-10, window=0.2)
def soldiers_horn(_):
    """Yakaladılar: teneke boru ve trampet."""
    notes = [("trumpet", "A4", 0, 0.3, 1.0, 0), ("trumpet", "A4", 0.5, 0.2, 1.0, 0), ("trumpet", "A4", 0.75, 0.2, 1.0, 0), ("trumpet", "D5", 1, 0.4, 1.0, 2),
             ("trumpet", "A4", 1.5, 0.3, 1.0, 0), ("trumpet_long", "D5", 2, 1.2, 1.0, 2)]
    return _piece(notes, 150, 4, 1.0, [("snare", b / 4, 0.8, -8) for b in range(8)] + [("snare_roll", 2, 0.8, -8)])


@cue("soldiers/unwind", db=-17)
def soldiers_unwind(_):
    """Kurma anahtarı çekildi: asker yavaşlayıp düşer."""
    wind = pitch(kit("opengameart/wrench-1", 0.0, 1.6), np.linspace(1.6, 0.35, 8))
    fall = kit("impact-sounds/impactWood_medium_002")
    return mix((level(wind, -20), 0, 0), (level(fall, -17), len(wind) / SR - 0.1, 0))


@cue("step/soldier", 3, -23)
def step_soldier(i):
    return fade(pitch(kit(f"impact-sounds/impactWood_light_00{i}"), 1.25), 0.001, 0.04)


@cue("height_gate/measure", db=-19, window=0.2)
def gate_measure(_):
    """Cetvel boyunca çıkan tıkırtı."""
    tick = kit("opengameart/clock_tick-3")
    return mix(*[(level(pitch(tick, 1.0 + 0.09 * k), -20), 0.07 * k, 0) for k in range(10)])


@cue("height_gate/right", db=-15, window=0.2)
def gate_right(_):
    return _piece([("trumpet", "G4", 0, 0.2, 0.7, -4), ("trumpet", "C5", 0.5, 0.2, 0.7, -4), ("trumpet_long", "E5", 1, 0.8, 0.8, -3), ("glock", "C6", 1, 1, 0.7, 0), ("glock", "G6", 1.5, 1, 0.7, 0)], 170, 3, 1.0)


@cue("height_gate/wrong", db=-15, window=0.2)
def gate_wrong(_):
    return _piece([("tuba", "F2", 0, 0.5, 0.9, 0), ("tuba", "C2", 1, 1.0, 0.9, 0)], 170, 3, 0.6)


# --- 9. Simyacı Şatosu ---

@cue("fog/cough", 4, -16)
def fog_cough(i):
    """Oyuncunun öksürüğü; perdesini oyun boya göre değiştirir."""
    one = trim(esc("4-155650-A", 0.18, 0.62))
    if i == 0:
        return fade(one, 0.002, 0.05)
    return mix(*[(level(fade(pitch(one, 1.0 + 0.06 * ((k + i) % 3))), -16 - k), 0.32 * k, 0) for k in range(2 + i % 2)])


@cue("fog/hiss", db=-29, window=0.5, looped=True)
def fog_hiss(_):
    """Yerden sızan buhar. Dönen ses."""
    steam = bandpass(noise(6.0, 90), 1200, 5200, 1)
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * np.arange(len(steam)) / SR / 2.5)
    bubble = kit("opengameart/bubbles-4")
    return wrap(mix((level(loop(steam * swell, 1.0), -31, window=0.5), 0, 0), (level(bubble, -33), 0, 0)), 5.0)


@cue("fog/vent", db=-16, window=0.3)
def fog_vent(_):
    """Havalandırma sisi emer."""
    suck = shape(bandpass(noise(3.0, 91), 200, 2500, 1), [(0, 0), (0.4, 0.5), (2.2, 1), (3.0, 0)])
    return mix((level(kit("opengameart/wrench-1", 0.1, 1.0), -22), 0, 0), (level(suck, -17, window=0.3), 0.5, 0))


@cue("ambience/cauldron", db=-27, window=0.5, looped=True)
def ambience_cauldron(_):
    """Fokurdayan kazan. Dönen ses."""
    boil = kit("opengameart/bubbles-1")
    return loop(mix((pitch(boil, 0.62), 0, 0), (pitch(boil, 0.85), 1.0, -4))[: seconds(6.0)], 1.0)


@cue("mimic/giggle", 3, -19, window=0.15)
def mimic_giggle(i):
    """Sandığın içinden boğuk kıkırdama; taklit sandık böyle anlaşılır."""
    parts = []
    for k in range(4 + i):
        hz = 420 - 22 * k + 35 * i
        he = _throat([hz, hz * 1.15, hz * 0.85], 0.1, [(0, 420, 1500, 0.4), (0.05, 520, 1900, 0.8), (0.1, 420, 1400, 0.3)], 0.05, 80 + 9 * i + k, 0.06)
        parts.append((level(fade(he, 0.01, 0.03), -16), k * 0.135, -k * 0.8))
    return lowpass(mix(*parts), 2600, 2)


@cue("mimic/bite", db=-11)
def mimic_bite(_):
    """Hart!"""
    lid = kit("impact-sounds/impactWood_heavy_000")
    growl = kit("opengameart/roar-4")
    crack = kit("impact-sounds/impactPunch_heavy_001")
    return fade(mix((level(lid, -12), 0, 0), (level(crack, -14), 0.01, 0), (level(pitch(growl, 1.25), -15), 0.03, 0)), 0.001, 0.15)


@cue("mimic/release", db=-14)
def mimic_release(_):
    """Tükürüp bırakır: 'pıtu!'"""
    pop = kit("opengameart/pop-1")
    slime = kit("opengameart/squish-2")
    return mix((level(slime, -16), 0, 0), (level(pop, -15), 0.12, 0), (level(kit("impact-sounds/impactWood_medium_001"), -18), 0.35, 0))


# --- 10. Ejderha Şatosu ---

@cue("dragon/snore", db=-10, window=0.6, looped=True)
def dragon_snore(_):
    """Bu sürerken hiçbir gürültü duyulmaz. Dönen ses, 4 saniye."""
    growl = pitch(kit("opengameart/roar-1"), 0.42)
    flutter = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 17 * np.arange(len(growl)) / SR))
    rasp = growl * lowpass(flutter, 90, 2, zero_phase=True)
    low = _throat([48, 55, 52, 46], 4.0, [(0, 260, 600, 0.2), (2, 420, 900, 0.6), (4, 260, 600, 0.2)], 0.15, 5, 0.08)
    x = mix((level(rasp[: seconds(4.6)], -12, window=0.6), 0, 0), (level(low, -13, window=0.6), 0.3, 0))
    return loop(np.concatenate([x, silence(max(0, 4.6 - len(x) / SR))])[: seconds(4.6)], 0.6)


@cue("dragon/breathe", db=-24, window=0.6, looped=True)
def dragon_breathe(_):
    """Horultular arasında içine çeker: şimdi her şeyi duyar. Dönen ses, 6 saniye."""
    air = lowpass(noise(6.0, 33), 900, 2) + 0.4 * bandpass(noise(6.0, 34), 250, 420, 2)
    return shape(air, [(0, 0), (2.4, 1), (3.0, 0.15), (3.4, 0.1), (4.6, 0.7), (6.0, 0)])


@cue("dragon/stir", db=-17, window=0.3)
def dragon_stir(_):
    """Tek gözünü açar: homurtu, altın şıngırtısı."""
    grunt = highpass(pitch(kit("opengameart/roar-2"), 0.62), 90)[: seconds(1.8)]
    coins = kit("casino-audio/chips-collide-1")
    return fade(mix((level(grunt, -14), 0, 0), (level(coins, -22), 0.5, 0), (level(pitch(coins, 0.8), -24), 0.9, 0)), 0.03, 0.4)


@cue("dragon/roar", db=-9, window=0.5)
def dragon_roar(_):
    roar = highpass(pitch(kit("opengameart/roar-3"), np.array([0.5, 0.62, 0.58, 0.45])), 70)
    top = pitch(kit("opengameart/roar-5"), 0.6)
    fire = shape(lowpass(noise(2.5, 35), 1800, 1), [(0, 0), (0.6, 0.6), (1.4, 1), (2.5, 0)])
    return fade(mix((level(roar, -7), 0, 0), (level(top, -11), 0.05, 0), (level(fire, -16), 1.2, 0)), 0.01, 0.6)


@cue("dragon/soothed", db=-15, window=0.3)
def dragon_soothed(_):
    """Ninni tuttu: uzun, mutlu bir mırıltı."""
    purr = _throat([70, 85, 80, 62], 2.4, [(0, 300, 700, 0.2), (1, 420, 850, 0.5), (2.4, 280, 600, 0.1)], 0.1, 12)
    harp = _piece([("harp", k, i * 0.5, 1, 0.5, 0) for i, k in enumerate(("D5", "A4", "F#4", "D4"))], 90, 3, 1.5)
    return mix((level(fade(purr, 0.3, 0.8), -15, window=0.3), 0, 0), (level(harp, -20), 0.6, 0))


@cue("step/gold", 5, WALK + 4, ear=True)
def step_gold(i):
    """Altın yığınına basmak."""
    coins = kit(f"rpg-audio/{['handleCoins', 'handleCoins2'][i % 2]}")
    chips = kit(f"casino-audio/chips-collide-{i % 2 + 1}")
    boot = kit(f"impact-sounds/footstep_concrete_00{i}")
    return fade(trim(mix((level(pitch(coins, 0.9 + 0.06 * i)[: seconds(0.35)], -18), 0, 0), (level(chips, -22), 0.03, 0), (level(boot, -23), 0, 0))), 0.001, 0.08)
