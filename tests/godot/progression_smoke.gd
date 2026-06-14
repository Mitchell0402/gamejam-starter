extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await _check_level_progression("res://scenes/levels/demo_level_01.tscn", "BanditCaptain", 1)
	await _check_level_progression("res://scenes/levels/demo_level_02.tscn", "ShrineGuardian", 2)
	await _check_level_progression("res://scenes/levels/demo_level_03.tscn", "CursedWarlord", 3)
	await _finish()


func _check_level_progression(scene_path: String, boss_name: String, expected_level_number: int) -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		_fail(scene_path + ": failed to load PackedScene")
		return

	var level := packed.instantiate()
	if level == null:
		_fail(scene_path + ": failed to instantiate")
		return

	root.add_child(level)
	await _settle()
	_quiet_tree(level)

	var player := level.get_node_or_null("Player") as Node2D
	var trigger := level.get_node_or_null("BossArenaTrigger")
	var gate := level.get_node_or_null("BossGate") as StaticBody2D
	var exit := level.get_node_or_null("Exit") as Area2D
	var boss := level.get_node_or_null(NodePath(boss_name))
	if player == null:
		_fail(scene_path + ": missing Player")
	if trigger == null:
		_fail(scene_path + ": missing BossArenaTrigger")
	if gate == null:
		_fail(scene_path + ": missing BossGate")
	if exit == null:
		_fail(scene_path + ": missing Exit")
	if boss == null:
		_fail(scene_path + ": missing boss " + boss_name)
	if player == null or trigger == null or gate == null or exit == null or boss == null:
		_cleanup_level(level)
		return

	_assert_true(not gate.visible, scene_path + ": BossGate starts visually unlocked")
	_assert_true(_gate_collision_disabled(gate), scene_path + ": BossGate starts collision unlocked")
	_assert_true(boss.has_signal("boss_defeated"), scene_path + ": boss_defeated signal exists")
	_assert_true(level.has_signal("level_completed"), scene_path + ": level_completed signal exists")

	var boss_defeated_seen := [false]
	var completed_seen := [false]
	var completed_number := [0]
	boss.boss_defeated.connect(func() -> void: boss_defeated_seen[0] = true)
	level.level_completed.connect(func(level_number: int) -> void:
		completed_seen[0] = true
		completed_number[0] = level_number
	)

	level._on_boss_arena_body_entered(player)
	await _settle()
	_assert_true(bool(boss.get("fight_started")), scene_path + ": boss fight starts from BossArenaTrigger")
	_assert_true(gate.visible, scene_path + ": BossGate locks when boss starts")
	_assert_true(not _gate_collision_disabled(gate), scene_path + ": BossGate collision locks when boss starts")

	var boss_health = boss.get_node_or_null("Health")
	if boss_health == null:
		_fail(scene_path + ": boss Health node missing")
		_cleanup_level(level)
		return
	boss_health.apply_damage(maxi(int(boss_health.current_health), 1), player, Vector2.ZERO)
	await _settle()
	_assert_true(boss_defeated_seen[0], scene_path + ": boss_defeated fires after lethal boss damage")
	_assert_true(not gate.visible, scene_path + ": BossGate unlocks after _on_boss_defeated")
	_assert_true(_gate_collision_disabled(gate), scene_path + ": BossGate collision unlocks after _on_boss_defeated")
	await create_timer(0.5).timeout
	await _settle()

	level._on_exit_body_entered(player)
	await _settle()
	_assert_true(completed_seen[0], scene_path + ": Exit emits level_completed after boss route")
	_assert_equal(completed_number[0], expected_level_number, scene_path + ": level_completed emits the correct level number")
	_assert_true(bool(level.get("finished")), scene_path + ": level marks itself finished after Exit")

	_cleanup_level(level)
	await _settle()


func _gate_collision_disabled(gate: StaticBody2D) -> bool:
	var collision_shape := gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		_fail(str(gate.get_path()) + ": missing CollisionShape2D")
		return false
	return collision_shape.disabled


func _quiet_tree(node: Node) -> void:
	for child: Node in _walk(node):
		child.set_process(false)
		child.set_physics_process(false)
		child.set_process_unhandled_input(false)


func _walk(node: Node) -> Array[Node]:
	var nodes: Array[Node] = [node]
	for child: Node in node.get_children():
		nodes.append_array(_walk(child))
	return nodes


func _cleanup_level(level: Node) -> void:
	if level.get_parent() != null:
		level.get_parent().remove_child(level)
	level.queue_free()


func _settle() -> void:
	await process_frame
	await process_frame


func _assert_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_fail("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures.append(message)


func _finish() -> void:
	if failures.size() > 0:
		for failure: String in failures:
			push_error(failure)
		quit(1)
	else:
		print("Progression smoke passed: each level locks the boss gate, defeats its boss, unlocks the gate, and emits level_completed from Exit.")
		quit(0)
