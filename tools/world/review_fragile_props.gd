extends "res://tools/world/review_pottery_house.gd"
## Actual Player sprint, real firearm fire(), and rendered fracture progression.
func _run() -> void:
	root.size = Vector2i(1280,720)
	world = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	player = world.get_node("Player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for i in 15: await physics_frame
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	world.get_node("GameTimeSystem").clock_paused = true
	var home: Node3D = world.get_node("Settlement/BhairavpurHouse30")
	var kit: Node3D = home.get_node("PotteryKit")
	var runner = kit.get_node("FinishedPot")
	await _walk_route("ordinary walking by pottery",[Vector2(-343,167.1),Vector2(-340.8,167.1)])
	_check(not runner.is_broken,"ordinary walking leaves vessel intact")
	var start := home.to_global(Vector3(.8,.95,1.1))
	player.global_position = start
	player.velocity = Vector3.ZERO
	player.get_node("CameraPivot").global_rotation.y = -PI*.5
	for i in 12: await physics_frame
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var peak := 0.0
	for i in 90:
		await physics_frame
		peak = maxf(peak,Vector2(player.velocity.x,player.velocity.z).length())
		if runner.is_broken: break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("RUN DIAGNOSTIC peak=",peak," player=",home.to_local(player.global_position)," near=",runner.nearby.size()," target=",runner.position)
	_check(runner.is_broken,"actual Player sprint breaks fired pot")
	for i in 60: await physics_frame
	_check(runner.collision_layer == 0,"broken vessel no longer blocks Player or bullets")
	_check(runner.fragments.size() == 8,"eight bounded fragments from fired pot")
	var shot = kit.get_node("WorkingWaterJar")
	player.global_position = home.to_global(Vector3(0,.95,7))
	player.velocity = Vector3.ZERO
	for i in 15: await physics_frame
	player.inventory.add_item("enfield",1)
	var equipment = player.get_node("VisualRoot/CharacterVisual").equipment
	equipment.select_weapon(1)
	equipment.stowed = false
	var firearm = player.get_node("RifleCombat")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.global_position = home.to_global(Vector3(0,1.6,7))
	camera.look_at(shot.global_position+Vector3.UP*.22)
	camera.make_current()
	firearm.camera = camera
	firearm.aiming = true
	firearm.rounds = 1
	var before: int = firearm.shots_fired
	firearm.fire()
	for i in 3: await physics_frame
	_check(firearm.shots_fired == before+1,"actual rifle fire consumes a shot")
	_check(shot.is_broken,"actual muzzle ray breaks water jar")
	player.set_physics_process(false)
	player.hide()
	for layer in world.find_children("*","CanvasLayer",true,false): layer.hide()
	camera.global_position = home.to_global(Vector3(2.0,1.3,6.1))
	camera.look_at(home.to_global(Vector3(3.5,.35,4.45)))
	for stage in ["burst","fall","settled"]:
		for i in (12 if stage != "settled" else 45): await physics_frame
		if DisplayServer.get_name() != "headless":
			RenderingServer.force_draw()
			_check(root.get_texture().get_image().save_png("res://docs/world/captures/fragile_props_"+stage+".png") == OK,"capture "+stage)
	_check(not shot.is_physics_processing(),"broken prop has no ongoing impact polling")
	var dry = home.get_node("DryingPot")
	dry.take_damage(38)
	for i in 30: await physics_frame
	_check(dry.is_broken and dry.unfired,"unfired pottery uses shorter crumble animation")
	if DisplayServer.get_name() != "headless":
		camera.global_position = home.to_global(Vector3(.2,1.6,6))
		camera.look_at(home.to_global(Vector3(-3.65,.15,4.5)))
		for i in 4: await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://docs/world/captures/fragile_props_unfired.png")
	var water = load("res://objects/water_pot.tscn").instantiate()
	world.add_child(water)
	water.global_position = Vector3(-357,7.6,165)
	water.take_damage(38)
	for i in 4: await physics_frame
	_check(water.water_available_per_fill == 0 and water.collision_layer == 0,"broken interactive water pot cannot supply water")
	var well = world.get_node("Settlement/BhairavpurVillageWell/WellBody")
	well.take_damage(60)
	_check(well.breakage == null and well.water_available_per_fill > 0,"masonry well is not a fragile earthen vessel")
	var covered = world.get_node("Settlement/BhairavpurHouse1/CultivatingKit/CoveredWaterVessel0/VesselCollision")
	covered.take_damage(38)
	for i in 45: await physics_frame
	_check(covered.is_broken and not covered.get_parent().get_node("StoredWater").visible,"covered water vessel breaks and hides stored water")
	var broken_count := 0
	for prop in get_nodes_in_group("fragile_household_prop"):
		if not prop.is_broken and broken_count < 13:
			prop.take_damage(38)
			broken_count += 1
	for i in 45: await physics_frame
	var retained := 0
	for ref_ in load("res://objects/household/breakable_earthenware.gd").debris_sets:
		if is_instance_valid(ref_.get_ref()): retained += 1
	_check(retained <= 12 and broken_count == 13,"thirteen further impacts retain at most twelve debris sets")
	var count := 0
	for prop in get_nodes_in_group("fragile_household_prop"):
		if prop.is_physics_processing(): count += 1
	_check(count == 0,"no distant or broken props actively poll impacts")
	FileAccess.open("res://docs/world/fragile_props_"+("headless" if DisplayServer.get_name()=="headless" else "metal")+".json",FileAccess.WRITE).store_string(JSON.stringify({"status":"PASS" if failures.is_empty() else "FAIL","failures":failures,"fragile_prop_count":get_nodes_in_group("fragile_household_prop").size(),"rifle_shot":shot.is_broken,"sprint":runner.is_broken,"fragments":shot.fragments.size()},"\t")+"\n")
	print("FRAGILE PROPS ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
