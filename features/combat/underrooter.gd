class_name Underrooter
extends BoneCreature
## A root-and-fungus thing that grows upward through cellar walls and
## foundations. From the beastiary: "Underrooters grow upward through
## foundations and cellar walls." It shares the enemy body and persistence of
## the other ground creatures but has its own original code-built silhouette.

@export var root_reach: float = 1.4


func _build_model() -> void:
	var root := StandardMaterial3D.new()
	root.albedo_color = Color(0.28, 0.24, 0.17, 1)
	root.roughness = 1.0
	var fungus := StandardMaterial3D.new()
	fungus.albedo_color = Color(0.55, 0.6, 0.42, 1)
	fungus.roughness = 0.92
	var spore := StandardMaterial3D.new()
	spore.albedo_color = Color(0.82, 0.86, 0.6, 1)
	spore.emission_enabled = true
	spore.emission = Color(0.5, 0.62, 0.32, 1)
	spore.emission_energy_multiplier = 1.6

	# A thick central stem instead of a spine, with roots spreading down into
	# the floor where a cellar wall would be broken open.
	_cylinder("Stem", Vector3(0, 0.85, 0), 0.26, 1.7, root)
	_sphere("Cap", Vector3(0, 1.72, 0), Vector3(0.62, 0.3, 0.62), fungus)
	_sphere("CapGlow", Vector3(0, 1.86, 0), Vector3(0.26, 0.12, 0.26), spore)
	for i in 6:
		var angle := TAU * float(i) / 6.0
		var x := cos(angle) * root_reach * 0.6
		var z := sin(angle) * root_reach * 0.6
		_cylinder("Root", Vector3(x, 0.16, z), 0.07, 0.4, root)
		_sphere("RootTip", Vector3(x * 1.6, 0.04, z * 1.6), Vector3(0.12, 0.1, 0.12), root)
	for sx in [-1.0, 1.0]:
		_cylinder("Arm", Vector3(sx * 0.34, 1.1, 0.1), 0.06, 0.8, root)
		_sphere("FungusNode", Vector3(sx * 0.42, 1.42, 0.12), Vector3(0.18, 0.16, 0.18), fungus)


func _on_died() -> void:
	if state == State.DEAD:
		return
	# The root body collapses into soil rather than leaving bones behind.
	state = State.DEAD
	velocity = Vector3.ZERO
	_collision.set_deferred("disabled", true)
	set_physics_process(false)
	CombatAudio.play_at(DEATH, global_position)
	Events.notification_requested.emit("The growth withdraws into the floor")
