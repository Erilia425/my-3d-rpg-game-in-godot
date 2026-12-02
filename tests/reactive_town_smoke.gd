extends Node
## Reactive town smoke test.
##
## Run from a terminal:
##   godot --headless --path . tests/reactive_town_smoke.tscn
## Or open this scene in the editor and press F6.
##
## Covers the six reactive-town behaviours that sit on top of `WorldState`:
## a villager's greeting following trust, a finished quest recording its trust,
## mood and outcome, the market props that appear and disappear, a notice going
## unanswered, the version-1 to version-2 save migration (boss outcomes folding
## into `WorldState`), and the F4 cheat console. Prints
## `REACTIVE_TOWN_SMOKE_OK` on success.
##
## Everything runs in memory. No save slot is written and no real scene is
## loaded, so a failed run cannot damage a save.

const QUEST := &"quest.test_trust"
const PERSON := &"npc.test_bell"
const BOSS := &"spider_mother"

var _failures: PackedStringArray = []
var _spoken: PackedStringArray = PackedStringArray()


## A stand-in for the player: the only thing these systems ask of an interactor
## is for its inventory, which is exactly the public API the real player exposes.
class StubInteractor:
	extends Node
	var inventory: InventoryComponent

	func get_inventory_component() -> InventoryComponent:
		return inventory


