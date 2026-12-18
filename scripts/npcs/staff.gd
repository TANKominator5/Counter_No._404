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
@export_enum("Idle", "Writing", "Walk", "HastyWalk") var motion: String = "Idle"

@onready var player: AnimationPlayer = $Rig/AnimationPlayer
@onready var _pen := BoneAttachment3D.new()


func _ready() -> void:
	set_uniform(uniform)
	_make_writing_props()
	play(motion)


func set_uniform(id: StringName) -> void:
	uniform = id
	var fabric := StandardMaterial3D.new()
	fabric.albedo_texture = UNIFORMS[id]
	fabric.roughness = 0.85
	$Rig/Skeleton3D/Staff.material_override = fabric


func play(clip: StringName) -> void:
	motion = clip
	$WritingProps.visible = clip == &"Writing"
	_pen.visible = $WritingProps.visible
	player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(clip)
	player.advance(0)


func _make_writing_props() -> void:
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
