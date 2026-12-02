extends Node
## Focused check for the two bee-boss craft materials, their recipes and
## Thatch teaching them. Run with F6 or headless.

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	WorldState.reset()

	for id in [&"item.crownwax_heart", &"item.hollowglass_stinger",
			&"item.crownwax_plate", &"item.hollowglass_spear"]:
		var data := ItemDatabase.get_item(id)
		_check(data != null, "item exists: %s" % id)
		if data != null:
			_check(data.icon != null, "icon exists: %s" % id)

	for id in [&"recipe.crownwax_plate", &"recipe.hollowglass_spear"]:
		var recipe := RecipeDatabase.get_recipe(id)
		_check(recipe != null, "recipe exists: %s" % id)
		if recipe != null:
			_check(
				recipe.required_fact == &"fact.thatch_bee_craft",
				"recipe is taught by Thatch: %s" % id
			)

	var npc_scene := load("res://features/npc/quest_npc.tscn") as PackedScene
	_check(npc_scene != null, "the NPC scene loads")
	if npc_scene != null:
		var npc := npc_scene.instantiate() as Node3D
		npc.set_script(load("res://features/npc/magic_teacher.gd") as Script)
		add_child(npc)
		npc.set("curriculum", &"thatch")
		npc.set("npc_name", "Thatch")
		await get_tree().process_frame
		npc.call("interact", null)
		_check(
			WorldState.get_fact(&"fact.thatch_bee_craft", false),
			"talking to Thatch teaches the bee recipes"
		)

	if _failures.is_empty():
		print("BEE_CRAFT_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("BEE_CRAFT_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
