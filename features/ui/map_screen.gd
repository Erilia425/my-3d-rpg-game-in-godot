extends Control
## Full-screen storybook map of Mycelgrove Hollow, toggled with the `map` action.
##
## The screen is a child of the HUD, so every gameplay scene gets it for free.
## While it is open the player is UI-blocked and the mouse is released, exactly
## like the inventory panel. See AGENTS.md sections 6 and 7.
##
## The two outlying villages are drawn as storybook cards along the edge of the
## map they lie beyond. Their names, moods, symbols, and colours come from
## `TownRealm.VILLAGES`, so the map and the world can never disagree.

## The town generator maps the reference image with
## `x = (px - 656) * 0.14` and `z = (py - 600) * 0.14`, so these invert it.
const TOWN_SCENE := "res://scenes/town.tscn"
const MAP_CENTER := Vector2(656.0, 600.0)
const MAP_SCALE := 0.14
## How close the player must be to a village centre for its card to light up.
const VILLAGE_REACH := 60.0

@onready var _image: TextureRect = %MapImage
@onready var _marker: Label = %YouAreHere
@onready var _location: Label = %Location

var _player: PlayerController
## Village name -> its card on the map.
var _cards: Dictionary = {}
## Village name -> its "Travel here" button.
var _travel_buttons: Dictionary = {}
var _travel_panel: PanelContainer
var _travel_list: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	Events.game_state_changed.connect(_on_game_state_changed)


func _input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING and not visible:
		return
	if _dialogue_is_open():
		return

	if event.is_action_pressed("map"):
		toggle()
		get_viewport().set_input_as_handled()
		return

	# Escape closes the map instead of opening the pause menu while it is up.
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	if _dialogue_is_open():
		return

	_player = get_tree().get_first_node_in_group("player") as PlayerController
	_put_inventory_away()
	UiPause.push(self)
	visible = true
	if is_instance_valid(_player):
		_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_record_visit()
	_record_current_location()
	_record_world_locations()
	_build_cards()
	_build_location_list()
	_refresh_marker()


func close() -> void:
	if not visible:
		return
	UiPause.pop()
	visible = false
	if is_instance_valid(_player):
		_player.set_ui_blocked(false)
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return visible


## Marks the player on the town map. Other scenes (the room, interiors) don't
## share this map, so the tag hides there. It also hides once the player walks
## beyond the map's edges: past that point the town plan no longer covers the
## ground, and the village card is the useful readout instead.
func _refresh_marker() -> void:
	_marker.visible = false
	await get_tree().process_frame

	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != TOWN_SCENE:
		return
	if not is_instance_valid(_player) or _image.texture == null or _image.size.x <= 0.0:
		return

	var here := _player.global_position
	var reach := _image.size * 0.5 * MAP_SCALE
	if absf(here.x) > reach.x or absf(here.z) > reach.y:
		# The map no longer covers the ground underfoot, so the village card and
		# the footer carry the location instead of the "You are here" tag.
		_highlight_nearest_village(here)
		return

	var size := _image.texture.get_size()
	var px := MAP_CENTER.x + here.x / MAP_SCALE
	var py := MAP_CENTER.y + here.z / MAP_SCALE
	var at := Vector2(px / size.x, py / size.y) * _image.size
	_marker.position = at - Vector2(0.0, 18.0)
	_marker.visible = true

	_highlight_nearest_village(here)


## Builds one storybook card per outlying village, anchored to the edge of the
## map it lies beyond. Cards are built once and reused, because the map can be
## opened and closed all session.
func _build_cards() -> void:
	await get_tree().process_frame
	if not is_instance_valid(_image):
		return

	if _cards.is_empty():
		for definition in TownRealm.VILLAGES:
			_add_card(definition)
	_layout_cards()
	_refresh_travel()


