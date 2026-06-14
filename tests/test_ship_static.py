from pathlib import Path
import re
import unittest

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def node_x(scene_source: str, node_name: str) -> float:
    pattern = rf'\[node name="{re.escape(node_name)}"[^\]]*\][\s\S]*?position = Vector2\(([0-9.]+),'
    match = re.search(pattern, scene_source)
    if match is None:
        raise AssertionError(f"{node_name} should have a position")
    return float(match.group(1))


def polygon_visual_alpha(scene_source: str, node_header_pattern: str) -> float:
    pattern = rf'{node_header_pattern}\]\s+color = Color\([^)]*, ([0-9.]+)\)'
    match = re.search(pattern, scene_source)
    if match is None:
        raise AssertionError(f"{node_header_pattern} should have a Color alpha")
    return float(match.group(1))


def rectangle_shape_width(scene_source: str, shape_name: str) -> float:
    pattern = rf'\[sub_resource type="RectangleShape2D" id="{re.escape(shape_name)}"\]\s+size = Vector2\(([0-9.]+),'
    match = re.search(pattern, scene_source)
    if match is None:
        raise AssertionError(f"{shape_name} should declare a RectangleShape2D width")
    return float(match.group(1))


def node_position(scene_source: str, node_name: str) -> tuple[float, float]:
    pattern = rf'\[node name="{re.escape(node_name)}"[^\]]*\][\s\S]*?position = Vector2\(([0-9.-]+), ([0-9.-]+)\)'
    match = re.search(pattern, scene_source)
    if match is None:
        raise AssertionError(f"{node_name} should have a position")
    return float(match.group(1)), float(match.group(2))


def node_block(scene_source: str, node_name: str, parent_name: str | None = None) -> str:
    if parent_name is None:
        header = rf'\[node name="{re.escape(node_name)}"[^\]]*\]'
    else:
        header = rf'\[node name="{re.escape(node_name)}"[^\]]*parent="{re.escape(parent_name)}"[^\]]*\]'
    pattern = rf'({header}[\s\S]*?)(?=\n\[node |\n\[sub_resource |\n\[ext_resource |\Z)'
    match = re.search(pattern, scene_source)
    if match is None:
        parent_label = "" if parent_name is None else f" under {parent_name}"
        raise AssertionError(f"{node_name}{parent_label} should exist")
    return match.group(1)


