class_name InventoryComponent
extends Node
## Stores how many of each item the owner owns.
##
## `ItemData` owns the definition; this component owns the count. See
## AGENTS.md sections 4.5 and 4.6.

signal item_added(data: ItemData, amount: int)
signal item_removed(data: ItemData, amount: int)
signal inventory_changed()

@export var capacity: int = 24

## One entry per stack: {"id": StringName, "data": ItemData, "amount": int,
## "uid": int, "level": int}. `uid` is 0 for stackable items (no instance
## identity); unique equipment gets one so its smithing level can travel with it.
var _stacks: Array[Dictionary] = []


func _next_uid() -> int:
	return WorldState.add_counter(&"item.uid", 1)


## Adds up to `amount` items and returns how many actually fit. `uid`/`level`
## are used when returning a specific instance (unequipping); new unique items
## get a fresh UID.
func add_item(
	data: ItemData, amount: int = 1, uid: int = 0,
	level: int = 0, enchant: StringName = &""
) -> int:
	if data == null or amount <= 0:
		return 0

	var per_stack := maxi(data.stack_size, 1)
	var remaining := amount

	if per_stack > 1:
		# Stackable goods have no instance identity.
		for stack in _stacks:
			if remaining <= 0:
				break
			if stack["id"] != data.id:
				continue
			var room := per_stack - int(stack["amount"])
			if room <= 0:
				continue
			var moved := mini(room, remaining)
			stack["amount"] = int(stack["amount"]) + moved
			remaining -= moved

		while remaining > 0 and _stacks.size() < capacity:
			var moved := mini(per_stack, remaining)
			_stacks.append({"id": data.id, "data": data, "amount": moved, "uid": 0, "level": 0})
			remaining -= moved
	else:
		# Unique items: one stack each, so uid and level belong to that instance.
		while remaining > 0 and _stacks.size() < capacity:
			var instance_uid := uid if (uid > 0 and remaining == amount) else _next_uid()
			_stacks.append({
				"id": data.id,
				"data": data,
				"amount": 1,
				"uid": instance_uid,
				"level": level,
				"enchant": enchant,
			})
			remaining -= 1

	var added := amount - remaining
	if added > 0:
		item_added.emit(data, added)
		inventory_changed.emit()
	return added


## Removes exactly one item and returns its instance data (`uid`, `level`).
## Returns an empty dictionary when the item is not held.
func take_one(id: StringName) -> Dictionary:
	var index := _stacks.size() - 1
	while index >= 0:
		var stack := _stacks[index]
		if stack["id"] == id:
			var meta := {
				"uid": int(stack.get("uid", 0)),
				"level": int(stack.get("level", 0)),
				"enchant": StringName(stack.get("enchant", &"")),
			}
			stack["amount"] = int(stack["amount"]) - 1
			if int(stack["amount"]) <= 0:
				_stacks.remove_at(index)
			inventory_changed.emit()
			var data := ItemDatabase.get_item(id)
			if data != null:
				item_removed.emit(data, 1)
			return meta
		index -= 1
	return {}


## Removes one item from a specific inventory row. Returns its id and instance
## meta so the caller can put the exact same item into the world (dropping).
func take_one_at(index: int) -> Dictionary:
	if index < 0 or index >= _stacks.size():
		return {}
	var stack: Dictionary = _stacks[index]
	var id := StringName(stack.get("id", &""))
	var meta := {
		"uid": int(stack.get("uid", 0)),
		"level": int(stack.get("level", 0)),
		"enchant": StringName(stack.get("enchant", &"")),
	}
	stack["amount"] = int(stack["amount"]) - 1
	if int(stack["amount"]) <= 0:
		_stacks.remove_at(index)
	inventory_changed.emit()
	var data := ItemDatabase.get_item(id)
	if data != null:
		item_removed.emit(data, 1)
	return {"id": id, "meta": meta}


