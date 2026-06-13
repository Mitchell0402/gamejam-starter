extends Node

const LEVELS := [
	"res://scenes/levels/demo_level_01.tscn",
	"res://scenes/levels/demo_level_02.tscn",
	"res://scenes/levels/demo_level_03.tscn",
]

@onready var level_root: Node = $LevelRoot
@onready var hud = $CanvasLayer/HUD
@onready var start_menu = $CanvasLayer/StartMenu

var current_level_index := -1
var current_level: Node = null
var accepting_input := true


func _ready() -> void:
	get_tree().paused = true
	hud.visible = false
	start_menu.start_requested.connect(start_game)
	start_menu.show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and current_level_index >= 0:
		if current_level_index >= LEVELS.size():
			start_game()
		else:
			load_level(current_level_index)


func start_game() -> void:
	get_tree().paused = false
	current_level_index = 0
	start_menu.visible = false
	hud.visible = true
	load_level(current_level_index)


func load_level(index: int) -> void:
	if index < 0 or index >= LEVELS.size():
		show_final_victory()
		return

	accepting_input = true
	if current_level != null:
		current_level.queue_free()
		current_level = null

	var packed_scene := load(LEVELS[index]) as PackedScene
	current_level = packed_scene.instantiate()
	level_root.add_child(current_level)
	current_level_index = index
	hud.clear_message()
	hud.set_level(index + 1, LEVELS.size())

	if current_level.has_signal("level_completed"):
		current_level.level_completed.connect(_on_level_completed)
	if current_level.has_signal("player_defeated"):
		current_level.player_defeated.connect(_on_player_defeated)


func _on_level_completed(_level_number: int) -> void:
	if not accepting_input:
		return

	accepting_input = false
	if current_level_index >= LEVELS.size() - 1:
		show_final_victory()
		return

	hud.show_level_clear(current_level_index + 1)
	await get_tree().create_timer(0.85).timeout
	load_level(current_level_index + 1)


func _on_player_defeated() -> void:
	hud.show_defeat()


func show_final_victory() -> void:
	current_level_index = LEVELS.size()
	if current_level != null:
		current_level.queue_free()
		current_level = null
	hud.show_victory()
