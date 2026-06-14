extends Control

signal back_requested

@onready var back_button: Button = $Panel/VBoxContainer/BackButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	back_button.pressed.connect(func() -> void: back_requested.emit())
	hide()


func show_controls() -> void:
	show()
	back_button.grab_focus()
