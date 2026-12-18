"""Render original Super Diego music for Bosque Esmeralda and Costa de Coral.

Usage: python3 tools/authoring/music_worlds_01_02.py [1|2]
Requirements: NumPy, SciPy, FFmpeg with libvorbis. No samples or soundfonts.
The scores are in MIDI pitches; positions and lengths are in quarter notes.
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


def envelope(t, rise, release):
    return np.sin(0.5 * np.pi * np.minimum(1, t / rise)) ** 2 * np.sin(
        0.5 * np.pi * np.clip((t[-1] - t) / release, 0, 1)
    ) ** 2


class Score:
    def __init__(self, meter, bpm, seed):
        self.meter = meter
        self.beat = 60 / bpm
        self.frames = round(24 * meter * self.beat * RATE)
        self.dry = np.zeros((self.frames, 2), dtype=np.float64)
        self.wet = np.zeros_like(self.dry)
        self.rng = np.random.default_rng(seed)

    def noise(self, count, low, high):
        x = self.rng.standard_normal(count)
        filt = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
        return signal.sosfilt(filt, x)

    def _insert(self, target, at, x, pan):
        start = round(at * self.beat * RATE) % self.frames
        weight = np.array([np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2)])
        x = x[:, None] * weight
        first = min(len(x), self.frames - start)
        target[start : start + first] += x[:first]
        target[: len(x) - first] += x[first:]

    def hit(self, bar, start, instrument, pitch, length, amp, pan=0, wet=0.1):
        seconds = length * self.beat
        t = np.arange(round(seconds * RATE)) / RATE
        f = 440 * 2 ** ((pitch - 69) / 12)
        p = TAU * f * t
        s = np.sin
        e = np.exp

        if instrument == "wood":
            x = s(p) * e(-t * 6.7) + .21 * s(3.986 * p) * e(-t * 24)
            x += .10 * s(9.02 * p) * e(-t * 70)
            a, z = .004, .042
        elif instrument == "flute":
            phase = p + .30 * s(TAU * 5.1 * t) * (1 - e(-t * 6))
            x = s(phase) + .17 * s(2 * phase) + .069 * s(3 * phase)
            x *= .94 + .06 * s(TAU * 2.8 * t)
            x += self.noise(len(t), 1200, 3600) * (.050 + .09 * e(-t * 24))
            a, z = .045, .13
        elif instrument == "dulcimer":
            x = (s(p) + .30 * s(2.003 * p) + .11 * s(3.015 * p)) * e(-t * 4.8)
            x += .11 * s(p * 1.004) * e(-t * 5.7)
            a, z = .005, .045
        elif instrument == "bass":
            x = (s(p) + .24 * s(2 * p) * e(-t * 11) + .049 * s(3 * p)) * e(-t * 2.5)
            a, z = .016, .075
        elif instrument == "guitar":
            x = s(p) * e(-t * 9.0)
            for i, partial in enumerate((.33, .17, .092, .04, .02), start=2):
                x += partial * s(i * p + .015 * i * i) * e(-t * (8.5 + 2.2 * i))
            x += .10 * self.noise(len(t), 1200, 2900) * e(-t * 74)
            a, z = .006, .060
        elif instrument == "pan":
            x = (s(p) + .11 * s(1.48 * p) * e(-t * 9.5)) * e(-t * 3.8)
            x += (.25 * s(2.017 * p) + .097 * s(2.987 * p)) * e(-t * 11.6)
            a, z = .009, .063
        elif instrument == "tide":
            x = s(p + .36 * s(TAU * 2.25 * t)) + .15 * s(2 * p - 0.5)
            x += .098 * s(1.003 * p) + .057 * s(3.007 * p)
            x *= .84 + .16 * s(TAU * .57 * t)
            a, z = .24, .26
        elif instrument == "bubble":
            x = (s(p + 4.6 * (1 - e(-t * 10))) + .12 * s(2 * p)) * e(-t * 14)
            a, z = .012, .043
        elif instrument == "hand":
            x = (s(p + 2.2 * (1 - e(-t * 28))) + .20 * s(2.27 * p)) * e(-t * 29)
            x += .38 * self.noise(len(t), 270, 1670) * e(-t * 67)
            a, z = .003, .021
        elif instrument == "seed":
            x = self.noise(len(t), 2300, 6800) * e(-t * 35)
            a, z = .008, .015
        else:
            raise ValueError(instrument)

        x *= amp * envelope(t, a, z)
        at = bar * self.meter + start
        self._insert(self.dry, at, x, pan)
        if wet:
            self._insert(self.wet, at, x * wet, pan * .4)

    def melody(self, first_bar, bars, instrument, volume, pan, wet):
        for bar, notes in enumerate(bars, first_bar):
            for start, pitch, length in notes:
                emphasis = 1.1 if start in (0, 1.5, 2.5) else .93
                self.hit(bar, start, instrument, pitch, length, volume * emphasis, pan, wet)

    def mix(self, color):
        lowpass = signal.butter(2, color, fs=RATE, output="sos")
        # Warm early reflections preserve circular tails, including at the boundary.
        # Pad the filter with the loop end too; do not zero its history at the seam.
        mist = signal.sosfilt(lowpass, np.vstack((self.wet[-2205:], self.wet)), axis=0)[2205:]
        result = self.dry.copy()
        for delay, weight, swap in ((.043, .33, True), (.087, .31, False), (.142, .25, True),
                                    (.231, .16, False), (.344, .09, True), (.496, .045, False)):
            result += weight * np.roll(mist[:, ::-1] if swap else mist, round(delay * RATE), axis=0)
        return result


# Bosque: swinging pairs of dotted quarters with an occasional three-beat answer.
# Original A/B/A' melody in D major, with a warmer turn through B minor and E minor.
FOREST_LEAD = (
    ((0, 69, .90), (1.0, 71, .43), (1.5, 74, .94), (2.5, 76, .38)),
    ((0, 78, 1.05), (1.5, 76, .55), (2.5, 74, .45)),
    ((.5, 71, .55), (1.5, 74, .47), (2, 78, .65)),
    ((0, 76, 1.55), (2, 73, .68)),
    ((0, 74, .88), (1.0, 76, .42), (1.5, 79, .93), (2.5, 78, .43)),
    ((0, 76, .97), (1.5, 74, .57), (2.5, 71, .48)),
    ((.5, 67, .57), (1.5, 71, .52), (2.5, 73, .43)),
    ((0, 69, 1.66), (2, 73, .70)),
    ((0, 71, 1.23), (1.5, 78, .89)),
    ((.5, 76, .88), (1.5, 74, .49), (2.5, 73, .52)),
    ((0, 71, .76), (1, 69, .44), (1.5, 67, 1.18)),
    ((.5, 71, .51), (1.5, 73, .51), (2, 76, .56)),
    ((0, 78, .55), (1, 76, .48), (1.5, 74, .93), (2.5, 71, .46)),
    ((0, 69, 1.05), (1.5, 71, .58), (2.5, 74, .44)),
    ((.5, 76, .63), (1.5, 71, 1.20)),
    ((0, 73, 1.48), (2.5, 76, .53)),
    ((0, 69, .90), (1, 71, .45), (1.5, 74, .89), (2.5, 78, .47)),
    ((0, 81, .90), (1.5, 78, .55), (2.5, 76, .46)),
    ((.5, 74, .60), (1.5, 78, .55), (2.5, 76, .51)),
    ((0, 73, 1.25), (1.5, 76, .51), (2.5, 74, .44)),
    ((0, 71, .84), (1, 74, .43), (1.5, 79, 1.00), (2.5, 78, .47)),
    ((0, 76, .82), (1.5, 74, .60), (2.5, 71, .45)),
    ((.5, 67, .54), (1.5, 71, .52), (2.5, 73, .48)),
    ((0, 69, 1.15), (1.5, 73, .46), (2.5, 76, .56)),
)
FOREST_HARMONY = {
    # root; second bass; six higher notes playable in different order.
    "D": (38, 45, (62, 66, 69, 74, 76, 78)),
    "G": (43, 38, (59, 62, 67, 71, 74, 76)),
    "Bm": (47, 42, (59, 62, 66, 71, 74, 78)),
    "A": (45, 40, (57, 61, 64, 69, 73, 76)),
    "Em": (40, 47, (59, 64, 67, 71, 74, 76)),
    "D/F#": (42, 38, (62, 66, 69, 74, 76, 78)),
}


def forest():
    track = Score(3, 102, 1941)
    form = (
        "D G Bm A G D/F# Em A "
        "Bm D Em A Bm G Em A "
        "D G Bm A G D/F# Em A"
    ).split()
    track.melody(0, FOREST_LEAD[:8], "flute", .154, .22, .37)
    track.melody(8, FOREST_LEAD[8:16], "wood", .175, .21, .29)
    track.melody(16, FOREST_LEAD[16:], "flute", .145, .17, .37)
    for bar, key in enumerate(form):
        root, fifth, notes = FOREST_HARMONY[key]
        bridge = 8 <= bar < 16
        track.hit(bar, 0, "bass", root, 1.42, .151)
        if not bridge or bar % 2:
            track.hit(bar, 1.53, "bass", fifth, .84, .107)
        if bar in (3, 7, 11, 15, 23):
            track.hit(bar, 2.65, "bass", FOREST_HARMONY[form[(bar + 1) % 24]][0] - 2, .37, .075)
        if bar % 4 in (0, 2):
            ostinato = ((0, 0), (.52, 1), (1.02, 2), (1.52, 3), (2.05, 2), (2.52, 4))
        elif bar % 4 == 1:
            ostinato = ((0, 0), (.53, 2), (1.5, 4), (2.00, 3), (2.47, 1))
        else:
            ostinato = ((0, 0), (.5, 1), (1.0, 2), (1.52, 3), (2.54, 2))
        for index, (at, step) in enumerate(ostinato):
            track.hit(bar, at, "dulcimer" if bridge else "wood", notes[step], .70,
                      (.100 if index % 3 == 0 else .058) * (.73 if bridge else 1),
                      -.39 + .035 * index, .29)
        if bridge:
            for n in (1, 3):
                track.hit(bar, .16 + .10 * n, "flute", notes[n], 2.6, .033, -.18 + n * .12, .40)
        track.hit(bar, .01, "hand", 36, .34, .094 if not bridge else .066, -.07)
        track.hit(bar, 1.54, "hand", 45, .26, .060, .24, .22)
        for index, at in enumerate((.51, 1.04, 2.03, 2.50)):
            if not (bridge and index == 0):
                track.hit(bar, at, "seed", 0, .14, .045 + .010 * (index % 2), .34 * (-1) ** index)
    return track.mix(4300)


# Costa: four-beat groove and upper-register syncopation. Voicings have added 6ths,
# major 7ths and suspended tones. The middle eight bars dive under the surface.
CORAL_LEAD = (
    ((.55, 74, .79), (1.85, 76, .52), (2.55, 81, 1.02)),
    ((.05, 79, .59), (1.04, 76, .95), (3.03, 74, .56)),
    ((.58, 76, .74), (1.57, 79, .48), (2.60, 83, .91)),
    ((.58, 81, .72), (1.82, 77, .98), (3.50, 76, .40)),
    ((.54, 72, .53), (1.10, 76, .69), (2.13, 81, .55), (3.08, 79, .91)),
    ((.60, 76, .73), (1.60, 74, .67), (3.10, 71, .62)),
    ((.56, 72, .57), (1.60, 74, .56), (2.12, 77, 1.07)),
    ((.08, 76, 1.44), (2.59, 79, .77)),
    ((.58, 76, 1.23), (2.45, 74, .88)),
    ((.10, 72, 1.53), (2.6, 74, .71)),
    ((.59, 76, .83), (1.59, 79, 1.35)),
    ((.36, 74, 1.38), (2.67, 69, 1.15)),
    ((.52, 71, .65), (1.59, 74, 1.35)),
    ((.09, 76, 1.63), (2.88, 79, .56)),
    ((.57, 77, 1.15), (2.58, 72, 1.00)),
    ((.10, 74, 1.54), (2.54, 76, 1.31)),
    ((.54, 74, .80), (1.85, 76, .51), (2.55, 81, 1.06)),
    ((.05, 84, .57), (1.09, 81, .96), (3.02, 79, .58)),
    ((.57, 76, .65), (1.57, 79, .46), (2.62, 83, .91)),
    ((.57, 85, .62), (1.86, 81, 1.12), (3.59, 77, .40)),
    ((.54, 76, .54), (1.10, 81, .58), (2.13, 84, .53), (3.08, 83, .96)),
    ((.60, 79, .65), (1.60, 76, .68), (3.10, 74, .54)),
    ((.56, 72, .61), (1.61, 76, .53), (2.12, 77, 1.04)),
    ((.09, 76, 1.35), (2.59, 79, .74), (3.57, 71, .52)),
)
CORAL_HARMONY = {
    "C6/9": (36, 43, (57, 62, 64, 67)),
    "G/B": (47, 50, (55, 59, 62, 64)),
    "Am7": (45, 40, (55, 60, 64, 69)),
    "Fmaj7": (41, 48, (57, 60, 64, 65)),
    "Em7": (40, 47, (55, 59, 62, 64)),
    "Dm9": (38, 45, (57, 60, 64, 65)),
    "G13": (43, 38, (57, 59, 64, 67)),
    "G7": (43, 38, (55, 59, 62, 65)),
    "C/E": (40, 43, (55, 60, 62, 64)),
}


def coral():
    track = Score(4, 124, 2085)
    form = (
        "C6/9 G/B Am7 Fmaj7 Am7 Em7 Dm9 G13 "
        "Am7 Fmaj7 C/E Dm9 Em7 Am7 Fmaj7 G7 "
        "C6/9 G/B Am7 Fmaj7 Am7 Em7 Dm9 G13"
    ).split()
    track.melody(0, CORAL_LEAD[:8], "pan", .222, .20, .30)
    track.melody(8, CORAL_LEAD[8:16], "tide", .085, .20, .63)
    track.melody(16, CORAL_LEAD[16:], "pan", .209, .21, .32)
    for bar, key in enumerate(form):
        root, fifth, notes = CORAL_HARMONY[key]
        submerged = 8 <= bar < 16
        track.hit(bar, 0, "bass", root, 1.24, .179 if not submerged else .144)
        track.hit(bar, (1.73 if bar % 2 == 0 else 2.12), "bass", fifth, .78, .131)
        track.hit(bar, 2.75, "bass", root + (12 if bar % 2 == 0 else 0), .52, .103)
        if bar % 4 in (1, 3):
            track.hit(bar, 3.56, "bass", CORAL_HARMONY[form[(bar + 1) % 24]][0] - 2, .43, .087)
        if submerged:
            for voice, pitch in enumerate(notes[:3]):
                track.hit(bar, .24 + voice * .10, "tide", pitch, 3.70, .043 - voice * .004,
                          [-.54, -.17, .42][voice], .7)
            for voice, at in enumerate((1.29, 2.54) if bar % 2 else (.73, 1.15, 3.43)):
                track.hit(bar, at, "bubble", notes[voice] + 12, .35, .080 - voice * .008,
                          (-1) ** voice * .50, .63)
            for at in (0, 2.5):
                track.hit(bar, at, "hand", 30, .34, .067)
        else:
            skanks = (.56, 1.55, 2.58, 3.58) if bar % 4 != 2 else (.57, 1.54, 2.76)
            for index, at in enumerate(skanks):
                for voice, pitch in enumerate(notes):
                    track.hit(bar, at + .017 * voice, "guitar", pitch, .41 if index % 2 else .53,
                              (.086 if index in (0, 2) else .066) * (.8 + .045 * voice),
                              -.53 + .15 * voice, .19)
            for at, pitch, volume in ((0, 35, .125), (1.56, 49, .067), (2.71, 37, .093), (3.13, 52, .050)):
                track.hit(bar, at, "hand", pitch, .30, volume, .10 if pitch < 40 else .32)
            for index, at in enumerate((.19, .62, 1.18, 1.64, 2.18, 2.61, 3.21, 3.70)):
                track.hit(bar, at, "seed", 0, .15, .043 if index % 2 else .023,
                          (-1) ** index * .46, .06)
    return track.mix(2700)


def render(number, title, samples):
    raw = samples.astype("<f4").tobytes()
    pcm = ["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-"]
    analysis = subprocess.run(
        pcm + ["-af", "loudnorm=print_format=json", "-f", "null", "-"],
        input=raw, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, check=True,
    ).stderr.decode()
    stats, _ = json.JSONDecoder().raw_decode(analysis[analysis.rfind("{"):])
    # Static gain only: no compression, and stereo balance/transients are unchanged.
    gain = min(-19.0 - float(stats["input_i"]), -3.2 - float(stats["input_tp"]))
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
    for world, title, compose in ((1, "Entre lianas", forest), (2, "Vaivén de coral", coral)):
        if options.world in (None, world):
            render(world, title, compose())


if __name__ == "__main__":
    main()
