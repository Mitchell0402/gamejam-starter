extends Control

signal resume_requested
signal restart_checkpoint_requested
signal restart_level_requested
signal settings_requested
signal main_menu_requested

@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var checkpoint_button: Button = $Panel/VBoxContainer/CheckpointButton
@onready var restart_level_button: Button = $Panel/VBoxContainer/RestartLevelButton
@onready var settings_button: Button = $Panel/VBoxContainer/SettingsButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	checkpoint_button.pressed.connect(func() -> void: restart_checkpoint_requested.emit())
	restart_level_button.pressed.connect(func() -> void: restart_level_requested.emit())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	main_menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	hide()


func show_pause() -> void:
	show()
	resume_button.grab_focus()
