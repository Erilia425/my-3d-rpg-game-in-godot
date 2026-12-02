extends Node
## The storybook main menu is a separate lightweight 3D scene behind the UI.
## This suite checks the backdrop, the storybook presentation and the two new
## panels without touching the Credits or Settings screens.

const MENU := preload("res://scenes/main_menu.tscn")
const VILLAGE := preload("res://scenes/menu_village.tscn")
const STYLE := preload("res://features/ui/storybook_style.gd")
const BUTTON_SCRIPT := preload("res://features/ui/storybook_button.gd")
const UI_STYLE := preload("res://features/ui/ui_style.gd")

var _checks := 0
var _failed := 0


func _ready() -> void:
	await get_tree().process_frame
	_check_palette_and_bands()
	await _check_menu()
	print("MENU_CHECKS=%d FAILED=%d" % [_checks, _failed])
	print("MENU_STORYBOOK_SMOKE_OK" if _failed == 0 else "MENU_STORYBOOK_SMOKE_FAILED")
	get_tree().quit(1 if _failed > 0 else 0)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_palette_and_bands() -> void:
	_check("the forest green is in the palette", STYLE.FOREST == Color(0.149, 0.200, 0.184, 1.0))
	_check("the honey colour is in the palette", STYLE.HONEY == Color(0.643, 0.478, 0.286, 1.0))
	var village := VILLAGE.instantiate() as Node3D
	var script := village.get_script() as Script
	_check("the backdrop has its own script", script != null)
	_check("morning is its own band", script.call("band_for_hour", 8.0) == &"morning")
	_check("afternoon is its own band", script.call("band_for_hour", 14.0) == &"afternoon")
	_check("evening is its own band", script.call("band_for_hour", 19.0) == &"evening")
	_check("night wraps past midnight", script.call("band_for_hour", 2.0) == &"night")
	_check("the watcher is rare in an unknown Hollow", is_equal_approx(script.call("figure_chance", 0), 0.4))
	_check("finding places makes a watcher likelier", script.call("figure_chance", 4) > 0.85)
	_check("the watcher chance stays below certainty", script.call("figure_chance", 20) <= 0.95)
	var story: Dictionary = script.call("read_story")
	_check("the menu reads story flags without loading a scene", story.size() == 7)
	var example := {"world": {
		"quests": {"flags": ["quest.chapel_bell"]},
		"state": {
			"facts": {"fact.chapel_bell.rings": true},
			"outcomes": {"myceliad_guardian": "restored"},
		},
		"locations": {"discovered": ["loc.redmere"]},
	}}
	var shown: Dictionary = script.call("story_from_data", example)
	_check("a saved quest flag is visible to the menu", shown["flags"].has("quest.chapel_bell"))
	_check("a saved outcome is visible to the menu", shown["outcomes"]["myceliad_guardian"] == "restored")
	_check("a discovered place is visible to the menu", shown["discovered"].has("loc.redmere"))
	village.free()


