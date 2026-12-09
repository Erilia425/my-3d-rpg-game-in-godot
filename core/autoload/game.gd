extends Node
## Owns the high-level game state, pause behavior, saving, and scene travel.
##
## States: BOOT -> MAIN_MENU -> PLAYING <-> PAUSED.
## See AGENTS.md sections 4.4, 4.6, and 8.

enum State {
	BOOT,
	MAIN_MENU,
	PLAYING,
	PAUSED,
}

## A new game starts in Rowan's own house. The old test room is still here and
## reachable as a back room of the house, so nothing from it was removed.
const TEST_ROOM := "res://features/world/interiors/rooms/rowans_house.tscn"
const LEGACY_TEST_ROOM := "res://scenes/test_room.tscn"

## Key inside the save's `world` block. The return point is not a saveable
## object, so it rides next to the clock.
const DOOR_RETURN_KEY := "door_return"

## Slot 0 is the player's manual/quicksave slot. Slot 1 is reserved for the
## autosave, so autosaving can never overwrite a deliberate save. Slots 2-5 are
## extra manual slots chosen in the pause menu.
const MANUAL_SLOT := 0
const AUTOSAVE_SLOT := 1
const MANUAL_SLOTS: Array[int] = [0, 2, 3, 4, 5]
const SAVE_SLOTS: Array[int] = [0, 1, 2, 3, 4, 5]

## Must match `PlayerController.SAVE_ID`. Kept here so core code does not have
## to reach into a feature class.
const PLAYER_ENTRY_ID := "player"

var state: State = State.BOOT
## Slot the running session was loaded from. -1 after a brand-new game.
var current_slot: int = -1
## Set only by new_game(). The door intro in Rowan's house consumes it, so a
## loaded game or a later visit never replays the first evening.
var pending_intro: bool = false

## Saveable state that outlives a single scene: doors and chests you opened in
## the room must still be open when you come back to the town. Scene loads merge
## into this dictionary, and every save is a snapshot of it.
var world_state: Dictionary = {}

## Where to put the player when they leave the interior they are in.
## `{"scene": String, "position": [x, y, z]}`; empty when outdoors.
## Stored in the save so a save made indoors still knows its doorstep.
var _door_return: Dictionary = {}
## `enter_interior()` sets a doorstep immediately before its scene travel. Other
## scene changes leave that doorstep behind, so discard it on the next travel.
var _preserve_door_return_on_next_travel := false

var _suppress_autosave := false
## Last world day seen, so `day_changed` fires once per midnight instead of
## every frame.
var _last_day: int = WorldClock.START_DAY


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SceneRouter.scene_changed.connect(_on_scene_changed)
	set_state(State.BOOT)


## Game time only moves while the player is actually playing. `Game` runs with
## PROCESS_MODE_ALWAYS so it can handle the pause key, which is why the state
## check is here rather than relying on the pause tree.
func _process(delta: float) -> void:
	if state == State.PLAYING:
		WorldClock.advance(delta)
		var today := WorldClock.get_day()
		if today != _last_day:
			_last_day = today
			Events.day_changed.emit(today)


func set_state(new_state: State) -> void:
	if new_state == state:
		return

	var previous := state
	state = new_state
	# A scene change or return to menu must never leave a menu's soft-pause
	# stuck on. `UiPause` also remembers that the real pause menu keeps the
	# tree paused while the game state is PAUSED.
	UiPause.reset()

	match state:
		State.PLAYING:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		State.PAUSED:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		State.MAIN_MENU, State.BOOT:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	Events.game_state_changed.emit(int(previous), int(state))


func get_state_name() -> StringName:
	match state:
		State.BOOT:
			return &"BOOT"
		State.MAIN_MENU:
			return &"MAIN_MENU"
		State.PLAYING:
			return &"PLAYING"
		State.PAUSED:
			return &"PAUSED"
	return &"UNKNOWN"


# --- sessions --------------------------------------------------------------


