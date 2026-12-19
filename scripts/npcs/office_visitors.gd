extends Node3D

signal served(counter: StringName)

const Visitor := preload("res://scripts/npcs/visitor.gd")
const Gossip := preload("res://scripts/dialogue/office_gossip.gd")
const EDUCATION := &"receptionist"
const HOUSING := &"records_clerk"
const ID := &"verification_officer"
const APPROVAL := &"senior_officer"
const DOORS := {EDUCATION: 14.8, HOUSING: -11.2, ID: -11.2, APPROVAL: 2.6}
const PEOPLE := [
	{
		"speaker": "Leela Das", "task": "School transfer", "look": "receptionist",
		"shirt": "ff8471", "file": "b98237", "height": 0.92, "seconds": 14,
		"route": [EDUCATION, HOUSING, APPROVAL],
		"id": &"leela",
		"openers": ["Didi, both our timetables are here.", "School route? Follow the pink line.", "Monday theke school, confirmed toh?"],
		"story": "My daughter’s changing schools. Bolechhe, ‘Ma, first day please don’t become class rep.’ As if I’m dying to do it. Who else has everyone’s blood group on Excel?",
		"requests": ["Transfer certificate, please. She starts Monday. I’ve already had to remove two fathers from the mothers’ WhatsApp group.", "New address, please. Seven minutes from school. Twenty if she stops to feed every kukur in the lane.", "Both seals are here. Monday’s fine, toh? Her drawing miss has already shifted the entire Sunday batch for us."],
		"desk": [
			["Transfer for one child?", "Yes. Why does everyone keep stressing ‘one’?", "Because you’ve filled in a desk preference for yourself."],
			["Your shortcut goes through somebody’s kitchen.", "Mejdi’s. The back door’s open by six.", "I’ll mark it as a toll road. Two luchis each way."],
			["Monday, then. A small entrance ceremony?", "How small?", "Your daughter enters. You stay outside."],
		],
		"cuts": ["Ei je, shona. Line ta pechhone. I’m smiling because there are children here.", "Abar? Back of the line. I know your school. Finding your class teacher will take me two minutes.", "Pechhone jao. Ek… dui… Don’t make me say aarai.", "Back. I’ve sent your photo to the guardians’ group. Three people are typing."],
		"angry": ["Your ma knows you do all this outside?", "Ki holo? Shall I hold your hand and show you the end of the line?"],
		"reply": ["Achha, thik achhe. Had breakfast? Here, take a luchi. Eat it behind me.", "Too slow? I got forty guardians to agree on one picnic date. Don’t test me."],
		"finish": "She got in! First message: ‘Love you, Ma.’ Second message: ‘Please leave the school group.’ I’m admin. How do I leave?",
		"asides": ["The other mothers made a second group without me. My sister-in-law forwards me everything. Bhalo meye.", "My daughter calls me Leela-di outside tuition. Clever girl. Nobody asks her about marks.", "I said, ‘Do whatever makes you happy.’ She dropped Rabindrasangeet. I meant for the afternoon.", "Safety pin? Hajmola? Spare admit card? Bolo, what do you need?", "I only asked the maths sir how my daughter was doing. He’s shifted his batch to an undisclosed location."]
	},
	{
		"speaker": "Nikhil Rao", "task": "Duplicate marksheet", "look": "verification_officer",
		"shirt": "ffbf68", "file": "386955", "height": 1.02, "seconds": 12,
		"route": [EDUCATION, ID, APPROVAL],
		"id": &"nikhil",
		"openers": ["Didi, about my Madhyamik marksheet…", "Haan, that’s me. Rough year.", "Interview today. Ektu tips deben, Sir?"],
		"story": "One night of brishti, the whole Madhyamik marksheet washed clean. Except that 32 in maths. Ma says it’s because she’s been repeating it daily for eight years.",
		"requests": ["Duplicate marksheet, Didi. If you find one with an 80 in maths, check once. Could be mine only.", "Will my exam photo do? That side parting was Ma’s decision. I was a minor.", "Certify this for my interview, please. If they call, I was quiet in class. You don’t have to say I was absent."],
		"desk": [
			["Thirty-two? What happened to the other sixty-eight?", "Out of syllabus, Didi.", "The question was ‘write your roll number’."],
			["Distinguishing mark?", "Ma can spot me from a moving bus.", "Good. Which route?"],
			["Five years from now, where do you see yourself?", "Oi, in your chair, Sir.", "Baah, ambition! Take your hand off it."],
		],
		"cuts": ["O hello, line achhe! Go to the back. I bunked tuition to stand here.", "Abar side diye? This isn’t the last Bongaon local. Go behind me.", "Pechhone, boss. Even my hairline’s figured it out.", "Back of the line! Did Leela-kakima hear that? I need a character reference."],
		"angry": ["Ki byapar? Am I wearing an ‘overtake me’ sticker?", "Eto tara kisher? Your interview’s also at ten?"],
		"reply": ["Chill, no scene. If anyone asks, I handled a difficult client today.", "Oh, achha. I’m giving your number to my coaching centre. Pick up at six tomorrow."],
		"finish": "Certified! Ma’s already told the para I got the job. I haven’t found the building yet.",
		"asides": ["Borrowed this tie from my cousin. If you see a groom in a blue shirt looking for something, chup.", "Ma tells people I’m in IT. I did reset the club’s Wi-Fi once.", "Sector Five, nine sharp. I told them I’m flexible. I meant about the nine.", "Practised ‘salary expectations’ in the auto. Driver-da said, ‘At least ask for petrol money.’", "I said advanced Excel. I meant I can advance to the next cell. Tab, basically."]
	},
	{
		"speaker": "Iqbal Ali", "task": "Pension verification", "look": "senior_officer",
		"shirt": "a5cee3", "file": "6c3426", "height": 0.96, "seconds": 18,
		"route": [APPROVAL, ID, HOUSING],
		"id": &"iqbal",
		"openers": ["Pension renewal. Haan baba, still here.", "Birth date ta dekho. Mind the ink.", "New address. Same old tenant."],
		"story": "Every year I come to prove I’m alive. Last year I shut my eyes for two minutes. Three officers ran over with water. Ei office-e I’d never seen anyone run.",
		"requests": ["Pension renewal, baba. Take my pulse if you like. You’re looking a little pale yourself.", "Check my date of birth. Yes, it was a Sunday. No, I didn’t keep the Anandabazar.", "Send my pension slips to the new flat. My old landlord was opening them before I did. Very fond of current affairs."],
		"desk": [
			["Any change since last year, Iqbal-da?", "Biren’s tea has got thinner. My temper also.", "I’ll tick ‘no change’."],
			["Your date of birth appears to be in two inks.", "The pen ran out. Take your time. I have so much left.", "Sarcasm consistent with last year. Verified."],
			["Kon tola?", "Fourth. No lift. Keeps the relatives out.", "I’ll warn the postman. Or haantute byatha."],
		],
		"cuts": ["Ma, pechhone darao. If I die in this line I’d like it to be in the place I earned.", "Abar? Go to the back. I’ll still be here when you retire.", "Ektu pechhone. My knees give two warning clicks. You’ve missed the first.", "End of the line, please. I’ve survived three bypasses. Including the one you just attempted."],
		"angry": ["Ki ma, have you come to check if I’m still breathing?", "I’ve had cataract surgery twice. For this I wanted better eyesight?"],
		"reply": ["Thik achhe, ma. I was in a hurry once. Got married.", "Besh. A new enemy. My last one’s gone to stay with his son in Pune."],
		"finish": "Officially alive for another year. My wife said I wouldn’t manage it before lunch. Fifty taka. Cash.",
		"asides": ["At our morning adda we discuss two things. The state of the country and whose sugar’s come down. Only one of these has ever improved.", "My grandson thinks I can’t hear. I know about Riya. His parents are still at ‘group study’.", "I taught half these clerks how to make one cup of tea last till lunch. The rest were naturally gifted.", "On my birthday I come here. Somebody always asks for the date. Bari te nobody remembers.", "Biren waves when I pass the stall. Two fingers means good morning. Three means I owe him thirty."]
	},
	{
		"speaker": "Biren Sen", "task": "Shop licence", "look": "records_clerk",
		"shirt": "81baf5", "file": "33537a", "height": 1.04, "seconds": 16,
		"route": [APPROVAL, HOUSING, ID],
		"id": &"biren",
		"openers": ["Cha-er dokan, Sir. Family business.", "Oi, post office-er pashe. Usually.", "Biren Tea. You can smell us from here."],
		"story": "Biren. Oi, the cha stall by the gate. Everybody calls me Biren-da. End of the month when I open the baki khata, suddenly I’m ‘wrong number’.",
		"requests": ["Shop licence, Sir. One kettle, two benches, fourteen unemployed experts on the Indian economy.", "Permanent address? Ask the postman. He’s been sitting at my stall since half past nine.", "Link my ID to the licence, Didi. Even my wedding took less paperwork. We eloped."],
		"desk": [
			["How many employees?", "Does the boy who shouts ‘Dada, du cup’ count?", "Biren, that’s my son. He’s doing an MBA."],
			["Your premises moved during inspection.", "The handbrake’s an aloo. A dog took it.", "Write ‘natural causes’."],
			["Any other trading names?", "Ma calls me ‘Orey hotobhaga’.", "I’ll leave that off the public register."],
		],
		"cuts": ["O Didi, pechhone! Even the councillor waits his turn at my stall. His driver stands for him.", "Back of the line. Your ten-taka cha just became Park Street cha.", "Pechhone jaan! Shall I tell the other stalls you dip the same biscuit twice in the sample cup?", "Back! From today you get the broken half of the biskoot."],
		"angry": ["Ki chai? Cha, coffee, somebody else’s place in line?", "Still in a hurry? I’ll serve yours straight from the kettle. Catch."],
		"reply": ["Achha, chhere din. Ten taka again. Don’t tell the office crowd. They’re paying fifteen.", "Besh. Next time you order malai cha, watch where I put the shor. Straight into Iqbal-da’s cup."],
		"finish": "Licence hoye gechhe! Come to the stall, first bhaar on me. Biscuit’s separate. I’ve got a family.",
		"asides": ["One gentleman asks for liquor cha every day. His wife overheard him once. I had to go to their flat and demonstrate.", "Couples get one fish fry, two forks. I can tell who’s getting married by who leaves the last bit.", "Ma keeps my first two-rupee coin in the cash box. Every evening she counts that one first.", "East Bengal and Mohun Bagan sit on separate benches. Sugar’s in the middle. I like a little tension.", "The club wants Pujo chanda. I showed them their tea bill. This year we’re a sponsor."]
	},
	{
		"speaker": "Maya Roy", "task": "Name correction", "look": "receptionist",
		"shirt": "ae92ff", "file": "943e39", "height": 0.98, "seconds": 15,
		"route": [HOUSING, EDUCATION, ID],
		"id": &"maya",
		"openers": ["Ashok-babu, you’ve turned me into a month.", "Didi, check my school certificate.", "Naam ta porun, please. All of it."],
		"story": "Maya Roy. Housing wrote ‘May Roy’. The clerk said, ‘Ekta A niye eto jhamela?’ His name is Ashok. I’ve been calling him Shok since eleven.",
		"requests": ["Please correct the tenant register. M-A-Y-A. Last A free. No extra stamp duty.", "Please attest my school certificate. Even our headmistress got my name right, and she called every girl Mou.", "Read it back before you print. No, ‘Maya-di’ isn’t my full name either."],
		"desk": [
			["Ekta A, that’s all.", "Ashok-babu, shall we try dropping yours?", "Give me the register. Ekhuni."],
			["Your name’s perfect here.", "Would you put that in writing?", "With pleasure. Twice, for emphasis."],
			["M. A. Y…", "Ei! This isn’t a serial. No commercial break.", "A. I was breathing."],
		],
		"cuts": ["Line-er shesh kothay? There. See how far it is from the front? Off you go.", "Abar? PECHHONE. Capitals intentional.", "Back of the line. I’m one ‘ektu’ away from using three exclamation marks.", "Pechhone jaan. That was the last time I’m using ‘apni’."],
		"angry": ["Which part of ‘pechhone’ was ambiguous?", "Bolo. We’ve come down to ‘tumi’. One more and it’s ‘tui’."],
		"reply": ["‘Sorry.’ Five letters. All present. Thank you.", "I hope every pen you borrow at the post office works perfectly on the scrap paper. Only on the scrap paper."],
		"finish": "MAYA ROY. Just look at it. Baba picked the name. I wish I could show him. He’d have checked the spelling before I did.",
		"asides": ["The menu said ‘Chiken Kasha’. I corrected it. Now it says ‘Chicken Kasha, as per Maya-di’.", "My brother calls me a pedant. He pronounces it wrong. Ki koshto, keeping quiet.", "Anika, right? One N. I make a point of learning names.", "I used to write for our Pujo magazine. Then they made me proofreader. I haven’t enjoyed a poem since.", "The suggestion box says ‘sugestions’. Every morning I drop in a G."]
	},
]

