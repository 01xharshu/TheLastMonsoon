extends SceneTree
## Run the actual player landing path against a physical floor.
func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var clock := preload("res://world/suryagarh/systems/game_time_system.gd").new()
	clock.name = "GameTimeSystem"
	world.add_child(clock)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20,1,20)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -.5
	world.add_child(floor_body)
	var actor = load("res://player/player.tscn").instantiate()
	world.add_child(actor)
	actor.set_physics_process(false)
	for frame in 60:
		await process_frame
	for height in [1.2,4.2]:
		actor.position = Vector3(0,height,0)
		actor.velocity = Vector3.ZERO
		await physics_frame
		for frame in 120:
			actor.velocity.y -= actor.gravity / 60.0
			actor._move_with_fall_damage()
			if actor.is_on_floor(): break
			await physics_frame
		var voice: Node = actor.get_node_or_null("ArjunCallouts")
		if not actor.is_on_floor() or (height < 2.0 and voice != null):
			push_error("Low drop triggered a remark or floor was missed")
			quit(1)
			return
		if height > 2.0:
			if voice == null or not voice.playing or voice.envelope.is_empty() or voice.expression.entries.is_empty():
				push_error("Hard landing did not play recorded speech with facial animation")
				quit(1)
				return
			actor.set_meta("story_cinematic", true)
			voice._process(0.0)
			if voice.playing or voice.expression != null:
				push_error("Cinematic did not release facial animation")
				quit(1)
				return
	print("ARJUN_LANDING_CALLOUT_PASS")
	world.queue_free()
	await process_frame
	quit()
