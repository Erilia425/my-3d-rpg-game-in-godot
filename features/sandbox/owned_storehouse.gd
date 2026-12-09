extends "res://features/interaction/cart_storage.gd"
## The storehouse shelves. They reuse the shipped cart storage, but the prompt
## only appears once the property is bought; before that the building is just a
## locked shed with a for-sale board beside it.


func get_interaction_text() -> String:
	if not PropertyLog.is_owned():
		return ""
	return "Use your storehouse"


func interact(interactor: Node) -> void:
	if not PropertyLog.is_owned():
		Events.notification_requested.emit("The old storehouse is for sale, not open.")
		return
	super.interact(interactor)
