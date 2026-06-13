extends Node2D

signal level_completed(level_number: int)
signal player_defeated

@export var level_number := 1

@onready var player = $Player
@onready var exit: Area2D = $Exit

var enemies_total := 0
var enemies_defeated := 0
var finished := false


func _ready() -> void:
	exit.body_entered.connect(_on_exit_body_entered)
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_on_player_defeated)

	var enemies := get_tree().get_nodes_in_group("enemies")
	enemies_total = enemies.size()
	for enemy: Node in enemies:
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(_on_enemy_defeated)
	for checkpoint: Node in get_tree().get_nodes_in_group("checkpoints"):
		if checkpoint.has_signal("activated"):
			checkpoint.activated.connect(register_checkpoint)

	var hud = _hud()
	if hud != null:
		hud.set_health(player.health.current_health, player.health.max_health)
		hud.set_enemy_count(enemies_defeated, enemies_total)


func restart_level() -> void:
	finished = false
	if player.has_method("respawn_at_checkpoint"):
		player.respawn_at_checkpoint()
	var hud = _hud()
	if hud != null:
		hud.clear_message()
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


func register_checkpoint(position: Vector2) -> void:
	if player != null and player.has_method("set_checkpoint"):
		player.set_checkpoint(position)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().paused = false
		restart_level()


func _hud():
	return get_tree().get_first_node_in_group("hud")
