class_name MagicTeacher
extends QuestNpc
## A villager who teaches the rules of Hollow magic, one lesson per conversation.
##
## `MagicLessons` holds every curriculum; this class is the conversation in front
## of it. The Blind Seamstress was the first named teacher and teaches honey,
## silk, teeth, the Ledger and what she knows of Fern. Thatch teaches the hive's
## fuel, Corin Vale teaches that a tooth is a name, and Silas Graye teaches what
## the Ledger records. All of them are villagers first: a teacher keeps any quest
## their `QuestNpc` placement already had.
##
## Progress is stored as `QuestLog` flags (`teach.<teacher_id>.<n>`), so a
## curriculum is remembered across saves and both placements of the same person
## teach from one list. A teacher with lessons left wears a small floating marker
## so they can be found; a finished teacher repeats one line instead of going
## silent. See AGENTS.md section 4 and Shared_Lore/OPEN_QUESTIONS.md.

const DEFAULT_CURRICULUM := MagicLessons.DEFAULT_CURRICULUM
## The Seamstress curriculum, kept as a constant for callers that read it here.
const LESSONS: Array = MagicLessons.SEAMSTRESS_LESSONS
## Number of lessons in the Seamstress curriculum (the first one written).
const LESSON_COUNT := 7

## Which lesson list this teacher recites. Defaults to the Seamstress so a scene
## or test that sets only `teacher_id` still has a working curriculum.
@export var curriculum: StringName = MagicLessons.DEFAULT_CURRICULUM
## Save namespace for the lesson flags. Empty means "use the curriculum id", so
## two placements of the same teacher never hand out the same lesson twice.
@export var teacher_id: StringName = &""
## Optional boss errand. When set, its offer/waiting/turn-in lines are appended
## to whatever this teacher already says — no existing dialogue is replaced.
@export var boss_quest: StringName = &""

var _lesson_marker: Label3D


func _ready() -> void:
	super()
	_build_lesson_marker()


func interact(interactor: Node) -> void:
	if interactor is Node3D:
		_face(interactor as Node3D)

	var inventory := _inventory_of(interactor)
	# Quest lines first: a fetch quest still starts, waits and turns in exactly
	# as it did before this class existed.
	var lines := _respond(inventory)

	# The Seamstress notices how the Spider Mother's story ended, once.
	if get_curriculum() == &"seamstress":
		lines.append_array(_boss_reaction_lines())
		lines.append_array(CharacterKnowledge.take_lines(get_person_id()))

	# Thatch notices how the Guardian's story ended, once. The hive and the
	# Myceliad are both networks, and he is the one who would hear the difference.
	if get_curriculum() == &"thatch":
		lines.append_array(_guardian_reaction_lines())
		# He is the one who knows how to work the two bee-boss materials. Hearing
		# it once unlocks both recipes at every crafting station.
		WorldState.set_fact(&"fact.thatch_bee_craft", true)
		if QuestLog.set_flag(&"thatch.smoker_taught"):
			var smoker := ItemDatabase.get_item(&"item.bee_smoker")
			if smoker != null and inventory != null:
				inventory.add_item(smoker, 2)
			lines.append(
				"Take my smoker. One puff and a swarm forgets to be angry for a few "
				+ "seconds — that is your opening. Use it from your bag."
			)
		if QuestLog.set_flag(&"thatch.bee_recipes_taught"):
			lines.append(
				"Bring me what the hives leave behind and I will show you: a "
				+ "Crownwax Heart makes a plate that keeps rain and heat out; a "
				+ "Hollowglass Stinger makes a spear that finds the gaps. Honey "
				+ "is for eating. Those are for making."
			)

	var lesson := get_lesson_index()
	if lesson >= get_lesson_count():
		lines.append_array(MagicLessons.get_repeat_lines(get_curriculum()))
		lines.append_array(_boss_quest_lines(inventory))
		lines.append_array(_respond_extra(inventory))
		Events.dialogue_requested.emit(npc_name, role, lines)
		return

	if _apply_lesson(lesson, interactor, inventory):
		lines.append_array(_lesson_lines(lesson))
		QuestLog.set_flag(_lesson_flag(lesson))
		_announce_curriculum_complete()
	else:
		# The only way a lesson refuses is a full bag on a gift lesson. Do not
		# mark it, so the player can come back and still receive it.
		lines.append("Not with that bag so full. Come back when you can carry it.")

	_refresh_lesson_marker()
	lines.append_array(_boss_quest_lines(inventory))
	lines.append_array(_respond_extra(inventory))
	Events.dialogue_requested.emit(npc_name, role, lines)


