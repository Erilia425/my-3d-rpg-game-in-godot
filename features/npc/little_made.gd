class_name LittleMade
extends StaticBody3D
## Mossy, the Little-Made: the small companion Fern made from discarded Hollow
## materials and an Elsby knot.
##
## Doll-sized, as decided 2026-11-23. It is not a villager, a familiar or a false
## child — an act of affection the Hollow answered with movement. It loves Fern
## without belonging to Fern, so this prop follows Fern's node rather than
## living as a separate wanderer. Nothing here is saved: it changes no state.

@export var display_name: String = "The Little-Made"
@export_multiline var lines: PackedStringArray = PackedStringArray([
	"A small thing of moss, twigs and shed bark, tied with a knot and given amber-bead eyes. A green thread serves as a mouth.",
	"Elsby taught the knot. Fern tied it, set it on the windowsill and said hello. Eventually it answered.",
	"It waits outside rooms and brings Fern gifts: buttons, feathers, lost keys, and sometimes things that should have stayed buried. It can love them without belonging to them.",
])

var _body: Node3D
var _breath := 0.0


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")
	_build()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	shape.shape = sphere
	add_child(shape)
	set_process(true)


func get_interaction_text() -> String:
	return "Look at %s" % display_name


func interact(_interactor: Node) -> void:
	Events.dialogue_requested.emit(display_name, "Fern's little friend", lines)


func _process(delta: float) -> void:
	if _body == null:
		return
	_breath += delta * 1.1
	_body.scale.y = 1.0 + sin(_breath) * 0.02


func _build() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	var moss := TownParts.material(Color(0.32, 0.44, 0.22, 1), 0.98)
	var bark := TownParts.material(Color(0.36, 0.24, 0.16, 1), 0.95)
	var twig := TownParts.material(Color(0.3, 0.21, 0.13, 1), 0.96)
	var amber := TownParts.material(Color(0.95, 0.64, 0.18, 1), 0.35)
	var thread := TownParts.material(Color(0.3, 0.55, 0.3, 1), 0.9)
	var button := TownParts.material(Color(0.72, 0.62, 0.36, 1), 0.5)

	TownParts.sphere(_body, "MossBody", Vector3(0, 0.14, 0), 0.13, 0.11, moss)
	TownParts.box(_body, "BarkCurl", Vector3(0, 0.09, -0.11), Vector3(0.16, 0.07, 0.05), bark)
	TownParts.cylinder(_body, "TwigArmL", Vector3(-0.14, 0.15, 0), 0.012, 0.012, 0.18, twig, Vector3(0, 0, 0.6), 6)
	TownParts.cylinder(_body, "TwigArmR", Vector3(0.14, 0.15, 0), 0.012, 0.012, 0.18, twig, Vector3(0, 0, -0.6), 6)
	TownParts.sphere(_body, "EyeL", Vector3(-0.045, 0.18, 0.11), 0.018, 0.018, amber)
	TownParts.sphere(_body, "EyeR", Vector3(0.045, 0.18, 0.11), 0.018, 0.018, amber)
	TownParts.box(_body, "ThreadMouth", Vector3(0, 0.115, 0.125), Vector3(0.05, 0.008, 0.008), thread)
	TownParts.sphere(_body, "BellyButton", Vector3(0, 0.08, 0.1), 0.02, 0.02, button)
