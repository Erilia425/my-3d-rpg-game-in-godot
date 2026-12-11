extends CanvasLayer
## Gameplay HUD: crosshair, interaction prompt, toasts, vitals, and inventory.
##
## The HUD only listens to signals and displays them. It never changes gameplay
## state directly; it asks the player to equip or use an item. See AGENTS.md
## section 6.

@onready var _crosshair: Control = %Crosshair
@onready var _prompt_panel: Control = %PromptPanel
@onready var _prompt_label: Label = %PromptLabel
@onready var _toast_label: Label = %ToastLabel
@onready var _health_label: Label = %HealthLabel
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _stamina_bar: ProgressBar = %StaminaBar
@onready var _memory_bar: ProgressBar = %MemoryBar
@onready var _memory_label: Label = %MemoryLabel
@onready var _silk_label: Label = %SilkLabel
@onready var _anchor_label: Label = %AnchorLabel
@onready var _ledger_label: Label = %LedgerLabel
@onready var _town_label: Label = %TownLabel
@onready var _player_name_label: Label = %PlayerName
@onready var _weapon_label: Label = %WeaponLabel
@onready var _tool_label: Label = %ToolLabel
@onready var _time_label: Label = %TimeLabel
## Built in code, not in hud.tscn, and refreshed with the clock.
var _season_label: Label
## Shown only while the Keepers have a price on Rowan.
var _bounty_label: Label
@onready var _clock_timer: Timer = %ClockTimer
@onready var _inventory_panel: Control = %InventoryPanel
@onready var _item_list: ItemList = %ItemList
@onready var _action_button: Button = %EquipButton
@onready var _close_button: Button = %CloseButton
## Code-built so the shipped inventory layout keeps its unique names.
var _drop_button: Button
## Every item can be inspected; this is code-built beside Drop and Equip.
var _inspect_button: Button
@onready var _map_screen: Control = get_node_or_null("MapScreen") as Control
@onready var _journal: Control = get_node_or_null("QuestJournal") as Control
@onready var _ledger_shop: Control = get_node_or_null("LedgerShopPanel") as Control
@onready var _dialogue_window: Control = get_node_or_null("DialogueWindow") as Control
@onready var _minimap: Control = get_node_or_null("Minimap") as Control
@onready var _field_notes: Control = get_node_or_null("FieldNotes") as Control
@onready var _death_screen: Control = get_node_or_null("DeathScreen") as Control

var _interact_key := "E"
var _inventory_key := "I"
var _toast_tween: Tween
var _damage_tween: Tween
var _crosshair_first_person := true
var _prompt_glyph: TextureRect
var _prompt_second_panel: PanelContainer
var _prompt_second_glyph: TextureRect
var _prompt_second_label: Label
## `InteractionComponent` joins the second verb with this separator, so the HUD
## can render a glyph for each verb instead of printing both as one line.
const SECOND_SEPARATOR := "  ·  "

