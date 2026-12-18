class_name OfficeUI
extends CanvasLayer

signal modal_changed(open: bool)
signal dialogue_advanced
signal dialogue_dismissed
signal sensitivity_changed(value: float)
signal restart_requested
signal quit_requested
signal menu_requested

enum OfficePanel { NONE, DIALOGUE, DOCUMENTS, JOURNAL, PAUSE, FORM, PRINTING, COMPLETE }

const Keyboard := preload("res://scripts/ui/keyboard.gd")
const TEXT := Color("#f9f7ef")
const SECONDARY := Color("#c3cec9")
const GOLD := Color("#f1ce8b")
const RULE := Color("#ffffff3a")
const ERROR := Color("#ffaf95")

var _mode: OfficePanel = OfficePanel.NONE
var _documents: Array[Dictionary] = []
var _journal: Array[Dictionary] = []
var _sensitivity := 0.12

var _root: Control
var _hud: Control
var _prompt_text: Label
var _objective: Control
var _objective_tween: Tween
var _pending_objective := false
var _objective_title: Label
var _objective_text: Label
var _modal: Control
var _subtitles: Control
var _form: VBoxContainer
var _speaker: Label
var _dialogue_text: Label
var _dialogue_next: Button
var _folio_title: Label
var _folio_status: Label
var _folio_body: Label
var _display_font := SystemFont.new()
var _body_font := SystemFont.new()
var _caption_font := FontVariation.new()
var _progress: ProgressBar
var _collect: Button


func _ready() -> void:
	_display_font.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	_body_font.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "Arial"])
	_body_font.font_weight = 500
	_caption_font.base_font = _body_font
	_caption_font.spacing_glyph = 2
	_build_hud()
	_build_subtitles()
	_build_modal()


func set_interaction_prompt(prompt: String) -> void:
	_prompt_text.text = prompt
	_prompt_text.visible = not prompt.is_empty()


func set_objective(title: String, objective: String) -> void:
	_objective_title.text = title.to_upper()
	_objective_text.text = objective
	_pending_objective = not objective.is_empty()
	if _mode == OfficePanel.NONE:
		_announce_objective()


func _announce_objective() -> void:
	if not _pending_objective:
		return
	_pending_objective = false
	if _objective_tween:
		_objective_tween.kill()
	_objective.modulate.a = 0
	_objective.show()
	_objective_tween = create_tween()
	_objective_tween.tween_property(_objective, "modulate:a", 1.0, 0.35)
	_objective_tween.tween_interval(7.0)
	_objective_tween.tween_property(_objective, "modulate:a", 0.0, 0.8)
	_objective_tween.tween_callback(_objective.hide)


func set_journal(entries: Array[Dictionary]) -> void:
	_journal = entries


func set_documents(entries: Array[Dictionary]) -> void:
	_documents = entries


func open_dialogue(speaker: String, _department: String) -> void:
	_set_mode(OfficePanel.DIALOGUE)
	_speaker.text = speaker.to_upper()


func show_dialogue_line(line: String, page: int, total: int) -> void:
	_dialogue_text.text = line
	_dialogue_next.text = "%s   %s" % [Keyboard.label("interact"), "Continue" if page < total else "Next"]


func close_dialogue() -> void:
	if _mode == OfficePanel.DIALOGUE:
		_close_sheet()


func show_request(office: String, title: String, details: String, action: String, accept: Callable) -> void:
	_open_sheet(OfficePanel.FORM, office, title, 760)
	_label(_form, details, 21)
	var row := _button_row()
	_button(row, "Close", _close_sheet)
	if accept.is_valid():
		_button(row, action, accept).grab_focus()


func show_numbers(letter: DocumentData, submit: Callable) -> void:
	_open_sheet(OfficePanel.FORM, "Education  /  Student register", "High School Certificate", 780)
	var reference := _label(_form, letter.description, 18, SECONDARY)
	reference.hide()
	var inspect := _button(_form, "Inspect Approval Request Letter", reference.show)
	var send := _two_fields("Birth Certificate Number", "High School ID", submit)
	send.disabled = true
	inspect.pressed.connect(func():
		inspect.hide()
		send.disabled = false
	)
	inspect.grab_focus()


