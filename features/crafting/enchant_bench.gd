class_name EnchantBench
extends StaticBody3D
## A dedicated enchanter's table: apply, replace or remove an enchantment on the
## equipped weapon or outfit.
##
## The enchantment itself lives on the item instance (see `Enchantments`), so
## this bench only moves scrolls between the bag and that instance. Removing
## costs coins and returns the scroll; replacing returns the old scroll when
## there is room, so an enchantment is never silently destroyed by a full bag.

const SCROLLS: Dictionary = {
	&"enchant.hearth": &"item.enchant_hearth",
	&"enchant.ward": &"item.enchant_ward",
	&"enchant.wind": &"item.enchant_wind",
}
const REMOVE_COST := 15
const APPLY_COST := 5
const OPEN_TEXT := "Use the charm table"
## Current prices. The peddler lowers these from her own dialogue based on trust;
## defaults match the plain table.
@export var apply_cost: int = APPLY_COST
@export var remove_cost: int = REMOVE_COST
## Shown when the peddler opens the table through conversation.
@export var welcome_text: String = "Charm a piece you are wearing."

var _player: PlayerController
var _open := false
var _layer: CanvasLayer
var _panel: PanelContainer
var _body: VBoxContainer
var _content: VBoxContainer
var _status: Label


func _ready() -> void:
	add_to_group(&"interactable")
	collision_layer = 17
	collision_mask = 0
	_build_visual()
	_build_ui()
	Events.game_state_changed.connect(_on_game_state_changed)


func get_interaction_text() -> String:
	return "" if _open else OPEN_TEXT


func interact(interactor: Node) -> void:
	if _open:
		return
	_player = interactor as PlayerController
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as PlayerController
	_open_panel()


# --- public operations (also used by tests) --------------------------------


## Applies (or replaces) an enchantment on the matching equipped slot.
func apply_enchant(enchant_id: StringName, interactor: Node = null) -> bool:
	var equipment := _equipment_of(interactor)
	var inventory := _inventory_of(interactor)
	if equipment == null or inventory == null:
		return false

	var scroll: StringName = SCROLLS.get(enchant_id, &"")
	if scroll.is_empty() or not inventory.has_item(scroll):
		_say("You have no scroll for that.")
		return false

	var slot := Enchantments.slot_for(enchant_id)
	if equipment.get_equipped(slot) == null:
		_say("Equip the piece that should carry it first.")
		return false

	var previous := equipment.get_equipped_enchant(slot)
	if Progression.get_coins() < apply_cost:
		_say("The charm costs %d coins, besides the scroll." % apply_cost)
		return false
	if not previous.is_empty():
		var old_scroll: StringName = SCROLLS.get(previous, &"")
		if not old_scroll.is_empty():
			var old_data := ItemDatabase.get_item(old_scroll)
			if old_data != null and inventory.add_item(old_data, 1) == 0:
				_say("Your bag is too full to keep the old scroll.")
				return false

	Progression.spend_coins(apply_cost)
	inventory.remove_item(scroll, 1)
	equipment.set_equipped_enchant(slot, enchant_id)
	_say("%s applied." % Enchantments.get_name(enchant_id))
	_refresh()
	return true


## Removes the enchantment from `slot`, returning its scroll and charging coins.
func remove_enchant(slot: int, interactor: Node = null) -> bool:
	var equipment := _equipment_of(interactor)
	var inventory := _inventory_of(interactor)
	if equipment == null or inventory == null:
		return false

	var current := equipment.get_equipped_enchant(slot)
	if current.is_empty():
		_say("There is nothing on that piece to remove.")
		return false

	var scroll: StringName = SCROLLS.get(current, &"")
	if Progression.get_coins() < remove_cost:
		_say("Removing a charm costs %d coins." % remove_cost)
		return false
	if not scroll.is_empty():
		var data := ItemDatabase.get_item(scroll)
		if data != null and inventory.add_item(data, 1) == 0:
			_say("Your bag is full; there is nowhere to put the scroll.")
			return false
	Progression.spend_coins(remove_cost)
	equipment.set_equipped_enchant(slot, &"")
	_say("The charm comes away cleanly.")
	_refresh()
	return true


# --- look ------------------------------------------------------------------


func _build_visual() -> void:
	var timber := _material(Color(0.4, 0.28, 0.18, 1), 0.9)
	var cloth := _material(Color(0.56, 0.3, 0.32, 1), 0.95)
	var brass := _material(Color(0.66, 0.5, 0.22, 1), 0.45)
	var glow := _material(Color(1.0, 0.78, 0.4, 1), 0.4)

	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.55, 0.45, 0.0), Vector3(0.1, 0.9, 0.1), timber)
	_box(Vector3(0.0, 0.92, 0.0), Vector3(1.35, 0.09, 0.7), timber)
	_box(Vector3(0.0, 0.98, 0.0), Vector3(1.2, 0.04, 0.6), cloth)
	for i in 3:
		var spool := _cylinder(Vector3(-0.3 + i * 0.3, 1.08, 0.0), 0.07, 0.12, cloth)
		spool.rotation.z = deg_to_rad(90.0)
	_box(Vector3(0.45, 1.12, 0.0), Vector3(0.24, 0.3, 0.24), glow)
	_box(Vector3(0.0, 1.05, -0.32), Vector3(0.7, 0.12, 0.05), brass)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.1, 0.8)
	shape.shape = box
	shape.position = Vector3(0, 0.55, 0)
	add_child(shape)


