extends Node3D
## Developer-only equipment lab. Not part of the story and not reachable from
## the menu: run `tests/equipment_lab.tscn` with F6 in the editor.
##
## The real new-game room stays basic (iron sword + leather armour). This room
## exists so the whole roster can be tried without placing everything in the
## player's actual start.

const BENCH := preload("res://features/crafting/crafting_station.tscn")
const ENEMY := preload("res://features/combat/enemy.tscn")


## A crate that grants a list of items. Repeatable and unsaved on purpose: a
## developer lab should reset every run.
class KitCrate extends StaticBody3D:
	var items: Array = []
	var amounts: Array = []
	var label_text: String = "Kit"

	func _ready() -> void:
		add_to_group(&"interactable")
		collision_layer = 17
		collision_mask = 0

		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.2, 0.7, 0.8)
		body.mesh = box
		body.material_override = _material()
		body.position = Vector3(0, 0.35, 0)
		add_child(body)

		var lid := MeshInstance3D.new()
		var lid_box := BoxMesh.new()
		lid_box.size = Vector3(1.28, 0.12, 0.88)
		lid.mesh = lid_box
		lid.material_override = _material()
		lid.position = Vector3(0, 0.75, 0)
		add_child(lid)

		var shape := CollisionShape3D.new()
		var shape_box := BoxShape3D.new()
		shape_box.size = Vector3(1.2, 0.8, 0.8)
		shape.shape = shape_box
		shape.position = Vector3(0, 0.4, 0)
		add_child(shape)

		var label := Label3D.new()
		label.text = label_text
		label.position = Vector3(0, 1.25, 0)
		label.font_size = 28
		label.pixel_size = 0.0035
		label.outline_size = 10
		label.modulate = Color(1.0, 0.9, 0.66, 1)
		label.outline_modulate = Color(0.04, 0.04, 0.04, 1)
		add_child(label)

	func _material() -> StandardMaterial3D:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.48, 0.35, 0.22, 1)
		material.roughness = 0.9
		return material

	func get_interaction_text() -> String:
		return "Open %s" % label_text

	func interact(interactor: Node) -> void:
		var inventory: InventoryComponent = null
		if interactor != null and interactor.has_method("get_inventory_component"):
			inventory = interactor.call("get_inventory_component") as InventoryComponent
		if inventory == null:
			return

		var given := 0
		for index in items.size():
			var item_id: StringName = items[index]
			var data := ItemDatabase.get_item(item_id)
			var amount := int(amounts[index]) if index < amounts.size() else 1
			if data != null:
				given += inventory.add_item(data, amount)
		Events.notification_requested.emit("%d items added to the bag" % given)


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_environment()
	_shell()
	_crates()
	_bench()
	_dummy()
	_lights()


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.06, 0.07, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.5, 0.5, 0.55, 1)
	environment.ambient_light_energy = 0.4

	var world := WorldEnvironment.new()
	world.name = "LabEnvironment"
	world.environment = environment
	add_child(world)


func _shell() -> void:
	var tile := TownParts.material(Color(0.32, 0.32, 0.35, 1), 0.95)
	var wall := TownParts.material(Color(0.4, 0.38, 0.36, 1), 0.9)

	TownParts.box(self, "Floor", Vector3(0, -0.2, 0), Vector3(16, 0.4, 14), tile)
	TownParts.collision(self, Vector3(16, 0.4, 14), Vector3(0, -0.2, 0))
	TownParts.box(self, "Ceiling", Vector3(0, 3.4, 0), Vector3(16, 0.2, 14), wall)

	for side in [-1.0, 1.0]:
		TownParts.box(
			self, "WallX", Vector3(side * 8.2, 1.7, 0),
			Vector3(0.4, 3.4, 14), wall
		)
		TownParts.collision(
			self, Vector3(0.4, 3.4, 14), Vector3(side * 8.2, 1.7, 0)
		)
		TownParts.box(
			self, "WallZ", Vector3(0, 1.7, side * 7.2),
			Vector3(16, 3.4, 0.4), wall
		)
		TownParts.collision(
			self, Vector3(16, 3.4, 0.4), Vector3(0, 1.7, side * 7.2)
		)

	var sign := Label3D.new()
	sign.name = "LabSign"
	sign.text = "Equipment Lab — developer room"
	sign.position = Vector3(0, 3.0, -6.8)
	sign.font_size = 40
	sign.pixel_size = 0.004
	sign.outline_size = 12
	sign.modulate = Color(1.0, 0.92, 0.7, 1)
	sign.outline_modulate = Color(0.03, 0.03, 0.03, 1)
	add_child(sign)


