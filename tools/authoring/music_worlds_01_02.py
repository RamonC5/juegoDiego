"""Compose action themes for Super Diego worlds 01–02, from original scores.

Run: python3 tools/authoring/music_worlds_01_02.py [1|2]
Needs NumPy, SciPy and FFmpeg/libvorbis; no samples, soundfonts or network.
Scores use tick:pitch:length, where four ticks equal a quarter note.
"""

import argparse
import json
from pathlib import Path
import subprocess

import numpy as np
from scipy import signal

RATE = 44_100
OUTPUT = Path(__file__).resolve().parents[2] / "game/assets/audio/music"
TAU = 2 * np.pi
BARS = 24


def envelope(t, rise, release):
    attack = np.minimum(1, t / rise)
    tail = np.minimum(1, (t[-1] - t) / release)
    return np.sin(.5 * np.pi * attack) ** 2 * np.sin(.5 * np.pi * tail) ** 2


class Score:
    def __init__(self, bpm, swing, seed):
        self.bpm = bpm
        self.swing = swing
        self.beat = 60 / bpm
        self.frames = round(BARS * 4 * self.beat * RATE)
        self.dry = np.zeros((self.frames, 2), dtype=np.float64)
        self.wet = np.zeros_like(self.dry)
        self.timing = np.random.default_rng(seed)
        self.noise_gen = np.random.default_rng(seed + 83)

    def noise(self, count, low, high):
        x = self.noise_gen.standard_normal(count)
        filt = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
        return signal.sosfilt(filt, x)

    def _insert(self, target, tick, x, pan):
        start = round(tick * self.beat * RATE / 4) % self.frames
        weight = np.sqrt(np.array([(1 - pan) / 2, (1 + pan) / 2]))
        x = x[:, None] * weight
        first = min(len(x), self.frames - start)
        target[start : start + first] += x[:first]
        target[: len(x) - first] += x[first:]

    def hit(self, bar, start, voice, pitch, length, amp, pan=0, wet=.09):
        at = bar * 16 + start
        if start % 4 == 2:
            at += self.swing
        if at:
            at += self.timing.uniform(-.067, .067)
        amp *= self.timing.uniform(.954, 1.046)
        t = np.arange(round(length * self.beat * RATE / 4)) / RATE
        p = TAU * 440 * 2 ** ((pitch - 69) / 12) * t
        s, e = np.sin, np.exp

        if voice == "reed":
            v = p + .19 * s(TAU * 6.1 * t) * (1 - e(-10 * t))
            x = s(v) + .43 * s(3 * v) * e(-t * 8) + .19 * s(2 * v) + .10 * s(5 * v) * e(-t * 13)
            x += .10 * self.noise(len(t), 690, 2630) * e(-41 * t)
            a, z = .008, .035
        elif voice == "bark":
            x = s(p) * e(-t * 7) + .34 * s(2 * p) * e(-t * 13) + .18 * s(3.95 * p) * e(-t * 28)
            x += .085 * s(8.96 * p) * e(-t * 63)
            a, z = .003, .032
        elif voice == "brass":
            v = p + .36 * s(p) * e(-t * 9)
            x = s(v) + .43 * s(2 * v) * e(-t * 5) + .29 * s(3 * v) * e(-t * 7)
            x += (.18 * s(4 * v) + .12 * s(5 * v)) * e(-t * 15)
            a, z = .012, .043
        elif voice == "upright":
            x = (s(p) + .72 * s(2 * p) + .28 * s(3 * p) + .13 * s(4 * p)) * e(-t * 5)
            x += .11 * self.noise(len(t), 440, 1900) * e(-t * 52)
            a, z = .004, .039
        elif voice == "surf":
            x = s(p) * e(-t * 2)
            for i, partial in enumerate((.52, .31, .23, .14, .072, .029), start=2):
                x += partial * s(i * p + .031 * i * i) * e(-t * (3 + 2.5 * i))
            x += .11 * self.noise(len(t), 1250, 3300) * e(-t * 59)
            x *= .88 + .12 * s(TAU * 8 * t + .7)
            a, z = .004, .032
        elif voice == "steel":
            x = (s(p) + .32 * s(2.011 * p) * e(-t * 5)) * e(-t * 4.7)
            x += (.16 * s(2.83 * p) + .10 * s(4.036 * p)) * e(-t * 21)
            a, z = .005, .029
        elif voice == "submerged":
            v = p + .31 * s(2.5 * p) * e(-t * 6) + .24 * s(TAU * 4.7 * t)
            x = (s(v) + .26 * s(2 * v) + .18 * s(p * 1.009)) * e(-t * 4.4)
            x += .090 * s(3 * p) * e(-t * 9)
            a, z = .015, .048
        elif voice == "bubble":
            x = s(p + 8.3 * (1 - e(-t * 14))) * e(-t * 19)
            a, z = .009, .038
        elif voice == "pocket":
            x = (s(p) + .52 * s(2 * p) + .20 * s(3 * p)) * e(-t * 3.4)
            x += .25 * s(4 * p) * e(-t * 12)
            a, z = .006, .048
        elif voice == "drum":
            x = .89 * s(p + 6.3 * (1 - e(-t * 38))) * e(-t * 23)
            x += .24 * self.noise(len(t), 540, 2260) * e(-t * 59)
            a, z = .0035, .033
        elif voice == "snare":
            x = .70 * self.noise(len(t), 900, 6000) * e(-t * 22)
            x += .33 * s(p * 1.035 + 2 * (1 - e(-t * 36))) * e(-t * 34)
            a, z = .003, .033
        elif voice == "stick":
            x = (.60 * s(p) + .33 * s(2.25 * p)) * e(-t * 47)
            x += .32 * self.noise(len(t), 1550, 4670) * e(-t * 42)
            a, z = .003, .022
        elif voice == "hat":
            x = self.noise(len(t), 3300, 9400) * e(-t * 39)
            a, z = .004, .025
        else:
            raise ValueError(voice)

        x *= amp * envelope(t, a, z)
        self._insert(self.dry, at, x, pan)
        if wet:
            self._insert(self.wet, at, x * wet, pan * .4)

    def theme(self, first, score_text, voice, volume, pan, wet):
        for bar, measure in enumerate(score_text.strip().splitlines(), first):
            for spec in measure.split():
                start, pitch, length = map(int, spec.split(":"))
                accent = 1.08 if start in (0, 4, 7, 10) else .92
                self.hit(bar, start, voice, pitch, length, volume * accent, pan, wet)

    def mix(self, color):
        lowpass = signal.butter(2, color, fs=RATE, output="sos")
        # Carry the wet bus and filter state across the loop boundary.
        reflection = signal.sosfilt(lowpass, np.vstack((self.wet[-2205:], self.wet)), axis=0)[2205:]
        result = self.dry.copy()
        for delay, weight, swap in ((.034, .33, True), (.073, .28, False), (.131, .23, True),
                                    (.213, .19, False), (.317, .08, True), (.487, .041, False)):
            plane = reflection[:, ::-1] if swap else reflection
            result += weight * np.roll(plane, round(delay * RATE), axis=0)
        # Vorbis versions can reconstruct the edge a little differently. A short
        # raised-cosine taper leaves the downbeat intact and makes the join quiet.
        edge = round(.009 * RATE)
        taper = np.sin(np.linspace(0, .5 * np.pi, edge)) ** 2
        result[:edge] *= taper[:, None]
        result[-edge:] *= taper[::-1, None]
        return result