def ext_resource_paths(scene_source: str) -> dict[str, str]:
    resources: dict[str, str] = {}
    for match in re.finditer(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"\]', scene_source):
        resources[match.group(2)] = match.group(1)
    return resources


def first_resource_id(block: str) -> str:
    match = re.search(r'texture = ExtResource\("([^"]+)"\)', block)
    if match is None:
        raise AssertionError("GeneratedEdge should reference a texture resource")
    return match.group(1)


def sprite_width_from_block(block: str, resource_paths: dict[str, str]) -> float:
    resource_id = first_resource_id(block)
    texture_path = resource_paths[resource_id].replace("res://", "")
    with Image.open(ROOT / texture_path) as image:
        texture_width = image.width
    scale_match = re.search(r'scale = Vector2\(([0-9.]+), ([0-9.]+)\)', block)
    if scale_match is None:
        return float(texture_width)
    return float(texture_width) * float(scale_match.group(1))


class ShipShellStaticTests(unittest.TestCase):
    def test_project_declares_ship_shell_inputs(self):
        project = read("project.godot")

        for action in (
            "move_left",
            "move_right",
            "jump",
            "dash",
            "attack",
            "guard",
            "interact",
            "pause",
            "restart",
            "ui_accept",
            "ui_cancel",
        ):
            self.assertIn(f"{action}=", project)

    def test_main_scene_wires_full_ui_shell(self):
        main_scene = read("scenes/main.tscn")
        main_script = read("scripts/main/game_manager.gd")

        expected_scene_refs = (
            "res://scenes/ui/start_menu.tscn",
            "res://scenes/ui/pause_menu.tscn",
            "res://scenes/ui/settings_menu.tscn",
            "res://scenes/ui/controls_menu.tscn",
            "res://scenes/ui/credits_menu.tscn",
            "res://scenes/ui/hud.tscn",
            "SettingsManager",
            "Fade",
        )
        for needle in expected_scene_refs:
            self.assertIn(needle, main_scene)

        expected_state_contract = (
            "enum GameState",
            "MENU",
            "PLAYING",
            "PAUSED",
            "SETTINGS",
            "CONTROLS",
            "CREDITS",
            "LEVEL_BRIEFING",
            "DEFEAT",
            "VICTORY",
            "LEVEL_BRIEFINGS",
            "func confirm_level_briefing",
            "func _show_level_briefing",
            "func pause_game",
            "func resume_game",
            "func open_settings",
            "func open_controls",
            "func open_credits",
            "func return_to_main_menu",
            "func restart_checkpoint",
            "func restart_current_level",
        )
        for needle in expected_state_contract:
            self.assertIn(needle, main_script)

    def test_ui_scripts_expose_required_menu_contracts(self):
        expected = {
            "scripts/ui/start_menu.gd": (
                "signal start_requested",
                "signal settings_requested",
                "signal controls_requested",
                "signal credits_requested",
                "signal quit_requested",
                "func _on_settings_pressed",
                "func _on_controls_pressed",
                "func _on_credits_pressed",
            ),
            "scripts/ui/pause_menu.gd": (
                "signal resume_requested",
                "signal restart_checkpoint_requested",
                "signal restart_level_requested",
                "signal settings_requested",
                "signal main_menu_requested",
                "func show_pause",
            ),
            "scripts/ui/settings_menu.gd": (
                "signal back_requested",
                "func set_settings_manager",
                "func refresh_from_settings",
                "func _on_master_value_changed",
                "func _on_fullscreen_toggled",
                "func _on_camera_shake_toggled",
                "func _on_screen_flash_toggled",
            ),
            "scripts/ui/controls_menu.gd": (
                "signal back_requested",
                "func show_controls",
            ),
            "scripts/ui/credits_menu.gd": (
                "signal back_requested",
                "func show_credits",
            ),
            "scripts/main/settings_manager.gd": (
                "class_name SettingsManager",
                "const SETTINGS_PATH",
                "func load_settings",
                "func save_settings",
                "func set_master_volume",
                "func set_fullscreen",
                "func set_camera_shake",
                "func set_screen_flash",
            ),
        }

        for path, needles in expected.items():
            source = read(path)
            for needle in needles:
                self.assertIn(needle, source, f"{path} missing {needle}")

    def test_combat_core_exposes_posture_parry_execution_contracts(self):
        expected = {
            "scripts/combat/posture.gd": (
                "class_name Posture",
                "signal posture_changed",
                "signal posture_broken",
                "func apply_posture_damage",
                "func recover",
                "func reset_break",
            ),
            "scripts/player/player_controller.gd": (
                "func start_guard",
                "func stop_guard",
                "func parry",
                "func execute",
                "var is_guarding",
                "var parry_window_timer",
            ),
            "scripts/enemies/basic_guard.gd": (
                "signal posture_broken",
                "func apply_posture_damage",
                "func can_be_executed",
                "func execute",
                "posture.apply_posture_damage",
            ),
        }

        for path, needles in expected.items():
            source = read(path)
            for needle in needles:
                self.assertIn(needle, source, f"{path} missing {needle}")

        player_scene = read("scenes/characters/main_character.tscn")
        enemy_scene = read("scenes/enemies/basic_guard.tscn")
        self.assertIn("res://scripts/combat/posture.gd", player_scene)
        self.assertIn("res://scripts/combat/posture.gd", enemy_scene)
        self.assertIn('[node name="Posture"', player_scene)
        self.assertIn('[node name="Posture"', enemy_scene)

    def test_player_and_basic_enemy_use_generated_character_art(self):
        player_scene = read("scenes/characters/main_character.tscn")
        guard_scene = read("scenes/enemies/basic_guard.tscn")
        guard_script = read("scripts/enemies/basic_guard.gd")
        manifest = read("assets/generated/manifest.md")

        for path in (
            "resources/sprite_frames/player_samurai_sprite_frames.tres",
            "resources/sprite_frames/bandit_swordsman_sprite_frames.tres",
            "assets/generated/characters/player_samurai/idle.png",
            "assets/generated/characters/bandit_swordsman/idle.png",
        ):
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")

        self.assertIn("res://resources/sprite_frames/player_samurai_sprite_frames.tres", player_scene)
        self.assertIn("res://resources/sprite_frames/bandit_swordsman_sprite_frames.tres", guard_scene)
        self.assertNotIn("Color(0.85, 0.25, 0.2", guard_script)
        self.assertIn("Player samurai action frames", manifest)
        self.assertIn("Bandit Swordsman action frames", manifest)

    def test_later_levels_have_ashigaru_spearman_enemy_contract(self):
        for path in (
            "scripts/enemies/ashigaru_spearman.gd",
            "scenes/enemies/ashigaru_spearman.tscn",
            "resources/sprite_frames/ashigaru_spearman_sprite_frames.tres",
            "assets/generated/characters/ashigaru_spearman/idle.png",
            "assets/generated/characters/ashigaru_spearman/attack_thrust.png",
        ):
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")

        spearman_script = read("scripts/enemies/ashigaru_spearman.gd")
        spearman_scene = read("scenes/enemies/ashigaru_spearman.tscn")
        spearman_frames = read("resources/sprite_frames/ashigaru_spearman_sprite_frames.tres")
        guard_script = read("scripts/enemies/basic_guard.gd")
        level_two = read("scenes/levels/demo_level_02.tscn")
        level_three = read("scenes/levels/demo_level_03.tscn")
        manifest = read("assets/generated/manifest.md")

        for needle in (
            "class_name AshigaruSpearman",
            "extends BasicGuard",
            "attack_reach",
            "func _ready",
            "super._ready()",
        ):
            self.assertIn(needle, spearman_script)

        self.assertIn("func _update_attack_facing", guard_script)
        for needle in (
            "res://scripts/enemies/ashigaru_spearman.gd",
            "res://resources/sprite_frames/ashigaru_spearman_sprite_frames.tres",
            '[node name="AshigaruSpearman"',
            "RectangleShape2D",
        ):
            self.assertIn(needle, spearman_scene)

        self.assertIn("attack_thrust", spearman_frames)
        self.assertIn("res://scenes/enemies/ashigaru_spearman.tscn", level_two)
        self.assertIn("res://scenes/enemies/ashigaru_spearman.tscn", level_three)
        self.assertIn("Ashigaru Spearman action frames", manifest)

    def test_combat_vfx_are_generated_and_wired_to_combat_events(self):
        for path in (
            "scripts/vfx/combat_fx.gd",
            "scenes/vfx/combat_fx.tscn",
            "resources/sprite_frames/combat_fx_sprite_frames.tres",
            "assets/generated/vfx/combat_fx/slash_01.png",
            "assets/generated/vfx/combat_fx/hit_spark_01.png",
            "assets/generated/vfx/combat_fx/parry_spark_01.png",
            "assets/generated/vfx/combat_fx/posture_break_01.png",
        ):
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")

        fx_script = read("scripts/vfx/combat_fx.gd")
        fx_scene = read("scenes/vfx/combat_fx.tscn")
        fx_frames = read("resources/sprite_frames/combat_fx_sprite_frames.tres")
        player_script = read("scripts/player/player_controller.gd")
        guard_script = read("scripts/enemies/basic_guard.gd")
        boss_script = read("scripts/enemies/bandit_captain.gd")
        manifest = read("assets/generated/manifest.md")

        for needle in (
            "class_name CombatFx",
            "func play_fx",
            "animation_finished",
            "queue_free",
        ):
            self.assertIn(needle, fx_script)

        for needle in (
            "res://resources/sprite_frames/combat_fx_sprite_frames.tres",
            "res://scripts/vfx/combat_fx.gd",
            '[node name="CombatFx"',
            '[node name="AnimatedSprite2D"',
        ):
            self.assertIn(needle, fx_scene)

        for animation_name in ("slash", "hit_spark", "parry_spark", "posture_break"):
            self.assertIn(f'"name": &"{animation_name}"', fx_frames)

        for source in (player_script, guard_script, boss_script):
            self.assertIn("preload(\"res://scenes/vfx/combat_fx.tscn\")", source)
            self.assertIn("spawn_combat_fx", source)

        self.assertIn("Combat VFX action frames", manifest)

    def test_ship_qa_routine_documents_manual_release_checks(self):
        path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        self.assertTrue(path.exists(), "docs/qa/ship_test_routine.md should exist")
        routine = path.read_text(encoding="utf-8")

        for needle in (
            "# Samurai Vertical Slice Ship Test Routine",
            "Automated Smoke",
            "Main Menu",
            "Pause And Settings",
            "Level 1",
            "Level 2",
            "Level 3",
            "Boss Checklist",
            "Combat Feel Checklist",
            "Fail Conditions",
            "Release Pass Criteria",
            "python -m unittest discover tests -v",
            "Godot_v4.6.3-stable_win64_console.exe",
        ):
            self.assertIn(needle, routine)

    def test_manual_playthrough_report_template_records_release_timing_evidence(self):
        report_path = ROOT / "docs" / "qa" / "manual_playthrough_report.md"
        routine_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        audit_path = ROOT / "docs" / "release" / "completion_audit.md"
        self.assertTrue(report_path.exists(), "docs/qa/manual_playthrough_report.md should exist")

        report = report_path.read_text(encoding="utf-8")
        routine = routine_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        audit_doc = audit_path.read_text(encoding="utf-8")

        for needle in (
            "# Manual Playthrough Report",
            "Build Under Test",
            "Tester",
            "Date",
            "Target: 3-5 minutes",
            "Level 1",
            "Level 2",
            "Level 3",
            "Boss Result",
            "Deaths",
            "Checkpoint Restarts",
            "Settings Persistence",
            "Soft-lock",
            "Missing Art",
            "Unreadable Attack",
            "Release Decision",
            "PASS",
            "FAIL",
        ):
            self.assertIn(needle, report)

        for doc in (routine, release_doc, audit_doc):
            self.assertIn("docs/qa/manual_playthrough_report.md", doc)

    def test_result_screens_use_generated_key_art(self):
        for path in (
            "assets/generated/ui/results/victory_key_art.png",
            "assets/generated/ui/results/defeat_key_art.png",
        ):
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")

        hud_scene = read("scenes/ui/hud.tscn")
        hud_script = read("scripts/ui/hud.gd")
        manifest = read("assets/generated/manifest.md")

        for needle in (
            "res://assets/generated/ui/results/victory_key_art.png",
            "res://assets/generated/ui/results/defeat_key_art.png",
            '[node name="ResultArt"',
            '[node name="VictoryKeyArt"',
            '[node name="DefeatKeyArt"',
        ):
            self.assertIn(needle, hud_scene)

        for needle in (
            "result_art",
            "victory_key_art",
            "defeat_key_art",
            "func _show_result_art",
            "func _hide_result_art",
        ):
            self.assertIn(needle, hud_script)

        self.assertIn("Victory key art", manifest)
        self.assertIn("Defeat key art", manifest)

    def test_hud_uses_scannable_bars_for_player_and_boss_combat_state(self):
        hud_scene = read("scenes/ui/hud.tscn")
        hud_script = read("scripts/ui/hud.gd")
        runtime_smoke = read("tests/godot/runtime_smoke.gd")

        for needle in (
            '[node name="PlayerHealthBar" type="ProgressBar"',
            '[node name="BossHealthBar" type="ProgressBar"',
            '[node name="BossPostureBar" type="ProgressBar"',
            '[sub_resource type="StyleBoxFlat" id="PlayerHealthFill"]',
            '[sub_resource type="StyleBoxFlat" id="BossHealthFill"]',
            '[sub_resource type="StyleBoxFlat" id="BossPostureFill"]',
            "theme_override_styles/fill = SubResource",
            "theme_override_styles/background = SubResource",
            "show_percentage = false",
            "custom_minimum_size = Vector2",
        ):
            self.assertIn(needle, hud_scene)

        for needle in (
            "player_health_bar",
            "boss_health_bar",
            "boss_posture_bar",
            "player_health_bar.max_value",
            "player_health_bar.value",
            "boss_health_bar.max_value",
            "boss_health_bar.value",
            "boss_posture_bar.max_value",
            "boss_posture_bar.value",
        ):
            self.assertIn(needle, hud_script)

        for needle in (
            "PlayerHealthBar",
            "BossHealthBar",
            "BossPostureBar",
            "set_health(3, 5)",
            "set_boss(\"Test Boss\", 4, 9, 3.0, 7.0)",
            "_assert_bar_values",
        ):
            self.assertIn(needle, runtime_smoke)

    def test_hud_supports_story_chapter_briefings_for_each_level(self):
        hud_scene = read("scenes/ui/hud.tscn")
        hud_script = read("scripts/ui/hud.gd")
        main_script = read("scripts/main/game_manager.gd")
        flow_smoke = read("tests/godot/flow_smoke.gd")

        for needle in (
            "ChapterPanel",
            "ChapterTitleLabel",
            "ChapterLocationLabel",
            "ChapterObjectiveLabel",
            "ChapterThreatLabel",
            "ChapterHintLabel",
        ):
            self.assertIn(needle, hud_scene)

        for needle in (
            "func show_chapter_briefing",
            "func hide_chapter_briefing",
            "chapter_panel",
            "chapter_title_label",
            "chapter_objective_label",
            "chapter_threat_label",
        ):
            self.assertIn(needle, hud_script)

        for needle in (
            "LEVEL_BRIEFING",
            "LEVEL_BRIEFINGS",
            "Broken Mountain Village",
            "Cursed Mountain Shrine",
            "Neon Ukiyo-e Castle Night",
            "Bandit Captain",
            "Shrine Guardian",
            "Cursed Warlord",
            "func confirm_level_briefing",
            "func _show_level_briefing",
            "hud.show_chapter_briefing",
        ):
            self.assertIn(needle, main_script)

        for needle in (
            "confirm_level_briefing()",
            "ChapterPanel",
            "LEVEL_BRIEFING",
        ):
            self.assertIn(needle, flow_smoke)

    def test_release_export_configuration_is_documented(self):
        export_path = ROOT / "export_presets.cfg"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        self.assertTrue(export_path.exists(), "export_presets.cfg should exist")
        self.assertTrue(release_path.exists(), "docs/release/release_checklist.md should exist")

        export_config = export_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        gitignore = read(".gitignore")

        for needle in (
            'name="Windows Desktop"',
            'platform="Windows Desktop"',
            'export_path="builds/windows/samurai_vertical_slice.exe"',
            'export_filter="all_resources"',
        ):
            self.assertIn(needle, export_config)

        for needle in (
            "# Release Checklist",
            "Godot_v4.6.3-stable_win64_console.exe",
            "export_presets.cfg",
            "builds/windows/samurai_vertical_slice.exe",
            "Manual QA",
            "Store Page Assets",
            "Known Non-Goals",
        ):
            self.assertIn(needle, release_doc)

        self.assertIn("builds/", gitignore)

    def test_godot_runtime_smoke_gate_is_documented(self):
        smoke_path = ROOT / "tests" / "godot" / "runtime_smoke.gd"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        self.assertTrue(smoke_path.exists(), "tests/godot/runtime_smoke.gd should exist")

        smoke_script = smoke_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")

        for needle in (
            "extends SceneTree",
            "res://scenes/main.tscn",
            "res://scenes/ui/hud.tscn",
            "res://scenes/levels/demo_level_01.tscn",
            "res://scenes/levels/demo_level_02.tscn",
            "res://scenes/levels/demo_level_03.tscn",
            "BossArenaTrigger",
            "BossGate",
            "boss_defeated",
            "quit(1)",
            "quit(0)",
        ):
            self.assertIn(needle, smoke_script)

        for doc in (qa_doc, release_doc):
            self.assertIn("tests/godot/runtime_smoke.gd", doc)
            self.assertIn("--script tests/godot/runtime_smoke.gd", doc)

    def test_godot_flow_smoke_gate_is_documented(self):
        smoke_path = ROOT / "tests" / "godot" / "flow_smoke.gd"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        self.assertTrue(smoke_path.exists(), "tests/godot/flow_smoke.gd should exist")

        smoke_script = smoke_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")

        for needle in (
            "extends SceneTree",
            "res://scenes/main.tscn",
            "start_game()",
            "pause_game()",
            "resume_game()",
            "open_settings()",
            "open_controls()",
            "open_credits()",
            "_on_level_completed",
            "show_final_victory()",
            "GameState.VICTORY",
            "ResultArt",
            "quit(1)",
            "quit(0)",
        ):
            self.assertIn(needle, smoke_script)

        for doc in (qa_doc, release_doc):
            self.assertIn("tests/godot/flow_smoke.gd", doc)
            self.assertIn("--script tests/godot/flow_smoke.gd", doc)

    def test_godot_combat_smoke_gate_is_documented(self):
        smoke_path = ROOT / "tests" / "godot" / "combat_smoke.gd"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        self.assertTrue(smoke_path.exists(), "tests/godot/combat_smoke.gd should exist")

        smoke_script = smoke_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")

        for needle in (
            "extends SceneTree",
            "res://scenes/characters/main_character.tscn",
            "res://scenes/enemies/basic_guard.tscn",
            "res://scenes/enemies/ashigaru_spearman.tscn",
            "res://scenes/enemies/bandit_captain.tscn",
            "start_guard()",
            "take_hit(",
            "parry(",
            "can_be_executed()",
            "execute(",
            "start_boss_fight()",
            "boss_defeated",
            "Combat smoke passed",
            "quit(1)",
            "quit(0)",
        ):
            self.assertIn(needle, smoke_script)

        for doc in (qa_doc, release_doc):
            self.assertIn("tests/godot/combat_smoke.gd", doc)
            self.assertIn("--script tests/godot/combat_smoke.gd", doc)

    def test_godot_settings_smoke_gate_is_documented(self):
        smoke_path = ROOT / "tests" / "godot" / "settings_smoke.gd"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        ship_check_path = ROOT / "tools" / "run_ship_checks.ps1"
        self.assertTrue(smoke_path.exists(), "tests/godot/settings_smoke.gd should exist")

        smoke_script = smoke_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        ship_check = ship_check_path.read_text(encoding="utf-8")

        for needle in (
            "extends SceneTree",
            "res://scripts/main/settings_manager.gd",
            "res://scenes/ui/settings_menu.tscn",
            "set_master_volume",
            "set_music_volume",
            "set_sfx_volume",
            "set_fullscreen",
            "set_camera_shake",
            "set_screen_flash",
            "load_settings()",
            "refresh_from_settings()",
            "Settings smoke passed",
            "quit(1)",
            "quit(0)",
        ):
            self.assertIn(needle, smoke_script)

        for doc in (qa_doc, release_doc, ship_check):
            self.assertIn("tests/godot/settings_smoke.gd", doc)
            self.assertIn("--script tests/godot/settings_smoke.gd", doc)

    def test_godot_progression_smoke_gate_is_documented(self):
        smoke_path = ROOT / "tests" / "godot" / "progression_smoke.gd"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        audit_path = ROOT / "docs" / "release" / "completion_audit.md"
        ship_check_path = ROOT / "tools" / "run_ship_checks.ps1"
        self.assertTrue(smoke_path.exists(), "tests/godot/progression_smoke.gd should exist")

        smoke_script = smoke_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        audit_doc = audit_path.read_text(encoding="utf-8")
        ship_check = ship_check_path.read_text(encoding="utf-8")

        for needle in (
            "extends SceneTree",
            "res://scenes/levels/demo_level_01.tscn",
            "res://scenes/levels/demo_level_02.tscn",
            "res://scenes/levels/demo_level_03.tscn",
            "BossArenaTrigger",
            "BossGate",
            "_on_boss_arena_body_entered",
            "_on_boss_defeated",
            "_on_exit_body_entered",
            "level_completed",
            "boss_defeated",
            "Progression smoke passed",
            "quit(1)",
            "quit(0)",
        ):
            self.assertIn(needle, smoke_script)

        for doc in (qa_doc, release_doc, audit_doc, ship_check):
            self.assertIn("tests/godot/progression_smoke.gd", doc)
            self.assertIn("--script tests/godot/progression_smoke.gd", doc)

    def test_godot_route_playtest_audit_gate_is_documented(self):
        audit_script_path = ROOT / "tests" / "godot" / "route_playtest_audit.gd"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        completion_path = ROOT / "docs" / "release" / "completion_audit.md"
        ship_check_path = ROOT / "tools" / "run_ship_checks.ps1"
        self.assertTrue(audit_script_path.exists(), "tests/godot/route_playtest_audit.gd should exist")

        audit_script = audit_script_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        completion_doc = completion_path.read_text(encoding="utf-8")
        ship_check = ship_check_path.read_text(encoding="utf-8")

        for needle in (
            "extends SceneTree",
            "res://scenes/levels/demo_level_01.tscn",
            "res://scenes/levels/demo_level_02.tscn",
            "res://scenes/levels/demo_level_03.tscn",
            "RouteSegment",
            "BossArenaTrigger",
            "BossGate",
            "Exit",
            "Checkpoint",
            "HealthPickup",
            "Spike",
            "BanditCaptain",
            "ShrineGuardian",
            "CursedWarlord",
            "minimum_regular_enemies",
            "expected_boss_name",
            "Route playtest audit passed",
            "quit(1)",
            "quit(0)",
        ):
            self.assertIn(needle, audit_script)

        for doc in (qa_doc, release_doc, completion_doc, ship_check):
            self.assertIn("tests/godot/route_playtest_audit.gd", doc)
            self.assertIn("--script tests/godot/route_playtest_audit.gd", doc)

    def test_one_command_ship_check_script_is_documented(self):
        script_path = ROOT / "tools" / "run_ship_checks.ps1"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        self.assertTrue(script_path.exists(), "tools/run_ship_checks.ps1 should exist")

        script = script_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        gitignore = read(".gitignore")

        for needle in (
            "param(",
            "$GodotPath",
            "$PythonPath",
            "IncludeExport",
            "Invoke-PackageSmoke",
            "PYTHONDONTWRITEBYTECODE",
            "unittest discover -s tests",
            "--script tests/godot/runtime_smoke.gd",
            "--script tests/godot/flow_smoke.gd",
            "--script tests/godot/combat_smoke.gd",
            "--script tests/godot/settings_smoke.gd",
            "--script tests/godot/progression_smoke.gd",
            "--export-release",
            "--quit-after",
            "export templates",
            "SCRIPT ERROR|ERROR:|WARNING:",
            ".cache/ship_check_appdata",
            "Invoke-GodotWithTemporaryAppData",
            "Godot Windows export",
            "Copy-GodotExportTemplates",
            "export_templates",
            "Copy-Item",
            "'Godot\\feature_profiles'",
            "'Godot\\app_userdata'",
        ):
            self.assertIn(needle, script)

        for doc in (qa_doc, release_doc):
            self.assertIn("tools/run_ship_checks.ps1", doc)
            self.assertIn("-IncludeExport", doc)

        self.assertIn(".cache/", gitignore)

    def test_optional_visual_smoke_capture_is_documented(self):
        script_path = ROOT / "tools" / "run_ship_checks.ps1"
        qa_path = ROOT / "docs" / "qa" / "ship_test_routine.md"
        release_path = ROOT / "docs" / "release" / "release_checklist.md"
        audit_path = ROOT / "docs" / "release" / "completion_audit.md"
        self.assertTrue(script_path.exists(), "tools/run_ship_checks.ps1 should exist")

        script = script_path.read_text(encoding="utf-8")
        qa_doc = qa_path.read_text(encoding="utf-8")
        release_doc = release_path.read_text(encoding="utf-8")
        audit_doc = audit_path.read_text(encoding="utf-8")

        for needle in (
            "IncludeVisualSmoke",
            "VisualSmokePath",
            "Invoke-VisualSmoke",
            "Invoke-VisualSmokeCapture",
            "--write-movie",
            "--quit-after",
            ".cache/visual_smoke/main_menu.png",
            ".cache/visual_smoke/level_01.png",
            ".cache/visual_smoke/level_02.png",
            ".cache/visual_smoke/level_03.png",
            "res://scenes/levels/demo_level_01.tscn",
            "res://scenes/levels/demo_level_02.tscn",
            "res://scenes/levels/demo_level_03.tscn",
            "main_menu00000000.png",
            "level_0100000000.png",
            "level_0200000000.png",
            "level_0300000000.png",
            "Godot visual smoke",
            "VisualSmokeFailurePattern",
        ):
            self.assertIn(needle, script)

        for doc in (qa_doc, release_doc, audit_doc):
            self.assertIn("-IncludeVisualSmoke", doc)
            self.assertIn(".cache/visual_smoke/main_menu00000000.png", doc)
            self.assertIn(".cache/visual_smoke/level_0100000000.png", doc)
            self.assertIn(".cache/visual_smoke/level_0200000000.png", doc)
            self.assertIn(".cache/visual_smoke/level_0300000000.png", doc)
            self.assertIn("renderer teardown warnings", doc)

    def test_completion_audit_tracks_ship_readiness_and_blockers(self):
        audit_path = ROOT / "docs" / "release" / "completion_audit.md"
        self.assertTrue(audit_path.exists(), "docs/release/completion_audit.md should exist")

        audit = audit_path.read_text(encoding="utf-8")
        for needle in (
            "Ship Readiness Audit",
            "three 3-5 minute handcrafted stages",
            "boss encounter",
            "generated raster assets",
            "tools/run_ship_checks.ps1",
            "Export-inclusive gate",
            "Package smoke",
            "Manual full playthrough",
            "Not yet final-shippable",
        ):
            self.assertIn(needle, audit)

    def test_three_levels_have_ship_pacing_scale_and_encounter_density(self):
        expected = {
            "scenes/levels/demo_level_01.tscn": {
                "exit": 5200.0,
                "boss": ("BanditCaptain", 4800.0),
                "regular_enemies": 10,
                "spearmen": 0,
                "checkpoints": 3,
                "pickups": 3,
                "platforms": 12,
            },
            "scenes/levels/demo_level_02.tscn": {
                "exit": 6400.0,
                "boss": ("ShrineGuardian", 5800.0),
                "regular_enemies": 12,
                "spearmen": 4,
                "checkpoints": 3,
                "pickups": 3,
                "platforms": 13,
            },
            "scenes/levels/demo_level_03.tscn": {
                "exit": 7600.0,
                "boss": ("CursedWarlord", 7000.0),
                "regular_enemies": 14,
                "spearmen": 5,
                "checkpoints": 3,
                "pickups": 4,
                "platforms": 14,
            },
        }

        for scene_path, contract in expected.items():
            scene = read(scene_path)
            boss_name, min_boss_x = contract["boss"]
            guard_count = len(re.findall(r'instance=ExtResource\("3_guard"\)', scene))
            spearman_count = len(re.findall(r'instance=ExtResource\("13_spearman"\)', scene))
            checkpoint_count = len(re.findall(r'groups=\["checkpoints"\]', scene))
            pickup_count = len(re.findall(r'\[node name="HealthPickup', scene))
            platform_count = len(re.findall(r'\[node name="Platform[A-Z]"', scene))

            self.assertGreaterEqual(node_x(scene, "Exit"), contract["exit"], scene_path)
            self.assertGreaterEqual(node_x(scene, boss_name), min_boss_x, scene_path)
            self.assertGreaterEqual(guard_count + spearman_count, contract["regular_enemies"], scene_path)
            self.assertGreaterEqual(spearman_count, contract["spearmen"], scene_path)
            self.assertGreaterEqual(checkpoint_count, contract["checkpoints"], scene_path)
            self.assertGreaterEqual(pickup_count, contract["pickups"], scene_path)
            self.assertGreaterEqual(platform_count, contract["platforms"], scene_path)

    def test_level_one_has_bandit_captain_boss_contract(self):
        boss_script = read("scripts/enemies/bandit_captain.gd")
        boss_scene = read("scenes/enemies/bandit_captain.tscn")
        level_scene = read("scenes/levels/demo_level_01.tscn")
        level_script = read("scripts/levels/demo_level.gd")
        hud_script = read("scripts/ui/hud.gd")
        hud_scene = read("scenes/ui/hud.tscn")
        manifest = read("assets/generated/manifest.md")

        for needle in (
            "class_name BanditCaptain",
            "signal boss_defeated",
            "func start_boss_fight",
            "func apply_posture_damage",
            "func can_be_executed",
            "func execute",
            "phase",
            "enum AttackState",
            "TELEGRAPH",
            "ACTIVE",
            "RECOVERY",
            "func begin_attack",
            "func _set_attack_active",
        ):
            self.assertIn(needle, boss_script)

        for needle in (
            "res://scripts/enemies/bandit_captain.gd",
            "res://scripts/combat/posture.gd",
            "res://scripts/combat/health.gd",
            "res://assets/generated/characters/bandit_captain.png",
            '[node name="BanditCaptain"',
            '[node name="BossSprite"',
            '[node name="Posture"',
            '[node name="Telegraph"',
        ):
            self.assertIn(needle, boss_scene)

        self.assertIn("res://scenes/enemies/bandit_captain.tscn", level_scene)
        self.assertIn('[node name="BanditCaptain"', level_scene)
        self.assertIn('[node name="BossArenaTrigger"', level_scene)
        self.assertIn('[node name="BossGate"', level_scene)
        self.assertIn("func _on_boss_arena_body_entered", level_script)
        self.assertIn("func _on_boss_defeated", level_script)
        self.assertIn("func set_boss", hud_script)
        self.assertIn("func clear_boss", hud_script)
        self.assertIn("BossPanel", hud_scene)
        self.assertIn("BossHealthLabel", hud_scene)
        self.assertIn("BossPostureLabel", hud_scene)
        self.assertIn("Bandit Captain boss sprite", manifest)
        self.assertIn("assets/generated/characters/bandit_captain.png", manifest)

    def test_level_two_has_shrine_guardian_boss_contract(self):
        for path in (
            "scripts/enemies/shrine_guardian.gd",
            "scenes/enemies/shrine_guardian.tscn",
        ):
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")

        boss_script = read("scripts/enemies/shrine_guardian.gd")
        boss_scene = read("scenes/enemies/shrine_guardian.tscn")
        level_scene = read("scenes/levels/demo_level_02.tscn")
        level_script = read("scripts/levels/demo_level.gd")
        manifest = read("assets/generated/manifest.md")

        for needle in (
            "class_name ShrineGuardian",
            "extends BanditCaptain",
            "boss_display_name",
            "Shrine Guardian",
            "telegraph_time",
            "contact_damage",
        ):
            self.assertIn(needle, boss_script)

        for needle in (
            "res://scripts/enemies/shrine_guardian.gd",
            "res://scripts/combat/posture.gd",
            "res://scripts/combat/health.gd",
            "res://assets/generated/characters/shrine_guardian.png",
            '[node name="ShrineGuardian"',
            '[node name="BossSprite"',
            '[node name="Telegraph"',
        ):
            self.assertIn(needle, boss_scene)

        self.assertIn("res://scenes/enemies/shrine_guardian.tscn", level_scene)
        self.assertIn('[node name="ShrineGuardian"', level_scene)
        self.assertIn('[node name="BossArenaTrigger"', level_scene)
        self.assertIn('[node name="BossGate"', level_scene)
        self.assertIn("boss_display_name", level_script)
        self.assertIn("Shrine Guardian boss sprite", manifest)
        self.assertIn("assets/generated/characters/shrine_guardian.png", manifest)

    def test_level_three_has_cursed_warlord_final_boss_contract(self):
        for path in (
            "scripts/enemies/cursed_warlord.gd",
            "scenes/enemies/cursed_warlord.tscn",
        ):
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")

        boss_script = read("scripts/enemies/cursed_warlord.gd")
        boss_scene = read("scenes/enemies/cursed_warlord.tscn")
        level_scene = read("scenes/levels/demo_level_03.tscn")
        level_script = read("scripts/levels/demo_level.gd")
        manifest = read("assets/generated/manifest.md")

        for needle in (
            "class_name CursedWarlord",
            "extends BanditCaptain",
            "boss_display_name",
            "Cursed Warlord",
            "phase_two_speed",
            "contact_damage",
        ):
            self.assertIn(needle, boss_script)

        for needle in (
            "res://scripts/enemies/cursed_warlord.gd",
            "res://scripts/combat/posture.gd",
            "res://scripts/combat/health.gd",
            "res://assets/generated/characters/cursed_warlord.png",
            '[node name="CursedWarlord"',
            '[node name="BossSprite"',
            '[node name="Telegraph"',
        ):
            self.assertIn(needle, boss_scene)

        self.assertIn("res://scenes/enemies/cursed_warlord.tscn", level_scene)
        self.assertIn('[node name="CursedWarlord"', level_scene)
        self.assertIn('[node name="BossArenaTrigger"', level_scene)
        self.assertIn('[node name="BossGate"', level_scene)
        self.assertIn("boss_display_name", level_script)
        self.assertIn("Cursed Warlord boss sprite", manifest)
        self.assertIn("assets/generated/characters/cursed_warlord.png", manifest)

    def test_level_one_uses_generated_village_art(self):
        level_scene = read("scenes/levels/demo_level_01.tscn")
        start_menu_scene = read("scenes/ui/start_menu.tscn")
        manifest = read("assets/generated/manifest.md")

        generated_assets = (
            "res://assets/generated/levels/level_01/broken_village_background.png",
            "res://assets/generated/props/level_01/crops/prop_01.png",
            "res://assets/generated/props/level_01/crops/prop_02.png",
            "res://assets/generated/props/level_01/crops/prop_04.png",
            "res://assets/generated/props/level_01/crops/prop_05.png",
            "res://assets/generated/props/level_01/crops/prop_06.png",
            "res://assets/generated/props/level_01/crops/prop_08.png",
            "res://assets/generated/props/level_01/crops/prop_09.png",
            "res://assets/generated/props/level_01/crops/prop_10.png",
            "res://assets/generated/props/level_01/crops/prop_11.png",
        )
        for asset in generated_assets:
            self.assertIn(asset, level_scene)

        for node_name in (
            "VillageGateProp",
            "CheckpointBannerProp",
            "BossBannerProp",
            "FencePropA",
            "FencePropB",
            "StoneLanternProp",
            "GeneratedEdge",
        ):
            self.assertIn(node_name, level_scene)

        self.assertIn("res://assets/generated/levels/level_01/broken_village_background.png", start_menu_scene)
        self.assertIn("BackdropShade", start_menu_scene)
        self.assertIn("Broken Mountain Village playable background", manifest)
        self.assertIn("Broken Mountain Village village gate crop", manifest)

    def test_all_three_levels_use_generated_backdrops(self):
        expected = {
            "scenes/levels/demo_level_01.tscn": "res://assets/generated/levels/level_01/broken_village_background.png",
            "scenes/levels/demo_level_02.tscn": "res://assets/generated/levels/level_02/cursed_shrine_background.png",
            "scenes/levels/demo_level_03.tscn": "res://assets/generated/levels/level_03/neon_castle_background.png",
        }
        for scene_path, backdrop in expected.items():
            scene_text = read(scene_path)
            self.assertIn(backdrop, scene_text, f"{scene_path} missing generated backdrop")
            self.assertIn('[node name="StartBackdrop"', scene_text, f"{scene_path} missing generated start backdrop")

        manifest = read("assets/generated/manifest.md")
        self.assertIn("Cursed Mountain Shrine playable background", manifest)
        self.assertIn("Neon Ukiyo-e Castle Night playable background", manifest)

    def test_all_three_levels_have_generated_platform_dressing(self):
        level_script = read("scripts/levels/demo_level.gd")
        for needle in (
            "platform_dressing_texture_paths",
            "func _dress_platforms",
            "func _dress_ground",
            "GeneratedEdge",
            "GroundDressing",
            "Sprite2D.new",
        ):
            self.assertIn(needle, level_script)

        generated_platform_assets_by_scene = {
            "scenes/levels/demo_level_01.tscn": (
                "res://assets/generated/props/level_01/crops/prop_09.png",
                "res://assets/generated/props/level_01/crops/prop_10.png",
                "res://assets/generated/props/level_01/crops/prop_11.png",
            ),
            "scenes/levels/demo_level_02.tscn": (
                "res://assets/generated/props/level_02/platforms/shrine_platform_edge.png",
                "res://assets/generated/props/level_02/platforms/shrine_ground_edge.png",
            ),
            "scenes/levels/demo_level_03.tscn": (
                "res://assets/generated/props/level_03/platforms/castle_platform_edge.png",
                "res://assets/generated/props/level_03/platforms/castle_ground_edge.png",
            ),
        }
        for scene_path, generated_platform_assets in generated_platform_assets_by_scene.items():
            scene = read(scene_path)
            self.assertIn("platform_dressing_texture_paths", scene, scene_path)
            for asset in generated_platform_assets:
                self.assertIn(asset, scene, scene_path)

    def test_later_levels_use_theme_specific_generated_platform_dressing(self):
        level_two = read("scenes/levels/demo_level_02.tscn")
        level_three = read("scenes/levels/demo_level_03.tscn")
        manifest = read("assets/generated/manifest.md")

        level_two_assets = (
            "res://assets/generated/props/level_02/platforms/shrine_platform_edge.png",
            "res://assets/generated/props/level_02/platforms/shrine_ground_edge.png",
        )
        level_three_assets = (
            "res://assets/generated/props/level_03/platforms/castle_platform_edge.png",
            "res://assets/generated/props/level_03/platforms/castle_ground_edge.png",
        )

        for asset in level_two_assets:
            self.assertIn(asset, level_two)
            self.assertIn(asset.replace("res://", ""), manifest)
        for asset in level_three_assets:
            self.assertIn(asset, level_three)
            self.assertIn(asset.replace("res://", ""), manifest)

        self.assertNotIn("res://assets/generated/props/level_01/crops/prop_09.png", level_two)
        self.assertNotIn("res://assets/generated/props/level_01/crops/prop_09.png", level_three)

    def test_later_level_platform_dressing_assets_have_transparency(self):
        for path in (
            "assets/generated/props/level_02/platforms/shrine_platform_edge.png",
            "assets/generated/props/level_02/platforms/shrine_ground_edge.png",
            "assets/generated/props/level_03/platforms/castle_platform_edge.png",
            "assets/generated/props/level_03/platforms/castle_ground_edge.png",
        ):
            with Image.open(ROOT / path) as image:
                self.assertEqual("RGBA", image.mode, f"{path} should be an alpha PNG, not a rectangular backdrop strip")
                alpha = image.getchannel("A")
                min_alpha, max_alpha = alpha.getextrema()
                transparent_pixels = sum(1 for value in alpha.tobytes() if value <= 8)
                transparent_ratio = transparent_pixels / float(image.width * image.height)
                self.assertLessEqual(min_alpha, 8, f"{path} should have transparent empty areas")
                self.assertGreaterEqual(transparent_ratio, 0.35, f"{path} should not keep a rectangular backdrop matte")
                self.assertGreaterEqual(max_alpha, 245, f"{path} should retain opaque playable edge pixels")

    def test_all_three_levels_soften_graybox_ground_visuals(self):
        for scene_path in (
            "scenes/levels/demo_level_01.tscn",
            "scenes/levels/demo_level_02.tscn",
            "scenes/levels/demo_level_03.tscn",
        ):
            scene = read(scene_path)
            self.assertIn('[node name="GroundVisual" type="Polygon2D" parent="Ground"]', scene, scene_path)
            self.assertNotRegex(
                scene,
                r'GroundVisual" type="Polygon2D" parent="Ground"\]\s+color = Color\([^)]*, 1\)',
                f"{scene_path} should keep collision ground subordinate to generated dressing art",
            )

    def test_collision_backing_visuals_stay_subordinate_to_generated_art(self):
        for scene_path in (
            "scenes/levels/demo_level_01.tscn",
            "scenes/levels/demo_level_02.tscn",
            "scenes/levels/demo_level_03.tscn",
        ):
            scene = read(scene_path)
            self.assertLessEqual(
                polygon_visual_alpha(scene, r'\[node name="GroundVisual" type="Polygon2D" parent="Ground"'),
                0.06,
                f"{scene_path} ground backing should not read as a graybox slab in visual smoke",
            )
            for platform_name in re.findall(r'\[node name="(Platform[A-Z])" type="StaticBody2D"', scene):
                self.assertLessEqual(
                    polygon_visual_alpha(
                        scene,
                        rf'\[node name="Visual" type="Polygon2D" parent="{re.escape(platform_name)}"',
                    ),
                    0.06,
                    f"{scene_path} {platform_name} backing should stay behind generated edge art",
                )

    def test_level_collision_extents_match_visible_play_space(self):
        for scene_path in (
            "scenes/levels/demo_level_01.tscn",
            "scenes/levels/demo_level_02.tscn",
            "scenes/levels/demo_level_03.tscn",
        ):
            scene = read(scene_path)
            player_x, _player_y = node_position(scene, "Player")
            ground_x, _ground_y = node_position(scene, "Ground")
            ground_width = rectangle_shape_width(scene, "GroundShape")
            ground_left = ground_x - ground_width * 0.5

            self.assertGreaterEqual(
                ground_left,
                player_x - 96.0,
                f"{scene_path} ground should not create a long invisible walkable shelf left of spawn",
            )

        scene = read("scenes/levels/demo_level_01.tscn")
        resource_paths = ext_resource_paths(scene)
        platform_width = rectangle_shape_width(scene, "PlatformShape")
        for platform_name in re.findall(r'\[node name="(Platform[A-Z])" type="StaticBody2D"', scene):
            edge_block = node_block(scene, "GeneratedEdge", platform_name)
            visual_width = sprite_width_from_block(edge_block, resource_paths)
            self.assertGreaterEqual(
                visual_width,
                platform_width * 0.95,
                f"demo_level_01 {platform_name} visible edge is narrower than its collision shape",
            )
            self.assertLessEqual(
                visual_width,
                platform_width * 1.15,
                f"demo_level_01 {platform_name} visible edge is much wider than its collision shape",
            )

    def test_levels_recover_player_after_falling_below_route(self):
        level_script = read("scripts/levels/demo_level.gd")
        for expected_source in (
            "@export var fall_recovery_y",
            "func _physics_process",
            "global_position.y > fall_recovery_y",
            "respawn_at_checkpoint",
        ):
            self.assertIn(expected_source, level_script)

    def test_playable_interactables_use_generated_art_not_primary_polygons(self):
        interactable_assets = (
            "assets/generated/interactables/health_pickup.png",
            "assets/generated/interactables/spike_hazard.png",
            "assets/generated/interactables/boss_gate_seal_red.png",
            "assets/generated/interactables/boss_gate_seal_cyan.png",
            "assets/generated/interactables/boss_gate_seal_magenta.png",
        )
        for path in interactable_assets:
            self.assertTrue((ROOT / path).exists(), f"{path} should exist")
            with Image.open(ROOT / path) as image:
                self.assertEqual("RGBA", image.mode, f"{path} should be alpha PNG generated art")
                alpha = image.getchannel("A")
                min_alpha, max_alpha = alpha.getextrema()
                transparent_pixels = sum(1 for value in alpha.tobytes() if value <= 8)
                transparent_ratio = transparent_pixels / float(image.width * image.height)
                self.assertLessEqual(min_alpha, 8, f"{path} should have a transparent cutout background")
                self.assertGreaterEqual(transparent_ratio, 0.20, f"{path} should not be a solid rectangle")
                self.assertGreaterEqual(max_alpha, 245, f"{path} should keep opaque readable art")

        expected_gate_art = {
            "scenes/levels/demo_level_01.tscn": "res://assets/generated/interactables/boss_gate_seal_red.png",
            "scenes/levels/demo_level_02.tscn": "res://assets/generated/interactables/boss_gate_seal_cyan.png",
            "scenes/levels/demo_level_03.tscn": "res://assets/generated/interactables/boss_gate_seal_magenta.png",
        }
        for scene_path, gate_art in expected_gate_art.items():
            scene = read(scene_path)
            for asset in (
                "res://assets/generated/interactables/health_pickup.png",
                "res://assets/generated/interactables/spike_hazard.png",
                gate_art,
            ):
                self.assertIn(asset, scene, f"{scene_path} missing {asset}")

            pickup_count = len(re.findall(r'\[node name="HealthPickup', scene))
            spike_count = len(re.findall(r'\[node name="Spike[A-Z]"', scene))
            pickup_art_count = len(re.findall(r'\[node name="GeneratedArt" type="Sprite2D" parent="HealthPickup', scene))
            spike_art_count = len(re.findall(r'\[node name="GeneratedArt" type="Sprite2D" parent="Spike', scene))
            self.assertEqual(pickup_count, pickup_art_count, f"{scene_path} pickups need generated art children")
            self.assertEqual(spike_count, spike_art_count, f"{scene_path} spikes need generated art children")
            self.assertIn('[node name="SealArt" type="Sprite2D" parent="BossGate"]', scene, scene_path)

            for parent in (*re.findall(r'\[node name="(HealthPickup[A-Z])"', scene), *re.findall(r'\[node name="(Spike[A-Z])"', scene)):
                self.assertLessEqual(
                    polygon_visual_alpha(scene, rf'\[node name="Visual" type="Polygon2D" parent="{re.escape(parent)}"'),
                    0.12,
                    f"{scene_path} {parent} polygon should be only a faint gameplay backing",
                )
            self.assertLessEqual(
                polygon_visual_alpha(scene, r'\[node name="Visual" type="Polygon2D" parent="BossGate"'),
                0.12,
                f"{scene_path} BossGate polygon should not be the primary gate art",
            )

        manifest = read("assets/generated/manifest.md")
        for needle in (
            "Health pickup charm",
            "Spike hazard stakes",
            "Boss gate seal variants",
            "assets/generated/interactables/health_pickup.png",
            "assets/generated/interactables/spike_hazard.png",
            "assets/generated/interactables/boss_gate_seal_red.png",
        ):
            self.assertIn(needle, manifest)

    def test_ui_scenes_contain_expected_controls(self):
        scenes = {
            "scenes/ui/start_menu.tscn": ("StartButton", "SettingsButton", "ControlsButton", "CreditsButton", "QuitButton"),
            "scenes/ui/pause_menu.tscn": (
                "ResumeButton",
                "CheckpointButton",
                "RestartLevelButton",
                "SettingsButton",
                "MainMenuButton",
            ),
            "scenes/ui/settings_menu.tscn": (
                "MasterSlider",
                "MusicSlider",
                "SfxSlider",
                "FullscreenToggle",
                "CameraShakeToggle",
                "ScreenFlashToggle",
                "BackButton",
            ),
            "scenes/ui/controls_menu.tscn": ("ControlsText", "BackButton"),
            "scenes/ui/credits_menu.tscn": ("CreditsText", "BackButton"),
        }

        for path, needles in scenes.items():
            source = read(path)
            for needle in needles:
                self.assertIn(needle, source, f"{path} missing {needle}")

    def test_no_res_references_are_missing_after_ship_shell_changes(self):
        checked_files = [
            *ROOT.rglob("*.gd"),
            *ROOT.rglob("*.tscn"),
            *ROOT.rglob("*.tres"),
            ROOT / "project.godot",
        ]
        missing = []
        for path in checked_files:
            if ".godot" in path.parts or ".superpowers" in path.parts:
                continue
            source = path.read_text(encoding="utf-8")
            for match in re.findall(r'res://[^"\s,)]+', source):
                target = ROOT / match.removeprefix("res://")
                if not target.exists():
                    missing.append((str(path.relative_to(ROOT)), match))

        self.assertEqual([], missing)


if __name__ == "__main__":
    unittest.main()
