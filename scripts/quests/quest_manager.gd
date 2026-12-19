class_name QuestManager
extends RefCounted

signal changed

const FULL_NAME := "Anika Raman"
const RECORDED_NAME := "Anika Rmaan"
const BIRTH_NUMBER := "BC-2007-4816"
const SCHOOL_ID := "HS-8249"
const BIRTH_DATE := "14 May 2007"
const PERSONAL := "Full name: %s\nDate of birth: " + BIRTH_DATE + "\nResidential address: 18 Banyan Lane, Devapur 410028"
const LETTER := (PERSONAL % FULL_NAME) + "\nBirth Certificate Number: " + BIRTH_NUMBER + "\nHigh School ID: " + SCHOOL_ID + "\nScholarship application number: SCH-26-0417"
const ID_SECONDS := 3.0

var inventory := DocumentInventory.new()
var officer_file := DocumentInventory.new()
var current: QuestDefinition
var id_remaining := -1.0
var correction_requested := false
var _book: QuestBook
var _index := 0


func _init(book: QuestBook) -> void:
	_book = book
	current = book.definitions[0]
	inventory.exchange([], [_document(&"letter", "Approval Request Letter", LETTER, "Pending")])
	inventory.file(&"letter")


func _document(id: StringName, title: String, body: String, status := "Issued", category := "Original") -> DocumentData:
	var item := DocumentData.new()
	item.id = id
	item.display_name = title
	item.description = body
	item.status = status
	item.category = category
	return item


func _advance() -> void:
	_index += 1
	current = _book.definitions[_index] if _index < _book.definitions.size() else null
	changed.emit()


func active(id: StringName) -> bool:
	return current != null and current.id == id


func journal() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for mission in _book.definitions:
		entries.append({
			"title": mission.title, "description": mission.description,
			"objective": objective() if mission == current else "",
			"state": "Active" if mission == current else "Completed",
		})
		if mission == current:
			break
	return entries


func objective() -> String:
	if not current:
		return ""
	if active(&"school") or active(&"housing"):
		if inventory.valid(copy_id()):
			return "Take your photocopy to Main Approval at Counter 04."
		if inventory.valid(current.id):
			return "Make a copy in the Xerox Room, opposite Counter 04."
		if active(&"housing") and inventory.valid(&"record"):
			return "Check the record against your letter. Ask Housing at Counter 02 to correct the error."
	if active(&"identity") and id_remaining >= 0:
		return "Collect your Civilian ID at Counter 03." if id_remaining == 0 else "Your card is printing at Counter 03."
	return current.objective


func issue_receipt(subject: String, code: String) -> void:
	inventory.exchange([], [_document(&"receipt", "Witness Receipt",
			subject + "\n\nWitness reference: " + code + "\n\nValid for one committee hearing only.")])


func begin() -> void:
	if active(&"intake") and inventory.valid(&"letter"):
		_advance()


func submit_school(birth: String, school_id: String) -> String:
	if not active(&"school") or inventory.valid(&"school"):
		return "There is no open school request."
	if birth.strip_edges().to_upper() != BIRTH_NUMBER or school_id.strip_edges().to_upper() != SCHOOL_ID:
		return "The numbers don’t match the register. Check both against your letter."
	inventory.exchange([], [_document(&"school", "High School Certificate",
			FULL_NAME + "\nHigh School ID: " + SCHOOL_ID + "\nSecondary studies completed. • Devapur High School")])
	changed.emit()
	return ""


func retrieve_record() -> void:
	if active(&"housing") and not inventory.get_item(&"record"):
		inventory.exchange([], [_document(&"record", "Residential Record", PERSONAL % RECORDED_NAME, "Issued", "Register extract")])
		changed.emit()


func request_correction() -> void:
	if active(&"housing") and inventory.valid(&"record"):
		correction_requested = true


func correct_record(old: String, corrected: String) -> String:
	if not active(&"housing") or not correction_requested or not inventory.valid(&"record"):
		return "Request a correction from Housing first."
	if old.strip_edges() != RECORDED_NAME or corrected.strip_edges() != FULL_NAME:
		return "Enter the name exactly as it appears on the record, then the name on your letter."
	inventory.get_item(&"record").status = "Revoked"
	inventory.exchange([], [_document(&"housing", "Residential Certificate", PERSONAL % FULL_NAME, "Corrected")])
	changed.emit()
	return ""


func copy_id() -> StringName:
	return StringName(str(current.id) + "_copy") if current else &""


func can_copy() -> bool:
	return (active(&"school") or active(&"housing")) and inventory.valid(current.id) and not inventory.valid(copy_id())


func photocopy() -> void:
	if not can_copy():
		return
	var source := inventory.get_item(current.id)
	inventory.exchange([], [_document(copy_id(), source.display_name + " • Copy", source.description, source.status, "Photocopy")])
	changed.emit()


func file_copy() -> bool:
	if not (active(&"school") or active(&"housing")) or not inventory.valid(copy_id()):
		return false
	var copy := inventory.get_item(copy_id())
	officer_file.exchange([], [copy])
	inventory.exchange([copy.id], [])
	_advance()
	return true


func apply_for_id(selected: Array[StringName], verified: bool) -> String:
	if not active(&"identity") or id_remaining >= 0:
		return "There is no open ID application."
	for id in selected:
		if not inventory.valid(id):
			return "Remove any missing or revoked documents."
	if selected.size() != 2 or not selected.has(&"school") or not selected.has(&"housing"):
		return "Attach only the two original certificates."
	if inventory.get_item(&"housing").status != "Corrected" or inventory.get_item(&"school").category != "Original" or inventory.get_item(&"housing").category != "Original":
		return "Attach your original school certificate and corrected residential certificate."
	if not verified:
		return "Please verify your personal information before submitting."
	id_remaining = ID_SECONDS
	changed.emit()
	return ""


func process_id(delta: float) -> void:
	if id_remaining > 0:
		id_remaining = maxf(0, id_remaining - delta)
		if id_remaining == 0:
			changed.emit()


func collect_id() -> void:
	if active(&"identity") and id_remaining == 0:
		inventory.exchange([], [_document(&"id", "Civilian ID", "ID No. CIV-260417\n" + PERSONAL % FULL_NAME)])
		_advance()


func approve() -> bool:
	if not active(&"final") or not inventory.valid(&"letter") or not inventory.valid(&"id"):
		return false
	if not officer_file.valid(&"school_copy") or not officer_file.valid(&"housing_copy"):
		return false
	if officer_file.get_item(&"housing_copy").status != "Corrected":
		return false
	officer_file.exchange([], [inventory.get_item(&"letter"), inventory.get_item(&"id")])
	inventory.exchange([&"letter"], [_document(&"approved", "Approved Request Letter", LETTER, "Approved")])
	_advance()
	return true