# --- boss errands ----------------------------------------------------------


## Appended to the conversation, so every line written before this feature
## stays exactly where it was. A quest is offered on the first talk, waits
## while the bosses live, and pays once when the player returns after the kill.
func _boss_quest_lines(inventory: InventoryComponent) -> PackedStringArray:
	if boss_quest.is_empty():
		return PackedStringArray()
	var definition := BossQuests.get_def(boss_quest)
	if definition.is_empty():
		return PackedStringArray()

	var result := PackedStringArray()
	if QuestLog.is_completed(boss_quest):
		result.append_array(PackedStringArray(definition.get("after", [])))
		return result

	if QuestLog.is_active(boss_quest):
		if not BossQuests.is_defeated(boss_quest):
			result.append_array(PackedStringArray(definition.get("waiting", [])))
			return result
		QuestLog.complete(boss_quest)
		BossQuests.give_reward(boss_quest, inventory)
		WorldState.remember(get_person_id(), &"helped", 1)
		Events.town_state_changed.emit()
		result.append_array(PackedStringArray(definition.get("complete", [])))
		result.append_array(PackedStringArray(definition.get("craft", [])))
		return result

	QuestLog.start(boss_quest)
	result.append_array(PackedStringArray(definition.get("offer", [])))
	return result


# --- curriculum ------------------------------------------------------------


func get_curriculum() -> StringName:
	if not curriculum.is_empty():
		return curriculum
	return MagicLessons.DEFAULT_CURRICULUM


## The save namespace for this teacher's lesson flags.
func get_flag_id() -> StringName:
	if not teacher_id.is_empty():
		return teacher_id
	return get_curriculum()


func get_lesson_count() -> int:
	return MagicLessons.get_lesson_count(get_curriculum())


## How many lessons have been learned, in order. A gap stops the count so the
## curriculum can never skip ahead.
func get_lesson_index() -> int:
	return MagicLessons.get_taught(get_curriculum(), get_flag_id())


func has_taught_all() -> bool:
	return get_lesson_index() >= get_lesson_count()


func get_lesson_title(index: int) -> String:
	return MagicLessons.get_lesson_title(get_curriculum(), index)


func get_lesson_titles() -> PackedStringArray:
	var titles := PackedStringArray()
	for index in get_lesson_count():
		titles.append(get_lesson_title(index))
	return titles


func _lesson_lines(index: int) -> PackedStringArray:
	return MagicLessons.get_lesson_lines(get_curriculum(), index)


func _lesson_flag(index: int) -> StringName:
	return MagicLessons.flag(get_flag_id(), index)


## One line about how the Spider Mother's story ended, said once. The outcome is
## read from `BossRewards`, so the same line returns after a reload and no line
## is spoken twice.
func _boss_reaction_lines() -> PackedStringArray:
	var outcome := BossRewards.get_outcome(BossRewards.SPIDER_MOTHER)
	if outcome == &"":
		return PackedStringArray()

	var flag := StringName("reaction.seamstress.spider_mother.%s" % String(outcome))
	if QuestLog.has_flag(flag):
		return PackedStringArray()
	QuestLog.set_flag(flag)

	match outcome:
		CaveHunt.OUTCOME_SLAIN:
			return PackedStringArray([
				"You cut her web at the root. The threads under the houses are already pulling loose. I will re-knot what I can, but the knots will not be the same."
			])
		CaveHunt.OUTCOME_RELEASED:
			return PackedStringArray([
				"You gave her memories back. I felt the silk ease from here, and I have not felt that in a very long time."
			])
	return PackedStringArray([
		"She is still down there, then. Good. A knot that was loosened can be tied again."
	])


