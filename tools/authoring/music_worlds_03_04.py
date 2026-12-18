"""Render original, sample-free scores for Super Diego worlds 03 and 04.

From the repository root: python3 tools/authoring/music_worlds_03_04.py
Requires NumPy, SciPy and FFmpeg with libvorbis. Phrases use MIDI intervals over
a named mode, in quarter-note units. Delay/reverb is circular so their tails
continue across the wrap; the gain is constant throughout each finished mix.
"""
from functools import lru_cache
from math import pi, tau
from pathlib import Path
import re
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44_100
ROOT = Path(__file__).resolve().parents[2]
MUSIC = ROOT / "game/assets/audio/music"
DORIAN = (0, 2, 3, 5, 7, 9, 10)
LYDIAN = (0, 2, 4, 6, 7, 9, 11)


def midi(tonic, mode, degree):
    octave, step = divmod(degree, 7)
    return tonic + 12 * octave + mode[step]


def frequency(pitch):
    return 440 * 2 ** ((pitch - 69) / 12)


def sine(cycles):
    return np.sin(tau * cycles)


def ramp(t, attack, release):
    a = .5 - .5 * np.cos(pi * np.minimum(1, t / attack))
    r = .5 - .5 * np.cos(pi * np.minimum(1, (t[-1] - t) / release))
    return a * r


@lru_cache(maxsize=384)
def pluck(pitch, tail, reed=False):
    """Three struck string modes with independent losses and a soft attack."""
    t = np.arange(round(tail * RATE)) / RATE
    f = frequency(pitch)
    x = f * t
    trem = .0025 * sine(5.1 * t)
    sound = sine(x + trem) * np.exp(-2.8 * t)
    sound += .42 * sine(2.003 * x + .21) * np.exp(-5.3 * t)
    sound += .21 * sine(3.008 * x + .34) * np.exp(-8.7 * t)
    sound += .12 * sine((4.005 if reed else 5.013) * x) * np.exp(-19 * t)
    sound += .07 * sine(8.041 * x) * np.exp(-45 * t)
    return sound * ramp(t, .008 if reed else .005, .092)


def flute(pitch, dur, rng):
    t = np.arange(round((dur + .17) * RATE)) / RATE
    f = frequency(pitch)
    x = f * t + .017 * sine(4.5 * t) * (1 - np.exp(-t * 6))
    breath = sosfilt(butter(2, (550, 2650), fs=RATE, btype="bandpass", output="sos"), rng.normal(size=t.size))
    sound = sine(x) + .19 * sine(2 * x) + .075 * sine(3 * x + .19)
    return (sound + .23 * breath) * ramp(t, .077, .165) * (1 - .13 * t)


def percussion(kind, rng):
    if kind == "frame":
        t = np.arange(round(.34 * RATE)) / RATE
        x = 70 * t + 3.2 * (1 - np.exp(-t * 24))
        body = sine(x) * np.exp(-15 * t) + .32 * sine(1.71 * x) * np.exp(-27 * t)
        air = sosfilt(butter(2, (680, 2170), fs=RATE, btype="bandpass", output="sos"), rng.normal(size=t.size))
        return (body + .27 * air * np.exp(-78 * t)) * ramp(t, .003, .035)
    if kind == "stone":
        t = np.arange(round(.22 * RATE)) / RATE
        pick = rng.uniform(.95, 1.05)
        body = (sine(t * 704 * pick) + .52 * sine(t * 1177 * pick) + .12 * sine(t * 2028 * pick))
        grain = sosfilt(butter(2, (1400, 4600), fs=RATE, btype="bandpass", output="sos"), rng.normal(size=t.size))
        return (body * np.exp(-38 * t) + .58 * grain * np.exp(-98 * t)) * ramp(t, .003, .025)
    t = np.arange(round(.15 * RATE)) / RATE
    grit = sosfilt(butter(2, (1630, 4550), fs=RATE, btype="bandpass", output="sos"), rng.normal(size=t.size))
    return grit * (np.exp(-36 * t) + .35 * np.exp(-54 * np.abs(t - .021))) * ramp(t, .009, .02)


@lru_cache(maxsize=384)
def glass(pitch, tail, halo=False):
    """Excite harmonic and inharmonic glass modes, let the upper modes dissipate."""
    t = np.arange(round(tail * RATE)) / RATE
    f = frequency(pitch)
    x = f * t
    sound = sine(x + .026 * sine(1.99 * x)) * np.exp(-1.05 * t)
    sound += .27 * sine(2.008 * x + .17) * np.exp(-3.7 * t)
    sound += (.19 if halo else .26) * sine(2.706 * x + .24) * np.exp(-8.4 * t)
    sound += .105 * sine(4.174 * x + .27) * np.exp(-25 * t)
    return sound * ramp(t, .041 if halo else .013, .24)


