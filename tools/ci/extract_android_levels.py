"""Extract and distinguish the actual compiled Godot level resources in a ZIP/APK."""
import argparse
import json
import re
from hashlib import md5
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

IMPORTED_ASSETS = (
    "game/assets/textures/characters/nudor/poses_v001.png",
    "game/assets/textures/characters/corazan/parts_v001.png",
    "game/assets/audio/sfx/corazan_bell_v001.wav",
    "game/assets/textures/environments/campaign/biome_terrain_v001.webp",
)
IMPORTED_ASSETS += tuple(f"game/assets/audio/music/world_{w:02}.ogg" for w in range(1, 9))
GUARDIANS = ("escaral", "ventisquin", "amatista", "manglon", "alisol", "calderon")
IMPORTED_ASSETS += tuple(f"game/assets/textures/characters/{name}/parts_v001.png" for name in GUARDIANS)
# La revisión de guardianes usa sus cuatro poses aprobadas durante todo el combate.
IMPORTED_ASSETS += tuple(f"game/assets/textures/characters/{name}/acting_v002.png" for name in ("nudor", "corazan", *GUARDIANS))
NORMAL_ENEMIES = ("terron", "moflete", "goteron", "noctilo", "vainete", "plumin", "remiendo")
IMPORTED_ASSETS += tuple(f"game/assets/textures/characters/{name}/idle_v001.png" for name in NORMAL_ENEMIES)

# Revisiones publicadas: comprobar que el APK trae su arte real, no solo el anterior.
REPAINTED = (
    'arcilon', 'avellanin', 'balumba', 'bananeco', 'brincamar',
    'briznon', 'carbonujo', 'cascarisco', 'cenizal', 'chispero',
    'cometin', 'copalud', 'dunizco', 'erifaro', 'esquirlin',
    'estalino', 'forjillo', 'geodin', 'giravela', 'lenguin',
    'lodolapo', 'magmalandra', 'nenuflig', 'nubalto', 'obsidionte',
    'paracaidita', 'patifilo', 'pilastron', 'pinzamarea', 'pinzote',
    'prismaleta', 'pulsarra', 'raizanco', 'rayaleta', 'resonajo',
    'solrueda', 'tablizo', 'tintapop', 'trompaviento', 'trompiz',
    'turbiona', 'velaluz', 'venton',
)
IMPORTED_ASSETS += tuple(f"game/assets/textures/characters/{name}/idle_v002.webp" for name in REPAINTED)
IMPORTED_ASSETS += (
    "game/assets/textures/environments/campaign/coleccionables_v001.webp",
    "game/assets/textures/environments/campaign/markers/faroles_v002.webp",
    "game/assets/textures/environments/campaign/markers/totems_v002.webp",
    "game/assets/textures/environments/campaign/mechanism_material_v001.webp",
    "game/assets/textures/environments/costa_de_coral/abismo_v002.webp",
    "game/assets/textures/environments/costa_de_coral/estratos_v002.webp",
    "game/assets/textures/environments/costa_de_coral/penasco_v002.webp",
    "game/assets/textures/environments/costa_de_coral/repisa_v002.webp",
    "game/assets/textures/environments/costa_de_coral/ancla_v002.webp",
    "game/assets/textures/environments/costa_de_coral/red_v002.webp",
    "game/assets/textures/environments/costa_de_coral/esclusa_v002.webp",
    "game/assets/textures/environments/costa_de_coral/columna_v002.webp",
    "game/assets/textures/environments/costa_de_coral/campana_v002.webp",
    "game/assets/textures/environments/costa_de_coral/concha_v002.webp",
    "game/assets/textures/environments/costa_de_coral/barca_v002.webp",
    "game/assets/textures/environments/islas_del_cielo/sea_of_clouds_storm_v001.webp",
    "game/assets/textures/mechanisms/solar_lens.png",
    "game/assets/textures/mechanisms/sun_relief.webp",
    "game/assets/textures/remaster/mural.webp",
    "game/assets/textures/remaster/world5.webp",
    "game/assets/textures/entrance/adventure_scenes_v001.png",
    "game/assets/textures/entrance/tuti_title_v002.png",
    "game/assets/textures/entrance/settings_icon.svg",
    "game/assets/textures/characters/forest_rider/idle_v001.png",
    "game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp",
)

