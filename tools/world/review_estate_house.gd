extends "res://tools/world/validate_village_detail.gd"
## Actual-world estate routes and fresh Metal pixels; period forms remain candidates.
func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	world = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	if "--captures-only" in OS.get_cmdline_user_args() or "--baseline" in OS.get_cmdline_user_args():
		_freeze_gameplay()
	player = world.get_node("Player")
	player.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for action in ["move_forward","move_backward","move_left","move_right","sprint","jump"]: Input.action_release(action)
	for i in 12: await physics_frame
	world.get_node("GameTimeSystem").clock_paused = true
	homes = get_nodes_in_group("bhairavpur_home")
	var home: Node3D = world.get_node("Settlement/BhairavpurLandownerEstate")
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	if not "--captures-only" in OS.get_cmdline_user_args():
		_check(home.get_meta("livelihood","") == "landholding estate","authored estate livelihood")
		_check(homes.size() == 33,"33 homes retained")
		for route in [
			["gate entry",[Vector3(0,0,-20),Vector3(0,0,0)]],
			["rent office",[Vector3(0,0,-8.8),Vector3(-8,0,-8.8),Vector3(-12,0,-8.8)]],
			["front grain store",[Vector3(0,0,-7),Vector3(8,0,-7),Vector3(10.2,0,-7)]],
			["private quarters",[Vector3(0,0,4),Vector3(8,0,4),Vector3(10.7,0,4),Vector3(10.7,0,6)]],
			["rear grain store",[Vector3(0,0,11),Vector3(8,0,11),Vector3(10.2,0,11)]],
			["work staging",[Vector3(0,0,-17),Vector3(-6,0,-17)]],
		]:
			var points: Array = []
			for p: Vector3 in route[1]:
				var pos := home.to_global(p)
				points.append(Vector2(pos.x,pos.z))
			await _walk_route(route[0],points)
		await _walk_route("gate to fields",[Vector2(-317,327),Vector2(-297,327),Vector2(-297,334)])
		_check(get_nodes_in_group("bhairavpur_workshop").size() == 3,"three craft households retained")
		var field_triangles := 0
		for i in 6:
			var field: Node3D = world.get_node("Settlement/EstateField%d"%i)
			var visual: MeshInstance3D = field.get_node("VillageMergedGeometry")
			var expected := 2 if field.get_meta("field_state","") == "residual stubble" else 1
			_check(field.get_meta("household_id","") == "BhairavpurLandownerEstate" and visual.mesh.get_surface_count()==expected,"EstateField%d livelihood and shared soil material"%i)
			field_triangles += visual.mesh.get_faces().size()/3
		print("ESTATE FIELD GEOMETRY eight surfaces triangles=",field_triangles)
		var geometry: MeshInstance3D = home.get_node("VillageMergedGeometry")
		print("ESTATE GEOMETRY surfaces=",geometry.mesh.get_surface_count()," triangles=",geometry.mesh.get_faces().size()/3)
	if DisplayServer.get_name() != "headless" and not "--routes-only" in OS.get_cmdline_user_args():
		# Static architecture review: pause game/NPC processing, keep rendering live.
		_freeze_gameplay()
		player.set_physics_process(false)
		player.hide()
		for layer in world.find_children("*","CanvasLayer",true,false): layer.hide()
		var camera := Camera3D.new()
		world.add_child(camera)
		camera.fov = 60
		camera.make_current()
		for view in [
			["exterior",Vector3(18,9,-23),Vector3(0,1,0)],
			["quarters",Vector3(10.1,1.8,4.1),Vector3(13,.9,6)],
			["stores",Vector3(10.0,2.5,13.4),Vector3(12,1.0,10.8)],
			["work",Vector3(-2,2,-16),Vector3(-6,.3,-19)],
			["fields",Vector3(21,2.4,-7),Vector3(33,.1,0)],
			["fodder",Vector3(13.4,1.6,-10),Vector3(15,.68,-11.8)],
		]:
			if "--stores-only" in OS.get_cmdline_user_args() and view[0] != "stores": continue
			camera.fov = 85 if view[0] == "fields" else 60
			camera.global_position = home.to_global(view[1])
			camera.look_at(home.to_global(view[2]))
			for i in 4: await process_frame
			RenderingServer.force_draw()
			var path: String = "res://docs/world/captures/estate_house_"+("baseline_" if baseline else "")+view[0]+".png"
			_check(root.get_texture().get_image().save_png(path) == OK,"capture "+path)
	var report := {"status":"PASS" if failures.is_empty() else "FAIL","baseline":baseline,"capture_only":"--captures-only" in OS.get_cmdline_user_args(),"display_server":DisplayServer.get_name(),"renderer":RenderingServer.get_current_rendering_method(),"routes":routes,"failures":failures,"art_approval":"open","region_month":"Awadh / late June 1857 provisional"}
	var path := "res://docs/world/estate_house_"+("baseline" if baseline else ("captures" if "--captures-only" in OS.get_cmdline_user_args() else ("headless" if DisplayServer.get_name()=="headless" else "metal")))+".json"
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(report,"\t")+"\n")
	print("ESTATE HOUSE ",report.status)
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _walk_route(label: String, points: Array) -> void:
	# Use normal Player inputs, braking before each corner. The shared validator
	# keeps driving across corners with residual speed, overshooting narrow bays.
	var start: Vector2 = points[0]
	player.global_position = Vector3(start.x,_ground(start)+.95,start.y)
	player.velocity = Vector3.ZERO
	for i in 15: await physics_frame
	var beginning := player.global_position
	var finished := 0
	var worst_fall := 0.0
	var deviation := 0.0
	var worst_endpoint := 0.0
	for segment in range(points.size()-1):
		var a: Vector2 = points[segment]
		var target: Vector2 = points[segment+1]
		var budget := ceili(a.distance_to(target)/player.walk_speed*60.0)+180
		var reached := false
		for frame in budget:
			var position := Vector2(player.global_position.x,player.global_position.z)
			var delta := target-position
			var speed := Vector2(player.velocity.x,player.velocity.z).length()
			if delta.length()<.20 and speed<.15:
				reached = true
				worst_endpoint = maxf(worst_endpoint,delta.length())
				break
			if delta.length() <= speed*speed/(2.0*player.deceleration)+.10:
				Input.action_release("move_forward")
			else:
				player.get_node("CameraPivot").global_rotation.y = atan2(-delta.x,-delta.y)
				Input.action_press("move_forward")
			await physics_frame
			worst_fall = minf(worst_fall,player.velocity.y)
			deviation = maxf(deviation,layout.segment_distance(Vector2(player.global_position.x,player.global_position.z),a,target))
		Input.action_release("move_forward")
		if not reached:
			print("ROUTE BLOCK ",label," velocity ",player.velocity," distance ",Vector2(player.global_position.x,player.global_position.z).distance_to(target))
			for contact in player.get_slide_collision_count(): print("ROUTE CONTACT ",player.get_slide_collision(contact).get_collider().get_path())
			failures.append(label+" blocked segment "+str(segment)+" at "+str(player.global_position))
			break
		finished += 1
	var ok := finished == points.size()-1 and deviation<.45 and worst_fall> -3.0
	_check(ok,label+" actual Player traversal with corner braking")
	routes.append({"route":label,"pass":ok,"start":str(beginning),"finish":str(player.global_position),"segments_reached":finished,"segments_expected":points.size()-1,"max_lane_deviation_m":deviation,"max_endpoint_error_m":worst_endpoint,"worst_vertical_speed_mps":worst_fall,"jump_used":false,"teleport_between_waypoints":false})

func _freeze_gameplay() -> void:
	# Stop scripts/animations without disabling physics objects or terrain.
	for node: Node in [world]+world.find_children("*","",true,false):
		node.set_process(false)
		node.set_physics_process(false)
		if node is AnimationTree: node.active = false
		elif node is AnimationPlayer: node.pause()
