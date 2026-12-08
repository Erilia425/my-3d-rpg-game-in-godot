extends CanvasLayer
## Minimal F3 debug overlay, plus a small F4 cheat console for the reactive town.
##
## Shows FPS, game state, camera mode, and player position. Refreshes four
## times per second instead of every frame. Disabled in release builds.
##
## The cheat console exists because a town that remembers things is hard to test
## if the only way to change what it remembers is to replay three days of play.
## It writes to `WorldState` directly and says so on the panel. Debug-build only,
## like the overlay; F4 is `debug_cheats` in the Input Map (see AGENTS.md 9.1).

const REFRESH_INTERVAL := 0.25
const CHEAT_HELP := (
	"fact <id> <0|1> · clearfact <id> · trust <person> <+/-n> · mood <+/-n> · day <n> · "
	+ "outcome <quest> <completed|failed|ignored|refused|abandoned> · reset"
	+ "\nbosses: outcome spider_mother spared · outcome myceliad_guardian restored"
	+ "\nday <n> jumps the calendar; read the notice board again to see an errand lapse"
	+ "\nprogression: practice <id> <n> · ability <id> · point <n> · xp <n>"
	+ "\nnpc: kill_npcs · revive_npcs"
	+ "\ncave: wbelow <1-9> warps to a Web Below room (1 Foundations, 9 Quiet Chamber)"
)

var _panel: PanelContainer
var _label: Label
var _overlay_visible := true

var _cheat_panel: PanelContainer
var _cheat_input: LineEdit
var _cheat_status: Label
var _cheat_open := false
## True when the console paused the tree, so closing it only unpauses what it
## paused. It must never un-pause a pause menu the player opened themselves.
var _cheat_paused_tree := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build_overlay()
	_build_cheat_console()

	var refresh_timer := Timer.new()
	refresh_timer.wait_time = REFRESH_INTERVAL
	refresh_timer.autostart = true
	refresh_timer.timeout.connect(_refresh)
	add_child(refresh_timer)

	Events.game_state_changed.connect(_on_game_state_changed)
	Events.camera_mode_changed.connect(_on_camera_mode_changed)

	if not OS.is_debug_build():
		_overlay_visible = false
		_panel.visible = false
	else:
		_refresh()


func _build_overlay() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(12, 12)
	_panel.custom_minimum_size = Vector2(340, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.04, 0.78)
	style.border_color = Color(0.72, 0.62, 0.4, 0.85)
	style.border_width_left = 2
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	_panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)

	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(0.85, 0.92, 0.85))
	_label.text = "Debug"

	margin.add_child(_label)
	_panel.add_child(margin)
	add_child(_panel)


func _refresh() -> void:
	if not _overlay_visible:
		return

	var player := get_tree().get_first_node_in_group("player")
	var player_name := "none"
	var position_text := "n/a"
	var camera_text := "n/a"

	if player is Node3D:
		var player_3d := player as Node3D
		player_name = String(player_3d.name)
		position_text = "(%.1f, %.1f, %.1f)" % [
			player_3d.global_position.x,
			player_3d.global_position.y,
			player_3d.global_position.z,
		]
		if player.has_method("get_camera_mode_name"):
			camera_text = String(player.get_camera_mode_name())

	_label.text = "\n".join([
		"FPS: %d" % Engine.get_frames_per_second(),
		"State: %s" % Game.get_state_name(),
		"Player: %s" % player_name,
		"Camera: %s" % camera_text,
		"Position: %s" % position_text,
		"Jumps: %d  best %.1f m  drop %.1f m" % [
			MovementStats.get_jumps(),
			MovementStats.get_best_jump(),
			MovementStats.get_best_drop(),
		],
		"Places: %d/%d" % [
			ExplorationLog.get_seen_count(), ExplorationLog.get_total()
		],
		"Hunt: %d/%d children quiet  %s" % [
			CaveHunt.get_kill_count(), CaveHunt.get_threshold(), _hunt_state()
		],
		"Town: %s (%d)  outcomes %d" % [
			WorldState.get_mood_word(),
			WorldState.get_mood(),
			WorldState.get_outcomes().size(),
		],
		"F3 overlay · F4 cheats",
	])


## One word for where the hunt stands, so the count alone is readable.
func _hunt_state() -> String:
	if CaveHunt.is_finished():
		return String(CaveHunt.get_outcome()).capitalize()
	if CaveHunt.is_awakened():
		return "awake"
	return "asleep"