def breath_chord(pitches, dur, rng):
    t = np.arange(round(dur * RATE)) / RATE
    air = sosfilt(butter(2, (740, 3300), fs=RATE, btype="bandpass", output="sos"), rng.normal(size=t.size))
    voice = .103 * air * (.83 + .17 * sine(.63 * t + .33))
    for j, pitch in enumerate(pitches):
        f = frequency(pitch)
        x = f * t + .018 * sine(t * (.53 + .11 * j) + .11 * j)
        voice += (sine(x) + .12 * sine(2.002 * x + .16)) * (.68 + .28 * sine(.42 * t + .22 * j)) / (j + 1.8)
    return voice * ramp(t, min(dur * .29, .72), min(dur * .4, 1.05))


class Loop:
    def __init__(self, bars, beats, bpm):
        self.seconds_per_beat = 60 / bpm
        self.length = round(bars * beats * self.seconds_per_beat * RATE)
        self.dry = np.zeros((self.length, 2), dtype="float32")
        self.effect = np.zeros_like(self.dry)

    def put(self, beat, wave, gain, pan=0, wet=0, shift=0):
        pos = round((beat * self.seconds_per_beat + shift) * RATE) % self.length
        angle = (pan + 1) * pi / 4
        stereo = np.column_stack((wave * np.cos(angle) * gain, wave * np.sin(angle) * gain))
        n = min(len(wave), self.length - pos)
        self.dry[pos:pos+n] += stereo[:n]
        self.dry[:len(wave)-n] += stereo[n:]
        if wet:
            self.effect[pos:pos+n] += wet * stereo[:n]
            self.effect[:len(wave)-n] += wet * stereo[n:]

    def space(self, taps, lowpass):
        # Warm the echo separately from direct sound. Filtering extended wrapped
        # input removes the filter startup transient at the song's loop point.
        sos = butter(2, lowpass, fs=RATE, output="sos")
        room = sosfilt(sos, np.vstack((self.effect[-4096:], self.effect)), axis=0)[4096:]
        for ms, level, crossfeed in taps:
            delayed = np.roll(room[:, ::-1] if crossfeed else room, round(ms * RATE / 1000), axis=0)
            self.dry += level * delayed
        return self.dry


# A Dorian, 7/8 (3+2+2). The least predictable beat is kept for the little
# stone replies, not the downbeat. Four six-bar phrases; the middle trades
# the plucked foreground for the flute instead of repeating the same ostinato.
RUINS_CHORDS = (0, 0, 3, 0, 1, 4, 0, 2, 3, 6, 1, 4,
                5, 0, 6, 3, 1, 4, 0, 2, 3, 1, 4, 0)
RUINS_CALL = (
    ((0, 4), (1.0, 7), (1.5, 9), (2.5, 8), (3.0, 5)),
    ((.5, 4), (1.5, 2), (2.5, 0)),
    ((0, 3), (.75, 4), (1.5, 5), (2.5, 7)),
    ((.5, 9), (1.5, 7), (2.5, 8), (3.0, 6)),
    ((0, 5), (1.0, 8), (1.5, 11), (2.5, 9)),
    ((0, 6), (1.5, 8), (2.5, 4)),
    ((0, 4), (1.0, 7), (1.5, 9), (2.5, 11)),
    ((.5, 13), (1.5, 11), (2.5, 9)),
    ((0, 10), (1.5, 7), (2.5, 5), (3.0, 6)),
    ((.5, 3), (1.5, 4), (2.5, 6)),
    ((0, 5), (1.0, 3), (1.5, 1), (2.5, 3)),
    ((.5, 4), (1.5, 6), (2.5, 8)),
    ((0, 9), (2.5, 11)),
    ((1.5, 7),),
    ((0, 10), (2.5, 6)),
    ((1.5, 7), (2.5, 5)),
    ((0, 5), (2.5, 3)),
    ((1.5, 4), (2.5, 8)),
    ((0, 4), (1.0, 7), (1.5, 9), (2.5, 8), (3.0, 5)),
    ((.5, 6), (1.5, 4), (2.5, 2)),
    ((0, 3), (.75, 4), (1.5, 5), (2.5, 7)),
    ((.5, 8), (1.5, 10), (2.5, 11)),
    ((0, 8), (1.5, 6), (2.5, 4)),
    ((0, 7), (1.5, 2), (2.5, 0)),
)
RUINS_ANSWER = {
    1: ((0, 11, 1.7), (2.05, 9, 1.0)), 4: ((.4, 10, 1.7), (2.6, 8, .7)),
    5: ((.6, 9, 1.2), (2.4, 8, 1.0)), 8: ((.15, 12, 1.05), (1.6, 10, 1.45)),
    9: ((.6, 9, 1.6),), 11: ((.65, 6, 1.0), (1.9, 8, 1.65)),
    12: ((.35, 9, 1.05), (1.6, 11, 1.7)), 13: ((.2, 13, 1.05), (1.5, 12, .65), (2.45, 11, .75)),
    14: ((0, 10, 1.55), (1.67, 8, 1.4)), 15: ((.1, 7, 1.6), (2.5, 5, .85)),
    16: ((.2, 8, 1.35), (1.72, 10, 1.6)), 17: ((.1, 11, 1.45), (1.5, 8, 1.4)),
    19: ((.5, 9, 1.6), (2.5, 7, .95)), 21: ((0, 10, 1.3), (1.65, 8, 1.0)),
    23: ((.35, 7, 1.55), (2.14, 4, 1.2)),
}


