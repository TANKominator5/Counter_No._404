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
const RedTape := preload("res://scripts/quests/office_red_tape.gd")
const Voices := preload("res://scripts/dialogue/counter_lines.gd").VOICES

@onready var player: FirstPersonPlayer = $Player
@onready var office: Node3D = $OfficeFloor
@onready var interface: OfficeUI = $OfficeUI
@onready var _approval_audio: AudioStreamPlayer3D = $ApprovalAudio

var quests := QuestManager.new(APPLICATION)
var hold := RedTape.new()
var gossip := preload("res://scripts/dialogue/office_gossip.gd").new()
var _return_to: ConversationData
var _complaints := {}
var visitors := preload("res://scripts/npcs/office_visitors.gd").new()
var sounds := preload("res://scripts/systems/office_audio.gd").new()
var elapsed_seconds: float = 0.0
var departments_visited: Dictionary[StringName, bool] = {}

var _dialogue := DialogueRunner.new()
var _staff := {}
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
		copier.interacted.connect(_open_copier.bind(copier))

	quests.changed.connect(_refresh_journal)
	interface.desk.bag = quests.inventory
	interface.desk.submitted.connect(_form_submitted)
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
	add_child(visitors)
	visitors.setup(self)
	add_child(sounds)
	sounds.setup(self)

	_refresh_journal()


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
	_staff[conversation.npc_id] = staff
	staff.uniform = conversation.npc_id
	staff.motion = "Writing"
	visual_anchor.add_child(staff)
	marker.add_child(employee)
	staff.set_up_counter()
	staff.player.seek(staff.player.current_animation_length * randf(), true)
	employee.interacted.connect(func():
		if visitors.can_serve(conversation.npc_id):
			_visit(conversation)
	)


func _refresh_journal() -> void:
	var entries := quests.journal()
	if hold.step != RedTape.Step.NONE:
		var entry: Dictionary = entries.back()
		entry.description = "On hold: " + entry.objective
		entry.title = hold.issue.title
		entry.objective = hold.objective()
		interface.set_journal(entries)
		interface.set_objective(entry.title, entry.objective)
		return
	interface.set_journal(entries)
	if quests.current != null:
		interface.set_objective(quests.current.title, quests.objective())
	else:
		interface.set_objective("", "")


func _present(required: Array[StringName], proceed: Callable) -> String:
	var bag := quests.inventory
	if bag.out.size() != required.size():
		return "Take out only the requested documents. Put everything else back."
	for id in required:
		if id not in bag.out or not bag.valid(id):
			return "Wrong document. Inspect the papers and check their status."
	proceed.call()
	return ""


func _receive(id: StringName, after: Callable) -> void:
	var name_of_item := quests.inventory.get_item(id).display_name
	interface.open_folder("Received: %s. Put it in your folder to continue." % name_of_item, "", after, id)


func _visit(person: ConversationData) -> void:
	var employee = _staff[person.npc_id]
	if employee.motion == "Writing":
		employee.play(&"Listening", 0.38)
	var message := gossip.take_message(person.npc_id)
	if not message.is_empty():
		_return_to = person
		_dialogue.start(person, [message], &"business")
		return
	_business(person)


func _redirect(person: ConversationData, objective: String) -> void:
	var aside := gossip.rotate(str(person.npc_id) + ":redirect", Voices[person.npc_id].redirect)
	gossip.chat(person, [aside + " " + objective], interface, _dialogue)


func _ready_line(person: ConversationData, event: StringName) -> void:
	var versions := person.ready_lines.duplicate()
	versions.append_array(Voices[person.npc_id].ready)
	_dialogue.start(person, [gossip.rotate(str(person.npc_id) + ":ready", versions)], event)


func _business(person: ConversationData) -> void:
	if quests.current:
		hold.begin_if_due(quests.current.id, person.npc_id)
	if hold.step != RedTape.Step.NONE:
		_visit_hold(person)
		return
	if person.npc_id == &"senior_officer":
		_main_office(person)
	elif person.npc_id == &"receptionist" and quests.active(&"school") and not quests.inventory.valid(&"school"):
		_ready_line(person, &"numbers")
	elif person.npc_id == &"records_clerk" and quests.active(&"housing") and not quests.inventory.valid(&"housing"):
		if quests.correction_requested:
			_open_correction()
		elif quests.inventory.valid(&"record"):
			_compare_record()
		else:
			_ready_line(person, &"record")
	elif person.npc_id == &"verification_officer" and quests.active(&"identity"):
		if quests.id_remaining >= 0:
			interface.show_printing(quests.id_remaining, _collect)
		else:
			_ready_line(person, &"application")
	else:
		_redirect(person, quests.objective())


