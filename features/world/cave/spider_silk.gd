class_name SpiderSilk
extends RefCounted
## Every cave spider leaves silk behind, even when its own drop is a quest key
## or a thread. This keeps "spiders drop string" true for all of them without
## changing what any existing hunt or recipe already gives.

const PICKUP := preload("res://features/interaction/world_pickup.tscn")
const ITEM_ID: StringName = &"item.spider_silk_bundle"


static func drop(parent: Node, at: Vector3, save_id: StringName) -> void:
	if parent == null:
		return
	var pickup := PICKUP.instantiate() as StaticBody3D
	if pickup == null:
		return
	pickup.name = "SpiderSilk_%s" % String(save_id).replace(".", "_")
	pickup.set("item_id", ITEM_ID)
	pickup.set("amount", 1)
	if not save_id.is_empty():
		pickup.set("save_id", StringName("silk.%s" % save_id))
	var data := ItemDatabase.get_item(ITEM_ID)
	if data != null and data.icon != null:
		pickup.set("sprite_texture", data.icon)
	parent.add_child(pickup)
	pickup.global_position = at + Vector3(-0.35, 0.4, 0.0)
