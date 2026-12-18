extends SceneTree

const OFFICE_FLOOR := preload("res://scenes/levels/office_floor.tscn")

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Empty scene probes exercise attachment without supplying substitute art.
	var model := PackedScene.new()
	var origin := Node3D.new()
	var packed := model.pack(origin)
	origin.free()
	_check(packed == OK, "Integration probe can be instanced")

	var finish := StandardMaterial3D.new()
	var office: Node3D = OFFICE_FLOOR.instantiate()
	_check_glazing_import(office.get("fixed_window_model"))
	office.set("fixed_window_model", model)
	office.set("fluorescent_fitting_model", model)
	office.set("floor_material", finish)
	root.add_child(office)

	await physics_frame
	await physics_frame

	var floor := office.get_node("Greybox/OfficeFloor")
	var floor_mesh := floor.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D
	_check(floor_mesh != null and floor_mesh.mesh.surface_get_material(0) == finish, "Floor uses the supplied material")
	_check_windows(office)
	_check_fittings(office)
	_check_lightmap(office)
	_check_passing_space(office)
	office.free()

	if _failures == 0:
		print("PASS: office glazing, circulation, fixtures and baked lighting")
	quit(int(_failures > 0))


func _check_glazing_import(model: PackedScene) -> void:
	_check(model != null, "The office uses the delivered window model")
	if model == null:
		return
	var window := model.instantiate()
	var frame := window.find_child("FixedSteelWindow", true, false) as MeshInstance3D
	_check(frame != null and frame.mesh.get_surface_count() == 2, "Window has separate steel and glass surfaces")
	if frame != null and frame.mesh.get_surface_count() == 2:
		var steel := frame.mesh.surface_get_material(0) as BaseMaterial3D
		var glass := frame.mesh.surface_get_material(1) as BaseMaterial3D
		_check(steel != null and steel.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "Steel can cast shadows")
		_check(glass != null and glass.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "Glass has no shadow depth prepass")
	window.free()


func _check_windows(office: Node3D) -> void:
	var windows := office.get_node("WindowOpenings").find_children("*", "Marker3D", true, false)
	_check(windows.size() == 24, "All three exterior window banks are present")
	var space := office.get_world_3d().direct_space_state
	for window: Marker3D in windows:
		var visual := window.get_node_or_null("Visual") as Node3D
		_check(visual != null and visual.transform.is_equal_approx(Transform3D.IDENTITY), "%s uses the sill origin" % window.name)

		var pane := window.get_node_or_null("%sPane" % window.name) as StaticBody3D
		_check(pane != null and not pane.has_node("PlaceholderPane"), "%s omits the temporary pane visual" % window.name)
		var center := window.global_position + Vector3.UP * 0.6
		var inward := -window.global_basis.z
		var ray := PhysicsRayQueryParameters3D.create(center + inward, center - inward, 1)
		var hit := space.intersect_ray(ray)
		_check(pane != null and hit.get("collider") == pane, "%s still blocks interaction" % window.name)


func _check_fittings(office: Node3D) -> void:
	var mounts := office.get_node("Lighting/FixtureMounts").get_children()
	_check(mounts.size() == 63, "Every room and corridor bay has ceiling lights")
	for mount: Marker3D in mounts:
		var visual := mount.get_node_or_null("Visual") as Node3D
		_check(visual != null and is_equal_approx(visual.global_position.y, 3.3), "%s is attached at the ceiling" % mount.name)
		var emitter := mount.get_node_or_null("Emitter") as SpotLight3D
		_check(
			emitter != null and is_equal_approx(emitter.global_position.y, 3.13)
			and (-emitter.global_basis.z).is_equal_approx(Vector3.DOWN),
			"%s keeps its downward emitter below the fitting" % mount.name
		)


func _check_lightmap(office: Node3D) -> void:
	var gi: LightmapGI = office.get_node("OfficeLightmap")
	var data := gi.light_data
	var finishes := office.get_node("Greybox").find_children("Finish", "MeshInstance3D", true, false)
	_check(data.get_user_count() == finishes.size() and not finishes.is_empty(), "Bake covers the generated shell")
	for index in data.get_user_count():
		var path := data.get_user_path(index)
		var target := gi.get_node_or_null(path) as MeshInstance3D
		_check(target != null and target.mesh.add_uv2, "Baked UVs resolve at %s" % path)
	var active := 0
	for mount in office.get_node("Lighting/FixtureMounts").get_children():
		var source: SpotLight3D = mount.get_node("Emitter")
		if source.visible:
			active += 1
			_check(source.light_bake_mode == Light3D.BAKE_STATIC, "Avoid doubling the baked light on walls")
	_check(active == 47, "Lamp layout matches the baked office")


func _check_passing_space(office: Node3D) -> void:
	var world := office.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	var shape := BoxShape3D.new()
	query.shape = shape
	# Maintain a six-metre clear route and two-way traffic through each doorway.
	shape.size = Vector3(6, 1.8, 37)
	query.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.95, -1.2))
	_check(world.intersect_shape(query).is_empty(), "Clear central corridor")
	shape.size = Vector3(3.0, 1.8, 1.8)
	for door in ["XeroxDoor", "SeniorDoor", "RecordsDoor", "VerificationDoor"]:
		var at: Vector3 = office.get_node("Furnishings/" + door).global_position
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.95)
		_check(world.intersect_shape(query).is_empty(), "Clear two-way route at " + door)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