func show_record(record: DocumentData, letter: DocumentData, request: Callable) -> void:
	_open_sheet(OfficePanel.FORM, "Housing  /  Register extract", "Compare your residential record", 850)
	_caption(_form, record.display_name)
	_label(_form, record.description, 18)
	_rule(_form)
	_caption(_form, letter.display_name)
	_label(_form, letter.description, 18)
	var row := _button_row()
	_button(row, "Close", _close_sheet)
	_button(row, "Request Revocation and Correction Form", request)


func show_correction(record: DocumentData, letter: DocumentData, submit: Callable) -> void:
	_open_sheet(OfficePanel.FORM, "Housing  /  Residential register", "Revocation and Correction Form", 800)
	_caption(_form, record.display_name)
	_label(_form, record.description, 18)
	_caption(_form, letter.display_name)
	_label(_form, letter.description.get_slice("\n", 0), 18)
	_two_fields("Incorrect name on record", "Corrected full name", submit)


func _two_fields(first: String, second: String, submit: Callable) -> Button:
	var fields: Array[LineEdit] = []
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	_form.add_child(grid)
	for caption in [first, second]:
		_label(grid, caption, 18).autowrap_mode = TextServer.AUTOWRAP_OFF
		var field := LineEdit.new()
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.max_length = 64
		field.add_theme_font_size_override("font_size", 19)
		field.add_theme_font_override("font", _body_font)
		field.add_theme_color_override("font_color", TEXT)
		field.add_theme_color_override("caret_color", GOLD)
		field.add_theme_stylebox_override("normal", _underline(RULE))
		field.add_theme_stylebox_override("focus", _underline(GOLD))
		grid.add_child(field)
		fields.append(field)
	var error := _label(_form, "", 17, ERROR)
	var row := _button_row()
	_button(row, "Cancel", _close_sheet)
	var send := _button(row, "Submit", func():
		var message: String = submit.call(fields[0].text, fields[1].text)
		if not message.is_empty():
			error.text = message
	)
	fields[0].grab_focus()
	return send


func show_id_application(items: Array[DocumentData], submit: Callable) -> void:
	_open_sheet(OfficePanel.FORM, "Civilian Identification  /  New card", "Civilian ID application", 820)
	_label(_form, QuestManager.PERSONAL % QuestManager.FULL_NAME, 18)
	var verify := _check_box("I have verified my name, date of birth and address.")
	_rule(_form)
	var count := _caption(_form, "Attachments   /   0 selected")
	var selected: Array[StringName] = []
	for item in items:
		var option := _check_box("%s   ·   %s" % [item.display_name, item.status])
		option.toggled.connect(func(checked: bool):
			if checked:
				selected.append(item.id)
			else:
				selected.erase(item.id)
			count.text = "ATTACHMENTS   /   %d SELECTED" % selected.size()
		)
	var error := _label(_form, "", 17, ERROR)
	var row := _button_row()
	_button(row, "Cancel", _close_sheet)
	_button(row, "Submit package", func():
		var message: String = submit.call(selected, verify.button_pressed)
		if not message.is_empty():
			error.text = message
	)


func _check_box(text: String) -> CheckBox:
	var option := CheckBox.new()
	option.text = text
	option.add_theme_icon_override("unchecked", preload("res://assets/ui/unselected.svg"))
	option.add_theme_icon_override("checked", preload("res://assets/ui/selected.svg"))
	option.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	option.add_theme_font_override("font", _body_font)
	option.add_theme_font_size_override("font_size", 18)
	option.add_theme_color_override("font_color", SECONDARY)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		option.add_theme_color_override(state, GOLD)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		option.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	option.add_theme_constant_override("h_separation", 12)
	_form.add_child(option)
	return option


