class_name ThreadCache
extends StaticBody3D
## A memory Lirael bound in silk and left in a wall.
##
## Invisible and untouchable until the player wins the Spider Mother fight and
## gains **Thread Sight**; from then on it appears to them and nobody else. It
## still cannot be read without a **Memory Lantern**, which is the point of the
## boss reward chain: the spindle shows you the seam, the craft lets you open it.
##
## `WildCaves` builds these at runtime in the lair and gives each a stable
## `save_id`, so "already read" survives a save exactly like a chest.

const LANTERN := &"item.memory_lantern"
const REVEAL_INTERVAL := 0.4

@export var save_id: StringName = &""
## Optional lore entry revealed by reading this memory.
@export var lore_entry: StringName = &""
@export var memory_title: String = "A Silk-Bound Memory"
@export var memory_role: String = "A Silk-Bound Memory"
@export_multiline var memory_lines: PackedStringArray = PackedStringArray(
	["The silk holds a shape the way a hand holds water: carefully, and not for long."]
)
@export var reward_items: Array[StringName] = [&"item.marrow_silk", &"item.memory_honey"]
@export var reward_amounts: Array[int] = [2, 1]

var opened := false
var _revealed := false
var _poll := 0.0
var _silk: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group(&"interactable")
	add_to_group(&"thread_memory")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	_build_visual()
	_hide_until_seen()


## --- look ------------------------------------------------------------------


func _build_visual() -> void:
	var thread := _material(Color(0.86, 0.82, 0.74, 1), 0.9)
	var glow := _material(Color(0.95, 0.78, 0.42, 1), 0.45)
	glow.emission_enabled = true
	glow.emission = Color(0.9, 0.66, 0.28, 1)
	glow.emission_energy_multiplier = 0.6

	_silk = MeshInstance3D.new()
	_silk.name = "SilkBundle"
	var bundle := SphereMesh.new()
	bundle.radius = 0.44
	bundle.height = 0.9
	_silk.mesh = bundle
	_silk.material_override = thread
	_silk.position = Vector3(0, 0.46, 0)
	_silk.scale = Vector3(1.0, 1.15, 1.0)
	add_child(_silk)

	for i in 5:
		var strand := MeshInstance3D.new()
		strand.name = "Strand%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(0.035, 0.72, 0.035)
		strand.mesh = box
		strand.material_override = thread
		var angle := TAU * float(i) / 5.0
		strand.position = Vector3(cos(angle) * 0.32, 0.42, sin(angle) * 0.32)
		strand.rotation = Vector3(0.24 * cos(angle), angle, 0.24 * sin(angle))
		add_child(strand)

	var light := OmniLight3D.new()
	light.name = "CacheGlow"
	light.position = Vector3(0, 0.7, 0)
	light.light_color = Color(1.0, 0.7, 0.32, 1)
	light.light_energy = 0.55
	light.omni_range = 2.6
	light.shadow_enabled = false
	add_child(light)

	_shape = CollisionShape3D.new()
	_shape.name = "Collision"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	_shape.shape = sphere
	_shape.position = Vector3(0, 0.45, 0)
	add_child(_shape)

	collision_mask = 0


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## --- Thread Sight ----------------------------------------------------------


func _hide_until_seen() -> void:
	_revealed = false
	visible = false
	collision_layer = 0
	set_process(true)


func _reveal() -> void:
	_revealed = true
	visible = true
	collision_layer = 16 # interactable only; a cache is not a wall
	if opened:
		_apply_opened()
	set_process(false)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = REVEAL_INTERVAL
	if BossRewards.has_ability(&"thread_sight"):
		_reveal()


## Used by the Memory Bow: show this cache briefly even without Thread Sight.
## Reading it still needs the Memory Lantern; the bow is only a scout.
func force_reveal(seconds: float) -> void:
	if opened or _revealed:
		return
	_revealed = true
	visible = true
	collision_layer = 16
	set_process(false)
	if BossRewards.has_ability(&"thread_sight"):
		return
	await get_tree().create_timer(maxf(seconds, 0.5), false).timeout
	if not is_inside_tree() or opened:
		return
	if not BossRewards.has_ability(&"thread_sight"):
		_hide_until_seen()


# --- interaction -----------------------------------------------------------


func _has_lantern(interactor: Node) -> bool:
	var inventory := _inventory_of(interactor)
	return inventory != null and inventory.has_item(LANTERN)


func get_interaction_text() -> String:
	if not _revealed or opened:
		return ""
	return "Read with the Memory Lantern"


func interact(interactor: Node) -> void:
	if not _revealed or opened:
		return

	if not _has_lantern(interactor):
		Events.notification_requested.emit(
			"The silk keeps its writing. You need a lantern that remembers."
		)
		return

	opened = true
	# A slotted ability deepens through use. The base reveal never depends on
	# slots, so two owned abilities can always both be read.
	if Progression.has_boss_ability(&"thread_sight") and Progression.is_ability_active(&"thread_sight"):
		Progression.record_ability_use(&"thread_sight", 3)
	_apply_opened()
	if not lore_entry.is_empty():
		LoreDatabase.discover(lore_entry)
	Events.dialogue_requested.emit(memory_title, memory_role, memory_lines)
	for index in reward_items.size():
		var amount := reward_amounts[index] if index < reward_amounts.size() else 1
		_give(interactor, reward_items[index], amount)


func _apply_opened() -> void:
	if _silk != null:
		_silk.scale = Vector3(1.0, 0.45, 1.0)
		_silk.position = Vector3(0, 0.22, 0)
	# An opened cache is still something you can see, just not use.
	collision_layer = 0


func _give(interactor: Node, item_id: StringName, amount: int) -> void:
	var data := ItemDatabase.get_item(item_id)
	var inventory := _inventory_of(interactor)
	if data == null or inventory == null or amount <= 0:
		return
	if inventory.add_item(data, amount) > 0:
		Events.notification_requested.emit("%s acquired" % data.display_name)


func _inventory_of(interactor: Node) -> InventoryComponent:
	if interactor == null or not is_instance_valid(interactor):
		return null
	if interactor.has_method("get_inventory_component"):
		return interactor.call("get_inventory_component") as InventoryComponent
	return interactor.get_node_or_null("InventoryComponent") as InventoryComponent


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"opened": opened}


func load_data(data: Dictionary) -> void:
	opened = bool(data.get("opened", false))
	if opened and _revealed:
		_apply_opened()
