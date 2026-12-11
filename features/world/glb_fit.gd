class_name GlbFit
extends RefCounted
## Small, read-only bounds helpers for placing optional user-supplied GLB art.
## Original source scenes are never modified; only a fresh instance is scaled.


static func place_fit(
	parent: Node3D, scene: PackedScene, node_name: String, at: Vector3,
	target_height: float, yaw_degrees: float = 0.0
) -> Node3D:
	if scene == null or parent == null:
		return null

	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null

	inst.name = node_name
	inst.position = Vector3.ZERO
	inst.rotation = Vector3.ZERO
	inst.scale = Vector3.ONE
	parent.add_child(inst)

	var bounds := get_local_bounds(inst)
	var natural_height := bounds.size.y
	var factor := 1.0
	if natural_height > 0.0001 and target_height > 0.0:
		factor = clampf(target_height / natural_height, 0.001, 50.0)

	inst.scale = Vector3.ONE * factor
	inst.position = at + Vector3(0.0, -bounds.position.y * factor, 0.0)
	inst.rotation.y = deg_to_rad(yaw_degrees)
	return inst


static func get_local_bounds(root: Node3D) -> AABB:
	var points: Array[Vector3] = []
	_collect_points(root, Transform3D.IDENTITY, points)
	if points.is_empty():
		return AABB(Vector3.ZERO, Vector3.ZERO)

	var first: Vector3 = points[0]
	var min_v: Vector3 = first
	var max_v: Vector3 = first
	for point in points:
		min_v = min_v.min(point)
		max_v = max_v.max(point)
	return AABB(min_v, max_v - min_v)


static func _collect_points(node: Node3D, accumulated: Transform3D, points: Array[Vector3]) -> void:
	var local_transform: Transform3D = accumulated * node.transform
	if node is MeshInstance3D:
		var mesh_instance: MeshInstance3D = node
		if mesh_instance.mesh != null:
			var aabb: AABB = mesh_instance.mesh.get_aabb()
			for sx in [0.0, 1.0]:
				for sy in [0.0, 1.0]:
					for sz in [0.0, 1.0]:
						var corner := aabb.position + Vector3(
							sx * aabb.size.x, sy * aabb.size.y, sz * aabb.size.z
						)
						points.append(local_transform * corner)

	for child in node.get_children():
		if child is Node3D:
			_collect_points(child as Node3D, local_transform, points)
