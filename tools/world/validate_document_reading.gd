extends SceneTree
var failures: Array[String] = []
func _initialize() -> void:
	run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value: failures.append(message); push_error(message)
func capture(label: String) -> void:
	var output := OS.get_environment("TLM_DOCUMENT_REVIEW")
	if DisplayServer.get_name() == "headless" or output.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := output.path_join("document_"+label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"Capture "+label)
func run() -> void:
	var world: Node3D = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var watchdog := create_timer(240)
	var on_timeout := func(): push_error("Document validation timeout"); quit(2)
	watchdog.timeout.connect(on_timeout)
	var actor: CharacterBody3D = world.get_node("Player")
	for i in 12: await process_frame
	var scroll: Control = actor.get_node("UI/IdentityScroll")
	var motion: Node3D = actor.get_node("DocumentMotion")
	var board: Node3D = world.get_node("Settlement/MarketNoticeBoard")
	var notice: Node3D = board.get_node("MarketNews")
	check(get_nodes_in_group("public_notice_boards").size()==1,"One playable market notice board")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.make_current()
	actor.global_position = notice.global_position + Vector3(0,-.51,.50)
	actor.rotation.y = 0
	actor.get_node("VisualRoot").rotation.y = PI
	camera.global_position = actor.global_position + Vector3(1.2,1.4,1.9)
	camera.look_at(actor.global_position+Vector3(0,1.15,0))
	for i in 12: await physics_frame
	actor.set_physics_process(false)
	# The review camera owns this staged view; the inactive player camera must
	# not hide Arjun based on an obstruction outside the camera being rendered.
	actor.get_node("CameraPivot/SpringArm3D/Camera3D").set_process(false)
	actor.visual_root.show()
	check(absf(board.global_position.y - actor.global_position.y + .90)<.15,"Board and actor ground support")
	await capture("market_board")
	var stowed: bool = actor.get_node("VisualRoot/CharacterVisual").equipment.stowed
	var points: int = actor.get_node("FameComponent").points
	var key := InputEventKey.new()
	key.physical_keycode = KEY_O
	key.keycode = KEY_O
	key.pressed = true
	scroll._input(key)
	check(scroll.opening,"O-key opens record")
	for i in 18: await process_frame
	await capture("unroll")
	await create_timer(1.0).timeout
	check(scroll.grid.get_child_count()==6,"Six cards")
	check(scroll.content.visible,"Cards visible")
	check(motion.active and motion.sheet.visible,"Physical scroll visible")
	await capture("cards")
	var draws: int = scroll.redraw_count
	await create_timer(.4).timeout
	check(scroll.redraw_count==draws,"Settled parchment does not redraw every frame")
	scroll.set_open(false)
	await create_timer(1.0).timeout
	check(not motion.active and not actor.get_meta("document_busy",true),"Close releases document lock")
	check(actor.get_node("VisualRoot/CharacterVisual").equipment.stowed==stowed,"Weapon restored")
	notice.interact(actor)
	await create_timer(.4).timeout
	check(not notice.paper.visible,"Wall sheet detached")
	await capture("wall_lift")
	await create_timer(.9).timeout
	check(scroll.opening and notice.reading,"Notice reading")
	check(root.get_camera_3d()==motion.reading_camera and not scroll.content.visible,"Notice uses the held page camera")
	check(not motion.arm_proxies.is_empty() and not motion.body_layers.is_empty(),"Camera has dedicated hands and forearms")
	for mesh in motion.body_layers:
		check((motion.reading_camera.cull_mask & mesh.layers)==0,"Reading camera excludes world body")
	check(motion.ink.text.contains(notice.message.get_slice(" ",0)),"Notice text is printed on the held page")
	await capture("held_notice")
	scroll.hide()
	camera.global_position = actor.global_position + Vector3(1.8,1.1,.5)
	camera.look_at(motion.global_position)
	print("DOCUMENT CONTACT world=",motion.global_position," mesh=",motion.sheet.global_position," visible=",motion.sheet.is_visible_in_tree()," size=",motion.sheet.mesh.size)
	var rig: Skeleton3D = actor.get_node("VisualRoot/CharacterVisual").skeleton
	for side in ["l","r"]:
		var palm: Vector3 = rig.to_global(rig.get_bone_global_pose(rig.find_bone("hand_"+side)) * actor.get_node("VisualRoot/CharacterVisual").equipment.palm_offsets[side])
		var gap := palm.distance_to(motion.edge_targets[side])
		print("DOCUMENT PALM ",side," gap=",gap)
		check(gap<.02,"Reading palm contact "+side)
	camera.make_current()
	await capture("hand_contact")
	scroll.show()
	camera.global_position = actor.global_position + Vector3(1.2,1.4,1.9)
	camera.look_at(actor.global_position+Vector3(0,1.15,0))
	scroll.set_open(false)
	await create_timer(.45).timeout
	await capture("repost")
	await create_timer(.5).timeout
	check(not notice.reading and notice.paper.visible,"Sheet reposted")
	check(actor.get_node("FameComponent").points==points,"Reading gives no fame")
	# Repeated inputs during recovery cannot restart the action.
	scroll.set_open(true)
	scroll.set_open(false)
	scroll.set_open(true)
	check(not scroll.opening,"Recovery prevents overlapping documents")
	await create_timer(1.0).timeout
	# Early close must reverse from the current pose instead of jumping fully open.
	scroll.set_open(true)
	await create_timer(.10).timeout
	var before_close: Vector3 = motion.global_position
	var before_amount: float = motion.open_amount
	scroll.set_open(false)
	await process_frame
	check(motion.open_amount <= before_amount+.01,"Early close does not jump to a fully open pose")
	check(motion.global_position.distance_to(before_close)<.10,"Early close paper continuity")
	await create_timer(1.0).timeout
	# Both rollers retain their round cross section while the paper shortens.
	scroll.set_open(true)
	await create_timer(.35).timeout
	for roller in motion.rollers:
		check(roller.global_basis.get_scale().is_equal_approx(Vector3.ONE),"Rollers stay round")
	await capture("partial_unroll")
	scroll.set_open(false)
	await create_timer(1.0).timeout
	root.size = Vector2i(800,600)
	root.content_scale_size = Vector2i(800,600)
	for i in 3: await process_frame
	scroll.set_open(true)
	await create_timer(1.2).timeout
	check(scroll.grid.columns==1,"Narrow window uses one scrollable card column")
	await capture("narrow")
	scroll.set_open(false)
	await create_timer(1.0).timeout
	key.shift_pressed = true
	scroll._input(key)
	await create_timer(1.2).timeout
	check(scroll.opening and motion.held_page and not scroll.content.visible,"Shift+O opens a physical task sheet")
	check(root.get_camera_3d()==motion.reading_camera and motion.ink.text.begins_with("Things to do"),"Task sheet uses the reading camera and ink")
	await capture("held_task")
	var close_key := InputEventKey.new()
	close_key.keycode = KEY_ESCAPE
	close_key.pressed = true
	scroll._input(close_key)
	await create_timer(1.0).timeout
	check(root.get_camera_3d()==camera and not actor.get_meta("document_busy",true),"Close restores the camera and releases the lock")
	var jobs := world.get_node("ErrandSystem")
	jobs.open_panel("board")
	await create_timer(1.0).timeout
	check(scroll.opening and motion.held_page and not scroll.pages.is_empty(),"Work board uses the handheld reader")
	if scroll.opening and not scroll.pages.is_empty():
		var control := InputEventKey.new()
		control.pressed = true
		control.keycode = KEY_Z
		scroll._input(control)
		check(motion.zoomed,"Reader zoom")
		control.keycode = KEY_R
		scroll._input(control)
		check(scroll.transcript_panel.visible,"Reader transcript")
		control.keycode = KEY_R
		scroll._input(control)
		if scroll.pages[0].has("back"):
			control.keycode = KEY_F
			scroll._input(control)
			check(scroll.reverse and motion.ink.text.contains("Payment"),"Work sheet reverse shows wage")
		if scroll.pages.size()>1:
			control.keycode = KEY_RIGHT
			scroll._input(control)
			check(scroll.page_index==1 and not scroll.reverse,"Next selects the next work sheet")
			control.keycode = KEY_LEFT
			scroll._input(control)
			check(scroll.page_index==0,"Previous returns to the first work sheet")
		await capture("held_work")
		scroll.set_open(false)
	await create_timer(1.0).timeout
	check(motion.body_layers.is_empty(),"World character layers restored")
	print("DOCUMENT READING: ", "PASS" if failures.is_empty() else "FAIL", " | cards, unroll, remove/repost, recovery, weapon, redraw, narrow layout")
	watchdog.timeout.disconnect(on_timeout)
	world.queue_free()
	for i in 3: await process_frame
	quit(0 if failures.is_empty() else 1)