var people: Array[Visitor] = []
var lines := {}
var desks := {}
var officers := {}
var player: FirstPersonPlayer
var ui: OfficeUI
var dialogue: DialogueRunner
var gossip: Gossip
var _aside := Vector3.ZERO
var _talking: Visitor


func setup(session: OfficeSession) -> void:
	player = session.player
	ui = session.interface
	dialogue = session._dialogue
	gossip = session.gossip
	for station in session.CONVERSATIONS:
		var officer: ConversationData = session.CONVERSATIONS[station]
		var id := officer.npc_id
		officers[id] = officer
		desks[id] = session.office.get_node("Markers/" + station).global_position
		lines[id] = []
	for data in PEOPLE:
		var visitor := Visitor.new()
		add_child(visitor)
		visitor.setup(data, _talk)
		people.append(visitor)
		var id := visitor.counter()
		visitor.position = _slot(id, lines[id].size())
		visitor.rotation.y = PI
		lines[id].append(visitor)


func _slot(id: StringName, index: int) -> Vector3:
	var point: Vector3 = desks[id] + Vector3.BACK * (1.65 if index == 0 else 2.55 + (index - 1) * 1.12)
	# Later arrivals stay behind the player even if they haven't stepped up yet.
	var reserved: int = lines[id].find(player)
	if reserved >= 0 and index > reserved:
		point.z = maxf(point.z, player.global_position.z + (index - reserved) * 1.12)
	return point


