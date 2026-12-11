class_name LanternWeakpoint
extends StaticBody3D
## Damage target for the Lantern Moth's thorax; it is hittable only when exposed.

func is_weakpoint_exposed() -> bool:
	var moth := get_parent().get_parent() as Node
	return moth != null and moth.has_method(&"is_weakpoint_exposed") and bool(moth.call(&"is_weakpoint_exposed"))
