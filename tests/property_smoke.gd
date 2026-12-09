extends Node
## Property: the old storehouse is bought once, unlocks its shelves, and saves.

var _checks := 0
var _failed: Array[String] = []


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		print("  PASS: %s" % label)
	else:
		_failed.append(label)
		push_error("FAIL: %s" % label)


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	WorldState.reset()
	Progression.reset()
	PropertyLog.reset()

	_check(not PropertyLog.is_owned(), "the storehouse starts unowned")
	_check(not PropertyLog.can_afford(), "a fresh purse cannot afford it")

	var sign := ForSaleSign.new()
	add_child(sign)
	await get_tree().process_frame
	_check(String(sign.get_interaction_text()).contains("Buy"), "the sign offers the storehouse")
	sign.interact(null)
	_check(not PropertyLog.is_owned(), "buying without coins is refused")

	var storage := (load("res://features/sandbox/owned_storehouse.gd") as GDScript).new() as StaticBody3D
	storage.name = "TestStorehouseStorage"
	storage.set("save_id", &"storage.test_old_storehouse")
	storage.set("storage_label", "Use your storehouse")
	add_child(storage)
	await get_tree().process_frame
	_check(String(storage.call("get_interaction_text")) == "", "shelves refuse before purchase")

	Progression.add_coins(PropertyLog.STOREHOUSE_PRICE)
	_check(PropertyLog.can_afford(), "the price is affordable once saved for")
	sign.interact(null)
	_check(PropertyLog.is_owned(), "the storehouse can be bought")
	_check(Progression.get_coins() == 0, "the price is taken exactly once")
	_check(String(sign.get_interaction_text()).contains("yours"), "the sign reads as owned")
	_check(String(storage.call("get_interaction_text")).contains("storehouse"), "the shelves open after purchase")

	sign.interact(null)
	_check(Progression.get_coins() == 0, "buying twice takes no more coins")

	var saved := WorldState.save_data()
	WorldState.reset()
	_check(not PropertyLog.is_owned(), "reset clears ownership")
	WorldState.load_data(saved)
	_check(PropertyLog.is_owned(), "ownership survives a save round trip")

	sign.queue_free()
	storage.queue_free()
	_finish()


func _finish() -> void:
	PropertyLog.reset()
	Progression.reset()
	if _failed.is_empty():
		print("PROPERTY_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("PROPERTY_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