# BOSQUE, F major, 160 bpm: quick ascending skips, held answer, a minor chase
# led by brass, then an answer above the canopy. Walking bass and brushed kit.
FOREST_A = """
0:72:2 2:76:2 4:79:3 7:81:2 10:77:3 14:72:2
0:74:4 6:77:2 8:82:3 12:81:2 14:77:2
0:76:2 2:79:2 4:84:3 7:81:2 10:79:3 14:76:2
0:74:2 2:72:2 4:70:3 8:67:2 10:70:2 12:76:3
0:72:2 2:76:2 4:79:3 7:81:2 10:77:3 14:84:2
0:82:3 4:81:2 6:77:2 8:74:3 12:77:2 14:79:2
0:76:3 4:73:2 6:76:2 8:81:4 14:79:2
0:77:3 4:74:2 6:72:2 8:69:3 12:72:2 14:73:2
"""
FOREST_B = """
0:74:3 4:81:2 6:77:2 8:74:3 12:77:2 14:81:2
0:79:4 6:76:3 10:72:2 12:79:2 14:81:2
0:82:3 4:77:2 6:79:2 8:77:3 12:70:2 14:74:2
0:72:5 6:79:2 8:70:3 12:76:3
0:74:2 2:77:2 4:81:3 8:86:3 12:84:3
0:83:4 6:81:2 8:79:2 10:74:3 14:79:2
0:82:4 6:81:2 8:77:3 12:74:3
0:76:2 2:79:2 4:84:4 10:82:2 12:79:2 14:76:2
"""
FOREST_C = """
0:81:3 4:84:3 8:89:3 12:86:2 14:84:2
0:82:3 4:79:2 6:77:2 8:74:3 12:77:2 14:79:2
0:81:3 4:84:3 8:88:3 12:84:2 14:79:2
0:77:3 4:81:2 6:77:2 8:74:3 12:72:3
0:72:2 2:76:2 4:79:3 7:81:2 10:77:3 14:84:2
0:86:5 6:84:2 8:82:2 10:81:2 12:79:2 14:77:2
0:74:3 4:77:2 6:81:2 8:84:3 12:81:2 14:77:2
0:79:3 4:76:2 6:74:2 8:72:3 12:70:2 14:67:2
"""
FOREST_CHORDS = {
    "F": (41, (57, 60, 65, 69)), "Bb": (46, (58, 62, 65, 69)),
    "Am": (45, (57, 60, 64, 67)), "C7": (48, (58, 60, 64, 67)),
    "A7": (45, (57, 61, 64, 67)), "Dm": (38, (57, 60, 62, 65)),
    "Gm": (43, (55, 58, 62, 65)), "G7": (43, (55, 59, 62, 65)),
}


