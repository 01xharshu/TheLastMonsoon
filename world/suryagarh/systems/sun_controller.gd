extends DirectionalLight3D
## Sun, moon, sky, ambient light and fog share the same continuous world clock.
@export var daytime_sun_energy := 1.0
@export var nighttime_sun_energy := 0.0
@export var sun_azimuth_degrees := -30.0
@export var maximum_moon_energy := 0.18
@onready var game_time: GameTimeSystem = $"../GameTimeSystem"
@onready var moon: DirectionalLight3D = $"../Moon"
var environment: Environment
var sky_material: ShaderMaterial
const LIGHTING_INTERVAL := 0.1
const CLOCK_JUMP_MINUTES := 2.88
var lighting_elapsed := 0.0
var last_brightness := -1.0

static func night_ambient(value: float) -> float:
	var amount := clampf(value, 0.0, 1.0)
	return lerpf(0.025, 0.10, amount*2.0) if amount <= 0.5 else lerpf(0.10, 0.70, (amount-0.5)*2.0)

var last_lighting_fraction := -1.0
var last_lighting_minutes := -INF

func _ready() -> void:
	var world_environment := get_node_or_null("../WorldEnvironment") as WorldEnvironment
	if world_environment and world_environment.environment:
		environment = world_environment.environment.duplicate(true)
		world_environment.environment = environment
		if environment.sky:
			sky_material = ShaderMaterial.new()
			sky_material.shader = preload("res://world/suryagarh/shaders/day_night_sky.gdshader")
			var noise := FastNoiseLite.new()
			noise.seed = 1857
			noise.frequency = 0.027
			var cloud_texture := NoiseTexture2D.new()
			cloud_texture.width = 256
			cloud_texture.height = 256
			cloud_texture.seamless = true
			cloud_texture.noise = noise
			sky_material.set_shader_parameter("cloud_noise", cloud_texture)
			environment.sky.sky_material = sky_material
	shadow_enabled = true
	_update_day_night_lighting()

func _process(delta: float) -> void:
	if game_time == null: return
	var minutes := game_time.total_game_minutes
	# Read the clock once, without recomputing a wrapped fraction on every frame.
	# Sleep/load/time skips refresh immediately; paused clocks perform no writes.
	var brightness := float(get_node("/root/SaveManager").options.night_brightness)
	if brightness != last_brightness:
		_update_day_night_lighting(); return
	if minutes == last_lighting_minutes: return
	lighting_elapsed += delta
	if lighting_elapsed < LIGHTING_INTERVAL and absf(minutes-last_lighting_minutes) < CLOCK_JUMP_MINUTES: return
	lighting_elapsed = fmod(lighting_elapsed,LIGHTING_INTERVAL)
	_update_day_night_lighting()

func _update_day_night_lighting() -> void:
	if game_time == null or moon == null: return
	last_brightness = float(get_node("/root/SaveManager").options.night_brightness)
	var fraction := game_time.get_time_of_day_fraction()
	last_lighting_fraction = fraction
	last_lighting_minutes = game_time.total_game_minutes
	var elevation := sin((fraction - 0.25) * TAU)
	rotation_degrees = Vector3(90.0 - fraction * 360.0, sun_azimuth_degrees, 0)
	moon.rotation_degrees = Vector3(rotation_degrees.x + 180.0, sun_azimuth_degrees, 0)
	light_energy = lerpf(nighttime_sun_energy, daytime_sun_energy, smoothstep(-0.12, 0.65, elevation))
	moon.light_energy = maximum_moon_energy * smoothstep(0.0, 0.5, -elevation)
	light_color = Color(1.0, 0.52, 0.27).lerp(Color(1.0, 0.95, 0.84), smoothstep(0.0, 0.45, elevation))
	var daylight := smoothstep(-0.22, 0.22, elevation)
	var twilight := (1.0 - smoothstep(0.0, 0.3, absf(elevation))) * 0.6
	var horizon := Color(0.035, 0.05, 0.095).lerp(Color(0.66, 0.7, 0.67), daylight)
	horizon = horizon.lerp(Color(0.65, 0.32, 0.19), twilight)
	if environment:
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color(0.32, 0.42, 0.65).lerp(Color(0.65, 0.72, 0.78), daylight)
		environment.ambient_light_energy = lerpf(night_ambient(last_brightness), 0.55, daylight)
		environment.fog_light_color = horizon
		environment.fog_light_energy = lerpf(0.12, 0.65, daylight)
	if sky_material:
		sky_material.set_shader_parameter("sky_top_color", Color(0.006, 0.012, 0.035).lerp(Color(0.24, 0.36, 0.43), daylight))
		sky_material.set_shader_parameter("sky_horizon_color", horizon)
		sky_material.set_shader_parameter("ground_bottom_color", Color(0.012, 0.017, 0.026).lerp(Color(0.19, 0.22, 0.16), daylight))
		sky_material.set_shader_parameter("sun_direction", global_basis.z)
		sky_material.set_shader_parameter("moon_direction", moon.global_basis.z)
		sky_material.set_shader_parameter("night_visibility", 1.0 - smoothstep(-0.3, 0.02, elevation))
		sky_material.set_shader_parameter("sun_visibility", smoothstep(-0.02, 0.1, elevation))
