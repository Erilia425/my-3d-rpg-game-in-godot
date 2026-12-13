class_name QuestlineHub
extends Node3D
## One reusable hub attaches verified source-supplied questlines to existing
## `QuestNpc`, `QuestLog`, `QuestlineExpansion`, `AreaGate`, `SceneRouter`,
## `Game`, `WorldState`, `DialogueWindow`, inventory, `Progression`, `Ledger`,
## `SaveManager`, `DiscoveryLog`, `SpokenWords`, `CharacterKnowledge`, `LocaleText`,
## `UiPause`. No autoload, parallel quest manager, generated art, or duplicate NPC
## type. Every quest has its own original mini-scene; no unrelated scene is rewritten.

const GATE_SPACING := 3.0

func _ready() -> void:
	WorldState.set_fact(&"noble_rule.answered", true)
	_build_npcs()
	_build_gates()
	_build_lore_notes()


## One readable note per giver near the hub row. These are the small details of
## an ordinary day, not quest objectives. They use the shipped `CaveNote` prop.
func _build_lore_notes() -> void:
	var base := Vector3(-30.0, 0.95, 24.0)
	var count := QuestlineExpansion.QUESTLINE_DEFS.size()
	for i in count:
		var definition: Dictionary = QuestlineExpansion.QUESTLINE_DEFS[i]
		var npc_name := String(definition.get("npc", "Villager"))
		var lines := QuestGiverLore.note_lines(npc_name)
		if lines.is_empty():
			continue
		var note := CaveNote.new()
		note.name = "GiverLoreNote_%s" % npc_name.to_snake_case()
		note.position = base + Vector3(
			float(i % 4) * GATE_SPACING + 0.9,
			0.0,
			float(i / 4) * GATE_SPACING + 0.9
		)
		note.set("note_title", QuestGiverLore.note_title(npc_name))
		note.set("note_role", "Something left lying about")
		note.set("lines", lines)
		note.set("flat_paper", true)
		add_child(note)


func _build_npcs() -> void:
	var base := Vector3(-30.0, 0.05, 24.0)
	var count := QuestlineExpansion.QUESTLINE_DEFS.size()
	for i in count:
		var definition: Dictionary = QuestlineExpansion.QUESTLINE_DEFS[i]
		var id := StringName(definition.get("id", &""))
		# A quest whose giver already stands in the world must not also spawn a
		# generic copy here. The matching gate is still built below, so the
		# adventure stays reachable from the hub row.
		if bool(definition.get("giver_in_world", false)):
			continue
		var npc_name := String(definition.get("npc", "Villager"))
		var title := String(definition.get("title", npc_name))
		var summary := String(definition.get("summary", title))
		var npc := QuestNpc.new()
		npc.name = "QuestlineNpc_%s" % id
		npc.npc_name = npc_name
		npc.role = QuestGiverLore.role_for(npc_name)
		npc.greeting_lines = QuestGiverLore.greetings(npc_name, summary)
		npc.scheduled = false
		npc.wander = false
		npc.position = base + Vector3(float(i % 4) * GATE_SPACING, 0.0, float(i / 4) * GATE_SPACING)
		var reward := QuestlineExpansion.reward(id)
		npc.extra_quests.append({
			"id": id,
			"offer_lines": PackedStringArray([
				title,
				summary,
				"I have listed what I need. Nothing unverified has been added.",
			]),
			"waiting_lines": PackedStringArray([
				"Keep going; check the scene notes in order.",
				"Return when every required step is done.",
			]),
			"turn_in_lines": QuestGiverLore.turn_in(npc_name, PackedStringArray([
				"Done. Thank you.",
				"Your choices and findings are recorded.",
			])),
			"reward_coins": int(reward.get("coins", 25)),
			"reward_xp": int(reward.get("xp", 40)),
			"reward_favor": int(reward.get("favor", 1)),
			"reward_item": StringName(reward.get("item", &"")),
			"reward_amount": int(reward.get("amount", 1)),
			"trust_on_complete": int(reward.get("trust", 1)),
			"mood_on_complete": int(reward.get("mood", 1)),
		})

		# A Noble can also point the player to the shipped spider dungeon. This
		# is another route to one quest, not a duplicate dungeon or reward.
		if npc_name == "Noble":
			var spider_def := BossQuests.get_def(BossQuests.SEAMSTRESS_SPIDERS)
			var reward_items: Array = spider_def.get("items", [])
			var reward_amounts: Array = spider_def.get("amounts", [])
			npc.extra_quests.append({
				"id": BossQuests.SEAMSTRESS_SPIDERS,
				"offer_lines": PackedStringArray(spider_def.get("offer", [])),
				"waiting_lines": PackedStringArray(spider_def.get("waiting", [])),
				"turn_in_lines": PackedStringArray(spider_def.get("complete", [])),
				"reward_coins": int(spider_def.get("coins", 0)),
				"reward_item": StringName(reward_items[0]) if not reward_items.is_empty() else &"",
				"reward_amount": int(reward_amounts[0]) if not reward_amounts.is_empty() else 1,
				"reward_favor": 0,
				"trust_on_complete": 1,
				"mood_on_complete": 0,
			})
		add_child(npc)


func _build_gates() -> void:
	var base := Vector3(-30.0, 0.1, 12.0)
	var count := QuestlineExpansion.QUESTLINE_DEFS.size()
	for i in count:
		var definition: Dictionary = QuestlineExpansion.QUESTLINE_DEFS[i]
		var id := StringName(definition.get("id", &""))
		var scene_path := String(definition.get("scene", ""))
		var gate := AreaGate.new()
		gate.name = "Gate_%s" % id
		gate.target_scene = scene_path
		gate.interior = true
		gate.position = base + Vector3(float(i % 4) * GATE_SPACING, 0.0, float(i / 4) * GATE_SPACING)
		gate.collision_layer = 1
		gate.collision_mask = 2
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.4, 2.0, 1.4)
		shape.shape = box
		gate.add_child(shape)
		add_child(gate)
