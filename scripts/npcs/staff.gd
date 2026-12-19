extends Node3D

const UNIFORMS := {
	&"receptionist": preload("res://assets/models/characters/receptionist_uniform.png"),
	&"records_clerk": preload("res://assets/models/characters/records_clerk_uniform.png"),
	&"verification_officer": preload("res://assets/models/characters/verification_officer_uniform.png"),
	&"senior_officer": preload("res://assets/models/characters/senior_officer_uniform.png"),
}

## The rig faces +Z. Translate its parent at these speeds for planted steps.
const WALK_SPEED := 1.26 / 1.08
const HASTY_SPEED := 1.68 / 0.72

@export_enum("receptionist", "records_clerk", "verification_officer", "senior_officer")
var uniform: String = "receptionist"
var civilian := false
@export_enum("Idle", "Writing", "Listening", "Walk", "HastyWalk") var motion: String = "Idle"

@onready var player: AnimationPlayer = $Rig/AnimationPlayer
var _pen: BoneAttachment3D


func _ready() -> void:
	set_uniform(uniform)
	if not civilian:
		_make_writing_props()
	play(motion)


func set_up_counter() -> void:
	# Writing mat on the visitor side of the counter and a spare ballpoint.
	_block(self, Vector3(0.24, 0.763, 0.864), Vector3(0.59, 0.005, 0.45), Color("#21463e"))
	for x in [-0.046, 0.526]:
		_block(self, Vector3(x, 0.766, 0.864), Vector3(0.001, 0.0004, 0.43), Color("#987a48"))
	_block(self, Vector3(0.412, 0.772, 0.91), Vector3(0.01, 0.01, 0.143), Color("#152d61"))
	_block(self, Vector3(0.412, 0.772, 0.887), Vector3(0.011, 0.011, 0.005), Color("#d9b46d"))
	_block(self, Vector3(0.412, 0.778, 0.862), Vector3(0.003, 0.002, 0.036), Color("#d9b46d"))
	_block(self, Vector3(0.412, 0.772, 0.987), Vector3(0.004, 0.004, 0.012), Color("#333738"))


func set_uniform(id: StringName) -> void:
	uniform = id
	var fabric := StandardMaterial3D.new()
	fabric.albedo_texture = UNIFORMS[id]
	fabric.albedo_color = Color("#e1ded9")
	fabric.vertex_color_use_as_albedo = true
	fabric.roughness = 0.91
	fabric.metallic_specular = 0.18
	$Rig/Skeleton3D/Staff.material_override = fabric
	$Rig/Skeleton3D/Staff.visible = not civilian
	$Rig/Skeleton3D/Civilian.visible = civilian
	if civilian:
		$Rig/Skeleton3D/Civilian.material_override = fabric.duplicate()
	var selected := UNIFORMS.keys().find(id)
	for i in UNIFORMS.size():
		var portrait: MeshInstance3D = $Rig/Skeleton3D.get_node("Portrait%d" % i)
		portrait.visible = i == selected
		portrait.material_override = fabric


func play(clip: StringName, blend := 0.0) -> void:
	motion = clip
	$WritingProps.visible = clip in [&"Writing", &"Listening"]
	if _pen:
		_pen.visible = $WritingProps.visible
	player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(clip, blend)
	player.advance(0)
	if _pen:
		# Keep the pen in the evaluated hand pose before the next skeleton update.
		var skeleton: Skeleton3D = $Rig/Skeleton3D
		_pen.transform = skeleton.get_bone_global_pose(_pen.get_bone_idx())


func carry_file(shirt: Color, cover: Color) -> void:
	_contact_shadow(self, Vector3(0, 0.006, 0.04), Vector2(0.85, 0.65))
	$Rig/Skeleton3D/Civilian.material_override.albedo_color = shirt
	var hand := BoneAttachment3D.new()
	$Rig/Skeleton3D.add_child(hand)
	hand.bone_name = &"HandL"
	_block(hand, Vector3(0.043, -0.17, 0), Vector3(0.018, 0.246, 0.32), cover)
	_block(hand, Vector3(0.043, -0.166, 0), Vector3(0.012, 0.245, 0.31), Color("#eee3c9"))
	_block(hand, Vector3(0.053, -0.11, 0.06), Vector3(0.002, 0.045, 0.115), Color("#eee3c9"))


