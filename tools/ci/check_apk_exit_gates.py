"""Verify the approved gate profiles and packaged raster imports in the actual Android ZIP."""
from pathlib import Path
from zipfile import ZipFile
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "game/assets/textures/remaster/exit_gates"

def main():
    profiles = sorted(ART.glob("world_??/world_??_level_??.tres"))
    rasters = sorted(p for p in ART.rglob("*") if p.suffix.lower() in {".png", ".webp"})
    ids = {f"world_{w:02}_level_{n:02}" for w in range(1, 9) for n in range(1, 4)}
    assert {p.stem for p in profiles} == ids and len(profiles) == 24, profiles
    assert rasters, "Gate raster components absent from source"
    references = {
        ROOT / path for profile in profiles
        for path in re.findall(r'res://(game/assets/[^"\s]+?\.(?:png|webp))', profile.read_text(encoding="utf-8"))
    }
    assert len(references) >= 24 and all(p.is_file() for p in references), references
    referenced_rasters = sorted(set(rasters) | references)
    with ZipFile(sys.argv[1]) as apk:
        names = set(apk.namelist())
        for profile in profiles + sorted((ART / "shared").glob("*.tres")):
            name = f"assets/{profile.relative_to(ROOT).as_posix()}"
            if name in names:
                assert apk.getinfo(name).file_size > 32, name
            else:
                remap = name + ".remap"
                assert remap in names, name
                descriptor = apk.read(remap).decode()
                targets = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', descriptor)
                assert targets and all(f"assets/{target}" in names for target in targets), (profile, targets)
        for sprite in referenced_rasters:
            remap = f"assets/{sprite.relative_to(ROOT).as_posix()}.import"
            assert remap in names, remap
            descriptor = apk.read(remap).decode()
            destinations = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', descriptor)
            assert destinations and all(
                f"assets/{dest}" in names and apk.getinfo(f"assets/{dest}").file_size > 32
                for dest in destinations
            ), (sprite, destinations)
        assert not any(name.startswith("assets/art/mechanisms/exit_gates/") for name in names)
        assert not any("exit_gates/" in name and name.endswith(".glb") for name in names)
        for shader in sorted((ROOT / "game/features/levels/keys").glob("exit_gate_*.gdshader")):
            path = "assets/" + shader.relative_to(ROOT).as_posix()
            if path in names:
                assert apk.getinfo(path).file_size > 32, path
            else:
                remap = path + ".remap"
                assert remap in names, path
                targets = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', apk.read(remap).decode())
                assert targets and all(f"assets/{target}" in names for target in targets), (path, targets)
        for script in ("exit_gate_art.gd", "exit_gate_art_profile.gd", "exit_gate_camera.gd", "key_exit_door.gd"):
            path = "assets/game/features/levels/keys/" + script
            if path + ".remap" in names:
                descriptor = apk.read(path + ".remap").decode()
                targets = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', descriptor)
                assert targets and all(f"assets/{target}" in names and apk.getinfo(f"assets/{target}").file_size > 32 for target in targets), (path, targets)
            else:
                direct = path if path in names else path[:-2]+"gdc"
                assert direct in names and apk.getinfo(direct).file_size > 32, path
    print(f"PORTONES EN APK: {len(ids)} fases, {len(profiles)} recursos de perfil, {len(referenced_rasters)} componentes raster; autoría y GLB excluidos.")

if __name__ == "__main__":
    main()
