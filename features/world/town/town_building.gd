class_name TownBuilding
extends Node3D
## One cottagecore building, assembled from primitives at `_ready()`.
##
## Styles share the same shape language from the Mycelgrove Hollow map: stone
## footing, wattle-and-daub walls, a heavy thatched gable, a chimney, small
## irregular windows, and moss at the base. Rooms are not enterable; the only
## door that leads anywhere is the starting cottage, whose gate lives in
## `scenes/town.tscn`.
##
## Serving suggestion: keep the geometry "grown, not built" — a couple of
## degrees of lean and uneven eaves read as cottagecore far better than a perfect
## box. See AGENTS.md 4.5 and section 7.

enum Style { COTTAGE, LONGHOUSE, CHAPEL, STONE_TOWER, HIVE_TOWER, RUIN }

@export var style: Style = Style.COTTAGE
## Width (x) and depth (z) in metres.
@export var footprint: Vector2 = Vector2(6.0, 5.0)
@export var wall_height: float = 3.0
@export var roof_height: float = 2.0
@export var wall_color: Color = Color(0.74, 0.68, 0.54, 1)
@export var roof_color: Color = Color(0.36, 0.29, 0.17, 1)
@export var stone_color: Color = Color(0.45, 0.43, 0.4, 1)
@export var facing_degrees: float = 0.0
@export var has_chimney: bool = true
@export var door_offset: float = 0.0
@export var label: String = ""
## Name of the villager who lives here. The door plate reads "Home of ..." when
## set, and "Empty" when the building is a home with no owner.
@export var owner_name: String = ""
## Marks a residence. A home with no `owner_name` says "Empty", which is also a
## useful mystery hook for a house nobody claims.
@export var is_home: bool = false
@export var ruined: bool = false
@export var seed_value: int = 0
## Paint the street face with the original 2D house art. The 3D shell, roof,
## colliders and door plate stay; this is a facade, not a replacement.
@export var use_sprite_facade: bool = true
## -1 picks a cut automatically from the name. 0=cottage_a, 1=cottage_b,
## 2=house3 (a stone tower). Set this for landmark buildings that need a shape.
@export_range(-1, 2) var sprite_choice: int = -1

const BASE := 0.55

## 2D art from the source game: wattle-and-daub walls, straw thatch, and the
## stone footing. The textures are tinted by the exported colours so a cottage can
## still be warmer or greyer than its neighbour. See the AGENTS.md decision log.
const TEX_WALL := preload("res://assets/from_2d/materials/timber_plaster.png")
const TEX_ROOF := preload("res://assets/from_2d/materials/thatch.png")
const TEX_STONE := preload("res://assets/from_2d/materials/stone.png")
## Beams, eaves, doors and the hive-tower body reuse the 2D plank and grass art so
## the last few buildings read as hand-painted rather than flat-coloured.
const TEX_WOOD := preload("res://assets/from_2d/materials/wood_planks.png")
const TEX_MOSS := preload("res://assets/from_2d/materials/grass.png")

var _rng := RandomNumberGenerator.new()
var _timber: StandardMaterial3D
var _dark: StandardMaterial3D
var _moss: StandardMaterial3D
var _glass: StandardMaterial3D
var _stone: StandardMaterial3D
var _wall: StandardMaterial3D
var _roof: StandardMaterial3D


func _ready() -> void:
	_rng.seed = seed_value if seed_value != 0 else hash(name)
	rotation.y = deg_to_rad(facing_degrees)

	# Wood and grass art carry their own colour too, so their tints sit near white.
	_timber = TownParts.material(Color(0.72, 0.62, 0.52, 1), 0.95, 0.0, TEX_WOOD, Vector3(2, 2, 2))
	_dark = TownParts.material(Color(0.18, 0.12, 0.08, 1), 0.9)
	_moss = TownParts.material(Color(0.58, 0.72, 0.52, 1), 0.98, 0.0, TEX_MOSS, Vector3(2, 2, 2))
	_glass = TownParts.material(Color(1, 0.76, 0.4, 1), 0.6, 1.6)
	# The textures carry their own colour, so the exported tint is mixed towards
	# white before it multiplies them: pure `wall_color` would crush the plaster.
	_stone = TownParts.material(stone_color.lerp(Color.WHITE, 0.55), 0.95, 0.0, TEX_STONE, Vector3(2, 2, 2))
	_wall = TownParts.material(wall_color.lerp(Color.WHITE, 0.6), 0.97, 0.0, TEX_WALL, Vector3(1.5, 1, 1.5))
	_roof = TownParts.material(roof_color.lerp(Color.WHITE, 0.5), 0.99, 0.0, TEX_ROOF, Vector3(3, 1.5, 3))

	match style:
		Style.COTTAGE:
			_cottage()
		Style.LONGHOUSE:
			_longhouse()
		Style.CHAPEL:
			_chapel()
		Style.STONE_TOWER:
			_stone_tower()
		Style.HIVE_TOWER:
			_hive_tower()
		Style.RUIN:
			_ruin()

	TownParts.merge_children(self)

	if use_sprite_facade and not ruined:
		_sprite_facade()

	if not label.is_empty() or is_home or not owner_name.is_empty():
		_add_door_plate()
		_window_light()


