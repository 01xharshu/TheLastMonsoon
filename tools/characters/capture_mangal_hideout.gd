extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var output_dir := OS.get_environment("TLM_MANGAL_REVIEW_DIR")
	if output_dir.is_empty() or not output_dir.is_absolute_path():
		printerr("Set TLM_MANGAL_REVIEW_DIR to an OS temporary directory")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output_dir)
	root.size=Vector2i(1280,800)
	var scene=load("res://world/mangal_hideout/hideout.tscn").instantiate()
	scene.render_only=true;root.add_child(scene)
	var camera:=Camera3D.new();scene.add_child(camera);camera.position=Vector3(24,27,33);camera.look_at(Vector3(0,8,0));camera.make_current()
	for frame in 8:await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(output_dir.path_join("mangal_hideout_overview.png"))
	camera.position=Vector3(-.5,10.5,8);camera.look_at(Vector3(-6,9,-1))
	for frame in 4:await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(output_dir.path_join("mangal_hideout_cell.png"))
	print("MANGAL_HIDEOUT captured two rendered views")
	quit(0)
