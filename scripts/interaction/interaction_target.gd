class_name InteractionTarget
extends CollisionObject3D

signal interacted

const Keyboard := preload("res://scripts/ui/keyboard.gd")

@export var action_text: String = "Interact"


func get_prompt() -> String:
	return "%s   ·   %s" % [Keyboard.label("interact"), action_text]


func interact() -> void:
	interacted.emit()
