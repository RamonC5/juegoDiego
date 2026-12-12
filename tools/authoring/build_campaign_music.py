"""Render six original synthesized backing loops with Python and FFmpeg."""
from array import array
from math import exp, sin, tau
from pathlib import Path
import random
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
RATE = 22050
# Tempo, MIDI tonic, scale, motif (relative degrees), color harmonic and pulse.
TRACKS = (
    (114, 55, (0, 2, 3, 5, 7, 8, 11), (0, 2, 4, 5, 4, 2, 1, 0), .20, .09),
    (98, 57, (0, 2, 4, 6, 7, 9, 11), (4, 2, 6, 5, 3, 2, 0, 1), .10, .05),
    (108, 54, (0, 2, 3, 5, 7, 9, 10), (0, 3, 5, 7, 6, 4, 2, 5), .33, .06),
    (106, 50, (0, 3, 5, 7, 10), (0, 1, 3, 2, 4, 3, 1, 2), .19, .13),
    (130, 59, (0, 2, 4, 5, 7, 9, 11), (0, 2, 4, 6, 7, 4, 5, 2), .16, .08),
    (138, 50, (0, 1, 3, 5, 7, 8, 10), (0, 4, 1, 5, 4, 3, 1, 0), .27, .14),
)


def render(index, config):
    bpm, tonic, scale, motif, color, pulse = config
    beat = 60.0 / bpm
    length = round(64 * beat * RATE)
    seconds_per_sample = 1.0 / RATE
    mix = array("f", [0.0]) * length
    rng = random.Random(3200 + index)
    roots = (0, 3 if index % 2 else 4, 5, 4)

    def freq(degree, octave):
        step, note = divmod(degree, len(scale))
        midi = tonic + 12 * (octave + step) + scale[note]
        return 440.0 * 2 ** ((midi - 69) / 12)

    def note(at, duration, pitch, volume, pluck, overtone):
        start = round(at * beat * RATE)
        count = round(duration * beat * RATE)
        for i in range(count):
            t = i * seconds_per_sample
            env = min(1., t / .014, (count - i) / (.055 * RATE)) * exp(-t * pluck)
            phase = tau * pitch * t
            mix[(start + i) % length] += volume * env * (sin(phase) + overtone * sin(phase * 2.0) + .05 * sin(phase * 3.0))

    for bar in range(16):
        root = roots[(bar // 2) % 4]
        for offset in (0, 1.5, 2.5):
            note(bar * 4 + offset, .65, freq(root + int(offset == 2.5) * 2, -1), .18, 3.7, .14)
        for degree in (root, root + 2, root + 4):
            note(bar * 4, 3.9, freq(degree, 0), .041, .38, .11)
        for step in range(8):
            if (step + bar % 3 + index) % 5 == 3:
                continue
            degree = motif[(step + 2 * bar) % 8] + root
            octave = int((bar % 8) >= 4 and step % 2 == 0)
            note(bar * 4 + step / 2, .5 if step % 2 else .75, freq(degree, octave), .115, 3.3 + index * .3, color)
        for step in range(8):
            at = round((bar * 4 + step / 2) * beat * RATE)
            if step % 4 == 0:
                for i in range(round(.17 * RATE)):
                    t = i * seconds_per_sample
                    mix[(at + i) % length] += pulse * sin(tau * (52 * t + 5.3 * (1 - exp(-t * 27)))) * exp(-t * 25)
            for i in range(round(.035 * RATE)):
                t = i * seconds_per_sample
                mix[(at + i) % length] += (rng.random() * 2 - 1) * pulse * .32 * exp(-t * 105)

    peak = max(map(abs, mix))
    audio = array("h", (round(32767 * .76 * x / peak) for x in mix))
    if sys.byteorder != "little":
        audio.byteswap()
    output = ROOT / f"game/assets/audio/music/campaign_{index + 3:02}.ogg"
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "s16le", "-ar",
                    str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", str(output)],
                   input=audio.tobytes(), check=True)


if __name__ == "__main__":
    for i, track in enumerate(TRACKS):
        render(i, track)
