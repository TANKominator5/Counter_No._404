extends SceneTree

const PREVIEW := preload("res://scenes/npcs/staff_preview.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var preview := PREVIEW.instantiate()
	root.add_child(preview)
	var staff := preview.get_node("Staff")
	var rig: Skeleton3D = staff.get_node("Rig/Skeleton3D")
	var nib := staff.get_node("Rig/Skeleton3D/Pen/Nib") as Node3D
	var player: AnimationPlayer = staff.player
	var failed := false
	for index in staff.UNIFORMS.size():
		staff.set_uniform(staff.UNIFORMS.keys()[index])
		for i in staff.UNIFORMS.size():
			var head: MeshInstance3D = rig.get_node("Portrait%d" % i)
			if head.visible != (i == index) or not head.material_override.vertex_color_use_as_albedo:
				push_error("Each uniform needs one matching shaded portrait")
				failed = true
	staff.play(&"Listening")
	var head_bone := rig.find_bone("Head")
	if rig.get_bone_global_pose(head_bone).basis.z.y <= 0 or not staff.get_node("WritingProps").visible:
		push_error("The officer must stay seated and look up during conversations")
		failed = true
	for i in range(4):
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_1 + i
		preview._unhandled_input(key)
		player.pause()
		var clip := player.get_animation(player.assigned_animation)
		if player.assigned_animation != preview.CLIPS[i] or clip.loop_mode != Animation.LOOP_LINEAR or nib.is_visible_in_tree() != (i == 0):
			push_error("Unexpected motion or props on preset %d" % i)
			failed = true
		if i == 0:
			var contact := AABB()
			for frame in range(48):
				player.seek(clip.length * frame / 60.0, true)
				await process_frame
				var point := nib.global_position
				if frame == 0:
					contact.position = point
				contact = contact.expand(point)
			if contact.size.x < 0.07 or contact.size.z < 0.012 or contact.position.y < 0.76 or contact.end.y > 0.77:
				push_error("Writing strokes should travel across the sheet at desk height: %s" % contact)
				failed = true
		elif i >= 2:
			var foot := rig.find_bone("FootL")
			var travel := AABB()
			for frame in range(24):
				player.seek(clip.length * frame / 24.0, true)
				var ankle := rig.get_bone_global_pose(foot).origin
				if frame == 0:
					travel.position = ankle
				travel = travel.expand(ankle)
			if travel.position.y < 0.085 or travel.size.y < 0.08 or travel.size.z < (0.8 if i == 3 else 0.6):
				push_error("Incorrect foot travel for %s: %s" % [player.assigned_animation, travel])
				failed = true
		player.seek(clip.length * (0.08 if i >= 2 else 0.29), true)
		await process_frame
		var path := OS.get_environment("OFFICE_TEST_SCREENSHOTS")
		if not path.is_empty() and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join(player.assigned_animation + ".png"))
		key.keycode = KEY_TAB
		preview._unhandled_input(key)
	if not failed:
		print("PASS: staff preview, looped motions and pen contact")
	quit(int(failed))
