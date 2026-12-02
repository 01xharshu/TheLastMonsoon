extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var output_dir := OS.get_environment("TLM_MANGAL_REVIEW_DIR")
	if output_dir.is_empty() or not output_dir.is_absolute_path():
		printerr("Set TLM_MANGAL_REVIEW_DIR to an OS temporary directory")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output_dir)
	var viewport:=SubViewport.new();viewport.size=Vector2i(1280,800);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
	var scene=load("res://world/mangal_hideout/hideout.tscn").instantiate();viewport.add_child(scene)
	for frame in 8:await process_frame
	scene.director.begin_demo()
	for frame in 18:await process_frame
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png(output_dir.path_join("mangal_lesson_demo.png"))
	scene.director.begin_practice()
	for frame in 8:await process_frame
	RenderingServer.force_draw()
	viewport.get_texture().get_image().save_png(output_dir.path_join("mangal_lesson_practice.png"))
	print("MANGAL_LESSON capture demo and live practice")
	quit(0)