# Producción original V3: verificar el arte efectivo, no solo sus recursos históricos.
IMPORTED_ASSETS += (
    "game/assets/textures/entrance/farol_v3/valle.webp",
    "game/assets/textures/entrance/farol_v3/colina.webp",
    "game/assets/textures/entrance/farol_v3/recuerdo_tuti.webp",
    "game/assets/textures/entrance/farol_v3/diego.webp",
    "game/assets/textures/entrance/farol_v3/ramon.webp",
    "game/assets/textures/entrance/farol_v3/bruma.webp",
    "game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_motion_v003.webp",
    "game/assets/textures/environments/costa_de_coral/refugios_v003.webp",
    "game/assets/textures/environments/cumbres_de_hielo/estratos_glaciares_v003.webp",
    "game/assets/textures/environments/islas_del_cielo/manga_textil_v003.webp",
    "game/assets/textures/environments/islas_del_cielo/pasarela_observatorio_v003.webp",
    "game/assets/textures/environments/pantano_de_raices/mechanisms/mangrove_floatwood_v003.webp",
    "game/assets/textures/environments/ruinas_del_sol/arena_grano_v002.webp",
    "game/assets/textures/environments/ruinas_del_sol/boveda_del_observatorio_v001.webp",
    "game/assets/textures/environments/ruinas_del_sol/cisterna_erosionada_v001.webp",
    "game/assets/textures/environments/ruinas_del_sol/claustro_heliaco_v001.webp",
    "game/assets/textures/environments/volcan_de_obsidiana/colada_v003.webp",
    "game/assets/textures/environments/volcan_de_obsidiana/escoria_v003.webp",
    "game/assets/textures/remaster/cristal_v3/taller_resonancia.webp",
)

# Cargados por ruta en ejecución, no solo por dependencia directa de una escena.
BIOME_SCRIPTS = tuple(
    f"game/features/levels/biomes/{name}.gd"
    for name in ("sun_ruins", "ice_peaks", "crystal_caves", "root_swamp", "sky_islands", "obsidian_volcano")
) + (
    # V4: el controlador común es obligatorio incluso para los guardianes:
    # main.gd lo invoca antes de inicializar música, cámara y controles.
    "game/features/levels/campaign_extension.gd",
    *tuple(f"game/features/levels/biomes/{name}_expansion_v4.gd" for name in (
        "forest", "coral", "solar", "ice", "crystal", "swamp", "sky", "volcan"
    )),
    "game/ui/menus/settings_screen.gd",
    "game/ui/menus/title_cover_b.gd",
    "game/ui/menus/title_cover_farol.gd",
    "game/ui/menus/title_layer_fade.gdshader",
    "game/ui/menus/superhero_title.gd",
    "game/features/levels/coral/coral_water.gd",
    "game/features/levels/coral/coral_surface_layout.gd",
    "game/features/levels/coral/coral_surface_dynamics.gd",
    "game/features/levels/coral/coral_foundation_mask.gdshader",
    "game/features/levels/coral/coral_surface_transport.gd",
    "game/features/levels/coral/coral_relief_layout.gd",
    "game/features/levels/coral/coral_wreck.gd",
    "game/features/enemies/fauna/coral_v9_fauna_sites.gd",
    "game/features/bosses/corazan_pool.gd",
    "game/features/bosses/corazan_pump_art.gd",
    "game/features/bosses/corazan_ammo.gd",
    "game/features/bosses/guardian_actor.gd",
    "game/features/bosses/guardian_atlas_rig.gd",
    "game/features/bosses/guardian_touch_readability.gd",
    "game/features/bosses/early_guardian_ground.gd",
    "game/features/bosses/late_boss_terrain.gd",
    "game/features/bosses/calderon_arena.gd",
    "game/features/bosses/calderon_tuti_hoist.gd",
    "game/features/levels/biomes/crystal_craft_art_v3.gd",
    "game/features/levels/biomes/forest_canopy_paint_v3.gd",
    "game/features/levels/biomes/sky_observatory_ramp.gd",
    "game/features/levels/biomes/sky_woven_windsock.gd",
    "game/features/levels/biomes/solar_gallery_illustration.gd",
    "game/features/levels/coral/coral_shelter_art.gd",
    "game/features/levels/biomes/sky_atmosphere.gdshader",
    "game/features/levels/biomes/sky_camera_preview.gd",
    "game/features/levels/biomes/sky_flight_course.gd",
    "game/features/levels/biomes/sky_flight_stage.gd",
    "game/features/levels/biomes/sky_sail_relay.gd",
    "game/features/levels/biomes/sky_stone_finish.gd",
    "game/features/enemies/fauna/sky_enemy.gd",
    "game/features/enemies/fauna/sky_fauna_plan.gd",
    "game/features/levels/biomes/swamp_tide_crossing.gd",
    "game/features/levels/biomes/swamp_journey_stage.gd",
    "game/features/levels/biomes/swamp_camera_preview.gd",
    "game/features/levels/biomes/swamp_water_art.gd",
    "game/features/levels/biomes/swamp_ground_finish.gd",
    "game/features/levels/biomes/swamp_panorama.gdshader",
    "game/features/levels/biomes/swamp_scenery.gdshader",
    "game/features/enemies/fauna/swamp_enemy.gd",
    "game/features/enemies/fauna/swamp_fauna_plan.gd",
    "game/boot/campaign/world_06/swamp_level.gd",
    "game/features/levels/biomes/solar_optics.gd",
    "game/features/levels/biomes/solar_optical_room.gd",
    "game/features/levels/biomes/solar_ruins_art.gd",
    "game/features/levels/biomes/solar_pyramid.gd",
    "game/features/levels/biomes/solar_pyramid_stage.gd",
    "game/features/enemies/fauna/ruins_enemy.gd",
    "game/features/enemies/fauna/ruins_fauna_plan.gd",
    "game/boot/campaign/world_03/solar_pyramid_level.gd",
    "game/boot/campaign/world_05/crystal_level.gd",
    "game/features/levels/biomes/crystal_bridge.gd",
    "game/features/levels/biomes/crystal_echo_fork.gd",
    "game/features/levels/biomes/crystal_gate.gd",
    "game/features/levels/biomes/crystal_gate_station.gd",
    "game/features/levels/biomes/crystal_resonance_art.gd",
    "game/features/levels/biomes/crystal_route_art.gd",
    "game/features/levels/biomes/crystal_route_stage.gd",
    "game/features/levels/biomes/crystal_route_variation.gd",
    "game/features/levels/biomes/crystal_camera_preview.gd",
    "game/features/enemies/fauna/crystal_enemy.gd",
    "game/features/enemies/fauna/crystal_fauna_plan.gd",
)