func new_game(slot: int = MANUAL_SLOT) -> void:
	current_slot = slot
	pending_intro = true
	WorldClock.reset()
	_last_day = WorldClock.get_day()
	QuestLog.reset()
	QuestLog.clear_dynamic_summaries()
	DiscoveryLog.reset()
	LoreDatabase.reset()
	WorldLocations.reset()
	FishingLog.reset()
	Progression.reset()
	Ledger.reset()
	WorldMap.reset()
	ExplorationLog.reset()
	MovementStats.reset()
	CaveHunt.reset()
	BossRewards.reset()
	WorldState.reset()
	world_state.clear()
	_door_return.clear()
	UiPause.reset()
	set_state(State.PLAYING)
	SceneRouter.goto_scene(TEST_ROOM, true)


## Picks the newest readable save across the known slots. Stamps are ISO 8601,
## so comparing them as strings is enough.
func newest_slot(slots: Array = SAVE_SLOTS) -> int:
	var best := -1
	var best_stamp := ""

	for slot in slots:
		var index := int(slot)
		var stamp := SaveManager.get_saved_at(index)
		if stamp.is_empty():
			continue
		if best < 0 or stamp > best_stamp:
			best = index
			best_stamp = stamp

	return best


func has_any_save(slots: Array = SAVE_SLOTS) -> bool:
	return newest_slot(slots) >= 0


## Loads whichever slot changed most recently (manual or autosave).
func continue_game() -> bool:
	var slot := newest_slot()
	if slot < 0:
		return false
	load_game(slot)
	return true


# --- saving ----------------------------------------------------------------


## Snapshots the live scene into `world_state`, then writes that dictionary.
func save_game(slot: int = MANUAL_SLOT) -> bool:
	world_state.merge(SaveManager.collect_saveables(), true)
	return SaveManager.write_save_dict(slot, SaveManager.build_save_dict(world_state, _door_return_extra()))


func autosave() -> bool:
	if state != State.PLAYING:
		return false
	var ok := save_game(AUTOSAVE_SLOT)
	if ok:
		Events.notification_requested.emit("Autosaved")
	return ok


func quick_save() -> bool:
	if state != State.PLAYING:
		return false
	var ok := save_game(MANUAL_SLOT)
	Events.notification_requested.emit("Quicksaved" if ok else "Quicksave failed")
	return ok


## Starts loading the newest save. Returns false when there is nothing to load;
## the load itself continues asynchronously on this autoload.
func quick_load() -> bool:
	if state != State.PLAYING:
		return false
	var slot := newest_slot()
	if slot < 0:
		Events.notification_requested.emit("No save to load")
		return false
	load_game(slot)
	return true


## Reads the slot, swaps to the scene it was saved in, and then applies the
## data. Returns false only when the slot cannot be read; the scene change is
## asynchronous, so callers that need to act afterwards should `await` it.
func load_game(slot: int = MANUAL_SLOT) -> bool:
	var data := SaveManager.read_slot(slot)
	if data.is_empty():
		return false

	var scene_path := String(data.get("scene", TEST_ROOM))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("Game: save in slot %d points at a missing scene; using the test room." % slot)
		scene_path = TEST_ROOM
	# An older build autosaved while the final-ending screen was open. That is
	# not a playable place, so Continue must come home instead of reopening it.
	if scene_path.ends_with("final_ending.tscn"):
		scene_path = TEST_ROOM
		data.erase("saveables")
		world_state.clear()

	current_slot = slot
	world_state = (data.get("saveables", {}) as Dictionary).duplicate(true)
	_door_return = _read_door_return(data)

	set_state(State.PLAYING)
	_suppress_autosave = true
	await SceneRouter.goto_scene(scene_path, true)
	SaveManager.apply_save(data)
	_suppress_autosave = false
	_last_day = WorldClock.get_day()
	return true


# --- travel ----------------------------------------------------------------


