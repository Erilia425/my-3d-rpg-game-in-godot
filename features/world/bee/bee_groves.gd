extends Node3D
## A new exterior location for the two bee bosses — flowering groves above
## ground, not another cave. The Waxen Matriarch guards the hive grove to the
## west; the Thorn-Stinger patrols the flowering grove to the east. Both fly.

const MATRIARCH_SCENE := preload("res://features/world/bee/waxen_matriarch.tscn")
const STINGER_SCENE := preload("res://features/world/bee/thorn_stinger.tscn")
const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")
const GROVE_EXIT_SCRIPT := preload("res://features/world/bee/bee_grove_exit.gd")
const TEX_FLOWER := preload("res://assets/from_2d/sprites/flower_cluster_a.png")

var _stone: StandardMaterial3D
var _grass: StandardMaterial3D
var _flower: StandardMaterial3D


func _ready() -> void:
	_stone = TownParts.material(Color(0.5, 0.44, 0.36, 1), 0.98)
	_grass = TownParts.material(Color(0.42, 0.62, 0.3, 1), 0.99)
	_flower = TownParts.material(Color(0.86, 0.68, 0.8, 1), 0.96, 0.0, TEX_FLOWER, Vector3.ONE)
	_build_environment()
	_grove("HiveGrove", Vector3(0, 0, 0), true)
	_grove("ThornGrove", Vector3(64, 0, 0), false)
	_connector()
	_bosses()
	_exits()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.58, 0.66, 0.7, 1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.7, 0.58, 1)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.name = "GroveEnvironment"
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "GroveSun"
	sun.rotation = Vector3(deg_to_rad(-45.0), deg_to_rad(30.0), 0.0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.92, 0.74)
	add_child(sun)


func _grove(name: String, at: Vector3, hive: bool) -> void:
	var room := Node3D.new()
	room.name = name
	room.position = at
	add_child(room)
	TownParts.box(room, "Floor", Vector3(0, -0.25, 0), Vector3(38, 0.5, 38), _grass)
	TownParts.collision(room, Vector3(38, 0.5, 38), Vector3(0, -0.25, 0))

	# A ring of hedge posts keeps the arena readable without hiding the sky.
	for i in 16:
		var a := TAU * float(i) / 16.0
		var p := Vector3(cos(a) * 18.0, 0.9, sin(a) * 18.0)
		TownParts.cylinder(room, "Hedge%d" % i, p, 0.55, 0.7, 1.8, _stone, Vector3.ZERO, 7)
		TownParts.collision(room, Vector3(1.2, 1.8, 1.2), p)
		if i % 2 == 0:
			_petal(room, p + Vector3(0, 1.9, 0))

	if hive:
		TownParts.cylinder(room, "HiveMound", Vector3(0, 1.0, -10), 2.4, 3.0, 2.0,
			TownParts.material(Color(0.9, 0.7, 0.3, 1), 0.85))
		for i in 8:
			var a := TAU * float(i) / 8.0
			_petal(room, Vector3(cos(a) * 6.0, 0.6, sin(a) * 6.0))
	else:
		for i in 10:
			var a := TAU * float(i) / 10.0
			TownParts.cylinder(room, "Thorn", Vector3(cos(a) * 9.0, 0.8, sin(a) * 9.0),
				0.1, 0.18, 1.6, _stone, Vector3.ZERO, 6)
			_petal(room, Vector3(cos(a) * 7.0, 0.5, sin(a) * 7.0))


func _petal(parent: Node3D, at: Vector3) -> void:
	var sprite := Sprite3D.new()
	sprite.name = "GroveFlower"
	sprite.texture = TEX_FLOWER
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.double_sided = true
	var height := 1.0
	sprite.pixel_size = height / float(maxi(TEX_FLOWER.get_height(), 1))
	sprite.position = at + Vector3(0, height * 0.5, 0)
	parent.add_child(sprite)


func _connector() -> void:
	var bridge := Node3D.new()
	bridge.name = "GroveBridge"
	bridge.position = Vector3(32, 0, 0)
	add_child(bridge)
	TownParts.box(bridge, "Floor", Vector3(0, -0.2, 0), Vector3(30, 0.4, 6), _stone)
	TownParts.collision(bridge, Vector3(30, 0.4, 6), Vector3(0, -0.2, 0))


func _bosses() -> void:
	var matriarch := MATRIARCH_SCENE.instantiate() as CharacterBody3D
	if matriarch != null:
		matriarch.name = "WaxenMatriarch"
		matriarch.position = Vector3(0, 0.2, -2)
		add_child(matriarch)
	var stinger := STINGER_SCENE.instantiate() as CharacterBody3D
	if stinger != null:
		stinger.name = "ThornStinger"
		stinger.position = Vector3(64, 0.2, -2)
		add_child(stinger)


func _exits() -> void:
	var door := StaticBody3D.new()
	door.name = "GroveReturnDoor"
	door.position = Vector3(0, 0.0, 10.5)
	door.set_script(GROVE_EXIT_SCRIPT)
	add_child(door)

	var exit := Area3D.new()
	exit.name = "GroveExit"
	exit.position = Vector3(0, 1.2, 13)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)
	add_child(exit)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 2.2, 1)
	shape.shape = box
	exit.add_child(shape)

	var sign := Label3D.new()
	sign.name = "GroveSign"
	sign.text = "East — the flowering groves"
	sign.position = Vector3(18, 2.2, 0)
	sign.font_size = 30
	sign.pixel_size = 0.003
	sign.outline_size = 8
	add_child(sign)