var _player: PlayerController
var _health: HealthComponent
var _stats: StatsComponent
var _inventory: InventoryComponent
var _equipment: EquipmentComponent
## True while the Anchor spell holds. Display only; `StatsComponent` owns it.
var _anchor_held := false
## Last escalation tier the HUD spoke about, so a rising Ledger says one line
## per tier instead of one per clock tick.
var _ledger_tier := -1
## Code-built charge bar for the heavy strike; hidden until combat charges.
var _charge_bar: ProgressBar
## A quiet hint shown only while the OS cursor is free in gameplay, e.g. the
## Web build before the browser grants pointer lock.
var _mouse_hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_interact_key = _get_action_key_label("interact")
	_inventory_key = _get_action_key_label("inventory")

	Events.interaction_prompt_changed.connect(_on_interaction_prompt_changed)
	Events.notification_requested.connect(_on_notification_requested)
	Events.game_state_changed.connect(_on_game_state_changed)
	Events.camera_mode_changed.connect(_on_camera_mode_changed)
	Events.town_state_changed.connect(_on_town_state_changed)
	Events.charge_changed.connect(_on_charge_changed)

	_prompt_panel.visible = false
	_toast_label.modulate.a = 0.0
	_inventory_panel.visible = false
	_build_season_label()
	_build_bounty_label()
	_build_mouse_hint()

	_action_button.pressed.connect(_on_action_pressed)
	_close_button.pressed.connect(close_inventory)
	_item_list.item_selected.connect(_on_item_selected)
	_clock_timer.timeout.connect(_refresh_clock)

	%ShopButton.pressed.connect(_open_book_tab.bind("Shop"))
	%SkillsButton.pressed.connect(_open_book_tab.bind("Skills"))
	%LedgerButton.pressed.connect(_open_book_tab.bind("Ledger"))

	_bind_player()
	_build_boss_bar()
	_build_boss_reward_panel()
	_build_prompt_glyph()
	_build_charge_bar()
	_build_drop_button()
	_build_inspect_button()
	_refresh_clock()


## Adds a Drop button beside Equip/Use in the existing Actions row.
func _build_drop_button() -> void:
	var actions := get_node_or_null("InventoryPanel/VBox/Actions") as HBoxContainer
	if actions == null or actions.get_node_or_null("DropButton") != null:
		return
	_drop_button = Button.new()
	_drop_button.name = "DropButton"
	_drop_button.text = "Drop"
	_drop_button.pressed.connect(_on_drop_pressed)
	actions.add_child(_drop_button)
	actions.move_child(_drop_button, maxi(actions.get_child_count() - 2, 0))


func _on_drop_pressed() -> void:
	var selected := _item_list.get_selected_items()
	if selected.is_empty() or _player == null:
		return
	if _player.drop_item_at(selected[0]):
		_refresh_inventory()


func _build_inspect_button() -> void:
	var actions := get_node_or_null("InventoryPanel/VBox/Actions") as HBoxContainer
	if actions == null or actions.get_node_or_null("InspectButton") != null:
		return
	_inspect_button = Button.new()
	_inspect_button.name = "InspectButton"
	_inspect_button.text = "Inspect"
	_inspect_button.pressed.connect(_on_inspect_pressed)
	actions.add_child(_inspect_button)
	actions.move_child(_inspect_button, maxi(actions.get_child_count() - 2, 0))


func _on_inspect_pressed() -> void:
	var id := _selected_item_id()
	if id == &"":
		return
	var data := ItemDatabase.get_item(id)
	if data == null:
		return
	var text := data.description if not data.description.is_empty() else "Nothing special about it."
	Events.dialogue_requested.emit(
		data.display_name, "Examining an item", PackedStringArray([text])
	)


## A small charge bar sits just under the crosshair. It is code-built so the
## shipped HUD layout and its `%UniqueName` nodes stay untouched.
func _build_charge_bar() -> void:
	_charge_bar = ProgressBar.new()
	_charge_bar.name = "ChargeBar"
	_charge_bar.custom_minimum_size = Vector2(180.0, 10.0)
	_charge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charge_bar.min_value = 0.0
	_charge_bar.max_value = 1.0
	_charge_bar.step = 0.01
	_charge_bar.show_percentage = false
	_charge_bar.anchor_left = 0.5
	_charge_bar.anchor_right = 0.5
	_charge_bar.anchor_top = 0.5
	_charge_bar.anchor_bottom = 0.5
	_charge_bar.offset_left = -90.0
	_charge_bar.offset_right = 90.0
	_charge_bar.offset_top = 34.0
	_charge_bar.offset_bottom = 44.0
	_charge_bar.visible = false
	add_child(_charge_bar)


func _on_charge_changed(fraction: float) -> void:
	if _charge_bar == null:
		return
	_charge_bar.visible = fraction > 0.0
	_charge_bar.value = clampf(fraction, 0.0, 1.0)