func _box(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
	return instance


func _cylinder(at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
	return instance


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


# --- panel -----------------------------------------------------------------


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "EnchantUI"
	_layer.layer = 3
	add_child(_layer)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(centre)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(460, 360)
	centre.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_panel.add_child(margin)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 7)
	margin.add_child(_body)

	var heading := Label.new()
	heading.text = "The Charm Table"
	heading.add_theme_font_size_override("font_size", 22)
	_body.add_child(heading)

	_body.add_child(HSeparator.new())

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.modulate = Color(0.86, 0.82, 0.7, 1)
	_body.add_child(_status)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 6)
	_body.add_child(_content)

	var close := Button.new()
	close.text = "Close (E)"
	close.pressed.connect(_close_panel)
	_body.add_child(close)

	_panel.visible = false
	_layer.visible = false


func _open_panel() -> void:
	_open = true
	_status.text = welcome_text
	_refresh()
	_panel.visible = true
	_layer.visible = true
	if _player != null:
		_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	UiPause.push(self)


func _close_panel() -> void:
	if not _open:
		return
	UiPause.pop()
	_open = false
	_panel.visible = false
	_layer.visible = false
	if _player != null:
		_player.set_ui_blocked(false)
	_player = null
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh() -> void:
	for child in _content.get_children():
		child.queue_free()

	var equipment := _equipment_of(null)
	var weapon_text := "Weapon: none"
	var armour_text := "Outfit: none"
	if equipment != null:
		var weapon := equipment.get_weapon()
		if weapon != null:
			var enchant := equipment.get_equipped_enchant(ItemData.EquipSlot.MAIN_HAND)
			weapon_text = "Weapon: %s  [%s]" % [
				weapon.display_name,
				"none" if enchant.is_empty() else Enchantments.get_name(enchant),
			]
		var armour := equipment.get_body_armor()
		if armour != null:
			var enchant := equipment.get_equipped_enchant(ItemData.EquipSlot.BODY)
			armour_text = "Outfit: %s  [%s]" % [
				armour.display_name,
				"none" if enchant.is_empty() else Enchantments.get_name(enchant),
			]

	var info := Label.new()
	info.text = weapon_text + "\n" + armour_text
	_content.add_child(info)

	var weapon_row := HBoxContainer.new()
	_content.add_child(weapon_row)
	var weapon_btn := Button.new()
	weapon_btn.text = "Remove weapon charm (%d coins)" % remove_cost
	weapon_btn.pressed.connect(_on_remove.bind(ItemData.EquipSlot.MAIN_HAND))
	weapon_row.add_child(weapon_btn)

	var armour_row := HBoxContainer.new()
	_content.add_child(armour_row)
	var armour_btn := Button.new()
	armour_btn.text = "Remove outfit charm (%d coins)" % remove_cost
	armour_btn.pressed.connect(_on_remove.bind(ItemData.EquipSlot.BODY))
	armour_row.add_child(armour_btn)

	for enchant_id in Enchantments.DEFS:
		var def := Enchantments.get_def(enchant_id)
		var row := HBoxContainer.new()
		_content.add_child(row)
		var label := Label.new()
		label.text = "%s: %s" % [def.get("name", ""), def.get("line", "")]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
		var button := Button.new()
		button.text = "Apply / Replace (%d coins)" % apply_cost
		button.pressed.connect(_on_apply.bind(enchant_id))
		row.add_child(button)


func _on_apply(enchant_id: StringName) -> void:
	apply_enchant(enchant_id, _player)


func _on_remove(slot: int) -> void:
	remove_enchant(slot, _player)


func _say(text: String) -> void:
	_status.text = text
	Events.notification_requested.emit(text)


func _equipment_of(interactor: Node) -> EquipmentComponent:
	var actor := interactor if interactor != null else _player
	if actor == null:
		actor = get_tree().get_first_node_in_group(&"player")
	if actor == null:
		return null
	if actor.has_method("get_equipment_component"):
		return actor.call("get_equipment_component") as EquipmentComponent
	return actor.get_node_or_null("EquipmentComponent") as EquipmentComponent


func _inventory_of(interactor: Node) -> InventoryComponent:
	var actor := interactor if interactor != null else _player
	if actor == null:
		actor = get_tree().get_first_node_in_group(&"player")
	if actor == null:
		return null
	if actor.has_method("get_inventory_component"):
		return actor.call("get_inventory_component") as InventoryComponent
	return actor.get_node_or_null("InventoryComponent") as InventoryComponent


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_cancel"):
		_close_panel()
		get_viewport().set_input_as_handled()


func _on_game_state_changed(_previous: int, current: int) -> void:
	if current != Game.State.PLAYING:
		_close_panel()
