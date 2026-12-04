class_name LiminalCrossing
extends StaticBody3D
## One of the seven named liminal crossings, with its rule enforced softly.
##
## A crossing never kills or traps the player: failing a rule puts them back at
## the approach and explains why. Reading the rule note sets a WorldState fact,
## which is the keyboard/mouse equivalent of the spoken command the lore uses.
## That keeps the voice layer optional (Q32) and every crossing passable.

enum Rule {
	WALK_ONLY,
	BORROWED,
	WITH_COMPANION,
	NO_NAMES,
	CONTAINERS_ONLY,
	BOARDS_STAY,
	YEAR_UNREMEMBERED,
}

@export var rule: Rule = Rule.WALK_ONLY
@export var crossing_title: String = "A crossing"
@export var deny_position: Vector3 = Vector3.ZERO
@export_multiline var rule_lines: PackedStringArray = PackedStringArray()
@export_multiline var deny_lines: PackedStringArray = PackedStringArray([
	"The crossing will not have you yet.",
])
@export var requires_fact: StringName = &""

var _cooldown := 0.0


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.6, 0.6)
	shape.shape = box
	shape.position.y = 0.8
	add_child(shape)

	var area := Area3D.new()
	area.name = "CrossingTrigger"
	area.collision_layer = 0
	area.collision_mask = 2
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(2.4, 2.4, 1.6)
	area_shape.shape = area_box
	area.add_child(area_shape)
	area.body_entered.connect(_on_body_entered)
	add_child(area)
	set_physics_process(true)


func get_interaction_text() -> String:
	return "Read the rule at %s" % crossing_title.to_lower()


func interact(_interactor: Node) -> void:
	var lines := PackedStringArray([crossing_title + "."])
	lines.append_array(rule_lines)
	Events.dialogue_requested.emit(crossing_title, "Liminal crossing", lines)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


func _on_body_entered(body: Node3D) -> void:
	if _cooldown > 0.0 or not body.is_in_group(&"player"):
		return
	if _allowed(body):
		return
	_cooldown = 1.5
	body.global_position = deny_position
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO
	Events.notification_requested.emit("The crossing turns you back: %s" % crossing_title)
	var lines := PackedStringArray([crossing_title + " does not open for you."])
	lines.append_array(deny_lines)
	Events.dialogue_requested.emit(crossing_title, "Liminal crossing", lines)


func _allowed(body: Node3D) -> bool:
	match rule:
		Rule.WALK_ONLY:
			if body.has_method("is_running") and bool(body.call("is_running")):
				return false
		Rule.BORROWED, Rule.BOARDS_STAY, Rule.YEAR_UNREMEMBERED:
			if not requires_fact.is_empty() and not WorldState.get_fact(requires_fact, false):
				return false
		Rule.WITH_COMPANION:
			if WorldClock.get_hour() >= 18.0:
				if not requires_fact.is_empty() and not WorldState.get_fact(requires_fact, false):
					return false
		Rule.NO_NAMES:
			if body.has_method("get_stats_component"):
				var stats: Node = body.call("get_stats_component") as Node
				if stats != null and stats.has_method("get_anchor_guard_time"):
					if float(stats.call("get_anchor_guard_time")) > 0.0:
						return false
		Rule.CONTAINERS_ONLY:
			# A well lowers buckets, never people. The interaction, not the
			# walk-through, is where this rule is expressed.
			return true
	return true
