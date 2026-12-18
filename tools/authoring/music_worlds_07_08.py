#!/usr/bin/env python3
"""Original wrap-mixed 44.1 kHz stereo cues for Super Diego worlds 07/08.

    python tools/authoring/music_worlds_07_08.py  # NumPy, SciPy, FFmpeg + libvorbis

Each score tick is an eighth note; every note, drum tail and reflection is
written modulo the exact loop length. No samples or soundfonts are used.
"""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile

import numpy as np
from scipy.signal import butter, sosfilt


RATE = 44_100
TAU = np.pi * 2
DEFAULT_OUTPUT = Path(__file__).resolve().parents[2] / "game/assets/audio/music"


def phase(hz, t):
    return TAU * hz * t


def smooth(x):
    return np.sin(np.clip(x, 0, 1) * np.pi / 2) ** 2


class Score:
    def __init__(self, meter, quarter_bpm, seed):
        self.step = 30 / quarter_bpm
        self.meter = meter
        self.size = round(16 * meter * self.step * RATE)
        self.audio = np.zeros((self.size, 2))
        self.rng = np.random.default_rng(seed)

    def write(self, bar, tick, sample, vol, pan, echo=0.0):
        origin = round((bar * self.meter + tick) * self.step * RATE)
        for delay, gain, position in [(0, 1, pan), (0.127, echo, -pan * .8),
                                      (0.293, echo * .45, pan * .4)]:
            if gain == 0:
                continue
            pan_angle = (position + 1) * np.pi / 4
            gains = np.array([np.cos(pan_angle), np.sin(pan_angle)]) * vol * gain
            start = (origin + round(delay * RATE)) % self.size
            length = min(len(sample), self.size - start)
            self.audio[start:start + length] += sample[:length, None] * gains
            if length < len(sample):
                self.audio[:len(sample) - length] += sample[length:, None] * gains

    def play(self, instrument, bar, tick, note, duration, vol, pan=0):
        duration *= self.step
        hz = 440 * 2 ** ((note - 69) / 12)
        if instrument == 'flute':
            tail = .115
            t = np.arange(round((duration + tail) * RATE)) / RATE
            # Vibrato grows after the attack; a filtered breath leads the tone.
            p = phase(hz, t) + .27 * smooth(t / .23) * np.sin(phase(5.2, t))
            breath = self.noise(t, 920, 4800)
            y = (.79 * np.sin(p) + .18 * np.sin(2 * p + .28) + .06 * np.sin(3 * p))
            y *= .89 + .11 * np.sin(phase(3.2, t) + .7)
            y += breath * (.048 + .10 * np.exp(-t * 13))
            y *= smooth(t / .042) * smooth((duration + tail - t) / tail)
            echo = .25
        elif instrument == 'harp':
            tail = .25
            t = np.arange(round((duration + tail) * RATE)) / RATE
            p = phase(hz, t)
            y = (np.sin(p) * np.exp(-t * 4.8)
                 + .46 * np.sin(p * 2.003) * np.exp(-t * 10)
                 + .15 * np.sin(p * 3.998) * np.exp(-t * 14))
            y *= smooth(t / .004) * smooth((duration + tail - t) / tail)
            echo = .21
        elif instrument == 'wind':
            tail = .58
            t = np.arange(round((duration + tail) * RATE)) / RATE
            p = phase(hz, t)
            offset = self.rng.uniform(-np.pi, np.pi)
            # Slow beating and a gentle timbre swell, not a detuned melody.
            y = .37 * np.sin(p * 1.001 + offset) + .36 * np.sin(.999 * p - offset)
            y += .10 * np.sin(2 * p + .22 * np.sin(phase(.74, t)))
            y += .06 * np.sin(3 * p + offset)
            y *= smooth(t / .43) * smooth((duration + tail - t) / tail)
            echo = .16
        elif instrument == 'bass':
            tail = .10
            t = np.arange(round((duration + tail) * RATE)) / RATE
            p = phase(hz, t)
            y = .77 * np.sin(p) + .23 * np.exp(-t * 2.4) * np.sin(2 * p)
            y += .10 * np.exp(-t * 7) * np.sin(3 * p)
            y *= smooth(t / .021) * smooth((duration + tail - t) / tail)
            echo = 0
        elif instrument == 'horn':
            tail = .16
            t = np.arange(round((duration + tail) * RATE)) / RATE
            # Modal horn bloom, muted upper partials to give cues headroom.
            p = phase(hz, t) - 1.1 * (1 - np.exp(-t * 23))
            p += .095 * smooth(t / .22) * np.sin(phase(4.7, t))
            y = .73 * np.sin(p) + .26 * np.sin(2 * p + .34)
            y += (.11 + .16 * smooth(t / .1)) * np.sin(3 * p + .52)
            y += .055 * np.sin(4 * p + .3)
            y *= smooth(t / .051) * smooth((duration + tail - t) / tail)
            echo = .17
        else:
            raise ValueError(instrument)
        self.write(bar, tick, y, vol, pan, echo)

    def noise(self, t, low, high):
        white = self.rng.standard_normal(len(t))
        return sosfilt(butter(2, (low, high), btype='bandpass', fs=RATE, output='sos'), white)

    def drum(self, instrument, bar, tick, vol, pan=0):
        if instrument == 'brush':
            t = np.arange(round(.16 * RATE)) / RATE
            y = self.noise(t, 1400, 6100) * np.exp(-t * 24)
            y *= smooth(t / .016)
            echo = .14
        elif instrument in ('low', 'mid', 'rim'):
            hz, length, decay = {'low': (67, .42, 8.8), 'mid': (106, .30, 11),
                                 'rim': (184, .15, 23)}[instrument]
            t = np.arange(round(length * RATE)) / RATE
            p = phase(hz, t) + phase(hz * .65 / 34, 1 - np.exp(-34 * t))
            y = np.sin(p) * np.exp(-decay * t)
            y += .35 * np.sin(p * 1.58 + .2) * np.exp(-t * (decay * 2.4))
            y += .17 * self.noise(t, 650, 3100) * np.exp(-t * 38)
            y *= smooth(t / .005)
            echo = .10 if instrument != 'low' else .045
        else:
            raise ValueError(instrument)
        y *= smooth((len(t) / RATE - t) / .025)
        self.write(bar, tick, y, vol, pan, echo)


