extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_remove_settings_file()

	var manager := await _make_settings_manager()
	if manager == null:
		await _finish()
		return

	var changed_count := [0]
	manager.settings_changed.connect(func() -> void: changed_count[0] += 1)
	manager.set_master_volume(0.4)
	manager.set_music_volume(0.35)
	manager.set_sfx_volume(0.65)
	manager.set_fullscreen(false)
	manager.set_camera_shake(false)
	manager.set_screen_flash(false)
	await _settle()

	_assert_true(changed_count[0] >= 6, "settings_changed emits for all setter calls")
	_assert_float_close(manager.master_volume, 0.4, "master volume clamps and stores")
	_assert_float_close(manager.music_volume, 0.35, "music volume clamps and stores")
	_assert_float_close(manager.sfx_volume, 0.65, "sfx volume clamps and stores")
	_assert_equal(manager.fullscreen, false, "fullscreen stores")
	_assert_equal(manager.camera_shake, false, "camera shake stores")
	_assert_equal(manager.screen_flash, false, "screen flash stores")

	var settings_file := ProjectSettings.globalize_path("user://settings.cfg")
	_assert_true(FileAccess.file_exists(settings_file), "settings.cfg is written to user://")

	var reloaded := await _make_settings_manager()
	if reloaded == null:
		await _finish()
		return
	reloaded.load_settings()
	await _settle()

	_assert_float_close(reloaded.master_volume, 0.4, "master volume reloads")
	_assert_float_close(reloaded.music_volume, 0.35, "music volume reloads")
	_assert_float_close(reloaded.sfx_volume, 0.65, "sfx volume reloads")
	_assert_equal(reloaded.fullscreen, false, "fullscreen reloads")
	_assert_equal(reloaded.camera_shake, false, "camera shake reloads")
	_assert_equal(reloaded.screen_flash, false, "screen flash reloads")

	var settings_menu := await _make_settings_menu(reloaded)
	if settings_menu != null:
		settings_menu.refresh_from_settings()
		await _settle()
		_assert_float_close(settings_menu.master_slider.value, 0.4, "settings menu reflects master volume")
		_assert_float_close(settings_menu.music_slider.value, 0.35, "settings menu reflects music volume")
		_assert_float_close(settings_menu.sfx_slider.value, 0.65, "settings menu reflects sfx volume")
		_assert_equal(settings_menu.fullscreen_toggle.button_pressed, false, "settings menu reflects fullscreen")
		_assert_equal(settings_menu.camera_shake_toggle.button_pressed, false, "settings menu reflects camera shake")
		_assert_equal(settings_menu.screen_flash_toggle.button_pressed, false, "settings menu reflects screen flash")

	_remove_settings_file()
	await _settle()
	await _finish()


func _make_settings_manager() -> Node:
	var script := load("res://scripts/main/settings_manager.gd") as Script
	if script == null:
		_fail("res://scripts/main/settings_manager.gd failed to load")
		return null
	var manager := Node.new()
	manager.set_script(script)
	root.add_child(manager)
	await _settle()
	return manager


func _make_settings_menu(manager: Node) -> Node:
	var packed := load("res://scenes/ui/settings_menu.tscn") as PackedScene
	if packed == null:
		_fail("res://scenes/ui/settings_menu.tscn failed to load")
		return null
	var menu := packed.instantiate()
	root.add_child(menu)
	await _settle()
	menu.set_settings_manager(manager)
	return menu


func _remove_settings_file() -> void:
	if FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))


func _settle() -> void:
	await process_frame
	await process_frame


func _assert_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_fail("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _assert_float_close(actual: float, expected: float, message: String) -> void:
	if absf(actual - expected) > 0.001:
		_fail("%s: expected %.3f, got %.3f" % [message, expected, actual])


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures.append(message)


func _finish() -> void:
	await process_frame
	if failures.size() > 0:
		for failure: String in failures:
			push_error(failure)
		quit(1)
	else:
		print("Settings smoke passed: settings save, reload, and menu refresh are functional.")
		quit(0)
