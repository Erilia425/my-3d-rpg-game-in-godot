extends Control
## The full-screen shop used by the market machine: a category sidebar, a card
## grid of offers, and a side-by-side detail pane.
##
## The screen is presentation only. It asks its owner (`VendingMachine`) for the
## offers, stock and unlock state, and emits what the player chose. The machine
## keeps the coins, the inventory and the save data.

signal buy_requested(index: int)
signal sell_requested(gem: StringName, amount: int, coins: int)
signal unlock_requested()
signal close_requested()

var _machine: Node
var _player: Node
var _unlocked := false
var _active := "Supplies"
var _selected := -1
var _opened_frame := -1

var _coins_label: Label
var _sidebar: VBoxContainer
var _content: HBoxContainer
var _grid: GridContainer
var _detail: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false


func open(machine: Node, player: Node, unlocked: bool) -> void:
	_machine = machine
	_player = player
	_unlocked = unlocked
	_active = "Supplies"
	_selected = -1
	_opened_frame = Engine.get_process_frames()
	visible = true
	refresh()


func close() -> void:
	visible = false


func refresh() -> void:
	if _machine == null:
		return
	for child in _sidebar.get_children():
		child.queue_free()
	for child in _grid.get_children():
		child.queue_free()
	for child in _detail.get_children():
		child.queue_free()

	_coins_label.text = "Coins: %d" % Progression.get_coins()

	if not _unlocked:
		_build_locked()
		return

	var categories := _categories()
	if not categories.has(_active):
		_active = categories[0]
	for category in categories:
		var tab := Button.new()
		tab.text = category
		tab.disabled = category == _active
		tab.pressed.connect(_on_category.bind(category))
		_sidebar.add_child(tab)

	var heading := Label.new()
	heading.text = _active
	heading.add_theme_font_size_override("font_size", 16)
	_grid.add_child(heading)

	if _active == "Exchange":
		_build_exchange()
	else:
		_build_offers()


func _build_locked() -> void:
	var note := Label.new()
	note.text = "Selections: unlabelled.\n\nThe coin slot is the wrong shape for a coin."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_grid.add_child(note)

	var button := Button.new()
	button.text = "Try the odd coin"
	button.pressed.connect(func() -> void: unlock_requested.emit())
	_grid.add_child(button)


func _categories() -> PackedStringArray:
	var out := PackedStringArray()
	for offer in _machine.call("get_offers"):
		var category := String(offer.get("category", "Supplies"))
		if not out.has(category):
			out.append(category)
	out.append("Exchange")
	return out


func _build_offers() -> void:
	var offers: Array = _machine.call("get_offers")
	for index in offers.size():
		var offer: Dictionary = offers[index]
		if String(offer.get("category", "Supplies")) != _active:
			continue
		var data := ItemDatabase.get_item(offer["item"])
		if data == null:
			continue

		var left := int(_machine.call("get_remaining", index))
		var pay := StringName(offer["pay"])
		var price := int(offer["price"])
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 1)
		_grid.add_child(card)

		var icon := TextureRect.new()
		icon.texture = data.icon
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(icon)

		var button := Button.new()
		button.text = data.display_name
		button.tooltip_text = data.description
		button.pressed.connect(_select.bind(index))
		card.add_child(button)

		var label := Label.new()
		label.text = "%d %s  ·  left %d" % [price, _name_of(pay), left]
		label.modulate = Color(0.82, 0.8, 0.72, 1)
		card.add_child(label)


func _build_exchange() -> void:
	for gem in VendingMachine.EXCHANGE:
		var data := ItemDatabase.get_item(gem)
		if data == null:
			continue
		var held := _held(gem)
		var coin_value := int(VendingMachine.EXCHANGE[gem])
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 2)
		_grid.add_child(card)

		var label := Label.new()
		label.text = "%s  ·  you have %d  ·  %d coins each" % [
			data.display_name, held, coin_value
		]
		card.add_child(label)

		var row := HBoxContainer.new()
		card.add_child(row)
		for amount in [1, 5, held]:
			if amount <= 0:
				continue
			var button := Button.new()
			button.text = "All" if amount == held and amount > 5 else "Sell %d" % amount
			button.disabled = held < amount
			button.pressed.connect(_on_sell_pressed.bind(gem, amount, coin_value))
			row.add_child(button)


func _on_sell_pressed(gem: StringName, amount: int, coins: int) -> void:
	sell_requested.emit(gem, amount, coins)