# Islas del Cielo | «Corrientes de luz» | 6/8 • D Lydian with a D-major shelter.
# The opening D–F♯–A–B leap recurs in bars 5 and 13, with an E-pedal lift
# in the middle; every fourth bar leaves a breath on the dotted-quarter beat.
SKY_TUNE = [
    [(0,74,1), (1,78,.9), (2,81,.9), (3,83,2.1)],
    [(0,85,1.8), (2,83,.8), (3,81,1.7), (5,78,.8)],
    [(0,76,1), (1,78,.8), (2,81,.8), (3,86,2.1)],
    [(0,85,1.7), (2,81,.9), (3,78,1.7)],
    [(0,74,1), (1,78,.9), (2,81,.9), (3,83,2.1)],
    [(0,85,1.75), (2,83,.8), (3,81,1.55), (5,76,.8)],
    [(0,78,1), (1,79,.85), (2,83,.8), (3,86,1.75), (5,83,.8)],
    [(0,81,1.8), (2,76,.85), (3,74,1.75)],
    [(0,80,1.7), (2,83,.8), (3,88,2.0)],
    [(0,86,1), (1,85,.9), (2,83,.85), (3,78,1.68), (5,76,.8)],
    [(0,80,.92), (1,83,.86), (2,88,.87), (3,90,1.65), (5,88,.82)],
    [(0,85,1.7), (2,83,.87), (3,81,1.72)],
    [(0,74,1), (1,78,.9), (2,81,.9), (3,83,2.1)],
    [(0,85,1.7), (2,83,.8), (3,81,1.78), (5,78,.8)],
    [(0,76,1), (1,78,.8), (2,81,.8), (3,86,1.8), (5,85,.82)],
    [(0,83,1.7), (2,81,.84), (3,76,1.5), (5,73,.8)],
]
SKY_HARMONY = [
    (50, 62,66,69,76), (52, 64,68,71,76), (54, 61,66,69,76), (57, 61,64,69,71),
    (50, 62,66,69,76), (52, 64,68,71,76), (55, 62,67,71,78), (57, 62,64,69,76),
    (52, 64,68,71,76), (52, 64,66,71,74), (52, 64,68,71,78), (57, 61,64,69,76),
    (50, 62,66,69,76), (52, 64,68,71,76), (54, 61,66,69,74), (57, 61,64,69,76),
]


