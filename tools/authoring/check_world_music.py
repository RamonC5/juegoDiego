"""Check the eight Ogg loops and the 32 level/arena music references."""
from array import array
from hashlib import sha256
import json
from math import log10
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def ff(*args):
    return subprocess.check_output(args, stderr=subprocess.STDOUT)


def verify():
    hashes = set()
    for number in range(1, 9):
        world = f"world_{number:02d}"
        path = ROOT / f"game/assets/audio/music/{world}.ogg"
        metas = json.loads(ff("ffprobe", "-v", "error", "-select_streams", "a:0", "-show_streams", "-of", "json", str(path)))
        audio, = metas["streams"]
        seconds = float(audio["duration"])
        assert audio["codec_name"] == "vorbis" and audio["sample_rate"] == "44100" and audio["channels"] == 2, world
        assert 32 <= seconds <= 58, (world, seconds)
        tag = audio.get("tags", {})
        assert any(k.upper() == "TITLE" and v.strip() for k, v in tag.items()), (world, "missing title")
        assert "loop=true" in path.with_suffix(".ogg.import").read_text(), (world, "Ogg loop off")
        digest = sha256(path.read_bytes()).hexdigest()
        assert digest not in hashes, (world, "duplicate track")
        hashes.add(digest)

        measure = ff("ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true", "-f", "null", "-").decode()
        summary = measure.rsplit("Summary:", 1)[1]
        lufs = float(re.search(r"\bI:\s*(-?[\d.]+)\s+LUFS", summary)[1])
        peak = float(re.search(r"\bPeak:\s*(-?[\d.]+)\s+dBFS", summary)[1])
        assert -21.0 <= lufs <= -16.5 and peak <= -1.5, (world, lufs, peak)

        # Verify the boundary after Vorbis decoding, not just the input WAV.
        pcm = array("f")
        pcm.frombytes(subprocess.check_output(
            ("ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-"),
            stderr=subprocess.PIPE,
        ))
        if sys.byteorder != "little":
            pcm.byteswap()
        seam = max(abs(pcm[0] - pcm[-2]), abs(pcm[1] - pcm[-1]))
        assert seam <= 0.055, (world, "abrupt loop boundary", seam)
        # Many phones effectively collapse this mix to mono. Keep the hooks
        # and bass audible rather than relying on out-of-phase stereo width.
        stereo_power = sum(sample * sample for sample in pcm) / len(pcm)
        mono = array("f", ((l + r) * 0.5 for l, r in zip(pcm[::2], pcm[1::2])))
        mono_power = sum(sample * sample for sample in mono) / len(mono)
        mono_loss = 10 * log10(max(mono_power, 1e-12) / stereo_power)
        opening = mono[:22050]
        opening_db = 10 * log10(max(sum(sample * sample for sample in opening) / len(opening), 1e-12))
        assert mono_loss >= -3.0, (world, "stereo cancellation", mono_loss)
        assert opening_db >= -28.0, (world, "quiet opening", opening_db)
        for level in ("level_01", "level_02", "level_03", "boss"):
            definition = (ROOT / f"game/data/worlds/{world}/{level}.tres").read_text()
            paths = re.findall(r'path="res://game/assets/audio/music/([^"]+)"', definition)
            assert paths == [path.name], (world, level, paths)
        print(f"{world}: {seconds:.2f} s, {lufs:.1f} LUFS, {peak:.1f} dBTP, unión {seam:.4f} FS, mono {mono_loss:+.1f} dB")

    print("MÚSICA DE CAMPAÑA: ocho bucles originales y 32 destinos")


if __name__ == "__main__":
    verify()
