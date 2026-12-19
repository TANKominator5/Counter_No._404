extends SceneTree

const Steps := preload("res://scripts/systems/footsteps.gd")
var capture := AudioEffectCapture.new()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	var session: OfficeSession = load("res://scenes/levels/office.tscn").instantiate()
	root.add_child(session)
	current_scene = session
	await physics_frame
	var sounds := session.sounds
	var player := session.player
	var camera := player.view_camera
	var visitor := session.visitors.people[0]
	session.visitors.set_physics_process(false)
	sounds.set_process(false)
	var foot: Steps
	for child in visitor.get_children():
		if child is Steps:
			foot = child
	_check(foot != null, "Walking visitor has a spatial source")
	player.position = visitor.position + Vector3.BACK * 3
	for i in 8:
		visitor.position.x += 0.09
		await physics_frame
	_check(foot.stream in Steps.STEPS, "Travelling a stride plays a footstep")
	_check(foot.global_position.distance_to(visitor.global_position) < 0.2, "Steps follow the visitor")
	var first := foot.stream
	for i in 8:
		visitor.position.x += 0.09
		await physics_frame
	_check(first != foot.stream, "Consecutive footsteps use different recordings")
	foot.stop()
	player.position = Vector3(-12, 0.02, -3.5)
	var bus := AudioServer.get_bus_index(&"Office")
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, capture)
	var machine: Node3D = get_nodes_in_group("copiers")[0]
	for direction in [1, -1]:
		var to_machine := machine.global_position - camera.global_position
		camera.look_at(camera.global_position + Vector3(to_machine.x, 0, to_machine.z).rotated(Vector3.UP, direction * PI / 2))
		await physics_frame
		capture.clear_buffer()
		sounds.copy_at(machine)
		# The audio mixer runs in real time, independent of physics ticks.
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < 550:
			await process_frame
		var energy := Vector2.ZERO
		for frame in capture.get_buffer(capture.get_frames_available()):
			energy += frame * frame
		print("Copier stereo energy: ", energy)
		_check(energy.y > energy.x * 1.5 if direction == 1 else energy.x > energy.y * 1.5,
				"Turning reverses the dominant stereo channel")
		sounds._copier.stop()
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	if not failures:
		print("PASS: moving footsteps and camera-relative stereo mix")
	unload_current_scene()
	await process_frame
	# Let the mixer release the final stream playbacks before shutdown.
	OS.delay_msec(120)
	await process_frame
	quit(int(failures > 0))
