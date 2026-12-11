class_name LoreFestivalSite
extends StaticBody3D
## One small, code-built station for a lore festival. It is a marker and an
## interaction, not a new manager: the day, requirements and reward live in
## `LoreFestivals`.

@export var festival_id: StringName = &"teeth_day"

var _label: Label3D
var _tick := 0.0
var _active := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.4, 1.0)
	shape.shape = box
	shape.position.y = 0.7
	add_child(shape)
	_build()
	_refresh()


func get_interaction_text() -> String:
	var name := LoreFestivals.display_name(festival_id)
	return ("Join the %s" % name) if _active else ("Read the %s marker" % name)


func interact(interactor: Node) -> void:
	var player := interactor as PlayerController
	if player == null:
		return
	var result: Dictionary = LoreFestivals.participate(festival_id, player)
	var name := LoreFestivals.display_name(festival_id)
	Events.dialogue_requested.emit(
		name, "A village day", PackedStringArray([String(result.get("text", ""))])
	)
	if bool(result.get("ok", false)):
		Events.notification_requested.emit("The village remembers the day.")
		Events.town_state_changed.emit()
	_refresh()


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.5:
		return
	_tick = 0.0
	_refresh()


func _refresh() -> void:
	_active = LoreFestivals.is_active(festival_id)
	if _label == null:
		return
	_label.text = LoreFestivals.display_name(festival_id)
	_label.modulate = Color(0.98, 0.82, 0.42) if _active else Color(0.78, 0.72, 0.6)


func _build() -> void:
	var stone := TownParts.material(Color(0.48, 0.44, 0.36, 1), 0.95)
	var timber := TownParts.material(Color(0.32, 0.21, 0.12, 1), 0.9)
	var honey := TownParts.material(Color(0.88, 0.6, 0.15, 1), 0.35)
	var silk := TownParts.material(Color(0.86, 0.82, 0.68, 1), 0.7)
	var bone := TownParts.material(Color(0.88, 0.85, 0.74, 1), 0.8)

	match festival_id:
		&"teeth_day":
			TownParts.cylinder(self, "BasketBase", Vector3(0, 0.12, 0), 0.38, 0.32, 0.24, timber, Vector3.ZERO, 12)
			TownParts.cylinder(self, "BasketRim", Vector3(0, 0.27, 0), 0.43, 0.4, 0.07, stone, Vector3.ZERO, 12)
			for i in 7:
				var angle := TAU * float(i) / 7.0
				var tooth := TownParts.sphere(
					self, "Tooth", Vector3(cos(angle) * 0.24, 0.34, sin(angle) * 0.24),
					0.045, 0.11, bone
				)
				tooth.rotation.z = -0.2 + float(i) * 0.06
		&"hive_humming":
			TownParts.box(self, "HiveTable", Vector3(0, 0.42, 0), Vector3(1.2, 0.12, 0.7), timber)
			for sx in [-1.0, 1.0]:
				TownParts.box(self, "HiveLeg", Vector3(sx * 0.48, 0.2, 0), Vector3(0.09, 0.4, 0.09), timber)
			TownParts.cylinder(self, "HoneyJar", Vector3(-0.25, 0.62, 0), 0.15, 0.14, 0.28, honey, Vector3.ZERO, 10)
			TownParts.cylinder(self, "SilkSpool", Vector3(0.3, 0.58, 0), 0.12, 0.1, 0.2, silk, Vector3.ZERO, 10)
			TownParts.box(self, "HiveBoard", Vector3(0, 0.7, -0.36), Vector3(0.7, 0.18, 0.04), stone)
		&"looming_night":
			for sx in [-1.0, 1.0]:
				TownParts.box(self, "LoomPost", Vector3(sx * 0.5, 0.8, 0), Vector3(0.1, 1.6, 0.1), timber)
			TownParts.box(self, "LoomBeam", Vector3(0, 1.5, 0), Vector3(1.25, 0.1, 0.1), timber)
			TownParts.box(self, "LoomCloth", Vector3(0, 0.85, 0), Vector3(0.9, 1.1, 0.04), silk)
			for i in 5:
				TownParts.box(self, "WarpThread", Vector3(-0.3 + float(i) * 0.15, 0.85, -0.04), Vector3(0.015, 1.0, 0.015), silk)
			TownParts.cylinder(self, "LoomSpool", Vector3(0.62, 0.18, 0), 0.11, 0.1, 0.18, silk, Vector3.ZERO, 10)

	_label = Label3D.new()
	_label.name = "FestivalName"
	_label.position = Vector3(0, 1.8, 0)
	_label.font_size = 30
	_label.pixel_size = 0.0028
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.outline_size = 8
	_label.outline_modulate = Color(0.06, 0.05, 0.04)
	add_child(_label)
