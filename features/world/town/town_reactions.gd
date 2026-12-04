class_name TownReactions
extends Node3D
## The market's small, visible answer to what the town remembers.
##
## `WorldState` is the memory; this node is the part of it a player can see
## without reading a panel. It owns a handful of code-built props and a few
## rules that decide which of them are on screen, and it re-reads the record
## whenever `Events.town_state_changed` or `Events.day_changed` fires.
##
## It is deliberately *not* a spawner or a second world state: nothing here is
## saved. The props are decided entirely by facts that are already saved, so a
## reload rebuilds the same market without new save fields.
##
## Props are built in code, like the wells, the memory stones and the notice
## board, so the town scene keeps its authored nodes and this pass adds no art
## import. Each prop's anchor is checked against the `world` collision layer at
## load time; a spot that is already occupied is reported instead of quietly
## putting a crate inside a wall.
##
## See AGENTS.md 4.5 (content in data), 6 (signals carry facts) and 10 (no
## per-frame work: this only reacts to two events).

## Rule ids, exposed so content and tests ask by name rather than by index.
const MARKET_LANTERNS := &"market.lanterns"
const MARKET_CRATES := &"market.empty_crates"
const BOARD_GOODS := &"board.goods"
const BOARD_TORN := &"board.torn_notice"

## How far from the town's mood the market has to be before it visibly changes.
const MOOD_UP := 3
const MOOD_DOWN := -3

## One row per prop.
##
## `when` is one of:
## - `&"mood_high"` — the town is doing well (mood at or above `MOOD_UP`)
## - `&"mood_low"`  — the town is doing badly (mood at or below `MOOD_DOWN`)
## - `&"fact.<id>"` — `WorldState.get_fact()` is true
const PROPS: Array[Dictionary] = [
	{
		"id": MARKET_LANTERNS,
		"kind": &"lanterns",
		"when": &"mood_high",
		"offset": Vector3(2.1, 0.0, 0.7),
		"label": "market lanterns",
	},
	{
		"id": MARKET_CRATES,
		"kind": &"crates",
		"when": &"mood_low",
		"offset": Vector3(-2.2, 0.0, 0.6),
		"label": "empty crates",
	},
	{
		"id": BOARD_GOODS,
		"kind": &"goods",
		"when": &"fact.bounty.filled",
		"offset": Vector3(-1.0, 0.0, 1.3),
		"label": "delivered goods",
	},
	{
		"id": BOARD_TORN,
		"kind": &"torn",
		"when": &"fact.bounty.ignored",
		"offset": Vector3(1.1, 0.0, 1.25),
		"label": "torn notice",
	},
]

## prop id -> built Node3D. Built once, then only shown or hidden.
var _props: Dictionary = {}
## prop ids whose spot was already occupied by world geometry.
var _blocked: Dictionary = {}


func _ready() -> void:
	_build_props()
	Events.town_state_changed.connect(_on_town_state_changed)
	Events.day_changed.connect(_on_day_changed)
	refresh()


# --- public API ------------------------------------------------------------


## Re-reads the record and shows or hides each prop. Cheap: a handful of
## visibility writes, no allocation, no tree searches.
func refresh() -> void:
	var mood := WorldState.get_mood()
	for rule in PROPS:
		var id: StringName = rule["id"]
		var prop: Node3D = _props.get(id) as Node3D
		if prop == null:
			continue
		prop.visible = _rule_is_on(rule, mood)


## True when the prop for this rule is on screen.
func is_shown(prop_id: StringName) -> bool:
	var prop: Node3D = _props.get(prop_id) as Node3D
	return prop != null and prop.visible


## How many props exist at all (shown or hidden). Tests use it to prove the
## node really built its content rather than asserting against nothing.
func get_prop_count() -> int:
	return _props.size()


## Prop ids whose anchor was already inside world geometry, so a level edit can
## be caught instead of silently swallowing a crate.
func get_blocked_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: Variant in _blocked.keys():
		ids.append(StringName(key))
	return ids


# --- rules -----------------------------------------------------------------


func _rule_is_on(rule: Dictionary, mood: int) -> bool:
	var when := StringName(rule["when"])
	if when == &"mood_high":
		return mood >= MOOD_UP
	if when == &"mood_low":
		return mood <= MOOD_DOWN
	# Anything else is a `WorldState` fact id, read directly. The table writes
	# the fact's real name, so there is one spelling of it in the whole project.
	return WorldState.get_fact(when)


func _on_town_state_changed() -> void:
	refresh()


func _on_day_changed(_day: int) -> void:
	refresh()


# --- building --------------------------------------------------------------


