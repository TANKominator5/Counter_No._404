extends Control

## One physical folder, shared between free inspection, counters and the copier.
const Keyboard := preload("res://scripts/ui/keyboard.gd")
const Signature := preload("res://scripts/ui/signature_line.gd")
const INK := Color("#263837")
const BLUE := Color("#21447a")
const RED := Color("#923f32")
const PAPER := Color("#fff8e5")
const FAINT := Color("#88846f")
const FORMS := {
	&"school": ["ED  /  01", "Certificate request", "Enter both references from your request letter.",
			"Birth certificate number", "High school ID"],
	&"housing": ["HR  /  02", "Correction of record", "Copy the register entry exactly. Use your request letter for the amendment.",
			"Name as recorded", "Correct legal name"],
	&"identity": ["ID  /  03", "Civilian ID application", "Take both original certificates out of your folder. Sign with your full legal name.",
			"Date of birth  ·  DD Month YYYY", "Full legal name"],
}

signal closed
signal paper_moved
signal submitted(kind: StringName)
var bag: DocumentInventory
var folder_open := false
var writing := false
var moving := false
var _canvas := Control.new()
var _folder := Control.new()
var _sheet := Control.new()
var _fields: Array[LineEdit] = []
var signature: Signature
var _count: Label
var _drafts := {}
var _kind: StringName
var _selected: StringName
var _inspecting := false
var _instruction: String
var _action: String
var _accept: Callable
var _required: StringName
var _camera: Camera3D
var _paper: MeshInstance3D
var _print_view: SubViewport
var _page_control: Control
var _origin: Transform3D
var _fov: float
var _serif := SystemFont.new()
var _pen := SystemFont.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = ["Georgia", "Liberation Serif", "Times New Roman"]
	_pen.font_names = ["Segoe Print", "Comic Sans MS", "Liberation Sans"]
	_pen.font_italic = true
	add_child(_canvas)
	_canvas.size = Vector2(1280, 720)
	for layer in [_sheet, _folder]:
		_canvas.add_child(layer)
		layer.size = _canvas.size
		layer.hide()
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	var factor := minf(size.x / 1280.0, size.y / 720.0)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - _canvas.size * factor) / 2


func _clear(layer: Control) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()


func _rect(parent: Control, bounds: Rect2, color: Color) -> ColorRect:
	var block := ColorRect.new()
	block.position = bounds.position
	block.size = bounds.size
	block.color = color
	block.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(block)
	return block


func _text(parent: Control, value: String, x: int, y: int, width: int, pts := 18, ink := INK, serif := false) -> Label:
	var label := Label.new()
	label.position = Vector2(x, y)
	label.size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	label.add_theme_color_override("font_color", ink)
	label.add_theme_font_size_override("font_size", pts)
	if serif:
		label.add_theme_font_override("font", _serif)
	parent.add_child(label)
	return label


