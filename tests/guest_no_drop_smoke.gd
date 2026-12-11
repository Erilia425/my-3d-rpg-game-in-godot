extends Node
## The Guest dissolves into smoke with no loot, as the lore says.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var player_packed := load("res://features/player/player.tscn") as PackedScene
	var player := player_packed.instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame
	var inventory := player.get_node("%InventoryComponent") as InventoryComponent
	_check(inventory != null, "player has an inventory")

	var packed := load("res://features/combat/guest.tscn") as PackedScene
	_check(packed != null, "Guest scene loads")
	if packed == null:
		_finish()
		return
	var guest := packed.instantiate() as Node3D
	add_child(guest)
	await get_tree().process_frame

	_check(not guest.has_method("_drop_loot"), "Guest has no loot routine")
	_check(not ("drop_items" in guest), "Guest has no drop list")
	var before_mushroom := 0
	var before_flower := 0
	if inventory != null:
		before_mushroom = inventory.get_amount(&"item.mushroom")
		before_flower = inventory.get_amount(&"item.flower")

	guest.call("_apply_dead", true)
	await get_tree().process_frame
	var puffs := 0
	for child in guest.get_children():
		if child is Sprite3D:
			puffs += 1
	_check(puffs > 0, "Guest dissolves into visible smoke")
	if inventory != null:
		_check(inventory.get_amount(&"item.mushroom") == before_mushroom, "no mushroom is granted")
		_check(inventory.get_amount(&"item.flower") == before_flower, "no flower is granted")
	_finish()


func _finish() -> void:
	print("GUEST_NO_DROP_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GUEST_NO_DROP_SMOKE_OK" if _failures == 0 else "GUEST_NO_DROP_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