func _check_menu() -> void:
	var menu := MENU.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame

	var world := menu.get_node_or_null("MenuVillage") as Node3D
	_check("the menu has a 3D village behind it", world != null)
	if world != null:
		_check("a fixed cinematic camera looks into the village", world.get_node_or_null("MenuCamera") != null)
		_check("the village has its own environment", world.get_node_or_null("MenuEnvironment") != null)
		_check("twilight light comes from a sun", world.get_node_or_null("TwilightSun") != null)
		_check("chimney smoke is animated", world.get_node_or_null("ChimneySmoke0") != null)
		_check("spores drift in the foreground", world.get_node_or_null("DriftingSpores") != null)
		_check("the bell can sway", world.get_node_or_null("BellPivot") != null)
		_check("the abandoned window can light up", world.get_node_or_null("AbandonedWindow") != null)
		_check("the forest frames the village", world.get_node_or_null("WhisperingForest") != null)
		_check("the bell has a light that can be repaired", world.get_node_or_null("BellLight") != null)
		_check("discovered places have a horizon", world.get_node_or_null("Horizon") != null)
		var horizon := world.get_node_or_null("Horizon")
		_check("the four outlying places have horizon marks", horizon != null and horizon.get_child_count() == 4)
		_check("time-of-day dressing is built", world.get_node_or_null("TimeDressing") != null)
		var dressing := world.get_node_or_null("TimeDressing")
		_check("four kinds of dressing are ready", dressing != null and dressing.get_child_count() == 4)
		var watcher := world.get_node_or_null("ForestWatcher") as Node3D
		_check("a watcher waits at the forest edge", watcher != null and not watcher.visible)
		_check("the watcher only appears sometimes", world.get_node_or_null("FigureTimer") != null)
		var houses := world.find_children("Cottage*", "Sprite3D", true, false)
		_check("at least five cottages stand in the middle ground (%d)" % houses.size(), houses.size() >= 5)

		# Feed the menu a made-up story and check the visible reactions.
		var example := {"world": {
			"quests": {"flags": ["quest.chapel_bell", "fog.first_encounter", "passage.underroot_open"]},
			"state": {
				"facts": {
					"fact.lower_works.repaired": true,
					"fact.chapel_crypt.open": true,
					"fact.moth.hidden_place": true,
				},
				"outcomes": {"myceliad_guardian": "restored"},
			},
			"locations": {"discovered": ["loc.redmere"]},
			"ledger": {"imbalance": 70.0},
			"time": {"day": 4},
		}}
		var script := world.get_script() as Script
		var story: Dictionary = script.call("story_from_data", example)
		world.call("_apply_story", story)
		var bell := world.get_node_or_null("BellLight") as OmniLight3D
		_check("a repaired bell lights the tower", bell != null and bell.light_energy > 0.5)
		var redmere := world.get_node_or_null("Horizon/HorizonRedmere") as Node3D
		var ashfall := world.get_node_or_null("Horizon/HorizonAshfall") as Node3D
		_check("a discovered place appears on the horizon", redmere != null and redmere.visible)
		_check("an undiscovered place stays hidden", ashfall != null and not ashfall.visible)
		var tongue := world.get_node_or_null("ForestWatcher/TongueArt") as Sprite3D
		var named := world.get_node_or_null("ForestWatcher/WatcherName") as Label3D
		var body := world.get_node_or_null("ForestWatcher/Body") as MeshInstance3D
		_check("a fog encounter reveals the Tongue", tongue != null and tongue.visible)
		_check("the revealed watcher is named", named != null and named.visible)
		_check("the anonymous silhouette is gone", body != null and not body.visible)
		var awning := world.get_node_or_null("RepairedStructures/MarketAwning0") as MeshInstance3D
		var crypt := world.get_node_or_null("RepairedStructures/CryptGlow") as OmniLight3D
		var underroot := world.get_node_or_null("RepairedStructures/UnderrootGlow") as OmniLight3D
		_check("repaired stalls are dressed", awning != null and awning.visible)
		_check("the opened crypt glows", crypt != null and crypt.visible)
		_check("the Underroot passage glows", underroot != null and underroot.visible)
		var hidden := world.get_node_or_null("HiddenPlaceGlow") as OmniLight3D
		_check("the hidden place is remembered in the trees", hidden != null and hidden.visible)
		var rain := world.get_node_or_null("CalendarWeather/RainWeather") as CPUParticles3D
		var mist := world.get_node_or_null("CalendarWeather/MistWeather") as Node3D
		_check("a rainy day rains in the menu", rain != null and rain.visible)
		_check("a rainy day is not misty", mist != null and not mist.visible)
		var clear_story: Dictionary = script.call("story_from_data", {"world": {"time": {"day": 1}}})
		world.call("_apply_story", clear_story)
		_check("a clear day has neither rain nor mist", not rain.visible and not mist.visible)

	var buttons := menu.get_node_or_null("Center/MainButtons") as Control
	_check("the menu buttons survive", buttons != null)
	_check("the parchment sits behind the buttons", menu.get_node_or_null("Center/StoryPaper") != null)
	var tagline := menu.get_node_or_null("TaglineLabel") as Label
	_check("the word line is printed below the menu", tagline != null and tagline.text.begins_with("Some paths"))
	_check("Load Story is offered", menu.get_node_or_null("Center/MainButtons/LoadStoryButton") != null)
	_check("Almanac is offered", menu.get_node_or_null("Center/MainButtons/AlmanacButton") != null)
	var new_game := menu.get_node_or_null("Center/MainButtons/NewGameButton") as Button
	_check("New Story reads its text from the table", new_game != null and new_game.text == "New Story")
	_check("menu options draw as storybook buttons", new_game != null and new_game.get_script() == BUTTON_SCRIPT)
	_check(
		"decorations are a child so button text still draws",
		new_game != null and new_game.get_node_or_null("StorybookDecor") != null
	)

	var settings_panel := menu.get_node_or_null("SettingsPanel") as Control
	if settings_panel != null:
		var box := settings_panel.get_theme_stylebox("panel") as StyleBoxFlat
		_check("Settings keeps its shared panel style", box != null and box.bg_color == UI_STYLE.C_PANEL)

	var almanac_button := menu.get_node_or_null("Center/MainButtons/AlmanacButton") as Button
	almanac_button.pressed.emit()
	var almanac := menu.get_node_or_null("AlmanacPanel") as Control
	_check("the Almanac panel opens", almanac != null and almanac.visible)
	if almanac != null:
		var entries := almanac.get_node_or_null("Margin/VBox/ScrollContainer/AlmanacList")
		_check("the Almanac lists what Rowan has learned", entries != null and entries.get_child_count() >= 8)
	var back := menu.get_node_or_null("AlmanacPanel/Margin/VBox/AlmanacBackButton") as Button
	back.pressed.emit()
	_check("the Almanac closes back to the menu", not almanac.visible and buttons.visible)

	var load_button := menu.get_node_or_null("Center/MainButtons/LoadStoryButton") as Button
	load_button.pressed.emit()
	var load_panel := menu.get_node_or_null("LoadStoryPanel") as Control
	_check("the Load Story panel opens", load_panel != null and load_panel.visible)
	var load_back := menu.get_node_or_null("LoadStoryPanel/Margin/VBox/LoadBackButton") as Button
	load_back.pressed.emit()
	_check("Load Story closes back to the menu", not load_panel.visible and buttons.visible)

	menu.queue_free()
	await get_tree().process_frame
