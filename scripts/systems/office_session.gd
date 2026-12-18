class_name OfficeSession
extends Node3D

const APPLICATION: QuestBook = preload("res://resources/quests/scholarship_application.tres")
const EMPLOYEE := preload("res://scenes/npcs/office_employee.tscn")
const CONVERSATIONS: Dictionary[String, ConversationData] = {
	"Receptionist": preload("res://resources/dialogues/receptionist.tres"),
	"RecordsClerk": preload("res://resources/dialogues/records_clerk.tres"),
	"VerificationOfficer": preload("res://resources/dialogues/verification_officer.tres"),
	"SeniorOfficer": preload("res://resources/dialogues/senior_officer.tres"),
}
const STAFF := preload("res://scenes/npcs/staff.tscn")

@onready var player: FirstPersonPlayer = $Player
@onready var office: Node3D = $OfficeFloor
@onready var interface: OfficeUI = $OfficeUI
@onready var _approval_audio: AudioStreamPlayer3D = $ApprovalAudio

var quests := QuestManager.new(APPLICATION)
var elapsed_seconds: float = 0.0
var departments_visited: Dictionary[StringName, bool] = {}

var _dialogue := DialogueRunner.new()
var _finished: bool = false
var _quitting: bool = false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	var spawn: Marker3D = office.get_node("Markers/Spawn")
	player.global_transform = spawn.global_transform

	for station in CONVERSATIONS:
		var marker: Marker3D = office.get_node("Markers/" + station)
		_install_employee(marker, CONVERSATIONS[station])

	for child in office.get_node("Departments").get_children():
		var department := child as Area3D
		department.body_entered.connect(_department_entered.bind(department.name))
	for copier: InteractionTarget in get_tree().get_nodes_in_group("copiers"):
		copier.action_text = "Use photocopier"
		copier.interacted.connect(_open_copier)

	quests.changed.connect(_refresh_journal)
	quests.inventory.changed.connect(_refresh_documents)
	_dialogue.opened.connect(interface.open_dialogue)
	_dialogue.line_changed.connect(interface.show_dialogue_line)
	_dialogue.closed.connect(_dialogue_closed)
	player.interactor.prompt_changed.connect(interface.set_interaction_prompt)
	interface.modal_changed.connect(_modal_changed)
	interface.dialogue_advanced.connect(_dialogue.advance)
	interface.dialogue_dismissed.connect(_dialogue.dismiss)
	interface.sensitivity_changed.connect(_set_sensitivity)
	interface.restart_requested.connect(_restart)
	interface.menu_requested.connect(_main_menu)
	interface.quit_requested.connect(_quit)

	_refresh_journal()
	_refresh_documents()


func _process(delta: float) -> void:
	if not _finished and player.controls_enabled:
		elapsed_seconds += delta
	if quests.id_remaining > 0:
		quests.process_id(delta)
		interface.update_printing(quests.id_remaining)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


func _install_employee(marker: Marker3D, conversation: ConversationData) -> void:
	var employee: InteractionTarget = EMPLOYEE.instantiate()
	employee.name = conversation.npc_id
	employee.action_text = conversation.action_text
	var visual_anchor: Node3D = employee.get_node("VisualAnchor")
	var staff := STAFF.instantiate()
	staff.uniform = conversation.npc_id
	staff.motion = "Idle" if conversation.npc_id == &"verification_officer" else "Writing"
	visual_anchor.add_child(staff)
	marker.add_child(employee)
	staff.player.seek(staff.player.current_animation_length * randf(), true)
	employee.interacted.connect(_visit.bind(conversation))


func _refresh_journal() -> void:
	interface.set_journal(quests.journal())
	if quests.current != null:
		interface.set_objective(quests.current.title, quests.objective())
	else:
		interface.set_objective("", "")


func _refresh_documents() -> void:
	var entries: Array[Dictionary] = []
	for item in quests.inventory.contents():
		entries.append({
			"name": item.display_name,
			"description": item.description,
			"state": item.status,
			"category": item.category,
		})
	interface.set_documents(entries)


func _visit(person: ConversationData) -> void:
	if person.npc_id == &"senior_officer":
		_main_office(person)
	elif person.npc_id == &"receptionist" and quests.active(&"school") and not quests.inventory.valid(&"school"):
		_dialogue.start(person, person.ready_lines, &"numbers")
	elif person.npc_id == &"records_clerk" and quests.active(&"housing") and not quests.inventory.valid(&"housing"):
		if quests.correction_requested:
			_open_correction()
		elif quests.inventory.valid(&"record"):
			_compare_record()
		else:
			_dialogue.start(person, person.ready_lines, &"record")
	elif person.npc_id == &"verification_officer" and quests.active(&"identity"):
		if quests.id_remaining >= 0:
			interface.show_printing(quests.id_remaining, _collect)
		else:
			_dialogue.start(person, person.ready_lines, &"application")
	else:
		_dialogue.start(person, ["You’ll need another counter for that. " + quests.objective()])


