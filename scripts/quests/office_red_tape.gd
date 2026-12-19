extends RefCounted

enum Step { NONE, OFFER, READING, QUIZ, FETCH, WITNESS, REPORT }

const OWNERS := {
	&"school": &"receptionist", &"housing": &"records_clerk",
	&"identity": &"verification_officer", &"final": &"senior_officer",
}
const COUNTERS := {
	&"receptionist": "Education (01)", &"records_clerk": "Housing (02)",
	&"verification_officer": "Civilian ID (03)", &"senior_officer": "Main Approval (04)",
}
const CASES := [
	{
		"title": "Biren-da’s last chamoch",
		"item": "Biren-da’s teaspoon",
		"fetch": "Ei nin, the spoon. I borrowed it for one cup of cha in March. I was halfway through stirring when the lunch bell rang.",
		"witness": "One chamoch, returned dry. Bhalo. Wet spoons have to go through Fisheries. Don’t ask me who made that rule.",
		"clauses": [
			"Biren-da supplied six teaspoons. Five went upstairs with the cha during the last bandh. The office was officially shut. Chhere din.",
			"A spoon in use belongs to Catering. Leave it in a cup overnight and it becomes a permanent fixture under Maintenance.",
			"Yesterday Iqbal-da finished his cha and put the spoon in a glass. It spent the night there. Now listen carefully.",
			"Anything kept in glass overnight counts as a window display. All window displays belong to Estates. Haan, even on the ground floor.",
		],
		"question": "Who owns the spoon this morning?",
		"answers": ["Estates", "Catering", "Maintenance"],
	},
	{
		"title": "The money plant’s attendance",
		"item": "the money plant’s attendance sheet",
		"fetch": "I signed for the money plant. One cutting at my house, one at Didi’s, one at the club. Technically it’s on field duty.",
		"witness": "Haan, I recognise that leaf. Its mother used to be in a Horlicks bottle on my windowsill.",
		"clauses": [
			"A plant is present if one leaf reaches the office by nine. Roots can come on the next local.",
			"After nine, mark it late. If it comes without a pot, forget the time and enter it as a visitor.",
			"One exception. On watering days all plants without pots go in the Deliveries register. Even if we know the family.",
			"Today is watering day. At 9:05 Biren-da handed in a money plant cutting wrapped in yesterday’s Anandabazar Patrika. No pot.",
		],
		"question": "Which register gets the money plant?",
		"answers": ["Deliveries", "Late arrivals", "Visitors"],
	},
	{
		"title": "The chief guest’s chair",
		"item": "the spare chair’s transfer order",
		"fetch": "Here’s the transfer order. I’d send the chair also, but the minute I move it the door shuts and everyone assumes I’ve gone for lunch.",
		"witness": "The chair’s still here. Transfer hoye gechhe, joining hoyni. Very common.",
		"clauses": [
			"Our para club lent us a revolving chair for the chief guest. He turned round to wave at the crowd and went straight down the ramp.",
			"Four or more working wheels make a vehicle. Fewer make furniture. A vehicle needs a licence. Furniture needs a cover.",
			"But anything holding a door open is a doorstop, regardless of wheels. This amendment was passed ten minutes after the incident.",
			"The inspector found five wheels, one broken, no licence and no cover. The chair was holding the door open. The chief guest came by auto.",
		],
		"question": "What did the inspector find?",
		"answers": ["A doorstop", "An unlicensed vehicle", "Uncovered furniture"],
	},
	{
		"title": "Rubber Band Babu retires",
		"item": "the rubber band’s pension file",
		"fetch": "Thirty years holding this pension file together. Yesterday it snapped. Aar parlo na. Nobody thought to take the file off it.",
		"witness": "Two halves, same employee number. One farewell gift. Don’t let the committee collect chanda twice.",
		"clauses": [
			"Stationery gets one month’s leave for every year of service. Rubber Band Babu has put in thirty years. Same post, same file.",
			"Unused leave carries over. He never took a day off. Even on Ashtami he was holding things together.",
			"Ordinary leave is capped at twelve months. Apply that cap first. Then add six months extra if the band snapped on duty.",
			"He snapped yesterday while the pension file was being opened. First time in thirty years anybody opened it. The excitement, bodhoy.",
		],
		"question": "How much leave do we owe the band?",
		"answers": ["18 months", "12 months", "36 months"],
	},
	{
		"title": "The disputed mishtir baksho",
		"item": "the mishti box permit",
		"fetch": "Here’s the permit. Somebody’s son got a government job. We’ve received one box of mishti and six different versions of how he got it.",
		"witness": "I witnessed the box. Through that little plastic window. Twelve sandesh. Eleven whole and one with a very familiar thumbprint.",
		"clauses": [
			"Office celebrations start at four. Open the mishti box ten minutes before. Any earlier and the back row gets only the cardamom.",
			"On stocktaking days the celebration moves to three. Today is stocktaking day. So far we’ve counted the sweets four times.",
			"However, any box with a handwritten message counts as official correspondence instead. Open correspondence only at noon.",
			"Someone’s written ‘Boro-babur jonno duto’ on the lid. In blue ink. Boro-babu insists it’s a serving suggestion.",
		],
		"question": "What time should we open the mishti box?",
		"answers": ["12:00", "2:50", "3:50"],
	},
]

var step := Step.NONE
var owner: StringName
var courier: StringName
var witness: StringName
var issue: Dictionary
var receipt: String
var codes: Array[String] = []
var cleared: Array[StringName] = []
var _deck := CASES.duplicate()


func _init() -> void:
	_deck.shuffle()


func begin_if_due(mission: StringName, npc: StringName) -> void:
	if step != Step.NONE or mission in cleared or OWNERS.get(mission, &"") != npc:
		return
	owner = npc
	issue = _deck.pop_back()
	var route := COUNTERS.keys()
	route.erase(owner)
	route.shuffle()
	courier = route[0]
	witness = route[1]
	var number := randi_range(12, 87)
	codes = ["R-%d/B" % number, "R-%d/D" % number, "R-%d/B" % (number + 1)]
	receipt = codes.pick_random()
	step = Step.OFFER


func objective() -> String:
	match step:
		Step.FETCH:
			return "Collect %s from %s." % [issue.item, COUNTERS[courier]]
		Step.WITNESS:
			return "Get %s witnessed at %s." % [issue.item, COUNTERS[witness]]
		Step.REPORT:
			return "Inspect the witness receipt in your folder before reporting to %s." % COUNTERS[owner]
		Step.READING, Step.QUIZ:
			return "Finish the circular at %s and pass the oral check." % COUNTERS[owner]
		_:
			return "Choose how to clear the hold at %s." % COUNTERS[owner]
