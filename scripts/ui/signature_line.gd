extends Control

const INK := Color("#21447a")
var strokes: Array[PackedVector2Array] = []
var _drawing := false


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_CROSS
	clip_contents = true
	mouse_exited.connect(func(): _drawing = false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drawing = event.pressed
		if _drawing:
			strokes.append(PackedVector2Array([event.position]))
		accept_event()
	elif event is InputEventMouseMotion and _drawing:
		strokes[-1].append(event.position)
		queue_redraw()
		accept_event()


func _draw() -> void:
	draw_line(Vector2(0, size.y - 5), Vector2(size.x, size.y - 5), Color("#88846f"))
	for stroke in strokes:
		if stroke.size() > 1:
			draw_polyline(stroke, INK, 2.0, true)


func signed() -> bool:
	var length := 0.0
	for stroke in strokes:
		for i in range(1, stroke.size()):
			length += stroke[i].distance_to(stroke[i - 1])
	return length >= 25.0


func clear() -> void:
	strokes.clear()
	_drawing = false
	queue_redraw()
