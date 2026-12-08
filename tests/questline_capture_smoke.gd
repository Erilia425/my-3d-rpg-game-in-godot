extends Node
## Hunter's kill-or-capture accepts independent kill and capture completion.

var _checks := 0
var _failures := 0

const QUEST := &"quest.hunters_last_trail"
const OBJECTIVE := &"kill_or_capture_beast"

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://scenes/questlines/hunters_last_trail.tscn") as PackedScene
	_check(packed != null, "Hunter scene")
	if packed == null:
		_finish()
		return
	var scene := packed.instantiate()
	add_child(scene)
	await get_tree().process_frame

	var hound = scene.find_child("QuestEnemy_kill_or_capture_beast", true, false) as MarrowHound
	_check(hound != null, "kill-or-capture uses real MarrowHound")
	if hound == null:
		scene.free()
		_finish()
		return
	_check(hound.capturable, "hound can be captured")
	_check(hound.is_in_group(&"interactable"), "hound interactable")
	_check(hound.get_interaction_text() == "Capture", "capture verb shown")
	_check(_relay_attached(hound, &"QuestlineDeathRelay"), "kill relay attached")
	_check(_relay_attached(hound, &"QuestlineCaptureRelay"), "capture relay attached")

	var objectives := QuestlineExpansion.objective_list(QUEST)

	# Capture path, ordered objectives first.
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()
	QuestLog.start(QUEST)
	QuestlineExpansion.mark_speak(QUEST)
	for objective in objectives:
		var id := StringName(objective.get("id", &""))
		if id == OBJECTIVE:
			break
		if not QuestlineExpansion.objective_done(QUEST, id):
			QuestlineExpansion.mark_objective(QUEST, id)
	hound.interact(scene)
	_check(QuestlineExpansion.objective_done(QUEST, OBJECTIVE), "capture satisfies objective independently of killing")
	_check(QuestLog.is_active(QUEST), "objective does not bypass return-to-NPC completion")
	_check(hound.save_data().get("captured", false), "captured saved")
	_check(not hound.visible and hound.dead, "captured hound hidden and disabled")
	_check(Progression.get_coins() == 0, "capture does not trigger kill rewards")

	# Kill path on a fresh matching placement, using shipped health's died
	# signal. Quest completion remains mutually exclusive through QuestLog.
	var kill_hound := MarrowHound.new()
	add_child(kill_hound)
	await get_tree().process_frame
	var kill_relay := QuestlineDeathRelay.new()
	kill_relay.quest_id = QUEST
	kill_relay.objective_id = OBJECTIVE
	kill_hound.add_child(kill_relay)
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()
	QuestLog.start(QUEST)
	QuestlineExpansion.mark_speak(QUEST)
	for objective in objectives:
		var id := StringName(objective.get("id", &""))
		if id == OBJECTIVE:
			break
		if not QuestlineExpansion.objective_done(QUEST, id):
			QuestlineExpansion.mark_objective(QUEST, id)
	kill_hound._health.died.emit()
	_check(QuestlineExpansion.objective_done(QUEST, OBJECTIVE), "kill still satisfies objective")
	_check(not kill_hound.captured, "kill is not mislabeled capture")

	scene.free()
	kill_hound.free()
	_finish()


func _relay_attached(enemy: Node, relay_class: StringName) -> bool:
	for child in enemy.get_children():
		if relay_class == &"QuestlineCaptureRelay" and child is QuestlineCaptureRelay:
			return true
		if relay_class == &"QuestlineDeathRelay" and child is QuestlineDeathRelay:
			return true
	return false


func _finish() -> void:
	print("QUESTLINE_CAPTURE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("QUESTLINE_CAPTURE_SMOKE_OK" if _failures == 0 else "QUESTLINE_CAPTURE_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
