class_name QuestlineAdventure
extends Node3D
## Reusable original mini-adventure shell. Each thin scene supplies `quest_id`;
## all objectives come from the source-supplied questline. No new renderer,
## autoload, physics setting, generated art, item, NPC, enemy type, or save block.

@export var quest_id: StringName = &""

## A shared dungeon shape, not a shared level: the adventure is a hall of six
## chambers with a doorway between each. Each quest fills the same rooms with
## its own points, enemies, reward and colour, so it is a real place to walk
## rather than one flat box with markers on it.
const ROOMS := 6
const ROOM_WIDTH := 14.0
const ROOM_DEPTH := 13.0
const WALL_HEIGHT := 4.2
const DOOR_WIDTH := 3.4
const PART := preload("res://features/world/town/town_parts.gd")

const QUEST_PALETTES: Dictionary = {
	&"quest.trouble_at_old_mill": [Color(0.24, 0.2, 0.15), Color(0.5, 0.38, 0.22)],
	&"quest.hunters_last_trail": [Color(0.16, 0.22, 0.14), Color(0.35, 0.5, 0.28)],
	&"quest.forgotten_fort": [Color(0.2, 0.2, 0.21), Color(0.45, 0.45, 0.47)],
	&"quest.shadows_on_main_street": [Color(0.12, 0.12, 0.17), Color(0.35, 0.32, 0.45)],
	&"quest.lost_spellbook": [Color(0.17, 0.14, 0.23), Color(0.48, 0.36, 0.6)],
	&"quest.debt_collector": [Color(0.22, 0.18, 0.13), Color(0.55, 0.43, 0.25)],
	&"quest.echoes_of_battlefield": [Color(0.18, 0.19, 0.16), Color(0.42, 0.45, 0.38)],
	&"quest.devils_mine": [Color(0.13, 0.12, 0.12), Color(0.4, 0.33, 0.26)],
	&"quest.noble_favor": [Color(0.23, 0.17, 0.19), Color(0.6, 0.45, 0.4)],
	&"quest.traveler_in_black": [Color(0.11, 0.11, 0.14), Color(0.4, 0.38, 0.5)],
}

const REWARD_ITEMS: Dictionary = {
	&"quest.trouble_at_old_mill": &"item.iron_ore",
	&"quest.hunters_last_trail": &"item.bone_shard",
	&"quest.forgotten_fort": &"item.arrow",
	&"quest.shadows_on_main_street": &"item.health_potion",
	&"quest.lost_spellbook": &"item.memory_honey",
	&"quest.debt_collector": &"item.honey",
	&"quest.echoes_of_battlefield": &"item.iron_ore",
	&"quest.devils_mine": &"item.amethyst",
	&"quest.noble_favor": &"item.amethyst",
	&"quest.traveler_in_black": &"item.amethyst",
}

const CHEST_SCENE := preload("res://features/interaction/chest.tscn")
const NOTE_SCRIPT := preload("res://features/interaction/cave_note.gd")

var _place_index := 0
var _palette: Array = []
var _floor_mat: Material
var _wall_mat: Material
var _trim_mat: Material
## Room centres for this adventure's layout. The shared hall fills six; the
## bespoke mill, fort and mine fill three of their own.
var _spots: Array[Vector3] = []

## Three quests get a hand-shaped layout instead of the shared hall. The other
## seven keep the hall so they are not all the same shape.
const BESPOKE := [
	&"quest.trouble_at_old_mill",
	&"quest.forgotten_fort",
	&"quest.devils_mine",
]


func _ready() -> void:
	_palette = QUEST_PALETTES.get(quest_id, [Color(0.18, 0.16, 0.13), Color(0.4, 0.35, 0.28)])
	_floor_mat = PART.material(_palette[0], 0.97)
	_wall_mat = PART.material(Color(_palette[0]).lightened(0.12), 0.96)
	_trim_mat = PART.material(_palette[1], 0.9)
	_build_shell()
	if BESPOKE.has(quest_id):
		var marker := Node3D.new()
		marker.name = "BespokeLayout"
		marker.set_meta("quest_id", quest_id)
		add_child(marker)
	_build_quest()
	_build_entrance_note()
	_build_reward()
	_add_giver_lore_note()
	_add_exit()
	# The thin scenes still spawn the player at z = 8, which is behind the
	# entrance wall. Put them inside the first chamber instead.
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null:
		player.global_position = Vector3(0.0, 0.2, 2.6)
	if Game.state == Game.State.PLAYING:
		return
	Game.set_state(Game.State.PLAYING)


