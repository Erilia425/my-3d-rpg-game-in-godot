extends Node
## Windowed performance sample. Headless Godot uses a dummy renderer, so this
## scene must be run without `--headless` to report real FPS and draw calls.
##
##   godot --path . tests/performance_fps.tscn

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://scenes/town.tscn") as PackedScene
	_check(packed != null, "town scene loads")
	if packed == null:
		_finish()
		return
	var town := packed.instantiate() as Node3D
	add_child(town)
	for i in 8:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout

	print("--- WINDOWED TOWN SAMPLE ---")
	print("fps: %d" % Engine.get_frames_per_second())
	print(
		"draw calls: %d" % int(
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		)
	)
	print(
		"primitives: %d" % int(
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		)
	)
	print(
		"objects in frame: %d" % int(
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		)
	)
	print("PERF_FPS_OK")
	town.queue_free()
	_finish()


func _finish() -> void:
	print("PERF_FPS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
