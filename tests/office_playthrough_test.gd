extends SceneTree

const OFFICE := preload("res://scenes/levels/office.tscn")
const SOUTH := Vector2(0, 14.8)
const MIDDLE := Vector2(0, 2.6)
const NORTH := Vector2(0, -11.2)
const EDUCATION := Vector2(-12, 11)
const APPROVAL := Vector2(12, -2.9)
const HOUSING := Vector2(-12, -16.1)
const IDENTITY := Vector2(12, -16.1)
const XEROX := Vector2(-12, -4.2)

var _office: OfficeSession
var _player: FirstPersonPlayer
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_office = OFFICE.instantiate()
	root.add_child(_office)
	current_scene = _office
	_player = _office.player
	await _ticks(8)
	_check(_player.is_on_floor(), "Player settles onto the entrance landing")
	_check_window_colliders()
	var office_tone: AudioStreamPlayer = _office.get_node("OfficeAmbience")
	var corridor_tone: AudioStreamPlayer3D = _office.get_node("CorridorAmbience")
	_check(office_tone.playing and (office_tone.stream as AudioStreamOggVorbis).loop, "Office room tone starts and loops")
	_check(corridor_tone.playing and (corridor_tone.stream as AudioStreamOggVorbis).loop, "Corridor room tone starts and loops")
	for door in ["XeroxDoor", "SeniorDoor", "RecordsDoor", "VerificationDoor"]:
		var path := "Furnishings/%s/Model/InteriorDoor/DoorLeaf" % door
		var leaf := _office.office.get_node_or_null(path) as MeshInstance3D
		_check(
			leaf != null and is_equal_approx(leaf.rotation_degrees.y, -130.0) and leaf.has_node("LeafBody/Collision"),
			"%s has an open leaf with its own collider" % door
		)
	await _playthrough()
	if _failures == 0:
		print("PASS: office movement, raycast dialogue, modal controls and application completion")
	unload_current_scene()
	await process_frame
	# The mixer uses wall time even when the test advances with --fixed-fps.
	OS.delay_msec(120)
	await process_frame
	quit(int(_failures > 0))


func _check_window_colliders() -> void:
	var openings := _office.office.get_node("WindowOpenings")
	var world := _player.get_world_3d().direct_space_state
	var windows := openings.find_children("*", "Marker3D", true, false)
	_check(windows.size() == 24, "All exterior window banks are installed")
	for marker: Marker3D in windows:
		var center := marker.global_position + Vector3.UP * 0.6
		var inward := -marker.global_basis.z
		var query := PhysicsRayQueryParameters3D.create(center + inward, center - inward, 1)
		var hit := world.intersect_ray(query)
		var collider := hit.get("collider") as StaticBody3D
		_check(collider != null and collider.name == marker.name + "Pane", "Solid glazing closes %s" % marker.name)