## Removes `amount` items. Returns false and changes nothing if there are too few.
func remove_item(id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or get_amount(id) < amount:
		return false

	var remaining := amount
	var index := _stacks.size() - 1
	while remaining > 0 and index >= 0:
		var stack := _stacks[index]
		if stack["id"] == id:
			var taken := mini(int(stack["amount"]), remaining)
			stack["amount"] = int(stack["amount"]) - taken
			remaining -= taken
			if int(stack["amount"]) <= 0:
				_stacks.remove_at(index)
		index -= 1

	inventory_changed.emit()
	var data := ItemDatabase.get_item(id)
	if data != null:
		item_removed.emit(data, amount)
	return true


func get_amount(id: StringName) -> int:
	var total := 0
	for stack in _stacks:
		if stack["id"] == id:
			total += int(stack["amount"])
	return total


func has_item(id: StringName, minimum: int = 1) -> bool:
	return get_amount(id) >= minimum


## Total count of every stack whose item carries `tag`. A recipe uses this so
## "2 wood" can be met by spruce logs, birch logs, or seasoned deadfall.
func get_amount_with_tag(tag: StringName) -> int:
	var total := 0
	for stack in _stacks:
		var data := stack["data"] as ItemData
		if data != null and data.tags.has(String(tag)):
			total += int(stack["amount"])
	return total


## Removes `amount` items that carry `tag`, newest stacks first. Returns false
## and changes nothing when there are not enough.
func remove_by_tag(tag: StringName, amount: int = 1) -> bool:
	if amount <= 0 or get_amount_with_tag(tag) < amount:
		return false

	var removed: Dictionary = {}
	var remaining := amount
	var index := _stacks.size() - 1
	while remaining > 0 and index >= 0:
		var stack := _stacks[index]
		var data := stack["data"] as ItemData
		if data != null and data.tags.has(String(tag)):
			var taken := mini(int(stack["amount"]), remaining)
			stack["amount"] = int(stack["amount"]) - taken
			remaining -= taken
			removed[stack["id"]] = int(removed.get(stack["id"], 0)) + taken
			if int(stack["amount"]) <= 0:
				_stacks.remove_at(index)
		index -= 1

	inventory_changed.emit()
	for id in removed:
		var data := ItemDatabase.get_item(id)
		if data != null:
			item_removed.emit(data, int(removed[id]))
	return true


## Copy of the stacks, safe for UI code to read.
func get_slots() -> Array[Dictionary]:
	return _stacks.duplicate(true)


func get_used_slots() -> int:
	return _stacks.size()


func is_full() -> bool:
	return _stacks.size() >= capacity


func clear() -> void:
	if _stacks.is_empty():
		return
	_stacks.clear()
	inventory_changed.emit()


# --- persistence -----------------------------------------------------------
#
# The owning actor decides *when* to save; this component only knows the shape
# of its own data. See AGENTS.md section 8.


func save_data() -> Dictionary:
	var stacks: Array = []
	for stack in _stacks:
		var entry := {
			"id": String(stack["id"]),
			"amount": int(stack["amount"]),
		}
		if int(stack.get("uid", 0)) > 0 or int(stack.get("level", 0)) > 0:
			entry["uid"] = int(stack.get("uid", 0))
			entry["level"] = int(stack.get("level", 0))
		if not StringName(stack.get("enchant", &"")).is_empty():
			entry["enchant"] = String(stack.get("enchant", ""))
		stacks.append(entry)
	return {"capacity": capacity, "stacks": stacks}


func load_data(data: Dictionary) -> void:
	_stacks.clear()
	capacity = maxi(int(data.get("capacity", capacity)), 1)

	var stacks: Array = data.get("stacks", [])
	for entry in stacks:
		if not entry is Dictionary:
			continue

		var id := StringName(str(entry.get("id", "")))
		var data_item := ItemDatabase.get_item(id)
		var amount := int(entry.get("amount", 0))
		if data_item == null or amount <= 0:
			push_warning("InventoryComponent: skipping unknown item '%s'" % id)
			continue

		add_item(
			data_item,
			amount,
			int(entry.get("uid", 0)),
			int(entry.get("level", 0)),
			StringName(entry.get("enchant", ""))
		)

	inventory_changed.emit()