func _room_center_z(index: int) -> float:
	return -float(index) * ROOM_DEPTH


func _build_shell() -> void:
	match quest_id:
		&"quest.trouble_at_old_mill":
			_build_mill()
		&"quest.forgotten_fort":
			_build_fort()
		&"quest.devils_mine":
			_build_mine()
		_:
			_build_hall()


# --- bespoke layouts ---------------------------------------------------------

## The mill: an entry room, a wide milling floor, and a shrine cellar reached
## west through a short corridor. An L-shaped route, not a straight hall.
func _build_mill() -> void:
	_chamber(Vector3(0, 0, 0), Vector2(14, 10), ["s"])
	_corridor(Vector3(0, 0, -5), Vector3(0, 0, -11), 4.5)
	_chamber(Vector3(0, 0, -16), Vector2(16, 12), ["n", "w"])
	_corridor(Vector3(-8, 0, -16), Vector3(-14, 0, -16), 4.5)
	_chamber(Vector3(-20, 0, -16), Vector2(12, 12), ["e"])
	# Mill furniture: a millstone, grain sacks and the shrine plinth.
	PART.cylinder(self, "Millstone", Vector3(4.2, 0.55, -16), 1.2, 1.2, 0.5, _trim_mat, Vector3.ZERO, 16)
	for i in 3:
		PART.box(self, "GrainSack", Vector3(-4.5 + float(i) * 0.9, 0.35, -12.5),
			Vector3(0.7, 0.7, 0.7), _trim_mat)
	PART.box(self, "ShrinePlinth", Vector3(-20, 0.5, -19), Vector3(1.6, 1.0, 1.0), _trim_mat)
	PART.cylinder(self, "ShrineCandle", Vector3(-20, 1.2, -19), 0.08, 0.08, 0.5, _trim_mat, Vector3.ZERO, 6)


## The fort: a wide open courtyard with a barracks wing east and a command
## room west. The courtyard is twice as wide as any hall chamber.
func _build_fort() -> void:
	_chamber(Vector3(0, 0, 0), Vector2(24, 14), ["n"])
	_corridor(Vector3(0, 0, -7), Vector3(0, 0, -14), 5.0)
	_chamber(Vector3(-8, 0, -19), Vector2(12, 10), ["e"])
	_chamber(Vector3(8, 0, -19), Vector2(12, 10), ["w"])
	_corridor(Vector3(-2, 0, -19), Vector3(-8, 0, -19), 4.5)
	_corridor(Vector3(2, 0, -19), Vector3(8, 0, -19), 4.5)
	# Courtyard cover: two palisade stubs and a well.
	PART.box(self, "Palisade", Vector3(-8.5, 0.9, -3.0), Vector3(0.3, 1.8, 3.0), _trim_mat)
	PART.box(self, "Palisade", Vector3(8.5, 0.9, -3.0), Vector3(0.3, 1.8, 3.0), _trim_mat)
	PART.cylinder(self, "FortWell", Vector3(0, 0.45, -2.0), 0.9, 0.9, 0.9, _trim_mat, Vector3.ZERO, 12)
	PART.box(self, "BarracksRack", Vector3(11, 0.8, -21), Vector3(0.2, 1.6, 2.4), _trim_mat)
	PART.box(self, "CommandDesk", Vector3(-10, 0.45, -21), Vector3(2.0, 0.9, 1.0), _trim_mat)