## The boss bar is code-built and lives here rather than in `hud.tscn`, so the
## shipped HUD layout and its `%UniqueName` nodes stay untouched. It stays
## invisible until a boss announces itself.
func _build_boss_bar() -> void:
	if get_node_or_null("BossBar") != null:
		return
	var script := load("res://features/ui/boss_bar.gd") as Script
	if script == null:
		return
	var bar := script.new() as Control
	if bar == null:
		return
	bar.name = "BossBar"
	add_child(bar)


## The reward summary card, also code-built so `hud.tscn` stays untouched.
## The prompt shows a controller glyph texture when a pad is connected, and the
## key label otherwise. The label text keeps the rest of the prompt.
func _build_prompt_glyph() -> void:
	_prompt_glyph = TextureRect.new()
	_prompt_glyph.name = "PromptGlyph"
	_prompt_glyph.custom_minimum_size = Vector2(26, 26)
	_prompt_glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prompt_glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prompt_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_glyph.visible = false
	add_child(_prompt_glyph)

	_prompt_second_panel = PanelContainer.new()
	_prompt_second_panel.name = "SecondaryPromptPanel"
	_prompt_second_panel.visible = false
	_prompt_second_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_second_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_prompt_second_panel.add_child(row)

	_prompt_second_glyph = TextureRect.new()
	_prompt_second_glyph.name = "SecondaryPromptGlyph"
	_prompt_second_glyph.custom_minimum_size = Vector2(22, 22)
	_prompt_second_glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prompt_second_glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prompt_second_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_second_glyph.visible = false
	row.add_child(_prompt_second_glyph)

	_prompt_second_label = Label.new()
	_prompt_second_label.name = "SecondaryPromptLabel"
	_prompt_second_label.add_theme_font_size_override("font_size", 15)
	_prompt_second_label.add_theme_color_override(
		"font_color", Color(0.86, 0.82, 0.68, 1.0)
	)
	row.add_child(_prompt_second_label)


func _place_secondary_prompt() -> void:
	if _prompt_second_panel == null or not _prompt_second_panel.visible:
		return
	var at := _prompt_panel.global_position
	var size := _prompt_panel.size
	_prompt_second_panel.global_position = Vector2(
		at.x + (size.x - _prompt_second_panel.size.x) * 0.5,
		at.y + size.y + 6.0
	)


func _place_prompt_glyph() -> void:
	if _prompt_glyph == null or not _prompt_glyph.visible:
		return
	var at := _prompt_panel.global_position
	var size := _prompt_panel.size
	_prompt_glyph.global_position = Vector2(
		at.x - 32.0, at.y + (size.y - 26.0) * 0.5
	)


func _build_boss_reward_panel() -> void:
	if get_node_or_null("BossRewardPanel") != null:
		return
	var script := load("res://features/ui/boss_reward_panel.gd") as Script
	if script == null:
		return
	var panel := script.new() as Control
	if panel == null:
		return
	panel.name = "BossRewardPanel"
	add_child(panel)


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	if _player == null:
		return

	_health = _player.get_node("%HealthComponent") as HealthComponent
	_stats = _player.get_node("%StatsComponent") as StatsComponent
	_inventory = _player.get_node("%InventoryComponent") as InventoryComponent
	_equipment = _player.get_node("%EquipmentComponent") as EquipmentComponent

	if _health != null:
		_health.health_changed.connect(_on_health_changed)
		_health.damaged.connect(_on_player_damaged)
		_health.died.connect(_on_player_died)
		_health_bar.max_value = _health.get_max_health()
		_on_health_changed(_health.get_health(), _health.get_max_health())

	if _stats != null:
		_stats.stamina_changed.connect(_on_stamina_changed)
		_stats.mana_changed.connect(_on_memory_changed)
		_stats.silk_changed.connect(_on_silk_changed)
		_stats.anchoring_changed.connect(_on_anchoring_changed)
		_stats.anchor_guard_changed.connect(_on_anchor_guard_changed)
		_stamina_bar.max_value = _stats.get_max_stamina()
		_stamina_bar.value = _stats.get_stamina()
		_memory_bar.max_value = _stats.get_max_memory()
		_memory_bar.value = _stats.get_memory()
		_on_memory_changed(_stats.get_memory(), _stats.get_max_memory())
		_on_silk_changed(_stats.get_silk(), _stats.get_max_silk())
		_on_anchoring_changed(_stats.get_anchoring(), _stats.get_max_anchoring())

	if _inventory != null:
		_inventory.inventory_changed.connect(_refresh_inventory)

	if _equipment != null:
		_equipment.equipment_changed.connect(_refresh_equipment)

	_refresh_equipment()
	_refresh_inventory()


