extends SceneTree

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
	var crowd := session.visitors
	var player := session.player
	var line: Array = crowd.lines[crowd.EDUCATION]
	var desk: Vector3 = crowd.desks[crowd.EDUCATION]
	_check(crowd.people.size() == 5 and line.size() == 2, "Five applicants with a real line")
	player.position = desk + Vector3(0, 0.05, 3.67)
	for i in 12:
		await physics_frame
	_check(line.back() == player and line.size() == 3, "Joining at the back reserves a spot")
	_check(crowd._slot(crowd.EDUCATION, 3).z > player.position.z + 1, "Later arrivals wait behind player")
	var second = line[1]
	player.view_camera.look_at(second.position + Vector3.UP * 1.45)
	await physics_frame
	player.interactor.force_raycast_update()
	var hit := player.interactor.get_collider() as InteractionTarget
	_check(hit != null and hit.get_parent() == second, "Visitor is reachable through the interaction ray")
	if hit:
		hit.interact()
		_check(not player.controls_enabled and session.interface._dialogue_text.text == second.profile.story, "Visitor tells their story")
		session._dialogue.advance()
		_check(session.interface._dialogue_text.text == second.profile.requests[0], "Dialogue knows the current errand")
		session._dialogue.advance()
	player.position = desk + Vector3(0.4, 0.01, 1.74)
	for i in 35:
		await physics_frame
	_check(not player.controls_enabled and second.annoyed > 0 and not line.has(player), "Cutting angers a visitor and loses the spot")
	_check(player.position.x - desk.x > 1.4, "Visitor moves player clear of line")
	session._dialogue.dismiss()
	_check(not crowd.can_serve(crowd.EDUCATION), "Cannot talk past the queue from the side")
	await physics_frame
	session._dialogue.dismiss()
	_check(session.quests.active(&"intake"), "Visitors leave scholarship alone")
	player.position = Vector3(0, 0.05, 21.4)
	# Advance the same movement and service loop in larger steps, checking paths
	# against the real walls, counters, door leaves and seating.
	crowd.set_physics_process(false)
	var world := player.get_world_3d().direct_space_state
	var blocked := {}
	for tick in 2300:
		crowd._physics_process(0.1)
		for visitor in crowd.people:
			if visitor.path.is_empty():
				continue
			var a := visitor.position + Vector3.UP * 0.52
			var b: Vector3 = visitor.path.front() + Vector3.UP * 0.52
			if a.distance_to(b) > 0.05:
				var obstacle := world.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
				if obstacle and not blocked.has(visitor):
					blocked[visitor] = true
					_check(false, "%s crossing %s from %s to %s" % [visitor.name, obstacle.collider.get_path(), a, b])
	for visitor in crowd.people:
		_check(visitor.done() and visitor.path.is_empty(), "Completed errands: " + visitor.name)
	if not failures:
		print("PASS: five visitors, conversations, queue etiquette, service and routes")
	unload_current_scene()
	await process_frame
	OS.delay_msec(120)
	await process_frame
	quit(int(failures > 0))
