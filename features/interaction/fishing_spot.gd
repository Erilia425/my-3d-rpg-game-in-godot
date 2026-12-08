class_name FishingSpot
extends StaticBody3D
## A place on the river where Rowan can listen and fish.
##
## The mini-game is built in code and uses only UI buttons, so no input action
## was added. It rewards observation (where and when to cast), then a short
## reaction test (tension and direction). Difficulty adapts to FishingLog
## mastery. Each cast advances the world clock; the investigation does not.

@export var spot_id: StringName = &"river.south"
@export var title: String = "The Listening River"

const CATCH_ITEMS := {
	FishingLog.COMMON: &"item.riverfish",
	FishingLog.BELL: &"item.bellfish",
	FishingLog.VOICE: &"item.child_call",
	FishingLog.BRAMBLEFIN: &"item.bramblefin",
	FishingLog.GOLDSTRIPE: &"item.goldstripe",
	FishingLog.BUTTONFISH: &"item.buttonfish",
	FishingLog.ROOT_SLIP: &"item.root_slip",
	FishingLog.THREADFIN: &"item.threadfin",
}

var _player: PlayerController
var _layer: CanvasLayer
var _panel: PanelContainer
var _info: Label
var _marker: ColorRect
var _zone: ColorRect
var _cast_button: Button
var _reel_button: Button
var _left_button: Button
var _right_button: Button

var _open := false
var _phase := 0 # 0 idle, 1 casting, 2 waiting, 3 fighting
var _marker_t := 0.0
var _wait := 0.0
var _tension := 0.0
var _progress := 0.0
var _pull := 1
var _pull_timer := 0.0
var _quality := 0.0
var _cast_quality := 0.0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")

	var bobber := MeshInstance3D.new()
	bobber.name = "Bobber"
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	bobber.mesh = sphere
	bobber.position = Vector3(0, 0.16, 0)
	bobber.material_override = TownParts.material(Color(0.86, 0.34, 0.22, 1), 0.7, 0.4)
	add_child(bobber)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.0, 1.4)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Fish at %s" % title


func interact(interactor: Node) -> void:
	if _open:
		return
	_player = interactor as PlayerController
	if _player == null:
		return
	_open = true
	_phase = 0
	if _layer == null:
		_build_ui()
	_layer.visible = true
	UiPause.push(self)
	_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "FishingUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(480, 300)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiStyle.apply_panel(_panel)
	_layer.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	_panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var heading := UiStyle.heading(title, 26)
	vbox.add_child(heading)
	_info = UiStyle.note("")
	vbox.add_child(_info)

	var track := Control.new()
	track.custom_minimum_size = Vector2(420, 34)
	vbox.add_child(track)
	_zone = ColorRect.new()
	_zone.color = Color(0.42, 0.62, 0.46, 0.7)
	_zone.position = Vector2(180, 6)
	_zone.size = Vector2(60, 22)
	track.add_child(_zone)
	_marker = ColorRect.new()
	_marker.color = Color(0.98, 0.82, 0.42, 1)
	_marker.position = Vector2(0, 3)
	_marker.size = Vector2(5, 28)
	track.add_child(_marker)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)
	_cast_button = _button("Cast", row, _on_cast)
	_reel_button = _button("Reel in", row, _on_reel)
	_left_button = _button("Pull left", row, _pull_left)
	_right_button = _button("Pull right", row, _pull_right)
	_button("Leave", row, close)