## Number keys drive the four ToolBelt slots. They only work while the player
## is in control, so a menu never consumes a potion behind its own panel.
func _input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING:
		return
	if _inventory_panel.visible:
		return
	if _map_screen != null and _map_screen.visible:
		return
	if _journal != null and _journal.visible:
		return
	if _ledger_shop != null and _ledger_shop.visible:
		return
	if _field_notes != null and _field_notes.visible:
		return
	if _dialogue_window != null and _dialogue_window.visible:
		return
	for index in 4:
		if not event.is_action_pressed("quick_slot_%d" % (index + 1)):
			continue
		if _player != null:
			_player.call("use_quick_slot", index)
		get_viewport().set_input_as_handled()
		return


func _unhandled_input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING:
		return
	# A map or conversation owns the screen while it is open; don't stack the
	# inventory on top.
	if _map_screen != null and _map_screen.visible:
		return
	if _journal != null and _journal.visible:
		return
	if _ledger_shop != null and _ledger_shop.visible:
		return
	if _field_notes != null and _field_notes.visible:
		return
	if _dialogue_window != null and _dialogue_window.visible:
		return
	if not event.is_action_pressed("inventory"):
		return

	toggle_inventory()
	get_viewport().set_input_as_handled()


# --- inventory panel -------------------------------------------------------


func toggle_inventory() -> void:
	if _inventory_panel.visible:
		close_inventory()
	else:
		open_inventory()


func open_inventory() -> void:
	if _player == null:
		return

	UiPause.push(self)
	_inventory_panel.visible = true
	_refresh_inventory()
	_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_inventory() -> void:
	if not _inventory_panel.visible:
		return
	UiPause.pop()
	_inventory_panel.visible = false
	if _player != null:
		_player.set_ui_blocked(false)
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Opens the Ledger, Shop or Skills tab from the inventory's book buttons.
func _open_book_tab(tab_name: String) -> void:
	close_inventory()
	if _ledger_shop != null and _ledger_shop.has_method("open"):
		_ledger_shop.call("open", tab_name)


func _refresh_inventory() -> void:
	if _inventory == null:
		return

	_item_list.clear()
	for stack in _inventory.get_slots():
		var data := stack["data"] as ItemData
		if data == null:
			continue
		var amount := int(stack["amount"])
		var level := int(stack.get("level", 0))
		var suffix := "" if amount <= 1 else " x%d" % amount
		if level > 0:
			suffix += " +%d" % level
		_item_list.add_item(data.display_name + suffix)
		var row := _item_list.item_count - 1
		if data.icon != null:
			_item_list.set_item_icon(row, data.icon)
		_item_list.set_item_metadata(row, data.id)

	_update_action_button()


func _update_action_button() -> void:
	if _drop_button != null:
		_drop_button.disabled = _selected_item_id() == &""
	if _inspect_button != null:
		_inspect_button.disabled = _selected_item_id() == &""
	var data := ItemDatabase.get_item(_selected_item_id())
	if data == null:
		_action_button.text = "Equip"
		_action_button.disabled = true
		return

	_action_button.disabled = false
	if data.is_consumable():
		_action_button.text = "Use"
	elif data.is_equipment():
		if _player != null and _player.is_equipped(data.id):
			_action_button.text = "Unequip"
		else:
			_action_button.text = "Equip"
	else:
		_action_button.text = "Inspect"
		_action_button.disabled = true


