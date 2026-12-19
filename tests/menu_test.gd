extends SceneTree

const Keyboard := preload("res://scripts/ui/keyboard.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var menu: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _capture("main_menu")
	menu._settings_button.pressed.emit()
	await _capture("keyboard_settings")
	Keyboard.reset()
	var conflict := Keyboard.rebind("interact", KEY_W)
	var changed := Keyboard.rebind("interact", KEY_F)
	var path := "user://test-keys-%d.cfg" % OS.get_process_id()
	var saved := Keyboard.save(path)
	Keyboard.reset()
	var defaults_ok: bool = InputMap.action_get_events("interact")[0].physical_keycode == KEY_E
	Keyboard.load_saved(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var restored: bool = InputMap.action_get_events("interact")[0].physical_keycode == KEY_F
	menu._back()
	menu._start_button.pressed.emit()
	var loading_visible: bool = menu._loading and not menu._home.is_visible_in_tree()
	await _capture("loading")
	for _frame in range(600):
		if current_scene is OfficeSession or (is_instance_valid(menu) and not menu._loading):
			break
		await process_frame
	var ok := not conflict.is_empty() and changed.is_empty() and defaults_ok and restored and saved == OK
	if ok and loading_visible and current_scene is OfficeSession:
		print("PASS: menu, duplicate key rejection, reset, persistence and loading into the office")
		current_scene.interface.quit_requested.emit()
	else:
		push_error("Keyboard or startup regression")
		quit(1)


func _capture(filename: String) -> void:
	await process_frame
	var folder := OS.get_environment("OFFICE_TEST_SCREENSHOTS")
	if not folder.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(filename + ".png"))
