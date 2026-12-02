extends Marker3D
## Story code can open a selected aperture without changing the sill contact.
var shutter: Node3D
var opened := false

func set_open(value: bool) -> void:
	opened = value
	if shutter == null:
		return
	shutter.visible = not value
	for body in shutter.find_children("*", "StaticBody3D", true, false):
		for shape in body.find_children("*", "CollisionShape3D", true, false):
			shape.set_deferred("disabled", value)