## A notebook panel lists places the player has actually found. The town's
## smaller villages stay on their storybook cards; local landmarks, interiors,
## and caves are listed here as they are discovered.
func _build_location_list() -> void:
	if _travel_panel == null:
		_travel_panel = PanelContainer.new()
		_travel_panel.name = "KnownPlaces"
		_travel_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_travel_panel.anchor_left = 1.0
		_travel_panel.anchor_right = 1.0
		_travel_panel.anchor_bottom = 1.0
		_travel_panel.offset_left = -354.0
		_travel_panel.offset_right = -18.0
		_travel_panel.offset_top = 18.0
		_travel_panel.offset_bottom = -78.0
		_travel_panel.add_theme_stylebox_override("panel", _places_panel_style())
		add_child(_travel_panel)

		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 6)
		_travel_panel.add_child(stack)

		var title := Label.new()
		title.text = "Map Destinations"
		title.add_theme_font_size_override("font_size", 20)
		title.add_theme_color_override("font_color", Color(0.96, 0.87, 0.66))
		stack.add_child(title)

		var note := Label.new()
		note.text = "Find each place to unlock its travel marker."
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 12)
		note.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
		stack.add_child(note)

		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		stack.add_child(scroll)

		_travel_list = VBoxContainer.new()
		_travel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_travel_list.add_theme_constant_override("separation", 4)
		scroll.add_child(_travel_list)

	for child in _travel_list.get_children():
		_travel_list.remove_child(child)
		child.queue_free()

	var added := 0
	for definition in ExplorationLog.AREAS:
		var id: StringName = definition["id"]
		# These two towns already have larger cards on the map edge.
		if id == &"place.ashfall" or id == &"place.thornridge":
			continue
		_add_location_button({
			"kind": "area",
			"id": id,
			"title": String(definition["title"]),
			"scene_path": TOWN_SCENE,
			"centre": definition["centre"],
			"unlocked": ExplorationLog.has(id),
		})
		added += 1

	for destination in ExplorationLog.get_travel_destinations():
		_add_location_button({
			"kind": "scene",
			"id": destination["id"],
			"title": destination["title"],
			"scene_path": destination["scene_path"],
		})
		added += 1

	_add_world_location_groups()
	added += 1

	if added == 0:
		var empty := Label.new()
		empty.text = "Walk to a landmark or enter a place to add it here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
		_travel_list.add_child(empty)


## All planned locations, grouped so the player is not given a single long
## list. Undiscovered markers are question marks with no total revealed.
func _add_world_location_groups() -> void:
	for category in [
		WorldLocations.Category.SETTLEMENT,
		WorldLocations.Category.WILDERNESS,
		WorldLocations.Category.LANDMARK,
		WorldLocations.Category.CROSSING,
		WorldLocations.Category.SPECIAL,
		WorldLocations.Category.VILLAGE,
	]:
		var heading := Label.new()
		heading.text = String(WorldLocations.CATEGORY_TITLES[category])
		heading.add_theme_font_size_override("font_size", 13)
		heading.add_theme_color_override("font_color", Color(0.86, 0.78, 0.6))
		_travel_list.add_child(heading)

		for entry in WorldLocations.get_by_category(category):
			var id: StringName = entry["id"]
			var known := WorldLocations.is_discovered(id)
			var button := Button.new()
			button.custom_minimum_size.y = 34.0
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.add_theme_font_size_override("font_size", 13)
			button.text = String(entry["title"]) if known else "???"
			var scene_path := WorldLocations.travel_scene(id)
			# Towns already have their own large cards; do not make a second
			# travel button that would land at the wrong point in town.
			if known and not scene_path.is_empty() and scene_path != TOWN_SCENE:
				button.pressed.connect(_travel_to_location.bind({
					"kind": "area",
					"id": id,
					"title": String(entry["title"]),
					"scene_path": scene_path,
					"centre": Vector2.ZERO,
					"unlocked": true,
				}))
			else:
				button.disabled = true
				if known:
					if scene_path == TOWN_SCENE:
						button.text += "  ·  use village card"
					else:
						button.text += "  ·  story place"
			_travel_list.add_child(button)


