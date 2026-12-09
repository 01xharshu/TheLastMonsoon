extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_environment("TLM_CART_OUTPUT") == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TLM_CART_OUTPUT")+"/"+name+".png")
func quiet_unrelated(node: Node, retained: Array[Node]) -> void:
	if node in retained: return
	node.set_process(false)
	node.set_physics_process(false)
	for child in node.get_children(): quiet_unrelated(child,retained)
func observe_gathering(passage, heard: Dictionary) -> void:
	var voice: AudioStreamPlayer3D = passage.gathering_voice
	var turn: int = passage.gathering_turn
	if voice == null or not voice.playing or heard.has(turn): return
	var line: Array = passage.GATHERING_LINES[turn - 1]
	var expected := ("%s\n%s" % line).sha256_text() + ".wav"
	check(voice.stream.resource_path.get_file() == expected,"Fireside turn plays its authored recording")
	check(voice.global_position.is_equal_approx(passage.people[turn - 1].actor.global_position + Vector3.UP * 1.4),"Fireside recording originates at its speaker")
	check(passage.opening.subtitle.text == "%s: %s" % line,"Fireside caption matches its recording")
	check(passage.gathering_caption_until < passage.DURATION,"Fireside speech fits before the room transition")
	heard[turn] = true
func check_pass_by(camera: Camera3D, cart: Node3D, age: float) -> void:
	var frame := camera.get_viewport().get_visible_rect()
	if age >= 14.2 and age < 14.31:
		for local_point: Vector3 in [Vector3(0,1.4,-2.6),Vector3(0,1.4,4.0)]:
			check(frame.has_point(camera.unproject_position(cart.to_global(local_point))),
				"Roadside camera fits the draft team and cart tail together")
	if age >= 20.35 and age < 20.5:
		for side in [-1.0,1.0]:
			var tail := cart.to_global(Vector3(side,1.4,4.0))
			check(camera.unproject_position(tail).x < frame.position.x,
				"Cart tail clears the roadside frame before the fade")

