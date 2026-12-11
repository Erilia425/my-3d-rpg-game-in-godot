extends Node
## Existing Beekeeper + Auntie Bell art is active, not just source-packed.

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
	_check(ResourceLoader.exists("res://assets/models/characters/thatch_art.glb"), "Beekeeper GLB source exists")
	_check(ResourceLoader.exists("res://assets/models/characters/auntie_bell_art.glb"), "Auntie Bell GLB source exists")
	_check(ResourceLoader.exists("res://assets/from_2d/sprites/auntie_bell.png"), "Auntie Bell original art retained")
	_check(ResourceLoader.exists("res://assets/from_2d/frames/auntie_bell.tres"), "Auntie Bell frames retained")

	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "town scene loads")
		_finish()
		return
	var town := packed.instantiate()
	add_child(town)
	await get_tree().process_frame

	var beekeeper = town.get_node_or_null("Villagers/Thatch") as Npc
	var bell = town.get_node_or_null("Villagers/AuntieBell") as Npc
	_check(beekeeper != null, "Beekeeper placement")
	_check(bell != null, "Auntie Bell placement")

	for npc in [beekeeper, bell]:
		if npc == null:
			continue
		var art: Node = npc.find_child("GlbArt", true, false)
		_check(art == null or not (art as Node3D).visible, "%s optional GLB is hidden" % npc.name)
		var model: Node = npc.find_child("Model", true, false)
		if model != null:
			var sprite_count := 0
			var hidden_sprite_count := 0
			for child in model.get_children():
				if child is Sprite3D or child is AnimatedSprite3D:
					sprite_count += 1
					if not (child as Node3D).visible:
						hidden_sprite_count += 1
			_check(sprite_count > 0, "%s original sprite retained" % npc.name)
			_check(sprite_count - hidden_sprite_count > 0, "%s original sprite is visible" % npc.name)

	_check(beekeeper != null and beekeeper.role == "Beekeeper", "Beekeeper role")
	_check(beekeeper != null and not beekeeper.npc_name.is_empty(), "Beekeeper name")
	_check(bell != null and bell.npc_name == "Auntie Bell", "Auntie Bell name")

	var bakery := load("res://features/world/interiors/bakery_interior.tscn") as PackedScene
	if bakery != null:
		var interior := bakery.instantiate()
		add_child(interior)
		await get_tree().process_frame
		var bakery_bell = interior.get_node_or_null("AuntieBell") as Npc
		_check(bakery_bell != null, "Auntie Bell bakery placement")
		var bakery_art := bakery_bell.find_child("GlbArt", true, false) as Node3D if bakery_bell != null else null
		_check(bakery_art == null or not bakery_art.visible, "Auntie Bell bakery optional GLB is hidden")
		_check(bakery_bell != null and bakery_bell.find_child("AnimatedSprite", true, false) != null, "Auntie Bell bakery original art")
		interior.free()

	town.free()
	_finish()


func _finish() -> void:
	print("BEEKEEPER_AUNTIE_ART_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("BEEKEEPER_AUNTIE_ART_SMOKE_OK" if _failures == 0 else "BEEKEEPER_AUNTIE_ART_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
