"""Generate two original Super Diego tracks (NumPy, SciPy, FFmpeg with libvorbis).

05 · Ecos de amatista: D Dorian, 7/8 (3+2+2), a struck-glass lead and a lower
     answering figure. It leaves space in both time and pitch for the geode.
06 · El baile del manglar: E minor/blues, 4/4 with a loping subdivision,
     rounded bass, woody drums and a wavering reed over rising bubbles.

All parts are synthesized; no samples, runtime synthesis or third-party music.
Time-domain tails and stereo reflections wrap across the end of each score.
Run from any directory; --output-dir may be used for a clean comparison build.
"""
import argparse
from functools import lru_cache
from pathlib import Path
import re
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44_100
DESTINATION = Path(__file__).resolve().parents[2] / "game/assets/audio/music"
TARGET_LUFS = -19.0


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def env(t, attack, hold, release):
    return np.clip(t / attack, 0, 1) * np.clip((hold + release - t) / release, 0, 1)


def partial(t, frequency):
    return np.sin(2 * np.pi * frequency * t)


@lru_cache(maxsize=256)
def tone(voice, midi, seconds):
    f = 440 * 2 ** ((midi - 69) / 12)
    if voice == "glass":
        t = time(seconds + .37)
        y = (
            partial(t, f) * np.exp(-2.2 * t)
            + .105 * partial(t, f * 2.71) * np.exp(-7 * t)
            + .05 * partial(t, f * 4.12) * np.exp(-14 * t)
        )
        return y * env(t, .018, seconds, .37)
    if voice == "stone":
        t = time(seconds + .23)
        y = partial(t, f) + .21 * partial(t, f * 2.01) * np.exp(-10 * t)
        return y * env(t, .013, seconds, .23) * np.exp(-3.2 * t)
    if voice == "veil":
        t = time(seconds + .54)
        y = .76 * partial(t, f) + .26 * partial(t, f * 1.004) + .11 * partial(t, f * 2)
        return y * env(t, .33, seconds, .54)
    if voice == "rootbass":
        t = time(seconds + .16)
        p = 2 * np.pi * f * (t + .0013 * (1 - np.exp(-t * 44)))
        y = .72 * np.sin(p) + .51 * np.sin(2 * p) + .24 * np.sin(3 * p) * np.exp(-3 * t)
        return y * env(t, .024, seconds, .16) * np.exp(-1.2 * t)
    if voice == "reed":
        t = time(seconds + .25)
        p = 2 * np.pi * f * t + .098 * np.sin(2 * np.pi * 4.7 * t) * (1 - np.exp(-4 * t))
        p += .75 * (np.exp(-33 * t) - 1)  # small breath-led scoop
        y = .78 * np.sin(p) + .24 * np.sin(2 * p) + .23 * np.sin(3 * p) + .045 * np.sin(5 * p)
        return y * env(t, .055, seconds, .25) * (.79 + .21 * np.sin(2 * np.pi * 2.2 * t))
    if voice == "strum":
        t = time(seconds + .18)
        p = 2 * np.pi * f * t
        y = np.sin(p) + .36 * np.sin(2 * p) * np.exp(-8 * t) + .18 * np.sin(4 * p) * np.exp(-17 * t)
        return y * env(t, .011, seconds, .18) * np.exp(-4.3 * t)
    raise ValueError(f"Unknown voice: {voice}")


class Loop:
    def __init__(self, bpm, quarters, bars):
        self.beat = 60.0 / bpm
        self.quarters = quarters
        self.mix = np.zeros((round(bars * quarters * self.beat * RATE), 2))

    def add(self, signal, quarter, level, pan=0.0, delay=0.0):
        index = (round((quarter * self.beat + delay) * RATE)
                 + np.arange(signal.size)) % self.mix.shape[0]
        self.mix[index] += signal[:, None] * level * np.sqrt([(1 - pan) / 2, (1 + pan) / 2])

    def note(self, bar, offset, midi, length, voice, level, pan=0.0, echo=False):
        quarter = bar * self.quarters + offset
        signal = tone(voice, midi, length * self.beat)
        self.add(signal, quarter, level, pan)
        if echo:
            # Decay is intentionally subtle; persistent stereo high notes would mask the plates.
            self.add(signal, quarter, level * .21, -.81, delay=.195)
            self.add(signal, quarter, level * .14, .8, delay=.321)
            self.add(signal, quarter, level * .057, -.4, delay=.465)