func _selected_item_id() -> StringName:
	var selected := _item_list.get_selected_items()
	if selected.is_empty():
		return &""
	return StringName(_item_list.get_item_metadata(selected[0]))


func _on_item_selected(_index: int) -> void:
	_update_action_button()


func _on_action_pressed() -> void:
	var id := _selected_item_id()
	if id == &"" or _player == null:
		return

	var data := ItemDatabase.get_item(id)
	if data == null:
		return

	if data.is_equipment():
		if _player.is_equipped(id):
			_player.try_unequip(id)
		else:
			_player.try_equip(id)
	elif data.is_consumable():
		_player.use_item(id)

	_refresh_inventory()


func _refresh_equipment() -> void:
	if _equipment == null:
		return

	var weapon := _equipment.get_weapon()
	_weapon_label.text = "Unarmed" if weapon == null else weapon.display_name
	if weapon != null:
		var level := _equipment.get_equipped_level(ItemData.EquipSlot.MAIN_HAND)
		if level > 0:
			_weapon_label.text += " +%d" % level

	# The tool belt is a separate slot, so an axe stays in hand while the sword
	# is equipped. Both are shown so the player can see what E will allow.
	var tool := _equipment.get_equipped(ItemData.EquipSlot.TOOL)
	_tool_label.text = "Tools: none" if tool == null else "Tool: %s" % tool.display_name


## A second line under the clock, built in code so the shipped HUD scene keeps
## its layout and unique names. TimeLabel's own text stays the exact clock stamp
## the Phase 3 suite asserts.
func _build_season_label() -> void:
	if _time_label == null or _season_label != null:
		return
	_season_label = Label.new()
	_season_label.name = "SeasonLabel"
	_season_label.unique_name_in_owner = false
	_season_label.anchor_left = 1.0
	_season_label.anchor_right = 1.0
	_season_label.offset_left = -260.0
	_season_label.offset_right = -28.0
	_season_label.offset_top = _time_label.offset_bottom + 2.0
	_season_label.offset_bottom = _season_label.offset_top + 24.0
	_season_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_season_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_season_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_season_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_season_label.add_theme_font_size_override("font_size", 14)
	_season_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.68, 1))
	_season_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_season_label.add_theme_constant_override("shadow_offset_x", 2)
	_season_label.add_theme_constant_override("shadow_offset_y", 2)
	_time_label.get_parent().add_child(_season_label)


func _build_bounty_label() -> void:
	if _bounty_label != null or _time_label == null:
		return
	_bounty_label = Label.new()
	_bounty_label.name = "BountyLabel"
	_bounty_label.anchor_left = 1.0
	_bounty_label.anchor_right = 1.0
	_bounty_label.offset_left = -260.0
	_bounty_label.offset_right = -28.0
	var below := _time_label.offset_bottom + 2.0
	if _season_label != null:
		below = _season_label.offset_bottom + 2.0
	_bounty_label.offset_top = below
	_bounty_label.offset_bottom = below + 24.0
	_bounty_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bounty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bounty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bounty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bounty_label.add_theme_font_size_override("font_size", 15)
	_bounty_label.add_theme_color_override("font_color", Color(0.92, 0.55, 0.45, 1))
	_bounty_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_bounty_label.add_theme_constant_override("shadow_offset_x", 2)
	_bounty_label.add_theme_constant_override("shadow_offset_y", 2)
	_bounty_label.visible = false
	_time_label.get_parent().add_child(_bounty_label)


## Death stops the run. `PlayerCombat` freezes the body; this owns the choice.
func _on_player_died() -> void:
	if _death_screen != null and _death_screen.has_method("show_death"):
		_death_screen.call("show_death")