## The mine: a narrow shaft, a wider seam chamber and a deep ore room, with
## timber supports along the way. A straight but claustrophobic route.
func _build_mine() -> void:
	_chamber(Vector3(0, 0, 0), Vector2(10, 10), ["n"])
	_corridor(Vector3(0, 0, -5), Vector3(0, 0, -9), 4.0)
	_chamber(Vector3(0, 0, -14), Vector2(10, 12), ["s", "n"])
	_corridor(Vector3(0, 0, -20), Vector3(0, 0, -24), 4.0)
	_chamber(Vector3(0, 0, -30), Vector2(14, 12), ["n"])
	for z in [-7.0, -20.0, -26.0]:
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			PART.box(self, "MineSupport", Vector3(side * 3.0, 1.4, float(z)),
				Vector3(0.3, 2.8, 0.3), _trim_mat)
			PART.box(self, "MineBeam", Vector3(side * 1.6, 2.7, float(z)),
				Vector3(3.4, 0.25, 0.3), _trim_mat)
	for i in 4:
		PART.sphere(self, "OreRock", Vector3(-4.0 + float(i) * 2.4, 0.4, -32.0 + float(i % 2)),
			0.5 + 0.15 * float(i % 2), 0.6, _trim_mat)


## One chamber: floor, four walls with door gaps on the listed sides, and a
## lamp. Registers its centre so objective points land inside it.
func _chamber(center: Vector3, size: Vector2, open: Array) -> void:
	var half := size * 0.5
	PART.box(self, "Floor", Vector3(center.x, -0.2, center.z),
		Vector3(size.x, 0.4, size.y), _floor_mat)
	PART.collision(self, Vector3(size.x, 0.4, size.y), Vector3(center.x, -0.2, center.z))
	_wall_side(center, half, "n", size, open.has("n"))
	_wall_side(center, half, "s", size, open.has("s"))
	_wall_side(center, half, "w", size, open.has("w"))
	_wall_side(center, half, "e", size, open.has("e"))
	var lamp := OmniLight3D.new()
	lamp.name = "BespokeLamp%d" % _spots.size()
	lamp.position = Vector3(center.x, 3.4, center.z)
	lamp.light_color = Color(0.82, 0.72, 0.55).lerp(_palette[1], 0.4)
	lamp.light_energy = 1.7
	lamp.omni_range = 18.0
	lamp.shadow_enabled = false
	add_child(lamp)
	_spots.append(center)


func _wall_side(center: Vector3, half: Vector2, side: String, size: Vector2, gap: bool) -> void:
	var door := 3.2
	var horizontal := side == "n" or side == "s"
	var length := size.x if horizontal else size.y
	if not gap:
		var wall_size := Vector3(length, WALL_HEIGHT, 0.4) if horizontal else Vector3(0.4, WALL_HEIGHT, length)
		var wall_at := center
		match side:
			"n": wall_at += Vector3(0, WALL_HEIGHT * 0.5, -half.y)
			"s": wall_at += Vector3(0, WALL_HEIGHT * 0.5, half.y)
			"w": wall_at += Vector3(-half.x, WALL_HEIGHT * 0.5, 0)
			"e": wall_at += Vector3(half.x, WALL_HEIGHT * 0.5, 0)
		PART.box(self, "Wall_%s_%d_%d" % [side, int(center.x), int(center.z)], wall_at, wall_size, _wall_mat)
		PART.collision(self, wall_size, wall_at)
		return
	var remaining := maxf(length - door, 0.5) * 0.5
	var offset := door * 0.5 + remaining
	for side_value in [-1.0, 1.0]:
		var s: float = float(side_value)
		var wall_size := Vector3(remaining, WALL_HEIGHT, 0.4) if horizontal else Vector3(0.4, WALL_HEIGHT, remaining)
		var wall_at := center
		match side:
			"n": wall_at += Vector3(s * offset, WALL_HEIGHT * 0.5, -half.y)
			"s": wall_at += Vector3(s * offset, WALL_HEIGHT * 0.5, half.y)
			"w": wall_at += Vector3(-half.x, WALL_HEIGHT * 0.5, s * offset)
			"e": wall_at += Vector3(half.x, WALL_HEIGHT * 0.5, s * offset)
		PART.box(self, "Wall_%s_%d_%d_%d" % [side, int(center.x), int(center.z), int(s)],
			wall_at, wall_size, _wall_mat)
		PART.collision(self, wall_size, wall_at)
	var lintel_size := Vector3(door, WALL_HEIGHT - 2.4, 0.4) if horizontal else Vector3(0.4, WALL_HEIGHT - 2.4, door)
	var lintel_at := center + Vector3(0, 2.4, 0)
	match side:
		"n": lintel_at += Vector3(0, 0, -half.y)
		"s": lintel_at += Vector3(0, 0, half.y)
		"w": lintel_at += Vector3(-half.x, 0, 0)
		"e": lintel_at += Vector3(half.x, 0, 0)
	PART.box(self, "Lintel_%s_%d_%d" % [side, int(center.x), int(center.z)], lintel_at, lintel_size, _trim_mat)


## A floor strip between two chambers, with low side walls so it reads as a
## passage rather than an open gap. Both ends are axis-aligned in every layout.
func _corridor(from: Vector3, to: Vector3, width: float) -> void:
	var mid := (from + to) * 0.5
	var length := (to - from).length()
	var along_z := absf(to.z - from.z) >= absf(to.x - from.x)
	var size := Vector3(width, 0.4, length) if along_z else Vector3(length, 0.4, width)
	PART.box(self, "CorridorFloor", Vector3(mid.x, -0.2, mid.z), size, _floor_mat)
	PART.collision(self, size, Vector3(mid.x, -0.2, mid.z))
	var wall_size := Vector3(0.3, WALL_HEIGHT, length) if along_z else Vector3(length, WALL_HEIGHT, 0.3)
	for side_value in [-1.0, 1.0]:
		var s: float = float(side_value)
		var wall_at := Vector3(mid.x + s * width * 0.5, WALL_HEIGHT * 0.5, mid.z)
		if not along_z:
			wall_at = Vector3(mid.x, WALL_HEIGHT * 0.5, mid.z + s * width * 0.5)
		PART.box(self, "CorridorWall", wall_at, wall_size, _wall_mat)
		PART.collision(self, wall_size, wall_at)


## The shared six-chamber hall used by the other seven quests.
func _build_hall() -> void:
	var length := float(ROOMS) * ROOM_DEPTH + 6.0
	var start_z := 5.0
	var end_z := start_z - length

	PART.box(self, "Floor", Vector3(0, -0.2, (start_z + end_z) * 0.5),
		Vector3(ROOM_WIDTH, 0.4, length), _floor_mat)
	PART.collision(self, Vector3(ROOM_WIDTH, 0.4, length),
		Vector3(0, -0.2, (start_z + end_z) * 0.5))

	# Long side walls and the two end walls.
	for side_value in [-1.0, 1.0]:
		var side: float = float(side_value)
		PART.box(self, "SideWall", Vector3(side * ROOM_WIDTH * 0.5, WALL_HEIGHT * 0.5, (start_z + end_z) * 0.5),
			Vector3(0.4, WALL_HEIGHT, length), _wall_mat)
		PART.collision(self, Vector3(0.4, WALL_HEIGHT, length),
			Vector3(side * ROOM_WIDTH * 0.5, WALL_HEIGHT * 0.5, (start_z + end_z) * 0.5))
	for end in [start_z, end_z]:
		PART.box(self, "EndWall", Vector3(0, WALL_HEIGHT * 0.5, end),
			Vector3(ROOM_WIDTH, WALL_HEIGHT, 0.4), _wall_mat)
		PART.collision(self, Vector3(ROOM_WIDTH, WALL_HEIGHT, 0.4),
			Vector3(0, WALL_HEIGHT * 0.5, end))

	# Cross walls split the hall into chambers, each with a central doorway.
	for i in ROOMS - 1:
		var z := _room_center_z(i) - ROOM_DEPTH * 0.5
		var remainder := (ROOM_WIDTH - DOOR_WIDTH) * 0.5
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			var x: float = side * (DOOR_WIDTH * 0.5 + remainder * 0.5)
			PART.box(self, "ChamberWall%d%s" % [i, "a" if side < 0.0 else "b"],
				Vector3(x, WALL_HEIGHT * 0.5, z),
				Vector3(remainder, WALL_HEIGHT, 0.4), _wall_mat)
			PART.collision(self, Vector3(remainder, WALL_HEIGHT, 0.4),
				Vector3(x, WALL_HEIGHT * 0.5, z))
		PART.box(self, "DoorLintel", Vector3(0, WALL_HEIGHT - 0.4, z),
			Vector3(DOOR_WIDTH, 0.8, 0.4), _trim_mat)

	# One warm lamp per chamber so no room is a black box.
	for i in ROOMS:
		_spots.append(Vector3(0, 0, _room_center_z(i)))
		var lamp := OmniLight3D.new()
		lamp.name = "ChamberLight%d" % i
		lamp.position = Vector3(0, 3.4, _room_center_z(i))
		lamp.light_color = Color(0.82, 0.72, 0.55).lerp(_palette[1], 0.4)
		lamp.light_energy = 1.6
		lamp.omni_range = 16.0
		lamp.shadow_enabled = false
		add_child(lamp)

	# A few crates and a barrel per chamber break the long sightline without
	# blocking the doorway.
	for i in ROOMS:
		var z := _room_center_z(i)
		PART.box(self, "Crate", Vector3(-4.4, 0.45, z + 2.2), Vector3(1.0, 0.9, 1.0), _trim_mat)
		PART.box(self, "Crate", Vector3(4.6, 0.35, z - 2.6), Vector3(1.2, 0.7, 0.9), _trim_mat)
		PART.cylinder(self, "Barrel", Vector3(4.2, 0.55, z + 2.4), 0.42, 0.42, 1.1, _trim_mat,
			Vector3.ZERO, 8)


## Spreads objective points and enemies through the chambers instead of piling
## them into one room. Points keep their authored x/z shape but land in a
## different chamber each time.
func _place(at: Vector3) -> Vector3:
	if _spots.is_empty():
		return at
	var room := mini(int(_place_index / 3.0), maxi(_spots.size() - 2, 0))
	_place_index += 1
	var centre: Vector3 = _spots[room]
	return Vector3(
		centre.x + clampf(at.x, -4.5, 4.5),
		at.y,
		centre.z + clampf(at.z * 0.45, -4.0, 4.0)
	)


func _build_entrance_note() -> void:
	var note := NOTE_SCRIPT.new() as StaticBody3D
	if note == null:
		return
	note.name = "QuestBoard"
	note.position = Vector3(-4.6, 0.9, 4.4)
	var definition := QuestlineExpansion.find_questline(quest_id)
	if not definition.is_empty():
		note.set("note_title", String(definition.get("title", "Quest")))
		note.set("note_role", "Quest note")
		note.set("lines", PackedStringArray([String(definition.get("summary", ""))]))
	note.collision_layer = 16
	note.collision_mask = 0
	note.add_to_group("interactable")
	add_child(note)
	PART.box(self, "BoardPost", Vector3(-4.6, 0.55, 4.4), Vector3(0.12, 1.1, 0.12), _trim_mat)


## A reward chest in the last chamber. The quest still pays through its giver;
## this is the place's own find, and it is saveable per quest.
func _build_reward() -> void:
	var chest := CHEST_SCENE.instantiate() as StaticBody3D
	if chest == null:
		return
	chest.name = "QuestRewardChest"
	var last: Vector3 = _spots.back() if not _spots.is_empty() else Vector3.ZERO
	chest.position = Vector3(last.x, 0.05, last.z - 3.2)
	chest.set("save_id", StringName("questline.%s.reward" % quest_id))
	chest.set("loot_id", REWARD_ITEMS.get(quest_id, &"item.iron_ore"))
	chest.set("amount", 2 if quest_id == &"quest.forgotten_fort" else 1)
	chest.set("use_sprite", false)
	add_child(chest)


func _build_quest() -> void:
	match quest_id:
		&"quest.trouble_at_old_mill":
			_step(&"investigate_abandoned_mill", "Investigate the abandoned mill", Vector3(4, 0.3, 2), ["The mill itself is quiet. Noise answers from below."])
			_step(&"enter_hidden_cellar", "Enter a hidden cellar", Vector3(-4, 0.3, 3), ["A hidden cellar opens beneath a broken sill."])
			_step(&"follow_tunnels", "Follow tunnels", Vector3(0, 0.3, -4), ["Tunnels run beneath the structure."])
			_enemy(GHOST_SPIDER, &"defeat_creatures", Vector3(1, 0.1, -1))
			_step(&"discover_old_magical_shrine", "Discover an old magical shrine", Vector3(4, 0.3, -4), ["An old shrine stands in the tunnel."])
		&"quest.hunters_last_trail":
			_step(&"visit_hunters_camp", "Visit the hunter's camp", Vector3(4, 0.3, 3), ["The hunter's camp is picked clean but not erased."])
			_step(&"follow_tracks", "Follow tracks", Vector3(-3, 0.3, 2), ["Fresh prints and clawed marks lead on."])
			_enemy(MARROW_HOUND, &"defeat_hostile_wildlife", Vector3(0, 0.1, -1))
			_step(&"locate_cave_system", "Locate a cave system", Vector3(4, 0.3, -3), ["A cave system opens ahead."])
			_step(&"find_hunter", "Find the hunter", Vector3(-4, 0.3, -4), ["The renowned hunter is still here."])
			_enemy(MARROW_HOUND, &"kill_or_capture_beast", Vector3(4, 0.1, -4))
		&"quest.forgotten_fort":
			_step(&"travel_to_fort", "Travel to Fort", Vector3(4, 0.3, 3), ["An abandoned military fort has become occupied."])
			_enemy(GUEST, &"eliminate_guards_outside", Vector3(0, 0.1, 2))
			_step(&"search_barracks", "Search barracks", Vector3(-4, 0.3, -2), ["Barracks beds, racks, and old stores."])
			_step(&"discover_hidden_documents", "Discover hidden documents", Vector3(4, 0.3, -4), ["Hidden documents list orders, rosters, and a command name."])
			_enemy(GUEST, &"confront_occupying_leader", Vector3(4, 0.1, -4))
			_choice(
				&"choose_fort_outcome", "Decide what to do with the fort",
				["What will you choose?"], [
					{"id": &"settle", "text": "Decide what to do with the fort."},
					{"id": &"withdraw", "text": "Withdraw without claiming it."},
				], Vector3(-4, 0.3, 4)
			)
		&"quest.shadows_on_main_street":
			_step(&"question_witnesses", "Question witnesses", Vector3(4, 0.3, 3), ["Witnesses remember shapes after sunset."])
			_step(&"patrol_town_at_night", "Patrol at night", Vector3(-4, 0.3, 3), ["Night patrol reveals suspicious figures."])
			_step(&"follow_suspicious_figures", "Follow suspicious figures", Vector3(0, 0.3, -3), ["Suspicious figures lead underground."])
			_step(&"discover_underground_hideout", "Discover underground hideout", Vector3(4, 0.3, -4), ["An underground hideout holds silence."])
			_step(&"rescue_captives", "Rescue captives", Vector3(-4, 0.3, -4), ["Captives are rescued."])
		&"quest.lost_spellbook":
			_step(&"investigate_apprentices_quarters", "Investigate Apprentice's Quarters", Vector3(4, 0.3, 3), ["Apprentice's Quarters are in disarray."])
			_step(&"follow_magical_disturbances", "Follow magical disturbances", Vector3(-3, 0.3, 1), ["Magical disturbances trail onward."])
			_step(&"travel_to_ruins", "Travel to Ruins", Vector3(0, 0.3, -4), ["Ancient ruins answer."])
			_step(&"recover_spellbook", "Recover the spellbook", Vector3(4, 0.3, -4), ["A dangerous spellbook."])
			_enemy(GUEST, &"defeat_magic_affected_enemies", Vector3(-4, 0.1, -4))
		&"quest.debt_collector":
			_step(&"locate_debtor_one", "Locate debtor one", Vector3(4, 0.3, 3), ["Debtor one fled into the wilderness."])
			_step(&"locate_debtor_two", "Locate debtor two", Vector3(-4, 0.3, 3), ["Debtor two hides."])
			_step(&"locate_debtor_three", "Locate debtor three", Vector3(0, 0.3, -3), ["Debtor three."])
			_step(&"learn_why_they_fled", "Learn why they fled", Vector3(4, 0.3, -4), ["Three reasons; none is silently chosen."])
			_choice(
				&"choose_side", "Choose whether to help Merchant or the debtors",
				["Whose side do you take?"], [
					{"id": &"help_merchant", "text": "Help Merchant."},
					{"id": &"help_debtors", "text": "Help the debtors."},
				], Vector3(-4, 0.3, 4)
			)
			_step(&"resolve_dispute", "Resolve the dispute", Vector3(4, 0.3, 4), ["The dispute is resolved."])
		&"quest.echoes_of_battlefield":
			_step(&"investigate_battlefield", "Investigate World War II battlefield", Vector3(4, 0.3, 3), ["An old World War II battlefield."])
			_step(&"recover_fallen_soldiers_belongings", "Recover fallen soldiers' belongings", Vector3(-4, 0.3, 3), ["Fallen soldiers' belongings."])
			_step(&"discover_haunting_source", "Discover haunting source", Vector3(0, 0.3, -3), ["The source of the haunting."])
			_step(&"enter_crypt_beneath_field", "Enter a crypt beneath the field", Vector3(4, 0.3, -4), ["A crypt beneath the field."])
			_enemy(GUEST, &"defeat_spirit_leader", Vector3(-4, 0.1, -4))
			_step(&"lay_dead_to_rest", "Lay the dead to rest", Vector3(4, 0.3, -4), ["The dead are laid to rest."])
		&"quest.devils_mine":
			_step(&"explore_mine", "Explore the mine", Vector3(4, 0.3, 3), ["An old silver mine. Workers refuse to enter."])
			_step(&"investigate_strange_sounds", "Investigate strange sounds", Vector3(-4, 0.3, 2), ["Strange sounds."])
			_step(&"discover_ancient_ruins", "Discover ancient ruins", Vector3(0, 0.3, -4), ["Ancient ruins underground."])
			_enemy(GHOST_SPIDER, &"defeat_creatures", Vector3(1, 0.1, -1))
			_step(&"recover_valuable_ore", "Recover valuable ore", Vector3(4, 0.3, -4), ["Valuable ore."])
		&"quest.noble_favor":
			_step(&"investigate_manor", "Investigate the manor", Vector3(4, 0.3, 3), ["A family heirloom was stolen by thieves."])
			_step(&"follow_clues_to_hideout", "Follow clues", Vector3(-4, 0.3, 3), ["Clues lead to a hideout."])
			_step(&"infiltrate_hideout", "Infiltrate the hideout", Vector3(0, 0.3, -3), ["Infiltrate."])
			_step(&"recover_heirloom", "Recover heirloom", Vector3(4, 0.3, -4), ["Recovered heirloom."])
			_step(&"learn_thieves_motives", "Learn thieves' motives", Vector3(-4, 0.3, -4), ["Motives are learned; no motive is silently invented."])
			_choice(
				&"decide_return_item", "Decide whether to return the item",
				["What will you do with it?"], [
					{"id": &"return_item", "text": "Return the item."},
					{"id": &"keep_item", "text": "Keep the item."},
				], Vector3(4, 0.3, 4)
			)
		&"quest.traveler_in_black":
			_step(&"journey_to_ancient_ruins", "Journey to Ancient Ruins", Vector3(4, 0.3, 3), ["Ancient Ruins."])
			_step(&"solve_puzzles", "Solve puzzles", Vector3(-4, 0.3, 3), ["Puzzles within."])
			_step(&"recover_artifact", "Recover artifact", Vector3(0, 0.3, -4), ["Artifact recovered."])
			_step(&"learn_true_identity", "Learn Traveler's true identity", Vector3(4, 0.3, -4), ["Traveler's true identity."])
			_choice(
				&"choose_recipient", "Decide who receives the artifact",
				["Who receives it?"], [
					{"id": &"traveler", "text": "Give it to Traveler."},
					{"id": &"player", "text": "Keep it yourself."},
				], Vector3(-4, 0.3, 4)
			)
			_step(&"deal_with_consequences", "Deal with consequences", Vector3(4, 0.3, 4), ["Consequences follow."])


func _step(objective_id: StringName, title: String, at: Vector3, lines: Array) -> void:
	var step := QuestlineStep.new()
	step.name = "Step_%s" % objective_id
	step.quest_id = quest_id
	step.objective_id = objective_id
	step.title = title
	step.lines = PackedStringArray(lines)
	step.position = _place(at)
	add_child(step)


func _choice(
	objective_id: StringName, title: String, lines: Array,
	choices: Array[Dictionary], at: Vector3
) -> void:
	var choice_node := QuestlineChoice.new()
	choice_node.name = "Choice_%s" % objective_id
	choice_node.quest_id = quest_id
	choice_node.objective_id = objective_id
	choice_node.title = title
	choice_node.lines = PackedStringArray(lines)
	choice_node.choices = choices.duplicate(true)
	choice_node.position = _place(at)
	add_child(choice_node)


func _enemy(scene_path: String, objective_id: StringName, at: Vector3) -> void:
	if scene_path.is_empty():
		return
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return
	var enemy: Node3D = packed.instantiate() as Node3D
	if enemy == null:
		return
	enemy.name = "QuestEnemy_%s" % objective_id
	enemy.position = _place(at)
	var relay := QuestlineDeathRelay.new()
	relay.quest_id = quest_id
	relay.objective_id = objective_id
	enemy.add_child(relay)
	if objective_id == &"kill_or_capture_beast":
		enemy.set("capturable", true)
		if enemy.has_signal("capture_completed"):
			var capture_relay := QuestlineCaptureRelay.new()
			capture_relay.quest_id = quest_id
			capture_relay.objective_id = objective_id
			enemy.add_child(capture_relay)
	add_child(enemy)


