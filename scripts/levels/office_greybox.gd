extends Node3D

## Single-storey public service hall. North is -Z.
const CLEAR_HEIGHT := 3.3
const WALL_THICKNESS := 0.16
const WALL_BOTTOM := 1.03
const DOOR_HEIGHT := 2.1
const DOOR_HALF_WIDTH := 1.0
const OUTER_X := 18.3
const HALL_X := 3.4
const NORTH := -20.7
const SOUTH := 18.3
const NORTH_DIVIDER := -7.5
const SOUTH_DIVIDER := 6.45
const EDUCATION_ENTRY := 14.8
const WINDOW_WIDTH := 1.48
const WINDOW_HEIGHT := 1.22
const PANE_SIZE := Vector3(WINDOW_WIDTH, WINDOW_HEIGHT, 0.028)

const CREAM := preload("res://resources/materials/office_cream_paint.tres")
const LOWER_WALL := preload("res://resources/materials/office_green_paint.tres")
const FLOOR := preload("res://resources/materials/office_floor.tres")
const CEILING := preload("res://resources/materials/office_ceiling.tres")
const GLAZING := preload("res://resources/materials/greybox_glazing.tres")
const BENCH := preload("res://scenes/props/waiting_bench.tscn")
const FILES := preload("res://scenes/props/records_cabinet.tscn")

@export_group("Surface Materials")
@export var floor_material: Material = FLOOR
@export var upper_wall_material: Material = CREAM
@export var lower_wall_material: Material = LOWER_WALL
@export var ceiling_material: Material = CEILING
@export var baked_lighting: LightmapGIData

@export_group("Imported Visuals")
## Origin at the sill midpoint; public face toward local -Z.
@export var fixed_window_model: PackedScene
## Origin at the top mounting face; fitting extends down toward local -Y.
@export var fluorescent_fitting_model: PackedScene

@onready var _geometry: Node3D = $Greybox
@onready var _enamel := _paint("#14473f")
@onready var _brass := _paint("#d7a54b")
@onready var _graphite := _paint("#283438")
@onready var _ivory := _paint("#e3dfce")
@onready var _screen := _paint("#54b9b0")


func _ready() -> void:
	_shell()
	_partitions()
	_copy_room()
	_furnish()
	_wayfinding()
	if fluorescent_fitting_model != null:
		for mount: Marker3D in $Lighting/FixtureMounts.get_children():
			if _add_imported_visual(mount, fluorescent_fitting_model):
				$Lighting.light_tubes(mount)
	# The walls are generated in _ready, so resolve the baked mesh paths last.
	if baked_lighting:
		var gi := LightmapGI.new()
		gi.name = "OfficeLightmap"
		gi.light_data = baked_lighting
		# This atlas has no probe volume. Keep it active even when the camera
		# looks away from the origin at the middle of the corridor.
		RenderingServer.instance_set_ignore_culling(gi.get_instance(), true)
		add_child(gi)


func _shell() -> void:
	var edge := OUTER_X + WALL_THICKNESS / 2
	var depth := SOUTH - NORTH + WALL_THICKNESS
	var center_z := (SOUTH + NORTH) / 2
	_box("OfficeFloor", Vector3(0, -0.12, center_z), Vector3(edge * 2, 0.24, depth), floor_material)
	_box("Ceiling", Vector3(0, CLEAR_HEIGHT + 0.09, center_z), Vector3(edge * 2, 0.18, depth), ceiling_material)
	_box("EntranceLanding", Vector3(0, -0.12, 20.4), Vector3(6.8, 0.24, 4.2), floor_material)

	for x in [-15.0, -11.0, -7.0, 7.0, 11.0, 15.0]:
		_window_mount($WindowOpenings/North, Vector3(x, 1.1, NORTH), PI)
	for z in [-17.3, -13.7, -10.1, -4.2, -0.5, 3.2, 9.3, 12.4, 15.5]:
		_window_mount($WindowOpenings/West, Vector3(-OUTER_X, 1.1, z), -PI/2)
		_window_mount($WindowOpenings/East, Vector3(OUTER_X, 1.1, z), PI/2)
	_wall_with_windows("North", Vector3(-edge, 0, NORTH), Vector3(edge, 0, NORTH), $WindowOpenings/North)
	_wall_with_windows("West", Vector3(-OUTER_X, 0, NORTH), Vector3(-OUTER_X, 0, SOUTH), $WindowOpenings/West)
	_wall_with_windows("East", Vector3(OUTER_X, 0, NORTH), Vector3(OUTER_X, 0, SOUTH), $WindowOpenings/East)
	# Hide the cut wall ends 2 cm inside the entrance posts.
	_doorway("Entrance", Vector3(-edge, 0, SOUTH), Vector3(0, 0, SOUTH), Vector3(edge, 0, SOUTH), 2.02)
	_box("Canopy", Vector3(0, 2.99, 19.55), Vector3(6.8, 0.12, 2.5), _enamel)
	_box("CanopyTrim", Vector3(0, 2.97, 20.81), Vector3(6.8, 0.05, 0.025), _brass)
	for side in [-1.0, 1.0]:
		_box("EntryPost", Vector3(side * 2.08, 1.05, SOUTH), Vector3(0.16, 2.1, 0.28), _enamel)
		_box("LandingSide", Vector3(side * 3.32, 0.52, 20.4), Vector3(0.16, 1.04, 4.2), lower_wall_material)
	_box("LandingEnd", Vector3(0, 0.5, 22.42), Vector3(6.8, 1.0, 0.16), lower_wall_material)


