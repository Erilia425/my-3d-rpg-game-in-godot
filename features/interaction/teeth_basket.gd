class_name TeethBasket
extends StaticBody3D
## A wicker basket of other people's teeth, on the corner of Rowan's study desk.
##
## Every tooth is its own persistent interaction. Each one has a
## different shape, size and colour, because the basket is meant to be looked at
## closely -- incisors, canines, premolars and molars, some white, some the
## yellow of old candle wax, a few gone brown at the root.
##
## E on the basket opens its lore; E on one tooth adds an Anchor charge, and
## right-click reads that tooth. Collected teeth stay gone across saves, within
## the existing three-charge limit.
##
## The visual is built in code from `TownParts` primitives, like the memory stone
## and the market props, and then merged into one mesh per material so a desk
## full of teeth costs a handful of draw calls. See AGENTS.md 10.2.

## Fixed seed, so the basket looks the same on every visit.
const SEED := 20261116
const TOOTH_COUNT := 18

const WHITE := Color(0.96, 0.95, 0.90, 1)
const IVORY := Color(0.93, 0.89, 0.76, 1)
const WARM := Color(0.95, 0.88, 0.70, 1)
const YELLOW := Color(0.89, 0.83, 0.56, 1)
const TEA := Color(0.78, 0.67, 0.40, 1)
const BROWN := Color(0.64, 0.49, 0.31, 1)
const GREY := Color(0.84, 0.82, 0.76, 1)
## Roots are older than crowns, so they read browner than any tooth above them.
const ROOT := Color(0.6, 0.47, 0.31, 1)

const CROWN_COLOURS: Array[Color] = [WHITE, IVORY, WARM, YELLOW, TEA, BROWN, GREY]

const KINDS: Array[StringName] = [&"incisor", &"canine", &"premolar", &"molar"]
const TOOTH_PICKUP_SCRIPT := preload("res://features/interaction/tooth_pickup.gd")


func _ready() -> void:
	# Layers 1 (world) + 5 (interactable). Nothing masks this body: the
	# interaction ray is what finds it.
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")

	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var before_basket := get_child_count()
	_build_basket()
	var packed := preload("res://assets/models/props/woven_basket_art.glb") as PackedScene
	if packed != null:
		var art := packed.instantiate()
		art.name = "GlbBasket"
		art.scale = Vector3.ONE * 0.3
		add_child(art)
		preload("res://features/world/glb_art.gd").apply_texture(
			art, load("res://assets/from_2d/materials/wood_planks.png") as Texture2D
		)
		for i in range(before_basket, get_child_count()):
			var part := get_child(i) as Node3D
			if part != null and part != art:
				part.visible = false
	_build_teeth(rng)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	# Keep the collision low around the wicker bowl so the individually-targeted
	# crowns above the rim can be picked up with the interaction ray.
	box.size = Vector3(0.34, 0.12, 0.34)
	shape.shape = box
	shape.position = Vector3(0, 0.06, 0)
	add_child(shape)

	TownParts.merge_children(self)


func get_interaction_text() -> String:
	return "Look in the basket"


func interact(_interactor: Node) -> void:
	Events.dialogue_requested.emit(
		"The Basket of Teeth",
		"In Rowan's Study",
		PackedStringArray(
			[
				"A wicker basket, packed level with teeth. Incisors, canines,"
				+ " premolars, molars; no two of them out of the same mouth.",
				"Some are white, some have gone the yellow of old candle wax, and"
				+ " two or three are brown from the root down.",
				"They were handed to this house one at a time. Each can hold an"
				+ " Anchor; none is coin, and Rowan will not file them as such.",
			]
		)
	)