func _ready() -> void:
	await get_tree().process_frame
	Events.dialogue_requested.connect(_on_dialogue_requested)

	_check_villager_greeting()
	_check_quest_completion_memory()
	_check_refusal()
	_check_garden_neglect()
	await _check_town_reactions()
	_check_bounty_lapse()
	_check_boss_migration()
	_check_cheats()
	_check_people_accessor()
	await _check_chapel_bell()

	print("REACTIVE_CHECKS_FAILED=%d" % _failures.size())
	print("REACTIVE_TOWN_SMOKE_OK" if _failures.is_empty() else "REACTIVE_TOWN_SMOKE_FAILED")

	if _failures.is_empty():
		get_tree().quit(0)
	else:
		push_error("REACTIVE_TOWN_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _on_dialogue_requested(_speaker: String, _role: String, lines: PackedStringArray) -> void:
	_spoken = lines


# --- a villager's manner ---------------------------------------------------


func _make_villager() -> QuestNpc:
	var npc := QuestNpc.new()
	npc.npc_name = "Test Bell"
	npc.greeting_lines = PackedStringArray(["An ordinary hello."])
	npc.trust_high_lines = PackedStringArray(["You again. Sit down, I have something warm."])
	npc.trust_low_lines = PackedStringArray(["The door is behind you."])
	return npc


func _check_villager_greeting() -> void:
	WorldState.reset()
	QuestLog.reset()

	var npc := _make_villager()
	add_child(npc)

	_check(npc.get_person_id() == PERSON, "a villager's remembered id is npc.<name>")

	npc.interact(null)
	_check(_spoken.size() == 1, "a plain villager says one line")
	_check(_spoken[0] == "An ordinary hello.", "a stranger gets the ordinary greeting")

	WorldState.remember(PERSON, WorldState.DEED_HELPED, 2)
	npc.interact(null)
	_check(_spoken[0].begins_with("You again"), "a trusted villager greets you warmly")

	WorldState.remember(PERSON, WorldState.DEED_LIED, -4)
	_check(WorldState.get_trust(PERSON) == -2, "a lie takes the trust back down")
	npc.interact(null)
	_check(_spoken[0] == "The door is behind you.", "a villager you wronged greets you coldly")

	WorldState.reset()
	npc.interact(null)
	_check(_spoken[0] == "An ordinary hello.", "with no memory the ordinary greeting returns")

	npc.queue_free()


func _check_quest_completion_memory() -> void:
	WorldState.reset()
	QuestLog.reset()

	var npc := _make_villager()
	npc.offers_quest = QUEST
	npc.offer_lines = PackedStringArray(["A mushroom would do."])
	npc.waiting_lines = PackedStringArray(["Still nothing?"])
	npc.turn_in_lines = PackedStringArray(["That is the one. Thank you."])
	npc.deliver_item = &"item.mushroom"
	npc.deliver_amount = 1
	npc.reward_coins = 3
	npc.trust_on_complete = 1
	npc.mood_on_complete = 1
	add_child(npc)

	var inventory := InventoryComponent.new()
	var player := StubInteractor.new()
	player.inventory = inventory
	add_child(inventory)
	add_child(player)

	npc.interact(player)
	_check(QuestLog.is_active(QUEST), "the conversation starts the quest")
	_check(_spoken[0] == "A mushroom would do.", "the offer line is spoken")

	npc.interact(player)
	_check(_spoken[0] == "Still nothing?", "an empty bag hears the waiting line")
	_check(not QuestLog.is_completed(QUEST), "an empty bag does not finish the quest")

	var mushroom := ItemDatabase.get_item(&"item.mushroom")
	_check(mushroom != null, "the test mushroom exists in the item database")
	if mushroom != null:
		inventory.add_item(mushroom, 1)

	npc.interact(player)
	_check(QuestLog.is_completed(QUEST), "the delivery finishes the quest")
	_check(_spoken[0] == "That is the one. Thank you.", "the turn-in line is spoken")
	_check(
		WorldState.is_outcome(QUEST, WorldState.OUTCOME_COMPLETED),
		"the quest records a completed outcome"
	)
	_check(WorldState.get_trust(PERSON) == 1, "turning the quest in earns trust")
	_check(WorldState.get_mood() == 1, "turning the quest in lifts the town's mood")
	_check(
		WorldState.remembers(PERSON, WorldState.DEED_HELPED),
		"the villager remembers being helped"
	)

	# A second turn-in cannot pay twice: the quest is already completed.
	var before_trust := WorldState.get_trust(PERSON)
	npc.interact(player)
	_check(WorldState.get_trust(PERSON) == before_trust, "a finished quest cannot pay trust twice")
	_check(WorldState.get_mood() == 1, "a finished quest cannot lift the mood twice")

	_check(
		WorldState.record_outcome(QUEST, WorldState.OUTCOME_FAILED) == false,
		"a completed quest cannot be re-recorded as failed"
	)

	npc.queue_free()
	player.queue_free()
	inventory.queue_free()


# --- saying no to an errand ------------------------------------------------


## A refusal is a choice, not an absence: the quest leaves the journal, the record
## keeps the word `refused`, trust falls, and the villager never offers again.
func _check_refusal() -> void:
	WorldState.reset()
	QuestLog.reset()

	var npc := _make_villager()
	npc.offers_quest = QUEST
	npc.allows_refusal = true
	npc.offer_lines = PackedStringArray(["A flower would do."])
	npc.refuse_lines = PackedStringArray(["Then the hive goes without."])
	npc.refused_after_lines = PackedStringArray(["I will not ask twice."])
	npc.deliver_item = &"item.flower"
	npc.trust_on_refuse = -2
	npc.mood_on_refuse = -1
	add_child(npc)

	var inventory := InventoryComponent.new()
	var player := StubInteractor.new()
	player.inventory = inventory
	add_child(inventory)
	add_child(player)

	_check(not npc.can_refuse(), "there is nothing to refuse before the errand is offered")
	_check(
		npc.get_secondary_interaction_text().is_empty(),
		"a villager with nothing to refuse shows no second verb"
	)
	_check(npc.secondary_interact(player) == false, "a refusal does nothing before the offer")

	npc.interact(player)
	_check(QuestLog.is_active(QUEST), "the offer starts the errand")
	_check(npc.can_refuse(), "an errand in progress can be refused")
	_check(
		npc.get_secondary_interaction_text() == "Refuse the errand",
		"the refusal names itself for the prompt"
	)

	_check(npc.secondary_interact(player) == true, "the second verb refuses the errand")
	_check(not QuestLog.is_active(QUEST), "a refused errand leaves the journal")
	_check(not QuestLog.is_completed(QUEST), "a refused errand is not marked done")
	_check(
		WorldState.is_outcome(QUEST, WorldState.OUTCOME_REFUSED),
		"the refusal is recorded as an outcome"
	)
	_check(WorldState.get_trust(PERSON) == -2, "a refusal costs trust")
	_check(WorldState.get_mood() == -1, "a refusal weighs on the town's mood")
	_check(
		WorldState.remembers(PERSON, WorldState.DEED_REFUSED),
		"the villager remembers being told no"
	)
	_check(_spoken[0] == "Then the hive goes without.", "the refusal line is spoken")

	# It cannot be refused twice, and it cannot be offered again.
	_check(npc.secondary_interact(player) == false, "the same errand cannot be refused twice")
	_check(WorldState.get_trust(PERSON) == -2, "a second refusal costs nothing more")
	npc.interact(player)
	_check(_spoken[0] == "I will not ask twice.", "a refused errand is never offered again")
	_check(not QuestLog.is_active(QUEST), "talking afterwards does not restart the errand")

	# A villager who never allows refusal keeps the old one-verb behaviour.
	var plain := _make_villager()
	plain.offers_quest = &"quest.test_plain"
	add_child(plain)
	plain.interact(player)
	_check(QuestLog.is_active(&"quest.test_plain"), "a plain quest still starts")
	_check(
		not plain.can_refuse() and plain.secondary_interact(player) == false,
		"a villager without allows_refusal offers no refusal"
	)
	plain.queue_free()

	npc.queue_free()
	player.queue_free()
	inventory.queue_free()


# --- a bed left to itself ---------------------------------------------------


func _check_garden_neglect() -> void:
	WorldState.reset()
	WorldClock.reset()
	# Start a few days in, so "planted two days ago" is a day that exists: `-1`
	# means an empty bed, so a planting cannot be dated before day one.
	WorldClock.set_day(5)

	var inventory := InventoryComponent.new()
	var player := StubInteractor.new()
	player.inventory = inventory
	add_child(inventory)
	add_child(player)

	# A tended bed gives three mushrooms.
	var tended := GardenPlot.new()
	tended.save_id = &""
	add_child(tended)
	_check(not tended.is_neglected(), "a fresh plot is not neglected")
	tended.load_data({"planted_day": WorldClock.get_day() - tended.grow_days})
	_check(tended.is_ready(), "the bed can be made ready for the test")
	var before := inventory.get_amount(&"item.mushroom")
	_check(tended.harvest(player), "a tended bed can be harvested")
	_check(
		inventory.get_amount(&"item.mushroom") - before == GardenPlot.YIELD,
		"a tended bed gives its full crop"
	)
	tended.queue_free()

	# The same bed gives one fewer when the town's errands have gone unanswered.
	WorldState.set_fact(&"fact.bounty.ignored")
	var neglected := GardenPlot.new()
	neglected.save_id = &""
	add_child(neglected)
	_check(neglected.is_neglected(), "a neglected plot knows it")
	neglected.load_data({"planted_day": WorldClock.get_day() - neglected.grow_days})
	before = inventory.get_amount(&"item.mushroom")
	_check(neglected.harvest(player), "a neglected bed can still be harvested")
	_check(
		inventory.get_amount(&"item.mushroom") - before == GardenPlot.NEGLECTED_YIELD,
		"a neglected bed gives one mushroom fewer"
	)
	_check(
		inventory.get_amount(GardenPlot.SEED) >= 1,
		"a neglected bed still leaves a mushroom to plant again"
	)
	neglected.queue_free()

	WorldState.reset()
	player.queue_free()
	inventory.queue_free()


# --- the market's props ----------------------------------------------------


func _check_town_reactions() -> void:
	WorldState.reset()

	var reactions := TownReactions.new()
	add_child(reactions)
	await get_tree().process_frame

	_check(reactions.get_prop_count() >= 4, "the reaction node builds its props")
	_check(
		reactions.get_blocked_ids().is_empty(),
		"every reaction prop found clear floor in the test scene"
	)

	# A quiet town shows neither the good nor the bad market.
	reactions.refresh()
	_check(
		not reactions.is_shown(TownReactions.MARKET_LANTERNS),
		"a quiet town keeps the market lanterns unlit"
	)
	_check(
		not reactions.is_shown(TownReactions.MARKET_CRATES),
		"a quiet town shows no empty crates"
	)

	WorldState.add_mood(3)
	Events.town_state_changed.emit()
	_check(
		reactions.is_shown(TownReactions.MARKET_LANTERNS),
		"a lifted town lights the market lanterns"
	)
	_check(
		not reactions.is_shown(TownReactions.MARKET_CRATES),
		"a lifted town shows no empty crates"
	)

	WorldState.add_mood(-7)
	Events.town_state_changed.emit()
	_check(
		not reactions.is_shown(TownReactions.MARKET_LANTERNS),
		"a town that has fallen dark puts the lanterns out"
	)
	_check(
		reactions.is_shown(TownReactions.MARKET_CRATES),
		"a town that has fallen shows its empty crates"
	)

	WorldState.set_fact(&"fact.bounty.filled")
	Events.town_state_changed.emit()
	_check(
		reactions.is_shown(TownReactions.BOARD_GOODS),
		"delivered goods appear once a bounty is paid"
	)
	_check(
		not reactions.is_shown(TownReactions.BOARD_TORN),
		"no torn notice appears while every errand is answered"
	)

	WorldState.set_fact(&"fact.bounty.ignored")
	Events.town_state_changed.emit()
	_check(
		reactions.is_shown(TownReactions.BOARD_TORN),
		"a torn notice appears once an errand is neglected"
	)

	WorldState.reset()
	Events.town_state_changed.emit()
	_check(
		not reactions.is_shown(TownReactions.BOARD_GOODS),
		"clearing the record takes the delivered goods away"
	)
	_check(
		not reactions.is_shown(TownReactions.BOARD_TORN),
		"clearing the record repairs the notice"
	)

	reactions.queue_free()
	await get_tree().process_frame


# --- a notice left standing ------------------------------------------------


func _check_bounty_lapse() -> void:
	WorldState.reset()
	WorldClock.reset()

	var board := BountyBoard.new()
	add_child(board)

	_check(
		board.check_lapsed(WorldClock.get_day() + 30) == 0,
		"an errand cannot lapse before the board has been read"
	)

	board.note_reading()
	var seen := WorldClock.get_day()
	_check(
		board.check_lapsed(seen + BountyBoard.IGNORE_DAYS - 1) == 0,
		"an errand is not late before its days are up"
	)
	_check(
		board.check_lapsed(seen + BountyBoard.IGNORE_DAYS) == 4,
		"every unanswered errand lapses after three days"
	)
	_check(
		WorldState.is_outcome(&"bounty.fieldstone", WorldState.OUTCOME_IGNORED),
		"the fieldstone errand is remembered as ignored"
	)
	_check(
		WorldState.is_outcome(&"bounty.mushrooms", WorldState.OUTCOME_IGNORED),
		"the mushroom errand is remembered as ignored"
	)
	_check(board.is_lapsed(0), "the panel can tell a lapsed errand from a fresh one")
	_check(WorldState.get_fact(&"fact.bounty.ignored"), "the neglect is a world fact")
	_check(WorldState.get_mood() == -4, "four neglected errands weigh on the town")

	_check(
		board.check_lapsed(seen + 60) == 0,
		"an errand already counted as ignored never lapses twice"
	)
	_check(WorldState.get_mood() == -4, "a second check does not lower the mood again")

	var saved := board.save_data()
	var fresh := BountyBoard.new()
	fresh.load_data(saved)
	_check(
		fresh.check_lapsed(seen + BountyBoard.IGNORE_DAYS) == 0,
		"a restored board knows which errands already lapsed"
	)
	fresh.queue_free()

	board.queue_free()


# --- bosses join the record ------------------------------------------------


func _check_boss_migration() -> void:
	WorldState.reset()
	BossRewards.reset()

	_check(
		not WorldState.OUTCOMES.has(&"spared"),
		"a boss ending is not offered as a quest outcome"
	)
	_check(
		WorldState.is_known_outcome(&"spared") and WorldState.is_known_outcome(&"ignored"),
		"the record accepts both a quest outcome and a boss ending"
	)

	# A version-1 file kept boss outcomes in their own block.
	var legacy := {
		"version": 1,
		"scene": "res://scenes/town.tscn",
		"world": {"bosses": {"spider_mother": "spared"}},
		"saveables": {},
	}
	var migrated := SaveManager._migrate(legacy.duplicate(true), 1)
	_check(
		int(migrated.get("version", 0)) == SaveManager.SAVE_VERSION,
		"a version-1 save migrates to the current version"
	)

	var world: Dictionary = migrated.get("world", {})
	_check(not world.has("bosses"), "the migration retires the old bosses block")
	var state: Dictionary = world.get("state", {})
	var outcomes: Dictionary = state.get("outcomes", {})
	_check(
		String(outcomes.get("spider_mother", "")) == "spared",
		"the migration moves the boss outcome into the world state"
	)

	WorldState.reset()
	SaveManager.apply_save(migrated)
	_check(
		BossRewards.get_outcome(BOSS) == &"spared",
		"the boss outcome is readable through BossRewards after migrating"
	)
	_check(
		BossRewards.has_ability(&"thread_sight"),
		"a migrated ending still grants its ability"
	)

	# New saves write the outcome once, inside the state block.
	WorldState.reset()
	BossRewards.reset()
	_check(
		BossRewards.complete(BOSS, &"slain", null),
		"a boss outcome records into the world state"
	)
	_check(
		WorldState.is_outcome(BOSS, &"slain"),
		"the boss outcome is stored by WorldState"
	)

	var built := SaveManager.build_save_dict({}, {})
	var built_world: Dictionary = built.get("world", {})
	_check(
		not built_world.has("bosses"),
		"a new save no longer writes a separate bosses block"
	)
	var built_state: Dictionary = built_world.get("state", {})
	var built_outcomes: Dictionary = built_state.get("outcomes", {})
	_check(
		String(built_outcomes.get("spider_mother", "")) == "slain",
		"a new save carries the boss outcome inside the world state"
	)

	_check(
		not BossRewards.complete(BOSS, &"spared", null),
		"a boss with an outcome cannot be ended twice"
	)

	# The boss-shaped persistence API still round-trips, so tools and older
	# tests keep working.
	var boss_save := BossRewards.save_data()
	BossRewards.reset()
	_check(not BossRewards.has_outcome(BOSS), "resetting clears boss outcomes only")
	BossRewards.load_data(boss_save)
	_check(
		BossRewards.get_outcome(BOSS) == &"slain",
		"the boss-shaped save round trip still restores an outcome"
	)


# --- the cheat console -----------------------------------------------------


func _check_cheats() -> void:
	WorldState.reset()

	var reply := Debug.run_cheat("fact fact.cheat_probe 1")
	_check(WorldState.get_fact(&"fact.cheat_probe"), "a cheat can set a fact")
	_check(not reply.is_empty(), "a cheat answers with something readable")

	Debug.run_cheat("fact fact.cheat_probe 0")
	_check(
		WorldState.has_fact(&"fact.cheat_probe") and not WorldState.get_fact(&"fact.cheat_probe"),
		"a cheat can set a fact to false"
	)

	Debug.run_cheat("clearfact fact.cheat_probe")
	_check(not WorldState.has_fact(&"fact.cheat_probe"), "a cheat can forget a fact")

	Debug.run_cheat("trust npc.bell -3")
	_check(WorldState.get_trust(&"npc.bell") == -3, "a cheat can lower a villager's trust")

	Debug.run_cheat("mood 6")
	_check(WorldState.get_mood() == 6, "a cheat can raise the town's mood")

	Debug.run_cheat("outcome quest.cheat_probe ignored")
	_check(
		WorldState.is_outcome(&"quest.cheat_probe", WorldState.OUTCOME_IGNORED),
		"a cheat can record an outcome"
	)

	Debug.run_cheat("outcome quest.cheat_probe failed")
	_check(
		WorldState.is_outcome(&"quest.cheat_probe", WorldState.OUTCOME_IGNORED),
		"a cheat cannot overwrite an outcome"
	)

	Debug.run_cheat("nonsense")
	_check(WorldState.get_mood() == 6, "an unknown cheat changes nothing")

	# The calendar can be moved without waiting three real game days, which is
	# what makes the notice board's lapse observable in a playtest.
	WorldClock.reset()
	Debug.run_cheat("day 9")
	_check(WorldClock.get_day() == 9, "a cheat can move the calendar to a day")
	Debug.run_cheat("day 0")
	_check(WorldClock.get_day() == 1, "the calendar never goes below day one")
	WorldClock.reset()

	Debug.run_cheat("reset")
	_check(WorldState.get_mood() == 0, "a cheat can clear the world state")
	_check(not WorldState.is_outcome(&"quest.cheat_probe", WorldState.OUTCOME_IGNORED), "reset forgets outcomes")


# --- the record read back as a list ----------------------------------------


## Field Notes lists the town's memory, so the record needs one read-only view of
## everybody it remembers. Copies only: a reader must not be able to edit a
## villager's trust by holding the dictionary.
func _check_people_accessor() -> void:
	WorldState.reset()
	_check(WorldState.get_people().is_empty(), "a fresh town remembers nobody")

	WorldState.remember(&"npc.auntie_bell", WorldState.DEED_HELPED, 2)
	WorldState.remember(&"npc.thatch", WorldState.DEED_REFUSED, -2)

	var people := WorldState.get_people()
	_check(people.size() == 2, "the record lists both remembered villagers")

	var first: Dictionary = people[0]
	_check(first["id"] == &"npc.auntie_bell", "an entry carries the stable person id")
	_check(int(first["trust"]) == 2, "an entry carries the trust")
	_check(
		StringName(first["deed"]) == WorldState.DEED_HELPED,
		"an entry carries the last deed"
	)
	_check(
		WorldState.get_trust_word(first["id"]) == "Warm",
		"the trust word is available beside the entry"
	)

	first["trust"] = 99
	_check(
		WorldState.get_trust(&"npc.auntie_bell") == 2,
		"editing the copy cannot change the record"
	)
	WorldState.reset()


## The first multi-outcome story: one notice, three remembered endings, one
## location and one recipe. Ends with the Crow Collector's fallback so the
## recipe can never be lost for good.
func _check_chapel_bell() -> void:
	WorldState.reset()
	QuestLog.reset()
	WorldClock.reset()
	Progression.reset()

	var board := BountyBoard.new()
	add_child(board)
	_check(board.offer_story(), "reading the board starts the chapel errand")
	_check(
		QuestLog.is_active(QuestLog.CHAPEL_BELL),
		"the chapel errand is active"
	)
	_check(not board.offer_story(), "the chapel errand is offered once")
	var seen := WorldClock.get_day()
	_check(
		board.check_lapsed(seen + BountyBoard.IGNORE_DAYS) >= 1,
		"the chapel errand lapses after three days"
	)
	_check(
		WorldState.is_outcome(QuestLog.CHAPEL_BELL, WorldState.OUTCOME_IGNORED),
		"a lapsed chapel errand is remembered as ignored"
	)
	_check(
		WorldState.get_trust(&"npc.sister_holloway") < 0,
		"Sister Holloway feels the neglect"
	)
	board.queue_free()

	WorldState.reset()
	QuestLog.reset()
	var refuse_board := BountyBoard.new()
	add_child(refuse_board)
	refuse_board.offer_story()
	_check(refuse_board.can_refuse_story(), "the story notice can be refused")
	_check(refuse_board.secondary_interact(null), "right-click refuses the notice")
	_check(
		WorldState.is_outcome(QuestLog.CHAPEL_BELL, WorldState.OUTCOME_REFUSED),
		"a refusal is remembered"
	)
	_check(
		WorldState.get_trust(&"npc.sister_holloway") <= -2,
		"Sister Holloway remembers the refusal"
	)
	refuse_board.queue_free()

	WorldState.reset()
	QuestLog.reset()
	Progression.reset()
	QuestLog.start(QuestLog.CHAPEL_BELL)

	var keeper := ChapelKeeper.new()
	keeper.npc_name = "Sister Holloway"
	keeper.role = "Chapel Keeper"
	add_child(keeper)
	var inventory := InventoryComponent.new()
	add_child(inventory)
	inventory.add_item(ItemDatabase.get_item(&"item.hearth_silk_thread"), 2)
	var player := StubInteractor.new()
	player.inventory = inventory
	add_child(player)
	await get_tree().process_frame

	keeper.interact(player)
	_check(
		WorldState.is_outcome(QuestLog.CHAPEL_BELL, WorldState.OUTCOME_COMPLETED),
		"the chapel errand completes on turn-in"
	)
	_check(
		WorldState.get_fact(&"fact.chapel_bell.rings"),
		"the bell rope is mended"
	)
	_check(
		WorldState.get_fact(&"fact.chapel_crypt.open"),
		"the undercroft opens"
	)
	_check(
		WorldState.get_fact(&"fact.silk_candle.recipe_known"),
		"the candle recipe is learned"
	)
	_check(
		inventory.get_amount(&"item.hearth_silk_thread") == 0,
		"the threads are spent"
	)

	var chapel_scene := load("res://features/world/interiors/rooms/chapel.tscn") as PackedScene
	_check(chapel_scene != null, "the chapel loads")
	if chapel_scene != null:
		var chapel := chapel_scene.instantiate()
		add_child(chapel)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.7, false).timeout
		_check(
			chapel.get_node_or_null("CryptDoor/CryptGate") != null,
			"the undercroft gate opens in the chapel"
		)
		_check(
			chapel.get_node_or_null("ChapelBell/BellRing") != null,
			"the mended bell rings"
		)
		chapel.queue_free()
	await get_tree().process_frame

	WorldState.reset()
	QuestLog.reset()
	Progression.reset()
	WorldState.record_outcome(QuestLog.CHAPEL_BELL, WorldState.OUTCOME_IGNORED)
	var recipe := RecipeDatabase.get_recipe(&"recipe.silk_candle")
	_check(
		recipe != null and recipe.required_fact == &"fact.silk_candle.recipe_known",
		"the candle recipe waits on a world fact"
	)
	var crow := RecipeBroker.new()
	crow.npc_name = "The Crow Collector"
	add_child(crow)
	await get_tree().process_frame
	_check(crow.is_offering(), "the Crow Collector offers the lost recipe")
	Progression.add_coins(crow.price + 5)
	_check(crow.secondary_interact(null), "the lost recipe can be bought")
	_check(
		WorldState.get_fact(&"fact.silk_candle.recipe_known"),
		"the purchase teaches the recipe"
	)
	_check(
		Progression.get_coins() == 5,
		"the Crow Collector takes his price"
	)
	crow.queue_free()
	await get_tree().process_frame

	WorldState.reset()
	QuestLog.reset()
	Progression.reset()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
