extends "res://objects/hinged_door.gd"
## Park paired leaves flat against the adjacent wall, keeping inquiry paths clear.

var station_external_bolt := false

func _has_low_latch() -> bool:
	return false

func station_latch_access(at: Vector3) -> bool:
	if station_external_bolt and locked:
		return false
	return is_inside(at) or (not locked and not inside_only) or outside_latch_access

func interact(player: CharacterBody3D) -> void:
	if station_latch_access(player.global_position):
		super.interact(player)

func _label() -> void:
	super._label()
	if station_external_bolt and locked and not opened:
		interaction_text = "Register store · bolted from corridor"
	elif inside_only and not opened:
		interaction_text = "Duty chamber · opens from inside"

func _leaf_transform(index: int, amount: float) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	var basis := Basis(Vector3.UP, side * amount * PI * swing_direction)
	var hinge := Vector3(side * width * .5, 0, 0)
	return Transform3D(basis, hinge + basis * Vector3(-side * width * .25, height * .5, 0))

func _apply_swing() -> void:
	for i in leaf_pivots.size():
		var side := -1.0 if i == 0 else 1.0
		leaf_pivots[i].rotation.y = side * swing * PI * swing_direction
		leaf_shapes[i].transform = _leaf_transform(i, swing)
