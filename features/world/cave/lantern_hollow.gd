class_name LanternHollow
extends Node3D
## A compact authored cave focused on readable flashlight and moth-boss play.

const BOSS_SCRIPT := preload("res://features/world/cave/lantern_moth.gd")
const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.018, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.23, 0.29, 0.27)
	env.ambient_light_energy = 0.28
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var floor_mat := TownParts.material(Color(0.15, 0.19, 0.16), 0.98)
	var wall_mat := TownParts.material(Color(0.21, 0.25, 0.22), 0.98)
	var floor := StaticBody3D.new()
	floor.name = "CaveFloor"
	floor.collision_layer = 1
	TownParts.box(floor, "Stone", Vector3(0, -0.35, -11), Vector3(20, 0.7, 44), floor_mat)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(20, 0.7, 44)
	floor_shape.shape = floor_box
	floor_shape.position = Vector3(0, -0.35, -11)
	floor.add_child(floor_shape)
	add_child(floor)
	for wall in [Vector3(-10, 2.0, -13), Vector3(10, 2.0, -13), Vector3(0, 2.0, -32)]:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		TownParts.box(body, "Stone", wall, Vector3(0.5 if wall.x != 0 else 20, 4, 0.5), wall_mat)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.5 if wall.x != 0 else 20, 4, 0.5)
		shape.shape = box
		shape.position = wall
		body.add_child(shape)
		add_child(body)
	# Narrow thresholds divide the route into an entry passage, a listening
	# chamber, and the moth's wider arena without making a maze.
	for z in [-8.0, -17.0]:
		for x in [-6.25, 6.25]:
			var segment := StaticBody3D.new()
			segment.collision_layer = 1
			var segment_size := Vector3(7.5, 4.0, 0.35)
			var at := Vector3(x, 2.0, z)
			TownParts.box(segment, "ThresholdStone", at, segment_size, wall_mat)
			var segment_shape := CollisionShape3D.new()
			var segment_box := BoxShape3D.new()
			segment_box.size = segment_size
			segment_shape.shape = segment_box
			segment_shape.position = at
			segment.add_child(segment_shape)
			add_child(segment)
	for z in [-5.0, -15.0, -25.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 2.4, z)
		lamp.light_color = Color(0.42, 0.62, 0.51)
		lamp.light_energy = 0.32
		lamp.omni_range = 7.0
		add_child(lamp)
	var start := Marker3D.new()
	start.name = "CaveSpawn"
	start.position = Vector3(0, 0.2, 3)
	add_child(start)
	var boss := CharacterBody3D.new()
	boss.name = "LanternMoth"
	boss.set_script(BOSS_SCRIPT)
	boss.position = Vector3(0, 0, -22)
	add_child(boss)
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.set_script(EXIT_SCRIPT)
	exit.position = Vector3(0, 1, 8.5)
	# Match `InteriorRoom._exit_door()`: the player is on layer 2, so an area
	# left on the default mask (1) would never fire and the Hollow would trap us.
	exit.collision_layer = 0
	exit.collision_mask = 2
	var exit_shape := CollisionShape3D.new()
	var exit_box := BoxShape3D.new()
	exit_box.size = Vector3(2.8, 2.2, 0.8)
	exit_shape.shape = exit_box
	exit.add_child(exit_shape)
	add_child(exit)
	# A visible way out, readable from either side.
	var exit_timber := TownParts.material(Color(0.3, 0.24, 0.17, 1), 0.92)
	for side in [-1.0, 1.0]:
		TownParts.box(self, "ExitPost", Vector3(side * 1.5, 1.2, 9.1), Vector3(0.24, 2.4, 0.3), exit_timber)
	TownParts.box(self, "ExitLintel", Vector3(0, 2.45, 9.1), Vector3(3.3, 0.24, 0.32), exit_timber)
	var exit_label := Label3D.new()
	exit_label.name = "ExitLabel"
	exit_label.text = "Way out"
	exit_label.position = Vector3(0, 2.75, 9.1)
	exit_label.font_size = 30
	exit_label.pixel_size = 0.003
	exit_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	exit_label.modulate = Color(0.9, 0.82, 0.58)
	exit_label.outline_size = 8
	exit_label.outline_modulate = Color(0.06, 0.05, 0.04)
	add_child(exit_label)