func pass_sheet() -> void:
	# The seated writing pose puts the left fingertips on the near edge of the form.
	var previous := motion
	play(&"Writing")
	player.pause()
	_pen.hide()
	var rig: Skeleton3D = $Rig/Skeleton3D
	var elbow := rig.find_bone("ForearmL")
	var start := rig.get_bone_pose_rotation(elbow)
	var shoulder := rig.get_bone_global_pose(rig.find_bone("ArmL")).basis
	var turn := Quaternion(shoulder.inverse() * Vector3.UP, 0.78)
	var reach := create_tween().set_trans(Tween.TRANS_SINE)
	reach.tween_method(func(q: Quaternion): rig.set_bone_pose_rotation(elbow, q), start, turn * start, 0.48)
	reach.tween_method(func(q: Quaternion): rig.set_bone_pose_rotation(elbow, q), turn * start, start, 0.44)
	reach.tween_callback(play.bind(previous))


func _make_writing_props() -> void:
	_pen = BoneAttachment3D.new()
	var props := $WritingProps
	var frame := Color("#333738")
	var cushion := Color("#375951")
	for x in [-0.205, 0.205]:
		for z in [-0.18, 0.18]:
			_block(props, Vector3(x, 0.21, z), Vector3(0.032, 0.42, 0.032), frame)
		_block(props, Vector3(x, 0.63, -0.21), Vector3(0.032, 0.48, 0.032), frame)
	_block(props, Vector3(0, 0.42, 0), Vector3(0.49, 0.065, 0.46), cushion)
	_block(props, Vector3(0, 0.804, -0.204), Vector3(0.48, 0.245, 0.06), cushion)

	# The existing desk surface is 0.76 m high and starts at z = 0.345.
	_block(props, Vector3(-0.069, 0.762, 0.542), Vector3(0.235, 0.005, 0.312), Color("#fff9e5"))
	for i in range(8):
		_block(props, Vector3(-0.069, 0.7646, 0.454 + 0.025 * i),
				Vector3(0.196, 0.0002, 0.0013), Color("#8f9ca4"))
	_block(props, Vector3(-0.069, 0.7646, 0.666), Vector3(0.12, 0.0002, 0.009), frame)

	# Soft contact beneath the wrists, including the part resting on the paper.
	for x in [-0.14, 0.1]:
		_contact_shadow(props, Vector3(x, 0.7653, 0.46), Vector2(0.21, 0.22))
	_make_pen(frame)


func _contact_shadow(parent: Node3D, at: Vector3, size: Vector2) -> void:
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("#261b16ab"), Color("#261b1600")])
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1, 0.5)
	var contact := StandardMaterial3D.new()
	contact.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contact.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	contact.albedo_texture = shade
	var patch := PlaneMesh.new()
	patch.size = size
	patch.material = contact
	var shadow := MeshInstance3D.new()
	shadow.mesh = patch
	shadow.position = at
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)


func _make_pen(frame: Color) -> void:
	_pen.name = "Pen"
	$Rig/Skeleton3D.add_child(_pen)
	_pen.bone_name = &"HandR"
	# Local -Y follows the fingers; +Z points out of the back of the hand.
	var tip := Node3D.new()
	tip.name = "Nib"
	tip.position = Vector3(0.036, -0.115, -0.055)
	tip.rotation.x = 1.08
	_pen.add_child(tip)
	_block(tip, Vector3(0, 0.009, 0), Vector3(0.005, 0.018, 0.005), frame)
	_block(tip, Vector3(0, 0.085, 0), Vector3(0.011, 0.14, 0.011), Color("#152d61"))
	_block(tip, Vector3(0, 0.135, 0), Vector3(0.012, 0.008, 0.012), Color("#e6b957"))


func _block(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	box.size = size
	box.material = paint
	part.mesh = box
	part.position = center
	parent.add_child(part)