def forest():
    track = Score(160, .43, 10991)
    form = (
        "F Bb Am C7 F Bb A7 Dm "
        "Dm Am Bb C7 Dm G7 Gm C7 "
        "F Gm Am Dm F Bb Gm C7"
    ).split()
    track.theme(0, FOREST_A, "reed", .186, .17, .24)
    track.theme(0, FOREST_A, "bark", .088, -.17, .17)
    track.theme(8, FOREST_B, "brass", .176, .08, .23)
    track.theme(16, FOREST_C, "reed", .178, .12, .29)
    track.theme(16, FOREST_C, "bark", .091, -.20, .17)
    for bar, key in enumerate(form):
        root, chord = FOREST_CHORDS[key]
        next_root = FOREST_CHORDS[form[(bar + 1) % BARS]][0]
        third = 3 if key.endswith("m") else 4
        if bar % 4 == 3:
            walk = ((0, root), (4, root + third), (8, root + 7), (12, next_root - 2), (14, next_root - 1))
        elif bar % 4 == 1:
            walk = ((0, root), (4, root + 7), (6, root + third), (8, root + 12), (12, root + 7))
        else:
            walk = ((0, root), (4, root + 7), (8, root + third), (12, root + 7), (14, root + 12))
        for at, pitch in walk:
            track.hit(bar, at, "upright", pitch, 3.4 if at % 4 == 0 else 1.56, .156 if at % 4 == 0 else .094)
        for at in ((2, 6, 10, 14) if bar % 4 != 3 else (2, 7, 10)):
            for voice, pitch in enumerate(chord):
                track.hit(bar, at + .040 * voice, "bark", pitch, 1.55,
                          .055 if at in (6, 14) else .041, -.57 + .11 * voice, .18)
        for at in ((0, 8, 11) if bar % 2 else (0, 8)):
            track.hit(bar, at, "drum", 34, 3.2, .175 if at == 0 else .135, -.02, .04)
        for at in (4, 12):
            track.hit(bar, at + .045, "snare", 55, 2.4, .152 if at == 12 else .128, .18, .16)
        for at in range(0, 16, 2):
            track.hit(bar, at, "hat", 0, 1.20, .057 if at % 4 == 0 else .036, .40, .06)
        if bar % 4 == 3:
            track.hit(bar, 14, "stick", 72, 1.55, .077, -.36, .12)
            track.hit(bar, 15, "snare", 53, 1.36, .067, .11, .13)
        if 8 <= bar < 16:
            for at in (3, 11):
                track.hit(bar, at, "bark", chord[2] + 12, 1.2, .064, -.42, .20)
    return track.mix(4490)


# COSTA, E major, 146 bpm: surf riff with open-space answers on tuned steel.
# The underwater bridge changes timbre and keeps the syncopated bass/kick.
CORAL_A = """
0:76:3 3:80:2 6:83:3 10:81:3 14:78:2
0:76:4 6:73:2 9:76:3 13:78:2
0:81:2 3:85:2 6:83:3 10:81:2 12:78:2
0:80:3 4:76:2 7:75:2 10:71:4
0:76:3 3:80:2 6:83:3 10:81:3 14:85:2
0:88:4 6:85:2 9:83:3 13:80:2
0:78:2 3:81:2 6:83:3 10:81:2 12:78:2
0:76:2 3:75:2 6:71:3 10:78:3 14:80:2
"""
CORAL_B = """
0:80:2 3:85:2 6:88:4 11:85:3
0:83:3 4:80:2 7:76:2 10:78:4
0:81:2 3:85:2 6:90:4 11:88:3
0:87:3 4:85:2 7:81:2 10:78:4
0:76:3 3:80:2 6:83:3 10:85:3
0:88:3 4:85:2 7:83:2 10:80:4
0:78:3 3:81:2 6:85:3 10:83:3
0:81:2 3:78:2 6:75:3 10:71:3 14:75:2
"""
CORAL_C = """
0:76:3 3:80:2 6:83:3 10:81:3 14:78:2
0:76:3 4:83:2 6:88:2 9:85:3 13:83:2
0:81:2 3:85:2 6:88:3 10:85:2 12:81:2
0:83:3 4:80:2 7:78:2 10:75:4
0:76:3 3:80:2 6:83:3 10:81:3 14:85:2
0:88:4 6:90:2 9:88:3 13:85:2
0:83:2 3:81:2 6:78:3 10:81:2 12:85:2
0:83:2 3:81:2 6:78:3 10:75:3 14:71:2
"""
CORAL_CHORDS = {
    "E": (40, (59, 64, 68, 71)), "C#m": (49, (56, 59, 64, 68)),
    "A": (45, (57, 61, 64, 69)), "B": (47, (57, 59, 63, 66)),
    "G#m": (44, (59, 63, 66, 68)), "F#m": (42, (57, 61, 64, 66)),
}


