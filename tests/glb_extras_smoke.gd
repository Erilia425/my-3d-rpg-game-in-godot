extends Node
## Focused checks for shipped prop, well, Gothic-room, pie and ledger content.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _instantiate(path: String) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		_check(false, path + " loads")
		return null
	var node := packed.instantiate() as Node3D
	if node == null:
		_check(false, path + " is Node3D")
		return null
	add_child(node)
	return node


func _ready() -> void:
	await get_tree().process_frame

	var cart := _instantiate("res://features/interaction/cart_storage.tscn")
	if cart != null:
		_check(cart.find_child("GlbCart", true, false) != null, "Cart has its supplied GLB")
		var sprite := cart.get_node_or_null("Sprite") as Sprite3D
		_check(sprite == null or not sprite.visible, "Cart original 2D art is retained but hidden")
		cart.free()

	var merchant_cart := _instantiate("res://features/interaction/moving_merchant_cart.tscn")
	if merchant_cart != null:
		_check(merchant_cart.find_child("GlbCart", true, false) != null, "Merchant cart has its supplied GLB")
		var merchant_sprite := merchant_cart.find_child("Sprite", true, false) as Sprite3D
		_check(merchant_sprite == null or not merchant_sprite.visible, "Merchant cart original art is hidden")
		merchant_cart.free()

	var door := _instantiate("res://features/interaction/door.tscn")
	if door != null:
		_check(door.find_child("GlbDoor", true, false) != null, "Door has its supplied GLB")
		var mesh := door.get_node_or_null("Mesh") as MeshInstance3D
		_check(mesh == null or not mesh.visible, "Door primitive art is retained but hidden")
		door.free()

	var hollow_house := _instantiate("res://features/world/interiors/rooms/hollow_house.tscn")
	if hollow_house != null:
		_check(hollow_house.find_child("GlbDesk", true, false) != null, "Desk has its supplied GLB")
		_check(hollow_house.find_child("LedgerBook", true, false) != null, "Ledger book remains on the desk")
		hollow_house.free()

	var enchanted := _instantiate("res://features/world/interiors/rooms/gothic_enchanted.tscn")
	if enchanted != null:
		for name in ["GlbEnchTable", "GlbEnchChairA", "GlbEnchChairB", "GlbEnchStool"]:
			_check(enchanted.find_child(name, true, false) != null, "Gothic enchanted: " + name)
		enchanted.free()

	var medieval := _instantiate("res://features/world/interiors/rooms/gothic_medieval.tscn")
	if medieval != null:
		for name in ["GlbMedTableSquare", "GlbMedChairRound", "GlbMedBookshelf", "GlbMedFireplace", "GlbMedChestSmall", "GlbMedBedCream"]:
			_check(medieval.find_child(name, true, false) != null, "Gothic medieval: " + name)
		medieval.free()

	var rowan_house := _instantiate("res://features/world/interiors/rooms/rowans_house.tscn")
	if rowan_house != null:
		var pie := rowan_house.find_child("KitchenPie", true, false)
		_check(pie != null, "Pie is placed in Rowan's kitchen")
		if pie != null:
			_check(pie.get("item_id") == &"item.pie", "Pie uses the shipped pie item")
		rowan_house.free()

	var ledger_room := _instantiate("res://features/world/interiors/rooms/rowans_house.tscn")
	if ledger_room != null:
		var ledger := ledger_room.find_child("LedgerBook", true, false)
		_check(ledger != null, "Original 2D ledger book is in game")
		ledger_room.free()

	await get_tree().process_frame
	print("GLB_EXTRAS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GLB_EXTRAS_SMOKE_OK" if _failures == 0 else "GLB_EXTRAS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
