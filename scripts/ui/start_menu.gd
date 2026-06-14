extends Control

signal start_requested
signal settings_requested
signal controls_requested
signal credits_requested
signal quit_requested

@onready var start_button: Button = $Panel/VBoxContainer/StartButton
@onready var settings_button: Button = $Panel/VBoxContainer/SettingsButton
@onready var controls_button: Button = $Panel/VBoxContainer/ControlsButton
@onready var credits_button: Button = $Panel/VBoxContainer/CreditsButton
@onready var quit_button: Button = $Panel/VBoxContainer/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func show_menu() -> void:
	visible = true
	start_button.grab_focus()


func _on_start_pressed() -> void:
	start_requested.emit()


func _on_settings_pressed() -> void:
	settings_requested.emit()


func _on_controls_pressed() -> void:
	controls_requested.emit()


func _on_credits_pressed() -> void:
	credits_requested.emit()


func _on_quit_pressed() -> void:
	quit_requested.emit()