func _on_game_state_changed(_previous_state: int, _current_state: int) -> void:
	_refresh()


func _on_camera_mode_changed(_is_first_person: bool) -> void:
	_refresh()


func _input(event: InputEvent) -> void:
	# Menus own the keyboard while they are up. This also stops a debug key
	# from firing while the Controls screen is capturing that very key.
	if Game.state != Game.State.PLAYING:
		return
	if event.is_action_pressed("debug_cheats"):
		if OS.is_debug_build():
			toggle_cheats()
			get_viewport().set_input_as_handled()
		return

	if not event.is_action_pressed("debug_toggle"):
		return
	if not OS.is_debug_build():
		return

	_overlay_visible = not _overlay_visible
	_panel.visible = _overlay_visible
	if _overlay_visible:
		_refresh()
	get_viewport().set_input_as_handled()


# --- cheat console ---------------------------------------------------------
#
# F4. Debug builds only. It writes to `WorldState` and nothing else, so it can
# never invent an item, a save id or a scene transition.


func is_cheat_open() -> bool:
	return _cheat_open


func toggle_cheats() -> void:
	if not OS.is_debug_build():
		return

	_cheat_open = not _cheat_open
	_cheat_panel.visible = _cheat_open

	if _cheat_open:
		# The tree is paused so typing does not also walk the player around.
		# Only pause what we started: a pause menu may already hold the tree.
		_cheat_paused_tree = not get_tree().paused
		if _cheat_paused_tree:
			get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_cheat_input.grab_focus()
		return

	if _cheat_paused_tree and get_tree().paused:
		get_tree().paused = false
	_cheat_paused_tree = false
	_cheat_input.release_focus()
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Runs one cheat line and returns what to show the player. Public so a headless
## test can drive the same code the panel drives.
func run_cheat(line: String) -> String:
	var parts := line.strip_edges().split(" ", false)
	if parts.is_empty():
		return CHEAT_HELP

	var command := String(parts[0]).to_lower()
	var changed := false
	var result := ""

	match command:
		"fact":
			if parts.size() < 2:
				result = "usage: fact <id> <0|1>"
			else:
				var on := parts.size() < 3 or String(parts[2]) != "0"
				WorldState.set_fact(StringName(parts[1]), on)
				result = "%s = %s" % [parts[1], on]
				changed = true
		"clearfact":
			if parts.size() < 2:
				result = "usage: clearfact <id>"
			else:
				WorldState.clear_fact(StringName(parts[1]))
				result = "%s forgotten" % parts[1]
				changed = true
		"trust":
			if parts.size() < 3:
				result = "usage: trust <person> <+/-n>"
			else:
				var delta := String(parts[2]).to_int()
				var person := StringName(parts[1])
				var deed := (
					WorldState.DEED_HELPED if delta >= 0 else WorldState.DEED_NEGLECTED
				)
				var trust := WorldState.remember(person, deed, delta)
				result = "%s trust = %d (%s)" % [
					parts[1], trust, WorldState.get_trust_word(person)
				]
				changed = true
		"mood":
			if parts.size() < 2:
				result = "usage: mood <+/-n>"
			else:
				var mood := WorldState.add_mood(String(parts[1]).to_int())
				result = "mood = %d (%s)" % [mood, WorldState.get_mood_word()]
				changed = true
		"day":
			if parts.size() < 2:
				result = "usage: day <number>"
			else:
				WorldClock.set_day(String(parts[1]).to_int())
				result = "day %d, %s (read the notice board again)" % [
					WorldClock.get_day(), WorldClock.get_clock_string()
				]
		"outcome":
			if parts.size() < 3:
				result = (
					"usage: outcome <quest> <completed|failed|ignored|refused|abandoned>"
					+ "  ·  bosses take slain|spared|released|restored"
				)
			elif not WorldState.is_known_outcome(StringName(parts[2])):
				result = "unknown outcome: %s" % parts[2]
			elif WorldState.record_outcome(StringName(parts[1]), StringName(parts[2])):
				result = "%s ended: %s" % [parts[1], parts[2]]
				changed = true
			else:
				result = "%s already ended: %s" % [
					parts[1], WorldState.get_outcome(StringName(parts[1]))
				]
		"practice":
			if parts.size() < 2:
				result = "usage: practice <id> <n>"
			else:
				var amount := 1 if parts.size() < 3 else maxi(String(parts[2]).to_int(), 1)
				var id := StringName(parts[1])
				Progression.record_practice(id, amount)
				result = "%s practice = %d" % [
					parts[1], Progression.get_practice_count(id)
				]
		"ability":
			if parts.size() < 2:
				result = "usage: ability <id>  (thread_sight, root_listening, ...)"
			elif Progression.unlock_boss_ability(StringName(parts[1])):
				result = "%s granted" % parts[1]
			else:
				result = "%s already known or unknown" % parts[1]
		"point":
			if parts.size() < 2:
				result = "usage: point <n>"
			else:
				Progression.add_skill_points(String(parts[1]).to_int())
				result = "skill points = %d" % Progression.get_skill_points()
		"xp":
			if parts.size() < 2:
				result = "usage: xp <n>"
			else:
				Progression.add_xp(String(parts[1]).to_int())
				result = "level %d, XP %d" % [
					Progression.get_level(), Progression.get_xp()
				]
		"wbelow":
			var cave := get_tree().get_first_node_in_group(&"web_below")
			if cave == null:
				result = "not in the Web Below"
			elif parts.size() < 2:
				result = "usage: wbelow <1-9>"
			else:
				var index := clampi(String(parts[1]).to_int() - 1, 0, 8)
				var player := get_tree().get_first_node_in_group(&"player") as Node3D
				if player != null and player.has_method("teleport_to"):
					player.call("teleport_to", cave.call("get_room_position", index))
					var titles: Array = cave.call("get_room_titles")
					result = "Web Below room %d: %s" % [
						index + 1, String(titles[index])
					]
				else:
					result = "no player to move"
		"kill_npcs":
			var killed_count := 0
			for npc in get_tree().get_nodes_in_group(&"npc"):
				if not bool(npc.get("killable")) or bool(npc.get("killed")):
					continue
				npc.call("kill")
				killed_count += 1
			result = "killed %d NPC placement(s); use revive_npcs to restore" % killed_count
			changed = killed_count > 0
		"revive_npcs":
			var revived_count := 0
			for npc in get_tree().get_nodes_in_group(&"npc"):
				if not bool(npc.get("killed")):
					continue
				npc.call("revive")
				revived_count += 1
			result = "revived %d NPC placement(s)" % revived_count
			changed = revived_count > 0
		"reset":
			WorldState.reset()
			result = "world state cleared"
			changed = true
		"help", _:
			result = CHEAT_HELP

	if changed:
		Events.town_state_changed.emit()
	print("[cheat] %s -> %s" % [line.strip_edges(), result])
	return result


