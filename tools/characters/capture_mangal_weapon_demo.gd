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
	for mode in ["Ready","Raise","Aim","Fire","Cartridge","Reload"]:
		figure.set_weapon_demo("Reload" if mode=="Cartridge" else ("Aim" if mode=="Raise" else mode))
		for frame in (225 if mode=="Reload" else (72 if mode=="Cartridge" else (3 if mode=="Raise" else 12))): figure.step_motion(1.0/30.0)
		for frame in 4: await process_frame
		RenderingServer.force_draw()
		var path := output_dir.path_join("mangal_weapon_%s.png" % mode.to_lower())
		var error := viewport.get_texture().get_image().save_png(path)
		print("MANGAL_CAPTURE ",path," ",error)
		if error != OK: quit(1); return
	quit(0)
