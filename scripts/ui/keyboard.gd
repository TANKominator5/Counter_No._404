extends RefCounted

const PATH := "user://keyboard.cfg"
const ACTIONS := {
	"move_forward": "Move forward",
	"move_backward": "Move backward",
	"move_left": "Move left",
	"move_right": "Move right",
	"sprint": "Walk briskly",
	"interact": "Interact / continue",
	"documents": "Documents",
	"journal": "Journal",
}


static func label(action: String) -> String:
	var event := InputMap.action_get_events(action)[0] as InputEventKey
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(event.physical_keycode)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode))


static func _assign(action: String, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


static func load_saved(path := PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) == OK:
		for action in ACTIONS:
			var code: int = config.get_value("keys", action, 0)
			if code > 0 and code != KEY_ESCAPE:
				_assign(action, code)


static func save(path := PATH) -> Error:
	var config := ConfigFile.new()
	for action in ACTIONS:
		config.set_value("keys", action, InputMap.action_get_events(action)[0].physical_keycode)
	return config.save(path)


static func reset() -> void:
	for action in ACTIONS:
		var defaults: Dictionary = ProjectSettings.get_setting("input/" + action)
		_assign(action, defaults.events[0].physical_keycode)


static func rebind(action: String, code: Key) -> String:
	for other in ACTIONS:
		if other != action and InputMap.action_get_events(other)[0].physical_keycode == code:
			return "Already assigned to %s. Choose another key." % ACTIONS[other]
	_assign(action, code)
	return ""