func _on_cheat_submitted(text: String) -> void:
	_cheat_status.text = run_cheat(text)
	_cheat_input.text = ""
	_cheat_input.grab_focus()


func _build_cheat_console() -> void:
	_cheat_panel = PanelContainer.new()
	_cheat_panel.name = "CheatConsole"
	_cheat_panel.anchor_left = 0.0
	_cheat_panel.anchor_top = 1.0
	_cheat_panel.anchor_right = 0.0
	_cheat_panel.anchor_bottom = 1.0
	_cheat_panel.offset_left = 12.0
	_cheat_panel.offset_top = -132.0
	_cheat_panel.offset_right = 592.0
	_cheat_panel.offset_bottom = -12.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.04, 0.9)
	style.border_color = Color(0.72, 0.62, 0.4, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	_cheat_panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 6)
	_cheat_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	margin.add_child(layout)

	var heading := Label.new()
	heading.text = "Town cheats  ·  F4 closes"
	heading.add_theme_color_override("font_color", Color(0.9, 0.82, 0.6))
	layout.add_child(heading)

	_cheat_input = LineEdit.new()
	_cheat_input.name = "CheatInput"
	_cheat_input.placeholder_text = "fact fact.bounty.ignored 1"
	_cheat_input.text_submitted.connect(_on_cheat_submitted)
	layout.add_child(_cheat_input)

	_cheat_status = Label.new()
	_cheat_status.name = "CheatStatus"
	_cheat_status.text = CHEAT_HELP
	_cheat_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cheat_status.add_theme_font_size_override("font_size", 11)
	_cheat_status.add_theme_color_override("font_color", Color(0.78, 0.82, 0.74))
	layout.add_child(_cheat_status)

	_cheat_panel.visible = false
	add_child(_cheat_panel)