## Moves the player to another scene, carrying health, inventory, equipment,
## world time, and the state of every object seen so far.
##
## `spawn_position` is where the player appears in the destination; the position
## they left is deliberately not carried over. `spawn_yaw` turns them on arrival
## and is applied before the arrival snapshot, so the autosave remembers the
## facing. Callers should not `await` this from the scene about to be replaced.
func travel_to(scene_path: String, spawn_position: Variant = null, spawn_yaw: Variant = null) -> bool:
	if state != State.PLAYING:
		return false
	if SceneRouter.is_transitioning():
		return false
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("Game: travel target not found: %s" % scene_path)
		return false
	if _preserve_door_return_on_next_travel:
		_preserve_door_return_on_next_travel = false
	else:
		_door_return.clear()

	world_state.merge(SaveManager.collect_saveables(), true)
	var player_entry: Dictionary = world_state.get(PLAYER_ENTRY_ID, {})
	player_entry.erase("position")
	player_entry.erase("yaw")
	player_entry.erase("pitch")
	world_state[PLAYER_ENTRY_ID] = player_entry

	_suppress_autosave = true
	await SceneRouter.goto_scene(scene_path, true)

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		if spawn_position is Vector3:
			player.global_position = spawn_position
		if spawn_yaw is float:
			player.rotation.y = spawn_yaw

	# Restore the carried state *before* reading the arrival entry. The new scene
	# spawns a brand-new player with an empty inventory, so collecting first and
	# then applying would overwrite the bag we brought from the previous scene.
	SaveManager.apply_save(_transient_save())

	# Record the arrival point, otherwise the autosave written just below would
	# remember the *previous* scene's coordinates (they were erased above) and a
	# quick load would drop the player at the scene default. Only the player
	# entry is refreshed; chest and door state from earlier scenes is kept.
	# This runs after apply_save, so it records the restored inventory too.
	var arrival := SaveManager.collect_saveables()
	if arrival.has(PLAYER_ENTRY_ID):
		world_state[PLAYER_ENTRY_ID] = arrival[PLAYER_ENTRY_ID]

	_suppress_autosave = false
	autosave()
	return true


func _transient_save() -> Dictionary:
	var world := {
		"character": CharacterProfile.save_data(),
		"time": WorldClock.save_data(),
		"quests": QuestLog.save_data(),
		"discoveries": DiscoveryLog.save_data(),
		"lore": LoreDatabase.save_data(),
		"locations": WorldLocations.save_data(),
		"progression": Progression.save_data(),
		"ledger": Ledger.save_data(),
		"map": WorldMap.save_data(),
		"exploration": ExplorationLog.save_data(),
		"movement": MovementStats.save_data(),
		"hunt": CaveHunt.save_data(),
		"state": WorldState.save_data(),
	}
	world.merge(_door_return_extra(), true)
	return {
		"version": SaveManager.SAVE_VERSION,
		"world": world,
		"saveables": world_state,
	}


# --- interiors -------------------------------------------------------------


## Records the player's current scene and position, then loads an interior.
##
## `return_position` is where `exit_interior()` will put the player. The caller
## (an `AreaGate` in `interior` mode) supplies a point just *outside* its own
## volume, so arriving back cannot immediately re-enter the door. `return_yaw`
## turns the player to face away from that door on the way out.
func enter_interior(scene_path: String, return_position: Vector3, return_yaw: float = 0.0) -> bool:
	if state != State.PLAYING or SceneRouter.is_transitioning():
		return false
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("Game: interior scene not found: %s" % scene_path)
		return false

	var from := _current_scene_path()
	if from.is_empty():
		push_warning("Game: cannot record a doorstep outside a saved scene")
		return false

	_door_return = {
		"scene": from,
		"position": [return_position.x, return_position.y, return_position.z],
		"yaw": return_yaw,
	}
	# The interior scene owns its own arrival point, so no spawn is passed in.
	_preserve_door_return_on_next_travel = true
	travel_to(scene_path)
	return true


