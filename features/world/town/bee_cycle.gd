class_name BeeCycle
extends Node3D
## A small, visible pollen cycle at Thatch's apiary.
##
## Each bee flies hive -> flower -> hive, dwells while it forages or deposits,
## then chooses another flower. It is pure ambient life: no collision, no input
## action, no groups, no save data and no combat. The existing `ApiaryBees`
## particle cloud stays as the background swarm; these are the individuals you
## can follow with your eyes.
##
## Coordinates are local to the apiary yard. TownRealm sets `flower_points`
## (x, z) and `hive_points` (x, y, z) before adding the node as a child.

const STATE_OUTBOUND: StringName = &"outbound"
const STATE_FORAGING: StringName = &"foraging"
const STATE_INBOUND: StringName = &"inbound"
const STATE_DEPOSITING: StringName = &"depositing"
## Logic runs on a 0.1 s tick, never every frame, matching the project's rule
## that small ambient systems use timers rather than per-frame work.
const TICK := 0.1

@export var bee_count: int = 8
@export var cruise_speed: float = 1.8
@export var hover_height: float = 1.05
@export var forage_seconds: float = 2.0
@export var deposit_seconds: float = 1.2

var flower_points: Array[Vector2] = []
var hive_points: Array[Vector3] = []

var _bees: Array[Dictionary] = []
var _acc := 0.0
var _orbit := 0.0
var _round_trips := 0

var _body_mesh: SphereMesh
var _stripe_mesh: SphereMesh
var _body_mat: StandardMaterial3D
var _stripe_mat: StandardMaterial3D
## One body/stripe pair per lore kind. The shared meshes stay the same; only
## the material override changes, so the apiary keeps its small draw count.
var _kind_bodies: Array[StandardMaterial3D] = []
var _kind_stripes: Array[StandardMaterial3D] = []


func _ready() -> void:
	_build()


func _build() -> void:
	if flower_points.is_empty() or hive_points.is_empty():
		return
	_body_mesh = SphereMesh.new()
	_body_mesh.radius = 0.035
	_body_mesh.height = 0.07
	_body_mesh.radial_segments = 6
	_body_mesh.rings = 4
	_stripe_mesh = SphereMesh.new()
	_stripe_mesh.radius = 0.036
	_stripe_mesh.height = 0.072
	_stripe_mesh.radial_segments = 6
	_stripe_mesh.rings = 4
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.95, 0.72, 0.18, 1)
	_body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stripe_mat = StandardMaterial3D.new()
	_stripe_mat.albedo_color = Color(0.12, 0.09, 0.06, 1)
	_stripe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_body_mesh.material = _body_mat
	_stripe_mesh.material = _stripe_mat

	for kind in BeeKinds.all():
		var body_mat := StandardMaterial3D.new()
		body_mat.albedo_color = kind["colour"]
		body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = kind["stripe"]
		stripe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_kind_bodies.append(body_mat)
		_kind_stripes.append(stripe_mat)

	for i in maxi(bee_count, 0):
		var bee := Node3D.new()
		bee.name = "Bee%d" % (i + 1)
		var kind_index := BeeKinds.positive_modulo(i, BeeKinds.count())
		var kind: Dictionary = BeeKinds.get_kind(kind_index)
		bee.set_meta("kind", kind["id"])
		var body := MeshInstance3D.new()
		body.name = "Body"
		body.mesh = _body_mesh
		body.scale = Vector3(0.8, 0.75, 1.5)
		if not _kind_bodies.is_empty():
			body.material_override = _kind_bodies[kind_index]
		bee.add_child(body)
		var stripe := MeshInstance3D.new()
		stripe.name = "Stripe"
		stripe.mesh = _stripe_mesh
		stripe.scale = Vector3(0.82, 0.76, 0.32)
		stripe.position.z = -0.02
		if not _kind_stripes.is_empty():
			stripe.material_override = _kind_stripes[kind_index]
		bee.add_child(stripe)
		add_child(bee)

		var hive: Vector3 = hive_points[i % hive_points.size()]
		var index: int = i % flower_points.size()
		bee.position = hive
		_bees.append({
			"node": bee,
			"state": STATE_OUTBOUND,
			"target": _flower_pos(index),
			"hive": hive,
			"flower_index": index,
			"timer": 0.0,
			"phase": float(i) * 0.9,
		})


func _process(delta: float) -> void:
	_acc += delta
	while _acc >= TICK:
		_acc -= TICK
		_step(TICK)


## Deterministic stepping for smoke tests; call `set_process(false)` first so
## the scene's own tick does not race the test's clock.
func advance(seconds: float) -> void:
	var steps: int = int(seconds / TICK)
	for i in steps:
		_step(TICK)


func get_bees() -> Array[Node]:
	var out: Array[Node] = []
	for bee in _bees:
		out.append(bee["node"] as Node)
	return out


## The lore kind of one bee in the apiary cycle.
func get_kind(index: int) -> StringName:
	if index < 0 or index >= _bees.size():
		return &""
	return StringName((_bees[index]["node"] as Node).get_meta("kind", &""))


func get_state(index: int) -> StringName:
	if index < 0 or index >= _bees.size():
		return &""
	return _bees[index]["state"] as StringName


func get_round_trips() -> int:
	return _round_trips


func _flower_pos(index: int) -> Vector3:
	var p: Vector2 = flower_points[index % flower_points.size()]
	return Vector3(p.x, hover_height, p.y)


func _bob(bee: Dictionary) -> float:
	return hover_height + sin(_orbit + float(bee["phase"])) * 0.07


func _step(delta: float) -> void:
	_orbit += delta * 2.5
	for bee in _bees:
		var node: Node3D = bee["node"] as Node3D
		var state: StringName = bee["state"] as StringName

		if state == STATE_FORAGING or state == STATE_DEPOSITING:
			bee["timer"] = float(bee["timer"]) - delta
			if float(bee["timer"]) > 0.0:
				node.position.y = hover_height - 0.4 if state == STATE_FORAGING else (bee["hive"] as Vector3).y
				continue
			if state == STATE_FORAGING:
				bee["state"] = STATE_INBOUND
				bee["target"] = bee["hive"]
			else:
				bee["state"] = STATE_OUTBOUND
				var next_index: int = (int(bee["flower_index"]) + 1 + _bees.size()) % flower_points.size()
				bee["flower_index"] = next_index
				bee["target"] = _flower_pos(next_index)
			continue

		var from: Vector3 = node.position
		var target: Vector3 = bee["target"] as Vector3
		var diff: Vector3 = target - from
		# Arrival is horizontal: while cruising the bee holds its hover height,
		# which is above the hive entrance, so a 3D distance could never close.
		var dist: float = Vector2(diff.x, diff.z).length()
		if dist < 0.14:
			node.position = target
			if state == STATE_OUTBOUND:
				bee["state"] = STATE_FORAGING
				bee["timer"] = forage_seconds
			else:
				bee["state"] = STATE_DEPOSITING
				bee["timer"] = deposit_seconds
				_round_trips += 1
			continue
		var step: float = minf(cruise_speed * delta, dist)
		var flat_dir := Vector3(diff.x, 0.0, diff.z) / maxf(dist, 0.001)
		from += flat_dir * step
		from.y = _bob(bee)
		node.position = from