## One line about the Guardian's ending, said once, keyed to the outcome.
func _guardian_reaction_lines() -> PackedStringArray:
	var outcome := BossRewards.get_outcome(BossRewards.MYCELIAD_GUARDIAN)
	if outcome == &"":
		return PackedStringArray()

	var flag := StringName("reaction.thatch.myceliad_guardian.%s" % String(outcome))
	if QuestLog.has_flag(flag):
		return PackedStringArray()
	QuestLog.set_flag(flag)

	match outcome:
		&"slain":
			return PackedStringArray([
				"You cut the warden out of the soil. The hive feels it. Every bee in the Hollow is facing the ground today, and I do not know what to tell them."
			])
		&"restored":
			return PackedStringArray([
				"You mended the warden. I did not know that could be done. The swarm is making a note I have never heard before, and I have kept bees all my life."
			])
	return PackedStringArray([
		"It is still down there, then. Good. A hive with one old warden left in it is still a hive."
	])


## Applies a lesson's reward. Returns false only when a requested gift could not
## fit, in which case nothing is marked and the lesson can be heard again.
func _apply_lesson(index: int, interactor: Node, inventory: InventoryComponent) -> bool:
	var lesson := MagicLessons.get_lesson(get_curriculum(), index)
	if lesson.is_empty():
		return true

	var item_id: StringName = lesson.get("item", &"")
	if item_id != &"":
		if not _give(inventory, item_id, int(lesson.get("amount", 1))):
			return false

	var stats := _stats_of(interactor)
	if stats != null:
		var mended: float = float(lesson.get("silk", 0.0))
		if mended > 0.0:
			stats.repair_silk(mended)

		var anchors: int = int(lesson.get("anchors", 0))
		if anchors > 0:
			stats.grant_anchoring(anchors)

		var memory: float = float(lesson.get("memory", 0.0))
		if memory > 0.0:
			stats.restore_memory(memory)

	var calm: float = float(lesson.get("relieve", 0.0))
	if calm > 0.0:
		Ledger.relieve_imbalance(calm)

	return true


## The player owns the stats; the teacher asks for the component through the
## same public API the HUD uses.
func _stats_of(interactor: Node) -> StatsComponent:
	if interactor == null:
		return null
	if interactor.has_method("get_stats_component"):
		return interactor.call("get_stats_component") as StatsComponent
	return interactor.get_node_or_null("StatsComponent") as StatsComponent


# --- lesson marker ---------------------------------------------------------


## A small label above the name so an untaught villager reads as a teacher from
## across the square. It is a child of the villager, so a scheduled placement
## that hides itself hides the marker too.
func _build_lesson_marker() -> void:
	_lesson_marker = Label3D.new()
	_lesson_marker.name = "LessonMarker"
	var rise := 0.38 if hat_style != Npc.HatStyle.NONE else 0.0
	_lesson_marker.position = Vector3(0, (2.66 + rise) * model_scale, 0)
	_lesson_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lesson_marker.font_size = 26
	_lesson_marker.pixel_size = 0.003
	_lesson_marker.outline_size = 12
	_lesson_marker.outline_modulate = Color(0.09, 0.06, 0.04, 0.9)
	_lesson_marker.modulate = Color(1.0, 0.88, 0.55, 1)
	add_child(_lesson_marker)
	_refresh_lesson_marker()


func _refresh_lesson_marker() -> void:
	if _lesson_marker == null:
		return
	var remaining := get_lesson_count() - get_lesson_index()
	_lesson_marker.visible = remaining > 0
	if remaining <= 0:
		return
	_lesson_marker.text = "%d %s" % [
		remaining, "lesson" if remaining == 1 else "lessons"
	]


## The last lesson of a curriculum may leave one lore discovery behind. It is
## unlocked only after the flag is set, so a full bag cannot skip it.
func _announce_curriculum_complete() -> void:
	if not has_taught_all():
		return
	var discovery := MagicLessons.get_discovery(get_curriculum())
	if discovery.is_empty():
		return
	if DiscoveryLog.unlock(discovery):
		Events.notification_requested.emit(
			"Discovery: %s" % DiscoveryLog.get_title(discovery)
		)
