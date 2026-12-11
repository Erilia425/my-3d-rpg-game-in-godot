extends Node
## The nine Blender GLBs sit at the exact nodes that used 2D sprites.

const GLBS := [
	"res://assets/models/characters/ghost_spider.glb",
	"res://assets/models/characters/thatch.glb",
	"res://assets/models/characters/blind_seamstress.glb",
	"res://assets/models/characters/little_eli.glb",
	"res://assets/models/characters/little_elis_rabbit.glb",
	"res://assets/models/props/wildflowers.glb",
	"res://assets/models/props/woven_basket.glb",
	"res://assets/models/props/herb_bundle.glb",
	"res://assets/models/props/potion.glb",
	"res://assets/models/characters/thatch_art.glb",
	"res://assets/models/characters/auntie_bell_art.glb",
	"res://assets/models/characters/little_eli_art.glb",
	"res://assets/models/characters/ghost_spider_art.glb",
	"res://assets/models/characters/rabbit_art.glb",
	"res://assets/models/props/wildflowers_art.glb",
	"res://assets/models/props/woven_basket_art.glb",
]

var _checks := 0
var _failed := 0


func _ready() -> void:
	for path in GLBS:
		_check(ResourceLoader.exists(path), path + " exists")
		_check(load(path) is PackedScene, path + " loads")
	await _check_scenes()
	print("THREE_D_CHECKS=%d FAILED=%d" % [_checks, _failed])
	print("THREE_D_ASSETS_SMOKE_OK" if _failed == 0 else "THREE_D_ASSETS_SMOKE_FAILED")
	get_tree().quit(1 if _failed > 0 else 0)


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: " + label)


func _has_painted_material(root: Node, path: String) -> bool:
	var node := root.get_node_or_null(path)
	if node == null:
		return false
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		var mat := mi.material_override as StandardMaterial3D
		if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mat = mi.mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null and mat.albedo_texture != null:
			return true
	return false


func _has_art(root: Node, path: String) -> bool:
	var node := root.get_node_or_null(path)
	return node != null and node.get_node_or_null("GlbArt") != null


func _check_original_npc(root: Node, path: String, label_text: String) -> void:
	var model := root.get_node_or_null(path) as Node3D
	_check(model != null, label_text + " model exists")
	if model == null:
		return
	var original_visible := false
	for sprite in model.find_children("*", "Sprite3D", true, false):
		if (sprite as Node3D).visible:
			original_visible = true
	for sprite in model.find_children("*", "AnimatedSprite3D", true, false):
		if (sprite as Node3D).visible:
			original_visible = true
	_check(original_visible, label_text + " uses original 2D art")
	var replacement := model.get_node_or_null("GlbArt") as Node3D
	_check(replacement == null or not replacement.visible, label_text + " 3D replacement is hidden")


func _check_scenes() -> void:
	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	_check_original_npc(town, "Villagers/Thatch/Model", "Thatch")
	_check_original_npc(town, "Villagers/AuntieBell/Model", "Auntie Bell")
	_check_original_npc(town, "Villagers/LittleEliMarket/Model", "Little Eli")
	_check_original_npc(town, "ForestEdge/GhostSpider/Visual", "Ghost Spider")
	_check(_has_art(town, "Forage/HealingHerbPatch"), "the herb bundle uses the GLB")
	_check(_has_art(town, "Forage/CleanWaterFlask"), "the glass jar uses the GLB")
	_check(_has_art(town, "Props/Flowers018"), "the flower patch uses the GLB")
	_check_original_npc(town, "Villagers/LittleEliEvening/Model", "evening Eli")
	town.queue_free()
	await get_tree().process_frame

	for entry in [
		["res://features/world/interiors/bakery_interior.tscn", "AuntieBell/Model"],
		["res://features/world/interiors/bakery_interior.tscn", "AfternoonCustomer/Model"],
		["res://features/world/interiors/rooms/beekeeper_cottage.tscn", "Thatch/Model"],
		["res://features/world/interiors/rooms/garden_cottage.tscn", "LittleEli/Model"],
	]:
		var packed := load(String(entry[0])) as PackedScene
		var room := packed.instantiate() as Node3D
		add_child(room)
		await get_tree().process_frame
		_check_original_npc(room, String(entry[1]), entry[0] + " -> " + String(entry[1]))
		room.queue_free()
		await get_tree().process_frame

	var garden := (load("res://features/world/interiors/rooms/garden_cottage.tscn") as PackedScene).instantiate() as Node3D
	add_child(garden)
	await get_tree().process_frame
	var rabbit_root := garden.get_node_or_null("MisterRabbit") as Node3D
	var replacement := rabbit_root.find_child("GlbArt", true, false) if rabbit_root != null else null
	_check(replacement == null, "Mister Rabbit has no injected 3D replacement")
	var original_body := rabbit_root.find_child("Body", true, false) as MeshInstance3D if rabbit_root != null else null
	_check(original_body != null and original_body.visible, "Mister Rabbit's original body remains visible")
	garden.queue_free()
	await get_tree().process_frame
