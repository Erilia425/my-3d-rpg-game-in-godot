class_name VendingMachine
extends StaticBody3D
## The unlabelled machine in the market square.
##
## Lore: a dark cabinet appears in the centre of Mycelgrove Hollow. Nobody has
## ever broken into it and nobody has the right coin, until the strange family
## coin from Rowan's house fits the one slot that is the wrong shape for
## everything else. It vends moss-covered rocks, small opals, faux ivory
## brooches, mushrooms to plant, tiny sacks of dirt, and gnome statues.
##
## The machine owns only its own stock and whether it is awake. Payment and
## goods live in `InventoryComponent`, exactly like the chest and the cart. See
## AGENTS.md 6.3.
##
## Teeth stay out of this economy on purpose: teeth are anchors for magic, not
## pocket change. The machine takes sea glass and pale gemstones, both mined in
## the Old Adit.

## Stable id for the save file. Leave empty for a machine that should not persist.
@export var save_id: StringName = &"machine.market_square"
## The coin that wakes the machine. Consumed once.
@export var unlock_item: StringName = &"item.spider_coin"

## One row per slot, in the order the machine shows them. `pay` is the item the
## machine wants and `price` is how many of it. `stock` is how many vends the
## slot holds before it runs dry.
const OFFERS: Array[Dictionary] = [
	{"item": &"item.moss_rock", "amount": 1, "pay": &"item.seaglass", "price": 2, "stock": 4, "category": "Supplies"},
	{"item": &"item.planting_mushroom", "amount": 1, "pay": &"item.seaglass", "price": 1, "stock": 5, "category": "Supplies"},
	{"item": &"item.dirt_sack", "amount": 1, "pay": &"item.seaglass", "price": 1, "stock": 5, "category": "Supplies"},
	{"item": &"item.arrow", "amount": 20, "pay": &"item.amethyst", "price": 1, "stock": 5, "category": "Supplies"},
	{"item": &"item.crossbow_bolt", "amount": 10, "pay": &"item.sapphire", "price": 1, "stock": 4, "category": "Supplies"},
	{"item": &"item.small_opal", "amount": 1, "pay": &"item.seaglass", "price": 3, "stock": 2, "category": "Trinkets"},
	{"item": &"item.faux_ivory_brooch", "amount": 1, "pay": &"item.gemstone", "price": 1, "stock": 2, "category": "Trinkets"},
	{"item": &"item.gnome_statue", "amount": 1, "pay": &"item.gemstone", "price": 2, "stock": 1, "category": "Trinkets"},
	{"item": &"item.iron_spear", "amount": 1, "pay": &"item.amethyst", "price": 4, "stock": 1, "category": "Weapons"},
	{"item": &"item.stonebreaker_hammer", "amount": 1, "pay": &"item.ruby", "price": 2, "stock": 1, "category": "Weapons"},
	{"item": &"item.spore_sickle", "amount": 1, "pay": &"item.emerald", "price": 2, "stock": 1, "category": "Weapons"},
	{"item": &"item.bone_bow", "amount": 1, "pay": &"item.ruby", "price": 2, "stock": 1, "category": "Weapons"},
	{"item": &"item.mossweave_outfit", "amount": 1, "pay": &"item.emerald", "price": 3, "stock": 2, "category": "Armour"},
	{"item": &"item.boneguard_armor", "amount": 1, "pay": &"item.heartstone", "price": 1, "stock": 1, "category": "Armour"},
	{"item": &"item.bone_daggers", "amount": 1, "pay": &"item.ruby", "price": 2, "stock": 1, "category": "Rare"},
	{"item": &"item.memory_bow", "amount": 1, "pay": &"item.heartstone", "price": 3, "stock": 1, "category": "Rare"},
	{"item": &"item.enchant_hearth", "amount": 1, "pay": &"item.ruby", "price": 1, "stock": 2, "category": "Rare"},
	{"item": &"item.enchant_ward", "amount": 1, "pay": &"item.emerald", "price": 2, "stock": 2, "category": "Rare"},
	{"item": &"item.enchant_wind", "amount": 1, "pay": &"item.sapphire", "price": 2, "stock": 2, "category": "Rare"},
	{"item": &"item.marrow_awl", "amount": 1, "pay": &"item.amethyst", "price": 3, "stock": 1, "category": "Rare"},
	{"item": &"item.myceliad_trowel", "amount": 1, "pay": &"item.emerald", "price": 2, "stock": 1, "category": "Rare"},
	{"item": &"item.bone_saw", "amount": 1, "pay": &"item.ruby", "price": 1, "stock": 1, "category": "Rare"},
]

