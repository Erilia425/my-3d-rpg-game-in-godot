extends Node
## Two villagers overheard talking to each other, without blocking the player.
##
## Fern walks the main street and Eli keeps to the market. When they happen to
## be close, this node lets them play a counting game by day and have a grammar
## lesson in the evening. The lines appear as small speech bubbles above each
## NPC; nothing is saved, nothing pauses, and talking to the NPCs still works
## exactly as before.
##
## Both halves come from the established lore: Eli teaches Fern grammar, and
## false children supervise the silk-hiding games of the younger villagers.

const DAY_LINES: Array = [
	[1, "I hide under the Seamstress's silk. You count to ten."],
	[0, "Count ten. I know ten. Not always the order."],
	[1, "That is all right. You keep the balance. I do the counting."],
	[0, "Small one hide good. I see not. I feel."],
	[1, "You always find me. That is the game."],
	[0, "Game finish. Again?"],
]

const EVENING_LINES: Array = [
	[1, "Say it slow. I don't know."],
	[0, "I not know."],
	[1, "I don't know. Try again."],
	[0, "I don't know. Words sit strange."],
	[1, "They sit. They stay. You did it."],
	[0, "I did it. Small. But I did."],
]

@export var meet_distance := 6.0
@export var line_seconds := 3.4
@export var repeat_delay := 95.0

var _first: Node3D
var _day_second: Node3D
var _evening_second: Node3D
var _bubbles: Array[Label3D] = []
var _lines: Array = []
var _index := 0
var _active := false
var _second_bubble_index := 1
var _lured := false
var _lured_second: Node3D
var _waiting_time := 0.0
var _original_wander: Array[bool] = []
var _check_timer: Timer
var _line_timer: Timer
var _repeat_timer: Timer


func setup(first: Node3D, day_second: Node3D, evening_second: Node3D) -> void:
	_first = first
	_day_second = day_second
	_evening_second = evening_second
	var pair := [first, day_second, evening_second]
	for npc in pair:
		if npc == null:
			continue
		var bubble := Label3D.new()
		bubble.name = "PairSpeechBubble"
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.font_size = 26
		bubble.modulate = Color(0.93, 0.87, 0.72, 1.0) if npc == first else Color(0.83, 0.89, 0.83, 1.0)
		bubble.position = Vector3(0.0, 2.9, 0.0)
		bubble.visible = false
		npc.add_child(bubble)
		_bubbles.append(bubble)

	_check_timer = Timer.new()
	_check_timer.name = "PairCheck"
	_check_timer.wait_time = 1.0
	add_child(_check_timer)
	_check_timer.timeout.connect(_check)
	_check_timer.start(1.0)

	_line_timer = Timer.new()
	_line_timer.name = "PairLine"
	_line_timer.wait_time = line_seconds
	add_child(_line_timer)
	_line_timer.timeout.connect(next_line)

	_repeat_timer = Timer.new()
	_repeat_timer.name = "PairRepeat"
	_repeat_timer.one_shot = true
	_repeat_timer.wait_time = repeat_delay
	add_child(_repeat_timer)


func _check() -> void:
	if _active or not _repeat_timer.is_stopped() or _lured:
		return
	var mode := _mode()
	if mode == &"none":
		_waiting_time = 0.0
		return
	var second := _day_second if mode == &"day" else _evening_second
	if _first == null or second == null or not _first.visible or not second.visible:
		return
	if _first.global_position.distance_to(second.global_position) > meet_distance:
		# Other villagers or the market machine can slow a wanderer down. After
		# a short wait, ask them over to a clear spot rather than letting the
		# scene depend on chance.
		_waiting_time += 1.0
		if _waiting_time >= 18.0:
			_call_over(second)
		return
	_waiting_time = 0.0
	_start(mode)


func _call_over(second: Node3D) -> void:
	_lured = true
	_lured_second = second
	_original_wander = [
		bool(_first.get("wander")), bool(second.get("wander")),
	]
	_first.set("wander", false)
	second.set("wander", false)
	var spot := Vector3(12.0, 0.05, -1.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(_first, "global_position", spot + Vector3(-0.8, 0.0, 0.0), 3.5)
	tween.tween_property(second, "global_position", spot + Vector3(0.8, 0.0, 0.0), 3.5)
	tween.tween_callback(_lure_ready)


func _lure_ready() -> void:
	_waiting_time = 0.0
	_start(_mode())


func _restore_wander() -> void:
	if not _lured:
		return
	if is_instance_valid(_first) and _original_wander.size() > 0:
		_first.set("wander", _original_wander[0])
	if is_instance_valid(_lured_second) and _original_wander.size() > 1:
		_lured_second.set("wander", _original_wander[1])
	_lured_second = null
	_original_wander.clear()
	_lured = false


func _mode() -> StringName:
	var hour := WorldClock.get_hour()
	if hour >= 9.0 and hour < 17.0:
		return &"day"
	if hour >= 18.0 and hour < 21.0:
		return &"evening"
	return &"none"


func _start(mode: StringName) -> void:
	_active = true
	_lines = DAY_LINES if mode == &"day" else EVENING_LINES
	_second_bubble_index = 1 if mode == &"day" else 2
	_index = 0
	_show_line()
	_line_timer.start(line_seconds)


func _show_line() -> void:
	for bubble in _bubbles:
		bubble.visible = false
	if _index >= _lines.size():
		return
	var entry: Array = _lines[_index]
	var speaker := int(entry[0])
	var bubble_index := 0 if speaker == 0 else _second_bubble_index
	if bubble_index < _bubbles.size():
		_bubbles[bubble_index].text = String(entry[1])
		_bubbles[bubble_index].visible = true


func next_line() -> void:
	if not _active:
		return
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	_show_line()
	_line_timer.start(line_seconds)


func _finish() -> void:
	_active = false
	for bubble in _bubbles:
		bubble.visible = false
	_restore_wander()
	_repeat_timer.start(repeat_delay)


## For tests and for a scripted story beat: start a scene directly.
func play_now(mode: StringName) -> bool:
	if mode != &"day" and mode != &"evening":
		return false
	if _active:
		return false
	_start(mode)
	return true


func is_playing() -> bool:
	return _active


func line_count(mode: StringName) -> int:
	return (DAY_LINES if mode == &"day" else EVENING_LINES).size()
