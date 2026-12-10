class_name ApiaryHarvest
extends StaticBody3D
## Daily honey harvest for Thatch's apiary.
##
## Reuses the existing honey item and inventory. The last successful harvest
## day is saved through the project's saveable contract, so saving and loading
## cannot refresh the hive early.

const SAVE_ID: StringName = &"town.apiary.thatch"
const HONEY_ID: StringName = &"item.honey"

var _last_harvest_day := 0


func _ready() -> void:
	# Layer 5 is visible to the interaction ray; keeping this off world layer 1
	# means the invisible prompt collider cannot block the apiary gate.
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	add_to_group(&"saveable")
	var shape := CollisionShape3D.new()
	shape.name = "HarvestCollision"
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.1, 0.7)
	shape.shape = box
	shape.position.y = 0.55
	add_child(shape)


func get_interaction_text() -> String:
	if _last_harvest_day >= WorldClock.get_day():
		return "Check the hives (already checked today)"
	return "Check the hives"


func interact(interactor: Node) -> void:
	var today := WorldClock.get_day()
	if _last_harvest_day >= today:
		Events.dialogue_requested.emit(
			"Thatch's Apiary", "The bees are settling",
			PackedStringArray(["The hives have already been checked today. Let the bees work until tomorrow."])
		)
		return
	if interactor == null or not interactor.has_method("get_inventory_component"):
		return
	var inventory := interactor.call("get_inventory_component") as InventoryComponent
	var honey := ItemDatabase.get_item(HONEY_ID)
	var amount := 1 + FactionLog.hive_harvest_bonus()
	if inventory == null or honey == null or inventory.add_item(honey, amount) != amount:
		Events.notification_requested.emit("Your inventory is full")
		return
	_last_harvest_day = today
	Events.notification_requested.emit("Collected %d Hollow Honey from the apiary" % amount)


func get_save_id() -> StringName:
	return SAVE_ID


func save_data() -> Dictionary:
	return {"last_harvest_day": _last_harvest_day}


func load_data(data: Dictionary) -> void:
	_last_harvest_day = maxi(int(data.get("last_harvest_day", 0)), 0)
