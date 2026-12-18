"""Action arrangements for worlds 05 and 06. NumPy, SciPy and FFmpeg/libvorbis.

Rebote de geodas: C# minor electro-funk at 156 BPM. Glass slap, pitched drum
breaks, organ stabs and pumping octave bass. Cascara de manglar: F blues bog
boogie at 144 BPM. Swung upright bass, woody kit, clav and a playful reed call.
Both are original 24-bar A/B/C scores; synthesis and Ogg muxing are deterministic.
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


@lru_cache(maxsize=256)
def tone(voice, midi, seconds):
    f = 440 * 2 ** ((midi - 69) / 12)
    release = {"glass": .14, "electrobass": .035, "organ": .08, "spark": .16,
               "upright": .095, "reed": .095, "clav": .06}[voice]
    t = time(seconds + release)
    p = 2 * np.pi * f * t
    if voice == "glass":
        y = (
            np.sin(p) * np.exp(-5.3 * t)
            + .45 * np.sin(2 * p) * np.exp(-15 * t)
            + .24 * np.sin(2.78 * p) * np.exp(-39 * t)
            + .14 * np.sin(4.05 * p) * np.exp(-53 * t)
            + .15 * np.sin(p * .5) * np.exp(-8 * t)
        )
        attack = .003
    elif voice == "electrobass":
        p += 1.15 * np.sin(p * 2) * np.exp(-16 * t)
        y = (.84 * np.sin(p) + .52 * np.sin(2 * p) + .19 * np.sin(3 * p)) * np.exp(-1.6 * t)
        attack = .006
    elif voice == "organ":
        y = np.sin(p) + .43 * np.sin(2 * p) + .18 * np.sin(3 * p) + .14 * np.sin(5 * p)
        y *= .70 + .30 * np.exp(-8 * t)
        attack = .013
    elif voice == "spark":
        y = np.sin(p + 1.32 * np.sin(2.01 * p) * np.exp(-25 * t)) * np.exp(-10 * t)
        attack = .004
    elif voice == "upright":
        p += .56 * (np.exp(-46 * t) - 1)
        y = (.82 * np.sin(p) + .61 * np.sin(2 * p) + .28 * np.sin(3 * p)
             + .24 * np.sin(4 * p) * np.exp(-7 * t) + .14 * np.sin(7 * p) * np.exp(-20 * t))
        y *= np.exp(-3.1 * t)
        attack = .009
    elif voice == "reed":
        p += 1.15 * (np.exp(-39 * t) - 1) + .16 * np.sin(37 * t) * (1 - np.exp(-7 * t))
        y = (.86 * np.sin(p) + .31 * np.sin(2 * p) + .28 * np.sin(3 * p)
             + .16 * np.sin(5 * p) + .075 * np.sin(7 * p))
        attack = .016
    else:  # clav
        y = (np.sin(p) + .57 * np.sin(2 * p) + .32 * np.sin(4 * p)
             + .25 * np.sin(5 * p) * np.exp(-21 * t)) * np.exp(-8.9 * t)
        attack = .004
    return y * env(t, attack, seconds, release)


def kit(seed, wooden):
    rng = np.random.default_rng(seed)
    t = time(.22)

    def noise(low, high):
        return sosfilt(butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"),
                       rng.normal(0, 1, t.size))

    kick_hz = 66 if wooden else 60
    phase = 2 * np.pi * (kick_hz * t + 3.3 * (1 - np.exp(-34 * t)))
    kick = (.95 * np.sin(phase) + .24 * np.sin(2 * phase) + .13 * noise(420, 2700))
    kick *= np.exp(-17 * t) * env(t, .003, .13, .09)
    if wooden:
        snap = (.72 * noise(820, 4100) * np.exp(-31 * t)
                + .47 * np.sin(2 * np.pi * 193 * t) * np.exp(-30 * t))
        hat = noise(3500, 9400) * np.exp(-73 * t) * 1.27
    else:
        pulse = np.exp(-62 * t)
        for delay in (.010, .022):
            pulse += .61 * np.exp(-95 * np.maximum(0, t - delay)) * (t > delay)
        snap = .69 * noise(920, 5900) * pulse + .39 * np.sin(2 * np.pi * 202 * t) * np.exp(-29 * t)
        hat = noise(5500, 14100) * np.exp(-85 * t) * 1.36
    clap_env = env(t, .004, .13, .09)
    tom_hz = 176 if wooden else 218
    p2 = 2 * np.pi * (tom_hz * t + 1.85 * (1 - np.exp(-59 * t)))
    block = (.75 * np.sin(p2) + .25 * np.sin(2.34 * p2) + .16 * noise(950, 3400)) * np.exp(-40 * t)
    bubble_phase = 2 * np.pi * (288 * t + 117 * (t - (1 - np.exp(-24 * t)) / 24))
    bubble = np.sin(bubble_phase) * env(t, .015, .03, .15) * np.exp(-16 * t)
    return kick, snap * clap_env, hat * clap_env, block * clap_env, bubble


class Loop:
    def __init__(self, bpm):
        self.beat = 60.0 / bpm
        self.mix = np.zeros((round(24 * 4 * self.beat * RATE), 2))

    def add(self, signal, bar, offset, level, pan=0.0, delay=0.0):
        index = (round(((bar * 4 + offset) * self.beat + delay) * RATE)
                 + np.arange(signal.size)) % self.mix.shape[0]
        self.mix[index] += signal[:, None] * level * np.sqrt([(1 - pan) / 2, (1 + pan) / 2])

    def note(self, bar, offset, midi, length, voice, level, pan=0.0, echo=False):
        signal = tone(voice, midi, length * self.beat)
        self.add(signal, bar, offset, level, pan)
        if echo:
            # One quiet reflection. The short lead stays sharply defined on a phone.
            self.add(signal, bar, offset, level * .13, -.63 if pan > 0 else .60, delay=.097)


def crystal():
    score = Loop(156)
    kick, clap, hat, rim, _ = kit(50613, False)
    # Hook: rising C#–F#–A, then a short fall and a gap for the backbeat.
    a = (
        ((0, 73, .19), (.50, 78, .19), (.76, 81, .21), (1.50, 78, .21),
         (2.24, 76, .28), (3.25, 73, .23), (3.54, 76, .18)),
        ((0, 71, .25), (.75, 73, .21), (1.48, 69, .37), (2.55, 66, .22),
         (3.25, 69, .18), (3.49, 71, .23)),
        ((0, 73, .19), (.51, 78, .22), (.76, 85, .27), (1.51, 81, .26),
         (2.24, 78, .31), (3.25, 76, .23), (3.55, 73, .21)),
        ((0, 75, .19), (.49, 78, .21), (1.00, 83, .25), (1.75, 80, .2),
         (2.48, 75, .24), (3.26, 72, .3)),
    )
    b = (
        ((.23, 81, .18), (.74, 81, .17), (1.22, 83, .19), (1.7, 85, .31),
         (2.66, 83, .24), (3.45, 80, .27)),
        ((.25, 78, .29), (1.25, 76, .31), (2.0, 73, .24), (2.75, 76, .22), (3.5, 78, .22)),
        ((0, 76, .22), (.52, 80, .24), (1.27, 83, .21), (1.77, 80, .35),
         (2.71, 76, .3), (3.47, 75, .24)),
        ((0, 73, .23), (.73, 71, .21), (1.51, 69, .27), (2.0, 71, .22), (3, 73, .30)),
    )
    c = (
        ((0, 85, .32), (.75, 83, .22), (1.5, 81, .28), (2.46, 78, .19), (2.76, 81, .25),
         (3.51, 78, .27)),
        a[1],
        ((0, 73, .20), (.51, 78, .21), (.76, 81, .24), (1.5, 85, .31),
         (2.5, 90, .26), (3.28, 85, .32)),
        ((0, 83, .24), (.52, 80, .22), (1.40, 78, .29), (2.49, 75, .23),
         (3.24, 72, .30), (3.68, 80, .22)),
    )
    chords = (
        ((37, (52, 56, 59, 63)), (45, (52, 56, 59, 61)),
         (42, (52, 57, 61, 64)), (44, (51, 54, 59, 60))),
        ((42, (52, 57, 61, 64)), (45, (54, 57, 59, 64)),
         (40, (51, 56, 59, 64)), (47, (51, 54, 57, 61))),
    )
    for bar in range(24):
        part = bar // 8
        k = bar % 4
        root, pitches = chords[part % 2][k]
        for j, (off, interval, length) in enumerate(((0, 0, .34), (.75, 12, .17), (1.30, 0, .25),
                                                     (2.00, 7, .23), (2.50, 0, .23), (3.24, 12, .19),
                                                     (3.72, 0, .20))):
            if k % 2 and off == 1.30:
                interval = 10
            if bar in (7, 15, 23) and off > 3.25:
                continue
            score.note(bar, off, root + interval, length, "electrobass", .44 if j == 0 else .34)
        for off in ((.48, 1.75, 2.73, 3.45) if part != 1 else (.3, 1.50, 2.31, 3.47)):
            if bar in (7, 15, 23) and off > 3.42:
                continue
            for j, midi in enumerate(pitches):
                score.note(bar, off + .009 * j, midi, .16 + .024 * (j % 2), "organ",
                           .097, (-.72, .46, .71, -.44)[j])
        for j, (off, midi, length) in enumerate((a, b, c)[part][k]):
            # The second pass develops the hook instead of copying the phrase verbatim.
            if bar % 8 >= 4 and k == 1 and j in (2, 4):
                midi += 2
            score.note(bar, off, midi, length, "glass", .49 - .053 * (j % 3),
                       (.12, -.27, .32, -.10)[j % 4], echo=j % 3 == 0)
            if part == 2 and j in (0, 4):
                score.note(bar, off + .021, midi - 12, .19, "spark", .16, -.56)
        if part == 1:
            for j, off in enumerate((.52, 1.04, 2.35, 3.05)):
                score.note(bar, off, pitches[j] + 12, .14, "spark", .18, (-.6, .6)[j % 2])
        for off in ((0, .73, 1.50, 2, 2.76) if k % 2 == 0 else (0, 1.26, 2, 3.50)):
            if not (bar in (7, 15, 23) and off > 2.75):
                score.add(kick, bar, off, .59 if off in (0, 2) else .36)
        for off in (1, 3):
            score.add(clap, bar, off, .47, -.11)
        for j in range(8):
            score.add(hat, bar, j / 2 + .027, .15 if j % 2 == 1 else .08, .43 if j % 2 else -.37)
        for j, off in enumerate((1.75, 2.5, 3.25, 3.50, 3.76) if k == 3 else (.48, 2.50)):
            score.add(rim, bar, off, .19 if k == 3 else .13, .45 if j % 2 else -.48)

    # Narrow pockets for the existing error/plate fundamentals (roughly 324, 421,
    # 529, 670 Hz). This processes only the backing, not the interactive sound.
    rounded = 1.35 * np.tanh(score.mix / 1.35)
    dry = np.concatenate((rounded[-RATE:], rounded), axis=0)
    for center, spread in ((324, 13), (421, 18), (529, 23), (670, 33)):
        sos = butter(2, [center - spread, center + spread], btype="bandstop", fs=RATE, output="sos")
        dry = sosfilt(sos, dry, axis=0)
    return dry[RATE:]


def swamp():
    score = Loop(144)
    kick, snare, brush, log, bubble = kit(60091, True)
    a = (
        ((0, 65, .24), (.66, 68, .22), (1, 69, .27), (1.67, 72, .43),
         (2.65, 75, .27), (3.33, 72, .24), (3.65, 69, .25)),
        ((.66, 65, .37), (1.66, 63, .28), (2, 65, .63), (3.32, 60, .22)),
        ((0, 70, .29), (.67, 72, .30), (1.33, 73, .18), (1.67, 74, .41),
         (2.67, 77, .31), (3.32, 74, .23), (3.65, 72, .26)),
        ((0, 74, .34), (.66, 72, .26), (1.31, 70, .22), (1.66, 68, .38),
         (2.64, 65, .22), (3.32, 63, .52)),
    )
    b = (
        ((.67, 67, .23), (1, 70, .22), (1.65, 76, .31), (2.3, 74, .28), (3.33, 72, .30)),
        ((0, 69, .25), (.65, 72, .23), (1.33, 75, .23), (1.65, 72, .27),
         (2.63, 69, .33), (3.31, 77, .43)),
        ((0, 74, .25), (.65, 77, .23), (1.3, 79, .29), (2, 82, .33),
         (2.69, 79, .25), (3.33, 77, .30)),
        ((.66, 76, .24), (1, 72, .24), (1.70, 70, .28), (2.63, 67, .34), (3.34, 64, .31)),
    )
    c = (
        ((0, 77, .2), (.40, 75, .18), (.66, 72, .23), (1.34, 69, .32),
         (2.0, 68, .27), (2.66, 65, .38), (3.7, 69, .22)),
        a[1],
        ((0, 77, .24), (.67, 80, .26), (1.32, 79, .22), (1.64, 77, .39),
         (2.65, 74, .24), (3.34, 72, .26)),
        ((0, 72, .23), (.67, 75, .23), (1.34, 74, .31), (2, 70, .29),
         (2.67, 67, .23), (3.31, 64, .41)),
    )
    changes = (
        ((41, (53, 57, 60, 63)), (41, (53, 57, 62, 63)),
         (46, (53, 56, 60, 62)), (46, (53, 56, 58, 62))),
        ((48, (55, 58, 62, 64)), (41, (53, 57, 60, 63)),
         (43, (53, 58, 62, 65)), (48, (55, 58, 60, 64))),
    )
    for bar in range(24):
        part = bar // 8
        k = bar % 4
        root, pitches = changes[part % 2][k]
        if bar in (7, 15, 23):
            root, pitches = 48, (55, 58, 62, 64)
        walk = ((0, 0, .42), (.65, 7, .26), (1.32, 9, .24), (1.68, 10, .22),
                (2.0, 12, .42), (2.64, 9, .25), (3.30, 7, .24), (3.65, 4, .23))
        for j, (off, interval, length) in enumerate(walk):
            if bar in (7, 15, 23) and j > 4:
                continue
            if k in (1, 3) and j in (3, 5):
                interval = 5 if j == 3 else 3
            score.note(bar, off, root + interval, length, "upright", .43 if j in (0, 4) else .33, -.05)
        for j, off in enumerate((.67, 1.68, 2.65, 3.66)):
            if bar in (7, 15, 23) and j > 1:
                continue
            for l, midi in enumerate(pitches):
                score.note(bar, off + l * .014, midi, .23 if j < 3 else .17, "clav",
                           .12 if j in (0, 2) else .093, (-.68, -.42, .30, .65)[l])
        for j, (off, midi, length) in enumerate((a, b, c)[part][k]):
            if bar % 8 >= 4 and k == 1 and j == 3:
                midi += 2
            if bar in (7, 15, 23) and j == 2:
                midi = 64
            score.note(bar, off, midi, length, "reed", .43 if j % 3 == 0 else .36, .16)
            if (part != 0 and j % 3 == 1) or (part == 0 and j == 2):
                score.note(bar, off + .042, midi - 12, length * .82, "clav", .22, -.56)
        if part == 1 and k in (1, 3):
            for j, off in enumerate((.33, 1.32, 2.32, 3.67)):
                score.note(bar, off, pitches[j] + 12, .15, "clav", .21, -.56 + .23 * j)
        for off in ((0, 1.65, 2.62) if k % 2 == 0 else (0, 2.02, 2.67, 3.67)):
            if not (k == 3 and off > 2.7):
                score.add(kick, bar, off, .53 if off < .1 else .34)
        for off in (1.015, 3.016):
            score.add(snare, bar, off, .44, -.09)
        for j in range(4):
            score.add(brush, bar, j + .033, .115, -.39)
            score.add(brush, bar, j + .679, .168, .51)
        for j, off in enumerate((0.69, 2.31, 3.64) if k in (0, 2) else (1.31, 2.69)):
            score.add(log, bar, off, .18, .52 if j % 2 == 0 else -.54)
        if k == 3:
            for j, off in enumerate((2.32, 2.68, 3.34, 3.66)):
                score.add(bubble if j % 2 else log, bar, off, .19 + .025 * j, -.52 + .31 * j)
    return 1.35 * np.tanh(score.mix / 1.35)


def render(name, title, mix, output_dir):
    raw = ["-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-"]
    # Eight milliseconds of raised cosine prevents a click even when Vorbis
    # decoders disagree on a few samples at the join. The beat remains intact.
    ramp = .5 - .5 * np.cos(np.linspace(0, np.pi, round(.008 * RATE)))
    mix[:ramp.size] *= ramp[:, None]
    mix[-ramp.size:] *= ramp[::-1, None]
    analysis = subprocess.run(
        ["ffmpeg", "-hide_banner", *raw, "-af", "ebur128=peak=true", "-f", "null", "-"],
        input=mix.astype("<f4").tobytes(), stderr=subprocess.PIPE, check=True,
    ).stderr.decode()
    loudness = float(re.findall(r"^\s*I:\s*(-?[\d.]+) LUFS", analysis, re.MULTILINE)[-1])
    true_peak = float(re.findall(r"^\s*Peak:\s*(-?[\d.]+) dBFS", analysis, re.MULTILINE)[-1])
    gain_db = min(TARGET_LUFS - loudness, -2.0 - true_peak)
    mastered = (mix * 10 ** (gain_db / 20)).astype("<f4")
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *raw,
         "-bitexact", "-c:a", "libvorbis", "-q:a", "4", "-metadata", f"TITLE={title}",
         "-metadata", "ARTIST=Super Diego", "-metadata", "ALBUM=Super Diego",
         "-metadata", "COMMENT=Original synthesized action score",
         str(output_dir / f"{name}.ogg")],
        input=mastered.tobytes(), check=True,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=DESTINATION)
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    render("world_05", "Rebote de geodas", crystal(), args.output_dir)
    render("world_06", "Boogie del manglar", swamp(), args.output_dir)