func _add_location_button(destination: Dictionary) -> void:
	var button := Button.new()
	button.custom_minimum_size.y = 38.0
	button.text = String(destination["title"])
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(_travel_to_location.bind(destination))
	var current_scene := get_tree().current_scene
	if destination["kind"] == "area" and not bool(destination["unlocked"]):
		button.text += "  ·  Find it first"
		button.disabled = true
	elif destination["kind"] == "scene" and current_scene != null \
			and current_scene.scene_file_path == String(destination["scene_path"]):
		button.text += "  ·  You are here"
		button.disabled = true
	elif destination["kind"] == "area" and current_scene != null \
			and current_scene.scene_file_path == TOWN_SCENE and is_instance_valid(_player):
		var centre: Vector2 = destination["centre"]
		var radius := 0.0
		for definition in ExplorationLog.AREAS:
			if definition["id"] == destination["id"]:
				radius = float(definition["radius"])
				break
		var here := Vector2(_player.global_position.x, _player.global_position.z)
		if here.distance_to(centre) <= radius:
			button.text += "  ·  You are here"
			button.disabled = true
	_travel_list.add_child(button)


func _places_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.09, 0.07, 0.96)
	style.border_color = Color(0.5, 0.4, 0.26, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style


func _add_card(definition: Dictionary) -> void:
	var card := PanelContainer.new()
	card.name = "%sCard" % definition["name"]
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _card_style(definition))
	_image.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)

	var title := Label.new()
	title.text = String(definition["name"])
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	box.add_child(title)

	var mood := Label.new()
	mood.text = String(definition["mood"])
	mood.add_theme_font_size_override("font_size", 12)
	mood.add_theme_color_override("font_color", Color(0.72, 0.65, 0.52))
	box.add_child(mood)

	var symbol := Label.new()
	symbol.text = String(definition["symbol"])
	symbol.add_theme_font_size_override("font_size", 12)
	symbol.add_theme_color_override("font_color", Color(0.86, 0.81, 0.68))
	symbol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	symbol.custom_minimum_size = Vector2(196.0, 0.0)
	box.add_child(symbol)

	var swatches := HBoxContainer.new()
	swatches.add_theme_constant_override("separation", 3)
	for color in definition["swatches"]:
		var chip := ColorRect.new()
		chip.color = color
		chip.custom_minimum_size = Vector2(20.0, 13.0)
		swatches.add_child(chip)
	box.add_child(swatches)

	# Fast travel. The button is built with the card but only becomes usable
	# once the player has stood in the village at least once, so the map cannot
	# skip the walk the first time.
	var travel := Button.new()
	travel.name = "TravelButton"
	travel.text = "Travel here"
	travel.add_theme_font_size_override("font_size", 13)
	travel.pressed.connect(_travel_to.bind(definition))
	box.add_child(travel)
	_travel_buttons[definition["name"]] = travel

	_cards[definition["name"]] = card


func _layout_cards() -> void:
	await get_tree().process_frame
	var size := _image.size
	for definition in TownRealm.VILLAGES:
		var card := _cards.get(definition["name"]) as Control
		if card == null:
			continue
		var wanted := card.get_combined_minimum_size()
		match String(definition["edge"]):
			"north":
				card.position = Vector2((size.x - wanted.x) * 0.5, 10.0)
			"south":
				card.position = Vector2((size.x - wanted.x) * 0.5, size.y - wanted.y - 10.0)
			"east":
				card.position = Vector2(size.x - wanted.x - 10.0, (size.y - wanted.y) * 0.5)
			_:
				card.position = Vector2(10.0, (size.y - wanted.y) * 0.5)


