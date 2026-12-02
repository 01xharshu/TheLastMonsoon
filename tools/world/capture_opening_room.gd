extends SceneTree
## Actual house/rig/timeline in an isolated render, without district GPU load.
class MovieOpening extends "res://story/opening_sequence.gd":
	func _process(_delta: float) -> void:
		super._process(1.0 / 30.0)

class ReviewWorld extends Node3D:
	var player: CharacterBody3D
	var player_camera: Camera3D

var captured_frames := 0
func _initialize() -> void: run.call_deferred()

func capture_frame() -> void:
	if OS.get_environment("TLM_OPENING_PNG_REVIEW") != "1" or OS.get_environment("TLM_OPENING_REVIEW_DIR").is_empty(): return
	RenderingServer.force_draw(true,1.0/30.0)
	DirAccess.make_dir_recursive_absolute(OS.get_environment("TLM_OPENING_REVIEW_DIR"))
	root.get_texture().get_image().save_png(OS.get_environment("TLM_OPENING_REVIEW_DIR").path_join("%04d.png" % captured_frames))
	captured_frames += 1

func run() -> void:
	var saves := root.get_node("SaveManager")
	saves.options.fullscreen = false
	saves.options.vsync = false
	saves.options.graphics_quality = 0
	saves.apply_options()
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.always_on_top = true
	root.grab_focus()
	var world := ReviewWorld.new()
	root.add_child(world)
	current_scene = world
	var clock := GameTimeSystem.new()
	clock.name = "GameTimeSystem"
	world.add_child(clock)
	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.65,.72,.78)
	env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env_node.environment = env
	world.add_child(env_node)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	world.add_child(moon)
	var sun: DirectionalLight3D = load("res://world/suryagarh/systems/sun_controller.gd").new()
	sun.name = "Sun"
	sun.daytime_sun_energy = 1.5
	sun.sun_azimuth_degrees = -55
	world.add_child(sun)
	var bed: Node3D = load("res://objects/charpai.tscn").instantiate()
	bed.name = "Charpai"
	world.add_child(bed)
	var builder: Node3D = load("res://tools/world/opening_house_builder.gd").new()
	world.add_child(builder)
	var home: Node3D = builder.make_building("BhairavpurHouse0",Vector2(-343,214),Vector2(9.5,7.2),false,false,false,true)
	home.rotation.y = PI
	var detail = load("res://world/suryagarh/settlements/bhairavpur_house_detail.gd").new()
	var palette: Array[Material] = [builder.ochre]
	detail.configure(builder,palette)
	detail.house(home,Vector2(9.5,7.2),0)
	load("res://world/suryagarh/settlements/arjun_house.gd").new().furnish(builder,home)
	world.player = load("res://player/player.tscn").instantiate()
	world.player.name = "Player"
	world.add_child(world.player)
	world.player_camera = world.player.get_node("CameraPivot/SpringArm3D/Camera3D")
	world.player.set_physics_process(false)
	world.player.global_position = home.to_global(Vector3(-2.6,1.14,1.27))
	for frame in 10: await process_frame
	var opening = MovieOpening.new()
	world.add_child(opening)
	opening.start(world)
	# Review playback ignores desktop typing; the fixture sends its own rise input.
	opening.set_process_input(false)
	while opening.state == "night":
		await process_frame
		capture_frame()
	assert(clock.current_hour == 6,"Morning clock failed")
	assert(opening.sound.step_count > 0,"Contact-timed steps missing")
	for frame in 27:
		await process_frame
		capture_frame()
	var press := InputEventKey.new()
	press.keycode = KEY_W
	press.pressed = true
	opening._input(press)
	for frame in 51:
		await process_frame
		capture_frame()
	assert(opening.state == "done","Player release failed")
	print("OPENING CAPTURE FRAMES: ",captured_frames)
	print("OPENING ROOM REVIEW: PASS | same house construction, MPFB player, sound, night→morning→rise")
	quit()
