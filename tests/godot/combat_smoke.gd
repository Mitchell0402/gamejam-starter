extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	var arena := Node2D.new()
	arena.name = "CombatSmokeArena"
	root.add_child(arena)

	await _check_player_damage_guard_and_parry(arena)
	await _check_guard_posture_execution(arena)
	await _check_spearman_damage_contract(arena)
	await _check_boss_damage_and_signal(arena)

	await _finish(arena)


func _spawn(parent: Node, scene_path: String, position: Vector2) -> Node:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		_fail(scene_path + " failed to load")
		return null

	var instance := packed.instantiate()
	if instance == null:
		_fail(scene_path + " failed to instantiate")
		return null

	parent.add_child(instance)
	if instance is Node2D:
		instance.global_position = position
	await _settle()
	return instance


func _check_player_damage_guard_and_parry(arena: Node) -> void:
	var player := await _spawn(arena, "res://scenes/characters/main_character.tscn", Vector2.ZERO)
	var guard := await _spawn(arena, "res://scenes/enemies/basic_guard.tscn", Vector2(36, 0))
	if player == null or guard == null:
		return
	_quiet_tree(player)
	_quiet_tree(guard)

	var health = player.get_node("Health")
	var starting_health: int = health.current_health

	player.take_hit(1, guard, Vector2.ZERO)
	await _settle()
	_assert_equal(health.current_health, starting_health - 1, "unguarded hit reduces player health")

	player = await _spawn(arena, "res://scenes/characters/main_character.tscn", Vector2(0, 72))
	guard = await _spawn(arena, "res://scenes/enemies/basic_guard.tscn", Vector2(36, 72))
	if player == null or guard == null:
		return
	_quiet_tree(player)
	_quiet_tree(guard)
	health = player.get_node("Health")
	starting_health = health.current_health
	player.invulnerable_timer = 0.0
	player.start_guard()
	player.parry_window_timer = 0.0
	player.take_hit(1, guard, Vector2.ZERO)
	await _settle()
	_assert_equal(health.current_health, starting_health, "late guard blocks one point of damage")

	player = await _spawn(arena, "res://scenes/characters/main_character.tscn", Vector2(0, 144))
	guard = await _spawn(arena, "res://scenes/enemies/basic_guard.tscn", Vector2(36, 144))
	if player == null or guard == null:
		return
	_quiet_tree(player)
	_quiet_tree(guard)
	player.invulnerable_timer = 0.0
	player.start_guard()
	var guard_posture = guard.get_node("Posture")
	var posture_before: float = guard_posture.current_posture
	player.take_hit(1, guard, Vector2.ZERO)
	await _settle()
	_assert_true(guard_posture.current_posture > posture_before, "parry() applies posture damage to attacker")


func _check_guard_posture_execution(arena: Node) -> void:
	var player := await _spawn(arena, "res://scenes/characters/main_character.tscn", Vector2(0, 216))
	var guard := await _spawn(arena, "res://scenes/enemies/basic_guard.tscn", Vector2(36, 216))
	if player == null or guard == null:
		return
	_quiet_tree(player)
	_quiet_tree(guard)

	var health = guard.get_node("Health")
	var posture = guard.get_node("Posture")
	var starting_health: int = health.current_health

	guard.take_hit(1, player, Vector2.ZERO)
	await _settle()
	_assert_true(health.current_health < starting_health, "take_hit() reduces basic guard health")
	_assert_true(posture.current_posture > 0.0, "take_hit() adds basic guard posture damage")

	guard.apply_posture_damage(posture.max_posture)
	await _settle()
	_assert_true(guard.can_be_executed(), "guard can_be_executed() after posture break")

	player.global_position = guard.global_position + Vector2(8, 0)
	var executed: bool = bool(player.execute())
	await _settle()
	_assert_true(executed, "player execute() returns true near broken guard")
	_assert_equal(health.current_health, 0, "execute() defeats broken guard")


func _check_spearman_damage_contract(arena: Node) -> void:
	var player := await _spawn(arena, "res://scenes/characters/main_character.tscn", Vector2(0, 288))
	var spearman := await _spawn(arena, "res://scenes/enemies/ashigaru_spearman.tscn", Vector2(48, 288))
	if player == null or spearman == null:
		return
	_quiet_tree(player)
	_quiet_tree(spearman)

	var health = spearman.get_node("Health")
	var starting_health: int = health.current_health

	spearman.take_hit(1, player, Vector2.ZERO)
	await _settle()
	_assert_true(spearman is AshigaruSpearman, "spearman scene instantiates AshigaruSpearman")
	_assert_true(health.current_health < starting_health, "AshigaruSpearman inherits damage contract")


func _check_boss_damage_and_signal(arena: Node) -> void:
	var player := await _spawn(arena, "res://scenes/characters/main_character.tscn", Vector2(0, 360))
	var boss := await _spawn(arena, "res://scenes/enemies/bandit_captain.tscn", Vector2(72, 360))
	if player == null or boss == null:
		return
	_quiet_tree(player)
	_quiet_tree(boss)

	var health = boss.get_node("Health")
	var defeated_signal_seen := [false]
	boss.boss_defeated.connect(func() -> void: defeated_signal_seen[0] = true)

	boss.start_boss_fight()
	await _settle()
	_assert_true(boss.fight_started, "start_boss_fight() enables boss combat")

	boss.take_hit(maxi(1, health.max_health / 2), player, Vector2.ZERO)
	await _settle()
	_assert_true(health.current_health < health.max_health, "boss take_hit() reduces health")

	boss.take_hit(maxi(health.current_health, 1), player, Vector2.ZERO)
	await _settle()
	_assert_equal(health.current_health, 0, "boss lethal take_hit() reaches zero health")
	_assert_true(defeated_signal_seen[0], "boss_defeated signal fires on lethal damage")


func _quiet_tree(node: Node) -> void:
	for item: Node in _walk(node):
		item.set_process(false)
		item.set_physics_process(false)
		item.set_process_unhandled_input(false)


func _walk(node: Node) -> Array[Node]:
	var nodes: Array[Node] = [node]
	for child: Node in node.get_children():
		nodes.append_array(_walk(child))
	return nodes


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


func _finish(arena: Node = null) -> void:
	await create_timer(0.75).timeout
	if arena != null and is_instance_valid(arena):
		root.remove_child(arena)
		arena.queue_free()
	await process_frame

	if failures.size() > 0:
		for failure: String in failures:
			push_error(failure)
		quit(1)
	else:
		print("Combat smoke passed: player damage, guard/parry, posture execution, spearman damage, and boss defeat signal are functional.")
		quit(0)
