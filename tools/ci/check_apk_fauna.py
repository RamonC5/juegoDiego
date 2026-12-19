"""Check the actual new fauna resources in the Android ZIP, not the editor cache."""
import re
import sys
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
AUTHORING = ROOT / "game/features/enemies/fauna"


def main():
    profiles = sorted(AUTHORING.glob("fauna_??_??.gd"))
    assert len(profiles) == 4, profiles
    source = "\n".join(profile.read_text(encoding="utf-8") for profile in profiles)
    sprites = set(re.findall(r'res://(game/assets/textures/characters/[^/"]+/idle_v[0-9]{3}\.(?:png|webp))', source))
    assert len(sprites) == 40, sorted(sprites)
    with ZipFile(sys.argv[1]) as apk:
        names = set(apk.namelist())
        for sprite in sorted(sprites):
            remap = f"assets/{sprite}.import"
            assert remap in names, f"Falta el arte de fauna en el APK: {sprite}"
            descriptor = apk.read(remap).decode()
            destinations = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', descriptor)
            assert destinations and all(f"assets/{dest}" in names and apk.getinfo(f"assets/{dest}").file_size > 32
                                        for dest in destinations), (sprite, destinations)
        for profile in profiles:
            gd = f"assets/{profile.relative_to(ROOT).as_posix()}"
            assert gd in names or gd + ".remap" in names or gd[:-2] + "gdc" in names, gd
    print("FAUNA EN APK: 40 importaciones raster y cuatro repertorios empaquetados.")


if __name__ == "__main__":
    main()
