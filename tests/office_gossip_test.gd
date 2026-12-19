extends SceneTree

const Gossip := preload("res://scripts/dialogue/office_gossip.gd")
var session: OfficeSession
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _choose(index: int) -> void:
	var buttons := session.interface._form.find_children("*", "Button", false, false)
	_check(buttons.size() > index, "Expected a dialogue choice")
	if buttons.size() > index:
		(buttons[index] as Button).pressed.emit()


func _run() -> void:
	session = load("res://scenes/levels/office.tscn").instantiate()
	root.add_child(session)
	current_scene = session
	var visitors := session.visitors
	var ui := session.interface
	var dialogue := session._dialogue
	var people := visitors.officers.duplicate()
	for v in visitors.people:
		people[v.person.npc_id] = v.person
	var leela := visitors.people[0]
	var nikhil := visitors.people[1]
	visitors._talk(leela)
	ui._gossip_button.pressed.emit()
	_choose(0)
	_check(ui._dialogue_text.text == Gossip.DISPUTES[&"leela"][0][2][1], "Visitor takes the player's advice")
	dialogue.advance()
	visitors._talk(nikhil)
	_check(ui._dialogue_text.text == Gossip.DISPUTES[&"leela"][0][2][2], "Other visitor reacts before their introduction")
	dialogue.advance()
	visitors._talk(nikhil)
	_check(ui._dialogue_text.text == nikhil.profile.story, "The same message is never delivered twice")
	dialogue.dismiss()
	visitors._cut(visitors.EDUCATION)
	dialogue.advance()
	visitors._talk(nikhil)
	_choose(1)
	_check(nikhil.annoyed > 20, "Provocation extends the grudge")
	dialogue.advance()
	visitors._talk(nikhil)
	_choose(0)
	_check(nikhil.annoyed == 0, "Apology ends the grudge")
	dialogue.advance()
	visitors._talk(leela)
	_choose(1)
	dialogue.advance()
	session._visit(people[Gossip.EDU])
	_check(ui._dialogue_text.text == Gossip.DISPUTES[&"leela"][1][3][2], "Officer reacts to a visitor's choice")
	dialogue.advance()
	_check(not session.player.controls_enabled and session.quests.objective() in ui._dialogue_text.text,
			"Officer returns to business without skipping an objective")
	dialogue.advance()
	session.quests.begin()
	session._visit(people[Gossip.EDU])
	_choose(3)
	_choose(0)
	dialogue.advance()
	_check(session.hold.step == session.hold.Step.OFFER, "Gossip preserves committee options")
	_choose(2)
	for i in 3:
		dialogue.advance()
	ui._close_sheet()
	var unique := {}
	for branch in 2:
		var gossip := Gossip.new()
		for id in people:
			for topic in Gossip.DISPUTES[id]:
				_check(people.has(topic[0]) and topic[0] != id, "Real recipient for each dispute")
				gossip.ask(people[id], ui, dialogue)
				_choose(branch)
				var response: Array = topic[branch + 2]
				_check(ui._dialogue_text.text == response[1], "Correct branch: " + response[0])
				_check(gossip.take_message(topic[0]) == response[2], "Correct recipient: " + response[0])
				for text in [response[1], response[2]]:
					_check(not unique.has(text), "Unique reply: " + text)
					unique[text] = true
				dialogue.advance()
				if topic == Gossip.DISPUTES[id][0]:
					var target: StringName = topic[0]
					var follow_up: Array = Gossip.REBUTTALS[id][branch]
					_check(follow_up[0] == id, "Follow-up reaches the instigator")
					gossip.ask(people[target], ui, dialogue)
					ui._close_sheet()
					gossip.ask(people[target], ui, dialogue)
					_choose(0)
					_check(ui._dialogue_text.text == follow_up[2][1], "Dismissal preserves follow-up")
					_check(gossip.take_message(id) == follow_up[2][2], "Dispute returns to sender")
					dialogue.advance()
					var alternate := Gossip.new()
					alternate.ask(people[id], ui, dialogue)
					_choose(branch)
					dialogue.advance()
					alternate.take_message(target)
					alternate.ask(people[target], ui, dialogue)
					_choose(1)
					_check(ui._dialogue_text.text == follow_up[3][1], "Alternate follow-up")
					_check(alternate.take_message(id) == follow_up[3][2], "Alternate reaction")
					dialogue.advance()
					for choice in [follow_up[2], follow_up[3]]:
						for text in [choice[1], choice[2]]:
							_check(not unique.has(text), "Unique follow-up: " + text)
							unique[text] = true
			_check(not gossip.has_topic(id), "Completed disputes stay exhausted")
	if failures == 0:
		print("PASS: %d distinct replies and callbacks, queue disputes and quest continuity" % unique.size())
	unload_current_scene()
	await process_frame
	quit(int(failures > 0))