func _window_mount(wall: Node3D, sill: Vector3, yaw: float) -> void:
	var window := Marker3D.new()
	window.name = "%sWindow%d" % [wall.name, wall.get_child_count() + 1]
	window.position = sill
	window.rotation.y = yaw
	wall.add_child(window)


func _partitions() -> void:
	_doorway("Education", Vector3(-HALL_X, 0, SOUTH_DIVIDER), Vector3(-HALL_X, 0, EDUCATION_ENTRY),
			Vector3(-HALL_X, 0, SOUTH), 1.8)
	for side in [-1.0, 1.0]:
		for z in [NORTH_DIVIDER, SOUTH_DIVIDER]:
			_wall("Partition", Vector3(side * OUTER_X, 0, z), Vector3(side * HALL_X, 0, z))
	# Use the authored hinges as the opening centers so doors and collision stay aligned.
	for door in [$Furnishings/XeroxDoor, $Furnishings/SeniorDoor, $Furnishings/RecordsDoor, $Furnishings/VerificationDoor]:
		var at: Vector3 = door.position
		var north := at.z < NORTH_DIVIDER
		# Recess the rough opening behind the stepped jambs and header.
		# The visible frame still defines the 2 m × 2.1 m passage.
		_doorway(door.name, Vector3(at.x, 0, NORTH if north else NORTH_DIVIDER), at,
				Vector3(at.x, 0, NORTH_DIVIDER if north else SOUTH_DIVIDER),
				DOOR_HALF_WIDTH + 0.04, DOOR_HEIGHT + 0.025)


func _wayfinding() -> void:
	_sign("PUBLIC SERVICES   •   MAIN ENTRANCE", Vector3(0, 2.5, SOUTH + 0.11), 0, 5.1)
	_sign("MAIN EXIT", Vector3(0, 2.5, SOUTH - 0.11), 180, 3.6)
	_sign("01   Education Department", Vector3(-3.29, 2.5, EDUCATION_ENTRY), 90, 4.2)
	_sign("02   Housing Department", Vector3(-3.29, 2.5, -11.2), 90, 3.8)
	_sign("03   Civilian Identification Department", Vector3(3.29, 2.5, -11.2), -90, 5.2)
	_sign("04   Main Approval Office", Vector3(3.29, 2.5, 2.6), -90, 3.8)
	_sign("Xerox Room", Vector3(-3.29, 2.5, 2.6), 90, 3.2)
	_sign("WAITING AREA", Vector3(12, 2.25, SOUTH_DIVIDER + 0.11), 0, 3.6)
	_sign("PUBLIC SERVICES   •   COUNTER 404", Vector3(0, 1.85, NORTH + 0.11), 0, 5.0)
	_directory(14.8, "01 Education", "Waiting Area")
	_directory(2.6, "Xerox Room", "04 Main Approval")
	_directory(-11.2, "02 Housing", "03 Civilian ID")
	for x in [-1.75, 1.75]:
		_detail(Vector3(x, 0.002, 3.5), Vector3(0.065, 0.003, 29.5), _brass)


func _directory(z: float, west: String, east: String) -> void:
	_sign("←  %s      %s  →" % [west, east], Vector3(0, 2.56, z), 0, 5.1)
	_sign("←  %s      %s  →" % [east, west], Vector3(0, 2.56, z - 0.051), 180, 5.1)
	for x in [-2.15, 2.15]:
		_detail(Vector3(x, 2.99, z - 0.025), Vector3(0.035, 0.62, 0.035), _graphite)


