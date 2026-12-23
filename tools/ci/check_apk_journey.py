"""Verify actual embedded journey profiles and imported raster resources."""
import json
import re
import sys
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]

def main():
    profiles = sorted((ROOT / "game/data/worlds").glob("world_*/journey_progress_*.json"))
    assets = sorted((ROOT / "game/assets/textures/remaster/journey").glob("*.webp"))
    assert len(profiles) == 24, profiles
    assert len(assets) == 34, assets
    with ZipFile(sys.argv[1]) as apk:
        names = set(apk.namelist())
        for profile in profiles:
            entry = "assets/" + profile.relative_to(ROOT).as_posix()
            assert entry in names and apk.read(entry) == profile.read_bytes(), entry
            assert json.loads(apk.read(entry))["level_id"].startswith("world_")
        for asset in assets:
            entry = "assets/" + asset.relative_to(ROOT).as_posix() + ".import"
            assert entry in names, entry
            destinations = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', apk.read(entry).decode())
            assert destinations and all("assets/" + x in names and apk.getinfo("assets/"+x).file_size > 32 for x in destinations), entry
        for path in ["game/features/levels/journey_progress_model.gd","game/features/levels/journey/journey_corridor.gd",
                     "game/ui/hud/journey_progress_hud.gd","game/ui/hud/journey_phase_plate.gd"]:
            gd = "assets/" + path
            assert gd in names or gd + ".remap" in names or gd[:-2] + "gdc" in names, gd
    print("AVANCE EN APK: 24 perfiles exactos, 34 recursos raster importados, cuatro scripts.")

if __name__ == "__main__":
    main()
