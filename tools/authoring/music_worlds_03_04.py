"""Render original, sample-free scores for Super Diego worlds 03 and 04.

From the repository root: python3 tools/authoring/music_worlds_03_04.py
Requires NumPy, SciPy and FFmpeg with libvorbis. Phrases use MIDI intervals over
a named mode, in quarter-note units. Delay/reverb is circular so their tails
continue across the wrap, with a tiny edge guard for decoder rounding.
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


def time(duration):
    return np.arange(round(duration * RATE)) / RATE


@lru_cache(maxsize=384)
def marimba(pitch, duration):
    t = time(duration)
    x = frequency(pitch) * t
    woody = sine(x) * np.exp(-3.1 * t)
    woody += .54 * sine(3.993 * x + .24) * np.exp(-21 * t)
    woody += .18 * sine(9.02 * x) * np.exp(-41 * t)
    woody += .07 * sine(2.03 * x) * np.exp(-13 * t)
    return woody * ramp(t, .003, .064)


@lru_cache(maxsize=384)
def horn(pitch, duration):
    t = time(duration)
    x = frequency(pitch) * (t - .00036 * (1 - np.exp(-t * 58)))
    air = (1 - np.exp(-t * 50)) * np.exp(-t * 2.2)
    brass = sine(x + .012 * sine(9.1 * t))
    brass += .50 * sine(2 * x) + .28 * sine(3 * x + .41) + .13 * sine(4 * x + .27)
    brass += .065 * sine(6 * x) * np.exp(-15 * t)
    return brass * air * ramp(t, .013, .054)


@lru_cache(maxsize=384)
def glass(pitch, duration):
    t = time(duration)
    x = frequency(pitch) * t
    body = sine(x + .072 * sine(2.004 * x) * np.exp(-10 * t))
    body += .30 * sine(2.01 * x) * np.exp(-8 * t)
    body += .12 * sine(3.73 * x + .27) * np.exp(-35 * t)
    body += .055 * sine(6.11 * x + .18) * np.exp(-65 * t)
    return body * np.exp(-2.95 * t) * ramp(t, .005, .092)


@lru_cache(maxsize=384)
def strings(pitch, duration):
    t = time(duration)
    x = frequency(pitch) * t
    tone = sine(x) + .53 * sine(x * 2.002) + .20 * sine(x * 3.005 + .14)
    tone += .13 * sine(x * 4.002) * np.exp(-13 * t) + .08 * sine(x * 5.011)
    return tone * np.exp(-5.4 * t) * ramp(t, .008, .076)


@lru_cache(maxsize=384)
def bass(pitch, duration):
    t = time(duration)
    x = frequency(pitch) * t + .055 * (1 - np.exp(-t * 73))
    # Strong octave/third harmonic keeps the articulation on small speakers.
    tone = sine(x) + .72 * sine(x * 2) + .26 * sine(x * 3 + .14)
    tone += .18 * sine(x * 4) * np.exp(-9 * t)
    return tone * np.exp(-3.0 * t) * ramp(t, .006, .045)


@lru_cache(maxsize=384)
def kit(kind, variant):
    rng = np.random.default_rng(10837 + variant)
    if kind == "frame":
        t = time(.31)
        f = rng.uniform(61, 70)
        x = f * t + 2.85 * (1 - np.exp(-t * 29))
        air = band_noise(t, 660, 3000, rng)
        wave = (sine(x) + .51 * sine(1.62 * x)) * np.exp(-16 * t) + .32 * air * np.exp(-80 * t)
    elif kind == "stone":
        t = time(.19)
        x = 686 * rng.uniform(.87, 1.13) * t
        air = band_noise(t, 1050, 4100, rng)
        wave = (sine(x) + .49 * sine(1.78 * x) + .23 * sine(2.95 * x)) * np.exp(-53 * t)
        wave += .58 * air * np.exp(-62 * t)
    elif kind == "kick":
        t = time(.25)
        x = 58 * t + 4.37 * (1 - np.exp(-t * 24))
        wave = (sine(x) + .53 * sine(x * 2.002)) * np.exp(-15 * t)
        wave += .23 * band_noise(t, 560, 3400, rng) * np.exp(-95 * t)
    elif kind == "snare":
        t = time(.25)
        x = 171 * t * rng.uniform(.95, 1.05) + .61 * (1 - np.exp(-t * 67))
        wave = (sine(x) + .28 * sine(x * 1.68)) * np.exp(-24 * t)
        wave += .76 * band_noise(t, 1450, 6950, rng) * np.exp(-16 * t)
        wave += .46 * band_noise(t, 420, 2700, rng) * np.exp(-22 * t)
    else:
        t = time(.17)
        wave = (band_noise(t, 3350, 8500, rng) + .24 * sine(t * 5422)) * np.exp(-45 * t)
        wave += .31 * band_noise(t, 1250, 3600, rng) * np.exp(-44 * t)
    return wave * ramp(t, .0028, .035)


def band_noise(t, low, high, rng):
    flt = butter(2, (low, high), fs=RATE, btype="bandpass", output="sos")
    return sosfilt(flt, rng.normal(size=t.size))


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


# 7/8 at 160 BPM in E Dorian. The lead accents 2+2+3 against a
# 3+2+2 drum pattern, like Diego hopping to stay ahead of the temple traps.
# A: wooden call answered by brass. B: stone rolls against long brass
# calls. C: octave-up relay, then A' recalls the hook and shortens the coda.
RUINS_A = (
    ((0, 4), (.5, 6), (1, 7), (1.75, 4), (2.5, 9), (3, 7)),
    ((0, 6), (.75, 5), (1.25, 4), (2, 1), (2.75, 2)),
    ((0, 4), (.5, 6), (1, 7), (1.75, 4), (2.5, 10), (3, 9)),
    ((0, 8), (.75, 6), (1.25, 5), (2, 4), (3, 1)),
    ((0, 3), (.5, 4), (1.0, 5), (1.75, 8), (2.25, 10), (3, 8)),
    ((0, 6), (.75, 5), (1.25, 3), (2, 1), (2.75, 3), (3.25, 6)),
    ((0, 7), (.75, 2), (1.25, 5), (1.75, 4), (2.5, 2), (3, 1)),
    ((0, 0), (1, 4), (1.5, 6), (2, 7), (2.75, 11)),
)
RUINS_B = (
    ((0, 12, 1.2), (1.5, 10, .45), (2.25, 9, .8)),
    ((0, 8, .7), (1, 10, .5), (1.75, 9, .42), (2.5, 7, .83)),
    ((0, 11, 1.2), (1.5, 9, .45), (2.25, 8, .8)),
    ((0, 7, .7), (1, 8, .5), (1.75, 5, .47), (2.5, 6, .84)),
    ((0, 8, .52), (.75, 10, .4), (1.25, 12, .5), (2.25, 13, .8)),
    ((0, 11, .8), (1, 9, .52), (2, 7, .48), (2.75, 8, .5)),
    ((0, 10, .5), (1, 9, .62), (2, 7, .42), (2.75, 4, .5)),
    ((0, 5, .6), (1, 4, .5), (2, 1, .47), (2.75, 2, .5)),
)
RUINS_C = (
    ((0, 7), (.5, 4), (1.25, 9), (2.25, 10), (2.75, 11), (3.25, 9)),
    ((0, 8), (.5, 7), (1.25, 4), (1.75, 6), (2.25, 8), (3, 10)),
    ((0, 9), (.5, 5), (1.25, 11), (2.25, 12), (2.75, 13), (3.25, 11)),
    ((0, 10), (.5, 9), (1.25, 5), (1.75, 7), (2.25, 9), (3, 10)),
    ((0, 12), (.75, 11), (1.25, 10), (2.25, 8), (2.75, 10)),
    ((0, 11), (.75, 10), (1.25, 9), (2.25, 7), (2.75, 8)),
    ((0, 9), (.75, 8), (1.5, 6), (2.25, 7), (3.0, 6)),
    ((0, 4), (.75, 5), (1.5, 1), (2.25, 4), (3, 6)),
)
RUINS_ROOT = (0, 1, 0, 5, 3, 1, 4, 0, 3, 3, 5, 5, 3, 0, 6, 4,
              0, 1, 3, 3, 5, 0, 3, 4, 0, 1, 0, 5, 3, 1, 4, 0)


def ruins():
    mix = Loop(32, 3.5, 160)
    bpm = mix.seconds_per_beat
    for bar, root in enumerate(RUINS_ROOT):
        s, part, phrase = bar * 3.5, bar // 8, bar % 8
        notes = lambda degree: midi(52, DORIAN, degree)
        bass_root = root - 7 if root <= 3 else root - 14
        for offset, degree, amp in ((0, bass_root, .158), (.75, bass_root + 4, .09),
                                    (1.5, bass_root + 7, .12), (2.25, bass_root + 4, .10),
                                    (2.75, bass_root, .13), (3.25, bass_root + 1, .069)):
            if offset != 3.25 or phrase in (3, 7):
                mix.put(s + offset, bass(notes(degree), (.49 if not offset else .39) * bpm), amp, .01, .07)
        if part == 1:
            for i, (offset, degree, length) in enumerate(RUINS_B[phrase]):
                mix.put(s + offset, horn(notes(degree), (length + .1) * bpm), .205, -.18, .27)
                if i % 2 == 0:
                    mix.put(s + offset + .015, marimba(notes(degree + 7), .23), .103, .34, .23)
        else:
            melody = (RUINS_C if part == 2 else RUINS_A)[phrase]
            if part == 3 and phrase == 7:
                melody = ((0, 0), (.5, 2), (1.0, 4), (1.75, 7), (2.5, 4), (3.0, 6))
            for i, (offset, degree) in enumerate(melody):
                amp = .26 if i % 2 == 0 else .19
                mix.put(s + offset, marimba(notes(degree + 7), .26), amp, -.19 if i % 2 else -.10, .3)
                if i in (0, 2, 4):
                    mix.put(s + offset + .01, horn(notes(degree), .29),
                            .135 if part == 2 else .111, .36, .35)
        for offset in ((.5, 2, 3.0) if phrase % 2 == 0 else (.5, 1.75, 2.75)):
            chord = [root + 2, root + 4]
            for i, degree in enumerate(chord):
                mix.put(s + offset + i * .013, strings(notes(degree), .23), .089 if i else .102,
                        .39 if i else -.47, .24)
        for i, (offset, amp) in enumerate(((0, .17), (.99, .067), (1.5, .125), (2.5, .117), (3.2, .066))):
            if i != 4 or phrase in (3, 7):
                mix.put(s + offset, kit("frame", (bar + i) % 8), amp, -.02, .13)
        for i, (offset, amp) in enumerate(((.5, .089), (1.25, .043), (2, .115), (3, .083))):
            mix.put(s + offset, kit("stone", (2 * bar + i) % 8), amp, -.54 if i % 2 else .57, .33)
        if phrase == 7:
            for i, offset in enumerate((2.25, 2.75, 3.25)):
                mix.put(s + offset, kit("stone", 7-i), .072, -.49 + .45 * i, .28)
    return mix.space(((32, .24, True), (68, .21, False), (116, .19, True), (175, .14, False),
                      (241, .103, True), (328, .093, True), (451, .05, False)), 4180)


# 4/4 at 152 BPM in D Lydian: an elastic figure of five short glass notes
# sits over a backbeat and octave bass. The B figure makes longer leaps
# through the chord change; C moves to a double-time relay above the drums.
ICE_A = (
    ((0, 0), (.5, 4), (1, 5), (1.5, 8), (2.25, 9), (3, 7), (3.5, 4)),
    ((0, 5), (.75, 2), (1.5, 6), (2.25, 5), (3, 3), (3.75, 4)),
    ((0, 2), (.5, 5), (1, 7), (1.5, 9), (2.25, 10), (3, 8), (3.5, 6)),
    ((0, 7), (.75, 4), (1.5, 3), (2.25, 4), (3, 0)),
    ((0, 3), (.5, 6), (1, 7), (1.5, 9), (2.25, 10), (3, 11), (3.5, 9)),
    ((0, 7), (.75, 4), (1.5, 5), (2.25, 2), (3, 1), (3.75, 2)),
    ((0, 3), (.5, 4), (1, 5), (1.5, 6), (2.25, 8), (3, 7), (3.5, 5)),
    ((0, 4), (.75, 7), (1.5, 8), (2.25, 9), (3, 7)),
)
ICE_B = (
    ((0, 9), (.75, 6), (1.75, 5), (2.5, 7), (3.5, 8)),
    ((0, 9), (1, 10), (1.75, 12), (2.5, 10), (3, 8)),
    ((0, 6), (.75, 3), (1.75, 4), (2.5, 5), (3.5, 6)),
    ((0, 7), (1, 8), (1.75, 10), (2.5, 9), (3, 7)),
    ((0, 11), (.75, 9), (1.75, 7), (2.5, 8), (3.5, 9)),
    ((0, 10), (1, 12), (1.75, 13), (2.5, 11), (3, 10)),
    ((0, 8), (.75, 6), (1.75, 5), (2.5, 6), (3.5, 7)),
    ((0, 8), (1, 7), (1.75, 5), (2.5, 4), (3, 3), (3.5, 2)),
)
ICE_C = (
    ICE_A[0], ICE_A[1], ICE_A[2], ICE_A[3],
    ((0, 3), (.5, 6), (1, 7), (1.5, 9), (2, 10), (2.5, 11), (3, 12), (3.5, 13)),
    ((0, 11), (.5, 9), (1, 7), (1.5, 6), (2, 7), (2.5, 8), (3, 10), (3.5, 8)),
    ((0, 9), (.5, 8), (1, 7), (1.5, 5), (2, 6), (2.5, 5), (3, 3), (3.5, 1)),
    ((0, 2), (.5, 3), (1, 4), (1.5, 6), (2, 7), (2.5, 4), (3, 5), (3.5, 4)),
)
ICE_ROOT = (0, 1, 2, 0, 3, 2, 1, 4, 2, 5, 3, 0, 2, 5, 1, 4,
            0, 1, 2, 0, 3, 2, 1, 4)


def ice():
    mix = Loop(24, 4, 152)
    bpm = mix.seconds_per_beat
    for bar, root in enumerate(ICE_ROOT):
        s, part, phrase = bar * 4, bar // 8, bar % 8
        notes = lambda degree: midi(50, LYDIAN, degree)
        bass_root = root - 7 if root <= 3 else root - 14
        seq = (ICE_A, ICE_B, ICE_C)[part][phrase]
        for i, (offset, degree) in enumerate(seq):
            if part == 1:
                mix.put(s + offset, glass(notes(degree + 7), .53), .212 if not i % 2 else .174, -.19, .40)
                mix.put(s + offset + .019, strings(notes(degree), .41), .18, .37, .44)
                if i and i % 2 == 0:
                    mix.put(s + offset + .24, glass(notes(degree + 10), .29), .085, .66, .53)
            else:
                mix.put(s + offset, glass(notes(degree + 7), .41), .26 if not i % 2 else .21, -.18, .38)
                mix.put(s + offset + .013, strings(notes(degree), .34), .18, .26, .21)
                if i in (2, 5):
                    mix.put(s + offset + .023, glass(notes(degree + 11), .31), .073, .58, .49)
        for i, (offset, degree, dur, amp) in enumerate(
            ((0, bass_root, .55, .180), (.75, bass_root + 7, .30, .102),
             (1.5, bass_root + 4, .46, .134), (2.25, bass_root + 7, .33, .119),
             (2.75, bass_root, .52, .149), (3.5, bass_root + (7 if phrase % 2 == 0 else 4), .42, .121))
        ):
            mix.put(s + offset, bass(notes(degree), dur * bpm), amp, .015, .068)
        for offset in ((.5, 1.75, 2.5, 3.75) if phrase % 2 else (.5, 1.5, 2.75, 3.5)):
            for idx, degree in enumerate((root + 2, root + 4, root + 6)):
                mix.put(s + offset + idx * .024, strings(notes(degree), .32),
                        .077 if idx else .092, -.55 + idx * .47, .35)
        for i, (offset, amp) in enumerate(((0, .184), (.75, .071), (2.0, .133), (2.75, .128), (3.5, .088))):
            if i != 4 or phrase % 2:
                mix.put(s + offset, kit("kick", (bar + i) % 8), amp, .005, .08)
        for i, offset in enumerate((1, 3)):
            mix.put(s + offset, kit("snare", (bar + i) % 8), .104 if i else .124, -.02, .17, .003)
        for i in range(8):
            accent = .099 if i % 2 else .054
            mix.put(s + i * .5, kit("hat", (bar + i) % 8), accent,
                    -.57 if i % 2 == 0 else .56, .28)
        if phrase == 7:
            for i, offset in enumerate((3.35, 3.58, 3.82)):
                mix.put(s + offset, kit("snare", i + 2), .052 + .015 * i, -.39 + .32 * i, .17)
    return mix.space(((34, .24, True), (65, .21, False), (101, .20, True), (154, .17, False),
                      (217, .13, True), (307, .10, True), (411, .075, False),
                      (556, .054, True)), 5080)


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
    # Keep the cycle length fixed; a tiny raised-cosine edge guard minimizes
    # clicks if a Vorbis decoder trims or shifts a few samples at the seam.
    guard, fade = round(.0025 * RATE), round(.008 * RATE)
    edge = np.concatenate((np.zeros(guard), .5 - .5 * np.cos(np.linspace(0, pi, fade))))
    audio[:len(edge)] *= edge[:, None]
    audio[-len(edge):] *= edge[::-1, None]
    loudness, peak = measure(raw_args, audio.tobytes())
    dest = MUSIC / f"world_{index:02}.ogg"
    # Allow for variation in the Vorbis codec, without changing dynamics.
    gain = min(-19.0 - loudness, -2.05 - peak)
    ffmpeg("-y", *raw_args, "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", "4",
           "-metadata", f"TITLE={title}", "-metadata", "ALBUM=Super Diego",
           str(dest), raw=(audio * 10 ** (gain / 20)).astype("<f4").tobytes())
    final_lufs, final_peak = measure(("-i", str(dest)))
    if not (-20 <= final_lufs <= -18 and final_peak <= -1.5):
        raise RuntimeError(f"Outside the mix specification: {dest.name} ({final_lufs}, {final_peak})")
    print(f"{dest.name}: {len(mix) / RATE:.6f}s, {final_lufs:.1f} LUFS, {final_peak:.1f} dBTP")


if __name__ == "__main__":
    write_track(3, "Carrera entre relojes", ruins())
    write_track(4, "Derrape en el glaciar", ice())
