extends Control

signal start_requested

@onready var start_button: Button = $Panel/VBoxContainer/StartButton
@onready var quit_button: Button = $Panel/VBoxContainer/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func show_menu() -> void:
	visible = true
	start_button.grab_focus()


func _on_start_pressed() -> void:
	start_requested.emit()


func _on_quit_pressed() -> void:
	get_tree().quit()