func _visit_hold(person: ConversationData) -> void:
	var npc := person.npc_id
	if hold.step == RedTape.Step.FETCH and npc == hold.courier:
		_dialogue.start(person, [hold.issue.fetch,
				"Get a witness at %s. %s" % [RedTape.COUNTERS[hold.witness], Voices[npc].witness]], &"fetched")
	elif hold.step == RedTape.Step.WITNESS and npc == hold.witness:
		_dialogue.start(person, [hold.issue.witness,
				"File this receipt. Quote it exactly at %s. B for Biren, D for Digha. Don’t mix them up." % RedTape.COUNTERS[hold.owner]], &"witnessed")
	elif npc != hold.owner or hold.step in [RedTape.Step.FETCH, RedTape.Step.WITNESS]:
		_redirect(person, hold.objective())
	elif hold.step == RedTape.Step.OFFER:
		_refresh_journal()
		var options := ["Read me the circular.", "I’ll collect %s." % hold.issue.item, "What does this have to do with my scholarship?"]
		if gossip.has_topic(npc):
			options.append("Achha, before we start… any gossip?")
		interface.show_choices(person.speaker, hold.issue.title, Voices[npc].offer, options, _choose_route.bind(person))
	elif hold.step == RedTape.Step.READING:
		_read_circular(person)
	else:
		_ask_question(person)


func _choose_route(choice: int, person: ConversationData) -> void:
	match choice:
		0:
			hold.step = RedTape.Step.READING
			_refresh_journal()
			_read_circular(person)
		1:
			hold.step = RedTape.Step.FETCH
			_refresh_journal()
			_dialogue.start(person, [hold.objective(), "Then get a witness at %s and bring me the receipt." % RedTape.COUNTERS[hold.witness]])
		2:
			var complaints: Array = Voices[person.npc_id].complaint
			var count: int = _complaints.get(person.npc_id, 0)
			_complaints[person.npc_id] = count + 1
			var pages: Array[String] = []
			pages.assign(complaints[count % complaints.size()])
			_dialogue.start(person, pages, &"reconsider")
		3:
			gossip.ask(person, interface, _dialogue, &"reconsider")


func _read_circular(person: ConversationData) -> void:
	var lines: Array[String] = [gossip.rotate(str(person.npc_id) + ":read", Voices[person.npc_id].read)]
	lines.append_array(hold.issue.clauses)
	_dialogue.start(person, lines, &"exam")


func _ask_question(person: ConversationData) -> void:
	var report := hold.step == RedTape.Step.REPORT
	var answers: Array = hold.codes.duplicate() if report else hold.issue.answers.duplicate()
	answers.shuffle()
	var question: String = "Which receipt did the witness issue?" if report else hold.issue.question
	interface.show_choices(person.speaker, hold.issue.title, question, answers, _answer.bind(answers, person))


func _answer(index: int, answers: Array, person: ConversationData) -> void:
	var report := hold.step == RedTape.Step.REPORT
	if report:
		quests.inventory.exchange([&"receipt"], [])
	var correct: String = hold.receipt if report else hold.issue.answers[0]
	if answers[index] == correct:
		hold.cleared.append(quests.current.id)
		hold.step = RedTape.Step.NONE
		_refresh_journal()
		_dialogue.start(person, [Voices[person.npc_id]["pass"]], &"resume")
	elif report:
		hold.step = RedTape.Step.WITNESS
		_refresh_journal()
		_dialogue.start(person, ["Ota onno karor. That’s somebody else’s receipt. Go back to %s for another signature." % RedTape.COUNTERS[hold.witness],
				"This time, inspect the receipt in your folder before you answer. Number and letter, duto-i."])
	else:
		hold.step = RedTape.Step.READING
		_refresh_journal()
		_dialogue.start(person, [gossip.rotate(str(person.npc_id) + ":fail", Voices[person.npc_id].fail)], &"repeat")