## The clock advances every frame but the label only redraws twice a second.
## The Ledger word rides along because it is also a slow, qualitative display.
## See the "no per-frame UI" rule in AGENTS.md section 10.2.
func _refresh_clock() -> void:
	# The chosen name is loaded with the save, which happens after the HUD is
	# built, so it is refreshed on the same slow tick as the clock.
	_player_name_label.text = CharacterProfile.get_display_name()
	_time_label.text = WorldClock.get_time_string()
	if _season_label != null:
		_season_label.text = Seasons.describe(WorldClock.get_day())
	if _bounty_label != null:
		var bounty := CrimeLog.get_bounty()
		_bounty_label.visible = bounty > 0
		if bounty > 0:
			_bounty_label.text = "Wanted · %d coin bounty" % bounty
	_ledger_label.text = "Ledger: %s" % Ledger.get_state_word()
	_town_label.text = "Town: %s" % WorldState.get_mood_word()
	_note_ledger_escalation()
	_note_places()
	_refresh_minimap()
	_refresh_mouse_hint()


## The town's mood is a slow, qualitative line like the Ledger's, but it can
## change between clock ticks (a villager's quest turns in), so the record asks
## for a redraw rather than waiting half a second for one.
func _on_town_state_changed() -> void:
	if _town_label != null:
		_town_label.text = "Town: %s" % WorldState.get_mood_word()
	_refresh_crosshair()


## The escalation is the one part of the Ledger the world acts on, so a rise is
## spoken once. Quiet on the way down: relief does not need announcing.
func _note_ledger_escalation() -> void:
	var tier := Ledger.get_escalation()
	if tier == _ledger_tier:
		return
	var rising := tier > _ledger_tier
	_ledger_tier = tier
	if not rising:
		return
	var line := Ledger.get_escalation_line(tier)
	if not line.is_empty():
		_on_notification_requested(line)


## Records where the player stands for the Field Notes checklist. Only the
## continuous town counts by position: interiors place the player near the
## origin, which would falsely tick the market, so they are counted by scene
## instead. The first visit to a place writes one line down, once.
func _note_places() -> void:
	if _player == null or Game.state != Game.State.PLAYING:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return

	if scene.scene_file_path != "res://scenes/town.tscn":
		_note_room(scene)
		return

	for id in ExplorationLog.check(_player.global_position):
		_announce_place(id)


## An interior is entered, not walked into: the scene itself is the proof.
func _note_room(scene: Node) -> void:
	var id := ExplorationLog.note_scene(scene.scene_file_path, scene.name)
	if id.is_empty():
		return
	Events.notification_requested.emit(
		"Field notes: %s" % ExplorationLog.get_room_title(id)
	)


## A first visit to a named place is written down in Field Notes' own voice, so
## the tick arrives with a sentence rather than a bare toast.
func _announce_place(id: StringName) -> void:
	var title := ExplorationLog.get_title(id)
	var line := ExplorationLog.get_line(id)
	if line.is_empty():
		Events.notification_requested.emit("Field notes: %s" % title)
		return
	# A conversation already on screen keeps the screen; the note waits for the
	# next visit instead of stacking two panels on top of each other.
	if _dialogue_window != null and _dialogue_window.visible:
		Events.notification_requested.emit("Field notes: %s" % title)
		return
	Events.dialogue_requested.emit(
		"Field Notes", title, PackedStringArray([line])
	)


## The minimap rides the half-second tick. It hides while a full-screen panel
## owns the screen, so the corner stays quiet during reading.
func _refresh_minimap() -> void:
	if _minimap == null:
		return
	var busy := (
		_inventory_panel.visible
		or (_map_screen != null and _map_screen.visible)
		or (_field_notes != null and _field_notes.visible)
		or (_dialogue_window != null and _dialogue_window.visible)
	)
	_minimap.visible = _player != null and Game.state == Game.State.PLAYING and not busy
	if not _minimap.visible or _player == null:
		return
	_minimap.call("refresh_view", _player.global_position, _player.global_rotation.y)


