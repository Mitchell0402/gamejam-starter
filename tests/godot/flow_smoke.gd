extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("main scene failed to load")
		_finish()
		return

	var main := packed.instantiate()
	if main == null:
		_fail("main scene failed to instantiate")
		_finish()
		return

	root.add_child(main)
	await _settle()

	_assert_equal(main.state, main.GameState.MENU, "starts in menu state")
	_assert_true(paused, "tree starts paused on menu")
	_assert_visible(main.get_node("CanvasLayer/StartMenu"), true, "start menu is visible")
	_assert_visible(main.get_node("CanvasLayer/HUD"), false, "HUD is hidden on menu")

	main.open_settings()
	await _settle()
	_assert_equal(main.state, main.GameState.SETTINGS, "settings opens from menu")
	_assert_visible(main.get_node("CanvasLayer/SettingsMenu"), true, "settings panel is visible")
	_assert_visible(main.get_node("CanvasLayer/StartMenu"), false, "start menu hides behind settings")
	main._close_overlay()
	await _settle()
	_assert_equal(main.state, main.GameState.MENU, "settings closes back to menu")
	_assert_visible(main.get_node("CanvasLayer/StartMenu"), true, "start menu returns after settings")

	main.open_controls()
	await _settle()
	_assert_equal(main.state, main.GameState.CONTROLS, "controls opens from menu")
	_assert_visible(main.get_node("CanvasLayer/ControlsMenu"), true, "controls panel is visible")
	main._close_overlay()
	await _settle()
	_assert_equal(main.state, main.GameState.MENU, "controls closes back to menu")

	main.open_credits()
	await _settle()
	_assert_equal(main.state, main.GameState.CREDITS, "credits opens from menu")
	_assert_visible(main.get_node("CanvasLayer/CreditsMenu"), true, "credits panel is visible")
	main._close_overlay()
	await _settle()
	_assert_equal(main.state, main.GameState.MENU, "credits closes back to menu")

	main.start_game()
	_quiet_current_level(main)
	await _settle()
	_assert_equal(main.state, main.GameState.LEVEL_BRIEFING, "start_game() opens level briefing")
	_assert_equal(main.current_level_index, 0, "start_game() loads level 1")
	_assert_true(main.current_level != null, "current level is instantiated")
	_assert_true(paused, "tree stays paused while level briefing is open")
	_assert_visible(main.get_node("CanvasLayer/HUD"), true, "HUD is visible during gameplay")
	_assert_visible(main.get_node("CanvasLayer/HUD/ChapterPanel"), true, "chapter briefing is visible before gameplay")
	_assert_visible(main.get_node("CanvasLayer/StartMenu"), false, "start menu is hidden during gameplay")
	main.confirm_level_briefing()
	await _settle()
	_assert_equal(main.state, main.GameState.PLAYING, "confirm_level_briefing() enters gameplay")
	_assert_true(not paused, "tree unpauses after briefing confirmation")
	_assert_visible(main.get_node("CanvasLayer/HUD/ChapterPanel"), false, "chapter briefing hides for gameplay")

	main.pause_game()
	await _settle()
	_assert_equal(main.state, main.GameState.PAUSED, "pause_game() enters paused state")
	_assert_true(paused, "tree pauses while pause menu is open")
	_assert_visible(main.get_node("CanvasLayer/PauseMenu"), true, "pause menu is visible")

	main.open_settings()
	await _settle()
	_assert_equal(main.state, main.GameState.SETTINGS, "settings opens from pause")
	_assert_visible(main.get_node("CanvasLayer/PauseMenu"), false, "pause menu hides behind settings")
	main._close_overlay()
	await _settle()
	_assert_equal(main.state, main.GameState.PAUSED, "settings closes back to pause")
	_assert_visible(main.get_node("CanvasLayer/PauseMenu"), true, "pause menu returns after settings")

	main.resume_game()
	await _settle()
	_assert_equal(main.state, main.GameState.PLAYING, "resume_game() returns to gameplay")
	_assert_true(not paused, "tree unpauses after resume")

	main._on_level_completed(1)
	await create_timer(1.0, true).timeout
	_quiet_current_level(main)
	await _settle()
	_assert_equal(main.current_level_index, 1, "_on_level_completed advances to level 2")
	_assert_equal(main.state, main.GameState.LEVEL_BRIEFING, "level 2 opens chapter briefing")
	_assert_visible(main.get_node("CanvasLayer/HUD/ChapterPanel"), true, "level 2 briefing is visible")
	main.confirm_level_briefing()
	await _settle()
	_assert_equal(main.state, main.GameState.PLAYING, "level 2 resumes gameplay after briefing")

	main._on_level_completed(2)
	await create_timer(1.0, true).timeout
	_quiet_current_level(main)
	await _settle()
	_assert_equal(main.current_level_index, 2, "_on_level_completed advances to level 3")
	_assert_equal(main.state, main.GameState.LEVEL_BRIEFING, "level 3 opens chapter briefing")
	_assert_visible(main.get_node("CanvasLayer/HUD/ChapterPanel"), true, "level 3 briefing is visible")
	main.confirm_level_briefing()
	await _settle()
	_assert_equal(main.state, main.GameState.PLAYING, "level 3 resumes gameplay after briefing")

	main._on_level_completed(3)
	await _settle()
	_assert_equal(main.state, main.GameState.VICTORY, "final level shows GameState.VICTORY")
	_assert_equal(main.current_level_index, 3, "victory moves beyond final level index")
	_assert_true(main.current_level == null, "current level is cleared after final victory")
	_assert_visible(main.get_node("CanvasLayer/HUD/ResultArt"), true, "ResultArt is visible on victory")
	_assert_visible(main.get_node("CanvasLayer/HUD/ResultArt/VictoryKeyArt"), true, "victory key art is visible")

	main.show_final_victory()
	await _settle()
	_assert_equal(main.state, main.GameState.VICTORY, "show_final_victory() stays in victory state")
	_assert_visible(main.get_node("CanvasLayer/HUD/ResultArt/VictoryKeyArt"), true, "direct victory call keeps victory key art visible")

	main.return_to_main_menu()
	await _settle()
	_assert_equal(main.state, main.GameState.MENU, "return_to_main_menu() restores menu")
	_assert_visible(main.get_node("CanvasLayer/HUD"), false, "HUD hides after returning to menu")
	_assert_visible(main.get_node("CanvasLayer/StartMenu"), true, "start menu is visible after returning")

	root.remove_child(main)
	main.queue_free()
	await _settle()
	_finish()


func _settle() -> void:
	await process_frame
	await process_frame


func _quiet_current_level(main: Node) -> void:
	if main.current_level == null:
		return
	for node: Node in _walk(main.current_level):
		node.set_process(false)
		node.set_physics_process(false)
		node.set_process_unhandled_input(false)


func _walk(node: Node) -> Array[Node]:
	var nodes: Array[Node] = [node]
	for child: Node in node.get_children():
		nodes.append_array(_walk(child))
	return nodes


func _assert_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_fail("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _assert_visible(node: CanvasItem, expected: bool, message: String) -> void:
	if node == null:
		_fail(message + ": node is missing")
	elif node.visible != expected:
		_fail("%s: expected visible=%s, got %s" % [message, str(expected), str(node.visible)])


func _fail(message: String) -> void:
	failures.append(message)


func _finish() -> void:
	if failures.size() > 0:
		for failure: String in failures:
			push_error(failure)
		quit(1)
	else:
		print("Flow smoke passed: menus, credits, pause/settings overlays, level progression, and victory flow are functional.")
		quit(0)
