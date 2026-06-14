extends Node

enum GameState { MENU, LEVEL_BRIEFING, PLAYING, PAUSED, SETTINGS, CONTROLS, CREDITS, LEVEL_CLEAR, DEFEAT, VICTORY }

const LEVELS := [
	"res://scenes/levels/demo_level_01.tscn",
	"res://scenes/levels/demo_level_02.tscn",
	"res://scenes/levels/demo_level_03.tscn",
]

const LEVEL_BRIEFINGS := [
	{
		"title": "Chapter I",
		"location": "Broken Mountain Village",
		"objective": "Cross the burned terraces, reclaim the checkpoint banners, and cut a path to the mountain gate.",
		"threat": "Boss: Bandit Captain",
	},
	{
		"title": "Chapter II",
		"location": "Cursed Mountain Shrine",
		"objective": "Climb the shrine approach, break the spear line, and silence the ritual at the upper torii.",
		"threat": "Boss: Shrine Guardian",
	},
	{
		"title": "Chapter III",
		"location": "Neon Ukiyo-e Castle Night",
		"objective": "Push through the lantern rooftops, survive the final guard, and sever the curse at the castle keep.",
		"threat": "Boss: Cursed Warlord",
	},
]

@onready var level_root: Node = $LevelRoot
@onready var settings_manager: Node = $SettingsManager
@onready var hud = $CanvasLayer/HUD
@onready var start_menu = $CanvasLayer/StartMenu
@onready var pause_menu = $CanvasLayer/PauseMenu
@onready var settings_menu = $CanvasLayer/SettingsMenu
@onready var controls_menu = $CanvasLayer/ControlsMenu
@onready var credits_menu = $CanvasLayer/CreditsMenu
@onready var fade: ColorRect = $CanvasLayer/Fade

var current_level_index := -1
var current_level: Node = null
var accepting_input := true
var state := GameState.MENU
var state_before_overlay := GameState.MENU


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings_menu.set_settings_manager(settings_manager)
	_connect_ui()
	return_to_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if state == GameState.LEVEL_BRIEFING:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or event.is_action_pressed("attack"):
			confirm_level_briefing()
		return

	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if state == GameState.PLAYING:
			pause_game()
		elif state == GameState.PAUSED:
			resume_game()
		elif state == GameState.SETTINGS or state == GameState.CONTROLS or state == GameState.CREDITS:
			_close_overlay()
		return

	if event.is_action_pressed("restart") and current_level_index >= 0:
		if state == GameState.VICTORY:
			start_game()
		elif state != GameState.MENU and state != GameState.SETTINGS and state != GameState.CONTROLS and state != GameState.CREDITS:
			restart_current_level()


func start_game() -> void:
	get_tree().paused = false
	current_level_index = 0
	_hide_all_overlays()
	start_menu.hide()
	hud.visible = true
	state = GameState.PLAYING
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

	_show_level_briefing(index)


func confirm_level_briefing() -> void:
	if state != GameState.LEVEL_BRIEFING:
		return

	hud.hide_chapter_briefing()
	get_tree().paused = false
	state = GameState.PLAYING


func _show_level_briefing(index: int) -> void:
	var briefing: Dictionary = LEVEL_BRIEFINGS[index]
	hud.show_chapter_briefing(
		str(briefing["title"]),
		str(briefing["location"]),
		str(briefing["objective"]),
		str(briefing["threat"]),
	)
	get_tree().paused = true
	state = GameState.LEVEL_BRIEFING


func pause_game() -> void:
	if state != GameState.PLAYING:
		return

	get_tree().paused = true
	state = GameState.PAUSED
	pause_menu.show_pause()


func resume_game() -> void:
	if state != GameState.PAUSED:
		return

	pause_menu.hide()
	get_tree().paused = false
	state = GameState.PLAYING


func open_settings() -> void:
	state_before_overlay = state
	_hide_menu_for_overlay()
	state = GameState.SETTINGS
	get_tree().paused = true
	settings_menu.show_settings()


func open_controls() -> void:
	state_before_overlay = state
	_hide_menu_for_overlay()
	state = GameState.CONTROLS
	get_tree().paused = true
	controls_menu.show_controls()


func open_credits() -> void:
	state_before_overlay = state
	_hide_menu_for_overlay()
	state = GameState.CREDITS
	get_tree().paused = true
	credits_menu.show_credits()


func return_to_main_menu() -> void:
	get_tree().paused = true
	state = GameState.MENU
	current_level_index = -1
	accepting_input = true
	if current_level != null:
		current_level.queue_free()
		current_level = null
	_hide_all_overlays()
	hud.hide_chapter_briefing()
	hud.visible = false
	start_menu.show_menu()
	fade.color = Color(0, 0, 0, 0)


func restart_checkpoint() -> void:
	if current_level != null and current_level.has_method("restart_level"):
		current_level.restart_level()
	pause_menu.hide()
	get_tree().paused = false
	state = GameState.PLAYING


func restart_current_level() -> void:
	if current_level_index >= 0 and current_level_index < LEVELS.size():
		_hide_all_overlays()
		get_tree().paused = false
		state = GameState.PLAYING
		load_level(current_level_index)


func show_final_victory() -> void:
	state = GameState.VICTORY
	current_level_index = LEVELS.size()
	if current_level != null:
		current_level.queue_free()
		current_level = null
	_hide_all_overlays()
	hud.visible = true
	hud.hide_chapter_briefing()
	hud.show_victory()


func _connect_ui() -> void:
	start_menu.start_requested.connect(start_game)
	start_menu.settings_requested.connect(open_settings)
	start_menu.controls_requested.connect(open_controls)
	start_menu.credits_requested.connect(open_credits)
	start_menu.quit_requested.connect(func() -> void: get_tree().quit())

	pause_menu.resume_requested.connect(resume_game)
	pause_menu.restart_checkpoint_requested.connect(restart_checkpoint)
	pause_menu.restart_level_requested.connect(restart_current_level)
	pause_menu.settings_requested.connect(open_settings)
	pause_menu.main_menu_requested.connect(return_to_main_menu)

	settings_menu.back_requested.connect(_close_overlay)
	controls_menu.back_requested.connect(_close_overlay)
	credits_menu.back_requested.connect(_close_overlay)


func _on_level_completed(_level_number: int) -> void:
	if not accepting_input:
		return

	accepting_input = false
	state = GameState.LEVEL_CLEAR
	if current_level_index >= LEVELS.size() - 1:
		show_final_victory()
		return

	hud.show_level_clear(current_level_index + 1)
	await get_tree().create_timer(0.85).timeout
	state = GameState.PLAYING
	load_level(current_level_index + 1)


func _on_player_defeated() -> void:
	state = GameState.DEFEAT
	hud.show_defeat()


func _close_overlay() -> void:
	settings_menu.hide()
	controls_menu.hide()
	credits_menu.hide()
	if state_before_overlay == GameState.MENU:
		state = GameState.MENU
		get_tree().paused = true
		start_menu.show_menu()
	elif state_before_overlay == GameState.PAUSED:
		state = GameState.PAUSED
		get_tree().paused = true
		pause_menu.show_pause()
	else:
		state = GameState.PLAYING
		get_tree().paused = false


func _hide_menu_for_overlay() -> void:
	start_menu.hide()
	pause_menu.hide()


func _hide_all_overlays() -> void:
	pause_menu.hide()
	settings_menu.hide()
	controls_menu.hide()
	credits_menu.hide()
