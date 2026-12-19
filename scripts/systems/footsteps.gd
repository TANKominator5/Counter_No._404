extends AudioStreamPlayer3D

const STEPS := [
	preload("res://assets/audio/foley/step_1.ogg"),
	preload("res://assets/audio/foley/step_2.ogg"),
	preload("res://assets/audio/foley/step_3.ogg"),
	preload("res://assets/audio/foley/step_4.ogg"),
	preload("res://assets/audio/foley/step_5.ogg"),
	preload("res://assets/audio/foley/step_6.ogg"),
]
# Compensate for the different impact levels in the six recordings.
const TRIM_DB := [-1.0, 3.0, -2.0, 2.0, 0.0, -4.0]

var _actor: Node3D
var _player: FirstPersonPlayer
var _previous: Vector3
var _distance := 0.0
var _stride := 0.0
var _last := -1


func _ready() -> void:
	_actor = get_parent()
	_player = _actor as FirstPersonPlayer
	_previous = _actor.global_position
	position.y = 0.09
	bus = &"Office"
	unit_size = 2.0
	max_distance = 12.0
	max_db = -6.0
	# The visitor walk animation covers 1.26 m in two steps.
	_stride = 0.91 if _player else 0.63 * _actor.model.scale.y


func _physics_process(delta: float) -> void:
	var travel := _actor.global_position - _previous
	_previous = _actor.global_position
	var moved := Vector2(travel.x, travel.z).length()
	if moved < 0.0001 or moved > 6.0 * delta or (_player and not _player.is_on_floor()):
		return
	var running := _player != null and moved > 3.2 * delta
	_distance += moved
	var stride := 1.17 if running else _stride
	if _distance < stride:
		return
	_distance = fmod(_distance, stride)
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.global_position.distance_squared_to(global_position) > max_distance * max_distance:
		return
	_last = (_last + randi_range(1, STEPS.size() - 1)) % STEPS.size()
	stream = STEPS[_last]
	pitch_scale = randf_range(0.94, 1.05)
	volume_db = (-10.0 if running else -14.0) + TRIM_DB[_last]
	if not _player:
		# Test at chest height so the floor and low furniture don't act like walls.
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position, global_position + Vector3.UP, 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			volume_db -= 13.0
		pitch_scale /= _actor.model.scale.y
	play()
