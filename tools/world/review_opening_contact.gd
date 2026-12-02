extends SceneTree
## Real Arjun rig and opening props; isolate hand work from settlement startup.
class ContactDriver extends Node:
	var opening
	var sample_time := 0.0
	var running := false
	func _process(delta: float) -> void:
		if running: sample_time += delta
		opening.contact.update(opening,sample_time)
		opening.match_prop.get_node("Flame").visible = sample_time >= 2.5 and sample_time < 6.5
		opening.lamp.get_node("Flame").visible = sample_time >= 5.5

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var floor := StaticBody3D.new()
	stage.add_child(floor)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12,.2,12)
	shape.shape = box
	shape.position.y = .14
	floor.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = box.size
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = .14
	floor.add_child(floor_mesh)
	var clock := GameTimeSystem.new()
	clock.name = "GameTimeSystem"
	clock.clock_paused = true
	stage.add_child(clock)
	var actor: CharacterBody3D = load("res://player/player.tscn").instantiate()
	actor.set_meta("opening_active",true)
	actor.set_meta("mounted_vehicle",null)
	stage.add_child(actor)
	actor.set_physics_process(false)
	actor.get_node("UI").hide()
	for label in ["StairFootContact","CameraClearance","StealthStance"]:
		var node := actor.get_node_or_null(label)
		if node != null: node.set_process(false)
	for node in actor.find_children("*","Node",true,false):
		if node.is_physics_processing(): node.set_physics_process(false)
	var opening = load("res://story/opening_sequence.gd").new()
	stage.add_child(opening)
	opening.set_process(false)
	opening.set_process_input(false)
	opening.actor = actor
	opening.visual = actor.get_node("VisualRoot/CharacterVisual")
	preload("res://player/arjun_complete_fit.gd").new().apply(opening.visual)
	opening.home = Node3D.new()
	stage.add_child(opening.home)
	opening._place(Vector3(-2.6,1.14,1.27),PI)
	opening._build_lamp()
	var lamp_light := DirectionalLight3D.new()
	lamp_light.rotation_degrees = Vector3(-40,-30,0)
	stage.add_child(lamp_light)
	opening.camera = Camera3D.new()
	stage.add_child(opening.camera)
	opening.camera.make_current()
	opening.camera.global_position = Vector3(-1.45,1.65,1.0)
	opening.camera.look_at(Vector3(-2.58,1.35,.95))
	opening.camera.fov = 45
	if OS.get_environment("TLM_OPENING_FULL_FIT_REVIEW") == "1":
		opening.camera.global_position = Vector3(-.3,1.6,2.5)
		opening.camera.look_at(Vector3(-2.6,1.1,1.1))
		opening.camera.fov = 50
	var driver := ContactDriver.new()
	driver.opening = opening
	driver.process_priority = 100
	stage.add_child(driver)
	for frame in 20: await process_frame
	if OS.get_environment("TLM_OPENING_SLEEP_REVIEW") == "1":
		driver.set_process(false)
		await review_sleep(stage,opening)
		quit()
		return
	var realtime := OS.get_environment("TLM_OPENING_CONTACT_REALTIME") == "1"
	driver.running = realtime
	var samples: Array[Dictionary] = []
	var failed := false
	for t in [2.3,5.5,6.4,7.5,8.05,8.2,8.9]:
		if realtime:
			while driver.sample_time < t: await process_frame
		else:
			driver.sample_time = t
			for frame in 12: await process_frame
		assert(opening.lamp.position.is_equal_approx(Vector3(-2.6,.96,.70)),"Diya must stay on table")
		assert(opening.lamp.get_child_count() == 9,"Unexpected diya enclosure geometry")
		if t <= 8.05:
			failed = failed or opening.contact.palm_gap > .015 or opening.contact.carry_gap > .015
		failed = failed or opening.contact.foot_gap > .015
		if t == 5.5: failed = failed or opening.contact.wick_gap > .01
		samples.append({"time":driver.sample_time,"match_contact_m":opening.contact.palm_gap,"handle_contact_m":opening.contact.carry_gap,"pinch_surface_width_m":opening.contact.pinch_width,"sole_contact_m":opening.contact.foot_gap})
		print("OPENING CONTACT ",t," wick=",opening.contact.wick_gap," palm=",opening.contact.palm_gap," carry=",opening.contact.carry_gap," pinch_width=",opening.contact.pinch_width)
		if DisplayServer.get_name() != "headless" and OS.get_environment("TLM_OPENING_CONTACT_MOVIE") != "1" and not OS.get_environment("TLM_OPENING_REVIEW_DIR").is_empty():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TLM_OPENING_REVIEW_DIR").path_join("opening_contact_%02d.png" % int(t*10)))
	print("OPENING CONTACT: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func review_sleep(stage: Node3D, opening) -> void:
	var bed: Node3D = load("res://objects/charpai.tscn").instantiate()
	stage.add_child(bed)
	bed.position = Vector3(-2.35,.24,-1.4)
	opening.actor.global_position = bed.to_global(Vector3(0,.83,0))
	opening.actor.global_basis = bed.global_basis
	opening.actor.set_meta("rest_action","opening")
	opening.actor.set_meta("rest_progress",1.0)
	opening.expression.configure(opening.visual.model)
	for frame in 45: await process_frame
	var rig: Skeleton3D = opening.visual.skeleton
	var head := rig.to_global(rig.get_bone_global_pose(rig.find_bone("head")).origin)
	opening.camera.global_position = head+Vector3(.35,.65,.25)
	opening.camera.look_at(head+Vector3(0,.10,0))
	opening.camera.fov = 30
	for sample in [{"name":"open","t":0.0},{"name":"closed","t":28.0}]:
		opening.expression.update(sample.t)
		for frame in 12: await process_frame
		if DisplayServer.get_name() != "headless" and not OS.get_environment("TLM_OPENING_REVIEW_DIR").is_empty():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TLM_OPENING_REVIEW_DIR").path_join("opening_sleep_"+sample.name+".png"))
	opening.expression.restore()
	assert(opening.expression.entries.is_empty(),"Sleep expression restoration failed")
	print("OPENING SLEEP EXPRESSION: restored; appearance requires review")
