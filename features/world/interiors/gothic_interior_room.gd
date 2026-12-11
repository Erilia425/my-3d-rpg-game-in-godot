class_name GothicInteriorRoom
extends Node3D
## Two optional Gothic rooms. The existing `InteriorRoom` owns shell, exit,
## saves and lights; this wrapper only adds the supplied furniture model pack.

const INTERIOR_ROOM := preload("res://features/world/interiors/interior_room.gd")
const MODELS := "res://assets/models/furniture/"

@export var pack: StringName = &"enchanted"
@export var room_title: String = "A Forgotten Gothic Room"


func _ready() -> void:
	var room := Node3D.new()
	room.name = "Room"
	room.set_script(INTERIOR_ROOM)
	room.set("layout", &"abandoned")
	room.set("room_size", Vector2(12.0, 12.0))
	room.set("wall_height", 4.2)
	room.set("accent", 7 if pack == &"enchanted" else 13)
	add_child(room)

	if pack == &"medieval":
		_build_medieval()
	else:
		_build_enchanted()

	var title_label := Label3D.new()
	title_label.name = "RoomTitle"
	title_label.text = room_title
	title_label.position = Vector3(0.0, 3.4, -5.4)
	title_label.font_size = 34
	title_label.pixel_size = 0.003
	title_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title_label.modulate = Color(0.88, 0.78, 0.55)
	add_child(title_label)


func _build_enchanted() -> void:
	_place("ench_table", "enchanted", Vector3(0.0, 0.0, 0.0), 0.82)
	_place("ench_chair_a", "enchanted", Vector3(-1.25, 0.0, -0.15), 0.85, 90.0)
	_place("ench_chair_b", "enchanted", Vector3(1.25, 0.0, -0.15), 0.85, -90.0)
	_place("ench_chair_a", "enchanted", Vector3(0.0, 0.0, 1.15), 0.85, 0.0)
	_place("ench_stool", "enchanted", Vector3(2.8, 0.0, -2.8), 0.62, 25.0)
	_place("ench_table", "enchanted", Vector3(-3.2, 0.0, 2.5), 0.55, 45.0)
	_add_light(Color(0.72, 0.86, 1.0), 1.1)


func _build_medieval() -> void:
	_place("med_table_square", "medieval", Vector3(0.0, 0.0, 0.0), 0.82)
	_place("med_chair_round", "medieval", Vector3(-1.15, 0.0, -0.15), 0.9, 90.0)
	_place("med_chair_round", "medieval", Vector3(1.15, 0.0, -0.15), 0.9, -90.0)
	_place("med_stool_round", "medieval", Vector3(2.8, 0.0, -2.8), 0.65, 0.0)
	_place("med_bookshelf", "medieval", Vector3(-4.2, 0.0, -4.5), 1.65, 0.0)
	_place("med_shelf_candle", "medieval", Vector3(4.2, 0.0, -4.5), 1.25, 180.0)
	_place("med_chest_small", "medieval", Vector3(4.4, 0.0, 4.0), 0.65, -25.0)
	_place("med_dresser", "medieval", Vector3(-4.3, 0.0, 4.0), 1.05, 25.0)
	_place("med_bed_cream", "medieval", Vector3(0.0, 0.0, 4.2), 0.65, 180.0)
	_place("med_fireplace", "medieval", Vector3(4.8, 0.0, 0.0), 1.45, -90.0)
	_place("med_wardrobe", "medieval", Vector3(-4.8, 0.0, 0.0), 1.8, 90.0)
	_add_light(Color(1.0, 0.75, 0.45), 1.3)


func _add_light(color: Color, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "GothicLamp"
	lamp.position = Vector3(0.0, 3.1, 0.0)
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 11.0
	add_child(lamp)


func _place(node_name: String, folder: String, at: Vector3, target_height: float, yaw_degrees: float = 0.0) -> void:
	var scene_name := node_name
	var path := MODELS + folder + "/" + scene_name + ".glb"
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("Gothic interior model missing: %s" % path)
		return
	GlbFit.place_fit(self, scene, "Glb" + node_name.to_pascal_case(), at, target_height, yaw_degrees)
