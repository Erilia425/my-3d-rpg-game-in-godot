class_name SmithyUpgrade
extends StaticBody3D
## A tempering bench in the forge. Instead of a new weapon every tier, the smith
## raises the quality of the gear the player already owns.
##
## The upgrade is a **world level**, not per-item state: `upgrade.weapon` and
## `upgrade.armor` are `WorldState` counters (0-3). Every melee weapon gains +2
## damage per weapon level and every outfit gains +1 armour per armour level.
## That is deliberate: item definitions stay data-only and no save migration is
## needed for "this sword is +2".
##
## E tempers weapons; right-click reinforces armour (the established second
## verb). Both cost 2 Iron Ore and coins that rise with the level.

const ORE := &"item.iron_ore"
const ORE_COST := 2
const MAX_LEVEL := 3

var _label: Label3D
var _player: PlayerController


func _ready() -> void:
	add_to_group(&"interactable")
	collision_layer = 17
	collision_mask = 0
	_build()


func _build() -> void:
	var timber := _material(Color(0.4, 0.28, 0.18, 1), 0.9)
	var iron := _material(Color(0.36, 0.38, 0.4, 1), 0.5)
	var ember := _material(Color(1.0, 0.66, 0.3, 1), 0.6)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.55, 0.2, 1)
	ember.emission_energy_multiplier = 1.2

	var stump := MeshInstance3D.new()
	stump.name = "Stump"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.34
	cylinder.bottom_radius = 0.4
	cylinder.height = 0.5
	stump.mesh = cylinder
	stump.material_override = timber
	stump.position = Vector3(0, 0.25, 0)
	add_child(stump)

	var anvil := MeshInstance3D.new()
	anvil.name = "Anvil"
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 0.24, 0.9)
	anvil.mesh = box
	anvil.material_override = iron
	anvil.position = Vector3(0, 0.6, 0)
	add_child(anvil)

	var coals := MeshInstance3D.new()
	coals.name = "Embers"
	var ember_box := BoxMesh.new()
	ember_box.size = Vector3(0.22, 0.05, 0.4)
	coals.mesh = ember_box
	coals.material_override = ember
	coals.position = Vector3(0, 0.74, 0.3)
	add_child(coals)

	var light := OmniLight3D.new()
	light.name = "ForgeGlow"
	light.position = Vector3(0, 0.9, 0.2)
	light.light_color = Color(1.0, 0.62, 0.3, 1)
	light.light_energy = 0.7
	light.omni_range = 2.6
	light.shadow_enabled = false
	add_child(light)

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.7
	shape.shape = sphere
	shape.position = Vector3(0, 0.5, 0)
	add_child(shape)

	_label = Label3D.new()
	_label.name = "SmithyLabel"
	_label.position = Vector3(0, 1.35, 0)
	_label.font_size = 26
	_label.pixel_size = 0.0032
	_label.outline_size = 10
	_label.modulate = Color(1.0, 0.86, 0.6, 1)
	_label.outline_modulate = Color(0.05, 0.04, 0.03, 1)
	add_child(_label)
	_refresh_label()


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _refresh_label() -> void:
	if _label == null:
		return
	_label.text = "Temper weapons  ·  Reinforce armour"


func _price(level: int) -> int:
	return 20 * (level + 1)


func _equipment_of() -> EquipmentComponent:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as PlayerController
	if _player == null:
		return null
	return _player.get_equipment_component()


func _equipped_weapon() -> ItemData:
	var equipment := _equipment_of()
	return null if equipment == null else equipment.get_weapon()


func _equipped_armor() -> ItemData:
	var equipment := _equipment_of()
	return null if equipment == null else equipment.get_body_armor()


## Upgrades belong to the item type. Two iron swords share a level, but a spear
## is not improved by tempering a sword.
func _key(item: ItemData) -> StringName:
	return StringName("upgrade.%s" % item.id)


func _level(item: ItemData, slot: int) -> int:
	var legacy := WorldState.get_counter(_key(item))
	var equipment := _equipment_of()
	var instance := 0 if equipment == null else equipment.get_equipped_level(slot)
	return legacy + instance


func _instance_level(slot: int) -> int:
	var equipment := _equipment_of()
	return 0 if equipment == null else equipment.get_equipped_level(slot)


func get_interaction_text() -> String:
	var item := _equipped_weapon()
	if item == null:
		return "Equip a weapon to temper it"
	var level := _level(item, ItemData.EquipSlot.MAIN_HAND)
	if level >= MAX_LEVEL:
		return "%s is tempered as far as it will go" % item.display_name
	return "Temper %s (%d/%d, %d ore, %d coins)" % [
		item.display_name, level, MAX_LEVEL, ORE_COST, _price(level)
	]


func get_secondary_interaction_text() -> String:
	var item := _equipped_armor()
	if item == null:
		return "Wear an outfit to reinforce it"
	var level := _level(item, ItemData.EquipSlot.BODY)
	if level >= MAX_LEVEL:
		return "%s is reinforced as far as it will go" % item.display_name
	return "Reinforce %s (%d/%d, %d ore, %d coins)" % [
		item.display_name, level, MAX_LEVEL, ORE_COST, _price(level)
	]


func interact(interactor: Node) -> void:
	_upgrade(_equipped_weapon(), ItemData.EquipSlot.MAIN_HAND, "tempered", interactor)


func secondary_interact(interactor: Node) -> bool:
	_upgrade(_equipped_armor(), ItemData.EquipSlot.BODY, "reinforced", interactor)
	return true


func _upgrade(item: ItemData, slot: int, word: String, interactor: Node) -> void:
	if item == null:
		Events.notification_requested.emit("Equip the piece you want improved.")
		return

	var level := _level(item, slot)
	if level >= MAX_LEVEL:
		Events.notification_requested.emit(
			"%s is already %s to the limit." % [item.display_name, word]
		)
		return

	var inventory := _inventory_of(interactor)
	if inventory == null or inventory.get_amount(ORE) < ORE_COST:
		Events.notification_requested.emit("You need %d Iron Ore." % ORE_COST)
		return

	var price := _price(level)
	if not Progression.spend_coins(price):
		Events.notification_requested.emit("You cannot pay %d coins." % price)
		return

	inventory.remove_item(ORE, ORE_COST)
	var equipment := _equipment_of()
	if equipment != null and equipment.get_equipped_uid(slot) > 0:
		# A real instance: the level travels with this one piece.
		equipment.set_equipped_level(slot, _instance_level(slot) + 1)
	else:
		# Legacy stack with no UID: keep the old per-type quality working.
		WorldState.set_counter(_key(item), WorldState.get_counter(_key(item)) + 1)
	_refresh_label()
	Events.town_state_changed.emit()
	Events.notification_requested.emit(
		"%s %s to %d/%d" % [item.display_name, word, level + 1, MAX_LEVEL]
	)


func _inventory_of(interactor: Node) -> InventoryComponent:
	if interactor == null or not is_instance_valid(interactor):
		return null
	if interactor.has_method("get_inventory_component"):
		return interactor.call("get_inventory_component") as InventoryComponent
	return interactor.get_node_or_null("InventoryComponent") as InventoryComponent
