extends Node
## The generated house-to-square lanes, individual dirt/cobble tiles, and the
## supplied-art well must not sit on a building.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _mesh_aabb(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var box: AABB = mesh.global_transform * mesh.mesh.get_aabb()
		if first:
			out = box
			first = false
		else:
			out = out.merge(box)
	return out


func _ready() -> void:
	await get_tree().process_frame
	var dirt := load("res://assets/from_2d/materials/path_dirt.png") as Texture2D
	var cobble := load("res://assets/from_2d/materials/path_cobble.png") as Texture2D
	_check(dirt != null and dirt.get_width() == 68 and dirt.get_height() == 68, "dirt is the 68px tile, not the atlas")
	_check(cobble != null and cobble.get_width() == 80 and cobble.get_height() == 80, "cobble is the 80px tile, not the atlas")

	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	for i in 8:
		await get_tree().process_frame
	var realm := town.find_child("Realm", true, false) as Node3D
	_check(realm != null, "the town realm exists")
	if realm == null:
		_finish()
		return

	var spurs := 0
	var path_nodes: Array[Node] = []
	var lane_points: Array[Vector2] = []
	for child in realm.get_children():
		var name := String(child.name)
		if name.begins_with("Spur_"):
			spurs += 1
		if name.begins_with("Spur_") or name.begins_with("Path") or name.begins_with("Lane"):
			path_nodes.append(child)
		if child is TownRibbon:
			for point in (child as TownRibbon).points:
				lane_points.append(Vector2(point.x, point.z))
	_check(spurs >= 3, "houses that need one have a generated door spur (%d)" % spurs)
	_check(not path_nodes.is_empty(), "the realm builds lanes")

	var buildings := town.get_node_or_null("Buildings")
	if buildings != null and not lane_points.is_empty():
		for child in buildings.get_children():
			var building := child as TownBuilding
			if building == null or building.ruined or building.style == TownBuilding.Style.RUIN:
				continue
			var door := building.to_global(
				Vector3(building.door_offset, 0.0, -building.footprint.y * 0.5 - 1.0)
			)
			var door_flat := Vector2(door.x, door.z)
			var nearest := INF
			for point in lane_points:
				nearest = minf(nearest, door_flat.distance_to(point))
			_check(nearest <= 4.5, "%s has a path at its door (%.1f m)" % [building.name, nearest])
	for path_node in path_nodes:
		for mesh in path_node.find_children("*", "MeshInstance3D", true, false):
			var material := (mesh as MeshInstance3D).material_override as StandardMaterial3D
			if material != null and material.albedo_texture != null:
				var texture_path := material.albedo_texture.resource_path
				_check(
					not texture_path.contains("Atlas"),
					"%s uses an individual tile, not the atlas" % path_node.name
				)

	var well := realm.find_child("GlbWell0", true, false) as Node3D
	var ruin := town.find_child("GoneRuin", true, false) as Node3D
	_check(well != null, "the supplied well exists")
	_check(ruin != null, "the ruin it used to overlap exists")
	if well != null and ruin != null:
		var well_box := _mesh_aabb(well)
		var ruin_box := _mesh_aabb(ruin)
		_check(not well_box.intersects(ruin_box), "GlbWell0 does not overlap GoneRuin")

	var site := realm.find_child("LoreFestival_teeth_day", true, false)
	_check(site != null, "the Teeth Day site is placed at the Hollow Oak")
	_finish()


func _finish() -> void:
	print("PATH_NETWORK_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("PATH_NETWORK_SMOKE_OK" if _failures == 0 else "PATH_NETWORK_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