def ruins():
    mix = Loop(24, 3.5, 113)
    rng = np.random.default_rng(132847)
    for bar, root in enumerate(RUINS_CHORDS):
        start = bar * 3.5
        bridge = 12 <= bar < 18
        chord = (root, root + 2, root + 4)
        bass = root - 7 if root <= 3 else root - 14
        for offset, degree, amp in ((0, bass, .16), (1.5, bass, .11), (2.5, bass + 4, .115)):
            if not (bridge and offset == 1.5):
                mix.put(start + offset, pluck(midi(57, DORIAN, degree), .76, True), amp, .03, .065)
        for group, offset in enumerate((.5, 1.5, 2.5) if not bridge else (.5, 2.5)):
            for idx, degree in enumerate(chord[1:]):
                voiced = degree if degree < 8 else degree - 7
                mix.put(start + offset, pluck(midi(57, DORIAN, voiced), .48, True),
                        (.055 if group else .066) * (.82 if idx else 1), .43 + idx * .09, .31, .009 + idx * .014)
        for i, (offset, degree) in enumerate(RUINS_CALL[bar]):
            accent = 1 if offset in (0, 1.5, 2.5) else .83
            mix.put(start + offset, pluck(midi(57, DORIAN, degree + 7), .68 if i < 3 else .60),
                    .185 * accent * (.6 if bridge else 1), -.29 + (i % 3) * .045, .34)
        for offset, degree, duration in RUINS_ANSWER.get(bar, ()):
            mix.put(start + offset, flute(midi(57, DORIAN, degree), duration * mix.seconds_per_beat, rng),
                    .12 if bridge else .081, .37, .44)
        for offset, amp in ((0, .167), (1.5, .091), (2.5, .083)):
            if offset == 0 or not bridge:
                mix.put(start + offset, percussion("frame", rng), amp * (.83 if bridge else 1), -.08, .11)
        for offset, amp in ((.5, .075), (1, .10), (2.02, .087), (2.99, .103)):
            if not bridge or offset in (1, 2.99):
                mix.put(start + offset, percussion("stone", rng), amp * (.7 if bridge else 1),
                        -.47 if offset in (.5, 2.02) else .55, .4, rng.uniform(-.005, .008))
        for offset in ((1.25, 3.23) if bar % 2 else (.76, 2.25, 3.23)):
            mix.put(start + offset, percussion("sand", rng), .049, -.65, .21, shift=rng.uniform(-.007, .01))
    return mix.space(((33, .28, True), (65, .23, False), (107, .24, True), (157, .20, False),
                      (213, .16, True), (294, .115, True), (394, .08, False), (525, .05, True)), 4300)