func _button(parent: Control, value: String, x: int, y: int, width: int, callback: Callable) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(width, 38)
	b.text = value
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", BLUE)
	for state in ["hover", "pressed", "focus"]:
		b.add_theme_color_override("font_" + state + "_color", RED)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#3024110e")
		style.border_width_bottom = 1
		style.border_color = RED
		b.add_theme_stylebox_override(state, style)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _page(parent: Control, x: int, ref: String, title: String) -> Control:
	_rect(parent, Rect2(x + 6, 66, 460, 600), Color("#301c1360"))
	var page := _rect(parent, Rect2(x, 60, 460, 600), PAPER)
	_rect(page, Rect2(0, 0, 460, 7), INK)
	_text(page, "D E V A P U R     /     PUBLIC SERVICES", 31, 27, 300, 13)
	_text(page, ref, 306, 26, 126, 14, RED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rect(page, Rect2(30, 57, 400, 1), FAINT)
	_text(page, title, 30, 74, 401, 29, INK, true)
	_rect(page, Rect2(30, 528, 400, 1), FAINT)
	return page


func open_folder(instruction := "", action := "", accept := Callable(), required: StringName = &"") -> void:
	_instruction = instruction
	_action = action
	_accept = accept
	_required = required
	_selected = required
	_inspecting = false
	folder_open = true
	_sheet.hide()
	_folder.show()
	_draw_folder()


func _draw_folder() -> void:
	_clear(_folder)
	_rect(_folder, Rect2(-1500, -1000, 4280, 2720), Color("#08131085"))
	_rect(_folder, Rect2(135, 49, 1030, 650), Color("#130f0b75"))
	_rect(_folder, Rect2(125, 16, 225, 60), Color("#c79956"))
	_text(_folder, "S T U D E N T    /    404", 150, 20, 215, 14)
	_rect(_folder, Rect2(125, 41, 1030, 644), Color("#e3be80"))
	_rect(_folder, Rect2(633, 41, 14, 644), Color("#ba905a"))
	_rect(_folder, Rect2(639, 41, 2, 644), Color("#8b663c"))
	_text(_folder, "Application folder", 164, 69, 430, 34, INK, true)
	_text(_folder, "Select a paper, then take it out to read or present it.", 165, 119, 430, 16)
	var y := 166
	for doc in bag.contents():
		var id := doc.id
		var loose := id in bag.out
		_rect(_folder, Rect2(163, y, 436, 43), PAPER if _selected == id else Color("#f3dfb7"))
		_rect(_folder, Rect2(163, y, 5, 43), RED if loose else INK)
		var tab := _button(_folder, doc.display_name, 177, y + 2, 346, _select.bind(id))
		tab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_text(_folder, "OUT" if loose else "FILED", 529, y + 12, 65, 14, RED if loose else INK)
		y += 50
	_rect(_folder, Rect2(154, 506, 453, 2), Color("#9e753e"))
	var note := _instruction if not _instruction.is_empty() else "Papers marked OUT stay in your hands until you put them back."
	var message := _text(_folder, note, 164, 520, 442, 17)
	if _action:
		_button(_folder, _action, 160, 594, 449, func():
			var error: String = _accept.call()
			if not error.is_empty():
				message.text = error
				message.add_theme_color_override("font_color", RED)
		)
	if not _required:
		_button(_folder, "Return to form" if writing else "Close folder", 160, 634, 320, leave)
	var item := bag.get_item(_selected)
	if not item:
		_text(_folder, "No paper selected", 762, 311, 380, 28, INK, true)
		return
	var loose := item.id in bag.out
	if _inspecting and loose:
		var page := _page(_folder, 673, item.category.to_upper(), item.display_name)
		_text(page, item.description, 31, 157, 400, 18).add_theme_constant_override("line_spacing", 7)
		var stamp := _text(page, item.status.to_upper(), 244, 463, 182, 22, RED)
		stamp.rotation = -0.09
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_button(page, "Turn over", 25, 542, 146, _select.bind(item.id))
		_button(page, "Put in folder", 275, 542, 165, _file.bind(item.id))
	else:
		var jacket := _rect(_folder, Rect2(686, 88, 433, 538), Color("#f8edcf"))
		_text(jacket, item.category.to_upper(), 38, 38, 355, 15, RED)
		_text(jacket, item.display_name, 38, 99, 355, 31, INK, true)
		_rect(jacket, Rect2(38, 205, 355, 1), FAINT)
		_text(jacket, "In hand" if loose else "Inside folder", 38, 222, 350, 18)
		if loose:
			_button(jacket, "Inspect", 35, 430, 157, _inspect.bind(item.id))
			_button(jacket, "Put in folder", 228, 430, 174, _file.bind(item.id))
		else:
			_button(jacket, "Take out", 35, 430, 180, _take.bind(item.id))


func _select(id: StringName) -> void:
	_selected = id
	_inspecting = false
	_draw_folder()


func _take(id: StringName) -> void:
	paper_moved.emit()
	bag.take_out(id)
	_select(id)


func _inspect(id: StringName) -> void:
	paper_moved.emit()
	_inspecting = bag.inspect(id) != null
	_draw_folder()


func _file(id: StringName) -> void:
	paper_moved.emit()
	bag.file(id)
	if id == _required:
		_required = &""
		folder_open = false
		_folder.hide()
		_accept.call()
	else:
		_select(id)


func leave() -> void:
	if moving:
		return
	if _required:
		_select(_required)
		return
	if folder_open:
		folder_open = false
		_folder.hide()
		if writing:
			_sheet.show()
			_update_count()
			return
	if writing:
		await _return_camera()
	closed.emit()


func write(kind: StringName, staff: Node3D, camera: Camera3D, submit: Callable) -> void:
	_kind = kind
	_camera = camera
	_origin = camera.global_transform
	_fov = camera.fov
	_folder.hide()
	folder_open = false
	writing = true
	moving = true
	_clear(_sheet)
	_fields.clear()
	var data: Array = FORMS[kind]
	var page := _page(_sheet, 410, data[0], data[1])
	_text(page, data[2], 30, 126, 398, 17)
	var blank_signature: Array[PackedVector2Array] = []
	var draft: Array = _drafts.get_or_add(kind, ["", "", blank_signature])
	for i in 2:
		var y := 190 + 78 * i
		_text(page, data[3 + i], 30, y, 400, 16)
		var field := LineEdit.new()
		field.position = Vector2(30, y + 23)
		field.size = Vector2(400, 46)
		field.max_length = 42
		field.text = draft[i]
		field.text_changed.connect(func(value: String): draft[i] = value)
		field.add_theme_font_override("font", _pen)
		field.add_theme_font_size_override("font_size", 22)
		field.add_theme_color_override("font_color", BLUE)
		field.add_theme_color_override("caret_color", BLUE)
		for state in ["normal", "focus"]:
			var line := StyleBoxFlat.new()
			line.draw_center = false
			line.border_color = BLUE if state == "focus" else FAINT
			line.border_width_bottom = 1
			field.add_theme_stylebox_override(state, line)
		page.add_child(field)
		_fields.append(field)
	_text(page, "Signature  ·  drag to sign", 30, 351, 290, 16)
	signature = Signature.new()
	signature.strokes = draft[2]
	signature.position = Vector2(30, 375)
	signature.size = Vector2(400, 61)
	page.add_child(signature)
	_button(page, "Clear", 361, 341, 72, signature.clear)
	var error := _text(page, "", 30, 470, 400, 15, RED)
	_button(page, "Open folder", 24, 542, 163, open_folder)
	_button(page, "Hand back", 290, 542, 145, func():
		if moving:
			return
		if not signature.signed():
			error.text = "Sign on the line before handing back the form."
			return
		var result: String = submit.call(_fields[0].text, _fields[1].text)
		if result:
			error.text = result
			return
		_drafts.erase(kind)
		await _return_camera()
		submitted.emit(kind)
	)
	_count = _text(page, "", 30, 439, 400, 15, BLUE)
	_update_count()
	await _handover(staff, page)
	_sheet.show()
	moving = false
	_fields[0].grab_focus()


func _update_count() -> void:
	_count.text = "%s   Folder     /     %d out     /     Esc   Leave" % [Keyboard.label("documents"), bag.out.size()]


func _handover(staff: Node3D, page: Control) -> void:
	# Print the same controls onto the travelling sheet. Switch to native UI
	# once the overhead view is aligned so text and clicks stay precise.
	_page_control = page
	_print_view = SubViewport.new()
	_print_view.size = Vector2i(460, 600)
	_print_view.disable_3d = true
	_print_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_print_view)
	page.reparent(_print_view, false)
	page.position = Vector2.ZERO
	_paper = MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(0.23, 0.30)
	var stock := StandardMaterial3D.new()
	stock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stock.albedo_texture = _print_view.get_texture()
	mesh.material = stock
	_paper.mesh = mesh
	staff.add_child(_paper)
	_paper.position = Vector3(0.14, 0.77, 0.59)
	var end := Vector3(0.24, 0.77, 0.92)
	var overhead := Transform3D(Basis(Vector3.RIGHT, -PI / 2), staff.to_global(end + Vector3.UP * 0.64))
	staff.pass_sheet()
	var pan := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(_paper, "position", end, 0.62).set_delay(0.18)
	pan.tween_property(_camera, "global_transform", overhead, 1.05)
	pan.tween_property(_camera, "fov", 31.42, 1.05)
	await pan.finished
	page.reparent(_sheet, false)
	page.position = Vector2(410, 60)
	_paper.hide()


func _return_camera() -> void:
	moving = true
	_sheet.hide()
	_page_control.reparent(_print_view, false)
	_page_control.position = Vector2.ZERO
	_print_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_paper.show()
	var pan := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(_paper, "position", Vector3(0.14, 0.77, 0.59), 0.46)
	pan.tween_property(_camera, "global_transform", _origin, 0.46)
	pan.tween_property(_camera, "fov", _fov, 0.46)
	await pan.finished
	_paper.queue_free()
	_print_view.queue_free()
	writing = false
	moving = false
