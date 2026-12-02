class_name CinderBench
extends StaticBody3D
## A small attuning bench in the Blind Seamstress's house. She works with silk
## and spiders, so it is the right place to re-fit a spider-hunting tool.
##
## E applies the selected upgrade; right-click selects the next one. The three
## tokens are found in the world (caves and cave rewards), not bought.

var _selected := 0
var _label: Label3D
var _player: PlayerController


func _ready() -> void:
	add_to_group(&"interactable")
	collision_layer = 17
	collision_mask = 0
	_build()
	_refresh_label()


func _build() -> void:
	var wood := TownParts.material(Color(0.4, 0.28, 0.18, 1), 0.9)
	var brass := TownParts.material(Color(0.76, 0.6, 0.28, 1), 0.5, 0.6)
	TownParts.box(self, "BenchTop", Vector3(0, 0.75, 0), Vector3(1.3, 0.12, 0.7), wood)
	TownParts.box(self, "Leg", Vector3(-0.55, 0.37, 0), Vector3(0.12, 0.75, 0.12), wood)
	TownParts.box(self, "Leg2", Vector3(0.55, 0.37, 0), Vector3(0.12, 0.75, 0.12), wood)
	TownParts.cylinder(self, "Ember", Vector3(0, 0.86, 0), 0.1, 0.12, 0.16, brass)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.0, 0.8)
	shape.shape = box
	shape.position.y = 0.5
	add_child(shape)
	_label = Label3D.new()
	_label.name = "CinderBenchLabel"
	_label.position = Vector3(0, 1.35, 0)
	_label.font_size = 22
	_label.pixel_size = 0.003
	_label.outline_size = 8
	add_child(_label)


func _track() -> StringName:
	return CinderUpgrades.TRACKS[_selected]


func get_interaction_text() -> String:
	return "Attune wand: %s %d/%d" % [
		String(CinderUpgrades.LABELS[_track()]),
		CinderUpgrades.get_level(_track()), CinderUpgrades.MAX_LEVEL
	]


func get_secondary_interaction_text() -> String:
	return "Select next upgrade"


func secondary_interact(_interactor: Node) -> bool:
	_selected = (_selected + 1) % CinderUpgrades.TRACKS.size()
	_refresh_label()
	return true


func _refresh_label() -> void:
	if _label == null:
		return
	_label.text = "Cinder Attunement — %s" % String(CinderUpgrades.LABELS[_track()])


func interact(interactor: Node) -> void:
	_player = interactor as PlayerController
	if _player == null:
		return
	var inventory := _player.get_inventory_component()
	var track := _track()
	if CinderUpgrades.upgrade(track, inventory):
		Events.notification_requested.emit(
			"%s attuned to %d" % [
				String(CinderUpgrades.LABELS[track]), CinderUpgrades.get_level(track)
			]
		)
		_refresh_label()
		return
	if CinderUpgrades.get_level(track) >= CinderUpgrades.MAX_LEVEL:
		Events.notification_requested.emit("That part of the wand is fully attuned")
		return
	Events.notification_requested.emit(
		"You need a %s" % String(CinderUpgrades.item_for(track)).replace("item.", "")
	)
