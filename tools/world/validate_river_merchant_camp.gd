extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print("MERCHANT CAMP ", "PASS " if condition else "FAIL ", label)
	failed = failed or not condition

func run() -> void:
	var world: Node3D = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var deadline := Time.get_ticks_msec() + 100000
	var errands: Node3D
	while Time.get_ticks_msec() < deadline:
		await process_frame
		errands = world.get_node_or_null("ErrandSystem")
		if errands != null and errands.targets.has("river_trader_porter"):
			break
	if errands == null or not errands.targets.has("river_trader_porter"):
		push_error("Riverside camp did not finish installing")
		await root.get_node("SaveManager").quit_game(1)
		return
	var camp := errands.get_node("RiverMerchantCamp") as Node3D
	var player := world.get_node("Player") as CharacterBody3D
	player.set_physics_process(false)
	var layout: RefCounted = world.layout
	var river_edge: float = layout.river_x(camp.position.z)-layout.river_width(camp.position.z)
	check(river_edge-camp.global_position.x > 20.0, "camp stands inland on the west bank")
	check(camp.find_children("SaggingCanvas","MeshInstance3D",true,false).size()==2,"two canvas shelters built")
	check(errands.targets.has("river_trader_partner"),"three existing model actors installed")
	player.get_node("UI/WorldMap").refresh_sites()
	check(player.get_node("UI/WorldMap").sites.has("Riverside Merchant Camp"),"camp listed on shared map")
	if OS.get_environment("TLM_MERCHANT_VIEW_ONLY") == "1":
		check(await review_view(world,camp,player),"native merchant camp still captured")
		await root.get_node("SaveManager").quit_game(1 if failed else 0)
		return
	var job := "river_traders_parcel"
	var inventory := player.get_node("InventoryComponent")
	var starting_money: int = inventory.get_item_count("rupees")
	var merchant: Node3D = errands.targets.river_traders
	var start: Vector3 = camp.ground(camp.to_global(Vector3(2,0,9)))
	player.global_position = start + Vector3.UP
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	var pivot := player.get_node("CameraPivot") as Node3D
	for frame in 6:
		await physics_frame
	Input.action_press("move_forward")
	for frame in 240:
		var offset := merchant.global_position - player.global_position
		if offset.length() < 1.5:
			break
		pivot.global_rotation.y = atan2(-offset.x,-offset.z)
		await physics_frame
	Input.action_release("move_forward")
	player.set_physics_process(false)
	check(player.global_position.distance_to(merchant.global_position)<1.5,"actual Arjun walks into interaction range from south meadow")
	errands.use_endpoint("river_traders",player)
	var reader := player.get_node("UI/IdentityScroll")
	for frame in 90:
		await process_frame
		if reader.opening and reader.motion.held_page:
			break
	var has_offer: bool = reader.opening and reader.motion.held_page and not reader.pages.is_empty() and reader.pages[0].title == errands.JOBS[job].title
	check(has_offer,"merchant presents the parcel job in the shared handheld reader")
	if has_offer:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = true
		reader._input(key)
		for frame in 120:
			await process_frame
			if errands.active == job:
				break
	var accepted: bool = errands.active == job
	check(accepted and not player.get_meta("document_busy",false),"accepting the page closes the reader and starts the job")
	errands.close_panel()
	if accepted:
		errands.use_endpoint("river_traders",player)
		check(errands.stages.get(job,"")=="carrying","nearby merchant hands over sealed parcel")
		var saved: Dictionary = errands.export_state()
		errands.restore_state(JSON.parse_string(JSON.stringify(saved)))
		check(errands.active==job and errands.stages.get(job,"")=="carrying","mid-delivery state restores")
		var market: Node3D = errands.targets.market
		player.global_position = market.global_position + Vector3(0,0,1.1)
		await physics_frame
		errands.use_endpoint("market",player)
		player.global_position += Vector3(4,0,0)
		for frame in 900:
			await physics_frame
			if errands.active.is_empty():
				break
		check(errands.active.is_empty(),"existing physical market handover completes")
		check(inventory.get_item_count("rupees")==starting_money+9,"nine rupees paid once")
		check(not errands.job_available(job),"completed job cannot pay twice")
	if not OS.get_environment("TLM_MERCHANT_REVIEW").is_empty():
		check(await review_view(world,camp,player),"native merchant camp still captured")
	await root.get_node("SaveManager").quit_game(1 if failed else 0)

func review_view(world: Node3D, camp: Node3D, player: CharacterBody3D) -> bool:
	var output := OS.get_environment("TLM_MERCHANT_REVIEW")
	if DisplayServer.get_name()=="headless" or output.is_empty() or not output.begins_with(OS.get_temp_dir()):
		return false
	var camera := Camera3D.new()
	world.add_child(camera)
	player.global_position = camp.ground(camp.to_global(Vector3(3,0,11))) + Vector3.UP
	player.hide()
	player.get_node("UI").hide()
	camera.make_current()
	for index in 2:
		var offset := Vector3(-10,0,7) if index==0 else Vector3(3,0,11)
		camera.global_position = camp.ground(camp.to_global(offset)) + Vector3.UP*1.8
		camera.look_at(camp.to_global(Vector3(0,1.4,-1)))
		for frame in 8:
			await process_frame
		RenderingServer.force_draw(false)
		var frame_image := root.get_texture().get_image()
		if frame_image == null or frame_image.save_png(output.path_join("river_camp_%d.png"%index)) != OK:
			return false
	print("MERCHANT CAMP REVIEW ",output)
	var deadline := Time.get_ticks_msec()+45000
	while Time.get_ticks_msec()<deadline and not FileAccess.file_exists(output.path_join("river_camp_done")):
		await process_frame
	return true
