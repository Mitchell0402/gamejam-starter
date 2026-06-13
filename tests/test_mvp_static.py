from pathlib import Path
import unittest
import re


ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


class MvpStaticTests(unittest.TestCase):
    def test_project_declares_main_scene_and_demo_inputs(self):
        project = read("project.godot")

        self.assertIn('run/main_scene="res://scenes/main.tscn"', project)
        for action in ("move_left", "move_right", "jump", "dash", "attack", "restart"):
            self.assertIn(f'{action}=', project)


    def test_core_gameplay_scripts_exist_with_required_contracts(self):
        expected = {
            "scripts/combat/health.gd": ("class_name Health", "func apply_damage"),
            "scripts/combat/hitbox.gd": ("class_name Hitbox", "func set_active"),
            "scripts/combat/hurtbox.gd": ("class_name Hurtbox", "func receive_hit"),
            "scripts/player/player_controller.gd": ("class_name PlayerController", "signal health_changed", "func attack"),
            "scripts/enemies/basic_guard.gd": ("class_name BasicGuard", "func take_hit"),
            "scripts/levels/demo_level.gd": ("signal level_completed", "func _on_exit_body_entered", "func register_checkpoint"),
            "scripts/ui/hud.gd": ("func set_health", "func set_level", "func show_victory", "func show_defeat"),
            "scripts/main/game_manager.gd": ("const LEVELS", "func start_game", "func load_level"),
            "scripts/ui/start_menu.gd": ("signal start_requested", "func _on_start_pressed"),
            "scripts/levels/health_pickup.gd": ("class_name HealthPickup", "func _on_body_entered"),
            "scripts/levels/spike_hazard.gd": ("class_name SpikeHazard", "func _on_body_entered"),
            "scripts/levels/checkpoint.gd": ("class_name Checkpoint", "func _on_body_entered"),
        }

        for path, needles in expected.items():
            source = read(path)
            for needle in needles:
                self.assertIn(needle, source, f"{path} missing {needle}")


    def test_playable_scenes_are_wired_to_scripts_and_existing_assets(self):
        player_scene = read("scenes/characters/main_character.tscn")
        enemy_scene = read("scenes/enemies/basic_guard.tscn")
        level_scene = read("scenes/levels/demo_level_01.tscn")
        main_scene = read("scenes/main.tscn")
        hud_scene = read("scenes/ui/hud.tscn")

        self.assertIn("res://scripts/player/player_controller.gd", player_scene)
        self.assertIn("Camera2D", player_scene)
        self.assertIn("hitbox", player_scene)
        self.assertIn("hurtbox", player_scene)

        self.assertIn("res://scripts/enemies/basic_guard.gd", enemy_scene)
        self.assertIn("res://scripts/combat/health.gd", enemy_scene)

        self.assertIn("res://assets/art/environment/backgrounds/background_1.png", level_scene)
        self.assertIn("res://scenes/enemies/basic_guard.tscn", level_scene)
        self.assertIn("Exit", level_scene)

        self.assertIn("res://scenes/levels/demo_level_01.tscn", main_scene)
        self.assertIn("res://scenes/ui/start_menu.tscn", main_scene)
        self.assertIn("res://scripts/main/game_manager.gd", main_scene)
        self.assertIn("res://scenes/ui/hud.tscn", main_scene)
        self.assertIn("res://scripts/ui/hud.gd", hud_scene)

    def test_ship_slice_has_menu_three_levels_and_progression(self):
        main_script = read("scripts/main/game_manager.gd")
        menu_scene = read("scenes/ui/start_menu.tscn")

        self.assertIn("res://scenes/levels/demo_level_01.tscn", main_script)
        self.assertIn("res://scenes/levels/demo_level_02.tscn", main_script)
        self.assertIn("res://scenes/levels/demo_level_03.tscn", main_script)
        self.assertIn("show_final_victory", main_script)
        self.assertIn("StartButton", menu_scene)
        self.assertIn("QuitButton", menu_scene)

        for index in (1, 2, 3):
            scene = read(f"scenes/levels/demo_level_0{index}.tscn")
            self.assertIn(f"level_number = {index}", scene)
            self.assertIn('[node name="Player"', scene)
            self.assertIn('[node name="Exit" type="Area2D"', scene)
            self.assertIn("Checkpoint", scene)
            self.assertIn("Spike", scene)
            self.assertIn("HealthPickup", scene)

    def test_demo_level_contains_required_mvp_gameplay_nodes(self):
        level_scene = read("scenes/levels/demo_level_01.tscn")
        player_script = read("scripts/player/player_controller.gd")
        level_script = read("scripts/levels/demo_level.gd")
        hud_script = read("scripts/ui/hud.gd")

        self.assertIn('[node name="Player"', level_scene)
        self.assertEqual(3, len(re.findall(r'\[node name="Guard[A-C]"', level_scene)))
        self.assertIn('[node name="Exit" type="Area2D"', level_scene)

        for action in ("move_left", "move_right", "jump", "dash", "attack", "restart"):
            self.assertIn(action, player_script + level_script)

        self.assertIn("ATTACK_ACTIVE_TIME", player_script)
        self.assertIn("sprite.speed_scale = 2.6", player_script)
        self.assertIn('var attack_animation := "attack%d" % attack_index', player_script)

        sprite_frames = read("resources/sprite_frames/main_character_sprite_frames.tres")
        for attack_name in ("attack1", "attack2", "attack3"):
            attack_block = re.search(rf'"loop": false,\s+"name": &"{attack_name}",\s+"speed": 14\.0', sprite_frames)
            self.assertIsNotNone(attack_block, f"{attack_name} should be fast and non-looping")

        self.assertIn("show_victory", hud_script)
        self.assertIn("show_defeat", hud_script)
        self.assertIn("show_level_clear", hud_script)

    def test_enemy_chase_is_restricted_to_same_platform_band(self):
        enemy_script = read("scripts/enemies/basic_guard.gd")

        self.assertIn("chase_vertical_tolerance", enemy_script)
        self.assertIn("chase_deadzone", enemy_script)
        self.assertIn("y_gap <= chase_vertical_tolerance", enemy_script)
        self.assertIn("move_toward(velocity.x, 0.0, chase_speed)", enemy_script)

    def test_player_supports_healing_and_checkpoint_respawn(self):
        player_script = read("scripts/player/player_controller.gd")
        health_script = read("scripts/combat/health.gd")

        self.assertIn("func set_checkpoint", player_script)
        self.assertIn("func respawn_at_checkpoint", player_script)
        self.assertIn("func heal", player_script)
        self.assertIn("func heal", health_script)

    def test_res_references_point_to_existing_files(self):
        checked_files = [
            *ROOT.rglob("*.gd"),
            *ROOT.rglob("*.tscn"),
            *ROOT.rglob("*.tres"),
            ROOT / "project.godot",
        ]
        missing = []
        for path in checked_files:
            source = path.read_text(encoding="utf-8")
            for match in re.findall(r'res://[^"\s,)]+', source):
                target = ROOT / match.removeprefix("res://")
                if not target.exists():
                    missing.append((str(path.relative_to(ROOT)), match))

        self.assertEqual([], missing)


if __name__ == "__main__":
    unittest.main()
