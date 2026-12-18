extends SceneTree

## Export the actual generated layout, then package the offline bake for Godot.
const CACHE := "res://.godot/office_bake"
const OUTPUT := "res://resources/office_lighting.res"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if "pack" in OS.get_cmdline_user_args():
		_pack()
		return
	var floor_scene := load("res://scenes/levels/office_floor.tscn") as PackedScene
	var office := floor_scene.instantiate()
	office.baked_lighting = null
	root.add_child(office)
	var lamps := []
	for mount in office.get_node("Lighting/FixtureMounts").get_children():
		var light: SpotLight3D = mount.get_node("Emitter")
		if light.visible:
			var c := light.light_color.srgb_to_linear()
			lamps.append([_xyz(light.global_position), _xyz(mount.global_basis.x), [c.r, c.g, c.b], light.light_energy])
	var windows := []
	for marker in office.get_node("WindowOpenings").find_children("*", "Marker3D", true, false):
		windows.append([_xyz(marker.global_position + Vector3.UP * 0.61), _xyz(-marker.global_basis.z)])
	var blockers := FileAccess.open(CACHE + ".triangles", FileAccess.WRITE)
	var charts := {}
	for node: MeshInstance3D in office.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() or office.get_node("Lighting").is_ancestor_of(node):
			continue
		for i in node.mesh.get_surface_count():
			var material := node.get_active_material(i) as BaseMaterial3D
			if material and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var arrays := node.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array = node.global_transform * arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var triangles := PackedVector3Array()
			for index in indices:
				triangles.append(vertices[index])
			blockers.store_buffer((vertices if indices.is_empty() else triangles).to_byte_array())
			if node.name != &"Finish":
				continue
			var faces := {}
			for j in vertices.size():
				var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][j].round()
				var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][j]
				if not faces.has(normal):
					faces[normal] = [_xyz(normal), []]
				faces[normal][1].append([uv.x, uv.y, vertices[j].x, vertices[j].y, vertices[j].z])
			charts["../" + str(office.get_path_to(node))] = faces.values()
	var manifest := FileAccess.open(CACHE + ".json", FileAccess.WRITE)
	manifest.store_string(JSON.stringify({"lamps": lamps, "windows": windows, "charts": charts}))
	print("Exported %d static surfaces, %d lamps and %d windows" % [charts.size(), lamps.size(), windows.size()])
	quit()


func _xyz(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


func _pack() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CACHE + ".atlas"))
	var size: int = layout.size_px
	var pixels := FileAccess.get_file_as_bytes(CACHE + ".rgbh")
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBH, pixels)
	var texture := Texture2DArray.new()
	if texture.create_from_images([image]) != OK:
		quit(1)
		return
	var data := LightmapGIData.new()
	data.set_lightmap_textures([texture])
	data.set_uses_spherical_harmonics(false)
	for path in layout.rectangles:
		var r: Array = layout.rectangles[path]
		data.add_user(NodePath(path), Rect2(r[0], r[1], r[2], r[3]), 0, -1)
	var result := ResourceSaver.save(data, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	print("Lightmap: %d users, %s" % [data.get_user_count(), error_string(result)])
	quit(result)
