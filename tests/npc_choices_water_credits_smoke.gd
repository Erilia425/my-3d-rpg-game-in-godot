extends Node
## Focused checks for the three UX additions: villager dialogue answers,
## wading feel (current, ripples and audio) and the main-menu Credits panel.

var _checks := 0
var _failed := 0


func _ready() -> void:
	await get_tree().process_frame
	_check_choices()
	await _check_dialogue_window()
	await _check_water()
	await _check_credits()
	print("CHECKS=%d FAILED=%d" % [_checks, _failed])
	if _failed == 0:
		print("NPC_CHOICES_WATER_CREDITS_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("NPC_CHOICES_WATER_CREDITS_SMOKE_FAILED")
		get_tree().quit(1)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_choices() -> void:
	WorldState.reset()
	WorldClock.set_day(1)
	var choices := NpcDialogueChoices.choices_for("Auntie Bell")
	_check("three answers for an ordinary villager", choices.size() == 3)

	var before_mood := WorldState.get_mood()
	_check("kind answer applies", NpcDialogueChoices.apply("Auntie Bell", NpcDialogueChoices.KIND))
	_check("kind answer earns trust", WorldState.get_trust(&"npc.auntie_bell") == 1)
	_check("kind answer lifts mood", WorldState.get_mood() == before_mood + 1)
	_check("kind answer is once a day", not NpcDialogueChoices.apply("Auntie Bell", NpcDialogueChoices.KIND))
	_check("a repeated answer earns no more trust", WorldState.get_trust(&"npc.auntie_bell") == 1)

	NpcDialogueChoices.apply("Auntie Bell", NpcDialogueChoices.COLD)
	_check("cold answer costs trust", WorldState.get_trust(&"npc.auntie_bell") == 0)
	_check("cold answer costs mood", WorldState.get_mood() == before_mood)
	_check("the ask answer is free", NpcDialogueChoices.apply("Auntie Bell", NpcDialogueChoices.ASK))
	var ask_reply: PackedStringArray = choices[1].get("reply", PackedStringArray())
	_check("an ask reply is written", not ask_reply.is_empty())


func _check_dialogue_window() -> void:
	var packed := load("res://features/dialogue/dialogue_window.tscn") as PackedScene
	var window := packed.instantiate() as Control
	add_child(window)
	await get_tree().process_frame

	var npc_packed := load("res://features/npc/npc.tscn") as PackedScene
	var villager := npc_packed.instantiate() as Node3D
	villager.set("npc_name", "Auntie Bell")
	add_child(villager)
	await get_tree().process_frame

	Events.dialogue_requested.emit("Auntie Bell", "", PackedStringArray(["One line."]))
	await get_tree().process_frame
	window.call("advance")
	var box := window.get_node_or_null("Panel/Margin/VBox/ChoiceBox") as VBoxContainer
	_check("villager dialogue offers three answers", box != null and box.get_child_count() == 3)

	window.call("close")
	villager.queue_free()
	window.queue_free()
	await get_tree().process_frame


func _check_water() -> void:
	var player_packed := load("res://features/player/player.tscn") as PackedScene
	var player := player_packed.instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame

	player.call("set_environment_current", Vector3(20.0, 0.0, 0.0))
	var push: Vector3 = player.call("get_environment_current")
	_check("river current is clamped", push.length() <= 0.81)
	player.call("set_environment_current", Vector3.ZERO)
	_check("river current clears", player.call("get_environment_current") == Vector3.ZERO)

	var river := RiverWade.new()
	river.name = "TestWade"
	add_child(river)
	await get_tree().process_frame
	_check("wading has an underwater bed", river.get_node_or_null("UnderAudio") != null)
	_check("wading has splash audio", river.get_node_or_null("WakeAudio") != null)
	var ripples := 0
	for child in river.get_children():
		if String(child.name).begins_with("Ripple"):
			ripples += 1
	_check("wading has a ripple pool", ripples == 6)

	river.queue_free()
	player.queue_free()
	await get_tree().process_frame

	# A real river strip must use the shader, not the old flat tiled material.
	var ribbon := TownRibbon.new()
	ribbon.name = "TestRiver"
	ribbon.points = PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 6)])
	ribbon.width = 3.0
	ribbon.transparent = true
	add_child(ribbon)
	await get_tree().process_frame
	var strip := ribbon.get_node_or_null("Strip") as MeshInstance3D
	_check("a river strip uses the water shader", strip != null and strip.material_override is ShaderMaterial)
	if strip != null and strip.material_override is ShaderMaterial:
		var water := strip.material_override as ShaderMaterial
		_check("the water shader exposes reflections", water.get_shader_parameter("reflection_strength") != null)
		_check("the water shader exposes depth", water.get_shader_parameter("band_depth") != null)
	ribbon.queue_free()
	await get_tree().process_frame
	var probe := TownRibbon.new()
	_check("water ribbons have no painted cross-bars", not probe.ripples)
	probe.free()


func _check_credits() -> void:
	var script := load("res://features/ui/credits_screen.gd") as Script
	var credits := script.new() as Control
	add_child(credits)
	credits.call("setup", null)
	await get_tree().process_frame
	_check(
		"credits panel is built",
		credits.get_node_or_null("Center/CreditsPanel") != null
	)
	_check(
		"credits has a back button",
		credits.get_node_or_null("Center/CreditsPanel/Margin/VBox/BackButton") != null
	)
	credits.call("open")
	_check("credits opens", credits.visible)
	credits.call("close")
	_check("credits closes", not credits.visible)
	credits.queue_free()
	await get_tree().process_frame

	# Regression: opening Credits hides the menu buttons; closing it must bring
	# them back or the player is left staring at an empty screen.
	var menu_packed := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := menu_packed.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame
	var buttons := menu.get_node_or_null("Center/MainButtons") as Control
	var credits_button := menu.get_node_or_null("Center/MainButtons/CreditsButton") as Button
	_check("main menu has a Credits button", credits_button != null)
	if credits_button != null:
		credits_button.pressed.emit()
		await get_tree().process_frame
		_check("opening Credits hides the menu buttons", buttons != null and not buttons.visible)
		var panel := menu.get_node_or_null("Credits") as Control
		_check("Credits opens over the menu", panel != null and panel.visible)
		var back := panel.get_node_or_null("Center/CreditsPanel/Margin/VBox/BackButton") as Button
		_check("Credits has a Back button", back != null)
		if back != null:
			back.pressed.emit()
			await get_tree().process_frame
			_check("closing Credits restores the menu buttons", buttons != null and buttons.visible)
			_check("closing Credits hides its panel", not panel.visible)
	menu.queue_free()
	await get_tree().process_frame
