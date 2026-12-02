class_name FernDoorIntro
extends Node
## New-game bookkeeping for the opening. The visible scene is `FernDoor`:
## this node only stamps the opening flag and states Rowan's goal once.
##
## Keeping the two separate means loading a save never replays the knock, and
## the door itself can own the three nights without a second copy of the story.

@export var delay_seconds: float = 0.6


func _ready() -> void:
	if not Game.pending_intro or QuestLog.has_flag(&"intro.fern_door"):
		queue_free()
		return
	set_process(true)


func _process(delta: float) -> void:
	delay_seconds -= delta
	if delay_seconds > 0.0:
		return
	set_process(false)
	if not is_instance_valid(Game) or Game.state != Game.State.PLAYING:
		return
	Game.pending_intro = false
	QuestLog.set_flag(&"intro.fern_door")
	Events.notification_requested.emit(
		"Get your life back: settle what this house owes, then leave."
	)