const TITLE := "The Machine"
const LOCKED_NOTE := (
	"It is dark. The selections are unlabelled and the coin slot is the wrong"
	+ " shape for a coin. One narrow slot below it is older than the rest."
)
const UNLOCKED_NOTE := "Nothing is labelled. It still takes payment."

## Gems can be sold back for coins. The rate is deliberately worse than buying:
## a machine that buys and sells at the same price is not a shop, it is a bank.
const EXCHANGE: Dictionary = {
	&"item.amethyst": 6,
	&"item.emerald": 14,
	&"item.sapphire": 20,
	&"item.ruby": 26,
	&"item.heartstone": 70,
}

const C_CABINET := Color(0.11, 0.12, 0.1, 1)
const C_GLASS := Color(0.24, 0.3, 0.28, 0.55)
const C_BRASS := Color(0.62, 0.48, 0.2, 1)
const C_DARK := Color(0.05, 0.05, 0.05, 1)

var _unlocked := false
## Item id (as String) -> vends left in that slot.
var _remaining: Dictionary = {}
## The day/mood the current stock was calculated for. Restocking at midnight
## or after a mood shift keeps the machine tied to the living town.
var _stock_day: int = -1
var _stock_mood: int = 0
var _open := false
var _player: Node = null
var _opened_frame := -1

var _sign: Label3D
var _glow: OmniLight3D
var _glass: MeshInstance3D

var _layer: CanvasLayer
var _panel: PanelContainer
var _list: VBoxContainer
var _sidebar: VBoxContainer
var _detail_title: Label
var _detail_body: Label
var _detail_buy: Button
var _selected := -1
var _status: Label
var _shop: Control
var _active_category := "Supplies"


func _ready() -> void:
	if not save_id.is_empty():
		add_to_group(&"saveable")

	_restock_for_day()
	_build_visual()
	_build_ui()
	_apply_look()
	Events.game_state_changed.connect(_on_game_state_changed)
	Events.day_changed.connect(_on_day_changed)


# --- interaction -----------------------------------------------------------


func get_interaction_text() -> String:
	if _open:
		return ""
	return "Use the machine" if _unlocked else "Look at the machine"


func interact(interactor: Node) -> void:
	if _open:
		return
	_restock_for_day()
	_open_panel(interactor)


func is_unlocked() -> bool:
	return _unlocked


func is_open() -> bool:
	return _open


## True when the machine has woken up and has stock in that slot.
func can_vend(index: int) -> bool:
	if not _unlocked or index < 0 or index >= OFFERS.size():
		return false
	return get_remaining(index) > 0


func get_remaining(index: int) -> int:
	if index < 0 or index >= OFFERS.size():
		return 0
	return int(_remaining.get(String(OFFERS[index]["item"]), 0))


## The slot list, so a test or a panel can read the machine without guessing.
func get_offers() -> Array[Dictionary]:
	return OFFERS.duplicate(true)


# --- the coin --------------------------------------------------------------


## Feeds the odd coin to the machine. Consumes it only on success, so a player
## who wanders up without the coin keeps nothing lost.
func unlock_with(interactor: Node) -> bool:
	if _unlocked:
		return true

	var inventory := _inventory(interactor)
	if inventory == null or not inventory.has_item(unlock_item):
		Events.notification_requested.emit("Nothing you carry fits that slot")
		return false

	if not inventory.remove_item(unlock_item, 1):
		return false

	_unlocked = true
	_apply_look()
	Events.notification_requested.emit("The machine wakes up")
	if _open:
		_refresh()
	return true


# --- vending ---------------------------------------------------------------


## Buys one item from `index`. Payment is taken only after the goods fit in the
## bag, so a full inventory never eats sea glass.
func buy(index: int, interactor: Node) -> bool:
	if index < 0 or index >= OFFERS.size():
		return false
	if not _unlocked:
		Events.notification_requested.emit("The machine is still asleep")
		return false
	if get_remaining(index) <= 0:
		Events.notification_requested.emit("That slot is empty")
		return false

	var offer: Dictionary = OFFERS[index]
	var data := ItemDatabase.get_item(offer["item"])
	var inventory := _inventory(interactor)
	if data == null or inventory == null:
		return false

	var pay := StringName(offer["pay"])
	var price := int(offer["price"])
	if inventory.get_amount(pay) < price:
		Events.notification_requested.emit(
			"It wants %d %s" % [price, _name_of(pay)]
		)
		return false

	if inventory.add_item(data, int(offer["amount"])) <= 0:
		Events.notification_requested.emit("Your inventory is full")
		return false

	inventory.remove_item(pay, price)
	var key := String(offer["item"])
	_remaining[key] = get_remaining(index) - 1

	Events.notification_requested.emit("%s drops into the tray" % data.display_name)
	if _open:
		_refresh()
	return true