## The painted house front. It stands just outside the 3D wall facing the
## street, so the building keeps its depth, roof and collision while the player
## sees the original sprite art. A different cut is picked per building so the
## street is not one repeated house.
# Every house uses the three carried-over painted cabin cuts. The generated
# variants stood out against the hand-painted street and are no longer used.
const HOUSE_SPRITES: Array[Texture2D] = [
	preload("res://assets/from_2d/sprites/cottage_a_cut.png"),
	preload("res://assets/from_2d/sprites/cottage_b_cut.png"),
	preload("res://assets/from_2d/sprites/house3_cut.png"),
]


## The cut this building actually uses, including the seeded default. Shared
## with content that needs to know which buildings carry a particular painting.
func resolved_sprite_choice() -> int:
	if sprite_choice >= 0 and sprite_choice < HOUSE_SPRITES.size():
		return sprite_choice
	return absi(hash(name + String(label) + str(seed_value))) % HOUSE_SPRITES.size()


func _sprite_facade() -> void:
	var choice := resolved_sprite_choice()
	var texture: Texture2D = HOUSE_SPRITES[choice]

	# The painted sprite already has the whole house in correct proportion.
	# Keep the 3D colliders, door plates and lights, but hide the primitive
	# shell so the two do not fight for the same space (that was the stretched,
	# doubled house in the first pass).
	for child in get_children():
		var mesh := child as MeshInstance3D
		if mesh != null:
			mesh.visible = false

	var sprite := Sprite3D.new()
	sprite.name = "SpriteFacade"
	sprite.texture = texture
	# Always turn the painted face to the street. A fixed flat quad left some
	# houses showing a dark box from the side; billboarding keeps every building
	# readable as its art from any angle, while the colliders stay 3D.
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.double_sided = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	# Unshaded keeps the painted colours exactly as drawn, like every other
	# 2D portrait in the 3D world.
	sprite.shaded = false

	# One pixel size for both axes: no stretching. The art sits on the ground
	# and rises to the real eaves, so its scale matches the footprint around it.
	var art_height := BASE + wall_height + roof_height
	sprite.pixel_size = art_height / float(maxi(texture.get_height(), 1))

	# No backing box: it showed as a dark slab from the wrong side. The 3D
	# presence of a building is its collider and door plate, not a fake block.
	# The painted cuts carry a little transparent margin (and a painted ground
	# shadow) at their foot. Sink the quad slightly so the painted base meets the
	# grass instead of hovering above it; the collider and door plate stay put.
	sprite.position = Vector3(0.0, art_height * 0.5 - BASE - art_height * 0.04, 0.0)
	add_child(sprite)


## A warm window light for named buildings and homes. Background cottages stay
## dark so the few lit windows in the street mean something.
func _window_light() -> void:
	var light := OmniLight3D.new()
	light.name = "WindowLight"
	var variant := absi(hash(name + String(label)))
	var tints: Array[Color] = [
		Color(1.0, 0.72, 0.42), Color(1.0, 0.83, 0.62), Color(0.88, 0.78, 1.0),
	]
	light.light_color = tints[variant % tints.size()]
	light.light_energy = 0.5 + 0.1 * float(variant % 4)
	light.omni_range = 4.5
	light.shadow_enabled = false
	light.position = Vector3(door_offset, wall_height * 0.62, -footprint.y * 0.5 - 0.12)
	add_child(light)


