extends Node
## Phase 6 baseline: scene-complexity measurement for the town.
##
##   godot --headless --path . tests/performance_baseline.tscn
##
## Headless Godot does not render, so this prints a *scene complexity* baseline
## (build time, node counts, batching) rather than an FPS number. Real frame
## time and draw calls must be read from F3 in the editor or a export build.

var _total := 0
var _node3d := 0
var _mesh := 0
var _multi_mesh := 0
var _instances := 0
var _lights := 0
var _shapes := 0
var _static_bodies := 0
var _particles := 0
var _audio3d := 0
var _labels3d := 0
var _max_children := 0
var _shadow_lights := 0


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		push_error("PERF_BASELINE_FAILED: town scene did not load")
		get_tree().quit(1)
		return

	var memory_before := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	var started := Time.get_ticks_msec()
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame
	var build_ms := Time.get_ticks_msec() - started
	var memory_after := int(Performance.get_monitor(Performance.MEMORY_STATIC))

	_count_tree(town)

	print("--- TOWN SCENE BASELINE (headless: no rendering) ---")
	print("build time (instantiate + 2 frames): %d ms" % build_ms)
	print("nodes: %d" % _total)
	print("Node3D: %d" % _node3d)
	print("MeshInstance3D: %d" % _mesh)
	print("MultiMeshInstance3D: %d (batched draw calls)" % _multi_mesh)
	print("batched instances: %d" % _instances)
	print("Light3D: %d (%d with shadows on)" % [_lights, _shadow_lights])
	print("CollisionShape3D: %d" % _shapes)
	print("StaticBody3D: %d" % _static_bodies)
	print("CPUParticles3D: %d" % _particles)
	print("AudioStreamPlayer3D: %d" % _audio3d)
	print("Label3D: %d" % _labels3d)
	print("largest child list on one node: %d" % _max_children)
	print("static memory delta: %.2f MiB" % (
		float(memory_after - memory_before) / (1024.0 * 1024.0)
	))
	var branches: Array[Dictionary] = []
	for child in town.get_children():
		var counts := _sum_branch(child)
		counts["name"] = child.name
		branches.append(counts)
	branches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["meshes"]) > int(b["meshes"])
	)
	print("heaviest branches by MeshInstance3D:")
	for i in mini(5, branches.size()):
		var branch: Dictionary = branches[i]
		print(
			"  %s: %d meshes, %d lights, %d nodes" % [
				branch["name"], branch["meshes"], branch["lights"], branch["nodes"]
			]
		)
	print("soft budget (active nodes per region): 5000 — measure with F3 in play")
	print("PERF_BASELINE_OK")

	town.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)


func _sum_branch(node: Node) -> Dictionary:
	var result := {"meshes": 0, "lights": 0, "nodes": 0}
	_accumulate(node, result)
	return result


func _accumulate(node: Node, result: Dictionary) -> void:
	result["nodes"] = int(result["nodes"]) + 1
	if node is MeshInstance3D:
		result["meshes"] = int(result["meshes"]) + 1
	if node is Light3D:
		result["lights"] = int(result["lights"]) + 1
	for child in node.get_children():
		_accumulate(child, result)


func _count_tree(node: Node) -> void:
	_total += 1
	_max_children = maxi(_max_children, node.get_child_count())
	if node is Node3D:
		_node3d += 1
	if node is MeshInstance3D:
		_mesh += 1
	if node is MultiMeshInstance3D:
		_multi_mesh += 1
		var batch := (node as MultiMeshInstance3D).multimesh
		if batch != null:
			_instances += batch.instance_count
	if node is Light3D:
		_lights += 1
		if (node as Light3D).shadow_enabled:
			_shadow_lights += 1
	if node is CollisionShape3D:
		_shapes += 1
	if node is StaticBody3D:
		_static_bodies += 1
	if node is CPUParticles3D:
		_particles += 1
	if node is AudioStreamPlayer3D:
		_audio3d += 1
	if node is Label3D:
		_labels3d += 1
	for child in node.get_children():
		_count_tree(child)
