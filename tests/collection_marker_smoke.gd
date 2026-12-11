extends Node
## The Field Notes "all collected" marker appears only when everything is found.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	WorldState.reset()
	ExplorationLog.reset()

	_check(Collectibles.secret_total() == 14, "all canonical secret facts are listed")
	_check(Collectibles.secret_count() == 0, "nothing is found at a new game")
	_check(not Collectibles.all_found(), "completion marker is hidden at first")

	var packed := load("res://features/ui/field_notes.tscn") as PackedScene
	_check(packed != null, "Field Notes panel loads")
	if packed != null:
		var notes := packed.instantiate() as Control
		add_child(notes)
		await get_tree().process_frame
		notes.call("_refresh")
		var marker := notes.find_child("AllCollectedMarker", true, false) as Label
		_check(marker != null, "completion marker node exists")
		if marker != null:
			_check(not marker.visible, "marker starts hidden")

	for fact in Collectibles.SECRET_FACTS:
		WorldState.set_fact(fact, true)
	_check(Collectibles.secret_count() == Collectibles.secret_total(), "all secrets can be found")
	_check(not Collectibles.all_found(), "places are still required")

	for area in ExplorationLog.AREAS:
		var centre: Vector2 = area["centre"]
		ExplorationLog.check(Vector3(centre.x, 0.0, centre.y))
	_check(ExplorationLog.all_found(), "every place can be recorded")
	_check(Collectibles.all_found(), "completion is reached")

	if packed != null:
		var notes := get_child(get_child_count() - 1) as Control
		notes.call("_refresh")
		var marker := notes.find_child("AllCollectedMarker", true, false) as Label
		if marker != null:
			_check(marker.visible, "marker appears when everything is found")

	WorldState.reset()
	ExplorationLog.reset()
	_finish()


func _finish() -> void:
	print("COLLECTION_MARKER_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("COLLECTION_MARKER_SMOKE_OK" if _failures == 0 else "COLLECTION_MARKER_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
