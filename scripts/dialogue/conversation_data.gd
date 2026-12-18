class_name ConversationData
extends Resource

@export var npc_id: StringName
@export var speaker: String
@export var department: String
@export var action_text: String
@export_multiline var ready_lines: Array[String]
@export_multiline var completed_lines: Array[String]