func _button(text: String, parent: Node, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(88, 36)
	UiStyle.apply_button(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _refresh(preserve_info: bool = false) -> void:
	var hour := WorldClock.get_hour()
	var raining := Weather.kind_for_day(WorldClock.get_day()) == Weather.RAIN
	var mastery := FishingLog.mastery()
	if not preserve_info:
		_info.text = "Cast in the green window. Watch the line: pull against the fish.\n" + (
			"Night water. " if hour >= 20.0 or hour < 6.0 else "Daylight water. "
		) + ("Rain on the river. " if raining else "") + (
			"Personal best: %.2f" % FishingLog.best_cast()
		)
	_zone.size.x = lerpf(80.0, 26.0, mastery)
	_marker.show()
	_cast_button.disabled = _phase == 2 or _phase == 3
	_reel_button.disabled = _phase != 3
	_left_button.disabled = _phase != 3
	_right_button.disabled = _phase != 3
	_left_button.text = "Pull left %s" % ("<" if _pull < 0 else "")
	_right_button.text = "Pull right %s" % (">" if _pull > 0 else "")


func _process(delta: float) -> void:
	if not _open:
		return
	if _phase == 1:
		_marker_t += delta * 1.7
		var x := (sin(_marker_t) * 0.5 + 0.5) * 415.0
		_marker.position.x = x
	elif _phase == 2:
		_wait -= delta
		if _wait <= 0.0:
			_phase = 3
			_tension = 0.2
			_progress = 0.0
			_pull = 1 if randf() < 0.5 else -1
			_pull_timer = 0.9 - FishingLog.mastery() * 0.3
			_info.text = "BITE! Reel when the line is slack. Pull against the arrow."
			_refresh(true)
	elif _phase == 3:
		_tension += delta * (0.30 + FishingLog.mastery() * 0.22)
		_pull_timer -= delta
		if _pull_timer <= 0.0:
			_pull *= -1
			_pull_timer = 0.9 - FishingLog.mastery() * 0.3
		_progress = maxf(0.0, _progress - delta * 0.10)
		_marker.position.x = clampf(_tension, 0.0, 1.0) * 415.0
		if _tension >= 1.0:
			_line_snap()


func _on_cast() -> void:
	if _phase == 0:
		_phase = 1
		_marker_t = 0.0
		_cast_button.text = "Set the hook"
		return
	if _phase == 1:
		var centre := _zone.position.x + _zone.size.x * 0.5
		_cast_quality = clampf(1.0 - absf(_marker.position.x - centre) / 120.0, 0.0, 1.0)
		_cast_button.text = "Cast"
		if _cast_quality < 0.2:
			_info.text = "The line falls short. The river barely notices."
			FishingLog.miss()
			WorldClock.advance(2.0)
			_phase = 0
			_refresh(true)
			return
		_phase = 2
		_wait = 2.6 - FishingLog.mastery() * 1.2 + randf_range(-0.4, 0.5)
		_info.text = "The bobber settles. Watch the ripples..."
		_refresh(true)


func _on_reel() -> void:
	if _phase != 3:
		return
	_tension = maxf(0.0, _tension - 0.22)
	_progress += 0.20 + _cast_quality * 0.10
	if _progress >= 1.0:
		_catch()


func _pull_left() -> void:
	if _phase == 3:
		_tension += 0.06 if _pull > 0 else -0.10


func _pull_right() -> void:
	if _phase == 3:
		_tension += 0.06 if _pull < 0 else -0.10


func _line_snap() -> void:
	_info.text = "The line snaps. The river keeps whatever it was."
	FishingLog.miss()
	WorldClock.advance(3.0)
	_phase = 0
	_tension = 0.0
	_progress = 0.0
	_refresh(true)


## Locations have their own small ecosystems. Rare catches need knowledge of
## the water, not better equipment.
func _pick_kind(hour: float, raining: bool, mastery: float) -> StringName:
	var night := hour >= 20.0 or hour < 6.0
	var roll := randf()
	if night and mastery >= 0.4 and roll < 0.06:
		return FishingLog.VOICE
	if raining and roll < 0.12:
		return FishingLog.BELL
	if mastery >= 0.55 and roll < 0.12:
		return FishingLog.THREADFIN
	match String(spot_id):
		"river.0":
			return FishingLog.BRAMBLEFIN if roll < 0.75 else FishingLog.GOLDSTRIPE
		"river.1":
			if night and roll < 0.4:
				return FishingLog.ROOT_SLIP
			return FishingLog.GOLDSTRIPE if roll < 0.7 else FishingLog.BUTTONFISH
		"river.2":
			return FishingLog.BUTTONFISH if roll < 0.7 else FishingLog.GOLDSTRIPE
		_:
			if night and roll < 0.35:
				return FishingLog.ROOT_SLIP
			return FishingLog.BRAMBLEFIN if roll < 0.5 else FishingLog.GOLDSTRIPE


func _catch() -> void:
	var hour := WorldClock.get_hour()
	var raining := Weather.kind_for_day(WorldClock.get_day()) == Weather.RAIN
	var mastery := FishingLog.mastery()
	var kind := _pick_kind(hour, raining, mastery)

	var item_id := StringName(CATCH_ITEMS[kind])
	var added := 0
	if is_instance_valid(_player) and _player.has_method("add_item"):
		added = int(_player.call("add_item", ItemDatabase.get_item(item_id), 1))
	if added <= 0:
		_info.text = "The bag is full. The fish slips back into the dark water."
		_phase = 0
		_refresh(true)
		return

	# A fish that cannot enter the bag is not a landed catch. Do not spend
	# time, advance discovery, or improve mastery/streak unless it fits.
	FishingLog.record(kind, _cast_quality)
	if not QuestLog.has_flag(StringName("fishing.seen.%s" % String(kind))):
		QuestLog.set_flag(StringName("fishing.seen.%s" % String(kind)))
	WorldClock.advance(4.0)

	if kind == FishingLog.VOICE:
		QuestLog.set_flag(&"fishing.heard_the_call")
		Events.dialogue_requested.emit(
			"The Listening River",
			"Something under the water",
			PackedStringArray([
				"It called your name in a voice you know well. It stopped the moment you landed it.",
				"The river has learned to borrow voices. Do not answer the next one.",
			])
		)
	elif kind == FishingLog.BELL and not QuestLog.has_flag(&"fishing.heard_the_bell"):
		QuestLog.set_flag(&"fishing.heard_the_bell")
		Events.notification_requested.emit("The landed fish rings once, like the village bell.")

	_info.text = "Caught: %s  ·  Cast quality %.2f  ·  Total caught %d" % [
		ItemDatabase.get_item(item_id).display_name, _cast_quality, FishingLog.total()
	]
	_phase = 0
	_tension = 0.0
	_progress = 0.0
	_refresh(true)


func close() -> void:
	if not _open:
		return
	_open = false
	_layer.hide()
	UiPause.pop()
	if is_instance_valid(_player):
		_player.set_ui_blocked(false)
		_player = null
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
