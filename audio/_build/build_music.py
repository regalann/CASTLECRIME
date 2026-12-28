"""Müziği besteler ve çalar: python build_music.py [ad parçası]

Soygun müziği aynı uzunlukta katmanlardan oluşur (calm, sneak, tense, chase). Oyun hepsini
birlikte başlatır, duruma göre açıp kısar (bkz. ../music_director.gd).
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass
from functools import partial
from pathlib import Path

import numpy as np

import sources
from dsp import SR, audible_bass, fade, highpass, limit, loudest, write_ogg
from sampler import Track, midi

OUT = Path(__file__).parent.parent / "music"
PIECES = {}


def piece(name, db, quality=2.5):
    """db: en yüksek 3 saniyenin etkin düzeyi."""
    def register(make):
        PIECES[name] = (make, db, quality)
        return make
    return register


def play(track, name, bar, notes, **options):
    """notes: (vuruş, nota, süre[, vurgu]) listesi; bar ölçü numarasıdır."""
    for beat, key, length, *accent in notes:
        options_now = dict(options)
        options_now["velocity"] = accent[0] if accent else options.get("velocity", 0.7)
        track.note(name, key, bar * 4 + beat, length, **options_now)


# --- 1. şato: Miskin Kedi. Re minör, parmak ucunda yürüyüş. ---

BPM, BARS, SWING = 104, 32, 0.6

#: Ölçü başına: bas kökü, beşlisi, geçiş notası, ortadaki akor.
DM = ("D2", "A1", ["F3", "A3", "D4"])
GM = ("G1", "D2", ["G3", "A#3", "D4"])
BB = ("A#1", "F2", ["F3", "G#3", "D4"])
A7 = ("A1", "E2", ["G3", "C#4", "E4"])
EB = ("D#2", "A#1", ["G3", "A#3", "D#4"])
CD = ("C#2", "G1", ["E3", "A#3", "C#4"])
CM = ("C2", "G1", ["E3", "A3", "C4"])
BD = ("B1", "F2", ["D3", "G#3", "B3"])

HARMONY = (
    [DM, DM, GM, DM, BB, A7, DM, A7]
    + [DM, DM, GM, DM, EB, A7, DM, DM]
    + [GM, GM, DM, DM, BB, BB, A7, A7]
    + [DM, CD, CM, BD, BB, A7, DM, A7]
)


def heist():
    return Track(BPM, BARS * 4, SWING)


@dataclass(frozen=True)
class Style:
    """Bir şatonun çalgıları. Ezgi ve akorlar her şatoda aynıdır; böylece ortak `tense` ve `chase`
    katmanları hepsine uyar. Çalgı: (ad, oktav farkı, dB)."""
    lead: tuple = ("bassoon", 0, 0)
    second: tuple = ("clarinet", 0, -3)
    high: tuple = ("flute", 0, -4)
    long: tuple = ("clarinet_long", 0, -4)
    bass: tuple = ("bass_pizz", 0, 2)
    body: tuple = ("cello_pizz", 0, -1)     # bası bir oktav üstten destekler
    comp: tuple = (("cello_pizz", 0, 1), ("viola_pizz", 0, 1), ("viola_pizz", 0, 1))
    pluck: tuple = ("violin_pizz", 0, -8)
    tap: tuple = ("xylophone", 0, -9)
    #: (davul, ölçü içindeki vuruşlar, vurgu, dB, yön)
    drums: tuple = (("woodblock_low", (1,), 0.3, -16, -0.4), ("woodblock", (3,), 0.3, -17, 0.4), ("shaker", tuple(i / 2 for i in range(8)), 0.4, -21, 0.15))
    #: Sekiz ölçüde bir çalan süs: (davul, vuruş, vurgu, dB)
    accent: tuple = ()


def voice(t, part, key, beat, length, velocity=0.7, db=0.0, **options):
    name, octave, own = part
    t.note(name, (midi(key) if isinstance(key, str) else key) + 12 * octave, beat, length, velocity, db=own + db, **options)


def line(t, part, bar, notes, velocity=0.7, by=0, **options):
    """notes: (vuruş, nota, süre[, vurgu]) listesi."""
    for beat, key, length, *accent in notes:
        voice(t, part, midi(key) + by, bar * 4 + beat, length, accent[0] if accent else velocity, **options)


def calm(style):
    """Bas pizzicato parmak ucunda yürür; gerisi boşluk."""
    t = heist()
    for bar, (root, fifth, chord) in enumerate(HARMONY):
        at = bar * 4
        after = midi(HARMONY[(bar + 1) % BARS][0])
        step = after - 1 if bar % 2 else after + 1
        voice(t, style.bass, root, at, 0.8, 0.8)
        voice(t, style.bass, fifth, at + 2, 0.8, 0.6, -1)
        # Bas tek başına küçük hoparlörde kaybolur.
        voice(t, style.body, midi(root) + 12, at, 0.6, 0.6, pan=0.1)
        voice(t, style.body, midi(fifth) + 12, at + 2, 0.6, 0.5, -1, pan=0.1)
        if bar % 4 == 3:
            voice(t, style.bass, midi(root) + 12, at + 2.5, 0.4, 0.45, -2)
        voice(t, style.bass, step if step >= 28 else step + 12, at + (3.5 if bar % 4 == 1 else 3), 0.5, 0.5, -2)
        if bar % 8 != 7:
            for beat, soft in ((1, 0.4), (3, 0.3)):
                if beat == 3 and bar % 2 == 0:
                    continue
                for part, key, pan in zip(style.comp, chord, (0.3, -0.25, -0.35)):
                    voice(t, part, key, at + beat, 0.4, soft, pan=pan)
        for name, beats, velocity, db, pan in style.drums:
            for beat in beats:
                t.drum(name, at + beat, velocity if beat % 1 or velocity > 0.45 else velocity * 0.75, db, pan=pan, length=0.12 if name == "shaker" else None)
        if style.accent and bar % 8 == 0:
            name, beat, velocity, db = style.accent
            t.drum(name, at + beat, velocity, db, pan=-0.3, room=0.5)
    return t.render(True)


#: Fagotun parmak ucu ezgisi (A bölümü).
TUNE = {
    0: [(0, "D3", 0.4), (0.5, "E3", 0.4), (1, "F3", 0.4), (2, "A3", 0.4), (3, "G#3", 0.5, 0.85)],
    1: [(0, "A3", 0.6, 0.8), (2.5, "F3", 0.3), (3, "E3", 0.4)],
    2: [(0, "A#3", 0.4), (0.5, "A3", 0.4), (1, "G3", 0.4), (2, "D3", 0.4), (3, "E3", 0.4)],
    3: [(0, "F3", 0.4), (1, "D3", 0.5)],
    4: [(0, "D3", 0.4), (0.5, "F3", 0.4), (1, "G#3", 0.4), (2, "A#3", 0.5, 0.85), (3, "G#3", 0.4)],
    5: [(0, "G3", 0.4), (0.5, "A3", 0.3), (1, "C#3", 0.5), (2, "E3", 0.4), (3, "C#3", 0.4)],
    6: [(0, "D3", 0.5, 0.8), (2, "D2", 0.6, 0.6)],
}


_TURN = [(0, "G3", 0.4), (0.5, "A#3", 0.4), (1, "D#4", 0.6, 0.85), (2, "D4", 0.4), (3, "A#3", 0.4)]
_DROP = [(0, "A3", 0.4), (0.5, "G3", 0.4), (1, "E3", 0.4), (2, "C#3", 0.4), (3, "E3", 0.4)]
#: A' bölümü: aynı ezgi, sonunda başka yere sapar.
TUNE_2 = {8: TUNE[0], 9: TUNE[1], 10: TUNE[2], 11: TUNE[3], 12: _TURN, 13: _DROP, 14: [(0, "D3", 0.6, 0.8)]}


def sneak(style):
    """Ezgi sinsice yürür, ikinci ses ve tiz çalgı arkasından dalga geçer."""
    t = heist()
    for bar, notes in TUNE.items():
        line(t, style.lead, bar, notes, velocity=0.65, pan=-0.2)
    # Cevaplar
    line(t, style.second, 1, [(1, "D5", 0.2, 0.5), (1.5, "C#5", 0.2, 0.5)], pan=0.35)
    line(t, style.second, 3, [(2, "A4", 0.2, 0.5), (2.5, "G#4", 0.2, 0.5), (3, "A4", 0.3, 0.6)], pan=0.35)
    line(t, style.high, 6, [(3, "D5", 0.2, 0.5), (3.5, "F5", 0.2, 0.55)], pan=0.45)
    line(t, style.high, 7, [(0, "E5", 0.3, 0.6), (1, "C#5", 0.3, 0.5)], pan=0.45)
    line(t, style.lead, 7, [(2, "E3", 0.3), (2.5, "F3", 0.3), (3, "G#3", 0.3), (3.5, "A3", 0.3)], velocity=0.6, pan=-0.2)
    # A': ikinci ses bir oktav üstten katılır
    for bar, notes in TUNE_2.items():
        line(t, style.lead, bar, notes, velocity=0.65, pan=-0.2)
        if bar < 14:
            line(t, style.second, bar, notes, velocity=0.55, by=12, pan=0.3)
    play(t, "glock", 14, [(1, "D6", 0.5, 0.4), (1.5, "F6", 0.5, 0.4), (2, "A6", 1, 0.5)], db=-9, pan=0.5, room=0.6)
    line(t, style.high, 15, [(0, "A5", 0.2, 0.5), (0.5, "G#5", 0.2, 0.5), (1, "F5", 0.2, 0.5), (1.5, "D5", 0.3, 0.5)], db=-1, pan=0.45)
    # B: uzun nefesli bir şarkı, arkada tıngırtı
    song = [(16, 0, "A#4", 1.4), (16, 1.5, "A4", 0.5), (16, 2, "G4", 1), (16, 3, "D4", 1), (17, 0, "G4", 0.5), (17, 0.5, "A4", 0.5),
            (17, 1, "A#4", 1), (17, 2, "D5", 1.8), (18, 0, "A4", 1.4), (18, 1.5, "G#4", 0.5), (18, 2, "A4", 1), (18, 3, "F4", 1), (19, 0, "D4", 2.5),
            (20, 0, "F4", 1.4), (20, 1.5, "G4", 0.5), (20, 2, "G#4", 1), (20, 3, "A#4", 1), (21, 0, "D5", 1.5), (21, 1.5, "C5", 0.5), (21, 2, "G#4", 1.8),
            (22, 0, "A4", 1.4), (22, 1.5, "A#4", 0.5), (22, 2, "A4", 0.9), (22, 3, "G4", 0.9), (23, 0, "E4", 1.8)]
    for bar, beat, key, length in song:
        voice(t, style.long, key, bar * 4 + beat, length * 0.95, 0.55, pan=0.25, room=0.45)
    for bar in range(16, 24):
        _, _, chord = HARMONY[bar]
        for beat in (0.5, 1.5, 2.5, 3.5):
            voice(t, style.pluck, midi(chord[int(beat) % 3]) + 12, bar * 4 + beat, 0.3, 0.4, pan=-0.45)
    line(t, style.lead, 19, [(2.5, "A3", 0.2, 0.5), (3, "F3", 0.2, 0.5), (3.5, "D3", 0.2, 0.5)], pan=-0.2)
    line(t, style.lead, 23, [(2, "A2", 0.3, 0.6), (2.5, "C#3", 0.3, 0.6), (3, "E3", 0.3, 0.65), (3.5, "G3", 0.3, 0.7)], pan=-0.2)
    # C: herkes susar, tahta sesleri sayar
    for bar in range(24, 30):
        _, _, chord = HARMONY[bar]
        voice(t, style.lead, chord[0], bar * 4, 0.4, 0.55, pan=-0.2)
        voice(t, style.tap, midi(chord[2]) + 12, bar * 4 + 2, 0.3, 0.4, pan=0.4)
        if bar % 2:
            voice(t, style.tap, midi(chord[1]) + 12, bar * 4 + 2.5, 0.3, 0.3, -2, pan=0.4)
            voice(t, style.high, midi(chord[2]) + 12, bar * 4 + 3.5, 0.2, 0.4, -4, pan=0.45)
    line(t, style.lead, 30, [(0, "D3", 0.5, 0.8), (2, "D2", 0.5, 0.65)], pan=-0.2)
    line(t, style.second, 31, [(2, "E4", 0.3, 0.5), (2.5, "F4", 0.3, 0.55), (3, "G#4", 0.3, 0.6), (3.5, "A4", 0.3, 0.6)], pan=0.3)
    return t.render(True)


def _comp(name, octave=0, db=0):
    return ((name, octave, db),) * 3


EIGHTHS = tuple(i / 2 for i in range(8))
QUARTERS = (0, 1, 2, 3)
STYLES = {
    "cat_castle": Style(),
    # Çiftlik: obua kaz gibi öter, tuba bahçede yürür, inek çanı.
    "goose_manor": Style(lead=("oboe", 1, -2), second=("bassoon", -1, 0), high=("piccolo", 0, -7), long=("oboe_long", 0, -4), bass=("tuba", 0, -2), body=("bassoon", 0, -4),
                         drums=(("cowbell", (1.5,), 0.4, -20, 0.4), ("woodblock_low", (1, 3), 0.35, -16, -0.4), ("shaker", EIGHTHS, 0.4, -22, 0.15))),
    # Dişliler: klavsen ve ksilofon tıkır tıkır, sekiz ölçüde bir çan.
    "clock_tower": Style(lead=("marimba", 0, 3), second=("xylophone", 0, -4), high=("glock", 0, -10), long=("bassoon_long", 0, -2), comp=_comp("harpsichord", 0, -7), pluck=("xylophone", 0, -11), tap=("xylophone", 0, -9),
                         drums=(("claves", QUARTERS, 0.35, -19, 0.4), ("woodblock_low", (0.5, 1.5, 2.5, 3.5), 0.25, -19, -0.4)), accent=("chime_low", 0, 0.5, -17)),
    # Tozlu salon: klavsen, arp ve titrek keman.
    "portrait_house": Style(lead=("harpsichord", 1, -5), second=("violin_spic", 0, -5), high=("chimes", 0, -11), long=("violin", 0, -8), comp=_comp("harp", 0, -3), pluck=("harp", 0, -7), tap=("chimes", 0, -10),
                            drums=(("triangle", (2,), 0.2, -26, 0.4), ("woodblock_low", (1, 3), 0.25, -20, -0.4)), accent=("marktree", 0, 0.4, -24)),
    # Sahne: sürdinli trompet kasılır, yaylılar kıkırdar.
    "opera_castle": Style(lead=("cello_spic", 0, 2), second=("violin_spic", 0, -4), high=("piccolo", 0, -7), long=("trumpet_mute", 0, -4), pluck=("harp", 0, -6), tap=("glock", 0, -13),
                          drums=(("triangle", (1, 3), 0.25, -25, 0.4), ("tambourine", (1.5, 3.5), 0.25, -24, -0.3), ("snare_tap", (0, 2), 0.2, -25, 0.1)), accent=("cymbal_swell", 0, 0.3, -24)),
    # Güverte: trombon ve tuba sallanır, pikolo ıslık çalar.
    "pirate_fort": Style(lead=("trombone", 0, -2), second=("clarinet", 0, -3), high=("piccolo", 0, -7), long=("horn_long", -1, 0), bass=("tuba", 0, -1), body=("cello_pizz", 0, -1), tap=("marimba", 0, -3),
                         drums=(("snare_tap", (1, 1.5, 3), 0.35, -20, 0.2), ("bassdrum", (0,), 0.35, -18, 0), ("tambourine", (3,), 0.3, -21, -0.4))),
    # Buz: metal çubuklar, arp ve kızak çanları.
    "ice_castle": Style(lead=("chimes", 0, -1), second=("glock", 0, -10), high=("glock", 0, -12), long=("flute_long", 0, -3), bass=("bass_pizz", 0, 1), body=("harp", 0, -1), comp=_comp("harp", 0, -3), pluck=("glock", 0, -14), tap=("glock", 0, -13),
                        drums=(("sleigh", QUARTERS, 0.3, -23, 0.35), ("triangle", (2.5,), 0.2, -27, -0.4)), accent=("marktree", 0, 0.4, -23)),
    # Oyuncak kutusu: trampet, pikolo, ksilofon.
    "toy_castle": Style(lead=("clarinet", 0, 0), second=("piccolo", 0, -7), high=("piccolo", 0, -8), long=("trumpet_mute", 0, -4), comp=_comp("xylophone", 1, -9), body=("bassoon", 0, -3), pluck=("glock", 0, -14), tap=("glock", 0, -13),
                        drums=(("snare_tap", (0, 1, 1.5, 2, 3, 3.5), 0.35, -20, 0.2), ("woodblock", (1, 3), 0.35, -18, -0.4))),
    # Kazanlar: marimba fokurdar, titreşen çubuk hırlar.
    "alchemist_castle": Style(lead=("clarinet", 0, 0), second=("marimba", 0, 0), high=("oboe", 0, -6), long=("oboe_long", 0, -4), comp=_comp("marimba", 0, 0), body=("marimba", 0, 0), pluck=("marimba", 0, -5), tap=("marimba", 0, -2),
                              drums=(("guiro", (1,), 0.3, -23, 0.4), ("log", (0, 2.5), 0.35, -18, -0.3), ("shaker", EIGHTHS, 0.35, -23, 0.15)), accent=("vibraslap", 3, 0.5, -20)),
    # Final: korno, tuba, kısık timpani ve gong.
    "dragon_castle": Style(lead=("horn", 0, 0), second=("bassoon", -1, 0), high=("oboe", 0, -7), long=("trombone_long", -1, -2), bass=("tuba", 0, 0), body=("cello_spic", 0, 0), comp=(("cello_spic", 0, 0), ("viola_spic", 0, 0), ("viola_spic", 0, 0)),
                           drums=(("timpani_low", (0,), 0.3, -15, 0.1), ("log", (1, 3), 0.3, -19, -0.3)), accent=("gong", 0, 0.3, -17)),
}
for _castle, _style in STYLES.items():
    piece(f"{_castle}_calm", -21)(partial(calm, _style))
    piece(f"{_castle}_sneak", -21)(partial(sneak, _style))


@piece("cat_castle_tense", -20)
def tense():
    """Sahip ayakta: tremolo, kalp gibi timpani, işleyen saat."""
    t = heist()
    for bar, (root, _, chord) in enumerate(HARMONY):
        at = bar * 4
        t.note("cello_trem", midi(root) + 12, at, 3.9, 0.7, db=1, pan=0.2, room=0.45)
        t.note("viola_trem", chord[1], at, 3.9, 0.6, db=-3, pan=-0.2, room=0.45)
        t.note("violin_trem", midi(chord[2]) + (12 if bar % 8 < 4 else 13 if bar % 8 == 5 else 12), at + (2 if bar % 2 == 0 else 0), 1.9 if bar % 2 == 0 else 3.9, 0.5, db=-7, pan=-0.45, room=0.5)
        t.drum("timpani_low", at, 0.55, -5, speed=_timpani(root))
        t.drum("timpani_low", at + 0.5, 0.35, -8, speed=_timpani(root))
        t.drum("timpani_low", at + 2, 0.45, -7, speed=_timpani(root))
        t.drum("timpani_low", at + 2.5, 0.3, -10, speed=_timpani(root))
        for i in range(8):
            t.drum("claves", at + i / 2, 0.5 if i % 2 == 0 else 0.25, -17, pan=0.5 if i % 2 else -0.5, speed=0.8 if i % 2 else 0.9)
        if bar % 4 == 3:
            for i, key in enumerate((midi(root) + 12, midi(root) + 13, midi(root) + 12)):
                t.note("bassoon", key, at + 2.5 + i * 0.5, 0.3, 0.8, db=-1, pan=-0.2)
        if bar % 8 == 7:
            t.drum("cymbal_swell", at + 0.2, 0.5, -9, room=0.5, length=2.4)
    return t.render(True)


def _timpani(root):
    """Kayıt re sesine yakındır; kök notaya çekilir."""
    away = (midi(root) - midi("D2") + 6) % 12 - 6
    return 2 ** (away / 12)


@piece("cat_castle_chase", -18)
def chase():
    """Kovalamaca: aynı akorlar, iki kat hızlı ayaklar."""
    t = heist()
    for bar, (root, fifth, chord) in enumerate(HARMONY):
        at = bar * 4
        low = midi(root)
        # Tuba um-pa, trombon arka vuruş
        for i in range(4):
            t.note("tuba", low if i % 2 == 0 else midi(fifth), at + i, 0.4, 0.8, db=-1, pan=0.15)
            for key in chord[:2]:
                t.note("trombone", key, at + i + 0.5, 0.2, 0.55, db=-8, pan=0.35)
        # Yaylılar koşar
        run = [0, 3, 7, 3] if bar % 2 == 0 else [12, 7, 3, 7]
        for i in range(16):
            step = run[i % 4]
            if chord in (BB[2], A7[2], EB[2], CM[2]) and step == 3:
                step = 4
            if chord in (CD[2], BD[2]) and step == 7:
                step = 6
            t.note("violin_spic", low + 24 + step, at + i / 4, 0.2, 0.8 if i % 4 == 0 else 0.55, db=-3, pan=-0.4)
            if i % 2 == 0:
                t.note("cello_spic", low + 12, at + i / 4, 0.2, 0.75 if i % 4 == 0 else 0.55, db=-4, pan=0.3)
        # Trampet
        for i, hit in enumerate((0.3, 0, 0.75, 0.25, 0.3, 0.25, 0.8, 0)):
            if hit:
                t.drum("snare", at + i / 2, hit, -9, pan=-0.1)
        for i in (0.75, 2.25, 3.75):
            t.drum("snare_tap", at + i, 0.4, -14, pan=-0.1)
        t.drum("bassdrum", at, 0.7, -6)
        t.drum("bassdrum", at + 2, 0.5, -8)
        for i in range(4):
            t.drum("tambourine", at + i + 0.5, 0.5, -15, pan=0.5)
        if bar % 8 == 0:
            t.drum("cymbal", at, 0.7, -8, room=0.5, length=3)
        if bar % 8 == 7:
            for i in range(8):
                t.note("xylophone", midi("A4") + i, at + 2 + i / 4, 0.2, 0.7, db=-6, pan=0.45)
    # Ezgi: korno ve ksilofon A ezgisini bağırır
    for bar, notes in (TUNE | TUNE_2).items():
        shout = [(b, midi(k) + 12, 0.35, 0.9) for b, k, *_ in notes]
        play(t, "horn", bar, shout, pan=-0.25)
        play(t, "xylophone", bar, [(b, k + 12, d, 0.7) for b, k, d, _ in shout], db=-9, pan=0.45)
    for bar in range(16, 24):
        chord = HARMONY[bar][2]
        play(t, "trumpet", bar, [(0, midi(chord[2]) + 12, 0.3, 0.8), (0.5, midi(chord[2]) + 12, 0.2, 0.6), (1, midi(chord[1]) + 12, 0.4, 0.8), (2.5, midi(chord[2]) + 12, 0.3, 0.85)], db=-3, pan=0.3)
    for bar in range(24, 31):
        chord = HARMONY[bar][2]
        play(t, "horn", bar, [(0, chord[2], 0.4, 0.95), (1.5, chord[1], 0.3, 0.85), (3, chord[2], 0.4, 0.95)], pan=-0.25)
        play(t, "xylophone", bar, [(i / 2, midi(chord[i % 3]) + 12, 0.2, 0.6) for i in range(8)], db=-10, pan=0.45)
    return t.render(True)


# --- Lobi: aynı ezgi majörde, plan masasında keyifli ---

@piece("lobby", -21)
def lobby():
    t = Track(100, 16 * 4, 0.6, seed=5)
    f, bb, c7, d, g7 = ("F2", "C2", ["A3", "C4", "F4"]), ("A#1", "F2", ["A#3", "D4", "F4"]), ("C2", "G1", ["A#3", "C4", "E4"]), ("D2", "A1", ["A3", "D4", "F4"]), ("G1", "D2", ["B3", "D4", "F4"])
    chords = [f, f, bb, f, d, g7, c7, c7, f, f, bb, f, bb, c7, f, c7]
    for bar, (root, fifth, chord) in enumerate(chords):
        at = bar * 4
        t.note("bass_pizz", root, at, 0.8, 0.8, db=2)
        t.note("bass_pizz", fifth, at + 2, 0.8, 0.65, db=2)
        if bar % 4 == 3:
            t.note("bass_pizz", midi(fifth) + 2, at + 3, 0.5, 0.55, db=1)
        for beat in (1, 3):
            for i, key in enumerate(chord):
                t.note("harpsichord", key, at + beat + i * 0.015, 0.4, 0.5, db=-9, pan=0.3)
        for beat in (1, 3):
            t.drum("tambourine", at + beat, 0.4, -16, pan=-0.3)
        t.drum("woodblock", at + 2.5, 0.35, -17, pan=0.4)
        for i in range(4):
            t.drum("shaker", at + i + 0.5, 0.4, -20, pan=0.1, length=0.12)
    major = {
        0: [(0, "F4", 0.4), (0.5, "G4", 0.4), (1, "A4", 0.4), (2, "C5", 0.4), (3, "B4", 0.5, 0.8)],
        1: [(0, "C5", 0.8, 0.75), (2.5, "A4", 0.3), (3, "G4", 0.4)],
        2: [(0, "D5", 0.4), (0.5, "C5", 0.4), (1, "A#4", 0.4), (2, "F4", 0.4), (3, "G4", 0.4)],
        3: [(0, "A4", 0.4), (1, "F4", 0.6)],
        4: [(0, "F4", 0.4), (0.5, "A4", 0.4), (1, "D5", 0.4), (2, "F5", 0.5, 0.8), (3, "D5", 0.4)],
        5: [(0, "B4", 0.4), (0.5, "D5", 0.3), (1, "G4", 0.5), (2, "B4", 0.4), (3, "D5", 0.4)],
        6: [(0, "C5", 0.5, 0.8), (1.5, "E5", 0.3), (2, "D5", 0.3), (3, "A#4", 0.4)],
        7: [(0, "G4", 0.5), (2, "E4", 0.3), (2.5, "G4", 0.3), (3, "A#4", 0.4)],
        12: [(0, "D5", 0.4), (0.5, "F5", 0.4), (1, "D5", 0.4), (2, "A#4", 0.4), (3, "C5", 0.4)],
        13: [(0, "E5", 0.4), (0.5, "D5", 0.3), (1, "C5", 0.4), (2, "G4", 0.4), (3, "A#4", 0.4)],
        14: [(0, "A4", 0.5, 0.8), (1, "C5", 0.3), (2, "F5", 0.8, 0.8)],
    }
    for bar in range(4):
        major[8 + bar] = major[bar]
    for bar, notes in major.items():
        play(t, "clarinet" if bar < 8 else "oboe", bar, notes, velocity=0.6, db=-1, pan=-0.25)
        if bar >= 8:
            play(t, "bassoon", bar, [(b, midi(k) - 12, *r) for b, k, *r in notes], velocity=0.55, db=-3, pan=0.15)
    play(t, "flute", 3, [(2, "C6", 0.2, 0.5), (2.5, "A5", 0.2, 0.5), (3, "F5", 0.3, 0.5)], db=-5, pan=0.45)
    play(t, "flute", 11, [(2, "C6", 0.2, 0.5), (2.5, "A5", 0.2, 0.5), (3, "F5", 0.3, 0.5)], db=-5, pan=0.45)
    play(t, "glock", 15, [(0, "C6", 0.5, 0.4), (0.5, "E6", 0.5, 0.4), (1, "G6", 0.5, 0.4), (2, "A#6", 1, 0.45)], db=-10, pan=0.45, room=0.6)
    return t.render(True)


# --- Kısa parçalar ---

@piece("sting_start", -17)
def sting_start():
    """Soygun başlıyor: üç parmak ucu adımı ve bir 'şşt'."""
    t = Track(BPM, 8, 0.5, seed=9, tail=2)
    for beat, key in ((0, "D2"), (1, "F2"), (2, "G#2")):
        t.note("bass_pizz", key, beat, 0.5, 0.85, db=4)
        t.note("bassoon", midi(key) + 12, beat, 0.3, 0.7)
        t.note("cello_pizz", midi(key) + 12, beat, 0.3, 0.6, db=-3)
    t.note("violin_trem", "A5", 3, 2.2, 0.5, db=-7, room=0.6)
    t.note("bassoon", "A2", 3, 0.4, 0.85)
    t.note("bass_pizz", "A1", 3, 0.8, 0.95, db=4)
    t.note("glock", "A6", 5, 1, 0.4, db=-9, room=0.8)
    return t.render(False)


@piece("sting_owner_awake", -14)
def sting_owner_awake():
    """Sahip uyandı!"""
    t = Track(120, 6, 0.5, seed=10, tail=2)
    for name, keys in {"trombone": ("D2", "G#2", "D3"), "horn": ("D3", "D#3", "G#3"), "tuba": ("D2",), "trumpet": ("G#4", "A4")}.items():
        for key in keys:
            t.note(name, key, 0, 0.5, 0.95, room=0.5)
            t.note(name, key, 1, 0.9, 0.95, db=1, room=0.6)
    for beat in (0, 1):
        t.drum("timpani_low", beat, 0.9, 1)
        t.drum("bassdrum", beat, 0.8, -3)
    t.drum("cymbal", 1, 0.8, -6, room=0.5, length=2.5)
    t.note("cello_trem", "D2", 1.2, 3.5, 0.8, db=0, room=0.5)
    t.note("violin_trem", "D#5", 1.2, 3.5, 0.7, db=-6, room=0.5)
    t.note("violin_trem", "D5", 1.2, 3.5, 0.7, db=-6, room=0.5)
    return t.render(False)


@piece("sting_owner_asleep", -20)
def sting_owner_asleep():
    """Ev sahibi uyumaya gitti: müzik kutusu ninnisi."""
    t = Track(76, 8, 0.5, seed=11, tail=3)
    for beat, key, length in ((0, "A5", 1), (1, "F5", 0.5), (1.5, "G5", 0.5), (2, "A5", 1), (3, "F5", 1), (4, "D6", 1), (5, "C6", 0.5), (5.5, "A5", 0.5), (6, "F5", 2)):
        t.note("glock", key, beat, length, 0.45, db=-3, room=0.6)
    for beat, keys in ((0, ("F3", "C4")), (2, ("F3", "A3")), (4, ("A#3", "D4")), (6, ("F3", "C4", "A3"))):
        for i, key in enumerate(keys):
            t.note("harp", key, beat + i * 0.08, 2, 0.4, db=-5, room=0.5)
    return t.render(False)


@piece("sting_quota", -16)
def sting_quota():
    """Günün hedefi tuttu."""
    t = Track(132, 8, 0.5, seed=12, tail=2)
    for beat, key, length in ((0, "C5", 0.3), (0.5, "C5", 0.2), (1, "F5", 0.4), (2, "A5", 1.2)):
        t.note("trumpet", key, beat, length, 0.8, room=0.45)
        t.note("horn", midi(key) - 12, beat, length, 0.8, db=-2, room=0.45)
        t.note("glock", midi(key) + 12, beat, 1, 0.5, db=-9, room=0.6)
    for key in ("F2", "F3", "C4"):
        t.note("trombone", key, 2, 0.8, 0.8, db=-3)
    t.drum("timpani_low", 1, 0.7, -3, speed=2 ** (3 / 12))
    t.drum("timpani_low", 2, 0.8, -2, speed=2 ** (3 / 12))
    t.drum("cymbal", 2, 0.5, -10, length=2)
    t.drum("marktree", 2.2, 0.5, -13, room=0.6)
    return t.render(False)


@piece("jingle_win", -16)
def jingle_win():
    """Gün kazanıldı: lobideki ezgi bandoyla."""
    t = Track(126, 16, 0.55, seed=13, tail=2.5)
    tune = [(0, "F4", 0.4), (0.5, "G4", 0.4), (1, "A4", 0.4), (2, "C5", 0.4), (3, "B4", 0.5), (4, "C5", 0.8), (5.5, "A4", 0.3), (6, "A#4", 0.4), (7, "G4", 0.4),
            (8, "F4", 0.3), (8.5, "A4", 0.3), (9, "C5", 0.4), (10, "F5", 1.6)]
    for beat, key, length in tune:
        t.note("trumpet", key, beat, length, 0.8, db=-1, pan=-0.2, room=0.4)
        t.note("clarinet", midi(key) + 12, beat, length, 0.65, db=-4, pan=0.3)
        t.note("glock", midi(key) + 24, beat, 0.6, 0.4, db=-13, pan=0.5, room=0.5)
    for beat, low, chord in ((0, "F2", ("A3", "C4")), (2, "C2", ("A3", "C4")), (4, "F2", ("A3", "C4")), (6, "C2", ("A#3", "E4")), (8, "F2", ("A3", "C4")), (10, "F2", ("A3", "C4", "F4"))):
        t.note("tuba", low, beat, 0.5, 0.8)
        for key in chord:
            t.note("horn", key, beat + (1 if beat < 10 else 0), 0.4 if beat < 10 else 1.2, 0.7, db=-4, pan=0.2)
        t.drum("bassdrum", beat, 0.6, -6)
        t.drum("tambourine", beat + 1, 0.5, -12, pan=0.4)
    for i in range(6):
        t.drum("snare", 9 + i / 6, 0.4 + i * 0.08, -9)
    t.drum("cymbal", 10, 0.7, -7, length=3)
    t.drum("timpani_low", 10, 0.8, -3, speed=2 ** (3 / 12))
    return t.render(False)


@piece("jingle_lose", -17)
def jingle_lose():
    """Gün kaybedildi: vah vah vah vaaah."""
    t = Track(84, 10, 0.5, seed=14, tail=2.5)
    for beat, key, length, bend in ((0, "A#2", 0.8, (0, 0, -0.4)), (1, "A2", 0.8, (0, 0, -0.4)), (2, "G#2", 0.8, (0, 0, -0.4)), (3, "G2", 4, (0.3, 0, 0, -0.3, -0.8, -1.6, -3.5))):
        t.note("trombone_long", key, beat, length, 0.85, db=0, bend=bend, room=0.4)
        t.note("trumpet_mute", midi(key) + 24, beat, length, 0.6, db=-10, bend=bend, pan=0.3, room=0.4)
        t.note("bass_pizz", midi(key) - 12, beat, 0.7, 0.7, db=0)
    for beat, chord in ((0, ("D4", "F4")), (1, ("C#4", "E4")), (2, ("C4", "D#4")), (3, ("B3", "F4"))):
        for key in chord:
            t.note("viola_pizz", key, beat, 0.4, 0.5, db=-5, pan=-0.3)
    t.note("tuba", "C2", 7.5, 0.4, 0.8, db=-1)
    t.drum("bassdrum", 7.5, 0.6, -6)
    t.drum("woodblock", 8.2, 0.4, -14)
    return t.render(False)


def build(name):
    make, db, quality = PIECES[name]
    x = make()
    looped = not name.startswith(("sting", "jingle"))
    if looped:
        # Süzgeç ve sınırlayıcı döngünün başını sonundan sonra gelmiş gibi görsün.
        x = np.concatenate([x[-SR:], x, x[:SR]])
    x = audible_bass(highpass(x, 45, 2))
    x = limit(x * 10 ** ((db - loudest(x, 3.0)) / 20))
    x = x[SR:-SR] if looped else fade(x, 0.0, 0.6)
    write_ogg(OUT / f"{name}.ogg", x, quality)
    return name, len(x) / SR, np.abs(x).max(), loudest(x, 3.0)


if __name__ == "__main__":
    wanted = [n for n in PIECES if len(sys.argv) < 2 or any(part in n for part in sys.argv[1:])]
    with ProcessPoolExecutor(4) as pool:
        for name, duration, peak, db in pool.map(build, wanted):
            print(f"{name:24} {duration:6.2f} sn  tepe {20 * np.log10(peak):5.1f} dB  düzey {db:5.1f} dB")