# D Lydian, 3/4. The glass melody is a slow glide with a six-beat gap in the
# middle, filled by breathing harmony and a few pointillist ice droplets.
ICE_CHORDS = (
    (38, (50, 57, 64, 66)), (38, (52, 59, 66, 68)), (35, (54, 57, 61, 64)), (35, (54, 61, 64, 69)),
    (40, (57, 59, 66, 68)), (40, (52, 59, 62, 68)), (40, (52, 59, 64, 68)), (40, (54, 59, 64, 69)),
    (38, (50, 57, 64, 66)), (38, (52, 57, 62, 68)), (42, (54, 61, 64, 69)), (42, (54, 62, 66, 68)),
    (35, (54, 59, 64, 66)), (35, (50, 57, 62, 69)), (40, (52, 59, 61, 68)), (40, (54, 59, 64, 68)),
    (38, (50, 57, 64, 66)), (38, (52, 57, 62, 68)), (33, (52, 61, 64, 71)), (33, (57, 62, 64, 66)),
)
ICE_TUNE = (
    ((.33, 2), (1.7, 3), (2.45, 4)),
    ((.9, 8),),
    ((.18, 7), (1.72, 6)),
    ((1.35, 4), (2.35, 2)),
    ((.4, 5), (2.05, 9)),
    ((.35, 8), (1.82, 5)),
    ((.62, 3), (2.45, 4)),
    ((1.0, 2),),
    ((.33, 2), (1.7, 3), (2.45, 4)),
    ((.9, 10),),
    ((.12, 9), (1.85, 7)),
    ((1.04, 6), (2.35, 3)),
    (),
    (),
    ((1.12, 7), (2.75, 8)),
    ((.68, 10), (2.04, 9)),
    ((.33, 7), (1.85, 5)),
    ((.28, 4), (1.7, 3)),
    ((.34, 1), (1.86, 4)),
    ((.24, 0), (1.63, -3)),
)


def ice():
    mix = Loop(20, 3, 81)
    rng = np.random.default_rng(418609)
    for bar, (bass, chord) in enumerate(ICE_CHORDS):
        start = bar * 3
        mix.put(start - .51, breath_chord(chord[:3], 3.80 * mix.seconds_per_beat, rng), .127, -.41, .5)
        mix.put(start - .13, breath_chord(chord[1:], 3.61 * mix.seconds_per_beat, rng), .105, .52, .55)
        if not bar % 2:
            mix.put(start - .27, breath_chord((bass, bass + 12), 6.14 * mix.seconds_per_beat, rng),
                    .115, -.04, .16)
        for i, (offset, degree) in enumerate(ICE_TUNE[bar]):
            pan = (.21, -.24, .33, .08)[(bar + i) % 4]
            amp = (.21 + rng.uniform(-.017, .014)) * (.76 if i > 0 else 1)
            mix.put(start + offset, glass(midi(62, LYDIAN, degree + 7), 2.30), amp, pan, .67)
        if bar % 4 != 0:
            pitch = chord[(bar + 1) % len(chord)] + 12
            mix.put(start + (2.25 if bar % 2 == 0 else .44), glass(pitch, 2.28, True),
                    .071 + .015 * (bar in (12, 13)), -.68 if bar % 2 == 0 else .67, .69)
        if bar in (2, 7, 11, 12, 13, 17, 18):
            high = chord[3] + 24
            mix.put(start + (.73 if bar % 2 else 1.91), glass(high, 1.95, True),
                    .021 if bar not in (12, 13) else .041, .72 if bar % 2 else -.73, .63)
    return mix.space(((47, .24, True), (83, .20, False), (138, .20, True), (191, .17, False),
                      (286, .17, True), (413, .15, False), (587, .13, True), (738, .08, True),
                      (962, .046, False), (1161, .036, True)), 3550)


def ffmpeg(*args, raw=None):
    return subprocess.run(("ffmpeg", "-hide_banner", "-nostats", *args), input=raw,
                          capture_output=True, check=True)


def measure(args, raw=None):
    result = ffmpeg(*args, "-af", "ebur128=peak=true", "-f", "null", "-", raw=raw)
    summary = result.stderr.decode().split("Summary:")[-1]
    loudness = re.search(r"I:\s+(-?[\d.]+) LUFS", summary)
    peak = re.search(r"Peak:\s+(-?[\d.]+) dBFS", summary)
    return float(loudness[1]), float(peak[1])


def write_track(index, title, mix):
    raw_args = ("-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-")
    audio = mix.astype("<f4")
    loudness, peak = measure(raw_args, audio.tobytes())
    dest = MUSIC / f"world_{index:02}.ogg"
    # Allow for variation in the Vorbis codec, without changing dynamics.
    gain = min(-19.1 - loudness, -2.35 - peak)
    ffmpeg("-y", *raw_args, "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", "4",
           "-metadata", f"TITLE={title}", "-metadata", "ALBUM=Super Diego",
           str(dest), raw=(audio * 10 ** (gain / 20)).astype("<f4").tobytes())
    final_lufs, final_peak = measure(("-i", str(dest)))
    if not (-20.3 <= final_lufs <= -18 and final_peak <= -2):
        raise RuntimeError(f"Outside the mix specification: {dest.name} ({final_lufs}, {final_peak})")
    print(f"{dest.name}: {len(mix) / RATE:.6f}s, {final_lufs:.1f} LUFS, {final_peak:.1f} dBTP")


if __name__ == "__main__":
    write_track(3, "Los relojes del mediodía", ruins())
    write_track(4, "Aliento del glaciar", ice())
