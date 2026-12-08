extends Node
## Original additive Gun upgrades, purchase costs, pose, zoom, capacity,
## range/stabilization/crosshair hooks, persistence, and main-square station.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	Progression.reset()
	WorldState.reset()
	QuestLog.reset()

	_check(GunUpgrades.UPGRADES.size() == 5, "five Gun upgrades")
	for upgrade in [GunUpgrades.SCOPE, GunUpgrades.CROSSHAIR, GunUpgrades.RANGE, GunUpgrades.STABILIZATION, GunUpgrades.AMMO_SPACES]:
		_check(GunUpgrades.price(upgrade) > 0, "%s has price" % upgrade)
		_check(not GunUpgrades.has_upgrade(upgrade), "%s initially locked" % upgrade)

	Progression.add_coins(200)
	_check(not GunUpgrades.purchase(&"unknown_gun_upgrade"), "unknown upgrade refused")

	_check(GunUpgrades.purchase(GunUpgrades.SCOPE), "scope purchased")
	_check(GunUpgrades.has_upgrade(GunUpgrades.SCOPE), "scope active")
	_check(Progression.get_coins() == 200 - GunUpgrades.price(GunUpgrades.SCOPE), "scope price spent")
	var coins_after_scope := Progression.get_coins()
	_check(not GunUpgrades.purchase(GunUpgrades.SCOPE), "scope no double purchase")
	_check(Progression.get_coins() == coins_after_scope, "no double coins")

	for upgrade in [GunUpgrades.CROSSHAIR, GunUpgrades.RANGE, GunUpgrades.STABILIZATION, GunUpgrades.AMMO_SPACES]:
		_check(GunUpgrades.purchase(upgrade), "%s purchased" % upgrade)
	_check(GunUpgrades.extra_ammo_spaces() == 4, "ammo spaces +4")

	var saved_world := WorldState.save_data()
	WorldState.reset()
	WorldState.load_data(saved_world)
	_check(GunUpgrades.has_upgrade(GunUpgrades.SCOPE), "scope saved")
	_check(GunUpgrades.has_upgrade(GunUpgrades.RANGE), "range saved")
	_check(GunUpgrades.has_upgrade(GunUpgrades.CROSSHAIR), "crosshair saved")
	_check(GunUpgrades.has_upgrade(GunUpgrades.STABILIZATION), "stabilization saved")
	_check(GunUpgrades.has_upgrade(GunUpgrades.AMMO_SPACES), "ammo spaces saved")

	# Real player + ranged pose + shot range uses upgrades; capacity increases.
	var player_packed := load("res://features/player/player.tscn") as PackedScene
	var player := player_packed.instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame
	var inventory = player.get_node("InventoryComponent") as InventoryComponent
	inventory.capacity = 24
	player._base_inventory_capacity = 24
	player.apply_progression()
	var expected_capacity := 24 + 6 * Progression.get_upgrade_level(Progression.UPGRADE_BACKPACK) + GunUpgrades.extra_ammo_spaces()
	_check(inventory.capacity == expected_capacity, "capacity includes +4 ammo spaces")

	var ranged = player.find_child("PlayerRanged", true, false)
	_check(ranged != null, "PlayerRanged")
	if ranged != null:
		_check(player.add_item(ItemDatabase.get_item(&"item.gun"), 1) == 1, "Gun for zoom test")
		_check(player.get_equipment_component().equip(&"item.gun"), "Gun equipped for zoom test")
		var steps: Array[float] = ranged._active_zoom_steps()
		_check(steps.size() == 3, "scope adds zoom levels")
		_check(steps[1] < 40.0 and steps[2] < steps[1], "scope zoom tightens")
		ranged._aim_camera = Camera3D.new()
		add_child(ranged._aim_camera)
		ranged._build_pose(&"gun")
		var pose: Node3D = ranged._pose
		_check(pose != null, "Gun pose built")
		if pose != null:
			_check(pose.find_child("RevolverBarrel", true, false) != null, "revolver barrel")
			_check(pose.find_child("RevolverGrip", true, false) != null, "revolver grip")
			_check(pose.find_child("RevolverCylinder", true, false) != null, "revolver cylinder")
			_check(pose.find_child("RevolverTrigger", true, false) != null, "revolver trigger")
			_check(pose.find_child("ScopeBody", true, false) != null, "scope attachment")
			_check(pose.find_child("Limb", true, false) == null, "Gun pose not reused bow")

	# Fresh real player + `Gun` shot `lifetime` reflects RANGE upgrade.
	# We inspect source helper + test actual launch in `guns_smoke`; here test
	# `_active_zoom_steps`, capacity, stabilization hook are all upgrade-read.
	_check(GunUpgrades.RANGE_MULTIPLIER > 1.0, "range multiplier")
	_check(GunUpgrades.STABILIZATION_ASSIST > 0.0, "stabilization assist")

	# Real main-square station.
	var town_packed := load("res://scenes/town.tscn") as PackedScene
	var town := town_packed.instantiate()
	add_child(town)
	await get_tree().process_frame
	var station = town.get_node_or_null("GunUpgradeStation")
	_check(station != null, "GunUpgradeStation in main square")
	if station != null:
		_check(station.is_in_group(&"interactable"), "GunUpgradeStation interactable")
		_check(String(station.get_interaction_text()).contains("revolver"), "GunUpgradeStation prompt")
		var choices = station._choices()
		_check(choices.size() == 5, "GunUpgradeStation lists upgrades")
	town.free()

	print("GUN_UPGRADES_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GUN_UPGRADES_SMOKE_OK" if _failures == 0 else "GUN_UPGRADES_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