func _furnish() -> void:
	# Two seating banks with a continuous east-west aisle at z = 12.4.
	for x in [6.8, 9.0, 12.6, 14.8]:
		if x != 9.0:
			_furniture(BENCH, x, 8.3, PI)
			_furniture(BENCH, x, 16.5, 0)
		_furniture(BENCH, x, 10.2, PI)
		_furniture(BENCH, x, 14.6, 0)
	for z in [10.1, 14.7]:
		_furniture(BENCH, 17.5, z, PI/2)
	for z in [-2.8, -0.8, 1.2, 3.2]:
		_furniture(BENCH, -17.45, z, -PI/2)

	_service_counter($Markers/Receptionist, "01   Education")
	_service_counter($Markers/RecordsClerk, "02   Housing")
	_service_counter($Markers/VerificationOfficer, "03   Civilian ID")
	_service_counter($Markers/SeniorOfficer, "04   Main Approval")


func _furniture(scene: PackedScene, x: float, z: float, yaw: float) -> void:
	var item := scene.instantiate() as Node3D
	item.position = Vector3(x, 0, z)
	item.rotation.y = yaw
	$Furnishings.add_child(item, true)


func _service_counter(marker: Marker3D, title: String) -> void:
	var at := marker.position
	var side := signf(at.x)
	# A little reflected light from the desktop reaches faces below the tubes.
	var bounce := OmniLight3D.new()
	bounce.name = "DeskBounce"
	bounce.position = Vector3(-0.38, 1.28, 1.04)
	bounce.omni_range = 2.0
	bounce.light_color = Color("#fff0da")
	bounce.light_energy = 0.66
	bounce.light_specular = 0.0
	bounce.light_bake_mode = Light3D.BAKE_STATIC
	marker.add_child(bounce)
	# Leave a deep, unobstructed queue lane and a cross aisle behind it.
	for direction in [-1.0, 1.0]:
		var wing := at + Vector3(direction * 2.05, 0, 0.72)
		_box("CounterWing", wing + Vector3.UP * 0.36, Vector3(2.58, 0.72, 0.69), _enamel)
		_detail(wing + Vector3.UP * 0.74, Vector3(2.6, 0.04, 0.75), _ivory)
		_detail(wing + Vector3(0, 0.6, 0.35), Vector3(2.58, 0.035, 0.015), _brass)
		_detail(at + Vector3(direction * 1.3, 2.97, 0.72), Vector3(0.03, 0.66, 0.03), _graphite)
	for i in range(4):
		_detail(at + Vector3(0, 0.002, 2.55 + i * 1.12), Vector3(1.35, 0.003, 0.07), _brass)
	_sign(title, at + Vector3(0, 2.55, 0.72), 0, 3.5)
	for offset in [2.8, 5.0, 7.2]:
		_furniture(BENCH, side * 17.35, at.z + offset, side * PI/2)
	for offset in [0.0, 1.25, 2.5]:
		_furniture(FILES, side * 5.35, at.z - 1.55 + offset, -side * PI/2)


func _copy_room() -> void:
	_sign("SELF SERVICE   /   A4  •  A3", Vector3(-12, 2.05, NORTH_DIVIDER + 0.11), 0, 4.8)
	for x in [-15, -12, -9]:
		var base := Vector3(x, 0, -5.6)
		var copier := _box_body("Copier", base + Vector3(0, 0.58, 0), Vector3(0.92, 1.16, 0.8))
		copier.set_script(InteractionTarget)
		copier.collision_layer = 5
		copier.add_to_group("copiers")
		_geometry.add_child(copier, true)
		_add_box_mesh(copier, Vector3(0.88, 0.9, 0.76), _ivory).position.y = -0.13
		_detail(base + Vector3(0, 0.92, 0), Vector3(0.92, 0.09, 0.8), _graphite)
		_detail(base + Vector3(0, 1.01, -0.06), Vector3(0.9, 0.1, 0.64), _ivory)
		_detail(base + Vector3(-0.1, 1.11, -0.08), Vector3(0.58, 0.1, 0.42), _graphite)
		_detail(base + Vector3(-0.1, 1.17, -0.08), Vector3(0.4, 0.025, 0.31), _ivory)
		_detail(base + Vector3(0, 0.7, 0.38), Vector3(0.72, 0.19, 0.02), _graphite)
		_detail(base + Vector3(-0.08, 0.63, 0.45), Vector3(0.3, 0.02, 0.16), _ivory)
		_detail(base + Vector3(0.24, 0.93, 0.405), Vector3(0.2, 0.06, 0.02), _screen)
		for y in [0.19, 0.42]:
			_detail(base + Vector3(0, y, 0.39), Vector3(0.26, 0.035, 0.04), _graphite)
	for center in [-14.5, -9.5]:
		_box("SortingCounter", Vector3(center, 0.43, 5.1), Vector3(3.6, 0.86, 0.74), _enamel)
		_detail(Vector3(center, 0.89, 5.1), Vector3(3.66, 0.06, 0.8), _ivory)
		for x in [center - 1.25, center - 0.8, center - 0.35]:
			_detail(Vector3(x, 0.945, 5.1), Vector3(0.36, 0.05, 0.48), _brass)
			_detail(Vector3(x, 1.01, 5.1), Vector3(0.32, 0.08, 0.44), _ivory)


