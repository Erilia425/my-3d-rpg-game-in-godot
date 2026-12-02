class_name PieNote
extends CaveNote
## A frantic note left by a previous owner of the house, beside the pie.
## Its crossed-out words change with what the village has decided about Fern:
## the handwriting is the same, but the warning is rewritten by the outcome.

## The freestanding paper mesh is off: with the default sprite art the note
## reads as a flat sheet lying on the table.
@export var use_paper_mesh: bool = false
@export_multiline var safe_lines: PackedStringArray = PackedStringArray([
	"TO WHOEVER GETS THIS HOUSE — they let them bake it. Fern. Small hands, flour everywhere. ~~Do not~~ Eat it. It is only bread and apple and the ordinary kind of wanting.",
	"I was wrong about ~~everything~~ the bees. They hummed while working and the whole kitchen went quiet. That is not the same as a spell.",
	"If the pie is theirs, you are still wanted here. Leave the door on the latch. They will knock three times and then come in.",
])
@export_multiline var unsafe_lines: PackedStringArray = PackedStringArray([
	"TO WHOEVER GETS THIS HOUSE — Bell took the oven back. ~~She said it was kindness~~ I do not know what she put in it now.",
	"Do not ~~eat~~ taste it if the handwriting on the note turns cramped. The crust is warm. That is all I can promise.",
	"The girl still knocks. Say nothing through the door. The house listens harder when you answer with anger.",
])


func interact(interactor: Node) -> void:
	lines = safe_lines if StoryConsequences.is_pie_safe() else unsafe_lines
	super.interact(interactor)
