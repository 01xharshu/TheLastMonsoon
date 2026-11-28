extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var cannon_script = load("res://world/suryagarh/cannon/rampart_cannon.gd")
	assert(cannon_script != null and cannon_script.can_instantiate())
	var world := Node3D.new()
	root.add_child(world)
	var effects: Array[Node3D] = []
	for direction in [Vector3.LEFT, Vector3(1, .4, -1).normalized()]:
		var effect := preload("res://world/suryagarh/cannon/cannon_muzzle_effect.gd").new()
		effect.direction = direction
		world.add_child(effect)
		effect.global_position = Vector3(4, 8, 2)
		assert(effect.smoke.direction.is_equal_approx(direction))
		assert(not effect.smoke.local_coords)
		assert(effect.smoke.one_shot and effect.smoke.emitting)
		assert(effect.flash.light_energy > 0)
		effect._process(.1)
		assert(effect.flash.light_energy == 0)
		effects.append(effect)
	# Actual process time, rather than a timer callback on a retired gun.
	for effect in effects:effect._process(3.0)
	await process_frame
	await process_frame
	for effect in effects:assert(not is_instance_valid(effect))
	world.queue_free()
	await process_frame
	print("CANNON MUZZLE EFFECT PASS: two barrel directions, world-space smoke, flash decay, lifetime cleanup. Visual appearance unverified.")
	quit()
