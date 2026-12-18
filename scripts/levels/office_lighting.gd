extends Node3D

const EMITTER := preload("res://scenes/levels/office_ceiling_light.tscn")
const COOL := Color("#d7fff6")
const WARM := Color("#fff2cf")

# Rows run north to south. Leave some perimeter bays unlit, and use warmer
# replacement lamps in the public seating, copy and records areas.
const ROWS := [
	"0CWCCC0", # Housing and ID counters
	"WC0CCCW",
	"0CCCWC0",
	"0WWCCC0", # Copiers and approval
	"CC0CCWC",
	"0WCCCC0",
	"0CCCWW0", # Education and waiting
	"WC0C0CW",
	"0CCCWC0",
]
var _tube_materials := {}


func _ready() -> void:
	# Three rows per department, plus one continuous column above the corridor.
	var rows := [-17.1, -13.6, -9.9, -4.1, -0.3, 4.1, 9.9, 13.0, 16.3]
	var columns := [-16.0, -11.5, -6.5, 0.0, 6.5, 11.5, 16.0]
	for row in rows.size():
		for column in columns.size():
			var z: float = rows[row]
			var x: float = columns[column]
			var lamp: String = ROWS[row][column]
			var mount := Marker3D.new()
			mount.name = "Fixture%d" % ($FixtureMounts.get_child_count() + 1)
			mount.position = Vector3(x, 3.3, z)
			if x == 0.0:
				mount.rotation.y = PI / 2
			$FixtureMounts.add_child(mount)
			var emitter := EMITTER.instantiate() as SpotLight3D
			emitter.name = "Emitter"
			emitter.visible = lamp != "0"
			emitter.light_color = WARM if lamp == "W" else COOL
			emitter.shadow_enabled = absf(x) == 11.5 and row in [0, 3, 6]
			if emitter.shadow_enabled:
				emitter.light_energy = 3.5
			mount.add_child(emitter)


func light_tubes(mount: Marker3D) -> void:
	var tubes := mount.find_child("Fluorescent_Tubes", true, false) as MeshInstance3D
	if not tubes:
		return
	var emitter: SpotLight3D = mount.get_node("Emitter")
	var tint := emitter.light_color if emitter.visible else Color.BLACK
	if not _tube_materials.has(tint):
		var glass := tubes.get_active_material(0).duplicate() as BaseMaterial3D
		glass.emission_enabled = emitter.visible
		glass.emission = tint
		glass.emission_energy_multiplier = 5.5
		_tube_materials[tint] = glass
	tubes.material_override = _tube_materials[tint]