func _build_props() -> void:
	for rule in PROPS:
		var id: StringName = rule["id"]
		var at: Vector3 = _clear_spot(rule["offset"])
		if at == Vector3.INF:
			_blocked[id] = true
			push_warning(
				"TownReactions: '%s' has no clear floor near this node; nothing was placed"
				% String(rule["label"])
			)
			continue

		var root := Node3D.new()
		root.name = String(id).to_pascal_case().replace(".", "")
		root.position = at
		add_child(root)

		match StringName(rule["kind"]):
			&"lanterns":
				_build_lanterns(root)
			&"crates":
				_build_crates(root)
			&"goods":
				_build_goods(root)
			&"torn":
				_build_torn_notice(root)

		root.visible = false
		_props[id] = root


## The offset when it is open floor, otherwise a stepped-out version of it, or
## `Vector3.INF` when nothing nearby is free.
func _clear_spot(offset: Vector3) -> Vector3:
	for step in 4:
		var candidate := offset + Vector3(0.0, 0.0, 0.8 * float(step))
		var point := to_global(candidate)
		if _is_clear(point):
			return candidate
	return Vector3.INF


## True when nothing on the `world` layer is already standing in a 0.35 m sphere
## at this point. Axis-aligned boxes and small props both answer this honestly,
## which is the same test the fog's summons use before stepping out of the mist.
func _is_clear(point: Vector3) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = 0.35

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, point + Vector3(0, 0.6, 0))
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false

	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _build_lanterns(root: Node3D) -> void:
	var dark := _material(Color(0.22, 0.17, 0.12))
	var glow := _material(Color(1.0, 0.78, 0.42), 0.0)

	for i in 3:
		var x := -0.9 + 0.9 * float(i)
		_placed_box(root, "Post", Vector3(x, 0.85, 0.0), Vector3(0.07, 1.7, 0.07), dark)
		_placed_box(root, "Arm", Vector3(x, 1.66, 0.12), Vector3(0.05, 0.05, 0.3), dark)
		var lamp := MeshInstance3D.new()
		lamp.name = "Lamp"
		var mesh := SphereMesh.new()
		mesh.radius = 0.11
		mesh.height = 0.24
		lamp.mesh = mesh
		lamp.material_override = glow
		lamp.position = Vector3(x, 1.56, 0.26)
		root.add_child(lamp)

		var light := OmniLight3D.new()
		light.name = "LanternLight"
		light.position = Vector3(x, 1.56, 0.26)
		light.light_color = Color(1.0, 0.78, 0.46)
		light.light_energy = 1.3
		light.omni_range = 5.5
		light.shadow_enabled = false
		root.add_child(light)


func _build_crates(root: Node3D) -> void:
	var wood := _material(Color(0.34, 0.27, 0.19))
	var straw := _material(Color(0.55, 0.5, 0.36))

	_placed_box(root, "Crate", Vector3(-0.2, 0.22, 0.0), Vector3(0.44, 0.44, 0.44), wood)
	_placed_box(root, "Crate", Vector3(0.3, 0.17, 0.12), Vector3(0.34, 0.34, 0.34), wood)
	_placed_box(root, "Straw", Vector3(0.02, 0.02, -0.3), Vector3(0.5, 0.04, 0.34), straw)
	# One lean-to plank, so an empty corner reads as leaning on something.
	_placed_box(root, "Plank", Vector3(-0.52, 0.4, 0.16), Vector3(0.06, 0.8, 0.36), wood)


func _build_goods(root: Node3D) -> void:
	var wood := _material(Color(0.38, 0.3, 0.2))
	var sack := _material(Color(0.66, 0.6, 0.44))

	_placed_box(root, "Crate", Vector3(0.0, 0.2, 0.0), Vector3(0.4, 0.4, 0.4), wood)
	for i in 3:
		var bundle := MeshInstance3D.new()
		bundle.name = "Bundle"
		var mesh := SphereMesh.new()
		mesh.radius = 0.13
		mesh.height = 0.24
		bundle.mesh = mesh
		bundle.material_override = sack
		bundle.position = Vector3(-0.12 + 0.12 * float(i), 0.44, 0.0)
		root.add_child(bundle)


func _build_torn_notice(root: Node3D) -> void:
	var wood := _material(Color(0.24, 0.18, 0.12))
	var paper := _material(Color(0.82, 0.78, 0.66))

	_placed_box(root, "Post", Vector3(0.0, 0.7, 0.0), Vector3(0.06, 1.4, 0.06), wood)
	var sheet := MeshInstance3D.new()
	sheet.name = "TornPage"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.3, 0.36, 0.01)
	sheet.mesh = mesh
	sheet.material_override = paper
	sheet.position = Vector3(0.02, 1.18, 0.03)
	# Tilted, as if it has been hanging a while and one corner came free.
	sheet.rotation.z = 0.28
	root.add_child(sheet)


func _placed_box(
	parent: Node3D, node_name: String, at: Vector3, size: Vector3, material: Material
) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	box.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.material_override = material
	box.position = at
	parent.add_child(box)
	return box


func _material(color: Color, roughness: float = 0.94) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if roughness <= 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.2
	return material