## The basket itself: a small tapered woven bowl with no lid, so the teeth stand
## proud of the rim. Written sitting on y = 0, which is the desk top.
func _build_basket() -> void:
	var wicker := TownParts.material(Color(0.78, 0.63, 0.36, 1), 0.95)
	var wicker_dark := TownParts.material(Color(0.6, 0.45, 0.24, 1), 0.97)
	var inside := TownParts.material(Color(0.22, 0.16, 0.1, 1), 1.0)

	TownParts.cylinder(
		self, "BasketBowl", Vector3(0, 0.08, 0), 0.15, 0.10, 0.16, wicker, Vector3.ZERO, 16
	)
	TownParts.cylinder(
		self, "BasketFoot", Vector3(0, 0.015, 0), 0.095, 0.088, 0.03, wicker_dark,
		Vector3.ZERO, 16
	)
	# The woven bands, so the bowl reads as wicker rather than a bucket.
	for band_y in [0.045, 0.125]:
		TownParts.cylinder(
			self, "BasketBand", Vector3(0, band_y, 0), 0.142, 0.142, 0.014, wicker_dark,
			Vector3.ZERO, 16
		)
	TownParts.cylinder(
		self, "BasketRim", Vector3(0, 0.168, 0), 0.163, 0.163, 0.028, wicker,
		Vector3.ZERO, 16
	)
	# The dark inside of the bowl, just under the rim. It is a bed for the teeth to
	# stand in, not a lid: it sits below them so their crowns show above the rim.
	TownParts.cylinder(
		self, "BasketMouth", Vector3(0, 0.15, 0), 0.14, 0.14, 0.012, inside,
		Vector3.ZERO, 16
	)

	# Upright weave strands: sixteen thin stakes around the bowl, alternating tone.
	for i in 16:
		var angle := TAU * float(i) / 16.0
		var at := Vector3(cos(angle) * 0.133, 0.085, sin(angle) * 0.133)
		var strand := TownParts.box(
			self, "Weave", at, Vector3(0.018, 0.15, 0.018),
			wicker_dark if i % 2 == 0 else wicker
		)
		strand.rotation.y = -angle

	# Two handles, built from three short segments each so they read as bent
	# withies rather than a floating bar.
	for side in [-1.0, 1.0]:
		var x := 0.158 * float(side)
		TownParts.box(
			self, "Handle", Vector3(x, 0.232, 0), Vector3(0.028, 0.12, 0.028), wicker_dark
		)
		TownParts.box(
			self, "Handle", Vector3(x + 0.024 * float(side), 0.296, 0),
			Vector3(0.075, 0.026, 0.026), wicker_dark
		)
		TownParts.box(
			self, "Handle", Vector3(x + 0.058 * float(side), 0.276, 0),
			Vector3(0.024, 0.055, 0.024), wicker_dark
		)


## The teeth. Golden-angle spacing keeps them from stacking in one place, and the
## kind, colour, size and lean all come from the same fixed seed.
func _build_teeth(rng: RandomNumberGenerator) -> void:
	# One material per crown colour and one for all the roots. A fresh material
	# per tooth would be forty-odd draw calls on a desk; sharing them keeps the
	# whole basket to a handful. See AGENTS.md 10.2.
	var crowns: Array[Material] = []
	for colour in CROWN_COLOURS:
		crowns.append(TownParts.material(colour, 0.55))
	var root_mat := TownParts.material(ROOT, 0.9)

	for i in TOOTH_COUNT:
		var angle := float(i) * 2.399963
		var reach := 0.025 + 0.115 * sqrt(float(i) / float(TOOTH_COUNT))
		var base := Vector3(
			cos(angle) * reach, rng.randf_range(0.105, 0.155), sin(angle) * reach
		)
		var kind: StringName = KINDS[rng.randi_range(0, KINDS.size() - 1)]
		var crown: Material = crowns[rng.randi_range(0, crowns.size() - 1)]
		_add_pickup(i, base, kind, crown, root_mat, rng)

	# Three that never made it back into the basket, on the desk beside it.
	for i in 3:
		var at := Vector3(-0.22 - float(i) * 0.06, 0.006, 0.14 - float(i) * 0.1)
		var kind: StringName = KINDS[rng.randi_range(0, KINDS.size() - 1)]
		var crown: Material = crowns[rng.randi_range(0, crowns.size() - 1)]
		_add_pickup(i + TOOTH_COUNT, at, kind, crown, root_mat, rng)


