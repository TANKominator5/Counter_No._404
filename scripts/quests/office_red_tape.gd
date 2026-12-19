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
		"title": "The missing teaspoon",
		"item": "the canteen teaspoon",
		"fetch": "I borrowed it to stir my tea in March. It’s December. I was still stirring.",
		"witness": "One teaspoon, returned dry. Good. Wet spoons go through Fisheries.",
		"clauses": [
			"The canteen owns six teaspoons. Five are on study leave. The sixth is the subject of this hearing.",
			"Cutlery that touches tea belongs to Catering. Cutlery left in a mug overnight becomes a fixture.",
			"Fixtures go to Maintenance. However, this spoon spent the night in a glass, which is legally a window.",
			"Windows belong to Estates. Please stop looking at the clock. That’s also theirs.",
		],
		"question": "Who owns the spoon this morning?",
		"answers": ["Estates", "Catering", "Maintenance"],
	},
	{
		"title": "Emergency fern census",
		"item": "the fern’s attendance sheet",
		"fetch": "Here. I signed for the fern. It’s been working from home since the windows stopped opening.",
		"witness": "I recognise that signature. Very distinctive fronds.",
		"clauses": [
			"A plant is present if at least one leaf crosses the threshold before nine. Roots are optional.",
			"A plant arriving after nine is late. A plant arriving without a pot is a visitor.",
			"Visitors must sign in. Except on watering days, when all unpotted arrivals count as deliveries.",
			"Today is watering day. At 9:05 someone pushed a bare fern through the letterbox.",
		],
		"question": "Which register gets the fern?",
		"answers": ["Deliveries", "Late arrivals", "Visitors"],
	},
	{
		"title": "The chair with no posting",
		"item": "the spare chair’s transfer order",
		"fetch": "Take this order. I’d send the chair too, but it’s the only thing holding my door open.",
		"witness": "I can confirm the chair hasn’t moved. A remarkably smooth transfer.",
		"clauses": [
			"A chair with four working wheels is a vehicle. Fewer than four makes it furniture.",
			"Vehicles need a parking permit. Furniture needs a dust cover. We have neither.",
			"A chair supporting a door takes the legal status of a doorstop, regardless of wheel count.",
			"Our chair has five wheels, one broken. It has held the door open since the last inspection.",
		],
		"question": "What did the inspector find?",
		"answers": ["A doorstop", "An unlicensed vehicle", "Uncovered furniture"],
	},
	{
		"title": "The retirement of a rubber band",
		"item": "the rubber band’s pension file",
		"fetch": "Thirty years holding this file together. Yesterday it snapped. I know how it feels.",
		"witness": "Two halves, one employee number. I’ll allow it.",
		"clauses": [
			"Stationery earns one month of leave per year of service. Our rubber band worked thirty years.",
			"Unused leave rolls over. A band that snaps on duty receives an extra six months.",
			"The total is capped at twelve months. This cap applies before the injury bonus is added.",
			"It snapped on duty yesterday. It never took a day off. We tried to get it to relax.",
		],
		"question": "How much leave do we owe the band?",
		"answers": ["18 months", "12 months", "36 months"],
	},
	{
		"title": "The unofficial birthday",
		"item": "the office birthday cake permit",
		"fetch": "Here’s the permit. The cake is evidence now. I’ve secured two slices in my desk.",
		"witness": "I witnessed the cake. In fact, I witnessed it twice.",
		"clauses": [
			"Celebrations start at four. Cake must be cut ten minutes before the celebration.",
			"On inventory days, all celebrations move forward to three. Today is inventory day.",
			"A cake with writing on it is correspondence. Correspondence may only be opened at noon.",
			"This one says ‘Happy Birthday’. Cutting counts as opening. Eating counts as destruction of records.",
		],
		"question": "When can we cut this cake?",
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