func _wall_with_windows(block_name: String, start: Vector3, end: Vector3, openings: Node3D) -> void:
	var along := start.direction_to(end)
	var half_window := along * (WINDOW_WIDTH * 0.5)
	var cursor := start
	# Markers are ordered along the wall and placed at the sill center.
	for window: Marker3D in openings.get_children():
		var sill := window.position
		var ground := Vector3(sill.x, 0.0, sill.z)
		var left := ground - half_window
		var right := ground + half_window
		_wall(block_name, cursor, left)
		_wall(block_name + "Sill", left, right, sill.y)
		var head := sill.y + WINDOW_HEIGHT
		_wall_band(block_name + "Header", left, right, head, CLEAR_HEIGHT - head, upper_wall_material)
		_add_window_pane(window)
		cursor = right
	_wall(block_name, cursor, end)


func _add_window_pane(window: Marker3D) -> void:
	# The blocker stays in place regardless of which visual is fitted.
	var center := Vector3(0, WINDOW_HEIGHT * 0.5, 0.05)
	var pane := _box_body(window.name + "Pane", center, PANE_SIZE)
	window.add_child(pane)
	if not _add_imported_visual(window, fixed_window_model):
		var placeholder := _add_box_mesh(pane, PANE_SIZE, GLAZING)
		placeholder.name = &"PlaceholderPane"
		placeholder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_imported_visual(mount: Marker3D, model: PackedScene) -> bool:
	if model == null or not model.can_instantiate():
		return false
	var visual := model.instantiate()
	if visual is not Node3D:
		visual.free()
		push_warning("Architecture visual at %s must be a 3D scene." % mount.name)
		return false

	visual.name = &"Visual"
	mount.add_child(visual)
	return true


func _doorway(block_name: String, start: Vector3, door: Vector3, end: Vector3, radius: float, height := DOOR_HEIGHT) -> void:
	var half_width := start.direction_to(end) * radius
	_wall(block_name, start, door - half_width)
	_wall(block_name, door + half_width, end)
	_wall_band(block_name + "Lintel", door - half_width, door + half_width, height, CLEAR_HEIGHT - height, upper_wall_material)


func _wall(block_name: String, start: Vector3, end: Vector3, height: float = CLEAR_HEIGHT) -> void:
	_wall_band(block_name, start, end, 0.0, WALL_BOTTOM, lower_wall_material)
	_wall_band(block_name, start, end, WALL_BOTTOM, height - WALL_BOTTOM, upper_wall_material)


func _wall_band(block_name: String, start: Vector3, end: Vector3, base: float, height: float, material: Material) -> void:
	var span := (end - start).abs()
	var size := Vector3(maxf(span.x, WALL_THICKNESS), height, maxf(span.z, WALL_THICKNESS))
	var center := (start + end) * 0.5 + Vector3.UP * (base + height * 0.5)
	_box(block_name, center, size, material)


func _box(block_name: String, center: Vector3, size: Vector3, material: Material) -> void:
	var body := _box_body(block_name, center, size)
	_geometry.add_child(body, true)
	var surface := _add_box_mesh(body, size, material)
	if material in [floor_material, upper_wall_material, lower_wall_material, ceiling_material]:
		surface.name = "Finish"
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		surface.mesh.add_uv2 = true
		surface.mesh.uv2_padding = 1.0


func _box_body(block_name: String, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = block_name
	body.position = center
	body.collision_mask = 2

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body


func _add_box_mesh(body: Node3D, size: Vector3, material: Material) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	surface.mesh = mesh
	body.add_child(surface)
	return surface


func _paint(color: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	return material


func _detail(center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var surface := _add_box_mesh(_geometry, size, material)
	surface.position = center
	return surface


func _sign(text: String, location: Vector3, yaw: float, width := 2.1) -> void:
	var board := _detail(location, Vector3(width, 0.5, 0.05), _enamel)
	board.rotation_degrees.y = yaw
	var trim := _add_box_mesh(board, Vector3(width, 0.022, 0.052), _brass)
	trim.position.y = -0.225
	var label := Label3D.new()
	label.position = Vector3(0, 0.01, 0.028)
	label.font_size = 42
	var length := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
	label.pixel_size = minf(0.007, (width - 0.24) / length)
	label.outline_size = 0
	label.modulate = Color("#fff5da")
	label.text = text
	board.add_child(label)
