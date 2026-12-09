extends Node
## Final ending + release-credit checks. In-memory only; no save slot is written.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	print(("PASS: " if ok else "FAIL: ") + label_text)
	if not ok:
		_failures += 1

func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	WorldState.reset()
	CaveHunt.reset()
	BossRewards.reset()
	DiscoveryLog.reset()

	# Gate availability follows a real recorded Spider Mother ending.
	var gate := FinalEndingGate.new()
	add_child(gate)
	_check(gate.get_interaction_text().is_empty(), "Final Choice is hidden before an ending")
	CaveHunt.set_outcome(CaveHunt.OUTCOME_RELEASED)
	_check(gate.get_interaction_text() == "Read the Final Choice", "Final Choice appears after Spider Mother")
	_check(ResourceLoader.exists("res://scenes/final_ending.tscn"), "Final ending scene exists")
	gate.queue_free()

	# Reuse canonical Final Choice; show which shipped outcome + verified reward
	# was actually recorded. Test `_ending_text`, not `_ready`, so no autosave.
	var packed := load("res://scenes/final_ending.tscn") as PackedScene
	var ending = packed.instantiate()
	var released_text := String(ending.call("_ending_text"))
	_check(released_text.contains("One day, the web will be full"), "Canonical Final Choice introduction")
	_check(released_text.contains("Eat them all"), "Canonical eat-them-all option")
	_check(released_text.contains("Become whole. Become unbearable"), "Canonical eat consequences")
	_check(released_text.contains("Refuse forever"), "Canonical refuse-forever option")
	_check(released_text.contains("Let herself dissolve into silk"), "Canonical refusal consequences")
	_check(released_text.contains("Release them (the forbidden path)"), "Canonical release option")
	_check(released_text.contains("Break the ledger. Become nobody"), "Canonical release consequences")
	_check(released_text.contains("recorded outcome: released"), "Actual released outcome shown")
	_check(released_text.contains("The Open Spindle"), "Actual released reward shown")
	_check(released_text.contains("Open Spindle") or released_text.contains("item.open_spindle"), "Open spindle listed")
	_check(released_text.contains("item.open_spindle") or released_text.contains("Open Spindle"), "Verified released item reward")
	_check(released_text.contains("150 XP"), "Verified released XP reward")
	_check(released_text.contains("40 coins"), "Verified released coin reward")
	_check(released_text.contains("recipe.memory_lantern"), "Verified recipe unlock")
	_check(released_text.contains("thread_sight"), "Verified ability unlock")
	ending.queue_free()

	# Save-relevant state remains in shipped services; no parallel save block.
	QuestLog.set_flag(&"final_ending.reached")
	var saved_quests := QuestLog.save_data()
	var saved_hunt := CaveHunt.save_data()
	QuestLog.reset()
	CaveHunt.reset()
	QuestLog.load_data(saved_quests)
	CaveHunt.load_data(saved_hunt)
	_check(QuestLog.has_flag(&"final_ending.reached"), "Final ending flag survives QuestLog round-trip")
	_check(CaveHunt.get_outcome() == CaveHunt.OUTCOME_RELEASED, "Spider Mother outcome survives CaveHunt round-trip")

	# Submission credits: README first line + actual CREDITS.md + in-game view.
	var readme := FileAccess.open("res://README.md", FileAccess.READ)
	_check(readme != null, "README can be read")
	if readme != null:
		var first_line := readme.get_line()
		_check(first_line == "[Play the game](https://erilia425.github.io/my-3d-rpg-game-in-godot/)", "README starts with deployed-game link")
	var credits_file := FileAccess.open("res://CREDITS.md", FileAccess.READ)
	_check(credits_file != null, "CREDITS.md exists in project source")
	if credits_file != null:
		var source := credits_file.get_as_text()
		_check(source.contains("# Credits"), "CREDITS.md has credits title")
	_check(FileAccess.file_exists("res://CREDITS.md"), "CREDITS.md remains in res://")

	var credits_script = load("res://features/ui/credits_screen.gd").new()
	var credits_text := String(credits_script.call("_credits_text"))
	_check(credits_text.contains("Poly Haven"), "In-game Credits includes Poly Haven")
	_check(credits_text.contains("Qwantani Dawn (Pure Sky)"), "In-game Credits includes Qwantani Dawn")
	_check(credits_text.contains("Qwantani Night (Pure Sky)"), "In-game Credits includes Qwantani Night")
	_check(credits_text.contains("Kloofendal 43d Clear (Pure Sky)"), "In-game Credits includes Kloofendal 43d Clear")
	_check(credits_text.contains("Kloofendal Misty Morning (Pure Sky)"), "In-game Credits includes Kloofendal Misty Morning")
	_check(credits_text.contains("Kloofendal Overcast (Pure Sky)"), "In-game Credits includes Kloofendal Overcast")
	_check(credits_text.contains("Ron Kapaun"), "In-game Credits includes Fantasy Ruins creator")
	_check(credits_text.contains("3TD Studios"), "In-game Credits includes 3TD Studios")
	_check(credits_text.contains("Kenney"), "In-game Credits includes Kenney")
	_check(credits_text.contains("Luis Zuno"), "In-game Credits includes Luis Zuno")
	_check(credits_text.contains("@ansimuz"), "In-game Credits includes @ansimuz")
	_check(credits_text.contains("Godot Engine 4.7.2"), "In-game Credits includes Godot")
	_check(credits_text.contains("Creative Commons Zero"), "In-game Credits includes CC0")
	_check(credits_text.contains("MIT"), "In-game Credits includes MIT")
	_check(not credits_text.contains("Zivash, Inc."), "In-game Credits no longer ships proprietary notice")
	_check(credits_text.contains("No API keys"), "In-game Credits includes no-secrets notice")
	if credits_script is Node:
		credits_script.queue_free()

	# Scene wiring preserved + additive.
	var spider_lair_text := FileAccess.open("res://features/world/cave/spider_lair.tscn", FileAccess.READ)
	_check(spider_lair_text != null, "SpiderLair can be read")
	if spider_lair_text != null:
		var scene_text := spider_lair_text.get_as_text()
		_check(scene_text.contains("FinalEndingGate"), "SpiderLair has FinalEndingGate")
		_check(scene_text.contains("features/world/final_ending_gate.gd"), "FinalEndingGate script wired")

	print("FINAL_ENDING_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FINAL_ENDING_SMOKE_OK" if _failures == 0 else "FINAL_ENDING_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
