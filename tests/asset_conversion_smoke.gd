extends Node
## First 2D → 3D conversion check. The original artwork must stay intact and
## visible; all added geometry must be separate from it.

const PREFAB := "res://assets/models/from_2d/forest_house_front/forest_house_front.tscn"
const CROP := "res://assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_front.png"
const FILLED_TEX := "res://assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_front_filled.png"
const FILLED_FLIP_TEX := "res://assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_front_filled_flipped.png"
const WALL_TEX := "res://assets/from_2d/textures/Rustic Pixel Wood Texture Set__forest_house_walls.png"
const ROOF_TEX := "res://assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_roof.png"
const CHIMNEY_TEX := "res://assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_chimney_smoke.png"

var _checks := 0
var _failed := 0


func _ready() -> void:
	_check_crop()
	_check_prefab()
	print("CONVERSION_CHECKS=%d FAILED=%d" % [_checks, _failed])
	print("ASSET_CONVERSION_SMOKE_OK" if _failed == 0 else "ASSET_CONVERSION_SMOKE_FAILED")
	get_tree().quit(1 if _failed > 0 else 0)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_crop() -> void:
	_check("the cropped copy exists", ResourceLoader.exists(CROP))
	var texture := load(CROP) as Texture2D
	_check("the cropped copy loads", texture != null)
	if texture == null:
		return
	_check("the crop keeps its original proportions", texture.get_size() == Vector2(253, 345))
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var transparent := false
	var opaque := false
	for y in range(0, image.get_height(), 7):
		for x in range(0, image.get_width(), 7):
			var alpha := image.get_pixel(x, y).a8
			transparent = transparent or alpha < 16
			opaque = opaque or alpha > 240
	_check("the crop still has transparent edges", transparent)
	_check("the crop still has painted pixels", opaque)
	var filled := load(FILLED_TEX) as Texture2D
	_check("the filled copy exists and loads", filled != null)
	if filled != null:
		var filled_image := filled.get_image()
		if filled_image.is_compressed():
			filled_image.decompress()
		var gap := false
		for y in range(0, filled_image.get_height(), 5):
			for x in range(0, filled_image.get_width(), 5):
				gap = gap or filled_image.get_pixel(x, y).a8 < 250
		_check("the filled copy has no transparent gaps", not gap)


