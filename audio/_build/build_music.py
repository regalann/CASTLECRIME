"""Müziği besteler ve çalar: python build_music.py [ad parçası]

Soygun müziği aynı uzunlukta katmanlardan oluşur (calm, sneak, tense, chase). Oyun hepsini
birlikte başlatır, duruma göre açıp kısar (bkz. ../music_director.gd).
"""
import sys
from concurrent.futures import ProcessPoolExecutor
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


@piece("cat_castle_calm", -21)
def calm():
    """Bas pizzicato parmak ucunda yürür; gerisi boşluk."""
    t = heist()
    for bar, (root, fifth, chord) in enumerate(HARMONY):
        after = midi(HARMONY[(bar + 1) % BARS][0])
        step = after - 1 if bar % 2 else after + 1
        t.note("bass_pizz", root, bar * 4, 0.8, 0.8, db=2)
        t.note("bass_pizz", fifth, bar * 4 + 2, 0.8, 0.6, db=1)
        # Çello bir oktav üstten katılır; bas tek başına küçük hoparlörde kaybolur.
        t.note("cello_pizz", midi(root) + 12, bar * 4, 0.6, 0.6, db=-1, pan=0.1)
        t.note("cello_pizz", midi(fifth) + 12, bar * 4 + 2, 0.6, 0.5, db=-2, pan=0.1)
        if bar % 4 == 3:
            t.note("bass_pizz", midi(root) + 12, bar * 4 + 2.5, 0.4, 0.45)
        t.note("bass_pizz", step if step >= 28 else step + 12, bar * 4 + 3.5 if bar % 4 == 1 else bar * 4 + 3, 0.5, 0.5)
        if bar % 8 != 7:
            for beat, soft in ((1, 0.4), (3, 0.3)):
                if beat == 3 and bar % 2 == 0:
                    continue
                for i, key in enumerate(chord):
                    t.note(["cello_pizz", "viola_pizz", "viola_pizz"][i], key, bar * 4 + beat, 0.4, soft, db=1, pan=[0.3, -0.25, -0.35][i])
        t.drum("woodblock_low", bar * 4 + 1, 0.3, -16, pan=-0.4)
        t.drum("woodblock", bar * 4 + 3, 0.3, -17, pan=0.4)
        for i in range(8):
            t.drum("shaker", bar * 4 + i / 2, 0.45 if i % 2 else 0.2, -21, pan=0.15, length=0.12)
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


@piece("cat_castle_sneak", -21)
def sneak():
    """Ezgi: fagot sinsice yürür, klarnet ve flüt arkasından dalga geçer."""
    t = heist()
    up = lambda notes, by: [(b, midi(k) + by, *rest) for b, k, *rest in notes]
    for bar, notes in TUNE.items():
        play(t, "bassoon", bar, notes, velocity=0.65, pan=-0.2)
    # Cevaplar
    play(t, "clarinet", 1, [(1, "D5", 0.2, 0.5), (1.5, "C#5", 0.2, 0.5)], db=-3, pan=0.35)
    play(t, "clarinet", 3, [(2, "A4", 0.2, 0.5), (2.5, "G#4", 0.2, 0.5), (3, "A4", 0.3, 0.6)], db=-3, pan=0.35)
    play(t, "flute", 6, [(3, "D5", 0.2, 0.5), (3.5, "F5", 0.2, 0.55)], db=-4, pan=0.45)
    play(t, "flute", 7, [(0, "E5", 0.3, 0.6), (1, "C#5", 0.3, 0.5)], db=-4, pan=0.45)
    play(t, "bassoon", 7, [(2, "E3", 0.3), (2.5, "F3", 0.3), (3, "G#3", 0.3), (3.5, "A3", 0.3)], velocity=0.6, pan=-0.2)
    # A': klarnet bir oktav üstten katılır
    for bar, notes in TUNE_2.items():
        play(t, "bassoon", bar, notes, velocity=0.65, pan=-0.2)
        if bar < 14:
            play(t, "clarinet", bar, up(notes, 12), velocity=0.55, db=-3, pan=0.3)
    play(t, "glock", 14, [(1, "D6", 0.5, 0.4), (1.5, "F6", 0.5, 0.4), (2, "A6", 1, 0.5)], db=-9, pan=0.5, room=0.6)
    play(t, "flute", 15, [(0, "A5", 0.2, 0.5), (0.5, "G#5", 0.2, 0.5), (1, "F5", 0.2, 0.5), (1.5, "D5", 0.3, 0.5)], db=-5, pan=0.45)
    # B: klarnet uzun nefesle şarkı söyler, yaylılar tıngırdar
    song = [(16, 0, "A#4", 1.4), (16, 1.5, "A4", 0.5), (16, 2, "G4", 1), (16, 3, "D4", 1), (17, 0, "G4", 0.5), (17, 0.5, "A4", 0.5),
            (17, 1, "A#4", 1), (17, 2, "D5", 1.8), (18, 0, "A4", 1.4), (18, 1.5, "G#4", 0.5), (18, 2, "A4", 1), (18, 3, "F4", 1), (19, 0, "D4", 2.5),
            (20, 0, "F4", 1.4), (20, 1.5, "G4", 0.5), (20, 2, "G#4", 1), (20, 3, "A#4", 1), (21, 0, "D5", 1.5), (21, 1.5, "C5", 0.5), (21, 2, "G#4", 1.8),
            (22, 0, "A4", 1.4), (22, 1.5, "A#4", 0.5), (22, 2, "A4", 0.9), (22, 3, "G4", 0.9), (23, 0, "E4", 1.8)]
    for bar, beat, key, length in song:
        t.note("clarinet_long", key, bar * 4 + beat, length * 0.95, 0.55, db=-4, pan=0.25, room=0.45)
    for bar in range(16, 24):
        _, _, chord = HARMONY[bar]
        for beat in (0.5, 1.5, 2.5, 3.5):
            t.note("violin_pizz", midi(chord[int(beat) % 3]) + 12, bar * 4 + beat, 0.3, 0.4, db=-8, pan=-0.45)
    play(t, "bassoon", 19, [(2.5, "A3", 0.2, 0.5), (3, "F3", 0.2, 0.5), (3.5, "D3", 0.2, 0.5)], pan=-0.2)
    play(t, "bassoon", 23, [(2, "A2", 0.3, 0.6), (2.5, "C#3", 0.3, 0.6), (3, "E3", 0.3, 0.65), (3.5, "G3", 0.3, 0.7)], pan=-0.2)
    # C: herkes susar, tahta sesleri sayar
    for bar in range(24, 30):
        _, _, chord = HARMONY[bar]
        t.note("bassoon", chord[0], bar * 4, 0.4, 0.55, pan=-0.2)
        t.note("xylophone", midi(chord[2]) + 12, bar * 4 + 2, 0.3, 0.4, db=-9, pan=0.4)
        if bar % 2:
            t.note("xylophone", midi(chord[1]) + 12, bar * 4 + 2.5, 0.3, 0.3, db=-11, pan=0.4)
            t.note("flute", midi(chord[2]) + 12, bar * 4 + 3.5, 0.2, 0.4, db=-8, pan=0.45)
    play(t, "bassoon", 30, [(0, "D3", 0.5, 0.8), (2, "D2", 0.5, 0.65)], pan=-0.2)
    play(t, "clarinet", 31, [(2, "E4", 0.3, 0.5), (2.5, "F4", 0.3, 0.55), (3, "G#4", 0.3, 0.6), (3.5, "A4", 0.3, 0.6)], db=-3, pan=0.3)
    return t.render(True)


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
