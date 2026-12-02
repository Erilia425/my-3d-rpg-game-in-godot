class_name RecipeBroker
extends QuestNpc
## A villager who will sell a recipe when a quest did not work out.
##
## The Crow Collector is the first: if the chapel bell errand was ignored or
## refused, he sells the silk-candle recipe for coins. The recipe is not lost,
## only made more expensive. Normal conversation and his one-time gift are
## untouched (`QuestNpc` behaviour); the sale is the second verb (right-click),
## matching the rest of the refusal grammar.

@export var quest_id: StringName = &"quest.chapel_bell"
@export var recipe_fact: StringName = &"fact.silk_candle.recipe_known"
@export var recipe_label: String = "silk candle"
@export var price: int = 40


## True only when the errand ended without completion and the recipe is still
## unknown. A completed quest already set the fact, so he never offers it then.
func is_offering() -> bool:
	if WorldState.get_fact(recipe_fact):
		return false
	if not WorldState.has_outcome(quest_id):
		return false
	return not WorldState.is_outcome(quest_id, WorldState.OUTCOME_COMPLETED)


func get_secondary_interaction_text() -> String:
	if not is_offering():
		return ""
	return "Buy the %s recipe (%d coins)" % [recipe_label, price]


func secondary_interact(_interactor: Node) -> bool:
	if not is_offering():
		return false

	if not Progression.spend_coins(price):
		Events.notification_requested.emit(
			"You cannot pay %d coins for that." % price
		)
		return true

	WorldState.set_fact(recipe_fact)
	Events.town_state_changed.emit()
	Events.notification_requested.emit(
		"Recipe learned: %s" % recipe_label.capitalize()
	)
	return true
