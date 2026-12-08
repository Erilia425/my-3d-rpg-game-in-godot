class_name QuestlineAdventure
extends Node3D
## Reusable original mini-adventure shell. Each thin scene supplies `quest_id`;
## all objectives come from the source-supplied questline. No new renderer,
## autoload, physics setting, generated art, item, NPC, enemy type, or save block.

@export var quest_id: StringName = &""

func _ready() -> void:
	_build_shell()
	_build_quest()
	_add_exit()
	if Game.state == Game.State.PLAYING:
		return
	Game.set_state(Game.State.PLAYING)


func _build_shell() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(24.0, 0.4, 24.0)
	floor_shape.shape = floor_box
	floor_shape.position = Vector3(0.0, -0.2, 0.0)
	floor_body.add_child(floor_shape)

	var floor_visual := MeshInstance3D.new()
	floor_visual.name = "FloorVisual"
	var plane := PlaneMesh.new()
	plane.size = Vector2(24.0, 24.0)
	floor_visual.mesh = plane
	floor_visual.position = Vector3(0.0, 0.01, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.16, 0.13)
	floor_visual.material_override = material
	add_child(floor_visual)

	var light := OmniLight3D.new()
	light.name = "QuestLight"
	light.position = Vector3(0.0, 4.5, 0.0)
	light.light_energy = 1.4
	light.omni_range = 24.0
	light.shadow_enabled = false
	add_child(light)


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
	step.position = at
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
	choice_node.position = at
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
	enemy.position = at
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


func _add_exit() -> void:
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(0.0, 0.1, 8.0)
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
	# No visual is added; shipped interaction ray can see the collider + prompt is
	# not exposed by `InteriorExit`. A `QuestlineStep`-style return is not used.
