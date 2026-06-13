extends Control

@onready var health_label: Label = $MarginContainer/VBoxContainer/HealthLabel
@onready var enemy_label: Label = $MarginContainer/VBoxContainer/EnemyLabel
@onready var level_label: Label = $MarginContainer/VBoxContainer/LevelLabel
@onready var message_label: Label = $CenterContainer/MessageLabel


func _ready() -> void:
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	message_label.text = ""


func set_health(current: int, maximum: int) -> void:
	_bind_labels()
	health_label.text = "HP %d / %d" % [current, maximum]


func set_level(current: int, total: int) -> void:
	_bind_labels()
	level_label.text = "Level %d / %d" % [current, total]


func set_enemy_count(current: int, maximum: int) -> void:
	_bind_labels()
	enemy_label.text = "Guards %d / %d" % [current, maximum]


func clear_message() -> void:
	_bind_labels()
	message_label.text = ""


func show_level_clear(level_number: int) -> void:
	_bind_labels()
	message_label.text = "LEVEL %d CLEARED" % level_number


func show_victory() -> void:
	_bind_labels()
	message_label.text = "ALL ROUTES CLEARED\nPress R to run again"


func show_defeat() -> void:
	_bind_labels()
	message_label.text = "YOU FELL\nPress R to retry"


func _bind_labels() -> void:
	if health_label == null:
		health_label = get_node("MarginContainer/VBoxContainer/HealthLabel")
	if enemy_label == null:
		enemy_label = get_node("MarginContainer/VBoxContainer/EnemyLabel")
	if level_label == null:
		level_label = get_node("MarginContainer/VBoxContainer/LevelLabel")
	if message_label == null:
		message_label = get_node("CenterContainer/MessageLabel")
