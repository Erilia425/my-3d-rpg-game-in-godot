class_name RowansGoal
extends RefCounted
## The spine of Rowan's story: get his life back.
##
## A static service like `QuestLog` (no autoload, no save block of its own).
## It reads progress the game already records — the opening flag, the boss
## errands, the Ledger and the Seamstress's discovery — and turns them into one
## visible goal in the journal. Nothing here is a separate quest system.

const STAGES: Array[Dictionary] = [
	{
		"title": "The house has your name",
		"text": (
			"You moved into the cottage you inherited. Fern came to the door in "
			+ "the dark and said the house keeps its debts. Find out what it wants "
			+ "from you."
		),
	},
	{
		"title": "Settle what the house owes",
		"text": (
			"Two old hungers still feed on the village. The Seamstress and Thatch "
			+ "know where to find them; finish what they ask, then come back to them."
		),
	},
	{
		"title": "Make the account quiet",
		"text": (
			"The Ledger is still Thin or Watched. Pay what can be paid, learn what "
			+ "the Seamstress knows of the child at the door, and bring the account "
			+ "back toward Balanced."
		),
	},
	{
		"title": "The door is still there",
		"text": (
			"The debts are smaller and the house has told you part of its secret. "
			+ "You can walk out of Mycelgrove Hollow now — but the Hollow has a way "
			+ "of making leaving feel like forgetting. Decide what you owe, and to whom."
		),
	},
]


static func get_stage() -> int:
	var stage := 0
	if QuestLog.has_flag(&"intro.fern_door"):
		stage = 1
	if (
		QuestLog.is_completed(BossQuests.SEAMSTRESS_SPIDERS)
		and QuestLog.is_completed(BossQuests.THATCH_BEES)
	):
		stage = 2
	if Ledger.get_imbalance() < 20.0 and DiscoveryLog.has(&"discovery.what_she_knows"):
		stage = 3
	return mini(stage, STAGES.size() - 1)


static func get_title() -> String:
	return String(STAGES[get_stage()]["title"])


static func get_text() -> String:
	return String(STAGES[get_stage()]["text"])
