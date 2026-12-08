extends Node
## The visible cast target, not a hard-coded old centre, owns scoring.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var spot := FishingSpot.new()
	add_child(spot)
	await get_tree().process_frame
	spot._build_ui()

	for zone_width in [80.0, 26.0]:
		spot._zone.position = Vector2(180.0, 6.0)
		spot._zone.size = Vector2(zone_width, 22.0)
		spot._marker.position.x = spot._zone.position.x + zone_width * 0.5
		spot._phase = 1
		spot._on_cast()
		_check(absf(spot._cast_quality - 1.0) < 0.001, "perfect visible target scores 1 at zone width %.1f" % zone_width)

	# A marker inside one visible side of the shrunken zone is scored against
	# that shrunken zone rather than the old midpoint.
	spot._zone.position = Vector2(180.0, 6.0)
	spot._zone.size = Vector2(26.0, 22.0)
	spot._marker.position.x = spot._zone.position.x + 3.0
	spot._phase = 1
	spot._on_cast()
	var expected := clampf(1.0 - absf(3.0 - 13.0) / 120.0, 0.0, 1.0)
	_check(absf(spot._cast_quality - expected) < 0.001, "score uses current zone midpoint")

	print("FISHING_CAST_ZONE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FISHING_CAST_ZONE_SMOKE_OK" if _failures == 0 else "FISHING_CAST_ZONE_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
