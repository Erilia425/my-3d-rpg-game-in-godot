extends Node
## A LoreWell created from code must carry the same collision as the shipped
## scene, otherwise the interaction ray has nothing to hit.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _shapes(node: Node) -> int:
	return node.find_children("*", "CollisionShape3D", true, false).size()


func _ready() -> void:
	await get_tree().process_frame

	var well := LoreWell.new()
	well.name = "CodeWell"
	add_child(well)
	await get_tree().process_frame
	_check(_shapes(well) == 1, "a code-created well gets one collision shape")
	_check(well.collision_layer == 17, "a code-created well is on world + interactable")
	_check(well.is_in_group(&"interactable"), "a code-created well is interactable")
	_check(not well.get_interaction_text().is_empty(), "a code-created well offers a prompt")
	well.queue_free()

	var packed := load("res://features/interaction/lore_well.tscn") as PackedScene
	_check(packed != null, "the authored well scene loads")
	if packed != null:
		var authored := packed.instantiate() as LoreWell
		add_child(authored)
		await get_tree().process_frame
		_check(_shapes(authored) == 1, "the authored well keeps exactly one shape")
		_check(authored.collision_layer == 17, "the authored well keeps its layer")
		authored.queue_free()

	await get_tree().process_frame
	print("GLB_WELLS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GLB_WELLS_SMOKE_OK" if _failures == 0 else "GLB_WELLS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
