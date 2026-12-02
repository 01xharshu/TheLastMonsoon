extends SceneTree
var failures: Array[String] = []
const Layout = preload("res://world/suryagarh/landscape_layout.gd")
var layout := Layout.new()
var saves: Node

func _initialize() -> void:
	call_deferred("validate")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func validate() -> void:
	saves = root.get_node("SaveManager")
	var temporary := OS.get_environment("TLM_SAVE_TEST_DIR")
	if temporary.is_empty() or not temporary.begins_with(OS.get_environment("TMPDIR")):
		push_error("TLM_SAVE_TEST_DIR must be an OS temporary directory")
		quit(2); return
	saves.save_root = temporary + "/saves"
	saves.settings_path = temporary + "/settings.cfg"
	check(saves.newest_slot() == 0,"Fresh save directory should have no Continue slot")
	var world: Node3D = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	for i in 30: await physics_frame
	var player: CharacterBody3D = world.get_node("Player")
	player.set_physics_process(false)
	var inventory: Node = player.get_node("InventoryComponent")
	var survival: Node = player.get_node("SurvivalComponent")
	var equipment: Node3D = player.get_node("VisualRoot/CharacterVisual").equipment
	player.global_position = Vector3(-245,layout.height(-245,185)+1.0,185)
	player.rotation.y = 0.42
	player.camera_pitch = -0.25
	world.get_node("GameTimeSystem").total_game_minutes = 2200.0
	inventory.add_item("water_bag",1)
	inventory.add_item("roti",3)
	inventory.add_water(1.25)
	survival.hydration = 43.0
	equipment.selected = 1
	equipment.stowed = false
	equipment._refresh()
	var door = world.get_node("Settlement/BhairavpurHouse1/EntranceDoor")
	door.restore_state(false)
	var shutters = world.get_node("Settlement/BhairavpurHouse1/TimberWindowFrameEast/PairedWoodShutters")
	shutters.swing_direction=-1.0
	shutters.restore_state(true)
	var display: Node3D = world.find_child("SidearmSupply_utility_knife",true,false)
	var rebuilt_display: Node3D
	var display_parent: Node
	if is_instance_valid(display):
		display_parent = display.get_parent()
		rebuilt_display = display.duplicate()
		rebuilt_display.name = display.name
		var before_pickup := player.global_position
		player.global_position = display.global_position
		display.collect(player,false)
		player.global_position = before_pickup
		check(display.is_queued_for_deletion(),"Police display clears on Keep")
		await process_frame
	else:
		check(false,"Police knife display missing")
	for slot in range(1,4):
		check(saves.save_game(world,slot),"Could not create fresh slot %d" % slot)
		check(not saves.read_slot(slot).is_empty(),"Fresh slot %d unreadable" % slot)
	inventory.add_item("roti",1)
	check(saves.save_game(world,2),"Could not replace existing slot 2")
	check(saves.last_error.is_empty(),"Successful save retained failure message")
	check(not FileAccess.file_exists(saves.slot_path(2)+".tmp"),"Successful save left temporary file")
	var newest: Dictionary = saves.read_slot(2)
	newest["saved_at"] = int(Time.get_unix_time_from_system())+2
	var newest_file := FileAccess.open(saves.slot_path(2),FileAccess.WRITE)
	newest_file.store_string(JSON.stringify(newest));newest_file.close()
	var original_root: String = saves.save_root
	var blocker := FileAccess.open(temporary+"/blocked",FileAccess.WRITE)
	blocker.store_string("directory creation blocker");blocker.close()
	saves.save_root = temporary+"/blocked/saves"
	check(not saves.save_game(world,2),"Invalid save destination reported success")
	saves.save_root = original_root
	check(saves.read_slot(2).items.roti == 4,"Failed write changed good slot")
	door.restore_state(true)
	shutters.swing_direction=1.0
	shutters.restore_state(false)
	check(saves.newest_slot()==2,"Continue did not choose newest slot")
	var saved_position := player.global_position
	player.global_position = Vector3.ZERO
	inventory.items.clear()
	inventory.stored_water_liters = 0
	survival.hydration = 100
	equipment.stowed = true
	if is_instance_valid(rebuilt_display):
		display_parent.add_child(rebuilt_display)
	saves.pending_slot = 2
	saves.apply_pending(world)
	if is_instance_valid(rebuilt_display):
		check(rebuilt_display.is_queued_for_deletion(),"Collected police display respawned on restore")
	check(is_instance_valid(world.find_child("SidearmSupply_pistol",true,false)),"Untaken police sidearm disappeared")

	check(player.global_position.distance_to(saved_position)<0.01,"Player position did not restore")
	check(not door.opened and is_zero_approx(door.swing),"Manual door state did not restore from slot")
	check(shutters.swing_direction == -1.0,"Manual shutter swing direction did not restore from slot")
	check(shutters.opened and is_equal_approx(shutters.swing,1.0),"Manual shutter state did not restore from slot")
	check(absf(world.get_node("GameTimeSystem").total_game_minutes-2200.0)<0.01,"Game time did not restore")
	check(inventory.get_item_count("roti")==4 and inventory.has_water_bag(),"Inventory did not restore")
	check(absf(inventory.stored_water_liters-1.25)<0.01,"Pouch water did not restore")
	check(absf(survival.hydration-43.0)<0.01,"Hydration did not restore")
	check(equipment.selected==1 and not equipment.stowed,"Weapon state did not restore")
	# A multi-charge pistol reload must survive a disk roundtrip at its real pace.
	inventory.add_item("pistol",1)
	inventory.add_item("pistol_ball",3)
	equipment.selected = 3
	equipment.stowed = false
	equipment._refresh()
	var pistol: Node = player.get_node("PistolCombat")
	pistol.rounds = 0
	pistol.reload_charges = 3
	pistol.reload_duration = 10.0
	pistol.reload_remaining = 7.5
	check(saves.save_game(world,3),"Could not save multi-charge pistol reload")
	pistol.rounds = 4
	pistol.reload_charges = 1
	pistol.reload_duration = 4.0
	pistol.reload_remaining = .2
	saves.pending_slot = 3
	saves.apply_pending(world)
	check(pistol.rounds == 0 and pistol.reload_charges == 3 and is_equal_approx(pistol.reload_duration,10.0) and is_equal_approx(pistol.reload_remaining,7.5),"Pistol reload lost charges or elapsed time during restore")
	pistol._finish_reload()
	check(pistol.rounds == 3 and inventory.get_item_count("pistol_ball") == 0,"Restored pistol reload lost or duplicated ammunition")
	# Keep the new pistol's chamber/reload independent from the Adams revolver.
	inventory.add_item("indian_pistol",1)
	inventory.add_item("pistol_ball",2)
	equipment.select_weapon(6)
	var indian_pistol: Node = player.get_node("IndianPistolCombat")
	indian_pistol.rounds = 0
	indian_pistol.reload_remaining = 2.2
	check(saves.save_game(world,3),"Could not save Indian pistol reload")
	indian_pistol.rounds = 1
	indian_pistol.reload_remaining = 0.0
	pistol.rounds = 0
	saves.pending_slot = 3
	saves.apply_pending(world)
	check(equipment.selected == 6 and indian_pistol.rounds == 0 and is_equal_approx(indian_pistol.reload_remaining,2.2),"Indian pistol selection or reload did not restore")
	check(pistol.rounds == 3,"Indian pistol reload overwrote the Adams chamber")
	indian_pistol._finish_reload()
	check(indian_pistol.rounds == 1 and inventory.get_item_count("pistol_ball") == 1,"Indian pistol restore lost or duplicated a ball")
	saves.set_option("mouse",1.4)
	saves.options["mouse"] = 1.0
	saves.load_options()
	check(absf(float(saves.options.mouse)-1.4)<0.01,"Mouse setting did not persist")
	check(absf(player.mouse_sensitivity-0.0035)<0.00001,"Mouse setting was not applied")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves.slot_path(2)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves.save_root))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves.settings_path))
	var report := {"status":"PASS" if failures.is_empty() else "FAIL","slot":2,"restored_position":player.global_position,"restored_water_liters":inventory.stored_water_liters,"door_closed_restored":not door.opened,"shutters_open_restored":shutters.opened,"failures":failures}
	print("SAVE FLOW VALIDATION ",JSON.stringify(report))
	saves.quit_game(0 if failures.is_empty() else 1)
