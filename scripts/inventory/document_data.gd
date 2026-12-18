class_name DocumentData
extends Resource

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category: String = "Scholarship paperwork"
@export_enum("Issued", "Pending", "Revoked", "Corrected", "Approved") var status: String = "Issued"
@export var visual: Texture2D