func _card_style(definition: Dictionary) -> StyleBoxFlat:
	var swatches: Array = definition["swatches"]
	var made := StyleBoxFlat.new()
	made.bg_color = Color(0.1, 0.09, 0.07, 0.92)
	made.border_color = swatches[1]
	made.set_border_width_all(2)
	made.set_corner_radius_all(4)
	made.content_margin_left = 10.0
	made.content_margin_right = 10.0
	made.content_margin_top = 7.0
	made.content_margin_bottom = 7.0
	made.shadow_color = Color(0.02, 0.015, 0.01, 0.6)
	made.shadow_size = 6
	return made


## Lights the card of the village the player is standing in and writes the
## name into the footer.
func _highlight_nearest_village(here: Vector3) -> void:
	var nearest := ""
	var best := VILLAGE_REACH
	for definition in TownRealm.VILLAGES:
		var centre: Vector2 = definition["centre"]
		var distance := Vector2(here.x, here.z).distance_to(centre)
		if distance < best:
			best = distance
			nearest = String(definition["name"])

	for key in _cards:
		var card := _cards[key] as Control
		if card != null:
			card.modulate = Color(1, 1, 1, 1) if key == nearest else Color(1, 1, 1, 0.72)
	var area_name := ""
	var area_distance := INF
	for area in ExplorationLog.AREAS:
		var centre: Vector2 = area["centre"]
		var distance := Vector2(here.x, here.z).distance_to(centre)
		if distance <= float(area["radius"]) and distance < area_distance:
			area_distance = distance
			area_name = String(area["title"])
	_set_location(nearest if not nearest.is_empty() else area_name)


func _set_location(village: String) -> void:
	if _location != null:
		_location.text = "Mycelgrove Hollow" if village.is_empty() else village


## Visiting a village on foot is what teaches the map to send you back. The
## flag is stored in `QuestLog` so it rides along in the save file with the
## rest of the world state.
func _record_visit() -> void:
	var realm := _town_realm()
	if realm == null or not is_instance_valid(_player):
		return

	var here := Vector2(_player.global_position.x, _player.global_position.z)
	for definition in TownRealm.VILLAGES:
		var centre: Vector2 = definition["centre"]
		if here.distance_to(centre) > VILLAGE_REACH:
			continue
		if QuestLog.set_flag(_visit_flag(definition["kind"])):
			Events.notification_requested.emit(
				"Map: %s added to fast travel" % definition["name"]
			)


## Reaching a village, landmark or interior also discovers its world marker.
## Planned locations with no scene are discovered only by lore notes.
func _record_world_locations() -> void:
	var scene := get_tree().current_scene
	if scene == null or not is_instance_valid(_player):
		return
	if scene.scene_file_path == TOWN_SCENE:
		var here := Vector2(_player.global_position.x, _player.global_position.z)
		for definition in TownRealm.VILLAGES:
			if here.distance_to(Vector2(definition["centre"])) > VILLAGE_REACH:
				continue
			var kind := StringName(definition["kind"])
			var id := StringName("loc.%s" % String(kind))
			if not WorldLocations.find(id).is_empty():
				WorldLocations.discover(id)
		for area_id in ExplorationLog.check(_player.global_position):
			var area := String(StringName(area_id))
			if area.begins_with("place."):
				_discover_village_marker(StringName("loc.village_%s" % area.trim_prefix("place.")))
		return
	var scene_id := ExplorationLog.note_scene(scene.scene_file_path, scene.name)
	if not scene_id.is_empty():
		WorldLocations.discover(StringName("loc.scene_%s" % String(scene_id)))


func _discover_village_marker(id: StringName) -> void:
	# Only the village markers that actually exist are revealed by walking.
	if not WorldLocations.find(id).is_empty():
		WorldLocations.discover(id)


func _record_current_location() -> void:
	if not is_instance_valid(_player):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene.scene_file_path == TOWN_SCENE:
		for area_id in ExplorationLog.check(_player.global_position):
			var title := ExplorationLog.get_title(area_id)
			if not title.is_empty():
				Events.notification_requested.emit("Map: %s added to fast travel" % title)
		return
	var scene_id := ExplorationLog.note_scene(scene.scene_file_path, scene.name)
	if not scene_id.is_empty():
		Events.notification_requested.emit(
			"Map: %s added to fast travel" % ExplorationLog.get_room_title(scene_id)
		)