func show_printing(remaining: float, collect: Callable) -> void:
	_open_sheet(OfficePanel.PRINTING, "Civilian Identification  /  Card printer", "Civilian ID", 660)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 3
	_progress.show_percentage = false
	for part in ["background", "fill"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = RULE if part == "background" else GOLD
		_progress.add_theme_stylebox_override(part, bar)
	_form.add_child(_progress)
	var row := _button_row()
	_button(row, "Come back later", _close_sheet)
	_collect = _button(row, "Collect Civilian ID", collect)
	update_printing(remaining)


func update_printing(remaining: float) -> void:
	if _mode == OfficePanel.PRINTING:
		_progress.value = 100.0 * (1.0 - remaining / QuestManager.ID_SECONDS)
		_collect.disabled = remaining > 0
		_collect.text = "Printing…" if remaining > 0 else "Collect Civilian ID"


func show_completion(elapsed: float, departments: int, letter: DocumentData) -> void:
	_open_sheet(OfficePanel.COMPLETE, "Main Approval Office  /  Final receipt", "Scholarship approved", 730)
	_label(_form, "Your signed letter is in your folder.", 21)
	_label(_form, letter.description, 18, SECONDARY)
	var seconds := floori(elapsed)
	var minutes := floori(seconds / 60.0)
	var totals := GridContainer.new()
	totals.columns = 2
	totals.add_theme_constant_override("h_separation", 20)
	totals.add_theme_constant_override("v_separation", 8)
	_form.add_child(totals)
	_receipt_line(totals, "Processing time", "%02d:%02d" % [minutes, seconds % 60])
	_receipt_line(totals, "Departments visited", str(departments))
	_rule(_form)
	var actions := _button_row()
	_button(actions, "Main menu", menu_requested.emit)
	_button(actions, "Restart demo", restart_requested.emit).grab_focus()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _mode == OfficePanel.NONE:
			_open_pause()
		elif _mode == OfficePanel.DIALOGUE:
			dialogue_dismissed.emit()
		elif _mode != OfficePanel.COMPLETE:
			_close_sheet()
	elif event.is_action_pressed("interact") and _mode == OfficePanel.DIALOGUE:
		get_viewport().set_input_as_handled()
		dialogue_advanced.emit()
	elif event.is_action_pressed("documents") and _mode in [OfficePanel.NONE, OfficePanel.DOCUMENTS, OfficePanel.JOURNAL]:
		get_viewport().set_input_as_handled()
		if _mode == OfficePanel.DOCUMENTS:
			_close_sheet()
		else:
			_open_documents()
	elif event.is_action_pressed("journal") and _mode in [OfficePanel.NONE, OfficePanel.DOCUMENTS, OfficePanel.JOURNAL]:
		get_viewport().set_input_as_handled()
		if _mode == OfficePanel.JOURNAL:
			_close_sheet()
		else:
			_open_journal()


func _open_documents() -> void:
	_open_sheet(OfficePanel.DOCUMENTS, "Scholarship application", "Documents", 860)
	if _documents.is_empty():
		_label(_form, "The folder is empty.", 23)
	else:
		var open_folder := HBoxContainer.new()
		open_folder.custom_minimum_size.y = 226
		open_folder.add_theme_constant_override("separation", 22)
		_form.add_child(open_folder)
		var tabs := VBoxContainer.new()
		tabs.custom_minimum_size.x = 282
		tabs.visible = _documents.size() > 1
		tabs.add_theme_constant_override("separation", 8)
		open_folder.add_child(tabs)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_folder.add_child(page)
		_folio_title = _label(page, "", 27, TEXT, true)
		_folio_status = _label(page, "", 16, GOLD)
		page.add_theme_constant_override("separation", 10)
		_rule(page)
		_folio_body = _label(page, "", 18)

		for document in _documents:
			var selector := _button(tabs, document["name"], _inspect_document.bind(document))
			selector.alignment = HORIZONTAL_ALIGNMENT_LEFT
			selector.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_inspect_document(_documents[0])

	var actions := _button_row()
	_button(actions, "%s   Close" % Keyboard.label("documents"), _close_sheet).grab_focus()


func _inspect_document(document: Dictionary) -> void:
	_folio_title.text = document["name"]
	_folio_status.text = "%s   /   %s" % [document["category"], document["state"]]
	_folio_status.add_theme_color_override("font_color", ERROR if document["state"] == "Revoked" else GOLD)
	_folio_body.text = document["description"]


func _open_journal() -> void:
	_open_sheet(OfficePanel.JOURNAL, "Counter No. 404", "Journal", 670)
	var history := false
	for index in range(_journal.size() - 1, -1, -1):
		var entry := _journal[index]
		if entry["state"] == "Active":
			_caption(_form, entry["title"])
			_label(_form, entry["objective"], 23)
			_label(_form, entry["description"], 18, SECONDARY)
		else:
			if not history:
				_rule(_form)
				_caption(_form, "Completed")
				history = true
			_label(_form, entry["title"], 18, SECONDARY)
	var actions := _button_row()
	_button(actions, "%s   Close" % Keyboard.label("journal"), _close_sheet).grab_focus()


func _open_pause() -> void:
	_open_sheet(OfficePanel.PAUSE, "Counter No. 404", "Paused", 620)
	_label(_form, "Mouse sensitivity", 20)
	var slider := HSlider.new()
	slider.min_value = 0.03
	slider.max_value = 0.35
	slider.step = 0.01
	slider.value = _sensitivity
	slider.custom_minimum_size.y = 28
	slider.value_changed.connect(_update_sensitivity)
	_form.add_child(slider)
	_label(_form, "%s / %s / %s / %s: walk   •   %s: walk briskly\n%s: interact   •   %s: documents   •   %s: journal" % [
		Keyboard.label("move_forward"), Keyboard.label("move_left"), Keyboard.label("move_backward"),
		Keyboard.label("move_right"), Keyboard.label("sprint"), Keyboard.label("interact"),
		Keyboard.label("documents"), Keyboard.label("journal")], 18, SECONDARY)
	var actions := _button_row()
	_button(actions, "Exit", quit_requested.emit)
	_button(actions, "Main menu", menu_requested.emit)
	_button(actions, "Esc   Resume", _close_sheet).grab_focus()


func _update_sensitivity(value: float) -> void:
	_sensitivity = value
	sensitivity_changed.emit(value)


func _set_mode(mode: OfficePanel) -> void:
	var was_open := _mode != OfficePanel.NONE
	_mode = mode
	_hud.visible = mode == OfficePanel.NONE
	_subtitles.visible = mode == OfficePanel.DIALOGUE
	_modal.visible = not _hud.visible and not _subtitles.visible
	if was_open != (mode != OfficePanel.NONE):
		modal_changed.emit(not was_open)
	if _hud.visible:
		_announce_objective()


func _open_sheet(mode: OfficePanel, letterhead: String, title: String, width: float = 640) -> void:
	_set_mode(mode)
	_form.custom_minimum_size.x = minf(width, _root.size.x * 0.78)
	for child in _form.get_children():
		_form.remove_child(child)
		child.queue_free()
	_caption(_form, letterhead)
	_label(_form, title, 40, TEXT, true)
	_rule(_form)
	(_form.get_parent() as ScrollContainer).scroll_vertical = 0


func _close_sheet() -> void:
	_set_mode(OfficePanel.NONE)


func _build_hud() -> void:
	_root = Control.new()
	add_child(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud = Control.new()
	_root.add_child(_hud)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_objective = Control.new()
	_hud.add_child(_objective)
	_objective.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gradient(_objective, Vector2(0, 1), Vector2(0, 0.64), 0.8)
	var summary := VBoxContainer.new()
	_objective.add_child(summary)
	summary.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	summary.grow_vertical = Control.GROW_DIRECTION_BEGIN
	summary.offset_left = 54
	summary.offset_right = 650
	summary.offset_top = -48
	summary.offset_bottom = -48
	summary.add_theme_constant_override("separation", 5)
	_objective_title = _caption(summary, "")
	_objective_text = _label(summary, "", 21)
	_shadow(_objective_text)
	_shadow(_objective_title)
	var controls := _label(_objective, "%s   Documents      %s   Journal" % [
		Keyboard.label("documents"), Keyboard.label("journal")], 16, SECONDARY)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	controls.offset_left = -480
	controls.offset_right = -54
	controls.offset_top = -74
	controls.offset_bottom = -48
	_shadow(controls)
	_objective.hide()

	var reticle := ColorRect.new()
	_hud.add_child(reticle)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.color = Color("#fbf2d9")
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.offset_left = -2
	reticle.offset_top = -2
	reticle.offset_right = 2
	reticle.offset_bottom = 2

	var prompt_center := CenterContainer.new()
	_hud.add_child(prompt_center)
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_center.offset_left = -220
	prompt_center.offset_right = 220
	prompt_center.offset_top = 98
	prompt_center.offset_bottom = 146
	_prompt_text = _label(prompt_center, "", 19)
	_prompt_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_shadow(_prompt_text)
	_prompt_text.hide()


func _build_subtitles() -> void:
	_subtitles = Control.new()
	_root.add_child(_subtitles)
	_subtitles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gradient(_subtitles, Vector2(0, 1), Vector2(0, 0.54), 0.94)
	var lines := VBoxContainer.new()
	_subtitles.add_child(lines)
	lines.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	lines.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lines.anchor_left = 0.16
	lines.anchor_right = 0.84
	lines.offset_bottom = -30
	lines.offset_top = -30
	lines.add_theme_constant_override("separation", 8)
	_speaker = _caption(lines, "")
	_dialogue_text = _label(lines, "", 24)
	for label in [_speaker, _dialogue_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_shadow(label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 32)
	lines.add_child(actions)
	_button(actions, "Esc   Leave", dialogue_dismissed.emit, 15)
	_dialogue_next = _button(actions, "", dialogue_advanced.emit, 15)
	_subtitles.hide()


func _build_modal() -> void:
	_modal = Control.new()
	_root.add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gradient(_modal, Vector2.ZERO, Vector2.RIGHT, 0.98, 0.25, 0.56)
	var scroll := ScrollContainer.new()
	_modal.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.anchor_left = 0.07
	scroll.anchor_right = 0.94
	scroll.offset_top = 32
	scroll.offset_bottom = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_form = VBoxContainer.new()
	_form.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_form.add_theme_constant_override("separation", 14)
	scroll.add_child(_form)
	_modal.hide()


func _gradient(parent: Control, start: Vector2, end: Vector2, opacity: float, tail := 0.0, stop := 0.12) -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, stop, 1.0])
	ramp.colors = PackedColorArray([Color(0.025, 0.06, 0.055, opacity),
		Color(0.025, 0.06, 0.055, opacity * 0.87), Color(0.025, 0.06, 0.055, tail)])
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_from = start
	texture.fill_to = end
	var wash := TextureRect.new()
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.texture = texture
	parent.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _shadow(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color", Color("#000000d0"))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("shadow_outline_size", 3)


func _caption(parent: Control, text: String) -> Label:
	var caption := _label(parent, text.to_upper(), 15, GOLD)
	caption.add_theme_font_override("font", _caption_font)
	return caption


func _label(parent: Control, text: String, font_size: int, color: Color = TEXT, display: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", _display_font if display else _body_font)
	parent.add_child(label)
	return label


func _button(parent: Container, text: String, callback: Callable, font_size := 18) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", _body_font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", SECONDARY)
	button.add_theme_color_override("font_disabled_color", Color("#8d9995"))
	for state in ["hover", "pressed", "focus"]:
		button.add_theme_color_override("font_" + state + "_color", GOLD)
		button.add_theme_stylebox_override(state, _underline(GOLD))
	for state in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, _underline(Color.TRANSPARENT))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(button)
	button.pressed.connect(callback)
	return button


func _button_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	_form.add_child(row)
	return row


func _receipt_line(grid: GridContainer, caption: String, value: String) -> void:
	_label(grid, caption, 19, SECONDARY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var figure := _label(grid, value, 21)
	figure.autowrap_mode = TextServer.AUTOWRAP_OFF
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = RULE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _underline(ink: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = ink
	style.border_width_bottom = 1
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
