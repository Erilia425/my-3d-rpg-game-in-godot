extends Node
## Real-window rendered output check for the shipped well bucket. Headless
## Godot cannot render; run this scene without `--headless`.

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
	var prop := TownProp.new()
	prop.kind = TownProp.Kind.WELL
	add_child(prop)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.5, 2.0)
	light.light_energy = 3.0
	add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.1, 3.2)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.3, 1.0, 0.0))
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	_check(image != null, "rendered image returned")
	if image != null:
		_check(image.get_width() > 0 and image.get_height() > 0, "rendered image has dimensions")
		_check(image.get_used_rect().size != Vector2i.ZERO, "rendered output is not blank")
		var out_path := ProjectSettings.globalize_path("user://bucket_check.png")
		image.save_png(out_path)
		print(out_path)
	print("BUCKETS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("BUCKETS_SMOKE_OK" if _failures == 0 else "BUCKETS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
