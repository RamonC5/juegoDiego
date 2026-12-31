#!/usr/bin/env python3
"""Regenera solo los tres vocativos de Diego; herramienta de autoría, sin red.

Dependencias: piper-tts==1.3.0, onnxruntime, numpy y FFmpeg con libvorbis.
El modelo y los paquetes son de autoría y NO se exportan con el juego.
Requiere el historial Git con las tomas originales. Véase VOZ.md.
"""
import argparse
import hashlib
import json
import re
from pathlib import Path
import subprocess

import numpy as np
import onnxruntime as rt
from piper import PiperVoice, SynthesisConfig
from piper.config import PiperConfig

ROOT = Path(__file__).resolve().parents[3]
OLD = "7254dd3855f9c8976db9c4207cb3747741b0ae5e"
S = 22050
SRC = "game/assets/audio/story"
MODEL = "234dc4cf0fdb53ccb76b9b2c4d7ef1330364762674c1b78c1b62d8608c528a54"
CFG = "c3d92a576c2fb5ac5120c9feeb6dd09e6577a564e20c75b91981ee1ceb441a90"
# Empalme en el silencio DESPUÉS del vocativo original; el resto conserva la interpretación.
LINES = {
    "diego_inicio": ("Tuti, ¿por qué encendemos los faroles?", 0.500),
    "diego_puente": ("¡Tuti, desde aquí se ve el último!", 0.540),
    "diego_rescate": ("¡Tuti! ¡Voy a sacarte de ahí!", 0.421),
}


def ff(args, raw):
    return subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", *args],
        input=raw, stdout=subprocess.PIPE, check=True,
    ).stdout


def name_only(x, whole_sentence):
    """Recorta dentro de la pausa natural tras 'Tuti', nunca a mitad de una sílaba."""
    # Dos frases en el rescate: Piper devuelve el primer vocativo como chunk independiente.
    if whole_sentence:
        return x
    # En las dos tomas compuestas Tuti termina en una coma.
    block = round(.005 * S)
    levels = np.max(np.abs(x[:len(x)//block*block].reshape(-1, block)), axis=1)
    quiet = levels < .0135
    starts = np.where(np.convolve(quiet.astype(int), np.ones(10, int), 'valid') == 10)[0]
    starts = [i for i in starts if .20 < i * block / S < .68]
    if not starts:
        raise ValueError("No hay pausa fiable tras Tuti; comprobar la toma antes de publicarla.")
    return x[:(starts[0]+3)*block]


def level(x):
    width = round(.025 * S)
    frames = x[:len(x)//width*width].reshape(-1, width)
    return float(np.quantile(np.sqrt(np.mean(frames**2, axis=1)), .78))


def loudness(samples):
    proc = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(S), "-ac", "1",
         "-i", "pipe:0", "-af", "ebur128", "-f", "null", "-"],
        input=samples.astype("<f4").tobytes(), stderr=subprocess.PIPE, check=True,
    )
    return float(re.findall(rb"^\s*I:\s*(-?[0-9.]+) LUFS", proc.stderr, re.MULTILINE)[-1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", type=Path, required=True)
    parser.add_argument("--config", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    for path, digest in [(args.model, MODEL), (args.config, CFG)]:
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            parser.error(f"Fuente no reconocida: {path}")
    args.out.mkdir(exist_ok=True, parents=True)
    rt.set_seed(4431)
    opts = rt.SessionOptions()
    opts.intra_op_num_threads = 2
    opts.inter_op_num_threads = 1
    voice = PiperVoice(
        config=PiperConfig.from_dict(json.loads(args.config.read_text())),
        session=rt.InferenceSession(str(args.model), sess_options=opts, providers=["CPUExecutionProvider"]),
    )
    for name, (line, cut) in LINES.items():
        raw = subprocess.check_output(["git", "show", f"{OLD}:{SRC}/{name}.ogg"], cwd=ROOT)
        old = np.frombuffer(ff(["-i", "pipe:0", "-ar", str(S), "-ac", "1", "-f", "f32le", "pipe:1"], raw), "<f4")
        spoken = list(voice.synthesize(line, SynthesisConfig(speaker_id=0)))
        prefix = name_only(spoken[0].audio_float_array, len(spoken) > 1)
        # El registro de Diego es más alto que la voz masculina neutra (aprox. 1.15x).
        shifted = ff(["-f", "f32le", "-ar", str(S), "-ac", "1", "-i", "pipe:0",
                      "-af", f"asetrate={round(S*1.15)},aresample={S}", "-f", "f32le", "pipe:1"], prefix.astype("<f4").tobytes())
        prefix = np.frombuffer(shifted, "<f4").copy()
        n = round(S*cut)
        if len(prefix) > n:
            # Sólo puede reducirse silencio final, no el sonido.
            tail = prefix[n-100:]
            if np.max(np.abs(tail)) > .015:
                raise ValueError(f"{name}: vocativo demasiado largo; revisar.")
            prefix = prefix[:n]
        # Igualar el registro de mezcla de la toma vecina; preservar la forma y el gesto.
        prefix *= min(level(old[:n])/level(prefix), .80 / np.max(np.abs(prefix)))
        # No dejar que el ataque de la T produzca un pico brusco al entrar el diálogo.
        a = np.abs(prefix)
        mask = a > .49
        prefix[mask] = np.sign(prefix[mask]) * (.49 + .15*np.tanh((a[mask]-.49)/.15))
        ramp = round(.005*S)
        prefix[:ramp] *= np.linspace(0, 1, ramp)
        prefix[-ramp:] *= np.linspace(1, 0, ramp)
        out = old.copy()
        out[:n] = 0
        out[:len(prefix)] = prefix
        out[n:n+ramp] *= np.linspace(0, 1, ramp)
        # Igualar por voz completa (no por pico) sin alterar la duración ni disparar el compresor del móvil.
        out *= 10 ** ((loudness(old) - loudness(out)) / 20)
        assert len(out) == len(old)
        ff(["-y", "-f", "f32le", "-ar", str(S), "-ac", "1", "-i", "pipe:0",
            "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "5",
            str(args.out/f"{name}.ogg")], out.astype("<f4").tobytes())
        print(f"{name}: {line} · toma original a partir de {cut:.3f}s · {len(out)} muestras")


if __name__ == "__main__":
    main()
