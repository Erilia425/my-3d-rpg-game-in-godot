extends Node3D
## Applies original 2D art to an imported GLB placed in a .tscn file.

@export var texture: Texture2D


func _ready() -> void:
	await get_tree().process_frame
	preload("res://features/world/glb_art.gd").apply_texture(self, texture)
