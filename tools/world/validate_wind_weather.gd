extends SceneTree

const River = preload("res://world/suryagarh/river_dynamics.gd")
const WheelEffects = preload("res://vehicles/cart_mud_effects.gd")
var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		errors.append(label)

func run() -> void:
	var world: Node3D = load("res://world/suryagarh/suryagarh_world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var weather = world.get_node("WindRain")
	var clock: GameTimeSystem = world.get_node("GameTimeSystem")
	var player: CharacterBody3D = world.get_node("Player")
	var wind = root.get_node("WindSystem")
	var river = world.get_node("RiverDynamics")
	var station: Node3D = world.get_node("Settlement/DistrictPolice")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.make_current()
	clock.clock_paused = true
	player.set_physics_process(false)
	wind.set_process(false)
	wind.speed = 5.0
	wind.direction = Vector2.RIGHT
	clock.total_game_minutes = 740.0
	camera.global_position = station.to_global(Vector3(0, 2.0, 14))
	for frame in 18:
		await physics_frame
	check(weather.sheltered and not weather.drops.emitting, "Thana roof blocks rain")
	var z := 230.0
	var bank: float = world.layout.river_x(z) - world.layout.river_width(z)
	camera.global_position = Vector3(bank - 12, maxf(2.0, world.layout.height(bank - 12, z) + 2.0), z)
	camera.look_at(camera.global_position + Vector3(23, -2, -13))
	for frame in 24:
		await physics_frame
	check(weather.drops.emitting and weather.drops.direction.x > 0.15, "outdoor shower leans downwind")
	var current := River.current_at(Vector3(world.layout.river_x(z), 0, z))
	var drift: Vector2 = river.wind_drift
	wind.direction = Vector2.LEFT
	for frame in 24:
		await physics_frame
	check(weather.drops.direction.x < -0.15, "reversed wind reverses rain lean")
	check(river.wind_drift.x < drift.x and river.materials[0].get_shader_parameter("wind_strength") == 5.0, "river chop responds to reversed wind")
	check(current.z > 0.0 and River.current_at(Vector3(world.layout.river_x(z), 0, z)) == current, "river current still goes downstream")
	await _review_native(world, clock, weather)
	clock.total_game_minutes = 800.0
	await physics_frame
	await physics_frame
	check(not weather.drops.emitting and weather.road_wetness > .5, "wet road persists after shower")
	await _check_cart(world, player, weather, clock, wind)
	root.get_node("SaveManager").quit_game(0 if errors.is_empty() else 1)

func _check_cart(world: Node3D, player: CharacterBody3D, weather: Node, clock: GameTimeSystem, wind: Node) -> void:
	var cart: Node3D = world.get_node("LiveCarts/RoadBullockFreight")
	cart.set_physics_process(false)
	var effects: Node = null
	for child in cart.get_children():
		if child.get_script() == WheelEffects:
			effects = child
			break
	check(effects != null, "authored cart owns wheel effects")
	if effects == null:
		return
	check(effects.weather == weather, "authored cart uses world rain owner")
	effects.set_physics_process(false)
	clock.total_game_minutes = 600.0
	await physics_frame
	await physics_frame
	cart.rotation.y = -PI * .5
	var found := false
	for x in range(-420, -300):
		if WheelEffects.wet_strength(Vector2(x, 230)) != 0.0:
			continue
		cart.global_position = Vector3(x, world.layout.height(x, 230), 230)
		player.global_position = cart.global_position + Vector3(0, 1, 4)
		_probe_wheels(cart, effects)
		if effects.dust[0].emitting or effects.dust[1].emitting:
			found = true
			break
	check(found, "dry grounded cart raises dust on authored road")
	if not found:
		return
	check(effects.dust[0].gravity.x < 0, "airborne dust drifts downwind")
	wind.direction = Vector2.RIGHT
	clock.total_game_minutes = 740.0
	await physics_frame
	await physics_frame
	_probe_wheels(cart, effects)
	check(effects.wet_contacts > 0 and not effects.dust[0].emitting and not effects.dust[1].emitting, "same road emits mud instead of dry dust in rain")
	check(effects.dust[0].gravity.x > 0, "existing airborne dust responds to wind reversal")

func _probe_wheels(cart: Node3D, effects: Node) -> void:
	effects.previous = cart.global_position - Vector3(.2, 0, 0)
	effects.elapsed = .1
	effects._physics_process(.1)

func _review_native(world: Node3D, clock: GameTimeSystem, weather: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var output := OS.get_environment("TLM_WEATHER_REVIEW")
	var rid := world.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	# Matched camera and population. The dry samples isolate emitter cost.
	for minute in [600.0, 740.0, 600.0]:
		clock.total_game_minutes = minute
		for frame in 70:
			await process_frame
		var samples: Array[float] = []
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		await RenderingServer.frame_post_draw
		var previous := Time.get_ticks_usec()
		for frame in 120:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append((now - previous) / 1000.0)
			previous = now
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		samples.sort()
		cpu.sort()
		gpu.sort()
		var hitch_count := samples.filter(func(ms: float) -> bool: return ms > 33.33).size()
		print("WEATHER FRAME MS ", minute, " p50=", samples[59], " p95=", samples[113],
			" p99=", samples[118], " >33.33ms=", hitch_count, " rainfall=", weather.rainfall,
			" render_cpu p50/p95/p99=", [cpu[59], cpu[113], cpu[118]],
			" render_gpu p50/p95/p99=", [gpu[59], gpu[113], gpu[118]],
			" scale=", world.get_viewport().scaling_3d_scale)
		if DirAccess.dir_exists_absolute(output) and minute == 740.0:
			root.get_texture().get_image().save_png(output.path_join("river-shower.png"))
