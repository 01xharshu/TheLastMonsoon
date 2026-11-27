extends SceneTree
var errors: Array[String] = []
var routines: Array[Node] = []
var family: Node
var capture_mode := false
var camera: Camera3D

func _capture(label: String,at: Vector3,target: Vector3) -> void:
	if not capture_mode:return
	camera.global_position=at;camera.look_at(target)
	for frame in 4:await process_frame
	RenderingServer.force_draw(false)
	var folder:="res://docs/world/estate_family_2026-10-07"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var result:=root.get_texture().get_image().save_png(folder+"/"+label+".png")
	if result!=OK:errors.append("capture failed: "+label)

func _initialize() -> void:
	_run.call_deferred()

func _advance(hour: int,frames: int) -> void:
	for frame in frames:
		family._physics_process(.1)
		for routine in routines:
			if routine.role!="Coachman":routine.tick(.1,hour)
		await physics_frame
	print("ESTATE_PHASE ",hour," complete")

func _run() -> void:
	capture_mode="--capture" in OS.get_cmdline_user_args()
	if capture_mode:
		root.size=Vector2i(1280,720);root.content_scale_size=root.size
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var world:=load("res://world/suryagarh/suryagarh_world.tscn").instantiate() as Node3D
	root.add_child(world);current_scene=world
	for node in [world.get_node("Player")]+world.get_node("Player").find_children("*","",true,false):
		node.set_process(false);node.set_physics_process(false)
	for frame in 8:await physics_frame
	# Keep the surveyed world's colliders while bounding unrelated simulation.
	# This fixture measures estate routes, not other districts' schedules.
	var manager:=world.get_node("WealthyHouseholds")
	for node in world.find_children("*","",true,false):
		if manager.is_ancestor_of(node) or node==manager or node is Interactable:continue
		node.set_process(false);node.set_physics_process(false)
	world.get_node("GameTimeSystem").clock_paused=true
	if capture_mode:
		world.get_node("Player").hide()
		world.get_node("LandscapeUI").hide()
		for node in world.find_children("*","CanvasItem",true,false):node.hide()
		camera=Camera3D.new();camera.fov=50;world.add_child(camera);camera.make_current()
		var home_view:Node3D=world.get_node("WealthyHouseholds/LandownerHousehold/TenantFamilyHome")
		camera.global_position=home_view.to_global(Vector3(0,2.2,2.7))
		camera.look_at(home_view.to_global(Vector3(0,1,0)))
	family=world.get_node("WealthyHouseholds/IndianEstateFamilyLife")
	family.set_physics_process(false)
	for routine in get_nodes_in_group("estate_person_routines"):
		routine.set_physics_process(false);routines.append(routine)
	if routines.size()!=15:
		push_error("Estate fixture failed to create fifteen routines")
		quit(1);return
	for coach in get_nodes_in_group("household_coach"):
		var travel=coach.get_node("HouseholdTravel")
		travel.set_physics_process(false)
		if is_instance_valid(travel.home_door):travel.home_door.locked=false;travel.home_door.restore_state(true)
	var trees:Dictionary={}
	for routine in routines:
		var tree:AnimationTree=routine.actor.get("animation_tree")
		if tree==null or not tree.active:errors.append(str(routine.actor.name)+": missing active tree")
		else:trees[tree.get_instance_id()]=true
	if routines.size()!=15 or trees.size()!=15:errors.append("expected fifteen independent family/staff controllers/trees")
	await _advance(8,1600)
	await _capture("tenant_estate_work",Vector3(-276,10,360),Vector3(-282.5,8.1,355))
	for routine in routines:
		if routine.actor.name in ["Kamala","Bimala"]:
			var view_offset:=Vector3(1.8,1.7,-1) if routine.actor.name=="Bimala" else Vector3(2,1.8,2.8)
			await _capture(str(routine.actor.name).to_lower()+"_household_work",routine.actor.global_position+view_offset,routine.actor.global_position+Vector3(0,1,.2))
	# Exercise the normal player selector and actual E interaction, not just
	# the existence of a dialogue node behind a resident's collision capsule.
	var hari:Node3D=world.get_node("WealthyHouseholds/Hari")
	var player=world.get_node("Player")
	player.global_position=hari.to_global(Vector3(0,0,1.9))
	var toward:Vector3=hari.global_position-player.global_position
	player.visual_root.global_rotation.y=atan2(toward.x,toward.z)
	await physics_frame
	var testimony=hari.get_node("TenantTestimony")
	if player._find_interactable()!=testimony:errors.append("tenant testimony unavailable through normal player selection")
	var messages:Array[String]=[]
	player.inventory.message_requested.connect(func(message:String):messages.append(message))
	testimony.interact(player)
	if messages.is_empty() or not "without wages" in messages[-1]:errors.append("tenant coercion testimony did not reach player")
	player.global_position=Vector3(0,100,0)
	for routine in routines:
		if routine.role!="Coachman" and not routine.home_only and (not routine.at_work or routine.walking):errors.append(str(routine.actor.name)+": failed morning arrival / "+routine.last_obstacle)
	await _advance(12,50)
	for routine in routines:
		if routine.role!="Coachman" and not routine.home_only and (routine.activity!="midday_meal" or float(routine.actor.get_meta("rest_pelvis_error_m",1))>.001):errors.append(str(routine.actor.name)+": midday seat contact failed")
	await _advance(13,50)
	await _advance(17,1600)
	for routine in routines:
		if routine.role=="Coachman":continue
		if routine.at_work or routine.walking:errors.append(str(routine.actor.name)+": failed evening return / "+routine.last_obstacle)
	await _advance(19,50)
	var cottage:Node3D=world.get_node("WealthyHouseholds/LandownerHousehold/TenantFamilyHome")
	await _capture("tenant_family_evening",cottage.to_global(Vector3(0,2.2,2.7)),cottage.to_global(Vector3(0,1,0)))
	await _advance(21,50)
	await _capture("tenant_family_sleep",cottage.to_global(Vector3(0,2.4,1.8)),cottage.to_global(Vector3(0,.75,-1)))
	for routine in routines:
		if routine.home_only:
			await _capture(str(routine.actor.name).to_lower()+"_sleep",routine.actor.global_position+Vector3(0,2.6,1.7),routine.actor.global_position+Vector3(0,.35,-.45))
	for routine in routines:
		if routine.role=="Coachman":continue
		if routine.activity!="sleep" or float(routine.actor.get_meta("rest_pelvis_error_m",1))>.001:errors.append(str(routine.actor.name)+": bed pelvis contact failed")
		var snapshot:Dictionary=routine.export_state()
		var position:Vector3=routine.actor.global_position
		routine.actor.global_position+=Vector3(10,0,0);routine.activity="broken"
		routine.restore_state(snapshot)
		if routine.activity!="sleep" or routine.actor.global_position.distance_to(position)>.001:errors.append(str(routine.actor.name)+": save restore failed")
	await _advance(6,60)
	await _capture("tenant_family_breakfast",cottage.to_global(Vector3(0,1.9,-.2)),cottage.to_global(Vector3(0,1.0,1)))
	var travel=world.get_node("WealthyHouseholds/MerchantHouseholdCoach/HouseholdTravel")
	travel.last_departure_day=3
	var saved:Dictionary=travel.export_state()
	travel.last_departure_day=-1;travel.restore_state(saved)
	if travel.departure_due(3,9) or not travel.departure_due(4,9):errors.append("saved daily trip admission lost")
	var save_manager:=root.get_node_or_null("SaveManager")
	if save_manager!=null:
		var institution_states:Dictionary=save_manager._institution_states(world)
		if not institution_states.has(str(world.get_path_to(travel))):errors.append("coach missing from normal save collector")
		for routine in routines:
			if not institution_states.has(str(world.get_path_to(routine))):errors.append(str(routine.actor.name)+": routine missing from normal save collector")
	var lamps:=get_nodes_in_group("estate_home_lamps")
	var nightlife:=world.find_child("VillageNightLife",true,false)
	if lamps.size()!=6 or nightlife==null:errors.append("family/staff home lighting missing")
	else:
		nightlife._time_changed(3,19,0);nightlife._process(0)
		for lamp in lamps:
			if not lamp.is_lit or lamp.get_node_or_null("OilFlame")==null:errors.append("family home lamp dusk/flame failure")
		nightlife._time_changed(4,6,0)
		for lamp in lamps:
			if lamp.is_lit:errors.append("family home lamp did not extinguish at dawn")
	var rows:Array=[]
	for routine in routines:
		rows.append({"actor":str(routine.actor.name),"visited":routine.visited,"blocked_frames":routine.blocked_frames,"last_obstacle":routine.last_obstacle,"position":str(routine.actor.global_position),"path_point":routine.point})
		# Bounded waiting behind a moving neighbour is expected in a one-person
		# doorway. Arrival assertions above catch deadlocks independently.
		if routine.blocked_frames>250:errors.append(str(routine.actor.name)+": excessive route obstruction")
	var result:={"passed":errors.is_empty(),"errors":errors,"independent_trees":trees.size(),"routines":rows,"scope":"full-world physical routes, sampled rest pelvis, calendar save adapter; rendered garment/body/contact approval separate"}
	FileAccess.open("res://docs/world/estate_family_life_validation.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  ")+"\n")
	print("ESTATE_FAMILY_VALIDATION ",JSON.stringify(result));quit(0 if errors.is_empty() else 1)
