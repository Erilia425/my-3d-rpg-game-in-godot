extends Node
## Character creation smoke test.
##
##   godot --headless --path . tests/character_creation_smoke.tscn
##
## Runs entirely in memory: no save slot is written. It covers the name/look
## service, its validation, the save block round trip, and that the player's
## visual actually picks up the chosen tint and build.

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	CharacterProfile.reset()

	_check_defaults()
	_check_name_cleanup()
	_check_profile_selection()
	_check_round_trip()
	_check_save_manager_block()
	await _check_player_visual()
	await _check_main_menu()

	CharacterProfile.reset()
	if _failures.is_empty():
		print("CHARACTER_CREATION_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("CHARACTER_CREATION_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_defaults() -> void:
	_check(CharacterProfile.get_display_name() == "Rowan", "the default name is Rowan")
	_check(CharacterProfile.get_look() == &"rowan", "the default look is Rowan")
	_check(CharacterProfile.get_build() == &"natural", "the default build is Natural")
	_check(CharacterProfile.get_tint() == Color.WHITE, "the default look is un-tinted")
	_check(is_equal_approx(CharacterProfile.get_build_scale(), 1.0), "the default build is full size")


func _check_name_cleanup() -> void:
	_check(CharacterProfile.clean_name("  Wren  ") == "Wren", "a name is trimmed")
	_check(CharacterProfile.clean_name("Wren<Hollow>") == "WrenHollow", "odd symbols are dropped")
	_check(CharacterProfile.clean_name("   ") == "Rowan", "an empty name falls back to Rowan")
	var long := "abcdefghijklmnopqrstuvwxyz"
	_check(CharacterProfile.clean_name(long).length() == 20, "a name is capped at 20 characters")


func _check_profile_selection() -> void:
	CharacterProfile.set_profile("Wren", &"moss", &"sturdy")
	_check(CharacterProfile.get_display_name() == "Wren", "the chosen name is kept")
	_check(CharacterProfile.get_look() == &"moss", "the chosen look is kept")
	_check(CharacterProfile.get_build() == &"sturdy", "the chosen build is kept")
	_check(CharacterProfile.get_tint() != Color.WHITE, "a non-default look has a tint")
	_check(CharacterProfile.get_build_scale() > 1.0, "Sturdy is larger than Natural")

	# An unknown id must fall back rather than crash a later tint lookup.
	CharacterProfile.set_profile("", &"not_a_look", &"not_a_build")
	_check(CharacterProfile.get_display_name() == "Rowan", "a bad name falls back to Rowan")
	_check(CharacterProfile.get_look() == &"rowan", "a bad look falls back to Rowan")
	_check(CharacterProfile.get_build() == &"natural", "a bad build falls back to Natural")


func _check_round_trip() -> void:
	CharacterProfile.set_profile("Ash", &"ember", &"lean")
	var data := CharacterProfile.save_data()
	CharacterProfile.reset()
	CharacterProfile.load_data(data)
	_check(CharacterProfile.get_display_name() == "Ash", "a name survives a dictionary round trip")
	_check(CharacterProfile.get_look() == &"ember", "a look survives a dictionary round trip")
	_check(CharacterProfile.get_build() == &"lean", "a build survives a dictionary round trip")

	CharacterProfile.load_data({})
	_check(CharacterProfile.get_display_name() == "Rowan", "an old save without a block uses Rowan")


func _check_save_manager_block() -> void:
	CharacterProfile.set_profile("Briar", &"dusk", &"sturdy")
	var save := SaveManager.build_save_dict({}, {})
	var block: Dictionary = (save.get("world", {}) as Dictionary).get("character", {})
	_check(not block.is_empty(), "the save carries a character block")

	CharacterProfile.reset()
	_check(SaveManager.apply_save(save), "the save applies")
	_check(CharacterProfile.get_display_name() == "Briar", "the name survives a real save round trip")
	_check(CharacterProfile.get_look() == &"dusk", "the look survives a real save round trip")
	_check(CharacterProfile.get_build() == &"sturdy", "the build survives a real save round trip")


func _check_player_visual() -> void:
	CharacterProfile.set_profile("Wren", &"moss", &"sturdy")
	var packed := load("res://features/player/player.tscn") as PackedScene
	if packed == null:
		_check(false, "the player scene loads")
		return
	var player := packed.instantiate() as Node3D
	if player == null:
		_check(false, "the player scene instantiates")
		return
	add_child(player)
	await get_tree().process_frame

	var portrait := player.get_node_or_null("Visual/Portrait") as Sprite3D
	_check(portrait != null, "the player has a portrait")
	if portrait != null:
		_check(
			portrait.modulate.is_equal_approx(CharacterProfile.get_tint()),
			"the portrait wears the chosen tint"
		)
	var visual := player.get_node_or_null("Visual") as Node3D
	_check(
		visual != null and is_equal_approx(visual.scale.x, 1.07),
		"the chosen build scales the visual"
	)
	player.queue_free()
	await get_tree().process_frame


func _check_main_menu() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	if packed == null:
		_check(false, "the main menu scene loads")
		return
	var menu := packed.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame
	var screen := menu.get_node_or_null("CharacterCreation")
	_check(screen != null, "the main menu carries the character screen")
	if screen != null:
		screen.call("open")
		await get_tree().process_frame
		_check(screen.visible, "New Game opens the character screen")
		screen.call("close")
		_check(not screen.visible, "Back closes the character screen")
	menu.queue_free()
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
