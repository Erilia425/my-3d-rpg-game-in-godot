class_name MarriageAltar
extends StaticBody3D
## The chapel altar. E proposes to the candidate currently shown; right-click
## considers the next name. Only trusted, unwanted people can say yes.

const STONE := Color(0.56, 0.54, 0.5, 1)
const CLOTH := Color(0.6, 0.18, 0.2, 1)

var _index := 0
var _player: Node = null


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	_build()


func get_interaction_text() -> String:
	if MarriageLog.is_married():
		return "Married to %s" % MarriageLog.spouse_name()
	var person := _current()
	if person.is_empty():
		return ""
	var name := MarriageLog.name_for(person)
	var trust := WorldState.get_trust(person)
	if trust < MarriageLog.TRUST_REQUIRED:
		return "%s (trust %d/%d)" % [name, trust, MarriageLog.TRUST_REQUIRED]
	return "Marry %s (%d coins)" % [name, MarriageLog.GIFT_COINS]


func get_secondary_interaction_text() -> String:
	if MarriageLog.is_married():
		return ""
	return "Consider another"


func secondary_interact(_interactor: Node) -> bool:
	if MarriageLog.is_married():
		return false
	_index = (_index + 1) % MarriageLog.CANDIDATES.size()
	return true


func interact(interactor: Node) -> void:
	var person := _current()
	if person.is_empty():
		return
	var refused := MarriageLog.marry(person)
	if refused.is_empty():
		Events.notification_requested.emit(
			"You and %s are married. The house is yours together." % MarriageLog.spouse_name()
		)
		# Landing the stamina bonus immediately instead of on the next load.
		if interactor != null and interactor.has_method(&"apply_progression"):
			interactor.call(&"apply_progression")
	else:
		Events.notification_requested.emit(refused)


func _current() -> StringName:
	if MarriageLog.CANDIDATES.is_empty():
		return &""
	return MarriageLog.CANDIDATES[_index % MarriageLog.CANDIDATES.size()]["id"]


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


func _build() -> void:
	_box("AltarBase", Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.8), STONE)
	_box("AltarTop", Vector3(0, 0.93, 0), Vector3(1.6, 0.08, 0.9), STONE)
	_box("AltarCloth", Vector3(0, 0.985, 0), Vector3(1.2, 0.02, 0.6), CLOTH)
	var label := Label3D.new()
	label.name = "AltarLabel"
	label.text = "Vows"
	label.font_size = 40
	label.pixel_size = 0.004
	label.position = Vector3(0, 1.2, -0.42)
	label.modulate = Color(0.85, 0.78, 0.6)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 1.3, 0.9)
	var collision := CollisionShape3D.new()
	collision.name = "AltarCollision"
	collision.position = Vector3(0, 0.65, 0)
	collision.shape = shape
	add_child(collision)