func _reset_stock() -> void:
	_remaining.clear()
	for offer in OFFERS:
		_remaining[String(offer["item"])] = int(offer["stock"])


## Day one with a neutral mood keeps the authored stock, so the starting town
## and every existing test stay the same. Other days wobble each slot around
## its base; a flourishing or grieving town adds or removes one unit. The
## recipe is deterministic, so a saved day always restocks the same way.
func _restock_for_day() -> void:
	var day := WorldClock.get_day()
	var mood := WorldState.get_mood()
	if _stock_day == day and _stock_mood == mood and not _remaining.is_empty():
		return
	_stock_day = day
	_stock_mood = mood
	_remaining.clear()
	var neutral := day == WorldClock.START_DAY and absi(mood) < 3
	for offer in OFFERS:
		var key := String(offer["item"])
		var base := int(offer["stock"])
		if neutral:
			_remaining[key] = base
		else:
			var wobble := posmod(hash(key) + day * 13 + mood, 5) - 2
			var bonus := 1 if mood >= 3 else (-1 if mood <= -3 else 0)
			_remaining[key] = maxi(0, base + wobble + bonus)


func _on_day_changed(_day: int) -> void:
	_restock_for_day()


## Exposed so a smoke test can prove a new day really changes the shelf.
func get_stock_day() -> int:
	return _stock_day


# --- panel -----------------------------------------------------------------


func _open_panel_legacy(interactor: Node) -> void:
	_open = true
	_player = interactor
	# The same E press that opened the panel can still reach this node's
	# unhandled input. Ignore input for the rest of this frame.
	_opened_frame = Engine.get_process_frames()

	_status.text = UNLOCKED_NOTE if _unlocked else LOCKED_NOTE
	_panel.visible = true
	_layer.visible = true
	_refresh()

	if _player != null and _player.has_method("set_ui_blocked"):
		_player.call("set_ui_blocked", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_panel_legacy() -> void:
	if not _open:
		return

	_open = false
	_panel.visible = false
	_layer.visible = false

	if _player != null and _player.has_method("set_ui_blocked"):
		_player.call("set_ui_blocked", false)
	_player = null

	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("interact"):
		close_panel()
		get_viewport().set_input_as_handled()


## Pausing (Escape) owns the screen; the machine must not stay open behind it.
func _on_game_state_changed(_previous_state: int, current_state: int) -> void:
	if current_state != Game.State.PLAYING:
		close_panel()


func _categories() -> PackedStringArray:
	var out := PackedStringArray()
	for offer in OFFERS:
		var category := String(offer.get("category", "Supplies"))
		if not out.has(category):
			out.append(category)
	out.append("Exchange")
	return out


func _on_tab(category: String) -> void:
	_active_category = category
	_selected = -1
	_refresh()


func _add_exchange_rows(inventory: InventoryComponent) -> void:
	for gem in EXCHANGE:
		var data := ItemDatabase.get_item(gem)
		if data == null:
			continue
		var held := 0 if inventory == null else inventory.get_amount(gem)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)

		var icon := TextureRect.new()
		icon.texture = data.icon
		icon.custom_minimum_size = Vector2(26, 26)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var label := Label.new()
		label.text = "%s  (you have %d)" % [data.display_name, held]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var price := Label.new()
		price.text = "%d coins each" % int(EXCHANGE[gem])
		price.custom_minimum_size = Vector2(150.0, 0.0)
		row.add_child(price)

		var once := Button.new()
		once.text = "Sell 1"
		once.disabled = held < 1
		once.pressed.connect(_sell.bind(gem, int(EXCHANGE[gem]), 1))
		row.add_child(once)

		var five := Button.new()
		five.text = "x5"
		five.disabled = held < 5
		five.pressed.connect(_sell.bind(gem, int(EXCHANGE[gem]), 5))
		row.add_child(five)

		var all := Button.new()
		all.text = "All"
		all.disabled = held < 1
		all.pressed.connect(_sell.bind(gem, int(EXCHANGE[gem]), held))
		row.add_child(all)