func _talk(v: Visitor) -> void:
	_talking = v
	v.model.play(&"Idle", 0.16)
	if v.annoyed > 0:
		ui.show_choices(v.person.speaker, "About the queue…", gossip.rotate(v.name + ":angry", v.profile.angry),
				["Sorry, bhul hoye gechhe. I’ll wait.", "You were barely moving, na?"], _respond.bind(v))
		return
	var message := gossip.take_message(v.person.npc_id)
	if not message.is_empty():
		gossip.chat(v.person, [message], ui, dialogue)
	elif v.last_stop != v.stop:
		v.last_stop = v.stop
		var pages: Array[String] = []
		if not v.introduced:
			pages.append(v.profile.story)
			v.introduced = true
		var line: String = v.profile.finish if v.done() else v.profile.requests[v.stop]
		if not v.done() and not v.queued:
			line = "On my way to %s. %s" % [officers[v.counter()].department, line]
		pages.append(line)
		gossip.chat(v.person, pages, ui, dialogue)
	elif gossip.has_topic(v.person.npc_id):
		gossip.ask(v.person, ui, dialogue)
	else:
		dialogue.start(v.person, [gossip.rotate(v.name, v.profile.asides)])


func _respond(index: int, v: Visitor) -> void:
	v.annoyed = 0 if index == 0 else 35
	dialogue.start(v.person, [v.profile.reply[index]])