# --- styles ----------------------------------------------------------------


func _cottage() -> void:
	var fx := footprint.x
	var fz := footprint.y
	var wall_top := BASE + wall_height

	_footing(fx, fz, 0.7)
	_leaning_box("Walls", Vector3(0, BASE + wall_height * 0.5, 0), Vector3(fx, wall_height, fz), _wall, 0.02)
	_corner_posts(fx, fz, wall_top)
	_eave(fx, fz, wall_top)
	_gable_roof(fx, fz, wall_top, 1.1)
	_base_moss(fx, fz)

	_door(fx, fz)
	_front_windows(fx, fz)
	if has_chimney:
		_chimney(fx, fz, wall_top)

	TownParts.collision(self, Vector3(fx, wall_top, fz), Vector3(0, wall_top * 0.5, 0))


func _longhouse() -> void:
	_cottage()
	# A lower lean-to on one flank makes the long row read as built up over time.
	var fx := footprint.x
	var annex := Vector3(2.6, 2.4, footprint.y * 0.55)
	var annex_x := fx * 0.5 + annex.x * 0.5 - 0.1
	TownParts.box(self, "Annex", Vector3(annex_x, BASE + annex.y * 0.5, footprint.y * 0.22), annex, _wall)
	TownParts.prism(
		self, "AnnexRoof",
		Vector3(annex_x, BASE + annex.y + 0.7, footprint.y * 0.22),
		Vector3(annex.x + 0.6, 1.4, annex.z + 0.6), _roof
	)
	TownParts.box(self, "AnnexPost", Vector3(annex_x + annex.x * 0.4, BASE + 1.2, footprint.y * 0.22 + annex.z * 0.45), Vector3(0.2, 2.4, 0.2), _timber)


func _chapel() -> void:
	var fx := footprint.x
	var fz := footprint.y
	var wall_top := BASE + wall_height

	_footing(fx, fz, 0.6)
	_leaning_box("Walls", Vector3(0, BASE + wall_height * 0.5, 0), Vector3(fx, wall_height, fz), _wall, 0.0)
	_corner_posts(fx, fz, wall_top)
	_eave(fx, fz, wall_top)
	_gable_roof(fx, fz, wall_top, 0.8)

	# Bell porch and spire on the front face.
	TownParts.box(self, "Porch", Vector3(0, BASE + 1.8, -fz * 0.5 - 1.0), Vector3(2.8, 3.6, 2.0), _wall)
	TownParts.prism(self, "PorchRoof", Vector3(0, BASE + 4.3, -fz * 0.5 - 1.0), Vector3(3.4, 1.5, 2.6), _roof)
	TownParts.box(self, "SpireBase", Vector3(0, BASE + 4.4, -fz * 0.32), Vector3(1.5, 2.4, 1.5), _timber)
	TownParts.cone(self, "Spire", Vector3(0, BASE + 6.7, -fz * 0.32), 1.3, 2.6, _roof, 6)

	_door(fx, fz, 1.6, 2.4, 0.0, -fz * 0.5 - 2.0)
	for side in [-1.0, 1.0]:
		for i in 2:
			var x: float = side * fx * (0.22 + 0.24 * i)
			TownParts.box(self, "TallowFrame", Vector3(x, BASE + 2.4, -fz * 0.5 - 0.08), Vector3(0.8, 1.8, 0.08), _dark)
			TownParts.box(self, "TallowWindow", Vector3(x, BASE + 2.4, -fz * 0.5 - 0.15), Vector3(0.6, 1.6, 0.1), _glass)

	TownParts.collision(self, Vector3(fx, wall_top, fz), Vector3(0, wall_top * 0.5, 0))