func _sell(gem: StringName, coins: int, amount: int = 1) -> void:
	var inventory := _inventory(_player)
	if inventory == null or amount <= 0 or inventory.get_amount(gem) < amount:
		_status.text = "You have none of that to sell."
		_refresh()
		return
	inventory.remove_item(gem, amount)
	Progression.add_coins(coins * amount)
	var data := ItemDatabase.get_item(gem)
	var name := String(gem) if data == null else data.display_name
	_status.text = "Sold %d %s for %d coins." % [amount, name, coins * amount]
	Events.notification_requested.emit(
		"%d %s sold for %d coins" % [amount, name, coins * amount]
	)
	_refresh()


func _refresh() -> void:
	if _shop != null:
		_shop.call("refresh")
		return
	for child in _list.get_children():
		child.queue_free()
	for child in _sidebar.get_children():
		child.queue_free()
	_selected = -1
	_detail_title.text = ""
	_detail_body.text = ""
	_detail_buy.visible = false

	if not _unlocked:
		_add_note(_list, "Selections: unlabelled.")
		var try_button := Button.new()
		try_button.text = "Try the odd coin"
		try_button.pressed.connect(_on_try_coin)
		_list.add_child(try_button)
		return

	var inventory := _inventory(_player)
	var categories := _categories()
	if not categories.has(_active_category):
		_active_category = categories[0]

	for category in categories:
		var tab := Button.new()
		tab.text = category
		tab.disabled = category == _active_category
		tab.pressed.connect(_on_tab.bind(category))
		_sidebar.add_child(tab)

	var coins := Label.new()
	coins.text = "Coins: %d" % Progression.get_coins()
	coins.modulate = Color(0.86, 0.8, 0.62, 1)
	_sidebar.add_child(coins)

	var heading := Label.new()
	heading.text = _active_category
	heading.add_theme_font_size_override("font_size", 16)
	_list.add_child(heading)

	if _active_category == "Exchange":
		_add_exchange_rows(inventory)
		return

	for index in OFFERS.size():
		var offer: Dictionary = OFFERS[index]
		if String(offer.get("category", "Supplies")) != _active_category:
			continue
		var data := ItemDatabase.get_item(offer["item"])
		if data == null:
			continue

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)

		var icon := TextureRect.new()
		icon.texture = data.icon
		icon.custom_minimum_size = Vector2(26, 26)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var label := Label.new()
		label.text = "%d. %s" % [index + 1, data.display_name]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.tooltip_text = data.description
		row.add_child(label)

		var price_label := Label.new()
		var pay := StringName(offer["pay"])
		var price := int(offer["price"])
		price_label.text = "%d %s" % [price, _name_of(pay)]
		price_label.custom_minimum_size = Vector2(150.0, 0.0)
		row.add_child(price_label)

		var left_label := Label.new()
		left_label.text = "left %d" % get_remaining(index)
		left_label.custom_minimum_size = Vector2(56.0, 0.0)
		row.add_child(left_label)

		var info := Button.new()
		info.text = "Info"
		info.custom_minimum_size = Vector2(56.0, 0.0)
		info.pressed.connect(_show_detail.bind(index))
		row.add_child(info)

		var button := Button.new()
		button.text = "Vend"
		button.custom_minimum_size = Vector2(84.0, 0.0)
		var affordable := (
			inventory != null
			and inventory.get_amount(pay) >= price
			and get_remaining(index) > 0
		)
		button.disabled = not affordable
		button.pressed.connect(_on_vend.bind(index))
		row.add_child(button)


func _on_try_coin() -> void:
	if unlock_with(_player):
		if _status != null:
			_status.text = UNLOCKED_NOTE
		if _shop != null:
			_shop.call("refresh")


func _on_vend(index: int) -> void:
	buy(index, _player)