func _physics_process(delta: float) -> void:
	if _aside != Vector3.ZERO:
		var step := player.global_position.move_toward(_aside, delta * 3.8) - player.global_position
		if player.move_and_collide(step) or step.length() < 0.002:
			_aside = Vector3.ZERO
		elif player.controls_enabled:
			return
	if not player.controls_enabled:
		if _talking:
			_talking.face(player.global_position, delta)
		return
	_talking = null
	var caption := ""
	for id in lines:
		var offset: Vector3 = player.global_position - desks[id]
		var line: Array = lines[id]
		if absf(offset.x) > 1.4 or offset.z > 7.5 or offset.z < 1:
			line.erase(player)
		if absf(offset.x) > 3.6 or offset.z < 1 or offset.z > 8:
			continue
		var tail: float = _slot(id, line.size()).z - desks[id].z
		if not line.has(player) and absf(offset.x) < 0.76 and offset.z >= tail - 0.35 and offset.z < maxf(4.4, tail + 1.15):
			line.append(player)
		if line.is_empty():
			continue
		var index := line.find(player)
		if index == 0:
			if offset.z > 2.2:
				caption = "Your turn  ·  Step up to the counter"
			continue
		var ahead := index if index > 0 else line.size()
		if absf(offset.x) < 0.87 and offset.z < _slot(id, ahead).z - desks[id].z - 0.51:
			_cut(id)
			return
		caption = ("%d ahead  ·  Your place is saved" % ahead) if index > 0 else "Join the line behind the last visitor"
		caption += "\n" + _overheard(id, line)
	ui.queue_caption.text = caption
	for v in people:
		v.annoyed = maxf(0, v.annoyed - delta)
		_update_visitor(v, delta)


