extends SceneTree

const BOOK := preload("res://resources/quests/scholarship_application.tres")
var failures := 0


func _initialize() -> void:
	var q := QuestManager.new(BOOK)
	var bag := q.inventory
	_check(bag.contents().size() == 1 and bag.valid(&"letter"), "Only the letter is held at spawn")
	_check(q.journal().size() == 1 and not q.approve(), "Future requirements remain hidden")
	q.retrieve_record()
	_check(not bag.valid(&"record") and not q.file_copy(), "Cannot skip intake")
	q.begin()
	_check(q.journal().size() == 2 and q.active(&"school"), "Only Education is revealed")
	_check(q.submit_school("BC-2007-4816", "HS-8248") != "", "Wrong school number rejected")
	_check(q.submit_school("wrong", "HS-8249") != "", "Wrong birth number rejected")
	_check(q.submit_school("BC-2007-4816", "HS-8249") == "", "Education retry succeeds")
	_check(not q.file_copy(), "Cannot file an original")
	q.photocopy()
	_check(q.file_copy() and not q.file_copy(), "Only one copy is filed")
	_check(bag.valid(&"school") and not bag.valid(&"school_copy"), "Original stays with student")
	q.retrieve_record()
	q.request_correction()
	_check(q.correct_record("Anika Raman", "Anika Rmaan") != "", "Reversed names rejected")
	_check(bag.valid(&"record") and not q.can_copy(), "Rejected form does not revoke or issue")
	_check(q.correct_record("Anika Rmaan", "Anika Raman") == "", "Correct form succeeds")
	_check(not bag.valid(&"record") and bag.get_item(&"record").status == "Revoked", "Revocation retained in folder")
	q.photocopy()
	_check(q.file_copy() and q.active(&"identity"), "ID is revealed after both copies")
	_check(q.apply_for_id([&"school"], true) != "", "Missing certificate rejected")
	_check(q.apply_for_id([&"school", &"letter"], true) != "", "Wrong document rejected")
	_check(q.apply_for_id([&"school", &"record"], true) != "", "Revoked record rejected")
	_check(q.apply_for_id([&"school", &"housing"], false) != "", "Verification is required")
	_check(q.apply_for_id([&"housing", &"school"], true) == "", "Package accepted in either order")
	q.collect_id()
	_check(not bag.valid(&"id"), "Cannot collect early")
	q.process_id(3.1)
	q.collect_id()
	var copy := q.officer_file.get_item(&"school_copy")
	q.officer_file.exchange([copy.id], [])
	_check(not q.approve(), "Officer must have both filed photocopies")
	q.officer_file.exchange([], [copy])
	_check(q.approve() and not q.approve(), "Approval issued once")
	_check(q.officer_file.contents().size() == 4, "Complete officer package")
	_check(bag.has_all([&"approved", &"school", &"housing", &"id"]) and not bag.valid(&"letter"), "Signed letter replaces request")
	_check(QuestManager.new(BOOK).inventory.contents().size() == 1, "Restart clears state")
	if failures == 0:
		print("PASS: staged requirements, retries, revocation, photocopies, ID processing and approval")
	quit(int(failures > 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
