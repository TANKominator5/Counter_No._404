extends Node

const Steps := preload("res://scripts/systems/footsteps.gd")
const WRITING := preload("res://assets/audio/foley/writing.ogg")
const COPY := preload("res://assets/audio/foley/copier.ogg")
const PRINT_ID := preload("res://assets/audio/foley/id_printer.ogg")
const PAPER := [
	preload("res://assets/audio/foley/paper_1.ogg"),
	preload("res://assets/audio/foley/paper_2.ogg"),
	preload("res://assets/audio/foley/paper_3.ogg"),
]

var _desks := {}
var _delay := {}
var _hands: AudioStreamPlayer3D
var _printer: AudioStreamPlayer3D
var _copier: AudioStreamPlayer3D
var _player: FirstPersonPlayer


func setup(session: OfficeSession) -> void:
	_player = session.player
	_player.add_child(Steps.new())
	for visitor in session.visitors.people:
		visitor.add_child(Steps.new())
	for id in session.visitors.desks:
		var desk := _source(self, 8.0)
		desk.global_position = session.visitors.desks[id] + Vector3(0.2, 0.82, 0.55)
		_desks[id] = desk
		_delay[id] = randf_range(0.5, 3.0)
	_printer = _source(self, 13.0)
	_printer.global_position = _desks[&"verification_officer"].global_position + Vector3.RIGHT * 0.65
	_copier = _source(self, 13.0)
	_hands = _source(_player.view_camera, 5.0)
	_hands.position = Vector3(0.12, -0.35, -0.48)
	session.interface.desk.paper_moved.connect(_rustle.bind(_hands))
	session.visitors.served.connect(_handover)


func _source(parent: Node, radius: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.bus = &"Office"
	source.unit_size = 2.0
	source.max_distance = radius
	source.max_db = 0.0
	parent.add_child(source)
	return source


func _process(delta: float) -> void:
	if not _player.controls_enabled:
		return
	for id in _desks:
		var desk: AudioStreamPlayer3D = _desks[id]
		if desk.global_position.distance_squared_to(_player.global_position) > 64.0:
			continue
		_delay[id] -= delta
		if _delay[id] <= 0 and not desk.playing:
			_delay[id] = randf_range(3.5, 7.0)
			desk.stream = WRITING
			desk.volume_db = -15.0
			desk.pitch_scale = randf_range(0.88, 1.12)
			desk.play()


func _rustle(source: AudioStreamPlayer3D) -> void:
	var index := (PAPER.find(source.stream) + randi_range(1, PAPER.size() - 1)) % PAPER.size()
	source.stream = PAPER[index]
	source.volume_db = (-18.0 if source == _hands else -11.0) + (5.0 if index == 2 else 0.0)
	source.pitch_scale = randf_range(0.92, 1.07)
	source.play()


func _handover(id: StringName) -> void:
	_rustle(_desks[id])
	_delay[id] = randf_range(2.0, 4.0)


func copy_at(machine: Node3D) -> void:
	_copier.global_position = machine.global_position + Vector3(0, 0.32, 0.25)
	_copier.stream = COPY
	_copier.volume_db = -8.0
	_copier.play()


func print_id() -> void:
	_printer.stream = PRINT_ID
	_printer.volume_db = -7.0
	_printer.play()