func _overheard(id: StringName, line: Array) -> String:
	var front: Visitor = line.front()
	var t := front.served
	if t == 0:
		return ""
	var beat := mini(3, int(t * 4 / front.profile.seconds))
	var speaker: String = front.person.speaker if beat % 2 == 0 else officers[id].speaker
	var text: String = front.profile.openers[front.stop] if beat == 0 else front.profile.desk[front.stop][beat - 1]
	if beat >= 2 and _rivals(front, line):
		speaker = line[1].person.speaker if beat == 2 else front.person.speaker
		if id == EDUCATION:
			text = "Kakima, did you get admission also?" if beat == 2 else "Nikhil, tor maths-er marks ta boli? Mic chara?"
		else:
			text = "Iqbal-da, pension ele amar baki ta deben toh?" if beat == 2 else "Biren, when you put cha in that jol, I’ll pay for cha."
	return "%s:  %s" % [speaker, text]


func _rivals(front: Visitor, line: Array) -> bool:
	if line.size() < 2 or line[1] == player or front.stop != 0:
		return false
	return (front.person.npc_id == &"leela" and line[1].person.npc_id == &"nikhil") \
			or (front.person.npc_id == &"iqbal" and line[1].person.npc_id == &"biren")


func can_serve(id: StringName) -> bool:
	var line: Array = lines[id]
	if line.is_empty() or line.front() == player:
		return true
	_cut(id)
	return false


func _cut(id: StringName) -> void:
	var line: Array = lines[id]
	var index := line.find(player)
	var v: Visitor = line[index - 1] if index > 0 else line.back()
	line.erase(player)
	_talking = v
	var complaint: String = v.profile.cuts[v.cuts % v.profile.cuts.size()]
	v.cuts += 1
	v.annoyed = 20
	v.model.play(&"Idle", 0.15)
	var side := -1.0 if player.global_position.x < desks[id].x else 1.0
	_aside = Vector3(desks[id].x + side * 1.65, player.global_position.y, player.global_position.z)
	dialogue.start(v.person, [complaint])


func _update_visitor(v: Visitor, delta: float) -> void:
	if not v.path.is_empty():
		if v.approach(v.path.front(), delta):
			v.path.pop_front()
		return
	if v.done():
		v.face(v.position + Vector3.FORWARD, delta)
		return
	var id := v.counter()
	var line: Array = lines[id]
	if not v.queued:
		if not v.approach(_slot(id, line.size()), delta):
			return
		line.append(v)
		v.queued = true
	var index := line.find(v)
	if not v.approach(_slot(id, index), delta):
		return
	if index != 0:
		v.face(desks[id], delta)
		return
	v.served += delta
	if _rivals(v, line) and v.served >= v.profile.seconds * 0.5:
		v.face(line[1].position, delta)
	else:
		v.face(desks[id], delta)
	if v.served >= v.profile.seconds:
		served.emit(id)
		line.pop_front()
		v.served = 0
		v.queued = false
		v.stop += 1
		_depart(v, id)


func _depart(v: Visitor, id: StringName) -> void:
	# Step clear of the next customer, then use the open aisle and door centre.
	var side := signf(v.position.x)
	var door: float = DOORS[id]
	v.path.append(Vector3(side * 9.6, 0, v.position.z))
	v.path.append(Vector3(side * 9.6, 0, door))
	var lane := side * 0.65
	v.path.append(Vector3(lane, 0, door))
	if v.done():
		v.path.append(Vector3(lane, 0, 12.4))
		var x := 6.4 + people.find(v) * 1.9
		v.path.append(Vector3(x, 0, 12.4))
		v.path.append(Vector3(x, 0, 13.65))
		return
	var next := v.counter()
	var entry: float = DOORS[next]
	v.path.append(Vector3(lane, 0, entry))
	v.path.append(Vector3(desks[next].x, 0, entry))