func _select(index: int) -> void:
	_selected = index
	var offers: Array = _machine.call("get_offers")
	if index < 0 or index >= offers.size():
		return
	var offer: Dictionary = offers[index]
	var data := ItemDatabase.get_item(offer["item"])
	if data == null:
		return
	var pay := StringName(offer["pay"])
	var price := int(offer["price"])
	var left := int(_machine.call("get_remaining", index))

	for child in _detail.get_children():
		child.queue_free()

	var title := Label.new()
	title.text = data.display_name
	title.add_theme_font_size_override("font_size", 18)
	_detail.add_child(title)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var text := "%s\n\nPrice: %d %s\nStock: %d" % [
		data.description, price, _name_of(pay), left
	]
	var comparison := _comparison(data)
	if not comparison.is_empty():
		text += "\n\n" + comparison
	body.text = text
	_detail.add_child(body)

	var buy := Button.new()
	buy.text = "Buy"
	buy.disabled = (
		left <= 0 or _held(pay) < price
	)
	buy.pressed.connect(_on_buy_pressed.bind(index))
	_detail.add_child(buy)


func _on_buy_pressed(index: int) -> void:
	buy_requested.emit(index)


func _comparison(data: ItemData) -> String:
	var equipment := _equipment_of()
	if equipment == null or not data.is_equipment():
		return ""
	var worn := equipment.get_equipped(data.equip_slot)
	var lines := PackedStringArray()

	if worn == null:
		lines.append("Nothing is worn in that slot.")
		lines.append("Shop copy: +0, no enchant.")
		return "\n".join(lines)

	lines.append("Worn: %s   ·   Shop: %s" % [worn.display_name, data.display_name])
	if data.damage > 0.0 or worn.damage > 0.0:
		lines.append("Damage: %d → %d" % [int(worn.damage), int(data.damage)])
	if data.ranged_damage > 0.0 or worn.ranged_damage > 0.0:
		lines.append("Ranged damage: %d → %d" % [
			int(worn.ranged_damage), int(data.ranged_damage)
		])
	if data.armor > 0.0 or worn.armor > 0.0:
		lines.append("Armour: %d → %d" % [int(worn.armor), int(data.armor)])
	if not is_equal_approx(data.attack_reach, worn.attack_reach):
		lines.append("Reach: %.1f → %.1f m" % [worn.attack_reach, data.attack_reach])
	if not is_equal_approx(data.stamina_multiplier, worn.stamina_multiplier):
		lines.append("Stamina cost: %.2f× → %.2f×" % [
			worn.stamina_multiplier, data.stamina_multiplier
		])
	if not is_equal_approx(data.move_speed_bonus, worn.move_speed_bonus):
		lines.append("Move: %+.1f → %+.1f m/s" % [
			worn.move_speed_bonus, data.move_speed_bonus
		])
	if not is_equal_approx(data.spore_resist, worn.spore_resist):
		lines.append("Spore resist: %d%% → %d%%" % [
			int(worn.spore_resist * 100.0), int(data.spore_resist * 100.0)
		])
	if data.ranged_damage > 0.0 or worn.ranged_damage > 0.0:
		if not is_equal_approx(data.ranged_cooldown, worn.ranged_cooldown):
			lines.append("Cooldown: %.2fs → %.2fs" % [
				worn.ranged_cooldown, data.ranged_cooldown
			])
		var worn_ammo := _ammo_line(worn)
		var shop_ammo := _ammo_line(data)
		if not worn_ammo.is_empty() or not shop_ammo.is_empty():
			lines.append("Ammo: %s → %s" % [
				worn_ammo if not worn_ammo.is_empty() else "none",
				shop_ammo if not shop_ammo.is_empty() else "none",
			])

	var level := equipment.get_equipped_level(data.equip_slot)
	var enchant := equipment.get_equipped_enchant(data.equip_slot)
	var worn_extra := "+%d" % level
	if not enchant.is_empty():
		worn_extra += "  ·  " + Enchantments.get_name(enchant)
	lines.append("Your copy: %s.  Shop copy: +0, no enchant." % worn_extra)
	if not enchant.is_empty():
		lines.append(
			"Replacing it leaves the %s charm on the old piece; the shop copy arrives uncharmed."
			% Enchantments.get_name(enchant)
		)

	var utility := _utility(data)
	if not utility.is_empty():
		lines.append("Utility: " + utility)
	var set_line := _set_line(data, equipment)
	if not set_line.is_empty():
		lines.append(set_line)
	return "\n".join(lines)


## The ammunition a ranged weapon consumes, e.g. "1 Arrow". Empty for melee.
func _ammo_line(data: ItemData) -> String:
	if data.ranged_damage <= 0.0 or data.ammo_item.is_empty():
		return ""
	return "%d %s" % [maxi(data.ammo_amount, 1), _name_of(data.ammo_item)]