func _visit_flag(village_kind: StringName) -> StringName:
	return StringName("visited.%s" % village_kind)


## Updates the three travel buttons from the current scene and the visited
## flags. Travel between the continuous town and discovered scenes uses the
## existing scene router, carrying the current saveable world state.
func _refresh_travel() -> void:
	var scene := get_tree().current_scene
	var in_town := scene != null and scene.scene_file_path == TOWN_SCENE
	var here := Vector2.INF
	if is_instance_valid(_player):
		here = Vector2(_player.global_position.x, _player.global_position.z)

	for definition in TownRealm.VILLAGES:
		var button := _travel_buttons.get(definition["name"]) as Button
		if button == null:
			continue

		var centre: Vector2 = definition["centre"]
		var visited := QuestLog.has_flag(_visit_flag(definition["kind"]))
		var near := in_town and here != Vector2.INF \
			and here.distance_to(centre) <= VILLAGE_REACH

		button.visible = true
		button.disabled = not visited or near
		if near:
			button.text = "You are here"
		elif not visited:
			button.text = "Travel (visit first)"
		else:
			button.text = "Travel here"


## Same-scene teleport: the village is already part of the town scene, so this
## moves the body through `PlayerController.teleport_to()` instead of loading
## anything. The map closes first so the player regains the mouse.
func _travel_to(definition: Dictionary) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as PlayerController
	if not is_instance_valid(_player):
		return

	var kind: StringName = definition["kind"]
	var at := TownRealm.arrival_for(kind)
	if at == Vector3.ZERO:
		return

	QuestLog.set_flag(_visit_flag(kind))
	_travel_to_town_position(at, String(definition["name"]))


func _travel_to_location(destination: Dictionary) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as PlayerController
	if not is_instance_valid(_player):
		return
	if String(destination["kind"]) == "area":
		var centre: Vector2 = destination["centre"]
		_travel_to_town_position(Vector3(centre.x, 0.2, centre.y), String(destination["title"]))
		return
	var path := String(destination["scene_path"])
	if not ResourceLoader.exists(path):
		return
	var return_position := _player.global_position
	var return_yaw := _player.rotation.y
	close()
	Game.enter_interior(path, return_position, return_yaw)
	Events.notification_requested.emit("Travelling to %s" % String(destination["title"]))


func _travel_to_town_position(at: Vector3, title: String) -> void:
	if not is_instance_valid(_player):
		return
	close()
	var scene := get_tree().current_scene
	var town_loaded := scene != null and scene.scene_file_path == TOWN_SCENE
	if not town_loaded:
		# The town can also be embedded as a child of another scene (a tool
		# scene or a smoke test). Replacing the current scene there would free
		# the host mid-coroutine, so teleport inside the loaded town instead.
		town_loaded = get_tree().get_first_node_in_group(&"town_realm") != null
	if town_loaded:
		_player.teleport_to(at)
		Events.notification_requested.emit("Travelled to %s" % title)
		return
	Game.travel_to(TOWN_SCENE, at)
	Events.notification_requested.emit("Travelling to %s" % title)


func _town_realm() -> TownRealm:
	return get_tree().get_first_node_in_group(&"town_realm") as TownRealm


func _dialogue_is_open() -> bool:
	var window := get_parent().get_node_or_null("DialogueWindow") as Control
	return window != null and window.visible


func _put_inventory_away() -> void:
	var hud := get_parent()
	if hud != null and hud.has_method("close_inventory"):
		get_parent().call("close_inventory")


func _on_game_state_changed(_previous_state: int, current_state: int) -> void:
	if current_state != Game.State.PLAYING and visible:
		close()
