extends Node
## Fern and Eli are overheard playing by day and doing grammar in the evening.
## The exchange uses speech bubbles and never blocks the player.

var _checks := 0
var _failed := 0


func _ready() -> void:
	await get_tree().process_frame
	await _check_town()
	print("PAIR_CHECKS=%d FAILED=%d" % [_checks, _failed])
	print("NPC_PAIR_CHATTER_SMOKE_OK" if _failed == 0 else "NPC_PAIR_CHATTER_SMOKE_FAILED")
	get_tree().quit(1 if _failed > 0 else 0)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_town() -> void:
	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	var villagers := town.get_node_or_null("Villagers") as Node3D
	_check("the town has its villagers", villagers != null)
	if villagers == null:
		return

	var fern := villagers.get_node_or_null("Fern") as Node3D
	var day_eli := villagers.get_node_or_null("LittleEliMarket") as Node3D
	var evening_eli := villagers.get_node_or_null("LittleEliEvening") as Node3D
	var chatter := villagers.get_node_or_null("FernEliChatter") as Node
	_check("Fern and Eli are both in town", fern != null and day_eli != null)
	_check("Eli has an evening placement", evening_eli != null)
	_check("the pair chatter node is in town", chatter != null)
	if fern == null or day_eli == null or evening_eli == null or chatter == null:
		return

	_check("Eli's day spot is on Fern's route", absf(day_eli.position.x - 12.0) < 0.1)
	_check("Eli's evening placement runs 18-21", (
		bool(evening_eli.get("scheduled"))
		and int(evening_eli.get("active_from_hour")) == 18
		and int(evening_eli.get("active_to_hour")) == 21
	))
	_check("Fern has a speech bubble", fern.get_node_or_null("PairSpeechBubble") != null)
	_check("day Eli has a speech bubble", day_eli.get_node_or_null("PairSpeechBubble") != null)
	_check("evening Eli has a speech bubble", evening_eli.get_node_or_null("PairSpeechBubble") != null)
	_check("the day game has six lines", chatter.call("line_count", &"day") == 6)
	_check("the grammar lesson has six lines", chatter.call("line_count", &"evening") == 6)

	var fern_bubble := fern.get_node_or_null("PairSpeechBubble") as Label3D
	var day_bubble := day_eli.get_node_or_null("PairSpeechBubble") as Label3D
	var eve_bubble := evening_eli.get_node_or_null("PairSpeechBubble") as Label3D

	var old_hour := WorldClock.hour
	WorldClock.hour = 10.0
	_check("mid-morning is play time", chatter.call("_mode") == &"day")
	# Obstacles can keep them apart: after a wait they are asked over instead.
	fern.global_position = Vector3(-20.0, 0.05, 3.0)
	day_eli.global_position = Vector3(12.0, 0.05, -1.0)
	for i in 18:
		chatter.call("_check")
	_check("a long wait calls them together", bool(chatter.get("_lured")))
	_check("wandering pauses while they meet", not bool(fern.get("wander")))
	chatter.call("_lure_ready")
	_check("the called-over scene plays", bool(chatter.call("is_playing")))
	for i in 6:
		chatter.call("next_line")
	_check("wandering resumes after the scene", bool(fern.get("wander")))
	(chatter.get_node("PairRepeat") as Timer).stop()

	fern.global_position = Vector3(12.0, 0.05, -1.0)
	day_eli.global_position = Vector3(13.0, 0.05, -1.0)
	chatter.call("_check")
	_check("nearby NPCs start the game on their own", bool(chatter.call("is_playing")))
	for i in 6:
		chatter.call("next_line")
	_check("the automatic scene finishes", not bool(chatter.call("is_playing")))
	_check("the counting game can start", bool(chatter.call("play_now", &"day")))
	_check("the game is playing", bool(chatter.call("is_playing")))
	_check("Eli speaks first", day_bubble.visible and not fern_bubble.visible)
	_check("Eli suggests the hiding game", day_bubble.text.contains("hide"))
	chatter.call("next_line")
	_check("Fern answers", fern_bubble.visible and not day_bubble.visible)
	_check("Fern counts in her own voice", fern_bubble.text.contains("Count ten"))
	for i in 5:
		chatter.call("next_line")
	_check("the game ends after six lines", not bool(chatter.call("is_playing")))
	_check("the bubbles hide when it ends", not fern_bubble.visible and not day_bubble.visible)

	WorldClock.hour = 19.0
	_check("the evening is lesson time", chatter.call("_mode") == &"evening")
	_check("the lesson can start", bool(chatter.call("play_now", &"evening")))
	_check("the evening Eli speaks, not the day one", eve_bubble.visible and not day_bubble.visible)
	_check("Eli teaches the phrase", eve_bubble.text.contains("don't know"))
	for i in 6:
		chatter.call("next_line")
	_check("the lesson ends quietly", not eve_bubble.visible)

	WorldClock.hour = 23.0
	_check("late night has no scene", chatter.call("_mode") == &"none")
	WorldClock.hour = old_hour
	town.queue_free()
	await get_tree().process_frame
