extends Node
## Additive original Gun uses shipped ranged combat; no lore/reward is claimed.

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
	var gun := ItemDatabase.get_item(&"item.gun")
	_check(gun != null, "Gun registered in ItemDatabase")
	if gun == null:
		_finish()
		return

	_check(gun.id == &"item.gun", "stable Gun id")
	_check(gun.display_name == "Webley Mk IV Revolver", "Gun name")
	_check(gun.kind == ItemData.Kind.WEAPON, "Gun is a weapon")
	_check(gun.equip_slot == ItemData.EquipSlot.MAIN_HAND, "Gun is held in the main hand")
	_check(gun.ranged_damage > 0.0, "Gun has damage")
	_check(gun.ranged_range > 0.0, "Gun has range")
	_check(gun.projectile_speed > 0.0, "Gun has projectile speed")
	_check(gun.ammo_item == &"item.gun_ammo", "Gun uses Revolver Ammunition")
	_check(ItemDatabase.get_item(&"item.gun_ammo") != null, "Gun ammunition registered")
	_check(!gun.memory_shot, "Gun does not require memory reveal")

	var player_packed := load("res://features/player/player.tscn") as PackedScene
	var player: PlayerController = null
	if player_packed != null:
		player = player_packed.instantiate() as PlayerController
	_check(player != null, "player scene")
	if player == null:
		_finish()
		return
	add_child(player)
	await get_tree().process_frame

	_check(player.add_item(gun, 1) == 1, "Gun enters inventory")
	_check(player.get_equipment_component().equip(&"item.gun"), "Gun can equip")
	var equipped := player.get_equipment_component().get_active_ranged()
	_check(equipped != null and equipped.id == &"item.gun", "A main-hand gun is an active ranged weapon")
	_check(player.try_unequip(&"item.gun"), "The gun can be unequipped again")
	_check(player.try_equip(&"item.gun"), "The gun can be re-equipped for the firing checks")

	var ranged = player.find_child("PlayerRanged", true, false)
	_check(ranged != null, "PlayerRanged exists")
	if ranged != null:
		if get_tree().current_scene == null:
			get_tree().current_scene = self
		var scene_before := get_tree().current_scene
		var shots_before_scene := 0
		for node in scene_before.find_children("*", "Projectile", true, false):
			shots_before_scene += 1
		# No ammunition: safely refuses, no projectile, no cooldown reliance.
		var refused := bool(ranged.call("try_fire"))
		_check(refused, "Gun no-ammo attempt safely handled")
		var shots_without_ammo := 0
		for node in scene_before.find_children("*", "Projectile", true, false):
			shots_without_ammo += 1
		_check(shots_without_ammo == shots_before_scene, "Gun cannot fire without Revolver Ammunition")
		_check(player.add_item(ItemDatabase.get_item(&"item.gun_ammo"), 1) == 1, "Revolver Ammunition enters inventory")
		var handled := bool(ranged.call("try_fire"))
		_check(handled, "Gun shot accepted by PlayerRanged")
		var shots_after := 0
		for node in scene_before.find_children("*", "Projectile", true, false):
			shots_after += 1
		_check(shots_after == shots_before_scene + 1, "Gun launches one shipped Projectile")
		for node in scene_before.find_children("*", "Projectile", true, false):
			node.queue_free()
		await get_tree().process_frame

	# Original testing-room pickup makes the additive Gun obtainable in play.
	var test_room_packed := load("res://scenes/test_room.tscn") as PackedScene
	if test_room_packed != null:
		var test_room := test_room_packed.instantiate()
		add_child(test_room)
		await get_tree().process_frame
		var pickup = test_room.get_node_or_null("GunPickup")
		_check(pickup != null, "GunPickup placed in testing room")
		_check(pickup != null and pickup.get("item_id") == &"item.gun", "GunPickup grants item.gun")
		_check(pickup != null and pickup.get("save_id") == &"pickup.test_room.gun", "GunPickup stable save id")
		test_room.free()

	# The starting room is Rowan's house, so the revolver must be reachable there
	# and not only in the old test room behind it.
	var house_text := FileAccess.get_file_as_string(
		"res://features/world/interiors/rooms/rowans_house.tscn"
	)
	_check(house_text.contains("HomeRevolver"), "Revolver is placed in the starting house")
	_check(house_text.contains("HomeRevolverAmmo"), "Revolver ammunition is beside it")
	_check(house_text.contains("HomeMusic"), "Rowan's house has its own music bed")

	_finish()


func _finish() -> void:
	print("GUNS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GUNS_SMOKE_OK" if _failures == 0 else "GUNS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
