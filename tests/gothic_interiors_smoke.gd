extends Node
## Both optional Gothic rooms must be complete playable scenes, not just
## furniture: a player, a camera, the HUD, the pause menu and a way out.

var _checks := 0
var _failures := 0

const SCENES: Array[String] = [
	"res://features/world/interiors/rooms/gothic_enchanted.tscn",
	"res://features/world/interiors/rooms/gothic_medieval.tscn",
]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	for path in SCENES:
		var packed := load(path) as PackedScene
		_check(packed != null, path + " loads")
		if packed == null:
			continue
		var scene := packed.instantiate() as Node3D
		_check(scene != null, path + " is a Node3D scene")
		if scene == null:
			continue
		add_child(scene)
		await get_tree().process_frame
		await get_tree().process_frame

		var players := scene.find_children("*", "CharacterBody3D", true, false).filter(
			func(node: Node) -> bool: return node.is_in_group(&"player")
		)
		_check(players.size() == 1, path + " has exactly one player")
		var cameras := scene.find_children("*", "Camera3D", true, false)
		_check(not cameras.is_empty(), path + " has a camera")
		_check(scene.find_child("HUD", true, false) != null, path + " has the HUD")
		_check(scene.find_child("PauseMenu", true, false) != null, path + " has the pause menu")
		_check(scene.find_child("ExitDoor", true, false) != null, path + " has a way out")
		_check(scene.find_child("Room", true, false) != null, path + " builds its room shell")

		scene.queue_free()
		await get_tree().process_frame

	print("GOTHIC_INTERIORS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GOTHIC_INTERIORS_SMOKE_OK" if _failures == 0 else "GOTHIC_INTERIORS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