LEVELS = {
    "level_01": "world_01/level_01",
    "level_02": "world_01/level_02",
    "level_03": "world_01/level_03",
    "boss": "world_01/boss",
    "coral-level_01": "world_02/level_01",
    "coral-level_02": "world_02/level_02",
    "coral-level_03": "world_02/level_03",
    "coral-boss": "world_02/boss",
}

LEVELS.update({
    f"campaign-{world:02}-{number:02}": f"world_{world:02}/level_{number:02}"
    for world in range(3, 9)
    for number in range(1, 4)
})

LEVELS.update({f"campaign-{world:02}-boss": f"world_{world:02}/boss" for world in range(3, 9)})


def extract_levels(archive: Path, output: Path) -> None:
    with ZipFile(archive) as package:
        entries = package.infolist()
        names = {entry.filename for entry in entries}
        for source in IMPORTED_ASSETS:
            manifests = [name for name in (source + ".import", "assets/" + source + ".import") if name in names]
            if len(manifests) != 1:
                raise ValueError(f"{source}: expected one imported asset manifest")
            prefix = "assets/" if manifests[0].startswith("assets/") else ""
            metadata = package.read(manifests[0]).decode("utf-8")
            paths = re.findall(r'^path(?:\.\w+)?="res://([^"]+)"$', metadata, re.MULTILINE)
            if not paths or any(prefix + item not in names for item in paths):
                raise ValueError(f"{source}: compiled asset was not found in the package")
        for source in BIOME_SCRIPTS:
            if source in names or "assets/" + source in names:
                continue
            manifests = [name for name in (source + ".remap", "assets/" + source + ".remap") if name in names]
            if len(manifests) != 1:
                raise ValueError(f"{source}: dynamic biome script absent from package")
            prefix = "assets/" if manifests[0].startswith("assets/") else ""
            metadata = package.read(manifests[0]).decode("utf-8")
            target = re.search(r'^path="res://([^"]+)"$', metadata, re.MULTILINE)
            if not target or prefix + target[1] not in names:
                raise ValueError(f"{source}: compiled script remap is broken")
        for world, guardian in enumerate(GUARDIANS, 3):
            directory = f"game/data/worlds/world_{world:02}"
            for suffix in ("boss.json", "secret_01.json", "secret_02.json", "secret_03.json"):
                source = f"{directory}/{suffix}"
                candidates = [name for name in (source, "assets/" + source) if name in names]
                if len(candidates) != 1:
                    raise ValueError(f"{source}: gameplay configuration absent from package")
                config = json.loads(package.read(candidates[0]))
                if suffix == "boss.json":
                    if guardian not in config.get("art", "") or len(config.get("attacks", [])) != 2:
                        raise ValueError(f"{source}: incorrect guardian configuration")
                elif not isinstance(config.get("x"), (int, float)) or not config.get("mode"):
                    raise ValueError(f"{source}: incomplete secret configuration")
        selected = {}
        for label, relative_path in LEVELS.items():
            path = f"res://game/data/worlds/{relative_path}.tres"
            # Godot converts text resources to binary with the full res:// path hash.
            digest = md5(path.encode("utf-8"), usedforsecurity=False).hexdigest()
            filename = f"export-{digest}-{PurePosixPath(relative_path).name}.res"
            matches = [entry for entry in entries if PurePosixPath(entry.filename).name == filename]
            if len(matches) != 1:
                raise ValueError(f"{path}: expected one {filename}, found {len(matches)}")
            selected[label] = matches[0]
        output.mkdir(parents=True, exist_ok=True)
        for label, entry in selected.items():
            (output / f"apk-{label}.res").write_bytes(package.read(entry))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    extract_levels(args.archive, args.output)