func _stone_tower() -> void:
	var radius := footprint.x * 0.5
	var base_height := wall_height * 0.62
	var upper_height := wall_height * 0.5

	TownParts.cylinder(self, "Base", Vector3(0, BASE + base_height * 0.5, 0), radius, radius * 1.08, base_height, _stone, Vector3.ZERO, 12)
	TownParts.cylinder(self, "Band", Vector3(0, BASE + base_height, 0), radius * 1.02, radius * 1.02, 0.4, _timber, Vector3.ZERO, 12)
	TownParts.cylinder(
		self, "Upper",
		Vector3(0, BASE + base_height + upper_height * 0.5, 0),
		radius * 0.86, radius * 0.94, upper_height, _timber, Vector3.ZERO, 12
	)

	if ruined:
		_leaning_box("BrokenTop", Vector3(0.2, BASE + base_height + upper_height + 0.5, 0), Vector3(radius * 1.2, 1.2, radius * 0.6), _stone, 0.12)
		TownParts.box(self, "Rubble", Vector3(radius * 1.4, 0.25, radius * 0.8), Vector3(1.4, 0.5, 1.1), _stone)
	else:
		TownParts.cone(self, "Roof", Vector3(0, BASE + base_height + upper_height + 1.3, 0), radius * 1.2, 2.6, _roof, 12)

	for i in 5:
		var angle := TAU * i / 5.0
		var at := Vector3(sin(angle) * radius * 0.95, BASE + base_height * 0.62, cos(angle) * radius * 0.95)
		TownParts.box(self, "ArrowSlit", at, Vector3(0.16, 0.9, 0.35), _dark)

	TownParts.box(self, "TowerDoor", Vector3(0, BASE + 1.1, -radius * 1.02), Vector3(1.2, 2.2, 0.18), _timber)
	TownParts.cylinder_collision(self, radius * 1.05, BASE + base_height + upper_height, Vector3(0, (BASE + base_height + upper_height) * 0.5, 0))


func _hive_tower() -> void:
	var radius := footprint.x * 0.5
	var y := BASE
	var honey := Color(0.78, 0.62, 0.26, 1)

	for i in 4:
		var section := wall_height * 0.32
		var section_radius := radius * (1.0 - i * 0.12)
		TownParts.cylinder(
			self, "HiveSection%d" % i,
			Vector3(0, y + section * 0.5, 0),
			section_radius, section_radius * 1.04, section,
			TownParts.material(
				honey.darkened(i * 0.06).lerp(Color.WHITE, 0.4), 0.95, 0.0, TEX_WOOD, Vector3(2, 2, 2)
			),
			Vector3.ZERO, 6
		)
		TownParts.cylinder(
			self, "HiveBand%d" % i,
			Vector3(0, y + section, 0),
			section_radius * 1.05, section_radius * 1.05, 0.18,
			_timber, Vector3.ZERO, 6
		)
		y += section + 0.18

	TownParts.cone(self, "HiveRoof", Vector3(0, y + 1.4, 0), radius * 0.9, 2.8, _roof, 6)
	TownParts.box(self, "HiveDoor", Vector3(0, BASE + 1.1, -radius * 0.98), Vector3(1.1, 2.2, 0.2), _timber)

	for i in 6:
		var angle := TAU * i / 6.0 + 0.3
		TownParts.box(
			self, "CombWindow%d" % i,
			Vector3(sin(angle) * radius * 0.92, BASE + wall_height * 0.45, cos(angle) * radius * 0.92),
			Vector3(0.3, 0.5, 0.3), _glass
		)

	TownParts.cylinder_collision(self, radius * 1.02, y + 2.0, Vector3(0, (y + 2.0) * 0.5, 0))


func _ruin() -> void:
	var fx := footprint.x
	var fz := footprint.y

	TownParts.box(self, "Footing", Vector3(0, 0.2, 0), Vector3(fx, 0.4, fz), _stone)
	for i in 3:
		var broken_height := _rng.randf_range(1.2, 3.0)
		var wall_width := _rng.randf_range(1.6, 3.2)
		var at := Vector3(
			_rng.randf_range(-fx * 0.35, fx * 0.35), 0.4 + broken_height * 0.5,
			_rng.randf_range(-fz * 0.35, fz * 0.35)
		)
		var wall := TownParts.box(self, "BrokenWall%d" % i, at, Vector3(wall_width, broken_height, 0.45), _wall)
		wall.rotation = Vector3(0, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.12, 0.12))
		TownParts.collision(self, Vector3(wall_width, broken_height, 0.5), at)

	for i in 4:
		var rubble := TownParts.box(
			self, "Rubble%d" % i,
			Vector3(_rng.randf_range(-fx * 0.5, fx * 0.5), 0.2, _rng.randf_range(-fz * 0.5, fz * 0.5)),
			Vector3(_rng.randf_range(0.5, 1.1), _rng.randf_range(0.3, 0.6), _rng.randf_range(0.5, 1.0)),
			_stone
		)
		rubble.rotation.y = _rng.randf() * TAU

	for i in 3:
		TownParts.box(
			self, "Weed%d" % i,
			Vector3(_rng.randf_range(-fx * 0.45, fx * 0.45), 0.35, _rng.randf_range(-fz * 0.45, fz * 0.45)),
			Vector3(0.7, 0.7, 0.7), _moss
		)


