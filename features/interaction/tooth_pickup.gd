class_name ToothPickup
extends StaticBody3D
## One individually recoverable tooth. A tooth adds one of the player's
## existing Anchor charges; it is not ordinary inventory or currency.

@export var save_id: StringName = &""
@export var tooth_kind: StringName = &"incisor"
@export var tooth_name: String = "Tooth"
@export_multiline var lore_line: String = "A name kept safe in the Hollow."
@export var build_fallback_visual: bool = true

var collected := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	if not save_id.is_empty():
		add_to_group(&"saveable")
	add_to_group(&"interactable")
	if build_fallback_visual:
		_build_fallback_visual()
	var shape := CollisionShape3D.new()
	shape.name = "ToothCollision"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.085
	shape.shape = sphere
	shape.position.y = 0.13
	add_child(shape)
	if not visible:
		collision_layer = 0
	TownParts.merge_children(self)


func get_interaction_text() -> String:
	return "Take %s" % tooth_name if not collected else ""


func get_secondary_interaction_text() -> String:
	return "Look at %s" % tooth_name if not collected else ""


func secondary_interact() -> bool:
	if collected:
		return false
	Events.dialogue_requested.emit(tooth_name, "A tooth in the Hollow", PackedStringArray([lore_line]))
	return true


func interact(interactor: Node) -> void:
	if collected or interactor == null or not interactor.has_method("get_stats_component"):
		return
	var stats := interactor.call("get_stats_component") as StatsComponent
	if stats == null:
		return

	# Recovering a physical tooth and receiving an Anchor charge are separate.
	# The tooth remains recovered even when every Anchor slot is already full.
	var anchor_granted := stats.grant_anchoring(1)
	collected = true
	visible = false
	collision_layer = 0
	WorldState.add_counter(&"counter.teeth_collected", 1)
	if not save_id.is_empty():
		WorldState.set_fact(StringName("fact.tooth.%s" % save_id), true)

	if anchor_granted == 1:
		Events.notification_requested.emit("%s recovered. Anchor charge increased." % tooth_name)
	else:
		Events.notification_requested.emit("%s recovered. No Anchor slot is free." % tooth_name)


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"collected": collected}


func load_data(data: Dictionary) -> void:
	collected = bool(data.get("collected", false))
	if collected:
		visible = false
		collision_layer = 0


func _build_fallback_visual() -> void:
	var crown := TownParts.material(Color(0.92, 0.88, 0.75, 1), 0.58)
	var root := TownParts.material(Color(0.58, 0.44, 0.3, 1), 0.9)
	match tooth_kind:
		&"canine":
			TownParts.cone(self, "ToothCrown", Vector3(0, 0.095, 0), 0.055, 0.14, crown, 8)
		&"molar":
			TownParts.box(self, "ToothCrown", Vector3(0, 0.09, 0), Vector3(0.14, 0.09, 0.12), crown)
		_:
			TownParts.sphere(self, "ToothCrown", Vector3(0, 0.09, 0), 0.06, 0.12, crown)
	TownParts.cylinder(self, "ToothRoot", Vector3(0, 0.025, 0), 0.022, 0.012, 0.055, root, Vector3.ZERO, 7)