## Leaves the current interior and puts the player back on the recorded
## doorstep. Returns false when there is nothing recorded (or the scene is
## gone), leaving the player where they are.
func exit_interior() -> bool:
	if state != State.PLAYING or SceneRouter.is_transitioning():
		return false
	if _door_return.is_empty():
		# A new game starts inside Rowan's house, so there is no recorded
		# doorstep yet. Its main door must still lead out into the Hollow.
		var town := "res://scenes/town.tscn"
		if ResourceLoader.exists(town):
			await travel_to(town, Vector3(-40.0, 0.2, -19.0))
			return true
		push_warning("Game: no doorstep recorded and the town scene is missing")
		return false

	var scene := String(_door_return.get("scene", ""))
	var at: Variant = _door_return.get("position", [])
	var yaw := float(_door_return.get("yaw", 0.0))
	_door_return.clear()

	if scene.is_empty() or not ResourceLoader.exists(scene):
		push_warning("Game: the recorded doorstep scene is missing: %s" % scene)
		return false
	if not (at is Array) or (at as Array).size() != 3:
		push_warning("Game: the recorded doorstep position is invalid")
		return false

	var point := Vector3(float(at[0]), float(at[1]), float(at[2]))
	# Rowan's house has its own front door with solid collision. A return point
	# from the workshop must land inside the room, never against the doorway.
	if scene.ends_with("rowans_house.tscn"):
		point.x = clampf(point.x, -7.0, 7.0)
		point.z = clampf(point.z, -5.0, 5.0)
	await travel_to(scene, point, yaw)
	return true


func get_door_return() -> Dictionary:
	return _door_return.duplicate(true)


func _door_return_extra() -> Dictionary:
	if _door_return.is_empty():
		return {}
	return {DOOR_RETURN_KEY: _door_return.duplicate(true)}


func _read_door_return(data: Dictionary) -> Dictionary:
	var world: Dictionary = data.get("world", {})
	var value: Variant = world.get(DOOR_RETURN_KEY, {})
	if not (value is Dictionary):
		return {}

	var scene := String((value as Dictionary).get("scene", ""))
	var at: Variant = (value as Dictionary).get("position", [])
	if scene.is_empty() or not (at is Array) or (at as Array).size() != 3:
		return {}

	return {
		"scene": scene,
		"position": [float(at[0]), float(at[1]), float(at[2])],
		"yaw": float((value as Dictionary).get("yaw", 0.0)),
	}


func _current_scene_path() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	return scene.scene_file_path


## Autosave on every finished gameplay scene change: starting a new game and
## walking through a load door both count as major transitions.
func _on_scene_changed(_path: String) -> void:
	if _suppress_autosave or state != State.PLAYING:
		return
	autosave()


# --- pause and quit --------------------------------------------------------


func pause_game() -> void:
	if state == State.PLAYING:
		set_state(State.PAUSED)


func resume_game() -> void:
	if state == State.PAUSED:
		set_state(State.PLAYING)


func toggle_pause() -> void:
	if state == State.PLAYING:
		pause_game()
	elif state == State.PAUSED:
		resume_game()


func quit_to_menu() -> void:
	autosave()
	world_state.clear()
	_door_return.clear()
	# A menu must never hand control back to a paused tree or a captured mouse,
	# even if a panel or a transition was mid-flight when the player asked.
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiPause.reset()
	set_state(State.MAIN_MENU)
	SceneRouter.goto_main_menu()


func quit_to_desktop() -> void:
	get_tree().quit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state == State.PLAYING:
			pause_game()
			get_viewport().set_input_as_handled()
		elif state == State.PAUSED:
			resume_game()
			get_viewport().set_input_as_handled()
		return

	if state != State.PLAYING:
		return

	if event.is_action_pressed("quick_save"):
		quick_save()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_load"):
		quick_load()
		get_viewport().set_input_as_handled()
