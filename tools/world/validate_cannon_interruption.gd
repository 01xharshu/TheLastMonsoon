extends SceneTree
class TestInventory extends RefCounted:
	var rounds := 2
	func get_item_count(_id: String) -> int:return rounds
	func remove_item(_id: String, count: int) -> bool:
		if rounds < count:return false
		rounds -= count
		return true
class TestActor extends CharacterBody3D:
	var inventory := TestInventory.new()
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var cannon_script=load("res://world/suryagarh/cannon/rampart_cannon.gd")
	assert(cannon_script.can_instantiate())
	var gun:Node3D=cannon_script.new()
	world.add_child(gun)
	gun.set_physics_process(false)
	var actor := TestActor.new()
	world.add_child(actor)
	gun.operator = actor
	actor.set_meta("cannon_operating", true)
	assert(gun.practice_next())
	gun._physics_process(1.0)
	gun.stop_operating()
	assert(gun.drill_step == 0 and gun.drill_remaining == 0)
	gun._physics_process(10.0)
	assert(not gun.trained)
	gun.operator = actor
	actor.set_meta("cannon_operating", true)
	for step in 4:
		assert(gun.practice_next())
		gun._physics_process(2.1)
	assert(gun.trained)
	assert(gun.start_reload())
	gun._physics_process(4.0)
	gun.stop_operating()
	assert(gun.reload_remaining == 0 and actor.inventory.rounds == 2)
	gun.operator = actor
	actor.set_meta("cannon_operating", true)
	assert(gun.start_reload())
	gun._physics_process(4.1)
	assert(not gun.loaded and actor.inventory.rounds == 2)
	# Ownership loss on the completion frame must abort before removing ammo.
	actor.remove_meta("cannon_operating")
	gun._physics_process(4.1)
	assert(gun.operator == null and not gun.loaded and actor.inventory.rounds == 2)
	gun.operator = actor
	actor.set_meta("cannon_operating", true)
	assert(gun.start_reload())
	gun._physics_process(8.1)
	assert(gun.loaded and actor.inventory.rounds == 1)
	gun.stop_operating()
	assert(gun.loaded)
	world.queue_free()
	await process_frame
	print("CANNON INTERRUPTION PASS: partial drill repeats; interrupted reload restarts; lost ownership cannot consume ammunition; complete load consumes once and remains loaded. Isolated operation fixture.")
	quit()
