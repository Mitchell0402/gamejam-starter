extends SceneTree

class RouteSegment:
	var name := ""
	var from_x := 0.0
	var to_x := 0.0
	var minimum_span := 0.0

	func _init(segment_name: String, start_x: float, end_x: float, min_span: float) -> void:
		name = segment_name
		from_x = start_x
		to_x = end_x
		minimum_span = min_span

	func span() -> float:
		return to_x - from_x


var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await _audit_level("res://scenes/levels/demo_level_01.tscn", {
		"expected_boss_name": "BanditCaptain",
		"minimum_route_span": 5000.0,
		"minimum_regular_enemies": 10,
		"minimum_spearmen": 0,
		"minimum_platforms": 12,
		"minimum_checkpoints": 3,
		"minimum_pickups": 3,
		"minimum_spikes": 4,
	})
	await _audit_level("res://scenes/levels/demo_level_02.tscn", {
		"expected_boss_name": "ShrineGuardian",
		"minimum_route_span": 6200.0,
		"minimum_regular_enemies": 12,
		"minimum_spearmen": 4,
		"minimum_platforms": 13,
		"minimum_checkpoints": 3,
		"minimum_pickups": 3,
		"minimum_spikes": 4,
	})
	await _audit_level("res://scenes/levels/demo_level_03.tscn", {
		"expected_boss_name": "CursedWarlord",
		"minimum_route_span": 7400.0,
		"minimum_regular_enemies": 14,
		"minimum_spearmen": 5,
		"minimum_platforms": 14,
		"minimum_checkpoints": 3,
		"minimum_pickups": 4,
		"minimum_spikes": 5,
	})
	_finish()


func _audit_level(scene_path: String, requirements: Dictionary) -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		_fail(scene_path, "failed to load PackedScene")
		return

	var level := packed.instantiate()
	if level == null:
		_fail(scene_path, "failed to instantiate")
		return

	var expected_boss_name := String(requirements["expected_boss_name"])
	var player := level.get_node_or_null("Player") as Node2D
	var boss := level.get_node_or_null(NodePath(expected_boss_name)) as Node2D
	var boss_trigger := level.get_node_or_null("BossArenaTrigger") as Node2D
	var boss_gate := level.get_node_or_null("BossGate") as Node2D
	var exit := level.get_node_or_null("Exit") as Node2D

	if player == null:
		_fail(scene_path, "missing Player")
	if boss == null:
		_fail(scene_path, "missing " + expected_boss_name)
	if boss_trigger == null:
		_fail(scene_path, "missing BossArenaTrigger")
	if boss_gate == null:
		_fail(scene_path, "missing BossGate")
	if exit == null:
		_fail(scene_path, "missing Exit")
	if player == null or boss == null or boss_trigger == null or boss_gate == null or exit == null:
		level.free()
		return

	var checkpoints := _collect_prefix(level, "Checkpoint")
	var pickups := _collect_prefix(level, "HealthPickup")
	var spikes := _collect_prefix(level, "Spike")
	var platforms := _collect_prefix(level, "Platform")
	var regular_enemies := _collect_basic_guards(level, boss)
	var spearmen := _collect_spearmen(level)

	_assert_minimum(checkpoints.size(), int(requirements["minimum_checkpoints"]), scene_path, "Checkpoint count")
	_assert_minimum(pickups.size(), int(requirements["minimum_pickups"]), scene_path, "HealthPickup count")
	_assert_minimum(spikes.size(), int(requirements["minimum_spikes"]), scene_path, "Spike count")
	_assert_minimum(platforms.size(), int(requirements["minimum_platforms"]), scene_path, "Platform count")
	_assert_minimum(regular_enemies.size(), int(requirements["minimum_regular_enemies"]), scene_path, "regular enemy count")
	_assert_minimum(spearmen.size(), int(requirements["minimum_spearmen"]), scene_path, "Ashigaru Spearman count")

	_sort_by_x(checkpoints)
	_sort_by_x(pickups)
	_sort_by_x(spikes)
	_sort_by_x(platforms)
	_sort_by_x(regular_enemies)

	var route_span := exit.global_position.x - player.global_position.x
	_assert_minimum_float(route_span, float(requirements["minimum_route_span"]), scene_path, "player-to-Exit route span")
	_assert_order(player, boss_gate, scene_path, "Player comes before BossGate")
	_assert_order(boss_gate, boss_trigger, scene_path, "BossGate comes before BossArenaTrigger")
	_assert_order(boss_trigger, boss, scene_path, "BossArenaTrigger comes before boss")
	_assert_order(boss, exit, scene_path, "boss comes before Exit")

	if checkpoints.size() > 0:
		var segments: Array[RouteSegment] = [
			RouteSegment.new("start_to_first_checkpoint", player.global_position.x, checkpoints[0].global_position.x, 220.0),
			RouteSegment.new("last_checkpoint_to_boss_gate", checkpoints[checkpoints.size() - 1].global_position.x, boss_gate.global_position.x, 700.0),
			RouteSegment.new("boss_to_exit", boss.global_position.x, exit.global_position.x, 300.0),
		]
		for segment: RouteSegment in segments:
			_assert_minimum_float(segment.span(), segment.minimum_span, scene_path, "RouteSegment " + segment.name)
		_assert_order(checkpoints[0], boss_gate, scene_path, "first Checkpoint comes before BossGate")
		_assert_order(checkpoints[checkpoints.size() - 1], boss_gate, scene_path, "last Checkpoint comes before BossGate")

	_assert_nodes_before_x(regular_enemies, boss_trigger.global_position.x, scene_path, "regular enemies are placed before BossArenaTrigger")
	_assert_some_before_x(pickups, boss_gate.global_position.x, scene_path, "HealthPickup appears before BossGate")
	_assert_some_before_x(spikes, boss_gate.global_position.x, scene_path, "Spike appears before BossGate")

	level.free()


