extends Node3D

const STAFF := preload("res://scenes/npcs/staff.tscn")

var person := ConversationData.new()
var profile: Dictionary
var model := STAFF.instantiate()
var path: Array[Vector3] = []
var stop := 0
var served := 0.0
var annoyed := 0.0
var cuts := 0
var introduced := false
var last_stop := -1
var queued := true


func setup(data: Dictionary, talk: Callable) -> void:
	profile = data
	person.npc_id = data.id
	person.speaker = data.speaker
	person.department = data.task
	name = data.speaker
	model.uniform = data.look
	model.civilian = true
	model.scale = Vector3.ONE * data.height
	add_child(model)
	model.carry_file(Color(data.shirt), Color(data.file))
	model.player.seek(randf() * 4.0, true)

	# The interaction ray can pick a pedestrian without sealing a doorway.
	var target := Area3D.new()
	target.set_script(InteractionTarget)
	target.collision_layer = 4
	target.collision_mask = 0
	target.set("action_text", "Talk to " + person.speaker)
	target.connect("interacted", talk.bind(self))
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.82 * data.height
	capsule.radius = 0.29
	shape.shape = capsule
	shape.position.y = capsule.height / 2
	target.add_child(shape)
	add_child(target)


func done() -> bool:
	return stop == profile.route.size()


func counter() -> StringName:
	return profile.route[stop]


func face(point: Vector3, delta: float) -> void:
	var direction := point - position
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), minf(1, delta * 10))


func approach(point: Vector3, delta: float) -> bool:
	var walking := position.distance_to(point) > 0.025
	var clip := &"Walk" if walking else &"Idle"
	if model.motion != clip:
		model.play(clip, 0.16)
	if walking:
		face(point, delta)
		position = position.move_toward(point, model.WALK_SPEED * model.scale.y * delta)
	return not walking
