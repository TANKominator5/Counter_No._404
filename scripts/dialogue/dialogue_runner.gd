class_name DialogueRunner
extends RefCounted

signal opened(speaker: String, department: String)
signal line_changed(text: String, page: int, total: int)
signal closed(completion_event: StringName)

var _lines: Array[String] = []
var _index: int = 0
var _completion_event: StringName


func start(conversation: ConversationData, lines: Array[String], event: StringName = &"") -> void:
	if not _lines.is_empty() or lines.is_empty():
		return
	_lines = lines
	_completion_event = event
	_index = 0
	opened.emit(conversation.speaker, conversation.department)
	_show_line()


func advance() -> void:
	if _lines.is_empty():
		return
	_index += 1
	if _index == _lines.size():
		_finish(_completion_event)
	else:
		_show_line()


func dismiss() -> void:
	if not _lines.is_empty():
		_finish(&"")


func _show_line() -> void:
	line_changed.emit(_lines[_index], _index + 1, _lines.size())


func _finish(completion_event: StringName) -> void:
	_lines = []
	_completion_event = &""
	closed.emit(completion_event)
