extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var output_dir := OS.get_environment("TLM_MANGAL_REVIEW_DIR")
	if output_dir.is_empty() or not output_dir.is_absolute_path():
		printerr("Set TLM_MANGAL_REVIEW_DIR to an OS temporary directory")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output_dir)
	if DisplayServer.get_name() == "headless":
		printerr("MANGAL IDLE CAPTURE requires rendered display")
		quit(1)
		return
	root.size = Vector2i(900, 900)
	root.content_scale_size = Vector2i(900, 900)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(900, 900)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(.19, .20, .22)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = .55
	stage.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -30, 0)
	key.light_energy = 1.6
	stage.add_child(key)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8, 8)
	ground.mesh = plane
	stage.add_child(ground)
	var figure := load("res://characters/npcs/mangal/mangal_actor.tscn").instantiate() as Node3D
	stage.add_child(figure)
	figure.set_process(false)
	if figure.setup_error != "":
		printerr(figure.setup_error); quit(1); return
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.fov = 37.0
	camera.position = Vector3(2.5, 1.6, 3.5)
	camera.look_at(Vector3(0, .9, 0))
	camera.make_current()
	if "--record" in OS.get_cmdline_user_args():
		var folder := output_dir
		DirAccess.make_dir_recursive_absolute(folder)
		var skeleton := figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var probes := [skeleton.find_bone("foot_l"), skeleton.find_bone("foot_r")]
		var last_feet: Array[Vector3] = []
		var max_step := 0.0
		var max_story_step := 0.0
		var modes := ["Idle", "Walk", "Listen", "Speak", "Resume", "Stop"]
		for frame in 360:
			var mode: String = modes[frame / 60]
			if frame % 60 == 0:
				figure.set_move_speed(figure.walk_speed if mode in ["Walk", "Resume"] else 0.0)
				figure.set_story_state(mode if mode in ["Listen", "Speak"] else "Locomotion")
			figure.step_motion(1.0/30.0)
			var feet: Array[Vector3] = []
			for probe in probes: feet.append(skeleton.get_bone_global_pose(probe).origin)
			if not last_feet.is_empty():
				for i in 2:
					max_step = maxf(max_step,feet[i].distance_to(last_feet[i]))
					if mode in ["Listen","Speak"] and frame % 60 > 15:
						max_story_step=maxf(max_story_step,feet[i].distance_to(last_feet[i]))
			last_feet=feet
			await process_frame
			await RenderingServer.frame_post_draw
			if viewport.get_texture().get_image().save_png(folder+"/%04d.png"%frame) != OK: quit(1); return
		var report := {"frames":360,"fps":30,"duration_seconds":12,"renderer":RenderingServer.get_current_rendering_method(),"modes":modes,"max_foot_bone_step_m":max_step,"settled_story_foot_bone_step_m":max_story_step,"scope":"in-place bone continuity only; no sole/terrain/travel contact certification"}
		print("MANGAL_TREE_RECORD ",JSON.stringify(report))
		quit(0); return
	for mode in ["Idle", "Walk", "Listen", "Speak", "Resume"]:
		figure.set_move_speed(figure.walk_speed if mode in ["Walk", "Resume"] else 0.0)
		figure.set_story_state(mode if mode in ["Listen", "Speak"] else "Locomotion")
		for frame in 30: figure.step_motion(1.0/30.0)
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		var path := output_dir.path_join("mangal_tree_%s.png" % mode.to_lower())
		var error := viewport.get_texture().get_image().save_png(path)
		print("MANGAL_CAPTURE ",path," ",error)
		if error != OK: quit(1); return
	quit(0)
