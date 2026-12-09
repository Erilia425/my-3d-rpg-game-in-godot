extends Node
## Checks the graveyard additions: a new lore-supported enemy, a hiding cabinet
## beside the graves, and a dread volume that makes fog surges more dangerous.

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
	var town: Node = (preload("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame

	var realm: Node = town.find_child("Realm", true, false)
	_check(realm != null, "town has a Realm")

	var cabinet: Node = town.find_child("CemeteryHidingCabinet", true, false)
	_check(cabinet != null, "a hiding cabinet stands by the graves")
	if cabinet != null:
		_check(cabinet.is_in_group(&"interactable"), "the cabinet is interactable")
		_check(String(cabinet.call("get_interaction_text")).contains("Hide"), "prompt offers hiding")

	var shadow_a: Node = town.find_child("LooseShadowA", true, false)
	var shadow_b: Node = town.find_child("LooseShadowB", true, false)
	_check(shadow_a != null and shadow_b != null, "two Loose Shadows haunt the graves")
	if shadow_a != null and shadow_b != null:
		_check(shadow_a.is_in_group(&"enemy"), "the shadow is a real enemy")
		_check(shadow_a.is_in_group(&"saveable"), "the shadow persists")
		_check(
			String(shadow_a.call("get_save_id")) != String(shadow_b.call("get_save_id")),
			"each shadow has its own save id"
		)
		var model: Node = shadow_a.get_node_or_null("Model")
		_check(model != null and model.get_child_count() >= 4, "the shadow has its own built model")
		var reused_sprite := false
		for child in shadow_a.find_children("*", "Sprite3D", true, false):
			reused_sprite = true
		_check(not reused_sprite, "the shadow reuses no sprite art")
		# Save contract round trip: dead stays dead.
		shadow_a.call("load_data", {"dead": true})
		_check(bool(shadow_a.get("dead")), "a dead shadow loads back dead")
		shadow_a.call("load_data", {"dead": false})

	var dread: Node = town.find_child("CemeteryDread", true, false)
	_check(dread != null, "the graves carry a dread volume")
	var fog: Node = town.find_child("FogSurge", true, false)
	_check(fog != null, "town has a fog surge")

	if dread != null and fog != null:
		_check(bool(dread.call("is_armed")), "the dread volume found the fog")
		var base_interval := float(fog.get("summon_interval"))
		fog.call("set_local_danger", true)
		_check(bool(fog.call("get_local_danger")), "local danger can be raised")
		var fast_interval := float(fog.call("get_effective_summon_interval"))
		_check(fast_interval < base_interval, "the graveyard summons faster (%.2f < %.2f)" % [fast_interval, base_interval])
		var local_scene: PackedScene = fog.get("local_summon_scene")
		_check(local_scene != null, "the graveyard has its own fog creature")
		if local_scene != null:
			_check(
				resource_path_of(local_scene).contains("loose_shadow"),
				"the graveyard summons the Loose Shadow"
			)
		fog.call("set_local_danger", false)
		_check(not bool(fog.call("get_local_danger")), "leaving the graves calms the fog")
		_check(
			is_equal_approx(float(fog.call("get_effective_summon_interval")), base_interval),
			"normal surges keep their tuned interval"
		)

	# Hiding actually hides: noise and scent drop to nothing.
	var player: Node = town.find_child("Player", true, false)
	_check(player != null, "town has a player")
	if player != null and cabinet != null:
		player.call("enter_hiding", cabinet)
		_check(bool(player.call("is_hidden")), "the player can enter the cabinet")
		_check(float(player.call("get_noise_level")) <= 0.15, "a hidden player makes no noise")
		_check(float(player.call("get_scent_level")) <= 0.15, "a hidden player leaves no scent")
		player.call("leave_hiding")
		_check(not bool(player.call("is_hidden")), "the player can leave the cabinet")
		_check(float(player.call("get_noise_level")) > 0.15, "noise returns after leaving")

	_finish()


func resource_path_of(scene: PackedScene) -> String:
	return scene.resource_path


func _finish() -> void:
	if _failed.is_empty():
		print("GRAVEYARD_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("GRAVEYARD_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
