extends SceneTree
## Builds the first-person bow/arm `.glb` with a real skeleton and skin.
##
## This is an **original, procedural** asset: primitive parts are merged into
## skinned mesh surfaces, weighted to a small bone chain, and animated with a
## "draw" clip in `Skeleton3D` bone tracks. It is a genuine skinned rig (bone
## deformation), unlike the earlier non-skinned placeholder, but it is still
## blockout art rather than a hand-sculpted model.
##
## Run from the project root:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . \
##       --script tools/make_bow_glb.gd

const OUT_PATH := "res://assets/models/first_person_bow.glb"

## Bone chain: Bow holds the frame, String is pulled, Hand/Forearm carry the arm.
const BONES := [
	{"name": "Root", "parent": -1, "rest": Transform3D.IDENTITY},
	{"name": "Bow", "parent": 0, "rest": Transform3D.IDENTITY},
	{"name": "String", "parent": 1, "rest": Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02))},
	{"name": "Hand", "parent": 0, "rest": Transform3D(Basis.IDENTITY, Vector3(0.22, -0.42, 0.18))},
	{"name": "Forearm", "parent": 3, "rest": Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0))},
]

var _surfaces: Dictionary = {}
var _materials: Dictionary = {}


func _initialize() -> void:
	_materials = {
		"wood": _material(Color(0.42, 0.28, 0.16)),
		"pale": _material(Color(0.78, 0.74, 0.62)),
		"skin": _material(Color(0.72, 0.56, 0.42)),
		"sleeve": _material(Color(0.24, 0.3, 0.26)),
		"string": _material(Color(0.88, 0.86, 0.76)),
	}

	var root := Node3D.new()
	root.name = "FirstPersonBow"

	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	root.add_child(skeleton)
	for bone in BONES:
		var index := skeleton.add_bone(String(bone["name"]))
		skeleton.set_bone_parent(index, int(bone["parent"]))
		skeleton.set_bone_rest(index, bone["rest"] as Transform3D)
	skeleton.reset_bone_poses()

	# Bow frame.
	_part("box", Vector3(0, 0.34, 0), Vector3(0.045, 0.5, 0.05), "wood", "Bow", Vector3(0, 0, -0.12))
	_part("box", Vector3(0, -0.34, 0), Vector3(0.045, 0.5, 0.05), "wood", "Bow", Vector3(0, 0, 0.12))
	_part("box", Vector3(0, 0, 0), Vector3(0.07, 0.26, 0.09), "pale", "Bow")
	_part("box", Vector3(0.01, 0.58, -0.06), Vector3(0.05, 0.04, 0.05), "pale", "Bow")
	_part("box", Vector3(0.01, -0.58, 0.06), Vector3(0.05, 0.04, 0.05), "pale", "Bow")
	_part("box", Vector3(0.01, 0, 0.02), Vector3(0.012, 1.13, 0.012), "string", "String")

	# Arrow resting across the grip.
	_part("box", Vector3(0.03, 0.03, -0.3), Vector3(0.018, 0.018, 0.7), "pale", "Bow")
	_part("box", Vector3(0.03, 0.03, -0.67), Vector3(0.05, 0.05, 0.09), "pale", "Bow")

	# Arm: hand at the grip, forearm rising behind it, sleeve over the forearm.
	_part("box", Vector3(0.22, -0.42, 0.18), Vector3(0.12, 0.1, 0.14), "skin", "Hand")
	_part("cyl", Vector3(0.22, -0.24, 0.18), Vector3(0.055, 0.42, 0.055), "skin", "Forearm")
	_part("cyl", Vector3(0.22, -0.02, 0.18), Vector3(0.075, 0.28, 0.075), "sleeve", "Forearm")

	var mesh := ArrayMesh.new()
	for key in _surfaces.keys():
		var surface: Dictionary = _surfaces[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surface["vertices"]
		arrays[Mesh.ARRAY_NORMAL] = surface["normals"]
		arrays[Mesh.ARRAY_BONES] = surface["bones"]
		arrays[Mesh.ARRAY_WEIGHTS] = surface["weights"]
		arrays[Mesh.ARRAY_INDEX] = surface["indices"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var surface_index := mesh.get_surface_count() - 1
		mesh.surface_set_material(surface_index, _materials[key])

	var skin := Skin.new()
	skin.bind_count = skeleton.get_bone_count()
	for i in skeleton.get_bone_count():
		skin.set_bind_bone(i, i)
		skin.set_bind_pose(i, skeleton.get_bone_global_rest(i).affine_inverse())

	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "BowMesh"
	mesh_node.mesh = mesh
	mesh_node.skin = skin
	mesh_node.skeleton = NodePath("../Skeleton3D")
	root.add_child(mesh_node)

	# One skinned clip named "draw": the string and hand pull back together.
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)

	var anim := Animation.new()
	anim.length = 0.8
	anim.loop_mode = Animation.LOOP_NONE

	_track_position(
		anim, "Skeleton3D:String",
		BONES[2]["rest"].origin,
		BONES[2]["rest"].origin + Vector3(0, 0, 0.18)
	)
	_track_position(
		anim, "Skeleton3D:Hand",
		BONES[3]["rest"].origin,
		BONES[3]["rest"].origin + Vector3(0, 0, 0.18)
	)

	var library := AnimationLibrary.new()
	library.add_animation("draw", anim)
	player.add_animation_library("", library)

	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var error := gltf.append_from_scene(root, state)
	if error != OK:
		push_error("Bow export: append_from_scene failed (%d)" % error)
		quit(1)
		return
	error = gltf.write_to_filesystem(state, OUT_PATH)
	if error != OK:
		push_error("Bow export: write_to_filesystem failed (%d)" % error)
		quit(1)
		return
	print("Wrote ", OUT_PATH, " (", skeleton.get_bone_count(), " bones)")
	quit()


func _track_position(anim: Animation, path: String, from: Vector3, to: Vector3) -> void:
	var track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(track, NodePath(path))
	anim.position_track_insert_key(track, 0.0, from)
	anim.position_track_insert_key(track, 0.8, to)


## Adds one primitive to the merged skinned surface for its material.
func _part(
	shape: String, origin: Vector3, size: Vector3, material: String,
	bone: String, rotation_degrees := Vector3.ZERO
) -> void:
	var primitive: PrimitiveMesh
	if shape == "cyl":
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = size.x
		cylinder.bottom_radius = size.x * 1.1
		cylinder.height = size.y
		primitive = cylinder
	else:
		var box := BoxMesh.new()
		box.size = size
		primitive = box

	var arrays := primitive.get_mesh_arrays()
	var transform := Transform3D(
		Basis.from_euler(rotation_degrees * (PI / 180.0)), origin
	)
	var bone_index := 0
	for i in BONES.size():
		if String(BONES[i]["name"]) == bone:
			bone_index = i
			break

	var surface: Dictionary = _surfaces.get(material, {})
	var vertices: PackedVector3Array = surface.get("vertices", PackedVector3Array())
	var normals: PackedVector3Array = surface.get("normals", PackedVector3Array())
	var bones: PackedInt32Array = surface.get("bones", PackedInt32Array())
	var weights: PackedFloat32Array = surface.get("weights", PackedFloat32Array())
	var indices: PackedInt32Array = surface.get("indices", PackedInt32Array())
	var base := vertices.size()

	var source_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var source_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if source_indices.is_empty():
		for i in source_vertices.size():
			source_indices.append(i)
	var normal_basis := transform.basis.inverse().transposed()
	for i in source_vertices.size():
		vertices.append(transform * source_vertices[i])
		normals.append((normal_basis * source_normals[i]).normalized())
		for b in 4:
			bones.append(bone_index if b == 0 else 0)
			weights.append(1.0 if b == 0 else 0.0)
	for index in source_indices:
		indices.append(base + index)

	surface["vertices"] = vertices
	surface["normals"] = normals
	surface["bones"] = bones
	surface["weights"] = weights
	surface["indices"] = indices
	_surfaces[material] = surface


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.75
	return material
