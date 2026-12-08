class_name GunUpgradeStation
extends StaticBody3D
## Main-square original Gun upgrade station. Uses shipped DialogueWindow,
## Progression coins, WorldState facts, and PlayerController progression updates.

@export var title: String = "Revolver Upgrades"

const UPGRADE_LABELS: Dictionary = {
	GunUpgrades.SCOPE: "Scope — zoom + reticle",
	GunUpgrades.CROSSHAIR: "Crosshair — readable mark",
	GunUpgrades.RANGE: "Better range — +50% reach",
	GunUpgrades.STABILIZATION: "Stabilization — steadier shot",
	GunUpgrades.AMMO_SPACES: "Ammo spaces — +4 inventory slots",
}

var _player: PlayerController


func _ready() -> void:
	add_to_group(&"interactable")
	collision_layer = 17
	collision_mask = 0

	var metal := _material(Color(0.32, 0.34, 0.36, 1), 0.45)
	var brass := _material(Color(0.62, 0.45, 0.2, 1), 0.45)
	var wood := _material(Color(0.34, 0.2, 0.12, 1), 0.9)

	_add_box("UpgradeBench", Vector3(0.0, 0.42, 0.0), Vector3(1.2, 0.18, 0.65), metal)
	for side in [-1.0, 1.0]:
		_add_box("Leg%s" % side, Vector3(side * 0.45, 0.2, 0.0), Vector3(0.1, 0.4, 0.1), metal)
	_add_box("RevolverDisplay", Vector3(0.0, 0.55, -0.08), Vector3(0.55, 0.08, 0.18), brass)
	_add_box("UpgradeCard", Vector3(0.0, 0.95, -0.25), Vector3(0.7, 0.55, 0.05), wood)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.25, 1.15, 0.75)
	shape.position = Vector3(0.0, 0.55, 0.0)
	add_child(shape)

	var label := Label3D.new()
	label.name = "GunUpgradeLabel"
	label.text = title + "\nOriginal additive upgrades"
	label.position = Vector3(0.0, 1.35, 0.0)
	label.font_size = 28
	label.pixel_size = 0.0032
	label.outline_size = 9
	label.modulate = Color(1.0, 0.88, 0.65, 1.0)
	label.outline_modulate = Color(0.04, 0.03, 0.02, 1.0)
	add_child(label)


func get_interaction_text() -> String:
	return "Upgrade revolver"


func interact(interactor: Node) -> void:
	_player = interactor as PlayerController
	var dialogue := _dialogue(interactor)
	if dialogue == null:
		Events.notification_requested.emit("No dialogue window.")
		return
	dialogue.choice_selected.connect(_on_choice.bind(&""), CONNECT_ONE_SHOT)
	dialogue.open_dialogue_with_choices(
		title,
		"Original additive upgrades; prices are not canonical lore.",
		PackedStringArray([
			"Which upgrade would you like?",
			"Coins: %d" % Progression.get_coins(),
		]),
		_choices()
	)


func _choices() -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	for upgrade in GunUpgrades.UPGRADES:
		var id := StringName(upgrade)
		var label := String(UPGRADE_LABELS.get(id, id))
		if GunUpgrades.has_upgrade(id):
			label += " — owned"
		else:
			label += " — %d coins" % GunUpgrades.price(id)
		choices.append({"id": id, "text": label})
	return choices


func _on_choice(choice_id: StringName, _prefix: StringName) -> void:
	var upgrade := StringName(choice_id)
	if GunUpgrades.purchase(upgrade):
		Events.notification_requested.emit("Gun upgrade acquired: %s" % upgrade)
		if _player != null and is_instance_valid(_player):
			_player.apply_progression()
	else:
		if GunUpgrades.has_upgrade(upgrade):
			Events.notification_requested.emit("Gun upgrade already owned.")
		else:
			Events.notification_requested.emit("Not enough coins or unknown upgrade.")
	Events.town_state_changed.emit()


func _dialogue(interactor: Node) -> DialogueWindow:
	if interactor != null:
		var player_dialogue := interactor.get_node_or_null("DialogueWindow") as DialogueWindow
		if player_dialogue != null:
			return player_dialogue
	var current := get_tree().current_scene
	if current != null:
		var hud := current.get_node_or_null("HUD") as CanvasLayer
		if hud != null:
			var hud_dialogue := hud.get_node_or_null("DialogueWindow") as DialogueWindow
			if hud_dialogue != null:
				return hud_dialogue
	return null


func _add_box(node_name: String, at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = material
	add_child(mesh)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat
