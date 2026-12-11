class_name TownRealm
extends Node3D
## The wider world around Mycelgrove Hollow.
##
## The town scene keeps the authored village; this node grows the land beyond it
## at `_ready()` so the player can walk out of the village in any direction
## instead of through a gate into another scene. It paints the surrounding
## regions (plains, arctic, desert, marsh, forest, ocean) and cross-fades their
## borders, adds lakes and rivers, connects the two outlying villages (Ashfall in
## the northern bog, Thornridge in the eastern hills) with roads, fills the
## forest with varied trees, and scatters the 2D tileset's ground art.
##
## The existing town ground is 212 m square. This node builds a ring of ground
## *outside* that square, so nothing overlaps the authored village and its meadow
## patches. Everything here is content assembled from primitives and shared
## materials; the saved scene only holds this one node. See AGENTS.md 4.5 and 10.2.

const WORLD_HALF := 520.0
## Half-extent of the town's own ground. The ring starts just inside it so the
## two surfaces meet without a visible seam.
const TOWN_HALF := 104.0

const TEX_GRASS := preload("res://assets/from_2d/materials/grass.png")
const TEX_DIRT := preload("res://assets/from_2d/materials/dirt.png")
const TEX_STONE := preload("res://assets/from_2d/materials/stone.png")
const TEX_TREE := preload("res://assets/from_2d/sprites/tree.png")
const TEX_ROCK := preload("res://assets/from_2d/sprites/rock.png")
const TEX_MUSHROOM := preload("res://assets/from_2d/sprites/mushroom.png")
const TEX_FLOWER := preload("res://assets/from_2d/sprites/flower.png")
const TEX_STUMP := preload("res://assets/from_2d/sprites/stump.png")
const TEX_TILESET := preload("res://assets/from_2d/source/Fantasy Village Path Tileset Atlas.png")
const TEX_WATER := preload("res://assets/from_2d/sprites/river_water.png")
## Cut from `Fantasy Village Path Tileset Atlas.png`: a packed-earth path and a
## cobbled lane. Dirt paths run house to market to the road; cobbles mark the
## square itself.
const TEX_PATH_DIRT := preload("res://assets/from_2d/materials/path_dirt.png")
const TEX_PATH_COBBLE := preload("res://assets/from_2d/materials/path_cobble.png")
## Three flower clusters cut from the atlas's path-edge art. Mixed with the
## older single flower, they stop every verge looking like the same plant.
const TEX_FLOWER_CLUSTERS: Array[Texture2D] = [
	preload("res://assets/from_2d/sprites/flower_cluster_a.png"),
	preload("res://assets/from_2d/sprites/flower_cluster_b.png"),
	preload("res://assets/from_2d/sprites/flower_cluster_c.png"),
]
const RIBBON_SCRIPT := preload("res://features/world/town/town_ribbon.gd")
const RIVER_WADE_SCRIPT := preload("res://features/world/river_wade.gd")
const SKY_DIRECTOR_SCRIPT := preload("res://features/world/sky_director_node.gd")
const AUTUMN_AUDIO_SCRIPT := preload("res://features/world/autumn_audio.gd")
const APIARY_HARVEST_SCRIPT := preload("res://features/interaction/apiary_harvest.gd")
const BUILDING_SCRIPT := preload("res://features/world/town/town_building.gd")
const FISHING_SPOT_SCRIPT := preload("res://features/interaction/fishing_spot.gd")
const INVESTIGATION_BOARD_SCRIPT := preload("res://features/interaction/investigation_board.gd")
const BEEKEEPING_SCRIPT := preload("res://features/interaction/beekeeping_station.gd")
const TRACKING_SCRIPT := preload("res://features/interaction/tracking_trail.gd")
const CLOCKWORK_SCRIPT := preload("res://features/interaction/clockwork_puzzle.gd")
const MUSIC_SCRIPT := preload("res://features/interaction/music_puzzle.gd")
const FESTIVAL_BOARD_SCRIPT := preload("res://features/interaction/festival_board.gd")
const LORE_FESTIVAL_SCRIPT := preload("res://features/interaction/lore_festival_site.gd")
const APOTHECARY_SCRIPT := preload("res://features/interaction/apothecary_station.gd")
const MOTH_SCRIPT := preload("res://features/interaction/moth_catching.gd")
const WEB_BELOW_GATE_SCRIPT := preload("res://features/world/town/web_below_gate.gd")
const CAVE_NOTE_SCRIPT := preload("res://features/interaction/cave_note.gd")
const SETTLEMENT_ECHO_SCRIPT := preload("res://features/world/town/settlement_echo.gd")
const PAIR_CHATTER_SCRIPT := preload("res://features/npc/npc_pair_chatter.gd")
const NPC_BASE_SCENE := preload("res://features/npc/npc.tscn")
const ELI_FRAMES := preload("res://assets/from_2d/frames/little_eli.tres")
const BONE_CREATURE_SCENE := preload("res://features/combat/bone_creature.tscn")
const UNDERROOTER_SCENE := preload("res://features/combat/underrooter.tscn")
const WHISPERWING_GLADE := preload("res://features/world/town/whisperwing_glade.gd")
const GLB_WOVEN_BASKET := preload("res://assets/models/props/woven_basket.glb")
const GLB_HERB_BUNDLE := preload("res://assets/models/props/herb_bundle.glb")
const GLB_POTION := preload("res://assets/models/props/potion.glb")
const GLB_WILDFLOWERS := preload("res://assets/models/props/wildflowers.glb")
const GLB_MUSHROOM := preload("res://core/mushroom 1 blender.glb")
const RUIN_CATHEDRAL := preload("res://assets/models/ruins/cathedral_ruin.glb")
const RUIN_ARCH := preload("res://assets/models/ruins/ruin_arch.glb")
const RUIN_STONES := preload("res://assets/models/ruins/speaking_stones.glb")
const RUIN_TEMPLE := preload("res://assets/models/ruins/temple_ruin.glb")
const COTTAGE_SCENE := preload("res://features/world/structures/dark_stone_cottage_02.tscn")
const HOUSE1_SCENE := preload("res://features/world/structures/house1_thatch_cottage.tscn")
const LIMINAL_SCRIPT := preload("res://features/world/liminal_crossing.gd")
const GUEST_SCENE := preload("res://features/combat/guest.tscn")
const PROP_SCRIPT := preload("res://features/world/town/town_prop.gd")
const ICON_SPRUCE_LOG := preload("res://assets/icons/items/spruce_log.svg")
const ICON_BIRCH_LOG := preload("res://assets/icons/items/birch_log.svg")
const ICON_STONE := preload("res://assets/icons/items/stone.svg")

## Leaf tints for the single painted tree texture. A colour below white shifts
## the art towards another season or species without a second asset.
const TINTS: Array[Color] = [
	Color(1, 1, 1, 1),
	Color(0.82, 0.94, 0.78, 1),
	Color(1, 0.9, 0.62, 1),
	Color(0.74, 0.86, 1, 1),
	Color(0.88, 1, 0.8, 1),
]
const SNOW_TINT := Color(0.82, 0.9, 1, 1)
const DEAD_TINT := Color(0.82, 0.78, 0.72, 1)
## Tints for the painted tree texture in the mill's endless autumn: scarlet,
## rust, gold, amber and a green that is still fading.
const AUTUMN_TINTS: Array[Color] = [
	Color(0.86, 0.24, 0.16, 1),
	Color(0.95, 0.44, 0.13, 1),
	Color(0.98, 0.74, 0.20, 1),
	Color(0.80, 0.52, 0.20, 1),
	Color(0.46, 0.58, 0.25, 1),
]

## Petal colours for the flower palette. A tint is applied only to the pale
## petals of an existing bloom texture (`_tinted_flower()`), so one painted flower
## becomes a whole cottage garden without a second art asset. Stems, leaves and
## outlines keep their green, and the old white flower stays the most common
## bloom so colour arrives *around* it. See AGENTS.md 10.2.
const FLOWER_TINTS: Array[Color] = [
	Color(0.93, 0.34, 0.52, 1),   # rose
	Color(0.80, 0.15, 0.20, 1),   # crimson
	Color(0.97, 0.55, 0.18, 1),   # marigold
	Color(0.99, 0.84, 0.28, 1),   # butter
	Color(0.56, 0.34, 0.88, 1),   # violet
	Color(0.78, 0.64, 0.97, 1),   # lavender
	Color(0.36, 0.60, 0.95, 1),   # cornflower
	Color(0.44, 0.86, 0.78, 1),   # mint
]

## Base floor colours for the seven regions. `_seams()` cross-fades the same
## constants, so a region and its border can never drift apart.
const C_ARCTIC := Color(0.86, 0.91, 0.96, 1)
const C_FOREST := Color(0.26, 0.34, 0.22, 1)
const C_DESERT := Color(0.8, 0.68, 0.46, 1)
const C_SAND := Color(0.78, 0.71, 0.52, 1)
const C_MARSH := Color(0.25, 0.31, 0.21, 1)
const C_PLAINS := Color(0.42, 0.56, 0.3, 1)
const C_MEADOW := Color(0.4, 0.5, 0.29, 1)

const NPC_SCENE := preload("res://features/npc/quest_npc.tscn")
const GATE_SCRIPT := preload("res://features/world/area_gate.gd")
const GATHER_SCENE := preload("res://features/gathering/gather_node.tscn")
const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const BIRD_BOY_SCENE := preload("res://features/npc/bird_boy_npc.tscn")
const HAZMAT_PATROL_SCENE := preload("res://features/npc/hazmat_patrol_npc.tscn")

## Where the cave mouth sits beside the north road, and the scene it opens into.
const CAVE_SCENE := "res://features/world/cave/mine_cave.tscn"
const BOUNDARY_OFFICE_SCENE := "res://features/world/interiors/rooms/boundary_office.tscn"
const KANSAS_DOORWAY_SCENE := "res://features/world/interiors/rooms/kansas_doorway.tscn"
const CAVE_MOUTH := Vector2(18, -110)
## The stair down to the Spider Mother's lair. It stands where she used to wait
## in the open, a few metres south of the old cottages: the same spot, now with
## a way down under it.
const LAIR_SCENE := "res://features/world/cave/spider_lair.tscn"
const LAIR_STAIR := Vector2(-12, -46)
## A second cave mouth, out past the old cottages, that opens into the wild
## caves: a different cave on every entry. The Old Adit keeps its own gate.
const WILD_CAVE_SCENE := "res://features/world/cave/wild_caves.tscn"
const WILD_CAVE_MOUTH := Vector2(-56, -62)
## The second boss's door: a fungal sink in the old settlement's edge.
const GUARDIAN_SINK := Vector2(36, -70)
const GUARDIAN_SCENE := "res://features/world/cave/myceliad_hollow.tscn"
## The Bone Meadow, far east of the town: a gate to the bone-shard source.
const BONE_MEADOW := Vector2(150, 40)
## Four places along the authored South River where Rowan can listen and fish.
const FISH_POINTS: Array[Vector2] = [
	Vector2(-84, 26), Vector2(-26, 34), Vector2(32, 43), Vector2(86, 48),
]
const BONE_MEADOW_SCENE := "res://features/world/cave/bone_meadow.tscn"
const MEMORY_STONE_SCENE := preload("res://features/magic/memory_stone.tscn")
const LORE_WELL_SCENE := preload("res://features/interaction/lore_well.tscn")
## Thatch's apiary: the bee yard on the open ground east of the Hive Tower. The
## tower stores and sells the honey; the yard is where the bees actually live.
const APIARY := Vector2(68.5, -42.5)
## Ambient pollen cycle: a few bees that visibly travel between the apiary
## flowers and the hives. Decoration only; no groups, collision or save data.
const BEE_CYCLE_SCRIPT := preload("res://features/world/town/bee_cycle.gd")
## A hiding cabinet beside the graves. It is scenery with an interaction, not a
## saveable: only the one-shot discovery flag is persistent.
const HIDING_SPOT_SCRIPT := preload("res://features/hiding/hiding_spot.gd")
## The graveyard's own creature: a Loose Shadow, canon's bodiless Wolding shadow.
const LOOSE_SHADOW_SCENE := preload("res://features/world/graveyard/loose_shadow.tscn")
const CEMETERY_DREAD_SCRIPT := preload("res://features/world/graveyard/cemetery_dread.gd")
const SEASON_DRESSING_SCRIPT := preload("res://features/world/season_dressing.gd")
const KEEPER_FINE_SCRIPT := preload("res://features/sandbox/keeper_fine_box.gd")
const FOR_SALE_SCRIPT := preload("res://features/sandbox/for_sale_sign.gd")
const OWNED_STORAGE_SCRIPT := preload("res://features/sandbox/owned_storehouse.gd")
const FACTION_BOARD_SCRIPT := preload("res://features/sandbox/faction_board.gd")
const MARRIAGE_ALTAR_SCRIPT := preload("res://features/sandbox/marriage_altar.gd")
const HORSE_SCRIPT := preload("res://features/sandbox/rideable_horse.gd")
## The farm is southeast of the Hollow. Its cider mill sits on the farm's west
## track, toward the road that leaves for Stonebridge; the two map pins remain
## separate so they can be discovered and fast-travelled to independently.
const FARMSTEAD := Vector2(112.0, 119.0)
## CANON: the mill is beyond the western tree line on the old road to
## Stonebridge, in a patch of eternal autumn. Moved further out so the season
## has room of its own instead of sitting beside the village meadow.
const CIDER_MILL := Vector2(-272.0, 96.0)
## CANON: beyond the Hollow boundary, a landmark rather than a town. Placed near
## the far west edge of the realm, still reachable by a track.
const LAVENDER_FIELD := Vector2(-424.0, 52.0)
## Radius of the permanent autumn pocket around the mill.
const AUTUMN_RADIUS := 82.0
## The authored tree at (-2, -8) is the Hollow Oak: the oldest natural thing
## in the village. Its node keeps its old name because other content refers to
## it; the lore is added around it rather than by renaming it.
const HOLLOW_OAK := Vector2(-2.0, -8.0)
## The old settlement north of town. The lore says the forest has spent
## centuries trying to remember this place correctly, so its story is told by
## what is missing: a house-shaped gap, scratched-out names and pale honey.
const OLD_SETTLEMENT := Vector2(11.0, -74.0)
const FARMHOUSE_SCENE := "res://features/world/interiors/rooms/farmhouse.tscn"
const FARM_BARN_SCENE := "res://features/world/interiors/rooms/farm_barn.tscn"
const OUTHOUSE_SCENE := "res://features/world/interiors/rooms/outhouse.tscn"
const CIDER_MILL_SCENE := "res://features/world/interiors/rooms/cider_mill.tscn"

## Safe arrival points for map fast travel, keyed by village kind. Filled while
## the village is built, because the generator already knows where its paths and
## doorsteps are. Static so the map screen can read it without walking the tree.
static var _arrivals: Dictionary = {}

## The two smaller settlements reached by road.
##
## Each entry is content, not a system: name, ground tints, flag colours, the
## houses that can be entered, and the villagers who live there. `edge` places
## the settlement's card on the storybook map, and `swatches` is its flag palette.
const VILLAGES: Array[Dictionary] = [
	{
		"name": "Briarbank",
		"kind": &"briarbank",
		"centre": Vector2(-238, 254),
		"count": 6,
		"wall": Color(0.66, 0.58, 0.46, 1),
		"roof": Color(0.36, 0.28, 0.18, 1),
		"green": Color(0.42, 0.45, 0.3, 1),
		"flag_at": Vector2(-30, 20),
		"emblem": &"cake",
		"flag": [
			Color(0.72, 0.64, 0.44, 1),
			Color(0.88, 0.83, 0.62, 1),
			Color(0.36, 0.45, 0.26, 1),
			Color(0.7, 0.36, 0.24, 1),
		],
		"swatches": [
			Color(0.72, 0.64, 0.44, 1),
			Color(0.88, 0.83, 0.62, 1),
			Color(0.36, 0.45, 0.26, 1),
			Color(0.7, 0.36, 0.24, 1),
		],
		"mood": "south-west · animals and cake",
		"symbol": "A cake slice above three hoof marks",
		"edge": "south-west",
		"interiors": [
			"res://features/world/interiors/rooms/briarbank_market_house.tscn",
		],
		"people": [
			{
				"name": "Tamsin Knead",
				"role": "Cake-trader",
				"coat": Color(0.5, 0.38, 0.26, 1),
				"trim": Color(0.86, 0.8, 0.62, 1),
				"skin": Color(0.8, 0.68, 0.54, 1),
				"hair": Color(0.44, 0.26, 0.16, 1),
				"hat": 0,
				"skirt": true,
				"lines": [
					"The cake got out of hand once. We still trade in it, but we read the marks on every crate.",
					"An animal bought here comes with a debt attached. Read both halves of the paper before you sign.",
				],
			},
			{
				"name": "Hollis Bramble",
				"role": "Boundary Carter",
				"coat": Color(0.42, 0.46, 0.28, 1),
				"trim": Color(0.8, 0.76, 0.56, 1),
				"skin": Color(0.78, 0.64, 0.5, 1),
				"hair": Color(0.32, 0.28, 0.18, 1),
				"hat": 1,
				"skirt": false,
				"lines": [
					"The Lavender Field is a boundary, not a destination. Outsiders reach it without knowing they have.",
					"You can see the village from out there. That does not mean there is a way back.",
				],
			},
			{
				"name": "Nell Ledger",
				"role": "Market Scribe",
				"coat": Color(0.5, 0.44, 0.34, 1),
				"trim": Color(0.86, 0.8, 0.64, 1),
				"skin": Color(0.82, 0.7, 0.6, 1),
				"hair": Color(0.4, 0.3, 0.2, 1),
				"hat": 0,
				"skirt": true,
				"lines": [
					"Briarbank keeps its own marks. We are a settlement, not a district of the Hollow.",
					"Every crate leaves with two halves of a paper. Read both, or the animal comes back owed.",
				],
			},
		],
	},
	{
		"name": "Redmere",
		"kind": &"redmere",
		"centre": Vector2(310, -250),
		"count": 6,
		"wall": Color(0.61, 0.58, 0.55, 1),
		"roof": Color(0.3, 0.22, 0.2, 1),
		"green": Color(0.44, 0.4, 0.4, 1),
		"flag_at": Vector2(-30, 20),
		"emblem": &"marrow",
		"flag": [
			Color(0.72, 0.7, 0.65, 1),
			Color(0.86, 0.83, 0.76, 1),
			Color(0.3, 0.24, 0.23, 1),
			Color(0.54, 0.18, 0.16, 1),
		],
		"swatches": [
			Color(0.72, 0.7, 0.65, 1),
			Color(0.86, 0.83, 0.76, 1),
			Color(0.3, 0.24, 0.23, 1),
			Color(0.54, 0.18, 0.16, 1),
		],
		"mood": "east · bone and boundary",
		"symbol": "A pale bone above a red boundary line",
		"edge": "east",
		"interiors": [
			"res://features/world/interiors/rooms/redmere_burial_house.tscn",
		],
		"people": [
			{
				"name": "Ossa Marrow",
				"role": "Bone Keeper",
				"coat": Color(0.44, 0.4, 0.37, 1),
				"trim": Color(0.82, 0.77, 0.66, 1),
				"skin": Color(0.78, 0.7, 0.62, 1),
				"hair": Color(0.58, 0.54, 0.5, 1),
				"hat": 0,
				"skirt": true,
				"lines": [
					"The dead do not lie still here. They grow into the boundary and hold it.",
					"A Peacekeeper is a promise given weight. Do not mistake it for permission to punish.",
				],
			},
			{
				"name": "Warden Redd",
				"role": "Red-Watcher",
				"coat": Color(0.5, 0.24, 0.22, 1),
				"trim": Color(0.8, 0.72, 0.64, 1),
				"skin": Color(0.76, 0.68, 0.6, 1),
				"hair": Color(0.3, 0.26, 0.24, 1),
				"hat": 1,
				"skirt": false,
				"lines": [
					"I watch the red seepage and the warm ground. When the dead trees change, I write it down.",
					"Do not touch the red, even when it looks like water. The forest grows what it needs.",
				],
			},
			{
				"name": "Sext Marrow",
				"role": "Grave-steward",
				"coat": Color(0.34, 0.34, 0.36, 1),
				"trim": Color(0.76, 0.74, 0.68, 1),
				"skin": Color(0.74, 0.66, 0.6, 1),
				"hair": Color(0.5, 0.5, 0.48, 1),
				"hat": 0,
				"skirt": true,
				"lines": [
					"We use stone markers and witness lists here, not silk and honey contracts.",
					"Do not collect growing bone. If the ground cracks underfoot, retreat without running.",
				],
			},
		],
	},
	{
		"name": "Ashfall",
		"kind": &"ashfall",
		"centre": Vector2(20, -300),
		"count": 7,
		"wall": Color(0.7, 0.7, 0.68, 1),
		"roof": Color(0.33, 0.4, 0.33, 1),
		"green": Color(0.42, 0.44, 0.38, 1),
		"flag_at": Vector2(-30, 20),
		"emblem": &"ash",
		"flag": [
			Color(0.6, 0.61, 0.61, 1),
			Color(0.88, 0.87, 0.82, 1),
			Color(0.28, 0.36, 0.27, 1),
		],
		"swatches": [
			Color(0.6, 0.61, 0.61, 1),
			Color(0.88, 0.87, 0.82, 1),
			Color(0.3, 0.4, 0.3, 1),
			Color(0.45, 0.38, 0.52, 1),
		],
		"mood": "north · ash and bog",
		"symbol": "Three ash flakes over a reed-filled marsh",
		"edge": "north",
		"interiors": [
			"res://features/world/interiors/rooms/ashfall_house.tscn",
			"res://features/world/interiors/rooms/ashfall_bothy.tscn",
			"res://features/world/interiors/rooms/ashfall_shrine.tscn",
		],
		"people": [
			{
				"name": "Maren Ash",
				"role": "Fenwalker",
				"coat": Color(0.45, 0.46, 0.47, 1),
				"trim": Color(0.82, 0.81, 0.76, 1),
				"skin": Color(0.78, 0.72, 0.66, 1),
				"hair": Color(0.66, 0.64, 0.61, 1),
				"hat": 1,
				"skirt": true,
				"lines": [
					"The ash falls thin here, but it never stops.",
					"Keep to the boardwalks. The bog takes what it likes.",
				],
				"quest": {
					"id": &"quest.ashfall_mushrooms",
					"deliver": &"item.mushroom",
					"deliver_amount": 2,
					"reward": &"item.health_potion",
					"reward_amount": 1,
					"coins": 12,
					"favor": 2,
					"offer": [
						"The pot is thin tonight. Two mushrooms would thicken it.",
						"Mind the pale ones. They bite back.",
					],
					"waiting": [
						"Two mushrooms. The pot can wait a little longer.",
					],
					"turn_in": [
						"Good and earthy. Here, take this for the road.",
					],
				},
			},
			{
				"name": "Pell",
				"role": "Reed-cutter",
				"coat": Color(0.3, 0.38, 0.28, 1),
				"trim": Color(0.45, 0.38, 0.52, 1),
				"skin": Color(0.8, 0.68, 0.55, 1),
				"hair": Color(0.24, 0.2, 0.18, 1),
				"hat": 0,
				"skirt": false,
				"lines": [
					"Mind the pale flakes. Some of them are moths.",
					"Nothing here stays buried long.",
				],
				"quest": {
					"id": &"quest.ashfall_snags",
					"deliver": &"item.spruce_log",
					"deliver_amount": 3,
					"reward": &"item.honey",
					"reward_amount": 2,
					"coins": 10,
					"favor": 1,
					"offer": [
						"Boardwalk's sagging again. Three spruce logs would set it right.",
						"Any deadfall will do. It all floats the same.",
					],
					"waiting": [
						"Three logs. The bog is patient. I am not.",
					],
					"turn_in": [
						"Straight and dry. That'll hold another winter.",
					],
				},
			},
			{
				"name": "Furnace Tender",
				"role": "Cathedral Keeper",
				"coat": Color(0.24, 0.24, 0.25, 1),
				"trim": Color(0.7, 0.64, 0.56, 1),
				"skin": Color(0.66, 0.56, 0.48, 1),
				"hair": Color(0.2, 0.18, 0.18, 1),
				"hat": 0,
				"skirt": false,
				"lines": [
					"The city only functions while the furnace is lit. Nobody asks what burns inside.",
					"The windows are warded glass. Keep your questions to yourself and your hands off the panes.",
				],
			},
			{
				"name": "Copper Wire",
				"role": "Ash Runner",
				"coat": Color(0.2, 0.22, 0.24, 1),
				"trim": Color(0.72, 0.46, 0.28, 1),
				"skin": Color(0.72, 0.6, 0.5, 1),
				"hair": Color(0.55, 0.28, 0.14, 1),
				"hat": 0,
				"skirt": false,
				"lines": [
					"Ash before sunset is a pattern nobody likes. You learn to read it or you do not last.",
					"Every window facing the western cliffs shattered at once. That was the night I started running.",
				],
			},
		],
	},
	{
		"name": "Thornridge",
		"kind": &"thornridge",
		"centre": Vector2(330, 30),
		"count": 7,
		"wall": Color(0.56, 0.56, 0.56, 1),
		"roof": Color(0.5, 0.3, 0.17, 1),
		"green": Color(0.5, 0.49, 0.46, 1),
		"flag_at": Vector2(-36, -8),
		"emblem": &"thorn",
		"flag": [
			Color(0.42, 0.44, 0.47, 1),
			Color(0.55, 0.56, 0.57, 1),
			Color(0.62, 0.32, 0.16, 1),
		],
		"swatches": [
			Color(0.42, 0.44, 0.47, 1),
			Color(0.62, 0.32, 0.16, 1),
			Color(0.23, 0.3, 0.24, 1),
			Color(0.88, 0.86, 0.8, 1),
		],
		"mood": "east · rocky hills",
		"symbol": "A stone bridge between two thorn-covered peaks",
		"edge": "east",
		"interiors": [
			"res://features/world/interiors/rooms/thornridge_house.tscn",
			"res://features/world/interiors/rooms/thornridge_forge.tscn",
			"res://features/world/interiors/rooms/thornridge_inn.tscn",
			"res://features/world/interiors/rooms/thornridge_chapel.tscn",
		],
		"people": [
			{
				"name": "Bryn Thorne",
				"role": "Bridgekeeper",
				"coat": Color(0.34, 0.36, 0.4, 1),
				"trim": Color(0.62, 0.34, 0.18, 1),
				"skin": Color(0.8, 0.65, 0.5, 1),
				"hair": Color(0.2, 0.17, 0.15, 1),
				"hat": 1,
				"skirt": false,
				"lines": [
					"Cross carefully. The bridge is older than the town.",
					"Rust on the peaks means rain. Rust on the bridge means run.",
				],
				"quest": {
					"id": &"quest.thornridge_stone",
					"deliver": &"item.stone",
					"deliver_amount": 3,
					"coins": 15,
					"xp": 20,
					"favor": 2,
					"offer": [
						"The causeway wants stone. Three fieldstones and we can patch the east span.",
						"Pick them off the scree, not the standing stones.",
					],
					"waiting": [
						"Three stones. The bridge isn't mending itself.",
					],
					"turn_in": [
						"Aye, that's the weight. The bridge thanks you, even if it can't say so.",
					],
				},
			},
			{
				"name": "Sable",
				"role": "Quarry hand",
				"coat": Color(0.22, 0.3, 0.24, 1),
				"trim": Color(0.85, 0.83, 0.77, 1),
				"skin": Color(0.76, 0.62, 0.5, 1),
				"hair": Color(0.3, 0.22, 0.17, 1),
				"hat": 0,
				"skirt": false,
				"lines": [
					"Every stone here was carried up by somebody.",
					"The hills chew boots. Bring two pairs.",
				],
				"quest": {
					"id": &"quest.thornridge_ore",
					"deliver": &"item.iron_ore",
					"deliver_amount": 2,
					"reward": &"item.gemstone",
					"reward_amount": 1,
					"coins": 10,
					"favor": 1,
					"offer": [
						"Two iron ore and I can finish a proper blade blank.",
						"The old adit by the north road is full of it.",
					],
					"waiting": [
						"Two ore. The forge is hot enough.",
					],
					"turn_in": [
						"Rust on the outside, good iron inside. Here—found this in the seam.",
					],
				},
			},
			{
				"name": "Gem Seller",
				"role": "Stone Trader",
				"coat": Color(0.28, 0.32, 0.38, 1),
				"trim": Color(0.78, 0.8, 0.86, 1),
				"skin": Color(0.78, 0.66, 0.54, 1),
				"hair": Color(0.34, 0.28, 0.24, 1),
				"hat": 1,
				"skirt": true,
				"lines": [
					"The hills give stone and the seams give gems. Thornridge trades in both.",
					"Stonebridge is the western crossing. Do not confuse it with us in the east.",
				],
			},
			{
				"name": "Hunter",
				"role": "Hill Tracker",
				"coat": Color(0.34, 0.3, 0.22, 1),
				"trim": Color(0.72, 0.66, 0.5, 1),
				"skin": Color(0.74, 0.62, 0.5, 1),
				"hair": Color(0.26, 0.22, 0.18, 1),
				"hat": 0,
				"skirt": false,
				"lines": [
					"Thornridge is a separate settlement, not a district of the Hollow. Our hills chew boots.",
					"Bring two pairs of boots if you mean to follow me up the quarry road.",
				],
			},
		],
	},
]

@export var seed_value: int = 20261109

var _rng := RandomNumberGenerator.new()
## A second stream, used only by the flower palette and the added drifts. The
## shared `_rng` decides where trees, props and forage stand, so the colour pass
## draws from its own seed and leaves every existing generated position alone.
var _flower_rng := RandomNumberGenerator.new()
## The built palette: the white flower first, then one tinted bloom per
## `FLOWER_TINTS` entry. Built once, on first use (see `_flower_palette()`).
var _flower_palette_cache: Array[Texture2D] = []
## Polylines that trees and dressing must stay off: {"points", "radius"}.
var _roads: Array[Dictionary] = []
## Keep-clear circles: x and z are the centre, y is the radius.
var _clear: Array[Vector3] = []
var _unit_box: BoxMesh
var _prop_counter := 0

var _tree_entries: Array[Dictionary] = []
var _pine_entries: Array[Dictionary] = []
var _dead_entries: Array[Dictionary] = []
var _reed_points: Array[Vector2] = []
var _tuft_points: Array[Dictionary] = []
## Upright billboards for ground dressing (rocks, mushrooms, flowers, ferns,
## stumps). They are batched into one MultiMesh per texture, so a meadow of
## flowers costs one draw call instead of hundreds. See AGENTS.md 10.2.
var _ground_art: Array[Dictionary] = []
## Exact flower centres, captured when each billboard is queued. The pollen
## cycle reads these instead of redrawing the shared flower RNG stream.
var _flower_points: Array[Vector2] = []
## The far forest is one MultiMesh with no colliders, because 1,650 static bodies
## would cost more than the whole town. A small ring of colliders follows the
## player instead so a trunk that looks solid is solid where you actually stand.
## Trunks get real collision this far from the player. Raised from 34 m so a
## tree is not walk-throughable the moment the player leaves the lane; the pool
## is still rebuilt only when the player has moved 4 m.
const FOREST_WALL_RADIUS := 55.0
const FOREST_WALL_REBUILD := 0.6
## Trees further apart than this do not trigger a rebuild, so walking a long
## straight line does not rebuild every frame.
const FOREST_WALL_STEP := 4.0
var _forest_walls: StaticBody3D
var _forest_wall_shapes: Array[CollisionShape3D] = []
var _forest_wall_origin := Vector3(INF, INF, INF)


func _ready() -> void:
	add_to_group(&"town_realm")
	_rng.seed = seed_value
	_flower_rng.seed = seed_value + 7919
	_ground_ring()
	_biomes()
	_roads_and_rivers()
	_paths()
	_house_spurs()
	# Before `_forest()`: both register keep-clear circles so no tree grows
	# through the cave mouth or a road sign.
	_cave_mouth()
	_spider_stair()
	_wild_cave_mouth()
	_guardian_sinkhole()
	_bone_meadow()
	_memory_stone()
	_hidden_memories()
	_thread_treasure()
	_road_signs()
	_biome_landmarks()
	_hollow_oak()
	_whispering_ground()
	_old_settlement_stories()
	_forgotten_quarter()
	_liminal_crossings()
	_woldings()
	_more_district_stories()
	_keeper_fine_box()
	_old_storehouse()
	_new_vendors()
	_sandbox_places()
	_cemetery_hiding()
	_bone_creature()
	_underrooter()
	_whisperwing_glade()
	# After the signposts and before the keep-clear pass inside `_forest()`: the
	# apiary registers its own circle and grows flowers, so it must be built
	# before `_dressing()` batches the ground art.
	_apiary()
	_lore_festivals()
	_lakes()
	_clear.append(Vector3(-48.0, 24.0, 42.0))
	# The hidden Gothic arches stand south of the supplied-art gallery. Register
	# their clearing before `_forest()` so no tree grows through an arch.
	_clear.append(Vector3(-56.0, 6.0, 67.0))
	_forest()
	_villages()
	_village_lore()
	_replace_antler_cottages()
	_replace_house1_pngs()
	_add_house1_extras()
	_npc_pair_chatter()
	_dressing()
	_glb_dressing()
	_glb_village_extras()
	_ground_forage()
	TownParts.merge_children(self)
	_season_dressing()

	# Leaf crunch lives at the mill and listens for the player walking there.
	var leaves_audio := AUTUMN_AUDIO_SCRIPT.new()
	leaves_audio.name = "AutumnLeafAudio"
	leaves_audio.position = Vector3(CIDER_MILL.x, 0, CIDER_MILL.y)
	leaves_audio.set("radius", AUTUMN_RADIUS)
	add_child(leaves_audio)

	# Sibling of WorldEnvironment and FogSurge: it swaps the sky profile and
	# feeds the same HDRI to the water reflections twice a second.
	var sky := SKY_DIRECTOR_SCRIPT.new()
	sky.name = "SkyDirector"
	# The parent is still setting up its authored children during _ready().
	get_parent().add_child.call_deferred(sky)


# --- ground ----------------------------------------------------------------


func _ground_ring() -> void:
	# A frame of four slabs around the town's own 212 m square.
	var band := WORLD_HALF - TOWN_HALF
	var mid := (WORLD_HALF + TOWN_HALF) * 0.5
	var mat := _tiled(C_MEADOW, TEX_GRASS, 0.4)

	_slab("OuterNorth", Vector3(0, -0.25, -mid), Vector3(WORLD_HALF * 2.0, 0.5, band), mat)
	_slab("OuterSouth", Vector3(0, -0.25, mid), Vector3(WORLD_HALF * 2.0, 0.5, band), mat)
	_slab("OuterWest", Vector3(-mid, -0.25, 0), Vector3(band, 0.5, TOWN_HALF * 2.0), mat)
	_slab("OuterEast", Vector3(mid, -0.25, 0), Vector3(band, 0.5, TOWN_HALF * 2.0), mat)


func _slab(node_name: String, centre: Vector3, size: Vector3, mat: Material) -> void:
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = centre
	add_child(holder)
	TownParts.box(holder, "Mesh", Vector3.ZERO, size, mat)
	TownParts.collision(holder, size, Vector3.ZERO)


## Paints one regional floor: a thin, slightly raised box so it reads as a change
## of ground rather than a second collider.
func _floor(node_name: String, rect: Rect2, y: float, mat: Material) -> void:
	_flat(node_name, Vector3(rect.position.x + rect.size.x * 0.5, y, rect.position.y + rect.size.y * 0.5),
		Vector3(rect.size.x, 0.02, rect.size.y), mat)


func _flat(node_name: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = _unit_box
	instance.material_override = mat
	instance.position = at
	instance.scale = size
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _tiled(color: Color, texture: Texture2D, repeat: float = 0.4) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = 0.98
	if texture != null:
		made.albedo_texture = texture
		# LINEAR rather than NEAREST: the source tiles are only 66-80 px, and at
		# world scale NEAREST makes every tile a hard little checkerboard that
		# shimmers in the distance. Smoothing keeps the painted look but lets
		# neighbouring tiles blend into ground instead of a grid.
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		# World-space projection keeps the texture the same size on a 20 m
		# patch and a 340 m region, without hand-made UVs. The 0.62 factor
		# enlarges each tile so the ground reads as terrain, not tiling.
		made.uv1_triplanar = true
		made.uv1_world_triplanar = true
		var scale := maxf(repeat * 0.62, 0.06)
		made.uv1_scale = Vector3(scale, scale, scale)
	return made


## A soft translucent wash used to break up a region's flat colour.
func _overlay(color: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = 1.0
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return made


var _mishap_timer := 0.0


## Lakes and the ocean share the river shader. The waves animate from the
## shader's own `TIME`, so there is no per-frame material edit to maintain.
func _water(color: Color) -> ShaderMaterial:
	return WaterMaterial.make(color, false, color.a)


func _process(delta: float) -> void:
	# Bad answers do not punish instantly. The town sours first, then something
	# comes out of the mist. Once per playthrough, recorded as a fact.
	_mishap_timer += delta
	if _mishap_timer < 30.0:
		return
	_mishap_timer = 0.0
	if not StoryConsequences.mishap_due():
		return
	if WorldState.get_fact(&"story.mishap.triggered", false):
		return
	WorldState.set_fact(&"story.mishap.triggered", true)
	Events.notification_requested.emit(StoryConsequences.MISHAP_LINE)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var tongue := GUEST_SCENE.instantiate() as Node3D
	if tongue == null:
		return
	tongue.position = player.global_position + Vector3(3.5, 0.0, 3.5)
	add_child(tongue)


# --- regions ---------------------------------------------------------------


func _biomes() -> void:
	# The ring around the town is split into seven regions. The town square
	# itself is left to `scenes/town.tscn`.
	var arctic := _tiled(C_ARCTIC, TEX_STONE, 0.32)
	var forest := _tiled(C_FOREST, TEX_GRASS, 0.45)
	var desert := _tiled(C_DESERT, TEX_DIRT, 0.38)
	var sand := _tiled(C_SAND, TEX_DIRT, 0.4)
	var marsh := _tiled(C_MARSH, TEX_GRASS, 0.5)
	var plains := _tiled(C_PLAINS, TEX_GRASS, 0.42)
	var meadow := _tiled(C_MEADOW, TEX_GRASS, 0.44)

	_floor("Arctic", Rect2(-520, -520, 700, 340), 0.012, arctic)
	_floor("DeepForest", Rect2(180, -520, 340, 340), 0.012, forest)
	_floor("Desert", Rect2(180, -180, 340, 360), 0.010, desert)
	_floor("OceanShelf", Rect2(180, 180, 340, 340), 0.010, sand)
	_floor("Marsh", Rect2(-180, 180, 360, 340), 0.012, marsh)
	_floor("PlainsSouthWest", Rect2(-520, 180, 340, 340), 0.012, plains)
	_floor("PlainsWest", Rect2(-520, -180, 340, 360), 0.012, plains)

	# The 74 m band between the town's ground and those regions stays meadow.
	_band_patches(meadow)

	# Broad tonal washes keep each region from reading as one flat colour. Three
	# shared materials keep the whole set to three draw calls after merging.
	var washes: Array[StandardMaterial3D] = [
		_overlay(Color(1, 1, 1, 0.10)),
		_overlay(Color(0.15, 0.2, 0.12, 0.12)),
		_overlay(Color(1, 0.94, 0.78, 0.09)),
	]
	_region_patches(Rect2(-520, -520, 700, 340), washes)
	_region_patches(Rect2(180, -520, 340, 340), washes)
	_region_patches(Rect2(180, -180, 340, 360), washes)
	_region_patches(Rect2(-180, 180, 360, 340), washes)
	_region_patches(Rect2(-520, 180, 340, 340), washes)
	_region_patches(Rect2(-520, -180, 340, 360), washes)

	_seams()


## Cross-fades every border between two regions, so walking from the meadow into
## the desert passes through a band of blended colour instead of a hard line.
##
## Each band is one quad painted with a gradient that is opaque on the first
## region's side and clear twelve metres into the second. A single quad per
## border keeps the whole set to one draw call each; a shader would do the same
## job with more moving parts. See AGENTS.md 4.5 and 10.2.
func _seams() -> void:
	const BAND := 26.0

	# Vertical borders, fading along x. The colour is the region on the -X side.
	_seam("SeamArcticForest", Vector3(180, 0.02, -350), 340.0, BAND, false, C_ARCTIC)
	_seam("SeamPlainsMeadow", Vector3(-180, 0.02, 0), 360.0, BAND, false, C_PLAINS)
	_seam("SeamMeadowDesert", Vector3(180, 0.02, 0), 360.0, BAND, false, C_MEADOW)
	_seam("SeamOceanMarsh", Vector3(180, 0.02, 350), 340.0, BAND, false, C_MARSH)
	_seam("SeamMarshPlains", Vector3(-180, 0.02, 350), 340.0, BAND, false, C_PLAINS)

	# Horizontal borders, fading along z. The colour is the region on the -Z side.
	_seam("SeamArcticPlains", Vector3(-350, 0.02, -180), 340.0, BAND, true, C_ARCTIC)
	_seam("SeamArcticMeadow", Vector3(0, 0.02, -180), 360.0, BAND, true, C_ARCTIC)
	_seam("SeamForestDesert", Vector3(350, 0.02, -180), 340.0, BAND, true, C_FOREST)
	_seam("SeamDesertOcean", Vector3(350, 0.02, 180), 340.0, BAND, true, C_DESERT)
	_seam("SeamMeadowMarsh", Vector3(0, 0.02, 180), 360.0, BAND, true, C_MEADOW)


## One transition band. `length` runs along the border, `band` across it, and
## `along_x` says whether the border itself runs east-west (fading along z).
func _seam(node_name: String, at: Vector3, length: float, band: float, along_x: bool, color: Color) -> void:
	var gradient := Gradient.new()
	# Fade from the source side of the border to nothing thirteen metres into the
	# neighbouring region, so the two textured floors meet under a blend instead
	# of at a hard line.
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.92),
		Color(color.r, color.g, color.b, 0.56),
		Color(color.r, color.g, color.b, 0.0),
	])

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 8
	if along_x:
		# The border runs east-west, so the band fades along z (UV v).
		texture.fill_from = Vector2(0.5, 0.0)
		texture.fill_to = Vector2(0.5, 1.0)
	else:
		# The border runs north-south, so the band fades along x (UV u).
		texture.fill_from = Vector2(0.0, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var span := Vector2(length, band) if along_x else Vector2(band, length)
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = _seam_mesh(span)
	instance.material_override = mat
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## A flat quad with a known UV layout: (0, 0) at -X / -Z and (1, 1) at +X / +Z.
## Building the four vertices by hand avoids depending on how a built-in plane
## mesh happens to lay out its UVs, which the gradient direction depends on.
func _seam_mesh(span: Vector2) -> Mesh:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-span.x * 0.5, 0.0, -span.y * 0.5),
		Vector3(span.x * 0.5, 0.0, -span.y * 0.5),
		Vector3(span.x * 0.5, 0.0, span.y * 0.5),
		Vector3(-span.x * 0.5, 0.0, span.y * 0.5),
	])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _band_patches(meadow: StandardMaterial3D) -> void:
	for i in 26:
		var side := _rng.randi_range(0, 3)
		var along := _rng.randf_range(-WORLD_HALF, WORLD_HALF)
		var out := _rng.randf_range(TOWN_HALF + 4.0, 174.0)
		var at := Vector3.ZERO
		match side:
			0:
				at = Vector3(along, 0.008, -out)
			1:
				at = Vector3(along, 0.008, out)
			2:
				at = Vector3(-out, 0.008, along)
			_:
				at = Vector3(out, 0.008, along)
		_flat("MeadowPatch%d" % i, at,
			Vector3(_rng.randf_range(14.0, 40.0), 0.02, _rng.randf_range(14.0, 40.0)), meadow)


func _region_patches(rect: Rect2, washes: Array[StandardMaterial3D]) -> void:
	for i in 10:
		var size := Vector2(_rng.randf_range(16.0, 52.0), _rng.randf_range(16.0, 52.0))
		var at := Vector2(
			_rng.randf_range(rect.position.x + size.x * 0.5, rect.end.x - size.x * 0.5),
			_rng.randf_range(rect.position.y + size.y * 0.5, rect.end.y - size.y * 0.5)
		)
		var mat := washes[_rng.randi_range(0, washes.size() - 1)]
		_flat("TonePatch", Vector3(at.x, 0.016, at.y), Vector3(size.x, 0.02, size.y), mat)


# --- roads, rivers, lakes --------------------------------------------------


func _roads_and_rivers() -> void:
	# The old north road now runs on into the bog country to Ashfall.
	_road("NorthRoad", [
		Vector3(10, 0, -96), Vector3(14, 0, -140), Vector3(12, 0, -190),
		Vector3(4, 0, -235), Vector3(-6, 0, -265), Vector3(-12, 0, -286),
	], 3.2)
	# The east road climbs into the rocky hills to Thornridge.
	_road("EastRoad", [
		Vector3(98, 0, 13), Vector3(140, 0, 18), Vector3(186, 0, 24),
		Vector3(232, 0, 32), Vector3(272, 0, 40), Vector3(298, 0, 44),
	], 3.2)
	# A marsh track off the south road, into the bog.
	_road("MarshTrack", [
		Vector3(42, 0, 45), Vector3(50, 0, 90), Vector3(54, 0, 140),
		Vector3(50, 0, 195), Vector3(40, 0, 240),
	], 2.4)

	# The town's two rivers continue to the edges of the world.
	_river("SouthRiverWest", [
		Vector3(-106, 0, 24), Vector3(-146, 0, 22), Vector3(-186, 0, 18),
		Vector3(-226, 0, 12), Vector3(-262, 0, -14), Vector3(-290, 0, -60),
		Vector3(-306, 0, -120), Vector3(-316, 0, -190), Vector3(-324, 0, -300),
		Vector3(-330, 0, -430), Vector3(-332, 0, -520),
	], 3.8)
	_river("SouthRiverEast", [
		Vector3(106, 0, 50), Vector3(150, 0, 62), Vector3(200, 0, 90),
		Vector3(250, 0, 130), Vector3(300, 0, 170), Vector3(360, 0, 210),
		Vector3(420, 0, 250), Vector3(480, 0, 300), Vector3(520, 0, 330),
	], 3.8)
	# A river through the plains that feeds the west lake.
	_river("WestRiver", [
		Vector3(-330, 0, 250), Vector3(-328, 0, 190), Vector3(-320, 0, 120),
		Vector3(-300, 0, 70), Vector3(-270, 0, 36), Vector3(-230, 0, 14),
		Vector3(-186, 0, 18),
	], 3.2)
	# North through the forest and the arctic shelf, past Ashfall's east side.
	_river("NorthRiver", [
		Vector3(106, 0, -10), Vector3(120, 0, -70), Vector3(118, 0, -140),
		Vector3(100, 0, -220), Vector3(80, 0, -300), Vector3(60, 0, -380),
		Vector3(40, 0, -460), Vector3(35, 0, -520),
	], 3.6)

	# Keep the settlement greens clear of trees from the start: `_forest()` runs
	# before `_villages()`, so the circles have to be registered here. The flag
	# and bridge get their own small circles so no pine grows through them.
	for definition in VILLAGES:
		var centre: Vector2 = definition["centre"]
		_clear.append(Vector3(centre.x, 40.0, centre.y))
		var flag: Vector2 = centre + Vector2(definition["flag_at"])
		_clear.append(Vector3(flag.x, 10.0, flag.y))
	# The Thornridge gully and its bridge sit west of the village.
	_clear.append(Vector3(299, 12.0, 43))


## Dirt lanes through the town: house to house, house to market, and market out
## to the two roads that leave the Hollow. The authored streets stay; these are
## the trodden short cuts between them, cut from the atlas tileset. Widths stay
## narrow so a lane reads as a path and never as a second road.
func _paths() -> void:
	var hub := Vector2(17.0, -9.0)

	# Market to the front doors of the buildings around it.
	_path("PathToBakery", [hub, Vector2(8, -2), Vector2(-10, 3), Vector2(-22, 9)], 2.0)
	_path("PathToRowans", [hub, Vector2(18, -1), Vector2(23, 4)], 1.8)
	_path("PathToChapel", [hub, Vector2(9, -5), Vector2(1, 1), Vector2(-5, 9)], 1.8)
	_path("PathToKeepers", [hub, Vector2(26, -2), Vector2(33, -1)], 1.8, TEX_PATH_COBBLE)

	# Out of town: the square to the north and east roads.
	_path(
		"PathNorthGate",
		[hub, Vector2(16, -22), Vector2(14, -48), Vector2(12, -78), Vector2(10, -96)],
		2.6
	)
	_path(
		"PathEastGate",
		[hub, Vector2(30, 2), Vector2(52, 6), Vector2(76, 9), Vector2(98, 13)],
		2.6
	)

	# The square itself: one worn ring where the lanes meet.
	_path(
		"PathMarketRing",
		[
			hub + Vector2(-9, 0), hub + Vector2(-6, 6), hub + Vector2(4, 8),
			hub + Vector2(10, 2), hub + Vector2(8, -7), hub + Vector2(0, -10),
			hub + Vector2(-9, 0),
		],
		2.2
	)

	# South past the bell tower to the odd houses; west behind the square to the
	# row cottages.
	_path("PathSouthLane", [hub, Vector2(17, 8), Vector2(15, 24), Vector2(13, 42)], 2.0)
	_path("PathRowLane", [Vector2(-6, -8), Vector2(-16, -18), Vector2(-30, -23)], 1.8)
	_path("PathWestRow", [Vector2(-30, -23), Vector2(-40, -25)], 1.6)

	# --- house-to-house lanes ------------------------------------------------
	# These are additive: the authored door spurs in `town.tscn` still run from
	# every front door to the nearest street. The lanes below stitch those spurs
	# into a walkable web, the way the storybook map reads: a row of cottages
	# joined front-to-back, an orchard path behind the square, a bee yard, and a
	# track out past the odd houses and the old ruins.

	# North row: the two cottages behind the bakery rejoin the square.
	_path(
		"LaneNorthRow",
		[Vector2(-26, -6), Vector2(-14, -8), Vector2(-2, -9), Vector2(8, -10), hub],
		1.7
	)

	# East row: Rowan's house, the east cottages, and down to the bell tower.
	_path(
		"LaneEastRow",
		[Vector2(23, 4), Vector2(38.5, 14), Vector2(29, 20.5), Vector2(16.5, 21.5), Vector2(13, 24)],
		1.7
	)
	_path("LaneBellRow", [Vector2(6.9, 12.6), Vector2(11, 17), Vector2(13, 24)], 1.5)

	# Bee district: keeper's office, thread cottages, honey store, hive tower.
	_path(
		"LaneBeeRow",
		[Vector2(36, -22), Vector2(46.5, -28), Vector2(54.5, -31.5), Vector2(61, -38), Vector2(49.5, -41.5)],
		1.6
	)
	_path("LaneHoneyRow", [Vector2(34, -34), Vector2(40, -31), Vector2(46.5, -28)], 1.5)

	# Row cottages: link the four semis behind the west row.
	_path(
		"LaneRowCottages",
		[
			Vector2(-40, -25), Vector2(-52, -27.5), Vector2(-31.5, -27.5),
			Vector2(-23.5, -27.5), Vector2(-15.5, -27.5), Vector2(-6, -24),
		],
		1.5
	)

	# Old quarter: seamstress, old cottages, and the loom tower.
	_path(
		"LaneOldQuarter",
		[
			Vector2(-30, -23), Vector2(-27, -38), Vector2(-34, -44),
			Vector2(-44, -49), Vector2(-30, -52), Vector2(-15, -57),
		],
		1.6
	)

	# Odd houses, then a track out of the Hollow to the south.
	_path("LaneOddHouses", [Vector2(13, 42), Vector2(8, 49), Vector2(16.5, 54)], 1.6)
	_path("LaneSouthOut", [Vector2(16.5, 54), Vector2(20, 70), Vector2(24, 90)], 1.8)

	# Garden cottage and the gone houses on the south-west edge.
	_path(
		"LaneGardenRow",
		[
			Vector2(13, 42), Vector2(-2, 38), Vector2(-19, 29),
			Vector2(-31, 37), Vector2(-39, 44.5), Vector2(-43.5, 51), Vector2(-50, 43.5),
		],
		1.5
	)

	# Ruins track: north gate to the fallen houses.
	_path(
		"LaneRuins",
		[Vector2(14, -48), Vector2(7, -60), Vector2(0, -70), Vector2(11, -75), Vector2(23, -77)],
		1.5
	)

	# East houses: ford, keeper's office, forest edge, and the east cottage.
	_path(
		"LaneEastHouses",
		[Vector2(33, -1), Vector2(47, -11), Vector2(58, -4), Vector2(70, -16)],
		1.6
	)
	_path("LaneEastCottage", [Vector2(52, 6), Vector2(60, 12), Vector2(68, 18)], 1.5)

	# West gate: out past the west cottages to the boundary.
	_path(
		"LaneWestHouses",
		[Vector2(-22, 9), Vector2(-35, 3), Vector2(-52, 2), Vector2(-58, 20), Vector2(-68, 24)],
		1.6
	)


func _lore_festivals() -> void:
	var sites: Array[Dictionary] = [
		{
			"id": &"teeth_day",
			"at": Vector2(0.2, -5.2),
			"route": [Vector2(0.2, -5.2), Vector2(0.0, -7.0), Vector2(-2.0, -9.0)],
		},
		{
			"id": &"hive_humming",
			"at": Vector2(74.0, -46.5),
			"route": [Vector2(74.0, -46.5), Vector2(71.5, -44.1)],
		},
		{
			"id": &"looming_night",
			"at": Vector2(-16.2, -51.8),
			"route": [Vector2(-16.2, -51.8), Vector2(-15.5, -54.5), Vector2(-15.0, -57.0)],
		},
	]
	for spec in sites:
		var id := StringName(spec["id"])
		var at: Vector2 = spec["at"]
		var site := LORE_FESTIVAL_SCRIPT.new() as LoreFestivalSite
		site.name = "LoreFestival_%s" % String(id)
		site.festival_id = id
		site.position = Vector3(at.x, 0.0, at.y)
		add_child(site)
		_clear.append(Vector3(at.x, 3.0, at.y))
		_path("PathTo_%s" % String(id), spec["route"], 1.1)


## One dirt or cobble strip. Registered as a road so no tree grows through it.
func _path(
	node_name: String, points: Array, width: float, texture: Texture2D = TEX_PATH_DIRT
) -> void:
	var packed := PackedVector3Array()
	for point in points:
		var safe := _safe_path_point(Vector2(point.x, point.y))
		packed.append(Vector3(safe.x, 0.0, safe.y))
	_ribbon(node_name, packed, width, Color(0.6, 0.52, 0.4, 1), 0.046, false, texture, Vector3(1.2, 1.2, 1.2))
	_roads.append({"points": packed, "radius": width * 0.5 + 1.2})


## A lane point that falls inside a house is moved to that house's front
## doorstep. Several authored rows used building centres as waypoints; pushing
## them out keeps the dirt visible and stops a lane running through a wall.
func _safe_path_point(point: Vector2) -> Vector2:
	var buildings := get_parent().get_node_or_null("Buildings")
	if buildings == null:
		return point
	for child in buildings.get_children():
		var building := child as TownBuilding
		if building == null:
			continue
		var local := building.to_local(Vector3(point.x, 0.0, point.y))
		var half := building.footprint * 0.5
		if absf(local.x) > half.x + 0.9 or absf(local.z) > half.y + 0.9:
			continue
		local.z = -half.y - 1.2
		local.x = clampf(local.x, -half.x + 0.7, half.x - 0.7)
		var world := building.to_global(Vector3(local.x, 0.0, local.z))
		return Vector2(world.x, world.z)
	return point


## Every town building gets a short spur from its front door to the nearest
## lane, so the lanes really are a house-to-house network that meets the
## square. The spur leaves the door face first, then joins the lane at its
## closest point; it never runs through the building it belongs to.
func _house_spurs() -> void:
	var buildings := get_parent().get_node_or_null("Buildings")
	if buildings == null:
		return
	var segments: Array = []
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		for i in range(points.size() - 1):
			segments.append([
				Vector2(points[i].x, points[i].z),
				Vector2(points[i + 1].x, points[i + 1].z),
			])
	if segments.is_empty():
		return
	for child in buildings.get_children():
		var building := child as TownBuilding
		if building == null or building.ruined or building.style == TownBuilding.Style.RUIN:
			continue
		var door := building.to_global(
			Vector3(building.door_offset, 0.0, -building.footprint.y * 0.5 - 1.0)
		)
		var door_flat := Vector2(door.x, door.z)
		var nearest := door_flat
		var best := INF
		for segment in segments:
			var point: Vector2 = Geometry2D.get_closest_point_to_segment(
				door_flat, segment[0], segment[1]
			)
			var distance := door_flat.distance_to(point)
			if distance < best:
				best = distance
				nearest = point
		if best < 2.2:
			continue
		var forward := -building.global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() < 0.01:
			forward = Vector3.FORWARD
		forward = forward.normalized()
		var outward := door_flat + Vector2(forward.x, forward.z) * 2.0
		_path("Spur_%s" % building.name, [door_flat, outward, nearest], 1.2)


func _road(node_name: String, points: Array, width: float) -> void:
	var packed := PackedVector3Array()
	for point in points:
		packed.append(point)
	_ribbon(node_name, packed, width, Color(0.51, 0.43, 0.3, 1), 0.034, false, TEX_DIRT, Vector3(0.9, 0.9, 0.9))
	_roads.append({"points": packed, "radius": width * 0.5 + 2.6})


func _river(node_name: String, points: Array, width: float) -> void:
	var packed := PackedVector3Array()
	for point in points:
		packed.append(point)
	# Muddy bank first, then the translucent sheet on top.
	_ribbon("%sBank" % node_name, packed, width * 1.65, Color(0.42, 0.36, 0.26, 1), 0.024, false, TEX_DIRT)
	_ribbon(node_name, packed, width, Color(0.19, 0.37, 0.44, 0.72), 0.056, true, TEX_WATER)
	_roads.append({"points": packed, "radius": width * 0.9 + 2.0})
	_river_wade(node_name, packed, width)


## One `RiverWade` area per river, built from a box per polyline segment. Wading
## is a feel mechanic, not a wall: the water slows the player but never traps
## them. See `features/world/river_wade.gd`.
func _river_wade(node_name: String, points: PackedVector3Array, width: float) -> void:
	if points.size() < 2:
		return
	var area: Area3D = RIVER_WADE_SCRIPT.new()
	area.name = "%sWade" % node_name
	add_child(area)
	for i in points.size() - 1:
		var from := points[i]
		var to := points[i + 1]
		var span := from.distance_to(to)
		if span < 0.4:
			continue
		var mid := (from + to) * 0.5
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		# Slightly narrower than the painted water so the bank stays dry.
		box.size = Vector3(width * 1.1, 3.0, span + width * 0.6)
		shape.shape = box
		shape.position = Vector3(mid.x, 1.5, mid.z)
		shape.rotation.y = atan2(to.x - from.x, to.z - from.z)
		area.add_child(shape)

	# One quiet positional loop at the middle of the river, owned by the area.
	var centre := Vector3.ZERO
	for point in points:
		centre += point
	centre /= float(points.size())
	area.add_child(AmbientAudio.make_river_loop(Vector3(centre.x, 1.2, centre.z)))


func _ribbon(
	node_name: String,
	points: PackedVector3Array,
	width: float,
	color: Color,
	surface: float,
	transparent: bool,
	texture: Texture2D,
	uv_scale: Vector3 = Vector3(0.5, 0.5, 0.5)
) -> void:
	var ribbon: Node3D = RIBBON_SCRIPT.new()
	ribbon.name = node_name
	ribbon.set("points", points)
	ribbon.set("width", width)
	ribbon.set("color", color)
	ribbon.set("surface_height", surface)
	ribbon.set("transparent", transparent)
	# The old light-blue cross-bars read as paint on the water. The shader's own
	# foam and moving highlights replace them, so the bars are switched off.
	ribbon.set("ripples", false)
	ribbon.set("albedo_texture", texture)
	ribbon.set("uv_scale", uv_scale)
	ribbon.set("seed_value", abs(hash(node_name)) % 50000 + 3)
	add_child(ribbon)


func _lakes() -> void:
	# The west lake, a bog pool in Ashfall's marsh, and the marsh pool.
	_lake("WestLake", Vector3(-330, 0, 335), 78.0)
	_lake("AshfallBog", Vector3(-34, 0, -338), 30.0,
		Color(0.21, 0.27, 0.24, 0.82), Color(0.34, 0.35, 0.29, 1))
	_lake("BogPool", Vector3(30, 0, 350), 34.0)
	_clear.append(Vector3(-330, 86.0, 335))
	_clear.append(Vector3(-34, 38.0, -338))
	_clear.append(Vector3(30, 42.0, 350))

	# The ocean: a shallow sheet over the south-east shelf, so the player wades
	# in instead of needing a swimming system.
	var ocean := _water(Color(0.14, 0.33, 0.44, 0.78))
	_flat("Ocean", Vector3(350, 0.07, 350), Vector3(320, 0.04, 320), ocean)
	_flat("OceanShore", Vector3(350, 0.03, 350), Vector3(336, 0.03, 336), _tiled(Color(0.72, 0.65, 0.46, 1), TEX_DIRT, 0.4))


func _lake(
	node_name: String,
	at: Vector3,
	radius: float,
	water_color: Color = Color(0.17, 0.36, 0.45, 0.74),
	shore_color: Color = Color(0.6, 0.55, 0.4, 1)
) -> void:
	var shore := _tiled(shore_color, TEX_DIRT, 0.4)
	TownParts.cylinder(self, "%sShore" % node_name, Vector3(at.x, 0.012, at.z), radius + 7.0, radius + 7.0, 0.03, shore, Vector3.ZERO, 40)
	TownParts.cylinder(self, node_name, Vector3(at.x, 0.05, at.z), radius, radius, 0.05, _water(water_color), Vector3.ZERO, 40)


# --- forest ----------------------------------------------------------------


func _forest() -> void:
	_sample_belt()
	# The new clearings and their paths are added after the seeded forest sample,
	# then only trees in those site circles and along their new tracks are
	# removed. This keeps the existing tree layout elsewhere stable.
	var first_lore_road := _roads.size()
	_outlying_lore_locations()
	_activities()
	_tree_entries = _trim_lore_site_tree_scatter(_tree_entries, first_lore_road)
	_pine_entries = _trim_lore_site_tree_scatter(_pine_entries, first_lore_road)
	_dead_entries = _trim_lore_site_tree_scatter(_dead_entries, first_lore_road)
	_batch_billboards()
	_batch_pines()
	_batch_dead_trees()
	_road_trees()
	_start_forest_walls()


## Lavender Field and the farm estate are additive landmarks on the existing
## continuous town map. Cider Mill is a working-looking outbuilding on the
## farm's west track, rather than a separate remote parcel.
func _outlying_lore_locations() -> void:
	_clear.append(Vector3(FARMSTEAD.x, 38.0, FARMSTEAD.y))
	_clear.append(Vector3(CIDER_MILL.x, 28.0, CIDER_MILL.y))
	_clear.append(Vector3(LAVENDER_FIELD.x, 31.0, LAVENDER_FIELD.y))

	# The south lane reaches the farm yard, then the old road runs west past the
	# autumn mill and on toward Stonebridge. A separate, older track leaves the
	# west cottages for the lavender field at the Hollow's boundary.
	_path("TrackToFarmAndMill", [
		Vector2(24, 90), Vector2(40, 102), Vector2(60, 115), Vector2(82, 124),
		Vector2(98, 124), Vector2(75, 137), Vector2(48, 148), Vector2(15, 150),
		Vector2(-18, 141), Vector2(-53, 123), Vector2(-82, 99), Vector2(-101, 81),
		Vector2(-112, 73), Vector2(-140, 62), Vector2(-172, 55),
		Vector2(-210, 70), Vector2(-240, 86), Vector2(CIDER_MILL.x, CIDER_MILL.y),
		Vector2(-330, 112), Vector2(-420, 128),
	], 2.0)
	_path("FarmhouseYardDriveway", [
		Vector2(98, 124), Vector2(104, 121), Vector2(110, 120),
	], 1.5)
	_path("TrackToLavenderField", [
		Vector2(-68, 24), Vector2(-120, 42), Vector2(-180, 62),
		Vector2(-250, 72), Vector2(-320, 60), Vector2(-380, 48),
		Vector2(LAVENDER_FIELD.x, LAVENDER_FIELD.y),
	], 1.8)

	_autumn_ground()
	_farm_cider_mill()
	_autumn_dressing()
	_lavender_field()
	_boundary_office_gate()
	_kansas_doorway_gate()


## Two new returnable activities: fishing along the river and the Ledger's
## impossible-entry investigation. Both are world content, built from code.
func _activities() -> void:
	var names := ["The North Bend", "The Mill Pool", "The Reeds", "The Old Bridge"]
	for i in FISH_POINTS.size():
		var at := FISH_POINTS[i]
		var spot := FISHING_SPOT_SCRIPT.new()
		spot.name = "FishingSpot%d" % i
		spot.position = Vector3(at.x, 0.06, at.y)
		spot.set("spot_id", StringName("river.%d" % i))
		spot.set("title", names[i])
		add_child(spot)
		_clear.append(Vector3(at.x, 2.0, at.y))

	var hives := BEEKEEPING_SCRIPT.new()
	hives.name = "BeekeepingStation"
	hives.position = Vector3(APIARY.x + 4.0, 0.0, APIARY.y)
	add_child(hives)
	_clear.append(Vector3(APIARY.x + 4.0, 2.0, APIARY.y))

	var trail := TRACKING_SCRIPT.new()
	trail.name = "TrackingTrail"
	trail.position = Vector3(-76.0, 0.05, 28.0)
	add_child(trail)
	_clear.append(Vector3(-76.0, 2.0, 28.0))

	var apothecary := APOTHECARY_SCRIPT.new()
	apothecary.name = "ApothecaryStation"
	apothecary.position = Vector3(-18.0, 0.0, -20.0)
	add_child(apothecary)
	_clear.append(Vector3(-18.0, 2.0, -20.0))

	var moths := MOTH_SCRIPT.new()
	moths.name = "MothWatch"
	moths.position = Vector3(-12.0, 0.0, 22.0)
	add_child(moths)
	_clear.append(Vector3(-12.0, 2.0, 22.0))

	var festival := FESTIVAL_BOARD_SCRIPT.new()
	festival.name = "VillageFestivalBoard"
	festival.position = Vector3(12.0, 0.0, 8.0)
	add_child(festival)
	_clear.append(Vector3(12.0, 2.0, 8.0))

	var machine := CLOCKWORK_SCRIPT.new()
	machine.name = "LowerWorksClockwork"
	machine.position = Vector3(-32.0, 0.0, 22.0)
	add_child(machine)
	_clear.append(Vector3(-32.0, 2.0, 22.0))

	var bells := MUSIC_SCRIPT.new()
	bells.name = "ChapelBells"
	bells.position = Vector3(-12.0, 0.0, -18.0)
	add_child(bells)
	_clear.append(Vector3(-12.0, 2.0, -18.0))

	var board := INVESTIGATION_BOARD_SCRIPT.new()
	board.name = "LedgerInvestigationBoard"
	board.position = Vector3(-22.0, 0.8, 14.0)
	add_child(board)
	_clear.append(Vector3(-22.0, 2.0, 14.0))

	# A lit kiosk around the Impossible Entry board: two posts, a roof and a
	# warm lamp, open on the square side so the way in and out is obvious even
	# at night. Without this the board stood alone in the dark.
	var board_timber := TownParts.material(Color(0.36, 0.24, 0.15, 1), 0.9)
	var board_roof := TownParts.material(Color(0.27, 0.22, 0.17, 1), 0.95)
	for side_value in [-1.0, 1.0]:
		var side: float = float(side_value)
		TownParts.box(self, "LedgerBoardPost",
			Vector3(-22.0 + side * 1.5, 1.1, 15.1), Vector3(0.16, 2.2, 0.16), board_timber)
		TownParts.collision(self, Vector3(0.18, 2.2, 0.18),
			Vector3(-22.0 + side * 1.5, 1.1, 15.1))
	TownParts.box(self, "LedgerBoardRoof",
		Vector3(-22.0, 2.3, 14.5), Vector3(3.6, 0.16, 2.2), board_roof)
	var board_lamp := OmniLight3D.new()
	board_lamp.name = "LedgerBoardLamp"
	board_lamp.position = Vector3(-22.0, 1.9, 14.4)
	board_lamp.light_color = Color(1.0, 0.78, 0.5)
	board_lamp.light_energy = 1.6
	board_lamp.omni_range = 9.0
	board_lamp.shadow_enabled = false
	add_child(board_lamp)

	var timber := TownParts.material(Color(0.34, 0.22, 0.13, 1))
	var pale_wood := TownParts.material(Color(0.57, 0.42, 0.25, 1))
	_lore_site_sign(
		"LedgerBoardSign", "THE IMPOSSIBLE ENTRY", Vector2(-22.0, 15.6), timber, pale_wood
	)

	_lore_note(
		"LedgerEntryClue", Vector3(-24.0, 0.06, 12.0),
		"A debt without a morning", "The Ledger",
		PackedStringArray([
			"The entry records a debt of three silk skeins at dawn. Nobody in the house worked that morning; the ovens were cold and the loom was covered.",
		]),
		&"mystery.ledger.entry"
	)
	_lore_note(
		"LedgerSignatureClue", Vector3(-20.0, 0.06, 12.0),
		"The pressed signature", "The Ledger",
		PackedStringArray([
			"The signature is too deep for a pen. It was pressed into the paper with something heavy, as if the name had to stay.",
		]),
		&"mystery.ledger.signature"
	)
	_lore_note(
		"LedgerWitnessClue", Vector3(-26.0, 0.06, 16.0),
		"The witness remembers", "A neighbour",
		PackedStringArray([
			"Silas says the promise was made by someone else. He will not say who, but he insists the name in the Ledger is wrong.",
		]),
		&"mystery.ledger.witness"
	)
	_lore_note(
		"LedgerDateClue", Vector3(-18.0, 0.06, 16.0),
		"A borrowed date", "The Ledger",
		PackedStringArray([
			"The date is copied from the entry above it, down to the same smear of honey. Whoever wrote this could not bear to leave a blank.",
		]),
		&"mystery.ledger.date"
	)


## The mill's own season: a warm floor laid over the western plains, kept to a
## pocket so the rest of the realm's named biomes stay where the lore puts them.
func _autumn_ground() -> void:
	var floor_mat := _tiled(Color(0.62, 0.45, 0.27, 1), TEX_DIRT, 0.34)
	_floor(
		"CiderMillAutumnGround",
		Rect2(
			CIDER_MILL.x - AUTUMN_RADIUS, CIDER_MILL.y - AUTUMN_RADIUS,
			AUTUMN_RADIUS * 2.0, AUTUMN_RADIUS * 2.0
		),
		0.018, floor_mat
	)
	_lore_site_sign(
		"AutumnSign", "AUTUMN NEVER ENDS",
		CIDER_MILL + Vector2(-12.0, -12.0),
		TownParts.material(Color(0.42, 0.26, 0.14, 1)),
		TownParts.material(Color(0.74, 0.56, 0.32, 1))
	)


## Fallen leaves, pumpkins and a leaf heap around the mill. One generated leaf
## texture is reused for the whole drift, so the litter is a single draw call.
func _autumn_dressing() -> void:
	var leaves := _leaf_texture()
	if leaves != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 99173
		for i in 140:
			var angle := rng.randf() * TAU
			var distance := sqrt(rng.randf()) * AUTUMN_RADIUS
			var at := CIDER_MILL + Vector2(cos(angle), sin(angle)) * distance
			if at.distance_to(CIDER_MILL) < 14.0:
				continue
			_flower_billboard(leaves, at, rng.randf_range(0.28, 0.7))

	var pumpkin := TownParts.material(Color(0.86, 0.42, 0.12, 1))
	for i in 5:
		var at := CIDER_MILL + Vector2(-7.0 + float(i) * 1.6, 7.2)
		TownParts.sphere(self, "AutumnPumpkin", Vector3(at.x, 0.3, at.y), 0.42, 0.34, pumpkin)
	for i in 3:
		var heap := TownParts.material(AUTUMN_TINTS[i])
		var at := CIDER_MILL + Vector2(7.0 + float(i) * 1.2, -6.0)
		TownParts.sphere(self, "AutumnLeafHeap", Vector3(at.x, 0.14, at.y), 1.3, 0.25, heap)


## A small cluster of painted fallen leaves, drawn once and reused.
func _leaf_texture() -> Texture2D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42711
	for i in 12:
		var cx := rng.randi_range(8, 55)
		var cy := rng.randi_range(8, 55)
		var tint := AUTUMN_TINTS[i % AUTUMN_TINTS.size()]
		for y in range(cy - 5, cy + 6):
			for x in range(cx - 3, cx + 4):
				if x < 0 or y < 0 or x >= 64 or y >= 64:
					continue
				var nx := float(x - cx) / 3.0
				var ny := float(y - cy) / 5.0
				if nx * nx + ny * ny > 1.0:
					continue
				var shade := lerpf(0.65, 1.0, 1.0 - absf(ny) * 0.5)
				image.set_pixel(x, y, Color(
					tint.r * shade, tint.g * shade, tint.b * shade, 1.0
				))
	return ImageTexture.create_from_image(image)


func _trim_lore_site_tree_scatter(
	entries: Array[Dictionary], first_lore_road: int
) -> Array[Dictionary]:
	var retained: Array[Dictionary] = []
	for entry in entries:
		var point := Vector2(float(entry["x"]), float(entry["z"]))
		var inside_site := (
			point.distance_to(FARMSTEAD) < 38.0
			or point.distance_to(CIDER_MILL) < 28.0
			or point.distance_to(LAVENDER_FIELD) < 31.0
		)
		if not inside_site:
			for road_index in range(first_lore_road, _roads.size()):
				var road: Dictionary = _roads[road_index]
				var points: PackedVector3Array = road["points"]
				for segment in points.size() - 1:
					var from := Vector2(points[segment].x, points[segment].z)
					var to := Vector2(points[segment + 1].x, points[segment + 1].z)
					var direction := to - from
					var along := 0.0
					if direction.length_squared() > 0.0001:
						along = clampf((point - from).dot(direction) / direction.length_squared(), 0.0, 1.0)
					var nearest := from + direction * along
					if point.distance_to(nearest) <= float(road["radius"]) + 1.2:
						inside_site = true
						break
				if inside_site:
					break
		if not inside_site:
			retained.append(entry)
	return retained


func _farm_cider_mill() -> void:
	var timber := TownParts.material(Color(0.34, 0.22, 0.13, 1))
	var pale_wood := TownParts.material(Color(0.57, 0.42, 0.25, 1))
	var plaster := TownParts.material(Color(0.72, 0.62, 0.43, 1))
	var barn_red := TownParts.material(Color(0.48, 0.24, 0.17, 1))
	var roof := TownParts.material(Color(0.27, 0.23, 0.17, 1))
	var dark := TownParts.material(Color(0.12, 0.10, 0.08, 1))
	var leaf := TownParts.material(Color(0.28, 0.42, 0.22, 1))
	var apple := TownParts.material(Color(0.67, 0.18, 0.12, 1))
	var crop := TownParts.material(Color(0.48, 0.57, 0.27, 1))
	var grain := TownParts.material(Color(0.78, 0.66, 0.36, 1))
	var stone := TownParts.material(Color(0.45, 0.42, 0.35, 1))

	# A low fenced yard encloses the farmhouse and barn, with openings to the
	# farmhouse drive and barn doors. The mill lies farther west on this route.
	var yard_half := Vector2(16.0, 13.0)
	var nw := FARMSTEAD + Vector2(-yard_half.x, -yard_half.y)
	var ne := FARMSTEAD + Vector2(yard_half.x, -yard_half.y)
	var se := FARMSTEAD + Vector2(yard_half.x, yard_half.y)
	var sw := FARMSTEAD + Vector2(-yard_half.x, yard_half.y)
	_apiary_rail(self, nw, ne, timber, pale_wood)
	_apiary_rail(self, ne, se, timber, pale_wood)
	_apiary_rail(self, se, FARMSTEAD + Vector2(12.0, yard_half.y), timber, pale_wood)
	_apiary_rail(self, FARMSTEAD + Vector2(8.0, yard_half.y), sw, timber, pale_wood)
	_apiary_rail(self, nw, FARMSTEAD + Vector2(-yard_half.x, -5.0), timber, pale_wood)
	_apiary_rail(self, FARMSTEAD + Vector2(-yard_half.x, 5.0), sw, timber, pale_wood)

	# Farmhouse: warm plaster walls, dark timber corners, a pitched roof, and an
	# actual doorway gap that leads to the cottage interior scene.
	var house := FARMSTEAD + Vector2(-2.0, -3.0)
	var house_front := house.y + 3.5
	TownParts.box(self, "FarmhouseBackWall", Vector3(house.x, 1.45, house.y - 3.4), Vector3(8.0, 2.9, 0.2), plaster)
	TownParts.collision(self, Vector3(8.2, 3.0, 0.25), Vector3(house.x, 1.5, house.y - 3.4))
	for side in [-1.0, 1.0]:
		TownParts.box(self, "FarmhouseSideWall", Vector3(house.x + side * 3.9, 1.45, house.y), Vector3(0.2, 2.9, 6.8), plaster)
		TownParts.collision(self, Vector3(0.25, 3.0, 6.8), Vector3(house.x + side * 3.9, 1.5, house.y))
		TownParts.box(self, "FarmhouseFrontWall", Vector3(house.x + side * 2.45, 1.45, house_front), Vector3(3.1, 2.9, 0.2), plaster)
		TownParts.collision(self, Vector3(3.1, 3.0, 0.25), Vector3(house.x + side * 2.45, 1.5, house_front))
	TownParts.box(self, "FarmhouseDoorLintel", Vector3(house.x, 2.55, house_front), Vector3(1.8, 0.8, 0.2), plaster)
	TownParts.collision(self, Vector3(1.8, 0.8, 0.25), Vector3(house.x, 2.55, house_front))
	var roof_left := TownParts.box(self, "FarmhouseRoofLeft", Vector3(house.x - 1.9, 3.2, house.y), Vector3(4.8, 0.28, 7.6), roof)
	roof_left.rotation.z = 0.38
	var roof_right := TownParts.box(self, "FarmhouseRoofRight", Vector3(house.x + 1.9, 3.2, house.y), Vector3(4.8, 0.28, 7.6), roof)
	roof_right.rotation.z = -0.38
	# A finished farmhouse doorway in the same opening: a dark recess set back
	# into the wall, planked wooden boards on the door, a jamb-and-head frame
	# that stands proud of the plaster, and a small iron handle. The panel has
	# no collider, so the gate at the mouth still carries the player inside.
	var door_face := house_front + 0.14
	TownParts.box(
		self, "FarmhouseDoorRecess", Vector3(house.x, 1.02, house_front - 0.16),
		Vector3(1.72, 2.05, 0.12), dark
	)
	for side in [-1.0, 1.0]:
		TownParts.box(
			self, "FarmhouseDoorJamb_%d" % int(side),
			Vector3(house.x + side * 0.94, 1.08, door_face),
			Vector3(0.2, 2.2, 0.34), timber
		)
		TownParts.box(
			self, "FarmhouseDoorJambTrim_%d" % int(side),
			Vector3(house.x + side * 0.8, 1.05, door_face + 0.18),
			Vector3(0.06, 2.06, 0.08), pale_wood
		)
	TownParts.box(
		self, "FarmhouseDoorHead", Vector3(house.x, 2.18, door_face),
		Vector3(2.1, 0.22, 0.34), timber
	)
	TownParts.box(
		self, "FarmhouseDoorThreshold", Vector3(house.x, 0.06, door_face + 0.12),
		Vector3(1.9, 0.12, 0.5), pale_wood
	)
	TownParts.box(
		self, "FarmhouseDoorPanel", Vector3(house.x, 1.02, door_face - 0.02),
		Vector3(1.6, 1.98, 0.16), timber
	)
	for i in 5:
		TownParts.box(
			self, "FarmhouseDoorPlank_%d" % i,
			Vector3(house.x - 0.64 + float(i) * 0.32, 1.02, door_face + 0.08),
			Vector3(0.28, 1.94, 0.06), pale_wood if i % 2 == 0 else timber
		)
	for i in 2:
		TownParts.box(
			self, "FarmhouseDoorRail_%d" % i,
			Vector3(house.x, 0.42 + float(i) * 1.22, door_face + 0.13),
			Vector3(1.62, 0.14, 0.07), timber
		)
	TownParts.box(
		self, "FarmhouseDoorHandlePlate", Vector3(house.x + 0.42, 1.08, door_face + 0.18),
		Vector3(0.16, 0.3, 0.05), dark
	)
	TownParts.sphere(
		self, "FarmhouseDoorHandle", Vector3(house.x + 0.42, 1.08, door_face + 0.24),
		0.06, 0.12, dark
	)
	for side in [-1.0, 1.0]:
		TownParts.box(self, "FarmhouseWindow", Vector3(house.x + side * 2.35, 1.75, house.y + 3.58), Vector3(0.8, 0.72, 0.08), timber)
		TownParts.box(self, "FarmhouseShutter", Vector3(house.x + side * 2.35 - 0.52, 1.72, house.y + 3.62), Vector3(0.18, 0.85, 0.08), pale_wood)
		TownParts.box(self, "FarmhouseShutter", Vector3(house.x + side * 2.35 + 0.52, 1.72, house.y + 3.62), Vector3(0.18, 0.85, 0.08), pale_wood)

	# Barn and a shallow hay loft make the farm read as a working place at a
	# distance. Its broad double doors have a walk-through opening to the barn.
	var barn := FARMSTEAD + Vector2(10.0, 2.5)
	var barn_front := barn.y + 4.0
	TownParts.box(self, "FarmBarnBackWall", Vector3(barn.x, 1.8, barn.y - 3.9), Vector3(9.0, 3.6, 0.2), barn_red)
	TownParts.collision(self, Vector3(9.2, 3.7, 0.25), Vector3(barn.x, 1.85, barn.y - 3.9))
	for side in [-1.0, 1.0]:
		TownParts.box(self, "FarmBarnSideWall", Vector3(barn.x + side * 4.4, 1.8, barn.y), Vector3(0.2, 3.6, 7.8), barn_red)
		TownParts.collision(self, Vector3(0.25, 3.7, 7.8), Vector3(barn.x + side * 4.4, 1.85, barn.y))
		TownParts.box(self, "FarmBarnFrontWall", Vector3(barn.x + side * 3.25, 1.8, barn_front), Vector3(2.5, 3.6, 0.2), barn_red)
		TownParts.collision(self, Vector3(2.5, 3.7, 0.25), Vector3(barn.x + side * 3.25, 1.85, barn_front))
	TownParts.box(self, "FarmBarnLintel", Vector3(barn.x, 3.2, barn_front), Vector3(4.0, 0.8, 0.2), barn_red)
	TownParts.collision(self, Vector3(4.0, 0.8, 0.25), Vector3(barn.x, 3.2, barn_front))
	var barn_roof_a := TownParts.box(self, "FarmBarnRoofA", Vector3(barn.x - 2.1, 3.85, barn.y), Vector3(5.4, 0.3, 8.8), roof)
	barn_roof_a.rotation.z = 0.36
	var barn_roof_b := TownParts.box(self, "FarmBarnRoofB", Vector3(barn.x + 2.1, 3.85, barn.y), Vector3(5.4, 0.3, 8.8), roof)
	barn_roof_b.rotation.z = -0.36
	var barn_door_left := TownParts.box(self, "BarnDoorLeft", Vector3(barn.x - 1.65, 1.25, barn_front + 0.55), Vector3(1.35, 2.5, 0.12), timber)
	barn_door_left.rotation.y = deg_to_rad(-70.0)
	var barn_door_right := TownParts.box(self, "BarnDoorRight", Vector3(barn.x + 1.65, 1.25, barn_front + 0.55), Vector3(1.35, 2.5, 0.12), timber)
	barn_door_right.rotation.y = deg_to_rad(70.0)

	# Neat crop beds and a short orchard stand in the open south side of the yard.
	for row in 6:
		var z := FARMSTEAD.y - 1.0 + float(row) * 1.7
		TownParts.box(self, "FarmBed", Vector3(FARMSTEAD.x - 10.0, 0.025, z), Vector3(7.0, 0.03, 0.9), stone)
		for plant in 7:
			var x := FARMSTEAD.x - 13.0 + float(plant) * 1.0
			TownParts.cylinder(self, "CropStalk", Vector3(x, 0.32, z), 0.045, 0.07, 0.58, crop, Vector3(0, 0, deg_to_rad(float((plant + row) % 5) * 5.0)), 5)
			TownParts.sphere(self, "CropHead", Vector3(x, 0.62, z), 0.1, 0.16, grain)

	var orchard_points: Array[Vector2] = [
		FARMSTEAD + Vector2(-3.0, 10.5), FARMSTEAD + Vector2(3.0, 11.5),
		FARMSTEAD + Vector2(8.0, 10.0), FARMSTEAD + Vector2(13.0, 8.5),
	]
	for tree_index in orchard_points.size():
		var at: Vector2 = orchard_points[tree_index]
		TownParts.cylinder(self, "AppleTreeTrunk", Vector3(at.x, 1.0, at.y), 0.16, 0.22, 2.0, timber, Vector3.ZERO, 8)
		TownParts.sphere(self, "AppleTreeCrown", Vector3(at.x, 2.6, at.y), 1.05, 1.8, leaf)
		for apple_index in 4:
			var angle := TAU * float(apple_index) / 4.0 + float(tree_index) * 0.4
			var fruit := at + Vector2(cos(angle), sin(angle)) * 0.78
			TownParts.sphere(self, "Apple", Vector3(fruit.x, 2.35 + float(apple_index % 2) * 0.55, fruit.y), 0.13, 0.15, apple)

	# The mill is part of the same farm: a stone foot, timber walls, apple press,
	# sacks and a broad waterwheel facing the farm track.
	var mill := CIDER_MILL
	TownParts.box(self, "CiderMillStoneFoot", Vector3(mill.x, 0.42, mill.y), Vector3(8.2, 0.84, 7.4), stone)
	var mill_front := mill.y + 3.4
	TownParts.box(self, "CiderMillBackWall", Vector3(mill.x, 1.9, mill.y - 3.3), Vector3(7.6, 2.2, 0.2), barn_red)
	TownParts.collision(self, Vector3(7.8, 2.5, 0.25), Vector3(mill.x, 1.65, mill.y - 3.3))
	for side in [-1.0, 1.0]:
		TownParts.box(self, "CiderMillSideWall", Vector3(mill.x + side * 3.7, 1.9, mill.y), Vector3(0.2, 2.2, 6.6), barn_red)
		TownParts.collision(self, Vector3(0.25, 2.5, 6.6), Vector3(mill.x + side * 3.7, 1.65, mill.y))
		TownParts.box(self, "CiderMillFrontWall", Vector3(mill.x + side * 2.3, 1.9, mill_front), Vector3(3.0, 2.2, 0.2), barn_red)
		TownParts.collision(self, Vector3(3.0, 2.5, 0.25), Vector3(mill.x + side * 2.3, 1.65, mill_front))
	TownParts.box(self, "CiderMillLintel", Vector3(mill.x, 2.6, mill_front), Vector3(1.6, 0.8, 0.2), barn_red)
	TownParts.collision(self, Vector3(1.6, 0.8, 0.25), Vector3(mill.x, 2.6, mill_front))
	var mill_roof_a := TownParts.box(self, "CiderMillRoofA", Vector3(mill.x - 1.8, 3.25, mill.y), Vector3(4.6, 0.28, 7.5), roof)
	mill_roof_a.rotation.z = 0.39
	var mill_roof_b := TownParts.box(self, "CiderMillRoofB", Vector3(mill.x + 1.8, 3.25, mill.y), Vector3(4.6, 0.28, 7.5), roof)
	mill_roof_b.rotation.z = -0.39
	TownParts.box(self, "CiderMillDoor", Vector3(mill.x, 1.15, mill_front + 0.12), Vector3(1.5, 2.2, 0.12), dark)
	var wheel_at := Vector3(mill.x + 1.7, 1.7, mill_front + 0.35)
	TownParts.cylinder(self, "CiderMillWheelRim", wheel_at, 1.65, 1.65, 0.16, timber, Vector3(deg_to_rad(90), 0, 0), 16)
	for spoke in 8:
		var spoke_mesh := TownParts.box(self, "CiderMillWheelSpoke", wheel_at, Vector3(0.12, 2.75, 0.13), pale_wood)
		spoke_mesh.rotation.z = TAU * float(spoke) / 8.0
	TownParts.cylinder(self, "CiderMillWheelHub", wheel_at, 0.3, 0.3, 0.24, dark, Vector3(deg_to_rad(90), 0, 0), 10)
	TownParts.box(self, "ApplePress", Vector3(mill.x - 2.0, 0.72, mill.y + 2.1), Vector3(1.2, 1.2, 1.0), timber)
	for crate_index in 3:
		var crate_at := Vector3(mill.x - 2.0 + float(crate_index) * 1.2, 0.35, mill.y - 4.6)
		TownParts.box(self, "AppleCrate", crate_at, Vector3(0.9, 0.65, 0.8), pale_wood)
		TownParts.sphere(self, "CrateApple", crate_at + Vector3(0, 0.45, 0), 0.24, 0.22, apple)

	_lore_site_sign("FarmSign", "THE FARM", FARMSTEAD + Vector2(-17.0, -5.0), timber, pale_wood)
	_lore_site_sign("CiderMillSign", "CIDER MILL", CIDER_MILL + Vector2(-5.0, 2.0), timber, pale_wood)
	_lore_building_gate("FarmhouseDoorGate", Vector3(house.x, 1.2, house_front + 0.55), Vector3(1.8, 2.4, 1.1), FARMHOUSE_SCENE)
	_lore_building_gate("FarmBarnDoorGate", Vector3(barn.x, 1.2, barn_front + 0.55), Vector3(3.7, 2.4, 1.1), FARM_BARN_SCENE)

	# Original standalone outhouse, additive beside the shipped Farmhouse and
	# Barn; no canonical location is claimed.
	var outhouse_at := Vector3(house.x - 4.0, 0.0, house.y + 5.5)
	TownParts.box(self, "OuthouseBuilding", outhouse_at + Vector3(0.0, 0.9, 0.0), Vector3(1.5, 1.8, 1.5), dark)
	TownParts.box(self, "OuthouseRoof", outhouse_at + Vector3(0.0, 2.05, 0.0), Vector3(1.9, 0.22, 1.9), pale_wood)
	TownParts.box(self, "OuthouseDoorPanel", outhouse_at + Vector3(0.0, 0.75, 0.76), Vector3(0.8, 1.2, 0.08), timber)
	TownParts.collision(self, Vector3(1.5, 1.8, 1.5), outhouse_at + Vector3(0.0, 0.9, 0.0))
	_lore_building_gate("OuthouseDoor", outhouse_at + Vector3(0.0, 1.2, 0.86), Vector3(1.4, 2.4, 1.1), OUTHOUSE_SCENE)
	_lore_building_gate("CiderMillDoorGate", Vector3(mill.x, 1.2, mill_front + 0.55), Vector3(1.8, 2.4, 1.1), CIDER_MILL_SCENE)
	_farm_residents()


func _lore_building_gate(node_name: String, at: Vector3, volume: Vector3, target_scene: String) -> void:
	var gate := Area3D.new()
	gate.name = node_name
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", target_scene)
	gate.set("interior", true)
	gate.position = at
	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = volume
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


func _spawn_lore_npc(
	scene: PackedScene,
	node_name: String,
	at: Vector2,
	person_name: String,
	person_role: String,
	lines: PackedStringArray,
	coat: Color,
	trim: Color,
	hair: Color,
	route: Array[Vector2],
	schedule: Vector2i = Vector2i(8, 18),
	model_scale: float = 1.0
) -> Npc:
	var npc := scene.instantiate() as Npc
	if npc == null:
		return null
	npc.name = node_name
	npc.position = Vector3(at.x, 0.05, at.y)
	npc.set("npc_name", person_name)
	npc.set("role", person_role)
	npc.set("greeting_lines", lines)
	npc.set("coat_color", coat)
	npc.set("trim_color", trim)
	npc.set("skin_color", Color(0.78, 0.66, 0.53, 1))
	npc.set("hair_color", hair)
	npc.set("model_scale", model_scale)
	npc.set("wander", not route.is_empty())
	var walk: PackedVector3Array = []
	for point in route:
		walk.append(Vector3(point.x, 0.05, point.y))
	npc.set("wander_points", walk)
	npc.set("walk_speed", 0.85 if person_role == "Containment Patrol" else 1.0)
	npc.set("pause_at_points", 2.0)
	npc.set("scheduled", true)
	npc.set("active_from_hour", schedule.x)
	npc.set("active_to_hour", schedule.y)
	add_child(npc)
	return npc


func _farm_residents() -> void:
	_spawn_lore_npc(
		NPC_SCENE, "FarmkeeperMara", Vector2(100, 118), "Mara Vale", "Farmkeeper",
		PackedStringArray([
			"The orchard is older than the house. The apples still know which way the sun moves.",
			"If you are looking for Oren, follow the west track to the cider mill.",
		]),
		Color(0.43, 0.34, 0.22, 1), Color(0.74, 0.59, 0.32, 1), Color(0.24, 0.18, 0.12, 1),
		[Vector2(100, 118), Vector2(101, 128), Vector2(116, 128), Vector2(118, 109), Vector2(101, 108)]
	)
	_spawn_lore_npc(
		NPC_SCENE, "CiderMillerOren", Vector2(-111, 73), "Oren Vale", "Cider Miller",
		PackedStringArray([
			"The press is older than the track. It still knows the weight of a good apple.",
			"Keep the mill door clear. The west road takes the farm's share to market.",
		]),
		Color(0.39, 0.30, 0.20, 1), Color(0.62, 0.43, 0.25, 1), Color(0.3, 0.23, 0.16, 1),
		[Vector2(-121, 73), Vector2(-104, 73), Vector2(-103, 61), Vector2(-121, 60)]
	)
	_spawn_lore_npc(
		BIRD_BOY_SCENE, "BirdBoyFinch", Vector2(117, 111), "Finch Vale", "Bird Boy",
		PackedStringArray([
			"I'm Finch. I know every nest between here and the Hollow.",
			"The white-suited men say the lavender rows are closed. I can hear the flowers from the fence.",
		]),
		Color(0.43, 0.37, 0.26, 1), Color(0.81, 0.66, 0.37, 1), Color(0.55, 0.39, 0.19, 1),
		[Vector2(116, 111), Vector2(122, 111), Vector2(123, 115), Vector2(116, 115)],
		Vector2i(8, 18), 0.78
	)


func _lavender_field() -> void:
	var at := LAVENDER_FIELD
	var soil := TownParts.material(Color(0.37, 0.39, 0.28, 1), 1.0)
	var stone := TownParts.material(Color(0.48, 0.45, 0.38, 1), 0.98)
	_flat("LavenderFieldEarth", Vector3(at.x, 0.026, at.y), Vector3(34.0, 0.025, 26.0), soil)
	var lavender := _tinted_flower(TEX_FLOWER_CLUSTERS[2], FLOWER_TINTS[5])
	if lavender != null:
		# Gently staggered rows make the colour read as a cultivated field, with a
		# narrow earth aisle through the middle. This uses the existing flower art.
		for row in 9:
			var z := at.y - 10.0 + float(row) * 2.45
			for bloom in 12:
				var x := at.x - 14.0 + float(bloom) * 2.45 + (0.6 if row % 2 == 0 else 0.0)
				if bloom == 6:
					continue
				_flower_billboard(lavender, Vector2(x, z), 0.8 + float((row + bloom) % 3) * 0.08)

	# A broken stone boundary and a legible sign mark the edge of the Hollow.
	for i in 7:
		var x := at.x - 16.0 + float(i) * 5.2
		if i == 3:
			continue
		TownParts.cylinder(self, "LavenderBoundaryStone", Vector3(x, 0.38, at.y - 14.0), 0.3, 0.38, 0.75, stone, Vector3.ZERO, 7)
	_lore_site_sign("LavenderFieldSign", "LAVENDER FIELD", at + Vector2(-19.0, 13.0), stone, stone)
	_spawn_lore_npc(
		HAZMAT_PATROL_SCENE, "LavenderPatrolHale", at + Vector2(-24, -14), "Hale", "Containment Patrol",
		PackedStringArray([
			"Stay beyond the stones. The rows are closed to visitors.",
			"We patrol the boundary. We do not pick the flowers.",
		]),
		Color(0.91, 0.92, 0.88, 1), Color(0.86, 0.74, 0.32, 1), Color(0.28, 0.29, 0.27, 1),
		[at + Vector2(-24, -14), at + Vector2(24, -14), at + Vector2(24, 15), at + Vector2(-24, 15)]
	)
	_spawn_lore_npc(
		HAZMAT_PATROL_SCENE, "LavenderPatrolVenn", at + Vector2(20, -4), "Venn", "Containment Patrol",
		PackedStringArray([
			"The lavender is not a crop. Please do not cross the marked aisle.",
			"Our orders cover the field. They do not say what is beneath it.",
		]),
		Color(0.94, 0.94, 0.91, 1), Color(0.78, 0.7, 0.34, 1), Color(0.32, 0.3, 0.27, 1),
		[at + Vector2(20, -4), at + Vector2(-20, -4), at + Vector2(-20, 5), at + Vector2(20, 5)]
	)
	_spawn_lore_npc(
		HAZMAT_PATROL_SCENE, "LavenderPatrolRusk", at + Vector2(0, 16), "Rusk", "Containment Patrol",
		PackedStringArray([
			"Keep to the road. The field is under observation.",
			"If you hear someone calling from the flowers, report it at the boundary.",
		]),
		Color(0.88, 0.9, 0.86, 1), Color(0.86, 0.74, 0.32, 1), Color(0.2, 0.2, 0.19, 1),
		[at + Vector2(0, 16), at + Vector2(22, 16), at + Vector2(22, -16), at + Vector2(0, -16)]
	)
	_lore_note(
		"ProjectLanternNote", Vector3(at.x - 19.0, 0.06, at.y + 13.4),
		"A slip from the field office", "Containment Patrol",
		PackedStringArray([
			"PROJECT LANTERN — unusual phenomena task force. File reference LTR-HOL-Δ. "
			+ "Do not remove from the boundary office.",
			"Field classification: the lavender is not a crop. It is a cover. "
			+ "The missing-persons ledger has been rewritten here more than once.",
			"Officers are to report any voice heard from the rows. Do not answer it. "
			+ "Do not record a year in any field report.",
		])
	)


## A small, signed doorway by the Lavender Field leads into the Project Lantern
## boundary office. It is a normal interior gate, so the return doorstep is
## recorded by `Game` exactly as it is for every other room.
func _boundary_office_gate() -> void:
	var at := LAVENDER_FIELD + Vector2(-16.0, 10.0)
	_clear.append(Vector3(at.x, 8.0, at.y))
	var timber := TownParts.material(Color(0.3, 0.24, 0.17, 1), 0.94)
	var brass := TownParts.material(Color(0.62, 0.5, 0.22, 1), 0.55)

	TownParts.box(
		self, "BoundaryOfficeDoor", Vector3(at.x, 1.05, at.y),
		Vector3(1.5, 2.1, 0.22), timber
	)
	TownParts.box(
		self, "BoundaryOfficePlate", Vector3(at.x, 1.55, at.y - 0.14),
		Vector3(1.1, 0.34, 0.04), brass
	)
	var label := Label3D.new()
	label.name = "BoundaryOfficeLabel"
	label.text = "BOUNDARY OFFICE\nRESTRICTED"
	label.position = Vector3(at.x, 1.55, at.y - 0.17)
	label.font_size = 22
	label.pixel_size = 0.003
	label.outline_size = 8
	label.modulate = Color(0.94, 0.88, 0.7, 1)
	label.outline_modulate = Color(0.08, 0.07, 0.06, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "BoundaryOfficeGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", BOUNDARY_OFFICE_SCENE)
	gate.set("interior", true)
	gate.position = Vector3(at.x, 1.2, at.y)
	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 2.4, 1.2)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


## A second, smaller marker in the lavender leads to the Kansas threshold.
## It is deliberately a separate place from the Hollow's own cave mouths: the
## lore says this fog reveals a door rather than being the Hollow itself.
func _kansas_doorway_gate() -> void:
	var at := LAVENDER_FIELD + Vector2(-8.0, 13.0)
	_clear.append(Vector3(at.x, 8.0, at.y))
	var stone := TownParts.material(Color(0.43, 0.42, 0.38, 1), 0.96)
	TownParts.box(
		self, "KansasDoorMarker", Vector3(at.x, 0.85, at.y),
		Vector3(1.1, 1.7, 0.2), stone
	)
	var label := Label3D.new()
	label.name = "KansasDoorwayLabel"
	label.text = "THE DOORWAY\nKEEP CLOSED"
	label.position = Vector3(at.x, 0.95, at.y - 0.13)
	label.font_size = 20
	label.pixel_size = 0.003
	label.outline_size = 8
	label.modulate = Color(0.9, 0.86, 0.74, 1)
	label.outline_modulate = Color(0.08, 0.07, 0.06, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "KansasDoorwayGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", KANSAS_DOORWAY_SCENE)
	gate.set("interior", true)
	gate.position = Vector3(at.x, 1.2, at.y)
	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.4, 1.2)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


func _lore_site_sign(node_name: String, words: String, at: Vector2, post: Material, board: Material) -> void:
	TownParts.cylinder(self, "%sPost" % node_name, Vector3(at.x, 0.9, at.y), 0.08, 0.1, 1.8, post, Vector3.ZERO, 6)
	TownParts.box(self, "%sBoard" % node_name, Vector3(at.x, 1.55, at.y), Vector3(2.8, 0.75, 0.14), board)
	var label := Label3D.new()
	label.name = "%sLabel" % node_name
	label.text = words
	label.position = Vector3(at.x, 1.42, at.y + 0.09)
	label.font_size = 36
	label.pixel_size = 0.0035
	label.outline_size = 10
	label.modulate = Color(0.95, 0.88, 0.69, 1)
	label.outline_modulate = Color(0.12, 0.09, 0.06, 1)
	add_child(label)


## One readable note, built from the same interactable paper used in the caves.
## A small prop whose visibility is decided by a WorldState fact. It listens
## for `town_state_changed`, so a discovery or a quest ending changes the world
## without a scene reload or a new save field.
func _reactive_prop(
	node_name: String, at: Vector3, material: Material,
	size: Vector3, fact: StringName
) -> MeshInstance3D:
	var part := TownParts.box(self, node_name, at, size, material)
	LoreReactiveProp.watch(part, fact)
	return part


func _lore_note(
	name: String, at: Vector3, title: String, role: String, text: PackedStringArray,
	fact: StringName = &""
) -> StaticBody3D:
	var note := CAVE_NOTE_SCRIPT.new() as StaticBody3D
	if note == null:
		return null
	note.name = name
	note.position = at
	note.set("note_title", title)
	note.set("note_role", role)
	note.set("lines", text)
	if not fact.is_empty():
		note.set("sets_fact", fact)
	add_child(note)
	return note


## The Hollow Oak is the authored tree in the square, already standing with two
## benches in its shade. This adds the decided lore: a pavilion around it, a
## sign and a readable note. The platform is decorative, so it never blocks a
## path or shoves a stall.
func _hollow_oak() -> void:
	var at := HOLLOW_OAK
	_clear.append(Vector3(at.x, 15.0, at.y))
	var stone := TownParts.material(Color(0.46, 0.42, 0.34, 1), 0.98)
	var timber := TownParts.material(Color(0.3, 0.2, 0.12, 1), 0.92)
	var roof := TownParts.material(Color(0.4, 0.3, 0.18, 1), 0.95)

	for i in 12:
		var angle := TAU * float(i) / 12.0
		var p := at + Vector2(cos(angle), sin(angle)) * 6.2
		TownParts.cylinder(
			self, "OakPavilionStone", Vector3(p.x, 0.18, p.y),
			0.45, 0.5, 0.36, stone, Vector3.ZERO, 7
		)

	for i in 8:
		var angle := TAU * float(i) / 8.0
		var direction := Vector2(cos(angle), sin(angle))
		var p := at + direction * 6.0
		TownParts.cylinder(
			self, "OakPavilionPost", Vector3(p.x, 1.7, p.y),
			0.09, 0.11, 3.4, timber, Vector3.ZERO, 7
		)
		var panel := TownParts.box(
			self, "OakPavilionRoof",
			Vector3(p.x - direction.x * 1.1, 3.45, p.y - direction.y * 1.1),
			Vector3(2.4, 0.12, 1.5), roof
		)
		panel.rotation.y = -angle

	_lore_site_sign("HollowOakSign", "THE HOLLOW OAK", at + Vector2(-1.0, 5.5), stone, stone)
	_lore_note(
		"HollowOakNote", Vector3(at.x + 0.8, 0.06, at.y - 4.5),
		"The Hollow Oak", "Under the pavilion",
		PackedStringArray([
			"Older than any building here. Its roots were in the ground before the Hollow had a name, and the hollows in the trunk hum with the strongest hives in the village.",
			"Bark scarred by centuries of ritual marks. The pavilion was built around it, never over it. Nobody has ever tried to roof the oak itself.",
			"The Yew-lined Path leads out toward Wyrdwood. The forest boundary is past the village; this tree belongs to the village, not to the forest.",
		])
	)


## The west path ends at a patch of trees the villagers do not name aloud.
## Lore only: the warning is a sign and a note, never a hidden mechanic.
func _whispering_ground() -> void:
	var at := Vector2(-45.0, -28.0)
	_clear.append(Vector3(at.x, 8.0, at.y))
	var stone := TownParts.material(Color(0.4, 0.38, 0.34, 1), 0.98)
	_lore_site_sign("WhisperingGroundSign", "WHISPERING GROUND", at, stone, stone)
	_lore_note(
		"WhisperingGroundNote", Vector3(at.x - 1.4, 0.06, at.y + 0.8),
		"A warning nailed to the post", "Woodland rule",
		PackedStringArray([
			"In the Whispering Ground, sound is followed rather than heard. "
			+ "Do not call anyone's name across the trees.",
			"If the trees repeat your name, walk on. If you hear your own voice "
			+ "from beneath the ground, do not answer.",
			"There is something below that listens for replies. The old patrols "
			+ "called it the Listener Below. They did not test it twice.",
		])
	)


## Environmental storytelling at the old settlement. The ruins are not a
## puzzle: they are a place the forest keeps trying to remember. Every trace is
## a readable note or a still prop, so the story is found by walking, not by
## completing a quest.
func _old_settlement_stories() -> void:
	var at := OLD_SETTLEMENT
	_clear.append(Vector3(at.x, 14.0, at.y))
	var stone := TownParts.material(Color(0.46, 0.44, 0.39, 1), 0.98)
	var ash := TownParts.material(Color(0.62, 0.6, 0.55, 1), 1.0)
	var timber := TownParts.material(Color(0.3, 0.24, 0.17, 1), 0.96)
	var pale := TownParts.material(Color(0.94, 0.93, 0.85, 1), 0.6)

	# A clean, house-shaped patch where a building used to stand. The forest
	# grows everywhere else; this one gap is deliberately empty.
	var gap := at + Vector2(-7.0, 5.0)
	_flat("RuinsMemoryGap", Vector3(gap.x, 0.032, gap.y), Vector3(4.4, 0.02, 3.6), ash)
	var corners: Array[Vector2] = [
		Vector2(-2.2, -1.8), Vector2(2.2, -1.8),
		Vector2(-2.2, 1.8), Vector2(2.2, 1.8),
	]
	for offset in corners:
		TownParts.cylinder(
			self, "RuinsGapStone", Vector3(gap.x + offset.x, 0.2, gap.y + offset.y),
			0.28, 0.34, 0.4, stone, Vector3.ZERO, 6
		)

	# A row of chair backs in a falling house: someone set the room for a
	# meeting and never came back to it.
	for i in 3:
		var x := at.x - 3.0 + float(i) * 1.1
		TownParts.box(
			self, "RuinsChairBack", Vector3(x, 0.35, at.y + 3.2),
			Vector3(0.7, 0.7, 0.07), timber
		)

	# Near-colourless honey on a stone: the lore ties it to forgotten names.
	TownParts.cylinder(
		self, "RuinsHoneyStone", Vector3(at.x + 3.4, 0.24, at.y + 2.6),
		0.3, 0.34, 0.45, stone, Vector3.ZERO, 7
	)
	for i in 5:
		var angle := TAU * float(i) / 5.0
		TownParts.sphere(
			self, "RuinsPaleComb",
			Vector3(
				at.x + 3.4 + cos(angle) * 0.16, 0.5,
				at.y + 2.6 + sin(angle) * 0.16
			),
			0.1, 0.08, pale
		)

	_lore_site_sign("OldSettlementSign", "OLD SETTLEMENT", at + Vector2(0.0, 8.0), stone, stone)
	var margins := _lore_note(
		"RuinsMarginsNote", Vector3(at.x + 2.2, 0.06, at.y + 1.8),
		"The Margins", "Old settlement",
		PackedStringArray([
			"The Margins are thin places where the failed Correction still shows through. Here the forest keeps trying to grow missing names back the way they were.",
			"Do not take the shape of a house in the clearing for a house. It is the shape the ground remembers.",
		])
	)
	if margins != null:
		margins.set("lore_entry", &"lore.first_child.margins")
		margins.set("sets_fact", &"horror.old_settlement.read_margins")

	# Once Rowan reads the note, roots creep through the fourth place at the
	# meeting table. The little cluster stays hidden until that lore is found.
	var remembered_growth := Node3D.new()
	remembered_growth.name = "RememberedGrowth"
	remembered_growth.position = Vector3(at.x, 0.0, at.y)
	add_child(remembered_growth)
	var root_material := TownParts.material(Color(0.15, 0.18, 0.12, 1.0), 1.0)
	TownParts.box(
		remembered_growth, "FourthChairBack", Vector3(0.3, 0.35, 3.2),
		Vector3(0.7, 0.7, 0.07), timber
	)
	for i in 4:
		var branch := TownParts.box(
			remembered_growth, "NameRoot",
			Vector3(-1.65 + float(i) * 0.95, 0.045, 3.12 + sin(float(i) * 1.7) * 0.34),
			Vector3(0.9, 0.07, 0.13), root_material
		)
		branch.rotation.y = -0.16 + float(i) * 0.09
	LoreReactiveProp.watch(remembered_growth, &"horror.old_settlement.read_margins")

	var settlement_echo := Node3D.new()
	settlement_echo.name = "SettlementEcho"
	settlement_echo.set_script(SETTLEMENT_ECHO_SCRIPT)
	settlement_echo.position = Vector3(at.x, 0.0, at.y)
	add_child(settlement_echo)

	# Finding the oldest ledger gives the missing name a scratch through it.
	_reactive_prop(
		"RuinsCrossedName", Vector3(at.x - 4.4, 1.0, at.y - 1.62),
		ash, Vector3(0.8, 0.07, 0.04), LoreWorldReactions.GATE_FACT
	)

	_lore_note(
		"RuinsNameBoard", Vector3(at.x - 4.2, 0.06, at.y - 1.4),
		"A board of scratched names", "Old settlement",
		PackedStringArray([
			"Names were scratched here and then scratched out, one by one, until the board was almost smooth.",
			"One is left. The mark after it is a door, not a letter. Whoever kept this list stopped mid-way through the last name.",
			"The forest is very old here. It keeps trying to grow the missing names back the way they were.",
		])
	)
	_lore_note(
		"RuinsLedgerPage", Vector3(at.x + 1.6, 0.06, at.y + 1.0),
		"A page from before the Hollow", "Pre-Hollow ledger",
		PackedStringArray([
			"This page predates the village. The accounts on it are for a place that was already called the Hollow by people who did not live in it.",
			"The handwriting changes halfway down and never settles. It reads as though several people were trying to keep the same book at once.",
			"Somebody brought it here and left it in the stones. Nobody has claimed it since.",
		])
	)
	_lore_note(
		"RuinsPaleHoneyNote", Vector3(at.x + 4.6, 0.06, at.y + 3.4),
		"Pale comb", "Forgotten names",
		PackedStringArray([
			"The comb is almost colourless. Bees make honey like this when the name attached to it has been forgotten.",
			"There was a house just there. Now the ground keeps its shape and nothing grows in it. The forest has not decided what to put back.",
			"Do not eat it. It is not food, and it is not quite a memory either.",
		])
	)

	# Catching the Pale Watcher lets the old house remember its door again.
	var hidden_gate := StaticBody3D.new()
	hidden_gate.set_script(load("res://features/world/town/old_settlement_gate.gd"))
	hidden_gate.name = "RememberedHouseGate"
	hidden_gate.position = Vector3(gap.x, 0, gap.y - 2.2)
	add_child(hidden_gate)


## The antler/dark-roof houses use `cottage_b_cut.png` (painted index 1), plus
## the Bee Cottage the user pointed at. Only those cottages/longhouses become
## the matching Blender GLB; every other house, chapel, tower and ruin keeps
## its own artwork.
func _replace_antler_cottages() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var targets: Array[TownBuilding] = []
	var authored := parent.get_node_or_null("Buildings")
	if authored != null:
		for child in authored.get_children():
			var building := child as TownBuilding
			if building != null and building.name != "RowansHouse" and _is_antler_cottage(building):
				targets.append(building)
	for child in get_children():
		var building := child as TownBuilding
		if building != null and _is_antler_cottage(building):
			targets.append(building)

	for old in targets:
		var host := old.get_parent()
		if host == null:
			continue
		var index := old.get_index()
		var house_name := String(old.name)
		var position := old.global_position
		var facing := float(old.get("facing_degrees"))
		var title := String(old.get("label"))
		var owner := String(old.get("owner_name"))
		var is_home := bool(old.get("is_home"))
		old.free()

		var made := COTTAGE_SCENE.instantiate() as Node3D
		made.name = house_name
		host.add_child(made)
		host.move_child(made, index)
		made.global_position = position
		# The GLB's painted door faces +Z; the town buildings faced the square
		# with their own angle, so turn the model to match that approach.
		made.rotation_degrees = Vector3(0.0, facing + 180.0, 0.0)
		var wobble := float(absi(hash(house_name)) % 12) * 0.012
		made.scale = Vector3.ONE * (0.82 + wobble)

		if title != "" or (is_home and owner != ""):
			var plate := Label3D.new()
			plate.name = "DoorPlate"
			plate.text = title
			if is_home:
				plate.text += "\n" + ("Home of " + owner if owner != "" else "Empty")
			plate.font_size = 44
			plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			plate.position = Vector3(0.0, 1.7, 2.05)
			made.add_child(plate)
			var glow := OmniLight3D.new()
			glow.name = "WindowLight"
			glow.light_color = Color(1.0, 0.74, 0.4, 1.0)
			glow.light_energy = 0.45
			glow.omni_range = 5.0
			glow.position = Vector3(0.0, 2.0, 1.7)
			made.add_child(glow)


## The green-thatch house (painted cut 0, `cottage_a_cut.png`) becomes the
## baked Blender GLB. Only that PNG style is swapped; the antler houses, other
## painted cuts and all landmarks are untouched.
func _replace_house1_pngs() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var targets: Array[TownBuilding] = []
	var authored := parent.get_node_or_null("Buildings")
	if authored != null:
		for child in authored.get_children():
			var building := child as TownBuilding
			if building != null and building.name != "RowansHouse" and _is_house1_png(building):
				targets.append(building)
	for child in get_children():
		var building := child as TownBuilding
		if building != null and _is_house1_png(building):
			targets.append(building)

	for old in targets:
		var host := old.get_parent()
		if host == null:
			continue
		var index := old.get_index()
		var house_name := String(old.name)
		var position := old.global_position
		var facing := float(old.get("facing_degrees"))
		var title := String(old.get("label"))
		var owner := String(old.get("owner_name"))
		var is_home := bool(old.get("is_home"))
		old.free()

		var made := HOUSE1_SCENE.instantiate() as Node3D
		made.name = house_name
		host.add_child(made)
		host.move_child(made, index)
		made.global_position = position
		made.rotation_degrees = Vector3(0.0, facing + 180.0, 0.0)
		var wobble := float(absi(hash(house_name)) % 12) * 0.012
		made.scale = Vector3.ONE * (0.78 + wobble)
		if title != "" or (is_home and owner != ""):
			var plate := Label3D.new()
			plate.name = "DoorPlate"
			plate.text = title
			if is_home:
				plate.text += "\n" + ("Home of " + owner if owner != "" else "Empty")
			plate.font_size = 44
			plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			plate.position = Vector3(0.0, 1.7, 2.05)
			made.add_child(plate)
			var glow := OmniLight3D.new()
			glow.name = "WindowLight"
			glow.light_color = Color(1.0, 0.74, 0.4, 1.0)
			glow.light_energy = 0.45
			glow.omni_range = 5.0
			glow.position = Vector3(0.0, 2.0, 1.7)
			made.add_child(glow)


func _is_house1_png(building: TownBuilding) -> bool:
	var style := int(building.get("style"))
	if style != TownBuilding.Style.COTTAGE and style != TownBuilding.Style.LONGHOUSE:
		return false
	return building.resolved_sprite_choice() == 0


## A few extra green-thatch houses give the outlying villages variety without
## touching the antler houses or any other building style.
func _add_house1_extras() -> void:
	var spots := [
		{"name": "House1ExtraAshfall", "centre": Vector2(20.0, -300.0)},
		{"name": "House1ExtraThornridge", "centre": Vector2(330.0, 30.0)},
		{"name": "House1ExtraRedmere", "centre": Vector2(310.0, -250.0)},
		{"name": "House1ExtraBriarbank", "centre": Vector2(-238.0, 254.0)},
	]
	for entry in spots:
		var centre: Vector2 = entry["centre"]
		var at := centre + Vector2(0.0, -30.0)
		var made := HOUSE1_SCENE.instantiate() as Node3D
		made.name = String(entry["name"])
		made.position = Vector3(at.x, 0.05, at.y)
		var toward := Vector3(centre.x - at.x, 0.0, centre.y - at.y)
		made.rotation.y = atan2(toward.x, toward.z)
		made.scale = Vector3.ONE * 0.78
		add_child(made)
		_clear.append(Vector3(at.x, 4.5, at.y))


func _is_antler_cottage(building: TownBuilding) -> bool:
	# Named beekeeping buildings are swapped even though the tower uses a
	# different painted cut; the user pointed at that exact spot in play.
	if (
		building.name == "BeeCottage"
		or building.name == "BeekeeperCottage"
		or building.name == "HiveTower"
	):
		return true
	var style := int(building.get("style"))
	if style != TownBuilding.Style.COTTAGE and style != TownBuilding.Style.LONGHOUSE:
		return false
	return building.resolved_sprite_choice() == 1


## Four CC0 ruin pieces from the Fantasy Ruins Pack form a forgotten quarter
## around the old settlement. The villagers do not name these buildings; the
## lore lives in the existing notes and in Field Notes, not in a new quest.
func _forgotten_quarter() -> void:
	var at := OLD_SETTLEMENT
	var centre := Vector3(at.x, 0.0, at.y)
	var sites := [
		{
			"name": "ForgottenCathedral", "scene": RUIN_CATHEDRAL,
			"at": Vector3(at.x, 0.0, at.y - 12.0), "scale": 0.45,
			"collider": Vector3(9.0, 1.4, 13.0), "clear": 11.0,
		},
		{
			"name": "ForgottenArch", "scene": RUIN_ARCH,
			"at": Vector3(at.x - 13.0, 0.0, at.y - 2.0), "scale": 0.5,
			"collider": Vector3.ZERO, "clear": 7.0,
		},
		{
			"name": "ForgottenStones", "scene": RUIN_STONES,
			"at": Vector3(at.x + 13.0, 0.0, at.y + 4.0), "scale": 0.6,
			"collider": Vector3.ZERO, "clear": 7.0,
		},
		{
			"name": "ForgottenTemple", "scene": RUIN_TEMPLE,
			"at": Vector3(at.x - 7.0, 0.0, at.y + 13.0), "scale": 0.55,
			"collider": Vector3(6.0, 1.2, 6.0), "clear": 7.0,
		},
	]
	for entry in sites:
		var position: Vector3 = entry["at"]
		var holder := Node3D.new()
		holder.name = String(entry["name"])
		holder.position = position
		holder.scale = Vector3.ONE * float(entry["scale"])
		var facing := centre - position
		holder.rotation.y = atan2(facing.x, facing.z)
		add_child(holder)
		var model := (entry["scene"] as PackedScene).instantiate()
		model.name = "Model"
		holder.add_child(model)
		var solid: Vector3 = entry["collider"]
		if solid.x > 0.0:
			TownParts.collision(self, solid, Vector3(position.x, solid.y * 0.5, position.z))
		_clear.append(Vector3(position.x, float(entry["clear"]), position.z))

	_lore_note(
		"ForgottenQuarterNote", Vector3(at.x - 2.0, 0.06, at.y - 6.0),
		"The quarter without a name", "Old settlement",
		PackedStringArray([
			"The villagers call this the old settlement, or nothing at all. The buildings had another name once. Nobody says it.",
			"Stone was left standing after the roofs went. The hollow took the names before it took the walls.",
			"Nobody has repaired an arch here, and nobody has tried to pull one down. That is its own kind of remembering.",
		])
	)


## The seven named liminal crossings. Each has a visible stone, a readable
## rule note and a soft gate: breaking the rule returns the player to the
## approach with an explanation instead of trapping them.
func _liminal_crossings() -> void:
	var stone := TownParts.material(Color(0.42, 0.4, 0.35, 1), 0.97)
	var crossings: Array[Dictionary] = [
		{
			"name": "BrambleSpan", "title": "The Bramble Span",
			"at": Vector2(12, -60), "deny": Vector3(12, 0.2, -56),
			"rule": LiminalCrossing.Rule.WALK_ONLY, "fact": &"",
			"lines": [
				"A footbridge of living thornwood and iron nails. Run across and the bridge adds length.",
				"Outsiders cross into comfort. Villagers cross into loss. Bees refuse to hum halfway over.",
				"Elsby crossed once and came back lighter. She never crossed again.",
			],
		},
		{
			"name": "SplitRail", "title": "The Split Rail Crossing",
			# Was (-40,-26): inside HomeCottage's footprint, where the marker
			# blocked the painted door. Moved west to open approach.
			"at": Vector2(-49, -18), "deny": Vector3(-46, 0.2, -17),
			"rule": LiminalCrossing.Rule.BORROWED,
			"fact": &"crossing.split.borrowed",
			"lines": [
				"A collapsed wagon bridge over a shallow creek. Roads that used to exist still cross here.",
				"You must carry something borrowed. The keepers keep a loan slip in their office.",
				"Return without the borrowed thing and the creek remembers your weight and keeps it.",
			],
		},
		{
			"name": "HoneyedWay", "title": "The Honeyed Way",
			"at": Vector2(52, 6), "deny": Vector3(49, 0.2, 6),
			"rule": LiminalCrossing.Rule.WITH_COMPANION,
			"fact": &"crossing.honeyed.apology",
			"lines": [
				"A trail sticky with resin and fallen comb. Neighbouring towns sit just off the map along it.",
				"Children walk in the middle; adults take the sides. Walked alone at dusk it loops until you apologise aloud.",
				"Fern never uses this path. The bees will not permit it.",
			],
		},
		{
			"name": "Rootpath", "title": "The Rootpath",
			"at": Vector2(13, 42), "deny": Vector3(13, 0.2, 39),
			"rule": LiminalCrossing.Rule.NO_NAMES,
			"fact": &"",
			"lines": [
				"Exposed roots and old bones form a trail under the village. It leads to the Hollow's underside, not the Spider Mother's domain.",
				"No names may be spoken. A held anchor is a name, so the path will refuse you while the guard holds.",
				"Threadkeepers use it to change roles. Gardeners use it during apology rites.",
			],
		},
		{
			"name": "ParishWell", "title": "The Parish Well",
			"at": Vector2(-8, 18), "deny": Vector3(-8, 0.2, 15),
			"rule": LiminalCrossing.Rule.CONTAINERS_ONLY,
			"fact": &"crossing.parish.container",
			"lines": [
				"A stone well behind the chapel. It leads nowhere physical; it draws up unclaimed memory.",
				"Lower containers, never people. The water tastes different depending on who draws it.",
				"Fern knows what their reflection looks like here. Nobody else does.",
			],
		},
		{
			"name": "SeamstressWell", "title": "The Seamstress's Well",
			"at": Vector2(-18, -6), "deny": Vector3(-15, 0.2, -6),
			"rule": LiminalCrossing.Rule.BOARDS_STAY,
			"fact": &"crossing.seamstress.boards",
			"lines": [
				"A narrow well beneath a collapsed house, boarded over. The boards must never be fully removed.",
				"Unfinished lives wait here. The Seamstress's daughter was last heard, not seen, below.",
				"Spider webs cling to the stone under the lip. Read the boards; do not lift them.",
			],
		},
		{
			"name": "OrchardSink", "title": "The Orchard Sink",
			"at": Vector2(40, 18), "deny": Vector3(37, 0.2, 18),
			"rule": LiminalCrossing.Rule.YEAR_UNREMEMBERED,
			"fact": &"crossing.orchard.year",
			"lines": [
				"A depression where the trees lean inward. It leads to time during the Soft Winters.",
				"You can only enter when nobody remembers the current year correctly. The hollow oak's note helps with that.",
				"Events there can be refiled under a different Imbalance. The Hollow keeps no year on its own records.",
			],
		},
	]

	for spec in crossings:
		var node_name: String = spec["name"]
		var at: Vector2 = spec["at"]
		_clear.append(Vector3(at.x, 7.0, at.y))
		TownParts.cylinder(
			self, "%sStone" % node_name, Vector3(at.x, 0.65, at.y),
			0.14, 0.18, 1.3, stone, Vector3.ZERO, 7
		)
		var label := Label3D.new()
		label.name = "%sLabel" % node_name
		label.text = String(spec["title"]).to_upper()
		label.position = Vector3(at.x, 1.45, at.y + 0.08)
		label.font_size = 18
		label.pixel_size = 0.0028
		label.outline_size = 8
		label.modulate = Color(0.93, 0.86, 0.68, 1)
		label.outline_modulate = Color(0.1, 0.08, 0.06, 1)
		add_child(label)

		var crossing := LIMINAL_SCRIPT.new() as StaticBody3D
		if crossing == null:
			continue
		crossing.name = node_name
		crossing.position = Vector3(at.x, 0.0, at.y)
		crossing.set("rule", int(spec["rule"]))
		crossing.set("crossing_title", String(spec["title"]))
		crossing.set("deny_position", spec["deny"])
		crossing.set("rule_lines", PackedStringArray(spec["lines"]))
		crossing.set("deny_lines", PackedStringArray([
			"Read the rule at the stone. The crossing does not explain itself twice.",
		]))
		crossing.set("requires_fact", StringName(spec["fact"]))
		add_child(crossing)

		var note := _lore_note(
			"%sRule" % node_name, Vector3(at.x + 1.1, 0.06, at.y + 0.5),
			String(spec["title"]) + " — rule", "Liminal crossing",
			PackedStringArray(spec["lines"])
		)
		if note != null and not String(spec["fact"]).is_empty():
			note.set("sets_fact", StringName(spec["fact"]))


## A still vignette at the forest edge: the body has gone, the shadow has not.
## The lore says villagers leave salt, dry leaves or ordinary thread as an
## acknowledgment and withdraw without turning around.
func _woldings() -> void:
	var at := Vector2(-55.0, -20.0)
	_clear.append(Vector3(at.x, 9.0, at.y))
	var dark := TownParts.material(Color(0.05, 0.05, 0.06, 1), 1.0)
	var dust := TownParts.material(Color(0.43, 0.4, 0.33, 1), 1.0)
	var dry := TownParts.material(Color(0.36, 0.32, 0.2, 1), 1.0)
	var salt := TownParts.material(Color(0.92, 0.91, 0.86, 1), 1.0)
	var thread := TownParts.material(Color(0.78, 0.72, 0.58, 1), 1.0)

	TownParts.box(
		self, "WoldingShadow", Vector3(at.x, 0.03, at.y),
		Vector3(1.3, 0.02, 2.2), dark
	)
	for i in 5:
		TownParts.box(
			self, "WoldingPrint",
			Vector3(at.x - 0.4 + float(i % 2) * 0.8, 0.032, at.y + 2.4 + float(i) * 0.8),
			Vector3(0.24, 0.02, 0.34), dust
		)
	TownParts.box(
		self, "WoldingSalt", Vector3(at.x + 1.3, 0.06, at.y + 0.8),
		Vector3(0.25, 0.05, 0.25), salt
	)
	TownParts.box(
		self, "WoldingLeaves", Vector3(at.x + 1.7, 0.05, at.y + 1.3),
		Vector3(0.35, 0.04, 0.22), dry
	)
	TownParts.box(
		self, "WoldingThread", Vector3(at.x + 1.4, 0.05, at.y + 1.8),
		Vector3(0.5, 0.02, 0.03), thread
	)

	_lore_note(
		"WoldingWarning", Vector3(at.x - 1.4, 0.06, at.y + 1.2),
		"A Wolding's warning", "Forest bestiary",
		PackedStringArray([
			"The body went away. The shadow stayed, facing a part of the undergrowth with no animal in it.",
			"Woldings follow paths left by animals, people and memories. Their shadows do not always belong to them: one may point at a damaged root, a buried thing, or a person the forest has lost track of.",
			"Villagers leave salt, dry leaves or ordinary thread and withdraw without turning around. Nobody interrupts a shadow-pack. No one agrees what happens if the circle is completed.",
		])
	)


## Traces and readable words in the districts that already exist. This is
## where the newly answered lore lives: the Marrow name, the mast religions,
## the forgotten disasters and the five safe spoken words.
func _more_district_stories() -> void:
	var stone := TownParts.material(Color(0.46, 0.43, 0.37, 1), 0.97)
	var chalk := TownParts.material(Color(0.85, 0.82, 0.7, 1), 0.95)

	var stories: Array[Dictionary] = [
		{
			"name": "MarrowNameNote", "at": Vector3(-6.0, 0.06, 13.0),
			"title": "The Marrow name", "role": "Chapel record",
			"word": &"word.remember",
			"lines": [
				"Marrow is not a family name in the ordinary way. It belonged to people who could hold what the Hollow could not bear to remember.",
				"Lirael Marrow kept births, secrets and promises until preserving a memory and preserving the person who carried it became the same act.",
				"Bell keeps the same burden differently: in bread, spores and small rituals that let a memory settle without being locked away. The village assumes they were distant relatives. Nobody has ever corrected it.",
			],
		},
		{
			"name": "PantheonNote", "at": Vector3(-2.0, 0.06, 16.0),
			"title": "The old names", "role": "Chapel record",
			"word": &"word.witness",
			"lines": [
				"The Guest, the Threadkeeper, Amber Tongue, Thrymmara and the Forest all have names here. So do Marlo, Tess and Varek, though nobody in the village has met them.",
				"Sister Holloway says a name on a candle is not a promise that someone is listening. It is a promise that somebody once needed to say it.",
			],
		},
		{
			"name": "AngelMothNote", "at": Vector3(-14.0, 0.06, 22.0),
			"title": "An Angel Moth was seen", "role": "Cemetery notice",
			"word": &"",
			"lines": [
				"They are rare and they are not ordinaryweather. When one crosses the cemetery at dusk the whole village sees the same pale wing, and nobody agrees what it means.",
				"The keeper wrote only: a cosmic event, not a summons. Do not follow it over the wall.",
			],
		},
		{
			"name": "StrawberryGroundNote", "at": Vector3(-17.0, 0.06, 19.0),
			"title": "The Strawberry Ground", "role": "Cemetery notice",
			"word": &"",
			"lore": &"lore.strawberry_ground.disaster",
			"lines": [
				"There was a town beyond the orchards that baked until the cake multiplied over its streets. It happened. The quarantine came after, and the zone was never reclaimed.",
				"Older villagers say the gap between two cake piles was shaped like a doorway. By morning the cakes had filled it. The footprints on the other side had not.",
			],
		},
		{
			"name": "RootClubNote", "at": Vector3(-12.0, 0.06, -12.0),
			"title": "The Root Club", "role": "Old Quarter",
			"word": &"word.settle",
			"lines": [
				"Music there changes biology. Nobody agrees which way, because nobody who stays the whole evening looks quite the same afterwards.",
				"It is still open. The keeper's advice is to pay your tab before you dance and settle any account you would not want rewritten.",
			],
		},
		{
			"name": "VerleNote", "at": Vector3(66.0, 0.06, -40.0),
			"title": "Thatch Verle", "role": "Hive Tower",
			"word": &"word.bind",
			"lines": [
				"On the old hive ledgers the beekeeper signs himself Thatch Verle. Everyone calls him Thatch; the surname appears only when he is writing about debt.",
				"He will tell you a knot is a promise and that a promise must be kept where it was put. He has never explained who taught him that.",
			],
		},
		{
			"name": "RedmereNotice", "at": Vector3(23.0, 0.06, -11.0),
			"title": "Word from Redmere", "role": "Market notice",
			"word": &"",
			"lore": &"lore.redmere.burial",
			"lines": [
				"Redmere keeps the burial customs of Marrow Wood and the Blood Forest. Bone is not only a remnant there; it grows.",
				"The eastern Peacekeepers say a boundary is a place to meet before it becomes a wall. A trader adds: do not take shortcuts through the Marrow Wood.",
			],
		},
		{
			"name": "BriarbankNotice", "at": Vector3(19.0, 0.06, -11.0),
			"title": "Traders from Briarbank", "role": "Market notice",
			"word": &"word.release",
			"lore": &"lore.briarbank.markets",
			"lines": [
				"Briarbank trades in animals, guild work and cake. Its bargains are real, and so are the stories about what happened there.",
				"The animal markets are older than the road. A trader who brings you a beast will also bring you a debt attached to it. Read both halves of the paper.",
			],
		},
		{
			"name": "KitNotice", "at": Vector3(21.5, 0.06, -12.0),
			"title": "A person named Kit", "role": "Market notice",
			"word": &"",
			"lore": &"lore.briarwell.kit",
			"lines": [
				"There is a place for Kit in the stories from Briarwell. No one in the Hollow has met them, and the notice has been up long enough to fade.",
				"Whoever pinned it there wrote only: in scope, when the road opens.",
			],
		},
		{
			"name": "SpiderRefusalNote", "at": Vector3(-10.0, 0.06, -47.0),
			"title": "Why she is smaller", "role": "The Webbed Stair",
			"word": &"",
			"lines": [
				"She must eat every spider. That is the rule written into the old stories, and she has refused it for as long as anyone can remember.",
				"Every child she keeps instead of consuming leaves her a little less. The web across the stair is not a door she built to trap you; it is what is left of the ones she would not give up.",
			],
		},
		{
			"name": "BakeryGirlNote", "at": Vector3(-26.0, 0.06, 12.0),
			"title": "The figure by the oven", "role": "Bakery wall",
			"word": &"",
			"lines": [
				"She keeps her good eye on the oven and the other one on something beside it. She has never said what she did to earn that look, and nobody asks.",
				"Bell only says: whatever it was, she has been paying for it longer than any of us have been keeping books.",
			],
		},
	]

	for story in stories:
		var at: Vector3 = story["at"]
		_clear.append(Vector3(at.x, 6.0, at.z))
		TownParts.cylinder(
			self, "%sStone" % String(story["name"]), at + Vector3(0, 0.5, 0),
			0.12, 0.16, 1.0, stone if String(story["word"]).is_empty() else chalk,
			Vector3.ZERO, 6
		)
		var note := _lore_note(
			String(story["name"]), at, String(story["title"]),
			String(story["role"]), PackedStringArray(story["lines"])
		)
		if note != null and not String(story["word"]).is_empty():
			note.set("teaches_word", StringName(story["word"]))
		if note != null and story.has("lore"):
			note.set("lore_entry", StringName(story["lore"]))


func _sample_belt() -> void:
	# A separate stream: the autumn colours must not shuffle the rest of the
	# world's trees, which the saved layout and the tests depend on.
	var autumn_rng := RandomNumberGenerator.new()
	autumn_rng.seed = seed_value + 4271
	var attempts := 0
	# 1200 instead of 1350: the distant forest still reads as a continuous wall,
	# but the batched instance count drops for the same draw calls.
	while _tree_entries.size() + _pine_entries.size() + _dead_entries.size() < 1200 and attempts < 22000:
		attempts += 1
		var angle := _rng.randf() * TAU
		var radius := sqrt(_rng.randf_range(100.0 * 100.0, 330.0 * 330.0))
		var p := Vector2(cos(angle), sin(angle)) * radius
		if not _is_open(p):
			continue
		# The mill never leaves autumn: its own pocket grows scarlet, rust,
		# gold, amber and still-fading green trees on any ground.
		if p.distance_to(CIDER_MILL) < AUTUMN_RADIUS:
			_tree_entries.append(_tree_entry(
				p,
				autumn_rng.randf_range(5.0, 9.5),
				autumn_rng.randf_range(0.95, 1.45),
				AUTUMN_TINTS[autumn_rng.randi_range(0, AUTUMN_TINTS.size() - 1)]
			))
			continue
		var region := _region_at(p)
		if region == &"desert" or region == &"ocean":
			continue
		if region == &"marsh":
			# The bog is mostly open water and reeds, with the odd snag.
			if _rng.randf() < 0.55:
				_dead_entries.append(_tree_entry(p, _rng.randf_range(2.6, 4.6), _rng.randf_range(0.6, 1.0), DEAD_TINT))
			continue
		if region == &"arctic":
			_pine_entries.append(_tree_entry(p, _rng.randf_range(5.0, 9.5), 1.0, SNOW_TINT))
		elif region == &"forest" and _rng.randf() < 0.45:
			_pine_entries.append(_tree_entry(p, _rng.randf_range(5.0, 9.5), 1.0, TINTS[_rng.randi_range(0, 1)]))
		elif _rng.randf() < 0.24:
			_pine_entries.append(_tree_entry(p, _rng.randf_range(4.5, 8.5), 1.0, TINTS[_rng.randi_range(0, 1)]))
		else:
			_tree_entries.append(_tree_entry(p, _rng.randf_range(4.2, 9.0), _rng.randf_range(0.9, 1.5), TINTS[_rng.randi_range(0, TINTS.size() - 1)]))

	# A distant wall of trees hides the edge of the ground.
	for i in 220:
		var angle := _rng.randf() * TAU
		var radius := _rng.randf_range(470.0, 516.0)
		var p := Vector2(cos(angle), sin(angle)) * radius
		_tree_entries.append(_tree_entry(p, _rng.randf_range(6.0, 11.0), _rng.randf_range(1.1, 1.7), TINTS[_rng.randi_range(0, 2)]))


func _tree_entry(p: Vector2, height: float, width_scale: float, tint: Color) -> Dictionary:
	var width := height * 0.46 * width_scale
	return {"x": p.x, "z": p.y, "height": height, "width": width, "tint": tint}


func _region_at(p: Vector2) -> StringName:
	if p.y < -180.0:
		return &"forest" if p.x > 180.0 else &"arctic"
	if p.y > 180.0:
		if p.x > 180.0:
			return &"ocean"
		return &"marsh" if p.x > -180.0 else &"plains"
	if p.x > 180.0:
		return &"desert"
	return &"plains" if p.x < -180.0 else &"meadow"


func _is_open(p: Vector2) -> bool:
	# Trees stay out of roads, rivers, lake basins, villages, and the ocean.
	if p.length() < 100.0:
		return false
	for circle in _clear:
		if p.distance_to(Vector2(circle.x, circle.z)) < circle.y:
			return false
	return not _on_a_road(p)


## True when `p` sits on a road, river, or their banks. Village dressing checks
## this instead of `_is_open`, because the settlement's own keep-clear circle
## would otherwise reject every prop inside the village.
func _on_a_road(p: Vector2) -> bool:
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		var reach: float = road["radius"]
		for i in points.size() - 1:
			var from := Vector2(points[i].x, points[i].z)
			var to := Vector2(points[i + 1].x, points[i + 1].z)
			if _distance_to_segment(p, from, to) < reach:
				return true
	return false


func _distance_to_segment(p: Vector2, from: Vector2, to: Vector2) -> float:
	var span := to - from
	var length_sq := span.length_squared()
	if length_sq < 0.0001:
		return p.distance_to(from)
	var t := clampf((p - from).dot(span) / length_sq, 0.0, 1.0)
	return p.distance_to(from + span * t)


func _batch_billboards() -> void:
	if _tree_entries.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TEX_TREE
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	# Billboard mode does not work inside a MultiMesh. Two crossed quads made
	# every trunk read as a four-sided X, which looked wrong up close, so each
	# tree is now ONE painted quad turned toward the village. From the town (the
	# side players actually see) the silhouette is a complete tree; from behind
	# it is thin, which is far less strange than an X.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true

	var count := _tree_entries.size()
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	for i in count:
		var entry := _tree_entries[i]
		var height: float = entry["height"]
		var width: float = entry["width"]
		# Turn the painted face toward the village centre instead of a random
		# angle, so no two neighbouring trees cross into an X shape.
		var yaw := atan2(-float(entry["x"]), -float(entry["z"]))
		yaw += _rng.randf_range(-0.18, 0.18)
		# The painted tree has transparent margin under the trunk, so the quad is
		# planted slightly below the ground line instead of hovering above it.
		var sink := height * 0.07
		var at := Vector3(entry["x"], height * 0.5 - sink, entry["z"])
		var basis := (
			Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(width, height, 1.0))
		)
		multimesh.set_instance_transform(i, Transform3D(basis, at))
		multimesh.set_instance_color(i, entry["tint"])

	var batch := MultiMeshInstance3D.new()
	batch.name = "ForestBillboards"
	batch.multimesh = multimesh
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)


func _batch_pines() -> void:
	if _pine_entries.is_empty():
		return
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 7

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.2
	trunk.height = 1.0
	trunk.radial_segments = 6

	var cone_mat := StandardMaterial3D.new()
	cone_mat.albedo_color = Color.WHITE
	cone_mat.roughness = 0.96
	cone_mat.vertex_color_use_as_albedo = true

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.28, 0.2, 0.13, 1)
	trunk_mat.roughness = 0.96

	var cones := MultiMesh.new()
	cones.transform_format = MultiMesh.TRANSFORM_3D
	cones.use_colors = true
	cones.mesh = cone
	cones.instance_count = _pine_entries.size()

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk
	trunks.instance_count = _pine_entries.size()

	for i in _pine_entries.size():
		var entry := _pine_entries[i]
		var height: float = entry["height"]
		var at := Vector3(entry["x"], 0.0, entry["z"])
		var cone_basis := Basis().scaled(Vector3(height * 0.3, height * 0.78, height * 0.3))
		cones.set_instance_transform(i, Transform3D(cone_basis, at + Vector3(0, height * 0.58, 0)))
		cones.set_instance_color(i, entry["tint"])
		var trunk_basis := Basis().scaled(Vector3(height * 0.13, height * 0.46, height * 0.13))
		trunks.set_instance_transform(i, Transform3D(trunk_basis, at + Vector3(0, height * 0.23, 0)))

	_add_multimesh("ForestPines", cones, cone_mat)
	_add_multimesh("ForestTrunks", trunks, trunk_mat)


func _batch_dead_trees() -> void:
	# Snags need a trunk that reads from any angle, which a billboard cannot
	# give. One dead-tree mesh is batched with per-instance scale and tint, so a
	# bog full of them costs one draw call.
	if _dead_entries.is_empty():
		return
	var mesh := _dead_tree_mesh()
	if mesh == null:
		return

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.33, 0.28, 0.24, 1)
	mat.roughness = 0.96
	mat.vertex_color_use_as_albedo = true

	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = _dead_entries.size()
	for i in _dead_entries.size():
		var entry := _dead_entries[i]
		var scale := float(entry["height"]) / 5.0
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(scale, scale, scale))
		batch.set_instance_transform(i, Transform3D(basis, Vector3(entry["x"], 0.0, entry["z"])))
		batch.set_instance_color(i, entry["tint"])

	_add_multimesh("ForestSnags", batch, mat)


# --- forest walls ----------------------------------------------------------


## Starts the collider ring. The far forest is drawn as one batch, so its trunks
## have no bodies of their own; this ring gives the trees nearest the player a
## solid trunk wherever they actually walk. It is a wall, not a harvest: only the
## roadside and village trees can be chopped.
func _start_forest_walls() -> void:
	if _tree_entries.is_empty() and _pine_entries.is_empty():
		return

	_forest_walls = StaticBody3D.new()
	_forest_walls.name = "ForestWalls"
	add_child(_forest_walls)

	var timer := Timer.new()
	timer.name = "ForestWallsTimer"
	timer.wait_time = FOREST_WALL_REBUILD
	timer.autostart = true
	timer.timeout.connect(_rebuild_forest_walls)
	add_child(timer)

	_rebuild_forest_walls()


func _rebuild_forest_walls() -> void:
	if _forest_walls == null:
		return

	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return

	var origin := player.global_position
	if origin.distance_squared_to(_forest_wall_origin) < FOREST_WALL_STEP * FOREST_WALL_STEP:
		return
	_forest_wall_origin = origin

	var used := _place_forest_walls(_tree_entries, origin, 0, true)
	used = _place_forest_walls(_pine_entries, origin, used, false)

	for i in range(used, _forest_wall_shapes.size()):
		_forest_wall_shapes[i].set_deferred("disabled", true)


## Gives every tree within reach a cylinder. Trees standing on top of the player
## are skipped, so a trunk can never appear inside them and pin them in place.
func _place_forest_walls(
	entries: Array[Dictionary], origin: Vector3, start: int, use_width: bool
) -> int:
	var used := start
	var reach_sq := FOREST_WALL_RADIUS * FOREST_WALL_RADIUS
	var safe_sq := 1.2 * 1.2

	for entry in entries:
		var x: float = entry["x"]
		var z: float = entry["z"]
		var dx := x - origin.x
		var dz := z - origin.z
		var distance_sq := dx * dx + dz * dz
		if distance_sq > reach_sq or distance_sq < safe_sq:
			continue

		var radius := 0.4
		if use_width:
			radius = clampf(float(entry["width"]) * 0.16, 0.3, 1.0)
		else:
			radius = clampf(float(entry["height"]) * 0.06, 0.25, 0.7)

		_apply_forest_wall(used, Vector3(x, 1.5, z), radius)
		used += 1

	return used


func _apply_forest_wall(index: int, at: Vector3, radius: float) -> void:
	var shape: CollisionShape3D
	if index < _forest_wall_shapes.size():
		shape = _forest_wall_shapes[index]
	else:
		shape = CollisionShape3D.new()
		shape.name = "Tree%d" % index
		var cylinder := CylinderShape3D.new()
		cylinder.height = 3.0
		shape.shape = cylinder
		_forest_walls.add_child(shape)
		_forest_wall_shapes.append(shape)

	var body := shape.shape as CylinderShape3D
	if body != null:
		body.radius = radius
	shape.position = at
	shape.set_deferred("disabled", false)


## Reeds are a few cylinders of one material, so all of them share one mesh.
func _batch_reeds() -> void:
	if _reed_points.is_empty():
		return
	var temp := Node3D.new()
	var leaf := TownParts.material(Color(0.25, 0.36, 0.17, 1), 0.97)
	for i in 5:
		var angle := TAU * i / 5.0
		TownParts.cylinder(temp, "Reed%d" % i, Vector3(cos(angle) * 0.35, 0.55, sin(angle) * 0.35), 0.04, 0.07, 1.1, leaf, Vector3.ZERO, 5)
	TownParts.merge_children(temp)
	var mesh: Mesh = null
	for child in temp.get_children():
		var instance := child as MeshInstance3D
		if instance != null and instance.mesh != null:
			mesh = instance.mesh
			break
	temp.free()
	if mesh == null:
		return

	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = _reed_points.size()
	for i in _reed_points.size():
		var at := _reed_points[i]
		var scale := _rng.randf_range(0.8, 1.3)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(scale, scale, scale))
		batch.set_instance_transform(i, Transform3D(basis, Vector3(at.x, 0.0, at.y)))

	_add_multimesh("MarshReeds", batch, leaf)


## Builds the shared dead-tree mesh once, from the same primitives as the prop.
func _dead_tree_mesh() -> Mesh:
	var temp := Node3D.new()
	var bark := TownParts.material(Color(0.33, 0.28, 0.24, 1), 0.96)
	TownParts.cylinder(temp, "Trunk", Vector3(0, 2.5, 0), 0.1, 0.28, 5.0, bark, Vector3.ZERO, 7)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.35
		var at := Vector3(cos(angle) * 0.14, 5.0 * (0.52 + i * 0.1), sin(angle) * 0.14)
		var branch := TownParts.cylinder(temp, "Branch%d" % i, at, 0.04, 0.09, 5.0 * 0.36, bark, Vector3.ZERO, 5)
		branch.rotation = Vector3(deg_to_rad(42.0), angle, 0.0)
	TownParts.merge_children(temp)
	var merged: Mesh = null
	for child in temp.get_children():
		var instance := child as MeshInstance3D
		if instance != null and instance.mesh != null:
			merged = instance.mesh
			break
	temp.free()
	return merged


func _add_multimesh(node_name: String, multimesh: MultiMesh, mat: Material) -> void:
	var batch := MultiMeshInstance3D.new()
	batch.name = node_name
	batch.multimesh = multimesh
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)


## Real, solid trees near the roads and settlements, where the player is most
## likely to walk up to a trunk.
func _road_trees() -> void:
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		var reach: float = road["radius"]
		for i in points.size() - 1:
			var from := Vector2(points[i].x, points[i].z)
			var to := Vector2(points[i + 1].x, points[i + 1].z)
			var steps := maxi(1, int(from.distance_to(to) / 12.0))
			for step in steps:
				if _rng.randf() > 0.5:
					continue
				var at := from.lerp(to, (step + _rng.randf()) / steps)
				var offset := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
				if offset.length_squared() < 0.01:
					offset = Vector2.RIGHT
				var p := at + offset.normalized() * _rng.randf_range(reach + 1.0, reach + 12.0)
				var region := _region_at(p)
				if not _is_open(p) or region == &"desert" or region == &"ocean":
					continue
				if region == &"arctic":
					_prop(TownProp.Kind.PINE, p, {
						"size": Vector3(1.0, _rng.randf_range(5.0, 8.0), 1.0),
						"leaf_tint": SNOW_TINT,
						"wood_item": &"item.birch_log",
					})
					continue
				_prop(TownProp.Kind.TREE, p, {
					"size": Vector3(_rng.randf_range(1.4, 2.3), _rng.randf_range(4.5, 7.5), 1.0),
					"leaf_tint": TINTS[_rng.randi_range(0, TINTS.size() - 1)],
					"facing_degrees": _rng.randf() * 360.0,
				})


# --- villages --------------------------------------------------------------


func _villages() -> void:
	for definition in VILLAGES:
		_village(definition)


func _village(definition: Dictionary) -> void:
	var centre: Vector2 = definition["centre"]
	var count: int = definition["count"]
	var wall: Color = definition["wall"]
	var roof: Color = definition["roof"]
	var radius := 19.0

	# Ashfall's green is bog mud; Thornridge's is bare hill stone. Neither uses
	# the vivid grass texture, so the two villages read colder than the Hollow.
	var ground_texture := TEX_DIRT if definition["kind"] == &"ashfall" else TEX_STONE
	var green := _tiled(definition["green"], ground_texture, 0.45)
	# The green is a thin paint layer at a known height. Everything drawn on top
	# of it (lanes, paths, pools) sits at a higher `surface_height`, so the stack
	# is: region floor 0.022, rims 0.023-0.027, green top 0.030, paths 0.048,
	# lane 0.052, sills 0.070.
	_flat("%sGreen" % definition["name"], Vector3(centre.x, 0.024, centre.y), Vector3(84, 0.012, 84), green)
	# Three faint, larger rings under the green soften the edge where the
	# settlement's own ground meets the region floor. Without them a village
	# dropped into snow or sand reads as a rectangle.
	for k in 3:
		var base: Color = definition["green"]
		var ring := _overlay(Color(base.r, base.g, base.b, 0.28 - 0.08 * k))
		_flat(
			"%sRim%d" % [definition["name"], k],
			Vector3(centre.x, 0.0235 - 0.0015 * k, centre.y),
			Vector3(104.0 + k * 20.0, 0.006, 104.0 + k * 20.0),
			ring
		)
	_ribbon("%sLane" % definition["name"], PackedVector3Array([
		Vector3(centre.x - 32.0, 0, centre.y + 14.0),
		Vector3(centre.x - 14.0, 0, centre.y + 8.0),
		Vector3(centre.x, 0, centre.y),
		Vector3(centre.x + 14.0, 0, centre.y - 8.0),
		Vector3(centre.x + 34.0, 0, centre.y - 16.0),
	]), 2.6, Color(0.51, 0.43, 0.3, 1), 0.052, false, TEX_DIRT)

	# Doorsteps, in the order the houses are built. The first few get a gate into
	# one of the village's interiors; the rest stay shut, like the town's props.
	var doorsteps: Array[Vector2] = []
	for i in count:
		var angle := TAU * i / float(count) + _rng.randf_range(-0.14, 0.14)
		var at := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(radius, radius + 7.0)
		var footprint := Vector2(_rng.randf_range(5.0, 7.4), _rng.randf_range(4.4, 6.0))
		var to_centre := centre - at
		var facing := rad_to_deg(atan2(-to_centre.x, -to_centre.y))

		var house: Node3D = BUILDING_SCRIPT.new()
		house.name = "%sHouse%d" % [definition["name"], i]
		house.position = Vector3(at.x, 0.0, at.y)
		house.set("style", 1 if _rng.randf() < 0.22 else 0)
		house.set("footprint", footprint)
		house.set("wall_color", wall.lerp(Color.WHITE, _rng.randf_range(-0.12, 0.14)))
		house.set("roof_color", roof.lightened(_rng.randf_range(-0.08, 0.08)))
		house.set("facing_degrees", facing)
		house.set("seed_value", _rng.randi_range(1, 90000))
		# All towns use the same three painted cabin cuts, as the Hollow does.
		# Seed-driven tint/facade variation keeps neighbours from matching.
		house.set("sprite_choice", i % 3)
		add_child(house)

		# A dooryard path from the front door to the lane, and the spot just
		# outside that door where a gate can sit.
		var door := at + Vector2(-sin(deg_to_rad(facing)), -cos(deg_to_rad(facing))) * (footprint.y * 0.5 + 0.4)
		doorsteps.append(at + Vector2(-sin(deg_to_rad(facing)), -cos(deg_to_rad(facing))) * (footprint.y * 0.5 + 0.9))
		_ribbon("%sPath%d" % [definition["name"], i], PackedVector3Array([
			Vector3(door.x, 0, door.y), Vector3(centre.x, 0, centre.y),
		]), 1.4, Color(0.53, 0.45, 0.32, 1), 0.048, false, TEX_DIRT)

	# Village green furniture.
	_prop(TownProp.Kind.WELL, centre, {"size": Vector3(1.1, 1.0, 1.0)})
	for i in 3:
		var angle := TAU * i / 3.0 + 0.4
		var p := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(5.0, 9.0)
		_prop(TownProp.Kind.BENCH, p, {"facing_degrees": rad_to_deg(atan2(centre.x - p.x, centre.y - p.y))})
	for i in 4:
		var angle := TAU * i / 4.0 + 0.7
		var p := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(9.0, 13.0)
		_prop(TownProp.Kind.LANTERN, p)
	for i in 2:
		var p := centre + Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-14.0, 14.0))
		_prop(TownProp.Kind.GARDEN_BED, p, {"size": Vector3(_rng.randf_range(2.0, 3.2), 1.0, 1.2)})

	_prop(TownProp.Kind.SIGNPOST, centre + Vector2(-30.0, 16.0), {"text": String(definition["name"])})

	_village_flag(definition)
	_village_people(definition)
	_village_gates(definition, doorsteps)
	_village_gathering(definition, doorsteps)

	# Map fast travel arrives on the dooryard of the first house that is not a
	# gate, so the player never lands inside a door trigger or on the well.
	if not doorsteps.is_empty():
		var arrival := doorsteps[mini(3, doorsteps.size() - 1)]
		_arrivals[definition["kind"]] = Vector3(arrival.x, 0.2, arrival.y)

	match definition["kind"]:
		&"ashfall":
			_ashfall_dressing(centre)
		&"thornridge":
			_thornridge_dressing(centre)
		&"redmere":
			_redmere_dressing(centre)
		&"briarbank":
			_briarbank_dressing(centre)


## Pale bone growth at the edge of Redmere: a boundary that is also a grave.
func _redmere_dressing(centre: Vector2) -> void:
	var bone := TownParts.material(Color(0.78, 0.75, 0.66, 1), 0.96)
	var blood := TownParts.material(Color(0.4, 0.16, 0.14, 1), 0.95)
	for i in 7:
		var angle := TAU * float(i) / 7.0 + 0.3
		var at := centre + Vector2(cos(angle), sin(angle)) * 26.0
		var height := 1.1 + float(i % 3) * 0.35
		TownParts.cylinder(
			self, "RedmereBone", Vector3(at.x, height * 0.5, at.y),
			0.09, 0.13, height, bone, Vector3.ZERO, 6
		)
		var root := TownParts.box(
			self, "RedmereRoot", Vector3(at.x + 0.4, 0.06, at.y),
			Vector3(0.8, 0.03, 0.06), blood
		)
		root.rotation.y = angle


## Hay bales and a boarded cake crate at the edge of Briarbank: the ordinary
## trade before the catastrophe, left where the guild stopped moving it.
func _briarbank_dressing(centre: Vector2) -> void:
	var hay := TownParts.material(Color(0.72, 0.64, 0.4, 1), 0.98)
	var crate := TownParts.material(Color(0.42, 0.3, 0.2, 1), 0.95)
	var stripe := TownParts.material(Color(0.7, 0.36, 0.24, 1), 0.9)
	for i in 5:
		var angle := TAU * float(i) / 5.0 + 0.2
		var at := centre + Vector2(cos(angle), sin(angle)) * 27.0
		TownParts.cylinder(
			self, "BriarbankHay", Vector3(at.x, 0.45, at.y),
			0.42, 0.42, 0.9, hay, Vector3.ZERO, 8
		)
	var boarded := centre + Vector2(18.0, -8.0)
	TownParts.box(self, "CakeCrate", Vector3(boarded.x, 0.4, boarded.y), Vector3(2.2, 0.8, 1.4), crate)
	for i in 3:
		TownParts.box(
			self, "QuarantineBoard",
			Vector3(boarded.x - 0.7 + float(i) * 0.7, 0.85, boarded.y - 0.3),
			Vector3(0.18, 0.08, 1.5), stripe
		)


## A safe position in `village_kind` for map fast travel. Falls back to a clear
## point south of the village centre if the map asks before the village exists.
static func arrival_for(village_kind: StringName) -> Vector3:
	if _arrivals.has(village_kind):
		return _arrivals[village_kind]
	for definition in VILLAGES:
		if definition["kind"] == village_kind:
			var centre: Vector2 = definition["centre"]
			return Vector3(centre.x, 0.2, centre.y + 12.0)
	return Vector3.ZERO


## The Old Adit: a rock mound beside the north road with a dark mouth. The
## walk-through volume is an `AreaGate` with `interior = true`, so leaving the
## cave returns the player to the road instead of a fixed spawn.
func _cave_mouth() -> void:
	_clear.append(Vector3(CAVE_MOUTH.x, 9.0, CAVE_MOUTH.y))
	var stone := TownParts.material(Color(0.4, 0.39, 0.37, 1), 0.97)
	var dark := TownParts.material(Color(0.03, 0.03, 0.035, 1), 1.0)
	var moss := TownParts.material(Color(0.26, 0.34, 0.2, 1), 0.98)

	# A low mound with a squared-off south face, so the mouth reads from the road.
	TownParts.box(
		self, "CaveMound", Vector3(CAVE_MOUTH.x, 1.5, CAVE_MOUTH.y - 2.2),
		Vector3(10.0, 3.0, 7.0), stone
	)
	TownParts.collision(self, Vector3(10.0, 3.0, 7.0), Vector3(CAVE_MOUTH.x, 1.5, CAVE_MOUTH.y - 2.2))
	# The opening is a black slab just in front of the mound face.
	TownParts.box(
		self, "CaveOpening", Vector3(CAVE_MOUTH.x, 1.3, CAVE_MOUTH.y + 1.33),
		Vector3(2.4, 2.4, 0.12), dark
	)
	# Rock shoulders and mossy posts frame the entrance.
	for side in [-1.0, 1.0]:
		TownParts.sphere(
			self, "CaveShoulder",
			Vector3(CAVE_MOUTH.x + side * 2.5, 1.2, CAVE_MOUTH.y + 0.9),
			1.3, 2.4, stone
		)
		TownParts.cylinder(
			self, "CavePost", Vector3(CAVE_MOUTH.x + side * 1.3, 1.2, CAVE_MOUTH.y + 1.2),
			0.22, 0.3, 2.4, moss, Vector3.ZERO, 6
		)
	for i in 5:
		var angle := TAU * float(i) / 5.0
		TownParts.sphere(
			self, "CaveRubble%d" % i,
			Vector3(
				CAVE_MOUTH.x + cos(angle) * 4.0, 0.45,
				CAVE_MOUTH.y + 1.6 + sin(angle) * 1.1
			),
			0.55, 0.9, stone
		)

	var label := Label3D.new()
	label.name = "CaveSign"
	label.text = "The Old Adit"
	label.position = Vector3(CAVE_MOUTH.x, 3.1, CAVE_MOUTH.y + 1.42)
	label.font_size = 44
	label.pixel_size = 0.0038
	label.outline_size = 12
	label.modulate = Color(0.86, 0.83, 0.74, 1)
	label.outline_modulate = Color(0.08, 0.07, 0.06, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "CaveGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", CAVE_SCENE)
	gate.set("interior", true)
	gate.position = Vector3(CAVE_MOUTH.x, 1.2, CAVE_MOUTH.y + 2.4)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.6, 1.4)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


## The way down to the Spider Mother's lair, under the old cottages.
##
## Her old standing spot was an open patch of grass south of the ruined houses.
## It is still a patch of grass; it now has a stone arch and a short flight of
## steps in it. The town's ground is one solid slab, so the stair cannot truly be
## dug into it: the arch stands at ground level and the gate at its mouth carries
## the player into the lair, which is the part that is actually underground.
##
## Webbing on the lintel is the only sign of who lives below. Anyone who has met
## her will recognise it; anyone who has not will still know the stair is not
## empty.
func _spider_stair() -> void:
	_clear.append(Vector3(LAIR_STAIR.x, 8.0, LAIR_STAIR.y))
	_clear.append(Vector3(LAIR_STAIR.x, 8.0, LAIR_STAIR.y + 3.0))
	var stone := TownParts.material(Color(0.36, 0.34, 0.35, 1), 0.98)
	var stone_dark := TownParts.material(Color(0.23, 0.22, 0.24, 1), 1.0)
	var dark := TownParts.material(Color(0.015, 0.015, 0.02, 1), 1.0)
	var lantern := TownParts.material(Color(0.66, 0.6, 0.86, 1), 0.5, 2.0)
	var web := TownParts.material(Color(0.86, 0.84, 0.9, 0.85), 0.95)
	web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	web.cull_mode = BaseMaterial3D.CULL_DISABLED

	var base := Vector3(LAIR_STAIR.x, 0.0, LAIR_STAIR.y)

	# The mound the stair runs into: low, wide, and set back so the arch reads
	# against dark stone instead of open sky.
	TownParts.box(
		self, "LairMound", base + Vector3(0, 1.5, -2.6),
		Vector3(8.4, 3.0, 5.2), stone_dark
	)
	TownParts.collision(self, Vector3(8.4, 3.0, 5.2), base + Vector3(0, 1.5, -2.6))

	# Two pillars and a lintel frame a black opening.
	for side in [-1.0, 1.0]:
		TownParts.box(
			self, "LairPillar", base + Vector3(side * 1.85, 1.35, 0.0),
			Vector3(0.7, 2.7, 0.9), stone
		)
		TownParts.collision(self, Vector3(0.7, 2.7, 0.9), base + Vector3(side * 1.85, 1.35, 0.0))
	TownParts.box(
		self, "LairLintel", base + Vector3(0, 2.62, 0.0),
		Vector3(4.4, 0.5, 1.0), stone
	)
	TownParts.collision(self, Vector3(4.4, 0.5, 1.0), base + Vector3(0, 2.62, 0.0))
	TownParts.box(
		self, "LairOpening", base + Vector3(0, 1.35, -0.28),
		Vector3(3.0, 2.7, 0.16), dark
	)

	# Three shallow steps up to the threshold, so the arch is entered rather than
	# stepped over. Each one is solid, so the player walks up it normally.
	for step in 3:
		var rise := 0.12 * float(step + 1)
		var depth := 0.55
		var at := base + Vector3(0, rise * 0.5, 1.45 - float(step) * depth)
		TownParts.box(
			self, "LairStep%d" % step, at, Vector3(3.4, rise, depth + 0.08), stone
		)
		TownParts.collision(self, Vector3(3.4, rise, depth + 0.08), at)

	# Lanterns on the pillars. Violet, so the light on the grass is not daylight.
	for side in [-1.0, 1.0]:
		TownParts.box(
			self, "LairLamp", base + Vector3(side * 1.85, 1.9, 0.42),
			Vector3(0.24, 0.34, 0.24), lantern
		)
		var glow := OmniLight3D.new()
		glow.name = "LairLampLight"
		glow.position = base + Vector3(side * 1.85, 1.9, 0.5)
		glow.light_color = Color(0.66, 0.58, 0.92, 1)
		glow.light_energy = 0.85
		glow.omni_range = 5.5
		glow.shadow_enabled = false
		add_child(glow)

	# Webbing across the lintel and down one pillar. Thin boxes, not a shader.
	for i in 5:
		var strand := TownParts.box(
			self, "LairWeb%d" % i,
			base + Vector3(-1.7 + float(i) * 0.85, 2.1 - float(i % 2) * 0.55, 0.52),
			Vector3(0.03, 1.5, 0.03), web
		)
		strand.rotation = Vector3(0.0, 0.0, deg_to_rad(-22.0 + float(i) * 9.0))

	var label := Label3D.new()
	label.name = "LairSign"
	label.text = "The Webbed Stair"
	label.position = base + Vector3(0, 3.05, 0.2)
	label.font_size = 40
	label.pixel_size = 0.0038
	label.outline_size = 12
	label.modulate = Color(0.84, 0.8, 0.88, 1)
	label.outline_modulate = Color(0.06, 0.05, 0.08, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "LairGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", LAIR_SCENE)
	gate.set("interior", true)
	gate.position = base + Vector3(0, 1.2, 0.1)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 2.6, 1.0)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)

	# A second descent beside the stair. It is an interactable stone rather than
	# another Area3D, so the two entrances cannot fire at once. The old LairGate
	# stays exactly where it is; the rework of the lair can retire it later.
	var below := StaticBody3D.new()
	below.name = "WebBelowGate"
	below.position = base + Vector3(3.1, 0.0, 1.1)
	below.set_script(WEB_BELOW_GATE_SCRIPT)
	add_child(below)


## The second way underground: a split in the rock out past the old cottages.
##
## The Old Adit is a mine and stays a mine. This cleft is the wild rock, and the
## cave behind it is different every time the player steps in. One entrance, one
## gate, no new system: the generator does the rest.
func _wild_cave_mouth() -> void:
	_clear.append(Vector3(WILD_CAVE_MOUTH.x, 9.0, WILD_CAVE_MOUTH.y))
	var stone := TownParts.material(Color(0.33, 0.33, 0.35, 1), 0.98)
	var stone_dark := TownParts.material(Color(0.21, 0.21, 0.24, 1), 1.0)
	var dark := TownParts.material(Color(0.01, 0.012, 0.016, 1), 1.0)
	var cold := TownParts.material(Color(0.62, 0.78, 0.86, 1), 0.5, 1.8)

	var base := Vector3(WILD_CAVE_MOUTH.x, 0.0, WILD_CAVE_MOUTH.y)

	# A low outcrop with a split down the middle, so it does not read as a door.
	TownParts.box(
		self, "WildCaveMound", base + Vector3(0, 2.1, -2.6),
		Vector3(9.0, 4.2, 6.0), stone_dark
	)
	TownParts.collision(self, Vector3(9.0, 4.2, 6.0), base + Vector3(0, 2.1, -2.6))
	TownParts.box(
		self, "WildCaveCrack", base + Vector3(0, 1.4, 0.22),
		Vector3(1.5, 2.8, 0.12), dark
	)
	# Two leaning jaws frame the crack; the mesh may rotate, the collider stays
	# axis-aligned because that is all TownParts makes.
	var jaw_left := TownParts.box(
		self, "WildCaveJawL", base + Vector3(-1.8, 1.9, 0.4),
		Vector3(1.5, 3.8, 1.1), stone
	)
	jaw_left.rotation = Vector3(0.0, 0.0, deg_to_rad(9.0))
	TownParts.collision(self, Vector3(1.7, 3.6, 1.2), base + Vector3(-1.8, 1.8, 0.4))
	var jaw_right := TownParts.box(
		self, "WildCaveJawR", base + Vector3(1.8, 2.0, 0.35),
		Vector3(1.4, 4.0, 1.1), stone
	)
	jaw_right.rotation = Vector3(0.0, 0.0, deg_to_rad(-11.0))
	TownParts.collision(self, Vector3(1.6, 3.8, 1.2), base + Vector3(1.8, 1.9, 0.35))

	for i in 6:
		var angle := TAU * float(i) / 6.0
		TownParts.sphere(
			self, "WildCaveRubble%d" % i,
			base + Vector3(cos(angle) * 3.4, 0.4, 0.8 + sin(angle) * 1.4),
			0.5, 0.85, stone
		)

	# Cold light, unlike the warm lantern by the mine: this cave is not worked.
	for side in [-1.0, 1.0]:
		TownParts.box(
			self, "WildCaveLamp", base + Vector3(side * 2.4, 1.7, 1.15),
			Vector3(0.2, 0.3, 0.2), cold
		)
		var glow := OmniLight3D.new()
		glow.name = "WildCaveLight"
		glow.position = base + Vector3(side * 2.4, 1.7, 1.25)
		glow.light_color = Color(0.62, 0.78, 0.9, 1)
		glow.light_energy = 0.8
		glow.omni_range = 6.0
		glow.shadow_enabled = false
		add_child(glow)

	var label := Label3D.new()
	label.name = "WildCaveSign"
	label.text = "The Breathing Cleft"
	label.position = base + Vector3(0, 4.35, 0.5)
	label.font_size = 42
	label.pixel_size = 0.0038
	label.outline_size = 12
	label.modulate = Color(0.82, 0.86, 0.88, 1)
	label.outline_modulate = Color(0.06, 0.07, 0.08, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "WildCaveGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", WILD_CAVE_SCENE)
	gate.set("interior", true)
	gate.position = base + Vector3(0, 1.2, 0.9)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 2.4, 0.9)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


## The Myceliad's door: a low ring of pale fungus around a dark sink, out past the
## old settlement. Unlike the silk stair, this is not hidden — the Guardian's
## chamber is a mid-game place, and the roots have been calling attention to
## themselves for a while.
func _guardian_sinkhole() -> void:
	_clear.append(Vector3(GUARDIAN_SINK.x, 9.0, GUARDIAN_SINK.y))
	_clear.append(Vector3(GUARDIAN_SINK.x, 9.0, GUARDIAN_SINK.y + 4.0))

	var soil := TownParts.material(Color(0.24, 0.19, 0.14, 1), 1.0)
	var stone := TownParts.material(Color(0.3, 0.29, 0.3, 1), 0.98)
	var stem := TownParts.material(Color(0.8, 0.76, 0.64, 1), 0.92)
	var cap := TownParts.material(Color(0.44, 0.6, 0.34, 1), 0.9)
	var glow := TownParts.material(Color(0.62, 0.95, 0.5, 1), 0.4, 2.0)
	var dark := TownParts.material(Color(0.02, 0.025, 0.02, 1), 1.0)

	var base := Vector3(GUARDIAN_SINK.x, 0.0, GUARDIAN_SINK.y)

	# A shallow mound with a mouth in it.
	TownParts.sphere(
		self, "SinkMound", base + Vector3(0, 0.15, -0.4), 4.2, 1.4, soil
	)
	TownParts.sphere(
		self, "SinkMouth", base + Vector3(0, 0.55, 0.9), 1.7, 0.55, dark
	)

	# A ring of pale caps leaning towards the hole.
	for i in 7:
		var angle := TAU * float(i) / 7.0
		var at := base + Vector3(cos(angle) * 3.0, 0.0, sin(angle) * 3.0 + 0.4)
		TownParts.cylinder(
			self, "SinkStem%d" % i, at + Vector3(0, 0.55, 0),
			0.12, 0.16, 1.1, stem, Vector3.ZERO, 8
		)
		var dome := TownParts.sphere(
			self, "SinkCap%d" % i, at + Vector3(0, 1.15, 0),
			0.5, 0.24, cap
		)
		dome.scale = Vector3(1.0, 0.5, 1.0)

	for i in 5:
		var angle := TAU * float(i) / 5.0 + 0.6
		TownParts.sphere(
			self, "SinkSpore%d" % i,
			base + Vector3(cos(angle) * 1.9, 0.25, sin(angle) * 1.9 + 0.6),
			0.09, 0.2, glow
		)

	var light := OmniLight3D.new()
	light.name = "SinkLight"
	light.position = base + Vector3(0, 1.6, 1.0)
	light.light_color = Color(0.62, 0.95, 0.55, 1)
	light.light_energy = 1.0
	light.omni_range = 9.0
	light.shadow_enabled = false
	add_child(light)

	var label := Label3D.new()
	label.name = "SinkSign"
	label.text = "The Breathing Sink"
	label.position = base + Vector3(0, 2.6, 2.0)
	label.font_size = 34
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = Color(0.78, 0.94, 0.68, 1)
	label.outline_modulate = Color(0.04, 0.07, 0.03, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "GuardianGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", GUARDIAN_SCENE)
	gate.set("interior", true)
	gate.position = base + Vector3(0, 1.1, 1.9)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.4, 1.2)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


## A bone arch far east of the town. The meadow behind it is the only source of
## `item.bone_shard`, which the forge turns into the bone recipes.
func _bone_meadow() -> void:
	_clear.append(Vector3(BONE_MEADOW.x, 9.0, BONE_MEADOW.y))
	var bone := TownParts.material(Color(0.86, 0.84, 0.75, 1), 0.9)
	var bone_dark := TownParts.material(Color(0.62, 0.59, 0.5, 1), 0.95)
	var base := Vector3(BONE_MEADOW.x, 0.0, BONE_MEADOW.y)

	for side in [-1.0, 1.0]:
		TownParts.cylinder(
			self, "MeadowPost", base + Vector3(side * 2.0, 1.6, 0.0),
			0.22, 0.3, 3.2, bone, Vector3(0, 0, side * deg_to_rad(6.0)), 8
		)
	TownParts.box(
		self, "MeadowLintel", base + Vector3(0, 3.2, 0.0),
		Vector3(4.6, 0.36, 0.36), bone
	)

	for i in 5:
		var angle := TAU * float(i) / 5.0 + 0.4
		TownParts.sphere(
			self, "MeadowSkull%d" % i,
			base + Vector3(cos(angle) * 3.4, 0.18, sin(angle) * 3.4),
			0.22, 0.3, bone_dark
		)

	var label := Label3D.new()
	label.name = "MeadowGateSign"
	label.text = "The Bone Meadow"
	label.position = base + Vector3(0, 3.7, 0.3)
	label.font_size = 36
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = Color(0.96, 0.93, 0.84, 1)
	label.outline_modulate = Color(0.1, 0.09, 0.07, 1)
	add_child(label)

	var gate := Area3D.new()
	gate.name = "BoneMeadowGate"
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_script(GATE_SCRIPT)
	gate.set("target_scene", BONE_MEADOW_SCENE)
	gate.set("interior", true)
	gate.position = base + Vector3(0, 1.1, 0.4)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(3.2, 2.6, 1.2)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)


## A roadside memory beside the cave. The first spell the player can cast is
## Recall, so one stone lives where the player already walks: on the north road
## just outside the Old Adit. Content, not a new system; the stone is a scene.
func _memory_stone() -> void:
	var spot := Vector3(CAVE_MOUTH.x + 6.6, 0.05, CAVE_MOUTH.y + 2.6)
	_clear.append(Vector3(spot.x, 6.0, spot.z))

	var stone := MEMORY_STONE_SCENE.instantiate()
	stone.name = "CaveMemoryStone"
	stone.position = spot
	stone.set("memory_title", "The Nail Count")
	stone.set(
		"memory_text",
		"A miner stood here at the end of a shift, counting the nails in his"
		+ " palm because he could not remember whether he had already been paid."
		+ "\n\nThe count came to nine. The tenth nail was in his boot."
	)
	add_child(stone)


## One silk memory in the town itself: Thread Sight should make the player
## revisit places they already walked. It sits beside the Names stone, on ground
## the `_clear` list already keeps free of trees.
func _thread_treasure() -> void:
	_clear.append(Vector3(22.0, 6.0, -62.0))
	var cache := ThreadCache.new()
	cache.name = "TownSilkCache"
	cache.save_id = &"town.cache.names"
	cache.memory_title = "Under the Doorstep"
	cache.memory_lines = PackedStringArray(
		[
			"Someone turned a gravestone face down and called it a doorstep.",
			"Lirael remembered the name on it. The remembering is what is left.",
			"The silk under this town is older than the town. It was here before the first door was cut.",
		]
	)
	add_child(cache)
	cache.position = Vector3(22.0, 0.05, -62.0)


## Four quiet stones away from the roads. Each keeps a memory and pays a small
## permanent favour the first time it is recalled, so exploring the edges of the
## Hollow is worth more than the view. Contents, not a new system: one scene.
func _hidden_memories() -> void:
	_add_hidden_memory(
		"HiddenMemoryMill",
		Vector2(-62.0, -12.0),
		"The Mill That Wasn't",
		"A mill stood here for eleven years and ground nothing. The stone was"
		+ " already too heavy to move, so the town called it a mill and used it"
		+ " to keep the rain off meetings.\n\nThe wheel is gone. The meetings continue.",
		{},
		{"reward_silk": 10.0, "reward_flag": &"memory.mill"}
	)
	_add_hidden_memory(
		"HiddenMemoryFerry",
		Vector2(-70.0, 44.0),
		"The Ferryman's Rope",
		"There was never a river here wide enough for a ferry. The ferryman"
		+ " waited anyway, and every so often someone paid him to be waited for."
		+ "\n\nHe left the rope. It is still tied to the same post.",
		{},
		{
			"reward_item": &"item.health_potion",
			"reward_amount": 1,
			"reward_flag": &"memory.ferry",
		}
	)
	_add_hidden_memory(
		"HiddenMemorySwarm",
		Vector2(66.0, -26.0),
		"The First Swarm",
		"The Hive Tower's first swarm arrived before the tower did. The"
		+ " beekeepers built around the place the bees had already chosen, and"
		+ " the walls grew crooked to keep out of their way.\n\nOne tooth was"
		+ " offered that day. It is still holding something.",
		{},
		{"reward_anchoring": 1, "reward_flag": &"memory.swarm"}
	)
	_add_hidden_memory(
		"HiddenMemoryNames",
		Vector2(18.0, -58.0),
		"The Names on the Stones",
		"The old settlement's stones were reused, face down, for the town's"
		+ " first doorsteps. Every generation since has walked over somebody's"
		+ " name without knowing it.\n\nThe stone remembers being a doorstep.",
		{},
		{
			"reward_item": &"item.gemstone",
			"reward_amount": 1,
			"reward_flag": &"memory.names",
		}
	)


## One hidden stone. `extra` and `rewards` are applied before the node enters
## the tree so the scene's exported fields are the only source of truth.
func _add_hidden_memory(
	node_name: String,
	at: Vector2,
	title: String,
	text: String,
	extra: Dictionary,
	rewards: Dictionary
) -> void:
	_clear.append(Vector3(at.x, 6.0, at.y))
	var stone := MEMORY_STONE_SCENE.instantiate()
	stone.name = node_name
	stone.position = Vector3(at.x, 0.05, at.y)
	stone.set("memory_title", title)
	stone.set("memory_text", text)
	for key in extra:
		stone.set(key, extra[key])
	for key in rewards:
		stone.set(key, rewards[key])
	add_child(stone)


## The two outlying villages keep their own stories: one well and two hidden
## memories each, so leaving the Hollow is worth more than the view. Content,
## not a new system; placed after `_villages()` so their `_clear` circles are
## already registered.
## Fern walks the main street and Eli keeps to the market. They only speak to
## each other when they happen to meet, so Eli's day placement sits on Fern's
## route and a second, evening placement covers the grammar lesson. Both are
## ordinary villagers - the chatter itself is a non-blocking pair of bubbles.
func _npc_pair_chatter() -> void:
	var villagers := get_parent().get_node_or_null("Villagers")
	if villagers == null:
		return
	var fern := villagers.get_node_or_null("Fern") as Node3D
	var day_eli := villagers.get_node_or_null("LittleEliMarket") as Node3D
	if fern == null or day_eli == null:
		return

	var evening_eli := NPC_BASE_SCENE.instantiate() as Node3D
	evening_eli.name = "LittleEliEvening"
	evening_eli.position = Vector3(12.0, 0.05, -1.0)
	evening_eli.set("npc_name", "Little Eli")
	evening_eli.set("role", "Child")
	evening_eli.set("sprite_frames", ELI_FRAMES)
	evening_eli.set("model_scale", 0.72)
	evening_eli.set("wander", true)
	evening_eli.set("wander_radius", 2.2)
	evening_eli.set("wander_center", Vector3(12.0, 0.05, -1.0))
	evening_eli.set("walk_speed", 0.8)
	evening_eli.set("scheduled", true)
	evening_eli.set("active_from_hour", 18)
	evening_eli.set("active_to_hour", 21)
	villagers.add_child(evening_eli)

	var chatter := PAIR_CHATTER_SCRIPT.new()
	chatter.name = "FernEliChatter"
	villagers.add_child(chatter)
	chatter.setup(fern, day_eli, evening_eli)


func _village_lore() -> void:
	# Briarbank, on the outer southern route.
	_village_well(
		"BriarbankWell",
		Vector2(-232.0, 258.0),
		"The Guild Well",
		PackedStringArray(
			[
				"The water is sweet and a little floury. The guild says that is the pipe, not the cake.",
				"Two marks on every crate: one for the beast, one for the debt. Drink from the well and somebody will tell you which mark you forgot.",
				"After the catastrophe the well was the only thing in Briarbank nobody tried to sell.",
			]
		),
		{"reward_item": &"item.cabbage", "reward_amount": 2, "reward_flag": &"well.briarbank"}
	)
	_add_hidden_memory(
		"HiddenMemoryBriarbankCrate",
		Vector2(-258.0, 268.0),
		"The Unclaimed Crate",
		"A cake crate was carried past the quarantine line and set down here,"
		+ " still sealed. The guild mark on it names no buyer.\n\nSomebody kept"
		+ " bringing it back every spring until the road to Mycelgrove opened.",
		{},
		{
			"reward_item": &"item.sporebread",
			"reward_amount": 2,
			"reward_flag": &"memory.briarbank_crate",
		}
	)

	# Redmere, in the eastern bone country.
	_village_well(
		"RedmereWell",
		Vector2(312.0, -244.0),
		"The Boundary Well",
		PackedStringArray(
			[
				"The water tastes of stone and a little iron. The bone country does not hide its dead.",
				"A Peacekeeper once stood here for a winter without speaking. When they left, the boundary had moved three steps west and nobody had heard them walk.",
				"Do not drink after dusk. The dead hold the edge then, and they do not like being swallowed.",
			]
		),
		{"reward_item": &"item.bone_shard", "reward_amount": 2, "reward_flag": &"well.redmere"}
	)
	_add_hidden_memory(
		"HiddenMemoryRedmereBone",
		Vector2(340.0, -270.0),
		"What the Bone Remembers",
		"A rib of pale growth stands in the tree line. Press an ear to it and the whole"
		+ " boundary hums, not with voices but with the shape of a promise being kept."
		+ "\n\nThe Peacekeepers never explain what they are keeping out. They only say"
		+ " that a boundary is a place to meet before it becomes a wall.",
		{},
		{"reward_item": &"item.bone_shard", "reward_amount": 2, "reward_flag": &"memory.redmere_bone"}
	)

	# Ashfall, in the northern bog.
	_village_well(
		"AshfallWell",
		Vector2(12.0, -294.0),
		"The Bog Well",
		PackedStringArray(
			[
				"The water here is brown and honest. The bog does not pretend to be a river.",
				"Ashfall's first winter, the well froze from the bottom up. The bucket came up warm.",
				"Nobody drinks from it now. It is still the first place anyone looks when something is missing.",
			]
		),
		{"reward_silk": 10.0, "reward_flag": &"well.ashfall"}
	)
	_add_hidden_memory(
		"HiddenMemoryAshfallCount",
		Vector2(-6.0, -276.0),
		"The Flake Count",
		"Ashfall counts the flakes that fall before the thaw. The number is kept on the"
		+ " chapel door in chalk, and every year it is one more than the year before."
		+ "\n\nOne flake never lands. It is the one the count is for.",
		{},
		{"reward_silk": 8.0, "reward_flag": &"memory.ashfall_flake"}
	)
	_add_hidden_memory(
		"HiddenMemoryAshfallLantern",
		Vector2(42.0, -326.0),
		"The Cold Lantern",
		"A cold violet lantern hangs at the edge of the green. It was lit for a"
		+ " reed-cutter who went out at dusk and came back at dawn, every time,"
		+ " until the one time she did not.\n\nIt is not grief. It is a schedule"
		+ " that has not been told to stop.",
		{},
		{
			"reward_item": &"item.honey",
			"reward_amount": 1,
			"reward_flag": &"memory.ashfall_lantern",
		}
	)

	# Thornridge, in the eastern rock hills.
	_village_well(
		"ThornridgeWell",
		Vector2(339.0, 23.0),
		"The Gully Well",
		PackedStringArray(
			[
				"The gully takes the rain and gives back a well. The stonecutters call that a fair trade.",
				"A stone went missing from the bridge the year the well was dug. Nobody carried it far.",
				"The well is deepest on the side that faces the peaks. So is the bridge.",
			]
		),
		{
			"reward_item": &"item.stone",
			"reward_amount": 3,
			"reward_flag": &"well.thornridge",
		}
	)
	_add_hidden_memory(
		"HiddenMemoryThornBridge",
		Vector2(290.0, 60.0),
		"The Bridge Debt",
		"The low bridge was built from seven stones. The quarry remembers cutting six."
		+ "\n\nEvery spring the bridge loses one stone and gets it back by autumn."
		+ " The debt is not the stone. It is the seventh.",
		{},
		{
			"reward_item": &"item.gemstone",
			"reward_amount": 1,
			"reward_flag": &"memory.thorn_bridge",
		}
	)
	_add_hidden_memory(
		"HiddenMemoryThornQuarry",
		Vector2(360.0, 52.0),
		"The Quarry Echo",
		"The quarry answers a beat late. The stonecutters use it as a clock,"
		+ " and the ones who work alone learn to stop when the echo does."
		+ "\n\nThe echo has never once answered a question.",
		{},
		{"reward_silk": 8.0, "reward_flag": &"memory.thorn_quarry"}
	)


## One village well. The node builds its own light and collision; this only
## places it and hands it the writing.
func _village_well(
	node_name: String,
	at: Vector2,
	title: String,
	lines: PackedStringArray,
	rewards: Dictionary
) -> void:
	_clear.append(Vector3(at.x, 10.0, at.y))
	var well := LORE_WELL_SCENE.instantiate()
	well.name = node_name
	well.position = Vector3(at.x, 0.05, at.y)
	well.set("well_title", title)
	well.set("lines", lines)
	for key in rewards:
		well.set(key, rewards[key])
	add_child(well)


## Signposts where the north and east roads leave the Hollow. The distances are
## read from `VILLAGES`, so moving a village or renaming it updates the signs.
func _road_signs() -> void:
	var north := Vector2(7.0, -108.0)
	var east := Vector2(108.0, 19.0)
	_clear.append(Vector3(north.x, 4.0, north.y))
	_clear.append(Vector3(east.x, 4.0, east.y))
	_prop(TownProp.Kind.SIGNPOST, north, {
		"text": _road_sign_text(north),
		"size": Vector3(2.1, 0.95, 0.0),
		"facing_degrees": 0.0,
	})
	_prop(TownProp.Kind.SIGNPOST, east, {
		"text": _road_sign_text(east),
		"size": Vector3(2.1, 0.95, 0.0),
		"facing_degrees": -90.0,
	})


func _road_sign_text(from: Vector2) -> String:
	var lines := PackedStringArray()
	for definition in VILLAGES:
		var centre: Vector2 = definition["centre"]
		var metres := int(roundf(from.distance_to(centre)))
		lines.append("%s  %d m" % [definition["name"], metres])
	return "\n".join(lines)


## Thatch's apiary: the bee yard on the open ground east of the Hive Tower.
##
## The tower is where the honey is stored, weighed and sold; the apiary is where
## the bees live. A player can check the hives once each game day and take one
## existing Hollow Honey item. Its saveable interaction preserves the daily
## limit across reloads.
## The Keepers' fine box, on the market square. It is the consequence of the
## crime sandbox: killing a villager puts a price on Rowan, and this is where it
## is paid. No guard map or jail is added.
func _keeper_fine_box() -> void:
	_clear.append(Vector3(9.0, 2.0, -6.5))
	var box := KEEPER_FINE_SCRIPT.new() as StaticBody3D
	box.name = "KeeperFineBox"
	box.position = Vector3(9.0, 0.0, -6.5)
	add_child(box)


## Faction standing board, chapel altar for vows, and the hitching-post horse.
func _sandbox_places() -> void:
	_clear.append(Vector3(11.0, 2.0, -10.0))
	var board := FACTION_BOARD_SCRIPT.new() as StaticBody3D
	board.name = "FactionBoard"
	board.position = Vector3(11.0, 0.0, -10.0)
	board.rotation.y = PI
	add_child(board)

	_clear.append(Vector3(-12.0, 2.0, -6.0))
	var altar := MARRIAGE_ALTAR_SCRIPT.new() as StaticBody3D
	altar.name = "MarriageAltar"
	altar.position = Vector3(-12.0, 0.0, -6.0)
	add_child(altar)

	_clear.append(Vector3(4.5, 2.5, 12.0))
	var horse := HORSE_SCRIPT.new() as StaticBody3D
	horse.name = "HitchingHorse"
	horse.position = Vector3(4.5, 0.0, 12.0)
	horse.rotation.y = -PI * 0.5
	add_child(horse)


## The sandbox's first property: a small storehouse for sale at the east edge of
## the market. Before it is bought the shelves give no prompt; after, they use
## the shipped cart-storage panel.
func _old_storehouse() -> void:
	var at := Vector3(15.5, 0.0, 8.0)
	_clear.append(Vector3(at.x, 3.0, at.z))
	var timber := TownParts.material(Color(0.4, 0.28, 0.16, 1), 0.9)
	var roof := TownParts.material(Color(0.27, 0.22, 0.17, 1), 0.95)

	TownParts.box(self, "StorehouseBack", Vector3(at.x, 1.3, at.z + 1.2),
		Vector3(3.0, 2.6, 0.2), timber)
	TownParts.collision(self, Vector3(3.0, 2.6, 0.2), Vector3(at.x, 1.3, at.z + 1.2))
	for side_value in [-1.0, 1.0]:
		var side: float = float(side_value)
		TownParts.box(self, "StorehouseSide", Vector3(at.x + side * 1.5, 1.3, at.z),
			Vector3(0.2, 2.6, 2.4), timber)
		TownParts.collision(self, Vector3(0.2, 2.6, 2.4), Vector3(at.x + side * 1.5, 1.3, at.z))
	TownParts.box(self, "StorehouseRoof", Vector3(at.x, 2.7, at.z),
		Vector3(3.4, 0.18, 2.8), roof)

	var storage := OWNED_STORAGE_SCRIPT.new() as StaticBody3D
	storage.name = "OldStorehouseStorage"
	storage.position = Vector3(at.x, 0.0, at.z - 0.7)
	storage.set("save_id", &"storage.old_storehouse")
	storage.set("storage_label", "Use your storehouse")
	add_child(storage)

	var sign := FOR_SALE_SCRIPT.new() as StaticBody3D
	sign.name = "OldStorehouseSign"
	sign.position = Vector3(at.x - 2.4, 0.0, at.z - 0.9)
	add_child(sign)


## Three market traders the town was missing: a lapidary, a hunter and a river
## fisher. Each is a `VendorCounter` (fixed stock, favor discount) with its own
## villager standing behind it. They are built here instead of editing the
## authored market, so no existing stall, path or save id moves.
const VENDOR_COUNTER_SCENE := preload("res://features/interaction/vendor_counter.tscn")
const VENDOR_NPC_SCENE := preload("res://features/npc/npc.tscn")

const VENDORS: Array[Dictionary] = [
	{
		"table": &"gem",
		"vendor": &"npc.gem_merchant",
		"name": "Ivenna Quartz",
		"role": "Lapidary",
		"title": "Ivenna's Stones",
		"greeting": "Cut stones and raw seams. No teeth, no promises.",
		"at": Vector3(7.6, 0.0, -2.4),
		"lines": [
			"Bring me a seam stone and I will tell you what it wants to be.",
			"Rubies come out of the east hills. Sapphires, the cold cracks.",
		],
		"coat": Color(0.34, 0.24, 0.42),
		"trim": Color(0.72, 0.62, 0.86),
	},
	{
		"table": &"hunter",
		"vendor": &"npc.hunter",
		"name": "Rook Venn",
		"role": "Hunter",
		"title": "Rook's Outfitting",
		"greeting": "Bow, shafts, and a blade for when the bow is empty.",
		"at": Vector3(-8.4, 0.0, -3.2),
		"lines": [
			"Track it first. A bad shot costs more than a lost arrow.",
			"Bone daggers? Quiet. That is the whole point of them.",
		],
		"coat": Color(0.28, 0.3, 0.22),
		"trim": Color(0.55, 0.58, 0.34),
	},
	{
		"table": &"fisher",
		"vendor": &"npc.fisher",
		"name": "Mara Pike",
		"role": "River fisher",
		"title": "Pike's Catch",
		"greeting": "Fresh from the south bend. The deep ones cost more.",
		"at": Vector3(8.8, 0.0, 4.6),
		"lines": [
			"Bellfish ring when they leave the water. You will hear it.",
			"Threadfin only bite when the river is low. Patience.",
		],
		"coat": Color(0.2, 0.32, 0.38),
		"trim": Color(0.5, 0.72, 0.76),
	},
]


func _new_vendors() -> void:
	for vendor in VENDORS:
		var at: Vector3 = vendor["at"]
		_clear.append(Vector3(at.x, 3.0, at.z))

		var counter := VENDOR_COUNTER_SCENE.instantiate() as StaticBody3D
		counter.name = "Vendor_%s" % String(vendor["table"])
		counter.position = at
		counter.rotation.y = PI
		counter.set("table_id", vendor["table"])
		counter.set("vendor_id", vendor["vendor"])
		counter.set("title", vendor["title"])
		counter.set("greeting", vendor["greeting"])
		add_child(counter)

		var keeper := VENDOR_NPC_SCENE.instantiate() as Node3D
		keeper.name = "Keeper_%s" % String(vendor["table"])
		keeper.position = at + Vector3(0.0, 0.05, 0.95)
		keeper.rotation.y = PI
		keeper.set("npc_name", vendor["name"])
		keeper.set("role", vendor["role"])
		keeper.set("greeting_lines", PackedStringArray(vendor["lines"]))
		keeper.set("coat_color", vendor["coat"])
		keeper.set("trim_color", vendor["trim"])
		keeper.set("scheduled", false)
		keeper.set("wander", false)
		add_child(keeper)


## Snow, leaves or pollen, derived from today's season. Added after the static
## merge so the emitter itself is never baked into a mesh.
func _season_dressing() -> void:
	var dressing := SEASON_DRESSING_SCRIPT.new()
	dressing.name = "SeasonDressing"
	add_child(dressing)


## A weathered cabinet at the edge of the grave plot, beside the path that
## comes down from the square. It gives the graveyard something to sneak around
## and a place to disappear when the mist thickens.
func _cemetery_hiding() -> void:
	var at := Vector3(6.5, 0.0, -57.5)
	_clear.append(Vector3(at.x, 3.0, at.z))
	var cabinet := HIDING_SPOT_SCRIPT.new() as StaticBody3D
	cabinet.name = "CemeteryHidingCabinet"
	cabinet.position = at
	cabinet.set("spot_id", &"hiding.cemetery")
	cabinet.set("hide_yaw", -1.2)
	add_child(cabinet)

	# Two Loose Shadows drift among the stones. They are ordinary saveable
	# enemies: killed once, they stay gone. The hiding cabinet is how the player
	# gets to watch one pass without being seen.
	var spots := [
		{"name": "LooseShadowA", "at": Vector3(15.5, 0.05, -61.5), "id": &"enemy.town.cemetery.shadow_a"},
		{"name": "LooseShadowB", "at": Vector3(9.0, 0.05, -59.0), "id": &"enemy.town.cemetery.shadow_b"},
	]
	for spot in spots:
		var shadow := LOOSE_SHADOW_SCENE.instantiate() as Node3D
		shadow.name = String(spot["name"])
		shadow.position = spot["at"]
		shadow.set("save_id", spot["id"])
		add_child(shadow)

	# A dread volume over the graves. While the player stands in it, a fog surge
	# summons faster, drains harder, and sends Loose Shadows instead of Guests.
	var dread := CEMETERY_DREAD_SCRIPT.new() as Area3D
	dread.name = "CemeteryDread"
	dread.position = Vector3(13.0, 0.9, -60.0)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 13.0
	shape.shape = sphere
	dread.add_child(shape)
	add_child(dread)


func _apiary() -> void:
	var at := APIARY
	_clear.append(Vector3(at.x, 9.0, at.y))

	# A trodden spur from the tower door to the gate. `_path` registers it as a
	# road, so the verge flowers grow along it with every other lane.
	_path(
		"PathToApiary",
		[Vector2(62.4, -40.6), Vector2(63.9, -41.6), Vector2(65.3, -42.4)],
		1.3
	)

	var timber := TownParts.material(Color(0.44, 0.32, 0.19, 1), 0.9)
	var pale := TownParts.material(Color(0.78, 0.65, 0.4, 1), 0.88)
	var wicker := TownParts.material(Color(0.87, 0.75, 0.45, 1), 0.95)
	var dark := TownParts.material(Color(0.16, 0.12, 0.08, 1), 0.98)
	var stone := TownParts.material(Color(0.53, 0.51, 0.47, 1), 0.96)
	var honey := TownParts.material(Color(0.86, 0.6, 0.16, 1), 0.45, 0.9)
	var water := TownParts.material(Color(0.28, 0.45, 0.47, 0.8), 0.3)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var yard := Node3D.new()
	yard.name = "ThatchsApiary"
	# Everything inside the yard is written in local metres around this origin, so
	# the origin itself has to stand on the chosen spot before anything is built.
	yard.position = Vector3(at.x, 0.0, at.y)
	add_child(yard)
	var harvest := StaticBody3D.new()
	harvest.name = "CheckTheHives"
	harvest.set_script(APIARY_HARVEST_SCRIPT)
	harvest.position = Vector3(-3.1, 0.0, 0.0)
	yard.add_child(harvest)

	# The path through the bees leads to the flowering groves and the two
	# flying bosses. It is a separate place from the caves.
	var grove_gate := StaticBody3D.new()
	grove_gate.name = "BeeGroveGate"
	grove_gate.position = Vector3(3.0, 0.0, -1.6)
	grove_gate.set_script(WEB_BELOW_GATE_SCRIPT)
	grove_gate.set("target_scene", "res://features/world/bee/bee_groves.tscn")
	grove_gate.set("prompt", "Follow the bees to the flowering groves")
	yard.add_child(grove_gate)
	var half := Vector2(3.5, 3.0)

	# Post-and-rail fence, left open on the west side where the path arrives.
	_apiary_rail(yard, Vector2(-half.x, -half.y), Vector2(half.x, -half.y), timber, pale)
	_apiary_rail(yard, Vector2(half.x, -half.y), Vector2(half.x, half.y), timber, pale)
	_apiary_rail(yard, Vector2(half.x, half.y), Vector2(-half.x, half.y), timber, pale)
	_apiary_rail(yard, Vector2(-half.x, half.y), Vector2(-half.x, 0.7), timber, pale)
	_apiary_rail(yard, Vector2(-half.x, -0.7), Vector2(-half.x, -half.y), timber, pale)

	# Four working hives, all facing the walkway so the entrances read from the
	# gate instead of turning their backs on it.
	for i in 4:
		_bee_hive(
			yard, Vector2(-2.6 + float(i) * 1.75, -2.35), timber, pale, dark, honey
		)

	# Two straw skeps on stone plinths: the older way of keeping a swarm, and a
	# different silhouette from the stacked boxes.
	for i in 2:
		var skep := Vector3(2.75, 0.0, 0.9 + float(i) * 1.15)
		TownParts.box(
			yard, "SkepPlinth", skep + Vector3(0, 0.1, 0), Vector3(0.52, 0.2, 0.52), stone
		)
		TownParts.cylinder(
			yard, "Skep", skep + Vector3(0, 0.4, 0), 0.05, 0.24, 0.4, wicker, Vector3.ZERO, 12
		)
		TownParts.cylinder(
			yard, "SkepBand", skep + Vector3(0, 0.24, 0), 0.253, 0.253, 0.03, pale,
			Vector3.ZERO, 12
		)
		TownParts.box(
			yard, "SkepEntrance", skep + Vector3(0, 0.25, 0.23), Vector3(0.15, 0.05, 0.04),
			dark
		)
		TownParts.collision(yard, Vector3(0.56, 0.66, 0.56), skep + Vector3(0, 0.33, 0))

	# The work table: a smoker, a pair of bellows, a spare frame and a bucket.
	TownParts.box(
		yard, "ApiaryTableTop", Vector3(-2.15, 0.82, 1.6), Vector3(1.4, 0.08, 0.75), pale
	)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			TownParts.box(
				yard, "ApiaryTableLeg",
				Vector3(-2.15 + sx * 0.6, 0.41, 1.6 + sz * 0.3), Vector3(0.08, 0.82, 0.08),
				timber
			)
	TownParts.collision(yard, Vector3(1.5, 0.9, 0.85), Vector3(-2.15, 0.45, 1.6))
	TownParts.cylinder(
		yard, "ApiarySmoker", Vector3(-2.5, 0.96, 1.5), 0.09, 0.13, 0.2, stone, Vector3.ZERO, 10
	)
	TownParts.cylinder(
		yard, "ApiarySmokerLid", Vector3(-2.5, 1.08, 1.5), 0.02, 0.09, 0.06, dark,
		Vector3.ZERO, 10
	)
	TownParts.box(
		yard, "ApiarySmokerSpout", Vector3(-2.4, 1.06, 1.5), Vector3(0.12, 0.04, 0.04), stone
	)
	TownParts.box(
		yard, "ApiaryBellows", Vector3(-1.9, 0.9, 1.55), Vector3(0.3, 0.08, 0.16), timber
	)
	TownParts.box(
		yard, "ApiaryBellowsBoard", Vector3(-1.9, 0.97, 1.55), Vector3(0.28, 0.05, 0.14), dark
	)
	TownParts.box(
		yard, "ApiaryBellowsNose", Vector3(-2.08, 0.9, 1.55), Vector3(0.16, 0.03, 0.03), stone
	)
	TownParts.box(
		yard, "ApiarySpareFrame", Vector3(-2.5, 0.9, 1.9), Vector3(0.36, 0.025, 0.26), pale
	)
	TownParts.cylinder(
		yard, "ApiaryBucket", Vector3(-1.72, 0.9, 1.86), 0.09, 0.08, 0.16, timber,
		Vector3.ZERO, 10
	)

	# A stone water trough. Bees drown in open water, so it holds a few pebbles
	# to stand on as well as a sheet of water.
	TownParts.box(
		yard, "ApiaryTrough", Vector3(1.1, 0.2, 2.35), Vector3(1.1, 0.4, 0.5), stone
	)
	TownParts.box(
		yard, "ApiaryTroughWater", Vector3(1.1, 0.41, 2.35), Vector3(0.96, 0.04, 0.36), water
	)
	for i in 5:
		var off := Vector3(-0.36 + float(i) * 0.18, 0.43, 2.28 + float(i % 2) * 0.11)
		TownParts.sphere(yard, "ApiaryPebble", Vector3(1.1, 0.0, 2.35) + off, 0.05, 0.07, stone)
	TownParts.collision(yard, Vector3(1.2, 0.45, 0.6), Vector3(1.1, 0.22, 2.35))

	# The sign stands outside the fence beside the gate, on the side the spur
	# lane arrives from, so the yard names itself before it is entered and no
	# hive stands between the reader and the board.
	# The post is set behind the board (0.07 m thick against the board's 0.06 m
	# face) so it cannot show a strip down the middle of the painted name.
	TownParts.box(
		yard, "ApiarySignPost", Vector3(-3.9, 0.85, 1.55), Vector3(0.07, 1.7, 0.07),
		timber
	)
	TownParts.box(
		yard, "ApiarySignBoard", Vector3(-3.95, 1.62, 1.55), Vector3(0.06, 0.4, 1.05), pale
	)
	var label := Label3D.new()
	label.name = "ApiarySign"
	label.text = "Thatch's Apiary"
	# The text is rotated onto the board instead of always facing the camera: a
	# billboard wider than the board pokes through it at an angle. It stands proud
	# of the board face so it can never sink into the paint.
	label.position = Vector3(-4.02, 1.62, 1.55)
	label.rotation.y = -PI * 0.5
	label.double_sided = false
	label.font_size = 34
	label.pixel_size = 0.0034
	label.outline_size = 8
	# Dark ink on a cream outline: the board is pale, so pale letters wash out on
	# the sunlit half and only the outline would read.
	label.modulate = Color(0.16, 0.11, 0.06, 1)
	label.outline_modulate = Color(0.94, 0.89, 0.74, 1)
	yard.add_child(label)

	# Bees, as one cheap CPU particle batch. They never sting and never save:
	# they are the difference between a yard of boxes and a yard that is alive.
	var bee_mesh := SphereMesh.new()
	bee_mesh.radius = 0.012
	bee_mesh.height = 0.024
	bee_mesh.radial_segments = 4
	bee_mesh.rings = 2
	var bee_mat := StandardMaterial3D.new()
	bee_mat.albedo_color = Color(1.0, 0.78, 0.22, 1)
	bee_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bee_mesh.material = bee_mat

	var bees := CPUParticles3D.new()
	bees.name = "ApiaryBees"
	bees.mesh = bee_mesh
	bees.amount = 28
	bees.lifetime = 6.0
	bees.lifetime_randomness = 0.6
	bees.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bees.emission_box_extents = Vector3(3.2, 1.1, 2.8)
	bees.direction = Vector3(0, 0, 1)
	bees.spread = 180.0
	bees.initial_velocity_min = 0.15
	bees.initial_velocity_max = 0.55
	bees.gravity = Vector3.ZERO
	bees.scale_amount_min = 0.6
	bees.scale_amount_max = 1.4
	bees.position = Vector3(0, 1.0, -1.3)
	bees.emitting = true
	yard.add_child(bees)

	# A flower bed down the south fence, one colour per drift, so the yard has
	# something for the bees to work and reads as a garden rather than a pen.
	for i in 3:
		_flower_drift(Vector2(at.x - 2.4 + float(i) * 1.5, at.y + 2.6), 0.9)

	TownParts.merge_children(yard)

	# The particle swarm above drifts at random. These bees do a job: they fly to
	# a flower, forage, come back to a hive and go out again. Added after the
	# static merge so `merge_children()` cannot bake the animated meshes away.
	var cycle := BEE_CYCLE_SCRIPT.new()
	cycle.name = "BeeCycle"
	var local_flowers: Array[Vector2] = []
	for p in _flower_points:
		if p.distance_to(at) <= 12.0:
			local_flowers.append(p - at)
	if local_flowers.is_empty():
		local_flowers = [Vector2(-2.4, 2.6), Vector2(-0.9, 2.6), Vector2(0.6, 2.6)]
	cycle.flower_points = local_flowers
	# Four hive entrances on the south run, then the two straw skeps.
	cycle.hive_points = [
		Vector3(-2.6, 0.48, -2.115),
		Vector3(-0.85, 0.48, -2.115),
		Vector3(0.9, 0.48, -2.115),
		Vector3(2.65, 0.48, -2.115),
		Vector3(2.75, 0.42, 1.35),
		Vector3(2.75, 0.42, 2.5),
	]
	yard.add_child(cycle)


## One straight run of post-and-rail fence, with one cheap collision box along it.
## The run must be axis-aligned: `TownParts.collision()` only makes unrotated
## boxes, so a diagonal fence would have to be reported rather than faked.
func _apiary_rail(
	yard: Node3D, from: Vector2, to: Vector2, timber: Material, rail_mat: Material
) -> void:
	var span := from.distance_to(to)
	if span < 0.2:
		return
	var posts := maxi(1, int(round(span / 1.5)))
	for i in posts + 1:
		var p := from.lerp(to, float(i) / float(posts))
		TownParts.box(
			yard, "ApiaryFencePost", Vector3(p.x, 0.62, p.y), Vector3(0.11, 1.24, 0.11),
			timber
		)
	var mid := (from + to) * 0.5
	var along_z := absf(to.y - from.y) >= absf(to.x - from.x)
	var rail_size := Vector3(0.07, 0.09, span) if along_z else Vector3(span, 0.09, 0.07)
	for rail_y in [0.42, 0.86]:
		TownParts.box(yard, "ApiaryFenceRail", Vector3(mid.x, rail_y, mid.y), rail_size, rail_mat)
	var body_size := Vector3(0.2, 1.25, span) if along_z else Vector3(span, 1.25, 0.2)
	TownParts.collision(yard, body_size, Vector3(mid.x, 0.62, mid.y))


## One stacked box hive on a stand. Written facing +z, because every hive in the
## yard faces the walkway; the lid overhangs so the boxes read as a roof.
func _bee_hive(
	yard: Node3D,
	spot: Vector2,
	timber: Material,
	pale: Material,
	dark: Material,
	honey: Material
) -> void:
	var base := Vector3(spot.x, 0.0, spot.y)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			TownParts.box(
				yard, "HiveStandLeg", base + Vector3(sx * 0.26, 0.17, sz * 0.16),
				Vector3(0.08, 0.34, 0.08), timber
			)
	TownParts.box(yard, "HiveStand", base + Vector3(0, 0.38, 0), Vector3(0.72, 0.07, 0.54), pale)
	TownParts.box(yard, "HiveBox", base + Vector3(0, 0.58, 0), Vector3(0.62, 0.34, 0.46), pale)
	TownParts.box(
		yard, "HiveBoxUpper", base + Vector3(0, 0.9, 0), Vector3(0.58, 0.3, 0.44), timber
	)
	TownParts.box(yard, "HiveLid", base + Vector3(0, 1.09, 0), Vector3(0.74, 0.07, 0.58), timber)
	TownParts.box(yard, "HiveRidge", base + Vector3(0, 1.15, 0), Vector3(0.72, 0.05, 0.2), pale)
	TownParts.box(
		yard, "HiveEntrance", base + Vector3(0, 0.48, 0.235), Vector3(0.24, 0.05, 0.03), dark
	)
	TownParts.box(
		yard, "HiveLanding", base + Vector3(0, 0.43, 0.29), Vector3(0.3, 0.03, 0.12), pale
	)
	TownParts.box(
		yard, "HiveStrap", base + Vector3(0, 0.72, 0.24), Vector3(0.06, 0.42, 0.02), honey
	)
	TownParts.collision(yard, Vector3(0.78, 1.2, 0.6), base + Vector3(0, 0.6, 0))




func _village_gates(definition: Dictionary, doorsteps: Array[Vector2]) -> void:
	var interiors: Array = definition["interiors"]
	var centre: Vector2 = definition["centre"]
	var total := mini(interiors.size(), doorsteps.size())
	var pad_material := TownParts.material(Color(0.56, 0.55, 0.5, 1), 0.95)
	for i in total:
		var step_at := doorsteps[i]
		# The doorstep pad turns with the house, so the walk-through volume sits
		# square across the doorway instead of at an arbitrary world angle.
		var to_centre := centre - step_at
		var facing := atan2(-to_centre.x, -to_centre.y)

		# A pale stone sill on the ground marks the doors that can be entered.
		var pad := TownParts.box(
			self, "%sSill%d" % [definition["name"], i],
			Vector3(step_at.x, 0.05, step_at.y), Vector3(1.9, 0.04, 1.1), pad_material
		)
		pad.rotation.y = facing

		var gate := Area3D.new()
		gate.name = "%sDoor%d" % [definition["name"], i]
		gate.collision_layer = 0
		gate.collision_mask = 2
		gate.set_script(GATE_SCRIPT)
		gate.set("target_scene", String(interiors[i]))
		gate.set("interior", true)
		gate.position = Vector3(step_at.x, 1.2, step_at.y)
		gate.rotation.y = facing

		var shape := CollisionShape3D.new()
		shape.name = "Collision"
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 2.4, 1.0)
		shape.shape = box
		gate.add_child(shape)
		add_child(gate)


## The village's own flag on a stone plinth, outside the houses. The whole flag
## turns to face the green, so the emblem reads as the player walks in.
func _village_flag(definition: Dictionary) -> void:
	var centre: Vector2 = definition["centre"]
	var at: Vector2 = centre + Vector2(definition["flag_at"])
	var flag := Node3D.new()
	flag.name = "%sFlag" % definition["name"]
	flag.position = Vector3(at.x, 0.0, at.y)
	var to_centre := centre - at
	flag.rotation.y = atan2(-to_centre.x, -to_centre.y)
	add_child(flag)

	var timber := TownParts.material(Color(0.32, 0.24, 0.16, 1), 0.85)
	var stone := TownParts.material(Color(0.5, 0.49, 0.46, 1), 0.95)
	TownParts.box(flag, "Plinth", Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9), stone)
	TownParts.cylinder(flag, "Pole", Vector3(0, 2.65, 0), 0.06, 0.08, 5.3, timber, Vector3.ZERO, 8)
	TownParts.sphere(flag, "Finial", Vector3(0, 5.36, 0), 0.12, 0.22, timber)
	TownParts.box(flag, "Crossbar", Vector3(0.62, 4.98, 0), Vector3(1.24, 0.06, 0.06), timber)
	TownParts.collision(flag, Vector3(0.5, 2.6, 0.5), Vector3(0, 1.3, 0))

	var banner := MeshInstance3D.new()
	banner.name = "Banner"
	banner.mesh = _banner_mesh(2.5, 1.55)
	banner.material_override = _banner_material(definition)
	banner.position = Vector3(1.27, 4.2, 0.0)
	flag.add_child(banner)

	# The emblem hangs a couple of centimetres off the cloth and is repeated on
	# the back, because a flag on a pole is seen from both sides.
	for side in [-1.0, 1.0]:
		if definition["emblem"] == &"ash":
			_ash_emblem(flag, definition, side * 0.045)
		elif definition["emblem"] == &"marrow":
			_marrow_emblem(flag, definition, side * 0.045)
		elif definition["emblem"] == &"cake":
			_cake_emblem(flag, definition, side * 0.045)
		else:
			_thorn_emblem(flag, definition, side * 0.045)

	TownParts.merge_children(flag)


## The flag cloth: a quad in the XY plane, with its UV origin at the bottom-left
## so a vertical gradient reads bottom to top.
func _banner_mesh(width: float, height: float) -> Mesh:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-width * 0.5, -height * 0.5, 0),
		Vector3(width * 0.5, -height * 0.5, 0),
		Vector3(width * 0.5, height * 0.5, 0),
		Vector3(-width * 0.5, height * 0.5, 0),
	])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _banner_material(definition: Dictionary) -> StandardMaterial3D:
	var palette: Array = definition["flag"]
	var gradient := Gradient.new()
	if definition["emblem"] == &"ash":
		# Grey at the top, dirty white through the middle, marsh green at the foot.
		gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.32, 0.74, 1.0])
		gradient.colors = PackedColorArray([
			palette[2], palette[2], palette[1], palette[1], palette[0],
		])
	else:
		# Slate, lighter at the foot so the bridge and peaks stand out.
		gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gradient.colors = PackedColorArray([palette[1], palette[0], palette[0]])

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 64
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Unshaded so the cloth stays readable from both faces and under the fog.
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


## Ashfall: three falling ash flakes over a reed-filled marsh. The middle flake
## has two wings, so at a glance it is almost a moth.
func _ash_emblem(flag: Node3D, definition: Dictionary, z: float) -> void:
	var swatches: Array = definition["swatches"]
	var ash := TownParts.material(swatches[1], 0.9)
	var reed := TownParts.material(swatches[2].darkened(0.15), 0.95)

	# Reeds rising out of the marsh band along the bottom of the cloth.
	for i in 6:
		var x := -1.02 + i * 0.41
		var tall := 0.34 + 0.1 * float(i % 3)
		var stem := TownParts.box(
			flag, "Reed", Vector3(1.27 + x, 4.2 - 0.62 + tall * 0.5, z),
			Vector3(0.035, tall, 0.02), reed
		)
		stem.rotation.z = deg_to_rad(-6.0 + 4.0 * float(i % 4))

	# Flake one and flake three: plain diamonds.
	for at in [Vector2(-0.58, 0.36), Vector2(0.66, 0.44)]:
		var flake := TownParts.box(
			flag, "AshFlake", Vector3(1.27 + at.x, 4.2 + at.y, z),
			Vector3(0.16, 0.16, 0.02), ash
		)
		flake.rotation.z = deg_to_rad(45.0)

	# Flake two: two wings meeting in the middle, the moth.
	for wing in [-1.0, 1.0]:
		var half := TownParts.box(
			flag, "MothWing", Vector3(1.27 + 0.06 + wing * 0.055, 4.2 + 0.02, z),
			Vector3(0.1, 0.2, 0.02), ash
		)
		half.rotation.z = deg_to_rad(wing * 32.0)


## Thornridge: a white stone bridge between two rust-red, thorn-covered peaks.
func _thorn_emblem(flag: Node3D, definition: Dictionary, z: float) -> void:
	var swatches: Array = definition["swatches"]
	var stone := TownParts.material(swatches[3], 0.9)
	var rust := TownParts.material(swatches[1], 0.95)
	var pine := TownParts.material(swatches[2], 0.95)

	# Two peaks either side of the gap.
	for peak in [-0.6, 0.58]:
		TownParts.prism(
			flag, "Peak", Vector3(1.27 + peak, 4.2 - 0.22, z),
			Vector3(0.82, 1.05, 0.03), rust
		)
		# Thorn scrub on the shoulders, in dark pine.
		for i in 3:
			var thorn := TownParts.box(
				flag, "Thorn", Vector3(1.27 + peak - 0.22 + i * 0.22, 4.2 - 0.3 + i * 0.06, z),
				Vector3(0.07, 0.07, 0.02), pine
			)
			thorn.rotation.z = deg_to_rad(45.0)

	# The bridge deck, its rail, and three piers dropping into the gap.
	TownParts.box(flag, "BridgeDeck", Vector3(1.27, 4.2 - 0.02, z), Vector3(1.0, 0.09, 0.03), stone)
	TownParts.box(flag, "BridgeRail", Vector3(1.27, 4.2 + 0.12, z), Vector3(1.0, 0.04, 0.02), stone)
	for pier in [-0.33, 0.0, 0.33]:
		TownParts.box(flag, "BridgePier", Vector3(1.27 + pier, 4.2 - 0.2, z), Vector3(0.06, 0.3, 0.02), stone)


## Redmere: a pale bone above a red boundary line.
func _marrow_emblem(flag: Node3D, definition: Dictionary, z: float) -> void:
	var swatches: Array = definition["swatches"]
	var bone := TownParts.material(swatches[1], 0.9)
	var boundary := TownParts.material(swatches[3], 0.9)

	# Shaft and four knuckles. The bone is deliberately simple: it reads at a
	# distance, and it is not a skull or a weapon.
	TownParts.box(flag, "BoneShaft", Vector3(1.27, 4.22, z), Vector3(0.86, 0.09, 0.02), bone)
	for end in [-0.43, 0.43]:
		for tip in [-0.11, 0.11]:
			TownParts.sphere(
				flag, "BoneKnuckle", Vector3(1.27 + end, 4.22 + tip, z),
				0.09, 0.09, bone
			)
	TownParts.box(flag, "BoundaryLine", Vector3(1.27, 3.76, z), Vector3(1.5, 0.05, 0.02), boundary)


## Briarbank: a cake slice above three hoof marks. The guild colours are warm
## and ordinary; only the red stripe remembers the quarantine.
func _cake_emblem(flag: Node3D, definition: Dictionary, z: float) -> void:
	var swatches: Array = definition["swatches"]
	var crust := TownParts.material(swatches[0], 0.9)
	var sponge := TownParts.material(swatches[1], 0.95)
	var hoof := TownParts.material(swatches[2], 0.95)
	var quarantine := TownParts.material(swatches[3], 0.9)

	TownParts.prism(
		flag, "CakeSlice", Vector3(1.27, 4.32, z),
		Vector3(0.9, 0.62, 0.03), sponge
	)
	TownParts.box(flag, "CakeCrust", Vector3(1.27, 4.62, z), Vector3(0.94, 0.1, 0.03), crust)
	for i in 3:
		TownParts.box(
			flag, "HoofMark", Vector3(1.27 - 0.34 + float(i) * 0.34, 3.84, z),
			Vector3(0.14, 0.09, 0.02), hoof
		)
	TownParts.box(flag, "QuarantineStripe", Vector3(1.27, 3.7, z), Vector3(1.5, 0.04, 0.02), quarantine)


## Villagers who live in the village rather than the Hollow. Primitive-bodied
## `Npc` instances, so the two outlying settlements read differently from the
## 2D-art villagers of Mycelgrove.
func _village_people(definition: Dictionary) -> void:
	var centre: Vector2 = definition["centre"]
	var people: Array = definition["people"]
	var lane_angle := atan2(-30.0, 66.0)
	for i in people.size():
		var person: Dictionary = people[i]
		var npc: CharacterBody3D = NPC_SCENE.instantiate()
		npc.name = "%s_%s" % [definition["name"], String(person["name"]).to_snake_case()]
		var angle := lane_angle + PI + float(i) * 0.9
		npc.position = Vector3(
			centre.x + cos(angle) * 6.5, 0.05, centre.y + sin(angle) * 6.5
		)
		npc.set("npc_name", person["name"])
		npc.set("role", person["role"])
		npc.set("greeting_lines", PackedStringArray(person["lines"]))
		npc.set("coat_color", person["coat"])
		npc.set("trim_color", person["trim"])
		npc.set("skin_color", person["skin"])
		npc.set("hair_color", person["hair"])
		# Outlying villagers use the project's original 2D portraits rather than
		# a primitive body. The role picks an appropriate cut; the trim tints it
		# gently so two villagers sharing a cut still read as different people.
		var portrait := _village_portrait(String(person["role"]))
		if portrait != null:
			npc.set("sprite_texture", portrait)
			npc.set("sprite_tint", Color.WHITE.lerp(person["trim"] as Color, 0.28))
		npc.set("hat_style", int(person["hat"]))
		npc.set("long_skirt", bool(person["skirt"]))
		npc.set("wander", true)
		npc.set("pause_at_points", 2.0)
		npc.set("walk_speed", 1.1)

		# One-line errands. The data lives next to the villager it belongs to, so
		# a new village quest is one dictionary entry and no new scene.
		if person.has("quest"):
			var quest: Dictionary = person["quest"]
			npc.set("offers_quest", quest["id"])
			npc.set("deliver_item", quest.get("deliver", &""))
			npc.set("deliver_amount", int(quest.get("deliver_amount", 1)))
			npc.set("reward_item", quest.get("reward", &""))
			npc.set("reward_amount", int(quest.get("reward_amount", 1)))
			npc.set("reward_coins", int(quest.get("coins", 0)))
			npc.set("reward_xp", int(quest.get("xp", 0)))
			npc.set("reward_favor", int(quest.get("favor", 0)))
			npc.set("offer_lines", PackedStringArray(quest.get("offer", [])))
			npc.set("waiting_lines", PackedStringArray(quest.get("waiting", [])))
			npc.set("turn_in_lines", PackedStringArray(quest.get("turn_in", [])))

		# A ring inside the houses and outside the benches, offset per villager so
		# the two never shadow each other.
		var ring := PackedVector3Array()
		for step in 4:
			var a := lane_angle + float(i) * 0.8 + TAU * float(step) / 4.0
			ring.append(Vector3(centre.x + cos(a) * 15.0, 0.05, centre.y + sin(a) * 15.0))
		npc.set("wander_points", ring)
		add_child(npc)


## The sound beneath the graveyard. One Bone Creature walks the cemetery path;
## it is attracted by running and loses the trail of anyone hidden or crouched.
func _bone_creature() -> void:
	var creature := BONE_CREATURE_SCENE.instantiate() as Node3D
	if creature == null:
		return
	creature.name = "BoneCreatureCemetery"
	creature.position = Vector3(22.0, 0.05, -66.0)
	creature.set("save_id", &"enemy.town.bone_creature.cemetery")
	add_child(creature)


## A root growth among the old settlement ruins, where a cellar wall has
## already been pushed open from below.
func _underrooter() -> void:
	var creature := UNDERROOTER_SCENE.instantiate() as Node3D
	if creature == null:
		return
	creature.name = "UnderrooterRuins"
	creature.position = Vector3(-38.0, 0.05, -26.0)
	creature.set("save_id", &"enemy.town.underrooter.ruins")
	add_child(creature)


## The seven named ledger-spirits at the forest edge, with a readable account
## of the family. Adults here see only faint flickers; the note is the way a
## player learns what the lights are.
func _whisperwing_glade() -> void:
	var glade := WHISPERWING_GLADE.new() as Node3D
	if glade == null:
		return
	glade.name = "WhisperwingGlade"
	glade.position = Vector3(-46.0, 0.0, -32.0)
	add_child(glade)
	var lines := PackedStringArray([
		"Only children and False Children see Whisperwings clearly. Adults call them leaves, shadows or imagination.",
	])
	for member in Whisperwings.all():
		lines.append("%s — %s: %s" % [
			String(member["name"]), String(member["role"]), String(member["note"])
		])
	_lore_note(
		"WhisperwingFamilyNote", Vector3(-46.0, 0.06, -26.5),
		"The Whisperwing family", "A child's list left in the grass",
		lines, &"lore.whisperwings"
	)


## A hidden complete model grove. The supplied original houses, buildings, trees,
## nature pieces and four wells are real placed art, while original 2D sources
## remain untouched. Two Gothic interiors and readable secrets are attached by
## `_hidden_extensions()` below. This is a main-path secret, not a test-only room.
func _glb_village_extras() -> void:
	var extras := Node3D.new()
	extras.name = "GlbVillageExtras"
	extras.position = Vector3(-48.0, 0.0, 42.0)
	add_child(extras)

	const MODELS := "res://assets/models/"
	var house_paths: Array[String] = []
	for path in DirAccess.get_files_at(MODELS + "village/houses/"):
		if path.ends_with(".glb"):
			house_paths.append(MODELS + "village/houses/" + path)
	house_paths.sort()
	var building_paths: Array[String] = []
	for path in DirAccess.get_files_at(MODELS + "village/buildings/"):
		if path.ends_with(".glb"):
			building_paths.append(MODELS + "village/buildings/" + path)
	building_paths.sort()
	var tree_paths: Array[String] = []
	for path in DirAccess.get_files_at(MODELS + "village/trees/"):
		if path.ends_with(".glb"):
			tree_paths.append(MODELS + "village/trees/" + path)
	tree_paths.sort()

	for i in house_paths.size():
		var scene := load(house_paths[i]) as PackedScene
		var house := GlbFit.place_fit(
			extras, scene, "GlbHouse_%d" % i,
			Vector3(-14.0 + float(i) * 7.0, 0.0, -12.0), 4.2, 180.0
		)
		_add_glb_collision(extras, house)
	for i in building_paths.size():
		var scene := load(building_paths[i]) as PackedScene
		var building := GlbFit.place_fit(
			extras, scene, "GlbBuilding_%d" % i,
			Vector3(-14.0 + float(i) * 7.0, 0.0, -19.0), 5.0, 180.0
		)
		_add_glb_collision(extras, building)
	for i in tree_paths.size():
		var scene := load(tree_paths[i]) as PackedScene
		var angle := TAU * float(i) / maxf(float(tree_paths.size()), 1.0)
		GlbFit.place_fit(
			extras, scene, "GlbTree_%d" % i,
			Vector3(cos(angle) * 12.0, 0.0, 3.0 + sin(angle) * 6.0), 4.4, 0.0
		)

	var nature := Node3D.new()
	nature.name = "GlbNature"
	extras.add_child(nature)
	nature.position = Vector3(-30.0, 0.0, 0.0)
	var nature_sets := {
		&"bushes": ["bush_00", "bush_07", "bush_15", "bush_19"],
		&"flowers": ["flower_00", "flower_09", "flower_17", "flower_29", "flower_35"],
		&"rocks": ["rock_00", "rock_08", "rock_16", "rock_21"],
		&"logs": ["log_00", "log_07", "log_15"],
	}
	var nature_index := 0
	for folder in nature_sets:
		var names: Array = nature_sets[folder]
		for i in names.size():
			var path := MODELS + "nature/" + String(folder) + "/" + String(names[i]) + ".glb"
			if not ResourceLoader.exists(path):
				continue
			var scene := load(path) as PackedScene
			GlbFit.place_fit(
				nature, scene, "GlbNature_%s_%d" % [String(folder), i],
				Vector3(float(nature_index % 4) * 3.0, 0.0, float(nature_index / 4) * 3.0),
				1.4 if folder == &"rocks" else 0.9, float(nature_index * 31)
			)
			nature_index += 1

	var well_paths := [
		MODELS + "mycelgrove/wells/well_00_stone_well.glb",
		MODELS + "mycelgrove/wells/well_01_wooden_roof_well.glb",
		MODELS + "mycelgrove/wells/well_02_mossy_well.glb",
		MODELS + "mycelgrove/wells/well_03_broken_well.glb",
	]
	for i in well_paths.size():
		var well := LoreWell.new()
		well.name = "GlbWell%d" % i
		well.well_title = [
			"The Stone Well", "The Wooden Well", "The Mossy Well", "The Broken Well",
		][i]
		well.lines = PackedStringArray([
			"Cold stone holds an old sound. The water says nothing back.",
			"A patched roof shades water too deep for the light.",
			"Moss remembers which hands came nearer.",
			"A missing board leaves a hole in the song.",
		])
		# Kept in a clear row south of the gallery. The old ring put Well0 on
		# top of GoneRuin; nothing is allowed to overlap a building.
		var well_spot := Vector2(-12.0 + float(i) * 6.0, 16.0)
		well.position = Vector3(well_spot.x, 0.0, well_spot.y)
		extras.add_child(well)
		var scene := load(well_paths[i]) as PackedScene
		GlbFit.place_fit(well, scene, "GlbWellArt", Vector3.ZERO, 2.3, 0.0)

	# The Gothic rooms sit just south of the gallery, behind their own stone arch.
	_add_gothic_interiors(extras.position + Vector3(-8.0, 0.0, 25.0))


## Original Blender GLBs that are shipped in the project, placed as quiet
## dressing in places that already exist: market square, apiary, cemetery and
## forest edge. Character GLBs for villagers are left to the 2D-art pass so the
## two art styles do not fight over the same person.
func _add_gothic_interiors(at: Vector3) -> void:
	_clear.append(Vector3(at.x, 5.0, at.z))
	# A plain clue on the main street keeps optional discoveries in the ordinary
	# walk; the destination itself remains quiet, hidden and outside quest checks.
	_lore_note(
		"SecretGroveClue", Vector3(12.0, 0.07, 4.0),
		"A quiet way out", "A market notice no map remembers",
		PackedStringArray([
			"Past the hidden grove, two Gothic rooms, four wells, every supplied house and tree, and a quiet pile of extras wait.",
			"Follow the southwest stone arch just past the hidden grove. Nothing requires it; everything optional is still inside.",
		]), &"fact.secret_grove_hint"
	)
	var hidden := Node3D.new()
	hidden.name = "HiddenGothicExtensions"
	hidden.position = at
	add_child(hidden)

	var stone := TownParts.material(Color(0.28, 0.27, 0.3, 1), 0.95)
	for i in 2:
		var x := float(i) * 12.0
		TownParts.box(hidden, "SecretArchPostL", Vector3(x - 0.7, 1.25, 0.0), Vector3(0.24, 2.5, 0.24), stone)
		TownParts.box(hidden, "SecretArchPostR", Vector3(x + 0.7, 1.25, 0.0), Vector3(0.24, 2.5, 0.24), stone)
		TownParts.box(hidden, "SecretArchTop", Vector3(x, 2.55, 0.0), Vector3(1.65, 0.22, 0.25), stone)
		TownParts.box(hidden, "SecretSill", Vector3(x, 0.04, 0.45), Vector3(1.5, 0.06, 1.0), stone)
		var lamp := OmniLight3D.new()
		lamp.name = "SecretLantern"
		lamp.position = Vector3(x, 2.25, -0.3)
		lamp.light_color = Color(1.0, 0.78, 0.48)
		lamp.light_energy = 0.45
		lamp.omni_range = 5.0
		hidden.add_child(lamp)

		var gate := Area3D.new()
		gate.name = "GothicEnchantedGate" if i == 0 else "GothicMedievalGate"
		gate.collision_layer = 0
		gate.collision_mask = 2
		gate.set_script(GATE_SCRIPT)
		gate.set("target_scene", "res://features/world/interiors/rooms/gothic_enchanted.tscn" if i == 0 else "res://features/world/interiors/rooms/gothic_medieval.tscn")
		gate.set("interior", true)
		gate.position = Vector3(x, 1.2, 0.55)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.8, 2.4, 1.2)
		shape.shape = box
		gate.add_child(shape)
		hidden.add_child(gate)

	var note := CAVE_NOTE_SCRIPT.new() as StaticBody3D
	note.name = "GothicSecretNote"
	note.position = Vector3(0.0, 0.07, 2.8)
	note.set("note_title", "A forgotten extension")
	note.set("note_role", "Behind a quiet grove")
	note.set("lines", PackedStringArray([
		"Two Gothic rooms wait beyond a grove no village map marks.",
		"Nothing here needs finding for the story; it is simply more rooms, chairs, books, honey-lamps and old wood.",
		"A hidden chest and a secret shelf wait inside. Secrets are safe to miss, and safe to find.",
	]))
	note.set("sets_fact", &"fact.gothic_extensions_found")
	hidden.add_child(note)


func _glb_dressing() -> void:
	_place_glb("GlbWovenBasket", GLB_WOVEN_BASKET, Vector3(7.0, 0.0, -2.0), 0.55)
	_place_glb("GlbHerbBundle", GLB_HERB_BUNDLE, Vector3(14.0, 0.0, -8.0), 0.5)
	_place_glb("GlbPotion", GLB_POTION, Vector3(15.2, 0.0, -8.6), 0.6)
	_place_glb("GlbWildflowersApiary", GLB_WILDFLOWERS, Vector3(58.0, 0.0, -35.0), 0.7)
	_place_glb("GlbWildflowersGreen", GLB_WILDFLOWERS, Vector3(-8.0, 0.0, 20.0), 0.6)
	var original_spider := Sprite3D.new()
	original_spider.name = "OriginalGhostSpider2D"
	original_spider.texture = load("res://assets/from_2d/sprites/ghost_spider.png") as Texture2D
	original_spider.position = Vector3(18.0, 0.44, -62.0)
	original_spider.pixel_size = 0.008
	original_spider.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	original_spider.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	original_spider.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	original_spider.shaded = false
	original_spider.double_sided = true
	add_child(original_spider)
	_place_glb("GlbMushroomForest", GLB_MUSHROOM, Vector3(-58.0, 0.0, -22.0), 0.8)


func _place_glb(node_name: String, scene: PackedScene, at: Vector3, size: float) -> void:
	if scene == null:
		return
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return
	inst.name = node_name
	inst.position = at
	inst.scale = Vector3.ONE * size
	add_child(inst)


## Supplied-art houses are solid so the gallery cannot be walked through. A
## small horizontal inset keeps a transparent paint margin from inflating the
## box; trees, flowers and rocks stay decorative.
func _add_glb_collision(parent: Node3D, inst: Node3D) -> void:
	if inst == null:
		return
	var bounds := GlbFit.get_local_bounds(inst)
	if bounds.size.x < 0.2 or bounds.size.z < 0.2:
		return
	var size := Vector3(bounds.size.x * 0.9, bounds.size.y, bounds.size.z * 0.9)
	TownParts.collision(parent, size, bounds.get_center())


## The original 2D portrait used for an outlying villager, chosen by its role.
## Every path is a shipped sprite from the 2D game; nothing is generated here.
static func _village_portrait(role: String) -> Texture2D:
	var cut := "generic_traveler.png"
	match role.to_lower():
		"cake-trader", "stone trader", "market scribe", "gem seller":
			cut = "generic_merchant.png"
		"bridgekeeper", "boundary carter", "reed-cutter", "fenwalker", "hill tracker":
			cut = "generic_guide.png"
		"bone keeper", "red-watcher", "grave-steward", "quarry hand", "cathedral keeper":
			cut = "mossy_villager.png"
		"ash runner":
			cut = "moth_dancer.png"
	var path := "res://assets/from_2d/sprites/" + cut
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## Wood and stone the outlying villages provide. Placed on a ring outside the
## houses so a node never sits inside a wall, and worked with the same tools as
## the town's own deadfall and seams.
func _village_gathering(definition: Dictionary, doorsteps: Array[Vector2]) -> void:
	var centre: Vector2 = definition["centre"]
	var key := String(definition["kind"])
	var is_thorn: bool = definition["kind"] == &"thornridge"

	# Three resource nodes on the outer ring, at angles the lane does not use.
	var angles: Array[float] = [PI * 0.5, PI * 1.25, PI * 1.72]
	for i in angles.size():
		var angle := angles[i]
		var radius := 30.0 + 1.5 * float(i)
		var place := centre + Vector2(cos(angle), sin(angle)) * radius
		var node: StaticBody3D = GATHER_SCENE.instantiate()
		node.name = "%sGather%d" % [definition["name"], i]
		node.position = Vector3(place.x, 0.0, place.y)
		node.set("save_id", StringName("gather.%s.node_%d" % [key, i]))
		node.set("regrow_days", 5 if is_thorn else 4)
		if is_thorn:
			# Ore outcrops and one gem seam in the rock hills.
			node.set("kind", GatherNode.Kind.CRYSTAL if i == 2 else GatherNode.Kind.ORE)
			node.set("required_tool_tag", &"pickaxe")
			node.set("sprite_texture", TEX_ROCK)
			node.set("sprite_height", 1.3 if i == 2 else 1.6)
			node.set("collision_radius", 0.7 if i == 2 else 0.85)
			node.set("collision_height", 1.0 if i == 2 else 1.2)
			node.set("hits_required", 4 if i == 2 else 3)
			node.set("drop_item", &"item.gemstone" if i == 2 else &"item.iron_ore")
			node.set("drop_amount", 1 if i == 2 else 2)
			node.set("verb", "Mine")
			node.set("missing_tool_hint", "You need a pickaxe for this")
			node.set("depleted_message", "The seam breaks down to rubble" if i < 2 else "The crystal comes free with a clean ring")
			if i == 2:
				node.set("tint", Color(0.72, 0.86, 0.95, 1))
		else:
			# Dead snags standing in the bog.
			node.set("kind", GatherNode.Kind.TREE)
			node.set("required_tool_tag", &"axe")
			node.set("sprite_texture", TEX_TREE)
			node.set("sprite_height", 4.6 + 0.5 * float(i))
			node.set("collision_radius", 0.42)
			node.set("hits_required", 3)
			node.set("drop_item", &"item.wood")
			node.set("drop_amount", 2 + i)
			node.set("verb", "Chop")
			node.set("depleted_message", "The snag comes apart in your hands")
		add_child(node)

	# Thornridge hands the player a pickaxe at the forge door, so mining is
	# reachable without crafting one out of ore the player cannot mine yet.
	if is_thorn and doorsteps.size() > 1:
		var door: Vector2 = doorsteps[1]
		var side := Vector2(door.y - centre.y, centre.x - door.x).normalized()
		var pickup: StaticBody3D = PICKUP_SCENE.instantiate()
		pickup.name = "%sPickaxe" % definition["name"]
		pickup.position = Vector3(door.x + side.x * 1.3, 0.3, door.y + side.y * 1.3)
		pickup.set("save_id", StringName("pickup.%s.forge_pickaxe" % key))
		pickup.set("item_id", &"item.pickaxe")
		add_child(pickup)


## Ashfall's dressing: standing bog water, reeds, dead snags, and cold violet
## lantern light. Colder and stranger than the Hollow's meadows.
func _ashfall_dressing(centre: Vector2) -> void:
	# The bog water sits outside the houses, never across the lane or the road in.
	for i in 5:
		var angle := TAU * float(i) / 5.0 + 0.35
		var at := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(29.0, 35.0)
		if _on_a_road(at):
			continue
		var radius := _rng.randf_range(2.6, 4.6)
		TownParts.cylinder(
			self, "AshfallPool%d" % i, Vector3(at.x, 0.035, at.y),
			radius, radius, 0.03, _water(Color(0.19, 0.26, 0.24, 0.76)), Vector3.ZERO, 20
		)
		for n in 9:
			_reed_points.append(at + Vector2(
				_rng.randf_range(-radius, radius), _rng.randf_range(-radius, radius)
			))

	for i in 16:
		var angle := _rng.randf() * TAU
		var at := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(20.0, 34.0)
		if _on_a_road(at):
			continue
		var roll := _rng.randf()
		if roll < 0.4:
			_prop(TownProp.Kind.DEAD_TREE, at, {"size": Vector3(1.0, _rng.randf_range(2.6, 4.4), 1.0)})
		elif roll < 0.72:
			_prop(TownProp.Kind.PINE, at, {
				"size": Vector3(1.0, _rng.randf_range(5.0, 8.0), 1.0),
				"leaf_tint": Color(0.8, 0.85, 0.82, 1),
				"wood_item": &"item.birch_log",
			})
		else:
			_billboard(TEX_ROCK, at, _rng.randf_range(0.6, 1.4) * 1.08, 0.0)

	# Violet lanterns around the green: the one cool colour in a grey place.
	for i in 3:
		var angle := TAU * float(i) / 3.0 + 1.1
		var at := centre + Vector2(cos(angle), sin(angle)) * 16.0
		_prop(TownProp.Kind.LANTERN, at, {"accent": Color(0.58, 0.46, 0.72, 1)})

	# The settlement's two landmarks: a lamp shrine to the bog's returned dead
	# and the Fenwalker's raised watchpost. Both are built from primitives, so
	# they cost no new art and merge into the realm's material batches.
	_ashfall_shrine(centre + Vector2(-9.7, 12.0))
	_ashfall_watchpost(centre + Vector2(12.3, -10.9))

	for i in 10:
		var angle := _rng.randf() * TAU
		var at := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(8.0, 22.0)
		_billboard(TEX_MUSHROOM, at, 0.4, 0.3)


## A small wayside shrine: a stone plinth, a timber canopy, a carved slab, and
## cold violet lamps. It matches the shrine keeper's line about keeping a lamp
## for the ones the bog gives back, without naming a new deity.
func _ashfall_shrine(at: Vector2) -> void:
	var stone := TownParts.material(Color(0.5, 0.5, 0.48, 1), 0.96)
	var pale := TownParts.material(Color(0.68, 0.67, 0.63, 1), 0.94)
	var timber := TownParts.material(Color(0.31, 0.24, 0.18, 1), 0.92)
	var violet := TownParts.material(Color(0.69, 0.56, 0.86, 1), 0.55, 2.2)
	# Its own holder keeps the landmark as one named node; the realm's global
	# merge would otherwise dissolve it into a material batch.
	var holder := Node3D.new()
	holder.name = "AshfallShrine"
	holder.position = Vector3(at.x, 0.0, at.y)
	add_child(holder)

	TownParts.box(holder, "Plinth", Vector3(0, 0.16, 0), Vector3(2.8, 0.32, 2.0), stone)
	TownParts.collision(holder, Vector3(2.8, 0.32, 2.0), Vector3(0, 0.16, 0))
	TownParts.box(holder, "Back", Vector3(0, 1.0, -0.68), Vector3(2.3, 1.5, 0.26), stone)
	TownParts.box(holder, "Slab", Vector3(0, 0.86, -0.52), Vector3(0.78, 1.12, 0.14), pale)
	for side in [-1.0, 1.0]:
		TownParts.cylinder(
			holder, "Post", Vector3(side * 1.0, 1.15, 0.62),
			0.09, 0.11, 1.9, timber, Vector3.ZERO, 6
		)
		TownParts.collision(holder, Vector3(0.22, 1.9, 0.22), Vector3(side * 1.0, 1.15, 0.62))
	TownParts.prism(holder, "Roof", Vector3(0, 2.22, 0.0), Vector3(2.9, 0.52, 1.9), timber)
	# Offerings: a shallow bowl and three pale caps.
	TownParts.cylinder(holder, "Bowl", Vector3(0.7, 0.38, 0.62), 0.26, 0.3, 0.12, timber, Vector3.ZERO, 10)
	for i in 3:
		var angle := TAU * float(i) / 3.0
		TownParts.sphere(
			holder, "Offering%d" % i,
			Vector3(0.7 + cos(angle) * 0.13, 0.47, 0.62 + sin(angle) * 0.13),
			0.07, 0.12, pale
		)
	# Two lamps on the plinth, plus their glow.
	for side in [-1.0, 1.0]:
		TownParts.box(
			holder, "Lamp", Vector3(side * 0.95, 0.5, 0.72),
			Vector3(0.18, 0.24, 0.18), violet
		)
		var glow := OmniLight3D.new()
		glow.name = "Glow"
		glow.position = Vector3(side * 0.95, 0.68, 0.72)
		glow.light_color = Color(0.62, 0.5, 0.88, 1)
		glow.light_energy = 1.1
		glow.omni_range = 5.5
		glow.shadow_enabled = false
		holder.add_child(glow)
	TownParts.merge_children(holder)


## The Fenwalker's watchpost: a plank platform on four posts with a ladder and a
## violet lamp, raised above the bog pools. Scenery the player can walk under.
func _ashfall_watchpost(at: Vector2) -> void:
	var timber := TownParts.material(Color(0.32, 0.26, 0.2, 1), 0.93)
	var dark := TownParts.material(Color(0.19, 0.16, 0.13, 1), 0.95)
	var violet := TownParts.material(Color(0.7, 0.57, 0.86, 1), 0.55, 2.0)
	var holder := Node3D.new()
	holder.name = "AshfallWatchpost"
	holder.position = Vector3(at.x, 0.0, at.y)
	add_child(holder)

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			TownParts.cylinder(
				holder, "Post", Vector3(sx * 1.2, 1.1, sz * 1.2),
				0.1, 0.14, 2.2, dark, Vector3.ZERO, 6
			)
			TownParts.cylinder_collision(holder, 0.16, 2.2, Vector3(sx * 1.2, 1.1, sz * 1.2))
	TownParts.box(holder, "Deck", Vector3(0, 2.26, 0), Vector3(3.0, 0.18, 3.0), timber)
	TownParts.collision(holder, Vector3(3.0, 0.18, 3.0), Vector3(0, 2.26, 0))
	# A rail on three sides, leaving the ladder side open.
	for side in [-1.0, 1.0]:
		TownParts.box(
			holder, "Rail", Vector3(0, 2.92, side * 1.42),
			Vector3(3.0, 0.1, 0.08), timber
		)
		TownParts.box(
			holder, "RailEnd", Vector3(side * 1.42, 2.92, 0),
			Vector3(0.08, 0.1, 3.0), timber
		)
	# A leaning ladder on the open (+z) side.
	for side in [-1.0, 1.0]:
		var rail := TownParts.cylinder(
			holder, "LadderRail", Vector3(side * 0.34, 1.2, 1.55),
			0.05, 0.06, 2.6, timber, Vector3.ZERO, 5
		)
		rail.rotation.x = deg_to_rad(14.0)
	for i in 6:
		var rung := TownParts.box(
			holder, "LadderRung", Vector3(0, 0.28 + i * 0.38, 1.78 - i * 0.09),
			Vector3(0.74, 0.05, 0.1), timber
		)
		rung.rotation.x = deg_to_rad(14.0)
	# Lamp on the corner nearest the lane.
	TownParts.box(holder, "Lamp", Vector3(1.2, 3.35, 1.2), Vector3(0.2, 0.28, 0.2), violet)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(1.2, 3.35, 1.2)
	glow.light_color = Color(0.64, 0.52, 0.9, 1)
	glow.light_energy = 1.5
	glow.omni_range = 6.5
	glow.shadow_enabled = false
	holder.add_child(glow)
	TownParts.merge_children(holder)


## Thornridge's dressing: rock outcrops, thorny scrub, dark pines, standing
## stones along the lane, and a low stone bridge over the dry gully.
func _thornridge_dressing(centre: Vector2) -> void:
	var stone := TownParts.material(Color(0.5, 0.5, 0.49, 1), 0.96)
	var timber := TownParts.material(Color(0.3, 0.22, 0.16, 1), 0.9)

	# The gully cuts north-south across the EastRoad, and a low stone bridge
	# carries the road over it at x 299, where the road runs east-west.
	_ribbon("ThornGully", PackedVector3Array([
		Vector3(299.0, 0, 12.0),
		Vector3(299.0, 0, 43.0),
		Vector3(299.0, 0, 74.0),
	]), 5.0, Color(0.3, 0.28, 0.25, 1), 0.042, false, TEX_STONE)
	_thorn_bridge(Vector3(299.0, 0, 43.0), stone, timber)

	for i in 18:
		var angle := _rng.randf() * TAU
		var at := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(20.0, 36.0)
		if _on_a_road(at):
			continue
		var roll := _rng.randf()
		if roll < 0.42:
			_prop(TownProp.Kind.ROCK, at, {"size": Vector3(
				_rng.randf_range(1.2, 2.6), _rng.randf_range(1.0, 2.2), _rng.randf_range(1.2, 2.4)
			)})
		elif roll < 0.72:
			_prop(TownProp.Kind.BUSH, at, {"leaf_tint": Color(0.28, 0.34, 0.26, 1)})
		else:
			_prop(TownProp.Kind.PINE, at, {"size": Vector3(1.0, _rng.randf_range(5.0, 9.0), 1.0)})

	# Standing stones along the lane, like a half-remembered gate.
	for i in 4:
		var at := centre + Vector2(-24.0 + i * 3.0, 30.0 - i * 1.2)
		TownParts.box(self, "StandingStone%d" % i, Vector3(at.x, 0.75, at.y),
			Vector3(0.5, 1.5, 0.4), stone)
		TownParts.collision(self, Vector3(0.5, 1.5, 0.4), Vector3(at.x, 0.75, at.y))

	for i in 8:
		var angle := _rng.randf() * TAU
		var at := centre + Vector2(cos(angle), sin(angle)) * _rng.randf_range(9.0, 22.0)
		_billboard(TEX_ROCK, at, _rng.randf_range(0.5, 1.0) * 1.08, 0.0)


## A low stone bridge. The deck sits almost flush with the ground so the player
## walks over it without a step, and the parapets are the only collision.
func _thorn_bridge(at: Vector3, stone: StandardMaterial3D, timber: StandardMaterial3D) -> void:
	var rust := TownParts.material(Color(0.52, 0.3, 0.17, 1), 0.92)
	# The deck uses the stone texture rather than flat colour, or the sun turns
	# it into a bright white slab against the textured road.
	var deck := _tiled(Color(0.46, 0.45, 0.43, 1), TEX_STONE, 0.3)
	TownParts.box(self, "ThornBridgeDeck", at + Vector3(0, 0.11, 0), Vector3(7.0, 0.16, 4.2), deck)
	# Low parapets: tall enough to read as a crossing from the road, short enough
	# that the player can still see the gully on the far side of them.
	for side in [-1.0, 1.0]:
		TownParts.box(
			self, "ThornBridgeRail", at + Vector3(0, 0.36, side * 1.95),
			Vector3(7.0, 0.34, 0.24), rust
		)
		TownParts.collision(self, Vector3(7.0, 0.34, 0.24), at + Vector3(0, 0.36, side * 1.95))
	for i in 3:
		TownParts.box(
			self, "ThornBridgePier", at + Vector3(-2.4 + i * 2.4, -0.25, 0),
			Vector3(0.6, 0.7, 4.0), stone
		)
	# Two wooden hand-posts so it reads as a crossing, not a wall.
	for side in [-1.0, 1.0]:
		TownParts.cylinder(
			self, "ThornBridgePost", at + Vector3(side * 3.1, 0.72, 1.95),
			0.08, 0.1, 1.5, timber, Vector3.ZERO, 6
		)


# --- ground dressing -------------------------------------------------------


func _dressing() -> void:
	_sample_tufts()
	_batch_tufts()
	_forage()
	_verge_flowers()
	# After the verges: the drifts sit beside the lanes and among the flowers the
	# town already grew, and are queued before the ground art is batched.
	_flower_patches()
	_biome_props()
	_batch_ground_art()
	_batch_reeds()


## Flower clusters along the verges of the town lanes. Walks every lane and
## scatters blooms just off both edges, so every path out of the square has a
## ragged, overgrown border rather than a hard cut.
func _verge_flowers() -> void:
	for road in _roads:
		var reach: float = road["radius"]
		if reach >= 2.7:
			continue
		var points: PackedVector3Array = road["points"]
		for i in points.size() - 1:
			var from := Vector2(points[i].x, points[i].z)
			var to := Vector2(points[i + 1].x, points[i + 1].z)
			var span := from.distance_to(to)
			if span < 0.5:
				continue
			var steps := maxi(1, int(span / 2.6))
			var dir := (to - from).normalized()
			var side := Vector2(-dir.y, dir.x)
			for step in steps:
				var at := from.lerp(to, (step + _rng.randf()) / steps)
				for facing in [-1.0, 1.0]:
					if _rng.randf() > 0.55:
						continue
					var p: Vector2 = (
						at + side * _rng.randf_range(reach + 0.15, reach + 1.2) * float(facing)
					)
					var flower := TEX_FLOWER_CLUSTERS[
						_rng.randi_range(0, TEX_FLOWER_CLUSTERS.size() - 1)
					]
					_billboard(flower, p, _rng.randf_range(0.28, 0.58), 0.4)
					# A clump of one colour around the first bloom, so a verge
					# reads as a patch of flowers rather than a row of stems.
					# Drawn from the flower stream, so the shared scatter
					# sequence -- and every tree it places -- is untouched.
					var clump := _flower_texture()
					for n in _flower_rng.randi_range(1, 2):
						var jitter := Vector2(
							_flower_rng.randf_range(-0.55, 0.55),
							_flower_rng.randf_range(-0.55, 0.55)
						)
						_flower_billboard(
							clump, p + jitter, _flower_rng.randf_range(0.24, 0.52)
						)


# --- flowers ---------------------------------------------------------------


## The built flower palette: the original white bloom first, then one tinted
## variant per `FLOWER_TINTS` entry. Cached, because building a tint walks every
## pixel of the source image.
func _flower_palette() -> Array[Texture2D]:
	if not _flower_palette_cache.is_empty():
		return _flower_palette_cache
	_flower_palette_cache.append(TEX_FLOWER)
	for i in FLOWER_TINTS.size():
		var source := TEX_FLOWER_CLUSTERS[i % TEX_FLOWER_CLUSTERS.size()]
		var tinted := _tinted_flower(source, FLOWER_TINTS[i])
		if tinted != null:
			_flower_palette_cache.append(tinted)
	return _flower_palette_cache


## One bloom colour, weighted towards the old white flower so the new colours
## arrive as patches around the flowers the village already grew.
func _flower_texture() -> Texture2D:
	var palette := _flower_palette()
	if palette.size() <= 1 or _flower_rng.randf() < 0.34:
		return TEX_FLOWER
	return palette[_flower_rng.randi_range(1, palette.size() - 1)]


## Repaints the pale petals of `source` in `tint`, leaving stem, leaves and
## outline alone. The atlas clusters are yellow rather than white, which is why
## the yellow hue band counts as petal as well.
func _tinted_flower(source: Texture2D, tint: Color) -> Texture2D:
	var image := source.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		image.decompress()
	image = image.duplicate()
	image.convert(Image.FORMAT_RGBA8)

	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a <= 0.05:
				continue
			var high := maxf(maxf(c.r, c.g), c.b)
			var low := minf(minf(c.r, c.g), c.b)
			var sat := 0.0 if high <= 0.0001 else (high - low) / high
			if high <= 0.42 or not (sat < 0.34 or (c.h > 0.08 and c.h < 0.20)):
				continue
			# Keep the painted shading inside a petal, and only replace its hue.
			var shade := lerpf(0.62, 1.0, high)
			image.set_pixel(
				x, y, Color(tint.r * shade, tint.g * shade, tint.b * shade, c.a)
			)

	return ImageTexture.create_from_image(image)


## A drift of blooms in one colour. Used for the town's flower patches, the
## apiary bed, and the ground around the authored white flowers.
func _flower_drift(at: Vector2, radius: float) -> void:
	var bloom := _flower_texture()
	for i in _flower_rng.randi_range(3, 7):
		var angle := _flower_rng.randf() * TAU
		var distance := sqrt(_flower_rng.randf()) * radius
		_flower_billboard(
			bloom,
			at + Vector2(cos(angle), sin(angle)) * distance,
			_flower_rng.randf_range(0.24, 0.6)
		)


## Queues one billboard at an exact spot. Unlike `_billboard()` this takes no
## randomness from the shared stream, so the colour pass cannot move a tree.
func _flower_billboard(texture: Texture2D, at: Vector2, height: float) -> void:
	_ground_art.append({"texture": texture, "x": at.x, "z": at.y, "height": height})
	_flower_points.append(at)


## Flower centres for ambient life such as the apiary's pollen cycle. Returns a
## copy so a reader cannot mutate the realm's own list.
func get_flower_points() -> Array[Vector2]:
	return _flower_points.duplicate()


## Colour in drifts rather than confetti: a patch of blue, then a patch of pink,
## beside the white flowers the town already grew.
##
## Two passes: one around every authored `Flowers*` cluster, so new colour sits
## *around* the old white; then a scatter through the meadow inside the town
## walls, kept off the lanes and out of the buildings. Every draw comes from
## `_flower_rng`, so the rest of the generated world is unchanged.
func _flower_patches() -> void:
	var parent := get_parent()
	if parent != null:
		for node in parent.find_children("Flowers*", "Node3D", true, false):
			var cluster := node as Node3D
			if cluster == null:
				continue
			for i in 1:
				var angle := _flower_rng.randf() * TAU
				var at := (
					Vector2(cluster.position.x, cluster.position.z)
					+ Vector2(cos(angle), sin(angle)) * _flower_rng.randf_range(1.3, 3.0)
				)
				_flower_drift(at, _flower_rng.randf_range(0.8, 1.6))

	# The town's own meadow corners. Footprints are read from the authored
	# `Buildings` node, so no drift sprouts through a wall.
	var blocked: Array[Vector3] = []
	if parent != null:
		var buildings := parent.get_node_or_null("Buildings")
		if buildings != null:
			for child in buildings.get_children():
				var building := child as Node3D
				if building == null:
					continue
				var footprint := Vector2(5.0, 5.0)
				var value: Variant = building.get("footprint")
				if value is Vector2:
					footprint = value
				blocked.append(
					Vector3(
						building.position.x,
						footprint.length() * 0.5 + 0.8,
						building.position.z
					)
				)

	var made := 0
	for attempt in 300:
		if made >= 36:
			break
		var angle := _flower_rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * sqrt(_flower_rng.randf()) * 98.0
		if p.distance_to(Vector2(17.0, -9.0)) < 16.0 or _on_a_road(p):
			continue
		var clear := true
		for circle in blocked:
			if p.distance_to(Vector2(circle.x, circle.z)) < circle.y:
				clear = false
				break
		if not clear:
			continue
		_flower_drift(p, _flower_rng.randf_range(1.6, 3.2))
		made += 1

	# And the meadow ring outside the town, on the way to the outlying villages.
	for i in 30:
		var angle := _flower_rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * _flower_rng.randf_range(100.0, 205.0)
		if not _is_open(p):
			continue
		_flower_drift(p, _flower_rng.randf_range(1.8, 3.6))


func _sample_tufts() -> void:
	var regions: Array[Rect2] = [
		Rect2(-520, -520, 700, 340),
		Rect2(180, -520, 340, 340),
		Rect2(-180, 180, 360, 340),
		Rect2(-520, 180, 340, 340),
		Rect2(-520, -180, 340, 360),
	]
	for i in 900:
		var p: Vector2
		if i < 420:
			# The meadow band right around the village, where the player walks.
			var angle := _rng.randf() * TAU
			p = Vector2(cos(angle), sin(angle)) * sqrt(_rng.randf_range(100.0 * 100.0, 178.0 * 178.0))
		else:
			var rect := regions[_rng.randi_range(0, regions.size() - 1)]
			p = Vector2(_rng.randf_range(rect.position.x, rect.end.x), _rng.randf_range(rect.position.y, rect.end.y))
		if not _is_open(p):
			continue
		var region := _region_at(p)
		if region == &"desert" or region == &"ocean" or region == &"arctic":
			continue
		_tuft_points.append({
			"x": p.x,
			"z": p.y,
			"size": _rng.randf_range(1.4, 3.2),
			"variant": _rng.randi_range(0, 3),
		})


func _batch_tufts() -> void:
	if _tuft_points.is_empty():
		return

	# Flower and grass strips cut from the tileset's "Path Edges & Borders" row.
	var regions: Array[Rect2] = [
		Rect2(14, 436, 92, 50),
		Rect2(126, 442, 78, 48),
		Rect2(258, 436, 84, 50),
		Rect2(424, 442, 88, 48),
	]
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE

	for variant in regions.size():
		var entries: Array[Dictionary] = []
		for entry in _tuft_points:
			if int(entry["variant"]) == variant:
				entries.append(entry)
		if entries.is_empty():
			continue

		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_TILESET
		atlas.region = regions[variant]
		atlas.filter_clip = true

		var mat := StandardMaterial3D.new()
		mat.albedo_texture = atlas
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = quad
		multimesh.instance_count = entries.size()
		for i in entries.size():
			var entry := entries[i]
			var size: float = entry["size"]
			var basis := flat.scaled(Vector3(size, size * 0.55, 1.0))
			multimesh.set_instance_transform(i, Transform3D(basis, Vector3(entry["x"], 0.028, entry["z"])))

		var batch := MultiMeshInstance3D.new()
		batch.name = "GrassTufts%d" % variant
		batch.multimesh = multimesh
		batch.material_override = mat
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)


## Mushroom rings and flower clumps: the Hollow's signature ground cover.
func _forage() -> void:
	for i in 34:
		var angle := _rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * _rng.randf_range(104.0, 200.0)
		if not _is_open(p):
			continue
		var scale := _rng.randf_range(0.8, 1.4)
		if _rng.randf() < 0.55:
			for n in 3:
				_billboard(TEX_MUSHROOM, p, 0.42 * scale, 0.35)
		else:
			# Four flower looks now, not one: the atlas clusters mixed with the
			# older single flower, each at its own size.
			var flower: Texture2D = TEX_FLOWER
			if _rng.randf() < 0.72:
				flower = TEX_FLOWER_CLUSTERS[_rng.randi_range(0, TEX_FLOWER_CLUSTERS.size() - 1)]
			for n in 6:
				_billboard(flower, p, 0.42 * scale * _rng.randf_range(0.7, 1.25), 0.5)

	# Flower drifts: loose patches of mixed colour along the verge, so walking
	# out of town crosses meadow, white cluster, yellow cluster, and back.
	for i in 26:
		var drift_angle := _rng.randf() * TAU
		var drift := Vector2(cos(drift_angle), sin(drift_angle)) * _rng.randf_range(96.0, 215.0)
		if not _is_open(drift):
			continue
		var drift_flower: Texture2D = (
			TEX_FLOWER_CLUSTERS[_rng.randi_range(0, TEX_FLOWER_CLUSTERS.size() - 1)]
		)
		for n in _rng.randi_range(3, 7):
			_billboard(drift_flower, drift, _rng.randf_range(0.28, 0.62), 0.85)

	for i in 14:
		var angle := _rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * _rng.randf_range(108.0, 170.0)
		if not _is_open(p):
			continue
		# Old cut stumps only: the painted fern billboards were too easy to
		# mistake for floating plants out in the open.
		if _rng.randf() < 0.5:
			var at := p + Vector2(0.9, 0.4)
			_billboard(TEX_STUMP, at, 0.7, 0.0)
			TownParts.cylinder_collision(self, 0.32, 0.7, Vector3(at.x, 0.35, at.y))


## Logs and loose stones lying on the ground around the town edge, plus boulders
## a pickaxe can break. A brand-new player can gather an axe's worth of wood and
## stone without owning a tool first. Each pickup and boulder persists.
func _ground_forage() -> void:
	# A handful of starter piles just outside the town's own ground, then a
	# wider scatter through the meadow and forest edge.
	var starters: Array[Vector2] = [
		Vector2(-92.0, -18.0), Vector2(86.0, 22.0), Vector2(-12.0, -96.0),
		Vector2(18.0, 94.0), Vector2(-88.0, 46.0), Vector2(94.0, -40.0),
	]
	var index := 0
	for at in starters:
		_forage_pickup(index, at, &"item.spruce_log", ICON_SPRUCE_LOG, 3)
		index += 1
		_forage_pickup(index, at + Vector2(1.4, 0.8), &"item.stone", ICON_STONE, 2)
		index += 1

	for i in 12:
		var angle := _rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * _rng.randf_range(102.0, 168.0)
		if not _is_open(p):
			continue
		if _rng.randf() < 0.5:
			_forage_pickup(index, p, &"item.spruce_log", ICON_SPRUCE_LOG, 2)
		else:
			_forage_pickup(index, p, &"item.birch_log", ICON_BIRCH_LOG, 2)
		index += 1

	for i in 14:
		var angle := _rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * _rng.randf_range(101.0, 175.0)
		if not _is_open(p):
			continue
		_forage_pickup(index, p, &"item.stone", ICON_STONE, 2)
		index += 1

	# Boulders the pickaxe can break for stone. Placed among the meadow rocks
	# rather than in the road, so they read as part of the landscape.
	for i in 10:
		var angle := _rng.randf() * TAU
		var p := Vector2(cos(angle), sin(angle)) * _rng.randf_range(110.0, 185.0)
		if not _is_open(p):
			continue
		var node: StaticBody3D = GATHER_SCENE.instantiate()
		node.name = "RealmRock%d" % i
		node.position = Vector3(p.x, 0.0, p.y)
		node.set("save_id", StringName("gather.realm.rock_%d" % i))
		node.set("kind", GatherNode.Kind.ROCK)
		node.set("required_tool_tag", &"pickaxe")
		node.set("sprite_texture", TEX_ROCK)
		node.set("sprite_height", 1.5)
		node.set("collision_radius", 0.75)
		node.set("collision_height", 1.1)
		node.set("hits_required", 3)
		node.set("drop_item", &"item.stone")
		node.set("drop_amount", 2)
		node.set("regrow_days", 5)
		node.set("verb", "Mine")
		node.set("missing_tool_hint", "You need a pickaxe for this")
		node.set("depleted_message", "The boulder splits into fieldstone")
		add_child(node)


func _forage_pickup(
	index: int,
	at: Vector2,
	item_id: StringName,
	texture: Texture2D,
	amount: int
) -> void:
	var pickup: StaticBody3D = PICKUP_SCENE.instantiate()
	pickup.name = "RealmForage%d" % index
	pickup.position = Vector3(at.x, 0.0, at.y)
	pickup.set("save_id", StringName("pickup.realm.forage_%d" % index))
	pickup.set("item_id", item_id)
	pickup.set("amount", amount)
	pickup.set("sprite_texture", texture)
	add_child(pickup)


## Lore-named reasons to walk into each outer region. Every name and detail
## below comes from zones.txt / worldbuilding.txt; where the lore has no name
## for a biome (the desert, ice shelf and coast) the site uses a canon road or
## boundary instead of inventing a new biome myth. Each site is a sign plus a
## readable note, and reading the note records a WorldState fact so the map and
## a future "everything found" marker can see it.
func _biome_landmarks() -> void:
	var stone := TownParts.material(Color(0.46, 0.42, 0.34, 1), 0.98)
	var timber := TownParts.material(Color(0.3, 0.2, 0.12, 1), 0.92)
	var sites: Array[Dictionary] = [
		{
			"name": "MarrowWoodMark", "words": "MARROW WOOD", "at": Vector2(420.0, -420.0),
			"title": "The Bone Trees", "role": "A warning cut into a pale post",
			"lines": PackedStringArray([
				"The bone trees stand at measured intervals, pale and smooth, with ridges like vertebrae. They do not sway; the whole grove adjusts its posture together.",
				"Locals tap them for marrow, but never cut one without a gathering. Do not lean against a Bone Tree, and never plant a fragment outside the forest.",
			]), "fact": &"discover.marrow_wood",
		},
		{
			"name": "BloodForestMark", "words": "BLOOD FOREST", "at": Vector2(470.0, -200.0),
			"title": "The Red Growth", "role": "A marker with a dark stain down its face",
			"lines": PackedStringArray([
				"The pale growths turn red here. Bark splits to show wet tissue; blood gathers in hollows and beads on branches like rain that forgot to fall.",
				"Do not touch the red seepage, even when it looks like water. The forest grows what it needs. It does not always know whose.",
			]), "fact": &"discover.blood_forest",
		},
		{
			"name": "RootCrownedMark", "words": "THE ROOT-CROWNED MOTHER", "at": Vector2(250.0, -470.0),
			"title": "The Sleeping Root", "role": "An old inscription half swallowed by flowers",
			"lines": PackedStringArray([
				"To an ancient god the whole forest is a spiderweb, trapping anyone foolish enough to wander inside. We have built a small village, waiting for an entity that sleeps centuries at a time.",
				"The flowers across the channel are not simply plants. They are parts of her body, and the channel is formed as she slowly moves beneath the ground.",
			]), "fact": &"discover.root_crowned_mother",
		},
		{
			"name": "NightMarketMark", "words": "A THRESHOLD, NOT A PLACE", "at": Vector2(300.0, -40.0),
			"title": "The Night Market", "role": "A sign that moves when you look away",
			"lines": PackedStringArray([
				"The Night Market has no permanent coordinates. It appears at unstable thresholds and moves on, so this post marks only a common approach route.",
				"Traders there buy teeth without asking where they came from. Take care what you sell: a tooth is an anchor, not a coin.",
			]), "fact": &"discover.night_market_threshold",
		},
		{
			"name": "LavenderMark", "words": "LAVENDER FIELD", "at": Vector2(470.0, 120.0),
			"title": "The Outer Boundary", "role": "A broken stone boundary and a legible sign",
			"lines": PackedStringArray([
				"The Lavender Field marks the outer boundary beyond Briarbank. Outsiders often reach it without understanding that they have reached a boundary.",
				"Being able to see the village from here does not guarantee a stable way back.",
			]), "fact": &"discover.lavender_field",
		},
		{
			"name": "WesternFordMark", "words": "WESTERN RIVER FORD", "at": Vector2(260.0, 260.0),
			"title": "The Western River", "role": "A water-worn post at the shallows",
			"lines": PackedStringArray([
				"The wide river must be crossed to reach Stonebridge and the Cider Mill. In winter the crossing can be impossible or unsafe.",
				"Stonebridge is the western crossing town. Do not confuse it with Thornridge in the east.",
			]), "fact": &"discover.western_river",
		},
		{
			"name": "BrambleValleyMark", "words": "BRAMBLED RIVER VALLEY", "at": Vector2(460.0, 420.0),
			"title": "The Southern Separator", "role": "A surveyor's stone by the water",
			"lines": PackedStringArray([
				"The valley is the defining separator for Briarwell's southern approach. Briarwell is a separate settlement, not a district of the Hollow.",
				"The Brambled River route is the way south; the western road leads to the Cider Mill and Stonebridge.",
			]), "fact": &"discover.brambled_valley",
		},
		{
			"name": "AshfallRoadMark", "words": "ASHFALL", "at": Vector2(60.0, 300.0),
			"title": "The Marsh Road", "role": "A soot-darkened direction post",
			"lines": PackedStringArray([
				"Ashfall is a marsh town under the cliffs. Its buildings lean together for support, its chimneys climb like skeletal trees, and lamps glow behind stained glass etched with old warding marks.",
				"At its centre stands the Furnace Cathedral. The city only functions while the furnace is lit, and questions are discouraged.",
			]), "fact": &"discover.ashfall_road",
		},
		{
			"name": "SilentForestMark", "words": "SILENT FOREST", "at": Vector2(-260.0, -300.0),
			"title": "The Quiet Approach", "role": "A post bound with old silk",
			"lines": PackedStringArray([
				"This is one of the managed approaches into Mycelgrove Hollow. The forest here listens more than it speaks.",
				"Whisperwings are sometimes seen among these trees by children and False Children. Adults usually mistake them for leaves or shadows.",
			]), "fact": &"discover.silent_forest",
		},
		{
			"name": "StonebridgeRoadMark", "words": "STONEBRIDGE", "at": Vector2(-300.0, -20.0),
			"title": "The Western Road", "role": "A milepost on the old road",
			"lines": PackedStringArray([
				"The old road west leads to Stonebridge, the crossing town, and past it to the Cider Mill.",
				"The river can be impossible or unsafe to cross in winter, so the crossing town matters most when the thaw comes.",
			]), "fact": &"discover.stonebridge_road",
		},
		{
			"name": "BriarwellRoadMark", "words": "BRIARWELL", "at": Vector2(-300.0, 300.0),
			"title": "The Southern Farms", "role": "A post with a farmer's mark",
			"lines": PackedStringArray([
				"Briarwell lies south across the Brambled River Valley. Its people keep village farms and their own customs.",
				"Briarwell, Thornridge, Ashfall, Stonebridge and Briarbank are separate settlements. Do not mistake them for districts of Mycelgrove Hollow.",
			]), "fact": &"discover.briarwell_road",
		},
		{
			"name": "FarmRoadMark", "words": "THE FARM", "at": Vector2(-460.0, 440.0),
			"title": "The Farm", "role": "A fence-side sign",
			"lines": PackedStringArray([
				"The Farm is one of the managed approaches around the village, worked from the older farmstead roads.",
				"Honey, silk and teeth move through the Hollow by exchange. Food grown here is comfort, and comfort requires binding.",
			]), "fact": &"discover.farm",
		},
	]
	for site in sites:
		var at: Vector2 = site["at"]
		_clear.append(Vector3(at.x, 4.0, at.y))
		_lore_site_sign(String(site["name"]), String(site["words"]), at, stone, timber)
		_lore_note(
			String(site["name"]) + "Note", Vector3(at.x, 0.0, at.y - 2.4),
			String(site["title"]), String(site["role"]), site["lines"],
			StringName(site["fact"])
		)


func _biome_props() -> void:
	# Desert: cacti, boulders, and the odd dead tree.
	for i in 44:
		var p := Vector2(_rng.randf_range(190.0, 505.0), _rng.randf_range(-170.0, 170.0))
		if not _is_open(p):
			continue
		var roll := _rng.randf()
		if roll < 0.45:
			_prop(TownProp.Kind.CACTUS, p, {"size": Vector3(1.0, _rng.randf_range(1.8, 3.4), 1.0)})
		elif roll < 0.72:
			_billboard(TEX_ROCK, p, _rng.randf_range(0.7, 1.8) * 1.08, 0.0)
		else:
			_prop(TownProp.Kind.DEAD_TREE, p, {"size": Vector3(1.0, _rng.randf_range(2.6, 4.5), 1.0)})

	# Arctic: snow-laden pines and stones.
	for i in 50:
		var p := Vector2(_rng.randf_range(-505.0, 170.0), _rng.randf_range(-505.0, -190.0))
		if not _is_open(p):
			continue
		if _rng.randf() < 0.4:
			_prop(TownProp.Kind.PINE, p, {
				"size": Vector3(1.0, _rng.randf_range(5.0, 9.0), 1.0),
				"leaf_tint": SNOW_TINT,
				"wood_item": &"item.birch_log",
			})
		else:
			_billboard(TEX_ROCK, p, _rng.randf_range(0.6, 1.6) * 1.08, 0.0)

	# Marsh: reeds, snags, and a little standing water.
	for i in 64:
		var p := Vector2(_rng.randf_range(-170.0, 170.0), _rng.randf_range(190.0, 505.0))
		if not _is_open(p):
			continue
		var roll := _rng.randf()
		if roll < 0.55:
			_reed_points.append(p)
		elif roll < 0.8:
			_prop(TownProp.Kind.DEAD_TREE, p, {"size": Vector3(1.0, _rng.randf_range(2.4, 4.0), 1.0)})
		else:
			_billboard(TEX_MUSHROOM, p, 0.42, 0.3)

	for i in 7:
		var at := Vector2(_rng.randf_range(-140.0, 140.0), _rng.randf_range(230.0, 470.0))
		var radius := _rng.randf_range(5.0, 13.0)
		TownParts.cylinder(self, "BogWater", Vector3(at.x, 0.045, at.y), radius, radius, 0.04, _water(Color(0.16, 0.24, 0.22, 0.7)), Vector3.ZERO, 22)
		_clear.append(Vector3(at.x, radius + 1.0, at.y))


# --- props -----------------------------------------------------------------


## Queues one upright billboard for the batched ground-cover pass. `spread` is
## the radius of a small random offset, so a mushroom ring reads as a cluster.
func _billboard(texture: Texture2D, at: Vector2, height: float, spread: float) -> void:
	var angle := _rng.randf() * TAU
	var offset := Vector2(cos(angle), sin(angle)) * _rng.randf_range(0.0, spread)
	_ground_art.append({
		"texture": texture,
		"x": at.x + offset.x,
		"z": at.y + offset.y,
		"height": height,
	})


## One MultiMesh per texture, so every mushroom, flower, fern, stump, and rock
## in the realm costs five draw calls instead of hundreds.
func _batch_ground_art() -> void:
	if _ground_art.is_empty():
		return

	var groups: Dictionary = {}
	for entry in _ground_art:
		# Keyed by texture instance, not by resource path: the tinted flower
		# variants are built at runtime and share an empty `resource_path`, so a
		# path key would fold every colour into whichever texture came first.
		var key: int = entry["texture"].get_instance_id()
		if not groups.has(key):
			groups[key] = {"texture": entry["texture"], "items": []}
		(groups[key]["items"] as Array).append(entry)

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var index := 0
	for key in groups:
		var group: Dictionary = groups[key]
		var texture: Texture2D = group["texture"]
		var items: Array = group["items"]
		var aspect := float(texture.get_width()) / float(maxi(texture.get_height(), 1))

		var mat := StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.42
		# Same reason as the far trees: a MultiMesh ignores billboard mode, so a
		# single quad reads as a page of art from the wrong side. Two crossed
		# quads per item still cost one draw call per texture.
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = quad
		batch.instance_count = items.size() * 2
		for i in items.size():
			var entry: Dictionary = items[i]
			var height: float = entry["height"]
			var width := height * aspect
			var yaw := _rng.randf() * TAU
			var sink := height * 0.06
			var at := Vector3(entry["x"], height * 0.5 - sink, entry["z"])
			for face in 2:
				var basis := (
					Basis(Vector3.UP, yaw + float(face) * PI * 0.5)
					* Basis.from_scale(Vector3(width, height, 1.0))
				)
				batch.set_instance_transform(i * 2 + face, Transform3D(basis, at))

		var instance := MultiMeshInstance3D.new()
		instance.name = "GroundArt%d" % index
		instance.multimesh = batch
		instance.material_override = mat
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		index += 1


## Adds one `TownProp`. `extra` sets exported values *before* the prop enters
## the tree, because `TownProp` builds its geometry in `_ready()`.
func _prop(kind: int, at: Vector2, extra: Dictionary = {}) -> TownProp:
	_prop_counter += 1
	var prop: TownProp = PROP_SCRIPT.new()
	prop.name = "Realm%03d" % _prop_counter
	prop.position = Vector3(at.x, 0.0, at.y)
	prop.kind = kind
	prop.seed_value = _rng.randi_range(1, 90000)
	for key in extra:
		prop.set(key, extra[key])
	add_child(prop)
	return prop