# --- event handlers --------------------------------------------------------


func _get_action_key_label(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "?"

	var event := events[0]
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode
		if code == 0:
			code = key.keycode
		return OS.get_keycode_string(code)
	if event is InputEventJoypadButton:
		return _joy_glyph((event as InputEventJoypadButton).button_index)
	if event is InputEventMouseButton:
		var index := (event as InputEventMouseButton).button_index
		return "LMB" if index == MOUSE_BUTTON_LEFT else "RMB"
	if event is InputEventJoypadMotion:
		var axis := (event as InputEventJoypadMotion).axis
		return "RT" if axis == JOY_AXIS_TRIGGER_RIGHT else "LT"
	return "?"


## Short controller glyph names, so prompts read "X" or "RT" instead of "?".
func _joy_glyph(index: int) -> String:
	match index:
		JOY_BUTTON_A:
			return "A"
		JOY_BUTTON_B:
			return "B"
		JOY_BUTTON_X:
			return "X"
		JOY_BUTTON_Y:
			return "Y"
		JOY_BUTTON_START:
			return "Menu"
		JOY_BUTTON_BACK:
			return "View"
		JOY_BUTTON_LEFT_SHOULDER:
			return "LB"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "RB"
	return "Pad"


func _on_interaction_prompt_changed(text: String) -> void:
	if text.is_empty():
		_prompt_panel.visible = false
		if _prompt_glyph != null:
			_prompt_glyph.visible = false
		if _prompt_second_panel != null:
			_prompt_second_panel.visible = false
		return

	# The target joins its second verb with a separator; show each verb with its
	# own key or glyph.
	var primary := text
	var second := ""
	var split := text.find(SECOND_SEPARATOR)
	if split >= 0:
		primary = text.substr(0, split)
		second = text.substr(split + SECOND_SEPARATOR.length()).strip_edges()

	var glyph: Texture2D = null
	if not Input.get_connected_joypads().is_empty():
		glyph = ControllerGlyphs.for_action(&"interact")

	if glyph != null and _prompt_glyph != null:
		_prompt_label.text = primary
		_prompt_glyph.texture = glyph
		_prompt_glyph.visible = true
		call_deferred("_place_prompt_glyph")
	else:
		_prompt_label.text = "[%s] %s" % [_interact_key, primary]
		if _prompt_glyph != null:
			_prompt_glyph.visible = false

	_prompt_panel.visible = true
	_show_secondary_prompt(second)


## Renders the second verb (right-click / the `block` action) with its own glyph
## when a pad is connected. Without a pad the bracketed key name from the
## interaction component is already correct, so it is shown unchanged.
func _show_secondary_prompt(second: String) -> void:
	if _prompt_second_panel == null:
		return
	if second.is_empty():
		_prompt_second_panel.visible = false
		return

	var glyph: Texture2D = null
	if not Input.get_connected_joypads().is_empty():
		glyph = ControllerGlyphs.for_action(&"block")

	var body := second
	if glyph != null:
		# Strip the "[Right Click] " prefix; the glyph replaces it.
		if body.begins_with("["):
			var close := body.find("]")
			if close > 0:
				body = body.substr(close + 1).strip_edges()
		_prompt_second_glyph.texture = glyph
		_prompt_second_glyph.visible = true
	else:
		_prompt_second_glyph.visible = false

	_prompt_second_label.text = body
	_prompt_second_panel.visible = true
	call_deferred("_place_secondary_prompt")


func _on_notification_requested(text: String) -> void:
	# Toasts carry most quest, combat and exploration prose. One lookup here
	# covers every producer without changing the Events signal.
	_toast_label.text = LocaleText.translate(text)
	_toast_label.modulate.a = 1.0

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()

	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.5)


func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "Health %d / %d" % [roundi(current), roundi(maximum)]


func _on_stamina_changed(current: float, maximum: float) -> void:
	_stamina_bar.max_value = maximum
	_stamina_bar.value = current