# --- shared pieces ---------------------------------------------------------


func _footing(fx: float, fz: float, margin: float) -> void:
	TownParts.box(self, "Footing", Vector3(0, BASE * 0.5, 0), Vector3(fx + margin, BASE, fz + margin), _stone)
	# Field stones wedged along the base, a little uneven on purpose.
	for i in 4:
		var at := Vector3((i - 1.5) * fx * 0.22, 0.18, -fz * 0.5 - 0.1)
		var stone := TownParts.box(
			self, "FieldStone%d" % i, at,
			Vector3(_rng.randf_range(0.4, 0.8), _rng.randf_range(0.25, 0.4), 0.35), _stone
		)
		stone.rotation.z = _rng.randf_range(-0.15, 0.15)


func _corner_posts(fx: float, fz: float, wall_top: float) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			TownParts.box(
				self, "Post", Vector3(sx * fx * 0.5, BASE + wall_height * 0.5, sz * fz * 0.5),
				Vector3(0.3, wall_height, 0.3), _timber
			)
	TownParts.box(self, "Rail", Vector3(0, BASE + wall_height * 0.62, -fz * 0.5 - 0.02), Vector3(fx * 0.96, 0.18, 0.12), _timber)


func _eave(fx: float, fz: float, wall_top: float) -> void:
	TownParts.box(self, "Eave", Vector3(0, wall_top, 0), Vector3(fx + 0.45, 0.22, fz + 0.45), _timber)


func _gable_roof(fx: float, fz: float, wall_top: float, overhang: float) -> void:
	var size := Vector3(fx + overhang, roof_height, fz + overhang)
	var roof := TownParts.prism(self, "Thatch", Vector3(0, wall_top + roof_height * 0.5, 0), size, _roof)
	roof.rotation.y = _rng.randf_range(-0.01, 0.01)
	# PrismMesh's apex runs along Z, so the gable faces the street and the ridge
	# beam has to follow Z as well. Laid across X it speared out of the roof.
	TownParts.box(self, "Ridge", Vector3(0, wall_top + roof_height - 0.05, 0), Vector3(0.4, 0.14, fz + overhang * 0.8), _timber)
	# Moss tucked under the eave, where damp collects — not on the windows.
	TownParts.box(
		self, "WallMoss",
		Vector3(_rng.randf_range(-fx * 0.3, fx * 0.3), wall_top - 0.16, -fz * 0.5 - 0.04),
		Vector3(_rng.randf_range(0.9, 1.7), _rng.randf_range(0.18, 0.32), 0.12), _moss
	)


func _base_moss(fx: float, fz: float) -> void:
	for i in 3:
		TownParts.box(
			self, "Moss%d" % i,
			Vector3(_rng.randf_range(-fx * 0.42, fx * 0.42), BASE + 0.1, -fz * 0.5 - 0.16),
			Vector3(_rng.randf_range(0.8, 1.8), _rng.randf_range(0.2, 0.45), 0.16), _moss
		)


func _door(fx: float, fz: float, width: float = 1.1, height: float = 2.0, offset: float = 0.0, z: float = 0.0) -> void:
	var at := Vector3(door_offset + offset, BASE + height * 0.5, z if z != 0.0 else -fz * 0.5 - 0.06)
	TownParts.box(self, "Door", at, Vector3(width, height, 0.16), _timber)
	TownParts.box(self, "DoorFrameL", at + Vector3(-width * 0.5 - 0.12, 0.1, -0.02), Vector3(0.2, height + 0.24, 0.22), _dark)
	TownParts.box(self, "DoorFrameR", at + Vector3(width * 0.5 + 0.12, 0.1, -0.02), Vector3(0.2, height + 0.24, 0.22), _dark)
	TownParts.box(self, "DoorLintel", at + Vector3(0, height * 0.5 + 0.18, -0.02), Vector3(width + 0.7, 0.22, 0.24), _dark)
	# The knob must sit in front of the panel, not inside it: the door face points
	# along -z, so a positive offset would bury the knob in the wood.
	TownParts.sphere(self, "DoorKnob", at + Vector3(width * 0.32, 0, -0.12), 0.07, 0.14, _glass)