def sky():
    score = Score(meter=6, quarter_bpm=70, seed=70507)
    for bar, (root, *chord) in enumerate(SKY_HARMONY):
        for index, note in enumerate(chord):
            score.play('wind', bar, -.22, note, 6, .069, [-.62,.31,-.34,.66][index])
        score.play('bass', bar, 0, root, 3.65, .118)
        if bar not in (3, 7, 11, 15):
            score.play('bass', bar, 4.04, root + 7, 1.72, .068)
        pattern = (0,1,2,3,1) if bar % 2 == 0 else (1,2,3,2,0)
        for index, (tick, tone) in enumerate(zip((.02,1.02,2.01,3.015,4.0), pattern)):
            score.play('harp', bar, tick, chord[tone] + (12 if index == 3 else 0), .76,
                       (.107,.068,.084,.093,.055)[index], (-.66,-.48,.29,.61,.41)[index])
        if bar not in (3, 7, 11, 15):
            score.drum('brush', bar, 3.04, .135, -.42)
            score.drum('brush', bar, 5.02, .087, .38)
        for tick, note, length in SKY_TUNE[bar]:
            score.play('flute', bar, tick + (.015 if tick > 0 else 0), note, length,
                       .177 if tick in (0, 3) else .142, -.15)
        if bar in (3, 7, 11):
            score.play('harp', bar, 5.12, chord[-1] + 12, 1.6, .081, .65)
    return score.audio


# Volcán de Obsidiana | «El pulso de la forja» | 7/8 • E Dorian.
# Put the ground accents on 1, 4 and 6 (3+2+2); the horn is a clear upward
# call, with answering phrases in the bass rather than a constant dark drone.
VOLCANO_TUNE = [
    [(0,64,1.8), (2,67,.86), (3,69,1.72), (5,71,1.68)],
    [(0,74,2.72), (3,71,1.7), (5,69,1.74)],
    [(1,66,.85), (2,69,.85), (3,71,1.62), (5,74,1.74)],
    [(0,73,2.5), (3,69,1.6), (5,66,1.28)],
    [(0,64,1.8), (2,67,.86), (3,69,1.72), (5,71,1.68)],
    [(0,76,2.68), (3,74,1.65), (5,71,1.72)],
    [(0,67,.92), (1,69,.88), (2,71,.87), (3,74,1.6), (5,78,1.65)],
    [(0,76,2.66), (3,73,1.72), (5,69,1.65)],
    [(0,69,2.6), (3,73,1.75), (5,76,1.73)],
    [(0,78,2.73), (3,76,1.6), (5,73,1.72)],
    [(0,74,2.5), (3,71,1.71), (5,74,1.77)],
    [(0,76,4.7), (6,71,.81)],
    [(0,64,1.8), (2,67,.83), (3,69,1.68), (5,71,1.71)],
    [(0,74,2.64), (3,71,1.69), (5,69,1.73)],
    [(0,66,.9), (1,69,.85), (2,71,.83), (3,74,1.71), (5,78,1.71)],
    [(0,76,2.58), (3,73,1.72), (5,71,1.71)],
]
VOLCANO_HARMONY = [
    (40,52,55,59), (40,50,55,59), (38,54,57,62), (45,52,57,61),
    (40,52,55,59), (40,55,59,64), (43,55,59,62), (45,52,57,61),
    (45,52,57,61), (42,54,57,61), (43,55,59,62), (47,54,57,64),
    (40,52,55,59), (40,50,55,59), (38,54,57,62), (47,54,57,61),
]


