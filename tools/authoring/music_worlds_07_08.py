#!/usr/bin/env python3
"""Original action-platformer music for worlds 07 and 08.

    python tools/authoring/music_worlds_07_08.py  # NumPy, SciPy, FFmpeg/libvorbis

Twenty-four composed bars per track. Score positions are eighth notes, with
fractional ticks for syncopations; notes and reflections mix across the seam.
All sources are synthesized, with no samples or quotations.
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
    def __init__(self, bpm, seed):
        self.step = 30 / bpm
        self.size = round(24 * 8 * self.step * RATE)
        self.audio = np.zeros((self.size, 2))
        self.rng = np.random.default_rng(seed)

    def write(self, bar, tick, sample, vol, pan, echo=0.0):
        origin = round((bar * 8 + tick) * self.step * RATE)
        for delay, gain, position in [(0, 1, pan), (.085, echo, -pan * .82),
                                      (.149, echo * .42, pan * .4)]:
            if gain == 0:
                continue
            pan_angle = (position + 1) * np.pi / 4
            gains = np.array([np.cos(pan_angle), np.sin(pan_angle)]) * vol * gain
            start = (origin + round(delay * RATE)) % self.size
            length = min(len(sample), self.size - start)
            self.audio[start:start + length] += sample[:length, None] * gains
            if length < len(sample):
                self.audio[:len(sample) - length] += sample[length:, None] * gains

    def noise(self, t, low, high):
        white = self.rng.standard_normal(len(t))
        return sosfilt(butter(2, (low, high), btype='bandpass', fs=RATE, output='sos'), white)

    def play(self, instrument, bar, tick, note, duration, vol, pan=0):
        duration *= self.step
        hz = 440 * 2 ** ((note - 69) / 12)
        tail, attack, echo = {
            'fanfare': (.06, .012, .12), 'trumpet': (.065, .012, .11),
            'reply': (.055, .006, .11), 'chime': (.125, .003, .13),
            'pluck': (.075, .003, .10), 'chop': (.040, .006, .065),
            'flight_bass': (.047, .008, 0), 'forge_bass': (.04, .005, 0),
        }[instrument]
        t = np.arange(round((duration + tail) * RATE)) / RATE
        p = phase(hz, t)
        if instrument == 'fanfare':
            # Round trumpet-like melody with a quick tongued onset, muffling
            # the very top partials to preserve the in-game collectible cues.
            p -= .56 * (1 - np.exp(-t * 40))
            p += .13 * smooth(t / .145) * np.sin(phase(5.9, t))
            y = .78 * np.sin(p) + .43 * np.sin(2 * p + .34)
            y += (.17 + .13 * np.exp(-t * 11)) * np.sin(3 * p + .51)
            y += .094 * np.exp(-t * 7) * np.sin(5 * p + .92)
            y *= .77 + .26 * np.exp(-t * 5)
        elif instrument == 'trumpet':
            p -= .9 * (1 - np.exp(-t * 36))
            p += .112 * smooth(t / .18) * np.sin(phase(5.1, t))
            y = .69 * np.sin(p) + .38 * np.sin(2 * p + .2) + .26 * np.sin(3 * p + .8)
            y += .10 * np.sin(4 * p + 1.1) + .081 * np.exp(-t * 10) * np.sin(6 * p + .33)
            y *= .91 + .14 * np.exp(-t * 10)
        elif instrument == 'reply':
            y = .81 * np.sin(p) + .21 * np.sin(2 * p + .38) + .11 * np.sin(3 * p + .77)
            y *= .56 + .5 * np.exp(-t * 9)
        elif instrument == 'chime':
            y = .79 * np.sin(p) * np.exp(-t * 8) + .37 * np.sin(2.003 * p) * np.exp(-t * 13)
            y += .13 * np.sin(3.005 * p) * np.exp(-t * 21)
        elif instrument == 'pluck':
            y = .82 * np.sin(p) * np.exp(-t * 11) + .31 * np.sin(2 * p + .38) * np.exp(-t * 15)
            y += .15 * np.sin(3 * p + .75) * np.exp(-t * 18)
        elif instrument == 'chop':
            y = (.64 * np.sin(p) + .33 * np.sin(2 * p + .61) + .13 * np.sin(3 * p))
            y *= np.exp(-t * 5.3)
        else:
            y = .63 * np.sin(p) + .39 * np.sin(2 * p + .42) + .21 * np.sin(3 * p + .63)
            y += .15 * np.exp(-t * 8) * np.sin(4 * p + .43)
            if instrument == 'forge_bass':
                y += .13 * np.exp(-t * 13) * np.sin(5 * p + .77)
            y *= .73 + .33 * np.exp(-t * 11)
        y *= smooth(t / attack) * smooth((duration + tail - t) / tail)
        self.write(bar, tick, y, vol, pan, echo)

    def drum(self, instrument, bar, tick, vol, pan=0):
        if instrument in ('ride', 'hat', 'snare', 'travel'):
            length, low, high, decay = {
                'ride': (.116, 3400, 8100, 25), 'hat': (.084, 3000, 7700, 49),
                'snare': (.163, 780, 5490, 26), 'travel': (.135, 1050, 5210, 29),
            }[instrument]
            t = np.arange(round(length * RATE)) / RATE
            y = self.noise(t, low, high) * np.exp(-t * decay)
            if instrument == 'snare':
                y += .43 * np.sin(phase(180, t) + .9 * (1 - np.exp(-t * 44))) * np.exp(-t * 48)
            elif instrument == 'travel':
                y += .54 * np.sin(phase(244, t) + .6 * (1 - np.exp(-t * 34))) * np.exp(-t * 37)
            attack = .0032
            echo = .08
        else:
            hz, length, decay = {'kick': (74, .19, 19), 'low': (103, .23, 16),
                                 'mid': (149, .20, 19), 'rim': (222, .125, 31)}[instrument]
            t = np.arange(round(length * RATE)) / RATE
            p = phase(hz, t) + phase(hz * .95 / 44, 1 - np.exp(-44 * t))
            y = np.sin(p) * np.exp(-decay * t)
            y += .40 * np.sin(p * 1.61 + .2) * np.exp(-t * (decay * 2.25))
            y += .21 * self.noise(t, 880, 4560) * np.exp(-t * 57)
            attack = .004
            echo = .07 if instrument != 'kick' else 0
        y *= smooth(t / attack) * smooth((len(t) / RATE - t) / .025)
        self.write(bar, tick, y, vol, pan, echo)


# 07 «Carrera entre las nubes» (156 BPM). The offbeat opening leaps a sixth,
# then answers in a brisk triplet. B ascends through F# minor. C swaps the
# calls between trumpets and mallets before the E turnaround sends it home.
# Triplets are expressed as positions .00, .67 and 1.33 in one quarter note.
SKY_TUNE = [
    [(0,69,1.22),(1.5,73,.47),(2,78,1.16),(3.5,76,.43),(4,73,1.2),(6,71,.52),(6.67,73,.49),(7.33,76,.48)],
    [(0,78,1.26),(1.5,76,.45),(2.5,74,.56),(3.5,76,.48),(4,78,1.31),(6,74,.69),(7,71,.72)],
    [(0,69,1.26),(1.5,73,.46),(2,78,1.22),(3.5,76,.43),(4,81,1.22),(6,78,.52),(6.67,76,.49),(7.33,73,.5)],
    [(0,71,1.4),(2,76,.52),(2.67,78,.49),(3.33,80,.51),(4,83,1.22),(6,80,.72),(7,76,.74)],
    [(0,81,.68),(1,81,.61),(2,80,.65),(3,78,.66),(4,76,1.25),(6,73,.67),(7,76,.71)],
    [(0,78,1.3),(2,74,.6),(3,76,.64),(4,78,1.21),(6,83,.57),(7,81,.61)],
    [(0,78,.72),(1.5,76,.43),(2,73,1.19),(4,74,.68),(5,76,.76),(6,78,1.39)],
    [(0,76,1.21),(2,73,1.21),(4,71,.58),(5,73,.55),(6,76,.64),(7.5,78,.41)],
    [(0,81,.66),(1,80,.61),(2,78,1.34),(4,73,.64),(5,76,.65),(6,78,.64),(7,80,.63)],
    [(0,81,1.31),(2,85,.64),(3,83,.66),(4,81,1.26),(6,78,.73),(7,76,.67)],
    [(0,78,1.33),(2,76,.62),(3,78,.64),(4,83,1.24),(6,81,.63),(7,78,.66)],
    [(0,80,1.4),(2,78,.51),(2.67,80,.47),(3.33,83,.49),(4,85,1.46),(6.5,81,.62),(7.5,80,.4)],
    [(0,78,1.31),(2,81,.68),(3,83,.61),(4,85,1.3),(6,88,.71),(7,85,.66)],
    [(0,83,1.32),(2,81,.69),(3,78,.61),(4,81,1.4),(6,76,.65),(7,78,.6)],
    [(0,76,.67),(1,78,.64),(2,81,1.39),(4,83,.7),(5,81,.65),(6,78,1.36)],
    [(0,76,1.2),(2,83,1.33),(4,80,.56),(4.67,83,.5),(5.33,88,.52),(6,85,.72),(7,83,.68)],
    [(0,81,.72),(1,73,.66),(2,76,1.33),(5,81,.68),(6,83,.68),(7,85,.65)],
    [(0,86,1.34),(2,81,.7),(3,78,.61),(4,76,1.39),(6,78,.61),(7,81,.6)],
    [(0,85,1.21),(2,83,.71),(3,81,.68),(4,76,1.2),(6,78,.53),(6.67,81,.49),(7.33,83,.51)],
    [(0,88,1.4),(2,83,.66),(3,80,.65),(4,76,1.35),(6,80,.7),(7,83,.68)],
    [(0,81,.75),(1.5,76,.43),(2,85,1.16),(3.5,83,.44),(4,81,1.25),(6,78,.6),(7,76,.67)],
    [(0,78,.74),(1,81,.61),(2,86,1.32),(4,85,.65),(5,83,.63),(6,81,1.33)],
    [(0,78,1.16),(2,81,.67),(3,78,.62),(4,76,1.13),(6,74,.51),(6.67,76,.49),(7.33,78,.5)],
    [(0,80,1.3),(2,83,.63),(3,80,.65),(4,76,1.3),(6,71,.74),(7,68,.71)],
]
A, D, Bm, E, Fsm, A_Cs = (45,57,61,64),(50,57,62,66),(47,59,62,66),(40,56,59,64),(42,57,61,66),(49,57,61,64)
SKY_HARMONY = [A,D,Fsm,E, A,D,Bm,E, Fsm,A_Cs,D,E, Fsm,D,Bm,E, A,D,A,E, Fsm,D,Bm,E]


def sky():
    score = Score(bpm=156, seed=71561)
    for bar, (root, *chord) in enumerate(SKY_HARMONY):
        for tick, note, duration in SKY_TUNE[bar]:
            vol = .188 if tick in (0, 2, 4, 6) else .142
            score.play('fanfare', bar, tick, note, duration, vol, -.10)
            if bar in (0, 2, 8, 12, 16, 20, 23) and tick in (0, 2, 4):
                score.play('reply', bar, tick, note - 12, duration * .88, .053, .28)
        arp = (0,1,2,1) if bar < 8 else (2,1,0,2) if bar < 16 else (1,2,0,2)
        for i, tick in enumerate((.58,2.58,4.58,6.58)):
            score.play('chime', bar, tick, chord[arp[i]] + (12 if i != 3 else 0), .54,
                       (.100,.086,.090,.079)[i], (-.57,.57,-.46,.49)[i])
        for tick in (1.14, 3.13, 5.12, 7.12):
            for i, note in enumerate(chord):
                score.play('chop', bar, tick, note, .41, .049 if i == 1 else .043, (-.62,.28,.59)[i])
        bass = [(0,root,1.30),(1.5,root+12,.37),(2,root+7,1.12),(3.5,root,.42),
                (4,root,.73),(5,root+7,.73),(6,root+12,1.09),(7.5,root+7,.38)]
        if bar % 4 == 3:
            bass[-2:] = [(6,root+7,.92),(7,SKY_HARMONY[(bar+1) % 24][0] - 1,.68)]
        for tick, note, duration in bass:
            score.play('flight_bass', bar, tick, note, duration, .144 if tick in (0,2,4,6) else .106)
        for tick in (0, 3.5, 4):
            score.drum('kick', bar, tick, .164 if tick != 3.5 else .088)
        for tick in (2, 6):
            score.drum('travel', bar, tick, .202, -.18)
        for j in range(8):
            score.drum('ride' if j % 4 == 0 else 'hat', bar, j + (.09 if j % 2 else 0),
                       .113 if j % 2 else .081, .41 if j % 2 else -.39)
        if bar % 4 == 3:
            score.drum('travel', bar, 7.46, .151, .37)
    return score.audio


# 08 «A toda lava» (164 BPM), C# Dorian/modal. The high offbeat G# is the
# signature of the lead's first two beats. Bars 9–16 climb with clipped
# four-sixteenth-note answers; C puts the hook an octave above the bass.
FORGE_TUNE = [
    [(0,73,.56),(1,73,.5),(1.5,76,.42),(2,80,1.25),(3.5,78,.45),(4,76,.68),(5,73,.7),(6,71,.67),(7,68,.7)],
    [(0,69,.65),(1,73,.62),(2,76,1.25),(4,78,.68),(5,76,.67),(6,73,1.29),(7.5,76,.42)],
    [(0,73,.54),(1,73,.46),(1.5,76,.43),(2,80,1.25),(3.5,81,.46),(4,83,.72),(5,81,.62),(6,80,.64),(7,76,.64)],
    [(0,78,1.24),(2,76,.64),(3,78,.62),(4,80,1.23),(6,76,.66),(7,71,.7)],
    [(0,73,.56),(1,73,.46),(1.5,76,.42),(2,80,1.24),(3.5,78,.45),(4,76,.69),(5,73,.63),(6,81,.69),(7,80,.64)],
    [(0,78,.65),(1,81,.67),(2,85,1.26),(4,83,.66),(5,81,.62),(6,78,1.31)],
    [(0,76,.72),(1,78,.68),(2,80,1.25),(4,83,.74),(5,81,.66),(6,80,1.28)],
    [(0,75,.7),(1,76,.65),(2,78,.62),(3,80,.66),(4,83,1.23),(6,80,.64),(7,75,.67)],
    [(0,76,1.22),(2,80,.49),(2.5,81,.43),(3,83,.45),(3.5,81,.43),(4,80,.83),(5.5,76,.45),(6,78,1.25)],
    [(0,78,1.24),(2,81,.46),(2.5,83,.44),(3,85,.44),(3.5,83,.46),(4,81,.79),(5.5,76,.43),(6,78,1.2)],
    [(0,80,1.24),(2,83,.45),(2.5,85,.45),(3,88,.42),(3.5,85,.44),(4,83,.78),(5.5,80,.44),(6,81,1.25)],
    [(0,83,1.24),(2,87,.43),(2.5,88,.44),(3,90,.44),(3.5,88,.45),(4,87,.82),(5.5,83,.45),(6,80,1.25)],
    [(0,85,.68),(1,85,.57),(2,83,.54),(2.5,81,.45),(3,80,.68),(4,78,.74),(5,80,.74),(6,81,1.19)],
    [(0,83,.78),(1.5,78,.42),(2,81,1.20),(4,85,.67),(5,83,.64),(6,81,1.27)],
    [(0,80,.72),(1.5,76,.43),(2,78,1.18),(4,81,.65),(5,80,.66),(6,78,.7),(7,76,.64)],
    [(0,75,.65),(1,76,.65),(2,78,.65),(3,80,.65),(4,83,.68),(5,87,.64),(6,88,.63),(7,90,.67)],
    [(0,85,.56),(1,85,.48),(1.5,88,.42),(2,92,1.23),(3.5,90,.45),(4,88,.67),(5,85,.68),(6,83,.67),(7,80,.69)],
    [(0,81,.67),(1,85,.64),(2,88,1.25),(4,90,.67),(5,88,.63),(6,85,1.29),(7.5,88,.42)],
    [(0,85,.57),(1,85,.49),(1.5,88,.42),(2,92,1.23),(3.5,93,.43),(4,95,.7),(5,93,.62),(6,92,.68),(7,88,.64)],
    [(0,90,1.21),(2,88,.64),(3,90,.63),(4,92,1.23),(6,88,.65),(7,83,.67)],
    [(0,85,1.21),(2,81,.68),(3,83,.65),(4,85,1.22),(6,88,.64),(7,85,.68)],
    [(0,83,.64),(1,85,.65),(2,90,1.32),(4,88,.68),(5,85,.65),(6,83,.65),(7,81,.64)],
    [(0,80,.64),(1,81,.63),(2,83,1.26),(4,81,.57),(4.5,80,.44),(5,78,.7),(6,76,.69),(7,73,.67)],
    [(0,75,.67),(1,78,.62),(2,80,1.22),(4,83,.65),(5,80,.65),(6,78,.64),(7,71,.65)],
]
Csm, A, E, B, Fs, Cs_E = (49,61,64,68),(45,57,61,64),(40,56,59,64),(47,59,63,66),(42,58,61,66),(52,56,61,64)
FORGE_HARMONY = [Csm,A,Csm,B,Csm,Fs,A,B, Cs_E,Fs,A,B, Csm,Fs,A,B, Csm,A,Csm,B, Csm,Fs,A,B]


def volcano():
    score = Score(bpm=164, seed=81642)
    for bar, (root, *chord) in enumerate(FORGE_HARMONY):
        for tick, note, duration in FORGE_TUNE[bar]:
            vol = .184 if tick in (0, 2, 4, 6) else .147
            # Highest melody phrase is double-colored but never brittle.
            score.play('trumpet', bar, tick, note, duration, vol * (.80 if note >= 90 else 1), .13)
            if (tick in (0, 2, 4) and bar in (0,2,3,7,9,11,15,16,18,19,23)) or note >= 90:
                score.play('reply', bar, tick, note - 12, duration * .90,
                           .061 if note < 90 else .044, -.30)
        riff = [(0,root,.63),(1,root,.34),(1.5,root+7,.35),(2,root+12,.60),
                (3,root,.34),(3.5,root+12,.38),(4,root,.58),(5,root+7,.37),
                (5.5,root,.33),(6,root+12,.62),(7,root+7,.33),(7.5,root,.35)]
        if bar % 4 == 3:
            riff[-3:] = [(6,root+7,.54),(7,FORGE_HARMONY[(bar+1)%24][0] - 2,.37),
                         (7.5,FORGE_HARMONY[(bar+1)%24][0] - 1,.34)]
        for tick, note, duration in riff:
            score.play('forge_bass', bar, tick, note, duration, .152 if tick in (0,2,4,6) else .106)
        for tick in (1.5, 3.5, 5.5, 7.5):
            for i, note in enumerate(chord):
                score.play('chop', bar, tick, note, .34, (.055,.062,.047)[i], (-.60,-.20,.52)[i])
        for tick, tone in zip((.5,2.5,4.5,6.5),(0,1,0,2) if bar < 8 else (0,2,1,2)):
            score.play('pluck', bar, tick, chord[tone] + (12 if tone != 0 else 0), .42, .067,
                       -.60 if tone != 2 else .58)
        for tick, instrument, vol, pan in [
            (0,'kick',.207,0), (1.5,'low',.171,-.23), (2,'snare',.230,.06),
            (3.5,'mid',.160,.33), (4,'kick',.199,0), (5,'low',.159,-.24),
            (6,'snare',.237,.06), (6.5,'mid',.139,.34), (7.5,'rim',.137,.45),
        ]:
            score.drum(instrument, bar, tick, vol, pan)
        for tick in (0, .5, 1, 2, 2.5, 3, 4, 4.5, 5, 6, 6.5, 7):
            score.drum('ride' if tick in (0,4) else 'hat', bar, tick,
                       .115 if tick in (1,3,5,7) else .068, .43 if tick % 2 else -.41)
        if bar % 4 == 3:
            score.drum('low', bar, 7, .163, -.31)
            score.drum('mid', bar, 7.75, .100, .27)
    return score.audio


def render(score, target, title):
    # Vorbis decoders may disagree on a few boundary samples; taper 7 ms
    # over the already continuous seam so either edge stays quiet.
    taper_size = round(.007 * RATE)
    taper = smooth(np.arange(taper_size) / (taper_size - 1))[:, None]
    score[:taper_size] *= taper
    score[-taper_size:] *= taper[::-1]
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
    render(sky(), args.out / 'world_07.ogg', 'Carrera entre las nubes')
    render(volcano(), args.out / 'world_08.ogg', 'A toda lava')


if __name__ == '__main__':
    main()
