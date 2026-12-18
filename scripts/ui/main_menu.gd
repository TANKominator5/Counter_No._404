extends Control

const Keyboard := preload("res://scripts/ui/keyboard.gd")
const OFFICE := "res://scenes/levels/office.tscn"
const INK := Color("#23392f")
const PAPER := Color("#f2e9d2")
const RULE := Color("#b6ab8e")
const RED := Color("#943d35")
const GOLD := Color("#e1b15f")

var _home: VBoxContainer
var _settings: VBoxContainer
var _keys := {}
var _editing := ""
var _hint: Label
var _settings_button: Button
var _title_font := SystemFont.new()
var _menu: CenterContainer
var _start_button: Button
var _loading := false
var _elapsed := 0.0


func _ready() -> void:
	get_tree().auto_accept_quit = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Keyboard.load_saved()
	_title_font.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	set_process(false)
	_menu = CenterContainer.new()
	add_child(_menu)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sheet := PanelContainer.new()
	_menu.add_child(sheet)
	sheet.custom_minimum_size.x = 584
	sheet.add_theme_stylebox_override("panel", _style(PAPER, INK, 34, 28))
	_home = _column(sheet)
	_settings = _column(sheet)
	_settings.hide()
	_label(_home, "O F F I C E   O F   A C A D E M I C   C L A I M S", 15)
	_rule(_home)
	_label(_home, "Counter No. 404", 58, INK, true)
	_label(_home, "SCHOLARSHIP APPLICATION    /    STUDENT COPY", 15, RED)
	_rule(_home)
	_start_button = _button(_home, "Start Game", _start)
	_start_button.grab_focus()
	_settings_button = _button(_home, "Keyboard Settings", _open_settings)
	_button(_home, "Exit", get_tree().quit)

	_label(_settings, "Keyboard Settings", 35, INK, true)
	_rule(_settings)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 6)
	_settings.add_child(grid)
	for action in Keyboard.ACTIONS:
		var caption := _label(grid, Keyboard.ACTIONS[action], 18)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key := _button(grid, "", _listen.bind(action))
		key.custom_minimum_size = Vector2(180, 38)
		_keys[action] = key
	_hint = _label(_settings, "", 16)
	_hint.custom_minimum_size = Vector2(510, 44)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	_settings.add_child(row)
	_button(row, "Restore Defaults", _reset)
	_button(row, "Back", _back)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#18372e"))
	var center := size * 0.5
	if _loading:
		_draw_loading(center)
		return
	# Offset file jacket and index tab beneath the active sheet.
	var half := Vector2(312, 332 if _settings and _settings.visible else 256)
	draw_rect(Rect2(center - half + Vector2(11, 15), half * 2), Color("#102820"))
	draw_rect(Rect2(center - half, half * 2), Color("#caa76d"))
	draw_rect(Rect2(center - half - Vector2(0, 29), Vector2(163, 32)), Color("#caa76d"))
	draw_string(ThemeDB.fallback_font, center - half + Vector2(16, -7), "FILE    /    404", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	for side in [-1, 1]:
		for i in range(3):
			draw_circle(center + Vector2(side * 302, i * 112 - 112), 4, INK)


func _draw_loading(center: Vector2) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, center.y - 62), "OFFICE OF ACADEMIC CLAIMS",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, GOLD)
	draw_string(_title_font, Vector2(0, center.y + 8), "Counter No. 404",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 56, PAPER)
	var left := center + Vector2(-168, 50)
	draw_line(left, left + Vector2(336, 0), Color(PAPER, 0.2), 2)
	var highlight := left + Vector2(136 * (1.0 - cos(_elapsed * 3.5)), 0)
	draw_line(highlight, highlight + Vector2(64, 0), GOLD, 2)
	draw_string(font, Vector2(0, center.y + 90), "Loading office…",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, PAPER)


func _start() -> void:
	if _loading:
		return
	_loading = true
	_elapsed = 0.0
	_menu.hide()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	queue_redraw()
	if ResourceLoader.load_threaded_request(OFFICE, "PackedScene") != OK:
		_load_failed()
		return
	set_process(true)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	match ResourceLoader.load_threaded_get_status(OFFICE):
		ResourceLoader.THREAD_LOAD_LOADED:
			# Avoid flashing the screen for a single frame on cached starts.
			if _elapsed < 0.65:
				return
			set_process(false)
			var office := ResourceLoader.load_threaded_get(OFFICE) as PackedScene
			if not office or get_tree().change_scene_to_packed(office) != OK:
				_load_failed()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_load_failed()


func _load_failed() -> void:
	set_process(false)
	_loading = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu.show()
	_start_button.text = "Couldn’t load office  ·  Retry"
	_start_button.grab_focus()
	queue_redraw()


func _open_settings() -> void:
	_home.hide()
	_settings.show()
	_refresh()
	_keys["move_forward"].grab_focus()
	queue_redraw()


func _back() -> void:
	_editing = ""
	_settings.hide()
	_home.show()
	_settings_button.grab_focus()
	queue_redraw()


func _refresh() -> void:
	_editing = ""
	for action in _keys:
		_keys[action].text = Keyboard.label(action)
	_hint.text = "Select a control to change it. Esc is reserved for pause and back."
	_hint.add_theme_color_override("font_color", INK)


func _save() -> void:
	_refresh()
	if Keyboard.save() != OK:
		_hint.text = "Could not save these controls to disk."
		_hint.add_theme_color_override("font_color", RED)


func _reset() -> void:
	Keyboard.reset()
	_save()


func _listen(action: String) -> void:
	_refresh()
	_editing = action
	_keys[action].text = "Press a key…"
	_hint.text = "Choose a key for %s. Esc cancels." % Keyboard.ACTIONS[action]


func _input(event: InputEvent) -> void:
	if not _settings.visible or event is not InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _editing.is_empty():
			_back()
		else:
			_refresh()
	elif not _editing.is_empty():
		get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_NONE:
			return
		var error := Keyboard.rebind(_editing, event.physical_keycode)
		if error.is_empty():
			_save()
		else:
			_hint.text = error
			_hint.add_theme_color_override("font_color", RED)


func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	parent.add_child(column)
	return column


func _label(parent: Control, text: String, font_size: int, color := INK, title := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if title:
		label.add_theme_font_override("font", _title_font)
	parent.add_child(label)
	return label


func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = RULE
	line.custom_minimum_size.y = 1
	parent.add_child(line)


func _button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 52
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_stylebox_override("normal", _style(INK, INK))
	button.add_theme_stylebox_override("hover", _style(Color("#456452"), INK))
	button.add_theme_stylebox_override("pressed", _style(RED, RED))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, GOLD))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _style(fill: Color, border: Color, x := 10, y := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_content_margin_all(y)
	style.content_margin_left = x
	style.content_margin_right = x
	return style