def volcano():
    score = Score(meter=7, quarter_bpm=78, seed=80508)
    for bar, (root, *chord) in enumerate(VOLCANO_HARMONY):
        for index, note in enumerate(chord):
            score.play('wind', bar, -.21, note, 6.7, .042, (-.64,.52,-.30)[index])
        for tick, note, length, vol in [(0,root,1.67,.147), (2,root+12,.8,.087),
                                       (3,root,1.55,.138), (5,root+7,.83,.102),
                                       (6,root,.8,.094)]:
            if bar != 11 or tick not in (5, 6):
                score.play('bass', bar, tick, note, length, vol)
        for tick, instrument, vol, pan in [
            (0,'low',.235,-.05), (2.53,'rim',.062,.45), (3,'mid',.205,-.33),
            (4.52,'rim',.078,-.54), (5,'low',.194,.1), (6.53,'mid',.088,.54),
        ]:
            if bar != 11 or tick < 4.5:
                score.drum(instrument, bar, tick, vol, pan)
        if bar in (3, 7, 15):
            score.drum('mid', bar, 5.5, .091, -.47)
            score.drum('rim', bar, 6.24, .083, .55)
        for tick, note, length in VOLCANO_TUNE[bar]:
            score.play('horn', bar, tick, note, length, .176 if tick in (0,3,5) else .124, .12)
        if bar in (1, 4, 5, 8, 9, 12, 13):
            for tick, note in [(1.48,chord[1]+12), (4.02,chord[2]+12), (6.47,chord[0]+12)]:
                score.play('harp', bar, tick, note, .63, .064, -.60)
        if bar in (5, 9, 11, 15):
            score.play('horn', bar, 3, chord[1], 2.62, .088, -.35)
    return score.audio


def render(score, target, title):
    raw = score.astype('<f4').tobytes()
    ffmpeg = ['ffmpeg', '-nostdin', '-hide_banner', '-y']
    raw_input = ['-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i']
    with tempfile.TemporaryDirectory() as workdir:
        scratch = Path(workdir) / 'raw.f32'
        scratch.write_bytes(raw)
        analysis = subprocess.run(ffmpeg + raw_input + [str(scratch), '-af',
            'loudnorm=I=-19:TP=-3:LRA=11:print_format=json', '-f', 'null', '-'],
            check=True, capture_output=True, text=True).stderr
        values = json.loads(analysis[analysis.rfind('{'):analysis.rfind('}') + 1])
        gain = min(-19.0 - float(values['input_i']), -3.1 - float(values['input_tp']))
        subprocess.run(ffmpeg + ['-loglevel', 'error'] + raw_input + [str(scratch),
            '-af', f'volume={gain:.2f}dB', '-map_metadata', '-1', '-metadata',
            f'TITLE={title}', '-metadata', 'ALBUM=Super Diego', '-c:a', 'libvorbis',
            '-q:a', '5', '-serial_offset', '0', '-flags:a', '+bitexact',
            '-fflags', '+bitexact', str(target)], check=True)
    print(f'{target.name}: {len(score) / RATE:.3f}s, {gain:+.2f} dB gain')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, default=DEFAULT_OUTPUT)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    render(sky(), args.out / 'world_07.ogg', 'Corrientes de luz')
    render(volcano(), args.out / 'world_08.ogg', 'El pulso de la forja')


if __name__ == '__main__':
    main()
