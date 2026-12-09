class_name HidingSpot
extends StaticBody3D
## A cabinet you can actually get inside. While Rowan is hidden the world keeps
## moving, but his noise and scent drop to nothing and creatures stop noticing
## him. E or right-click leaves again.
##
## The cabinet is built in code and sits on the `interactable` layer only, so the
## player can stand inside it without the physics body pushing them back out.

@export var spot_id: StringName = &"hiding.cabinet.unnamed"
@export var hide_offset: Vector3 = Vector3(0.0, 0.4, -0.12)
@export var hide_yaw: float = 0.0

var hide_position: Vector3:
	get:
		return global_position + hide_offset

var _player: Node = null
var _panel: CanvasLayer = null
var _leave_lock := 0.0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	_build_body()
	_build_panel()


func get_interaction_text() -> String:
	return "Leave the cabinet" if HidingState.is_hidden() else "Hide in the cabinet"


func get_secondary_interaction_text() -> String:
	return "" if HidingState.is_hidden() else "Step inside"


func interact(interactor: Node) -> void:
	if HidingState.is_hidden():
		_leave()
		return
	if interactor == null or not interactor.has_method(&"enter_hiding"):
		return
	_player = interactor
	_leave_lock = 0.25
	interactor.call("enter_hiding", self)
	QuestLog.set_flag(StringName("hiding.found.%s" % spot_id))
	Events.interaction_prompt_changed.emit("")
	Events.notification_requested.emit("You are hidden. Press E to leave.")
	if _panel != null:
		_panel.show()


## Right-click is the project's existing second verb; no new input action.
func secondary_interact(_interactor: Node) -> bool:
	if not HidingState.is_hidden():
		return false
	_leave()
	return true


func has_secondary_action() -> bool:
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _leave_lock > 0.0:
		return
	if not HidingState.is_hidden():
		return
	if _player == null or not is_instance_valid(_player):
		return
	if _player.call("get_hiding_spot") != self:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"block"):
		_leave()


func _process(delta: float) -> void:
	_leave_lock = maxf(_leave_lock - delta, 0.0)


func _leave() -> void:
	if _player != null and is_instance_valid(_player) and HidingState.is_hidden():
		_player.call("leave_hiding")
	if _panel != null:
		_panel.hide()
	Events.interaction_prompt_changed.emit("")
	Events.notification_requested.emit("You step out of the cabinet.")


func _box(name: String, at: Vector3, size: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.9
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.name = name
	part.mesh = mesh
	part.position = at
	add_child(part)


func _build_body() -> void:
	var wood := Color(0.36, 0.24, 0.14, 1)
	var trim := Color(0.2, 0.13, 0.08, 1)
	_box("CabinetBack", Vector3(0, 0.95, 0.3), Vector3(1.15, 1.9, 0.08), wood)
	_box("CabinetLeft", Vector3(-0.56, 0.95, 0.0), Vector3(0.08, 1.9, 0.62), wood)
	_box("CabinetRight", Vector3(0.56, 0.95, 0.0), Vector3(0.08, 1.9, 0.62), wood)
	_box("CabinetTop", Vector3(0, 1.92, 0.0), Vector3(1.2, 0.08, 0.68), trim)
	_box("CabinetBase", Vector3(0, 0.04, 0.0), Vector3(1.2, 0.08, 0.68), trim)
	_box("CabinetDoorLeft", Vector3(-0.28, 0.98, -0.31), Vector3(0.54, 1.75, 0.05), wood)
	_box("CabinetDoorRight", Vector3(0.28, 0.98, -0.31), Vector3(0.54, 1.75, 0.05), wood)
	_box("CabinetHandle", Vector3(0.06, 0.98, -0.35), Vector3(0.05, 0.16, 0.05), Color(0.8, 0.65, 0.3, 1))
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 1.95, 0.7)
	var collision := CollisionShape3D.new()
	collision.name = "CabinetCollision"
	collision.position = Vector3(0, 0.98, 0)
	collision.shape = shape
	add_child(collision)


func _build_panel() -> void:
	_panel = CanvasLayer.new()
	_panel.name = "HidingPanel"
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.03, 0.68)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(shade)
	var label := Label.new()
	label.text = "Hidden in the cabinet   ·   [E] or [Right Click] to leave"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.95, 0.89, 0.72, 1))
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.offset_left = -260.0
	label.offset_right = 260.0
	label.offset_top = -16.0
	label.offset_bottom = 16.0
	_panel.add_child(label)
	add_child(_panel)
	_panel.hide()
