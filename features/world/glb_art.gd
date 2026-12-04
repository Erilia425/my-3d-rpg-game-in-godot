extends RefCounted
## Attaches original 2D artwork to an imported GLB so the model keeps the
## Hollow's painted look. A new material is created per mesh; the GLB resource
## itself and all original sprites are never modified.

static func apply_texture(root: Node3D, texture: Texture2D) -> void:
	if root == null or texture == null:
		return
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var existing := mesh.material_override as StandardMaterial3D
		if existing == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			existing = mesh.mesh.surface_get_material(0) as StandardMaterial3D
		# Properly UV-mapped GLBs already carry the original art.
		if existing != null and existing.albedo_texture != null:
			continue
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.4
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = material