## The detail pane: name, description, price, stock and a Buy button for the
## offer the player inspected. The category sidebar and this pane are the shop
## layout; the rows remain a compact list.
func _show_detail(index: int) -> void:
	if index < 0 or index >= OFFERS.size():
		return
	_selected = index
	var offer: Dictionary = OFFERS[index]
	var data := ItemDatabase.get_item(offer["item"])
	if data == null:
		return
	var pay := StringName(offer["pay"])
	var price := int(offer["price"])
	var inventory := _inventory(_player)

	_detail_title.text = data.display_name
	var body := "%s\n\nPrice: %d %s   ·   left %d" % [
		data.description, price, _name_of(pay), get_remaining(index)
	]
	if data.is_equipment():
		var equipment := _equipment_of(_player)
		if equipment != null:
			var worn := equipment.get_equipped(data.equip_slot)
			if worn != null:
				if data.damage > 0.0 or worn.damage > 0.0:
					body += "\nDamage: %d → %d" % [int(worn.damage), int(data.damage)]
				elif data.armor > 0.0 or worn.armor > 0.0:
					body += "\nArmour: %d → %d" % [int(worn.armor), int(data.armor)]
	_detail_body.text = body
	_detail_buy.text = "Buy (%d %s)" % [price, _name_of(pay)]
	_detail_buy.visible = true
	_detail_buy.disabled = (
		inventory == null
		or inventory.get_amount(pay) < price
		or get_remaining(index) <= 0
	)


func _buy_selected() -> void:
	if _selected < 0:
		return
	buy(_selected, _player)
	_refresh()


# --- helpers ---------------------------------------------------------------


func _inventory(interactor: Node) -> InventoryComponent:
	if interactor == null or not interactor.has_method("get_inventory_component"):
		return null
	return interactor.call("get_inventory_component") as InventoryComponent


func _equipment_of(interactor: Node) -> EquipmentComponent:
	if interactor == null or not interactor.has_method("get_equipment_component"):
		return null
	return interactor.call("get_equipment_component") as EquipmentComponent


func _name_of(id: StringName) -> String:
	var data := ItemDatabase.get_item(id)
	return String(id) if data == null else data.display_name


func _add_note(parent: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


## The real UI: a separate full-screen shop scene. The machine remains the data
## owner (offers, stock, coins, save id); the screen only presents and asks.
func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "MachineUI"
	_layer.layer = 3
	add_child(_layer)

	var packed := load("res://features/ui/shop_screen.tscn") as PackedScene
	if packed == null:
		return
	_shop = packed.instantiate() as Control
	if _shop == null:
		return
	_layer.add_child(_shop)
	_shop.visible = false
	_shop.buy_requested.connect(_on_vend)
	_shop.sell_requested.connect(_on_sell)
	_shop.unlock_requested.connect(_on_try_coin)
	_shop.close_requested.connect(close_panel)


func _open_panel(interactor: Node) -> void:
	if _shop == null:
		return
	_open = true
	_player = interactor
	_opened_frame = Engine.get_process_frames()
	_shop.call("open", self, interactor, _unlocked)
	_layer.visible = true

	if _player != null and _player.has_method("set_ui_blocked"):
		_player.call("set_ui_blocked", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	UiPause.push(self)


func close_panel() -> void:
	if not _open:
		return
	UiPause.pop()
	_open = false
	if _shop != null:
		_shop.call("close")
	if _layer != null:
		_layer.visible = false
	if _player != null and _player.has_method("set_ui_blocked"):
		_player.call("set_ui_blocked", false)
	_player = null
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_sell(gem: StringName, amount: int, coins: int) -> void:
	_sell(gem, coins, amount)


func _build_ui_legacy() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "MachineUI"
	_layer.layer = 3
	add_child(_layer)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(centre)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(980, 620)
	centre.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var heading := Label.new()
	heading.text = TITLE
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)

	var instructions := Label.new()
	instructions.text = "The coin slot is the wrong shape for coins."
	layout.add_child(instructions)

	layout.add_child(HSeparator.new())

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	layout.add_child(columns)

	_sidebar = VBoxContainer.new()
	_sidebar.custom_minimum_size = Vector2(128, 0)
	_sidebar.add_theme_constant_override("separation", 4)
	columns.add_child(_sidebar)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	columns.add_child(right)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	right.add_child(_list)

	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 3)
	right.add_child(detail)

	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 17)
	detail.add_child(_detail_title)

	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.modulate = Color(0.82, 0.8, 0.72, 1)
	detail.add_child(_detail_body)

	_detail_buy = Button.new()
	_detail_buy.text = "Buy"
	_detail_buy.pressed.connect(_buy_selected)
	detail.add_child(_detail_buy)
	_detail_buy.visible = false

	layout.add_child(HSeparator.new())

	_status = Label.new()
	_status.text = LOCKED_NOTE
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_status)

	var close_button := Button.new()
	close_button.text = "Close (E)"
	close_button.pressed.connect(close_panel)
	layout.add_child(close_button)

	_panel.visible = false
	_layer.visible = false


