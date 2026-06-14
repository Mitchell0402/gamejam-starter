extends Node2D

signal level_completed(level_number: int)
signal player_defeated

@export var level_number := 1
@export var platform_dressing_texture_paths: PackedStringArray = PackedStringArray()
@export var fall_recovery_y := 620.0

@onready var player = $Player
@onready var exit: Area2D = $Exit

var enemies_total := 0
var enemies_defeated := 0
var finished := false
var active_boss: Node = null
var boss_gate: Node = null


func _ready() -> void:
	_dress_platforms()
	_dress_ground()
	exit.body_entered.connect(_on_exit_body_entered)
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_on_player_defeated)
	var boss_trigger := get_node_or_null("BossArenaTrigger")
	if boss_trigger != null and boss_trigger.has_signal("body_entered"):
		boss_trigger.body_entered.connect(_on_boss_arena_body_entered)
	boss_gate = get_node_or_null("BossGate")

	var enemies := get_tree().get_nodes_in_group("enemies")
	enemies_total = enemies.size()
	for enemy: Node in enemies:
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(_on_enemy_defeated)
		if enemy.has_signal("boss_defeated"):
			enemy.boss_defeated.connect(_on_boss_defeated)
		if enemy.is_in_group("bosses"):
			active_boss = enemy
			if enemy.has_node("Health"):
				enemy.get_node("Health").health_changed.connect(_on_boss_health_changed)
			if enemy.has_node("Posture"):
				enemy.get_node("Posture").posture_changed.connect(_on_boss_posture_changed)
	for checkpoint: Node in get_tree().get_nodes_in_group("checkpoints"):
		if checkpoint.has_signal("activated"):
			checkpoint.activated.connect(register_checkpoint)

	var hud = _hud()
	if hud != null:
		hud.set_health(player.health.current_health, player.health.max_health)
		hud.set_enemy_count(enemies_defeated, enemies_total)


func restart_level() -> void:
	finished = false
	_set_boss_gate_locked(false)
	if player.has_method("respawn_at_checkpoint"):
		player.respawn_at_checkpoint()
	var hud = _hud()
	if hud != null:
		hud.clear_message()
		hud.clear_boss()
		hud.set_health(player.health.current_health, player.health.max_health)


func _physics_process(_delta: float) -> void:
	if finished or player == null:
		return
	if player.global_position.y > fall_recovery_y and player.has_method("respawn_at_checkpoint"):
		player.respawn_at_checkpoint()
		var hud = _hud()
		if hud != null:
			hud.set_health(player.health.current_health, player.health.max_health)


func _on_exit_body_entered(body: Node2D) -> void:
	if finished or body != player:
		return
	finished = true
	var hud = _hud()
	if hud != null:
		hud.show_level_clear(level_number)
	player.set_physics_process(false)
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	level_completed.emit(level_number)


func _on_player_health_changed(current: int, maximum: int) -> void:
	var hud = _hud()
	if hud != null:
		hud.set_health(current, maximum)


func _on_player_defeated() -> void:
	var hud = _hud()
	if hud != null:
		hud.show_defeat()
	player_defeated.emit()


func _on_enemy_defeated(_enemy: Node) -> void:
	enemies_defeated += 1
	var hud = _hud()
	if hud != null:
		hud.set_enemy_count(enemies_defeated, enemies_total)


func _on_boss_arena_body_entered(body: Node2D) -> void:
	if body != player or active_boss == null:
		return
	if active_boss.has_method("start_boss_fight"):
		active_boss.start_boss_fight()
	_set_boss_gate_locked(true)
	_update_boss_hud()


func _on_boss_defeated() -> void:
	_set_boss_gate_locked(false)
	var hud = _hud()
	if hud != null:
		hud.clear_boss()
		hud.clear_message()


func _on_boss_health_changed(_current: int, _maximum: int) -> void:
	_update_boss_hud()


func _on_boss_posture_changed(_current: float, _maximum: float) -> void:
	_update_boss_hud()


func _update_boss_hud() -> void:
	if active_boss == null:
		return
	var hud = _hud()
	if hud == null or not hud.has_method("set_boss"):
		return
	var boss_health = active_boss.get_node_or_null("Health")
	var boss_posture = active_boss.get_node_or_null("Posture")
	if boss_health == null or boss_posture == null:
		return
	var boss_name := str(active_boss.get("boss_display_name"))
	if boss_name.is_empty():
		boss_name = "Boss"
	hud.set_boss(boss_name, boss_health.current_health, boss_health.max_health, boss_posture.current_posture, boss_posture.max_posture)


func _set_boss_gate_locked(locked: bool) -> void:
	if boss_gate == null:
		return
	boss_gate.visible = locked
	boss_gate.set_collision_layer_value(1, locked)
	boss_gate.set_collision_mask_value(1, locked)
	var collision_shape := boss_gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape != null:
		collision_shape.disabled = not locked


func _dress_platforms() -> void:
	var textures := _platform_dressing_textures()
	if textures.is_empty():
		return

	var platform_index := 0
	for child: Node in get_children():
		if not child.name.begins_with("Platform"):
			continue
		if child.has_node("GeneratedEdge"):
			platform_index += 1
			continue
		var texture := textures[platform_index % textures.size()]
		var edge := Sprite2D.new()
		edge.name = "GeneratedEdge"
		edge.texture = texture
		edge.position = Vector2(0.0, -18.0)
		edge.z_index = 1
		var platform_width := 210.0
		var collision_shape := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collision_shape != null and collision_shape.shape is RectangleShape2D:
			platform_width = (collision_shape.shape as RectangleShape2D).size.x
		edge.scale = Vector2((platform_width * 1.08) / maxf(float(texture.get_width()), 1.0), 0.24)
		child.add_child(edge)
		platform_index += 1


func _dress_ground() -> void:
	var textures := _platform_dressing_textures()
	if textures.is_empty():
		return
	var ground := get_node_or_null("Ground")
	if ground == null or ground.has_node("GroundDressing"):
		return

	var collision_shape := ground.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null or not collision_shape.shape is RectangleShape2D:
		return
	var ground_width := (collision_shape.shape as RectangleShape2D).size.x
	var dressing := Node2D.new()
	dressing.name = "GroundDressing"
	ground.add_child(dressing)

	var tile_width := 240.0
	var tile_count := ceili(ground_width / tile_width)
	var start_x := -ground_width * 0.5 + tile_width * 0.5
	for index: int in range(tile_count):
		var texture := textures[index % textures.size()]
		var tile := Sprite2D.new()
		tile.name = "GroundEdge%02d" % index
		tile.texture = texture
		tile.position = Vector2(start_x + float(index) * tile_width, -26.0)
		tile.z_index = 1
		tile.scale = Vector2((tile_width * 1.08) / maxf(float(texture.get_width()), 1.0), 0.24)
		dressing.add_child(tile)


func _platform_dressing_textures() -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	for texture_path: String in platform_dressing_texture_paths:
		var texture := load(texture_path) as Texture2D
		if texture != null:
			textures.append(texture)
	return textures


func register_checkpoint(position: Vector2) -> void:
	if player != null and player.has_method("set_checkpoint"):
		player.set_checkpoint(position)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().paused = false
		restart_level()


func _hud():
	return get_tree().get_first_node_in_group("hud")
