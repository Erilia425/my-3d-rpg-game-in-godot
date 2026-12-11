extends Control
## Field Notes: the places Rowan has walked, and what the boots have done.
##
## A child of the HUD, opened with **C**. It reads `ExplorationLog` and
## `MovementStats` and changes neither. Built in code so the panel needs no
## fragile scene layout; the parchment style matches the quest journal.
##
## Blocks the player and releases the mouse while open, exactly like the
## inventory, journal, and map.

const C_PAPER := Color(0.84, 0.76, 0.58, 1)
const C_INK := Color(0.24, 0.16, 0.09, 1)
const C_SOFT := Color(0.42, 0.34, 0.22, 1)
const C_FAINT := Color(0.55, 0.47, 0.34, 1)

var _places: VBoxContainer
var _count: Label
var _completion: Label
var _stride: VBoxContainer
var _player: PlayerController
## Stage 2: the same panel gains a Historical Archive tab. No new key.
var _tabs: TabContainer
var _archive: VBoxContainer
var _archive_count: Label
var _timeline: VBoxContainer
var _almanac: VBoxContainer
var _almanac_note: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Events.game_state_changed.connect(_on_game_state_changed)


func _input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING and not visible:
		return
	if _dialogue_is_open() and not visible:
		return

	if event.is_action_pressed("field_notes"):
		toggle()
		get_viewport().set_input_as_handled()
		return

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
	_put_other_panels_away()
	UiPause.push(self)
	visible = true
	if is_instance_valid(_player):
		_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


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


# --- layout ----------------------------------------------------------------


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.035, 0.025, 0.92)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 470)
	panel.add_theme_stylebox_override("panel", _paper_style())
	centre.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "Field Notes"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", C_INK)
	header.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_count = Label.new()
	_count.add_theme_font_size_override("font_size", 15)
	_count.add_theme_color_override("font_color", C_SOFT)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	header.add_child(_count)

	# Shown only when every place and every readable secret has been found.
	_completion = Label.new()
	_completion.name = "AllCollectedMarker"
	_completion.text = "✦  All collected"
	_completion.add_theme_font_size_override("font_size", 15)
	_completion.add_theme_color_override("font_color", C_INK)
	_completion.visible = false
	header.add_child(_completion)

	var subtitle := Label.new()
	subtitle.text = (
		"What Rowan has walked, and what the boots have done on the way."
	)
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", C_SOFT)
	layout.add_child(subtitle)

	var rule := HSeparator.new()
	layout.add_child(rule)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_tabs)

	var notes_page := VBoxContainer.new()
	notes_page.name = "NotesPage"
	notes_page.add_theme_constant_override("separation", 8)
	_tabs.add_child(notes_page)
	_tabs.set_tab_title(0, "Field Notes")

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_page.add_child(columns)

	# Left: places.
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	columns.add_child(left)
	left.add_child(_heading("Places"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)

	_places = VBoxContainer.new()
	_places.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_places.add_theme_constant_override("separation", 3)
	scroll.add_child(_places)

	# Right: stride.
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(250, 0)
	right.add_theme_constant_override("separation", 6)
	columns.add_child(right)
	right.add_child(_heading("Stride"))

	_stride = VBoxContainer.new()
	_stride.add_theme_constant_override("separation", 7)
	right.add_child(_stride)

	var hint := Label.new()
	hint.text = "The record grows quietly. Nothing here is a target."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", C_FAINT)
	right.add_child(hint)

	var archive_page := VBoxContainer.new()
	archive_page.name = "ArchivePage"
	archive_page.add_theme_constant_override("separation", 8)
	_tabs.add_child(archive_page)
	_tabs.set_tab_title(1, "Archive")
	_build_archive(archive_page)

	var timeline_page := VBoxContainer.new()
	timeline_page.name = "TimelinePage"
	timeline_page.add_theme_constant_override("separation", 8)
	_tabs.add_child(timeline_page)
	_tabs.set_tab_title(2, "Timeline")
	_build_timeline(timeline_page)

	var almanac_page := VBoxContainer.new()
	almanac_page.name = "AlmanacPage"
	almanac_page.add_theme_constant_override("separation", 8)
	_tabs.add_child(almanac_page)
	_tabs.set_tab_title(3, "Almanac")
	_build_almanac(almanac_page)

	var footer := Label.new()
	footer.text = "C  closes these notes"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", C_FAINT)
	layout.add_child(footer)


func _build_almanac(page: VBoxContainer) -> void:
	var intro := Label.new()
	intro.text = "What the village's little activities have taught Rowan."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", C_SOFT)
	page.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_almanac = VBoxContainer.new()
	_almanac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_almanac.add_theme_constant_override("separation", 10)
	scroll.add_child(_almanac)


func _refresh_almanac() -> void:
	if _almanac == null:
		return
	_clear(_almanac)
	for section in HollowAlmanac.sections():
		var title := Label.new()
		title.text = String(section["title"])
		title.add_theme_font_size_override("font_size", 16)
		title.add_theme_color_override("font_color", C_INK)
		_almanac.add_child(title)
		var body := UiStyle.note(String(section["text"]) + "\n" + String(section["note"]))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_almanac.add_child(body)
	_almanac_note = UiStyle.note("Recent observation: " + HollowAlmanac.recent_observation())
	_almanac_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_almanac.add_child(_almanac_note)


## The archive shows only what Rowan has found. Author-only status is never
## displayed: the player judges a record by its in-world reliability instead.
func _build_archive(page: VBoxContainer) -> void:
	var intro := Label.new()
	intro.text = (
		"What the Hollow has told Rowan — and what it has told two ways. "
		+ "An entry can be disputed by a later find."
	)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 13)
	intro.add_theme_color_override("font_color", C_SOFT)
	page.add_child(intro)

	_archive_count = Label.new()
	_archive_count.add_theme_font_size_override("font_size", 14)
	_archive_count.add_theme_color_override("font_color", C_INK)
	page.add_child(_archive_count)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_archive = VBoxContainer.new()
	_archive.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_archive.add_theme_constant_override("separation", 8)
	scroll.add_child(_archive)


