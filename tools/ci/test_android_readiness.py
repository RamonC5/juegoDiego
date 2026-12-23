"""Regresión del falso fallo Android por mantener el recuento del bosque largo."""

import re
import unittest
import xml.etree.ElementTree as ET
from unittest.mock import patch

from test_android_apk import (EXPECTED_ENEMIES, FOREST_LEVEL,
                              enemy_count_from_level, forest_art_ready, platform_stand_ready,
                              exercise_platform_posture, visible_pad, ClassicGestures,
                              play_prologue_from_map, PROLOGUE_READY, MAP_READY, PROLOGUE_TILE, PROLOGUE_VOICE)
from test_android_apk import verify_installed_identity, exercise_updated_biome_from_map, await_screen


VISIBLE_PAD_LOG = (
    "SUPER_DIEGO_PAD left=0.03900,0.82800 right=0.15500,0.82800 "
    "down=0.09700,0.93000 jump=0.95100,0.90600 action=0.87200,0.88000"
)
PAD = visible_pad(VISIBLE_PAD_LOG, 1280, 720)


class ForestReadinessTests(unittest.TestCase):
    def test_identity_recovers_observed_google_setup_startup_anr(self):
        dialog = ET.fromstring('<hierarchy><node package="android" text="com.google.android.googlesdksetup isn&apos;t responding" /><node text="Close app" /></hierarchy>')
        details = ET.fromstring('<hierarchy><node package="com.android.settings" text="Super Diego" /></hierarchy>')
        with patch('test_android_apk.adb') as adb_mock, \
                patch('test_android_apk.time.sleep'), \
                patch('test_android_apk.window_xml', side_effect=[dialog, details]), \
                patch('test_android_apk.tap_node', return_value=True) as tap, \
                patch('test_android_apk.screenshot'), \
                patch('test_android_apk.Path.write_bytes'):
            verify_installed_identity('test')
        tap.assert_called_once()
        self.assertEqual(adb_mock.call_count, 2)

    def test_identity_never_closes_a_game_or_unknown_app_anr(self):
        for name in ['Super Diego', 'Settings', 'Other app']:
            dialog = ET.fromstring(f'<hierarchy><node package="android" text="{name} isn&apos;t responding" /><node text="Close app" /></hierarchy>')
            with self.subTest(name=name), \
                    patch('test_android_apk.adb'), \
                    patch('test_android_apk.time.sleep'), \
                    patch('test_android_apk.time.monotonic', side_effect=[0, 0, 1, 91]), \
                    patch('test_android_apk.window_xml', return_value=dialog), \
                    patch('test_android_apk.tap_node') as tap, \
                    patch('test_android_apk.screenshot'), \
                    patch('test_android_apk.Path.write_bytes'):
                with self.assertRaisesRegex(RuntimeError, 'no mostró la ficha'):
                    verify_installed_identity('test')
                tap.assert_not_called()

    def test_posture_repeats_at_rest_after_observed_braking_drift(self):
        records = [
            'SALTO_POSTURE state=crouch x=703.24 y=599.93\nSALTO_POSTURE state=stand x=717.58 y=599.93',
            'SALTO_POSTURE state=crouch x=717.58 y=599.93\nSALTO_POSTURE state=stand x=717.58 y=599.93',
        ]
        self.assertFalse(platform_stand_ready(records[0]))
        with patch('test_android_apk.adb') as adb_mock, \
                patch('test_android_apk.time.sleep'), \
                patch('test_android_apk.logs', side_effect=records), \
                patch('test_android_apk.screenshot'):
            result = exercise_platform_posture(PAD, 'test')
        self.assertTrue(result['stood_under_platform'])
        self.assertFalse(result['teleported'])
        self.assertEqual(adb_mock.call_count, 3)

    def test_visible_controls_resolve_real_canvas_coordinates(self):
        self.assertEqual(PAD["right"], (198, 596))
        self.assertEqual(PAD["jump"], (1217, 652))
        twice = visible_pad(VISIBLE_PAD_LOG, 2560, 1440)
        self.assertEqual(twice["right"], (397, 1192))
        with self.assertRaisesRegex(RuntimeError, "no mostró la cruceta"):
            visible_pad("", 1280, 720)
        with self.assertRaisesRegex(RuntimeError, "fuera de la zona segura"):
            visible_pad(VISIBLE_PAD_LOG.replace("0.95100", "0.99500"), 1280, 720)

    def test_reaches_real_platform_after_a_physical_jump_over_the_root(self):
        records = [
            "SALTO_POSTURE state=crouch x=542.99 y=599.99\n"
            "SALTO_POSTURE state=stand x=542.99 y=599.99",
            "SALTO_POSTURE state=crouch x=761.86 y=599.93\n"
            "SALTO_POSTURE state=stand x=761.86 y=599.93",
        ]
        with patch("test_android_apk.adb") as adb_mock, \
                patch("test_android_apk.time.sleep"), \
                patch("test_android_apk.logs", side_effect=records), \
                patch("test_android_apk.screenshot"):
            result = exercise_platform_posture(PAD, "test")
        self.assertFalse(result["teleported"])
        self.assertTrue(result["stood_under_platform"])
        self.assertEqual(adb_mock.call_count, 4)
        cmd = adb_mock.call_args_list[2].args
        self.assertEqual(cmd, ("shell", "input swipe 1217 652 1217 652 120; input swipe 198 596 198 596 760"))

    def test_classic_android_uses_two_halves_and_real_swipes(self):
        records = [
            "SALTO_POSTURE state=crouch x=542.99 y=599.99\n"
            "SALTO_POSTURE state=stand x=542.99 y=599.99",
            "SALTO_POSTURE state=crouch x=760.00 y=599.93\n"
            "SALTO_POSTURE state=stand x=760.00 y=599.93",
        ]
        with patch("test_android_apk.adb") as adb_mock, \
                patch("test_android_apk.time.sleep"), \
                patch("test_android_apk.logs", side_effect=records), \
                patch("test_android_apk.screenshot"):
            result = exercise_platform_posture(ClassicGestures(1200, 800, (.94, .90)), "test")
        self.assertTrue(result["stood_under_platform"])
        self.assertFalse(result["teleported"])
        self.assertEqual(adb_mock.call_args_list[0].args, ("shell", "input swipe 108 552 540 552 1800"))
        self.assertEqual(adb_mock.call_args_list[1].args, ("shell", "input swipe 312 384 312 656 900"))
        self.assertEqual(adb_mock.call_args_list[2].args,
                         ("shell", "input swipe 1128 720 1128 720 290; input swipe 108 552 540 552 760"))

    def test_classic_steps_off_the_root_shelf_after_landing_high(self):
        # Registro de Actions 277: volver a la izquierda desde x=654
        # repetía el mismo escalón; nunca caía al suelo de la plataforma.
        records = [
            f"SALTO_POSTURE state=crouch x={x:.2f} y={y:.2f}\n"
            f"SALTO_POSTURE state=stand x={x:.2f} y={y:.2f}"
            for x, y in [(543.0, 599.99), (661.90, 514.93),
                         (624.15, 552.00), (654.49, 551.93), (756.80, 599.93)]
        ]
        with patch("test_android_apk.adb") as adb_mock, \
                patch("test_android_apk.time.sleep"), \
                patch("test_android_apk.logs", side_effect=records), \
                patch("test_android_apk.screenshot"):
            result = exercise_platform_posture(ClassicGestures(1200, 800, (.94, .90)), "test")
        self.assertTrue(result["stood_under_platform"])
        moves = [args.args[-1] for args in adb_mock.call_args_list]
        self.assertIn("input swipe 540 552 84 552 340", moves)
        self.assertEqual(moves.count("input swipe 108 552 540 552 670"), 2)

    def test_prologue_uses_real_tap_drag_and_return_to_map(self):
        map_line = "SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02,world_03,world_04,world_05,world_06,world_07,world_08 forest=0.2100,0.44 ruins=0.6100,0.48"
        frames = [
            (PROLOGUE_TILE.search("SUPER_DIEGO_PROLOGUE_TILE center=0.3000,0.2400"), map_line),
            (PROLOGUE_READY.search("SUPER_DIEGO_PROLOGUE_READY back=0.0700,0.0640"), ""),
            (PROLOGUE_VOICE.search("SUPER_DIEGO_PROLOGUE_VOICE seconds=2.03"), ""),
            (MAP_READY.search(map_line), map_line + "\n" + map_line),
        ]
        with patch("test_android_apk.await_screen", side_effect=frames) as waits, \
                patch("test_android_apk.adb") as adb_mock, \
                patch("test_android_apk.time.sleep"), \
                patch("test_android_apk.logs", side_effect=["", "SUPER_DIEGO_PROLOGUE_LAMP n=1"]), \
                patch("test_android_apk.screenshot") as capture:
            self.assertEqual(play_prologue_from_map("nuevo", 2000, 1000), map_line + "\n" + map_line)
        self.assertEqual(adb_mock.call_args_list[0].args, ("shell", "input", "tap", "600", "240"))
        self.assertEqual(adb_mock.call_args_list[1].args, ("shell", "input swipe 180 690 900 690 1550"))
        self.assertEqual(adb_mock.call_args_list[3].args, ("shell", "input", "tap", "140", "64"))
        self.assertEqual(waits.call_args_list[2].args[0], PROLOGUE_VOICE)
        self.assertEqual(waits.call_args_list[-1].args[-1], 1)
        self.assertEqual(capture.call_count, 2)

    def test_rhythm_waits_for_island_of_map_just_opened(self):
        map_line = ("SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02,world_03,"
                    "world_04,world_05,world_06,world_07,world_08 forest=0.21,0.44 ruins=0.61,0.48")
        island = re.compile(r"RHYTHM_ISLAND world=world_04 center=([0-9.]+),([0-9.]+)")
        short = f"{map_line}\nRHYTHM_ISLAND world=world_04 center=0.36,0.42\n{map_line}\n"
        with patch("test_android_apk.logs", side_effect=[short, short+"RHYTHM_ISLAND world=world_04 center=0.56,0.62"]), \
                patch("test_android_apk.time.sleep") as wait:
            match, _ = await_screen(island, "la isla del mapa actual", after_latest=MAP_READY)
        self.assertEqual(match.groups(), ("0.56", "0.62"))
        wait.assert_called_once()

    def test_rhythm_smoke_requires_a_fresh_scene_jump_and_map(self):
        level = "world_04_level_02"
        tile = "SUPER_DIEGO_RHYTHM_ISLAND world=world_04 center=0.36,0.42"
        card = f"SUPER_DIEGO_RHYTHM_CARD level={level} center=0.75,0.52"
        ready = f"SALTO_FOREST_READY level={level} enemies=12 art=12"
        layout = "SUPER_DIEGO_TOUCH mode=classic jump=0.94,0.9"
        jumped = "SUPER_DIEGO_JUMP in_air=false"
        paused = f"SUPER_DIEGO_RHYTHM_PAUSE level={level} map=0.78,0.3"
        map_line = ("SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02,world_03,"
                    "world_04,world_05,world_06,world_07,world_08 forest=0.21,0.44 ruins=0.61,0.48")
        appearances = [
            (tile, f"{card}\n{ready}\n{layout}"),
            (card, f"{card}\n{card}"),
            (ready, f"{ready}\n{ready}"),
            (layout, f"{layout}\n{layout}\n{jumped}"),
            (jumped, f"{jumped}\n{jumped}\n{paused}\n{map_line}"),
            (paused, f"{paused}\n{paused}"),
            (map_line, f"{map_line}\n{map_line}"),
        ]
        expected_previous = [0, 1, 1, 1, 1, 1, 1]
        def observe(pattern, _label, previous=0, **_kwargs):
            line, prior = appearances.pop(0)
            self.assertEqual(previous, expected_previous.pop(0))
            match = pattern.search(line)
            self.assertIsNotNone(match)
            return match, prior

        with patch("test_android_apk.await_screen", side_effect=observe), \
                patch("test_android_apk.adb") as adb_mock, \
                patch("test_android_apk.screenshot") as capture:
            audit, _ = exercise_updated_biome_from_map(level, "nuevo", 1200, 800)
        self.assertEqual(audit, {"level": level, "art_enemies": 12, "jump_verified": True,
                                "pause_map_return_verified": True,
                                "screenshot": "nuevo_world_04_level_02_salto.png"})
        self.assertFalse(appearances)
        self.assertEqual([x.args for x in adb_mock.call_args_list], [
            ("shell", "input", "tap", "432", "336"),
            ("shell", "input", "tap", "900", "416"),
            ("shell", "input", "tap", "1128", "720"),
            ("shell", "input", "keyevent", "4"),
            ("shell", "input", "tap", "936", "240"),
        ])
        capture.assert_called_once_with("nuevo_world_04_level_02_salto.png")

    def test_crystal_smoke_checks_new_mechanisms_and_returns_from_three_scenes(self):
        map_line = ("SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02,world_03,"
                    "world_04,world_05,world_06,world_07,world_08 forest=0.21,0.44 ruins=0.61,0.48")
        for phase, bridges, plates in ((1, 1, 2), (2, 2, 3), (3, 4, 3)):
            level = f"world_05_level_{phase:02}"
            for good in (True, False):
                with self.subTest(level=level, good=good):
                    marker = f"SUPER_DIEGO_CRYSTAL_READY level={level} bridges={bridges if good else 0} plates={plates} fork=1 variants=2"
                    lines = ["SUPER_DIEGO_RHYTHM_ISLAND world=world_05 center=0.36,0.42",
                             f"SUPER_DIEGO_RHYTHM_CARD level={level} center=0.75,0.52",
                             f"SALTO_FOREST_READY level={level} enemies=11 art=11", marker]
                    if good:
                        lines.extend(["SUPER_DIEGO_TOUCH mode=classic jump=0.94,0.9", "SUPER_DIEGO_JUMP in_air=false",
                                      f"SUPER_DIEGO_RHYTHM_PAUSE level={level} map=0.78,0.3", map_line])
                    def observe(pattern, _label, *_args, **_kwargs):
                        line = lines.pop(0)
                        match = pattern.search(line)
                        self.assertIsNotNone(match)
                        return match, line
                    with patch("test_android_apk.await_screen", side_effect=observe), \
                            patch("test_android_apk.adb") as adb_mock, patch("test_android_apk.screenshot"):
                        if good:
                            result, _ = exercise_updated_biome_from_map(level, "prueba", 1200, 800)
                            self.assertEqual(result["crystal_resonance"], {"bridges": bridges, "plates": plates, "fork": 1, "variants": 2})
                            self.assertTrue(result["jump_verified"] and result["pause_map_return_verified"])
                            self.assertEqual(adb_mock.call_count, 5)
                        else:
                            with self.assertRaisesRegex(RuntimeError, "no cargó la revisión física"):
                                exercise_updated_biome_from_map(level, "prueba", 1200, 800)
                            self.assertEqual(adb_mock.call_count, 2)
                    self.assertFalse(lines)

    def test_rhythm_smoke_rejects_artless_scene_before_trying_controls(self):
        level = "world_08_level_03"
        lines = [
            "SUPER_DIEGO_RHYTHM_ISLAND world=world_08 center=0.82,0.62",
            f"SUPER_DIEGO_RHYTHM_CARD level={level} center=0.25,0.68",
            f"SALTO_FOREST_READY level={level} enemies=10 art=0",
        ]
        def observe(pattern, _label, *_args, **_kwargs):
            line = lines.pop(0)
            match = pattern.search(line)
            self.assertIsNotNone(match)
            return match, line
        with patch("test_android_apk.await_screen", side_effect=observe), \
                patch("test_android_apk.adb") as adb_mock:
            with self.assertRaisesRegex(RuntimeError, "No se cargó fauna ilustrada"):
                exercise_updated_biome_from_map(level, "nuevo", 1200, 800)
        self.assertEqual(adb_mock.call_count, 2)

    def test_forest_smoke_needs_fresh_varied_bodies(self):
        level = "world_01_level_02"
        tile = "SUPER_DIEGO_RHYTHM_ISLAND world=world_01 center=0.36,0.42"
        card = f"SUPER_DIEGO_RHYTHM_CARD level={level} center=0.75,0.52"
        ready = f"SALTO_FOREST_READY level={level} enemies=66 art=66"
        layout = "SUPER_DIEGO_TOUCH mode=classic jump=0.94,0.9"
        jump = "SUPER_DIEGO_JUMP in_air=false"
        pause = f"SUPER_DIEGO_RHYTHM_PAUSE level={level} map=0.78,0.3"
        map_line = ("SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02,world_03,"
                    "world_04,world_05,world_06,world_07,world_08 forest=0.21,0.44 ruins=0.61,0.48")
        stale = f"SUPER_DIEGO_FOREST_BODIES level={level} distinct=6 min=39 max=76"
        for marker, good in [(stale, True),
                             (f"SUPER_DIEGO_FOREST_BODIES level={level} distinct=4 min=39 max=58", False)]:
            with self.subTest(good=good):
                captures = [(tile, stale), (card, card), (ready, ready), (marker, marker)]
                if good:
                    captures += [(layout, layout), (jump, jump), (pause, pause), (map_line, map_line)]
                def observe(pattern, _label, previous=0, **_kwargs):
                    line, record = captures.pop(0)
                    if "FOREST_BODIES" in pattern.pattern:
                        self.assertEqual(previous, 1)
                    match = pattern.search(line)
                    self.assertIsNotNone(match)
                    return match, record
                with patch("test_android_apk.await_screen", side_effect=observe), \
                        patch("test_android_apk.adb"), patch("test_android_apk.screenshot"):
                    if good:
                        audit, _ = exercise_updated_biome_from_map(level, "nuevo", 1200, 800)
                        self.assertEqual(audit["forest_body_heights"], {"distinct": 6, "min_px": 39, "max_px": 76})
                    else:
                        with self.assertRaisesRegex(RuntimeError, "variedad de tamaño"):
                            exercise_updated_biome_from_map(level, "nuevo", 1200, 800)
                    self.assertFalse(captures)

    def test_identity_reopens_settings_after_observed_return_to_launcher(self):
        home = ET.fromstring('<hierarchy><node package="com.google.android.apps.nexuslauncher" text="" /></hierarchy>')
        details = ET.fromstring('<hierarchy><node package="com.android.settings" text="Super Diego" /></hierarchy>')
        with patch('test_android_apk.adb') as adb_mock, \
                patch('test_android_apk.time.sleep'), \
                patch('test_android_apk.window_xml', side_effect=[home, details]), \
                patch('test_android_apk.screenshot'), \
                patch('test_android_apk.Path.write_bytes'):
            verify_installed_identity('test')
        self.assertEqual(adb_mock.call_count, 2)
        for call in adb_mock.call_args_list:
            self.assertEqual(call.args[1:5], ('am', 'start', '-W', '-a'))

    def test_slow_emulator_keeps_walking_until_the_real_platform(self):
        # Cuatro intentos no bastaban: el APK 0.8.0-ci.148 llegó solo a x=660.
        records = [
            f"SALTO_POSTURE state=crouch x={x:.2f} y=600.00\n"
            f"SALTO_POSTURE state=stand x={x:.2f} y=600.00"
            for x in [285, 474, 660, 664, 668, 740]
        ]
        with patch('test_android_apk.adb') as adb_mock, \
                patch('test_android_apk.time.sleep'), \
                patch('test_android_apk.logs', side_effect=records), \
                patch('test_android_apk.screenshot'):
            result = exercise_platform_posture(PAD, 'test')
        self.assertTrue(result['stood_under_platform'])
        self.assertFalse(result['teleported'])
        self.assertEqual(adb_mock.call_count, 12)

    def test_more_travel_attempts_do_not_accept_a_player_stuck_crouching(self):
        record = "SALTO_POSTURE state=crouch x=740.00 y=600.00"
        with patch('test_android_apk.adb'), patch('test_android_apk.time.sleep'), \
                patch('test_android_apk.logs', return_value=record):
            with self.assertRaisesRegex(RuntimeError, 'se quedó agachado'):
                exercise_platform_posture(PAD, 'test')

    def test_travel_timeout_still_fails_and_records_evidence(self):
        record = ("SALTO_POSTURE state=crouch x=300.00 y=600.00\n"
                  "SALTO_POSTURE state=stand x=300.00 y=600.00")
        with patch('test_android_apk.adb'), patch('test_android_apk.time.sleep'), \
                patch('test_android_apk.logs', return_value=record), \
                patch('test_android_apk.screenshot') as capture:
            with self.assertRaisesRegex(RuntimeError, 'Posiciones observadas'):
                exercise_platform_posture(PAD, 'test')
        capture.assert_called_once_with('test_recorrido_plataforma_incompleto.png')

    def test_stand_under_platform_requires_same_position_on_floor(self):
        self.assertTrue(platform_stand_ready(
            "SALTO_POSTURE state=crouch x=740.00 y=600.00\n"
            "SALTO_POSTURE state=stand x=740.00 y=600.00"))
        for record in (
            "SALTO_POSTURE state=crouch x=740.00 y=600.00",
            "SALTO_POSTURE state=stand x=740.00 y=600.00",
            "SALTO_POSTURE state=crouch x=180.00 y=600.00\nSALTO_POSTURE state=stand x=180.00 y=600.00",
            "SALTO_POSTURE state=crouch x=740.00 y=600.00\nSALTO_POSTURE state=stand x=910.00 y=600.00",
            "SALTO_POSTURE state=crouch x=740.00 y=515.00\nSALTO_POSTURE state=stand x=740.00 y=515.00",
        ):
            with self.subTest(record=record):
                self.assertFalse(platform_stand_ready(record))

    def test_recorded_android_startup_matches_current_level(self):
        # Registro real de Actions 141: la aplicación y sus texturas sí arrancaron.
        record = ("10-17 20:02:18.321 2914 3153 I godot : "
                  "SALTO_FOREST_READY level=world_01_level_01 enemies=45 art=45\n")
        self.assertEqual(enemy_count_from_level(FOREST_LEVEL.read_text()), 45)
        self.assertTrue(forest_art_ready(record, EXPECTED_ENEMIES))

    def test_stale_large_forest_and_missing_art_are_rejected(self):
        self.assertFalse(forest_art_ready(
            "SALTO_FOREST_READY level=world_01_level_01 enemies=81 art=81", 45))
        self.assertFalse(forest_art_ready(
            "SALTO_FOREST_READY level=world_01_level_01 enemies=45 art=44", 45))
        self.assertFalse(forest_art_ready(
            "SALTO_FOREST_READY level=world_01_level_01 enemies=45 art=450", 45))

    def test_count_tracks_content_changes_without_counting_other_vectors(self):
        source = ("other = Vector4(0, 0, 0, 0)\n"
                  "enemy_spawns = Array[Vector4]([\nVector4(1, 2, 3, 4),\n"
                  "Vector4(5, 6, 7, 8)\n])\n")
        self.assertEqual(enemy_count_from_level(source), 2)
        self.assertTrue(forest_art_ready(
            "SALTO_FOREST_READY level=world_01_level_01 enemies=2 art=2", 2))

    def test_missing_or_empty_spawn_configuration_fails(self):
        for source in ("other = Vector4(0, 0, 0, 0)", "enemy_spawns = Array[Vector4]([])"):
            with self.subTest(source=source), self.assertRaises(ValueError):
                enemy_count_from_level(source)


if __name__ == "__main__":
    unittest.main()
