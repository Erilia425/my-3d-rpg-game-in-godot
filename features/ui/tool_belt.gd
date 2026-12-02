class_name ToolBelt
extends HBoxContainer
## Four HUD slots showing what the player is carrying in hand: the weapon, the
## gathering tool, the body armour, and the first usable consumable in the bag.
##
## The inventory and vitals were text-only, which made "do I still have my axe?"
## a memory test. This is a display component: it reads
## `EquipmentComponent` and never equips anything. Slots are built in code so
## the scene stays one node and the three looks cannot drift apart.

## Order matches `_slots`: weapon, tool, armour.
const SLOT_TITLES: Array[String] = ["Weapon", "Tool", "Armour", "Quick"]
## Stable text keys. SLOT_TITLES stays literal because it also names nodes.
const SLOT_KEYS: Array[StringName] = [
	&"slot.weapon", &"slot.tool", &"slot.armour", &"slot.quick",
]

var _slots: Array[PanelContainer] = []
var _icons: Array[TextureRect] = []
var _captions: Array[Label] = []
var _equipment: EquipmentComponent
var _inventory: InventoryComponent
var _set_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	_build_slots()
	_bind()


func _bind() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("get_equipment_component"):
		# The HUD can be readied before the player joins the group; try once
		# more after the scene has finished entering the tree.
		call_deferred("_bind")
		return

	_equipment = player.call("get_equipment_component") as EquipmentComponent
	if player.has_method("get_inventory_component"):
		_inventory = player.call("get_inventory_component") as InventoryComponent
	if _equipment == null:
		return

	_equipment.equipment_changed.connect(_refresh)
	if _inventory != null:
		_inventory.inventory_changed.connect(_refresh)
	_refresh()


func _build_slots() -> void:
	for i in SLOT_TITLES.size():
		var panel := PanelContainer.new()
		panel.name = "%sSlot" % SLOT_TITLES[i]
		panel.custom_minimum_size = Vector2(64.0, 64.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _slot_style())
		add_child(panel)
		_slots.append(panel)

		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(40.0, 40.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
		_icons.append(icon)

		var caption := Label.new()
		caption.name = "Caption"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 10)
		caption.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68, 1))
		caption.text = LocaleText.get_text(SLOT_KEYS[i])
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(caption)
		_captions.append(caption)

	# A compact set indicator sits beside the three slots: "Marrow 2/4".
	_set_label = Label.new()
	_set_label.name = "SetLabel"
	_set_label.custom_minimum_size = Vector2(104.0, 0.0)
	_set_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_set_label.add_theme_font_size_override("font_size", 12)
	_set_label.add_theme_color_override("font_color", Color(0.86, 0.78, 0.55, 1))
	_set_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_label.visible = false
	add_child(_set_label)


## Refreshes all three slots from the equipment component. Called on `_ready`
## and on every `equipment_changed`, never per frame.
func _refresh() -> void:
	if _equipment == null:
		return
	_set_slot(
		0,
		_equipment.get_weapon(),
		LocaleText.get_text(&"slot.unarmed")
	)
	_set_slot(
		1,
		_equipment.get_equipped(ItemData.EquipSlot.TOOL),
		LocaleText.get_text(&"slot.none")
	)
	_set_slot(
		2,
		_equipment.get_body_armor(),
		LocaleText.get_text(&"slot.none")
	)
	var quick: ItemData = null
	if _inventory != null:
		for stack in _inventory.get_slots():
			var data := stack["data"] as ItemData
			if data != null and data.is_consumable():
				quick = data
				break
	_set_slot(3, quick, LocaleText.get_text(&"slot.empty"))
	_refresh_set_indicator()


## Shows the active set and its tier beside the slots, plus each slot's tooltip.
## A four-piece proc is named under the count, so the player can see the set is
## doing something beyond raw stats.
func _refresh_set_indicator() -> void:
	if _set_label == null:
		return
	var set_id := _equipment.get_active_set()
	if set_id.is_empty():
		_set_label.visible = false
		_set_label.text = ""
		return

	var count := _equipment.get_set_piece_count(set_id)
	_set_label.visible = true
	_set_label.text = "%s %s" % [
		SetBonuses.name_of(set_id), SetBonuses.progress_text(set_id, count)
	]
	if count >= 4:
		_set_label.text += "\n" + SetBonuses.proc_name(set_id)
	_set_label.tooltip_text = SetBonuses.describe(set_id, count)

	var line := SetBonuses.describe(set_id, count)
	for slot in _slots:
		if not slot.tooltip_text.is_empty():
			slot.tooltip_text += "\n" + line


func _set_slot(index: int, data: ItemData, empty_caption: String) -> void:
	if index < 0 or index >= _slots.size():
		return

	var icon := _icons[index]
	var caption := _captions[index]
	var filled := data != null

	icon.texture = data.icon if filled else null
	icon.modulate = Color(1, 1, 1, 1) if filled else Color(1, 1, 1, 0.0)
	caption.text = "%d · %s" % [index + 1, data.display_name if filled else empty_caption]
	if filled and index == 3 and _inventory != null:
		caption.text += " x%d" % _inventory.get_amount(data.id)
	caption.add_theme_color_override(
		"font_color",
		Color(0.86, 0.82, 0.7, 1) if filled else Color(0.62, 0.63, 0.6, 1)
	)
	_slots[index].tooltip_text = (
		"%s: %s" % [LocaleText.get_text(SLOT_KEYS[index]), data.display_name] if filled
		else "%s: %s" % [LocaleText.get_text(SLOT_KEYS[index]), empty_caption]
	)


func _slot_style() -> StyleBoxFlat:
	var made := StyleBoxFlat.new()
	made.bg_color = Color(0.04, 0.045, 0.05, 0.82)
	made.border_color = Color(0.42, 0.36, 0.24, 0.85)
	made.set_border_width_all(1)
	made.set_corner_radius_all(5)
	made.content_margin_left = 4.0
	made.content_margin_right = 4.0
	made.content_margin_top = 4.0
	made.content_margin_bottom = 2.0
	return made