func _build_timeline(page: VBoxContainer) -> void:
	var intro := Label.new()
	intro.text = "Two accounts of the past. Both are kept; neither is crossed out."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 13)
	intro.add_theme_color_override("font_color", C_SOFT)
	page.add_child(intro)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_timeline = VBoxContainer.new()
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline.add_theme_constant_override("separation", 10)
	scroll.add_child(_timeline)


func _refresh_timeline() -> void:
	_clear(_timeline)
	for id in HistoricalTimeline.get_timelines():
		var timeline := HistoricalTimeline.get_timeline(StringName(id))
		var events := HistoricalTimeline.get_known_events(StringName(id))
		if events.is_empty():
			continue
		var title := Label.new()
		title.text = String(timeline.get("title", String(id)))
		title.add_theme_font_size_override("font_size", 18)
		title.add_theme_color_override("font_color", C_INK)
		_timeline.add_child(title)

		var world := String(timeline.get("world_id", "hollow"))
		if world != "hollow":
			var world_label := Label.new()
			world_label.text = "World: %s — separate from the Hollow's chronology." % world.capitalize()
			world_label.add_theme_font_size_override("font_size", 12)
			world_label.add_theme_color_override("font_color", C_SOFT)
			_timeline.add_child(world_label)

		var note := Label.new()
		note.text = " %s  (%d accounts disagree)" % [
			String(timeline.get("note", "")),
			HistoricalTimeline.get_contradictions(StringName(id)),
		]
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 12)
		note.add_theme_color_override("font_color", C_FAINT)
		_timeline.add_child(note)

		for event in events:
			_add_timeline_event(event)


func _add_timeline_event(event: Dictionary) -> void:
	var heading := Label.new()
	heading.text = "%d. %s" % [
		int(event.get("order", 0)), String(event.get("id", "event")),
	]
	heading.add_theme_font_size_override("font_size", 14)
	heading.add_theme_color_override("font_color", C_INK)
	_timeline.add_child(heading)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	_timeline.add_child(columns)
	columns.add_child(_timeline_column("Outside account", String(event.get("outside", ""))))
	columns.add_child(_timeline_column("Village account", String(event.get("village", ""))))

	if bool(event.get("contradiction", false)):
		var warning := Label.new()
		warning.text = "   These accounts do not agree. Both stay filed."
		warning.add_theme_font_size_override("font_size", 12)
		warning.add_theme_color_override("font_color", C_SOFT)
		_timeline.add_child(warning)


