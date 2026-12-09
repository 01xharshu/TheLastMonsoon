extends SceneTree
## Exercises real player input, the authored ground sit, and native PNG capture.
var failures := 0
var review_dir := OS.get_environment("TLM_PHOTO_REVIEW")

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)

func run() -> void:
	var expected := OS.get_environment("TLM_EXPECT_USER_DATA")
	if expected.is_empty() or OS.get_user_data_dir() != expected:
		push_error("Photo mode test requires isolated user data")
		quit(2)
		return
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var clock := GameTimeSystem.new()
	clock.name = "GameTimeSystem"
	stage.add_child(clock)
	var ground := CSGBox3D.new()
	ground.size = Vector3(20,.4,20)
	ground.position.y = -.2
	ground.use_collision = true
	stage.add_child(ground)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-56,-28,0)
	stage.add_child(light)
	var actor: CharacterBody3D = load("res://player/player.tscn").instantiate()
	stage.add_child(actor)
	actor.position.y = .95
	var gameplay: Camera3D = actor.get_node("CameraPivot/SpringArm3D/Camera3D")
	var hud: CanvasLayer = actor.get_node("UI")
	var idle: Node = actor.get_node("LongIdle")
	var photo: Node = idle.get_node("PhotoMode")
	for frame in 24:
		await physics_frame
	check(idle.sit_after == 60.0 and idle.fade_after == 60.0, "one quiet minute starts sit and HUD fade")
	actor.set_meta("story_cinematic", true)
	key(KEY_F6)
	check(not photo.active, "story camera blocks photo entry")
	actor.remove_meta("story_cinematic")
	key(KEY_F6)
	check(photo.active and paused and photo.camera.current and not hud.visible, "F6 freezes gameplay and hides HUD")
	var start := actor.global_position
	var minutes := clock.total_game_minutes
	var fov: float = photo.camera.fov
	key(KEY_O)
	key(KEY_B)
	key(KEY_C)
	key(KEY_R)
	var zoom := InputEventMouseButton.new()
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	root.push_input(zoom)
	for frame in 8:
		await process_frame
	check(photo.orbit and photo.camera.fov < fov and photo.lens.dof_blur_far_enabled and photo.grade == 1, "orbit, lens, focus and grade controls work")
	check(absf(photo.camera.rotation.z) > .04, "roll control banks the camera")
	check(clock.total_game_minutes == minutes and actor.global_position == start, "world clock and actor remain frozen")
	await review("controls")
	key(KEY_H)
	check(not photo.overlay.visible, "controls can be hidden")
	if DisplayServer.get_name() != "headless":
		key(KEY_ENTER)
		for frame in 50:
			await process_frame
			if not photo.saving:
				break
		var photos := DirAccess.get_files_at("user://Photos")
		var image := Image.load_from_file("user://Photos".path_join(photos[0])) if photos.size() == 1 else null
		check(image != null and image.get_size() == Vector2i(root.get_texture().get_size()), "capture saves one native-resolution PNG")
	key(KEY_ESCAPE)
	check(not paused and gameplay.current and hud.visible, "Escape restores prior camera, HUD and simulation")
	idle.elapsed = 59.95
	for frame in 300:
		await process_frame
		if idle.seat >= 1.0:
			break
	check(idle.seat >= 1.0 and idle.idle_ui.opacity < .01, "ground sit completes and HUD fades")
	check(idle.cinematic_camera.camera.current, "seated idle uses dedicated cinematic camera")
	await review("idle")
	key(KEY_F6)
	check(photo.active and idle.seat == 1.0 and photo.camera.current, "F6 preserves the seated pose for the photo")
	key(KEY_F6)
	check(not photo.active and idle.cinematic_camera.camera.current, "photo exit restores idle framing")
	key(KEY_F10)
	check(idle.rising and gameplay.current and idle.idle_ui.opacity == 1.0, "activity restores gameplay camera and HUD immediately")
	for frame in 260:
		await process_frame
		if idle.seat <= 0.0:
			break
	check(idle.seat == 0.0 and actor.get_node("ActionPermissions").domain_free(&"move"), "standing restores normal movement")
	print("PHOTO MODE ", "PASS" if failures == 0 else "FAIL")
	root.get_node("SaveManager").quit_game(0 if failures == 0 else 1)


func review(label: String) -> void:
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(review_dir):
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(review_dir.path_join(label + ".png"))
