extends Node3D

const CLIPS := [&"Writing", &"Idle", &"Walk", &"HastyWalk"]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			$Staff.play(CLIPS[event.keycode - KEY_1])
			$Desk.visible = event.keycode == KEY_1
			$Orbit.position.z = 0.2 if $Desk.visible else 0.0
		elif event.keycode == KEY_TAB:
			var ids: Array = $Staff.UNIFORMS.keys()
			var index := ids.find(StringName($Staff.uniform))
			$Staff.set_uniform(ids[(index + 1) % ids.size()])
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		$Orbit.rotation.y -= event.relative.x * 0.008
		$Orbit.rotation.x = clampf($Orbit.rotation.x - event.relative.y * 0.008, -1.5, 0.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			$Orbit/Camera.position.z = maxf(1.0, $Orbit/Camera.position.z - 0.2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			$Orbit/Camera.position.z = minf(5.0, $Orbit/Camera.position.z + 0.2)