const GHOST_SPIDER := "res://features/combat/ghost_spider.tscn"
const MARROW_HOUND := "res://features/world/cave/marrow_hound.tscn"
const GUEST := "res://features/combat/guest.tscn"
const INTERIOR_EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")


## A personal note from the giver, placed near the last chamber. The quest board
## at the entrance carries the objective; this carries the life around it.
func _add_giver_lore_note() -> void:
	var definition := QuestlineExpansion.find_questline(quest_id)
	var npc_name := String(definition.get("npc", ""))
	var lines := QuestGiverLore.note_lines(npc_name)
	if lines.is_empty() or _spots.is_empty():
		return
	var note := NOTE_SCRIPT.new() as StaticBody3D
	if note == null:
		return
	note.name = "GiverLoreNote"
	var last: Vector3 = _spots[_spots.size() - 1]
	note.position = Vector3(last.x + 2.2, 0.9, last.z - 2.4)
	note.set("note_title", QuestGiverLore.note_title(npc_name))
	note.set("note_role", "A note left by %s" % npc_name)
	note.set("lines", lines)
	note.collision_layer = 16
	note.collision_mask = 0
	add_child(note)


func _add_exit() -> void:
	# Beside the arrival point, inside the first chamber, so it is findable on
	# the way in and reachable on the way out.
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(4.8, 0.1, 3.2)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(INTERIOR_EXIT_SCRIPT)
	add_child(exit)
	# `InteriorExit` expects to sit just inside a door; add a visible prompt body.
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 1.8, 0.4)
	shape.shape = box
	exit.add_child(shape)

	# A visible door frame so the way out is not an invisible trigger.
	PART.box(self, "ExitDoorPanel", Vector3(4.8, 1.0, 3.5),
		Vector3(1.25, 2.05, 0.1), _trim_mat)
	for side_value in [-1.0, 1.0]:
		var side: float = float(side_value)
		PART.box(self, "ExitDoorPost", Vector3(4.8 + side * 0.7, 1.05, 3.5),
			Vector3(0.15, 2.25, 0.15), _wall_mat)
	var sign_label := Label3D.new()
	sign_label.name = "ExitSign"
	sign_label.text = "Way out"
	sign_label.position = Vector3(4.8, 2.2, 3.45)
	sign_label.font_size = 64
	sign_label.pixel_size = 0.006
	sign_label.modulate = Color(0.95, 0.88, 0.68)
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign_label)
	# No visual is added; shipped interaction ray can see the collider + prompt is
	# not exposed by `InteriorExit`. A `QuestlineStep`-style return is not used.