func _check_prefab() -> void:
	_check("the prefab exists", ResourceLoader.exists(PREFAB))
	var packed := load(PREFAB) as PackedScene
	_check("the prefab loads", packed != null)
	if packed == null:
		return
	var house := packed.instantiate() as Node3D
	_check("the prefab has a root", house != null)
	if house == null:
		return
	var source := String(house.get_meta("source_sheet", ""))
	_check("the prefab names its source sheet", source.ends_with("Pixel-Art Forest Village Asset Sheet.png"))
	_check("the prefab records the crop", String(house.get_meta("crop_rect", "")).contains("391.9027"))

	var front := house.get_node_or_null("FrontFace") as MeshInstance3D
	var back := house.get_node_or_null("BackFace") as MeshInstance3D
	_check("the artwork is on a front mesh face", front != null)
	_check("the flipped artwork is on a back mesh face", back != null)
	_check(
		"the old art sprite planes are gone",
		house.get_node_or_null("Art") == null and house.get_node_or_null("ArtBack") == null
	)
	if front != null:
		var front_mat := front.material_override as StandardMaterial3D
		_check(
			"front face uses the cropped original",
			front_mat != null and front_mat.albedo_texture != null
			and front_mat.albedo_texture.resource_path == FILLED_TEX
		)
		_check(
			"front face cuts out transparency",
			front_mat != null and front_mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		)
		_check(
			"front keeps nearest filtering and no lighting",
			front_mat != null and front_mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST
			and front_mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		)
		_check("front face sits outside the walls", front.position.z < -1.5)
	if back != null:
		var back_mat := back.material_override as StandardMaterial3D
		_check(
			"back face uses the flipped crop",
			back_mat != null and back_mat.albedo_texture != null
			and back_mat.albedo_texture.resource_path == FILLED_FLIP_TEX
		)
		_check("back face sits outside the rear wall", back.position.z > 1.6)
	var back_wall := house.get_node_or_null("BackWall") as Node3D
	_check("the new walls sit behind the art", back_wall != null and back_wall.position.z > 0.0)
	var roof := house.get_node_or_null("RoofLeft") as Node3D
	_check("the pitched roof tucks behind the painted eaves", roof != null and roof.position.y > 3.0)
	var roof_right := house.get_node_or_null("RoofRight") as Node3D
	_check(
		"the two roof slopes meet at the ridge",
		roof != null and roof_right != null
		and absf(roof.position.x + roof_right.position.x) < 0.05
		and is_equal_approx(roof.position.y, roof_right.position.y)
	)
	var back_wall_mesh := house.get_node_or_null("BackWall") as MeshInstance3D
	var wall_mesh: BoxMesh = null
	if back_wall_mesh != null:
		wall_mesh = back_wall_mesh.mesh as BoxMesh
	_check("walls stop below the painted roof", wall_mesh != null and wall_mesh.size.y <= 3.5)
	for node_name in ["RoofLeft", "RoofRight"]:
		var slab := house.get_node_or_null(node_name) as MeshInstance3D
		var slab_mat: StandardMaterial3D = null
		if slab != null:
			slab_mat = slab.material_override as StandardMaterial3D
		_check(
			"%s uses the original thatch art" % node_name,
			slab_mat != null and slab_mat.albedo_texture != null
			and slab_mat.albedo_texture.resource_path == ROOF_TEX
		)
	for node_name in ["LeftFaceArt", "RightFaceArt"]:
		var face := house.get_node_or_null(node_name) as MeshInstance3D
		var face_mat: StandardMaterial3D = null
		if face != null:
			face_mat = face.material_override as StandardMaterial3D
		_check(
			"%s carries the full original house art" % node_name,
			face != null and face_mat != null and face_mat.albedo_texture != null
			and (face_mat.albedo_texture.resource_path == FILLED_TEX
			or face_mat.albedo_texture.resource_path == FILLED_FLIP_TEX)
		)
	_check(
		"the small window patches are gone",
		house.get_node_or_null("LeftWindow") == null and house.get_node_or_null("RightWindow") == null
	)
	var smoke := house.get_node_or_null("ChimneySmokeArt") as Sprite3D
	_check("the roof carries the painted chimney and smoke", smoke != null and smoke.texture != null and smoke.texture.resource_path == CHIMNEY_TEX)
	var plain_chimney := house.get_node_or_null("Chimney") as MeshInstance3D
	_check("the plain chimney box is hidden by the art", plain_chimney != null and not plain_chimney.visible)

	for node_name in ["LeftWall", "RightWall", "BackWall", "Foundation", "RoofLeft", "RoofRight", "Chimney"]:
		var part := house.get_node_or_null(node_name) as MeshInstance3D
		_check("%s is separate geometry" % node_name, part != null and part.mesh != null)
	for node_name in ["LeftWall", "RightWall", "BackWall"]:
		var wall := house.get_node_or_null(node_name) as MeshInstance3D
		var wall_mat: StandardMaterial3D = null
		if wall != null:
			wall_mat = wall.material_override as StandardMaterial3D
		_check(
			"%s uses copied original wood art" % node_name,
			wall_mat != null and wall_mat.albedo_texture != null
			and wall_mat.albedo_texture.resource_path == WALL_TEX
		)
		_check(
			"%s keeps the painted colours unshaded" % node_name,
			wall_mat != null and wall_mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		)
	_check("the building is solid", house.get_node_or_null("Collision") is StaticBody3D)

	var town := FileAccess.open("res://scenes/town.tscn", FileAccess.READ)
	var town_text := town.get_as_text() if town != null else ""
	town.close()
	_check("the prefab is not placed in gameplay yet", not town_text.contains("forest_house_front"))
	house.free()