# --- look ------------------------------------------------------------------
#
# The cabinet is built in code so the machine is one scene with no art
# dependency, like the memory stone. The sign and the glow both change when the
# coin goes in, which is the only feedback the player needs.


func _build_visual() -> void:
	var cabinet := _mat(C_CABINET, 0.85)
	var brass := _mat(C_BRASS, 0.45, 0.35)
	var dark := _mat(C_DARK, 0.95)

	_box("Body", Vector3(0, 1.05, 0), Vector3(1.25, 2.1, 0.72), cabinet)
	_box("Plinth", Vector3(0, 0.07, 0), Vector3(1.35, 0.14, 0.82), dark)
	_box("Crown", Vector3(0, 2.16, 0), Vector3(1.32, 0.12, 0.8), cabinet)

	_glass = _box("Glass", Vector3(0, 1.4, 0.37), Vector3(0.95, 1.32, 0.03), _mat(C_GLASS, 0.15))
	(_glass.material_override as StandardMaterial3D).transparency = (
		BaseMaterial3D.TRANSPARENCY_ALPHA
	)

	# Six unlabelled slots, two columns by three rows.
	var slot := _mat(Color(0.19, 0.19, 0.17, 1), 0.9)
	for column in 2:
		for row in 3:
			_box(
				"Slot%d%d" % [column, row],
				Vector3(-0.23 + column * 0.46, 0.95 + row * 0.42, 0.385),
				Vector3(0.34, 0.3, 0.03),
				slot
			)

	# Coin plate and the narrow older slot beneath it.
	_box("CoinPlate", Vector3(0.42, 1.06, 0.37), Vector3(0.22, 0.34, 0.03), brass)
	_box("CoinSlot", Vector3(0.42, 1.13, 0.385), Vector3(0.13, 0.02, 0.02), dark)
	_box("OldSlot", Vector3(0.42, 0.84, 0.385), Vector3(0.14, 0.03, 0.02), brass)

	# Tray at the bottom of the cabinet.
	_box("Tray", Vector3(0, 0.52, 0.4), Vector3(0.58, 0.2, 0.18), dark)
	_box("TrayLip", Vector3(0, 0.63, 0.47), Vector3(0.62, 0.04, 0.04), brass)

	_sign = Label3D.new()
	_sign.name = "Sign"
	_sign.text = "???"
	_sign.font_size = 48
	_sign.pixel_size = 0.0034
	_sign.outline_size = 14
	_sign.modulate = Color(0.9, 0.86, 0.72, 1)
	_sign.outline_modulate = Color(0.06, 0.06, 0.05, 0.9)
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.position = Vector3(0, 2.34, 0.12)
	add_child(_sign)

	_glow = OmniLight3D.new()
	_glow.name = "Glow"
	_glow.light_color = Color(1, 0.78, 0.42, 1)
	_glow.light_energy = 0.0
	_glow.omni_range = 4.2
	_glow.position = Vector3(0, 1.3, 0.9)
	add_child(_glow)


## Applies the awake look. Called after the visual exists and again on load.
func _apply_look() -> void:
	if _sign != null:
		_sign.text = "ODDMENTS" if _unlocked else "???"
	if _glow != null:
		_glow.light_energy = 1.1 if _unlocked else 0.0
	if _glass != null and _glass.material_override is StandardMaterial3D:
		var glass := _glass.material_override as StandardMaterial3D
		glass.albedo_color = Color(0.36, 0.42, 0.34, 0.5) if _unlocked else C_GLASS


func _box(node_name: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	add_child(instance)
	return instance


func _mat(color: Color, roughness: float, emission: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	return mat


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {
		"unlocked": _unlocked,
		"remaining": _remaining.duplicate(),
		"stock_day": _stock_day,
		"stock_mood": _stock_mood,
	}


func load_data(data: Dictionary) -> void:
	_unlocked = bool(data.get("unlocked", false))
	_stock_day = int(data.get("stock_day", -1))
	_stock_mood = int(data.get("stock_mood", 0))
	_reset_stock()

	var saved: Variant = data.get("remaining", {})
	if saved is Dictionary:
		for raw_key: Variant in (saved as Dictionary).keys():
			var key := String(raw_key)
			if _remaining.has(key):
				_remaining[key] = clampi(int((saved as Dictionary)[raw_key]), 0, 99)

	_apply_look()
	if _open:
		_refresh()
