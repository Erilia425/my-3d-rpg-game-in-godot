class_name WhisperwingGlade
extends Node3D
## A quiet ring of the seven Whisperwing family spirits near the forest edge.
## Pure ambient life: no collision, no input, no groups, no save data. Like the
## bee cycle, movement runs on a 0.1 s tick instead of every frame.

const TICK := 0.1

@export var radius: float = 3.6
@export var hover_height: float = 1.5

var _motes: Array[Dictionary] = []
var _acc := 0.0
var _time := 0.0


func _ready() -> void:
	_build()


func _build() -> void:
	for i in Whisperwings.count():
		var member: Dictionary = Whisperwings.get_member(i)
		var mote := Node3D.new()
		mote.name = "Whisperwing_%s" % String(member["id"]).replace(".", "_")

		var mesh := SphereMesh.new()
		mesh.radius = 0.07
		mesh.height = 0.12
		mesh.radial_segments = 8
		mesh.rings = 4
		var material := StandardMaterial3D.new()
		material.albedo_color = member["colour"]
		material.emission_enabled = true
		material.emission = member["colour"]
		material.emission_energy_multiplier = 1.8
		var glow := MeshInstance3D.new()
		glow.name = "Glow"
		glow.mesh = mesh
		glow.material_override = material
		mote.add_child(glow)

		var label := Label3D.new()
		label.name = "Name"
		label.text = String(member["name"])
		label.position = Vector3(0, 0.3, 0)
		label.font_size = 22
		label.pixel_size = 0.0022
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = member["colour"]
		label.outline_size = 8
		label.outline_modulate = Color(0.05, 0.04, 0.06, 1)
		mote.add_child(label)

		add_child(mote)
		_motes.append({"node": mote, "phase": TAU * float(i) / float(maxi(Whisperwings.count(), 1))})
	_step(0.0)


func _process(delta: float) -> void:
	_acc += delta
	while _acc >= TICK:
		_acc -= TICK
		_step(TICK)


## Deterministic stepping for smoke tests.
func advance(seconds: float) -> void:
	var steps: int = int(seconds / TICK)
	for i in steps:
		_step(TICK)


func _step(delta: float) -> void:
	_time += delta
	for mote in _motes:
		var node := mote["node"] as Node3D
		var phase := float(mote["phase"])
		var angle := _time * 0.35 + phase
		node.position = Vector3(
			cos(angle) * radius,
			hover_height + sin(_time * 0.8 + phase) * 0.28,
			sin(angle) * radius
		)


func get_motes() -> Array[Node]:
	var out: Array[Node] = []
	for mote in _motes:
		out.append(mote["node"] as Node)
	return out
