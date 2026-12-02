extends SceneTree
var world: Node3D
var camera: Camera3D
var failures: Array[String] = []
var checks := 0
var captures := ""
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures.append(label)
	print("CANNON HUMAN ","PASS " if ok else "FAIL ",label)
func _initialize() -> void:call_deferred("run")
func capture(label: String) -> void:
	if captures.is_empty() or DisplayServer.get_name()=="headless":return
	camera.make_current()
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(captures.path_join(label+".png"))
func capture_fpv(gun:Node3D,label:String) -> void:
	if captures.is_empty() or DisplayServer.get_name()=="headless":return
	gun.console.show();gun.console._process(0)
	for i in 2:await process_frame
	gun.console.view._process(0);gun.console.view.activate()
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(captures.path_join(label+".png"))
	gun.console.hide()
func wait_station(gun: Node3D) -> bool:
	for i in 800:
		await physics_frame
		if gun.operator==null:return false
		if gun.operator_ready():return true
	return false
func run() -> void:
	root.size=Vector2i(1280,800);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	captures=OS.get_environment("TLM_CANNON_HUMAN_CAPTURE")
	if not captures.is_empty():DirAccess.make_dir_recursive_absolute(captures)
	world=Node3D.new();root.add_child(world);current_scene=world
	var clock:=Node.new();clock.name="GameTimeSystem";clock.set_script(load("res://world/suryagarh/systems/game_time_system.gd"));world.add_child(clock)
	var floor_body:=StaticBody3D.new();world.add_child(floor_body)
	var solid:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(120,.4,120);solid.shape=box;solid.position.y=-.2;floor_body.add_child(solid)
	var mesh:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(120,120);mesh.mesh=plane;floor_body.add_child(mesh)
	var env:=WorldEnvironment.new();var settings:=Environment.new();settings.background_mode=Environment.BG_COLOR;settings.background_color=Color(.23,.27,.3);settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;settings.ambient_light_color=Color(.7,.7,.7);env.environment=settings;world.add_child(env)
	var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-45,-25,0);world.add_child(light)
	var player:CharacterBody3D=load("res://player/player.tscn").instantiate();world.add_child(player);player.position=Vector3(3,.95,1.2);player.get_node("UI").hide()
	var gun:Node3D=load("res://world/suryagarh/cannon/rampart_cannon.gd").new();world.add_child(gun);gun.get_node("CannonPoliceDuty").enabled=false;gun.report.volume_db=-80
	if DisplayServer.get_name()=="headless":gun.report.stream=null
	camera=Camera3D.new();world.add_child(camera);camera.position=Vector3(5,3.1,5);camera.look_at(Vector3(0,1,.1));camera.fov=48;camera.current=true
	for i in 25:await physics_frame
	player.set_process_unhandled_input(false)
	var visual:Node3D=player.get_node("VisualRoot/CharacterVisual")
	var original_stowed:bool=visual.equipment.stowed
	var original_layers:Dictionary={}
	for mesh_node in player.find_children("*","MeshInstance3D",true,false):original_layers[mesh_node]=mesh_node.layers
	gun.interact(player)
	check(gun.operator==player,"actual Arjun claims cannon")
	var arjun_arrived:bool=await wait_station(gun)
	check(arjun_arrived,"Arjun walks around carriage and reaches side station")
	if arjun_arrived:
		await capture_fpv(gun,"fpv_ready")
		gun.console.hide();capture("arjun_ready")
		gun.console.view._process(0);gun.console.view.activate()
		check(gun.console.view.first_person and gun.console.view.camera.current and (DisplayServer.get_name()=="headless" or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED),"cannon enters captured first-person camera")
		var view:Node=gun.console.view
		var mount:Vector3=gun.to_global(view.MOUNT)
		check(view.camera.global_position.distance_to(mount)<.0001,"gunner camera is fixed behind cannon")
		var idle_transform:Transform3D=view.camera.global_transform
		for i in 12:await physics_frame
		check(view.camera.global_transform.is_equal_approx(idle_transform),"fixed view has no operator head bob or free movement")
		check((view.camera.cull_mask & view.IGNITION_PROP_LAYER)==0 and (view.camera.cull_mask & view.OPERATOR_VIEW_LAYER)==0,"gunner view excludes ignition staff props")
		check(gun.console.find_child("AimPointer",true,false)!=null,"centered cannon aim pointer exists")
		var old_yaw:float=gun.traverse
		var mouse:=InputEventMouseMotion.new();mouse.relative=Vector2(10,-5);gun.console.view._input(mouse)
		check(gun.traverse>old_yaw and gun.elevation>5,"mouse directly aims cannon in FPV")
		view._process(0)
		check((-view.camera.global_basis.z).dot(-gun.barrel.global_basis.z)>.9999,"camera direction follows cannon traverse and elevation")
		Input.action_press("aim")
		view._process(.25)
		check(view.camera.fov<view.DEFAULT_FOV,"focus zoom narrows field of view without moving mount")
		Input.action_release("aim")
		gun.set_aim(0,5)
		gun.console.view.set_first_person(false);gun.console.view._process(.1)
		check(not gun.console.view.first_person,"exterior cannon view remains available")
		gun.console.view.set_first_person(true)
		gun.console.view.set_controls(true)
		check(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"optional panel releases cursor")
		gun.console.view.set_controls(false)
		var motion:Node=gun.operator_motion
		gun.trained=true;gun.loaded=true
		check(gun.fire() and not gun.fire(),"one firing request; duplicate pending request blocked")
		check(gun.shots_fired==0 and gun.loaded,"ignition motion precedes discharge without spending loaded shot")
		for i in 4:await physics_frame
		capture("arjun_ignition")
		await capture_fpv(gun,"fpv_ignition")
		for i in 10:await physics_frame
		check(gun.shots_fired==1 and not gun.loaded and motion.discharged,"Arjun discharge synchronized with human strike")
		capture("arjun_discharge")
		await capture_fpv(gun,"fpv_discharge")
		check(view.shot_kick>0 and view.camera.global_position.distance_to(gun.to_global(view.MOUNT))>.001,"firing produces a short gunner-camera recoil kick")
		for i in 20:await physics_frame
		capture("arjun_withdrawal")
		view._process(0)
		check(view.shot_kick==0 and view.camera.global_position.distance_to(gun.to_global(view.MOUNT))<.0001,"camera recoil returns to fixed mount")
		check(motion.max_grip_error<.025,"Arjun palm reaches actual ignition staff: "+str(motion.max_grip_error)+" "+str(motion.worst_grip))
		gun.cooldown=0;gun.loaded=true;check(gun.fire(),"second ignition can begin after cooldown")
		var retiring_console:CanvasLayer=gun.console
		gun.stop_operating()
		retiring_console._process(0)
		check(retiring_console.is_queued_for_deletion(),"retiring console tolerates released operator")
		for i in 20:await physics_frame
		check(gun.shots_fired==1 and gun.loaded,"leaving during ignition aborts shot and preserves load")
	var layers_restored:=true
	for mesh_node in original_layers:layers_restored=layers_restored and mesh_node.layers==original_layers[mesh_node]
	check(layers_restored,"all operator render layers restored on leaving gunner view")
	check(camera.current,"previous camera restored on leaving cannon")
	check(player.is_physics_processing() and visual.is_processing() and visual.motion_tree.active and visual.equipment.stowed==original_stowed,"Arjun control/animation/equipment restored")
	player.set_first_person(true);player.get_node("CameraPivot/SpringArm3D/Camera3D").make_current()
	player.global_position=gun.interaction_position(player)+Vector3(0,0,1.2)
	gun.interact(player)
	check(gun.operator==player and player.visual_root.visible and not player.first_person_view.visible,"cannon FPV uses complete world body instead of duplicate weapon arms")
	gun.stop_operating()
	await physics_frame
	check(player.first_person and not player.visual_root.visible and player.first_person_view.visible and player.get_node("CameraPivot/SpringArm3D/Camera3D").current,"original on-foot FPV and visibility restored")
	player.set_first_person(false)
	for menu_action in ["pause","toggle_inventory"]:
		player.global_position=gun.interaction_position(player)+Vector3(0,0,1.2)
		gun.interact(player)
		var menu_event:=InputEventAction.new();menu_event.action=menu_action;menu_event.pressed=true;Input.parse_input_event(menu_event)
		for i in 2:await process_frame
		var inventory_open: bool = player.inventory_ui.is_open()
		if menu_action == "pause":
			check(gun.operator == null and not inventory_open, "pause safely exits gunner view")
		else:
			check(gun.operator == null and inventory_open, "inventory opens after safely exiting gunner view")
			player.inventory_ui.close_inventory()
		menu_event.pressed=false;Input.parse_input_event(menu_event)
		for i in 2:await process_frame
	player.set_physics_process(false);player.global_position=Vector3(-40,.9,0);player.set_meta("guard_wanted",true)
	var patrol_script_path := "res://world/suryagarh/police/patrol_officer.gd"
	var patrol_script: Script
	if ResourceLoader.exists(patrol_script_path, "Script"):
		patrol_script = load(patrol_script_path) as Script
	if patrol_script == null or not patrol_script.can_instantiate():
		check(false, "Rampart patrol fixture requires an instantiable script at " + patrol_script_path)
		await root.get_node("SaveManager").quit_game(1)
		return
	var guard: Node3D = patrol_script.new()
	guard.name = "RampartGuard0"
	guard.route = [Vector3(3,0,1.2), Vector3(3,0,2)]
	guard.position = guard.route[0]
	guard.set_meta("rampart_guard", true)
	guard.add_child(load("res://characters/npcs/thana/patrol_uniform/burkundaz_motion.glb").instantiate());world.add_child(guard);guard.add_to_group("rampart_guards")
	for i in 5:await physics_frame
	gun.cooldown=0;gun.loaded=false;gun.trained=false;gun.reserve=2
	check(gun.begin_operator(guard,true),"uniformed rampart guard claims same cannon")
	var police_arrived:bool=await wait_station(gun)
	check(police_arrived,"police walks around carriage to side station")
	if police_arrived:
		capture("police_ready")
		var blocker:=StaticBody3D.new();world.add_child(blocker)
		var block_shape:=CollisionShape3D.new();var block_box:=BoxShape3D.new();block_box.size=Vector3(.8,1.5,.4);block_shape.shape=block_box;blocker.add_child(block_shape);blocker.global_position=gun.to_global(Vector3(0,.9,2.4))
		for i in 2:await physics_frame
		check(gun.start_reload(),"physical reload begins carriage run-in")
		for i in 120:await physics_frame
		check(gun.carriage_blocked and gun.reload_phase==&"running_in" and gun.reserve==2 and not gun.loaded,"solid obstruction stops carriage without consuming ammunition")
		var locked_yaw:float=gun.traverse;gun.set_aim(20,20)
		check(gun.traverse==locked_yaw and not gun.fire(),"aim and fire locked during carriage movement")
		blocker.queue_free();gun.stop_operating()
		for i in 900:
			await physics_frame
			if gun.reload_phase==&"idle" and not guard.has_meta("cannon_motion"):break
		check(gun.reload_phase==&"idle" and gun.loading_offset==0 and gun.reserve==2 and not gun.loaded,"interrupted physical loading returns carriage without spending round")
		check(gun.begin_operator(guard,true),"police can reclaim returned carriage")
		check(await wait_station(gun),"police reaches station after interrupted load")
		var motion:Node=gun.operator_motion
		check(gun.start_reload(),"police reload uses shared finite reserve")
		for i in 60:await physics_frame
		capture("police_hauling_in")
		for i in 140:await physics_frame
		check(gun.reload_phase==&"loading" and is_equal_approx(gun.loading_offset,gun.LOADING_PULLBACK) and gun.reserve==2,"carriage is inside supported loading bay before work timer")
		var collisions_follow:=true
		for carriage_shape in gun.collision_rest:collisions_follow=collisions_follow and carriage_shape.position.is_equal_approx(gun.collision_rest[carriage_shape]+Vector3(0,0,gun.loading_offset))
		check(collisions_follow,"actual carriage collision follows visible run-in")
		capture("police_carriage_loading")
		for i in 1200:
			await physics_frame
			if gun.loaded and gun.operator_ready():break
		check(gun.reload_phase==&"idle" and gun.loading_offset==0,"loaded carriage returns to firing position")
		check(motion.haul_grip_error<.025,"hauling palms reach their attached rope/handspike: "+str(motion.haul_grip_error))
		check(gun.loaded and gun.reserve==1 and not gun.trained,"police consumes one reserve round without training Arjun")
		var solution:Dictionary=gun.get_node("CannonPoliceDuty").target_solution()
		check(not solution.is_empty(),"wanted visible target has ballistic solution")
		if not solution.is_empty():gun.set_aim(solution.yaw,solution.pitch)
		check(gun.fire(),"police starts visible ignition")
		for i in 4:await physics_frame
		capture("police_ignition")
		for i in 10:await physics_frame
		check(gun.shots_fired==2 and motion.discharged,"police discharge synchronized with same human motion")
		capture("police_discharge")
		for i in 20:await physics_frame
		capture("police_withdrawal")
		check(motion.max_grip_error<.025,"police palm reaches actual ignition staff: "+str(motion.max_grip_error)+" "+str(motion.worst_grip))
	gun.stop_operating()
	for i in 800:
		await physics_frame
		if not guard.has_meta("cannon_motion"):break
	check(not guard.has_meta("cannon_motion") and guard.is_processing() and guard.watch_staff.visible,"police returns along clear exit and resumes patrol/staff")
	var duty:Node=gun.get_node("CannonPoliceDuty")
	player.remove_meta("guard_wanted")
	check(duty.target_solution().is_empty(),"peaceful player is not an artillery target")
	player.set_meta("guard_wanted",true);player.health=100;player.position=Vector3(40,.9,0)
	check(duty.target_solution().is_empty(),"target behind cannon excluded")
	player.position=Vector3(-40,.9,0);player.health=100
	var wall:=StaticBody3D.new();world.add_child(wall)
	var obstruction:=CollisionShape3D.new();var obstruction_box:=BoxShape3D.new();obstruction_box.size=Vector3(2,6,8);obstruction.shape=obstruction_box;wall.add_child(obstruction);wall.position=Vector3(-20,3,0)
	for i in 2:await physics_frame
	check(duty.target_solution().is_empty(),"opaque wall blocks police artillery authorization")
	wall.queue_free()
	for i in 2:await physics_frame
	gun.loaded=false;gun.reserve=0;duty.enabled=true
	for i in 30:await physics_frame
	check(gun.operator==null,"empty police store prevents autonomous cannon claim")
	gun.reserve=1
	for i in 1600:
		await physics_frame
		if gun.shots_fired>=3:break
	check(gun.shots_fired==3 and gun.reserve==0 and not gun.trained,"autonomous assigned guard approaches, loads and fires using finite stores")
	player.remove_meta("guard_wanted")
	for i in 800:
		await physics_frame
		if not guard.has_meta("cannon_motion"):break
	check(gun.operator==null and guard.is_processing(),"incident end releases cannon and resumes assigned patrol")
	gun.restore({"trained":false,"loaded":true,"reserve":1})
	check(not gun.trained and gun.loaded,"physical police-loaded round survives restore without training unlock")
	for child in world.get_children():
		if child.get_script()==preload("res://world/suryagarh/cannon/cannon_ball.gd"):child.queue_free()
	for i in 190:await physics_frame
	world.queue_free()
	for i in 3:await process_frame
	# Allow the audio mixer to acknowledge retired playback after fast fixed-fps fixtures.
	OS.delay_msec(60)
	print("CANNON HUMAN RESULT ",JSON.stringify({"checks":checks,"failures":failures,"pass":failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
