class_name BurnableSilk
extends StaticBody3D
## A curtain of ORDINARY physical silk that blocks a route until it is burned.
##
## This is deliberately not a Ghost Spider thread. Pale recognitive webs are
## never an obstacle and can never be burned; those stay scenery. This silk is
## thick, dusty and grey-white, and it belongs to the physical spiders of the
## Web Below. The Cinder Wand burns it; a blade will not.
##
## It saves its own burned state, so a cleared route stays cleared.

@export var save_id: StringName = &""
@export var curtain_width: float = 5.0
@export var curtain_height: float = 3.2
@export var hint_when_unlit: String = "Thick ordinary silk. A blade only tangles in it."
@export var hint_when_burning: String = "The silk curls and blackens."

var burned := false
var _veil: Node3D
var _burn_tween: Tween

const SILK := Color(0.66, 0.64, 0.6, 0.92)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group(&"interactable")
	add_to_group(&"burnable_silk")
	if not save_id.is_empty():
		add_to_group(&"saveable")

	_veil = Node3D.new()
	_veil.name = "Veil"
	add_child(_veil)
	var mat := TownParts.material(SILK, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 9:
		var x := -curtain_width * 0.5 + curtain_width * float(i) / 8.0
		TownParts.cylinder(_veil, "Strand%d" % i,
			Vector3(x, curtain_height * 0.5, 0.0),
			0.035, 0.035, curtain_height, mat, Vector3.ZERO, 6)
	for j in 5:
		var y := 0.35 + curtain_height * float(j) / 5.0
		TownParts.cylinder(_veil, "Cross%d" % j,
			Vector3(0, y, 0.0), 0.028, 0.028, curtain_width,
			mat, Vector3(0, 0, deg_to_rad(90.0)), 6)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(curtain_width, curtain_height, 0.4)
	shape.shape = box
	shape.position.y = curtain_height * 0.5
	add_child(shape)


func get_interaction_text() -> String:
	return hint_when_burning if burned else hint_when_unlit


func interact(_interactor: Node) -> void:
	Events.notification_requested.emit(get_interaction_text())


## Called by the player's `use_tool` action, never by a melee swing.
## Returns true only when this curtain actually caught fire.
func try_burn(_from: Node3D) -> bool:
	if burned:
		return false
	burned = true
	FireBurst.spawn(
		get_tree().current_scene,
		_from.global_position + Vector3(0, 1.0, 0) if _from != null else global_position,
		global_position + Vector3(0, curtain_height * 0.5, 0)
	)
	if _burn_tween != null and _burn_tween.is_valid():
		_burn_tween.kill()
	_burn_tween = create_tween()
	_burn_tween.tween_property(_veil, "scale", Vector3(1.0, 0.02, 1.0), 0.9)
	_burn_tween.parallel().tween_property(_veil, "position:y", curtain_height * 0.5, 0.9)
	_burn_tween.tween_callback(_clear_collision)
	Events.notification_requested.emit("The outer web blackens and falls away.")
	return true


func _clear_collision() -> void:
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape != null:
			shape.set_deferred("disabled", true)


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"burned": burned}


func load_data(data: Dictionary) -> void:
	if not bool(data.get("burned", false)):
		return
	burned = true
	if _veil != null:
		_veil.visible = false
	_clear_collision()
