"""Entry scenes for worlds whose three authored resources exist."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def build() -> None:
    for number in range(3, 9):
        world = f"world_{number:02}"
        level_dir = ROOT / "game/data/worlds" / world
        levels = [f"level_{n:02}" for n in range(1, 4)]
        if not all((level_dir / f"{level}.tres").is_file() for level in levels):
            continue
        boot = ROOT / "game/boot/campaign" / world
        boot.mkdir(parents=True, exist_ok=True)
        for level in levels:
            (boot / f"{level}.tscn").write_text(f"""[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://game/boot/campaign_level.gd" id="1"]
[ext_resource type="Resource" path="res://game/data/worlds/{world}/{level}.tres" id="2"]

[node name="Adventure" type="Node2D"]
script = ExtResource("1")
level_definition = ExtResource("2")
""", encoding="utf-8")
        if (level_dir / "boss.tres").is_file() and (level_dir / "boss.json").is_file():
            (boot / "boss.tscn").write_text(f"""[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://game/boot/campaign_boss.gd" id="1"]
[ext_resource type="Resource" path="res://game/data/worlds/{world}/boss.tres" id="2"]

[node name="CampaignGuardian" type="Node2D"]
script = ExtResource("1")
level_definition = ExtResource("2")
""", encoding="utf-8")
        (boot / "menu.tscn").write_text(f"""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://game/features/world_map/forest_adventure_menu.gd" id="1"]

[node name="CampaignWorldMenu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1")
world_id = "{world}"
""", encoding="utf-8")


if __name__ == "__main__":
    build()
