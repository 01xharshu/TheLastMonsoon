extends "res://tools/world/validate_npc_activities_world.gd"
## Actual world observers, resident damage, police movement, vehicle hooks and disk records.
func run()->void:
	var saves:Node=root.get_node("SaveManager");saves.save_root=OS.get_environment("TLM_ACTIVITY_REVIEW")
	check(OS.get_user_data_dir()==OS.get_environment("TLM_EXPECT_USER_DATA"),"private crime userdata")
	var loaded:bool="--load" in OS.get_cmdline_user_args()
	var world:Node3D=await ready_world(saves,loaded)
	var player:CharacterBody3D=world.get_node("Player")
	var crime:Node3D=world.get_node("CombatEncounters")
	if loaded:
		check(crime.evidence.size()>=2,"resolved crime records survive fresh Continue")
		check(not crime.wanted,"resolved saved case does not invent new wanted stars")
		check(crime.unidentified_scenes.any(func(record:Dictionary)->bool:return record.get("anonymous",false) and record.get("inspected",false)),"completed civilian investigation survives fresh Continue")
		print("LIVE CRIME ",JSON.stringify({"passed":issues.is_empty(),"checks":checks,"issues":issues,"fresh_continue":true}))
		saves.quit_game(0 if issues.is_empty() else 1);return
	player.get_node("UI/HUDRoot/MorningTutorial").restore_step(11)
	player.set_physics_process(false)
	check(crime.is_in_group("police_crime_observers") and crime.is_physics_processing(),"live crime owner registered and ticking")
	check(not player.get_meta("story_cinematic",false),"opening releases crime simulation cinematic gate")
	var victim:Node3D
	for actor in get_nodes_in_group("combat_actors"):
		if actor is Node3D and actor.get_node_or_null("CivilianReaction")!=null and not actor.get_meta("mission_active",false) and not actor.get_meta("external_combat_motion",false) and not actor.get_meta("dead",false):victim=actor;break
	check(victim!=null,"actual damageable civilian is registered")
	var officer:Node3D
	for patrol in crime.patrols:
		if is_instance_valid(patrol.actor) and not is_instance_valid(patrol.get("mount")) and not patrol.actor.get_meta("mission_active",false) and patrol.actor.get_node_or_null("ClimbingFirearm")==null:officer=patrol.actor;break
	if officer==null:
		var deadline:=Time.get_ticks_msec()+20000
		while officer==null and Time.get_ticks_msec()<deadline:
			await process_frame
			for patrol in crime.patrols:
				if is_instance_valid(patrol.actor) and not is_instance_valid(patrol.get("mount")) and not patrol.actor.get_meta("mission_active",false) and patrol.actor.get_node_or_null("ClimbingFirearm")==null:officer=patrol.actor;break
	check(officer!=null,"actual on-foot police responder exists")
	if victim==null or officer==null:saves.quit_game(1);return
	crime.set_physics_process(false)
	var population:Node=world.get_node("CityRoutePopulation")
	var site:Vector3=population.clear_spawn(Vector2(-310,185))
	check(site.is_finite(),"crime test has actual supported road space")
	if not site.is_finite():saves.quit_game(1);return
	for child in victim.get_children():
		if child.get_script()!=null and child.get_script().resource_path.ends_with("street_journey.gd"):child.set_physics_process(false)
	victim.global_position=site;player.global_position=site+Vector3(0,.94,1.2)
	# Flush relocated bodies before surveying; the query must see the resident.
	for frame in 2:await physics_frame
	var police_site:=Vector3.INF
	for offset:Vector2 in [Vector2(0,-8),Vector2(0,8),Vector2(-8,0),Vector2(8,0),Vector2(-12,4),Vector2(12,4)]:
		var candidate:Vector3=population.clear_spawn(Vector2(site.x,site.z)+offset)
		if candidate.is_finite() and candidate.distance_to(player.global_position)>3.0 and candidate.distance_to(site)>1.0:
			police_site=candidate;break
	check(police_site.is_finite(),"police approach has actual supported road space")
	if not police_site.is_finite():saves.quit_game(1);return
	officer.global_position=police_site
	var toward:Vector3=player.global_position-officer.global_position
	officer.rotation.y=atan2(toward.x,toward.z)
	for frame in 3:await physics_frame
	check(victim.get_node("Vitality").receive_hit(1.,player,"punch"),"actual civilian accepts player hit")
	check(crime.wanted and not crime.evidence.is_empty(),"actual civilian hit reaches world crime record")
	crime.set_physics_process(true)
	var origin:Vector3=officer.global_position
	var response_deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<response_deadline:
		await physics_frame
		if officer.global_position.distance_to(origin)>.15:break
	if officer.global_position.distance_to(origin)<=.15:
		var shape:CollisionShape3D=officer.body_collider.get_node("BodyShape")
		var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape.shape;query.transform=shape.global_transform;query.collision_mask=1;query.exclude=[officer.body_collider.get_rid()]
		var collisions:Array=[]
		for hit in world.get_world_3d().direct_space_state.intersect_shape(query,8):collisions.append(str(hit.collider.get_path()))
		var records:Array=[]
		for patrol in crime.patrols:
			if patrol.actor==officer:
				var navigation:Node=patrol.get("navigation")
				records.append({"state":patrol.state,"seen":patrol.seen,"sense":patrol.sense,"navigation_pending":navigation.pending if navigation!=null else false,"path":navigation.path if navigation!=null else [],"target":navigation.target if navigation!=null else Vector3.ZERO})
		print("LIVE CRIME BLOCKED ",JSON.stringify({"position":officer.global_position,"player":player.global_position,"collisions":collisions,"capsule_height":shape.shape.height,"shape_y":shape.position.y,"patrol":records,"combat_action":officer.get_meta("combat_action","")}))
	print("LIVE CRIME RESPONSE ",JSON.stringify({"officer":officer.name,"engaged":officer.get_meta("police_engaged",false),"moved_m":officer.global_position.distance_to(origin),"wanted":crime.wanted,"cinematic":player.get_meta("story_cinematic",false),"officer_sight":crime.visible_to(officer)}))
	check(officer.get_meta("police_engaged",false) and officer.global_position.distance_to(origin)>.15,"live police responds and physically moves")
	var hud:Node=player.get_node("UI/HUDRoot")
	check(hud.wanted_level>=1,"existing HUD receives live wanted level")
	if DisplayServer.get_name()!="headless":
		var camera:=Camera3D.new();world.add_child(camera);camera.global_position=site+Vector3(6,3,8);camera.look_at(site+Vector3.UP);camera.make_current()
		await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TLM_ACTIVITY_REVIEW")+"/crime_alert.png")
	crime.set_physics_process(false);crime.complete_custody(player)
	player.global_position=officer.global_position+Vector3(0,.94,1.2)
	check(officer.get_node("Vitality").receive_hit(1.,player,"punch"),"actual police accepts player hit")
	check(crime.wanted and crime.evidence.size()>=2,"actual police hit records a second offence")
	crime.complete_custody(player)
	check(saves.save_game(world,1),"resolved case writes actual disk save: "+saves.last_error)
	check(saves.read_slot(1).get("crime",{}).get("evidence",[]).size()>=2,"disk save includes both crime records")
	# Exercise the exact shared taking hook used by actual horse/cart boarding;
	# full live boarding and passenger exemption also run in the perception suite.
	for kind in ["horse_theft","cart_theft"]:
		crime.complete_custody(player)
		var prior_records:int=crime.evidence.size()
		var candidates:Array=get_nodes_in_group("horses" if kind=="horse_theft" else "city_route_carts")
		var vehicle:Node3D
		for candidate in candidates:
			if not candidate.get_meta("police_mount",false) and not preload("res://systems/vehicle_permissions.gd").lawful(candidate,player):vehicle=candidate;break
		check(vehicle!=null,"actual owned vehicle available for "+kind)
		if vehicle==null:continue
		vehicle.set_physics_process(false)
		for child in vehicle.get_children():
			if child.get_script()!=null and child.get_script().resource_path.ends_with("city_cart_journey.gd"):child.set_physics_process(false)
		vehicle.global_position=site+Vector3(3,0,0)
		vehicle.set_meta("crime_taken",false)
		player.global_position=site+Vector3(0,.94,1.2);officer.global_position=police_site;officer.rotation.y=atan2(player.global_position.x-police_site.x,player.global_position.z-police_site.z)
		for frame in 2:await physics_frame
		preload("res://systems/vehicle_permissions.gd").take(vehicle,player,kind)
		print("LIVE CRIME VEHICLE ",JSON.stringify({"kind":kind,"distance_m":player.global_position.distance_to(vehicle.global_position),"witnesses":crime.incident_witnesses(player.global_position),"officer_sight":crime.visible_to(officer),"taken":vehicle.get_meta("crime_taken",false)}))
		check(crime.wanted and crime.evidence.size()==prior_records+1 and crime.evidence[-1].kind==kind,"actual vehicle taking hook alerts live world: "+kind)
	crime.complete_custody(player)
	var body_victim:Node3D
	for actor in get_nodes_in_group("combat_actors"):
		if actor!=victim and actor is Node3D and actor.get_meta("combat_faction","")=="indian" and actor.get_node_or_null("CivilianReaction")!=null and not actor.get_meta("mission_active",false) and not actor.get_meta("external_combat_motion",false) and not actor.get_meta("dead",false):body_victim=actor;break
	check(body_victim!=null,"fresh actual civilian available for anonymous scene")
	if body_victim!=null:
		var scene:Vector3=population.clear_spawn(Vector2(site.x,site.z-4))
		check(scene.is_finite(),"anonymous scene has real supported ground")
		if scene.is_finite():
			for child in body_victim.get_children():
				if child.get_script()!=null and child.get_script().resource_path.ends_with("street_journey.gd"):child.set_physics_process(false)
			body_victim.global_position=scene
			# Identification really fails by range; no witness is disabled.
			player.global_position=scene+Vector3(200,.94,0)
			crime.set_physics_process(true)
			for frame in 3:await physics_frame
			var record_count:int=crime.evidence.size()
			check(body_victim.get_node("Vitality").receive_hit(1000.,player,"weapon"),"actual civilian accepts fatal unobserved damage")
			check(body_victim.get_meta("dead",false) and crime.unidentified_scenes.size()==1,"actual civilian death creates investigation")
			check(not crime.wanted and crime.evidence.size()==record_count and crime.unidentified_scenes[0].anonymous,"anonymous civilian scene does not invent identity")
			# The scene watch advances in simulation time. Slow native frames can
			# hit a wall-clock limit before the constable finishes watching.
			var inspection_deadline := Time.get_ticks_msec() + 240000
			var elapsed := 0.0
			while not crime.unidentified_scenes.is_empty() and not crime.unidentified_scenes[0].inspected:
				if elapsed >= 90.0 or Time.get_ticks_msec() >= inspection_deadline:
					for investigation in crime.get_children():
						if investigation.get_script() == preload("res://combat/body_investigation.gd"):
							print("LIVE CRIME INSPECTION stalled phase=%s elapsed=%.2f watch=%.2f officer=%s" % [
								investigation.phase, elapsed, investigation.scene_watch_age, investigation.officer
							])
					break
				await process_frame
				elapsed += root.get_process_delta_time()
			check(not crime.unidentified_scenes.is_empty() and crime.unidentified_scenes[0].inspected,"real officer physically completes civilian body investigation")
	check(saves.save_game(world,1),"case history and completed investigation saved to disk: "+saves.last_error)
	print("LIVE CRIME ",JSON.stringify({"passed":issues.is_empty(),"checks":checks,"issues":issues,"evidence":crime.evidence.size()}))
	saves.quit_game(0 if issues.is_empty() else 1)
