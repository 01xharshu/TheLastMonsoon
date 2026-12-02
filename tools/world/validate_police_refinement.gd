extends SceneTree
var errors: Array[String] = []
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var world: Node3D = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var police: Node3D = world.get_node("Settlement/DistrictPolice")
	world.get_node("Player").set_physics_process(false)
	for i in 3: await physics_frame
	var rays := 0
	for level in 2:
		for side in [-1,1]:
			for z in [-16.0,-8.0,0.0,8.0,16.0]:
				var from := police.to_global(Vector3(side*21,level*5.4+4.0,z))
				var to := police.to_global(Vector3(side*17,level*5.4+4.0,z))
				if not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to)).is_empty():
					errors.append("External high vent is a solid wall: "+str(Vector3(side,level,z)))
				rays += 1
		for z in [-7.0,0.0,4.0]:
			var from := police.to_global(Vector3(-4,level*5.4+3.8,z))
			var to := police.to_global(Vector3(-8,level*5.4+3.8,z))
			if not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to)).is_empty():
				errors.append("Office high vent blocked: "+str(Vector2(level,z)))
			rays += 1
	var lights := police.find_children("LocalOilLight","OmniLight3D",true,false)
	if lights.size()!=13: errors.append("Expected thirteen hanging fixtures across rooms and upper passage")
	for light in lights:
		if light.shadow_enabled or not light.distance_fade_enabled or light.omni_range>7.5:
			errors.append("Local lamp exceeds shadow/range budget")
	for light in police.find_children("*","OmniLight3D",true,false):
		if not light.get_meta("station_ambient_fill", false) and light.name != "LocalOilLight":
			errors.append("Office has a non-hanging light: "+str(light.get_path()))
	var chair_count := get_nodes_in_group("station_furnishing_chairs").size()
	if chair_count < 5: errors.append("Office/reception chairs absent: " + str(chair_count))
	var doors := get_nodes_in_group("station_office_doors")
	if doors.size()!=12: errors.append("Expected twelve paired office doors")
	for door in doors:
		if not door.opened or door.leaf_pivots.size()!=2: errors.append("Office door not open with paired leaves: "+str(door.name))
	if not doors.is_empty():
		var sample = doors[0]
		sample.restore_state(false)
		if sample.opened or not is_zero_approx(sample.swing): errors.append("Office door did not close")
		await physics_frame
		var close_from: Vector3 = sample.to_global(Vector3(.25,.52,-.8))
		var close_to: Vector3 = sample.to_global(Vector3(.25,.52,.8))
		var closed_hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(close_from,close_to))
		if closed_hit.is_empty() or closed_hit.collider != sample: errors.append("Closed office door has no physical leaf")
		sample.restore_state(true)
		if not sample.opened or not is_equal_approx(sample.swing,1.0): errors.append("Office door did not reopen")
	await physics_frame
	for level in 2:
		for z in [-7.0,4.0]:
			var a := police.to_global(Vector3(-4.8,level*5.4+1.0,z))
			var c := police.to_global(Vector3(-7.2,level*5.4+1.0,z))
			if not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,c)).is_empty(): errors.append("Hall door obstructs entrance: "+str(Vector2(level,z)))
	for level in 2:
		var a := police.to_global(Vector3(16,level*5.4+1.0,-8.7))
		var c := police.to_global(Vector3(16,level*5.4+1.0,-11.3))
		var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,c))
		if not hit.is_empty(): errors.append("Records door obstructs entrance: "+str(level)+" collider "+str(hit.collider.get_path()))
	var daroga: Node3D = police.get_node("ThanaStaff/Daroga")
	var post := police.to_local(daroga.global_position)
	if post.x <= 1.65 or post.x >= 9.65 or post.z <= 4.7 or post.z >= 11.2:
		errors.append("Daroga is outside the new public report chamber")
	for level in 2:
		var expected := {"ReportChamber":true, "DutyChamber":false, "RegisterStore":false, "StaffConnectingDoor":false}
		for label in expected:
			var room_door = police.get_node_or_null(label + str(level))
			if room_door == null:
				errors.append("Missing chamber door: "+label)
				continue
			if room_door.opened != expected[label]:
				errors.append("Incorrect initial door state: "+label)
			var inside: Vector3 = room_door.to_global(Vector3(0,1.0,-.85))
			var outside: Vector3 = room_door.to_global(Vector3(0,1.0,.85))
			var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(inside,outside))
			if not expected[label] and (hit.is_empty() or hit.collider != room_door):
				errors.append("Closed chamber door did not block passage: "+label)
			if label == "DutyChamber" and (not room_door.station_latch_access(inside) or room_door.station_latch_access(outside)):
				errors.append("Duty latch is not restricted to the room side")
			if label == "RegisterStore" and (room_door.station_latch_access(inside) or room_door.station_latch_access(outside)):
				errors.append("Register bolt permits ordinary entry")
			if label == "StaffConnectingDoor":
				room_door.restore_state(true)
				await physics_frame
				var after := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(inside,outside))
				if not after.is_empty():
					errors.append("Open staff link remains obstructed")
	for segment in [[Vector3(0,1,16),Vector3(0,1,7.8)], [Vector3(0,1,8.3),Vector3(8.3,1,8.3)],
		[Vector3(-2,6.4,9),Vector3(-2,6.4,-9)], [Vector3(16,6.4,0),Vector3(18.05,6.4,0)]]:
		var route := PhysicsRayQueryParameters3D.create(police.to_global(segment[0]),police.to_global(segment[1]))
		if not world.get_world_3d().direct_space_state.intersect_ray(route).is_empty():
			errors.append("Chamber plan obstructs reserved route: "+str(segment))
	var visitor: CharacterBody3D = world.get_node("Player")
	var approach := PhysicsShapeQueryParameters3D.new()
	approach.shape = visitor.get_node("CollisionShape3D").shape
	approach.transform = Transform3D(Basis.IDENTITY, police.to_global(Vector3(0,.96,8.3)))
	approach.motion = police.global_basis * Vector3(8.3,0,0)
	approach.collision_mask = visitor.collision_mask
	approach.exclude = [visitor.get_rid()]
	var travel := world.get_world_3d().direct_space_state.cast_motion(approach)
	if travel[0] < .995:
		errors.append("Player capsule cannot reach the public report chamber")
	if OS.get_cmdline_user_args().has("--doors"):
		await _play_chamber_doors(police, visitor)
	if OS.get_cmdline_user_args().has("--walk-route"):
		# Scripted steering owns the native review camera for this route.
		var mouse_mode := Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await _walk_route(police, visitor)
		Input.mouse_mode = mouse_mode
	var output := OS.get_environment("TLM_STORY_TEST_DIR")
	if DisplayServer.get_name() != "headless" and DirAccess.dir_exists_absolute(output):
		if OS.get_cmdline_user_args().has("--night"):
			var clock: Node = world.get_node("GameTimeSystem")
			clock.total_game_minutes = 21.0 * 60.0
			clock._update_readable_time(true)
			clock.clock_paused = true
			print("THANA REVIEW HOUR ", clock.current_hour)
			for frame in 10: await process_frame
		var camera := Camera3D.new()
		world.add_child(camera)
		for view in [
			["reception",Vector3(0,1.65,14.7),Vector3(1.4,1.4,6.2)],
			["senior",Vector3(-7.4,1.65,-4.5),Vector3(-10.0,1.5,-8.0)],
			["report",Vector3(3.45,1.65,9.8),Vector3(7.8,1.15,6.6)],
			["duty",Vector3(3.9,1.62,3.7),Vector3(7.8,1.25,-1.0)],
			["upper-corridor",Vector3(-.35,7.1,6.5),Vector3(-.35,6.9,-7.0)]]:
			camera.look_at_from_position(police.to_global(view[1]),police.to_global(view[2]))
			camera.make_current()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output.path_join(view[0]+".png"))
	if police.find_children("SeniorWallMap","Node3D",true,false).size()!=1: errors.append("Senior chamber map absent")
	if police.find_children("DutyStorageChest","Node3D",true,false).size()!=1: errors.append("Duty room furnishing absent")
	var report := {"passed":errors.is_empty(),"open_vent_rays":rays,"local_lamps":lights.size(),"errors":errors,"scope":"actual open collision paths and fixture budget; airflow simulation and historical reconstruction unclaimed"}
	print("POLICE REFINEMENT ",JSON.stringify(report))
	root.get_node("SaveManager").quit_game(0 if errors.is_empty() else 1)

