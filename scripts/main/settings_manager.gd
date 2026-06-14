extends Node
class_name SettingsManager

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var master_volume := 0.85
var music_volume := 0.75
var sfx_volume := 0.85
var fullscreen := false
var camera_shake := true
var screen_flash := true


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error == OK:
		master_volume = float(config.get_value("audio", "master_volume", master_volume))
		music_volume = float(config.get_value("audio", "music_volume", music_volume))
		sfx_volume = float(config.get_value("audio", "sfx_volume", sfx_volume))
		fullscreen = bool(config.get_value("video", "fullscreen", fullscreen))
		camera_shake = bool(config.get_value("accessibility", "camera_shake", camera_shake))
		screen_flash = bool(config.get_value("accessibility", "screen_flash", screen_flash))
	_apply_runtime_settings()
	settings_changed.emit()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("accessibility", "camera_shake", camera_shake)
	config.set_value("accessibility", "screen_flash", screen_flash)
	config.save(SETTINGS_PATH)


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_master_volume()
	save_settings()
	settings_changed.emit()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	save_settings()
	settings_changed.emit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	save_settings()
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_fullscreen()
	save_settings()
	settings_changed.emit()


func set_camera_shake(enabled: bool) -> void:
	camera_shake = enabled
	save_settings()
	settings_changed.emit()


func set_screen_flash(enabled: bool) -> void:
	screen_flash = enabled
	save_settings()
	settings_changed.emit()


func _apply_runtime_settings() -> void:
	_apply_master_volume()
	_apply_fullscreen()


func _apply_master_volume() -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(master_volume, 0.001)))


func _apply_fullscreen() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
