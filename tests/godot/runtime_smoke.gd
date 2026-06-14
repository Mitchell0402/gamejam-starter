extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await _check_scene(
			"res://scenes/main.tscn",
		[
			"SettingsManager",
			"LevelRoot",
			"CanvasLayer/HUD",
			"CanvasLayer/StartMenu",
			"CanvasLayer/PauseMenu",
			"CanvasLayer/SettingsMenu",
			"CanvasLayer/ControlsMenu",
			"CanvasLayer/Fade",
		]
	)
	await _check_scene(
		"res://scenes/ui/hud.tscn",
		[
			"MarginContainer",
			"MarginContainer/VBoxContainer/PlayerHealthBar",
			"BossPanel",
			"BossPanel/VBoxContainer/BossHealthBar",
			"BossPanel/VBoxContainer/BossPostureBar",
			"CenterContainer",
			"ResultArt",
			"ResultArt/VictoryKeyArt",
			"ResultArt/DefeatKeyArt",
		]
	)
	await _check_hud_bars()
	await _check_level("res://scenes/levels/demo_level_01.tscn", "BanditCaptain", 5, 0)
	await _check_level("res://scenes/levels/demo_level_02.tscn", "ShrineGuardian", 6, 2)
	await _check_level("res://scenes/levels/demo_level_03.tscn", "CursedWarlord", 8, 3)

	if failures.size() > 0:
		for failure: String in failures:
			push_error(failure)
		quit(1)
	else:
		print("Runtime smoke passed: main shell, HUD, and three levels instantiate with required ship nodes.")
		quit(0)


func _check_scene(scene_path: String, required_paths: Array[String]) -> Node:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		_fail(scene_path, "failed to load PackedScene")
		return null

	var instance := packed.instantiate()
	if instance == null:
		_fail(scene_path, "failed to instantiate")
		return null

	root.add_child(instance)
	await process_frame

	for required_path: String in required_paths:
		if instance.get_node_or_null(NodePath(required_path)) == null:
			_fail(scene_path, "missing required node " + required_path)

	root.remove_child(instance)
	instance.queue_free()
	await process_frame
	return instance


func _check_hud_bars() -> void:
	var packed := load("res://scenes/ui/hud.tscn") as PackedScene
	if packed == null:
		_fail("res://scenes/ui/hud.tscn", "failed to load PackedScene for bar check")
		return

	var hud := packed.instantiate()
	if hud == null:
		_fail("res://scenes/ui/hud.tscn", "failed to instantiate for bar check")
		return

	root.add_child(hud)
	await process_frame

	hud.set_health(3, 5)
	_assert_bar_values(hud, "MarginContainer/VBoxContainer/PlayerHealthBar", 3.0, 5.0, "player health")

	hud.set_boss("Test Boss", 4, 9, 3.0, 7.0)
	_assert_bar_values(hud, "BossPanel/VBoxContainer/BossHealthBar", 4.0, 9.0, "boss health")
	_assert_bar_values(hud, "BossPanel/VBoxContainer/BossPostureBar", 3.0, 7.0, "boss posture")

	root.remove_child(hud)
	hud.queue_free()
	await process_frame


func _assert_bar_values(root_node: Node, node_path: String, expected_value: float, expected_max: float, label: String) -> void:
	var bar := root_node.get_node_or_null(NodePath(node_path)) as ProgressBar
	if bar == null:
		_fail("res://scenes/ui/hud.tscn", label + " bar is missing")
		return
	if not is_equal_approx(bar.value, expected_value):
		_fail("res://scenes/ui/hud.tscn", "%s bar value expected %.2f got %.2f" % [label, expected_value, bar.value])
	if not is_equal_approx(bar.max_value, expected_max):
		_fail("res://scenes/ui/hud.tscn", "%s bar max expected %.2f got %.2f" % [label, expected_max, bar.max_value])


func _check_level(scene_path: String, boss_name: String, min_enemy_count: int, min_spearman_count: int) -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		_fail(scene_path, "failed to load PackedScene")
		return

	var level := packed.instantiate()
	if level == null:
		_fail(scene_path, "failed to instantiate")
		return

	root.add_child(level)
	await process_frame

	var required_paths: Array[String] = [
		"Player",
		"Exit",
		"BossArenaTrigger",
		"BossGate",
		"CheckpointA",
		"CheckpointB",
		boss_name,
	]
	for required_path: String in required_paths:
		if level.get_node_or_null(NodePath(required_path)) == null:
			_fail(scene_path, "missing required node " + required_path)

	var boss := level.get_node_or_null(NodePath(boss_name))
	if boss == null:
		_fail(scene_path, "missing boss " + boss_name)
	elif not boss.has_signal("boss_defeated"):
		_fail(scene_path, boss_name + " does not expose boss_defeated")

	var enemy_count := 0
	var spearman_count := 0
	for node: Node in _walk(level):
		if node == boss:
			continue
		if node is BasicGuard:
			enemy_count += 1
		if node is AshigaruSpearman:
			spearman_count += 1

	if enemy_count < min_enemy_count:
		_fail(scene_path, "expected at least %d non-boss enemies, found %d" % [min_enemy_count, enemy_count])
	if spearman_count < min_spearman_count:
		_fail(scene_path, "expected at least %d spearmen, found %d" % [min_spearman_count, spearman_count])

	root.remove_child(level)
	level.queue_free()
	await process_frame


func _walk(node: Node) -> Array[Node]:
	var nodes: Array[Node] = [node]
	for child: Node in node.get_children():
		nodes.append_array(_walk(child))
	return nodes


func _fail(context: String, message: String) -> void:
	failures.append(context + ": " + message)