func _play_chamber_doors(police: Node3D, actor: CharacterBody3D) -> void:
	actor.set_physics_process(true)
	for level in 2:
		for trial in [
			["DutyChamber", .95, false],
			["RegisterStore", .95, false],
			["StaffConnectingDoor", .95, true],
			["DutyChamber", -.95, true],
		]:
			var door = police.get_node(trial[0] + str(level))
			door.restore_state(false)
			actor.global_position = door.to_global(Vector3(0,.08,trial[1]))
			actor.velocity = Vector3.ZERO
			var facing: Vector3 = door.global_position - actor.global_position
			actor.get_node("VisualRoot").global_rotation.y = atan2(facing.x, facing.z)
			for frame in 5:
				await physics_frame
			if actor._find_interactable() != door:
				errors.append("Arjun could not target %s from local z %s" % [door.name, trial[1]])
				continue
			actor.set_meta("door_latch_released", false)
			actor._try_primary_interaction()
			if bool(actor.get_meta("door_latch_active",false)) != trial[2]:
				errors.append("Unexpected latch access at %s from local z %s" % [door.name, trial[1]])
			if trial[2]:
				for frame in 330:
					await physics_frame
					if not actor.get_meta("door_latch_active",false) and not door.moving:
						break
				if not door.opened or not is_equal_approx(door.swing,1.0) or not actor.get_meta("door_latch_released",false):
					errors.append("%s did not open via Arjun latch: %s (swing %s)" % [door.name, actor.get_meta("door_latch_failure",""), door.swing])
			elif door.opened or door.moving:
				errors.append("Denied interaction opened %s" % door.name)

