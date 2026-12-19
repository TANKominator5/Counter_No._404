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
	var bus := AudioServer.get_bus_index(&"Office")
	_check(bus > 0 and AudioServer.get_bus_effect_count(bus) > 0 and AudioServer.get_bus_effect(bus, 0) is AudioEffectReverb,
			"Spatial sounds route through office reverb")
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
	await _talk("SeniorOfficer", 0)
	await _click("Present letter")
	_check(_office.quests.active(&"intake"), "Filed documents cannot be presented")
	await _take("Approval Request Letter")
	await _click("Present letter")
	await _press(&"interact")
	await _press(&"interact")
	_check(_office.quests.active(&"school"), "Main officer opens the school mission")
	await _leave(MIDDLE)
	await _enter(SOUTH, EDUCATION)
	await _press(&"documents")
	_check(not _player.controls_enabled, "Tab opens paperwork inspection")
	await _capture("documents")
	await _press(&"documents")
	_check(_player.controls_enabled, "Tab restores player input")
	await _run_errand()
	await _ticks(70)
	_check(_office.interface.desk.writing and _player.view_camera.fov < 40, "Camera follows the form to the desk")
	await _press(&"documents")
	await _click("Approval Request Letter")
	await _click("Inspect")
	await _capture("inspect")
	await _click("Put in folder")
	await _press(&"documents")
	await _fill("wrong", "wrong")
	_check(not _office.quests.inventory.valid(&"school"), "Rejected numbers allow retry")
	await _click("Open folder")
	await _click("Return to form")
	_check(_office.interface.desk._fields[0].text == "wrong", "Opening the folder preserves ink")
	await _press(&"pause")
	await _ticks(32)
	_check(_player.controls_enabled, "Leaving the desk restores control")
	await _talk("Receptionist", 1)
	await _ticks(70)
	_check(_office.interface.desk._fields[0].text == "wrong" and _office.interface.desk.signature.signed(), "Draft survives leaving the desk")
	await _capture("numbers")
	await _fill(QuestManager.BIRTH_NUMBER, QuestManager.SCHOOL_ID)
	await _click("Put in folder")
	_check(is_equal_approx(_player.view_camera.fov, 73), "Handing back returns to first person")
	await _press(&"interact")
	await _leave(SOUTH)
	await _copy_and_file()
	_check(_office.quests.active(&"housing"), "Housing is revealed after the first copy")
	await _enter(NORTH, HOUSING)
	await _pass_circular("RecordsClerk", true)
	await _press(&"interact")
	await _click("Inspect")
	await _capture("record")
	await _click("Put in folder")
	await _click("Request Revocation and Correction Form")
	await _ticks(70)
	await _fill(QuestManager.RECORDED_NAME, QuestManager.FULL_NAME)
	await _click("Put in folder")
	await _press(&"interact")
	_check(_office.quests.inventory.get_item(&"record").status == "Revoked", "Old record is revoked")
	await _leave(NORTH)
	await _copy_and_file()
	await _enter(NORTH, IDENTITY)
	await _pass_circular("VerificationOfficer")
	await _press(&"interact")
	await _ticks(70)
	await _click("Open folder")
	await _take("High School Certificate")
	await _take("Residential Certificate")
	await _click("Return to form")
	await _capture("id_application")
	await _fill(QuestManager.BIRTH_DATE, QuestManager.FULL_NAME)
	_check(_office.quests.id_remaining > 0, "ID printer started")
	var printer := _office.sounds._printer
	_check(printer.playing and absf(printer.stream.get_length() - QuestManager.ID_SECONDS) < 0.05,
			"ID printer plays the full print cycle")
	await _ticks(190)
	await _click("Collect Civilian ID")
	await _click("Put in folder")
	await _press(&"interact")
	await _leave(NORTH)
	await _enter(MIDDLE, APPROVAL)
	await _pass_circular("SeniorOfficer")
	_check(_office.hold.cleared.size() == 4, "All four holds cleared")
	for certificate in ["High School Certificate", "Residential Certificate"]:
		await _click(certificate)
		await _click("Put in folder")
	await _take("Approval Request Letter")
	await _take("Civilian ID")
	await _click("Submit for approval")
	var stamp: AudioStreamPlayer3D = _office.get_node("ApprovalAudio")
	_check(stamp.playing and not (stamp.stream as AudioStreamOggVorbis).loop, "Approval triggers the one-shot stamp")
	await _press(&"interact")
	await _click("Put in folder")
	await _press(&"pause")
	_check(not _player.controls_enabled, "Completion keeps controls locked")
	_check(_office.quests.inventory.valid(&"approved"), "Approved letter is returned at the desk")
	_check(_office.departments_visited.size() == 4, "All four administrative departments are counted once")
	await _capture("completion")
	await _click("Main menu")
	await process_frame
	_check(current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn", "Main menu is accessible after approval")


func _run_errand() -> void:
	var stops := {
		&"records_clerk": [NORTH, HOUSING, "RecordsClerk"],
		&"verification_officer": [NORTH, IDENTITY, "VerificationOfficer"],
		&"senior_officer": [MIDDLE, APPROVAL, "SeniorOfficer"],
	}
	await _talk("Receptionist", 0)
	var hold := _office.hold
	var title: String = hold.issue.title
	await _capture("committee")
	await _click("What does this have to do with my scholarship?")
	for i in 3:
		await _press(&"interact")
	await _click("I’ll collect %s." % hold.issue.item)
	await _press(&"pause")
	_check(hold.issue.title == title and hold.step == hold.Step.FETCH, "Leaving keeps the same errand")
	await _leave(SOUTH)
	for npc in [hold.courier, hold.witness]:
		var stop: Array = stops[npc]
		await _enter(stop[0], stop[1])
		await _talk(stop[2], 2)
		if npc == hold.witness:
			await _click("Inspect")
			_check(hold.receipt in _office.quests.inventory.get_item(&"receipt").description, "Witness issues paper proof")
			await _click("Put in folder")
		await _leave(stop[0])
	_check(hold.step == hold.Step.REPORT and hold.receipt not in _office.interface._journal.back().objective, "Journal keeps the number private")
	await _enter(SOUTH, EDUCATION)
	await _talk("Receptionist", 0)
	await _click(hold.receipt)
	await _press(&"interact")
	await _press(&"interact")


func _pass_circular(station: String, retry := false) -> void:
	await _talk(station, 0)
	var hold := _office.hold
	await _click("Read me the circular.")
	for i in hold.issue.clauses.size() + 1:
		await _press(&"interact")
	if retry:
		await _click(hold.issue.answers[1])
		await _press(&"interact")
		_check(hold.step == hold.Step.READING, "Incorrect answer restarts the circular")
		for i in hold.issue.clauses.size() + 1:
			await _press(&"interact")
	await _click(hold.issue.answers[0])
	await _press(&"interact")


func _enter(hall: Vector2, destination: Vector2) -> void:
	await _walk_to(hall)
	await _walk_to(Vector2(destination.x, hall.y))
	for id in _office.visitors.lines:
		var desk: Vector3 = _office.visitors.desks[id]
		if destination.distance_to(Vector2(desk.x, desk.z + 1.65)) > 0.1:
			continue
		var line: Array = _office.visitors.lines[id]
		var slot := _office.visitors._slot(id, line.size())
		await _walk_to(Vector2(slot.x, slot.z))
		for tick in 6000:
			if line.is_empty() or line.front() == _player:
				break
			await physics_frame
		_check(line.has(_player) and line.front() == _player, "Waited our turn at " + str(id))
		await _ticks(35)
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
	var original := _office.quests.inventory.get_item(_office.quests.current.id)
	await _take(original.display_name)
	_check(_office.sounds._hands.playing, "Taking a document rustles the paper")
	await _click("Generate photocopy")
	var sound := _office.sounds._copier
	_check(sound.playing and sound.global_position.distance_to(Vector3(-12, 0.94, -5.6)) < 0.5,
			"Copier sound comes from the selected machine")
	await _click("Put in folder")
	await _leave(MIDDLE)
	await _enter(MIDDLE, APPROVAL)
	await _talk("SeniorOfficer", 0)
	await _click(original.display_name)
	await _click("Put in folder")
	await _take(original.display_name + " • Copy")
	await _click("File photocopy")
	await _press(&"interact")
	await _leave(MIDDLE)


func _take(title: String) -> void:
	await _click(title)
	await _click("Take out")


func _fill(a: String, b: String) -> void:
	var fields := _office.interface.desk._fields
	fields[0].text = a
	fields[1].text = b
	fields[0].text_changed.emit(a)
	fields[1].text_changed.emit(b)
	var line := _office.interface.desk.signature
	if not line.signed():
		await _click("Hand back")
		_check(_office.interface.desk.writing and not _office.interface.desk.moving, "Unsigned form stays on the desk")
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		down.position = line.global_position + Vector2(10, 30)
		root.push_input(down, true)
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.position = down.position + Vector2(60, -10)
		root.push_input(drag, true)
		down.pressed = false
		down.position = drag.position
		root.push_input(down, true)
		_check(line.signed(), "Mouse stroke signs the page")
	await _click("Hand back")
	await _ticks(32)


func _click(caption: String) -> void:
	for button: Button in _office.interface.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			await _ticks(2)
			return
	_check(false, "Expected an enabled button: " + caption)


func _walk_to(destination: Vector2) -> void:
	_player.view_camera.rotation = Vector3.ZERO
	Input.action_press("move_forward")
	# Errands can send us the full 26 m between north and south in one leg.
	for tick in range(700):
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