func _timeline_column(title: String, text: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", C_FAINT)
	column.add_child(label)
	var body := Label.new()
	body.text = text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", C_SOFT)
	column.add_child(body)
	return column


func _refresh_archive() -> void:
	_clear(_archive)
	var found := LoreDatabase.get_discovered()
	_archive_count.text = "%d entries found" % found.size()
	if found.is_empty():
		var none := Label.new()
		none.text = "·  nothing found yet"
		none.add_theme_font_size_override("font_size", 15)
		none.add_theme_color_override("font_color", C_FAINT)
		_archive.add_child(none)
		return

	for id in found:
		var entry := LoreDatabase.get_entry(id)
		if entry.is_empty():
			continue
		var title := Label.new()
		title.text = String(entry.get("title", String(id)))
		title.add_theme_font_size_override("font_size", 17)
		title.add_theme_color_override("font_color", C_INK)
		_archive.add_child(title)

		var meta := Label.new()
		var world := String(entry.get("world_id", "hollow"))
		var where := "found at %s" % String(entry.get("found_at", "nowhere recorded"))
		if world != "hollow":
			where = "%s · %s" % [world.capitalize(), where]
		meta.text = "%s · %s · %s · reliability: %s" % [
			String(entry.get("author", "unrecorded")),
			String(entry.get("period", "period unknown")),
			where,
			String(entry.get("reliability", "unknown")),
		]
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta.add_theme_font_size_override("font_size", 12)
		meta.add_theme_color_override("font_color", C_FAINT)
		_archive.add_child(meta)

		var body := Label.new()
		body.text = String(entry.get("text", ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 14)
		body.add_theme_color_override("font_color", C_SOFT)
		_archive.add_child(body)

	for mystery_id in LoreDatabase.get_mysteries():
		_add_mystery(StringName(mystery_id))


func _add_mystery(id: StringName) -> void:
	var mystery := LoreDatabase.get_mystery(id)
	if mystery.is_empty():
		return
	var clues := LoreDatabase.get_clues(id)
	if clues.is_empty():
		return
	var header := Label.new()
	header.text = "Mystery — %s  (%d/%d)" % [
		String(mystery.get("title", String(id))),
		clues.size(),
		int(mystery.get("resolves_at", 99)),
	]
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", C_INK)
	_archive.add_child(header)

	var question := Label.new()
	question.text = String(mystery.get("question", ""))
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_theme_font_size_override("font_size", 13)
	question.add_theme_color_override("font_color", C_SOFT)
	_archive.add_child(question)

	if LoreDatabase.is_mystery_complete(id):
		var answer := Label.new()
		answer.text = String(mystery.get("resolution", "The record ends here."))
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer.add_theme_font_size_override("font_size", 13)
		answer.add_theme_color_override("font_color", C_SOFT)
		_archive.add_child(answer)


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", C_INK)
	return label


func _paper_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = C_PAPER
	style.border_color = Color(0.3, 0.22, 0.13, 1)
	style.set_border_width_all(3)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0.02, 0.015, 0.01, 0.7)
	style.shadow_size = 16
	return style


# --- content ---------------------------------------------------------------


func _refresh() -> void:
	_clear(_places)
	_clear(_stride)
	_refresh_almanac()

	var region := ""
	for area in ExplorationLog.AREAS:
		var area_region := String(area["region"])
		if area_region != region:
			region = area_region
			var header := Label.new()
			header.text = region
			header.add_theme_font_size_override("font_size", 13)
			header.add_theme_color_override("font_color", C_FAINT)
			_places.add_child(header)

		var id: StringName = area["id"]
		var found := ExplorationLog.has(id)
		var row := Label.new()
		row.text = ("%s  %s" % ["✓" if found else "·", area["title"]])
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override(
			"font_color", C_INK if found else C_FAINT
		)
		_places.add_child(row)

		if found:
			var note := Label.new()
			note.text = "     " + String(area["note"])
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.add_theme_font_size_override("font_size", 12)
			note.add_theme_color_override("font_color", C_SOFT)
			_places.add_child(note)

	_count.text = "%d of %d places   %d of %d secrets" % [
		ExplorationLog.get_seen_count(), ExplorationLog.get_total(),
		Collectibles.secret_count(), Collectibles.secret_total()
	]
	if _completion != null:
		_completion.visible = Collectibles.all_found()

	# Rooms are counted by scene, so they are listed as entered rather than out
	# of a fixed total: the Hollow has more doors than anyone has counted.
	var rooms := ExplorationLog.get_rooms()
	var room_rule := HSeparator.new()
	_places.add_child(room_rule)
	var room_header := Label.new()
	room_header.text = "Rooms entered  (%d)" % rooms.size()
	room_header.add_theme_font_size_override("font_size", 13)
	room_header.add_theme_color_override("font_color", C_FAINT)
	_places.add_child(room_header)
	if rooms.is_empty():
		var none := Label.new()
		none.text = "·  none yet"
		none.add_theme_font_size_override("font_size", 15)
		none.add_theme_color_override("font_color", C_FAINT)
		_places.add_child(none)
	for title in rooms:
		var room_row := Label.new()
		room_row.text = "✓  " + String(title)
		room_row.add_theme_font_size_override("font_size", 14)
		room_row.add_theme_color_override("font_color", C_SOFT)
		_places.add_child(room_row)

	# What the village remembers. `WorldState` is a notebook, so this is the one
	# place the record is read back as a list rather than as a villager's manner.
	# It shows the last deed and a word for the trust, never a number.
	var remembered := WorldState.get_people()
	var deed_rule := HSeparator.new()
	_places.add_child(deed_rule)
	var deed_header := Label.new()
	deed_header.text = "Remembered  (%d)" % remembered.size()
	deed_header.add_theme_font_size_override("font_size", 13)
	deed_header.add_theme_color_override("font_color", C_FAINT)
	_places.add_child(deed_header)
	if remembered.is_empty():
		var nobody := Label.new()
		nobody.text = "·  nobody yet"
		nobody.add_theme_font_size_override("font_size", 15)
		nobody.add_theme_color_override("font_color", C_FAINT)
		_places.add_child(nobody)
	for entry: Variant in remembered:
		var person: Dictionary = entry
		var known := Label.new()
		known.text = "%s  %s  (%s)" % [
			_person_name(person["id"]),
			_deed_text(person["deed"]),
			WorldState.get_trust_word(person["id"]),
		]
		known.add_theme_font_size_override("font_size", 14)
		known.add_theme_color_override("font_color", C_SOFT)
		_places.add_child(known)

	# Spoken words are learned in the world but listed here, so every voice
	# command has a visible keyboard/mouse equivalent (Q32).
	var words := SpokenWords.get_known()
	var word_rule := HSeparator.new()
	_places.add_child(word_rule)
	var word_header := Label.new()
	word_header.text = "Spoken words  (%d of %d)" % [
		words.size(), SpokenWords.PHRASES.size()
	]
	word_header.add_theme_font_size_override("font_size", 13)
	word_header.add_theme_color_override("font_color", C_FAINT)
	_places.add_child(word_header)
	if words.is_empty():
		var none_word := Label.new()
		none_word.text = "·  nobody has taught you a word yet"
		none_word.add_theme_font_size_override("font_size", 14)
		none_word.add_theme_color_override("font_color", C_FAINT)
		_places.add_child(none_word)
	for phrase in words:
		var word_row := Label.new()
		word_row.text = "✓  %s — %s" % [phrase["word"], phrase["line"]]
		word_row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		word_row.add_theme_font_size_override("font_size", 13)
		word_row.add_theme_color_override("font_color", C_SOFT)
		_places.add_child(word_row)

	_stride_row("Jumps taken", "%d" % MovementStats.get_jumps())
	_stride_row("Highest jump", "%.1f m" % MovementStats.get_best_jump())
	_stride_row("Longest drop", "%.1f m" % MovementStats.get_best_drop())
	_stride_row("Longest airtime", "%.1f s" % MovementStats.get_best_airtime())
	_stride_row("Highest point", "%.1f m" % MovementStats.get_highest())
	# Magic is learned in conversations, so it belongs in the record beside the
	# stride. The total is every named teacher's curriculum.
	_stride_row(
		"Lessons learned",
		"%d of %d" % [MagicLessons.get_taught_total(), MagicLessons.get_total()]
	)
	_refresh_archive()
	_refresh_timeline()


func _stride_row(label_text: String, value_text: String) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", C_SOFT)
	row.add_child(label)

	var value := Label.new()
	value.text = value_text
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 16)
	value.add_theme_color_override("font_color", C_INK)
	row.add_child(value)

	_stride.add_child(row)


## "npc.auntie_bell" -> "Auntie Bell". The record stores stable ids rather than
## names, so this panel is the place that turns one into something readable.
func _person_name(person_id: StringName) -> String:
	var key := String(person_id)
	if key.begins_with("npc."):
		key = key.substr(4)
	return key.capitalize()


## A deed is stored as a bare verb ("helped"). The empty case still needs a word,
## because a villager can remember being noticed without a deed behind it.
func _deed_text(deed: StringName) -> String:
	if deed.is_empty():
		return "noticed"
	return String(deed)


func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


# --- helpers ---------------------------------------------------------------


func _dialogue_is_open() -> bool:
	var window := get_parent().get_node_or_null("DialogueWindow") as Control
	return window != null and window.visible


func _put_other_panels_away() -> void:
	var hud := get_parent()
	if hud == null:
		return
	if hud.has_method("close_inventory"):
		hud.call("close_inventory")
	for panel_name in ["MapScreen", "QuestJournal", "LedgerShopPanel"]:
		var panel := hud.get_node_or_null(panel_name)
		if panel != null and panel.has_method("close") and panel.visible:
			panel.call("close")


func _on_game_state_changed(_previous_state: int, current_state: int) -> void:
	if current_state != Game.State.PLAYING and visible:
		close()