func _utility(data: ItemData) -> String:
	var parts := PackedStringArray()
	if data.restore_health > 0.0:
		parts.append("heals %d" % int(data.restore_health))
	if data.restore_stamina > 0.0:
		parts.append("restores %d stamina" % int(data.restore_stamina))
	if data.restore_mana > 0.0:
		parts.append("restores %d memory" % int(data.restore_mana))
	if data.restore_silk > 0.0:
		parts.append("repairs %d silk" % int(data.restore_silk))
	if data.grant_anchoring > 0:
		parts.append("+%d anchor slot" % data.grant_anchoring)
	if not data.enchant_id.is_empty():
		parts.append("applies %s" % Enchantments.get_name(data.enchant_id))
	if data.memory_shot:
		parts.append("reveals hidden memories")
	if not data.ammo_item.is_empty():
		parts.append("uses %s" % _name_of(data.ammo_item))
	return ", ".join(parts)


func _set_line(data: ItemData, equipment: EquipmentComponent) -> String:
	if data.set_id.is_empty():
		return ""
	var own_count := equipment.get_set_piece_count(data.set_id)
	var worn := equipment.get_equipped(data.equip_slot)
	var active := worn != null and worn.set_id == data.set_id
	var count := own_count
	# Buying this piece and equipping it adds one to the set.
	if not active:
		count += 1
	var text := "Set " + SetBonuses.describe(data.set_id, count)
	if active:
		text += "  (worn: %s, %s)" % [
			worn.display_name, SetBonuses.progress_text(data.set_id, own_count)
		]
	else:
		text += "  (this piece brings you to %s)" % SetBonuses.progress_text(
			data.set_id, count
		)
	return text


func _held(id: StringName) -> int:
	var inventory := _inventory_of()
	return 0 if inventory == null else inventory.get_amount(id)


func _name_of(id: StringName) -> String:
	var data := ItemDatabase.get_item(id)
	return String(id) if data == null else data.display_name


func _inventory_of() -> InventoryComponent:
	if _player != null and _player.has_method("get_inventory_component"):
		return _player.call("get_inventory_component") as InventoryComponent
	return null


func _equipment_of() -> EquipmentComponent:
	if _player != null and _player.has_method("get_equipment_component"):
		return _player.call("get_equipment_component") as EquipmentComponent
	return null


func _on_category(category: String) -> void:
	_active = category
	_selected = -1
	refresh()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.028, 0.035, 0.96)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var margin := MarginContainer.new()
	# A bounded, centred shop reads like a cabinet; a full-rect panel grew so
	# tall that the grid and detail pane stretched off the bottom of the screen.
	margin.anchor_left = 0.5
	margin.anchor_top = 0.5
	margin.anchor_right = 0.5
	margin.anchor_bottom = 0.5
	margin.offset_left = -560.0
	margin.offset_right = 560.0
	margin.offset_top = -320.0
	margin.offset_bottom = 320.0
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)

	var title := Label.new()
	title.text = "The Machine"
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_coins_label = Label.new()
	_coins_label.modulate = Color(0.86, 0.8, 0.62, 1)
	header.add_child(_coins_label)

	var close := Button.new()
	close.text = "Close (E)"
	close.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(close)

	var hint := ControllerHint.new()
	hint.name = "ControllerHint"
	hint.set_hints([[&"ui_accept", "Select"], [&"ui_cancel", "Close"]])
	header.add_child(hint)

	column.add_child(HSeparator.new())

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	column.add_child(content)
	_content = content

	_sidebar = VBoxContainer.new()
	_sidebar.custom_minimum_size = Vector2(150, 0)
	_sidebar.add_theme_constant_override("separation", 5)
	content.add_child(_sidebar)

	_scroll_grid()

	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(330, 0)
	content.add_child(detail_panel)

	var detail_margin := MarginContainer.new()
	detail_margin.add_theme_constant_override("margin_left", 14)
	detail_margin.add_theme_constant_override("margin_right", 14)
	detail_margin.add_theme_constant_override("margin_top", 12)
	detail_margin.add_theme_constant_override("margin_bottom", 12)
	# Long comparison blocks scroll inside the detail pane instead of pushing
	# the whole shop taller.
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_child(detail_scroll)
	detail_scroll.add_child(detail_margin)

	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	detail_margin.add_child(_detail)


func _scroll_grid() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_cancel"):
		close_requested.emit()
		get_viewport().set_input_as_handled()
