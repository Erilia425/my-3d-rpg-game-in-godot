extends Node
## Focused check for alchemy recipes, town sources, ingredient gating, and potion effects.
## Run with: godot --headless --path . tests/potion_crafting_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	var room := (load("res://scenes/test_room.tscn") as PackedScene).instantiate()
	add_child(room)
	await get_tree().process_frame
	await get_tree().process_frame
	var player := room.get_node_or_null("Player") as PlayerController
	_check(player != null, "test room has its player")
	if player == null:
		_finish()
		return
	_check_town_sources()

	var inventory := player.get_inventory_component()
	var station := (load("res://features/crafting/crafting_station.tscn") as PackedScene).instantiate()
	add_child(station)
	station.interact(player)
	await get_tree().process_frame

	var health_recipe := RecipeDatabase.get_recipe(&"recipe.health_potion")
	_check(health_recipe != null, "health potion recipe is registered")
	_check(not station.call("_has_ingredients", health_recipe), "health recipe requires its ingredients")
	_check(_button_disabled(station, "Health Potion"), "health recipe button is disabled when short on ingredients")
	_add(inventory, &"item.healing_herb", 2)
	_add(inventory, &"item.redcap_mushroom", 1)
	_add(inventory, &"item.clean_water", 1)
	station.call("_refresh")
	_check(not _button_disabled(station, "Health Potion"), "health recipe enables when supplied")
	station.call("_craft", health_recipe)
	_check(inventory.get_amount(&"item.health_potion") == 1, "crafting grants the existing health potion")
	_check(inventory.get_amount(&"item.healing_herb") == 0, "health recipe consumes herbs")
	_check(inventory.get_amount(&"item.redcap_mushroom") == 0, "health recipe consumes redcap")
	_check(inventory.get_amount(&"item.clean_water") == 0, "health recipe consumes water")

	var recipes := [
		[&"recipe.greater_health_potion", [[&"item.redcap_mushroom", 2], [&"item.healing_herb", 2], [&"item.honey", 1], [&"item.clean_water", 1]]],
		[&"recipe.stamina_potion", [[&"item.wild_mint", 2], [&"item.gingerroot", 1], [&"item.clean_water", 1]]],
		[&"recipe.greater_stamina_potion", [[&"item.gingerroot", 2], [&"item.wild_mint", 2], [&"item.honey", 1], [&"item.clean_water", 1]]],
	]
	for entry in recipes:
		var recipe_id: StringName = entry[0]
		var recipe := RecipeDatabase.get_recipe(recipe_id)
		_check(recipe != null, "%s is registered" % recipe_id)
		if recipe == null:
			continue
		for ingredient in entry[1]:
			_add(inventory, StringName(ingredient[0]), int(ingredient[1]))
		_check(bool(station.call("_has_ingredients", recipe)), "%s has all ingredients" % recipe_id)
		station.call("_craft", recipe)
		_check(inventory.get_amount(recipe.output_id) >= 1, "%s crafts its output" % recipe_id)
		for i in recipe.ingredient_ids.size():
			_check(
				inventory.get_amount(recipe.ingredient_ids[i]) == 0,
				"%s consumes %s" % [recipe_id, recipe.ingredient_ids[i]]
			)

	var stats := player.get_stats_component()
	var health := player.get_node("HealthComponent") as HealthComponent
	var damaged_health := maxf(health.get_max_health() - 80.0, 0.0)
	health.set_health(damaged_health)
	stats.set_stamina(50.0)
	_check(player.use_item(&"item.greater_health_potion"), "greater health potion can be used")
	_check(
		is_equal_approx(health.get_health(), minf(damaged_health + 70.0, health.get_max_health())),
		"greater health potion restores health"
	)
	_check(is_equal_approx(stats.get_stamina(), 50.0), "health potion does not restore stamina")
	var health_before := health.get_health()
	_check(player.use_item(&"item.stamina_potion"), "stamina potion can be used")
	_check(is_equal_approx(stats.get_stamina(), 90.0), "stamina potion restores stamina")
	_check(is_equal_approx(health.get_health(), health_before), "stamina potion does not restore health")
	_check(player.use_item(&"item.greater_stamina_potion"), "greater stamina potion can be used")
	_check(is_equal_approx(stats.get_stamina(), stats.get_max_stamina()), "greater stamina potion fills remaining stamina")

	station.close_station()
	room.queue_free()
	_finish()


func _check_town_sources() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	_check(packed != null, "town scene loads for ingredient-source checks")
	if packed == null:
		return
	var town := packed.instantiate()
	var expected := [
		["HealingHerbPatch", &"item.healing_herb", 4],
		["RedcapMushroomCluster", &"item.redcap_mushroom", 3],
		["CleanWaterFlask", &"item.clean_water", 4],
		["WildMintPatch", &"item.wild_mint", 4],
		["GingerrootPatch", &"item.gingerroot", 3],
	]
	for entry in expected:
		var pickup := town.get_node_or_null("Forage/" + entry[0]) as StaticBody3D
		_check(pickup != null, "%s is placed in town" % entry[0])
		if pickup == null:
			continue
		_check(pickup.get("item_id") == entry[1], "%s yields the right ingredient" % entry[0])
		_check(int(pickup.get("amount")) >= int(entry[2]), "%s has the planned recipe supply" % entry[0])
		_check(not StringName(pickup.get("save_id")).is_empty(), "%s persists after collection" % entry[0])
		_check(pickup.get("sprite_texture") != null, "%s has visible forage art" % entry[0])
	town.free()


func _add(inventory: InventoryComponent, id: StringName, amount: int) -> void:
	var item := ItemDatabase.get_item(id)
	_check(item != null, "%s item definition loads" % id)
	if item != null:
		_check(inventory.add_item(item, amount) == amount, "%s ingredients fit in inventory" % id)


func _button_disabled(station: Node, recipe_name: String) -> bool:
	var list := station.get("_list") as VBoxContainer
	if list == null:
		return true
	for row in list.get_children():
		if row is HBoxContainer and row.get_child_count() >= 2:
			var label := row.get_child(0) as Label
			var button := row.get_child(1) as Button
			if label != null and button != null and label.text.begins_with(recipe_name + "  "):
				return button.disabled
	return true


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("POTION_CRAFTING_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("POTION_CRAFTING_SMOKE_FAILED: %s" % "; ".join(_failures))
		get_tree().quit(1)
