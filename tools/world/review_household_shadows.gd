extends "res://tools/world/review_pottery_house.gd"
func _run() -> void:
	world = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	for i in 15: await physics_frame
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	_freeze_gameplay()
	world.get_node("Player").hide()
	for layer in world.find_children("*","CanvasLayer",true,false): layer.hide()
	var home: Node3D = world.get_node("Settlement/BhairavpurHouse30")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.make_current()
	camera.global_position = home.to_global(Vector3(2.0,1.3,6.1))
	camera.look_at(home.to_global(Vector3(3.5,.35,4.45)))
	var sun: DirectionalLight3D = world.get_node("Sun")
	var env: Environment = world.get_node("WorldEnvironment").environment
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	var samples: Dictionary = {}
	for state in ["before","after"]:
		env.ssao_enabled = state == "after"
		sun.shadow_normal_bias = 1.2 if state == "before" else .8
		sun.shadow_bias = .1 if state == "before" else .08
		for i in 20: await process_frame
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		for i in 40:
			await process_frame
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport)+RenderingServer.get_frame_setup_time_cpu())
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu.sort(); gpu.sort()
		samples[state] = {"cpu_median_ms":cpu[20],"gpu_median_ms":gpu[20] if gpu[20]>0 else null,"gpu_p90_ms":gpu[36] if gpu[36]>0 else null,"samples":40}
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://docs/world/captures/household_shadows_"+state+".png")
	# Same vessel temporarily placed outside shade to inspect its sun shadow.
	var pot: Node3D = home.get_node("PotteryKit/WorkingWaterJar")
	pot.position = Vector3(0,0,11)
	camera.global_position = home.to_global(Vector3(1.8,1.4,12.5))
	camera.look_at(home.to_global(Vector3(0,.2,11)))
	for i in 8: await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("res://docs/world/captures/household_shadows_sunlit.png")
	FileAccess.open("res://docs/world/household_shadows_metal.json",FileAccess.WRITE).store_string(JSON.stringify({"static_world_1280x720":samples,"shadow_atlas":2048,"shadow_distance":130,"render_method":RenderingServer.get_current_rendering_method()},"\t")+"\n")
	print("SHADOW REVIEW ",samples)
	quit()
