class_name DocumentInventory
extends RefCounted

signal changed

var _owned: Dictionary[StringName, DocumentData] = {}
var out: Array[StringName] = []
var inspected: Array[StringName] = []


func take_out(id: StringName) -> void:
	if _owned.has(id) and not out.has(id):
		out.append(id)


func file(id: StringName) -> void:
	out.erase(id)


func inspect(id: StringName) -> DocumentData:
	if not out.has(id):
		return null
	if not inspected.has(id):
		inspected.append(id)
	return get_item(id)


func has_all(ids: Array[StringName]) -> bool:
	for id in ids:
		if not _owned.has(id):
			return false
	return true


func contents() -> Array[DocumentData]:
	return _owned.values()


func get_item(id: StringName) -> DocumentData:
	return _owned.get(id)


func valid(id: StringName) -> bool:
	var item := get_item(id)
	return item != null and item.status != "Revoked"


func exchange(submitted: Array[StringName], rewards: Array[DocumentData]) -> void:
	for id in submitted:
		_owned.erase(id)
		out.erase(id)
		inspected.erase(id)
	for item in rewards:
		_owned[item.id] = item
		take_out(item.id)
	if not submitted.is_empty() or not rewards.is_empty():
		changed.emit()