def coral():
    track = Score(146, .07, 12184)
    form = (
        "E C#m A B E C#m F#m B "
        "C#m G#m F#m B E C#m F#m B "
        "E C#m A B E C#m F#m B"
    ).split()
    track.theme(0, CORAL_A, "surf", .193, .15, .41)
    track.theme(8, CORAL_B, "submerged", .173, .16, .55)
    track.theme(16, CORAL_C, "surf", .185, .13, .43)
    for bar, key in enumerate(form):
        submerged = 8 <= bar < 16
        root, chord = CORAL_CHORDS[key]
        next_root = CORAL_CHORDS[form[(bar + 1) % BARS]][0]
        bass = (
            ((0, root, 4.6), (6, root + 7, 2.2), (9, root + 12, 2.6), (12, root + 7, 1.45), (14, next_root - 1, 1.8))
            if bar % 2 else ((0, root, 4.1), (6, root + 12, 2.1), (9, root + 7, 2.7), (13, root, 2.2))
        )
        for at, pitch, length in bass:
            track.hit(bar, at, "pocket", pitch, length, .203 if at in (0, 9) else .137, -.05, .06)
        for at in ((2, 6, 11, 14) if bar % 4 != 3 else (2, 5, 10, 14)):
            for voice, pitch in enumerate(chord):
                track.hit(bar, at + .090 * voice, "submerged" if submerged else "surf", pitch,
                          1.90 if at != 11 else 1.43, (.037 if submerged else .050) * (1 - .055 * voice),
                          -.63 + .15 * voice, .24 if submerged else .17)
        if bar % 2 == 0 or submerged:
            for i, at in enumerate((5, 12)):
                track.hit(bar, at, "bubble" if submerged else "steel",
                          chord[(bar + i) % 4] + 12, 2.2, .107 if not submerged else .086, .55, .33)
        for at in (0, 6, 10):
            track.hit(bar, at, "drum", 32, 3.1, (.175 if at == 0 else .134) * (.93 if submerged else 1),
                      -.07, .06)
        for at in (4, 12):
            track.hit(bar, at + .113, "stick" if submerged else "snare",
                      66 if submerged else 52, 2.2, .126 if submerged else .132, .22, .16)
        for at in (2, 4, 7, 8, 11, 12, 14, 15):
            track.hit(bar, at, "hat", 0, 1.21, (.057 if at in (2, 11, 14) else .031) * (.65 if submerged else 1),
                      .44, .08)
        if bar % 4 == 3:
            for i, at in enumerate((13, 14, 15)):
                track.hit(bar, at, "drum", 53 - 4 * i, 1.47, .123, -.29 + .31 * i, .12)
    return track.mix(3150)


def render(number, title, samples):
    raw = samples.astype("<f4").tobytes()
    pcm = ["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-"]
    analysis = subprocess.run(
        pcm + ["-af", "loudnorm=print_format=json", "-f", "null", "-"],
        input=raw, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, check=True,
    ).stderr.decode()
    stats, _ = json.JSONDecoder().raw_decode(analysis[analysis.rfind("{"):])
    # Static gain leaves the phrasing and transient balance intact.
    gain = min(-19.0 - float(stats["input_i"]), -2.6 - float(stats["input_tp"]))
    output = OUTPUT / f"world_{number:02}.ogg"
    subprocess.run(
        pcm + ["-loglevel", "error", "-y", "-af", f"volume={gain:.2f}dB",
               "-c:a", "libvorbis", "-q:a", "4", "-bitexact",
               "-metadata", f"TITLE={title}", "-metadata", "ALBUM=Super Diego", str(output)],
        input=raw, check=True,
    )
    print(f"{title} · {len(samples) / RATE:.3f}s · {gain:+.2f}dB mastering gain · {output.name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("world", nargs="?", type=int, choices=(1, 2))
    options = parser.parse_args()
    for world, title, compose in ((1, "Salto entre copas", forest), (2, "A toda ola", coral)):
        if options.world in (None, world):
            render(world, title, compose())


if __name__ == "__main__":
    main()