func _on_memory_changed(current: float, maximum: float) -> void:
	_memory_bar.max_value = maximum
	_memory_bar.value = current
	_memory_label.text = "Memory %d / %d" % [roundi(current), roundi(maximum)]


func _on_silk_changed(current: float, _maximum: float) -> void:
	_silk_label.text = "Silk %d" % roundi(current)


func _on_anchoring_changed(_current: int, _maximum: int) -> void:
	_render_anchors()


## The Anchors row names the held state too, so a player can tell a spent tooth
## from one that is still working. The count itself stays owned by the stats.
func _on_anchor_guard_changed(active: bool) -> void:
	_anchor_held = active
	_render_anchors()


func _render_anchors() -> void:
	if _stats == null:
		return
	var text := "Anchors %d/%d" % [
		_stats.get_anchoring(), _stats.get_max_anchoring()
	]
	if _anchor_held:
		text += " (held)"
	_anchor_label.text = text


func _on_player_damaged(_amount: float) -> void:
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()

	_health_bar.modulate = Color(1.0, 0.45, 0.45)
	_damage_tween = create_tween()
	_damage_tween.tween_property(_health_bar, "modulate", Color.WHITE, 0.45)


func _on_game_state_changed(_previous_state: int, current_state: int) -> void:
	if current_state != Game.State.PLAYING:
		_prompt_panel.visible = false
		if _prompt_second_panel != null:
			_prompt_second_panel.visible = false
		if _inventory_panel.visible:
			close_inventory()
	_refresh_mouse_hint()


## Shown only when gameplay owns input but the OS cursor is still free. On the
## Web build the browser needs a user gesture before pointer lock, so this tells
## the player to click once; it disappears as soon as capture succeeds.
func _build_mouse_hint() -> void:
	_mouse_hint = Label.new()
	_mouse_hint.name = "MouseCaptureHint"
	_mouse_hint.text = "Click to capture the mouse"
	_mouse_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mouse_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mouse_hint.set_anchors_preset(Control.PRESET_CENTER)
	_mouse_hint.offset_left = -190.0
	_mouse_hint.offset_right = 190.0
	_mouse_hint.offset_top = 38.0
	_mouse_hint.offset_bottom = 72.0
	_mouse_hint.add_theme_font_size_override("font_size", 18)
	_mouse_hint.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65, 0.95))
	_mouse_hint.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.9))
	_mouse_hint.add_theme_constant_override("outline_size", 6)
	_mouse_hint.visible = false
	add_child(_mouse_hint)


func _refresh_mouse_hint() -> void:
	if _mouse_hint == null:
		return
	var blocked := _player != null and _player.is_ui_blocked()
	_mouse_hint.visible = (
		Game.state == Game.State.PLAYING
		and not blocked
		and not UiPause.is_active()
		and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	)


func _on_camera_mode_changed(is_first_person: bool) -> void:
	# In third person the player's body sits between the camera and the
	# crosshair, so the crosshair is hidden unless an original Gun upgrade asks
	# for a readable reticle. The interaction prompt still shows what is found.
	_crosshair_first_person = is_first_person
	_refresh_crosshair()


func _refresh_crosshair() -> void:
	var scope := GunUpgrades.has_upgrade(GunUpgrades.SCOPE)
	var crosshair_upgrade := GunUpgrades.has_upgrade(GunUpgrades.CROSSHAIR)
	_crosshair.visible = _crosshair_first_person or scope or crosshair_upgrade
	var mark := _crosshair.get_node_or_null("Mark") as Label
	if mark == null:
		return
	if scope:
		mark.text = "[+]"
	elif crosshair_upgrade:
		mark.text = "+"
	else:
		mark.text = "+"
	if scope or crosshair_upgrade:
		mark.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55, 0.92))
	else:
		mark.add_theme_color_override("font_color", Color(1, 1, 1, 0.72))
