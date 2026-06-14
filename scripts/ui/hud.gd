extends Control

@onready var health_label: Label = $MarginContainer/VBoxContainer/HealthLabel
@onready var player_health_bar: ProgressBar = $MarginContainer/VBoxContainer/PlayerHealthBar
@onready var enemy_label: Label = $MarginContainer/VBoxContainer/EnemyLabel
@onready var level_label: Label = $MarginContainer/VBoxContainer/LevelLabel
@onready var boss_panel: PanelContainer = $BossPanel
@onready var boss_name_label: Label = $BossPanel/VBoxContainer/BossNameLabel
@onready var boss_health_label: Label = $BossPanel/VBoxContainer/BossHealthLabel
@onready var boss_health_bar: ProgressBar = $BossPanel/VBoxContainer/BossHealthBar
@onready var boss_posture_label: Label = $BossPanel/VBoxContainer/BossPostureLabel
@onready var boss_posture_bar: ProgressBar = $BossPanel/VBoxContainer/BossPostureBar
@onready var message_label: Label = $CenterContainer/MessageLabel
@onready var result_art: Control = $ResultArt
@onready var victory_key_art: TextureRect = $ResultArt/VictoryKeyArt
@onready var defeat_key_art: TextureRect = $ResultArt/DefeatKeyArt
@onready var chapter_panel: PanelContainer = $ChapterPanel
@onready var chapter_title_label: Label = $ChapterPanel/VBoxContainer/ChapterTitleLabel
@onready var chapter_location_label: Label = $ChapterPanel/VBoxContainer/ChapterLocationLabel
@onready var chapter_objective_label: Label = $ChapterPanel/VBoxContainer/ChapterObjectiveLabel
@onready var chapter_threat_label: Label = $ChapterPanel/VBoxContainer/ChapterThreatLabel
@onready var chapter_hint_label: Label = $ChapterPanel/VBoxContainer/ChapterHintLabel


func _ready() -> void:
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	message_label.text = ""
	clear_boss()


func set_health(current: int, maximum: int) -> void:
	_bind_labels()
	health_label.text = "HP %d / %d" % [current, maximum]
	player_health_bar.max_value = max(1, maximum)
	player_health_bar.value = clamp(current, 0, maximum)


func set_level(current: int, total: int) -> void:
	_bind_labels()
	level_label.text = "Level %d / %d" % [current, total]


func set_enemy_count(current: int, maximum: int) -> void:
	_bind_labels()
	enemy_label.text = "Guards %d / %d" % [current, maximum]


func set_boss(boss_name: String, health_current: int, health_maximum: int, posture_current: float = 0.0, posture_maximum: float = 1.0) -> void:
	_bind_labels()
	boss_panel.visible = true
	boss_name_label.text = boss_name
	boss_health_label.text = "HP %d / %d" % [health_current, health_maximum]
	boss_posture_label.text = "Posture %d / %d" % [int(posture_current), int(posture_maximum)]
	boss_health_bar.max_value = max(1, health_maximum)
	boss_health_bar.value = clamp(health_current, 0, health_maximum)
	boss_posture_bar.max_value = max(1.0, posture_maximum)
	boss_posture_bar.value = clamp(posture_current, 0.0, posture_maximum)


func clear_boss() -> void:
	_bind_labels()
	boss_panel.visible = false


func clear_message() -> void:
	_bind_labels()
	_hide_result_art()
	message_label.text = ""


func show_level_clear(level_number: int) -> void:
	_bind_labels()
	_hide_result_art()
	hide_chapter_briefing()
	message_label.text = "LEVEL %d CLEARED" % level_number


func show_victory() -> void:
	_bind_labels()
	hide_chapter_briefing()
	_show_result_art(victory_key_art)
	message_label.text = "ALL ROUTES CLEARED\nPress R to run again"


func show_defeat() -> void:
	_bind_labels()
	hide_chapter_briefing()
	_show_result_art(defeat_key_art)
	message_label.text = "YOU FELL\nPress R to retry"


func show_chapter_briefing(title: String, location: String, objective: String, threat: String) -> void:
	_bind_labels()
	_hide_result_art()
	message_label.text = ""
	chapter_title_label.text = title
	chapter_location_label.text = location
	chapter_objective_label.text = objective
	chapter_threat_label.text = threat
	chapter_hint_label.text = "Ready"
	chapter_panel.visible = true


func hide_chapter_briefing() -> void:
	_bind_labels()
	chapter_panel.visible = false


func _show_result_art(active_art: TextureRect) -> void:
	result_art.visible = true
	victory_key_art.visible = active_art == victory_key_art
	defeat_key_art.visible = active_art == defeat_key_art


func _hide_result_art() -> void:
	result_art.visible = false
	victory_key_art.visible = false
	defeat_key_art.visible = false


func _bind_labels() -> void:
	if health_label == null:
		health_label = get_node("MarginContainer/VBoxContainer/HealthLabel")
	if player_health_bar == null:
		player_health_bar = get_node("MarginContainer/VBoxContainer/PlayerHealthBar")
	if enemy_label == null:
		enemy_label = get_node("MarginContainer/VBoxContainer/EnemyLabel")
	if level_label == null:
		level_label = get_node("MarginContainer/VBoxContainer/LevelLabel")
	if boss_panel == null:
		boss_panel = get_node("BossPanel")
	if boss_name_label == null:
		boss_name_label = get_node("BossPanel/VBoxContainer/BossNameLabel")
	if boss_health_label == null:
		boss_health_label = get_node("BossPanel/VBoxContainer/BossHealthLabel")
	if boss_health_bar == null:
		boss_health_bar = get_node("BossPanel/VBoxContainer/BossHealthBar")
	if boss_posture_label == null:
		boss_posture_label = get_node("BossPanel/VBoxContainer/BossPostureLabel")
	if boss_posture_bar == null:
		boss_posture_bar = get_node("BossPanel/VBoxContainer/BossPostureBar")
	if message_label == null:
		message_label = get_node("CenterContainer/MessageLabel")
	if result_art == null:
		result_art = get_node("ResultArt")
	if victory_key_art == null:
		victory_key_art = get_node("ResultArt/VictoryKeyArt")
	if defeat_key_art == null:
		defeat_key_art = get_node("ResultArt/DefeatKeyArt")
	if chapter_panel == null:
		chapter_panel = get_node("ChapterPanel")
	if chapter_title_label == null:
		chapter_title_label = get_node("ChapterPanel/VBoxContainer/ChapterTitleLabel")
	if chapter_location_label == null:
		chapter_location_label = get_node("ChapterPanel/VBoxContainer/ChapterLocationLabel")
	if chapter_objective_label == null:
		chapter_objective_label = get_node("ChapterPanel/VBoxContainer/ChapterObjectiveLabel")
	if chapter_threat_label == null:
		chapter_threat_label = get_node("ChapterPanel/VBoxContainer/ChapterThreatLabel")
	if chapter_hint_label == null:
		chapter_hint_label = get_node("ChapterPanel/VBoxContainer/ChapterHintLabel")
