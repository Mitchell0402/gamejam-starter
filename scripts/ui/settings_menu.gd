extends Control

signal back_requested

@onready var master_slider: HSlider = $Panel/VBoxContainer/MasterSlider
@onready var music_slider: HSlider = $Panel/VBoxContainer/MusicSlider
@onready var sfx_slider: HSlider = $Panel/VBoxContainer/SfxSlider
@onready var fullscreen_toggle: CheckButton = $Panel/VBoxContainer/FullscreenToggle
@onready var camera_shake_toggle: CheckButton = $Panel/VBoxContainer/CameraShakeToggle
@onready var screen_flash_toggle: CheckButton = $Panel/VBoxContainer/ScreenFlashToggle
@onready var back_button: Button = $Panel/VBoxContainer/BackButton

var settings_manager: Node
var refreshing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	master_slider.value_changed.connect(_on_master_value_changed)
	music_slider.value_changed.connect(_on_music_value_changed)
	sfx_slider.value_changed.connect(_on_sfx_value_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	camera_shake_toggle.toggled.connect(_on_camera_shake_toggled)
	screen_flash_toggle.toggled.connect(_on_screen_flash_toggled)
	back_button.pressed.connect(func() -> void: back_requested.emit())
	hide()


func set_settings_manager(manager: Node) -> void:
	settings_manager = manager
	refresh_from_settings()


func show_settings() -> void:
	refresh_from_settings()
	show()
	back_button.grab_focus()


func refresh_from_settings() -> void:
	if settings_manager == null or master_slider == null:
		return

	refreshing = true
	master_slider.value = settings_manager.master_volume
	music_slider.value = settings_manager.music_volume
	sfx_slider.value = settings_manager.sfx_volume
	fullscreen_toggle.button_pressed = settings_manager.fullscreen
	camera_shake_toggle.button_pressed = settings_manager.camera_shake
	screen_flash_toggle.button_pressed = settings_manager.screen_flash
	refreshing = false


func _on_master_value_changed(value: float) -> void:
	if not refreshing and settings_manager != null:
		settings_manager.set_master_volume(value)


func _on_music_value_changed(value: float) -> void:
	if not refreshing and settings_manager != null:
		settings_manager.set_music_volume(value)


func _on_sfx_value_changed(value: float) -> void:
	if not refreshing and settings_manager != null:
		settings_manager.set_sfx_volume(value)


func _on_fullscreen_toggled(enabled: bool) -> void:
	if not refreshing and settings_manager != null:
		settings_manager.set_fullscreen(enabled)


func _on_camera_shake_toggled(enabled: bool) -> void:
	if not refreshing and settings_manager != null:
		settings_manager.set_camera_shake(enabled)


func _on_screen_flash_toggled(enabled: bool) -> void:
	if not refreshing and settings_manager != null:
		settings_manager.set_screen_flash(enabled)