func _main_office(person: ConversationData) -> void:
	if quests.active(&"intake"):
		interface.open_folder("Take out your Approval Request Letter for the officer.", "Present letter",
				_present.bind([&"letter"] as Array[StringName], _dialogue.start.bind(person, person.ready_lines, &"begin")))
	elif quests.active(&"final"):
		interface.open_folder("Present your Civilian ID and Approval Request Letter.", "Submit for approval",
				_present.bind([&"letter", &"id"] as Array[StringName], _approve))
	elif quests.inventory.valid(quests.copy_id()):
		interface.open_folder("Hand over the photocopy. Keep your original.", "File photocopy",
				_present.bind([quests.copy_id()] as Array[StringName], _submit_copy))
	else:
		_redirect(person, quests.objective())


func _dialogue_closed(event: StringName) -> void:
	if _finished:
		_receive(&"approved", interface.show_completion.bind(elapsed_seconds, departments_visited.size(), quests.inventory.get_item(&"approved")))
		return
	match event:
		&"business":
			_business(_return_to)
			return
		&"fetched", &"witnessed":
			hold.step = RedTape.Step.WITNESS if event == &"fetched" else RedTape.Step.REPORT
			_refresh_journal()
			if event == &"witnessed":
				quests.issue_receipt(hold.issue.title, hold.receipt)
				_receive(&"receipt", interface.desk.closed.emit)
				return
		&"reconsider", &"repeat", &"exam", &"resume":
			if event == &"exam":
				hold.step = RedTape.Step.QUIZ
			for person: ConversationData in CONVERSATIONS.values():
				if person.npc_id == hold.owner:
					_visit(person)
					return
		&"begin":
			quests.begin()
		&"numbers":
			interface.write_form(&"school", _staff[&"receptionist"], player.view_camera, _submit_numbers)
			return
		&"record":
			quests.retrieve_record()
			_receive(&"record", _compare_record)
			return
		&"application":
			interface.write_form(&"identity", _staff[&"verification_officer"], player.view_camera, _apply)
			return
	interface.close_dialogue()


func _submit_numbers(birth: String, school_id: String) -> String:
	if &"letter" not in quests.inventory.inspected:
		return "Inspect your request letter before handing in the form."
	return quests.submit_school(birth, school_id)


func _form_submitted(kind: StringName) -> void:
	if kind == &"identity":
		sounds.print_id()
		interface.show_printing(quests.id_remaining, _collect)
		return
	var person := CONVERSATIONS["Receptionist" if kind == &"school" else "RecordsClerk"]
	_receive(kind, _dialogue.start.bind(person, person.completed_lines))


func _compare_record() -> void:
	interface.open_folder("Inspect the Residential Record and compare it with your request letter.",
			"Request Revocation and Correction Form", _open_correction)


func _open_correction() -> String:
	if &"record" not in quests.inventory.inspected:
		return "Take out and inspect the Residential Record first."
	quests.request_correction()
	interface.write_form(&"housing", _staff[&"records_clerk"], player.view_camera, quests.correct_record)
	return ""


func _open_copier(machine: InteractionTarget) -> void:
	if quests.can_copy():
		interface.open_folder("Place one original certificate on the copier.", "Generate photocopy",
				_present.bind([quests.current.id] as Array[StringName], _copy.bind(machine)))
	else:
		interface.show_request("Xerox Room  /  Self service", "No copies needed", quests.objective(), "", Callable())


func _copy(machine: InteractionTarget) -> void:
	quests.photocopy()
	sounds.copy_at(machine)
	_receive(quests.copy_id(), interface.desk.closed.emit)


func _submit_copy() -> void:
	if quests.file_copy():
		var message := "First Xerox received! Now bring me a photocopy of your Residential Certificate from Housing. Ashok’s there. If he says ‘kal ashben’, tell him I said today."
		if quests.active(&"identity"):
			message = "Duto copy, both on file! Take both originals to Counter 03 for your Civilian ID. Answer only what she asks. I told her my daaknaam once. Still regret it."
		_dialogue.start(CONVERSATIONS["SeniorOfficer"], [message])


func _apply(birth_date: String, full_name: String) -> String:
	if birth_date.strip_edges().to_lower() != QuestManager.BIRTH_DATE.to_lower() or full_name.strip_edges() != QuestManager.FULL_NAME:
		return "Check your date of birth and name against your request letter."
	return quests.apply_for_id(quests.inventory.out, true)


func _collect() -> void:
	quests.collect_id()
	var person := CONVERSATIONS["VerificationOfficer"]
	_receive(&"id", _dialogue.start.bind(person, person.completed_lines))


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
	if not open:
		for employee in _staff.values():
			if employee.motion == "Listening":
				employee.play(&"Writing", 0.45)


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