def crystal():
    bars = 24
    score = Loop(108, 3.5, bars)  # 46 2/3 s
    opening = (
        ((0, 62, .66), (1.0, 57, .41), (1.5, 60, .51), (2.5, 65, .71)),
        ((0, 64, .79), (1.5, 60, .53), (2.5, 62, .64)),
        ((.5, 57, .54), (1.5, 62, .55), (2.0, 65, .47), (2.5, 67, .72)),
        ((0, 65, .61), (1.5, 64, .63), (2.5, 57, .43), (3.0, 60, .36)),
    )
    descent = (
        ((0, 67, .63), (1.0, 65, .44), (1.5, 64, .71), (2.5, 60, .65)),
        ((.5, 62, .56), (1.5, 57, .62), (2.5, 60, .69)),
        ((0, 65, .61), (1.5, 64, .57), (2.5, 62, .62), (3.0, 57, .35)),
        ((0, 60, .85), (1.5, 57, .52), (2.5, 55, .66)),
    )
    # Dm9, Cadd9, G6, Cmaj7/G. Sustained pitches stay below the puzzle signal.
    harmony = (
        (38, (45, 50, 53, 60)), (36, (43, 48, 52, 62)),
        (43, (47, 50, 55, 64)), (43, (47, 48, 52, 55)),
    )
    seed = np.random.default_rng(53029)
    t = time(.34)
    tap = sosfilt(butter(2, [200, 980], btype="bandpass", fs=RATE, output="sos"),
                  seed.normal(0, 1, t.size))
    tap = (tap * .31 + partial(t, 138) * .75 + partial(t, 252) * .12) * np.exp(-23 * t)
    tap *= env(t, .008, .22, .12)
    for bar in range(bars):
        b = bar % 4
        section = bar // 8
        root, chord = harmony[b]
        if section == 1:  # second chamber: new bass route, inverted chord voicings
            root, chord = ((43, (43, 47, 55, 57)), (45, (48, 52, 55, 62)),
                           (41, (45, 48, 52, 55)), (40, (43, 47, 50, 55)))[b]
        if bar in (7, 23):
            root, chord = 45, (45, 48, 52, 55)
        score.note(bar, 0, root, 1.16, "stone", .31, -.12)
        score.note(bar, 1.5, root + 12, .62, "stone", .14, .14)
        if b != 3:
            score.note(bar, 2.5, root + 7, .52, "stone", .16, -.09)
        for i, pitch in enumerate(chord):
            score.note(bar, .11 * i, pitch, 3.24, "veil", .053 if section != 1 else .043,
                       (-.68, .59, .39, -.54)[i])
        for offset, level, pan in ((0, .13, 0.0), (1.5, .15, -.4), (2.5, .095, .46)):
            if section != 1 or offset != 2.5:
                score.add(tap, bar * 3.5 + offset, level, pan)
        phrase = (opening, descent, opening)[section]
        for j, (offset, midi, length) in enumerate(phrase[b]):
            if bar in (7, 15, 23) and offset > 2.5:
                continue
            if (bar // 4) % 2:
                if offset == 1.0:
                    offset += .12
                if b == 3 and j == 1:
                    midi = 62 if section == 2 else 55
            score.note(bar, offset, midi, length, "glass", .31 + (j % 2) * .026,
                       (-.41, -.18, .28, .45)[j], echo=True)
        if section == 1 or (section == 2 and b != 3):
            # Answer from the far wall, mainly in the lead's rests.
            score.note(bar, .75, chord[2], .47, "stone", .24, .47, echo=True)
            score.note(bar, 2.12, chord[1], .45, "stone", .19, -.46, echo=True)
    # The existing wrong-answer bell is pitched down to about 324 Hz. A narrow
    # spectral pocket keeps it audible as well as the three brighter plate notes.
    # Prime the filter with the loop's ending so its state also wraps at the seam.
    pocket = butter(2, [312, 343], btype="bandstop", fs=RATE, output="sos")
    wrapped = np.concatenate((score.mix[-RATE:], score.mix), axis=0)
    return sosfilt(pocket, wrapped, axis=0)[RATE:]


def swamp():
    bars = 16
    score = Loop(86, 4, bars)  # 44.65 s
    # E-m7, A7sus, G6, B7; the flat fifth in the call is a passing note.
    harmony = (
        (40, (47, 50, 55)), (45, (48, 52, 55)), (43, (47, 50, 52)), (47, (51, 54, 57)),
    )
    call = (
        ((.7, 64, .3), (1.36, 67, .43), (2.0, 70, .31), (2.37, 71, .74), (3.67, 67, .35)),
        ((.34, 64, .51), (1.68, 62, .35), (2.38, 64, 1.0)),
        ((.67, 67, .54), (1.68, 71, .34), (2.04, 74, .59), (3.38, 71, .42)),
        ((.67, 69, .35), (1.05, 66, .64), (2.37, 63, .45), (3.37, 59, .48)),
    )
    answer = (
        ((.36, 59, .39), (1.04, 62, .48), (1.68, 64, 1.0), (3.36, 62, .42)),
        ((.7, 60, .59), (2.36, 64, .56), (3.36, 67, .36)),
        ((0, 67, .63), (1.0, 71, .37), (1.64, 74, .73), (3.14, 76, .50)),
        ((.33, 75, .39), (1.05, 71, .45), (2.66, 66, .47), (3.36, 63, .56)),
    )
    seed = np.random.default_rng(60917)
    t = time(.36)
    drum = []
    for pitch, snap in ((73, 4.1), (132, 2.6), (176, 2.1)):
        phase = 2 * np.pi * (pitch * t + snap * (1 - np.exp(-23 * t)))
        noise = sosfilt(butter(2, [390, 1750], btype="bandpass", fs=RATE, output="sos"),
                        seed.normal(0, 1, t.size))
        y = .73 * np.sin(phase) + .31 * np.sin(1.67 * phase) + .26 * noise
        drum.append(y * env(t, .007, .235, .125) * np.exp(-t * 15))
    t = time(.25)
    bubbles = []
    for pitch in (178, 221, 280, 338):
        phase = 2 * np.pi * (pitch * t + 85 * (t - (1 - np.exp(-18 * t)) / 18))
        bubbles.append((.83 * np.sin(phase) + .19 * np.sin(2.07 * phase))
                       * env(t, .025, .09, .16) * np.exp(-t * 11))
    for bar in range(bars):
        b = bar % 4
        root, chord = harmony[b]
        if bar in (5, 13):
            root, chord = 36, (43, 48, 52)
        bassline = (
            ((0, 0, .66), (.71, 0, .35), (1.68, 7, .53), (2.66, 12, .53), (3.41, 7, .44))
            if b % 2 == 0 else
            ((0, 0, .73), (1.35, 7, .39), (2.0, 0, .55), (2.71, 12, .46), (3.67, -1, .30))
        )
        for j, (offset, degrees, length) in enumerate(bassline):
            # Raise C2/B1 entries into the audible range of a small phone speaker.
            midi = root + degrees
            score.note(bar, offset, midi if midi >= 38 else midi + 12,
                       length, "rootbass", .35 if j == 0 else .25, pan=-.045)
        for off, level in ((.66, .10), (1.66, .135), (2.34, .095), (3.65, .105)):
            for j, pitch in enumerate(chord):
                score.note(bar, off + .024 * j, pitch, .41, "strum", level, -.79 + j * .27)
        for off, index, level, pan in ((0, 0, .31, .03), (.68, 1, .15, -.48),
                                       (1.68, 2, .22, .42), (2.35, 0, .28, .04),
                                       (3.0, 1, .23, -.43), (3.66, 2, .13, .47)):
            if bar % 8 != 7 or off != 2.35:
                score.add(drum[index], bar * 4 + off, level, pan)
        for off in ((.39, 2.91, 3.41) if b % 2 else (1.19, 3.21)):
            score.add(bubbles[int(seed.integers(len(bubbles)))], bar * 4 + off,
                      .085, float(seed.uniform(-.67, .67)))
        phrase = answer if 4 <= bar < 8 or 12 <= bar < 16 else call
        for j, (off, pitch, length) in enumerate(phrase[b]):
            if bar == 15 and j > 1:
                continue  # brief break before the first bass slap comes back
            score.note(bar, off, pitch, length, "reed", .28 if j % 2 == 0 else .24, .32)
        if 8 <= bar < 12:
            score.note(bar, 3.11, chord[-1] + 12, .37, "strum", .18, -.56)
    dry = score.mix.copy()
    # Diffuse, short reflections, much less washy than in the cavern.
    score.mix += .048 * np.roll(dry[:, ::-1], round(.067 * RATE), axis=0)
    score.mix += .028 * np.roll(dry, round(.113 * RATE), axis=0)
    return score.mix


def render(name, title, mix, output_dir):
    raw = ["-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-"]
    analysis = subprocess.run(
        ["ffmpeg", "-hide_banner", *raw, "-af", "ebur128=peak=true", "-f", "null", "-"],
        input=mix.astype("<f4").tobytes(), stderr=subprocess.PIPE, check=True,
    ).stderr.decode()
    loudness = float(re.findall(r"^\s*I:\s*(-?[\d.]+) LUFS", analysis, re.MULTILINE)[-1])
    true_peak = float(re.findall(r"^\s*Peak:\s*(-?[\d.]+) dBFS", analysis, re.MULTILINE)[-1])
    # Reserve headroom for Vorbis reconstruction and true-peak overshoots.
    gain_db = min(TARGET_LUFS - loudness, -2.4 - true_peak)
    mastered = (mix * 10 ** (gain_db / 20)).astype("<f4")
    destination = output_dir / f"{name}.ogg"
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *raw,
         "-bitexact", "-c:a", "libvorbis", "-q:a", "4", "-metadata", f"TITLE={title}",
         "-metadata", "ARTIST=Super Diego", "-metadata", "ALBUM=Super Diego",
         "-metadata", "COMMENT=Original synthesized score",
         str(destination)],
        input=mastered.tobytes(), check=True,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=DESTINATION)
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    render("world_05", "Ecos de amatista", crystal(), args.output_dir)
    render("world_06", "El baile del manglar", swamp(), args.output_dir)
