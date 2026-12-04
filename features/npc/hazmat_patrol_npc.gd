extends QuestNpc
## A boundary patrol at the Lavender Field. These are people in protective
## suits, built on the game's existing talkable NPC body and schedule system.


func _ready() -> void:
	super._ready()
	var model := get_node_or_null("Model") as Node3D
	if model == null:
		return

	var suit := TownParts.material(Color(0.93, 0.94, 0.91, 1), 0.84)
	var rubber := TownParts.material(Color(0.24, 0.26, 0.25, 1), 0.78)
	var warning := TownParts.material(Color(0.88, 0.7, 0.2, 1), 0.72)
	var visor := StandardMaterial3D.new()
	visor.albedo_color = Color(0.2, 0.34, 0.39, 0.82)
	visor.roughness = 0.24
	visor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Hood, face shield, and filter tank make the white patrol suits recognizable
	# from the field path without changing their collision or talk interaction.
	TownParts.sphere(model, "HazmatHood", Vector3(0, 1.66, 0.01), 0.235, 0.44, suit)
	var face_shield := TownParts.box(
		model, "FaceShield", Vector3(0, 1.63, -0.205), Vector3(0.35, 0.17, 0.045), visor
	)
	face_shield.rotation.x = deg_to_rad(-4.0)
	TownParts.box(model, "BreathingMask", Vector3(0, 1.43, -0.19), Vector3(0.2, 0.15, 0.14), rubber)
	TownParts.cylinder(model, "Filter", Vector3(0, 1.4, -0.29), 0.075, 0.075, 0.16, rubber, Vector3(deg_to_rad(90), 0, 0), 8)
	TownParts.cylinder(model, "AirTank", Vector3(0, 1.04, 0.26), 0.14, 0.17, 0.58, suit, Vector3.ZERO, 10)
	TownParts.box(model, "TankStrap", Vector3(0, 1.05, 0.19), Vector3(0.42, 0.1, 0.08), warning)
	TownParts.box(model, "SuitBand", Vector3(0, 1.22, -0.16), Vector3(0.46, 0.08, 0.035), warning)
	for side in [-1.0, 1.0]:
		TownParts.cylinder(
			model, "GloveCuff", Vector3(side * 0.32, 0.76, 0),
			0.095, 0.095, 0.12, warning, Vector3.ZERO, 8
		)