func _front_windows(fx: float, fz: float) -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * fx * 0.31 + door_offset
		# Frame first, glass in front of it, bar in front of the glass. The other
		# order buries the glass inside the frame's solid box and the window reads
		# as a dark hole.
		TownParts.box(self, "WindowFrame", Vector3(x, BASE + wall_height * 0.62, -fz * 0.5 - 0.08), Vector3(1.0, 1.1, 0.1), _dark)
		TownParts.box(self, "Window", Vector3(x, BASE + wall_height * 0.62, -fz * 0.5 - 0.16), Vector3(0.8, 0.9, 0.1), _glass)
		TownParts.box(self, "WindowBar", Vector3(x, BASE + wall_height * 0.62, -fz * 0.5 - 0.23), Vector3(0.08, 1.1, 0.08), _dark)

	# A side window, because cottages never have just one face with glass. Frame
	# first and glass proud of it, same order as the front windows.
	TownParts.box(self, "SideWindowFrame", Vector3(fx * 0.5 + 0.03, BASE + wall_height * 0.62, 0.0), Vector3(0.12, 1.0, 1.0), _dark)
	TownParts.box(self, "SideWindow", Vector3(fx * 0.5 + 0.10, BASE + wall_height * 0.62, 0.0), Vector3(0.1, 0.8, 0.8), _glass)


func _chimney(fx: float, fz: float, wall_top: float) -> void:
	var at := Vector3(fx * 0.26, wall_top + roof_height * 0.45, fz * 0.05)
	TownParts.box(self, "Chimney", at, Vector3(0.7, roof_height + 1.7, 0.7), _stone)
	TownParts.box(self, "ChimneyCap", at + Vector3(0, (roof_height + 1.7) * 0.5, 0), Vector3(0.9, 0.18, 0.9), _stone)


func _leaning_box(node_name: String, position: Vector3, size: Vector3, mat: Material, lean: float) -> MeshInstance3D:
	var instance := TownParts.box(self, node_name, position, size, mat)
	instance.rotation = Vector3(_rng.randf_range(-lean, lean), 0.0, _rng.randf_range(-lean, lean))
	return instance


func _add_door_plate() -> void:
	var text := Label3D.new()
	text.name = "DoorPlate"
	text.text = _door_plate_text()
	text.position = _door_plate_position()
	# A billboard reads from the street without needing a sign mesh, and the
	# plate sits just in front of the door face instead of above the roof.
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.font_size = 40
	text.pixel_size = 0.0035
	text.outline_size = 14
	text.outline_modulate = Color(0.1, 0.07, 0.04, 0.95)
	text.modulate = Color(0.97, 0.92, 0.8, 1)
	text.no_depth_test = false
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(text)


## Two short lines at most: the building's name, then who lives there or
## "Empty". The owner line is skipped when the name already contains the owner.
func _door_plate_text() -> String:
	var title := label
	if title.is_empty():
		if is_home:
			title = "Empty House"
		elif not owner_name.is_empty():
			title = "Home of %s" % owner_name
		else:
			title = "Empty"

	var lines := PackedStringArray([title])
	if not owner_name.is_empty() and not title.contains(owner_name):
		lines.append("Home of %s" % owner_name)
	elif is_home and owner_name.is_empty() and not label.is_empty():
		lines.append("Empty")
	return "\n".join(lines)


## Places the plate just above the door of each building style. Cottages use the
## front wall; the chapel and the towers put their door on a porch or a round
## face, so their plate needs its own depth.
func _door_plate_position() -> Vector3:
	var front := -footprint.y * 0.5
	var radius := footprint.x * 0.5
	var x := door_offset
	var y := BASE + 2.5
	var z := front - 0.2

	match style:
		Style.CHAPEL:
			z = front - 2.2
			y = BASE + 2.95
		Style.STONE_TOWER:
			z = -radius * 1.02 - 0.14
			y = BASE + 2.72
		Style.HIVE_TOWER:
			z = -radius * 0.98 - 0.16
			y = BASE + 2.72

	return Vector3(x, y, z)