func _crates() -> void:
	_add_crate(
		"WeaponsCrate", "the weapons crate",
		Vector3(-5.0, 0.0, -3.0),
		[&"item.iron_sword", &"item.iron_spear", &"item.bone_daggers",
		&"item.stonebreaker_hammer", &"item.iron_dagger",
		&"item.hunting_bow", &"item.crossbow", &"item.spore_staff", &"item.memory_bow"],
		[1, 1, 1, 1, 1, 1, 1, 1, 1]
	)
	_add_crate(
		"OutfitsCrate", "the outfit crate",
		Vector3(-2.5, 0.0, -3.0),
		[&"item.leather_armor", &"item.mossweave_outfit", &"item.iron_plate_armor",
		&"item.marrow_silk_armor", &"item.mycelium_armor", &"item.boneguard_armor"],
		[1, 1, 1, 1, 1, 1]
	)
	_add_crate(
		"ToolsCrate", "the tools crate",
		Vector3(0.0, 0.0, -3.0),
		[&"item.axe", &"item.pickaxe", &"item.memory_lantern", &"item.rootwick_lantern"],
		[1, 1, 1, 1]
	)
	_add_crate(
		"MaterialsCrate", "the materials crate",
		Vector3(2.5, 0.0, -3.0),
		[&"item.wood", &"item.iron_ore", &"item.stone", &"item.marrow_silk",
		&"item.heartspore", &"item.living_mycelium", &"item.guardians_cap",
		&"item.hearth_silk_thread", &"item.honey", &"item.flower", &"item.seaglass",
		&"item.arrow", &"item.crossbow_bolt",
		&"item.enchant_hearth", &"item.enchant_ward", &"item.enchant_wind"],
		[10, 10, 10, 5, 5, 5, 3, 5, 5, 5, 5, 40, 20, 2, 2, 2]
	)
	_add_crate(
		"GemsCrate", "the gems crate",
		Vector3(5.0, 0.0, -3.0),
		[&"item.amethyst", &"item.emerald", &"item.ruby", &"item.sapphire", &"item.heartstone"],
		[10, 10, 10, 10, 3]
	)


func _add_crate(
	node_name: String, label: String, at: Vector3,
	items: Array, amounts: Array
) -> void:
	var crate := KitCrate.new()
	crate.name = node_name
	crate.label_text = label
	crate.items = items
	crate.amounts = amounts
	add_child(crate)
	crate.position = at


func _bench() -> void:
	var bench := BENCH.instantiate() as Node3D
	bench.name = "LabBench"
	bench.position = Vector3(0, 0, 2.2)
	add_child(bench)


## A stationary practice dummy with a deep health pool. It never chases or
## strikes back, so reach, stamina cost and damage can be compared safely.
func _dummy() -> void:
	var enemy := ENEMY.instantiate() as Node3D
	enemy.name = "PracticeDummy"
	enemy.set("move_speed", 0.0)
	enemy.set("aggro_range", 0.0)
	add_child(enemy)
	enemy.position = Vector3(4.6, 0.05, 4.2)

	var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.max_health = 500.0
		health.set_health(500.0)


func _lights() -> void:
	for i in 3:
		var light := OmniLight3D.new()
		light.name = "LabLight%d" % i
		light.position = Vector3(-4.5 + float(i) * 4.5, 3.0, 0.5)
		light.light_color = Color(1.0, 0.95, 0.85, 1)
		light.light_energy = 1.4
		light.omni_range = 9.0
		light.shadow_enabled = false
		add_child(light)