func _walk_route(police: Node3D, actor: CharacterBody3D) -> void:
	var up: float = police.floor_y
	var stair: float = police.stair_x
	var pivot := actor.get_node("CameraPivot") as Node3D
	var camera := pivot.get_node("SpringArm3D/Camera3D") as Camera3D
	var review_pitch := deg_to_rad(-10.0)
	actor.camera_pitch = review_pitch
	pivot.rotation.x = review_pitch
	var output := OS.get_environment("TLM_STORY_TEST_DIR")
	actor.global_position = police.to_global(Vector3(0,.95,15.7))
	actor.velocity = Vector3.ZERO
	actor.set_physics_process(true)
	for frame in 8:
		await physics_frame
	for goal in [
		Vector3(0,0,15.4), Vector3(stair,0,15.4), Vector3(stair,0,10),
		Vector3(stair,up,-10.3), Vector3(stair,up,-13.8),
		Vector3(-1,up,-13.8), Vector3(-1,up,8.3), Vector3(3.8,up,8.3),
	]:
		var reached := false
		Input.action_press("move_forward")
		for frame in 560:
			var direction: Vector3 = police.to_global(goal) - actor.global_position
			direction.y = 0.0
			if direction.length() < .23:
				reached = true
				break
			pivot.global_rotation.y = atan2(-direction.x,-direction.z)
			await physics_frame
		Input.action_release("move_forward")
		var at := police.to_local(actor.global_position)
		print("THANA WALK ",goal," reached ",reached," at ",at)
		if not reached or absf(at.y-goal.y-.9) > .35:
			var colliders: Array[String] = []
			for i in actor.get_slide_collision_count():
				var collider = actor.get_slide_collision(i).get_collider()
				if collider is Node:
					colliders.append(str(collider.get_path()))
			errors.append("Route blocked before %s at %s by %s" % [goal, at, colliders])
			return
		if DisplayServer.get_name() != "headless":
			var view_elevation := asin(clampf(-camera.global_basis.z.normalized().y, -1.0, 1.0))
			if not camera.current or absf(view_elevation - review_pitch) > deg_to_rad(1.0):
				errors.append("Unexpected player camera at %s: %s degrees" % [goal, rad_to_deg(view_elevation)])
		if DisplayServer.get_name() != "headless" and DirAccess.dir_exists_absolute(output):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output.path_join("walk-%s.png" % goal))
