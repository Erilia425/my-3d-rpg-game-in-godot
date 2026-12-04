class_name MemoryReveal
extends RefCounted
## A small pulse that shows hidden memories near where a Memory Bow arrow lands.
##
## It never reads a memory: it only makes the hidden thing visible for a while.
## The matching lantern is still required to open it, and a player who already
## has Thread Sight or Root Listening keeps it visible normally.

const GROUPS: Array[StringName] = [&"thread_memory", &"root_memory"]


static func pulse(at: Vector3, radius: float, seconds: float = 20.0) -> int:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 0

	var revealed := 0
	for group in GROUPS:
		for node in tree.get_nodes_in_group(group):
			var spatial := node as Node3D
			if spatial == null:
				continue
			if spatial.global_position.distance_to(at) > radius:
				continue
			if not node.has_method(&"force_reveal"):
				continue
			node.call(&"force_reveal", seconds)
			revealed += 1
	return revealed


## The passive half of Hollow knowledge. Called every couple of seconds by the
## player: being near silk and memory-bearing things is the practice for Thread
## Sense and Memory Awareness, and once learned they reveal those things for a
## short while. This never opens a cache — the right lantern is still needed.
static func sense(at: Vector3, radius: float = 12.0) -> int:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 0

	var revealed := 0
	for node in tree.get_nodes_in_group(&"thread_memory"):
		var spatial := node as Node3D
		if spatial == null or spatial.global_position.distance_to(at) > radius:
			continue
		Progression.record_practice(Progression.PRACTICE_SILK)
		if (
			Progression.has_skill(Progression.SKILL_THREAD_SENSE)
			and node.has_method(&"force_reveal")
		):
			node.call(&"force_reveal", 8.0)
			revealed += 1

	for node in tree.get_nodes_in_group(&"root_memory"):
		var spatial := node as Node3D
		if spatial == null or spatial.global_position.distance_to(at) > radius:
			continue
		Progression.record_practice(Progression.PRACTICE_MEMORY)
		if (
			Progression.has_skill(Progression.SKILL_MEMORY_AWARENESS)
			and node.has_method(&"force_reveal")
		):
			node.call(&"force_reveal", 8.0)
			revealed += 1
	return revealed