func _collect_prefix(root_node: Node, prefix: String) -> Array[Node2D]:
	var matches: Array[Node2D] = []
	for node: Node in _walk(root_node):
		if node is Node2D and node.name.begins_with(prefix):
			matches.append(node as Node2D)
	return matches


func _collect_basic_guards(root_node: Node, boss: Node) -> Array[Node2D]:
	var matches: Array[Node2D] = []
	for node: Node in _walk(root_node):
		if node == boss:
			continue
		if node is BasicGuard and node is Node2D:
			matches.append(node as Node2D)
	return matches


func _collect_spearmen(root_node: Node) -> Array[Node2D]:
	var matches: Array[Node2D] = []
	for node: Node in _walk(root_node):
		if node is AshigaruSpearman and node is Node2D:
			matches.append(node as Node2D)
	return matches


func _sort_by_x(nodes: Array[Node2D]) -> void:
	nodes.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.x < b.global_position.x
	)


func _assert_order(left: Node2D, right: Node2D, context: String, message: String) -> void:
	if not left.global_position.x < right.global_position.x:
		_fail(context, "%s: expected %.1f < %.1f" % [message, left.global_position.x, right.global_position.x])


func _assert_nodes_before_x(nodes: Array[Node2D], limit_x: float, context: String, message: String) -> void:
	for node: Node2D in nodes:
		if node.global_position.x >= limit_x:
			_fail(context, "%s: %s at %.1f should be before %.1f" % [message, node.name, node.global_position.x, limit_x])


func _assert_some_before_x(nodes: Array[Node2D], limit_x: float, context: String, message: String) -> void:
	for node: Node2D in nodes:
		if node.global_position.x < limit_x:
			return
	_fail(context, "%s: no matching node before %.1f" % [message, limit_x])


func _assert_minimum(actual: int, expected: int, context: String, label: String) -> void:
	if actual < expected:
		_fail(context, "%s expected at least %d, found %d" % [label, expected, actual])


func _assert_minimum_float(actual: float, expected: float, context: String, label: String) -> void:
	if actual < expected:
		_fail(context, "%s expected at least %.1f, found %.1f" % [label, expected, actual])


func _walk(node: Node) -> Array[Node]:
	var nodes: Array[Node] = [node]
	for child: Node in node.get_children():
		nodes.append_array(_walk(child))
	return nodes


func _fail(context: String, message: String) -> void:
	failures.append(context + ": " + message)


func _finish() -> void:
	if failures.size() > 0:
		for failure: String in failures:
			push_error(failure)
		quit(1)
	else:
		print("Route playtest audit passed: three level routes have ordered start/checkpoint/boss/exit structure, encounter density, hazards, pickups, and boss gates.")
		quit(0)
