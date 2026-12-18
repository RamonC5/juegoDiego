"""Make a phone-friendly eight-world sampler from the shipped Ogg streams."""
import argparse
from pathlib import Path
import subprocess

from check_world_music import ROOT


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    inputs = []
    filters = []
    for i in range(8):
        path = ROOT / f"game/assets/audio/music/world_{i + 1:02d}.ogg"
        inputs.extend(("-i", str(path)))
        # Brief fades only for the sampler; no effects on the game asset.
        filters.append(
            f"[{i}:a]atrim=duration=6,asetpts=PTS-STARTPTS,"
            f"afade=t=in:d=0.012,afade=t=out:st=5.84:d=0.16,apad=pad_dur=0.24[a{i}]"
        )
    filters.append("".join(f"[a{i}]" for i in range(8)) + "concat=n=8:v=0:a=1[out]")
    subprocess.run(
        ("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *inputs,
         "-filter_complex", ";".join(filters), "-map", "[out]", "-map_metadata", "-1",
         "-c:a", "libmp3lame", "-q:a", "3", "-metadata", "title=Super Diego: ocho mundos en acción",
         str(args.output)),
        check=True,
    )


if __name__ == "__main__":
    main()
