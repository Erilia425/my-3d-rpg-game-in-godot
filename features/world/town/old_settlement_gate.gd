class_name OldSettlementGate
extends StaticBody3D
## A remembered doorway in the Old Settlement, revealed by catching the Pale Watcher.

const TARGET := "res://features/world/cave/lantern_hollow.tscn"
const FACT := &"fact.moth.hidden_place"

var _glow: OmniLight3D

func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")
	var stone := TownParts.material(Color(0.28, 0.31, 0.29, 1), 0.96)
	var pale := TownParts.material(Color(0.74, 0.91, 0.72, 1), 0.4).duplicate() as StandardMaterial3D
	pale.emission_enabled = true
	pale.emission = Color(0.62, 1.0, 0.7, 1)
	pale.emission_energy_multiplier = 1.8
	TownParts.box(self, "RememberedDoor", Vector3(0, 1.55, 0), Vector3(2.1, 3.1, 0.3), stone)
	TownParts.box(self, "Lintel", Vector3(0, 3.15, 0), Vector3(2.5, 0.35, 0.5), stone)
	for side in [-1.0, 1.0]:
		TownParts.box(self, "PaleSeam", Vector3(side * 0.85, 1.55, -0.17), Vector3(0.06, 2.75, 0.04), pale)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 3.4, 0.7)
	shape.shape = box
	shape.position.y = 1.7
	add_child(shape)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.62, 1.0, 0.7)
	_glow.light_energy = 1.2
	_glow.omni_range = 5.0
	add_child(_glow)
	set_physics_process(true)

func _physics_process(_delta: float) -> void:
	var revealed := WorldState.get_fact(FACT)
	visible = revealed
	collision_layer = 17 if revealed else 0

func get_interaction_text() -> String:
	return "Enter the remembered house" if WorldState.get_fact(FACT) else ""

func interact(interactor: Node) -> void:
	if not WorldState.get_fact(FACT):
		return
	var player := interactor as Node3D
	Game.enter_interior(TARGET, player.global_position if player != null else Vector3.ZERO)
