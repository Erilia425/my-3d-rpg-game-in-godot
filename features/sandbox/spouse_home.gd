class_name SpouseHome
extends Node3D
## Puts the spouse in Rowan's house once the vows are made. The NPC is the
## shipped `npc.tscn`, so dialogue, nameplate and schedule behaviour are the
## same as every villager. Nothing is spawned while unmarried.

const NPC_SCENE := preload("res://features/npc/npc.tscn")


func _ready() -> void:
	if not MarriageLog.is_married():
		return
	var npc := NPC_SCENE.instantiate() as Node3D
	npc.name = "Spouse"
	npc.position = Vector3(2.2, 0.05, 1.0)
	npc.rotation.y = PI
	npc.set("npc_name", MarriageLog.spouse_name())
	npc.set("role", "Spouse")
	npc.set("greeting_lines", PackedStringArray([
		"Home is a strange word to say out loud, but it fits now.",
		"Leave your boots by the door and the day outside with them.",
	]))
	npc.set("scheduled", false)
	npc.set("wander", false)
	npc.set("essential", true)
	add_child(npc)