## One tooth: a crown of the chosen kind with its own root underneath. `base` is
## the bottom of the root, so a molar and an incisor stand in the same place
## without one sinking through the basket.
func _add_tooth(
	parent: Node3D,
	base: Vector3,
	kind: StringName,
	mat: Material,
	root_mat: Material,
	rng: RandomNumberGenerator
) -> void:
	var lean := Vector3(
		rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, TAU), rng.randf_range(-0.35, 0.35)
	)
	var scale := rng.randf_range(0.85, 1.25)

	match kind:
		&"incisor":
			# A flat chisel of a crown, thin front to back.
			_tilt(
				TownParts.box(
					parent, "Incisor", base + Vector3(0, 0.085, 0),
					Vector3(0.042, 0.075, 0.017) * scale, mat
				),
				lean
			)
			_tilt(
				TownParts.cylinder(
					parent, "ToothRoot", base + Vector3(0, 0.026, 0),
					0.011 * scale, 0.007 * scale, 0.055 * scale, root_mat, Vector3.ZERO, 7
				),
				lean
			)
		&"canine":
			# One point, the way a dog's tooth reads.
			_tilt(
				TownParts.cone(
					parent, "Canine", base + Vector3(0, 0.1, 0), 0.023 * scale, 0.1 * scale, mat, 7
				),
				lean
			)
			_tilt(
				TownParts.cylinder(
					parent, "ToothRoot", base + Vector3(0, 0.03, 0),
					0.013 * scale, 0.008 * scale, 0.06 * scale, root_mat, Vector3.ZERO, 7
				),
				lean
			)
		&"premolar":
			# A wide crown with two cusps and two roots.
			_tilt(
				TownParts.box(
					parent, "Premolar", base + Vector3(0, 0.055, 0),
					Vector3(0.05, 0.05, 0.045) * scale, mat
				),
				lean
			)
			for side in [-1.0, 1.0]:
				_tilt(
					TownParts.sphere(
						parent, "Cusp", base + Vector3(side * 0.012 * scale, 0.085 * scale, 0),
						0.014 * scale, 0.026 * scale, mat
					),
					lean
				)
				_tilt(
					TownParts.cylinder(
						parent, "ToothRoot", base + Vector3(side * 0.013 * scale, 0.02, 0),
						0.01 * scale, 0.007 * scale, 0.045 * scale, root_mat, Vector3.ZERO, 6
					),
					lean
				)
		_:
			# A molar: the square grinder, three cusps, two roots.
			_tilt(
				TownParts.box(
					parent, "Molar", base + Vector3(0, 0.06, 0),
					Vector3(0.062, 0.055, 0.056) * scale, mat
				),
				lean
			)
			var cusps: Array[Vector3] = [
				Vector3(-0.016, 0.092, -0.014),
				Vector3(0.017, 0.092, -0.012),
				Vector3(0.0, 0.093, 0.017),
			]
			for cusp in cusps:
				_tilt(
					TownParts.sphere(
						parent, "Cusp", base + cusp * scale, 0.016 * scale, 0.03 * scale, mat
					),
					lean
				)
			for side in [-1.0, 1.0]:
				_tilt(
					TownParts.cylinder(
						parent, "ToothRoot",
						base + Vector3(side * 0.016 * scale, 0.022, 0),
						0.012 * scale, 0.008 * scale, 0.05 * scale, root_mat, Vector3.ZERO, 6
					),
					lean
				)


## Give each tooth its own saved interaction body and mesh subtree. The mesh stays
## visibly in the basket until that exact tooth is picked up.
func _add_pickup(
	index: int,
	at: Vector3,
	kind: StringName,
	crown: Material,
	root_mat: Material,
	rng: RandomNumberGenerator
) -> void:
	var pickup := TOOTH_PICKUP_SCRIPT.new() as StaticBody3D
	if pickup == null:
		return
	pickup.name = "Tooth%02d" % index
	pickup.set("save_id", StringName("pickup.rowan_teeth.%02d" % index))
	pickup.set("tooth_kind", kind)
	pickup.set("tooth_name", "%s Tooth" % String(kind).capitalize())
	pickup.set("lore_line", "A %s kept safe in Rowan's records. A tooth is an anchor, not a coin." % String(kind))
	pickup.set("build_fallback_visual", false)
	pickup.position = at
	add_child(pickup)
	_add_tooth(pickup, Vector3.ZERO, kind, crown, root_mat, rng)
	TownParts.merge_children(pickup)


func _tilt(instance: MeshInstance3D, lean: Vector3) -> void:
	if instance == null:
		return
	instance.rotation = lean