func _playthrough() -> void:
	# Movement, interaction, and UI use the same actions as normal play.
	_player.view_camera.look_at(_player.view_camera.global_position + Vector3.FORWARD)
	await _capture("entrance")
	await _press(&"pause")
	_check(not _player.controls_enabled, "Escape pauses first-person controls")
	await _press(&"pause")
	_check(_player.controls_enabled, "Escape resumes first-person controls")
	await _walk_to(Vector2(0, 21.85))
	_check(_player.controls_enabled, "Early departure does not open the completion screen")
	await _walk_to(Vector2(0, 12.4))
	await _walk_to(Vector2(11, 12.4))
	_check(_office.departments_visited.is_empty(), "Waiting area is separate from Education")
	await _capture("waiting_area")
	await _walk_to(Vector2(0, 12.4))
	await _enter(SOUTH, EDUCATION)
	await _check_reception_occlusion()
	await _talk("Receptionist", 1)
	_check(_office.quests.active(&"intake"), "Education cannot start the application")
	await _press(&"journal")
	_check(not _player.controls_enabled, "J opens a modal journal")
	await _capture("journal")
	await _press(&"journal")
	_check(_player.controls_enabled, "J closes the journal")

	await _leave(SOUTH)
	await _walk_to(Vector2(0, 5.3))
	_player.rotation.y = -PI / 2
	Input.action_press("move_forward")
	await _ticks(90)
	Input.action_release("move_forward")
	await _ticks(9)
	_check(_player.position.x > 2.8 and _player.position.x < 3.2, "The player slides to a stop at the partition")
	await _walk_to(Vector2(0, 5.3))
	await _walk_to(MIDDLE)
	_player.view_camera.look_at(Vector3(-3.4, 1.1, 2.6))
	await _capture("xerox_door")
	await _enter(MIDDLE, APPROVAL)
	await _talk("SeniorOfficer", 2, true)
	_check(_office.quests.active(&"intake"), "Esc cancels intake")
	await _talk("SeniorOfficer", 2)
	_check(_office.quests.active(&"school"), "Main officer opens the school mission")
	await _leave(MIDDLE)
	await _enter(SOUTH, EDUCATION)
	await _press(&"documents")
	_check(not _player.controls_enabled, "Tab opens paperwork inspection")
	await _capture("documents")
	await _press(&"documents")
	_check(_player.controls_enabled, "Tab restores player input")
	await _talk("Receptionist", 1)
	await _click("Inspect Approval Request Letter")
	await _fill("wrong", "wrong")
	_check(not _office.quests.inventory.valid(&"school"), "Rejected numbers allow retry")
	await _capture("numbers")
	await _fill(QuestManager.BIRTH_NUMBER, QuestManager.SCHOOL_ID)
	await _press(&"interact")
	await _leave(SOUTH)
	await _copy_and_file()
	_check(_office.quests.active(&"housing"), "Housing is revealed after the first copy")
	await _enter(NORTH, HOUSING)
	await _talk("RecordsClerk", 1)
	await _capture("record")
	await _click("Request Revocation and Correction Form")
	await _fill(QuestManager.RECORDED_NAME, QuestManager.FULL_NAME)
	await _press(&"interact")
	_check(_office.quests.inventory.get_item(&"record").status == "Revoked", "Old record is revoked")
	await _leave(NORTH)
	await _copy_and_file()
	await _enter(NORTH, IDENTITY)
	await _talk("VerificationOfficer", 1)
	var options := _office.interface._form.find_children("*", "CheckBox", true, false)
	for i in [0, 2, 4]:
		options[i].button_pressed = true
	await _capture("id_application")
	await _click("Submit package")
	_check(_office.quests.id_remaining > 0, "ID printer started")
	await _ticks(190)
	await _click("Collect Civilian ID")
	await _press(&"interact")
	await _leave(NORTH)
	await _enter(MIDDLE, APPROVAL)
	await _talk("SeniorOfficer", 0)
	await _click("Submit for approval")
	var stamp: AudioStreamPlayer3D = _office.get_node("ApprovalAudio")
	_check(stamp.playing and not (stamp.stream as AudioStreamOggVorbis).loop, "Approval triggers the one-shot stamp")
	await _press(&"interact")
	await _press(&"pause")
	_check(not _player.controls_enabled, "Completion keeps controls locked")
	_check(_office.quests.inventory.valid(&"approved"), "Approved letter is returned at the desk")
	_check(_office.departments_visited.size() == 4, "All four administrative departments are counted once")
	await _capture("completion")
	await _click("Main menu")
	await process_frame
	_check(current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn", "Main menu is accessible after approval")


func _enter(hall: Vector2, destination: Vector2) -> void:
	await _walk_to(hall)
	await _walk_to(Vector2(destination.x, hall.y))
	await _walk_to(destination)


func _leave(hall: Vector2) -> void:
	await _walk_to(Vector2(_player.position.x, hall.y))
	await _walk_to(hall)


func _copy_and_file() -> void:
	await _enter(MIDDLE, XEROX)
	_player.view_camera.look_at(Vector3(-12, 0.94, -5.6))
	await _ticks(3)
	await _capture("xerox_room")
	await _press(&"interact")
	await _click("Generate photocopy")
	await _click("Close")
	await _leave(MIDDLE)
	await _enter(MIDDLE, APPROVAL)
	await _talk("SeniorOfficer", 0)
	await _click("File photocopy")
	await _press(&"interact")
	await _leave(MIDDLE)


func _fill(a: String, b: String) -> void:
	var fields := _office.interface._form.find_children("*", "LineEdit", true, false)
	fields[0].text = a
	fields[1].text = b
	await _click("Submit")


func _click(caption: String) -> void:
	for button: Button in _office.interface._form.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			await _ticks(2)
			return
	_check(false, "Expected an enabled button: " + caption)


func _walk_to(destination: Vector2) -> void:
	_player.view_camera.rotation = Vector3.ZERO
	Input.action_press("move_forward")
	for tick in range(450):
		var position := Vector2(_player.position.x, _player.position.z)
		if position.distance_to(destination) < 0.13:
			break
		var offset := destination - position
		_player.rotation.y = atan2(-offset.x, -offset.y)
		await physics_frame
	Input.action_release("move_forward")
	await _ticks(9)
	var final := Vector2(_player.position.x, _player.position.z)
	_check(final.distance_to(destination) < 0.25, "Walked to %s (reached %s)" % [destination, final])


func _talk(station: String, pages: int, dismiss: bool = false) -> void:
	var employee: Marker3D = _office.office.get_node("Markers/" + station)
	var target := employee.global_position + Vector3.UP * 1.62
	_player.view_camera.look_at(target)
	await _ticks(2)
	var hit := _player.interactor.get_collider() as InteractionTarget
	_check(hit != null and hit.get_parent() == employee, "Ray sees %s from the public side of the desk" % station)
	await _capture(station)
	await _press(&"interact")
	_check(not _player.controls_enabled, "Dialogue suspends player controls: " + station)
	if station == "Receptionist" and not dismiss:
		await _capture("reception_dialogue")
	if dismiss:
		await _press(&"pause")
	else:
		for _page in range(pages):
			await _press(&"interact")


func _check_reception_occlusion() -> void:
	var receptionist := _office.office.get_node("Markers/Receptionist") as Marker3D
	var aim := receptionist.global_position + Vector3.UP * 1.62
	_player.view_camera.look_at(aim)
	await _ticks(2)
	_check(_player.interactor.get_collider() is InteractionTarget, "Receptionist is in reach")

	var barrier := StaticBody3D.new()
	var blocker := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 2.2, 0.4)
	blocker.shape = box
	barrier.add_child(blocker)
	_office.add_child(barrier)
	barrier.global_position = (_player.view_camera.global_position + aim) * 0.5
	await _ticks(2)
	_check(_player.interactor.get_collider() == barrier, "A wall blocks the shared interaction ray")
	await _press(&"interact")
	_check(_player.controls_enabled, "E cannot interact through solid collision")
	barrier.queue_free()
	await _ticks(2)


func _press(action: StringName) -> void:
	var binding := InputMap.action_get_events(action)[0] as InputEventKey
	var event: InputEventKey = binding.duplicate()
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release: InputEventKey = binding.duplicate()
	Input.parse_input_event(release)
	await process_frame


func _ticks(count: int) -> void:
	for _tick in range(count):
		await physics_frame


func _capture(name: String) -> void:
	var destination := OS.get_environment("OFFICE_TEST_SCREENSHOTS")
	if destination.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png(destination.path_join(name + ".png"))
	_check(result == OK, "Captured " + name)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