func _main_office(person: ConversationData) -> void:
	if quests.active(&"intake"):
		_dialogue.start(person, person.ready_lines, &"begin")
	elif quests.active(&"final"):
		interface.show_request(person.department, "Review application package",
				"On file\n• High School Certificate photocopy\n• Corrected Residential Certificate photocopy\n\nPresent now\n• Civilian ID\n• Approval Request Letter",
				"Submit for approval", _approve)
	elif quests.inventory.valid(quests.copy_id()):
		var copy := quests.inventory.get_item(quests.copy_id())
		interface.show_request(person.department, "Submit photocopy", copy.display_name + "\n\n" + copy.description,
				"File photocopy", _submit_copy)
	else:
		_dialogue.start(person, [quests.objective()])


func _dialogue_closed(event: StringName) -> void:
	if _finished:
		interface.show_completion(elapsed_seconds, departments_visited.size(), quests.inventory.get_item(&"approved"))
		return
	match event:
		&"begin":
			quests.begin()
		&"numbers":
			interface.show_numbers(quests.inventory.get_item(&"letter"), _submit_numbers)
			return
		&"record":
			quests.retrieve_record()
			_compare_record()
			return
		&"application":
			interface.show_id_application(quests.inventory.contents(), _apply)
			return
	interface.close_dialogue()


func _submit_numbers(birth: String, school_id: String) -> String:
	var error := quests.submit_school(birth, school_id)
	if error.is_empty():
		var person := CONVERSATIONS["Receptionist"]
		_dialogue.start(person, person.completed_lines)
	return error


func _compare_record() -> void:
	interface.show_record(quests.inventory.get_item(&"record"), quests.inventory.get_item(&"letter"), _open_correction)


func _open_correction() -> void:
	quests.request_correction()
	interface.show_correction(quests.inventory.get_item(&"record"), quests.inventory.get_item(&"letter"), _correct)


func _correct(old: String, corrected: String) -> String:
	var error := quests.correct_record(old, corrected)
	if error.is_empty():
		var person := CONVERSATIONS["RecordsClerk"]
		_dialogue.start(person, person.completed_lines)
	return error


func _open_copier() -> void:
	if quests.can_copy():
		interface.show_request("Xerox Room  /  Self service", "Make a photocopy",
				"Source: " + quests.current.title + "\nCopies: 1   •   A4   •   Original returned",
				"Generate photocopy", _copy)
	else:
		interface.show_request("Xerox Room  /  Self service", "No copies needed", quests.objective(), "", Callable())


func _copy() -> void:
	quests.photocopy()
	interface.show_request("Xerox Room  /  Output tray", "Photocopy added to folder", quests.objective(), "", Callable())


func _submit_copy() -> void:
	if quests.file_copy():
		var message := "I’ve filed your copy. Next, bring me a photocopy of your Residential Certificate from Housing."
		if quests.active(&"identity"):
			message = "Both copies are on file. All I need now is your Civilian ID. Take your originals to Counter 03."
		_dialogue.start(CONVERSATIONS["SeniorOfficer"], [message])


func _apply(selected: Array[StringName], verified: bool) -> String:
	var error := quests.apply_for_id(selected, verified)
	if error.is_empty():
		interface.show_printing(quests.id_remaining, _collect)
	return error


func _collect() -> void:
	quests.collect_id()
	var person := CONVERSATIONS["VerificationOfficer"]
	_dialogue.start(person, person.completed_lines)


func _approve() -> void:
	var person := CONVERSATIONS["SeniorOfficer"]
	if not quests.approve():
		_dialogue.start(person, ["I can’t approve an incomplete file. Please check your documents."])
		return
	_finished = true
	_approval_audio.global_position = office.get_node("Markers/SeniorOfficer").global_position
	_approval_audio.play()
	_dialogue.start(person, person.completed_lines, &"approved")


func _department_entered(body: Node3D, department: StringName) -> void:
	if body == player:
		departments_visited[department] = true


func _modal_changed(open: bool) -> void:
	player.set_controls_enabled(not open)


func _set_sensitivity(value: float) -> void:
	player.mouse_sensitivity = value


func _restart() -> void:
	if not _quitting:
		get_tree().reload_current_scene()


func _main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _quit() -> void:
	if _quitting:
		return
	_quitting = true
	player.set_controls_enabled(false)
	_approval_audio.stop()
	$OfficeAmbience.stop()
	$CorridorAmbience.stop()
	# Give the mixer time to retire the playback refs before engine shutdown.
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()
