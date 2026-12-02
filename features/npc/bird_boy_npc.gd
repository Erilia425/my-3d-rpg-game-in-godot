extends QuestNpc
## Finch is still a child of the farm family, but the bird features make the
## nickname literal in the Hollow's strange, understated way.


func _ready() -> void:
	super._ready()
	var model := get_node_or_null("Model") as Node3D
	if model == null:
		return

	var feather := TownParts.material(Color(0.52, 0.37, 0.2, 1), 0.88)
	var pale_feather := TownParts.material(Color(0.78, 0.66, 0.42, 1), 0.9)
	var beak := TownParts.material(Color(0.83, 0.52, 0.16, 1), 0.72)

	# A small beak and crown feathers read clearly above the existing villager face.
	var beak_mesh := TownParts.cone(model, "Beak", Vector3(0, 1.57, -0.21), 0.12, 0.22, beak, 6)
	beak_mesh.rotation.x = deg_to_rad(-90.0)
	for feather_index in 3:
		TownParts.cone(
			model, "CrownFeather", Vector3(-0.09 + float(feather_index) * 0.09, 1.84, 0.01),
			0.055, 0.22, pale_feather if feather_index == 1 else feather, 5
		)

	# Short folded wings and a fan tail distinguish his silhouette from a child in a hat.
	for side in [-1.0, 1.0]:
		var wing := TownParts.box(
			model, "FoldedWing", Vector3(side * 0.29, 0.98, 0.11),
			Vector3(0.18, 0.42, 0.14), feather
		)
		wing.rotation.z = side * deg_to_rad(12.0)
	TownParts.box(model, "TailFeathers", Vector3(0, 0.78, 0.25), Vector3(0.28, 0.34, 0.1), pale_feather)