func run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var saves: Node = root.get_node("SaveManager")
	var options: Dictionary = saves.options.duplicate(true)
	saves.options.fullscreen = false
	saves.options.graphics_quality = 0
	saves.apply_options()
	var world: Node = load(saves.WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	for i in 12: await process_frame
	var opening: Node3D = preload("res://story/opening_sequence.gd").new()
	world.add_child(opening)
	opening.start(world)
	opening.set_process(false)
	# The normal title sequence gives the paced resident spawner time to run.
	# Give it the same opportunity before seeking past the titles in this fixture.
	var gathering: Node = world.find_child("FireGatheringResidents",true,false)
	var residents_deadline := Time.get_ticks_msec() + 12000
	while is_instance_valid(gathering) and gathering.members.size() < 2 and Time.get_ticks_msec() < residents_deadline:
		await process_frame
	var cart: Node3D = world.get_node("LiveCarts/VillageBullockCart")
	var saved_transform := cart.global_transform
	check(opening.titles.CARDS[6][0] == "HeyaHarshu Creative Studio Presents","Studio credit must match exact requested spelling")
	# Seek the card boundary; the passage stages existing residents under black.
	opening.prologue_elapsed = opening.Titles.DURATION
	opening._process(.01)
	check(opening.state == "cart_passage","Cards must lead to cart, not room")
	var passage = opening.cart_passage
	check(passage.active and cart.global_position.is_equal_approx(passage.position_at(0)),"Real cart starts on village lane")
	# Focus the visual check on the borrowed actors, cart and night lighting.
	# Other world actors remain authored/visible but their simulation is suspended.
	var retained: Array[Node] = [opening,cart,world.find_child("VillageNightLife",true,false)]
	for record in passage.people: retained.append(record.actor)
	quiet_unrelated(world,retained)
	check(cart.get_meta("public_passenger_service",false),"Opening uses the public passenger cart")
	check(cart.get_meta("npc_occupied_seats",[]).size()==2,"Opening carries two existing MPFB passengers")
	var previous := cart.global_position
	var wheel_rotation: float = cart.wheels[0].rotation.x
	var wheel_travel := 0.0
	check(passage.people.size() >= 2,"Existing people are staged before reveal")
	var fixed_camera := Vector3.INF
	var photographed: Dictionary = {}
	var heard: Dictionary = {}
	check(gathering != null,"Existing night gathering is integrated")
	if DisplayServer.get_name() == "headless":
		var wheel_motion := cart.get_node("WheelMotion")
		wheel_motion.reset()
		for frame in range(1,230):
			opening._process(.1)
			observe_gathering(passage,heard)
			# This synthetic loop does not yield to the wheel node’s process callback.
			wheel_motion.update_roll(.1)
			wheel_travel += absf(angle_difference(wheel_rotation,cart.wheels[0].rotation.x))
			wheel_rotation = cart.wheels[0].rotation.x
			check(cart.global_position.z > previous.z,"Cart moves forward without stopping during fades")
			previous = cart.global_position
			if passage.age>=8.5 and passage.age<12.7:
				check("Bhairavpur" in opening.subtitle.text and passage.arrival_called,"Driver arrival dialogue is integrated")
				var driver_eye: Vector3 = preload("res://story/dialogue_camera.gd").eye(cart.driver)
				check(opening.camera.global_position.distance_to(driver_eye)<1.85,"Bhairavpur line uses a close driver shot")
			if passage.age >= 13:
				if not fixed_camera.is_finite(): fixed_camera = opening.camera.global_position
				check(opening.camera.global_position.is_equal_approx(fixed_camera),"Roadside camera must hold still")
				check_pass_by(opening.camera,cart,passage.age)
	else:
		var start := Time.get_ticks_msec()
		var last := start
		while opening.state == "cart_passage":
			var now := Time.get_ticks_msec()
			var delta := minf(float(now-last)/1000.0,.1)
			last = now
			opening._process(delta)
			if passage.active:
				observe_gathering(passage,heard)
				wheel_travel += absf(angle_difference(wheel_rotation,cart.wheels[0].rotation.x))
				wheel_rotation = cart.wheels[0].rotation.x
				check(cart.global_position.z >= previous.z,"Native cart advances through fades")
				previous = cart.global_position
				if passage.age >= 13:
					if not fixed_camera.is_finite(): fixed_camera = opening.camera.global_position
					check(opening.camera.global_position.is_equal_approx(fixed_camera),"Native fixed roadside camera")
					check_pass_by(opening.camera,cart,passage.age)
				var beat := floori(passage.age)
				if beat in [3,9,12,17,22] and not photographed.has(beat):
					photographed[beat] = true
					if beat == 17 and gathering != null:
						var present := 0
						for member in gathering.members:
							if member.actor.global_position.distance_to(gathering.fire.global_position) < 4.0: present += 1
						check(present >= 2,"Cart passes an actual night gathering")
					await capture("cart_%02d" % beat)
			await process_frame
			if now-start > 90000: check(false,"Cart passage timeout"); break
	check(wheel_travel>1.0,"Wheels rotate during journey")
	check(heard.size() == 2,"Both fireside residents speak before the room")
	if passage.active: opening._process(.2)
	check(opening.state == "night","Cart fades into room")
	check(cart.global_transform.is_equal_approx(saved_transform),"Borrowed cart restores gameplay placement")
	check(not passage.active and passage.gathering_sound == null and passage.gathering_voice == null,"Transient passage/audio cleaned")
	check(not cart.has_meta("opening_cart_passage") and not passage.passenger_service.caption.visible,"Arrival dialogue cancels after the cut")
	opening._process(.7)
	check(opening.elapsed < 1.0,"Diya timeline starts fresh after cart passage")
	await capture("cart_room_handoff")
	# Skip from a second passage must restore the cart and proceed to dawn.
	opening.state = "cart_passage"
	passage.begin(opening)
	opening.morning()
	check(opening.state == "dawn" and not passage.active,"Skip from cart goes safely to dawn")
	check(cart.global_transform.is_equal_approx(saved_transform),"Skip restores borrowed cart")
	print("OPENING CART PASSAGE: ","PASS" if failures == 0 else "FAIL"," | live cart, uninterrupted travel, aerial/fixed wheels, fades, room handoff, skip/restore; art separate")
	saves.options = options
	passage = null
	preload("res://tools/test_audio_cleanup.gd").stop(root)
	await preload("res://tools/test_audio_cleanup.gd").settle(self)
	world.queue_free()
	for i in 3: await process_frame
	await preload("res://tools/test_audio_cleanup.gd").finish(self,1 if failures else 0)
