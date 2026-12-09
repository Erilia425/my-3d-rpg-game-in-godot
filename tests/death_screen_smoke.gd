extends Node
## Death must stop the run and offer the two honest ways out.

var _checks := 0
var _failed: Array[String] = []


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		print("  PASS: %s" % label)
	else:
		_failed.append(label)
		push_error("FAIL: %s" % label)


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	var root := Node3D.new()
	root.name = "DeathTestRoot"
	add_child(root)
	var player: Node = (preload("res://features/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	var hud: Node = (preload("res://features/ui/hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await get_tree().process_frame
	await get_tree().process_frame

	var screen: Node = hud.find_child("DeathScreen", true, false)
	_check(screen != null, "HUD carries a death screen")
	if screen == null:
		_finish()
		return
	_check(not bool(screen.call("is_showing")), "it starts hidden")

	var health: Node = player.get_node("%HealthComponent")
	health.call("take_damage", 9999.0)
	await get_tree().process_frame
	await get_tree().process_frame

	_check(bool(screen.call("is_showing")), "death shows the screen")
	_check(UiPause.is_active(), "death pauses the world")
	var load_button: Node = screen.find_child("LoadButton", true, false)
	var menu_button: Node = screen.find_child("MenuButton", true, false)
	_check(load_button != null, "there is a load-last-save action")
	_check(menu_button != null, "there is a main-menu action")
	_check(String((load_button as Button).text).contains("save") or String((load_button as Button).text).contains("Load"),
		"the load action names the save")

	screen.call("hide_death")
	await get_tree().process_frame
	_check(not bool(screen.call("is_showing")), "it can be dismissed")
	_check(not UiPause.is_active(), "dismissing releases the pause")

	_finish()


func _finish() -> void:
	root_free()
	if _failed.is_empty():
		print("DEATH_SCREEN_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("DEATH_SCREEN_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)


func root_free() -> void:
	var root := get_node_or_null("DeathTestRoot")
	if root != null:
		root.queue_free()
